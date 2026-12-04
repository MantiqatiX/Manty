-- RC941 read-boundary regression. Run after RC935, RC936, and RC941
-- plus the RC453 campaign integration fixture/test on disposable PostgreSQL 17.
set role authenticated;
do $test$
declare
  manager_a uuid := '30000000-0000-4000-8000-000000000011';
  manager_b uuid := '30000000-0000-4000-8000-000000000012';
  provider_b uuid := '30000000-0000-4000-8000-000000000015';
  visible_count integer;
begin
  -- Missing claim fails closed for table SELECT, including role-only members.
  perform set_config('request.jwt.claim.sub',manager_a::text,false);
  perform set_config('request.jwt.claims',pg_catalog.jsonb_build_object('sub',manager_a::text)::text,false);
  select count(*) into visible_count from public.marketing_campaigns;
  if visible_count <> 0 then raise exception 'campaign visible without explicit confirmed Auth claim'; end if;
  select count(*) into visible_count from public.marketing_campaign_participants;
  if visible_count <> 0 then raise exception 'participant visible without explicit confirmed Auth claim'; end if;

  -- Anonymous Auth sessions do not inherit the authenticated role's scoped read policies.
  perform set_config('request.jwt.claims',
    pg_catalog.jsonb_build_object('sub',manager_a::text,'is_anonymous',true)::text,false);
  select count(*) into visible_count from public.marketing_campaigns;
  if visible_count <> 0 then raise exception 'anonymous Auth session read campaign rows'; end if;
  select count(*) into visible_count from public.marketing_campaign_participants;
  if visible_count <> 0 then raise exception 'anonymous Auth session read participant rows'; end if;

  -- A confirmed business manager reads only their own business campaigns.
  perform set_config('request.jwt.claims',
    pg_catalog.jsonb_build_object('sub',manager_a::text,'is_anonymous',false)::text,false);
  select count(*) into visible_count
  from public.marketing_campaigns
  where business_id='30000000-0000-4000-8000-000000000001';
  if visible_count < 1 then raise exception 'confirmed manager lost own-business campaigns'; end if;
  select count(*) into visible_count
  from public.marketing_campaigns
  where business_id='30000000-0000-4000-8000-000000000002';
  if visible_count <> 0 then raise exception 'confirmed manager crossed campaign business boundary'; end if;

  -- A confirmed invited provider reads only their invitation and associated campaign.
  perform set_config('request.jwt.claim.sub',provider_b::text,false);
  select count(*) into visible_count
  from public.marketing_campaigns
  where id in (
    select cp.campaign_id from public.marketing_campaign_participants cp
    join public.marketing_provider_profiles p on p.id=cp.provider_id
    where p.owner_user_id=provider_b and cp.status in ('INVITED','ACCEPTED','ACTIVE')
  );
  if visible_count < 1 then raise exception 'confirmed invited provider lost assigned campaign read'; end if;
  if exists (
    select 1 from public.marketing_campaigns c
    where c.title='Agency B Campaign'
      and not exists (select 1 from public.marketing_campaign_participants cp
        join public.marketing_provider_profiles p on p.id=cp.provider_id
        where cp.campaign_id=c.id and p.owner_user_id=provider_b)
  ) then
    raise exception 'invited provider read unassigned campaign';
  end if;

  -- A different confirmed business manager cannot read the first business.
  perform set_config('request.jwt.claim.sub',manager_b::text,false);
  select count(*) into visible_count
  from public.marketing_campaigns
  where business_id='30000000-0000-4000-8000-000000000001';
  if visible_count <> 0 then raise exception 'second business manager crossed campaign boundary'; end if;
end
$test$;
reset role;

do $test$
begin
  if has_table_privilege('anon','public.marketing_campaigns','SELECT')
     or has_table_privilege('anon','public.marketing_campaign_participants','SELECT') then
    raise exception 'anonymous role has direct campaign table SELECT';
  end if;
  if has_table_privilege('authenticated','public.marketing_campaigns','INSERT')
     or has_table_privilege('authenticated','public.marketing_campaign_participants','INSERT') then
    raise exception 'authenticated role has direct campaign table INSERT';
  end if;
end
$test$;
select 'RC941 campaign read and authorization boundary: PASS' as result;
