-- RC933: expose only active job postings for an actually public, operational business.
-- This reader runs as a dedicated non-login role with SELECT-only table privileges.
-- The jobs/businesses/tenants/branches tables remain protected by their own RLS policies.

DO $role$
BEGIN
  CREATE ROLE mantiqatix_public_job_reader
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
    WHERE r.rolname = 'mantiqatix_public_job_reader'
      AND NOT r.rolsuper
      AND NOT r.rolcanlogin
      AND NOT r.rolcreatedb
      AND NOT r.rolcreaterole
      AND NOT r.rolinherit
      AND NOT r.rolreplication
      AND r.rolbypassrls
  ) THEN
    RAISE EXCEPTION 'RC933_PUBLIC_JOB_READER_ROLE_PROFILE_INVALID';
  END IF;
END
$role_profile$;


GRANT USAGE, CREATE ON SCHEMA public TO mantiqatix_public_job_reader;
GRANT SELECT (
  id, business_id, tenant_id, title, company_name, category, location, job_type,
  salary_range, description, requirements, is_active, created_at
) ON public.jobs TO mantiqatix_public_job_reader;
GRANT SELECT (id, tenant_id, status, settings)
  ON public.businesses TO mantiqatix_public_job_reader;
GRANT SELECT (id, name, code, status, settings)
  ON public.tenants TO mantiqatix_public_job_reader;
GRANT SELECT (tenant_id, business_id, status)
  ON public.branches TO mantiqatix_public_job_reader;

CREATE OR REPLACE FUNCTION public.get_public_business_jobs(p_business_id uuid)
RETURNS TABLE (
  id uuid,
  title text,
  company_name text,
  category text,
  location text,
  job_type text,
  salary_range text,
  description text,
  requirements text
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $function$
  SELECT
    j.id,
    j.title::text,
    j.company_name::text,
    j.category::text,
    j.location::text,
    j.job_type::text,
    j.salary_range::text,
    j.description::text,
    j.requirements::text
  FROM public.jobs AS j
  JOIN public.businesses AS b
    ON b.id = j.business_id
  JOIN public.tenants AS t
    ON t.id::text = b.tenant_id::text
  WHERE p_business_id IS NOT NULL
    AND j.business_id = p_business_id
    AND j.tenant_id::text = b.tenant_id::text
    AND j.is_active IS TRUE
    AND b.status = 'ACTIVE'
    AND t.status = 'ACTIVE'
    AND (
      b.settings -> 'catalog_public_enabled' = 'true'::jsonb
      OR b.settings ->> 'source' = 'OFFICIAL_PLATFORM_SHOWCASE'
      OR b.settings ->> 'managed_by' = 'SUPER_ADMIN'
    )
    AND upper(coalesce(
      nullif(b.settings #>> '{bizcatalog,operationalStatus}', ''),
      CASE
        WHEN b.settings #> '{bizcatalog,isFrozen}' = 'true'::jsonb THEN 'FROZEN'
        ELSE 'ACTIVE'
      END
    )) = 'ACTIVE'
    AND b.settings #> '{bizcatalog,isFrozen}' IS DISTINCT FROM 'true'::jsonb
    AND lower(coalesce(b.settings #>> '{bizcatalog,paymentStatus}', '')) <> 'frozen'
    AND (
      b.settings -> 'catalog_public_enabled' IS DISTINCT FROM 'true'::jsonb
      OR EXISTS (
        SELECT 1
        FROM public.branches AS br
        WHERE br.tenant_id::text = b.tenant_id::text
          AND br.business_id = b.id
          AND br.status = 'ACTIVE'
      )
    )
    AND NOT (
      upper(t.id::text) ~ '(^|[-_])TEST([-_]|$)|ISOLATION'
      OR upper(coalesce(t.code, '')) ~ '(^|[-_])TEST([-_]|$)|ISOLATION'
      OR lower(coalesce(t.settings ->> 'purpose', '')) LIKE '%test%'
      OR lower(coalesce(t.settings ->> 'purpose', '')) LIKE '%isolation%'
      OR lower(coalesce(t.name, '')) LIKE '%isolation test%'
      OR lower(coalesce(t.name, '')) LIKE '%اختبار العزل%'
    )
  ORDER BY j.created_at DESC
  LIMIT 30;
$function$;

DO $owner$
DECLARE
BEGIN
  IF NOT pg_catalog.pg_has_role(current_user, 'mantiqatix_public_job_reader', 'SET') THEN
    EXECUTE pg_catalog.format(
      'GRANT mantiqatix_public_job_reader TO %I WITH SET TRUE',
      current_user
    );
  END IF;

  EXECUTE 'ALTER FUNCTION public.get_public_business_jobs(uuid) OWNER TO mantiqatix_public_job_reader';

  -- Roles are created in this migration; remove the automatic creator membership
  -- as well as any temporary SET grant, even when a superuser can SET implicitly.
  EXECUTE pg_catalog.format('REVOKE mantiqatix_public_job_reader FROM %I', current_user);
END
$owner$;
REVOKE CREATE ON SCHEMA public FROM mantiqatix_public_job_reader;
REVOKE ALL ON FUNCTION public.get_public_business_jobs(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.get_public_business_jobs(uuid) TO anon, authenticated;
