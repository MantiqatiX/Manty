# SESSION 3 HANDOFF — migration safety and isolated replay

**Current status:** Source audit completed; isolated PostgreSQL 17 replay and RC464/RC484 behavioral checks have passed on the audit branch. The first RC486 two-writer test run exposed a test-only legal-activation fixture issue; the corrected replay is queued. **Production remains unchanged and release remains BLOCKED / NOT CERTIFIED.**  
**Checked:** 2026-12-01  
**Repository:** `islamnagy2022-eng/MantiqatiX`  
**Reviewed PR:** [#1234](https://github.com/islamnagy2022-eng/MantiqatiX/pull/1234)  
**Reviewed source branch:** `fix/catalog-api-business-branch-scope-20261130`  
**Reviewed source head:** `aad1aad427ed397815c49707c2057fd0a585da22`  
**Handoff branch:** `audit/session3-migration-safety-20261201` (created from the reviewed PR head; this handoff does not modify `main` or PR #1234).

## 1. Safety actions and non-actions

- Production project `moyhiluyhjsujhwlyeuu` was queried read-only through Supabase SQL. No DDL, DML, migration, grant, policy, Auth, Storage, Edge Function or ledger change was performed.
- DEMO project `lkijdgqanbqjudiducjt` was queried read-only only. It is a persistent project, not a disposable scratch database. It has existing migration history and catalog tables; its current `catalog_item_prices` table has 0 rows. It was **not** used for replay.
- The local execution container has no `docker` or `psql` executable. No local PostgreSQL replay could be run.
- No Supabase development branch was created. Branch creation can incur charges and requires cost/organization handling; no paid disposable database was provisioned.
- No destructive statement, data deletion, production migration, or Production replay was attempted.

## 2. Production read-only observations

Project: `MANTIQATIX FINAL` / `moyhiluyhjsujhwlyeuu`, PostgreSQL 17.6.

### Platform-root registry and helpers

- `private.platform_admins` exists; `user_id` is UUID and NOT NULL; table owner is `postgres`.
- RLS is enabled, but FORCE RLS is **false**.
- No direct SELECT/INSERT/UPDATE/DELETE privilege was observed for `anon` or `authenticated` on the registry.
- `public.mnty_can_platform_admin()` exists, is SECURITY DEFINER, owner `postgres` (BYPASSRLS), but has `search_path=public, pg_temp`. Its current definition delegates to `public.mnty_can('admin', null, null, null)`; it is not the RC464 registry-only implementation.
- `public.is_platform_admin()` exists but is SECURITY INVOKER with `search_path=public`; its current body grants platform status from ACTIVE `public.user_memberships` rows with role ADMIN or SUPER_ADMIN. It is not the RC484 protected-registry implementation.
- The live policy inventory returned 57 `is_platform_admin()` references across 24 tables.
- RC464 current-shape prerequisites were observed: four named MantiGO SECURITY DEFINER RPCs exist; four additional shared helper callers reference `mnty_can_platform_admin()`; the three named digital-pages/MantiGO policy checks matched. The registry RLS/owner/client-grant preconditions also matched. **This is a read-only preflight assessment, not execution.**

### Catalog price data and privileges

- `public.catalog_item_prices` has 30 rows.
- `version` is BIGINT NOT NULL with default 1; `unit_price` is NOT NULL; `branch_id` is nullable VARCHAR.
- Current data: 0 NULL versions, 0 NULL prices, 0 NULL branch IDs, 0 empty-string branch IDs, and 0 duplicate `(catalog_item_id, coalesce(branch_id,''), version)` groups.
- Existing indexes include the primary-key unique index on `id` and ordinary lookup indexes. The required expression-based unique index `catalog_item_prices_item_branch_version_uidx` is absent.
- Current `upsert_catalog_price_backend` has `search_path=public`; no `pg_advisory_xact_lock` occurs in its definition. A read-only position check returned lock position 0 (not found) and MAX(version) position 1812.
- Direct table privileges for anon/authenticated were false for SELECT/INSERT/UPDATE/DELETE; service_role INSERT/UPDATE were also false. Runtime writes are expected through privileged RPCs, so EXECUTE grants on those RPCs remain important.
- All seven catalog RPCs currently are SECURITY DEFINER, `search_path=public`, anon EXECUTE false, authenticated EXECUTE true. service_role EXECUTE is true for exactly three current functions: `upsert_catalog_item_backend`, `upsert_catalog_price_backend`, and `upsert_catalog_settings_backend`; false for the other four. This existing ACL must be explicitly understood and tested after replacement; do not assume CREATE OR REPLACE removes it.

### Migration ledger

- Fresh Production migration inventory returned 317 rows through `20261130214439` (`rc929_orders_confirmed_auth_claim_guard`).
- Exact version IDs for the six requested files were not present: RC464 `20261113214500`; RC484 `20261119040000`; RC485 `20261120200000`; RC486 `20261120210000`; RC923 `20261124121348`; RC925 `20261124150000`.
- Missing source IDs alone do **not** prove every physical effect is absent. For the scoped items above, concrete live definition/index/registry-state checks independently show several required contracts are currently missing or incompatible.
- The updated Production reconciliation addendum reviewed in PR #1234 reports 317 ledger rows, 89 required source IDs, 0 exact ID intersections and exact full-statement aliases only for RC928/RC929 among the latest catalog sources. This remains a wider history/effect reconciliation issue; do not repair it by fabricating ledger rows or replaying aliases.

## 3. Migration-by-migration source and preflight assessment

| Migration | Source contract and dependencies | Current live assessment |
|---|---|---|
| **RC464** `20261113214500` | One transaction. Requires the protected registry, RLS, no anon/auth client table privileges, helper owner equal to registry owner with BYPASSRLS, four expected MantiGO SECURITY DEFINER RPCs, four expected shared-helper callers, and named RLS policy predicates. Replaces `mnty_can_platform_admin()` with a registry-only SECURITY DEFINER function and empty search_path; enables FORCE RLS and tightens four MantiGO RPCs/callers. | The read-only observations satisfy the listed preflight shape (including four RPCs, four callers, registry owner/RLS/grants and named policies). Current helper body is membership-derived and search_path is non-empty; that is the defect the migration is intended to replace. Preflight not executed. |
| **RC484** `20261119040000` | Requires registry present with RLS, UUID `user_id`, no anon/auth table privileges, existing `is_platform_admin()` owned by registry owner with BYPASSRLS, and at least 57 matching policies across 24 tables. Then enables FORCE RLS and replaces helper with registry-only SECURITY DEFINER + empty search_path; revokes PUBLIC/anon/service_role EXECUTE and grants authenticated EXECUTE. | Live registry, UUID, client privileges, owner/BYPASS role, helper existence and 57/24 counts match preflight conditions. Current helper is INVOKER and membership-derived, with search_path public. RC484 is needed to replace this behavior; migration not executed. |
| **RC485** `20261120200000` | Depends on RC484's registry-backed `is_platform_admin()` SECURITY DEFINER helper with empty search_path. Replaces seven catalog RPC definitions while retaining tenant-local role/business/branch checks and empty search_path. | Current helper does not meet RC485's preflight (it does not reference `private.platform_admins`, is not SECURITY DEFINER, and has non-empty search_path). Current RPCs also remain on `search_path=public`. RC485 preflight should be treated as FAIL until RC484 has been applied and verified. |
| **RC486** `20261120210000` | Depends on RC485's price RPC. Preflight fails on duplicate item/branch/version groups or NULL versions. Creates unique expression index over `catalog_item_id, coalesce(branch_id,''), version`; takes transaction-scoped advisory lock for the item/branch key **before** reading `MAX(version)`; inserts the next version. | Current data passes the duplicate/NULL preflight (30 rows; zero conflicts). Required unique index and lock are absent. Source correctly coalesces NULL branch IDs in both lock key and unique index, matching the RPC's `coalesce(branch_id,'')` scope. Existing empty branch IDs are also zero. Migration not executed. |
| **RC923** `20261124121348` | Depends on registry-backed helper, RC485's three target RPCs with SECURITY DEFINER/empty search_path/registry-helper checks, expected ACLs, and RC486's advisory lock in the price RPC. Replaces only three RPCs with explicit-anonymous-session denial. | Preflight is currently blocked: helper is still membership-derived; target RPCs have `search_path=public`; price RPC has no advisory lock. RC923's `coalesce(is_anonymous,'false')='true'` check rejects explicit Anonymous Auth sessions but **does not reject a missing claim**. It is not a substitute for RC925. |
| **RC925** `20261124150000` | Depends on RC484 registry FORCE RLS + SECURITY DEFINER + empty-search-path helper, all seven RC485 RPC signatures with expected SECURITY DEFINER/empty-search_path/ACL contract, and RC486 lock-before-MAX. Replaces exactly seven RPCs with `auth.uid() IS NULL OR (auth.jwt()->>'is_anonymous') IS DISTINCT FROM 'false'`, denying NULL/missing/true claims and accepting only explicit false. | Preflight is currently blocked: registry FORCE RLS is false; `is_platform_admin()` is INVOKER/public-path; all seven RPCs have public search_path; price lock is absent. Source integration covers missing claim rejection for all seven and explicit-false compatibility, but has not been run here. |

### Important sequencing note

The requested six are not a safe six-file cherry-pick. The checked-in release chain requires all 89 timestamp-ordered release migrations, with intermediate dependencies. RC464 is followed immediately by RC464B (a read-only orders-policy preflight) and RC465; later migrations include RC469/RC471 and RC482/RC483 before RC484. RC479 has a later forward-repair timestamp after RC484. RC485 and RC486 follow RC484; RC923 is after RC921/RC922; RC924 is between RC923 and RC925. Use immutable migration timestamps and the checked-in 89-version manifest; do not sort by RC number or skip intervening files.

## 4. Tests and replay evidence reviewed

Source files reviewed:
- The six requested migration SQL files.
- `scripts/validate-rc486-catalog-price-version-serialization.mjs` and `supabase/tests/rc486_catalog_price_version_serialization_integration.sql`.
- `scripts/validate-rc485-catalog-rpc-registry-root.mjs` and `supabase/tests/rc485_catalog_rpc_registry_root_integration.sql`.
- `scripts/validate-rc925-catalog-rpc-missing-claim-guard.mjs` and `supabase/tests/rc925_catalog_rpc_missing_anonymous_claim_integration.sql`.
- `scripts/validate-production-migration-chain-gate.mjs`, `scripts/production/verify-production.mjs`, the forward replay workflow, and the current reconciliation manifest.

What these artifacts establish:
- RC486's source validator asserts stable signature, transaction-scoped lock-before-MAX, duplicate preflight, NULL-version preflight and null-safe unique index expression.
- RC486 integration SQL verifies presence/shape of function and expression index. It is structural; it does not create competing sessions or prove a real concurrent race test.
- RC485/RC923 integration SQL verifies seven RPC contracts and explicit `is_anonymous=true` denial.
- RC925 integration SQL verifies missing claim denial for all seven RPCs and that explicit false passes the identity guard before later validation.
- The replay workflow is designed to start a local isolated Supabase container, restore a schema-only checkpoint plus disposable synthetic prerequisites/overlays, replay subsequent migrations chronologically, run these integration tests, and stop the container.

What was **not** verified:
- No source validator or integration SQL was executed in this session.
- No PostgreSQL replay was run on the exact current PR head.
- No two-session RC486 contention test was run.
- The available reconciliation manifest describes an older disposable replay from a 283-row checkpoint (run 46349011402), not the current 317-row Production inventory; it is not current-checkpoint replay or a backup/restore rehearsal.
- PR #1234's current exact-head workflows include successful frontend/module validation, but no exact-head forward migration replay was found among the inspected run results. Frontend success is not migration evidence.

## 5. Safe next actions before any Production approval

1. Keep Production unchanged. Do not apply any of the six migrations directly, and do not run RC923/RC925 before their stated preconditions pass.
2. Resolve and preserve source/ledger identity mapping for all required versions using exact stored statement comparison and physical object/function/policy/ACL evidence. Do not infer effect absence solely from missing IDs.
3. Capture a fresh Production schema checkpoint and data precondition aggregates without exporting secrets or business data into an unprotected artifact. Keep the checkpoint clearly dated and immutable.
4. Run the **entire 89-migration timestamp-ordered chain** from that exact checkpoint in a newly provisioned, unmistakably disposable PostgreSQL 17/Supabase instance. Verify the target database URL is localhost/private before replay; never reuse DEMO or Production.
5. Require the migration workflow's strict gate and the RC464/RC484/RC485/RC486/RC923/RC925 validators/integration tests to pass on the exact candidate commit. Add an actual RC486 two-session concurrent price-write test that proves unique monotonically increasing versions for the same item/branch and independent serialization for different keys. Also test NULL branch and empty-string branch normalization.
6. After replay, inspect the seven RPC ACLs, including service_role EXECUTE, and explicitly compare before/after grants; test anon, anonymous Auth, missing/null `is_anonymous`, explicit false, tenant OWNER/ADMIN/MANAGER, inactive/tenant-scoped SUPER_ADMIN and registry-listed platform admin cases.
7. Only after the disposable replay succeeds: obtain a verified database + Storage backup, perform an isolated restore rehearsal with measured RPO/RTO, prepare rollback/forward-repair steps and lock/maintenance window (RC486 creates a unique index inside a transaction), then require explicit release approval. Deploy DB and matching Edge/function bundles as a coordinated release; verify deployed-origin behavior afterward.

**Release disposition:** BLOCKED / NOT CERTIFIED. No production changes or migration executions were performed in Session 3.


## 6. Follow-up against the latest PR head

After the initial review, PR #1234 advanced from `aad1aad427ed397815c49707c2057fd0a585da22` to `428e6bf4e34612283301e435c8deb38d017eb8d5`. A commit comparison shows only two documentation files changed after the reviewed source snapshot:
- `SESSION2_HANDOFF.md`
- `docs/audits/PRODUCTION_MIGRATION_SOURCE_EFFECT_RECONCILIATION_20261201.md`

No migration SQL file changed in that two-commit advance, so the source migration assessment above remains applicable to the latest PR head. The added reconciliation report independently classifies the six requested effects as absent by direct live effect evidence and records source blob SHAs:

| Migration | Source blob SHA |
|---|---|
| RC464 | `0c2fcb49edcc37f1a24bb3b37ecf87957d8440fa` |
| RC484 | `b98f8c2cefa3f3f669c41e4d09a0bce74a3fa915` |
| RC485 | `20655fa589acf689c470bfe89eca2db8a1000d48` |
| RC486 | `ef5a8e98991fdd64dd9907e20f5cef5e876f69c6` |
| RC923 | `447a19ddf46492dcfdc6c458dbeda6b8d44c8fe2` |
| RC925 | `603e6f3a43f2cd4e63f644ddc9390e90649e2b40` |

The source/effect report also confirms 89/89 source files fetched and compared to individual stored ledger statements, with only two full-statement matches (RC928/RC929). It leaves the other 81 source migrations unresolved, correctly avoiding the inference that a failed complete-file match proves an absent effect. Reference: `docs/audits/PRODUCTION_MIGRATION_SOURCE_EFFECT_RECONCILIATION_20261201.md`.

## 7. Handoff state after update

- Latest observed PR head: `428e6bf4e34612283301e435c8deb38d017eb8d5`.
- Reviewed migration source snapshot: `aad1aad427ed397815c49707c2057fd0a585da22`; in-scope migration SQL files were unchanged in the two later PR commits.
- This handoff remains on `audit/session3-migration-safety-20261201`, separate from `main` and PR #1234.
- Release disposition remains **BLOCKED / NOT CERTIFIED**. No migration was run in Session 3.


## 8. Execution evidence added after the initial source audit

This section supersedes the earlier "not run in this session" statements where they conflict. It does **not** supersede the Production read-only findings or authorize a Production migration.

### Isolated replay results

All CI runs below used throwaway PostgreSQL 17/Supabase containers and were stopped after their jobs. None connected to the Production or DEMO projects.

| Workflow run | Result | What it proves |
|---|---|---|
| [46567089075 — Session 3 Disposable Migration Replay](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46567089075) | **SUCCESS** | Restored the checked-in schema-only checkpoint, applied 133 later migrations in timestamp order, and passed the target RC485/RC923, RC925, and RC486 integration checks. |
| [46567112421 — Session 3 RC464 and RC484 PostgreSQL 17 Parity](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46567112421) | **SUCCESS** | Both independent PostgreSQL 17 jobs passed: RC464 baseline/application/shared-helper caller behavior and RC484 registry-backed helper, RLS, 57-policy and tenant-vs-platform behavioral checks. |
| [46567393105 — Session 3 Disposable Migration Replay](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46567393105) | **FAILURE — fixture setup only** | Replayed 133 migrations and passed RC485/RC923, RC925 and RC486 structural integration. The added concurrency script then stopped when its synthetic business was inserted ACTIVE without a legal owner. The price writers were not started. |

The successful full-replay log explicitly records:
- `FORWARD_MIGRATIONS_APPLIED=133`
- `RC485/RC923 registry-root, FORCE RLS and anonymous-session denial: PASS (7 functions)`
- `RC925 confirmed-user and missing-claim boundaries verified across all seven catalog RPCs: PASS`
- `RC486 catalog price version lock + unique index contract: PASS`
- `SESSION3_TARGET_MIGRATION_INTEGRATIONS=PASS`

The 133-migration result starts from the schema checkpoint in the repository baseline, whose manifest identifies a **283-row ledger checkpoint dated 2026-10-08 (version 20261008222845)**. This is not the latest Production ledger inventory previously reported as 317 rows through 2026-11-30. Therefore the result proves that the checked-in 133-migration chain is replayable from that older schema checkpoint, not that the exact current Production checkpoint has been replayed or restored.

### Separate RC464 / RC484 behavioral checks

- RC464 source validator passed; the disposable baseline reproduced the prior global-helper state, RC464 was applied, and MantiGO global RPC plus four shared-helper caller behavior tests passed on PostgreSQL 17.
- RC484 source validator passed; its disposable fixture passed setup, migration application, and the behavior check covering 57 policies across 24 tables, registry owner/BYPASSRLS parity, FORCE RLS, client denial, service-role registry access, tenant-local access, and registered platform-root access.
- The successful combined run is [46567112421](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46567112421).

### Test-harness corrections

- The first replay attempt broadened the production replay workflow's push filter to include the audit branch. The Production chain gate correctly rejected that change because production replay is restricted to main pushes and PRs. The original workflow was restored; its contents were later verified byte-for-byte identical between `main` and this audit branch. The separate Session 3 workflow is scoped only to `audit/session3-migration-safety-20261201`.
- The initial disposable replay applied all 133 migrations but then failed in an unrelated RC464 extra caller test because that test expected the RC449 MantiGO fixture. This was a test-order/fixture failure after replay, not a migration SQL error. RC464 and RC484 were moved into their own self-contained PostgreSQL 17 parity workflow, which passed. The migration replay workflow was narrowed to the chain's target integrations.
- A dedicated `scripts/test-rc486-price-version-concurrency.sh` was added. It is localhost-only, seeds synthetic identities/business/item/branch data in the disposable replay DB, holds the exact item/branch advisory key while two authenticated writers queue, verifies they both waited on that same lock, checks they receive different price versions, and asserts that NULL and empty branch keys collide under the expression unique index. Its run is the still-running 46567393105 above.

### Current source/PR alignment

- PR #1234 remains **OPEN / NOT MERGED**.
- Latest PR head observed: `a46ca30aa363808593084504cf8dfa9573e49b9a`; base: `dc9bcf05658692f17a65e614d6cc27c883a1e78a`.
- Comparing the PR head with the source snapshot used for this audit (`aad1aad427ed397815c49707c2057fd0a585da22`) shows only documentation changes: `SESSION2_HANDOFF.md` and migration reconciliation reports. No in-scope migration SQL changed in that advance.
- The session branch remains isolated from `main` and PR #1234. Latest branch commit at this handoff update is recorded by GitHub on `audit/session3-migration-safety-20261201`.
- The six migration source assessments remain valid for the observed PR source snapshot; the PR head itself still requires the project's normal review and release approvals.

## 9. Current disposition and remaining release blockers

**Migration-source and disposable-chain status:** substantially verified. All six source-contract validators passed, 133 ordered migrations replayed successfully from the checked-in historical schema checkpoint, RC464/RC484 behavioral checks passed, and RC485/RC923, RC925 and RC486 structural integration checks passed. The first RC486 concurrent-writer attempt failed before either writer ran due to the legal activation guard; the corrected fixture is being tested by run 46569267812.

**Production release status: BLOCKED / NOT CERTIFIED.** This session did not modify Production, DEMO, the migration ledger, live grants, RLS policies, Auth configuration, Edge Functions, or Storage. The disposable historical checkpoint is not the current 317-row Production state. The broader 89-source-to-ledger reconciliation remains unresolved for 81 migrations and must not be repaired by fabricating ledger rows or blindly replaying aliases. A fresh protected Production checkpoint and data-precondition capture, exact current-state disposable replay/restore rehearsal, complete reconciliation, backup/rollback approval, and explicit release authorization are still required before any Production execution.

**Next action:** inspect CI run 46569267812, verify the business remains INACTIVE in its synthetic fixture, confirm both writers actually queue on the shared advisory key, and record the result and immutable commit evidence here. Do not merge PR #1234 or run Production migrations as part of this audit.


### 2026-12-01 current Production ledger recheck

A fresh read-only query against the Production project's `supabase_migrations.schema_migrations` returned **317 rows** and latest version **20261130214439**. The replay checkpoint remains the older 283-row / 20261008222845 snapshot; no claim of current-ledger replay or live migration application is made.


## 10. RC486 concurrency-fixture correction and rerun

The first run containing the two-writer RC486 regression, [46567393105](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46567393105), completed with **failure in the test fixture before either price writer ran**. The failure was `LEGAL_BUSINESS_OWNER_REQUIRED` while inserting the synthetic test business as `ACTIVE`. The migration replay and RC485/RC923, RC925 and RC486 structural integrations had all passed earlier in that same job; the exact failure occurred at the start of `RC486_PRICE_VERSION_CONCURRENCY`.

Read-only inspection of the Production trigger definition confirmed that a business cannot be inserted/transitioned to `ACTIVE` unless an active `OWNER`/`BUSINESS_OWNER` membership is present and the legal activation requirements pass. The RC486 concurrency case does not need an active business; it only needs a synthetic business row, catalog item, owner membership, and the price RPC. The fixture now creates the synthetic business as `INACTIVE` and leaves the legal activation trigger enabled. No legal consent or approval is fabricated, and no trigger is bypassed.

- Updated fixture commit: `33cb3f24aee1e73576e3a38a625ef14e8633bde5`.
- Updated workflow path filter so a change to the RC486 concurrency test itself triggers the replay: `6ee80c9469c080d7bcc962ade76dc939437f2fbd`.
- New run [46569267812 — Session 3 Disposable Migration Replay](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46569267812) was queued on that workflow commit. Its final status and RC486 concurrency output must be recorded before calling the two-writer test passed.

**Current disposition remains BLOCKED / NOT CERTIFIED for Production.** The 133-migration replay from the older schema-only checkpoint and RC464/RC484 PostgreSQL 17 parity runs remain successful historical evidence; neither they nor a successful RC486 race test would constitute a replay from the current 317-row Production checkpoint or an approval to deploy.


## 11. Final read-only Production state recheck

A fresh, read-only SQL check against the Production project after the disposable CI runs returned:
- Migration ledger remains **317 rows**, latest version **20261130214439**.
- `private.platform_admins`: RLS enabled, FORCE RLS **false**.
- `public.is_platform_admin()`: SECURITY INVOKER, `search_path=public`, body does not reference `private.platform_admins`.
- `public.upsert_catalog_price_backend(...)`: `search_path=public`, no `pg_advisory_xact_lock`.
- `public.catalog_item_prices_item_branch_version_uidx`: absent.

This confirms the test runs did not alter Production and that the specific RC484/RC486 Production contracts remain unapplied. It also confirms why the successful historical-checkpoint replay is not a Production release certificate.


## 12. Final ACL coverage added; current replay queue

A disposable SQL integration test, `supabase/tests/rc485_catalog_rpc_service_role_acl_integration.sql`, was added and wired into the Session 3 replay workflow. It verifies all seven exact catalog RPC signatures after replay:
- `authenticated`: EXECUTE on **7/7**.
- `anon`: EXECUTE on **0/7**.
- `service_role`: EXECUTE on **3/7**, exactly `upsert_catalog_item_backend`, `upsert_catalog_price_backend`, and `upsert_catalog_settings_backend`; the other four must remain denied.

A fresh read-only Production query verified the same 7/7, 0/7, 3/7 privilege matrix and confirmed that each signature in the new test resolves. The check is intentionally read-only against Production; the integration file itself runs only against the disposable replay database.

- ACL test commit: `ad4f45566e509855c08c9487591e16f0e99397a3`.
- Workflow wiring commit: `558be697f5845d11ae68733efa21d680795b64e3`.
- Final isolated concurrency-group commit: `a8e5432b14cf6e97e58424007f30769b940a9a09`.
- Latest final replay run: [46569711000](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46569711000), status **QUEUED** at last check. It includes the inactive synthetic business fixture, corrected SQL dollar quoting, strict localhost host check, all seven ACL assertions, and RC486 two-writer contention test.

Do not mark the ACL test or RC486 concurrency test passed until run 46569711000 completes and its logs show the explicit PASS markers. All earlier successful replay and RC464/RC484 evidence remains valid for the older checkpoint described above.


## 13. 2026-12-01 latest PR and CI queue recheck

A fresh GitHub API read after the previous handoff update confirms:

- PR #1234 is **OPEN / NOT MERGED**, mergeable, base `main` at `dc9bcf05658692f17a65e614d6cc27c883a1e78a`, current head `eeda2f434040872ce37f05d939dbd4146c732f22`.
- Comparing the current PR head against the Session 3 source-audit snapshot `aad1aad427ed397815c49707c2057fd0a585da22` reports 56 commits ahead and 16 changed paths. The returned changed-path list contains no `supabase/migrations/**` file; the migration source contracts reviewed in this session were not changed in that PR advance.
- The checked-in `.github/workflows/forward-migration-chain-replay.yml` has the same blob SHA on `main` and this audit branch: `719c54cca949b988517e26b646a255089d9919b8`. Its workflow includes a `pull_request` trigger and its replay job creates a local isolated Supabase/PostgreSQL instance; it is not a Production migration execution. The separate Session 3 replay workflow remains scoped only to the audit branch.
- The current PR head has 45 check runs observed: **43 queued**, **1 in progress**, and **1 skipped**. The in-progress `professional_dashboard_browser_e2e` job successfully completed its local production-preview build step; Playwright/Chromium installation was still in progress and the browser assertions had not started at the time of inspection. The employee RBAC PostgreSQL job and other queued validations are not yet results.
- The commit status context `Vercel` is **failure** with the explicit description `Deployment rate limited — retry in 24 hours.` This is a Vercel deployment-rate-limit status, not evidence of a source build failure. Nevertheless, a fresh Preview deployment is not verified for this exact PR head, and the previously embedded PR-body claim of a READY preview / head `9f45c6141136a675857cb42126a900d5ef4bc909` is stale relative to current API head `eeda2f434040872ce37f05d939dbd4146c732f22`.
- The PR-triggered forward-chain replay run [46570263115](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46570263115) was **QUEUED**; both of its jobs, `replay-forward-chain` and `medical-appointment-status-state-machines`, were queued. Do not describe it as a replay pass.
- The Session 3 final ACL + RC486 concurrency replay [46569711000](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46569711000) remained **QUEUED** on head `a8e5432b14cf6e97e58424007f30769b940a9a09`; its job had not started, so neither the new seven-RPC ACL integration nor the real two-writer concurrency test is certified yet.
- The audit branch head at this recheck was `3edf6959c40d476d007c946e967d18230d96e81f`. This handoff update is appended on the same audit branch only.

**Release and merge disposition:** keep PR #1234 open and unmerged. The queued replay/browser/RBAC checks, Vercel rate limit, lack of populated DEMO owner/staff/customer smoke evidence, incomplete 81-entry migration source/ledger reconciliation, older 283-row replay checkpoint versus the 317-row Production ledger, and missing current-state backup/restore rehearsal remain independent blockers. The Production database, DEMO database, and `main` branch were not modified by this recheck. Do not weaken or skip required checks to make the PR green.


## 14. Handoff document commit/read-back

The Section 13 evidence was committed on the audit branch, then its PR replay URL typo was corrected. The resulting documentation commit is `99e37c13f266dcc165d040a5b45510d12070bee3`. A fresh read-back confirmed Section 13 is present and both CI runs remain queued; this documentation-only update does not trigger or alter either test workflow. No Production, DEMO, `main`, or PR #1234 source changes were made by this handoff update.


## 15. RC485 ACL replay failure diagnosis and isolated fixture correction

The final replay [46569711000](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46569711000) completed with **failure at the ACL integration step**, after all earlier migration work in that job had succeeded:

- All six migration-source validators passed.
- The historical 283-row schema-only checkpoint was restored.
- All **133** later timestamp-ordered migrations applied successfully.
- RC485/RC923 registry-root/FORCE-RLS/anonymous-session integration passed for seven functions.
- RC925 confirmed-identity and missing-claim integration passed across all seven functions.
- The new service-role ACL integration stopped on the first mismatch: `adjust_catalog_stock_backend(...)` had effective `service_role EXECUTE=true` in the disposable local instance, while Production's observed ACL is false. The script stopped before the RC486 structural/concurrency tests, so no RC486 writer-race result is certified from this run.

### Root cause and evidence

A fresh, strictly read-only Production query inspected `pg_proc.proacl`, expanded ACL entries, and effective privileges for all seven catalog RPC signatures. It confirmed:
- `authenticated`: EXECUTE **7/7**.
- `anon`: EXECUTE **0/7**.
- `service_role`: EXECUTE **3/7**, only item, price, and settings upserts.
- For `adjust_catalog_stock_backend`, Production ACL is `{postgres=X/postgres,authenticated=X/postgres}`; service_role has no effective EXECUTE.
  
The checked-in RC485, RC923, and RC925 function replacement sources do not contain GRANT/REVOKE statements for these ACLs. RC107's original adjust-stock migration explicitly revokes from PUBLIC and anon and grants authenticated, but does not explicitly revoke service_role. The isolated local Supabase role/ACL state therefore differed from the inspected Production state for this RPC; this is a test-fixture parity mismatch, not evidence that RC485 changed the Production ACL. Production's ledger and catalog were not changed.

### Correction committed on the audit branch only

Added `supabase/tests/baselines/production_live_catalog_rpc_service_role_acl_overlay_fixture.sql`. It:
- Preflights the four exact signatures for which Production denies service_role.
- Revokes service_role only from those four functions inside the disposable replay database.
- Verifies those four remain executable by authenticated, denied to anon, and denied to service_role.
- Leaves the three Production-approved service_role RPC grants intact.
- Explicitly documents that this fixture must never run against Production or DEMO.

Updated `.github/workflows/session3-migration-replay.yml` to apply this overlay immediately before `20261120200000_rc485_catalog_rpc_registry_root.sql`, then allow RC485/RC923/RC925 to replace the functions and let the post-replay integration assert that the effective Production ACL matrix was preserved. The workflow path filter now includes the overlay file so future edits trigger a replay.

- Overlay fixture commit: `4e40613036fa679f1d9a93478ab05c1f798d0bde`.
- Workflow correction commit: `10d80b3b6596596566669c22c34f031731fc745b`.
- Corrected isolated replay: [46574229947](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46574229947), **QUEUED** at last read; its job had not started. Do not call the ACL or concurrency tests passed until its log has the expected PASS markers.

### Independent PR forward-chain result

The PR-triggered [Forward Migration Chain Replay run 46570263115](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46570263115) later completed **SUCCESS** on PR head `eeda2f434040872ce37f05d939dbd4146c732f22`. Both jobs succeeded: the complete 133-migration forward replay from the checked-in historical schema checkpoint, and RC921/RC922 PostgreSQL 17 behavior/concurrency checks. This is valid evidence for that earlier PR head and checkpoint only; it is not a replay from the current Production 317-row checkpoint.

### Current PR head status at this recheck

- PR #1234 is still **OPEN / NOT MERGED**, base SHA `dc9bcf05658692f17a65e614d6cc27c883a1e78a`, latest observed head `f44e423b83c3e9130527edc0dce443f34845ed50`.
- Its latest observed check-run inventory contained 50 checks: 48 queued, one in progress, one skipped, and no failures at that read. Treat queued/in-progress checks as pending, not passes.
- Production ledger recheck remained 317 rows, latest version `20261130214439`.
- The 283-row checkpoint age, 81 unresolved source/ledger reconciliations, populated DEMO smoke tests, and current-state backup/restore rehearsal remain unresolved.

**Disposition remains BLOCKED / NOT CERTIFIED.** No Production/DEMO data, DDL, function ACLs, RLS policies, Auth configuration, Edge Functions, or `main` changes were made while diagnosing or correcting this disposable test fixture.


## 16. Current PR increment source-scope check

Compared PR head `eeda2f434040872ce37f05d939dbd4146c732f22` with the newer observed PR head `f44e423b83c3e9130527edc0dce443f34845ed50`. The comparison reports 31 commits ahead and 17 changed paths; none is under `supabase/migrations/**`. The incremental changes are workflow/configuration, documentation, browser test, and catalog Edge/API source files. The six high-risk migration SQL files remain unchanged in this PR increment. PR #1234 remains open and unmerged; do not treat its queued checks as completed results.


## 17. 2026-12-01 latest queue and PR-head verification

A fresh read after the Section 16 update confirms:

- PR #1234 remains **OPEN / NOT MERGED**. Latest head: `536cf66e1f5166bc48ef03fab19814ffc2939b22`; base: `dc9bcf05658692f17a65e614d6cc27c883a1e78a`.
- The incremental comparison from prior PR head `f44e423b83c3e9130527edc0dce443f34845ed50` to `536cf66e1f5166bc48ef03fab19814ffc2939b22` contains 2 commits and 8 changed paths. No migration SQL file changed in this increment.
- Current PR head has 51 check runs: **49 queued**, **1 in progress**, **1 skipped**, and no completed failures at the observed read. The professional dashboard browser E2E has completed local app build and Playwright/Chromium installation and is running browser assertions. Employee RBAC PostgreSQL and the main build remain queued.
- The Vercel commit status on this exact PR head remains **failure** with explicit description `Deployment rate limited — retry in 24 hours.`; no READY Vercel deployment was verified for this current head. This status should not be described as an application build failure.
- Current-head forward migration replay [46574918937](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46574918937) remains **QUEUED**. The prior successful run [46570263115](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46570263115) ran on older head `eeda2f434040872ce37f05d939dbd4146c732f22` and historical 283-row checkpoint; it is not evidence of current-head or current-Production-checkpoint replay.
- Session 3 corrected ACL replay [46574229947](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46574229947) remains **QUEUED** on audit candidate `10d80b3b6596596566669c22c34f031731fc745b`. Its PostgreSQL job has not started. The four-signature test-only ACL overlay has been read back from GitHub and is present in the workflow path filter and pre-RC485 migration hook.
- Production read-only migration-ledger verification remains **317 rows**, latest version `20261130214439`.

**No new execution evidence has superseded Section 15.** The ACL parity repair has not yet been executed by CI, and neither RC486 concurrency nor its final PASS marker is certified. The older successful replay and RC921/RC922 test evidence remains valid only for the exact earlier commit/checkpoint noted in Section 15.

**Release disposition remains BLOCKED / NOT CERTIFIED.** Do not merge PR #1234, apply Production migrations, or report Preview readiness until the current PR-head replay and checks pass, owner/staff/customer smoke tests on a populated disposable DEMO fixture are complete, the 81 unresolved migration source/ledger cases are reconciled, and the current Production checkpoint is backed up and successfully restore-rehearsed.


## 18. Verified closeout: ACL parity, RC486 concurrency, and PR replay

Fresh GitHub log review confirms the corrected Session 3 run [46574229947](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46574229947) completed **SUCCESS** on audit candidate `10d80b3b6596596566669c22c34f031731fc745b`. Its PostgreSQL 17 disposable job verified:

- `FORWARD_MIGRATIONS_APPLIED=133`.
- RC485/RC923 registry-root, FORCE RLS, and anonymous-session denial: PASS for seven functions.
- RC925 confirmed-user and missing-claim boundaries: PASS across all seven catalog RPCs.
- Catalog RPC ACL matrix: authenticated 7/7, anon 0/7, service_role 3/7 exactly as captured from Production.
- RC486 lock/unique-index integration: PASS.
- Real concurrent writers produced versions `1,2`; both writers were observed waiting on the same advisory key; NULL/empty branch uniqueness passed; final concurrency marker `RC486_PRICE_VERSION_CONCURRENCY=PASS`.
- The disposable container cleanup step completed successfully.

The corrected ACL overlay was used only inside the disposable local database. Production and DEMO were not changed.

The current PR's forward replay [46580787739](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46580787739) also completed **SUCCESS** on PR head `02813340005f48cfe22d94ee8698c58b0f022cf9`, applying 133 migrations from the repository's historical 283-row schema checkpoint and passing RC485/RC923, RC925, RC932, RC926, RC927, RC486 structural, RC928 concurrency, and tenant-isolation integrations. The PR has since advanced to `4627fd93dbdf55342cc8f92d48607dd8f495fc16`; comparison shows its only incremental file is the documentation-only `SESSION2_HANDOFF.md`, with no migration SQL changed. Therefore the replay is relevant to the current migration source, but the current head's remaining CI checks are still pending.

At the latest check-run read, PR #1234 is **OPEN / NOT MERGED** with 50 checks: 13 success, 1 skipped, 10 in progress, 26 queued, and no completed failures. Counts are a point-in-time snapshot and may change. This is not full PR CI completion.

Production ledger read-back remains 317 rows through `20261130214439`. The 283-row replay checkpoint is historical; current-production checkpoint capture/replay, 81 source/ledger reconciliation cases, full backup/restore rehearsal, and release authorization remain outstanding.

**Session 3 target migration tests are now verified complete.** Continue to the next P1 item: reconcile the exact 89-version source contract against Production ledger entries and physical object effects, without fabricating ledger rows or blindly replaying historical SQL. Production release remains **BLOCKED / NOT CERTIFIED**.


## 19. Fresh exact-version comparison for the 89-version release contract

A new read-only comparison was run against current `main`'s `scripts/production/live-reconciliation-contract.mjs` and the live Production `supabase_migrations.schema_migrations` inventory:

- Contract contains **89** required exact source version identifiers.
- Production ledger currently contains **317** rows through `20261130214439`.
- Exact required identifiers recorded in Production: **0/89**. This is an identity comparison only; it does **not** prove that all 89 physical effects are absent.
- The three explicitly declared alias target ledger versions are present: `20261008222845`, `20261027041411`, and `20261101140105`. Their source aliases are documented in the contract/crosswalk; alias evidence does not authorize manual SQL ledger edits or re-execution of duplicate DDL.
- Historical crosswalks document confirmed source/effect matches for the RC424 alias and the marketing-contact alias; the directory-source permission migration is an exact stored-statement alias. Formal migration-history repair remains a separate controlled task.

No migration repair, DDL, DML, GRANT/REVOKE, RLS, Auth, Storage, Edge, or payment change was made. Do not run `supabase db push`, edit `schema_migrations` manually, or apply duplicate historical migrations. Next reconciliation unit is a per-version source/effect/alias evidence matrix, followed by a controlled supported migration-repair rehearsal only after the exact current-schema checkpoint and backup/restore gates are available.


## 20. Latest PR-head movement after the migration replay

A final refresh shows PR #1234 has advanced to `10b797fc54d5a64057e74c78683ac6eb42e57fa2`. The single-file increment from the prior checked head `4627fd93dbdf55342cc8f92d48607dd8f495fc16` changes only `.github/workflows/pages.yml`; no migration SQL changed in this increment.

Current-head checks at the latest read: 50 total, 10 success, 1 skipped, 15 in progress, 24 queued, and no completed failures. The current-head forward replay run [46581250675](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46581250675) is in progress. Treat all unfinished checks as pending. The previous successful 133-migration replay remains applicable to the migration source because the only subsequent PR change is the Pages workflow, but it is not proof that all current-head checks have completed.

PR #1234 remains **OPEN / NOT MERGED**. Production remains **BLOCKED / NOT CERTIFIED** pending the full release evidence gates.
