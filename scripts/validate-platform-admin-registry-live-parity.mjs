import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import { readFileSync } from "node:fs";

const registry = readFileSync("supabase/migrations/20261203195838_platform_admin_registry_boolean_guard.sql", "utf8");
const compatibility = readFileSync("supabase/migrations/20261203195847_platform_admin_helper_registry_only.sql", "utf8");
const strictClaimRepair = readFileSync("supabase/migrations/20261204050000_rc945_platform_admin_explicit_confirmed_auth_claim.sql", "utf8");
const wrapperRepair = readFileSync("supabase/migrations/20261204051000_rc946_registry_root_wrapper_strict_auth.sql", "utf8");
const fixture = readFileSync("supabase/tests/platform_admin_registry_live_parity_fixture.sql", "utf8");
const integration = readFileSync("supabase/tests/platform_admin_registry_live_parity_integration.sql", "utf8");
const workflow = readFileSync(".github/workflows/platform-admin-rls-helper.yml", "utf8");

const expected = [
  [registry, 1017, "e72342d5286bf9b2ba6c8c57bc5d28c8", "20261203195838"],
  [compatibility, 951, "57329443c0983ac1e14ee1f3d2510c8f", "20261203195847"],
];
for (const [source, chars, md5, version] of expected) {
  assert.equal(source.length, chars, version + " source character count differs from live migration ledger");
  assert.equal(createHash("md5").update(source, "utf8").digest("hex"), md5,
    version + " source is not byte-for-byte equivalent to the live migration statement");
}
assert.match(registry, /FROM private\.platform_admins AS platform_admin/);
assert.match(registry, /auth\.uid\(\) IS NOT NULL/);
assert.match(registry, /auth\.jwt\(\) ->> 'is_anonymous'/);
assert.match(registry, /SET search_path = ''/);
assert.match(registry, /REVOKE ALL ON FUNCTION public\.mnty_is_registered_platform_admin\(\) FROM anon/);
assert.match(registry, /GRANT EXECUTE ON FUNCTION public\.mnty_is_registered_platform_admin\(\) TO authenticated/);

assert.match(compatibility, /SELECT public\.mnty_is_registered_platform_admin\(\)/);
assert.match(compatibility, /SET search_path = ''/);
assert.match(compatibility, /REVOKE ALL ON FUNCTION public\.mnty_can_platform_admin\(\) FROM anon/);
assert.match(compatibility, /GRANT EXECUTE ON FUNCTION public\.mnty_can_platform_admin\(\) TO authenticated/);

assert.ok(strictClaimRepair.includes("CREATE OR REPLACE FUNCTION public.mnty_is_registered_platform_admin()"));
assert.ok(strictClaimRepair.includes("(SELECT auth.uid()) IS NOT NULL"));
assert.ok(strictClaimRepair.includes("(SELECT auth.jwt() ->> 'is_anonymous') = 'false'"),
  "RC945 must require the explicit confirmed-auth JWT claim");
assert.ok(wrapperRepair.includes("CREATE OR REPLACE FUNCTION public.mnty_can_platform_admin()"));
assert.ok(wrapperRepair.includes("SELECT public.mnty_is_registered_platform_admin()"));
assert.ok(wrapperRepair.includes("SET search_path = ''"));
assert.ok(wrapperRepair.includes("RC946_PLATFORM_ADMIN_REGISTRY_FORCE_RLS_REQUIRED"));
assert.ok(integration.includes("P0_COMPAT_HELPER_MUST_DELEGATE_TO_STRICT_REGISTRY_HELPER"),
  "integration must ensure the compatibility wrapper delegates to the strict registry helper");

assert.doesNotMatch(strictClaimRepair, /COALESCE/,
  "RC945 must not treat a missing anonymous claim as confirmed");
assert.ok(integration.includes("P0_MISSING_ANONYMOUS_CLAIM_GRANTED_PLATFORM_ROOT"),
  "integration must reject a registry-listed identity with a missing anonymous claim");
assert.ok(integration.includes("P0_CONFIRMED_PLATFORM_ROOT_DENIED_AFTER_STRICT_CLAIM_REPAIR"),
  "integration must preserve confirmed registered platform-root access");

for (const token of [
  "P0_REGISTERED_PLATFORM_ROOT_DENIED",
  "P0_TENANT_ADMIN_GRANTED_PLATFORM_ROOT",
  "P0_TENANT_SUPER_ADMIN_GRANTED_PLATFORM_ROOT",
  "P0_ANONYMOUS_AUTH_USER_GRANTED_PLATFORM_ROOT",
  "P0_NULL_AUTH_UID_GRANTED_PLATFORM_ROOT",
  "P0_CLIENT_ROLE_HAS_DIRECT_REGISTRY_ACCESS",
  "P0_ANON_CAN_EXECUTE_PLATFORM_ADMIN_HELPER",
]) assert.ok(integration.includes(token), "missing behavioral assertion: " + token);

assert.ok(fixture.includes("ALTER TABLE private.platform_admins FORCE ROW LEVEL SECURITY"));
assert.ok(fixture.includes("GRANT ALL ON TABLE private.platform_admins TO service_role"));
const jobStart = workflow.indexOf("  registry-helper-live-parity:");
assert.notEqual(jobStart, -1, "existing Platform Admin workflow must contain the registry-helper-live-parity job");
const parityJob = workflow.slice(jobStart);
assert.match(workflow, /image: postgres:17/, "registry parity must use disposable PostgreSQL 17");
assert.ok(workflow.includes("supabase/migrations/20261203195838_platform_admin_registry_boolean_guard.sql"));
assert.ok(workflow.includes("supabase/migrations/20261203195847_platform_admin_helper_registry_only.sql"));
assert.ok(workflow.includes("supabase/migrations/20261204050000_rc945_platform_admin_explicit_confirmed_auth_claim.sql"));
assert.ok(workflow.includes("supabase/migrations/20261204051000_rc946_registry_root_wrapper_strict_auth.sql"));
assert.ok(workflow.includes("supabase/tests/platform_admin_registry_live_parity_fixture.sql"));
assert.ok(workflow.includes("supabase/tests/platform_admin_registry_live_parity_integration.sql"));
assert.ok(parityJob.includes("node scripts/validate-platform-admin-registry-live-parity.mjs"));
const fixtureCopy = parityJob.indexOf("docker cp supabase/tests/platform_admin_registry_live_parity_fixture.sql");
const registryCopy = parityJob.indexOf("docker cp supabase/migrations/20261203195838_platform_admin_registry_boolean_guard.sql");
const compatibilityCopy = parityJob.indexOf("docker cp supabase/migrations/20261203195847_platform_admin_helper_registry_only.sql");
const strictClaimCopy = parityJob.indexOf("docker cp supabase/migrations/20261204050000_rc945_platform_admin_explicit_confirmed_auth_claim.sql");
const strictWrapperCopy = parityJob.indexOf("docker cp supabase/migrations/20261204051000_rc946_registry_root_wrapper_strict_auth.sql");
const integrationCopy = parityJob.indexOf("docker cp supabase/tests/platform_admin_registry_live_parity_integration.sql");
assert.ok(fixtureCopy >= 0 && fixtureCopy < registryCopy && registryCopy < compatibilityCopy && compatibilityCopy < strictClaimCopy && strictClaimCopy < strictWrapperCopy && strictWrapperCopy < integrationCopy,
  "fixture and migrations must be copied in dependency order before integration");
const fixtureApply = parityJob.indexOf("-f /tmp/fixture.sql");
const registryApply = parityJob.indexOf("-f /tmp/registry.sql");
const compatibilityApply = parityJob.indexOf("-f /tmp/compatibility.sql");
const strictClaimApply = parityJob.indexOf("-f /tmp/strict-claim.sql");
const strictWrapperApply = parityJob.indexOf("-f /tmp/strict-wrapper.sql");
const integrationApply = parityJob.indexOf("-f /tmp/integration.sql");
assert.ok(fixtureApply >= 0 && fixtureApply < registryApply && registryApply < compatibilityApply && compatibilityApply < strictClaimApply && strictClaimApply < strictWrapperApply && strictWrapperApply < integrationApply,
  "PostgreSQL execution must apply fixture, registry helper, compatibility helper, then integration");

console.log("PASS: exact live migration source parity (2/2)");
console.log("PASS: RC945 explicit confirmed-auth claim guard and missing-claim denial");
console.log("PASS: registry-only authorization and execution ACL source contracts");
console.log("PASS: disposable PostgreSQL 17 behavioral coverage wired in dependency order");
