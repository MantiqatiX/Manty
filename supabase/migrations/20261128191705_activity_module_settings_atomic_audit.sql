-- Atomic, registry-guarded BizCatalog platform settings persistence.
-- This function is called with the authenticated user's JWT from the platform Edge Function.
-- The settings upsert and activity-module audit row are one PostgreSQL transaction.
DO $activity_settings_atomic_preflight$
BEGIN
  IF pg_catalog.to_regclass('private.platform_admins') IS NULL
     OR pg_catalog.to_regclass('public.bizcatalog_platform_settings') IS NULL
     OR pg_catalog.to_regclass('public.audit_logs') IS NULL
     OR pg_catalog.to_regprocedure('public.mnty_can_platform_admin()') IS NULL THEN
    RAISE EXCEPTION 'ACTIVITY_SETTINGS_ATOMIC_DEPENDENCIES_MISSING';
  END IF;
END;
$activity_settings_atomic_preflight$;

CREATE OR REPLACE FUNCTION public.mnty_platform_admin_save_bizcatalog_settings(p_patch jsonb)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_actor uuid := auth.uid();
  v_current jsonb;
  v_merged jsonb;
  v_old_overrides jsonb := '{}'::jsonb;
  v_new_overrides jsonb;
  v_old_changes jsonb := '[]'::jsonb;
  v_new_changes jsonb := '[]'::jsonb;
BEGIN
  IF v_actor IS NULL
     OR COALESCE((auth.jwt() ->> 'is_anonymous')::boolean, true) THEN
    RAISE EXCEPTION 'AUTH_REQUIRED';
  END IF;
  IF NOT public.mnty_can_platform_admin() THEN
    RAISE EXCEPTION 'PLATFORM_ADMIN_REQUIRED';
  END IF;
  IF p_patch IS NULL OR pg_catalog.jsonb_typeof(p_patch) IS DISTINCT FROM 'object' THEN
    RAISE EXCEPTION 'INVALID_PLATFORM_SETTINGS_PATCH';
  END IF;
  IF (p_patch - ARRAY[
    'adminWhatsApp',
    'defaultCategories',
    'categories',
    'functionalGroups',
    'currency',
    'platformName',
    'platformEmail',
    'maxAllowedProductsPerBusiness',
    'defaultCommissionPerOrder',
    'overdueGracePeriodDays',
    'defaultPaymobFeePercentage',
    'defaultPaymobFeeFixed',
    'activityModuleOverrides'
  ]::text[]) <> '{}'::jsonb THEN
    RAISE EXCEPTION 'PLATFORM_SETTINGS_KEY_NOT_ALLOWED';
  END IF;
  IF p_patch ? 'activityModuleOverrides' THEN
    IF pg_catalog.jsonb_typeof(p_patch -> 'activityModuleOverrides') IS DISTINCT FROM 'object' THEN
      RAISE EXCEPTION 'INVALID_ACTIVITY_MODULE_OVERRIDES';
    END IF;
    IF pg_catalog.octet_length((p_patch -> 'activityModuleOverrides')::text) > 120000 THEN
      RAISE EXCEPTION 'ACTIVITY_MODULE_OVERRIDES_TOO_LARGE';
    END IF;
  END IF;

  -- The advisory lock also covers the no-row-yet case; row locks alone cannot do that.
  PERFORM pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('mantiqatix:bizcatalog:platform-settings', 0)
  );

  SELECT s.settings
    INTO v_current
  FROM public.bizcatalog_platform_settings s
  WHERE s.settings_key = 'bizcatalog'
  FOR UPDATE;

  IF NOT FOUND THEN
    v_current := '{}'::jsonb;
  END IF;
  IF v_current IS NULL OR pg_catalog.jsonb_typeof(v_current) IS DISTINCT FROM 'object' THEN
    RAISE EXCEPTION 'BIZCATALOG_SETTINGS_NOT_OBJECT';
  END IF;

  v_merged := v_current || p_patch;

  IF p_patch ? 'activityModuleOverrides' THEN
    v_old_overrides := COALESCE(v_current -> 'activityModuleOverrides', '{}'::jsonb);
    v_new_overrides := p_patch -> 'activityModuleOverrides';
    IF pg_catalog.jsonb_typeof(v_old_overrides) IS DISTINCT FROM 'object' THEN
      RAISE EXCEPTION 'EXISTING_ACTIVITY_MODULE_OVERRIDES_INVALID';
    END IF;

    WITH activity_ids AS (
      SELECT key AS activity_id
      FROM pg_catalog.jsonb_object_keys(v_old_overrides || v_new_overrides) AS keys(key)
    ),
    differences AS (
      SELECT
        activity_id,
        pg_catalog.array_remove(ARRAY[
          CASE
            WHEN (v_old_overrides -> activity_id -> 'marketing')
              IS DISTINCT FROM (v_new_overrides -> activity_id -> 'marketing')
            THEN 'marketing'
          END,
          CASE
            WHEN (v_old_overrides -> activity_id -> 'capabilities')
              IS DISTINCT FROM (v_new_overrides -> activity_id -> 'capabilities')
            THEN 'capabilities'
          END
        ], NULL::text) AS changed_fields
      FROM activity_ids
    )
    SELECT
      COALESCE(
        pg_catalog.jsonb_agg(
          pg_catalog.jsonb_build_object('activityId', activity_id, 'fields', pg_catalog.to_jsonb(changed_fields))
          || CASE WHEN 'marketing' = ANY(changed_fields)
               THEN pg_catalog.jsonb_build_object('marketing', v_old_overrides -> activity_id -> 'marketing')
               ELSE '{}'::jsonb END
          || CASE WHEN 'capabilities' = ANY(changed_fields)
               THEN pg_catalog.jsonb_build_object('capabilities', v_old_overrides -> activity_id -> 'capabilities')
               ELSE '{}'::jsonb END
          ORDER BY activity_id
        ),
        '[]'::jsonb
      ),
      COALESCE(
        pg_catalog.jsonb_agg(
          pg_catalog.jsonb_build_object('activityId', activity_id, 'fields', pg_catalog.to_jsonb(changed_fields))
          || CASE WHEN 'marketing' = ANY(changed_fields)
               THEN pg_catalog.jsonb_build_object('marketing', v_new_overrides -> activity_id -> 'marketing')
               ELSE '{}'::jsonb END
          || CASE WHEN 'capabilities' = ANY(changed_fields)
               THEN pg_catalog.jsonb_build_object('capabilities', v_new_overrides -> activity_id -> 'capabilities')
               ELSE '{}'::jsonb END
          ORDER BY activity_id
        ),
        '[]'::jsonb
      )
      INTO v_old_changes, v_new_changes
    FROM differences
    WHERE pg_catalog.cardinality(changed_fields) > 0;
  END IF;

  INSERT INTO public.bizcatalog_platform_settings(settings_key, settings, updated_by, updated_at)
  VALUES ('bizcatalog', v_merged, v_actor, pg_catalog.now())
  ON CONFLICT (settings_key) DO UPDATE
    SET settings = EXCLUDED.settings,
        updated_by = EXCLUDED.updated_by,
        updated_at = EXCLUDED.updated_at
  RETURNING settings INTO v_merged;

  -- Any failure here aborts the function statement, rolling back the settings write above.
  IF p_patch ? 'activityModuleOverrides' THEN
    INSERT INTO public.audit_logs(
      id, tenant_id, actor_user_id, action, entity_type, entity_id, old_values, new_values, result
    )
    VALUES (
      pg_catalog.gen_random_uuid()::text,
      'MNTY-PLATFORM',
      v_actor,
      'PLATFORM_ACTIVITY_MODULE_SETTINGS_UPDATED',
      'activity_module_settings',
      'bizcatalog',
      pg_catalog.jsonb_build_object('changedActivities', v_old_changes),
      pg_catalog.jsonb_build_object(
        'changedActivities', v_new_changes,
        'configuredActivityCount', (SELECT pg_catalog.count(*) FROM pg_catalog.jsonb_object_keys(v_new_overrides))
      ),
      'SUCCESS'
    );
  END IF;

  RETURN v_merged;
END;
$function$;

REVOKE ALL ON FUNCTION public.mnty_platform_admin_save_bizcatalog_settings(jsonb) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.mnty_platform_admin_save_bizcatalog_settings(jsonb) TO authenticated;
COMMENT ON FUNCTION public.mnty_platform_admin_save_bizcatalog_settings(jsonb) IS
  'Registry-guarded, serialized BizCatalog settings update with atomic activity-module audit persistence.';
