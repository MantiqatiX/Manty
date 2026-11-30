# تشغيل بيئة MantiqatiX-DEMO المجانية

## الهدف

استخدام مشروع Supabase منفصل للتطوير المحلي دون تغيير مصدر بيانات الموقع المنشور. المشروع:

- الاسم: `MantiqatiX-DEMO`
- Project ref: `lkijdgqanbqjudiducjt`
- المؤسسة: `manteqti` — خطة Free
- الرابط: `https://lkijdgqanbqjudiducjt.supabase.co`

## الحالة التي تم التحقق منها في 2026-11-28

- المشروع `ACTIVE_HEALTHY`.
- قاعدة البيانات تحتوي على 132 جدولًا في `public`، وRLS مفعّل على جميعها.
- فحص عددي مباشر وجد مستخدم Auth واحدًا ومستأجرًا واحدًا؛ ولم يجد أي نشاط أو فرع أو عضوية أو منتج كتالوج. لا تُعرض هوية المستخدم في هذا التقرير.
- سجل الترحيلات يحتوي على 8 إصدارات Demo فقط.
- توجد 8 Edge Functions بأسماء `demo-*`.
- لم تُنقل بيانات الإنتاج إلى المشروع، ولم تُطبّق عليه ترحيلات المشروع الرئيسية.

## التوصيل المحلي

1. افتح Supabase Dashboard لمشروع `MantiqatiX-DEMO` ثم Project Settings → API Keys.
2. انسخ **Publishable key** الخاص بمشروع DEMO فقط. لا تستخدم `service_role` أو أي Secret Key.
3. من مجلد `apps/catalog-frontend` انسخ `.env.example` إلى `.env.development.local`.
4. استبدل قيمة `VITE_SUPABASE_PUBLISHABLE_KEY` بمفتاح DEMO الحقيقي.
5. شغّل:

```bash
npm ci
npm run dev:demo
```

يجب تشغيل Vite من `apps/catalog-frontend` باستخدام `npm run dev:demo`؛ المنفذ 8080 موجود ضمن عناوين CORS لوظائف Demo الحالية.

## حماية الإنتاج

- عند تشغيل `npm run dev` يرفض التطبيق أي عنوان غير عنوان DEMO المحدد، ويرفض الرجوع التلقائي إلى إعدادات الإنتاج.
- مفتاح المتصفح المقبول هو Publishable key فقط.
- جلسات تسجيل الدخول المحلية تستخدم `mantiqatix.demo.auth` المنفصلة عن جلسات الإنتاج.
- ملف `.env.development.local` مستثنى من Git، بينما `.env.example` يحتوي على عنوان المشروع وعنصر نائب للمفتاح فقط.
- بناء الإنتاج لا يستخدم متغيرات التطوير، ويظل `apps/catalog-frontend/public/config.js` مربوطًا بمشروع `MANTIQATIX FINAL`.
- لا تشغّل `supabase db push` ولا تطبّق ترحيلات على المشروع التجريبي قبل مراجعة سجل الترحيلات والفروقات البنيوية والتبعيات.

## معاينة Vercel المعزولة

يمكن لفرع Preview محدد استخدام مشروع DEMO من دون تغيير إعداد الموقع المنشور، بشرط وجود علامة تشغيل صريحة. في فرع `fix/rc931-provider-profile-boundary-main-20261130` تُضبط المتغيرات التالية على **Preview لهذا الفرع فقط**:

- `VITE_MANTIQATIX_RUNTIME=demo`
- `VITE_BASE_PATH=/`
- `VITE_SUPABASE_URL=https://lkijdgqanbqjudiducjt.supabase.co`
- `VITE_SUPABASE_PUBLISHABLE_KEY` = مفتاح Publishable النشط الصادر من مشروع `MantiqatiX-DEMO`، محفوظ كمتغير مشفّر في Vercel. لا تنسخ المفتاح إلى Git أو المستندات.

عند وجود العلامة `VITE_MANTIQATIX_RUNTIME=demo`، يختار `production.ts` إعداد DEMO فقط، ويتحقق من تطابق عنوان المشروع ومن بادئة Publishable key، ويرفض التشغيل عند غياب أي منهما. ويستخدم `mantiqatix.demo.auth` لجلسات المتصفح المنفصلة. لا تعتمد المعاينة على مفتاح الخدمة ولا على إعدادات قاعدة الإنتاج.

**لا تحذف هذا العزل ولا تعممه على Production.** متغيرات Vercel مقيدة بفرع Preview المذكور، وبناء GitHub Pages يظل على المسار `/MantiqatiX/` ويقرأ إعداد الإنتاج المعتاد من `public/config.js`. إذا غابت علامة DEMO عن Preview، فإن مسار التشغيل الإنتاجي سيقرأ الإعداد العام؛ لذلك لا تنشئ أو تستخدم Preview تفاعلية قبل ضبط المتغيرات الأربعة وإعادة البناء.

ملاحظة تشغيلية بتاريخ 2026-11-30: المعاينة الحالية بُنيت قبل تصحيح base path وعزل DEMO؛ ملفاتها الثابتة تحت `/MantiqatiX/assets/` لا تعمل على جذر Vercel، كما أن شيفرتها المترجمة أقدم من علامة DEMO الجديدة. لا تستخدمها لتسجيل الدخول أو الاختبارات. تم حفظ المتغيرات الصحيحة للفرع، لكن إعادة البناء اصطدمت بحد Vercel اليومي (HTTP 402 مع نافذة 24 ساعة). يلزم نشر Preview جديد ثم التحقق من أن ملفات JS/CSS و`/config.js` تعمل على الجذر قبل اختبار أي مسار.

### Vercel Preview CORS — تحديث 2026-11-30

ملاحظة تصحيح: لا يكفي ضبط `Access-Control-Allow-Origin` وحده. يجب أن يسمح فحص `ORIGIN_NOT_ALLOWED` المبكر بنفس نطاق Preview قبل معالجة `OPTIONS`. تم تعديل الحالتين في مصدر الفرع وإضافة assertions للوظائف الثلاث؛ تحقق GitHub Actions من هذا التصحيح ما زال قيد التنفيذ. الوظائف المنشورة في DEMO لم تتغير.

الوظائف المنشورة في DEMO (`public-catalog-directory` v1 و`public-catalog` v1 و`catalog-platform-admin` v2) لا تسمح حاليًا بأصل Vercel Preview؛ قوائم CORS المنشورة تقتصر على GitHub Pages وlocalhost. لذلك لا يكفي إعداد `VITE_BASE_PATH=/` و`VITE_MANTIQATIX_RUNTIME=demo` وحدهما لتشغيل طلبات المتصفح من Vercel.

أُضيف إصلاح مصدر فقط في فرع PR #1228 عبر `mantiqatix-preview-origin.mjs`. السماح محدود بنطاق مشروع `mnti-demo` ومساحة العمل `islamnagy2022-6503` على HTTPS، مع اختبارات لرفض نطاقات Vercel الأخرى والمنافذ والاعتمادات والمسارات. الإصلاح مرتبط بمصادر الدليل والكتالوج ولوحة المنصة، ومضاف إلى اختبار Node وDeno CI.

**لم يُنشر هذا التغيير إلى Edge Functions الحية في DEMO بعد**؛ لا تختبر Preview على أساس أن CORS اتصلح حتى يتم نشر نسخة DEMO معتمدة وفحص استجابة OPTIONS وGET/POST على الأصل الفعلي. لم يتغير أي Edge Function في Production.



### Edge bundle drift — additional pre-deploy gate

Before changing a deployed Demo Edge function, compare its full entrypoint and shared files with branch source. The 2026-11-30 read-only comparison found that the current deployed public-catalog versions lack logo/cover image provenance fields and the deployed `catalog-platform-admin` still uses direct non-atomic settings upsert + audit, while current source uses the registry-guarded atomic `mnty_platform_admin_save_bizcatalog_settings(jsonb)` RPC. Demo currently has that RPC (postgres-owned SECURITY DEFINER, empty search_path; anon denied, authenticated allowed) and `bizcatalog_platform_settings`; two newer activity-module settings tables remain missing. Do not replace any entire Edge bundle until the database/function contract and all action paths are replay-tested. A CORS-only hotfix must preserve each deployed function's existing logic.

## حدود التكامل الحالية — آخر فحص 2026-11-30

قائمة Edge Functions الحية في مشروع DEMO أظهرت هذه الوظائف بحالة ACTIVE:
- `catalog-platform-admin` الإصدار 2.
- `public-catalog` الإصدار 1 و`public-catalog-directory` الإصدار 1.
- وظائف Demo الخاصة بالعضويات والطلبات والكتالوج وإنشاء الأنشطة والمواعيد.

وجود وظيفة بحالة ACTIVE يثبت نشرها فقط؛ لا يثبت تطابق مصدرها مع آخر فرع أو اكتمال مخططها أو نجاح كل مساراتها. لم أجرِ أي كتابة عبر هذه الوظائف.

فحص المخطط الحي للمتطلبات المرتبطة بإدارة المنصة وجد:
- موجود: `platform_custom_roles` و`platform_role_assignments` والدالة `mnty_platform_has_permission`.
- غير موجود: `platform_role_permissions` و`platform_permission_definitions` و`activity_module_settings` و`activity_module_settings_audit`.
- وظيفتا `catalog-admin` و`ai-gemini-proxy` لم تظهرَا في قائمة Edge Functions الحالية.

لذلك لا تُعامل وجود `catalog-platform-admin` وحده كقبول نهائي للوحة Super Admin أو إدارة الأنشطة والأدوار والموظفين. يجب أولًا مطابقة مصدر Edge مع الفرع، واستكمال الاعتماديات الناقصة في مشروع DEMO فقط، ثم اجتياز اختبارات القبول الإيجابية والسلبية بحسابات اصطناعية معتمدة. لا تنقل ترحيلات Production إلى DEMO بصورة جماعية ولا تستخدم بيانات عميل حقيقية.

المسارات العامة `public-catalog` و`public-catalog-directory` نشطة حاليًا بالإصدار 1، لكن نجاح الحالة ACTIVE لا يعوّض اختبار HTTP والشاشة الفعلية على Preview بعد إعادة بنائها بعزل DEMO.

## قاعدة التشغيل

بيانات الاختبار اصطناعية فقط. لا تستخدم بيانات عميل حقيقية، ولا تنسخ صفوف الإنتاج إلى DEMO، ولا تربط الموقع المنشور بهذا المشروع.
