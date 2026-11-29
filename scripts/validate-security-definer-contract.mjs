import fs from 'node:fs';

const migrationDir='supabase/migrations';
const migrationFiles=fs.readdirSync(migrationDir).filter(f=>f.endsWith('.sql')).sort();
const expected=[
  'admin_create_global_ad(varchar,text,text,timestamptz,timestamptz)',
  'create_job_backend(uuid,text,varchar,uuid,text,text,text,text,text,text,text,text)',
  'create_medical_appointment_backend(uuid,text,uuid,text,bigint,text)',
  'create_payment_intent_backend(varchar,uuid,numeric,varchar,varchar,varchar,varchar)',
  'mnty_active_membership(varchar,uuid,varchar)',
  'mnty_can(text,varchar,uuid,varchar)',
  'mnty_can_platform_admin()',
  'update_medical_appointment_status_backend(uuid,text,text)'
];

const hardening=migrationFiles
  .filter(f=>/^20261004003842_rc336_harden_authenticated_security_definer_search_paths\.sql$/.test(f))
  .map(f=>fs.readFileSync(migrationDir+'/'+f,'utf8'))
  .join('\n');

if(!hardening) throw new Error('RC336 SECURITY DEFINER hardening migration is missing.');
for(const signature of expected){
  const marker='alter function public.'+signature+' set search_path=public,pg_temp;';
  if(!hardening.includes(marker)){
    throw new Error('SECURITY DEFINER search_path hardening missing: '+signature);
  }
}

const verify=fs.readFileSync('scripts/verify-rc337-security-definer-hardening.sql','utf8');
for(const marker of [
  'expected_anon',
  'expected_authenticated',
  'has_function_privilege',
  'security_definer',
  'search_path=public, pg_temp',
  'get_mnty_targeted_advertisements'
]){
  if(!verify.includes(marker)) throw new Error('RC337 verification contract marker missing: '+marker);
}

const rc340='supabase/migrations/20261007000102_rc340_live_security_boundary_assertions.sql';
if(!fs.existsSync(rc340)) throw new Error('RC340 live security-boundary assertion migration is missing.');
const rc340Sql=fs.readFileSync(rc340,'utf8');
for(const marker of [
  'RC340_RLS_DISABLED',
  'RC340_RLS_NO_POLICY',
  'has_function_privilege',
  'search_path=public, pg_temp',
  'get_mnty_targeted_advertisements',
  'digital_page_payment_events',
  'RC340_PAYMENT_EVENTS_POLICY_DRIFT'
]){
  if(!rc340Sql.includes(marker)) throw new Error('RC340 security-boundary marker missing: '+marker);
}



const rc340Tables=[
  'orders','payment_intents','user_memberships','support_tickets',
  'ticket_messages','notifications','financial_obligations',
  'settlement_transactions','general_ledger'
];
for(const table of rc340Tables){
  if(!rc340Sql.includes("('"+table+"')"))
    throw new Error('RC340 live RLS assertion missing critical table: '+table);
}
for(const marker of [
  "('public.mnty_active_membership(character varying,uuid,character varying)',false,true)",
  "('public.mnty_can(text,character varying,uuid,character varying)',false,true)",
  "('public.get_mnty_targeted_advertisements(character varying,character varying,character varying,double precision,double precision,character varying,integer)',true,true)",
  "if v_auth is distinct from v.expected_auth",
  "if v_anon is distinct from v.expected_anon"
]){
  if(!rc340Sql.includes(marker)) throw new Error('RC340 expected privilege contract missing: '+marker);
}

const rc451='supabase/migrations/20261010200000_rc451_targeted_ads_empty_search_path.sql';
if(!fs.existsSync(rc451)) throw new Error('RC451 targeted-ad SECURITY DEFINER search_path migration is missing.');
const rc451Sql=fs.readFileSync(rc451,'utf8');
if(!rc451Sql.toLowerCase().includes('alter function public.get_mnty_targeted_advertisements(') || !rc451Sql.includes("set search_path = '';")){
  throw new Error('RC451 must pin the intentionally public targeted-ad RPC to an empty search_path.');
}
for(const marker of [
  'a.config in (\'search_path=""\',\'search_path=\')',
  'RC451 targeted ads empty search_path integration'
]){
  if(!verify.includes(marker) && marker==='RC451 targeted ads empty search_path integration'){
    const integration=fs.readFileSync('supabase/tests/rc451_targeted_ads_search_path_integration.sql','utf8');
    if(!integration.includes(marker)) throw new Error('RC451 integration contract missing: '+marker);
  } else if(marker!=='RC451 targeted ads empty search_path integration' && !verify.includes(marker)){
    throw new Error('RC451 verification query does not allow the empty targeted-ad search_path.');
  }
}


const rc424='supabase/migrations/20261009010000_rc424_atomic_digital_page_payment_webhook.sql';
if(!fs.existsSync(rc424)) throw new Error('RC424 digital-page payment processor migration is missing.');
const rc424Sql=fs.readFileSync(rc424,'utf8');
const paymentProcessor='process_verified_digital_page_payment_backend(uuid,text,text,text,boolean,numeric,text,text,text,jsonb)';
for(const marker of [
  'revoke all on function public.'+paymentProcessor+' from public;',
  'revoke all on function public.'+paymentProcessor+' from anon;',
  'revoke all on function public.'+paymentProcessor+' from authenticated;',
  'grant execute on function public.'+paymentProcessor+' to service_role;',
  'DIGITAL_PAGE_SIGNATURE_REQUIRED',
  'DIGITAL_PAGE_AMOUNT_CURRENCY_MISMATCH',
  'DIGITAL_PAGE_EVENT_ORDER_MISMATCH'
]){
  if(!rc424Sql.includes(marker)) throw new Error('RC424 payment processor security/idempotency contract missing: '+marker);
}

const rc933Path='supabase/migrations/20261129083000_rc933_public_business_jobs_read.sql';
if(!fs.existsSync(rc933Path)) throw new Error('RC933 public business jobs read migration is missing.');
const rc933Sql=fs.readFileSync(rc933Path,'utf8');
for(const required of [
  'mantiqatix_public_job_reader',
  'NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT NOREPLICATION BYPASSRLS',
  'id, business_id, tenant_id, title, company_name, category, location, job_type,',
  'GRANT SELECT (id, tenant_id, status, settings)',
  'GRANT SELECT (tenant_id, business_id, status)',
  'ALTER FUNCTION public.get_public_business_jobs(uuid) OWNER TO mantiqatix_public_job_reader',
  'REVOKE CREATE ON SCHEMA public FROM mantiqatix_public_job_reader',
  'SET search_path = \'\'',
  'j.tenant_id::text = b.tenant_id::text',
  'j.is_active IS TRUE',
  'b.status = \'ACTIVE\'',
  't.status = \'ACTIVE\'',
  'catalog_public_enabled',
  'RC933_PUBLIC_JOB_READER_ROLE_PROFILE_INVALID'
]){
  if(!rc933Sql.includes(required)) throw new Error('RC933 public job reader hardening contract missing: '+required);
}
if(rc933Sql.includes('ALTER ROLE mantiqatix_public_job_reader'))
  throw new Error('RC933 must validate the existing reader role, not mutate cluster role attributes.');

const rc934Path='supabase/migrations/20261129084000_rc934_business_wide_job_creator_scope.sql';
if(!fs.existsSync(rc934Path)) throw new Error('RC934 business-wide job creator migration is missing.');
const rc934Sql=fs.readFileSync(rc934Path,'utf8');
for(const required of [
  'mantiqatix_job_creator',
  'NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT NOREPLICATION BYPASSRLS',
  'GRANT SELECT (user_id, tenant_id, business_id, branch_id, role, status)',
  'GRANT INSERT (',
  'id, owner_user_id, tenant_id, business_id, title, company_name, category',
  'ALTER FUNCTION public.create_job_backend(uuid,text,varchar,uuid,text,text,text,text,text,text,text,text)',
  'OWNER TO mantiqatix_job_creator',
  'REVOKE CREATE ON SCHEMA public FROM mantiqatix_job_creator',
  'SECURITY DEFINER',
  'SET search_path = \'\'',
  'public.user_memberships',
  'public.jobs',
  'auth.uid()',
  'm.branch_id IS NULL',
  'ACTIVE_BUSINESS_WIDE_MEMBERSHIP_REQUIRED',
  'REVOKE EXECUTE ON FUNCTION public.create_job_backend',
  'GRANT EXECUTE ON FUNCTION public.create_job_backend',
  'p_job_id::uuid',
  'INVALID_JOB_ID',
  'RC934_JOB_CREATOR_ROLE_PROFILE_INVALID'
]){
  if(!rc934Sql.includes(required)) throw new Error('RC934 hardened job-creation contract missing: '+required);
}
if(rc934Sql.includes('ALTER ROLE mantiqatix_job_creator'))
  throw new Error('RC934 must validate the existing creator role, not mutate cluster role attributes.');
if(!rc934Sql.includes('p_user_id IS DISTINCT FROM auth.uid()'))
  throw new Error('RC934 job creation must fail closed for missing or mismatched Auth identity.');

const rc337Verifier=fs.readFileSync('scripts/verify-rc337-security-definer-hardening.sql','utf8');
for(const required of ['mantiqatix_public_job_reader','mantiqatix_job_creator','owner_name','public.get_public_business_jobs(uuid)'])
  if(!rc337Verifier.includes(required)) throw new Error('RC337 verifier does not cover least-privilege job owners: '+required);

for (const required of [
  'mantiqatix_job_manager_rc934',
  "member_role.rolname = 'postgres'",
  "current_user <> 'postgres'",
  "pg_catalog.pg_has_role('postgres'",
  'GRANT mantiqatix_job_creator TO postgres WITH SET TRUE',
  'GRANT mantiqatix_job_manager_rc934 TO postgres WITH SET TRUE',
  'REVOKE mantiqatix_job_creator FROM %I GRANTED BY %I',
  'REVOKE %I FROM mantiqatix_job_creator GRANTED BY %I',
  'REVOKE ADMIN OPTION FOR mantiqatix_job_manager_rc934 FROM postgres GRANTED BY %I',
  'RC934_JOB_CREATOR_ROLE_MEMBERSHIP_PRESENT_AFTER_OWNER_HANDOFF',
  'RC934_JOB_MANAGER_ROLE_MEMBERSHIP_PRESENT_AFTER_OWNER_HANDOFF',
  'GRANT USAGE, CREATE ON SCHEMA public TO mantiqatix_job_manager_rc934',
  'REVOKE CREATE ON SCHEMA public FROM mantiqatix_job_manager_rc934',
  'GRANT UPDATE (is_active) ON public.jobs TO mantiqatix_job_manager_rc934',
  'CREATE OR REPLACE FUNCTION public.get_owned_business_jobs_backend',
  'CREATE OR REPLACE FUNCTION public.set_owned_job_active_backend',
  'CREATE OR REPLACE FUNCTION public.get_owned_job_applications_backend',
  'OWNER TO mantiqatix_job_manager_rc934',
  'ACTIVE_BUSINESS_WIDE_MEMBERSHIP_REQUIRED',
  'OWNED_JOB_NOT_FOUND',
  "coalesce(auth.jwt() ->> 'is_anonymous', 'true') <> 'false'",
  'REVOKE EXECUTE ON FUNCTION public.get_owned_business_jobs_backend',
  'REVOKE EXECUTE ON FUNCTION public.set_owned_job_active_backend',
  'REVOKE EXECUTE ON FUNCTION public.get_owned_job_applications_backend'
]) {
  if (!rc934Sql.includes(required)) throw new Error('RC934 owner-dashboard RPC boundary missing: ' + required);
}
if (rc934Sql.includes('GRANT SELECT ON public.jobs TO authenticated')
    || rc934Sql.includes('GRANT SELECT ON public.job_applications TO authenticated')
    || rc934Sql.includes('GRANT UPDATE ON public.jobs TO authenticated')) {
  throw new Error('RC934 must not grant direct browser table access to owner job data.');
}
for (const required of [
  'public.get_owned_business_jobs_backend(character varying,uuid)',
  'public.set_owned_job_active_backend(character varying,uuid,uuid,boolean)',
  'public.get_owned_job_applications_backend(character varying,uuid,uuid)',
  'mantiqatix_job_manager_rc934'
]) {
  if (!rc337Verifier.includes(required)) throw new Error('RC337 inventory omits owner dashboard RPC: ' + required);
}

const publicJobsUi=fs.readFileSync('apps/catalog-frontend/src/components/storefront/BusinessJobsSection.tsx','utf8');
const managerJobsUi=fs.readFileSync('apps/catalog-frontend/src/components/merchant/BusinessJobsManager.tsx','utf8');
for(const [source,required] of [
  [publicJobsUi,"isMissingJobsRpc(error, 'get_public_business_jobs')"],
  [publicJobsUi,'if (!currentBusiness || backendUnavailable) return null;'],
  [managerJobsUi,"isMissingJobsRpc(queryError, 'get_owned_business_jobs_backend')"],
  [managerJobsUi,'backendAvailable &&'],
  [managerJobsUi,'لم يتم تفعيل وحدة الوظائف في قاعدة البيانات']
]){
  if(!source.includes(required)) throw new Error('Job module missing-RPC fail-closed UI contract missing: '+required);
}

const rc935Path='supabase/migrations/20261129085000_rc935_require_confirmed_auth_job_applications.sql';
if(!fs.existsSync(rc935Path)) throw new Error('RC935 confirmed Auth job applications migration is missing.');
const rc935Sql=fs.readFileSync(rc935Path,'utf8');
for(const required of [
  'mantiqatix_job_applicant',
  'NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT NOREPLICATION BYPASSRLS',
  'SET search_path = \'\'',
  'auth.jwt()',
  "->> 'is_anonymous'",
  "coalesce(auth.jwt() ->> 'is_anonymous', 'true') <> 'false'",
  'p_user_id IS DISTINCT FROM auth.uid()',
  'FOR SHARE',
  'OWNER TO mantiqatix_job_applicant',
  'REVOKE CREATE ON SCHEMA public FROM mantiqatix_job_applicant',
  'REVOKE EXECUTE ON FUNCTION public.submit_job_application_backend',
  'GRANT EXECUTE ON FUNCTION public.submit_job_application_backend',
  'GRANT UPDATE (id) ON public.jobs TO mantiqatix_job_applicant',
  'RC935_JOB_APPLICANT_ROLE_PROFILE_INVALID',
  'ON CONFLICT (job_id, applicant_user_id) DO NOTHING',
  'JOB_APPLICATION_CONFLICT_RETRY_REQUIRED',
  'APPLICANT_NAME_TOO_LONG',
  'APPLICANT_PHONE_TOO_LONG',
  'QUALIFICATIONS_TOO_LONG',
  'CV_SUMMARY_TOO_LONG',
  'FOR v_member_name IN',
  'FOR v_parent_role_name IN',
  'GRANTED BY %I',
  'RC935_JOB_APPLICANT_ROLE_MEMBERSHIP_REMAINS'
]){
  if(!rc935Sql.includes(required)) throw new Error('RC935 confirmed Auth application hardening contract missing: '+required);
}
if(rc935Sql.includes('ALTER ROLE mantiqatix_job_applicant'))
  throw new Error('RC935 must validate the existing applicant role, not mutate cluster role attributes.');
const rc935Workflow=fs.readFileSync('.github/workflows/rc935-job-applicant-auth.yml','utf8');
const rc930Concurrency=fs.readFileSync('supabase/tests/rc930_job_application_concurrency.sh','utf8');
const rc935DuplicateConcurrency=fs.readFileSync('supabase/tests/rc935_duplicate_application_concurrency.sh','utf8');
if(!rc935Workflow.includes('supabase/tests/rc930_job_application_concurrency.sh'))
  throw new Error('RC935 workflow must retain the application/deactivation concurrency regression.');
if(!rc930Concurrency.includes("jsonb_build_object('sub', '$actor_id', 'is_anonymous', false)"))
  throw new Error('RC930 concurrency regression must exercise a confirmed Auth session.');
if(!rc935Workflow.includes('supabase/tests/rc935_duplicate_application_concurrency.sh')
   || !rc935Workflow.includes('bash supabase/tests/rc935_duplicate_application_concurrency.sh'))
  throw new Error('RC935 workflow must run the duplicate idempotency race after applying the RC935 migration.');
if(!rc935DuplicateConcurrency.includes("jsonb_build_object('sub', '$actor_id', 'is_anonymous', false)")
   || !rc935DuplicateConcurrency.includes('RC935_DUPLICATE_CONCURRENCY_PASS'))
  throw new Error('RC935 duplicate concurrency regression must verify atomic idempotency under a confirmed Auth session.');
if(rc930Concurrency.includes('DUPLICATE_IDEMPOTENCY'))
  throw new Error('RC930 deactivation regression must remain independent from RC935 duplicate-idempotency coverage.');

const rc935Verifier=fs.readFileSync('scripts/verify-rc337-security-definer-hardening.sql','utf8');
for(const required of [
  'public.submit_job_application_backend(uuid,uuid,text,text,text,text)',
  'mantiqatix_job_applicant',
  'owner_name'
]){
  if(!rc935Verifier.includes(required)) throw new Error('RC337 verifier does not cover RC935 applicant boundary: '+required);
}

const currentWorkflow=fs.readFileSync('.github/workflows/pages.yml','utf8');
if(!currentWorkflow.includes('node scripts/validate-security-definer-contract.mjs')){
  throw new Error('SECURITY DEFINER validation is not wired into production CI.');
}
if(!currentWorkflow.includes('node scripts/validate-rbac-contract.mjs')){
  throw new Error('RBAC validation is not wired into production CI.');
}

console.log('RC340 SECURITY DEFINER/RBAC release contract: PASS');
