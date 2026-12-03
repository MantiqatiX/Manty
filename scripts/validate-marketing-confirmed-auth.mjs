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
  assert.equal((migration.match(/coalesce\\(\\(auth\\.jwt\\(\\) ->> 'is_anonymous'\\)::boolean, true\\)/g)||[]).length, 5,
    "all five campaign authorization checks must treat a missing claim as anonymous");
  assert.doesNotMatch(migration, /coalesce\\(\\(auth\\.jwt\\(\\) ->> 'is_anonymous'\\)::boolean, false\\)/);
  for (const phrase of [
    "missing is_anonymous claim was accepted by marketing business helper",
    "campaign creation accepted missing is_anonymous claim",
    "campaign invitation accepted missing is_anonymous claim",
    "campaign response accepted missing is_anonymous claim",
    "campaign status update accepted missing is_anonymous claim",
  ]) assert.ok(test.includes(phrase), "missing regression assertion: "+phrase);
  console.log("RC936 marketing campaign confirmed-auth contract: PASS");
} else if (mode === "crm") {
  const migration = fs.readFileSync("supabase/migrations/20261204021000_rc937_marketing_crm_confirmed_auth_guard.sql", "utf8");
  const test = fs.readFileSync("supabase/tests/rc937_marketing_crm_confirmed_auth.sql", "utf8");
  for (const table of ["marketing_leads","marketing_provider_profiles"]) {
    assert.match(migration, new RegExp("alter table public\\."+table+" enable row level security"));
    assert.match(migration, new RegExp("on public\\."+table));
  }
  assert.equal((migration.match(/\\(\\(auth\\.jwt\\(\\) ->> 'is_anonymous'\\)::boolean\\) is false/g)||[]).length, 4,
    "both CRM tables must fail closed for missing/anonymous claims on reads and writes");
  assert.equal((migration.match(/as restrictive/g)||[]).length, 2, "both CRM guards must be restrictive");
  for (const phrase of [
    "CRM lead visible without explicit confirmed Auth claim",
    "provider profile visible without explicit confirmed Auth claim",
    "CRM rows visible to Anonymous Auth session",
    "confirmed business manager lost own-business CRM lead access",
    "confirmed business manager lost own-business provider profile access",
  ]) assert.ok(test.includes(phrase), "missing regression assertion: "+phrase);
  console.log("RC937 marketing CRM confirmed-auth contract: PASS");
} else {
  throw new Error("Expected campaign or crm mode");
}
