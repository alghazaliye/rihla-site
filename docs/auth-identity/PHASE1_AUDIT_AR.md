# تقرير المرحلة الأولى — الفحص والتحليل قبل التنفيذ
## مشروع هيّا نسافر (HAYYA NSAFFER) — ميزتا: تسجيل الدخول بـ Google + توحيد أرقام الهواتف

- **نوع التقرير:** تحليل معماري (قراءة فقط — لم يتم تعديل أي ملف أو جدول).
- **التاريخ:** 2026-12-29
- **الفرع الحالي الفعلي:** `feature/flutter-official-app` (عليه تغييرات مالية غير مُلتزَمة — لم يُنشأ فرع التطوير بعد). فرع التطوير المقترح يُفرَّع من نقطة مستقرة، ولا يُدمج في `main` دون موافقتك.
- **قاعدة البيانات المفحوصة:** `rihla` على المنفذ `3307` (بيانات تجريبية).
- **المنهجية:** فحص الكود الفعلي + استعلامات قراءة على قاعدة البيانات الفعلية. لم يُعتمد أي اسم ملف أو جدول افتراضي.

---

## 0. الملخص التنفيذي

| المحور | الحالة الحالية | الحكم |
|---|---|---|
| تسجيل دخول Google (Web / Android / API / لوحة التحكم) | **غير موجود إطلاقًا** (لا كود، لا جدول، لا مكتبة) | بناء من الصفر مقابل بنية قابلة لإعادة الاستخدام |
| نظام المصادقة الحالي | جلسات PHP + Bearer token + أجهزة موثوقة + OTP | سليم ومتكامل — يجب البناء فوقه لا استبداله |
| تطبيق Android (Kotlin) وتطبيق Flutter | تطبيقان بنفس `applicationId` | تعارض مؤكد — يمنع تغيير المعرف |
| توحيد أرقام الهواتف | **غير موجود** — تنسيقات متضاربة في كل مسار | خلل مؤكد مع دليل حيّ |
| إعادة تعيين كلمة المرور بالهاتف | تفشل لأي حساب مخزّن بتنسيق مختلف | خلل مؤكد مع سبب جذري محدّد |
| الجداول/الخدمات القابلة لإعادة الاستخدام | SecretVault، AuditLogger، OtpService، RegistrationSettingsService، TrustedDeviceService | ممتازة كأنماط مرجعية |

**السبب الجذري الأساسي لمشكلة الهاتف مثبت بالدليل** (انظر القسم 9): حساب حقيقي رقمه مخزَّن بصيغة `+9660535924609` بينما بحث الاستعادة يستعلم عن `+9960535924609` → لا تطابق.

---

## 1. خريطة نظام تسجيل الدخول والتسجيل الحالي (الموقع الإلكتروني)

### 1.1 الصفحات

| الملف | الدور |
|---|---|
| `login.php` | نموذج الدخول فقط (بريد/اسم مستخدم + كلمة مرور) → يستدعي `auth/login` مباشرة. لا يحتوي نموذج تسجيل. |
| `reset_password.php` | استعادة كلمة المرور عبر 3 مراحل (تحديد الحساب → OTP → كلمة جديدة). يستدعي `auth/otp/password-reset/request` ثم `auth/otp/verify` ثم `auth/password/reset`. |
| `assets/js/app.js` | يحتوي دالة `openAuth(mode)` المشتركة التي تبني **نموذج التسجيل الكامل** (login/register) في الموقع. |
| `customer.php?auth=register` | نقطة فتح نموذج التسجيل. |

### 1.2 كيف يُبنى رقم الهاتف في نموذج تسجيل الموقع (موقع الخلل 1)

في `assets/js/app.js` (نحو السطر 1161–1194):

- قائمة رمز الدولة تحتوي **5 دول فقط**: `+967` اليمن (الافتراضي)، `+966` السعودية، `+971` الإمارات، `+20` مصر، `+90` تركيا. **لا يوجد +996 (قيرغيزستان)**.
- عند الإرسال يُدمج الرمز مع الأرقام يدويًا:

```js
const countryCode = String(values.phone_country_code || '+967').replace(/[^\d+]/g, '');
const localPhone  = String(values.phone || '').replace(/\D/g, '');
if (localPhone) {
  form.querySelector('[name="phone"]').value =
    localPhone.startsWith(countryCode.replace(/\D/g, '')) ? `+${localPhone}` : `${countryCode}${localPhone}`;
}
```

**النتيجة:** أي أرقام يكتبها المستخدم + أي رمز مختار = سلسلة مدموجة **بدون التحقق من خطة ترقيم الدولة** وبدون توحيد E.164.

- في نماذج المسافر/الحجز (`.phone-field`) قائمة أوسع (`PHONE_COUNTRY_CODES`, `app.js:775`) = 10 دول خليجية/مجاورة، وما زال لا يوجد بحث عن الدولة ولا +996.

### 1.3 مسار الخادم عند التسجيل

- `api/v1/index.php:292` → `auth/register`: إذا كان OTP مفعّلًا يستدعي `OtpService::startRegistration()`، وإلا `Auth::registerCustomer()`.
- `Auth::registerCustomer()` (السطر 32) و`registerCustomerAfterOtp()` (السطر 91): يخزّنان `phone` عبر `Security::cleanText(...)` **كما وصل — بلا أي توحيد**.
- `OtpService::startRegistration()` (السطر 258): يستخدم `normalizePhone()` (راجع القسم 8).

### 1.4 جدول `users` (المصدر الفعلي)

```
users: id, full_name, username, email(UNIQUE), phone varchar(32) NULL UNIQUE,
       password_hash, status enum(active/suspended/pending), email_verified_at, phone_verified_at, ...
```
- لا يوجد عمود لمعرّف خارجي (Google `sub`) ولا جدول هويات مرتبط.
- يوجد **UNIQUE index على `phone`**.

---

## 2. واجهات API الحالية ذات الصلة

جميع المسارات في `api/v1/index.php` (نمط: `?route=...`، طريقة HTTP، CSRF عبر `Security::assertCsrf()`):

| Route | Method | الوصف |
|---|---|---|
| `auth/register` | POST | تسجيل عميل (يوجّه إلى OTP إن كان مفعّلًا) |
| `auth/login` | POST | دخول (قد يعيد `otp_required`) |
| `auth/token` | POST | تبادل جلسة ↔ Bearer (يستخدمه Flutter) |
| `auth/logout` | POST | خروج |
| `auth/otp/channels` | GET | القنوات المتاحة |
| `auth/otp/registration/request` | POST | بدء تسجيل برمز |
| `auth/otp/login/request` | POST | بدء دخول برمز |
| `auth/otp/password-reset/request` | POST | بدء استعادة كلمة المرور |
| `auth/otp/verify` | POST | التحقق من الرمز |
| `auth/password/reset` | POST | تعيين كلمة مرور جديدة |
| `auth/otp/resend` | POST | إعادة إرسال |
| `auth/otp/status` | GET | حالة الجلسة |
| `admin/otp-settings` | GET/PUT | إعدادات OTP (صلاحية `manage_settings`) |

- توجد أيضًا مسارات إدارة الملف الشخصي/الجلسات/الأجهزة عبر `Auth` (مثل `startProfileVerification` عند تغيير البريد/الهاتف).

---

## 3. الجلسات ورموز الدخول والأجهزة الموثوقة

- `Auth::createSession()` + `Auth::issueApiToken()` + جدول `security_sessions`/`user_devices`/`login_attempts`.
- `Auth::getCurrentDeviceHash()` يوازن بين `X-Device-ID` و الكوكي `rihla_device_id`.
- حماية CSRF عبر ترويسة `X-CSRF-Token` (تدوير الرمز بعد التسجيل — `auth/otp/verify` يعيد `csrf_token`).
- `TrustedDeviceService` + إعدادات الأجهزة/الجلسات في `admin/settings.php` (قسم `customers`).

**الخلاصة:** أي مسار Google يجب أن يمر عبر نفس `Auth::createSession()` / `issueApiToken()` — لا نظام جلسات موازٍ.

---

## 4. نظام OTP الحالي (مُعاد استخدامه بالكامل)

- الخدمة: `includes/OtpService.php`. الجداول: `otp_challenges`, `otp_settings`, `otp_providers`, `otp_registration_payloads`.
- الأغراض (`PURPOSES`): `registration`, `login`, `password_reset`, `email_change`, `phone_change`, `test`.
- القنوات: `whatsapp`, `sms`, `email`. مزودون قابلون للتهيئة من `admin/otp_settings.php` + `assets/js/admin-otp-settings.js`.
- الأسرار (SMTP/توكنات المزودين) تُشفَّر عبر `SecretVault` (AES-256-GCM) — راجع القسم 7.
- `createChallenge()` يطبّق: تطبيع الوجهة، Rate limit، توليد الرمز، حفظ hash، تسجيل في `audit_logs`.

**قيد مهم:** `OtpService::normalizePhone()` هي **الدالة الوحيدة** لتطبيع الهاتف في المشروع، وهي ضعيفة (تفصيل في القسم 8)، والتحقق عبر OTP يعتمد عليها.

---

## 5. تطبيقات الجوال

يوجد تطبيقان بنفس `applicationId = com.aistudio.rihla.v2k9mx`:

| | تطبيق Android (Kotlin/Compose) | تطبيق Flutter |
|---|---|---|
| المسار | `app/src/main/java/com/example/` | `flutter_app/lib/` |
| شاشة الدخول | `ui/screens/AuthScreens.kt` (`LoginScreen` ~74–238) | `presentation/screens/auth_screens.dart` (`LoginScreen` 11–166) |
| التسجيل | يرسل `phone_country_code` **منفصلًا** عن `phone` | يرسل `phone_country_code` **منفصلًا** عن `phone` |
| دخول | `auth/login` | `auth/token` |
| تخزين الرموز | `androidx.security` + Keystore (`SecureSessionStore.kt`) | `flutter_secure_storage` (`secure_session_store.dart`) |
| OTP | كامل على الواجهة | كامل على الواجهة |
| مكتبة Google | **غير موجودة** | **غير موجودة** (`pubspec.yaml` بلا `google_sign_in`) |

**نقطتان حرجتان:**
1. **الخادم يتجاهل `phone_country_code` تمامًا** في `startRegistration`/`registerCustomer` (يقرأ `phone` فقط). لذلك تختلف نتيجة التسجيل من التطبيق عنها من الموقع.
2. **تعارض `applicationId`** بين التطبيقين — يمنع تغيير المعرف دون موافقة صريحة (قيد مثبت في ذاكرتك/الوثائق).

---

## 6. بنية إعدادات لوحة التحكم (مكان إضافة قسم Google)

- `admin/settings.php` قشرة PHP رقيقة (`require _layout.php` + `renderAdminPage`)، والواجهة تُبنى في `assets/js/app.js` داخل دالة `dashboardSettings`.
- تجميع الأقسام في `settingGroups` (`app.js:5090`):
  - **إعدادات المنصة:** `site`, `contact`, `password`
  - **الرحلات والمدفوعات:** `trips`, `banks`, `payment`, `otp`
  - **العملاء والحجوزات والتذاكر:** `bookings`, `customers`, `ticket`
- الصلاحية المطلوبة للصفحة: `manage_settings` (`admin/_layout.php`).
- الحفظ: `fetch` إلى `api/v1/index.php` مع `X-CSRF-Token` + JSON.

**⇒ مكان إضافة "إعدادات تسجيل الدخول باستخدام Google":** عنصر جديد في `settingGroups` (مجموعة "إعدادات المنصة" أو مجموعة جديدة "تسجيل الدخول الاجتماعي")، مع معالج قسم جديد في `dashboardSettings`، ومسارات API جديدة.

### الأنماط المرجعية الجاهزة (أفضل من إنشاء نظام جديد)

1. **`RegistrationSettingsService`** (`includes/RegistrationSettingsService.php`): إعدادات صف واحد (singleton `id=1`) مع `ensureTable()`, `get($actor)`, `publicSettings()`, `update($actor,$input)`, `assertManage()` + تسجيل تدقيق. **هذا هو النمط الأمثل لإعدادات Google.**
2. **نمط OTP settings**: جدول `otp_settings` + `OtpService` + مساران `admin/otp-settings` GET/PUT + صفحة `admin/otp_settings.php`.

---

## 7. الأمان والتشفير والتدقيق

- **`SecretVault`** (`includes/SecretVault.php`): `encrypt/decrypt/mask`، AES-256-GCM، بادئة `v1:`، المفتاح من `config.security.encryption_key` أو `RIHLA_ENCRYPTION_KEY`. **يُعاد استخدامه مباشرة لتشفير Google Client Secret.**
- **`AuditLogger::log(?int $userId, ?int $companyId, string $action, string $entityType, ?int $entityId, ?array $oldValues, ?array $newValues)`** → جدول `audit_logs` (**يُستخدم لتسجيل أحداث Google**).
- **`Security`**: `assertCsrf()`, `csrfToken()`, `jsonInput()`, `cleanText($v,$max=255)`, `escape()`.
- `bootstrap.php` يوفّر `$database` و`$languageService`؛ `api/v1/index.php` ينشئ `$auth`, `$otp`, والخدمات الأخرى.

---

## 8. حالة أرقام الهواتف — التحليل الفعلي

### 8.1 دالة التطبيع الوحيدة `OtpService::normalizePhone()` (السطر 538)

```php
public function normalizePhone(string $value, string $defaultCountry = '+967'): ?string
{
    // تحويل الأرقام العربية → لاتينية، حذف كل غير [0-9+]
    // 00 → +، ثم: إن لم يبدأ بـ + وطابق ^0?(7[0-9]{8})$ → أضف +967
    // ثم التحقق فقط بـ: /^\+[1-9][0-9]{7,14}$/
    // وإلا return null
}
```

**عيوبها:**
1. التحقق عام (طول/بنية) فقط — **لا يتحقق من خطة ترقيم الدولة** (لا libphonenumber، ولا أي مكتبة؛ لا يوجد `composer.json` أصلًا).
2. تحذف/تعالج الأصفار بطريقة تفترض أن كل رقم محلي يبدأ بـ 7 (اليمن/السعودية) — لا تصلح للدول الأخرى.
3. `+996...` يُمرَّر كما هو بلا أي تحقق من قواعد 996.
4. الرقم الذي يبدأ بـ 0 محليًا (مثل `07701052845` أو `0535924609`) لا يُعالج إلا إذا كان `7xxxxxxxx` بعد الصفر.

### 8.2 تنسيقات هواتف حقيقية متضاربة في جدول `users` (دليل حيّ)

```
id=5  7782018192         ← محلي بلا مفتاح
id=9  737987541          ← محلي
id=11 770105286457       ← 12 رقمًا (خطأ إدخال)
id=12 07701057284        ← يبدأ بصفر
id=13 777000002          ← محلي 9 أرقام
id=14 73815586111        ← 11 رقمًا
id=26 0505550001         ← سعودي محلي بصفر (وكيل)
id=27 +96755555          ← غير صالح (قصير جدًا)
id=31 73815555555        ← 11 رقمًا
id=53 +96755146468468    ← مدموج خطأ
id=54 07701052845        ← يبدأ بصفر
id=57 +9660535924609     ← الحساب محل الشكوى (راجع 8.3)
```

**لا يوجد أي نمط موحّد.** الهاتف يُكتب تارة محليًا وتارة بمفتاح وتارة بصفر بادئ وتارة مدموجًا خطأ.

### 8.3 السبب الجذري المُثبت لشكوى "+9960535924609"

**الدليل من قاعدة البيانات الحيّة:**

| المصدر | القيمة |
|---|---|
| `users.phone` (id=57) | `+9660535924609` |
| `users.email` (id=57) | `zz738155z5z@gmail.com` |
| `users.phone_verified_at` (id=57) | `2026-12-28 23:41:32` |
| `otp_challenges` (آخر تسجيل) | destination `+9660535924609` | channel `whatsapp` | purpose `registration` | status `verified` @ `23:41:18` |

**تسلسل الحدث:**
1. المستخدم أنشأ الحساب من نموذج تسجيل الموقع. كان رمز الدولة المختار/الافتراضي في الواجهة هو **`+966` (السعودية)**، بينما الرقم الذي أدخله يخص **`+996` (قيرغيزستان)**؛ لأن القائمة لا تحتوي `+996` أصلًا.
2. الدالة JS دمجت: `+966` + أرقام المستخدم → النص `+9660535924609`.
3. `OtpService::normalizePhone('+9660535924609')` **مرّرته كما هو** لأن التحقق عام فقط (`^\+[1-9][0-9]{7,14}$`) ولم يكشف أن الرقم **غير صالح لخطة السعودية** (بعد +966 يجب أن يبدأ بـ 5 ويتكوّن من 9 أرقام، والصفر البادئ غير مسموح).
4. حُفظ `+9660535924609` في `users.phone` وبُثّ الرمز إليه، ونُشِّط `phone_verified_at`.
5. عند استعادة كلمة المرور أدخل المستخدم `+9960535924609` → `normalizePhone` أعاد `+9960535924609` → الاستعلام بحث عن `phone = '+9960535924609' OR phone = '+9960535924609'` → **لا صف** → رسالة «هذا المستخدم أو الرقم غير موجود في قاعدة البيانات» (`ACCOUNT_NOT_FOUND`).

**الاستنتاج:** الرسالة **صحيحة تقنيًا**؛ الخلل الحقيقي وقع **وقت التسجيل** (دمج رمز خاطئ + غياب التحقق من خطة الترقيم + غياب توحيد E.164). لذلك إصلاح صفحة الاستعادة وحدها **لن يحل المشكلة** ما لم يُصحَّح الرقم المخزَّن ويُوحَّد الإدخال.

### 8.4 خلل مؤكد إضافي: الحسابات القديمة لا تستطيع استخدام الاستعادة بالهاتف

مثال id=13 رقمه `777000002` (محلي بلا مفتاح). عند الاستعادة:
- `normalizePhone('777000002')` → يطابق `^0?(7[0-9]{8})$` → يضيف الافتراضي → `+967777000002`.
- الاستعلام يبحث عن `+967777000002` أو `777000002`… الحقيقة: يبحث عن `phone = :phone` (المطَبَّع `+967...`) **أو** `phone = :raw_phone` (الرقم كما كتبه المستخدم).
- لكن المستخدم قد يكتب `777000002` فيطابق `raw_phone` ⇒ ينجح **فقط إذا كتب الرقم بنفس الصيغة المخزنة حرفيًا**. إن كتبه `0777000002` أو `+967777000002` ⇒ **فشل**.

⇒ الاستعادة بالهاتف هشّة وتعتمد على تطابق حرفي للصيغة.

### 8.5 مسارات أخرى للهاتف بتنسيق مختلف (تشتت منطقي)

| المسار | الملف | طريقة التعامل |
|---|---|---|
| تسجيل (بلا OTP) | `Auth::registerCustomer` | `cleanText` خام |
| تسجيل (بـ OTP) | `OtpService::startRegistration` | `normalizePhone` (ضعيف) |
| خلال OTP | `Auth::registerCustomerAfterOtp` | `cleanText` لما وصل من payload |
| دخول | `Auth::login` | مطابقة `phone` خام |
| بدء دخول OTP | `OtpService::startLogin` | `normalizePhone` + خام |
| استعادة كلمة المرور | `OtpService::startPasswordReset` | `normalizePhone` + خام |
| تعديل الملف | `Auth::updateCurrentUser` | `cleanText` خام |
| المسافرون/الحجز | `passengers.phone_country_code` + `phone` (عمودان منفصلان) | نموذج مختلف تمامًا |
| JS الموقع | `assets/js/app.js` | دمج يدوي للرمز + الأرقام |

**لا توجد خدمة مركزية واحدة** — وهذا هو تحديدًا ما يحذّر منه مستند المتطلبات.

### 8.6 قيود قاعدة البيانات ذات الصلة

- `users.phone`: `varchar(32)` + **UNIQUE**. أي ترحيل توحيد يجب أن يعالج التعارضات قبل فرض أي قيد جديد على الصيغة الموحّدة.
- توجد قيم غير صالحة (`+96755555`, `+96755146468468`, `73815586111`) ⇒ أي توحيد جماعي يجب أن يميّز: صالح/غير صالح/غامض-يحتاج مراجعة بشرية.

---

## 9. حالة Google OAuth الحالية

**لا شيء قائم على الإطلاق:**
- لا كود OAuth/OpenID (بحث `google|oauth|openid|gsi|googleapis|signinWithGoogle` لم يُخرج سوى خطوط Google Fonts ومفتاح دفع `client_secret_ciphertext` غير ذي صلة).
- لا جداول (`SHOW TABLES LIKE '%google%'` و`'%oauth%'` ⇒ فارغ).
- لا مكتبة (لا `composer.json`، ولا حزمة في `pubspec.yaml`، ولا اعتماد في Gradle).
- `client_secret_ciphertext` الموجود يخص **بوابات الدفع** فقط (في `payment_providers`).

**الجاهز للاستخدام فورًا:** `SecretVault` (تشغيل الأسرار)، `AuditLogger` (السجلات)، `Auth` (الجلسات/التوكن)، `OtpService` (التحقق)، نمط `RegistrationSettingsService` (إعدادات الصف الواحد)، نمط `admin/otp-settings` (المسارات).

> **قرار يحتاج موافقتك:** لا يوجد مطابق جاهز لمصادقة Google، لذا سنبنيها **داخل** نظامك (OAuth «خادم أول»/ Authorization Code + التحقق من ID Token على الخادم)، دون Firebase ودون استبدال نظام المصادقة.

---

## 10. الفجوات والمخاطر

1. **تشتت منطق الهاتف** في 8+ مسارات ⇒ لزم بناء خدمة مركزية `PhoneService` وإعادة توجيه كل المسارات إليها (مع الحفاظ على التوافق).
2. **بيانات هواتف غير صالحة/متضاربة** + قيد UNIQUE ⇒ الترحيل يتطلب تقريرًا مسبقًا (صالح/غير صالح/غامض/مكرر) وخطة Rollback، وعدم الدمج التلقائي.
3. **تعارض `applicationId`** بين Android و Flutter ⇒ أي تكامل Google يجب أن يحدّد التطبيق الرسمي أولًا.
4. **تطبيقان** يجب دعمهما لـ Google (أو تحديد الرسمي) — قرارك.
5. **غياب مكتبة ترقيم موثوقة** ⇒ إما تنفيذ PHP داخلي وفق نطاقات البلاد المطلوبة، أو إضافة مكتبة (يتطلب موافقتك، ولا يوجد Composer).
6. **الاعتماد على بيانات اعتماد Google من لوحة التحكم** ⇒ لا يمكن اختبار تكامل حقيقي قبل إدخالها (لن أستخدم بيانات وهمية لإعلان النجاح).

---

## 11. التصميم المقترح (عالي المستوى)

### 11.1 خدمة الهاتف المركزية الجديدة
- صنف واحد `includes/PhoneService.php` (أو `Support/Phone.php`) بواجهة موحّدة:
  - `toE164(string $input, ?string $defaultCountryCode): array{ok:bool, e164:?string, reason:?string}`
  - `isValidForCountry(string $e164): bool`
  - `mask(string $e164): string`
- محرك تحقق مبني على **قواعد نطاقات مكتوبة/مولّدة** للدول المدعومة (اليمن، السعودية + الدول الخليجية + الدول التي تدعمها الواجهة)، مع إمكانية التوسّع. يُفضَّل مصدر بيانات موحّد (ملف CSS/JSON لقوائم الدول).
- إعادة توجيه **كل** مسارات القسم 8.5 إليها + قائمة الدول في الواجهة الموحّدة (بحث بالاسم/المفتاح + أعلام).

### 11.2 إعدادات Google (نمط RegistrationSettingsService)
- جدول `google_auth_settings` (صف واحد `id=1`): تفعيل/إيقاف، تسجيل جديد، ظهور الزر (ويب/تطبيق)، الترتيب، نص الزر، إعدادات معالجة البريد الموجود، إعدادات OTP المرتبطة…
- جدول أسرار: `Web Client ID`, `Android Client ID`, `Client Secret` (مشفّر في `SecretVault`), Origins, Redirect URI, Package Name, SHA-1/SHA-256.
- خدمة `GoogleAuthService` (إعدادات + توجيه Google) و`GoogleTokenVerifier` (التحقق من ID Token).
- ربط الهوية: جدول `user_identities` (أو أعمدة في جدول جديد): `user_id, provider='google', provider_sub (UNIQUE), email, email_verified, picture, created_at` — **المعرّف الثابت هو `sub`** لا البريد.
- جلسة التطبيق/الموقع عبر نفس `Auth::createSession()`/`issueApiToken()` + احترام OTP/الأجهزة الموثوقة الحالية.

### 11.3 مسارات API الجديدة (مقترحة)
- `GET auth/google/settings` (عام): هل مفعّل؟ نص الزر/الترتيب/الظهور.
- `POST auth/google/login` (عام): استقبال `id_token` → تحقق على الخادم → دخول/إنشاء/ربط.
- `POST auth/google/link` و`DELETE auth/google/link` (مصادَق): ربط/فك ربط (مع OTP عند اللزوم).
- `GET/PUT admin/google-settings` (صلاحية `manage_settings`): الإعدادات + الأسرار (إخفاء الـ Secret).
- `POST admin/google-settings/test` (اختبار اتصال فعلي) + `admin/google-settings/completeness`.

---

## 12. خطة التنفيذ المقترحة (مراحل + ترحيلات + Rollback)

> لم يُنفَّذ أي منها بعد. كل تغيير على قاعدة البيانات عبر Migration موثّق + Rollback، وكل العمل على فرع مستقل.

- **المرحلة A — أساس آمن:** إنشاء فرع `feature/google-login-and-phone-canonical`. أخذ نسخة احتياطية للقاعدة.
- **المرحلة B — خدمة الهاتف:** بناء `PhoneService` + اختبارات وحدة (E.164، +996، أصفار بادئة، رمز مكرر). إعادة توجيه مسارات التسجيل/الدخول/OTP/الاستعادة/الملف إليها.
- **المرحلة C — ترحيل بيانات الهاتف:** تقرير مسبق (صالح/غير صالح/غامض/مكرر) → Migration موثّق يحفظ القيمة الأصلية (عمود `phone_original` أو جدول تدقيق) ولا يدمج حسابات ولا يحذف → Rollback.
- **المرحلة D — إصلاح استعادة كلمة المرور:** البحث بالخدمة المركزية + رسائل دقيقة (رقم غير موثّق/غير صالح/حساب ليس عميلًا) + إعادة استخدام OTP الحالي حصرًا.
- **المرحلة E — واجهة الهاتف:** حقل موحّد بقائمة دول/بحث/تنسيق حيّ في التسجيل/الملف/الاستعادة (ويب) ومطابقتها في التطبيقين.
- **المرحلة F — Google على الخادم:** الجدولان + الخدمتان + المسارات + التحقق (`aud`/`iss`/`exp`، مطابقة Web Client ID، `sub`، البريد الموثّق) + سجلات `audit_logs` (بلا أسرار).
- **المرحلة G — إعدادات Google في اللوحة:** قسم في `admin/settings.php` (حفظ/اختبار/اكتمال/حالة/آخر اختبار/آخر خطأ دون كشف الأسرار).
- **المرحلة H — الموقع:** زر Google في `login.php` و`assets/js/app.js` (تسجيل + دخول) منسجم مع التصميم، يظهر فقط عند التفعيل.
- **المرحلة I — التطبيق:** تكامل Google Sign-In في التطبيق **الرسمي** (يُحدَّد بقرارك)، بلا Client Secret في التطبيق.
- **المرحلة J — اختبارات:** السيناريوهات الـ13 في مستند المتطلبات + اختبارات الهاتف الـ13 + E2E على قاعدة معزولة (`rihla_e2e_test`) بنفس نمط `tests/financial_e2e_lifecycle_test.php`.
- **المرحلة K — التقرير النهائي** بالبنود الاثني عشر المطلوبة.

---

## 13. ما أحتاجه منك قبل التنفيذ

### قرارات مطلوبة
1. **أي تطبيق هو الرسمي لـ Google؟** Android (Kotlin) أم Flutter؟ (تعارض `applicationId` قائم).
2. **هل تسمح بإضافة مكتبة ترقيم** (مثل libphonenumber عبر Composer) أم ألتزم بتنفيذ PHP داخلي؟ (لا يوجد Composer حاليًا).
3. **الدول المطلوبة إلزاميًا** للتحقق (أقلّه: اليمن + السعودية + قيرغيزستان/996؟).
4. **حساب الشكوى id=57:** هل أصحّح رقمه يدويًا إلى القيمة الصحيحة التي يقصدها (بموافقتك وبعد نسخة احتياطية)؟ وما القيمة الصحيحة المقصودة؟
5. **فرع التطوير واسمه** + تأكيد أن العمل لا يُدمج في `main`.

### بيانات Google Cloud Console (تُدخَل من لوحة التحكم لاحقًا، ولا تُرسَل لي في الدردشة)
- Web Client ID، Android Client ID، Client Secret، Authorized JS Origins، Redirect URI، Package Name، SHA-1/SHA-256.

---

## 14. ملاحظات توافق وحماية (إلزامية)
- الحفاظ على PHP/MariaDB والبنية الحالية؛ لا Laravel، لا Firebase Auth، لا استبدال نظام المصادقة.
- لا تعديل `applicationId`، لا مفاتيح تشفير جديدة، لا أسرار في Git، لا بيانات وهمية لإعلان النجاح.
- كل تغيير DB عبر Migration موثّق + Rollback؛ لا حذف بيانات؛ لا دمج حسابات تلقائيًا.
- كل عمليات التعديل محميّة بـ CSRF + الصلاحيات (`manage_settings`)، مع تدوير CSRF بعد المصادقة.
