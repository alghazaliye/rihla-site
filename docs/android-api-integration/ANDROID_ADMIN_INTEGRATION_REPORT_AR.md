# التقرير الشامل لتكامل تطبيق Android ولوحة إدارة التطبيق — منصة «هيا نسافر»

> **تاريخ التقرير:** 2026-12-27  
> **الخادم الإنتاجي المعتمد:** `https://hayyansaffer.mihosting.site/api/v1/` (`index.php?route=...`)  
> **معرّف تطبيق Android:** `com.aistudio.rihla.v2k9mx` (الإصدار `1.1` / `versionCode = 2`)  
> **الحالة:** تم استكمال التدقيق الفعلي وإصلاح 7 عيوب حقيقية في PHP/JS/Android وبناء تطبيق Android واجتياز **87/87** اختبار JVM و**15/15** فحص JS + محاكاة DOM لجميع التبويبات الـ 11، مع توثيق القيود البيئية غير المنفَّذة بصراحة كاملة أدناه. (انظر أيضًا تقرير الإغلاق: `ANDROID_CLOSURE_REPORT_AR.md`).

---

## أ. ملخص تنفيذي
تم ترقية منظومة «هيا نسافر» لتصبح لوحة **إدارة تطبيق Android** (`admin/android_app.php`) مركز التحكم الفعلي عن بُعد في التطبيق عبر ثلاثة محاور متكاملة دون إعادة بناء من الصفر ودون لمس المنطق المالي أو `/flutter_app/`:

1. **قاعدة البيانات والترحيل الآمن:** إضافة ترحيل إضافي (MariaDB 10.2.1+/10.4+ باستخدام `ADD COLUMN IF NOT EXISTS`) مع ملف تراجع (Rollback) متطابق 1-إلى-1 (24 عمودًا + جدول `android_app_releases`).
2. **الواجهات الخلفية ولوحة الإدارة:** ترقية `AndroidAppSettingsService.php` و`AndroidAppVersionService.php` و`AndroidErrorReportService.php` و`TripDisplaySettingsService.php` و`api/v1/index.php` بإضافة حزمة المزامنة المرقّمة `GET settings/android-app/sync` (مع `publicDisplaySettings()` دون تسريب التكلفة أو العمولة)، وسد ثغرات SSRF/RBAC (بما فيها `DNS_AAAA` و`api_url_development` و`resetDefaults`، واستبدال `:q` المكرر بـ `:q1..:q5`)، وترقية `assets/js/admin-android-app.js` إلى 11 تبويبًا عربيًا محميًا من XSS مع معالجة `null -> '—'` في سجل الإعدادات.
3. **تطبيق Android (Kotlin / Jetpack Compose):** تطبيق نظام الاتصال الديناميكي الآمن على مستويين، وتشديد فحص `health` لرفض استجابات HTML/البوابات الأسرية، ومنع تزامن المزامنة المكرر عبر `AtomicBoolean` (`syncInFlight`)، ودعم `show_price_change_badge` في مسار التوافق القديم، واحترام سياسات `dark_mode_policy` و`force_direction` القادمة من الخادم.

---

## ب. الجرد المعماري للملفات المعدَّلة والمضافة

### 1. قاعدة البيانات (SQL — إضافي وقابل للتراجع)
- `/database/migrations/20261227_22_android_remote_control_sync.sql`
- `/database/migrations/20261227_22_android_remote_control_sync_rollback.sql`

### 2. الخادم الخلفي وAPI (PHP 8.2)
- `/includes/AndroidAppSettingsService.php` — تفعيل `config_revision`، حزمة `syncBundle()`، الحماية ضد SSRF (HTTPS إلزامي على جميع حقول URL الأربعة بما فيها `api_url_development` + `isBlockedOrPrivateHostLiteral()` + فحص IPv6 `DNS_AAAA` + رفض المضيفين المحليين والقدامى في `normalizeHosts()` مع الإبقاء دائمًا على `hayyansaffer.mihosting.site` + تعطيل إعادة التوجيه)، استبعاد `CONNECTION_COLUMNS` من `resetDefaults()` لحماية RBAC، وتسجيل الفروقات قبل/بعد مع `_reason` في `audit_logs`.
- `/includes/AndroidAppVersionService.php` — دعم أرقام البناء (`latest_build_number` / `min_build_number`)، بصمات `apk_sha256` و`apk_signer_sha256`، ملاحظات الإصدار، التعطيل (`is_disabled`)، التحقق من المدخلات الخام في `createRelease()` قبل التطبيع ومعالجة `SQLSTATE 23000` بإرجاع `409 DUPLICATE_RELEASE` بدل 500، وفحص HTTPS لـ `update_url`.
- `/includes/AndroidErrorReportService.php` — فلتر البحث المهيّأ بمعاملات فريدة `:q1..:q5` (بدل تكرار `:q` الذي يكسر MariaDB مع `ATTR_EMULATE_PREPARES=false`).
- `/includes/TripDisplaySettingsService.php` — إضافة `publicDisplaySettings()` لإرجاع الحقول العامة فقط (`show_available_seats`, `show_bookings_button`, `show_price_change_badge`, `allow_agent_payment`, `allow_company_payment`, `allow_bank_transfer`) مع استبعاد التكلفة والعمولة صراحةً.
- `/api/v1/index.php` — إضافة المسارات العامة والإدارية المحمية بـ CSRF وRBAC، وربط `trip_display` في `settings/android-app/sync` بدالة `publicDisplaySettings()`.

### 3. لوحة إدارة التطبيق (JavaScript / Layout)
- `/assets/js/admin-android-app.js` — 11 تبويبًا عربيًا (RTL) محمية ضد XSS عبر `esc()`، مع إصلاح عرض القيم `null` في جدول السجل (`loadRegistry`) لتظهر `—` بدل `null`.
- `/admin/_layout.php` — تحميل `admin-android-app.js?v=20261227-01` للصفحة `android_app` المحمية بصلاحية `manage_android_app`.

### 4. تطبيق Android (Kotlin + Jetpack Compose)
- `/app/src/main/java/com/example/core/config/NetworkConfig.kt`
- `/app/src/main/java/com/example/core/network/RihlaNetworkInterceptors.kt`
- `/app/src/main/java/com/example/core/security/SecureSessionStore.kt`
- `/app/src/main/java/com/example/domain/model/CustomerConfigModels.kt`
- `/app/src/main/java/com/example/data/remote/dto/CustomerExtensionDtos.kt`
- `/app/src/main/java/com/example/data/remote/RihlaApiService.kt`
- `/app/src/main/java/com/example/data/repository/CustomerConfigRepositorySupport.kt`
- `/app/src/main/java/com/example/data/repository/RihlaRepository.kt`
- `/app/src/main/java/com/example/ui/viewmodel/RihlaAppViewModel.kt`
- `/app/src/main/java/com/example/ui/theme/Theme.kt`
- `/app/src/main/java/com/example/MainActivity.kt`

### 5. الاختبارات والتوثيق
- `/app/src/test/java/com/example/RemoteControlAndSyncTest.kt` (موسَّع إلى **15** اختبارًا — تغطي إضافةً إلى السابق: `show_price_change_badge`، حماية `hydrateDynamicConnection`/`rollback`، إزالة تكرار `refreshRemoteConfigIfStale`، والتعافي من الكاش دون اتصال)
- `/app/src/test/java/com/example/CustomerApiExtensionsTest.kt` (تحديث توقع مهلة الاتصال بعد إزالة أرضية 30 ثانية)
- `/docs/android-api-integration/ANDROID_ADMIN_CONTROL_GUIDE.md` (محدَّث)
- `/docs/android-api-integration/ANDROID_ADMIN_INTEGRATION_REPORT_AR.md` (هذا التقرير)
- `/docs/android-api-integration/ANDROID_CLOSURE_REPORT_AR.md` (تقرير الإغلاق النهائي)

---

## ج. الضوابط الأمنية التي تم التحقق منها
- **حماية الاتصال الديناميكي (Android):** لا يُقبل أي عنوان إلا إذا كان `HTTPS`، عامًا (ليست IP محلي أو خاص أو قديم)، وضمن `trusted_api_hosts` مع بقاء `hayyansaffer.mihosting.site` موثوقًا دائمًا، واختباره بـ `health` دون اتباع إعادة التوجيه قبل اعتماده.
- **حماية SSRF (PHP):** دالة اختبار الاتصال تفحص قائمة المضيفين الموثوقين، تمنع `http://`، تمنع العناوين الخاصة والمحلية وIPv6 غير العامة بعد فحص DNS، وتعطّل إعادة التوجيه في cURL وstream fallback.
- **إعادة المحاولة الآمنة:** تقتصر إعادة المحاولة العابرة (`502/503/504` أو `IOException`) على `GET`/`HEAD` غير المالية فقط (تستثني `payments/*` وكل طلبات `POST/PUT/PATCH/DELETE`).
- **فصل الصلاحيات (RBAC):** حقول الاتصال (`api_url_*`, `trusted_api_hosts`, مهلات الاتصال، سياسات المزامنة) تتطلب `manage_android_connection`؛ وحذفت حقول المهلات من تبويب «الهوية والمظهر» ليتمكن فريق المحتوى من العمل بصلاحية `manage_android_app` فقط.
- **عدم وجود عناوين قديمة أو أسرار مسربة:** أكد الفحص عدم وجود أي استخدام فعلي لعناوين `100.88.166.4` أو `10.0.2.2` أو `rihla.kesug.com` أو `:8081` خارج قائمة الحظر في `NetworkConfig.kt`.

---

## د. مصفوفة التحقق والاختبار (منفَّذ فعليًا مقابل غير متاح بيئيًا)

| البند | الأداة / الطريقة | النتيجة | ملاحظة |
| --- | --- | --- | --- |
| بناء تطبيق Android كاملًا | `compile_applet` | **ناجح** | `Build succeeded - the applet is compiled` |
| اختبارات JVM الجديدة (`RemoteControlAndSyncTest`) | `./gradlew :app:testDebugUnitTest` | **ناجح (15/15)** | تغطي التحقق من URL، التراجع، المهلات، إعادة المحاولة، `parseSyncBundle`، `show_price_change_badge`، `Theme`، إزالة التكرار، والكاش دون اتصال |
| جميع اختبارات JVM النقية (7 أصناف) | `./gradlew :app:testDebugUnitTest --tests ...` | **ناجح (87/87)** | صفر أخطاء، صفر إخفاقات، صفر تخطي |
| فحص بنية جميع ملفات JS (15 ملفًا) | `node --check` (Node v22.24.0) | **ناجح (15/15)** | بما فيها `assets/js/admin-android-app.js` |
| اختبار تشغيل DOM للتبويبات الـ 11 وXSS و`null -> '—'` | Node.js `vm` harness | **ناجح (11/11)** | تحميل 12 مسار GET فعلي وتحييد `<script>`/`<img onerror>`/`<svg onload>` |
| تدقيق توازن PHP (`tokenizer`) وفحص تكرار `:q` | سكريبت `python3` | **ناجح (5/5)** | `BALANCED OK` و`prepare_dups=[]` و`debug=[]` |
| تدقيق تماثل الترحيل والتراجع | سكريبت `python3` | **ناجح (ساكنًا)** | 24 عمودًا وجدول `android_app_releases` بتماثل 1-إلى-1؛ يعتمد صيغة MariaDB 10.2.1+ (`ADD COLUMN IF NOT EXISTS`) |
| فحص العناوين القديمة في الكود النشط | `grep` | **ناجح** | لا توجد إلا في قوائم الحظر (`NetworkConfig.kt`, `build.gradle.kts`, `AndroidAppSettingsService.php`) والاختبارات وملفات الأرشيف/النسخ الاحتياطية القديمة |
| `ExampleRobolectricTest` | Gradle Robolectric | **فاشل (قيد شبكة بيئي)** | `MavenArtifactFetcher.java:129` -> `IOException` لعدم توفر إنترنت لتنزيل حزمة SDK 36 |
| `php -l` على ملفات PHP الـ 5 | غير متاح | **متعذّر بيئيًا** | أداة `php` CLI غير مثبتة في هذه البيئة |
| تشغيل ترحيل MariaDB واختبارات API الحية | غير متاح | **غير منفَّذ** | لا يوجد خادم `mysql`/`mariadb` أو اتصال حي داخل البيئة |
| أوامر Git (branch / commit / push) | `git` | **متعذّر بيئيًا** | المجلد الحالي ليس مستودع Git (`fatal: not a git repository`) |

### تفاصيل نتائج اختبارات JVM (87/87)
- `CustomerApiExtensionsTest`: 22 نجاح / 0 فشل
- `RihlaDomainAndMappingTest`: 17 نجاح / 0 فشل
- `RihlaViewModelsTest`: 15 نجاح / 0 فشل
- `RemoteControlAndSyncTest`: 15 نجاح / 0 فشل
- `RihlaApiContractTest`: 13 نجاح / 0 فشل
- `HybridRihlaRepositoryTest`: 4 نجاح / 0 فشل
- `ExampleUnitTest`: 1 نجاح / 0 فشل

---

## هـ. خطوات التطبيق الآمن على الخادم الإنتاجي (يدويًا خارج هذه البيئة)
1. أخذ نسخة احتياطية كاملة من قاعدة البيانات قبل أي تغيير.
2. فحص صيغة ملفات PHP المعدَّلة على بيئة PHP 8.2:
   ```bash
   php -l includes/AndroidAppSettingsService.php
   php -l includes/AndroidAppVersionService.php
   php -l includes/AndroidErrorReportService.php
   php -l includes/TripDisplaySettingsService.php
   php -l api/v1/index.php
   ```
3. تنفيذ الترحيل الإضافي على قاعدة بيانات اختبار أولًا ثم الإنتاج:
   ```bash
   mysql -u <USER> -p <DB_NAME> < database/migrations/20261227_22_android_remote_control_sync.sql
   ```
4. اختبار نقاط النهاية الحيّة:
   - `GET https://hayyansaffer.mihosting.site/api/v1/index.php?route=health`
   - `GET https://hayyansaffer.mihosting.site/api/v1/index.php?route=settings/android-app/sync&since_revision=0&current=1.1&build=2`
   - فتح `admin/android_app.php` بحساب `super_admin` والتأكد من عمل التبويبات الـ 11 وحفظ التغييرات والتراجع.
5. *(في حال الحاجة للتراجع عن الترحيل فقط)*:
   ```bash
   mysql -u <USER> -p <DB_NAME> < database/migrations/20261227_22_android_remote_control_sync_rollback.sql
   ```

---

## و. قيود النطاق والالتزامات المحفوظة
- لم يُعدَّل أي ملف مالي أو محاسبي أو منطق حجوزات أو عمولات أو أرصدة.
- لم يُلمس مجلد `/flutter_app/`.
- لم تُجرَ أي حجوزات أو مدفوعات حقيقية.
- لم تُحفظ أو تُعرَض أي أسرار أو كلمات مرور أو بيانات اتصال بقاعدة البيانات داخل كود العميل أو التوثيق.
- تم تحديث دليل التحكم الإداري بالشرح الكامل لجميع التبويبات الـ 11 في `/docs/android-api-integration/ANDROID_ADMIN_CONTROL_GUIDE.md`.

---

## ز. توصيات المرحلة التالية
- تفعيل تشغيل `php -l` واختبارات التكامل على قاعدة MariaDB تجريبية ضمن CI قبل النشر.
- تشغيل اختبار `ExampleRobolectricTest` في بيئة متصلة بالإنترنت (أو عبر تخزين `android-all` محليًا).
- ربط `apk_sha256` و`apk_signer_sha256` تلقائيًا في خط إصدار Android عند رفع نسخة APK جديدة إلى لوحة الإدارة.

---

## ح. القيود البيئية (شفافية كاملة)
- **Git:** بيئة العمل الحالية ليست مستودع Git؛ لذا لم يتم إنشاء فرع أو commit أو push.
- **PHP CLI:** غير مثبت، لذا تم الاكتفاء بتدقيق توازن PHP (`tokenizer`) والاستعلامات عبر Python بدل `php -l`.
- **MariaDB / الاستضافة الحية:** لم تُنفَّذ الترحيلات أو طلبات الشبكة الحية على قاعدة البيانات الإنتاجية. (تنبيه مهم: الترحيل يستخدم صيغة **MariaDB 10.2.1+ / 10.4+** `ADD COLUMN IF NOT EXISTS` ولا يعمل على MySQL 8.0 القياسي).
- **Robolectric SDK 36:** يتعذر تنزيل الاعتماد الخارجي في بيئة غير متصلة بالإنترنت؛ لذا اختُبرت جميع وحدات المنطق في JVM النقية بنجاح كامل (**87/87**) وأُبقي على `ExampleRobolectricTest.kt` دون حذف.

---

## ط. حالة التسليم
التعديلات البرمجية جاهزة ومبنية (`compile_applet` ناجح و**87/87** اختبار JVM ناجحة و**15/15** `node --check` ناجحة و11/11 تبويب DOM ناجحة)، وبانتظار تنفيذ `php -l` على الملفات الـ 5 وتطبيق الترحيل على بيئة **Staging (MariaDB)** ثم اعتماد النشر اليدوي. التفاصيل الكاملة في `/docs/android-api-integration/ANDROID_CLOSURE_REPORT_AR.md`.
