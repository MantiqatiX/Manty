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

## Batch 2 — source files 16–30 of 89

| Source migration | Characters | MD5 | Exact metadata pair in live ledger |
|---|---:|---|---|
| `20261010030000_rc441_platform_admin_scope_hardening.sql` | 11534 | `65f6603d3bd07fef53972f41ae6b066b` | No |
| `20261010060000_rc446_mantigo_open_ride_privacy_boundary.sql` | 1880 | `3440fab51952ece2421af391652af377` | No |
| `20261010120000_rc442_approval_action_audit_atomicity.sql` | 4214 | `0416ef76296563699610f3947b53b44d` | No |
| `20261010140000_rc444_crm_business_scope_rls.sql` | 2113 | `4e6bb27432e49695194c7bb8bef5d3cc` | No |
| `20261010150000_rc447_matrimony_profile_privacy_boundary.sql` | 4990 | `ab611525b2eb397249ed62bb1dc1e804` | No |
| `20261010161000_rc448_matrimony_request_lifecycle_authority.sql` | 11437 | `67d0a59af035204f425eeb7a92457d6e` | No |
| `20261010170000_rc449_mantigo_platform_admin_scope_hardening.sql` | 11533 | `b819e1635120e47fbb3aa7f612059379` | No |
| `20261010175000_rc449a_financial_journal_schema_prerequisites.sql` | 6749 | `6c8abcb3da11065bbcf60f43530327cb` | No |
| `20261010180000_rc450_financial_journal_service_role_boundary.sql` | 9483 | `c9d074edd41a416477efc84f08265864` | No |
| `20261010200000_rc451_targeted_ads_empty_search_path.sql` | 590 | `5e42722bc8ac9a1d088c011f204eabe4` | No |
| `20261010210000_rc452_marketing_crm_tenant_scope.sql` | 6770 | `427a4a717c7e64bcdf6cfb0a96e26ff6` | No |
| `20261010220000_rc453_marketing_campaign_backend.sql` | 25531 | `9bb865e860b9676b72fea02b47bd5f5e` | No |
| `20261011010000_rc456_smm_service_role_access_boundary.sql` | 874 | `48e2936a0e2d5aa9368557d13443a134` | No |
| `20261014230000_rc525_digital_page_product_platform_admin_scope.sql` | 1470 | `c88e031cc372ef5c7843d205fc4a8fa3` | No |
| `20261023020000_rc102_provider_services_owner_write_grants.sql` | 465 | `6bc3a88041b930fc7bc41dacb18ca968` | No |

**Batch result:** 15/15 source files retrieved; 0 candidate exact statement metadata matches; 0 source fetch failures. **Cumulative:** 30/89 checked. Candidate aliases require exact stored-statement comparison before disposition.

## Batch 3 — source files 31–45 of 89

| Source migration | Characters | MD5 | Exact metadata pair in live ledger |
|---|---:|---|---|
| `20261023030000_rc103_order_status_branch_scope.sql` | 3767 | `47d38d457bb9cf9ffd310ed1167041ef` | No |
| `20261023040000_rc104_order_idempotency_scope.sql` | 7854 | `a126a2eb1c50525d5558e6bafef36f5b` | No |
| `20261023050000_rc105_order_create_service_role_identity.sql` | 8230 | `0fc72819e00fcd4b8573f581287b9eae` | No |
| `20261023060000_rc106_order_status_service_role_identity.sql` | 4300 | `671b35647acdc96166c74cf62ff800a7` | No |
| `20261027030000_rc113_super_admin_control_center_foundation.sql` | 12822 | `aeefc0e28a272d6152da15e757446b7f` | No |
| `20261027040000_rc114_business_employee_hiring_system.sql` | 13445 | `5e5715a5b364cadc56a8ef8dee7e4581` | No |
| `20261027050000_rc115_control_center_integration.sql` | 22918 | `16f45cb718f440508d1b81b91b6aeb5f` | No |
| `20261027060000_rc116_business_subscriber_admin.sql` | 7113 | `be38f59aaec47813f13cfa61ee7a2f94` | No |
| `20261027070000_rc117_default_images_and_activity_admin.sql` | 17427 | `955b8b8d54371937939c4b99bb46e9a1` | No |
| `20261027090000_rc113_user_membership_business_scope_idempotency.sql` | 445 | `2e7f1f128b0c10301fa7323f2a301056` | No |
| `20261027093000_add_qadam_alsaad_homewares_store.sql` | 6417 | `9e55502e85852a422f9337ac7114f1af` | No |
| `20261031100000_rc463_trigger_only_security_definer_acl.sql` | 4517 | `00b07796a5331528d4be4f4cf05c1043` | No |
| `20261113214500_rc464_platform_admin_live_registry_hardening.sql` | 17378 | `8cfde3b2634e729abc051f7d8bec6201` | No |
| `20261113220000_rc464b_orders_select_policy_preflight.sql` | 3233 | `8eefd726a22b13200025e9bf7a8b2fbb` | No |
| `20261114010000_rc465_orders_read_scope_hardening.sql` | 9573 | `9ba655c09f30c88e2aa0790c47d60952` | No |

**Batch result:** 15/15 source files retrieved; 0 candidate exact statement metadata matches; 0 source fetch failures. **Cumulative:** 45/89 checked.

## Batch 4 — source files 46–60 of 89

| Source migration | Characters | MD5 | Exact metadata pair in live ledger |
|---|---:|---|---|
| `20261114020000_rc466_business_branch_read_scope_hardening.sql` | 25474 | `3a2fde52beed6f40ecc5bd72c0f416a8` | No |
| `20261115010000_rc467_commission_scope_hardening.sql` | 27831 | `9e9120156c2eb5d5d10feeee71577cf8` | No |
| `20261115030000_rc468_digital_page_payment_claim_hardening.sql` | 6630 | `4a34349782be9f41bc86362e74532751` | No |
| `20261117010000_rc469_shared_platform_admin_caller_search_path.sql` | 3881 | `1df13ddb8a6f76b740dae5c84fab6e23` | No |
| `20261117020000_rc470_digital_page_webhook_forward_repair.sql` | 10566 | `7b9b2d8ae8660f96d3c43f9ab71cb138` | No |
| `20261117190000_rc471_mantigo_platform_admin_forward_hardening.sql` | 15241 | `c63b921df381ff9527303b2c1403ea2a` | No |
| `20261118010000_rc472_directory_claim_review_atomicity.sql` | 8719 | `9289599aea6bb3a795690b2de1099511` | No |
| `20261118020000_rc473_directory_listing_contact_consent.sql` | 1802 | `c226254bc442b6f9aa761dd7ff10d4fb` | No |
| `20261118030000_rc474_payment_intent_business_branch_scope.sql` | 8517 | `b748e33311b23e2ec539654f7c17c113` | No |
| `20261118040000_rc475_paymob_atomic_webhook_forward_repair.sql` | 40334 | `bebc8e5f752dd2434226c0139859352c` | No |
| `20261118050000_rc476_mantigo_captain_earnings_live_ledger_columns.sql` | 4020 | `28e61c8dcd55947de8f6c20e46c47044` | No |
| `20261118060000_rc477_mantigo_customer_bid_contact_privacy.sql` | 3037 | `f4ec64d147f5e8b88fe4c7458e901296` | No |
| `20261118070000_rc478_mantigo_open_ride_privacy_forward_repair.sql` | 4076 | `a5084d910634b6ce0bf569c5caca0f47` | No |
| `20261118190000_rc479_revoke_anon_provider_profile_base_read.sql` | 316 | `c13ff1eeee0af25fe23393da589f2d14` | No |
| `20261118210000_rc480_digital_pages_anon_column_boundary.sql` | 470 | `b9ae243e0537047fba3b437dfbe320e2` | No |

**Batch result:** 15/15 source files retrieved; 0 candidate exact statement metadata matches; 0 source fetch failures. **Cumulative:** 60/89 checked.

## Batch 5 — source files 61–75 of 89

| Source migration | Characters | MD5 | Exact metadata pair in live ledger |
|---|---:|---|---|
| `20261118220000_rc481_legal_edge_service_role_column_grants.sql` | 2339 | `75c675b346487328040a1a6a7d814238` | No |
| `20261119020000_rc482_legal_platform_admin_registry_guard.sql` | 1641 | `c05a7833c16abb62521d1eed7ecad2b1` | No |
| `20261119030000_rc483_atomic_legal_cms_create_audit.sql` | 5862 | `95961f86f25c2d0ec1eb6e4dc2886756` | No |
| `20261119040000_rc484_registry_backed_is_platform_admin.sql` | 4245 | `184d1cf47d83ecc63ad58170552b81ba` | No |
| `20261120193000_rc479_restrict_anonymous_auth_provider_profile_select.sql` | 537 | `0aba4da5af085af13b9423bcf1a5744b` | No |
| `20261120200000_rc485_catalog_rpc_registry_root.sql` | 33408 | `8baa08fef67f4ffda4d12ccb04f4ec64` | No |
| `20261120210000_rc486_catalog_price_version_serialization.sql` | 4051 | `820c78db32f2ce25ea2270fd8145d4a2` | No |
| `20261120220000_rc487_remove_smm_first_user_admin_bootstrap.sql` | 1352 | `41da0e3476c89c6262930f08c1400ccf` | No |
| `20261120230000_rc488_storage_anonymous_auth_write_guard.sql` | 2110 | `76f98dbf2ba7aceb4a50a340f5b85b86` | No |
| `20261120240000_rc489_financial_anonymous_auth_read_guard.sql` | 6778 | `807ae8b77a790566e640a51adf741f84` | No |
| `20261120250000_rc490_medical_anonymous_auth_read_guard.sql` | 1280 | `5fb44b2980e6eb614de0cf9a5254af3a` | No |
| `20261120260000_rc491_support_anonymous_auth_boundary.sql` | 1405 | `094cd345da14cc68845b43cf1dfc67d7` | No |
| `20261120270000_rc492_indrive_anonymous_auth_write_guard.sql` | 3578 | `412e61b0ba9615d8abf6f69866b88ee0` | No |
| `20261120280000_rc493_private_crm_notification_read_guards.sql` | 2010 | `f62f17a9a12636e7d09da40b3a234d7a` | No |
| `20261120290000_rc494_settlement_financial_atomic_registry_scope_hardening.sql` | 28166 | `d33c74d3f917dfd92c0441324223ab5b` | No |

**Batch result:** 15/15 source files retrieved; 0 candidate exact statement metadata matches; 0 source fetch failures. **Cumulative:** 75/89 checked.

## Batch 6 — source files 76–89 of 89

| Source migration | Characters | MD5 | Exact metadata pair in live ledger |
|---|---:|---|---|
| `20261121020000_rc495_storage_filename_regex_forward_repair.sql` | 5158 | `80a7b3df595cdf6d434b4863c9c8d69a` | No |
| `20261121030000_rc496_mantigo_bid_accept_state_invariant.sql` | 20353 | `f714e112c3cc5ceca0f65177dfa04f33` | No |
| `20261123010000_rc921_medical_appointment_provider_state_machine.sql` | 4210 | `9d3694ec0a42ca013c7418fe75f76237` | No |
| `20261123221950_rc922_medical_appointment_tenant_wide_provider_scope.sql` | 4342 | `e38592fbf3306c9c3e3c10bf074d0e02` | No |
| `20261124121348_rc923_catalog_rpc_anonymous_auth_guard.sql` | 17992 | `21ffaa053c8dd2abe91993c9cc2be22e` | No |
| `20261124140000_rc924_agreement_participant_read_scope.sql` | 2778 | `7d2e9e085d7c6b6542e9f8a5710e4075` | No |
| `20261124150000_rc925_catalog_rpc_missing_anonymous_claim_guard.sql` | 39136 | `db5d62d0a600bbe8c7e542b0dd23805c` | No |
| `20261125110000_rc926_provider_profile_confirmed_identity_strict_guard.sql` | 1727 | `29ab48a0ced242ef5355abb6f4e432e8` | No |
| `20261125120000_rc927_digital_page_authenticated_identity_scope.sql` | 9543 | `e2dc0e840940d581c6a7503d134fb1e6` | No |
| `20261126010000_rc928_catalog_profile_promotional_gallery_atomic_write.sql` | 9099 | `6f81892d625fee351abee9334dad9f38` | **Exact byte-for-byte alias confirmed** at `20261130214332` (`rc928_catalog_profile_promotional_gallery_atomic_write`) |
| `20261126020000_preserve_marketing_service_image_provenance.sql` | 674 | `05bdd09f4ff68c91f946d6e6c13a8322` | No |
| `20261126030000_rc929_orders_confirmed_auth_claim_guard.sql` | 4262 | `06e82fbc0b7c89ae95924908e75f7eaa` | **Exact byte-for-byte alias confirmed** at `20261130214439` (`rc929_orders_confirmed_auth_claim_guard`) |
| `20261127010000_rc930_serialize_job_deactivation_and_application.sql` | 2816 | `1515954754ee5f26a8fbe9819ab3f1a1` | No |
| `20261127235334_rc932_mantigo_open_ride_explicit_confirmed_auth.sql` | 4355 | `afcb935c088bc769ad14ed2354205e7c` | No |

**Batch result:** 14/14 source files retrieved; 2 candidate exact statement metadata matches; 0 source fetch failures. **Cumulative:** 89/89 checked. The two candidates were then compared against the complete Production `statements[1]` values and both returned exact byte-for-byte equality.

## Completed physical statement crosswalk — 2026-12-03

- Required source files checked: **89/89**. Source fetch failures: **0**.
- Exact version-ID intersection for the 91-version current source contract remains **2/91** (the two Dec-3 helper migrations).
- Of the 89 missing exact source IDs, **2 exact statement aliases are confirmed byte-for-byte**:
  - RC928 source `20261126010000` is exactly equal to the single live statement at `20261130214332` (`rc928_catalog_profile_promotional_gallery_atomic_write`), 9,099 characters, MD5 `6f81892d625fee351abee9334dad9f38`.
  - RC929 source `20261126030000` is exactly equal to the single live statement at `20261130214439` (`rc929_orders_confirmed_auth_claim_guard`), 4,262 characters, MD5 `06e82fbc0b7c89ae95924908e75f7eaa`.
- The other **87/89** missing-ID source files had no exact statement character-count + MD5 pair in the 328-row live ledger metadata snapshot. This does not prove their physical effects are absent; semantic equivalence, partial application and forward repairs still require object-by-object review.
- Total known source aliases: **5 confirmed** (three prior aliases plus RC928 and RC929). Formal ledger-history repairs remain **0/5**. No existing ledger version was rewritten, no synthetic row was added, and no alias migration was replayed.
- **Disposition:** keep the release gate BLOCKED. Physical effect verification is partly improved, but the 87 unmatched source statements and the current 79-object/payment/Edge/backup gates remain unresolved.

