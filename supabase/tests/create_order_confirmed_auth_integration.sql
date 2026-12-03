DO $acl_preflight$
DECLARE
  v_oid oid := pg_catalog.to_regprocedure(
    'public.create_order_backend(uuid,character varying,uuid,character varying,uuid,character varying,numeric,numeric,numeric,numeric,numeric,character varying,text,text,text,jsonb,text,jsonb)'
  );
  v_config text[];
  v_definer boolean;
BEGIN
  IF v_oid IS NULL THEN RAISE EXCEPTION 'TEST_FAILED: create-order RPC missing'; END IF;
  SELECT p.proconfig,p.prosecdef INTO v_config,v_definer
  FROM pg_catalog.pg_proc p WHERE p.oid=v_oid;
  IF NOT v_definer OR NOT ('search_path=""' = ANY(coalesce(v_config,ARRAY[]::text[]))) THEN
    RAISE EXCEPTION 'TEST_FAILED: create-order RPC must be SECURITY DEFINER with empty search_path';
  END IF;
  IF NOT pg_catalog.has_function_privilege('authenticated',v_oid,'EXECUTE')
     OR NOT pg_catalog.has_function_privilege('service_role',v_oid,'EXECUTE')
     OR pg_catalog.has_function_privilege('anon',v_oid,'EXECUTE') THEN
    RAISE EXCEPTION 'TEST_FAILED: create-order RPC ACL boundary mismatch';
  END IF;
END;
$acl_preflight$;

SET ROLE authenticated;
DO $identity_boundary$
DECLARE
  rejected boolean;
  actor uuid := '50000000-0000-4000-8000-000000000001';
BEGIN
  -- A missing is_anonymous claim must be denied at the SECURITY DEFINER RPC.
  PERFORM pg_catalog.set_config('request.jwt.claim.sub',actor::text,false);
  PERFORM pg_catalog.set_config('request.jwt.claims',pg_catalog.jsonb_build_object('sub',actor::text,'role','authenticated')::text,false);
  rejected:=false;
  BEGIN
    PERFORM public.create_order_backend(
      NULL,NULL,NULL,NULL,actor,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'[]'::jsonb
    );
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM <> 'CONFIRMED_AUTH_REQUIRED' THEN RAISE; END IF;
    rejected:=true;
  END;
  IF NOT rejected THEN RAISE EXCEPTION 'TEST_FAILED: missing anonymous claim accepted by create-order RPC'; END IF;

  -- Anonymous Auth sessions use role=authenticated and must still be denied.
  PERFORM pg_catalog.set_config('request.jwt.claims',pg_catalog.jsonb_build_object('sub',actor::text,'role','authenticated','is_anonymous',true)::text,false);
  rejected:=false;
  BEGIN
    PERFORM public.create_order_backend(
      NULL,NULL,NULL,NULL,actor,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'[]'::jsonb
    );
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM <> 'CONFIRMED_AUTH_REQUIRED' THEN RAISE; END IF;
    rejected:=true;
  END;
  IF NOT rejected THEN RAISE EXCEPTION 'TEST_FAILED: anonymous Auth session accepted by create-order RPC'; END IF;

  -- A confirmed identity must pass the identity gate and reach request validation.
  PERFORM pg_catalog.set_config('request.jwt.claims',pg_catalog.jsonb_build_object('sub',actor::text,'role','authenticated','is_anonymous',false)::text,false);
  rejected:=false;
  BEGIN
    PERFORM public.create_order_backend(
      NULL,NULL,NULL,NULL,actor,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'[]'::jsonb
    );
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM <> 'INVALID_ORDER_REQUEST' THEN RAISE; END IF;
    rejected:=true;
  END;
  IF NOT rejected THEN RAISE EXCEPTION 'TEST_FAILED: confirmed user did not reach request validation'; END IF;

  -- The caller cannot supply another customer's UUID.
  rejected:=false;
  BEGIN
    PERFORM public.create_order_backend(
      NULL,NULL,NULL,NULL,'50000000-0000-4000-8000-000000000002',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'[]'::jsonb
    );
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM <> 'CUSTOMER_REQUIRED' THEN RAISE; END IF;
    rejected:=true;
  END;
  IF NOT rejected THEN RAISE EXCEPTION 'TEST_FAILED: create-order actor mismatch accepted'; END IF;
END;
$identity_boundary$;

RESET ROLE;

SET ROLE service_role;
DO $service_role_impersonation$
DECLARE
  rejected boolean := false;
BEGIN
  PERFORM pg_catalog.set_config('request.jwt.claim.sub','',false);
  PERFORM pg_catalog.set_config('request.jwt.claims','{"role":"service_role"}',false);
  BEGIN
    PERFORM public.create_order_backend(
      NULL,NULL,NULL,NULL,'50000000-0000-4000-8000-000000000001',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'[]'::jsonb
    );
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM <> 'CUSTOMER_REQUIRED' THEN RAISE; END IF;
    rejected:=true;
  END;
  IF NOT rejected THEN RAISE EXCEPTION 'TEST_FAILED: service role impersonated an end user'; END IF;
END;
$service_role_impersonation$;

RESET ROLE;
