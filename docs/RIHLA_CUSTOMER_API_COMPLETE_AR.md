# دليل ربط تطبيق Android بمنصة رِحلة — واجهات العملاء (API الكاملة)

> مستند واحد شامل لكل واجهات API التي تخدم **العملاء** في منصة رِحلة، مع المفاتيح والحقول
> وأمثلة الطلب/الاستجابة وآلية المصادقة.
> مستخرج مباشرة من كود المشروع الفعلي (الموجّه `api/v1/index.php` وخدمات `includes/*`).
> **تاريخ الإعداد:** 2026-12-13

---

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

## 12) جدول ربط الشاشات بواجهات API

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

---

## 13) ربط الواجهات بجداول قاعدة البيانات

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

**حالات الحجز (`bookings.status`):** `pending`, `confirmed`, `cancelled`, `rejected`, `expired`, `completed`.
**حالات الدفع (`bookings.payment_status`):** `pending`, `paid`, `refunded`.
**حالات محاولة الدفع (`payment_attempts.state`):** `created`, `initiated`, `processing`, `paid`, `failed`, `expired`, `refunded`.
**قنوات الدفع (`payment_channel`):** `agent`, `company`, `bank_transfer`, `gateway`.

---

## 14) إعداد الاتصال في تطبيق Android (Kotlin/Retrofit)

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

## 15) حالات الخطأ والتعامل معها في التطبيق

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

## 16) الأمان والمفاتيح (ما يجب أن يبقى في الخادم)

- **لا تُضمّن في تطبيق Android أي مفتاح سرّي.** القيم التالية تبقى في الخادم فقط:
  - بيانات قاعدة البيانات (`config/config.php`).
  - مفتاح بوابة الدفع السرّي (`payment_gateway_settings.secret_ciphertext`) و`webhook_secret_ciphertext`.
  - مفاتيح مزوّدي OTP (`otp_providers`).
  - `otp_encryption_key` و`session_name` في الإعدادات.
- **المفتاح العام المسموح للعميل:** `public_key` الخاص بمزوّد الدفع (يظهر عبر `payment-options` → `gateway.providers[].public_key`).
- webhook الدفع (`payments/webhook/moyasar`) للخادم فقط، ويُتحقق عبر ترويسات سرّية.

---

## 17) القيود والملاحظات (غير مؤكدة/مهمة)

1. **CSRF مرتبط بالجلسة:** التطبيق الذي يعتمد على `Bearer` وحده سيفشل في طلبات التغيير؛ الحلّ حفظ كوكيز الجلسة.
2. **`auth/register` و`auth/login`** قد تُعيدان **202** (تحدّي OTP) بدل الاستجابة المباشرة — يجب معالجة الحالتين.
3. **`tickets`** يتطلب هوية (عميل/وكيل/شركة) مناسبة وإلا `403`.
4. **اسم كوكي الجلسة** يأتي من `config` (`session_name`)؛ تأكّد من قيمته الفعلية في بيئتك.
5. **`booking-requests`** موجّهة أساساً للوكلاء/الشركات حسب تعليق الموجّه.
6. **الحالة `completed`** للحجز تُضبط خارج هاتين الخدمتين (مهمة مجدولة/خدمة أخرى) — غير مؤكد مكانها.
7. **لا توجد ترويسات CORS** — لا يؤثر على تطبيق أصلي.
8. **الخادم على HTTP** حالياً؛ يجب HTTPS في الإنتاج.
9. مسار حذف/إبطال رمز API (`api_tokens.revoked_at`) غير متاح عبر مسار عميل ظاهر — يُدار من الخادم.

---

## 18) قائمة تحقق سريعة لمطوّر Android

- [ ] ضبط `BASE_URL = http://100.88.166.4:8081/rihla-site/api/v1/`.
- [ ] Cookie Jar + Interceptor لـ `X-CSRF-Token` و`Accept`.
- [ ] جلب `csrf_token` من `health` عند الإقلاع.
- [ ] تنفيذ تدفق المصادقة (جلسة + OTP إن كان مفعّلاً).
- [ ] Reload `auth/me` عند فتح التطبيق.
- [ ] تنفيذ البحث → المقاعد → الحجز → الدفع → التذكرة بالتسلسل.
- [ ] إدارة الأخطاء وفق القسم 15.
- [ ] عدم تضمين أي سرّ في التطبيق.

---

> **حالة التوثيق:** تم استخراج هذه الواجهات من فحص فعلي للموجّه `api/v1/index.php` وخدمات
> `includes/*`. الواجهات الخارجية عن نطاق العملاء (admin/agent/company/CMS إدارة) مستثناة
> بحسب المطلوب، وليست كل مسارات النظام موثّقة هنا.
