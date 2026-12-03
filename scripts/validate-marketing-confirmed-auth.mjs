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
  assert.equal((migration.match(/\\(select \\(auth\\.jwt\\(\\) ->> 'is_anonymous'\\)::boolean\\) is (?:false|not false)/g)||[]).length, 5,
    "all five campaign authorization checks must require an explicit false claim");
  assert.doesNotMatch(migration, /coalesce\\(\\(auth\\.jwt\\(\\) ->> 'is_anonymous'\\)::boolean, false\\)/);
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
  assert.equal((guard.match(/\\(\\(select \\(auth\\.jwt\\(\\) ->> 'is_anonymous'\\)::boolean\\) is false\\)/g)||[]).length, 4,
    "both CRM tables must fail closed for missing/anonymous claims on reads and writes");
  assert.equal((guard.match(/as restrictive/g)||[]).length, 2, "both CRM guards must be restrictive");
  assert.match(scope,/um\\.business_id = b\\.id/);
  assert.match(scope,/um\\.tenant_id = b\\.tenant_id/);
  assert.match(scope,/um\\.tenant_id = 'MNTY-PLATFORM'/);
  assert.match(scope,/um\\.permissions->>'full_control'/);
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
  assert.match(scope,/requester_user_id = auth\\.uid\\(\\)/);
  assert.match(scope,/requester_business_id is null/);
  assert.match(scope,/revoke insert, update, delete/);
  assert.match(scope,/grant update \\(profile_image_path, settings, updated_at\\)/);
  for (const phrase of [
    "missing is_anonymous claim created a CRM lead",
    "missing is_anonymous claim updated a provider profile",
    "anonymous Auth session created a CRM lead",
    "anonymous Auth session updated a provider profile",
    "confirmed owner lost own-business CRM branding update",
  ]) assert.ok(test.includes(phrase), "missing regression assertion: "+phrase);
  console.log("RC939 CRM write-scope contract: PASS");

} else {
  throw new Error("Expected campaign, crm-read, or crm-write mode");
}
