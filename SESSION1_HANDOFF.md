لم تكتمل مهمة الجلسة 1

# SESSION1_HANDOFF — اختبار كتالوج DEMO

تاريخ الفحص: 2026-12-01
المستودع: islamnagy2022-eng/MantiqatiX
الفرع الأساسي المطلوب: main
PR محل المراجعة: #1234
فرع PR: fix/catalog-api-business-branch-scope-20261130
رأس PR الذي فُحص: 9f45c6141136a675857cb42126a900d5ef4bc909

## حدود العمل والسلامة
- فُحصت ملفات المشروع وحالة PR ونتائج CI، ثم أجريت استعلامات قراءة فقط على مشروع Supabase DEMO المحدد.
- مشروع قاعدة البيانات المستخدم للفحص: MantiqatiX-DEMO، project ref lkijdgqanbqjudiducjt، الحالة ACTIVE_HEALTHY.
- لم يتم الاتصال بقاعدة الإنتاج MANTIQATIX FINAL لإجراء الاختبارات.
- لم تُنفذ أي كتابة في قواعد البيانات، أو ترحيلات، أو نشر Edge Functions، أو دمج PR.
- لم تُعدّل ملفات التطبيق أو اختبارات المشروع.

## ما تم فحصه
1. بيانات المستودع: المستودع عام، والفرع الافتراضي main.
2. PR #1234: مفتوح وغير مدمج، والـ head هو 9f45c6141136a675857cb42126a900d5ef4bc909.
3. وصف PR وتغييرات الملفات ذات الصلة: فصل قراءة الكتالوج الخاص بالموظف عن قراءة العميل العامة، وربط الصلاحيات بالهوية والـ tenant والشركة والفرع والدور.
4. README.md وdocs/PROJECT_CONTINUITY.md وdocs/SESSION_LOG.md.
5. تشغيلات GitHub Actions المرتبطة برأس PR؛ النتائج المعروضة في الاستعلام كانت SUCCESS للتشغيلات المدرجة، ومنها Legacy Catalog Module Validation وPrimary Catalog Frontend Validation وDeploy MantiqatiX Web. هذه نتائج CI وليست اختبار دخول تفاعلي على DEMO.
6. جداول DEMO وأعداد السجلات في businesses وbranches وuser_memberships وcatalog_items وcatalog_item_prices وorders.

## نتائج قاعدة بيانات DEMO
استعلامات SELECT للقراءة فقط أعادت:
- businesses: 0
- branches: 0
- user_memberships: 0
- catalog_items: 0
- catalog_item_prices: 0
- orders: 0

توجد جداول الكتالوج الأساسية في المخطط، لكن لا توجد بيانات أو عضويات واقعية تكفي لاختبار رحلة المالك والموظف والعميل.

## ما أُنجز
- مراجعة حالة المستودع وPR #1234 وآخر سياق الاستمرارية.
- التحقق من هوية مشروع DEMO وحالته.
- التحقق من أن جداول الأعمال والعضويات والكتالوج والأسعار والطلبات الستة فارغة.
- حفظ هذا التسليم على فرع منفصل: test/catalog-demo-session1-handoff-20261201.

## ما لم يكتمل
لم تُنفذ الاختبارات التفاعلية التالية لغياب بيانات DEMO:
- إنشاء كتالوج وتعديله ومعاينته كمالك.
- التحقق من حدود صلاحيات الموظف.
- التحقق من تجربة العميل.
- اختبار إبقاء الكتالوج غير منشور، والتحقق من عدم ظهوره للعامة.
- اختبار الرابط العام وQR على كتالوج منشور وغير منشور.
- إعادة تشغيل اختبارات التطبيق محليًا أو على متصفح موصول ببيانات DEMO.
- إصلاح عيب محدد أو إعادة اختباره؛ لم يُثبت عيب قابل لإعادة الإنتاج في هذه الجلسة.

## الاختبارات ونتائجها
- GitHub Actions المرتبطة برأس PR: التشغيلات التي أعادها الاستعلام مكتملة بنجاح، بما فيها التحقق الخاص بالكتالوج والتحقق الأساسي للواجهة. يلزم الرجوع إلى تفاصيل الوظائف إذا احتاجت الجلسة التالية سجلات الخطوات.
- SQL للقراءة فقط: نجح استعلام تعداد السجلات وأثبت أن الجداول الستة أعلاه فارغة.
- اختبار E2E مباشر بحسابات DEMO: لم يُنفذ لعدم وجود عضويات أو بيانات اختبار.
- لا توجد نتائج نجاح أو فشل مزعومة لاختبارات الرابط وQR أو صلاحيات الأدوار.

## الملفات المتغيرة
- أُضيف هذا الملف فقط: SESSION1_HANDOFF.md
- لا توجد تغييرات في ملفات التطبيق أو قاعدة البيانات.
- الملف موجود على الفرع test/catalog-demo-session1-handoff-20261201، ولم يُدمج في main أو PR #1234.

## العيوب والعوائق المتبقية
1. DEMO خالية من بيانات الأعمال والعضويات والكتالوج والأسعار والطلبات، وبالتالي لا يمكن إجراء اختبار أدوار واقعي.
2. لا تتوفر في سياق هذه الجلسة بيانات اعتماد آمنة لحسابات DEMO منفصلة للمالك والموظف والعميل.
3. لا يوجد إثبات مباشر هنا أن مسار الكتالوج غير المنشور محجوب على مستوى الطلب العام؛ يجب اختبار ذلك بعد تجهيز بيانات تجريبية.
4. لا يُعتبر نجاح CI بديلًا عن اختبار E2E بحسابات فعلية.

## الخطوة التالية الدقيقة
على الجلسة التالية:
1. راجع هذا الملف وPR #1234 ورأسه الحالي قبل المتابعة.
2. جهّز بيانات اختبار قابلة للتخلص داخل DEMO فقط، باستخدام مسار seed/fixture موجود ومراجعته أولًا؛ لا تنفذ ترحيلات ولا تغييرات إنتاجية. إذا كان إنشاء البيانات يتطلب صلاحيات أو موافقة غير متاحة، توقف وسجّل العائق بدل استخدام الإنتاج.
3. أنشئ/تحقق من حسابات DEMO منفصلة للمالك والموظف والعميل مع عضويات دقيقة لنفس الشركة والفرع.
4. نفذ اختبارات إنشاء/تعديل/معاينة، وفحوص السماح والمنع لكل دور، وحالة DRAFT، ثم اختبر الرابط وQR من جلسة عامة غير مسجلة الدخول.
5. احفظ الأدلة والنتائج في هذا الملف بعد كل مرحلة، ثم أصلح فقط العيوب القابلة لإعادة الإنتاج ضمن نطاق الكتالوج وأعد الاختبارات ذات الصلة.
6. لا تدمج PR ولا تلمس الإنتاج.

## ما يلزم للجلسة الخامسة
- مراجعة نتائج الاختبار التفاعلي وأدلة الحجب العام للكتالوج غير المنشور.
- التأكد من أن العيوب الحرجة أُصلحت وأعيد اختبارها، وأن نتائج CI على رأس التغيير النهائي مكتملة.
- استكمال أي اختبارات بقيت معلقة، ثم إصدار قرار جاهزية مدعوم بالأدلة. لا تُعلن اكتمال الجلسة أو جاهزية الإنتاج اعتمادًا على هذا التسليم وحده.


---

## استكمال الجلسة — 2026-12-01

### إعادة التحقق من حالة الكود وPR
- `main` الحالي الذي تمت قراءته: `dc9bcf05658692f17a65e614d6cc27c883a1e78a`.
- PR #1234 ما زال OPEN وغير مدمج، ورأسه `9f45c6141136a675857cb42126a900d5ef4bc909`.
- مقارنة الفرع بفرع main: `ahead_by=98`, `behind_by=0`.
- رأس PR لم يتغير في إعادة القراءة. لم يُدمج PR ولم يُنشر منه شيء إلى Production.

### أدلة اختبارات CI الإضافية
- Primary Catalog Frontend Validation: run `46556662535` — جميع الوظائف الثلاث المكتملة SUCCESS:
  - build: SUCCESS.
  - professional_dashboard_employee_rbac_postgres: SUCCESS.
  - professional_dashboard_browser_e2e: SUCCESS.
- Legacy Catalog Module Validation: run `46556662137` — SUCCESS، بما في ذلك source validation وpublic catalog API contract smoke check.
- Deploy MantiqatiX Web: run `46556662174`:
  - validate: SUCCESS، وتضمنت خطواته authenticated catalog business/branch scope، smoke test للكتالوج العام، وdesktop/mobile preview.
  - deployed-origin-redirect-regression: SUCCESS.
  - validate_public_only وdeploy: SKIPPED لأن التشغيل على PR؛ لم يحدث نشر Pages من هذا التشغيل.
- اختبار المتصفح في Primary Catalog يستخدم سيناريوهات/اعتراضات API تجريبية. تأكيد QR فيه يطابق رابط المتجر الدائم، لكنه لا يثبت تسجيل الدخول على حسابات DEMO أو مسح QR من جهاز خارجي.

### حالة بيانات DEMO بعد إعادة التحقق
المشروع `MantiqatiX-DEMO` (`lkijdgqanbqjudiducjt`) حالته `ACTIVE_HEALTHY`. يوجد tenant واحد نشط `MNTY-PLATFORM`، ومستخدم Auth واحد، لكن عدد `user_memberships` يساوي صفرًا.
الأعداد المؤكدة بعد تنظيف السجل المؤقت:
- businesses: 0
- branches: 0
- user_memberships: 0
- catalog_items: 0
- catalog_item_prices: 0
- orders: 0

تم إنشاء سجل نشاط تجريبي غير نشط باسم/رمز مخصص للجلسة فقط داخل DEMO ثم حذفه بنجاح. أعاد استعلام ما بعد الحذف عدّاد businesses إلى صفر، وأعادت إعادة القراءة تأكيد أن الجداول الستة كلها ما زالت صفرًا. لا توجد بيانات اختبار متروكة.

### مراجعة الكود المنشور في DEMO
- `catalog-admin` الإصدار 1: ACTIVE، و`verify_jwt=true`. فحص المصدر المنشور يثبت التحقق من المستخدم، وحصر العضويات النشطة للمستخدم، وربطها بالـ tenant/business/branch، وتطبيق قوائم أدوار منفصلة للقراءة والكتابة مع قيود permissions. مسار `ITEM_UPSERT` يستدعي `upsert_catalog_item_backend`.
- `public-catalog` الإصدار 2: ACTIVE، و`verify_jwt=false`. المصدر المنشور يتحقق أولًا من أن النشاط ACTIVE، ثم من أن `settings.catalog_public_enabled === true`؛ خلاف ذلك يرجع `CATALOG_NOT_PUBLISHED` بحالة 404. كما يتحقق من وجود ملف مزود نشط وفرع نشط قبل عرض العناصر.
- `api` الإصدار 1: ACTIVE، و`verify_jwt=false` على مستوى بوابة Edge، لكن الكود يفرض Bearer token ويستدعي `auth.getUser(token)` ويرفض المستخدم غير المصادق أو مجهول الهوية. GET `/api/v1/catalog` يستخدم شرط الموظف المحدد بنطاق الشركة/الفرع أو مسار العميل الصريح بدور CUSTOMER.
- ملاحظة parity: نسخة `api` المنشورة تضم helper محليًا وتنفذ تصفية أسعار العميل داخل المسار، بينما مصدر PR يستورد helper مشتركًا ويستدعي دالة التصفية المشتركة. تم التحقق من وجود أسماء/سلوكيات الحماية الأساسية في النسخة المنشورة، لكن التطابق الحرفي بين ملف المصدر المنشور وملف PR غير مثبت؛ لا تعتبر هذه الجلسة فحص parity كاملًا.

### ما أمكن وما لم يمكن اختباره
- مراجعة source gates لحالة عدم النشر: مكتملة.
- اختبار رفض سجل النشاط غير النشط ببيانات DEMO عبر إنشاء مؤقت: تم تجهيز سجل الاختبار وحذفه، لكن لم يثبت رد HTTP للدالة.
- استدعاء Supabase Edge Function مباشرة لتعريض رد HTTP لم ينجح من بيئة التنفيذ الحالية: تعذر DNS في container، كما لم تتمكن أداة الويب من فتح endpoint. لذلك لم تُسجل نتيجة HTTP على أنها PASS.
- اختبار حالة ACTIVE + غير منشور بقي غير منفذ؛ Trigger `legal_gate_business_activation` يمنع تفعيل نشاط جديد إلا بعد وجود OWNER membership نشطة واجتياز `legal_assert_action`. لم يتم تجاوز هذا الحاجز.
- لم تُنشأ Auth accounts؛ لا يوجد في اتصال Supabase المتاح إجراء Auth Admin لإضافة مستخدمين، ولم تتم كتابة صفوف مباشرة في `auth.users`.
- لا تزال الرحلات الحقيقية للمالك والموظف والعميل، وتعديل/معاينة الكتالوج بحساب فعلي، ومسح QR، والتحقق الفعلي من HTTP 404 للكتالوج غير المنشور غير منفذة.

### الملفات والتغييرات
- تم تحديث هذا الملف فقط على فرع `test/catalog-demo-session1-handoff-20261201`.
- لا تغييرات على كود التطبيق أو Edge Functions أو مخطط قاعدة البيانات.
- لم تُنفذ ترحيلات أو تغييرات على Production، ولم يتم دمج PR.

### العائق الحالي والخطوة التالية الدقيقة
العائق لم يعد نقص سيناريوهات الاختبار؛ بل عدم توفر حسابات Auth منفصلة بصلاحيات صحيحة في DEMO وآلية مسموحة لإنشائها مع اجتياز بوابة تفعيل النشاط. المطلوب قبل إعلان الاكتمال:
1. توفير مسار Auth provisioning معتمد في مشروع DEMO أو اعتماد حسابات اختبار منفصلة موجودة مع بيانات الدخول من مالك المشروع.
2. تهيئة owner وemployee وcustomer كحسابات مستقلة وعضويات نشطة، مع owner صالح لتفعيل نشاط DEMO وفق legal gate.
3. نشر/استخدام fixture نشاط تجريبي في DEMO فقط، ثم اختبار CATALOG_READ وITEM_UPSERT كمالك، وقراءة الموظف والمنع من التعديل عند read-only، وقراءة العميل مع/بدون CUSTOMER membership.
4. اختبار public-catalog HTTP response على نشاط ACTIVE منشور وآخر غير منشور، والتحقق من منع العناصر والأسعار غير المصرح بها.
5. إكمال اختبار QR بفتح الرابط الناتج من جلسة عامة ومسحه فعليًا؛ توثيق الرابط ورمز الاستجابة دون كشف أي أسرار.
6. إعادة اختبار الكود على رأس PR النهائي وتوثيق جميع النتائج قبل تسليم الجلسة الخامسة.

**الحالة النهائية للجلسة ما زالت: لم تكتمل مهمة الجلسة 1.**


---

## إعادة قراءة رأس PR قبل إغلاق الجلسة — 2026-12-01
- ظهر أثناء المتابعة تحديث جديد على PR #1234: الرأس الحالي أصبح `aad1aad427ed397815c49707c2057fd0a585da22` بدل `9f45c6141136a675857cb42126a900d5ef4bc909`.
- فحص commit الجديد يثبت أن الإضافة الوحيدة مقارنة بالرأس السابق هي `SESSION2_HANDOFF.md`، أي أنه تحديث توثيقي لا يغير كود الكتالوج الذي سبق فحصه.
- `main` ما زال `dc9bcf05658692f17a65e614d6cc27c883a1e78a`; PR ما زال OPEN وغير مدمج، ومقارنة الفرع ما زالت ahead 98 / behind 0.
- Vercel bot حدّث حالة Preview للرأس الجديد إلى READY. هذا يثبت جاهزية بناء Preview فقط ولا يثبت E2E بحسابات DEMO.
- CI على الرأس الجديد:
  - Legacy Catalog Module Validation `46564533483`: SUCCESS.
  - Deploy MantiqatiX Web `46564533656`: SUCCESS كسير عمل PR؛ لا يعني نشر Production.
  - باقي workflows في الاستعلام: SUCCESS.
  - Primary Catalog Frontend Validation `46564533499`: ما زال IN_PROGRESS عند آخر قراءة.
  - داخل Primary Catalog: build SUCCESS، وemployee RBAC PostgreSQL SUCCESS، بينما professional-dashboard browser E2E ما زال IN_PROGRESS في خطوة تشغيل فحوص المتصفح.
- لذلك نتائج Primary Catalog التي انتهت بنجاح على الرأس السابق لا تُستعمل بديلًا عن فحص E2E النهائي على الرأس الجديد. الجلسة ما زالت غير مكتملة.

### الخلاصة التشغيلية
لا توجد تغييرات مطلوبة في كود التطبيق مثبتة من هذه الجلسة، ولا يوجد أساس آمن لإكمال رحلات المالك/الموظف/العميل دون حسابات Auth منفصلة ومسار تهيئة DEMO معتمد. يستمر الحظر على دمج PR إلى أن تنتهي جميع فحوص الرأس الحالي وتكتمل اختبارات Auth الفعلية المطلوبة.


---

## تحديث رأس PR رقم 2 — 2026-12-01
- إعادة قراءة PR #1234 أعادت الرأس الحالي `428e6bf4e34612283301e435c8deb38d017eb8d5`، والـbase ما زال `dc9bcf05658692f17a65e614d6cc27c883a1e78a`.
- PR ما زال OPEN / غير مدمج. الفرع ahead بمقدار 100 commit وbehind بمقدار صفر.
- الـcommit الجديد `428e6bf4` يعدّل ملف `SESSION2_HANDOFF.md) فقط؛ لا يغيّر كود الكتالوج مقارنة بالرأس السابق.
- حالة CI على هذا الرأس عند آخر قراءة:
  - Primary Catalog Frontend Validation run `46565599862`: جميع الوظائف ما زالت QUEUED.
  - Legacy Catalog Module Validation run `46565599809`: قيد التنفيذ داخل خطوة تحقق الكتالوج.
  - Deploy MantiqatiX Web run `46565599583`: وظيفتا validate وdeployed-origin redirect regression ما زالتا QUEUED؛ خطوة deploy العامة مستثناة/متخطاة في PR.
  - Order Idempotency Scope run `46565599641`: validate نجح، بينما اختبار PostgreSQL ما زال قيد التنفيذ.
- نتائج الرأس السابق `aad1aad4` لا تُنسب إلى الرأس الحالي؛ على الرأس الحالي يجب انتظار حالات التشغيل الخاصة به لتكون SUCCESS قبل اعتمادها.
- اختبار Browser E2E الذي نجح على الرأس السابق يعترض مسار `catalog-admin` ويرجع fixture responses؛ كما أن فحص QR يثبت تطابق محتوى QR مع رابط المتجر الدائم داخل الاختبار، ولا يثبت رحلة حساب Auth واقعية على DEMO.
- حاولنا تنفيذ طلبات GET مجهولة إلى Edge Functions العامة في DEMO من خلال متصفح الويب و`curl` للـcontainer؛ لم تصل أي استجابة HTTP بسبب فشل حل DNS من بيئة التنفيذ (`Could not resolve host`). هذه نتيجة تعذر من أداة التنفيذ، وليست فشلًا مثبتًا في التطبيق أو استجابة HTTP من Supabase.
- قراءة قاعدة DEMO الأخيرة أكدت بقاء businesses / branches / user_memberships / catalog_items / catalog_item_prices / orders جميعها عند صفر. لا توجد بيانات اختبار متروكة.
- الحالة تظل INCOMPLETE: لا توجد رحلات E2E حقيقية على حسابات مالك/موظف/عميل، ولا توجد استجابة HTTP فعلية مسجلة للكتالوج غير المنشور. لا دمج ولا تغييرات إنتاجية.


### تغيرات CI بعد آخر قراءة على الرأس `428e6bf4`
- Legacy Catalog Module Validation run `46565599809`: SUCCESS.
- Order Idempotency Scope run `46565599641`: جميع الوظائف SUCCESS.
- Order Status Branch Scope run `46565599674`: جميع الوظائف SUCCESS.
- Backend-only Module Boundary run `46565599758`: جميع الوظائف SUCCESS.
- Marketing Workspace Contract run `46565599794`: SUCCESS.
- SMM Deferred Storefront Contract run `46565599573`: SUCCESS.
- Primary Catalog Frontend Validation run `46565599862`: build قيد التنفيذ؛ browser E2E وemployee RBAC PostgreSQL في الانتظار.
- Deploy MantiqatiX Web run `46565599583`: validate وredirect-regression قيد التنفيذ؛ public-only خطوة متخطاة.
- RC425 MantiGO Paymob Atomicity run `46565599823`: قيد التنفيذ.
- Module Professionalization Validation run `46565599782`: عدة وظائف قيد التنفيذ أو الانتظار.
- MantiGO Open Ride Privacy Boundary run `46565599797`: في الانتظار.
- لا تزال النتائج النهائية لرأس PR الحالي غير مكتملة. لا تستخدم نتائج الرأس السابق بدلًا منها.


### متابعة بعد إعادة الفحص — 2026-12-01
- رأس PR الحالي ما زال `428e6bf4e34612283301e435c8deb38d017eb8d5`، والحالة OPEN / not merged.
- أعيد قراءة Primary Catalog Frontend Validation run `46565599862`: وظيفتا build و`professional_dashboard_employee_rbac_postgres` انتهتا SUCCESS؛ وظيفة `professional_dashboard_browser_e2e` لا تزال IN_PROGRESS داخل خطوة `Run dashboard browser checks against the built app`.
- محاولة تنزيل logs للوظيفة أثناء استمرارها أعادت GitHub BlobNotFound؛ لذلك لا تتوفر logs نهائية بعد، ولا يصح إعلان PASS/FAIL للـbrowser E2E قبل إغلاق الوظيفة.
- اكتملت على الرأس الحالي أيضًا: Legacy Catalog run `46565599809`, Order Idempotency `46565599641`, Order Status Branch Scope `46565599674`, Backend-only Module Boundary `46565599758`, Marketing Workspace `46565599794`, SMM Deferred Storefront `46565599573`, MantiGO Privacy `46565599797`, RC425 Atomicity `46565599823`, Module Professionalization `46565599782`; وجميعها SUCCESS في آخر قراءة.
- Deploy MantiqatiX Web run `46565599583`: validate وredirect-regression SUCCESS، أما `deploy` و`validate_public_only` فـSKIPPED في PR؛ لا يوجد نشر Production من هذا التشغيل.
- فحص Vercel exact-SHA على `428e6bf4` لم يعثر على deployment لهذا الـcommit حتى وقت الفحص. أحدث commit يضيف/يحدّث ملفات handoff فقط؛ لا يُسجل ذلك كفشل build أو نشر.
- طلبا HTTP إلى Supabase Edge endpoints من web fetch غير متاحين (الأداة رفضت الوصول إلى المضيف)، ولم تُسجل أي استجابة HTTP. لا يزال 404 الخاص بالكتالوج غير المنشور غير مثبت باختبار HTTP.
- إعادة قراءة جداول DEMO أكدت صفر صفوف في businesses وbranches وuser_memberships وcatalog_items وcatalog_item_prices وorders. لم تتبقَ بيانات الاختبار المؤقتة.
- **الحالة لا تزال INCOMPLETE:** لا توجد حسابات Auth منفصلة أو memberships واقعية؛ ولا يوجد live HTTP proof أو اختبار مسح QR على بيانات منشورة. لا تدمج PR ولا تلمس Production.


---

## متابعة إضافية — 2026-12-01، إعادة فحص بعد تحديثات PR المتتابعة

### رأس PR وحالة الفرع الحالية
- عند آخر قراءة مستقرة، PR #1234 مفتوح وغير مدمج، ورأسه الحالي `84cafa7ff1128c834a11cf80e11937f26cf43de4`.
- الـbase هو `dc9bcf05658692f17a65e614d6cc27c883a1e78a`، والمقارنة أعادت `ahead_by=109` و`behind_by=0`.
- آخر commit على الرأس الحالي هو `docs: correct session 2 handoff migration counts`، وتغييره محصور في `SESSION2_HANDOFF.md`. لكن المقارنة التراكمية للـPR ما زالت تضم تغييرات كود فعلية في `supabase/functions/api/index.ts` و`order-create/index.ts` ومساعدات التفويض والتسعير واختبارات الوحدة وواجهات الكتالوج.
- حدثت تحديثات متعددة للرأس أثناء الفحص: `e2b53c5d` ثم `8cdd2a1c` ثم `84cafa7f`. لا تُنسب نتائج CI للرأس السابق إلى الرأس الحالي.

### مراجعة مصدرية إضافية لتغييرات الكتالوج
- راجعت helper `catalog-authorization.mjs` واختباراته. يتطلب التحقق من العضوية أن تكون ACTIVE ومطابقة للمستخدم والـtenant عند تمريرهما؛ وصول العميل يتطلب CUSTOMER، وقراءة الموظف مقيدة بالأدوار والنشاط والشركة والفرع، مع استثناء OWNER غير المقيد على مستوى الشركة/الفرع داخل الـtenant.
- إنشاء الطلب الداخلي كموظف محصور في OWNER أو SALES مع مطابقة business والفرع المحددين. فُصلت صلاحية العميل العامة عن صلاحية الموظف الخاصة، ويتحقق مسار العميل من نشر الكتالوج وتوافر العنصر وموافقة السعر الصريحة قبل السماح بالطلب الإلكتروني.
- مسار `GET /api/v1/catalog` في المصدر يجمع فروع النشاط النشطة ضمن tenant/business، ويمنع وصول العميل إلى الكتالوج غير المنشور، ويعيد العناصر العامة المتاحة فقط؛ كما يزيل صفوف الأسعار وفروق أسعار الخيارات إذا لم توجد موافقة صريحة `show_price === true`. طلب اختيار الفرع الأول يعيد العناصر والأسعار المشتركة فقط، ثم طلب الفرع المحدد يضيف العناصر/الأسعار الخاصة به.
- واجهة `catalog-module.js` تسمح بحفظ منتج/خدمة دون سعر عبر `ITEM_UPSERT`، بينما كتابة الأسعار ما زالت موقوفة مؤقتًا برسالة واضحة بسبب بوابة RC486. الواجهة العامة ترسل طلب السلة إلى WhatsApp فقط ولا تستدعي order API أو Paymob؛ ورقم التواصل له موافقة مستقلة وسجل تدقيق. هذا متسق مع وضع WhatsApp-only الذي يجري تطويره، لكنه لا يثبت رحلة فعلية على DEMO.
- اختبارات الوحدة الجديدة تغطي هوية العضوية وحالتها، دور CUSTOMER، نطاق العمل والفرع، رفض دور الموظف الخاطئ، التوافر العام، موافقة نشر السعر، إخفاء فروق أسعار الخيارات، وأولوية سعر الفرع.
- هذه مراجعة للمصدر والاختبارات؛ لا تُعتبر بديلًا عن تنفيذها على مستخدمين فعليين داخل DEMO أو عن تطابق المصدر المنشور حرفيًا مع مصدر PR. لم أجرِ تعديلًا على كود التطبيق لأن لم يظهر عيب قابل لإعادة الإنتاج من بيانات DEMO الحالية.

### CI على الرأس الحالي `84cafa7f`
- GitHub Actions أظهرت 11 workflow تشغيلًا لهذا الرأس، وجميعها كانت queued/pending عند القراءة الأخيرة؛ لم تكن هناك نتيجة نهائية يمكن اعتمادها.
- Primary Catalog Frontend Validation run: `46566267495` — QUEUED.
- Legacy Catalog Module Validation run: `46566267377` — QUEUED.
- Deploy MantiqatiX Web run: `46566267334` — PENDING.
- بقية التشغيلات (RBAC/module boundaries/order/marketing/SMM/RC425/MantiGO) كانت QUEUED.
- على رأس أقدم `428e6bf4` أُلغيت وظيفة Browser E2E؛ وعلى رأس أحدث سابق `e2b53c5d` لم تكتمل فحوص Primary Catalog قبل انتقال الرأس. لذلك لا يوجد Browser E2E نهائي ناجح على الرأس الحالي.
- لا يُسجل أي deploy أو نشر Production ضمن هذه الجلسة.

### إعادة التحقق من DEMO
- مشروع `MantiqatiX-DEMO`، ref `lkijdgqanbqjudiducjt`، ما زال `ACTIVE_HEALTHY`.
- استعلام القراءة فقط أعاد صفر سجلات في كل من: `businesses`, `branches`, `user_memberships`, `catalog_items`, `catalog_item_prices`, `orders`.
- بذلك لا توجد هوية OWNER نشطة أو موظف أو عميل مع عضوية يمكن استخدامها لرحلة E2E. لم أُنشئ مستخدمًا أو عضوية مباشرة، ولم أتجاوز legal gate الخاص بتفعيل النشاط.

### حدود التنفيذ المتبقية
- لا تزال استجابة HTTP فعلية للكتالوج غير المنشور غير مسجلة؛ فشل الوصول السابق كان من بيئة أدوات التنفيذ/حل DNS ولم ينتج عنه HTTP status.
- لا توجد رحلات فعلية لإنشاء/تعديل/معاينة كتالوج، ولا اختبار أدوار OWNER/EMPLOYEE/CUSTOMER بحسابات منفصلة على DEMO.
- لا يوجد اختبار فتح رابط الكتالوج العام من جلسة غير مسجلة أو مسح QR فعلي. فحوص QR داخل Playwright إن نجحت فهي assertions على الرابط/الصورة في متصفح تجريبي ولا تثبت مسحًا خارجيًا.
- الخطوة الآمنة التالية: انتظار إغلاق CI على الرأس الحالي، ثم توفير/اعتماد Auth accounts ومسار seed معتمد لبيانات قابلة للتخلص داخل DEMO فقط، وإعادة تنفيذ المسارات الستة السابقة. إذا لم يتوفر ذلك، يبقى الحكم INCOMPLETE ولا يتم تجاوز الحواجز.

**الحالة: لم تكتمل مهمة الجلسة 1. لا دمج، لا ترحيلات، لا نشر Edge Functions، ولا أي تعديل على Production.**


### تصحيح الحالة بعد تحديث PR — 2026-12-01
- إعادة القراءة التالية أكدت أن PR #1234 أصبح على الرأس `f8e3379bd45df714ec82b194b35908b1409a6acb`، وما زال OPEN وغير مدمج.
- مقارنة الرأس مع main: `ahead_by=110`, `behind_by=0`.
- آخر commit على هذا الرأس بعنوان `docs: refresh session 2 migration audit addendum`، ويقتصر على إضافة توثيق لمراجعة الجلسة الثانية؛ لا يظهر منه تعديل جديد في كود الكتالوج مقارنة بالرأس السابق.
- تشغيلات CI التي تخص هذا الرأس عند آخر قراءة:
  - Primary Catalog Frontend Validation `46566307647`: PENDING.
  - Legacy Catalog Module Validation `46566307651`: QUEUED.
  - Deploy MantiqatiX Web `46566307626`: QUEUED.
  - Order Idempotency `46566307797`, Order Status Branch Scope `46566307902`, Backend-only Module Boundary `46566307678`, SMM Deferred Storefront `46566307659`, RC425 Atomicity `46566307630`, Marketing Workspace `46566307576`, MantiGO Privacy `46566307579`, Module Professionalization `46566307628`: QUEUED أو PENDING.
- لا توجد نتيجة نهائية على الرأس `f8e3379b` يمكن اعتمادها حتى هذه القراءة. تُهمل نتائج الرؤوس السابقة في اعتماد الاختبار النهائي.
- تمت إعادة التحقق من ملف هذا التسليم بعد تحديثه؛ أول سطر ما زال `لم تكتمل مهمة الجلسة 1`.


### آخر إعادة قراءة لرأس PR — 2026-12-01
- أصبح رأس PR #1234 الأحدث وقت إعادة القراءة `29fc2804e2da14b22dd04432545db274fb39c200`، والحالة OPEN / not merged.
- المقارنة مع `main` أعادت `ahead_by=111` و`behind_by=0`.
- آخر commit `docs: refresh session 2 migration audit handoff`، وتغييره وثائقي في ملفات تدقيق الجلسة الثانية؛ لا يظهر تغيير كود كتالوج جديد في هذا الـcommit.
- CI على الرأس `29fc2804` بدأ للتو؛ كل التشغيلات الـ11 كانت QUEUED عند القراءة:
  - Primary Catalog Frontend Validation: `46566361855` — QUEUED.
  - Legacy Catalog Module Validation: `46566361557` — QUEUED.
  - Deploy MantiqatiX Web: `46566361971` — QUEUED.
  - Order Idempotency: `46566361573`; Order Status Branch Scope: `46566361695`; Backend-only Module Boundary: `46566361686`; SMM Deferred Storefront: `46566361630`; RC425 Atomicity: `46566361577`; MantiGO Privacy: `46566361613`; Marketing Workspace: `46566361703`; Module Professionalization: `46566361641` — جميعها QUEUED.
- هذا الرأس الأحدث supersedes `f8e3379b`؛ تشغيلات الرأس السابق أُلغيت/لم تعد صالحة للاعتماد على الرأس الحالي. لا توجد نتيجة Browser E2E ناجحة مثبتة على الرأس `29fc2804`.
- ظل مشروع DEMO والجداول الستة دون تغيير: صفر صفوف في businesses وbranches وuser_memberships وcatalog_items وcatalog_item_prices وorders. لم تُجرَ أي كتابة جديدة أو تغيير Production.

**النتيجة لا تتغير: لم تكتمل مهمة الجلسة 1.**


---

## إصلاح عوائق تهيئة DEMO وحماية النشر العام — 2026-12-01

### 1. عيب إنشاء نشاط DEMO وإسناد OWNER
مراجعة Edge Functions المنشورة في مشروع `MantiqatiX-DEMO` كشفت أن المسار المقصود موجود فعلًا:
- `demo-business-create` v2: يتحقق من Bearer JWT عبر `auth.getUser` ثم يستدعي `demo_create_business_atomic` بهوية المستخدم التي تم التحقق منها.
- `demo-register-customer` v2: يتحقق من JWT ثم ينشئ عضوية CUSTOMER للمستخدم نفسه عبر RPC.
- `demo-membership-manage` v2: يتطلب OWNER نشطًا في النشاط/الفرع، ويسمح بمنح MANAGER أو STAFF لحساب Auth موجود بعد تسجيل دخوله.
- دوال RPC الحساسة `demo_create_business_atomic` و`demo_register_customer_atomic` وكتابة كتالوج DEMO كانت EXECUTE لـ`service_role` فقط؛ `anon` و`authenticated` لا يملكان EXECUTE مباشرًا. تبقى دوال Edge هي الواجهة التي تتحقق من المستخدم.

تم العثور على خللين فعليين في `demo_create_business_atomic`:
1. كانت تُدرج سجل النشاط بحالة ACTIVE قبل إنشاء OWNER membership؛ وTrigger `trg_legal_business_activation` يبحث عن OWNER نشط لهذا النشاط ويعيد `LEGAL_BUSINESS_OWNER_REQUIRED` إذا لم يجده.
2. أثناء اختبار rollback-only ظهرت رسالة PostgreSQL `42883: function pg_catalog.trim(text) does not exist`. كانت الدالة تستعمل `pg_catalog.trim` في تهيئة المتغيرات، وهو استدعاء غير صالح.

### 2. إصلاحات DEMO المطبقة
فرع الإصلاح المنفصل: `fix/demo-business-create-activation-order-20261201`.
فرع الإصلاح متقدم 9 commits عن main ومتأخر 0 في آخر مقارنة.

الملفات:
- `supabase/migrations/20261201031247_demo_business_create_activation_order.sql`
- `supabase/migrations/20261201031339_demo_business_create_trim_runtime_fix.sql`
- `supabase/functions/demo-public-catalog/index.ts`
- تعديل `supabase/config.toml` لإعلان `verify_jwt = false` لدالة القراءة العامة ذات شرط النشر.

تم تطبيق ترحيلين في مشروع DEMO فقط، وقراءة `list_migrations` أعادت:
- `20261201031247 / demo_business_create_activation_order`
- `20261201031339 / demo_business_create_trim_runtime_fix`

الإصلاح الأول يدرج النشاط INACTIVE، ثم ينشئ الفرع وعضوية OWNER وملف المزود وإعدادات الكتالوج، ثم يحدّث النشاط إلى ACTIVE. بهذه الطريقة يعمل Trigger القانوني بعد أن تكون عضوية المالك موجودة. لم يتم تعطيل الـTrigger أو إنشاء قبول قانوني صوري. في وقت الاختبار كان عدد قواعد `BUSINESS_ACTIVATION` الإلزامية المفعلة صفرًا؛ وإذا أُضيفت قواعد قبول مستقبلًا فسيظل `legal_assert_action` مفعلًا عند الانتقال إلى ACTIVE.

الإصلاح الثاني استبدل `pg_catalog.trim` بـ`pg_catalog.btrim`. إعادة القراءة أثبتت عدم بقاء أي استدعاء `pg_catalog.trim(` داخل تعريف الدالة، مع استمرار EXECUTE لـ`service_role` فقط.

### 3. اختبار rollback-only لدالة إنشاء النشاط
- المحاولة الأولى كشفت خطأ `pg_catalog.trim(text)` ووقعت قبل أي INSERT.
- بعد إصلاح `btrim` استُدعيت الدالة داخل `BEGIN ... ROLLBACK` باستخدام حساب Auth مؤكد موجود، وأعادت نتيجة نجاح تتضمن business/branch/provider identifiers.
- تم تنفيذ ROLLBACK في نفس المعاملة.
- استعلام ما بعد التراجع أعاد صفرًا في: businesses, branches, user_memberships, marketing_provider_profiles, catalog_business_settings, catalog_items, catalog_item_prices, orders.
- هذا يثبت أن RPC/ترتيب التفعيل يعمل على مستوى قاعدة البيانات، لكنه لا يثبت رحلة JWT عبر Edge Function أو واجهة المستخدم.

### 4. عيب عدم فرض النشر على مسار DEMO العام
مراجعة `demo-public-catalog` المنشورة قبل الإصلاح (v2، `verify_jwt=false`) أظهرت أنها تتحقق من كون النشاط/الفرع/item ضمن DEMO، لكنها لم تتحقق من `business.settings.catalog_public_enabled`. وبذلك كان بإمكان المسار العام إعادة بيانات DEMO غير المنشورة عند معرفة business UUID.

تم إصلاحها ونشر `demo-public-catalog` v3 في مشروع `MantiqatiX-DEMO` فقط:
- إذا لم تكن `business.settings?.catalog_public_enabled === true` تُرجع الدالة `CATALOG_NOT_PUBLISHED` بحالة 404 قبل قراءة الفرع أو العناصر.
- بقي `verify_jwt=false` لأن هذا المسار عام للقراءة؛ سلطة النشر نفسها تأتي من مفتاح النشر الصريح الذي تحفظه واجهة `catalog-admin` بعد التحقق من OWNER/ADMIN.
- إعادة قراءة Edge Function بعد النشر أكدت version=3 والشرط الجديد وstatus=ACTIVE.
- `public-catalog` بقيت v2؛ `catalog-admin` بقيت v1. لم يتم نشر أو تعديل أي Edge Function في Production.

**قيد الإثبات:** تم التحقق من المصدر المنشور read-back، لكن لم تتوفر وسيلة invoke HTTP من اتصال الأدوات لإثبات status code على طلب فعلي. لذلك يظل اختبار HTTP الفعلي للكتالوج غير المنشور غير منجز، ولا يُسجل PASS.

### 5. حالة الحسابات والبيانات بعد الإصلاح
- Auth users: 1 إجماليًا و1 confirmed.
- `user_memberships`: 0.
- businesses/branches/provider profiles/catalog settings/items/prices/orders: جميعها صفر بعد rollback.
- لم تُنشأ حسابات Auth جديدة، ولم تتم كتابة صفوف مباشرة في `auth.users` أو منح عضويات دائمة. لا يتوفر في الأدوات الحالية Auth JWT لحساب DEMO، ولا يمكن إجراء رحلة مالك/موظف/عميل أو QR حقيقية دون حسابات مسجلة الدخول.

### 6. آخر حالة PR #1234 وCI
- أحدث رأس تمت مراجعته: `f239d944b89a9ae324fe223afea4130614c2970a`.
- PR ما زال OPEN / غير مدمج.
- المقارنة مع main: `ahead_by=129`, `behind_by=0`.
- آخر commit على الرأس وثائقي خاص بتدقيق الجلسة الثانية ولا يعدّل كود الكتالوج.
- تشغيلات CI على الرأس `f239d944`: 11 تشغيلًا في الاستعلام، ولم يكتمل أي منها عند القراءة: Primary Catalog Frontend Validation `46567450187` PENDING؛ SMM Deferred Storefront Contract `46567450338` PENDING؛ Legacy Catalog Module Validation `46567450411` QUEUED؛ Deploy MantiqatiX Web `46567450193` QUEUED؛ RC425 Atomicity `46567450358`, MantiGO Privacy `46567450368`, Order Idempotency `46567450185`, Module Professionalization `46567450194`, Order Status Branch Scope `46567450189`, Marketing Workspace `46567450180`, Backend-only Module Boundary `46567450300` — كلها QUEUED. لا توجد نتيجة نهائية على هذا الرأس.
- تشغيلات الرأس السابق `14a0f33d` أُلغيت عند تحديث PR، فلا تستخدم كدليل نجاح أو فشل نهائي.

### 7. الحدود النهائية والخطوة التالية
أُصلحت الآن مشكلة provisioning في DEMO، وأُغلق bypass النشر في مسار `demo-public-catalog` على مستوى المصدر المنشور. ما زالت الجلسة غير مكتملة حتى:
1. تسجيل دخول حساب OWNER موجود/معتمد عبر واجهة MantiqatiX DEMO واستخدام `demo-business-create` لإنشاء نشاط تجريبي.
2. تسجيل حساب موظف منفصل وإسناد MANAGER/STAFF من مسار OWNER، وإنشاء/تسجيل حساب CUSTOMER مستقل.
3. تنفيذ `CATALOG_READ` و`ITEM_UPSERT` ورفض الكتابة للموظف read-only واختبارات العميل بحسابات JWT حقيقية.
4. اختبار HTTP على `demo-public-catalog` لنشاط غير منشور (المتوقع 404 `CATALOG_NOT_PUBLISHED`) ثم نشاط منشور (المتوقع 200)، واختبار الرابط وQR من جلسة عامة.
5. إغلاق CI على رأس PR النهائي ومراجعة النتائج مجددًا قبل أي قرار دمج.

**الحالة: لم تكتمل مهمة الجلسة 1.** لا دمج، لا تغييرات Production، ولا بيانات اختبار دائمة متروكة في DEMO.


---

## متابعة الجلسة — عزل أصول DEMO وفتح مراجعة منفصلة — 2026-12-01

### مراجعة عزل ملفات النشر
أثناء تجهيز الإصلاح للمراجعة، اتضح أن تخزين SQL الخاص بـDEMO داخل `supabase/migrations/` أو تخزين Edge Function داخل `supabase/functions/` قد يجعلها تدخل مسار النشر/الترحيلات المشترك مستقبلًا. تم تصحيح مكان المصدر قبل تسليم المراجعة:
- ترحيل تهيئة OWNER: `supabase/demo/20261201031247_demo_business_create_activation_order.sql`.
- إصلاح `btrim`: `supabase/demo/20261201031339_demo_business_create_trim_runtime_fix.sql`.
- الدالة العامة: `supabase/demo/functions/demo-public-catalog/index.ts`.
- أُزيلت النسخ من `supabase/migrations/` و`supabase/functions/` من فرع الإصلاح.
- أُعيد `supabase/config.toml` إلى محتوى main الأصلي؛ لا يوجد إعداد بوابة DEMO جديد عالمي قد يغير إعدادات Production.
- أضيف `supabase/demo/README.md` يوضح أن هذه الأصول تنشر يدويًا على MantiqatiX-DEMO فقط، ولا تُمرر عبر `supabase db push` أو سلسلة ترحيلات Production.

### عقد CI جديد
- أضيف `.github/workflows/demo-catalog-safety.yml` و`scripts/validate-demo-catalog-safety.mjs`.
- الاختبارات الثابتة تتحقق من: عدم وجود ترحيلات DEMO داخل المسار الإنتاجي، وترتيب INSERT للنشاط/الفرع/OWNER قبل تفعيل النشاط، وتعديل `pg_catalog.trim` إلى `btrim`، وحصر EXECUTE في `service_role`، وشرط نشر الكتالوج قبل قراءة الفروع والعناصر، وحصر النتائج على DEMO synthetic-only، وعدم وجود إعداد عام لـ`demo-public-catalog` داخل config المشترك.
- لم تُسجل نتيجة PASS لهذا الـworkflow بعد؛ التشغيل الحالي ما زال QUEUED.

### مراجعة حدود الكتابة والنشر من الكود المنشور
- `demo_upsert_catalog_item_atomic` يفحص المستخدم والـtenant والنشاط والفرع، ويتطلب عضوية ACTIVE مطابقة للفرع ودورًا من OWNER/BUSINESS_OWNER/ADMIN/MANAGER؛ كما يتحقق أن النشاط والفرع DEMO ونشطين.
- `demo_upsert_catalog_price_atomic` يعيد التحقق من العضوية والنطاق والعنصر، ويقفل صف السعر الحالي قبل إنهائه وإضافة إصدار جديد.
- RPCs الثلاثة الخاصة بكتابة المنتج والسعر بقيت EXECUTE لـ`service_role` فقط، دون EXECUTE لـanon/authenticated. دوال Edge هي واجهة التحقق من JWT.
- `catalog-admin` يستقبل `publicEnabled` صراحة ويرسله إلى `upsert_catalog_business_profile_atomic_backend`، ما يتوافق مع شرط النشر الجديد في `demo-public-catalog`.
- هذه أدلة مصدر/تعريف قاعدة بيانات؛ لا تستبدل اختبار JWT فعلي لكل دور أو HTTP 404/200 فعلي.

### Draft PR مستقل لإصلاحات DEMO
- تم فتح PR **#1240** بعنوان `[DRAFT] fix(demo): repair catalog bootstrap and publication gate`.
- الرابط: https://github.com/islamnagy2022-eng/MantiqatiX/pull/1240
- الرأس: `741ab4594a9bbfbb2d5e27c556bc4b3b71570821`.
- المقارنة مع main: `ahead_by=23`, `behind_by=0`.
- الملفات الستة الوحيدة في diff: workflow، validator، README، ترحيلان داخل `supabase/demo/`، ومصدر Edge Function داخل `supabase/demo/functions/`.
- PR #1240 ما زال Draft / OPEN / NOT MERGED.
- تنبيه تعارض محتمل: PR #376 القديم (Draft) يحتوي إصدارًا أقدم من مجلد connected DEMO ويستخدم بعض نفس المسارات. لا تدمج PR #1240 و#376 بشكل مستقل دون توحيد الملفات أولًا؛ فرع #376 متأخر عن main ويحتاج مراجعة/تحديث قبل قرار الدمج.

### تحديث PR الكتالوج الأصلي #1234
- الرأس الذي أعادته آخر قراءة: `0cb020f6a1a1f431818d0edb56dfe08283c10309`.
- PR #1234 ما زال OPEN / NOT MERGED؛ مقارنة الفرع مع main أعادت `ahead_by=147`, `behind_by=0`.
- Primary Catalog Frontend Validation run `46568549513`: QUEUED.
- بقية تشغيلات الرأس `0cb020f6`: Order Idempotency `46568549552`, Backend-only `46568549665`, Order Status Branch Scope `46568549720`, Module Professionalization `46568549656`, RC425 `46568549593`, MantiGO Privacy `46568549584`, Marketing `46568549657`, SMM `46568549622`, Legacy Catalog `46568549681`, Deploy Web `46568549691`: كلها QUEUED.
- PR #1240 تشغيل CI على رأسه `741ab459`: DEMO Catalog Safety Contract `46568589572` QUEUED، ومعه خمس workflows حدود/نشر أخرى QUEUED. لا توجد نتيجة نهائية على الرأس الحالي لأي من PRs.

### حالة DEMO بعد المراجعة
- `demo-public-catalog` الإصدار 3 ACTIVE مع `verify_jwt=false` وشرط `catalog_public_enabled === true` المؤكد من المصدر المنشور.
- `public-catalog` بقيت v2، و`catalog-admin` بقي v1؛ لم يتم نشر Production.
- businesses / branches / user_memberships / catalog_items / catalog_item_prices / orders جميعها صفر.
- لا يوجد Auth JWT قابل للاستخدام من اتصال الأدوات، ولا توجد وظيفة connector لإنشاء أو تسجيل دخول حساب Auth. لم تُنشأ حسابات أو عضويات مباشرة.

**الحالة: لم تكتمل مهمة الجلسة 1.** توجد إصلاحات DEMO موثقة ومراجعتها بدأت عبر PR Draft #1240، لكن لا تزال اختبارات الأدوار الفعلية، وHTTP للكتالوج المنشور/غير المنشور، والرابط وQR، وCI النهائي مطلوبة. لا دمج ولا تغييرات Production.


---

## متابعة بعد إضافة المستخدم لحسابات DEMO — 2026-12-01

### 1. تحقق HTTP فعلي من بوابة الكتالوج العامة
تم استخدام `pg_net 0.20.4` المثبت بالفعل في قاعدة DEMO لاستدعاء Edge Function المنشورة، وقراءة استجابات HTTP من `net._http_response`.

- طلب baseline إلى business UUID غير موجود: HTTP **404**، body `DEMO_BUSINESS_NOT_FOUND`، request id `2`.
- أُنشئ نشاط مؤقت باسم `SESSION1 HTTP FIXTURE 20261201` في DEMO باستخدام `demo_create_business_atomic`، مع فرع ومالك/ملف مزود، ثم لم يترك النشاط غير منشور.
- طلب الكتالوج للنشاط المؤقت قبل تفعيل `catalog_public_enabled`: HTTP **404**، body `CATALOG_NOT_PUBLISHED`، request id `3`.
- بعد تفعيل `catalog_public_enabled=true` للنشاط المؤقت نفسه، طلب الكتالوج: HTTP **200**، body احتوى whitelist فقط للنشاط والفرع و`items=[]` و`paymentsEnabled=false`، request id `4`.
- هذا يثبت من خلال HTTP أن شرط النشر يعمل على Edge Function v3 فعليًا، وليس فقط من فحص المصدر.

### 2. تنظيف بيانات الاختبار
تم حذف الفرع وملف المزود والنشاط المؤقت بعد استكمال HTTP checks. إعادة القراءة أعادت صفرًا في:
`businesses`, `branches`, `user_memberships`, `catalog_items`, `catalog_item_prices`, `orders`.
كما أعادت قراءات المعرفات الثلاثة الخاصة بالـfixture صفرًا. لا توجد بيانات fixture متبقية.

### 3. حسابات Auth التي ظهرت عند التحقق
وجدت قاعدة DEMO ثلاثة حسابات مؤكدة:
- `islam.nagy2022@gmail.com` — مؤكد.
- `islam.nagy3033@gmail.com` — مؤكد.
- `islam.nagy4044@gmail.com` — مؤكد.

جميعها أعادت `last_sign_in_at = null` في آخر القراءة، و`user_memberships` ما زالت 0.
العنوان الذي ذكره المستخدم `islam.nagy5055@gmail.com` لم يظهر في Auth؛ الموجود بدلًا منه هو `islam.nagy3033@gmail.com`. يجب تأكيد هل 3033 هو المقصود بدل 5055 قبل إسناد أي دور. لم تُنشأ حسابات جديدة ولم تُمنح عضويات.

ملف `web/demo/connected.js` يستخدم `signUp` و`signInWithPassword`، ولا يوفر OTP/Magic Link في الشاشة الحالية. أدوات الاتصال لا تتيح لي إنشاء جلسة Auth أو قراءة/استخدام كلمات مرور الحسابات، ولا ينبغي تمرير كلمات المرور في المحادثة. لذلك لا أستطيع تشغيل رحلة Edge Auth الحقيقية قبل أن يسجل المستخدم الدخول من الواجهة المتصلة أو يؤكد مسار المصادقة المتاح.

### 4. آخر PR وCI
- Draft PR #1240: `741ab4594a9bbfbb2d5e27c556bc4b3b71570821`, OPEN / DRAFT / NOT MERGED. ستة ملفات في النطاق المعزول تحت `supabase/demo/` مع validator وworkflow. تشغيل DEMO Catalog Safety Contract `46568589572` ما زال QUEUED، وكذلك خمس workflows حدود/نشر مرتبطة به.
- PR #1234: الرأس الأخير عند هذه القراءة `f9bbe9df9da0c32990ec978ff3e2446dc039e11c`, OPEN / NOT MERGED. Primary Catalog Frontend Validation `46569134824` PENDING؛ و10 تشغيلات أخرى QUEUED.
- PR #376 القديم لا يزال Draft ومفتوحًا، ويحتوي تطبيق connected DEMO أقدمًا؛ يجب توحيد الملفات مع PR #1240 قبل الدمج. لم يتم دمج أي من PRs.

**الحالة: لم تكتمل مهمة الجلسة 1.** بوابة نشر الكتالوج أصبحت مثبتة بالـHTTP، لكن حسابات المالك/الموظف/العميل لم تسجل دخولًا ولا توجد عضويات. الاختبارات العملية للأدوار وكتابة المنتجات والرابط/QR ما زالت معلقة على توضيح الحسابات وتوفير جلسات دخول آمنة. لا دمج ولا تغييرات Production.


### 5. CORS actual HTTP checks
- Request `5` with Origin `https://islamnagy2022-eng.github.io` reached the handler; returned expected business lookup HTTP 404 and response header `access-control-allow-origin` exactly matched the allowed origin.
- Request `6` with Origin `https://example.invalid` returned HTTP **403** with `ORIGIN_NOT_ALLOWED` and no `access-control-allow-origin` header.
- Both requests completed without timeout. No rows were created.

The public route now has live HTTP evidence for unpublished block, published allow, allowed-origin CORS, denied-origin CORS, and unknown-business 404. Remaining gaps are authenticated member role tests, actual item create/edit through owner UI, public QR open/scan, and final CI.


---

## متابعة إضافية — تحقق JWT وصلاحيات موظف DEMO — 2026-12-01

### حالة PR وتشغيلات GitHub Actions عند آخر قراءة
- PR #1234: OPEN / NOT MERGED، الرأس الحالي `f9bbe9df9da0c32990ec978ff3e2446dc039e11c`، والقاعدة `main`.
- Primary Catalog Frontend Validation run `46569134824`: وظيفة `professional_dashboard_browser_e2e` في حالة IN_PROGRESS؛ وظيفتا `build` و`professional_dashboard_employee_rbac_postgres` في حالة QUEUED. لا توجد نتيجة نهائية على الرأس الحالي.
- بقية التشغيلات المرتبطة برأس #1234 وعددها 10 كانت QUEUED عند آخر قراءة. لا تُنسب نتائج رؤوس أقدم إلى هذا الرأس.
- PR #1240: OPEN / DRAFT / NOT MERGED، الرأس `741ab4594a9bbfbb2d5e27c556bc4b3b71570821`. وظيفة `validate-demo-catalog-safety` على run `46568589572` ما زالت QUEUED عند آخر قراءة.
- تعليق Vercel bot على #1240 أفاد بأن مشروع `mnti-demo` تجاوز حدّ النشر المجاني اليومي (`api-deployments-free-per-day`, أكثر من 100 محاولة خلال اليوم). لم تتم إعادة محاولة النشر لتجنب استهلاك الحد نفسه. هذا قيد نشر/حساب، وليس فشلًا مثبتًا في اختبارات المصدر.

### حالة مشروع DEMO الحالية
قراءة جديدة مباشرة من `MantiqatiX-DEMO` أعادت:
- businesses: 0
- branches: 0
- user_memberships: 0
- catalog_items: 0
- catalog_item_prices: 0
- orders: 0

Auth users المؤكدة:
- `islam.nagy2022@gmail.com`
- `islam.nagy3033@gmail.com`
- `islam.nagy4044@gmail.com`

كل الحسابات الثلاثة أعادت `last_sign_in_at = null`، ولا توجد عضويات. العنوان `islam.nagy5055@gmail.com` ما زال غير موجود في Auth عند إعادة القراءة. لا تُنشأ عضويات ولا يُفترض أن 3033 هو بديل 5055 دون تأكيد.

### إثبات منع الوصول غير الموثق — HTTP فعلي
استخدمت `pg_net` من قاعدة DEMO فقط لاستدعاء Edge Functions المنشورة دون Authorization header. جميع المسارات التالية أعادت HTTP **401** مع `UNAUTHORIZED_NO_AUTH_HEADER` و`Missing authorization header`:
- `demo-membership-manage` — request 7.
- `demo-business-create` — request 8.
- `demo-catalog-write` — request 9.
- `demo-register-customer` — request 10.
- `demo-order-create` — request 11.
- `demo-order-status-update` — request 12.

هذا يثبت أن بوابة Supabase تمنع استدعاء مسارات الكتابة/الإدارة دون جلسة JWT. ولا يثبت نجاح الاستدعاءات بعد تسجيل الدخول، أو صحة أدوار المستخدمين الفعلية.

### مراجعة صلاحيات الدور ومصدر الوظائف
- إعادة قراءة Edge Function metadata تؤكد أن مسارات الكتابة والإدارة السابقة `verify_jwt=true`.
- `demo-public-catalog` v3 ما زالت ACTIVE مع `verify_jwt=false` لأنها قراءة عامة، وتظل محكومة بشرط النشر الصريح واختيار بيانات DEMO الاصطناعية فقط.
- فحص ACL لـ`demo_create_business_atomic(uuid,text,text,text,text,text)` أكد: `anon EXECUTE=false`، `authenticated EXECUTE=false`، `service_role EXECUTE=true`، والدالة `SECURITY DEFINER` مع `search_path` فارغ.
- `user_memberships.role` عمود VARCHAR وليس ENUM ولا توجد عليه CHECK constraints؛ قبول الأدوار في هذا المسار تحكمه Edge Function نفسها.
- `demo-membership-manage` لا يقبل إلا `MANAGER` أو `STAFF` عند إضافة موظف؛ يرفض `EMPLOYEE` صراحة. كما يشترط أن يكون المستدعي OWNER نشطًا على نفس tenant/business/branch.
- واجهة `web/app.js` تعرض تسميات عامة لكل من `EMPLOYEE` و`STAFF`، لكن Endpoint الخاص بـDEMO لا ينشئ `EMPLOYEE`. `STAFF` هو دور الطاقم الأدنى في المسار.
- `demo-catalog-write` يسمح بتعديل العنصر لأدوار `OWNER`, `BUSINESS_OWNER`, `ADMIN`, `MANAGER` فقط. `STAFF` غير موجود في قائمة صلاحية تعديل العنصر؛ لذلك لا يُفترض أن الموظف من نوع STAFF يستطيع كتابة الكتالوج. يمنح MANAGER قدرة تشغيل أوسع من STAFF.
- لا توجد عضويات أو بيانات أعمال لاختبار السلوك الإيجابي أو رفض/سماح الدور بعد المصادقة.

### التقييم المحدّث
**ما اكتمل:** اختبار HTTP الحقيقي لمنع الطلبات غير الموثقة على ست وظائف، إعادة تأكيد نظافة بيانات DEMO، مراجعة ACL لدالة bootstrap، ومراجعة مصدر أدوار الموظفين وتقييد كتابة الكتالوج.

**ما لم يكتمل:** جلسات JWT لحسابات OWNER وSTAFF/MANAGER وCUSTOMER؛ إنشاء النشاط من واجهة المستخدم؛ اختبار إنشاء/تعديل المنتجات؛ قراءة العميل واشتراط عضوية CUSTOMER؛ اختبار رابط الكتالوج وQR؛ واكتمال CI على الرأس الحالي.

**حالة الجلسة 1: غير مكتملة.** لم يحدث دمج لأي PR، ولم تُجرَ تغييرات على MANTIQATIX FINAL، ولم تُترك بيانات اختبار دائمة في DEMO.


### عائق واجهة DEMO المتصلة والنشر التجريبي
- فُحص فرع PR #1234 الحالي `fix/catalog-api-business-branch-scope-20261130`: الملفات `web/demo/connected.js` و`web/demo/index.html` غير موجودة فيه (GitHub 404).
- فُحص فرع PR #376 `demo/four-sector-isolated-20261026`: الملفان موجودان فيه، و`connected.js` يحتوي مسار `signInWithPassword` / `signUp`.
- PR #376 لا يزال OPEN / DRAFT / NOT MERGED، ورأسه `a580a2a3d42433e3648e2d15a558a0e0408bc2e9`، وآخر تحديث ظاهر له كان 2026-10-26.
- استعلام Vercel عن deployments الخاصة بفرع `demo/four-sector-isolated-20261026` لم يُرجع أي Deployment؛ لا يوجد Preview جاهز موثق لواجهة DEMO المتصلة.
- توجد في مشروع Vercel `mnti-demo` deployments بحالة READY لرؤوس/commit SHAs أخرى من فرع الكتالوج أو فروع التدقيق، لكن لم يظهر Deployment يطابق رأس PR #1234 الحالي `f9bbe9df9da0c32990ec978ff3e2446dc039e11c` في القراءة الحالية. لا تعتبر أيًا من تلك الروابط بيئة اختبار Auth متصلة.
- PR #1240 نفسه واجه حد النشر اليومي المجاني؛ لم تتم إعادة محاولة النشر. لا ينبغي دمج PR #376 القديم أو نشره دون توحيد محتواه مع إصلاحات DEMO المعزولة في #1240.
- النتيجة: لا توجد واجهة DEMO متصلة منشورة يمكن استخدامها الآن لإصدار JWT واختبار جلسات OWNER / STAFF / CUSTOMER. هذا عائق نشر/تكامل مستقل عن صلاحية الكود المنشور في Supabase DEMO.

**الخطوة الآمنة التالية:** توحيد واجهة connected DEMO من PR #376 مع إصلاحات #1240 في فرع مراجعة واحد، ثم نشر Preview بعد انتهاء حد Vercel، من دون دمج أي PR أو تغيير Production. بعد ذلك فقط يمكن تنفيذ اختبارات الدخول والعضويات والكتالوج بحسابات منفصلة.


---

## اعتماد توزيع حسابات الاختبار من المستخدم — 2026-12-01

أكد المستخدم التوزيع التالي صراحة:
- `islam.nagy2022@gmail.com` → OWNER.
- `islam.nagy3033@gmail.com` → موظف، ويُعتمد له دور DEMO `STAFF` كأقل صلاحية متوافقة مع واجهة إدارة العضويات الحالية.
- `islam.nagy4044@gmail.com` → CUSTOMER.

### إعادة التحقق من Auth قبل الإسناد
قراءة جديدة من مشروع DEMO تؤكد أن الحسابات الثلاثة موجودة ومؤكدة البريد:
- 2022 user id: `6538ab33-2a31-4d6d-82f3-93d97b355b02`
- 3033 user id: `2d2f3f13-60f6-49cb-8017-94ff121ba66c`
- 4044 user id: `e5b94f15-8c0b-4a2f-b94f-576959b11438`

عند هذه القراءة:
- `last_sign_in_at` = NULL للحسابات الثلاثة.
- لا توجد أي عضويات حالية للحسابات الثلاثة.
- لم تتم إضافة أي عضوية بعد تأكيد التوزيع؛ جميع جداول DEMO ما زالت خالية.

### آلية الإسناد الصحيحة
- OWNER: يسجل الحساب 2022 الدخول أولًا؛ ثم يستخدم `demo-business-create` جلسة JWT ويستدعي `demo_create_business_atomic` لإنشاء نشاط وفرع وعضوية OWNER عبر الترتيب القانوني المعتمد.
- STAFF: بعد إنشاء النشاط، يستخدم OWNER جلسة JWT في `demo-membership-manage` لإضافة `islam.nagy3033@gmail.com` بدور `STAFF` على نفس النشاط والفرع.
- CUSTOMER: يسجل الحساب 4044 الدخول بنفسه ويستدعي `demo-register-customer`، التي تنفذ `demo_register_customer_atomic` لإنشاء عضوية العميل على مستوى المنصة. لا يتم إسناد CUSTOMER من مسار إدارة موظفي الفرع.
- قراءة ACL تؤكد أن دالتي `demo_create_business_atomic` و`demo_register_customer_atomic` لا تسمحان بـEXECUTE للـanon أو authenticated، وتسمحان به لـservice_role فقط؛ والـEdge Functions هي واجهة JWT المخصصة لهما.

### النتيجة والتنفيذ
**التوزيع معتمد من المستخدم، لكن العضويات لم تُنشأ بعد.** السبب ليس نقص الموافقة؛ بل أن جميع الحسابات لم تسجل الدخول حتى الآن ولا تتوفر جلسة JWT صالحة لأي منها في اتصال الأدوات، كما أن واجهة DEMO المتصلة لا يوجد لها Preview منشور موثق في الوقت الحالي. لا يُسمح بتجاوز المسارات المعتمدة عبر إدخال صفوف مباشرة في `user_memberships` أو `auth.users`.

### ما يتطلبه الإكمال
1. توفير Preview موحد لواجهة connected DEMO بعد دمج مصدر الواجهة القديم مع إصلاحات DEMO في فرع مراجعة واحد.
2. تسجيل دخول 2022 من الواجهة، وإنشاء النشاط التجريبي كـOWNER.
3. استخدام حساب 2022 لإسناد 3033 بدور STAFF.
4. تسجيل دخول 4044 وتشغيل التسجيل الذاتي كـCUSTOMER.
5. التحقق من العضويات الثلاث على نفس نطاق DEMO، ثم اختبار صلاحيات القراءة والكتابة المسموحة والممنوعة.

**لا دمج لأي PR، ولا تغييرات على MANTIQATIX FINAL، ولا بيانات اختبار دائمة.**


---

## متابعة ربط واجهة DEMO وإصلاح فصل العضويات — 2026-12-01

### واجهة DEMO المتصلة على فرع المراجعة
- تم تجميع واجهة DEMO المتصلة من PR #376 داخل فرع PR #1240 `fix/demo-business-create-activation-order-20261201`.
- أُضيفت ملفات واجهة DEMO إلى `web/demo/`، ثم نُسخت إلى `apps/catalog-frontend/public/demo/` لأن جذر مشروع Vercel هو `apps/catalog-frontend`.
- الملفات العشرة في المصدر والنسخة العامة متطابقة حرفيًا وفق Git blob SHAs.
- مسار الواجهة المقصود على Preview هو `/demo/connected.html`، والمحاكي المحلي البحت يبقى `/demo/index.html`.
- إعداد المتصفح يستخدم عنوان مشروع DEMO ومفتاح publishable فقط؛ لا يحتوي service_role أو عنوان Production.
- تمت إضافة validator إلى `scripts/validate-demo-connected-preview.mjs` وتحديث workflow `DEMO Catalog Safety Contract` لاختبار تطابق النسختين، وإعداد المشروع، ومداخل Auth، وحدود CORS وبوابة النشر.

### توسيع CORS بشكل مقيد إلى Vercel Preview
- أضيفت سماحية لنطاق `mnti-demo.vercel.app` ولأسماء Preview المطابقة لنطاق مشروع/حساب Vercel المحدد؛ بقي GitHub Pages وlocalhost كما كانا.
- تم نشر التحديث إلى وظائف DEMO الثماني فقط، وليس إلى Production.
- جميع وظائف الكتابة والإدارة بقيت `verify_jwt=true`. القراءة العامة `demo-public-catalog` بقيت `verify_jwt=false` مع شرط `catalog_public_enabled === true` وفلترة السجلات الاصطناعية.
- مقارنة المصدر مع المصدر المنشور في Supabase DEMO أكدت التطابق الحرفي للوظائف الثماني.

### أدلة HTTP بعد CORS
- Origin Preview تابع للنطاق المسموح وصل إلى `demo-public-catalog` وأعاد 404 المتوقع `DEMO_BUSINESS_NOT_FOUND` للنشاط الوهمي غير الموجود، مع `Access-Control-Allow-Origin` مطابق.
- Origin `https://untrusted.example` أعاد HTTP 403 `ORIGIN_NOT_ALLOWED` دون allow-origin header.
- سبعة مسارات الكتابة والإدارة أعادت HTTP 401 `UNAUTHORIZED_NO_AUTH_HEADER` عند غياب JWT.
- بعد إضافة حواجز الهوية للمالك والعميل، أعادت `demo-business-create` و`demo-register-customer` و`demo-membership-manage` أيضًا HTTP 401 عند غياب التوكن. لا تُثبت هذه الاختبارات نجاحًا بعد تسجيل الدخول.

### تصحيح عيب تهيئة الدور في الواجهة
اكتُشف أن bootstrap القديم كان يستدعي `provisionCustomer()` تلقائيًا بعد أي تسجيل دخول. هذا كان سيضيف CUSTOMER إلى حساب المالك والموظف، مخالفًا التوزيع المعتمد. تم إزالة هذا الاستدعاء وإضافة مسار onboarding صريح:
- OWNER 2022 فقط: يظهر له زر بدء إنشاء نشاط، ثم ينشئ `demo-business-create` عضوية OWNER مع النشاط والفرع.
- STAFF 3033: لا يظهر له إنشاء نشاط أو تفعيل CUSTOMER؛ تظهر شاشة انتظار دعوة المالك وزر تحديث العضويات.
- CUSTOMER 4044: يظهر له زر صريح لتفعيل عضوية العميل فقط، ويستدعي التسجيل الذاتي بعد ضغط المستخدم.
- فُصلت الواجهة عن التنفيذ الآلي؛ تسجيل الدخول أصبح تحميلًا للعضويات الموجودة فقط.
- أضيفت حواجز هوية خادمية إلى `demo-business-create` لقبول بريد OWNER المحدد، وإلى `demo-register-customer` لقبول بريد CUSTOMER المحدد. لم تعد الاعتمادات على فحوص الواجهة فقط.
- نُشرت نسختا Edge Function المحدّثتان في DEMO فقط: `demo-business-create` v4 و`demo-register-customer` v4، وكلتاهما `verify_jwt=true`. أعادت قراءة المصدر المنشور تطابقه حرفيًا مع فرع PR #1240.
- مصدر `web/demo/connected.js` ونسخته `apps/catalog-frontend/public/demo/connected.js` لهما Git blob SHA واحد `9cc7a4d22985a3a3b1fc15c4dddf560668abbf04`.
- تم توسيع validator ليثبت عدم استدعاء `provisionCustomer()` داخل bootstrap، ووجود المسار الصريح للعميل وحواجز الهوية الخادمية.

### عائق نشر Preview وحالة CI
- PR #1240 ما زال OPEN / DRAFT / NOT MERGED.
- رأس PR بعد تصحيح onboarding: `8507c64ba2d6416f9c6d683b32b46f3738812ec2`.
- تشغيلات GitHub Actions على هذا الرأس (ومنها `DEMO Catalog Safety Contract`) كانت QUEUED عند آخر قراءة؛ لا يُسجل أي PASS قبل اكتمال التشغيل.
- تم طلب Vercel Preview للفرع الموحد، لكن Vercel أعاد HTTP 402 `payment_required` بسبب حد `api-deployments-free-per-day` (أكثر من 100 نشر خلال اليوم، `retryAfter=86400`). لم تتم إعادة المحاولة، ولم يتم تغيير إعدادات الفوترة/الخطة.
- لذلك لا يوجد حاليًا Preview جاهز للواجهة الموحّدة؛ لا يُستخدم Preview قديم من PR #1234 كأنه واجهة DEMO متصلة.

### حالة Auth وبيانات DEMO بعد التعديلات
- الحسابات الثلاثة لا تزال مؤكدة البريد لكن `last_sign_in_at=NULL`.
- لم تنشأ أي عضوية أو نشاط أو فرع أو منتج/سعر/طلب.
- أحدث قراءة: businesses=0، branches=0، memberships=0، catalog_items=0، catalog_item_prices=0، orders=0.
- لا يوجد JWT صالح يمكن استخدامه من أدوات الاتصال، لذلك لا يمكن إنشاء عضويات Auth الحقيقية أو إثبات رحلة الدور بعد الدخول.

**حالة الجلسة 1: غير مكتملة.** تم إصلاح خلط الأدوار في مصدر الواجهة وحواجز الخادم، ونشر تحديثات DEMO مع تحقق HTTP/CORS/JWT، لكن اختبار المتصفح الحقيقي وتسجيل دخول الحسابات وإنشاء النشاط وإضافة STAFF وتفعيل CUSTOMER وإنشاء المنتجات وفتح QR ما زالت متوقفة على توفير Preview بعد رفع حد النشر. لم يحدث دمج لأي PR، ولم تُجرَ تغييرات على MANTIQATIX FINAL، ولم تُترك بيانات fixture في DEMO.


---

## استعادة اختبارات DEMO وبناء حزمة تشغيل مستقلة — 2026-12-01

### استعادة مصدر التطبيق وSQL واختبارات القبول
تم استعادة ملفات المصدر التي كانت في الفرع القديم `demo/four-sector-isolated-20261026` إلى فرع PR #1240 الموحد، مع إبقائها داخل نطاق DEMO:
- SQL/DB assets: bootstrap، catalog functions، stock guards، security hardening، appointment sector/time guards، Vault secret RPC restriction، security-definer grant alignment، out-of-scope RPC freeze، والاختبار غير المتلف لحارس مواعيد العيادات.
- اختبارات: `test-connected-demo-auth.mjs`، `test-connected-demo-contract.mjs`، `test-connected-catalog-page.mjs`، `test-connected-demo-live-smoke.mjs`، `test-demo-workflow.mjs`، `validate-demo-isolation.mjs`.
- لم تُنقل أي من ملفات SQL إلى `supabase/migrations/`، ولم يُشغّل `db push` أو ترحيل إنتاجي.

### توسيع بوابات CI
تم تحديث `.github/workflows/demo-catalog-safety.yml` ليشمل:
1. عزل DEMO ونشر الكتالوج.
2. فحص JavaScript syntax.
3. تشغيل DOM tests باستخدام jsdom.
4. اختبار المحاكي المحلي وتدفقات الحساب/النشاط/المنتج/الطلب.
5. اختبار password Auth برسائل تأكيد البريد.
6. اختبار صفحة الكتالوج العامة وHTML escaping.
7. فحص عقود API/SQL وحدود المدفوعات.
8. اختبار حي CORS preflight للـGitHub Pages وVercel Preview، ورفض Origin غير مصرح، ومنع POST غير المصادق.
9. بناء Vite داخل `apps/catalog-frontend` باستخدام `VERCEL=1`.
10. التحقق من أن ملفات `dist/demo` تطابق المصدر والنسخة العامة بايتًا ببايت، وأن المجلد لا يحوي إلا ملفات DEMO العشرة المتوقعة.

### حزمة Preview بديلة عن Vercel
- أُضيف `scripts/validate-demo-built-preview.mjs`.
- بعد اكتمال Vite build، يرفع GitHub Actions Artifact باسم `mantiqatix-demo-connected-preview` لمدة 7 أيام.
- مسار الرفع الوحيد هو `apps/catalog-frontend/dist/demo/`، وليس `dist/` بالكامل. هذا يستبعد ملف إعداد التطبيق الأساسي `config.js` الذي يشير إلى مشروع Production، وبقية ملفات الواجهة الرئيسية.
- بعد نجاح التشغيل يمكن تنزيل ZIP من صفحة GitHub Actions وفكّه وتشغيل خادم static داخل مجلد `demo` وفتح `connected.html`. هذه حزمة تشغيل محلية وليست نشرًا عامًا.

### تثبيت حدود دور الموظف
- تمت إضافة فحوص عقد تؤكد أن `STAFF` لا يستطيع إنشاء/تعديل المنتجات أو الأسعار عبر دوال قاعدة البيانات.
- أدوار كتابة الكتالوج المسموح بها هي `OWNER` و`BUSINESS_OWNER` و`ADMIN` و`MANAGER`.
- إدارة أعضاء النشاط تتطلب `OWNER`، والمالك لا يمنح إلا `MANAGER` أو `STAFF`.
- توزيع الحسابات كما حدده المستخدم يبقى: 2022 OWNER، 3033 STAFF، 4044 CUSTOMER.

### Auth readiness — قراءة فعلية من Supabase DEMO
- `/auth/v1/settings` أعاد HTTP 200.
- Email provider enabled = true.
- Email signup enabled (`disable_signup=false)).
- Google provider enabled = false؛ واجهة الاختبار تستخدم email/password ولا تحتاج Google OAuth.
- الحسابات الثلاثة مؤكدة البريد، ولديها password credential set = true، وغير محظورة؛ `last_sign_in_at` ما زال NULL لكل منها.
- لم تُقرأ كلمات مرور أو تُرسل إلى المحادثة، ولم تتم إعادة تعيين أي كلمة مرور.

### حالة CI/Vercel وقاعدة DEMO
- أحدث رأس PR #1240 وقت التحديث: `b5183f5d3af971a2d6a3281f8b24ac495b8dde64`.
- أحدث تشغيل `DEMO Catalog Safety Contract`: run `46574607728`، job `validate-demo-catalog-safety` ما زال QUEUED؛ لا توجد نتيجة PASS حتى الآن.
- Vercel ما زال يرفض إنشاء Preview بسبب `api-deployments-free-per-day`؛ لا توجد محاولة جديدة بعد رد 402.
- أحدث snapshot لقاعدة DEMO: businesses=0، branches=0، memberships=0، catalog_items=0، catalog_item_prices=0، orders=0.
- لم يسجل أي حساب دخولًا حتى الآن. لذلك لم تُنفذ عضويات OWNER/STAFF/CUSTOMER ولم تُنشأ أنشطة أو منتجات/أسعار.
- Production project `MANTIQATIX FINAL` لم يتغير، ولم يتم دمج أي PR.

**حالة الجلسة: غير مكتملة.** أصبحت مصادر DEMO واختباراتها ومسار بناء حزمة محلية موحدة في PR #1240؛ المتبقي انتظار GitHub Actions وإنتاج الـArtifact أو رفع قيد Vercel، ثم تشغيل جلسات الحسابات الحقيقية والاختبارات النهائية للكتالوج وQR.
