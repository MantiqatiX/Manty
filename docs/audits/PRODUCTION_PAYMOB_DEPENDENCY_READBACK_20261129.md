# Production Paymob dependency read-back — 2026-11-29

**Disposition: READ-ONLY / BLOCKED.** This is a metadata and database-catalog inspection of the live Supabase project `moyhiluyhjsujhwlyeuu`. No business records, payment records, customer rows, or ledger line items were read.

## Migration ledger checkpoint

- Live `supabase_migrations.schema_migrations` contains 315 rows through `20261128075604`.
- Version-ID gaps alone are not treated as proof that every physical effect is absent. Each object below was checked directly through PostgreSQL catalogs or `information_schema.columns`.

## Physical dependency read-back

| Contract | Live finding | Release effect |
|---|---|---|
| RC425 | `public.mantigo_payment_provider_events` is absent. Exact `process_verified_mantigo_payment_backend(text,text,text,boolean,numeric,text,text,jsonb)` is absent. Canonical `mantigo_financial_ledger` amount, currency, status, provider, transaction and confirmation columns, plus required `notifications` columns, are present. | MantiGO callback cannot use the current atomic event/ledger/notification processor. |
| RC426 | Required five-argument `finalize_digital_page_payment_intent_backend(uuid,uuid,text,text,text)` is absent. A legacy four-argument SECURITY DEFINER overload exists with `search_path=public, pg_temp`; `authenticated` EXECUTE is true, `anon` and `service_role` EXECUTE are false. | Provider-order-bound claim finalization is not installed; the older callable surface is not the new contract. |
| RC427 | `uq_payment_intents_one_active_per_order` is absent. | Concurrent active-intent uniqueness is not enforced by the required index. |
| RC428–RC430 | Exact atomic provider-failure, subscription-failure, and subscription-success processors are all absent; no overloads with those names were returned. | The success/failure webhook paths are incomplete at the database boundary. |
| RC431 | The required ten-argument `process_verified_digital_page_payment_backend(uuid,text,text,text,boolean,numeric,text,text,text,jsonb)` exists. It is SECURITY DEFINER with `search_path=public, pg_temp`; `service_role` EXECUTE is true and `authenticated` EXECUTE is false. The source hardening migration sets an empty search path. | Function name/signature is present, but the required hardening effect is not. |
| RC432 | `smm_wallet_transactions_reference_type_uidx` is absent. Required five-argument `smm_admin_credit_wallet(uuid,uuid,numeric,text,uuid)` is absent; a legacy four-argument overload exists with `search_path=public`, SECURITY DEFINER and `service_role` EXECUTE true. | Wallet idempotency and the newer actor/reference-bound admin-credit contract are not installed. |
| RC435 | `create_subscription_payment_intent_claimable_backend(uuid,text,text,text,text,uuid)` and `claim_subscription_provider_intent_creation_backend(uuid,uuid)` are absent. Columns `provider_creation_state` and `provider_creation_claimed_at` are absent from `subscription_payment_intents`. | Subscription provider-creation claiming is not installed. |
| RC436 | `journal_entries_tenant_entry_number_uidx` and `journal_entry_lines_entry_line_uidx` are absent. | Required journal uniqueness prerequisites are not installed. |
| RC439 | `client_secret_ciphertext`, `client_secret_iv` and `client_secret_key_version` are absent from `subscription_payment_intents`. | Encrypted checkout-secret recovery is not installed. |

The provider-order columns `payment_intents.provider_order_id` and `digital_page_orders.provider_order_id` are present. They do not replace the missing RPCs, unique indexes, encrypted-secret fields, or authorization/atomicity contracts.

## Deployed Edge Function parity

- `paymob-webhook` is ACTIVE v10, last updated `2026-10-08T22:28:50.427Z`. The deployed `index.ts` is 11,538 characters and is not identical to current `main` source (12,400 characters). The deployed copy lacks `process_verified_mantigo_payment_backend` and the MantiGO signed provider-order mismatch guard; it still updates `mantigo_financial_ledger` directly. Current `main` source contains the atomic processor call and order-binding guard.
- `mantigo-payment-intent` is ACTIVE v5, last updated `2026-10-07T00:07:42.869Z`; its deployed `index.ts` is byte-for-byte identical to current `main`.

## Required disposition

1. Keep all affected payment endpoints and the platform release gate blocked until the complete chronological migration chain, exact Edge dependency parity, payment sandbox tests, backup/restore rehearsal and rollback controls are satisfied.
2. Do not apply RC425–RC439 individually or replay historical migration IDs out of order. Reconcile the full source-to-live chain and physical effects, then execute only through the reviewed coordinated release process.
3. Do not deploy `paymob-webhook` or other payment Edge functions alone while their required database contracts are absent.
4. Preserve `FULL_PLATFORM_GATE=BLOCKED / NOT CERTIFIED`.

No Production database, migration ledger, Auth, RLS/GRANT, Storage, Edge Function, payment, wallet, settlement, customer, or business data was modified.
