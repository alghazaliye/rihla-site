# تطبيق أندرويد لمنصة «رِحلة» لحجز الحافلات (Rihla Android)

تطبيق جوال متعدد المنصة للمسافر/العميل مبني باستخدام **Flutter** و**Dart** مع دعم افتراضي كامل للغة العربية واتجاه **RTL** (وإمكانية التبديل إلى الإنجليزية LTR من الإعدادات)، ودعم كامل للمظهر **الفاتح / الداكن / حسب النظام**، ومصمم معماريًا بنمط MVVM للربط المباشر بواجهة REST الخاصة بمنصة «رِحلة» المبنية بـ PHP وMariaDB.

> **حالة الربط والتحقق (بكل شفافية):**
> المشروع الرسمي للجوال هو `flutter_app/` (`hayya_nsaffer` — Flutter/Dart)، وقد تمت مطابقة **92 زوج `(method, route)` (85 مسارًا مميزًا)** ساكنًا مع `api/v1/index.php` الموجود داخل هذا المستودع (بما يشمل `POST auth/token`، `GET payment-options`، رفع الإيصالات `POST bookings/{id}/receipt` بحقل `file`، رفع صورة الحساب `POST auth/me/profile-image` بحقل `file`، رفع الجواز `POST documents/passport` بحقل `file`، `POST bookings/{id}/cancel`، `PUT notifications/{id}/read`، و`GET trips/upcoming`). **لم تُشغَّل اختبارات Flutter أو بناء release في بيئة التحليل السحابية** لعدم توفر Flutter SDK. راجع [دليل التحقق المحلي النهائي لمشروع Flutter](docs/LOCAL_FLUTTER_VERIFICATION_GUIDE_AR.md) و[تقرير اعتماد Flutter](docs/FLUTTER_MIGRATION_REPORT_AR.md).

---

## نظرة عامة على المشروع الكامل

«هيا نسافر» منصة متعددة المكونات لحجز الرحلات، تضم موقعًا ولوحة إدارة مبنيين بـ PHP، واجهات REST، نظام CMS، قاعدة MySQL/MariaDB، وتطبيق Flutter متعدد المنصة لـ Android وiOS. راجع [PROJECT_STRUCTURE.md](PROJECT_STRUCTURE.md) لفهرس المسارات والعلاقات بين المكونات.

### أدلة التشغيل والتطوير

- [إعداد واستعادة قاعدة البيانات](DATABASE_SETUP.md) و[جرد مخططها التفصيلي](docs/DATABASE_SCHEMA_INVENTORY.md).
- [مرجع واجهات API](API_DOCUMENTATION.md) وملفات API/CMS المرتبطة به.
- [دليل التطوير والاختبار والاستيراد](DEVELOPMENT_GUIDE.md).
- [تقرير حسابات الاختبار الآمن](TEST_ACCOUNTS.md) و[قالب الإعداد `.env.example`](.env.example). لا يحتوي القالب على بيانات اعتماد حقيقية، ولا يُحمّل تلقائيًا وفق الوضع الحالي.

### Google AI Studio

يمكن استيراد مشروع GitHub من صفحة Build في Google AI Studio، لكن ميزة المزامنة قد تتطلب Force Push بعد تعديل التوافق. لا تستخدم Force Push ولا تربط المزامنة مباشرة بفرع `main` أو فرع التكامل. استورد نسخة خاصة قابلة للاستغناء عنها أو استخدم الاستيراد للتحليل فقط، مع إبقاء PHP وMariaDB في بيئة تشغيل مناسبة. التفاصيل والمراجع الرسمية في [DEVELOPMENT_GUIDE.md](DEVELOPMENT_GUIDE.md).

---

## 1. المتطلبات ونسخة الأدوات (مشروع Flutter المعتمد)

- **التطبيق الرسمي للجوال**: `flutter_app/` (`hayya_nsaffer` — **Flutter / Dart**). راجع [تقرير اعتماد Flutter ومقارنة المميزات](docs/FLUTTER_MIGRATION_REPORT_AR.md) و[دليل التحقق المحلي النهائي](docs/LOCAL_FLUTTER_VERIFICATION_GUIDE_AR.md).
- **ملاحظة حول مشروع Kotlin القديم (`app/`)**: محفوظ مؤقتًا ولم يُحذف إلى حين اجتياز اختبارات Flutter وبناء Release والتأكد من التوقيع و`applicationId`.
- **Flutter SDK**: `3.22+` وفق `flutter_app/pubspec.yaml` (تحقق من النسخة عبر `flutter --version`؛ علمًا أن `.github/workflows/flutter-ci.yml` يذكر `3.50.4`).
- **Android Min SDK**: `24` | **Java**: `17`
- **المكتبات الرئيسية (`flutter_app/pubspec.yaml`)**:
  - `dio` للشبكة والتعامل مع `api/v1/index.php?route=...` وCSRF وCookies
  - `go_router` للتنقل وحركات الانتقال السلسة
  - `provider` / `ChangeNotifier` لإدارة الحالة
  - `flutter_secure_storage` لتخزين الجلسة والتوكنات والكوكيز مشفرة، و`shared_preferences` للتفضيلات
  - `google_sign_in`, `image_picker`, `url_launcher`, `qr_flutter`, `connectivity_plus`, `intl`, `uuid`

---

## 2. الهوية البصرية والألوان والمظهر (فاتح / داكن / حسب النظام)

- **الأساسي (Primary)**: `#0D5C63` في الفاتح / `#6BC9D0` في الداكن
- **الثانوي (Secondary)**: `#D48C2E` في الفاتح / `#F0B35E` في الداكن
- **الثلاثي (Tertiary)**: `#3E5C76`
- **الخلفية (Background)**: `#F7F9F9` في الفاتح / `#0D1516` في الداكن
- **الألوان الدلالية**:
  - النجاح / المؤكد / المتاح: `#1E8E5A` (فاتح) / `#6DD59E` (داكن)
  - قيد الانتظار: `#C87A19` (فاتح) / `#F5B759` (داكن)
  - الخطأ / المرفوض / المحجوز: `#C63D3D` (فاتح) / `#F28B82` (داكن)
  - مقاعد النساء: `#9C3D7A` / `#E98EC8` | ذوو الإعاقة: `#2563EB` / `#7CA7FF` | المميز VIP: `#B47418` / `#F3BA60`
- **حماية تباين رمز QR**: تُعرض منطقة QR دائمًا داخل سطح أبيض صريح (`qrSurface = #FFFFFF`) مع حبر داكن (`qrInk = #11181A`) في كلٍ من الوضع الفاتح والداكن لضمان قراءة الماسح الضوئي.
- **الخطوط المدمجة محليًا في `res/font/`**: `Cairo` للعناوين و`Tajawal` للنصوص.

---

## 3. ضبط `API_BASE_URL` وبديل `api/v1/index.php?route=`

> **ملاحظة معمارية:** تفاصيل هذا القسم (`app/build.gradle.kts`, `BuildConfig.API_BASE_URL`, `RihlaAuthCsrfInterceptor`, القسم 4 و5 أدناه) توثّق بنية **مشروع Kotlin المحفوظ مؤقتًا** في جذر المستودع. أما **تطبيق Flutter المعتمد (`flutter_app/`)** فيضبط العنوان عبر `NetworkConfig` (`flutter_app/lib/core/config/network_config.dart`) بالمعامل `--dart-define=HAYYA_API_BASE_URL=https://...` ويستخدم `Dio` و`SecureSessionStore`؛ علمًا بأن `NetworkConfig.sanitizeBaseUrl` **يرفض `http://` والعناوين المحلية** (`localhost`, `127.0.0.1`, `10.0.2.2`, `100.88.166.4`, `:8081`) ويعود تلقائيًا للإنتاج.

يتم التحكم في عنوان الخادم في مشروع Kotlin من `app/build.gradle.kts` عبر `BuildConfig.API_BASE_URL`، ويفصل بين نسختي `debug` و`release`:

- **القيمة الافتراضية التوضيحية**: `https://YOUR_DOMAIN/api/v1/`
- **تعيين العنوان عبر متغيرات Gradle أو البيئة (دون رفع أسرار إلى Git)**:
  - للتطوير (`debug`) مع خادم Apache/PHP عبر Tailscale أو المحاكي:
    `-PRIHLA_API_BASE_URL_DEBUG=http://100.88.166.4:8081/rihla-site/api/v1/index.php` (أو `http://10.0.2.2:8081/rihla-site/api/v1/index.php` لمحاكي Android).
  - يتعرف `NetworkConfig.usesQueryRouteFallback` تلقائيًا على `index.php` ويعيد `RihlaAuthCsrfInterceptor` صياغة كل طلب إلى `index.php?route=<endpoint>` مع الحفاظ على معاملات الاستعلام.
  - للإنتاج (`release`): مرّر `-PRIHLA_API_BASE_URL_RELEASE=https://api.example.com/api/v1/` أو متغير البيئة `RIHLA_API_BASE_URL_RELEASE`.
- **أمان الإنتاج**:
  - يفرض `NetworkConfig` استخدام `https://` في نسخة الإنتاج ويرفض أي رابط HTTP غير مشفر أو قيمة `YOUR_DOMAIN`.
  - تم حصر `cleartextTrafficPermitted="true"` في `app/src/debug/res/xml/network_security_config.xml` لنسخة `debug` فقط (لا يُضمّن في `release`).
  - تُحفظ التوكنات و`X-CSRF-Token` والكوكيز مشفرة عبر `AndroidKeyStore` داخل `EncryptedSessionStore` ولا تُطبع في السجلات (`HttpLoggingInterceptor` يحجب `Authorization` و`Cookie` و`Set-Cookie` و`X-CSRF-Token`).

---

## 4. آلية المصادقة والـ CSRF وإدارة الأخطاء

- **الجمع بين الجلسة والتوكن (`auth/token`)**:
  - `RihlaCookieJar`: يحتفظ بكوكيز جلسة PHP (`PHPSESSID` وغيرها) عبر الطلبات.
  - عند نجاح `auth/login` أو `auth/register` أو `auth/otp/verify` (للدخول/التسجيل)، يحفظ التطبيق `csrf_token` ثم يستدعي فورًا `POST auth/token` بالجسم `{"name":"تطبيق رحلة Android"}` للحصول على Bearer Token صالح لمدة 30 يومًا وحفظه مشفرًا.
  - `RihlaAuthCsrfInterceptor`: يرفق `Authorization: Bearer <token>` عند توفره، ويرفق `X-CSRF-Token` تلقائيًا في طلبات التغيير (`POST`, `PUT`, `PATCH`, `DELETE`)، ويلتقط `X-CSRF-Token` المحدّث من ترويسات الاستجابة.
- **حماية إنشاء الحجز من التكرار**:
  - تم ضبط `OkHttpClient.retryOnConnectionFailure(false)` وقفل الإرسال المزدوج في `BookingFlowViewModel`.
- **المعالجة الموحدة للأخطاء (`ApiErrorMapper`)**:
  - يعالج رموز `401` (انتهاء الجلسة + مسح التوكن وإعادة التوجيه للدخول ثم العودة للصفحة المطلوبة)، `403`, `404`, `422` (أخطاء الحقول)، `429`, `5xx`، وأكواد تعارض المقاعد `SEAT_NOT_AVAILABLE` و`SEAT_CONFLICT`.

---

## 5. مواصفات الشاشات الـ 18 (العناصر، الإجراء الرئيسي، الحالات، التنقل)

1. **شاشة البداية (`SplashScreen`)**: شعار رِحلة + مؤشر تحقق الجلسة + أزرار `[إعادة المحاولة]` / `[المتابعة للرئيسية]` عند فشل الاتصال بـ `health`. تنقل تلقائيًا إلى الرئيسية.
2. **تسجيل الدخول (`LoginScreen`)**: حقل الهوية، كلمة المرور مع إظهار/إخفاء، الإجراء الرئيسي `[دخول]`، أزرار `[الدخول برمز OTP]`، `[نسيت كلمة المرور]`، `[إنشاء حساب]`، `[تصفح كزائر]`. يعالج 401/422 ويعيد المستخدم لمتابعة الحجز المعلق بعد النجاح.
3. **إنشاء الحساب (`RegisterScreen`)**: الاسم الكامل، رمز الدولة والهاتف، الدولة والمدينة من API، البريد، كلمة المرور؛ الإجراء الرئيسي `[إنشاء الحساب]` وزر `[لدي حساب]`. يحتفظ بالمسودة أثناء OTP.
4. **استعادة كلمة المرور (`ForgotPasswordScreen`)**: شاشة مستقلة توضح عدم كشف وجود الحساب وتعرض حالة `غير متاحة` لحين اعتماد مسار خادم مخصص، مع زر `[العودة للدخول]`.
5. **تحقق OTP (`OtpVerificationScreen`)**: معزول حسب `Login` / `Registration` / `PasswordRecovery`، يعرض إخفاءً جزئيًا للوجهة، مؤقت `resend_after_seconds`، زر `[تغيير القناة]`، والإجراء الرئيسي `[تحقق]`.
6. **إعادة تعيين كلمة المرور (`ResetPasswordScreen`)**: حقلا كلمة المرور الجديدة وتأكيدها والإجراء الرئيسي `[حفظ كلمة المرور]`.
7. **الرئيسية والبحث (`HomeSearchScreen`)**: بطاقة بحث علوية، اختيار الانطلاق والوصول من مدن الخادم، زر `[تبديل]`، منتقي التاريخ، عداد الركاب، زر `[الإشعارات]`، والإجراء الرئيسي `[ابحث عن رحلة]`.
8. **نتائج الرحلات (`TripResultsScreen`)**: شريط المسار والتاريخ، أزرار `[فرز]` و`[تصفية]` مع لوحة سفلية تضم `[تطبيق]` و`[إعادة ضبط]`، بطاقات الرحلات مع `[عرض التفاصيل]`. يعالج التحميل/الفراغ/الخطأ.
9. **تفاصيل الرحلة والمقطع (`TripDetailsScreen`)**: ملخص الناقل والسعر، الخط الزمني للمحطات، اختيار المقطع عند تعدد المقاطع، المزايا والسياسة من الخادم، والإجراء الرئيسي `[اختر المقاعد]`.
10. **اختيار المقاعد (`SeatSelectionScreen`)**: دليل الحالات والأنواع (متاح/محجوز/مختار/للنساء/مهيأ/VIP)، خريطة المقاعد التفاعلية، زر `[تحديث المقاعد]`، وشريط سفلي يعرض المختار والإجمالي والإجراء الرئيسي `[متابعة]`.
11. **بيانات المسافرين (`PassengersScreen`)**: نموذج لكل مقعد يحوي الحقول التسعة (`full_name_ar`, `gender`, `phone_country_code`, `phone`, `passport_number`, `birth_date`, `birth_place`, `passport_issue_date`, `passport_issue_place`) مع خيار التعبئة من الحساب، وزر `[السابق]` بجانب الإجراء الرئيسي `[متابعة]`.
12. **مراجعة الحجز والدفع (`BookingReviewPaymentScreen`)**: ملخص الرحلة والمقاعد والأسماء مع `[تعديل البيانات]`، قنوات الدفع والحسابات من الخادم مع `[نسخ رقم الحساب]`، رقم المرجع، اختيار صورة الإيصال عبر Android Photo Picker مع `[حذف الصورة]`، والإجراء الرئيسي `[تأكيد الحجز]`.
13. **رفع إثبات الدفع (`PaymentProofScreen`)**: شاشة مستقلة للوصول إليها من حجز `قيد الانتظار` تحتوي على القناة البنكية، رقم المرجع، رفع الإيصال، وزر `[إرسال إثبات الدفع]` (تعرض رسالة واضحة بانتظار توثيق المسار الخادمي المخصص).
14. **حجوزاتي (`BookingsScreen`)**: قائمة الحجوزات مع `[تحديث]` وحالات واضحة (`قيد الانتظار`، `مؤكد`، `ملغي`، `مكتمل`) وزر `[عرض التفاصيل]`.
15. **تفاصيل الحجز والتذكرة (`BookingDetailScreen`)**: تفاصيل الحجز، أزرار `[نسخ رقم الحجز]`، `[مشاركة]`، `[إكمال الدفع]` للحجز المعلق، `[عرض التذكرة]` للحجز المؤكد، وعرض QR على سطح أبيض صريح عند صدوره من الخادم فقط.
16. **الحساب والإعدادات (`AccountScreen`)**: بطاقة المستخدم وزر `[تعديل الحساب]`، روابط `[حجوزاتي]` و`[الإشعارات]`، محدد اللغة (`العربية` / `English`)، محدد المظهر (`[فاتح]` / `[داكن]` / `[حسب النظام]`)، و`[تسجيل الخروج]` مع مربع تأكيد.
17. **تعديل الحساب (`EditProfileScreen`)**: تعديل الاسم/البريد/الهاتف/كلمة المرور، رفع الصورة، زر `[إلغاء]` والإجراء الرئيسي `[حفظ]`.
18. **الإشعارات (`NotificationsScreen`)**: قائمة الإشعارات مع `[تحديث]` وفتح تفاصيل الإشعار وتعليمه كمقروء.

---

## 6. جدول التكامل الشامل مع API وأمثلة JSON و cURL

> **حالة التحقق من شيفرة PHP**: تمت مطابقة **92 زوج `(method, route)` (85 مسارًا مميزًا)** في `flutter_app/lib/data/repositories/hayya_repository.dart` **ساكنًا** مع ملف `api/v1/index.php` الموجود داخل المستودع (**0 مسارات مفقودة**). أما الأمثلة أدناه فهي توضيحية، ولم تُشغَّل ضد خادم حي من بيئة التحليل السحابية. راجع [دليل التحقق المحلي](docs/LOCAL_FLUTTER_VERIFICATION_GUIDE_AR.md) لقائمة الاختبار العملي.

| الشاشة | المسار | Method | الترويسات | الجلسة | الطلب | الاستجابة | الأخطاء | رفع الملفات |
|---|---|---|---|---|---|---|---|---|
| 1) البداية | `health` | `GET` | `Accept: application/json` | اختياري (Cookie) | لا يوجد | `status`, `csrf_token` | `5xx`, Network | لا |
| 2) تسجيل الدخول | `auth/login` + `auth/token` | `POST` | `Accept`, `Content-Type: application/json`, `X-CSRF-Token` | Cookie + Bearer | `identifier`, `password` ثم `name` | `csrf_token`, `user`, `token` | `401`, `422`, `429`, `5xx` | لا |
| 3) إنشاء حساب | `auth/register` | `POST` | `Accept`, `Content-Type: application/json`, `X-CSRF-Token` | Cookie + Bearer | `full_name`, `phone_country_code`, `phone`, `country_id`, `city_id`, `email`, `password` | `token`, `csrf_token`, `user`, `otp_required`, `challenge` | `422`, `429`, `5xx` | لا |
| 3) الدول والمدن | `countries`, `cities?country_id=` | `GET` | `Accept` | اختياري | `country_id` (مطلوب للمدن) | مصفوفة `{id, name, code}` | `404`, `5xx` | لا |
| 4) نسيت كلمة المرور | `auth/otp/password-reset/request` | `POST` | `X-CSRF-Token` | اختياري | `identifier` | `challenge_id`, `masked_destination` | `422`, `429`, `5xx` | لا |
| 5) قنوات OTP | `auth/otp/channels` | `GET` | `Accept` | اختياري | لا يوجد | `[{id, label}]` | `5xx` | لا |
| 5) طلب/إعادة/تحقق OTP | `auth/otp/login/request`, `registration/request`, `resend`, `verify`, `status` | `POST`/`GET` | `Accept`, `Content-Type`, `X-CSRF-Token` | Cookie + Bearer عند التحقق | `identifier`, `channel` أو `challenge_id`, `code` | `challenge_id`, `masked_destination`, `resend_after_seconds` / `token`, `user` | `401`, `422`, `429` | لا |
| 6) كلمة مرور جديدة | `auth/password/reset` | `POST` | `X-CSRF-Token` | OTP محقَّق | `challenge_id`, `new_password` | نجاح التحديث | `422`, `429`, `5xx` | لا |
| 7) الرئيسية (البحث والقادمة) | `trips/search`, `trips/upcoming` | `GET` | `Accept` | اختياري | Query: `origin_city_id`, `destination_city_id`, `date`, `passengers` / `limit=20` | مصفوفة رحلات | `422`, `5xx`, Network | لا |
| 8-9) تفاصيل الرحلة | `trips/{id}` | `GET` | `Accept` | اختياري | Path: `id` | `summary`, `stops[]`, `segments[]`, `amenities[]`, `policies[]` | `404`, `5xx` | لا |
| 10) خريطة المقاعد | `trips/{id}/seats?segment_id=` | `GET` | `Accept` | اختياري | Path: `id`, Query: `segment_id` | `rows`, `columns`, `aisle_after_column`, `seats[]` | `404`, `409`, `5xx` | لا |
| 11-12) خيارات الدفع | `payment-options` | `GET` | `Accept` | اختياري | لا يوجد | طرق الدفع، الحسابات البنكية، إعدادات البوابة | `5xx` | يحدد القيود |
| 12) المراجعة وإنشاء الحجز | `bookings` | `POST` | `Accept`, `Authorization`, `X-CSRF-Token` | نعم + CSRF | `trip_id`, `segment_id`, `seats[]`, `passengers[]`, `payment_channel`, `bank_account_id`, `transfer_reference` | `BookingDto` | `401`, `409` (`SEAT_CONFLICT`), `422`, `5xx` | يتبعها `bookings/{id}/receipt` عند إرفاق صورة |
| 13) رفع إيصال الدفع | `bookings/{id}/receipt` | `POST` (Multipart) | `Authorization`, `X-CSRF-Token` | نعم + CSRF | `file` + `transfer_reference` | `BookingDto` المحدّث | `401`, `422`, `5xx` | حقل الملف `file` عبر Photo Picker |
| 14-15) حجوزاتي والتذكرة والإلغاء | `bookings`, `bookings/{id}`, `bookings/{id}/cancel`, `tickets`, `tickets/{id}` | `GET`/`POST` | `Accept`, `Authorization`, `X-CSRF-Token` | نعم + CSRF للإلغاء | Path: `id`, optional `reason` | `BookingDto` و`TicketDto` | `401`, `403`, `404`, `5xx` | لا |
| 16-17) حسابي وتعديله | `auth/me` (`GET`/`PUT`), `auth/me/profile-image` (`POST`) | `GET`/`PUT`/`POST` | `Authorization`, `X-CSRF-Token` | نعم + CSRF | `full_name`, `email`, `phone_country_code`, `phone`, `password?` | `UserDto` المحدّث | `401`, `422`, `429`, `5xx` | حقل الملف `file` عبر Photo Picker |
| 18) الإشعارات | `notifications`, `notifications/{id}/read` | `GET`/`PUT` | `Authorization`, `X-CSRF-Token` | نعم + CSRF | Path: `id` | `[{id, title, body, created_at, is_read}]` | `401`, `404`, `5xx` | لا |

### أمثلة JSON للطلب والاستجابة (بيانات وهمية)

```json
// 1) POST auth/login — Request
{
  "identifier": "traveler@example.com",
  "password": "<PASSWORD_PLACEHOLDER>"
}

// POST auth/login — Response (200 OK)
{
  "success": true,
  "data": {
    "token": "<BEARER_TOKEN_PLACEHOLDER>",
    "csrf_token": "<CSRF_TOKEN_PLACEHOLDER>",
    "otp_required": false,
    "user": {
      "id": "101",
      "full_name": "مسافر تجريبي",
      "email": "traveler@example.com",
      "phone_country_code": "+966",
      "phone": "500000000"
    }
  }
}

// 2) POST bookings — Request
{
  "trip_id": "10",
  "segment_id": "1",
  "seats": ["seat-1a"],
  "passengers": [
    {
      "seat_id": "seat-1a",
      "full_name_ar": "أحمد محمد التجريبي",
      "gender": "male",
      "phone_country_code": "+966",
      "phone": "500000000",
      "passport_number": "P0000000",
      "birth_date": "1995-01-01",
      "birth_place": "الرياض",
      "passport_issue_date": "2023-01-01",
      "passport_issue_place": "الرياض"
    }
  ],
  "payment_channel": "bank_transfer",
  "bank_account_id": "bank-1",
  "transfer_reference": "TRF-000123"
}

// POST bookings — Error Response (409 Conflict — وفق includes/Response.php)
{
  "success": false,
  "message": "المقعد المختار لم يعد متاحًا",
  "error_code": "SEAT_CONFLICT",
  "details": {}
}
```

### أمثلة cURL توضيحية (بيانات وهمية)

```bash
# فحص الصحة وجلب CSRF
curl -i "https://YOUR_DOMAIN/api/v1/health"

# نفس الطلب عبر صيغة الاستضافة المشتركة index.php?route=
curl -i "https://YOUR_DOMAIN/api/v1/index.php?route=health"

# تسجيل الدخول (مع علامة نائبة للتوكن)
curl -X POST "https://YOUR_DOMAIN/api/v1/auth/login" \
  -H "Content-Type: application/json" \
  -H "X-CSRF-Token: <CSRF_TOKEN_PLACEHOLDER>" \
  -d '{"identifier":"traveler@example.com","password":"<PASSWORD_PLACEHOLDER>"}'

# البحث عن رحلات
curl "https://YOUR_DOMAIN/api/v1/trips/search?origin_city_id=1&destination_city_id=2&date=2026-12-20&passengers=2"

# إنشاء حجز
curl -X POST "https://YOUR_DOMAIN/api/v1/bookings" \
  -H "Authorization: Bearer <BEARER_TOKEN_PLACEHOLDER>" \
  -H "X-CSRF-Token: <CSRF_TOKEN_PLACEHOLDER>" \
  -H "Content-Type: application/json" \
  -d '{"trip_id":"10","segment_id":"1","seats":["s1"],"passengers":[{"seat_id":"s1","full_name_ar":"مسافر تجريبي","gender":"male","phone_country_code":"+966","phone":"500000000","passport_number":"P000000","birth_date":"1995-01-01","birth_place":"الرياض","passport_issue_date":"2023-01-01","passport_issue_place":"الرياض"}]}'

# رفع صورة الحساب الشخصي (الحقل المعتمد في api/v1/index.php:767 هو file)
curl -X POST "https://YOUR_DOMAIN/api/v1/index.php?route=auth/me/profile-image" \
  -H "Authorization: Bearer <BEARER_TOKEN_PLACEHOLDER>" \
  -H "X-CSRF-Token: <CSRF_TOKEN_PLACEHOLDER>" \
  -F "file=@/path/to/sample-avatar.jpg"
```

---

## 7. مقترح عقد استعادة كلمة المرور وإثبات الدفع (بانتظار موافقة مالك الخادم)

1. **استعادة كلمة المرور**:
   - `POST auth/password/recovery/request` — يستقبل `{ "identifier": "..." }` ويعيد استجابة عامة محايدة مع `challenge_id` مؤقت دون كشف وجود الحساب، مع حد محاولات وصلاحية 10 دقائق.
   - `POST auth/otp/verify` مع `purpose: "password_recovery"` — يعيد `recovery_token` أحادي الاستخدام قصير الصلاحية.
   - `POST auth/password/reset` — يستقبل `{ "recovery_token": "...", "new_password": "..." }` ويُبطل الجلسات القديمة بعد التعيين.
2. **إرسال إثبات الدفع (منفّذ فعليًا في الخادم وFlutter)**:
   - المسار المعتمد في `api/v1/index.php:1157` هو `POST bookings/{id}/receipt` بصيغة `multipart/form-data` وباسم الحقل `file`، وهو مربوط في `flutter_app/lib/presentation/screens/payment_proof_screen.dart`.

---

## 8. البناء وتشغيل الاختبارات (دليل التحقق المحلي)

راجع الخطوات الكاملة، قائمة التحقق العملي أمام الخادم ولوحة التحكم، وفحص `applicationId` والتوقيع في [docs/LOCAL_FLUTTER_VERIFICATION_GUIDE_AR.md](docs/LOCAL_FLUTTER_VERIFICATION_GUIDE_AR.md).

```bash
cd flutter_app
flutter doctor -v
flutter pub get
flutter analyze
flutter test
flutter test integration_test/visual_builder_live_test.dart -d <device_id>
flutter build apk --release
```

## 9. ما لم يكتمل أو لم يُختبر بعد

- لم تُشغَّل أوامر `flutter analyze` أو `flutter test` أو `flutter build apk` في بيئة التحليل السحابية لعدم توفر Flutter SDK.
- يتطلب بناء `release` إضافة أيقونات `mipmap/ic_launcher` داخل `flutter_app/android/app/src/main/res/` وتجهيز `flutter_app/android/key.properties`.
- يلزم حسم `applicationId` الموحّد ورفع `versionCode` (حاليًا Flutter: `com.aistudio.rihla.v2k9mx` / `+2` مقابل Kotlin: `com.aistudio.hayyansaffer.q8m4zr` / `3`) قبل التحديث فوق نسخة سابقة.
- لم يُختبر التكامل الحي على خادم مصرح به أو التقاط لقطات شاشة من جهاز/محاكي.


---

## 10. دليل التثبيت السريع للمطورين الجدد

### المتطلبات

يتكون المشروع من موقع وخادم PHP، واجهة REST API، قاعدة بيانات MySQL/MariaDB، وتطبيق Flutter متعدد المنصة. للتطوير المحلي ثبّت:

- PHP 8.1 أو أحدث مع إضافات `pdo_mysql` و`mbstring`.
- MySQL 8 أو MariaDB 10.6 أو أحدث.
- Git.
- Flutter 3.22 أو أحدث لبناء نسخة Flutter.
- Android SDK لبناء Android. ويتطلب بناء iOS جهاز macOS مع Xcode وCocoaPods.

### جلب المشروع

```bash
git clone https://github.com/alghazaliye/rihla-site.git
cd rihla-site
```

### إعداد ملف التكوين

انسخ نموذج التكوين التجريبي ثم عدّله لبيئتك المحلية:

```bash
cp config/config.php.example config/config.php
```

استبدل القيم التي تبدأ بـ `REPLACE_` بمفاتيح محلية وقاعدة اختبار فقط. لا ترفع `config/config.php` إلى GitHub ولا تشارك مفاتيح التشفير أو كلمات المرور.

### إعداد قاعدة البيانات

أنشئ قاعدة اختبار جديدة ثم استعد المخطط والبيانات التجريبية:

> **ملاحظة:** ملف `database/rihla.sql` غير موجود داخل لقطة المستودع الحالية (المتوفر فقط 3 ملفات ترحيل في `database/migrations/`). احصل على نسخة التأسيس المعتمدة قبل تنفيذ الأمر أدناه:

```bash
mysql -u root -p -e "CREATE DATABASE rihla_test CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
mysql -u root -p rihla_test < database/rihla.sql
```

بعد الاستعادة، طبّق ملفات الترحيل المرقمة بالترتيب عند الحاجة. لا تشغّل ملفات النسخ الاحتياطية الموجودة في `database/backups/` فوق قاعدة قائمة، ولا تستخدمها بدل النسخة الرئيسية دون مراجعة.

### تشغيل الموقع وواجهة API محليًا

من جذر المشروع:

```bash
php -S 127.0.0.1:8081 -t .
```

بعدها افتح:

```text
http://127.0.0.1:8081/
http://127.0.0.1:8081/admin.php
http://127.0.0.1:8081/api/v1/index.php?route=health
```

### تشغيل تطبيق Flutter

```bash
cd flutter_app
flutter pub get
flutter analyze
flutter test
```

لربط التطبيق بخادم محلي أو خادم اختبار آمن، مرّر عنوان API عبر `dart-define`:

```bash
flutter run --dart-define=HAYYA_API_BASE_URL=https://example.test/api/v1/index.php
```

لإعداد iOS لأول مرة، يجب تشغيل الأمر على macOS مع مراجعة التغييرات الناتجة:

```bash
flutter create . --platforms=android,ios
cd ios
pod install
```

### توقيع نسخة Android الإنتاجية

أنشئ Keystore خارج المستودع، ثم انسخ القالب:

```bash
cp android/key.properties.example android/key.properties
```

ضع بيانات Keystore المحلية داخل `android/key.properties`. هذا الملف وملف `.jks` مستثنيان من Git ولا يجب رفعهما. لبناء الحزمة:

```bash
flutter build appbundle --release
```

ستجد الملف الناتج في:

```text
build/app/outputs/bundle/release/app-release.aab
```

### فحوص قبل إرسال التعديلات

```bash
git diff --check
find . -type f -name '*.php' -not -path './.git/*' -print0 | xargs -0 -n1 php -l
cd flutter_app
flutter analyze
flutter test
```

### قواعد الأمان

- استخدم قاعدة بيانات اختبار منفصلة دائمًا.
- لا ترفع `config/config.php` أو `key.properties` أو ملفات `.jks`.
- لا تضع كلمات المرور أو رموز API داخل الكود أو ملفات التوثيق.
- لا تستخدم بيانات العملاء أو إعدادات الإنتاج في بيئة التطوير.
- قبل النشر، بدّل مفاتيح الخدمات الخارجية وراجع صلاحيات المستخدمين وملفات الرفع.
