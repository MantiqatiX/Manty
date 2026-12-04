-- Behavioral acceptance for the exact live Dec-3 helper migrations.
-- Run only after the disposable fixture, both exact live migrations, and the RC945 strict-claim repair.
DO $metadata$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_proc p
    WHERE p.oid='public.mnty_is_registered_platform_admin()'::regprocedure
      AND p.prosecdef
      AND p.proconfig @> ARRAY['search_path=""']
  ) THEN
    RAISE EXCEPTION 'P0_REGISTRY_CHECK_MUST_BE_SECURITY_DEFINER_WITH_EMPTY_SEARCH_PATH';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_proc p
    WHERE p.oid='public.mnty_can_platform_admin()'::regprocedure
      AND p.prosecdef
      AND p.proconfig @> ARRAY['search_path=""']
  ) THEN
    RAISE EXCEPTION 'P0_COMPAT_HELPER_MUST_BE_SECURITY_DEFINER_WITH_EMPTY_SEARCH_PATH';
  END IF;

  IF pg_catalog.pg_get_functiondef('public.mnty_can_platform_admin()'::regprocedure)
       NOT ILIKE '%SELECT public.mnty_is_registered_platform_admin()%'
     OR pg_catalog.pg_get_functiondef('public.mnty_can_platform_admin()'::regprocedure)
       ILIKE '%FROM private.platform_admins%' THEN
    RAISE EXCEPTION 'P0_COMPAT_HELPER_MUST_DELEGATE_TO_STRICT_REGISTRY_HELPER';
  END IF;

  IF has_table_privilege('anon','private.platform_admins','SELECT')
     OR has_table_privilege('authenticated','private.platform_admins','SELECT')
     OR has_table_privilege('anon','private.platform_admins','INSERT')
     OR has_table_privilege('authenticated','private.platform_admins','INSERT')
     OR has_table_privilege('anon','private.platform_admins','UPDATE')
     OR has_table_privilege('authenticated','private.platform_admins','UPDATE')
     OR has_table_privilege('anon','private.platform_admins','DELETE')
     OR has_table_privilege('authenticated','private.platform_admins','DELETE') THEN
    RAISE EXCEPTION 'P0_CLIENT_ROLE_HAS_DIRECT_REGISTRY_ACCESS';
  END IF;

  IF NOT has_table_privilege('service_role','private.platform_admins','SELECT')
     OR NOT has_table_privilege('service_role','private.platform_admins','INSERT')
     OR NOT has_table_privilege('service_role','private.platform_admins','UPDATE')
     OR NOT has_table_privilege('service_role','private.platform_admins','DELETE') THEN
    RAISE EXCEPTION 'P0_TRUSTED_SERVICE_ROLE_REGISTRY_ACCESS_NOT_PRESERVED';
  END IF;

  IF has_function_privilege('anon','public.mnty_is_registered_platform_admin()','EXECUTE')
     OR has_function_privilege('anon','public.mnty_can_platform_admin()','EXECUTE') THEN
    RAISE EXCEPTION 'P0_ANON_CAN_EXECUTE_PLATFORM_ADMIN_HELPER';
  END IF;
  IF NOT has_function_privilege('authenticated','public.mnty_is_registered_platform_admin()','EXECUTE')
     OR NOT has_function_privilege('authenticated','public.mnty_can_platform_admin()','EXECUTE') THEN
    RAISE EXCEPTION 'P0_AUTHENTICATED_HELPER_EXECUTE_MISSING';
  END IF;
END;
$metadata$;

SET ROLE authenticated;
DO $behavior$
DECLARE
  v_uid uuid;
BEGIN
  -- Confirmed registered platform root: both helpers return true.
  PERFORM set_config('request.jwt.claim.sub','10000000-0000-4000-8000-000000000001',true);
  PERFORM set_config('request.jwt.claims','{"sub":"10000000-0000-4000-8000-000000000001","is_anonymous":false}',true);
  IF NOT public.mnty_is_registered_platform_admin() OR NOT public.mnty_can_platform_admin() THEN
    RAISE EXCEPTION 'P0_REGISTERED_PLATFORM_ROOT_DENIED';
  END IF;

  -- A tenant ADMIN membership alone never grants platform-root authority.
  PERFORM set_config('request.jwt.claim.sub','10000000-0000-4000-8000-000000000002',true);
  PERFORM set_config('request.jwt.claims','{"sub":"10000000-0000-4000-8000-000000000002","is_anonymous":false}',true);
  IF public.mnty_is_registered_platform_admin() OR public.mnty_can_platform_admin() THEN
    RAISE EXCEPTION 'P0_TENANT_ADMIN_GRANTED_PLATFORM_ROOT';
  END IF;

  -- A tenant SUPER_ADMIN membership alone never grants platform-root authority.
  PERFORM set_config('request.jwt.claim.sub','10000000-0000-4000-8000-000000000003',true);
  PERFORM set_config('request.jwt.claims','{"sub":"10000000-0000-4000-8000-000000000003","is_anonymous":false}',true);
  IF public.mnty_is_registered_platform_admin() OR public.mnty_can_platform_admin() THEN
    RAISE EXCEPTION 'P0_TENANT_SUPER_ADMIN_GRANTED_PLATFORM_ROOT';
  END IF;

  -- Even a registry-listed identity is denied when its Auth JWT is anonymous.
  PERFORM set_config('request.jwt.claim.sub','10000000-0000-4000-8000-000000000004',true);
  PERFORM set_config('request.jwt.claims','{"sub":"10000000-0000-4000-8000-000000000004","is_anonymous":true}',true);
  IF public.mnty_is_registered_platform_admin() OR public.mnty_can_platform_admin() THEN
    RAISE EXCEPTION 'P0_ANONYMOUS_AUTH_USER_GRANTED_PLATFORM_ROOT';
  END IF;

  -- A registry-listed identity without an explicit is_anonymous=false claim fails closed.
  PERFORM set_config('request.jwt.claim.sub','10000000-0000-4000-8000-000000000001',true);
  PERFORM set_config('request.jwt.claims','{"sub":"10000000-0000-4000-8000-000000000001"}',true);
  IF public.mnty_is_registered_platform_admin() OR public.mnty_can_platform_admin() THEN
    RAISE EXCEPTION 'P0_MISSING_ANONYMOUS_CLAIM_GRANTED_PLATFORM_ROOT';
  END IF;

  -- Explicit confirmed Auth identity remains authorized when registry-listed.
  PERFORM set_config('request.jwt.claims','{"sub":"10000000-0000-4000-8000-000000000001","is_anonymous":false}',true);
  IF NOT public.mnty_is_registered_platform_admin() OR NOT public.mnty_can_platform_admin() THEN
    RAISE EXCEPTION 'P0_CONFIRMED_PLATFORM_ROOT_DENIED_AFTER_STRICT_CLAIM_REPAIR';
  END IF;

  -- Missing identity fails closed.
  PERFORM set_config('request.jwt.claim.sub','',true);
  PERFORM set_config('request.jwt.claims','{}',true);
  IF public.mnty_is_registered_platform_admin() OR public.mnty_can_platform_admin() THEN
    RAISE EXCEPTION 'P0_NULL_AUTH_UID_GRANTED_PLATFORM_ROOT';
  END IF;
END;
$behavior$;
RESET ROLE;

DO $final$
BEGIN
  RAISE NOTICE 'PASS: registry-only platform-admin helpers, anon denial, tenant-role denial, anonymous-Auth denial, and null-identity denial';
END;
$final$;
