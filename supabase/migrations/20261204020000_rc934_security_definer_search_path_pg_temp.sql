-- RC934: prevent temporary-schema object shadowing in exposed SECURITY DEFINER RPCs.
-- Depends on RC933, which moves public.is_platform_admin() to an empty search_path.
BEGIN;
SET LOCAL search_path TO '';

DO $preflight$
DECLARE
  v_count integer;
  v_platform_admin_safe boolean;
  v_platform_admin_owner oid;
BEGIN
  SELECT EXISTS (
    SELECT 1 FROM pg_catalog.pg_proc p
    WHERE p.oid='public.is_platform_admin()'::pg_catalog.regprocedure
      AND p.prosecdef
      AND p.proconfig @> ARRAY['search_path=""']
  ) INTO v_platform_admin_safe;

  IF NOT v_platform_admin_safe THEN
    RAISE EXCEPTION 'RC934_REQUIRES_RC933_PLATFORM_ADMIN_EMPTY_SEARCH_PATH';
  END IF;

  SELECT p.proowner INTO v_platform_admin_owner
  FROM pg_catalog.pg_proc p
  WHERE p.oid='public.is_platform_admin()'::pg_catalog.regprocedure;

  IF EXISTS (
    SELECT 1 FROM pg_catalog.pg_proc p
    JOIN pg_catalog.pg_namespace n ON n.oid=p.pronamespace
    WHERE n.nspname='public'
      AND p.prosecdef
      AND p.proconfig @> ARRAY['search_path=public']
      AND p.proowner IS DISTINCT FROM v_platform_admin_owner
  ) THEN
    RAISE EXCEPTION 'RC934_SECURITY_DEFINER_OWNER_DRIFT';
  END IF;

  IF pg_catalog.has_schema_privilege('anon','public','CREATE')
     OR pg_catalog.has_schema_privilege('authenticated','public','CREATE')
     OR pg_catalog.has_schema_privilege('public','public','CREATE') THEN
    RAISE EXCEPTION 'RC934_PUBLIC_SCHEMA_MUST_NOT_BE_CLIENT_WRITABLE';
  END IF;

  SELECT count(*) INTO v_count
  FROM pg_catalog.pg_proc p
  JOIN pg_catalog.pg_namespace n ON n.oid=p.pronamespace
  WHERE n.nspname='public'
    AND p.prosecdef
    AND p.proconfig @> ARRAY['search_path=public']
;

  IF v_count<>91 THEN
    RAISE EXCEPTION 'RC934_SECURITY_DEFINER_PATH_DRIFT: expected 91 exposed functions at search_path=public; found %',v_count;
  END IF;

  IF EXISTS (
    SELECT 1
    FROM pg_catalog.pg_proc p
    JOIN pg_catalog.pg_namespace n ON n.oid=p.pronamespace
    WHERE n.nspname='public'
      AND p.prosecdef
      AND p.proconfig @> ARRAY['search_path=public']
      AND (
        lower(pg_catalog.pg_get_functiondef(p.oid)) ~ 'create[[:space:]]+(temporary|temp)[[:space:]]+table'
        OR lower(pg_catalog.pg_get_functiondef(p.oid)) LIKE '%pg_temp.%'
      )
  ) THEN
    RAISE EXCEPTION 'RC934_TEMP_OBJECT_DEPENDENCY_FOUND';
  END IF;
END;
$preflight$;

DO $repair$
DECLARE
  r record;
  v_updated integer:=0;
  v_remaining integer;
BEGIN
  -- Empty search_path makes regprocedure render schema-qualified signatures.
  PERFORM pg_catalog.set_config('search_path','',true);

  FOR r IN
    SELECT p.oid::pg_catalog.regprocedure AS signature
    FROM pg_catalog.pg_proc p
    JOIN pg_catalog.pg_namespace n ON n.oid=p.pronamespace
    WHERE n.nspname='public'
      AND p.prosecdef
      AND p.proconfig @> ARRAY['search_path=public']

    ORDER BY p.proname
  LOOP
    EXECUTE pg_catalog.format(
      'ALTER FUNCTION %s SET search_path = public, pg_temp',
      r.signature
    );
    v_updated:=v_updated+1;
  END LOOP;

  IF v_updated<>91 THEN
    RAISE EXCEPTION 'RC934_UPDATED_FUNCTION_COUNT_MISMATCH: expected 91, updated %',v_updated;
  END IF;

  SELECT count(*) INTO v_remaining
  FROM pg_catalog.pg_proc p
  JOIN pg_catalog.pg_namespace n ON n.oid=p.pronamespace
  WHERE n.nspname='public'
    AND p.prosecdef
    AND p.proconfig @> ARRAY['search_path=public']
;

  IF v_remaining<>0 THEN
    RAISE EXCEPTION 'RC934_UNSAFE_EXPOSED_SEARCH_PATH_REMAINS: %',v_remaining;
  END IF;
END;
$repair$;

COMMIT;
