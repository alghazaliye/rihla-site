# سجل أخطاء تطبيق Android (Error Reporting)

> مستخرج من `includes/AndroidErrorReportService.php` ومسارات `app/error-reports` و`admin/error-reports*` في `api/v1/index.php`.

---

## 1. استقبال تقرير خطأ (من التطبيق)

### `POST app/error-reports`

- **مصادقة اختيارية**: يمكن إرسال التقرير قبل تسجيل الدخول. إن وُجد رمز Bearer صالح يُربط التقرير بالمستخدم تلقائياً.
- المصادقة الاختيارية تعني أن التطبيق لا يتعطّل إن فشل تسجيل الدخول.

**جسم الطلب:**

```json
{
  "message": "تعذّر تحميل قائمة الرحلات عند فتح الشاشة.",
  "occurred_at": "2026-12-16T09:58:12+03:00",
  "device_type": "mobile",
  "device_model": "Pixel 8",
  "os_version": "Android 15",
  "app_version": "1.0.3",
  "screen": "HomeScreen",
  "operation": "loadTrips",
  "error_code": "NETWORK_TIMEOUT",
  "details": {
    "endpoint": "trips/search",
    "latency_ms": 30000,
    "token": "…",
    "password": "…"
  }
}
```

**استجابة (201):**

```json
{
  "success": true,
  "message": "تم استلام تقرير الخطأ.",
  "data": {
    "report": {
      "id": 41,
      "status": "new",
      "received_at": "2026-12-16T02:00:00+00:00"
    }
  }
}
```

### قواعد وقيود (من الكود)

- `message` **إلزامي** (حد أقصى 1000 حرف). إن كان فارغاً → **422 VALIDATION_ERROR**.
- `occurred_at`: إن كان فارغاً أو غير قابل للتحليل يُستخدم وقت الخادم الحالي.
- `app_version`: يُنظَّف ليقبل الأرقام والنقاط فقط (حد 32 حرفاً).
- **تنقية البيانات الحساسة**: يُستبعد أي مفتاح في `details` يحتوي على إحدى هذه الكلمات (تُستبدَل بـ `[محجوب]`):
  `password, pass, token, access_token, refresh_token, authorization, secret, otp, code, passport_number, card, cvv, pin`
- يُقصّ `details_json` إلى 8000 حرف كحد أقصى.
- الحالة الابتدائية دائماً `new`.

---

## 2. حالات التقرير

| القيمة | المعنى العربي |
| --- | --- |
| `new` | جديد |
| `reviewing` | قيد المراجعة |
| `fixed` | تم الإصلاح |
| `unreproducible` | غير قابل لإعادة الإنتاج |

---

## 3. مسارات الإدارة — `manage_error_reports`

| الوظيفة | Method | المسار |
| --- | --- | --- |
| قائمة التقارير | GET | `admin/error-reports` |
| إحصائيات | GET | `admin/error-reports/stats` |
| تحديث الحالة | PUT | `admin/error-reports/{id}/status` (يتطلب CSRF) |

### 3.1 `GET admin/error-reports`

**المعاملات:** `status`, `app_version`, `user_id`, `page`, `per_page` (افتراضي 25، حد أقصى 100).

```json
{
  "success": true,
  "message": "تم جلب تقارير الأخطاء.",
  "data": {
    "items": [
      {
        "id": 41,
        "user_id": 29,
        "user_name": "مستخدم تجريبي",
        "user_email": "user@example.com",
        "occurred_at": "2026-12-16 09:58:12",
        "device_type": "mobile",
        "device_model": "Pixel 8",
        "os_version": "Android 15",
        "app_version": "1.0.3",
        "screen": "HomeScreen",
        "operation": "loadTrips",
        "error_code": "NETWORK_TIMEOUT",
        "message": "تعذّر تحميل قائمة الرحلات…",
        "status": "new",
        "reviewed_by": null,
        "reviewed_at": null,
        "created_at": "2026-12-16 09:58:20",
        "details": { "endpoint": "trips/search", "latency_ms": 30000, "token": "[محجوب]", "password": "[محجوب]" }
      }
    ],
    "total": 1,
    "page": 1,
    "per_page": 25
  }
}
```

> الحقل المخزَّن `details_json` يُعرض باسم `details` (كائن JSON أو `null`).

### 3.2 `GET admin/error-reports/stats`

```json
{
  "success": true,
  "message": "تم جلب إحصائيات الأخطاء.",
  "data": {
    "stats": {
      "total": 12,
      "by_status": { "new": 5, "reviewing": 3, "fixed": 3, "unreproducible": 1 },
      "last_7_days": 7,
      "by_version": [
        { "app_version": "1.0.3", "total": 8 },
        { "app_version": "1.0.2", "total": 4 }
      ]
    }
  }
}
```

### 3.3 `PUT admin/error-reports/{id}/status`

**جسم الطلب:**

```json
{ "status": "reviewing" }
```

**استجابة (200):**

```json
{ "success": true, "message": "تم تحديث حالة التقرير.", "data": { "report": { "id": 41, "status": "reviewing", "reviewed_by": 29, "reviewed_at": "2026-12-16 10:05:00" } } }
```

**الأخطاء:**
- حالة غير ضمن القائمة الأربع → **422 VALIDATION_ERROR**.
- تقرير غير موجود → **404 NOT_FOUND**.

---

## 4. الأثر على قاعدة البيانات

| المسار | الجدول | الأثر |
| --- | --- | --- |
| `app/error-reports` (POST) | `android_app_error_reports` | INSERT (بحالة `new`)، بعد تنقية الحقول الحساسة |
| `admin/error-reports` (GET) | `android_app_error_reports` | قراءة فقط |
| `admin/error-reports/stats` | `android_app_error_reports` | قراءة فقط (تجميع) |
| `admin/error-reports/{id}/status` | `android_app_error_reports` | UPDATE (status, reviewed_by, reviewed_at) + سجل `android_error_status_updated` |

> يُنصح تطبيق Android بإرسال التقارير على `app/error-reports` حتى لو فشل الدخول، لأن المصادقة اختيارية.
