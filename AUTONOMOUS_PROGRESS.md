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


## 2026-11-28 12:45 UTC — DEMO admin PR #1216 verification

- [x] Exact PR head `12a55ce05d3f6cbf358a95021f1360a2b30f8d1c`: all 15 workflow runs completed successfully, including clean chronological PostgreSQL 17 replay and primary catalog build/RBAC/dashboard browser E2E.
- [x] `catalog-platform-admin` on DEMO is ACTIVE v1; deployed entrypoint matches branch source byte-for-byte and both shared modules are deployed.
- [x] DEMO registry remains at 0 platform administrators with RLS + FORCE RLS; helper EXECUTE ACL and empty search_path match the intended contract.
- [ ] DEMO migration history still needs CLI repair for `20261128112652`; live ACL effect is already present. Use the explicit DEMO-targeted command from the audit and verify remote history; do not hand-edit the ledger.
- [ ] Direct Pages/Edge HTTP checks are blocked before HTTP by DNS resolution failure in this execution environment.
- [ ] Authorized operator must select a separate confirmed DEMO Auth identity before platform-root UI access can be validated.
- **Boundary:** PR remains Draft, Pages deploy job skipped, Production unchanged; full platform remains **BLOCKED / NOT CERTIFIED**.


## 2026-11-28 — PR #1216 DEMO admin compatibility follow-on

- [x] Revalidated application-code head `1dfcef0cab2725f70d19e5d1d2df35bec14e0e2b`: all 15 PR workflow runs passed, including chronological PostgreSQL 17 forward replay, frontend build/RBAC and the browser E2E, which includes Professional Dashboard and mocked Super Admin Control Center scenarios.
- [x] DEMO Edge HTTP smoke passed in Pages workflow run [46145201046](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46145201046): approved Pages-origin preflight, anonymous POST rejected with `401 AUTH_REQUIRED`, and unapproved origin rejected with `403 ORIGIN_NOT_ALLOWED`. No authenticated platform-admin action was attempted.
- [x] PR Pages validation and the existing live-origin redirect regression passed. The Pages `deploy` job was skipped because this is a Draft pull request; no new GitHub Pages publication occurred.
- [x] Updated the DEMO admin audit and bootstrap runbook with the actual HTTP result, the distinction between mocked Super Admin browser coverage and live DEMO identity-backed authorization, and Supabase migration-repair commands for repository-pinned CLI 2.122.0 and CLI v3+.
- [ ] DEMO history still lacks version `20261128112652` although its SQL ACL effect is already present and the ordered source replay passes. An authorized operator must run the documented, interactive, DEMO-only `supabase migration repair` and verify the four migration versions. Do not edit the internal ledger manually.
- [ ] No approved DEMO Auth identity has been selected; `private.platform_admins` remains at 0 rows. Mocked Super Admin UI scenarios passed; live DEMO identity-backed acceptance must wait for explicit operator approval of the exact DEMO Auth UUID.
- [ ] The latest follow-up commits after application-code head `1dfcef0...` are documentation-only; GitHub Actions reruns were started on the documentation-updated branch head and must finish before treating the newest branch commit as fully green.
- **Production boundary:** no Production database, Auth, RLS/GRANT, Storage, Edge, deployment, payment, wallet, settlement, or customer/business data was changed. PR #1216 remains Draft and unmerged. Full platform release remains **BLOCKED / NOT CERTIFIED**.


## 2026-11-28 17:41 UTC — DEMO permission and release recheck

- [x] Read-only Supabase project check: `MantiqatiX-DEMO` remains `ACTIVE_HEALTHY`.
- [x] Confirmed the live migration ledger contains `20261128112058`, `20261128112119`, and `20261128112653`; `20261128112652` is still absent. These are distinct migrations: `12652` defines the helper EXECUTE ACL contract, while `12653` sets an empty search_path. The ACL effect from `12652` is already present. Only the interactive DEMO-targeted CLI migration-history repair remains; no SQL replay or direct ledger write is permitted.
- [x] Read-after-read ACL verification: `mnty_active_membership` and `mnty_can` deny EXECUTE to `PUBLIC`/`anon`, allow `authenticated`, and both have empty search_path.
- [x] RLS fail-closed check: all six Advisor tables have RLS enabled, zero policies, and direct `anon`/`authenticated` SELECT, INSERT, and UPDATE privileges are false. No blanket policy or grant change is warranted.
- [x] Focused DEMO SECURITY DEFINER review: platform-admin RPCs inspected enforce a non-anonymous authenticated actor and protected `private.platform_admins` membership; `mnty_business_employee_list` delegates to its scoped helper, and `mnty_can` derives membership through `mnty_active_membership`. The single anon-executable `get_mnty_targeted_advertisements` remains a public-read contract limited to active, approved, in-window advertisements with a bounded result limit. This focused pass did not establish an authorization bypass; it is not a complete semantic audit of every SECURITY DEFINER routine.
- [ ] Supabase Advisor still reports 36 authenticated-executable SECURITY DEFINER functions for continued function-by-function review and leaked-password protection disabled. No blanket revoke was performed. Auth configuration must be completed by an authorized project owner; no Auth configuration write was available in this execution.
- [x] PR #1216 head `65cb172173edf3eb5a8436d94c37a03f97d9106b`: associated workflow validations completed successfully. The Pages `validate` job passed, while Pages `deploy` was skipped because PR #1216 is Draft; no new GitHub Pages publication occurred.
- **Boundary:** documentation/audit only; no DEMO data, grants, RLS policies, Auth settings, Edge Functions, or Production resources were changed. PR #1216 remains Draft and unmerged. Live DEMO admin identity acceptance and the migration-history repair still require authorized operator action. Full platform release remains **BLOCKED / NOT CERTIFIED**.


## 2026-11-28 18:17 UTC — Atomic activity-module settings and audit closure on development branch

- [x] Added `supabase/migrations/20261128175538_activity_module_settings_atomic_audit.sql`: registry-guarded SECURITY DEFINER RPC, empty search_path, advisory transaction lock, safe partial-settings merge, and activity-level audit insert in the same transaction.
- [x] Updated `catalog-platform-admin` source so `SAVE_SETTINGS` calls the database RPC with the requesting user's JWT. Missing RPC/dependencies fail closed with HTTP 503; the RPC checks `auth.uid()`, non-anonymous state, and `private.platform_admins`.
- [x] Added PostgreSQL behavior coverage for root authorization, non-root denial, partial patch preservation, audit-row creation, and rollback of the settings write when an audit trigger deliberately fails.
- [x] Kept `ACTIVITY_MODULE_ADMIN_WRITE_ENABLED = false`. The editor and browser E2E remain read-only until the matching migration/Edge Function are deployed and verified on live DEMO; no UI save request is sent while this gate is false.
- [x] Exact application-code head `a1db57b5ad83e4ba3dd581bf16602dc9650d75c4`: all 21 associated GitHub Actions runs completed successfully. Primary Catalog Frontend Validation passed (build/type-check, employee RBAC PostgreSQL test, and dashboard browser E2E); Pages workflow validation passed while its deploy job was skipped because PR #1216 remains Draft.
- [x] Isolated PostgreSQL 17 forward replay applied 138 migrations in timestamp order, including the new atomic settings migration. `supabase/tests/demo_admin_control_center_compatibility.sql` returned `DEMO_ACTIVITY_SETTINGS_ATOMIC_AUDIT_AND_ROLLBACK=PASS`; the test also confirmed non-root denial and partial-patch preservation. This is isolated CI evidence, not a change to live DEMO or Production.
- [x] Updated the DEMO bootstrap runbook with a guarded dry-run sequence for the new migration and the one-function deployment order. It explicitly stops if the remote preview contains anything beyond the single new migration.
- [ ] Live DEMO still requires the interactive CLI-only repair for migration history `20261128112652`, followed by a complete migration-list/dry-run reconciliation before applying the new migration. Do not blindly run `db push` or `migration up`.
- [ ] Live DEMO `catalog-platform-admin` remains ACTIVE version 1; the new RPC migration and updated Edge source have **not** been deployed. The platform-admin registry still contains zero identities. An authorized owner must approve the exact confirmed DEMO Auth account before registry bootstrap and authenticated acceptance testing.
- **Boundary:** PR #1216 remains Draft and unmerged. Pages `deploy` job was skipped; no Pages publication, DEMO schema/Edge deployment, Auth change, or Production mutation occurred. Full platform Production gate remains **BLOCKED / NOT CERTIFIED**.


## 2026-11-28 18:21 UTC — Fresh read-only DEMO migration inventory

- [x] Supabase migration listing for `lkijdgqanbqjudiducjt` returned 11 recorded versions: eight older DEMO-specific entries plus `20261128112058`, `20261128112119`, and `20261128112653`.
- [x] Confirmed `20261128112652` remains absent from the live history despite its ACL effect being present, and `20261128175538` (the new atomic settings migration) is also absent.
- [x] Confirmed the live `catalog-platform-admin` function remains ACTIVE v1 with the previous activity-write fail-closed guard; the new RPC-based source has not been deployed.
- [ ] Do not run a broad `db push` or `migration up` on this live DEMO. The repository's isolated replay applies 138 migrations, while the current live ledger contains 11 entries. A dry-run must show exactly the single new migration and no other historical or unrelated changes before any operator-approved push; otherwise stop and reconcile migration drift separately.
- **Boundary:** this was read-only inspection. No live migration, Edge Function, Auth identity, table data, or Production resource changed.


## 2026-11-28 18:23 UTC — Exact source migration inventory versus live DEMO ledger

- [x] Compared every `supabase/migrations/*.sql` filename on the checked branch with the live DEMO migration listing.
- [x] Source has 264 migration SQL files / 258 distinct 14-digit versions. Live DEMO has 11 ledger entries. Only 3 version identifiers match exactly; 255 source version IDs are not present in the remote history.
- [x] Of the 255 missing version IDs, 120 are at/before the isolated replay checkpoint `20261008222845`, and 135 are newer than that checkpoint. The CI figure `FORWARD_MIGRATIONS_APPLIED=138` counts the newer source migration files replayed from that disposable schema checkpoint; it does not represent live DEMO parity.
- [x] The repository's five pre-existing duplicate-version groups are explicitly allowlisted as legacy by the migration uniqueness validator; no new duplicate version was introduced by `20261128175538`.
- [ ] The migration-history discrepancy is broad and requires an explicit object/effect reconciliation. Do not run a broad `db push`, `migration up`, or `--include-all` merely to make the ledger appear current. Do not fabricate history rows for DDL effects that have not been physically verified.
- **Boundary:** inventory comparison only. No live DEMO or Production mutation occurred.


## 2026-11-28 19:20 UTC — Atomic activity settings deployed and tested on DEMO

- [x] Applied the atomic settings migration to isolated DEMO as version `20261128191705`; the same source SQL is now stored in `supabase/migrations/20261128191705_activity_module_settings_atomic_audit.sql` so the source filename matches the live ledger.
- [x] Deployed only `catalog-platform-admin` to DEMO as ACTIVE v2. The Edge Function uses the caller JWT for the registry-guarded atomic settings RPC; existing Bearer/Auth validation and platform-root registry checks remain in place.
- [x] Verified live RPC metadata: SECURITY DEFINER, postgres owner, empty `search_path`, no anon EXECUTE, authenticated EXECUTE present.
- [x] Live DEMO transaction test passed settings+audit persistence, rejected a non-root synthetic user, forced an audit insert failure and proved the settings change rolled back. Final read-back confirmed all synthetic Auth, registry, audit, and setting rows were removed by ROLLBACK.
- [x] Rechecked Security Advisor. The 6 RLS/no-policy tables remain denied to browser roles; the intentionally public ad RPC remains the only anon-executable definer; authenticated-executable definer count is 37 after adding the registry-guarded settings RPC. No blanket privilege changes were made.
- [ ] Keep the frontend editor disabled. A real live authenticated acceptance test still requires owner approval of the exact confirmed DEMO Auth identity; the synthetic transaction is not a substitute.
- [ ] Repair the still-missing `20261128112652` history row with the documented interactive CLI flow against DEMO only. Do not use broad `db push`, `migration up`, or `--include-all` to address general source/ledger drift.
- [ ] Run the new exact-head Actions checks after the migration filename and validator-reference alignment commit; prior head `36cd7243a732464761b5fe75ed603e887d36cd3d` had 18/18 workflow runs successful.
- **Boundary:** PR #1216 remains Draft and unmerged. Production and published Pages were not changed. Full Production gate remains `BLOCKED / NOT CERTIFIED`.


## 2026-11-28 19:36 UTC — Exact-head CI closeout and activity preview acceptance

- [x] Exact PR head `f8f3be776b52a46be147f82baf277745e79c5cef`: 18/18 GitHub Actions workflow groups passed with zero failures.
- [x] Primary Catalog jobs passed: build/TypeScript and validators, employee RBAC PostgreSQL, and Professional Dashboard Playwright E2E. New E2E assertions verify the activity read-only preview, selector, zero textboxes/buttons, three `planned` capabilities, and no `SAVE_SETTINGS` write.
- [x] Forward migration replay passed on isolated PostgreSQL 17 with the exact source migration filename aligned to live DEMO version `20261128191705`.
- [x] Pages validation and deployed-origin redirect regression passed; the actual Pages `deploy` job was skipped by the Draft/main-only publish condition. No new public deployment occurred.
- [x] Public directory Edge v1 source comparison matched branch source after normalizing only the package import prefix; all shared modules match byte-for-byte. Its public projection already sanitizes and emits only `activityModuleOverrides` plus availability, not all platform settings.
- [x] Updated `docs/MASTER_PRODUCTION_TODO.md`, the DEMO audit, and PR #1216 to record exact deployment and CI evidence.
- [ ] Repair missing DEMO migration-history row `20261128112652` only via documented interactive Supabase CLI against project ref `lkijdgqanbqjudiducjt`.
- [ ] Obtain owner approval for an exact confirmed DEMO Auth identity; registry remains empty (zero users).
- [ ] Keep frontend writes disabled until that real identity completes live authenticated Super Admin acceptance. Synthetic transaction tests do not replace owner approval or UI acceptance.
- **Boundary:** PR #1216 is Draft and unmerged. No Production resources or published Pages changed. Full Production gate remains `BLOCKED / NOT CERTIFIED`.


## 2026-11-28 — Atomic activity settings post-deploy verification

- [x] Applied the branch migration `20261128191705_activity_module_settings_atomic_audit.sql` to MantiqatiX-DEMO only; Supabase migration ledger now records version `20261128191705`.
- [x] Executed the branch's exact activity-settings transaction test on live DEMO. Result: `DEMO_ACTIVITY_SETTINGS_ATOMIC_AUDIT_AND_ROLLBACK=PASS`. It verified partial-patch merging, settings persistence with its audit row, rejection of a non-registry user, and rollback when an audit trigger deliberately failed. The fixture transaction ended with ROLLBACK.
- [x] Post-test read-back confirmed zero synthetic Auth users, zero synthetic audit rows, zero synthetic settings, and zero identities in `private.platform_admins`.
- [x] Confirmed the deployed `catalog-platform-admin` is ACTIVE v2, and its entrypoint plus both shared modules match the current branch source byte-for-byte. No duplicate deployment was needed.
- [x] Re-ran Security Advisor: 6 RLS-enabled/no-policy tables remain in the fail-closed set, 1 intentionally public targeted-advertising RPC remains anon-executable, authenticated-executable SECURITY DEFINER count is 37 (including the new registry-guarded atomic settings RPC), and leaked-password protection remains disabled. No blanket grants or policies were changed.
- [ ] Keep the activity editor read-only until the owner approves the exact confirmed DEMO Auth identity and a live authenticated UI save/read acceptance test succeeds. The synthetic SQL test is not an account-level acceptance test.
- [ ] Reconcile the separate missing DEMO migration-history row `20261128112652` through the documented interactive Supabase CLI repair only. Its SQL effect is already present; do not use direct ledger SQL or a broad migration push.
- [ ] Current exact PR head `be311096871e066fe1aaa8f43dac579f5e7fe0e8`: 9 of 18 workflow runs had succeeded at the last check, 9 remained queued/in progress, and none had failed. Recheck before declaring the head fully validated.
- **Boundary:** PR #1216 is Draft and unmerged. No Production database/Auth/Edge/Storage or public Pages deployment was changed. Full Production release remains BLOCKED / NOT CERTIFIED.


## 2026-11-28 20:40 UTC — exact-head continuation and live DEMO gate recheck

- [x] Re-read PR #1216 metadata: head `3422147d79c6544f3df72fe05229f1e9d4f870d8`, open, mergeable, Draft, unmerged. No submitted reviews or inline review threads are present.
- [x] Exact-head GitHub Actions inventory: 19/19 workflow runs completed successfully, with zero failures or pending runs.
- [x] Primary Catalog Frontend Validation: build, employee RBAC PostgreSQL, and Playwright browser E2E jobs all passed. Browser markers include `activity-module-admin-writes-disabled-until-approved-demo-admin-acceptance` and `public-activity-settings-projection-renders-sanitized-overrides-after-reload-with-planned-capabilities`.
- [x] Forward Migration Chain Replay: both chronological PostgreSQL 17 replay and medical appointment state-machine jobs passed.
- [x] Pages validation and deployed-origin redirect regression passed. `validate_public_only` and `deploy` were skipped; no Pages publication occurred.
- [x] Supabase connection recheck confirms project `MantiqatiX-DEMO` / `lkijdgqanbqjudiducjt` is `ACTIVE_HEALTHY`. Live ledger has 12 rows and includes `20261128191705`, but still omits `20261128112652`.
- [x] Live DEMO Auth inventory contains one user, zero confirmed email accounts, and one unconfirmed account. `private.platform_admins` remains empty. No candidate was selected or promoted.
- [x] `catalog-platform-admin` ACTIVE v2 and `public-catalog-directory` ACTIVE v1 are byte-for-byte aligned to the current source after normalizing only the directory deployment package's relative import prefix. All seven deployed shared modules checked match branch source byte-for-byte.
- [x] Activity editor source retains `ACTIVITY_MODULE_ADMIN_WRITE_ENABLED = false`; Playwright confirms no activity-module save/reset controls or SAVE_SETTINGS request are exposed by the read-only preview.
- [x] Reviewed the Supabase Advisor anon-executable targeted-advertising RPC. Its function body filters to ACTIVE + APPROVED + in-window ads, supports location/placement matching, caps results to 1–50, and has an empty search_path. It appears to be the intended public ad-serving read path; this was recorded, not changed. Other authenticated SECURITY DEFINER notices remain a separate targeted audit and must not be addressed with blanket EXECUTE revokes.
- [ ] Authorized operator must run the documented interactive migration-history repair for `20261128112652` against DEMO only, verify the remote list, and record the result. Do not use direct SQL history edits or broad migration push.
- [ ] Project owner must approve the exact confirmed DEMO Auth account. Current DEMO Auth inventory has no confirmed email account; do not promote the unconfirmed account.
- [ ] After the two operator gates, run live authenticated Super Admin UI save/read/reset and audit acceptance. Keep frontend writes disabled until it passes.
- **Boundary:** this recheck was read-only apart from repository documentation updates. No DEMO database/Auth/Edge/Storage/Pages or Production resource changed. PR #1216 remains Draft and unmerged; Production remains `BLOCKED / NOT CERTIFIED`.


## 2026-11-29 — PROVIDER custom-role exact-business scope hardening (PR #1216)

- Intake recorded in master issue #599, comment 7249275887, before the source repair.
- Source audit identified a scope-widening defect: a custom role with scope `PROVIDER` could be assigned with a null `business_id`; the permission resolver treated that null as a tenant-wide wildcard. The Super Admin UI also omitted the selected business when sending PROVIDER assignments.
- Added forward-only migration `20261129060000_guard_provider_custom_role_scope.sql` on `dev/demo-admin-compat-20261128`: active PROVIDER assignments must carry one concrete business id and no branch id; the resolver requires an exact business match and never grants from legacy null-business assignments. An owner can still explicitly revoke a legacy unscoped assignment.
- Updated `SuperAdminControlCenter.tsx` to send the selected business for PROVIDER scope and explain that the role stays within that activity/provider.
- Added disposable PostgreSQL behavior coverage to `supabase/tests/demo_admin_control_center_compatibility.sql`: TENANT, BUSINESS, BRANCH and PROVIDER scope boundaries; invalid PROVIDER assignment attempts; revoke/deactivated-role behavior; registry-only platform-root bypass; anonymous denial; and legacy null-business assignment fail-closed + revocable. Fixture rows are enclosed in a transaction ending in ROLLBACK.
- Extended `scripts/validate-demo-admin-compatibility.mjs` to assert the new resolver/assignment contract and test markers.
- Updated the forward migration replay workflow while preserving its required trigger contract: push on `main` and pull requests targeting `main` only. The first broader all-branch push experiment was rejected by the production-gate validator because concurrent full Supabase containers must be avoided; the broad trigger was reverted. The branch workflow adds the compatibility static validator and path filter, while full chain replay runs the compatibility behavior test against a disposable checkpoint.
- Current implementation is source-only in PR #1216 (Draft). No migration was applied to live DEMO or Production; no Auth identity, permission, Storage, Edge, payment, customer, or business state was changed.
- Exact-head validation is still required. Do not call this fix accepted until the full forward replay and all branch CI checks complete successfully. DEMO operator gates remain outstanding: migration history repair for `20261128112652` through interactive CLI only, explicit approval of the exact confirmed DEMO Auth identity, then authenticated UI save/read/reset/audit acceptance. Keep activity-module UI writes disabled until acceptance.
- Production remains read-only and `FULL_PLATFORM_GATE=BLOCKED / NOT CERTIFIED`.

## 2026-11-29 — PROVIDER role scope verification closeout

- Exact source head `50fbf314d0363a9a373e636948e9306b1c31769a`: isolated PostgreSQL 17 applied `20261129060000_guard_provider_custom_role_scope.sql`; all scope, invalid-assignment, revocation, legacy fail-closed and anonymous-denial assertions passed. GitHub Actions run [46215404259](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46215404259) completed SUCCESS.
- Companion exact-head CI on the same source head completed successfully, including RC471/RC479/RC480/RC481/RC482/RC483, financial journal, approval audit, directory privacy/claim, matrimony privacy and MantiGO open-ride privacy checks. Vercel preview passed; this was not a public Pages deployment.
- The experimental all-branch full-replay trigger was reverted after the production-gate validator rejected it. The required replay trigger remains main-push and pull-request-to-main only. The focused PostgreSQL 17 workflow is the verified behavior evidence; do not claim a full chronological replay on this branch as passed.
- PR #1216 remains Draft. DEMO operator gates remain outstanding: interactive CLI-only repair of history version `20261128112652`, owner approval of the exact confirmed Auth identity, then authenticated UI save/read/reset/audit acceptance. Keep `ACTIVITY_MODULE_ADMIN_WRITE_ENABLED=false`.
- No live DEMO or Production database, Auth, Edge, Storage, payment, wallet, settlement, customer or business data was changed. Production remains read-only and `FULL_PLATFORM_GATE=BLOCKED / NOT CERTIFIED`.
