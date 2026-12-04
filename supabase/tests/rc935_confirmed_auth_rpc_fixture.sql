-- Disposable RC935 confirmed-Auth helper fixture. Never run on Production.
DO $roles$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname='anon') THEN CREATE ROLE anon NOLOGIN; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname='authenticated') THEN CREATE ROLE authenticated NOLOGIN; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname='service_role') THEN CREATE ROLE service_role NOLOGIN BYPASSRLS; END IF;
END;
$roles$;

CREATE SCHEMA auth;
CREATE TABLE auth.users (
  id uuid PRIMARY KEY,
  is_anonymous boolean NOT NULL,
  email text,
  email_confirmed_at timestamptz
);

CREATE OR REPLACE FUNCTION auth.uid()
RETURNS uuid LANGUAGE sql STABLE
AS $function$
  SELECT NULLIF(current_setting('request.jwt.claim.sub',true),'')::uuid
$function$;

CREATE OR REPLACE FUNCTION auth.jwt()
RETURNS jsonb LANGUAGE sql STABLE
AS $function$
  SELECT COALESCE(NULLIF(current_setting('request.jwt.claims',true), '')::jsonb, '{}'::jsonb)
$function$;

GRANT USAGE ON SCHEMA auth TO authenticated;
GRANT EXECUTE ON FUNCTION auth.uid() TO authenticated;
GRANT EXECUTE ON FUNCTION auth.jwt() TO authenticated;
GRANT USAGE ON SCHEMA public TO authenticated;

INSERT INTO auth.users(id,is_anonymous,email,email_confirmed_at) VALUES
 ('30000000-0000-4000-8000-000000000001',false,'permanent@example.test',now()),
 ('30000000-0000-4000-8000-000000000002',true,NULL,NULL);

CREATE OR REPLACE FUNCTION public.mnty_require_confirmed_auth()
RETURNS void
LANGUAGE plpgsql
STABLE
SECURITY INVOKER
SET search_path TO ''
AS $function$
BEGIN
  IF auth.uid() IS NULL
     OR (auth.jwt() ->> 'is_anonymous') IS DISTINCT FROM 'false' THEN
    RAISE EXCEPTION 'CONFIRMED_AUTH_REQUIRED';
  END IF;
END;
$function$;
REVOKE ALL ON FUNCTION public.mnty_require_confirmed_auth() FROM PUBLIC,anon,service_role;
GRANT EXECUTE ON FUNCTION public.mnty_require_confirmed_auth() TO authenticated;

CREATE OR REPLACE FUNCTION public.rc935_probe()
RETURNS boolean LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public','pg_temp'
AS $function$
BEGIN
  PERFORM public.mnty_require_confirmed_auth();
  RETURN true;
END;
$function$;
REVOKE ALL ON FUNCTION public.rc935_probe() FROM PUBLIC,anon,service_role;
GRANT EXECUTE ON FUNCTION public.rc935_probe() TO authenticated;

CREATE OR REPLACE FUNCTION public.rc935_target_probe(p_user_id uuid)
RETURNS boolean LANGUAGE plpgsql SECURITY DEFINER SET search_path TO ''
AS $function$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM auth.users u
    WHERE u.id=p_user_id AND u.is_anonymous IS FALSE
  ) THEN
    RAISE EXCEPTION 'TARGET_CONFIRMED_AUTH_USER_REQUIRED';
  END IF;
  RETURN true;
END;
$function$;
REVOKE ALL ON FUNCTION public.rc935_target_probe(uuid) FROM PUBLIC,anon,service_role;
GRANT EXECUTE ON FUNCTION public.rc935_target_probe(uuid) TO authenticated;
