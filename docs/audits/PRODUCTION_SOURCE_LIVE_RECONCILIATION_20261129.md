# Production source-to-live reconciliation — 2026-11-29

## Scope and decision

Read-only comparison of current repository source, the live Production Supabase database, and deployed Edge entrypoints. This is an evidence checkpoint, not a release approval.

- Repository: `islamnagy2022-eng/MantiqatiX`
- Current `main`: `28a039da55a88b605b3762132a279bab36f6b01e` (cover-sizing commit; current application runtime baseline).
- Production Supabase: `MANTIQATIX FINAL` / `moyhiluyhjsujhwlyeuu`, `ACTIVE_HEALTHY`, PostgreSQL `17.6.1.155`.
- Result: `FULL_PLATFORM_GATE=BLOCKED / NOT CERTIFIED`.
- No Production SQL writes, migrations, migration-history repairs, Auth changes, grants, RLS changes, Storage changes, Edge deployments, payments, settlements, or business/customer data mutations were performed.

## Migration ledger identity

A fresh Supabase migration inventory and an independent read-only catalog query agree:

- Live ledger rows: **315**.
- Latest ledger version: `20261128075604`.
- Latest ledger name: `resume_catalog_media_cleanup_after_safe_retention`.
- Canonical required source migration versions: **89**.
- Exact source-version identifiers found in the live ledger: **0/89**.

The 0/89 result is an identity discrepancy. It does **not** prove that all 89 physical effects are absent. Do not replay the 89 migrations blindly, synthesize history rows, or run a bulk `db push`.

### Confirmed media migration aliases

The separate 2026-11-29 media audit verified five source-to-ledger aliases by exact SQL text comparison. Each source SQL statement matched the stored ledger statement byte-for-byte (same character count and MD5, equality predicate true):

| Source version | Live ledger version | Live ledger name |
|---|---|---|
| `20261128070000` | `20261128070726` | `mnty_catalog_media_library_retention` |
| `20261128071000` | `20261128070924` | `optimize_catalog_media_reference_scan` |
| `20261128072000` | `20261128071208` | `include_all_text_catalog_media_references` |
| `20261128080000` | `20261128075601` | `start_media_retention_on_unreferenced_date` |
| `20261128081000` | `20261128075604` | `resume_catalog_media_cleanup_after_safe_retention` |

These five aliases require no history repair or replay. Their prior evidence is preserved in `docs/audits/PRODUCTION_MEDIA_RETENTION_RECHECK_20261129.md`. The other documented aliases and every remaining release migration still require their own physical-effect/statement/source-blob disposition.

## Critical platform-root authorization

Live database metadata and function definitions were read directly:

- `public.is_platform_admin()` is SECURITY INVOKER with `search_path=public`. Its current body grants global true when the caller has any ACTIVE `ADMIN` or `SUPER_ADMIN` row in `public.user_memberships`; it does not consult `private.platform_admins`.
- `public.mnty_can_platform_admin()` is SECURITY DEFINER with `search_path=public, pg_temp`. Its body delegates to `public.mnty_can('admin',NULL,NULL,NULL)`.
- `private.platform_admins` has RLS enabled, but FORCE RLS is **off**.
- **62** policies reference the two generic global-admin helpers across **27** tables.

This is an authorization design gap requiring the coordinated registry-backed migration/policy/caller release chain. Do not fix it with a direct Production grant, ad hoc function replacement, or isolated Edge deployment.

## Required live-object inventory

A read-only exact-contract probe covered the 79 objects exported by `scripts/production/live-reconciliation-contract.mjs`:

- **37/79** required objects/signatures were present.
- **42/79** were absent or did not match the exact required contract.

The 42 non-passing entries are preserved below. They represent 42 entries across the three contract groups but only **36 unique object/signature names**, because six payment RPC signatures intentionally appear in both Core and Payment. Exact function-signature mismatches are counted as non-passing even when a similarly named overload exists. The probe is evidence for further object-by-object reconciliation; it is not a license to apply the related migrations out of order.

```text
public.businesses.mnty_business_default_images
public.catalog_items.mnty_catalog_item_default_image
public.claim_subscription_provider_intent_creation_backend
public.claim_subscription_provider_intent_creation_backend(uuid,uuid)
public.create_purchase_order_with_lines_backend
public.create_subscription_payment_intent_claimable_backend
public.create_subscription_payment_intent_claimable_backend(uuid,text,text,text,text,uuid)
public.erp_purchase_order_lines
public.erp_purchase_order_lines_scope_idx
public.erp_purchase_orders_business_order_number_uidx
public.finalize_digital_page_payment_intent_backend(uuid,uuid,text,text,text)
public.journal_entries_tenant_entry_number_uidx
public.journal_entry_lines_entry_line_uidx
public.mantigo_payment_provider_events
public.marketing_services.image_source
public.marketing_services.image_url
public.marketing_services.mnty_marketing_service_default_image
public.mnty_default_business_images_trigger
public.mnty_default_catalog_item_image_trigger
public.mnty_default_image_url
public.mnty_default_marketing_service_image_trigger
public.post_financial_journal_atomic_backend
public.process_verified_mantigo_payment_backend
public.process_verified_mantigo_payment_backend(text,text,text,boolean,numeric,text,text,jsonb)
public.process_verified_provider_payment_failure
public.process_verified_provider_payment_failure(text,text,text,text,text,text,boolean,numeric,text,text,text,jsonb)
public.process_verified_subscription_payment_backend
public.process_verified_subscription_payment_backend(text,text,uuid,text,numeric,text,text,boolean,jsonb)
public.process_verified_subscription_payment_failure
public.process_verified_subscription_payment_failure(text,text,uuid,text,numeric,text,text,boolean,jsonb)
public.receive_purchase_stock_atomic_backend
public.receive_purchase_stock_with_order_line_backend
public.review_directory_listing_claim_atomic(uuid,text,uuid,text,uuid,boolean,boolean)
public.set_purchase_order_lines_backend
public.smm_wallet_transactions_reference_type_uidx
public.subscription_payment_intents.client_secret_ciphertext
public.subscription_payment_intents.client_secret_iv
public.subscription_payment_intents.client_secret_key_version
public.subscription_payment_intents.provider_creation_claimed_at
public.subscription_payment_intents.provider_creation_state
public.uq_payment_intents_one_active_per_order
public.ux_user_memberships_user_business_branch_nullsafe
```

One confirmed signature discrepancy: the live `public.finalize_digital_page_payment_intent_backend` is present with four arguments (`uuid, uuid, text, text`), while the required source contract expects five (`uuid, uuid, text, text, text`). A same-name RPC is not equivalent to the required contract.

## Critical Edge entrypoint parity

The 11 required Edge entrypoints were compared against current `main` by exact `index.ts` content. This was an entrypoint comparison only; it did not claim shared-module, secret, runtime, or end-to-end parity.

| Edge Function | Live version | Exact entrypoint match |
|---|---:|---|
| `api` | 17 | PASS |
| `order-create` | 8 | DIFFERENT |
| `order-status-update` | 4 | PASS |
| `payment-intent` | 8 | DIFFERENT |
| `payment-webhook` | 3 | PASS |
| `paymob-webhook` | 10 | DIFFERENT |
| `digital-page-payment-intent` | 5 | DIFFERENT |
| `subscription-payment-intent` | 4 | DIFFERENT |
| `financial-journal` | 3 | DIFFERENT |
| `smm-gateway` | 13 | PASS |
| `directory-listings` | 18 | DIFFERENT — intentionally fail-closed in the live runtime |

Four of eleven entrypoints match exactly. Six critical payment/order/journal entrypoints differ from current `main`; `directory-listings` remains intentionally fail-closed and must not be replaced until the contact-consent/schema/Edge release is reviewed as a unit. Exact text difference does not by itself prove the direction or severity of each functional difference. Do not deploy any of these Edge bundles individually.

## Separate DEMO control-center status

The isolated DEMO control-center work remains independent from Production:

- PR #1216 is still Draft and unmerged; exact-head CI passed after the role-fixture correction, including PostgreSQL 17 forward replay and browser validation.
- DEMO migration ledger still lacks `20261128112652`, although the ACL effect is already present. The documented interactive Supabase CLI history-only repair remains an authorized operator action against DEMO only.
- The protected DEMO `private.platform_admins` registry has zero identities. Current DEMO Auth inventory has one user, with no confirmed email. Do not promote it or any other identity without the owner's approval of the exact confirmed DEMO Auth account.
- Keep `ACTIVITY_MODULE_ADMIN_WRITE_ENABLED=false` until the history repair, approved identity, and authenticated save/read/reset + audit acceptance test are complete.

## Next dependency-ordered work

1. Continue source-to-live reconciliation for the 42 non-passing objects: inspect physical effect, exact signatures, table columns, index definitions, RLS and effective ACLs; map each to the correct source migration or confirmed alias.
2. Reconcile the 89 canonical release migration identifiers with physical effects and the existing documented aliases. Keep the manifest `BLOCKED`; do not change release counts or mark the live contract VERIFIED.
3. Complete the coordinated platform-root authorization review, including tenant-local semantics of the 62 affected policies and every SECURITY DEFINER caller.
4. Review the six critical Edge entrypoint differences together with their exact DB/RPC/ACL/RLS dependencies. Keep `directory-listings` fail-closed until contact-consent dependencies are certified.
5. Keep owner-controlled Production backup/restore, Auth/Vault recovery, measured RPO/RTO, and payment/finance sandbox E2E as separate release blockers.
6. Finish the DEMO-only history repair and owner-approved identity process before enabling DEMO Super Admin writes.

## Evidence method

- Supabase MCP: project identity, live migration inventory, read-only catalog SQL, Edge function inventory and deployed entrypoint fetches.
- GitHub: current `main`, canonical live-reconciliation contract arrays, exact source entrypoint files and current production audit records.
- All SQL in this checkpoint was SELECT/catalog inspection. No database mutation was executed.


## Additional caller-to-RPC authorization read-back — financial journal and payment

A second read-only comparison traced current-main Edge RPC calls against live Production function signatures and effective EXECUTE ACLs:

- Current-main `financial-journal/index.ts` validates the bearer token, then calls `admin.rpc("post_financial_journal_backend", ...)` using its service-role client. The live database has `public.post_financial_journal_backend(uuid,jsonb,jsonb)`, SECURITY DEFINER, owner `postgres`, `search_path=public`, but `service_role EXECUTE=false`. Therefore the current-main caller/RPC authorization contract is not satisfied by Production metadata.
- The deployed Production `financial-journal` v3 calls `admin.rpc("post_financial_journal", ...)` using the service-role client. The live `public.post_financial_journal(jsonb,jsonb)` is SECURITY DEFINER / `search_path=public`, but its effective `service_role EXECUTE` is also false. No function was invoked to test this; the finding is based on catalog privilege metadata and the deployed caller source.
- The canonical 79-object release inventory also requires `public.post_financial_journal_atomic_backend`, which was not found. Treat the current-main RPC, deployed legacy RPC, atomic target RPC and their grants as a coordinated DB/Edge dependency; do not solve this by adding an unreviewed grant or deploying one function alone.
- Current-main `subscription-payment-intent` calls `create_subscription_payment_intent_claimable_backend` and `claim_subscription_provider_intent_creation_backend`; neither required RPC was found in Production. The live deployed v4 instead calls legacy `create_subscription_payment_intent_backend` (SECURITY DEFINER, service-role EXECUTE true).
- Current-main `paymob-webhook` calls the newer `process_verified_subscription_payment_backend`, `process_verified_subscription_payment_failure`, `process_verified_mantigo_payment_backend`, and `process_verified_provider_payment_failure` contracts. Those exact backend RPCs were not found. The deployed v10 calls legacy `process_verified_subscription_payment`, `process_verified_digital_page_payment_backend`, and `process_verified_provider_payment`; the corresponding legacy subscription/digital/provider handlers exist and are service-role executable.
- Both current-main and deployed `digital-page-payment-intent` call the finalize RPC, but the required current signature is five arguments while Production exposes only the four-argument overload. This is a concrete RPC schema mismatch even though the function name exists.
- Current-main and deployed `order-create` and `payment-intent` both use the same primary RPC names (`create_order_backend` and `create_payment_intent_backend` respectively). This limited name comparison is not a full parameter/transaction acceptance test.

These findings identify caller/ACL/signature incompatibilities; they do not authorize live mutations. The intended repair remains the reviewed, chronological database + Edge release, followed by positive and negative runtime tests.


## Financial journal — exact RC449A → RC450 physical preflight

A fresh read-only column/index/function/trigger catalog probe was run after reviewing the actual source migrations `20261010175000_rc449a_financial_journal_schema_prerequisites.sql` and `20261010180000_rc450_financial_journal_service_role_boundary.sql`.

### RC449A base prerequisites

All required base tables and columns checked by the RC449A preflight are present:
- `journal_entries`: `id`, `tenant_id`, `status`, `created_at`.
- `journal_entry_lines`: `journal_entry_id`, `debit`, `credit`.
- `general_ledger`: `running_balance`, `posted_at`.

### RC449A schema effects not present

The following forward-added columns are absent from Production:
- `journal_entries.entry_number`
- `journal_entries.total_debit`
- `journal_entries.total_credit`
- `journal_entries.posted_at`
- `journal_entries.updated_at`
- `journal_entries.reversed_by_entry_id`
- `journal_entry_lines.line_number`

The live `journal_entries`, `journal_entry_lines`, and `general_ledger` tables currently expose only their older primary and lookup indexes in the inspected set; the RC449A `general_ledger_running_balance_lookup_idx` was not present.

### RC450 function, trigger and ACL effects not present

- Live `public.post_financial_journal_backend(uuid,jsonb,jsonb)` exists, is SECURITY DEFINER, has `search_path=public`, and `service_role EXECUTE=false`. The RC450 source replaces it with the actor-bound implementation, `search_path=public, pg_temp`, verifies the supplied actor's financial membership, and grants EXECUTE to `service_role` only (revoking it from public/anon/authenticated).
- Live `public.post_financial_journal(jsonb,jsonb)` is also SECURITY DEFINER / `search_path=public` with `service_role EXECUTE=false`; this is the legacy v3 caller contract and must not be made callable as a workaround.
- The `journal_entries.trg_post_journal_to_gl` trigger is **present and enabled** (`tgenabled='O'`). However, its live trigger function is the older implementation: it uses `search_path=public`, does not lock by tenant/account, reads the latest balance without a tenant predicate, and references `journal_entry_lines.line_number` and `journal_entries.posted_at`, both of which are currently absent. A journal transition to `POSTED` may therefore fail at runtime; no journal operation was invoked to test this. RC450 must replace the old function body with its serialized, tenant-scoped implementation and preserve/recreate the trigger idempotently.

### Correct release interpretation

1. RC449A (`20261010175000`) must run before RC450 (`20261010180000`). It backfills and constrains existing journal header/line rows; its source preflight is met by the older base tables, but its schema effects are not yet present.
2. RC450 must follow RC449A. It replaces the old trigger-function body with the tenant/account serialized implementation, preserves/recreates the trigger idempotently, replaces the actor-bound backend function, and installs its service-role-only EXECUTE contract.
3. The 79-object probe's missing `post_financial_journal_atomic_backend` comes from RC436 (`20261009220000`). That is a distinct earlier candidate function and **not** a substitute for the documented RC449A → RC450 Production journal schema/service-role boundary path.
4. Do not grant EXECUTE manually to either legacy journal function, do not deploy the financial-journal Edge function alone, and do not apply these migrations to Production as an isolated repair. The full required chronological database + Edge dependency sequence, backup/restore and sandbox journal acceptance tests remain mandatory.

This additional probe was catalog-only. No journal rows, payment data or business data were read or modified; no function was invoked, grant changed, trigger created, migration applied or Edge function deployed.


## Source mapping for the 36 unique non-passing object contracts

The existing exact 79-object crosswalk `docs/audits/PRODUCTION_REQUIRED_79_OBJECT_READBACK_20261128.md` maps the non-passing contract groups to these candidate source migrations:

| Source migration | Non-passing contract effects identified | Release note |
|---|---|---|
| `20261009120000_rc425_atomic_mantigo_paymob_payment.sql` | `mantigo_payment_provider_events`; `process_verified_mantigo_payment_backend(...)` | Payment event idempotency and MantiGO atomic processor. |
| `20261009130000_rc426_digital_page_provider_order_binding.sql` | Five-argument `finalize_digital_page_payment_intent_backend(uuid,uuid,text,text,text)` | Four-argument legacy overload is not equivalent. |
| `20261009140000_rc427_one_active_payment_intent_per_order.sql` | `uq_payment_intents_one_active_per_order` | One active intent invariant. |
| `20261009150000_rc428_atomic_provider_failure_webhook.sql` | `process_verified_provider_payment_failure(...)` | Atomic provider failure processor. |
| `20261009160000_rc429_atomic_subscription_failure_webhook.sql` | `process_verified_subscription_payment_failure(...)` | Atomic subscription failure processor. |
| `20261009170000_rc430_atomic_subscription_success_webhook.sql` | `process_verified_subscription_payment_backend(...)` | Atomic subscription success processor. |
| `20261009190000_rc432_smm_wallet_transaction_idempotency.sql` | `smm_wallet_transactions_reference_type_uidx` | SMM wallet idempotency. |
| `20261009200000_rc434_atomic_erp_purchase_receiving.sql` | `receive_purchase_stock_atomic_backend` | Generic atomic receipt; does not provide line-aware purchasing. |
| `20261009210000_rc435_subscription_provider_intent_claim.sql` | Subscription claimable-create/claim RPCs and `provider_creation_state` / `provider_creation_claimed_at` | Must be reviewed together with encrypted secret recovery and webhook binding. |
| `20261009220000_rc436_atomic_financial_journal.sql` | Journal unique indexes and `post_financial_journal_atomic_backend` candidate | This is not the canonical Production RC449A → RC450 service-role journal boundary. Do not substitute or cherry-pick. |
| `20261009230000_rc437_purchase_order_lines_receiving_limits.sql` | `erp_purchase_order_lines`, scoped/unique indexes, line-aware receipt and line-set RPCs | Requires ordered receiving schema before RC438. |
| `20261009240000_rc438_purchase_order_creation_with_lines.sql` | `create_purchase_order_with_lines_backend` | Depends on RC437 line schema and receiving contract. |
| `20261010010000_rc439_encrypted_checkout_recovery.sql` | `client_secret_ciphertext`, `client_secret_iv`, `client_secret_key_version` | Encrypted checkout-secret persistence and recovery; keep encryption key lifecycle coordinated. |
| `20261027070000_rc117_default_images_and_activity_admin.sql` | Default image function, marketing-service image columns, and business/catalog/marketing-service default-image triggers | The later provenance repair does not create the base schema. |
| `20261118010000_rc472_directory_claim_review_atomicity.sql` | Atomic directory claim review RPC and null-safe user/business/branch unique index forward repair | RC472 carries the index repair itself; RC473 consent is a separate required boundary. |

The migration map identifies source candidates, not permission to deploy them independently. The full chronological chain, physical prerequisites, exact signatures, effective ACL/RLS, Edge caller parity, and positive/negative integration behavior remain required. Production remains read-only until the coordinated release is approved.


## Platform-root policy blast radius — exact helper split

The follow-up read-only `pg_policies` query separated the 62 policy references by helper:

- **57 policies / 24 tables** call the legacy membership-derived `public.is_platform_admin()` helper.
- **5 policies / 3 tables** call `public.mnty_can_platform_admin()`.
- Combined scope: **62 policies / 27 tables**.

Tables using the legacy `is_platform_admin()` helper:

```text
public.education_requests
public.fashion_orders
public.fashion_products
public.fashion_tailor_services
public.indrive_bids
public.indrive_requests
public.job_applications
public.jobs
public.mantigo_bids
public.mantigo_ride_ratings
public.mantigo_rides
public.matrimony_contact_unlocks
public.matrimony_profiles
public.matrimony_requests
public.platform_feature_flags
public.restaurant_inventory
public.restaurant_menu_items
public.restaurant_orders
public.restaurant_tables
public.school_profiles
public.teacher_profiles
public.used_item_ads
public.used_item_category_fees
storage.objects
```

Tables using `mnty_can_platform_admin()`:

```text
public.digital_pages
public.mantigo_financial_config
public.mantigo_rate_limit_config
```

This split matters for the coordinated RC464/RC471/RC484/RC485 root-authority chain: replacing a globally referenced helper changes authorization outcomes across all listed policies, not only the Super Admin screen. Review each policy's other ownership/tenant predicates, command type, and role target before release. In particular, retain the `storage.objects` policy in the explicit dependency review; do not infer it is covered by public-schema-only checks. No policy, function or grant was changed during this read-back.


## Exact legacy authorization helper behavior — cross-tenant scope implications

A final read-only `pg_get_functiondef` inspection confirmed the implementation behind the five `mnty_can_platform_admin()` policy references:

- `mnty_active_membership(p_tenant_id,p_business_id,p_branch_id)` filters by tenant/business/branch only when those parameters are non-NULL. With all three NULL, it returns the caller's active membership rows across all tenants/businesses/branches.
- `mnty_can(p_permission,p_tenant_id,p_business_id,p_branch_id)` grants the `admin` permission for an active `OWNER` or `ADMIN` role through its role allowlist, without needing an explicit registry row.
- `mnty_can_platform_admin()` invokes exactly `mnty_can('admin',NULL,NULL,NULL)`. It does not read `private.platform_admins`.

Therefore the live `mnty_can_platform_admin()` helper can evaluate true for an ordinary tenant-scoped active `OWNER` or `ADMIN` membership even when that membership is unrelated to the target digital page or platform configuration row. Its five current policies are:

| Table | Policy | Command | Legacy risk |
|---|---|---|---|
| `public.digital_pages` | `digital_pages_admin_manage` | ALL | Unscoped tenant ADMIN/OWNER can enter the platform-admin bypass for all digital pages. |
| `public.mantigo_financial_config` | `mantigo_financial_config_admin_select` | SELECT | Unscoped tenant ADMIN/OWNER can read platform-wide financial config. |
| `public.mantigo_financial_config` | `mantigo_financial_config_admin_update` | UPDATE | Unscoped tenant ADMIN/OWNER can update platform-wide financial config. |
| `public.mantigo_rate_limit_config` | `mantigo_rate_limit_config_admin_select` | SELECT | Unscoped tenant ADMIN/OWNER can read platform-wide rate-limit config. |
| `public.mantigo_rate_limit_config` | `mantigo_rate_limit_config_admin_update` | UPDATE | Unscoped tenant ADMIN/OWNER can update platform-wide rate-limit config. |

Separately, `is_platform_admin()` itself simply tests whether the caller has any ACTIVE `ADMIN` or `SUPER_ADMIN` membership, also without binding that membership to the target row. Example policies include `platform_feature_flags_write_admin` (ALL using only the helper), the `education_requests_select/update` admin branch, and the `storage.objects.mantiqatix_media_maintenance_provider_read` admin branch. In the storage case, a caller passing the global helper can satisfy the administrative branch when reading an attachment linked to a different user's maintenance request, subject to the policy's other bucket/path/attachment checks.

These are concrete P0 authorization findings. The coordinated registry-backed root chain must change the root helper contract while preserving each tenant/business/owner clause, and must test both a real/synthetic tenant admin in tenant A being denied a tenant-B/platform operation and a registry-approved platform root being allowed. Do not solve this by editing individual production policies, adding broad grants, or merely swapping function bodies outside the coordinated release. This was a function/policy metadata read only; no authorization function was invoked as an application user and no policy was changed.


## Canonical platform-root remediation chain and source-side safeguards

The current source already contains a coordinated, forward-only repair chain; the live Production helper definitions and policy references observed above show that it has not been applied there:

1. **RC464 — `20261113214500_rc464_platform_admin_live_registry_hardening.sql`**: preflights the protected registry, its owner/BYPASSRLS contract, the four global MantiGO SECURITY DEFINER RPCs and four additional helper-dependent callers; enforces FORCE RLS; replaces `mnty_can_platform_admin()` with a SECURITY DEFINER `private.platform_admins.user_id = auth.uid()` lookup and an empty search_path; then replaces the four global MantiGO RPC bodies.
2. **RC471 — `20261117190000_rc471_mantigo_platform_admin_forward_hardening.sql`**: follow-forward hardening for the additional MantiGO dashboard/report/settlement/expiry callers; preflights the exact signatures and required ledger/audit/notification columns.
3. **RC484 — `20261119040000_rc484_registry_backed_is_platform_admin.sql`**: enforces FORCE RLS and replaces `is_platform_admin()` with a SECURITY DEFINER lookup of the protected registry, empty search_path and authenticated-only EXECUTE. Its preflight confirms the audited 57-policy/24-table dependency count.
4. **RC485 — `20261120200000_rc485_catalog_rpc_registry_root.sql`**: updates seven catalog RPCs to use registry-backed root authority while preserving tenant-local owner/admin/manager/business/branch checks; must follow RC484.

The chronological database replay and isolated PostgreSQL behavioral tests in source CI are necessary but not sufficient for a Production rollout. The live preconditions, exact migration IDs/aliases, all dependent Edge callers, owner-controlled backup/restore and post-release negative/positive acceptance checks must pass as one coordinated release. In particular, require tenant-A OWNER/ADMIN identities to fail platform-wide digital-page, MantiGO config/rate-limit, cross-tenant business/catalog and storage-administration operations, while an explicitly registered platform root succeeds. Preserve tenant-A's ordinary tenant-local operations and deny tenant-B rows unless separately scoped. Do not replace the shared `mnty_can()` tenant permission resolver globally; RC464 changes only its platform-root wrapper, and RC485 retains explicit tenant/business/branch checks.

No Production changes were made while documenting this chain.


## Trigger existence correction — 2026-11-29

A second direct `pg_trigger` read-back corrected the earlier statement that the posting trigger was absent:

- `public.journal_entries.trg_post_journal_to_gl` exists and is enabled (`tgenabled='O'`).
- Its current function `public.trg_post_journal_to_general_ledger()` is the older implementation, SECURITY INVOKER with `search_path=public`. The body orders lines by `line_number`, writes `NEW.posted_at`, reads the latest account balance without a tenant filter and has no tenant/account advisory lock.
- The live tables are missing `journal_entry_lines.line_number` and `journal_entries.posted_at`. This creates a concrete schema/body mismatch; a journal status transition may fail at runtime. No journal operation was invoked to test this.
- RC450's role here is not to create a previously absent trigger; it replaces the function body with the tenant-scoped, per-account serialized version and reasserts the trigger idempotently. The required RC449A columns must be applied first.

This correction supersedes only the earlier trigger-absence sentence. The missing RC449A columns/index, outdated trigger-function body, backend RPC ACL mismatch and service-role EXECUTE=false results remain.


## Additional migration alias statement verification — 2026-11-29

The three alias pairs already declared by `scripts/production/live-reconciliation-contract.mjs` were independently rechecked against the live Production `supabase_migrations.schema_migrations.statements` array. For each pair, the array contained one statement; reconstructed statement text matched the exact current-main source file, with identical character count and MD5, and SQL equality returned true:

| Source version | Live ledger version | Source file | Characters | MD5 | Exact SQL |
|---|---|---|---:|---|---|
| `20261009010000` | `20261008222845` | `20261009010000_rc424_atomic_digital_page_payment_webhook.sql` | 7,208 | `d84100b6787fe9c2ced610e4c48d6afd` | PASS |
| `20261027100000` | `20261027041411` | `20261027100000_mantiqatix_marketing_contact_details.sql` | 1,114 | `d09b822bea5dfc5e3e4103dcfa02601c` | PASS |
| `20261101150000` | `20261101140105` | `20261101150000_directory_source_permission_evidence.sql` | 3,558 | `fcec9835b6ad954de4ffb59abfc9f79a` | PASS |

Together with the five independently matched media aliases in `PRODUCTION_MEDIA_RETENTION_RECHECK_20261129.md`, this gives **eight confirmed source-to-ledger aliases** with exact SQL evidence. No `migration repair`, duplicate ledger row, SQL write, or replay was performed. This does not reconcile other required migration effects or authorize a Production release.


### Alias release-gate status

The canonical `production-migration-reconciliation.json` still records all three aliases as `SOURCE_ALIAS_CONFIRMED_LEDGER_REPAIR_PENDING`, with `source_effect_verified=true` and `ledger_repair_applied=false`. This read-back confirms the exact SQL evidence but does not close the formal release gate. The controlled history-only reconciliation remains pending until its separately required backup/restore evidence, chronological rehearsal, review, rollback plan and explicit release approval are complete. Do not run a history repair or alter the manifest status in this checkpoint.

## Independent recheck of the five media migration aliases — 2026-11-29

The five media aliases were independently re-fetched from current `main` and compared to their live Production ledger statement arrays using exact SQL string equality. All five target rows contain one statement, with identical source/ledger character count and MD5:

| Source version | Target ledger version | Chars | MD5 | Exact SQL |
|---|---|---:|---|---|
| `20261128070000` | `20261128070726` | 5,314 | `96da65e05a21806738a55d01c434c6ed` | PASS |
| `20261128071000` | `20261128070924` | 3,544 | `3d781636c79bf0429bdc013e5b399733` | PASS |
| `20261128072000` | `20261128071208` | 3,225 | `bca8cbd39e975abbc15e533b2b63f91f` | PASS |
| `20261128080000` | `20261128075601` | 11,288 | `f788dcc89859286c2344f02ba8986782` | PASS |
| `20261128081000` | `20261128075604` | 463 | `04ab08cb8ae5104cc7a874663bcae2df` | PASS |

This recheck independently confirms all five pairs from the earlier media audit. Combined with the three aliases declared in the canonical release contract, all **eight known source-to-ledger alias pairs** now have direct exact-statement evidence. The three canonical alias rows remain `SOURCE_ALIAS_CONFIRMED_LEDGER_REPAIR_PENDING` in the release manifest; exact SQL presence does not perform or waive the separate controlled history-repair gate. No Production writes or repairs occurred.


## Exact Production RLS policy inventory — helper split read-back (2026-11-29)

A fresh direct `pg_policies` query grouped every current policy whose `USING` or `WITH CHECK` expression references either legacy helper. The exact current inventory is:

### `is_platform_admin()` — 57 policies / 24 tables

```text
public.education_requests.education_requests_select
public.education_requests.education_requests_update
public.fashion_orders.fashion_orders_delete
public.fashion_orders.fashion_orders_select
public.fashion_orders.fashion_orders_update
public.fashion_orders.legacy_scope_boundary
public.fashion_products.fashion_products_delete
public.fashion_products.fashion_products_update
public.fashion_products.legacy_scope_boundary
public.fashion_tailor_services.fashion_tailor_services_delete
public.fashion_tailor_services.fashion_tailor_services_select
public.fashion_tailor_services.fashion_tailor_services_update
public.indrive_bids.indrive_bids_delete
public.indrive_requests.indrive_requests_delete
public.indrive_requests.indrive_requests_update
public.job_applications.job_applications_delete_self_admin
public.job_applications.job_applications_select_parties
public.job_applications.job_applications_update_self_admin
public.jobs.jobs_delete_owner_admin
public.jobs.jobs_select_authenticated
public.jobs.jobs_update_owner_admin
public.mantigo_bids.mantigo_bids_select
public.mantigo_ride_ratings.mantigo_ratings_select
public.mantigo_rides.mantigo_rides_select
public.matrimony_contact_unlocks.matrimony_unlocks_select
public.matrimony_profiles.matrimony_profiles_delete
public.matrimony_profiles.matrimony_profiles_update
public.matrimony_requests.matrimony_requests_select
public.matrimony_requests.matrimony_requests_update
public.platform_feature_flags.feature_flags_read_member
public.platform_feature_flags.feature_flags_write_admin
public.restaurant_inventory.legacy_scope_boundary
public.restaurant_inventory.restaurant_inventory_delete
public.restaurant_inventory.restaurant_inventory_select
public.restaurant_inventory.restaurant_inventory_update
public.restaurant_menu_items.legacy_scope_boundary
public.restaurant_menu_items.restaurant_menu_items_delete
public.restaurant_menu_items.restaurant_menu_items_select
public.restaurant_menu_items.restaurant_menu_items_update
public.restaurant_orders.legacy_scope_boundary
public.restaurant_orders.restaurant_orders_delete
public.restaurant_orders.restaurant_orders_select
public.restaurant_orders.restaurant_orders_update
public.restaurant_tables.legacy_scope_boundary
public.restaurant_tables.restaurant_tables_delete
public.restaurant_tables.restaurant_tables_select
public.restaurant_tables.restaurant_tables_update
public.school_profiles.school_profiles_delete
public.school_profiles.school_profiles_select
public.school_profiles.school_profiles_update
public.teacher_profiles.teacher_profiles_delete
public.teacher_profiles.teacher_profiles_select
public.teacher_profiles.teacher_profiles_update
public.used_item_ads.used_item_ads_delete_owner_admin
public.used_item_ads.used_item_ads_update_owner_admin
public.used_item_category_fees.used_item_category_fees_update_admin
storage.objects.mantiqatix_media_maintenance_provider_read
```

### `mnty_can_platform_admin()` — 5 policies / 3 tables

```text
public.digital_pages.digital_pages_admin_manage
public.mantigo_financial_config.mantigo_financial_config_admin_select
public.mantigo_financial_config.mantigo_financial_config_admin_update
public.mantigo_rate_limit_config.mantigo_rate_limit_config_admin_select
public.mantigo_rate_limit_config.mantigo_rate_limit_config_admin_update
```

The 57 + 5 count is a policy-reference inventory, not a statement that all policies have identical effective exposure. Each policy's command, role target and remaining tenant/owner/bucket/path predicates must be reviewed before the coordinated RC464/RC471/RC484/RC485 repair. In particular, do not replace tenant-local admin predicates with platform-root authority, and retain the `storage.objects` branch in the explicit review. No RLS policy or helper was altered.
