# تقرير التدقيق الشامل لتكامل تطبيق Android مع منصة هيّا نسافر

- **النطاق المعتمد:** `https://hayyansaffer.mihosting.site/`
- **عنوان API المُتحقَّق منه فعليًا:** `https://hayyansaffer.mihosting.site/api/v1/` (يدعم المسارات النظيفة و`index.php?route=` بنفس الموجّه عبر `.htaccess`)
- **تاريخ التدقيق:** 2026-12-26
- **حالة Git:** المجلد الحالي ليس مستودع Git (`fatal: not a git repository`)، لذلك لم تُنشأ فروع أو Commits محلية، وجرت التعديلات بصورة جراحية دون حذف أي أعمال سابقة.

## 1. ملخص تنفيذي قبل وبعد التدقيق

| المحور | الحالة قبل التدقيق | الإجراء المنفذ |
| --- | --- | --- |
| عنوان الخادم في Android | كان سر `RIHLA_API_BASE_URL` القديم (`http://100.88.166.4:8081/rihla-site/api/v1`) يُحقن أثناء البناء فيسبب `CLEARTEXT communication to 100.88.166.4 not permitted`. | تم فلترة العناوين القديمة وHTTP في `app/build.gradle.kts` و`NetworkConfig.kt` وحظر حقن `RIHLA_API_BASE_URL*` مباشرة في `BuildConfig`. |
| جدار الحماية (WAF) على الاستضافة | عند إرسال طلبات متتالية سريعة، يعيد خادم `nginx` صفحة HTML (`Security Check Required`) بحالة `HTTP 200` (و`405` لطلبات `POST`) مما يسبب أخطاء تحليل JSON في التطبيق. | تمت إضافة كاشف HTML Challenge في `RihlaNetworkInterceptors.kt` برسالة عربية واضحة (`ApiError.RateLimited`)، وتقسيم طلبات الإقلاع في `RihlaAppViewModel.kt` إلى 3 موجات خفيفة. **مطلوب من مدير الاستضافة استثناء `/api/v1/*` من تحدي JS.** |
| مصادقة Bearer عند انتهاء الكوكي | عدة مسارات كتابة للعملاء كانت تستخدم `Security::assertCsrf()` فقط، بينما `auth/refresh` كان بلا تحقق CSRF. | تم تحويل مسارات العملاء الداعمة لـ Bearer إلى `Security::assertCsrfOrBearer()` في `api/v1/index.php` وإضافة `Security::assertCsrfOrBearer()` على `auth/refresh`. |
| إبطال رمز Bearer عند الخروج | `Auth::logout()` كان ينهي جلسة الويب فقط ولا يُبطل صف `api_tokens`. | تم تحديث `Auth::logout()` لإبطال `token_hash` في جدول `api_tokens` فور تسجيل الخروج. |
| تسريب حقول داخلية للعملاء/العامة | `ReferenceService::trip()` كان يستخدم `SELECT t.*` مما يكشف `agent_commission_type` و`agent_commission_value` و`created_by`، كما أن `redactInternalFinancials()` لم يكن يزيل `commission_original_amount`. | تم حصر أعمدة `ReferenceService::trip()` بالأعمدة العامة فقط، وإزالة `commission_original_amount` للعملاء في `BookingService.php`. |
| صلاحية `discount_amount` من العميل | `BookingService::create()` كان يمرّر قيمة `discount_amount` الخام إلى الإجراء المخزّن (رغم أن الإجراء نفسه يمنعها لغير الوكلاء). | أضيف قيد دفاعي في `BookingService::create()` يفرض `0.0` لغير الوكلاء ومدير النظام. |
| مخطط المقاعد بدون `segment_id` | المسار الحي `GET trips/77/seats` بدون `segment_id` يعيد `422 VALIDATION_ERROR`. | تمت إضافة استرجاع تلقائي لـ `defaultSegmentId` عبر `trips/{id}` داخل `RihlaRepositoryImpl.getSeatMap()`. |

## 2. فروقات النسخة الحية مقارنة بالكود المحلي (ملاحظات مهمة)

1. **`GET settings/android-app` الحي** يعيد حقولًا أقدم (`app_name`, `logo_path`, `splash_logo_path`, `splash_image_path`, `primary_color`, `secondary_color`, `background_color`, `intro_text`, `api_version`, `connect_timeout_seconds`, `response_timeout_seconds`, `maintenance_mode`, `maintenance_message`) ولا يضم بعد الحقول المضافة محليًا (`seat_map_style`, `allow_guest_browsing`, `show_support_contact`, إلخ). التطبيق يتعامل مع النقص بأمان.
2. **`GET settings/registration` الحي** لا يتضمن كائن `password_policy` الجديد بعد (`password_min_length: 8` فقط).
3. **`GET site-settings` الحي** أعاد `tagline_ar: "?? ???.. ???? ?????!"` (ترميز تالف في قاعدة البيانات الحية يتطلب تعديله من لوحة التحكم).
4. **`GET settings/android-app/home` الحي** ما يزال يحتوي لافتة `"مرحباً بك في رِحلة"` رغم تغيير اسم التطبيق إلى `"هيّا نسافر"`.
5. **`GET countries` الحي** يتضمن سجلًا تجريبيًا (`id: 4`, `"دولة اختبار نهائية"`, `+999`).
6. **`GET auth/otp/channels` الحي** يُرجع `enabled: 0` (OTP معطّل حاليًا من لوحة الإدارة).
7. ملفات التشخيص المحلية (`check_db_pass.php`, `debug_ertiq_login.php`, `test_ertiq_login.php`, `verify_pass.php`, `apilogin.txt`) غير منشورة على الاستضافة (أرجعت `404`) ويجب إبقاؤها خارج النشر.

## 3. ما تم التحقق منه فعليًا مقابل غير المختبر

- **تم اختباره حيًا (قراءة فقط):** `health` (مسار نظيف و`index.php?route=`)، `countries`، `cities?country_id=1`، `currencies`، `companies`، `routes`، `routes/7`، `stations?city_id=1`، `trips/upcoming`، `trips/77`، `trips/77/seats?segment_id=2`، `trips/77/seats` (422)، `trips/search`، `settings/*`، `timezones`، `site-settings`، `trip-display-public`، `payment-options`، `contact-channels`، `cms/*`، `language/context`، `auth/otp/channels`، `app/status`، `app/version`، وحماية `401` على كافة مسارات الحساب الخاصة، وحماية `403 CSRF_VALIDATION_FAILED` على `POST` دون CSRF.
- **غير مختبر حيًا (يتطلب حساب اختبار مخصص أو استثناء WAF):** دورة الكتابة الكاملة على الاستضافة (`register` -> `login` -> `createBooking` -> `uploadReceipt` -> `cancel` -> `updateProfile` -> `logout`) وتأكيد صفوف قاعدة البيانات الحية.
