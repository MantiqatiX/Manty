import assert from "node:assert/strict";
import fs from "node:fs";

const manifest = JSON.parse(fs.readFileSync("docs/release/production-migration-reconciliation.json", "utf8"));
const recovery = manifest.recovered_historical_migrations;
const expected = [
  {
    "version": "20260921114304",
    "name": "phase30_legal_agreements_engine"
  },
  {
    "version": "20260921114319",
    "name": "phase30_legal_publish_and_gates"
  },
  {
    "version": "20260921114713",
    "name": "phase30_legal_business_gate"
  },
  {
    "version": "20260921114719",
    "name": "phase30_legal_commission_referral_gates"
  },
  {
    "version": "20260921114727",
    "name": "phase30_legal_audit_bridge"
  },
  {
    "version": "20260921114819",
    "name": "phase30_legal_cms_grants"
  },
  {
    "version": "20260921114827",
    "name": "phase30_legal_auto_enforcement"
  },
  {
    "version": "20260921114906",
    "name": "phase30_legal_consent_backend"
  },
  {
    "version": "20260921114950",
    "name": "phase30_legal_function_acl_hardening"
  },
  {
    "version": "20260921115022",
    "name": "phase30_legal_advisor_hardening"
  },
  {
    "version": "20260921115043",
    "name": "phase30_legal_function_search_path"
  },
  {
    "version": "20260921141517",
    "name": "phase30_legal_private_rbac_helper"
  },
  {
    "version": "20260921141524",
    "name": "phase30_legal_assert_private_admin"
  },
  {
    "version": "20260921141547",
    "name": "phase30_legal_rpc_edge_only"
  },
  {
    "version": "20260921141641",
    "name": "phase30_legal_edge_actor_hardening"
  },
  {
    "version": "20260921141809",
    "name": "phase30_legal_assert_explicit_admin"
  },
  {
    "version": "20260921152539",
    "name": "phase30_1_legal_cms_hardening"
  },
  {
    "version": "20260921152646",
    "name": "phase30_2_legal_anonymous_boundary"
  }
];

assert.equal(recovery?.status, "EXACT_STORED_STATEMENTS_18_OF_18");
assert.equal(recovery?.expected_count, expected.length);
assert.equal(recovery?.exact_statement_recoveries, expected.length);
assert.equal(recovery?.missing, 0);
assert.equal(recovery?.source_files_matching_stored_statements, expected.length);
assert.equal(recovery?.original_migration_file_byte_parity_verified, false);
assert.equal(recovery?.production_history_rewritten, false);
assert.equal(recovery?.production_migrations_replayed, false);
assert.equal(recovery?.included_in_post_rc424_release_gate, false);
assert.equal(recovery?.entries?.length, expected.length);

const entries = recovery.entries;
assert.deepEqual(
  entries.map(({ version, name }) => ({ version, name })),
  expected,
  "recovered historical migration manifest must match the exact ordered Production ledger identities"
);

for (const entry of entries) {
  assert.equal(entry.statement_count, 1, entry.version + " must preserve the single stored migration statement");
  assert.equal(entry.exact_statement_match, true, entry.version + " must retain the live exact-match attestation");
  assert.equal(entry.source_chars, entry.live_statement_chars, entry.version + " source length must match the stored live statement length");
  assert.ok(fs.existsSync(entry.source_file), entry.version + " source file must exist: " + entry.source_file);
  const source = fs.readFileSync(entry.source_file, "utf8");
  assert.equal(source.length, entry.live_statement_chars, entry.version + " source bytes/chars must retain the recorded live statement length");
}

const requiredReleaseVersions = manifest.required_release_migration_ledger_check.required_versions;
assert.ok(
  expected.every(row => !requiredReleaseVersions.includes(row.version)),
  "September 2026 historical baseline must remain separate from the post-RC424 release migration list"
);

console.log("PASS recovered historical phase30 legal migrations: 18/18 stored SQL statements preserved exactly; original file formatting parity not claimed");
