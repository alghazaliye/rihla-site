# تقرير إصلاح عيوب مصمم التطبيق المرئي وإغلاق فجوات القبول قبل اختبار Staging

> **تاريخ التقرير:** 2026-12-27  
> **الحالة:** **تم إصلاح العيوب الأربعة الأساسية وتصحيح ترتيب التبويب وربط مصادر البيانات الحقيقية المتاحة — لا يُعلن القبول النهائي ولا يُوصى بالنشر الإنتاجي قبل اختبار Staging الحي.**  
> **الفرع والالتزام (Git Branch / Commit):** **متعذر** — المجلد الحالي ليس مستودع Git (`fatal: not a git repository`).  
> **القيود المحترمة:** لم يُلمس الإنتاج أو قاعدة الإنتاج أو مجلد `/flutter_app/` أو منطق الحجوزات/المدفوعات/العمولات/الأرصدة، ولم يُنشر APK، ولم تُحذف أي سجلات إصدارات أو اختبارات.

---

## 1. العيوب الأربعة الأساسية + التحسينات المُصلحة

### العيب #1: تعارض المسودة القديمة مع النشر والتراجع
- **سبب العيب من الكود السابق:** في `includes/AndroidVisualBuilderService.php` كانت `publish()` و`rollback()` تؤرشفان الصف `published` السابق فقط وتُبقيان صف `draft` القديم نشطًا. عند إعادة فتح المحرر بعد النشر أو التراجع، كانت `getWorkspace()` تُعيد المسودة القديمة بدل النسخة المنشورة.
- **الحل البرمجي:**
  - داخل المعاملة (`transaction`) في `publish()` (التي تستدعيها `rollback()` أيضًا)، تتم أرشفة أي صفوف `status = 'draft'` لنفس الشاشة (`status = 'archived'`) **دون حذف أي سجل تاريخي**.
  - إضافة الحقلين `has_unsaved_draft` و`base_published_version` إلى `getWorkspace()`، وتسجيل `archived_draft_count` و`config_revision_bumped` في `audit_logs`.
  - إظهار شارة واضحة داخل واجهة المصمم تميّز بين **«توجد مسودة محفوظة غير منشورة»** و**«متطابق مع النسخة المنشورة»**.
- **الملفات المعدَّلة:** `includes/AndroidVisualBuilderService.php`، `assets/js/admin-visual-builder.js`.

### العيب #2: تأخر تحديث المعاينة وعدم دخول الكتابة في سجل Undo/Redo
- **سبب العيب من الكود السابق:** في `assets/js/admin-visual-builder.js` كان معالج الخصائص يستدعي `draw()` عند حدث `change` (فقدان التركيز) فقط، ولا يستدعي `pushUndo()` أثناء `input`.
- **الحل البرمجي:**
  - إضافة `refreshLivePreview(el)` لتحديث حاوية معاينة العنصر `[data-vb-el-preview]` ومؤشرات شريط الأدوات فورًا على كل حدث `input` **دون إعادة رسم الحقل النشط أو فقدان موضع المؤشر**.
  - إضافة تجميع ذكي للقطات التراجع (`beginCoalescedEditUndo(burstKey)` بمهلة تجميع 650ms لكل `(elementId, propKey)`) مع `flushPendingEditUndo()` قبل الحفظ/النشر/التراجع/الإعادة/التبديل حتى لا تضيع أي كتابة ولا تُسجَّل كل ضغطة مفتاح كنسخة مستقلة.
  - إضافة قائمة سماح صريحة لـ `image_fit` (`cover` / `contain` / `fill`) لمنع حقن أنماط CSS.
- **الملفات المعدَّلة:** `assets/js/admin-visual-builder.js`.

### العيب #3: تجاوز حد 256KB عند النشر والتراجع
- **سبب العيب من الكود السابق:** فحص `strlen($json) > self::MAX_LAYOUT_BYTES` كان موجودًا داخل `saveDraft()` فقط، ولم يكن موجودًا في `publish()` أو `rollback()`.
- **الحل البرمجي:**
  - توحيد الفحص داخل الدالة `encodeAndAssertLayoutSize(array $elements): string` باستخدام `json_encode(..., JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR)` وفحص الطول البايتي الدقيق (`strlen` بترميز UTF-8) قبل فتح المعاملة أو الكتابة في `saveDraft()` و`publish()` و`rollback()`.
  - إضافة فحص بايتي مطابق في جهة المتصفح (`utf8ByteLength()` عبر `TextEncoder`) قبل إرسال طلبات `draft`/`publish` لتقديم رسالة خطأ فورية، مع بقاء الخادم هو المرجع الإلزامي.
- **الملفات المعدَّلة:** `includes/AndroidVisualBuilderService.php`، `assets/js/admin-visual-builder.js`.

### العيب #4: احتفاظ التطبيق بالتصميم القديم عند عودة قائمة منشورة فارغة (`layouts: []`)
- **سبب العيب من الكود السابق:** `RihlaAppViewModel.kt` كان يتحقق من `if (bundle.publishedLayouts.isNotEmpty())`، فإذا حذف الخادم آخر تخطيط منشور وأعاد `"layouts": []` كان التصميم القديم يبقى في الذاكرة.
- **الحل البرمجي:**
  - إضافة `hasLayoutsField: Boolean = false` إلى `RemoteSyncBundle` (`CustomerConfigModels.kt`) وتعبئتها في `CustomerExtensionParser.parseSyncBundle()` فقط عند وجود المفتاح `"layouts"` كمصفوفة فعلية في JSON.
  - تحديث `RihlaAppViewModel.applySyncBundle(bundle, fromCache)` لمسح `_visualLayouts` إلى `emptyMap()` عند عودة `hasLayoutsField = true` بقائمة فارغة، مع **عدم مسحه** إذا غاب المفتاح عن خادم قديم، ومع **الحفاظ على آخر نسخة سليمة محليًا** عند فشل الاتصال ووسمها عبر `visualLayoutsFromCache: StateFlow<Boolean>`.
- **الملفات المعدَّلة:** `app/src/main/java/com/example/domain/model/CustomerConfigModels.kt`، `app/src/main/java/com/example/data/remote/dto/CustomerExtensionDtos.kt`، `app/src/main/java/com/example/ui/viewmodel/RihlaAppViewModel.kt`.

### إصلاحات إضافية مرتبطة بالتقرير السابق
- **تصحيح موضع التبويب:** نقل `{ key: 'builder', ... }` إلى الموضع **12** (نهاية مصفوفة `TABS`) في `assets/js/admin-android-app.js` دون تكرار أي تبويب أو تغيير بقية التبويبات الـ 11، مع دعم الوصول المباشر عبر `?tab=builder` أو `#builder`.
- **توحيد RBAC:** تعديل `AndroidVisualBuilderService::assertPermission()` لتطابق مسارات `api/v1/index.php` (`super_admin` أو `manage_android_app` فقط).
- **إشعار `config_revision_bumped`:** إرجاع حالة نجاح زيادة `config_revision` من `bumpAppConfigRevision()` وإظهار تحذير واضح في لوحة الإدارة إذا لم يُطبّق الترحيل 22 بعد.
- **ربط مصادر البيانات الحية المتاحة فقط (دون أي بيانات وهمية):** تحديث `DynamicVisualLayoutSection.kt` و`HomeSearchScreen.kt` لربط:
  - `upcoming_trips` ← `bookingState.upcomingTrips` الحقيقي (`GET trips/upcoming`) مع حالات التحميل/الفراغ/الخطأ.
  - `destinations` ← `bookingState.cities` الحقيقي (`GET cities`) مع حالات التحميل/الفراغ/الخطأ.
  - `companies` ← الشركات النشطة الفعلية المستخرجة من `upcomingTrips` (دون اختلاق شركات).
  - `offers` ← **لا يوجد مسار API فعلي للعروض في الخادم بعد**، لذلك يعرض رسالة فراغ صادقة دون أي عروض وهمية.

---

## 2. قائمة الملفات المعدَّلة

- **PHP Backend:** `includes/AndroidVisualBuilderService.php`
- **Admin JS:** `assets/js/admin-android-app.js`، `assets/js/admin-visual-builder.js`
- **Android App:** `app/src/main/java/com/example/domain/model/CustomerConfigModels.kt`، `app/src/main/java/com/example/data/remote/dto/CustomerExtensionDtos.kt`، `app/src/main/java/com/example/ui/viewmodel/RihlaAppViewModel.kt`، `app/src/main/java/com/example/ui/components/DynamicVisualLayoutSection.kt`، `app/src/main/java/com/example/ui/screens/HomeSearchScreen.kt`
- **Tests:** `app/src/test/java/com/example/VisualBuilderLayoutTest.kt`، `app/src/test/java/com/example/RemoteControlAndSyncTest.kt`
- **Docs:** `docs/android-api-integration/ANDROID_VISUAL_BUILDER_BUGFIX_REPORT_AR.md` *(هذا التقرير)*

---

## 3. الاختبارات المنفَّذة ونتائجها الفعلية

| الاختبار | الأداة / الطريقة | النتيجة |
| --- | --- | --- |
| اختبارات Android JVM النقية (8 مجموعات) | `./gradlew :app:testDebugUnitTest --tests ...` | **91/91 ناجح (0 فشل، 0 تخطي)** |
| — `RemoteControlAndSyncTest` (يشمل اختبار العيب #4 الجديد) | JVM | **16/16** |
| — `VisualBuilderLayoutTest` (يشمل `hasLayoutsField` الجديد) | JVM | **3/3** |
| — بقية المجموعات الـ 6 (`CustomerApiExtensions`, `HybridRepo`, `ApiContract`, `Domain`, `ViewModels`, `Example`) | JVM | **72/72** |
| بناء Android APK الكامل | `compile_applet` | **نجح (`Build succeeded - the applet is compiled`)** |
| فحص بناء JavaScript | `node --check` على `admin-visual-builder.js` و`admin-android-app.js` | **ناجح** |
| ترتيب التبويبات ومنع التكرار | Node.js assertion | **`TAB_ORDER_OK count=12 builder_pos=12`** |
| قائمة سماح `image_fit` ومنع حقن CSS | Node.js assertion | **`IMAGE_FIT_ALLOWLIST_OK`** |
| حد 256KB البايتي (شامل العربية ثنائية البايت UTF-8) | Node.js assertion | **`UTF8_256KB_BOUNDARY_OK`** |
| دورة المسودة → النشر → التراجع → إعادة التحميل (العيب #1) | Node.js stateful simulation | **`STALE_DRAFT_FIXED_OK history_preserved=5`** |
| توحيد رفض >256KB على `draft` و`publish` (العيب #3) | Node.js stateful simulation | **`UNIFIED_256KB_ENFORCED_OK`** |
| المعاينة الحية أثناء الكتابة + تجميع Undo/Redo (العيب #2) | Node.js interactive DOM stub | **`LIVE_PREVIEW_AND_COALESCED_UNDO_REDO_OK`** |
| فحص ساكن لتعديلات `AndroidVisualBuilderService.php` | Python assertion | **`PHP_VISUAL_BUILDER_FIXES_STATIC_OK`** |

### ما تعذّر اختباره في هذه البيئة (أدوات غير متوفرة)
- `php -l` الفعلي على ملفات PHP (`php` غير مثبّت).
- تنفيذ Migrations 22 و23 وRollback على MariaDB (`mysql`/`mariadb` غير مثبّت).
- فتح لوحة الإدارة في متصفح حقيقي وتجربة السحب والإفلات الفعلي ولقطات الشاشة (`chromium`/`playwright` غير متوفرة).
- تشغيل تطبيق Android على محاكي أو جهاز فعلي (`emulator` غير متوفر، `adb devices -l` فارغ).
- `ExampleRobolectricTest` (يتعذر جلب SDK 36 دون إنترنت — لم يُحذف).
- إنشاء فرع/التزام Git (المجلد ليس مستودع Git).

---

## 4. حالة قاعدة البيانات والترقيات

- لم يُضف أي جدول جديد أو Migration جديدة في هذه الجولة (استُخدم جدول `android_app_layouts` القائم من `20261227_23_android_visual_builder.sql` مع ملف التراجع المتماثل `20261227_23_android_visual_builder_rollback.sql`).
- تذكير مهم: يجب تطبيق Migration 22 (`config_revision`) **قبل** Migration 23 على Staging حتى يرجع `config_revision_bumped = true` وتعمل المزامنة التلقائية مع `/sync`.

---

## 5. جرد نطاق الشاشات الفعلي (دون مبالغة)

| التصنيف | الشاشات |
| --- | --- |
| **مرتبطة فعليًا بالمصمم وتستقبل التصميم المنشور** | **الصفحة الرئيسية (`HomeSearchScreen.kt`)** فقط *(منطقة `DynamicVisualLayoutSection` أسفل بطاقة البحث، موصولة بمصادر `upcoming_trips` و`destinations` و`companies` الحية؛ لا تعيد ترتيب نموذج البحث أو الهيرو الأصلي)*. |
| **موجودة في كتالوج الخادم لكنها غير مرتبطة بالتطبيق (تحتاج تعديل APK)** | `login`، `register`، `search` (حقول البحث نفسها)، `trip_results`، `trip_details`، `tickets`، `bookings`، `profile`، `settings`. |
| **محمية منطقيًا (`core_protected`) وتحتاج APK فقط لإضافة منطقة إرشادية** | `seat_selection` (`SeatSelectionScreen.kt`)، `booking_review` (`BookingReviewPaymentScreen.kt`). |
| **شاشات غير مدرجة في الكتالوج (تستخدم إعدادات/عناصر قائمة أخرى أو تحتاج APK)** | `SplashScreen.kt`، `OnboardingMaintenanceScreens.kt`، `NotificationsScreen.kt`، `PassengersScreen.kt`، `SavedPassengersScreen.kt`، `AccountSecuritySupportScreens.kt`. |

---

## 6. الفجوات المتبقية

1. ربط مواضع `DynamicVisualLayoutSection` في الشاشات الـ 11 الإضافية يتطلب تعديلات Compose وإصدار APK جديد.
2. مصدر البيانات `offers` لا يملك مسار API مخصصًا في Backend حاليًا.
3. قراءة `companies` مباشرة من `GET companies` (بدل استخراج الشركات من `upcomingTrips`) ستغطي الشركات التي ليس لها رحلة قادمة في الدفعة الأولى.
4. لا يوجد قيد قاعدة بيانات فريد على `(screen_key, status='published')` (التفرد مضمون داخل معاملة PHP فقط).
5. جميع الفحوص الحية على Staging (PHP/MariaDB/متصفح/جهاز Android) ما زالت معلّقة لتوفر البيئة.

---

## 7. خطوات التشغيل والاختبار على Staging وخطة التراجع

### أ) التشغيل على Staging
1. خذ نسخة احتياطية كاملة لقاعدة Staging والملفات.
2. نفّذ `php -l` على `includes/AndroidVisualBuilderService.php` و`api/v1/index.php` وبقية الملفات المعدَّلة.
3. تأكد من تطبيق Migration 22 ثم Migration 23.
4. ارفع `includes/AndroidVisualBuilderService.php` و`assets/js/admin-visual-builder.js` و`assets/js/admin-android-app.js`.
5. افتح `admin/android_app.php?tab=builder` وتحقق من ظهور التبويب رقم **12** باسم **«مصمم التطبيق المرئي»**.
6. نفّذ السيناريو الكامل (1–16): تعديل نص ← مشاهدة التحديث الفوري ← Undo/Redo ← حفظ مسودة ← إعادة تحميل ← نشر ← التحقق من شارة «متطابق مع النسخة المنشورة» ← تجربة التراجع ← إعادة التحميل والتأكد من عدم عودة المسودة القديمة ← تجربة تجاوز 256KB ← تجربة `layouts: []` ← اختبار انقطاع الإنترنت ثم عودته على جهاز Android حقيقي.

### ب) التراجع عند أي مشكلة
- **المخططات:** استخدم زر **استعادة** داخل سجل الإصدارات لاسترجاع أي نسخة منشورة سابقة (أو `POST admin/android-app/builder/rollback`).
- **قاعدة البيانات:** شغّل `database/migrations/20261227_23_android_visual_builder_rollback.sql` لإزالة جدول `android_app_layouts` دون لمس أي جدول آخر.
- **الملفات:** استعد النسخة السابقة من PHP/JS؛ تطبيق Android يعامل غياب `layouts` بأمان ولا يتعطل.
