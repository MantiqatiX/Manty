-- RC943 integration regression. Run after RC115/RC116/RC937-RC940/RC942.
-- All data is synthetic and the fixture is disposable PostgreSQL 17 only.

SET ROLE authenticated;
SELECT set_config('request.jwt.claim.sub',
  '30000000-0000-4000-8000-000000000099', false);
SELECT set_config('request.jwt.claims',
  '{"sub":"30000000-0000-4000-8000-000000000099","role":"authenticated","is_anonymous":false}', false);
DO $unrelated$
BEGIN
  IF EXISTS (SELECT 1 FROM public.marketing_provider_profiles) THEN
    RAISE EXCEPTION 'RC943_UNRELATED_CONFIRMED_USER_READ_PROVIDER_PROFILES';
  END IF;
  IF EXISTS (SELECT 1 FROM public.marketing_leads) THEN
    RAISE EXCEPTION 'RC943_UNRELATED_CONFIRMED_USER_READ_MARKETING_LEADS';
  END IF;
END
$unrelated$;
RESET ROLE;

-- Missing and anonymous claims remain denied after the global policy retirement.
SET ROLE authenticated;
SELECT set_config('request.jwt.claim.sub',
  '30000000-0000-4000-8000-000000000011', false);
SELECT set_config('request.jwt.claims',
  '{"sub":"30000000-0000-4000-8000-000000000011","role":"authenticated"}', false);
DO $missing$
BEGIN
  IF EXISTS (SELECT 1 FROM public.marketing_provider_profiles)
     OR EXISTS (SELECT 1 FROM public.marketing_leads) THEN
    RAISE EXCEPTION 'RC943_MISSING_CONFIRMATION_CLAIM_READ_GLOBAL_CRM';
  END IF;
END
$missing$;

SELECT set_config('request.jwt.claims',
  '{"sub":"30000000-0000-4000-8000-000000000011","role":"authenticated","is_anonymous":true}', false);
DO $anonymous$
BEGIN
  IF EXISTS (SELECT 1 FROM public.marketing_provider_profiles)
     OR EXISTS (SELECT 1 FROM public.marketing_leads) THEN
    RAISE EXCEPTION 'RC943_ANONYMOUS_AUTH_SESSION_READ_GLOBAL_CRM';
  END IF;
END
$anonymous$;
RESET ROLE;

-- Tenant A manager sees its active provider and its own business lead only.
SET ROLE authenticated;
SELECT set_config('request.jwt.claim.sub',
  '30000000-0000-4000-8000-000000000011', false);
SELECT set_config('request.jwt.claims',
  '{"sub":"30000000-0000-4000-8000-000000000011","role":"authenticated","is_anonymous":false}', false);
DO $manager$
BEGIN
  IF (SELECT count(*) FROM public.marketing_provider_profiles) <> 1
     OR NOT EXISTS (SELECT 1 FROM public.marketing_provider_profiles WHERE id='40000000-0000-4000-8000-000000000001') THEN
    RAISE EXCEPTION 'RC943_MANAGER_PROVIDER_SCOPE_REGRESSED';
  END IF;
  IF (SELECT count(*) FROM public.marketing_leads) <> 1
     OR NOT EXISTS (SELECT 1 FROM public.marketing_leads WHERE id='50000000-0000-4000-8000-000000000001') THEN
    RAISE EXCEPTION 'RC943_MANAGER_LEAD_SCOPE_REGRESSED';
  END IF;
  IF EXISTS (SELECT 1 FROM public.marketing_provider_profiles WHERE id IN (
    '40000000-0000-4000-8000-000000000003','40000000-0000-4000-8000-000000000004','40000000-0000-4000-8000-000000000006'
  )) THEN
    RAISE EXCEPTION 'RC943_MANAGER_CROSSED_PROVIDER_BUSINESS_OR_TENANT';
  END IF;
END
$manager$;
RESET ROLE;

-- Tenant A administrator with no assigned business can review all states in
-- its own tenant only. A tenant role named SUPER_ADMIN is not global root.
SET ROLE authenticated;
SELECT set_config('request.jwt.claim.sub',
  '30000000-0000-4000-8000-000000000012', false);
SELECT set_config('request.jwt.claims',
  '{"sub":"30000000-0000-4000-8000-000000000012","role":"authenticated","is_anonymous":false}', false);
DO $tenant_admin$
BEGIN
  IF (SELECT count(*) FROM public.marketing_provider_profiles) <> 4 THEN
    RAISE EXCEPTION 'RC943_TENANT_ADMIN_PROVIDER_SCOPE_REGRESSED:%',
      (SELECT count(*) FROM public.marketing_provider_profiles);
  END IF;
  IF (SELECT count(*) FROM public.marketing_leads) <> 2 THEN
    RAISE EXCEPTION 'RC943_TENANT_ADMIN_LEAD_SCOPE_REGRESSED:%',
      (SELECT count(*) FROM public.marketing_leads);
  END IF;
  IF EXISTS (SELECT 1 FROM public.marketing_provider_profiles WHERE id IN (
    '40000000-0000-4000-8000-000000000003','40000000-0000-4000-8000-000000000004'
  )) THEN
    RAISE EXCEPTION 'RC943_TENANT_ADMIN_CROSSED_TENANT';
  END IF;
END
$tenant_admin$;
RESET ROLE;

-- Provider owners retain own-profile access and branding-logo updates only.
SET ROLE authenticated;
SELECT set_config('request.jwt.claim.sub',
  '30000000-0000-4000-8000-000000000016', false);
SELECT set_config('request.jwt.claims',
  '{"sub":"30000000-0000-4000-8000-000000000016","role":"authenticated","is_anonymous":false}', false);
DO $owner$
DECLARE affected integer;
BEGIN
  IF (SELECT count(*) FROM public.marketing_provider_profiles) <> 2 THEN
    RAISE EXCEPTION 'RC943_PROVIDER_OWNER_OWN_PROFILES_READ_REGRESSED';
  END IF;
  UPDATE public.marketing_provider_profiles
     SET settings=pg_catalog.jsonb_build_object('branding',pg_catalog.jsonb_build_object('logo_path','users/provider-a/logo.webp')),
         profile_image_path='users/provider-a/profile.webp',
         updated_at=pg_catalog.now()
   WHERE id='40000000-0000-4000-8000-000000000001';
  GET DIAGNOSTICS affected = ROW_COUNT;
  IF affected <> 1 THEN RAISE EXCEPTION 'RC943_PROVIDER_OWNER_BRANDING_WRITE_REGRESSED'; END IF;

  BEGIN
    UPDATE public.marketing_provider_profiles
       SET settings=pg_catalog.jsonb_set(settings,'{official_showcase}','false'::jsonb,true)
     WHERE id='40000000-0000-4000-8000-000000000001';
    RAISE EXCEPTION 'RC943_PROVIDER_OWNER_CHANGED_PLATFORM_SETTINGS';
  EXCEPTION WHEN insufficient_privilege THEN
    NULL;
  END;

  BEGIN
    UPDATE public.marketing_provider_profiles
       SET settings=pg_catalog.jsonb_set(settings,'{branding,preserve_me}','"owner-controlled"'::jsonb,true)
     WHERE id='40000000-0000-4000-8000-000000000001';
    RAISE EXCEPTION 'RC943_PROVIDER_OWNER_CHANGED_NON_LOGO_BRANDING';
  EXCEPTION WHEN insufficient_privilege THEN
    NULL;
  END;
END
$owner$;
RESET ROLE;

-- A tenant-scoped SUPER_ADMIN remains limited to its own business/tenant.
SET ROLE authenticated;
SELECT set_config('request.jwt.claim.sub',
  '30000000-0000-4000-8000-000000000014', false);
SELECT set_config('request.jwt.claims',
  '{"sub":"30000000-0000-4000-8000-000000000014","role":"authenticated","is_anonymous":false}', false);
DO $tenant_super$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.marketing_leads WHERE id='50000000-0000-4000-8000-000000000004') THEN
    RAISE EXCEPTION 'RC943_TENANT_SUPER_ADMIN_LOST_OWN_TENANT_LEAD';
  END IF;
  IF EXISTS (SELECT 1 FROM public.marketing_leads WHERE id='50000000-0000-4000-8000-000000000001') THEN
    RAISE EXCEPTION 'RC943_TENANT_SUPER_ADMIN_GAINED_GLOBAL_CRM_ACCESS';
  END IF;
END
$tenant_super$;
RESET ROLE;

-- The protected registry grants global scope. Similar-looking membership metadata
-- without a registry row does not confer authority.
SET ROLE authenticated;
SELECT set_config('request.jwt.claim.sub',
  '30000000-0000-4000-8000-000000000015', false);
SELECT set_config('request.jwt.claims',
  '{"sub":"30000000-0000-4000-8000-000000000015","role":"authenticated","is_anonymous":false}', false);
DO $platform$
BEGIN
  IF NOT private.mnty_marketing_is_platform_admin() THEN
    RAISE EXCEPTION 'RC943_REGISTERED_PLATFORM_ADMIN_NOT_RECOGNIZED';
  END IF;
  IF (SELECT count(*) FROM public.marketing_provider_profiles) <> 6 THEN
    RAISE EXCEPTION 'RC943_REGISTERED_PLATFORM_ADMIN_PROVIDER_GLOBAL_READ_REGRESSED';
  END IF;
  IF (SELECT count(*) FROM public.marketing_leads) <> 6 THEN
    RAISE EXCEPTION 'RC943_REGISTERED_PLATFORM_ADMIN_LEAD_GLOBAL_READ_REGRESSED';
  END IF;
END
$platform$;
RESET ROLE;

SET ROLE authenticated;
SELECT set_config('request.jwt.claim.sub',
  '30000000-0000-4000-8000-000000000021', false);
SELECT set_config('request.jwt.claims',
  '{"sub":"30000000-0000-4000-8000-000000000021","role":"authenticated","is_anonymous":false}', false);
DO $fake_platform$
BEGIN
  IF private.mnty_marketing_is_platform_admin() THEN
    RAISE EXCEPTION 'RC943_UNREGISTERED_MNTY_PLATFORM_MEMBER_GRANTED_REGISTRY_ROOT';
  END IF;
  IF EXISTS (SELECT 1 FROM public.marketing_provider_profiles)
     OR EXISTS (SELECT 1 FROM public.marketing_leads) THEN
    RAISE EXCEPTION 'RC943_UNREGISTERED_MNTY_PLATFORM_MEMBER_READ_GLOBAL_CRM';
  END IF;
END
$fake_platform$;
RESET ROLE;

DO $acl$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_catalog.pg_policies
    WHERE schemaname='public' AND tablename='marketing_provider_profiles'
      AND policyname='Public can view active marketing providers'
  ) THEN RAISE EXCEPTION 'RC943_GLOBAL_PUBLIC_PROVIDER_POLICY_REMAINS'; END IF;
  IF pg_catalog.has_table_privilege('anon','public.marketing_provider_profiles','SELECT') THEN
    RAISE EXCEPTION 'RC943_ANON_PROVIDER_PROFILE_RAW_READ_SUCCEEDED';
  END IF;
  IF EXISTS (
    SELECT 1
    FROM information_schema.columns c
    WHERE c.table_schema='public'
      AND c.table_name='marketing_provider_profiles'
      AND (
        has_column_privilege('anon','public.marketing_provider_profiles',c.column_name,'SELECT')
        OR has_column_privilege('anon','public.marketing_provider_profiles',c.column_name,'INSERT')
        OR has_column_privilege('anon','public.marketing_provider_profiles',c.column_name,'UPDATE')
        OR has_column_privilege('anon','public.marketing_provider_profiles',c.column_name,'REFERENCES')
      )
  ) THEN
    RAISE EXCEPTION 'RC943_ANON_PROVIDER_PROFILE_COLUMN_ACCESS_REMAINS';
  END IF;
  IF pg_catalog.has_column_privilege('authenticated','public.marketing_provider_profiles','status','UPDATE') THEN
    RAISE EXCEPTION 'RC943_PROVIDER_OWNER_CAN_UPDATE_APPROVAL_STATUS';
  END IF;
  IF pg_catalog.has_table_privilege('authenticated','public.marketing_provider_profiles','INSERT')
     OR pg_catalog.has_table_privilege('authenticated','public.marketing_provider_profiles','UPDATE')
     OR pg_catalog.has_table_privilege('authenticated','public.marketing_provider_profiles','DELETE')
     OR pg_catalog.has_table_privilege('authenticated','public.marketing_provider_profiles','MAINTAIN')
     OR pg_catalog.has_table_privilege('authenticated','public.marketing_provider_profiles','REFERENCES')
     OR pg_catalog.has_table_privilege('authenticated','public.marketing_provider_profiles','TRIGGER')
     OR pg_catalog.has_table_privilege('authenticated','public.marketing_provider_profiles','TRUNCATE') THEN
    RAISE EXCEPTION 'RC943_AUTHENTICATED_UNNECESSARY_TABLE_PRIVILEGE_REMAINS';
  END IF;
  IF EXISTS (
    SELECT 1
    FROM information_schema.columns c
    WHERE c.table_schema='public'
      AND c.table_name='marketing_provider_profiles'
      AND (
        has_column_privilege('authenticated','public.marketing_provider_profiles',c.column_name,'INSERT')
        OR (
          c.column_name NOT IN ('profile_image_path','settings','updated_at')
          AND has_column_privilege('authenticated','public.marketing_provider_profiles',c.column_name,'UPDATE')
        )
      )
  ) THEN
    RAISE EXCEPTION 'RC943_AUTHENTICATED_COLUMN_WRITE_PRIVILEGE_REMAINS';
  END IF;
  IF NOT pg_catalog.has_column_privilege('authenticated','public.marketing_provider_profiles','profile_image_path','UPDATE')
     OR NOT pg_catalog.has_column_privilege('authenticated','public.marketing_provider_profiles','settings','UPDATE')
     OR NOT pg_catalog.has_column_privilege('authenticated','public.marketing_provider_profiles','updated_at','UPDATE') THEN
    RAISE EXCEPTION 'RC943_PROVIDER_OWNER_LOST_PROFILE_BRANDING_UPDATE';
  END IF;
END
$acl$;

SELECT 'RC943 provider-profile public-base-read retirement and registry-scoped CRM access: PASS' AS result;
