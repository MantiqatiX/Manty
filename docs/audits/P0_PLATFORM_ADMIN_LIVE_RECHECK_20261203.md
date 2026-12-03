# P0 Platform Admin — live registry helper parity recheck

**Checked:** 2026-12-03  
**Production project:** `MANTIQATIX FINAL` (`moyhiluyhjsujhwlyeuu`), PostgreSQL 17.6.1.155  
**Repository:** `MantiqatiX/Manty`  
**Scope:** read-only Production inspection plus source/CI parity work; no Production mutation.

## Verified live state

- Production migration ledger contains 328 records; latest is `20261203195847`.
- Two registry-helper migrations were applied directly to Production on 2026-12-03 and were absent from the checked-in `main` source at this review:
  - `20261203195838_platform_admin_registry_boolean_guard` — 1,017 characters, MD5 `e72342d5286bf9b2ba6c8c57bc5d28c8`.
  - `20261203195847_platform_admin_helper_registry_only` — 951 characters, MD5 `57329443c0983ac1e14ee1f3d2510c8f`.
  - Its preserved SQL comment names `20261203153000_platform_admin_registry_boolean_guard.sql`, while the actual applied prerequisite ledger/source version is `20261203195838`. The migration body itself is kept byte-for-byte for parity; treat this as a source-comment/version-reference discrepancy and correct only through a separate reviewed documentation or forward-only follow-up, not by rewriting the recorded statement.
- `public.mnty_is_registered_platform_admin()` is SECURITY DEFINER with an empty search_path. It returns true only for a non-null `auth.uid()`, a non-anonymous Auth JWT, and a matching `private.platform_admins.user_id`.
- `public.mnty_can_platform_admin()` is SECURITY DEFINER with an empty search_path and delegates to the registry-only function.
- The registry has RLS enabled. It does not yet have FORCE RLS. Direct table privileges for `anon` and `authenticated` are absent; the trusted `service_role` retains SELECT/INSERT/UPDATE/DELETE.
- The two live migration statements are preserved byte-for-byte in this branch. The validator checks their recorded character counts and MD5 digests.

## Separate P0 blocker remains

The generic RLS helper `public.is_platform_admin()` is still the legacy SECURITY INVOKER implementation that infers global authority from any ACTIVE tenant membership with role `ADMIN` or `SUPER_ADMIN`. Its current dependency footprint is 57 policy references across 24 tables (56 references / 23 tables in `public`, plus one reference in `storage`).

The checked-in RC484 migration (`20261119040000_rc484_registry_backed_is_platform_admin.sql`) is the designed source correction. It forces RLS on the private registry and makes `is_platform_admin()` consult only the registry. RC484 source/isolated PostgreSQL 17 coverage is merged, but the RC484 migration version is not present in the current live migration ledger; Production behavior remains uncorrected and must not be declared fixed.

## Additional P0 caller-path status

The current `public.mnty_can_platform_admin()` is now registry-backed and uses an empty `search_path`. Four authenticated SECURITY DEFINER functions still call it with non-empty paths:
- `admin_create_global_ad(...)` — `public, pg_temp`
- `fulfill_digital_page_publish(...)` — `public, pg_temp`
- `review_mantigo_captain_application(...)` — `public`
- `set_mantigo_financial_config_backend(...)` — `public`

For each, anon EXECUTE is denied and authenticated EXECUTE is retained. RC469 already contains the exact forward migration to set all four paths empty without changing function bodies or grants. RC471 contains additional MantiGO caller hardening. The live migration ledger has no exact entries for RC464, RC469, RC471 or RC484; do not apply any of them independently.

## Additional P0 MantiGO global admin and financial callers

Read-only Production body inspection confirmed four authenticated SECURITY DEFINER functions still use broad active tenant membership authorization and `search_path=public`:
- `get_mantigo_admin_dashboard_backend(uuid)` — returns global ride and financial aggregates after an active ADMIN/SUPER_ADMIN/OWNER/BUSINESS_OWNER/MANAGER/OPERATIONS/OPERATIONS_MANAGER role check.
- `get_mantigo_admin_financial_report_backend(uuid,timestamptz,timestamptz)` — returns global financial-ledger aggregates after a broad active membership role check. Its live body still references `amount` and `captain_amount`, which do not exist on the live ledger; canonical live columns include `gross_amount` and `captain_net_amount`.
- `expire_stale_mantigo_rides_backend(uuid,integer)` — expires stale open rides globally after a broad active membership role check.
- `settle_mantigo_captain_backend(uuid,text,text)` — can start the captain settlement/journal path after a broad active membership finance/admin role check.

All four have anon EXECUTE denied and authenticated EXECUTE granted. RC471 already provides forward replacements for these routines, a registry-backed `mnty_can_platform_admin()`, exact schema preflights and downstream caller protection. Its live migration ID `20261117190000` is absent. Do not invoke these functions with production credentials; do not replace them individually. The complete RC464/RC469/RC471/RC484 chain must be rehearsed and released under the approved recovery gate.

## SECURITY DEFINER triage

The live public schema currently has 156 SECURITY DEFINER functions. Advisor visibility reports 69 authenticated-callable and one anon-callable. All 156 have an explicit function-level search_path in the current catalog snapshot. This is an inventory, not a finding that each function is exploitable. The one anonymous-callable routine is `get_mnty_targeted_advertisements(...)`, which exposes only active/approved advertisement fields under its current query contract; it requires an intentional public-API test, not a blanket revoke.

## CI work in this branch

- Restore the exact two live migration statements to version-matched source files.
- Add a disposable PostgreSQL 17 fixture and behavior checks for registered platform root, tenant ADMIN/SUPER_ADMIN denial, anonymous Auth JWT denial, null identity denial, function ACLs, registry table ACLs, FORCE RLS, and trusted service-role boundary.
- Add a source-parity validator and a dedicated GitHub Actions workflow.

## Remaining release gates

1. RC484 must be included in a reconciled chronological production-release chain with its dependent RC485+ changes and tested against the current schema checkpoint.
2. The source/live migration ledger and physical-effect crosswalk is still not fully reconciled; never synthesize migration history or replay an uncertain migration.
3. A real encrypted Production database + Storage backup, off-site retrieval, Vault recovery, isolated PostgreSQL 17 restore/rollback, and measured RPO/RTO are not evidenced.
4. Auth negative E2E (permanent user vs anonymous Auth user), cross-tenant/business/branch adversarial tests, and full Edge/RPC deployment parity remain open.
5. Keep Production read-only until the operator-owned recovery/approval gate is satisfied.

**Disposition:** the live Dec-3 helper work is now represented in source with exact parity tests in this branch. The platform-admin P0 is **not complete**: RC484 remains a live blocker.
