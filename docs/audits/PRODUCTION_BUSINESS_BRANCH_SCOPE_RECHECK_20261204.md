# Production business / branch authorization recheck — 2026-12-04

## Scope and method

Read-only inspection of Production project `moyhiluyhjsujhwlyeuu` on 2026-12-04. Queried the immutable Supabase migration ledger and current `pg_policies` definitions for `businesses`, `branches`, `departments`, `warehouses`, `stock_balances`, and `inventory_transactions`.

No SQL writes, migration application, policy changes, grants, Edge deployments, or application-data changes were performed.

## Migration ledger

- Production ledger: **328 rows**, latest version `20261203195847`.
- Exact source versions `20261114010000` (RC465), `20261114020000` (RC466), and `20261119040000` (RC484): **0 rows**.
- Name search for RC466 / business-branch scope found only `20261026092940:rc107_catalog_manager_business_branch_scope`; this is not the RC466 business/branch/inventory policy repair.
- The checked-in RC466 candidate is `supabase/migrations/20261114020000_rc466_business_branch_read_scope_hardening.sql`, with a disposable PostgreSQL fixture, behavioral integration test, static validator, and forward-replay wiring. It remains source-only with respect to Production.

## Live policy observations

- The six inspected tables currently have **37 RLS policies** in total.
- `branches_member_read` checks active membership and matching tenant only; it does not constrain `business_id` or `branch_id`.
- `branches_manager_write` checks active OWNER/ADMIN/MANAGER membership and matching tenant only. Client write grants were not inferred from the presence of the policy.
- `branches_super_admin_write` checks a tenant membership with SUPER_ADMIN role plus `permissions.scope='PLATFORM'` and `full_control=true`; it is not bound to the private platform-admin registry.
- `businesses_member_select` checks active membership and matching tenant only.
- `departments_member_read`, `warehouses_member_read`, `stock_balances_member_read`, and `inventory_transactions_member_read` currently check active membership and matching tenant only, without exact business/branch scope.
- The corresponding write policies for departments, warehouses, and inventory transactions also use tenant-level membership predicates; branch/business matching is absent in the live policy expressions.
- No policy in the six-table sample references `mnty_can_platform_admin()` in its `qual` expression.
- Restrictive anonymous-session guards are present on branches and the inventory tables. This finding is **not** an anonymous-role bypass claim.
- The public `businesses` showcase policy remains a separate intentional read path for ACTIVE businesses with `settings.showcase=true`; this public path must be preserved during repair.

## Interpretation

The live evidence supports a **same-tenant business/branch isolation gap** for the inspected business and inventory surfaces. It does not establish cross-tenant access, nor does it prove that all operations are exploitable: table grants, policy command semantics, Edge/RPC paths, and real role sessions must be evaluated together.

RC466 is the existing candidate repair for the observed policy family. Its disposable tests cover unscoped tenant OWNER, business-level MANAGER, branch-scoped OWNER/MANAGER, BUSINESS_OWNER, inactive membership, CUSTOMER, EMPLOYEE, tenant-B manager, noncanonical SUPER_ADMIN, registered platform root, anonymous Auth, and shared business-wide inventory rows. Run the exact-head PostgreSQL 17 and chronological forward-replay workflows before considering release.

## Release boundary

- Keep Production unchanged.
- Do not apply RC466 independently or bypass the full migration chain.
- Require exact-head PostgreSQL 17 test success, complete source/ledger reconciliation, disposable chronological replay, current backup and independent restore rehearsal, and coordinated release approval before any Production rollout.
