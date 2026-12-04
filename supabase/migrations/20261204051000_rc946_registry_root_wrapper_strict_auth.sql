-- RC946: make the compatibility platform-root helper delegate to the strict registry helper.
-- RC464/RC471 historically recreated mnty_can_platform_admin() with a direct registry
-- EXISTS check; this forward repair ensures all later chain paths inherit RC945's
-- explicit is_anonymous=false requirement.
BEGIN;

DO $preflight$
DECLARE
  v_registry_owner oid;
  v_registry_rls boolean;
  v_registry_force_rls boolean;
  v_registered_helper oid;
  v_registered_owner oid;
BEGIN
  IF pg_catalog.to_regclass('private.platform_admins') IS NULL THEN
    RAISE EXCEPTION 'RC946_PLATFORM_ADMIN_REGISTRY_MISSING';
  END IF;

  SELECT c.relowner,c.relrowsecurity,c.relforcerowsecurity
    INTO v_registry_owner,v_registry_rls,v_registry_force_rls
  FROM pg_catalog.pg_class c
  JOIN pg_catalog.pg_namespace n ON n.oid=c.relnamespace
  WHERE n.nspname='private' AND c.relname='platform_admins';

  IF NOT coalesce(v_registry_rls,false) OR NOT coalesce(v_registry_force_rls,false) THEN
    RAISE EXCEPTION 'RC946_PLATFORM_ADMIN_REGISTRY_FORCE_RLS_REQUIRED';
  END IF;

  v_registered_helper:=pg_catalog.to_regprocedure('public.mnty_is_registered_platform_admin()');
  IF v_registered_helper IS NULL THEN
    RAISE EXCEPTION 'RC946_STRICT_REGISTRY_HELPER_MISSING';
  END IF;

  SELECT p.proowner INTO v_registered_owner
  FROM pg_catalog.pg_proc p WHERE p.oid=v_registered_helper;

  IF v_registered_owner IS DISTINCT FROM v_registry_owner
     OR NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles r WHERE r.oid=v_registered_owner AND r.rolbypassrls)
     OR NOT EXISTS (
       SELECT 1 FROM pg_catalog.pg_proc p
       WHERE p.oid=v_registered_helper AND p.prosecdef
         AND p.proconfig @> ARRAY['search_path=""']
     ) THEN
    RAISE EXCEPTION 'RC946_STRICT_REGISTRY_HELPER_OWNER_SECURITY_OR_SEARCH_PATH_INVALID';
  END IF;

  IF pg_catalog.to_regprocedure('public.mnty_can_platform_admin()') IS NULL THEN
    RAISE EXCEPTION 'RC946_COMPAT_PLATFORM_ROOT_HELPER_MISSING';
  END IF;
END;
$preflight$;

CREATE OR REPLACE FUNCTION public.mnty_can_platform_admin()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $function$
  SELECT public.mnty_is_registered_platform_admin();
$function$;

COMMENT ON FUNCTION public.mnty_can_platform_admin() IS
  'RC946: compatibility platform-root helper delegates exclusively to the strict registry helper, requiring a non-null Auth UID and explicit is_anonymous=false claim.';

COMMIT;
