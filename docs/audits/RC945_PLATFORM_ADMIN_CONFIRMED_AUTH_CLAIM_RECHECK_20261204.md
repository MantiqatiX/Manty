# RC945 — explicit confirmed-auth claim for platform-root helpers

Date: 2026-12-04

## Live read-only evidence

Production project `moyhiluyhjsujhwlyeuu` was queried without writes.

- `public.mnty_is_registered_platform_admin()` is SECURITY DEFINER with an empty search_path and reads `private.platform_admins`.
- `public.mnty_can_platform_admin()` is SECURITY DEFINER with an empty search_path and delegates to the registry helper.
- Both helpers deny anon execution, grant authenticated execution, and deny service_role execution.
- The registry helper currently uses `COALESCE((auth.jwt() ->> 'is_anonymous')::boolean, false) = false`. A missing claim is therefore treated as non-anonymous instead of failing closed.
- A fresh policy inventory found 57 policies across 24 tables still calling the legacy `public.is_platform_admin()`; five policies call the registry-backed `public.mnty_can_platform_admin()`.
- The legacy `public.is_platform_admin()` remains SECURITY INVOKER with `search_path=public` and infers platform authority from any active tenant ADMIN/SUPER_ADMIN membership.

## Forward repair

Added source-only migration `20261204050000_rc945_platform_admin_explicit_confirmed_auth_claim.sql`.

- Replaces only the body of `public.mnty_is_registered_platform_admin()`.
- Requires non-null `auth.uid()`.
- Requires the JWT claim `is_anonymous` to be explicitly the string `false`.
- A missing claim, anonymous claim, or missing Auth identity fails closed.
- Uses an empty search_path and schema-qualified references.
- Preserves the existing function owner and ACL because this is `CREATE OR REPLACE FUNCTION` and does not issue GRANT/REVOKE statements.

The existing RC484 candidate separately hardens the legacy `is_platform_admin()` function used by the 57 remaining legacy policies. Both repair paths are needed.

## Verification added

- Extended disposable PostgreSQL 17 integration coverage for missing-claim denial and confirmed registered-root success through both helpers.
- Extended the static source validator.
- Extended `.github/workflows/platform-admin-rls-helper.yml` to apply the two exact Dec-3 live migrations, then RC945, then behavioral tests.

## Safety boundary

RC945 is not applied to Production. No Production database, Auth, grants, RLS, Edge Function, payment, or application data was changed. Production release still requires exact-head PostgreSQL 17 CI, complete chronological migration replay, a current backup, independent restore rehearsal, and coordinated approval.
