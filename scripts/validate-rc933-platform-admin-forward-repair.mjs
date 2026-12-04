import assert from "node:assert/strict";
import { readFileSync } from "node:fs";

const migration = readFileSync("supabase/migrations/20261204010000_rc933_platform_admin_registry_root_forward_repair.sql", "utf8");
const fixture = readFileSync("supabase/tests/rc933_platform_admin_fixture.sql", "utf8");
const integration = readFileSync("supabase/tests/rc484_platform_admin_integration.sql", "utf8");
const anonymousTest = readFileSync("supabase/tests/rc933_anonymous_auth_platform_admin_integration.sql", "utf8");
const workflow = readFileSync(".github/workflows/rc933-platform-admin-forward-repair.yml", "utf8");

const checks = [
  ["forward-only transactional migration", migration.startsWith("-- RC933") && /BEGIN;[\s\S]*COMMIT;\s*$/.test(migration)],
  ["registry preflight and 57-policy/24-table blast-radius guard", migration.includes("RC933_PLATFORM_ADMIN_REGISTRY_RLS_REQUIRED") && /v_policy_count<57 OR v_policy_table_count<24/.test(migration)],
  ["helper owner matches registry owner and bypasses RLS", migration.includes("v_helper_owner IS DISTINCT FROM v_registry_owner") && migration.includes("rolbypassrls")],
  ["FORCE RLS is applied to the protected registry", migration.includes("ALTER TABLE private.platform_admins FORCE ROW LEVEL SECURITY")],
  ["helper is SECURITY DEFINER with empty search_path", /SECURITY DEFINER[\s\S]*SET search_path TO ''/.test(migration)],
  ["global authority is registry-only and requires explicit confirmed Auth identity", migration.includes("(SELECT auth.uid()) IS NOT NULL") && migration.includes("(SELECT auth.jwt() ->> 'is_anonymous') = 'false'") && migration.includes("FROM private.platform_admins") && !migration.includes("COALESCE((auth.jwt() ->> 'is_anonymous')")],
  ["legacy tenant membership cannot grant platform root", !migration.includes("FROM public.user_memberships")],
  ["function ACL denies PUBLIC, anon and service_role, grants authenticated", migration.includes("REVOKE ALL ON FUNCTION public.is_platform_admin() FROM PUBLIC,anon,service_role") && migration.includes("GRANT EXECUTE ON FUNCTION public.is_platform_admin() TO authenticated")],
  ["fixture models current registry state before FORCE RLS", fixture.includes("ALTER TABLE private.platform_admins ENABLE ROW LEVEL SECURITY") && !fixture.includes("ALTER TABLE private.platform_admins FORCE ROW LEVEL SECURITY")],
  ["fixture preserves trusted service-role BYPASSRLS and table grant", fixture.includes("CREATE ROLE service_role NOLOGIN BYPASSRLS") && fixture.includes("GRANT ALL ON TABLE private.platform_admins TO service_role")],
  ["fixture supplies auth.uid and auth.jwt", fixture.includes("FUNCTION auth.uid()") && fixture.includes("FUNCTION auth.jwt()")],
  ["existing RC484 tenant and platform-root matrix remains included", integration.includes("RC484_TENANT_ADMIN_CROSSTENANT_SELECT_BYPASS") && integration.includes("RC484_TENANT_SUPER_ADMIN_CROSSTENANT_INSERT_BYPASS") && integration.includes("RC484_REGISTRY_ONLY_PLATFORM_ADMIN_MUST_PASS")],
  ["Anonymous Auth, missing claim, and null UID in registry are denied", anonymousTest.includes("RC933_ANONYMOUS_AUTH_PLATFORM_ROOT_BYPASS") && anonymousTest.includes("RC933_MISSING_ANONYMOUS_CLAIM_PLATFORM_ROOT_BYPASS") && anonymousTest.includes("RC933_CONFIRMED_REGISTERED_PLATFORM_ROOT_DENIED") && anonymousTest.includes("RC933_NULL_AUTH_UID_PLATFORM_ROOT_BYPASS")],
  ["workflow runs fixture, migration, original RLS matrix, then anonymous regression", workflow.indexOf("-f /tmp/fixture.sql") < workflow.indexOf("-f /tmp/rc933.sql") && workflow.indexOf("-f /tmp/rc933.sql") < workflow.indexOf("-f /tmp/rc484-integration.sql") && workflow.indexOf("-f /tmp/rc484-integration.sql") < workflow.indexOf("-f /tmp/rc933-anonymous.sql")],
];
for (const [name, ok] of checks) console.log((ok ? "PASS " : "FAIL ") + name);
assert.equal(checks.every(([, ok]) => ok), true, "RC933 forward-repair source contract failed");
console.log("\n" + checks.length + "/" + checks.length + " RC933 source checks passed.");
