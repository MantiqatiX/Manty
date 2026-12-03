-- RC935 behavioral acceptance for confirmed Auth helper and target identity guard.
DO $metadata$
BEGIN
  IF has_function_privilege('anon','public.mnty_require_confirmed_auth()','EXECUTE')
     OR has_function_privilege('service_role','public.mnty_require_confirmed_auth()','EXECUTE')
     OR NOT has_function_privilege('authenticated','public.mnty_require_confirmed_auth()','EXECUTE') THEN
    RAISE EXCEPTION 'RC935_CONFIRMED_AUTH_HELPER_ACL_INVALID';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_proc p
    WHERE p.oid='public.mnty_require_confirmed_auth()'::pg_catalog.regprocedure
      AND NOT p.prosecdef AND p.proconfig @> ARRAY['search_path=""']
  ) THEN
    RAISE EXCEPTION 'RC935_HELPER_MUST_BE_INVOKER_WITH_EMPTY_SEARCH_PATH';
  END IF;
END;
$metadata$;

SET ROLE authenticated;
DO $permanent$
BEGIN
  PERFORM set_config('request.jwt.claim.sub','30000000-0000-4000-8000-000000000001',true);
  PERFORM set_config('request.jwt.claims','{"sub":"30000000-0000-4000-8000-000000000001","is_anonymous":false}',true);
  IF NOT public.rc935_probe() THEN RAISE EXCEPTION 'RC935_CONFIRMED_AUTH_USER_DENIED'; END IF;
  IF NOT public.rc935_target_probe('30000000-0000-4000-8000-000000000001') THEN RAISE EXCEPTION 'RC935_PERMANENT_TARGET_DENIED'; END IF;
END;
$permanent$;

DO $anonymous$
BEGIN
  PERFORM set_config('request.jwt.claim.sub','30000000-0000-4000-8000-000000000002',true);
  PERFORM set_config('request.jwt.claims','{"sub":"30000000-0000-4000-8000-000000000002","is_anonymous":true}',true);
  BEGIN
    PERFORM public.rc935_probe();
    RAISE EXCEPTION 'RC935_ANONYMOUS_RPC_WAS_NOT_BLOCKED';
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM<>'CONFIRMED_AUTH_REQUIRED' THEN RAISE; END IF;
  END;
  BEGIN
    PERFORM public.rc935_target_probe('30000000-0000-4000-8000-000000000002');
    RAISE EXCEPTION 'RC935_ANONYMOUS_TARGET_WAS_NOT_BLOCKED';
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM<>'TARGET_CONFIRMED_AUTH_USER_REQUIRED' THEN RAISE; END IF;
  END;
END;
$anonymous$;

DO $missing$
BEGIN
  PERFORM set_config('request.jwt.claim.sub','',true);
  PERFORM set_config('request.jwt.claims','{"is_anonymous":false}',true);
  BEGIN
    PERFORM public.rc935_probe();
    RAISE EXCEPTION 'RC935_NULL_UID_WAS_NOT_BLOCKED';
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM<>'CONFIRMED_AUTH_REQUIRED' THEN RAISE; END IF;
  END;

  PERFORM set_config('request.jwt.claim.sub','30000000-0000-4000-8000-000000000001',true);
  PERFORM set_config('request.jwt.claims','{"sub":"30000000-0000-4000-8000-000000000001"}',true);
  BEGIN
    PERFORM public.rc935_probe();
    RAISE EXCEPTION 'RC935_MISSING_ANONYMOUS_CLAIM_WAS_NOT_BLOCKED';
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM<>'CONFIRMED_AUTH_REQUIRED' THEN RAISE; END IF;
  END;
END;
$missing$;
RESET ROLE;
