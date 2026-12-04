import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import { readFileSync } from "node:fs";

const migration=readFileSync("supabase/migrations/20261204030000_rc935_mantigo_confirmed_auth_rpc_guard.sql","utf8");
const fixture=readFileSync("supabase/tests/rc935_confirmed_auth_rpc_fixture.sql","utf8");
const integration=readFileSync("supabase/tests/rc935_confirmed_auth_rpc_integration.sql","utf8");
const mantigoPostMigrationIntegration=readFileSync("supabase/tests/rc935_mantigo_admin_registry_finance_integration.sql","utf8");
const workflow=readFileSync(".github/workflows/module-professionalization.yml","utf8");
const forwardReplayWorkflow=readFileSync(".github/workflows/forward-migration-chain-replay.yml","utf8");

const expectedOriginalFunctionMd5 = {
  "accept_mantigo_bid_backend": "79bb70ff90241755a3c378753b409244",
  "confirm_mantigo_cash_payment_backend": "bc6b9145762ab19c29af0da64408c67d",
  "create_mantigo_bid_backend": "c0ddd541dc8ab5fd06229cf6413ad8da",
  "create_mantigo_ride_backend": "14caf781b28a433401a23ba1b40731ab",
  "create_mantigo_ride_backend_v2": "81c71775dc3f1f458aee3110595b1ba6",
  "list_mantigo_captain_rides_backend": "75e3c896150e7cbfc1e69a884c16347a",
  "list_mantigo_customer_rides_backend": "5fdf22a5b61025ebc98f0297d092019e",
  "list_open_mantigo_rides_backend": "f7e035f268f5c3497c3bdc5390a66187",
  "lock_mantigo_fare_backend": "22b0ab147912da2c65f800f7eb0bb6cd",
  "mantigo_rate_ride": "23b679c2df1d7650c1566c03aa36a240",
  "match_mantigo_ride_backend": "27c5513e8fc30e3b0cf30d4738fe3e64",
  "mnty_business_employee_upsert": "04aec48565016fc4fdcff7fe83e56b8a",
  "mnty_platform_admin_assign_custom_role": "c74133f7b1a46beed662116957806450",
  "review_mantigo_captain_application": "c2d180cf2addc02d96b11542fbb42ee6",
  "set_mantigo_financial_config_backend": "49391d4d3e9dd642498d520db2a4d274",
  "submit_mantigo_captain_application": "6cee000f731229b62463b8fa0b7ea18c",
  "update_mantigo_captain_presence_backend": "257dac36c6b6dd8734fea665ac5d069d",
  "update_mantigo_trip_status_backend": "288bbdd1859939efa91586ca3fd5074d",
  "assert_financial_membership": "5899cecb7b911966fdb0ac0761eb82b2",
  "claim_digital_page_payment_intent_backend": "31cfece185d21e74b934f124b97bc38a",
  "finalize_digital_page_payment_intent_backend": "cebb214a195653ae202801d6f36842a8",
  "release_digital_page_payment_intent_claim_backend": "121ceb9dbf59adb08190f0e3648afebd",
  "submit_job_application_backend": "cbeda4c9474e684d5c2bf6a629f23aa6",
  "upsert_catalog_item_backend": "b6277c4907481520bd19f6915639da65",
  "upsert_catalog_price_backend": "aac3c69050092bc8641b95f5fd6b2e09",
  "mnty_platform_admin_manage_membership": "30934c3a9e84da5bb27bf62648e3c8f2"
};

const mantigoFunctions=[
"accept_mantigo_bid_backend","confirm_mantigo_cash_payment_backend","create_mantigo_bid_backend",
"create_mantigo_ride_backend","create_mantigo_ride_backend_v2","expire_stale_mantigo_rides_backend",
"get_mantigo_admin_dashboard_backend","get_mantigo_admin_financial_report_backend","get_mantigo_captain_earnings_backend",
"list_mantigo_captain_rides_backend","list_mantigo_customer_rides_backend","list_open_mantigo_rides_backend",
"lock_mantigo_fare_backend","mantigo_rate_ride","match_mantigo_ride_backend","review_mantigo_captain_application",
"set_mantigo_financial_config_backend","settle_mantigo_captain_backend","submit_mantigo_captain_application",
"update_mantigo_captain_presence_backend","update_mantigo_trip_status_backend"
];
const confirmedAuthFunctions=[
"assert_financial_membership","claim_digital_page_payment_intent_backend","finalize_digital_page_payment_intent_backend",
"release_digital_page_payment_intent_claim_backend","submit_job_application_backend",
"upsert_catalog_item_backend","upsert_catalog_price_backend"
];
const roleTargetFunctions=["mnty_business_employee_upsert","mnty_platform_admin_assign_custom_role","mnty_platform_admin_manage_membership"];
const pathChangedFunctions=new Set([...mantigoFunctions,"assert_financial_membership","upsert_catalog_item_backend","upsert_catalog_price_backend"]);

const emptyPathFunctions=new Set([
  "get_mantigo_admin_dashboard_backend",
  "get_mantigo_admin_financial_report_backend",
  "expire_stale_mantigo_rides_backend",
  "settle_mantigo_captain_backend",
  "get_mantigo_captain_earnings_backend",
  "review_mantigo_captain_application",
  "set_mantigo_financial_config_backend"
]);


const rc471 = readFileSync("supabase/migrations/20261117190000_rc471_mantigo_platform_admin_forward_hardening.sql","utf8");
const rc476 = readFileSync("supabase/migrations/20261118050000_rc476_mantigo_captain_earnings_live_ledger_columns.sql","utf8");
function functionBody(source,name) {
  const start=source.indexOf("CREATE OR REPLACE FUNCTION public."+name+"(");
  const open=source.indexOf("AS $function$",start);
  const close=source.indexOf("$function$",open+"AS $function$".length);
  assert.ok(start>=0 && open>start && close>open,"missing canonical function source: "+name);
  return source.slice(open+"AS $function$".length,close).trim();
}
function normalizeSql(source) {
  return source.replace(/\s+/g," ").trim().toLowerCase();
}
function stripConfirmedAuth(source) {
  return source.replace(/(\bBEGIN\b)[ \t]*\r?\n[ \t]*PERFORM\s+public\.mnty_require_confirmed_auth\(\);[ \t]*\r?\n([ \t]*)/i,"$1\n$2").trim();
}
const registryAdminFunctions=[
  "get_mantigo_admin_dashboard_backend",
  "get_mantigo_admin_financial_report_backend",
  "expire_stale_mantigo_rides_backend",
  "settle_mantigo_captain_backend"
];

function restoredOriginalMd5(name) {
  const start = migration.indexOf("CREATE OR REPLACE FUNCTION public." + name + "(");
  assert.ok(start >= 0, "missing function definition: " + name);
  const open = migration.indexOf("AS $function$", start);
  const close = migration.indexOf("$function$", open + "AS $function$".length);
  assert.ok(open > start && close > open, "missing function delimiter: " + name);
  let source = migration.slice(start, close + "$function$".length).trim();
  if (name === "mnty_platform_admin_assign_custom_role") {
    source = source.replace("  if not exists (\n    select 1 from auth.users u\n    where u.id=p_user_id and u.is_anonymous is false\n  ) then\n    raise exception 'TARGET_CONFIRMED_AUTH_USER_REQUIRED';\n  end if;\n", "");
  } else if (name === "mnty_platform_admin_manage_membership") {
    source = source.replace("  if not exists (\n    select 1 from auth.users u\n    where u.id=v_membership.user_id and u.is_anonymous is false\n  ) then\n    raise exception 'TARGET_CONFIRMED_AUTH_USER_REQUIRED';\n  end if;\n", "");
  } else if (name === "mnty_business_employee_upsert") {
    source = source.replaceAll("and u.is_anonymous is false and ", "and ");
  } else {
    source = source.replace("  perform public.mnty_require_confirmed_auth();\n", "");
    if (emptyPathFunctions.has(name)) source = source.replace("SET search_path TO ''", "SET search_path TO 'public', 'pg_temp'");
    else if (pathChangedFunctions.has(name)) source = source.replace("SET search_path TO 'public', 'pg_temp'", "SET search_path TO 'public'");
  }
  return createHash("md5").update(source, "utf8").digest("hex");
}

const checks=[

 [ "four global MantiGO RPC bodies retain the RC471 registry-only implementation plus confirmed-auth guard",registryAdminFunctions.every(n=>normalizeSql(stripConfirmedAuth(functionBody(migration,n)))===normalizeSql(functionBody(rc471,n)))],
 [ "captain earnings retains the RC476 canonical-column implementation plus confirmed-auth guard",normalizeSql(stripConfirmedAuth(functionBody(migration,"get_mantigo_captain_earnings_backend")))===normalizeSql(functionBody(rc476,"get_mantigo_captain_earnings_backend"))],
 [ "all four global MantiGO RPCs use registry authorization rather than generic memberships",registryAdminFunctions.every(n=>{const b=functionBody(migration,n);return b.includes("public.mnty_can_platform_admin()")&&!b.includes("public.user_memberships");})],
 [ "admin financial report uses canonical ledger columns only",(()=>{const b=functionBody(migration,"get_mantigo_admin_financial_report_backend");return /l\.gross_amount/.test(b)&&/l\.captain_net_amount/.test(b)&&!/l\.(?:amount|captain_amount)\b/.test(b)&&b.includes("INVALID_FINANCIAL_REPORT_RANGE");})()],
 [ "captain earnings uses canonical ledger columns only",(()=>{const b=functionBody(migration,"get_mantigo_captain_earnings_backend");return /l\.gross_amount/.test(b)&&/l\.captain_net_amount/.test(b)&&!/l\.(?:amount|captain_amount)\b/.test(b);})()],
 [ "post-RC935 MantiGO integration exercises all four registry-only global RPCs and captain earnings", ["get_mantigo_admin_dashboard_backend","get_mantigo_admin_financial_report_backend","expire_stale_mantigo_rides_backend","settle_mantigo_captain_backend","get_mantigo_captain_earnings_backend"].every(n=>mantigoPostMigrationIntegration.includes("public."+n))],
 [ "post-RC935 MantiGO integration verifies unregistered identity denial and registry-admin success",mantigoPostMigrationIntegration.includes("RC935_UNREGISTERED_USER_READ_GLOBAL_DASHBOARD")&&mantigoPostMigrationIntegration.includes("RC935_UNREGISTERED_USER_REACHED_GLOBAL_SETTLEMENT")&&mantigoPostMigrationIntegration.includes("v_platform_admin")],
 [ "post-RC935 MantiGO integration asserts canonical ledger output, invalid date range and empty search_path",mantigoPostMigrationIntegration.includes("RC935_FINANCIAL_REPORT_CANONICAL_RESULT_INVALID")&&mantigoPostMigrationIntegration.includes("RC935_CAPTAIN_EARNINGS_CANONICAL_RESULT_INVALID")&&mantigoPostMigrationIntegration.includes("INVALID_FINANCIAL_REPORT_RANGE")&&mantigoPostMigrationIntegration.includes("RC935_MANTIGO_SECURITY_DEFINER_SEARCH_PATH_NOT_EMPTY")],
 [ "full forward replay runs the MantiGO RC935 integration after the migration chain",forwardReplayWorkflow.includes("RC935_MANTIGO_REGISTRY_AND_CANONICAL_FINANCE_INTEGRATION")&&forwardReplayWorkflow.includes("supabase/tests/rc935_mantigo_admin_registry_finance_integration.sql")],
 ["RC935 is transactional",migration.startsWith("-- RC935") && /BEGIN;[\s\S]*COMMIT;\s*$/.test(migration)],
 ["RC935 requires RC933 and RC934",migration.includes("RC935_REQUIRES_RC933") && migration.includes("RC935_REQUIRES_RC934")],
 ["RC935 defines an invoker helper with empty search_path",/CREATE OR REPLACE FUNCTION public\.mnty_require_confirmed_auth\(\)[\s\S]*SECURITY INVOKER[\s\S]*SET search_path TO ''/.test(migration)],
 ["helper fails closed on null UID, anonymous JWT, or missing false claim",migration.includes("auth.uid() IS NULL") && migration.includes("IS DISTINCT FROM 'false'") && migration.includes("CONFIRMED_AUTH_REQUIRED")],
 ["helper is not executable by anon/service_role and is granted to authenticated",migration.includes("REVOKE ALL ON FUNCTION public.mnty_require_confirmed_auth() FROM PUBLIC,anon,service_role") && migration.includes("GRANT EXECUTE ON FUNCTION public.mnty_require_confirmed_auth() TO authenticated")],
 ["all 21 MantiGO SECURITY DEFINER RPCs call the confirmed-auth helper",mantigoFunctions.every(n=>{const i=migration.indexOf("CREATE OR REPLACE FUNCTION public."+n+"(");if(i<0)return false;const e=migration.indexOf("$function$;",i);return e>i && /perform\s+public\.mnty_require_confirmed_auth\(\);/i.test(migration.slice(i,e));})],
 ["all 28 MantiGO, digital-payment, job, catalog and financial functions call the helper",[...mantigoFunctions,...confirmedAuthFunctions].every(n=>{const i=migration.indexOf("CREATE OR REPLACE FUNCTION public."+n+"(");if(i<0)return false;const e=migration.indexOf("$function$;",i);return e>i && /perform\s+public\.mnty_require_confirmed_auth\(\);/i.test(migration.slice(i,e));})],
 ["all 3 role assignment paths reject anonymous targets",roleTargetFunctions.every(n=>migration.includes("CREATE OR REPLACE FUNCTION public."+n+"(")) && migration.includes("TARGET_CONFIRMED_AUTH_USER_REQUIRED") && (migration.match(/u\.is_anonymous is false/g)||[]).length>=3],
 ["financial membership helper is a preflighted RC934 dependency",migration.includes("RC935_REQUIRES_HARDENED_FINANCIAL_MEMBERSHIP_HELPER")],
 ["MantiGO RPC search_path settings preserve earlier RC471/RC476 hardening while retaining explicit pg_temp for remaining functions",mantigoFunctions.every(n=>{const i=migration.indexOf("CREATE OR REPLACE FUNCTION public."+n+"(");const e=migration.indexOf("$function$;",i);const f=i>=0?migration.slice(i,e):"";return emptyPathFunctions.has(n)?f.includes("SET search_path TO ''"):f.includes("SET search_path TO 'public', 'pg_temp'");})],
 ["all 26 hash-pinned original function bodies are byte-preserved except the explicit guard/path edits",Object.entries(expectedOriginalFunctionMd5).every(([name,md5])=>restoredOriginalMd5(name)===md5)],
 ["platform role assignment rejects anonymous target users",migration.includes("TARGET_CONFIRMED_AUTH_USER_REQUIRED") && migration.includes("u.is_anonymous is false")],
 ["business employee assignment requires a permanent confirmed-email target",((migration.match(/u.is_anonymous is false/g)||[]).length>=2)],
 ["fixture creates permanent and anonymous Auth identities",fixture.includes("is_anonymous boolean NOT NULL") && fixture.includes("30000000-0000-4000-8000-000000000001") && fixture.includes("30000000-0000-4000-8000-000000000002")],
 ["integration tests permanent, anonymous, null UID, and missing claim",integration.includes("RC935_ANONYMOUS_RPC_WAS_NOT_BLOCKED") && integration.includes("RC935_NULL_UID_WAS_NOT_BLOCKED") && integration.includes("RC935_MISSING_ANONYMOUS_CLAIM_WAS_NOT_BLOCKED") && integration.includes("RC935_ANONYMOUS_TARGET_WAS_NOT_BLOCKED")],
 ["always-on PostgreSQL 17 CI runs the RC935 fixture",workflow.includes("rc935-confirmed-auth-rpc-postgres") && workflow.includes("validate-rc935-confirmed-auth-rpc-guard.mjs")],
];
for(const [name,ok] of checks)console.log((ok?"PASS ":"FAIL ")+name);
assert.equal(checks.every(([,ok])=>ok),true,"RC935 confirmed-auth RPC source contract failed");
console.log("\n"+checks.length+"/"+checks.length+" RC935 source checks passed.");
