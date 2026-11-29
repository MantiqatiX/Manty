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

DROP TABLE IF EXISTS public.jobs CASCADE;

CREATE TABLE public.jobs (
  id uuid PRIMARY KEY,
  owner_user_id uuid NOT NULL,
  tenant_id varchar NOT NULL,
  business_id uuid,
  title varchar NOT NULL,
  company_name varchar NOT NULL,
  category varchar,
  location varchar,
  job_type varchar,
  salary_range varchar,
  description text,
  requirements text,
  employer_name varchar NOT NULL DEFAULT '',
  employer_phone varchar NOT NULL DEFAULT '',
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.jobs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.jobs FORCE ROW LEVEL SECURITY;
REVOKE ALL ON public.jobs FROM PUBLIC, anon, authenticated;

INSERT INTO public.jobs (
  id, owner_user_id, tenant_id, business_id, title, company_name, category,
  location, job_type, salary_range, description, requirements, is_active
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
  NULL,
  'إعلان غير نشط',
  NULL,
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
  NULL,
  'وظيفة لنشاط آخر',
  NULL,
  true
);
