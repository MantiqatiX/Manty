-- RC944 regression: manager-only minimal provider picker, no raw cross-business SELECT.
-- Run after RC935, RC936, RC942 and RC944 on disposable PostgreSQL 17.
set role authenticated;
do $test$
declare
  manager_a uuid := '30000000-0000-4000-8000-000000000011';
  manager_b uuid := '30000000-0000-4000-8000-000000000012';
  provider_count integer;
  found_ids uuid[];
  rejected boolean;
begin
  perform set_config('request.jwt.claim.sub',manager_a::text,false);
  perform set_config('request.jwt.claims',
    pg_catalog.jsonb_build_object('sub',manager_a::text,'is_anonymous',false)::text,false);

  select count(*),pg_catalog.array_agg(p.id order by p.id)
    into provider_count,found_ids
  from public.list_marketing_invitable_providers_backend(
    '30000000-0000-4000-8000-000000000001',100
  ) p;
  if provider_count <> 2 then
    raise exception 'RC944_ELIGIBLE_EXTERNAL_PROVIDER_COUNT_MISMATCH:%',provider_count;
  end if;
  if not ('40000000-0000-4000-8000-000000000001'::uuid = any(found_ids))
     or not ('40000000-0000-4000-8000-000000000003'::uuid = any(found_ids))
     or ('40000000-0000-4000-8000-000000000002'::uuid = any(found_ids)) then
    raise exception 'RC944_PROVIDER_PICKER_RETURNED_INELIGIBLE_PROVIDER';
  end if;

  rejected := false;
  begin
    perform * from public.list_marketing_invitable_providers_backend(
      '30000000-0000-4000-8000-000000000002',100
    );
  exception when others then
    if sqlerrm = 'MARKETING_BUSINESS_SCOPE_REQUIRED' then rejected := true; else raise; end if;
  end;
  if not rejected then raise exception 'RC944_MANAGER_READ_ANOTHER_BUSINESS_PROVIDER_PICKER'; end if;

  rejected := false;
  begin
    perform * from public.list_marketing_invitable_providers_backend(
      '30000000-0000-4000-8000-000000000001',101
    );
  exception when others then
    if sqlerrm = 'MARKETING_PROVIDER_LIMIT_INVALID' then rejected := true; else raise; end if;
  end;
  if not rejected then raise exception 'RC944_PROVIDER_PICKER_LIMIT_NOT_ENFORCED'; end if;

  perform set_config('request.jwt.claim.sub',manager_b::text,false);
  perform set_config('request.jwt.claims',
    pg_catalog.jsonb_build_object('sub',manager_b::text)::text,false);
  rejected := false;
  begin
    perform * from public.list_marketing_invitable_providers_backend(
      '30000000-0000-4000-8000-000000000002',100
    );
  exception when others then
    if sqlerrm = 'AUTH_REQUIRED' then rejected := true; else raise; end if;
  end;
  if not rejected then raise exception 'RC944_PROVIDER_PICKER_ACCEPTED_MISSING_CONFIRMATION_CLAIM'; end if;

  perform set_config('request.jwt.claims',
    pg_catalog.jsonb_build_object('sub',manager_b::text,'is_anonymous',true)::text,false);
  rejected := false;
  begin
    perform * from public.list_marketing_invitable_providers_backend(
      '30000000-0000-4000-8000-000000000002',100
    );
  exception when others then
    if sqlerrm = 'AUTH_REQUIRED' then rejected := true; else raise; end if;
  end;
  if not rejected then raise exception 'RC944_PROVIDER_PICKER_ACCEPTED_ANONYMOUS_AUTH'; end if;
end
$test$;
reset role;

do $acl$
begin
  if pg_catalog.has_function_privilege(
    'anon','public.list_marketing_invitable_providers_backend(uuid,integer)','EXECUTE'
  ) then
    raise exception 'RC944_ANON_CAN_EXECUTE_PROVIDER_PICKER';
  end if;
  if not pg_catalog.has_function_privilege(
    'authenticated','public.list_marketing_invitable_providers_backend(uuid,integer)','EXECUTE'
  ) then
    raise exception 'RC944_AUTHENTICATED_PROVIDER_PICKER_EXECUTE_MISSING';
  end if;
  if pg_catalog.has_table_privilege('authenticated','public.marketing_provider_profiles','SELECT') then
    -- The table's SELECT is needed for own-profile display and still protected by RLS;
    -- this assertion records that no direct cross-business base query policy was added.
    if exists (
      select 1 from pg_catalog.pg_policies
      where schemaname='public'
        and tablename='marketing_provider_profiles'
        and policyname='Public can view active marketing providers'
    ) then
      raise exception 'RC944_BROAD_PROVIDER_BASE_POLICY_WAS_REINTRODUCED';
    end if;
  end if;
end
$acl$;
select 'RC944 minimal invitable-provider picker: PASS' as result;
