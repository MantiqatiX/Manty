-- RC935 post-migration Production-shape regression for MantiGO global admin and earnings RPCs.
-- Disposable forward-replay only. Everything is rolled back; never run against Production.

BEGIN;

DO $test$
DECLARE
  v_platform_admin uuid := pg_catalog.gen_random_uuid();
  v_tenant_admin uuid := pg_catalog.gen_random_uuid();
  v_captain uuid := pg_catalog.gen_random_uuid();
  v_missing_ride_id text := 'RC935-NONEXISTENT-' || pg_catalog.gen_random_uuid()::text;
  v_dashboard jsonb;
  v_report jsonb;
  v_earnings jsonb;
  v_result jsonb;
  v_rejected boolean;
BEGIN
  -- Disposable identities satisfy the live registry/profile foreign keys.
  INSERT INTO auth.users(id,is_anonymous,is_sso_user,created_at,updated_at)
  VALUES
    (v_platform_admin,false,false,pg_catalog.now(),pg_catalog.now()),
    (v_tenant_admin,false,false,pg_catalog.now(),pg_catalog.now()),
    (v_captain,false,false,pg_catalog.now(),pg_catalog.now());

  INSERT INTO private.platform_admins(user_id) VALUES(v_platform_admin);

  INSERT INTO public.mantigo_captain_profiles(captain_id,vehicle_category)
  VALUES(v_captain,'MOTORCYCLE');

  -- This authenticated identity is deliberately absent from the private
  -- platform registry. RC449/RC471 separately test the broad tenant-role matrix.
  PERFORM pg_catalog.set_config(
    'request.jwt.claim.sub',v_tenant_admin::text,true
  );
  PERFORM pg_catalog.set_config(
    'request.jwt.claims',
    pg_catalog.jsonb_build_object(
      'sub',v_tenant_admin::text,
      'is_anonymous',false
    )::text,true
  );

  v_rejected:=false;
  BEGIN
    PERFORM public.get_mantigo_admin_dashboard_backend(v_tenant_admin);
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM='PLATFORM_ADMIN_REQUIRED' THEN v_rejected:=true; ELSE RAISE; END IF;
  END;
  IF NOT v_rejected THEN
    RAISE EXCEPTION 'RC935_UNREGISTERED_USER_READ_GLOBAL_DASHBOARD';
  END IF;

  v_rejected:=false;
  BEGIN
    PERFORM public.get_mantigo_admin_financial_report_backend(v_tenant_admin,NULL,NULL);
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM='PLATFORM_ADMIN_REQUIRED' THEN v_rejected:=true; ELSE RAISE; END IF;
  END;
  IF NOT v_rejected THEN
    RAISE EXCEPTION 'RC935_UNREGISTERED_USER_READ_GLOBAL_FINANCIAL_REPORT';
  END IF;

  v_rejected:=false;
  BEGIN
    PERFORM public.expire_stale_mantigo_rides_backend(v_tenant_admin,30);
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM='PLATFORM_ADMIN_REQUIRED' THEN v_rejected:=true; ELSE RAISE; END IF;
  END;
  IF NOT v_rejected THEN
    RAISE EXCEPTION 'RC935_UNREGISTERED_USER_EXPIRED_GLOBAL_RIDES';
  END IF;

  v_rejected:=false;
  BEGIN
    PERFORM public.settle_mantigo_captain_backend(v_tenant_admin,v_missing_ride_id,'BANK_TRANSFER');
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM='PLATFORM_ADMIN_REQUIRED' THEN v_rejected:=true; ELSE RAISE; END IF;
  END;
  IF NOT v_rejected THEN
    RAISE EXCEPTION 'RC935_UNREGISTERED_USER_REACHED_GLOBAL_SETTLEMENT';
  END IF;

  -- Registered, permanent platform admin can read the empty dashboard/report
  -- after the forward migrations; this also compiles the live ledger expressions.
  PERFORM pg_catalog.set_config(
    'request.jwt.claim.sub',v_platform_admin::text,true
  );
  PERFORM pg_catalog.set_config(
    'request.jwt.claims',
    pg_catalog.jsonb_build_object(
      'sub',v_platform_admin::text,
      'is_anonymous',false
    )::text,true
  );

  v_dashboard:=public.get_mantigo_admin_dashboard_backend(v_platform_admin);
  IF v_dashboard IS NULL THEN
    RAISE EXCEPTION 'RC935_REGISTERED_PLATFORM_ADMIN_DASHBOARD_NULL';
  END IF;

  v_report:=public.get_mantigo_admin_financial_report_backend(v_platform_admin,NULL,NULL);
  IF v_report IS NULL
     OR NOT (v_report ?& ARRAY['ledger_count','gross','commission','captain_amount','paid_amount','settled_amount','unsettled_amount'])
     OR pg_catalog.jsonb_typeof(v_report->'ledger_count')<>'number'
     OR pg_catalog.jsonb_typeof(v_report->'gross')<>'number'
     OR pg_catalog.jsonb_typeof(v_report->'commission')<>'number'
     OR pg_catalog.jsonb_typeof(v_report->'captain_amount')<>'number'
     OR pg_catalog.jsonb_typeof(v_report->'paid_amount')<>'number'
     OR pg_catalog.jsonb_typeof(v_report->'settled_amount')<>'number'
     OR pg_catalog.jsonb_typeof(v_report->'unsettled_amount')<>'number' THEN
    RAISE EXCEPTION 'RC935_FINANCIAL_REPORT_CANONICAL_RESULT_INVALID: %',v_report;
  END IF;

  v_rejected:=false;
  BEGIN
    PERFORM public.get_mantigo_admin_financial_report_backend(
      v_platform_admin,'2026-12-02T00:00:00Z','2026-12-01T00:00:00Z'
    );
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM='INVALID_FINANCIAL_REPORT_RANGE' THEN v_rejected:=true; ELSE RAISE; END IF;
  END;
  IF NOT v_rejected THEN
    RAISE EXCEPTION 'RC935_FINANCIAL_REPORT_INVALID_RANGE_NOT_REJECTED';
  END IF;

  v_result:=public.expire_stale_mantigo_rides_backend(v_platform_admin,30);
  IF v_result IS NULL
     OR NOT (v_result ? 'expired_count')
     OR pg_catalog.jsonb_typeof(v_result->'expired_count')<>'number' THEN
    RAISE EXCEPTION 'RC935_EXPIRATION_RESULT_INVALID: %',v_result;
  END IF;

  v_rejected:=false;
  BEGIN
    PERFORM public.settle_mantigo_captain_backend(
      v_platform_admin,v_missing_ride_id,'BANK_TRANSFER'
    );
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM='RIDE_NOT_FOUND' THEN v_rejected:=true; ELSE RAISE; END IF;
  END;
  IF NOT v_rejected THEN
    RAISE EXCEPTION 'RC935_REGISTERED_ADMIN_SETTLEMENT_PRECONDITION_NOT_ENFORCED';
  END IF;

  -- Captain earnings must execute against the RC476 canonical ledger columns.
  PERFORM pg_catalog.set_config(
    'request.jwt.claim.sub',v_captain::text,true
  );
  PERFORM pg_catalog.set_config(
    'request.jwt.claims',
    pg_catalog.jsonb_build_object(
      'sub',v_captain::text,
      'is_anonymous',false
    )::text,true
  );
  v_earnings:=public.get_mantigo_captain_earnings_backend(v_captain);
  IF v_earnings IS NULL
     OR NOT (v_earnings ?& ARRAY['gross','commission','net','settled','unsettled'])
     OR pg_catalog.jsonb_typeof(v_earnings->'gross')<>'number'
     OR pg_catalog.jsonb_typeof(v_earnings->'commission')<>'number'
     OR pg_catalog.jsonb_typeof(v_earnings->'net')<>'number'
     OR pg_catalog.jsonb_typeof(v_earnings->'settled')<>'number'
     OR pg_catalog.jsonb_typeof(v_earnings->'unsettled')<>'number' THEN
    RAISE EXCEPTION 'RC935_CAPTAIN_EARNINGS_CANONICAL_RESULT_INVALID: %',v_earnings;
  END IF;

  -- Verify grants and hardened function configurations after all migrations.
  IF has_function_privilege('anon','public.get_mantigo_admin_dashboard_backend(uuid)','EXECUTE')
     OR has_function_privilege('anon','public.get_mantigo_admin_financial_report_backend(uuid,timestamp with time zone,timestamp with time zone)','EXECUTE')
     OR has_function_privilege('anon','public.expire_stale_mantigo_rides_backend(uuid,integer)','EXECUTE')
     OR has_function_privilege('anon','public.settle_mantigo_captain_backend(uuid,text,text)','EXECUTE')
     OR has_function_privilege('anon','public.get_mantigo_captain_earnings_backend(uuid)','EXECUTE') THEN
    RAISE EXCEPTION 'RC935_MANTIGO_ANON_EXECUTE_MUST_REMAIN_DENIED';
  END IF;

  IF NOT has_function_privilege('authenticated','public.get_mantigo_admin_dashboard_backend(uuid)','EXECUTE')
     OR NOT has_function_privilege('authenticated','public.get_mantigo_admin_financial_report_backend(uuid,timestamp with time zone,timestamp with time zone)','EXECUTE')
     OR NOT has_function_privilege('authenticated','public.expire_stale_mantigo_rides_backend(uuid,integer)','EXECUTE')
     OR NOT has_function_privilege('authenticated','public.settle_mantigo_captain_backend(uuid,text,text)','EXECUTE')
     OR NOT has_function_privilege('authenticated','public.get_mantigo_captain_earnings_backend(uuid)','EXECUTE') THEN
    RAISE EXCEPTION 'RC935_MANTIGO_AUTHENTICATED_RPC_GRANTS_MISSING';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_proc p
    WHERE p.oid='public.get_mantigo_admin_dashboard_backend(uuid)'::regprocedure
      AND p.proconfig @> ARRAY['search_path=""']
  ) OR NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_proc p
    WHERE p.oid='public.get_mantigo_admin_financial_report_backend(uuid,timestamp with time zone,timestamp with time zone)'::regprocedure
      AND p.proconfig @> ARRAY['search_path=""']
  ) OR NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_proc p
    WHERE p.oid='public.expire_stale_mantigo_rides_backend(uuid,integer)'::regprocedure
      AND p.proconfig @> ARRAY['search_path=""']
  ) OR NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_proc p
    WHERE p.oid='public.settle_mantigo_captain_backend(uuid,text,text)'::regprocedure
      AND p.proconfig @> ARRAY['search_path=""']
  ) OR NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_proc p
    WHERE p.oid='public.get_mantigo_captain_earnings_backend(uuid)'::regprocedure
      AND p.proconfig @> ARRAY['search_path=""']
  ) THEN
    RAISE EXCEPTION 'RC935_MANTIGO_SECURITY_DEFINER_SEARCH_PATH_NOT_EMPTY';
  END IF;
END;
$test$;

ROLLBACK;
SELECT 'RC935 MantiGO registry + canonical finance integration: PASS' AS result;
