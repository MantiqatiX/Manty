-- Test-only ACL parity overlay for the disposable PostgreSQL replay database.
-- The fresh Production read-only ACL inventory shows service_role EXECUTE on
-- exactly three catalog RPCs. The disposable local Supabase bootstrap can
-- expose a different service_role ACL for pre-existing functions, so normalize
-- only the four Production-denied signatures before RC485/RC923/RC925 replay.
-- This file must never be run against Production or DEMO.

DO $catalog_rpc_acl_fixture_preflight$
DECLARE
  v_signature text;
BEGIN
  FOREACH v_signature IN ARRAY ARRAY[
    'public.adjust_catalog_stock_backend(character varying,uuid,character varying,character varying,uuid,numeric,numeric,character varying,text)',
    'public.create_catalog_warehouse_backend(character varying,uuid,character varying,character varying,character varying)',
    'public.upsert_catalog_business_profile_backend(character varying,uuid,character varying,text,text,text,text,text,text,text,text,text,text,boolean)',
    'public.update_catalog_item_status_backend(character varying,uuid,uuid,character varying,character varying)'
  ] LOOP
    IF pg_catalog.to_regprocedure(v_signature) IS NULL THEN
      RAISE EXCEPTION 'CATALOG_RPC_ACL_FIXTURE_FUNCTION_MISSING:%', v_signature;
    END IF;
  END LOOP;
END;
$catalog_rpc_acl_fixture_preflight$;

REVOKE ALL ON FUNCTION public.adjust_catalog_stock_backend(character varying,uuid,character varying,character varying,uuid,numeric,numeric,character varying,text) FROM service_role;
REVOKE ALL ON FUNCTION public.create_catalog_warehouse_backend(character varying,uuid,character varying,character varying,character varying) FROM service_role;
REVOKE ALL ON FUNCTION public.upsert_catalog_business_profile_backend(character varying,uuid,character varying,text,text,text,text,text,text,text,text,text,text,boolean) FROM service_role;
REVOKE ALL ON FUNCTION public.update_catalog_item_status_backend(character varying,uuid,uuid,character varying,character varying) FROM service_role;

DO $catalog_rpc_acl_fixture_verify$
DECLARE
  v_signature text;
  v_oid oid;
BEGIN
  FOREACH v_signature IN ARRAY ARRAY[
    'public.adjust_catalog_stock_backend(character varying,uuid,character varying,character varying,uuid,numeric,numeric,character varying,text)',
    'public.create_catalog_warehouse_backend(character varying,uuid,character varying,character varying,character varying)',
    'public.upsert_catalog_business_profile_backend(character varying,uuid,character varying,text,text,text,text,text,text,text,text,text,text,boolean)',
    'public.update_catalog_item_status_backend(character varying,uuid,uuid,character varying,character varying)'
  ] LOOP
    v_oid := pg_catalog.to_regprocedure(v_signature);
    IF pg_catalog.has_function_privilege('service_role', v_oid, 'EXECUTE') THEN
      RAISE EXCEPTION 'CATALOG_RPC_ACL_FIXTURE_SERVICE_ROLE_STILL_GRANTED:%', v_signature;
    END IF;
    IF NOT pg_catalog.has_function_privilege('authenticated', v_oid, 'EXECUTE') THEN
      RAISE EXCEPTION 'CATALOG_RPC_ACL_FIXTURE_AUTHENTICATED_EXECUTE_MISSING:%', v_signature;
    END IF;
    IF pg_catalog.has_function_privilege('anon', v_oid, 'EXECUTE') THEN
      RAISE EXCEPTION 'CATALOG_RPC_ACL_FIXTURE_ANON_EXECUTE_PRESENT:%', v_signature;
    END IF;
  END LOOP;
END;
$catalog_rpc_acl_fixture_verify$;

SELECT 'TEST_ONLY_PRODUCTION_CATALOG_RPC_SERVICE_ROLE_ACL_OVERLAY=PASS (4 denied; 3 allowed elsewhere)' AS result;
