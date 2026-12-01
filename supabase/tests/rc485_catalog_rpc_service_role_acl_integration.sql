-- Verify the observed seven-RPC ACL boundary after RC485/RC923/RC925 replay.
-- Run only against the disposable PostgreSQL replay database.
DO $acl$
DECLARE
  v record;
  v_oid oid;
  v_service_role boolean;
  v_expected_service_role boolean;
BEGIN
  FOR v IN
    SELECT * FROM (VALUES
      ('public.adjust_catalog_stock_backend(character varying,uuid,character varying,character varying,uuid,numeric,numeric,character varying,text)', false),
      ('public.create_catalog_warehouse_backend(character varying,uuid,character varying,character varying,character varying)', false),
      ('public.upsert_catalog_business_profile_backend(character varying,uuid,character varying,text,text,text,text,text,text,text,text,text,text,boolean)', false),
      ('public.upsert_catalog_item_backend(character varying,uuid,character varying,character varying,character varying,text,text,text,character varying,numeric,jsonb,uuid)', true),
      ('public.upsert_catalog_price_backend(character varying,uuid,uuid,character varying,character varying,numeric,timestamp with time zone,timestamp with time zone)', true),
      ('public.upsert_catalog_settings_backend(character varying,uuid,character varying,numeric,boolean,boolean)', true),
      ('public.update_catalog_item_status_backend(character varying,uuid,uuid,character varying,character varying)', false)
    ) AS expected(signature, service_role_execute)
  LOOP
    v_oid := pg_catalog.to_regprocedure(v.signature);
    IF v_oid IS NULL THEN
      RAISE EXCEPTION 'RC485_ACL_RPC_MISSING:%', v.signature;
    END IF;

    IF NOT pg_catalog.has_function_privilege('authenticated', v_oid, 'EXECUTE') THEN
      RAISE EXCEPTION 'RC485_ACL_AUTHENTICATED_EXECUTE_MISSING:%', v.signature;
    END IF;
    IF pg_catalog.has_function_privilege('anon', v_oid, 'EXECUTE') THEN
      RAISE EXCEPTION 'RC485_ACL_ANON_EXECUTE_PRESENT:%', v.signature;
    END IF;

    v_service_role := pg_catalog.has_function_privilege('service_role', v_oid, 'EXECUTE');
    v_expected_service_role := v.service_role_execute;
    IF v_service_role IS DISTINCT FROM v_expected_service_role THEN
      RAISE EXCEPTION 'RC485_ACL_SERVICE_ROLE_EXECUTE_MISMATCH:%:expected=%:actual=%',
        v.signature, v_expected_service_role, v_service_role;
    END IF;
  END LOOP;
END;
$acl$;

SELECT 'RC485 seven catalog RPC ACLs: authenticated=7/7, anon=0/7, service_role=3/7 as captured: PASS' AS result;
