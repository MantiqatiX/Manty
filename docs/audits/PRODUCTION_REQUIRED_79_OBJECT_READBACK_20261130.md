# Production 79-Contract Read-back — 2026-11-30

**Project:** MANTIQATIX FINAL / `moyhiluyhjsujhwlyeuu`  
**Database:** PostgreSQL 17.6.1.155  
**Method:** read-only query against `supabase_migrations.schema_migrations`, `pg_class`, `pg_proc`, `pg_trigger`, `pg_index`, `pg_policies`, and `information_schema.columns`. No business RPCs were invoked and no customer/business/payment/financial rows were read.

## Aggregate result

| Contract group | Required | Found | Missing / non-matching |
|---|---:|---:|---:|
| Core platform/payment/finance | 32 | 11 | 21 |
| Payment contract | 14 | 3 | 11 |
| Control-center and media | 33 | 23 | 10 |
| **Total** | **79** | **37** | **42** |

These are contract entries, not a count of distinct user-visible features. Some logical functions appear once as a name-level requirement and again as an exact signature requirement. A missing name/signature means the exact required database contract did not resolve; it does not automatically mean the associated feature or every older overload is absent.

## Missing / non-matching contract entries

### Control-center and media — 10

| Required contract | Kind |
|---|---|
| `public.businesses.mnty_business_default_images` | Column |
| `public.catalog_items.mnty_catalog_item_default_image` | Column |
| `public.marketing_services.image_source` | Column |
| `public.marketing_services.image_url` | Column |
| `public.marketing_services.mnty_marketing_service_default_image` | Column |
| `public.mnty_default_business_images_trigger` | Trigger |
| `public.mnty_default_catalog_item_image_trigger` | Trigger |
| `public.mnty_default_image_url` | Function or relation name |
| `public.mnty_default_marketing_service_image_trigger` | Trigger |
| `public.ux_user_memberships_user_business_branch_nullsafe` | Index |

### Core platform/payment/finance — 21

| Required contract | Kind |
|---|---|
| `public.claim_subscription_provider_intent_creation_backend` | Name-level function requirement |
| `public.create_purchase_order_with_lines_backend` | Name-level function requirement |
| `public.create_subscription_payment_intent_claimable_backend` | Name-level function requirement |
| `public.erp_purchase_order_lines` | Table |
| `public.erp_purchase_order_lines_scope_idx` | Index |
| `public.erp_purchase_orders_business_order_number_uidx` | Index |
| `public.finalize_digital_page_payment_intent_backend(uuid,uuid,text,text,text)` | Exact function signature |
| `public.journal_entries_tenant_entry_number_uidx` | Index |
| `public.journal_entry_lines_entry_line_uidx` | Index |
| `public.mantigo_payment_provider_events` | Table |
| `public.post_financial_journal_atomic_backend` | Name-level function requirement |
| `public.process_verified_mantigo_payment_backend` | Name-level function requirement |
| `public.process_verified_provider_payment_failure` | Name-level function requirement |
| `public.process_verified_subscription_payment_backend` | Name-level function requirement |
| `public.process_verified_subscription_payment_failure` | Name-level function requirement |
| `public.receive_purchase_stock_atomic_backend` | Name-level function requirement |
| `public.receive_purchase_stock_with_order_line_backend` | Name-level function requirement |
| `public.review_directory_listing_claim_atomic(uuid,text,uuid,text,uuid,boolean,boolean)` | Exact function signature |
| `public.set_purchase_order_lines_backend` | Name-level function requirement |
| `public.smm_wallet_transactions_reference_type_uidx` | Index |
| `public.uq_payment_intents_one_active_per_order` | Index |

### Payment contract — 11

| Required contract | Kind |
|---|---|
| `public.claim_subscription_provider_intent_creation_backend(uuid,uuid)` | Exact function signature |
| `public.create_subscription_payment_intent_claimable_backend(uuid,text,text,text,text,uuid)` | Exact function signature |
| `public.process_verified_mantigo_payment_backend(text,text,text,boolean,numeric,text,text,jsonb)` | Exact function signature |
| `public.process_verified_provider_payment_failure(text,text,text,text,text,text,boolean,numeric,text,text,text,jsonb)` | Exact function signature |
| `public.process_verified_subscription_payment_backend(text,text,uuid,text,numeric,text,text,boolean,jsonb)` | Exact function signature |
| `public.process_verified_subscription_payment_failure(text,text,uuid,text,numeric,text,text,boolean,jsonb)` | Exact function signature |
| `public.subscription_payment_intents.client_secret_ciphertext` | Column |
| `public.subscription_payment_intents.client_secret_iv` | Column |
| `public.subscription_payment_intents.client_secret_key_version` | Column |
| `public.subscription_payment_intents.provider_creation_claimed_at` | Column |
| `public.subscription_payment_intents.provider_creation_state` | Column |

## Focused financial and payment read-back

### Financial journal

Production has `journal_entries`, `journal_entry_lines` and `general_ledger`. All three had RLS and FORCE RLS enabled; aggregate table counts were zero at the time of the check.

`journal_entries` lacks `entry_number`, `total_debit`, `total_credit`, `posted_at`, `updated_at` and `reversed_by_entry_id`. `journal_entry_lines` lacks `line_number`. RC449A (`20261010175000`) and RC450 (`20261010180000`) are not in the live migration ledger.

The deployed `financial-journal` Edge Function is v3 and still calls the legacy `post_financial_journal` RPC. Current main source calls `post_financial_journal_backend`, but the production RPC currently denies `service_role` EXECUTE. The Edge function and database boundary must be released together after schema, ACL and behavioral verification.

### Paymob / MantiGO

Production does not have `mantigo_payment_provider_events` or the exact atomic `process_verified_mantigo_payment_backend(text,text,text,boolean,numeric,text,text,jsonb)` processor. Deployed `paymob-webhook` v10 is not byte-identical to current main and still updates the MantiGO ledger directly; current source has the atomic processor and provider-order mismatch guard.

`subscription_payment_intents` lacks `provider_creation_state`, `provider_creation_claimed_at`, `client_secret_ciphertext`, `client_secret_iv` and `client_secret_key_version`.

## Migration-ledger identity

The live ledger has 315 rows through `20261128075604`. The current canonical release contract has 89 ordered source versions; direct SQL intersection found 0 exact version-ID matches. This is an identity reconciliation problem, **not** proof that all physical effects are absent. Five media source migrations have already been matched exactly to alternate live ledger versions in the 2026-11-29 media audit. Keep those aliases intact; do not create synthetic ledger rows or blindly replay the canonical files.

A schema and migration-catalog metadata snapshot is available at [PRODUCTION_SCHEMA_CHECKPOINT_20261130.json](PRODUCTION_SCHEMA_CHECKPOINT_20261130.json). It contains metadata only, not a database backup or full schema dump.

## Release disposition

- Keep `FULL_PLATFORM_GATE=BLOCKED / NOT CERTIFIED`.
- Do not deploy `financial-journal`, `paymob-webhook`, or other payment Edge Functions individually.
- Do not apply RC425–RC450 or other historical migrations directly until the current 315-row physical effects and aliases are reconciled and the complete chronological chain passes on a fresh checkpoint.
- Complete owner-controlled encrypted database/Storage backup, Auth/Vault recovery, independent restore/rollback and measured RPO/RTO before any high-risk production rollout.

**Change boundary:** read-only checks only. No Production migration, SQL write, Auth, RLS/GRANT, Storage, Edge deployment, payment, wallet, settlement, or customer/business data was changed.
