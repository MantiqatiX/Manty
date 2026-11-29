-- PROVIDER custom roles must be business-scoped and legacy wildcard rows revocable.
BEGIN;

INSERT INTO auth.users(id,email,email_confirmed_at)
VALUES
  ('00000000-0000-4000-8000-000000009983','provider-scope-root@example.test',now()),
  ('00000000-0000-4000-8000-000000009984','provider-scope-tenant@example.test',now()),
  ('00000000-0000-4000-8000-000000009985','provider-scope-business@example.test',now()),
  ('00000000-0000-4000-8000-000000009986','provider-scope-branch@example.test',now()),
  ('00000000-0000-4000-8000-000000009987','provider-scope-provider@example.test',now())
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.tenants(id,status)
VALUES ('DEMO-TENANT-A','ACTIVE'),('DEMO-TENANT-B','ACTIVE')
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.businesses(id,tenant_id,name)
VALUES
 ('00000000-0000-4000-8000-000000009902','DEMO-TENANT-A','Provider Scope Business A'),
 ('00000000-0000-4000-8000-000000009903','DEMO-TENANT-A','Provider Scope Business B'),
 ('00000000-0000-4000-8000-000000009904','DEMO-TENANT-B','Provider Scope Business C')
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.branches(id,tenant_id,business_id,name)
VALUES
 ('provider-scope-branch-a','DEMO-TENANT-A','00000000-0000-4000-8000-000000009902','Provider Scope Branch A'),
 ('provider-scope-branch-b','DEMO-TENANT-A','00000000-0000-4000-8000-000000009903','Provider Scope Branch B')
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.platform_custom_roles(id,role_key,display_name,scope,permissions,is_active)
VALUES
 ('00000000-0000-4000-8000-000000009911','DEMO_SCOPE_TENANT','Tenant scope test','TENANT','{"modules":{"CATALOG":["view"]}}',true),
 ('00000000-0000-4000-8000-000000009912','DEMO_SCOPE_BUSINESS','Business scope test','BUSINESS','{"modules":{"ORDERS":["manage"]}}',true),
 ('00000000-0000-4000-8000-000000009913','DEMO_SCOPE_BRANCH','Branch scope test','BRANCH','{"modules":{"EMPLOYEES":["view"]}}',true),
 ('00000000-0000-4000-8000-000000009914','DEMO_SCOPE_PROVIDER','Provider scope test','PROVIDER','{"modules":{"BUSINESSES":["view"]}}',true)
ON CONFLICT (id) DO NOTHING;

INSERT INTO private.platform_admins(user_id)
VALUES ('00000000-0000-4000-8000-000000009983')
ON CONFLICT (user_id) DO NOTHING;

SET LOCAL ROLE authenticated;

DO $provider_custom_role_scope$
DECLARE
  v_root uuid := '00000000-0000-4000-8000-000000009983';
  v_tenant_user uuid := '00000000-0000-4000-8000-000000009984';
  v_business_user uuid := '00000000-0000-4000-8000-000000009985';
  v_branch_user uuid := '00000000-0000-4000-8000-000000009986';
  v_provider_user uuid := '00000000-0000-4000-8000-000000009987';
  v_business_a uuid := '00000000-0000-4000-8000-000000009902';
  v_business_b uuid := '00000000-0000-4000-8000-000000009903';
  v_tenant_role uuid := '00000000-0000-4000-8000-000000009911';
  v_business_role uuid := '00000000-0000-4000-8000-000000009912';
  v_branch_role uuid := '00000000-0000-4000-8000-000000009913';
  v_provider_role uuid := '00000000-0000-4000-8000-000000009914';
  v_branch_assignment uuid;
  v_provider_assignment uuid;
  v_result jsonb;
BEGIN
  PERFORM pg_catalog.set_config('request.jwt.claim.sub',v_root::text,true);
  PERFORM pg_catalog.set_config(
    'request.jwt.claims',
    pg_catalog.jsonb_build_object('sub',v_root::text,'role','authenticated','is_anonymous',false)::text,
    true
  );

  PERFORM public.mnty_platform_admin_assign_custom_role(
    v_tenant_user,v_tenant_role,'DEMO-TENANT-A',NULL,NULL,true,NULL
  );
  PERFORM public.mnty_platform_admin_assign_custom_role(
    v_business_user,v_business_role,'DEMO-TENANT-A',v_business_a,NULL,true,NULL
  );
  v_result := public.mnty_platform_admin_assign_custom_role(
    v_branch_user,v_branch_role,'DEMO-TENANT-A',v_business_a,'provider-scope-branch-a',true,NULL
  );
  v_branch_assignment := (v_result->>'id')::uuid;

  BEGIN
    PERFORM public.mnty_platform_admin_assign_custom_role(
      v_provider_user,v_provider_role,'DEMO-TENANT-A',NULL,NULL,true,NULL
    );
    RAISE EXCEPTION 'PROVIDER_SCOPE_WITHOUT_BUSINESS_UNEXPECTEDLY_ACCEPTED';
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM = 'PROVIDER_SCOPE_WITHOUT_BUSINESS_UNEXPECTEDLY_ACCEPTED' THEN RAISE; END IF;
    IF SQLERRM <> 'INVALID_PROVIDER_SCOPE' THEN RAISE; END IF;
  END;

  BEGIN
    PERFORM public.mnty_platform_admin_assign_custom_role(
      v_provider_user,v_provider_role,'DEMO-TENANT-A',v_business_a,'provider-scope-branch-a',true,NULL
    );
    RAISE EXCEPTION 'PROVIDER_SCOPE_WITH_BRANCH_UNEXPECTEDLY_ACCEPTED';
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM = 'PROVIDER_SCOPE_WITH_BRANCH_UNEXPECTEDLY_ACCEPTED' THEN RAISE; END IF;
    IF SQLERRM <> 'INVALID_PROVIDER_SCOPE' THEN RAISE; END IF;
  END;

  v_result := public.mnty_platform_admin_assign_custom_role(
    v_provider_user,v_provider_role,'DEMO-TENANT-A',v_business_a,NULL,true,NULL
  );
  v_provider_assignment := (v_result->>'id')::uuid;

  PERFORM pg_catalog.set_config('request.jwt.claim.sub',v_tenant_user::text,true);
  PERFORM pg_catalog.set_config(
    'request.jwt.claims',
    pg_catalog.jsonb_build_object('sub',v_tenant_user::text,'role','authenticated','is_anonymous',false)::text,
    true
  );
  IF NOT public.mnty_platform_has_permission('CATALOG.view','DEMO-TENANT-A',v_business_a,NULL)
     OR NOT public.mnty_platform_has_permission('CATALOG.view','DEMO-TENANT-A',v_business_b,NULL)
     OR public.mnty_platform_has_permission('CATALOG.create','DEMO-TENANT-A',v_business_a,NULL)
     OR public.mnty_platform_has_permission('CATALOG.view','DEMO-TENANT-B',v_business_a,NULL) THEN
    RAISE EXCEPTION 'TENANT_CUSTOM_ROLE_SCOPE_FAILED';
  END IF;

  PERFORM pg_catalog.set_config('request.jwt.claim.sub',v_business_user::text,true);
  PERFORM pg_catalog.set_config(
    'request.jwt.claims',
    pg_catalog.jsonb_build_object('sub',v_business_user::text,'role','authenticated','is_anonymous',false)::text,
    true
  );
  IF NOT public.mnty_platform_has_permission('ORDERS.manage','DEMO-TENANT-A',v_business_a,NULL)
     OR public.mnty_platform_has_permission('ORDERS.manage','DEMO-TENANT-A',v_business_b,NULL)
     OR public.mnty_platform_has_permission('ORDERS.manage','DEMO-TENANT-A',NULL,NULL) THEN
    RAISE EXCEPTION 'BUSINESS_CUSTOM_ROLE_SCOPE_FAILED';
  END IF;

  PERFORM pg_catalog.set_config('request.jwt.claim.sub',v_branch_user::text,true);
  PERFORM pg_catalog.set_config(
    'request.jwt.claims',
    pg_catalog.jsonb_build_object('sub',v_branch_user::text,'role','authenticated','is_anonymous',false)::text,
    true
  );
  IF NOT public.mnty_platform_has_permission('EMPLOYEES.view','DEMO-TENANT-A',v_business_a,'provider-scope-branch-a')
     OR public.mnty_platform_has_permission('EMPLOYEES.view','DEMO-TENANT-A',v_business_a,NULL)
     OR public.mnty_platform_has_permission('EMPLOYEES.view','DEMO-TENANT-A',v_business_a,'provider-scope-branch-b') THEN
    RAISE EXCEPTION 'BRANCH_CUSTOM_ROLE_SCOPE_FAILED';
  END IF;

  PERFORM pg_catalog.set_config('request.jwt.claim.sub',v_provider_user::text,true);
  PERFORM pg_catalog.set_config(
    'request.jwt.claims',
    pg_catalog.jsonb_build_object('sub',v_provider_user::text,'role','authenticated','is_anonymous',false)::text,
    true
  );
  IF NOT public.mnty_platform_has_permission('BUSINESSES.view','DEMO-TENANT-A',v_business_a,NULL)
     OR NOT public.mnty_platform_has_permission('BUSINESSES.view','DEMO-TENANT-A',v_business_a,'provider-scope-branch-a')
     OR public.mnty_platform_has_permission('BUSINESSES.view','DEMO-TENANT-A',v_business_b,NULL)
     OR public.mnty_platform_has_permission('BUSINESSES.view','DEMO-TENANT-B',v_business_a,NULL)
     OR public.mnty_platform_has_permission('BUSINESSES.view',NULL,NULL,NULL) THEN
    RAISE EXCEPTION 'PROVIDER_CUSTOM_ROLE_SCOPE_FAILED';
  END IF;

  PERFORM pg_catalog.set_config('request.jwt.claim.sub',v_root::text,true);
  PERFORM pg_catalog.set_config(
    'request.jwt.claims',
    pg_catalog.jsonb_build_object('sub',v_root::text,'role','authenticated','is_anonymous',false)::text,
    true
  );
  PERFORM public.mnty_platform_admin_assign_custom_role(
    v_provider_user,v_provider_role,'DEMO-TENANT-A',v_business_a,NULL,false,v_provider_assignment
  );
  IF public.mnty_platform_has_permission('FINANCE.manage',NULL,NULL,NULL) IS FALSE THEN
    RAISE EXCEPTION 'PLATFORM_ROOT_REGISTRY_BYPASS_FAILED';
  END IF;

  PERFORM pg_catalog.set_config('request.jwt.claim.sub','',true);
  PERFORM pg_catalog.set_config('request.jwt.claims','{"role":"anon","is_anonymous":true}',true);
  IF public.mnty_platform_has_permission('FINANCE.manage','DEMO-TENANT-A',v_business_a,NULL) THEN
    RAISE EXCEPTION 'ANONYMOUS_PERMISSION_RESOLUTION_SUCCEEDED';
  END IF;
END;
$provider_custom_role_scope$;

RESET ROLE;

-- A legacy unscoped provider assignment is non-authorizing but remains revocable.
INSERT INTO public.platform_role_assignments(
  id,user_id,role_id,tenant_id,business_id,branch_id,is_active,created_by,updated_by
)
VALUES (
  '00000000-0000-4000-8000-000000009988',
  '00000000-0000-4000-8000-000000009987',
  '00000000-0000-4000-8000-000000009914',
  'DEMO-TENANT-A',
  NULL,
  NULL,
  true,
  '00000000-0000-4000-8000-000000009983',
  '00000000-0000-4000-8000-000000009983'
);

SET LOCAL ROLE authenticated;

DO $legacy_provider_assignment$
DECLARE
  v_root uuid := '00000000-0000-4000-8000-000000009983';
  v_provider uuid := '00000000-0000-4000-8000-000000009987';
  v_business uuid := '00000000-0000-4000-8000-000000009902';
  v_result jsonb;
BEGIN
  PERFORM pg_catalog.set_config('request.jwt.claim.sub',v_provider::text,true);
  PERFORM pg_catalog.set_config(
    'request.jwt.claims',
    pg_catalog.jsonb_build_object('sub',v_provider::text,'role','authenticated','is_anonymous',false)::text,
    true
  );
  IF public.mnty_platform_has_permission('BUSINESSES.view','DEMO-TENANT-A',v_business,NULL) THEN
    RAISE EXCEPTION 'LEGACY_UNSCOPED_PROVIDER_ASSIGNMENT_GRANTED';
  END IF;

  PERFORM pg_catalog.set_config('request.jwt.claim.sub',v_root::text,true);
  PERFORM pg_catalog.set_config(
    'request.jwt.claims',
    pg_catalog.jsonb_build_object('sub',v_root::text,'role','authenticated','is_anonymous',false)::text,
    true
  );
  v_result := public.mnty_platform_admin_assign_custom_role(
    v_provider,
    '00000000-0000-4000-8000-000000009914',
    'DEMO-TENANT-A',
    NULL,
    NULL,
    false,
    '00000000-0000-4000-8000-000000009988'
  );
  IF coalesce((v_result->>'is_active')::boolean,true) THEN
    RAISE EXCEPTION 'LEGACY_PROVIDER_ASSIGNMENT_NOT_REVOKED';
  END IF;
  PERFORM pg_catalog.set_config('request.jwt.claim.sub',v_provider::text,true);
  PERFORM pg_catalog.set_config(
    'request.jwt.claims',
    pg_catalog.jsonb_build_object('sub',v_provider::text,'role','authenticated','is_anonymous',false)::text,
    true
  );
  IF public.mnty_platform_has_permission('BUSINESSES.view','DEMO-TENANT-A',v_business,NULL) THEN
    RAISE EXCEPTION 'LEGACY_PROVIDER_PERMISSION_REMAINS_AFTER_REVOKE';
  END IF;
END;
$legacy_provider_assignment$;

RESET ROLE;
ROLLBACK;

SELECT 'PROVIDER_CUSTOM_ROLE_TENANT_BUSINESS_BRANCH_PROVIDER_SCOPE=PASS' AS result;
SELECT 'LEGACY_PROVIDER_SCOPE_FAIL_CLOSED_AND_REVOCABLE=PASS' AS result;
