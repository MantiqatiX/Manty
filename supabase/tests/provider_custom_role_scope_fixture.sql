-- Minimal disposable schema for provider custom-role scope regression.
-- This file is loaded only into a throwaway PostgreSQL 17 service.
DO $roles$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'anon') THEN
    CREATE ROLE anon NOLOGIN;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'authenticated') THEN
    CREATE ROLE authenticated NOLOGIN;
  END IF;
END;
$roles$;

CREATE SCHEMA IF NOT EXISTS auth;
CREATE SCHEMA IF NOT EXISTS private;

CREATE TABLE auth.users (
  id uuid PRIMARY KEY,
  email text NOT NULL UNIQUE,
  email_confirmed_at timestamptz
);

CREATE OR REPLACE FUNCTION auth.uid()
RETURNS uuid
LANGUAGE sql
STABLE
SET search_path = ''
AS $function$
  SELECT NULLIF(pg_catalog.current_setting('request.jwt.claim.sub', true), '')::uuid;
$function$;

CREATE OR REPLACE FUNCTION auth.jwt()
RETURNS jsonb
LANGUAGE sql
STABLE
SET search_path = ''
AS $function$
  SELECT COALESCE(
    NULLIF(pg_catalog.current_setting('request.jwt.claims', true), '')::jsonb,
    '{}'::jsonb
  );
$function$;

CREATE TABLE private.platform_admins (
  user_id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE
);

CREATE TABLE public.tenants (
  id varchar PRIMARY KEY,
  status text NOT NULL
);

CREATE TABLE public.businesses (
  id uuid PRIMARY KEY,
  tenant_id varchar NOT NULL REFERENCES public.tenants(id),
  name text NOT NULL
);

CREATE TABLE public.branches (
  id varchar PRIMARY KEY,
  tenant_id varchar NOT NULL REFERENCES public.tenants(id),
  business_id uuid NOT NULL REFERENCES public.businesses(id),
  name text NOT NULL
);

CREATE TABLE public.platform_custom_roles (
  id uuid PRIMARY KEY,
  role_key text NOT NULL UNIQUE,
  display_name text NOT NULL,
  scope text NOT NULL CHECK (scope IN ('PLATFORM','TENANT','BUSINESS','BRANCH','PROVIDER')),
  permissions jsonb NOT NULL DEFAULT '{}'::jsonb,
  is_active boolean NOT NULL DEFAULT true
);

CREATE TABLE public.platform_role_assignments (
  id uuid PRIMARY KEY DEFAULT pg_catalog.gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  role_id uuid NOT NULL REFERENCES public.platform_custom_roles(id),
  tenant_id varchar REFERENCES public.tenants(id),
  business_id uuid REFERENCES public.businesses(id),
  branch_id varchar,
  is_active boolean NOT NULL DEFAULT true,
  created_by uuid NOT NULL REFERENCES auth.users(id),
  updated_by uuid NOT NULL REFERENCES auth.users(id),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE UNIQUE INDEX platform_role_assignments_active_unique
  ON public.platform_role_assignments(
    user_id,
    role_id,
    COALESCE(tenant_id, ''),
    COALESCE(business_id, '00000000-0000-0000-0000-000000000000'::uuid),
    COALESCE(branch_id, '')
  )
  WHERE is_active;

CREATE TABLE public.audit_logs (
  id text PRIMARY KEY,
  tenant_id text,
  actor_user_id uuid,
  action text NOT NULL,
  entity_type text NOT NULL,
  entity_id text NOT NULL,
  old_values jsonb,
  new_values jsonb,
  result text NOT NULL
);

CREATE TABLE public.user_memberships (
  id uuid PRIMARY KEY DEFAULT pg_catalog.gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  status text NOT NULL DEFAULT 'ACTIVE',
  role text NOT NULL,
  tenant_id varchar,
  business_id uuid,
  branch_id varchar,
  permissions jsonb NOT NULL DEFAULT '{}'::jsonb
);

GRANT USAGE ON SCHEMA auth, private TO authenticated;
GRANT EXECUTE ON FUNCTION auth.uid() TO authenticated;
GRANT EXECUTE ON FUNCTION auth.jwt() TO authenticated;
