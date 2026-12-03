-- RC943: retire global provider-profile raw reads and bind platform CRM scope
-- to the protected private.platform_admins registry.
-- This is a marketing-scoped forward repair; it deliberately does not rely on
-- the legacy public.is_platform_admin() implementation in Production.
begin;

do $preflight$
declare
  v_provider_rls boolean;
  v_provider_force boolean;
  v_lead_rls boolean;
  v_helper_owner oid;
  v_helper_secdef boolean;
  v_helper_config text[];
  v_owner_read text;
  v_owner_update text;
  v_owner_check text;
  v_crm_read text;
begin
  select c.relrowsecurity,c.relforcerowsecurity
    into v_provider_rls,v_provider_force
  from pg_catalog.pg_class c
  join pg_catalog.pg_namespace n on n.oid=c.relnamespace
  where n.nspname='public' and c.relname='marketing_provider_profiles' and c.relkind in ('r','p');
  if v_provider_rls is distinct from true or v_provider_force is distinct from true then
    raise exception 'RC943_PROVIDER_PROFILE_RLS_FORCE_REQUIRED';
  end if;

  select c.relrowsecurity into v_lead_rls
  from pg_catalog.pg_class c
  join pg_catalog.pg_namespace n on n.oid=c.relnamespace
  where n.nspname='public' and c.relname='marketing_leads' and c.relkind in ('r','p');
  if v_lead_rls is distinct from true then
    raise exception 'RC943_MARKETING_LEADS_RLS_REQUIRED';
  end if;

  select p.proowner,p.prosecdef,p.proconfig
    into v_helper_owner,v_helper_secdef,v_helper_config
  from pg_catalog.pg_proc p
  where p.oid=pg_catalog.to_regprocedure('private.mnty_marketing_is_platform_admin()');
  if v_helper_owner is null
     or v_helper_secdef is distinct from true
     or not (coalesce(v_helper_config,array[]::text[]) @> array['search_path=""'])
     or not exists (select 1 from pg_catalog.pg_roles r where r.oid=v_helper_owner and r.rolbypassrls)
     or not pg_catalog.has_function_privilege('authenticated','private.mnty_marketing_is_platform_admin()','EXECUTE')
     or pg_catalog.has_function_privilege('anon','private.mnty_marketing_is_platform_admin()','EXECUTE')
     or pg_catalog.has_function_privilege('service_role','private.mnty_marketing_is_platform_admin()','EXECUTE') then
    raise exception 'RC943_PROTECTED_PLATFORM_AUTHORITY_HELPER_REQUIRED';
  end if;

  if pg_catalog.has_table_privilege('anon','public.marketing_provider_profiles','SELECT')
     or pg_catalog.has_table_privilege('anon','public.marketing_provider_profiles','MAINTAIN')
     or not pg_catalog.has_table_privilege('authenticated','public.marketing_provider_profiles','SELECT')
     or not pg_catalog.has_table_privilege('service_role','public.marketing_provider_profiles','SELECT')
     or pg_catalog.has_table_privilege('authenticated','public.marketing_provider_profiles','INSERT')
     or pg_catalog.has_table_privilege('authenticated','public.marketing_provider_profiles','UPDATE')
     or pg_catalog.has_table_privilege('authenticated','public.marketing_provider_profiles','DELETE')
     or pg_catalog.has_table_privilege('authenticated','public.marketing_provider_profiles','MAINTAIN')
     or pg_catalog.has_table_privilege('authenticated','public.marketing_provider_profiles','REFERENCES')
     or pg_catalog.has_table_privilege('authenticated','public.marketing_provider_profiles','TRIGGER')
     or pg_catalog.has_table_privilege('authenticated','public.marketing_provider_profiles','TRUNCATE')
     or pg_catalog.has_table_privilege('authenticated','public.marketing_provider_profiles','MAINTAIN')
     or pg_catalog.has_table_privilege('authenticated','public.marketing_provider_profiles','REFERENCES')
     or pg_catalog.has_table_privilege('authenticated','public.marketing_provider_profiles','TRIGGER')
     or pg_catalog.has_table_privilege('authenticated','public.marketing_provider_profiles','TRUNCATE') then
    raise exception 'RC943_PROVIDER_PROFILE_ACL_PREREQUISITE_FAILED';
  end if;
  if exists (
    select 1
    from information_schema.columns c
    where c.table_schema='public'
      and c.table_name='marketing_provider_profiles'
      and (
        pg_catalog.has_column_privilege('anon','public.marketing_provider_profiles',c.column_name,'SELECT')
        or pg_catalog.has_column_privilege('anon','public.marketing_provider_profiles',c.column_name,'INSERT')
        or pg_catalog.has_column_privilege('anon','public.marketing_provider_profiles',c.column_name,'UPDATE')
        or pg_catalog.has_column_privilege('anon','public.marketing_provider_profiles',c.column_name,'REFERENCES')
        or pg_catalog.has_column_privilege('authenticated','public.marketing_provider_profiles',c.column_name,'INSERT')
        or (
          c.column_name not in ('profile_image_path','settings','updated_at')
          and pg_catalog.has_column_privilege('authenticated','public.marketing_provider_profiles',c.column_name,'UPDATE')
        )
      )
  ) then
    raise exception 'RC943_PROVIDER_PROFILE_COLUMN_ACL_PREREQUISITE_FAILED';
  end if;

  if not exists (
    select 1 from pg_catalog.pg_policies p
    where p.schemaname='public' and p.tablename='marketing_leads'
      and p.policyname='mnty_marketing_leads_confirmed_auth_guard'
      and p.permissive='RESTRICTIVE' and p.cmd='ALL' and 'authenticated'=any(p.roles)
  ) or not exists (
    select 1 from pg_catalog.pg_policies p
    where p.schemaname='public' and p.tablename='marketing_provider_profiles'
      and p.policyname='mnty_marketing_provider_profiles_confirmed_auth_guard'
      and p.permissive='RESTRICTIVE' and p.cmd='ALL' and 'authenticated'=any(p.roles)
  ) then
    raise exception 'RC943_RC937_CONFIRMED_AUTH_GUARDS_REQUIRED';
  end if;

  select p.qual into v_crm_read
  from pg_catalog.pg_policies p
  where p.schemaname='public' and p.tablename='marketing_provider_profiles'
    and p.policyname='CRM managers view marketing providers'
    and p.permissive='PERMISSIVE' and p.cmd='SELECT' and 'authenticated'=any(p.roles);
  if v_crm_read is null
     or v_crm_read not ilike '%um.tenant_id%'
     or v_crm_read not ilike '%b.tenant_id%'
     or v_crm_read not ilike '%marketing_provider_profiles.business_id%' then
    raise exception 'RC943_RC938_BUSINESS_TENANT_CRM_SCOPE_REQUIRED';
  end if;

  select p.qual into v_owner_read
  from pg_catalog.pg_policies p
  where p.schemaname='public' and p.tablename='marketing_provider_profiles'
    and p.policyname='Owners view own marketing provider profile'
    and p.cmd='SELECT' and 'authenticated'=any(p.roles);
  select p.qual,p.with_check into v_owner_update,v_owner_check
  from pg_catalog.pg_policies p
  where p.schemaname='public' and p.tablename='marketing_provider_profiles'
    and p.policyname='Owners update own provider profile branding'
    and p.cmd='UPDATE' and 'authenticated'=any(p.roles);
  if v_owner_read is null or v_owner_read not ilike '%auth.uid()%' or v_owner_read not ilike '%owner_user_id%'
     or v_owner_update is null or v_owner_check is null
     or v_owner_update not ilike '%auth.uid()%' or v_owner_update not ilike '%owner_user_id%'
     or v_owner_check not ilike '%auth.uid()%' or v_owner_check not ilike '%owner_user_id%' then
    raise exception 'RC943_RC939_OWNER_READ_AND_BRANDING_POLICIES_REQUIRED';
  end if;
end;
$preflight$;

-- Retire public ACTIVE-row access to the raw base table. Public discovery remains
-- available only through public-catalog and public-catalog-directory projections.
drop policy if exists "Public can view active marketing providers"
  on public.marketing_provider_profiles;

-- Global provider-profile reads are restricted to the protected platform registry
-- or an active, tenant/business-scoped CRM membership. A tenant role can never
-- obtain platform-wide access by setting tenant_id=MNTY-PLATFORM.
drop policy if exists "CRM managers view marketing providers"
  on public.marketing_provider_profiles;
create policy "CRM managers view marketing providers"
  on public.marketing_provider_profiles
  for select
  to authenticated
  using (
    (select auth.jwt() ->> 'is_anonymous') is not distinct from 'false'
    and (
      (select private.mnty_marketing_is_platform_admin())
      or (
        marketing_provider_profiles.business_id is not null
        and exists (
          select 1
          from public.user_memberships um
          join public.businesses b
            on b.id = marketing_provider_profiles.business_id
          where um.user_id = auth.uid()
            and um.status = 'ACTIVE'
            and (
              um.business_id = marketing_provider_profiles.business_id
              or (
                um.business_id is null
                and upper(coalesce(um.role,'')) in ('SUPER_ADMIN','ADMIN')
              )
            )
            and b.tenant_id <> 'MNTY-PLATFORM'
            and um.tenant_id = b.tenant_id
            and upper(coalesce(um.role,'')) in (
              'SUPER_ADMIN','ADMIN','OWNER','MANAGER','BUSINESS_OWNER'
            )
            and (
              upper(coalesce(marketing_provider_profiles.status,'')) = 'ACTIVE'
              or upper(coalesce(um.role,'')) in ('SUPER_ADMIN','ADMIN','OWNER','BUSINESS_OWNER')
            )
        )
      )
    )
  );

-- CRM lead readers also require the protected platform registry for global access.
-- Ordinary managers remain limited by an exact business + tenant membership join.
drop policy if exists "CRM managers view marketing leads"
  on public.marketing_leads;
create policy "CRM managers view marketing leads"
  on public.marketing_leads
  for select
  to authenticated
  using (
    (select auth.jwt() ->> 'is_anonymous') is not distinct from 'false'
    and (
      (select private.mnty_marketing_is_platform_admin())
      or (
        requester_business_id is not null
        and exists (
          select 1
          from public.user_memberships um
          join public.businesses b
            on b.id = public.marketing_leads.requester_business_id
          where um.user_id = auth.uid()
            and um.status = 'ACTIVE'
            and (
              um.business_id = b.id
              or (
                um.business_id is null
                and upper(coalesce(um.role,'')) in ('SUPER_ADMIN','ADMIN')
              )
            )
            and b.tenant_id <> 'MNTY-PLATFORM'
            and um.tenant_id = b.tenant_id
            and upper(coalesce(um.role,'')) in (
              'SUPER_ADMIN','ADMIN','OWNER','MANAGER','BUSINESS_OWNER'
            )
        )
      )
    )
  );

-- Owners may change the logo only inside settings.branding.logo_path. The
-- broad JSONB settings column must not let an owner alter platform-controlled
-- showcase, verification, ranking, routing or visibility metadata.
create or replace function public.mnty_guard_provider_profile_branding_only()
returns trigger
language plpgsql
set search_path = ''
as $function$
declare
  v_old_settings jsonb;
  v_new_settings jsonb;
begin
  if current_user <> 'authenticated' then
    return new;
  end if;

  v_old_settings := coalesce(old.settings, '{}'::jsonb);
  v_new_settings := coalesce(new.settings, '{}'::jsonb);

  if (v_new_settings - 'branding') is distinct from (v_old_settings - 'branding') then
    raise exception 'PROVIDER_PROFILE_OWNER_SETTINGS_NOT_BRANDING'
      using errcode = '42501';
  end if;

  if v_new_settings ? 'branding'
     and pg_catalog.jsonb_typeof(v_new_settings->'branding') is distinct from 'object' then
    raise exception 'PROVIDER_PROFILE_OWNER_BRANDING_OBJECT_REQUIRED'
      using errcode = '42501';
  end if;

  if (coalesce(v_new_settings->'branding', '{}'::jsonb) - 'logo_path')
       is distinct from
     (coalesce(v_old_settings->'branding', '{}'::jsonb) - 'logo_path') then
    raise exception 'PROVIDER_PROFILE_OWNER_SETTINGS_NOT_BRANDING'
      using errcode = '42501';
  end if;

  return new;
end;
$function$;

revoke all on function public.mnty_guard_provider_profile_branding_only()
  from public, anon, service_role;
-- Trigger functions cannot be invoked as ordinary SQL functions; the grant keeps
-- authenticated row updates compatible with PostgreSQL's trigger-function ACL check.
grant execute on function public.mnty_guard_provider_profile_branding_only()
  to authenticated;
drop trigger if exists mnty_provider_profile_branding_only
  on public.marketing_provider_profiles;
create trigger mnty_provider_profile_branding_only
  before update of settings on public.marketing_provider_profiles
  for each row
  execute function public.mnty_guard_provider_profile_branding_only();

do $postflight$
declare
  v_provider_policy text;
  v_lead_policy text;
begin
  if exists (
    select 1 from pg_catalog.pg_policies p
    where p.schemaname='public' and p.tablename='marketing_provider_profiles'
      and p.policyname='Public can view active marketing providers'
  ) then
    raise exception 'RC943_GLOBAL_PUBLIC_PROVIDER_POLICY_REMAINS';
  end if;

  select p.qual into v_provider_policy
  from pg_catalog.pg_policies p
  where p.schemaname='public' and p.tablename='marketing_provider_profiles'
    and p.policyname='CRM managers view marketing providers'
    and p.permissive='PERMISSIVE' and p.cmd='SELECT' and 'authenticated'=any(p.roles);
  if v_provider_policy is null
     or v_provider_policy not ilike '%mnty_marketing_is_platform_admin%'
     or v_provider_policy not ilike '%um.tenant_id%'
     or v_provider_policy not ilike '%b.tenant_id%'
     or v_provider_policy not ilike '%marketing_provider_profiles.business_id%' then
    raise exception 'RC943_REGISTRY_AND_TENANT_SCOPED_PROVIDER_POLICY_REQUIRED';
  end if;

  select p.qual into v_lead_policy
  from pg_catalog.pg_policies p
  where p.schemaname='public' and p.tablename='marketing_leads'
    and p.policyname='CRM managers view marketing leads'
    and p.permissive='PERMISSIVE' and p.cmd='SELECT' and 'authenticated'=any(p.roles);
  if v_lead_policy is null
     or v_lead_policy not ilike '%mnty_marketing_is_platform_admin%'
     or v_lead_policy not ilike '%um.tenant_id%'
     or v_lead_policy not ilike '%b.tenant_id%'
     or v_lead_policy not ilike '%marketing_leads.requester_business_id%' then
    raise exception 'RC943_REGISTRY_AND_TENANT_SCOPED_LEAD_POLICY_REQUIRED';
  end if;

  if not exists (
    select 1 from pg_catalog.pg_trigger t
    join pg_catalog.pg_proc p on p.oid=t.tgfoid
    where t.tgrelid='public.marketing_provider_profiles'::regclass
      and t.tgname='mnty_provider_profile_branding_only'
      and not t.tgisinternal
      and p.proname='mnty_guard_provider_profile_branding_only'
      and p.prosecdef=false
  ) then
    raise exception 'RC943_PROVIDER_PROFILE_BRANDING_TRIGGER_REQUIRED';
  end if;
  if pg_catalog.has_table_privilege('anon','public.marketing_provider_profiles','SELECT')
     or pg_catalog.has_table_privilege('anon','public.marketing_provider_profiles','MAINTAIN')
     or pg_catalog.has_table_privilege('anon','public.marketing_provider_profiles','INSERT')
     or pg_catalog.has_table_privilege('anon','public.marketing_provider_profiles','UPDATE')
     or pg_catalog.has_table_privilege('anon','public.marketing_provider_profiles','DELETE')
     or exists (
       select 1
       from information_schema.columns c
       where c.table_schema='public'
         and c.table_name='marketing_provider_profiles'
         and (
           pg_catalog.has_column_privilege('anon','public.marketing_provider_profiles',c.column_name,'SELECT')
           or pg_catalog.has_column_privilege('anon','public.marketing_provider_profiles',c.column_name,'INSERT')
           or pg_catalog.has_column_privilege('anon','public.marketing_provider_profiles',c.column_name,'UPDATE')
           or pg_catalog.has_column_privilege('anon','public.marketing_provider_profiles',c.column_name,'REFERENCES')
         )
     )
     or pg_catalog.has_table_privilege('authenticated','public.marketing_provider_profiles','INSERT')
     or pg_catalog.has_table_privilege('authenticated','public.marketing_provider_profiles','UPDATE')
     or pg_catalog.has_table_privilege('authenticated','public.marketing_provider_profiles','DELETE')
     or exists (
       select 1
       from information_schema.columns c
       where c.table_schema='public'
         and c.table_name='marketing_provider_profiles'
         and (
           pg_catalog.has_column_privilege('anon','public.marketing_provider_profiles',c.column_name,'SELECT')
           or pg_catalog.has_column_privilege('anon','public.marketing_provider_profiles',c.column_name,'INSERT')
           or pg_catalog.has_column_privilege('anon','public.marketing_provider_profiles',c.column_name,'UPDATE')
           or pg_catalog.has_column_privilege('anon','public.marketing_provider_profiles',c.column_name,'REFERENCES')
           or pg_catalog.has_column_privilege('authenticated','public.marketing_provider_profiles',c.column_name,'INSERT')
           or (
             c.column_name not in ('profile_image_path','settings','updated_at')
             and pg_catalog.has_column_privilege('authenticated','public.marketing_provider_profiles',c.column_name,'UPDATE')
           )
         )
     )
     or pg_catalog.has_column_privilege('authenticated','public.marketing_provider_profiles','status','UPDATE') then
    raise exception 'RC943_PROVIDER_PROFILE_BASE_OR_APPROVAL_MUTATION_PRIVILEGE_REMAINS';
  end if;
end;
$postflight$;

commit;
