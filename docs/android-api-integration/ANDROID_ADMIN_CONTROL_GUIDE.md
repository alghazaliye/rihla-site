# دليل التحكم الإداري (Admin Control Guide)

> يوضّح كيف تُدار الإعدادات من لوحة الإدارة الداخلية، وأي صلاحية أو مسار API يقابل كل شاشة.
> المصادر: `admin/settings.php`، `admin/android_app.php`، `assets/js/app.js`، `assets/js/admin-settings-extra.js`، `assets/js/admin-android-app.js`، و`api/v1/index.php`.

---

## 1. الصلاحيات الإدارية المستخدمة

| الصلاحية | النطاق |
| --- | --- |
| `super_admin` (دور) | تجاوز كل الفحوص |
| `manage_settings` | صلاحية عامة تجتاز معظم فحوص الإعدادات |
| `manage_registration_settings` | إعدادات التسجيل |
| `manage_passenger_fields` | حقول المسافرين الديناميكية |
| `manage_visa_types` | أنواع التأشيرات |
| `manage_passport_rules` | قواعد رقم الجواز |
| `manage_ticket_templates` | قوالب التذاكر |
| `manage_android_app` | إعدادات/أقسام/عناصر تطبيق Android |
| `manage_android_connection` | اختبار الاتصال بالخادم |
| `manage_app_versions` | إصدارات التطبيق |
| `manage_error_reports` | سجل أخطاء التطبيق |
| `manage_trusted_devices` | الأجهزة الموثوقة |
| `manage_users` | جلسات/أجهزة المستخدمين وأمن الجلسات |

> كل مسارات كتابة الإدارة تتطلب **جلسة مشرف + CSRF** (`X-CSRF-Token`). مسارات القراءة (GET) قد تعمل بالـ Bearer إن ملك التابع الصلاحية.

---

## 2. قسم الإعدادات: الحجوزات وحقول المسافر

**الرابط:** `admin/settings.php?section=bookings`

**تبويبات داخلية:**

| التبويب | الوحدة (JS) | مسارات API المستهلكة | الصلاحية |
| --- | --- | --- | --- |
| حقول المسافرين | `passengerFields` | `admin/passenger-fields` (GET/POST/PUT/DELETE)، `/{id}/toggle`، `/reorder` | `manage_passenger_fields` |
| أنواع التأشيرات | `visaTypes` | `admin/visa-types` (GET/POST/PUT)، `/{id}/toggle` | `manage_visa_types` |
| قواعد رقم الجواز | `passportRules` | `admin/passport-rules` (GET)، `/general` (PUT)، `/countries/{id}` (PUT/DELETE) | `manage_passport_rules` |

---

## 3. قسم الإعدادات: العملاء والأجهزة

**الرابط:** `admin/settings.php?section=customers`

**تبويبات داخلية:**

| التبويب | الوحدة (JS) | مسارات API المستهلكة | الصلاحية |
| --- | --- | --- | --- |
| إعدادات التسجيل | `registration` | `admin/settings/registration` (GET/PUT) | `manage_registration_settings` |
| الأجهزة الموثوقة والجلسات | `trustedDevices` | `admin/trusted-devices` (GET)، `/policy` (GET)، `/{userId}/{identifier}/untrust` (POST) | `manage_trusted_devices` |

**إعدادات التسجيل (`admin/settings/registration`):** تتحكم في إظهار/إلزام البريد والهاتف والاسم، تفعيل اسم المستخدم، والحد الأدنى لطول كلمة المرور.

**قيود من الخادم:**

- يجب إبقاء البريد أو الهاتف **ظاهراً** على الأقل (وإلا 422).
- يجب إلزام البريد أو الهاتف على الأقل (وإلا 422).
- `password_min_length` بين 6 و64.

> ملاحظة: سياسات الجلسات نفسها (mfa/trust_days/... ) تُدار عبر `admin/security/settings` (PUT، يتطلب `manage_users`)، و`admin/trusted-devices/policy` **قراءة فقط**. شاشة الجلسات المتقدمة على `admin/system_setup.php?section=sessions`.

---

## 4. قسم الإعدادات: قوالب التذاكر

**الرابط:** `admin/settings.php?section=ticket`

| الوظيفة | مسار API | الصلاحية |
| --- | --- | --- |
| عرض القوالب | `admin/ticket-templates` (GET) | `manage_ticket_templates` |
| إنشاء | `admin/ticket-templates` (POST) | نفسها |
| تعديل | `admin/ticket-templates/{id}` (PUT) | نفسها |
| نسخ | `admin/ticket-templates/{id}/duplicate` (POST) | نفسها |
| تعيين الافتراضي | `admin/ticket-templates/{id}/default` (POST) | نفسها |
| تبديل التفعيل | `admin/ticket-templates/{id}/toggle` (POST) | نفسها |
| حذف | `admin/ticket-templates/{id}` (DELETE) | نفسها |

**قنوات القالب (`channel`):** `site` | `app` | `shared`.

**قيود:**

- لا يمكن تعطيل أو حذف **القالب الافتراضي** (422).
- القالب العام للتطبيق والموقع يُقرأ عبر `settings/ticket-template?channel=app|site` (public)، ويرجّع القالب الفعّال للقناة أو الافتراضي كبديل.

---

## 5. قسم رئيسي: إدارة تطبيق Android

**الرابط:** `admin/android_app.php`

**تبويبات داخلية:**

| التبويب | مسارات API | الصلاحية |
| --- | --- | --- |
| الهوية والإعدادات | `admin/android-app` (GET/PUT) | `manage_android_app` |
| الأقسام | `admin/android-app/sections` (GET/POST/PUT/DELETE)، `/reorder`، `/{id}/toggle` | `manage_android_app` |
| الصفحة الرئيسية | `admin/android-app/home-elements` (GET/POST/PUT/DELETE)، `/reorder`، `/{id}/toggle` | `manage_android_app` |
| الاتصال بالخادم | `admin/android-app/test-connection` (POST) | `manage_android_connection` |
| الإصدارات | `admin/android-app/versions` (GET/PUT) | `manage_app_versions` |
| سجل الأخطاء | `admin/error-reports` (GET)، `/stats` (GET)، `/{id}/status` (PUT) | `manage_error_reports` |

**اختبار الاتصال:** يمنع SSRF عبر **قائمة عناوين موثوقة**؛ عند وجود قائمة ولم يكن المضيف ضمنها → **422 HOST_NOT_TRUSTED**.

**سجل الأخطاء — الحالات:** `new` (جديد) | `reviewing` (قيد المراجعة) | `fixed` (تم الإصلاح) | `unreproducible` (غير قابل لإعادة الإنتاج).

---

## 6. جدول مرجعي: إعداد داخلي ← مسار API

| الإعداد الداخلي | المسار الإداري |
| --- | --- |
| حقول المسافرين | `admin/passenger-fields` |
| أنواع التأشيرات | `admin/visa-types` |
| قواعد الجواز | `admin/passport-rules` |
| إعدادات التسجيل | `admin/settings/registration` |
| الأجهزة الموثوقة | `admin/trusted-devices` |
| قوالب التذاكر | `admin/ticket-templates` |
| هوية التطبيق/الصيانة | `admin/android-app` |
| أقسام التطبيق | `admin/android-app/sections` |
| عناصر الرئيسية | `admin/android-app/home-elements` |
| إصدارات التطبيق | `admin/android-app/versions` |
| سجل أخطاء التطبيق | `admin/error-reports` |
| سياسات الجلسات | `admin/security/settings` |

---

## 7. الأثر على قاعدة البيانات (كتابة فقط)

- تُسجَّل كل عمليات الكتابة الإدارية في `audit_logs` (بلا أسرار: لا تُسجَّل توكنات/كلمات مرور/أرقام جواز كاملة).
- الجداول المتأثرة: `passenger_field_definitions`, `visa_types`, `passport_rules`, `registration_settings`, `ticket_templates`, `android_app_settings`, `android_app_sections`, `android_app_home_elements`, `android_app_versions`, `android_app_error_reports`, `user_devices`, `security_settings`.
