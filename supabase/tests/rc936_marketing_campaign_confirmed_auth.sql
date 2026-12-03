-- RC936 regression: every campaign mutation rejects missing is_anonymous.
-- Run only after the RC453 disposable fixture and migration.
set role authenticated;
do $test$
declare
  actor uuid := '30000000-0000-4000-8000-000000000011';
  business_id uuid := '30000000-0000-4000-8000-000000000001';
  rejected boolean;
begin
  perform set_config('request.jwt.claim.sub', actor::text, false);
  perform set_config('request.jwt.claims', pg_catalog.jsonb_build_object('sub', actor::text)::text, false);

  if public.mnty_can_manage_marketing_business(business_id) then
    raise exception 'missing is_anonymous claim was accepted by marketing business helper';
  end if;

  -- Explicit NULL is not a confirmed identity either.
  perform set_config('request.jwt.claims',
    pg_catalog.jsonb_build_object('sub', actor::text, 'is_anonymous', null)::text, false);
  if public.mnty_can_manage_marketing_business(business_id) then
    raise exception 'NULL is_anonymous claim was accepted by marketing business helper';
  end if;
  rejected := false;
  begin
    perform public.create_marketing_campaign_backend(
      actor, business_id, 'Null Claim Campaign', 'LEADS', array['META'], 1,
      'null-auth-0001', 'EGP', null, null, '{}'::jsonb, null
    );
  exception when others then
    if sqlerrm = 'AUTH_REQUIRED' then rejected := true; else raise; end if;
  end;
  if not rejected then raise exception 'campaign creation accepted NULL is_anonymous claim'; end if;

  -- Re-test the truly absent claim after the explicit NULL case.
  perform set_config('request.jwt.claims', pg_catalog.jsonb_build_object('sub', actor::text)::text, false);
  rejected := false;
  begin
    perform public.create_marketing_campaign_backend(
      actor, business_id, 'Missing Claim Campaign', 'LEADS', array['META'], 1,
      'missing-auth-0001', 'EGP', null, null, '{}'::jsonb, null
    );
  exception when others then
    if sqlerrm = 'AUTH_REQUIRED' then rejected := true; else raise; end if;
  end;
  if not rejected then raise exception 'campaign creation accepted missing is_anonymous claim'; end if;

  rejected := false;
  begin
    perform public.invite_marketing_campaign_partner_backend(
      actor, '50000000-0000-4000-8000-000000000001',
      '40000000-0000-4000-8000-000000000001', 'MEDIA_BUYING', 0, 0
    );
  exception when others then
    if sqlerrm = 'AUTH_REQUIRED' then rejected := true; else raise; end if;
  end;
  if not rejected then raise exception 'campaign invitation accepted missing is_anonymous claim'; end if;

  rejected := false;
  begin
    perform public.respond_marketing_campaign_invitation_backend(
      actor, '60000000-0000-4000-8000-000000000001', 'ACCEPTED'
    );
  exception when others then
    if sqlerrm = 'AUTH_REQUIRED' then rejected := true; else raise; end if;
  end;
  if not rejected then raise exception 'campaign response accepted missing is_anonymous claim'; end if;

  rejected := false;
  begin
    perform public.update_marketing_campaign_status_backend(
      actor, '50000000-0000-4000-8000-000000000001', 'PAUSED'
    );
  exception when others then
    if sqlerrm = 'AUTH_REQUIRED' then rejected := true; else raise; end if;
  end;
  if not rejected then raise exception 'campaign status update accepted missing is_anonymous claim'; end if;
end
$test$;
reset role;
