# P7 — Merchant & Super Admin Dashboard Readiness

**Audit date:** 2026-12-04  
**Target repository:** `MantiqatiX/Manty`  
**Branch:** `phase/p7-dashboard-readiness-20261204`  
**Baseline:** `main` at `4e9befeae315d751ea330d0f15a5ae66e9b72441`  
**Status:** `P7_SPECIFIED / IMPLEMENTATION_NOT_STARTED / RELEASE_BLOCKED`

## 1. Scope source and interpretation

This P7 scope is derived from the uploaded R7 `MASTER_TODO.md`, section **المرحلة 7: لوحات التحكم والإدارة والتشغيل**:

- **7.1 Merchant Dashboard:** business profile/branding, catalog, incoming orders, wallet, statistics and campaign tools.
- **7.2 Super Admin Dashboard:** businesses, five-tier verification, invoices, taxonomy, communications, advertisements, wallets and quality monitoring.
- **7.3 Observability:** operational load/latency monitoring, P95/P99 and connection-pool visibility.

The R7 archive is a historical UI/requirements reference only. Its Express + local JSON backend and migration bundle are not approved replacements for the current Supabase-authoritative application. No R7 backend, credentials, local database or migration is copied by this P7 work.

The independent `New-production-code` repository remains a reusable foundation, not an application integration source. P7 implementation belongs in this application repository and must use its existing Supabase contracts.

## 2. Current application evidence (main)

| Area | Verified source evidence | Current assessment |
|---|---|---|
| Merchant dashboard | `apps/catalog-frontend/src/components/merchant/MerchantDashboard.tsx` | Existing tabs: products, import, branding, profile, functional engine, QR and employees. Incoming orders, wallet and analytics are not exposed as tabs in this component. |
| Super Admin dashboard | `apps/catalog-frontend/src/components/admin/AdminDashboard.tsx` | Existing tabs: overview, billing, commissions, taxonomy, businesses, subscribers, directory listings, activity modules, settings and control center. |
| Admin control center | `apps/catalog-frontend/src/components/admin/SuperAdminControlCenter.tsx` | Existing roles, assignments, employees, management and audit surfaces. |
| Operational reporting | PR [#1246](https://github.com/MantiqatiX/Manty/pull/1246) | Draft P4 work adds aggregate operational reports, privacy-safe CSV export and control-center navigation. Its exact-head workflow runs were queued at this audit; do not count them as passed. |
| Dashboard telemetry | `AdminDashboard.tsx` | The inspected current-main file contains no P95/P99 or hyperscale telemetry tab. A real metrics data contract and source must be identified before implementation. |

No P7 branch or P7 pull request existed in this repository at the time of this audit.

## 3. P7 work packages

### P7.1 — Merchant operational dashboard

1. Add a scoped incoming-orders view only after the existing order read/update contracts are mapped and tested for the signed-in user, tenant, business and branch.
2. Add a read-only wallet/financial summary only through an authorized, ledger-derived backend read contract. Do not calculate balances from browser state or accept client-authored amounts.
3. Add business performance summaries using aggregate data with explicit time ranges and clear empty/error/loading states.
4. Expose campaign/marketing tools only where the existing server-side authorization and campaign contracts are verified. Keep publishing and spend actions disabled until separately approved and tested.
5. Preserve the current catalog, branding, import, QR and employee workflows.

### P7.2 — Super Admin operations dashboard

1. Preserve the existing business, subscriber, billing, taxonomy, directory, activity-module and control-center flows.
2. Reconcile and validate P4 operational reporting from PR #1246 before duplicating report cards or CSV export.
3. Ensure every privileged operation uses the registry-backed platform-admin path and server-side authorization; never infer platform authority from client role labels or local storage.
4. Keep aggregate exports free of account identifiers, contact details and audit payloads.
5. Keep settings/taxonomy writes fail-closed until an atomic settings-plus-audit backend contract is implemented and verified.

### P7.3 — Production observability

1. Replace any simulated dashboard metrics with measured, timestamped sources.
2. Define P95/P99 latency windows, sample counts, service health, database connection/pool indicators and error-rate semantics before displaying them.
3. Show data freshness and unavailable states; never render missing measurements as zero or green.
4. Keep operational telemetry read-only and redact tokens, personal data, SQL parameters and payment data.
5. Add alert thresholds only after ownership, delivery and incident-response evidence are defined.

## 3.1 Live backend contract recheck (read-only, 2026-12-04)

The Production project `MANTIQATIX FINAL` is `ACTIVE_HEALTHY`. The following checks were read-only; no row values, secrets or customer records were retrieved.

### Orders

- Production Edge Function `owner-orders` is ACTIVE v2 with `verify_jwt=true`.
- Its server-side path validates a confirmed Supabase user, checks the user's active membership, allowed role and ORDERS read permission, binds tenant/business/branch, validates that the business and branch are active, caps the requested page size at 100 and queries only the selected branch.
- The current `main` repository does **not** contain `supabase/functions/owner-orders/index.ts`; the deployed function is therefore not source-tracked at the expected path.
- The live response currently includes customer name, phone, delivery address and free-text notes in addition to order totals/items. Those fields are PII/contact data and must not be sent to a broad dashboard list without a separately reviewed purpose/permission and data-minimization contract.
- The `orders` table RLS policies include tenant-membership-based manager/staff/finance reads without an exact branch predicate. Do not query `orders` directly from the browser for the P7 merchant list. Use a reviewed server-side branch-scoped contract only.
- The current Merchant Dashboard does not invoke `owner-orders` and has no orders tab. `AuthSession.membershipBranchId` exists, but the dashboard has no verified branch-selection flow for business-wide memberships.

**P7.1 order-list gate:** `BLOCKED` until the deployed Edge source is tracked/reconciled, its PII projection is reviewed, and the UI can bind a verified branch scope. Do not enable a UI based only on the existence of the live function.

### Wallet and finance

- `wallet_accounts` and `wallet_transactions` have RLS-enabled finance-read policies, but those policies currently scope by tenant and finance-capable role, not by exact business/branch.
- `wallet_accounts` has no `branch_id` column; `wallet_transactions` has no direct `business_id` or `branch_id` column.
- The inspected `create_wallet_transaction_backend` RPC is not executable by `anon`, `authenticated` or `service_role`. This is a write boundary, not a usable read API.
- No verified business/branch-scoped wallet-summary read RPC or Edge Function was identified in the inspected production contracts.

**P7.1 wallet gate:** `BLOCKED`. Do not read wallet tables directly from the merchant browser or infer a business balance from tenant-wide rows. A ledger-derived, exact-scope read contract and negative isolation tests are required first. No wallet mutation is part of P7 dashboard work.

### Observability

- Production `health` Edge Function v5 is a monitor-token-protected, read-only health probe. It returns service/database status and a timestamp after one minimal database read.
- It does not provide latency histograms, sample windows, P95/P99, connection-pool metrics or business/branch operational analytics.
- The inspected current-main `AdminDashboard.tsx` has no P95/P99/hyperscale telemetry surface.

**P7.3 telemetry gate:** `BLOCKED` pending a real metrics source, measurement definitions, freshness metadata and alert/incident ownership. Do not display simulated values as production telemetry.

## 4. Security and data boundaries

- Supabase remains the authority for identity, membership, business/branch scope, data and RLS.
- No `localStorage` value, URL parameter or client-submitted role grants access.
- Merchant reads must bind the confirmed Auth user to an ACTIVE membership and exact tenant/business/branch scope.
- Platform-wide reads and writes must use the registry-backed platform-admin authorization path.
- Financial values must come from persisted ledger-derived backend results; no client-side balance mutation or money movement is part of P7.
- Do not change Production migrations, RLS, GRANT, Auth, Storage, Edge deployments, payments, wallets or settlement records as part of this readiness branch.
- Do not enable a UI action whose backend contract is absent, unverified or fail-open.

## 5. Dependencies and release gates

1. **P4 dashboard/report dependency:** PR #1246 is Draft. Its latest inspected head was `4896110dbe125f83d8603655ba33b67727c482a1`; the associated workflow runs were queued, not passed. It also records that a fresh Vercel Preview was blocked by the Hobby daily deployment API limit. Re-read exact-head CI and Preview evidence before integrating its work.
2. **P1 backend/security dependency:** PR #1245 is open and records a read-only Production audit with 328 migration-ledger rows through `20261203195847`, while the canonical source contract has 0/89 exact version-ID matches. This is a migration identity/reconciliation gap, not proof that all physical effects are absent. Do not replay or apply migrations based on that count.
3. **Production recovery dependency:** encrypted DB and Storage export, Vault recovery, independent PostgreSQL 17 restore/rollback and measured RPO/RTO remain separate release requirements.
4. **Behavioral proof:** require exact-head CI, scoped authorization tests, negative tenant/branch isolation tests, browser E2E, mobile layout, accessibility and performance checks for each P7 surface.
5. **Live release:** this branch does not authorize Production deployment or data/permission changes.

## 6. Acceptance criteria

P7 can be marked complete only when all relevant items have executable evidence:

- Merchant dashboard loads only the current member's permitted business/branch data.
- Cross-tenant, wrong-business, wrong-branch, inactive-membership and anonymous-session attempts are denied.
- Orders and wallet summaries are backed by verified server contracts; no client-authored financial state exists.
- Super Admin functions require registry-backed platform authority and are audited.
- Operational reports are aggregate-only and CSV output is spreadsheet-safe and contains no prohibited PII.
- Telemetry uses real measured sources, includes freshness/sample metadata and never substitutes synthetic values.
- Desktop and mobile browser E2E, keyboard/accessibility checks, TypeScript, build and exact-head CI pass.
- No P7 task is labelled VERIFIED solely because its UI or static contract exists.

## 7. First implementation sequence

1. Finish P4 reporting reconciliation and verify its latest exact-head CI/Preview evidence.
2. Map existing order, ledger/wallet, campaign and telemetry backend contracts without changing Production.
3. Implement the first P7 increment as read-only, scoped merchant order and operational summaries.
4. Add the wallet summary only after ledger-derived read authorization and data-shape tests pass.
5. Complete Super Admin integration and real telemetry with dedicated browser and negative authorization tests.

**Current decision:** `P7_ENTRY=OPEN_FOR_SOURCE_IMPLEMENTATION`; `P7_PRODUCTION_RELEASE=BLOCKED`. This document establishes scope and gates only. It does not claim any P7 feature is implemented or verified.
