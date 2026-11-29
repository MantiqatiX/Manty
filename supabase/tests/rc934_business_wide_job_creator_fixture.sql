DO $roles$
BEGIN
  CREATE ROLE anon NOLOGIN;
EXCEPTION WHEN duplicate_object THEN NULL;
END
$roles$;

DO $roles$
BEGIN
  CREATE ROLE authenticated NOLOGIN;
EXCEPTION WHEN duplicate_object THEN NULL;
END
$roles$;

DO $roles$
BEGIN
  CREATE ROLE mantiqatix_job_creator
    NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT NOREPLICATION BYPASSRLS;
EXCEPTION WHEN duplicate_object THEN NULL;
END
$roles$;

DO $roles$
BEGIN
  CREATE ROLE mantiqatix_job_manager_rc934
    NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT NOREPLICATION BYPASSRLS;
EXCEPTION WHEN duplicate_object THEN NULL;
END
$roles$;

CREATE SCHEMA IF NOT EXISTS auth;
CREATE OR REPLACE FUNCTION auth.uid()
RETURNS uuid
LANGUAGE sql
STABLE
AS $function$
  SELECT NULLIF(current_setting('request.jwt.claim.sub', true), '')::uuid
$function$;

CREATE OR REPLACE FUNCTION auth.jwt()
RETURNS jsonb
LANGUAGE sql
STABLE
AS $function$
  SELECT COALESCE(
    NULLIF(current_setting('request.jwt.claims', true), ''),
    '{}'
  )::jsonb
$function$;

CREATE TABLE public.user_memberships (
  id varchar(64) PRIMARY KEY,
  user_id uuid NOT NULL,
  tenant_id varchar(64) NOT NULL,
  business_id uuid,
  branch_id varchar(64),
  role varchar(64) NOT NULL,
  permissions jsonb NOT NULL DEFAULT '{}'::jsonb,
  status varchar(32) NOT NULL DEFAULT 'ACTIVE',
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE public.jobs (
  id uuid PRIMARY KEY,
  owner_user_id uuid NOT NULL,
  tenant_id varchar(64) NOT NULL,
  business_id uuid NOT NULL,
  title varchar NOT NULL,
  company_name varchar NOT NULL,
  category varchar NOT NULL,
  location varchar NOT NULL DEFAULT '',
  job_type varchar NOT NULL DEFAULT 'دوام كامل',
  salary_range varchar NOT NULL DEFAULT '',
  description text NOT NULL DEFAULT '',
  requirements text NOT NULL DEFAULT '',
  employer_name varchar NOT NULL DEFAULT '',
  employer_phone varchar NOT NULL DEFAULT '',
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE public.job_applications (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  job_id uuid NOT NULL REFERENCES public.jobs(id) ON DELETE CASCADE,
  applicant_user_id uuid NOT NULL,
  applicant_name varchar NOT NULL,
  applicant_phone varchar NOT NULL,
  qualifications text NOT NULL DEFAULT '',
  cv_summary_text text NOT NULL DEFAULT '',
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (job_id, applicant_user_id)
);

ALTER TABLE public.user_memberships ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_memberships FORCE ROW LEVEL SECURITY;
ALTER TABLE public.jobs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.jobs FORCE ROW LEVEL SECURITY;
ALTER TABLE public.job_applications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.job_applications FORCE ROW LEVEL SECURITY;

REVOKE ALL ON public.user_memberships, public.jobs, public.job_applications
  FROM PUBLIC, anon, authenticated, mantiqatix_job_creator, mantiqatix_job_manager_rc934;
GRANT USAGE ON SCHEMA public, auth TO anon, authenticated;
GRANT EXECUTE ON FUNCTION auth.uid(), auth.jwt() TO authenticated;

INSERT INTO public.user_memberships (id, user_id, tenant_id, business_id, branch_id, role, status)
VALUES
  ('membership-branch-owner', 'b0000000-0000-4000-8000-000000000001', 'tenant-a', 'd0000000-0000-4000-8000-000000000001', 'branch-a', 'OWNER', 'ACTIVE'),
  ('membership-business-owner', 'b0000000-0000-4000-8000-000000000002', 'tenant-a', 'd0000000-0000-4000-8000-000000000001', NULL, 'OWNER', 'ACTIVE'),
  ('membership-inactive-owner', 'b0000000-0000-4000-8000-000000000003', 'tenant-a', 'd0000000-0000-4000-8000-000000000001', NULL, 'OWNER', 'INACTIVE'),
  ('membership-business-customer', 'b0000000-0000-4000-8000-000000000004', 'tenant-a', 'd0000000-0000-4000-8000-000000000001', NULL, 'CUSTOMER', 'ACTIVE');
