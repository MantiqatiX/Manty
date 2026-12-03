import assert from "node:assert/strict";
import { readFileSync } from "node:fs";

const migration=readFileSync("supabase/migrations/20261204030000_rc935_mantigo_confirmed_auth_rpc_guard.sql","utf8");
const fixture=readFileSync("supabase/tests/rc935_confirmed_auth_rpc_fixture.sql","utf8");
const integration=readFileSync("supabase/tests/rc935_confirmed_auth_rpc_integration.sql","utf8");
const workflow=readFileSync(".github/workflows/module-professionalization.yml","utf8");

const mantigoFunctions=[
"accept_mantigo_bid_backend","confirm_mantigo_cash_payment_backend","create_mantigo_bid_backend",
"create_mantigo_ride_backend","create_mantigo_ride_backend_v2","expire_stale_mantigo_rides_backend",
"get_mantigo_admin_dashboard_backend","get_mantigo_admin_financial_report_backend","get_mantigo_captain_earnings_backend",
"list_mantigo_captain_rides_backend","list_mantigo_customer_rides_backend","list_open_mantigo_rides_backend",
"lock_mantigo_fare_backend","mantigo_rate_ride","match_mantigo_ride_backend","review_mantigo_captain_application",
"set_mantigo_financial_config_backend","settle_mantigo_captain_backend","submit_mantigo_captain_application",
"update_mantigo_captain_presence_backend","update_mantigo_trip_status_backend"
];
const checks=[
 ["RC935 is transactional",migration.startsWith("-- RC935") && /BEGIN;[\s\S]*COMMIT;\s*$/.test(migration)],
 ["RC935 requires RC933 and RC934",migration.includes("RC935_REQUIRES_RC933") && migration.includes("RC935_REQUIRES_RC934")],
 ["RC935 defines an invoker helper with empty search_path",/CREATE OR REPLACE FUNCTION public\.mnty_require_confirmed_auth\(\)[\s\S]*SECURITY INVOKER[\s\S]*SET search_path TO ''/.test(migration)],
 ["helper fails closed on null UID, anonymous JWT, or missing false claim",migration.includes("auth.uid() IS NULL") && migration.includes("IS DISTINCT FROM 'false'") && migration.includes("CONFIRMED_AUTH_REQUIRED")],
 ["helper is not executable by anon/service_role and is granted to authenticated",migration.includes("REVOKE ALL ON FUNCTION public.mnty_require_confirmed_auth() FROM PUBLIC,anon,service_role") && migration.includes("GRANT EXECUTE ON FUNCTION public.mnty_require_confirmed_auth() TO authenticated")],
 ["all 21 MantiGO SECURITY DEFINER RPCs call the confirmed-auth helper",mantigoFunctions.every(n=>{const i=migration.indexOf("CREATE OR REPLACE FUNCTION public."+n+"(");if(i<0)return false;const e=migration.indexOf("$function$;",i);return e>i && migration.slice(i,e).includes("PERFORM public.mnty_require_confirmed_auth();");})],
 ["all 21 MantiGO RPCs preserve RC934 public,pg_temp search_path",mantigoFunctions.every(n=>{const i=migration.indexOf("CREATE OR REPLACE FUNCTION public."+n+"(");const e=migration.indexOf("$function$;",i);return i>=0 && migration.slice(i,e).includes("SET search_path TO 'public', 'pg_temp'");})],
 ["platform role assignment rejects anonymous target users",migration.includes("TARGET_CONFIRMED_AUTH_USER_REQUIRED") && migration.includes("u.is_anonymous is false")],
 ["business employee assignment requires a permanent confirmed-email target",((migration.match(/u.is_anonymous is false/g)||[]).length>=2)],
 ["fixture creates permanent and anonymous Auth identities",fixture.includes("is_anonymous boolean NOT NULL") && fixture.includes("30000000-0000-4000-8000-000000000001") && fixture.includes("30000000-0000-4000-8000-000000000002")],
 ["integration tests permanent, anonymous, null UID, and missing claim",integration.includes("RC935_ANONYMOUS_RPC_WAS_NOT_BLOCKED") && integration.includes("RC935_NULL_UID_WAS_NOT_BLOCKED") && integration.includes("RC935_MISSING_ANONYMOUS_CLAIM_WAS_NOT_BLOCKED") && integration.includes("RC935_ANONYMOUS_TARGET_WAS_NOT_BLOCKED")],
 ["always-on PostgreSQL 17 CI runs the RC935 fixture",workflow.includes("rc935-confirmed-auth-rpc-postgres") && workflow.includes("validate-rc935-confirmed-auth-rpc-guard.mjs")],
];
for(const [name,ok] of checks)console.log((ok?"PASS ":"FAIL ")+name);
assert.equal(checks.every(([,ok])=>ok),true,"RC935 confirmed-auth RPC source contract failed");
console.log("\n"+checks.length+"/"+checks.length+" RC935 source checks passed.");
