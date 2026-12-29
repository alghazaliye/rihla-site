# تقرير تطوير تجربة التسجيل وإنشاء الحساب — هيا نسافر (HAYYA NSAFFER)

**التاريخ:** 2026-12-29  
**النطاق:** تطبيق Flutter (`flutter_app/`) + تعديلات API وقاعدة البيانات ولوحة إعدادات الإدارة فقط (دون تعديل واجهة الموقع العامة أو إعادة تصميمها).

---

## 1. الوضع قبل التعديل
- كانت إعدادات `login_settings` تخلط بين تفعيل **تسجيل الدخول** وتفعيل **إنشاء الحساب** (`email_login_enabled`, `phone_login_enabled`, `google_login_enabled`)، فلم يكن ممكنًا إيقاف التسجيل بطريقة معيّنة دون منع المستخدمين الحاليين من تسجيل الدخول بها.
- في Flutter، كان `LoginMethodsConfig.fromJson` يُجبر البريد الإلكتروني على أن يكون مفعّلًا تلقائيًا إذا عطّلت الإدارة جميع الطرق، مما يمنع ظهور رسالة التوقف المؤقت في شاشة التسجيل.
- في مسار رقم الهاتف، كان اختيار الدولة عبر قائمة منسدلة عادية (`DropdownButtonFormField`) غير قابلة للبحث، ولم تكن دالة `Validators.normalizeE164Phone` تحمي من تكرار رمز الدولة إذا أدخله المستخدم يدويًا (مثل `967777123456` أثناء اختيار `+967`).
- في مسار OTP، كان الإدخال حقل نص واحد عادي بدل خانات أرقام مقسّمة (`OtpPinBoxes`).
- في مسار Google، كان استدعاء `auth/google/login` من شاشة التسجيل ينشئ الحساب بصمت بكلمة مرور عشوائية وقد يربط تلقائيًا بالبريد الإلكتروني وحده عند تفعيل `auto_link_by_email`، بدل المرور عبر شاشة «أكمل بيانات حسابك» ورفض الربط التلقائي بالبريد.
- في `Auth::registerCustomer` كان فحص تكرار الهاتف `phone = :phone` قد يتصادم مع قيم `''` الفارغة عند وجود مستخدمين بلا هاتف (مثل مستخدمي Google/Email).
- لم تكن هناك تحكمات منفصلة في `otp_email_enabled` و`phone_otp_enabled` ضمن لوحة `admin/login-settings`.

---

## 2. الوضع بعد التعديل
التدفق الموحّد الجديد في تطبيق Android/Flutter:
`اختيار طريقة التسجيل ← إدخال الهاتف أو البريد أو اختيار Google ← التحقق من الهوية عند الحاجة ← أكمل بيانات حسابك ← إنشاء الحساب ← الدخول إلى التطبيق (/home)`

أبرز التحسينات:
1. فصل كامل بين مفاتيح **الدخول** ومفاتيح **التسجيل** لكل طريقة (`email`, `phone`, `google`) بالإضافة إلى مفاتيح إلزام OTP لكل طريقة (`email_otp_enabled`, `phone_otp_enabled`).
2. السماح بتعطيل جميع طرق التسجيل مؤقتًا من الإدارة مع عرض رسالة واضحة وزر تحديث داخل التطبيق، دون التأثير على تسجيل دخول المستخدمين الحاليين.
3. اختيار دولة قابل للبحث (بالاسم العربي/الإنجليزي أو رمز الاتصال مع الأعلام) + منع تكرار رمز الدولة + تطبيع E.164.
4. واجهة إدخال رمز تحقق بخانات مقسّمة (`OtpPinBoxes`) تدعم اللصق والتعبئة التلقائية ومؤقت انتهاء الصلاحية وعداد إعادة الإرسال وزر تعديل الهاتف/البريد.
5. مسار Google مخصّص للتسجيل (`POST auth/google/register`):
   - **الحالة 1 (حساب جديد):** لا ينشئ حسابًا بصمت؛ يُصدر جلسة تحقق مؤقتة صالحة مرة واحدة (30 دقيقة) وينقل المستخدم إلى شاشة «أكمل بيانات حسابك».
   - **الحالة 2 (مرتبط مسبقًا بنفس `sub`):** يسجّل الدخول مباشرة وفق السياسات الأمنية الحالية (مع OTP عند الجهاز الجديد إن كان مفعّلًا).
   - **الحالة 3 (البريد مستخدم لحساب موجود):** يرفض الربط التلقائي بالبريد وحده ويُرجع `409 GOOGLE_EMAIL_EXISTS_SIGN_IN_TO_LINK` مع زر للانتقال لتسجيل الدخول والربط من إعدادات الأمان.
6. شاشة موحّدة «أكمل بيانات حسابك» تعرض الهوية الموثّقة للقراءة فقط (مع أيقونة قفل)، الاسم الكامل (`full_name`)، اختيار صورة حساب اختيارية، هاتف اختياري (على مسار البريد وGoogle فقط — ولا يظهر حقل البريد إطلاقًا في مسار الهاتف ويُرسل `email: ""` حرفيًا)، دولة/مدينة اختياريين، كلمة مرور وتأكيدها مع أزرار إظهار/إخفاء مستقلة وفحص حي لسياسة كلمة المرور القادمة من الخادم (`PasswordPolicy`).
7. حفظ سلامة البيانات في `Auth::registerCustomer`: تخزين الهاتف الفارغ كـ `NULL` وفصل فحص تكرار البريد (`DUPLICATE_EMAIL`) عن الهاتف (`DUPLICATE_PHONE`)، وعدم وسم البريد/الهاتف كموثّق إذا كان OTP موقوفًا (`otp_skipped`).

---

## 3. الشاشات والودجت التي تم تطويرها
- `flutter_app/lib/presentation/screens/auth_screens.dart`: إعادة تطوير `RegisterScreen` بالكامل (المراحل 1–5، بطاقة الإيقاف الكامل، انتقالات `AnimatedSwitcher` سلسة، اختيار صورة حساب اختيارية، دعم الوضعين الفاتح والداكن).
- `flutter_app/lib/presentation/widgets/auth_widgets.dart`:
  - تطوير `PhoneWithCountryField` ليفتح نافذة بحث سفلية (`_CountryPickerSheet`) بالاسم العربي/الإنجليزي ورمز الدولة مع الأعلام.
  - إضافة `OtpPinBoxes` لإدخال رمز OTP في خانات أرقام مقسّمة.
- `flutter_app/lib/domain/models/config_models.dart`: تحديث `LoginMethodsConfig`, `RegistrationSettings`, `GoogleAuthConfig`.
- `flutter_app/lib/domain/models/core_models.dart`: إضافة `GoogleRegisterOutcome`.
- `flutter_app/lib/core/utils/validators.dart`: تحديث `normalizeE164Phone` لمنع تكرار رمز الدولة، وتحديث `validatePassword` لسياسات الخادم، وتوسيع `formatAuthErrorMessage` برسائل عربية واضحة لكل حالات الخطأ.
- `flutter_app/lib/data/repositories/hayya_repository.dart`: إضافة `startGoogleRegistration` وتوسيع `completeRegistration` لإرسال `method` و`password_confirmation` (مع إبقاء `email: ""` حرفيًا على مسار الهاتف).

---

## 4. واجهات API المعدّلة والمضافة
| المسار | الطريقة | التعديل |
| --- | --- | --- |
| `settings/login-methods` | `GET` | يُرجع الآن حقول التسجيل المنفصلة (`*_register_enabled`) وحقول OTP (`email_otp_enabled`, `phone_otp_enabled`) بجانب حقول الدخول |
| `admin/login-settings` | `GET/PUT` | يقرأ ويحفظ حقول الدخول والتسجيل وOTP بشكل مستقل (مع السماح بتعطيل جميع طرق التسجيل بينما يُلزم وجود طريقة دخول واحدة على الأقل) |
| `settings/registration` | `GET` | يُضمّن الآن `password_policy` الحيّ من `PasswordPolicy::settings($database)` |
| `auth/registration/identity` | `POST` | يتحقق من تفعيل طريقة التسجيل (`METHOD_REGISTRATION_DISABLED`)، ويفحص عدم التكرار (`DUPLICATE_EMAIL` / `DUPLICATE_PHONE`)، ويحترم إعداد OTP الخاص بالطريقة |
| `auth/google/register` | `POST` | **جديد:** يعالج الحالات الثلاث لتسجيل Google دون ربط تلقائي بالبريد أو إنشاء صامت |
| `auth/registration/complete` | `POST` | يدعم `email` و`phone` و`google` عبر جلسة تحقق مؤقتة صالحة مرة واحدة، ويفرض القيم الموثّقة من الجلسة، ويربط `user_identities` ذريًا لحسابات Google الجديدة |

---

## 5. إعدادات لوحة التحكم وقاعدة البيانات
- **ملف الترحيل:** `database/migrations/20261229_29_registration_method_controls.sql` (أعمدة إضافية فقط على `login_settings` صف واحد `id=1`: `email_register_enabled`, `phone_register_enabled`, `google_register_enabled`, `email_otp_enabled`, `phone_otp_enabled`).
- **ملف التراجع (Rollback):** `database/migrations/20261229_29_registration_method_controls_rollback.sql`.
- **توثيق الترحيل:** أُضيف القسم الخاص بالمرحلة 29 في `database/migrations/MIGRATION_LOG.md`.
- **لوحة الإدارة (`assets/js/app.js`):** تحديث دالة `renderLoginMethodsSection` فقط لإظهار أقسام منفصلة لطرق الدخول وطرق التسجيل وإلزام OTP لكل طريقة — دون أي تغيير على صفحات دخول/تسجيل الموقع العامة.

---

## 6. الخدمات الحالية التي أُعيد استخدامها (دون إنشاء بدائل موازية)
- `LoginSettingsService`
- `RegistrationSettingsService`
- `GoogleAuthService` + `GoogleTokenVerifier`
- `OtpService` (وقنوات البريد/SMS/واتساب الموجودة في لوحة التحكم)
- `Auth` (`registerCustomer`, `markChannelVerified`, `loginVerifiedUser`, `isCurrentDeviceTrusted`)
- `PasswordPolicy`
- `PhoneService`
- `SecretVault` و`AuditLogger`
- `HayyaRepository.uploadProfileImage` + `image_picker` (الموجود مسبقًا في `pubspec.yaml`)
- `GoogleIdTokenProvider` (عبر حزمة `google_sign_in`)

---

## 7. الاختبارات المنفّذة والنتائج الفعلية (بكل شفافية)
- **أدوات البيئة المتوفّرة:** `python3`, `node`, `sqlite3`.
- **أدوات غير متوفّرة في بيئة التحرير السحابية:** `php`, `mysql`/`mariadb`, `flutter`, `dart`. لذلك **لم يتم** تشغيل `flutter test` أو `php` أو تطبيق الترحيل SQL فعليًا على قاعدة MariaDB داخل هذه البيئة.
- **ما تم تنفيذه والتحقق منه فعليًا:**
  1. فحص صياغة JavaScript عبر `node --check assets/js/app.js` ← **نجح (`JS_SYNTAX_OK`)**.
  2. فحص ساكن شامل بـ Python على 7 ملفات Dart و6 ملفات PHP وملفي الترحيل/التراجع ← **نجح (`STATIC_VERIFY_OK`, 0 errors)**:
     - توازن الأقواس وعلامات التنصيص والتعليقات.
     - عدم وجود أصناف Dart مكررة.
     - عدم وجود أي `client_secret` أو `GOCSPX-` داخل `flutter_app/lib`.
     - التحقق من قاعدة إرسال `email: ""` في مسار الهاتف وعدم وجود متغير قديم `_isDuplicateError`.
     - التحقق من تطابق أعمدة Migration 29 مع Rollback.
     - اختبار منطق `normalizeE164Phone` المكافئ على حالات تكرار رمز الدولة (`967777123456`, `00967777123456`, `0777123456`, `+967 777-123-456`, `966501234567`, `0501234567`) ← **نجح**.
- **ملفات اختبار جاهزة للتشغيل على بيئتك المحلية (XAMPP + Flutter SDK):**
  - `flutter_app/test/unit/registration_upgrade_test.dart` (`flutter test test/unit/registration_upgrade_test.dart`)
  - `tests/registration_unified_flow_test.php` (`php tests/registration_unified_flow_test.php`)

---

## 8. الملاحظات والمهام المتبقية عند التشغيل المحلي
1. تطبيق ملف الترحيل `database/migrations/20261229_29_registration_method_controls.sql` على قاعدة MariaDB في XAMPP (مع أخذ نسخة احتياطية مسبقًا كما هو معتاد).
2. تشغيل `php -l` على الملفات الخمسة المعدّلة (`LoginSettingsService.php`, `Auth.php`, `GoogleAuthService.php`, `OtpService.php`, `api/v1/index.php`) وتشغيل `tests/registration_unified_flow_test.php`.
3. تشغيل `flutter analyze` و`flutter test test/unit/registration_upgrade_test.dart` داخل بيئة تحتوي Flutter SDK، واختبار الـ 12 سيناريو على جهاز/محاكي Android فعلي (بما فيها Google Sign-In ورفع صورة الحساب وانقطاع الإنترنت).
4. **تنبيه أمني تشغيلي:** تذكّر أن خادم PHP الحالي يحفظ إعدادات Google (بما فيها Client Secret المشفّر عبر `SecretVault`) وإعدادات OTP في قاعدة البيانات فقط، ولا تُحفظ أي أسرار داخل تطبيق Flutter.

---

## 9. خطوات إعداد Google Cloud المطلوبة لتشغيل تسجيل Google على Android
1. افتح [Google Cloud Console](https://console.cloud.google.com/) واختر المشروع المرتبط بـ **HAYYA NSAFFER**.
2. فعّل شاشة الموافقة **OAuth Consent Screen** (External) وأضف البريد الإلكتروني للدعم ونطاقات الخصوصية.
3. من **APIs & Services → Credentials** أنشئ/تحقّق من:
   - **Web Client ID** (يُضبَط في لوحة التحكم `google_auth_settings.web_client_id` ويُمرّر كـ `serverClientId` في Flutter لاستخراج `id_token`).
   - **Android OAuth Client ID** مربوطًا باسم الحزمة الفعلي لتطبيق Flutter وبصمتي **SHA-1** و**SHA-256** لكل من نسخة التطوير (Debug) ونسخة الإصدار (Release / Play App Signing).
4. أدخل `Web Client ID` (و`Android Client ID` واسم الحزمة والبصمات) في لوحة تحكم **إعدادات Google** بالموقع، وفعّل:
   - `enabled = 1`
   - `registration_enabled = 1`
   - `show_app = 1`
5. من لوحة **طرق الدخول والتسجيل**، فعّل خيار **التسجيل باستخدام Google** (`google_register_enabled`) واضغط حفظ.
6. تأكد من عدم وضع **Client Secret** في كود Flutter أو ملفات APK إطلاقًا؛ يكفي أن الخادم يتحقق من توقيع `id_token` ومطابقة `aud` و`iss` و`exp`.
