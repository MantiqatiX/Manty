# MantiqatiX — Mandatory Site Work Workflow

**Status:** ACTIVE — owner-requested standing operating rule  
**Applies to:** every MantiqatiX website, catalog, dashboard, API, database, deployment, security, documentation, support, and status request handled through this repository.  
**Last initialized:** 2026-12-01  
**Canonical tracker:** this file + `docs/MASTER_PRODUCTION_TODO.md`.

## 1. Non-optional entry gate

Before answering, investigating, changing, testing, or executing any site-related request:

1. Read this file first.
2. Read the latest dated checkpoint at the top of `docs/PROJECT_CONTINUITY.md`.
3. Read the latest entries in `docs/SESSION_LOG.md` and `AUTONOMOUS_PROGRESS.md`.
4. Read the current checkpoint and open **Next actions** in `docs/MASTER_PRODUCTION_TODO.md`.
5. Read `README.md` and the relevant owner specifications, source-of-truth map, module/security contracts, audit reports, and relevant code/tests.
6. Read `TODO_PRODUCTION.md` only when the request concerns its catalog scope. It is a historical/detail supplement, not the active global queue; its numbered history ends at Pass 1515 and its own cross-register note defers to the Master TODO and Continuity documents.

Do not begin implementation or repository writes until this entry gate is complete. Read-only checks and simple status questions must also use this gate so they do not rely on stale context.

## 2. Source-of-truth and priority order

Resolve conflicts in this order:

1. Explicit latest owner decision and current repository source/contracts.
2. Latest dated verified checkpoint and evidence in `docs/PROJECT_CONTINUITY.md`, `docs/SESSION_LOG.md`, and audit documents.
3. `docs/MASTER_PRODUCTION_TODO.md` — canonical active priority queue.
4. `AUTONOMOUS_PROGRESS.md` — execution history and handoff continuity.
5. `TODO_PRODUCTION.md` — historical catalog supplement only.
6. Old PR descriptions, old CI results, old screenshots, archived ZIPs, and stale generated reports are historical evidence, not current truth. Revalidate against the exact current commit and environment.

Never treat a version mismatch, a missing CI result, or an old report as proof of a live production effect being absent or present. Verify exact source, live catalog/ledger, function bodies, ACL/RLS, deployed bundles, and test results as appropriate.

## 3. Intake protocol — every new user order

For every site-related order:

- Create or update an entry in the **Request log** below with the date, requested outcome, task scope, and status.
- Map it to existing open TODO item(s). Reuse their IDs and wording where possible; do not create duplicate trackers.
- Identify dependencies, affected modules, current branch/PR, acceptance criteria, and production-impact boundary.
- Update the matching Master TODO item when its status, priority, evidence, or next action changes.
- If the order changes project direction, record the decision and update impacted specification/TODO references before implementation.
- Do not silently widen scope, discard existing user-approved decisions, or re-introduce cancelled work.

## 4. Execution — continue autonomously

After the entry gate and intake:

1. Do the requested task using the smallest safe, complete change.
2. Run the most relevant static checks, unit/integration/browser tests, build, and exact-commit CI checks available. Prefer disposable local PostgreSQL/Supabase environments for database work.
3. Inspect failures, fix source-level causes, and rerun the affected checks. A queued or skipped check is not a pass.
4. When the requested task is complete, review the Master TODO again and proceed with the highest-priority **independent and safe** next item that fits the user's standing authorization and current project scope.
5. Continue through safe work without asking the user to repeat "continue". If one item is blocked by credentials, owner action, a decision, a rate limit, or a production approval, record the precise blocker and move to the next independent safe TODO rather than stopping all work.
6. Do not invent work merely to keep busy. Stop when no independent safe task remains, or when the next action requires an owner decision/approval or has a destructive/live-production effect.

## 5. Production and security boundaries

The standing request to continue autonomously is **not** permission to perform irreversible or owner-controlled operations.

- Production database writes, migrations, migration-history repair, Auth changes, RLS/GRANT changes, Storage writes/deletes, Edge Function deployments, payment/wallet/settlement activity, customer/business data changes, billing, DNS/domain changes, and public releases require the exact documented release gate and owner authorization.
- Never merge/close a PR, force-push, rewrite a branch, delete data, rotate/reveal secrets, change repository security settings, or deploy to Production merely because a TODO exists.
- Never replay migrations or fabricate migration-ledger rows. Reconcile source, stored statements, physical effects and aliases first; use disposable databases for replay.
- Preserve canonical site entrypoints, rollback copies, feature flags, privacy/consent boundaries, and the current product taxonomy. Unverified directory/catalog data remains hidden as specified by current policy.
- Do not copy, print, or commit secrets, tokens, private credentials, personal data, or production customer records.
- If safety, legal/commercial registration, owner-only credentials, or a destructive boundary is reached, stop that operation, document it as an external blocker, and continue other safe tasks.

## 6. Required evidence and record updates

For each completed or materially progressed request:

- Update this file's request status and append a concise result to the Request log.
- Update `AUTONOMOUS_PROGRESS.md` with changes, exact branch/commit, checks, failures, blockers, and next action.
- Append a dated entry to `docs/SESSION_LOG.md`.
- Update `docs/MASTER_PRODUCTION_TODO.md` when priorities, open tasks, evidence, or release gates change.
- Update the latest dated block in `docs/PROJECT_CONTINUITY.md` when the active handoff, branch/PR, release decision, or next action changes.
- Update `TODO_PRODUCTION.md` only when a catalog-specific historical detail genuinely needs correction; never use it to override the Master TODO.
- Link evidence to exact workflow runs, commit SHAs, audit files, and test outputs. Distinguish PASS, FAIL, QUEUED, SKIPPED, NOT RUN, and BLOCKED.
- Never mark an item complete without verifiable evidence. Do not claim 100% readiness unless every required acceptance criterion has passed on the exact current source and all owner-controlled release gates are cleared.

## 7. Completion report

Every material task report must state:
- what changed and where;
- exact branch/commit/PR affected;
- tests and exact results (including queued/skipped/failed);
- TODO items completed, still open, or blocked;
- current release status and any production non-actions;
- the single best next action.

Percentages may be reported only when tied to a defined measurable checklist; label estimates as estimates. A green source test does not mean Production is deployed or certified.

## 8. Current initialization checkpoint — 2026-12-01

- Repository: `islamnagy2022-eng/MantiqatiX`.
- Working PR: [#1234](https://github.com/islamnagy2022-eng/MantiqatiX/pull/1234), branch `fix/catalog-api-business-branch-scope-20261130`.
- At initialization read-back: PR open, not merged, 147 commits, head `f9bbe9df9da0c32990ec978ff3e2446dc039e11c`.
- Exact-head GitHub Actions: 10 PR-triggered runs were QUEUED at the read-back; combined Vercel status was FAILURE due to `build-rate-limit`. These are not successful checks and are not a code-test failure diagnosis.
- Production migration source/effect reconciliation (317 live ledger rows at the latest read): **2 exact SQL aliases / 6 independently proven effects / 78 sources with at least one absent or incompatible required effect / 3 unresolved or partial**. The 3 residual cases are RC440, RC463, RC464B. This classification must not be rewritten as "all 78 migrations wholly absent".
- Production remains **BLOCKED / NOT CERTIFIED**. No Production migration, SQL write, Auth/RLS/GRANT change, Storage write, Edge deployment, payment, wallet, settlement, or customer/business data mutation was performed during this reconciliation.
- First next action: refresh exact-head PR #1234 checks and resolve queued/failed validation and the documented DEMO owner/staff/customer E2E gap. Continue with the Master TODO in priority order; do not merge or deploy without the release gate.

## 9. Current exact-head validation — 2026-12-01

- Governance implementation commit: `56905d3d405832c3b6093a78201f50e2e1b879a0` (parent was `f9bbe9df9da0c32990ec978ff3e2446dc039e11c`).
- PR #1234 remained OPEN / NOT MERGED; exact head at this read-back was the governance implementation commit.
- GitHub check-runs read-back: 44 total — 42 QUEUED, 1 IN_PROGRESS (`professional_dashboard_browser_e2e`), 1 SKIPPED (`validate_public_only`). No completed SUCCESS or FAILURE conclusions were returned in this check-runs page.
- Combined Vercel status: FAILURE — account build rate limit. Treat this separately from GitHub Actions test results.
- Validation status: PENDING. Do not mark this governance change or the PR as fully validated until exact-head required checks complete.

## 10. Request log

| Date | Request | Status | Evidence / next action |
|---|---|---|---|
| 2026-12-01 | Establish a mandatory site-work intake, TODO review, execution, and handoff workflow that does not require repeated user reminders. | IMPLEMENTED — committed on PR #1234; exact-head validation pending. | Governance files, README, Master TODO, Continuity, Session Log, and Autonomous Progress updated. Current exact-head read: 44 checks (42 QUEUED, 1 IN_PROGRESS, 1 SKIPPED); Vercel FAILURE due to build-rate-limit. No CI pass claimed. |
| 2026-12-01 | Fix the Vercel DEMO Preview that remains on the loading screen; isolate Preview from Production. | SOURCE FIX COMMITTED — CI QUEUED; Preview deployment blocked by Vercel daily deployment quota. | PR #1234 remains open; exact Preview deployment/functional DEMO browser validation is blocked by the Vercel daily quota. No Production writes or deployment. |
| 2026-12-01 | Tighten Vercel Preview hostname matching so unrelated `mnti-demo-*.vercel.app` sites cannot select DEMO config. | SOURCE HARDENING COMMITTED — exact-head validation pending. | Restrict runtime selection to the stable MantiqatiX hosts and aliases ending in `-islamnagy2022-6503.vercel.app`; add positive/negative regression assertions. Baseline was `f44e423b83c3e9130527edc0dce443f34845ed50`; no current-HEAD Vercel deployment, CI PASS, or live CORS preflight was verified. Production unchanged. |
| 2026-12-01 | Correct the DEMO Vercel CORS allowlist regex so real branch/deployment Preview origins are accepted without widening to other projects. | SOURCE FIX COMMITTED — exact-head validation pending. | Corrected the doubled escape in `mantiqatix-vercel-preview-origin.mjs`; existing Preview isolation validator functionally tests two valid alias origins and rejects foreign/lookalike hosts. Production unchanged. |
| 2026-12-01 | Fix the professional dashboard E2E selecting DEMO while asserting Production directory fixtures. | SOURCE FIX COMMITTED — exact-head CI pending. | Commit `0515740fbdd281f4299f2b3bb2a946fddfa1809b`; E2E evaluates the actual hostname-based Production config; isolation validator guards against first-literal parsing and is triggered when the E2E changes. |
| 2026-12-01 | Continue resolving the catalog Preview loader and isolation CI failures. | SOURCE CORRECTION COMMITTED — exact-head CI pending. | Static `public/config.js` is Production-only; app runtime selects DEMO only on allowlisted Vercel Preview hosts and fails closed elsewhere. Current source checkpoint `04b8533631009d21b651c82b8d36007693a85ee3`; 19 workflows queued/pending at read-back. No current-head Preview, live CORS/browser proof, merge, or Production change. |
| 2026-12-01 | Continue PR #1234 exact-head validation and repair a proven Pages artifact assertion mismatch. | SOURCE TEST FIX COMMITTED; exact-head CI pending. | Corrected legacy `config.js` path assertion in `.github/workflows/pages.yml` from `/MantiqatiX/config.js` to `/MantiqatiX/legacy/config.js`, matching the legacy build base. Commit `a9b24436c44414c1ac3a271cea8ef142f6215d76`. Production unchanged; await rerun and remaining exact-head gates. |


## 11. Current request checkpoint — 2026-12-01

## 2026-12-01 — Vercel Preview loader and DEMO-isolation repair

- Diagnosed the Vercel `mnti-demo` boot failure from exact deployment/source evidence: Vite was building with the GitHub Pages base path on a Vercel root deployment, while `index.html` loaded the Supabase config from a fixed `/MantiqatiX/config.js` path.
- The Vercel Preview config also previously selected the Production Supabase project. On PR #1234 branch `fix/catalog-api-business-branch-scope-20261130`, changed the Vercel Vite base to `/`, changed the config script URL to `%BASE_URL%config.js`, and isolated `mnti-demo` Vercel hostnames to MantiqatiX-DEMO (`lkijdgqanbqjudiducjt`). Unknown Vercel hosts fail closed. GitHub Pages keeps its existing Production config.
- Tightened the hostname allowlist to exact `mnti-demo.vercel.app` or `mnti-demo-*` under `.vercel.app`; lookalikes such as `mnti-demoevil.vercel.app` are blocked.
- Added `scripts/validate-vercel-preview-isolation.mjs` and `.github/workflows/vercel-preview-isolation.yml`, covering the DEMO and Production mappings, deceptive/unknown host rejection, and root asset/config paths.
- Commits: `d68f57bf13f034e905a48bc7290a400590854335`, `ce877e2dd98ab9aa5476b98ff127f1481c079872`, `5b275f4a1ed9a824567d2044e0bf3ae7ae3e6a50`, `eeda2f434040872ce37f05d939dbd4146c732f22`, `4d83b9dbddeb2c2e313922e972ca77ed825f5585`, `3e2ee0f5c5eaf94e0d50484df423b8820ef3eab8`. Current PR head is `3e2ee0f5c5eaf94e0d50484df423b8820ef3eab8`; PR #1234 remains OPEN / NOT MERGED.
- Local isolated Node runtime check: PASS for stable and deployment-specific `mnti-demo*.vercel.app` hostnames selecting DEMO, unrelated/deceptive Vercel hostnames failing closed, and the GitHub Pages host retaining Production mapping. This was a focused harness check, not a full Vite/browser test.
- Exact-head GitHub Actions: 15 runs remain QUEUED, including `Vercel Preview Isolation` run [46570909807](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46570909807). No check is marked passed on this SHA yet.
- Vercel automatic deployment `dpl_ALKF7dTpocRTmgPV5nTCu5wAwtfE` is READY only for earlier commit `d68f57bf13f034e905a48bc7290a400590854335`; it predates the final HTML/config and stricter hostname-guard changes. A manual deployment pinned to the then-current full head was rejected with HTTP 402 `api-deployments-free-per-day` (>100 deployments; retry-after 86400 seconds). No workaround or billing change was attempted.
- Status: source repair committed; exact-head CI QUEUED; final Preview deployment and browser smoke test BLOCKED by Vercel quota. Do not use the older Preview for data entry. Do not merge or deploy Production. Production remains read-only and the full platform gate remains BLOCKED / NOT CERTIFIED.
- Next: after exact-head GitHub workflows complete and Vercel quota is restored (or owner resolves the limit), deploy only the current PR head as Preview, confirm the actual built root paths and DEMO runtime, then test public directory, auth, catalog reads and role flows against DEMO only.
- No Production mutations: no Production DB/SQL/migration, Auth, RLS/GRANT, Storage, Edge, payment, wallet, settlement, or customer/business data changes.

---
## 2026-12-01 — Dashboard browser E2E now selects the intended Production runtime

- The failed browser test extracted the first `supabaseUrl` and `supabaseKey` literals from `apps/catalog-frontend/public/config.js`. After DEMO isolation was introduced, the first values belonged to DEMO, but this E2E asserts persisted Production directory records.
- Confirmed from the MantiqatiX-DEMO Edge log that the test request went to `lkijdgqanbqjudiducjt.supabase.co/functions/v1/public-catalog-directory` at `2026-12-01T03:42:05.623Z` and returned HTTP 200. It was querying the wrong project for its fixture assertions.
- A read-only Production aggregate verified Sameh Market remains ACTIVE, has a boolean `catalog_public_enabled=true`, an active verified provider profile, one active branch, and two publicly available active catalog items. No Production record was changed.
- Fixed `professional-dashboard.browser.e2e.mjs` to evaluate `public/config.js` with Node `vm` using the actual Pages hostname `islamnagy2022-eng.github.io`, and assert `MNTY_RUNTIME_ENV=PRODUCTION` plus `MNTY_DATA_SOURCE=WEBSITE_SUPABASE` before querying the read-only Production directory.
- Extended `scripts/validate-vercel-preview-isolation.mjs` to detect first-literal parsing regressions and require the E2E's Production host/source assertions. Updated `.github/workflows/vercel-preview-isolation.yml` so changes to the browser E2E trigger the validator.
- Source fix commit: `0515740fbdd281f4299f2b3bb2a946fddfa1809b`. It is included in the current PR #1234 head `c3ef2981d7108dcb2a16682cc6ec0758c78b4f6a`; PR remains OPEN / NOT MERGED.
- Latest exact-head check read: 47 checks — 45 QUEUED, 1 IN_PROGRESS, 1 SKIPPED; no completed failures at this read. Vercel remains FAILURE due to `build-rate-limit`; GitHub Actions and Vercel are separate statuses.
- **Production:** read-only evidence only; no Production SQL/data/schema/migration/Auth/RLS/GRANT/Storage/Edge/payment/customer-data mutation. Full platform release stays `BLOCKED / NOT CERTIFIED`.
- **Next:** inspect exact-head `professional_dashboard_browser_e2e` and `Vercel Preview Isolation` results; once required checks are green, continue the Master TODO. The separate Vercel Preview quota blocker remains unresolved.

---


## 2026-12-01 — Vercel Preview branch fallback and Production E2E config selection

- Added Vercel environment variable `VITE_BASE_PATH=/` with `target=preview` only and `gitBranch=fix/catalog-api-business-branch-scope-20261130`; Vercel env ID `hwoy8kTfABANveep`. Read-back confirmed exact branch and Preview target. No Production/Development target, Supabase key, or Production env was added/changed.
- Verified current source runtime config on three real MantiqatiX Vercel hostname shapes: `mnti-demo.vercel.app`, `mnti-demo-82dldkslu-islamnagy2022-6503.vercel.app`, and `mnti-demo-git-fix-catalog-api-busines-5c6b08-islamnagy2022-6503.vercel.app` all select `DEMO` and `lkijdgqanbqjudiducjt.supabase.co`; `islamnagy2022-eng.github.io` selects `PRODUCTION` and `moyhiluyhjsujhwlyeuu.supabase.co`; `mnti-demoevil.vercel.app` and unrelated Vercel hosts fail closed.
- Verified Vite base selector: `VERCEL=1` gives `/`; when that system variable is absent, the newly scoped Preview `VITE_BASE_PATH=/` supplies `/`; GitHub Pages fallback remains `/MantiqatiX/`. This is code/config harness evidence, not a full build/browser deployment test.
- Updated `apps/catalog-frontend/tests/professional-dashboard.browser.e2e.mjs` so its live Production directory smoke test evaluates `public/config.js` with `vm` against `islamnagy2022-eng.github.io`, asserts `MNTY_RUNTIME_ENV=PRODUCTION` and `MNTY_DATA_SOURCE=WEBSITE_SUPABASE`, and no longer parses the first literal key/URL (which now belongs to DEMO). Updated the Preview isolation validator to enforce these assertions.
- Updated `.github/workflows/vercel-preview-isolation.yml` so changes to the dashboard browser E2E also trigger the validator on `push` to main, in addition to pull requests. Code/workflow commit: `e5e4073f076bafd3b57700ccc53a324847fdeed6`.
- Current PR #1234 head at this checkpoint: `e5e4073f076bafd3b57700ccc53a324847fdeed6`, OPEN / NOT MERGED. Exact-head GitHub Actions: 19 runs are QUEUED, including `Vercel Preview Isolation` [46571839317](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46571839317) and `Primary Catalog Frontend Validation` [46571839289](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46571839289). No exact-head CI PASS is claimed.
- Vercel has no deployment built from this current PR head. The latest READY deployment remains an earlier commit and is not the full fix. Manual Preview deployment remains blocked by the previously returned `api-deployments-free-per-day` HTTP 402 daily quota (>100 deployments; retry-after 86400 seconds). Do not use the older Preview for DEMO data entry and do not bypass the quota.
- Production boundary: no Production Vercel env, Supabase database/SQL/migration, Auth/RLS/GRANT, Storage, Edge, payment, wallet, settlement, or customer/business data was changed. Full platform release remains BLOCKED / NOT CERTIFIED.

---

## 12. Latest Vercel CORS repair checkpoint — 2026-12-01

## 2026-12-01 — DEMO Vercel CORS repair and remote preflight validation

- Read-only investigation found the DEMO Edge Functions for `public-catalog-directory`, `public-catalog`, `catalog-admin`, and `catalog-platform-admin` rejected Vercel Preview origins even after the UI loader was fixed. Their CORS allowlists previously allowed GitHub Pages and localhost only. `public-catalog-directory` was already returning server-side GET 200, but that did not prove browser CORS.
- Added shared helper `supabase/functions/_shared/mantiqatix-vercel-preview-origin.mjs`. It permits only HTTPS origins from `mnti-demo.vercel.app`, `mnti-demo-islamnagy2022-6503.vercel.app`, and deployment/branch hosts matching `mnti-demo-<project-alias>-islamnagy2022-6503.vercel.app`. It rejects lookalike projects, other Vercel apps, credentials, non-HTTPS, non-canonical origins, and nonstandard ports.
- Updated the four Edge Function source files to use the shared helper while preserving their existing allowed GitHub Pages/localhost origins, CORS methods/headers, `ORIGIN_NOT_ALLOWED` guards, authorization logic, and JWT configuration.
- Deployed only to MantiqatiX-DEMO project `lkijdgqanbqjudiducjt`: `public-catalog-directory` v3 (`verify_jwt=false`), `public-catalog` v3 (`verify_jwt=false`), `catalog-admin` v2 (`verify_jwt=true` preserved), `catalog-platform-admin` v3 (`verify_jwt=false` preserved). Read-back confirmed all four ACTIVE, helper file present, helper used, and rejection guard retained.
- Added helper acceptance/rejection assertions to `scripts/validate-vercel-preview-isolation.mjs`; added `scripts/test-vercel-preview-cors.mjs` to issue real `OPTIONS` preflights against all four DEMO functions from the branch Preview origin, validate ACAO/methods/headers, and verify an unrelated Vercel origin receives 403. Added it to `.github/workflows/vercel-preview-isolation.yml`.
- Updated `scripts/validate-catalog-admin-cors-boundary.mjs` so its source contract allows only the GitHub Pages Production origin and the isolated DEMO Preview helper; wildcard CORS remains forbidden.
- Local Node harness passed for the shared helper: 4 accepted MantiqatiX DEMO domains and 7 rejected hostile/invalid origins. Container `curl` could not resolve `lkijdgqanbqjudiducjt.supabase.co` (DNS unavailable in this execution environment), so live OPTIONS preflight has not yet been verified here.
- Latest PR head at this checkpoint: `bd6aa6ee53cf4d0d0a7e15f04d4851a32dfa3e5d`, OPEN / NOT MERGED. GitHub Actions are queued, including `Vercel Preview Isolation` [46573158209](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46573158209) and `Catalog Admin CORS Boundary` [46573152126](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46573152126). No CI PASS is yet claimed.
- No current Preview deployment from the latest PR head exists. Vercel's daily `api-deployments-free-per-day` limit still blocks new deployment; prior READY alias from commit `d68f57bf...` predates later loader/CORS fixes and must not be used for DEMO data entry.
- Production isolation: no Production Edge Functions, Supabase database, Auth, Storage, RLS/GRANT, environment variables, payments, wallet, settlement, or business/customer records were changed. Production release remains BLOCKED / NOT CERTIFIED.

### Next verification
1. Wait for the current GitHub Actions to leave QUEUED and resolve any real failures.
2. Confirm the `test-vercel-preview-cors.mjs` run passes all 4 trusted preflights and 4 untrusted-origin denials.
3. After Vercel's daily quota is restored or the project owner resolves it, deploy exactly the then-current PR HEAD as Preview, confirm its deployed SHA matches, and perform browser smoke tests for page boot, public directory, login, catalog view, and admin API against DEMO.
4. Keep Production read-only until the unrelated migration/restore/release gates are independently closed.

---

## 13. Latest CORS verification checkpoint — 2026-12-01

## 2026-12-01 — Latest verification checkpoint after DEMO CORS deployment

- Current PR #1234 HEAD: `00cb966055503d0e29b7f26642c8e91e6eb9cc1c`; OPEN / NOT MERGED.
- DEMO Edge Functions read-back: `public-catalog-directory` v3 (JWT false), `public-catalog` v3 (JWT false), `catalog-admin` v2 (JWT true), `catalog-platform-admin` v3 (JWT false). All four ACTIVE, shared narrow Preview origin helper present, helper referenced by entrypoint, and `ORIGIN_NOT_ALLOWED` guard retained.
- CORS allowlist accepts only the stable `mnti-demo` hostnames and deployment/branch aliases under `*-islamnagy2022-6503.vercel.app`; rejects unrelated Vercel projects, deceptive hostnames, credentials, non-HTTPS, and non-canonical origins. Local Node harness passed 4 allowed and 7 denied cases.
- Added `scripts/test-vercel-preview-cors.mjs` to send live OPTIONS requests for the four DEMO Edge Functions using the branch Preview alias; checks successful status, exact `Access-Control-Allow-Origin`, allowed methods/headers, then checks HTTP 403 for an unrelated Vercel origin. Wired into `.github/workflows/vercel-preview-isolation.yml`.
- Current `Catalog Admin CORS Boundary` run [46573458702](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46573458702) is QUEUED. The related `Vercel Preview Isolation` run [46573158209](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46573158209) remains QUEUED from the preceding CORS code commit. No CI pass or live preflight pass is claimed.
- Direct container `curl` was attempted for all four OPTIONS endpoints but the environment could not resolve `lkijdgqanbqjudiducjt.supabase.co`; this is a local DNS limitation, not an HTTP result. Use the GitHub runner test as the live network probe.
- Vercel has no deployment from current or CORS-fixed PR head. Most recent READY deployment `dpl_ALKF7dTpocRTmgPV5nTCu5wAwtfE` is from old code commit `d68f57bf...`; do not use it for DEMO data. Manual deployment is still blocked by Vercel `api-deployments-free-per-day` 402 quota.
- Vercel env `VITE_BASE_PATH=/` remains Preview-only for this branch. No Production target or key was changed.
- Production isolation is intact: no Production DB, Auth, Storage, RLS/GRANT, environment, Edge, payment, wallet, settlement, or business/customer data mutation. Full production release remains BLOCKED / NOT CERTIFIED.

### Next
1. Wait for `Catalog Admin CORS Boundary` and `Vercel Preview Isolation` workflows to complete; resolve any source-contract or live preflight failure.
2. After Vercel quota reset/owner resolution, publish exactly the then-current PR HEAD as Preview and test browser boot, public directory, direct catalog, sign-in, and role-gated admin routes on DEMO only.
3. Keep PR open/unmerged and Production read-only.

---

## 14. Current continuation — 2026-12-01 — strict Vercel host isolation

- Read the mandatory entry gate and current TODO/checkpoints before implementation.
- Baseline PR #1234 HEAD was `f44e423b83c3e9130527edc0dce443f34845ed50`, OPEN / NOT MERGED. The runtime config selector's prefix-only check was broader than the DEMO CORS origin allowlist; the fix restricts it to stable MantiqatiX DEMO hostnames and branch/deployment aliases under `-islamnagy2022-6503.vercel.app`.
- Added regression checks for a valid branch Preview alias, a real deployment alias, foreign project-prefix hostnames, and the matching rejected CORS origins.
- At baseline read-back 19 exact-head GitHub Actions runs were QUEUED. DEMO logs for the preceding 24-hour window contained no OPTIONS preflights or Vercel-origin requests for the four relevant functions. Vercel returned zero deployments for the baseline SHA; the visible READY Preview belonged to older commit `9f45c614...`.
- Validation is pending on the new source commit. No Production change, merge, or deployment was performed.

## 15. Current continuation — 2026-12-01 — CORS Preview alias regex correction

- Rechecked the shared helper as executable regex behavior, not merely source text. The prior doubled escape rejected real branch/deployment Vercel hostnames.
- Corrected the pattern to match literal hostname dots. The Preview isolation validator calls the actual exported helper for branch and deployment aliases, so the existing positive/negative tests cover this regression.
- Baseline was `946051d7411801070ea4486951cfe2004d3ddee0`; exact-head PR checks were queued/in progress. No current-head Vercel deployment or live OPTIONS preflight had been observed. Production remained unchanged.

## 2026-12-01 — Vercel Preview static-config / runtime isolation correction

- PR #1234 remains OPEN / NOT MERGED. Source checkpoint before this documentation update: `04b8533631009d21b651c82b8d36007693a85ee3`, branch `fix/catalog-api-business-branch-scope-20261130`.
- Fixed the CI contradiction without weakening isolation: `apps/catalog-frontend/public/config.js` is now Production-only and contains no DEMO project URL or publishable key. It exposes only the runtime mode for approved Vercel DEMO hosts and fails closed for other Vercel hosts.
- `apps/catalog-frontend/src/lib/production.ts` selects the DEMO project only for the approved stable MantiqatiX DEMO hosts and team-scoped Preview aliases; unknown Vercel hosts throw before Supabase client creation. Local Vite development retains its separate DEMO configuration and auth storage.
- Updated `scripts/validate-vercel-preview-isolation.mjs` to evaluate the static config by hostname, verify the Production config is not exposed on Preview, and test accepted/rejected Vercel host behavior.
- The previous exact-head Primary Catalog Frontend build failed at `validate-development-supabase-isolation.mjs` because the published static config included the DEMO URL. This source-level cause is addressed; exact-head validation for the new source has not completed yet.
- New source commit chain is `758768d8` → `c9da568b` → `674a4413` → `0b95678b` → `ac838045` → `a767e17b` → `04b85336`. The latest exact-head workflow snapshot contains 19 runs: 18 QUEUED and Primary Catalog Frontend Validation PENDING; no new-head PASS is claimed.
- Vercel Preview deployment remains blocked by the documented free-tier daily deployment limit. No current-head deployment or live browser/CORS test is verified.
- Production remains read-only. No Production database, migration, Auth/RLS/GRANT, Storage, Edge Function, payment, wallet, settlement, customer/business data, or Production environment change was made. Full release remains BLOCKED / NOT CERTIFIED.

### Next actions
1. Inspect the exact-head `Vercel Preview Isolation`, `Primary Catalog Frontend Validation`, and `Deploy MantiqatiX Web` results; fix any source-level failures and rerun.
2. After Vercel quota is restored/resolved by the project owner, deploy only the exact current PR HEAD as Preview, verify the deployed SHA, and run page boot, directory, login, catalog, and four live CORS preflights against DEMO.
3. Keep PR open/unmerged and Production read-only; proceed to disposable owner/staff/customer fixtures only after Preview identity and isolation are confirmed.


### Read-back update — 2026-12-01 — CI progress after config split

- Source code remains at `04b8533631009d21b651c82b8d36007693a85ee3`; current PR HEAD is `d8558534797c03e7b0f3489bb2c3011415ca3804` after documentation-only tracker updates. PR #1234 is OPEN / NOT MERGED.
- Exact source workflow `46582986698` Vercel Preview Isolation: SUCCESS. `46582986671` Catalog Admin CORS Boundary source-contract job: SUCCESS.
- Additional completed checks: Public Directory Keyset Pagination `46582986804` SUCCESS; Flexible commission drafts `46582986755` SUCCESS; MantiGO Open Ride Privacy Boundary `46582986655` SUCCESS; Marketing Workspace Contract `46582986726` SUCCESS.
- Primary Catalog Frontend Validation `46582986688`: build job QUEUED; browser E2E and employee RBAC PostgreSQL jobs CANCELLED, not passed. Deploy MantiqatiX Web `46582986913`: validation/deploy jobs CANCELLED; public-only check SKIPPED. Other workflows remain QUEUED or IN_PROGRESS. Do not report full CI green.
- Vercel lookup for current docs-only HEAD `d8558534...`: no deployment found. Do not use an older READY Preview for testing. The known daily Vercel deployment quota remains an unresolved blocker.
- Production remains read-only and release remains BLOCKED / NOT CERTIFIED.


### Read-back update — 2026-12-01 — catalog pilot base-path assertion repair

- PR #1234 remains OPEN / NOT MERGED; branch `fix/catalog-api-business-branch-scope-20261130`. Source/test fix commit: `02c7a2cb1a6de48aab5cea5a585d1766a1f71b47`.
- Exact-head Primary Catalog Frontend Validation run `46587422736`: browser E2E PASS and employee RBAC PostgreSQL PASS; build FAIL in `scripts/production/verify-catalog-pilot.mjs` because its assertion expected only the Pages subpath base, while Vite correctly selects `/` on Vercel and `/MantiqatiX/` for Pages. Updated the assertion to check the actual Vercel-vs-Pages base contract; rerun on the new head is pending.
- Exact-head Deploy MantiqatiX Web run `46587422930`: deployed-origin redirect regression PASS; validation FAIL because the public sponsored-ad RPC returned HTTP 401 `Invalid API key`. Do not expose or guess credentials; the workflow's configured key/environment needs authorized review. Public-only and deploy jobs were SKIPPED.
- Vercel Preview for prior commit `cfbc737fa3817290f1fa8447c4eb53ccc62775e8` is READY, but does not include the new test assertion commit. No test result is claimed for the new head yet.
- Other exact-head checks: 15 workflows PASS, 2 failed (Primary Catalog Frontend Validation and Deploy MantiqatiX Web), and 2 are included in the 19-run set; see exact run list for current outcomes. Vercel Preview Isolation and Catalog Admin CORS Boundary PASS.
- Production remains read-only; no merge, Production deployment, migration, secret change, or customer/business data operation performed. Release remains BLOCKED / NOT CERTIFIED.

Next: re-read CI on the updated commit; investigate the public RPC 401 through approved secret/environment configuration without printing values; then rerun the failing checks. Keep PR open and Production unchanged.
