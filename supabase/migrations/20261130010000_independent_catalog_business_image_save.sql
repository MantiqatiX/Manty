-- Independent catalog business branding writes.
-- Update exactly one owner-selected image under the business-row lock. This
-- prevents stale client profile snapshots from overwriting unrelated fields.
BEGIN;

DO $preflight$
DECLARE
  v_helper oid := pg_catalog.to_regprocedure('public.is_platform_admin()');
  v_helper_config text;
  v_helper_definition text;
  v_helper_definition_normalized text;
BEGIN
  IF v_helper IS NULL THEN
    RAISE EXCEPTION 'CATALOG_IMAGE_WRITE_PLATFORM_ADMIN_HELPER_REQUIRED';
  END IF;

  SELECT pg_catalog.array_to_string(p.proconfig, ','),
         pg_catalog.pg_get_functiondef(p.oid)
    INTO v_helper_config, v_helper_definition
    FROM pg_catalog.pg_proc p
   WHERE p.oid = v_helper;
  v_helper_definition_normalized := lower(
    regexp_replace(coalesce(v_helper_definition, ''), '[[:space:]()]', '', 'g')
  );

  IF v_helper_definition NOT ILIKE '%private.platform_admins%'
     OR v_helper_definition NOT ILIKE '%SECURITY DEFINER%'
     OR position('pa.user_id=selectauth.uid' in v_helper_definition_normalized) = 0
     OR coalesce(v_helper_config, '') NOT ILIKE '%search_path=""%' THEN
    RAISE EXCEPTION 'CATALOG_IMAGE_WRITE_PLATFORM_ADMIN_HELPER_CONTRACT_MISMATCH';
  END IF;
END;
$preflight$;

CREATE OR REPLACE FUNCTION public.update_catalog_business_image_backend(
  p_tenant_id character varying,
  p_business_id uuid,
  p_branch_id character varying,
  p_image_kind text,
  p_image_url text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_settings jsonb;
  v_profile jsonb;
  v_url text := pg_catalog.btrim(coalesce(p_image_url, ''));
  v_authority text;
  v_image_key text;
  v_source_key text;
  v_image_source text;
  v_is_platform_admin boolean := false;
BEGIN
  IF v_uid IS NULL OR (auth.jwt()->>'is_anonymous') IS DISTINCT FROM 'false' THEN
    RAISE EXCEPTION 'UNAUTHENTICATED';
  END IF;
  v_is_platform_admin := public.is_platform_admin();

  IF p_tenant_id IS NULL OR pg_catalog.length(pg_catalog.btrim(p_tenant_id)) NOT BETWEEN 1 AND 80
     OR p_business_id IS NULL
     OR p_branch_id IS NULL OR pg_catalog.length(pg_catalog.btrim(p_branch_id)) NOT BETWEEN 1 AND 80
     OR p_image_kind IS NULL
     OR p_image_kind NOT IN ('logo', 'cover') THEN
    RAISE EXCEPTION 'INVALID_BUSINESS_IMAGE_INPUT';
  END IF;

  IF p_image_url IS NULL
     OR v_url = ''
     OR v_url <> p_image_url
     OR pg_catalog.length(v_url) > 1500
     OR v_url ~ '[[:space:]]'
     OR v_url !~* '^https://' THEN
    RAISE EXCEPTION 'INVALID_BUSINESS_IMAGE_URL';
  END IF;

  v_authority := (pg_catalog.regexp_match(v_url, '^https://([^/?#]+)'))[1];
  IF v_authority IS NULL
     OR v_authority !~ '^[A-Za-z0-9]([A-Za-z0-9.-]*[A-Za-z0-9])?$'
     OR v_authority ~ '\.\.'
     OR v_authority ~ '\.-|-\.'
     OR v_authority ~ '^[0-9.]+$'
     OR pg_catalog.lower(v_authority) = 'localhost'
     OR pg_catalog.lower(v_authority) LIKE '%.localhost'
     OR pg_catalog.lower(v_authority) LIKE '%.local' THEN
    RAISE EXCEPTION 'INVALID_BUSINESS_IMAGE_URL';
  END IF;

  -- Match the canonical business-wide profile writer: only the registered
  -- platform root or an active business-wide OWNER/BUSINESS_OWNER/ADMIN may
  -- change the activity's public branding. Branch managers are not owners.
  IF NOT v_is_platform_admin AND NOT EXISTS (
    SELECT 1
      FROM public.user_memberships m
     WHERE m.user_id = v_uid
       AND m.tenant_id = p_tenant_id
       AND m.status = 'ACTIVE'
       AND upper(m.role::text) IN ('OWNER', 'BUSINESS_OWNER', 'ADMIN')
       AND (
         m.business_id = p_business_id
         OR (upper(m.role::text) = 'OWNER' AND m.business_id IS NULL AND m.branch_id IS NULL)
       )
       AND m.branch_id IS NULL
  ) THEN
    RAISE EXCEPTION 'CATALOG_PROFILE_WRITE_FORBIDDEN';
  END IF;

  -- Mirror catalog-admin.canUseCatalog(write=true) and preserve its error contract.
  IF NOT v_is_platform_admin AND EXISTS (
    SELECT 1
      FROM public.user_memberships m
     WHERE m.user_id = v_uid
       AND m.tenant_id = p_tenant_id
       AND m.status = 'ACTIVE'
       AND upper(m.role::text) IN ('OWNER', 'BUSINESS_OWNER', 'ADMIN')
       AND (
         m.business_id = p_business_id
         OR (upper(m.role::text) = 'OWNER' AND m.business_id IS NULL AND m.branch_id IS NULL)
       )
       AND m.branch_id IS NULL
       AND (
         coalesce(m.permissions->'account_restricted', 'false'::jsonb) = 'true'::jsonb
         OR coalesce(m.permissions->'catalog', 'true'::jsonb) = 'false'::jsonb
         OR coalesce(m.permissions->'modules'->'CATALOG', 'true'::jsonb) = 'false'::jsonb
         OR coalesce(m.permissions->'modules'->'CATALOG'->'view', 'true'::jsonb) = 'false'::jsonb
         OR coalesce(m.permissions->'catalog_write', 'true'::jsonb) = 'false'::jsonb
         OR coalesce(m.permissions->'catalog_read_only', 'false'::jsonb) = 'true'::jsonb
         OR coalesce(m.permissions->'modules'->'CATALOG'->'write', 'true'::jsonb) = 'false'::jsonb
         OR (
           jsonb_typeof(m.permissions->'modules'->'CATALOG') = 'array'
           AND NOT ((m.permissions->'modules'->'CATALOG') ? 'view')
         )
         OR (
           jsonb_typeof(m.permissions->'modules'->'CATALOG') = 'array'
           AND NOT ((m.permissions->'modules'->'CATALOG') ?| ARRAY['create', 'update', 'approve', 'manage'])
         )
       )
  ) THEN
    RAISE EXCEPTION 'CATALOG_READ_ONLY';
  END IF;

  IF NOT EXISTS (
    SELECT 1
      FROM public.businesses b
     WHERE b.id = p_business_id
       AND b.tenant_id = p_tenant_id
       AND upper(coalesce(b.status, '')) = 'ACTIVE'
  ) THEN
    RAISE EXCEPTION 'BUSINESS_NOT_ACTIVE';
  END IF;

  IF NOT EXISTS (
    SELECT 1
      FROM public.branches br
     WHERE br.id = p_branch_id
       AND br.tenant_id = p_tenant_id
       AND br.business_id = p_business_id
       AND upper(coalesce(br.status, '')) = 'ACTIVE'
  ) THEN
    RAISE EXCEPTION 'BRANCH_BUSINESS_MISMATCH';
  END IF;

  IF NOT EXISTS (
    SELECT 1
      FROM public.marketing_provider_profiles p
     WHERE p.business_id = p_business_id
       AND upper(p.status) = 'ACTIVE'
  ) THEN
    RAISE EXCEPTION 'ACTIVE_PROVIDER_PROFILE_REQUIRED';
  END IF;

  -- Serialize branding writes with profile/gallery writes. Merge the current
  -- row's catalog_profile, then replace only the selected image/source keys.
  SELECT coalesce(b.settings, '{}'::jsonb)
    INTO v_settings
    FROM public.businesses b
   WHERE b.id = p_business_id
     AND b.tenant_id = p_tenant_id
     AND upper(coalesce(b.status, '')) = 'ACTIVE'
   FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'BUSINESS_NOT_ACTIVE';
  END IF;

  -- Reapply the catalog-admin subscription gate inside the SECURITY DEFINER RPC.
  -- Authenticated callers can invoke this RPC directly, bypassing the Edge layer.
  IF NOT v_is_platform_admin AND (
    coalesce(v_settings->'bizcatalog'->'isFrozen', 'false'::jsonb) = 'true'::jsonb
    OR pg_catalog.lower(coalesce(v_settings->'bizcatalog'->>'paymentStatus', '')) = 'frozen'
  ) THEN
    RAISE EXCEPTION 'SUBSCRIPTION_FROZEN';
  END IF;

  v_profile := CASE
    WHEN pg_catalog.jsonb_typeof(v_settings->'catalog_profile') = 'object'
      THEN v_settings->'catalog_profile'
    ELSE '{}'::jsonb
  END;

  IF p_image_kind = 'logo' THEN
    v_image_key := 'logo_url';
    v_source_key := 'logo_image_source';
  ELSE
    v_image_key := 'cover_url';
    v_source_key := 'cover_image_source';
  END IF;

  v_image_source := CASE
    WHEN pg_catalog.strpos(pg_catalog.lower(v_url), '/catalog-ai/') > 0 THEN 'ai'
    WHEN pg_catalog.lower(v_url) ~ '(business-cover-placeholder|business-placeholder|catalog-item-placeholder)\.svg|/legacy/(activity|activities)/' THEN 'auto'
    ELSE 'owner'
  END;

  v_profile := pg_catalog.jsonb_set(v_profile, ARRAY[v_image_key], pg_catalog.to_jsonb(v_url), true);
  v_profile := pg_catalog.jsonb_set(v_profile, ARRAY[v_source_key], pg_catalog.to_jsonb(v_image_source), true);

  UPDATE public.businesses b
     SET settings = pg_catalog.jsonb_set(
           coalesce(b.settings, '{}'::jsonb),
           '{catalog_profile}',
           v_profile,
           true
         ),
         updated_at = now()
   WHERE b.id = p_business_id
     AND b.tenant_id = p_tenant_id;

  RETURN pg_catalog.jsonb_build_object(
    'success', true,
    'businessId', p_business_id,
    'imageKind', p_image_kind,
    'imageUrl', v_url,
    'imageSource', v_image_source
  );
END
$function$;

REVOKE ALL ON FUNCTION public.update_catalog_business_image_backend(character varying, uuid, character varying, text, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.update_catalog_business_image_backend(character varying, uuid, character varying, text, text) TO authenticated;

COMMIT;
