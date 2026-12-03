# P0 live platform-admin and identity security recheck

**Checked:** 2026-12-04  
**Production project:** `MANTIQATIX FINAL` (`moyhiluyhjsujhwlyeuu`), PostgreSQL 17.6.1.155  
**Repository:** `MantiqatiX/Manty`  
**Scope:** read-only Production inspection and source/CI parity work; no Production mutation.

## Production facts verified

- Production migration ledger contains 328 rows; latest is `20261203195847`.
- Live migrations `20261203195838_platform_admin_registry_boolean_guard` and `20261203195847_platform_admin_helper_registry_only` are present.
- Both live migration statements were read from `supabase_migrations.schema_migrations.statements[1]` and are preserved byte-for-byte in the accompanying source files (1,017 and 951 characters; MD5s are enforced by the validator).
- `mnty_is_registered_platform_admin()` checks non-null `auth.uid()`, rejects `is_anonymous=true`, and checks `private.platform_admins`. `mnty_can_platform_admin()` delegates to that helper.
- `private.platform_admins`: RLS enabled, FORCE RLS disabled; owner is `postgres` with BYPASSRLS; direct SELECT is denied to `anon` and `authenticated`.
- `public.is_platform_admin()` remains the legacy SECURITY INVOKER function deriving global authority from active tenant membership with role ADMIN or SUPER_ADMIN.
- Its live RLS footprint is 57 references across 24 tables (56 policies / 23 public tables, plus one storage policy).
- RC484 source exists in `main` and is covered by isolated PostgreSQL 17 tests, but its migration version `20261119040000` is absent from the live ledger. RC484 remains the blocking fix for the legacy global helper.

## Other live P0 security observations

- Supabase Security Advisor currently reports:
  - 1 anon-executable SECURITY DEFINER function: `get_mnty_targeted_advertisements(...)`.
  - 69 authenticated-executable SECURITY DEFINER functions.
  - 92 Anonymous Access Policy findings.
  - leaked-password protection disabled.
  - 10 RLS-enabled tables with no policies (default deny for client roles; verify intended service-only use).
- `get_mnty_targeted_advertisements(...)` is a public read RPC that returns only ACTIVE + APPROVED advertisement fields and caps results to 50; treat it as an intentional public endpoint subject to explicit output/abuse tests, not a blanket revoke.
- Among the 69 authenticated-executable SECURITY DEFINER functions, 21 have an empty search_path, 32 use `search_path=public`, and 16 include `pg_temp`. Each function needs caller-identity, tenant/business/branch scope, parameter-forgery, and owner/ACL review; the Advisor warning alone is not proof of exploitability.
- 92 Anonymous Access Policy findings are not proof of 92 exposed tables. The live schema contains 9 Auth users and 0 anonymous users. Restrictive `is_anonymous` policies exist on many tables, while 54 authenticated-policy tables lack such a restrictive guard. Several of those have no client table grants; the remaining tables require per-policy scope review before changing grants or RLS.
- Auth leaked-password protection requires an Auth configuration change not available through the connected read-only project actions.

## Source/CI work

- Restore the two exact Dec-3 Production helper migration statements as version-matched SQL files.
- Add a disposable PostgreSQL 17 fixture and behavior tests for registered root, tenant ADMIN/SUPER_ADMIN denial, anonymous Auth denial, null identity denial, function ACLs, registry table ACLs, and service_role boundary.
- Add exact statement character-count/MD5 validation and a dedicated PostgreSQL 17 GitHub Actions workflow.
- No Production SQL, Auth, RLS, GRANT, Storage, Edge Function, financial, or user/business-data mutation was performed.

## Release gates

1. Reconcile RC484 into the chronological forward-only Production migration chain and replay from the exact current Production schema checkpoint.
2. Obtain and verify a current encrypted Production database + Storage backup, off-site retrieval, Vault recovery, isolated PostgreSQL 17 restore/rollback, and measured RPO/RTO.
3. Finish the 69-function SECURITY DEFINER caller/tenant/branch review and the 54-table anonymous-session policy gap review.
4. Verify directory contact-consent migrations and deployed Edge Function parity before re-enabling directory write/read behavior.
5. Enable leaked-password protection through an authorized Auth configuration path and re-run the Auth security check.
6. Keep Production read-only until the operator-owned recovery/approval gate is satisfied.

**Disposition:** platform-admin P0 is not complete. The Dec-3 registry helper source parity is now isolated in this branch; RC484 and the additional P0 gates remain open.
