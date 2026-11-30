# Production readiness recheck — 2026-11-30

**Disposition:** READ-ONLY / BLOCKED / NOT CERTIFIED  
**Repository:** islamnagy2022-eng/MantiqatiX  
**Source main:** 0abbc90f282b86aafed504c9b9f4a116355ef135  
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

PR #1230 changes the monitor to fail closed when protected /health or the service-role read-only DB probe is incomplete, extends the validator, and wires it into Pages PR validation. Pages validation, module boundaries, privacy, Paymob atomicity and other core checks passed on the PR head; the professional dashboard browser E2E was still running at the checkpoint. PR remains open and unmerged.

## Security and performance Advisor

- Leaked-password protection is disabled for Auth.
- One SECURITY DEFINER function has anon EXECUTE and 65 have authenticated EXECUTE. Review function-by-function against intentional contracts; do not blanket revoke.
- Ten RLS-enabled tables have no explicit policies. This is deny-by-default, not automatically an exposure; verify intended access per table before changing policies.
- Performance notices: 375 auth_rls_initplan, 132 unindexed foreign keys, 65 unused indexes and 28 multiple-permissive-policy warnings. These are triage counts, not permission to change all indexes or policies in bulk.

No Advisor findings were modified during this inspection.

## Vercel and canonical site

The canonical public catalog is GitHub Pages. A GitHub Vercel status for current main reported a build-rate-limit failure. The connected Vercel project mnti-demo and its READY deployment are not treated as proof of the production Pages release.

## Required next order

1. Set the same strong HEALTH_MONITOR_TOKEN in GitHub Actions and the Production Supabase health Edge Function; complete PR #1230 exact-head checks, then rerun and require authenticated /health plus the service-role read-only database result.
2. Capture a current Production schema/ledger checkpoint representing all 315 live rows and reconcile the 89 source IDs, aliases and physical effects.
3. Complete encrypted database and Storage backup, Auth/Vault recovery, offsite retrieval, isolated restore, rollback rehearsal, and measured RPO/RTO.
4. Validate the full chronological migration chain against that current checkpoint in disposable PostgreSQL 17, including RC425–RC450 and later forward repairs.
5. Run the full checkout, payment, webhook, subscription and financial-journal sandbox end-to-end, including idempotency, reconciliation and reversals.
6. Approve one coordinated migration and Edge release bundle, including RC449A/RC450 and payment dependencies. Verify deployed versions and privileges afterward.
7. Triage Advisor findings individually, then rerun security, performance, tenant-isolation, browser E2E, monitoring, backup/restore and release gates.

## Change boundary

All Production database and Edge inspections were read-only. No Production migration, SQL write, Auth setting, RLS/GRANT change, Storage change, Edge deployment, financial posting, payment, wallet, settlement, or customer/business record was modified.
