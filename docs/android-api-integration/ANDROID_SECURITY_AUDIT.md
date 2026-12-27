# تقرير التدقيق الأمني لتكامل Android وPHP

## 1. النتائج التي تم إصلاحها في هذه الدورة

| المجال | الملف | المشكلة | الأثر | الحالة | الإصلاح |
| --- | --- | --- | --- | --- | --- |
| إبطال الرموز عند الخروج | `includes/Auth.php` | `logout()` كان ينهي جلسة الويب فقط دون إبطال صف `api_tokens`. | مرتفع | تم الإصلاح | إبطال `token_hash` في `api_tokens` عند إرسال `Authorization: Bearer`. |
| حماية `auth/refresh` | `api/v1/index.php` | المسار لم يستدعِ `Security::assertCsrf()` أو `assertCsrfOrBearer()`. | متوسط | تم الإصلاح | إضافة `Security::assertCsrfOrBearer()`. |
| تسريب بيانات العمولات في `trips/{id}` | `includes/ReferenceService.php` | `SELECT t.*` يعيد `agent_commission_type` و`agent_commission_value` و`created_by` لغير المصادقين (لوحظ حيًا). | متوسط | تم الإصلاح | استبدال `SELECT t.*` بأعمدة عامة محددة فقط. |
| تسريب `commission_original_amount` | `includes/BookingService.php` | `redactInternalFinancials()` لم يكن يحذف `commission_original_amount`. | منخفض | تم الإصلاح | إضافته إلى قائمة `unset(...)`. |
| قيد الخصم للعملاء | `includes/BookingService.php` | تمرير `discount_amount` من الطلب الخام للإجراء المخزّن (كان محميًا داخل الإجراء فقط). | متوسط | تم الإصلاح | فرض `0.0` في PHP لغير الوكلاء ومدير النظام كدفاع إضافي. |
| عنوان الخادم وتجاوز Secrets | `app/build.gradle.kts`, `NetworkConfig.kt` | حقن عنوان `http://100.88.166.4:8081` من Secrets أدى لفشل HTTPS/Cleartext. | مرتفع | تم الإصلاح | رفض أي عنوان HTTP أو قديم وإجبار HTTPS الإنتاجي. |
| تسريب مفاتيح الخادم داخل `BuildConfig` | `app/build.gradle.kts` | إضافة Secrets Gradle Plugin تقرأ ملف `.env`/`.env.example` الخاص بـ PHP وتحاول حقن `DB_*`, `SMTP_*`, `RIHLA_ENCRYPTION_KEY`, `PAYMENT_*`, `ERTIQASOFT_*` في `BuildConfig.java` (كسر البناء على القيم الفارغة وخطر تضمين أسرار في APK). | مرتفع | تم الإصلاح | استبعاد جميع مفاتيح الخادم عبر `secrets.ignoreList` والتحقق من `BuildConfig.java` المولّد. |

## 2. الضوابط الأمنية المتحقَّق منها

- **HTTPS وHSTS:** الاستضافة تفرض HTTPS مع تحويل `301` من HTTP وتعيد `strict-transport-security: max-age=63072000; includeSubDomains; preload`، وملف `network_security_config.xml` يمنع `cleartextTrafficPermitted="false"` في `main` و`debug`.
- **تخزين الجلسات في Android:** `EncryptedSessionStore` يشفّر `bearer_token`, `csrf_token`, `session_cookies`, `trust_token`, `device_identifier` عبر Android Keystore (`AES/GCM/NoPadding`).
- **تخزين كلمات المرور وSQL:** `Auth.php` يستخدم `password_hash`/`password_verify` مع حد محاولات دخول (5 محاولات/15 دقيقة)، واستعلامات API تستخدم Prepared Statements.
- **حماية رفع الملفات:** `uploadProfileImage()` و`uploadPaymentReceipt()` تتحققان من `UPLOAD_ERR_OK` والحجم والأبعاد و`getimagesize` (`jpg/png/webp`) وأسماء ملفات عشوائية مع `uploads/.htaccess`.
- **منع الوصول غير المصرح به:** تم اختبار 10 مسارات خاصة حيًا (`auth/me`, `bookings`, `tickets`, `notifications`, `me/passengers`, `me/devices`, `me/timezone`, `auth/me/sessions`, `auth/me/customer-profile`, `fee-policy`) وأرجعت جميعها `401`.
- **حماية CORS:** لم يُلاحظ ترويسة `Access-Control-Allow-Origin: *` في فحص `Origin: https://evil.example.com`.

## 3. نقاط تتطلب متابعة يدوية

1. **التحقق من منع الوصول المباشر لـ `config/config.php` على الاستضافة** بعد هدوء تحدي `nginx` (عادت صفحة WAF HTML خلال الفحص، بينما أرجع `database/rihla.sql` و`TEST_ACCOUNTS.md` رمز `403`).
2. **استبعاد ملفات التشخيص المحلية من أي نشر مستقبلي:** `check_db_pass.php`, `debug_ertiq_login.php`, `test_ertiq_login.php`, `verify_pass.php`, `apilogin.txt`.
3. **إعداد قواعد WAF في الاستضافة** للسماح بطلبات التطبيق إلى `/api/v1/*` مع تفعيل Rate Limiting قياسي يعيد `429 JSON` بدل صفحة HTML.
4. **ملاحظة سباق المقاعد (Race Condition):** `sp_booking_create` يتحقق من تعارض المقاعد المتداخلة داخل معاملة (`booking_segments` overlap)، ولكن يوصى في مرحلة لاحقة بمراجعة إضافة قفل صفّي (`FOR UPDATE` على صف الرحلة أو جدول المقاعد) لمنع الحجز المتزامن اللحظي تمامًا.
