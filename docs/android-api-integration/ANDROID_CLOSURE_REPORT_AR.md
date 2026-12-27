# تقرير إغلاق التحقق والاختبارات — تكامل تطبيق Android مع منصة «هيا نسافر»

> **تاريخ الإغلاق:** 2026-12-27  
> **الخادم الإنتاجي المعتمد:** `https://hayyansaffer.mihosting.site/api/v1/` (`index.php?route=...`)  
> **تطبيق Android:** `com.aistudio.rihla.v2k9mx` (`versionName = "1.1"`, `versionCode = 2`)  
> **منهجية التصنيف في هذا التقرير:**  
> - **ناجح (Passed):** نُفّذ فعليًا في هذه البيئة وأخرج نتيجة سليمة موثقة.  
> - **فاشل (Failed):** نُفّذ فعليًا وانتهى بفشل موثق (مع السبب الجذري).  
> - **متعذّر بيئيًا (Blocked by Env):** الأداة أو الصلاحية غير موجودة في حاوية البناء.  
> - **غير منفَّذ (Not Executed):** يعتمد على خادم خارجي/قاعدة بيانات حية لم يتم الوصول إليها.

---

## 1. فحوصات JavaScript ومصدر تحذير البناء السابق

- **الحالة:** **ناجح**
- **الفحص النحوي (`node --check` على Node.js v22.24.0):** اجتازت جميع ملفات JS الـ **15** في المشروع بنجاح (`0` أخطاء)، بما فيها `assets/js/admin-android-app.js`.
- **تفسير التحذير السابق (`unclosed '[' from line 33`):** لم يكن خطأ JavaScript حقيقيًا، بل ناتجًا عن فحص أقواس بدائي بـ Python تعثّر داخل التعبير النمطي `const esc = (v) => String(v ?? '').replace(/[&<>'"]/g, ...)` في السطر 33.
- **الإصلاح الفعلي المنفَّذ:** في `assets/js/admin-android-app.js` (السطران 872–873) تمت إضافة حارس `item.current_value !== null && typeof item.current_value === 'object'` (ولـ `default_value`) حتى لا تُعرض القيمة `null` كنص حرفي `null` في سجل الإعدادات بل كشرطة `—`.
- **اختبار التشغيل الفعلي في Node.js `vm`:** تم تشغيل `window.RihlaAndroidApp.render(host)` والنقر على جميع أزرار التبويبات الـ **11** ببيانات تحتوي حمولات XSS (`<script>`, `<img onerror>`, `<svg onload>`):
  - `TAB RENDER OK` لجميع التبويبات الـ **11**.
  - تحييد كامل لكل حمولات XSS.
  - تأكيد `REGISTRY null->em-dash: OK`.
  - التحقق من استدعاء **12** مسار `GET` مطابقًا للخادم.

---

## 2. حالة فحص PHP (`php -l`) والتدقيق الساكن البديل

- **حالة `php -l`:** **متعذّر بيئيًا** — أداة `php` غير مثبتة في هذه البيئة.
- **حالة التدقيق الساكن البديل (`python3` tokenizer-aware):** **ناجح (5/5)** — توازن تام (`BALANCED OK`)، صفر استدعاءات `var_dump` / `print_r`، وصفر معاملات مسمّاة مكررة (`:q`) داخل استعلامات `prepare()`.
- **الملفات الـ 5 المعدَّلة التي تتطلب تشغيل `php -l` يدويًا على خادم PHP 8.2:**
  1. `includes/AndroidAppSettingsService.php`
  2. `includes/AndroidAppVersionService.php`
  3. `includes/AndroidErrorReportService.php`
  4. `includes/TripDisplaySettingsService.php`
  5. `api/v1/index.php`
- **عيوب PHP حقيقية اكتُشفت وأُصلحت أثناء القراءة الفعلية للكود:**
  1. `includes/AndroidErrorReportService.php` (السطر 80): استبدال `:q` المكرر بمعاملات فريدة `:q1..:q5` لتفادي `SQLSTATE[HY093]` في MariaDB مع `ATTR_EMULATE_PREPARES=false`.
  2. `includes/AndroidAppVersionService.php` (السطور 222–302): التحقق من المدخلات الخام في `createRelease()` قبل التطبيع ومعالجة تكرار المفتاح الفريد `SQLSTATE 23000` بإرجاع HTTP `409 DUPLICATE_RELEASE` بدل `500`.
  3. `includes/AndroidAppSettingsService.php`: استبعاد `CONNECTION_COLUMNS` من `resetDefaults()` (السطر 269)، إضافة `isBlockedOrPrivateHostLiteral()` (السطر 753)، إضافة فحص DNS لـ IPv6 `DNS_AAAA` (السطران 793–794)، فرض `strictHttpsUrl()` على جميع روابط API الأربعة بما فيها `api_url_development` (السطر 874)، وحظر المضيفين الخاصين/القدامى في `normalizeHosts()` مع الإبقاء دائمًا على `hayyansaffer.mihosting.site` (السطر 1152).
  4. `includes/TripDisplaySettingsService.php` (السطر 42): إضافة `publicDisplaySettings()` وربطها في `api/v1/index.php` (مسار `settings/android-app/sync`) لإرجاع الحقول العامة فقط دون التكلفة أو العمولة.

---

## 3. تدقيق ترحيلات قاعدة البيانات (SQL Migrations)

- **الحالة (التدقيق الساكن):** **ناجح**
- **الحالة (التنفيذ الحي على MariaDB):** **غير منفَّذ** (لا توجد أداة `mysql` أو `mariadb` في البيئة، و`sqlite3` الموجود لا يدعم DDL الخاص بـ MariaDB).
- **الملفان:**
  - `database/migrations/20261227_22_android_remote_control_sync.sql`
  - `database/migrations/20261227_22_android_remote_control_sync_rollback.sql`
- **نتائج الفحص:**
  - **تماثل 1-إلى-1 مؤكد:** الترحيل يضيف **24 عمودًا** (17 على `android_app_settings` + 7 على `android_app_versions`) وجدول **`android_app_releases`**؛ وملف التراجع يحذف بالضبط نفس الـ **24 عمودًا** ونفس الجدول (`Only in migration: set()`, `Only in rollback: set()`, `Table symmetry ok: True`).
  - **القابلية لإعادة التشغيل (Idempotency):** يستخدم `ADD COLUMN IF NOT EXISTS` و`CREATE TABLE IF NOT EXISTS` و`DROP COLUMN IF EXISTS` و`DROP TABLE IF EXISTS`.
  - **توافق المحرك (تحذير مهم قبل النشر):** صيغة `ADD COLUMN IF NOT EXISTS` مدعومة في **MariaDB 10.2.1+ / 10.4+**، ولا تعمل كما هي على **MySQL 8.0** القياسي.
  - **فحص التعارض مع 23 ملف ترحيل آخر:** لا يوجد تعارض جداول أو أعمدة لنفس الجداول؛ التطابق الوحيد هو اسم العمود `published_at` داخل جدولي CMS غير المرتبطين (`20261226_15` و`20261226_17`).
  - **ملاحظة الجداول الأساسية:** الجداول الأصلية `android_app_settings` و`android_app_versions` تُنشأ عبر `ensureTable()` في خدمات PHP (بعد حذف ملفات الترحيل الأقدم `20261219_03/04/09` في جلسة سابقة).

---

## 4. حالة اختبارات قاعدة البيانات الحية

- **الحالة:** **غير منفَّذ** / **متعذّر بيئيًا** — لا يوجد خادم `MariaDB` أو `MySQL` ولا بيانات اتصال داخل البيئة. لم تُختبر الاستعلامات فعليًا على قاعدة بيانات حقيقية ويجب اختبارها على Staging أولًا.

---

## 5. تدقيق أمان الاتصال الديناميكي

- **الحالة (الفحص البرمجي واختبارات JVM):** **ناجح**
- **أهم الضوابط المتحقَّق منها:**
  - **في Android (`NetworkConfig.kt` + `CustomerConfigRepositorySupport.kt`):**
    - منع أي عنوان غير `https://` أو مضيف غير مدرج في `trusted_api_hosts` أو ضمن القائمة المحظورة (`100.88.166.4`, `10.0.2.2`, `localhost`, `rihla.kesug.com`, `:8081`).
    - **إصلاح جديد:** تشديد فحص `probeAndAdoptCandidateBaseUrl()` ليتحقق صراحةً من `"success"\s*:\s*true` ويرفض أي صفحة HTML (إزالة الشرط المتساهل `|| resp.code == 200`).
    - **اختبار جديد:** `hydrateDynamicConnection and rollback never adopt untrusted or legacy or http hosts` (**ناجح**).
  - **في PHP (`AndroidAppSettingsService.php`):**
    - فحص HTTPS إلزامي على الحقول الأربعة، وحظر IP خاص/محجوز/قديم، وفحص DNS لـ **IPv4 وIPv6 `AAAA`**، وتعطيل إعادة التوجيه.
  - **فحص العناوين القديمة في المشروع (`grep`):** لا توجد عناوين نشطة؛ التواجد فقط في قوائم الحظر والاختبارات وملفات التوثيق/النسخ الاحتياطية القديمة (`database/backups/*`, `database/migrations/20261219_02_p0_fixes.sql`).

---

## 6. تدقيق التخزين المحلي والمزامنة دون اتصال

- **الحالة (الفحص البرمجي واختبارات JVM):** **ناجح**
- **التحسينات الموثّقة:**
  - `CustomerExtensionDtos.kt`: دعم `show_price_change_badge` في مسار التوافق القديم `parseTripDisplaySettings` إضافةً إلى `parseSyncBundle`.
  - `RihlaAppViewModel.kt`: إضافة حارس `AtomicBoolean` (`syncInFlight`) وتحديث مبكر لـ `lastRemoteConfigRefreshMs` لمنع تكرار طلبات المزامنة المتزامنة.
- **الاختبارات التي تثبت السلوك:**
  - `bootstrap loads cached config offline when health check fails` — **ناجح**.
  - `bootstrap rolls back failing dynamic URL and syncs successfully on retry` — **ناجح**.
  - `fetchRemoteConfig falls back to legacy endpoints when sync endpoint unavailable` — **ناجح**.
  - `parseTripDisplaySettings honors show_price_change_badge from PHP backend` — **ناجح**.
  - `refreshRemoteConfigIfStale deduplicates rapid back-to-back calls` — **ناجح**.
  - `offline cached session recovers and syncs newer revision when reconnected` — **ناجح**.

---

## 7. مصفوفة التبويبات الـ 11 والصلاحيات الفعلية (RBAC من `api/v1/index.php` و`admin/_layout.php`)

دخول صفحة `admin/android_app.php` محمي في `admin/_layout.php` (السطر 54) بصلاحية `manage_android_app`. جميع طلبات الكتابة (`POST/PUT/DELETE`) تتطلب `Security::assertCsrf()`.

| # | التبويب (`data-tab`) | الوظيفة | صلاحية الخادم الفعلية (`api/v1/index.php`) | مصدر البيانات | مسار API | الاختبارات | النتيجة |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | `overview` | ملخص المراجعة والصيانة وآخر اختبار اتصال والأخطاء | `manage_android_app` | `android_app_settings` + versions + errors | `GET admin/android-app/overview` | Node DOM + XSS | **ناجح (واجهة)** / API حي غير منفَّذ |
| 2 | `identity` | الاسم والوصف والشعار والألوان والوضع الليلي والاتجاه | `manage_android_app` | `android_app_settings` | `GET/PUT admin/android-app`, `POST .../media` | Node DOM + XSS + JVM Theme | **ناجح** |
| 3 | `policies` | التسجيل وكلمة المرور وعرض الرحلات وسياسة الأسعار | `manage_registration_settings` / **`manage_settings`** / `manage_android_app` | إعدادات الموقع + `trip_display` + `android_app_settings` | `admin/settings/registration`, `admin/trip-display-settings`, `PUT admin/android-app` | Node DOM + JVM `parseTripDisplaySettings` | **ناجح** *(تصحيح توثيق `manage_settings`)* |
| 4 | `sections` | إظهار/إخفاء وترتيب أقسام التطبيق | `manage_android_app` | `android_app_sections` | `GET/POST/PUT/DELETE admin/android-app/sections` (+ `reorder`, `toggle`) | Node DOM + XSS | **ناجح** |
| 5 | `home` | إدارة البانرات والنصوص والروابط السريعة | `manage_android_app` | `android_app_home_elements` | `GET/POST/PUT/DELETE admin/android-app/home-elements` (+ `media`, `reorder`, `toggle`) | Node DOM + XSS | **ناجح** |
| 6 | `seat-map` | نمط وقالب واتجاه وترقيم خريطة المقاعد | `manage_android_app` | `android_app_settings` | `GET/PUT admin/android-app` | Node DOM | **ناجح** |
| 7 | `connection` | روابط API (HTTPS فقط)، المضيفون الموثوقون، المهلات، المزامنة، الاختبار | **`manage_android_connection`** *(معزول أيضًا عن `resetDefaults`)* | `android_app_settings` | `GET/PUT admin/android-app`, `POST admin/android-app/test-connection` | Node DOM + JVM SSRF/URL/Retry | **ناجح** |
| 8 | `versions` | الإصدار الحالي/الأدنى و`build` وبصمات APK وسجل الإصدارات | `manage_app_versions` | `android_app_versions` + `android_app_releases` | `GET/PUT .../versions`, `GET/POST .../releases`, `POST .../releases/{id}/toggle` | Node DOM + XSS + فحص كود `23000 -> 409` | **ناجح** |
| 9 | `registry` | سجل الإعدادات المركزي والتصنيف والبحث | `manage_android_app` | `getRegistry()` | `GET admin/android-app/registry` | Node DOM (`null -> '—'`) | **ناجح** |
| 10 | `history` | سجل الفروقات والتراجع واستعادة الافتراضيات | `manage_android_app` | `audit_logs` + `android_app_settings` | `GET .../history`, `POST .../rollback`, `POST .../reset-defaults` | Node DOM + XSS | **ناجح** |
| 11 | `errors` | سجل أخطاء التطبيق مع البحث وتحديث الحالة | `manage_error_reports` | `android_error_reports` | `GET admin/error-reports`, `/stats`, `PUT /{id}/status` | Node DOM + XSS + فحص `:q1..:q5` | **ناجح** |

---

## 8. نتائج اختبارات Android وبناء التطبيق

- **`compile_applet`:** **ناجح** (`Build succeeded - the applet is compiled`).
- **اختبارات JVM النقية (`./gradlew :app:testDebugUnitTest --tests ...`):** **ناجح (87/87 — صفر أخطاء، صفر إخفاقات، صفر تخطي)** في 29 ثانية:
  - `CustomerApiExtensionsTest`: **22/22**
  - `RihlaDomainAndMappingTest`: **17/17**
  - `RihlaViewModelsTest`: **15/15**
  - `RemoteControlAndSyncTest`: **15/15** (بعد إضافة 4 اختبارات جديدة)
  - `RihlaApiContractTest`: **13/13**
  - `HybridRihlaRepositoryTest`: **4/4**
  - `ExampleUnitTest`: **1/1**

---

## 9. الاختبارات المتعذّرة أو الفاشلة والأسباب الدقيقة

| الاختبار / الأداة | التصنيف | السبب الدقيق / نص الخطأ |
| --- | --- | --- |
| `com.example.ExampleRobolectricTest` | **فاشل (قيد شبكة بيئي)** | `java.lang.AssertionError at MavenArtifactFetcher.java:129` -> `ExecutionException` -> `java.io.IOException at HttpURLConnection.java:2034` (بيئة البناء غير متصلة بالإنترنت لتنزيل حزمة `android-all` SDK 36). لم يُحذف الاختبار ولم يُزيَّف نجاحه. |
| `php -l` على ملفات PHP الـ 5 | **متعذّر بيئيًا** | أداة `php` غير مثبتة في الحاوية. |
| تنفيذ ترحيل MariaDB واختبارات SQL/API الحية | **غير منفَّذ** | لا يوجد `mysql`/`mariadb` ولا وصول لخادم Staging/Production من الحاوية. |
| `git status / branch / commit / push` | **متعذّر بيئيًا** | المجلد ليس مستودع Git (`fatal: not a git repository`). |

---

## 10. قائمة الملفات المعدَّلة والمضافة خلال هذا الإغلاق

**PHP / Backend:**
- `includes/AndroidAppSettingsService.php`
- `includes/AndroidAppVersionService.php`
- `includes/AndroidErrorReportService.php`
- `includes/TripDisplaySettingsService.php`
- `api/v1/index.php`

**Admin JS:**
- `assets/js/admin-android-app.js`

**Android:**
- `app/src/main/java/com/example/data/remote/dto/CustomerExtensionDtos.kt`
- `app/src/main/java/com/example/data/repository/CustomerConfigRepositorySupport.kt`
- `app/src/main/java/com/example/ui/viewmodel/RihlaAppViewModel.kt`
- `app/src/test/java/com/example/RemoteControlAndSyncTest.kt`

**التوثيق:**
- `docs/android-api-integration/ANDROID_ADMIN_INTEGRATION_REPORT_AR.md` (محدَّث)
- `docs/android-api-integration/ANDROID_ADMIN_CONTROL_GUIDE.md` (محدَّث)
- `docs/android-api-integration/ANDROID_CLOSURE_REPORT_AR.md` (جديد — هذا التقرير)

*(لم يُمس المنطق المالي أو العمولات أو الأرصدة أو `/flutter_app/`.)*

---

## 11. المخاطر المتبقية

1. **توافق MySQL 8.0 مقابل MariaDB:** ملف الترحيل يستخدم `ADD COLUMN IF NOT EXISTS` الخاص بـ MariaDB؛ يجب التحقق من نوع محرك الاستضافة قبل التنفيذ.
2. **صيغة PHP الفعلية وقت التشغيل:** رغم نجاح التدقيق الساكن `BALANCED OK`، لا يُغني عن تشغيل `php -l` فعلي على PHP 8.2.
3. **غياب اختبار تكامل حي على Staging:** لم تُختبر فعليًا استجابات `settings/android-app/sync` و`admin/android-app/*` مع قاعدة بيانات MariaDB حية وCSRF وجلسات المشرفين.
4. **صلاحية تبويب السياسات:** `admin/trip-display-settings` يتطلب `manage_settings`، لذا المستخدم الذي يحمل `manage_android_app` فقط سيرى رسالة رفض عند فتح ذلك القسم الفرعي ما لم يُمنح `manage_settings`.
5. **تحديث ذاكرة المتصفح المؤقتة:** يُنصح برفع معامل `?v=` في `admin/_layout.php` عند النشر لضمان تحميل النسخة الجديدة من `assets/js/admin-android-app.js`.

---

## 12. خطوات النشر الآمنة (Staging ثم Production)

1. **نسخة احتياطية كاملة** من قاعدة بيانات Staging/Production وملفات PHP قبل أي رفع.
2. **فحص صيغة PHP 8.2** للملفات الـ 5:
   ```bash
   php -l includes/AndroidAppSettingsService.php
   php -l includes/AndroidAppVersionService.php
   php -l includes/AndroidErrorReportService.php
   php -l includes/TripDisplaySettingsService.php
   php -l api/v1/index.php
   ```
3. **التحقق من محرك قاعدة البيانات** (يجب أن يكون MariaDB 10.2.1+ أو تعديل الصيغة قبل MySQL 8.0):
   ```sql
   SELECT VERSION();
   ```
4. **تنفيذ الترحيل على Staging أولًا:**
   ```bash
   mysql -u <USER> -p <STAGING_DB> < database/migrations/20261227_22_android_remote_control_sync.sql
   ```
5. **اختبار نقاط النهاية الحيّة** على Staging (دون إنشاء حجوزات أو مدفوعات حقيقية):
   - `GET /api/v1/index.php?route=health`
   - `GET /api/v1/index.php?route=settings/android-app/sync&since_revision=0&current=1.1&build=2`
   - فتح `admin/android_app.php` بحساب `super_admin` وحساب يملك `manage_android_app` فقط للتأكد من عزل `manage_android_connection` و`reset-defaults`.
6. **تشغيل `ExampleRobolectricTest`** من بيئة متصلة بالإنترنت (CI أو جهاز تطوير).
7. **بعد اجتياز Staging فقط:** كرّر الخطوات 1 و4 و5 على Production مع إبقاء ملف التراجع جاهزًا:
   ```bash
   mysql -u <USER> -p <PROD_DB> < database/migrations/20261227_22_android_remote_control_sync_rollback.sql
   ```
