DO $checks$
DECLARE
  v_result text;
BEGIN
  IF has_table_privilege('anon', 'public.jobs', 'SELECT')
     OR has_table_privilege('anon', 'public.businesses', 'SELECT')
     OR has_table_privilege('anon', 'public.tenants', 'SELECT')
     OR has_table_privilege('anon', 'public.branches', 'SELECT') THEN
    RAISE EXCEPTION 'RC933_ANON_DIRECT_PRIVATE_TABLE_READ_WAS_GRANTED';
  END IF;

  IF NOT has_function_privilege('anon', 'public.get_public_business_jobs(uuid)', 'EXECUTE') THEN
    RAISE EXCEPTION 'RC933_ANON_RPC_EXECUTE_MISSING';
  END IF;
  IF NOT has_function_privilege('authenticated', 'public.get_public_business_jobs(uuid)', 'EXECUTE') THEN
    RAISE EXCEPTION 'RC933_AUTHENTICATED_RPC_EXECUTE_MISSING';
  END IF;

  SELECT pg_get_function_result('public.get_public_business_jobs(uuid)'::regprocedure)
    INTO v_result;
  IF position('owner_user_id' IN v_result) > 0
     OR position('tenant_id' IN v_result) > 0
     OR position('employer_phone' IN v_result) > 0
     OR position('employer_name' IN v_result) > 0
     OR position('business_id' IN v_result) > 0 THEN
    RAISE EXCEPTION 'RC933_PRIVATE_JOB_COLUMNS_EXPOSED: %', v_result;
  END IF;
END
$checks$;

SET ROLE anon;
DO $anon_checks$
DECLARE
  v_count integer;
BEGIN
  SELECT count(*) INTO v_count
  FROM public.get_public_business_jobs('d0000000-0000-4000-8000-000000000001');
  IF v_count <> 1 THEN
    RAISE EXCEPTION 'RC933_ANON_PUBLIC_BUSINESS_JOB_COUNT_EXPECTED_1_GOT_%', v_count;
  END IF;

  IF EXISTS (
    SELECT 1
    FROM public.get_public_business_jobs('d0000000-0000-4000-8000-000000000001')
    WHERE id IN (
      'a0000000-0000-4000-8000-000000000002',
      'a0000000-0000-4000-8000-000000000003'
    )
  ) THEN
    RAISE EXCEPTION 'RC933_ANON_INACTIVE_OR_CROSS_BUSINESS_JOB_EXPOSED';
  END IF;

  SELECT count(*) INTO v_count
  FROM public.get_public_business_jobs('d0000000-0000-4000-8000-000000000002');
  IF v_count <> 1 THEN
    RAISE EXCEPTION 'RC933_ANON_SECOND_PUBLIC_BUSINESS_JOB_COUNT_EXPECTED_1_GOT_%', v_count;
  END IF;

  SELECT count(*) INTO v_count
  FROM public.get_public_business_jobs('d0000000-0000-4000-8000-000000000003');
  IF v_count <> 0 THEN
    RAISE EXCEPTION 'RC933_UNPUBLISHED_BUSINESS_JOB_WAS_EXPOSED';
  END IF;

  SELECT count(*) INTO v_count
  FROM public.get_public_business_jobs('d0000000-0000-4000-8000-000000000004');
  IF v_count <> 0 THEN
    RAISE EXCEPTION 'RC933_INACTIVE_BUSINESS_JOB_WAS_EXPOSED';
  END IF;

  SELECT count(*) INTO v_count
  FROM public.get_public_business_jobs('d0000000-0000-4000-8000-000000000005');
  IF v_count <> 0 THEN
    RAISE EXCEPTION 'RC933_OPERATIONALLY_PAUSED_BUSINESS_JOB_WAS_EXPOSED';
  END IF;

  SELECT count(*) INTO v_count
  FROM public.get_public_business_jobs('d0000000-0000-4000-8000-000000000006');
  IF v_count <> 0 THEN
    RAISE EXCEPTION 'RC933_TEST_TENANT_JOB_WAS_EXPOSED';
  END IF;

  SELECT count(*) INTO v_count
  FROM public.get_public_business_jobs('d0000000-0000-4000-8000-000000000007');
  IF v_count <> 0 THEN
    RAISE EXCEPTION 'RC933_INACTIVE_TENANT_JOB_WAS_EXPOSED';
  END IF;

  SELECT count(*) INTO v_count
  FROM public.get_public_business_jobs(NULL);
  IF v_count <> 0 THEN
    RAISE EXCEPTION 'RC933_NULL_BUSINESS_FILTER_RETURNED_ROWS';
  END IF;
END
$anon_checks$;
RESET ROLE;

SET ROLE authenticated;
DO $authenticated_checks$
DECLARE
  v_count integer;
BEGIN
  SELECT count(*) INTO v_count
  FROM public.get_public_business_jobs('d0000000-0000-4000-8000-000000000002');
  IF v_count <> 1 THEN
    RAISE EXCEPTION 'RC933_AUTHENTICATED_PUBLIC_JOB_COUNT_EXPECTED_1_GOT_%', v_count;
  END IF;
END
$authenticated_checks$;
RESET ROLE;
