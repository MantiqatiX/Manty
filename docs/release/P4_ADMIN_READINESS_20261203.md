# P4 — Admin Dashboard Release Gate (2026-12-03)

## Decision

**P4 implementation: PARTIAL / NOT CERTIFIED.**  
**Production release: BLOCKED.**  
PR: [#1246](https://github.com/MantiqatiX/Manty/pull/1246) — Draft only.

This record distinguishes repository implementation, isolated preview evidence, and live Production evidence. It is not a production certification.

## Scope from the project source of truth

P4 covers:
- Super Admin and the central control center.
- Activity/business administration.
- User and membership administration.
- Subscription administration.
- Content and directory management.
- Activity taxonomy, with Activity as the primary classification and Specialty nested under Activity.
- Operational reports and statistics.

## Changes implemented on the P4 branch

- Added operational report cards for subscription states, product/service mix, governorates, activities, specialties, and user membership states.
- Added aggregate-only CSV export with Arabic UTF-8 BOM, CRLF rows, correct quoting, and spreadsheet-formula neutralization. The export excludes account identifiers, personal contact fields, and audit payloads.
- Added a first-class Super Admin Control Center tab and a browser route/return regression.
- Added desktop/mobile browser acceptance for report cards and CSV download.
- Corrected Vercel monorepo installation/build commands so Vite is installed from `apps/catalog-frontend`.
- Added a Vercel root runtime resolver and fail-closed Preview contract. Preview requires the isolated DEMO Supabase project and an anonymous/publishable browser key; it rejects Production project configuration, disables referral sharing, uses an isolated auth-storage key, and serves a root `/config.js` with `noindex,nofollow`.
- Added build and browser tests for the Vercel Preview root.
- Disabled taxonomy deletion and platform-settings save in the P4 branch UI pending a transaction-atomic settings/audit backend.
- Added a server-side fail-closed response for `SAVE_SETTINGS` (HTTP 503, `ATOMIC_SETTINGS_AUDIT_UNAVAILABLE`) before the old upsert/audit path. The client also rejects settings mutations so a stale UI cannot claim a successful save.

No Production database migration, RLS change, GRANT, Auth change, or Edge Function deployment was performed for this PR.

## Live Production read-only findings

Project: `MANTIQATIX FINAL` (`moyhiluyhjsujhwlyeuu`).

### Platform authority and table access

- `private.platform_admins`: RLS enabled; FORCE RLS is **not** enabled. The policy `mnty_deny_unexposed_platform_admins` denies `anon` and `authenticated`; direct SELECT is false for both roles. `service_role` can read the registry for authorized server-side work.
- `public.platform_custom_roles` and `public.platform_role_assignments`: RLS and FORCE RLS enabled. Direct SELECT is false for `anon` and `authenticated`; the UI uses guarded RPCs.
- `public.bizcatalog_platform_settings`: RLS enabled; FORCE RLS is not enabled. The only observed policy is service-role-only. Direct SELECT is false for `anon` and `authenticated`.
- The live settings table has no trigger and no transaction-atomic settings/audit RPC was found in the inspected public function names. The legacy Edge `SAVE_SETTINGS` implementation upserts settings and then attempts a separate audit insert; the branch therefore blocks this action until a transaction-atomic replacement exists.

### Super Admin / employee RPC review

The live platform-administration RPCs inspected are SECURITY DEFINER with an empty `search_path`. Direct execution by `anon` is false. Their `authenticated` execution is guarded by the platform-admin registry and JWT checks. The platform registry resolver is based on `auth.uid()` and the protected `private.platform_admins` table.

The employee-list compatibility wrapper delegates to `mnty_business_employee_list_scoped`. That scoped function rejects missing/anonymous identities, validates the business/tenant and optional branch pairing, then requires an active owner/admin membership or an explicit `EMPLOYEES.VIEW` / `EMPLOYEES.MANAGE` permission. The shared permission resolver also denies missing/anonymous identities and evaluates only the platform registry, scoped membership permissions, or active scoped custom-role assignments.

Important distinction: authenticated execution of a SECURITY DEFINER RPC is not by itself proof of a vulnerability, nor is it proof of safety. The individual authorization predicates and negative-scope tests remain the acceptance criteria.

### Supabase Advisors — whole Production project

Fresh advisor snapshot observed on 2026-12-03:
- Security: 69 authenticated SECURITY DEFINER execute warnings, one anonymous SECURITY DEFINER warning, leaked-password protection disabled, and 10 RLS-enabled/no-policy informational findings. Some of the SECURITY DEFINER functions are deliberate guarded APIs; each exposed function still needs a documented authorization review. The anonymous targeted-advertising function is read-only and filters active/approved, date-valid advertisements with a bounded result limit, but its public exposure remains an explicit review item.
- Performance: 377 auth/RLS initialization-plan warnings, 28 multiple-permissive-policy warnings, 132 unindexed foreign-key informational findings, and 65 unused-index informational findings.
- Health advisor: no findings in the returned snapshot.

These project-wide findings are not all caused by P4 and must not be “fixed” by indiscriminately revoking every SECURITY DEFINER function or removing public-read policies. They require per-function/table classification, tests, and change-specific approval.

## Verification state

- Vercel Preview at commit `ca20a610e88d8ce8dc65f76c920d76b3f5898209` reached READY. Direct HTTP checks on that deployment returned 200 for `/` and `/config.js`; HTML used root config/assets and `noindex,nofollow`; generated config contained only the DEMO project reference and no Production project reference or service-role token.
- That Preview is an earlier commit than the latest settings hardening. A new Preview for the latest head must be checked before browser acceptance is reported.
- A Primary Catalog Frontend Validation run on an earlier head failed TypeScript because the read-only settings UI retained a stale `settingsFeedback` reference. That reference was removed in the next commit. Validation for the corrected head is pending; do not carry the earlier failure forward as the latest result.
- The browser suite now includes the 10-tab admin navigation, control-center return flow, report cards, aggregate CSV download, and read-only checks for taxonomy/platform settings. It has not yet passed on the latest head.

## Remaining P4 acceptance gates

1. Pass exact-head TypeScript/build, PostgreSQL employee RBAC, and professional-dashboard browser E2E.
2. Pass the updated activity-module/settings validator proving no write request is sent while atomic persistence is unavailable.
3. Deploy the updated P4 Preview and verify root config, Demo project isolation, noindex, desktop/mobile boot, and browser console cleanliness.
4. Verify directory/activity create, update, publication, rejection, deactivate/reactivate, and subscriber membership operations with authenticated, disposable DEMO identities and business/branch fixtures.
5. Implement the transaction-atomic settings-and-audit RPC, including rollback-on-audit-failure, platform-registry authorization, validation, and negative tests. Only then may taxonomy, activity-module, and platform-settings writes be enabled.
6. Reconcile Production migrations to physical objects, deployed Edge bundles/secrets/schema, platform-admin RLS/FORCE-RLS design, backup/restore with measured RPO/RTO, and payment/finance sandbox evidence.

## Release instruction

Keep PR #1246 Draft and unmerged. Do not deploy migrations or changed Edge Function bundles to Production. Do not enable the disabled settings/taxonomy writes. P4 becomes releasable only when the exact-head CI and DEMO end-to-end tests pass and all Production security/recovery release gates are independently reconciled and approved.
