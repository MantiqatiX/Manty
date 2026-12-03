-- RC942 regression: global P8 authority comes only from the protected registry.
set role authenticated;
do $test$
declare
  platform_admin uuid := '30000000-0000-4000-8000-000000000022';
  tenant_admin uuid := '30000000-0000-4000-8000-000000000021';
begin
  perform set_config('request.jwt.claim.sub',platform_admin::text,false);
  perform set_config('request.jwt.claims',
    pg_catalog.jsonb_build_object('sub',platform_admin::text,'is_anonymous',false)::text,false);
  if not private.mnty_marketing_is_platform_admin() then
    raise exception 'registered platform administrator was not recognized';
  end if;

  perform set_config('request.jwt.claim.sub',tenant_admin::text,false);
  perform set_config('request.jwt.claims',
    pg_catalog.jsonb_build_object('sub',tenant_admin::text,'is_anonymous',false)::text,false);
  if private.mnty_marketing_is_platform_admin() then
    raise exception 'MNTY-PLATFORM membership metadata granted registry-root authority';
  end if;

  perform set_config('request.jwt.claim.sub',platform_admin::text,false);
  perform set_config('request.jwt.claims',
    pg_catalog.jsonb_build_object('sub',platform_admin::text)::text,false);
  if private.mnty_marketing_is_platform_admin() then
    raise exception 'missing is_anonymous claim granted platform authority';
  end if;

  perform set_config('request.jwt.claims',
    pg_catalog.jsonb_build_object('sub',platform_admin::text,'is_anonymous',null)::text,false);
  if private.mnty_marketing_is_platform_admin() then
    raise exception 'NULL is_anonymous claim granted platform authority';
  end if;

  perform set_config('request.jwt.claims',
    pg_catalog.jsonb_build_object('sub',platform_admin::text,'is_anonymous',true)::text,false);
  if private.mnty_marketing_is_platform_admin() then
    raise exception 'anonymous Auth session granted platform authority';
  end if;
end
$test$;
reset role;

do $acl$
begin
  if pg_catalog.has_function_privilege('anon','private.mnty_marketing_is_platform_admin()','EXECUTE')
     or pg_catalog.has_function_privilege('service_role','private.mnty_marketing_is_platform_admin()','EXECUTE') then
    raise exception 'RC942_UNTRUSTED_ROLE_CAN_EXECUTE_PLATFORM_HELPER';
  end if;
  if pg_catalog.has_table_privilege('authenticated','private.platform_admins','SELECT')
     or pg_catalog.has_table_privilege('anon','private.platform_admins','SELECT') then
    raise exception 'RC942_PROTECTED_REGISTRY_BECAME_READABLE';
  end if;
  if not pg_catalog.has_function_privilege('authenticated','private.mnty_marketing_is_platform_admin()','EXECUTE') then
    raise exception 'RC942_AUTHENTICATED_POLICY_HELPER_EXECUTE_MISSING';
  end if;
end
$acl$;
select 'RC942 protected platform registry authority: PASS' as result;
