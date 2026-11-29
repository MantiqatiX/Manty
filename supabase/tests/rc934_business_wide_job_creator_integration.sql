DO $checks$
DECLARE
  v_owner text;
  v_owner_is_superuser boolean;
  v_owner_can_login boolean;
  v_owner_can_create_roles boolean;
  v_owner_can_create_db boolean;
  v_owner_inherits boolean;
  v_owner_bypasses_rls boolean;
BEGIN
  SELECT pg_get_userbyid(p.proowner), r.rolsuper, r.rolcanlogin,
         r.rolcreaterole, r.rolcreatedb, r.rolinherit, r.rolbypassrls
    INTO v_owner, v_owner_is_superuser, v_owner_can_login,
         v_owner_can_create_roles, v_owner_can_create_db, v_owner_inherits,
         v_owner_bypasses_rls
  FROM pg_proc AS p
  JOIN pg_roles AS r ON r.oid = p.proowner
  WHERE p.oid = 'public.create_job_backend(uuid,text,varchar,uuid,text,text,text,text,text,text,text,text)'::regprocedure;

  IF v_owner <> 'mantiqatix_job_creator'
     OR v_owner_is_superuser
     OR v_owner_can_login
     OR v_owner_can_create_roles
     OR v_owner_can_create_db
     OR v_owner_inherits
     OR NOT v_owner_bypasses_rls THEN
    RAISE EXCEPTION 'RC934_DEFINER_OWNER_PROFILE_INVALID';
  END IF;

  IF has_table_privilege(v_owner, 'public.user_memberships', 'SELECT')
     OR has_table_privilege(v_owner, 'public.jobs', 'INSERT')
     OR has_table_privilege(v_owner, 'public.jobs', 'SELECT')
     OR has_table_privilege(v_owner, 'public.jobs', 'UPDATE')
     OR has_table_privilege(v_owner, 'public.jobs', 'DELETE')
     OR has_table_privilege(v_owner, 'public.user_memberships', 'INSERT')
     OR has_table_privilege(v_owner, 'public.user_memberships', 'UPDATE')
     OR has_table_privilege(v_owner, 'public.user_memberships', 'DELETE')
     OR NOT has_column_privilege(v_owner, 'public.user_memberships', 'user_id', 'SELECT')
     OR NOT has_column_privilege(v_owner, 'public.user_memberships', 'tenant_id', 'SELECT')
     OR NOT has_column_privilege(v_owner, 'public.user_memberships', 'branch_id', 'SELECT')
     OR NOT has_column_privilege(v_owner, 'public.user_memberships', 'role', 'SELECT')
     OR has_column_privilege(v_owner, 'public.user_memberships', 'permissions', 'SELECT')
     OR NOT has_column_privilege(v_owner, 'public.jobs', 'id', 'INSERT')
     OR NOT has_column_privilege(v_owner, 'public.jobs', 'owner_user_id', 'INSERT')
     OR NOT has_column_privilege(v_owner, 'public.jobs', 'business_id', 'INSERT')
     OR has_column_privilege(v_owner, 'public.jobs', 'is_active', 'INSERT')
          OR has_column_privilege(v_owner, 'public.jobs', 'employer_name', 'INSERT')
     OR has_column_privilege(v_owner, 'public.jobs', 'employer_phone', 'INSERT')
     OR has_schema_privilege(v_owner, 'public', 'CREATE')
     OR NOT has_schema_privilege(v_owner, 'auth', 'USAGE')
     OR NOT has_function_privilege(v_owner, 'auth.uid()', 'EXECUTE') THEN
    RAISE EXCEPTION 'RC934_DEFINER_COLUMN_PRIVILEGE_PROFILE_INVALID';
  END IF;

  IF has_function_privilege('anon', 'public.create_job_backend(uuid,text,varchar,uuid,text,text,text,text,text,text,text,text)', 'EXECUTE') THEN
    RAISE EXCEPTION 'RC934_ANON_EXECUTE_WAS_GRANTED';
  END IF;

  IF NOT has_function_privilege('authenticated', 'public.create_job_backend(uuid,text,varchar,uuid,text,text,text,text,text,text,text,text)', 'EXECUTE') THEN
    RAISE EXCEPTION 'RC934_AUTHENTICATED_EXECUTE_MISSING';
  END IF;

  IF has_table_privilege('authenticated', 'public.jobs', 'INSERT') THEN
    RAISE EXCEPTION 'RC934_DIRECT_AUTHENTICATED_JOB_INSERT_WAS_GRANTED';
  END IF;

  IF EXISTS (
    SELECT 1
    FROM pg_catalog.pg_auth_members AS am
    WHERE am.roleid = (SELECT oid FROM pg_catalog.pg_roles WHERE rolname = 'mantiqatix_job_creator')
       OR am.member = (SELECT oid FROM pg_catalog.pg_roles WHERE rolname = 'mantiqatix_job_creator')
  ) THEN
    RAISE EXCEPTION 'RC934_JOB_CREATOR_ROLE_MEMBERSHIP_REMAINS';
  END IF;

  IF EXISTS (
    SELECT 1
    FROM pg_catalog.pg_auth_members AS am
    JOIN pg_catalog.pg_roles AS member_role ON member_role.oid = am.member
    WHERE (
      am.roleid = (SELECT oid FROM pg_catalog.pg_roles WHERE rolname = 'mantiqatix_job_manager_rc934')
      OR am.member = (SELECT oid FROM pg_catalog.pg_roles WHERE rolname = 'mantiqatix_job_manager_rc934')
    )
    AND NOT (
      am.roleid = (SELECT oid FROM pg_catalog.pg_roles WHERE rolname = 'mantiqatix_job_manager_rc934')
      AND member_role.rolname = 'postgres'
      AND NOT am.admin_option
    )
  ) THEN
    RAISE EXCEPTION 'RC934_JOB_MANAGER_ROLE_MEMBERSHIP_REMAINS';
  END IF;
END
$checks$;

SET ROLE authenticated;
DO $behavior$
DECLARE
  v_result jsonb;
  v_rejected boolean;
  v_branch_actor uuid := 'b0000000-0000-4000-8000-000000000001';
  v_business_actor uuid := 'b0000000-0000-4000-8000-000000000002';
  v_inactive_actor uuid := 'b0000000-0000-4000-8000-000000000003';
  v_customer_actor uuid := 'b0000000-0000-4000-8000-000000000004';
BEGIN
  -- Branch-scoped OWNER cannot create a business-wide job.
  PERFORM set_config('request.jwt.claim.sub', v_branch_actor::text, false);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', v_branch_actor::text, 'is_anonymous', false)::text, false);
  v_rejected := false;
  BEGIN
    PERFORM public.create_job_backend(
      v_branch_actor, 'a0000000-0000-4000-8000-000000000001', 'tenant-a',
      'd0000000-0000-4000-8000-000000000001', 'محاسب', 'شركة المثال', 'محاسبة',
      'طنطا', 'دوام كامل', '8000 جنيه', 'وصف الوظيفة', 'المتطلبات'
    );
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM = 'ACTIVE_BUSINESS_WIDE_MEMBERSHIP_REQUIRED' THEN
      v_rejected := true;
    ELSE
      RAISE;
    END IF;
  END;
  IF NOT v_rejected THEN
    RAISE EXCEPTION 'RC934_BRANCH_SCOPED_OWNER_WAS_ALLOWED';
  END IF;

  -- Inactive membership cannot create a job even when it is business-wide.
  PERFORM set_config('request.jwt.claim.sub', v_inactive_actor::text, false);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', v_inactive_actor::text, 'is_anonymous', false)::text, false);
  v_rejected := false;
  BEGIN
    PERFORM public.create_job_backend(
      v_inactive_actor, 'a0000000-0000-4000-8000-000000000002', 'tenant-a',
      'd0000000-0000-4000-8000-000000000001', 'محاسب', 'شركة المثال', 'محاسبة',
      'طنطا', 'دوام كامل', '8000 جنيه', 'وصف الوظيفة', 'المتطلبات'
    );
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM = 'ACTIVE_BUSINESS_WIDE_MEMBERSHIP_REQUIRED' THEN
      v_rejected := true;
    ELSE
      RAISE;
    END IF;
  END;
  IF NOT v_rejected THEN
    RAISE EXCEPTION 'RC934_INACTIVE_MEMBERSHIP_WAS_ALLOWED';
  END IF;

  -- A non-creator membership role cannot create a job.
  PERFORM set_config('request.jwt.claim.sub', v_customer_actor::text, false);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', v_customer_actor::text, 'is_anonymous', false)::text, false);
  v_rejected := false;
  BEGIN
    PERFORM public.create_job_backend(
      v_customer_actor, 'a0000000-0000-4000-8000-000000000003', 'tenant-a',
      'd0000000-0000-4000-8000-000000000001', 'محاسب', 'شركة المثال', 'محاسبة',
      'طنطا', 'دوام كامل', '8000 جنيه', 'وصف الوظيفة', 'المتطلبات'
    );
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM = 'ACTIVE_BUSINESS_WIDE_MEMBERSHIP_REQUIRED' THEN
      v_rejected := true;
    ELSE
      RAISE;
    END IF;
  END;
  IF NOT v_rejected THEN
    RAISE EXCEPTION 'RC934_CUSTOMER_MEMBERSHIP_WAS_ALLOWED';
  END IF;

  -- A valid business-wide membership succeeds and the database owns actor/status fields.
  PERFORM set_config('request.jwt.claim.sub', v_business_actor::text, false);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', v_business_actor::text, 'is_anonymous', false)::text, false);
  v_result := public.create_job_backend(
    v_business_actor, 'a0000000-0000-4000-8000-000000000004', 'tenant-a',
    'd0000000-0000-4000-8000-000000000001', 'محاسب', 'شركة المثال', 'محاسبة',
    'طنطا', 'دوام كامل', '8000 جنيه', 'وصف الوظيفة', 'المتطلبات'
  );
  IF v_result->>'ok' <> 'true'
     OR v_result->>'job_id' <> 'a0000000-0000-4000-8000-000000000004' THEN
    RAISE EXCEPTION 'RC934_BUSINESS_WIDE_JOB_CREATE_RESULT_INVALID: %', v_result;
  END IF;

  -- Anonymous Auth sessions cannot create postings even if a membership row exists.
  PERFORM set_config('request.jwt.claim.sub', v_business_actor::text, false);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', v_business_actor::text, 'is_anonymous', true)::text, false);
  v_rejected := false;
  BEGIN
    PERFORM public.create_job_backend(
      v_business_actor, 'a0000000-0000-4000-8000-000000000009', 'tenant-a',
      'd0000000-0000-4000-8000-000000000001', 'محاسب', 'شركة المثال', 'محاسبة',
      'طنطا', 'دوام كامل', '8000 جنيه', 'وصف الوظيفة', 'المتطلبات'
    );
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM = 'AUTHENTICATED_USER_REQUIRED' THEN
      v_rejected := true;
    ELSE
      RAISE;
    END IF;
  END;
  IF NOT v_rejected THEN
    RAISE EXCEPTION 'RC934_ANONYMOUS_AUTH_JOB_CREATE_WAS_ALLOWED';
  END IF;
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', v_business_actor::text, 'is_anonymous', false)::text, false);

  -- Malformed public job identifiers are rejected before UUID conversion or insertion.
  PERFORM set_config('request.jwt.claim.sub', v_business_actor::text, false);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', v_business_actor::text, 'is_anonymous', false)::text, false);
  v_rejected := false;
  BEGIN
    PERFORM public.create_job_backend(
      v_business_actor, 'not-a-uuid', 'tenant-a',
      'd0000000-0000-4000-8000-000000000001', 'محاسب', 'شركة المثال', 'محاسبة',
      'طنطا', 'دوام كامل', '8000 جنيه', 'وصف الوظيفة', 'المتطلبات'
    );
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM = 'INVALID_JOB_ID' THEN
      v_rejected := true;
    ELSE
      RAISE;
    END IF;
  END;
  IF NOT v_rejected THEN
    RAISE EXCEPTION 'RC934_INVALID_JOB_ID_WAS_ALLOWED';
  END IF;

  -- A business-wide membership must still match the exact tenant and business.
  PERFORM set_config('request.jwt.claim.sub', v_business_actor::text, false);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', v_business_actor::text, 'is_anonymous', false)::text, false);
  v_rejected := false;
  BEGIN
    PERFORM public.create_job_backend(
      v_business_actor, 'a0000000-0000-4000-8000-000000000005', 'tenant-b',
      'd0000000-0000-4000-8000-000000000001', 'محاسب', 'شركة المثال', 'محاسبة',
      'طنطا', 'دوام كامل', '8000 جنيه', 'وصف الوظيفة', 'المتطلبات'
    );
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM = 'ACTIVE_BUSINESS_WIDE_MEMBERSHIP_REQUIRED' THEN
      v_rejected := true;
    ELSE
      RAISE;
    END IF;
  END;
  IF NOT v_rejected THEN
    RAISE EXCEPTION 'RC934_CROSS_TENANT_JOB_CREATE_WAS_ALLOWED';
  END IF;

  v_rejected := false;
  BEGIN
    PERFORM public.create_job_backend(
      v_business_actor, 'a0000000-0000-4000-8000-000000000006', 'tenant-a',
      'd0000000-0000-4000-8000-000000000002', 'محاسب', 'شركة أخرى', 'محاسبة',
      'طنطا', 'دوام كامل', '8000 جنيه', 'وصف الوظيفة', 'المتطلبات'
    );
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM = 'ACTIVE_BUSINESS_WIDE_MEMBERSHIP_REQUIRED' THEN
      v_rejected := true;
    ELSE
      RAISE;
    END IF;
  END;
  IF NOT v_rejected THEN
    RAISE EXCEPTION 'RC934_CROSS_BUSINESS_JOB_CREATE_WAS_ALLOWED';
  END IF;

  -- Missing or mismatched Auth identity must fail closed.
  PERFORM set_config('request.jwt.claim.sub', '', false);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', '', 'is_anonymous', false)::text, false);
  v_rejected := false;
  BEGIN
    PERFORM public.create_job_backend(
      v_business_actor, 'a0000000-0000-4000-8000-000000000007', 'tenant-a',
      'd0000000-0000-4000-8000-000000000001', 'محاسب', 'شركة المثال', 'محاسبة',
      'طنطا', 'دوام كامل', '8000 جنيه', 'وصف الوظيفة', 'المتطلبات'
    );
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM = 'AUTHENTICATED_USER_REQUIRED' THEN
      v_rejected := true;
    ELSE
      RAISE;
    END IF;
  END;
  IF NOT v_rejected THEN
    RAISE EXCEPTION 'RC934_NULL_AUTH_IDENTITY_WAS_ALLOWED';
  END IF;

  PERFORM set_config('request.jwt.claim.sub', v_branch_actor::text, false);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', v_branch_actor::text, 'is_anonymous', false)::text, false);
  v_rejected := false;
  BEGIN
    PERFORM public.create_job_backend(
      v_business_actor, 'a0000000-0000-4000-8000-000000000008', 'tenant-a',
      'd0000000-0000-4000-8000-000000000001', 'محاسب', 'شركة المثال', 'محاسبة',
      'طنطا', 'دوام كامل', '8000 جنيه', 'وصف الوظيفة', 'المتطلبات'
    );
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM = 'AUTH_MISMATCH' THEN
      v_rejected := true;
    ELSE
      RAISE;
    END IF;
  END;
  IF NOT v_rejected THEN
    RAISE EXCEPTION 'RC934_AUTH_MISMATCH_WAS_ALLOWED';
  END IF;
END
$behavior$;
RESET ROLE;

DO $persisted$
DECLARE
  v_count integer;
  v_owner uuid;
  v_active boolean;
BEGIN
  SELECT count(*), (SELECT owner_user_id FROM public.jobs LIMIT 1), bool_and(is_active)
    INTO v_count, v_owner, v_active
  FROM public.jobs;
  IF v_count <> 1
     OR v_owner <> 'b0000000-0000-4000-8000-000000000002'
     OR v_active IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'RC934_PERSISTED_JOB_AUTHORITY_INVALID: count=%, owner=%, active=%',
      v_count, v_owner, v_active;
  END IF;
END
$persisted$;

-- Seed one applicant row as the privileged disposable-test owner.
INSERT INTO public.job_applications (
  job_id, applicant_user_id, applicant_name, applicant_phone, qualifications, cv_summary_text
)
SELECT
  j.id,
  'c0000000-0000-4000-8000-000000000001',
  'متقدم اختبار',
  '+201011112222',
  'بكالوريوس تجارة',
  'ملخص سيرة ذاتية اختباري'
FROM public.jobs AS j
WHERE j.owner_user_id = 'b0000000-0000-4000-8000-000000000002'
LIMIT 1;

DO $manager_role_checks$
DECLARE
  v_owner text;
  v_superuser boolean;
  v_can_login boolean;
  v_can_create_roles boolean;
  v_can_create_db boolean;
  v_inherits boolean;
  v_bypasses_rls boolean;
BEGIN
  SELECT pg_get_userbyid(p.proowner), r.rolsuper, r.rolcanlogin,
         r.rolcreaterole, r.rolcreatedb, r.rolinherit, r.rolbypassrls
    INTO v_owner, v_superuser, v_can_login, v_can_create_roles,
         v_can_create_db, v_inherits, v_bypasses_rls
  FROM pg_proc AS p
  JOIN pg_roles AS r ON r.oid = p.proowner
  WHERE p.oid = 'public.get_owned_business_jobs_backend(character varying,uuid)'::regprocedure;

  IF v_owner <> 'mantiqatix_job_manager_rc934'
     OR v_superuser OR v_can_login OR v_can_create_roles OR v_can_create_db
     OR v_inherits OR NOT v_bypasses_rls THEN
    RAISE EXCEPTION 'RC934_JOB_MANAGER_DEFINER_OWNER_PROFILE_INVALID';
  END IF;

  IF has_table_privilege(v_owner, 'public.jobs', 'SELECT')
     OR has_table_privilege(v_owner, 'public.jobs', 'UPDATE')
     OR has_table_privilege(v_owner, 'public.job_applications', 'SELECT')
     OR has_table_privilege(v_owner, 'public.user_memberships', 'SELECT')
     OR has_column_privilege(v_owner, 'public.jobs', 'employer_name', 'SELECT')
     OR has_column_privilege(v_owner, 'public.jobs', 'employer_phone', 'SELECT')
     OR NOT has_column_privilege(v_owner, 'public.jobs', 'owner_user_id', 'SELECT')
     OR NOT has_column_privilege(v_owner, 'public.jobs', 'is_active', 'UPDATE')
     OR has_column_privilege(v_owner, 'public.jobs', 'title', 'UPDATE')
     OR NOT has_column_privilege(v_owner, 'public.job_applications', 'applicant_phone', 'SELECT')
     OR has_column_privilege(v_owner, 'public.job_applications', 'applicant_user_id', 'SELECT')
     OR has_schema_privilege(v_owner, 'public', 'CREATE') THEN
    RAISE EXCEPTION 'RC934_JOB_MANAGER_COLUMN_PRIVILEGE_PROFILE_INVALID';
  END IF;

  IF has_table_privilege('authenticated', 'public.jobs', 'SELECT')
     OR has_table_privilege('authenticated', 'public.jobs', 'UPDATE')
     OR has_table_privilege('authenticated', 'public.job_applications', 'SELECT') THEN
    RAISE EXCEPTION 'RC934_DIRECT_AUTHENTICATED_JOB_READ_OR_UPDATE_WAS_GRANTED';
  END IF;

  IF has_function_privilege('anon', 'public.get_owned_business_jobs_backend(varchar,uuid)', 'EXECUTE')
     OR has_function_privilege('anon', 'public.set_owned_job_active_backend(varchar,uuid,uuid,boolean)', 'EXECUTE')
     OR has_function_privilege('anon', 'public.get_owned_job_applications_backend(varchar,uuid,uuid)', 'EXECUTE') THEN
    RAISE EXCEPTION 'RC934_ANON_JOB_MANAGER_RPC_EXECUTE_WAS_GRANTED';
  END IF;

  IF NOT has_function_privilege('authenticated', 'public.get_owned_business_jobs_backend(varchar,uuid)', 'EXECUTE')
     OR NOT has_function_privilege('authenticated', 'public.set_owned_job_active_backend(varchar,uuid,uuid,boolean)', 'EXECUTE')
     OR NOT has_function_privilege('authenticated', 'public.get_owned_job_applications_backend(varchar,uuid,uuid)', 'EXECUTE') THEN
    RAISE EXCEPTION 'RC934_AUTHENTICATED_JOB_MANAGER_RPC_EXECUTE_MISSING';
  END IF;
END
$manager_role_checks$;

SET ROLE authenticated;
DO $manager_behavior$
DECLARE
  v_actor uuid := 'b0000000-0000-4000-8000-000000000002';
  v_branch_actor uuid := 'b0000000-0000-4000-8000-000000000001';
  v_job_id uuid;
  v_count integer;
  v_payload jsonb;
  v_applicant_phone text;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', v_actor::text, false);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', v_actor::text, 'is_anonymous', false)::text, false);
  PERFORM set_config(
    'request.jwt.claims',
    jsonb_build_object('sub', v_actor::text, 'is_anonymous', false)::text,
    false
  );

  SELECT id INTO v_job_id
  FROM public.get_owned_business_jobs_backend('tenant-a', 'd0000000-0000-4000-8000-000000000001');
  IF v_job_id IS NULL THEN
    RAISE EXCEPTION 'RC934_OWNER_DASHBOARD_JOB_LISTING_MISSING';
  END IF;

  SELECT count(*) INTO v_count
  FROM public.get_owned_business_jobs_backend('tenant-a', 'd0000000-0000-4000-8000-000000000001');
  IF v_count <> 1 THEN
    RAISE EXCEPTION 'RC934_OWNER_DASHBOARD_JOB_SCOPE_INVALID: %', v_count;
  END IF;

  SELECT count(*) INTO v_count
  FROM public.get_owned_business_jobs_backend('tenant-b', 'd0000000-0000-4000-8000-000000000001');
  IF v_count <> 0 THEN
    RAISE EXCEPTION 'RC934_OWNER_DASHBOARD_CROSS_TENANT_READ_WAS_ALLOWED';
  END IF;

  v_payload := public.set_owned_job_active_backend(
    'tenant-a', 'd0000000-0000-4000-8000-000000000001', v_job_id, false
  );
  IF v_payload->>'ok' <> 'true' OR v_payload->>'is_active' <> 'false' THEN
    RAISE EXCEPTION 'RC934_OWNER_JOB_PAUSE_FAILED: %', v_payload;
  END IF;

  v_payload := public.set_owned_job_active_backend(
    'tenant-a', 'd0000000-0000-4000-8000-000000000001', v_job_id, true
  );
  IF v_payload->>'ok' <> 'true' OR v_payload->>'is_active' <> 'true' THEN
    RAISE EXCEPTION 'RC934_OWNER_JOB_REPUBLISH_FAILED: %', v_payload;
  END IF;

  SELECT count(*), max(applicant_phone)
    INTO v_count, v_applicant_phone
  FROM public.get_owned_job_applications_backend(
    'tenant-a', 'd0000000-0000-4000-8000-000000000001', v_job_id
  );
  IF v_count <> 1 OR v_applicant_phone <> '+201011112222' THEN
    RAISE EXCEPTION 'RC934_OWNER_APPLICATION_READ_SCOPE_FAILED: count=%, phone=%',
      v_count, v_applicant_phone;
  END IF;

  -- A branch-scoped OWNER cannot list business-wide job records or read applicant PII.
  PERFORM set_config('request.jwt.claim.sub', v_branch_actor::text, false);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', v_branch_actor::text, 'is_anonymous', false)::text, false);
  PERFORM set_config(
    'request.jwt.claims',
    jsonb_build_object('sub', v_branch_actor::text, 'is_anonymous', false)::text,
    false
  );
  SELECT count(*) INTO v_count
  FROM public.get_owned_business_jobs_backend('tenant-a', 'd0000000-0000-4000-8000-000000000001');
  IF v_count <> 0 THEN
    RAISE EXCEPTION 'RC934_BRANCH_OWNER_DASHBOARD_READ_WAS_ALLOWED';
  END IF;

  BEGIN
    PERFORM 1
    FROM public.get_owned_job_applications_backend(
      'tenant-a', 'd0000000-0000-4000-8000-000000000001', v_job_id
    );
    RAISE EXCEPTION 'RC934_BRANCH_OWNER_APPLICANT_PII_READ_WAS_ALLOWED';
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM <> 'ACTIVE_BUSINESS_WIDE_MEMBERSHIP_REQUIRED' THEN
      RAISE;
    END IF;
  END;
END
$manager_behavior$;
RESET ROLE;
