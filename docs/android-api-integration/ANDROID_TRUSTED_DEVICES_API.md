# الأجهزة الموثوقة (Trusted Devices)

> مستخرج من `includes/TrustedDeviceService.php` ومسارات `me/devices*` و`admin/trusted-devices*` في `api/v1/index.php`.

---

## 1. المفاهيم

- **معرّف الجهاز (`device_identifier`)**: قيمة عشوائية قوية يولّدها التطبيق مرة واحدة ويخزّنها محلياً بشكل آمن.
  - يقبل الخادم النمط `[A-Za-z0-9._:-]` حتى 128 حرفاً، ثم يخزّن `mb_substr(..., 0, 64)`.
  - يُرسل عبر ترويسة `X-Device-Id` أو كوكي `rihla_device_id`.
- **رمز الثقة (`trust_token`)**: يُصدره الخادم عند توثيق الجهاز، ويُخزَّن **مُجزَّأً** (SHA-256) في `user_devices.trust_token_hash`. يظهر **مرة واحدة فقط** في الاستجابة.
- لا يُعتمد على IP أو User-Agent وحدهما لإثبات الهوية.

### سياسة الأجهزة (تُقرأ من `security_settings`)

| الحقل | المعنى | الافتراضي |
| --- | --- | --- |
| `trusted_devices_enabled` | تفعيل نظام الأجهزة الموثوقة | 1 |
| `trust_days` | مدة الثقة بالأيام | 30 |
| `session_days` | مدة الجلسة بالأيام | 30 |
| `require_otp_new_device` | طلب OTP عند جهاز جديد | 1 |
| `reverify_on_security_event` | إعادة التحقق بعد حدث أمني | 1 |

> تُدار هذه القيم من لوحة الإدارة عبر `admin/security/settings` (PUT) وهي مصدر الحقيقة.

---

## 2. مسارات العميل (تتطلب مصادقة Bearer أو جلسة)

كل المسارات المُعدِّلة تقبل `assertCsrfOrBearer`: أي تعمل بالـ Bearer وحده **أو** بجلسة كوكي + CSRF.

### 2.1 `GET me/devices`

أجهزة الحساب الحالي.

```json
{
  "success": true,
  "message": "تم جلب أجهزة الحساب.",
  "data": {
    "items": [
      {
        "id": 12,
        "user_id": 29,
        "device_identifier": "a1b2c3…",
        "device_name": "Pixel 8",
        "device_type": "mobile",
        "platform": "android",
        "operating_system": "Android 15",
        "browser": "",
        "last_ip_address": "127.0.0.1",
        "is_trusted": 1,
        "trusted_at": "2026-12-16 10:00:00",
        "trust_expires_at": "2027-01-15 10:00:00",
        "unlimited_trust": 0,
        "blocked": 0,
        "last_otp_verified_at": "2026-12-16 10:00:00",
        "last_seen_at": "2026-12-16 10:05:00",
        "created_at": "2026-12-16 09:58:00",
        "expired": false
      }
    ]
  }
}
```

> `trust_token_hash` **لا يُعاد أبداً**.

### 2.2 `POST me/devices/status`

يعيد حالة جهاز معيّن للمستخدم الحالي (معروف/موثوق/محظور/يحتاج OTP).

**جسم الطلب:**

```json
{ "device_identifier": "a1b2c3…" }
```

**مثال استجابة (200):**

```json
{
  "success": true,
  "message": "تم جلب حالة الجهاز.",
  "data": {
    "status": {
      "device_identifier": "a1b2c3…",
      "known": true,
      "trusted": true,
      "blocked": false,
      "trust_expires_at": "2027-01-15 10:00:00",
      "requires_otp": false,
      "policy": {
        "trusted_devices_enabled": 1,
        "trust_days": 30,
        "session_days": 30,
        "require_otp_new_device": 1,
        "reverify_on_security_event": 1
      }
    }
  }
}
```

**قاعدة `requires_otp`:**
- جهاز غير معروف → `= (require_otp_new_device === 1)`.
- جهاز معروف → `true` إذا كان غير موثوق أو انتهت ثقته.

### 2.3 `POST me/devices/trust`

يُستدعى **بعد نجاح التحقق من OTP** لتوثيق الجهاز. يعيد رمز ثقة جديداً (يظهر مرة واحدة).

**جسم الطلب:**

```json
{ "device_identifier": "a1b2c3…", "device_name": "Pixel 8", "platform": "android", "operating_system": "Android 15" }
```

**مثال استجابة (201):**

```json
{
  "success": true,
  "message": "تم توثيق الجهاز.",
  "data": {
    "device": {
      "device_identifier": "a1b2c3…",
      "trust_token": "9f2c…64-hex…",
      "trust_expires_at": "2027-01-15 10:00:00"
    }
  }
}
```

- إذا كانت `trust_days = 0` تصبح `trust_expires_at = null` (ثقة غير محدودة عملياً حسب `unlimited_trust`).
- بعد التوثيق: `is_trusted = 1`, `last_otp_verified_at = NOW()`, تُصفَّر حالة الحظر.

### 2.4 `POST me/devices/untrust`

**جسم الطلب:**

```json
{ "device_identifier": "a1b2c3…" }
```

**استجابة (200):**

```json
{ "success": true, "message": "تم إلغاء توثيق الجهاز." }
```

يجعل `is_trusted = 0` ويمسح `trust_token_hash` و`trust_expires_at` ويضبط `revoked_at`.

---

## 3. تدفّق كامل (مهم لتطبيق Android)

```
1) التطبيق يولّد device_identifier ويخزّنه محلياً.
2) POST auth/login  →  قد يعيد {"otp_required": true, "otp_reason": "new_device", "user_id": N}
3) POST auth/otp/login/request  → challenge_id
4) POST auth/otp/verify {challenge_id, code}  → user + csrf_token
5) POST me/devices/trust {device_identifier}  → trust_token (خزّنه بأمان)
6) لاحقاً: POST me/devices/status قبل الدخول للتأكد إن كان OTP مطلوباً.
```

إذا كانت السياسة `trusted_devices_enabled = 0` فلا حاجة لتوثيق الجهاز.

---

## 4. مسارات الإدارة — `manage_trusted_devices`

| الوظيفة | Method | المسار | ملاحظة |
| --- | --- | --- | --- |
| عرض أجهزة المستخدمين | GET | `admin/trusted-devices` | يدعم `user_id`, `platform`, `trusted`, `search` (حد 300) |
| عرض السياسة | GET | `admin/trusted-devices/policy` | قراءة فقط |
| إلغاء توثيق جهاز | POST | `admin/trusted-devices/{userId}/{deviceIdentifier}/untrust` | يتطلب CSRF |

- `deviceIdentifier` في مسار الإدارة يجب أن يطابق `[A-Za-z0-9._-]{1,64}`.
- سياسة الأجهزة تُعدَّل من `admin/security/settings` (وليس من مسار الأجهزة).

**مثال استجابة `admin/trusted-devices/policy`:**

```json
{
  "success": true,
  "message": "تم جلب سياسة الأجهزة الموثوقة.",
  "data": {
    "policy": {
      "allow_multiple_sessions": 1,
      "allow_multiple_devices": 1,
      "max_sessions_per_user": 5,
      "max_devices_per_user": 5,
      "idle_timeout_minutes": 30,
      "trusted_devices_enabled": 1,
      "trust_days": 30,
      "session_days": 30,
      "require_otp_new_device": 1,
      "reverify_on_security_event": 1,
      "untrust_policy": "on_password_change"
    }
  }
}
```

---

## 5. الأثر على قاعدة البيانات

| العملية | الجدول | الأثر |
| --- | --- | --- |
| `status` | `user_devices` | قراءة فقط |
| `trust` | `user_devices` | UPDATE (is_trusted, trust_token_hash, trust_expires_at, …) + سجل تدقيق `device_trusted` |
| `untrust` | `user_devices` | UPDATE + سجل `device_untrusted` |
| إدارة untrust | `user_devices` | UPDATE + سجل `admin_device_untrusted` (لا تُسجَّل القيمة الكاملة للمعرّف، فقط 8 خانات) |
