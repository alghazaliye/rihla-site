# التقرير الشامل لتكامل تطبيق Android ولوحة إدارة التطبيق — منصة «هيا نسافر»

> **تاريخ التقرير:** 2026-12-27  
> **الخادم الإنتاجي المعتمد:** `https://hayyansaffer.mihosting.site/api/v1/` (`index.php?route=...`)  
> **معرّف تطبيق Android:** `com.aistudio.rihla.v2k9mx` (الإصدار `1.1` / `versionCode = 2`)  
> **الحالة:** تم تنفيذ التعديلات الفعلية وبناء تطبيق Android واجتياز 83/83 من اختبارات JVM، مع توثيق القيود البيئية غير المنفَّذة بصراحة كاملة أدناه.

---

## أ. ملخص تنفيذي
تم ترقية منظومة «هيا نسافر» لتصبح لوحة **إدارة تطبيق Android** (`admin/android_app.php`) مركز التحكم الفعلي عن بُعد في التطبيق عبر ثلاثة محاور متكاملة دون إعادة بناء من الصفر ودون لمس المنطق المالي أو `/flutter_app/`:

1. **قاعدة البيانات والترحيل الآمن:** إضافة ترحيل إضافي (Additive & Idempotent) مع ملف تراجع (Rollback) خاص به لتوسيع جدولي `android_app_settings` و`android_app_versions` وإضافة جدول `android_app_releases` لتاريخ الإصدارات فقط (مع إعادة استخدام `audit_logs` القائم).
2. **الواجهات الخلفية ولوحة الإدارة:** ترقية `AndroidAppSettingsService.php` و`AndroidAppVersionService.php` و`AndroidErrorReportService.php` و`api/v1/index.php` بإضافة حزمة المزامنة المرقّمة `GET settings/android-app/sync`، والتحقق من SSRF لروابط الاتصال، ونظام التصنيف والتراجع عن التغييرات، وترقية `assets/js/admin-android-app.js` إلى 11 تبويبًا عربيًا متكاملًا مع صلاحيات RBAC دقيقة.
3. **تطبيق Android (Kotlin / Jetpack Compose):** تطبيق نظام الاتصال الديناميكي الآمن على مستويين (Tier 1 المدمج الموثوق + Tier 2 الديناميكي المفحوص بقائمة مضيفين موثوقين وحجب العناوين الخاصة مع التراجع التلقائي)، وإزالة قيد الـ 30 ثانية القسري عن مهلات الاتصال، وإضافة إعادة المحاولة المحدودة لطلبات `GET/HEAD` الآمنة فقط، وتفعيل المزامنة المرقّمة والتخزين المحلي المستمر للعمل دون اتصال، واحترام سياسات `dark_mode_policy` و`force_direction` القادمة من الخادم.

---

## ب. الجرد المعماري للملفات المعدَّلة والمضافة

### 1. قاعدة البيانات (SQL — إضافي وقابل للتراجع)
- `/database/migrations/20261227_22_android_remote_control_sync.sql`
- `/database/migrations/20261227_22_android_remote_control_sync_rollback.sql`

### 2. الخادم الخلفي وAPI (PHP 8.2)
- `/includes/AndroidAppSettingsService.php` — تفعيل `config_revision`، حزمة `syncBundle()`، الحماية ضد SSRF (HTTPS فقط + قائمة `trusted_api_hosts` + حجب IP خاص/محلي + تعطيل إعادة التوجيه)، تسجيل الفروقات قبل/بعد مع `_reason` في `audit_logs`، دوال `getOverview` و`getHistory` و`rollback` و`resetDefaults` و`getRegistry`، وفحص صلاحية `manage_android_connection` لأعمدة الاتصال فقط.
- `/includes/AndroidAppVersionService.php` — دعم أرقام البناء (`latest_build_number` / `min_build_number`)، بصمات `apk_sha256` و`apk_signer_sha256`، ملاحظات الإصدار، التعطيل (`is_disabled`)، إدارة سجل الإصدارات (`listReleases` / `createRelease` / `toggleRelease`)، وفحص HTTPS لـ `update_url`.
- `/includes/AndroidErrorReportService.php` — إضافة فلتر البحث المهيّأ (`LIKE` بمعاملات مربوطة) في `list()`.
- `/api/v1/index.php` — إضافة المسارات:
  - عام: `GET settings/android-app/sync` (يدعم `since_revision`، `current`، `build`)، وإرجاع `config_revision` في `GET app/status`، ودعم `build` في `GET app/version`.
  - إداري (جلسة مشرف + CSRF للكتابة + RBAC): `GET admin/android-app/overview`، `GET admin/android-app/registry`، `GET admin/android-app/history`، `POST admin/android-app/rollback`، `POST admin/android-app/reset-defaults`، `GET admin/android-app/releases`، `POST admin/android-app/releases`، `POST admin/android-app/releases/{id}/toggle`.

### 3. لوحة إدارة التطبيق (JavaScript / Layout)
- `/assets/js/admin-android-app.js` — 11 تبويبًا عربيًا (RTL) محمية ضد XSS عبر `esc()`: ملخص التطبيق، الهوية والمظهر، السياسات والأسعار، الأقسام، الصفحة الرئيسية، خريطة المقاعد، الاتصال والمزامنة، الإصدارات وسجلها التاريخي، سجل الإعدادات والتصنيف القابل للبحث، التغييرات والتراجع واستعادة الافتراضيات، وسجل الأخطاء مع البحث.
- `/admin/_layout.php` — تحديث معامل الكسر المؤقت إلى `admin-android-app.js?v=20261227-01`.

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
- `/app/src/test/java/com/example/RemoteControlAndSyncTest.kt` (جديد — 11 اختبارًا)
- `/app/src/test/java/com/example/CustomerApiExtensionsTest.kt` (تحديث توقع مهلة الاتصال بعد إزالة أرضية 30 ثانية)
- `/docs/android-api-integration/ANDROID_ADMIN_CONTROL_GUIDE.md` (محدَّث)
- `/docs/android-api-integration/ANDROID_ADMIN_INTEGRATION_REPORT_AR.md` (هذا التقرير)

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
| اختبارات JVM الجديدة (`RemoteControlAndSyncTest`) | `./gradlew :app:testDebugUnitTest` | **ناجح (11/11)** | تغطي التحقق من URL الديناميكي، التراجع، المهلات، إعادة المحاولة، `parseSyncBundle`، `Theme`، والكاش دون اتصال |
| جميع اختبارات JVM النقية (7 أصناف) | `./gradlew :app:testDebugUnitTest --tests ...` | **ناجح (83/83)** | صفر أخطاء، صفر إخفاقات، صفر تخطي |
| فحص بنية JS (`assets/js/admin-android-app.js`) | `node --check` | **ناجح** | `JS_SYNTAX_OK` |
| فحص توازن الأقواس والاستعلامات (PHP) | سكريبت تدقيق ثابت `python3` | **ناجح** | فُحصت 4 ملفات PHP دون اختلال أقواس أو استدعاءات `var_dump`/`print_r` |
| فحص العناوين القديمة في المشروع | `grep` | **ناجح** | التواجد الوحيد داخل قائمة الحظر `legacyOrBlockedHosts` في `NetworkConfig.kt` |
| `ExampleRobolectricTest` | Gradle Robolectric | **غير منفَّذ (قيد شبكة)** | حاوية البناء لا تملك اتصال إنترنت لتنزيل `android-all` لـ SDK 36 من Maven Central |
| `php -l` على ملفات PHP | غير متاح | **لم يُنفَّذ** | أداة `php` CLI غير مثبتة في هذه البيئة |
| تشغيل ترحيل MariaDB واختبارات API الحية | غير متاح | **لم يُنفَّذ** | لا يوجد اتصال مباشر بخادم MariaDB أو PHP حي داخل البيئة |
| أوامر Git (branch / commit / push) | `git` | **لم يُنفَّذ** | المجلد الحالي ليس مستودع Git (`fatal: not a git repository`) |

### تفاصيل نتائج اختبارات JVM (83/83)
- `CustomerApiExtensionsTest`: 22 نجاح / 0 فشل
- `RihlaDomainAndMappingTest`: 17 نجاح / 0 فشل
- `RihlaViewModelsTest`: 15 نجاح / 0 فشل
- `RihlaApiContractTest`: 13 نجاح / 0 فشل
- `RemoteControlAndSyncTest`: 11 نجاح / 0 فشل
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
- **PHP CLI:** غير مثبت، لذا تم الاكتفاء بتدقيق توازن الأقواس والاستعلامات عبر Python بدل `php -l`.
- **MariaDB / الاستضافة الحية:** لم تُنفَّذ الترحيلات أو طلبات الشبكة الحية على قاعدة البيانات الإنتاجية.
- **Robolectric SDK 36:** يتعذر تنزيل الاعتماد الخارجي في بيئة غير متصلة بالإنترنت؛ لذا اختُبرت جميع وحدات المنطق في JVM النقية بنجاح كامل (83/83).

---

## ط. حالة التسليم
التعديلات البرمجية جاهزة ومبنية (`compile_applet` ناجح و83/83 اختبار JVM ناجحة و`JS_SYNTAX_OK`)، وبانتظار تنفيذ `php -l` والترحيل على بيئة Staging متصلة بـ MariaDB ثم اعتماد النشر اليدوي.
