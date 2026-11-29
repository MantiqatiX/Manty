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
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_catalog.pg_roles AS r
    WHERE r.rolname = 'mantiqatix_job_creator'
      AND NOT r.rolsuper
      AND NOT r.rolcanlogin
      AND NOT r.rolcreatedb
      AND NOT r.rolcreaterole
      AND NOT r.rolinherit
      AND NOT r.rolreplication
      AND r.rolbypassrls
  ) THEN
    RAISE EXCEPTION 'RC934_JOB_CREATOR_ROLE_PROFILE_INVALID';
  END IF;
END
$role_profile$;


GRANT USAGE, CREATE ON SCHEMA public TO mantiqatix_job_creator;
GRANT USAGE ON SCHEMA auth TO mantiqatix_job_creator;
GRANT EXECUTE ON FUNCTION auth.uid() TO mantiqatix_job_creator;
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
  IF p_user_id IS DISTINCT FROM auth.uid() THEN
    RAISE EXCEPTION 'AUTH_MISMATCH';
  END IF;

  IF p_job_id IS NULL OR length(trim(p_job_id)) < 1 THEN
    RAISE EXCEPTION 'JOB_ID_REQUIRED';
  END IF;
  IF trim(p_job_id) !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}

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

ALTER FUNCTION public.create_job_backend(uuid,text,varchar,uuid,text,text,text,text,text,text,text,text)
  OWNER TO mantiqatix_job_creator;
REVOKE CREATE ON SCHEMA public FROM mantiqatix_job_creator;

REVOKE EXECUTE ON FUNCTION public.create_job_backend(uuid,text,varchar,uuid,text,text,text,text,text,text,text,text)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.create_job_backend(uuid,text,varchar,uuid,text,text,text,text,text,text,text,text)
  TO authenticated;
 THEN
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
    p_job_id,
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

ALTER FUNCTION public.create_job_backend(uuid,text,varchar,uuid,text,text,text,text,text,text,text,text)
  OWNER TO mantiqatix_job_creator;
REVOKE CREATE ON SCHEMA public FROM mantiqatix_job_creator;

REVOKE EXECUTE ON FUNCTION public.create_job_backend(uuid,text,varchar,uuid,text,text,text,text,text,text,text,text)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.create_job_backend(uuid,text,varchar,uuid,text,text,text,text,text,text,text,text)
  TO authenticated;
