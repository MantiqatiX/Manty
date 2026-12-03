import assert from "node:assert/strict";
import { readFileSync } from "node:fs";

const migration=readFileSync("supabase/migrations/20261204020000_rc934_security_definer_search_path_pg_temp.sql","utf8");
const fixture=readFileSync("supabase/tests/rc934_security_definer_search_path_fixture.sql","utf8");
const integration=readFileSync("supabase/tests/rc934_security_definer_search_path_integration.sql","utf8");
const workflow=readFileSync(".github/workflows/module-professionalization.yml","utf8");

const checks=[
 ["RC934 is transactional and forward-only",migration.startsWith("-- RC934") && /BEGIN;[\s\S]*COMMIT;\s*$/.test(migration)],
 ["RC934 requires RC933 empty-path platform helper",migration.includes("RC934_REQUIRES_RC933_PLATFORM_ADMIN_EMPTY_SEARCH_PATH") && migration.includes("search_path=\"\"")],
 ["RC934 refuses client-writable public schema",migration.includes("RC934_PUBLIC_SCHEMA_MUST_NOT_BE_CLIENT_WRITABLE")],
 ["RC934 preflights all 90 remaining public-schema SECURITY DEFINER functions",migration.includes("v_count<>90") && migration.includes("search_path=public")],
  ["RC934 requires a consistent owner across all affected SECURITY DEFINER functions",migration.includes("RC934_SECURITY_DEFINER_OWNER_DRIFT")],
 ["RC934 explicitly appends pg_temp after public",migration.includes("ALTER FUNCTION %s SET search_path = public, pg_temp")],
 ["RC934 verifies no unsafe exposed public-only search_path remains",migration.includes("RC934_UNSAFE_EXPOSED_SEARCH_PATH_REMAINS")],
 ["fixture reproduces RC933 empty-path prerequisite",fixture.includes("public.is_platform_admin()") && fixture.includes("SET search_path TO ''")],
 ["fixture contains 90 exposed SECURITY DEFINER functions",fixture.includes("rc934_read_secret") && fixture.includes("FOR i IN 1..89 LOOP")],
 ["integration verifies all 90 functions hardened",integration.includes("RC934_HARDENED_FUNCTION_COUNT_MISMATCH")],
 ["integration attempts temporary table shadowing",integration.includes("ATTACKER_TEMP_SECRET") && integration.includes("RC934_TEMP_SCHEMA_SHADOWING_SUCCEEDED")],
 ["existing always-on CI runs static and PostgreSQL 17 checks",workflow.includes("validate-rc934-security-definer-search-path.mjs") && workflow.includes("rc934-security-definer-search-path-postgres")],
];
for(const [name,ok] of checks) console.log((ok?"PASS ":"FAIL ")+name);
assert.equal(checks.every(([,ok])=>ok),true,"RC934 source contract failed");
console.log("\n"+checks.length+"/"+checks.length+" RC934 source checks passed.");
