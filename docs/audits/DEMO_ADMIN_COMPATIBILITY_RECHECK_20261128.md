# MantiqatiX-DEMO — Admin Control Center Delivery & Security Recheck

**Checkpoint:** 2026-11-28 12:45 UTC  
**Project:** `MantiqatiX-DEMO` — `lkijdgqanbqjudiducjt`  
**Repository:** `islamnagy2022-eng/MantiqatiX`  
**Branch:** `dev/demo-admin-compat-20261128`  
**Verified application-code head:** `1dfcef0cab2725f70d19e5d1d2df35bec14e0e2b`  
**Note:** subsequent commits on this branch update documentation only; the application-code head used for the listed CI results is unchanged.  
**Pull request:** [#1216 — isolated admin control-center compatibility](https://github.com/islamnagy2022-eng/MantiqatiX/pull/1216) (Draft)

## Applied migrations in DEMO

The live DEMO migration ledger contains these three applied versions. The PR also contains `20261128112652_demo_permission_helper_execute_acl.sql`; this migration passed the clean forward replay but is not recorded in the live DEMO ledger.

| Ledger version | Migration file | Purpose |
|---|---|---|
| `20261128112058` | `20261128112058_demo_platform_root_authority_convergence.sql` | Registry-backed root authority, FORCE RLS, and coordinated platform authorization/catalog protections. |
| `20261128112119` | `20261128112119_demo_admin_control_center_compatibility.sql` | Custom platform roles and assignments, people/audit/business RPCs, employee positions/employees, BizCatalog settings, guarded business deletion. |
| `20261128112653` | `20261128112653_demo_mnty_permission_helper_empty_search_path.sql` | Empty search_path on legacy `mnty_active_membership` and `mnty_can` helpers. |

Do not edit the three applied migration files.

## Migration history reconciliation — one operator action remains

Read-only inspection of the live DEMO functions confirms that the SQL effect of source migration `20261128112652` already exists:
- Both helper ACLs are exactly `{postgres=X/postgres,service_role=X/postgres,authenticated=X/postgres}`.
- `PUBLIC` and `anon` do not have EXECUTE; `authenticated` does.
- Both helpers have `search_path=""`.
- The live migration ledger still does not contain version `20261128112652`.

The source migration is therefore a history-alignment item, not a missing live ACL change. No repair command has been run from this execution environment. From an authorized terminal, sign in and link the checkout to **DEMO only**, confirming the project ref before any repair:

```bash
supabase --version
supabase login
supabase link --project-ref lkijdgqanbqjudiducjt
```

The repository's forward-replay workflow pins Supabase CLI `2.122.0`. For that repository-pinned version, use the linked-target form after explicitly linking to DEMO:

```bash
supabase --version
supabase link --project-ref lkijdgqanbqjudiducjt
supabase migration list --linked
supabase migration repair 20261128112652 --status applied --linked
supabase migration list --linked
```

For CLI v3 and newer, the current remote-target syntax is:

```bash
supabase link --project-ref lkijdgqanbqjudiducjt
supabase migration list --remote=lkijdgqanbqjudiducjt
supabase migration repair 20261128112652 --status applied --remote=lkijdgqanbqjudiducjt
supabase migration list --remote=lkijdgqanbqjudiducjt
```

Use the interactive confirmation prompt; do not add `--yes` to a manual run. In a non-interactive script, `--yes` bypasses the hosted-database prompt and must only be used after a separate explicit operator approval and a verified DEMO target. In either CLI version, proceed only after confirming the project is exactly `lkijdgqanbqjudiducjt`, version `20261128112652` is absent before repair, and the ACL effects described above remain present. The repair inserts the missing migration-history record; it does **not** execute the migration SQL. Afterward, verify remote history contains `20261128112652` and still contains `20261128112653`. Do not use `db push`, `migration up`, `db reset`, or direct SQL writes to `supabase_migrations.schema_migrations` for this reconciliation. Never run the repair against Production. References: [Supabase CLI v2-to-v3 migration guide](https://supabase.com/docs/guides/local-development/cli/migrating-to-v3), [migration repair CLI reference](https://supabase.com/docs/reference/cli/supabase-migration-repair), and [database migration history repair](https://supabase.com/docs/guides/deployment/database-migrations).

## Verified DEMO schema and authorization state

Read-after-apply and current read-only checks confirm:
- `mnty_can_platform_admin()` and `is_platform_admin()` consult `private.platform_admins`.
- `private.platform_admins` has RLS and FORCE RLS enabled; browser roles cannot read the registry directly.
- The registry row count remains **0**; no identity was promoted.
- The two legacy helpers have no PUBLIC/anon EXECUTE, retain authenticated EXECUTE, and have empty search_path.
- The four admin/employee tables (`platform_custom_roles`, `platform_role_assignments`, `business_job_positions`, `business_employees`) remain fail-closed with RLS enabled and no browser table grants.
- `bizcatalog_platform_settings` is service-role-only with RLS.
- `mnty_platform_admin_delete_business(text,uuid,uuid)` remains SECURITY INVOKER, has empty search_path, and is service_role-only; it protects historical records and writes an audit event.
- Employee RPC permission ceilings and override-subset checks remain preserved.

## Edge Function deployment

`catalog-platform-admin` is deployed to MantiqatiX-DEMO only:
- Status: ACTIVE; version: 1.
- Gateway `verify_jwt=false` permits CORS OPTIONS to reach the handler.
- The handler performs its own Bearer-token validation, Auth user validation, rejects anonymous users, and checks `mnty_can_platform_admin()` before platform actions.
- Shared activity-module sanitization and subscriber-membership deduplication modules are included.
- A fresh read-back compared the deployed `index.ts` content with branch source `supabase/functions/catalog-platform-admin/index.ts`: the contents match byte-for-byte (68,536 characters); both shared modules are present in the deployed bundle. This establishes DEMO Edge source parity for this function, not HTTP behavior.

Direct DEMO Edge HTTP smoke was completed successfully by GitHub Actions on application-code head `1dfcef0cab2725f70d19e5d1d2df35bec14e0e2b`, Pages workflow run `46145201046`:
- OPTIONS from the existing Pages origin passed CORS checks for POST/OPTIONS and the requested headers.
- Anonymous POST to `TENANT_LIST` returned HTTP 401 with `AUTH_REQUIRED`.
- POST from `https://not-allowed.example` returned HTTP 403 with `ORIGIN_NOT_ALLOWED`, without granting that origin CORS access.

This verifies only the DEMO function's public preflight, anonymous rejection, and origin rejection. It does not verify a successful authenticated platform-admin action. No admin JWT was created or used. The live Pages origin was also checked by the deployed-origin redirect regression; that test validates the existing published site, not this Draft PR's build or a fresh deployment.

## Operator bootstrap still required

The platform-admin registry contains zero identities. No privileged user is seeded automatically. An authorized project operator must select and confirm a separate Auth account inside DEMO, verify its confirmed email and exact Auth UUID, then follow [the bootstrap runbook](../runbooks/DEMO_PLATFORM_ADMIN_BOOTSTRAP_20261128.md). Never copy a Production identity, session, or credential into DEMO.

Until that explicit operator action is completed, the admin UI correctly denies platform-root access. A tenant OWNER, ADMIN, or SUPER_ADMIN membership is not a substitute for the protected platform registry.

## Deliberately disabled function

The activity-module override editor remains fail-closed at the server boundary. A direct `activityModuleOverrides` write returns HTTP 409 (`ACTIVITY_MODULE_SETTINGS_NOT_READY`) until settings persistence and audit insertion can be committed atomically. This is intentional.

## PostgreSQL rehearsal and latest CI evidence

On checked head `1dfcef0cab2725f70d19e5d1d2df35bec14e0e2b` all 15 workflow runs associated with PR #1216 completed successfully:
- Chronological PostgreSQL 17 forward migration replay from the captured Production schema checkpoint passed: workflow run `46145201116`. This ran in an isolated CI database and did not change DEMO or Production.
- Primary Catalog Frontend Validation passed: workflow run `46145201172`, including build/type-check, employee RBAC PostgreSQL contract tests, and its Professional Dashboard browser E2E.
- Module Professionalization, migration uniqueness/immutability/collision guards, backend-only module boundary, consent, approval audit atomicity, MantiGO privacy, RC924 agreement read scope, RC425 Paymob atomicity, SMM deferred storefront, and legacy catalog validation all passed.
- The Pages workflow validation passed: run `46145201046`. The deployed-origin redirect regression passed against the already-published Pages origin. The new DEMO platform-admin HTTP smoke passed in the same run (CORS preflight, anonymous 401, disallowed-origin 403).
- The V6 preview browser E2E passed in the isolated composed build, including desktop/mobile directory behavior, pagination (20 initial / 25 total), search, activity/specialty filters, image loading, and accessibility checks.
- Production-scope smoke checks included Google OAuth initiation, selected existing Edge Function CORS preflights, public targeted-ad RPC output, and public directory/Qadam response.

**Coverage detail:** the browser script `professional-dashboard.browser.e2e.mjs`, run by `Primary Catalog Frontend Validation`, covers the Professional Dashboard and also renders Super Admin scenarios with a seeded test-only platform-admin session and mocked Supabase Auth/RPC/Edge responses. The Super Admin scenarios verify the overview metrics/shortcuts, five control-center tabs and URL state, responsive layouts, fail-closed activity-module settings, and subscriber/membership management safeguards including protected platform identities. This is meaningful browser-level UI regression coverage, but it is not a login against the live DEMO Auth project or proof that a real DEMO registry identity can perform privileged actions. The direct DEMO HTTP smoke remains strictly negative-boundary coverage (CORS preflight, anonymous rejection, disallowed-origin rejection); it used no admin JWT.

The Pages workflow `deploy` job was **skipped** because the workflow only publishes from `main`; this Draft PR only ran validation. The redirect smoke checked the already-deployed public origin. No GitHub Pages publication was performed from this PR.
 
## Production release gate — still BLOCKED

The same production verification report explicitly returns `PRODUCTION_GATE=BLOCKED`; only the scoped catalog pilot gate passes. The blockers include:
- The required release migration ledger check reports 89 expected versions and 0 recorded in the live Production ledger.
- Payment/finance end-to-end readiness is not verified; several required database columns, processors, provider binding, and journal ACL contracts are absent or incomplete.
- Backup/restore is not verified: no full Production database/Storage export, off-site restore, measured RPO/RTO, or rollback rehearsal was evidenced.
- Multiple high-impact deployed Edge Functions still differ from source and require coordinated DB-contract review before any deployment.
- SMM parity remains partial/deferred.
- Auth security settings remain unverified; leaked-password protection is disabled and anonymous Auth sign-ins require an owner decision.

Passing CI is not Production release approval. Do not merge or deploy the full platform until these Production blockers are reconciled and reverified. The catalog pilot scope must remain separate from financial, payments, SMM, and MantiGO deployment scope.

## Current security advisor findings in DEMO

Latest read of the Supabase Security Advisor reports:
- 6 RLS-enabled tables without policies: the four admin/employee tables above plus the pre-existing `digital_page_payment_events` and `mantigo_payment_provider_events`. Direct browser grants remain denied.
- 1 anon-executable SECURITY DEFINER function: `get_mnty_targeted_advertisements`, the intentionally public targeted-advertising endpoint. Keep its input/output contract under review.
- 36 authenticated-executable SECURITY DEFINER functions. These require continued targeted review of their own authorization checks; do not indiscriminately remove required user RPC grants.
- Performance Advisor baseline findings remain outside this scoped change.

### 2026-11-28 17:41 UTC read-only recheck

- DEMO remains `ACTIVE_HEALTHY`. Its ledger contains `20261128112058`, `20261128112119`, and `20261128112653`; source migration `20261128112652` remains absent even though its ACL effect is present. Do not replay its SQL; use only the documented interactive CLI repair against the verified DEMO ref.
- All six RLS/no-policy tables also deny direct `anon`/`authenticated` SELECT, INSERT, and UPDATE. This is fail-closed; no blanket policy/grant change is indicated.
- Targeted function review found the anon-executable targeted-advertising RPC returns only active, approved, in-window ads with a bounded limit. The two apparently indirect user helpers delegate to scoped routines that bind access to `auth.uid()`. Admin RPC samples use the protected platform-admin registry and reject anonymous identities. This pass found no confirmed bypass, but does not replace full semantic review of all 36 Advisor-flagged authenticated SECURITY DEFINER functions.
- Leaked-password protection remains disabled. No Auth settings were changed. The current connector session has no Auth settings write action.
- Latest associated Actions validation completed successfully; the Pages validation job passed but the deploy job was skipped because the PR is Draft. No new publication occurred.
- No DEMO or Production resources were changed by this recheck.

## Environment boundaries and remaining closure items

- Only the three listed migrations and the `catalog-platform-admin` Edge Function changes were applied to MantiqatiX-DEMO; the fourth ACL migration's effect is already present but its migration-history row is missing. No Production schema/data/Auth/Edge Function was changed.
- The ACL helper preflight migration `20261128112652` is in source and passed chronological replay; its SQL effect is already verified in live DEMO, but the one missing history record still needs the explicit CLI repair above.
- The mocked Super Admin Control Center browser scenarios passed as part of Primary Catalog Frontend Validation. A live DEMO sign-in and privileged action test remains outstanding because no approved DEMO admin identity exists.
- The Primary Catalog browser E2E covers Professional Dashboard plus Super Admin UI flows with mocked Auth/RPC/Edge responses; live DEMO Auth and registry-backed authorization still require an approved identity.
- No GitHub Pages production publication occurred from this Draft PR.
- No Auth identity or platform-admin registry row was created.
- PR #1216 remains Draft. Remaining work: perform the documented DEMO-only migration-history repair, get explicit approval for an exact DEMO Auth identity and run a least-privilege authenticated Super Admin acceptance test, then separately close the Production release blockers before any full release.

## 2026-11-28 17:48 UTC — exact-head CI completion

- Checked application-code head: `bf8f6b2757e08dcdc147328be8e86ab5b253befa`. All 16 GitHub Actions workflow runs associated with this exact head completed with `success`; no workflow failures remain.
- Primary Catalog Frontend Validation `46171983542`: build/type-check and static/source checks passed; the isolated PostgreSQL employee RBAC job passed; Professional Dashboard browser E2E passed.
- Forward Migration Chain Replay `46171983603`: the PostgreSQL 17 chronological replay job and the medical appointment state-machine regression job both passed in the isolated CI database.
- Pages validation `46171983678`: catalog/V6 validation and the deployed-origin redirect regression passed. The `validate_public_only` and `deploy` jobs were skipped by the PR workflow conditions. No GitHub Pages publication occurred from this Draft PR.
- PR #1216 remains open and Draft. Its current head is the checked application-code commit; it has not been merged. A successful PR validation is not a Production deploy.
- No new DEMO or Production database, Auth, Edge Function, Storage, or Pages production mutation was performed during this CI recheck.
- DEMO closure items remain unchanged: migration-history version `20261128112652` still needs the documented interactive CLI repair against the verified DEMO project only; the platform-admin registry still contains zero identities; an authorized owner must approve the exact confirmed DEMO Auth account before the live authenticated Super Admin acceptance test.
- Production remains `BLOCKED / NOT CERTIFIED`. Do not merge or deploy the full platform based on this isolated DEMO compatibility work.


## 2026-11-28 18:17 UTC — Atomic activity-module settings implementation and isolated verification

Checked application-code head: `a1db57b5ad83e4ba3dd581bf16602dc9650d75c4`.

- All 21 GitHub Actions runs for the checked head completed successfully.
- Forward Migration Chain Replay workflow run [46174648520](https://github.com/islamnagy2022-eng/MantiqaTiX/actions/runs/46174648520) completed successfully on isolated PostgreSQL 17. It applied 138 migrations in timestamp order, including `20261128175538_activity_module_settings_atomic_audit.sql`.
- The same replay executed `supabase/tests/demo_admin_control_center_compatibility.sql`; the result marker `DEMO_ACTIVITY_SETTINGS_ATOMIC_AUDIT_AND_ROLLBACK=PASS` was present. The test verifies registry-root save, non-root denial, preservation of settings on a partial patch, presence of the audit event, and rollback of the settings upsert when the audit insert is deliberately rejected.
- Primary Catalog Frontend Validation workflow run [46174648291](https://github.com/islamnagy2022-eng/MantiqaTiX/actions/runs/46174648291) passed, including the app build/type-check, PostgreSQL employee-RBAC test, and Professional Dashboard browser E2E. The activity-module editor remains read-only by design.
- Pages validation workflow run [46174648432](https://github.com/islamnagy2022-eng/MantiqaTiX/actions/runs/46174648432) passed, including the existing deployed-origin redirect regression and scoped catalog checks. Its `deploy` job was skipped because PR #1216 is Draft; no Pages publication occurred.
- Source changes: the branch Edge Function uses the authenticated caller JWT for `mnty_platform_admin_save_bizcatalog_settings(jsonb)`; the function checks the protected registry, serializes updates, and persists settings plus activity audit in one transaction. Missing database RPC/dependencies return 503, not a false success.
- `ACTIVITY_MODULE_ADMIN_WRITE_ENABLED` remains `false`. The matching migration and updated Edge Function are **not deployed** to live DEMO; its deployed `catalog-platform-admin` remains ACTIVE v1. The live platform-admin registry remains empty.
- The runbook now requires interactive repair of missing history `20261128112652`, a full remote migration-list review, and a `db push --dry-run` showing exactly the single new migration before any DEMO application. It requires deploying only `catalog-platform-admin` after the database migration and keeping the UI disabled until an explicitly approved DEMO identity passes an authenticated save/audit acceptance test.

No DEMO database, Auth, Edge Function, Storage, or GitHub Pages deployment was changed by this isolated CI work. PR #1216 remains Draft and unmerged. Production remains **BLOCKED / NOT CERTIFIED**.


## 2026-11-28 18:21 UTC — Live DEMO migration inventory recheck (read-only)

- Supabase's migration-list endpoint returned 11 recorded DEMO versions: `20261026033808`, `20261026034100`, `20261026034449`, `20261026034707`, `20261026034833`, `20261026043029`, `20261026044701`, `20261026063616`, `20261128112058`, `20261128112119`, and `20261128112653`.
- The live history does not include `20261128112652` or the new branch-only `20261128175538`. Their status is distinct: the former's ACL effect was already verified in DEMO; the latter's SQL function exists only in the source branch and isolated CI replay.
- The live `catalog-platform-admin` is still ACTIVE v1 and contains the old `ACTIVITY_MODULE_SETTINGS_WRITE_ENABLED = false` guard. The RPC-based source version is not deployed.
- The isolated branch replay applies 138 migration files. Therefore the remote history is not in one-to-one parity with the repository source. Do not use broad `db push` or `migration up` on DEMO based only on the new file. A non-mutating `db push --dry-run` must enumerate the entire change set; proceeding is allowed only if exactly `20261128175538_activity_module_settings_atomic_audit.sql` is pending and no unrelated migrations/roles/seed/Vault changes are proposed. Otherwise stop for a separate migration-history reconciliation.
- This was read-only inspection. No live DEMO database, Edge Function, Auth, Storage, or Production resource changed.


## 2026-11-28 18:23 UTC — Source-to-DEMO migration history drift quantified (read-only)

- Checked the full branch tree and live Supabase migration listing. The source tree contains 264 migration SQL files representing 258 distinct 14-digit versions. Live DEMO reports 11 migration ledger entries.
- Exact source/remote version intersection is 3. Therefore 255 source version IDs are absent from the live DEMO ledger: 120 at or before the disposable replay checkpoint `20261008222845`, and 135 after it.
- The CI replay result `FORWARD_MIGRATIONS_APPLIED=138` means 138 source files newer than that isolated checkpoint were applied to disposable PostgreSQL 17. It is not evidence of 138 live DEMO migrations or live DEMO schema parity.
- The source tree has five legacy duplicate-version groups; the repository uniqueness validator allowlists only those exact historical collisions and rejects new collisions. The atomic-settings migration uses a unique 14-digit version.
- This discrepancy makes a broad live DEMO `db push` or `migration up` unsafe without a separate migration-history reconciliation. A dry-run must be reviewed in full; do not bypass duplicate-version or history controls, and do not insert fabricated history records.
- No DEMO or Production resource was changed during this inventory.


## 2026-11-28 19:20 UTC — Atomic activity settings deployed and live-tested in DEMO

- Source migration `20261128191705_activity_module_settings_atomic_audit.sql` is now aligned with the live DEMO migration ledger version `20261128191705`. This is the same SQL implementation previously rehearsed under the earlier branch filename; the file was renamed so repository version and remote history now match. It was applied as a targeted migration, not through a broad `db push` or `migration up`.
- Live DEMO read-back reports 12 migration ledger rows, including `20261128191705`. The older `20261128112652` ACL-history row remains missing even though its ACL effect is present; its interactive CLI repair remains a separate DEMO-only operator item.
- `catalog-platform-admin` is deployed to MantiqatiX-DEMO as ACTIVE version 2. The new `SAVE_SETTINGS` path calls `mnty_platform_admin_save_bizcatalog_settings(jsonb)` with the requesting user's JWT. Gateway JWT verification remains disabled solely to allow preflight routing; the handler still validates the Bearer token/Auth user and checks the protected platform-admin registry before platform actions.
- Live SQL read-back confirms the atomic RPC is SECURITY DEFINER, owner `postgres`, has `search_path=""`, denies EXECUTE to `anon`, and grants EXECUTE to `authenticated`. The function itself rejects anonymous and non-registry users.
- A live DEMO transaction test returned `LIVE_DEMO_ACTIVITY_SETTINGS_ATOMIC_AUDIT_ROLLBACK=PASS`: the authorized synthetic registry identity saved settings and an activity audit row together; a non-root identity was rejected; a deliberately failing audit trigger caused the settings update to roll back. The whole test transaction was rolled back.
- Follow-up read-back confirmed zero leftover synthetic Auth users, platform-admin registry rows, test audit rows, or test settings. No real identity was created or promoted.
- Security Advisor after deployment reports 6 RLS-enabled/no-policy tables (the existing fail-closed set), 1 intentionally public targeted-advertising SECURITY DEFINER RPC, and 37 authenticated-executable SECURITY DEFINER functions (the previous 36 plus this registry-guarded RPC). No blanket grants or policy changes were made.
- `ACTIVITY_MODULE_ADMIN_WRITE_ENABLED` remains `false`; the browser editor is still read-only. The live authenticated UI acceptance test requires explicit owner approval of the exact confirmed DEMO Auth identity. The test-only transaction does not replace that acceptance.
- The branch's prior exact-head CI had 18/18 workflow runs successful and replayed the migration on disposable PostgreSQL 17. The migration filename and validator reference have now been aligned with the live version; rerun the PR checks on the updated documentation/source head before treating that newer head as validated.
- PR #1216 remains Draft and unmerged. No GitHub Pages publication occurred. Production database/Auth/Edge/Storage were not changed; full Production release remains `BLOCKED / NOT CERTIFIED`.


## 2026-11-28 19:36 UTC — exact-head CI and public projection closeout

- Exact PR head `f8f3be776b52a46be147f82baf277745e79c5cef`: all 18 associated GitHub Actions workflows completed successfully (18 success, zero failures or pending runs).
- `Primary Catalog Frontend Validation` passed its three jobs: TypeScript/catalog build and validators, isolated PostgreSQL employee RBAC, and Professional Dashboard Playwright browser E2E. The E2E confirms the activity-module page preserves the existing section heading, shows the read-only preview, provides the activity selector, exposes no textboxes or save/reset buttons, keeps exactly three capability labels at `قيد التجهيز`, and sends no `SAVE_SETTINGS` request.
- `Forward Migration Chain Replay from Production Schema Checkpoint` passed both jobs, including PostgreSQL 17 chronological replay from the captured checkpoint. The separate medical appointment state-machine behavior suite passed.
- Pages workflow `46181651858` passed validation and deployed-origin redirect regression. The `deploy` job was skipped because PR #1216 remains Draft/main-gated; there was no GitHub Pages publication.
- Migration uniqueness/immutability/collision checks, module boundaries, directory consent/claim, public keyset pagination, approval audit atomicity, Paymob atomicity, MantiGO privacy, flexible commission, RC924 agreement read scope, SMM deferred contract, and Module Professionalization all passed.
- Live DEMO `catalog-platform-admin` remains ACTIVE v2. Its settings RPC transaction test and forced audit-failure rollback passed as recorded above.
- The live public directory Edge Function is ACTIVE v1 and its entrypoint matches branch source after normalizing only the packaged `../_shared/` → `./_shared/` import prefix; all five shared modules match byte-for-byte. The handler already returns only the validated activity override projection and an availability flag, never the complete platform settings object. No additional public-directory deploy was required.
- The frontend editor is intentionally read-only pending approval for a real confirmed DEMO Auth identity and successful authenticated UI acceptance. The registry has zero identities.
- Migration history row `20261128112652` remains the sole DEMO admin compatibility history-reconciliation item; its ACL effect is already present and the authorized interactive CLI repair remains pending.
- PR #1216 remains Draft/unmerged; no Production or published Pages resources were changed. Production remains `BLOCKED / NOT CERTIFIED`.

## Follow-up verification — atomic settings persistence

- Read-only inspection of DEMO confirms migration `20261128191705_activity_module_settings_atomic_audit` is recorded as applied.
- The live function `mnty_platform_admin_save_bizcatalog_settings(jsonb)` exists with `SECURITY DEFINER`, an empty `search_path`, authenticated-JWT actor binding, the canonical `mnty_can_platform_admin()` guard, transaction-scoped advisory serialization, and the audit insert in the same function transaction.
- Its execute ACL is limited to the database owner, `authenticated`, and `service_role`; no `anon` execute grant is present.
- This verifies the atomic persistence backend's deployed definition and grants, not an authenticated end-to-end write. No settings or audit rows were written during this check. Live write acceptance still requires an explicitly approved, confirmed DEMO Super Admin identity.


## 2026-11-28 — Live DEMO atomic settings post-deploy acceptance

- The source migration `20261128191705_activity_module_settings_atomic_audit.sql` was applied to project ref `lkijdgqanbqjudiducjt`; the Supabase migration ledger contains exactly one row for version `20261128191705`.
- Executed the exact SQL behavior fixture from the branch test file against live DEMO. Output: `DEMO_ACTIVITY_SETTINGS_ATOMIC_AUDIT_AND_ROLLBACK=PASS`. This covers settings+audit commit together, preservation of unrelated settings during a partial patch, authorization rejection for a non-registry actor, and rollback of the settings upsert when audit insertion is forced to fail. The whole fixture ends with `ROLLBACK`.
- Post-test read-back: `private.platform_admins` has 0 identities; the two synthetic Auth users, matching audit rows, and test-setting marker all have count 0. No fixtures remain.
- `mnty_platform_admin_save_bizcatalog_settings(jsonb)` is SECURITY DEFINER, owned by postgres, uses an empty search_path, denies anon EXECUTE, and grants authenticated EXECUTE. The body verifies non-anonymous `auth.uid()`, checks `mnty_can_platform_admin()`, serializes concurrent updates with a transaction advisory lock, merges the settings patch, and inserts the audit row in the same function statement.
- `catalog-platform-admin` is ACTIVE v2 on DEMO with `verify_jwt=false` retained for CORS preflight routing only. The handler still validates the Bearer token, fetches the Auth user, rejects anonymous users, and checks the protected platform-admin registry. Read-back comparison confirms the entrypoint (67,061 characters), activity sanitizer (2,797 characters), and subscriber membership dedupe module (2,901 characters) match current branch source byte-for-byte.
- Security Advisor at 2026-11-28 19:47 UTC: 6 RLS-enabled/no-policy tables (the existing fail-closed set), 1 anon-executable targeted-advertising function, 37 authenticated-executable SECURITY DEFINER functions (including this registry-guarded RPC), and leaked-password protection disabled. These findings were recorded; no indiscriminate EXECUTE revokes, RLS policies, or Auth settings were changed.
- The activity-module editor remains intentionally read-only. The only remaining positive acceptance gate for its UI is an owner-approved, confirmed DEMO Auth identity followed by a real authenticated save/read test. No identity was created or promoted.
- DEMO migration version `20261128112652` is still missing from the history table even though its ACL effect was verified earlier. Its separate repair remains limited to the documented interactive CLI command against DEMO; no direct history SQL and no broad `db push`/migration replay.
- Current checked PR head `be311096871e066fe1aaa8f43dac579f5e7fe0e8`: 18 workflow runs observed; at last read, 9 succeeded, 9 were queued/in progress, and 0 failed. Do not call this exact head fully green until all 18 complete.
- PR #1216 remains Draft/unmerged. No Production database, Auth, Edge Function, Storage, or published Pages resource was modified. Full Production release remains BLOCKED / NOT CERTIFIED.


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
