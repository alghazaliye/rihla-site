# تقرير نظام إدارة صور تطبيق HAYYA NSAFFER وشاشة البداية Full Screen

**التاريخ:** 2026-12-28  
**نطاق التنفيذ:** لوحة الإدارة (`admin/android_app.php`) + واجهات PHP API (`api/v1/index.php`) + قاعدة البيانات (Migration & Rollback) + تطبيق Flutter (`flutter_app/`)

---

## 1. الحالة قبل التعديل
- كانت `android_app_home_elements` تضم بنرات وعناصر بسيطة (`element_type` بقيم `banner`/`text`/`quick_link`) دون تصنيف وظيفي، ولا جدولة زمنية (`starts_at`/`ends_at`)، ولا مدة عرض، ولا خصائص تحكم بوضع الاحتواء (`cover`/`contain`/`full_screen`)، ولا نقطة ارتكاز، ولا خيارات إظهار الشعار/النص/المؤشر، ولا موضع إعلان واضح، ولا معاينة هاتف.
- كان تعديل أو حذف عناصر الرئيسية في `AndroidAppSectionService` **لا يرفع `config_revision`** في `android_app_settings`، مما يمنع مزامنة `since_revision` من اكتشاف تحديثات البنرات تلقائيًا.
- كان `AndroidAppSettingsService::getHistory()` يبحث بالصيغة الجمع `android_app_home_elements` بينما تُكتب السجلات بالصيغة المفردة `android_app_home_element`.
- في تطبيق Flutter:
  - كانت `SplashScreen` تعرض واجهة ثابتة وليست شاشة Full Screen ديناميكية Edge-to-Edge قابلة للتحكم من الخادم أو التخزين المؤقت دون إنترنت.
  - كانت `HomeSearchScreen` تعرض جميع عناصر `homeBanners` داخل شريط Hero مباشرةً دون عزل التصنيفات (`splash`, `hero_banner`, `home_ad`, `offer_campaign`).
  - لم تكن `NetworkConfig.resolveMediaUrl()` تمنع البروتوكولات الخطرة (`javascript:`, `data:`, `vbscript:`, `file:`) أو تسلسل `..`، وكانت `resolveLinkUrl()` تسمح بـ `http://`.

---

## 2. المكونات الحالية التي أُعيد استخدامها (صفر تكرار)
لم يُنشأ أي لوحة تحكم جديدة أو مكتبة وسائط مكررة أو جداول موازية؛ بل تم توسيع البنية القائمة نفسها:
- **الجداول:** `android_app_home_elements` و `android_app_settings`، مع عرض شعارات جدول `companies` للقراءة فقط وربطها مباشرةً بصفحة إدارة الشركات (`companies.php`).
- **خدمات PHP:** `includes/AndroidAppSectionService.php` و `includes/AndroidAppSettingsService.php`.
- **مركز الإدارة:** `admin/android_app.php` عبر إضافة تبويب جديد داخل `assets/js/admin-android-app.js` وتحميل ملف `assets/js/admin-android-media.js` في `admin/_layout.php`.
- **واجهة المزامنة:** `GET settings/android-app/sync` المحكومة بـ `config_revision`.
- **التصميم المرجعي للتطبيق:** تم الحفاظ بالكامل على إعادة التصميم المستوحاة من Apple (3 تبويبات سفلية عائمة، تسجيل الدخول داخل القائمة الجانبية فقط، أنواع الباصات الديناميكية، شركات النقل الحقيقية من `GET companies`، وصورة الهيرو الاحتياطية لبرج الساعة والحافلة السياحية دون طائرات).

---

## 3. المزايا المضافة
1. **تبويب «إدارة صور التطبيق» داخل `admin/android_app.php`:**
   - تصنيفات: `splash` (شاشة البداية)، `hero_banner` (البنر الرئيسي)، `home_ad` (إعلانات الرئيسية)، `offer_campaign` (العروض والحملات)، `extra` (صور إضافية)، وعرض `companies` للقراءة فقط.
   - بطاقات مرئية مع بحث وفلاتر حالة (`published`, `scheduled`, `paused`, `expired`, `draft`)، ودليل المقاسات الموصى بها، وشارات الموضع والمدة والجدولة والترتيب.
   - محرر كامل مع رفع/استبدال الصورة مباشرةً عند الإنشاء أو التعديل، نسخ كمسودة (`duplicate`)، إعادة الترتيب (↑ ↓)، إخفاء/إظهار، وحذف محمي بفحص الارتباطات (`usages`).
   - نافذة **معاينة إطار هاتف مباشرة (Phone Frame Live Preview)** لشاشة البداية Edge-to-Edge وللبنر/الإعلان.
   - نموذج إعدادات **سياسة شاشة البداية العامة** القابل للطي (السياسة، الحد الأقصى للوقت، زر التخطي، لون الخلفية، وضع الاحتواء، نقطة الارتكاز، إظهار الشعار/النص/المؤشر، نوع الانتقال).
2. **شاشة افتتاحية Full Screen ديناميكية (`flutter_app/lib/presentation/screens/splash_onboarding_screens.dart`):**
   - وضع `SystemUiMode.edgeToEdge` حقيقي، تشغيل متسلسل حسب `sort_order` و `duration_ms`، شريط تقدم علوي، زر تخطي (`allowSkip`)، حد أقصى آمن (`maxTotalMs`) يمنع تعليق التطبيق، وخلفية كحلية احتياطية بشعار `assets/images/hayya_icon.png` عند انقطاع الشبكة.
3. **ذاكرة تخزين مؤقتة على القرص بدون حزم خارجية (`flutter_app/lib/core/media/app_media_cache.dart`):**
   - تستخدم `dart:io` و `dio` الموجود مسبقًا مع `shared_preferences` للبيانات الوصفية (`last_splash_shown_at` وبيانات الوسائط المخزنة)، حد أقصى 8MB للصورة و30 ملفًا مع تنظيف أقدم الملفات، ومفاتيح FNV-1a موجبة 32-bit مزدوجة آمنة على منصات 32/64-bit.
4. **ربط ديناميكي معزول في الصفحة الرئيسية (`flutter_app/lib/presentation/screens/home_search_screen.dart`):**
   - شريط Hero يقرأ **`widget.app.activeHeroBanners` فقط** لمنع تسرب صور `splash` أو الإعلانات إلى الـ Hero.
   - شرائط `_PromoMediaStrip` لمواضع `home_after_search` و `home_after_carriers` و `home_before_trips`، وشريط `_OfferCampaignStrip` لـ `offer_campaign` — **تظهر فقط عند وجود بيانات فعلية من الخادم** (صفر إعلانات أو عروض وهمية).
   - استخدام `CachedMediaImage` مع تطبيق `scaleMode`, `focalPoint`, `overlayOpacity`, `textColor`, `showText`, وزر CTA الاختياري.

---

## 4. الملفات المُنشأة والمعدلة

### ملفات جديدة
- `database/migrations/20261228_24_android_image_management.sql`
- `database/migrations/20261228_24_android_image_management_rollback.sql`
- `assets/js/admin-android-media.js`
- `flutter_app/lib/core/media/app_media_cache.dart`
- `flutter_app/test/unit/app_media_test.dart`
- `docs/android-api-integration/ANDROID_IMAGE_MANAGEMENT_REPORT_AR.md` (هذا التقرير)

### ملفات معدلة
- `includes/AndroidAppSectionService.php`
- `includes/AndroidAppSettingsService.php`
- `api/v1/index.php`
- `assets/js/admin-android-app.js`
- `admin/_layout.php`
- `assets/css/app.css`
- `flutter_app/lib/core/config/network_config.dart`
- `flutter_app/lib/core/security/secure_session_store.dart`
- `flutter_app/lib/domain/models/config_models.dart`
- `flutter_app/lib/domain/models/visual_layout_models.dart`
- `flutter_app/lib/data/repositories/hayya_repository.dart`
- `flutter_app/lib/presentation/state/app_controller.dart`
- `flutter_app/lib/presentation/screens/splash_onboarding_screens.dart`
- `flutter_app/lib/presentation/screens/home_search_screen.dart`

---

## 5. تعديلات قاعدة البيانات (Migration + Rollback)
- **ملف الترحيل:** `database/migrations/20261228_24_android_image_management.sql` (إضافي وآمن ومتكرر التنفيذ `idempotent` على MariaDB 10.4+).
  - يضيف 16 عمودًا إلى `android_app_home_elements`: `category`, `placement`, `internal_note`, `cta_text_ar`, `cta_text_en`, `starts_at`, `ends_at`, `duration_ms`, `scale_mode`, `focal_point`, `show_logo`, `show_text`, `show_loader`, `text_color`, `overlay_opacity`, `transition_type` + فهرس `idx_ahe_category_schedule` + ترحيل خلفي آمن للقيم الحالية.
  - يضيف 10 أعمدة إلى `android_app_settings`: `splash_display_policy`, `splash_max_total_ms`, `splash_allow_skip`, `splash_bg_color`, `splash_scale_mode`, `splash_focal_point`, `splash_show_logo`, `splash_show_text`, `splash_show_loader`, `splash_transition_type`.
  - يرفع `config_revision`.
- **ملف التراجع:** `database/migrations/20261228_24_android_image_management_rollback.sql` يزيل الأعمدة الـ 26 نفسها بدقة متماثلة 100% (تم التحقق آليًا: `Missing in rollback: []`, `Extra in rollback: []`).
- **ملاحظة:** لم يُنفَّذ أي تعديل على قاعدة الإنتاج أو Staging لعدم توفر اتصال قاعدة بيانات في هذه البيئة.

---

## 6. واجهات API المستخدمة والمضافة
### عامة (للتطبيق)
- `GET settings/android-app/home` (يدعم `?category=` ويعيد `items` + `grouped`).
- `GET settings/android-app/media` (يعيد `config_revision`, `items`, `grouped`, `splash_policy`).
- `GET settings/android-app/sync` (موسّع ليشمل `media` و `splash_policy` ضمن مزامنة `config_revision` / `since_revision`).

### إدارية (محمية بصلاحيات الإدارة و CSRF)
- `GET admin/android-app/media-overview` (إحصائيات + شعارات الشركات للقراءة فقط + المقاسات الموصى بها).
- `GET admin/android-app/home-elements` (يدعم فلاتر `$_GET`).
- `POST admin/android-app/home-elements/{id}/duplicate`.
- `GET admin/android-app/home-elements/{id}/usages`.
- `DELETE admin/android-app/home-elements/{id}` (يدعم `?force=1` بعد التحقق من الارتباطات).

---

## 7. إدارة شاشة البداية والبنرات والإعلانات والعروض
- **سياسات عرض شاشة البداية (`SplashPolicyEvaluator`):**
  - `every_launch` (كل إقلاع)
  - `once_per_session` (مرة لكل جلسة)
  - `daily` (مرة يوميًا)
  - `first_launch` (أول إقلاع فقط)
  - `campaign_only` (عند وجود حملة/شريحة نشطة فقط)
- **المواضع المدعومة:** `splash_fullscreen`, `home_hero`, `home_after_search`, `home_after_carriers`, `home_before_trips`, `offers_section`, `general`.
- **الجدولة:** تصفية مزدوجة على الخادم وفي التطبيق (`isScheduleActive(now)`) عبر `starts_at` و `ends_at` و `is_visible`.

---

## 8. التخزين المؤقت والتحديث دون إعادة بناء APK
1. أي تعديل على صورة أو بنر أو سياسة شاشة البداية في لوحة التحكم يستدعي `bumpConfigRevision()`.
2. عند فتح التطبيق أو سحب الصفحة الرئيسية للتحديث (`_refreshAll()`), يرسل التطبيق `since_revision` إلى `settings/android-app/sync`.
3. عند تغيّر `config_revision`, يحفظ التطبيق القائمة الجديدة وسياسة Splash محليًا عبر `SecureSessionStore` ويُحمّل الصور ذات الأولوية في الخلفية عبر `AppMediaCache.prefetchMany()`.
4. في الإقلاع التالي (حتى دون اتصال إنترنت)، يعرض التطبيق الصور المخزنة فورًا دون وميض أو إعادة بناء APK.

---

## 9. الضوابط الأمنية المطبّقة
- **التحقق من الملفات المرفوعة (PHP):** فحص نوع MIME الحقيقي عبر `finfo(FILEINFO_MIME_TYPE)` وبُعد الصورة عبر `getimagesize()`، رفض الامتدادات المزدوجة والملفات التنفيذية، حد أقصى 8MB، حفظ في `uploads/android/splash|home` بصلاحيات `0644` مع `.htaccess`، وحذف آمن للملف القديم غير المستخدم فقط.
- **حماية المسارات والروابط:** تقييد المسارات داخل `uploads/...` ومنع `..` في PHP و JS و Flutter؛ قبول روابط `https://` أو المسارات النسبية الآمنة فقط، ورفض `javascript:`, `data:`, `vbscript:`, `file:`, و `http://` في `NetworkConfig.resolveLinkUrl()` و `resolveMediaUrl()`.
- **حماية XSS:** تعقيم جميع القيم الديناميكية في `assets/js/admin-android-media.js` عبر `esc()` و `safeImageUrl()` و `safeHex()`.
- **الوصول والتدقيق:** جميع مسارات الإدارة خلف RBAC و CSRF مع استعلامات SQL مُعاملَة (`prepared statements`) وإصلاح فلتر سجل التدقيق (`getHistory()`).

---

## 10. نتائج الاختبارات والتحقق الفعلي (بأمانة تامة)

### الأدوات المتوفرة / المفقودة في هذه البيئة
- متوفرة: `node`, `python3`.
- **غير متوفرة:** `flutter`, `dart`, `php`, محاكي Android، قاعدة بيانات MariaDB/Staging حية.

### ما تم تشغيله ونجح فعليًا
- `node --check assets/js/admin-android-media.js` ← **ناجح (OK)**
- `node --check assets/js/admin-android-app.js` ← **ناجح (OK)**
- فحص هيكلي شامل بـ `python3` لجميع ملفات Dart (**43 ملفًا** شملت `app_media_cache.dart` و `app_media_test.dart`): **0 أخطاء أقواس/فواصل/سلاسل، 0 استيرادات محلية مفقودة**.
- فحص هيكلي بـ `python3` لملفات PHP المعدلة (`AndroidAppSectionService.php`, `AndroidAppSettingsService.php`, `api/v1/index.php`, `admin/_layout.php`): **متوازن وسليم (OK)**.
- فحص هيكلي بـ `python3` لملف `assets/css/app.css`: **متوازن وسليم (OK)**.
- فحص تماثل SQL Migration / Rollback: **26 عمودًا مضافًا مقابل 26 عمودًا محذوفًا في التراجع (Missing: `[]`, Extra: `[]`)**.
- تدقيق أمني ساكن: تأكيد وجود `esc()`, `safeImageUrl()`, غياب `eval`/`document.write`, وجود `finfo` و `getimagesize` و `bumpConfigRevision` في PHP.

### ما **لم** يُشغَّل لعدم توفر الأدوات (ويُطلب تنفيذه لديكم)
- `php -l` على ملفات PHP المعدلة.
- `flutter analyze` و `flutter test` (بما فيها `test/unit/app_media_test.dart`) و `flutter build apk`.
- تنفيذ ملف الترحيل والتراجع على بيئة Staging حقيقية.
- اختبار القبول الحي في متصفح فعلي وعلى جهاز/محاكي Android فعلي.

---

## 11. الاختبارات المضافة في `flutter_app/test/unit/app_media_test.dart`
- تحليل `HomeBannerItem.fromJson` والحفاظ على `category`, `placement`, `scaleMode`, `focalPoint`, `transitionType`, `showLogo`/`showText`/`showLoader`, والـ `toJson` round-trip.
- قص الحدود الآمنة (`durationMs` بين `1000..15000` و `overlayOpacity` بين `0..90`) والقيم الافتراضية عند الألوان/القيم غير الصالحة.
- فحص `isScheduleActive(now)` (مرئي، مخفي، مستقبلي، منتهي).
- فحص جميع حالات `SplashPolicyEvaluator.shouldShowDynamicSlides`.
- فحص قراءة `AppLayoutBundle.fromJson` لحقول `config_revision`, `home_elements`, و `splash_policy`.
- فحص `NetworkConfig.resolveLinkUrl` و `resolveMediaUrl` لرفض `javascript:`, `data:`, و `http://`.

---

## 12. خطوات الإكمال اليدوية الموصى بها (Staging ثم الإنتاج)
1. أخذ نسخة احتياطية من قاعدة بيانات **Staging** ثم تشغيل `database/migrations/20261228_24_android_image_management.sql`.
2. تشغيل `php -l includes/AndroidAppSectionService.php includes/AndroidAppSettingsService.php api/v1/index.php admin/_layout.php`.
3. التحقق من عمل تبويب «إدارة صور التطبيق» في متصفح فعلي (رفع صورة Splash، Hero، إعلان، عرض، معاينة الهاتف، ترتيب، إيقاف، حذف).
4. داخل `flutter_app/` تشغيل:
   ```bash
   flutter pub get
   flutter analyze
   flutter test
   flutter build apk --release
   ```
5. تجربة دورة التحديث دون إعادة بناء APK على جهاز حقيقي: تغيير صورة Splash/Hero من اللوحة، سحب للتحديث أو إعادة فتح التطبيق، واختبار التشغيل دون إنترنت (Offline Fallback).
6. عند الحاجة للتراجع عن القاعدة: تشغيل `database/migrations/20261228_24_android_image_management_rollback.sql`.

---

## 13. دليل استخدام سريع لمدير النظام
1. افتح لوحة التحكم ← **تطبيق Android** ← تبويب **«إدارة صور التطبيق»**.
2. اضبط **سياسة شاشة البداية العامة** من اللوحة القابلة للطي في الأعلى واضغط حفظ.
3. اختر التصنيف (`شاشة البداية`, `البنر الرئيسي`, `إعلانات الرئيسية`, `العروض والحملات`, `صور إضافية`).
4. اضغط **إضافة صورة / بانر**، ارفع صورة بالمقاس الموصى به (JPG/PNG/WEBP حتى 8MB)، اضبط الموضع والمدة والجدولة ونقطة الارتكاز، وافتح **معاينة الهاتف** قبل النشر.
5. استخدم أزرار الترتيب (↑ ↓) أو الإخفاء المؤقت أو النسخ كمسودة أو الحذف المحمي بفحص الاستخدامات؛ ينعكس أي تغيير تلقائيًا في التطبيق عند المزامنة التالية عبر `config_revision`.

---

## 14. ملاحظات ختامية
- تم تنفيذ جميع المتطلبات البرمجية في لوحة التحكم والـ Backend وقاعدة البيانات وتطبيق Flutter دون تكرار أو المساس بمنطق الحجوزات أو المدفوعات أو التصميم المرجعي المعتمد.
- لم تُنفّذ أي مزامنة مع GitHub ولم تُعدَّل أي قاعدة بيانات إنتاجية.
