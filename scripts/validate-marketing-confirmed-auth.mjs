import fs from "node:fs";
import assert from "node:assert/strict";

const mode = process.argv[2];

if (mode === "campaign") {
  const migration = fs.readFileSync("supabase/migrations/20261204020000_rc936_marketing_campaign_confirmed_auth_guard.sql", "utf8");
  const test = fs.readFileSync("supabase/tests/rc936_marketing_campaign_confirmed_auth.sql", "utf8");
  const names = [
    "mnty_can_manage_marketing_business",
    "create_marketing_campaign_backend",
    "invite_marketing_campaign_partner_backend",
    "respond_marketing_campaign_invitation_backend",
    "update_marketing_campaign_status_backend",
  ];
  for (const name of names) {
    assert.match(migration, new RegExp("create or replace function public\\."+name+"\\("), name+" must be replaced");
  }
  assert.equal(migration.split("(select (auth.jwt() ->> 'is_anonymous')::boolean) is ").length - 1, 5,
    "all five campaign authorization checks must require an explicit false claim");
  assert.ok(!migration.includes("coalesce((auth.jwt() ->> 'is_anonymous')::boolean, false)"));
  const schema = fs.readFileSync("supabase/migrations/20261204019000_rc935_marketing_campaign_workspace_forward.sql", "utf8");
  const registry = fs.readFileSync("supabase/migrations/20261204019500_rc942_marketing_registry_admin_helper.sql", "utf8");
  const registryTest = fs.readFileSync("supabase/tests/rc942_marketing_registry_admin_helper.sql", "utf8");
  const readPolicy = fs.readFileSync("supabase/migrations/20261204025000_rc941_marketing_campaign_scoped_reads.sql", "utf8");
  const readTest = fs.readFileSync("supabase/tests/rc941_marketing_campaign_scoped_reads.sql", "utf8");
  assert.ok(schema.includes("create table public.marketing_campaigns"));
  assert.ok(schema.includes("create table public.marketing_campaign_participants"));
  assert.ok(schema.includes("enable row level security"));
  assert.ok(schema.includes("revoke all privileges"));
  assert.ok(registry.includes("private.mnty_marketing_is_platform_admin()"));
  assert.ok(registry.includes("FROM private.platform_admins"));
  assert.ok(registry.includes("SECURITY DEFINER"));
  assert.ok(registry.includes("set search_path = ''"));
  assert.ok(registry.includes("is not distinct from 'false'"));
  assert.ok(registryTest.includes("MNTY-PLATFORM membership metadata granted registry-root authority"));
  assert.ok(registryTest.includes("NULL is_anonymous claim granted platform authority"));
  assert.ok(migration.includes("MARKETING_PARTNER_COMMITMENT_OVER_BUDGET"));
  assert.ok(fs.readFileSync("supabase/tests/rc453_marketing_campaign_integration.sql","utf8").includes("partner commitments exceeded campaign budget"));
  assert.ok(migration.includes("private.mnty_marketing_is_platform_admin()"));
  assert.ok(!migration.includes("from public.user_memberships platform_admin"));
  assert.ok(readPolicy.includes("marketing_campaigns_confirmed_auth_guard"));
  assert.ok(readPolicy.includes("marketing_campaign_participants_confirmed_auth_guard"));
  assert.ok(readPolicy.includes("marketing_campaigns_scoped_read"));
  assert.ok(readPolicy.includes("marketing_campaign_participants_scoped_read"));
  assert.ok(readTest.includes("campaign visible without explicit confirmed Auth claim"));
  assert.ok(readTest.includes("confirmed manager crossed campaign business boundary"));
  const providerPicker = fs.readFileSync("supabase/migrations/20261204025500_rc944_marketing_invitable_provider_picker.sql", "utf8");
  const providerPickerTest = fs.readFileSync("supabase/tests/rc944_marketing_invitable_provider_picker.sql", "utf8");
  assert.ok(providerPicker.includes("list_marketing_invitable_providers_backend"));
  assert.ok(providerPicker.includes("public.mnty_can_manage_marketing_business(p_business_id)"));
  assert.ok(providerPicker.includes("p.business_id is distinct from p_business_id"));
  assert.ok(providerPicker.includes("p.is_verified is true"));
  assert.ok(providerPicker.includes("p.owner_user_id is not null"));
  assert.ok(providerPicker.includes("grant execute on function public.list_marketing_invitable_providers_backend(uuid,integer)"));
  assert.ok(!providerPicker.includes("returns table(owner_user_id"));
  for (const phrase of [
    "RC944_PROVIDER_PICKER_RETURNED_INELIGIBLE_PROVIDER",
    "RC944_MANAGER_READ_ANOTHER_BUSINESS_PROVIDER_PICKER",
    "RC944_PROVIDER_PICKER_ACCEPTED_MISSING_CONFIRMATION_CLAIM",
    "RC944_PROVIDER_PICKER_ACCEPTED_ANONYMOUS_AUTH",
  ]) assert.ok(providerPickerTest.includes(phrase), "missing provider picker assertion: "+phrase);

  assert.ok(test.includes("campaign creation accepted NULL is_anonymous claim"),
    "explicit NULL claim regression must remain present");
  for (const phrase of [
    "missing is_anonymous claim was accepted by marketing business helper",
    "campaign creation accepted missing is_anonymous claim",
    "campaign invitation accepted missing is_anonymous claim",
    "campaign response accepted missing is_anonymous claim",
    "campaign status update accepted missing is_anonymous claim",
  ]) assert.ok(test.includes(phrase), "missing regression assertion: "+phrase);
  console.log("RC936 marketing campaign confirmed-auth contract: PASS");

} else if (mode === "crm-read") {
  const guard = fs.readFileSync("supabase/migrations/20261204021000_rc937_marketing_crm_confirmed_auth_guard.sql", "utf8");
  const scope = fs.readFileSync("supabase/migrations/20261204022000_rc938_crm_business_scoped_reads_forward.sql", "utf8");
  const test = fs.readFileSync("supabase/tests/rc937_marketing_crm_confirmed_auth.sql", "utf8");
  for (const table of ["marketing_leads","marketing_provider_profiles"]) {
    assert.match(guard, new RegExp("alter table public\\."+table+" enable row level security"));
    assert.match(guard, new RegExp("on public\\."+table));
  }
  assert.equal(guard.split("((select (auth.jwt() ->> 'is_anonymous')::boolean) is false)").length - 1, 4,
    "both CRM tables must fail closed for missing/anonymous claims on reads and writes");
  assert.equal((guard.match(/as restrictive/g)||[]).length, 2, "both CRM guards must be restrictive");
  assert.ok(scope.includes("um.business_id = b.id"));
  assert.ok(scope.includes("um.tenant_id = b.tenant_id"));
  assert.equal(scope.split("private.mnty_marketing_is_platform_admin()").length - 1, 2,
    "both CRM read policies must use the protected platform-admin registry helper");
  assert.equal(scope.split("b.tenant_id <> 'MNTY-PLATFORM'").length - 1, 2,
    "tenant membership must never grant platform-tenant scope");
  assert.ok(!scope.includes("um.permissions->>'full_control'"),
    "untrusted membership metadata must not grant platform-wide CRM reads");
  for (const phrase of [
    "CRM lead visible without explicit confirmed Auth claim",
    "provider profile visible without explicit confirmed Auth claim",
    "CRM rows visible to Anonymous Auth session",
    "confirmed business manager lost own-business CRM lead access",
    "confirmed business manager lost own-business provider profile access",
  ]) assert.ok(test.includes(phrase), "missing regression assertion: "+phrase);
  console.log("RC937/RC938 CRM read-scope contract: PASS");

} else if (mode === "crm-write") {
  const scope = fs.readFileSync("supabase/migrations/20261204023000_rc939_crm_business_scoped_writes_forward.sql", "utf8");
  const test = fs.readFileSync("supabase/tests/rc939_marketing_crm_confirmed_auth_writes.sql", "utf8");
  assert.ok(scope.includes("requester_user_id = auth.uid()"));
  assert.ok(scope.includes("requester_business_id is null"));
  assert.ok(scope.includes("revoke all privileges"));
  assert.ok(scope.includes("grant select"));
  assert.ok(test.includes("RC939_AUTHENTICATED_UNNECESSARY_TABLE_PRIVILEGE_REMAINS"));
  assert.ok(test.includes("RC939_AUTHENTICATED_PROFILE_SELECT_WAS_REMOVED"));
  assert.ok(scope.includes("grant update (profile_image_path, settings, updated_at)"));
  assert.ok(scope.includes("revoke all privileges (%I) on table public.marketing_provider_profiles from authenticated"));
  assert.ok(test.includes("RC939_UNEXPECTED_AUTHENTICATED_COLUMN_UPDATE"));
  assert.ok(test.includes("RC939_EXPECTED_OWNER_BRANDING_UPDATE_COLUMNS_MISSING"));
  assert.ok(scope.includes('drop policy if exists "Owners view own marketing provider profile"'));
  assert.ok(scope.includes('drop policy if exists "Owners update own provider profile branding"'),
    "forward migration must be idempotent after RC116 has already run");
  for (const phrase of [
    "missing is_anonymous claim created a CRM lead",
    "missing is_anonymous claim updated a provider profile",
    "anonymous Auth session created a CRM lead",
    "anonymous Auth session updated a provider profile",
    "confirmed owner lost own-business CRM branding update",
  ]) assert.ok(test.includes(phrase), "missing regression assertion: "+phrase);
  console.log("RC939 CRM write-scope contract: PASS");


} else if (mode === "edge-cors") {
  const edge = fs.readFileSync("supabase/functions/marketing-lead-create/index.ts", "utf8");
  assert.ok(edge.includes('const canonicalPublicOrigin = "https://mantiqatix.github.io"'),
    "marketing lead Edge Function must use the canonical Pages origin");
  assert.ok(edge.includes('"https://islamnagy2022-eng.github.io"'),
    "legacy Pages origin must remain available for compatibility");
  assert.ok(edge.includes('if (origin && !allowedOrigins.has(origin))'),
    "untrusted browser origins must be rejected");
  assert.ok(edge.includes('req.method === "OPTIONS"') && edge.includes("corsHeadersFor(origin)"),
    "preflight must return origin-aware CORS headers");
  assert.ok(edge.includes("admin.auth.getUser(token)") && edge.includes("actor.is_anonymous"),
    "lead creation must verify a confirmed Auth identity");
  assert.ok(edge.includes("SUPABASE_SERVICE_ROLE_KEY"),
    "service role must remain server-side");
  assert.ok(edge.includes("readLimitedText(req, maxBodyBytes)"),
    "request body must be streamed through a bounded reader");
  assert.ok(edge.includes("req.body.getReader()") && edge.includes("reader.cancel()"),
    "oversized bodies must be stopped while streaming, not buffered in full");
  assert.ok(edge.includes("business_not_active"),
    "lead creation must reject inactive business memberships");
  assert.ok(edge.includes("[...new Set("),
    "duplicate active memberships must not force unnecessary business selection");
  assert.ok(edge.includes("budgetMax > 1000000000"),
    "lead budget inputs must stay within the supported ceiling");
  assert.ok(!edge.includes("const allowedOrigin = "),
    "single legacy-only CORS origin must not regress");
  console.log("Marketing lead Edge CORS and confirmed-Auth contract: PASS");

} else if (mode === "provider-anon") {
  const migration = fs.readFileSync("supabase/migrations/20261204020500_rc940_revoke_live_anon_provider_profile_select.sql", "utf8");
  const test = fs.readFileSync("supabase/tests/rc940_revoke_live_anon_provider_profile_select.sql", "utf8");
  const retirement = fs.readFileSync("supabase/migrations/20261204024500_rc943_marketing_provider_public_read_retirement.sql", "utf8");
  const retirementTest = fs.readFileSync("supabase/tests/rc943_marketing_provider_public_read_retirement.sql", "utf8");
  assert.ok(migration.includes("REVOKE ALL PRIVILEGES ON TABLE public.marketing_provider_profiles FROM PUBLIC, anon"));
  assert.ok(migration.includes("REVOKE ALL PRIVILEGES (%I) ON TABLE public.marketing_provider_profiles FROM PUBLIC, anon"));
  assert.ok(test.includes("RC940_ANON_COLUMN_PRIVILEGE_STILL_GRANTED"));
  assert.ok(test.includes("RC940_ANON_SELECT_STILL_GRANTED"));
  assert.ok(test.includes("RC940_AUTHENTICATED_SELECT_WAS_REMOVED"));
  assert.ok(test.includes("RC940_SERVICE_ROLE_SELECT_WAS_REMOVED"));
  assert.ok(test.includes("RC940_ANON_DIRECT_READ_SUCCEEDED"));
  assert.ok(retirement.includes('drop policy if exists "Public can view active marketing providers"'));
  assert.ok(retirement.includes("private.mnty_marketing_is_platform_admin()"));
  assert.ok(retirement.includes("mnty_guard_provider_profile_branding_only"));
  assert.ok(retirement.includes("um.tenant_id = b.tenant_id"));
  assert.ok(retirement.includes("RC943_PROVIDER_PROFILE_COLUMN_ACL_PREREQUISITE_FAILED"));
  assert.ok(retirement.includes("RC943_PROVIDER_PROFILE_ACL_PREREQUISITE_FAILED"));
  assert.ok(retirementTest.includes("RC943_ANON_PROVIDER_PROFILE_COLUMN_ACCESS_REMAINS"));
  assert.ok(retirementTest.includes("RC943_AUTHENTICATED_UNNECESSARY_TABLE_PRIVILEGE_REMAINS"));
  assert.ok(retirementTest.includes("RC943_AUTHENTICATED_COLUMN_WRITE_PRIVILEGE_REMAINS"));
  assert.ok(retirementTest.includes("RC943_MISSING_CONFIRMATION_CLAIM_READ_GLOBAL_CRM"));
  assert.ok(retirementTest.includes("RC943_ANONYMOUS_AUTH_SESSION_READ_GLOBAL_CRM"));
  assert.ok(retirementTest.includes("RC943_TENANT_SUPER_ADMIN_GAINED_GLOBAL_CRM_ACCESS"));
  assert.ok(retirementTest.includes("RC943_UNRELATED_CONFIRMED_USER_READ_PROVIDER_PROFILES"));
  assert.ok(retirementTest.includes("RC943_UNREGISTERED_MNTY_PLATFORM_MEMBER_READ_GLOBAL_CRM"));
  assert.ok(retirementTest.includes("RC943_PROVIDER_OWNER_CHANGED_NON_LOGO_BRANDING"));
  console.log("RC940 provider-profile anonymous base-table boundary: PASS");

} else {
  throw new Error("Expected campaign, crm-read, crm-write, edge-cors, or provider-anon mode");
}
