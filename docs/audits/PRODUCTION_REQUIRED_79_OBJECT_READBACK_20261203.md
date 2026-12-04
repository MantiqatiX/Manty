# Production 79-object contract — fresh live read-back (2026-12-03)

**Project:** `MANTIQATIX FINAL` / `moyhiluyhjsujhwlyeuu`  
**PostgreSQL:** 17.6.1.155  
**Evidence:** read-only PostgreSQL catalog checks; no application rows, personal details, financial transactions, or customer/business data were selected.

## Results

| Contract area | Expected | Present by catalog name/signature | Absent |
|---|---:|---:|---:|
| Core | 32 | 11 | 21 |
| Payments | 14 | 3 | 11 |
| Control Center | 33 | 23 | 10 |
| **Total** | **79** | **37** | **42** |

This is a new 2026-12-03 read-back. It matches the older November 30 presence count (37 present / 42 absent), but does not rely on that older snapshot.

## Interpretation

The result is a physical *name/signature presence* check, not a functional or security acceptance test. Bare function-name entries only establish that a routine with that name exists; exact signatures, bodies, search_path, grants, tenant/business/branch authorization and runtime behavior require separate verification. Exact function signatures in the payment contract are checked with `to_regprocedure`.

The current read-back identifies the following absent objects.

**Core (21):**
- `public.claim_subscription_provider_intent_creation_backend`
- `public.create_purchase_order_with_lines_backend`
- `public.create_subscription_payment_intent_claimable_backend`
- `public.erp_purchase_order_lines`
- `public.erp_purchase_order_lines_scope_idx`
- `public.erp_purchase_orders_business_order_number_uidx`
- `public.finalize_digital_page_payment_intent_backend(uuid,uuid,text,text,text)`
- `public.journal_entries_tenant_entry_number_uidx`
- `public.journal_entry_lines_entry_line_uidx`
- `public.mantigo_payment_provider_events`
- `public.post_financial_journal_atomic_backend`
- `public.process_verified_mantigo_payment_backend`
- `public.process_verified_provider_payment_failure`
- `public.process_verified_subscription_payment_backend`
- `public.process_verified_subscription_payment_failure`
- `public.receive_purchase_stock_atomic_backend`
- `public.receive_purchase_stock_with_order_line_backend`
- `public.review_directory_listing_claim_atomic(uuid,text,uuid,text,uuid,boolean,boolean)`
- `public.set_purchase_order_lines_backend`
- `public.smm_wallet_transactions_reference_type_uidx`
- `public.uq_payment_intents_one_active_per_order`

**Payments (11):**
- `public.claim_subscription_provider_intent_creation_backend(uuid,uuid)`
- `public.create_subscription_payment_intent_claimable_backend(uuid,text,text,text,text,uuid)`
- `public.process_verified_mantigo_payment_backend(text,text,text,boolean,numeric,text,text,jsonb)`
- `public.process_verified_provider_payment_failure(text,text,text,text,text,text,boolean,numeric,text,text,text,jsonb)`
- `public.process_verified_subscription_payment_backend(text,text,uuid,text,numeric,text,text,boolean,jsonb)`
- `public.process_verified_subscription_payment_failure(text,text,uuid,text,numeric,text,text,boolean,jsonb)`
- `public.subscription_payment_intents.client_secret_ciphertext`
- `public.subscription_payment_intents.client_secret_iv`
- `public.subscription_payment_intents.client_secret_key_version`
- `public.subscription_payment_intents.provider_creation_claimed_at`
- `public.subscription_payment_intents.provider_creation_state`

**Control Center (10):**
- `public.businesses.mnty_business_default_images`
- `public.catalog_items.mnty_catalog_item_default_image`
- `public.marketing_services.image_source`
- `public.marketing_services.image_url`
- `public.marketing_services.mnty_marketing_service_default_image`
- `public.mnty_default_business_images_trigger`
- `public.mnty_default_catalog_item_image_trigger`
- `public.mnty_default_image_url`
- `public.mnty_default_marketing_service_image_trigger`
- `public.ux_user_memberships_user_business_branch_nullsafe`

## RC117 default-image boundary

The three expected table triggers, the three trigger functions, the default-image URL helper, and `marketing_services.image_url` / `image_source` are still absent by direct catalog inspection. The control-center objects are not all absent; 23 of 33 are present. No fallback migration or client-side substitute was applied.

**Current disposition:** `FULL_PLATFORM_GATE=BLOCKED / NOT CERTIFIED`. These absent objects remain release blockers. This catalog check does not establish whether any source migration has partial or semantically equivalent effects; use the exact source/ledger crosswalk before any replay. No Production mutation occurred.

**Machine-readable evidence:** `docs/audits/PRODUCTION_REQUIRED_79_OBJECT_READBACK_20261203.json`.
