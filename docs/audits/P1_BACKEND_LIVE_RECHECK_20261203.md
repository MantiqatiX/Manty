# P1 Backend Live Recheck — 2026-12-03

## Scope and safety

Read-only inspection of the two active Supabase projects connected to MantiqatiX. No SQL writes, migrations, grants, RLS changes, Auth-setting changes, Edge deployments, payment actions, or application-data mutations were performed.

- Production: `MANTIQATIX FINAL`, project ref `moyhiluyhjsujhwlyeuu`, PostgreSQL 17.6.1.155, ACTIVE_HEALTHY.
- Isolated test environment: `MantiqatiX-DEMO`, project ref `lkijdgqanbqjudiducjt`, PostgreSQL 17.11.0.003, ACTIVE_HEALTHY.

## 1. Migration ledger — current live counts

| Environment | Live migration rows | Latest version | Latest name |
|---|---:|---|---|
| Production | 328 | `20261203195847` | `platform_admin_helper_registry_only` |
| DEMO | 17 | `20261203193922` | `platform_admin_helper_registry_only` |

The canonical production reconciliation record last captured 315 Production rows through `20261128075604` and an 89-version release contract. The live Production ledger has since advanced to 328 rows. A fresh exact-ID intersection confirms **0/89 required source version IDs are present** in the 328-row ledger. This remains an identity mismatch only: it does not prove that every physical effect is absent. The source/alias/effect crosswalk must be refreshed before any release decision.

The DEMO ledger is intentionally separate and is not a chronological copy of Production. Its 17 versions are DEMO-specific and must not be replayed into Production.

### Recent Production ledger additions visible in the live read

- `20261130214332` — `rc928_catalog_profile_promotional_gallery_atomic_write`
- `20261130214439` — `rc929_orders_confirmed_auth_claim_guard`
- `20261202232634` — `catalog_price_scope_version_lock`
- `20261203032811` — `grant_authenticated_order_backend_rpcs`
- `20261203033659` — `enforce_branch_scope_on_order_status_updates`
- `20261203033921` — `honor_order_update_membership_permissions`
- `20261203034849` — `honor_read_only_order_membership_permissions`
- `20261203034936` — `enforce_array_order_module_write_permissions`
- `20261203035112` — `require_explicit_order_module_write_permission`
- `20261203035132` — `restrict_customer_order_cancellation_to_pending`
- `20261203040253` — `harden_authenticated_order_rpc_public_catalog_guards`
- `20261203195838` — `platform_admin_registry_boolean_guard`
- `20261203195847` — `platform_admin_helper_registry_only`

These ledger rows prove that versions are recorded as applied; they do not by themselves prove source-file parity, all physical effects, or successful restore/replay.

## 2. Platform-admin RPC readback

Both live environments currently define:

- `public.mnty_can_platform_admin()` as SECURITY DEFINER with an empty search_path, delegating to `public.mnty_is_registered_platform_admin()`.
- `public.mnty_is_registered_platform_admin()` as SECURITY DEFINER with an empty search_path, requiring a non-null `auth.uid()`, an explicit non-anonymous JWT claim, and a matching row in `private.platform_admins`.

The helper definitions read back consistently in Production and DEMO. This verifies the current helper definitions only; it is not a complete review of every privileged RPC, RLS consumer, grant, or caller.

## 3. Order RPC contract drift between Production and DEMO

The live `public.create_order_backend` definitions are not identical.

- Production requires `auth.uid() = p_customer_id`, requires an active branch, requires the catalog to be published and operational, checks provider availability, validates customer details and item bounds, and calculates a server-authoritative pricing snapshot.
- DEMO permits a service-role invocation path while binding ordinary authenticated calls to `auth.uid()`; its branch and customer-detail checks are not identical to Production.

This difference may be intentional for isolated test execution, but it must be documented and covered by environment-specific tests. Do not copy the DEMO RPC body into Production or weaken the Production contract.

## 4. Edge Function source/deployment parity

The current main-branch entrypoint files and deployed entrypoints were compared for four catalog functions. None of the four deployed entrypoints is byte-identical to current main.

| Function | Main source bytes | DEMO version / bytes | Production version / bytes |
|---|---:|---:|---:|
| `catalog-admin` | 43,633 | v3 / 50,610 | v34 / 50,406 |
| `catalog-platform-admin` | 68,051 | v3 / 67,302 | v25 / 63,471 |
| `public-catalog` | 14,267 | v3 / 14,521 | v14 / 14,312 |
| `public-catalog-directory` | 25,794 | v3 / 26,053 | v25 / 20,641 |

The deployed DEMO `catalog-admin` contains an `ITEM_DETAILS_UPDATE` action that is not present in current main. Other extracted action-name sets matched for the compared catalog functions, but byte-level mismatch requires a semantic diff before any deployment or parity claim.

### Additional Production Edge entrypoints checked

| Function | Main source bytes | Production version / bytes | Byte-identical |
|---|---:|---:|---|
| `order-create` | 13,981 | v12 / 12,800 | No |
| `order-status-update` | 3,190 (updated in branch) | v7 / 3,190 | Yes (source aligned in this PR; not deployed) |
| `financial-journal` | 3,380 | v4 / 1,591 | No |
| `paymob-webhook` | 12,400 | v11 / 11,538 | No |

`order-create`, `financial-journal` and `paymob-webhook` remain source/deployment mismatches requiring semantic review. `order-status-update` was subsequently aligned in this PR with deployed Production v7, including the caller-JWT path; it has not been deployed. `financial-journal` and `paymob-webhook` remain part of the coordinated payment/finance release boundary. Do not deploy any remaining mismatched functions individually without their exact migration, RPC, ACL, backup/restore and sandbox-test prerequisites.

The main frontend's `apps/catalog-frontend/src/lib/production.ts` invokes Supabase functions directly (including `catalog-admin`, `catalog-platform-admin`, `public-catalog-directory`, and `public-catalog`). The separate DEMO `api-candidate` function is active at v1 but is not the current frontend's canonical invocation path; do not treat it as a replacement API without an explicit contract migration.

## 5. Realtime and offline synchronization

Both Production and DEMO currently publish the same five tables to `supabase_realtime`:

- `approval_requests`
- `mantigo_bids`
- `mantigo_rides`
- `notifications`
- `order_status_history`

Both environments have a `public.sync_logs` table with tenant, business, user, entity, operation, sync status, conflict-resolution and timestamps. The inspected public schema contains no dedicated outbox/offline queue table, and the function inventory contains no RPC named for sync, offline, outbox, or replay. Therefore a durable offline mutation queue and conflict-replay contract are not yet verified; `sync_logs` alone is not proof of a complete offline engine.

## 6. Security Advisor snapshot and review boundaries

Latest available Security Advisor snapshots on 2026-12-03:

| Finding | Production | DEMO |
|---|---:|---:|
| RLS-enabled tables with no policies (INFO) | 10 | 6 |
| SECURITY DEFINER functions executable by anon (WARN) | 1 | 1 |
| SECURITY DEFINER functions executable by authenticated (WARN) | 69 | 39 |
| Leaked-password protection disabled (WARN) | 1 | 1 |

These are review findings, not proof that every flagged function is exploitable. Review each function body, ACL, JWT assumptions, tenant/business/branch checks, and intended public contract before changing grants or policies. Do not mass-revoke EXECUTE or add blanket policies.

DEMO also has `private.mantiqatix_demo_bootstrap_ledger` with RLS disabled, flagged by the table inventory. A separate privilege read found no anon USAGE on `private`, no anon/authenticated SELECT or INSERT on this table, and no service_role SELECT or INSERT. This narrows the observed direct Data API exposure but does not remove the need to review the table's intended access and RLS posture. No remediation was applied.

## 7. P1 disposition

- Migration reconciliation: **IN PROGRESS / BLOCKING RELEASE** — 0/89 exact required IDs are recorded in 328 live rows; refresh the identity/alias/effect crosswalk and verify physical effects against current source.
- RPC/API contract parity: **IN PROGRESS** — document Production-vs-DEMO order contract differences and semantically diff the four catalog Edge bundles.
- Edge Function parity: **IN PROGRESS** — four critical catalog entrypoints and four additional Production order/payment/finance entrypoints differ from current main; do not deploy isolated functions.
- Realtime: **PARTIAL** — five tables are published; validate the required event coverage and tenant-safe subscription behavior.
- Offline synchronization: **NOT VERIFIED** — only sync_logs was found; design/test an idempotent outbox and conflict-resolution contract before calling this complete.

## Next safe work

1. Refresh the exact 89-version release manifest and alias/effect crosswalk against the 328-row live Production ledger, without replaying or applying anything.
2. Produce semantic diffs for the four catalog Edge entrypoints and the four additional Production order/payment/finance entrypoints; trace every current frontend call to its deployed function and RPC signature.
3. Add isolated PostgreSQL 17 contract tests for Production and DEMO order behavior, including tenant, business, branch, membership, idempotency and anonymous-session denials.
4. Review the 70 Production / 40 DEMO SECURITY DEFINER Advisor warnings by function and effective ACL; retain only intentionally callable APIs with explicit authorization evidence.
5. Define the outbox, idempotency, cursor, retry and conflict-resolution contracts for offline sync; do not add Realtime tables merely to mask missing synchronization logic.
6. Keep Production unchanged until encrypted backup, isolated restore/rollback, exact chronological replay, full adversarial tests, and coordinated release approval are complete.

**Overall:** P1 backend work remains incomplete. Production remains **BLOCKED / NOT CERTIFIED**. This audit performed read-only verification only.

## Addendum — catalog item/price write-path contract

A targeted call-site-to-Edge/RPC trace found a concrete mismatch affecting priced catalog item writes:

- Current main `apps/catalog-frontend/src/context/AppContext.tsx` calls `ITEM_PRICE_UPSERT` for non-quote item creation and updates. It does not call `ITEM_DETAILS_UPDATE` or `PRICE_UPSERT`.
- Deployed Production `catalog-admin` v34 and DEMO `catalog-admin` v3 return HTTP 503 for `ITEM_PRICE_UPSERT` (`CATALOG_ITEM_AND_PRICE_UPSERT_DISABLED`, reason `ITEM_METADATA_PRESERVATION_REQUIRED`).
- Current main `catalog-admin/index.ts` also fails closed for both `ITEM_PRICE_UPSERT` and `PRICE_UPSERT` (`CATALOG_PRICE_WRITES_TEMPORARILY_DISABLED`, reason `RC486_PRODUCTION_VERIFICATION_REQUIRED`). The live bundle instead has a separate `ITEM_DETAILS_UPDATE` action and permits `PRICE_UPSERT`; neither is called by the current frontend.
- Production contains `upsert_catalog_item_and_price_backend` (SECURITY DEFINER, `search_path=public`, EXECUTE for authenticated and not anon). DEMO does not contain this combined RPC. The existing combined Production RPC delegates to item and price RPCs; its metadata merge behavior must be reviewed before re-enabling the route.
- The deployed `ITEM_DETAILS_UPDATE` path merges owner-editable metadata while preserving server-managed flags and uses an `updated_at` compare-and-set. It is not a replacement for an atomic item+price transaction.

**Disposition:** priced product/service creation and update are currently fail-closed at the Edge boundary. This is not a reason to bypass the guard or split the operation into two uncoordinated writes. The correct repair is a reviewed atomic item+price RPC that preserves server-managed metadata, with matching Edge action, frontend contract, DEMO migration parity and PostgreSQL 17 tests. Keep price writes disabled until RC486's required verification and the full migration/source crosswalk are complete. Quote-only `ITEM_UPSERT` remains a separate path and was not runtime-tested in this audit.

## 8. Corrected RC486 live Production physical-effect check

A separate read-only check of `public.catalog_item_prices` and `public.upsert_catalog_price_backend` refines the earlier source-parity finding:

- Zero NULL price versions and zero duplicate `(catalog_item_id, COALESCE(branch_id,''), version)` groups were observed at the time of inspection.
- A unique expression index exists as `catalog_item_prices_scope_version_uidx` over `(catalog_item_id, COALESCE(branch_id,''), version)`. Its key is structurally equivalent to the RC486 source index, but its name differs.
- Live ledger version `20261202232634` (`catalog_price_scope_version_lock`) contains one statement creating that index and replacing the price RPC. The RPC takes `pg_advisory_xact_lock` before reading `MAX(version)`; it uses a `hashtextextended` lock key.

Therefore the concurrency and uniqueness effects are present through a later forward-repair/alias record. This is not an exact match to the RC486 source migration: the live function still has `search_path=public`, no direct anonymous-session JWT guard, and legacy `SUPER_ADMIN` membership/permissions checks. The related `public.is_platform_admin()` remains membership-derived rather than registry-backed. RC923/RC925 source preconditions are therefore not satisfied by this live body. Keep priced writes fail-closed.

## 9. Uploaded AI Studio R7 source reconciliation

The supplied ZIP was integrity-checked (233 files, 37 directory entries; SHA-256 `210da1638eb9b1f02c9db9d27ff5ef14d22bd497fec8b2fc8d9ada0f98df2d8b`). Its R7 manifest timestamp is `2026-11-10T19:20:00Z`. It is a separate Express + local JSON backend snapshot, not the current deployed Supabase Edge architecture.

The upload has a Supabase project-reference typo (`moyhiluyhjsujhwlyweuu`) compared with live Production (`moyhiluyhjsujhwlyeuu`); documents local `.data/production-live-db.json` as authoritative; exposes `/api/supabase/sync` and `/api/supabase/pull` handlers without a caller identity check while using the service-role key when configured; and falls back to fixed literal HMAC/JWT/backup secrets if environment values are missing. Its schema SQL declares 7 tables, 7 RLS-enabled tables and 7 policies, while attached R7 documentation claims 11 or 24 tables. The R7 test report's 99/99 claim is dated 2026-11-10 and is not reproducible from this ZIP (no test script or node_modules included).

**Disposition:** do not merge or deploy the R7 backend, migration or local JSON authority. UI/components/assets may be compared selectively after a component-level diff and regression testing. Full evidence is in `docs/audits/P1_R7_SOURCE_AND_RC486_RECONCILIATION_20261203.md`.

## 10. Live migration source recovery and order-status permission repair

The 13 Production ledger rows newer than the latest `main` migration file were reconciled further. Two rows are byte-identical aliases of existing main sources (RC928 and RC929). The other 11 SQL statements were restored into versioned migration source paths on the candidate branch and each was re-fetched and verified exact character-for-character against the live stored statement (11/11). These later source files do not change the 0/89 exact-ID result for the separate canonical release contract.

A dependency comment in the latest registry helper migration references `20261203153000_platform_admin_registry_boolean_guard.sql`, but no such live ledger row exists; actual prior live helper guard is `20261203195838`. Exact recovered SQL was preserved; do not rewrite already-applied migration statements.

The live `update_order_status_backend` body no longer contains the `orders_update`, `orders_read_only` or `modules.ORDERS` checks present in its earlier source replacements. A source-only candidate forward migration `20261203210000_order_status_update_permission_enforcement.sql` was added with a disposable PostgreSQL 17 fixture, adversarial integration suite, static validator and dedicated workflow. It enforces confirmed non-anonymous JWT identity, exact caller binding, write flags and array/object module grants; preserves branch/business scope, pending-only customer cancellation, paid-order cancellation rejection, reason bound and status history. Scope was tightened to match the prior RC103 rule: only OWNER/ADMIN memberships with both business_id and branch_id NULL are tenant-wide; all scoped roles must match both business and exact branch. Regression coverage includes branch-only OWNER denied cross-business and exact business+branch OWNER allowed.

**Status:** candidate migration and tests are source-only. The dedicated PostgreSQL 17 workflow and full migration replay are still pending; no Production migration or Edge deployment was performed. Keep Production BLOCKED / NOT CERTIFIED until exact-head CI and all release prerequisites pass.

### Order-status Edge caller parity update

The current-main `supabase/functions/order-status-update/index.ts` was also aligned with the live Production v7 entrypoint, which was previously newer than main (3,190 bytes live vs 1,979 bytes in main). The source now validates the caller through `auth.getUser(token)`, validates body shape and 16 KB request size, UUID order ID, tenant scope, allowlisted status values and reason length, then invokes `update_order_status_backend` using an anon/publishable-key client carrying the **user's Bearer JWT**. It does not use the service-role client to call the user RPC.

A static validator now asserts this user-JWT call path and input validation, and the dedicated PostgreSQL 17 workflow is triggered when the Edge entrypoint changes. This aligns the source with the deployed v7 behavior; it is not a new Production deployment. The previous eight-function parity mismatch count is therefore reduced to seven (four catalog functions plus `order-create`, `financial-journal`, and `paymob-webhook`).

## 11. Malformed permission-shape hardening

The candidate status RPC additionally rejects unsupported `modules.ORDERS` JSON types (for example a string or numeric scalar) instead of treating them as an omitted permission. The array parser passes a typed empty-array fallback into `jsonb_array_elements_text` for non-array values, and object `update/write/manage` keys must be actual JSON Boolean `true` if present. A fixture for `{"modules":{"ORDERS":"allow"}}` and an explicit denial test were added. These checks are source-only and remain pending the PostgreSQL 17 behavioral workflow.

## 12. Order-create RPC actor binding correction

The current-main `supabase/functions/order-create/index.ts` previously called `admin.rpc("create_order_backend", ...)` after validating the end-user token. This supplied the service-role JWT to PostgreSQL, which conflicts with the live Production `create_order_backend` guard requiring `auth.uid() = p_customer_id`. The source now creates an anon/publishable-key client with `Authorization: Bearer <verified user token>` and invokes `userClient.rpc("create_order_backend", ...)`. The service-role client remains for server-side auth verification and authoritative business/catalog/branch/price/option reads; caller-submitted prices are not trusted.

Live Production readback confirms `create_order_backend` is SECURITY DEFINER, EXECUTE for `authenticated` and `service_role`, denied to `anon`, and contains the authenticated actor binding plus branch/publication/operational checks. A static validator and the dedicated workflow now include this exact caller contract. The main source remains byte-different from Production v12 because it retains additional request and scope validation, so semantic parity review remains open. No Edge deployment was performed.



## 13. Direct create-order RPC confirmed-identity boundary

A fresh read-only Production readback of `public.create_order_backend` confirms:

- It is SECURITY DEFINER with `search_path=public`.
- EXECUTE is granted to `authenticated` and `service_role`; `anon` is denied.
- It binds `p_customer_id` to `auth.uid()` and checks active customer membership, branch, publication, operational status and server-authoritative catalog prices.
- The function body does **not** require an explicit `auth.jwt() ->> 'is_anonymous' = 'false'` claim. The deployed `order-create` Edge entrypoint separately rejects anonymous users, but the SECURITY DEFINER RPC is directly executable by the authenticated database role; the RPC itself should enforce the confirmed-identity boundary rather than relying only on its current Edge caller.

A new source-only forward migration, `20261203211000_require_confirmed_auth_for_create_order_backend.sql`, now adds the explicit confirmed-identity check, pins the function to an empty search_path, and schema-qualifies `extensions.digest` (the live Production pgcrypto function is in `extensions`). Existing authenticated/service_role EXECUTE and anon denial are preserved.

A disposable PostgreSQL 17 fixture, integration suite and dedicated workflow cover missing claims, `is_anonymous=true`, a confirmed user reaching request validation, actor mismatch, service-role impersonation denial, empty search_path and ACL. Static source-contract checks passed during authoring. **PostgreSQL 17 behavioral execution is still pending; this migration has not been applied to Production.**

**Disposition:** Keep the existing Edge user-JWT call path. Do not enable a service-role bypass. Apply the candidate only after its exact-head PostgreSQL 17 test, chronological replay, backup/restore and coordinated release gates pass.


## 14. Historical Phase 30 legal migration source recovery — 2026-12-04

A fresh read-only query confirmed that Production `supabase_migrations.schema_migrations` retains the original SQL statement in `statements[1]`. Eighteen September 2026 Phase 30 legal migration statements previously missing from the tracked source were retrieved from this field and archived under their timestamp/name paths in `supabase/migrations/`.

- Recovered statements: 18.
- Exact source-file comparisons: 18/18.
- Source path and immutable version/name identities are recorded in `docs/audits/RECOVERED_PHASE30_LEGAL_MIGRATIONS_20261204.md` and `docs/release/production-migration-reconciliation.json`.
- `scripts/validate-recovered-phase30-legal-migrations.mjs` verifies all 18 paths, source lengths, exact-match attestations, and their separate historical-baseline status. The production migration chain validator now invokes this check.
- These 18 migrations are older than the post-RC424 release contract and remain tracked separately from its 96 required versions.
- No SQL was replayed, no ledger row was created/modified, and no Production or DEMO object/data/permission was changed.

This materially improves historical source provenance but does not clear the current release gate: 94 of the 96 post-RC424 required exact source IDs remain absent, and full chronological PostgreSQL replay, object-contract validation, payment/finance E2E, and backup/restore rehearsal are still outstanding.


### Provenance clarification and full ledger inventory

The 18/18 result proves exact preservation of the SQL text stored in Production's `statements[1]` field. It does not prove original developer-file comments or formatting. The recovered files are applied-statement snapshots.

A broader read-only comparison found 328 live ledger rows versus 290 tracked migration files: 67 exact version+name matches, 3 same-version/different-name alias candidates, 258 live rows with no source file for their version (247 with one stored statement, 11 with multiple), and 220 source files whose versions are absent from the current live ledger. This broader source-parity gap is a P0/P1 release blocker and must be reconciled before full-chain replay.
