# Recovered historical Phase 30 legal migrations — 2026-12-04

## Result

**18/18 exact applied-statement recoveries.**

The applied Production migration ledger retains the original SQL in `supabase_migrations.schema_migrations.statements[1]`. Each stored statement was retrieved read-only, written to its exact timestamp/name path in `MantiQatiX/Manty`, and compared character-for-character against the GitHub file.

| Version | Migration name | Statement characters | Exact comparison |
|---|---|---:|---|
| `20260921114304` | `phase30_legal_agreements_engine` | 18,643 | PASS |
| `20260921114319` | `phase30_legal_publish_and_gates` | 4,107 | PASS |
| `20260921114713` | `phase30_legal_business_gate` | 919 | PASS |
| `20260921114719` | `phase30_legal_commission_referral_gates` | 1,314 | PASS |
| `20260921114727` | `phase30_legal_audit_bridge` | 1,585 | PASS |
| `20260921114819` | `phase30_legal_cms_grants` | 286 | PASS |
| `20260921114827` | `phase30_legal_auto_enforcement` | 1,882 | PASS |
| `20260921114906` | `phase30_legal_consent_backend` | 2,994 | PASS |
| `20260921114950` | `phase30_legal_function_acl_hardening` | 893 | PASS |
| `20260921115022` | `phase30_legal_advisor_hardening` | 1,867 | PASS |
| `20260921115043` | `phase30_legal_function_search_path` | 442 | PASS |
| `20260921141517` | `phase30_legal_private_rbac_helper` | 5,481 | PASS |
| `20260921141524` | `phase30_legal_assert_private_admin` | 1,620 | PASS |
| `20260921141547` | `phase30_legal_rpc_edge_only` | 763 | PASS |
| `20260921141641` | `phase30_legal_edge_actor_hardening` | 2,762 | PASS |
| `20260921141809` | `phase30_legal_assert_explicit_admin` | 1,629 | PASS |
| `20260921152539` | `phase30_1_legal_cms_hardening` | 4,691 | PASS |
| `20260921152646` | `phase30_2_legal_anonymous_boundary` | 4,813 | PASS |

## Verification method

- Source project: Production `moyhiluyhjsujhwlyeuu`.
- Source table: `supabase_migrations.schema_migrations`.
- Source field: `statements[1]`.
- File path: `supabase/migrations/{version}_{name}.sql`.
- Result: 18 stored statements, 18 archived files, 18 exact string comparisons against the live stored statement text.
- The recovery did not execute any statement, alter the migration ledger, or mutate Production.

## Release-gate treatment

These September 2026 Phase 30 legal migrations are part of the historical baseline. They predate the current post-RC424 release migration contract and are tracked separately from that 96-version gate. They must be included in a future full chronological replay from an empty disposable PostgreSQL database, but must never be replayed against the already-migrated Production database.

The current release remains BLOCKED: the 96-version post-RC424 gate still has 94 missing exact source version IDs, and the 18 historical recoveries do not resolve those later missing versions or establish full object parity.


## Important provenance limitation

This is an exact recovery of the SQL text stored in Production's migration ledger. It is **not proof of byte-for-byte parity with the original developer-authored migration files**; original comments and formatting may not be retained in the ledger's parsed statement array. The files are therefore archived as recovered applied SQL snapshots, not independently authenticated originals.

## Broader ledger/source comparison

The full Production ledger contains 328 rows; the current source directory contains 290 migration files. Exact version+name matches: 67. Same-version/different-name alias candidates: 3. Live ledger rows with no source file for their version: 258 (247 have one stored SQL statement; 11 have multiple). A further 220 source files have versions absent from the current live ledger. Full source provenance remains BLOCKED.
