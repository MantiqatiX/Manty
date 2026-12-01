# Current verified checkpoint — 2026-12-01 — CORS Preview alias regex correction

- Current PR #1234 baseline HEAD: `946051d7411801070ea4486951cfe2004d3ddee0`, branch `fix/catalog-api-business-branch-scope-20261130`, OPEN / NOT MERGED.
- Functional inspection of the shared CORS origin helper found its deployment-alias regex contained a doubled escape before each dot. That pattern did not match actual Vercel hostnames, despite the intended allowlist contract.
- Corrected the helper pattern to match literal dots in `.vercel.app`. The existing `scripts/validate-vercel-preview-isolation.mjs` imports the real helper and already asserts accepted branch/deployment Preview origins plus rejected lookalike origins; that behavioral check will now exercise the corrected pattern in CI.
- The preceding strict runtime-host selector remains restricted to stable MantiqatiX hosts and `-islamnagy2022-6503.vercel.app` aliases. No wildcard `*.vercel.app` was introduced.
- At last exact-head read, all 19 PR-triggered workflows were QUEUED. `professional_dashboard_browser_e2e` had setup/build/Playwright install complete and the browser check in progress, while its build and PostgreSQL RBAC jobs remained queued; no successful final workflow result was available.
- DEMO live preflight remains unverified: the last 24-hour logs contained no OPTIONS or Preview-origin requests for the four functions. The Vercel project had zero deployments for the current code head, and the visible READY Preview was from older commit `9f45c614...`. Do not use it as a validation environment.
- Production remains read-only. No Production database, migrations, Auth, RLS/GRANT, Storage, Edge Function, payment, wallet, settlement, or customer/business data was changed.

## Next actions

1. Wait for the exact-head `Vercel Preview Isolation` and `Catalog Admin CORS Boundary` jobs; confirm the real helper behavioral assertions pass.
2. After Vercel quota clears, publish exactly the current PR HEAD as Preview and verify its commit SHA before testing the page and four live CORS preflights.
3. Complete owner/staff/customer smoke tests only with disposable or explicitly approved DEMO fixtures; keep PR unmerged and Production read-only.

---

# Current verified checkpoint — 2026-12-01 — strict DEMO Vercel host isolation

- Baseline PR #1234 read-back: branch `fix/catalog-api-business-branch-scope-20261130`, HEAD `f44e423b83c3e9130527edc0dce443f34845ed50`, OPEN / NOT MERGED. This is the source baseline immediately before the host-isolation hardening in this checkpoint.
- Read-only Vercel lookup found **zero deployments for baseline HEAD**. The READY Preview alias `mnti-demo-git-fix-catalog-api-busines-5c6b08-islamnagy2022-6503.vercel.app` belongs to older commit `9f45c6141136a675857cb42126a900d5ef4bc909`; it is not proof of the current branch code.
- The previous `config.js` selector accepted any `*.vercel.app` hostname beginning `mnti-demo-`, even when it did not belong to the MantiqatiX Vercel team suffix. This was broader than the DEMO CORS allowlist and the documented fail-closed isolation policy.
- Hardened runtime selection to two explicit stable MantiqatiX DEMO hosts plus deployment/branch aliases ending exactly in `-islamnagy2022-6503.vercel.app`. Expanded `scripts/validate-vercel-preview-isolation.mjs` to accept the real deployment/branch host forms and reject foreign lookalikes such as `mnti-demo-attacker.vercel.app` and `mnti-demo-other-team.vercel.app`.
- Exact-baseline GitHub Actions read: 19 runs QUEUED, including `Vercel Preview Isolation` [46574028880](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46574028880) and `Catalog Admin CORS Boundary` [46574028881](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46574028881). No PASS is claimed.
- DEMO log window checked: `2026-11-30T04:12:00Z` through `2026-12-01T04:12:00Z`. No OPTIONS preflight records and no Vercel-origin requests were found for the four catalog/admin functions; live browser CORS remains NOT VERIFIED.
- The prior READY Preview was built from `9f45c614...`, not the baseline HEAD. Do not use it for DEMO data-entry validation. New deployment remains subject to Vercel's previously reported daily deployment quota; do not bypass or change billing.
- Production remains read-only. No Production DB, migration, Auth, RLS/GRANT, Storage, Edge Function, payment, wallet, settlement, or customer/business data was changed. PR remains unmerged.

## Next actions

1. Run the exact-head `Vercel Preview Isolation` and `Catalog Admin CORS Boundary` checks after this source change; review all queued validations rather than treating queued/skipped as PASS.
2. Once the Vercel deployment quota is available, deploy only the exact current PR HEAD as Preview, verify the deployment SHA, and run browser boot plus the four live CORS preflights against DEMO.
3. Populate only a disposable/approved DEMO fixture for authenticated owner/staff/customer smoke tests. Keep Production read-only and the PR unmerged until the independent release gates pass.

---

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
## 2026-12-01 — DEMO Vercel CORS repair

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

# Autonomous Progress — MantiqatiX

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
## 2026-12-01 — Mandatory MantiqatiX site-work workflow installed

- Added root `SITE_WORKFLOW.md` as the required first-read contract for every site request: intake, TODO mapping, safe autonomous continuation, exact evidence, and handoff logging.
- Added `AGENTS.md` and `.github/copilot-instructions.md` to route repository coding agents through the same contract before they act.
- Updated README continuity entry to make the workflow the mandatory first step. `docs/MASTER_PRODUCTION_TODO.md` remains the active queue; `TODO_PRODUCTION.md` remains a historical catalog supplement.
- Current PR #1234 read-back before this governance change: open/unmerged, head `f9bbe9df9da0c32990ec978ff3e2446dc039e11c`, 10 associated PR workflow runs QUEUED, Vercel combined status FAILURE (`build-rate-limit`). Do not mark the PR checks passed.
- The migration source/effect reconciliation remains 2 exact aliases, 6 independently proven effects, 78 source files with at least one absent/incompatible required effect, and 3 unresolved/partial. Production remains BLOCKED / NOT CERTIFIED.
- No Production database, migration, Auth/RLS/GRANT, Storage, Edge, payment, wallet, settlement, or customer/business data was changed.
- **Next:** validate the new exact PR head, then resume the highest-priority safe item in the Master TODO without waiting for another "continue" reminder.

---

## 2026-11-30 — Branding image-save PR checkpoint

- Read-only review of [PR #1229](https://github.com/islamnagy2022-eng/MantiqatiX/pull/1229): latest head `de1160a04c17316e2753d73dd168e8420de475c9` has successful workflow runs, including catalog build/browser tests, chronological PostgreSQL 17 replay, and deployed-origin route checks.
- The branch is **diverged from main** (102 commits ahead, 6 behind) and remains Draft. The PR explicitly requires a fresh Vercel Preview deployment and live verification; the prior Preview quota block has not been cleared in evidence reviewed here.
- The branding save migration is source-only. Do not merge or apply it independently of the coordinated release, and do not deploy Production database/Edge changes based only on CI.
- Next safe step: reconcile the six mainline commits into the PR branch and rerun exact-head CI; keep Draft until the Preview requirement is met. No branch rewrite or merge was performed in this check.

---

## 2026-11-30 — GitHub Pages deployed-origin closeout

- [x] Deployment workflow [run 46369832471](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46369832471) completed **SUCCESS** on main commit `5ff8820d1f8f1c60fc7e21e407cfd0463e50ec40`.
- [x] GitHub Pages deployment step succeeded.
- [x] Post-deploy checks passed for V6 production root, legacy catalog rollback and Preview alias, case-insensitive catalog URLs, and legacy catalog root plus dashboard/mobile/QR routes.
- [x] Validation/build and public V6 Preview checks passed in the same workflow.
- **Scope:** confirms this web deployment only. It does not clear the independent backup/restore, migration reconciliation, payment/journal, or full-platform release gates. Current overall gate remains `FULL_PLATFORM_GATE=BLOCKED / NOT CERTIFIED`.
- **Production change boundary:** this workflow deployed the website to GitHub Pages. No database migration/SQL, Auth/RLS/GRANT, Storage, payment, wallet, settlement, or customer/business-data mutation occurred in this closeout.

---

## 2026-11-30 — Production Health Monitor closeout (post-deploy)

- [x] Set matching `HEALTH_MONITOR_TOKEN` repository Actions and Production Supabase Edge Function secrets. Secret values are intentionally not recorded.
- [x] Deployed the reviewed `supabase/functions/health/index.ts` source to Production Edge Function `health`; Supabase reports **ACTIVE v5**, `verify_jwt=false` because the function performs its own bearer-token authentication, and the deployed `index.ts` was read back and matches current `main` source.
- [x] Verified GitHub Actions **Production Health Monitor #1895**, run [46354801312](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46354801312), on main commit `fc298ea2c0c569b99e3d0289b3946a7297f513b8`: SUCCESS.
- [x] Inspected the actual workflow job logs: `health_function_mode=checked`, `database_probe_mode=service_role`, `Edge Function /health: PASS`, and `Database read probe: PASS (service_role, read-only)`. GitHub Pages, production root/legacy assets, summary and job completion also passed.
- [x] The health endpoint authenticates the monitor bearer token before making one minimal `businesses.id` read; response contains fixed service/status metadata only. No business/customer rows or values are returned.
- [ ] This closes the authenticated health-monitoring gap only. It does **not** certify the platform or clear the independent 315-row/89-source migration and physical-effect reconciliation, 79-object contract gaps, payment/journal coordinated release, encrypted DB + Storage export, Auth/Vault recovery, isolated PostgreSQL 17 restore/rollback, or measured RPO/RTO.
- **Production change boundary:** the only Production change in this closeout was deploying the reviewed `health` Edge Function v5. No database migration/SQL, Auth/RLS/GRANT, Storage, payment, wallet, settlement, or customer/business data was changed.
- **Release:** `FULL_PLATFORM_GATE=BLOCKED / NOT CERTIFIED`.

---

## 2026-11-29 — Production media-library and cleanup pipeline recheck

- [x] Current `main` is `8ed7c529afe2310cffa28b04bc55fe8906520962`; PR #1217 main Pages deploy, Primary Catalog validation and chronological forward migration replay passed.
- [x] PR #1212 and PR #1213 are merged. Their exact-head checks passed 19/19 and 15/15 workflow groups respectively.
- [x] Verified Production media functions: `ai-gemini-proxy` ACTIVE v8 and `cleanup-catalog-media` ACTIVE v3 match current `main` source byte-for-byte.
- [x] Verified a single active hourly cleanup cron job, five consecutive HTTP 200 / success responses with no files examined or deleted, service_role-only SECURITY DEFINER helper ACLs, empty search_path, and no browser SELECT/INSERT on the retention state table.
- [x] Production migration ledger is 315 rows through `20261128075604`. Five media source-to-ledger version pairs were compared to stored SQL statements byte-for-byte; all five matched exactly (identical character counts and MD5), confirming aliases. No replay or migration-history repair is needed for these rows.
- [x] Canonical 89-version Production gate remains 0/89 exact IDs and `FULL_PLATFORM_GATE=BLOCKED / NOT CERTIFIED`.
- [ ] PR #1216 stays Draft until DEMO operator-only migration history repair and owner approval of the exact confirmed DEMO Auth identity; keep activity-module writes disabled.
- Audit: `docs/audits/PRODUCTION_MEDIA_RETENTION_RECHECK_20261129.md`.

---

## 2026-11-28 — RC932 full replay fixture FK repair

- [x] Read the failed full 128-migration chronological replay log. RC932 migration itself applied successfully in the disposable database; the RC932 integration then failed because the synthetic captain ID (and customer ID) were not seeded in auth.users before inserting into FK-backed MantiGO rows.
- [x] Added idempotent auth.users fixture seeding for both v_captain and v_customer before inserting the captain profile and ride.
- [x] Added a static validator assertion requiring both test principals to be seeded in auth.users.
- [ ] Corrected-head dedicated RC932 suite and full chronological replay are queued; no pass is claimed until GitHub Actions completes.
- **Production:** unchanged and read-only. RC932 remains source-only; no MantiGO ride/captain/customer/financial rows were read or changed.
- **Next:** inspect exact-head workflow conclusions/logs, fix any new failure, and keep PR #1199 draft until the entire replay and companion checks pass.

---

## 2026-11-28 — Autonomous Production gate recheck and source evidence inventory

- [x] Reconfirmed Production project `MANTIQATIX FINAL` ACTIVE_HEALTHY, PostgreSQL 17.6.1.155; live ledger 310 migrations through `20261110150618`.
- [x] Current canonical source release set is 89 unique, sorted migration versions after the source-only RC932 candidate; direct read-only Production ledger comparison is 0/89 exact ID matches. This is an identity gap, not proof every physical effect is absent. Three known alias targets are present; do not synthesize ledger rows or blindly replay.
- [x] Probed the exact 79 core/payment/control-center object contracts read-only: 37 resolved and 42 did not resolve by exact required name/signature (42 group entries / 36 unique names, six intentional Core/Payment overlaps). Full mapping: `docs/audits/PRODUCTION_REQUIRED_79_OBJECT_READBACK_20261128.md`.
- [x] Inventoried all 149 public SECURITY DEFINER routines with exact signature, owner, language, function-level search_path and effective anon/authenticated/service_role EXECUTE metadata. Counts: anon 1 (the intentional bounded targeted-ad-read RPC), authenticated 65, service_role 34 (sets overlap). Six no-direct-auth-token routines were individually triaged by delegated authorization; P0 platform-root and P1 commission preview scope findings remain. Full report: `docs/audits/PRODUCTION_SECURITY_DEFINER_INVENTORY_20261128.md`.
- [x] Confirmed live MantiGO global admin/report routines still use broad tenant-role authorization. Live global financial report also references absent ledger columns `amount` / `captain_amount`; RC471 source replaces the report with registry authorization and canonical fields. The dashboard uses canonical fields but still accepts broad tenant roles. Issue #118 was updated with the current global-admin/report evidence. Issues #92/#94 remain open for their own follow-up; no comment was posted there in this checkpoint.
- [x] Confirmed live captain earnings RPC references absent `amount` / `captain_amount` while the ledger has `gross_amount`, `commission_amount`, `captain_net_amount`; source RC476 fixes the mismatch, follows RC471, and remains unapplied. Issue #914 updated.
- [x] Confirmed live MantiGO customer bid list discloses captain phone/vehicle plate before acceptance; RC477 masks until ACCEPTED. Issue #913 updated.
- [x] Confirmed live MantiGO open ride list lacks ACTIVE/VERIFIED/AVAILABLE captain and vehicle-category gate; RC478 supplies the forward repair. Issue #911 updated.
- [x] Found the additional RC478 missing/null `is_anonymous` JWT claim gap: its `coalesce(...,false)` predicate treats missing/null claim as confirmed, and the existing integration did not cover those cases. Added a forward-only RC932 repair requiring explicit `is_anonymous=false`; generated the timestamped migration through pinned Supabase CLI 2.122.0 as `20261127235334_rc932_mantigo_open_ride_explicit_confirmed_auth.sql` and added PG17 missing/null/true/false tests.
- [ ] PR #1199 is draft and now targets `main` after PR #1196 merged. The focused RC932 PostgreSQL 17 migration/integration workflow passed; the exact-head full 89-version replay and remaining PR checks are still running. Do not merge or apply RC932 to Production before every required check passes.
- [x] Confirmed `preview_commission_backend` uses tenant finance membership without exact business/branch binding; RC467 source fixes after RC464. Issue #884 updated.
- [x] Compared nine selected critical live Edge entrypoints with current main; all nine differ. This is a selected-file comparison, not a full 42-function bundle audit.
- [x] Updated the backup/restore runbook, exact object map, SECDEF inventory and a source validator on current-main branch `docs/backup-restore-current-main-rebase-20261128`. Local-equivalent consistency checks pass: 19 base runbook requirements, 70 current overlay requirements, 32 SECDEF/delegation requirements, 16 object mapping requirements, 14 backlog requirements; no missing strings; 149 unique routine rows; 42 group entries/36 unique objects; 89 migration IDs; both push/PR path triggers.
- [x] PR #1196 merged to `main` as `c32bdb47ff3db2cebf19e38fd3e97f880b8e1f74` after eight workflow groups completed successfully. Its strict 88-version PostgreSQL 17 replay passed; deploy-only steps were intentionally skipped in PR validation.
- [ ] PR #1199 exact-head CI on `main` remains the active merge gate. RC932 focused PostgreSQL 17 tests passed; full 89-version replay is pending completion.
- [ ] Owner-controlled encrypted DB + separate Storage exports, Auth/Vault recovery, independent PG17 restore/rollback and measured RPO/RTO remain NOT VERIFIED.
- [ ] Full chronological DB migration + Edge source/ACL/RLS parity release remains BLOCKED. Do not deploy any admin/payment/MantiGO function individually or apply isolated migrations.
- [ ] Protected Edge `/health` remains NOT CHECKED because `HEALTH_MONITOR_TOKEN` is missing.
- [ ] Real authenticated Google OAuth multi-business E2E remains NOT VERIFIED; issue #96 remains open. Existing browser/VM checks use synthetic identities.
- **Safety:** no Production SQL write/migration, Auth/RLS/GRANT, Storage, Edge deployment, payment, wallet, settlement, or customer/business/ride/financial row mutation was performed during this audit. `docs/SESSION_LOG.md` remains untouched.
- **Directory scope:** Menoufia-specific catalog and OSM work remain cancelled; use existing `Activity → Specialty` sections only. Unverified entries stay hidden `DRAFT / UNVERIFIED`.
- **Release:** `FULL_PLATFORM_GATE=BLOCKED / NOT CERTIFIED`.

---

# Autonomous Progress — MantiqatiX

**Updated:** 2026-11-27  
**Repository:** `islamnagy2022-eng/MantiqatiX`  
**Verified main:** `7e477e25911438f3601574393edc089c14b50c3d`  
**Release status:** `FULL_PLATFORM_GATE=BLOCKED / NOT CERTIFIED`  
**Production boundary:** read-only; no Production database, Auth/RLS/GRANT, Storage, Edge, payment, wallet, settlement, or customer-data mutation.

## 2026-11-27 14:42 UTC — Post-merge Pages and live Production read-back

- [x] Main `7e477e25911438f3601574393edc089c14b50c3d` Pages deployment run [46017699004](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46017699004) completed SUCCESS. Root/legacy rollback/V6 preview, mixed-case catalog routes, and deployed legacy/dashboard/mobile/QR route checks all completed successfully. The separate deployed-origin redirect regression remained intentionally skipped; it is not a pass.
- [x] Refreshed live project identity: `MANTIQATIX FINAL` / `moyhiluyhjsujhwlyeuu`, `ACTIVE_HEALTHY`, PostgreSQL `17.6.1.155`. This was not the inactive DEMO project.
- [x] Direct live migration inventory: 310 rows, latest `20261110150618`. Comparing the current required list of 87 source migration IDs against this inventory returned 0 exact IDs. This is an identity mismatch only; the three previously confirmed exact aliases and actual physical effects must be reconciled separately. Do not synthesize ledger rows or replay aliases.
- [x] Direct read-only SQL catalog recheck: `private.platform_admins` is owned by postgres, RLS enabled, FORCE RLS disabled. `public.is_platform_admin()` is SECURITY INVOKER / `search_path=public`, but still derives root access from any ACTIVE tenant ADMIN/SUPER_ADMIN membership. `public.mnty_can_platform_admin()` remains SECURITY DEFINER / `search_path=public, pg_temp` and delegates to `public.mnty_can('admin',NULL,NULL,NULL)`.
- [x] Current helper blast radius remains 57 `is_platform_admin` policy references across 24 tables, plus five `mnty_can_platform_admin` references across three tables: 62 references / 27 tables. The read-only query found anon EXECUTE denied and authenticated EXECUTE granted for both functions; no policy or grant was changed.
- [x] Latest Edge Function inventory read-back (versions only; not an exact bundle-parity test): `catalog-admin` v20, `catalog-platform-admin` v23, `public-catalog` v11, `public-catalog-directory` v20, `directory-listings` v18, `health` v3; payment/order functions remain at the versions recorded in the release inventory. Known Edge source/dependency parity blockers remain open. `directory-listings` remains intentionally fail-closed.
- [x] No Production SQL, migration, Auth/RLS/GRANT, Storage, Edge deploy, payment, wallet, settlement, or business/customer-data mutation was performed.
- **Release status:** `FULL_PLATFORM_GATE=BLOCKED / NOT CERTIFIED`. Platform-root registry enforcement, chronological migration/physical-effect/alias reconciliation, critical Edge bundle parity, and verified backup/restore/rollback evidence remain blockers. Health Monitor workflow success does not prove protected Edge `/health` was called while `HEALTH_MONITOR_TOKEN` is unavailable.
- **Menoufia:** PR #1182's existing-section/unverified change remains active and its current-main validator passed. PRs #1179/#1180 remain paused and untouched. New rows stay hidden DRAFT / UNVERIFIED; public unclaimed listing publication remains disabled.
- **Next:** continue read-only coordinated release preparation; do not deploy individual admin/payment Edge functions or apply migrations alone. Keep issue #96 open until a real authenticated multi-business E2E passes.

## 2026-11-27 — Current-main checkpoint after PR #1184

- [x] PR #1184 merged to main as `7e477e25911438f3601574393edc089c14b50c3d`; it refreshes the current-main closeout and master execution checkpoint without changing application runtime or Production data.
- [x] Latest main source validations passed: catalog build/type-check, V6 public preview build and bundle-boundary audit, dashboard/employee source contracts, Smart Geo consent/privacy, existing-section/unverified directory validator, Egypt GeoJSON validation, social/contact links, OAuth redirect, public catalog/Qadam smoke, public ad RPC/CORS, directory-disabled fallback and production-gate contracts.
- [x] Same-main module/security workflows passed: Module Professionalization `46017699072`, MantiGO Open Ride Privacy `46017699316`, and Backend-only Module Boundary `46017699349`.
- [x] GitHub Pages run `46017699004` for this main SHA completed deployment and passed production-root, legacy rollback, V6-preview and case-insensitive URL checks. The final deployed-origin dashboard/mobile/QR route browser step was still running at the last read-back; do not mark that final step complete until its conclusion is SUCCESS. The standalone redirect regression was skipped by workflow conditions and is not a pass.
- [x] Menoufia scope remains as directed: PR #1182 removes the dedicated Menoufia catalog CTA and blank intake template, reuses existing activity sections and canonical taxonomy, and counts unverified records within the active geographic filter. The dedicated existing-section/unverified validator passed on current main.
- [x] PRs #1179 and #1180 remain untouched and paused. Do not resume the Menoufia shareable-catalog route or OSM candidate staging unless the owner changes this pause. New admin records remain hidden DRAFT / UNVERIFIED; public unclaimed directory listings remain disabled.
- [x] Reviewed the existing selected-business identity repair from PR #1183: homepage activity label and account workspace code are scoped to the selected active membership/business; static source-contract checks passed. Real authenticated two-business browser journey remains NOT VERIFIED, so issue #96 stays open.
- **Production boundary:** read-only. No Production SQL/migration, Auth/RLS/GRANT, Storage, Edge deployment, payment, wallet, settlement, or customer/business-data mutation was performed.
- **Release status:** `FULL_PLATFORM_GATE=BLOCKED / NOT CERTIFIED`. Last documented live migration-ledger read-back remains 310 rows through `20261110150618`, with 0/87 exact required source-ID matches at 2026-11-27 00:04 UTC. This is an identity discrepancy, not proof every physical effect is absent. Platform-root authorization, schema/RPC/ACL/RLS reconciliation, catalog Edge parity, physical-effect/alias reconciliation and backup/restore evidence remain blockers.
- **Monitoring note:** Production Health Monitor workflow success is not evidence that the protected Edge `/health` endpoint was checked while `HEALTH_MONITOR_TOKEN` is missing; retain this as NOT CHECKED.
- **Next execution:** finish read-back of Pages run `46017699004`; continue the coordinated platform-root/migration/Edge release preparation with read-only Production access; add genuine multi-business E2E coverage before closing issue #96; keep all paused Menoufia candidate/catalog PRs untouched.

## 2026-11-27 — Current-main closeout after PR #1183

- [x] Verified the current `main` head directly: `1b9b343e1521a94fc13e93db06bf810987daa296` (`test(auth): guard selected business identity context`, PR #1183).
- [x] Exact-head GitHub check inventory: 20 checks completed; 18 succeeded, two were intentionally skipped, and zero failed. The skipped entries include the standalone deployed-origin redirect-regression check; do not report that check as passing.
- [x] GitHub Pages deployment run [45943888810](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/45943888810) completed successfully for this `main` head. The deployment workflow's deployed-origin browser step covered the root catalog, legacy/preview routes, case-insensitive catalog URLs, and dashboard/mobile/QR routes.
- [x] PR #1159's RC930 source repair is already merged. It serializes job-application submission against job deactivation and includes disposable PostgreSQL regression coverage. The open Production finding remains unresolved until its coordinated release is completed; no Production migration was run.
- [x] Inspected open continuation PRs. Older RBAC/settings branches (#387/#388/#439/#441/#442) target stale base SHAs and were not merged blindly. The open Monufia activity PRs #1179/#1180 were left untouched under the current pause.
- **Production boundary:** no Production SQL/migration, Auth/RLS/GRANT, Storage, Edge deployment, payment, wallet, settlement, or business/customer-data mutation was performed.
- **Release status:** `FULL_PLATFORM_GATE=BLOCKED / NOT CERTIFIED`. The latest documented read-only migration inventory remains 310 rows through `20261110150618`, with 0/87 exact source-ID matches at the 2026-11-27 00:04 UTC read-back. This is an identity discrepancy, not proof that all physical effects are absent. Authorization, Edge parity, physical-effect/alias reconciliation, and backup/restore evidence remain release blockers.

## Latest verified source work

- PR #1155 merged on 2026-11-26 as `5bc82aa8c2fcb49588764a57e288c1a32c711aa9`.
- PR #1155 adds public activity keyset pagination: 20 activities per page, signed/filter-bound cursors, expiration/tamper/cross-filter rejection, server-side geographic filters, area matching only through the branch-specific public-contact consent projection, and deduplicated explicit “See more” loading.
- Exact PR-head CI for #1155 completed with 28 successes, two expected skipped deployment-only checks, and no failures. Post-merge main checks also passed catalog build, dashboard browser E2E, employee RBAC, public-directory pagination, contact privacy, and the module/financial integration suites. The Pages deployment job was still running at the time of this checkpoint; do not treat it as deployed until its deploy job completes successfully.
- Subsequent verification on 2026-11-27: Pages deployment run [45913948208](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/45913948208) completed successfully. It published the root catalog and verified `/legacy/` rollback, `/v6-preview/`, mixed-case catalog URLs, and dashboard/mobile/QR routes. This verifies the website deployment only; it does not clear the database or Edge release blockers.
- Duplicate pagination PRs #1152 and #1153 were closed after #1155 merged.
- Gallery-viewer PR #1150 was closed as superseded; the change was recreated on current main and merged as PR #1157, commit `9f6824750ab21bb754ad0c0253732f9b49919c64`. It adds the accessible promotional-image viewer, RTL keyboard navigation, Escape/backdrop close, focus containment/restoration, and browser/source-contract coverage. Exact-head CI completed with 28 successes, two expected skips, and no failures, including the dashboard browser E2E.
- Public unclaimed-directory listings remain disabled. Do not enable them until publication/source rights, consent schema/RPC/ACL/RLS, and deployed Edge contracts are verified.

## 2026-11-27 — Latest merged source work after PR #1157

- PR #1163 merged as `77271bcb82eb4f09ee7e6a3eedca23265df76a13`: the disposable Supabase forward-replay workflow now allocates non-conflicting local host ports. Exact-head CI completed 34/34 checks with no failures; the 87-version strict gate and chronological PostgreSQL 17 replay passed. Main replay run: [45918214620](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/45918214620).
- PR #1162 merged as `78deab17b26d528a637e4eedadab34b4185350f0`: `CREATE_BUSINESS` now enforces name length by Unicode code points and requires normalized governorate + markaz values server-side; village remains optional. Exact-head CI completed successfully, including build, dashboard browser E2E, Employee RBAC, and source-contract checks.
- PR #1164 merged as `82eb082bf7afffe349bb50ed20db07a0651bf04e`: subscriber memberships are deduplicated only when user, tenant, organization, business, branch, role, and canonical permission payload all match. Active duplicate rows take precedence; the latest timestamp is used within the same status priority. Different branch and permission scopes remain separate. Account-only detection uses the full pre-deduplication membership set. Node regression tests were added.
- PR #1164 exact-head CI completed 36/36 checks: zero failures, two expected deployment-only skips. The browser run reported `PRIMARY_CATALOG_BROWSER_E2E=PASS` and `ACTIVITY_SHARE_DIALOG_BROWSER_E2E=PASS`: [45918613427](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/45918613427).
- The primary catalog validation for main commit `78deab1` completed successfully, including the dashboard browser E2E. The Pages deployment for that commit was still running at the time of this checkpoint; the post-PR #1164 Pages deployment run [45918953383](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/45918953383) had been queued.
- Production remains read-only. No Production migration, Auth/RLS/GRANT, Storage, Edge deployment, payment, wallet, settlement, or customer-data mutation was made by these merges or CI runs.

## 2026-11-27 — Super Admin control-center resilience

- PR #1169 merged as `db5f015ba2ada4e385f816215671f74b17fa338a`: control-center role/audit RPC flows now release loading/saving states in `finally`, surface rejected network requests, keep audit search explicit rather than firing on every keystroke, and disable duplicate in-flight audit searches.
- Exact-head CI for PR #1169 completed with 33 successful checks, two expected deployment-only skips, and zero failures. Build, dashboard browser E2E, and employee RBAC all passed.
- The merge changed frontend request handling and source-contract tests only. It did not change database schema, Production data, Auth/RLS/GRANT, Edge deployments, payments, wallets, or settlement.
- The merge is not a Production release certification. The production migration/authorization/Edge/backup-restore gates below remain blocked.

## Verified Production release blockers — carried forward from the 2026-11-26 read-only audits

- The latest documented Production migration ledger contains 310 rows through `20261110150618`. The exact required migration-ID match remains 0/87. This is an identity mismatch, not proof that every physical effect is absent.
- Live platform-root helpers remain documented as membership-derived or delegated to broad tenant-admin membership. The private platform-admin registry still requires FORCE RLS and the coordinated helper/policy/caller release. The audited scope is 57 policies across 24 tables plus five policies across three tables.
- Gallery-dependent Edge bundles remain behind current source and depend on coordinated schema/RPC/ACL/RLS changes. Do not deploy `catalog-admin`, `public-catalog`, or `public-catalog-directory` individually.
- Full platform remains **BLOCKED / NOT CERTIFIED**. Backup/restore remains deferred and unverified; disposable CI replay is not Production backup/restore evidence.

## Fresh read-only Supabase recheck — 2026-11-27 00:04 UTC

The connected Supabase project `MANTIQATIX FINAL` is `ACTIVE_HEALTHY` on PostgreSQL 17.6.1.155. Read-only catalog queries reconfirmed:

- Migration ledger: 310 rows; latest version `20261110150618`.
- `private.platform_admins`: RLS enabled, FORCE RLS disabled.
- `public.is_platform_admin()`: SECURITY INVOKER, `search_path=public`, derives global authority from any ACTIVE tenant ADMIN/SUPER_ADMIN membership; it does not read the private registry.
- `public.mnty_can_platform_admin()`: SECURITY DEFINER, `search_path=public, pg_temp`, delegates to `public.mnty_can('admin', NULL, NULL, NULL)`; it does not read the private registry.
- Both helpers are executable by `authenticated`, not `anon`. The issue is the authority semantics for signed-in callers, not public execution.

- Current canonical release contract: 87 required migration versions; direct comparison with the connected 310-row Production ledger found 0/87 exact IDs, while all three declared alias target versions are present. This does not certify physical-effect parity.
- RC929 live order guard recheck: `orders` and `order_status_history` both have RLS and FORCE RLS enabled, anon SELECT denied and authenticated SELECT granted, but the new strict `is_anonymous=false` restrictive policies are absent. RC929 remains unapplied.
- Policy blast radius: 57 policies / 24 tables reference `is_platform_admin()`; five policies / three tables reference `mnty_can_platform_admin()` (62 / 27 combined).

The Supabase Security Advisor returned 94 lint types and 166 counted findings: 157 WARN and nine INFO. Warn categories include 90 RLS-policy role warnings for `anon`, 65 authenticated-callable SECURITY DEFINER functions, one anon-callable SECURITY DEFINER targeted-advertisements RPC, and disabled leaked-password protection. Nine INFO findings flag tables with RLS enabled and no policies. These advisor categories are triage signals, not proof that every listed policy/function is exploitable; inspect each policy predicate, direct grant, caller path, and intended public-read contract before changing it. Do not bulk-revoke or modify policies based only on the lint label.

No SQL write, migration, grant, Auth setting, Edge deployment, or customer-data change was made during this recheck.

## Next execution order

1. Confirm the post-merge Pages deployment and deployed-origin checks for main commit `9f6824750ab21bb754ad0c0253732f9b49919c64`, which includes the gallery viewer.
2. Continue the coordinated Production authorization/migration release preparation; do not weaken the fail-closed migration gate.
3. Continue source-to-live physical-effect and alias reconciliation for all 87 required migrations; preserve the fail-closed gate.
4. Continue the coordinated platform-root sequence (RC464/RC469/RC471/RC484 and dependent policy/caller scope) with disposable PostgreSQL tests and exact production preflight evidence. Do not hot-edit Production helpers or bulk-rewrite policies.
5. Keep Production read-only until the entire migration chain, ACL/RLS, Edge parity, deployed-origin positive/negative tests, and verified backup/restore/rollback gates are complete.

**Non-actions:** no Production migration, Edge Function deployment, payment, wallet, settlement, Auth setting, Storage, or customer/business-data write was performed in this checkpoint.


## Main deployment closeout — 2026-11-27 02:37 UTC

- [x] Confirmed the post-merge GitHub Pages deployment for main commit `38f70c516110566e7a568f268abe45842b77342c` completed successfully (workflow run [45928869346](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/45928869346)).
- [x] Deployment job completed its site composition, Pages artifact upload, GitHub Pages publish, production-root / legacy rollback / V6 Preview checks, and deployed-origin browser checks for catalog URLs and dashboard/mobile/QR routes.
- [x] This verifies the web/Pages deployment for the recorded main commit only. It does not certify Supabase migration application, Edge Function deployment parity, database authorization, payments, wallets, or full production readiness.
- [ ] Continue exact-head review of Super Admin fixes and overview work in PRs #1171 and #1172. Do not merge either until all required checks pass.
- [ ] Keep `FULL_PLATFORM_GATE=BLOCKED / NOT CERTIFIED` until the separate live database migration, ACL/RLS, Edge, privacy, finance, backup/restore and rollback gates are satisfied.
- **Non-actions:** no Production database write, migration, Auth/RLS/GRANT change, Edge Function deployment, payment, wallet, settlement, or customer/business-data mutation was performed as part of the Pages deployment closeout.


## Consolidated project continuation — 2026-11-27 02:59 UTC

- [x] PR #1171 merged: Super Admin stale person selection and refresh-race fix. Exact-head build, dashboard browser E2E, Employee RBAC/PostgreSQL and companion checks passed.
- [x] PR #1172 merged: Super Admin overview is now the default platform-admin landing page with operational KPIs and nine section shortcuts; published-catalog KPI now requires explicit publication, ACTIVE operation and not frozen. Exact-head browser/build/RBAC checks passed.
- [x] PR #1173 merged: recorded the successful earlier GitHub Pages deployment.
- [x] PR #1175 merged as `036c6655b3796d649abd9e603c24f518f8ee361e`: Production Health Monitor now labels the protected Edge `/health` endpoint accurately. The current run [45931207565](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/45931207565) succeeded but explicitly says **Edge /health NOT CHECKED** because `HEALTH_MONITOR_TOKEN` is missing; only the legacy anonymous DB read-only probe passed.
- [ ] Main Pages deployment for `036c6655b3796d649abd9e603c24f518f8ee361e` run [45931067591](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/45931067591) had successful validation but deployed-origin browser route verification was still running at this snapshot.
- [x] Supabase read-only review has been recorded in `docs/audits/PRODUCTION_READ_ONLY_RECHECK_20261127.md`. Main manifest's current canonical required version list is **87**; direct live ledger comparison is 0/87 exact IDs out of 310 live rows. This is an ID gap, not proof all physical effects are absent.
- [x] Direct authorization read-back recorded the latent root-helper defect and the existing RC464 → RC471 → RC484 → RC485 source repair order. Aggregate-only current-state check found no non-registry active OWNER/ADMIN/SUPER_ADMIN and no `permissions.admin=true` overrides; no current unauthorized account/data access is claimed.
- [ ] PR #1176 (current-main version of Supabase read-only audit) must pass exact-head migration replay, Primary Catalog E2E/RBAC, privacy and module checks before merge.
- **Release status:** `FULL_PLATFORM_GATE=BLOCKED / NOT CERTIFIED`. No Production migrations, SQL writes, Auth/ACL/RLS changes, Edge deployments, payments, wallets, settlements, Storage or customer/business data were changed.
- **Owner action:** repository/project owner must configure `HEALTH_MONITOR_TOKEN` as a protected GitHub Actions secret to enable actual protected Edge /health monitoring. Do not paste secrets into chat or commit them.

## 2026-11-27 — Follow-up exact Supabase SQL and Pages verification

- Re-ran a focused read-only SQL check against `MANTIQATIX FINAL`. `private.platform_admins` exists, is owned by `postgres` (BYPASSRLS), has RLS enabled and FORCE RLS disabled. Direct table privileges are denied to anon/authenticated; service_role retains its privileged CRUD grant.
- Re-read both global helper definitions and effective EXECUTE ACLs: `is_platform_admin()` is SECURITY INVOKER / `search_path=public` and still derives from ACTIVE tenant ADMIN/SUPER_ADMIN memberships; `mnty_can_platform_admin()` is SECURITY DEFINER / `search_path=public, pg_temp` and still delegates to `mnty_can('admin',NULL,NULL,NULL)`. Both deny anon, allow authenticated, and deny service_role EXECUTE.
- Fresh RLS predicate inventory: 57 policy references / 24 tables for `is_platform_admin()`, plus five / three for `mnty_can_platform_admin()`; 62 references across 27 unique tables.
- Re-read the current-main 87 required IDs and compared them in one read-only SQL query: live ledger 310 rows through `20261110150618`; exact matches 0/87, missing 87/87. This is an identity mismatch, not proof every intended physical effect is absent.
- Main commit `036c6655b3796d649abd9e603c24f518f8ee361e` Pages deployment run [45931067591](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/45931067591) completed successfully, including root/legacy/preview, case-insensitive catalog URLs, dashboard/mobile/QR deployed-origin checks.
- Updated the read-only audit and reconciliation manifest through PR #1176. No Production SQL/DDL/DML, migration, Auth, GRANT/RLS, Edge, Storage, payment, wallet, settlement, or customer/business-data mutation. Full platform remains **BLOCKED / NOT CERTIFIED**.



## Current-main and live Production read-only checkpoint — 2026-11-27

- [x] Confirmed current `main` head is `5565fcdeba4c1c20048f3cbaac5e9fbdb285acb3`.
- [x] PR #1186 merged at 14:50 UTC and PR #1187 merged at 15:03 UTC. Their selected-business identity and multi-membership browser coverage is now part of `main`.
- [x] Exact-head Primary Catalog validation: build, Professional Dashboard browser E2E, and employee RBAC/PostgreSQL job all passed. GitHub Pages deployment run [46021520393](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46021520393) succeeded; post-deploy root/legacy/preview and browser route checks completed.
- [x] Rechecked Supabase `MANTIQATIX FINAL` using read-only calls. Live ledger remains 310 rows through `20261110150618`; the current manifest requires 87 source versions and an exact-ID comparison found 0/87. Treat this strictly as an identity gap; reconcile aliases and physical effects separately.
- [x] Read-only authorization refresh: `private.platform_admins` exists with RLS enabled but FORCE RLS disabled. `is_platform_admin()` still derives authority from active tenant ADMIN/SUPER_ADMIN membership; `mnty_can_platform_admin()` remains SECURITY DEFINER and delegates to `mnty_can('admin', NULL, NULL, NULL)`. The current predicate inventory is 57 policy references / 24 tables plus five / three, 62 references over 27 tables combined. Both helpers are executable by authenticated and not anon; the registry table SELECT is unavailable to anon/authenticated and available to service_role.
- [x] Refreshed `docs/release/production-migration-reconciliation.json` with the latest-main commit and read-only evidence. No SQL/DDL/DML, migration, Auth setting, grant, RLS, Edge deployment, Storage, payment, wallet, settlement, or customer/business-data mutation was performed.
- [x] At the repository owner's direction, permanently cancelled the separate Menoufia catalog work: closed PR #1179 (shareable catalog route) and PR #1180 (separate ODbL candidate collection/staging). Neither PR was merged. Do not reopen or revive either track.
- [x] Menoufia now uses only the existing activity and medical sections and the existing Activity → Specialty taxonomy. Any newly entered activity remains hidden DRAFT / UNVERIFIED until independently checked and approved. No Menoufia-specific catalog, medical catalog, separate intake template, or OSM staging is authorized.
- [x] The prior non-production ODbL artifact #15170886614 remains temporarily retained by GitHub until its automatic expiry on 2026-12-11; it was not imported, published, or written to Production. The available GitHub connection does not expose artifact deletion. No further collection or artifact generation will occur.
- [x] `docs/SESSION_LOG.md` remains untouched.
- **Release status:** `FULL_PLATFORM_GATE=BLOCKED / NOT CERTIFIED`. Passing frontend/Pages CI does not certify the database migration chain, root authorization, Edge parity, payment/finance, or backup/restore.

## 2026-11-27 — RC930 added to canonical release gate (PR #1190)

- [x] Added RC930 (`20261127010000`) to the canonical migration contract, Production verifier and static release-chain gate. The ordered required source set is now 88 entries; all three lists match exactly and are chronologically ordered.
- [x] Updated the live reconciliation manifest to 0/88 exact required IDs and marked RC930 NOT APPLIED. A direct SQL comparison against the live Production ledger confirmed 88 required IDs, 0 matches, 88 missing; the ledger remains 310 rows through `20261110150618`.
- [x] Updated all active dependent migration-count validators, the current backup runbook and release backlog. Earlier 87-version crosswalks and dated audit reports remain historical snapshots.
- [x] PR #1190 merged as `db2fe846c5ebe49c30b575fe392c780054cfaed3`.
- [x] Exact-head PR CI: 28 checks passed, two expected deployment-only checks skipped, zero failed. RC919/RC930 PostgreSQL 17 behavior tests and two-session concurrency regression passed.
- [x] Post-merge chronological PostgreSQL 17 replay [46070889382](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46070889382) passed using a disposable copy of the captured Production schema checkpoint and all later source migrations in order. This is not a Production migration or backup/restore rehearsal.
- [x] Post-merge Production Health Monitor [46070889338](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46070889338) passed website checks and a read-only legacy-anon database probe. Protected Edge `/health` was **NOT CHECKED** because `HEALTH_MONITOR_TOKEN` is missing.
- [ ] Post-merge primary catalog dashboard browser E2E and GitHub Pages deployment/browser verification are still running at the latest checkpoint.
- **Production safety:** no Production migration, SQL write, Auth/RLS/GRANT, Storage, Edge, payment, wallet, settlement or business/customer-data mutation occurred. `docs/SESSION_LOG.md` remains untouched. Full platform stays **BLOCKED / NOT CERTIFIED**.

## 2026-11-27 21:42 UTC — Fresh post-merge deployment, replay and Production reconciliation

- [x] Refreshed the actual `main` HEAD: `6581ba937f7075987bd1d6055412afb9a73ad44e`. The current canonical Production contract has **88** required migration versions after RC930; earlier 87-version snapshots above are historical and must not be used as the current count.
- [x] Confirmed the live Production migration inventory again: **310 rows**, latest `20261110150618`, no duplicate version identifiers; direct exact-version intersection is **0/88**. The current release manifest remains `VERIFIED_NOT_APPLIED` (88 missing exact IDs). This is an identity gap, not proof that every physical effect is absent.
- [x] Rechecked all three declared aliases against current source and the exact stored SQL in the live ledger: RC424 `20261009010000 → 20261008222845` (7,208 characters), marketing contact `20261027100000 → 20261027041411` (1,114 characters), and directory permission evidence `20261101150000 → 20261101140105` (3,558 characters). All three are exact text matches.
- [x] Re-read physical effects for those aliases: the RC424 digital-page webhook RPC is present with its original signature and service-role-only ACL; the MNTY marketing contact/profile settings exist; and `directory_source_permission_evidence` exists with RLS + FORCE RLS, two indexes, update trigger, client SELECT denied and service-role access. The aliases' source effects are represented, but their three formal migration-ledger repair statuses remain **PENDING**; no history rows were fabricated or written.
- [x] Current-main Pages workflow [46071498722](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46071498722) completed SUCCESS. Deployed-origin case-sensitive fallback, primary catalog browser E2E, professional dashboard desktop/mobile, QR flows, and activity-share dialog keyboard checks passed. Root, `/legacy/`, and `/v6-preview/` were published and verified. 
- [x] Current-main PostgreSQL 17 forward replay [46071498744](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46071498744) completed SUCCESS, including the strict 88-version release contract, ordered replay from the captured disposable schema checkpoint, and tenant-isolation tests. This remains isolated replay evidence, not a Production migration or a backup/restore drill.
- [x] Current-main Production Health Monitor [46071498748](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46071498748) completed SUCCESS for website/root/assets and a read-only legacy-anon database probe. Protected Edge `/health` remains **NOT CHECKED** because `HEALTH_MONITOR_TOKEN` is absent.
- [x] Refreshed the live payment dependency gate: Paymob webhook remains deployed v10; current required provider-order compare is absent in that deployed source; the new atomic standard-failure, subscription-success/failure, MantiGO payment, subscription-claim and five-argument digital-page finalizer RPC contracts remain absent. The old standard-success RPC exists; payment release remains **BLOCKED / NOT CERTIFIED**. No payment replay or live financial operation was performed.
- [x] No Production migration, SQL write, Auth/RLS/GRANT, Storage, Edge deployment, payment, wallet, refund, settlement or customer/business-data mutation was performed. `docs/SESSION_LOG.md` remains untouched.
- **Remaining release blockers:** resolve the 88-version source/ledger history gap without fabricated rows or blind replay; finish exact physical-effect, authorization and Edge parity reconciliation; complete owner-controlled database/Storage/Auth/Vault backup and isolated restore/rollback evidence with measured RPO/RTO; obtain approval for one coordinated release window. Full platform remains **BLOCKED / NOT CERTIFIED**.

## 2026-11-28 00:55 EET — Fresh Production and deployed Edge read-only recheck

- [x] Rechecked the connected Production project `MANTIQATIX FINAL` (`moyhiluyhjsujhwlyeuu`): ACTIVE_HEALTHY, PostgreSQL 17.6.1.155; live migration ledger is 310 rows through `20261110150618`.
- [x] Re-read the canonical release contract from current main: 88 unique, strictly ordered required migration versions. Exact live-ledger ID intersection is 0/88; this is an identity discrepancy, not proof that every physical effect is absent. The three declared historical alias targets are present; no ledger entries or migration history were written.
- [x] Read-only SQL reconfirmed `private.platform_admins` RLS ON / FORCE RLS OFF; `is_platform_admin()` remains membership-derived; `mnty_can_platform_admin()` remains a broad SECURITY DEFINER delegation. The known blast radius is 62 policy references across 27 tables.
- [x] Enumerated 42 live Edge Functions and compared the deployed entrypoint bytes for nine critical functions with current-main tracked files: `catalog-admin`, `catalog-platform-admin`, `payment-intent`, `paymob-webhook`, `order-create`, `financial-journal`, `subscription-payment-intent`, `digital-page-payment-intent`, and `settlement-financial-atomic`. All nine selected entrypoints differ. The supplemental `deno.json` for `settlement-financial-atomic` matches. This is code parity evidence, not proof of a specific exploit.
- [x] Created read-only audit report: `docs/audits/PRODUCTION_EDGE_READONLY_RECHECK_20261128.md`.
- [x] No Production SQL/migration, Auth/RLS/GRANT, Storage, Edge deployment, payment, wallet, settlement, or customer/business-data mutation occurred.
- [ ] Complete exhaustive physical-effect and all-bundle Edge dependency reconciliation; resolve root authorization and payment dependencies only through a coordinated, tested release.
- [ ] Owner-controlled encrypted DB + Storage backup, retrieval/integrity verification, Auth/Vault recovery and an independent PostgreSQL 17 restore/rollback with measured RPO/RTO remain NOT VERIFIED.
- **Health:** protected Edge `/health` remains NOT CHECKED because `HEALTH_MONITOR_TOKEN` is missing.
- **Directory scope:** keep the Menoufia-specific catalog and OSM collection cancelled; use existing Activity → Specialty sections only. New unverified rows remain hidden DRAFT / UNVERIFIED.
- **Release:** `FULL_PLATFORM_GATE=BLOCKED / NOT CERTIFIED`. Do not deploy admin/payment Edge functions individually or blindly replay Production migrations.

---

## 2026-11-28 01:03 EET — Complete Production SECURITY DEFINER inventory

- [x] Direct read-only public-schema routine catalog: 149 SECURITY DEFINER functions owned by postgres; 65 effective authenticated EXECUTE, one effective anon EXECUTE (`get_mnty_targeted_advertisements`), 28 empty function search_paths, 121 non-empty, and zero unset.
- [x] Within the 65 authenticated-executable functions, 18 use an empty path and 47 a non-empty path. The sole anon-executable public advertising RPC has an empty path and remains an intentionally narrow public-read contract for individual review.
- [x] Current Supabase Security Advisor returned 166 findings (157 WARN, 9 INFO): 90 anonymous-Auth policy warnings, 65 authenticated SECURITY DEFINER warnings, one anon SECURITY DEFINER warning, nine RLS-enabled/no-policy INFO and leaked-password protection disabled.
- [x] Updated Issue #98 with the full aggregate and the requirement for function-by-function caller/body/tenant/ACL review; no blanket revoke or function change was made.
- **Safety:** read-only inspection only. No production database, function, policy, grants, Auth, Edge, Storage or business/customer data changed.
- **Status:** the 65-function exposure surface remains IN PROGRESS / NOT VERIFIED for intended caller and behavior classification; do not equate an Advisor warning or non-empty search_path with a confirmed exploit.


## 2026-11-30 — Post-merge execution update

- [x] PR #1230 merged to `main`: `050624992b5b2fbf38609ccb88d2ecda3289e918`.
- [x] Main Pages deployment [46350564493](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46350564493) completed SUCCESS; production root, legacy rollback, V6 Preview, mixed-case catalog routes, and deployed legacy/dashboard/mobile/QR browser checks passed.
- [x] Main primary catalog build, dashboard browser E2E and employee RBAC PostgreSQL jobs passed in [46350564445](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46350564445).
- [x] Main forward migration replay [46350564541](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46350564541) passed on an older 283-row isolated checkpoint. It is not the 315-row live Production checkpoint and does not verify backup/restore.
- [x] Production Health Monitor [46350564598](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46350564598) failed closed due to missing GitHub `HEALTH_MONITOR_TOKEN`; the Edge endpoint was not called and the service-role database probe was not verified.
- [x] Read-only deployed Edge inspection found `health` ACTIVE v3 still runtime-only and unauthenticated; current main source is token-protected and performs a minimal service-role DB read. Deploy parity remains pending.
- [ ] Owner must set the same high-entropy `HEALTH_MONITOR_TOKEN` in GitHub Actions and Production Supabase Edge Function Secrets; deploy the reviewed health source; verify the authenticated `service_role_read_only` response; rerun the monitor.
- **No Production mutation:** DB, migrations, Auth, RLS/GRANT, Storage, Edge, payments, wallet, settlement, and customer/business data were not changed. Full platform remains **BLOCKED / NOT CERTIFIED**.


## 2026-11-30 — MantiGO scheduler authorization and Advisor recheck

- [x] Fresh read-only Production metadata confirms `pg_cron` 1.6.4 and `pg_net` are installed. The only active cron job is `mnty-cleanup-unused-catalog-media` (hourly); no MantiGO expiration job exists.
- [x] Aggregate-only query found two MantiGO rides still `OPEN` / `OPEN_FOR_BIDS` older than 24 hours. No ride/customer rows or identifiers were selected.
- [x] Live `expire_stale_mantigo_rides_backend(uuid,integer)` remains SECURITY DEFINER, `search_path=public`, authenticated EXECUTE=true / anon=false / service_role=false. Its live body still accepts broad tenant roles for global expiration. No function was invoked.
- [x] Confirmed current `audit_logs.actor_user_id` is NOT NULL and the inspected audit schema has no explicit system-actor marker. Automated expiration therefore needs an approved machine-actor/audit design; do not fabricate a human UUID.
- [x] Direct migration read-back: live ledger 315 rows through `20261128075604`; RC464, RC469, RC471, RC484 and RC485 exact versions are still absent. Existing main source repairs and PostgreSQL tests are not deployed Production evidence.
- [x] Fresh Supabase Advisors: 65 authenticated SECURITY DEFINER, one anon SECURITY DEFINER, 92 anonymous-sign-in policy notices, 10 RLS/no-policy INFO, one leaked-password-protection warning; performance counts 375 RLS initplan, 132 unindexed FKs, 65 unused indexes and 28 multiple permissive policies. No bulk policy/ACL/index change.
- [x] Added `docs/audits/PRODUCTION_MANTIGO_SCHEDULER_ADVISOR_RECHECK_20261130.md` with current evidence and safe release order; added fresh evidence to issues #92, #98 and #599.
- [ ] Keep the scheduler disabled until RC464 → RC469 → RC471 is released as part of the full backed-up chronological migration bundle, and the owner approves a distinct least-privilege system actor, audit representation, notification semantics, idempotency, alerting and retry design.
- **Production boundary:** read-only. No ride change, function invocation, cron change, migration, Auth/RLS/GRANT, Edge deployment, payment, wallet, settlement, notification, or business/customer mutation occurred.
- **Release:** `FULL_PLATFORM_GATE=BLOCKED / NOT CERTIFIED`.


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


### 2026-12-01 — Pages workflow assertion correction

- Current PR #1234 branch `fix/catalog-api-business-branch-scope-20261130`; source fix commit `a9b24436c44414c1ac3a271cea8ef142f6215d76`.
- Exact-head Deploy MantiqatiX Web validation failed in the Pages artifact composition checks. Source comparison showed the legacy build is explicitly built with `VITE_BASE_PATH=/MantiqatiX/legacy/`, while the composition assertion incorrectly expected `/MantiqatiX/config.js` in `legacy/index.html`.
- Corrected only that assertion to `/MantiqatiX/legacy/config.js`; this is a CI contract fix, not a production artifact/deployment.
- Before correction, Vercel Preview Isolation and Catalog Admin CORS Boundary passed; live DEMO CORS preflight test passed. Employee RBAC PostgreSQL passed. Primary catalog browser E2E/build and forward migration replay were still running. Deploy workflow's deployment job was skipped because validation failed.
- Exact-head rerun for `a9b24436...` is required. PR remains open/unmerged; Production unchanged. No migration, deploy, merge, or production mutation.


### 2026-12-01 — Exact-head CI green after Pages assertion fix

- Latest PR #1234 head verified: `4871b07d2a6c25a41a78b8e402a277c6e632e767` (branch `fix/catalog-api-business-branch-scope-20261130`).
- All 19 workflows on this exact head completed successfully, including Primary Catalog Frontend Validation (build, employee RBAC PostgreSQL, browser E2E), forward migration chain replay from production schema checkpoint, Vercel Preview Isolation, Catalog Admin CORS Boundary, and Deploy MantiqatiX Web validation + deployed-origin redirect regression.
- The Pages deploy job is **skipped** for this PR run; CI success is not a production deployment. PR remains open/unmerged. Production unchanged.
- Still required: populated disposable DEMO owner/staff/customer smoke tests, fresh full 89-source migration reconciliation, and documented production backup/restore/rollback/release gate. No production migration or deploy performed.
