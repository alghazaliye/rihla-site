# قائمة واجهات API الخاصة بتطبيق العملاء (`api/v1/index.php`)

المصدر الفعلي: `api/v1/index.php` مقارنةً مع `app/src/main/java/com/example/data/remote/RihlaApiService.kt`.
(لا يستخدم تطبيق Android أي مسارات `admin/*` أو `payments/webhook/moyasar`.)

## 1. الصحة والإعدادات العامة (بلا مصادقة)

| الوظيفة | Method | المسار | حالة الفحص الحي | شاشة Android |
| --- | --- | --- | --- | --- |
| فحص الخدمة + CSRF | GET | `health` | 200 OK | Splash / الاتصال |
| حالة الصيانة وسياسة الأجهزة | GET | `app/status` | 200 OK | Splash / Maintenance |
| فحص الإصدار | GET | `app/version?current=` | 200 OK | Splash / Update dialog |
| إرسال تقرير خطأ | POST | `app/error-reports` | لم يُرسل حيًا (كتابة) | ErrorReportQueueManager |
| إعدادات التطبيق | GET | `settings/android-app` | 200 OK (مجموعة أقدم) | Theme / Branding / Splash |
| أقسام التطبيق | GET | `settings/android-app/sections` | 200 OK | Navigation / Drawer |
| عناصر الرئيسية | GET | `settings/android-app/home` | 200 OK | HomeSearchScreen |
| إعدادات الموقع | GET | `site-settings` | 200 OK (`tagline_ar` تالف) | Auth / PasswordPolicy |
| إعدادات التسجيل | GET | `settings/registration` | 200 OK | RegisterScreen |
| حقول المسافرين | GET | `settings/passenger-fields` | 200 OK | Passengers / SavedPassengers |
| أنواع التأشيرات | GET | `settings/visa-types` | 200 OK | PassengersScreen |
| قواعد الجواز | GET | `settings/passport-rules` | 200 OK | PassengersScreen |
| قالب التذكرة | GET | `settings/ticket-template` | 200 OK | TicketsScreens |
| المناطق الزمنية | GET | `timezones` | 200 OK | SettingsScreen |
| سياق اللغة | GET | `language/context` | 200 OK | RihlaAppViewModel |
| تغيير اللغة | POST | `language/set` | غير مختبر حيًا | SettingsScreen |
| إعداد العرض العام | GET | `trip-display-public` | 200 OK | TripResultsScreen |
| قنوات الدفع | GET | `payment-options` | 200 OK | BookingReviewPaymentScreen |

## 2. المصادقة والحساب والـ OTP

| الوظيفة | Method | المسار | الحماية | ملاحظات |
| --- | --- | --- | --- | --- |
| قنوات OTP | GET | `auth/otp/channels` | عامة | حيًا: `enabled: 0` |
| طلب OTP دخول / تسجيل / استعادة | POST | `auth/otp/{login,registration,password-reset}/request` | CSRF | لم يُختبر بالكتابة الحية |
| إعادة إرسال / تحقق / حالة OTP | POST/GET | `auth/otp/resend`, `auth/otp/verify`, `auth/otp/status` | CSRF / عامة | — |
| إعادة تعيين كلمة المرور | POST | `auth/password/reset` | CSRF | — |
| إنشاء حساب | POST | `auth/register` | CSRF | حيًا بدون CSRF: `403` |
| تسجيل الدخول | POST | `auth/login` | CSRF | حيًا بدون CSRF: `403` |
| إصدار رمز Bearer | POST | `auth/token` | CSRF + جلسة | حيًا بدون CSRF: `403` |
| تجديد الجلسة | POST | `auth/refresh` | **تم الإصلاح:** `assertCsrfOrBearer` + جلسة | — |
| تسجيل الخروج | POST | `auth/logout` | **تم الإصلاح:** `assertCsrfOrBearer` + إبطال `api_tokens` | — |
| بياناتي | GET | `auth/me` | جلسة/Bearer | حيًا دون جلسة: `401` |
| تحديث حسابي | PUT | `auth/me` | **تم الإصلاح:** `assertCsrfOrBearer` + جلسة | — |
| صورة الملف الشخصي | POST | `auth/me/profile-image` | **تم الإصلاح:** `assertCsrfOrBearer` + جلسة | Multipart (`file`, ≤2MB) |
| ملف المسافر للعميل | GET/PUT | `auth/me/customer-profile` | `assertCsrfOrBearer` + جلسة | حيًا GET: `401` |
| طلب توثيق البريد/الهاتف | POST | `auth/me/verification/request` | **تم الإصلاح:** `assertCsrfOrBearer` + جلسة | — |
| الجلسات والنشاط | GET/POST | `auth/me/sessions`, `.../revoke`, `.../revoke-others`, `auth/me/activity` | **تم الإصلاح:** `assertCsrfOrBearer` + جلسة | حيًا GET: `401` |

## 3. المراجع والرحلات والمقاعد

| الوظيفة | Method | المسار | الفحص الحي |
| --- | --- | --- | --- |
| الدول / العملات / الشركات / المسارات | GET | `countries`, `currencies`, `companies`, `routes`, `routes/{id}` | 200 OK |
| المدن | GET | `cities?country_id=` | 200 OK |
| المحطات | GET | `stations?city_id=` | 200 OK (422 بدون `city_id`) |
| الرحلات القادمة | GET | `trips/upcoming?limit=` | 200 OK |
| البحث عن رحلات | GET | `trips/search?origin_city_id=&destination_city_id=&date=&bus_type=` | 200 OK |
| تفاصيل رحلة | GET | `trips/{id}` | 200 OK (**تم تقليص الحقول الداخلية في PHP المحلي**) |
| مخطط المقاعد | GET | `trips/{id}/seats?segment_id=` | 200 OK مع `segment_id` / 422 بدونه |

## 4. الحجوزات والدفع والتذاكر والمحتوى

| الوظيفة | Method | المسار | الحماية |
| --- | --- | --- | --- |
| إنشاء حجز | POST | `bookings` | `assertCsrfOrBearer` + جلسة |
| قائمة/تفاصيل الحجوزات | GET | `bookings`, `bookings/{id}` | جلسة (حيًا: `401`) |
| إلغاء حجز | POST | `bookings/{id}/cancel` | `assertCsrfOrBearer` + جلسة |
| رفع إيصال تحويل | POST | `bookings/{id}/receipt` | `assertCsrfOrBearer` + جلسة (Multipart ≤5MB) |
| تقييم رحلة | POST | `bookings/{id}/review` | `assertCsrfOrBearer` + جلسة |
| دفع إلكتروني مستضاف | POST/GET | `bookings/{id}/payments/hosted`, `payments/attempts/{id}`, `payments/return` | `assertCsrfOrBearer` + جلسة |
| سياسة الرسوم | GET | `fee-policy` | جلسة (حيًا: `401`) |
| طلبات تعديل/إلغاء الحجز | GET/POST | `booking-requests`, `booking-requests/{id}` | `assertCsrfOrBearer` + جلسة |
| التذاكر | GET | `tickets`, `tickets/{id}`, `tickets/verify/{qr_token}` | جلسة (عدا `verify` عامة برمز 64 hex) |
| الإشعارات | GET/PUT | `notifications`, `notifications/{id}/read` | `assertCsrfOrBearer` + جلسة |
| المسافرون المحفوظون | GET/POST/PUT/DELETE | `me/passengers`, `me/passengers/{id}` | `assertCsrfOrBearer` + جلسة |
| رفع صورة الجواز | POST | `documents/passport` | `assertCsrfOrBearer` + جلسة |
| الأجهزة الموثوقة | GET/POST | `me/devices`, `me/devices/{status,trust,untrust}` | `assertCsrfOrBearer` + جلسة |
| المنطقة الزمنية للمستخدم | GET/PUT | `me/timezone` | `assertCsrfOrBearer` + جلسة |
| صفحات CMS والتواصل | GET/POST | `cms/pages`, `cms/pages/{slug}`, `cms/menus`, `cms/contact-branches`, `cms/settings`, `contact-channels`, `contact-messages` | عامة (`contact-messages` مع CSRF) |
