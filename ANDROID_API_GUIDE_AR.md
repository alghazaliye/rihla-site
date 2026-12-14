# دليل ربط تطبيق Android بواجهة API لنظام رحلة

هذا الدليل يربط تطبيق Flutter الموجود في `mobile/` بخادم Apache/PHP المحلي، ويوثق المسارات المسجلة حاليًا في `api/v1/index.php`.

## 1. عنوان الخدمة على خادمك

عنوان API الكامل لهذا المشروع:

```text
http://alghazali1:8081/rihla-site/api/v1/index.php
```

هذا هو العنوان الذي يوضع في إعداد `RIHLA_API_BASE_URL`، وليس عنوان الموقع وحده. نقطة الدخول تقرأ اسم المسار من معامل `route`، لذلك يصبح طلب فحص الخدمة:

```text
http://alghazali1:8081/rihla-site/api/v1/index.php?route=health
```

يجب أن يكون الهاتف متصلًا بالشبكة التي تصل إلى الخادم وأن يستطيع حل اسم `alghazali1`. نجح هذا الاسم في فحص المتصفح المضمن من Manus؛ قد لا يحله Android تلقائيًا. عند فشل DNS استخدم عنوان IPv4 المحلي المناسب أو عنوان Tailscale الذي زودتني به سابقًا `100.88.166.4` بعد التأكد أن Tailscale يعمل على الهاتف والكمبيوتر. محاكي Android الذي يعمل على الكمبيوتر نفسه يستطيع عادة استخدام `10.0.2.2:8081` بدل `localhost`.

تأكد من أن Apache يستمع على المنفذ `8081`، وأن جدار حماية Windows يسمح باتصالات TCP الواردة على هذا المنفذ من شبكتك. لا تفتح هذا المنفذ للعامة على الإنترنت. عند تعذر الوصول، افتح أولًا هذا العنوان من متصفح الهاتف:

```text
http://alghazali1:8081/rihla-site/api/v1/index.php?route=health
```

ويفترض أن تكون الاستجابة JSON وفيها `"success": true`.

## 2. تشغيل تطبيق Flutter على Android

المجلد `mobile/` يحتوي على ملفات Flutter، لكنه لا يحتوي حاليًا على مجلد `android/`. من مجلد المشروع نفّذ:

```powershell
cd C:\xampp\htdocs\rihla-site\mobile
flutter create --platforms=android .
flutter pub get
flutter devices
flutter run --dart-define=RIHLA_API_BASE_URL=http://alghazali1:8081/rihla-site/api/v1/index.php
```

للمحاكي المتصل بالخادم على الكمبيوتر نفسه استخدم:

```powershell
flutter run --dart-define=RIHLA_API_BASE_URL=http://10.0.2.2:8081/rihla-site/api/v1/index.php
```

لا تستخدم `localhost` داخل التطبيق على هاتف Android؛ فهو يشير إلى الهاتف نفسه. قيمة `--dart-define` تطبق عند بناء التطبيق. لا تضع مسافة بعد علامة `=`.

بعد إنشاء مجلد Android، تحقق من `mobile/android/app/src/main/AndroidManifest.xml` وأضف صلاحية الإنترنت داخل عنصر `<manifest>`:

```xml
<uses-permission android:name="android.permission.INTERNET" />
```

للتطوير المحلي عبر HTTP فقط، اسمح بالاتصال غير المشفر في عنصر `<application>`:

```xml
<application
    android:usesCleartextTraffic="true"
    ...>
```

اتصالات HTTP غير مشفرة. استخدم HTTPS عند نشر التطبيق خارج بيئة التطوير، ثم أزل إعداد السماح بـHTTP.

## 3. شكل الطلب والاستجابة

كل المسارات تستخدم نقطة الدخول نفسها. أرسل مسار API في `route`، والبيانات المرسلة في جسم JSON:

```http
GET /rihla-site/api/v1/index.php?route=countries
Accept: application/json
```

```http
POST /rihla-site/api/v1/index.php?route=auth/login
Accept: application/json
Content-Type: application/json
X-CSRF-Token: <csrf_token>
```

```json
{
  "identifier": "user@example.com",
  "password": "كلمة المرور"
}
```

الاستجابة الناجحة بالشكل التالي:

```json
{
  "success": true,
  "message": "تم تسجيل الدخول بنجاح.",
  "data": {
    "user": {},
    "csrf_token": "..."
  }
}
```

الاستجابة الفاشلة تتضمن `success: false` و`message` و`error_code` و`details`. افحص رمز HTTP و`success` معًا. رمز `201` يعني إنشاء مورد، و`202` يعني قبول الطلب للمعالجة، و`204` يستخدم لطلب `OPTIONS`.

## 4. المصادقة وCSRF على Android

تستخدم الخدمة جلستين للحماية: جلسة PHP محفوظة في Cookie، ورمز CSRF يرسل في `X-CSRF-Token`. قد تستخدم الطلبات المحمية أيضًا رمز Bearer للمصادقة. إرسال Bearer وحده لا يتجاوز فحص CSRF في عمليات التعديل؛ احتفظ بملف Cookie الخاص بجلسة PHP ورمز CSRF طوال عمل التطبيق.

تسلسل الاتصال الموصى به:

1. نفّذ `GET ?route=health` عند بدء التطبيق. احفظ Cookie الجلسة التي يعيدها الخادم، واستخرج `data.csrf_token`.
2. أرسل `POST ?route=auth/login` مع JSON وترويسة `X-CSRF-Token`، مع إعادة إرسال Cookie الجلسة نفسها. بيانات الدخول هي `identifier` و`password`.
3. بعد نجاح تسجيل الدخول، حدّث CSRF من `data.csrf_token`، ثم أرسل `POST ?route=auth/token` بجسم `{"name":"تطبيق رحلة Android"}`. يحتاج هذا الطلب إلى Cookie الجلسة وCSRF.
4. احفظ `data.token` في Android Keystore عبر `flutter_secure_storage`، واحفظ CSRF وCookie في مخزن مناسب أو في مدير Cookies دائم.
5. أرسل `Authorization: Bearer <token>` مع الطلبات التي تتطلب مستخدمًا، وأرسل `X-CSRF-Token` وCookie الجلسة مع كل طلب يغيّر البيانات.
6. رمز API ينتهي بعد 30 يومًا. عند إلغاء الرمز أو انتهاء صلاحيته، سجّل المستخدم دخوله من جديد وأنشئ رمزًا جديدًا.
7. عند تسجيل الخروج أرسل `POST ?route=auth/logout` مع Bearer وCSRF وCookie، ثم احذف الرمز المحلي.

يجب أن يستخدم عميل HTTP واحدًا مع Cookie jar مستمر. الكود الحالي في `mobile/lib/core/api_client.dart` ينشئ `http.Client()` جديدًا لكل طلب ولا يدير Cookie جلسة PHP، لذلك لن يحافظ وحده على جلسة تسجيل الدخول وCSRF. استخدم `CookieJar`/عميل HTTP يحتفظ بالكوكيز، أو نفّذ تخزينًا وإعادة إرسال آمنين للكوكيز. لا تطبع كلمات المرور أو Bearer token أو بيانات المسافرين في سجل التطبيق.

## 5. المسارات الأساسية لتطبيق الحجز

المتغيرات بين الأقواس المعقوفة مثل `{id}` تستبدل بمعرف رقمي. كل الأمثلة تستخدم المسار النسبي بعد `?route=`.

| الطريقة والمسار | الدخول | الوظيفة والمدخلات المهمة |
|---|---|---|
| `GET health` | لا | فحص الخدمة وإرجاع `csrf_token` للجلسة |
| `GET countries` | لا | الدول النشطة |
| `GET cities?country_id=1` | لا | مدن دولة محددة؛ `country_id` مطلوب |
| `GET stations?city_id=1` | لا | محطات مدينة محددة؛ `city_id` مطلوب |
| `GET currencies` | لا | العملات النشطة |
| `GET companies` | لا | شركات النقل النشطة |
| `GET routes` | لا | المسارات الرئيسية النشطة |
| `GET routes/{id}` | لا | تفاصيل المسار ومحطاته |
| `GET trips/upcoming?limit=20` | لا | الرحلات القادمة؛ الحد من 1 إلى 50 |
| `GET trips/search?origin_city_id=1&destination_city_id=3&date=2026-12-20` | لا | بحث الرحلات؛ التاريخ بصيغة `YYYY-MM-DD` |
| `GET trips/{id}` | لا | تفاصيل الرحلة |
| `GET trips/{id}/seats?segment_id=2` | لا | المقاعد لمقطع الرحلة؛ `segment_id` مطلوب |
| `POST auth/login` | CSRF | تسجيل دخول: `identifier`, `password` |
| `POST auth/register` | CSRF | تسجيل عميل؛ الحقول الأساسية: `full_name`, `email`, `phone`, `password`, `country_id`, `city_id` |
| `GET auth/me` | مستخدم | ملف الحساب الحالي |
| `POST auth/token` | مستخدم + CSRF + Cookie جلسة | إصدار Bearer صالح 30 يومًا؛ الاسم اختياري في `name` |
| `POST auth/logout` | مستخدم + CSRF | إنهاء الجلسة |
| `POST bookings` | مستخدم + CSRF | إنشاء حجز؛ يتطلب `trip_id`, `segment_id`, `seats`, `passengers` |
| `GET bookings` | مستخدم | حجوزات الحساب |
| `GET bookings/{id}` | مستخدم | تفاصيل حجز ضمن نطاق الحساب |
| `POST bookings/{id}/cancel` | مالك الحجز + CSRF | إلغاء الطلب؛ أرسل `reason` لا يقل عن 3 أحرف |
| `POST bookings/{id}/review` | مستخدم + CSRF | إرسال تقييم الحجز/الرحلة؛ تفاصيل التقييم تعتمد على تحقق الخادم |
| `POST bookings/{id}/receipt` | مستخدم + CSRF | رفع إشعار تحويل كملف multipart باسم `file` |
| `GET tickets` | مستخدم | قائمة التذاكر ضمن نطاق الحساب |
| `GET tickets/{id}` | مستخدم | تفاصيل تذكرة |
| `GET tickets/verify/{qr_token}` | لا | التحقق من تذكرة؛ الرمز سلسلة سداسية بطول 64 حرفًا |
| `GET notifications` | مستخدم | قائمة الإشعارات وعدد غير المقروء |
| `PUT notifications/{id}/read` | مستخدم + CSRF | تعليم إشعار كمقروء |
| `GET payment-options` | لا | طرق الدفع العامة والبنوك والضريبة وإعداد البوابة |
| `POST bookings/{id}/payments/hosted` | مستخدم + CSRF | تجهيز صفحة الدفع المستضافة الآمنة |
| `GET payments/attempts/{id}` | مستخدم | حالة محاولة الدفع |
| `GET payments/return?key=...` | مستخدم | حالة العودة من بوابة الدفع |
| `GET site-settings` | لا | إعدادات الموقع والصفحات العامة |
| `GET contact-channels` | لا | قنوات التواصل |
| `POST contact-messages` | CSRF | إرسال رسالة تواصل كـJSON |
| `GET cms/pages` | لا | صفحات المحتوى المنشورة |
| `GET cms/pages/{slug}` | لا | صفحة منشورة حسب الرابط المختصر |
| `GET cms/menus` | لا | قوائم الموقع العامة |
| `GET cms/contact-branches` | لا | فروع الاتصال العامة |
| `GET cms/settings` | لا | إعدادات المحتوى العامة |

مثال بحث عبر cURL من الكمبيوتر:

```bash
curl "http://alghazali1:8081/rihla-site/api/v1/index.php?route=trips/search&origin_city_id=1&destination_city_id=3&date=2026-12-20" \
  -H "Accept: application/json"
```

مثال إنشاء حجز بعد تسجيل الدخول. `segment_id` هو معرف المقطع بين محطة الصعود ومحطة النزول، ويجب أن يكون صحيحًا للرحلة:

```json
{
  "trip_id": 15,
  "segment_id": 2,
  "seats": ["1B"],
  "passengers": [
    {
      "full_name_ar": "محمد أحمد علي",
      "gender": "male",
      "phone_country_code": "+967",
      "phone": "777000000",
      "passport_number": "YEM-000001",
      "birth_date": "1992-02-18",
      "birth_place": "صنعاء",
      "passport_issue_date": "2024-01-10",
      "passport_issue_place": "صنعاء"
    }
  ]
}
```

أرسل المثال إلى `POST ?route=bookings` مع `Content-Type: application/json` و`Authorization: Bearer ...` و`X-CSRF-Token: ...` وCookie الجلسة. يعيد الخادم الحجز داخل `data.booking`. يتحقق الخادم من المقاعد في قاعدة البيانات عند الحفظ؛ نتيجة استعلام المقاعد ليست حجزًا مؤكدًا.

## 6. فهرس بقية المسارات المسجلة

المسارات التالية موجودة في `api/v1/index.php`. المسارات الإدارية تتطلب تسجيل دخول وصلاحية الدور المناسبة؛ عمليات `POST`, `PUT`, `DELETE` تتطلب CSRF أيضًا. المستخدم ذو صلاحية `super_admin` يتجاوز فحص الصلاحية المسماة، لكنه لا يتجاوز CSRF. أسماء الصلاحيات المطلوبة تذكر بجانب المجموعة حيث أمكن.

### اللغة والتحقق والحساب

- عام: `GET language/context`, `POST language/set` (CSRF).
- OTP عام: `GET auth/otp/channels`, `POST auth/otp/registration/request`, `POST auth/otp/login/request`, `POST auth/otp/password-reset/request`, `POST auth/otp/verify`, `POST auth/otp/resend`, `GET auth/otp/status?challenge_id=...`, `POST auth/password/reset`.
- الحساب: `PUT auth/me`، `POST auth/me/verification/request`، `GET auth/me/sessions?scope=active|all`، `POST auth/me/sessions/{id}/revoke`، `POST auth/me/sessions/revoke-others`، `GET auth/me/activity`، `GET auth/me/customer-profile`، `PUT auth/me/customer-profile`، `POST auth/me/profile-image`.
- إدارة اللغات: `GET/POST admin/languages`, `PUT admin/languages/{id}`, `GET/POST admin/translations`, `PUT admin/translations/{id}`. تتطلب صلاحيات إدارة اللغات/الترجمات.
- إدارة أمان الحساب: `GET admin/security/sessions?user_id=...`, `GET admin/security/overview`, `GET/PUT admin/security/settings`, `GET admin/security/activity?user_id=...`, `POST admin/security/sessions/{id}/revoke`, `POST admin/security/sessions/{id}/block-device`. تتطلب `manage_users`.
- OTP للإدارة: `GET/PUT admin/otp-settings`, `GET admin/otp-logs`, `POST admin/otp-test`, `GET/POST admin/otp-providers`, `PUT/DELETE admin/otp-providers/{id}`, `PUT admin/otp-providers/{id}/status`, `POST admin/otp-providers/{id}/default`, `POST admin/otp-providers/{id}/test`. تتطلب `manage_settings`.

### التذاكر والحجوزات والمدفوعات

- عمليات الحجز الإدارية: `PUT bookings/{id}/confirm` (صلاحية `confirm_booking`)، `PUT bookings/{id}/payment` (صلاحية `receive_payment`)، `PUT bookings/{id}/reject` (صلاحية `reject_booking`). جميعها تتطلب CSRF.
- التذاكر: `PUT tickets/{id}` (صلاحية `confirm_booking` + CSRF).
- إعدادات عامة: `GET trip-display-public`, `GET payment-options`, `GET public-page-settings?page=...`.
- بوابة الدفع: `POST payments/webhook/moyasar` مخصص لاستدعاء webhook من مزود الدفع ولا يستعمله تطبيق الهاتف مباشرة.
- الإدارة المالية: `GET/PUT admin/tax-settings`, `GET/POST/PUT admin/payment-settings`, `DELETE admin/payment-settings/{id}`, `POST admin/payment-settings/{id}/test`, `GET admin/payments`, `GET admin/invoices`, `POST admin/payments/{id}/refund`.
- البنوك: `GET/POST admin/banks`, `PUT admin/banks/{id}`, `PUT admin/banks/{id}/status`.
- بعض إعدادات الموقع: `GET/PUT admin/site-settings`, `GET/PUT admin/public-page-settings/{page}`, `GET/PUT admin/password-policy`, `GET/PUT admin/trip-display-settings`, `POST admin/site-settings/media`.

### الوكيل والإدارة التشغيلية

- الوكيل: `GET agent/wallet`, `GET agent/transactions`, `GET agent/commissions`, `GET agent/bookings`. تتطلب حساب وكيل للمعلومات الخاصة بالوكيل.
- رصيد الوكيل للإدارة: `GET admin/agents/{id}/transactions`, `POST admin/agents/{id}/wallet/credit`, `PUT admin/agents/{id}/financial-settings`؛ تتطلب `manage_agents`.
- تشغيل الشركة: `GET admin/operations` (`manage_trips`)، `GET admin/seat-management` (`manage_buses`)، `PUT admin/buses/{bus_id}/seats/{seat_id}/status`, `PUT admin/buses/{id}/layout`.
- الحجوزات ضمن الرحلة: `GET admin/trips/{id}/bookings`.
- الإدارة المالية للشركة: `GET admin/company-finance/summary`, `GET admin/company-finance/transactions`, `PUT admin/company-finance/settings?company_id=...`، وتحتاج صلاحية مالية مناسبة.
- مؤشرات وتقارير: `GET dashboard/summary`, `GET dashboard/overview`, `GET reports/overview`, `GET admin/sidebar-badges`.

### الأشخاص والشركات والبيانات التشغيلية

- لوحة الإدارة: `GET admin/catalog`, `GET admin/people`, `GET admin/company-reviews?company_id=...`.
- المستخدمون: `POST admin/users`, `PUT admin/users/{id}`, `PUT admin/users/{id}/status`, `DELETE admin/users/{id}`, `POST admin/users/{id}/profile-image`, `POST admin/users/{id}/roles`, `PUT admin/roles/{id}/permissions`.
- العملاء والوكلاء: `POST admin/agents`, `POST admin/customers`, `PUT/DELETE admin/agents/{id}`, `PUT/DELETE admin/customers/{id}`.
- الشركات: `POST admin/companies`, `PUT admin/companies/{id}`, `PUT admin/companies/{id}/status`, `DELETE admin/companies/{id}`, `GET/POST admin/companies/{id}/gallery`, `POST admin/companies/{id}/media`, `DELETE admin/company-gallery/{image_id}`.
- الدول والمدن: `POST admin/countries`, `PUT admin/countries/{id}`, `PUT admin/countries/{id}/status`, `DELETE admin/countries/{id}`, `POST admin/cities`, `PUT admin/cities/{id}`, `PUT admin/cities/{id}/status`, `DELETE admin/cities/{id}`.
- مراجع الإدارة: `GET admin/references/currencies`, `GET admin/references/exchange-rates`, `POST admin/references/{countries|cities|stations|currencies|exchange-rates}`, `PUT/DELETE admin/references/{currencies|exchange-rates}/{id}`, `PUT admin/references/{currencies|exchange-rates}/{id}/status`.
- جهات الاتصال: `GET/POST admin/contacts`, `PUT admin/contacts/{id}`, `PUT admin/contacts/{id}/status`, `DELETE admin/contacts/{id}`, `GET admin/contact-messages`, `PUT admin/contact-messages/{id}/status`.
- المسارات والباصات والرحلات: `POST admin/routes`, `PUT/DELETE admin/routes/{id}`, `PUT admin/routes/{id}/status`, `POST admin/routes/{id}/stops`, `POST admin/subroutes`, `PUT/DELETE admin/subroutes/{id}`, `PUT admin/subroutes/{id}/status`, `POST admin/segment-prices`, `POST admin/buses`, `PUT/DELETE admin/buses/{id}`, `PUT admin/buses/{id}/status`, `POST admin/buses/{id}/media`, `POST admin/trips`, `PUT/DELETE admin/trips/{id}`, `PUT admin/trips/{id}/status`, `POST admin/trips/recurring/preview`, `POST admin/trips/recurring`, `POST admin/trips/prices/preview`, `PUT admin/trips/prices`, `POST admin/trips/bulk/preview`, `PUT admin/trips/bulk`.

### إدارة المحتوى CMS

- عام: `GET cms/pages`, `GET cms/pages/{slug}`, `GET cms/menus`, `GET cms/contact-branches`, `GET cms/settings`.
- صفحات المحتوى للإدارة: `GET/POST admin/cms/pages`, `GET/PUT/DELETE admin/cms/pages/{id}`, `POST admin/cms/pages/reorder`, `PUT admin/cms/pages/{id}/status`, `POST admin/cms/pages/{id}/publish`, `POST admin/cms/pages/{id}/unpublish`, `POST admin/cms/pages/{id}/sections/sync`, `GET/POST admin/cms/pages/{id}/versions`, `POST admin/cms/versions/{id}/restore`, `GET admin/cms/languages`, `GET admin/cms/redirects`, `DELETE admin/cms/redirects/{id}`.
- الوسائط والقوائم والفروع: `GET/POST admin/cms/media/folders`, `PUT/DELETE admin/cms/media/folders/{id}`, `GET/POST admin/cms/media`, `PUT/DELETE admin/cms/media/{id}`, `GET/POST admin/cms/menus`, `POST admin/cms/menus/reorder`, `PUT/DELETE admin/cms/menus/{id}`, `GET/POST admin/cms/branches`, `PUT/DELETE admin/cms/branches/{id}`, `GET/PUT admin/cms/settings`.

لا يتضمن هذا الفهرس مخططات أجسام كل عملية إدارية. يجب مراجعة دالة التحقق المقابلة في `api/v1/index.php` والخدمة المستخدمة قبل بناء شاشة إدارة؛ أما تطبيق المسافر فيكفيه عادة قسم المسارات الأساسية أعلاه.

## 7. أنواع رفع الملفات

الرفع لا يستخدم JSON. أرسل `multipart/form-data` مع حقل الملف باسم `file`، وأرسل CSRF وCookie وBearer عند الحاجة. المسارات التي تستقبل ملفات تشمل `auth/me/profile-image` و`bookings/{id}/receipt` وبعض مسارات وسائط الإدارة مثل `admin/cms/media` و`admin/companies/{id}/media` و`admin/buses/{id}/media`. لا تضبط `Content-Type` يدويًا لطلب multipart؛ دع مكتبة HTTP تضيف boundary.

## 8. الأخطاء الشائعة

| HTTP | `error_code` | الإجراء |
|---:|---|---|
| 401 | `UNAUTHORIZED` أو `AUTH_REQUIRED` | أعد تسجيل الدخول وتحقق من Bearer وCookie |
| 403 | `FORBIDDEN` | الحساب لا يملك الصلاحية المطلوبة |
| 403 | `CSRF_VALIDATION_FAILED` | أعد `health` بجلسة محفوظة، وجدّد CSRF ثم أعد الطلب |
| 404 | `NOT_FOUND` | تحقق من المسار أو المعرف |
| 409 | `SEAT_CONFLICT` أو `SEAT_NOT_AVAILABLE` | أعد تحميل المقاعد واطلب اختيارًا آخر |
| 422 | `VALIDATION_ERROR` | صحح الحقول والتاريخ والمعرفات المطلوبة |
| 429 | `RATE_LIMITED` | انتظر قبل تكرار محاولة الدخول |
| 500/503 | خطأ خادم أو إعداد | افحص Apache وPHP وMySQL وسجل أخطاء PHP |

إذا وصل HTML بدل JSON، تحقق من مسار المشروع وApache وملف `config/config.php` و`config/database.php`. لا تستخدم رابط صفحات الويب مثل `customer.php` بدل نقطة `/api/v1/index.php`.

## 9. ملاحظات على تطبيق Flutter الموجود

تطبيق `mobile/` يستخدم `ApiClient` الموجود في `mobile/lib/core/api_client.dart`. يمكن تغيير عنوانه من دون تعديل الملف عبر `--dart-define=RIHLA_API_BASE_URL=...`، لكن الربط الحالي يحتاج استكمالًا قبل أن تعمل كل الوظائف:

- لا يوجد مجلد `mobile/android/`، ولذلك يجب إنشاء منصة Android كما في خطوة التشغيل.
- بدء التطبيق لا يستدعي `health` للحصول على CSRF، ولا يحتفظ بCookie جلسة PHP.
- استجابة `auth/login` تعيد المستخدم وCSRF، ولا تعيد Bearer token. يجب استدعاء `auth/token` بعد الدخول وحفظ الرمز.
- واجهة الدخول غير موجودة في `main.dart`؛ توجد دالة حالة `login` فقط.
- طلب المقاعد في `main.dart` لا يرسل `segment_id`، مع أن API يشترطه.
- طلب الحجز الحالي لا يرسل `segment_id`، بينما الخادم يشترطه. حقول المسافر في الواجهة الحالية أقل من الحقول المطلوبة لإنشاء الحجز.
- استخدم عميل HTTP طويل العمر أو Cookie jar دائم، وحدّث CSRF بعد كل استجابة تحمل `data.csrf_token`.

تأكد بعد كل تعديل من أن `GET health` و`GET countries` يعملان من الهاتف، ثم اختبر تسجيل الدخول، إنشاء Bearer token، عرض الرحلات، قراءة المقاعد مع `segment_id`، وإنشاء حجز تجريبي.

## 10. مسارات حديثة يجب أن يدعمها التطبيق

المصدر الحالي يتضمن كذلك `booking-requests` لطلبات إلغاء/تعديل الحجز وتقريرها، و`fee-policy` لقراءة الرسوم، و`company/cities` و`company/currencies` لحوكمة الشركة، إضافةً إلى مالية الشركة وإدارة المقاعد والتقارير. راجع الفهرس المحدّث في [API_AR.md](API_AR.md) قبل إضافة أي شاشة إدارية؛ تطبيق المسافر لا يحتاج إلى صلاحيات الإدارة.

مهم جدًا لرحلة الحجز: نتائج `trips/search` تتضمن `segment_id` لكل مقطع، وتفاصيل الرحلة تحتوي `segments`. احتفظ بمعرف المقطع المختار واستخدمه في `GET trips/{trip_id}/seats?segment_id={segment_id}` و`POST bookings`؛ لا تستخدم رقم الرحلة بدلًا منه. كل مسافر يتطلب الاسم العربي والجنس ورقم الهاتف مع رمز الدولة ورقم الجواز وتواريخ/أماكن الميلاد وإصدار الجواز. الحجز يعيد طلبًا قيد التأكيد ولا يعني إصدار تذكرة فوريًا.

تنبيه سلوكي من مصدر PHP: `GET trips/search`, `GET trips/upcoming`, `GET trips/{id}`, و`GET trips/{id}/seats`، وكذلك قراءة قائمة الحجوزات وتفاصيلها بعد الدخول، قد تنفذ تنظيف الحجوزات المعلقة التي انتهت مهلة تأكيدها. هذه المسارات مطلوبة للاستخدام العادي، لكن لا تعتبرها اختبارات قراءة محايدة على بيانات إنتاج.

## 11. نتيجة الفحص الحي

في 13 ديسمبر 2026 فُتح `http://alghazali1:8081/rihla-site/api/v1/index.php?route=health` في المتصفح، وأعاد JSON بنجاح للخدمة `bus-booking-api` الإصدار `v1`. أعادت المسارات العامة المختبرة استجابات JSON ناجحة، كما أظهرت فحوص المدخلات الناقصة أخطاء تحقق مناسبة، وأعادت المسارات المحمية خطأ مصادقة عند عدم وجود جلسة. لم يُختبر تسجيل الدخول أو إنشاء مستخدم أو حجز فعلي لعدم توافر بيانات QA ولتجنب تغيير قاعدة البيانات. تفاصيل النطاق والقيود في `API_TESTS_AR.md`.

## 12. برومبت التعديل

أُعد برومبت جاهز لـGoogle AI Studio يطلب تعديل شاشات الدخول والتسجيل والرحلات والحجز وربطها بالحقول الفعلية: [PROMPT_GOOGLE_AI_STUDIO_RIHLA_AR.md](PROMPT_GOOGLE_AI_STUDIO_RIHLA_AR.md).
