-- RC944: expose a minimal, authorization-checked list of eligible marketing partners.
-- Managers must never query raw provider profiles across tenant/business boundaries.
-- This RPC is the only cross-business provider picker projection; it returns no owner
-- UUID, contact, description, settings, media path, or private profile metadata.
create or replace function public.list_marketing_invitable_providers_backend(
  p_business_id uuid,
  p_limit integer default 100
)
returns table(
  id uuid,
  business_id uuid,
  name_ar character varying,
  provider_kind character varying,
  status character varying,
  is_verified boolean
)
language plpgsql
stable
security definer
set search_path = ''
as $function$
begin
  if auth.uid() is null
     or (select (auth.jwt() ->> 'is_anonymous')::boolean) is not false then
    raise exception 'AUTH_REQUIRED';
  end if;

  if p_limit is null or p_limit < 1 or p_limit > 100 then
    raise exception 'MARKETING_PROVIDER_LIMIT_INVALID';
  end if;

  if not public.mnty_can_manage_marketing_business(p_business_id) then
    raise exception 'MARKETING_BUSINESS_SCOPE_REQUIRED';
  end if;

  return query
  select
    p.id,
    p.business_id,
    p.name_ar,
    p.provider_kind,
    p.status,
    p.is_verified
  from public.marketing_provider_profiles p
  where p.status = 'ACTIVE'
    and p.is_verified is true
    and p.provider_kind in ('PARTNER_COMPANY','FREELANCER')
    and p.owner_user_id is not null
    and p.business_id is distinct from p_business_id
  order by p.name_ar, p.id
  limit p_limit;
end;
$function$;

revoke all on function public.list_marketing_invitable_providers_backend(uuid,integer)
  from public, anon, service_role;
grant execute on function public.list_marketing_invitable_providers_backend(uuid,integer)
  to authenticated;
