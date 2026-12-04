# RC935 — Confirmed Auth boundary for MantiGO RPCs and role targets

**Checked:** 2026-12-04  
**Production project:** `MANTIQATIX FINAL` / `moyhiluyhjsujhwlyeuu`  
**Scope:** read-only catalog inspection; forward-only SQL source/test work. No Production mutation.

## Live finding

The 21 authenticated-executable MantiGO SECURITY DEFINER RPCs below had no explicit `is_anonymous` JWT guard. Their current caller binding uses `auth.uid()` and/or application-side ownership/role checks, but Supabase anonymous Auth users also assume the `authenticated` database role. This leaves ride creation, bid acceptance, cash-payment confirmation, captain application, trip/presence actions and MantiGO administrative/financial RPCs reachable by anonymous Auth identities if the surrounding object state permits it.

The 21 functions are:
- `accept_mantigo_bid_backend`
- `confirm_mantigo_cash_payment_backend`
- `create_mantigo_bid_backend`
- `create_mantigo_ride_backend`
- `create_mantigo_ride_backend_v2`
- `expire_stale_mantigo_rides_backend`
- `get_mantigo_admin_dashboard_backend`
- `get_mantigo_admin_financial_report_backend`
- `get_mantigo_captain_earnings_backend`
- `list_mantigo_captain_rides_backend`
- `list_mantigo_customer_rides_backend`
- `list_open_mantigo_rides_backend`
- `lock_mantigo_fare_backend`
- `mantigo_rate_ride`
- `match_mantigo_ride_backend`
- `review_mantigo_captain_application`
- `set_mantigo_financial_config_backend`
- `settle_mantigo_captain_backend`
- `submit_mantigo_captain_application`
- `update_mantigo_captain_presence_backend`
- `update_mantigo_trip_status_backend`

All 21 are owned by `postgres`, executable by `authenticated`, not executable by `anon`, and are expected to have RC934's `search_path=public, pg_temp` before RC935 runs.

Two additional target-identity gaps were found:
- `mnty_platform_admin_assign_custom_role` authenticated the platform-admin actor but did not explicitly reject an anonymous target user.
- `mnty_business_employee_upsert` already required an email-confirmed target, but its target lookup did not explicitly assert `auth.users.is_anonymous=false`.

## Forward-only correction in RC935

- Adds `public.mnty_require_confirmed_auth()`, SECURITY INVOKER with empty `search_path`, requiring non-null `auth.uid()` and an explicit `auth.jwt()->>'is_anonymous' = 'false'` claim. Missing claims fail closed.
- Calls the helper at the start of all 21 MantiGO SECURITY DEFINER RPCs.
- Preserves their original function bodies, changing only the guard insertion and preserving RC934's `public, pg_temp` search path. A validator reconstructs each original definition and checks its MD5 against the live Production `pg_get_functiondef` snapshot (23/23 functions).
- Rejects anonymous targets in `mnty_platform_admin_assign_custom_role`.
- Makes both `mnty_business_employee_upsert` target-user lookups require `is_anonymous=false` in addition to the existing confirmed-email requirement.
- Preserves all existing function ACLs; the new helper is executable by `authenticated` only, not `anon` or `service_role`.

## Tests and release gates

- PostgreSQL 17 fixture tests permanent-user success, anonymous Auth denial, null UID denial, missing-claim denial, and anonymous target-user denial.
- Static validator checks all 21 MantiGO function definitions contain the helper call, preserves RC934's search path, checks both role-target guards, and verifies original function-body MD5 parity.
- Full forward migration replay includes RC935 after RC934.
- RC935 is source/test only and is not applied to Production. It is included in the 94-version current release contract; Production currently has 2 exact required IDs and 92 missing exact IDs.

**Disposition:** RC935 closes a confirmed-Auth gap in the identified RPCs at source level, pending CI, complete migration-chain reconciliation, encrypted Production DB+Storage backup, tested restore/rollback, and explicit release approval.
