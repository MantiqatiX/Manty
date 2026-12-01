# Production Migration Source / Effect Reconciliation — 2026-12-01

**الحالة:** تدقيق جزئي موثق؛ لا يشكل تصريحًا بتشغيل أو إعادة تشغيل ترحيلات الإنتاج.  
**Repository:** `islamnagy2022-eng/MantiqatiX`  
**PR:** [#1234](https://github.com/islamnagy2022-eng/MantiqatiX/pull/1234)  
**Branch:** `fix/catalog-api-business-branch-scope-20261130`  
**PR head عند إعداد التقرير:** `aad1aad427ed397815c49707c2057fd0a585da22`  
**Production Supabase project:** `moyhiluyhjsujhwlyeuu` — MANTIQATIX FINAL  
**Database:** PostgreSQL 17.6.1.155 — status `ACTIVE_HEALTHY`

## 1. القراءة الحية لسجل الترحيلات

تمت قراءة سجل الترحيلات مرتين مستقلتين عبر Supabase MCP: قائمة migrations واستعلام SELECT مباشر على `supabase_migrations.schema_migrations`.

| المؤشر | القيمة الحية |
|---|---:|
| صفوف سجل الإنتاج | **317** |
| أحدث version | `20261130214439` |
| أحدث name | `rc929_orders_confirmed_auth_claim_guard` |
| ملفات الترحيل المطلوبة في `scripts/production/verify-production.mjs` | **89** |
| تطابق source version IDs مع ledger version IDs | **0 / 89** |
| source IDs غير الموجودة حرفيًا | **89 / 89** |

اختلاف source version عن ledger version لا يثبت غياب التنفيذ أو الأثر؛ يلزم فحص statements والآثار الفعلية.

## 2. طريقة مقارنة SQL

تم جلب ملفات المصدر الـ89 من `supabase/migrations/` على فرع التدقيق، ثم مقارنة **النص الكامل لكل ملف** بكل عنصر منفرد في `supabase_migrations.schema_migrations.statements` باستخدام قراءة SQL فقط و`unnest(statements)`.

النتيجة:

- ملفات جرى جلبها ومقارنتها: **89 / 89**.
- تطابقات كاملة لملف مصدر مع statement واحد محفوظ: **2**.
- ملفات بلا تطابق كامل من هذا النوع: **87**.

هذه مقارنة حرفية ضيقة: لا تكشف وحدها عن ملف محفوظ على عدة statements، أو تغييرات مكافئة دلاليًا، أو أثر أعيد تمثيله بترحيل forward مختلف. لذلك لا تصنف الـ87 على أنها غائبة الأثر.

## 3. التطابقان المؤكدان تحت معرّفين بديلين

| ملف المصدر | Source blob SHA | Production ledger row | النتيجة |
|---|---|---|---|
| `20261126010000_rc928_catalog_profile_promotional_gallery_atomic_write.sql` | `d9ffde5d6dbc853fa80091b17aa5089972bb7769` | `20261130214332 / rc928_catalog_profile_promotional_gallery_atomic_write` | تطابق SQL كامل |
| `20261126030000_rc929_orders_confirmed_auth_claim_guard.sql` | `50df33df80bfa168e45e722f7d8ad7f1207cece9` | `20261130214439 / rc929_orders_confirmed_auth_claim_guard` | تطابق SQL كامل |

التطابقان يثبتان وجود نص SQL المصدر كاملًا داخل statement محفوظ تحت version مختلف. لا ينبغي إعادة تشغيلهما أو إنشاء ledger rows بديلة.

## 4. تحقق فعلي من آثار الترحيلات الستة عالية الخطورة

ملفات المصدر وSHA من الفرع:

| الترحيل | ملف المصدر SHA |
|---|---|
| RC464 | `0c2fcb49edcc37f1a24bb3b37ecf87957d8440fa` |
| RC484 | `b98f8c2cefa3f3f669c41e4d09a0bce74a3fa915` |
| RC485 | `20655fa589acf689c470bfe89eca2db8a1000d48` |
| RC486 | `ef5a8e98991fdd64dd9907e20f5cef5e876f69c6` |
| RC923 | `447a19ddf46492dcfdc6c458dbeda6b8d44c8fe2` |
| RC925 | `603e6f3a43f2cd4e63f644ddc9390e90649e2b40` |

جميعها: **لا يوجد تطابق source ID**، و**لا يوجد تطابق SQL كامل للملف مع statement منفرد**. والأهم أن فحص الآثار الحية أظهر ما يلي:

### RC464 — platform-admin registry root

- `private.platform_admins` موجود.
- RLS مفعّل؛ FORCE RLS **غير مفعّل**.
- لا يوجد SELECT مباشر من anon أو authenticated على الجدول.
- الدالة الحية `public.mnty_can_platform_admin()` ما زالت SECURITY DEFINER وتستخدم `search_path=public, pg_temp`، وجسمها يستدعي `public.mnty_can('admin',null,null,null)` بدل registry-only predicate.

**التصنيف: الأثر غائب بدليل** بالنسبة إلى التغيير الجوهري الذي يقدمه RC464. وجود الجدول وحده ليس إثباتًا لتطبيق الترحيل.

### RC484 — registry-backed is_platform_admin

- `public.is_platform_admin()` موجودة، لكنها **ليست SECURITY DEFINER**.
- إعدادها الحي `search_path=public`.
- جسمها يقرأ `public.user_memberships` ويقبل الأدوار `ADMIN` و`SUPER_ADMIN`؛ ولا يقرأ `private.platform_admins`.
- FORCE RLS على registry ما زال false.
- توجد 57 سياسة مرتبطة بالدالة عبر 24 جدولًا؛ هذا يثبت نطاق التأثير المطلوب، لا تنفيذ الإصلاح.

**التصنيف: الأثر غائب بدليل**.

### RC485 — catalog RPC registry root

فحص تعريفات الدوال السبع المستهدفة أظهر عدم استدعاء أي منها `is_platform_admin()`:

- `adjust_catalog_stock_backend`
- `create_catalog_warehouse_backend`
- `upsert_catalog_item_backend`
- `upsert_catalog_price_backend`
- `upsert_catalog_settings_backend`
- `update_catalog_item_status_backend`
- `upsert_catalog_business_profile_backend`

وهذا لا يحقق نقل مسار امتياز المنصة إلى registry-root كما يعرّفه RC485.

**التصنيف: الأثر غائب بدليل**.

### RC486 — price version serialization

- الجدول `public.catalog_item_prices` يحتوي عمود `version bigint`.
- الفهرس المطلوب `catalog_item_prices_item_branch_version_uidx` غير موجود.
- الفهارس الموجودة: PK على id، وفهارس lookup وtenant وbranch غير فريدة.
- `upsert_catalog_price_backend` لا يحتوي `pg_advisory_xact_lock`.
- بيانات الأسعار: 30 صفًا، صفر version NULL، صفر price NULL، صفر مجموعات مكررة على item/branch/version.

**التصنيف: الأثر غائب بدليل** بالنسبة للقفل والفهرس. نظافة البيانات الحالية لا تعوّضهما.

### RC923 — anonymous Auth guard للـ3 RPCs

الدوال الثلاث:
- `upsert_catalog_item_backend`
- `upsert_catalog_price_backend`
- `update_catalog_item_status_backend`

لا يظهر في تعريفاتها الحية استخدام `auth.jwt()` أو حاجز Anonymous Auth المطلوب. لديها منع anon EXECUTE مع سماح authenticated EXECUTE، لكن ذلك وحده غير كافٍ لمنع Anonymous Auth sessions التي تستخدم دور authenticated.

**التصنيف: الأثر غائب بدليل**.

### RC925 — explicit confirmed-identity guard للـ7 RPCs

- عدد الدوال التي تطبق الشرط `(auth.jwt() ->> 'is_anonymous') IS DISTINCT FROM 'false'`: **0 من 7**.
- أربع دوال تستخدم حاليًا فحصًا أضعف يعتمد على `coalesce(...,'false') = 'true'`، وهو لا يرفض claim مفقودًا بالطريقة المطلوبة.
- ثلاث دوال لا تحتوي أصلًا على فحص JWT في تعريفها الحالي.
- شروط RC925 السابقة الخاصة بالـregistry وRC486 غير متحققة أيضًا.

**التصنيف: الأثر غائب بدليل** بالنسبة إلى حاجز الهوية المؤكدة المطلوب.

## 5. مصفوفة الترحيلات الـ89

| Source version | Source file | التصنيف الحالي |
|---|---|---|
| `20261009120000` | `20261009120000_rc425_atomic_mantigo_paymob_payment.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261009130000` | `20261009130000_rc426_digital_page_provider_order_binding.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261009140000` | `20261009140000_rc427_one_active_payment_intent_per_order.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261009150000` | `20261009150000_rc428_atomic_provider_failure_webhook.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261009160000` | `20261009160000_rc429_atomic_subscription_failure_webhook.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261009170000` | `20261009170000_rc430_atomic_subscription_success_webhook.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261009180000` | `20261009180000_rc431_harden_deployed_digital_page_payment_rpc.sql` | أثر مطلوب غائب أو غير متوافق بدليل مباشر من تعريف المصدر وكتالوج الإنتاج؛ التفاصيل في القسم 22 |
| `20261009190000` | `20261009190000_rc432_smm_wallet_transaction_idempotency.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261009200000` | `20261009200000_rc434_atomic_erp_purchase_receiving.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261009210000` | `20261009210000_rc435_subscription_provider_intent_claim.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261009220000` | `20261009220000_rc436_atomic_financial_journal.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261009230000` | `20261009230000_rc437_purchase_order_lines_receiving_limits.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261009240000` | `20261009240000_rc438_purchase_order_creation_with_lines.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261010010000` | `20261010010000_rc439_encrypted_checkout_recovery.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261010020000` | `20261010020000_rc440_exposed_security_definer_search_path.sql` | غير محسوم: لا تطابق SQL كاملًا مع عبارة واحدة، ولم يُستكمل فحص كل الآثار الخاصة بهذا المصدر |
| `20261010030000` | `20261010030000_rc441_platform_admin_scope_hardening.sql` | أثر مطلوب غائب أو غير متوافق بدليل مباشر من تعريف المصدر وكتالوج الإنتاج؛ التفاصيل في القسم 22 |
| `20261010060000` | `20261010060000_rc446_mantigo_open_ride_privacy_boundary.sql` | أثر مطلوب غائب أو غير متوافق بدليل مباشر من تعريف المصدر وكتالوج الإنتاج؛ التفاصيل في القسم 22 |
| `20261010120000` | `20261010120000_rc442_approval_action_audit_atomicity.sql` | أثر مطلوب غائب أو غير متوافق بدليل مباشر من تعريف المصدر وكتالوج الإنتاج؛ التفاصيل في القسم 22 |
| `20261010140000` | `20261010140000_rc444_crm_business_scope_rls.sql` | أثر مطلوب غائب أو غير متوافق بدليل مباشر من تعريف المصدر وكتالوج الإنتاج؛ التفاصيل في القسم 22 |
| `20261010150000` | `20261010150000_rc447_matrimony_profile_privacy_boundary.sql` | أثر مطلوب غائب أو غير متوافق بدليل مباشر من تعريف المصدر وكتالوج الإنتاج؛ التفاصيل في القسم 22 |
| `20261010161000` | `20261010161000_rc448_matrimony_request_lifecycle_authority.sql` | أثر مطلوب غائب أو غير متوافق بدليل مباشر من تعريف المصدر وكتالوج الإنتاج؛ التفاصيل في القسم 22 |
| `20261010170000` | `20261010170000_rc449_mantigo_platform_admin_scope_hardening.sql` | أثر مطلوب غائب أو غير متوافق بدليل مباشر من تعريف المصدر وكتالوج الإنتاج؛ التفاصيل في القسم 22 |
| `20261010175000` | `20261010175000_rc449a_financial_journal_schema_prerequisites.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261010180000` | `20261010180000_rc450_financial_journal_service_role_boundary.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261010200000` | `20261010200000_rc451_targeted_ads_empty_search_path.sql` | أثر المصدر مثبت بطريقة أخرى بقراءة مباشرة للدوال/الجداول والفهارس وRLS/ACL؛ النطاق والقيود في القسم 14 |
| `20261010210000` | `20261010210000_rc452_marketing_crm_tenant_scope.sql` | أثر مطلوب غائب أو غير متوافق بدليل مباشر من تعريف المصدر وكتالوج الإنتاج؛ التفاصيل في القسم 22 |
| `20261010220000` | `20261010220000_rc453_marketing_campaign_backend.sql` | أثر مطلوب غائب أو غير متوافق بدليل مباشر من تعريف المصدر وكتالوج الإنتاج؛ التفاصيل في القسم 22 |
| `20261011010000` | `20261011010000_rc456_smm_service_role_access_boundary.sql` | أثر مطلوب غائب أو غير متوافق بدليل مباشر من تعريف المصدر وكتالوج الإنتاج؛ التفاصيل في القسم 22 |
| `20261014230000` | `20261014230000_rc525_digital_page_product_platform_admin_scope.sql` | أثر مطلوب غائب أو غير متوافق بدليل مباشر من تعريف المصدر وكتالوج الإنتاج؛ التفاصيل في القسم 22 |
| `20261023020000` | `20261023020000_rc102_provider_services_owner_write_grants.sql` | أثر مطلوب غائب أو غير متوافق بدليل مباشر من تعريف المصدر وكتالوج الإنتاج؛ التفاصيل في القسم 22 |
| `20261023030000` | `20261023030000_rc103_order_status_branch_scope.sql` | أثر مطلوب غائب أو غير متوافق بدليل مباشر من تعريف المصدر وكتالوج الإنتاج؛ التفاصيل في القسم 22 |
| `20261023040000` | `20261023040000_rc104_order_idempotency_scope.sql` | أثر مطلوب غائب أو غير متوافق بدليل مباشر من تعريف المصدر وكتالوج الإنتاج؛ التفاصيل في القسم 22 |
| `20261023050000` | `20261023050000_rc105_order_create_service_role_identity.sql` | أثر مطلوب غائب أو غير متوافق بدليل مباشر من تعريف المصدر وكتالوج الإنتاج؛ التفاصيل في القسم 22 |
| `20261023060000` | `20261023060000_rc106_order_status_service_role_identity.sql` | أثر مطلوب غائب أو غير متوافق بدليل مباشر من تعريف المصدر وكتالوج الإنتاج؛ التفاصيل في القسم 22 |
| `20261027030000` | `20261027030000_rc113_super_admin_control_center_foundation.sql` | أثر المصدر مثبت بطريقة أخرى بقراءة مباشرة للدوال/الجداول والفهارس وRLS/ACL؛ النطاق والقيود في القسم 14 |
| `20261027040000` | `20261027040000_rc114_business_employee_hiring_system.sql` | أثر المصدر مثبت بطريقة أخرى بقراءة مباشرة للدوال/الجداول والفهارس وRLS/ACL؛ النطاق والقيود في القسم 14 |
| `20261027050000` | `20261027050000_rc115_control_center_integration.sql` | أثر المصدر مثبت بطريقة أخرى بقراءة مباشرة للدوال/الجداول والفهارس وRLS/ACL؛ النطاق والقيود في القسم 14 |
| `20261027060000` | `20261027060000_rc116_business_subscriber_admin.sql` | أثر المصدر مثبت بطريقة أخرى بقراءة مباشرة للدوال/الجداول والفهارس وRLS/ACL؛ النطاق والقيود في القسم 14 |
| `20261027070000` | `20261027070000_rc117_default_images_and_activity_admin.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261027090000` | `20261027090000_rc113_user_membership_business_scope_idempotency.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261027093000` | `20261027093000_add_qadam_alsaad_homewares_store.sql` | أثر البيانات مثبت بطريقة أخرى: السجل النشط والمالك والفرع و15 منتجًا و12 سعرًا؛ القسم 20 |
| `20261031100000` | `20261031100000_rc463_trigger_only_security_definer_acl.sql` | أثر جزئي: كلا الـtrigger functions مرتبطان بـtriggers مفعّلة والـEXECUTE محجوب؛ دالة واحدة لا تزال search_path=public, auth؛ القسم 22 |
| `20261113214500` | `20261113214500_rc464_platform_admin_live_registry_hardening.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261113220000` | `20261113220000_rc464b_orders_select_policy_preflight.sql` | شروط الـpreflight الحالية مستوفاة، لكن التنفيذ التاريخي غير قابل للإثبات لعدم وجود أثر دائم؛ القسم 22 |
| `20261114010000` | `20261114010000_rc465_orders_read_scope_hardening.sql` | أثر مطلوب غائب أو غير متوافق بدليل مباشر من تعريف المصدر وكتالوج الإنتاج؛ التفاصيل في القسم 22 |
| `20261114020000` | `20261114020000_rc466_business_branch_read_scope_hardening.sql` | أثر مطلوب غائب أو غير متوافق بدليل مباشر من تعريف المصدر وكتالوج الإنتاج؛ التفاصيل في القسم 22 |
| `20261115010000` | `20261115010000_rc467_commission_scope_hardening.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261115030000` | `20261115030000_rc468_digital_page_payment_claim_hardening.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261117010000` | `20261117010000_rc469_shared_platform_admin_caller_search_path.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261117020000` | `20261117020000_rc470_digital_page_webhook_forward_repair.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261117190000` | `20261117190000_rc471_mantigo_platform_admin_forward_hardening.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261118010000` | `20261118010000_rc472_directory_claim_review_atomicity.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261118020000` | `20261118020000_rc473_directory_listing_contact_consent.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261118030000` | `20261118030000_rc474_payment_intent_business_branch_scope.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261118040000` | `20261118040000_rc475_paymob_atomic_webhook_forward_repair.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261118050000` | `20261118050000_rc476_mantigo_captain_earnings_live_ledger_columns.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261118060000` | `20261118060000_rc477_mantigo_customer_bid_contact_privacy.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261118070000` | `20261118070000_rc478_mantigo_open_ride_privacy_forward_repair.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261118190000` | `20261118190000_rc479_revoke_anon_provider_profile_base_read.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261118210000` | `20261118210000_rc480_digital_pages_anon_column_boundary.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261118220000` | `20261118220000_rc481_legal_edge_service_role_column_grants.sql` | أثر مطلوب غائب أو غير متوافق بدليل مباشر من تعريف المصدر وكتالوج الإنتاج؛ التفاصيل في القسم 22 |
| `20261119020000` | `20261119020000_rc482_legal_platform_admin_registry_guard.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261119030000` | `20261119030000_rc483_atomic_legal_cms_create_audit.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261119040000` | `20261119040000_rc484_registry_backed_is_platform_admin.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261120193000` | `20261120193000_rc479_restrict_anonymous_auth_provider_profile_select.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261120200000` | `20261120200000_rc485_catalog_rpc_registry_root.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261120210000` | `20261120210000_rc486_catalog_price_version_serialization.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261120220000` | `20261120220000_rc487_remove_smm_first_user_admin_bootstrap.sql` | أثر مطلوب غائب أو غير متوافق بدليل مباشر من تعريف المصدر وكتالوج الإنتاج؛ التفاصيل في القسم 22 |
| `20261120230000` | `20261120230000_rc488_storage_anonymous_auth_write_guard.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261120240000` | `20261120240000_rc489_financial_anonymous_auth_read_guard.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261120250000` | `20261120250000_rc490_medical_anonymous_auth_read_guard.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261120260000` | `20261120260000_rc491_support_anonymous_auth_boundary.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261120270000` | `20261120270000_rc492_indrive_anonymous_auth_write_guard.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261120280000` | `20261120280000_rc493_private_crm_notification_read_guards.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261120290000` | `20261120290000_rc494_settlement_financial_atomic_registry_scope_hardening.sql` | أثر مطلوب غائب أو غير متوافق بدليل مباشر من تعريف المصدر وكتالوج الإنتاج؛ التفاصيل في القسم 22 |
| `20261121020000` | `20261121020000_rc495_storage_filename_regex_forward_repair.sql` | أثر مطلوب غائب أو غير متوافق بدليل مباشر من تعريف المصدر وكتالوج الإنتاج؛ التفاصيل في القسم 22 |
| `20261121030000` | `20261121030000_rc496_mantigo_bid_accept_state_invariant.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261123010000` | `20261123010000_rc921_medical_appointment_provider_state_machine.sql` | أثر مطلوب غائب أو غير متوافق بدليل مباشر من تعريف المصدر وكتالوج الإنتاج؛ التفاصيل في القسم 22 |
| `20261123221950` | `20261123221950_rc922_medical_appointment_tenant_wide_provider_scope.sql` | أثر مطلوب غائب أو غير متوافق بدليل مباشر من تعريف المصدر وكتالوج الإنتاج؛ التفاصيل في القسم 22 |
| `20261124121348` | `20261124121348_rc923_catalog_rpc_anonymous_auth_guard.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261124140000` | `20261124140000_rc924_agreement_participant_read_scope.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261124150000` | `20261124150000_rc925_catalog_rpc_missing_anonymous_claim_guard.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261125110000` | `20261125110000_rc926_provider_profile_confirmed_identity_strict_guard.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261125120000` | `20261125120000_rc927_digital_page_authenticated_identity_scope.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261126010000` | `20261126010000_rc928_catalog_profile_promotional_gallery_atomic_write.sql` | تطابق SQL دقيق؛ أثر المصدر موجود في سجل 20261130214332 |
| `20261126020000` | `20261126020000_preserve_marketing_service_image_provenance.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261126030000` | `20261126030000_rc929_orders_confirmed_auth_claim_guard.sql` | تطابق SQL دقيق؛ أثر المصدر موجود في سجل 20261130214439 |
| `20261127010000` | `20261127010000_rc930_serialize_job_deactivation_and_application.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |
| `20261127235334` | `20261127235334_rc932_mantigo_open_ride_explicit_confirmed_auth.sql` | أثر مطلوب محدد غائب بدليل مباشر؛ تفاصيل الفحص في الإضافات اللاحقة |

## 6. ما لم يثبت بعد

1. بعد ربط 15 ترحيلًا إضافيًا بكائنات مصدر محددة ثبت غيابها، تبقى **62 ترحيلًا غير محسومًا** خارج RC928/RC929 والـ21 ترحيلًا المصنفة غياب آثار مصدرها. لا يوجد تطابق SQL كامل لهذه الملفات، لكن لم يُستكمل فحص جميع آثارها على حدة.
2. لم يُثبت في هذا التقرير ما إذا كانت بعض هذه الآثار ممثلة في عدة statements أو ترحيلات forward أخرى.
3. لم تُنفذ replay أو DDL أو تعديلات على سجل التنفيذ في Production.

## 7. ثلاثة aliases إضافية خارج قائمة الـ89 الحالية

تمت قراءة ملفات المصدر الثلاثة مباشرة، ومقارنتها مع سجل الإنتاج الحالي، ثم فحص آثارها الفعلية. هذه الملفات واردة كذلك في `REQUIRED_MIGRATION_ALIASES` في `scripts/production/live-reconciliation-contract.mjs`، وهي ليست إضافات إلى عدد ملفات الإصدار الـ89.

| Source file | Source blob SHA | Target ledger row | Statement count/bytes | Exact equality |
|---|---|---|---:|---|
| `20261009010000_rc424_atomic_digital_page_payment_webhook.sql` | `49f46e3e159e6306534adbf61f626901c2d73488` | `20261008222845 / rc424_atomic_digital_page_payment_webhook` | 1 / 7,208 | TRUE |
| `20261027100000_mantiqatix_marketing_contact_details.sql` | `1b85c341c0c9329e71f4fdbf36f2f852687994aa` | `20261027041411 / mantiqatix_marketing_contact_details` | 1 / 1,114 | TRUE |
| `20261101150000_directory_source_permission_evidence.sql` | `3f2e0a480d7234171c3ea5359a21d3451b92d150` | `20261101140105 / directory_source_permission_evidence` | 1 / 3,558 | TRUE |

### Physical-effect read-back for these three aliases

- **RC424:** the expected `process_verified_digital_page_payment_backend(uuid,text,text,text,boolean,numeric,text,text,text,jsonb)` function exists. Its current definition still contains event-table persistence, row locking, amount/currency mismatch guard, and event/order binding guard. Current ACL: anon EXECUTE=false, authenticated EXECUTE=false, service_role EXECUTE=true. The companion `fulfill_digital_page_publish(uuid,uuid,uuid)` is also present and retains actor binding, platform-admin gate, page-owner and order-link checks. Its current `search_path=public, pg_temp` and reliance on the legacy platform helper are separate hardening gaps (RC464/RC469); the alias does not certify those later controls.
- **Marketing-contact:** exactly one row matches the platform marketing business key. The expected settings JSON keys for contact, WhatsApp, catalog profile, and quote-based pricing are present. Only key presence and row count were inspected; contact values were not retrieved or disclosed.
- **Directory permission evidence:** table exists, RLS=true, FORCE RLS=true, 3 indexes (primary key plus two source-defined indexes), expected update trigger exists, 25 constraints reported by metadata, anon/authenticated SELECT=false and service_role SELECT=true.

**Classification:** these are three further **exact SQL aliases with physical effects confirmed another way**. Their source-version IDs remain absent exactly, while their existing target ledger rows remain present. Formal source/ledger history repair remains pending and no ledger row was inserted, rewritten, or removed. Do not replay any of these aliases.

## 8. Release-contract object-presence baseline

A read-only check was run against the 79 unique names in `scripts/production/live-reconciliation-contract.mjs` (32 core, 14 payment-contract, 33 control-center objects). It used exact function signatures where supplied, pg_proc names for unsuffixed function entries, information_schema columns for schema.table.column entries, and relation/index/trigger catalogs for the remaining names.

- Present: **37 / 79**
- Missing: **42 / 79**

This is a **contract-object inventory**, not a migration-by-migration attribution. A present function/table/index with a similar name is not accepted as proof of the correct source effect or runtime semantics. The 42 missing items are useful candidates for targeted source/effect checks; they are not yet mapped one-to-one to all 81 unresolved migration files.

## 9. فحوص إضافية ربطت 15 ترحيلًا بأثر مصدر مفقود

تم جلب ملفات المصدر التالية من فرع التدقيق، واستخراج الكائنات المحددة التي تنشئها، ثم التحقق مباشرة من وجود تلك الكائنات في كتالوج Production. جميع نتائج الوجود أدناه كانت `false` (أو كانت الأعمدة غير موجودة في `information_schema.columns`). هذه نتائج غياب لكائنات محددة أنشأها المصدر، وليست استنتاجًا من اختلاف version ID أو تشابه الأسماء.

| الترحيل | SHA المصدر | الكائن أو الكائنات المصدرية التي ثبت غيابها |
|---|---|---|
| RC425 `20261009120000` | `b75c57e1d19bd69e92ac2d3019b240af318cf680` | جدول `mantigo_payment_provider_events` ودالة `process_verified_mantigo_payment_backend(text,text,text,boolean,numeric,text,text,jsonb)` |
| RC426 `20261009130000` | `25d87a049cb199674493b709c3af123adf966d8b` | دالة `finalize_digital_page_payment_intent_backend(uuid,uuid,text,text,text)` |
| RC427 `20261009140000` | `fe507331a8c54a6cfe579a0e76257a8e69bde951` | الفهرس الفريد `uq_payment_intents_one_active_per_order` |
| RC428 `20261009150000` | `da8864c039381961ff294169dd36478cdc0a30fb` | دالة `process_verified_provider_payment_failure(text,text,text,text,text,text,boolean,numeric,text,text,text,jsonb)` |
| RC429 `20261009160000` | `228b55f069b49dbce1b68f05438d9688ac42d257` | دالة `process_verified_subscription_payment_failure(text,text,uuid,text,numeric,text,text,boolean,jsonb)` |
| RC432 `20261009190000` | `7d2f8a27d173f04cbc22cec0a801818bde3aac07` | الفهرس الفريد `smm_wallet_transactions_reference_type_uidx` |
| RC434 `20261009200000` | `a93a0a6827de15d50632e1deec015e20dd55b405` | دالة `receive_purchase_stock_atomic_backend` |
| RC435 `20261009210000` | `9ab307f140d621af86ee9620bc6352696c83d313` | الدالتان `create_subscription_payment_intent_claimable_backend(uuid,text,text,text,text,uuid)` و`claim_subscription_provider_intent_creation_backend(uuid,uuid)` |
| RC436 `20261009220000` | `e47a78e9600349c5cf47e83ef5a9f54c0335d617` | الدالة `post_financial_journal_atomic_backend` والفهرسان الفريدان `journal_entries_tenant_entry_number_uidx` و`journal_entry_lines_entry_line_uidx` |
| RC437 `20261009230000` | `8c3c037dd992798f51ad45fd95d43e739371fd18` | الجدول `erp_purchase_order_lines`، والفهرسان `erp_purchase_orders_business_order_number_uidx` و`erp_purchase_order_lines_scope_idx`، والدالتان `set_purchase_order_lines_backend` و`receive_purchase_stock_with_order_line_backend` |
| RC438 `20261009240000` | `2e4c654ddc2a58fc50a69c06982ba0e19f0a778a` | الدالة `create_purchase_order_with_lines_backend` |
| RC439 `20261010010000` | `b2127dfbc8e875de5e4cb85c0d74faa1afa0c258` | الأعمدة `subscription_payment_intents.client_secret_ciphertext`, `client_secret_iv`, `client_secret_key_version` |
| RC117 `20261027070000` | `c354e451d24f217604025a85b993deba4772b36d` | دوال الصور الافتراضية الأربع المصدرية، وحقلا `marketing_services.image_url` و`image_source` |
| RC472 `20261118010000` | `8ca4470a4a3efdc2ca5e9b36fd18d312e4ba1183` | الدالة `review_directory_listing_claim_atomic(uuid,text,uuid,text,uuid,boolean,boolean)` والفهرس `ux_user_memberships_user_business_branch_nullsafe` |

**نتيجة هذا الجزء:** 14 ترحيلًا إضافيًا مصنفة `الأثر غائب بدليل` بالنسبة إلى الكائنات التي يعرّفها مصدرها. لم يُثبت بهذه الفحوص أن لا توجد أي بدائل وظيفية في النظام؛ لذلك يبقى توصيف النتيجة على مستوى الكائن/العقد المصدر المحدد ولا يجيز replay تلقائيًا.

| RC430 `20261009170000` | `10362ac142c2ddb88770cbf2a365ba1826efd595` | الدالة `process_verified_subscription_payment_backend(text,text,uuid,text,numeric,text,text,boolean,jsonb)` |

**توضيح فحوص RC117 وRC435:** تم التحقق أيضًا من غياب triggers الثلاثة ذات الأسماء المصدرية `mnty_business_default_images`, `mnty_catalog_item_default_image`, `mnty_marketing_service_default_image` من الجداول الثلاثة المقابلة؛ كما غابت دالة `mnty_default_image_url(text,text,text,text)`. وبالنسبة إلى RC435، العمودان `provider_creation_state` و`provider_creation_claimed_at` غير موجودين إضافة إلى دالتي claim. بذلك ترتبط **جميع الكائنات الـ42 المفقودة في قائمة العقد الـ79** بترحيلات مصدر محددة ضمن هذه المجموعة (مع بقاء الحاجة للتحقق من أي بدائل forward غير مطابقة للاسم).

**نتيجة هذا الجزء:** 15 ترحيلًا إضافيًا (RC425–RC430 ضمنها، إضافة إلى RC432 وRC434–RC439 وRC117 وRC472) مصنفة `الأثر غائب بدليل` بالنسبة إلى الكائنات التي يعرّفها مصدرها. لا يثبت غياب object واحد أن النظام لا يملك أي بديل وظيفي باسم مختلف؛ لذلك يجب مراجعة البدائل قبل قرار الإصدار ولا يجوز replay تلقائيًا.

## 10. أربعة ترحيلات مثبتة بطريقة أخرى

هذه الترحيلات الأربعة ليس لديها تطابق كامل لملف SQL مع statement منفرد، لكن تم فحص كائناتها المصدرية الأساسية في Production، مع بيانات metadata وحدود الأمن:

| الترحيل | Source blob SHA | دليل الأثر المباشر |
|---|---|---|
| RC113 `20261027030000` | `cf0543e0d98838f17b638571ce9a9ef5707a25d5` | الجدولان `platform_custom_roles` (12 عمودًا) و`platform_role_assignments` (11 عمودًا) موجودان. الفهرسان المصدرَيان `platform_role_assignments_active_unique` و`platform_role_assignments_user_scope_idx` موجودان بتعريفات متوافقة. RLS وFORCE RLS مفعّلان على الجدولين، ولا توجد صلاحية SELECT مباشرة لـanon/authenticated. دوال القائمة/الإضافة/تعيين الأدوار موجودة، SECURITY DEFINER، search_path فارغ، anon EXECUTE=false، authenticated EXECUTE=true، وتشير إلى `private.platform_admins` وتفحص JWT. |
| RC114 `20261027040000` | `ba32cbd8786498200e1ef0844f4f8a23274074dc` | الجدولان `business_job_positions` (15 عمودًا) و`business_employees` (17 عمودًا) موجودان. الفهارس الأربعة المصدرية موجودة وتعريفاتها متوافقة مع ترتيب الأعمدة/الشرط. RLS وFORCE RLS مفعّلان، ولا يوجد SELECT مباشر للعميل. دالتا position_upsert وemployee_upsert موجودتان، SECURITY DEFINER، search_path فارغ، anon EXECUTE=false وauthenticated EXECUTE=true. |
| RC115 `20261027050000` | `4e85088aa43eda4965a5539b617fadd3ab25d8a3` | دوال `mnty_platform_has_permission`, `mnty_platform_admin_list_people`, `mnty_platform_admin_list_role_assignments`, `mnty_business_employee_list`, `mnty_platform_admin_list_audit` موجودة بالتواقيع المسجلة. الدوال الخاضعة لإدارة المنصة SECURITY DEFINER/search_path فارغ، مع مرجع registry وJWT، anon EXECUTE=false وauthenticated EXECUTE=true؛ دالة employee list تستخدم السياق التجاري بدل صلاحية المنصة. |
| RC116 `20261027060000` | `ceea5f4756888d2d9a8ec01f2704d52eaca32b74` | دوال `mnty_platform_admin_list_businesses`, `mnty_platform_admin_manage_business`, `mnty_platform_admin_manage_membership` موجودة بالتواقيع الحية. جميعها SECURITY DEFINER، search_path فارغ، registry/JWT references، anon EXECUTE=false، authenticated EXECUTE=true. |

**التصنيف:** أثر المصدر الرئيسي لهذه الترحيلات الأربعة مثبت بطريقة أخرى من كائنات قاعدة البيانات الحية. هذا ليس إثباتًا لتطابق كل عبارة SQL بالملف ولا يغني عن مراجعة أي statement فرعي/أثر ثانوي لم يدخل ضمن هذا العقد.

## 11. قرار التدقيق

**Production migration/effect reconciliation: BLOCKED / INCOMPLETE.**

لا تُعد تشغيل أي ترحيل حاليًا. توجد الآن 21 حالة غياب أثر مصدر محددة و4 آثار مثبتة بطريقة أخرى و62 حالة غير محسومة داخل قائمة الـ89؛ يجب التحقق من أي بديل وظيفي أو forward repair قبل قرار الإصدار، مع المحافظة على سجل الإنتاج كما هو.

## 12. مراجع الأدلة

- PR #1234: https://github.com/islamnagy2022-eng/MantiqatiX/pull/1234
- Source validator / required 89-file list: `scripts/production/verify-production.mjs`
- Live Supabase project: `moyhiluyhjsujhwlyeuu`
- Live ledger: `supabase_migrations.schema_migrations`
- RC464 source: `supabase/migrations/20261113214500_rc464_platform_admin_live_registry_hardening.sql`
- RC484 source: `supabase/migrations/20261119040000_rc484_registry_backed_is_platform_admin.sql`
- RC485 source: `supabase/migrations/20261120200000_rc485_catalog_rpc_registry_root.sql`
- RC486 source: `supabase/migrations/20261120210000_rc486_catalog_price_version_serialization.sql`
- RC923 source: `supabase/migrations/20261124121348_rc923_catalog_rpc_anonymous_auth_guard.sql`
- RC925 source: `supabase/migrations/20261124150000_rc925_catalog_rpc_missing_anonymous_claim_guard.sql`
- Exact aliases inside the 89-file list: RC928 and RC929 (section 3). Three additional exact historical aliases outside the list: RC424, marketing-contact, and directory permission evidence (section 7).
- 79-object read-only contract inventory (37 present / 42 missing): section 8.

**Safety:** All Production checks in this report were SELECT/metadata reads. No Production migration, schema, data, Edge Function, or migration ledger was modified.


---

## 12. Addendum — refreshed seven later source migrations and supporting crosswalk evidence (2026-12-01)

This addendum supersedes the report's PR-head snapshot and the initial unresolved counts where this fresh read-back is more recent. It does not change the read-only/no-Production-mutation boundary.

### 12.1 Seven sources added after the 82-migration historical crosswalk

A current GitHub source fetch and fresh read-only Production query covered the seven required versions added after the 2026-11-24 82-source crosswalk:

| Source | Source blob SHA | 2026-12-01 live evidence | Classification |
|---|---|---|---|
| RC926 `20261125110000` | `b91b89bd1160856b493431a85b75300e612a9aca` | `marketing_provider_profiles_confirmed_auth_select` absent; raw anon SELECT still granted on `public.marketing_provider_profiles`. | Required effect absent by evidence |
| RC927 `20261125120000` | `8fc92688d4f83dbadf4001f5def39e6136f56441` | Both expected restrictive policies `digital_pages_confirmed_auth_identity` and `digital_page_sections_confirmed_auth_identity` absent. | Required effect absent by evidence |
| RC928 `20261126010000` | `d9ffde5d6dbc853fa80091b17aa5089972bb7769` | Exact source statement alias remains live at `20261130214332`; atomic profile RPC exists with empty search_path and authenticated-only EXECUTE. | Exact SQL match; effect present |
| RC117 provenance repair `20261126020000` | `f5297f8d3c7bf96a818ee9f375407696417b50e3` | No exact statement match; `marketing_services.image_url` and `image_source` columns are both absent; no marketing-services default-image trigger. | Source prerequisite/effect absent by evidence |
| RC929 `20261126030000` | `50df33df80bfa168e45e722f7d8ad7f1207cece9` | Exact source statement alias remains live at `20261130214439`; both `orders_confirmed_auth_only` and `order_status_history_confirmed_auth_only` policies exist (one each). | Exact SQL match; effect present |
| RC930 `20261127010000` | `181108a8a17ed3e3a0faca14ca49d97a7a57b296` | `submit_job_application_backend(uuid,uuid,text,text,text,text)` exists but has `search_path=public, pg_temp` and no source-required `FOR SHARE` row lock. | Function present; required concurrency effect absent |
| RC932 `20261127235334` | `47f58e7e1e9b8ba7edf51ea06182f8bcd2da2b8e` | `list_open_mantigo_rides_backend(uuid)` exists but lacks `is_anonymous IS DISTINCT FROM 'false'`; live `search_path=public`. | Function present; required confirmed-identity effect absent |

### 12.2 Re-counted migration classifications

The original 21-plus-four targeted tally was a preliminary checkpoint. Later sections 13–17 supersede it with a source-by-source total of **53 missing required effects** and **29 unresolved/partial** entries. RC928 and RC929 remain the only **2** exact full-file SQL matches in the 89-source required set.

At that checkpoint, the remaining **62** source migrations were not yet fully resolved by this exact-match plus targeted-absence inventory. This is not a claim that all 62 effects are absent: the 2026-11-24 per-source crosswalk already contains sampled PASS, PARTIAL, BLOCKED, and special outcomes, but those older read-backs need a migration-specific current refresh or approved equivalent-forward-effect proof before a final 2026-12-01 classification.

### 12.3 82-source crosswalk and 79-object current probe

The existing `docs/release/REQUIRED_82_MIGRATION_SOURCE_OBJECT_CROSSWALK_20261124.md` provides one row for each of the earlier 82 source migrations. Its 2026-11-24 status counts are 4 sampled PASS, 5 PARTIAL, 70 BLOCKED, and 3 special dispositions (RC440 dynamic historical effect, RC444 policy drift, and Qadam seed data effect present by idempotency key). These are historical dated findings, not all re-run on 2026-12-01.

A direct 2026-12-01 catalog probe of the 79 contract objects in `scripts/production/live-reconciliation-contract.mjs` returned **37 present / 42 absent**. This is a curated object-presence inventory, not a semantic or complete per-migration release pass.

### 12.4 Separate alias update

Beyond the three historical aliases in section 7, the reconciliation manifest documents five additional catalog-media source aliases, each with byte/MD5-equal statement evidence and `source_effect_verified=true`: 20261128070000→20261128070726, 20261128071000→20261128070924, 20261128072000→20261128071208, 20261128080000→20261128075601, and 20261128081000→20261128075604. These five are outside the 89-source required list; their target rows are already in the current 317-row ledger and require no duplicate rows or replay.

### 12.5 Updated disposition

**Still INCOMPLETE / BLOCKED.** Do not replay any source migration on Production. Keep the 317 existing ledger rows intact. Continue with the 62 not-fully-resolved source migrations and verify any semantically equivalent forward repairs before assigning a definitive source/effect classification.


---

## 13. Current 2026-12-01 refresh — additional source effects RC473–RC496 / policy families

This section adds current Production catalog evidence gathered after the previous report update. It distinguishes absent source-required policies/objects from objects that exist but have incompatible semantics.

### 13.1 RC473 — directory contact-consent foundation
Source blob: `19527558ca27c9483a0bf2685b4ee2c2c161ba0b`.

Current read-only checks:
- `public.directory_listing_contact_consents`: absent.
- `ux_directory_listing_contact_consents_active`: absent.
- `ix_directory_listing_contact_consents_listing`: absent.
- RLS/FORCE RLS flags: no table to inspect.

**Classification:** specific RC473 consent table/index effects are absent by direct catalog evidence.

### 13.2 RC479 and RC480 — public base-table read boundaries
Source blobs: RC479 `9b3e32d2bc471871b3fdad49de61a1d302e97334`; RC480 `a9b3e4266470f8e54a041ef7826d6de658c5e025`.

- RC479's source REVOKE has not taken effect: `has_table_privilege('anon','public.marketing_provider_profiles','SELECT') = true`. The later RC926 strict restrictive policy is also absent (see section 12).
- RC480's source requires revoke-all then an exact public column allowlist. Current effective anon SELECT permits **19/19** `digital_pages` columns and **10/10** `digital_page_sections` columns.

**Classification:** required source access-boundary effects absent by evidence. This is a live grant/column-scope observation; no data rows were selected.

### 13.3 RC482 and RC483 — Legal platform registry and atomic CMS
Source blobs: RC482 `a3eec0443620306af87702d3ad683c999a3e380b`; RC483 `928f743876ad7e2a70b6fef7159fa074de48b815`.

- RC482: `private.legal_is_admin()` and `private.legal_is_admin(uuid)` both exist as SECURITY DEFINER with empty search_path, but neither definition references `private.platform_admins`. The required `public.legal_assert_admin_backend(uuid)` is absent.
- RC483: both `public.legal_create_document_backend(uuid,text,text,text[],boolean,boolean,text[],text)` and `public.legal_create_draft_version_backend(uuid,uuid,integer,text)` are absent.

**Classification:** RC482 is present but contract-incompatible / required assertion effect absent; RC483's two required atomic creation RPCs are absent by exact-signature evidence.

### 13.4 RC488–RC493 — strict confirmed-identity policy guards

Source-specific named policy counts read directly from `pg_policies`:

| Source | Required policies | Current matching policies |
|---|---:|---:|
| RC488 Storage writes | 3 | 0 |
| RC489 financial SELECT | 15 | 0 |
| RC490 medical SELECT | 1 | 0 |
| RC491 support SELECT | 1 | 0 |
| RC492 InDrive writes/bid read | 4 | 0 |
| RC493 CRM/projects/notifications SELECT | 3 | 0 |

RC489's source target set is `commission_rules`, `commission_transactions`, `general_ledger`, `journal_entries`, `journal_entry_lines`, `payment_events`, `payment_financial_reconciliations`, `payment_intents`, `payment_provider_events`, `refund_transactions`, `settlement_attempts`, `settlement_transactions`, `subscription_payment_intents`, `wallet_accounts`, and `wallet_transactions`. RC493 targets `marketing_leads`, `marketing_projects`, and `notifications`.

The current policy inventory does contain older generic restrictive guards that use `COALESCE(..., 'false')` or equivalent default-false handling. Those are not substitutes for the new source's explicit positive-identity condition. For the sampled existing guard family, missing `is_anonymous` claims are treated as non-anonymous by the COALESCE default; the source migrations require explicit confirmed identity. No end-user row was read or tested.

**Classification:** all six migration-specific policy sets are absent by exact policy-name/table inventory; older generic guards may be present but are not the required source effects.

### 13.5 RC495 — Storage filename-policy forward repair
Source blob: `a8c220b4974deac4a73abdc9685480140d245b81`.

All five named Storage policies exist:
- `mnty_platform_brand_insert`
- `mnty_platform_brand_update`
- `mnty_platform_brand_delete`
- `mnty_profile_media_owner_insert`
- `mnty_profile_media_owner_update`

However, the three platform-brand policies still derive global authority from an active `user_memberships` SUPER_ADMIN row and use the old filename regular expression. This differs from the source's registry-root plus strict filename contract. The two profile-media policies still use the legacy COALESCE anonymous guard rather than a positive explicit confirmed identity guard.

**Classification:** effect physically present but semantically stale / contract-incompatible. Do not label absent and do not count as a successful source match.

### 13.6 RC496 — MantiGO accepted-bid invariant
Source blob: `73ecb2f9b14863ce56da604ae2508f44ec94d9ab`.

- `mantigo_bids_one_accepted_per_ride_idx`: absent.
- `accept_mantigo_bid_backend(uuid,text,text)`, `create_mantigo_bid_backend(...)`, and `lock_mantigo_fare_backend(uuid,text)` exist but all have `search_path=public`.
- The live definitions do not contain the source's serialization advisory lock.

**Classification:** functions present, but required unique acceptance invariant and serialization/search_path effects are absent or incompatible.

### 13.7 RC921 / RC922 — medical appointment state transition
The live `public.update_medical_appointment_status_backend(uuid,text,text)` exists, but its definition still uses `search_path=public, pg_temp`, broad tenant membership role matching, and does not enforce the exact assigned-provider profile identity and forward-only state-transition rules required by the RC921/RC922 source sequence.

**Classification:** current function exists but is a legacy/incompatible implementation. This is not absence of the function and not proof of either migration's complete effect.

## 14. Additional positive / partial physical-effect proofs

The following current catalog checks establish specific positive effects; they do not replace full behavioral E2E.

### RC113–RC116 control-center, employee, and business subscriber administration
Current source blobs:
- RC113 `cf0543e0d98838f17b638571ce9a9ef5707a25d5`
- RC114 `ba32cbd8786498200e1ef0844f4f8a23274074dc`
- RC115 `4e85088aa43eda4965a5539b617fadd3ab25d8a3`
- RC116 `ceea5f4756888d2d9a8ec01f2704d52eaca32b74`

Fresh 2026-12-01 catalog read-back:

- RC113 `platform_custom_roles` and `platform_role_assignments` exist, both RLS=true/FORCE RLS=true; anon/authenticated direct SELECT and INSERT are false. Two RC113 indexes are present and valid by catalog definition. Three custom-role RPCs exist as SECURITY DEFINER, empty search_path, anon EXECUTE=false/authenticated EXECUTE=true; each definition references `private.platform_admins`. The separate NULL-safe membership index `ux_user_memberships_user_business_branch_nullsafe` remains absent.
  - **Classification:** RC113 core physical/ACL effect proven another way; forward idempotency index still absent (partial).
- RC114 `business_job_positions` and `business_employees` exist, RLS=true/FORCE RLS=true; anon/authenticated direct SELECT/INSERT are false. Four source indexes are present. Employee list, position-upsert and employee-upsert RPC signatures exist as SECURITY DEFINER, empty search_path, anon EXECUTE=false/authenticated EXECUTE=true.
  - **Classification:** RC114 sampled schema/index/RPC/ACL effect proven another way. This does not prove tenant/branch adversarial runtime behavior.
- RC115 permission resolver, people, role-assignment, audit, and employee RPCs are present with SECURITY DEFINER, empty search_path, anon EXECUTE=false/authenticated EXECUTE=true. Global admin RPC bodies inspected in this batch reference `private.platform_admins`.
  - **Classification:** sampled RC115 physical and registry authorization effects proven another way; runtime caller matrix remains separate.
- RC116 list-businesses, manage-business and manage-membership RPC signatures are present with SECURITY DEFINER, empty search_path, anon EXECUTE=false/authenticated EXECUTE=true, and their current definitions reference `private.platform_admins`.
  - **Classification:** sampled RC116 physical and registry authorization effects proven another way; runtime mutation/audit behavior remains untested.

### RC451 — targeted advertisement search_path repair
Source blob: `37e7822e2f12c174a3dbfdfaebff81dfac520200`.

The exact seven-argument `get_mnty_targeted_advertisements(character varying,character varying,character varying,double precision,double precision,character varying,integer)` exists, is SECURITY DEFINER with empty search_path, and preserves anon/authenticated EXECUTE.

**Classification:** source effect proven another way by current function configuration/ACL. Its intentional public discovery boundary is preserved; this is not a blanket authorization failure.

### RC463 — trigger-only SECURITY DEFINER ACL hardening
Source blob: `83e9650c5be5bedbfe6ee113cb799abb96867031`.

Both `assign_default_owner_to_unowned_business()` and `capture_commission_rule_audit()` exist as SECURITY DEFINER and each is linked to an enabled trigger. PUBLIC/anon/authenticated/service_role EXECUTE are all false for both. However, only `capture_commission_rule_audit()` has empty search_path; `assign_default_owner_to_unowned_business()` remains `search_path=public, auth`.

**Classification:** ACL + enabled-trigger effect proven another way, with one remaining function-configuration mismatch (partial).

## 15. Corrected roll-up of source-level classifications

The 89 required source files have the following **mutually exclusive primary classifications** after the latest fresh Production checks:

| Primary classification | Count | Meaning |
|---|---:|---|
| Exact full-file SQL match | **2** | RC928 and RC929 exact source SQL aliases under alternate live ledger versions |
| Effect proven another way | **6** | RC113 foundation, RC114, RC115, RC116, RC451, and Qadam seed data; physical/configuration/data evidence, not full runtime E2E |
| Required effect absent or incompatible by direct evidence | **78** | At least one source-required effect in each file is absent or incompatible with the live contract; not every effect in the file is necessarily absent |
| Unresolved / partial | **3** | RC440 dynamic historical effect, RC463 partially matching trigger ACL/path state, and RC464B preflight execution history |
| **Total** | **89** | Full required manifest |

The 78 count comprises the prior 53 source files plus 20 freshly checked entries in section 19 and five further incompatible source contracts in section 22. The six alternative-effect proofs include RC113 foundation, RC114, RC115, RC116, RC451 and the Qadam seed data. The separate RC113 index migration remains in the absent group.

**Overall disposition remains BLOCKED / INCOMPLETE.** No Production migration was replayed; no Production schema/data/ACL/policy/ledger was changed.

## 16. Current 2026-12-01 refresh — financial, commission, payment, and MantiGO source contracts

This follow-on read-back inspected the exact source files for RC449A, RC450, RC467–RC471, and RC474–RC478, then queried the matching live PostgreSQL catalogs and function definitions. No database writes were performed.

| Migration | Current Production evidence | Classification |
|---|---|---|
| RC449A | None of the six required journal-entry columns (`entry_number`, `total_debit`, `total_credit`, `posted_at`, `updated_at`, `reversed_by_entry_id`) exist in `journal_entries`; `journal_entry_lines.line_number` is absent; `general_ledger_running_balance_lookup_idx` is absent. | Required schema effects absent by evidence |
| RC450 | `post_financial_journal_backend(uuid,jsonb,jsonb)` exists as SECURITY DEFINER, but its live path is `public`, and anon/authenticated/service_role EXECUTE are all false. Source requires the service-role-only execution boundary and reviewed path. Trigger function exists with enabled trigger, but it is not SECURITY DEFINER and remains `search_path=public`. | Partial base present; RC450 function path/ACL/trigger configuration contract not met |
| RC467 | Commission draft/preview functions exist. `mnty_commission_rule_drafts` references `is_platform_admin()` (the live helper is still membership-derived), not the source's canonical `mnty_can_platform_admin()`. `preview_commission_rule_draft` and `preview_commission_rule_resolution` use legacy membership-based authority; `preview_commission_backend` remains `search_path=public` and lacks the source branch-scope markers. | Functions present; platform-root/branch semantics incompatible |
| RC468 | Live claim/release/finalize functions exist only as `claim_digital_page_payment_intent_backend(uuid,uuid,text,text)`, `release_digital_page_payment_intent_claim_backend(uuid,uuid,text)`, and legacy four-argument `finalize_digital_page_payment_intent_backend(uuid,uuid,text,text)`. All retain `search_path=public, pg_temp`, anon EXECUTE false/authenticated true/service_role false. Required five-argument provider-bound finalizer is absent. | Partial legacy functions present; required provider-bound/service boundary not met |
| RC469 | All four exact shared callers exist, but `admin_create_global_ad`, `fulfill_digital_page_publish`, `review_mantigo_captain_application`, and `set_mantigo_financial_config_backend` still invoke `mnty_can_platform_admin()` and use non-empty paths (`public` or `public, pg_temp`). | Source empty-search-path caller effect absent |
| RC470 | Exact `process_verified_digital_page_payment_backend(uuid,text,text,text,boolean,numeric,text,text,text,jsonb)` exists, SECURITY DEFINER/service_role EXECUTE true, but `search_path=public, pg_temp`; source advisory lock, event-transaction mismatch guard, and provider-order guard markers are absent. | Function present; forward-repair concurrency/correlation effects absent |
| RC471 | Four MantiGO global administrative functions exist but retain `search_path=public` and use membership-derived global checks; the helper remains legacy and does not reference `private.platform_admins`. | Functions present; registry-root/empty-path repair absent |
| RC474 | `create_payment_intent_backend(character varying,uuid,numeric,character varying,character varying,character varying,character varying)` exists but uses `search_path=public, pg_temp`, has no explicit branch parameter or branch-mismatch guard. | Function present; exact business/branch authorization effect absent |
| RC475 | `process_verified_provider_payment(...)` exists as SECURITY DEFINER with service_role EXECUTE, but remains `search_path=public` and does not contain the source reconciliation mismatch guard. The failure/subscription processors remain absent as separately mapped by RC428–RC430. | Existing success processor is contract-incompatible; forward reconciliation guard absent |
| RC476 | `get_mantigo_captain_earnings_backend(uuid)` exists but remains `search_path=public`; its definition does not use `gross_amount` or `captain_net_amount` required by source. | Function present; current-ledger-column repair absent |
| RC477 | `list_mantigo_customer_rides_backend(uuid,text)` exists, `search_path=public`, and serializes bid rows using `to_jsonb(b)`; no ACCEPTED-only contact/vehicle masking logic is present. | Function present; privacy masking effect absent |
| RC478 | `list_open_mantigo_rides_backend(uuid)` exists, `search_path=public`, and its body lacks the source-required `verification_status='VERIFIED'` and `availability_status='AVAILABLE'` captain gate. | Function present; open-ride privacy eligibility gate absent |

The twelve migrations in this batch each have at least one specific source-required effect missing or incompatible. Their evidence is included in the final source-level roll-up in section 15.


## 17. Three separate source-file effect gaps verified during count reconciliation

These rows are in the required 89-source manifest and are distinct source files; they should not be silently collapsed into the neighboring migration that uses the same target object.

| Source file | Source blob SHA | Live read-back | Classification |
|---|---|---|---|
| `20261027090000_rc113_user_membership_business_scope_idempotency.sql` | `b068b3baf786691fcef7c1f2953710aa0f9bd006` | Exact source index `ux_user_memberships_user_business_branch_nullsafe` is absent (`to_regclass` = NULL). | Required index effect absent |
| `20261120193000_rc479_restrict_anonymous_auth_provider_profile_select.sql` | `fa69eb82ae46594f49f08f0d6389d2328ad65d45` | Policy `marketing_provider_profiles_confirmed_auth_select` absent (0 rows); anon raw SELECT remains granted. This is separate from RC479's earlier REVOKE file and RC926's stricter replacement. | Required policy effect absent |
| `20261126020000_preserve_marketing_service_image_provenance.sql` | `f5297f8d3c7bf96a818ee9f375407696417b50e3` | Required columns `marketing_services.image_url` and `image_source` and `mnty_default_image_url(text,text,text,text)` are absent. Its source UPDATE prerequisites are not met. | Required prerequisite/effect absent |

All three rows add three distinct source files beyond the preceding 50-source absence tally. Their source IDs and filenames are independent entries in the authoritative 89-file manifest. The final 89-source primary-classification totals are therefore **2 exact / 5 proven another way / 53 absent by evidence / 29 unresolved or partial**.


## 17. Current 2026-12-01 refresh — two additional source records separated from similarly named repairs

Two source files from the remaining list were rechecked separately to avoid conflating distinct migrations that share the RC113/RC117 product area:

- **`20261126020000_preserve_marketing_service_image_provenance.sql`** (source blob `f5297f8d3c7bf96a818ee9f375407696417b50e3`) is a distinct forward repair from the original `20261027070000_rc117_default_images_and_activity_admin.sql`. Its required `marketing_services.image_url` and `image_source` columns are absent; `public.mnty_default_image_url(text,text,text,text)` is absent; and all three expected default-image triggers (`mnty_business_default_images`, `mnty_catalog_item_default_image`, `mnty_marketing_service_default_image`) are absent. Classification: **specific forward-repair prerequisites/effects absent by evidence**. This is an additional source file, not the RC117 original already counted above.
- **`20261027090000_rc113_user_membership_business_scope_idempotency.sql`** (source blob `b068b3baf786691fcef7c1f2953710aa0f9bd006`) creates `ux_user_memberships_user_business_branch_nullsafe`. The exact index is absent from Production. Classification: **source-required uniqueness/idempotency effect absent by evidence**. The same absent index is also a prerequisite of RC472; the source-file classifications are distinct although they target the same required contract.

### Corrected latest roll-up
These two distinct sources are two of the three count-reconciliation rows enumerated in section 17. Section 18 gives the authoritative final primary classification; do not add these two again to the 53-source absent-effect total.


## 18. Final consistency correction — authoritative 89-source primary classifications

The final primary categories are mutually exclusive and include every source file in the authoritative `requiredReleaseMigrations` manifest:

| Primary classification | Count |
|---|---:|
| Exact full-file SQL match | **2** (RC928, RC929) |
| Effect proven another way | **5** (RC113 foundation, RC114, RC115, RC116, RC451) |
| At least one required source effect absent by direct evidence | **53** |
| Unresolved / partial | **29** |
| **Total** | **89** |

The 53 absent-effect rows include the initial 50-source targeted set plus three distinct source files: `20261027090000_rc113_user_membership_business_scope_idempotency.sql` (NULL-safe index absent), `20261120193000_rc479_restrict_anonymous_auth_provider_profile_select.sql` (strict restrictive policy absent while anonymous raw SELECT remains), and `20261126020000_preserve_marketing_service_image_provenance.sql` (required columns/helper/triggers absent).

The last section titled “two additional source records separated from similarly named repairs” documents two of those same three count-reconciliation rows (RC113 index and RC117 provenance forward repair); it does not create two further rows beyond the 53. RC479's restrictive forward-policy source is the third separate entry.

The 29 unresolved/partial entries include present-but-incompatible source contracts (e.g. RC495, RC921, RC922), older checkpoint findings requiring fresh per-source read-back, and partial/sampled effect proof. They are not 29 proven absent migrations. The five alternative-effect proofs are physical/configuration evidence only and do not substitute for runtime E2E.

**Task disposition:** still **INCOMPLETE / BLOCKED** until the 29 remaining partial/unresolved source entries each have a supported final classification and release gates are separately cleared. No Production migration, schema, data, ACL, policy, Edge function, or ledger mutation was performed in this session.


## 19. Current 2026-12-01 read-back of 20 previously unresolved migration effects

The following 20 source migrations were fetched and their expected effects were checked against current Production. Each has at least one source-required effect that is absent or not implemented by the live object/policy/grant. An existing object with an incompatible policy or body is recorded as an absent **required effect**, not as a missing object.

| Source migration | Source blob SHA | Current Production evidence | Classification |
|---|---|---|---|
| RC431 `20261009180000` | `428c12f2eeb9a24b01789f3663eea94bbed396d0` | Exact digital-page provider processor exists but path remains `public, pg_temp`; required advisory lock, event/transaction mismatch guard and provider-order mismatch guard are absent. | Required forward-repair effects absent |
| RC442 `20261010120000` | `a8579d1d8f8b4a2ef4c704e664f456a92a68c2a2` | `private.review_business_approval_atomic(uuid,character varying,character varying)` exists, but `approval_actions_member_insert` remains and authenticated direct INSERT on `approval_actions` remains true. | Direct-write removal effect absent |
| RC446 `20261010060000` | `6c74b9a5ff1973c085651bbcd4461b016e4a8697` | `list_open_mantigo_rides_backend(uuid)` still uses `search_path=public`; source-required `MANTIGO_CAPTAIN_PROFILE_REQUIRED` gate absent. | Required open-ride access boundary absent |
| RC444 `20261010140000` | `d14ac0da78a4080c02d59b12b5496dae244d21a0` | Both CRM manager policies exist, but current `marketing_leads` / `marketing_provider_profiles` predicates use broad active membership roles and do not bind the row to `requester_business_id` / `business_id` as the source requires; they also lack the explicit MNTY-PLATFORM full-control root predicate. | Policy names present, required business-scoped effect absent |
| RC447 `20261010150000` | `49885338ae9555b8e6467cb647ce54a7de7f9714` | `matrimony_profiles` and SELECT policy exist, but both source RPCs `matrimony_discover_profiles_backend(integer,text,text)` and `matrimony_get_unlocked_contact_backend(uuid)` are absent. | Required backend privacy RPCs absent |
| RC448 `20261010161000` | `5387b8eb792cd1313557e89f8973eb76a3ba0006` | All five requested create/respond/unlock/discover/get Matrimony RPC names are absent; `matrimony_requests_active_pair_unique` is absent. The contact-unlock unique index is present. | Required lifecycle RPC / active-pair uniqueness effects absent |
| RC452 `20261010210000` | `bf60826008dbcb96316765a702c994097b5ee31f` | `Assigned providers view assigned marketing leads` policy is absent; current CRM manager policies remain broader than the tenant/business-scoped source predicates. | Required assigned-provider / CRM scope effects absent |
| RC453 `20261010220000` | `26e065c7c74dc35b977d7adbbca3d4c91d36a6d4` | `marketing_campaigns` and `marketing_campaign_participants` tables are absent; the three required campaign backend RPC signatures are absent. | Required schema and backend effects absent |
| RC525 `20261014230000` | `ca0ad8abae19711c2dd4d7ed75b199341d11184e` | Policy `digital_page_products_platform_admin_write` on `digital_page_products` is absent. | Required admin-write policy absent |
| RC456 `20261011010000` | `26dcc38115863d3faff7227b2886cfaaa57507e1` | All source-required service_role grants are false: SELECT on smm_admins/providers/wallets; SELECT+INSERT+UPDATE on smm_services/orders; INSERT on smm_order_events. The expected denials on anon/authenticated and RPC-only credential/wallet-transaction tables remain, but the required positive service_role allowlist is missing. | Required service-role grant effects absent |
| RC481 `20261118220000` | `92778cabbcc104eb3a2a6e512c2aea712b0c39f2` | Every source-listed service_role column privilege checked is false across legal_documents, legal_document_versions, legal_requirements, user_consents and consent_audit_log (all 57 expected read/insert column grants). | Required Legal Edge column-grant effects absent |
| RC487 `20261120220000` | `b7156fb9dee30d6f63833325bb7f27789fd03893` | `public.smm_bootstrap_first_admin()` still exists and `auth.users.trg_smm_bootstrap_admin` remains enabled; `service_role` lacks the source-required SELECT on `public.smm_admins`. | Bootstrap-removal / allowlist grant effects absent |
| RC494 `20261120290000` | `ac287d8b308ec81897b43dfdcf175c9934a4b588` | Settlement writer exists SECURITY DEFINER/service_role-only, but path is `pg_catalog, public`, its body does not reference `private.platform_admins`, helper path is `public, pg_temp`, and `settlement_transactions_business_id_idx` is absent. | Registry-root, empty-path and index effects absent |
| RC465 `20261114010000` | `73b773626fc319b5c4f9dc18bb52cadd4cf7876a` | RLS/FORCE and read-only client grants exist, but current `orders_member_select`, `orders_provider_select_own_business`, and order-history membership predicates do not enforce the source's exact business + branch scope. Current policy checks found no branch_id binding in those predicates. | Required order-read business/branch scope absent |
| RC466 `20261114020000` | `27b84dbff8424df8b57bb049ce24d9d8cc6bc05d` | Tables retain RLS/FORCE and expected read grants, but `businesses_member_select` has no business_id binding, `branches_member_read` has no business_id binding, and `branches_super_admin_write` does not call `mnty_can_platform_admin()`; inventory/warehouse membership policies remain tenant-wide. | Required business/branch and canonical platform-root policy effects absent |
| RC102 `20261023020000` | `d027d4303d187b641e9fba3d8b26ad5505bb3407` | Authenticated INSERT/UPDATE/DELETE on `marketing_provider_services` are all false; source grants are missing. | Required owner UI write-grant effects absent |
| RC103 `20261023030000` | `000cc51d2224ff8756b61706ab88804d9e23495e` | `update_order_status_backend` exists, but the live body selects only membership role/business_id and allows OWNER/ADMIN without requiring both business_id and branch_id to be NULL; operational roles are not checked against exact order.branch_id. Source `v_membership_branch` and branch-equality contract are absent. | Required exact branch-scope effect absent |
| RC104 `20261023040000` | `fe7e20ace6a609fe4e50854f5b2def32aca5961a` | Live `create_order_backend` lacks the source's customer/business/branch comparison for an existing idempotency key and does not raise `IDEMPOTENCY_KEY_CONFLICT`. | Required idempotency scope effect absent |
| RC105 `20261023050000` | `b0724e0b6e0ea4056692e7bfd964f157313a6035` | Live `create_order_backend` contains no `auth.role()='service_role'` exception; despite service_role-only EXECUTE, the source-required Edge service-role identity path is absent. | Required service-role identity exception absent |
| RC106 `20261023060000` | `ac78be1fd3e2f43416b0c157d54531d3a7490769` | Live `update_order_status_backend` still requires `auth.uid()=p_user_id` with no `auth.role()='service_role'` bypass; service_role-only EXECUTE therefore lacks source-required actor identity bridge. | Required service-role identity exception absent |

### RC464B preflight-only migration remains unresolved

Source `20261113220000_rc464b_orders_select_policy_preflight.sql` is deliberately read-only: it executes catalog predicates and raises on mismatches but creates no durable object or policy. The current Production catalog happens to satisfy its counted permissive policy-set preconditions (3 authenticated orders SELECT policies and 2 order-history SELECT policies). That current predicate pass is not proof that the preflight migration was executed; no persistent artifact or exact ledger ID identifies execution. Keep its execution history **unresolved**, not “effect absent.”

### RC103 / RC104 / RC105 / RC106 distinction

These four migrations are separate source contracts over two shared functions:
- RC103 requires exact branch-level membership matching in `update_order_status_backend`; it is absent even though tenant/business membership checks exist.
- RC106 adds the explicit verified service-role actor path to the same status function; that later branch is also absent.
- RC104 requires idempotency replay to reject customer/business/branch key reuse in `create_order_backend`; that guard is absent.
- RC105 adds the verified service-role Edge caller path to the same create function; that role-specific exception is absent.
Do not infer completion of a later source contract from presence of the function or an earlier migration's business logic.

## 20. Qadam seed migration — current data effect proven another way

Source `20261027093000_add_qadam_alsaad_homewares_store.sql` (blob SHA `7079bf2db9bda37aa15a155d2e53f0e1a5f7afa9`) was checked with a fresh aggregate-only SELECT against the keyed business record. Current result:
- Business record present and ACTIVE.
- Active OWNER membership exists.
- Expected main branch exists and is ACTIVE.
- 15 active catalog items.
- 12 active price rows with no effective_to.

This proves the requested data effect is currently present despite the source migration ID being absent. It is now classified **effect proven another way**, not unresolved or absent. No owner IDs or customer rows were selected.

## 21. Final primary classification — supersedes section 18's earlier 2/5/53/29 checkpoint

After the 20 current source-effect absences and the fresh Qadam data-effect proof, the mutually exclusive current primary categories across all 89 required source files are:

| Primary classification | Count |
|---|---:|
| Exact full-file SQL match | **2** |
| Effect proven another way | **6** (RC113 foundation, RC114, RC115, RC116, RC451, Qadam seed data) |
| At least one required source effect absent by direct evidence | **73** |
| Unresolved / partial | **8** (RC440, RC441, RC449, RC463, RC464B, RC495, RC921, RC922) |
| **Total** | **89** |

The 20 newly added absence classifications are distinct files within the original unresolved bucket. The six alternative-effect proofs are physical/configuration/data evidence only; they do not replace full runtime E2E. The eight remaining entries are not proven absent: RC440 needs dynamic effect mapping; RC441/RC449 overlap later helper hardening and need lineage attribution; RC463 is partial; RC464B is a read-only preflight with no execution artifact; RC495/RC921/RC922 are present but semantically stale/incompatible.

**Overall task status: INCOMPLETE / BLOCKED.** Do not replay migrations on Production or change its ledger/schema/data/policies/ACL/Auth/Edge state.


## 22. Current 2026-12-01 refresh — five further source contracts and three residual classifications

A fresh read-only query was applied to five source files that had remained in the earlier unresolved bucket. All five have a specific required effect missing or incompatible in current Production.

| Source | Source blob SHA | Current Production read-back | Classification |
|---|---|---|---|
| RC441 `20261010030000` | `2f8d6fa23f41df934069d29d110f783cf623f2a2` | `mnty_can_platform_admin()` still delegates to legacy `mnty_can('admin',NULL,NULL,NULL)` and remains `search_path=public, pg_temp`. The four MantiGO admin RPCs checked all retain non-empty search paths. The source's explicit active `MNTY-PLATFORM` SUPER_ADMIN + `scope=PLATFORM` + `full_control` condition is not present. | Required platform-scope effects absent/incompatible |
| RC449 `20261010170000` | `41b9a07b4ec03f3672fa53ade8dd6417aa44d273` | The same current helper and same four RPC paths remain incompatible with the RC449 source contract; current helper still calls the legacy unscoped `mnty_can()`. | Required platform-scope effects absent/incompatible |
| RC495 `20261121020000` | `a8c220b4974deac4a73abdc9685480140d245b81` | All five named Storage policies exist, but none of the three platform-brand policies references `mnty_can_platform_admin()`; the two profile-media policies lack the source's positive explicit confirmed-identity condition (`IS DISTINCT FROM`). | Policies present but required registry-root / strict-identity semantics absent |
| RC921 `20261123010000` | `fd2710056a3914137fca40a14b18a8520b843218` | The status RPC exists but remains `search_path=public, pg_temp`; no assigned-provider profile guard or forward-only status transition guard appears in the live body. | Required appointment state-machine effects absent/incompatible |
| RC922 `20261123221950` | `39b0136f5a938aa437ab3b73c5864dc74857e3d1` | The same live status RPC remains on the legacy definition/path and lacks RC922's tenant-wide SERVICE_PROVIDER check for the caller's own active profile in the exact appointment business. | Required forward-replacement effects absent/incompatible |

### Residual records

- **RC440 `20261010020000` — unresolved historical dynamic effect.** The migration is a read-only DO block that changes every exposed public SECURITY DEFINER routine whose path is exactly `public` to `public, pg_temp`. Current catalog snapshot: 30 exposed SECURITY DEFINER functions remain on exactly `search_path=public`, while 17 exposed functions are on `search_path=public, pg_temp`. The current names/configurations do not prove the historical candidate set at RC440's execution time, nor which later routines were created or changed afterward. Keep the source's execution/effect lineage unresolved; do not infer it from present-day counts alone.
- **RC463 `20261031100000` — partial.** Both source trigger functions exist; both are attached to enabled triggers (`trg_assign_default_owner_to_unowned_business` on `businesses`, and `trg_commission_rules_audit` on `commission_rules`). PUBLIC/anon/authenticated/service_role EXECUTE are false for both. `capture_commission_rule_audit()` has empty search_path, but `assign_default_owner_to_unowned_business()` remains `search_path=public, auth`. ACL/trigger effect is present; function-path hardening is partial.
- **RC464B `20261113220000` — preflight conditions currently pass, execution history unresolved.** The read-only preflight source requires orders/history RLS=true, authenticated SELECT on both tables, exactly three permissive SELECT policies on orders (all three expected names/roles), and exactly two permissive SELECT policies on order_status_history (both expected names/roles). Current catalog counts are 3/3 and 2/2 with RLS and SELECT grants present. Because RC464B deliberately creates no persistent object, this proves the current predicate set passes, not that the migration itself historically executed.

### Latest mutually exclusive primary roll-up

| Primary classification | Count |
|---|---:|
| Exact full-file SQL match | **2** |
| Effect proven another way | **6** |
| Required effect absent or incompatible by direct evidence | **78** |
| Unresolved / partial | **3** |
| **Total** | **89** |

The three residual entries are RC440, RC463 and RC464B. This supersedes section 21's earlier 2/6/73/8 checkpoint. The 78 absent/incompatible files include five newly refreshed source contracts from this section, as well as the 20 entries in section 19. Do not replay any source migration on Production.


## 22. Current read-back of five remaining sources with incompatible live function/policy contracts

The following source files were rechecked against their full source definitions and current Production catalog/function bodies. Each is moved from unresolved/partial to **required source effect absent or incompatible by direct evidence**:

| Source migration | Source blob SHA | Current Production evidence | Classification |
|---|---|---|---|
| RC441 `20261010030000` | `2f8d6fa23f41df934069d29d110f783cf623f2a2` | Source requires `mnty_can_platform_admin()` to require an active MNTY-PLATFORM SUPER_ADMIN with `scope=PLATFORM` and `full_control=true`, with empty search_path, and uses this helper for four MantiGO global RPCs. Live helper still delegates to `mnty_can('admin',NULL,NULL,NULL)`, has `search_path=public, pg_temp`, and live global RPCs remain on `search_path=public` without the source helper guard. | Required platform-scope / empty-path caller effect absent |
| RC449 `20261010170000` | `41b9a07b4ec03f3672fa53ade8dd6417aa44d273` | Same source-required platform-root predicate and four caller path/guard requirements are not present in current function bodies/configuration. | Required MantiGO platform-admin scope effect absent |
| RC495 `20261121020000` | `a8c220b4974deac4a73abdc9685480140d245b81` | All five named Storage policies exist, but all three platform-brand policies still use active user_memberships SUPER_ADMIN rather than `mnty_can_platform_admin()`; filename patterns remain the previous regex. Provider media INSERT/UPDATE still use COALESCE default-false claim checks rather than source's explicit `is_anonymous IS FALSE`. | Policies present; all source-required predicate repairs absent |
| RC921 `20261123010000` | `fd2710056a3914137fca40a14b18a8520b843218` | Current medical status RPC is `search_path=public, pg_temp`; `ASSIGNED_PROVIDER_REQUIRED`, provider owner/profile match, and forward-only transition matrix are all absent. | Required assigned-provider/state-machine effect absent |
| RC922 `20261123221950` | `39b0136f5a938aa437ab3b73c5864dc74857e3d1` | Current RPC allows a NULL-business SERVICE_PROVIDER membership in one predicate, but does not verify the same user's active owned provider profile and does not match the source assigned-profile binding; forward transition matrix remains absent and path remains `public, pg_temp`. | Required tenant-wide provider compatibility/assigned-profile guard incomplete |

## 23. Final primary classification — supersedes earlier 2/6/73/8 checkpoint

After those five source-specific contract checks, the mutually exclusive current primary categories across all 89 required source files are:

| Primary classification | Count |
|---|---:|
| Exact full-file SQL match | **2** |
| Effect proven another way | **6** (RC113 foundation, RC114, RC115, RC116, RC451, Qadam seed data) |
| At least one required source effect absent or incompatible by direct evidence | **78** |
| Unresolved / partial | **3** (RC440, RC463, RC464B) |
| **Total** | **89** |

Why three remain unresolved:
- **RC440** is a dynamic one-time DO block. Current Production has 30 public SECURITY DEFINER functions still with bare `search_path=public`, while 17 exposed functions use `public, pg_temp`; this proves partial/currently divergent state but does not identify which functions qualified at the original execution time or whether newer functions were created later.
- **RC463** has both target trigger functions and enabled triggers with PUBLIC/anon/authenticated/service_role EXECUTE revoked; one function has empty path while `assign_default_owner_to_unowned_business()` remains `search_path=public, auth`. Partial/mismatch, not wholly absent.
- **RC464B** is a read-only preflight and leaves no durable artifact. Its current predicate counts pass, but there is no exact ledger ID or persistent effect proving it ran.

**Task remains INCOMPLETE / BLOCKED.** No Production migration replay, ledger repair, schema/data/ACL/policy/Auth/Edge mutation was performed.
