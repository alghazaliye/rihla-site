# تقرير اختبار القبول النهائي لمصمم هيا نسافر المرئي والتكامل مع Android

> **تاريخ الفحص:** 2026-12-27  
> **قرار القبول النهائي الصريح:** **لم يتحقق معيار القبول النهائي بعد داخل هذه البيئة** (الحالة: **مكتمل جزئيًا / بانتظار التحقق الحي على بيئة Staging ومتصفح حقيقي وجهاز Android**).  
> **السبب الحاسم:** نجاح بناء التطبيق واختبارات JVM ومحاكاة Node.js المحلية **ليس دليلًا** على تشغيل دورة التصميم في متصفح حقيقي مع PHP/MariaDB ورؤية التغيير داخل تطبيق Android فعلي. كما كشفت المراجعة المباشرة للكود عن **عدة عيوب وفجوات حقيقية** موثقة بدقة أدناه.  
> **التزام الشروط:** لم يُعدَّل الإنتاج ولم يُستدعَ في هذا الاختبار، ولم يُنشر APK، ولم يُدمج إلى `main`، ولم يُحذف أي اختبار، ولم يُعَد كتابة المشروع أو تعديل كوده.

---

## 1. جرد أدوات البيئة الفعلية (فحص مباشر)

| الأداة / البيئة | الحالة | الدليل |
| --- | --- | --- |
| `php` | غير متوفر | `MISSING: php` |
| `mysql` / `mariadb` / `mysqld` | غير متوفر | `MISSING` |
| `chromium` / `google-chrome` / `firefox` / `playwright` | غير متوفر | `MISSING` |
| `emulator` | غير متوفر | `MISSING: emulator` |
| `adb` | موجود دون أجهزة | `List of devices attached` (فارغ) |
| `sqlite3` | موجود | `/opt/android/sdk/platform-tools/sqlite3` *(لا يصلح لاختبار DDL الخاص بـ MariaDB)* |
| `node` | موجود | `/usr/local/bin/node` |
| `python3` | موجود | `/usr/bin/python3` |
| `git` | ليس مستودع Git | *(مؤكد من الجولة السابقة)* |

---

## 2. مراجعة الكود الفعلية (لا اعتمادًا على التقرير السابق)

تم فحص الملفات الفعلية التالية سطرًا بسطر:
- `includes/AndroidVisualBuilderService.php` (709 أسطر)
- `includes/AndroidAppSettingsService.php` (`syncBundle`)
- `includes/Auth.php` (`requirePermissions`)
- `api/v1/index.php` (مسارات `settings/android-app/sync` و`settings/android-app/layouts` و`admin/android-app/builder*`)
- `database/migrations/20261227_23_android_visual_builder.sql` و`_rollback.sql`
- `admin/android_app.php` و`admin/_layout.php`
- `assets/js/admin-visual-builder.js` (518 سطرًا) و`assets/js/admin-android-app.js`
- `app/src/main/java/com/example/ui/components/DynamicVisualLayoutSection.kt`
- `app/src/main/java/com/example/ui/viewmodel/RihlaAppViewModel.kt`
- `app/src/main/java/com/example/data/repository/CustomerConfigRepositorySupport.kt`
- `app/src/main/java/com/example/ui/navigation/RihlaNavigation.kt`
- `app/src/main/java/com/example/ui/screens/HomeSearchScreen.kt`
- جميع ملفات `app/src/main/java/com/example/ui/screens/` (17 ملفًا / 23 شاشة Composable)

### ما تأكدت صحته فعليًا في الكود
1. `admin/_layout.php:224` يحمّل `admin-visual-builder.js?v=20261227-02` قبل `admin-android-app.js?v=20261227-02` على صفحة `android_app`.
2. `admin-android-app.js:21-30` يمرّر `X-CSRF-Token` ويفكّ تغليف `json.data ?? json` بما يطابق ما تتوقعه `fetchWorkspace()` في `admin-visual-builder.js:167`.
3. `AndroidVisualBuilderService::publishedLayouts()` (أسطر 366–390) تقرأ `WHERE status = 'published'` حصريًا ولا تكشف المسودات للعامة.
4. `CustomerConfigRepositorySupport::syncAndroidConfig()` (أسطر 118–143) تحفظ JSON الكامل محليًا (`saveCachedRemoteConfigJson`) و`configRevision` عندما يكون `!bundle.upToDate`.
5. `RihlaAppViewModel::bootstrapSession()` (أسطر 143–151) تسترجع الكاش المحلي فورًا عند التشغيل وتعرضه بحالة `RemoteSyncStatus.CACHED_OFFLINE` عند فشل الاتصال.
6. `refreshRemoteConfigIfStale()` (أسطر 201–217) تستخدم `syncInFlight` (`AtomicBoolean`) + فاصل `syncIntervalMinutes` لمنع التكرار المتزامن أو المتسارع.
7. `DynamicVisualLayoutSection.kt` تفحص الألوان عبر `parseSafeHexColor`، وتفرض أهداف لمس `>= 48.dp`، ولا تحتوي على أي منطق حجز أو دفع أو عمولات.

---

## 3. نتائج اختبار دورة التصميم الكاملة (الخطوات 1–14)

> **تنبيه شفافية مهم:** تم تنفيذ الخطوات أدناه عبر **محاكاة Node.js محلية تحمّل ملف `assets/js/admin-visual-builder.js` الفعلي** وتتصل بمرآة ذاكرة لعقد `AndroidVisualBuilderService.php` و`api/v1/index.php`. **لم يُشغَّل أي متصفح حقيقي أو PHP أو MariaDB أو محاكي Android.**

| # | الخطوة | نتيجة محاكاة العقد (Node.js) | نتيجة التشغيل الفعلي (متصفح/PHP/DB/جهاز) |
| --- | --- | --- | --- |
| 1 | فتح لوحة إدارة هيا نسافر | غير مطبَّق (لا متصفح) | **متعذر بسبب البيئة** |
| 2 | فتح تبويب المصمم المرئي | **ملاحظة:** التبويب `builder` هو **رقم 2** في `TABS` (`admin-android-app.js:1046`) وليس رقم 12 | **متعذر بسبب البيئة** |
| 3 | فتح الصفحة الرئيسية داخل إطار الهاتف | نجح (`published v1 = "التصميم الأصلي V1"`) | **متعذر بسبب البيئة** |
| 4 | إضافة عنصر نص جديد | نجح عبر `makeElement('text', ...)` | **متعذر بسبب البيئة** |
| 5 | تغيير النص إلى «مرحبًا بك في هيا نسافر» | نجح في البيانات *(مع ملاحظة العيب #2: لا يتحدّث مباشرةً أثناء الكتابة)* | **متعذر بسبب البيئة** |
| 6 | إضافة صورة تجريبية | نجح (`https://hayyansaffer.mihosting.site/uploads/banners/test_acceptance.webp`) | **متعذر بسبب البيئة** |
| 7 | تغيير ترتيب أحد الأقسام بالسحب والإفلات | نجح منطقيًا (ترتيب المصفوفة `[newText, newImg, hiddenOrig]`) — **أحداث السحب الحقيقية في المتصفح لم تُختبر** | **متعذر بسبب البيئة** |
| 8 | إخفاء أحد العناصر | نجح (`is_visible: false`) | **متعذر بسبب البيئة** |
| 9 | حفظ التصميم كمسودة | نجح (`id=2, v=2, elements=3`) وسُجّل `android_layout_draft_saved` | **متعذر بسبب البيئة** |
| 10 | إعادة تحميل الصفحة والتأكد من بقاء المسودة | نجح (عادت المسودة بالعنصر المخفي والنص الجديد) | **متعذر بسبب البيئة** |
| 11 | فتح المعاينة | نجح (`renderElementPreview` يعرض النص والصورة ويستثني العنصر المخفي) | **متعذر بسبب البيئة** |
| 12 | نشر التصميم | نجح (`v3`, `config_revision: 2 -> 3`) وسُجّل `android_layout_published` | **متعذر بسبب البيئة** |
| 13 | فتح تطبيق Android والتأكد من وصول التعديلات | **عقد `/sync` نجح** (توصيل `v3` عند `since_revision=2`، و`up_to_date=true` عند إعادة الطلب بـ `rev=3`) — **العرض على Android فعلي لم يُختبر** | **متعذر بسبب البيئة** |
| 14 | إعادة التصميم إلى الإصدار السابق واختبار التراجع | **نجح للنشر العام (`v4 = "التصميم الأصلي V1"`, `rev=4`)**، **ولكن ظهر العيب الحقيقي #1** عند إعادة تحميل المحرر (بقاء المسودة القديمة!) | **متعذر بسبب البيئة** |

### دليل نصي بديل (مخرجات محاكاة Node.js الفعلية)
```text
STEP 1-3 OK: Opened home screen, published v1 = "التصميم الأصلي V1"
STEP 4-9 OK: Draft saved id=2 v=2 elements=3
ISOLATION OK: Draft NOT visible on public /layouts and /sync returns up_to_date=true
STEP 10 OK: Reload preserved draft with hidden element and text "مرحبًا بك في هيا نسافر"
STEP 11 OK: Preview renders visible text+image and excludes hidden element
STEP 12 OK: Published v3, config_revision 2 -> 3
STEP 13 OK: Sync delivered v3 to Android payload; re-sync with same rev returns up_to_date=true
STEP 14 OK: Rolled back to v1 content as published v4, config_revision=4
REAL BUG REPRODUCED: After rollback to V1, reload returns draft="مرحبًا بك في هيا نسافر" while published="التصميم الأصلي V1" (staleDraftBug=true)
SECURITY CHECKS OK: 5/5 (401 guest, 403 customer, 403 missing CSRF, XSS escaped, unsafe action/url stripped)
AUDIT LOG COUNT: 5 -> android_layout_published, android_layout_draft_saved, android_layout_published, android_layout_published, android_layout_rolled_back
```

### الصور ولقطات الشاشة
- **صور من المحرر:** **غير متوفرة** (لا يوجد متصفح أو أداة تصوير شاشة في البيئة).
- **صور قبل وبعد التعديل من Android:** **غير متوفرة** (لا يوجد محاكي Android أو جهاز متصل).

---

## 4. اختبار الاتصال والمزامنة (تحليل كود + اختبارات JVM السابقة)

| المتطلب | الحالة | الدليل |
| --- | --- | --- |
| وصول التصميم المنشور من API إلى التطبيق | **مختبر عقديًا فقط (JVM)** / **غير مختبر حيًا** | `CustomerExtensionParser.parseSyncBundle` + `RihlaAppViewModel.applySyncBundle` + `VisualBuilderLayoutTest` (2/2 من الجولة السابقة). |
| عدم تحميل المسودات للمستخدمين | **مؤكد بالكود ومحاكاة العقد** | `publishedLayouts()` تقرأ `status = 'published'` فقط (`AndroidVisualBuilderService.php:372,382,385`). |
| عدم ظهور التعديلات قبل النشر | **مؤكد بالكود ومحاكاة العقد** | حفظ المسودة لا يزيد `config_revision` ولا يغيّر الصف `published`. |
| تحديث المحتوى عند إعادة فتح التطبيق أو المزامنة | **مؤكد بالكود** | `RihlaNavigation.kt:188-190` يستدعي `refreshRemoteConfigIfStale()` عند `ON_RESUME`، و`bootstrapSession()` عند التشغيل. |
| التعامل مع انقطاع الإنترنت | **مختبر JVM** (`RemoteControlAndSyncTest`) | `bootstrap loads cached config offline when health check fails`. |
| استخدام آخر تصميم صالح عند تعذر الاتصال | **مؤكد بالكود ومختبر JVM** | `saveCachedRemoteConfigJson(raw)` يحفظ آخر حزمة `sync` شاملةً `layouts`، ويستعيدها `loadCachedRemoteConfig()`. |
| عدم تكرار التحميل أو التضارب | **مؤكد بالكود ومختبر JVM** | `syncInFlight` (`AtomicBoolean`) + `since_revision` + `up_to_date = true` + `refreshRemoteConfigIfStale deduplicates rapid back-to-back calls`. |
| إزالة آخر تخطيط منشور من السيرفر (`layouts: []`) | **عيب منطقي (#4)** | `RihlaAppViewModel.kt:251` يشترط `bundle.publishedLayouts.isNotEmpty()` فيبقى التخطيط القديم بالذاكرة حتى إغلاق التطبيق. |

---

## 5. جدول نطاق التحكم الحقيقي لكل شاشة في تطبيق Android

> مبني على الفحص الفعلي لجميع ملفات `app/src/main/java/com/example/ui/screens/` وربط `DynamicVisualLayoutSection` و`appSettings`.

| الشاشة | الملف الفعلي | قابلة للتعديل عبر المصمم المرئي الآن؟ | إعدادات عن بُعد أخرى متصلة حاليًا؟ | تحتاج APK لإضافة دعم المصمم الكامل؟ |
| --- | --- | --- | --- | --- |
| **الصفحة الرئيسية** | `HomeSearchScreen.kt` | **جزئيًا (ملحق أسفل بطاقة البحث فقط)** — لا يعيد ترتيب نموذج البحث أو الهيرو الأصلي، ومربوط بكود `DynamicVisualLayoutSection` (غير مختبر على جهاز حي بعد) | نعم (`appSettings.appName/logoUrl/introText`, `homeElements`, `appSections`) | نعم، للتحكم بالهيرو/نموذج البحث أو عرض `data_source` كبطاقات حية |
| **تسجيل الدخول** | `AuthScreens.kt` (`LoginScreen`) | **لا (مُدرجة في كتالوج الخادم فقط)** | لا توجد عناصر مرئية مربوطة | **نعم** |
| **إنشاء الحساب** | `AuthScreens.kt` (`RegisterScreen`) | **لا (مُدرجة في كتالوج الخادم فقط)** | نعم لحقول وسياسة التسجيل (ليست تصميمًا مرئيًا) | **نعم** |
| **البحث** | `HomeSearchScreen.kt` | **جزئيًا** (نفس شاشة الرئيسية أعلاه — ملحق أسفل بطاقة البحث فقط) | نعم (`homeElements`, `appSections`) | **نعم** (لتعديل حقول البحث نفسها) |
| **نتائج الرحلات** | `TripResultsScreen.kt` | **لا (مُدرجة في كتالوج الخادم فقط)** | سياسات عرض الرحلات فقط (`tripDisplay`) | **نعم** |
| **تفاصيل الرحلة** | `TripDetailsScreen.kt` | **لا (مُدرجة في كتالوج الخادم فقط)** | لا يوجد ربط تصميمي | **نعم** |
| **المقاعد** | `SeatSelectionScreen.kt` | **لا — ومحمية `core_protected`** | نعم لأعلام خريطة المقاعد (`seatMapShowPrices`, `seatMapShowLegend`, `seatMapShowGender`) | **نعم** (لمنطقة إرشادية إضافية فقط؛ منطق المقاعد يبقى محميًا) |
| **مراجعة الحجز والدفع** | `BookingReviewPaymentScreen.kt` | **لا — ومحمية `core_protected`** | لا (محمي بالكامل) | **نعم** (ويجب بقاء الحسابات والدفع محميين) |
| **الحجوزات** | `BookingsScreens.kt` | **لا (مُدرجة في كتالوج الخادم فقط)** | لا يوجد ربط تصميمي | **نعم** |
| **التذاكر** | `TicketsScreens.kt` | **لا (مُدرجة في كتالوج الخادم فقط)** | قوالب التذاكر (ليست المصمم المرئي) | **نعم** |
| **الملف الشخصي** | `AccountScreens.kt` (`AccountScreen`/`EditProfileScreen`) | **لا (مُدرجة في كتالوج الخادم فقط)** | لا يوجد ربط تصميمي | **نعم** |
| **الإعدادات** | `SettingsScreen.kt` | **لا (مُدرجة في كتالوج الخادم فقط)** | لا يوجد ربط تصميمي | **نعم** |
| **البداية / الترحيب** | `SplashScreen.kt` / `OnboardingMaintenanceScreens.kt` | **لا** | نعم (`appSettings` + `homeElements` في Onboarding) | **نعم** (للتحكم بتصميم مرئي مخصص) |
| **الإشعارات / المسافرون / الدعم / الأمان** | ملفات أخرى ضمن الـ 17 ملفًا | **لا** | الدعم فقط يستخدم `supportEmail/supportPhone/privacyUrl/termsUrl` | **نعم** |

---

## 6. اختبارات قاعدة البيانات وPHP

| الفحص | الحالة | التفاصيل |
| --- | --- | --- |
| `php -l` على الملفات الـ 7 | **متعذر بسبب البيئة** | `php` غير مثبّت. |
| تنفيذ Migration 23 على MariaDB Staging | **متعذر بسبب البيئة** | `mysql`/`mariadb` غير مثبّت. |
| اختبار Rollback الفعلي على MariaDB | **متعذر بسبب البيئة** | يتطلب MariaDB Staging. |
| فحص تماثل SQL النظري (`CREATE` مقابل `DROP`) | **ناجح (فحص نصي فقط)** | `20261227_23_android_visual_builder.sql` ينشئ `android_app_layouts` فقط، و`_rollback.sql` ينفذ `DROP TABLE IF EXISTS android_app_layouts;`. |
| منع تكرار صفّين `status = 'published'` لنفس الشاشة | **ملاحظة:** محمي بمنطق المعاملة فقط ولا يوجد قيد `UNIQUE` على مستوى قاعدة البيانات. |

---

## 7. نتائج اختبار الأمان

| البند الأمني | النتيجة | الدليل |
| --- | --- | --- |
| صلاحيات الوصول للمصمم (`401`/`403`) | **نجح (فحص كود + محاكاة)** | `api/v1/index.php:2807-2823` و`Auth.php:463-475` (`super_admin` أو `manage_android_app`). *غير مختبر حيًا على خادم PHP.* |
| منع المستخدم العادي من النشر | **نجح (فحص كود + محاكاة `403`)** | العميل بلا صلاحية يُرفض بـ `FORBIDDEN`. |
| حماية رمز CSRF على `PUT`/`POST` | **نجح (فحص كود + محاكاة `403`)** | `Security::assertCsrf()` موجود على `draft` و`publish` و`rollback`. |
| حماية المسودات من الظهور العام | **نجح (فحص كود + محاكاة)** | `publishedLayouts()` لا تقرأ غير `status = 'published'`. |
| منع الروابط غير الآمنة (`javascript:`/`data:`/`http://`) | **نجح (محاكاة + `VisualBuilderLayoutTest`)** | `safeMediaUrl`/`safeHttpsUrl` في PHP و`NetworkConfig.resolveMediaUrl` في Android. |
| منع XSS | **نجح (محاكاة `esc()` + `strip_tags` في PHP)** | `<img onerror=...>` و`<script>` معقَّمان بالكامل. |
| تسجيل عمليات النشر والتراجع في `audit_logs` | **نجح (فحص كود + محاكاة)** | يسجّل `android_layout_draft_saved`, `android_layout_published`, `android_layout_rolled_back`. |
| منع المصمم من تعديل الحجوزات/العمولات/الأرصدة | **نجح (فحص كود)** | `AndroidVisualBuilderService` لا يتعامل إلا مع جدول `android_app_layouts` و`config_revision` و`audit_logs` ولا يقبل غير `SAFE_ACTIONS`. |

---

## 8. العيوب والنواقص الفعلية المكتشفة (يجب إصلاحها قبل القبول النهائي)

| # | الخطورة | الموقع | الوصف الدقيق |
| --- | --- | --- | --- |
| **1** | **عالية** | `includes/AndroidVisualBuilderService.php:254-359` | **بقاء المسودة القديمة (`draft`) بعد `publish()` و`rollback()`:** عند النشر أو التراجع لا تُحدَّث أو تُؤرشف المسودة السابقة، لذا بعد التراجع وإعادة تحميل المحرر يعرض المحرر المسودة القديمة بدل النسخة المنشورة المستعادة (`staleDraftBug=true`). |
| **2** | **متوسطة** | `assets/js/admin-visual-builder.js:444-456` | **تعديل النصوص لا يحدّث المعاينة فورًا ولا يدخل سجل التراجع:** لا يُستدعى `draw()` إلا عند `change` (فقدان التركيز) لا عند `input`، ولا يُستدعى `pushUndo()`. |
| **3** | **متوسطة** | `includes/AndroidVisualBuilderService.php:254-276` | **`publish()` تتجاوز فحص حجم 256KB** الموجود في `saveDraft()` عند تمرير `elements` مباشرةً. |
| **4** | **متوسطة** | `app/src/main/java/com/example/ui/viewmodel/RihlaAppViewModel.kt:251-253` | إذا أعاد الخادم `layouts: []` بعد إزالة جميع المخططات المنشورة، يمنع شرط `isNotEmpty()` مسح التخطيط القديم من الذاكرة. |
| **5** | **متوسطة** | `includes/AndroidVisualBuilderService.php:597-603` | إذا طُبّق Migration 23 قبل Migration 22 (غياب عمود `config_revision`) يتجاوز `bumpAppConfigRevision()` بصمت، فلا يلتقط `/sync` التحديثات. |
| **6** | **تفاوت توثيق** | `assets/js/admin-android-app.js:1046` | تبويب المصمم المرئي (`builder`) هو **التبويب رقم 2** في الواجهة الفعلية وليس رقم 12. |
| **7** | **فجوة وظيفية** | `DynamicVisualLayoutSection.kt` | خاصية `data_source` (`upcoming_trips`/`companies`/`offers`/`destinations`) معروضة كشارة في الويب فقط وليست مربوطة بجلب وعرض بيانات حية داخل Compose. |
| **8** | **فجوة تغطية** | `app/src/main/java/com/example/ui/screens/` | شاشة **`HomeSearchScreen.kt` فقط** موصولة بعرض `DynamicVisualLayoutSection` (أسفل بطاقة البحث)؛ بقية الـ 11 شاشة في الكتالوج غير موصولة بعد. |
| **9** | **تفاوت RBAC بسيط** | `api/v1/index.php:2807-2823` مقابل `AndroidVisualBuilderService.php:680` | المسار يشترط `manage_android_app` بينما الخدمة تسمح أيضًا بـ `manage_settings` (الحماية الحالية أكثر تشددًا وأمانًا، لكن يُنصح بتوحيد القاعدة). |
| **10** | **تحسين أمني بسيط** | `assets/js/admin-visual-builder.js:87` | `object-fit:${esc(p.image_fit)}` يعتمد على الهروب دون قائمة سماح صريحة (`cover`/`contain`/`fill`) في جهة المتصفح. |

---

## 9. ملخص ما نجح وما لم يُختبر

- **ناجح فعليًا في البيئة:** المراجعة العميقة لجميع الملفات، **محاكاة Node.js لدورة الخطوات 1–14 + 5/5 فحوص أمان** (وكشفت العيب الحقيقي #1)، فحص تماثل SQL النظري، واختبارات Android JVM (89/89) + بناء التطبيق (من الجولة السابقة، دون إعادة تشغيل هنا).
- **فاشل / معيب مكتشف:** `staleDraftBug=true` (العيب #1)، والعيوب/الفجوات #2–#10 الموثَّقة أعلاه، إضافةً إلى `ExampleRobolectricTest` المتعذر دون إنترنت.
- **غير مختبر حيًا بسبب البيئة:** `php -l`، تنفيذ Migration/Rollback على MariaDB Staging، لوحة الإدارة في متصفح حقيقي، السحب والإفلات الفعلي، لقطات الشاشة قبل/بعد، ووصول التغيير والتراجع إلى تطبيق Android على جهاز أو محاكي فعلي.

---

## 10. الخطوات اللازمة لتحقيق القبول النهائي الحقيقي

1. **إصلاح العيوب #1–#4 أولًا** (مزامنة/أرشفة `draft` عند `publish()` و`rollback()`، التحديث الفوري للمعاينة أثناء الكتابة مع `pushUndo`، فرض حد 256KB في `publish()`، والسماح بتفريغ `_visualLayouts` عند عودة `layouts: []`).
2. **نشر التعديلات على بيئة Staging** (مع نسخة احتياطية)، وتشغيل `php -l` وتنفيذ Migration 22 ثم 23 واختبار Rollback.
3. **إجراء اختبار القبول الحي الكامل** بالخطوات 1–14 في متصفح حقيقي متصل بـ Staging + جهاز Android حقيقي (أو محاكي)، والتقاط صور: المحرر، الصفحة الرئيسية قبل النشر، بعد حفظ المسودة (لإثبات عدم ظهورها)، بعد النشر، وبعد التراجع.
