# SESSION 2 HANDOFF — migration source/effect reconciliation

**Status:** INCOMPLETE — all 89 source files compared against the live statement ledger; six high-risk migrations received live effect checks; the remaining 66 source migrations still require per-effect reconciliation; 14 additional sources now have specific missing effects.
**Repository:** `islamnagy2022-eng/MantiqatiX`
**PR:** https://github.com/islamnagy2022-eng/MantiqatiX/pull/1234
**Branch:** `fix/catalog-api-business-branch-scope-20261130`
**Production Supabase project:** `moyhiluyhjsujhwlyeuu` (MANTIQATIX FINAL), PostgreSQL 17.6.1.155, `ACTIVE_HEALTHY`.
**Latest PR head known before this handoff update:** `405890e5160c4409431e8decb917ff5dfd248c9a` (the report-file commit; refresh PR metadata after handoff commit).

## 1. Live ledger read-back
Read-only Supabase `list_migrations` plus direct SELECT on `supabase_migrations.schema_migrations` agreed:
- Ledger rows: **317**.
- Latest version/name: `20261130214439 / rc929_orders_confirmed_auth_claim_guard`.
- Required source files from `scripts/production/verify-production.mjs`: **89**.
- Exact source-version ID intersection: **0/89**; IDs absent exactly: **89/89**.
- Exact ID mismatch alone is not evidence that an effect is absent.

## 2. Full-file SQL comparison
Fetched all 89 source SQL files from `supabase/migrations/` on the PR branch and compared the entire source text against each individual element in the live `schema_migrations.statements` array using read-only SQL and `unnest(statements)`.
- Files fetched/compared: **89/89**.
- Exact complete-file-to-single-statement matches: **2**.
- No exact full-file match: **87**.
- RC928 source version `20261126010000` is an exact alias of ledger row `20261130214332 / rc928_catalog_profile_promotional_gallery_atomic_write`; source blob SHA `d9ffde5d6dbc853fa80091b17aa5089972bb7769`.
- RC929 source version `20261126030000` is an exact alias of ledger row `20261130214439 / rc929_orders_confirmed_auth_claim_guard`; source blob SHA `50df33df80bfa168e45e722f7d8ad7f1207cece9`.
- 87 unmatched full files are **not** classified as absent effects: source SQL may have been split, renamed, or represented by forward repairs.

## 3. Six high-risk migrations individually checked against live effects

All six have no exact source ID and no complete-file statement match. Live Production catalog/function/ACL/policy metadata and read-only SQL yielded:

- **RC464** source blob `0c2fcb49edcc37f1a24bb3b37ecf87957d8440fa`: `private.platform_admins` exists and has RLS, but FORCE RLS=false. `mnty_can_platform_admin()` remains SECURITY DEFINER, search_path `public, pg_temp`, body delegates to `mnty_can('admin',NULL,NULL,NULL)` rather than registry-only logic. Classification: **effect absent by evidence** for RC464's core hardening effect.
- **RC484** SHA `b98f8c2cefa3f3f669c41e4d09a0bce74a3fa915`: `is_platform_admin()` remains non-SECURITY DEFINER, search_path `public`, reads active `user_memberships` ADMIN/SUPER_ADMIN instead of `private.platform_admins`; FORCE RLS=false. 57 policies across 24 tables still reference helper. Classification: **effect absent by evidence**.
- **RC485** SHA `20655fa589acf689c470bfe89eca2db8a1000d48`: all 7 target catalog RPC definitions do not call `is_platform_admin()`; registry-root platform-authority changes are not reflected. Classification: **effect absent by evidence**.
- **RC486** SHA `ef5a8e98991fdd64dd9907e20f5cef5e876f69c6`: required `catalog_item_prices_item_branch_version_uidx` absent; live `upsert_catalog_price_backend` has no `pg_advisory_xact_lock`. Table has 30 rows, 0 NULL versions, 0 NULL prices, 0 duplicate item/branch/version groups. Classification: **effect absent by evidence** for lock + unique-index effects; clean data does not replace them.
- **RC923** SHA `447a19ddf46492dcfdc6c458dbeda6b8d44c8fe2`: the three direct RPCs `upsert_catalog_item_backend`, `upsert_catalog_price_backend`, `update_catalog_item_status_backend` do not use `auth.jwt()`; anon EXECUTE=false/authenticated EXECUTE=true is not proof that Anonymous Auth sessions are blocked. Classification: **effect absent by evidence**.
- **RC925** SHA `603e6f3a43f2cd4e63f644ddc9390e90649e2b40`: 0/7 target RPCs apply `is_anonymous IS DISTINCT FROM 'false'`; four have weaker `coalesce(...,'false')='true'` checks that do not reject a missing claim, and three do not inspect JWT. Registry-root/RC486 prerequisites also fail. Classification: **effect absent by evidence** for strict confirmed identity.

## 4. Overall current classification
- **Exact SQL match:** RC928 and RC929 under alternate ledger versions.
- **Effect proven by another method:** none additional independently proven in this session.
- **Effect absent by evidence:** RC464, RC484, RC485, RC486, RC923, RC925 (specific source-defined effects described above).
- **Effect absent by evidence:** 21 source migrations: RC464, RC484, RC485, RC486, RC923, RC925, plus RC425, RC426, RC427, RC428, RC429, RC430, RC432, RC434, RC435, RC436, RC437, RC438, RC439, RC117, RC472. For the last 14, exact source-defined tables/functions/indexes/columns are absent in live catalog probes.
- **Unresolved:** 66 other migrations, plus alternative forward implementations for the 20 missing source objects still need review.

## 4A. Three additional exact aliases outside the 89-file manifest

The source files were fetched and compared directly with current live ledger target rows:
- RC424 `20261009010000` → `20261008222845`, 1 statement / 7,208 bytes, exact equality, blob SHA `49f46e3e159e6306534adbf61f626901c2d73488`. Live RPC exists, retains event/order/amount safeguards and row locking, anon/authenticated EXECUTE=false, service_role EXECUTE=true. Companion publish RPC exists and retains actor/order/page scope guards; separate weaker platform helper/search_path hardening remains.
- Marketing-contact `20261027100000` → `20261027041411`, 1 statement / 1,114 bytes, exact equality, blob SHA `1b85c341c0c9329e71f4fdbf36f2f852687994aa`. One matching business row exists and expected contact/WhatsApp/catalog-profile/quote-pricing JSON keys exist; values were not inspected.
- Directory evidence `20261101150000` → `20261101140105`, 1 statement / 3,558 bytes, exact equality, blob SHA `3f2e0a480d7234171c3ea5359a21d3451b92d150`. Table exists with RLS+FORCE RLS, three total indexes (PK plus two source indexes), source update trigger, 25 constraints, anon/authenticated SELECT=false, service_role SELECT=true.
These three source IDs are still absent exactly; target history rows remain. Alias identity reconciliation is not the same as formal ledger-repair completion. No history write or replay.

## 4B. Release object inventory baseline
The 79 unique contract objects in `scripts/production/live-reconciliation-contract.mjs` (32 core, 14 payment, 33 control-center) were probed using exact function signatures, function names, exact columns, relations/indexes and triggers. Result: **37 present / 42 missing**. This inventory is not yet mapped one-to-one to the remaining 81 unresolved sources and must not be used by itself to assign a migration classification.

## 5. Durable report
Created:
`docs/audits/PRODUCTION_MIGRATION_SOURCE_EFFECT_RECONCILIATION_20261201.md`
Report commit: `405890e5160c4409431e8decb917ff5dfd248c9a`.
The report contains all 89 filenames and classifications, live evidence, 21 missing source-effect mappings, three further historical aliases, 79-object baseline, and limitations.

## 6. Reviewed migration inventory / last source
- All **89** required source migration filenames were resolved and fetched from the PR branch.
- Last files fetched in the comparison batch include RC930 and RC932; the six focus migrations were fetched separately.
- Latest migration by required source chronology: `20261127235334_rc932_mantigo_open_ride_explicit_confirmed_auth.sql`.
- The last live-applied ledger row is RC929 at `20261130214439`.

## 7. Next safe action
Continue read-only effect checks for the **67 unresolved migrations**, mapping each migration's source DDL to exact live tables, columns, constraints, indexes, functions, triggers, policies, ACLs, and runtime state. The 79-object baseline is 37 present / 42 missing; all 42 absent object names are now mapped to source DDL in this 15-migration group, subject to checking any functionally equivalent differently named forward repairs. Fifteen additional source migrations now map to absent objects: RC425, RC426, RC427, RC428, RC429, RC430, RC432, RC434, RC435, RC436, RC437, RC438, RC439, RC117 and RC472. RC117's three source-named triggers and default-image function were directly checked and absent; RC435's provider_creation_state/claimed_at columns are also absent. Validate alternate forward implementations, then inspect the 67 still-unresolved migrations. Preserve per-migration evidence and avoid using similar object names as proof. Do not replay migrations.

## 8. Safety constraints
No Production migration was applied. No Production schema/data/Edge Function/ledger was changed. Do not replay any of the 89 source migrations on Production. Do not modify ledger history. Do not infer absence from version mismatch or full-file statement mismatch alone. Keep PR #1234 unmerged pending the production release gate.
