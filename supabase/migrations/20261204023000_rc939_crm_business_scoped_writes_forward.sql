-- RC939: forward repair for Production CRM business-scoped writes and owner branding.
-- Live Production policy read on 2026-12-04 showed the legacy requester-only INSERT
-- and broad owner-profile ALL policy. Reapply reviewed RC116 constraints forward-only.
-- RC937 independently requires an explicit confirmed Auth claim.
-- RC116: bind direct CRM writes to the caller's own business membership.
-- Canonical lead creation remains in marketing-lead-create (service role).
-- Direct inserts are retained only as a constrained compatibility path.
drop policy if exists "Users create marketing leads" on public.marketing_leads;
create policy "Users create marketing leads"
  on public.marketing_leads
  for insert
  to authenticated
  with check (
    coalesce((select auth.jwt()->>'is_anonymous'), 'false') <> 'true'
    and requester_user_id = auth.uid()
    and status = 'OPEN'
    and source = 'PLATFORM'
    and currency = 'EGP'
    and assigned_provider_id is null
    and (
      requester_business_id is null
      or exists (
        select 1
        from public.user_memberships um
        join public.businesses b
          on b.id = public.marketing_leads.requester_business_id
        where um.user_id = auth.uid()
          and um.status = 'ACTIVE'
          and um.business_id = b.id
          and um.tenant_id = b.tenant_id
      )
    )
  );

-- A provider profile is created through the reviewed onboarding/admin path.
-- Owners may read their own profile and edit only its branding assets; they
-- cannot create/delete profiles or change its business, ownership, or approval state.
drop policy if exists "Owners manage their marketing provider profile" on public.marketing_provider_profiles;

-- Legacy owner profiles with business_id NULL (including the RC926 owner fixture)
-- retain owner-only branding access. Their business_id cannot be changed because it
-- is not included in the authenticated UPDATE column grants below. A bound profile
-- still requires an exact ACTIVE membership for that business and tenant.
drop policy if exists "Owners view own marketing provider profile" on public.marketing_provider_profiles;
drop policy if exists "Owners update own provider profile branding" on public.marketing_provider_profiles;

create policy "Owners view own marketing provider profile"
  on public.marketing_provider_profiles
  for select
  to authenticated
  using (
    coalesce((select auth.jwt()->>'is_anonymous'), 'false') <> 'true'
    and owner_user_id = auth.uid()
    and (
      business_id is null
      or exists (
        select 1
        from public.user_memberships um
        join public.businesses b
          on b.id = public.marketing_provider_profiles.business_id
        where um.user_id = auth.uid()
          and um.status = 'ACTIVE'
          and um.business_id = b.id
          and um.tenant_id = b.tenant_id
      )
    )
  );

create policy "Owners update own provider profile branding"
  on public.marketing_provider_profiles
  for update
  to authenticated
  using (
    coalesce((select auth.jwt()->>'is_anonymous'), 'false') <> 'true'
    and owner_user_id = auth.uid()
    and (
      business_id is null
      or exists (
        select 1
        from public.user_memberships um
        join public.businesses b
          on b.id = public.marketing_provider_profiles.business_id
        where um.user_id = auth.uid()
          and um.status = 'ACTIVE'
          and um.business_id = b.id
          and um.tenant_id = b.tenant_id
      )
    )
  )
  with check (
    coalesce((select auth.jwt()->>'is_anonymous'), 'false') <> 'true'
    and owner_user_id = auth.uid()
    and (
      business_id is null
      or exists (
        select 1
        from public.user_memberships um
        join public.businesses b
          on b.id = public.marketing_provider_profiles.business_id
        where um.user_id = auth.uid()
          and um.status = 'ACTIVE'
          and um.business_id = b.id
          and um.tenant_id = b.tenant_id
      )
    )
  );

-- The provider UI currently updates only image path, branding settings, and timestamp.
-- Column-level grants prevent direct owner APIs from changing business/owner/status/
-- verification/ranking fields, even if an update policy were accidentally broadened.
revoke all privileges
  on table public.marketing_provider_profiles
  from authenticated;
grant select
  on table public.marketing_provider_profiles
  to authenticated;

-- Remove legacy per-column grants as well; table-level REVOKE does not revoke
-- column-specific privileges granted independently in older releases.
do $column_acl$
declare
  v_column record;
begin
  for v_column in
    select a.attname
    from pg_catalog.pg_attribute a
    where a.attrelid='public.marketing_provider_profiles'::regclass
      and a.attnum>0
      and not a.attisdropped
  loop
    execute pg_catalog.format(
      'revoke all privileges (%I) on table public.marketing_provider_profiles from authenticated',
      v_column.attname
    );
  end loop;
end;
$column_acl$;

grant update (profile_image_path, settings, updated_at)
  on table public.marketing_provider_profiles
  to authenticated;

