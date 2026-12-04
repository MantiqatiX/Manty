import assert from "node:assert/strict";
import { readFileSync } from "node:fs";

const read = (path) => readFileSync(path, "utf8");
const runbook = read("docs/release/PRODUCTION_BACKUP_RESTORE_DRILL_20261124.md");
const backlog = read("docs/release/WEBSITE_FIRST_LAUNCH_AND_POST_LAUNCH_BACKLOG_20261122.md");
const manifest = JSON.parse(read("docs/release/production-migration-reconciliation.json"));
const securityDefinerInventory = read("docs/audits/PRODUCTION_SECURITY_DEFINER_INVENTORY_20261128.md");
const requiredObjectAudit = read("docs/audits/PRODUCTION_REQUIRED_79_OBJECT_READBACK_20261128.md");
const requiredObjectAudit20261130 = read("docs/audits/PRODUCTION_REQUIRED_79_OBJECT_READBACK_20261130.md");
const requiredObjectAudit20261203 = read("docs/audits/PRODUCTION_REQUIRED_79_OBJECT_READBACK_20261203.md");
const requiredObjectSnapshot20261203 = JSON.parse(read("docs/audits/PRODUCTION_REQUIRED_79_OBJECT_READBACK_20261203.json"));
const schemaCheckpoint20261130 = JSON.parse(read("docs/audits/PRODUCTION_SCHEMA_CHECKPOINT_20261130.json"));
const schemaCheckpoint20261203 = JSON.parse(read("docs/audits/PRODUCTION_SCHEMA_CHECKPOINT_20261203.json"));
const ledger = manifest.required_release_migration_ledger_check;

const runbookRequirements = [
  "supabase --version",
  "https://supabase.com/docs/reference/cli/supabase-db-dump",
  "excludes Supabase-managed schemas",
  'auth',
  'storage',
  "UNKNOWN / NOT EVIDENCED",
  "Restore to a new project",
  "Storage object bytes",
  "96 exact migration versions",
  "2/96 exact required version identifiers",
  "94 exact required IDs remain missing",
  "20261203195838",
  "20261203195847",
  "20261204010000",
  "RC933",
  "20261204020000",
  "RC934",
  "20261204030000",
  "RC935",
  "20261125120000",
  "RC927",
  "20261125130000",
  "RC115",
  "20261125140000",
  "RC116",
  "20261125130000",
  "RC115",
  "20261125140000",
  "RC116",
  "20261126010000",
  "RC928",
  "20261126020000",
  "RC117",
  "20261126030000",
  "RC929",
  "20261127010000",
  "RC930",
  "20261127235334",
  "RC932",
  "requires the `is_anonymous` JWT claim to be explicitly false",
  "not applied to Production",
];
for (const required of runbookRequirements) {
  assert.ok(runbook.includes(required), "Current backup runbook is missing required scope: " + required);
}

const currentRunbookStart = runbook.indexOf("# CURRENT PRODUCTION RECHECK — 2026-12-04");
assert.ok(currentRunbookStart >= 0, "Backup runbook must start with the latest 2026-12-04 Production gate.");
// Validate only the latest overlay. Older dated overlays remain preserved
// below the divider and are not treated as current Production state.
const currentRunbookEnd = runbook.indexOf("\n---\n", currentRunbookStart);
assert.ok(currentRunbookEnd > currentRunbookStart, "Latest Production overlay must end before the archived historical sections.");
const currentRunbook = runbook.slice(currentRunbookStart, currentRunbookEnd).replaceAll('**', '');
for (const required of [
  "328 live migration rows",
  "RC933",
  "RC934",
  "20261204010000",
  "20261204020000",
  "RC935",
  "20261204030000",
  "91 remaining public-only SECURITY DEFINER function search paths",
  "96 chronologically ordered migration IDs",
  "2/96 exact IDs present",
  "94/96 missing",
  "PRODUCTION_SCHEMA_CHECKPOINT_20261203.json",
  "PRODUCTION_MIGRATION_LEDGER_RECHECK_20261203.md",
  "37/79 present, 42/79 absent or non-matching",
  "Fresh 2026-12-03 read-back",
  "PRODUCTION_REQUIRED_79_OBJECT_READBACK_20261203.md",
  "Core 11/32, Payment 3/14, Control Center 23/33",
  "not a database backup",
  "journal_entries",
  "RC449A/RC450 are absent",
  "financial-journal",
  "paymob-webhook",
  "HEALTH_MONITOR_TOKEN",
  "FULL_PLATFORM_GATE=BLOCKED / NOT CERTIFIED",
  "no Production database",
]) {
  assert.ok(currentRunbook.includes(required), "Latest Production backup overlay is missing: " + required);
}

assert.ok(!currentRunbook.includes("87-source"), "Current Production backup overlay must not retain a superseded 87-source gate.");
const historicalRunbookStart = runbook.indexOf("# Historical Production recheck — 2026-11-28");
assert.ok(historicalRunbookStart >= 0, "Backup runbook must start with the current 2026-11-28 Production gate.");
const historicalRunbookEnd = runbook.indexOf("\n---\n", historicalRunbookStart);
const historicalRunbook = historicalRunbookEnd > historicalRunbookStart
  ? runbook.slice(historicalRunbookStart, historicalRunbookEnd)
  : runbook.slice(historicalRunbookStart);
for (const required of [
  "310 rows through",
  "89 unique, chronologically ordered migration versions",
  "0/89",
  "79 canonical core/payment/control-center objects",
  "matched 37",
  "42 absent or non-matching",
  "149 functions owned by `postgres`",
  "65 effective `authenticated` EXECUTE",
  "one effective `anon` EXECUTE",
  "28 empty function-level `search_path`",
  "121 non-empty",
  "18 have an empty path and 47 a non-empty path",
  "166 findings (157 WARN / 9 INFO)",
  "Do not bulk-revoke or mass-change search_path",
  "Direct MantiGO live-RPC read-back",
  "get_mantigo_admin_dashboard_backend(uuid)",
  "get_mantigo_admin_financial_report_backend(uuid,timestamptz,timestamptz)",
  "settle_mantigo_captain_backend(uuid,text,text)",
  "expire_stale_mantigo_rides_backend(uuid,integer)",
  "the financial report aggregates the full MantiGO ledger",
  "MantiGO open-ride privacy",
  "list_open_mantigo_rides_backend(uuid)",
  "captain ACTIVE/VERIFIED/AVAILABLE or vehicle-category gate",
  "20261118070000_rc478_mantigo_open_ride_privacy_forward_repair.sql",
  "MantiGO customer bid-contact privacy",
  "list_mantigo_customer_rides_backend(uuid,text)",
  "captain phone and vehicle plate for OFFERED/non-accepted bids",
  "20261118060000_rc477_mantigo_customer_bid_contact_privacy.sql",
  "MantiGO captain earnings",
  "get_mantigo_captain_earnings_backend(uuid)",
  "does not have `amount` or `captain_amount`",
  "20261118050000_rc476_mantigo_captain_earnings_live_ledger_columns.sql",
  "20261010170000_rc449_mantigo_platform_admin_scope_hardening.sql",
  "NOT VERIFIED / BLOCKED",
  "post_financial_journal_backend(uuid,jsonb,jsonb)",
  "service_role EXECUTE = false",
  "finalize_digital_page_payment_intent_backend(uuid,uuid,text,text)",
  "search_path=public, pg_temp",
  "finalize_digital_page_payment_intent_backend(uuid,uuid,text,text,text)",
  "create_subscription_payment_intent_claimable_backend(uuid,text,text,text,text,uuid)",
  "process_verified_mantigo_payment_backend",
  "Migration dependency map (source-only",
  "RC449A",
  "Financial journal source files",
  "RC449A restores/backfills journal header",
  "ERP purchasing source files",
  "RC434 atomic receipt is not sufficient for line-level receiving",
  "Directory claim/privacy source files",
  "20261118010000_rc472_directory_claim_review_atomicity.sql",
  "20261118020000_rc473_directory_listing_contact_consent.sql",
  "Platform-root source files",
  "20261113214500_rc464_platform_admin_live_registry_hardening.sql",
  "20261119040000_rc484_registry_backed_is_platform_admin.sql",
  "20261120200000_rc485_catalog_rpc_registry_root.sql",
  "Order/application source files",
  "20261126030000_rc929_orders_confirmed_auth_claim_guard.sql",
  "MantiGO privacy source file",
  "20261127235334_rc932_mantigo_open_ride_explicit_confirmed_auth.sql",
  "20261127010000_rc930_serialize_job_deactivation_and_application.sql",
  "20261009120000_rc425_atomic_mantigo_paymob_payment.sql",
  "20261010175000_rc449a_financial_journal_schema_prerequisites.sql",
  "20261010180000_rc450_financial_journal_service_role_boundary.sql",
  "20261009200000_rc434_atomic_erp_purchase_receiving.sql",
  "20261009230000_rc437_purchase_order_lines_receiving_limits.sql",
  "20261009240000_rc438_purchase_order_creation_with_lines.sql",
  "20261118010000_rc472_directory_claim_review_atomicity.sql",
  "20261118020000_rc473_directory_listing_contact_consent.sql",
  "20261027070000_rc117_default_images_and_activity_admin.sql",
  "20261113214500_rc464_platform_admin_live_registry_hardening.sql",
  "20261120200000_rc485_catalog_rpc_registry_root.sql",
  "20261126030000_rc929_orders_confirmed_auth_claim_guard.sql",
  "20261127010000_rc930_serialize_job_deactivation_and_application.sql",
  "20261127235334_rc932_mantigo_open_ride_explicit_confirmed_auth.sql",
  "requires the `is_anonymous` JWT claim to be explicitly false",
]) {
  assert.ok(historicalRunbook.includes(required), "Historical Production backup overlay is missing: " + required);
}
assert.ok(!historicalRunbook.includes("87-source"), "Historical Production backup overlay must not retain a superseded 87-source gate.");

assert.ok(runbook.includes("96 chronologically ordered migration IDs"), "Production release gate must reconcile the current 96-source migration chain.");


const backlogRequirements = [
  "96 required migration IDs",
  "2/96 exact required identifiers",
  "20261203195838",
  "20261203195847",
  "20261204010000",
  "RC933",
  "20261204020000",
  "RC934",
  "20261204030000",
  "RC935",
  "20261125110000",
  "RC926",
  "20261125120000",
  "RC927",
  "20261126010000",
  "RC928",
  "20261126020000",
  "RC117",
  "20261126030000",
  "RC929",
  "RC480",
  "RC927 is merged source-only",
];
for (const required of backlogRequirements) {
  assert.ok(backlog.includes(required), "Release backlog is missing current 96-version gate text: " + required);
}
assert.ok(!backlog.includes("76 required migration IDs"), "Release backlog still describes 76 as the current required migration count.");
assert.ok(!backlog.includes("0/76 present") && !backlog.includes("0/78 exact required identifiers"), "Release backlog still uses a superseded migration status.");

assert.equal(ledger.expected_migration_versions, 96, "manifest must use the current 96-version contract");
assert.ok(ledger.required_versions.includes("20261125120000"), "manifest must list RC927");
assert.ok(ledger.required_versions.includes("20261125130000") && ledger.missing_versions.includes("20261125130000"), "manifest must include unapplied RC115 CRM provider read scope");
assert.ok(ledger.required_versions.includes("20261125140000") && ledger.missing_versions.includes("20261125140000"), "manifest must include unapplied RC116 CRM provider write scope");
assert.ok(ledger.missing_versions.includes("20261125120000"), "RC927 must remain explicitly unapplied in Production");
assert.ok(ledger.required_versions.includes("20261126010000"), "manifest must list RC928");
assert.ok(ledger.missing_versions.includes("20261126010000"), "RC928 must remain explicitly unapplied in Production");
assert.ok(ledger.required_versions.includes("20261126020000"), "manifest must list the RC117 image provenance repair");
assert.ok(ledger.missing_versions.includes("20261126020000"), "RC117 image provenance repair must remain unapplied in Production");
assert.ok(ledger.required_versions.includes("20261126030000"), "manifest must list RC929 orders confirmed-Auth guard");
assert.ok(ledger.missing_versions.includes("20261126030000"), "RC929 must remain unapplied to Production until coordinated release approval");
assert.ok(ledger.required_versions.includes("20261127010000"), "manifest must list RC930");
assert.ok(ledger.missing_versions.includes("20261127010000"), "RC930 must remain unapplied to Production until coordinated release approval");
assert.ok(ledger.required_versions.includes("20261127235334"), "manifest must list RC932");
assert.ok(ledger.missing_versions.includes("20261127235334"), "RC932 must remain unapplied to Production until coordinated release approval");
assert.equal(ledger.found_in_live_ledger, 2, "only the two Dec-3 helper migrations are exact required IDs in the live ledger");
assert.ok(ledger.required_versions.includes("20261203195838") && ledger.required_versions.includes("20261203195847"), "manifest must include both restored Dec-3 helper migrations");
assert.ok(ledger.required_versions.includes("20261204010000") && ledger.required_versions.includes("20261204020000"), "manifest must include RC933 and RC934 forward repairs");
assert.ok(ledger.required_versions.includes("20261204030000") && ledger.missing_versions.includes("20261204030000"), "manifest must include unapplied RC935 confirmed-Auth repair");
assert.ok(ledger.missing_versions.includes("20261204010000") && ledger.missing_versions.includes("20261204020000"), "RC933 and RC934 must remain unapplied in Production until coordinated release approval");
assert.ok(ledger.recorded_required_versions.includes("20261203195838") && ledger.recorded_required_versions.includes("20261203195847"), "manifest must record only the two proven applied Dec-3 helper IDs");
assert.ok(!ledger.missing_versions.includes("20261203195838") && !ledger.missing_versions.includes("20261203195847"), "the two proven applied helper IDs must not be listed as missing");
assert.equal(ledger.missing_versions.length, 94, "94 exact required source IDs remain missing");

console.log("PRODUCTION_BACKUP_RUNBOOK_CURRENT_RELEASE_CONTRACT=PASS");
console.log("BACKUP_COVERAGE_AUTH_STORAGE_EXPLICIT=PASS");
console.log("CURRENT_RELEASE_MIGRATION_COUNT=96");
assert.equal(schemaCheckpoint20261203.row_count, 328, "Dec 3 schema checkpoint must contain all 328 live migration rows");
assert.equal(schemaCheckpoint20261203.latest_version, "20261203195847", "Dec 3 checkpoint must end at the live latest migration");
assert.equal(schemaCheckpoint20261203.exact_required_source_id_recheck.current_required_contract_count, 94, "Dec 3 checkpoint must preserve the 94-ID source contract");
assert.equal(schemaCheckpoint20261203.exact_required_source_id_recheck.current_exact_ids_found, 2, "Dec 3 checkpoint must record only the two applied helper IDs");
assert.equal(schemaCheckpoint20261203.exact_required_source_id_recheck.current_exact_ids_missing.length, 92, "Dec 3 checkpoint must preserve the 92 missing IDs");
const latestMissingObjectRows = requiredObjectAudit20261130.split("\n").filter((line) => line.startsWith("| `public."));
assert.equal(latestMissingObjectRows.length, 42, "2026-11-30 79-object read-back must itemize all 42 missing contract entries.");
assert.ok(requiredObjectAudit20261130.includes("| **Total** | **79** | **37** | **42** |"), "Current object audit must document the 37/79 versus 42/79 result.");
assert.equal(schemaCheckpoint20261130.live_migration_ledger.row_count, 315, "Historical Nov-30 schema checkpoint must retain the 315-row inventory.");
assert.equal(schemaCheckpoint20261130.source_release_contract.required_version_count, 89, "Historical Nov-30 schema checkpoint must retain its 89-version source contract.");
assert.equal(schemaCheckpoint20261130.source_release_contract.exact_live_version_matches, 0, "Historical Nov-30 schema checkpoint must retain its exact 0/89 source-ID intersection.");
assert.equal(schemaCheckpoint20261130.required_object_probe.missing_entries.length, 42, "Current schema checkpoint must retain all 42 missing object-contract entries.");
const missingObjectRows = requiredObjectAudit.match(/^\| `public\.[^`]+` \|/gm) ?? [];
const missingObjectNames = missingObjectRows.map((line) => line.split("|")[1].trim().slice(1, -1));
assert.equal(missingObjectRows.length, 42, "79-object read-back must itemize all 42 not-found exact contracts.");
assert.equal(requiredObjectSnapshot20261203.expected_objects, 79, "Dec 3 object snapshot must include all 79 required contracts");
assert.equal(requiredObjectSnapshot20261203.present_objects, 37, "Dec 3 object snapshot must retain the fresh 37 present count");
assert.equal(requiredObjectSnapshot20261203.absent_objects, 42, "Dec 3 object snapshot must retain the fresh 42 absent count");
assert.equal(requiredObjectSnapshot20261203.groups.core.present, 11, "Dec 3 core object presence must be 11/32");
assert.equal(requiredObjectSnapshot20261203.groups.payment.present, 3, "Dec 3 payment object presence must be 3/14");
assert.equal(requiredObjectSnapshot20261203.groups.control.present, 23, "Dec 3 control-center object presence must be 23/33");
assert.equal(requiredObjectSnapshot20261203.objects.filter(row => !row.exists).length, 42, "Dec 3 object snapshot must enumerate all 42 missing entries");
assert.ok(requiredObjectAudit20261203.includes("| **Total** | **79** | **37** | **42** |"), "Dec 3 current object audit must document the fresh 37/79 versus 42/79 read-back");
assert.equal(new Set(missingObjectNames).size, 36, "42 grouped entries must represent 36 unique object/signature names with six documented Core/Payment overlaps.");
for (const required of [
  "20261009120000_rc425_atomic_mantigo_paymob_payment.sql",
  "20261009130000_rc426_digital_page_provider_order_binding.sql",
  "20261009140000_rc427_one_active_payment_intent_per_order.sql",
  "20261009150000_rc428_atomic_provider_failure_webhook.sql",
  "20261009160000_rc429_atomic_subscription_failure_webhook.sql",
  "20261009170000_rc430_atomic_subscription_success_webhook.sql",
  "20261009190000_rc432_smm_wallet_transaction_idempotency.sql",
  "20261009200000_rc434_atomic_erp_purchase_receiving.sql",
  "20261009210000_rc435_subscription_provider_intent_claim.sql",
  "20261009220000_rc436_atomic_financial_journal.sql",
  "20261009230000_rc437_purchase_order_lines_receiving_limits.sql",
  "20261009240000_rc438_purchase_order_creation_with_lines.sql",
  "20261010010000_rc439_encrypted_checkout_recovery.sql",
  "20261118010000_rc472_directory_claim_review_atomicity.sql",
  "RC472 itself repairs the missing index",
  "20261126020000_preserve_marketing_service_image_provenance.sql",
]) assert.ok(requiredObjectAudit.includes(required), "79-object read-back is missing source mapping: " + required);
const inventoryTableStart = securityDefinerInventory.indexOf("## Function-by-function metadata");
const inventoryTableEnd = securityDefinerInventory.indexOf("\n## Delegation review", inventoryTableStart);
assert.ok(inventoryTableStart >= 0 && inventoryTableEnd > inventoryTableStart, "SECURITY DEFINER inventory must include a complete function metadata table.");
const inventoryTable = securityDefinerInventory.slice(inventoryTableStart, inventoryTableEnd);
const inventoryRows = inventoryTable.match(/^\| `[^`]+` \| `postgres` \|/gm) ?? [];
const inventorySignatures = inventoryRows.map((line) => line.split("|")[1].trim().slice(1, -1));
assert.equal(inventoryRows.length, 149, "SECURITY DEFINER inventory must include all 149 live public-schema signatures.");
assert.equal(new Set(inventorySignatures).size, 149, "SECURITY DEFINER inventory signatures must be unique.");
for (const required of [
  "Effective anon EXECUTE: 1.",
  "Effective authenticated EXECUTE: 65.",
  "Effective service_role EXECUTE: 34.",
  "mnty_business_employee_list(tenant,business)",
  "mnty_can(permission,tenant,business,branch)",
  "mnty_can_platform_admin()",
  "preview_commission_backend(tenant,business,module,gross)",
  "upsert_catalog_item_and_price_backend(...)",
  "Additional authenticated-role privacy boundary — MantiGO open ride list",
  "list_open_mantigo_rides_backend(uuid)",
  "RC478 `20261118070000_rc478_mantigo_open_ride_privacy_forward_repair.sql`",
  "Additional authenticated-role privacy boundary — MantiGO customer bid contacts",
  "list_mantigo_customer_rides_backend(uuid,text)",
  "jsonb_agg(to_jsonb(b))",
  "captain_phone",
  "vehicle_plate",
  "RC477 `supabase/migrations/20261118060000_rc477_mantigo_customer_bid_contact_privacy.sql`",
  "pre-acceptance contact disclosure mismatch",
  "Authenticated captain-earnings RPC — live schema/function incompatibility",
  "Global MantiGO financial report — authorization and schema incompatibility",
  "get_mantigo_admin_financial_report_backend(uuid,timestamptz,timestamptz)",
  "P0 global authorization mismatch plus P1 schema/body incompatibility",
  "get_mantigo_captain_earnings_backend(uuid)",
  "sum(l.amount)",
  "sum(l.captain_amount)",
  "does not have `amount` or `captain_amount`",
  "20261118050000_rc476_mantigo_captain_earnings_live_ledger_columns.sql",
  "RC476 follows the RC471 MantiGO platform-admin fixture/workflow sequence",
  "Any authenticated user could reach this location-disclosure path",
  "CONFIRMED P0 PLATFORM-ROOT DEFECT",
  "CONFIRMED P1 SCOPE DEFECT",
  "RC467 (`20261115010000`)",
]) {
  assert.ok(securityDefinerInventory.includes(required), "SECURITY DEFINER inventory is missing: " + required);
}
