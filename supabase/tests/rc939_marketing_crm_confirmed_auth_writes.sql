-- RC939 regression: missing/anonymous Auth claims cannot use CRM insert or owner branding writes.
-- Run only after RC116, RC937 and RC939 on the disposable RC116 fixture.
set role authenticated;
do $test$
declare
  provider_a uuid := '30000000-0000-4000-8000-000000000011';
  affected integer;
  rejected boolean;
begin
  perform set_config('request.jwt.claim.sub', provider_a::text, false);
  perform set_config('request.jwt.claims', pg_catalog.jsonb_build_object('sub',provider_a::text)::text, false);

  rejected := false;
  begin
    insert into public.marketing_leads(id, requester_user_id, requester_business_id, title)
    values ('50000000-0000-4000-8000-000000000099', provider_a, null, 'Missing claim lead');
  exception when insufficient_privilege then rejected := true;
  end;
  if not rejected then raise exception 'missing is_anonymous claim created a CRM lead'; end if;

  update public.marketing_provider_profiles
     set profile_image_path='missing-claim.webp'
   where id='40000000-0000-4000-8000-000000000001';
  get diagnostics affected = row_count;
  if affected <> 0 then raise exception 'missing is_anonymous claim updated a provider profile'; end if;

  perform set_config('request.jwt.claims',
    pg_catalog.jsonb_build_object('sub',provider_a::text,'is_anonymous',true)::text,false);

  rejected := false;
  begin
    insert into public.marketing_leads(id, requester_user_id, requester_business_id, title)
    values ('50000000-0000-4000-8000-000000000098', provider_a, null, 'Anonymous claim lead');
  exception when insufficient_privilege then rejected := true;
  end;
  if not rejected then raise exception 'anonymous Auth session created a CRM lead'; end if;

  update public.marketing_provider_profiles
     set profile_image_path='anonymous-claim.webp'
   where id='40000000-0000-4000-8000-000000000001';
  get diagnostics affected = row_count;
  if affected <> 0 then raise exception 'anonymous Auth session updated a provider profile'; end if;

  perform set_config('request.jwt.claims',
    pg_catalog.jsonb_build_object('sub',provider_a::text,'is_anonymous',false)::text,false);

  update public.marketing_provider_profiles
     set profile_image_path='confirmed-owner.webp',
         settings=pg_catalog.jsonb_build_object('branding',pg_catalog.jsonb_build_object('logo_path','confirmed-logo.webp')),
         updated_at=pg_catalog.now()
   where id='40000000-0000-4000-8000-000000000001';
  get diagnostics affected = row_count;
  if affected <> 1 then raise exception 'confirmed owner lost own-business CRM branding update'; end if;
end
$test$;
reset role;
select 'RC939 CRM confirmed-auth write integration: PASS' as result;

do $acl$
declare
  v_disallowed_column text;
begin
  if not has_table_privilege('authenticated','public.marketing_provider_profiles','SELECT') then
    raise exception 'RC939_AUTHENTICATED_PROFILE_SELECT_WAS_REMOVED';
  end if;
  if has_table_privilege('authenticated','public.marketing_provider_profiles','INSERT')
     or has_table_privilege('authenticated','public.marketing_provider_profiles','UPDATE')
     or has_table_privilege('authenticated','public.marketing_provider_profiles','DELETE')
     or has_table_privilege('authenticated','public.marketing_provider_profiles','MAINTAIN')
     or has_table_privilege('authenticated','public.marketing_provider_profiles','REFERENCES')
     or has_table_privilege('authenticated','public.marketing_provider_profiles','TRIGGER')
     or has_table_privilege('authenticated','public.marketing_provider_profiles','TRUNCATE') then
    raise exception 'RC939_AUTHENTICATED_UNNECESSARY_TABLE_PRIVILEGE_REMAINS';
  end if;
  select c.column_name into v_disallowed_column
  from information_schema.columns c
  where c.table_schema='public'
    and c.table_name='marketing_provider_profiles'
    and c.column_name not in ('profile_image_path','settings','updated_at')
    and has_column_privilege(
      'authenticated','public.marketing_provider_profiles',c.column_name,'UPDATE'
    )
  limit 1;
  if v_disallowed_column is not null then
    raise exception 'RC939_UNEXPECTED_AUTHENTICATED_COLUMN_UPDATE:%',v_disallowed_column;
  end if;
  if not has_column_privilege('authenticated','public.marketing_provider_profiles','profile_image_path','UPDATE')
     or not has_column_privilege('authenticated','public.marketing_provider_profiles','settings','UPDATE')
     or not has_column_privilege('authenticated','public.marketing_provider_profiles','updated_at','UPDATE') then
    raise exception 'RC939_EXPECTED_OWNER_BRANDING_UPDATE_COLUMNS_MISSING';
  end if;
end
$acl$;
