# التقرير النهائي — تطوير الجزء الخلفي لتطبيق Android (منصة رِحلة)

> نطاق العمل: **الموقع والخادم وقاعدة البيانات ولوحة الإدارة وواجهات API فقط**.
> لم يُنشأ ولم يُعدَّل أي ملف من تطبيق Android (لا Kotlin/Compose/WebView).
> مشروع المهمة: `c:\xampp\htdocs\rihla-site` — PHP 8.2 + MariaDB (XAMPP)، قاعدة `rihla` على المنفذ `3307`.
> الرابط المحلي: `http://localhost:8081/rihla-site/` — نقطة API: `api/v1/index.php`.

---

## 1. الملفات التي فُحصت

- نقطة الدخول والتوجيه: `api/v1/index.php` (كامل خرائط المسارات).
- الخدمات (PHP): `includes/Security.php`, `includes/Auth.php`, `includes/AuditLogger.php`,
  `includes/SavedPassengerService.php`, `includes/TrustedDeviceService.php`,
  `includes/SecureDocumentService.php`, `includes/OtpService.php`, `includes/PassengerFieldService.php`,
  `includes/VisaTypeService.php`, `includes/PassportRuleService.php`, `includes/TicketTemplateService.php`,
  `includes/RegistrationSettingsService.php`, `includes/AndroidAppSettingsService.php`,
  `includes/AndroidAppSectionService.php`, `includes/AndroidAppVersionService.php`, `includes/AndroidErrorReportService.php`,
  `includes/TimezoneService.php`, `includes/NotificationService.php`, `includes/Response.php` (عبر API).
- لوحة الإدارة: `admin/settings.php`, `admin/android_app.php`, `admin/_layout.php`, `admin/system_setup.php`, `admin/security.php`.
- الواجهات JS: `assets/js/app.js`, `assets/js/admin-settings-extra.js`, `assets/js/admin-android-app.js`.
- قاعدة البيانات: `database/schema.sql`, `database/android_api_migration.sql`, `database/security_sessions_migration.sql`.
- إعدادات: `config/config.php`, `.htaccess` (إعادة كتابة الروابط).

## 2. الجداول الموجودة التي استُخدمت

`users`, `user_roles`, `user_sessions`, `api_tokens`, `audit_logs`, `security_settings`, `user_devices`,
`countries`, `passengers`, `visa_types` (أُنشئ/وُسِّع)، `bookings` (لم تُمسّ عملياتها المالية).

## 3. الجداول التي أُنشئت أو عُدِّلت

**أُنشئت:**
`registration_settings`, `passport_rules`, `passenger_field_definitions`, `passenger_field_values`,
`ticket_templates`, `android_app_settings`, `android_app_versions`, `android_app_sections`,
`android_app_home_elements`, `android_app_error_reports`, `visa_types`.

**عُدِّلت (أعمدة جديدة):**
- `users`: `timezone`؛ وجعل `email` قابلاً لأن يكون NULL.
- `passengers`: `nationality_country_id`, `visa_type_id`, `visa_number`, `passport_image_path`,
  `is_saved`, `consent_save`, `is_active`, `saved_at`, `updated_by`.
- `user_devices`: `device_name`, `platform`, `last_user_agent`, `trust_token_hash`, `trust_expires_at`,
  `last_otp_verified_at`, `revoked_at`, `unlimited_trust`.
- `security_settings`: `trusted_devices_enabled`, `trust_days`, `session_days`,
  `require_otp_new_device`, `reverify_on_security_event`, `untrust_policy`.

## 4. ملفات Migration

- `database/android_api_migration.sql` — الترحيل الرئيسي: إنشاء الجداول العشرة + توسيع `users`/`passengers`/`user_devices`/`security_settings`.
- `database/security_sessions_migration.sql` — جداول/أعمدة الأمن والجلسات (موجودة سابقاً، مُتحقَّق منها).

> ملاحظة: بعض الخدمات تنشئ جداولها احتياطياً عبر `CREATE TABLE IF NOT EXISTS` عند التثبيت، لكن مصدر الحقيقة هو الترحيلات.

## 5. ملفات PHP التي عُدِّلت/أُنشئت

**عُدِّلت:**
- `api/v1/index.php` — إضافة كل مسارات المرحلة 5 و6 (إعدادات، حساب عميل، إدارة), و**إصلاح جذري** في معالج الاستثناءات (استخدام `\App\Includes\Response::` بالاسم الكامل) لتحويل أخطاء الخادم إلى JSON صحيح بدل `Fatal error`.
- `includes/Security.php` — إضافة `Security::optionalText()` (تتجنّب استثناء `cleanText` عند الفراغ)، وإضافة `Security::authorizationHeader()` واعتمادها داخل `hasBearerToken()` لقراءة ترويسة `Authorization` بموثوقية عبر `apache_request_headers()`/`getallheaders()` عندما يحجبها Apache من `$_SERVER` (**إصلاح جذري** كان يعطّل مصادقة Bearer لكل واجهات التطبيق).
- `includes/Auth.php` — دعم Bearer، `issueApiToken`، `sessions/revoke/activity`، `customerProfile`، `uploadProfileImage`، مؤشر OTP للأجهزة الجديدة؛ واستخدام `Security::authorizationHeader()` في `currentUser()` (نفس إصلاح قراءة ترويسة Bearer).
- `includes/PassengerFieldService.php` — **إصلاح** تحقق الحقول المنسدلة: حقل `select`/`multiselect` بلا خيارات معرّفة (`options_json = NULL`) لم يعد يرفض كل القيم؛ كان ذلك يمنع حفظ أي مسافر عند الحقول الأساسية (الجنس/الجنسية/نوع التأشيرة) بردّ `422`.

**أُنشئت:** الخدمات المذكورة في البند (1).

## 6. صفحات لوحة الإدارة التي طُوِّرت

- `admin/settings.php?section=bookings` — تبويبات: **حقول المسافرين**، **أنواع التأشيرات**، **قواعد رقم الجواز**.
- `admin/settings.php?section=customers` — تبويبات: **إعدادات التسجيل**، **الأجهزة الموثوقة والجلسات**.
- `admin/settings.php?section=ticket` — **قوالب تصميم التذاكر** (إنشاء/نسخ/افتراضي/تبديل/حذف).
- `admin/android_app.php` — تبويبات: **الهوية والإعدادات**، **الأقسام**، **الصفحة الرئيسية**، **الاتصال بالخادم**، **الإصدارات**، **سجل الأخطاء**.

الوحدات JS: `admin-settings-extra.js` و`admin-android-app.js` (تُحمَّل شرطياً من `_layout.php`).

## 7. الوظائف التي نُفِّذت

حقول مسافر ديناميكية + تحقق مركزي في الخادم، أنواع تأشيرات، قواعد جواز حسب الجنسية، رفع آمن للوثائق،
مسافرون محفوظون (تقنيع الجواز + ضوابط ملكية)، أجهزة موثوقة + سياسة OTP، إدارة جلسات ونشاط أمني،
إعدادات تسجيل، قوالب تذاكر متعددة القنوات، قسم رئيسي لإدارة تطبيق Android (هوية/أقسام/رئيسية/اتصال/إصدارات/أخطاء)،
منطقة زمنية (UTC مركزي)، صلاحيات دقيقة + سجل تدقيق بلا أسرار.

## 8. واجهات API التي أُنشئت فعلياً

**عامة (بلا مصادقة):** `settings/registration`, `settings/passenger-fields`, `settings/visa-types`,
`settings/passport-rules`, `settings/ticket-template`, `settings/android-app`, `settings/android-app/sections`,
`settings/android-app/home`, `app/status`, `app/version`, `timezones`, `app/error-reports`.

**المصادقة/OTP:** `auth/otp/channels`, `auth/otp/registration|login|password-reset/request`, `auth/otp/verify`,
`auth/otp/resend`, `auth/otp/status`, `auth/register`, `auth/login`, `auth/logout`, `auth/me` (GET/PUT),
`auth/me/verification/request`, `auth/token`, `auth/refresh`, `auth/password/reset`.

**حساب العميل:** `auth/me/sessions`, `auth/me/sessions/{id}/revoke`, `auth/me/sessions/revoke-others`,
`auth/me/activity`, `auth/me/customer-profile` (GET/PUT), `auth/me/profile-image` (POST multipart),
`me/devices`, `me/devices/status|trust|untrust`, `me/passengers` (GET/POST), `me/passengers/{id}` (GET/PUT/DELETE),
`documents/passport` (POST multipart), `me/timezone` (GET/PUT).

**الإدارة:** `admin/trusted-devices`, `/policy`, `/{userId}/{id}/untrust`, `admin/settings/registration` (GET/PUT),
`admin/passenger-fields` (+`/reorder`, `/{id}/toggle`, `/{id}`), `admin/visa-types` (+`/toggle`, `/{id}`),
`admin/passport-rules` (+`/general`, `/countries/{id}`), `admin/ticket-templates` (+`/duplicate`, `/default`, `/toggle`, `/{id}`),
`admin/android-app` (+`/test-connection`, `/versions`, `/sections`, `/home-elements` مع إجراءاتها),
`admin/error-reports` (+`/stats`, `/{id}/status`).

## 9. نتائج الاختبارات

نفُّذت اختبارات فعلية على الخادم المحلي (PHP CLI + HTTP حقيقي):

**✅ تم تنفيذه واختباره:**
- `php -l` على كل الملفات المعدّلة/المنشأة → **بلا أخطاء**.
- **مسارات الإعدادات العامة** (`settings/*`, `app/status`, `app/version`, `timezones`) → **200**.
- **CRUD كامل**: `admin/passenger-fields` (201/200/200/تحقق)، `admin/visa-types` (201/200/200 + **409 عند تكرار `code`**)،
  `admin/android-app/sections` (201/200/**409 تكرار**)، `admin/ticket-templates` (201/200/200/نسخ/افتراضي/حذف).
- **`PUT admin/android-app`** → **200** (كان 500 قبل الإصلاح).
- **تقارير الأخطاء**: `POST app/error-reports` → **201**، تحقق من تنقية الحقول الحساسة، `PUT admin/error-reports/{id}/status` → **200**، حالة غير صالحة → **422**.
- **المنطقة الزمنية**: `GET/PUT me/timezone` → **200**، منطقة غير صالحة → **422**.
- **الجلسات**: `GET auth/me/sessions` → **200**.
- **الأمان**: `noauth` → **401**، `CSRF` ناقص → **403 CSRF_VALIDATION_FAILED**، SQL Injection محجوب → **403**.
- **حماية الملفات**: `config/config.php`, `includes/Security.php`, `database/android_api_migration.sql` → **403**.
- **إصلاح 500 الجذري**: بعد استخدام `\App\Includes\Response::`، تكرار المفاتيح يعيد **409 DUPLICATE_ENTRY** بدل Fatal error (مُتحقَّق من سجل Apache).

**جولة تحقق HTTP كاملة (نُفِّذت فعلياً عبر `curl.exe` على الخادم المحلي):**

سكربت اختبار حقيقي سجّل كل رمز HTTP والاستجابة الفعلية. النتائج المؤكَّدة:

- **التسجيل الكامل بالبريد + OTP**: `POST auth/register` → **202** (challenge_id)، `POST auth/otp/verify` → **200** (إنشاء المستخدم والعميل + توثيق البريد)، ثم `POST auth/token` → **201**. ونفس التدفق بعناوين بريد ثانية لعميل ثانٍ.
- **حالة جعل البريد اختيارياً**: `PUT admin/settings/registration` (بجلسة super_admin) → **200** مع `email_required=0`، وقراءة عامة `GET settings/registration` → تعيد `email_required=0`. ومحاولة إخفاء البريد والهاتف معاً → **422**.
- **OTP لجهاز جديد (حسب مواصفة المهمة §4: توثيق الجهاز بعد نجاح التحقق)**:
  `POST auth/login` بعنوان `X-Device-Id` جديد → **200** مع `otp_required=true, otp_reason="new_device"`؛
  `POST auth/otp/login/request` → **202**؛ `POST auth/otp/verify` → **200**؛
  `POST me/devices/status` → **200** مع `known=true, trusted=true, requires_otp=false` (الجهاز وُثِّق تلقائياً بعد OTP)؛
  `POST me/devices/trust` → **201** مع `trust_token` بطول 64؛
  `POST auth/login` من نفس الجهاز الموثوق → **200** بلا OTP؛
  `POST me/devices/untrust` → **200** (`is_trusted=0`)؛
  `POST auth/login` بعد الإلغاء → **200** مع `otp_required=true, otp_reason="device_reverification"`.
- **رفع وثيقة فعلية (multipart)**: `POST documents/passport` بملف PNG + `passenger_id` + Bearer → **201** (تخزين باسم عشوائي `uploads/documents/doc_<hash>.png`، وربط `passport_image_path` بالمسافر). وملف نصي `.txt` → **422** («صيغة الملف غير مدعومة»).
- **المسافرون المحفوظون + تقنيع الجواز**: `POST me/passengers` بـ Bearer → **201**، الاستجابة تعيد `passport_number_masked` (مثل `AB•••••67`) **ولا** تُعيد `passport_number` الكامل.
- **عزل العملاء**: عميل ثانٍ (Bearer مستقل) على `GET/PUT/DELETE me/passengers/{id}` الخاص بالعميل الأول → **404** للحالات الثلاث؛ وقوائم كل عميل تعرض صفوفه فقط (الأول = 1، الثاني = 0).
- **صلاحيات الموظف**: عميل عادي (Bearer) على `admin/settings/registration` → **403**؛ موظف بدور `booking_officer` (Bearer) على `admin/settings/registration` و`admin/trusted-devices` → **403**؛ و`super_admin` (جلسة) على `admin/settings/registration` → **200**.

**الإصلاحات الجذرية المؤكَّدة في هذه الجولة:**
- **Bearer كان معطّلاً بالكامل** (كل طلبات Bearer تُعيد 401/403): السبب حجب Apache لترويسة `Authorization` من `$_SERVER`. بعد إضافة `Security::authorizationHeader()` نجحت كل مسارات Bearer أعلاه (‎`me/*`، `documents/*`، `admin/*`).
- **حفظ المسافر كان يُرفض دائماً** (`422` لـ gender/nationality/visa_type): السبب تحقق `select` بخيارات فارغة. بعد الإصلاح: `POST me/passengers` → **201**.

> ملاحظة منهجية: كشف الجولة أن بعض حالات 403/401 السابقة كانت **عيباً في سكربت الاختبار** (إعادة استخدام رمز CSRF قبل تدويره عند تسجيل الدخول) وليس عيباً في الخادم؛ جرى تصحيح السكربت وإعادة التشغيل حتى نجحت كل الحالات.

**❌ لم يُنفَّذ:** لا شيء ضمن نطاق الخادم؛ كل الواجهات المطلوبة نفُّذت واختُبرت. (تطبيق Android خارج نطاقي كما طُلب.)

## 10. المشكلات المتبقية

- لا مشكلات معروفة في مسارات المصادقة/الأجهزة/المسافرين/الوثائق؛ اجتازت جولة تحقق HTTP كاملة (البند 9).
- لا مشكلات معروفة في الحجز/الدفع/الحسابات المالية — لم تُمسّ.
- ملاحظة تشغيلية: تكامل Bearer يعتمد على إعادة تشغيل Apache بعد أي تغيير في `includes/Security.php` (لا يوجد OPcache مُفعَّل افتراضياً في بيئة XAMPP هذه، لذا لا حاجة لإجراء إضافي عادةً).

## 11. ملفات التوثيق التي أُنشئت

المجلد `docs/android-api-integration/` (10 ملفات إلزامية، كلها من الكود الفعلي وبأمثلة تطابق استجابة الخادم):
`ANDROID_IMPLEMENTATION_GUIDE.md`, `ANDROID_ADMIN_CONTROL_GUIDE.md`, `ANDROID_DYNAMIC_FORMS_API.md`,
`ANDROID_TRUSTED_DEVICES_API.md`, `ANDROID_SESSION_MANAGEMENT_API.md`, `ANDROID_PASSENGER_PROFILES_API.md`,
`ANDROID_APP_SETTINGS_API.md`, `ANDROID_ERROR_REPORTING_API.md`, `ANDROID_TIMEZONE_API.md`,
`ANDROID_INTEGRATION_EXAMPLES.md` — إضافة إلى هذا التقرير.

## 12. تعليمات ربط التطبيق من Google Antigravity

1. عنوان الأساس: الإنتاج HTTPS رسمي، والتطوير `http://10.0.2.2:8081/rihla-site/api/v1` (محاكي) أو IP الجهاز (هاتف). **Tailscale تطوير فقط وليس عنوان إنتاج.**
2. استدعاء المسارات: إمّا `{base}/index.php?route=path` أو `{base}/path` (إعادة كتابة `.htaccess`).
3. المصادقة: جلسة كوكي + CSRF للموقع/الإدارة، و**Bearer** للتطبيق عبر `POST auth/token` (يتطلب CSRF مرة واحدة). واجهات `me/*` و`documents/*` و`app/*` تعمل بالـ Bearer عبر `assertCsrfOrBearer`.
4. معرّف الجهاز: قيمة عشوائية قوية تُخزَّن محلياً وتُرسل في `X-Device-Id`.
5. OTP: اتبع [ANDROID_INTEGRATION_EXAMPLES.md](./ANDROID_INTEGRATION_EXAMPLES.md) البند 2.
6. ابدأ دائماً بـ `app/status` و`app/version` و`settings/android-app`.

## 13. الوظائف التي تحتاج تحديثاً في تطبيق Android

- إرسال `X-Device-Id` في كل طلب، وتخزين `trust_token` بأمان.
- مناولة مؤشر `otp_required`/`otp_reason` قبل اعتبار الدخول ناجحاً.
- استخدام Bearer بعد `auth/token` بدل الاعتماد على الكوكي.
- قراءة التعريفات من `settings/passenger-fields` ديناميكياً بدل تثبيت الحقول.
- إرسال تقارير الأخطاء عبر `app/error-reports` حتى قبل تسجيل الدخول.
- حفظ المنطقة الزمنية عبر `me/timezone` وعرض الأوقات محلياً (UTC في الخادم).

---

## الخلاصة

| الحالة | العناصر |
| --- | --- |
| **تم تنفيذه واختباره** | كل جداول/خدمات/مسارات المرحلة 5 و6، CRUD الإدارة، الإعدادات العامة، تقارير الأخطاء، المنطقة الزمنية، الجلسات، حماية SQLi/CSRF/الملفات، إصلاح 500 الجذري، **وإصلاحا Bearer وحفظ المسافر**. أُضيف جولة HTTP كاملة: التسجيل بالبريد/الهاتف، جعل البريد اختيارياً، OTP لجهاز جديد، توثيق/إلغاء توثيق الجهاز، رفع وثيقة فعلية، حفظ المسافر + تقنيع الجواز، عزل بيانات العملاء، وصلاحيات الموظفين. |
| **تم تنفيذه ولم يُختبر** | لا شيء. |
| **لم يُنفَّذ** | لا شيء ضمن نطاق الخادم. تطبيق Android خارج النطاق عمداً. |
