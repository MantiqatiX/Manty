-- RC934 regression: explicit pg_temp-last search_path prevents temp relation shadowing.
DO $metadata$
DECLARE v_unsafe integer; v_hardened integer;
BEGIN
  SELECT count(*) INTO v_unsafe
  FROM pg_catalog.pg_proc p
  JOIN pg_catalog.pg_namespace n ON n.oid=p.pronamespace
  WHERE n.nspname='public' AND p.prosecdef
    AND p.proconfig @> ARRAY['search_path=public']
    AND pg_catalog.has_function_privilege('authenticated',p.oid,'EXECUTE');
  IF v_unsafe<>0 THEN
    RAISE EXCEPTION 'RC934_UNSAFE_EXPOSED_SEARCH_PATH_REMAINS: %',v_unsafe;
  END IF;

  SELECT count(*) INTO v_hardened
  FROM pg_catalog.pg_proc p
  JOIN pg_catalog.pg_namespace n ON n.oid=p.pronamespace
  WHERE n.nspname='public' AND p.prosecdef
    AND p.proconfig @> ARRAY['search_path=public, pg_temp']
    AND pg_catalog.has_function_privilege('authenticated',p.oid,'EXECUTE');
  IF v_hardened<>90 THEN
    RAISE EXCEPTION 'RC934_HARDENED_FUNCTION_COUNT_MISMATCH: expected 90, found %',v_hardened;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_proc p
    WHERE p.oid='public.is_platform_admin()'::pg_catalog.regprocedure
      AND p.proconfig @> ARRAY['search_path=""']
  ) THEN
    RAISE EXCEPTION 'RC934_RC933_EMPTY_PATH_PLATFORM_ADMIN_WAS_CHANGED';
  END IF;
END;
$metadata$;

SET ROLE authenticated;
CREATE TEMP TABLE rc934_secret(value text NOT NULL);
INSERT INTO pg_temp.rc934_secret(value) VALUES('ATTACKER_TEMP_SECRET');

DO $shadow$
DECLARE v_value text;
BEGIN
  SELECT public.rc934_read_secret() INTO v_value;
  IF v_value<>'PUBLIC_SECRET' THEN
    RAISE EXCEPTION 'RC934_TEMP_SCHEMA_SHADOWING_SUCCEEDED: %',v_value;
  END IF;
  IF NOT public.rc934_dummy_01() THEN
    RAISE EXCEPTION 'RC934_HARDENED_FUNCTION_CALL_FAILED';
  END IF;
END;
$shadow$;
RESET ROLE;
