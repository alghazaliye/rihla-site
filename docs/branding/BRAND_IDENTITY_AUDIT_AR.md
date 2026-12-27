# تقرير فحص الهوية التجارية — منصة رِحلة / Rihla
### مرحلة «الفحص قبل التنفيذ» لمهمة التحويل إلى: **هيّا نسافر | HAYYA NSAFFER**

> هذا التقرير **تشخيصي فقط** ولم يُعدَّل أي ملف برمجي أو قاعدة بيانات. يهدف إلى تحديد البنية، الحالة الفعلية للهوية، وكل الملفات التي تحتاج تعديلًا.

---

## 1) بنية المشروع والتقنيات (مُتحقَّق منها)

| المكوّن | التقنية | ملاحظات |
|---|---|---|
| الموقع الإلكتروني | PHP 8.x (بلا إطار) + MySQL عبر PDO | خدمات في `includes/*Service.php`، راوتر API في `api/v1/index.php` |
| الواجهة الأمامية | JavaScript خام (Vanilla) + CSS | `assets/js/app.js` (لوحة الإدارة)، `assets/js/public-template.js` (الموقع العام)، `assets/js/i18n.js` |
| تطبيق أندرويد | Kotlin + Jetpack Compose + Gradle Kotlin DSL | المشروع داخل المجلد الفرعي `app/` |
| البناء | Gradle (`build.gradle.kts`, `settings.gradle.kts`) | `minSdk = 24`, `targetSdk = 36`, `versionCode = 2`, `versionName = "1.1"` |
| PWA | **غير موجود** | لا يوجد `manifest.json` ولا `service-worker.js` ولا `favicon.ico` (تحقّقنا عبر Glob) |
| الاستضافة | XAMPP محلي + XAMPP PHP في `C:\xampp\php\php.exe` | الأصول في `uploads/` |

---

## 2) الحالة الفعلية للهوية (الأهم)

الهوية **مطبّقة جزئيًا** بالفعل، وهي في حالة مختلطة:

- **الاسم العربي الحالي في الإعدادات/الكود:** «هيا نسافر» (بدون تشديد/shadda، وبعض المواضع تستخدم «منصة رِحلة»).
- **الاسم الإنجليزي الحالي:** «Haya Nusafir» (تهجئة مختلفة عن المطلوب).
- **الشعار التسويقي الحالي:** «رحلتك تبدأ بخطوة».
- **الاسم القديم المتبقّي بكثافة:** `Rihla` / `rihla` / `منصة رِحلة` / `رحلة`.

> ⚠️ الاسم والشعار والنمط البصري الظاهر للمستخدم النهائي يأتي **من قاعدة البيانات** (جدول `site_settings` صف `id=1`، وجدول `site_identity_translations`، وجدول `android_app_settings`)، وليس حصرًا من الكود. لذلك تعديل الكود وحده لا يكفي؛ يجب تحديث صفوف قاعدة البيانات أيضًا.

### الألوان الحالية (غير مطابقة للمطلوب)
- **الموقع** `assets/css/app.css:75`: `--primary:#174a7e` و **`--accent:#d89b35` (برتقالي/ذهبي — مطلوب تجنّبه)**.
- `assets/css/app.css:2`: `--primary:#1e3a8a` و `--accent:#f59e0b`.
- `assets/css/design-system.css:18`: `--ds-primary:#0b7285` (تركوازي بحري) — يوجد تعليق «Haya Nusafir brand palette».
- `assets/css/public-template.css`: `--pub-primary:#0b7285` و `--pub-warning:#d99a2b`.
- `assets/css/apple-liquid-glass.css`: `--flat-primary:#2563a6` و `--dash-accent: var(--apple-orange-vivid)` (برتقالي).
- **أندرويد** `app/src/main/res/values/colors.xml`: `rihla_primary #FF0B7285`, `rihla_secondary #FFF4C95D` (ذهبي), `rihla_background #FFF4F8FA`.
- **أندرويد** `ui/theme/Color.kt`: `RihlaPrimary 0xFF075D66` (تركوازي), `RihlaBlueAccent 0xFF0875B9`, `RihlaTertiary 0xFFD48C2E` (عنبر/برتقالي).

**المطلوب:** الأزرق البحري `#0B2D5D`، الأزرق الحيوي `#007BFF`، التركوازي `#16B8A6`، الأبيض `#FFFFFF` — مع تجنّب البرتقالي والأخضر.

### الخطوط الحالية
- الموقع يحمّل من Google Fonts: `IBM Plex Sans Arabic` + `Tajawal` ([admin/_layout.php](file:///c:/xampp/htdocs/rihla-site/admin/_layout.php#L189))، وسطر `body{font-family:Tajawal,...}` ([app.css:7](file:///c:/xampp/htdocs/rihla-site/assets/css/app.css#L7)).
- أندرويد: `Cairo` + `Tajawal` مضبّطة محليًا في `res/font/` و `ui/theme/Type.kt`.
- **لا يوجد Inter** حاليًا في أي من الجانبين.

### الأصول (الشعارات/الأيقونات) الموجودة فعليًا
- الموقع: `uploads/site/haya-nusafir-logo.svg` (يحتوي الاسم العربي + شعار «رحلتك تبدأ بخطوة»، والرمز فيه **أخضر تركوازي + نجمة ذهبية/برتقالية**), `uploads/site/haya-nusafir-logo.png`, `uploads/site/logo.png`, `uploads/site/icon.png`.
- أندرويد: `res/drawable/ic_haya_nusafir_mark.xml` (دائرة تركوازية + طائرة بيضاء + نجمة ذهبية `#F4C95D`), `ic_launcher_foreground.xml`, `ic_launcher_background.xml` (خلفية `#123B66`), أيقونات `mipmap-*`, وأثر قديم `img_rihla_icon.png`.
- مجلد `public/assets/aistudio/*` = مخرجات أدوات توليد قديمة (لقطات/نسخ) وليست أصولًا مرجعية للواجهة.

---

## 3) جرد الملفات التي تحتاج تعديلًا (بالمرجع الدقيق)

### أ) الموقع — PHP (اسم/شعار/عناوين/SEO)
| الملف | المرجع | الوضع الحالي |
|---|---|---|
| `config/config.php` | [سطر 5](file:///c:/xampp/htdocs/rihla-site/config/config.php#L5) | `'app_name' => 'هيا نسافر'` (يُصحّح للاسم الجديد) |
| `includes/Seo.php` | [س 12-15](file:///c:/xampp/htdocs/rihla-site/includes/Seo.php#L12-L15) | نطاق `rihla.kesug.com` + افتراضيات `منصة رِحلة` + وصف SEO |
| `includes/SiteSettingsService.php` | [س 47](file:///c:/xampp/htdocs/rihla-site/includes/SiteSettingsService.php#L47), [س 53](file:///c:/xampp/htdocs/rihla-site/includes/SiteSettingsService.php#L53) | بذور الاسم/الشعار/التذييل الافتراضية |
| `includes/PublicPageSettingsService.php` | [س 21-24](file:///c:/xampp/htdocs/rihla-site/includes/PublicPageSettingsService.php#L21-L24) | نصوص «من نحن/اتصل/الخصوصية/المطورين» تحمل «منصة رِحلة» |
| `includes/AndroidAppSettingsService.php` | [س 83](file:///c:/xampp/htdocs/rihla-site/includes/AndroidAppSettingsService.php#L83), [س 461](file:///c:/xampp/htdocs/rihla-site/includes/AndroidAppSettingsService.php#L461) | اسم التطبيق الافتراضي وبذور جدول أندرويد |
| `includes/OtpService.php` | [س 907](file:///c:/xampp/htdocs/rihla-site/includes/OtpService.php#L907), [س 1043](file:///c:/xampp/htdocs/rihla-site/includes/OtpService.php#L1043) | احتياطي `'رِحلة'` وقوالب البريد (`{BRAND}`) |
| `login.php` | [س 21](file:///c:/xampp/htdocs/rihla-site/login.php#L21), [س 45](file:///c:/xampp/htdocs/rihla-site/login.php#L45) | عنوان الصفحة + احتياطي «منصة رحلة» |
| `reset_password.php` | [س 19](file:///c:/xampp/htdocs/rihla-site/reset_password.php#L19), [س 47](file:///c:/xampp/htdocs/rihla-site/reset_password.php#L47) | عنوان الصفحة + احتياطي |
| `customer.php` | [س 63-207](file:///c:/xampp/htdocs/rihla-site/customer.php#L63-L207) | ~11 احتياطي «Rihla/منصة رحلة/منصة رِحلة» + وصف SEO + `aria-label` |
| `admin/_layout.php` | [س 177](file:///c:/xampp/htdocs/rihla-site/admin/_layout.php#L177), [س 186](file:///c:/xampp/htdocs/rihla-site/admin/_layout.php#L186), [س 211-212](file:///c:/xampp/htdocs/rihla-site/admin/_layout.php#L211-L212) | `platformTitle` + `<title>` + نص شاشة الخطأ + `console.error('[Rihla …]')` |
| `metadata.json` | [س 2-3](file:///c:/xampp/htdocs/rihla-site/metadata.json#L2-L3) | `"name": "رِحلة"` ووصف المشروع |
| `index.php` | — | مُوجّه فقط (`require customer.php`)؛ لا يحتاج تغييرًا |
| `agent.php` | [س 96](file:///c:/xampp/htdocs/rihla-site/agent.php#L96) | عنوان «لوحة الوكيل» (بلا اسم علامة ظاهر) |

### ب) الموقع — JavaScript (قيم افتراضية للمستخدم)
| الملف | المرجع | الوضع |
|---|---|---|
| `assets/js/app.js` | [س 968](file:///c:/xampp/htdocs/rihla-site/assets/js/app.js#L968), [س 1093](file:///c:/xampp/htdocs/rihla-site/assets/js/app.js#L1093), [س 1098](file:///c:/xampp/htdocs/rihla-site/assets/js/app.js#L1098), [س 1577](file:///c:/xampp/htdocs/rihla-site/assets/js/app.js#L1577) | احتياطيات «منصة رحلة / منصة الحجوزات» |
| `assets/js/public-template.js` | [س 18](file:///c:/xampp/htdocs/rihla-site/assets/js/public-template.js#L18) | كائن الهوية الافتراضي (اسم/شعار/تذييل) |
| `assets/js/admin-otp-settings.js` | س 125, 286, 287, 318 | «اسم المرسل/هوية رِحلة/فريق رِحلة/منصة رِحلة» في إعدادات OTP ومعاينة واتساب |

### ج) الموقع — CSS / الألوان / الخطوط
- `assets/css/app.css` — كتلتا `:root` (س 2, **س 75**) + خط Tajawal (س 7) + تعليق «Rihla Aurora Design System» (س 74).
- `assets/css/design-system.css` — `--ds-primary #0b7285` (س 18) وتوكنات الحالة.
- `assets/css/public-template.css` — توكنات `--pub-*`.
- `assets/css/apple-liquid-glass.css` — `--flat-primary`, `--dash-accent` (برتقالي).
- `assets/css/admin-*.css` — توكنات ثانوية.

### د) قاعدة البيانات (بذور ضمن ملفات SQL + الصفوف الحيّة)
- `database/rihla.sql` — يحتوي بذور الإعدادات (`site_settings` / `android_app_settings` / نصوص CMS).
- الصفوف الحيّة في `site_settings (id=1)` و `site_identity_translations` و `android_app_settings` — تُقرأ منها الهوية الظاهرة.

### هـ) قوالب البريد/الإشعارات
- `includes/OtpService.php` — قوالب HTML للبريد تحمل `{BRAND}` و`{TAGLINE}` (س 1058, 1084, 1123, 1134).
- `includes/InvoiceService.php` (س 40) و `includes/TicketTemplateService.php` — نصوص قد تظهر بجانب الهوية.

### و) تطبيق أندرويد — النصوص (resources)
| الملف | المرجع | الحالة |
|---|---|---|
| `app/src/main/res/values/strings.xml` | س 2, 3, 10, 32, 44 | `app_name=هيا نسافر`, `tagline=رحلتك تبدأ بخطوة`, `cd_rihla_logo` |
| `app/src/main/res/values-en/strings.xml` | س 2, 3, 10, 32, 44 | `app_name=Haya Nusafir`, tagline/Taglines |

### ز) تطبيق أندرويد — الأيقونة/الثيم/الألوان
| العنصر | المرجع | الحالة |
|---|---|---|
| `AndroidManifest.xml` | س 8, 17, 22 | `android:name=.RihlaApplication`, `android:theme=@style/Theme.Rihla` |
| `res/values/themes.xml` | س 3-4 | `Theme.Rihla` + `@color/rihla_background` |
| `res/values/colors.xml` | س 3-5 | `rihla_primary/secondary/background` (بلا أيقونة إشعار مخصصة) |
| `ui/theme/Color.kt` | س 8-47 | ألوان `Rihla*` (تركوازي/عنبر) |
| `ui/theme/Theme.kt` | س 19, 46, 133, 213 | `RihlaLight/DarkColorScheme`, `RihlaTheme()` |
| `res/drawable/ic_haya_nusafir_mark.xml` | كامل | الرمز الحالي (تركوازي + نجمة ذهبية) |
| `res/drawable/ic_launcher_foreground.xml` / `ic_launcher_background.xml` | — | Adaptive Icon (خلفية `#123B66`) |
| `res/mipmap-*/ic_launcher*.png` + `mipmap-anydpi-v26/*.xml` | — | الأيقونات الحالية |
| `ui/screens/SplashScreen.kt` | س 124-151 | splash يعتمد الاسم/الشعار من الإعدادات + `RihlaBrandMark` |
| `ui/components/RihlaCommonComponents.kt` | س 86, 128-147 | `RihlaBrandMark` يستخدم `ic_haya_nusafir_mark` و`R.string.app_name` |

### ح) تطبيق أندرويد — هوية البناء والمعرّفات (تحتاج قرارًا)
- `settings.gradle.kts:25` → `rootProject.name = "HayaNusafir"`.
- `app/build.gradle.kts:12` → `namespace = "com.example"`؛ `:16` → `applicationId = "com.aistudio.rihla.v2k9mx"`.
- `app/build.gradle.kts:49, 59` → خصائص `RIHLA_API_BASE_URL_RELEASE/DEBUG`.
- أسماء داخلية تحمل `Rihla`: `RihlaApplication`, `RihlaTheme`, `RihlaBrandMark`, `RihlaNavigation`, `RihlaRepository`, `RihlaApiService`, `LocalRihlaDataSource`, `HybridRihlaRepository`, `RihlaCookieJar`… + `preferencesDataStore("rihla_secure_prefs")` و`"rihla_locale_hint"` + بيانات تجريبية `traveler@rihla.app` و`qrPayload="RIHLA|…"` + `browser="Rihla-Android"`.

---

## 4) ما هو غير موجود ويجب إنشاؤه (فجوات)
1. **لا يوجد نظام أيقونات PWA/Favicon للموقع:** لا `manifest.json`, لا `favicon.ico`, لا `apple-touch-icon`, لا أحجام PNG بالأبعاد المطلوبة (16→1024). الواجهة تُحمّل favicon من `site_settings.icon_path` فقط.
2. **لا توجد وسوم `theme-color` أو `apple-mobile-web-app-*`** في `<head>`.
3. **الشعار الجديد بمواصفاتك غير موجود:** الرمز المطلوب (دمج حرف H مع الطريق والطائرة بألوان الهوية الجديدة وتجنّب الذهبي/البرتقالي) غير متوفر؛ الأصول الحالية تحتوي نجمة ذهبية.
4. **نسخ الشعار التسعة** (أفقي AR/EN، عربي منفرد، إنجليزي منفرد، رمز H، أيقونة التطبيق، شفاف، أبيض، داكن، أحادي) غير موجودة.

### أدوات توليد الأصول المتاحة (تحقّقنا منها)
- متوفر: **Node.js** و **npm** و **Python 3.14** و **XAMPP PHP**.
- غير متوفر: ImageMagick, Inkscape, rsvg.
- **الخطة التقنية للـ SVG→PNG:** استخدام حزمة Node (`@resvg/resvg-js` أو `sharp`) في مجلد مؤقت **خارج** جذر المشروع، لتوليد كل المقاسات بدقة من ملفات SVG المُصمّمة يدويًا. (لا إضافة ملفات بناء للوللمشروع نفسه.)

---

## 5) خطة التنفيذ المقترحة (بعد موافقتك)

**المرحلة 0 — الحماية:** إنشاء فرع Git مخصص + نسخة احتياطية كاملة لقاعدة البيانات (`database/backups/`) قبل أي تغيير.

**المرحلة 1 — نظام الألوان الموحّد (Design Tokens):**
- تعريف توكنات الهوية الجديدة مركزياً (`--brand-navy #0B2D5D`, `--brand-blue #007BFF`, `--brand-turquoise #16B8A6`, `--brand-white #FFFFFF`) في `app.css` / `design-system.css` / `public-template.css` / `apple-liquid-glass.css` مع إبقاء ألوان الحالات (نجاح/تحذير/خطأ) الوظيفية.
- تحديث `res/values/colors.xml` و `ui/theme/Color.kt` و `Theme.kt` بنفس الألوان، وإزالة الاعتماد على الذهبي/العنبر في `--accent` و`RihlaTertiary`.

**المرحلة 2 — الشعار والأيقونات:**
- تصميم شعار SVG هندسي (H + طريق + طائرة) بجميع النسخ التسع.
- توليد: favicon، PNG (16…1024)، Apple Touch Icon، PWA Icons، وحفظها في `uploads/site/brand/` + إضافة `manifest.json` ووسوم `<head>`.
- إنتاج أيقونات أندرويد Adaptive (foreground/background/monochrome) و`mipmap-*` بكل الكثافات + أيقونة Notification.

**المرحلة 3 — استبدال الاسم والشعار التسويقي:**
- استبدال كل مواضع الكود في الجدول أعلاه: «Rihla/رِحلة/هيا نسافر/Haya Nusafir» → «هيّا نسافر / HAYYA NSAFFER»، والشعار «رحلتك تبدأ بخطوة» → «لا تلف.. قارن واحجز! / Don't Wander. Compare & Book!».
- تحديث موارد أندرويد `strings.xml` (ar/en) و`metadata.json`.

**المرحلة 4 — قاعدة البيانات (تحديث فعلي للصفوف الحيّة):**
- `site_settings (id=1)`: الاسم العربي، الشعار، التذييل، مسارات الشعار/الأيقونة الجديدة.
- `site_identity_translations`: الاسم/الشعار/التذييل للإنجليزية.
- `android_app_settings`: `app_name` + مسارات `logo_path`/`splash_logo_path`.

**المرحلة 5 — الخطوط والاتجاهات:**
- العربية: Cairo (وإبقاء Tajawal عند الحاجة)، الإنجليزية: Inter. دعم RTL/LTR والتأكد من عدم عكس الرموز.

**المرحلة 6 — الاختبارات:**
- تشغيل الموقع محليًا واختبار الصفحات (الرئيسية/البحث/الحجز/تسجيل الدخول/لوحة الإدارة) + الوضع الفاتح/الداكن + AR/EN.
- فحص وجود أخطاء PHP/JS، وفتح لوحة Problems في المحرر.
- محاولة بناء أندرويد بإعدادات المشروع الفعلية (`gradlew`) والتحقق من الاسم/الأيقونة.

---

## 6) القيود التي سألتزم بها
- لا حذف أي وظيفة، ولا تعديل آلية الحجز، ولا حذف/إعادة تسمية الجداول أو المسارات البرمجية دون موافقة صريحة.
- إبقاء ألوان الحالات الوظيفية (نجاح/تحذير/خطأ) حفاظًا على الوضوح.
- عدم رفع أي شيء إلى GitHub/الاستضافة دون إذنك.
- العمل على الملفات الفعلية في المشروع، لا عروض تجريبية.

---

## 7) قرارات تحتاج موافقتك قبل التنفيذ
1. **نطاق «الاسم القديم»:** تأكيد أن الاستبدال يشمل `Rihla/رِحلة/رحلة` **و** تصحيح «هيا نسافر / Haya Nusafir» → «هيّا نسافر / HAYYA NSAFFER».
2. **معرّفات أندرويد التقنية:** هل نُعيد تسمية `applicationId` و`namespace` وأسماء الكلاسات/الثيم (`Rihla`)، أم **نُبقيها كما هي** (لأن تغيير `applicationId` يعني تطبيقًا جديدًا ولا يُحدّث التثبيتات الحالية)؟ (التوصية: إبقاؤها، وتغيير المظهر الظاهر فقط.)
3. **قاعدة البيانات والأصول الحيّة:** هل أُجري نسخة احتياطية ثم أُحدّث صفوف الإعدادات وملفات `uploads/site/` فعليًا؟
4. **الخطوط:** اعتماد **Cairo + Inter** عبر Google Fonts (مع إبقاء Tajawal)، أم إبقاء الخطوط الحالية؟
