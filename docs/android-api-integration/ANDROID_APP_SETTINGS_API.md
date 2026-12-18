# إعدادات تطبيق Android والأقسام والإصدارات

> مستخرج من `includes/AndroidAppSettingsService.php`، `includes/AndroidAppSectionService.php`، `includes/AndroidAppVersionService.php` ومساراتها في `api/v1/index.php`.

---

## 1. المسارات العامة (بلا مصادقة) — يستهلكها التطبيق عند التشغيل

| الوظيفة | Method | المسار |
| --- | --- | --- |
| إعدادات التطبيق | GET | `settings/android-app` |
| أقسام التطبيق | GET | `settings/android-app/sections` |
| عناصر الصفحة الرئيسية | GET | `settings/android-app/home` |
| حالة التطبيق/الصيانة | GET | `app/status` |
| فحص الإصدار | GET | `app/version?current=1.0.0` |

### 1.1 `GET settings/android-app`

```json
{
  "success": true,
  "message": "تم جلب إعدادات تطبيق Android.",
  "data": {
    "settings": {
      "app_name": "رِحلة",
      "logo_path": null,
      "splash_logo_path": null,
      "splash_image_path": null,
      "primary_color": "#0b6e4f",
      "secondary_color": "#111111",
      "background_color": "#ffffff",
      "intro_text": "تطبيق رِحلة لحجز تذاكر الحافلات.",
      "support_email": "",
      "support_phone": "",
      "privacy_url": "",
      "terms_url": "",
      "play_store_url": "",
      "default_language": "ar",
      "allow_guest_browsing": true,
      "push_notifications_enabled": true,
      "show_support_contact": true,
      "seat_map_style": "compact",
      "seat_map_template": "web_like",
      "seat_map_orientation": "portrait",
      "seat_map_show_legend": true,
      "seat_map_show_prices": true,
      "seat_map_show_gender": true,
      "seat_map_show_vehicle_shell": false,
      "seat_map_max_columns": 4,
      "seat_numbering_visible": true,
      "seat_numbering_format": "arabic",
      "seat_numbering_prefix": "",
      "seat_numbering_start": 1,
      "seat_numbering_order": "row_major",
      "seat_numbering_show_row_label": false,
      "api_version": "v1",
      "connect_timeout_seconds": 15,
      "response_timeout_seconds": 30,
      "maintenance_mode": false,
      "maintenance_message": "التطبيق تحت الصيانة حاليًا، يرجى المحاولة لاحقًا."
    }
  }
}
```

> **لا تُعاد** عناوين الخادم الداخلية (`api_url_*`) ولا القائمة الموثوقة (`trusted_api_hosts`) في المسار العام؛ هذه للمدير فقط.

### 1.2 `GET app/status`

يُستخدم للتحقق من الصيانة ومن اتصال الشبكة ومن سياسة الأجهزة.

```json
{
  "success": true,
  "message": "تم جلب حالة التطبيق.",
  "data": {
    "maintenance_mode": false,
    "maintenance_message": "التطبيق تحت الصيانة حاليًا، يرجى المحاولة لاحقًا.",
    "app_name": "رِحلة",
    "server_time_utc": "2026-12-16T02:00:00+00:00",
    "trusted_device_policy": {
      "trusted_devices_enabled": 1,
      "trust_days": 30,
      "session_days": 30,
      "require_otp_new_device": 1,
      "reverify_on_security_event": 1
    }
  }
}
```

### 1.3 `GET app/version?current=1.0.0`

يقارن نسخة التطبيق الحالية مع أحدث إصدار وأقل إصدار مدعوم.

```json
{
  "success": true,
  "message": "تم تقييم حالة الإصدار.",
  "data": {
    "version": {
      "update_type": "none",
      "latest_version": "1.0.0",
      "min_supported_version": "1.0.0",
      "update_message": "",
      "update_url": "",
      "force_update": false
    }
  }
}
```

**منطق `evaluate`:**

- نسخة أدنى من `min_supported_version` → `update_type = "forced"`, `force_update = true`.
- `optional` والتطبيق محدّث (`>= latest`) → `none`.
- `forced` والتطبيق محدّث → `none`.
- `current` يُنظَّف ليحتوي أرقاماً ونقاطاً فقط.

### 1.4 `GET settings/android-app/sections`

```json
{
  "success": true,
  "message": "تم جلب أقسام التطبيق.",
  "data": {
    "items": [
      {
        "id": 1,
        "section_key": "bookings",
        "title_ar": "حجوزاتي",
        "title_en": "My bookings",
        "description_ar": "",
        "description_en": "",
        "icon": "",
        "image_path": null,
        "is_visible": 1,
        "show_on_home": 1,
        "show_in_nav": 1,
        "requires_login": 1,
        "sort_order": 1,
        "created_at": "2026-12-16 09:00:00",
        "updated_at": "2026-12-16 09:00:00"
      }
    ]
  }
}
```

### 1.5 `GET settings/android-app/home`

```json
{
  "success": true,
  "message": "تم جلب محتوى الصفحة الرئيسية.",
  "data": {
    "items": [
      {
        "id": 1,
        "element_type": "banner",
        "title_ar": "عروض العمرة",
        "title_en": "",
        "body_ar": "خصومات على الرحلات",
        "body_en": "",
        "image_path": null,
        "link_url": "/offers",
        "link_target": "",
        "is_visible": 1,
        "sort_order": 1
      }
    ]
  }
}
```

- `element_type` ∈ `banner` | `text` | `quick_link`.
- `link_url` يقبل مسارات نسبية تبدأ بـ `/` أو روابط `http/https` فقط.
- `image_path` في عنصر `banner` هو صورة البانر التي يضبطها المدير من لوحة التحكم، ويجب على التطبيق تحميلها من جذر المنصة مع بديل محلي عند الفشل.
- خريطة المقاعد في التطبيق تقرأ `seat_map_template=web_like` عند الحاجة إلى قالب مشابه لصفحة اختيار المقاعد، لكن تُبنى كمكوّن Android أصلي.
- إعدادات الترقيم (`seat_numbering_*`) تتحكم في ظهور الأرقام وصيغتها والبادئة ورقم البداية وترتيب الترقيم.

---

## 2. مسارات الإدارة

### 2.1 إعدادات التطبيق — `manage_android_app`

| الوظيفة | Method | المسار |
| --- | --- | --- |
| عرض | GET | `admin/android-app` |
| حفظ | PUT | `admin/android-app` |
| اختبار الاتصال | POST | `admin/android-app/test-connection` (صلاحية `manage_android_connection`) |
| رفع صورة عنصر الصفحة الرئيسية | POST multipart | `admin/android-app/home-elements/{id}/media` |

**جسم الحفظ (PUT):**

```json
{
  "app_name": "رِحلة",
  "primary_color": "#0b6e4f",
  "secondary_color": "#111111",
  "background_color": "#ffffff",
  "intro_text": "تطبيق رِحلة لحجز تذاكر الحافلات.",
  "api_url_development": "http://10.0.2.2:8081/rihla-site/api/v1",
  "api_url_staging": "",
  "api_url_production": "https://api.example.com/v1",
  "api_version": "v1",
  "connect_timeout_seconds": 15,
  "response_timeout_seconds": 30,
  "maintenance_mode": false,
  "maintenance_message": "التطبيق تحت الصيانة حاليًا، يرجى المحاولة لاحقًا.",
  "trusted_api_hosts": ["api.example.com"]
}
```

**قيود من الكود:**

- الألوان تُقبل فقط إن طابقت `^#[0-9a-fA-F]{3,8}$` وإلا يُستخدم الافتراضي.
- العناوين تُقبل فقط إن كانت `FILTER_VALIDATE_URL` صالحة.
- `connect_timeout_seconds` بين 5 و120، و`response_timeout_seconds` بين 5 و300.
- `trusted_api_hosts` تُطبَّع (أحرف صغيرة، نمط `^[a-z0-9.\-:]+$`).

**اختبار الاتصال (`test-connection`):**

```json
{ "success": true, "message": "تم تنفيذ اختبار الاتصال.", "data": { "result": { "ok": true, "http_status": 200, "latency_ms": 42, "message": "تم الاتصال بنجاح.", "checked_at": "2026-12-16T02:00:00+00:00", "host": "api.example.com", "status": "success" } } }
```

- يمنع هجمات SSRF عبر **قائمة عناوين موثوقة (allow-list)**: إذا كانت القائمة غير فارغة ولم يكن المضيف ضمنها → **422 HOST_NOT_TRUSTED** مع `details.host`.
- لا يخزّن أي بيانات حساسة.

### 2.2 الإصدارات — `manage_app_versions`

| الوظيفة | Method | المسار |
| --- | --- | --- |
| عرض | GET | `admin/android-app/versions` |
| حفظ | PUT | `admin/android-app/versions` |

**جسم الحفظ:**

```json
{
  "latest_version": "1.2.0",
  "min_supported_version": "1.0.0",
  "update_type": "optional",
  "update_message": "يتوفر تحديث جديد يحتوي تحسينات.",
  "update_url": "https://play.google.com/store/apps/details?id=…"
}
```

- `update_type` ∈ `none` | `optional` | `forced`.
- `min_supported_version` لا يتجاوز `latest_version` (يُقلَّص تلقائياً).

### 2.3 الأقسام — `manage_android_app`

| الوظيفة | Method | المسار |
| --- | --- | --- |
| عرض | GET | `admin/android-app/sections` |
| إضافة | POST | `admin/android-app/sections` |
| إعادة الترتيب | POST | `admin/android-app/sections/reorder` |
| تبديل | POST | `admin/android-app/sections/{id}/toggle` |
| تعديل | PUT | `admin/android-app/sections/{id}` |
| حذف | DELETE | `admin/android-app/sections/{id}` |

**جسم الإضافة:**

```json
{
  "section_key": "bookings",
  "title_ar": "حجوزاتي",
  "title_en": "My bookings",
  "is_visible": 1,
  "show_on_home": 1,
  "show_in_nav": 1,
  "requires_login": 1,
  "sort_order": 1
}
```

- `section_key` فريد (UNIQUE) → التكرار يعيد **409 DUPLICATE_ENTRY**.
- `section_key` يُطبَّع عبر `Security::slug`.
- `reorder` يستقبل `{"order": [id1, id2, …]}` ويُعيد ترتيباً متسلسلاً من 1.

### 2.4 عناصر الصفحة الرئيسية — `manage_android_app`

| الوظيفة | Method | المسار |
| --- | --- | --- |
| عرض | GET | `admin/android-app/home-elements` |
| إضافة | POST | `admin/android-app/home-elements` |
| إعادة الترتيب | POST | `admin/android-app/home-elements/reorder` |
| تبديل | POST | `admin/android-app/home-elements/{id}/toggle` |
| تعديل | PUT | `admin/android-app/home-elements/{id}` |
| حذف | DELETE | `admin/android-app/home-elements/{id}` |

**جسم الإضافة:**

```json
{
  "element_type": "quick_link",
  "title_ar": "تتبع الرحلة",
  "body_ar": "",
  "image_path": null,
  "link_url": "/track",
  "link_target": "",
  "is_visible": 1,
  "sort_order": 2
}
```

---

## 3. الأثر على قاعدة البيانات

| المسار | الجدول | الأثر |
| --- | --- | --- |
| `settings/*`, `app/status`, `app/version` | الإعدادات | قراءة فقط |
| `admin/android-app` (PUT) | `android_app_settings` | UPDATE + سجل `android_settings_updated` |
| `admin/android-app/test-connection` | `android_app_settings` | UPDATE لحقول آخر اختبار + سجل `android_connection_tested` |
| `admin/android-app/versions` (PUT) | `android_app_versions` | UPDATE + سجل `android_version_updated` |
| أقسام/عناصر (CRUD) | `android_app_sections`, `android_app_home_elements` | INS/UPD/DEL + سجلات تدقيق |
