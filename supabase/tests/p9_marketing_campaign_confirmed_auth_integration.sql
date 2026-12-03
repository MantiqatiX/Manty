-- P9-AUTH-01 regression: all RC453 campaign and partner operations require an explicit confirmed Auth claim.
-- Run only after the RC453 fixture/migration/integration in disposable PostgreSQL.
set role authenticated;
do $p9_auth_01_test$
declare
  v_actor uuid := '30000000-0000-4000-8000-000000000011';
  v_business uuid := '30000000-0000-4000-8000-000000000001';
  v_provider uuid := '40000000-0000-4000-8000-000000000001';
  v_campaign uuid;
  v_participant uuid;
  v_result jsonb;
  v_mode text;
  v_rejected boolean;
begin
  perform set_config(
    'request.jwt.claims',
    pg_catalog.jsonb_build_object('sub',v_actor::text,'is_anonymous',false)::text,
    false
  );
  perform set_config('request.jwt.claim.sub',v_actor::text,false);

  v_result := public.create_marketing_campaign_backend(
    v_actor,v_business,'P9-AUTH-01 Confirmed Auth Test','LEADS',array['META'],100,
    'p9_auth_01-confirmed-auth-0001','EGP',
    pg_catalog.now()+interval '1 day',pg_catalog.now()+interval '2 days',
    '{}'::jsonb,'Disposable confirmed-identity fixture'
  );
  v_campaign := (v_result->>'campaign_id')::uuid;
  if v_result->>'status' <> 'DRAFT' then
    raise exception 'P9_AUTH_01_CONFIRMED_IDENTITY_CAMPAIGN_CREATE_FAILED';
  end if;

  v_result := public.invite_marketing_campaign_partner_backend(
    v_actor,v_campaign,v_provider,'MEDIA_BUYING',10,10
  );
  v_participant := (v_result->>'participant_id')::uuid;
  if v_result->>'status' <> 'INVITED' then
    raise exception 'P9_AUTH_01_CONFIRMED_IDENTITY_INVITE_FAILED';
  end if;

  foreach v_mode in array array['MISSING','NULL','TRUE'] loop
    if v_mode='MISSING' then
      perform set_config(
        'request.jwt.claims',
        pg_catalog.jsonb_build_object('sub',v_actor::text)::text,
        false
      );
    elsif v_mode='NULL' then
      perform set_config(
        'request.jwt.claims',
        pg_catalog.jsonb_build_object('sub',v_actor::text,'is_anonymous',null)::text,
        false
      );
    else
      perform set_config(
        'request.jwt.claims',
        pg_catalog.jsonb_build_object('sub',v_actor::text,'is_anonymous',true)::text,
        false
      );
    end if;

    if public.mnty_can_manage_marketing_business(v_business) is distinct from false then
      raise exception 'P9_AUTH_01_HELPER_ACCEPTED_%_AUTH_CLAIM',v_mode;
    end if;

    v_rejected := false;
    begin
      perform public.create_marketing_campaign_backend(
        v_actor,v_business,'Must Be Rejected','LEADS',array['META'],100,
        'p9_auth_01-rejected-'||pg_catalog.lower(v_mode),'EGP',null,null,'{}'::jsonb,null
      );
    exception when others then
      if sqlerrm='AUTH_REQUIRED' then v_rejected:=true; else raise; end if;
    end;
    if not v_rejected then raise exception 'P9_AUTH_01_CREATE_ACCEPTED_%_AUTH_CLAIM',v_mode; end if;

    v_rejected := false;
    begin
      perform public.invite_marketing_campaign_partner_backend(
        v_actor,v_campaign,v_provider,'MEDIA_BUYING',10,10
      );
    exception when others then
      if sqlerrm='AUTH_REQUIRED' then v_rejected:=true; else raise; end if;
    end;
    if not v_rejected then raise exception 'P9_AUTH_01_INVITE_ACCEPTED_%_AUTH_CLAIM',v_mode; end if;

    v_rejected := false;
    begin
      perform public.respond_marketing_campaign_invitation_backend(
        v_actor,v_participant,'ACCEPTED'
      );
    exception when others then
      if sqlerrm='AUTH_REQUIRED' then v_rejected:=true; else raise; end if;
    end;
    if not v_rejected then raise exception 'P9_AUTH_01_RESPOND_ACCEPTED_%_AUTH_CLAIM',v_mode; end if;

    v_rejected := false;
    begin
      perform public.update_marketing_campaign_status_backend(
        v_actor,v_campaign,'CANCELLED'
      );
    exception when others then
      if sqlerrm='AUTH_REQUIRED' then v_rejected:=true; else raise; end if;
    end;
    if not v_rejected then raise exception 'P9_AUTH_01_STATUS_ACCEPTED_%_AUTH_CLAIM',v_mode; end if;
  end loop;

  perform set_config(
    'request.jwt.claims',
    pg_catalog.jsonb_build_object('sub',v_actor::text,'is_anonymous',false)::text,
    false
  );

  if public.mnty_can_manage_marketing_business(v_business) is distinct from true then
    raise exception 'P9_AUTH_01_CONFIRMED_IDENTITY_WRONGFULLY_DENIED';
  end if;

  if (select status from public.marketing_campaigns where id=v_campaign) <> 'DRAFT'
     or (select status from public.marketing_campaign_participants where id=v_participant) <> 'INVITED' then
    raise exception 'P9_AUTH_01_REJECTED_CALL_MUTATED_CAMPAIGN_STATE';
  end if;

  if exists (
    select 1 from public.marketing_campaigns
    where business_id=v_business and idempotency_key like 'p9_auth_01-rejected-%'
  ) then
    raise exception 'P9_AUTH_01_REJECTED_CREATE_LEFT_CAMPAIGN_ROWS';
  end if;
end;
$p9_auth_01_test$;
reset role;
select 'P9-AUTH-01 explicit confirmed-auth campaign boundary: PASS' as result;
