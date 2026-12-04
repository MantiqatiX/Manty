-- RC942: private registry-backed platform authority for P8 marketing authorization.
-- Production currently has a legacy public.is_platform_admin() that trusts broad
-- user_memberships role metadata. P8 must not use it for global CRM/campaign scope.
-- This helper reads only the protected private.platform_admins registry and fails
-- closed for missing, NULL, or anonymous Auth claims.
begin;

do $preflight$
begin
  if to_regclass('private.platform_admins') is null then
    raise exception 'RC942_PROTECTED_PLATFORM_ADMIN_REGISTRY_REQUIRED';
  end if;
  if not exists (
    select 1
    from pg_catalog.pg_class c
    join pg_catalog.pg_namespace n on n.oid=c.relnamespace
    where n.nspname='private'
      and c.relname='platform_admins'
      and c.relrowsecurity
  ) then
    raise exception 'RC942_PLATFORM_ADMIN_REGISTRY_RLS_REQUIRED';
  end if;
  if pg_catalog.has_table_privilege('anon','private.platform_admins','SELECT')
     or pg_catalog.has_table_privilege('authenticated','private.platform_admins','SELECT')
     or pg_catalog.has_table_privilege('anon','private.platform_admins','INSERT')
     or pg_catalog.has_table_privilege('authenticated','private.platform_admins','INSERT')
     or pg_catalog.has_table_privilege('anon','private.platform_admins','UPDATE')
     or pg_catalog.has_table_privilege('authenticated','private.platform_admins','UPDATE')
     or pg_catalog.has_table_privilege('anon','private.platform_admins','DELETE')
     or pg_catalog.has_table_privilege('authenticated','private.platform_admins','DELETE') then
    raise exception 'RC942_PLATFORM_ADMIN_REGISTRY_CLIENT_PRIVILEGE_FOUND';
  end if;
end;
$preflight$;

create or replace function private.mnty_marketing_is_platform_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $function$
  select auth.uid() is not null
    and (select auth.jwt() ->> 'is_anonymous') is not distinct from 'false'
    and exists (
      select 1
      from private.platform_admins pa
      where pa.user_id = auth.uid()
    );
$function$;

revoke all on function private.mnty_marketing_is_platform_admin()
  from public, anon, service_role;
grant usage on schema private to authenticated;
grant execute on function private.mnty_marketing_is_platform_admin()
  to authenticated;

-- RC943 uses this named restrictive SELECT guard as a release precondition.
-- RC937's all-command guard remains in place as independent defense in depth.
drop policy if exists marketing_provider_profiles_confirmed_auth_select
  on public.marketing_provider_profiles;
create policy marketing_provider_profiles_confirmed_auth_select
  on public.marketing_provider_profiles
  as restrictive
  for select
  to authenticated
  using ((select auth.jwt() ->> 'is_anonymous') is not distinct from 'false');

commit;
