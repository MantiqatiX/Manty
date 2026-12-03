import assert from 'node:assert/strict';
import fs from 'node:fs';

const migration = fs.readFileSync(
  'supabase/migrations/20261204020000_p9_marketing_campaign_confirmed_auth.sql',
  'utf8'
);
const integration = fs.readFileSync(
  'supabase/tests/p9_marketing_campaign_confirmed_auth_integration.sql',
  'utf8'
);
const original = fs.readFileSync(
  'supabase/migrations/20261010220000_rc453_marketing_campaign_backend.sql',
  'utf8'
);
const productionAudit = fs.readFileSync(
  'docs/audits/PASS_2241_2250_RC452_RC453_CRM_CAMPAIGNS_LIVE_RECHECK_20261124.md',
  'utf8'
);
const activityModuleView = fs.readFileSync(
  'apps/catalog-frontend/src/modules/activities/ActivityModuleView.tsx',
  'utf8'
);
const workflow = fs.readFileSync('.github/workflows/module-professionalization.yml', 'utf8');

const expectedFunctions = [
  'mnty_can_manage_marketing_business',
  'create_marketing_campaign_backend',
  'invite_marketing_campaign_partner_backend',
  'respond_marketing_campaign_invitation_backend',
  'update_marketing_campaign_status_backend',
];
for (const name of expectedFunctions) {
  assert.match(migration, new RegExp('create or replace function public\\.' + name + '\\('),
    'P9-AUTH-01 must replace the exact RC453 function: ' + name);
}
assert.equal(
  (migration.match(/create or replace function public\./g) || []).length,
  5,
  'P9-AUTH-01 may replace only the existing helper and four RC453 RPCs'
);
assert.match(migration, /auth\.uid\(\) is null or \(auth\.jwt\(\) ->> 'is_anonymous'\) is distinct from 'false'/,
  'every PL/pgSQL campaign mutation must require an explicit confirmed Auth claim');
assert.equal(
  (migration.match(/auth\.uid\(\) is null or \(auth\.jwt\(\) ->> 'is_anonymous'\) is distinct from 'false'/g) || []).length,
  4,
  'all four mutation RPCs must reject missing, null and true anonymous claims'
);
assert.match(migration, /and \(auth\.jwt\(\) ->> 'is_anonymous'\) is not distinct from 'false'/,
  'the SQL authorization helper must return false when the claim is missing or null');
assert.doesNotMatch(migration, /coalesce\(\(auth\.jwt\(\) ->> 'is_anonymous'\)::boolean, false\)/,
  'P9-AUTH-01 must remove the permissive missing-claim fallback from all five functions');
assert.equal((migration.match(/security definer/gi) || []).length, 5);
assert.equal((migration.match(/set search_path = ''/gi) || []).length, 5);
assert.match(migration, /P9_AUTH_01_RC453_CAMPAIGN_TABLES_MISSING/);
assert.match(migration, /P9_AUTH_01_RC453_FUNCTION_MISSING/);
assert.match(migration, /has_function_privilege\('anon'/);
assert.match(migration, /has_function_privilege\('authenticated'/);
assert.match(migration, /P9_AUTH_01_EMPTY_SEARCH_PATH_REQUIRED/);
assert.match(migration, /P9_AUTH_01_EXECUTE_ACL_CHANGED/);
assert.match(migration, /is_anonymous[\s\S]*is not distinct from[\s\S]*false/,
  'the SQL helper postflight must account for the NOT DISTINCT FROM null-safe predicate');
assert.match(migration, /is_anonymous[\s\S]*is distinct from[\s\S]*false/,
  'the mutation postflight must account for the DISTINCT FROM rejection predicate');
assert.doesNotMatch(migration, /\b(?:CREATE TABLE|ALTER TABLE|TRUNCATE)\b/i,
  'P9-AUTH-01 must not create tables, change grants, or mutate campaign rows');
assert.doesNotMatch(migration, /\b(?:GRANT|REVOKE)\b/i,
  'CREATE OR REPLACE must preserve the existing function execution ACLs unchanged');

for (const mode of ['MISSING','NULL','TRUE']) {
  assert.ok(integration.includes("'" + mode + "'"), 'integration must cover ' + mode + ' is_anonymous claim');
  for (const operation of ['CREATE','INVITE','RESPOND','STATUS']) {
    assert.ok(integration.includes('P9_AUTH_01_' + operation + '_ACCEPTED_%_AUTH_CLAIM'),
      operation + ' must be denied when is_anonymous is ' + mode.toLowerCase());
  }
}
assert.match(integration, /mnty_can_manage_marketing_business\(v_business\) is distinct from false/);
assert.match(integration, /mnty_can_manage_marketing_business\(v_business\) is distinct from true/);
assert.match(integration, /P9_AUTH_01_REJECTED_CALL_MUTATED_CAMPAIGN_STATE/);
assert.match(integration, /P9_AUTH_01_REJECTED_CREATE_LEFT_CAMPAIGN_ROWS/);
assert.match(integration, /'is_anonymous',false/);
assert.match(integration, /P9-AUTH-01 explicit confirmed-auth campaign boundary: PASS/);

assert.match(original, /coalesce\(\(auth\.jwt\(\) ->> 'is_anonymous'\)::boolean, false\)/,
  'the historical RC453 migration must remain immutable; P9-AUTH-01 is a forward repair');
assert.match(productionAudit, /both tables are absent; all four indexes are absent; all five exact RPC signatures are absent/);
assert.match(productionAudit, /BLOCKED \/ NOT APPLIED/);
assert.match(activityModuleView, /مسودة خطة/);
assert.match(activityModuleView, /غير منشورة — للمراجعة/);
assert.match(activityModuleView, /هذه أداة إعداد وتخطيط داخلية[\s\S]*لا يتم نشر إعلانات أو إرسال رسائل أو صرف ميزانيات/);
assert.doesNotMatch(activityModuleView, /supabase\.(?:from|rpc)\(/,
  'the Activity Module planning preview must not bypass the blocked RC453 backend through browser-side writes');

assert.match(workflow, /p9-marketing-campaign-confirmed-auth-postgres:/);
assert.match(workflow, /20261010220000_rc453_marketing_campaign_backend\.sql/);
assert.match(workflow, /20261204020000_p9_auth_01_marketing_campaign_confirmed_auth\.sql/);
assert.match(workflow, /p9_auth_01_marketing_campaign_confirmed_auth_integration\.sql/);
assert.match(workflow, /node scripts\/validate-p9-marketing-campaign-confirmed-auth\.mjs/);

console.log('P9 P9-AUTH-01 marketing campaign confirmed-auth contract: PASS');
