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


## 10. Additional current source/effect rechecks (2026-12-01)

This addendum follows the current detailed report's sections 13–16. All checks were catalog/function/policy/ACL reads only.

### Policy and legal families

| Source migrations | Live read-back | Classification |
|---|---|---|
| RC473 | Consent table and both source indexes absent. | Required effects absent |
| RC479 | Anonymous role still has SELECT on `public.marketing_provider_profiles`. | Required REVOKE effect absent |
| RC480 | Anonymous SELECT still reaches 19/19 `digital_pages` columns and 10/10 `digital_page_sections` columns. | Required allowlist/revoke effect absent |
| RC482 | Legal helper overloads exist but neither reads `private.platform_admins`; `legal_assert_admin_backend(uuid)` absent. | Present but incompatible / required assertion absent |
| RC483 | Both atomic Legal CMS creation RPC signatures absent. | Required effects absent |
| RC488 / RC489 / RC490 / RC491 / RC492 / RC493 | Current counts of matching migration-specific strict policies: 0/3, 0/15, 0/1, 0/1, 0/4 and 0/3 respectively. | Required policy effects absent |
| RC495 | All five target Storage policies exist but retain membership-SUPER_ADMIN and old filename predicates; profile-media policies use a weaker COALESCE claim guard. | Present but semantically stale |
| RC496 | Unique one-accepted-bid-per-ride index absent; three bid RPCs remain `search_path=public`. | Required invariant/path effects absent |
| RC921 / RC922 | Medical status RPC exists but remains `search_path=public, pg_temp`, broad-membership based and without exact assigned-provider/forward-transition semantics. | Present but incompatible |
| RC924 | Restrictive `agreements_confirmed_auth_select` absent; legacy permissive participant policy has wrong self-comparison (`ap.agreement_id=ap.id`). | Required effect absent / existing policy incorrect |

The current policies inventory also shows older generic restrictive Anonymous Auth guards using `COALESCE(..., false)`; these are not substitutes for source-required positive confirmed-identity predicates.

### Financial / commission / payment / MantiGO families

- **RC449A:** all six expected journal-entry columns, `journal_entry_lines.line_number`, and `general_ledger_running_balance_lookup_idx` are absent.
- **RC450:** `post_financial_journal_backend(uuid,jsonb,jsonb)` exists but `search_path=public`, and anon/authenticated/service_role EXECUTE are all false; trigger function exists but is not SECURITY DEFINER and remains on `search_path=public`.
- **RC467:** commission functions exist, but the live bodies rely on membership-derived `is_platform_admin()` / legacy membership checks rather than the source's canonical platform-root contract; `preview_commission_backend` remains `search_path=public`.
- **RC468:** live claim/release/finalize procedures are legacy variants: finalizer has four parameters rather than required five; all use `search_path=public, pg_temp`, anon EXECUTE false/authenticated true/service_role false.
- **RC469:** four shared global callers still invoke the legacy `mnty_can_platform_admin()` helper and keep non-empty paths.
- **RC470:** digital-page provider processor exists but lacks source advisory lock, event/transaction mismatch guard and provider-order guard, and remains `search_path=public, pg_temp`.
- **RC471:** four MantiGO global admin functions remain membership-based and lack the registry-root/empty-path behavior.
- **RC474:** payment-intent function exists but remains `search_path=public, pg_temp`, lacks explicit branch input and branch-mismatch scope guard.
- **RC475:** provider success processor exists but still uses `search_path=public` and lacks the source reconciliation mismatch guard.
- **RC476:** captain earnings RPC still lacks required `gross_amount` / `captain_net_amount` source contract and remains `search_path=public`.
- **RC477:** customer ride RPC serializes bid rows with `to_jsonb(b)` without ACCEPTED-only masking and remains `search_path=public`.
- **RC478:** open-ride RPC lacks the required VERIFIED + AVAILABLE captain checks and remains `search_path=public`.

### Additional positive / partial effects

- **RC113:** custom-role tables, RLS+FORCE, no direct anon/authenticated SELECT/INSERT, two indexes, and three registry-backed admin RPCs are present; NULL-safe membership index remains absent (partial).
- **RC114:** employee/job-position tables with RLS+FORCE, four source indexes and three scoped SECURITY DEFINER employee RPCs with empty search_path/authenticated EXECUTE are present. This is metadata-level proof only.
- **RC115/RC116:** sampled permission/admin RPCs exist with empty path, authenticated-only EXECUTE and registry references in global admin routines. Runtime behavior is not thereby certified.
- **RC451:** exact seven-argument targeted-ad RPC exists with empty search_path and intentional anon/authenticated EXECUTE retained.
- **RC463:** both trigger functions and enabled triggers exist with all public/client EXECUTE denied; one uses empty path, while `assign_default_owner_to_unowned_business()` remains `search_path=public, auth` (partial).

### Corrected roll-up

- 89 source migrations in required set.
- 2 exact full-file SQL matches (RC928, RC929).
- **50 source files** have at least one specifically identified required effect missing or incompatible by direct evidence.
- **37 sources** are not yet resolved to an unambiguous full current source/effect disposition (`89 - 2 - 50`). These include sampled passes, partial effects, stale contracts and historical evidence requiring refresh; 37 is not a count of absent effects.

The preceding 82-source crosswalk remains historical at 2026-11-24. The latest current source/effect report is `docs/audits/PRODUCTION_MIGRATION_SOURCE_EFFECT_RECONCILIATION_20261201.md`; keep all Production release actions blocked pending per-source reconciliation and approved backup/restore/rollback.


## 11. Two further source-specific absences confirmed (2026-12-01)

- `20261126020000_preserve_marketing_service_image_provenance.sql` (SHA `f5297f8d3c7bf96a818ee9f375407696417b50e3`) is a separate forward repair from original RC117 `20261027070000`. The live database lacks both `marketing_services.image_url` and `image_source`, the exact `mnty_default_image_url(text,text,text,text)` function, and all three expected default-image triggers. This is an additional missing source effect; do not merge it into the RC117 original row.
- `20261027090000_rc113_user_membership_business_scope_idempotency.sql` (SHA `b068b3baf786691fcef7c1f2953710aa0f9bd006`) requires `ux_user_memberships_user_business_branch_nullsafe`; the exact index is absent. This is distinct from RC113's earlier custom-role/control-center foundation migration.

### Updated roll-up
- Exact source-to-ledger SQL aliases: **2** (RC928 and RC929).
- Source files with at least one specifically absent or incompatible required effect: **52**.
- Source files not yet fully resolved: **35** (`89 - 2 - 52`). This is not 35 proven absent effects; some have sampled or historical partial evidence.
- The Production ledger remains 317 rows through `20261130214439`; no Production mutation or replay occurred.


## 12. Final 89-source primary classification matrix roll-up (2026-12-01)

The later detailed report contains the completed primary classification count across all 89 manifest entries:

| Primary classification | Count | Source entries |
|---|---:|---|
| Exact full-file SQL match | **2** | RC928 and RC929 |
| Effect proven another way | **5** | RC113 foundation, RC114, RC115, RC116, RC451 |
| At least one required effect absent by direct evidence | **53** | Source-level absences across schema, function, policy, ACL and forward-repair contracts; not every effect in each file is absent |
| Unresolved / partial | **29** | Includes historical PASS/PARTIAL/special evidence, present-but-incompatible implementations and current checks still requiring refresh |
| **Total** | **89** | All files in `scripts/production/verify-production.mjs` |

The three distinct-source count additions beyond the earlier 50-source roll-up are:
- `20261027090000_rc113_user_membership_business_scope_idempotency.sql`: exact NULL-safe membership index absent.
- `20261120193000_rc479_restrict_anonymous_auth_provider_profile_select.sql`: strict `marketing_provider_profiles_confirmed_auth_select` policy absent while anon raw SELECT remains granted.
- `20261126020000_preserve_marketing_service_image_provenance.sql`: both marketing_services image provenance columns, default image helper, and expected triggers absent.

The five alternative-effect proof rows are current metadata/ACL/configuration checks, not end-to-end runtime certification. The 29 unresolved/partial rows are not proven absent effects. Keep the overall task incomplete until the 29 are reconciled with source-specific current evidence and every final classification has a cited read-back.


## 13. Final reconciled primary classifications — supersedes earlier checkpoint totals

The later full 89-row source/effect matrix and read-only evidence add three distinct source-file effect gaps and separate five alternative-effect proofs. The authoritative mutually exclusive primary classifications are:

| Primary status | Count |
|---|---:|
| Exact full-file SQL match | **2** |
| Effect proven another way | **5** |
| At least one required effect absent by direct evidence | **53** |
| Unresolved / partial | **29** |
| **Total required source files** | **89** |

The five alternative-effect rows are RC113 foundation, RC114, RC115, RC116 and RC451. This is physical/configuration proof only, not complete behavioral E2E. The three separate source files that raise the absent-effect count beyond the earlier 50 checkpoint are:
1. `20261027090000_rc113_user_membership_business_scope_idempotency.sql` — NULL-safe membership index absent.
2. `20261120193000_rc479_restrict_anonymous_auth_provider_profile_select.sql` — strict provider-profile confirmed-auth policy absent while anon SELECT remains granted.
3. `20261126020000_preserve_marketing_service_image_provenance.sql` — marketing-services image columns, default-image helper and triggers absent.

This corrects/supersedes the earlier 50/37 and 52/35 checkpoint counts in prior sections. The 29 unresolved/partial rows include present-but-incompatible implementations and older checkpoint evidence requiring fresh, per-source proof; they are not 29 proven absent migrations.


## 14. Current read-back of 20 additional previously unresolved source effects

The 2026-12-01 Production catalog checks and exact source inspection provide an additional 20 source-level absences/incompatible required effects:

| Source | Current evidence | Classification |
|---|---|---|
| RC431 | Digital-page processor lacks source advisory lock, event/transaction mismatch check and provider-order binding; search_path remains public, pg_temp. | Required repair absent |
| RC442 | Atomic approval function exists, but authenticated direct INSERT on approval_actions still succeeds and legacy member-insert policy remains. | Required direct-write revocation absent |
| RC446 | Open MantiGO ride RPC remains search_path=public and lacks source captain-profile-required gate. | Required access gate absent |
| RC444 | CRM manager read policies remain broad membership-based and do not bind each row to requester_business_id/business_id as the source requires. | Business-scoped policy effect absent |
| RC447 | Matrimony profile table/policy exists, but the two required discovery/unlocked-contact RPCs are absent. | Required RPCs absent |
| RC448 | Matrimony lifecycle/unlock RPCs absent; active-pair unique index absent (contact-unlock unique index exists). | Required lifecycle effects absent |
| RC452 | Assigned-provider leads policy absent; CRM manager policy semantics remain broader than tenant/business source scope. | Required policy effects absent |
| RC453 | marketing_campaigns and marketing_campaign_participants tables and expected RPCs absent. | Required effects absent |
| RC525 | digital_page_products_platform_admin_write policy absent. | Required policy absent |
| RC456 | Every expected service_role grant on SMM allowlist/services/orders/events tables is false. RPC-only denials remain; positive allowlist is missing. | Required grants absent |
| RC481 | All source-listed service_role column grants checked across Legal documents, versions, requirements, consents and audit log are false. | Required grants absent |
| RC487 | smm_bootstrap_first_admin() still exists and auth.users bootstrap trigger remains enabled; service_role SELECT on smm_admins missing. | Required removal/grant effects absent |
| RC494 | Settlement writer remains search_path=pg_catalog, public, does not read private.platform_admins; helper remains public, pg_temp; business index absent. | Required registry-root/empty-path/index effects absent |
| RC465 | RLS/FORCE and read-only grants are present, but orders and order-history policies lack required business + exact branch scope. | Required order scope absent |
| RC466 | RLS/FORCE and grants present, but business/branch/warehouse/inventory policies lack source business/branch scope and canonical platform-root check. | Required scope policies absent |
| RC102 | Authenticated INSERT/UPDATE/DELETE on marketing_provider_services are all false. | Required owner write grants absent |
| RC103 | Status RPC exists but checks business only; no exact membership branch equality and owner/admin are not limited to fully unscoped membership. | Required branch-scope effect absent |
| RC104 | Live create_order_backend lacks customer/business/branch idempotency-key replay conflict check and IDEMPOTENCY_KEY_CONFLICT. | Required idempotency effect absent |
| RC105 | Live create_order_backend lacks the source auth.role() = service_role exception even though its ACL is service_role-only. | Required service-role actor bridge absent |
| RC106 | Live update_order_status_backend similarly lacks the source service-role actor bridge. | Required service-role actor bridge absent |

**RC464B** is not counted absent: it is explicitly read-only and produces no durable schema object. Current preflight counts (3 permissive orders SELECT policies and 2 history SELECT policies) match the source predicates, but this does not prove that its preflight was executed; execution remains unresolved.

### Current classification roll-up — 2026-12-01

| Primary category | Count |
|---|---:|
| Exact full-file SQL match | **2** |
| Effect proven another way | **6** |
| At least one required source effect absent by evidence | **73** |
| Unresolved / partial | **8** |
| **Total** | **89** |

The six positive effect proofs are RC113 foundation, RC114, RC115, RC116, RC451 and the Qadam seed data effect below. The eight remaining unresolved/partial sources are RC440, RC441, RC449, RC463, RC464B, RC495, RC921 and RC922. Presence of some functions/policies does not certify these source contracts; no one is being labeled absent solely due to an ID mismatch.

## 15. Fresh Qadam seed data effect read-back

A current aggregate-only SELECT for the source key `MNTY-HOMEWARES-QADAM-ALSAAD` confirms: business present and ACTIVE; active OWNER membership; active main branch; 15 active catalog items; 12 active price rows. This proves the requested seed effect another way even though the original source version ID is absent. No user identifier or product/customer row payload was selected.


## 16. Final source/effect refresh for the last five incompatible migrations

A fresh comparison of the complete RC441/RC449/RC495/RC921/RC922 source contracts against current Production confirms specific missing requirements:

- **RC441:** live `mnty_can_platform_admin()` still delegates to broad `mnty_can('admin',NULL,NULL,NULL)`, not a MNTY-PLATFORM SUPER_ADMIN with explicit `scope=PLATFORM` and `full_control=true`; search_path remains `public, pg_temp`. Four MantiGO global callers remain `search_path=public` and do not carry the source helper.
- **RC449:** same scoped-platform helper and empty-path caller changes are absent from the current live definitions.
- **RC495:** all five named Storage policies exist, but platform-brand policies still use legacy SUPER_ADMIN membership and old filename matching; provider-media policies still use COALESCE anonymous-claim handling instead of the source's explicit confirmed-Auth test.
- **RC921:** current medical status RPC remains `search_path=public, pg_temp`; assigned provider / owner-profile match and forward-only transition matrix markers are absent.
- **RC922:** current medical RPC contains a partial tenant-wide SERVICE_PROVIDER NULL-business check, but does not check same-user active provider-profile ownership and does not implement the complete forward-only state matrix.

Three entries remain unresolved/partial:
- RC440: a dynamic DO block whose effect must be attributed to the set of functions that qualified at historical execution time; current live catalog includes 30 exposed SECURITY DEFINER functions with bare `search_path=public` and 17 exposed functions with `public, pg_temp`, but later function creation/changes make historical attribution uncertain.
- RC463: one trigger function meets empty search_path while the other remains `public, auth`; ACL/trigger hardening is otherwise present.
- RC464B: preflight-only, no durable artifact. Its current policy-count predicates pass, but execution itself is not proven.

### Final mutually exclusive classification

| Primary category | Count |
|---|---:|
| Exact full-file SQL match | **2** |
| Effect proven another way | **6** |
| At least one required source effect absent/incompatible by direct evidence | **78** |
| Unresolved / partial | **3** |
| **Total** | **89** |

The six alternate-effect proofs are RC113 foundation, RC114, RC115, RC116, RC451 and Qadam seed data. The three unresolved/partial sources are RC440, RC463 and RC464B. The 78 effect-absence classifications do not mean that every object or every statement of each migration is missing; they mean at least one required source effect has not been observed or is incompatible. No Production mutation occurred.
