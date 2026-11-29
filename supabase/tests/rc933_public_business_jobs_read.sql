DO $checks$
DECLARE
  v_result text;
BEGIN
  IF has_table_privilege('anon', 'public.jobs', 'SELECT') THEN
    RAISE EXCEPTION 'RC933_ANON_DIRECT_JOBS_READ_WAS_GRANTED';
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
    RAISE EXCEPTION 'RC933_ANON_ACTIVE_JOB_COUNT_EXPECTED_1_GOT_%', v_count;
  END IF;

  IF EXISTS (
    SELECT 1
    FROM public.get_public_business_jobs('d0000000-0000-4000-8000-000000000001')
    WHERE id = 'a0000000-0000-4000-8000-000000000002'
  ) THEN
    RAISE EXCEPTION 'RC933_ANON_INACTIVE_JOB_WAS_EXPOSED';
  END IF;

  SELECT count(*) INTO v_count
  FROM public.get_public_business_jobs('d0000000-0000-4000-8000-000000000099');
  IF v_count <> 0 THEN
    RAISE EXCEPTION 'RC933_ANON_CROSS_BUSINESS_SCOPE_FAILED';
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
    RAISE EXCEPTION 'RC933_AUTHENTICATED_ACTIVE_JOB_COUNT_EXPECTED_1_GOT_%', v_count;
  END IF;
END
$authenticated_checks$;
RESET ROLE;
