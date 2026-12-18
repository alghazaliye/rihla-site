# دليل تنفيذ الربط مع تطبيق Android — منصة رِحلة (RIHLA)

> هذا الملف موجّه لمطوّر تطبيق Android (Google Antigravity Studio).
> كل ما في هذا التوثيق مبنيّ على الكود الفعلي المنفَّذ في مشروع `rihla-site` وعلى استجابات حقيقية تم اختبارها.
> **لا يوجد في هذا التوثيق أي مسار غير منفَّذ.**

---

## 1. نظرة عامة على الخادم

- التقنية: PHP 8.2 + MySQL/MariaDB (XAMPP).
- نقطة الدخول الواحدة لواجهات API: `api/v1/index.php` والتوجيه عبر بارامتر `route`.
- جميع الاستجابات بصيغة JSON.
- لا تتعامل الواجهات مع قاعدة البيانات مباشرة؛ كل التحقق يقع في الخادم.

### عنوان الـ API الأساسي (Base URL)

| البيئة | عنوان API الأساسي |
| --- | --- |
| التطوير المحلي (Apache/XAMPP) | `http://localhost:8081/rihla-site/api/v1` |
| الإنتاج | يُحدَّد من لوحة الإدارة (تبويب «إعدادات الاتصال بالخادم») ويجب أن يكون HTTPS |

طرق استدعاء المسار (كلتاهما مدعومة):

```http
GET  {base}/index.php?route=settings/registration
GET  {base}/settings/registration          ← بفضل إعادة كتابة الروابط في .htaccess
```

> ملاحظة مهمة: في بيئة الإنتاج يجب استخدام HTTPS. عنوان Tailscale المحلي هو عنوان تطوير فقط، **وليس** عنواناً عاماً صالحاً للإنتاج.

---

## 2. غلاف الاستجابة (Response Envelope)

**نجاح:**

```json
{ "success": true, "message": "تم جلب إعدادات التسجيل.", "data": { } }
```

**خطأ:**

```json
{ "success": false, "message": "الرسالة بالعربية.", "error_code": "VALIDATION_ERROR", "details": [] }
```

حقول الخطأ: `message` (نص عربي جاهز للعرض)، `error_code` (ثابت برمجي)، `details` (تفاصيل اختيارية).

### رموز HTTP والأخطاء المتوقعة

| رمز HTTP | error_code | المعنى |
| --- | --- | --- |
| 400 | `INVALID_JSON` | JSON غير صالح |
| 401 | `UNAUTHORIZED` / `AUTH_REQUIRED` | يلزم تسجيل الدخول |
| 403 | `FORBIDDEN` | لا توجد صلاحية |
| 403 | `CSRF_VALIDATION_FAILED` | انتهت حماية CSRF |
| 404 | `NOT_FOUND` | المسار أو العنصر غير موجود |
| 409 | `DUPLICATE_ENTRY` | قيمة مكرّرة (فريدة) |
| 409 | `DEPENDENCY_EXISTS` | توجد سجلات مرتبطة تمنع الحذف |
| 409 | `DATA_INTEGRITY_VIOLATION` | تعارض مع قيود قاعدة البيانات |
| 415 | `VALIDATION_ERROR` | نوع البيانات غير مدعوم (يجب JSON) |
| 422 | `VALIDATION_ERROR` | بيانات مُدخلة غير صالحة |
| 422 | `HOST_NOT_TRUSTED` | عنوان الخادم خارج القائمة الموثوقة |
| 500 | `DATABASE_ERROR` / `SERVER_ERROR` / `INTERNAL_SERVER_ERROR` | خطأ خادم |

---

## 3. نموذج المصادقة (Auth) — مهم جداً

النظام يدعم **طريقتين** للمصادقة، ومصدر الحقيقة للجلسة هو الخادم:

### أ) جلسة الويب (Cookie + CSRF)

- تُنشأ عند `auth/login` أو `auth/register` وتُعاد معها `csrf_token` في `data`.
- المشرف (لوحة الإدارة) والموقع يعتمدان عليها.
- الطلبات المُعدِّلة تتطلب ترويسة `X-CSRF-Token` مساوية لـ `csrf_token`.

### ب) رمز Bearer (لتطبيق Android)

- يُصدَر عبر `POST auth/token` (يتطلب جلسة ويب + CSRF مرة واحدة).
- يُستخدم في الترويسة: `Authorization: Bearer <token>`.
- مدة الصلاحية 30 يوماً، ويُخزَّن مُجزَّأً (SHA-256) في جدول `api_tokens`.
- عند استخدام Bearer **بدون** جلسة كوكي، تُعفى الواجهات التي تستدعي `assertCsrfOrBearer` من CSRF (لأن هجمات CSRF تعتمد على إرسال الكوكي تلقائياً). أما واجهات الإدارة التي تستدعي `assertCsrf` فتبقى بحاجة لجلسة + CSRF.

> عملياً: واجهات العميل (`me/*`, `documents/*`, `app/*`) تعمل بالـ Bearer وحده. واجهات كتابة الإدارة تحتاج جلسة ويب + CSRF. واجهات قراءة الإدارة (GET) تعمل بالـ Bearer إذا كان التابع لرمز Bearer يملك الصلاحية.

### معرّف الجهاز (Device Identifier)

- يولّد التطبيق قيمة عشوائية قوية مرة واحدة ويخزّنها بشكل آمن (UUID أو ما شابه).
- يرسلها في كل طلب عبر ترويسة `X-Device-Id` (أو كوكي `rihla_device_id`).
- يقبل الخادم القيم المطابقة للنمط `[A-Za-z0-9._:-]` حتى 128 حرفاً، ثم يحسب `hash('sha256', token)` لتخزين `device_identifier` (64 خانة سداسية عشرية).

---

## 4. مسار تسجيل الدخول مع OTP للأجهزة

1. التطبيق يولّد `device_identifier` ويخزّنه محلياً.
2. `GET auth/otp/channels?email=&phone=` لمعرفة القنوات المتاحة والإعدادات.
3. `POST auth/login` بالبيانات {identifier/email/phone, password}. إذا كان الجهاز جديداً و OTP مُفعّلاً:
   - قد يُعاد `202` مع طلب OTP، أو
   - قد يُعاد مؤشر `{"otp_required": true, "otp_reason": "new_device", "user_id": N}`.
4. `POST auth/otp/login/request` → يُعاد `challenge_id`.
5. `POST auth/otp/verify` بـ {challenge_id, code} → يُعاد المستخدم + `csrf_token`.
6. `POST me/devices/trust` بـ {device_identifier} → يُعاد `trust_token` (خزّنه بأمان).
7. من الآن، التسجيل من نفس الجهاز الموثوق لا يطلب OTP حتى انتهاء الثقة أو وقوع حدث أمني.

> التفاصيل الكاملة في [ANDROID_TRUSTED_DEVICES_API.md](./ANDROID_TRUSTED_DEVICES_API.md).

---

## 5. دليل مسارات API المنفَّذة (فهرس)

### أ) إعدادات عامة (بلا مصادقة) — يستهلكها الموقع والتطبيق

| الوظيفة | Method | المسار |
| --- | --- | --- |
| إعدادات التسجيل | GET | `settings/registration` |
| تعريفات حقول المسافرين | GET | `settings/passenger-fields?channel=app&nationality_code=&visa_type_id=` |
| أنواع التأشيرات | GET | `settings/visa-types` |
| قواعد رقم الجواز | GET | `settings/passport-rules` |
| قالب التذكرة | GET | `settings/ticket-template?channel=app\|site` |
| إعدادات تطبيق Android | GET | `settings/android-app` |
| أقسام التطبيق | GET | `settings/android-app/sections` |
| عناصر الصفحة الرئيسية | GET | `settings/android-app/home` |
| حالة التطبيق/الصيانة | GET | `app/status` |
| فحص الإصدار | GET | `app/version?current=1.0.0` |
| المناطق الزمنية | GET | `timezones` |
| إرسال تقرير خطأ | POST | `app/error-reports` |
| قنوات OTP | GET | `auth/otp/channels` |

### ب) مصادقة/OTP

`auth/otp/registration/request`, `auth/otp/login/request`, `auth/otp/password-reset/request`, `auth/otp/verify`, `auth/otp/resend`, `auth/otp/status`, `auth/password/reset`, `auth/register`, `auth/login`, `auth/logout`, `auth/me` (GET/PUT), `auth/me/verification/request`, `auth/token`, `auth/refresh`.

### ج) حساب العميل

`auth/me/sessions`, `auth/me/sessions/{id}/revoke`, `auth/me/sessions/revoke-others`, `auth/me/activity`, `auth/me/customer-profile` (GET/PUT), `auth/me/profile-image` (POST multipart).

### د) الأجهزة الموثوقة (العميل)

`me/devices`, `me/devices/status`, `me/devices/trust`, `me/devices/untrust`.

### هـ) المسافرون المحفوظون والوثائق

`me/passengers` (GET/POST), `me/passengers/{id}` (GET/PUT/DELETE), `documents/passport` (POST multipart).

### و) المنطقة الزمنية

`me/timezone` (GET/PUT).

راجع الملفات المتخصصة لكل مجموعة:

- [ANDROID_DYNAMIC_FORMS_API.md](./ANDROID_DYNAMIC_FORMS_API.md)
- [ANDROID_TRUSTED_DEVICES_API.md](./ANDROID_TRUSTED_DEVICES_API.md)
- [ANDROID_SESSION_MANAGEMENT_API.md](./ANDROID_SESSION_MANAGEMENT_API.md)
- [ANDROID_PASSENGER_PROFILES_API.md](./ANDROID_PASSENGER_PROFILES_API.md)
- [ANDROID_APP_SETTINGS_API.md](./ANDROID_APP_SETTINGS_API.md)
- [ANDROID_ERROR_REPORTING_API.md](./ANDROID_ERROR_REPORTING_API.md)
- [ANDROID_TIMEZONE_API.md](./ANDROID_TIMEZONE_API.md)
- [ANDROID_ADMIN_CONTROL_GUIDE.md](./ANDROID_ADMIN_CONTROL_GUIDE.md)
- [ANDROID_INTEGRATION_EXAMPLES.md](./ANDROID_INTEGRATION_EXAMPLES.md)

---

## 6. عنوان التطوير المحلي والوصول من المحاكي/الهاتف

| الحالة | العنوان المطلوب |
| --- | --- |
| محاكي Android (AVD) على نفس الجهاز | `http://10.0.2.2:8081/rihla-site/api/v1` (10.0.2.2 = المضيف من داخل المحاكي) |
| هاتف حقيقي على نفس شبكة Wi‑Fi | `http://<IP-الجهاز-المضيف>:8081/rihla-site/api/v1` (اعرف IP بنداء `ipconfig`) |
| المتصفح/الموقع على نفس الجهاز | `http://localhost:8081/rihla-site/api/v1` |

- للسماح بالاتصال النصي غير المشفّر في التطوير، استخدم `network_security_config` (المضيف في التطوير فقط).
- في الإنتاج: HTTPS فقط، وعنوان نطاق رسمي، مع إضافة المضيف إلى القائمة الموثوقة عبر لوحة الإدارة قبل اعتماده.
- **لا تعتبر عنوان Tailscale عنواناً عاماً للإنتاج.**

---

## 7. أثر استدعاءات القراءة على قاعدة البيانات

- جميع مسارات `settings/*` و`app/status` و`app/version` و`timezones` هي **قراءة فقط** (SELECT) ولا تغيّر أي بيانات.
- `app/error-reports` يضيف صفاً في `android_app_error_reports` (بعد تنقية الحقول الحساسة).
- راجع كل ملف متخصص لتفاصيل الأثر على قاعدة البيانات لكل عملية كتابة.
