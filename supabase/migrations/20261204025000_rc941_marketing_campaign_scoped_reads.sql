-- RC941: activate confirmed-identity, business-scoped read policies for campaign workspace.
-- Table creation and least-privilege grants are established by RC935; RPCs by RC936.
-- Restrictive auth guards compose with the campaign/participant read projections below.
alter table public.marketing_campaigns enable row level security;
alter table public.marketing_campaign_participants enable row level security;

drop policy if exists marketing_campaigns_confirmed_auth_guard on public.marketing_campaigns;
create policy marketing_campaigns_confirmed_auth_guard
  on public.marketing_campaigns
  as restrictive
  for all
  to authenticated
  using (((select (auth.jwt() ->> 'is_anonymous')::boolean) is false))
  with check (((select (auth.jwt() ->> 'is_anonymous')::boolean) is false));

drop policy if exists marketing_campaign_participants_confirmed_auth_guard on public.marketing_campaign_participants;
create policy marketing_campaign_participants_confirmed_auth_guard
  on public.marketing_campaign_participants
  as restrictive
  for all
  to authenticated
  using (((select (auth.jwt() ->> 'is_anonymous')::boolean) is false))
  with check (((select (auth.jwt() ->> 'is_anonymous')::boolean) is false));

drop policy if exists marketing_campaigns_scoped_read on public.marketing_campaigns;
create policy marketing_campaigns_scoped_read
  on public.marketing_campaigns
  for select
  to authenticated
  using (
    public.mnty_can_manage_marketing_business(business_id)
    or (
      (select (auth.jwt() ->> 'is_anonymous')::boolean) is false
      and exists (
        select 1
        from public.marketing_campaign_participants cp
        join public.marketing_provider_profiles p on p.id = cp.provider_id
        where cp.campaign_id = marketing_campaigns.id
          and p.owner_user_id = auth.uid()
          and cp.status in ('INVITED','ACCEPTED','ACTIVE')
      )
    )
  );

drop policy if exists marketing_campaign_participants_scoped_read on public.marketing_campaign_participants;
create policy marketing_campaign_participants_scoped_read
  on public.marketing_campaign_participants
  for select
  to authenticated
  using (
    public.mnty_can_manage_marketing_business(business_id)
    or (
      (select (auth.jwt() ->> 'is_anonymous')::boolean) is false
      and exists (
        select 1
        from public.marketing_provider_profiles p
        where p.id = marketing_campaign_participants.provider_id
          and p.owner_user_id = auth.uid()
      )
    )
  );

revoke all privileges on table public.marketing_campaigns, public.marketing_campaign_participants
  from public, anon;
grant select on table public.marketing_campaigns, public.marketing_campaign_participants
  to authenticated;
