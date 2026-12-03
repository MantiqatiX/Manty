# Production migration physical-effect crosswalk — 2026-12-03

**Production project:** `MANTIQATIX FINAL` / `moyhiluyhjsujhwlyeuu`  
**Read-only inventory:** 328 live `supabase_migrations.schema_migrations` rows.  
**Source contract:** 91 required migration IDs; two Dec-3 registry-helper migrations are exact live entries; the remaining 89 exact IDs are absent.

## Method and interpretation

For each of the 89 missing source-version files, compute the UTF-8 statement character count and MD5. Compare the pair against all 328 live ledger rows whose statement count, character count and MD5 were captured in `PRODUCTION_SCHEMA_CHECKPOINT_20261203.json`.

A matching pair is only a candidate alias and must be confirmed by reading and comparing the exact stored SQL statement. A no-match result means the exact full source statement was not found in the live statement metadata; it does **not** prove that the physical schema/data effects are absent or that no semantically equivalent migration exists. Do not replay or fabricate ledger records.

## Batch 1 — first 15 of 89 missing source files

| Source migration | Characters | MD5 | Exact metadata pair in live ledger |
|---|---:|---|---|
| `20261009120000_rc425_atomic_mantigo_paymob_payment.sql` | 8141 | `cb17a0d938e7cd3b119fd41d3714d75e` | No |
| `20261009130000_rc426_digital_page_provider_order_binding.sql` | 2021 | `67f961689d73f77063ff47435bcccaf7` | No |
| `20261009140000_rc427_one_active_payment_intent_per_order.sql` | 696 | `4bb31d630a648dac778b1c5de982d396` | No |
| `20261009150000_rc428_atomic_provider_failure_webhook.sql` | 5814 | `1755df65dfbf995ba3d5bb1a251a78e5` | No |
| `20261009160000_rc429_atomic_subscription_failure_webhook.sql` | 5485 | `95d9a2dd90d07a609144afbd99713381` | No |
| `20261009170000_rc430_atomic_subscription_success_webhook.sql` | 6861 | `6e83f473b42d9bade6ecb29d287e24c2` | No |
| `20261009180000_rc431_harden_deployed_digital_page_payment_rpc.sql` | 5142 | `f90944f7a1e5aa91f1849f05dd11c289` | No |
| `20261009190000_rc432_smm_wallet_transaction_idempotency.sql` | 8434 | `246bffc4f824d07b4bf5f36190559f48` | No |
| `20261009200000_rc434_atomic_erp_purchase_receiving.sql` | 6968 | `89249094b9525d7890469b22e6e85ac2` | No |
| `20261009210000_rc435_subscription_provider_intent_claim.sql` | 6855 | `7f0629e0caac1899c00e705455e5ab01` | No |
| `20261009220000_rc436_atomic_financial_journal.sql` | 12165 | `5c638c78251d63d0d72c7bdc241dc310` | No |
| `20261009230000_rc437_purchase_order_lines_receiving_limits.sql` | 12244 | `d97be80dd57b7f417f4e44603b59d553` | No |
| `20261009240000_rc438_purchase_order_creation_with_lines.sql` | 10506 | `91f4d30631904a5c104b1f7a059cbd02` | No |
| `20261010010000_rc439_encrypted_checkout_recovery.sql` | 1401 | `ae59784f2bfe38b932e117aeb8bea875` | No |
| `20261010020000_rc440_exposed_security_definer_search_path.sql` | 1141 | `a93377c1278265f3c5b1ba8a9038ab3f` | No |

**Batch result:** 15/89 source files retrieved, 0 exact statement metadata matches, 0 missing source files.  
**Current total:** 15/89 checked. Physical-effect and semantic-equivalence review remains open.
