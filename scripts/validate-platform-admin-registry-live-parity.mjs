import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import { readFileSync } from "node:fs";

const files = [
  ["supabase/migrations/20261203195838_platform_admin_registry_boolean_guard.sql", 1017, "e72342d5286bf9b2ba6c8c57bc5d28c8"],
  ["supabase/migrations/20261203195847_platform_admin_helper_registry_only.sql", 951, "57329443c0983ac1e14ee1f3d2510c8f"],
];
for (const [path, chars, md5] of files) {
  const source = readFileSync(path, "utf8");
  assert.equal(source.length, chars, path + " character count differs from Production ledger");
  assert.equal(createHash("md5").update(source, "utf8").digest("hex"), md5,
    path + " does not match the exact Production migration statement");
}
const fixture = readFileSync("supabase/tests/platform_admin_registry_live_parity_fixture.sql", "utf8");
const integration = readFileSync("supabase/tests/platform_admin_registry_live_parity_integration.sql", "utf8");
const workflow = readFileSync(".github/workflows/module-professionalization.yml", "utf8");
const strictClaimRepair = readFileSync("supabase/migrations/20261204050000_rc945_platform_admin_explicit_confirmed_auth_claim.sql", "utf8");
const wrapperRepair = readFileSync("supabase/migrations/20261204051000_rc946_registry_root_wrapper_strict_auth.sql", "utf8");

for (const token of [
  "ALTER TABLE private.platform_admins FORCE ROW LEVEL SECURITY",
  "GRANT ALL ON TABLE private.platform_admins TO service_role",
  "CREATE ROLE service_role NOLOGIN BYPASSRLS",
]) assert.ok(fixture.includes(token), "fixture missing " + token);

assert.ok(strictClaimRepair.includes("(SELECT auth.uid()) IS NOT NULL"));
assert.ok(strictClaimRepair.includes("(SELECT auth.jwt() ->> 'is_anonymous') = 'false'"));
assert.doesNotMatch(strictClaimRepair, /COALESCE/,
  "RC945 must fail closed when the anonymous claim is missing");
assert.ok(wrapperRepair.includes("CREATE OR REPLACE FUNCTION public.mnty_can_platform_admin()"));
assert.ok(wrapperRepair.includes("SELECT public.mnty_is_registered_platform_admin()"));
assert.ok(wrapperRepair.includes("SET search_path = ''"));

for (const token of [
  "P0_REGISTERED_PLATFORM_ROOT_DENIED",
  "P0_TENANT_ADMIN_GRANTED_PLATFORM_ROOT",
  "P0_TENANT_SUPER_ADMIN_GRANTED_PLATFORM_ROOT",
  "P0_ANONYMOUS_AUTH_USER_GRANTED_PLATFORM_ROOT",
  "P0_MISSING_ANONYMOUS_CLAIM_GRANTED_PLATFORM_ROOT",
  "P0_CONFIRMED_PLATFORM_ROOT_DENIED_AFTER_STRICT_CLAIM_REPAIR",
  "P0_COMPAT_HELPER_MUST_DELEGATE_TO_STRICT_REGISTRY_HELPER",
  "P0_NULL_AUTH_UID_GRANTED_PLATFORM_ROOT",
  "P0_CLIENT_ROLE_HAS_DIRECT_REGISTRY_ACCESS",
  "P0_ANON_CAN_EXECUTE_PLATFORM_ADMIN_HELPER",
]) assert.ok(integration.includes(token), "integration test missing " + token);

assert.ok(workflow.includes("platform-admin-registry-live-parity-postgres"));
assert.ok(workflow.includes("node scripts/validate-platform-admin-registry-live-parity.mjs"));
const parityJob = workflow.slice(workflow.indexOf("platform-admin-registry-live-parity-postgres:"));
assert.ok(parityJob.indexOf("-f /tmp/fixture.sql") < parityJob.indexOf("-f /tmp/registry.sql"));
assert.ok(parityJob.indexOf("-f /tmp/registry.sql") < parityJob.indexOf("-f /tmp/compatibility.sql"));
assert.ok(parityJob.includes("20261204050000_rc945_platform_admin_explicit_confirmed_auth_claim.sql"));
assert.ok(parityJob.includes("20261204051000_rc946_registry_root_wrapper_strict_auth.sql"));
assert.ok(parityJob.indexOf("-f /tmp/compatibility.sql") < parityJob.indexOf("-f /tmp/strict-claim.sql"));
assert.ok(parityJob.indexOf("-f /tmp/strict-claim.sql") < parityJob.indexOf("-f /tmp/strict-wrapper.sql"));
assert.ok(parityJob.indexOf("-f /tmp/strict-wrapper.sql") < parityJob.indexOf("-f /tmp/integration.sql"));

console.log("PASS: exact Production migration parity (2/2)");
console.log("PASS: registry-only and fail-closed identity assertions");
console.log("PASS: PostgreSQL 17 disposable integration workflow ordering");
