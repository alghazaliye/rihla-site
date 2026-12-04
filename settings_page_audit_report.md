# تقرير الفحص الشامل لصفحة الإعدادات — منصة رحلة

- **الصفحة:** `http://localhost:8081/rihla-site/admin/settings.php`
- **التاريخ:** 2026-12-03
- **البيئة:** XAMPP محلي — Apache 8081 / MariaDB 10.4 (منفذ 3307) — قاعدة `rihla`
- **الأدوات:** PHP 8.2 CLI (`php -l`)، Node (`node --check`)، Chrome DevTools MCP (تنقّل، تنفيذ سكربتات، لقطات، سجل الطرفية، حركة الشبكة، محاكاة الأجهزة)، MySQL/PDO عبر `bootstrap.php`
- **الملفات المعنية:** `admin/settings.php`، `admin/_layout.php`، `assets/js/app.js`، `assets/css/app.css`، `includes/SiteSettingsService.php`، `includes/PaymentService.php`، `api/v1/index.php`

---

## 1) التحقق من عمل جميع التبويبات (البند 1)

تم فتح كل قسم فعليًا في المتصفح والتحقق من محتواه، وعدد عناصر الإدخال، وخلو الطرفية من الأخطاء.

| القسم (`?section=`) | النتيجة | المحتوى المُتحقق منه |
|---|---|---|
| `site` | ✅ يعمل | 13 بطاقة تنقّل + لوحة «هوية الموقع واللغات» (9 حقول + رفع الشعار/الأيقونة) |
| `contact` | ✅ يعمل | بطاقات تنقّل + لوحة «قنوات التواصل العامة» (بحث/فلتر + 5 صفوف) |
| `trips` | ✅ يعمل | بطاقات تنقّل + لوحة «إعدادات الرحلة» (8 مفاتيح تبديل) |
| `banks` | ✅ يعمل | 3 لوحات: التنقّل + «إضافة حساب بنكي» + «الحسابات البنكية (1)» |
| `password` | ✅ يعمل | بطاقات تنقّل + «سياسة كلمة المرور الموحّدة» |
| `payment` | ✅ يعمل (بعد الإصلاح) | 13 بطاقة تنقّل + «وسائل الدفع» + «تفاصيل الإعداد» + «الضريبة والفوترة» |
| `otp` | ✅ يعمل (بعد الإصلاح) | 13 بطاقة تنقّل + «الإعدادات العامة» + «قنوات ومزودو OTP» + «سجل عمليات OTP» |
| `pages` | ✅ يعمل | بطاقات تنقّل + 4 نماذج لصفحات (من نحن/اتصل بنا/الخصوصية/مركز المطورين) — 20 حقلًا |
| `bookings` / `agents` / `customers` / `ticket` | ✅ يعمل | لوحة «قسم مستقل» + زر انتقال إلى الصفحة المتخصصة |
| `contact_messages` | ✅ رابط مباشر | ينتقل إلى `contact_messages.php` |

**سجل الطرفية:** لا أخطاء ولا تحذيرات على قسمي `payment` و`otp` (`<no console messages found>`).
**الشبكة:** `admin/payment-settings`، `admin/tax-settings`، `admin/otp-settings`، `admin/otp-logs` — جميعها بحالة `200`.

---

## 2) مراجعة خيارات كل تبويب (البند 2)

رُوجعت خيارات الأقسام مقابل ما يدعمه الخادم فعليًا في الجداول: نتج أنّ الواجهة **تُغطّي كافّة الإعدادات المدعومة في قاعدة البيانات، ولا يوجد إعداد مفقود يستلزم إضافته**.

| الجدول / المصدر | الأعمدة المدعومة | مُغطّى في الواجهة |
|---|---|---|
| `site_settings` + `site_identity_translations` | site_name / tagline / footer لكل لغة، اللغة الافتراضية، شعار، أيقونة، سياسة وطول كلمة المرور | ✅ قسم `site` + `password` |
| `trip_display_settings` | 8 مفاتيح (تكلفة الشركة، المقاعد، زر الحجوزات، العمولة، شارة تغيّر السعر، دفع الوكيل/الشركة/التحويل البنكي) | ✅ قسم `trips` |
| `public_page_settings` | عنوان + وصف + محتوى + إظهار لكل صفحة عامة | ✅ قسم `pages` |
| `payment_gateway_settings` + `tax_settings` | بيانات الوسيلة/المزود/المفاتيح/الحدود/الدول والعملات + ضريبة/فوترة | ✅ قسم `payment` |
| `otp_settings` + `otp_provider_settings` | الرمز ومدة الصلاحية والحدود والقنوات + بيانات المزودين + السجل | ✅ قسم `otp` |
| `contacts` | القنوات (نوع/عنوان/قيمة/وصف/ترتيب/حالة) | ✅ قسم `contact` |

الأقسام التي تعرض «قسمًا مستقلًا» (bookings/agents/customers/ticket) لا تملك حقول إعدادات في المخطط الحالي، لذا تم الإبقاء عليها كروابط للصفحات المتخصصة دون إنشاء حقول وهمية.

---

## 3) الأخطاء المُكتشفة والإصلاحات المُنفّذة (البندان 1 و3)

### إصلاح 1 — عدم ظهور بطاقات التنقّل في قسم الدفع (خطأ جوهري)
- **الأصل:** في [app.js](file:///c:/xampp/htdocs/rihla-site/assets/js/app.js#L1106) كان توقيع الدالة `dashboardPaymentSettingsV2(host)` بلا معامل `navigation`، بينما يستخدم جسم الدالة `${navigation}` في [السطر 1113](file:///c:/xampp/htdocs/rihla-site/assets/js/app.js#L1113). ولأنّ Chrome يوفّر كائنًا عالميًا باسم `window.navigation`، لم يُطلق خطأ `ReferenceError`، بل طُبع `[object Navigation]` وتسبّب في عدم رسم شبكة بطاقات التنقّل.
- **الإصلاح:** تعديل التوقيع إلى `async function dashboardPaymentSettingsV2(host, navigation='')`.

### إصلاح 2 — عدم ظهور بطاقات التنقّل في قسم OTP
- **الأصل:** في [app.js](file:///c:/xampp/htdocs/rihla-site/assets/js/app.js#L1082) كان `host.innerHTML` يبني العنوان واللوحات دون إدراج `${navigation}` رغم أنّ دالة `dashboardOtpSettings(host, navigation='')` تستقبل المعامل.
- **الإصلاح:** إدراج `${navigation}` بعد عنوان القسم في `host.innerHTML`، فأصبح القسم يعرض 13 بطاقة تنقّل كباقي الأقسام.

### إصلاح 3 — رفع إصدار الأصول لكسر التخزين المؤقت
- في [admin/_layout.php](file:///c:/xampp/htdocs/rihla-site/admin/_layout.php#L201) رُفع `app.js?v=` من `20261203-22` إلى `20261203-24`.

### إصلاح سابق مُمتد (خطأ 500 في قسم الدفع) — توثيق
- **الأصل:** كان جدول `payment_gateway_settings` يفتقد 15 عمودًا يتطلبها `PaymentService::adminSettings()`، ما سبّب خطأ 500 عند فتح `?section=payment`.
- **الإصلاح:** أُخذت نسخة احتياطية منطقية كاملة (70 جدولًا / 2531 صفًا) ثم طُبِّق ترحيل `database/saudi_payment_foundation_migration.sql` (14 عبارة، 0 أخطاء) وأُضيفت الأعمدة الـ15. عاد القسم يعمل دون خطأ.

---

## 4) إصلاح مشاكل العرض (البند 3)

- **الاستجابة:** بلا أي فائض أفقي.
  - عند عرض 1920px: `overflowX = 0`.
  - عند محاكاة جوال 390px (mobile/touch): `overflowX = 0`، وشبكة التنقّل تتحوّل إلى عمود واحد، وتخطيط الدفع `payment-settings-layout` يتحوّل إلى عمود واحد (عرض البطاقة ≈ 337px).
- **التنسيق/المحاذاة/الألوان:** جميع مكوّنات الأقسام الجديدة مغطّاة بـ CSS مخصّص في [app.css](file:///c:/xampp/htdocs/rihla-site/assets/css/app.css#L2057) مع دعم كامل للوضع الليلي:
  - `payment-settings-layout` / `payment-setting-card` / `payment-setting-icon` (بمحدّدات `[data-theme="dark"]` ونقاط انكسار 900px و560px).
  - مكوّنات OTP (`otp-provider-summary`, `otp-provider-editor`, `otp-channel-grid`, `otp-test-form`) مع بدائل ألوان للوضع الليلي.
  - شبكة `settings-section-grid`: `repeat(5, 1fr)` على الشاشات الكبيرة، و3 أعمدة حتى 1200px، وعمود واحد حتى 420px.

---

## 5) التحقق النهائي (البند 4)

- ✅ `node --check assets/js/app.js` → ناجح (EXIT=0).
- ✅ جميع الأقسام تُصيَّر بمحتواها الصحيح دون «شاشة بيضاء» أو رسالة «حدث خطأ غير متوقع».
- ✅ قسم إدارة المستخدمين المتعلق بالأصول يعمل بذات الإصدار الجديد.
- ✅ لا أخطاء في طرفية المتصفح، وجميع طلبات API المستخدمة بحالة 200.
- ✅ تم التحقق من القسمين الجديدين `payment` و`otp` بعد الإصلاح: 13 بطاقة تنقّل + اللوحات الخاصة بكل منهما على عرضي 1920px و390px.
- ✅ تم تنظيف الملفات المؤقتة (`_tmp_backup.php`, `_tmp_migrate.php`, `_tmp_schema.php`).

**الملفات المُعدّلة في هذه الجولة:**
- [assets/js/app.js](file:///c:/xampp/htdocs/rihla-site/assets/js/app.js) — إصلاح توقيع `dashboardPaymentSettingsV2` وإدراج `navigation` في قسم OTP.
- [admin/_layout.php](file:///c:/xampp/htdocs/rihla-site/admin/_layout.php) — رفع إصدار `app.js` إلى `20261203-24`.

**خلاصة:** صفحة الإعدادات وتبويباتها الـ13 تعمل بشكل مستقر، خياراتها مكتملة مقابل ما يدعمه الخادم، وعرضها متوافق مع الشاشات والوضعين النهاري والليلي.
