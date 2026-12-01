# SESSION 5 HANDOFF — Catalog Production Readiness

**Checked:** 2026-12-01 (Africa/Cairo)  
**Repository:** `islamnagy2022-eng/MantiqatiX`  
**Source PR:** [#1234](https://github.com/islamnagy2022-eng/MantiqatiX/pull/1234)  
**PR branch reviewed:** `fix/catalog-api-business-branch-scope-20261130`  
**Tested PR head:** `9f45c6141136a675857cb42126a900d5ef4bc909`  
**This handoff branch:** `docs/session5-handoff-20261201` (documentation-only; separate from PR #1234 and main)

## Current result

**Production catalog readiness: 50/100 — NOT READY FOR PRODUCTION.**

The earlier 65% estimate was not reused. The score is a weighted release-gate assessment, not a count of completed tasks:

| Gate | Weight | Earned | Evidence / reason |
|---|---:|---:|---|
| PR source and automated code validation | 20 | 20 | The current PR head's returned GitHub Actions workflow runs completed successfully; Pages validation and deployed-origin redirect regression passed. |
| Catalog authorization and branch-scope regression coverage | 20 | 20 | Shared authorization behavior tests and the API branch-scope validator are in the PR; current Primary Catalog workflow passed the corresponding validation steps. |
| Build and browser regression | 15 | 10 | Build, TypeScript, isolated employee-RBAC PostgreSQL, and professional-dashboard browser E2E passed. The live owner/staff/customer catalog journey on populated data is not covered by that result. |
| Populated DEMO owner/staff/customer acceptance | 15 | 0 | Read-only DEMO counts: businesses 0, branches 0, memberships 0, catalog items 0, prices 0, orders 0. Realistic role-based smoke test cannot be performed on an empty fixture. |
| Full source-to-Production migration/effect reconciliation | 15 | 0 | 89 source IDs; exact ID matches 0; 2 exact full-file SQL aliases (RC928/RC929); 87 full-file comparisons unmatched. The unmatched comparisons do not prove absent effects; a per-migration effect/alias matrix is still required. |
| Production platform-root and catalog RPC prerequisites | 10 | 0 | Live Production read-back shows RC464/RC484 helper contracts are not installed; RC485/RC486 prerequisites fail; RC923/RC925 strict RPC contracts are not met. |
| Encrypted backup, restore rehearsal, rollback and measured RPO/RTO | 5 | 0 | No current, completed evidence package for these release gates was established in this session. |
| Explicit release approval and controlled Production release | 5 | 0 | No action-specific approval was given. This gate is intentionally not performed. |
| **Total** | **100** | **50** | **Not production-ready.** |

## Handoffs and repository state

- `SESSION2_HANDOFF.md` exists on the PR branch and was read. It records incomplete reconciliation, a reported 317-row Production ledger through `20261130214439`, 89 source IDs, two exact aliases, and 87 unmatched full-file comparisons. It explicitly says no individual source migrations were reviewed in that session.
- `SESSION1_HANDOFF.md`, `SESSION3_HANDOFF.md`, and `SESSION4_HANDOFF.md` were not found at the repository root on `main` or the PR branch.
- PR #1234 is returned by the GitHub open-PR search and is not merged. Its release disposition says keep it open and unmerged until live role-based DEMO smoke tests and Production migration/backup/rollback gates are cleared.
- PR branch comparison against `main`: 98 commits ahead, 0 behind.
- No separate review submission was returned for PR #1234.

## Completed with evidence

1. **Source and CI:** Tested PR head `9f45c6141136a675857cb42126a900d5ef4bc909`. The Primary Catalog Frontend Validation run passed build, employee-RBAC PostgreSQL, and professional-dashboard browser E2E jobs. The Pages workflow's validation and deployed-origin redirect regression passed; its actual deploy job was skipped because the event was a pull request. The combined Vercel status for this head was success.
2. **Authorization source coverage:** PR #1234 separates private staff catalog reads from public customer reads; requires explicit active CUSTOMER membership for public fallbacks; limits staff order writes to exact business/branch OWNER or SALES scope; and filters public item availability and price disclosure by explicit consent. Shared behavioral tests cover wrong user/tenant/business, branch scope, CUSTOMER eligibility, price visibility, and related cases.
3. **Read-only environment inventory:** Supabase projects were confirmed ACTIVE_HEALTHY. The direct count queries and Production catalog function/index inspections in this session were SELECT-only.
4. **PR topology:** The PR branch is not behind `main`; current validation was inspected against the PR head rather than an earlier report alone.

## Incomplete or blocked

### A. DEMO acceptance

Direct read-only query on `MantiqatiX-DEMO` (`lkijdgqanbqjudiducjt`) returned zero rows in each of:
- `businesses`
- `branches`
- `user_memberships`
- `catalog_items`
- `catalog_item_prices`
- `orders`

Therefore an actual Owner, branch-scoped staff, and Customer test on a realistic business cannot yet pass. A disposable DEMO fixture and separate test identities are required; do not use Production data as a substitute.

### B. Production catalog/platform-root contracts

Direct read-only queries on `MANTIQATIX FINAL` (`moyhiluyhjsujhwlyeuu`) returned:
- Businesses 10; branches 10; memberships 34; catalog items 49; price rows 30; orders 0.
- `private.platform_admins`: RLS enabled, FORCE RLS disabled; owner `postgres`, which has BYPASSRLS; client table SELECT privileges for `anon` and `authenticated` are false.
- `public.is_platform_admin()`: not SECURITY DEFINER, `search_path=public`, and no reference to `private.platform_admins`.
- `public.mnty_can_platform_admin()`: currently `search_path=public, pg_temp`, with no `private.platform_admins` reference.
- The seven RC925 catalog RPCs still have `search_path=public`; strict `(auth.jwt() ->> 'is_anonymous') IS DISTINCT FROM 'false'` checks were not found.
- `catalog_item_prices_item_branch_version_uidx` is absent. The live `upsert_catalog_price_backend` has MAX(version) but no `pg_catalog.pg_advisory_xact_lock` before allocation.
- The live price table currently has 30 rows; the 2026-12-01 addendum reports zero NULL versions, zero NULL prices, and zero duplicate item/branch/version groups. Clean current data does not replace the required lock and unique index.

The ordered source repair requires the platform-root hardening (RC464/RC484), registry-root catalog RPCs (RC485), price serialization and unique index (RC486), followed by RC923 and strict RC925 identity guards. Current RC464/RC484 preflight predicates may pass, but preflight PASS is not an applied migration or a production approval. RC485/RC486/RC923/RC925 live prerequisites remain blocked.

### C. Migration source/effect reconciliation

The 2026-12-01 read-only addendum and fresh ledger inspection report:
- Production migration ledger: 317 rows; latest version `20261130214439`.
- Required immutable source versions: 89; exact source-ID matches: 0.
- Exact full-file statement aliases proven: RC928 and RC929 only.
- 87 source files had no exact whole-file match against a single stored statement.

Important: the 87 unmatched files are **not proof** that their SQL effects are absent. The release needs a source-by-source crosswalk with blob SHA, ledger/alias evidence, object/policy/function/ACL evidence and classification. Do not replay files or invent history rows to close an identity mismatch.

The exact-ID lookup for RC464, RC484, RC485, RC486, RC923, and RC925 returned no rows. Direct object/function inspection independently confirms the relevant prerequisite contracts are not present; an ID mismatch alone is not used as proof of missing effects.

### D. Public contact consent

The current addendum reports 10 published businesses and 0 with audited public-contact consent. Phone/WhatsApp disclosure is therefore expected to remain hidden until each owner provides and records consent. Do not bypass that privacy gate.

### E. Backup and recovery

The repository contains explicit, dated evidence that this gate remains unverified:
- The 2026-11-30 overlay in [PRODUCTION_BACKUP_RESTORE_DRILL_20261124.md](https://github.com/islamnagy2022-eng/MantiqatiX/blob/main/docs/release/PRODUCTION_BACKUP_RESTORE_DRILL_20261124.md) states that no owner-controlled encrypted Production DB/Storage export, Auth/Vault recovery, off-site retrieval, isolated PostgreSQL 17 restore/rollback, or measured RPO/RTO was demonstrated.
- [PASS_1140_1149_BACKUP_RESTORE_CAPABILITY_20261119.md](https://github.com/islamnagy2022-eng/MantiqatiX/blob/main/docs/audits/PASS_1140_1149_BACKUP_RESTORE_CAPABILITY_20261119.md) says no logical export or isolated restore/RPO/RTO measurement was performed; it explicitly marks the gate NOT VERIFIED.
- [PASS_1190_1199_FREE_PLAN_BACKUP_RESTORE_READINESS_20261119.md](https://github.com/islamnagy2022-eng/MantiqatiX/blob/main/docs/audits/PASS_1190_1199_FREE_PLAN_BACKUP_RESTORE_READINESS_20261119.md) specifies that external operator credentials/access are required and that DB, Storage, Auth/Vault and recovery evidence must be handled separately.
- The metadata checkpoint referenced by the 2026-11-30 drill is not a database backup, full schema dump, or restore rehearsal.

A current, owner-controlled encrypted database and Storage backup, Auth/Vault recovery coverage, isolated restore rehearsal, rollback proof, and measured RPO/RTO therefore remain unverified/blocking. Do not infer successful disaster recovery from the presence of a runbook, migration metadata snapshot, or successful disposable CI replay.

## Next work, in priority order

1. Obtain permission and the required test identities to populate a **disposable DEMO-only fixture** (one tenant/business/branch, Owner, branch-scoped staff, Customer, available item and price); run the real catalog and order/WhatsApp journey without using Production rows.
2. Complete the 89-source per-migration effect/alias reconciliation, preserving all existing ledger rows and explicitly documenting every unresolved item.
3. Reproduce the current Production checkpoint in an isolated PostgreSQL 17 disposable environment and run the complete ordered migration replay and adversarial authorization tests there.
4. Complete the encrypted backup, Auth/Vault recovery, restore, rollback, and measured RPO/RTO evidence.
5. Rerun exact-head CI and live DEMO browser/API smoke tests after the fixture and any source-only fixes are ready.
6. Only after every non-production gate is proven, prepare a separate, explicit Production change request. Do not merge, deploy, apply Production migrations, alter Production Edge functions, or alter Production data without action-specific user approval.

## Safety record for this session

- No Production database writes, DDL, migration applications, GRANT/REVOKE changes, Auth/RLS changes, Storage changes, or Production Edge deployments were performed.
- No PR merge or Production deployment was performed.
- Supabase activity in this session was read-only SELECT / metadata inspection.
- The only repository write for this handoff is this new Markdown file on `docs/session5-handoff-20261201`; it does not change `main` or PR #1234.

## Last step completed

Read-only inspection of the Production platform-admin registry, all seven RC925 catalog RPC definitions, price allocator and indexes; confirmed current DEMO and Production record counts; then created this separate documentation branch for continuity.

## Resume instructions

Read this file first, then re-read the current PR #1234 body/head, current Actions/Vercel status, and live read-only DEMO/Production evidence before continuing. Recalculate the score if any evidence changed. Preserve the production stop boundary.
