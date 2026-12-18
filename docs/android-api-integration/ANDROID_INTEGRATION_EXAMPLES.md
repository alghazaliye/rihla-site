# أمثلة تكامل عملية (Integration Examples)

> أمثلة قابلة للنسخ مبنية على المسارات المنفَّذة فعلياً في `api/v1/index.php`.
> جميع الأمثلة تفترض عنوان الأساس: `http://10.0.2.2:8081/rihla-site/api/v1` (محاكي) أو عنوان HTTPS في الإنتاج.

---

## 0. إعدادات عامة على التطبيق

```kotlin
val BASE_URL = "http://10.0.2.2:8081/rihla-site/api/v1"   // محاكي فقط
// الإنتاج: "https://<نطاق رسمي>/api/v1"
val DEVICE_ID = "d7f3a1c9-…"   // يخزَّن محلياً بشكل آمن مرة واحدة
```

كل الطلبات بعد تسجيل الدخول تُرسل الترويسات:

```http
Content-Type: application/json
Accept: application/json
X-Device-Id: <DEVICE_ID>
Authorization: Bearer <token>
```

> المسارات العامة (settings/*, app/status, app/version, timezones, auth/otp/channels) **لا تحتاج** المصادقة.

---

## 1. عند تشغيل التطبيق

### 1.1 فحص الصيانة والإصدار

```http
GET {BASE}/app/status
GET {BASE}/app/version?current=1.0.3
```

إذا كان `data.maintenance_mode == true` اعرض `maintenance_message` وأوقف الاستخدام.
إذا كان `data.version.force_update == true` امنع الاستخدام حتى التحديث.

### 1.2 جلب الإعدادات العامة

```http
GET {BASE}/settings/android-app
GET {BASE}/settings/registration
GET {BASE}/settings/visa-types
GET {BASE}/settings/passenger-fields?channel=app&nationality_code=SA
GET {BASE}/settings/ticket-template?channel=app
GET {BASE}/timezones
```

---

## 2. تسجيل الدخول مع OTP لجهاز جديد

### 2.1 معرفة القنوات المتاحة

```http
GET {BASE}/auth/otp/channels?email=user@example.com&phone=966500000000
```

### 2.2 محاولة تسجيل الدخول

```http
POST {BASE}/auth/login
X-CSRF-Token: <csrf>   ← مطلوب لأول طلب فقط عند وجود جلسة

{ "identifier": "user@example.com", "password": "…", "otp_mode": true }
```

**الحالة أ — الجهاز موثوق:**

```json
{ "success": true, "message": "تم تسجيل الدخول بنجاح.", "data": { "user": { "id": 29 }, "csrf_token": "…" } }
```

**الحالة ب — جهاز جديد:**

```json
{
  "success": false,
  "message": "تم تجهيز طلب الدخول وإرسال رمز التحقق.",
  "error_code": "OTP_REQUIRED", "details": { }
}
```

أو يُعاد `202` مع بيانات الـ OTP. كذلك قد يظهر في المستخدم:

```json
{ "otp_required": true, "otp_reason": "new_device", "user_id": 29 }
```

### 2.3 طلب رمز الدخول ثم التحقق

```http
POST {BASE}/auth/otp/login/request
{ "identifier": "user@example.com" }
→ { "challenge_id": "…" }

POST {BASE}/auth/otp/verify
{ "challenge_id": "…", "code": "123456" }
→ { "success": true, "data": { "user": {…}, "csrf_token": "…" } }
```

### 2.4 توثيق الجهاز بعد نجاح OTP

```http
POST {BASE}/me/devices/trust
Authorization: Bearer <token>   (أو جلسة + CSRF)
{ "device_identifier": "<DEVICE_ID>", "device_name": "Pixel 8", "platform": "android", "operating_system": "Android 15" }
→ { "data": { "device": { "device_identifier": "…", "trust_token": "…", "trust_expires_at": "…" } } }
```

خزّن `trust_token` بأمان. من الآن لا يُطلب OTP من هذا الجهاز حتى انتهاء الثقة أو وقوع حدث أمني.

### 2.5 فحص حالة الجهاز قبل الدخول لاحقاً

```http
POST {BASE}/me/devices/status
{ "device_identifier": "<DEVICE_ID>" }
→ data.status.requires_otp == false  ⇒ يمكن الدخول مباشرة
```

---

## 3. إصدار رمز Bearer دائم (بعد تسجيل دخول بجلسة)

```http
POST {BASE}/auth/token
X-CSRF-Token: <csrf>
{ "name": "جهاز Pixel 8" }
→ { "data": { "token": "rihla_…", "expires_at": "2027-01-15 10:00:00" } }
```

هذا الرمز صالح 30 يوماً ويُستخدم كـ `Authorization: Bearer`.

---

## 4. حفظ مسافر والوثيقة

### 4.1 حفظ مسافر

```http
POST {BASE}/me/passengers
Authorization: Bearer <token>

{
  "full_name_ar": "أحمد محمد",
  "gender": "male",
  "nationality": "SA",
  "nationality_country_id": 1,
  "phone_country_code": "966",
  "phone": "500000000",
  "birth_date": "1990-01-01",
  "birth_place": "الرياض",
  "passport_number": "AB123456YZ",
  "passport_issue_date": "2020-05-01",
  "passport_issue_place": "الرياض",
  "visa_type_id": 1,
  "consent_save": true
}
→ 201 { "data": { "passenger": { "id": 6, "passport_number_masked": "AB••••••YZ", "has_passport_image": false } } }
```

عند الخطأ:

```json
{ "success": false, "message": "تحقق من بيانات المسافر المطلوبة.", "error_code": "VALIDATION_ERROR",
  "details": { "fields": { "passport_number": "رقم الجواز غير مطابق لقواعد الجنسية المختارة." } } }
```

### 4.2 رفع صورة الجواز (multipart)

```http
POST {BASE}/documents/passport
Authorization: Bearer <token>
Content-Type: multipart/form-data

file=<صورة>  passenger_id=6
→ 201 { "data": { "document": { "path": "uploads/documents/doc_…jpg", "mime_type": "image/jpeg", "size": 184320 } } }
```

الحدود: 5MB؛ الأنواع: jpg/png/webp/pdf فقط.

---

## 5. إرسال تقرير خطأ

```http
POST {BASE}/app/error-reports
(مصادقة اختيارية)

{
  "message": "تعذّر تحميل قائمة الرحلات.",
  "app_version": "1.0.3",
  "screen": "HomeScreen",
  "operation": "loadTrips",
  "error_code": "NETWORK_TIMEOUT",
  "details": { "endpoint": "trips/search", "token": "…" }
}
→ 201 { "data": { "report": { "id": 41, "status": "new", "received_at": "2026-12-16T02:00:00+00:00" } } }
```

> أي مفتاح في `details` يحتوي `token/password/code/otp/passport_number/...` يُستبدل بـ `[محجوب]` تلقائياً في الخادم.

---

## 6. إدارة الجلسات

```http
GET  {BASE}/auth/me/sessions            → قائمة جلسات الحساب
POST {BASE}/auth/me/sessions/{id}/revoke
POST {BASE}/auth/me/sessions/revoke-others
GET  {BASE}/auth/me/activity            → سجل النشاط
```

> إنهاء الجلسات يتطلب CSRF (جلسة كوكي)، لا يكفي Bearer.

---

## 7. المنطقة الزمنية

```http
GET {BASE}/timezones                     → كل المناطق المتاحة
GET {BASE}/me/timezone                   → منطقة الحساب الحالية
PUT {BASE}/me/timezone  { "timezone": "Asia/Shanghai" }
```

---

## 8. مثال مناولة أخطاء موحّدة (Kotlin/HTTP)

```kotlin
suspend fun apiCall(request: Request): Result<JSONObject> {
    return try {
        val response = client.newCall(request).execute()
        val body = JSONObject(response.body?.string() ?: "{}")
        if (body.optBoolean("success")) {
            Result.success(body.optJSONObject("data") ?: JSONObject())
        } else {
            // body.message عربي جاهز للعرض، وerror_code ثابت برمجي
            Result.failure(ApiException(body.optString("message"), body.optString("error_code"), response.code))
        }
    } catch (e: IOException) {
        Result.failure(e)   // فشل شبكة
    }
}
```

**قواعد عامة:**

- اقرأ `message` لعرضه للمستخدم مباشرة (عربي).
- اعتمد على `error_code` للفرع البرمجي (مثل `UNAUTHORIZED` → إعادة تسجيل الدخول، `OTP_REQUIRED` → شاشة OTP).
- لا تفترض نجاح الطلب من رمز HTTP فقط؛ افحص `success`.

---

## 9. رموز الأخطاء الشائعة التي ستصادفها

| error_code | HTTP | الإجراء في التطبيق |
| --- | --- | --- |
| `UNAUTHORIZED` / `AUTH_REQUIRED` | 401 | مسح الرمز وإعادة تسجيل الدخول |
| `FORBIDDEN` | 403 | رسالة «لا تملك صلاحية» |
| `VALIDATION_ERROR` | 422 | عرض `details.fields` بجانب الحقول |
| `DUPLICATE_ENTRY` | 409 | رسالة تكرار القيمة |
| `NOT_FOUND` | 404 | العنصر غير موجود |
| `HOST_NOT_TRUSTED` | 422 | خطأ إعداد إداري |
| `CSRF_VALIDATION_FAILED` | 403 | إعادة الحصول على `csrf_token` |
| `INTERNAL_SERVER_ERROR` | 500 | رسالة خطأ مؤقت + إرسال تقرير خطأ |
