# RC933 platform-admin forward repair — design and Production evidence

**Checked:** 2026-12-04  
**Target:** `MANTIQATIX FINAL` (`moyhiluyhjsujhwlyeuu`), PostgreSQL 17  
**Production access:** read-only; this change is prepared for review and isolated CI only.

## Verified live condition

- `public.is_platform_admin()` is currently SECURITY INVOKER, has `search_path=public`, and returns true when any active `public.user_memberships` row has role `ADMIN` or `SUPER_ADMIN`.
- This legacy predicate is referenced by 57 live RLS policy expressions across 24 tables (18 SELECT, 17 UPDATE, 15 DELETE, 7 ALL).
- `private.platform_admins` has RLS enabled but FORCE RLS disabled. Its owner and the current helper owner are both `postgres`; that role has BYPASSRLS. Direct table SELECT is denied to `anon` and `authenticated`.
- The separate `mnty_is_registered_platform_admin()` and `mnty_can_platform_admin()` helpers are already live, registry-backed SECURITY DEFINER functions with an empty search_path.
- The Production migration ledger has 328 rows through `20261203195847`; RC484 version `20261119040000` is not present.
- The 89 immutable versions in the current release contract have 0 exact version-ID matches in the live ledger. This is a migration-history/effect reconciliation blocker; do not replay or synthesize history.

## Why RC933 is proposed

The existing RC484 migration replaces the generic helper with a registry-only SECURITY DEFINER lookup and enables FORCE RLS. Its current source body does not explicitly reject an Anonymous Auth JWT. The live Dec-3 helper `mnty_is_registered_platform_admin()` already rejects anonymous Auth identities, but the legacy helper called by 57 RLS policies does not.

RC933 is a new forward-only repair version after the live ledger. It:
- validates the protected registry, owner/BYPASSRLS relationship, client ACLs and the audited 57-policy/24-table footprint;
- enables FORCE RLS on `private.platform_admins`;
- changes `public.is_platform_admin()` to consult only the registry and to require non-null `auth.uid()` plus `is_anonymous=false`;
- uses SECURITY DEFINER with an empty search_path and schema-qualified objects;
- denies function execution to PUBLIC, anon and service_role, retaining authenticated execution for RLS evaluation.

## Test coverage

The disposable PostgreSQL 17 workflow reuses the RC484 fixture and its existing adversarial command matrix, but changes the starting fixture so the registry begins with RLS enabled and FORCE RLS disabled (matching current Production). It then applies RC933 and runs:
- 57 policy / 24 table shape checks;
- registry owner and FORCE RLS checks;
- function ACL checks;
- tenant ADMIN and SUPER_ADMIN cross-tenant read/write denial;
- tenant-local business/branch permissions preserved;
- registered platform-root global permissions preserved;
- anonymous Auth identity denied even when its UUID is present in the registry;
- null identity denied.

## Release restrictions

- RC933 is not applied to Production by this PR.
- Production application requires a verified current encrypted DB + Storage backup, a tested restore/rollback, exact source/live migration crosswalk and chronological forward-chain replay from the current Production checkpoint.
- The migration changes RLS and GRANT behavior; apply only through the approved Production release gate.
- Leaked-password protection and the remaining SECURITY DEFINER / Anonymous Auth reviews are separate P0 tasks.


## Explicit missing-claim fail-closed correction

The RC933 helper predicate was tightened before release: it now requires a non-null `auth.uid()` and the exact JWT claim `is_anonymous=false`. A missing claim no longer falls through to a false default. The RC933 disposable PostgreSQL regression now covers anonymous=true, missing `is_anonymous`, explicit false, and null UID. The source validator rejects a `COALESCE` fallback in this helper.
