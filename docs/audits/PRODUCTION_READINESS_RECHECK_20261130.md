# Production readiness recheck — 2026-11-30

**Disposition:** READ-ONLY / BLOCKED / NOT CERTIFIED  
**Repository:** islamnagy2022-eng/MantiqatiX  
**Source main at post-merge verification:** 050624992b5b2fbf38609ccb88d2ecda3289e918  
**Production Supabase:** moyhiluyhjsujhwlyeuu (MANTIQATIX FINAL)  
**Method:** read-only PostgreSQL catalogs, migration ledger, Edge Function source read-back, Supabase Advisors, GitHub Actions and deployment metadata. No customer, business, order, payment, or journal line-item data was read.

## Production ledger

| Check | Result |
|---|---:|
| Live migration rows | 315 |
| Latest live version | 20261128075604 |
| Canonical source release versions | 89 |
| Exact source version IDs in live ledger | 0 / 89 |
| Database major | PostgreSQL 17 |

The 0/89 result is an exact ID intersection, not proof that all migration effects are absent. Physical objects and documented source-to-ledger aliases must be reconciled before any replay. Never fabricate migration ledger records, rename applied IDs, or blindly replay historical migration files.

## Financial journal

Production has journal_entries, journal_entry_lines, and general_ledger. RLS and FORCE RLS are enabled on all three. The aggregate row count for each was zero at the time of inspection; no financial records were inserted.

journal_entries is missing entry_number, total_debit, total_credit, posted_at, updated_at and reversed_by_entry_id. journal_entry_lines is missing line_number. RC449A (20261010175000) and RC450 (20261010180000) are absent from the live migration ledger.

Deployed financial-journal is ACTIVE v3 and calls legacy post_financial_journal. Current main source calls post_financial_journal_backend and passes the verified actor. Production currently denies service_role EXECUTE on that backend function. The deployed Edge function is not equivalent to source and must not be replaced until RC449A/RC450 schema, grants, behavioral tests and a coordinated rollout are ready.

## Paymob and MantiGO payment dependencies

Production has payment_provider_events but does not have mantigo_payment_provider_events or the exact process_verified_mantigo_payment_backend(text,text,text,boolean,numeric,text,text,jsonb) processor.

Deployed paymob-webhook is ACTIVE v10, last updated 2026-10-08. The inspected deployed entrypoint is 11,538 characters; current main source is 12,400 characters. The deployed version lacks the atomic MantiGO processor and provider-order mismatch guard and still updates the MantiGO financial ledger directly.

subscription_payment_intents is missing provider_creation_state, provider_creation_claimed_at, client_secret_ciphertext, client_secret_iv and client_secret_key_version. Other exact payment RPCs, idempotency indexes and encrypted checkout columns from the 2026-11-29 dependency audit remain release prerequisites.

Do not deploy paymob-webhook, financial-journal, or another payment Edge Function individually while the matching database contracts are absent.

## CI and deployment evidence

### Forward migration replay

GitHub Actions run 46324192958 completed successfully on a disposable PostgreSQL 17/Supabase stack. It replayed the candidate chain chronologically and included RC449A/RC450.

Limitation: its static checkpoint log reported LEDGER_COUNT=283; live Production now has 315 rows. It proves candidate-chain behavior on the older isolated fixture, not replay from current Production, not a Production backup, and not an independent restore rehearsal.

### Production Health Monitor

Run 46338078887 completed with success. Pages root, legacy catalog and static assets were reachable; the anonymous legacy REST probe returned HTTP 200. However, HEALTH_MONITOR_TOKEN was missing from GitHub Actions, so protected Supabase /health was NOT CHECKED. The green run did not establish authenticated Edge health or service-role database health.

PR #1230 was merged to `main` as `050624992b5b2fbf38609ccb88d2ecda3289e918`. Its exact PR head completed 40 successful checks, two expected skips (deployment-only / public-only conditional lanes), and zero failures. The post-merge dashboard browser E2E and deployed Pages route verification are now complete; see the post-merge evidence below.

## Security and performance Advisor

- Leaked-password protection is disabled for Auth.
- One SECURITY DEFINER function has anon EXECUTE and 65 have authenticated EXECUTE. Review function-by-function against intentional contracts; do not blanket revoke.
- Ten RLS-enabled tables have no explicit policies. This is deny-by-default, not automatically an exposure; verify intended access per table before changing policies.
- Performance notices: 375 auth_rls_initplan, 132 unindexed foreign keys, 65 unused indexes and 28 multiple-permissive-policy warnings. These are triage counts, not permission to change all indexes or policies in bulk.

No Advisor findings were modified during this inspection.

## Vercel and canonical site

The canonical public catalog is GitHub Pages. A GitHub Vercel status for current main reported a build-rate-limit failure. The connected Vercel project mnti-demo and its READY deployment are not treated as proof of the production Pages release.

## Required next order

1. Set the same high-entropy `HEALTH_MONITOR_TOKEN` in GitHub Actions and Production Supabase Edge Function Secrets. Then deploy the reviewed DB-aware `health` source from `main`, verify authenticated `/health` returns the service-role read-only result, and rerun the monitor. The latest deployed `health` v3 is still the older unauthenticated runtime-only handler, so setting only the GitHub secret is insufficient.
2. Capture a current Production schema/ledger checkpoint representing all 315 live rows and reconcile the 89 source IDs, aliases and physical effects.
3. Complete encrypted database and Storage backup, Auth/Vault recovery, offsite retrieval, isolated restore, rollback rehearsal, and measured RPO/RTO.
4. Validate the full chronological migration chain against that current checkpoint in disposable PostgreSQL 17, including RC425–RC450 and later forward repairs.
5. Run the full checkout, payment, webhook, subscription and financial-journal sandbox end-to-end, including idempotency, reconciliation and reversals.
6. Approve one coordinated migration and Edge release bundle, including RC449A/RC450 and payment dependencies. Verify deployed versions and privileges afterward.
7. Triage Advisor findings individually, then rerun security, performance, tenant-isolation, browser E2E, monitoring, backup/restore and release gates.

## Change boundary

All Production database and Edge inspections were read-only. No Production migration, SQL write, Auth setting, RLS/GRANT change, Storage change, Edge deployment, financial posting, payment, wallet, settlement, or customer/business record was modified.


## Post-merge verification update — 2026-11-30

**Current main:** `050624992b5b2fbf38609ccb88d2ecda3289e918` (PR #1230 merged).

### Main-branch workflow results

- GitHub Pages run [46350564493](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46350564493) completed SUCCESS. The catalog is deployed at the canonical Pages root; V6 Preview, retained `/legacy/` rollback, mixed-case catalog URLs, and deployed legacy/dashboard/mobile/QR routes all passed. All deploy-job steps completed successfully.
- Primary catalog validation run [46350564445](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46350564445) completed its build, professional-dashboard browser E2E, and employee RBAC PostgreSQL jobs successfully.
- Forward migration replay run [46350564541](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46350564541) completed SUCCESS on a disposable PostgreSQL 17/Supabase fixture. It still uses a 283-row checkpoint, not the current 315-row Production ledger; it is candidate-chain test evidence only, not current-Production replay or backup/restore proof.
- Production Health Monitor run [46350564598](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46350564598) failed closed as designed. GitHub Pages and static assets passed, and the legacy anon read-only probe returned HTTP 200. Because the GitHub secret was absent, the workflow did not call Supabase `/health`; its service-role database probe remains NOT CHECKED.

### Deployed health-function parity finding

A read-only Supabase Edge inventory and deployed-source read-back found `health` ACTIVE v3. Its deployed entrypoint only returns `status`, `service`, and `timestamp`; it does not validate a bearer token or perform a database read. Current `main` source at `supabase/functions/health/index.ts` is DB-aware: it verifies `HEALTH_MONITOR_TOKEN` before creating a service-role client, then performs a one-row `businesses.id` read and returns only fixed status metadata. The deployed function is therefore behind source. Do not treat the latest monitor run as authenticated health evidence. The safe completion sequence is: set the same secret in GitHub Actions and Supabase Edge Function Secrets, deploy the reviewed `health` source, confirm the authenticated endpoint reports `service_role_read_only`, then rerun the monitor.

### Release boundary

No Production database/migration, Auth/RLS/GRANT, Storage, Edge deployment, payment, wallet, settlement, or customer/business-data mutation was performed. Full platform remains **BLOCKED / NOT CERTIFIED** until the 315-row live checkpoint and 89-version source/ledger/physical-effect reconciliation, encrypted backup and independent restore/rollback, and coordinated payment/finance release prerequisites are complete.


---

## Post-audit addendum — 2026-11-30: authenticated health monitor verified

This addendum supersedes the earlier health-function drift / monitor-not-checked statements above. The original readiness findings for migrations, physical schema, payment/journal, security review, backup/restore and RPO/RTO remain unchanged.

- Production Edge Function `health` was deployed from reviewed `main` source as **ACTIVE v5**. A subsequent read-back returned the deployed `index.ts`, which matches the current repository source. `verify_jwt=false` is intentional: the handler validates the dedicated `HEALTH_MONITOR_TOKEN` bearer itself before database access.
- GitHub Actions Production Health Monitor run [#1895 / 46354801312](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46354801312) on `fc298ea2c0c569b99e3d0289b3946a7297f513b8` completed SUCCESS.
- The job log confirms `health_function_mode=checked`, `database_probe_mode=service_role`, `Edge Function /health: PASS`, and `Database read probe: PASS (service_role, read-only)`. GitHub Pages and production root/legacy asset checks also passed.
- The `health` handler reads only one `businesses.id` and returns fixed status metadata; it does not return business/customer data.
- This is a narrow monitoring recovery, not a production release certification. The 315-row live migration ledger / 89-source identity and physical-effect reconciliation, 37/79 object read-back, payment/journal dependencies, encrypted database and separate Storage exports, Auth/Vault recovery, isolated PostgreSQL 17 restore/rollback, and measured RPO/RTO remain independent blockers.
- The earlier statement that no Edge deployment had occurred applies to the initial audit snapshot only. The only subsequent Production Edge change in this addendum is the reviewed `health` v5 deployment; no database/schema, Auth/RLS/GRANT, Storage, payment, wallet, settlement or customer/business-data mutation occurred.
- **Current decision remains:** `FULL_PLATFORM_GATE=BLOCKED / NOT CERTIFIED`.

