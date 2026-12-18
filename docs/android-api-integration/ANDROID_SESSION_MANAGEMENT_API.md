# إدارة الجلسات والحساب (Session Management)

> مستخرج من `includes/Auth.php` (الدوال `sessions`, `revokeSession`, `revokeOtherSessions`, `activity`, `issueApiToken`, `uploadProfileImage`, `customerProfile`) ومسارات `auth/me/*` في `api/v1/index.php`.

---

## 1. مسارات الجلسات

| الوظيفة | Method | المسار | الحماية |
| --- | --- | --- | --- |
| عرض جلسات الحساب | GET | `auth/me/sessions` | مصادقة (يدعم `?scope=all`) |
| إنهاء جلسة محددة | POST | `auth/me/sessions/{id}/revoke` | CSRF |
| إنهاء جلسات الأجهزة الأخرى | POST | `auth/me/sessions/revoke-others` | CSRF |
| سجل النشاط الأمني | GET | `auth/me/activity` | مصادقة |
| بيانات المستخدم الحالي | GET | `auth/me` | مصادقة |
| تحديث الحساب | PUT | `auth/me` | CSRF |
| طلب رمز تحقق للحساب | POST | `auth/me/verification/request` | CSRF |
| إنشاء رمز Bearer للتطبيق | POST | `auth/token` | CSRF |
| تجديد جلسة الوصول | POST | `auth/refresh` | مصادقة |
| تسجيل الخروج | POST | `auth/logout` | CSRF |

### 1.1 `GET auth/me/sessions`

- الافتراضي: الجلسات النشطة فقط (`status = 'active' AND expires_at > NOW()`).
- `?scope=all` يعرض كل الجلسات (بما فيها المنتهية/الملغاة/الخارجة).

```json
{
  "success": true,
  "message": "تم جلب جلسات الحساب.",
  "data": {
    "items": [
      {
        "id": 340,
        "status": "active",
        "device_type": "browser",
        "operating_system": "Windows 11",
        "browser": "Chrome",
        "ip_address": "127.0.0.1",
        "location_label": "",
        "last_activity_at": "2026-12-16 10:20:00",
        "expires_at": "2027-01-15 10:20:00",
        "ended_at": null,
        "created_at": "2026-12-16 10:00:00",
        "is_current": true
      }
    ]
  }
}
```

> `session_hash` **لا يُعاد** أبداً. `is_current` تحدّد الجلسة الحالية عبر مطابقة آمنة `hash_equals`.

### 1.2 `POST auth/me/sessions/{id}/revoke`

```json
{ "success": true, "message": "تم إنهاء الجلسة المحددة." }
```

- إن لم تكن الجلسة نشطة أو لا تخص المستخدم → **404 SESSION_NOT_ACTIVE**.
- إذا كانت الجلسة الملغاة هي الحالية → يُفرَّغ `$_SESSION`.

### 1.3 `POST auth/me/sessions/revoke-others`

```json
{ "success": true, "message": "تم إنهاء جلسات الأجهزة الأخرى.", "data": { "count": 3 } }
```

### 1.4 `GET auth/me/activity`

يستقبل `action`, `from` (YYYY-MM-DD), `to`. يعيد آخر 200 سجل.

```json
{
  "success": true,
  "message": "تم جلب سجل النشاط الأمني.",
  "data": {
    "items": [
      {
        "id": 5510,
        "action": "user_logged_in",
        "entity_type": "user",
        "entity_id": 29,
        "new_values": null,
        "ip_address": "127.0.0.1",
        "user_agent": "…",
        "created_at": "2026-12-16 10:00:00"
      }
    ]
  }
}
```

---

## 2. رموز الوصول Bearer (لتطبيق Android)

### `POST auth/token`

يتطلب جلسة ويب + CSRF مرة واحدة لإصدار الرمز.

**جسم الطلب:**

```json
{ "name": "جهاز Pixel 8" }
```

**استجابة (201):**

```json
{
  "success": true,
  "message": "تم إنشاء رمز وصول للتطبيق. احتفظ به في مكان آمن، إذ لن يظهر مجددًا.",
  "data": {
    "token": "rihla_…",
    "expires_at": "2027-01-15 10:00:00",
    "name": "جهاز Pixel 8"
  }
}
```

- يُخزَّن الرمز **مُجزَّأً** (SHA-256) في جدول `api_tokens`.
- الصلاحية 30 يوماً.
- يُستخدم بعدها في الترويسة: `Authorization: Bearer <token>`.

### `POST auth/refresh`

يعيد بيانات المستخدم الحالي و`csrf_token` جديداً (للاستخدام مع جلسة الكوكي).

---

## 3. جلسة الويب مقابل رمز Bearer

| الواجهة | تعمل بالـ Bearer وحده؟ |
| --- | --- |
| `auth/me`, `auth/me/sessions`, `auth/me/activity` (قراءة) | نعم |
| `auth/me` (PUT), `auth/token`, `auth/logout`, إدارات `revoke*` | لا — تتطلب CSRF (جلسة كوكي) |
| `me/*`, `documents/*`, `app/*` | نعم (عبر `assertCsrfOrBearer`) |

---

## 4. الحماية من الوصول لبيانات عميل آخر

- الملكية تُحدَّد **من جلسة العميل في الخادم** (`$actor['id']`) وليس من أي معرّف يرسله التطبيق.
- مسارات `auth/me/*` تقيّد كل استعلام بـ `user_id = $actor['id']`، فمحاولة إنهاء جلسة مستخدم آخر تُرفض (**404**).
- الأجهزة الموثوقة: `statusForUser`/`trustDevice`/`untrust` مقيّدة دائماً بالمستخدم الحالي.

---

## 5. الأثر على قاعدة البيانات

| العملية | الجدول | الأثر |
| --- | --- | --- |
| `auth/me/sessions` | `user_sessions` | قراءة فقط |
| `revoke` / `revoke-others` | `user_sessions` | UPDATE (status='revoked', ended_at) + سجل تدقيق |
| `auth/token` | `api_tokens` | INSERT (hash) |
| `auth/logout` | `user_sessions` | UPDATE (ended) + تدمير الجلسة |
| `auth/me` (PUT) | `users` | UPDATE + سجل تدقيق |
| `auth/me/profile-image` | `users` | UPDATE (profile_image_path) |
