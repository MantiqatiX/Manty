import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import { readFileSync } from "node:fs";

const registry = readFileSync("supabase/migrations/20261203195838_platform_admin_registry_boolean_guard.sql", "utf8");
const compatibility = readFileSync("supabase/migrations/20261203195847_platform_admin_helper_registry_only.sql", "utf8");
const fixture = readFileSync("supabase/tests/platform_admin_registry_live_parity_fixture.sql", "utf8");
const integration = readFileSync("supabase/tests/platform_admin_registry_live_parity_integration.sql", "utf8");
const workflow = readFileSync(".github/workflows/platform-admin-registry-live-parity.yml", "utf8");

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
assert.ok(workflow.indexOf("platform_admin_registry_live_parity_fixture.sql") < workflow.indexOf("20261203195838_platform_admin_registry_boolean_guard.sql"));
assert.ok(workflow.indexOf("20261203195838_platform_admin_registry_boolean_guard.sql") < workflow.indexOf("20261203195847_platform_admin_helper_registry_only.sql"));
assert.ok(workflow.indexOf("20261203195847_platform_admin_helper_registry_only.sql") < workflow.indexOf("platform_admin_registry_live_parity_integration.sql"));

console.log("PASS: exact live migration source parity (2/2)");
console.log("PASS: registry-only authorization and execution ACL source contracts");
console.log("PASS: disposable PostgreSQL 17 behavioral coverage wired in dependency order");
