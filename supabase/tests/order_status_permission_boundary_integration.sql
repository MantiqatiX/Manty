-- Run only against the disposable order-status fixture after the forward migration.
DO $acl_preflight$
DECLARE
  v_oid oid := pg_catalog.to_regprocedure(
    'public.update_order_status_backend(uuid,character varying,uuid,character varying,text)'
  );
  v_config text[];
  v_definer boolean;
BEGIN
  IF v_oid IS NULL THEN RAISE EXCEPTION 'TEST_FAILED: status RPC missing'; END IF;
  SELECT p.proconfig,p.prosecdef INTO v_config,v_definer
  FROM pg_catalog.pg_proc p WHERE p.oid=v_oid;
  IF NOT v_definer OR NOT ('search_path=""' = ANY(coalesce(v_config,ARRAY[]::text[]))) THEN
    RAISE EXCEPTION 'TEST_FAILED: status RPC must be SECURITY DEFINER with empty search_path';
  END IF;
  IF NOT pg_catalog.has_function_privilege('authenticated',v_oid,'EXECUTE')
     OR NOT pg_catalog.has_function_privilege('service_role',v_oid,'EXECUTE')
     OR pg_catalog.has_function_privilege('anon',v_oid,'EXECUTE') THEN
    RAISE EXCEPTION 'TEST_FAILED: status RPC ACL boundary mismatch';
  END IF;
END;
$acl_preflight$;

SET ROLE authenticated;

DO $identity_guards$
DECLARE
  rejected boolean;
BEGIN
  PERFORM pg_catalog.set_config('request.jwt.claim.sub','40000000-0000-4000-8000-000000000001',false);
  PERFORM pg_catalog.set_config('request.jwt.claims','{"sub":"40000000-0000-4000-8000-000000000001","role":"authenticated"}',false);
  rejected:=false;
  BEGIN
    PERFORM public.update_order_status_backend('30000000-0000-4000-8000-000000000001','tenant-a','40000000-0000-4000-8000-000000000001','CONFIRMED',NULL);
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM <> 'AUTH_MISMATCH' THEN RAISE; END IF;
    rejected:=true;
  END;
  IF NOT rejected THEN RAISE EXCEPTION 'TEST_FAILED: missing anonymous claim accepted'; END IF;

  PERFORM pg_catalog.set_config('request.jwt.claims','{"sub":"40000000-0000-4000-8000-000000000001","role":"authenticated","is_anonymous":true}',false);
  rejected:=false;
  BEGIN
    PERFORM public.update_order_status_backend('30000000-0000-4000-8000-000000000001','tenant-a','40000000-0000-4000-8000-000000000001','CONFIRMED',NULL);
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM <> 'AUTH_MISMATCH' THEN RAISE; END IF;
    rejected:=true;
  END;
  IF NOT rejected THEN RAISE EXCEPTION 'TEST_FAILED: anonymous Auth session accepted'; END IF;

  PERFORM pg_catalog.set_config('request.jwt.claims','{"sub":"40000000-0000-4000-8000-000000000001","role":"authenticated","is_anonymous":false}',false);
  rejected:=false;
  BEGIN
    PERFORM public.update_order_status_backend('30000000-0000-4000-8000-000000000001','tenant-a','40000000-0000-4000-8000-000000000002','CONFIRMED',NULL);
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM <> 'AUTH_MISMATCH' THEN RAISE; END IF;
    rejected:=true;
  END;
  IF NOT rejected THEN RAISE EXCEPTION 'TEST_FAILED: caller identity mismatch accepted'; END IF;
END;
$identity_guards$;

DO $authorized_updates$
DECLARE
  result jsonb;
  history_count integer;
  history_reason text;
BEGIN
  PERFORM pg_catalog.set_config('request.jwt.claim.sub','40000000-0000-4000-8000-000000000001',false);
  PERFORM pg_catalog.set_config('request.jwt.claims','{"sub":"40000000-0000-4000-8000-000000000001","role":"authenticated","is_anonymous":false}',false);

  -- Matching manager may confirm its own branch's order.
  result:=public.update_order_status_backend('30000000-0000-4000-8000-000000000001','tenant-a','40000000-0000-4000-8000-000000000001','CONFIRMED','approved');
  IF result->>'status'<>'CONFIRMED' THEN RAISE EXCEPTION 'TEST_FAILED: scoped manager cannot update own branch'; END IF;
  SELECT count(*),max(reason) INTO history_count,history_reason FROM public.order_status_history WHERE order_id='30000000-0000-4000-8000-000000000001';
  IF history_count<>1 OR history_reason<>'approved' THEN RAISE EXCEPTION 'TEST_FAILED: status history not recorded atomically'; END IF;
END;
$authorized_updates$;

DO $permission_matrix$
DECLARE
  rejected boolean;
  actor uuid;
  order_id uuid;
BEGIN
  -- Cross-branch order denied for the branch-A manager.
  PERFORM pg_catalog.set_config('request.jwt.claim.sub','40000000-0000-4000-8000-000000000001',false);
  PERFORM pg_catalog.set_config('request.jwt.claims','{"sub":"40000000-0000-4000-8000-000000000001","role":"authenticated","is_anonymous":false}',false);
  rejected:=false;
  BEGIN
    PERFORM public.update_order_status_backend('30000000-0000-4000-8000-000000000002','tenant-a','40000000-0000-4000-8000-000000000001','CONFIRMED',NULL);
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM<>'INVALID_ORDER_TRANSITION' THEN RAISE; END IF;
    rejected:=true;
  END;
  IF NOT rejected OR (SELECT status FROM public.orders WHERE id='30000000-0000-4000-8000-000000000002')<>'PENDING' THEN
    RAISE EXCEPTION 'TEST_FAILED: cross-branch write was not denied safely';
  END IF;

  -- ADMIN from another business must not inherit access through the tenant.
  PERFORM pg_catalog.set_config('request.jwt.claim.sub','40000000-0000-4000-8000-000000000002',false);
  PERFORM pg_catalog.set_config('request.jwt.claims','{"sub":"40000000-0000-4000-8000-000000000002","role":"authenticated","is_anonymous":false}',false);
  rejected:=false;
  BEGIN
    PERFORM public.update_order_status_backend('30000000-0000-4000-8000-000000000002','tenant-a','40000000-0000-4000-8000-000000000002','CONFIRMED',NULL);
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM<>'INVALID_ORDER_TRANSITION' THEN RAISE; END IF;
    rejected:=true;
  END;
  IF NOT rejected THEN RAISE EXCEPTION 'TEST_FAILED: other-business ADMIN changed order'; END IF;

  -- An OWNER with only a branch binding and no business binding is not a
  -- tenant-wide owner; matching branch text must not cross business boundaries.
  PERFORM pg_catalog.set_config('request.jwt.claim.sub','40000000-0000-4000-8000-000000000013',false);
  PERFORM pg_catalog.set_config('request.jwt.claims','{"sub":"40000000-0000-4000-8000-000000000013","role":"authenticated","is_anonymous":false}',false);
  rejected:=false;
  BEGIN
    PERFORM public.update_order_status_backend('30000000-0000-4000-8000-000000000017','tenant-a','40000000-0000-4000-8000-000000000013','CONFIRMED',NULL);
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM<>'INVALID_ORDER_TRANSITION' THEN RAISE; END IF;
    rejected:=true;
  END;
  IF NOT rejected OR (SELECT status FROM public.orders WHERE id='30000000-0000-4000-8000-000000000017')<>'PENDING' THEN
    RAISE EXCEPTION 'TEST_FAILED: partially scoped OWNER crossed business boundary';
  END IF;

  -- Malformed scalar permission shapes fail closed rather than defaulting to write.
  PERFORM pg_catalog.set_config('request.jwt.claim.sub','40000000-0000-4000-8000-000000000015',false);
  PERFORM pg_catalog.set_config('request.jwt.claims','{"sub":"40000000-0000-4000-8000-000000000015","role":"authenticated","is_anonymous":false}',false);
  rejected:=false;
  BEGIN
    PERFORM public.update_order_status_backend('30000000-0000-4000-8000-000000000019','tenant-a','40000000-0000-4000-8000-000000000015','CONFIRMED',NULL);
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM<>'INVALID_ORDER_TRANSITION' THEN RAISE; END IF;
    rejected:=true;
  END;
  IF NOT rejected OR (SELECT status FROM public.orders WHERE id='30000000-0000-4000-8000-000000000019')<>'PENDING' THEN
    RAISE EXCEPTION 'TEST_FAILED: malformed ORDERS permission shape was accepted';
  END IF;

  -- A business- and branch-scoped OWNER retains access only to that exact scope.
  PERFORM pg_catalog.set_config('request.jwt.claim.sub','40000000-0000-4000-8000-000000000014',false);
  PERFORM pg_catalog.set_config('request.jwt.claims','{"sub":"40000000-0000-4000-8000-000000000014","role":"authenticated","is_anonymous":false}',false);
  IF (public.update_order_status_backend('30000000-0000-4000-8000-000000000018','tenant-a','40000000-0000-4000-8000-000000000014','CONFIRMED',NULL)->>'status')<>'CONFIRMED' THEN
    RAISE EXCEPTION 'TEST_FAILED: exact business-and-branch OWNER membership was denied';
  END IF;

    -- Legacy permission flags, including read-only, are enforced.
  actor:='40000000-0000-4000-8000-000000000003'; order_id:='30000000-0000-4000-8000-000000000004';
  PERFORM pg_catalog.set_config('request.jwt.claim.sub',actor::text,false);
  PERFORM pg_catalog.set_config('request.jwt.claims',pg_catalog.jsonb_build_object('sub',actor::text,'role','authenticated','is_anonymous',false)::text,false);
  rejected:=false;
  BEGIN
    PERFORM public.update_order_status_backend(order_id,'tenant-a',actor,'CONFIRMED',NULL);
  EXCEPTION WHEN OTHERS THEN IF SQLERRM<>'INVALID_ORDER_TRANSITION' THEN RAISE; END IF; rejected:=true; END;
  IF NOT rejected THEN RAISE EXCEPTION 'TEST_FAILED: orders_update=false was ignored'; END IF;

  actor:='40000000-0000-4000-8000-000000000004'; order_id:='30000000-0000-4000-8000-000000000005';
  PERFORM pg_catalog.set_config('request.jwt.claim.sub',actor::text,false);
  PERFORM pg_catalog.set_config('request.jwt.claims',pg_catalog.jsonb_build_object('sub',actor::text,'role','authenticated','is_anonymous',false)::text,false);
  rejected:=false;
  BEGIN
    PERFORM public.update_order_status_backend(order_id,'tenant-a',actor,'CONFIRMED',NULL);
  EXCEPTION WHEN OTHERS THEN IF SQLERRM<>'INVALID_ORDER_TRANSITION' THEN RAISE; END IF; rejected:=true; END;
  IF NOT rejected THEN RAISE EXCEPTION 'TEST_FAILED: read-only membership changed order'; END IF;

  actor:='40000000-0000-4000-8000-000000000005'; order_id:='30000000-0000-4000-8000-000000000006';
  PERFORM pg_catalog.set_config('request.jwt.claim.sub',actor::text,false);
  PERFORM pg_catalog.set_config('request.jwt.claims',pg_catalog.jsonb_build_object('sub',actor::text,'role','authenticated','is_anonymous',false)::text,false);
  rejected:=false;
  BEGIN
    PERFORM public.update_order_status_backend(order_id,'tenant-a',actor,'CONFIRMED',NULL);
  EXCEPTION WHEN OTHERS THEN IF SQLERRM<>'INVALID_ORDER_TRANSITION' THEN RAISE; END IF; rejected:=true; END;
  IF NOT rejected THEN RAISE EXCEPTION 'TEST_FAILED: modules.ORDERS=false was ignored'; END IF;

  -- Array module grants require one write capability.
  actor:='40000000-0000-4000-8000-000000000006'; order_id:='30000000-0000-4000-8000-000000000007';
  PERFORM pg_catalog.set_config('request.jwt.claim.sub',actor::text,false);
  PERFORM pg_catalog.set_config('request.jwt.claims',pg_catalog.jsonb_build_object('sub',actor::text,'role','authenticated','is_anonymous',false)::text,false);
  rejected:=false;
  BEGIN
    PERFORM public.update_order_status_backend(order_id,'tenant-a',actor,'CONFIRMED',NULL);
  EXCEPTION WHEN OTHERS THEN IF SQLERRM<>'INVALID_ORDER_TRANSITION' THEN RAISE; END IF; rejected:=true; END;
  IF NOT rejected THEN RAISE EXCEPTION 'TEST_FAILED: array view-only permission was ignored'; END IF;

  actor:='40000000-0000-4000-8000-000000000007'; order_id:='30000000-0000-4000-8000-000000000008';
  PERFORM pg_catalog.set_config('request.jwt.claim.sub',actor::text,false);
  PERFORM pg_catalog.set_config('request.jwt.claims',pg_catalog.jsonb_build_object('sub',actor::text,'role','authenticated','is_anonymous',false)::text,false);
  IF (public.update_order_status_backend(order_id,'tenant-a',actor,'CONFIRMED',NULL)->>'status')<>'CONFIRMED' THEN
    RAISE EXCEPTION 'TEST_FAILED: array update grant was not honored';
  END IF;

  -- Object module grants require an explicit write key.
  actor:='40000000-0000-4000-8000-000000000008'; order_id:='30000000-0000-4000-8000-000000000009';
  PERFORM pg_catalog.set_config('request.jwt.claim.sub',actor::text,false);
  PERFORM pg_catalog.set_config('request.jwt.claims',pg_catalog.jsonb_build_object('sub',actor::text,'role','authenticated','is_anonymous',false)::text,false);
  rejected:=false;
  BEGIN
    PERFORM public.update_order_status_backend(order_id,'tenant-a',actor,'CONFIRMED',NULL);
  EXCEPTION WHEN OTHERS THEN IF SQLERRM<>'INVALID_ORDER_TRANSITION' THEN RAISE; END IF; rejected:=true; END;
  IF NOT rejected THEN RAISE EXCEPTION 'TEST_FAILED: object view-only permission was ignored'; END IF;

  actor:='40000000-0000-4000-8000-000000000009'; order_id:='30000000-0000-4000-8000-000000000010';
  PERFORM pg_catalog.set_config('request.jwt.claim.sub',actor::text,false);
  PERFORM pg_catalog.set_config('request.jwt.claims',pg_catalog.jsonb_build_object('sub',actor::text,'role','authenticated','is_anonymous',false)::text,false);
  IF (public.update_order_status_backend(order_id,'tenant-a',actor,'CONFIRMED',NULL)->>'status')<>'CONFIRMED' THEN
    RAISE EXCEPTION 'TEST_FAILED: object update grant was not honored';
  END IF;

  actor:='40000000-0000-4000-8000-000000000011'; order_id:='30000000-0000-4000-8000-000000000013';
  PERFORM pg_catalog.set_config('request.jwt.claim.sub',actor::text,false);
  PERFORM pg_catalog.set_config('request.jwt.claims',pg_catalog.jsonb_build_object('sub',actor::text,'role','authenticated','is_anonymous',false)::text,false);
  IF (public.update_order_status_backend(order_id,'tenant-a',actor,'CONFIRMED',NULL)->>'status')<>'CONFIRMED' THEN
    RAISE EXCEPTION 'TEST_FAILED: array manage grant was not honored';
  END IF;

  actor:='40000000-0000-4000-8000-000000000012'; order_id:='30000000-0000-4000-8000-000000000014';
  PERFORM pg_catalog.set_config('request.jwt.claim.sub',actor::text,false);
  PERFORM pg_catalog.set_config('request.jwt.claims',pg_catalog.jsonb_build_object('sub',actor::text,'role','authenticated','is_anonymous',false)::text,false);
  IF (public.update_order_status_backend(order_id,'tenant-a',actor,'CONFIRMED',NULL)->>'status')<>'CONFIRMED' THEN
    RAISE EXCEPTION 'TEST_FAILED: object write grant was not honored';
  END IF;

  -- An unscoped tenant OWNER keeps its prior tenant-wide scope.
  actor:='40000000-0000-4000-8000-000000000010';
  PERFORM pg_catalog.set_config('request.jwt.claim.sub',actor::text,false);
  PERFORM pg_catalog.set_config('request.jwt.claims',pg_catalog.jsonb_build_object('sub',actor::text,'role','authenticated','is_anonymous',false)::text,false);
  IF (public.update_order_status_backend('30000000-0000-4000-8000-000000000003','tenant-a',actor,'CONFIRMED',NULL)->>'status')<>'CONFIRMED' THEN
    RAISE EXCEPTION 'TEST_FAILED: tenant-wide OWNER scope was lost';
  END IF;
END;
$permission_matrix$;

DO $customer_cancellation$
DECLARE
  result jsonb;
  rejected boolean;
BEGIN
  -- A customer without a seller membership may cancel their own pending order.
  PERFORM pg_catalog.set_config('request.jwt.claim.sub','50000000-0000-4000-8000-000000000001',false);
  PERFORM pg_catalog.set_config('request.jwt.claims','{"sub":"50000000-0000-4000-8000-000000000001","role":"authenticated","is_anonymous":false}',false);
  result:=public.update_order_status_backend('30000000-0000-4000-8000-000000000011','tenant-a','50000000-0000-4000-8000-000000000001','CANCELLED','customer request');
  IF result->>'status'<>'CANCELLED' THEN RAISE EXCEPTION 'TEST_FAILED: own pending customer cancellation denied'; END IF;

  -- The same customer cannot cancel another customer's order.
  rejected:=false;
  BEGIN
    PERFORM public.update_order_status_backend('30000000-0000-4000-8000-000000000004','tenant-a','50000000-0000-4000-8000-000000000001','CANCELLED',NULL);
  EXCEPTION WHEN OTHERS THEN IF SQLERRM<>'INVALID_ORDER_TRANSITION' THEN RAISE; END IF; rejected:=true; END;
  IF NOT rejected THEN RAISE EXCEPTION 'TEST_FAILED: customer cancelled a different customer order'; END IF;

  -- Customer cancellation is pending-only.
  rejected:=false;
  BEGIN
    PERFORM public.update_order_status_backend('30000000-0000-4000-8000-000000000014','tenant-a','50000000-0000-4000-8000-000000000010','CANCELLED',NULL);
  EXCEPTION WHEN OTHERS THEN IF SQLERRM<>'INVALID_ORDER_TRANSITION' THEN RAISE; END IF; rejected:=true; END;
  IF NOT rejected THEN RAISE EXCEPTION 'TEST_FAILED: customer cancelled a confirmed order'; END IF;

  -- A paid order requires refund handling before cancellation.
  rejected:=false;
  BEGIN
    PERFORM public.update_order_status_backend('30000000-0000-4000-8000-000000000015','tenant-a','50000000-0000-4000-8000-000000000001','CANCELLED',NULL);
  EXCEPTION WHEN OTHERS THEN IF SQLERRM<>'ORDER_PAID_REQUIRES_REFUND_BEFORE_CANCELLATION' THEN RAISE; END IF; rejected:=true; END;
  IF NOT rejected THEN RAISE EXCEPTION 'TEST_FAILED: paid order cancelled without refund'; END IF;

  -- Invalid reason length is rejected before changing the order.
  rejected:=false;
  BEGIN
    PERFORM public.update_order_status_backend('30000000-0000-4000-8000-000000000012','tenant-a','50000000-0000-4000-8000-000000000001','CANCELLED',pg_catalog.repeat('x',501));
  EXCEPTION WHEN OTHERS THEN IF SQLERRM<>'REASON_TOO_LONG' THEN RAISE; END IF; rejected:=true; END;
  IF NOT rejected THEN RAISE EXCEPTION 'TEST_FAILED: oversized status reason accepted'; END IF;
END;
$customer_cancellation$;

RESET ROLE;

SET ROLE service_role;
DO $service_role_cannot_impersonate$
DECLARE rejected boolean;
BEGIN
  PERFORM pg_catalog.set_config('request.jwt.claim.sub','',false);
  PERFORM pg_catalog.set_config('request.jwt.claims','{"role":"service_role"}',false);
  rejected:=false;
  BEGIN
    PERFORM public.update_order_status_backend('30000000-0000-4000-8000-000000000001','tenant-a','40000000-0000-4000-8000-000000000001','CONFIRMED',NULL);
  EXCEPTION WHEN OTHERS THEN IF SQLERRM<>'AUTH_MISMATCH' THEN RAISE; END IF; rejected:=true; END;
  IF NOT rejected THEN RAISE EXCEPTION 'TEST_FAILED: service role impersonated an end user'; END IF;
END;
$service_role_cannot_impersonate$;
RESET ROLE;



-- Invalid transition stays rejected even for a caller with valid module permission.
DO $invalid_transition$
DECLARE rejected boolean;
BEGIN
  PERFORM pg_catalog.set_config('request.jwt.claim.sub','40000000-0000-4000-8000-000000000001',false);
  PERFORM pg_catalog.set_config('request.jwt.claims','{"sub":"40000000-0000-4000-8000-000000000001","role":"authenticated","is_anonymous":false}',false);
  rejected:=false;
  BEGIN
    PERFORM public.update_order_status_backend('30000000-0000-4000-8000-000000000001','tenant-a','40000000-0000-4000-8000-000000000001','DELIVERED',NULL);
  EXCEPTION WHEN OTHERS THEN IF SQLERRM<>'INVALID_ORDER_TRANSITION' THEN RAISE; END IF; rejected:=true; END;
  IF NOT rejected THEN RAISE EXCEPTION 'TEST_FAILED: invalid order transition accepted'; END IF;
END;
$invalid_transition$;

SELECT 'Order status permission and authenticated actor boundary: PASS' AS result;
