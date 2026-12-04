-- RC937 regression: CRM table access requires explicit is_anonymous=false.
-- Run after RC115 + RC116 + RC937 in disposable PostgreSQL only.
set role authenticated;
do $test$
declare
  manager_a uuid := '30000000-0000-4000-8000-000000000011';
begin
  perform set_config('request.jwt.claim.sub', manager_a::text, false);
  perform set_config('request.jwt.claims', pg_catalog.jsonb_build_object('sub', manager_a::text)::text, false);

  if exists (select 1 from public.marketing_leads where id='50000000-0000-4000-8000-000000000001') then
    raise exception 'CRM lead visible without explicit confirmed Auth claim';
  end if;
  if exists (select 1 from public.marketing_provider_profiles where id='40000000-0000-4000-8000-000000000001') then
    raise exception 'provider profile visible without explicit confirmed Auth claim';
  end if;

  perform set_config('request.jwt.claims',
    pg_catalog.jsonb_build_object('sub', manager_a::text, 'is_anonymous', true)::text, false);
  if exists (select 1 from public.marketing_leads where id='50000000-0000-4000-8000-000000000001')
     or exists (select 1 from public.marketing_provider_profiles where id='40000000-0000-4000-8000-000000000001') then
    raise exception 'CRM rows visible to Anonymous Auth session';
  end if;

  perform set_config('request.jwt.claims',
    pg_catalog.jsonb_build_object('sub', manager_a::text, 'is_anonymous', false)::text, false);
  if not exists (select 1 from public.marketing_leads where id='50000000-0000-4000-8000-000000000001') then
    raise exception 'confirmed business manager lost own-business CRM lead access';
  end if;
  if not exists (select 1 from public.marketing_provider_profiles where id='40000000-0000-4000-8000-000000000001') then
    raise exception 'confirmed business manager lost own-business provider profile access';
  end if;
end
$test$;
reset role;
