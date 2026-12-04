# RC466 strict confirmed-auth boundary — 2026-12-04

## Finding

The RC466 candidate previously used the expression
`coalesce((auth.jwt() ->> 'is_anonymous'), 'false') <> 'true'`
in 20 authenticated business, branch, department, warehouse, stock, and inventory policy predicates. A missing claim therefore passed the non-anonymous check.

The candidate fixture's registry helper also checked only membership in `private.platform_admins`, without requiring an explicit confirmed Auth claim.

## Changes

- Replaced all 20 policy predicates with a fail-closed condition requiring non-null `auth.uid()` and explicit `auth.jwt()->>'is_anonymous' = 'false'`.
- Tightened the disposable RC466 fixture's `mnty_can_platform_admin()` helper to the same identity boundary.
- Added integration cases proving a branch manager with a missing anonymous claim cannot read any of the six protected tables or update a department.
- Added a registry-listed platform root case proving a missing anonymous claim does not grant global access.
- Updated the RC466 static validator to require all 20 strict predicates and the missing-claim behavior cases.
- Updated the dedicated RC466 workflow to use PostgreSQL 17, matching the production database major version used by the other security parity workflows.

## Verification state

The changes are source-only. GitHub Actions was triggered on the exact source commit, but the PostgreSQL 17 and static validation jobs were queued at the last check. No test pass is claimed until the jobs complete successfully.

## Production boundary

No Production migration, grant, RLS policy, Auth setting, Edge Function, or application data was modified. RC466 remains blocked from Production until full chronological replay, migration-source reconciliation, verified backup, and independent restore rehearsal are complete.
