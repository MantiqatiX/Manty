-- Disposable RC934 fixture. Never run against a shared or Production database.
DO $roles$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname='anon') THEN CREATE ROLE anon NOLOGIN; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname='authenticated') THEN CREATE ROLE authenticated NOLOGIN; END IF;
END;
$roles$;

GRANT TEMP ON DATABASE rc934_search_path_test TO authenticated;
CREATE TABLE public.rc934_secret(value text NOT NULL);
INSERT INTO public.rc934_secret(value) VALUES('PUBLIC_SECRET');

-- Simulate RC933 having already been applied.
CREATE OR REPLACE FUNCTION public.is_platform_admin()
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO ''
AS $function$ SELECT false $function$;
GRANT EXECUTE ON FUNCTION public.is_platform_admin() TO authenticated;

-- One representative function intentionally uses an unqualified table reference.
CREATE OR REPLACE FUNCTION public.rc934_read_secret()
RETURNS text LANGUAGE sql SECURITY DEFINER SET search_path TO 'public'
AS $function$
  SELECT value FROM rc934_secret LIMIT 1
$function$;
GRANT EXECUTE ON FUNCTION public.rc934_read_secret() TO authenticated;

-- Add 89 more exposed SECURITY DEFINER functions to reproduce the post-RC933 90-function public-only set.
DO $functions$
DECLARE i integer;
BEGIN
  FOR i IN 1..89 LOOP
    EXECUTE pg_catalog.format(
      'CREATE FUNCTION public.rc934_dummy_%s() RETURNS boolean LANGUAGE sql SECURITY DEFINER SET search_path TO ''public'' AS %L',
      lpad(i::text,2,'0'),
      'SELECT true'
    );
    EXECUTE pg_catalog.format(
      'GRANT EXECUTE ON FUNCTION public.rc934_dummy_%s() TO authenticated',
      lpad(i::text,2,'0')
    );
  END LOOP;
END;
$functions$;
