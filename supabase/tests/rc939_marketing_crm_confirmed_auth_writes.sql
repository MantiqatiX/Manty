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
