-- Disposable PostgreSQL 17 fixture for the two live registry-only helper migrations.
-- Never execute this fixture against a shared or Production database.
DO $roles$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname='anon') THEN CREATE ROLE anon NOLOGIN; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname='authenticated') THEN CREATE ROLE authenticated NOLOGIN; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname='service_role') THEN
    CREATE ROLE service_role NOLOGIN BYPASSRLS;
  ELSE
    ALTER ROLE service_role BYPASSRLS;
  END IF;
END;
$roles$;

CREATE SCHEMA auth;
CREATE SCHEMA private;
CREATE TABLE auth.users (id uuid PRIMARY KEY);

CREATE OR REPLACE FUNCTION auth.uid()
RETURNS uuid LANGUAGE sql STABLE
AS $function$
  SELECT NULLIF(current_setting('request.jwt.claim.sub', true), '')::uuid
$function$;

CREATE OR REPLACE FUNCTION auth.jwt()
RETURNS jsonb LANGUAGE sql STABLE
AS $function$
  SELECT COALESCE(NULLIF(current_setting('request.jwt.claims', true), '')::jsonb, '{}'::jsonb)
$function$;

GRANT USAGE ON SCHEMA auth TO authenticated;
GRANT EXECUTE ON FUNCTION auth.uid() TO authenticated;
GRANT EXECUTE ON FUNCTION auth.jwt() TO authenticated;

CREATE TABLE private.platform_admins (
  user_id uuid PRIMARY KEY REFERENCES auth.users(id),
  created_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE private.platform_admins ENABLE ROW LEVEL SECURITY;
ALTER TABLE private.platform_admins FORCE ROW LEVEL SECURITY;
REVOKE ALL ON SCHEMA private FROM PUBLIC, anon, authenticated;
GRANT USAGE ON SCHEMA private TO service_role;
REVOKE ALL ON TABLE private.platform_admins FROM PUBLIC, anon, authenticated, service_role;
GRANT ALL ON TABLE private.platform_admins TO service_role;

CREATE TABLE public.user_memberships (
  id uuid PRIMARY KEY,
  user_id uuid NOT NULL,
  tenant_id text NOT NULL,
  role text NOT NULL,
  status text NOT NULL
);
GRANT USAGE ON SCHEMA public TO authenticated;
GRANT SELECT ON public.user_memberships TO authenticated;

INSERT INTO auth.users(id) VALUES
  ('10000000-0000-4000-8000-000000000001'),
  ('10000000-0000-4000-8000-000000000002'),
  ('10000000-0000-4000-8000-000000000003'),
  ('10000000-0000-4000-8000-000000000004');

INSERT INTO public.user_memberships(id,user_id,tenant_id,role,status) VALUES
  ('20000000-0000-4000-8000-000000000001','10000000-0000-4000-8000-000000000002','TENANT-A','ADMIN','ACTIVE'),
  ('20000000-0000-4000-8000-000000000002','10000000-0000-4000-8000-000000000003','TENANT-B','SUPER_ADMIN','ACTIVE');

INSERT INTO private.platform_admins(user_id) VALUES
  ('10000000-0000-4000-8000-000000000001'),
  ('10000000-0000-4000-8000-000000000004');
