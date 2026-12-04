# MantiqatiX — Project Source-of-Truth Map
**Inventory date:** 2026-12-04  
**Purpose:** prevent parallel repositories, old AI Studio exports, historical reports, and live cloud state from being treated as interchangeable.

> This is a source inventory, not a release certificate. A source is authoritative only for the layer it actually controls and only after its current state has been verified.

## 1. Source hierarchy by layer

| Layer | Current source | What it is authoritative for | Limits |
|---|---|---|---|
| Production identity, permissions, and data | Supabase Production project `moyhiluyhjsujhwlyeuu` | Live PostgreSQL schema, Auth, RLS, grants, deployed Edge Functions, stored data | Do not infer the source migration chain from the current schema alone. |
| Isolated verification | Supabase DEMO project `lkijdgqanbqjudiducjt` | Disposable fixtures and rollback-only tests | Its 17 applied migrations are not a Production replay baseline. |
| Deployment-connected application source | GitHub `MantiQatiX/Manty` | Vercel project `mnti-demo`, Pages workflow, `apps/catalog-frontend`, current application code and migration source tree | Production release still depends on exact-head CI, migration reconciliation, and deployment verification. |
| Parallel repository | GitHub `MantiQatiX/mantiqatiX` | Separate code/proposal history, including PRs #169 and #176 | Not the repository currently linked to the Vercel project. Its four migration files are not the full migration source for the deployed application. Do not apply its proposal SQL directly to Production. |
| AI Studio R7 export | Uploaded `bizcatalog-manager (11).zip`, AI Studio app `e1f944a4-772e-480a-b554-0777f7e9bc47` | Historical UI, components, assets, product behavior, Android wrapper reference | Not authoritative for Production APIs, database, migrations, security policy, or release status. Use selective comparison only. |
| R7 reports inside the export | `MANTIQATIX_MASTER_FINAL_REPORT.md`, `DATABASE_SECURITY_REPORT.md`, `RELEASE_MANIFEST_R7.json`, etc. | Historical assertions and design intent | Claims such as 23/23 gates and 99/99 tests are not independently verified by this inventory. They must not be used as current CI evidence. |
| Operational instruction | Uploaded `الامر-التقني.txt` | Execution order, source preservation, Supabase authority, release guardrails | R6 was not included in the current upload set; only the R7 archive was directly inspected here. |

## 2. R7 archive audit

The uploaded ZIP is an AI Studio export dated 2026-11-11 in its archive metadata. Its SHA-256 is `210da1638eb9b1f02c9db9d27ff5ef14d22bd497fec8b2fc8d9ada0f98df2d8b`; the archive contains 233 files, 37 directory entries, 99 files under `src/`, a React/Vite application, an Android WebView wrapper, a 158 KB root `server.ts`, and historical reports.

### Verified inconsistencies

1. **Wrong Supabase project reference in the R7 export.**  
   The R7 manifest, architecture report, schema report, `.env.example`, and `server.ts` use `moyhiluyhjsujhwlyweuu`. The connected Production project is `moyhiluyhjsujhwlyeuu` (without the extra `w`). The export must not be allowed to select a Supabase project by its stale default.

2. **Conflicting persistence authority.**  
   R7 describes a “Dual-Engine” architecture with a local JSON file at `.data/production-live-db.json` as the authoritative server store, while also describing Supabase as a cloud database. The supplied `server.ts` reads/writes this local JSON file and separately contains Supabase synchronization paths. This conflicts with the current project rule that Supabase is the source of truth. The archive does not contain the referenced live `.data/production-live-db.json` or `.env.local`.

3. **Historical database/security reports are not current policy.**  
   The R7 `DATABASE_SECURITY_REPORT.md` contains broad examples such as public product reads with `USING (true)`, public order inserts with `WITH CHECK (true)`, and admin authorization based on a JWT role claim (`super_admin`). Those examples are not acceptable substitutes for the currently deployed tenant/business/branch authorization model or the private platform-admin registry.

4. **Release claims are not reproducible evidence.**  
   The R7 report claims 23/23 release gates and 99/99 tests, but the archive does not include exact CI run IDs, a verified deployed commit, a current migration replay, or a Production-equivalent restore record. The ZIP has 15 TypeScript test files with 99 `test`/`it` declarations, but `package.json` has no test script and the archive contains no `node_modules`; the historical 99/99 report therefore cannot be reproduced from the supplied package as-is. The only SQL file creates 7 tables and 7 RLS policies, while the schema report describes 11 relational tables and the final report refers to 24 local JSON tables. These are historical claims, not current pass results.

5. **Hardcoded fallback secrets and unauthenticated service-role routes exist in the R7 server.**  
   `server.ts` contains fixed fallback values for `PAYMOB_HMAC_SECRET`, `SESSION_JWT_SECRET`, and `BACKUP_ENCRYPTION_SALT`; their values are intentionally not reproduced here. The `POST /api/supabase/sync` and `POST /api/supabase/pull` handlers ignore the request identity, do not call `auth.getUser` or verify a caller JWT, and select `SUPABASE_SERVICE_ROLE_KEY` when present. If this server was ever deployed with those fallbacks, treat them as compromised and rotate the affected credentials. The archive's `.env.example` has blank placeholders, but that does not neutralize hardcoded fallbacks in `server.ts`.

### Permitted use of the R7 archive

- Compare visual structure, Arabic copy, activity/specialty taxonomy, catalog workflows, mobile behavior, and Android wrapper requirements.
- Reuse individual UI components or assets only after checking license/provenance, current behavior, accessibility, and integration contracts.
- Do not copy the R7 local-JSON persistence engine, old project ref, historical RLS examples, payment code, secrets/configuration, or migration claims into the live application.
- Preserve the archive unchanged as a historical source artifact.

## 3. Migration source reconciliation

The deployment-connected repository is `MantiQatiX/Manty`, not the parallel `MantiQatiX/mantiqatiX` repository.

Read-only comparison on 2026-12-04:

| Item | Count |
|---|---:|
| Production applied migration rows | 328 |
| DEMO applied migration rows | 17 |
| `MantiQatiX/Manty` main migration SQL files | 259 |
| Exact Production version IDs represented in Manty main | 41 |
| Production rows with a same-name file (regardless of version) | 128 |
| Production migration names with no same-name file in Manty main | 200 |
| DEMO exact version matches in Manty main | 0 |
| DEMO same-name matches in Manty main | 1 |
| Migration SQL files in the parallel `MantiQatiX/mantiqatiX` main tree | 4 |

A same-name file with a different version is not automatically the same migration. The 287 Production rows without an exact version match are a reconciliation count, not proof that all 287 SQL bodies are absent from Git history.

The authoritative focused recovery work is [Manty PR #1245](https://github.com/MantiQatiX/Manty/pull/1245). Its current description records a 0/89 exact match for its required source-version subset and 11 later live Production SQL statements recovered character-for-character. Keep using that PR as the migration recovery track; do not create duplicate history rows or infer missing migration bodies from the current schema.

## 4. Deployment and runtime map

- Vercel project `mnti-demo` is linked to `MantiQatiX/Manty`.
- The intended Vite app is `apps/catalog-frontend`; the repository root package is not the Vite app.
- Vercel Preview must use only the DEMO project, must fail closed for Production/unclassified Vercel environments, and must remain SSO-protected.
- The Vercel project build settings were updated to root `apps/catalog-frontend`, install `npm ci --no-audit --no-fund`, build `npm run build`, output `dist`. A fresh build has not verified those settings because Vercel returned HTTP 402 `api-deployments-free-per-day` with a 24-hour retry window.
- The previous failed Vercel deployment predates that settings update. Do not treat it as a test of the repaired build.
- The Pages workflow's V6 CORS audit exposed source drift: browser Origin serialization uses lowercase `https://mantiqatix.github.io`, while 27 current-main Edge Function source files used mixed-case host text. Read-only inspection of Production Edge Functions confirmed the critical deployed versions already use the lowercase origin (`api` v20, `public-catalog-directory` v26, `directory-listings` v20, `catalog-admin` v34). Production `api` v20 also contains registry-only platform-admin authorization not present in current main, proving additional source drift. No Edge Function deployment is required solely for this casing reconciliation; never deploy the older mainline function sources until P0/P1 reconciliation is complete. PR #1262 aligns the repository sources and adds a static source-contract validator; live Production CORS probes remain enabled on PRs and main.
- The separate issue [mantiqatiX #142](https://github.com/MantiQatiX/mantiqatiX/issues/142) records a GitHub Pages source-setting problem for that repository. Verify the Pages source setting on the actual repository that owns the public site; no Pages setting was changed during this inventory.

## 4.1 2026-12-04 follow-up — Pages ownership and canonical path remain unresolved

A second read-only check found three distinct GitHub Pages paths that must not be conflated:

- GitHub repository metadata for the deployment-connected `MantiQatiX/Manty` repository advertises `https://mantiqatix.github.io/Manty/`.
- The `Manty` Pages workflow defines the catalog project path as `/MantiqatiX/` and validates the composed root plus `/legacy/` rollback alias. The actual GitHub Pages source setting has not been independently read through the available repository metadata; do not treat a successful build as proof of a live deployment.
- The separate `MantiQatiX/mantiqatiX` repository owns the old public path `https://mantiqatix.github.io/mantiqatiX/`. Its open P0 issue #142 reports that the public URL serves branch-root TSX HTML while a custom Vite artifact is built, and that the automatic Pages/Jekyll workflow also runs. The custom workflow run `47223129223` and dynamic Pages run `47223126340` both reported success; that does not prove the public response is serving the Vite artifact.

The paths `/Manty/`, `/MantiqatiX/`, and `/mantiqatiX/` are not interchangeable. The parallel `mantiqatiX` repository contains the historical R7 app and is not the Vercel-connected source. Do not switch its Pages source to GitHub Actions while its workflow still builds the R7 root package. If that repository is selected as the public deployment target, its workflow must first build `Manty/apps/catalog-frontend` and publish only the built artifact. The Pages source setting itself requires an owner/admin change and was not changed.

**Release blocker:** the Pages workflow and OAuth smoke tests currently target `https://mantiqatix.github.io/MantiqatiX/`, but the repository's live Pages source setting has not been independently verified. Keep Production deployment blocked until the actual Pages source and deployed URL are confirmed.

## 5. Current engineering work and release gates

| Workstream | Current evidence | Release state |
|---|---|---|
| Migration reconciliation and order RPC actor security | Manty PR #1245; read-only live checks, 11 exact SQL recoveries, PostgreSQL behavioral workflows still pending | **Blocked** |
| Vercel Preview isolation | Manty PR #1249 restores DEMO-only build/runtime guards and adds tests; fresh deployment unavailable due Vercel API quota | **Unverified** |
| Pages origin/config-path and canonical URL repair | Manty PR #1262; lower-case browser origin across Edge Function source, Vite base-aware config path, canonical-host normalization and root/legacy asset assertions | **Draft; exact-head CI pending; live Edge deployment and Pages source verification required** |
| Catalogue RPC and business/branch RLS proposals | Parallel `MantiQatiX/mantiqatiX` PRs #169/#176 and associated proposal SQL | **Review-only; not Production migrations** |
| MantiGO settlement accounting | Separate issue in the parallel repository documents a static commission reconciliation mismatch; Production currently has no MantiGO ledger rows in the inspected table | **Do not change financial behavior without finance approval** |
| SECURITY DEFINER inventory | Production advisor reports 69 authenticated-executable SECURITY DEFINER functions and one anon-executable function; review is required, not blanket revocation | **P1 audit open** |

## 6. Production readiness evidence from the latest live reconciliation

The 2026-12-03 read-only Production checkpoint recorded in [PR #1245](https://github.com/MantiQatiX/Manty/pull/1245) is **BLOCKED / NOT CERTIFIED**:

- Production migration ledger: 328 rows through `20261203195847`.
- The 89 required release source-version IDs have 0 exact matches in the live ledger. Eleven later live SQL statements have been recovered byte-for-byte into source files, and two aliases were mapped; these recoveries do not satisfy the separate 89-version release contract.
- Eight critical Edge Function entrypoints were compared in the latest checkpoint: only one was byte-identical to current main and seven remained mismatched. Do not deploy isolated Edge functions without their matching database/ACL contracts.
- Payment/finance end-to-end remains unverified. The inspected orders, payment intents/events, subscription intents, digital-page payment events, and MantiGO ledger tables were empty; no Paymob sandbox payment, callback replay, refund, settlement, or journal posting was performed. Empty tables are not proof of payment safety.
- Financial journal schema prerequisites RC449A/RC450 remain absent in the checkpoint; current journal and payment processors have source/live drift.
- A real backup/restore rehearsal is not verified: no Production DB/Storage export, off-site retrieval, Vault recovery, separate-project PostgreSQL 17 restore, measured RPO/RTO, or rollback rehearsal was completed. A schema checkpoint is metadata, not a backup.
- Supabase Auth leaked-password protection was reported disabled in the latest advisor snapshot. The connected toolset did not expose an authorized Auth-setting mutation path; no setting was changed.
- Production database, Auth, Storage, Edge Functions, payments, balances, and customer/business records were not mutated during these checks.

These findings are release blockers even if frontend CI becomes green. Resolve them through the coordinated migration recovery, verified restore rehearsal, exact Edge/database parity, payment sandbox E2E, and Auth security settings before any Production promotion.

## 6.1 2026-12-04 live Production preflight — read-only

A fresh catalog/Advisor read against the connected Production project confirmed:

- `public.is_platform_admin()` remains SECURITY INVOKER with `search_path=public` and currently derives admin status from ACTIVE `public.user_memberships` ADMIN/SUPER_ADMIN rows. RC933 remains a source-only candidate; it has not been applied.
- The live policy catalog contains 57 policy references to `is_platform_admin()` across 24 tables.
- `private.platform_admins` currently contains one registry row, has RLS enabled but FORCE RLS disabled, and has no anon/authenticated table privileges (including TRUNCATE, REFERENCES, TRIGGER, and MAINTAIN). The `anon` role also has no `private` schema USAGE. RC933's planned FORCE RLS and registry-backed helper still require isolated migration tests and exact-head CI.
- The public schema currently has 156 SECURITY DEFINER functions: one is executable by `anon`, 69 by `authenticated`. These are inventory counts, not a blanket-revocation recommendation.
- The Security Advisor reports 92 Anonymous Access Policy findings. Catalog review shows a mixture of explicit deny policies and intentional public SELECT-only active/published reads; classify each policy by predicate and data exposure rather than revoking all 92.
- Ten public RLS-enabled tables have no policies and also have no anon/authenticated table grants in the checked ACLs. They are fail-closed at the current client boundary, but require an application-coverage review.
- Auth leaked-password protection remains disabled. No authorized Auth-setting mutation tool is available in this connector; no setting was changed.
- Migration ledger remains 328 rows through `20261203195847`.

This was a read-only checkpoint. No Production database, Auth, Edge Function, Storage, payment, or business data was mutated.

## 7. Non-negotiable release guardrails

1. Supabase Production remains the authority for identity, permissions, and business data.
2. Never promote DEMO or an unverified Preview bundle to Production.
3. Never apply a proposal SQL file directly to Production.
4. Never run `supabase db push` until the full source migration history and clean staging replay are reconciled.
5. Never blanket-revoke the 69 authenticated SECURITY DEFINER functions; inspect each function and its call graph.
6. Never change real balances, settlements, payment state, or financial journal entries without explicit finance-owner approval.
7. Do not merge or promote based on old CI runs. Every release gate must refer to the exact head SHA.
8. Keep R7 originals and backups unchanged; record selective component reuse and its tests.

**Current verdict:** source inventory improved, but MantiqatiX is not certified for Production release. The next highest-priority work is exact migration-source recovery and exact-head CI, while independent Preview and Pages fixes continue without touching Production.
