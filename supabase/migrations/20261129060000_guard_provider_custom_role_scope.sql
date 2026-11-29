-- Provider-scoped custom roles must be anchored to one business/provider record.
-- A NULL business_id is not a tenant-wide wildcard for PROVIDER permissions.
-- Legacy NULL-scoped provider assignments remain revocable but fail closed.
BEGIN;

CREATE OR REPLACE FUNCTION public.mnty_platform_admin_assign_custom_role(
  p_user_id uuid,
  p_role_id uuid,
  p_tenant_id varchar DEFAULT NULL,
  p_business_id uuid DEFAULT NULL,
  p_branch_id varchar DEFAULT NULL,
  p_is_active boolean DEFAULT true,
  p_assignment_id uuid DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_actor uuid := auth.uid();
  v_role public.platform_custom_roles%rowtype;
  v_assignment public.platform_role_assignments%rowtype;
  v_old jsonb := '{}'::jsonb;
BEGIN
  IF v_actor IS NULL OR coalesce((auth.jwt()->>'is_anonymous')::boolean, false) THEN
    RAISE EXCEPTION 'AUTH_REQUIRED';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM private.platform_admins pa WHERE pa.user_id = v_actor) THEN
    RAISE EXCEPTION 'PLATFORM_ADMIN_REQUIRED';
  END IF;
  IF p_user_id IS NULL OR p_role_id IS NULL THEN RAISE EXCEPTION 'USER_AND_ROLE_REQUIRED'; END IF;

  SELECT * INTO v_role
  FROM public.platform_custom_roles
  WHERE id = p_role_id
    AND (is_active OR (p_assignment_id IS NOT NULL AND coalesce(p_is_active, true) = false));
  IF NOT FOUND THEN RAISE EXCEPTION 'ACTIVE_ROLE_REQUIRED'; END IF;

  IF v_role.scope = 'TENANT'
     AND (p_tenant_id IS NULL OR p_business_id IS NOT NULL OR p_branch_id IS NOT NULL) THEN
    RAISE EXCEPTION 'INVALID_TENANT_SCOPE';
  ELSIF v_role.scope = 'BUSINESS'
     AND (p_tenant_id IS NULL OR p_business_id IS NULL OR p_branch_id IS NOT NULL) THEN
    RAISE EXCEPTION 'INVALID_BUSINESS_SCOPE';
  ELSIF v_role.scope = 'BRANCH'
     AND (p_tenant_id IS NULL OR p_business_id IS NULL OR p_branch_id IS NULL) THEN
    RAISE EXCEPTION 'INVALID_BRANCH_SCOPE';
  ELSIF v_role.scope = 'PROVIDER'
     AND (
       p_tenant_id IS NULL
       OR (
         coalesce(p_is_active, true)
         AND (p_business_id IS NULL OR p_branch_id IS NOT NULL)
       )
     ) THEN
    -- Allow only an explicit deactivation to carry forward an older, unscoped row.
    RAISE EXCEPTION 'INVALID_PROVIDER_SCOPE';
  END IF;

  IF p_tenant_id IS NOT NULL
     AND NOT EXISTS (SELECT 1 FROM public.tenants t WHERE t.id = p_tenant_id AND t.status = 'ACTIVE') THEN
    RAISE EXCEPTION 'ACTIVE_TENANT_REQUIRED';
  END IF;
  IF p_business_id IS NOT NULL
     AND NOT EXISTS (SELECT 1 FROM public.businesses b WHERE b.id = p_business_id AND b.tenant_id = p_tenant_id) THEN
    RAISE EXCEPTION 'BUSINESS_TENANT_MISMATCH';
  END IF;
  IF p_branch_id IS NOT NULL
     AND (
       p_business_id IS NULL
       OR NOT EXISTS (
         SELECT 1 FROM public.branches br
         WHERE br.id = p_branch_id
           AND br.tenant_id = p_tenant_id
           AND br.business_id = p_business_id
       )
     ) THEN
    RAISE EXCEPTION 'BRANCH_BUSINESS_MISMATCH';
  END IF;

  IF p_assignment_id IS NULL THEN
    INSERT INTO public.platform_role_assignments
      (user_id, role_id, tenant_id, business_id, branch_id, is_active, created_by, updated_by)
    VALUES
      (p_user_id, p_role_id, p_tenant_id, p_business_id, p_branch_id, coalesce(p_is_active, true), v_actor, v_actor)
    ON CONFLICT DO NOTHING
    RETURNING * INTO v_assignment;

    IF v_assignment.id IS NULL THEN
      SELECT * INTO v_assignment
      FROM public.platform_role_assignments
      WHERE user_id = p_user_id
        AND role_id = p_role_id
        AND coalesce(tenant_id, '') = coalesce(p_tenant_id, '')
        AND coalesce(business_id, '00000000-0000-0000-0000-000000000000'::uuid)
          = coalesce(p_business_id, '00000000-0000-0000-0000-000000000000'::uuid)
        AND coalesce(branch_id, '') = coalesce(p_branch_id, '')
        AND is_active
      LIMIT 1;
      IF NOT FOUND THEN RAISE EXCEPTION 'ASSIGNMENT_CONFLICT'; END IF;
    END IF;
    v_old := '{}'::jsonb;
  ELSE
    SELECT * INTO v_assignment
    FROM public.platform_role_assignments
    WHERE id = p_assignment_id
    FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'ASSIGNMENT_NOT_FOUND'; END IF;

    v_old := jsonb_build_object(
      'user_id', v_assignment.user_id,
      'role_id', v_assignment.role_id,
      'tenant_id', v_assignment.tenant_id,
      'business_id', v_assignment.business_id,
      'branch_id', v_assignment.branch_id,
      'is_active', v_assignment.is_active
    );

    UPDATE public.platform_role_assignments
    SET user_id = p_user_id,
        role_id = p_role_id,
        tenant_id = p_tenant_id,
        business_id = p_business_id,
        branch_id = p_branch_id,
        is_active = coalesce(p_is_active, true),
        updated_by = v_actor,
        updated_at = now()
    WHERE id = p_assignment_id
    RETURNING * INTO v_assignment;
  END IF;

  INSERT INTO public.audit_logs
    (id, tenant_id, actor_user_id, action, entity_type, entity_id, old_values, new_values, result)
  VALUES
    (gen_random_uuid()::text, coalesce(p_tenant_id, 'MNTY-PLATFORM'), v_actor,
     CASE WHEN p_is_active THEN 'PLATFORM_ROLE_ASSIGNED' ELSE 'PLATFORM_ROLE_REVOKED' END,
     'platform_role_assignment', v_assignment.id::text, v_old,
     jsonb_build_object(
       'user_id', v_assignment.user_id,
       'role_id', v_assignment.role_id,
       'tenant_id', v_assignment.tenant_id,
       'business_id', v_assignment.business_id,
       'branch_id', v_assignment.branch_id,
       'is_active', v_assignment.is_active
     ),
     'SUCCESS');

  RETURN jsonb_build_object(
    'id', v_assignment.id,
    'user_id', v_assignment.user_id,
    'role_id', v_assignment.role_id,
    'is_active', v_assignment.is_active
  );
END;
$function$;

CREATE OR REPLACE FUNCTION public.mnty_platform_has_permission(
  p_permission_key text,
  p_tenant_id varchar DEFAULT NULL,
  p_business_id uuid DEFAULT NULL,
  p_branch_id varchar DEFAULT NULL
)
RETURNS boolean
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_actor uuid := auth.uid();
  v_module text := upper(split_part(coalesce(p_permission_key, ''), '.', 1));
  v_action text := lower(split_part(coalesce(p_permission_key, ''), '.', 2));
BEGIN
  IF v_actor IS NULL
     OR coalesce((auth.jwt()->>'is_anonymous')::boolean, false)
     OR position('.' IN coalesce(p_permission_key, '')) < 2
     OR v_module = ''
     OR v_action = '' THEN
    RETURN false;
  END IF;

  IF EXISTS (SELECT 1 FROM private.platform_admins pa WHERE pa.user_id = v_actor) THEN
    RETURN true;
  END IF;

  IF EXISTS (
    SELECT 1
    FROM public.user_memberships m
    WHERE m.user_id = v_actor
      AND m.status = 'ACTIVE'
      AND upper(coalesce(m.role, '')) IN ('EMPLOYEE', 'STAFF')
      AND (p_tenant_id IS NULL OR m.tenant_id = p_tenant_id)
      AND (m.business_id IS NULL OR m.business_id = p_business_id)
      AND (m.branch_id IS NULL OR m.branch_id = p_branch_id)
      AND coalesce(m.permissions #> ARRAY['modules', v_module], '[]'::jsonb) ? v_action
  ) THEN
    RETURN true;
  END IF;

  RETURN EXISTS (
    SELECT 1
    FROM public.platform_role_assignments a
    JOIN public.platform_custom_roles r ON r.id = a.role_id
    WHERE a.user_id = v_actor
      AND a.is_active
      AND r.is_active
      AND p_tenant_id IS NOT NULL
      AND a.tenant_id = p_tenant_id
      AND (
        (r.scope = 'TENANT' AND a.business_id IS NULL AND a.branch_id IS NULL)
        OR (r.scope = 'BUSINESS' AND p_business_id IS NOT NULL
            AND a.business_id = p_business_id AND a.branch_id IS NULL)
        OR (r.scope = 'BRANCH' AND p_business_id IS NOT NULL
            AND a.business_id = p_business_id AND p_branch_id IS NOT NULL
            AND a.branch_id = p_branch_id)
        OR (r.scope = 'PROVIDER' AND p_business_id IS NOT NULL
            AND a.business_id = p_business_id AND a.branch_id IS NULL)
      )
      AND coalesce(r.permissions #> ARRAY['modules', v_module], '[]'::jsonb) ? v_action
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.mnty_platform_admin_assign_custom_role(uuid, uuid, varchar, uuid, varchar, boolean, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.mnty_platform_admin_assign_custom_role(uuid, uuid, varchar, uuid, varchar, boolean, uuid) TO authenticated;
REVOKE ALL ON FUNCTION public.mnty_platform_has_permission(text, varchar, uuid, varchar) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.mnty_platform_has_permission(text, varchar, uuid, varchar) TO authenticated;

COMMENT ON FUNCTION public.mnty_platform_admin_assign_custom_role(uuid, uuid, varchar, uuid, varchar, boolean, uuid)
  IS 'Provider custom-role assignments must be scoped to one business; legacy unscoped rows may be explicitly revoked but never newly activated.';
COMMENT ON FUNCTION public.mnty_platform_has_permission(text, varchar, uuid, varchar)
  IS 'Scoped permission resolver. PROVIDER assignments must match one business_id and cannot use a tenant-wide wildcard.';

COMMIT;
