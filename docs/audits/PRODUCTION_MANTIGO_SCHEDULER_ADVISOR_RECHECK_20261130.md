# Production MantiGO scheduler and Supabase Advisor recheck — 2026-11-30

**Read-back time:** 2026-11-30 06:38 EET (04:38 UTC for Advisor snapshot)  
**Project:** `MANTIQATIX FINAL` / `moyhiluyhjsujhwlyeuu`  
**Project health:** `ACTIVE_HEALTHY`  
**Database:** PostgreSQL `17.6.1.155`  
**Method:** read-only project metadata, migration inventory, extension inventory, cron metadata, aggregate row counts, routine definition/ACL inspection, table-column metadata, and Supabase Advisors. No row-level MantiGO or customer data was selected.

## 1. Scheduler availability and current jobs

- `pg_cron` is installed at `1.6.4`.
- `pg_net` is installed at `0.20.4`.
- `cron.job` contains exactly one active job: `mnty-cleanup-unused-catalog-media`, schedule `17 * * * *`, database `postgres`, role `postgres`.
- There is no MantiGO stale-ride expiration job.
- This supersedes the earlier 2026-11-28 issue #92 note that `pg_cron` was not installed. The extension is now present; that does not authorize or prove a MantiGO scheduler exists.

The cron read excluded the `command` column; no job SQL or credential-bearing payload was retrieved.

## 2. Stale-ride aggregate and live authorization boundary

An aggregate-only query over `public.mantigo_rides` returned:

| Count | Result |
|---|---:|
| `OPEN` / `OPEN_FOR_BIDS` older than 30 minutes | 2 |
| `OPEN` / `OPEN_FOR_BIDS` older than 24 hours | 2 |

No ride IDs, customer IDs, contact data, routes, prices, or individual timestamps were selected.

The live function `public.expire_stale_mantigo_rides_backend(uuid,integer)` currently has:

| Property | Live Production result |
|---|---|
| Security mode | `SECURITY DEFINER` |
| Function search path | `public` |
| `anon EXECUTE` | false |
| `authenticated EXECUTE` | true |
| `service_role EXECUTE` | false |
| Actor binding | supplied actor UUID must equal `auth.uid()` |
| Authorization | broad ACTIVE tenant-role list: ADMIN, SUPER_ADMIN, OWNER, BUSINESS_OWNER, MANAGER, OPERATIONS, OPERATIONS_MANAGER |
| Mutation scope | scans and expires stale OPEN / OPEN_FOR_BIDS rides globally |

This is a live platform-wide authorization mismatch: the actor is human-bound, but the accepted roles are not platform-registry scoped. No function invocation was made.

## 3. Existing source repair and migration state

The repository already contains the reviewed forward-only source chain; do not create duplicate migration IDs:

1. RC464 — `20261113214500_rc464_platform_admin_live_registry_hardening.sql`
2. RC469 — `20261117010000_rc469_shared_platform_admin_caller_search_path.sql`
3. RC471 — `20261117190000_rc471_mantigo_platform_admin_forward_hardening.sql`
4. RC484 — `20261119040000_rc484_registry_backed_is_platform_admin.sql`
5. RC485 — `20261120200000_rc485_catalog_rpc_registry_root.sql`

The live migration ledger still contains 315 rows through `20261128075604`. A direct exact-version check in this re-read returned **not recorded** for each of RC464, RC469, RC471, RC484 and RC485. The source migrations and their isolated tests are not Production deployment evidence.

The relevant source-level tests/validators already exist, including:
- `scripts/validate-r7-platform-admin-migration.mjs`
- `scripts/validate-mantigo-platform-admin-scope.mjs`
- `supabase/tests/rc449_mantigo_platform_admin_integration.sql`
- `.github/workflows/mantigo-platform-admin-scope.yml`

Do not apply only RC471. The predecessor/helper dependencies and the full chronological release contract must be applied together after the current 315-row checkpoint, semantic version/alias reconciliation, and verified backup/restore.

## 4. Why a scheduler is still blocked

The current `public.audit_logs` schema requires `actor_user_id UUID NOT NULL`. Its inspected columns do not provide an explicit `actor_type` or `system_actor_id` marker. The notifications table also requires a non-null `user_id`.

The existing expiration function records each expiration under the supplied human actor. Do not fabricate a human UUID, reuse an ordinary tenant member, or silently attribute automated activity to the platform owner.

Before scheduling:
1. Release the registry-backed manual authorization chain in the full migration bundle.
2. Design and approve a distinct system-actor identity and audit representation (including rotation, revocation, actor scope, and notification ownership semantics).
3. Add a dedicated least-privilege server-side entrypoint and prove idempotency, concurrent execution safety, and audit completeness in isolated PostgreSQL 17.
4. Only then schedule via the already-installed `pg_cron` + `pg_net` infrastructure or an approved GitHub Actions runner. Keep any bearer secret in Supabase Vault; never place a service-role key in browser code or public source.
5. Add failure retries, alerts, observable backlog metrics, and an operator runbook before enabling the job.

Supabase's current scheduling guide explicitly recommends `pg_cron` with `pg_net` and storing the Edge invocation credential in Vault: [Scheduling Edge Functions](https://supabase.com/docs/guides/functions/schedule-functions), [Supabase Vault](https://supabase.com/docs/guides/database/vault). Supabase also documents using the cron scheduling functions rather than direct writes to `cron.job`: [pg_cron documentation](https://supabase.com/docs/guides/database/extensions/pgcron).

## 5. Fresh Advisor snapshot

Observed at 2026-11-30 04:38 UTC:

| Advisor | Findings | Interpretation |
|---|---:|---|
| Authenticated-executable SECURITY DEFINER | 65 | Requires per-function caller/body/scope/ACL review; not 65 proven exploits |
| Anon-executable SECURITY DEFINER | 1 | `get_mnty_targeted_advertisements(...)`; existing narrow public ad-read contract requires deliberate review |
| Anonymous-sign-in policy notices | 92 | Advisor notices about `authenticated` policies under anonymous sign-in configuration; not proof of 92 leaks |
| RLS enabled, no explicit policy | 10 | INFO; deny-by-default must be preserved unless a table's access contract is deliberately approved |
| Leaked-password protection disabled | 1 | Auth hardening remains an owner/configuration dependency |
| Auth RLS initplan | 375 | Performance triage |
| Unindexed foreign keys | 132 | Performance triage |
| Unused indexes | 65 | Do not drop based on Advisor notice alone |
| Multiple permissive policies | 28 | Review policy composition before consolidation |
| Health Advisor | 0 | No health lint entries in this snapshot |

No Advisor fix, Auth setting, SQL, function, grant, policy, index, extension, cron job, ride, notification, payment, wallet, settlement, or customer/business record was modified.

## 6. Updated disposition

- Public catalog Pages deployment and its browser route checks remain verified by main run [46350564493](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46350564493).
- Full platform remains **BLOCKED / NOT CERTIFIED**.
- MantiGO stale-ride automation remains **NOT AUTHORIZED / NOT DEPLOYED**.
- The next safe step is the coordinated, backed-up registry/migration release; system actor and scheduler design follows it.
- Health monitor parity remains separate: deployed `health` is ACTIVE v3 runtime-only; current source is token-protected and DB-aware. The shared `HEALTH_MONITOR_TOKEN` must be configured before deploying that source and verifying the service-role probe.

### Tracking

- [Issue #92 — MantiGO stale-ride scheduler and finance readiness](https://github.com/islamnagy2022-eng/MantiqatiX/issues/92)
- [Issue #98 — SECURITY DEFINER grants and search_path](https://github.com/islamnagy2022-eng/MantiqatiX/issues/98)
- [Master TODO #599](https://github.com/islamnagy2022-eng/MantiqatiX/issues/599)
