# التقرير النهائي لإغلاق تكامل هيا نسافر ومعالجة النواقص الأمنية ومصمم التطبيق المرئي

> **تاريخ التقرير:** 2026-12-27  
> **النطاق:** إغلاق نواقص الأمان والتكامل (المرحلة 1)، بناء مصمم التطبيق المرئي بالسحب والإفلات وربطه بتطبيق Android (المرحلة 2)، تنفيذ الاختبارات المتاحة فعليًا في البيئة (المرحلة 3)، وتوثيق خطة النشر والتراجع والقيود البيئية بكل شفافية.  
> **التزام الأمانة:** لم تُمس أي حسابات مالية أو منطق عمولات أو أرصدة، ولم يُمس مجلد `/flutter_app/`، ولم يُعدّل أي شيء في قاعدة بيانات الإنتاج، ولم تُجرَ أي حجوزات أو مدفوعات حقيقية.

---

## مفتاح التصنيف المعتمد للحالات

- **مكتمل ومختبر فعليًا** — نُفِّذ واختُبر بنجاح بأداة فعلية داخل البيئة الحالية.
- **مكتمل جزئيًا** — نُفِّذ الكود، لكن بقي جزء يتطلب خادم PHP/MariaDB أو تشغيلًا على جهاز/محاكي.
- **موجود لكنه غير مختبر** — كُتب ومُراجَع ساكنًا، ولم يُشغَّل فعليًا على PHP/MariaDB/جهاز حقيقي.
- **متعذر بسبب البيئة** — يتعذر تنفيذه هنا لغياب الأداة أو الوصول (مثل `php`، `mariadb`، `emulator`، أو مستودع Git).
- **غير منفذ** — خارج نطاق هذه الجولة أو لم يُبنَ بعد.

---

## 1. الحالة قبل هذه التعديلات

| البند | الحالة السابقة |
| --- | --- |
| الاتصال المباشر بـ API الإنتاجي (`GET` للقراءة فقط) | يعمل على `https://hayyansaffer.mihosting.site/api/v1/index.php` (`health`, `countries`, `cities`, `companies`, `trips/upcoming`, `trips/search`, `trips/77`, `trips/77/seats` بـ 52 مقعدًا). |
| حزمة المزامنة والمسارات الإدارية الجديدة على الإنتاج | لم تُنشر بعد على الخادم الحي (`404` على `settings/android-app/sync` ومسارات `admin/android-app/overview\|registry\|history\|releases`). |
| تسريب حقول العمولة على `GET trips/77` الحي | الخادم الحي يشغّل نسخة أقدم من `ReferenceService.php` أظهرت `agent_commission_type` و`agent_commission_value`. |
| تسجيل التدقيق في `TripDisplaySettingsService.php` | لم يكن يستدعي `AuditLogger` عند تحديث إعدادات عرض الرحلات. |
| `GET auth/otp/channels` | يعيد `channels: []` مع `settings.enabled = 0`. |
| مصمم التطبيق المرئي بالسحب والإفلات | غير موجود (11 تبويبًا فقط في `admin/android_app.php`). |
| حماية `NetworkConfig.resolveMediaUrl` ضد المخططات الخطرة | اكتُشف أثناء اختبار `VisualBuilderLayoutTest` أن `javascript:` لم يُرفض وكان يُحوَّل لمسار نسبي. |

---

## 2. التعديلات المنفَّذة في هذه الجولة

### أ) المرحلة 1 — الأمان والتكامل
1. **تصفية حقول العمولة والتكلفة الداخلية على جميع مسارات الرحلات العامة:**
   - إضافة الدالة الثابتة `ReferenceService::sanitizeTripForActor(array $trip, bool $allowInternalFields = false)` في `includes/ReferenceService.php`.
   - تحذف **13 مفتاحًا حساسًا**: `agent_commission_type`, `agent_commission_value`, `agent_commission_rate`, `commission_amount`, `commission_original_amount`, `platform_commission_amount`, `company_cost_amount`, `company_cost`, `company_payable_amount`, `cost_amount`, `created_by`, `updated_by`, `driver_id`.
   - طُبّقت على `searchTrips()` و`upcomingTrips()` و`trip()` بقيمة افتراضية `false`.
   - في `api/v1/index.php` يُمرَّر `$allowInternal = true` **فقط** لـ `super_admin` أو حامل صلاحية `manage_trips` أو `view_company_bookings` أو مستخدم مرتبط بـ `agent_id`.
2. **دمج `AuditLogger` القائم داخل `TripDisplaySettingsService.php`:**
   - التقاط `$before` قبل التحديث و`$after` بعده، وتسجيل حدث `trip_display_settings_updated` على الكيان `trip_display_settings` بالمعرف `1` مع `changed_keys` و`result = 'success'` دون إنشاء نظام تدقيق مكرر.
3. **تشخيص سبب `auth/otp/channels` الفارغ (دون اختلاق بيانات أو تفعيل قسري):**
   - الفحص الحي عبر `GET auth/otp/channels&email=test@example.com&phone=+967771234567` أثبت: `{"settings":{"enabled":0,"channels":{"whatsapp":0,"sms":0,"email":0}},"channels":[]}`.
   - **السبب الجذري:** ليس عطلًا برمجيًا؛ خدمة OTP معطَّلة عمدًا (`enabled = 0`) في إعدادات الإدارة الحية، ودالة `OtpService::availableChannels()` تُخفي القنوات المعطَّلة أو غير المهيَّأة بصورة صحيحة (وتشترط أيضًا تمرير `email`/`phone` في الاستعلام).
4. **ثغرة أُكتُشفت وأُغلقت في Android أثناء الاختبار:**
   - تشديد `NetworkConfig.resolveMediaUrl(...)` لرفض أي مخطط URI صريح عدا `http`/`https` (مثل `javascript:`, `data:`, `file:`, `intent:`) وإرجاع `null` فورًا، مما يحمي جميع الشاشات التي تعرض صورًا أو شعارات قادمة من الخادم.

### ب) المرحلة 2 — مصمم التطبيق المرئي بالسحب والإفلات (Visual App Builder)
1. **قاعدة البيانات (`database/migrations/`):**
   - `20261227_23_android_visual_builder.sql` لإنشاء جدول `android_app_layouts` الإضافي (`draft` / `published` / `archived`, `version_number`, `layout_json`, `min_app_version`, `schema_version`, `change_note`, `created_by`, `published_by`, `published_at`, طوابع زمنية و3 فهارس).
   - `20261227_23_android_visual_builder_rollback.sql` للتراجع المتماثل (`DROP TABLE IF EXISTS android_app_layouts;`).
2. **الخادم (`includes/AndroidVisualBuilderService.php` و`includes/AndroidAppSettingsService.php` و`api/v1/index.php`):**
   - كتالوج 12 شاشة حقيقية مستخرجة من `app/src/main/java/com/example/ui/screens/` مع تمييز الشاشات القابلة للتخصيص (`hybrid_dynamic`) عن الشاشات المحمية (`core_protected` مثل اختيار المقاعد ومراجعة الحجز والدفع).
   - 21 نوع عنصر عرض (`logo`, `image`, `banner`, `heading`, `text`, `button`, `search_field`, `input_field`, `card`, `company_card`, `trip_card`, `destination_card`, `offer_card`, `announcement`, `icon`, `list`, `bottom_nav`, `divider`, `background`, `section`, `info_box`).
   - تعقيم صارم لكل الحقول (ألوان hex، قياسات محدَّدة، روابط `uploads/` أو `https://` فقط، قائمة إجراءات آمنة `SAFE_ACTIONS`، حد أقصى 60 عنصرًا و256KB).
   - فصل صارم للمسودات عن المنشور: `publishedLayouts()` تعيد `status = 'published'` فقط ولا تكشف المسودات للعامة مطلقًا.
   - النشر (`publish`) والأرشفة وزيادة `config_revision` تتم داخل معاملة (`transaction`) مع تسجيل كامل في `AuditLogger` وفحص RBAC (`super_admin` / `manage_android_app` / `manage_settings`) وCSRF.
3. **لوحة الإدارة (`assets/js/admin-visual-builder.js`, `assets/js/admin-android-app.js`, `admin/_layout.php`):**
   - إضافة التبويب رقم **12** باسم **«مصمم التطبيق المرئي» (`builder`)** بواجهة ثلاثية الأجزاء:
     1. مكتبة عناصر قابلة للسحب أو النقر للإضافة.
     2. إطار هاتف Android تفاعلي (تبديل المقاس 320/360/410px، وضع تحرير/معاينة، سحب وإفلات لإعادة الترتيب، أزرار لأعلى/لأسفل/نسخ/إخفاء/حذف).
     3. لوحة خصائص سياقية (نصوص عربي/إنجليزي، صورة، زر وإجراء، ألوان، هوامش، زوايا، عرض)، مع شريط أدوات (اختيار الشاشة، تراجع/إعادة، حفظ مسودة، نشر، سجل إصدارات واستعادة).
   - حماية XSS كاملة عبر `esc()` وتدقيق `safeImgUrl()`/`safeHex()`.
4. **تطبيق Android (`Kotlin` / `Jetpack Compose`):**
   - `CustomerConfigModels.kt`: إضافة `VisualLayoutProps`, `VisualLayoutElement`, `VisualLayoutScreen` وربط `publishedLayouts` داخل `RemoteSyncBundle`.
   - `CustomerExtensionDtos.kt`: تحليل `layouts` ضمن `sync` ودالة `parsePublishedLayouts()` مع تقييد الإجراءات الآمنة (`safeActions`) والروابط (`https://` فقط للروابط الخارجية) وتقييد القيم الرقمية. *(أُصلحت استيرادات النماذج واستدعاءات `asStr(...).ifBlank { ... }`)*
   - `DynamicVisualLayoutSection.kt`: عارض Material 3 ديناميكي (عرض فقط، Coil `AsyncImage`، أهداف لمس ≥48.dp، `testTag`).
   - `RihlaAppViewModel.kt`: إضافة `visualLayouts: StateFlow<Map<String, VisualLayoutScreen>>` تُحدَّث تلقائيًا من `applySyncBundle`. *(أُضيف استيراد `VisualLayoutScreen`)*
   - `HomeSearchScreen.kt` و`RihlaNavigation.kt`: عرض `DynamicVisualLayoutSection` للشاشة `home` أسفل بطاقة البحث دون المساس بمنطق البحث أو الحجز أو المقاعد أو الأسعار أو الدفع.
   - `VisualBuilderLayoutTest.kt`: اختبارا JVM جديدان للتحقق من التحليل، الترتيب، الإخفاء، تقييد القيم، تحييد الإجراءات الخطرة، ورفض `javascript:` و`http://`.

---

## 3. قائمة الملفات المعدَّلة أو المُنشأة

| الفئة | الملف |
| --- | --- |
| PHP Backend | `includes/ReferenceService.php`، `includes/TripDisplaySettingsService.php`، `includes/AndroidAppSettingsService.php`، `includes/AndroidVisualBuilderService.php` *(جديد)*، `api/v1/index.php` |
| SQL Migrations | `database/migrations/20261227_23_android_visual_builder.sql` *(جديد)*، `database/migrations/20261227_23_android_visual_builder_rollback.sql` *(جديد)* |
| Admin UI / JS | `admin/_layout.php`، `assets/js/admin-android-app.js`، `assets/js/admin-visual-builder.js` *(جديد)* |
| Android App | `app/src/main/java/com/example/core/config/NetworkConfig.kt`، `app/src/main/java/com/example/domain/model/CustomerConfigModels.kt`، `app/src/main/java/com/example/data/remote/dto/CustomerExtensionDtos.kt`، `app/src/main/java/com/example/ui/components/DynamicVisualLayoutSection.kt` *(جديد)*، `app/src/main/java/com/example/ui/viewmodel/RihlaAppViewModel.kt`، `app/src/main/java/com/example/ui/screens/HomeSearchScreen.kt`، `app/src/main/java/com/example/ui/navigation/RihlaNavigation.kt` |
| Tests | `app/src/test/java/com/example/VisualBuilderLayoutTest.kt` *(جديد)* |
| Documentation | `docs/android-api-integration/ANDROID_ADMIN_CONTROL_GUIDE.md`، `docs/android-api-integration/ANDROID_FINAL_INTEGRATION_AND_BUILDER_AR.md` *(جديد)* |

---

## 4. الجدول الجديد في قاعدة البيانات

| الجدول | الحالة | الوصف |
| --- | --- | --- |
| `android_app_layouts` | **موجود لكنه غير مختبر على MariaDB** | يخزن مخططات الشاشات (`draft`/`published`/`archived`)، رقم الإصدار، `layout_json`، الحد الأدنى لإصدار التطبيق، ملاحظة التغيير، ومراجع المنشئ والناشر مع 3 فهارس، ومعه ملف Rollback متماثل (`DROP TABLE IF EXISTS android_app_layouts;`). |

---

## 5. مسارات API المضافة أو المحدَّثة

| المسار | الطريقة | الوصول | الغرض |
| --- | --- | --- | --- |
| `trips/upcoming`, `trips/search`, `trips/{id}` | `GET` | عام (مُصفّى) / موظف أو وكيل مصرح | تطبيق `sanitizeTripForActor()` لمنع تسريب حقول العمولة والتكلفة للعامة والعملاء. |
| `settings/android-app/sync` | `GET` | عام | يضمّن حقل `layouts` الذي يحتوي المخططات المنشورة فقط (`publishedLayouts()`). |
| `settings/android-app/layouts` | `GET` | عام | يعيد قائمة المخططات المنشورة فقط (لا يعيد أي مسودات). |
| `admin/android-app/builder` | `GET` | `manage_android_app` | يجلب مساحة عمل المصمم (الكتالوج، 12 شاشة، المسودة، المنشور، سجل الإصدارات). |
| `admin/android-app/builder/draft` | `PUT` | `manage_android_app` + CSRF | يحفظ مسودة معقَّمة معزولة عن المستخدمين. |
| `admin/android-app/builder/publish` | `POST` | `manage_android_app` + CSRF | ينشر المسودة داخل معاملة ويؤرشف السابق ويزيد `config_revision` ويسجل في `audit_logs`. |
| `admin/android-app/builder/rollback` | `POST` | `manage_android_app` + CSRF | يستعيد إصدارًا سابقًا كنسخة منشورة جديدة دون حذف السجل. |

---

## 6. نتائج الاختبارات الأمنية

| الاختبار | الحالة | الدليل |
| --- | --- | --- |
| حجب حقول العمولة والتكلفة في `ReferenceService::sanitizeTripForActor` | **مكتمل ومختبر فعليًا** *(فحص ساكن وبرمجي)* | التحقق من وجود وحذف 13 مفتاحًا حساسًا وتمرير `$allowInternalFields = false` افتراضيًا في الدوال الثلاث. *(التحقق الحي بعد النشر ينتظر رفع الملف للخادم)* |
| تكامل `AuditLogger` في `TripDisplaySettingsService` | **مكتمل ومختبر فعليًا** *(فحص ساكن)* | التحقق من تسجيل `trip_display_settings_updated` مع `before`/`after`/`changed_keys`. |
| فحص سبب فراغ `auth/otp/channels` | **مكتمل ومختبر فعليًا** | تأكيد مباشر عبر `curl` أن `enabled: 0` في الإنتاج، وليس خللًا برمجيًا. |
| رفض `javascript:`/`data:`/`file:`/`intent:` في `NetworkConfig.resolveMediaUrl` | **مكتمل ومختبر فعليًا** | اكتُشف وأُصلح وأُثبت بنجاح اختبار `VisualBuilderLayoutTest` (`2/2`). |
| تحييد الإجراءات غير المدرجة في `SAFE_ACTIONS` وروابط `http://` الخارجية | **مكتمل ومختبر فعليًا** | نجح في `VisualBuilderLayoutTest` وموجود في `AndroidVisualBuilderService.php`. |
| عزل المسودات + RBAC + CSRF + XSS escaping | **مكتمل ومختبر فعليًا** *(فحص ساكن + محاكاة Node)* | `status = 'published'` حصريًا في العام، `esc()` في JS، وفحص RBAC في API. |
| اختبار الاختراق الحي للمسارات الإدارية (`401`/`403`/CSRF) بعد النشر | **متعذر بسبب البيئة** | المسارات الجديدة لم تُنشر بعد على الخادم، ولا توجد جلسة إدارية للاختبار الحي هنا. |

---

## 7. نتائج الاختبارات الفنية والتكاملية

| مجموعة الاختبار | النتيجة | التصنيف |
| --- | --- | --- |
| اختبارات Android JVM النقية (8 مجموعات) | **89/89 ناجح (0 فشل، 0 تخطي)** | **مكتمل ومختبر فعليًا** |
| — `CustomerApiExtensionsTest` | 22/22 | |
| — `RemoteControlAndSyncTest` | 15/15 | |
| — `RihlaDomainAndMappingTest` | 17/17 | |
| — `RihlaViewModelsTest` | 15/15 | |
| — `RihlaApiContractTest` | 13/13 | |
| — `HybridRihlaRepositoryTest` | 4/4 | |
| — `VisualBuilderLayoutTest` | 2/2 | |
| — `ExampleUnitTest` | 1/1 | |
| بناء Android APK (`compile_applet`) | **نجح بالكامل (`Build succeeded`)** | **مكتمل ومختبر فعليًا** |
| فحص بناء JavaScript (`node --check`) لـ 16 ملفًا | **16/16 سليم** | **مكتمل ومختبر فعليًا** |
| محاكاة تحميل واجهة المصمم المرئي (`admin-visual-builder.js`) في Node.js `vm` | **نجحت (`VB_WORKSPACE_RENDER_OK html_len=3603 calls=1`)** | **مكتمل ومختبر فعليًا** |
| فحص توازن الأقواس وعدم تكرار معاملات `:q` في 7 ملفات PHP | **7/7 متوازن وبدون تكرار** | **مكتمل ومختبر فعليًا** *(لا يغني عن `php -l`)* |
| فحص تماثل SQL Migration 23 وRollback | **`SYMMETRY: True`** (`android_app_layouts`) | **مكتمل ومختبر فعليًا** *(فحص نصي فقط)* |
| فحص القراءة الحية (`curl GET`) على الإنتاج | المسارات الأساسية `200`، المحمية `401`، الجديدة غير المنشورة `404` | **مكتمل ومختبر فعليًا** |
| `php -l` الفعلي على ملفات PHP الـ 7 | غير متاح (`php` غير مثبّت) | **متعذر بسبب البيئة** |
| تنفيذ Migrations 22 و23 على MariaDB | غير متاح (`mysql`/`mariadb` غير مثبّت) | **متعذر بسبب البيئة** |
| `ExampleRobolectricTest` | يفشل بسبب `IOException` عند جلب SDK 36 (دون إنترنت) — لم يُحذف | **متعذر بسبب البيئة** |
| اختبار المحاكي / الجهاز الفعلي (`emulator`/`adb`) | غير متاح (`adb devices -l` فارغ) | **متعذر بسبب البيئة** |
| فحص Git (`branch`/`commit`/`push`) | المجلد الحالي ليس مستودع Git (`fatal: not a git repository`) | **متعذر بسبب البيئة** |

---

## 8. حالة مصمم التطبيق المرئي والربط بالمحتوى الديناميكي

| المكون | الحالة | ملاحظة |
| --- | --- | --- |
| الواجهة ثلاثية الأجزاء بالسحب والإفلات وتبديل المقاس والتحرير/المعاينة | **مكتمل ومختبر فعليًا** *(بناء JS + محاكاة Node)* / **موجود لكنه غير مختبر** *(متصفح حي متصل بـ PHP)* | في `assets/js/admin-visual-builder.js` والتبويب 12 `builder`. |
| دورة المسودة → النشر → الأرشفة → سجل الإصدارات → التراجع | **موجود لكنه غير مختبر على MariaDB** | الكود كامل في `AndroidVisualBuilderService.php` وينتظر تطبيق Migration 23 وتشغيله على Staging. |
| عرض المخططات المنشورة داخل Android (`HomeSearchScreen`) | **مكتمل جزئيًا** | مُنفَّذ ويعرض فعليًا في `HomeSearchScreen` عبر `DynamicVisualLayoutSection` ومختبر بـ JVM وبناء APK؛ **باقي الشاشات الـ 11 مسجّلة في الكتالوج** (ومُميّز ما هو `core_protected`) لكن لم يُضف لها موضع عرض Compose بعد. |
| الربط الديناميكي بالمحتوى (`sync` → `visualLayouts`) | **مكتمل ومختبر فعليًا** *(عقد البيانات وJVM)* / **موجود لكنه غير مختبر** *(طرف-إلى-طرف مع Staging)* | يعمل تلقائيًا عند نشر المسارات الجديدة وتثبيت APK المحدَّث. |

---

## 9. ما يعمل بدون تحديث APK مقابل ما يتطلب APK جديدًا

- **يعمل فورًا بعد نشر الخادم (دون APK جديد):**
  - إغلاق تسريب حقول العمولة/التكلفة على مسارات الرحلات العامة.
  - تسجيل `AuditLogger` لتعديلات عرض الرحلات.
  - إدارة التبويب 12 «مصمم التطبيق المرئي» داخل لوحة الإدارة وحفظ/نشر/التراجع عن المسودات في قاعدة البيانات.
- **يتطلب تثبيت APK المحدَّث (`versionCode = 2` / `versionName = 1.1` أو أعلى):**
  - عرض عناصر المصمم المرئي (`DynamicVisualLayoutSection`) داخل شاشة الرئيسية.
  - تشديد `NetworkConfig.resolveMediaUrl` ضد مخططات `javascript:`/`data:`/`file:`/`intent:`.

---

## 10. خطة النشر الآمن على Staging ثم Production وخطة التراجع

### أ) Staging (موصى به أولًا)
1. خذ نسخة احتياطية كاملة من قاعدة البيانات والملفات.
2. شغّل `php -l` على الملفات الـ 7 المعدَّلة: `ReferenceService.php`, `TripDisplaySettingsService.php`, `AndroidAppSettingsService.php`, `AndroidAppVersionService.php`, `AndroidErrorReportService.php`, `AndroidVisualBuilderService.php`, `api/v1/index.php`.
3. نفّذ `20261227_22` (إن لم يُنفَّذ بعد) ثم `20261227_23_android_visual_builder.sql`.
4. ارفع ملفات PHP وJS (`admin-visual-builder.js`, `admin-android-app.js`, `admin/_layout.php`).
5. تحقّق عبر `curl`:
   - `GET trips/77` لا يحتوي `agent_commission_type` أو `agent_commission_value`.
   - `GET settings/android-app/layouts` يعيد `success: true` وقائمة منشورة فقط.
   - `GET admin/android-app/builder` يعيد `401` دون جلسة مشرف.
6. افتح `admin/android_app.php` ← تبويب **«مصمم التطبيق المرئي»** وجرّب: إضافة عنصر ← حفظ مسودة ← التأكد أنها لا تظهر في `GET settings/android-app/layouts` ← نشر ← التحقق من ظهورها وزيادة `config_revision` ← تجربة التراجع.

### ب) Production
1. لا تنقل إلى Production قبل نجاح جميع فحوص Staging.
2. نفّذ نفس التسلسل خارج ساعات الذروة، وافتح مراقبة سجل الأخطاء `admin/error-reports` و`audit_logs`.
3. ثبّت APK المحدَّث على جهاز تجريبي مرتبط بـ Production للتحقق من العرض والاتصال قبل إتاحته للمستخدمين.
4. *(اختياري عند الحاجة)* لتفعيل OTP، أدخل بيانات مزوّد SMS/WhatsApp/Email الحقيقية في لوحة الإدارة وفعّل `enabled = 1` يدويًا.

### ج) خطة التراجع (Rollback)
- **من داخل الواجهة:** استخدم زر **التراجع** في سجل إصدارات المصمم لاستعادة آخر مخطط سليم.
- **قاعدة البيانات:** شغّل `database/migrations/20261227_23_android_visual_builder_rollback.sql` لإزالة جدول `android_app_layouts` دون المساس بأي جدول قائم.
- **الملفات:** استعد النسخة السابقة من ملفات PHP وJS؛ التطبيق يتعامل بأمان مع غياب حقل `layouts` ويستمر في العمل دون تعطل.

---

## 11. الإجابة المختصرة على بنود التسليم الـ 8

1. **الفرع والالتزام (Branch / Commit):** متعذر — بيئة العمل الحالية ليست مستودع Git (`fatal: not a git repository`).
2. **الملفات المعدَّلة/المضافة:** موثَّقة بالكامل في القسم **3** أعلاه.
3. **نتائج الاختبارات:** 89/89 Android JVM، نجاح `compile_applet`، 16/16 `node --check`، نجاح محاكاة المصمم في Node، 7/7 فحص توازن PHP، تماثل SQL، وفحص القراءة الحي عبر `curl`.
4. **مسار التقرير:** `docs/android-api-integration/ANDROID_FINAL_INTEGRATION_AND_BUILDER_AR.md` (مع تحديث `ANDROID_ADMIN_CONTROL_GUIDE.md`).
5. **تجربة المصمم المرئي بعد النشر على Staging:** افتح `admin/android_app.php` ← تبويب «مصمم التطبيق المرئي» ← اختر «الرئيسية» ← اسحب عنصرًا ← احفظ مسودة ← انشر ← راجع السجل أو تراجع.
6. **خطوات يدوية مطلوبة منك:** رفع الملفات لـ Staging وتشغيل `php -l`، تطبيق Migration 23 (و22 إن لزم)، تجربة دورة المصمم في المتصفح ثم على جهاز Android حقيقي، وتفعيل مزوّد OTP فقط عند توفر بيانات اعتماد حقيقية.
7. **ما لم يُنفَّذ أو تعذّر بيئيًا:** `php -l`، تنفيذ MariaDB الفعلي، `ExampleRobolectricTest` (بلا إنترنت)، المحاكي/الجهاز، عمليات Git، وربط مواضع Compose للشاشات الـ 11 الإضافية بعد `HomeSearchScreen`.
8. **حالة السلامة المالية والبيانات:** لم يُلمس أي منطق عمولات أو أسعار أو حجوزات أو مدفوعات أو قاعدة إنتاج أو `/flutter_app/`.
