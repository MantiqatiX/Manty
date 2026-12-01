# SESSION 2 HANDOFF — migration source/effect reconciliation

**Status:** INCOMPLETE — all 89 source files compared against the live statement ledger; six high-risk migrations received live effect checks; the remaining 81 source migrations still require per-effect reconciliation.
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
- **Unresolved:** 81 other migrations (plus any secondary effects not yet examined for the six high-risk items). No per-source physical effect proof is complete for those 81.

## 5. Durable report
Created:
`docs/audits/PRODUCTION_MIGRATION_SOURCE_EFFECT_RECONCILIATION_20261201.md`
Report commit: `405890e5160c4409431e8decb917ff5dfd248c9a`.
The report contains all 89 filenames and classifications, live evidence, aliases, and limitations.

## 6. Reviewed migration inventory / last source
- All **89** required source migration filenames were resolved and fetched from the PR branch.
- Last files fetched in the comparison batch include RC930 and RC932; the six focus migrations were fetched separately.
- Latest migration by required source chronology: `20261127235334_rc932_mantigo_open_ride_explicit_confirmed_auth.sql`.
- The last live-applied ledger row is RC929 at `20261130214439`.

## 7. Next safe action
Continue read-only effect checks for the **81 unresolved migrations**, mapping each migration's source DDL to exact live tables, columns, constraints, indexes, functions, triggers, policies, ACLs, and runtime state. Start with the 79 required objects defined in `scripts/production/live-reconciliation-contract.mjs`, then inspect source migrations not represented by that object list. Preserve per-migration evidence and avoid using similar object names as proof. Do not replay migrations.

## 8. Safety constraints
No Production migration was applied. No Production schema/data/Edge Function/ledger was changed. Do not replay any of the 89 source migrations on Production. Do not modify ledger history. Do not infer absence from version mismatch or full-file statement mismatch alone. Keep PR #1234 unmerged pending the production release gate.
