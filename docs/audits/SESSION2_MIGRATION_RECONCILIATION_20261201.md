# Session 2 — Production migration source/effect reconciliation

**Checked:** 2026-12-01 (Africa/Cairo)  
**Repository:** `islamnagy2022-eng/MantiqatiX`  
**Branch inspected:** `fix/catalog-api-business-branch-scope-20261130`  
**PR:** [#1234](https://github.com/islamnagy2022-eng/MantiqatiX/pull/1234)  
**Production Supabase project:** `moyhiluyhjsujhwlyeuu` (`MANTIQATIX FINAL`)  
**Method:** GitHub source inspection plus read-only Supabase migration inventory and PostgreSQL catalog/function/policy/column/index/ACL queries. No Production DDL/DML, migration replay, history repair, Edge deployment, or business-row reads were performed.

## 1. Current Production ledger — fresh read on 2026-12-01

A direct `list_migrations` read and a separate SQL aggregate against `supabase_migrations.schema_migrations` agree:

- Ledger rows: **317**
- Latest version: **`20261130214439`**
- Latest name: **`rc929_orders_confirmed_auth_claim_guard`**
- Project status: **ACTIVE_HEALTHY**
- PostgreSQL: **17.6.1.155**

This supersedes the older `production-migration-reconciliation.json` snapshot that still reports 315 rows through `20261128075604`. Do not use that 315-row count as the current live ledger.

## 2. Required 89-source release set

The authoritative filename/version list is `scripts/production/verify-production.mjs` (`requiredReleaseMigrations`). It contains **89** SQL files.

Fresh exact identifier intersection against the 317-row live ledger:

| Measure | Result |
|---|---:|
| Required source files | 89 |
| Exact source version IDs found | 0 |
| Exact source version IDs not found | 89 |

An absent version ID proves an **identity mismatch only**. It does not prove the corresponding SQL effect is absent.

### Full-file SQL statement comparison

All 89 source files were fetched from the inspected branch and compared in six batches against each individual stored SQL statement in every live `schema_migrations.statements` array (not merely compared by migration name or filename).

| Result | Count |
|---|---:|
| Exact full-file-to-single-statement matches | 2 |
| No exact full-file match to one stored statement | 87 |

The two exact matches are:

| Source migration | Existing live ledger row | Result |
|---|---|---|
| `20261126010000_rc928_catalog_profile_promotional_gallery_atomic_write.sql` | `20261130214332 / rc928_catalog_profile_promotional_gallery_atomic_write` | Exact SQL statement match |
| `20261126030000_rc929_orders_confirmed_auth_claim_guard.sql` | `20261130214439 / rc929_orders_confirmed_auth_claim_guard` | Exact SQL statement match |

These are source-to-ledger aliases, not missing SQL effects. The current database also exposes the RC928 atomic profile RPC with `SECURITY DEFINER`, empty `search_path`, no anon EXECUTE and authenticated EXECUTE. The two RC929 restrictive order-read policies are present. Preserve the two existing ledger versions; do not replay either source migration.

For the other 87 source files, no complete source file matched any one stored statement. This does **not** establish effect absence where the source might have been represented by multiple statements, a forward repair, an alias, or a partial historical baseline.

## 3. Separate confirmed aliases outside the 89-source contract

These source aliases are separately documented and are not a reason to replay SQL or invent history rows:

| Source file/version | Existing ledger version | Evidence | State |
|---|---|---|---|
| RC424 `20261009010000` | `20261008222845` | Exact stored SQL statement, 7,208 bytes | Effect confirmed; formal history repair pending |
| Marketing contact `20261027100000` | `20261027041411` | Exact source blob SHA and stored statement, 1,114 bytes | Effect confirmed; formal history repair pending |
| Directory source rights `20261101150000` | `20261101140105` | Exact stored SQL statement, 3,558 bytes | Effect confirmed; formal history repair pending |

The manifest marks these three aliases as source/effect confirmed but **0/3 formal ledger repairs applied**. This is a separate controlled history-repair question; it is not authorization to write to the Production ledger.

Five newer catalog-media aliases are also recorded in `media_migration_alias_resolution_check`: source versions `20261128070000`, `20261128071000`, `20261128072000`, `20261128080000`, and `20261128081000` match existing live rows `20261128070726`, `20261128070924`, `20261128071208`, `20261128075601`, and `20261128075604`, respectively. All five are exact statement matches with matching MD5/character counts and `source_effect_verified=true`. They are separate from the 89 required source IDs and need no additional ledger row.

## 4. Historical 82-source per-migration crosswalk

The existing [82-migration source-to-live crosswalk](../release/REQUIRED_82_MIGRATION_SOURCE_OBJECT_CROSSWALK_20261124.md) contains a row for **each of the 82 earlier sources**, with required effects, live evidence, and disposition. Its evidence checkpoint is 2026-11-24 (Production ledger then 310 rows); it is historical evidence, not a claim that every one of those checks was re-run on 2026-12-01.

Its per-row dispositions count as follows:

- **4 PASS** for sampled source/schema/ACL contracts (not full behavioral certification).
- **5 PARTIAL** (some effects present, but required constraints/contracts incomplete).
- **70 BLOCKED** (source contract absent or present but incompatible; BLOCKED must not automatically be read as “no object exists”).
- **3 special dispositions:** RC440 dynamic historical effect requiring per-function reconciliation; RC444 policy drift; Qadam seed data effect present by idempotency key despite missing original version ID.

The Qadam seed read-back showed an ACTIVE business, active owner membership and branch, 15 active catalog products and 12 matching price rows. The data effect is present, but source version `20261027093000` remains absent from the exact ledger IDs; a later scoped repair version `20261027205405` is recorded. Keep this classified as data effect proven another way plus unresolved history identity.

## 5. Fresh 2026-12-01 effect checks for the seven sources added after the 82-source crosswalk

The current 89-source manifest adds the following seven files. Each was fetched from the inspected branch; all seven were compared against the live statement arrays (the exact matches are RC928 and RC929 only).

| Source | Fresh read-back | Classification |
|---|---|---|
| RC926 `20261125110000` | `marketing_provider_profiles_confirmed_auth_select` is absent (0 rows); raw anon SELECT on `public.marketing_provider_profiles` remains granted. | Required effect absent by evidence |
| RC927 `20261125120000` | Both `digital_pages_confirmed_auth_identity` and `digital_page_sections_confirmed_auth_identity` are absent (0/2). | Required effects absent by evidence |
| RC928 `20261126010000` | Exact full source statement matches live row `20261130214332`; atomic profile RPC is present with empty search_path and authenticated-only EXECUTE. | Exact SQL match; effect present |
| RC117 provenance repair `20261126020000` | No exact statement match. Current `marketing_services` has neither `image_url` nor `image_source` column; no marketing-service default-image trigger found. The source UPDATE therefore has no required prerequisite columns available. | Required effect absent; prerequisite absent |
| RC929 `20261126030000` | Exact full source statement matches live row `20261130214439`; both `orders_confirmed_auth_only` and `order_status_history_confirmed_auth_only` policies are present (1 each). | Exact SQL match; effect present |
| RC930 `20261127010000` | `submit_job_application_backend(uuid,uuid,text,text,text,text)` exists, but live `search_path=public, pg_temp` and body does not contain the source-required `FOR SHARE` job-row lock. | Function present, required concurrency effect absent |
| RC932 `20261127235334` | `list_open_mantigo_rides_backend(uuid)` exists, but it lacks the strict `is_anonymous IS DISTINCT FROM 'false'` guard and remains `search_path=public`. | Function present, required confirmed-identity effect absent |

## 6. Direct high-risk migration recheck on 2026-12-01

The six high-risk migrations requested in the session prompt were rechecked against current Production source and live objects:

| Migration | Current live evidence | Classification |
|---|---|---|
| RC464 | `private.platform_admins` exists and RLS is on, but FORCE RLS is off. `mnty_can_platform_admin()` remains the legacy SECURITY DEFINER helper with `search_path=public, pg_temp`, delegating to `mnty_can('admin', NULL, NULL, NULL)`. | Required registry-root effect absent by evidence |
| RC484 | `is_platform_admin()` remains SECURITY INVOKER, `search_path=public`, and derives authority from active tenant ADMIN/SUPER_ADMIN memberships. Registry FORCE RLS remains off; 57 policy references across 24 tables remain. | Required registry-root effect absent by evidence |
| RC485 | All seven catalog RPC signatures exist, but current function bodies do not call the registry-backed `is_platform_admin()` helper. | Functions present, required registry-root effect absent |
| RC486 | Required unique index `catalog_item_prices_item_branch_version_uidx` is absent; live `upsert_catalog_price_backend` has no transaction-scoped advisory lock and uses `search_path=public`. | Required serialization effect absent |
| RC923 | The three targeted direct catalog RPCs do not implement the anonymous-Auth claim guard. Their paths remain non-empty. | Required guard absent |
| RC925 | None of the seven catalog RPCs has the explicit positive confirmed-identity condition. Four retain legacy COALESCE checks and three have no claim guard. | Required strict guard absent |

Additional price table read-back: 30 rows, 0 NULL versions, 0 NULL prices, 0 duplicate item/branch/version groups. This is a clean current data preflight only; it does not supply RC486's missing unique index or locking behavior.

## 7. Curated live object probe (2026-12-01)

A direct catalog probe rechecked the 79 objects declared by `REQUIRED_CORE_OBJECTS`, `REQUIRED_PAYMENT_CONTRACT_OBJECTS`, and `REQUIRED_CONTROL_CENTER_OBJECTS` in `scripts/production/live-reconciliation-contract.mjs`.

- 79 objects checked
- 37 physically present
- 42 absent

This is a curated object-presence check, not a semantic pass/fail for all 89 migrations. A function/table/index being present is not proof that its exact signature, body, RLS policy, grants, `search_path`, tenant/business/branch scope or runtime behavior matches source. The check also deliberately distinguishes exact function signatures from same-name overloads.

## 8. Classification rules and limits

1. **Exact SQL match:** full source file equals one individual stored ledger statement; this is established for RC928 and RC929 in the 89-file set.
2. **Effect proven another way:** physical contract, policy, data effect, or exact source-blob alias independently supports the source effect; record the specific proof and its timestamp.
3. **Unresolved / partial:** an object or baseline exists, but source semantics, exact signature, ACL, RLS, `search_path`, concurrency or runtime behavior is not proven or is incompatible.
4. **Effect absent by evidence:** the specific source-required policy, column, index, RPC, function guard, or lock is absent from the live catalog/body read. A missing ledger ID or a failed whole-file-to-one-statement comparison alone does not qualify.

The 82-source crosswalk and the 2026-12-01 refresh are intentionally time-stamped separately. Do not describe the older 82 rows as freshly re-run on 2026-12-01.

## 9. Safety / release disposition

**Migration/effect reconciliation remains INCOMPLETE; Production release remains BLOCKED / NOT CERTIFIED.**

- Do not replay any migration on Production.
- Do not modify `supabase_migrations.schema_migrations`, schema, data, RLS, grants, Auth, Storage or Edge deployments.
- Do not synthesize missing migration IDs or assume an ID mismatch means an effect is missing.
- Before any future release, complete the source-by-source reconciliation for the 87 unmatched full-file comparisons, reconcile forward-repair/partial-baseline evidence, and separately complete current-checkpoint chronological replay plus backup/restore and rollback proof.

**Production mutation in this session: NONE.**
