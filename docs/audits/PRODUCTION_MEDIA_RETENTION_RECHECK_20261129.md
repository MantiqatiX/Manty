# Production media-library and retention recheck — 2026-11-29

## Scope

Read-only verification of the Production media-library feature and cleanup pipeline after PRs #1212 and #1213. Repository baseline: `8ed7c529afe2310cffa28b04bc55fe8906520962`. No Production or DEMO database, Auth, Storage, Edge Function, cron, campaign, payment, or customer-data write was performed during this recheck.

## Repository and deployment

- PR #1212 (unified merchant media library and reference-aware cleanup) is merged as `8c058176dafb6d151b126808d7c8b55194205474`. All 19 PR-head workflow groups completed successfully.
- PR #1213 (five-day clock starts when media becomes unreferenced, round-robin scan and final batch confirmation) is merged as `c6736d0f6233b8c2b68d3b819a39c59788c9a8ea`. All 15 PR-head workflow groups completed successfully, including Primary Catalog Frontend Validation and Forward Migration Chain Replay.
- PR #1217 is merged as `8ed7c529afe2310cffa28b04bc55fe8906520962`. The main Pages deployment passed in run [46212701507](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46212701507); Primary Catalog validation passed in [46212701407](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46212701407); chronological forward migration replay passed in [46212701378](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46212701378).

## Production read-back

Project `MANTIQATIX FINAL` (`moyhiluyhjsujhwlyeuu`) is `ACTIVE_HEALTHY`, PostgreSQL 17.6.1.155.

### Media Edge Functions

- `ai-gemini-proxy`: ACTIVE v8, `verify_jwt=true`. The deployed `index.ts` is byte-for-byte identical to `main` at the recheck baseline (22,259 characters); it contains the authenticated `list_catalog_images` action.
- `cleanup-catalog-media`: ACTIVE v3, `verify_jwt=false` because it validates its separate high-entropy bearer token against the Vault-backed database function. The deployed `index.ts` is byte-for-byte identical to `main` (4,496 characters).

### Database security and cleanup schedule

- The cleanup helper functions `mnty_catalog_media_cleanup_token_valid`, `mnty_catalog_media_object_is_referenced`, `mnty_list_expired_catalog_media`, `mnty_confirm_catalog_media_deletion`, and `mnty_clear_catalog_media_retention_state` are owned by `postgres`, are `SECURITY DEFINER`, and set an empty `search_path`.
- For those functions, EXECUTE is denied to `anon` and `authenticated`, and granted to `service_role`.
- `public.mnty_catalog_media_retention_state` exists with RLS enabled. Direct table SELECT/INSERT is denied to `anon` and `authenticated`; `service_role` has the required access. FORCE RLS is not enabled; this is recorded rather than silently treated as enabled.
- Exactly one `mnty-cleanup-unused-catalog-media` cron job exists. It is active with schedule `17 * * * *`.
- The latest five HTTP responses from the scheduled endpoint returned HTTP 200 and JSON `success=true`; each reported `examined=0`, `retained=0`, `deleted=0`. The last response observed was at `2026-11-29 01:17:00 UTC`.
- The retention-state table contained one row, with `unreferenced_since IS NULL`. No image was deleted by the five observed runs.

## Migration ledger identity discrepancy — keep open

The live Production migration ledger has **315 rows**, latest version `20261128075604`. This supersedes the older documented 310-row snapshot through `20261110150618`.

The five newest live ledger rows have names corresponding to five source migrations, but their version identifiers do not equal the source filenames:

| Source file version | Live ledger version | Live ledger name |
|---|---|---|
| `20261128070000` | `20261128070726` | `mnty_catalog_media_library_retention` | `96da65e05a21806738a55d01c434c6ed` |
| `20261128071000` | `20261128070924` | `optimize_catalog_media_reference_scan` | `3d781636c79bf0429bdc013e5b399733` |
| `20261128072000` | `20261128071208` | `include_all_text_catalog_media_references` | `bca8cbd39e975abbc15e533b2b63f91f` |
| `20261128080000` | `20261128075601` | `start_media_retention_on_unreferenced_date` | `f788dcc89859286c2344f02ba8986782` |
| `20261128081000` | `20261128075604` | `resume_catalog_media_cleanup_after_safe_retention` | `04ab08cb8ae5104cc7a874663bcae2df` |

The first comparison identified the version-name mismatch. A follow-up **read-only, byte-for-byte statement comparison** was completed against `supabase_migrations.schema_migrations`. Each of the five source files has exactly one stored statement at its corresponding live ledger version. For all five pairs, the source and stored statement have identical character counts and identical MD5 digests; the SQL text equality predicate returned `true` for every pair. These are therefore **five confirmed source-to-ledger aliases**, not missing SQL effects. No migration replay, `migration repair`, duplicate ledger row, or Production write is required or authorized for these pairs.

This verification resolves only the five media migration identities. The canonical Production release contract still contains 89 required source-version identifiers; a fresh exact-ID comparison returned **0/89**. The separate known three source aliases remain governed by their existing release procedure. The reconciliation manifest still contains the older 310-row inventory and must be refreshed through a separately reviewed, evidence-backed update; it has not been edited by this audit.

## Separate DEMO admin gate

PR #1216 remains Draft and unmerged. Its exact head `e91af752ebfcf9005239d15aa18098dc109b9448` has 19/19 workflow groups completed successfully. The isolated DEMO migration ledger still lacks `20261128112652`; the documented interactive history-only repair must be performed by an authorized operator against DEMO only. The protected `private.platform_admins` registry still has zero identities, and no exact confirmed DEMO Auth account has been approved. Keep `ACTIVITY_MODULE_ADMIN_WRITE_ENABLED=false`; do not promote an identity or merge/publish this PR by assumption.

## Release decision

The media-library and five-day cleanup path is **operationally verified** for the observations above. This does not certify the full platform. `FULL_PLATFORM_GATE=BLOCKED / NOT CERTIFIED` remains in force until the broader Production migration/physical-effect reconciliation, registry-backed authorization, critical Edge parity, owner-controlled backup/restore, Auth/Vault recovery and financial sandbox requirements are separately satisfied.
