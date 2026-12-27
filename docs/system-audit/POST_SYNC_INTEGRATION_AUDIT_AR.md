# تدقيق ما بعد المزامنة — تكامل المشروع المدمج

**الملف:** `docs/system-audit/POST_SYNC_INTEGRATION_AUDIT_AR.md`
**نوع العملية:** تدقيق قراءة فقط (Read-only Audit) — دون أي تنفيذ أو تعديل أو ترحيل أو نشر.
**تاريخ التدقيق:** 2026-12-28 (توقيت آسيا/صنعاء)
**Commit المُدقَّق:** `e12293b` — `Merge origin/main (Google Studio updates) into main`

> **إقرار صريح:** لم يُنفَّذ خلال هذا التدقيق أي تعديل على ملفات المشروع، ولا أي `migration`، ولا أي استعلام كتابة (INSERT/UPDATE/DELETE/DDL) على قاعدة البيانات الحية، ولا أي نشر أو تغيير في إعدادات الاستضافة. جميع الاستعلامات المستخدمة للقراءة فقط (`information_schema`, `SELECT`).

---

## 1. الملخّص التنفيذي

المشروع **متكامل على مستوى الشجرة والملفات**: الدمج ناجح، الشجرة نظيفة، `HEAD == origin/main == e12293b`، ولا تعارضات غير محلولة. لكن هناك **فجوة حقيقية بين الكود وقاعدة البيانات**: ترحيل واحد من الثلاثة **لم يُطبَّق** (`20261227_22`)، بينما طُبِّق الترحيلان الآخران. الكود مُكتوب بأسلوب **متوافق مع التراجع (backward-compatible)**، لذا الفشل الحالي **صامت وليس انهيارًا**: الميزات المرتبطة ناقصة/معطّلة دون أخطاء قاتلة.

| المحور | الحالة الفعلية |
|---|---|
| الدمج والملفات (Git) | ✅ سليم — `e12293b` يطابق `origin/main` |
| ترحيل `20261227_22` (Remote Control / Sync) | ❌ **غير مُطبَّق** على القاعدة الحية |
| ترحيل `20261227_23` (Visual Builder) | ✅ مُطبَّق (`android_app_layouts` موجود، فارغ) |
| ترحيل `20261228_22` (Design Center) | ✅ مُطبَّق (`design_themes` موجود، 11 صفًا) |
| تكامل Visual Builder | ⚠️ يعمل جزئيًا — ميزة `config_revision` معطّلة صامتةً |
| Design Center | ✅ يعمل، لكن بقايا اختبارات سابقة في القاعدة (6 صفوف) |
| تعارض Android الأصلي ↔ Flutter | ❌ تعارض `applicationId` مؤكَّد |
| الأمان (CSRF/Bearer/صلاحيات) | ✅ سليم |
| اختبارات Gradle/Flutter | ❌ تعذّرت (الأدوات غير مثبتة) |

---

## 2. نطاق التدقيق والأدوات

**بيئة التحقق:**
- PHP 8.2.4 (XAMPP) ✅ متاح.
- Java: Temurin 17.0.20 ✅ متاح.
- قاعدة البيانات: MariaDB 10.4.28 على المنفذ `3307`، قاعدة `rihla`.
- Gradle / Flutter / Dart: ❌ **غير مثبتة**.
- MCP MySQL: ❌ معطّل (`MySQL Connector/Python C Extension not available`) — استُعيض عنه بسكربت PHP CLI للقراءة فقط في مجلد Temp خارج مساحة العمل.

**منهجية:** قراءة الـ Commit وسجل Git، قراءة الترحيلات الثلاثة وسكربتات الـ Rollback، مقارنة المخطط الفعلي عبر `information_schema`، فحص تكامل الروابط (routes/services/assets)، فحص توافق Android/Flutter، فحص أمني للـ CSRF/Bearer. **لم يُشغَّل أي اختبار حي** لأن الأدوات غير متاحة أو لأن الاختبار يكتب في القاعدة الحية (انظر §11).

---

## 3. حالة Commit الدمج `e12293b`

- `git rev-parse HEAD` = `e12293b0709ea6a41d1aa533ac8863379db91080`.
- `git rev-parse origin/main` = نفس القيمة ⇒ **متزامنان تمامًا**.
- `git status` = شجرة عمل نظيفة (لا تغييرات معلّقة).
- سلسلة الالتزامات: `e12293b` (Merge) ← `3b21fba` (Design Center المحلي) ← `10897f3` (تقرير Visual Builder).
- الدمج نُفّذ باستراتيجية `ort` **دون تعارضات**، والملفّان المتداخلان ([admin/_layout.php](file:///c:/xampp/htdocs/rihla-site/admin/_layout.php)) و([api/v1/index.php](file:///c:/xampp/htdocs/rihla-site/api/v1/index.php)) حافظا على وظائف الطرفين (Google Studio + العمل المحلي).

**الخلاصة:** الشجرة المدمجة على GitHub **صحيحة كملفات**، لكن هذا لا يثبت صلاحيتها وقت التشغيل — وهو موضوع بقية التقرير.

---

## 4. تحليل الترحيلات الثلاثة

### 4.1 `20261227_22_android_remote_control_sync.sql`
- **الغرض:** تحكّم عن بُعد + مزامنة ديناميكية + رقم نسخة الإعدادات + أعلام العرض والثيم + بيانات سلامة APK + جدول سجل الإصدارات.
- **التغييرات:** إضافة 17 عمودًا إلى `android_app_settings`، و7 أعمدة إلى `android_app_versions`، وإنشاء `android_app_releases`، وبذور (seeds) لجدول الإصدارات، وقيم افتراضية لـ `api_url_production`/`trusted_api_hosts`.
- **الأمان الكتابي:** إضافي وإعادة تنفيذ آمنة (`ADD COLUMN IF NOT EXISTS`, `CREATE TABLE IF NOT EXISTS`, `INSERT ... WHERE NOT EXISTS`). **لا يمسّ** أي جدول مالي/حجوزات/عمولات/أرصدة.
- **Rollback:** [20261227_22_..._rollback.sql](file:///c:/xampp/htdocs/rihla-site/database/migrations/20261227_22_android_remote_control_sync_rollback.sql) — يُسقط الجدول وكل الأعمدة المُضافة بـ `DROP COLUMN IF EXISTS`. **سليم ومتناظر** مع الإضافات.
- **حالة التطبيق الفعلية:** ❌ **غير مُطبَّق** (تحقّق §5).

### 4.2 `20261227_23_android_visual_builder.sql`
- **الغرض:** جدول تخزين تصميمات شاشات التطبيق (سحب وإفلات).
- **التغييرات:** `CREATE TABLE IF NOT EXISTS android_app_layouts` (حقول: `screen_key`, `version_number`, `status`, `layout_json`, `min_app_version`, `schema_version`, `change_note`, ...). لا يمسّ أي جدول قائم.
- **Rollback:** [20261227_23_..._rollback.sql](file:///c:/xampp/htdocs/rihla-site/database/migrations/20261227_23_android_visual_builder_rollback.sql) — `DROP TABLE IF EXISTS android_app_layouts`. **سليم**.
- **حالة التطبيق الفعلية:** ✅ **مُطبَّق** (الجدول موجود، فارغ = لا تصميمات محفوظة).

### 4.3 `20261228_22_design_center.sql`
- **الغرض:** مخزن رموز التصميم المركزي (Design Tokens).
- **التغييرات:** `CREATE TABLE IF NOT EXISTS design_themes` + `INSERT IGNORE` لـ5 ثيمات أساسية لـ5 أسطح + `INSERT IGNORE` لصلاحيتي `cms.design.manage`/`cms.design.publish` + منحهما لدورَي `super_admin` و`content_manager`. لا يمسّ أي جدول قائم.
- **Rollback:** موثّق داخل الملف نفسه (تعليق أعلى الملف): `DROP TABLE design_themes` + حذف الصلاحيات ومنحها. **سليم** (لا يوجد ملف rollback منفصل، لكن الخطة مكتوبة وواضحة).
- **حالة التطبيق الفعلية:** ✅ **مُطبَّق**.

---

## 5. مقارنة الترحيلات ببنية قاعدة البيانات الفعلية

نتائج استعلام القراءة على القاعدة الحية:

### 5.1 وجود الجداول
| الجدول | الحالة الفعلية |
|---|---|
| `android_app_settings` | موجود |
| `android_app_versions` | موجود |
| `android_app_releases` | ❌ **مفقود** (متوقع من ترحيل 22) |
| `android_app_layouts` | موجود |
| `design_themes` | موجود |

### 5.2 أعمدة ترحيل 22 — مفقودة بالكامل
- **`android_app_settings`:** الأعمدة الـ17 التالية **غائبة**: `config_revision, active_env, api_url_fallback, retry_max_attempts, sync_interval_minutes, app_description, dark_mode_policy, font_family, force_direction, price_show_fees, price_show_discounts, price_show_taxes, last_connection_test_latency_ms, last_connection_test_http_code, last_connection_test_message, last_client_sync_at, last_config_updated_at`.
- **`android_app_versions`:** الأعمدة الـ7 التالية **غائبة**: `latest_build_number, min_build_number, apk_sha256, apk_signer_sha256, release_notes, published_at, is_disabled`.

**الاستنتاج:** ترحيل `20261227_22` **لم يُنفَّذ إطلاقًا** على القاعدة الحية، بينما `23` و`28` نُفِّذا. الترتيب المنطقي (22 → 23 → 28) مكسور: الترحيلان اللاحقان سُبِقا سابقهما.

### 5.3 بيانات `design_themes` (11 صفًا بدل 5 متوقعة)
الصفوف الأساسية الخمسة موجودة، لكن سطح `public` يحتوي **6 صفوف إضافية** (مسودات/مؤرشفة) ناتجة عن **تشغيل سكربت الاختبار الذاتي** `tools/_design_center_selftest.php`:
```
#1  public   archived  (الأساسي)
#2..#5 admin/agent/company/customer  published (الأساسية)
#6  public   archived  (#7..#11 بقايا اختبار)
#11 public   published (المُفعَّل حاليًا للعميل)
```
- **لا يوجد مفتاح فريد على `surface`** ⇒ القاعدة تسمح نظريًا بأكثر من ثيم `published` لنفس السطح. الخدمة ([DesignTokenService.php](file:///c:/xampp/htdocs/rihla-site/includes/DesignTokenService.php#L661)) تؤرشف المُفعَّل السابق عند النشر، ثم تحدّث الصف الجديد، وتختار الأحدث بـ `ORDER BY published_at DESC, id DESC LIMIT 1` — أي التعارض مُدار بمنطق التطبيق لا بقيد القاعدة (خطر منخفض: تسابق نشر متزامن).
- الصف `#11` المُفعَّل حاليًا يحمل قيمًا افتراضية (`{}`) ⇒ **المظهر الفعلي للموقع لم يتغيّر**، لكن هناك **حطام صفوف اختبار** يجب تنظيفه اختياريًا (انظر الخطة).

### 5.4 الصلاحيات
- `cms.design.manage` و`cms.design.publish` موجودتان (IDs 1326302/1326303).
- **ممنوحتان** لكلٍّ من `super_admin` و`content_manager`. ✅ متوافق مع ما ينص عليه الترحيل.

---

## 6. ترتيب التنفيذ والاعتماد المتبادل بين الترحيلات

- **الترتيب الصحيح المقصود:** `22` → `23` → `28` (حسب اسم الملف الزمني).
- **الاعتماد الفعلي في الكود:**
  - `23` (Visual Builder) **لا يعتمد اعتمادًا صارمًا** على `22`: الإنشاء (`CREATE TABLE`) مستقل. لكن عند **نشر** تصميم، تستدعي ([AndroidVisualBuilderService.php](file:///c:/xampp/htdocs/rihla-site/includes/AndroidVisualBuilderService.php#L630)) دالة `bumpAppConfigRevision()` التي **تتحقق أولًا** من وجود العمود `config_revision` (`SHOW COLUMNS ... LIKE`)، فإن غاب تتجاهل الترقية وتُعيد `false` دون خطأ. ⇒ **اعتماد «ناعم»**: الميزة تُعطَّل صامتةً، لا يفشل النشر.
  - `28` (Design Center) **مستقل تمامًا** عن `22` و`23`.
- **الخلاصة:** التنفيذ الحالي (23 و28 بلا 22) **لا يُنتج أخطاء قاتلة**، لكنه يُعطّل وظائف ترحيل 22 بصمت.

---

## 7. تكامل Visual Builder مع اللوحة وتطبيق Android

**اللوحة (Admin):**
- مسار الصفحة: لوحة إدارة تطبيق Android تعرض المصمم المرئي.
- الأصول: [admin-visual-builder.js](file:///c:/xampp/htdocs/rihla-site/assets/js/admin-visual-builder.js) + [admin-android-app.js](file:///c:/xampp/htdocs/rihla-site/assets/js/admin-android-app.js) تُحمَّل من [admin/_layout.php](file:///c:/xampp/htdocs/rihla-site/admin/_layout.php#L230).
- مسارات API سليمة: `admin/android-app/builder` (GET)، `builder/draft` (PUT)، `builder/publish` (POST)، `builder/rollback` (POST) — في [api/v1/index.php](file:///c:/xampp/htdocs/rihla-site/api/v1/index.php#L2895).

**تطبيق Android (Kotlin):**
- DTOs موجودة: [CustomerExtensionDtos.kt](file:///c:/xampp/htdocs/rihla-site/app/src/main/java/com/example/data/remote/dto/CustomerExtensionDtos.kt) واختبار [VisualBuilderLayoutTest.kt](file:///c:/xampp/htdocs/rihla-site/app/src/test/java/com/example/VisualBuilderLayoutTest.kt).

**الفجوات المكتشفة (تطابق ملفات، غير مؤكّدة حيًّا):**
1. **`aspect_ratio`:** يُصدَّر في PHP ([AndroidVisualBuilderService.php](file:///c:/xampp/htdocs/rihla-site/includes/AndroidVisualBuilderService.php#L515) القيمة `16:9`)، لكن **لا يوجد مقابل Kotlin يقرأه** ⇒ حقل مُتجاهَل في التطبيق.
2. **`config_revision` عند النشر:** ترقيته **معطّلة صامتةً** حاليًا لأن ترحيل 22 غير مُطبَّق (§6).
3. **دعم `offers` ناقص** في المسار المرئي.

> **تنبيه:** هذه استنتاجات من قراءة الكود، وليست إثبات عمل حي (انظر §11 للأختبارات).

---

## 8. Design Center ومسارات API وملفات CSS/JavaScript

- **الخدمة:** [DesignTokenService.php](file:///c:/xampp/htdocs/rihla-site/includes/DesignTokenService.php) — 5 أسطح (`public/admin/agent/company/customer`)، 6 مجموعات حقول، 20 قيمة افتراضية، تصحيح/تحقق من المدخلات (`sanitize`)، تصدير CSS عبر `cssBlock()` ووسم `<style>` عبر `headTags()`.
- **الصفحة:** [admin/design.php](file:///c:/xampp/htdocs/rihla-site/admin/design.php) مع بند قائمة في [admin/_layout.php](file:///c:/xampp/htdocs/rihla-site/admin/_layout.php#L53).
- **حقن الرموز:** [admin/_layout.php](file:///c:/xampp/htdocs/rihla-site/admin/_layout.php#L206) يستدعي `DesignTokenService::headTags(...)`.
- **الأصول:** [admin-design.js](file:///c:/xampp/htdocs/rihla-site/assets/js/admin-design.js)، [admin-design.css](file:///c:/xampp/htdocs/rihla-site/assets/css/admin-design.css)، [design-system.css](file:///c:/xampp/htdocs/rihla-site/assets/css/design-system.css).
- **مسارات API (7):** `admin/design/meta` (GET)، `state` (GET)، `history` (GET)، `preview-css` (GET)، `draft` (POST)، `publish` (POST)، `restore` (POST) — في [api/v1/index.php](file:///c:/xampp/htdocs/rihla-site/api/v1/index.php#L1167).
- **الحالة:** المكوّن متماسك تشكيليًا (صفحة + خدمة + أصول + مسارات + صلاحيات). تعذّر إثبات العمل عبر HTTP حي (§11)، لكن التطبيق السابق للثيم (بقايا الاختبار) يشير إلى أن المسار كان يعمل سابقًا.

---

## 9. تعارض تطبيق Android الأصلي مع مجلد Flutter الجديد

| البُعد | التطبيق الأصلي | تطبيق Flutter |
|---|---|---|
| الملف | [app/build.gradle.kts](file:///c:/xampp/htdocs/rihla-site/app/build.gradle.kts) | [flutter_app/android/app/build.gradle](file:///c:/xampp/htdocs/rihla-site/flutter_app/android/app/build.gradle) |
| `applicationId` | `com.aistudio.rihla.v2k9mx` | `com.aistudio.rihla.v2k9mx` |
| `namespace` | `com.example` | `com.aistudio.rihla.v2k9mx` |
| Java | 11 | 17 |
| AGP | 9.1.1 | 8.6.0 |
| compileSdk | 36 | من Flutter SDK |

- **تعارض مؤكَّد:** تطابق `applicationId` بين التطبيقين ⇒ لا يمكن تثبيتهما معًا على نفس الجهاز (يحلّ الثاني محل الأول)، ويستحيل نشرهما معًا على Play بنفس المعرّف.
- لا يوجد `gradlew.bat` في `flutter_app/`، ولا `local.properties`، ولا مجلد CI ⇒ لا توجد بنية بناء موحّدة.
- **التوصية:** توحيد الـ `applicationId` أو الفصل بينهما قبل أي بناء/نشر (لا يُنفَّذ في هذا التدقيق).

---

## 10. الأمان: صلاحيات الإدارة و CSRF و Bearer والجلسات

- **CSRF:** [`Security::assertCsrf()`](file:///c:/xampp/htdocs/rihla-site/includes/Security.php) يستخدم `hash_equals` على رمز الجلسة. ✅
- **Bearer:** [`Security::assertCsrfOrBearer()`](file:///c:/xampp/htdocs/rihla-site/includes/Security.php#L82) يسمح بمرور طلبات Bearer **فقط** عند غياب جلسة المتصفح (`empty($_SESSION['user_id'])`)، أي الطلبات عديمة الكوكي غير عُرضة لهجمات CSRF. الطلبات القائمة على الجلسة تبقى محمية بـ CSRF. ✅ منطق سليم.
- **قراءة الترويسة:** [`authorizationHeader()`] يعالج حجب Apache لـ `Authorization` عبر `apache_request_headers()/getallheaders()`. ✅
- **الاستخدام الفعلي:** `assertCsrfOrBearer()` مُستخدَم في **20+** موضعًا داخل [api/v1/index.php](file:///c:/xampp/htdocs/rihla-site/api/v1/index.php) بما يشمل مسارات Design Center وAndroid.
- **الصلاحيات:** `cms.design.manage/publish` ممنوحة لـ `super_admin` و`content_manager` فقط (§5.4). خدمات Android تستخدم `assertManage` بفحص أدوار/صلاحيات صارم.
- **الجلسات:** اسم الجلسة `rihla_local_session`، والرمز يُولَّد بـ `random_bytes(32)`. ✅

**ملاحظة:** لا رصدت ثغرة تصريح مباشرة؛ التقييم ساكن (قراءة كود) لا اختبار اختراق حي.

---

## 11. الاختبارات — ما شُغِّل وما تعذّر (توثيق صريح)

| الاختبار | الأداة | الحالة |
|---|---|---|
| فحص بنية قاعدة البيانات (قراءة) | PHP CLI + PDO | ✅ نُفِّذ |
| `git` (الالتزام/الحالة/التزامن) | git | ✅ نُفِّذ |
| بناء/اختبارات Gradle للأندرويد | gradle / gradlew | ❌ **تعذّر** — Gradle غير مثبت |
| اختبارات وحدة Kotlin | gradle test | ❌ **تعذّر** — Gradle غير مثبت |
| تحليل/اختبار Flutter/Dart | flutter / dart | ❌ **تعذّر** — غير مثبتة |
| اختبار Design Center الذاتي `tools/_design_center_selftest.php` | PHP CLI | ❌ **لم يُشغَّل** — لأنه **يكتب** في القاعدة الحية (ينشئ/ينشر/يستعيد ثيمات) ويترك بقايا، فيخالف شرط «دون تنفيذ تغييرات» |
| اختبار HTTP حي للمسارات (Design/Visual Builder/Android) | HTTP Client | ❌ لم يُشغَّل |

> **إقرار جوهري:** لا يوجد في هذا التقرير أي ادّعاء بنجاح اختبار حي. كل ما ورد عن «يعمل» هو **تحليل ملفات/مخطط**، وليس دليل تشغيل فعلي. فحص الملفات ≠ اختبار حي.

---

## 12. حدود عدم التعديل (ما لا يجوز لمسه)

التزامًا بالتعليمات، **لم يُمَسّ ولم يُفحَص بأي استعلام كتابة**:
- النظام المالي، الحجوزات، الأرصدة، العمولات، wallets، المحاسبة.
- الترحيلات الثلاثة **لم تُنفَّذ**؛ لم يُعدَّل أي ملف.
- لم يُنشَر شيء إلى الإنتاج، ولم تُعدَّل إعدادات الاستضافة.

---

## 13. التصنيف المطلوب

### 13.1 ما يعمل فعليًا (بحسب القراءة، لا اختبار حي)
- الدمج والمزامنة مع GitHub سليمة ومتزامنة (`e12293b`).
- Design Center: جدول `design_themes` + صلاحياته + خدمته + صفحته + مساراته + أصوله متماسكة.
- Visual Builder: جدول `android_app_layouts` موجود ومسارات اللوحة سليمة.
- طبقة الأمان: CSRF/Bearer والصلاحيات سليمة منطقيًا ومستخدمة.
- التوافق الخلفي للخدمات: `AndroidAppSettingsService` و`AndroidAppVersionService` تتحقق من الأعمدة/الجداول (`hasColumn`/`hasTable`) وتتدهور بلطف دون أخطاء قاتلة.

### 13.2 ما يحتاج إلى إصلاح (كود/بيانات — لاحقًا وبموافقة)
1. تطبيق ترحيل `20261227_22` (جذر أغلب النقص الوظيفي).
2. تعارض `applicationId` بين التطبيق الأصلي وFlutter.
3. `aspect_ratio` مُصدَّر من PHP وغير مقروء في Kotlin.
4. دعم `offers` الناقص في المصمم المرئي.
5. تنظيف صفوف اختبار `design_themes` الستة المتروكة على سطح `public`.
6. (تحسين اختياري) قيد فريد جزئي يضمن ثيمًا `published` واحدًا لكل سطح.

### 13.3 ما يحتاج إلى ترحيل قاعدة بيانات
- **`20261227_22_android_remote_control_sync.sql`** فقط — هو الوحيد غير المُطبَّق.
- `20261227_23` و`20261228_22` مُطبَّقان، ولا حاجة لإعادة تنفيذهما (وكلاهما `IF NOT EXISTS`/`INSERT IGNORE` ⇒ آمن لو أُعيد).

### 13.4 ما يحتاج إلى اختبار على جهاز Android حقيقي
- تثبيت التطبيق الأصلي والتأكد من `applicationId` وعدم تصادمه مع أي حزمة Flutter مثبّتة.
- دورة المزامنة عن بُعد (`config_revision`) بعد تطبيق ترحيل 22.
- نشر تصميم من Visual Builder والتأكد من وصوله للتطبيق (بما فيه `aspect_ratio`).
- سجل الإصدارات (`android_app_releases`) والمزامنة الديناميكية للاتصال.

---

## 14. المخاطر المتبقية

| الخطر | الشدّة | التفصيل |
|---|---|---|
| ترحيل 22 مفقود ⇒ وظائف معطّلة صامتة | مرتفعة وظيفيًا | لا أخطاء، لكن المزامنة/سجل الإصدارات/أعلام العرض لا تعمل |
| سكربت الاختبار الذاتي **يكتب في القاعدة الحية** | متوسطة | تشغيله عبر HTTP/CLI يُلوّث `design_themes` (سبق أن حدث) |
| لا قيد قاعدة يمنع تعدد الثيمات `published` | منخفضة | مُدار بمنطق التطبيق، لكن تسابقًا متزامنًا قد يُنتج ثيمين مُفعَّلين |
| تعارض `applicationId` Android/Flutter | مرتفعة للنشر | يمنع التعايش/النشر المزدوج |
| تعذّر اختبارات Gradle/Flutter/الهاتف | متوسطة | لا يوجد تحقق آلي؛ يجب اختبار يدوي على جهاز حقيقي |
| اختلاف سلاسل بناء (AGP/Java) بين التطبيقين | منخفضة–متوسطة | قد يُربك أي بناء موحّد مستقبلي |

---

## 15. خطة التنفيذ الآمنة (بالترتيب) — بانتظار الموافقة

> **لا يُنفَّذ أي بند أدناه قبل موافقة صريحة. لا نشر للإنتاج ولا مساس بالمالي/الحجوزات/الأرصدة/العمولات في أي بند.**

**المرحلة 0 — الاسترجاع والاحتياط (قبل أي شيء):**
1. نسخة احتياطية كاملة (mysqldump) لقاعدة `rihla` إلى خارج مسار الإنتاج + توثيق الطابع الزمني.
2. تأكيد نقطة الاسترجاع في Git (`_backup/pre-sync-20261228` و`e12293b`).

**المرحلة 1 — تطبيق ترحيل 22 (بموافقة):**
3. تطبيق [`20261227_22_android_remote_control_sync.sql`](file:///c:/xampp/htdocs/rihla-site/database/migrations/20261227_22_android_remote_control_sync.sql) عبر [tools/run_migration.php](file:///c:/xampp/htdocs/rihla-site/tools/run_migration.php) فقط (لا تنفيذ DDL وقت التشغيل).
4. التحقق من تطبيقه: وجود الأعمدة الـ17 والـ7 والجدول `android_app_releases`، وتأكيد `schema_migrated = true`.
5. في حال الفشل: تنفيذ [Rollback](file:///c:/xampp/htdocs/rihla-site/database/migrations/20261227_22_android_remote_control_sync_rollback.sql) ثم استرجاع النسخة الاحتياطية.

**المرحلة 2 — التحقق الوظيفي:**
6. فحص Services: `AndroidAppSettingsService`/`AndroidAppVersionService` تُظهر الميزات بعد الترحيل.
7. اختبار مسارات `/admin/android-app/*` و`/admin/design/*` عبر HTTP في بيئة محلية آمنة.

**المرحلة 3 — تنظيف ومعالجة (بموافقة منفصلة):**
8. تنظيف صفوف اختبار `design_themes` الستة (نقل المؤرشف فقط، مع الإبقاء على الثيم المُفعَّل الحالي).
9. معالجة تعارض `applicationId` وإضافة قراءة `aspect_ratio` في Kotlin ودعم `offers`.

**المرحلة 4 — الاختبار اليدوي:**
10. بناء وتثبيت على **جهاز Android حقيقي** واختبار المزامنة/التصميم/الإصدارات.
11. اختبار Flutter مستقلًا بعد حل التعارض.

**الخطة تتوقف عند كل نقطة تحتاج قرارًا**، ولا تنتقل للمرحلة التالية دون تأكيد.

---

## 16. الخلاصة

المشروع المدمج **سليم ملفيًا** لكنه **غير متكامل وظيفيًا بعد** لسبب واحد رئيس: **ترحيل `20261227_22` غير مُطبَّق** على القاعدة الحية، ما يُعطّل ميزات المزامنة عن بُعد وسجل الإصدارات وأعلام العرض بصمت. بقيّة المكوّنات (Design Center، Visual Builder، الأمان) متماسكة. لا يوجد دليل على نجاح أي اختبار حي — كل النتائج تحليل ساكن.

**الخطوة التالية المطلوبة منك:** الموافقة (أو الرفض) على خطة §15، وأيّ المراحل يُسمح بتشغيلها. لن يُنفَّذ أي إجراء قبل ذلك.
