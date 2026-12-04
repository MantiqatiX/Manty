-- RC935: create the internal marketing campaign workspace on Production.
-- Live read-only inspection on 2026-12-04 confirmed the campaign tables and RPCs
-- are absent from the Production schema and campaign migrations absent from its ledger.
-- This bootstrap intentionally creates tables/indexes only. Client access remains deny-by-
-- default until RC936 installs confirmed-Auth RPCs and RC941 installs scoped read policies.
-- No external advertising platform publishing or spend execution is enabled.

-- RC453: secure internal marketing campaign planning and partner collaboration.
-- This creates an internal workflow only. It does not publish ads to Meta/TikTok/Google.
create table public.marketing_campaigns (
  id uuid primary key default pg_catalog.gen_random_uuid(),
  tenant_id character varying not null,
  business_id uuid not null references public.businesses(id) on delete restrict,
  created_by uuid not null,
  title character varying(160) not null check (pg_catalog.length(pg_catalog.btrim(title)) between 3 and 160),
  objective character varying(32) not null check (objective in ('AWARENESS','TRAFFIC','LEADS','SALES','ENGAGEMENT','APP_INSTALLS')),
  channels text[] not null check (pg_catalog.cardinality(channels) between 1 and 8),
  budget numeric(14,2) not null check (budget >= 0),
  idempotency_key text not null check (pg_catalog.length(idempotency_key) between 8 and 100),
  currency character varying(3) not null check (pg_catalog.length(currency)=3 and pg_catalog.translate(currency,'ABCDEFGHIJKLMNOPQRSTUVWXYZ','')=''),
  start_at timestamp with time zone,
  end_at timestamp with time zone,
  target_audience jsonb not null default '{}'::jsonb check (pg_catalog.jsonb_typeof(target_audience) = 'object'),
  brief text check (brief is null or pg_catalog.length(brief) <= 5000),
  status character varying(20) not null default 'DRAFT'
    check (status in ('DRAFT','PLANNED','IN_REVIEW','APPROVED','PAUSED','COMPLETED','CANCELLED')),
  created_at timestamp with time zone not null default pg_catalog.now(),
  updated_at timestamp with time zone not null default pg_catalog.now(),
  unique(business_id,idempotency_key),
  check (
    (start_at is null and end_at is null)
    or (start_at is not null and end_at is not null and start_at < end_at)
  )
);

create index marketing_campaigns_business_status_idx
  on public.marketing_campaigns(business_id,status,created_at desc);
create index marketing_campaigns_tenant_created_idx
  on public.marketing_campaigns(tenant_id,created_at desc);

create table public.marketing_campaign_participants (
  id uuid primary key default pg_catalog.gen_random_uuid(),
  tenant_id character varying not null,
  business_id uuid not null references public.businesses(id) on delete restrict,
  campaign_id uuid not null references public.marketing_campaigns(id) on delete cascade,
  provider_id uuid not null references public.marketing_provider_profiles(id) on delete restrict,
  role character varying(24) not null
    check (role in ('CREATIVE','CONTENT','MEDIA_BUYING','ANALYTICS','ACCOUNT_MANAGER','REFERRAL')),
  allocation_percent numeric(5,2) not null default 0
    check (allocation_percent >= 0 and allocation_percent <= 100),
  agreed_value numeric(14,2) not null default 0 check (agreed_value >= 0),
  status character varying(16) not null default 'INVITED'
    check (status in ('INVITED','ACCEPTED','DECLINED','ACTIVE','COMPLETED','REMOVED')),
  invited_by uuid not null,
  responded_at timestamp with time zone,
  created_at timestamp with time zone not null default pg_catalog.now(),
  updated_at timestamp with time zone not null default pg_catalog.now(),
  unique(campaign_id,provider_id)
);

create index marketing_campaign_participants_provider_status_idx
  on public.marketing_campaign_participants(provider_id,status);
create index marketing_campaign_participants_business_campaign_idx
  on public.marketing_campaign_participants(business_id,campaign_id,status);

alter table public.marketing_campaigns enable row level security;
alter table public.marketing_campaign_participants enable row level security;

revoke all privileges on table public.marketing_campaigns, public.marketing_campaign_participants
  from public, anon, authenticated;
grant select on table public.marketing_campaigns, public.marketing_campaign_participants
  to authenticated;
