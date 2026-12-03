-- Disposable PostgreSQL 17 fixture for the order status module permission boundary.
DO $roles$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname='anon') THEN CREATE ROLE anon NOLOGIN; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname='authenticated') THEN CREATE ROLE authenticated NOLOGIN; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname='service_role') THEN CREATE ROLE service_role NOLOGIN BYPASSRLS; END IF;
END;
$roles$;

CREATE SCHEMA IF NOT EXISTS auth;

CREATE OR REPLACE FUNCTION auth.uid()
RETURNS uuid
LANGUAGE sql
STABLE
AS $function$
  SELECT nullif(current_setting('request.jwt.claim.sub', true), '')::uuid;
$function$;

CREATE OR REPLACE FUNCTION auth.jwt()
RETURNS jsonb
LANGUAGE sql
STABLE
AS $function$
  SELECT coalesce(nullif(current_setting('request.jwt.claims', true), '')::jsonb, '{}'::jsonb);
$function$;

GRANT USAGE ON SCHEMA auth TO anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION auth.uid() TO anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION auth.jwt() TO anon, authenticated, service_role;

CREATE TABLE public.orders (
  id uuid PRIMARY KEY,
  tenant_id varchar NOT NULL,
  business_id uuid NOT NULL,
  branch_id varchar,
  customer_id uuid,
  status varchar NOT NULL,
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE public.user_memberships (
  id varchar PRIMARY KEY,
  user_id uuid NOT NULL,
  tenant_id varchar NOT NULL,
  business_id uuid,
  branch_id varchar,
  role varchar NOT NULL,
  permissions jsonb,
  status varchar NOT NULL DEFAULT 'ACTIVE'
);

CREATE TABLE public.payment_intents (
  id varchar PRIMARY KEY,
  order_id uuid NOT NULL,
  status varchar NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE public.order_status_history (
  id varchar PRIMARY KEY,
  tenant_id varchar NOT NULL,
  business_id uuid NOT NULL,
  branch_id varchar,
  order_id uuid NOT NULL,
  old_status varchar,
  new_status varchar NOT NULL,
  changed_by uuid,
  reason text,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- A prior implementation exists in the live system. The forward migration
-- replaces it while preserving the exact public signature.
CREATE OR REPLACE FUNCTION public.update_order_status_backend(
  p_order_id uuid,
  p_tenant_id character varying,
  p_user_id uuid,
  p_new_status character varying,
  p_reason text DEFAULT NULL::text
)
RETURNS jsonb
LANGUAGE sql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
  SELECT NULL::jsonb;
$function$;

INSERT INTO public.orders(id,tenant_id,business_id,branch_id,customer_id,status)
VALUES
 ('30000000-0000-4000-8000-000000000001','tenant-a','20000000-0000-4000-8000-000000000001','branch-a','40000000-0000-4000-8000-000000000001','PENDING'),
 ('30000000-0000-4000-8000-000000000002','tenant-a','20000000-0000-4000-8000-000000000001','branch-b','40000000-0000-4000-8000-000000000001','PENDING'),
 ('30000000-0000-4000-8000-000000000003','tenant-a','20000000-0000-4000-8000-000000000002','branch-z','40000000-0000-4000-8000-000000000001','PENDING'),
 ('30000000-0000-4000-8000-000000000004','tenant-a','20000000-0000-4000-8000-000000000001','branch-a','40000000-0000-4000-8000-000000000002','PENDING'),
 ('30000000-0000-4000-8000-000000000005','tenant-a','20000000-0000-4000-8000-000000000001','branch-a','40000000-0000-4000-8000-000000000003','PENDING'),
 ('30000000-0000-4000-8000-000000000006','tenant-a','20000000-0000-4000-8000-000000000001','branch-a','40000000-0000-4000-8000-000000000004','PENDING'),
 ('30000000-0000-4000-8000-000000000007','tenant-a','20000000-0000-4000-8000-000000000001','branch-a','40000000-0000-4000-8000-000000000005','PENDING'),
 ('30000000-0000-4000-8000-000000000008','tenant-a','20000000-0000-4000-8000-000000000001','branch-a','40000000-0000-4000-8000-000000000006','PENDING'),
 ('30000000-0000-4000-8000-000000000009','tenant-a','20000000-0000-4000-8000-000000000001','branch-a','40000000-0000-4000-8000-000000000007','PENDING'),
 ('30000000-0000-4000-8000-000000000010','tenant-a','20000000-0000-4000-8000-000000000001','branch-a','40000000-0000-4000-8000-000000000008','PENDING'),
 ('30000000-0000-4000-8000-000000000011','tenant-a','20000000-0000-4000-8000-000000000001','branch-a','50000000-0000-4000-8000-000000000001','PENDING'),
 ('30000000-0000-4000-8000-000000000012','tenant-a','20000000-0000-4000-8000-000000000001','branch-a','40000000-0000-4000-8000-000000000010','PENDING'),
 ('30000000-0000-4000-8000-000000000013','tenant-a','20000000-0000-4000-8000-000000000001','branch-a','40000000-0000-4000-8000-000000000011','PENDING'),
 ('30000000-0000-4000-8000-000000000014','tenant-a','20000000-0000-4000-8000-000000000001','branch-a','50000000-0000-4000-8000-000000000002','PENDING'),
 ('30000000-0000-4000-8000-000000000015','tenant-a','20000000-0000-4000-8000-000000000001','branch-a','50000000-0000-4000-8000-000000000001','PENDING'),
 ('30000000-0000-4000-8000-000000000016','tenant-a','20000000-0000-4000-8000-000000000001','branch-a','50000000-0000-4000-8000-000000000002','CONFIRMED'),
 ('30000000-0000-4000-8000-000000000017','tenant-a','20000000-0000-4000-8000-000000000002','branch-a','50000000-0000-4000-8000-000000000002','PENDING'),
 ('30000000-0000-4000-8000-000000000018','tenant-a','20000000-0000-4000-8000-000000000001','branch-a','50000000-0000-4000-8000-000000000002','PENDING'),
 ('30000000-0000-4000-8000-000000000019','tenant-a','20000000-0000-4000-8000-000000000001','branch-a','50000000-0000-4000-8000-000000000002','PENDING');

INSERT INTO public.user_memberships(id,user_id,tenant_id,business_id,branch_id,role,permissions,status)
VALUES
 ('manager-a','40000000-0000-4000-8000-000000000001','tenant-a','20000000-0000-4000-8000-000000000001','branch-a','MANAGER','{}','ACTIVE'),
 ('admin-other-business','40000000-0000-4000-8000-000000000002','tenant-a','20000000-0000-4000-8000-000000000002','branch-z','ADMIN','{}','ACTIVE'),
 ('no-update','40000000-0000-4000-8000-000000000003','tenant-a','20000000-0000-4000-8000-000000000001','branch-a','MANAGER','{"orders_update":false}','ACTIVE'),
 ('read-only','40000000-0000-4000-8000-000000000004','tenant-a','20000000-0000-4000-8000-000000000001','branch-a','MANAGER','{"orders_read_only":true}','ACTIVE'),
 ('module-false','40000000-0000-4000-8000-000000000005','tenant-a','20000000-0000-4000-8000-000000000001','branch-a','MANAGER','{"modules":{"ORDERS":false}}','ACTIVE'),
 ('array-view','40000000-0000-4000-8000-000000000006','tenant-a','20000000-0000-4000-8000-000000000001','branch-a','MANAGER','{"modules":{"ORDERS":["view"]}}','ACTIVE'),
 ('array-update','40000000-0000-4000-8000-000000000007','tenant-a','20000000-0000-4000-8000-000000000001','branch-a','MANAGER','{"modules":{"ORDERS":["update"]}}','ACTIVE'),
 ('object-view','40000000-0000-4000-8000-000000000008','tenant-a','20000000-0000-4000-8000-000000000001','branch-a','MANAGER','{"modules":{"ORDERS":{"view":true}}}','ACTIVE'),
 ('object-update','40000000-0000-4000-8000-000000000009','tenant-a','20000000-0000-4000-8000-000000000001','branch-a','MANAGER','{"modules":{"ORDERS":{"update":true}}}','ACTIVE'),
 ('tenant-owner','40000000-0000-4000-8000-000000000010','tenant-a',NULL,NULL,'OWNER',NULL,'ACTIVE'),
 ('array-manage','40000000-0000-4000-8000-000000000011','tenant-a','20000000-0000-4000-8000-000000000001','branch-a','MANAGER','{"modules":{"ORDERS":["manage"]}}','ACTIVE'),
 ('object-write','40000000-0000-4000-8000-000000000012','tenant-a','20000000-0000-4000-8000-000000000001','branch-a','MANAGER','{"modules":{"ORDERS":{"write":true}}}','ACTIVE'),
 ('partially-scoped-owner','40000000-0000-4000-8000-000000000013','tenant-a',NULL,'branch-a','OWNER','{"modules":{"ORDERS":["update"]}}','ACTIVE'),
 ('scoped-owner-a','40000000-0000-4000-8000-000000000014','tenant-a','20000000-0000-4000-8000-000000000001','branch-a','OWNER','{"modules":{"ORDERS":["update"]}}','ACTIVE'),
 ('malformed-module','40000000-0000-4000-8000-000000000015','tenant-a','20000000-0000-4000-8000-000000000001','branch-a','MANAGER','{"modules":{"ORDERS":"allow"}}','ACTIVE');

INSERT INTO public.payment_intents(id,order_id,status)
VALUES ('paid-intent','30000000-0000-4000-8000-000000000015','SUCCEEDED');

GRANT SELECT ON public.orders,public.order_status_history TO authenticated;
