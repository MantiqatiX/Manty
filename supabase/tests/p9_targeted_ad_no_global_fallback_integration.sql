-- P9-GEO-01 targeted-ad no-false-global regression. Disposable PostgreSQL only.
insert into public.platform_geo_areas(id,level,code,latitude,longitude,status,country_code)
values ('00000000-0000-4000-8000-000000000202','GOVERNORATE','02',31.2000,29.9000,'ACTIVE','EG');

insert into public.advertisements
  (id,title,creative_url,target_url,ad_space_id,status,approval_status,start_at,end_at,created_at)
values
  ('ad-unmatched-region','Alexandria-only campaign','https://cdn.example.test/alexandria.webp',
   'https://example.test/alexandria','HOME_SPONSORED','ACTIVE','APPROVED',null,null,now());

insert into public.advertisement_target_locations(advertisement_id,geo_area_id)
values ('ad-unmatched-region','00000000-0000-4000-8000-000000000202');

do $test$
declare
  v_count integer;
  v_level text;
  v_distance double precision;
  v_bad_global_count integer;
begin
  -- A visitor who selected Menoufia but did not provide GPS must not receive
  -- an Alexandria-only campaign disguised as an Egypt-wide/global campaign.
  select count(*) into v_count
  from public.get_mnty_targeted_advertisements('EG','17','1701',null,null,'HOME_SPONSORED',50)
  where advertisement_id='ad-unmatched-region';
  if v_count<>0 then
    raise exception 'P9_GEO_01_UNMATCHED_REGION_LEAKED_WITHOUT_GPS:%',v_count;
  end if;

  -- When coordinates are explicitly supplied, the same eligible campaign may
  -- participate only as a computed nearest match, never as GLOBAL.
  select match_level,distance_km into v_level,v_distance
  from public.get_mnty_targeted_advertisements('EG','17','1701',30.6440,30.6940,'HOME_SPONSORED',50)
  where advertisement_id='ad-unmatched-region';
  if v_level is distinct from 'NEAREST' or v_distance is null or v_distance<=0 then
    raise exception 'P9_GEO_01_NEAREST_MATCH_NOT_PRESERVED:%:%',v_level,v_distance;
  end if;

  select count(*) into v_bad_global_count
  from public.get_mnty_targeted_advertisements('EG','17','1701',null,null,'HOME_SPONSORED',50)
  where match_level='GLOBAL' and advertisement_id not like 'GLOBAL-%';
  if v_bad_global_count<>0 then
    raise exception 'P9_GEO_01_NON_GLOBAL_ID_LABELLED_GLOBAL:%',v_bad_global_count;
  end if;

  select count(*) into v_count
  from public.get_mnty_targeted_advertisements('EG','17','1701',null,null,'HOME_SPONSORED',50)
  where advertisement_id='GLOBAL-00000000-0000-4000-8000-000000000101'
    and match_level='GLOBAL';
  if v_count<>1 then
    raise exception 'P9_GEO_01_REAL_PLATFORM_GLOBAL_AD_NOT_PRESERVED:%',v_count;
  end if;
end;
$test$;

select 'P9-GEO-01 targeted-ad no-false-global regression: PASS' as result;
