# P1 Source Reconciliation — AI Studio R7 and Live Catalog Price Contract (2026-12-03)

## Scope

This note reconciles the user-supplied `bizcatalog-manager (11).zip` AI Studio export with the current MantiqatiX repository and the live Production/DEMO Supabase evidence. The ZIP was inspected read-only; no files from it were copied into current main and no production mutation was performed.

## 1. Uploaded R7 export identity

- Archive: `bizcatalog-manager (11).zip`
- SHA-256: `210da1638eb9b1f02c9db9d27ff5ef14d22bd497fec8b2fc8d9ada0f98df2d8b`
- ZIP integrity: PASS; 233 files and 37 directory entries.
- Embedded AI Studio application ID: `e1f944a4-772e-480a-b554-0777f7e9bc47`
- Embedded release manifest: `R7-v7.0.0`, build timestamp `2026-11-10T19:20:00.000Z`.
- The package's own docs describe a React/Vite client plus an Express backend and a local JSON production store. It is a separate AI Studio export, not the current repository's deployed Supabase Edge/API implementation.

## 2. R7 backend blockers — do not import or deploy this backend as-is

### Wrong Supabase project identity

R7 hard-codes `moyhiluyhjsujhwlyweuu` / `https://moyhiluyhjsujhwlyweuu.supabase.co` in its manifest, architecture, migration plan, server status endpoints and `src/lib/supabaseClient.ts`.

The live MantiqatiX Production project verified in this audit is `moyhiluyhjsujhwlyeuu`. The references differ by an extra `w` in the uploaded R7 value. Treat every R7 project-reference claim as stale/untrusted until explicitly reconciled.

### Competing local source of truth

R7's `ARCHITECTURE.md` and `MIGRATION_PLAN.md` explicitly define `.data/production-live-db.json` as the authoritative production data store and describe Supabase as a synchronized cloud engine. `server.ts` initializes and writes this JSON store and exposes two-way `sync` / `pull` handlers.

This conflicts with the current MantiqatiX source-of-truth rule: Supabase is authoritative for identity, authorization and persisted platform data. Do not merge R7's local JSON authority or its two-way overwrite model into current main.

### Unauthenticated service-role sync/pull route

R7 declares:
- `POST /api/supabase/sync` with an unused request parameter and no request identity check in the handler.
- `POST /api/supabase/pull` with an unused request parameter and no request identity check in the handler.

The global middleware shown before these routes only adds headers and a per-IP rate limit; it does not authenticate the caller. Both handlers select `SUPABASE_SERVICE_ROLE_KEY || SUPABASE_ANON_KEY` and perform privileged upserts or pull records into the local production file. This is a release-blocking security defect in the uploaded R7 server source. Do not deploy these routes.

### Predictable fallback secrets

R7 `server.ts` silently falls back to fixed literal values when these environment secrets are absent:
- `PAYMOB_HMAC_SECRET`
- `SESSION_JWT_SECRET`
- `BACKUP_ENCRYPTION_SALT`

A production server must fail closed when required secrets are missing; a predictable built-in fallback is not an acceptable production control.

### Migration/schema documentation does not match the migration file

The uploaded R7 SQL migration contains only 7 `CREATE TABLE` statements, enables RLS on 7 tables and declares 7 policies. Its schema mapping/report claims 11 tables and the R7 TODO claims 24 tables. The migration does not create several tables documented in the mapping, including `live_order_items`, `subscribers`, `customer_accounts`, `crm_leads`, and `data_modification_logs`.

Within the 7-table migration, `wallet_transactions` and `live_orders` have RLS enabled but are not given policies by that file. The separate security report claims policies for these and other relations which the migration does not create. The R7 documentation therefore cannot be used as proof that its stated schema or RLS coverage exists.

### Validation limits

R7's `TEST_REPORT.md` records 99/99 historical tests dated 2026-11-10, but the supplied `package.json` has no `test` script and the ZIP does not include `node_modules`. That 99/99 claim was not reproducible from the supplied archive in this pass. It is not production evidence for current main.

The R7 `src/lib/supabaseClient.ts` also prefers `SUPABASE_SERVICE_ROLE_KEY` before the anon key. No imports of that module were found within the supplied `src/` tree or `server.ts`, so a client-bundle leak is not established from this archive. The module should nevertheless remain excluded until removed or split into server-only and browser-safe clients.

## 3. Reuse disposition

| R7 area | Disposition |
|---|---|
| Screens, visual assets and layout concepts | Candidate for selective comparison; reuse only after component-level diff and visual regression checks. |
| Existing catalog and taxonomy logic | Candidate for read-only comparison; current canonical Activity → Specialty model and current API contracts take precedence. |
| `server.ts` Express backend | **REJECT for production integration** until rebuilt against the current Supabase Edge/RPC contracts, authenticated routes, strict secret handling and tenant/branch authorization. |
| `.data/production-live-db.json` data authority | **REJECT**; it conflicts with the current Supabase-authoritative model. |
| R7 migration `20261110_mantiqatix_master_production_schema.sql` | **DO NOT APPLY**; wrong project identity, incomplete/documentation-inconsistent schema and incompatible model. |
| R7 99/99 test report and release manifest | Historical claims only; not evidence of current production readiness. |

## 4. RC486 live Production price-version contract — corrected evidence

The live Production database was checked directly on 2026-12-03:

- `catalog_item_prices` has zero NULL `version` rows and zero duplicate `(catalog_item_id, coalesce(branch_id,''), version)` groups at the time of inspection.
- A unique expression index exists as `catalog_item_prices_scope_version_uidx` on `(catalog_item_id, COALESCE(branch_id, ''), version)`. This is the same key shape as RC486's source index, but it has a different name.
- The latest live migration row `20261202232634 / catalog_price_scope_version_lock` records one statement that creates that unique index and replaces `upsert_catalog_price_backend`.
- The live price function acquires `pg_advisory_xact_lock` before reading `MAX(version)`. Its lock expression uses `hashtextextended(item_id || '|' || branch_id, 0)`.

Therefore the concurrency and uniqueness *effects* are physically present through a later forward-repair/alias record; the earlier report's implication that the RC486 unique index is simply absent was too broad. The live structure must be recorded as a semantic forward repair, not as an exact RC486 source migration or an exact migration-ID match.

### Remaining security mismatch prevents enabling price writes

The live Production `upsert_catalog_price_backend` still has `search_path=public`, lacks the direct anonymous-session JWT guard and retains the legacy `SUPER_ADMIN` membership/permissions predicate. The live `public.is_platform_admin()` helper still checks `public.user_memberships` for any active `ADMIN` or `SUPER_ADMIN` and has `search_path=public`; it does not consult `private.platform_admins`.

The newer RC923 preflight explicitly requires a registry-backed `public.is_platform_admin()`, an empty function search_path, the RC486 serialization lock and the expected authenticated/anon ACL boundary. The later RC925 source additionally requires strict confirmed-user claims (missing `is_anonymous` must be denied). Those stronger source contracts were not confirmed in the live catalog RPC bodies.

The registry-backed `mnty_can_platform_admin()` / `mnty_is_registered_platform_admin()` helpers are present, but that does not make the separate legacy `is_platform_admin()` dependency or the catalog writer bodies current.

**Disposition:** keep `ITEM_PRICE_UPSERT` and `PRICE_UPSERT` fail-closed in current main. Do not deploy the old Edge route or directly call the RPC to bypass the guard. Complete the reviewed forward migration/security chain and exact source/alias reconciliation first.

## 5. Next P1 actions

1. Reconcile the uploaded R7 AI Studio export against current-main UI/components only; do not copy its backend or SQL.
2. Add the `20261202232634` price-version lock/index row to the 89-version physical-effect crosswalk as a semantic forward repair candidate, with its different index name and weaker function security explicitly noted.
3. Reconcile RC923/RC925 and the legacy `is_platform_admin()` / catalog RPC bodies against current source and actual live ACLs.
4. Keep priced item writes blocked until the full source contract, edge bundle, RPC, ACL and PostgreSQL 17 adversarial integration tests pass.
5. Keep Production unchanged until the ordered migration chain, independent encrypted backup/restore, rollback, exact migration/object parity and coordinated release approvals are complete.

**Safety:** uploaded ZIP inspected read-only; Production inspected read-only; no migrations, grants, RLS/Auth changes, Edge deployment, payment, or application-data writes were performed.