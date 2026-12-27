# دليل ربط تطبيق Android بمنصة رِحلة — واجهات العملاء (API الكاملة)

> مستند واحد شامل لكل واجهات API التي تخدم **العملاء** في منصة رِحلة، مع المفاتيح والحقول
> وأمثلة الطلب/الاستجابة وآلية المصادقة.
> مستخرج مباشرة من كود المشروع الفعلي (الموجّه `api/v1/index.php` وخدمات `includes/*`).
> **تاريخ الإعداد:** 2026-12-16
> **آخر تحديث:** 2026-12-19 — أُضيفت إعدادات التطبيق العامة وروابط الدعم والخصوصية والمتجر، والتحكم في التصفح
> للزائر والإشعارات واللغة الافتراضية، كما أُضيف رفع صور الشعار/الإقلاع من لوحة الإدارة ومعاينتها.
> أُضيفت أيضًا إعدادات مستقلة لخريطة المقاعد داخل تطبيق Android حتى لا ينسخ التطبيق تصميم خريطة المقاعد في الموقع.
> وأُضيف رفع واستبدال صور عناصر الصفحة الرئيسية من تبويب «الصفحة الرئيسية».
> أُضيف قالب مشابه لخريطة `choose-seats` مع إعدادات ترقيم المقاعد.
> أُضيفت كذلك واجهات الإعدادات العامة (`settings/*`)، حالة التطبيق (`app/status`)، فحص الإصدار (`app/version`)،
> تقارير الأخطاء (`app/error-reports`)، المسافرون المحفوظون (`me/passengers`)، رفع وثيقة الجواز (`documents/passport`)،
> الأجهزة الموثوقة (`me/devices/*`)، والمنطقة الزمنية (`me/timezone`)، وأُضيف **القسم 24** (المرجع الإداري لإدارة تطبيق
> Android من لوحة التحكم وخريطة انعكاسها على التطبيق وجداول قاعدة البيانات).

---

# الجزء الأول: متطلبات ومميزات تطبيق العميل (للتسليم إلى Google AI Studio)

> هذا الجزء موجّه لأداة توليد/تحديث كود Android (Google AI Studio / Antigravity Studio).
> يصف **ما** يجب أن يفعله التطبيق ومميزاته وتدفّقاته ومعايير قبوله، بينما **الجزء الثاني** (الأقسام 0–23)
> هو مرجع واجهات API التفصيلي. نفّذ التطبيق وفق هذا الجزء مع التقيّد الحرفي بالجزء الثاني.

## م1) نطاق العمل ونظرة عامة

| البند | القيمة |
|---|---|
| المنصة | تطبيق Android أصلي (Kotlin + Jetpack Compose + Material 3) |
| الجمهور | **العملاء (Customers) فقط** — لا وكلاء ولا إدارة |
| اللغة | العربية (RTL) افتراضيًا + دعم الإنجليزية |
| المصادقة | جلسة (Cookie + CSRF) و/أو رمز Bearer |
| مصدر الحقيقة | الخادم فقط؛ لا منطق أعمال حسّاس داخل التطبيق |
| الاتصال | كل الطلبات عبر `api/v1` (الجزء الثاني) |

**خارج النطاق:** لوحة الإدارة، حسابات الوكلاء/الشركات، العمليات المالية الداخلية، وواجهات الخادم-لخادم (webhooks).

## م2) المعمارية والتقنيات المطلوبة

- **النمط:** MVVM + Repository، وإدارة الحالة عبر `StateFlow` مع `ViewModel` (Compose).
- **الشبكة:** Retrofit + OkHttp، مع Interceptors: `AuthInterceptor` (Bearer)، `CsrfInterceptor` (`X-CSRF-Token`)،
  `DeviceInterceptor` (`X-Device-Id`)، و`ErrorInterceptor` (تحويل غلاف الخطأ إلى `ApiError`).
- **تحليل JSON:** متسامح (تجاهل الحقول غير المعروفة) لأن الحقول المالية الداخلية تُحذف من استجابات المستخدم.
- **التخزين الآمن:** `EncryptedSharedPreferences`/`DataStore` للرمز و`device_identifier` و`trust_token` وCSRF.
- **التوطين:** موارد `values/` (عربي) و`values-en/`، فرض RTL، خطوط Cairo/Tajawal.
- **العمل في الخلفية:** WorkManager لإرسال تقارير الأخطاء المؤجّلة وإعادة المحاولة.
- **الأمان:** لا مفاتيح سرية في التطبيق؛ كل الأسرار تبقى على الخادم.

## م3) خريطة الشاشات والمميزات

| # | الشاشة | المميزات الأساسية | واجهات API |
|---|---|---|---|
| 1 | الإقلاع (Splash) | قراءة الهوية، وضع الصيانة، فحص الإصدار | `app/status`, `settings/android-app`, `app/version` |
| 2 | الترحيب (Onboarding) | شرائح تعريفية من عناصر الرئيسية | `settings/android-app/home` |
| 3 | الرئيسية/البحث | بانرات وعناصر، نموذج بحث (انطلاق/وصول/تاريخ)، اقتراحات | `settings/android-app/home`, `cities`, `trips/search`, `trips/upcoming` |
| 4 | نتائج الرحلات | قائمة رحلات + فرز/تصفية + ميزات الحافلة + السعر والمقاعد المتاحة | `trips/search` |
| 5 | تفاصيل الرحلة | المواقف/القطاعات/المعرض/المرافق/بيانات الشركة | `trips/{id}` |
| 6 | اختيار المقعد | مخطط المقاعد، قواعد جنس المقعد، السعر وفق القطاع | `trips/{id}/seats` |
| 7 | نموذج بيانات المسافرين | حقول ديناميكية + تحقق فوري + اختيار من المحفوظين + رفع الجواز | `settings/passenger-fields`, `me/passengers`, `documents/passport` |
| 8 | المسافرون المحفوظون | عرض/إضافة/تعديل/حذف | `me/passengers`, `me/passengers/{id}` |
| 9 | مراجعة الحجز | ملخص المقاعد والمبلغ والرسوم والضريبة | `bookings` (POST), `payment-options` |
| 10 | الدفع | اختيار قناة الدفع، بدء الدفع المستضاف، متابعة الحالة | `bookings/{id}/payments/hosted`, `payments/attempts/{id}` |
| 11 | نتيجة الدفع | عرض الحالة النهائية (من الخادم فقط) | `payments/attempts/{id}` |
| 12 | حجوزاتي | قائمة الحجوزات وحالاتها | `bookings` |
| 13 | تفاصيل الحجز | التفاصيل + التذاكر + الإلغاء + رفع إشعار التحويل + التقييم | `bookings/{id}`, `bookings/{id}/cancel`, `bookings/{id}/receipt`, `bookings/{id}/review` |
| 14 | التذاكر | قائمة التذاكر مع فلاتر | `tickets` |
| 15 | تفاصيل التذكرة | بيانات التذكرة + رمز QR | `tickets/{id}` |
| 16 | الإشعارات | القائمة + تعليم كمقروء | `notifications`, `notifications/{id}/read` |
| 17 | حسابي | الملف الشخصي، صورة شخصية، تعديل البيانات | `auth/me`, `auth/me/customer-profile`, `auth/me/profile-image` |
| 18 | الأمان والأجهزة | الجلسات، سجل النشاط، الأجهزة الموثوقة | `auth/me/sessions`, `auth/me/activity`, `me/devices*` |
| 19 | المنطقة الزمنية واللغة | تغيير المنطقة الزمنية واللغة | `timezones`, `me/timezone`, `language/context`, `language/set` |
| 20 | تسجيل الدخول | بالبريد/الهاتف/كلمة المرور + OTP | `auth/login`, `auth/otp/*` |
| 21 | إنشاء حساب | التسجيل + OTP | `auth/register`, `auth/otp/registration/request` |
| 22 | استعادة كلمة المرور | OTP + إعادة التعيين | `auth/otp/password-reset/request`, `auth/password/reset` |
| 23 | الدعم/اتصل بنا | نموذج تواصل + قنوات + صفحات CMS | `contact-messages`, `contact-channels`, `cms/*` |

## م4) التدفّقات الأساسية

### م4.1 الإقلاع
1. `GET app/status` → إن كان `maintenance_mode=true` اعرض `maintenance_message` وأوقف الميزات.
2. `GET settings/android-app` → طبّق الاسم/الشعار/صور الإقلاع/الألوان وإعدادات اللغة والدعم.
   - `logo_path`: شعار التطبيق داخل الواجهة.
   - `splash_logo_path`: شعار فوق شاشة الإقلاع، ويمكن عرضه فوق `splash_image_path`.
   - `splash_image_path`: خلفية شاشة الإقلاع؛ تعامل معها كصورة طولية أو بالحجم الذي يعيده الخادم، مع `ContentScale.Crop` أو ما يعادله.
   - المسارات النسبية تبدأ من جذر المنصة، ويجب تحويلها إلى URL كامل قبل تحميلها.
   - إذا كان المسار فارغًا استخدم شعارًا/خلفية احتياطية محلية دون تعطيل الإقلاع.
3. `GET app/version?current=<نسخة التطبيق>` → `forced` = شاشة تحديث إجباري بلا تخطّي؛ `optional` = حوار قابل للتخطّي.
4. `GET settings/android-app/home` + `settings/android-app/sections` → ابنِ الرئيسية.
5. طبّق `default_language` عند أول تشغيل، ولا تمنع المستخدم من تغيير اللغة إذا كانت المنصة تسمح بذلك.
6. اعرض بريد/هاتف الدعم وروابط الخصوصية والشروط والمتجر حسب القيم والرايات الراجعة من الخادم:
   `show_support_contact`, `allow_guest_browsing`, `push_notifications_enabled`.
7. خريطة المقاعد في Android مكوّن مستقل عن HTML/CSS الخاص بالموقع؛ طبّق `seat_map_*` من الإعدادات. يمكن اختيار
   `seat_map_template=web_like` للحصول على قالب مشابه لخريطة `choose-seats`، مع إعادة بنائه كمكوّن Android أصلي.
   اجعل المقاعد أزرارًا لمسّية واضحة، واستعمل `seat_map_max_columns` للتخطيط المتجاوب.

### م4.2 تسجيل الدخول مع OTP وتوثيق الجهاز
1. ولّد `device_identifier` مرة واحدة واخزّنه آمنًا.
2. `GET auth/otp/channels` لمعرفة القنوات المتاحة.
3. `POST auth/login`؛ إن أُعيد `202` نفّذ تدفّق OTP.
4. `POST auth/otp/verify` → خزّن المستخدم + CSRF.
5. `POST auth/token` (من جلسة) للحصول على Bearer — أو اعتمد الجلسة.
6. `POST me/devices/status`؛ إن كان `requires_otp` نفّذ تحققًا.
7. `POST me/devices/trust` → خزّن `trust_token` بأمان.
8. أرسل `X-Device-Id` في **كل** الطلبات.

### م4.3 البحث والحجز والدفع
1. `GET cities` ثم `GET trips/search`.
2. `GET trips/{id}` ثم `GET trips/{id}/seats?segment_id=`.
3. املأ بيانات المسافرين (وفق `settings/passenger-fields`، مع إمكانية الاختيار من `me/passengers`).
4. `POST bookings`.
5. عند الدفع: `GET payment-options` → `POST bookings/{id}/payments/hosted` → افتح `checkout_url` → تابع الحالة بـ `GET payments/attempts/{id}`.
6. **لا تعتبر الدفع ناجحًا إلا من حالة الخادم.**

### م4.4 إدارة المسافرين وصورة الجواز
- `GET me/passengers` → عرض؛ و`POST/PUT/DELETE` للتعديل.
- رفع الجواز: `POST documents/passport` (multipart) وربطه بـ `passenger_id`.
- أظهِر دائمًا `passport_number_masked`، ولا تطلب الرقم الكامل بعد الحفظ.

## م5) نظام التصميم والهوية البصرية

- الألوان تُقرأ من `settings/android-app` (`primary_color`, `secondary_color`, `background_color`) مع قيم احتياطية محلية.
- الخطوط: `Cairo` و`Tajawal`.
- دعم RTL كامل + وضع داكن/فاتح.
- الهوية البصرية ديناميكية من الخادم: لا تثبّت الشعار أو ألوان شاشة الإقلاع داخل التطبيق إذا كانت القيم متاحة من API.
- اجعل شاشة الإقلاع بسيطة وسريعة: صورة خلفية اختيارية، شعار مركزي اختياري، واسم التطبيق دون مؤثرات ثقيلة.
- مكوّنات أساسية: بطاقة رحلة، مخطط مقاعد، شريط حالة الحجز، حوار تأكيد، قائمة جانبية/شريط سفلي.

## م6) المتطلبات غير الوظيفية

| المجال | المتطلب |
|---|---|
| الأمان | تخزين الرموز مشفّرًا؛ لا أسرار في التطبيق؛ احترام CSRF/Bearer؛ عدم تسجيل بيانات الجواز |
| الأداء | تخزين مؤقت في الذاكرة، صور بأحجام مناسبة، تحميل كسول للقوائم |
| الاستقرار | إعادة محاولة الطلبات الآمنة (GET) عند فشل الشبكة؛ معالجة موحّدة للأخطاء |
| التوطين | عربي RTL افتراضيًا؛ تبديل اللغة عبر `language/set` |
| إمكانية الوصول | أحجام لمس ≥ 48dp؛ تباين لوني كافٍ؛ تسميات لقارئ الشاشة |
| التوافقية | Android 8.0 (API 26) فأعلى؛ Cleartext مسموح في التطوير فقط |

## م7) تحويل الأخطاء إلى رسائل

- اعتمد `message` من غلاف الخطأ كنصّ جاهز للعرض.
- تعامل خصوصًا مع: `VALIDATION_ERROR` (أعرضها على الحقول، واستفد من `details.fields`)، `UNAUTHORIZED`/`AUTH_REQUIRED`
  (أعِد للدخول)، `CSRF_VALIDATION_FAILED` (حدّث الرمز)، `FORBIDDEN` (رسالة صلاحيات)، `NOT_FOUND`،
  وأخطاء الخادم (500/503) → رسالة مؤقتة + إعادة محاولة.
- استخدم `app/error-reports` للإبلاغ عن الأخطاء الحرجة (مع بيانات الشاشة والعملية).

## م8) معايير القبول

- [ ] الإقلاع يعرض اسم/شعار/ألوان التطبيق من الخادم، ويطبّق وضع الصيانة، ويحترم التحديث الإجباري.
- [ ] تسجيل الدخول بالبريد/الهاتف وكلمة المرور يعمل، ويُطلب OTP للأجهزة الجديدة عند تفعيله.
- [ ] البحث عن الرحلات وعرض النتائج/التفاصيل/المقاعد يعمل وفق القسم 5.
- [ ] إنشاء حجز (1–8 مسافرين) ودفع مستضاف مع متابعة الحالة يعملان.
- [ ] إدارة المسافرين المحفوظين ورفع صورة الجواز يعملان (مع إخفاء رقم الجواز).
- [ ] قائمة التذاكر وعرض التذكرة/QR والإشعارات تعمل.
- [ ] الأمان: الجلسات وسجل النشاط والأجهزة الموثوقة تعمل.
- [ ] شاشة الإقلاع تقرأ الصور الثلاثة من `settings/android-app`، وتستخدم بدائل محلية عند غيابها أو فشل تحميلها.
- [ ] صفحة الحساب/المساعدة تعرض الدعم والخصوصية والشروط ورابط المتجر وفق الإعدادات والرايات الراجعة من الخادم.
- [ ] التصفح قبل الدخول والإشعارات واللغة الافتراضية تتبع `allow_guest_browsing` و`push_notifications_enabled` و`default_language`.
- [ ] خريطة المقاعد داخل Android تستخدم القالب والنمط والاتجاه والأعمدة وإعدادات الترقيم وفق `seat_map_*` و`seat_numbering_*`.
- [ ] لا تظهر أي حقول مالية داخلية (`company_cost_amount` وغيرها) للمستخدم.

## م9) برومبت جاهز للنسخ إلى Google AI Studio

```text
أنت مطوّر Android خبير (Kotlin + Jetpack Compose + Material 3).
ابنِ/حدّث تطبيق عميل منصة «رِحلة» وفق مستند المتطلبات المرفق بالكامل.

التزم حرفيًا بما يلي:
1) تطبيق أصلي بمعمارية MVVM + Repository، حالة عبر StateFlow، وواجهات Compose.
2) شبكة Retrofit + OkHttp مع Interceptors: Bearer، X-CSRF-Token، X-Device-Id، وتحويل غلاف الخطأ
   {success,message,error_code,details} إلى نموذج ApiError.
3) توطين عربي RTL افتراضي (خطوط Cairo/Tajawal) + دعم الإنجليزية + وضع داكن.
4) تخزين آمن للرموز (EncryptedSharedPreferences/DataStore)، ولا أسرار في التطبيق.
5) نفّذ كل الشاشات في «خريطة الشاشات» والتدفّقات في «التدفّقات الأساسية»، وقيّد نفسك حرفيًا
   بواجهات API وبنى الاستجابة في مرجع الـ API.
6) اقرأ هوية التطبيق (الاسم/الشعار/الألوان) من settings/android-app، وطبّق وضع الصيانة من app/status،
   والتحديث الإجباري/الاختياري من app/version.
7) لا تعتبر الدفع ناجحًا إلا من حالة الخادم (payments/attempts/{id}).
8) أرسل X-Device-Id في كل الطلبات، ونفّذ تدفّق الأجهزة الموثوقة (me/devices/status → me/devices/trust).
9) لا تظهر أي حقول مالية داخلية للمستخدم.
10) اجعل الهوية البصرية قابلة للتغيير من الخادم: logo_path وsplash_logo_path وsplash_image_path والألوان.
11) استخدم support_email وsupport_phone وprivacy_url وterms_url وplay_store_url في صفحات المساعدة/حول التطبيق،
    واحترم رايات السماح بالتصفح للزائر والإشعارات وإظهار الدعم.
12) نفّذ خريطة المقاعد داخل Android كمكوّن مستقل عن تصميم الويب؛ اقرأ seat_map_template وseat_map_style
    وseat_map_orientation وseat_map_max_columns ورايات seat_map_show_* وseat_numbering_* من settings/android-app.
13) عند أي غموض، ارجع إلى مرجع API المرفق ولا تخترع مسارات أو حقولًا.

التسليم: مشروع Gradle كامل قابل للبناء + شاشات + ViewModels + طبقة شبكة + توطين + اختبارات وحدة أساسية.
```

---

# الجزء الثاني: مرجع واجهات API (المرجع الرسمي)

## 0) قاعدة الاتصال (Base URL)

| البند | القيمة |
|---|---|
| جذر المنصة | `http://100.88.166.4:8081/rihla-site/` |
| **API Base** | `http://100.88.166.4:8081/rihla-site/api/v1` |
| صيغة الاتصال القياسية | `{API_BASE}/index.php?route={path}` |
| صيغة الرابط النظيف | `{API_BASE}/{path}` (يعمل عبر `.htaccess` — إعادة كتابة `api/v1/(.*)` إلى `index.php?route=$1`) |

**أمثلة على بناء الرابط:**

```
GET  http://100.88.166.4:8081/rihla-site/api/v1/index.php?route=health
GET  http://100.88.166.4:8081/rihla-site/api/v1/index.php?route=trips/search&origin_city_id=1&destination_city_id=2&date=2026-12-20
POST http://100.88.166.4:8081/rihla-site/api/v1/index.php?route=auth/login
```

**إعداد البيئات:**

| البيئة | عنوان الخادم |
|---|---|
| جهاز تطوير على الشبكة نفسها | `http://100.88.166.4:8081/rihla-site/api/v1` (المطلوب) |
| محاكي Android على نفس الجهاز المستضيف | `http://10.0.2.2:8081/rihla-site/api/v1` (فقط إذا كان الخادم على جهاز التطوير نفسه؛ وإلا استخدم عنوان IP أعلاه) |
| الإنتاج | `https://<domain>/rihla-site/api/v1` |

> **مهم:** لا تستخدم `localhost` داخل التطبيق. الخادم هنا يعمل على **HTTP** (غير مشفّر)، لذلك
> يجب السماح بـ Cleartext Traffic في تطبيق Android لهذا العنصر تحديداً (انظر القسم الأخير).
> الإنتاج يجب أن يكون HTTPS.

---

## 1) قواعد عامة لكل الطلبات

### 1.1 الترويسات (Headers)

| الترويسة | متى تُرسَل | الوصف |
|---|---|---|
| `Accept: application/json` | دائماً | يفضّل إرسالها في كل الطلبات |
| `Content-Type: application/json` | الطلبات التي تحمل JSON | **إلزامية**؛ بدونها يُرجع `415 VALIDATION_ERROR` |
| `Content-Type: multipart/form-data` | رفع الملفات (صورة الملف الشخصي، إشعار التحويل) | بدل JSON |
| `X-CSRF-Token: <token>` | كل طلبات `POST` / `PUT` / `DELETE` | **إلزامية**؛ قيمة الرمز تُجلب من أي استجابة ناجحة |
| `Cookie: <session_name>=...` | مع المصادقة بالجلسة | الجلسة تُدار تلقائياً عبر إدارة كوكيز في عميل HTTP |
| `Authorization: Bearer <token>` | عند استخدام رمز API بدل الجلسة | رمز من `auth/token` (64 حرفاً سداسياً) |

### 1.2 أنواع الاستجابة (Response Envelope)

**نجاح:**

```json
{
  "success": true,
  "message": "تم جلب الرحلات المتاحة.",
  "data": { }
}
```

**خطأ:**

```json
{
  "success": false,
  "message": "تحقق من مدينة الانطلاق والوصول وتاريخ السفر.",
  "error_code": "VALIDATION_ERROR",
  "details": []
}
```

- كل البيانات الفعلية تكون دائماً داخل المفتاح `data`.
- نوع المحتوى: `application/json; charset=utf-8`، والذاكرة المؤقتة معطّلة (`no-store`).

### 1.3 رموز HTTP المستخدمة

| الرمز | المعنى | مثال على `error_code` |
|---|---|---|
| `200` | نجاح | — |
| `201` | تم الإنشاء | — |
| `202` | مقبول (بدأت عملية غير متزامنة مثل إرسال OTP) | — |
| `204` | استجابة OPTIONS (CORS preflight) | — |
| `400` | طلب غير صالح | `WEBHOOK_REJECTED` |
| `401` | يلزم تسجيل الدخول | `AUTH_REQUIRED` / `UNAUTHORIZED` |
| `403` | ممنوع / صلاحيات ناقصة / CSRF | `FORBIDDEN` / `CSRF_VALIDATION_FAILED` / `ACCOUNT_INACTIVE` |
| `404` | غير موجود | `NOT_FOUND` |
| `409` | تعارض (تكرار) | `LANGUAGE_CONFLICT` / `TRANSLATION_CONFLICT` |
| `415` | نوع محتوى غير مدعوم | `VALIDATION_ERROR` |
| `422` | بيانات غير صالحة | `VALIDATION_ERROR` |
| `500` | خطأ داخلي | `INTERNAL_SERVER_ERROR` |
| `503` | مزوّد/بنية غير جاهزة | `LANGUAGE_SCHEMA_NOT_READY` |

> الطلبات `OPTIONS` تُعيد `204` (بدون ترويسات CORS — لا يوجد `Access-Control-Allow-Origin`، وهذا لا يضر تطبيق Android الأصلي لأنه ليس متصفحاً).

---

## 2) المصادقة (Authentication) — التفاصيل الفعلية

### 2.1 الآليتان المدعومتان

1. **جلسة (Session) عبر الكوكيز** — الافتراضية التي يستخدمها الموقع.
   - اسم الكوكي = قيمة `session_name` في `config/config.php` (القيمة الافتراضية في المثال: `rihla_session`).
   - كوكي إضافي لتثبيت الجهاز: `rihla_device_id` (مدة سنة، `HttpOnly`).
2. **رمز API (Bearer)** — عبر `POST auth/token` بعد تسجيل الدخول.
   - الصيغة: **64 حرفاً سداسياً** بلا بادئة، صلاحية **30 يوماً**.
   - يُخزَّن هاش `sha256` في جدول `api_tokens`، ويُرسَل كـ `Authorization: Bearer <token>`.

### 2.2 قاعدة إلزامية قبل إرسال أي طلب تغييري (POST/PUT/DELETE)

كل طلبات التغيير تمرّ عبر `Security::assertCsrf()` الذي يقارن ترويسة `X-CSRF-Token`
بـ `$_SESSION['csrf_token']`.

- اجلب الرمز من: `GET health` أو `GET auth/me` أو من المفتاح `data.csrf_token` في أي استجابة ناجحة.
- **تنبيه مهم:** الرمز مرتبط بالجلسة؛ لذلك التطبيق الذي يعتمد على `Bearer` فقط (بدون جلسة)
  سيفشل في طلبات التغيير بـ `403 CSRF_VALIDATION_FAILED`. عملياً:
  يُنصح بأن **يحفظ التطبيق كوكيز الجلسة** (Cookie Jar) ويُرسل `X-CSRF-Token` مع كل طلب تغييري.

> **استثناء (واجهات العميل الجديدة):** استخدمت واجهات `me/timezone`, `me/passengers`, `documents/passport`,
> و`me/devices/*` الدالة `Security::assertCsrfOrBearer()` التي **تسمح بالمرور برمز `Bearer` وحده** عندما لا توجد
> جلسة نشطة (بمعنى أن هذه الواجهات تعمل لتطبيق يعتمد على Bearer فقط). أما **الحجز والدفع والمراجعة**
> (`bookings*`, `payments*`, `booking-requests*`) فتبقى ملزَمة بـ CSRF + كوكي الجلسة.

### 2.3 كائن المستخدم المُرجَع (`user`)

| المفتاح | النوع | الوصف |
|---|---|---|
| `id` | int | معرّف المستخدم |
| `full_name` | string | الاسم الكامل |
| `email` | string | البريد الإلكتروني |
| `phone` | string\|null | الهاتف |
| `email_verified` | bool | هل البريد موثّق؟ |
| `phone_verified` | bool | هل الهاتف موثّق؟ |
| `profile_image_path` | string\|null | مسار صورة الملف |
| `roles` | string[] | أكواد الأدوار (مثل `["customer"]`) |
| `permissions` | string[] | أكواد الصلاحيات |
| `company_id` | int\|null | معرّف الشركة |
| `agent_company_id` | int\|null | شركة الوكيل |
| `customer_id` | int\|null | معرّف العميل |
| `agent_id` | int\|null | معرّف الوكيل |

### 2.4 سياسة كلمة المرور

| السياسة | الكود | الحد الأدنى |
|---|---|---|
| عادية | `normal` | 8 |
| متوسطة (الافتراضية) | `medium` | 10 (حروف + أرقام) |
| معقدة | `complex` | 12 (كبير+صغير+رقم+رمز) |
| أرقام فقط | `numeric` | — |
| اختيارية | `optional` | 6 |

---

## 3) واجهات المصادقة و OTP

### 3.1 `GET health`
حالة الخدمة + رمز CSRF.
- **المصادقة:** لا شيء.
- **الاستجابة:** `data = { service:"bus-booking-api", version:"v1", csrf_token:"..." }`

### 3.2 `GET auth/otp/channels`
قنوات التحقق المتاحة.
- **Query:** `email` (اختياري)، `phone` (اختياري).
- **الاستجابة:** `data = { settings:{...}, channels:[{channel,label}] }`
  - `settings`: `enabled`, `code_length`, `ttl_minutes`, `resend_after_seconds`, `max_attempts`, `default_channel`, `channels:{whatsapp,sms,email}`.

### 3.3 `POST auth/otp/registration/request`
بدء تسجيل حساب جديد عبر OTP.
- **Body:** `full_name`, `email`, `phone`, `password`, `country_id`, `city_id`, `channel?` (`whatsapp|sms|email`).
- **الاستجابة (202):** `challenge_id`, `channel`, `destination` (مموّه), `expires_at`, `resend_after_seconds`, `available_channels`.

### 3.4 `POST auth/otp/login/request`
بدء تسجيل الدخول عبر OTP.
- **Body:** `identifier` أو `email` أو `phone`، و`channel?`.
- **الاستجابة (202):** نفس كائن التحدي أعلاه.

### 3.5 `POST auth/otp/password-reset/request`
طلب رمز استعادة كلمة المرور.
- **Body:** `identifier` أو `email` أو `phone`.
- **الاستجابة (202):** كائن التحدي + `account_found: true`.

### 3.6 `POST auth/otp/verify`
التحقق من الرمز.
- **Body:** `challenge_id` (64 hex)، `code` (4–8 أرقام).
- **الاستجابة:** حسب الغرض:
  - `registration`/`login`: `{ user, purpose, csrf_token }`
  - `email_change`/`phone_change`: `{ purpose, verified, field }`
  - غيرها: `{ purpose, verified }`

### 3.7 `POST auth/otp/resend`
إعادة إرسال الرمز.
- **Body:** `challenge_id`.
- **الاستجابة (202):** `challenge_id`, `channel`, `expires_at`, `resend_after_seconds`.

### 3.8 `GET auth/otp/status`
حالة التحدي.
- **Query:** `challenge_id`.
- **الاستجابة:** `challenge_id`, `purpose`, `channel`, `status`, `attempts`, `expires_at`, `created_at`, `verified_at`, `used_at`.

### 3.9 `POST auth/password/reset`
إتمام استعادة كلمة المرور.
- **Body:** `challenge_id`, `password`.
- **الاستجابة:** `{ reset: true }`

### 3.10 `POST auth/register`
تسجيل حساب عميل جديد.
- **Body:** `full_name`, `email`, `phone`, `password`, `country_id`, `city_id`.
- **السلوك:**
  - إذا كان OTP مفعّلاً → **202** ويرجع كائن التحدي (يكمل العميل عبر `auth/otp/verify`).
  - وإلا → **201** والاستجابة `data = { user, csrf_token }`.

### 3.11 `POST auth/login`
تسجيل الدخول.
- **Body:** `identifier` (أو `email` أو `username`)، `password`، و`otp_mode?`.
- **السلوك:**
  - إذا كان OTP مفعّلاً وأُرسل `otp_mode` → **202** كائن التحدي.
  - وإلا → **200** والاستجابة `data = { user, csrf_token }`.

### 3.12 `POST auth/logout`
تسجيل الخروج (يمسح الجلسة). **CSRF مطلوبة.**

### 3.13 `GET auth/me` / `PUT auth/me`
- `GET`: `data = { user, csrf_token }` (401 إن لم تسجّل الدخول).
- `PUT` (**CSRF**): Body `full_name`, `email`, `phone`, `password?` → `{ user, csrf_token }`.

### 3.14 `POST auth/me/verification/request`
طلب توثيق بريد/هاتف جديد. **CSRF.**
- **Body:** `field` (`email|phone`)، `value`.
- **الاستجابة (202):** كائن التحدي.

### 3.15 `GET auth/me/sessions` / revoke
- `GET ?scope=active|all` → `{ items:[{ id, status, device_type, operating_system, browser, ip_address, location_label, last_activity_at, expires_at, ended_at, created_at, is_current }] }`
- `POST auth/me/sessions/{id}/revoke` (**CSRF**) → نجاح.
- `POST auth/me/sessions/revoke-others` (**CSRF**) → `{ count }`.

### 3.16 `GET auth/me/activity`
سجل النشاط الأمني. **Query:** `action`, `from`, `to`.
- **الاستجابة:** `{ items:[{ id, action, entity_type, entity_id, new_values, ip_address, user_agent, created_at }] }`

### 3.17 `GET/PUT auth/me/customer-profile`
بيانات المسافر المحفوظة.
- `GET` → `{ profile }`
- `PUT` (**CSRF**): Body:

| الحقل | النوع | القيم |
|---|---|---|
| `full_name_ar` | string | ≥ 3 أحرف |
| `gender` | string | `male` \| `female` |
| `phone_country_code` | string | ≥ حرفين |
| `phone` | string | ≥ 5 أحرف |
| `passport_number` | string | يُحوَّل لحروف كبيرة |
| `birth_date` | date | `YYYY-MM-DD` |
| `birth_place` | string | — |
| `passport_issue_date` | date | `YYYY-MM-DD` |
| `passport_issue_place` | string | — |

- **الاستجابة:** `{ profile }`

### 3.18 `POST auth/me/profile-image`
رفع صورة شخصية. **CSRF + `multipart/form-data`** بحقل الملف `file`.
- الحد الأقصى 2MB، الصيغ: JPEG/PNG/WebP، بحد 3000×3000.
- **الاستجابة:** `{ media, user, csrf_token }`

### 3.19 `POST auth/token`
إنشاء رمز API للتطبيق. **CSRF + جلسة مسجّلة.**
- **Body:** `name?` (افتراضي «جلسة تطبيق»).
- **الاستجابة (201):** `data = { token, expires_at }` (يُعرض مرة واحدة فقط).

### 3.20 `POST auth/refresh`
تجديد الجلسة/التحقق منها. **CSRF + جلسة.**
- **الاستجابة:** `{ user, csrf_token }`

---

## 4) البيانات المرجعية (عامة بدون تسجيل دخول)

| الواجهة | Method | Query | الاستجابة (`data`) |
|---|---|---|---|
| `countries` | GET | — | `{ items:[{ id, code, name_ar, phone_code }] }` |
| `currencies` | GET | — | `{ items:[{ id, code, name_ar, symbol_ar, decimal_places }] }` |
| `cities` | GET | `country_id` (مطلوب) | `{ items:[{ id, country_id, name_ar, name }] }` — 422 إن غاب |
| `stations` | GET | `city_id` (مطلوب) | `{ items:[{ id, city_id, name_ar, address, latitude, longitude }] }` — 422 إن غاب |
| `companies` | GET | — | `{ items:[{ id, trade_name, legal_name, phone, email, latitude, longitude, logo_path, cover_image_path, currency_code, currency_symbol, bus_types, company_rating, company_rating_count, gallery_images }] }` |
| `contact-channels` | GET | — | `{ items:[...] }` |
| `site-settings` | GET | — | `{ settings, pages }` |
| `public-page-settings` | GET | `page` | `{ page }` |
| `trip-display-public` | GET | — | `{ settings }` |
| `payment-options` | GET | — | `{ settings, banks, gateway, tax }` (تفاصيل القسم 8) |
| `routes` | GET | — | `{ items:[{ id, company_id, code, name_ar, status, company_name }] }` |
| `routes/{id}` | GET | — | `{ item:{ ...route, stops:[{ stop_order, city_name, station_name, arrival_offset_minutes, departure_offset_minutes }] } }` — 404 إن غاب |
| `language/context` | GET | — | `{ language:{ code, name_ar, name_native, direction, bootstrap_css, languages:[...] }, translations:{key:value} }` |
| `language/set` | POST (**CSRF**) | — | Body `{ code }` → `{ language, context }` — 422 إن كانت غير مفعّلة |

---

## 5) الرحلات والمقاعد

### 5.1 `GET trips/search`
بحث عن الرحلات المتاحة. **مفتوحة (بلا مصادقة).**

**Query Parameters:**

| المفتاح | نوع | مطلوب | ملاحظة |
|---|---|---|---|
| `origin_city_id` | int | نعم | ≥ 1 |
| `destination_city_id` | int | نعم | ≥ 1، ويجب ألا يساوي مدينة الانطلاق |
| `date` | string | نعم | `YYYY-MM-DD` صالح |
| `bus_type` | string | لا | ≤ 100 حرف |

**أخطاء:** `422 VALIDATION_ERROR` عند أي خلل في المدن/التاريخ.

**الاستجابة:** `{ items:[ ...trip ] }` وكل رحلة تحتوي (أهم المفاتيح):

`id`, `trip_number`, `bus_id`, `trip_type`, `seat_count`, `departure_at`, `arrival_at`,
`status`, `route_type`, `journey_type`, `company_id`, `company_name`, `company_latitude`,
`company_longitude`, `logo_path`, `cover_image_path`, `bus_name`, `bus_type`, `model_year`,
`total_seats`, `interior_image_path`, `exterior_image_path`, `is_virtual`, `attendance_time`,
`segment_id`, `origin_name`, `destination_name`, `origin_station_name`, `origin_station_address`,
`origin_station_latitude`, `origin_station_longitude`, `destination_station_name`,
`destination_station_address`, `destination_station_latitude`, `destination_station_longitude`,
`amount`, `currency_code`, `currency_symbol`, `price_previous_amount`, `price_change_type`,
`available_seats`, `rating`, `rating_count`, `recommendation_percent`,
`company_rating`, `company_rating_count`, `gallery_images`,
وميزات الحافلة: `is_air_conditioned`, `has_usb_charging`, `has_wifi`, `has_toilet`,
`has_entertainment`, `has_power_outlet`, `has_seat_belts`.

### 5.2 `GET trips/upcoming`
الرحلات القادمة. **Query:** `limit` (1–50، افتراضي 20).
**الاستجابة:** نفس بنية عنصر الرحلة أعلاه.

### 5.3 `GET trips/{id}`
تفاصيل رحلة. **الاستجابة:** `{ item }` = كل أعمدة الرحلة + `company_name`, `company_phone`,
`company_latitude`, `company_longitude`, `logo_path`, `cover_image_path`, `bus_name`,
`bus_number`, `plate_number`, `interior_image_path`, `exterior_image_path`, `is_virtual`,
`route_name`, ميزات الحافلة، بالإضافة إلى:
- `stops[]`: `id, stop_order, station_name, station_address, latitude, longitude, city_name, arrival_offset_minutes, departure_offset_minutes`
- `segments[]`: `id, origin_order, destination_order, origin_station, origin_station_address, origin_station_latitude, origin_station_longitude, destination_station, destination_station_address, destination_station_latitude, destination_station_longitude, amount, currency_code, currency_symbol`
- `gallery_images[]`

### 5.4 `GET trips/{id}/seats`
مخطط المقاعد. **Query:** `segment_id` (مطلوب، ≥ 1) — 422 إن غاب.
**الاستجابة:** `{ items:[ ...seat ] }` ومفاتيح المقعد:

| المفتاح | الوصف |
|---|---|
| `id` | معرّف المقعد |
| `seat_code` | رمز المقعد |
| `seat_row` | رقم الصف |
| `column_code` | رمز العمود |
| `seat_type` | `regular` \| `vip` \| `female_only` \| `disabled` |
| `seat_is_available` | متاح أم لا (الاسم الفعلي للحقل) |
| `is_booked` | محجوز فعلاً |
| `seat_gender` | جنس شاغل المقعد إن وُجد |

> ملاحظة: لا يوجد حقل سعر داخل المقعد؛ السعر على مستوى الرحلة/القطاع (`amount`).

---

## 6) الحجوزات

### 6.1 `POST bookings` (إنشاء حجز)
**يحتاج تسجيل دخول + CSRF.**

**Body:**

| الحقل | نوع | مطلوب | ملاحظة |
|---|---|---|---|
| `trip_id` | int | نعم | ≥ 1 |
| `segment_id` | int | نعم | ≥ 1 |
| `seats` | string[] | نعم | 1–8، بلا تكرار، وعددها = عدد المسافرين |
| `passengers` | object[] | نعم | 1–8، وعددها = عدد المقاعد |
| `payment_channel` | string | لا | `agent` (افتراضي) \| `company` \| `bank_transfer` \| `gateway` |
| `bank_id` | int | شرطياً | مطلوب عند `bank_transfer` (يجب أن يكون نشطاً وبعملة الرحلة) |
| `reference_number` | string | شرطياً | مطلوب/≥ 3 أحرف عند `bank_transfer`، ≤ 128 |

**حقول كل مسافر داخل `passengers[]`:**

| الحقل | نوع | مطلوب | ملاحظة |
|---|---|---|---|
| `full_name_ar` | string | نعم | ≤ 220 حرف |
| `gender` | string | نعم | `male` \| `female` |
| `phone_country_code` | string | لا | ≤ 10 |
| `phone` | string | لا | ≤ 32 |
| `passport_number` | string | لا | ≤ 64، بلا تكرار في الرحلة |
| `birth_date` | date | لا | `YYYY-MM-DD` |
| `birth_place` | string | لا | ≤ 180 |
| `passport_issue_date` | date | لا | `YYYY-MM-DD` |
| `passport_issue_place` | string | لا | ≤ 180 |

> لا يوجد حقل `id_number` — الحقل الفعلي هو `passport_number`.

**الاستجابة (201):** `data = { booking }` (بانتظار تأكيد الإدارة).

**كائن `booking`** (المفاتيح الأساسية):
`id, booking_number, company_id, trip_id, customer_id, agent_id, created_by_user_id, source,
currency_id, subtotal_amount, total_amount, tax_amount, tax_rate, tax_snapshot_json,
commission_amount, agent_commission_type, agent_commission_rate, company_cost_amount,
company_payable_amount, platform_commission_amount, held_until, status, payment_status,
confirmed_at, cancelled_at, cancellation_reason, rejected_at, company_name, company_phone,
company_email, trip_number, departure_at, arrival_at, trip_status, route_name, currency_code,
currency_symbol, customer_name, customer_email, customer_phone, payment_channel, payment_bank_id,
payment_bank_name, payment_bank_account, payment_reference_number, payment_receipt_image_path,
review_submitted, passengers[], segments[], tickets[]`.

> الحقول المالية الداخلية (`company_cost_amount`, `company_payable_amount`,
> `platform_commission_amount`, `commission_amount`, `agent_commission_type`,
> `agent_commission_rate`) تُحذف من الاستجابة للمستخدم العادي.

- `passengers[]`: `booking_passenger_id, full_name_ar, gender, phone_country_code, phone, passport_number, birth_date, birth_place, passport_issue_date, passport_issue_place, seat_code`
- `segments[]`: `origin_name_ar, destination_name_ar, unit_amount, origin_station_address, origin_station_latitude, origin_station_longitude, destination_station_address, destination_station_latitude, destination_station_longitude`
- `tickets[]`: `id, ticket_number, status, amount, issued_at, seat_code`

### 6.2 `GET bookings` (حجوزات العميل)
**يحتاج تسجيل دخول.** **الاستجابة:** `{ items:[ ...bookingListItem ] }`
وكل عنصر: `id, booking_number, status, payment_status, total_amount, held_until, created_at,
currency_code, currency_symbol, trip_number, departure_at, company_name, customer_name,
customer_email, customer_phone, payment_channel, payment_bank_id, cancellation_reason, review_submitted`.

### 6.3 `GET bookings/{id}` (تفاصيل حجز)
**يحتاج تسجيل دخول.** **الاستجابة:** `{ booking }` = نفس بنية كائن الحجز المفصّل (6.1).

### 6.4 `POST bookings/{id}/cancel` (طلب إلغاء)
**تسجيل دخول + CSRF.**
- **Body:** `{ reason }` (≥ 3 أحرف، ≤ 500).
- **شرط:** حالة الحجز `pending`، والمالك أو صلاحية `cancel_booking`.
- **الاستجابة:** `{ booking }` مع `status="cancelled"` و`cancellation_reason` و`cancelled_at`.

### 6.5 `POST bookings/{id}/receipt` (رفع إشعار تحويل)
**تسجيل دخول + CSRF + `multipart/form-data`** بحقل `file`.
- **الاستجابة:** `{ media }`

### 6.6 `POST bookings/{id}/review` (تقييم الرحلة)
**تسجيل دخول + CSRF.**

| الحقل | نوع | مطلوب | ملاحظة |
|---|---|---|---|
| `rating` | int | نعم | 1–5 |
| `company_rating` | int | لا | 1–5 (افتراضياً = `rating`) |
| `agent_rating` | int | لا | 1–5 (يُحذف إن لم يكن للحجز وكيل) |
| `recommendation` | bool | لا | افتراضي `true` |
| `comment` | string | لا | ≤ 1000 |

- **شرط:** الحجز بحالة `completed` وموعد المغادرة مضى، وعدم وجود تقييم مسبق.
- **الاستجابة (201):** `{ review:{ id, trip_id, rating, company_rating, agent_rating, recommendation } }`

---

## 7) طلبات الإلغاء/التعديل/تغيير المسار (booking-requests)

> حسب تعليق الموجّه، هذه البوابة موجّهة أساساً **للوكلاء وإدارة الشركة/المنصة**، مع إمكانية
> استخدامها من العميل حسب صلاحياته. تستدعي `requireUser` وتخضع لعزل النطاق.

### 7.1 `POST booking-requests`
**تسجيل دخول + CSRF.**

| الحقل | نوع | مطلوب | القيم |
|---|---|---|---|
| `request_type` | string | نعم | `cancel` \| `modify` \| `route_change` |
| `booking_id` | int | نعم | ≥ 1 |
| `reason` | string | نعم | ≥ 3، ≤ 500 |
| `requested_changes` | object | لا | للتعديل (انظر أدناه) |

- **`requested_changes`**:
  - `route_change`: `{ segment_id }`
  - `modify`: `{ passengers:[{ booking_passenger_id, full_name_ar?, phone? }] }`
- **الاستجابة (201):** `{ request }`
- **شروط:** الحجز `pending` أو `confirmed`، وعدم وجود طلب مماثل قيد المعالجة، وداخل النافذة الزمنية وفق سياسة الشركة.

### 7.2 `GET booking-requests`
**Query:** `status`, `request_type`, `date_from`, `date_to`, `company_id`, `limit`.
- **الاستجابة:** `{ items:[{ id, request_number, booking_id, request_type, status, current_summary,
  reason, decision_reason, ticket_amount, penalty_amount, refund_amount, refund_status, created_at,
  handled_at, executed_at, booking_number, booking_status, company_name, currency_code,
  currency_symbol, agent_code, requested_by_name }] }`
- **قيم `status`:** `new`, `under_review`, `approved`, `rejected`, `executed`, `cancelled`.

### 7.3 `GET booking-requests/{id}` → `{ request }` (نفس بنية التفاصيل + `logs[]` + `fee_snapshot`).

### 7.4 `POST booking-requests/{id}/decide` (**CSRF**) — Body: `{ decision, ... }` → `{ request }`.

### 7.5 `POST booking-requests/{id}/execute` (**CSRF**) → `{ request }`.

### 7.6 `GET booking-requests/report` — تقرير مجمّع حسب الفلاتر أعلاه.

### 7.7 `GET fee-policy`
**تسجيل دخول.** **Query:** `company_id?` (للأدمن العام).
- **الاستجابة:** `{ policy:{ source, company_id, cancellation_fee_percent, cancellation_fee_fixed,
  modification_fee_amount, route_change_fee_amount, allow_cancel, allow_modify, allow_route_change,
  cancel_min_hours_before, modify_min_hours_before, terms_ar, platform, company } }`

---

## 8) الدفع

### 8.1 `GET payment-options` (عامة)
- **الاستجابة:**
  - `settings`: `allow_agent_payment`, `allow_company_payment`, `allow_bank_transfer` (0/1)
  - `banks[]`: `id, name_ar, account_name_ar, account_number, iban, branch_name_ar, notes_ar, currency_id, currency_code, currency_symbol`
  - `gateway.providers[]`: `provider_code, environment, display_name_ar, display_name_en, description,
    provider_name, payment_type, country_code, icon_url, sort_order, public_key, methods[]`
    (المزوّد المفعّل حالياً: `moyasar`)
  - `tax`: `enabled, rate, label_ar, invoice_mode (`none|simplified|tax`), zatca_integration_enabled`

### 8.2 `POST bookings/{id}/payments/hosted` (بدء الدفع)
**تسجيل دخول + CSRF.** يُنشئ صفحة دفع مستضافة.
- **الاستجابة (201):** `data = { attempt }`
- **كائن `attempt`:**
  `id, booking_id, booking_number, state, provider_status, checkout_url, amount, currency_code, expires_at, created_at`
- **قيم `state`:** `created`, `initiated`, `processing`, `paid`, `failed`, `expired`, `refunded`.
- **مهم:** رابط الدفع هو `checkout_url` (وليس `redirect_url`).

### 8.3 `GET payments/attempts/{id}` (حالة محاولة الدفع)
**تسجيل دخول.** **الاستجابة:** `{ attempt }` (نفس البنية).

### 8.4 `GET payments/return`
العودة من بوابة الدفع. **Query:** `key` (مفتاح إعادة الإرسال / idempotency key).
**تسجيل دخول.** **الاستجابة:** `{ attempt }`.

> **`POST payments/webhook/moyasar`** هي واجهة **خادم-لخادم** (وليست للتطبيق)، تتحقق من
> ترويسات `x-webhook-secret` / `x-moyasar-secret`. لا تستدعها من تطبيق Android.
> **لا تعتبر الدفع ناجحاً من ردّ التطبيق — الحالة النهائية تُقرأ من الخادم عبر `payments/attempts/{id}`.**

---

## 9) التذاكر

### 9.1 `GET tickets` (قائمة تذاكر المستخدم)
**تسجيل دخول.** **Query:**
`ticket_status` (`active|used|cancelled|void|expired|all`), `booking_date_from`, `booking_date_to`,
`travel_date_from`, `travel_date_to` (صيغة `YYYY-MM-DD`).
- **الاستجابة:** `{ items:[{ id, ticket_number, status, qr_token, issued_at, amount, currency_code,
  currency_symbol, booking_number, booking_status, payment_status, booking_created_at, booking_source,
  route_label, payment_channel, payment_reference_number, payment_receipt_image_path, full_name_ar,
  gender, seat_code, trip_number, departure_at, company_name, company_latitude, company_longitude }] }`
- **403 `FORBIDDEN`** إن كان للمستخدم جلسة بلا هوية عميل/وكيل/شركة مناسبة.

### 9.2 `GET tickets/{id}` (تذكرة واحدة)
**تسجيل دخول.** **الاستجابة:** `{ ticket }` (بنية موسّعة تشمل بيانات الرحلة والشركة والمسافر).
**403** إن لم يكن المستخدم المالك وليس `super_admin` ولا يخصّ شركته.

### 9.3 `GET tickets/verify/{qr_token}` (تحقق عام من التذكرة)
`{qr_token}` = 64 حرفاً سداسياً. **بلا مصادقة.**
- **الاستجابة:** `{ ticket:{ ticket_number, status, issued_at, full_name_ar, seat_code, trip_number, departure_at, company_name } }`
- **404 `NOT_FOUND`** إن كان الرمز غير صالح.

---

## 10) الإشعارات

### 10.1 `GET notifications`
**تسجيل دخول.** **الاستجابة:** `{ items:[{ id, type, title_ar, body_ar, reference_type, reference_id, read_at, created_at }], unread_count }` (بحد 100).

### 10.2 `PUT notifications/{id}/read`
**تسجيل دخول + CSRF.** → نجاح، أو **404** إن لم يوجد.

---

## 11) محتوى الموقع (CMS عام) ورسائل التواصل

| الواجهة | Method | المصادقة | الاستجابة (`data`) |
|---|---|---|---|
| `cms/pages` | GET | عامة | `{ items:[ ...صفحة ] }` |
| `cms/pages/{slug}` | GET | عامة | `{ page }` — 404 إن معطلة/غير موجودة |
| `cms/menus` | GET | عامة | `{ menus }` |
| `cms/contact-branches` | GET | عامة | `{ items }` |
| `cms/settings` | GET | عامة | `{ settings }` |

### 11.6 `POST contact-messages` (نموذج «اتصل بنا»)
**CSRF.**

| الحقل | نوع | القيود |
|---|---|---|
| `full_name` | string | 2–120 |
| `phone` | string | 5–40 |
| `email` | string | بريد صالح |
| `subject` | string | 3–180 |
| `message` | string | 5–5000 |
| `website` | string | حقل Honeypot — يجب أن يبقى فارغاً (وإلا يُرفض) |

- **الاستجابة (201):** `{ message:{ id, status:"new" } }`

---

## 12) إعدادات عامة يستهلكها الموقع والتطبيق (بلا تسجيل دخول)

> واجهات عامة (لا تتطلب تسجيل دخول) تمكّن تطبيق العميل من ضبط واجهته ونصوصه وألوانه،
> ومعرفة وضع الصيانة، وفحص الإصدار، وإرسال تقارير الأخطاء. المصدر: خدمات `includes/*Service.php`.

| الواجهة | Method | Query | الاستجابة (`data`) |
|---|---|---|---|
| `settings/registration` | GET | — | `{ settings:{ email_visible, email_required, phone_visible, phone_required, full_name_required, username_enabled, password_min_length } }` |
| `settings/passenger-fields` | GET | `nationality_code`, `visa_type_id`, `channel` (`app` افتراضي \| `site`) | `{ items:[ ...حقل مسافر ] }` — تُصفّى الحقول حسب الجنسية/نوع التأشيرة والقناة |
| `settings/visa-types` | GET | — | `{ items:[{ id, code, name_ar, name_en, requires_visa_number, is_resident }] }` |
| `settings/passport-rules` | GET | — | `{ rules:{ general:{...}, by_country:[{ country_code, is_enabled, min_length, max_length, allowed_chars, regex, error_message_ar, error_message_en }] } }` |
| `settings/ticket-template` | GET | `channel` (`app` افتراضي \| `site`) | `{ template:{ ...قالب التذكرة } }` |
| `settings/android-app` | GET | — | `{ settings:{ ... } }` (هوية التطبيق — انظر 12.1) |
| `settings/android-app/sections` | GET | — | `{ items:[ ...قسم ] }` (الأقسام الظاهرة فقط) |
| `settings/android-app/home` | GET | — | `{ items:[ ...عنصر رئيسية ] }` (العناصر الظاهرة فقط) |
| `app/status` | GET | — | `{ maintenance_mode, maintenance_message, app_name, server_time_utc, trusted_device_policy }` |
| `app/version` | GET | `current` (أو `current_version`) | `{ version:{ update_type, latest_version, min_supported_version, update_message, update_url, force_update } }` |
| `app/error-reports` | POST | — | مصادقة اختيارية → **201** `{ report:{ id, status:"new", received_at } }` |
| `timezones` | GET | — | `{ items:[{ id, name, offset_now }] }` (كل المناطق الزمنية المدعومة) |

### 12.1 كائن `settings.android-app` (هوية التطبيق)

`app_name, logo_path, splash_logo_path, splash_image_path, primary_color, secondary_color, background_color,
intro_text, support_email, support_phone, privacy_url, terms_url, play_store_url, default_language,
allow_guest_browsing (bool), push_notifications_enabled (bool), show_support_contact (bool), api_version,
seat_map_style, seat_map_template, seat_map_orientation, seat_map_show_legend (bool), seat_map_show_prices (bool),
seat_map_show_gender (bool), seat_map_show_vehicle_shell (bool), seat_map_max_columns, seat_numbering_visible (bool),
seat_numbering_format, seat_numbering_prefix, seat_numbering_start, seat_numbering_order, seat_numbering_show_row_label (bool),
connect_timeout_seconds, response_timeout_seconds, maintenance_mode (bool), maintenance_message`.

**تعليمات الصور والروابط للتطبيق:**

- `logo_path` و`splash_logo_path` و`splash_image_path` قد تكون مسارات نسبية مثل
  `uploads/android/...`؛ ابنِ الرابط من `API_BASE`/جذر المنصة ولا تعرض المسار النصي للمستخدم.
- استخدم تحميلًا كسولًا للصور داخل الصفحات، وذاكرة تخزين مؤقت معقولة، وبديلًا محليًا عند فشل الشبكة.
- `default_language` يعيد عادةً `ar` أو `en`، والرايات المنطقية تتحكم في إظهار المزايا لا في صلاحيات الخادم.
- إذا كان `allow_guest_browsing=false` فاسمح بشاشة الإقلاع/الدخول فقط واطلب تسجيل الدخول قبل المحتوى المحمي.
- إذا كان `push_notifications_enabled=false` فلا تعرض إعدادات تفعيل الإشعارات داخل التطبيق.
- إذا كان `show_support_contact=false` أخفِ بريد وهاتف الدعم، مع إبقاء روابط الخصوصية والشروط حسب وجودها.

**إعدادات خريطة المقاعد في Android:**

- `seat_map_style`: `compact` (الافتراضي، مناسب للهاتف) أو `grid` أو `coach`.
- `seat_map_template`: `web_like` (قالب مشابه لصفحة اختيار المقاعد في الموقع) أو `mobile_compact` أو `coach_shell`.
- `seat_map_orientation`: `portrait` (الافتراضي) أو `landscape`.
- `seat_map_max_columns`: عدد الأعمدة، بين 2 و6، ويُستخدم مع أحجام الشاشات المختلفة.
- `seat_map_show_legend`: إظهار مفتاح الألوان (متاح/محجوز/مختار/غير متاح).
- `seat_map_show_prices`: إظهار سعر المقعد عند توفره.
- `seat_map_show_gender`: إظهار تصنيف الجنس عند إعادته من بيانات المقعد.
- `seat_map_show_vehicle_shell`: إظهار إطار/هيكل الحافلة اختياريًا؛ الافتراضي مخفي لتجنب شكل صفحة الويب.
- `seat_numbering_visible`: إظهار أو إخفاء أرقام المقاعد.
- `seat_numbering_format`: `arabic` للأرقام العربية أو `western` للأرقام اللاتينية.
- `seat_numbering_prefix`: بادئة اختيارية مثل `A-` أو `VIP-`.
- `seat_numbering_start`: رقم البداية من 1 إلى 999.
- `seat_numbering_order`: `row_major` للترقيم صفًا بعد صف أو `column_major` عمودًا بعد عمود.
- `seat_numbering_show_row_label`: إظهار اسم/رقم الصف بجانب رقم المقعد.
- هذه الإعدادات تغيّر العرض فقط؛ حالة المقعد والتوفر والحجز مصدرها `trips/{id}/seats` والخادم هو مصدر الحقيقة.

### 12.2 كائن حقل المسافر (`settings/passenger-fields`)

`id, field_key, name_ar, name_en, description_ar, description_en, field_type, is_active, is_required, min_length,
max_length, min_value, max_value, input_pattern, error_message_ar, error_message_en, default_value, allowed_chars,
allowed_languages, show_on_site, show_on_app, depends_on_nationality, depends_on_visa_type_id, sort_order,
options[]` (للـ `select`/`multiselect`)، و`column` (اسم العمود في جدول `passengers` إن كان حقلًا أساسيًا، وإلا `null`).

**قيم `field_type`:** `text, number, date, select, multiselect, passport_number, visa_number, phone, email, file, image`.

### 12.3 كائن قسم التطبيق / عنصر الرئيسية

- **قسم:** `id, section_key, title_ar, title_en, description_ar, description_en, icon, image_path, is_visible,
  show_on_home, show_in_nav, requires_login, sort_order`.
- **عنصر رئيسية:** `id, element_type` (`banner` \| `text` \| `quick_link`)، `title_ar, title_en, body_ar, body_en,
  image_path, link_url, link_target, is_visible, sort_order`.

### 12.4 تقييم الإصدار (`app/version`)

- `update_type`: `none` \| `optional` \| `forced`، و`force_update` قيمة منطقية.
- **القاعدة:** إذا كانت `current` أدنى من `min_supported_version` → **`forced` إجباري دائمًا**؛ وإذا كان التطبيق
  محدّثًا بالفعل (`current ≥ latest_version`) → `none`.
- **نمط التطبيق:** استدعِها عند الإقلاع لمعرفة هل يُعرض إجبار أو خيار التحديث.

### 12.5 تقارير أخطاء التطبيق (`app/error-reports`)

**`POST app/error-reports`** — المصادقة **اختيارية** (إن أُرسل رمز/جلسة صالحة يُربط التقرير بالمستخدم، وإلا يُسجَّل مجهول الهوية).

| الحقل | نوع | مطلوب | ملاحظة |
|---|---|---|---|
| `message` | string | نعم | ≤ 1000 |
| `details` أو `details_json` | object\|string | لا | يُنقّى على الخادم (تُستبعد الأسرار قبل التخزين) |
| `occurred_at` | string | لا | تاريخ/وقت الحدوث (ISO) |
| `device_type` | string | لا | ≤ 60 |
| `device_model` | string | لا | ≤ 120 |
| `os_version` | string | لا | ≤ 60 |
| `app_version` | string | لا | أرقام ونقاط فقط |
| `screen` | string | لا | الشاشة ≤ 160 |
| `operation` | string | لا | العملية ≤ 160 |
| `error_code` | string | لا | ≤ 64 |

- **الاستجابة (201):** `{ report:{ id, status:"new", received_at } }`.

---

## 13) حساب العميل: المنطقة الزمنية

| الواجهة | Method | المصادقة | Body | الاستجابة (`data`) |
|---|---|---|---|---|
| `me/timezone` | GET | تسجيل دخول | — | `{ timezone, source:"account", utc_now }` |
| `me/timezone` | PUT | تسجيل دخول + (CSRF **أو** Bearer) | `{ timezone }` | نفس البنية — **422** إن كانت المنطقة غير صالحة |

- القيمة الافتراضية عند عدم الضبط: **`Asia/Riyadh`**.
- تُخزَّن الأوقات في قاعدة البيانات بتوقيت **UTC** موحّد، ويُعرض للمستخدم وفق منطقته.
- قائمة القيم الصالحة تُجلب من `timezones` (القسم 12).

---

## 14) المسافرون المحفوظون (`me/passengers`)

> ميزة **للعملاء المسجلين فقط** (يلزم وجود هوية عميل؛ وإلا **403 `FORBIDDEN`**). كل عملية محصورة بمالك السجل،
> وأي وصول لسجل ليس للمستخدم يُرجع **404**.

| الواجهة | Method | المصادقة | الاستجابة (`data`) |
|---|---|---|---|
| `me/passengers` | GET | تسجيل دخول | `{ items:[ ...مسافر ] }` |
| `me/passengers` | POST | تسجيل دخول + (CSRF أو Bearer) | **201** `{ passenger }` |
| `me/passengers/{id}` | GET | تسجيل دخول | `{ passenger }` — **404** إن لم يكن للمستخدم |
| `me/passengers/{id}` | PUT | تسجيل دخول + (CSRF أو Bearer) | `{ passenger }` |
| `me/passengers/{id}` | DELETE | تسجيل دخول + (CSRF أو Bearer) | حذف ناعم (يُبقي سجل الحجوزات التاريخي) |

**حقول الإنشاء/التعديل:** تُتحقق وفق حقول المسافر الديناميكية (`settings/passenger-fields`، القسم 12، `channel=app`):
`full_name_ar`, `gender`, `phone_country_code`, `phone`, `passport_number`, `birth_date`, `birth_place`,
`passport_issue_date`, `passport_issue_place`, `nationality`, `visa_type`, `visa_number`, `passport_image`, `consent_save`.
- عند فشل التحقق → **422** مع `details.fields`.

**كائن `passenger` المُرجَع:** `id, customer_id, nationality_country_id, nationality_name, nationality_code,
full_name_ar, gender, phone_country_code, phone, birth_date, birth_place, passport_issue_date, passport_issue_place,
visa_type_id, visa_type_name, visa_number, passport_number_masked, has_passport_image, consent_save, is_saved, is_active`.

- **الخصوصية:** لا يُعاد رقم الجواز الكامل أبدًا؛ يُعاد **`passport_number_masked`** (نموذج `ab••••yz`) والمفتاح
  `has_passport_image`، ويُحذف `passport_image_path` إن لم توجد صورة.

---

## 15) رفع صورة الجواز (`documents/passport`)

**`POST documents/passport`** — تسجيل دخول + (CSRF أو Bearer) + **`multipart/form-data`**.

| الحقل | النوع | مطلوب | ملاحظة |
|---|---|---|---|
| `file` | ملف | نعم | الصيغ: JPEG/PNG/WebP/PDF، الحجم 1 بايت–5MB |
| `passenger_id` | int | لا | يربط الصورة بالمسافر المحفوظ |
| `booking_id` | int | لا | ربط اختياري بحجز |

- **الاستجابة (201):** `{ document:{ path, mime_type, size } }`.
- تخزين آمن **غير قابل للتنفيذ** في `uploads/documents/`، والوصول للمالك أو للإدارة فقط.
- **422** عند صيغة غير مدعومة أو صورة تالفة أو حجم خارج الحد.

---

## 16) الأجهزة الموثوقة وسياسة الثقة

### 16.1 سياسة الأجهزة (تظهر ضمن `app/status.trusted_device_policy`)

`trusted_devices_enabled, trust_days, session_days, require_otp_new_device, reverify_on_security_event`.

### 16.2 واجهات العميل

| الواجهة | Method | المصادقة | Body | الاستجابة (`data`) |
|---|---|---|---|---|
| `me/devices` | GET | تسجيل دخول | — | `{ items:[ ...جهاز ] }` |
| `me/devices/status` | POST | تسجيل دخول + (CSRF أو Bearer) | `{ device_identifier }` | `{ status }` |
| `me/devices/trust` | POST | تسجيل دخول + (CSRF أو Bearer) | `{ device_identifier, device_name?, device_type?, platform?, operating_system?, browser? }` | **201** `{ device:{ device_identifier, trust_token, trust_expires_at } }` |
| `me/devices/untrust` | POST | تسجيل دخول + (CSRF أو Bearer) | `{ device_identifier }` | نجاح |

- **`device_identifier`:** قيمة عشوائية قوية يولّدها التطبيق ويخزّنها محليًا بشكل آمن (≤ 64 حرفًا). **لا** تعتمد على
  IP/User-Agent كهوية.
- **`status`:** `device_identifier, known, trusted, blocked, trust_expires_at, requires_otp, policy` (نفس كائن السياسة 16.1).
- **`trust_token`:** يُعرض **مرة واحدة**؛ يُخزَّن مُجزَّأً (SHA-256) على الخادم، ويُستخدم للتحقق عند العودة دون OTP.
  يُستدعى `me/devices/trust` **بعد نجاح التحقق من OTP**.
- **كائن `جهاز`:** `id, user_id, user_name, user_email, user_phone, device_identifier, device_name, device_type,
  platform, operating_system, browser, last_ip_address, is_trusted, trusted_at, trust_expires_at, unlimited_trust,
  blocked, last_otp_verified_at, last_seen_at, created_at, expired`.

### 16.3 نمط مقترح في التطبيق

1. عند الإقلاع: `app/status` → اقرأ `trusted_device_policy`.
2. عند تسجيل الدخول: `me/devices/status` بالمعرّف المحلي → إن كان `requires_otp=true` نفّذ تدفق OTP (القسم 3).
3. بعد نجاح OTP: `me/devices/trust` → خزّن `trust_token` بأمان.
4. عند العودة لاحقًا: تحقق محليًا من انتهاء الثقة؛ وإن لزم أعِد التوثيق.

---

## 17) جدول ربط الشاشات بواجهات API

| الشاشة | الواجهات بالترتيب |
|---|---|
| الإقلاع واختيار اللغة | `health` → `language/context` → `language/set` |
| الرئيسية | `site-settings` → `trip-display-public` → `trips/upcoming` → `cms/menus` → `cms/pages` |
| البحث | `countries` → `cities?country_id=` → `stations?city_id=` → `trips/search` |
| نتائج البحث | `trips/search` |
| تفاصيل الرحلة | `trips/{id}` |
| اختيار المقاعد | `trips/{id}/seats?segment_id=` |
| بيانات المسافرين | `auth/me/customer-profile` (تعبئة تلقائية) |
| إنشاء الحجز | `bookings` (POST) |
| الدفع | `payment-options` → `bookings/{id}/payments/hosted` → `payments/attempts/{id}` |
| تأكيد الحجز/التذكرة | `bookings/{id}` → `tickets` / `tickets/{id}` |
| التسجيل | `auth/otp/channels` → `auth/register` أو `auth/otp/registration/request` → `auth/otp/verify` |
| تسجيل الدخول | `auth/login` أو `auth/otp/login/request` → `auth/otp/verify` → `auth/me` |
| استعادة كلمة المرور | `auth/otp/password-reset/request` → `auth/otp/verify`/`auth/password/reset` |
| الملف الشخصي | `auth/me` (GET/PUT) → `auth/me/customer-profile` → `auth/me/profile-image` |
| الحجوزات | `bookings` (GET) |
| تفاصيل الحجز | `bookings/{id}` |
| تعديل/تغيير مسار/إلغاء | `fee-policy` → `booking-requests` (POST) → متابعة `booking-requests/{id}` |
| التذاكر | `tickets` → `tickets/{id}` |
| الإشعارات | `notifications` → `notifications/{id}/read` |
| التقييم | `bookings/{id}/review` |
| من نحن/اتصل بنا/السياسات | `cms/pages`, `cms/pages/{slug}`, `contact-channels`, `contact-messages` |
| الأمان/الجلسات | `auth/me/sessions`, `auth/me/activity`, `auth/me/sessions/{id}/revoke` |
| إقلاع التطبيق وإعداده | `app/status` → `settings/android-app` → `settings/android-app/home` → `settings/android-app/sections` → `app/version` |
| حقول المسافر الديناميكية | `settings/passenger-fields` → `settings/visa-types` → `settings/passport-rules` |
| المسافرون المحفوظون | `me/passengers` (GET/POST) → `me/passengers/{id}` (GET/PUT/DELETE) |
| رفع صورة الجواز | `documents/passport` (POST) |
| الأجهزة الموثوقة | `app/status` → `me/devices/status` → `me/devices/trust` → `me/devices` |
| المنطقة الزمنية | `timezones` → `me/timezone` (GET/PUT) |
| الإبلاغ عن خطأ | `app/error-reports` (POST) |

---

## 18) ربط الواجهات بجداول قاعدة البيانات

| الواجهة | الجداول الرئيسية |
|---|---|
| auth/register, auth/login | `users`, `customers`, `user_roles`, `roles` |
| OTP | `otp_settings`, `otp_challenges`, `otp_registration_payloads` |
| auth/me, sessions, activity | `users`, `user_sessions`, `user_devices`, `audit_logs`, `api_tokens` |
| customer-profile | `passengers`, `customers` |
| countries/cities/stations/currencies | `countries`, `cities`, `stations`, `currencies` |
| companies/routes | `companies`, `routes`, `route_stops` |
| trips/search/upcoming/{id} | `trips`, `buses`, `bus_seats`, `companies`, `currencies`, `trip_price_change_logs`, `trip_reviews` |
| trips/{id}/seats | `bus_seats`, `trip_seat_inventory` (المخزون) |
| bookings | `bookings`, `booking_passengers`, `passengers`, `booking_seats`, `booking_segments`, `payments`, `tickets` |
| review | `trip_reviews` (تُنشأ ديناميكياً) |
| booking-requests | `booking_requests`, `booking_request_logs`, `refunds`, `company_fee_policies`, `platform_fee_policy` |
| payment-options | `trip_display_settings`, `banks`, `payment_gateway_settings`, `tax_settings` |
| payments/hosted | `payment_attempts`, `payments`, `bookings` |
| tickets | `tickets`, `bookings`, `booking_passengers`, `passengers`, `booking_seats`, `bus_seats`, `trips`, `companies`, `currencies` |
| notifications | `notifications` |
| cms/* | `cms_pages`, `cms_menus`, `cms_contact_branches`, `cms_settings`, `cms_media` |
| contact-messages | `contact_messages` |
| settings/* العامة | `registration_settings`, `passenger_field_definitions`, `visa_types`, `passport_rules`, `ticket_templates` |
| settings/android-app* | `android_app_settings`, `android_app_sections`, `android_app_home_elements` |
| app/status, app/version | `android_app_settings`, `android_app_versions`, `security_settings` |
| app/error-reports | `android_app_error_reports` |
| timezones, me/timezone | `users` (عمود `timezone`) |
| me/passengers | `passengers`, `passenger_field_values`, `countries`, `visa_types` |
| documents/passport | `passengers` (عمود `passport_image_path`) + مجلد `uploads/documents/` |
| me/devices | `user_devices`, `security_settings` |

**حالات الحجز (`bookings.status`):** `pending`, `confirmed`, `cancelled`, `rejected`, `expired`, `completed`.
**حالات الدفع (`bookings.payment_status`):** `pending`, `paid`, `refunded`.
**حالات محاولة الدفع (`payment_attempts.state`):** `created`, `initiated`, `processing`, `paid`, `failed`, `expired`, `refunded`.
**قنوات الدفع (`payment_channel`):** `agent`, `company`, `bank_transfer`, `gateway`.

---

## 19) إعداد الاتصال في تطبيق Android (Kotlin/Retrofit)

**ملاحظات إعداد أساسية:**
- `ApiConfig.BASE_URL = "http://100.88.166.4:8081/rihla-site/api/v1/"`
- استخدم Retrofit مع `OkHttpClient` يحتوي:
  - `CookieJar` لحفظ كوكيز الجلسة تلقائياً (ضروري لـ CSRF).
  - `Interceptor` يضيف `Accept: application/json`، ويضيف `X-CSRF-Token` لطلبات POST/PUT/DELETE من مخزن آمن.
  - `Interceptor` اختياري يضيف `Authorization: Bearer <token>` عند استخدام رمز API.
- الروابط عبر الاستعلام: يُفضّل تمرير المسار كـ `@Query("route")`.

**مثال (توضيحي):**

```kotlin
object ApiConfig {
    const val BASE_URL = "http://100.88.166.4:8081/rihla-site/api/v1/"
}

interface RihlaApi {
    @GET("index.php") suspend fun health(@Query("route") route: String = "health"): ApiResponse<HealthData>

    @GET("index.php")
    suspend fun searchTrips(
        @Query("route") route: String = "trips/search",
        @Query("origin_city_id") originCityId: Int,
        @Query("destination_city_id") destinationCityId: Int,
        @Query("date") date: String,
        @Query("bus_type") busType: String? = null
    ): ApiResponse<ListResponse<TripDto>>

    @Headers("Content-Type: application/json")
    @POST("index.php")
    suspend fun login(
        @Query("route") route: String = "auth/login",
        @Header("X-CSRF-Token") csrf: String,
        @Body body: LoginRequest
    ): ApiResponse<LoginData>
}
```

**غلاف الاستجابة الموحّد:**

```kotlin
data class ApiResponse<T>(
    val success: Boolean,
    val message: String,
    val data: T?,
    @SerializedName("error_code") val errorCode: String?,
    val details: List<Any>? = null
)
```

**إعداد Cleartext (لأن الخادم على HTTP):**

```xml
<!-- AndroidManifest.xml داخل <application> -->
android:usesCleartextTraffic="true"
```

أو عبر `network_security_config.xml` بالسماح للعنصر `100.88.166.4` فقط (الأفضل)، والإنتاج يبقى HTTPS.

---

## 20) حالات الخطأ والتعامل معها في التطبيق

| الحالة | الإجراء |
|---|---|
| `401 AUTH_REQUIRED` | إعادة التوجيه لشاشة تسجيل الدخول، ومحاولة `auth/me` أولاً عند الإقلاع |
| `403 CSRF_VALIDATION_FAILED` | إعادة جلب `csrf_token` من `health`/`auth/me` ثم إعادة المحاولة مرة واحدة |
| `403 FORBIDDEN` | عرض «لا تملك صلاحية» وعدم إعادة المحاولة |
| `415/422 VALIDATION_ERROR` | عرض رسائل التحقق، ومنع إعادة المحاولة التلقائية |
| `404 NOT_FOUND` | عرض «العنصر غير متاح» |
| `409` | تعارض (تكرار) — تحديث البيانات وعدم التكرار التلقائي |
| `500/503` | رسالة خطأ عامة؛ يُسمح بإعادة محاولة محدودة (Backoff) للطلبات **القرائية** فقط |

**قواعد مهمة:**
- **لا** تُعِد تنفيذ عمليات الحجز/الدفع تلقائياً عند انقطاع الشبكة (خطر ازدواج). تُعتمد الحالة من الخادم.
- **لا** تعتبر الدفع ناجحاً إلا بعد تأكيد `payments/attempts/{id}` بحالة `paid`.
- الخادم هو المرجع النهائي لحالة الحجز والمقعد والدفع.

---

## 21) الأمان والمفاتيح (ما يجب أن يبقى في الخادم)

- **لا تُضمّن في تطبيق Android أي مفتاح سرّي.** القيم التالية تبقى في الخادم فقط:
  - بيانات قاعدة البيانات (`config/config.php`).
  - مفتاح بوابة الدفع السرّي (`payment_gateway_settings.secret_ciphertext`) و`webhook_secret_ciphertext`.
  - مفاتيح مزوّدي OTP (`otp_providers`).
  - `otp_encryption_key` و`session_name` في الإعدادات.
- **المفتاح العام المسموح للعميل:** `public_key` الخاص بمزوّد الدفع (يظهر عبر `payment-options` → `gateway.providers[].public_key`).
- webhook الدفع (`payments/webhook/moyasar`) للخادم فقط، ويُتحقق عبر ترويسات سرّية.

---

## 22) القيود والملاحظات (غير مؤكدة/مهمة)

1. **CSRF مرتبط بالجلسة:** طلبات الحجز/الدفع/المراجعة (`bookings*`, `payments*`, `booking-requests*`) تُلزم بـ CSRF + كوكي الجلسة،
   لذا التطبيق الذي يعتمد على `Bearer` وحده سيفشل فيها. في المقابل، واجهات العميل الجديدة
   (`me/timezone`, `me/passengers`, `documents/passport`, `me/devices/*`) تقبل **Bearer** وحده عبر `assertCsrfOrBearer()`.
2. **`auth/register` و`auth/login`** قد تُعيدان **202** (تحدّي OTP) بدل الاستجابة المباشرة — يجب معالجة الحالتين.
3. **`tickets`** يتطلب هوية (عميل/وكيل/شركة) مناسبة وإلا `403`.
4. **اسم كوكي الجلسة** يأتي من `config` (`session_name`)؛ تأكّد من قيمته الفعلية في بيئتك.
5. **`booking-requests`** موجّهة أساساً للوكلاء/الشركات حسب تعليق الموجّه.
6. **الحالة `completed`** للحجز تُضبط خارج هاتين الخدمتين (مهمة مجدولة/خدمة أخرى) — غير مؤكد مكانها.
7. **لا توجد ترويسات CORS** — لا يؤثر على تطبيق أصلي.
8. **الخادم على HTTP** حالياً؛ يجب HTTPS في الإنتاج.
9. مسار حذف/إبطال رمز API (`api_tokens.revoked_at`) غير متاح عبر مسار عميل ظاهر — يُدار من الخادم.

---

## 23) قائمة تحقق سريعة لمطوّر Android

- [ ] ضبط `BASE_URL = http://100.88.166.4:8081/rihla-site/api/v1/`.
- [ ] Cookie Jar + Interceptor لـ `X-CSRF-Token` و`Accept`.
- [ ] جلب `csrf_token` من `health` عند الإقلاع.
- [ ] تنفيذ تدفق المصادقة (جلسة + OTP إن كان مفعّلاً).
- [ ] Reload `auth/me` عند فتح التطبيق.
- [ ] تنفيذ البحث → المقاعد → الحجز → الدفع → التذكرة بالتسلسل.
- [ ] جلب إعدادات الإقلاع: `app/status` + `settings/android-app`، وفحص الإصدار عبر `app/version`.
- [ ] إدارة المسافرين المحفوظين: `settings/passenger-fields` → `me/passengers` (+ CRUD `me/passengers/{id}`).
- [ ] رفع صورة الجواز عبر `documents/passport` (multipart).
- [ ] توثيق الجهاز: `app/status` → `me/devices/status` → `me/devices/trust` عند تفعيل سياسة الأجهزة.
- [ ] ضبط المنطقة الزمنية عبر `timezones` → `me/timezone`.
- [ ] إرسال تقارير الأخطاء عبر `app/error-reports`.
- [ ] إدارة الأخطاء وفق القسم 20.
- [ ] عدم تضمين أي سرّ في التطبيق.

---

## 24) المرجع الإداري: إدارة تطبيق Android من لوحة التحكم

> **تنبيه نطاق:** واجهات هذا القسم **إدارية فقط** (لوحة التحكم) وتتطلب جلسة مدير + CSRF.
> **يجب ألّا يستدعيها تطبيق العميل إطلاقًا.** وظيفتها ضبط المحتوى الذي يستهلكه التطبيق عبر الواجهات العامة في القسم 12.
> المصدر: `admin/android_app.php` + `assets/js/admin-android-app.js` + `includes/AndroidAppSettingsService.php` و`AndroidAppSectionService.php` و`AndroidAppVersionService.php` و`AndroidErrorReportService.php`.

### 24.1 صفحة الإدارة وتبويباتها

صفحة `admin/android_app.php` تعرض ستة تبويبات؛ كل تبويب يقرأ/يكتب مجموعة معيّنة في قاعدة البيانات:

| التبويب | الواجهة الإدارية | الصلاحية المطلوبة | الجدول |
|---|---|---|---|
| الهوية والإعدادات | `GET/PUT admin/android-app` | `manage_android_app` | `android_app_settings` |
| رفع صور الهوية | `POST admin/android-app/media` (multipart) | `manage_android_app` | `android_app_settings` + `uploads/android/` |
| الأقسام | `GET/POST/PUT/DELETE admin/android-app/sections` (+ `.../reorder`، `.../{id}/toggle`) | `manage_android_app` | `android_app_sections` |
| الصفحة الرئيسية | `GET/POST/PUT/DELETE admin/android-app/home-elements` (+ `.../reorder`، `.../{id}/toggle`) | `manage_android_app` | `android_app_home_elements` |
| الاتصال بالخادم | `PUT admin/android-app` + `POST admin/android-app/test-connection` | `manage_android_app` / `manage_android_connection` | `android_app_settings` |
| الإصدارات | `GET/PUT admin/android-app/versions` | `manage_app_versions` | `android_app_versions` |
| سجل الأخطاء | `GET admin/error-reports` (+ `/stats`) و`PUT admin/error-reports/{id}/status` | `manage_error_reports` | `android_app_error_reports` |

**ملاحظة أمنية:** اختبار الاتصال (`test-connection`) لا يُنفَّذ إلا على عنوان ضمن قائمة المضيفين الموثوقين
(`trusted_api_hosts`) لمنع هجمات SSRF؛ وإن كانت القائمة فارغة يُسمح بالمضيف المحلي فقط (بيئة تطوير).

### 24.1.1 رفع صور التطبيق

توجد في تبويب «الهوية والإعدادات» ثلاثة حقول للصور، ولكل حقل معاينة مربعة صغيرة وزر رفع:

| الحقل | قيمة `slot` | الاستخدام |
|---|---|---|
| `logo_path` | `logo` | شعار التطبيق داخل الواجهات |
| `splash_logo_path` | `splash_logo` | الشعار المركزي في شاشة الإقلاع |
| `splash_image_path` | `splash_image` | خلفية شاشة الإقلاع |

**طلب الرفع:**

```http
POST {API_BASE}/index.php?route=admin%2Fandroid-app%2Fmedia
Content-Type: multipart/form-data
X-CSRF-Token: <csrf-token>

slot=logo|splash_logo|splash_image
file=<image>
```

- الرفع إداري فقط ويتطلب جلسة مدير وصلاحية `manage_android_app` وCSRF صالحًا.
- الأنواع المقبولة: JPG وPNG وWEBP، والحجم الأقصى 8 ميغابايت، والأبعاد القصوى 6000×6000.
- الاستجابة الناجحة: `{ success:true, data:{ media:{ slot, path, settings:{...} }, csrf_token }`؛ قيمة `path` هي المسار الذي يجب حفظه في الحقل المطابق.
- بعد نجاح الرفع حدّث قيمة المسار في إعدادات الهوية واحفظها عبر `PUT admin/android-app` عند الحاجة.
- تطبيق Android لا يستدعي مسار الرفع الإداري؛ هو يقرأ المسارات الناتجة فقط من `GET settings/android-app`.

### 24.1.2 التحكم في صورة الصفحة الرئيسية

في تبويب «الصفحة الرئيسية» يمكن تعديل عنصر `banner` أو إضافة عنصر جديد، ثم حفظه واستبدال صورته من خلال معاينة
وزر «رفع/استبدال الصورة». صورة العنصر تُعاد للتطبيق عبر `GET settings/android-app/home` في الحقل `image_path`.

**طلب رفع صورة عنصر موجود:**

```http
POST {API_BASE}/index.php?route=admin%2Fandroid-app%2Fhome-elements%2F{element_id}%2Fmedia
Content-Type: multipart/form-data
X-CSRF-Token: <csrf-token>

file=<image>
```

- يتطلب جلسة مدير وصلاحية `manage_android_app` وCSRF صالحًا.
- الأنواع المقبولة JPG وPNG وWEBP، والحجم الأقصى 8 ميغابايت، والأبعاد القصوى 6000×6000.
- يجب حفظ العنصر أولًا إذا كان جديدًا، ثم رفع الصورة باستخدام `element_id`.
- لا تجعل التطبيق يثبت صورة الصفحة الرئيسية داخل APK؛ استخدم `image_path` القادم من الخادم مع صورة احتياطية عند الفشل.

### 24.2 خريطة: ما يضبطه المدير ← ما يقرأه التطبيق

| ما يضبطه المدير (القسم 24.1) | الواجهة العامة التي يقرأها التطبيق | الأثر في التطبيق |
|---|---|---|
| الاسم + الشعار + شعارات/صور الإقلاع + الألوان + النص التعريفي | `settings/android-app` | شاشة البداية والهوية البصرية |
| بريد/هاتف الدعم وروابط الخصوصية والشروط والمتجر | `settings/android-app` | صفحات الحساب والمساعدة وحول التطبيق |
| اللغة الافتراضية والسماح بتصفح الزائر والإشعارات وإظهار الدعم | `settings/android-app` | سلوك الواجهة والمزايا الاختيارية |
| نمط خريطة المقاعد واتجاهها وأعمدتها وتفاصيلها | `settings/android-app` | خريطة مقاعد Android مستقلة عن تصميم `choose-seats` في الموقع |
| `maintenance_mode` + `maintenance_message` | `app/status` و`settings/android-app` | شاشة/رسالة الصيانة |
| الأقسام (+ `is_visible`, `show_on_home`, `show_in_nav`, `requires_login`) | `settings/android-app/sections` | الصفحة الرئيسية وشريط التنقّل (سفلي/جانبي) |
| عناصر الرئيسية (`banner` \| `text` \| `quick_link`) | `settings/android-app/home` | بانرات/نصوص/روابط سريعة |
| الإصدارات (`latest_version`, `min_supported_version`, `update_type`, `update_url`, `update_message`) | `app/version` | حوار/شاشة التحديث |
| مراجعة الأخطاء وحالتها | التطبيق **يرسل** عبر `app/error-reports`؛ والمدير يراجعها في اللوحة | — |

**قاعدة مهمة:** يظهر القسم/العنصر للتطبيق فقط عند `is_visible = 1`؛ وبقية الأعلام تتحكم في مكان العرض
(الرئيسية / شريط التنقّل / طلب تسجيل الدخول).

### 24.3 جداول قاعدة البيانات (من المخطط الفعلي)

**`android_app_settings`** (صف واحد `id = 1`):
`app_name, logo_path, splash_logo_path, splash_image_path, primary_color, secondary_color, background_color,
intro_text, support_email, support_phone, privacy_url, terms_url, play_store_url, default_language,
allow_guest_browsing, push_notifications_enabled, show_support_contact, api_url_development, api_url_staging,
seat_map_style, seat_map_template, seat_map_orientation, seat_map_show_legend, seat_map_show_prices, seat_map_show_gender,
seat_map_show_vehicle_shell, seat_map_max_columns, seat_numbering_visible, seat_numbering_format, seat_numbering_prefix,
seat_numbering_start, seat_numbering_order, seat_numbering_show_row_label,
api_url_production, api_version, connect_timeout_seconds, response_timeout_seconds, maintenance_mode, maintenance_message, last_connection_test_at,
last_connection_test_status, trusted_api_hosts (JSON), updated_by, updated_at`.

**`android_app_sections`**:
`id, section_key (UNIQUE), title_ar, title_en, description_ar, description_en, icon, image_path, is_visible,
show_on_home, show_in_nav, requires_login, sort_order, created_at, updated_at`.

**`android_app_home_elements`**:
`id, element_type ENUM('banner','text','quick_link'), title_ar, title_en, body_ar, body_en, image_path,
link_url, link_target, is_visible, sort_order, created_at, updated_at`.

**`android_app_versions`** (صف واحد `id = 1`):
`id, latest_version, min_supported_version, update_type ENUM('none','optional','forced'), update_message,
update_url, updated_by, updated_at`.

**`android_app_error_reports`**:
`id, user_id (NULL = زائر مجهول), occurred_at, device_type, device_model, os_version, app_version, screen,
operation, error_code, message, details_json (يُنقّى من الأسرار على الخادم), status ENUM('new','reviewing','fixed','unreproducible'),
reviewed_by, reviewed_at, created_at`.

### 24.4 نتائج التحقق الفعلي (2026-12-19)

- **حاجز الأمان:** طلب `admin/android_app.php` بلا جلسة → **302** إلى `login.php?return=admin%2Fandroid_app.php` (سلوك سليم).
- **الصلاحيات موجودة في قاعدة البيانات** (وحدة `android`): `manage_android_app`, `manage_android_connection`,
  `manage_app_versions`, `manage_error_reports` (إضافةً إلى `manage_settings`).
- **الجداول موجودة وتحتوي بيانات مبدئية:**
  - `android_app_settings`: صف واحد (`app_name = رِحلة`, `api_version = v1`, `maintenance_mode = 0`).
  - `android_app_sections`: 8 صفوف (`home, trips, bookings, tickets, saved_passengers, profile, support, about`).
  - `android_app_home_elements`: 3 صفوف (بنر ترحيبي + رابطا «اتصل بنا» و«الأسئلة الشائعة»).
  - `android_app_versions`: صف واحد (`1.0.0 / 1.0.0 / none`).
  - `android_app_error_reports`: صف واحد (تجريبي).
- **إعدادات خريطة المقاعد:** أضيفت أعمدة `seat_map_*` إلى `android_app_settings` بقيم افتراضية آمنة للهاتف
  (`compact`, `portrait`, 4 أعمدة، ومفتاح الألوان والأسعار وتصنيف الجنس مفعّل، وإطار الحافلة مخفي).

**الخلاصة:** النظام الإداري لإدارة تطبيق Android متكامل (صفحة + واجهات + صلاحيات + جداول + بيانات مبدئية) ويعمل ضمن حاجز الأمان.
أي تغيير يجريه المدير هنا ينعكس مباشرةً على ما يقرأه التطبيق من الواجهات العامة في **القسم 12**.

---

> **حالة التوثيق:** تم استخراج هذه الواجهات من فحص فعلي للموجّه `api/v1/index.php` وخدمات
> `includes/*` (بما فيها واجهات الإعدادات العامة والمسافرين المحفوظين والأجهزة الموثوقة ووثيقة الجواز
> والمنطقة الزمنية في الأقسام 12–16). الواجهات الخارجية عن نطاق العملاء (admin/agent/company/CMS إدارة)
> مستثناة بحسب المطلوب، باستثناء **القسم 24** الذي يوثّق الجانب الإداري لإدارة تطبيق Android من لوحة التحكم
> (مرجعيًا فقط — لا يستدعيه التطبيق)، وليست كل مسارات النظام موثّقة هنا.
