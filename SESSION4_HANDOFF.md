# SESSION 4 HANDOFF — Release Review and Final Catalog Readiness Evidence

**Status:** INCOMPLETE — RELEASE BLOCKED / NOT CERTIFIED  
**Checked:** 2026-12-01 (Africa/Cairo; workflow timestamps below are UTC)  
**Repository:** `islamnagy2022-eng/MantiqatiX`  
**PR:** [#1234 — fix(api): isolate restaurant catalog reads by business and branch](https://github.com/islamnagy2022-eng/MantiqatiX/pull/1234)  
**PR branch:** `fix/catalog-api-business-branch-scope-20261130`  
**PR head at review:** `aad1aad427ed397815c49707c2057fd0a585da22`  
**PR base:** `main` at `dc9bcf05658692f17a65e614d6cc27c883a1e78a`  
**Handoff branch:** `audit/session4-release-readiness-20261201`  
**Handoff base:** exact PR head above. This separate branch preserves the in-flight PR SHA and does not alter PR checks.

## 1. PR and branch state

- PR #1234 was read live from GitHub: **OPEN**, **not merged**, not draft, mergeable reported true; base `main`; head `aad1aad427ed397815c49707c2057fd0a585da22`; 98 commits; 16 changed files.
- The latest PR commit at review time is `aad1aad427ed397815c49707c2057fd0a585da22` (message: `docs: add session 2 migration audit handoff`, 2026-12-01 02:53:56 UTC).
- The PR description contains status statements for older head `9f45c6141136a675857cb42126a900d5ef4bc909`. Those statements are not accepted as proof for the current head.
- Current `main` tip read-back: `dc9bcf05658692f17a65e614d6cc27c883a1e78a`.
- Both `main` and the PR branch report `protected=false`; required status checks are disabled/empty. Main therefore has no GitHub-enforced required-check gate at this checkpoint.
- PR reviews returned 0 submitted reviews; inline review thread list returned 0 threads. No GitHub approval evidence was present in those endpoints.
- PR and main branch were not changed by this session. This handoff is committed on a separate audit branch only.

Evidence:
- PR: https://github.com/islamnagy2022-eng/MantiqatiX/pull/1234
- Current PR head: https://github.com/islamnagy2022-eng/MantiqatiX/commit/aad1aad427ed397815c49707c2057fd0a585da22
- Current main tip: https://github.com/islamnagy2022-eng/MantiqatiX/commit/dc9bcf05658692f17a65e614d6cc27c883a1e78a
- Main branch API read: https://api.github.com/repos/islamnagy2022-eng/MantiqatiX/branches/main
- PR branch API read: https://api.github.com/repos/islamnagy2022-eng/MantiqatiX/branches/fix/catalog-api-business-branch-scope-20261130

## 2. Current CI / workflow state for the exact PR head

Current commit check-runs endpoint returned **42 checks: 39 success, 1 in progress, 2 skipped, 0 failures** at read time.

| Workflow / job | Result at read time | Evidence |
|---|---|---|
| Legacy Catalog Module Validation | PASS | https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46564533483 |
| SMM Deferred Storefront Contract | PASS | https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46564533476 |
| Module Professionalization Validation | PASS | https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46564533688 |
| RC425 MantiGo Paymob Atomicity | PASS | https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46564533480 |
| Order Status Branch Scope | PASS | https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46564533562 |
| Marketing Workspace Contract | PASS | https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46564533516 |
| MantiGO Open Ride Privacy Boundary | PASS | https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46564533496 |
| Order Idempotency Scope | PASS | https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46564533498 |
| Backend-only Module Boundary | PASS | https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46564533485 |
| Primary Catalog Frontend — build | PASS | https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46564533499/job/142360063318 |
| Employee RBAC PostgreSQL fixture | PASS | https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46564533499/job/142360063585 |
| Professional dashboard browser E2E | **IN PROGRESS** | https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46564533499/job/142360063734 |
| Pages workflow — validate | PASS | https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46564533656/job/142360064066 |
| Pages deployed-origin redirect regression | PASS | https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46564533656/job/142360064471 |
| Pages deployment job | **SKIPPED** (PR context) | https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46564533656/job/142360670961 |
| Public-only validation job | SKIPPED | https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46564533656/job/142360066609 |

The Pages validation job includes successful shared catalog authorization tests, public contact/price visibility tests, API business/branch-scope validation, dashboard permission-matrix validation, live public catalog checks, and desktop/mobile V6 Preview checks. These checks are not the actual production Pages deployment. The actual deployment job was skipped for the pull request.

The 39 successful check runs do not close the one running browser E2E. Re-read the workflow state after the E2E finishes and bind the result to the then-current PR head SHA.

Workflow runs list for current head:
https://api.github.com/repos/islamnagy2022-eng/MantiqatiX/actions/runs?head_sha=aad1aad427ed397815c49707c2057fd0a585da22&per_page=100

Check-runs list for current head:
https://api.github.com/repos/islamnagy2022-eng/MantiqatiX/commits/aad1aad427ed397815c49707c2057fd0a585da22/check-runs?per_page=100

## 3. Preview vs build vs production

- **Build:** Primary Catalog Frontend build job passed on the current head.
- **Preview:** Vercel latest PR check was success / Ready. Preview URL:
  https://mnti-demo-git-fix-catalog-api-busines-5c6b08-islamnagy2022-6503.vercel.app
  Vercel deployment details:
  https://vercel.com/islamnagy2022-6503/mnti-demo/EEyZYXMGsHCijiiAvuqjmfusxCRo
- **Pages preview validation:** validation and browser checks passed; actual Pages deployment was skipped because this is a PR.
- **Production:** Not deployed or certified. A Vercel Preview Ready state and green GitHub workflows are not production deployment or production acceptance evidence.
- Earlier Vercel bot comments reported the account daily deployment limit (`api-deployments-free-per-day`). A later Vercel comment for the current update reported Ready. Keep the earlier quota failures as historical attempts; the latest Ready result does not remove production gates.

Vercel PR comment / latest Ready update:
https://github.com/islamnagy2022-eng/MantiqatiX/pull/1234#issuecomment-7292360909

Historical quota-limit failure:
https://github.com/islamnagy2022-eng/MantiqatiX/pull/1234#issuecomment-7292787146

## 4. Authorization and DEMO test boundary

The PR changes private staff catalog access and public customer fallback rules. Its current description says regression tests cover user, tenant, business, branch, role, availability, price-disclosure, option-price-delta, and branch-pricing cases. Current Pages validation confirms the shared authorization and branch-scope test jobs passed.

**Not proved:** the PR description reports the disposable DEMO project had 0 businesses, 0 branches, 0 memberships, 0 catalog items, 0 price rows, and 0 orders at the last read. Owner/staff/customer end-to-end smoke tests against a populated, realistic disposable DEMO business have therefore not been demonstrated in the reviewed evidence. A PostgreSQL fixture and static/behavioral unit tests do not replace that live authenticated smoke test.

The latest security note and the remediation claims in the PR body must continue to be checked against the exact current source and populated disposable fixture before release. Do not infer live-Production authorization safety from the PR-only tests.

## 5. Production migration and authorization blockers

Reviewed current addendum:
https://github.com/islamnagy2022-eng/MantiqatiX/blob/fix/catalog-api-business-branch-scope-20261130/docs/audits/PRODUCTION_CATALOG_READONLY_RECONCILIATION_20261201.md

This is a repository audit document describing read-only Production queries; it was not independently re-queried against the Production database during Session 4. Treat the following as reported by that latest audit, not a new direct DB observation by this session:

- Production migration ledger reported as 317 rows, latest `20261130214439`.
- Source migration contract: 89 versions; exact version-ID intersection reported as 0/89.
- Exact full-file-to-single-stored-statement matches: 2 (RC928 and RC929); 87 files unmatched by that narrow comparison. The audit explicitly says 87 unmatched files do **not** prove their effects are absent.
- RC464 and RC484 preflight predicates reportedly PASS, but those migrations are not applied and the registry-backed helper state is not yet present.
- RC485 prerequisite: FAIL.
- RC486 price serialization / advisory transaction lock / unique index: FAIL.
- RC923 direct RPC gate: FAIL.
- RC925 strict seven-RPC gate: FAIL / depends on earlier prerequisites.
- The required ordered source sequence includes RC464 → RC469 → RC471 → RC484 → RC485, then RC486, followed by RC923 and RC925 as specified by the migration gate. Do not run individual migrations out of order.
- Three current catalog RPCs are reported to lack the explicit confirmed-identity boundary; the live price writer is reported to lack the advisory lock and required unique index.
- Public contact-consent audit reports 10 published businesses and 0 audited owner contact-consents; the fail-closed behavior keeps public WhatsApp/phone hidden until consent is recorded.
- Preserve the migration ledger. Do not replay a source migration merely because its exact version ID is not present or because the full file did not match one stored statement.

**Release blocker:** the latest read-only addendum explicitly says the Production authorization repair is not ready for direct execution and remains BLOCKED.

## 6. Backup, restore, rollback — verified evidence vs plan

Relevant repository documents:
- Production Backup/Restore/rollback drill (latest overlay): https://github.com/islamnagy2022-eng/MantiqatiX/blob/fix/catalog-api-business-branch-scope-20261130/docs/release/PRODUCTION_BACKUP_RESTORE_DRILL_20261124.md
- Backup/Storage/restore runbook: https://github.com/islamnagy2022-eng/MantiqatiX/blob/fix/catalog-api-business-branch-scope-20261130/docs/runbooks/PRODUCTION_BACKUP_RESTORE_RC484_20261119.md
- Recovery verification contract: https://github.com/islamnagy2022-eng/MantiqatiX/blob/fix/catalog-api-business-branch-scope-20261130/docs/PRODUCTION_RECOVERY_VERIFICATION_CONTRACT.md
- Backup manifest verifier: https://github.com/islamnagy2022-eng/MantiqatiX/blob/fix/catalog-api-business-branch-scope-20261130/scripts/backup/verify-offsite-backup-manifest.mjs
- Backup manifest CI workflow: https://github.com/islamnagy2022-eng/MantiqatiX/blob/fix/catalog-api-business-branch-scope-20261130/.github/workflows/backup-manifest-validation.yml

**What is present:**
- A detailed operator runbook for logical database exports, separate Storage-object export, encryption, off-site retrieval, Auth/Vault/config handling, isolated PostgreSQL 17 restore, acceptance tests, rollback, and RPO/RTO recording.
- A manifest verifier that requires encrypted database roles/schema/data and Storage artifacts, checks hashes and decryptability, requires off-site second-environment retrieval, and requires a successful isolated PostgreSQL 17 restore with independent reviewer, acceptance checks, and rollback rehearsal.
- A CI workflow that tests the verifier logic and manifest test cases. This is a software gate, not a Production backup job.

**What is not evidenced as completed:**
- No owner-controlled encrypted Production DB roles/schema/data export was demonstrated.
- No independent Storage object export/retrieval or matching inventory was demonstrated.
- No off-site backup manifest and artifact set with actual verified hashes/decryption was shown.
- No confirmed Auth/Vault key recovery package or complete project-configuration recovery set was shown.
- No isolated PostgreSQL 17 restore rehearsal with actual start/finish timestamps and acceptance evidence was demonstrated.
- No rollback rehearsal or measured RPO/RTO was demonstrated.

The latest Production backup/restore drill overlay explicitly records no demonstrated recoverable owner-created export, no independent restore/rollback, and no measured RPO/RTO. The recovery verification contract explicitly says a runbook is not proof of recoverability. Earlier backup audits also explicitly classify the capability as NOT VERIFIED. A disposable PostgreSQL migration replay or CI manifest test is not a substitute for restoring an actual Production backup.

**Backup/restore/rollback disposition: NOT VERIFIED — BLOCKING.**

## 7. Launch checklist

### Passed
- [x] Current PR metadata and branch heads re-read.
- [x] Build job on current head.
- [x] Employee RBAC PostgreSQL fixture.
- [x] Legacy Catalog Module Validation.
- [x] Pages validation job and deployed-origin redirect regression.
- [x] Shared authorization, price/contact visibility and API branch-scope validations.
- [x] Vercel Preview Ready check for the current PR update.

### Failed / blocked
- [ ] Production migration/authorization prerequisite gate (RC485 / RC486 / RC923 / RC925).
- [ ] Production migration source/effect reconciliation (87 of 89 not matched as full single statements; effects unresolved, not proven absent).
- [ ] Real owner-created backup, off-site retrieval, isolated restore, rollback and RPO/RTO evidence.
- [ ] Main branch protection / required checks enforcement (currently disabled).
- [ ] Populated disposable DEMO authenticated owner/staff/customer smoke test.

### Still running / not tested
- [ ] Professional dashboard browser E2E on exact current PR head was IN PROGRESS at the last check.
- [ ] Pages actual deployment was SKIPPED for PR context; no production Pages deployment was performed.
- [ ] Production catalog Edge Function / migration deployment and end-to-end verification were not performed and are not authorized by this review.
- [ ] Production backup creation and restore/rollback were not performed.
- [ ] This session did not perform a direct read-only Production DB connection; Production details above are based on the repository's dated read-only audit.

## 8. Release decision and next actions

**Decision: NO-GO — keep PR #1234 open and unmerged; do not deploy to Production.**

Release can be reconsidered only after:
1. The browser E2E completes successfully on the current exact PR SHA; rerun/check again if the head moves.
2. A disposable DEMO fixture with an owner, branch-scoped staff, and eligible customer is populated and authenticated positive/negative smoke tests pass.
3. The complete 89-migration source/effect map is reconciled and an approved chronological disposable replay matches the intended Production checkpoint.
4. The ordered Production migration prerequisites are independently verified and formally approved.
5. Owner-controlled encrypted DB + Storage backups are created, verified off-site from a second environment, restored into isolated PostgreSQL 17, and independently reviewed.
6. Rollback rehearsal and measured RPO/RTO evidence are recorded.
7. Main branch protection and required CI checks are enabled and reviewed through the repository's normal change-control process.
8. Production release owner approves a separate release window and post-deploy verification plan.

## 9. Safety record

Session 4 did not merge PR #1234, close it, alter repository branch protection, re-run or mutate workflows, deploy to Production, change Production settings, apply migrations, or modify the Production database/Edge Functions. The only repository write was creating this separate audit branch and the handoff file on it.


---

# Session 4 continuation update — 2026-12-01

**Latest PR head rechecked:** `428e6bf4e34612283301e435c8deb38d017eb8d5`  
**PR state:** OPEN / NOT MERGED; 100 commits; target `main`.  
**Audit branch:** `audit/session4-release-readiness-20261201` (kept separate; PR branch remains untouched).

## A. Latest-head CI state

The earlier Browser E2E run **46564533499** did finish successfully, but it is tied to the *previous* PR head `aad1aad427ed397815c49707c2057fd0a585da22`, not the current head. Result:
https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46564533499/job/142360063734

The PR then moved to 100 commits and new head `428e6bf4...`. On that exact head, the latest read returned **40 check runs: 9 success, 12 in progress, 18 queued, 1 skipped**. The Browser E2E job for the new head is queued, not passed:
https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46565599862/job/142363709777

Latest current-head runs:
- Primary Catalog Frontend Validation: queued / starting; build has been seen in progress.
  https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46565599862
- Deploy MantiqatiX Web: queued; Pages validation / deployed-origin regression still running at last read; actual deploy job is expected to be skipped in PR context.
  https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46565599583
- Legacy Catalog Module Validation: completed success.
  https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46565599809
- Order Idempotency Scope: completed success.
  https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46565599641
- Marketing Workspace Contract: completed success.
  https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46565599794
- SMM Deferred Storefront Contract: completed success.
  https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46565599573

Recheck results after all current-head runs complete. Do not reuse the earlier E2E success as if it belonged to `428e6bf4...`.

## B. Updated migration effect evidence

Session 2 updated its live source/effect reconciliation. This changes the prior provisional classification:

- Reported live ledger: 317 rows; latest `20261130214439`.
- 89 source migrations fetched and compared with live stored statements.
- RC928 and RC929 are exact statement aliases under alternate ledger versions.
- Six high-risk source effects were inspected directly against live Production metadata and classified absent by evidence:
  - RC464: registry-backed `mnty_can_platform_admin()` / FORCE RLS hardening absent.
  - RC484: registry-backed SECURITY DEFINER `is_platform_admin()` change absent.
  - RC485: none of the seven targeted catalog RPCs calls registry-root `is_platform_admin()`.
  - RC486: required unique item/branch/version index absent; price writer lacks `pg_advisory_xact_lock`.
  - RC923: three direct catalog RPCs lack the required `auth.jwt()` anonymous-session guard.
  - RC925: 0/7 target RPCs apply the strict explicit-confirmed-identity guard.
- The remaining 81 migrations are still unresolved individually. No conclusion that they are missing may be inferred from the full-file comparison alone.

Evidence:
- https://github.com/islamnagy2022-eng/MantiqatiX/blob/fix/catalog-api-business-branch-scope-20261130/docs/audits/PRODUCTION_MIGRATION_SOURCE_EFFECT_RECONCILIATION_20261201.md
- https://github.com/islamnagy2022-eng/MantiqatiX/blob/fix/catalog-api-business-branch-scope-20261130/SESSION2_HANDOFF.md

The above reads are reported in the repository's read-only Production reconciliation; Session 4 did not independently open a direct Production database session or execute any query. The report explicitly states no Production mutation.

## C. Backup / restore / rollback status unchanged

New evidence of an executed full backup, verified off-site retrieval, isolated PostgreSQL 17 restore, independent reviewer approval, rollback rehearsal, or measured RPO/RTO was not found.

The manifest verifier and CI are only validation machinery. The runbook and verifier requirements do not prove that actual backup artifacts exist or are recoverable. The Recovery Verification Contract explicitly says a runbook is not proof of recoverability.

Status remains **NOT VERIFIED / BLOCKING**.

## D. Updated disposition

**NO-GO — keep PR #1234 open and unmerged; do not deploy to Production.**

The principal blockers now include direct evidence that the required RC464/RC484/RC485/RC486/RC923/RC925 effects are absent, 81 other source migrations unresolved, live browser E2E not yet rerun/passed on the current PR head, no authenticated smoke test against a populated DEMO fixture, and no completed backup/restore/rollback evidence.

Session 4 continued only by reading public repository/CI/audit evidence and updating this handoff branch. No merge, deployment, branch protection change, workflow rerun, Production setting change, migration, or Production DB/Edge mutation was performed.


---

# Session 4 continuation — fresh PR head and second migration-effect batch (2026-12-01)

**Latest PR head at this read:** `83307c3342c14e8a7166751acffd8c5d3d343b7a`  
**PR state:** OPEN / NOT MERGED; 113 commits; 18 changed files; base `main`.  
**PR:** https://github.com/islamnagy2022-eng/MantiqatiX/pull/1234

## 1. Latest-head CI state

GitHub check-runs for exact head `83307c3342c14e8a7166751acffd8c5d3d343b7a` returned **40 checks: 38 queued, 1 in progress, 1 skipped, 0 completed successes at the snapshot time**. The only active job already running was the professional dashboard browser E2E; build and employee RBAC fixture were still queued.

- Current professional dashboard browser E2E:
  https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46566417532/job/142366496634
- Current primary catalog frontend workflow:
  https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46566417532
- Current Pages workflow (validation / deployed-origin regression queued; PR deployment is not Production deployment):
  https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46566417463
- Current legacy validation:
  https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46566417492

Previous run results must remain bound to their exact SHA. The 34-success / 6-cancelled / 1-skipped result seen on the immediately prior head is not a result for `83307c33...`. Earlier E2E successes on even older heads are also not transferable.

## 2. Updated 89-source migration classification from the latest Session 2 read

The current Session 2 handoff reports the following revised classification, based on its updated read-only source/effect work:

- **2 exact full-file SQL aliases within the required 89:** RC928 and RC929.
- **25 specific source-required effects absent by direct evidence.**
- **62 required source migrations still not fully resolved.**
- **0 migrations authorized for replay on Production.**

The 25 count supersedes earlier totals of 20 or 21. The four newly added direct absence findings are RC926, RC927, RC930 and RC932. The 62 unresolved bucket includes older PASS/PARTIAL/special/BLOCKED evidence that needs current source-specific attribution; it does not mean 62 proven absent effects.

Current Session 2 evidence:
- https://github.com/islamnagy2022-eng/MantiqatiX/blob/fix/catalog-api-business-branch-scope-20261130/SESSION2_HANDOFF.md
- https://github.com/islamnagy2022-eng/MantiqatiX/blob/fix/catalog-api-business-branch-scope-20261130/docs/audits/PRODUCTION_MIGRATION_SOURCE_EFFECT_RECONCILIATION_20261201.md
- Additional refreshed batch report:
  https://github.com/islamnagy2022-eng/MantiqatiX/blob/fix/catalog-api-business-branch-scope-20261130/docs/audits/SESSION2_MIGRATION_RECONCILIATION_20261201.md

The same Session 2 read records **five catalog-media aliases outside the required 89** and three other historical aliases outside the required 89. These are already represented by other live ledger rows; no duplicate migration rows and no replay are warranted. The exact live ledger remains 317 rows through RC929.

## 3. Session 4 direct read-only check of the next tranche

I independently fetched the source files and read the Production catalogs/policies/function signatures with read-only SQL. Key findings:

| Source | Production evidence | Classification |
|---|---|---|
| RC431 | The exact digital-page payment processor signature exists; it is SECDEF, anon/authenticated EXECUTE are false, service_role EXECUTE is true. But its live `search_path` is `public, pg_temp`, while source RC431 specifies an empty search path. | PARTIAL / required hardening not fully present |
| RC440 | This migration dynamically adjusts the set of exposed SECURITY DEFINER functions whose path is exactly `public`. The current catalog still contains many later-created functions with that path; this alone cannot prove RC440 failed because later functions may post-date it. | UNRESOLVED; needs historical function-set attribution |
| RC441 / RC449 | `mnty_can_platform_admin()` still uses legacy membership permission logic and `search_path=public, pg_temp`; four MantiGO admin/finance/settlement/expiry functions still use active tenant memberships and broad roles, not the explicit `MNTY-PLATFORM` SUPER_ADMIN boundary. | REQUIRED platform-scope effect absent |
| RC446 | `list_open_mantigo_rides_backend(uuid)` remains SECURITY DEFINER and authenticated-executable; definition includes customer name, vehicle category, pickup and destination; no captain-profile availability/verification gate is referenced. | REQUIRED privacy effect absent |
| RC442 | The private atomic approval function exists and is service-role-only, but authenticated can still INSERT into `approval_actions` and the member-insert policy remains. | PARTIAL; direct-write boundary not proven closed |
| RC444 / RC452 | Current CRM read policies still accept broad roles based on user/status only and do not consistently bind same tenant/business; source requires scoped membership/business joins. | REQUIRED CRM scope effect absent |
| RC447 | The expected matrimony discovery/unlocked-contact RPCs, private verification guard and profile verification trigger are absent. Current profile SELECT policy is only non-anonymous session gating. | REQUIRED profile privacy workflow absent |
| RC448 | `matrimony_contact_unlocks_request_id_key` is present, but the active-pair unique index and the four lifecycle RPCs are absent. | PARTIAL; lifecycle authority not present |
| RC449A | Required journal header fields `entry_number`, `total_debit`, `total_credit`, `posted_at`, `updated_at`, `reversed_by_entry_id`, and line `line_number` are absent. | REQUIRED journal schema effect absent |
| RC450 | Journal posting trigger exists, but the posting backend lacks service_role EXECUTE and has `search_path=public`; RC450 schema preflight is blocked by missing RC449A fields. | PARTIAL; service-role posting boundary absent |
| RC451 | `get_mnty_targeted_advertisements` has empty search_path. It remains anon/authenticated executable as a SECURITY DEFINER function; current Supabase Advisor reports one anon-executable SECURITY DEFINER warning. | Empty-path effect present; public-read intent/grant needs explicit review |
| RC453 | `marketing_campaigns`, `marketing_campaign_participants`, and the related backend functions are absent. | REQUIRED campaign effect absent |
| RC456 | Live privilege checks for service_role SELECT/INSERT/UPDATE on the target SMM tables returned false; source expects service_role grants and client revokes. | REQUIRED service-role grant effect absent |

A possible equivalent object was identified for RC437's unique purchase order constraint: `erp_purchase_orders_business_id_order_number_key` is unique on `(business_id, order_number)`, so do not call that single constraint missing solely because its name differs. This does not supply RC437's absent order-line table, line functions, or scoped index.

Other false-equivalence checks:
- The existing 4-argument `finalize_digital_page_payment_intent_backend` is not the required 5-argument provider-order-bound function.
- Existing generic payment webhook processors do not prove the missing exact RC425/RC428/RC429/RC430 source signatures.
- Existing generic `receive_purchase_stock_backend` is not the order-line-aware RC437 function.
- `uk_user_biz_branch` is not the NULL-safe `ux_user_memberships_user_business_branch_nullsafe` contract.
- SMM wallet RPCs do not replace the missing reference-type unique index.

These are catalog/metadata/function-definition inspections only. No RPC was invoked and no data or schema was changed.

## 4. Current Supabase plan and Advisor findings

Direct organization read confirms plan **Free**. Production remains ACTIVE_HEALTHY on PostgreSQL 17.6.1.155. DEMO remains ACTIVE_HEALTHY on PostgreSQL 17.11.0.003.

Current Supabase issue read:
- Critical issues: **0**.
- Health warning issues: **0** (health checks complete).
- Security/performance warnings remain, including one anon-executable SECURITY DEFINER function (`get_mnty_targeted_advertisements`), 92 anonymous-policy findings, leaked-password protection disabled, 377 RLS initplan performance findings, and 28 multiple permissive-policy findings. These are advisory flags requiring triage, not automatically 92 proven vulnerabilities. The targeted-advertising RPC may be an intentional public-read path but its privilege boundary needs reviewer approval.

Official backup guidance says Free projects should regularly export via CLI and maintain off-site backups; managed daily backups are for paid plans. Current repo audits still do not evidence an actual owner-controlled encrypted export, independent off-site retrieval, isolated restore, rollback, or measured RPO/RTO:
- https://supabase.com/docs/guides/platform/backups
- https://supabase.com/docs/guides/platform/migrating-within-supabase/backup-restore

## 5. Updated DEMO evidence

Current DEMO migration list has **13** rows, latest `20261201004253 / rc928_catalog_profile_promotional_gallery_atomic_write`. The live public-table inventory still shows **0 rows** in the core business/catalog/order fixture tables (including businesses, branches, user_memberships, catalog_items, catalog_item_prices and orders). A migration being present in DEMO is not a populated owner/staff/customer scenario. No authenticated realistic smoke test can be claimed from this fixture.

## 6. Updated launch disposition

**NO-GO — keep PR #1234 open and unmerged; no Production deployment.**

The latest exact PR head has a browser E2E job in progress and 38 other check runs queued at last observation; no successful exact-head build result was yet visible. More importantly, Production still has specific missing migration effects and 62 migrations not fully resolved, no populated DEMO fixture for authenticated role smoke tests, and no verified backup/restore/rollback package.

No Production SQL, migration, Edge deployment, settings or branch-protection changes were performed in this continuation. The only repository write remains this handoff on the separate Session 4 audit branch.


## 7. Final CI refresh after this handoff write

A second read of the same exact PR head `83307c3342c14e8a7166751acffd8c5d3d343b7a` returned **40 checks: 9 success, 7 in progress, 23 queued, 1 skipped**.

- Browser E2E remains **IN PROGRESS**:
  https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46566417532/job/142366496634
- Primary frontend build is still **QUEUED**; employee RBAC PostgreSQL fixture is **QUEUED**:
  https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46566417532
- Pages deployed-origin redirect regression is **IN PROGRESS**; Pages validate job is **QUEUED**; public-only validate is **SKIPPED**:
  https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46566417463

This is the latest status observed in this continuation. It is not a completed build or Preview certification.


### Latest check-run poll — exact head `83307c3342c14e8a7166751acffd8c5d3d343b7a`

The most recent check-runs read in this continuation returned **40 total: 15 success, 3 in progress, 21 queued, 1 skipped**.

In progress:
- Professional dashboard Browser E2E.
- Pages workflow `validate`.
- RC425 MantiGO Paymob atomicity.

Queued includes the primary Catalog build and Employee RBAC PostgreSQL fixture. Thus the current exact-head build is **not yet proven passed**, despite some independent checks having succeeded. The single skipped check is `validate_public_only`.


## 8. Read-only continuation — 2026-12-01T03:18:51.570Z (UTC)

### 8.1 Exact current PR and release governance snapshot

- Fresh GitHub PR read: **OPEN / NOT MERGED**, base `main` at `dc9bcf05658692f17a65e614d6cc27c883a1e78a`, PR head `a9b4e00a8f929f997eaf2eb088335599e9045761`, 132 commits, 18 changed files. The head advanced during this audit; earlier check snapshots for older SHAs are superseded.
- Exact-head check-run snapshot: **27 checks**; 27 queued, 0 in progress, 0 success, 0 failures, 0 cancelled, 0 skipped.
- Current check-run detail list: https://api.github.com/repos/islamnagy2022-eng/MantiqatiX/commits/a9b4e00a8f929f997eaf2eb088335599e9045761/check-runs?per_page=100
- main branch protection is disabled; required status-check enforcement: off; required contexts: [].
- PR branch protection is disabled; required status-check enforcement: off; required contexts: [].
- Submitted PR reviews returned 0; no approval review was present.
- A Preview / workflow status does not replace required CI, independent review, Production readiness or deployment evidence. Branch protection being off means GitHub is not enforcing the release checks as a merge gate.

### 8.2 Fresh direct Production / DEMO reads

- Production project `moyhiluyhjsujhwlyeuu` is ACTIVE_HEALTHY (PostgreSQL 17.6.1.155). Direct SELECT of `supabase_migrations.schema_migrations`: **317** rows; latest `20261130214439 / rc929_orders_confirmed_auth_claim_guard`.
- DEMO project `lkijdgqanbqjudiducjt` is ACTIVE_HEALTHY (PostgreSQL 17.11.0.003). Current direct row counts: businesses 0, branches 0, user_memberships 0, catalog_items 0, catalog_item_prices 0, orders 0. Owner/staff/customer authenticated smoke tests against an actual populated business remain unproven.

### 8.3 New current Production source/effect read-back — RC425 through RC439

Read-only SQL catalog checks were compared against source migrations from the PR branch. Findings:

- **RC425:** `public.mantigo_payment_provider_events` and exact `process_verified_mantigo_payment_backend(text,text,text,boolean,numeric,text,text,jsonb)` are absent.
- **RC426:** required provider-order-bound five-argument `finalize_digital_page_payment_intent_backend(uuid,uuid,text,text,text)` is absent. A four-argument legacy overload exists with `search_path=public, pg_temp`; it is not an equivalent.
- **RC427:** `uq_payment_intents_one_active_per_order` partial unique index is absent.
- **RC428:** exact `process_verified_provider_payment_failure(...)` contract is absent.
- **RC429:** exact `process_verified_subscription_payment_failure(...)` contract is absent.
- **RC430:** exact `process_verified_subscription_payment_backend(...)` success processor is absent.
- **RC432:** `smm_wallet_transactions_reference_type_uidx` is absent and the required five-argument `smm_admin_credit_wallet(uuid,uuid,numeric,text,uuid)` is absent. Existing debit/refund/admin-credit routines are not full source parity: the debit/refund and four-argument admin-credit functions retain `search_path=public`.
- **RC434:** exact `receive_purchase_stock_atomic_backend(varchar,varchar,uuid,varchar,varchar,varchar,uuid,numeric,numeric,uuid)` is absent.
- **RC435:** `provider_creation_state` and `provider_creation_claimed_at` columns are absent from `subscription_payment_intents`; both `create_subscription_payment_intent_claimable_backend(...)` and `claim_subscription_provider_intent_creation_backend(uuid,uuid)` are absent.
- **RC436:** `journal_entries.entry_number`, `total_debit`, `total_credit`, `posted_at` and `journal_entry_lines.line_number` are absent. Both source unique indexes and `post_financial_journal_atomic_backend(uuid,jsonb,jsonb)` are absent.
- **RC437:** `erp_purchase_order_lines` and its line-aware set/receive functions are absent. The separate unique constraint `erp_purchase_orders_business_id_order_number_key` (business/order-number) is not a substitute for order-line schema, limits or receipt accounting.
- **RC438:** `create_purchase_order_with_lines_backend(...)` is absent. Existing `update_purchase_order_status_backend(varchar,varchar)` is present but its live `search_path=public` and missing authenticated/service_role EXECUTE do not match the source contract.
- **RC439:** encrypted checkout columns `client_secret_ciphertext`, `client_secret_iv`, and `client_secret_key_version` are absent.

These source-specific observations supplement, rather than replace, the 89-file full-source comparison. An absent specific effect does not mean every statement in its source migration is absent.

### 8.4 Fresh business / branch read-scope comparison — RC465 / RC466

Direct `pg_policies` read-back shows existing permissive policies still use tenant membership without the source-required exact business / branch predicates:

- **RC465:** `orders_member_select` remains tenant-wide (no `business_id` or `branch_id` predicate); `order_status_history_member_read` remains tenant-wide; customer history read checks parent order ID/customer but does not compare business and branch scope. `orders_provider_select_own_business` checks exact business but not the provider's branch.
- **RC466:** `businesses_member_select`, `branches_member_read`, `departments_member_read`, `warehouses_member_read`, `stock_balances_member_read`, and `inventory_transactions_member_read` remain tenant-scoped without matching the row's business/branch hierarchy. The relevant predicates contain neither `business_id` nor `branch_id`; the expected platform registry guard is not in those predicates.

This confirms policy drift by live policy definitions, not merely by migration-ID mismatch.

### 8.5 Directory claim / settlement scope — RC472 / RC494

- **RC472:** exact `review_directory_listing_claim_atomic(uuid,text,uuid,text,uuid,boolean,boolean)` is absent; `ux_user_memberships_user_business_branch_nullsafe` is absent. A different uniqueness construct must not be treated as equivalent without NULL-safe key semantics.
- **RC494:** `settlement_transactions.business_id`, its FK and index are absent. The existing `create_settlement_and_post_journal(...)` is SECURITY DEFINER and service_role-executable, but live `search_path=pg_catalog, public` is non-empty and its body does not reference `private.platform_admins`. The helper `mnty_can_platform_admin()` also remains SECURITY DEFINER with `search_path=public, pg_temp`, does not reference the registry and retains legacy helper behavior; `private.platform_admins` FORCE RLS remains false.

### 8.6 Interpretation of latest Session 2 summary

The latest fetched `SESSION2_HANDOFF.md` blob at this checkpoint records **2 exact SQL matches / 5 effects proven by alternate evidence / 53 source files with at least one absent or incompatible required effect / 29 unresolved or partial**, totaling 89. Its embedded PR SHA is an earlier checkpoint (`b453a909bfe37f419d452994a24492d4ce8a2aad)); preserve that distinction and do not treat the embedded SHA as the current PR head.

### 8.7 Safety and disposition

- All Production checks above were read-only catalog/data SELECTs. No business RPC was invoked; no DDL/DML, migration, Edge Function deployment, Auth/Storage setting, branch protection, PR merge or Production deployment was performed.
- This section is an audit update on `audit/session4-release-readiness-20261201` only. The PR branch and `main` were not modified by this handoff write.
- **Disposition remains NO-GO / NOT CERTIFIED.** Keep PR #1234 open and unmerged pending exact-head CI completion, source/effect reconciliation, populated isolated DEMO owner/staff/customer smoke tests, independently reviewed branch-protection/release controls, and verified off-site backup + isolated restore + rollback evidence.


## 9. Additional live authorization / storage read-back — 2026-12-01T03:21:03.252Z (UTC)

### 9.1 Current exact PR checkpoint

- PR #1234 at time of this handoff append: **OPEN / NOT MERGED**, exact head `322eb36852e821b4deeca459c82fc871588e01df`, 133 commits, base `main`.
- Exact-head check-runs snapshot: **40** total; 38 queued, 1 in progress, 0 success, 0 failure, 0 cancelled, 1 skipped.
- This is a checkpoint only; subsequent new commits supersede its check status.

### 9.2 RC102 — Provider-service owner writes

- Live privileges for `authenticated` on `public.marketing_provider_services`: INSERT=false, UPDATE=false, DELETE=false.
- Live privileges for `anon`: INSERT=false, UPDATE=false, DELETE=false.
- RC102 source grants those three write privileges only to `authenticated` and leaves RLS as the owner boundary. Therefore the required authenticated write grant effect is absent; the owner UI cannot perform the intended direct write even if its RLS predicate allows it. No broad anon grant is expected.

### 9.3 RC103–RC106 — order scope, idempotency and verified Edge identity

Current Production signatures are present, but their bodies do not match the later source hardening:

- **RC103 / `update_order_status_backend(uuid,varchar,uuid,varchar,text)`:** live body has zero `branch_id` references, and keeps `search_path=public`. RC103 source requires business + exact branch authorization (with tenant-wide exception only for fully unscoped OWNER/ADMIN). The live implementation does not enforce the source branch condition.
- **RC104 / `create_order_backend(...)`:** live body accepts `p_client_idempotency_key`, but has no `IDEMPOTENCY_KEY_CONFLICT` guard, no comparison of an existing row's customer/business/branch against incoming inputs, and no null-safe branch binding. The source requires replay identity to be the same customer + business + branch; that explicit contract is absent.
- **RC105 / same create-order signature:** live body has no `auth.role()` / `service_role` branch and still requires `auth.uid() = p_customer_id` before continuing. The exact function is granted to service_role, but the source's verified Edge service identity path is not implemented in the live function body.
- **RC106 / `update_order_status_backend(...)`:** live body similarly lacks `auth.role()` / `service_role` identity handling and requires `auth.uid() = p_user_id`; a service-role-only call with no end-user JWT will be rejected. This is a source-contract conclusion from the live function body, not a claim made by invoking the RPC (no RPC was invoked).
- Both order functions remain SECURITY DEFINER with `search_path=public`, rather than using an empty search path.

### 9.4 RC487 / RC496 — SMM bootstrap and MantiGO one-winner invariant

- **RC487:** live `public.smm_bootstrap_first_admin()` function exists and `trg_smm_bootstrap_admin` trigger exists. The source drops both to prevent first-public-Auth-user privilege bootstrap. Required removal is absent.
- **RC496:** `mantigo_bids_one_accepted_per_ride_idx` is absent. Live `accept_mantigo_bid_backend(uuid,text,text)`, `create_mantigo_bid_backend(...)`, and `lock_mantigo_fare_backend(uuid,text)` exist but retain `search_path=public`, not the source empty path; the acceptance routine does use a ride lock, so do not describe all RC496 serialization behavior as missing—only the exact unique-index/identity contract is not present from these reads.

### 9.5 RC495 — Storage filename expression equivalence and actual policy drift

- Existing branding and profile-media policies still use SUPER_ADMIN membership checks in `user_memberships` instead of the source-required canonical platform-admin helper on the branding policies.
- Profile-media INSERT uses a permissive COALESCE-style anonymous claim check, not the source's strict `IS FALSE` predicate; profile-media UPDATE has no corresponding anonymous-claim predicate in its permissive `USING` expression.
- **Important false-positive guard:** live filename regex writes the suffix as escaped `\\.`; RC495 source writes the equivalent literal-dot character class `[.]`. These two PostgreSQL regex forms both match a literal dot. The audit does **not** classify that spelling difference alone as a functional filename validation failure.
- The platform-branding policies still bind authority to a broad membership role predicate and not to the private-registry-backed platform root. Registry hardening (RC464/RC484) is separately blocked as recorded above.

### 9.6 Scope of this read-back

All new database checks in this section used catalog/privilege/policy SELECTs. No RPC, trigger, Auth signup, migration or data mutation was executed. These findings do not authorize replaying historical migrations; forward fixes must be reviewed and deployed in the approved order on an isolated target first.


## 10. Current payment and MantiGO function-definition inspection — 2026-12-01T03:22:25.973Z (UTC)

### 10.1 Exact PR checkpoint

- PR #1234 is `OPEN`, merged=false, current fetched head `322eb36852e821b4deeca459c82fc871588e01df` (133 commits).
- Exact-head check-run counts: 40 total; 38 queued, 1 in progress, 0 success, 0 failed, 0 cancelled, 1 skipped.
- Check-run status is only valid for this exact SHA and is superseded by later commits.

### 10.2 RC470 — Digital-page Paymob event serialization and provider-order binding

The exact Production function `process_verified_digital_page_payment_backend(uuid,text,text,text,boolean,numeric,text,text,text,jsonb)` exists, is SECURITY DEFINER, and has service_role EXECUTE only (anon/authenticated EXECUTE false). However the live body:
- uses `search_path=public, pg_temp`, not an empty search path;
- has no `pg_advisory_xact_lock` on the external provider event key;
- does not check that the order's stored `provider_order_id` matches the callback's `p_provider_order_id` (it only coalesces the callback field into the order on write);
- on an existing event checks order ID, but does not reject a replay whose event status differs from the stored event status;
- updates pending order state without the source's explicit state-change postcondition.
The digital-page payment event table exists, but these are the core RC470 atomicity/replay-boundary effects. No webhook/RPC was invoked.

### 10.3 RC474 / RC475 — payment authorization and reconciliation

- **RC474:** `create_payment_intent_backend(character varying,uuid,numeric,character varying,character varying,character varying,character varying)` exists as SECURITY DEFINER with `search_path=public, pg_temp`, anon EXECUTE false, authenticated and service_role EXECUTE true. Its live body has no `branch_id` membership reference at all, while source RC474 requires the actor's business and applicable exact branch for non-customer payment authorization. Existing Auth UID and anonymous-claim checks do not replace branch scope.
- **RC475:** `payment_financial_reconciliations`, `financial_obligations`, and `commission_transactions` tables exist. Yet the required exact 12-argument `process_verified_provider_payment_failure(...)`, subscription failure processor, and subscription success processor are absent. The older `process_verified_provider_payment(...)` exists with a SECURITY DEFINER body and service_role EXECUTE, but it has no `PAYMENT_INTENT_EVENT_WITHOUT_MATCHING_RECONCILIATION` guard. Presence of reconciliation tables is not evidence that atomic webhook reconciliation runs.

### 10.4 RC476 — captain earnings RPC is incompatible with the live ledger

- `get_mantigo_captain_earnings_backend(uuid)` is present and authenticated-executable but retains `search_path=public`.
- Its live aggregation references `mantigo_financial_ledger.amount` and `captain_amount`.
- Direct `information_schema.columns` read shows those two columns are absent. The live ledger instead has `gross_amount`, `commission_amount`, `captain_net_amount`, `payment_status`, and `settlement_status`.
- Therefore the current earnings aggregate is not source-compatible and its SQL aggregation will fail when it attempts to resolve the missing legacy columns. No earnings function was executed.

### 10.5 RC477 — customer bid-contact masking absent

- `list_mantigo_customer_rides_backend(uuid,text)` is SECURITY DEFINER, authenticated-executable, `search_path=public`.
- Its live body constructs bid JSON using raw `to_jsonb(b)`, with no removal or conditional masking of `captain_phone` and `vehicle_plate`.
- Source RC477 explicitly strips those two fields and restores them only when the bid is ACCEPTED. The current database definition therefore exposes those contact/vehicle fields to the customer for non-accepted bids returned by this RPC. This is a privacy boundary discrepancy; no RPC was invoked to inspect actual customer records.

### 10.6 RC478 — open-ride location disclosure lacks captain eligibility gate

- `list_open_mantigo_rides_backend(uuid)` is SECURITY DEFINER, authenticated-executable, `search_path=public`.
- Its entire actor check is `p_user_id IS NOT NULL AND p_user_id = auth.uid()`; there is no explicit `is_anonymous` rejection, no `mantigo_captain_profiles` lookup, no ACTIVE/VERIFIED/AVAILABLE gate and no vehicle-category filter.
- It returns customer name, pickup location, destination location and other open-ride fields to an authenticated caller who supplies their own UID. The exact RC478 gate is absent. Because anonymous Auth identities execute through the authenticated database role, absence of a strict confirmed-identity/profile gate may expose ride-location data to non-captain/anonymous Auth sessions; this is an inferred risk from the live policy/function contract, not a tested exploit.
- No function call or data access through this RPC was performed.

### 10.7 Scope and non-mutation

All observations in this section came from source-file inspection and direct `pg_proc`, `information_schema`, table-existence and privilege SELECT queries. No payment callback, catalog write, ride/bid/financial RPC, Auth signup or business data operation was invoked. No schema, table, ACL, trigger, policy, deployment or Production setting was changed.


## 11. Latest exact-head CI / preview release gate refresh — 2026-12-01T03:23:07.485Z (UTC)

- PR exact head at refresh: `322eb36852e821b4deeca459c82fc871588e01df`; PR state **OPEN**, merged=false, 133 commits, base `main`.
- Exact-head checks: **40 total**; 38 queued, 1 in progress, 0 successful, 0 failed, 0 cancelled, 1 skipped.
- `professional_dashboard_browser_e2e` is the only running test at this checkpoint (IN_PROGRESS). The primary `build` job and `professional_dashboard_employee_rbac_postgres` job are QUEUED.
- The `Deploy MantiqatiX Web` workflow run is QUEUED; its `deployed-origin-redirect-regression` and `validate` jobs are QUEUED; `validate_public_only` is SKIPPED. Thus there is no successful deploy workflow or current-head deployed-origin/Preview certification.
- Other still-queued exact-head checks include catalog legacy validation without Pages deployment, order status branch-scope PostgreSQL, order idempotency PostgreSQL, RC425 MantiGO Paymob atomicity, RC450 financial journal integration, approval-action audit, MantiGO open-ride privacy, RC471 platform admin, RC479 provider-profile anonymous-read, RC480 digital-pages anonymous-column, RC481 Legal edge service-role ACL, RC482 Legal platform registry, RC483 atomic Legal CMS audit, and targeted-ads search-path integration.
- Latest branch metadata still reports `main.protected=false` and PR branch `protected=false`; required status checks enforcement is `off`, with zero required contexts. PR review endpoint still has 0 submitted review(s). These are release-governance gaps independent of the queued tests.
- No action was manually dispatched, cancelled, rerun or modified. This section is a status read-back only.


## 12. RC488–RC493 strict-confirmed-identity guards, RC921–RC922 medical workflow, and RC924 agreement scope — 2026-12-01T03:25:36.837Z (UTC)

### 12.1 Exact current PR checkpoint

- PR #1234: **OPEN / NOT MERGED**, exact head `a3e9623b4617d97abd1c2125691a90a27e9c010f`, 134 commits.
- Exact-head check-runs: 40 total; 38 queued, 1 in progress, 0 success, 0 failed, 0 cancelled, 1 skipped.
- Latest observed Browser E2E job for this head completed SUCCESS; the primary build and employee RBAC jobs were still QUEUED. The other listed CI checks remain pending. This is not a complete release pass.

### 12.2 RC488 — Storage write strict identity guard

Live catalog inventory of `storage.objects` shows the three source policies are absent:
- `storage_objects_confirmed_auth_insert`
- `storage_objects_confirmed_auth_update`
- `storage_objects_confirmed_auth_delete`

No restrictive policies are currently installed on `storage.objects` in the direct inventory. Existing bucket and owner policies remain permissive. The required RC488 restrictive policies require the JWT `is_anonymous` claim to cast to boolean FALSE (missing/NULL claim intentionally denied); the strict write boundary is not installed. Existing profile-media owner INSERT uses COALESCE semantics, and its UPDATE permissive policy does not carry a matching strict identity condition. No Storage write was attempted.

### 12.3 RC489 — Financial read strict identity guards

All 15 source tables were directly read from `pg_policies` and `pg_class`: `commission_rules`, `commission_transactions`, `general_ledger`, `journal_entries`, `journal_entry_lines`, `payment_events`, `payment_financial_reconciliations`, `payment_intents`, `payment_provider_events`, `refund_transactions`, `settlement_attempts`, `settlement_transactions`, `subscription_payment_intents`, `wallet_accounts`, and `wallet_transactions`.

- Each table exists and has both RLS and FORCE RLS enabled.
- None has the restrictive `mnty_confirmed_auth_financial_read` policy from RC489.
- The existing read policies are permissive tenant/membership role predicates; the RC489 extra restrictive check is absent. Thus RLS being enabled/forced does not establish the strict confirmed-Auth boundary specified by RC489.
- No financial data was read through application-level roles; this was catalog policy metadata only.

### 12.4 RC490 / RC491 — Medical appointments and support tickets

- `medical_appointments` and `support_tickets` both exist with RLS and FORCE RLS enabled.
- `mnty_confirmed_auth_medical_read` is absent from medical_appointments. Existing patient and provider SELECT policies are permissive and there is no restrictive read guard.
- `mnty_confirmed_auth_support_select` is absent from support_tickets. Existing requester/assigned-agent/membership SELECT policy is permissive and there is no restrictive read guard.
- This is a proven missing-policy/source-effect classification, not a demonstrated exploit against an actual anonymous account.

### 12.5 RC492 — InDrive confirmed identity boundaries

- `indrive_requests` and `indrive_bids` exist with RLS and FORCE RLS enabled.
- All four required restrictive policies are absent: request INSERT/UPDATE/DELETE and bid SELECT.
- The live permissive request INSERT/UPDATE/DELETE and bid SELECT/INSERT predicates do not collectively provide the source's strict FALSE claim check. Some read paths use COALESCE-style anonymous checks, while request writes and bid insertion do not each have the strict source guard.
- The source's purpose is to reject anonymous Auth identities and also deny missing/NULL `is_anonymous` claims on these actions; this layer is not installed.

### 12.6 RC493 — Private CRM, projects and notifications

- `marketing_leads`, `marketing_projects`, and `notifications` exist, with RLS and FORCE RLS enabled.
- The expected restrictive policy `rc493_confirmed_auth_select_guard` is absent on all three.
- Current SELECT is supplied by permissive self/owner/membership/project-client policies; none of the three tables has any restrictive policy in the live policy inventory.
- No actual private CRM/notification rows were queried as part of this test.

### 12.7 RC921 / RC922 — Medical appointment state machine and assigned provider contract

Exact live RPC `public.update_medical_appointment_status_backend(uuid,text,text)` exists and is SECURITY DEFINER, authenticated EXECUTE=true, anon EXECUTE=false. However:
- Live `search_path=public, pg_temp`, not the source empty path.
- Live body has no forward-only transition matrix guard `INVALID_MEDICAL_STATUS_TRANSITION`; it accepts target status among an allowed list but does not enforce BOOKED → CONFIRMED/CANCELLED and CONFIRMED → COMPLETED/NO_SHOW/CANCELLED state transitions.
- Current staff membership predicate allows `um.business_id IS NULL OR um.business_id = appointment.business_id`, which is broader than RC921's exact tenant+business scope.
- It does not verify that a SERVICE_PROVIDER owns the provider profile identified by `appointment.doctor_id`; the RC921/922 source requires the active provider profile, owner and appointment business/tenant binding.
- Patient cancellation is not separately restricted to BOOKED/CONFIRMED in the current live body.
- The routine does take a row lock on the appointment; retain this as present behavior rather than classifying every part of RC921 missing.
- The source RPC is not invoked; the finding comes from function definition/catalog metadata.

### 12.8 RC924 — Agreement participant correlation and Legal root identity

- `agreements_confirmed_auth_select` restrictive policy is absent. Existing agreements have restrictive `mnt_non_anonymous_boundary` and `non_anonymous_authenticated_guard`, but their COALESCE predicates are weaker than the required strict `is_anonymous IS FALSE` contract.
- The live `agreements_participant_read` policy predicate correlates `agreement_participants ap` by `ap.agreement_id = ap.id`, rather than `ap.agreement_id = agreements.id`. This is a direct parent-correlation defect in the participant visibility predicate.
- Both `private.legal_is_admin()` and `private.legal_is_admin(uuid)` overloads still exist. The UUID overload remains membership-derived from `public.user_memberships`, not `private.platform_admins`; the zero-argument legacy overload remains present.
- Consequently RC924's stated RC482 registry-backed helper precondition fails, and legal-admin authority is not bound to the private platform-admin registry.
- `agreements` has RLS and FORCE RLS enabled. The issue is policy/helper semantics and missing strict guard, not absent RLS.

### 12.9 Read-only scope and risk interpretation

Every read in this section was a SELECT from `pg_policies`, `pg_class`, `pg_proc`, and function definitions. No appointment, agreement, Storage, InDrive, support, medical, CRM or financial RPC was invoked. No actual protected row was fetched to test access. These are schema/policy contract findings; they prove missing or mis-specified guards, not a completed exploit demonstration.


## 13. CI checkpoint correction — exact head `5852cd57e70343e5d596eb4d2d652b54e33e43e4`

The PR head advanced after the prior handoff snapshot. At this latest read, PR #1234 is OPEN / NOT MERGED with 134 commits and head `5852cd57e70343e5d596eb4d2d652b54e33e43e4`.

The exact-head API response reports **37 check-runs: 36 queued, 0 in progress, 0 success, 0 failed, 0 cancelled, 1 skipped**.

- The current `professional_dashboard_browser_e2e` job is **IN PROGRESS**, not completed.
- Current primary `build` and `professional_dashboard_employee_rbac_postgres` jobs are QUEUED.
- `validate_public_only` is SKIPPED.
- The prior Browser E2E SUCCESS observation was for the immediately preceding PR head `322eb36852e821b4deeca459c82fc871588e01df` and must not be attributed to this newer SHA.
- Current exact-head job links:
  - Browser E2E: https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46568409761/job/142373117340
  - Build: https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46568409761/job/142373117026
  - Employee RBAC: https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46568409761/job/142373117612

This correction supersedes the earlier section 12 phrase that could imply the successful Browser E2E run belonged to the current head.


## 14. RC463 / RC467–RC471 further direct function-definition read-back — 2026-12-01T03:27:05.241Z (UTC)

### 14.1 Exact PR checkpoint at read time

- PR #1234 OPEN / NOT MERGED, exact head `0cb020f6a1a1f431818d0edb56dfe08283c10309`, 137 commits.
- Exact-head checks: 40 total; 38 queued, 1 in progress, 0 success, 0 failed, 0 cancelled, 1 skipped.
- The prior Browser E2E completed-success observation belongs to earlier head `322eb36852e821b4deeca459c82fc871588e01df`. It is not transferable to this current PR SHA.

### 14.2 RC463 — trigger functions: ACL hardened, one search path still unsafe

- Both source trigger functions and both expected triggers are present and enabled.
- `capture_commission_rule_audit()` is SECURITY DEFINER, has empty search_path, and anon/authenticated/service_role EXECUTE are all false.
- `assign_default_owner_to_unowned_business()` is SECURITY DEFINER and API-role EXECUTE is false, but still has `search_path=public, auth`, not empty.
- Therefore RC463 is partial: the trigger-only ACL boundary is present and triggers remain enabled, but the source search-path postcondition is not satisfied for the default-owner trigger function.

### 14.3 RC467 — commission administration remains membership-authorized, not platform-root-only

Current live definitions for `mnty_commission_rule_drafts`, `preview_commission_rule_draft`, and `preview_commission_rule_resolution` use a membership-based `SUPER_ADMIN`/tenant OWNER/ADMIN/MANAGER determination in the bodies inspected, rather than the source's canonical private-registry platform-root helper. The exact functions are SECURITY DEFINER and empty-search-path, but their authorization body is not the RC467 source contract.

The operational `preview_commission_backend(character varying,uuid,character varying,numeric)` remains SECURITY DEFINER with `search_path=public`. Its membership selection checks tenant and business but has no `branch_id` predicate; it therefore does not implement RC467's explicit rule that branch-scoped finance actors are denied because this RPC has no branch argument. The canonical helper itself is still legacy (see RC464/RC471), so the RC467 source preflight dependency is not satisfied.

### 14.4 RC468 — payment claim NULL semantics and provider-order binding

Direct live body reads of the exact functions show:
- `claim_digital_page_payment_intent_backend(uuid,uuid,text,text)` exists, but search_path is `public, pg_temp`. It does not reject NULL/malformed/non-canonical claim tokens. When an unexpired claim exists, it returns IN_PROGRESS only when the current token differs; a same-token retry can overwrite/renew the claim instead of treating any active claim as busy.
- `release_digital_page_payment_intent_claim_backend(uuid,uuid,text)` exists with `search_path=public, pg_temp`; the token is not format-validated.
- Required `finalize_digital_page_payment_intent_backend(uuid,uuid,text,text,text)` does not exist.
- Legacy four-argument finalizer exists with `search_path=public, pg_temp`, and authenticated EXECUTE remains true despite RC468 requiring all privileges on the old overload be revoked. Its body does not accept/bind `p_provider_order_id` and does not validate token shape.
- These are source contract differences identified from the function definitions/ACLs. No claim or finalizer RPC was executed.

### 14.5 RC469 — shared platform-admin callers retain non-empty paths

All four exact SECURITY DEFINER callers exist and call `mnty_can_platform_admin()`; anon EXECUTE is false and authenticated EXECUTE is true. However their live paths are non-empty:
- `admin_create_global_ad`: `public, pg_temp`
- `fulfill_digital_page_publish`: `public, pg_temp`
- `review_mantigo_captain_application`: `public`
- `set_mantigo_financial_config_backend`: `public`

RC469 requires empty search_path for all four. Its preflight also requires the canonical registry-backed helper to have empty search_path, which is not true on live Production. Classification: present functions / hardening contract blocked.

### 14.6 RC471 — MantiGO admin and settlement remain tenant-role based

- `mnty_can_platform_admin()` remains SECURITY DEFINER with `search_path=public, pg_temp`, and its body does not read `private.platform_admins`; it still delegates to the legacy `mnty_can('admin', ...)` helper.
- `get_mantigo_admin_dashboard_backend(uuid)`, `get_mantigo_admin_financial_report_backend(uuid,timestamptz,timestamptz)`, `expire_stale_mantigo_rides_backend(uuid,integer)`, and `settle_mantigo_captain_backend(uuid,text,text)` exist, but retain `search_path=public` and membership-role authorization rather than RC471's private registry-backed platform-root authority.
- The financial report's live body reads `mantigo_financial_ledger.amount` and `captain_amount`; direct information_schema read shows these columns are absent (the live schema uses `gross_amount` and `captain_net_amount`). The report query is therefore incompatible with the current ledger schema.
- The settlement writer depends on `create_settlement_and_post_journal(...)`, whose live implementation was separately found to lack RC494's business scope and registry-root conditions. This compounds the missing RC471/RC494 release contract.
- No global admin, expiration, financial report, or settlement routine was executed.

### 14.7 Evidence discipline

All additional checks were direct SELECTs from PostgreSQL catalogs/function definitions and source-file inspection. No trigger was fired, no business RPC was called, and no schema/data/privilege change was made.


## 15. RC479–RC483 privacy / Legal Edge direct privilege read-back — 2026-12-01T03:27:59.634Z (UTC)

### 15.1 Exact current PR checkpoint

- PR #1234 OPEN / NOT MERGED at `18b10dceaf56701c2fdd33ea1865cb42685ea3a8`, 138 commits.
- Exact-head check-runs: 37 total; 36 queued, 0 in progress, 0 success, 0 failures, 0 cancelled, 1 skipped.

### 15.2 RC479 — anonymous provider-profile base-table SELECT not revoked

- `has_table_privilege('anon','public.marketing_provider_profiles','SELECT')` returns **true**.
- Expected restrictive policy `marketing_provider_profiles_confirmed_auth_select` is absent.
- RC479 source explicitly revokes direct anon SELECT while preserving curated discovery through trusted Edge Functions. The base-table anon SELECT boundary has not been applied.

### 15.3 RC480 — digital_pages anon column allowlist is too wide

RC480 source allowlist contains 10 columns: `id`, `page_type`, `slug`, `title`, `subtitle`, `description`, `seo_title`, `seo_description`, `status`, `version`.

Direct `has_column_privilege('anon',...,'SELECT')` read returned **19** anon-readable columns:
`business_id`, `created_at`, `created_by`, `description`, `digital_page_order_id`, `id`, `page_type`, `provider_profile_id`, `published_at`, `seo_description`, `seo_title`, `slug`, `status`, `subtitle`, `theme`, `title`, `updated_at`, `updated_by`, `version`.

Nine extra columns remain readable by anon beyond the source allowlist: `business_id`, `created_at`, `created_by`, `digital_page_order_id`, `provider_profile_id`, `published_at`, `theme`, `updated_at`, `updated_by`. This is a verified column-grant mismatch, not just absence of a migration ID.

### 15.4 RC481 — Legal Edge column grants are missing

Direct column-level privilege checks for the RC481 service-role projections returned false on the sampled columns:
- `legal_documents`: SELECT fields such as `id`, `document_type`, `title`, `status`, `published_at`, `effective_at`; INSERT `document_type`.
- `legal_document_versions`: SELECT `id`, `content`; INSERT `document_id`.
- `legal_requirements.action_key`: SELECT.
- `user_consents.id` and `user_consents.user_id`: SELECT.
- `consent_audit_log.actor_user_id`: INSERT.

This sample directly establishes that the exact RC481 service-role grants are not present; the full source column list should be checked in a dedicated grant parity pass before any deployment. No Legal Edge operation was invoked.

### 15.5 RC482 / RC483 — Legal root and atomic CMS functions

- `private.legal_assert_admin_backend(uuid)` is absent.
- `public.legal_create_document_backend(uuid,text,text,text[],boolean,boolean,text[],text)` is absent.
- `public.legal_create_draft_version_backend(uuid,uuid,integer,text)` is absent.
- Both Legal CMS RPCs therefore have no service_role EXECUTE (the functions themselves are absent).
- This agrees with the previously inspected legacy helpers: `private.legal_is_admin()` and `private.legal_is_admin(uuid)` both remain; the UUID helper reads `public.user_memberships`, not `private.platform_admins`.
- Consequently RC483's atomic write + consent audit path is not installed, and RC482's private registry-root authorization contract is not installed.

### 15.6 Scope

These checks used only `has_table_privilege`, `has_column_privilege`, `to_regprocedure`, and `pg_policies`/catalog metadata via SELECT. No protected document/profile/page rows were selected. No RPC, Storage operation, Edge Function or user-facing Legal flow was called; no grants/policies were modified.


## 16. RC930 / RC932 latest job-application and MantiGO open-ride read-back — 2026-12-01T03:28:22.354Z (UTC)

### 16.1 Exact PR checkpoint

- PR #1234 OPEN / NOT MERGED, exact head `d50daa0d610578349c95d792049176c02a5b3a03`, 139 commits.
- Exact-head checks: 37 total; 36 queued, 0 in progress, 0 success, 0 failed, 0 cancelled, 1 skipped.

### 16.2 RC930 — application submission/deactivation serialization

- Exact live `public.submit_job_application_backend(uuid,uuid,text,text,text,text)` exists as SECURITY DEFINER, `search_path=public, pg_temp`, authenticated EXECUTE=true, anon EXECUTE=false.
- Its current function body has **no `FOR SHARE`** lock on the parent `public.jobs` row.
- Source RC930 locks the job row before reading `is_active`, duplicate checking and inserting, to serialize submission against concurrent employer deactivation. That serialization precondition is absent from the live function definition.
- This proves the named RC930 lock effect is absent; no job application or job deactivation was executed.

### 16.3 RC932 — explicit confirmed identity and eligible captain gate

- Exact live `public.list_open_mantigo_rides_backend(uuid)` exists as SECURITY DEFINER, `search_path=public`, authenticated EXECUTE=true, anon EXECUTE=false.
- The live body has no explicit `(auth.jwt()->>'is_anonymous') IS DISTINCT FROM 'false'` check.
- It has no `mantigo_captain_profiles` lookup, no ACTIVE / VERIFIED / AVAILABLE profile gate, and no vehicle-category filter.
- It returns open ride details including customer name, pickup location and destination based only on matching `p_user_id=auth.uid()`.
- Therefore RC932's strict identity + eligible-captain + vehicle category boundary remains absent. This is a function-definition finding; no ride RPC was invoked and no location row was fetched.

### 16.4 Read-only scope

Only source files and PostgreSQL function/catalog metadata were inspected. No job application, job, ride, captain profile, user data, or other business row was modified or accessed through an application RPC.


## 17. RC447 / RC448 / RC453 / RC473 additional Production read-back — 2026-12-01T03:29:29.004Z (UTC)

### 17.1 Exact PR checkpoint

- PR #1234 OPEN / NOT MERGED, head `a46ca30aa363808593084504cf8dfa9573e49b9a`, 144 commits.
- Exact-head check-run snapshot: 37 checks; 36 queued, 0 in progress, 0 successful, 0 failures, 0 cancelled, 1 skipped.

### 17.2 RC447 — direct matrimony profile privacy and verification boundary

- `matrimony_profiles` exists and authenticated has table SELECT and UPDATE.
- Current permissive SELECT policy `matrimony_profiles_select` is only `COALESCE(auth.jwt()->>'is_anonymous','false') <> 'true'`; it does **not** restrict rows to `owner_user_id = auth.uid()` as required by RC447.
- Authenticated has SELECT on sensitive base columns `direct_contact_phone`, `wali_contact_phone`, `wali_contact_name`, and `owner_user_id`. Therefore any authenticated session allowed by this permissive row policy can read those sensitive fields from profile rows; this is a direct profile-base-table privacy boundary failure, not an inference from migration IDs.
- Authenticated also has UPDATE privilege on `matrimony_profiles.is_verified`, and the owner update policy permits the owner row. RC447's `private.guard_matrimony_profile_verification()` function and `matrimony_profile_verification_guard` trigger are both absent. Thus the DB currently has no RC447 trigger preventing an owner from self-asserting `is_verified` through an otherwise permitted profile update.
- The curated `matrimony_discover_profiles_backend(integer,text,text)` and `matrimony_get_unlocked_contact_backend(uuid)` functions are absent.

### 17.3 RC448 — request lifecycle authority and unlock idempotency

- `matrimony_contact_unlocks_request_id_key` unique index is present.
- `matrimony_requests_active_pair_unique` is absent.
- The exact `matrimony_create_request_backend(uuid,text)`, `matrimony_respond_request_backend(uuid,boolean)`, `matrimony_unlock_contact_backend(uuid)`, and lifecycle-safe `matrimony_get_unlocked_contact_backend(uuid)` RPCs are absent.
- Authenticated still has direct INSERT/UPDATE/DELETE on `matrimony_requests` and direct INSERT on `matrimony_contact_unlocks` (and the full table read previously returned UPDATE/DELETE unlock privileges too). The permissive client policies still authorize the request owner/recipient, with no RPC-only lifecycle authority.
- This leaves request status changes and unlock creation directly writable by authenticated clients, which does not meet RC448's move-to-RPC authority contract.

### 17.4 RC453 — internal marketing campaign workflow

- `marketing_campaigns` and `marketing_campaign_participants` tables are absent.
- `create_marketing_campaign_backend(...)` is absent.
- Related update/invite/respond participant backend functions checked by name are absent.
- The internal campaign collaboration workflow therefore is not installed. This source migration is explicitly an internal campaign workflow, not external Meta/TikTok/Google ad publication.

### 17.5 RC473 — directory contact consent registry

- `public_directory_listings` exists, but `directory_listing_contact_consents` is absent.
- The RC473 active-consent unique index and consent audit schema therefore do not exist.
- This read-back did not find `phone`, `secondary_phone`, or `address` columns in the current public-directory listing base table; therefore do not classify this as proof that raw listing phone/address is currently exposed. The proved RC473 gap is that the owner-controlled auditable consent registry is missing.

### 17.6 Scope

All checks were read-only metadata/privilege/policy SELECTs. No matrimony profile was read via application RPC, no verification value was changed, no request/unlock mutation was attempted, no marketing campaign was created, and no directory consent was written.


## 18. Exact RC453 / RC473 completion matrix and latest PR gate — 2026-12-01T03:30:52.968Z (UTC)

### 18.1 RC453 — exact campaign workflow identities

The authoritative source file `20261010220000_rc453_marketing_campaign_backend.sql` defines these functions:
- `mnty_can_manage_marketing_business(uuid)`
- `create_marketing_campaign_backend(uuid,uuid,text,text,text[],numeric,text,character varying,timestamp with time zone,timestamp with time zone,jsonb,text)`
- `invite_marketing_campaign_partner_backend(uuid,uuid,uuid,character varying,numeric,numeric)`
- `respond_marketing_campaign_invitation_backend(uuid,uuid,character varying)`
- `update_marketing_campaign_status_backend(uuid,uuid,character varying)`

Fresh exact-signature Production `to_regprocedure` reads returned **false for all five**. Fresh `to_regclass` reads returned false for `marketing_campaigns` and `marketing_campaign_participants`. Thus RC453's internal collaboration schema and backend functions are not present. No campaign rows or mutations were attempted.

### 18.2 RC473 — exact consent registry object inventory

Fresh Production reads confirmed:
- `directory_listing_contact_consents`: absent.
- `ux_directory_listing_contact_consents_active`: absent.
- `ix_directory_listing_contact_consents_listing`: absent.
- `public_directory_listings`: present.

No `phone`, `secondary_phone`, or `address` column was found in the current public-directory listing base table under those exact names. Therefore this audit classifies the RC473 auditable consent registry as missing, but does **not** claim that raw listing phone/address fields are currently exposed from those columns. Any separate public API/view projection needs its own source-specific check.

### 18.3 Latest exact PR / CI / governance snapshot

Fresh GitHub read:
- PR #1234: **OPEN / NOT MERGED**, base `main`, head `9d219ffb0466eb8a2040c772a648be0df80aa4d3`, 146 commits, 18 changed files.
- Exact-head checks: **37 total — 36 queued, 1 skipped, 0 success, 0 failures, 0 in progress**.
- `validate_public_only` is the single SKIPPED check.
- `main` branch protection is disabled; required status-check enforcement is `off`, no required contexts.
- PR branch protection is disabled; required status-check enforcement is `off`, no required contexts.
- PR reviews: **0 submitted**.

Current exact-head check-runs API:
https://api.github.com/repos/islamnagy2022-eng/MantiqatiX/commits/9d219ffb0466eb8a2040c772a648be0df80aa4d3/check-runs?per_page=100

This exact-head snapshot supersedes all older CI snapshots in prior sections. It is not a build pass, Preview pass or deployment certification.

### 18.4 Disposition

**NO-GO / NOT CERTIFIED.** Keep PR #1234 open and unmerged. The missing consent registry and campaign workflow add to already proven identity, privacy, branch-scope, payment, finance, MantiGO and Legal gaps. The exact-head CI matrix has no completed success at the time of this snapshot, and branch protection/review enforcement is disabled. No Production mutation, PR merge, deployment, branch-protection change or workflow rerun was performed.


## 19. Fresh read-back of the three residual migration classifications and latest PR gate — 2026-12-01

### 19.1 Exact latest PR / CI checkpoint

Fresh GitHub reads immediately before this note update:
- PR #1234: **OPEN / NOT MERGED**.
- Base: `main`; head branch: `fix/catalog-api-business-branch-scope-20261130`.
- Exact head SHA: `ec66531e1482ff65ee02357a1026146880721421`.
- Commits: **149**; changed files: **26**; additions/deletions: **2507/136**.
- Submitted reviews: **0**.
- Exact-head check runs: **43 total**; 41 queued, 0 pending, 1 in progress, 0 success, 0 failure, 1 skipped, 0 cancelled.
- Exact-head successful job list: none.
- The single skipped job: validate_public_only.
- Combined status: Vercel=failure (https://vercel.com/islamnagy2022-6503?upgradeToPro=build-rate-limit).
- The Vercel target indicates `build-rate-limit`; this is a provider/account build-capacity failure, not evidence of a code or SQL-test failure.
- The previous browser E2E success on `f9bbe9df...` is **not** a result for this latest head. The latest exact-head matrix currently has no completed success.
- PR body currently still cites validation head `9f45c614...` and historical completed-workflow claims; these are stale for the actual head `ec66531e1482ff65ee02357a1026146880721421` and should not be treated as current CI evidence.
- GitHub branch-protection read on this connection returned HTTP 403 `Resource not accessible by integration`; the older branch-protection observation in Section 18 is retained as historical evidence only, not re-certified in this pass.

### 19.2 RC440 — dynamic exposed SECURITY DEFINER search_path repair

Source:
- `supabase/migrations/20261010020000_rc440_exposed_security_definer_search_path.sql`
- Source blob SHA: `8e7938f0edadb0d8c92431a6e4c1fc4751f31f18`.

The migration's single DO block dynamically selects public-schema SECURITY DEFINER functions whose exact function-level config contains `search_path=public` and which are executable by anon or authenticated, then alters each to `search_path=public, pg_temp`. It does not create a durable migration-specific object.

Fresh Production SELECT/catalog read-back:
- Current functions meeting the source's exact selection predicate: **30** exposed SECURITY DEFINER functions.
- Total public SECURITY DEFINER functions configured with `search_path=public`: **91** (not all are necessarily exposed to anon/authenticated).
- The live migration ledger has no row for source version `20261010020000`.
- The source's one-time historical candidate set at the original execution timestamp cannot be reconstructed from today's catalog. Some currently eligible functions may have been created or changed after the migration would have run.

**Classification remains unresolved.** The 30 current matches are a fresh risk inventory, not proof that all 30 were targets when RC440 executed or that RC440 never ran. No function was altered.

### 19.3 RC463 — trigger-only SECURITY DEFINER ACL and path

Source:
- `supabase/migrations/20261031100000_rc463_trigger_only_security_definer_acl.sql`
- Source blob SHA: `83e9650c5be5bedbfe6ee113cb799abb96867031`.

Fresh Production SELECT/catalog read-back:
- Both expected trigger functions exist, are SECURITY DEFINER, and both corresponding triggers exist and are enabled.
- `capture_commission_rule_audit()` has empty `search_path`, as required.
- `assign_default_owner_to_unowned_business()` still has `search_path=public, auth`, so the empty-search-path requirement is not met for this trigger function.
- Both function ACLs are postgres-only (`postgres=X/postgres`); anon, authenticated, service_role, and PUBLIC do not have EXECUTE.

**Classification remains partial.** The trigger/function existence and ACL-revocation portions are present, while one function's search_path requirement remains incompatible. Live function metadata does not establish whether this is a partially applied source, a later alteration, or another historical route. No trigger was fired and no function altered.

### 19.4 RC464B — orders SELECT policy preflight

Source:
- `supabase/migrations/20261113220000_rc464b_orders_select_policy_preflight.sql`
- Source blob SHA: `9e96c12676c01bb982e23cba411e933246bb34fa`.

The source is a read-only DO-block preflight; it creates no durable table, policy, function, or migration marker. Fresh Production SELECT/catalog read-back confirms all current predicates:
- `orders` and `order_status_history` exist; RLS and FORCE RLS are enabled on both.
- Authenticated SELECT is granted on both relations.
- Exactly 3 permissive SELECT/ALL policies exist on `orders`, and all 3 expected authenticated SELECT policy names/roles are present.
- Exactly 2 permissive SELECT/ALL policies exist on `order_status_history`, and both expected authenticated SELECT policy names/roles are present.
- The live ledger has no row for source version `20261113220000`.

The current policy definitions still show the legacy tenant-wide member reads: `orders_member_select` and `order_status_history_member_read` do not constrain the exact business/branch hierarchy; the provider order read checks business but not branch. Those are RC465/RC466 scope effects, not RC464B preflight predicates.

**Classification remains preflight-state-pass / historical-execution-unresolved.** Passing today's preflight predicates does not prove that the DO block ran at the historical position immediately before RC465. No business rows were read and no policy was changed.

### 19.5 Refreshed 89-source classification

The latest source-by-source reconciliation in `SESSION2_HANDOFF.md` remains:
- **2** exact complete SQL matches (RC928/RC929).
- **6** effects proven another way (RC113 foundation, RC114, RC115, RC116, RC451, Qadam seed data).
- **78** source files with at least one required effect absent or incompatible by direct evidence.
- **3** unresolved/partial (RC440, RC463, RC464B).
- Total: **89** source migrations.

This count supersedes the earlier 53/29 checkpoint in older sections. “78 absent or incompatible” means at least one required effect per source file has direct evidence of absence/incompatibility; it does not mean every statement in all 78 files is absent.

### 19.6 Disposition and safety boundary

**NO-GO / NOT CERTIFIED.** The 89-source migration/effect gate remains blocked; the directly observed privacy, confirmed-identity, tenant/business/branch scope, payment, journal, Legal, SMM, MantiGO and contact-consent gaps remain release blockers. The current PR head has no completed successful check runs, no submitted reviews, and no current Vercel Preview certification. The disposable DEMO database still lacks the six core business/catalog/order fixture sets required for realistic owner/staff/customer smoke tests. Backup/restore and rollback evidence remains unproven.

All Production work in this section used catalog/privilege/function/policy/migration-ledger SELECT reads only. No Production DDL, DML, migration, ledger repair, RPC, Edge Function, payment, order, job, matrimony or MantiGO business operation was invoked. No PR merge, production deployment, branch-protection change, or workflow rerun was performed.


## 20. Pages CI path assertion correction and refreshed PR head — 2026-12-01

### 20.1 Reproduced and corrected the failing assertion on the PR branch

- The exact-head `Deploy MantiqatiX Web / validate` job for PR head `4627fd93dbdf55342cc8f92d48607dd8f495fc16` failed after the two catalog Vite builds completed.
- Workflow source `.github/workflows/pages.yml` built the legacy catalog with `VITE_BASE_PATH=/MantiqatiX/legacy/`, then incorrectly asserted `/MantiqatiX/config.js` in `dist/index.html`.
- The app's `index.html` uses `%BASE_URL%config.js`; Vite correctly emits `/MantiqatiX/legacy/config.js` for that build. The failed assertion was therefore inconsistent with the configured base path, not a compile/type-check failure.
- Applied a minimal workflow-only correction on PR branch `fix/catalog-api-business-branch-scope-20261130`: expected `/MantiqatiX/legacy/config.js`.
- Fix commit: `10b797fc54d5a64057e74c78683ac6eb42e57fa2`; workflow blob `aee0ff4f0acbb9d023563f973e1f0a469635e073`.
- This is a CI assertion correction only; it does not change app runtime code, backend, database, or deployment configuration.

### 20.2 Prior-head evidence — do not transfer to the new head

On prior PR head `4627fd93dbdf55342cc8f92d48607dd8f495fc16`:
- The Vercel Preview Isolation workflow reached the live DEMO Edge CORS preflight stage after its root-path, DEMO Supabase isolation, host allowlist, fail-closed unknown-host, and production-config-preservation checks passed.
- Trusted Vercel Preview origins returned HTTP 200 for `public-catalog-directory`, `public-catalog`, `catalog-admin`, and `catalog-platform-admin`.
- Untrusted origins returned HTTP 403 for all four endpoints.
- The workflow printed `DEMO_VERCEL_PREVIEW_CORS_PREFLIGHT=PASS`.
- RC425 MantiGO Paymob atomicity, order-status branch-scope PostgreSQL test, directory contact-consent PostgreSQL test, and public catalog contact-privacy check passed on that prior head.
- These results are evidence for that prior head only. They do not certify the new fix commit.

### 20.3 Exact new PR head and gate

Fresh read after the workflow correction:
- PR #1234 remains OPEN and unmerged.
- Head SHA: `10b797fc54d5a64057e74c78683ac6eb42e57fa2` (190 commits, 39 changed files).
- Exact-head checks: 47 total; 42 queued, 4 in progress, 1 skipped, 0 completed success, 0 completed failure at this snapshot.
- The new head's checks must finish before treating the CI assertion correction as verified.
- No merge, deploy, Production DB/Auth/RLS/GRANT/Storage/Edge mutation, or business/financial RPC was performed.


### 20.4 Follow-up exact-head snapshot — 2026-12-01

A later read on the same PR head `10b797fc54d5a64057e74c78683ac6eb42e57fa2` shows 50 checks total: 2 completed success, 17 in progress, 30 queued, 1 skipped, 0 completed failure. The exact-head Preview lookup still returns zero Vercel Preview deployments. PR remains open and unmerged. This snapshot supersedes the initial 47-check count in Section 20.3; no new release approval is implied.


### 20.5 Follow-up exact-head snapshot — 2026-12-01 06:30 UTC

A fresh live read confirms PR #1234 remains OPEN and unmerged. Current PR head is `14a95ef92ad8d1f5159d65f55daae8ca4a884d78` (branch `fix/catalog-api-business-branch-scope-20261130`). The exact-head check-runs endpoint returned 50 checks: 22 completed success, 18 in progress, 9 queued, 1 skipped, and 0 completed failures at snapshot time. The prior head's `Invalid API key` targeted-ads RPC failure is not a result for this head; the matching live validation job is still pending. No claim of pass or resolution is made until it completes.

The workflow source shows the sponsored-ad smoke test reads the public Supabase key from `apps/catalog-frontend/public/config.js` and uses it as the REST `apikey` header. This confirms the key source, not the key's validity or the RPC's health. Do not print or rotate credentials based on the prior failure alone.

Release disposition remains **NO-GO**: the current-head checks are incomplete; populated disposable DEMO owner/staff/customer smoke tests remain unproven; and the Production migration, backup, restore, and rollback gates remain uncleared. No merge, deployment, Production database/auth/RLS/storage/Edge mutation, or business/financial RPC was performed in this follow-up.

Evidence:
- Current PR: https://github.com/islamnagy2022-eng/MantiqatiX/pull/1234
- Exact-head check runs: https://api.github.com/repos/islamnagy2022-eng/MantiqatiX/commits/14a95ef92ad8d1f5159d65f55daae8ca4a884d78/check-runs?per_page=100
- Workflow source: https://github.com/islamnagy2022-eng/MantiqatiX/blob/14a95ef92ad8d1f5159d65f55daae8ca4a884d78/.github/workflows/pages.yml


## 20.6 Follow-up exact-head CI, browser E2E, and preview check — 2026-12-01 07:00 UTC

Fresh GitHub read:
- PR #1234 remains **OPEN / NOT MERGED**.
- Current head: `4871b07d2a6c25a41a78b8e402a277c6e632e767`.
- Exact-head check runs: **51 total — 49 success, 2 skipped, 0 failures, 0 queued, 0 in progress**.
- Primary Catalog Frontend build: PASS.
- Employee RBAC PostgreSQL fixture: PASS.
- Professional dashboard browser E2E: PASS. Its log reports `PRIMARY_CATALOG_BROWSER_E2E=PASS` across directory/catalog routing, progressive 20-item pagination, location consent/manual fallback, owner/staff scope, role denial, promotional gallery, verified storefront, account portal and related UI scenarios. Activity share dialog E2E also passed focus trap, focus restoration, and direct-link checks.
- The deploy job is SKIPPED in PR context; this is not a production deployment.

Evidence:
- PR: https://github.com/islamnagy2022-eng/MantiqatiX/pull/1234
- Exact-head checks: https://github.com/islamnagy2022-eng/MantiqatiX/commit/4871b07d2a6c25a41a78b8e402a277c6e632e767/checks
- Browser E2E job: https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46594092694/job/142458804977
- Build job: https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46594092694/job/142458804658

## 20.7 Vercel preview freshness and HTTP asset check

- Exact-SHA Vercel lookup for `4871b07d2a6c25a41a78b8e402a277c6e632e767` returned **no deployment found** at lookup time.
- The latest READY deployment in the `mnti-demo` project is for older commit `3caf651553f4f9d5885b4e2bc4a5f5752ded1d0b`, not the current PR head: https://mnti-demo-idcer6bpz-islamnagy2022-6503.vercel.app/
- Read-only fetches of that older preview returned HTTP 200 for the HTML, `/config.js`, its referenced JS bundle, and CSS. This is only an HTTP asset availability check; it does not prove browser runtime success or current-head preview availability.
- The static HTML includes the initial “جارٍ تحميل الدليل…” shell. The successful current-head browser E2E is stronger evidence for the tested build, but it does not establish that a Vercel deployment exists for the exact current SHA.

## 20.8 Updated disposition

The exact-head automated build, RBAC fixture, and browser E2E gates now pass. **Release remains NO-GO / NOT CERTIFIED** because the PR's own release gate still requires authenticated owner/staff/customer smoke tests against a populated disposable DEMO fixture, Production migration/effect reconciliation and ordered prerequisites, and verified backup/restore/rollback evidence. No merge, deployment, Production mutation, or business/financial RPC was performed in this follow-up.


## 20.9 Follow-up verification of completed workflow jobs — 2026-12-01

Fresh read confirms PR #1234 remains **OPEN / NOT MERGED** at exact head `4871b07d2a6c25a41a78b8e402a277c6e632e767`.

- All 19 PR-triggered workflow runs associated with this exact SHA are completed with success conclusions.
- The Primary Catalog Frontend Validation run completed successfully in all three jobs: build, employee RBAC PostgreSQL fixture, and professional-dashboard browser E2E. Browser E2E step itself concluded success.
- The Pages workflow validation and deployed-origin redirect regression jobs succeeded; `validate_public_only` and the actual `deploy` job were skipped in PR context. No Pages deployment is implied.
- Vercel exact-SHA lookup still returns no deployment for this head.
- This updates the earlier “51 checks” snapshot with a direct job-level read; it does not clear the remaining release blockers.

Evidence:
- Exact-head check list: https://github.com/islamnagy2022-eng/MantiqatiX/commit/4871b07d2a6c25a41a78b8e402a277c6e632e767/checks
- Primary Catalog Frontend Validation: https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46594092694
- Pages workflow: https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46594092689

**Disposition remains NO-GO / NOT CERTIFIED.** Populated disposable DEMO owner/staff/customer smoke tests, Production migration/effect reconciliation and ordered prerequisites, verified backup/restore/rollback, and a current-head preview/deployment decision remain outstanding. No merge, deployment, or Production mutation was performed.


## 20.10 New PR head CI snapshot — 2026-12-01

Fresh PR read: PR #1234 remains **OPEN / NOT MERGED**. The branch advanced after Section 20.9 to exact head `193ab1e585169f8c31f1123bea161b339dae35e5`. Exact-head check-runs read: **50 total — 26 success, 1 skipped, 7 in progress, 16 queued, 0 failures**.

- Primary Catalog Frontend build: PASS.
- Employee RBAC PostgreSQL fixture: PASS.
- Professional dashboard browser E2E: IN PROGRESS.
- Pages validation: IN PROGRESS; deployed-origin redirect regression: PASS; actual deployment remains skipped in PR context.
- Other completed checks include contract, legacy catalog validation, directory claim, order status branch scope, public contact privacy, financial journal RC450, and RC425 MantiGO Paymob atomicity.
- Exact-SHA Vercel lookup for `193ab1e585169f8c31f1123bea161b339dae35e5`: no deployment found at lookup time.

Evidence:
- PR: https://github.com/islamnagy2022-eng/MantiqatiX/pull/1234
- Exact-head checks: https://github.com/islamnagy2022-eng/MantiqatiX/commit/193ab1e585169f8c31f1123bea161b339dae35e5/checks
- Primary Catalog Frontend Validation: https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46595545631
- Pages workflow: https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46595545574

The PR description still references validation head `9f45c614...`; treat those historical claims as stale. Recheck the exact current SHA after the queued/in-progress jobs finish. **NO-GO / NOT CERTIFIED** remains in force: populated disposable DEMO authenticated smoke tests, Production migration/effect reconciliation and ordered prerequisites, verified backup/restore/rollback, and release approval remain outstanding. No merge, deployment, or Production mutation was performed in this check.


## 20.11 Exact-head E2E completion and Vercel Preview ready — 2026-12-01 07:33 UTC

Fresh read confirms PR #1234 remains **OPEN / NOT MERGED** at exact head `193ab1e585169f8c31f1123bea161b339dae35e5`.

- Primary Catalog Frontend Validation: all 3 jobs completed successfully — build, employee RBAC PostgreSQL fixture, and professional-dashboard browser E2E.
- Pages workflow: `validate` and deployed-origin redirect regression passed; `validate_public_only` and actual `deploy` were skipped in PR context. No Pages production deployment is implied.
- Vercel now has an exact-SHA Preview deployment in **READY** state: https://mnti-demo-iv9o7xirf-islamnagy2022-6503.vercel.app
- Deployment record: https://vercel.com/islamnagy2022-6503/mnti-demo/CqtQokq2JVVyq5bSkGRAbDMaFVGQ
- This supersedes Section 20.10's prior “no deployment found” lookup and in-progress E2E state.

**Disposition remains NO-GO / NOT CERTIFIED.** Automated checks and the current-head Preview are green, but populated disposable DEMO authenticated owner/staff/customer smoke tests, Production migration/effect reconciliation and ordered prerequisites, verified backup/restore/rollback, governance enforcement, and formal release approval remain outstanding. No merge, production deployment, or Production mutation was performed.
