-- RC933: expose only the public-facing fields of active jobs for a single business.
-- The jobs table remains protected by its authenticated-only RLS policies.
-- This narrow SECURITY DEFINER reader is the only anonymous listing boundary.
CREATE OR REPLACE FUNCTION public.get_public_business_jobs(p_business_id uuid)
RETURNS TABLE (
  id uuid,
  business_id uuid,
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
    j.business_id,
    j.title::text,
    j.company_name::text,
    j.category::text,
    j.location::text,
    j.job_type::text,
    j.salary_range::text,
    j.description::text,
    j.requirements::text
  FROM public.jobs AS j
  WHERE p_business_id IS NOT NULL
    AND j.business_id = p_business_id
    AND j.is_active IS TRUE
  LIMIT 30;
$function$;

REVOKE ALL ON FUNCTION public.get_public_business_jobs(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.get_public_business_jobs(uuid) TO anon, authenticated;
