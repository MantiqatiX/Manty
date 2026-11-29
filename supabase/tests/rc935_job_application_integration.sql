DO $checks$
DECLARE
  v_owner text;
  v_superuser boolean;
  v_can_login boolean;
  v_bypass_rls boolean;
  v_inherit boolean;
BEGIN
  SELECT pg_get_userbyid(p.proowner), r.rolsuper, r.rolcanlogin,
         r.rolbypassrls, r.rolinherit
    INTO v_owner, v_superuser, v_can_login, v_bypass_rls, v_inherit
  FROM pg_proc AS p
  JOIN pg_roles AS r ON r.oid = p.proowner
  WHERE p.oid = 'public.submit_job_application_backend(uuid,uuid,text,text,text,text)'::regprocedure;

  IF v_owner <> 'mantiqatix_job_applicant'
     OR v_superuser
     OR v_can_login
     OR NOT v_bypass_rls
     OR v_inherit THEN
    RAISE EXCEPTION 'RC935_DEFINER_OWNER_PROFILE_INVALID';
  END IF;

  IF EXISTS (
    SELECT 1
    FROM pg_catalog.pg_auth_members AS am
    WHERE am.roleid = (SELECT oid FROM pg_catalog.pg_roles WHERE rolname = 'mantiqatix_job_applicant')
       OR am.member = (SELECT oid FROM pg_catalog.pg_roles WHERE rolname = 'mantiqatix_job_applicant')
  ) THEN
    RAISE EXCEPTION 'RC935_JOB_APPLICANT_ROLE_MEMBERSHIP_REMAINS';
  END IF;

  IF has_table_privilege(v_owner, 'public.jobs', 'SELECT')
     OR has_table_privilege(v_owner, 'public.job_applications', 'SELECT')
     OR has_table_privilege(v_owner, 'public.job_applications', 'INSERT')
     OR has_table_privilege(v_owner, 'public.jobs', 'INSERT')
     OR NOT has_column_privilege(v_owner, 'public.jobs', 'id', 'SELECT')
     OR NOT has_column_privilege(v_owner, 'public.jobs', 'is_active', 'SELECT')
     OR NOT has_column_privilege(v_owner, 'public.jobs', 'id', 'UPDATE')
     OR has_column_privilege(v_owner, 'public.jobs', 'is_active', 'UPDATE')
     OR has_table_privilege(v_owner, 'public.jobs', 'UPDATE')
     OR NOT has_column_privilege(v_owner, 'public.job_applications', 'job_id', 'SELECT')
     OR NOT has_column_privilege(v_owner, 'public.job_applications', 'applicant_user_id', 'SELECT')
     OR NOT has_column_privilege(v_owner, 'public.job_applications', 'job_id', 'INSERT')
     OR NOT has_column_privilege(v_owner, 'public.job_applications', 'applicant_phone', 'INSERT')
     OR has_column_privilege(v_owner, 'public.job_applications', 'applicant_name', 'SELECT')
     OR has_column_privilege(v_owner, 'public.job_applications', 'applicant_phone', 'SELECT')
     OR has_schema_privilege(v_owner, 'public', 'CREATE')
     OR NOT has_function_privilege(v_owner, 'auth.uid()', 'EXECUTE')
     OR NOT has_function_privilege(v_owner, 'auth.jwt()', 'EXECUTE') THEN
    RAISE EXCEPTION 'RC935_DEFINER_COLUMN_PRIVILEGE_PROFILE_INVALID';
  END IF;

  IF has_function_privilege('anon', 'public.submit_job_application_backend(uuid,uuid,text,text,text,text)', 'EXECUTE') THEN
    RAISE EXCEPTION 'RC935_ANON_FUNCTION_EXECUTE_WAS_GRANTED';
  END IF;
  IF NOT has_function_privilege('authenticated', 'public.submit_job_application_backend(uuid,uuid,text,text,text,text)', 'EXECUTE') THEN
    RAISE EXCEPTION 'RC935_AUTHENTICATED_FUNCTION_EXECUTE_MISSING';
  END IF;
  IF has_table_privilege('authenticated', 'public.job_applications', 'INSERT') THEN
    RAISE EXCEPTION 'RC935_DIRECT_APPLICATION_INSERT_WAS_GRANTED';
  END IF;
END
$checks$;

SET ROLE authenticated;
DO $behavior$
DECLARE
  v_actor uuid := 'c0000000-0000-4000-8000-000000000003';
  v_payload jsonb;
  v_rejected boolean;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', v_actor::text, false);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', v_actor::text, 'is_anonymous', false)::text, false);

  -- A confirmed Auth user can apply to an active job.
  v_payload := public.submit_job_application_backend(
    v_actor, 'a0000000-0000-4000-8000-000000000001',
    'Applicant', '+201000000000', 'Experience', 'CV'
  );
  IF v_payload->>'status' <> 'SUBMITTED' THEN
    RAISE EXCEPTION 'RC935_CONFIRMED_USER_ACTIVE_APPLICATION_FAILED: %', v_payload;
  END IF;

  -- Duplicate submission remains idempotent.
  v_payload := public.submit_job_application_backend(
    v_actor, 'a0000000-0000-4000-8000-000000000001',
    'Applicant', '+201000000000', 'Experience', 'CV'
  );
  IF v_payload->>'status' <> 'ALREADY_APPLIED' THEN
    RAISE EXCEPTION 'RC935_DUPLICATE_APPLICATION_NOT_IDEMPOTENT: %', v_payload;
  END IF;


  -- Anonymous Auth sessions are explicitly denied.
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', v_actor::text, 'is_anonymous', true)::text, false);
  v_rejected := false;
  BEGIN
    PERFORM public.submit_job_application_backend(
      v_actor, 'a0000000-0000-4000-8000-000000000001',
      'Applicant', '+201000000000', 'Experience', 'CV'
    );
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM = 'AUTHENTICATED_USER_REQUIRED' THEN v_rejected := true; ELSE RAISE; END IF;
  END;
  IF NOT v_rejected THEN
    RAISE EXCEPTION 'RC935_ANONYMOUS_AUTH_APPLICATION_WAS_ALLOWED';
  END IF;

  -- Missing is_anonymous claim fails closed.
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', v_actor::text)::text, false);
  v_rejected := false;
  BEGIN
    PERFORM public.submit_job_application_backend(
      v_actor, 'a0000000-0000-4000-8000-000000000001',
      'Applicant', '+201000000000', 'Experience', 'CV'
    );
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM = 'AUTHENTICATED_USER_REQUIRED' THEN v_rejected := true; ELSE RAISE; END IF;
  END;
  IF NOT v_rejected THEN
    RAISE EXCEPTION 'RC935_MISSING_ANONYMOUS_CLAIM_WAS_ALLOWED';
  END IF;

  -- Confirmed Auth still cannot spoof another applicant identity.
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', v_actor::text, 'is_anonymous', false)::text, false);
  v_rejected := false;
  BEGIN
    PERFORM public.submit_job_application_backend(
      'c0000000-0000-4000-8000-000000000004',
      'a0000000-0000-4000-8000-000000000001',
      'Applicant', '+201000000000', 'Experience', 'CV'
    );
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM = 'AUTH_USER_MISMATCH' THEN v_rejected := true; ELSE RAISE; END IF;
  END;
  IF NOT v_rejected THEN
    RAISE EXCEPTION 'RC935_SPOOFED_APPLICANT_ID_WAS_ALLOWED';
  END IF;

  -- Direct RPC callers cannot bypass the frontend's payload-size limits.
  v_rejected := false;
  BEGIN
    PERFORM public.submit_job_application_backend(
      v_actor, 'a0000000-0000-4000-8000-000000000001',
      repeat('N', 121), '+201000000000', 'Experience', 'CV'
    );
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM = 'APPLICANT_NAME_TOO_LONG' THEN v_rejected := true; ELSE RAISE; END IF;
  END;
  IF NOT v_rejected THEN RAISE EXCEPTION 'RC935_OVERSIZED_APPLICANT_NAME_WAS_ALLOWED'; END IF;

  v_rejected := false;
  BEGIN
    PERFORM public.submit_job_application_backend(
      v_actor, 'a0000000-0000-4000-8000-000000000001',
      'Applicant', repeat('1', 31), 'Experience', 'CV'
    );
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM = 'APPLICANT_PHONE_TOO_LONG' THEN v_rejected := true; ELSE RAISE; END IF;
  END;
  IF NOT v_rejected THEN RAISE EXCEPTION 'RC935_OVERSIZED_APPLICANT_PHONE_WAS_ALLOWED'; END IF;

  v_rejected := false;
  BEGIN
    PERFORM public.submit_job_application_backend(
      v_actor, 'a0000000-0000-4000-8000-000000000001',
      'Applicant', '+201000000000', repeat('Q', 2001), 'CV'
    );
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM = 'QUALIFICATIONS_TOO_LONG' THEN v_rejected := true; ELSE RAISE; END IF;
  END;
  IF NOT v_rejected THEN RAISE EXCEPTION 'RC935_OVERSIZED_QUALIFICATIONS_WAS_ALLOWED'; END IF;

  v_rejected := false;
  BEGIN
    PERFORM public.submit_job_application_backend(
      v_actor, 'a0000000-0000-4000-8000-000000000001',
      'Applicant', '+201000000000', 'Experience', repeat('C', 4001)
    );
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM = 'CV_SUMMARY_TOO_LONG' THEN v_rejected := true; ELSE RAISE; END IF;
  END;
  IF NOT v_rejected THEN RAISE EXCEPTION 'RC935_OVERSIZED_CV_SUMMARY_WAS_ALLOWED'; END IF;

  -- Missing jobs and inactive jobs are still rejected.
  v_rejected := false;
  BEGIN
    PERFORM public.submit_job_application_backend(
      v_actor, 'a0000000-0000-4000-8000-000000000099',
      'Applicant', '+201000000000', 'Experience', 'CV'
    );
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM = 'JOB_NOT_FOUND' THEN v_rejected := true; ELSE RAISE; END IF;
  END;
  IF NOT v_rejected THEN RAISE EXCEPTION 'RC935_MISSING_JOB_WAS_ALLOWED'; END IF;

  v_rejected := false;
  BEGIN
    PERFORM public.submit_job_application_backend(
      v_actor, 'a0000000-0000-4000-8000-000000000002',
      'Applicant', '+201000000000', 'Experience', 'CV'
    );
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM = 'JOB_NOT_ACTIVE' THEN v_rejected := true; ELSE RAISE; END IF;
  END;
  IF NOT v_rejected THEN RAISE EXCEPTION 'RC935_INACTIVE_JOB_WAS_ALLOWED'; END IF;

END
$behavior$;
RESET ROLE;

DO $persisted$
DECLARE
  v_count integer;
BEGIN
  SELECT count(*) INTO v_count FROM public.job_applications;
  IF v_count <> 1 THEN
    RAISE EXCEPTION 'RC935_REJECTED_APPLICATIONS_WERE_PERSISTED: count=%', v_count;
  END IF;
END
$persisted$;

-- A previous application remains idempotent after the employer closes the job.
INSERT INTO public.job_applications (
  job_id, applicant_user_id, applicant_name, applicant_phone, qualifications, cv_summary_text
) VALUES (
  'a0000000-0000-4000-8000-000000000002',
  'c0000000-0000-4000-8000-000000000003',
  'Applicant', '+201000000000', 'Experience', 'CV'
);

SET ROLE authenticated;
DO $closed_retry$
DECLARE
  v_actor uuid := 'c0000000-0000-4000-8000-000000000003';
  v_payload jsonb;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', v_actor::text, false);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', v_actor::text, 'is_anonymous', false)::text, false);
  v_payload := public.submit_job_application_backend(
    v_actor, 'a0000000-0000-4000-8000-000000000002',
    'Applicant', '+201000000000', 'Experience', 'CV'
  );
  IF v_payload->>'status' <> 'ALREADY_APPLIED' THEN
    RAISE EXCEPTION 'RC935_CLOSED_JOB_RETRY_NOT_IDEMPOTENT: %', v_payload;
  END IF;
END
$closed_retry$;
RESET ROLE;

SELECT 'RC935_CONFIRMED_AUTH_APPLICATION_PASS' AS result;
