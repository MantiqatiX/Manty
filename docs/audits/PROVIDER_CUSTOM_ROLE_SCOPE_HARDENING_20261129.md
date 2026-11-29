# PROVIDER Custom-Role Scope Hardening — 2026-11-29

## Scope

This is a source-only hardening change on `dev/demo-admin-compat-20261128` in PR #1216. It does not apply the migration to the live DEMO project or to Production.

## Defect

The previous `mnty_platform_has_permission` resolver treated a PROVIDER assignment with `business_id IS NULL` as matching any business in the same tenant. The Super Admin role-assignment UI also sent a null business id for PROVIDER assignments even though it presents a selected business reference. Together, these behaviors widened the intended role scope.

## Repair

- `supabase/migrations/20261129060000_guard_provider_custom_role_scope.sql` requires active PROVIDER assignments to have a concrete `business_id` and a null `branch_id`.
- PROVIDER permission evaluation requires `p_business_id IS NOT NULL`, `a.business_id = p_business_id`, and `a.branch_id IS NULL`.
- Legacy unscoped PROVIDER assignments fail closed immediately after the migration. They remain removable: an explicit inactive assignment update is permitted so the owner can revoke the old row through the existing control center.
- `apps/catalog-frontend/src/components/admin/SuperAdminControlCenter.tsx` passes the selected business id for PROVIDER assignments and clarifies the exact scope in Arabic.

## Regression coverage

The compatibility integration file now includes disposable behavior checks for TENANT, BUSINESS, BRANCH and PROVIDER role scopes, invalid PROVIDER assignment inputs, role deactivation/revocation, protected registry root behavior, anonymous denial, and revocation of a simulated legacy null-business PROVIDER assignment. Synthetic fixtures are enclosed in `BEGIN ... ROLLBACK`.

The static validator reads the new migration and checks its exact-business condition and required integration-test markers. The forward replay workflow in this branch invokes the static validator and then applies every post-checkpoint migration to an isolated disposable Supabase stack before running `demo_admin_control_center_compatibility.sql`.

## Current state

- Branch: `dev/demo-admin-compat-20261128`
- PR: #1216, still Draft and unmerged
- Source changes: migration, UI payload/label, behavior tests, validator, replay workflow
- Validation: exact-head workflow results must be checked after branch CI completes; do not infer PostgreSQL replay success from unrelated CI jobs or Vercel preview status
- Live DEMO: no database, Auth or Edge changes performed by this repair
- Production: no changes; full release remains BLOCKED / NOT CERTIFIED

## Required gates before any activation

1. Exact-head full forward migration replay and all relevant CI checks pass.
2. Owner-authorized interactive repair of DEMO migration-history version `20261128112652`; no direct SQL history edit or broad migration push.
3. Project owner explicitly approves the exact confirmed DEMO Auth identity for platform administration.
4. Authenticated live DEMO Super Admin save/read/reset and audit acceptance passes. Activity-module settings writes remain disabled until then.

The migration must not be applied to Production independently or outside a coordinated, approved release.

## Exact-head test closeout — 2026-11-29

Focused PostgreSQL 17 workflow [46215404259](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46215404259) passed on source head `50fbf314d0363a9a373e636948e9306b1c31769a`: static validator, isolated schema fixture, migration application, role-scope behavior, legacy fail-closed/revocation, and teardown all succeeded. Companion exact-head checks also passed. This is source/CI evidence only, not live DEMO acceptance or Production deployment. PR #1216 stays Draft pending current-main synchronization and owner/operator DEMO gates.
