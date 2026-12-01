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


## Continuation checkpoint — 2026-12-01

### DEMO identity and operator gate — refreshed

Fresh, read-only reads against `MantiqiaX-DEMO` (`lkijdgqanbqjudiducjt`) now show:
- `auth.users`: 1 total, 1 email-confirmed account.
- `tenants`: 1.
- `businesses`, `branches`, `user_memberships`, `catalog_items`, `catalog_item_prices`: 0 each.
- `private.platform_admins`: 0 rows.

This updates an older 2026-11-29 PR #1216 comment that reported one unconfirmed account and zero confirmed accounts. The current read is newer, but it does **not** establish that the existing confirmed identity has owner approval. No account UUID was selected, disclosed, promoted, or assigned to a test role.

PR [#1216](https://github.com/islamnagy2022-eng/MantiqatiX/pull/1216) remains Draft/unmerged. Its explicit operator gates are still open:
1. The live DEMO migration ledger is missing `20261128112652` even though the ACL effect is present. The runbook requires an authorized operator to do an interactive, DEMO-only Supabase CLI history repair after checking the exact project and version. No direct SQL history edits, broad `db push`, `migration up`, or `--include-all` are permitted.
2. The project owner must approve the exact confirmed DEMO Auth account. Do not copy or reuse any Production identity, email, session, or credential.
3. Only after both prerequisites may an authorized operator promote the approved UUID in `private.platform_admins` and run the authenticated Super Admin save/read/reset and audit acceptance test.

The exact procedure is documented in the [DEMO platform-admin bootstrap runbook](https://github.com/islamnagy2022-eng/MantiqatiX/blob/dev/demo-admin-compat-20261128/docs/runbooks/DEMO_PLATFORM_ADMIN_BOOTSTRAP_20261128.md). The activity-module write kill switch remains disabled; no identity promotion or history repair was attempted.

### DEMO Edge deployment parity

- DEMO `api` is ACTIVE v1. Its deployed handler contains the explicit same-tenant `role = CUSTOMER` query, calls `isActiveCustomerMembership`, applies the staff branch-scope helper, and enforces explicit public price consent. The deployed source is not byte-identical to PR #1234's current `api/index.ts`: the DEMO bundle inlines the public-price-row filtering that the PR branch now factors into `filterPublicCatalogPriceAndOptionRows`. This is a behavior-shape difference; it is not being represented as exact source parity.
- DEMO `demo-order-create` is ACTIVE v3, but it is a distinct synthetic-only handler, not a deployment of the canonical PR `order-create/index.ts`. It checks DEMO business/branch/item markers and sets `payments_enabled: false`, but it does not contain the explicit CUSTOMER membership / shared staff-scope checks from the canonical PR order path. Its different DEMO contract means it cannot substitute for the canonical order-route acceptance test.
- No Edge Function was deployed or replaced during this continuation.

### DEMO internal-table security advisory

Supabase table inspection emitted a **critical RLS-disabled advisory** for `private.mantiqatix_demo_bootstrap_ledger`. Direct read-only metadata checks found:
- RLS and FORCE RLS are both disabled.
- 323 rows exist.
- No RLS policies are defined for that table.
- `anon` has no USAGE on schema `private`; direct table SELECT is false for `anon`, `authenticated`, and `service_role` in the checked privilege context. `authenticated` does have schema USAGE.
- The Supabase Security Advisor (severity `info`) separately reports 1 anon-callable SECURITY DEFINER RPC, 38 authenticated-callable SECURITY DEFINER RPCs, 6 RLS-enabled tables with no policies, and leaked-password protection disabled. This is not proof that every flagged function is exploitable; it requires per-function review and explicit confirmation of intended public routes. Do not mass-revoke or add blanket policies.
- The only anon-callable SECURITY DEFINER RPC identified in that report, `public.get_mnty_targeted_advertisements(...)`, uses an empty `search_path`, returns active/APPROVED ads inside their start/end window, and clamps the requested result limit to 1–50. Its public availability appears intentional for the ad surface; preserve it unless a separate reviewed decision changes that contract.
- Supabase `get_issues(type=security,severity=critical)` returned no listed findings, so the table-inspection advisory and the project issue-list result differ.

Treat this as an open defense-in-depth finding requiring review of intended callers, ACLs, and access model. Do not blindly enable RLS: doing so without deliberate policies could break legitimate operator workflows. No security DDL or policy change was made.

### Catalog-specific Production migration/effect sub-matrix

These are the catalog/platform-root migrations checked directly or by the fresh 2026-12-01 read-only addendum; this is a partial, focused matrix, **not** completion of the 89-source reconciliation.

| Migration | Source/effect evidence | Classification |
|---|---|---|
| RC464 `20261113214500` | Source exists. Live `mnty_can_platform_admin()` has `search_path=public, pg_temp` and does not reference `private.platform_admins`; registry FORCE RLS remains false. | Effect not present by direct predicate read-back; blocked. |
| RC484 `20261119040000` | Source exists. Live `is_platform_admin()` is not SECURITY DEFINER, uses `search_path=public`, and does not reference `private.platform_admins`; registry FORCE RLS remains false. | Effect not present by direct predicate read-back; blocked. |
| RC485 `20261120200000` | Source exists. Its required RC484 registry-root helper is absent; the seven direct catalog RPCs remain on `search_path=public` and do not use the registry-root contract. | Preflight dependency fails; blocked. |
| RC486 `20261120210000` | Source exists. Required unique item/branch/version index is absent; live price allocator reads MAX(version) without a preceding advisory transaction lock. Current data has 30 price rows and the addendum reports no current duplicate/null-version rows. | Data preflight looks clean, but serialization/index effect is absent; blocked. |
| RC923 `20261124121348` | Source exists. Requires registry-root RC485 and RC486 contracts; direct live RPC inspection does not show the required anonymous-session predicate on the three target RPCs. | Ordered prerequisites fail; blocked. |
| RC925 `20261124150000` | Source exists. The strict `is_anonymous IS DISTINCT FROM 'false'` predicate is absent from all seven direct catalog RPCs; they still use `search_path=public`. | Strict confirmed-identity effect absent; blocked. |
| RC928 / RC929 | Exact whole-file aliases to Production ledger rows `20261130214332` and `20261130214439` are recorded and checked in the addendum. | Effects present under alternate ledger identifiers; preserve rows; do not replay. |

### Current execution disposition

- DEMO fixture was not inserted because there is no owner-approved test identity and the operator-only history gate remains open. The single confirmed Auth account was not assumed to be the approved platform root.
- No DEMO Auth user, platform-admin identity, business, branch, membership, product, price, order, or audit row was created.
- No DEMO/Production Edge Function was deployed or replaced.
- No Production database or migration was modified.
- Readiness remains **50/100** under the same weighted gate method; no release gate gained points in this continuation.
- Last safe action: refreshed DEMO/Auth/registry counts, reviewed PR #1216 and its operator runbook, compared deployed DEMO API/order Edge source with PR #1234, and reviewed the DEMO RLS-disabled advisory.

### Production Security Advisor — fresh read-only snapshot

A fresh Supabase Security Advisor read for `MANTIQATIX FINAL` completed with **0 Critical findings** in the returned security category. Warning-class findings included:
- 1 anon-callable SECURITY DEFINER function: `public.get_mnty_targeted_advertisements(...)`.
- 92 anonymous-access policy findings (policy-level linter warnings; not automatically proof of exposed sensitive rows).
- 66 authenticated-callable SECURITY DEFINER functions.
- Leaked Password Protection disabled.

The targeted-advertisement RPC was read directly: it has an empty `search_path`, filters active and APPROVED ads by the active date window and optional ad space, and clamps the output limit to 1–50. Its anon execution appears to serve the intended public advertising projection. This review does not resolve the remaining function/policy warnings; those require per-function/per-policy scope verification. Do not mass-revoke SECURITY DEFINER execution or add blanket RLS policies.

The zero-Critical Advisor result does **not** override the direct catalog migration read-back: RC464/RC484 registry-root helper contracts remain absent, RC485 prerequisites fail, RC486 serialization/index are absent, and RC923/RC925 confirmed-identity predicates remain absent.

## Current reassessment — 2026-12-01 03:19 UTC

This section supersedes the older point-in-time values above where they differ. The prior weighted score remains **50/100**, but the underlying evidence is now more specific.

### PR #1234 and source/test freshness

- Latest PR read: OPEN, not merged, not Draft, mergeable=true; current head `f239d944b89a9ae324fe223afea4130614c2970a`, base `dc9bcf05658692f17a65e614d6cc27c883a1e78a`, 129 commits ahead, 0 behind, 18 changed files.
- The latest current-head workflow set contains 11 runs; several are still queued/pending and several earlier reruns on intermediate heads were cancelled. The current combined Vercel status is failure with the account's `api-deployments-free-per-day` limit.
- Important comparability check: GitHub compare from the previously tested `9f45c6141136a675857cb42126a900d5ef4bc909` to `14a0f33d684c55d55933b8b29bc3b78762bea3c2` showed only 3 documentation files changed; compare from `14a0f33d684c55d55933b8b29bc3b78762bea3c2` to current `f239d944b89a9ae324fe223afea4130614c2970a` also showed only 3 documentation files changed. No application/source/test file changed in those intervals. Therefore the successful 11-workflow set on `9f45c614` remains applicable to the current code content, although the new latest-head workflow executions themselves have not all completed.
- Successful old exact-code workflow evidence: run `46556662535` completed with build/TypeScript, isolated employee-RBAC PostgreSQL, and Professional Dashboard browser E2E all passing. Pages run `46556662174` passed validation and deployed-origin redirect regression; actual Pages `deploy` and `validate_public_only` were skipped for the PR event. Do not call this a new deployment.
- The PR body still contains older point-in-time wording about `9f45c614`; use live PR metadata and the compare evidence above rather than treating that text as current.

### DEMO refresh

Read-only live state on `MantiqatiX-DEMO` (`lkijdgqanbqjudiducjt`):
- `auth.users`: 1; email-confirmed Auth users: 1.
- `public.tenants`: 1.
- `businesses`, `branches`, `user_memberships`, `catalog_items`, `catalog_item_prices`, and `orders`: all 0.
- `private.platform_admins`: 0.
- Live migration ledger: 15 rows. In addition to the previous 12-row inventory, it now includes `20261201004253 / rc928_catalog_profile_promotional_gallery_atomic_write`, `20261201031247 / demo_business_create_activation_order`, and `20261201031339 / demo_business_create_trim_runtime_fix`.
- Required history-only entry `20261128112652` is still absent. Its ACL effect is present, but the repository runbook still requires an authorized operator to use the interactive, DEMO-only Supabase CLI `migration repair` workflow. No direct SQL history edit or broad `db push`.
- PR #1216 remains OPEN / DRAFT / unmerged; latest read head `744235366466b915c6cb616f4ff3e6b37141fa19`. It still requires the history repair, owner approval of the exact confirmed DEMO Auth account, then a live authenticated Super Admin save/read/reset plus audit test. The existence of one confirmed Auth user is not owner approval; no identity has been placed in the registry.
- Security metadata: `private.mantiqatix_demo_bootstrap_ledger` is RLS=false / FORCE RLS=false, owner `postgres`, no policies, and direct SELECT privilege checks are false for `anon`, `authenticated`, and `service_role`. This is a Supabase table-inventory security warning requiring design review; do not auto-enable RLS without intended backend policies because that may break the bootstrap path.
- DEMO Supabase Advisor read: six RLS-enabled tables without policies (INFO), 38 authenticated-callable SECURITY DEFINER warnings, one anon-callable SECURITY DEFINER warning for the bounded targeted-ad RPC, and leaked-password protection disabled (WARN). These require function/table-by-table triage, not blanket revokes.
- DEMO has `api` ACTIVE v1, `catalog-admin` v1, `public-catalog` v2, `public-catalog-directory` v2, `catalog-platform-admin` v2, and `demo-order-create` v3. There is no `order-create` slug in the current DEMO Edge-function listing. The legacy `web/app.js` wrapper calls the literal `order-create` slug; confirm the actual preview's runtime configuration/route mapping before claiming the DEMO order path passed. No order was written.

### Production refresh

Read-only current Production counts remain:
- Businesses 10; branches 10; memberships 34; catalog items 49; price rows 30; orders 0.
- Migration ledger remains 317 rows through `20261130214439`.

The authoritative 89-source reconciliation now classifies:
- 2 exact whole-file source aliases (RC928, RC929);
- 5 source effects positively proven by direct physical read-back;
- 53 source files with at least one specific required effect absent by direct evidence;
- 29 sources unresolved or partial.
This is more informative than the earlier binary statement that 87 files did not match a single stored statement. The 53 are effect-level findings, not a claim that every effect in those migrations is absent.

Current deployed Production Edge versions:
- `api` v18, last updated 2026-10-05;
- `order-create` v9, last updated 2026-09-29;
- `catalog-admin` v24, last updated 2026-11-30;
- `public-catalog` v13 and `public-catalog-directory` v22, last updated 2026-11-29.

Direct source/deployed comparison confirms the current PR `order-create` source contains `canCreateOrderAsStaff` and exact business/branch staff checks; the deployed Production `order-create` v9 does not contain that helper. The PR fix is therefore not live in Production. The deployed Production `api` still contains an explicit CUSTOMER-role query, but is not byte-identical to the current source.
Current Production Supabase Advisor summary: 10 RLS-enabled tables without policies (INFO), 66 authenticated-callable SECURITY DEFINER warnings, one anon-callable SECURITY DEFINER targeted-ad warning, 92 anonymous-access-policy findings (WARN), and leaked-password protection disabled (WARN). The targeted-ad RPC is documented as a bounded public discovery function; review it and all other warnings individually. Do not mass-revoke or blanket-enable policies.

### Score reaffirmation

**Readiness remains 50/100 — NOT PRODUCTION READY.** The score is unchanged because the source/test files are identical to the previously tested code, while no new evidence closes the live DEMO acceptance, the Production migration/authorization prerequisites, or the restore/backup gate.

| Gate | Weight | Earned | Current basis |
|---|---:|---:|---|
| PR source and automated code validation | 20 | 20 | Current source equals the source from successful 9f45 code tests; later commits are documentation-only. |
| Authorization and branch-scope regression coverage | 20 | 20 | Shared tests/static validator pass on that unchanged source; live deployed Production order-create still lacks the PR staff helper. |
| Build and browser regression | 15 | 10 | Build, TypeScript, isolated RBAC PostgreSQL, dashboard browser E2E and Pages validation passed on unchanged code; no current PR deployment, Vercel quota failure remains. |
| Populated DEMO role acceptance | 15 | 0 | Tables still empty; one confirmed Auth user, no approved identity, zero platform roots; live UI/order acceptance not done. |
| Full 89-source Production effect reconciliation | 15 | 0 | 2 aliases + 5 physically proven + 53 with absent required effects + 29 unresolved/partial. |
| Production platform-root/catalog RPC prerequisites | 10 | 0 | RC464/484/485/486/923/925 requirements remain unfulfilled by current live read-back. |
| Encrypted backup/restore/rollback/RPO/RTO | 5 | 0 | No controlled encrypted backup and restore drill evidenced. |
| Explicit controlled Production release approval | 5 | 0 | No action-specific approval; intentionally not performed. |
| **Total** | **100** | **50** | **Blocked.** |

### Last step completed

Refreshed PR #1234 metadata, current-head workflow state and source-only commit deltas; re-read live DEMO migrations/counts, the confirmed Auth count and registry; rechecked the DEMO bootstrap ledger RLS/ACL; refreshed DEMO and Production Supabase Advisor warnings; read back Production Edge versions and verified that deployed Production `order-create` lacks the new PR staff-scope helper. All Supabase queries were read-only.

### Next actions

1. Authorized operator: complete only the interactive DEMO history repair for `20261128112652`, checking project ref `lkijdgqanbqjudiducjt` and version before confirming.
2. Project owner: explicitly approve the exact confirmed DEMO Auth account; an authorized operator then performs the documented registry bootstrap and validates the Super Admin acceptance flow. Do not copy Production credentials or identity.
3. Only after those operator gates, seed a clearly marked disposable DEMO fixture and run authenticated owner, branch-scoped staff, CUSTOMER, catalog read, price-consent, and order tests; verify the DEMO frontend function route mapping.
4. Reconcile and correct the 53 absent source effects and 29 unresolved/partial sources in a disposable PostgreSQL 17 environment; re-run the full chronological replay and adversarial tests.
5. Complete owner-controlled encrypted backup, separate Storage/Auth/Vault recovery, isolated restore/rollback, and measured RPO/RTO.
6. Prepare a separate explicit Production change request only after all non-production gates pass. No Production migration, Edge deployment, merge, or public deployment without action-specific approval.

## Safety for this reassessment

No Production database/Edge/Auth/Storage write, migration, grant, RLS change, merge, or deployment was performed. All Supabase activity in this reassessment was read-only. The only write is this documentation update on `docs/session5-handoff-20261201`.


## Preview loader repair — 2026-12-01

### Diagnosis

The Vercel project `mnti-demo` builds the Vite app from `apps/catalog-frontend` (deployment build events show the Vite build at the project root). The deployed app was configured for the GitHub Pages base path while Vercel serves the app at domain root:

- `apps/catalog-frontend/vite.config.ts` defaulted to `/MantiqatiX/`, so built asset URLs were wrong for Vercel root hosting.
- `apps/catalog-frontend/index.html` loaded `/MantiqatiX/config.js` as a fixed absolute path.
- `apps/catalog-frontend/public/config.js` selected Production Supabase for all hostnames, including the `mnti-demo` Vercel Preview.

### Code changes committed to PR #1234 branch

Branch: `fix/catalog-api-business-branch-scope-20261130`
Final observed HEAD: `eeda2f434040872ce37f05d939dbd4146c732f22`

- `d68f57bf13f034e905a48bc7290a400590854335`: Vercel uses `/` as Vite base; GitHub Pages continues to use its configured `VITE_BASE_PATH`.
- `ce877e2dd98ab9aa5476b98ff127f1481c079872`: config script loads through Vite's `%BASE_URL%`.
- `5b275f4a1ed9a824567d2044e0bf3ae7ae3e6a50`: `mnti-demo*.vercel.app` hostnames use the DEMO project's publishable key; unknown Vercel hostnames fail closed; the canonical GitHub Pages host retains Production configuration.
- `320a8405fe32cf010f4d2a0a56862813935786dc`: add `scripts/validate-vercel-preview-isolation.mjs`.
- `eeda2f434040872ce37f05d939dbd4146c732f22`: add `.github/workflows/vercel-preview-isolation.yml`.

### Validation and remaining blocker

- Latest GitHub Actions read-back for HEAD `eeda2f434040872ce37f05d939dbd4146c732f22`: `Vercel Preview Isolation` and the other PR workflows were still queued; no passing result has yet been observed.
- Vercel automatically created deployment `dpl_ALKF7dTpocRTmgPV5nTCu5wAwtfE` at commit `d68f57bf13f034e905a48bc7290a400590854335`. It is READY, but predates the HTML path and DEMO config commits, so it is not the completed fix and must not be presented as a verified working build.
- Deployment build logs show the earlier hard-coded `/MantiqatiX/config.js` warning. This is the precise defect addressed by the later HTML/config commits.
- A manual Preview deployment pinned to the final HEAD was refused by Vercel with HTTP 402: resource `api-deployments-free-per-day`, more than 100 deployments, `retryAfter=86400`. Do not attempt to bypass the limit or change billing automatically.
- Reattempt one Preview deployment after the Vercel quota is restored (or after the account owner resolves the limit), pinned to the then-current PR HEAD. Then confirm READY, inspect the final built HTML and test directory browse, sign-in, business creation and catalog reads only against DEMO.
- No Production Supabase writes, migrations, Edge Function deployment, merge, or Production deployment were performed for this repair.

### Safe disposition

The code changes are committed to the open PR but are not yet deployed as a complete Preview. Do not use the current Vercel alias for DEMO data entry until a deployment built from the complete final HEAD has passed the new isolation workflow and runtime smoke tests.

## Follow-up — current PR head and final Production residual read-back — 2026-12-01

- Current PR #1234 branch HEAD after tracker commits: `c3ef2981d7108dcb2a16682cc6ec0758c78b4f6a`. PR remains OPEN / NOT MERGED.
- Exact-head GitHub Actions returned 16 PR workflow runs, all QUEUED at the latest read. `Vercel Preview Isolation` run: [46571144243](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46571144243). No exact-head check is yet a PASS.
- Vercel has no deployment built from the current PR head. The newest available branch deployment remains `dpl_ALKF7dTpocRTmgPV5nTCu5wAwtfE`, READY for the earlier code commit `d68f57bf13f034e905a48bc7290a400590854335` only. It is not the final working Preview.
- The final code changes remain `Vite base=/` on Vercel, `%BASE_URL%config.js` script path, DEMO-only Supabase for exact `mnti-demo.vercel.app` / `mnti-demo-*.vercel.app` hosts, fail-closed behavior for deceptive/unknown hosts, and the corresponding Node regression test/Workflow. The strict host rule now rejects `mnti-demoevil.vercel.app`.
- Focused local Node harness passed: stable/deployment-specific MantiqatiX Vercel hostnames select the DEMO Supabase URL/key; unrelated and deceptive Vercel hostnames throw fail-closed; GitHub Pages retains the Production mapping. This is not a full Vite build, CI pass, browser E2E, or deployed Preview verification.
- Fresh read-only Production catalog query for RC440: 91 public SECURITY DEFINER functions have exactly `search_path=public`; 30 of these are executable by anon or authenticated; 17 exposed public SECURITY DEFINER functions have `search_path=public, pg_temp`. This matches the existing report's current 30/17 exposed-function tally. It does not prove which functions matched RC440's one-time dynamic DO block when it was historically executed, so RC440 remains unresolved.
- Fresh read-only RC463 query: `assign_default_owner_to_unowned_business()` remains SECURITY DEFINER with `search_path=public, auth`; its expected trigger is enabled; anon/authenticated/service_role EXECUTE are false. `capture_commission_rule_audit()` is SECURITY DEFINER with empty search_path; its expected trigger is enabled; anon/authenticated/service_role EXECUTE are false. RC463 remains partial/incompatible, not wholly absent.
- Fresh read-only RC464B predicate query: orders and order_status_history RLS=true; authenticated SELECT privileges true; orders permissive SELECT/ALL count 3 with all 3 expected policies; history count 2 with both expected policies. Current predicates PASS, but the preflight is read-only and creates no durable artifact; execution history remains unprovable. RC464B remains execution-unresolved / current-state-pass.
- The authoritative 89-source classification is unchanged: 2 exact aliases / 6 effects proven another way / 78 required effects absent or incompatible / 3 unresolved or partial (RC440, RC463, RC464B).
- All Production statements in this follow-up were SELECT/catalog metadata reads only. No Production migration, DDL/DML, ledger repair, ACL/RLS/GRANT, Auth, Storage, Edge, payment, wallet, settlement, or business/customer mutation occurred.

**Next:** current app Preview remains blocked by Vercel quota; do not use the earlier alias for DEMO data entry. Resume the final-head Vercel deployment and browser smoke once the owner resolves or the daily quota resets. Keep the full Production gate BLOCKED / NOT CERTIFIED.


## Vercel branch-scoped root-path fallback — 2026-12-01

- Read the current Vercel `mnti-demo` project environment variables with decryption disabled. Before the fix, the exact PR branch `fix/catalog-api-business-branch-scope-20261130` had no scoped Preview variables; similarly named DEMO variables existed only on two unrelated historical branches.
- Added exactly one Vercel environment variable: `VITE_BASE_PATH=/`, type `plain`, target `preview` only, scoped to `gitBranch=fix/catalog-api-business-branch-scope-20261130`. Vercel returned ID `hwoy8kTfABANveep`; read-back confirmed the value, Preview target, and exact branch scope. No Production or Development target was added.
- This is a fallback to the source's `process.env.VITE_BASE_PATH` when Vercel's `VERCEL=1` system variable is not exposed. The application browser runtime still takes its Supabase URL/key from `public/config.js`, which explicitly selects the DEMO project on the `mnti-demo` domain; this additional setting does not supply any Supabase key and does not change Production config.
- Current PR head observed after the latest docs-only update: `2db80e803afa742296954c790caa7a2fba897ff2`; PR #1234 remains OPEN / NOT MERGED. Exact-head runs are queued, including `Vercel Preview Isolation` [46571306545](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46571306545).
- No Vercel deployment for the current head has yet been created. The older READY deployment is still built from `d68f57bf...`, before the HTML/config and strict-host fixes. The manual deployment limit remains in force; no bypass was attempted.
- No Production environment variable was created, modified, deleted, or read with decryption. No Production Supabase write was performed.


## Final follow-up — Preview env and Production browser E2E selector — 2026-12-01

- Vercel project `mnti-demo` now has one additional scoped environment entry: `VITE_BASE_PATH=/`, plain type, Preview target only, exact branch `fix/catalog-api-business-branch-scope-20261130`, environment ID `hwoy8kTfABANveep`. Current read-back confirmed this exact single variable and branch scope. It is a build-path fallback only; no Supabase credentials were added through Vercel envs.
- Last code/config/test commit: `e5e4073f076bafd3b57700ccc53a324847fdeed6`. It adds `apps/catalog-frontend/tests/professional-dashboard.browser.e2e.mjs` production host-aware config selection (`vm.runInNewContext`, GitHub Pages hostname, assertions for PRODUCTION/WEBSITE_SUPABASE) and extends `scripts/validate-vercel-preview-isolation.mjs` to enforce the E2E contract. `.github/workflows/vercel-preview-isolation.yml` now also watches the E2E file on main pushes.
- Current PR #1234 HEAD after tracker updates: `de6f1b8b30177f27c8b1e78029aeac1bc8e54556`; OPEN / NOT MERGED. Latest exact-head GitHub Actions returned 19 runs, all QUEUED, including `Vercel Preview Isolation` [46571936254](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46571936254) and `Primary Catalog Frontend Validation` [46571936349](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46571936349). No exact-head PASS is recorded.
- Ran a focused JS runtime harness directly against the current `public/config.js` source at HEAD `2db80e803afa742296954c790caa7a2fba897ff2`: all three observed project Vercel hostname shapes selected DEMO; GitHub Pages selected Production; deceptive and unrelated Vercel hosts threw/fail-closed. Simulated the Vite base selector: Vercel system env gives `/`, scoped Preview fallback gives `/`, GitHub Pages default gives `/MantiqatiX/`. The HTML config reference is `%BASE_URL%config.js`. This is focused source/runtime logic evidence, not full Vite build, Playwright, or deployed-site evidence.
- Tried a public Git clone in the isolated local container for an independent npm build, but the container had no DNS access to github.com. No claim of a local full build is made. GitHub Actions remains QUEUED.
- Latest Vercel deployment list still has no deployment from current PR HEAD. The newest READY branch deployment is still `dpl_ALKF7dTpocRTmgPV5nTCu5wAwtfE` from `d68f57bf13f034e905a48bc7290a400590854335`, before the final HTML/config/strict-host/E2E changes. Manual Preview deploy is blocked by the previously returned 402 `api-deployments-free-per-day` quota. Do not use the older alias for DEMO records.
- Production boundary unchanged: no Production DB/SQL/migration, Auth, RLS/GRANT, Storage, Edge, payments/wallet/settlement, public production deployment, or customer/business mutation. Full platform remains BLOCKED / NOT CERTIFIED.

**Next action:** after GitHub Actions complete and Vercel's daily deploy limit is resolved/reset, deploy exactly the then-current PR HEAD as Preview, inspect root-built asset/config paths and DEMO runtime, then run public directory/auth/catalog/browser smoke tests against DEMO only.


## DEMO Vercel CORS correction — 2026-12-01

- Found a second independent Preview blocker: the active DEMO Edge Functions for `public-catalog-directory`, `public-catalog`, `catalog-admin`, and `catalog-platform-admin` rejected the Vercel Preview Origin even though the public directory backend returned HTTP 200 for its own GET requests. Browser CORS was not yet proven.
- Added the shared helper `supabase/functions/_shared/mantiqatix-vercel-preview-origin.mjs` with an explicit allowlist for only `https://mnti-demo.vercel.app`, `https://mnti-demo-islamnagy2022-6503.vercel.app`, and `https://mnti-demo-<alias>-islamnagy2022-6503.vercel.app` deployments. Rejects lookalike/unrelated domains, credentials, ports, non-HTTPS, and non-canonical origins.
- Source changes for all four functions and tests were committed to PR #1234 branch `fix/catalog-api-business-branch-scope-20261130`. The existing GitHub Pages/localhost origins and auth/function authorization guards are retained. Updated `scripts/validate-catalog-admin-cors-boundary.mjs` to assert the narrow DEMO exception without allowing wildcard CORS.
- Applied the CORS-only patch to DEMO Edge Functions; read-back confirms ACTIVE versions: `public-catalog-directory` v3 (`verify_jwt=false` preserved), `public-catalog` v3 (`false` preserved), `catalog-admin` v2 (`true` preserved), and `catalog-platform-admin` v3 (`false` preserved). Every function's deployed index uses `isAllowedMantiqatiXDemoVercelOrigin`, preserves `ORIGIN_NOT_ALLOWED`, and includes the shared helper file.
- Added `scripts/test-vercel-preview-cors.mjs` and a CI workflow step to send actual OPTIONS requests from the trusted Preview origin to all four functions, assert ACAO/method/header responses, and assert unrelated Vercel origins receive 403. `Vercel Preview Isolation` workflow is wired to run this script.
- Local Node harness for the helper passed 4 allowed project hostnames and 7 rejected hostile/invalid origins. A direct container curl attempt could not resolve the Supabase hostname (DNS unavailable in the current execution environment), so no live OPTIONS result is claimed outside CI.
- Current code commit that includes the CORS changes: `9f17c5d8646265910ec3835d2393e4039062e21c`; later test/tracker commits advanced the branch. PR #1234 remains OPEN / NOT MERGED.
- Latest observed `Vercel Preview Isolation` workflow at code head `bd6aa6ee53cf4d0d0a7e15f04d4851a32dfa3e5d`: [46573158209](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46573158209), QUEUED. `Catalog Admin CORS Boundary`: [46573152126](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46573152126), QUEUED. Exact-head CI passes are not yet verified.
- Vercel Preview deployment remains blocked by `api-deployments-free-per-day` 402 (>100 deployments/day; previous retryAfter 86400). Current READY branch alias was built from earlier commit `d68f57bf...`, before final loader/config/CORS changes. Do not use it for DEMO data entry.
- No Production Edge function, Supabase DB, Auth, Storage, environment variable, migration, RLS/GRANT, payment, wallet, settlement, or business/customer data was changed. Production remains read-only and the release gate remains BLOCKED / NOT CERTIFIED.

### Next steps
1. Confirm the `Vercel Preview Isolation` run completes and reports all four trusted OPTIONS preflights PASS and all four unrelated-origin checks rejected with HTTP 403.
2. After the Vercel quota is reset or owner-resolved, create a fresh Preview from the then-current PR HEAD, verify built root asset/config paths, and perform browser smoke tests against DEMO only.
3. Keep PR #1234 open and unmerged; do not modify or deploy Production without a separate explicit release approval.


## Latest CORS function deployment and pending real preflight — 2026-12-01

- DEMO CORS source and deployment are complete for the four current catalog API functions. Deployed/verified versions: `public-catalog-directory` v3 (`verify_jwt=false` preserved), `public-catalog` v3 (`false` preserved), `catalog-admin` v2 (`true` preserved), and `catalog-platform-admin` v3 (`false` preserved). Read-back confirmed all ACTIVE, each includes `mantiqatix-vercel-preview-origin.mjs`, each entrypoint uses `isAllowedMantiqatiXDemoVercelOrigin`, and each retains `ORIGIN_NOT_ALLOWED`.
- The allowlist admits HTTPS only for `mnti-demo.vercel.app`, `mnti-demo-islamnagy2022-6503.vercel.app`, and `mnti-demo-<alias>-islamnagy2022-6503.vercel.app`. It rejects any other Vercel project, lookalikes, user-info, non-HTTPS, ports, or non-canonical origins. This is not a wildcard `*.vercel.app` allowlist.
- Added test `scripts/test-vercel-preview-cors.mjs` and a step in `Vercel Preview Isolation`. It performs actual OPTIONS preflights to all four DEMO function endpoints from the exact branch alias, checking status, exact ACAO, allowed method and headers, and verifies unrelated Vercel Origins get HTTP 403. Added coverage to source validator. Updated `scripts/validate-catalog-admin-cors-boundary.mjs` to accept only GitHub Pages Production + the exact isolated DEMO Preview policy, with no wildcard CORS.
- Local Node harness for the shared helper passed four accepted and seven rejected origins. Direct HTTP `curl` attempts in this tool's container failed at DNS resolution (`Could not resolve host: lkijdgqanbqjudiducjt.supabase.co`); no live OPTIONS result is claimed outside CI.
- PR #1234 latest code head for the CORS patch was `9f17c5d8646265910ec3835d2393e4039062e21c`; later commits added the CORS preflight test and refined the Catalog Admin source contract. Current PR head after documentation refresh is tracked in the branch and remains OPEN / NOT MERGED. At the last read, `Catalog Admin CORS Boundary` [46573458702](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46573458702) was QUEUED, and `Vercel Preview Isolation` [46573158209](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46573158209) was QUEUED. No CI pass is claimed.
- Vercel still has no Preview deployment from the current PR head. Latest available READY deployment is the earlier `dpl_ALKF7dTpocRTmgPV5nTCu5wAwtfE`, commit `d68f57bf...`, predating the full HTML/config/CORS fix. Manual deploy remains blocked by `api-deployments-free-per-day` 402. Do not use that old alias for DEMO data.
- `VITE_BASE_PATH=/` remains scoped to Vercel Preview only and this exact branch. No Production Vercel environment setting, secret or key was changed.
- No Production Supabase database, Auth, Storage, RLS/GRANT, Edge Function, payment, wallet, settlement, or business/customer data mutation occurred. Production remains read-only and the overall Production gate remains BLOCKED / NOT CERTIFIED.

### Remaining proof required
1. GitHub `Vercel Preview Isolation` must finish with all four trusted OPTIONS preflights passing and all unrelated-origin requests receiving 403.
2. Vercel deployment quota must be reset/resolved by the account owner; create one Preview from the then-current PR HEAD and confirm the deployed SHA exactly matches it.
3. Test browser root asset/config loading, public directory, direct catalog, auth, and owner/staff/customer flows only against DEMO. Do not claim readiness before these pass.


## Latest final state — 2026-12-01 — PR head and queued CI

- PR #1234 latest HEAD after tracker-only commits: `63985bef2094b9f0c457bba1661d050edec12452`; OPEN / NOT MERGED. Latest application/function/test changes are in parent code/test commit `00cb966055503d0e29b7f26642c8e91e6eb9cc1c` and earlier CORS implementation commit `9f17c5d8646265910ec3835d2393e4039062e21c`.
- Exact code/test commit `00cb966...` latest run list: `Vercel Preview Isolation` [46573466528](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46573466528) QUEUED; `Catalog Admin CORS Boundary` [46573466708](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46573466708) QUEUED; `Primary Catalog Frontend Validation` [46573466841](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46573466841) CANCELLED. Other workflows include QUEUED and cancelled items. No exact code/test-head PASS is available.
- Current Preview deployment listing has no current PR code/test deployment. Latest READY branch deployment remains `dpl_ALKF7dTpocRTmgPV5nTCu5wAwtfE` on `d68f57bf...`, earlier than the final loader/config/CORS fixes. New deployment blocked by Vercel daily `api-deployments-free-per-day` quota.
- Current branch-specific Vercel setting: `VITE_BASE_PATH=/`, Preview-only, exact branch `fix/catalog-api-business-branch-scope-20261130`; read-back verified. No Production target.
- DEMO Edge function read-back versions: `public-catalog-directory` v3, `public-catalog` v3, `catalog-admin` v2, `catalog-platform-admin` v3. Their `verify_jwt` values remained false/false/true/false respectively. All are ACTIVE and use the narrow helper.
- Live OPTIONS requests have not been verified by this tool environment because direct curl could not resolve the Supabase hostname. The new GitHub Actions script will provide this test if/when the queued workflow runs. Do not represent the CORS network test as passed yet.
- Production remains unchanged and read-only. Existing production gate remains **50/100 — NOT READY FOR PRODUCTION**; this demo loader/CORS correction does not close the separate migration reconciliation, backup/restore, DEMO fixture, or release approval gates.