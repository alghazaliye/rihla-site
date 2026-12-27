# تقرير اختبار التكامل الفعلي النهائي — منصة «هيا نسافر HAYYA NSAFFER»

> **تاريخ التنفيذ:** 2026-12-27  
> **النطاق:** التحقق الفعلي (قراءة فقط على الإنتاج دون أي تعديل أو حجز أو دفع) + فحص البيئة + تدقيق الشيفرة + التحقق من وجود المصمم المرئي (Visual App Builder).  
> **الخادم الإنتاجي المفحوص (قراءة فقط `GET`):** `https://hayyansaffer.mihosting.site/api/v1/index.php`  
> **معرّف تطبيق Android:** `com.aistudio.rihla.v2k9mx` (`versionName = "1.1"`, `versionCode = 2`)

---

## ملخص تنفيذي صريح

- **ما ثبت فعليًا عبر HTTP الحي (قراءة فقط):** واجهة API الإنتاجية تعمل (`Apache/2`, `HTTP/2 200`)، وتعيد البيانات العامة (الدول، المدن، الشركات، الرحلات، تفاصيل الرحلة، خريطة المقاعد، قنوات OTP، إعدادات التطبيق القديمة)، وتفرض المصادقة فعليًا (`401`) على المسارات المحمية.
- **الاكتشاف الأهم:** **التعديلات البرمجية الجديدة في المستودع المحلي غير منشورة بعد على الخادم الإنتاجي**؛ إذ أعاد الخادم الحي `HTTP 404 NOT_FOUND` للمسارات الجديدة (`settings/android-app/sync` و`admin/android-app/overview|registry|history|releases`)، وما زال `settings/android-app` يُرجع 13 مفتاحًا قديمًا فقط دون `config_revision` أو `dark_mode_policy` أو `trusted_api_hosts`.
- **القيود البيئية:** حاوية العمل لا تملك `php` أو `mysql`/`mariadb` أو `emulator` أو إنترنت لتنزيل حزمة Robolectric SDK 36؛ لذلك لا يمكن تشغيل `php -l` أو اختبار Migration/Rollback على Staging أو تشغيل التطبيق على محاكي/جهاز فعلي من داخل هذه البيئة.
- **المصمم المرئي بالسحب والإفلات (Visual App Builder):** **غير منفَّذ** داخل «إدارة تطبيق Android». الموجود حاليًا نماذج إدارة ورفع صور ومعاينة صورة فقط، وليس مصممًا مرئيًا داخل إطار هاتف بالسحب والإفلات.

---

## 1. جرد البيئة الفعلية وإعدادات Staging

| الأداة / المورد | الحالة الفعلية في الحاوية | التفاصيل |
| --- | --- | --- |
| `php` CLI | **غير متوفر (MISSING)** | لا يمكن تشغيل `php -l` أو استعلام إصدار PHP الفعلي |
| `mysql` / `mariadb` / `mysqld` | **غير متوفر (MISSING)** | لا يمكن إنشاء أو تشغيل قاعدة بيانات Staging محلية |
| `sqlite3` | متوفر (`/opt/android/sdk/platform-tools/sqlite3`) | لا يدعم DDL الخاص بـ MariaDB (`ADD COLUMN IF NOT EXISTS`) |
| `curl` / `python3` | متوفران | استُخدما لاختبارات `GET` الحية الآمنة على الإنتاج |
| `node` | متوفر (`/usr/local/bin/node`) | v22.24.0 |
| `adb` | متوفر (`/opt/android/sdk/platform-tools/adb`) | `adb devices -l` أعاد **قائمة فارغة** (لا جهاز ولا محاكي متصل) |
| `emulator` / `docker` | **غير متوفر (MISSING)** | لا يمكن تشغيل محاكي Android أو حاوية MariaDB محليًا |
| `git` | متوفر (`/usr/bin/git`) | المجلد ليس مستودع Git (`fatal: not a git repository`) |
| الاتصال بالخادم الإنتاجي | **متاح** | استجابة `HTTP/2 200` من `https://hayyansaffer.mihosting.site/` |
| ملفات إعداد Staging | موجودة كقوالب فقط | `.env.example` (القيم `DB_DATABASE=rihla_test`, `APP_ENV=local`) و`config/config.php.example` (`host => 127.0.0.1`) — لم يُطبع أو يُلمس أي سر |

> **التزام الأمان:** لم يتم الاتصال بقاعدة بيانات الإنتاج، ولم يُنفَّذ أي ترحيل أو تعديل أو تسجيل دخول أو حجز أو دفع على الإنتاج.

---

## 2. نتائج اختبارات قاعدة البيانات وPHP

| البند | التصنيف | النتيجة والأدلة |
| --- | --- | --- |
| `php -l` على الملفات الـ 5 المعدَّلة | **متعذر بسبب قيود البيئة** | أداة `php` غير مثبتة في الحاوية. يجب تنفيذه على خادم PHP 8.2 |
| التحقق من إصدار PHP وMariaDB الفعلي | **متعذر بسبب قيود البيئة** | لا يوجد وصول CLI إلى خادم PHP/MariaDB ولا أداة محلية |
| اختبار Migration (`20261227_22_android_remote_control_sync.sql`) على Staging | **غير منفذ** | يحتاج قاعدة Staging فعلية تعمل بـ MariaDB 10.2.1+ / 10.4+ |
| اختبار Rollback بعد الترحيل | **غير منفذ** | لم يُنفَّذ على DB حية؛ التماثل 1-إلى-1 (24 عمودًا + `android_app_releases`) متحقَّق منه ساكنًا فقط |
| التحقق من توافق SQL مع إصدار DB الحقيقي | **غير منفذ** | تحذير مؤكد: الترحيل يستخدم `ADD COLUMN IF NOT EXISTS` الخاص بـ **MariaDB** ولا يعمل على MySQL 8.0 |
| التحقق من سلامة البيانات وعدم التكرار | **غير منفذ** | يعتمد على تنفيذ Staging الفعلي |

> **وضوح صريح:** نجاح التدقيق الساكن في الجولة السابقة (`BALANCED OK`، تماثل SQL، `87/87` JVM) **لا يُعد** نجاحًا لتنفيذ PHP أو MariaDB الفعلي.

---

## 3. نتائج اختبار التكامل الفعلي بين Android وAPI (قراءة فقط + مراجعة الكود)

### أ. اختبارات `GET` الحيّة المنفّذة فعليًا على `https://hayyansaffer.mihosting.site/api/v1/index.php`

| المسار / التدفق | HTTP | النتيجة الفعلية | التصنيف |
| --- | --- | --- | --- |
| `health` | `200` | `success=true`, `service=bus-booking-api`, `version=v1`, يرجع `csrf_token` وCookie `HttpOnly; Secure; SameSite=Lax` | **مكتمل ومختبر فعليًا** |
| `countries` | `200` | `success=true`, `items_count=4` | **مكتمل ومختبر فعليًا** |
| `cities&country_id=1` | `200` | `success=true`, `items_count=8` | **مكتمل ومختبر فعليًا** |
| `companies` (شركات النقل) | `200` | `success=true`, `items_count=3` (ومربوط في `RihlaApiService.getCompanies()` و`RihlaRepository`) | **مكتمل ومختبر فعليًا** |
| `trips/upcoming&limit=2` | `200` | `success=true`, `items_count=2` (عينة `id=77`, `segment_id=2`, `صنعاء ← جده`) | **مكتمل ومختبر فعليًا** |
| `trips/search` (بدون مدخلات) | `422` | `VALIDATION_ERROR` («تحقق من مدينة الانطلاق والوصول وتاريخ السفر.») | **مكتمل ومختبر فعليًا** |
| `trips/search&origin_city_id=6&destination_city_id=15&date=2026-12-27` | `200` | `success=true`, `items_count=0` (استجابة سليمة لزوج مدن بلا رحلة في التاريخ) | **مكتمل ومختبر فعليًا** |
| `trips/77` (تفاصيل الرحلة) | `200` | `success=true`, يعيد كائن `item` — **ملاحظة أمنية مهمة بالأسفل** | **مكتمل ومختبر فعليًا** *(مع ملاحظة أمنية)* |
| `trips/77/seats` (بدون `segment_id`) | `422` | `VALIDATION_ERROR` («معرّف المسار الفرعي مطلوب.») | **مكتمل ومختبر فعليًا** |
| `trips/77/seats&segment_id=2` | `200` | `success=true`, `items_count=52` مقعدًا بالمفاتيح `column_code, id, is_booked, seat_code, seat_gender, seat_is_available, seat_row, seat_type` | **مكتمل ومختبر فعليًا** |
| `auth/otp/channels` | `200` | `success=true`, **`channels=[]`** (لا توجد قناة OTP مفعّلة حاليًا على الخادم الحي) | **مكتمل جزئيًا** *(المسار يعمل لكن لا قنوات مفعلة)* |
| `settings/registration` | `200` | `success=true`, يعيد `settings` | **مكتمل ومختبر فعليًا** |
| `app/status` | `200` | `success=true`, يعيد `app_name, maintenance_mode, maintenance_message, server_time_utc, trusted_device_policy` (**بدون `config_revision` على الإنتاج بعد**) | **مكتمل جزئيًا** *(نسخة قديمة منشورة)* |
| `app/version&current=1.1&build=2` | `200` | `success=true`, يعيد `version` | **مكتمل ومختبر فعليًا** |
| `settings/android-app` | `200` | `success=true`, **13 مفتاحًا قديمًا فقط** (بدون `config_revision`, `dark_mode_policy`, `force_direction`, `trusted_api_hosts`) | **مكتمل جزئيًا** *(نسخة قديمة منشورة)* |
| `settings/android-app/sections` | `200` | `success=true`, `items_count=6` (`home, trips, bookings, tickets, saved_passengers, profile`) | **مكتمل ومختبر فعليًا** |
| `settings/android-app/home` | `200` | `success=true`, `items_count=3` | **مكتمل ومختبر فعليًا** |
| `settings/android-app/sync&since_revision=0&current=1.1&build=2` | **`404`** | `NOT_FOUND` («المسار المطلوب غير موجود.») — يثبت أن التحديث الجديد **غير منشور على الإنتاج** | **غير منفذ على الإنتاج** |
| `trip-display-public` | `200` | `success=true`, يعيد `show_price_change_badge` فقط | **مكتمل ومختبر فعليًا** |
| `payment-options` | `200` | `success=true`, يعيد `banks, gateway, settings, tax` | **مكتمل ومختبر فعليًا** |
| `auth/me` (بلا جلسة) | `401` | `AUTH_REQUIRED` | **مكتمل ومختبر فعليًا (حماية المصادقة)** |
| `bookings` / `tickets` / `notifications` (بلا جلسة) | `401` | `UNAUTHORIZED` | **مكتمل ومختبر فعليًا (حماية المصادقة)** |
| `admin/android-app` / `admin/error-reports` (بلا جلسة) | `401` | `UNAUTHORIZED` | **مكتمل ومختبر فعليًا (حماية المصادقة)** |
| `admin/android-app/overview|registry|history|releases` | **`404`** | `NOT_FOUND` — المسارات الإدارية الجديدة **غير منشورة بعد على الإنتاج** | **غير منفذ على الإنتاج** |

> **ملاحظة أمنية مكتشفة فعليًا على الإنتاج (`GET trips/77`):** المسار العام لتفاصيل الرحلة يعيد حقلي **`agent_commission_type`** و**`agent_commission_value`** بالإضافة إلى `company_phone` و`created_by` و`driver_id` دون مصادقة. لم يُعدَّل الإنتاج أو أي منطق مالي، ويُوصى بمراجعة تصفية الحقول العامة في `trips/{id}` على Staging أولًا.

### ب. حالة التدفقات الـ 12 المطلوبة للمستخدم (Android ↔ API)

| # | التدفق | الحالة الفعلية | السبب / الدليل |
| --- | --- | --- | --- |
| 1 | تسجيل الدخول وإنشاء الحساب | **مكتمل جزئيًا** | منفّذ في الكود (`RihlaRepository.login/register/registerWithUsername`) ومغطى بـ JVM؛ لم يُنفَّذ فعليًا لعدم وجود بيئة Staging وحساب اختبار (حُظر التعديل على الإنتاج) |
| 2 | التحقق OTP | **مكتمل جزئيًا** | منفّذ في الكود (`requestOtp/verifyOtp`) ومسار `auth/otp/channels` يعمل (`HTTP 200`)، لكن الخادم الحي يعيد **`channels=[]`** (لا قناة OTP مفعلة) |
| 3 | تحميل بيانات المستخدم | **مكتمل جزئيًا** | `auth/me` يحمي الوصول فعليًا (`401` بلا جلسة) ومنفّذ في الكود؛ يتطلب حساب اختبار على Staging |
| 4 | تحميل شركات النقل | **مكتمل ومختبر فعليًا** | `GET companies` -> `HTTP 200` (`3` شركات) ومرتبط في `RihlaApiService.getCompanies()` |
| 5 | البحث عن الرحلات | **مكتمل ومختبر فعليًا** | `GET trips/search` تحقّق من رفض المدخلات الناقصة (`422`) ومن الاستجابة الصحيحة (`200`) |
| 6 | عرض تفاصيل الرحلة | **مكتمل ومختبر فعليًا** | `GET trips/77` -> `HTTP 200` (`item`) مع ملاحظة كشف حقول العمولة العامة |
| 7 | عرض المقاعد وحالتها | **مكتمل ومختبر فعليًا** | `GET trips/77/seats&segment_id=2` -> `HTTP 200` (`52` مقعدًا بحالتها ومفاتيحها) |
| 8 | إنشاء حجز تجريبي غير مالي | **غير منفذ** | لم يُنفَّذ على الإنتاج احترامًا لشرط «لا تنشئ حجوزات حقيقية»، ولا توجد بيئة Staging DB منفصلة في هذه الحاوية |
| 9 | عرض التذكرة والحجوزات | **مكتمل جزئيًا** | المساران محميان فعليًا (`401`) ومنفّذان في `RihlaRepository`؛ يحتاجان حساب اختبار على Staging |
| 10 | تحديث الملف الشخصي | **مكتمل جزئيًا** | منفّذ في الكود (`updateProfile`, `uploadProfileImage`)؛ يحتاج جلسة اختبار على Staging |
| 11 | الإشعارات | **مكتمل جزئيًا** | `GET notifications` محمي فعليًا (`401`) ومنفّذ في الكود؛ يحتاج جلسة اختبار على Staging |
| 12 | تسجيل الخروج وإدارة الجلسات | **مكتمل جزئيًا** | مسارات `auth/logout` و`auth/me/sessions` و`revoke` و`revoke-others` موجودة في `api/v1/index.php` و`RihlaApiService.kt`؛ تحتاج جلسة اختبار على Staging |

---

## 4. تدقيق علامات التبويب الـ 11 في لوحة إدارة تطبيق Android

**الحقيقة من فحص الكود المباشر:**
- **الحفظ في قاعدة البيانات ومصدر التخزين:** جميع التبويبات مرتبطة بخدمات PHP حقيقية تكتب إلى `android_app_settings`, `android_app_versions`, `android_app_releases`, `android_app_sections`, `android_app_home_elements`, `android_app_error_reports` و`audit_logs`.
- **الصلاحيات من جهة الخادم (RBAC) وCSRF:** جميع مسارات الإدارة تتحقق من `requirePermissions(...)` (معزولة `manage_android_connection` عن `manage_android_app` و`manage_app_versions` و`manage_error_reports` و`manage_settings` لـ `trip-display-settings`)، وعمليات الكتابة تفرض `Security::assertCsrf()`.
- **التسجيل في `audit_logs`:** مؤكد برمجيًا في:
  - `AndroidAppSettingsService.php` (الأسطر 254، 279، 342، 420، 604)
  - `AndroidAppVersionService.php` (الأسطر 172، 307، 340)
  - `AndroidErrorReportService.php` (السطر 112)
  - `AndroidAppSectionService.php` (الأسطر 51، 67، 78، 88، 107، 137، 152، 190، 201، 211، 229)
  - `RegistrationSettingsService.php` (السطر 63)
  - **ثغرة توثيقية صغيرة مكتشفة:** **`TripDisplaySettingsService.php` لا يستدعي `AuditLogger`** عند تعديل إعدادات عرض الرحلات.
- **التنفيذ الفعلي على الإنتاج الآن:** التبويبات القديمة (`identity`, `sections`, `home`, `errors`) تملك مساراتها حيّة ومحمية بـ `401`، لكن **التبويبات/المسارات الجديدة (`overview`, `registry`, `history`, `releases`, `sync`) غير منشورة بعد على الإنتاج (`404`)**. لذلك يُصنَّف التحقق الحي الشامل من حفظ وتحميل جميع التبويبات الـ 11 على قاعدة Staging بأنه **مكتمل جزئيًا (مبرمج + مختبر DOM محليًا، ولم يُختبر حيًا على DB Staging)**.

---

## 5. الاتصال الديناميكي والعمل دون إنترنت

- **في الكود واختبارات JVM (87/87):** **مكتمل ومختبر فعليًا على مستوى الوحدة** — HTTPS إلزامي على جميع حقول الروابط الأربعة، فحص SSRF مع `DNS_AAAA`، رفض العناوين الخاصة والقديمة، تشديد فحص `health` لرفض HTML، التراجع التلقائي إلى `last_known_good` ثم الاحتياطي ثم `https://hayyansaffer.mihosting.site/api/v1/`، حارس `syncInFlight` (`AtomicBoolean`) لمنع تكرار المزامنة، والعودة التلقائية للمسارات القديمة عند `404` (وهو ما يحدث فعليًا مع الإنتاج الحالي!).
- **اختبار تغيير الإعداد فعليًا من لوحة التحكم الحية على خادم Staging:** **غير منفذ** (لعدم وجود Staging وعدم نشر التحديث على الإنتاج).

---

## 6. اختبارات Android: Robolectric والمحاكي/الجهاز

| الاختبار | التصنيف | الدليل الفعلي |
| --- | --- | --- |
| اختبارات JVM النقية (7 أصناف) | **مكتمل ومختبر فعليًا (87/87)** | موثقة في الجولة السابقة (`CustomerApiExtensionsTest` 22، `RihlaDomainAndMappingTest` 17، `RihlaViewModelsTest` 15، `RemoteControlAndSyncTest` 15، `RihlaApiContractTest` 13، `HybridRihlaRepositoryTest` 4، `ExampleUnitTest` 1) |
| `ExampleRobolectricTest` | **متعذر بسبب قيود البيئة (فاشل)** | أُعيد تشغيله فعليًا الآن وتكرّر نفس الخطأ: `java.lang.AssertionError at MavenArtifactFetcher.java:129 -> ExecutionException -> IOException at HttpURLConnection.java:2034` (تعذّر تنزيل الاعتماد الخارجي لـ SDK 36). **لم يُحذف الاختبار ولم يُزيَّف نجاحه.** |
| تشغيل التطبيق على محاكي/جهاز Android | **متعذر بسبب قيود البيئة** | `emulator` غير مثبت و`adb devices -l` أعاد قائمة أجهزة فارغة |

---

## 7. المصمم المرئي بالسحب والإفلات (Visual App Builder) — تحقق مستقل

- **النتيجة الصريحة:** **غير منفذ (NOT IMPLEMENTED)**.
- **الدليل من الفحص الفعلي للكود:**
  - داخل `admin/android_app.php` و`assets/js/admin-android-app.js`: **لا يوجد** إطار هاتف تفاعلي، **لا توجد** مكتبة عناصر قابلة للسحب والإفلات (`draggable="true"` عددها صفر في `admin-android-app.js`)، **لا توجد** لوحة خصائص مرئية مرتبطة بعناصر الشاشة، ولا مسار حفظ/نشر مسودة تصميم (Draft/Publish) لمصمم مرئي.
  - الموجود فقط في `admin-android-app.js`: نماذج تقليدية، رفع ومعاينة صور ثابتة (`data-image-preview`, `data-home-image-preview`)، وإدارة قائمة الأقسام وعناصر الرئيسية (بنفس أسلوب الجداول/النماذج).
  - نتائج `draggable="true"` الوحيدة في المشروع موجودة داخل `assets/js/app.js` وتخص **أقسام CMS للموقع الإلكتروني** (السطر 4186) و**مصمم خريطة مقاعد الحافلة** (الأسطر 5358–5370)، وليست مصممًا مرئيًا لتطبيق Android.
  - لن يُعتبر ذلك بديلًا عن المصمم المرئي المطلوب.

---

## 8. جدول التصنيف النهائي الشامل

1. **مكتمل ومختبر فعليًا:**
   - فحص `GET` الحي لقراءة البيانات العامة من الإنتاج (`health`, `countries`, `cities`, `companies`, `trips/upcoming`, `trips/search`, `trips/77`, `trips/77/seats&segment_id=2`, `auth/otp/channels`, `settings/registration`, `trip-display-public`, `payment-options`, `settings/android-app`, `sections`, `home`, `app/status`, `app/version`).
   - التحقق الحي من فرض المصادقة (`401`) على المسارات المحمية.
   - اختبارات Android JVM النقية (`87/87`) + بناء `compile_applet`.
   - فحص JS (`15/15`) + محاكاة DOM للتبويبات الـ `11` وXSS.
2. **مكتمل جزئيًا:**
   - تدفقات المستخدم التي تتطلب جلسة/حساب اختبار (`login`, `register`, `otp`, `me`, `bookings`, `tickets`, `profile`, `notifications`, `logout/sessions`) — مبرمجة ومحمية لكن لم تُختبر حيًا على Staging.
   - `auth/otp/channels` يعمل لكن `channels=[]` على الإنتاج.
   - `TripDisplaySettingsService.php` لا يكتب في `audit_logs`.
   - إعدادات الاتصال الديناميكي والمزامنة المرقّمة جاهزة محليًا لكن غير منشورة بعد على الإنتاج.
3. **متعذر بسبب قيود البيئة:**
   - `php -l` ومعرفة إصدار PHP/MariaDB الفعلي (`php` و`mysql`/`mariadb` غير متوفرين).
   - `ExampleRobolectricTest` (فشل تنزيل حزمة SDK 36 من الشبكة: `MavenArtifactFetcher`).
   - تشغيل التطبيق على محاكي/جهاز Android (`emulator` غير متوفر و`adb devices` فارغ).
   - عمليات Git (`fatal: not a git repository`).
4. **غير منفذ:**
   - **المصمم المرئي بالسحب والإفلات (Visual App Builder)** لتطبيق Android.
   - نشر التحديثات المحلية (`settings/android-app/sync` والمسارات الإدارية الجديدة) على Staging/Production.
   - تنفيذ ملف الترحيل `20261227_22` واختبار Rollback على قاعدة بيانات MariaDB Staging حقيقية.
   - اختبار إنشاء حجز تجريبي غير مالي فعليًا على قاعدة Staging.

---

## 9. ما يحتاج إلى تدخل يدوي منك (بأمان ودون المساس بالإنتاج)

1. **إنشاء بيئة Staging منفصلة** على استضافة PHP 8.2 + MariaDB 10.4+ بقاعدة بيانات اختبار منسوخة عن البنية (`rihla_staging`) وبملف `.env`/`config/config.php` منفصل تمامًا عن الإنتاج.
2. **تنفيذ الفحوص الفعلية على Staging:**
   ```bash
   php -v && php -l includes/AndroidAppSettingsService.php includes/AndroidAppVersionService.php includes/AndroidErrorReportService.php includes/TripDisplaySettingsService.php api/v1/index.php
   mysql -u <USER> -p -e "SELECT VERSION();"
   mysql -u <USER> -p rihla_staging < database/migrations/20261227_22_android_remote_control_sync.sql
   mysql -u <USER> -p rihla_staging < database/migrations/20261227_22_android_remote_control_sync_rollback.sql
   mysql -u <USER> -p rihla_staging < database/migrations/20261227_22_android_remote_control_sync.sql
   ```
3. **تنفيذ اختبارات المستخدم النهائي على Staging** بحساب اختبار غير إنتاجي للتحقق من: التسجيل، الدخول، OTP (بعد تفعيل قناة اختبار)، الحجز التجريبي، التذكرة، تعديل الملف الشخصي، الإشعارات، الجلسات، وحفظ جميع التبويبات الـ 11 مع مراجعة `audit_logs`.
4. **مراجعة الملاحظتين الأمنيتين قبل نشر Production:**
   - إخفاء حقول `agent_commission_type` و`agent_commission_value` (والتحقق من الحاجة لإظهار `company_phone` / `created_by` / `driver_id`) من الاستجابة العامة لـ `GET trips/{id}`.
   - إضافة `AuditLogger` داخل `TripDisplaySettingsService.php` عند تحديث إعدادات عرض الرحلات.
5. **تشغيل `ExampleRobolectricTest` والتطبيق على جهاز/محاكي** من جهاز تطوير متصل بالإنترنت ومثبّت عليه Android Studio.
6. **تحديد الأولوية للمصمم المرئي (Visual App Builder):** إذا رغبت بتنفيذه فعليًا لاحقًا، يُبنى كوحدة مستقلة داخل `admin/android_app.php` (إطار هاتف تفاعلي، مكتبة عناصر قابلة للسحب والإفلات، لوحة خصائص، مسودة/نشر/تراجع، ومخطط JSON يقرأه تطبيق Android ديناميكيًا).

*(لم يتم تعديل أي ملف إنتاجي أو مالي أو حذف أي اختبار أو دمج في `main`.)*
