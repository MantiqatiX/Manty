-- Disposable PostgreSQL 17 fixture for RC947.
DO $roles$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname='anon') THEN CREATE ROLE anon NOLOGIN; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname='authenticated') THEN CREATE ROLE authenticated NOLOGIN; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname='service_role') THEN CREATE ROLE service_role NOLOGIN; END IF;
END;
$roles$;

CREATE SCHEMA IF NOT EXISTS auth;
CREATE SCHEMA IF NOT EXISTS private;

CREATE OR REPLACE FUNCTION auth.uid()
RETURNS uuid
LANGUAGE sql STABLE
SET search_path = ''
AS $function$
  SELECT NULLIF(current_setting('request.jwt.claim.sub',true),'')::uuid;
$function$;

CREATE OR REPLACE FUNCTION auth.jwt()
RETURNS jsonb
LANGUAGE sql STABLE
SET search_path = ''
AS $function$
  SELECT COALESCE(NULLIF(current_setting('request.jwt.claims',true),'' )::jsonb,'{}'::jsonb);
$function$;

GRANT USAGE ON SCHEMA auth TO authenticated;
GRANT EXECUTE ON FUNCTION auth.uid() TO authenticated;
GRANT EXECUTE ON FUNCTION auth.jwt() TO authenticated;

CREATE TABLE public.indrive_bids(id uuid PRIMARY KEY DEFAULT gen_random_uuid());
CREATE TABLE public.indrive_requests(id uuid PRIMARY KEY DEFAULT gen_random_uuid());
CREATE TABLE private.platform_admins(user_id uuid PRIMARY KEY);

INSERT INTO private.platform_admins(user_id)
VALUES ('10000000-0000-4000-8000-000000000001');

CREATE OR REPLACE FUNCTION public.create_indrive_bid_backend(
  p_user_id uuid,p_request_id uuid,p_provider_name text,p_provider_type text,
  p_offered_price numeric,p_note text,p_estimated_delivery_time text
)
RETURNS public.indrive_bids
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $function$
BEGIN
  IF auth.uid() IS NULL OR COALESCE((auth.jwt()->>'is_anonymous')::boolean,false) THEN
    RAISE EXCEPTION 'AUTH_REQUIRED';
  END IF;
  IF p_user_id IS DISTINCT FROM auth.uid() THEN RAISE EXCEPTION 'ACTOR_MISMATCH'; END IF;
  RETURN NULL;
END;
$function$;

CREATE OR REPLACE FUNCTION public.create_indrive_request_backend(
  p_user_id uuid,p_domain_type text,p_category_name text,p_title text,
  p_details_description text,p_user_proposed_price numeric,p_target_provider_type text,
  p_req_location_district text,p_idempotency_key text
)
RETURNS public.indrive_requests
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $function$
BEGIN
  IF auth.uid() IS NULL OR COALESCE((auth.jwt()->>'is_anonymous')::boolean,false) THEN
    RAISE EXCEPTION 'AUTH_REQUIRED';
  END IF;
  IF p_user_id IS DISTINCT FROM auth.uid() THEN RAISE EXCEPTION 'ACTOR_MISMATCH'; END IF;
  RETURN NULL;
END;
$function$;

CREATE OR REPLACE FUNCTION public.mnty_business_employee_list_scoped(
  p_tenant_id character varying,p_business_id uuid,p_branch_id character varying
)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $function$
BEGIN
  IF auth.uid() IS NULL OR COALESCE((auth.jwt()->>'is_anonymous')::boolean,false) THEN RAISE EXCEPTION 'AUTH_REQUIRED'; END IF;
  RETURN jsonb_build_object('actor',auth.uid());
END;
$function$;

CREATE OR REPLACE FUNCTION public.mnty_business_employee_position_upsert(
  p_tenant_id character varying,p_business_id uuid,p_title text,p_description text,
  p_department text,p_employment_type text,p_permission_template jsonb,
  p_is_hiring boolean,p_is_active boolean,p_branch_id character varying,p_position_id uuid
)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $function$
BEGIN
  IF auth.uid() IS NULL OR COALESCE((auth.jwt()->>'is_anonymous')::boolean,false) THEN RAISE EXCEPTION 'AUTH_REQUIRED'; END IF;
  RETURN jsonb_build_object('actor',auth.uid());
END;
$function$;

CREATE OR REPLACE FUNCTION public.mnty_platform_admin_list_audit(p_search text)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $function$
BEGIN
  IF auth.uid() IS NULL OR COALESCE((auth.jwt()->>'is_anonymous')::boolean,false) THEN RAISE EXCEPTION 'AUTH_REQUIRED'; END IF;
  IF NOT EXISTS (SELECT 1 FROM private.platform_admins pa WHERE pa.user_id=auth.uid()) THEN RAISE EXCEPTION 'PLATFORM_ADMIN_REQUIRED'; END IF;
  RETURN '{}'::jsonb;
END;
$function$;

CREATE OR REPLACE FUNCTION public.mnty_platform_admin_list_businesses(p_search text)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $function$
BEGIN
  IF auth.uid() IS NULL OR COALESCE((auth.jwt()->>'is_anonymous')::boolean,false) THEN RAISE EXCEPTION 'AUTH_REQUIRED'; END IF;
  IF NOT EXISTS (SELECT 1 FROM private.platform_admins pa WHERE pa.user_id=auth.uid()) THEN RAISE EXCEPTION 'PLATFORM_ADMIN_REQUIRED'; END IF;
  RETURN '{}'::jsonb;
END;
$function$;

CREATE OR REPLACE FUNCTION public.mnty_platform_admin_list_people(p_search text)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $function$
BEGIN
  IF auth.uid() IS NULL OR COALESCE((auth.jwt()->>'is_anonymous')::boolean,false) THEN RAISE EXCEPTION 'AUTH_REQUIRED'; END IF;
  IF NOT EXISTS (SELECT 1 FROM private.platform_admins pa WHERE pa.user_id=auth.uid()) THEN RAISE EXCEPTION 'PLATFORM_ADMIN_REQUIRED'; END IF;
  RETURN '{}'::jsonb;
END;
$function$;

CREATE OR REPLACE FUNCTION public.mnty_platform_admin_list_role_assignments()
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $function$
BEGIN
  IF auth.uid() IS NULL OR COALESCE((auth.jwt()->>'is_anonymous')::boolean,false) THEN RAISE EXCEPTION 'AUTH_REQUIRED'; END IF;
  IF NOT EXISTS (SELECT 1 FROM private.platform_admins pa WHERE pa.user_id=auth.uid()) THEN RAISE EXCEPTION 'PLATFORM_ADMIN_REQUIRED'; END IF;
  RETURN '{}'::jsonb;
END;
$function$;

CREATE OR REPLACE FUNCTION public.mnty_platform_admin_manage_business(
  p_business_id uuid,p_name text,p_settings jsonb,p_action text
)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $function$
BEGIN
  IF auth.uid() IS NULL OR COALESCE((auth.jwt()->>'is_anonymous')::boolean,false) THEN RAISE EXCEPTION 'AUTH_REQUIRED'; END IF;
  IF NOT EXISTS (SELECT 1 FROM private.platform_admins pa WHERE pa.user_id=auth.uid()) THEN RAISE EXCEPTION 'PLATFORM_ADMIN_REQUIRED'; END IF;
  RETURN '{}'::jsonb;
END;
$function$;

REVOKE ALL ON FUNCTION public.create_indrive_bid_backend(uuid,uuid,text,text,numeric,text,text) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.create_indrive_request_backend(uuid,text,text,text,text,numeric,text,text,text) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.mnty_business_employee_list_scoped(character varying,uuid,character varying) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.mnty_business_employee_position_upsert(character varying,uuid,text,text,text,text,jsonb,boolean,boolean,character varying,uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.mnty_platform_admin_list_audit(text) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.mnty_platform_admin_list_businesses(text) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.mnty_platform_admin_list_people(text) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.mnty_platform_admin_list_role_assignments() FROM PUBLIC;
REVOKE ALL ON FUNCTION public.mnty_platform_admin_manage_business(uuid,text,jsonb,text) FROM PUBLIC;

REVOKE EXECUTE ON FUNCTION public.create_indrive_bid_backend(uuid,uuid,text,text,numeric,text,text) FROM anon,service_role;
REVOKE EXECUTE ON FUNCTION public.create_indrive_request_backend(uuid,text,text,text,text,numeric,text,text,text) FROM anon,service_role;
REVOKE EXECUTE ON FUNCTION public.mnty_business_employee_list_scoped(character varying,uuid,character varying) FROM anon,service_role;
REVOKE EXECUTE ON FUNCTION public.mnty_business_employee_position_upsert(character varying,uuid,text,text,text,text,jsonb,boolean,boolean,character varying,uuid) FROM anon,service_role;
REVOKE EXECUTE ON FUNCTION public.mnty_platform_admin_list_audit(text) FROM anon,service_role;
REVOKE EXECUTE ON FUNCTION public.mnty_platform_admin_list_businesses(text) FROM anon,service_role;
REVOKE EXECUTE ON FUNCTION public.mnty_platform_admin_list_people(text) FROM anon,service_role;
REVOKE EXECUTE ON FUNCTION public.mnty_platform_admin_list_role_assignments() FROM anon,service_role;
REVOKE EXECUTE ON FUNCTION public.mnty_platform_admin_manage_business(uuid,text,jsonb,text) FROM anon,service_role;

GRANT EXECUTE ON FUNCTION public.create_indrive_bid_backend(uuid,uuid,text,text,numeric,text,text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.create_indrive_request_backend(uuid,text,text,text,text,numeric,text,text,text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.mnty_business_employee_list_scoped(character varying,uuid,character varying) TO authenticated;
GRANT EXECUTE ON FUNCTION public.mnty_business_employee_position_upsert(character varying,uuid,text,text,text,text,jsonb,boolean,boolean,character varying,uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.mnty_platform_admin_list_audit(text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.mnty_platform_admin_list_businesses(text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.mnty_platform_admin_list_people(text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.mnty_platform_admin_list_role_assignments() TO authenticated;
GRANT EXECUTE ON FUNCTION public.mnty_platform_admin_manage_business(uuid,text,jsonb,text) TO authenticated;
