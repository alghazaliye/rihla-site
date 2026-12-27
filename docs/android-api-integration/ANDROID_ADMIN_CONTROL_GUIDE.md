# دليل التحكم الإداري في تطبيق Android (Admin Control Guide)

> يوضّح كيفية إدارة تطبيق **«هيا نسافر»** بالكامل من لوحة الإدارة (`admin/android_app.php`) والإعدادات المرتبطة بها (`admin/settings.php`)، والصلاحيات ومسارات API المقابلة لكل تبويب.
> المصادر: `admin/android_app.php`، `admin/_layout.php`، `assets/js/admin-android-app.js`، `assets/js/admin-visual-builder.js`، `includes/AndroidAppSettingsService.php`، `includes/AndroidAppVersionService.php`، `includes/AndroidErrorReportService.php`، `includes/AndroidVisualBuilderService.php`، `includes/TripDisplaySettingsService.php`، و`api/v1/index.php`.

---

## 1. الصلاحيات الإدارية المستخدمة (RBAC)

| الصلاحية | النطاق |
| --- | --- |
| `super_admin` (دور) | تجاوز كل الفحوص |
| `manage_settings` | صلاحية عامة تجتاز معظم فحوص الإعدادات |
| `manage_android_app` | هوية التطبيق، المظهر، الأقسام، عناصر الرئيسية، خريطة المقاعد، سياسات عرض الأسعار |
| `manage_android_connection` | **الاتصال والمزامنة:** روابط API، قائمة المضيفين الموثوقين، مهلات الاتصال، إعادة المحاولة، وفترة المزامنة + اختبار الاتصال |
| `manage_app_versions` | الإصدارات، التحديث الإجباري/الاختياري، وسجل الإصدارات التاريخية وبصمات APK |
| `manage_error_reports` | استعراض وبحث وتحديث حالات سجل أخطاء التطبيق |
| `manage_registration_settings` | إعدادات التسجيل وسياسة كلمة المرور |
| `manage_passenger_fields` | حقول المسافرين الديناميكية |
| `manage_visa_types` | أنواع التأشيرات |
| `manage_passport_rules` | قواعد رقم الجواز |
| `manage_ticket_templates` | قوالب التذاكر |
| `manage_trusted_devices` | الأجهزة الموثوقة |
| `manage_users` | جلسات المستخدمين وأمن الجلسات |

> **أمن العمليات:** جميع عمليات الكتابة (`POST`/`PUT`/`DELETE`) تتطلب **جلسة مشرف + رمز CSRF** (`X-CSRF-Token`)، وتُسجَّل الفروقات (قبل/بعد + سبب التعديل عند توفره) في جدول `audit_logs` دون أي أسرار.

---

## 2. تبويبات «إدارة تطبيق Android» (`admin/android_app.php`) — 12 تبويبًا

| # | التبويب | الوظيفة | مسارات API | الصلاحية |
| --- | --- | --- | --- | --- |
| 1 | **ملخص التطبيق** (`overview`) | عرض رقم المراجعة `config_revision`، حالة الصيانة، آخر اختبار اتصال، آخر مزامنة عميل، وإحصائيات الأخطاء | `GET admin/android-app/overview` | `manage_android_app` |
| 2 | **الهوية والمظهر** (`identity`) | اسم التطبيق، الوصف، الشعار، شاشة البداية، الألوان، سياسة الوضع الليلي (`user_choice` / `system` / `force_dark` / `force_light`)، الخط، اتجاه العرض (`auto` / `rtl` / `ltr`)، وبيانات الدعم | `GET/PUT admin/android-app` | `manage_android_app` *(دون حقول الاتصال)* |
| 3 | **السياسات والأسعار** (`policies`) | إعدادات التسجيل وسياسة كلمة المرور، عناصر عرض الرحلات (يصل للتطبيق عبر `publicDisplaySettings()` وتُصفَّى العمولات/التكاليف في مسارات الرحلات العامة، وتُسجَّل التعديلات عبر `AuditLogger`)، إظهار الرسوم/الخصومات/الضرائب، ورابط إعدادات OTP | `admin/settings/registration`، `admin/trip-display-settings`، `PUT admin/android-app` | `manage_registration_settings` / `manage_settings` / `manage_android_app` |
| 4 | **الأقسام** (`sections`) | إظهار/إخفاء وترتيب أقسام التطبيق (الرئيسية والقائمة الجانبية) واشتراط الدخول | `admin/android-app/sections` (`GET/POST/PUT/DELETE`، `/reorder`، `/{id}/toggle`) | `manage_android_app` |
| 5 | **الصفحة الرئيسية** (`home`) | إدارة البانرات والنصوص والروابط السريعة وترتيبها | `admin/android-app/home-elements` (`GET/POST/PUT/DELETE`، `/reorder`، `/{id}/toggle`) | `manage_android_app` |
| 6 | **خريطة المقاعد** (`seat-map`) | نمط وقالب خريطة المقاعد، الاتجاه، إظهار الأسعار والجنس والأسطورة، وتنسيق ترقيم المقاعد | `GET/PUT admin/android-app` | `manage_android_app` |
| 7 | **الاتصال والمزامنة** (`connection`) | إدارة روابط API الإنتاجي/التجريبي/الاحتياطي/التطويري (**HTTPS إلزامي على الكل**)، قائمة المضيفين الموثوقين (ترفض الخاص/القديم وتحفظ `hayyansaffer.mihosting.site`)، مهلات الاتصال (5–120ث / 5–300ث)، عدد إعادة المحاولات (0–3)، فاصل المزامنة (1–1440 د)، واختبار الاتصال الآمن | `GET/PUT admin/android-app`، `POST admin/android-app/test-connection` | **`manage_android_connection`** *(مطلوب لحقول الاتصال والاختبار)* |
| 8 | **الإصدارات** (`versions`) | تحديد الإصدار الحالي والحد الأدنى (اسم + `build number`)، نوع التحديث، رابط التحديث، بصمات `apk_sha256` و`apk_signer_sha256`، وإدارة سجل الإصدارات التاريخية وتعطيل أي إصدار (يرجع `409 DUPLICATE_RELEASE` عند التكرار) | `GET/PUT admin/android-app/versions`، `GET/POST admin/android-app/releases`، `POST .../releases/{id}/toggle` | `manage_app_versions` |
| 9 | **سجل الإعدادات والتصنيف** (`registry`) | جدول مرجعي قابل للبحث يعرض كل إعداد ومستوى تطبيقه (`فوري` / `بعد إعادة التحميل` / `يتطلب APK جديد` / `حساس بصلاحية خاصة`) ويعرض القيم الفارغة `—` | `GET admin/android-app/registry` | `manage_android_app` |
| 10 | **التغييرات والتراجع** (`history`) | سجل التعديلات قبل/بعد مع إمكانية **التراجع** لأي مراجعة سابقة أو **استعادة الإعدادات الافتراضية** الآمنة *(يُستثنى من الاستعادة التلقائية أعمدة الاتصال الحساسة)* | `GET admin/android-app/history`، `POST admin/android-app/rollback`، `POST admin/android-app/reset-defaults` | `manage_android_app` *(وأعمدة الاتصال معزولة لصلاحية `manage_android_connection`)* |
| 11 | **سجل الأخطاء** (`errors`) | استعراض أخطاء التطبيق مع **بحث نصي** (`:q1..:q5`) وتصفية حسب الحالة وتحديث الحالة (`new` / `reviewing` / `fixed` / `unreproducible`) | `GET admin/error-reports?search=...`، `/stats`، `PUT /{id}/status` | `manage_error_reports` |
| 12 | **مصمم التطبيق المرئي** (`builder`) | محرر مرئي ثلاثي الأجزاء (مكتبة عناصر، معاينة هاتف Android تفاعلية بالسحب والإفلات وتبديل المقاس 320/360/410px ووضع تحرير/معاينة، ولوحة خصائص سياقية) مع دورة **مسودة → نشر → أرشفة → سجل إصدارات وتراجع** لـ 12 شاشة حقيقية (مع حماية الشاشات الحساسة `core_protected`) | `GET admin/android-app/builder`، `PUT .../builder/draft`، `POST .../builder/publish`، `POST .../builder/rollback` *(والعام: `GET settings/android-app/layouts` + داخل `sync`)* | `manage_android_app` *(أو `manage_settings` / `super_admin`)* |

---

## 3. إدارة الاتصال الديناميكي الآمن (على مستويين)

1. **المستوى الأول (المدمج داخل التطبيق):** `https://hayyansaffer.mihosting.site/api/v1/` — يُحفظ دائمًا كمضيف موثوق ومرجع أمان أخير لمنع انقطاع التطبيق عن الخدمة.
2. **المستوى الثاني (الديناميكي من اللوحة):**
   - أدخل عنوان API الإنتاجي أو التجريبي أو الاحتياطي أو التطويري بصيغة **`https://`** فقط في تبويب «الاتصال والمزامنة».
   - أضف المضيف في قائمة **`trusted_api_hosts`** (يُمنع أي مضيف غير موثوق أو عنوان IP خاص أو محجوز أو قديم مثل `localhost` / `100.88.166.4` / `10.0.2.2` / `rihla.kesug.com` أو `http://`، ويبقى `hayyansaffer.mihosting.site` محفوظًا دائمًا).
   - اضغط **اختبار الاتصال** للتحقق من نجاح `health` قبل الحفظ (يفحص الخادم سجلات DNS **IPv4 وIPv6 `AAAA`** ويحجب SSRF ويعطّل إعادة التوجيه).
   - عند تطبيق Android: يفحص العنوان الجديد عبر `health` ويتحقق صراحةً من `"success": true` وعدم وجود HTML (لحماية التطبيق من بوابات captive portal)، ويحفظ آخر عنوان سليم (`last_known_good`). إذا تعذر الاتصال عند التشغيل، يتراجع تلقائيًا إلى آخر عنوان سليم ثم الاحتياطي ثم العنوان المدمج.

---

## 4. كيف تعمل المزامنة والتخزين المحلي في التطبيق

- يستدعي التطبيق المسار الموحّد:
  `GET settings/android-app/sync?since_revision=<REV>&current=<VERSION>&build=<BUILD>`
- إذا لم تتغير المراجعة (`up_to_date = true`)، يعود الخادم برد خفيف دون إعادة إرسال البيانات.
- عند تغيّر المراجعة، يحفظ التطبيق الحزمة محليًا ويعرضها فورًا عند الفتح دون اتصال (`CACHED_OFFLINE`) ثم يزامن في الخلفية عند استعادة الشبكة أو عودة التطبيق للواجهة (`ON_RESUME`) وفق `sync_interval_minutes`.
- إن تعامل التطبيق مع خادم قديم لا يوفر `/sync`، يرجع تلقائيًا إلى المسارات الفردية السابقة بسلاسة.

---

## 5. أقسام الإعدادات المرتبطة في `admin/settings.php`

| القسم | الرابط | مسارات API |
| --- | --- | --- |
| الحجوزات وحقول المسافر | `admin/settings.php?section=bookings` | `admin/passenger-fields`، `admin/visa-types`، `admin/passport-rules` |
| العملاء والأجهزة | `admin/settings.php?section=customers` | `admin/settings/registration`، `admin/trusted-devices`، `admin/security/settings` |
| قوالب التذاكر | `admin/settings.php?section=ticket` | `admin/ticket-templates` |

---

## 6. سياسة التعديلات والأثر على قاعدة البيانات

- كل تعديل في `admin/android_app.php` يزيد رقم `config_revision` في `android_app_settings` تلقائيًا.
- تُحفظ لقطات التعديل قبل/بعد داخل `audit_logs` القائم (دون إنشاء جداول مكررة أو تسجيل أسرار).
- سجل الإصدارات التاريخية يُحفظ في `android_app_releases`، وتعطيل أي إصدار يمنع تفعيل التحديث الإجباري له فورًا لدى المستخدمين.
- لا تمس أي شاشة هنا منطق الحسابات المالية أو العمولات أو الأرصدة.
