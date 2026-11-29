DO $roles$
BEGIN
  CREATE ROLE anon NOLOGIN;
EXCEPTION WHEN duplicate_object THEN NULL;
END
$roles$;

DO $roles$
BEGIN
  CREATE ROLE authenticated NOLOGIN;
EXCEPTION WHEN duplicate_object THEN NULL;
END
$roles$;

DO $roles$
BEGIN
  CREATE ROLE mantiqatix_public_job_reader
    NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT NOREPLICATION BYPASSRLS;
EXCEPTION WHEN duplicate_object THEN NULL;
END
$roles$;

DROP TABLE IF EXISTS public.jobs CASCADE;
DROP TABLE IF EXISTS public.branches CASCADE;
DROP TABLE IF EXISTS public.businesses CASCADE;
DROP TABLE IF EXISTS public.tenants CASCADE;

CREATE TABLE public.tenants (
  id varchar PRIMARY KEY,
  name varchar NOT NULL,
  code varchar NOT NULL,
  status varchar NOT NULL,
  settings jsonb NOT NULL DEFAULT '{}'::jsonb
);

CREATE TABLE public.businesses (
  id uuid PRIMARY KEY,
  tenant_id varchar NOT NULL,
  name varchar NOT NULL,
  code varchar NOT NULL,
  status varchar NOT NULL,
  settings jsonb NOT NULL DEFAULT '{}'::jsonb
);

CREATE TABLE public.branches (
  id uuid PRIMARY KEY,
  tenant_id varchar NOT NULL,
  business_id uuid NOT NULL,
  status varchar NOT NULL
);

CREATE TABLE public.jobs (
  id uuid PRIMARY KEY,
  owner_user_id uuid NOT NULL,
  tenant_id varchar NOT NULL,
  business_id uuid,
  title varchar NOT NULL,
  company_name varchar NOT NULL,
  category varchar NOT NULL,
  location varchar NOT NULL DEFAULT '',
  job_type varchar NOT NULL DEFAULT 'دوام كامل',
  salary_range varchar NOT NULL DEFAULT '',
  description text NOT NULL DEFAULT '',
  requirements text NOT NULL DEFAULT '',
  employer_name varchar NOT NULL DEFAULT '',
  employer_phone varchar NOT NULL DEFAULT '',
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.tenants ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.tenants FORCE ROW LEVEL SECURITY;
ALTER TABLE public.businesses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.businesses FORCE ROW LEVEL SECURITY;
ALTER TABLE public.branches ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.branches FORCE ROW LEVEL SECURITY;
ALTER TABLE public.jobs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.jobs FORCE ROW LEVEL SECURITY;

REVOKE ALL ON public.tenants, public.businesses, public.branches, public.jobs FROM PUBLIC, anon, authenticated, mantiqatix_public_job_reader;

INSERT INTO public.tenants (id, name, code, status, settings) VALUES
('tenant-a', 'Production Tenant A', 'PROD-A', 'ACTIVE', '{"purpose":"production"}'::jsonb),
('tenant-b', 'Production Tenant B', 'PROD-B', 'ACTIVE', '{"purpose":"production"}'::jsonb),
('tenant-test-isolation', 'Isolation Test Tenant', 'TENANT_TEST_ISOLATION', 'ACTIVE', '{"purpose":"test"}'::jsonb),
('tenant-inactive', 'Inactive Tenant', 'INACTIVE', 'INACTIVE', '{"purpose":"production"}'::jsonb);

INSERT INTO public.businesses (id, tenant_id, name, code, status, settings) VALUES
('d0000000-0000-4000-8000-000000000001', 'tenant-a', 'شركة المثال', 'BIZ-A', 'ACTIVE',
 '{"catalog_public_enabled":true,"bizcatalog":{"operationalStatus":"ACTIVE","isFrozen":false}}'::jsonb),
('d0000000-0000-4000-8000-000000000002', 'tenant-b', 'شركة أخرى', 'BIZ-B', 'ACTIVE',
 '{"catalog_public_enabled":true,"bizcatalog":{"operationalStatus":"ACTIVE","isFrozen":false}}'::jsonb),
('d0000000-0000-4000-8000-000000000003', 'tenant-a', 'نشاط غير منشور', 'BIZ-UNPUBLISHED', 'ACTIVE',
 '{"catalog_public_enabled":false,"bizcatalog":{"operationalStatus":"ACTIVE"}}'::jsonb),
('d0000000-0000-4000-8000-000000000004', 'tenant-a', 'نشاط غير نشط', 'BIZ-INACTIVE', 'INACTIVE',
 '{"catalog_public_enabled":true,"bizcatalog":{"operationalStatus":"ACTIVE"}}'::jsonb),
('d0000000-0000-4000-8000-000000000005', 'tenant-a', 'نشاط موقوف', 'BIZ-PAUSED', 'ACTIVE',
 '{"catalog_public_enabled":true,"bizcatalog":{"operationalStatus":"INACTIVE"}}'::jsonb),
('d0000000-0000-4000-8000-000000000006', 'tenant-test-isolation', 'نشاط اختبار', 'BIZ-TEST', 'ACTIVE',
 '{"catalog_public_enabled":true,"bizcatalog":{"operationalStatus":"ACTIVE"}}'::jsonb),
('d0000000-0000-4000-8000-000000000007', 'tenant-inactive', 'نشاط مستأجر غير نشط', 'BIZ-INACTIVE-TENANT', 'ACTIVE',
 '{"catalog_public_enabled":true,"bizcatalog":{"operationalStatus":"ACTIVE"}}'::jsonb);

INSERT INTO public.branches (id, tenant_id, business_id, status) VALUES
('e0000000-0000-4000-8000-000000000001', 'tenant-a', 'd0000000-0000-4000-8000-000000000001', 'ACTIVE'),
('e0000000-0000-4000-8000-000000000002', 'tenant-b', 'd0000000-0000-4000-8000-000000000002', 'ACTIVE'),
('e0000000-0000-4000-8000-000000000004', 'tenant-a', 'd0000000-0000-4000-8000-000000000004', 'ACTIVE'),
('e0000000-0000-4000-8000-000000000005', 'tenant-a', 'd0000000-0000-4000-8000-000000000005', 'ACTIVE'),
('e0000000-0000-4000-8000-000000000006', 'tenant-test-isolation', 'd0000000-0000-4000-8000-000000000006', 'ACTIVE'),
('e0000000-0000-4000-8000-000000000007', 'tenant-inactive', 'd0000000-0000-4000-8000-000000000007', 'ACTIVE');

INSERT INTO public.jobs (
  id, owner_user_id, tenant_id, business_id, title, company_name, category,
  location, job_type, salary_range, description, requirements, employer_name,
  employer_phone, is_active
) VALUES
(
  'a0000000-0000-4000-8000-000000000001',
  'b0000000-0000-4000-8000-000000000001',
  'tenant-a',
  'd0000000-0000-4000-8000-000000000001',
  'محاسب',
  'شركة المثال',
  'محاسبة',
  'طنطا',
  'دوام كامل',
  'حسب الخبرة',
  'وظيفة محاسب بدوام كامل',
  'خبرة سنة على الأقل',
  'المالك الخاص',
  '+201000000001',
  true
),
(
  'a0000000-0000-4000-8000-000000000002',
  'b0000000-0000-4000-8000-000000000001',
  'tenant-a',
  'd0000000-0000-4000-8000-000000000001',
  'وظيفة مغلقة',
  'شركة المثال',
  'إدارة',
  'طنطا',
  'دوام كامل',
  '',
  'إعلان غير نشط',
  '',
  'المالك الخاص',
  '+201000000001',
  false
),
(
  'a0000000-0000-4000-8000-000000000003',
  'b0000000-0000-4000-8000-000000000002',
  'tenant-b',
  'd0000000-0000-4000-8000-000000000002',
  'مندوب مبيعات',
  'شركة أخرى',
  'مبيعات',
  'شبين الكوم',
  'دوام كامل',
  '',
  'وظيفة لنشاط آخر',
  '',
  'جهة أخرى',
  '+201000000002',
  true
),
(
  'a0000000-0000-4000-8000-000000000004',
  'b0000000-0000-4000-8000-000000000003',
  'tenant-a',
  'd0000000-0000-4000-8000-000000000003',
  'وظيفة بنشاط غير منشور',
  'نشاط غير منشور',
  'إدارة',
  'طنطا',
  'دوام كامل',
  '',
  'لا يجب إظهار الوظيفة',
  '',
  'جهة خاصة',
  '+201000000003',
  true
),
(
  'a0000000-0000-4000-8000-000000000005',
  'b0000000-0000-4000-8000-000000000004',
  'tenant-a',
  'd0000000-0000-4000-8000-000000000004',
  'وظيفة نشاط غير نشط',
  'نشاط غير نشط',
  'إدارة',
  'طنطا',
  'دوام كامل',
  '',
  'لا يجب إظهار الوظيفة',
  '',
  'جهة خاصة',
  '+201000000004',
  true
),
(
  'a0000000-0000-4000-8000-000000000006',
  'b0000000-0000-4000-8000-000000000005',
  'tenant-a',
  'd0000000-0000-4000-8000-000000000005',
  'وظيفة نشاط موقوف',
  'نشاط موقوف',
  'إدارة',
  'طنطا',
  'دوام كامل',
  '',
  'لا يجب إظهار الوظيفة',
  '',
  'جهة خاصة',
  '+201000000005',
  true
),
(
  'a0000000-0000-4000-8000-000000000007',
  'b0000000-0000-4000-8000-000000000006',
  'tenant-test-isolation',
  'd0000000-0000-4000-8000-000000000006',
  'وظيفة مستأجر اختبار',
  'نشاط اختبار',
  'إدارة',
  'طنطا',
  'دوام كامل',
  '',
  'لا يجب إظهار الوظيفة',
  '',
  'جهة خاصة',
  '+201000000006',
  true
),
(
  'a0000000-0000-4000-8000-000000000008',
  'b0000000-0000-4000-8000-000000000007',
  'tenant-inactive',
  'd0000000-0000-4000-8000-000000000007',
  'وظيفة مستأجر غير نشط',
  'نشاط مستأجر غير نشط',
  'إدارة',
  'طنطا',
  'دوام كامل',
  '',
  'لا يجب إظهار الوظيفة',
  '',
  'جهة خاصة',
  '+201000000007',
  true
),
(
  'a0000000-0000-4000-8000-000000000009',
  'b0000000-0000-4000-8000-000000000009',
  'tenant-b',
  'd0000000-0000-4000-8000-000000000001',
  'إعلان بمستأجر غير مطابق',
  'شركة المثال',
  'محاسبة',
  'طنطا',
  'دوام كامل',
  '',
  'إعلان غير مطابق للمستأجر',
  '',
  'جهة خاصة',
  '+201000000009',
  true
);
