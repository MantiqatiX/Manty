-- RC937: require an explicitly confirmed Supabase Auth identity for CRM table access.
-- Restrictive policies compose with existing business/owner/platform policies; they do not widen access.
-- Missing or NULL is_anonymous claims fail closed for authenticated clients.

alter table public.marketing_leads enable row level security;
drop policy if exists mnty_marketing_leads_confirmed_auth_guard on public.marketing_leads;
create policy mnty_marketing_leads_confirmed_auth_guard
  on public.marketing_leads
  as restrictive
  for all
  to authenticated
  using (((select (auth.jwt() ->> 'is_anonymous')::boolean) is false))
  with check (((select (auth.jwt() ->> 'is_anonymous')::boolean) is false));

alter table public.marketing_provider_profiles enable row level security;
drop policy if exists mnty_marketing_provider_profiles_confirmed_auth_guard on public.marketing_provider_profiles;
create policy mnty_marketing_provider_profiles_confirmed_auth_guard
  on public.marketing_provider_profiles
  as restrictive
  for all
  to authenticated
  using (((select (auth.jwt() ->> 'is_anonymous')::boolean) is false))
  with check (((select (auth.jwt() ->> 'is_anonymous')::boolean) is false));
