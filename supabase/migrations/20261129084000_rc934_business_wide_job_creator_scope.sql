-- RC934: business-wide job postings must be created by business-wide memberships.
-- Branch-scoped memberships cannot create business-level job rows because jobs have no branch_id.
-- The SECURITY DEFINER owner is a dedicated non-login role with only membership SELECT and job INSERT.

DO $role$
BEGIN
  CREATE ROLE mantiqatix_job_creator
    NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT NOREPLICATION BYPASSRLS;
EXCEPTION WHEN duplicate_object THEN
  NULL;
END
$role$;

DO $role_profile$
DECLARE
  v_role_oid oid;
  v_bad_memberships text;
BEGIN
  SELECT r.oid INTO v_role_oid
  FROM pg_catalog.pg_roles AS r
  WHERE r.rolname = 'mantiqatix_job_creator'
    AND NOT r.rolsuper
    AND NOT r.rolcanlogin
    AND NOT r.rolcreatedb
    AND NOT r.rolcreaterole
    AND NOT r.rolinherit
    AND NOT r.rolreplication
    AND r.rolbypassrls;

  IF v_role_oid IS NULL THEN
    RAISE EXCEPTION 'RC934_JOB_CREATOR_ROLE_PROFILE_INVALID';
  END IF;

  SELECT string_agg(
    pg_catalog.format(
      'granted_role=%s member=%s admin=%s inherit=%s set=%s',
      pg_catalog.pg_get_userbyid(am.roleid),
      member_role.rolname,
      am.admin_option,
      am.inherit_option,
      am.set_option
    ),
    '; ' ORDER BY am.roleid, am.member, am.grantor
  )
  INTO v_bad_memberships
  FROM pg_catalog.pg_auth_members AS am
  JOIN pg_catalog.pg_roles AS member_role ON member_role.oid = am.member
  WHERE (am.roleid = v_role_oid OR am.member = v_role_oid)
    AND NOT (
      am.roleid = v_role_oid
      AND member_role.rolname = 'postgres'
    );

  IF v_bad_memberships IS NOT NULL THEN
    RAISE EXCEPTION 'RC934_JOB_CREATOR_ROLE_MEMBERSHIP_INVALID'
      USING DETAIL = v_bad_memberships;
  END IF;
END
$role_profile$;


GRANT USAGE, CREATE ON SCHEMA public TO mantiqatix_job_creator;
GRANT USAGE ON SCHEMA auth TO mantiqatix_job_creator;
GRANT EXECUTE ON FUNCTION auth.uid(), auth.jwt() TO mantiqatix_job_creator;
GRANT SELECT (user_id, tenant_id, business_id, branch_id, role, status)
  ON public.user_memberships TO mantiqatix_job_creator;
GRANT INSERT (
  id, owner_user_id, tenant_id, business_id, title, company_name, category,
  location, job_type, salary_range, description, requirements
) ON public.jobs TO mantiqatix_job_creator;

CREATE OR REPLACE FUNCTION public.create_job_backend(
  p_user_id uuid,
  p_job_id text,
  p_tenant_id varchar,
  p_business_id uuid,
  p_title text,
  p_company_name text,
  p_category text,
  p_location text,
  p_job_type text,
  p_salary_range text,
  p_description text,
  p_requirements text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_authorized boolean;
BEGIN
  IF auth.uid() IS NULL
     OR coalesce(auth.jwt() ->> 'is_anonymous', 'true') <> 'false' THEN
    RAISE EXCEPTION 'AUTHENTICATED_USER_REQUIRED';
  END IF;

  IF p_user_id IS DISTINCT FROM auth.uid() THEN
    RAISE EXCEPTION 'AUTH_MISMATCH';
  END IF;

  IF p_job_id IS NULL OR length(trim(p_job_id)) < 1 THEN
    RAISE EXCEPTION 'JOB_ID_REQUIRED';
  END IF;
  IF trim(p_job_id) !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' THEN
    RAISE EXCEPTION 'INVALID_JOB_ID';
  END IF;

  IF p_tenant_id IS NULL OR length(trim(p_tenant_id)) < 1 OR p_business_id IS NULL THEN
    RAISE EXCEPTION 'BUSINESS_SCOPE_REQUIRED';
  END IF;

  SELECT EXISTS (
    SELECT 1
    FROM public.user_memberships AS m
    WHERE m.user_id = auth.uid()
      AND m.tenant_id::text = p_tenant_id::text
      AND m.business_id = p_business_id
      AND m.status = 'ACTIVE'
      AND m.branch_id IS NULL
      AND upper(m.role) IN (
        'OWNER',
        'BUSINESS_OWNER',
        'ADMIN',
        'MANAGER',
        'SERVICE_PROVIDER',
        'STAFF'
      )
  )
  INTO v_authorized;

  IF NOT v_authorized THEN
    RAISE EXCEPTION 'ACTIVE_BUSINESS_WIDE_MEMBERSHIP_REQUIRED';
  END IF;

  IF coalesce(trim(p_title), '') = ''
     OR coalesce(trim(p_company_name), '') = ''
     OR coalesce(trim(p_category), '') = ''
     OR coalesce(trim(p_location), '') = ''
     OR coalesce(trim(p_job_type), '') = ''
     OR coalesce(trim(p_salary_range), '') = ''
     OR coalesce(trim(p_description), '') = ''
     OR coalesce(trim(p_requirements), '') = '' THEN
    RAISE EXCEPTION 'JOB_FIELDS_REQUIRED';
  END IF;

  INSERT INTO public.jobs (
    id,
    owner_user_id,
    tenant_id,
    business_id,
    title,
    company_name,
    category,
    location,
    job_type,
    salary_range,
    description,
    requirements
  )
  VALUES (
    p_job_id::uuid,
    auth.uid(),
    p_tenant_id,
    p_business_id,
    trim(p_title),
    trim(p_company_name),
    trim(p_category),
    trim(p_location),
    trim(p_job_type),
    trim(p_salary_range),
    trim(p_description),
    trim(p_requirements)
  );

  RETURN jsonb_build_object('ok', true, 'job_id', p_job_id);
END;
$function$;

DO $owner$
DECLARE
  v_creator_role_oid oid;
  v_member_name record;
  v_parent_role_name record;
BEGIN
  IF current_user = 'postgres' THEN
    -- PostgreSQL requires explicit SET membership for ALTER FUNCTION OWNER,
    -- even when the migration executor is the postgres superuser.
    GRANT mantiqatix_job_creator TO postgres WITH SET TRUE;
  ELSIF NOT pg_catalog.pg_has_role(current_user, 'mantiqatix_job_creator', 'SET') THEN
    EXECUTE pg_catalog.format(
      'GRANT mantiqatix_job_creator TO %I WITH SET TRUE',
      current_user
    );
  END IF;

  EXECUTE 'ALTER FUNCTION public.create_job_backend(uuid,text,varchar,uuid,text,text,text,text,text,text,text,text) OWNER TO mantiqatix_job_creator';

  SELECT oid INTO v_creator_role_oid
  FROM pg_catalog.pg_roles
  WHERE rolname = 'mantiqatix_job_creator';

  FOR v_member_name IN
    SELECT
      pg_catalog.pg_get_userbyid(am.member) AS member_name,
      pg_catalog.pg_get_userbyid(am.grantor) AS grantor_name
    FROM pg_catalog.pg_auth_members AS am
    WHERE am.roleid = v_creator_role_oid
  LOOP
    EXECUTE pg_catalog.format(
      'REVOKE mantiqatix_job_creator FROM %I GRANTED BY %I',
      v_member_name.member_name,
      v_member_name.grantor_name
    );
  END LOOP;

  FOR v_parent_role_name IN
    SELECT
      pg_catalog.pg_get_userbyid(am.roleid) AS parent_role_name,
      pg_catalog.pg_get_userbyid(am.grantor) AS grantor_name
    FROM pg_catalog.pg_auth_members AS am
    WHERE am.member = v_creator_role_oid
  LOOP
    EXECUTE pg_catalog.format(
      'REVOKE %I FROM mantiqatix_job_creator GRANTED BY %I',
      v_parent_role_name.parent_role_name,
      v_parent_role_name.grantor_name
    );
  END LOOP;
END
$owner$;

DO $creator_membership_profile$
DECLARE
  v_role_oid oid;
  v_memberships text;
BEGIN
  SELECT oid INTO v_role_oid
  FROM pg_catalog.pg_roles
  WHERE rolname = 'mantiqatix_job_creator';

  SELECT string_agg(
    pg_catalog.format(
      'granted_role=%s member=%s admin=%s',
      pg_catalog.pg_get_userbyid(am.roleid),
      member_role.rolname,
      am.admin_option
    ),
    '; ' ORDER BY am.roleid, am.member, am.grantor
  )
  INTO v_memberships
  FROM pg_catalog.pg_auth_members AS am
  JOIN pg_catalog.pg_roles AS member_role ON member_role.oid = am.member
  WHERE (am.roleid = v_role_oid OR am.member = v_role_oid)
    AND NOT (
      am.roleid = v_role_oid
      AND member_role.rolname = 'postgres'
      AND NOT am.admin_option
    );

  IF v_role_oid IS NULL OR v_memberships IS NOT NULL THEN
    RAISE EXCEPTION 'RC934_JOB_CREATOR_ROLE_MEMBERSHIP_PRESENT_AFTER_OWNER_HANDOFF'
      USING DETAIL = coalesce(v_memberships, 'role OID not found');
  END IF;
END
$creator_membership_profile$;
REVOKE CREATE ON SCHEMA public FROM mantiqatix_job_creator;

REVOKE EXECUTE ON FUNCTION public.create_job_backend(uuid,text,varchar,uuid,text,text,text,text,text,text,text,text)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.create_job_backend(uuid,text,varchar,uuid,text,text,text,text,text,text,text,text)
  TO authenticated;
-- Owner dashboard access uses server-side RPCs; browser roles do not receive
-- direct SELECT/UPDATE grants on jobs or job_applications.
DO $manager_role$
BEGIN
  CREATE ROLE mantiqatix_job_manager_rc934
    NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT NOREPLICATION BYPASSRLS;
EXCEPTION WHEN duplicate_object THEN
  NULL;
END
$manager_role$;

DO $manager_role_profile$
DECLARE
  v_role_oid oid;
  v_bad_memberships text;
BEGIN
  SELECT r.oid INTO v_role_oid
  FROM pg_catalog.pg_roles AS r
  WHERE r.rolname = 'mantiqatix_job_manager_rc934'
    AND NOT r.rolsuper
    AND NOT r.rolcanlogin
    AND NOT r.rolcreatedb
    AND NOT r.rolcreaterole
    AND NOT r.rolinherit
    AND NOT r.rolreplication
    AND r.rolbypassrls;

  IF v_role_oid IS NULL THEN
    RAISE EXCEPTION 'RC934_JOB_MANAGER_ROLE_PROFILE_INVALID';
  END IF;

  SELECT string_agg(
    pg_catalog.format(
      'granted_role=%s member=%s admin=%s inherit=%s set=%s',
      pg_catalog.pg_get_userbyid(am.roleid),
      member_role.rolname,
      am.admin_option,
      am.inherit_option,
      am.set_option
    ),
    '; ' ORDER BY am.roleid, am.member, am.grantor
  )
  INTO v_bad_memberships
  FROM pg_catalog.pg_auth_members AS am
  JOIN pg_catalog.pg_roles AS member_role ON member_role.oid = am.member
  WHERE (am.roleid = v_role_oid OR am.member = v_role_oid)
    AND NOT (
      am.roleid = v_role_oid
      AND member_role.rolname = 'postgres'
    );

  IF v_bad_memberships IS NOT NULL THEN
    RAISE EXCEPTION 'RC934_JOB_MANAGER_ROLE_PROFILE_INVALID'
      USING DETAIL = v_bad_memberships;
  END IF;
END
$manager_role_profile$;

GRANT USAGE, CREATE ON SCHEMA public TO mantiqatix_job_manager_rc934;
GRANT USAGE ON SCHEMA auth TO mantiqatix_job_manager_rc934;
GRANT EXECUTE ON FUNCTION auth.uid(), auth.jwt() TO mantiqatix_job_manager_rc934;
GRANT SELECT (user_id, tenant_id, business_id, branch_id, role, status)
  ON public.user_memberships TO mantiqatix_job_manager_rc934;
GRANT SELECT (
  id, owner_user_id, tenant_id, business_id, title, company_name, category,
  location, job_type, salary_range, description, requirements, is_active, created_at
) ON public.jobs TO mantiqatix_job_manager_rc934;
GRANT UPDATE (is_active) ON public.jobs TO mantiqatix_job_manager_rc934;
GRANT SELECT (
  id, job_id, applicant_name, applicant_phone,
  qualifications, cv_summary_text, created_at
) ON public.job_applications TO mantiqatix_job_manager_rc934;

CREATE OR REPLACE FUNCTION public.get_owned_business_jobs_backend(
  p_tenant_id varchar,
  p_business_id uuid
)
RETURNS TABLE (
  id uuid,
  business_id uuid,
  owner_user_id uuid,
  title varchar,
  company_name varchar,
  category varchar,
  location varchar,
  job_type varchar,
  salary_range varchar,
  description text,
  requirements text,
  is_active boolean,
  created_at timestamptz
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $function$
  SELECT
    j.id,
    j.business_id,
    j.owner_user_id,
    j.title,
    j.company_name,
    j.category,
    j.location,
    j.job_type,
    j.salary_range,
    j.description,
    j.requirements,
    j.is_active,
    j.created_at
  FROM public.jobs AS j
  WHERE auth.uid() IS NOT NULL
    AND coalesce(auth.jwt() ->> 'is_anonymous', 'true') = 'false'
    AND p_tenant_id IS NOT NULL
    AND p_business_id IS NOT NULL
    AND j.tenant_id = p_tenant_id
    AND j.business_id = p_business_id
    AND j.owner_user_id = auth.uid()
    AND EXISTS (
      SELECT 1
      FROM public.user_memberships AS m
      WHERE m.user_id = auth.uid()
        AND m.tenant_id = p_tenant_id
        AND m.business_id = p_business_id
        AND m.status = 'ACTIVE'
        AND m.branch_id IS NULL
        AND upper(m.role) IN (
          'OWNER', 'BUSINESS_OWNER', 'ADMIN', 'MANAGER', 'SERVICE_PROVIDER', 'STAFF'
        )
    )
  ORDER BY j.created_at DESC
  LIMIT 100;
$function$;

CREATE OR REPLACE FUNCTION public.set_owned_job_active_backend(
  p_tenant_id varchar,
  p_business_id uuid,
  p_job_id uuid,
  p_is_active boolean
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_is_active boolean;
BEGIN
  IF auth.uid() IS NULL
     OR coalesce(auth.jwt() ->> 'is_anonymous', 'true') <> 'false' THEN
    RAISE EXCEPTION 'AUTHENTICATED_USER_REQUIRED';
  END IF;

  IF p_tenant_id IS NULL OR p_business_id IS NULL OR p_job_id IS NULL OR p_is_active IS NULL THEN
    RAISE EXCEPTION 'JOB_SCOPE_AND_STATE_REQUIRED';
  END IF;

  IF NOT EXISTS (
    SELECT 1
    FROM public.user_memberships AS m
    WHERE m.user_id = auth.uid()
      AND m.tenant_id = p_tenant_id
      AND m.business_id = p_business_id
      AND m.status = 'ACTIVE'
      AND m.branch_id IS NULL
      AND upper(m.role) IN (
        'OWNER', 'BUSINESS_OWNER', 'ADMIN', 'MANAGER', 'SERVICE_PROVIDER', 'STAFF'
      )
  ) THEN
    RAISE EXCEPTION 'ACTIVE_BUSINESS_WIDE_MEMBERSHIP_REQUIRED';
  END IF;

  UPDATE public.jobs AS j
     SET is_active = p_is_active
   WHERE j.id = p_job_id
     AND j.tenant_id = p_tenant_id
     AND j.business_id = p_business_id
     AND j.owner_user_id = auth.uid()
  RETURNING j.is_active INTO v_is_active;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'OWNED_JOB_NOT_FOUND';
  END IF;

  RETURN jsonb_build_object('ok', true, 'is_active', v_is_active);
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_owned_job_applications_backend(
  p_tenant_id varchar,
  p_business_id uuid,
  p_job_id uuid
)
RETURNS TABLE (
  id uuid,
  job_id uuid,
  applicant_name varchar,
  applicant_phone varchar,
  qualifications text,
  cv_summary_text text,
  created_at timestamptz
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $function$
BEGIN
  IF auth.uid() IS NULL
     OR coalesce(auth.jwt() ->> 'is_anonymous', 'true') <> 'false' THEN
    RAISE EXCEPTION 'AUTHENTICATED_USER_REQUIRED';
  END IF;

  IF p_tenant_id IS NULL OR p_business_id IS NULL OR p_job_id IS NULL THEN
    RAISE EXCEPTION 'JOB_SCOPE_REQUIRED';
  END IF;

  IF NOT EXISTS (
    SELECT 1
    FROM public.user_memberships AS m
    WHERE m.user_id = auth.uid()
      AND m.tenant_id = p_tenant_id
      AND m.business_id = p_business_id
      AND m.status = 'ACTIVE'
      AND m.branch_id IS NULL
      AND upper(m.role) IN (
        'OWNER', 'BUSINESS_OWNER', 'ADMIN', 'MANAGER', 'SERVICE_PROVIDER', 'STAFF'
      )
  ) THEN
    RAISE EXCEPTION 'ACTIVE_BUSINESS_WIDE_MEMBERSHIP_REQUIRED';
  END IF;

  IF NOT EXISTS (
    SELECT 1
    FROM public.jobs AS j
    WHERE j.id = p_job_id
      AND j.tenant_id = p_tenant_id
      AND j.business_id = p_business_id
      AND j.owner_user_id = auth.uid()
  ) THEN
    RAISE EXCEPTION 'OWNED_JOB_NOT_FOUND';
  END IF;

  RETURN QUERY
  SELECT
    a.id,
    a.job_id,
    a.applicant_name,
    a.applicant_phone,
    a.qualifications,
    a.cv_summary_text,
    a.created_at
  FROM public.job_applications AS a
  WHERE a.job_id = p_job_id
  ORDER BY a.created_at DESC
  LIMIT 100;
END;
$function$;

DO $owner$
DECLARE
  v_manager_role_oid oid;
  v_role_member_name record;
  v_parent_role_name record;
BEGIN
  IF NOT pg_catalog.pg_has_role(current_user, 'mantiqatix_job_manager_rc934', 'SET') THEN
    EXECUTE pg_catalog.format(
      'GRANT mantiqatix_job_manager_rc934 TO %I WITH SET TRUE',
      current_user
    );
  END IF;

  EXECUTE 'ALTER FUNCTION public.get_owned_business_jobs_backend(varchar,uuid) OWNER TO mantiqatix_job_manager_rc934';
  EXECUTE 'ALTER FUNCTION public.set_owned_job_active_backend(varchar,uuid,uuid,boolean) OWNER TO mantiqatix_job_manager_rc934';
  EXECUTE 'ALTER FUNCTION public.get_owned_job_applications_backend(varchar,uuid,uuid) OWNER TO mantiqatix_job_manager_rc934';

  SELECT oid INTO v_manager_role_oid
  FROM pg_catalog.pg_roles
  WHERE rolname = 'mantiqatix_job_manager_rc934';

  FOR v_role_member_name IN
    SELECT
      pg_catalog.pg_get_userbyid(am.member) AS member_name,
      pg_catalog.pg_get_userbyid(am.grantor) AS grantor_name
    FROM pg_catalog.pg_auth_members AS am
    WHERE am.roleid = v_manager_role_oid
  LOOP
    EXECUTE pg_catalog.format(
      'REVOKE mantiqatix_job_manager_rc934 FROM %I GRANTED BY %I',
      v_role_member_name.member_name,
      v_role_member_name.grantor_name
    );
  END LOOP;

  FOR v_parent_role_name IN
    SELECT
      pg_catalog.pg_get_userbyid(am.roleid) AS parent_role_name,
      pg_catalog.pg_get_userbyid(am.grantor) AS grantor_name
    FROM pg_catalog.pg_auth_members AS am
    WHERE am.member = v_manager_role_oid
  LOOP
    EXECUTE pg_catalog.format(
      'REVOKE %I FROM mantiqatix_job_manager_rc934 GRANTED BY %I',
      v_parent_role_name.parent_role_name,
      v_parent_role_name.grantor_name
    );
  END LOOP;
END
$owner$;

DO $manager_membership_profile$
DECLARE
  v_role_oid oid;
  v_bad_memberships text;
BEGIN
  SELECT oid INTO v_role_oid
  FROM pg_catalog.pg_roles
  WHERE rolname = 'mantiqatix_job_manager_rc934';

  SELECT string_agg(
    pg_catalog.format(
      'granted_role=%s member=%s admin=%s inherit=%s set=%s',
      pg_catalog.pg_get_userbyid(am.roleid),
      member_role.rolname,
      am.admin_option,
      am.inherit_option,
      am.set_option
    ),
    '; ' ORDER BY am.roleid, am.member, am.grantor
  )
  INTO v_bad_memberships
  FROM pg_catalog.pg_auth_members AS am
  JOIN pg_catalog.pg_roles AS member_role ON member_role.oid = am.member
  WHERE (am.roleid = v_role_oid OR am.member = v_role_oid)
    AND NOT (
      am.roleid = v_role_oid
      AND member_role.rolname = 'postgres'
      AND NOT am.admin_option
    );

  IF v_role_oid IS NULL OR v_bad_memberships IS NOT NULL THEN
    RAISE EXCEPTION 'RC934_JOB_MANAGER_ROLE_MEMBERSHIP_PRESENT_AFTER_OWNER_HANDOFF'
      USING DETAIL = coalesce(v_bad_memberships, 'role OID not found');
  END IF;
END
$manager_membership_profile$;

REVOKE EXECUTE ON FUNCTION public.get_owned_business_jobs_backend(varchar,uuid)
  FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.set_owned_job_active_backend(varchar,uuid,uuid,boolean)
  FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.get_owned_job_applications_backend(varchar,uuid,uuid)
  FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.get_owned_business_jobs_backend(varchar,uuid)
  TO authenticated;
GRANT EXECUTE ON FUNCTION public.set_owned_job_active_backend(varchar,uuid,uuid,boolean)
  TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_owned_job_applications_backend(varchar,uuid,uuid)
  TO authenticated;

REVOKE CREATE ON SCHEMA public FROM mantiqatix_job_manager_rc934;
