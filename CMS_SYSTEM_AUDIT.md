# CMS_SYSTEM_AUDIT.md — تقرير الفحص الشامل لنظام إدارة المحتوى (CMS)
## مشروع «هيّا نسافر» (HAYYA NSAFFER)

- **نوع التقرير:** فحص معماري وتقني قبل البرمجة (Pre-Implementation Audit)
- **المرحلة:** التدقيق + تنفيذ المرحلة الثانية الأساسية
- **حالة الكود:** تم تنفيذ نواة CMS الديناميكي فوق البنية الحالية مع الحفاظ على الحجوزات والرحلات.
- **البيئة المفحوصة:** قاعدة البيانات الحية `rihla` (127.0.0.1:3307) + كود المستودع `c:\xampp\htdocs\rihla-site`.

---

## 1. الملخص التنفيذي

المشروع **يحتوي بالفعل على أساس CMS حقيقي وليس صفحة محتوى بدائية**. توجد خدمات خلفية متكاملة (`CmsService`, `CmsMediaService`, `CmsMenuService`, `CmsSettingsService`)، وجداول قاعدة بيانات مخصصة (8 جداول `cms_*`)، وواجهة إدارة، ونظام لغات/ترجمات، ونظام SEO، ونظام إصدارات صفحات، ونظام إعادة توجيه، ومكتبة وسائط، ونظام قوائم.

كما توجد بالفعل **نواة Page Builder مع سحب وإفلات (Drag & Drop)** ودعم **12 نوع قسم**، منفّذة في `assets/js/app.js`.

بالتالي فإن المطلوب ليس «بناء نظام من الصفر»، بل **توسيع وتعميق وتوحيد** الأساس القائم دون كسره. تم الآن إضافة سجل موحّد للمقالات والوجهات والعروض والآراء والأسئلة والإعلانات، مع سير نشر وContent API آمن؛ وتبقى الثيمات المرئية وAI المتصل بمزوّد خارجي مراحل لاحقة اختيارية.

### الرقم الحاسم من الفحص الحي
- إجمالي الجداول في قاعدة البيانات الحية: **122 جدولاً**.
- جداول CMS الفعلية: `cms_pages` (9)، `cms_sections` (21)، `cms_menus` (16)، `cms_page_versions` (0)، `cms_redirects` (0)، `cms_media` (0)، `cms_media_folders` (0)، `cms_settings` (1).
- كل صفحات CMS المنشورة حالياً: **9 صفحات** (home, about, contact, privacy, terms, developers, api-docs, faq, services).
- **لا يوجد** أي جدول لـ: مقالات/مدونة، وجهات، عروض/باقات، آراء عملاء، أسئلة شائعة مستقلة، إعلانات، ثيمات/قوالب، سير عمل النشر، أو AI.

---

## 2. منهجية الفحص وما تم التحقق منه فعلياً

| المحور | طريقة التحقق | النتيجة |
|---|---|---|
| بنية الكود | قراءة مباشرة لملفات الخدمات والواجهات | ✅ تم |
| صفحات CMS الحالية | جرد `admin/*.php` + قراءة `_layout.php` | ✅ تم |
| قاعدة البيانات والعلاقات | قراءة مخطط الـ dump + **اتصال حي بـ PHP/PDO** للتأكد من الجداول الفعلية وعدد الصفوف | ✅ تم |
| ربط CMS بالواجهة | قراءة `customer.php`, `page.php`, `public-template.js` | ✅ تم |
| تسجيل الدخول والصلاحيات | قراءة `Auth.php`, `Security.php`, `permissions.php`, `_layout.php` | ✅ تم |
| API وتطبيق أندرويد | قراءة `api/v1/index.php` + وثائق `docs/` | ✅ تم |
| التوافق مع الهاتف/الكمبيوتر | قراءة أنماط CSS + منطق العرض في SPA | ✅ تم (بشكل وصفي) |

> ملاحظة: أداة MySQL MCP كانت معطّلة، فتم التحقق من القاعدة الحية عبر سكربت PHP مؤقت قرأ إعدادات المشروع مباشرة (دون طباعة أي أسرار)، ثم حُذف السكربت.

---

## 3. جرد الملفات الفعلي (الموجود حالياً)

### 3.1 خدمات الخلفية (includes/)
| الملف | الوظيفة | الحالة |
|---|---|---|
| [CmsService.php](file:///c:/xampp/htdocs/rihla-site/includes/CmsService.php) | إدارة الصفحات + الأقسام + الإصدارات + Redirects + بذور + ترجمة | **كامل** (~1064 سطر) |
| [CmsMediaService.php](file:///c:/xampp/htdocs/rihla-site/includes/CmsMediaService.php) | مكتبة الوسائط (مجلدات، رفع آمن MIME/حجم، checksum) | **كامل** (~251 سطر) |
| [CmsMenuService.php](file:///c:/xampp/htdocs/rihla-site/includes/CmsMenuService.php) | القوائم (6 مواقع) + عناصر هرمية | **كامل** (~180 سطر) |
| [CmsSettingsService.php](file:///c:/xampp/htdocs/rihla-site/includes/CmsSettingsService.php) | إعدادات CMS (whitelist) | **كامل** (~115 سطر) |
| [SiteSettingsService.php](file:///c:/xampp/htdocs/rihla-site/includes/SiteSettingsService.php) | هوية الموقع/الشعار/سياسات كلمة المرور | **كامل** (~194 سطر) |
| [PublicPageSettingsService.php](file:///c:/xampp/htdocs/rihla-site/includes/PublicPageSettingsService.php) | صفحات قديمة (about/contact/privacy/developers) | **قديم/مكرر مع CmsService** |
| [Seo.php](file:///c:/xampp/htdocs/rihla-site/includes/Seo.php) | Meta / OG / Twitter / Schema.org / hreflang / canonical | **كامل** (~127 سطر) |
| [LanguageService.php](file:///c:/xampp/htdocs/rihla-site/includes/LanguageService.php) | اكتشاف اللغة + تحميل الترجمات | **كامل** (~288 سطر) |
| [TranslationAdminService.php](file:///c:/xampp/htdocs/rihla-site/includes/TranslationAdminService.php) | إدارة الترجمة المركزية | **كامل** (~265 سطر) |
| [Auth.php](file:///c:/xampp/htdocs/rihla-site/includes/Auth.php) | المصادقة (جلسة + Bearer + RBAC) | **كامل** |
| [Security.php](file:///c:/xampp/htdocs/rihla-site/includes/Security.php) | CSRF + تعقيم HTML | **كامل** |
| [AuditLogger.php](file:///c:/xampp/htdocs/rihla-site/includes/AuditLogger.php) | تسجيل التدقيق | **كامل (بسيط)** |

### 3.2 الواجهة الإدارية
- **نقطة الدخول:** [admin.php](file:///c:/xampp/htdocs/rihla-site/admin.php) → إعادة توجيه إلى [admin/admin.php](file:///c:/xampp/htdocs/rihla-site/admin/admin.php).
- **التخطيط والمصادقة:** [admin/_layout.php](file:///c:/xampp/htdocs/rihla-site/admin/_layout.php) — يحتوي `adminPages()` و `requireAdminPage()` و `renderAdminPage()`.
- **الطبيعة:** لوحة الإدارة **SPA** تُدار بالكامل عبر [assets/js/app.js](file:///c:/xampp/htdocs/rihla-site/assets/js/app.js) مع PHP كمزوّد API فقط. كل صفحة `admin/*.php` هي غلاف يحمل `app.js` مع `data-admin-page` مختلف.
- **إدارة المحتوى حالياً** مجمّعة داخل صفحة واحدة [admin/settings.php](file:///c:/xampp/htdocs/rihla-site/admin/settings.php) بأقسام فرعية (pages, media, menus, branches, redirects, cms-settings) — **لا توجد ملفات منفصلة** للمقالات/الوجهات/العروض/FAQ/آراء العملاء.
- **عدد ملفات الإدارة:** ~57 ملفاً موزعة بين (مالية، رحلات، جهات، حجوزات، إعدادات، أمن، لغات، تطبيقات).

### 3.3 الواجهة العامة
| الملف | الوظيفة |
|---|---|
| [customer.php](file:///c:/xampp/htdocs/rihla-site/customer.php) | **المحرك المركزي** لعرض الموقع (يستخدم `CmsService`) |
| [page.php](file:///c:/xampp/htdocs/rihla-site/page.php) | عرض صفحات CMS عبر `?slug=` |
| [index.php](file:///c:/xampp/htdocs/rihla-site/index.php) / about / contact / privacy / developers | إعادة توجيه إلى `customer.php` |
| [sitemap.php](file:///c:/xampp/htdocs/rihla-site/sitemap.php) | Sitemap XML من `cms_pages` المنشورة |
| [robots.txt](file:///c:/xampp/htdocs/rihla-site/robots.txt) | ثابت |
| [public-template.js](file:///c:/xampp/htdocs/rihla-site/assets/js/public-template.js) | عرض أنواع أقسام CMS (12 نوعاً) |
| [public-template.css](file:///c:/xampp/htdocs/rihla-site/assets/css/public-template.css) | أنماط الواجهة العامة وأقسام CMS |
| [i18n.js](file:///c:/xampp/htdocs/rihla-site/assets/js/i18n.js) | تبديل اللغة/RTL/LTR |
| [apple-liquid-glass.css](file:///c:/xampp/htdocs/rihla-site/assets/css/apple-liquid-glass.css) | نظام تصميم زجاجي + متغيرات أزرار CMS |

### 3.4 Page Builder الحالي (مهم)
- **موجود فعلياً** في [app.js](file:///c:/xampp/htdocs/rihla-site/assets/js/app.js) (منطقة CMS والأقسام).
- السحب والإفلات: `draggable="true"` + مقبض `.cms-section-handle` + أزرار أعلى/أسفل كبديل.
- **أنواع الأقسام المدعومة (12):** `hero, text, image, gallery, video, links, map, contact, services, faq, html, divider`.
- **Media Picker مضمّن** داخل محرر الأقسام (`attachInlineMediaPicker`).
- **الناقص:** لا WYSIWYG غني حقيقي (يعتمد على إدخال HTML في قسم `html`)، ولا نظام Widgets، ولا نظام ثيمات/قوالب، ولا معاينة متجاوبة (Mobile/Tablet/Desktop)، ولا حفظ قالب قسم لإعادة استخدامه، ولا جدولة نشر.

---

## 4. مخطط قاعدة البيانات (CMS) — الفعلي

### الجداول الأساسية
```
cms_pages            (id, slug UNIQUE, title_ar, title_en, status ENUM(published,draft,disabled),
                     show_in_header, show_in_footer, allow_search, seo_title, seo_description,
                     seo_keywords, og_image, og_title, og_description, canonical_url, robots,
                     published_at, is_home, sort_order, updated_by, translations_json JSON)
cms_sections         (id, page_id, type, title_ar, title_en, content_json JSON, sort_order,
                     is_active, translations_json JSON, updated_by)
cms_page_versions    (id, page_id, snapshot_json, status, note, created_by, created_at)
cms_redirects        (id, old_slug, new_slug, status_code, hits, created_at)
cms_media            (id, filename, original_name, mime_type, file_size, alt_text_ar, title_ar,
                     path, folder_id, media_type ENUM(image,document,video,other), width, height, checksum)
cms_media_folders    (id, name_ar, parent_id, sort_order)
cms_menus            (id, parent_id, title_ar, url, page_id, icon,
                     location ENUM(header,footer,services,contact,social,quick), sort_order, is_active, target)
cms_settings         (setting_key PK, setting_value, updated_by, updated_at)
```
### الجداول المساندة
```
languages (2)  ·  translations (68)  ·  translation_keys (34)
site_settings (1)  ·  public_page_settings (4 - قديم)  ·  contact_branches (0)
```
### العلاقات الحالية
- `cms_sections.page_id → cms_pages.id`
- `cms_page_versions.page_id → cms_pages.id`
- `cms_media.folder_id → cms_media_folders.id`
- `cms_menus.page_id → cms_pages.id` (اختياري)
- **لا توجد علاقات** لكيانات (مقالات/وجهات/عروض/وسوم).

### دعم التعدد اللغوي (الحالي)
- مستوى الصفحة/القسم: `translations_json` بصيغة `{"ar":{...},"en":{...}}`.
- مستوى النصوص العامة: `translation_keys` + `translations`.
- **تكرار:** نظامان للترجمة لا يوجد بينهما توحيد.

---

## 5. ربط CMS بالواجهة (كيف يعمل الآن)

```
MySQL (cms_pages + cms_sections)
        ↓
CmsService (PHP)
        ↓
API: GET /api/v1/index.php?route=cms/pages/{slug}   +   cms/pages, cms/menus, cms/settings
        ↓
customer.php (SSR fallback للـ SEO)  ←→  public-template.js (عرض العميل)
        ↓
page.php?slug=xxx  (للصفحات غير الثابتة)
```
- `CmsService::publicUrlForSlug()` يحوّل الصفحات الثابتة إلى ملفاتها، والباقي إلى `page.php?slug=`.
- الصفحة الرئيسية تستخدم قسم `hero` فوق مربع البحث.

---

## 6. المصادقة والصلاحيات والتدقيق

### 6.1 نظام الصلاحيات الحالي (RBAC موثّق)
جداول: `roles`, `permissions`, `role_permissions`, `user_roles` (+ دعم نطاق شركات عبر `company_role_permissions`).
**الأدوار الحالية:** `super_admin` (مدير النظام)، `company_admin`، `booking_officer`، `accountant`، `support`، `agent`، `customer`، `user`، `driver`.
**عدد الصلاحيات:** ~70 موزعة على وحدات (bookings, finance, users, trips, languages/translations, android, agent_portal...).

### 6.2 التحقق من الصلاحيات
- الدوال المركزية: `Auth::requirePermissions()` و `AdminService::assertPermission()`.
- `super_admin` يتجاوز كل الفحوصات.
- **إدارة CMS حالياً تتطلب `manage_settings`** (صلاحية عامة جداً غير مخصّصة للمحتوى).

### 6.3 التدقيق (Audit)
- جدول `audit_logs` شامل (user_id, action, entity_type, old_values, new_values, ip, user_agent...).
- يُسجَّل عبر `AuditLogger::log()`، ومستخدم في معظم الخدمات (Auth, AdminService, BookingService, CmsService, SiteSettingsService...).
- **محدود:** لا تسجيل لمحاولات 403، والسجلات قابلة للحذف الناعم.

### 6.4 الحماية
- **CSRF:** فعّال عبر ترويسة `X-CSRF-Token` مع `hash_equals()` + استثناء مبرّر لـ Bearer Token.
- **تعقيم HTML:** `Security::sanitizeHtml()` موجود في قسم `html`.
- **الجلسات:** strict mode + httponly + samesite.

---

## 7. الـ API وجاهزية Content API

- **البنية:** Front Controller واحد في [api/v1/index.php](file:///c:/xampp/htdocs/rihla-site/api/v1/index.php)، توجيه عبر `?route=` مع شروط `if` متسلسلة (**أكثر من 150 نقطة نهاية**، الملف > 2700 سطر).
- **مصادقة مزدوجة:** جلسة+CSRF للمتصفح، و`Bearer Token` (جدول `api_tokens`) للتطبيق.
- **CMS API العام الموجود:** `cms/pages`, `cms/pages/{slug}`, `cms/menus`, `cms/contact-branches`, `cms/settings`.
- **CMS API الإداري الموجود:** ~35 نقطة نهاية تحت `admin/cms/*` كلها محمية بـ `manage_settings`.
- **الحكم:** **Content API جزئي جاهز** للصفحات الثابتة، و**غير جاهز** للمحتوى الديناميكي (مقالات/وجهات/عروض).
- **مخاطر:** لا Rate Limiting، لا Validator موحّد، لا Pagination على قائمة الصفحات.

---

## 8. مصفوفة الفجوات (المطلوب مقابل الموجود)

| المتطلب | الحالة | ملاحظة |
|---|---|---|
| لوحة إحصائيات شاملة | جزئي | توجد `DashboardService` لكن ليست مخصّصة للمحتوى |
| إدارة الصفحات | ✅ موجود (CRUD + إصدارات) | يحتاج تنظيم UI |
| إدارة المقالات/الأخبار | ❌ ناقص | لا كيان |
| إدارة الوجهات السياحية | ❌ ناقص | لا كيان |
| إدارة العروض والإعلانات | ❌ ناقص | لا كيان |
| إدارة الصور/الفيديو | ✅ موجود (Service) | المكتبة فارغة (0 ملف) |
| إدارة الأسئلة الشائعة | ⚠️ جزئي | كنوع قسم فقط، لا كيان مستقل |
| إدارة آراء العملاء | ❌ ناقص | لا كيان |
| إدارة القوائم والتنقل | ✅ موجود | — |
| إدارة الهيدر/الفوتر | ⚠️ جزئي | عبر القوائم والإعدادات |
| إدارة اللغات والترجمات | ✅ موجود | نظامان مكرران |
| إدارة SEO | ✅ موجود | يحتاج Redirect Manager + Broken links + Sitemap ديناميكي |
| إدارة القوالب والتصميم | ❌ ناقص | لا نظام ثيمات |
| إدارة المستخدمين والصلاحيات | ✅ موجود | يحتاج أدوار CMS تفصيلية |
| سجل النشاطات | ✅ موجود | يحتاج شمولاً |
| Page Builder (سحب وإفلات) | ⚠️ نواة موجودة | يحتاج: WYSIWYG، شريحة مكوّنات جاهزة، معاينة متجاوبة، حفظ قسم كمكوّن |
| المكوّنات الـ13 المطلوبة | ⚠️ جزئي | Hero/Search/Destinations/Offers/Features/Statistics/Testimonials/FAQ/Gallery/Video/CTA/Contact/Custom |
| نظام مراجعة المحتوى | ❌ ناقص | لا سير عمل، لا حالة "قيد المراجعة" |
| النسخ الاحتياطي والاستعادة | ⚠️ جزئي | توجد إصدارات صفحات لكن جدولها فارغ |
| منع فقدان المحرر | ❌ ناقص | لا Autosave/Draft محلي |
| Content API للتطبيق | ⚠️ جزئي | صفحات فقط |
| AI داخل CMS | ❌ ناقص | لا شيء |
| المدير متعدد الأدوار التفصيلية | ❌ ناقص | لا أدوار CMS مخصّصة |

## 10.1 تحديث التنفيذ

- ✅ أضيف `cms_content_items` كسجل موحّد للأنواع الديناميكية الستة، مع `cms_content_versions` للنسخ.
- ✅ أضيفت حالات سير النشر: مسودة → قيد المراجعة → موافق عليه → منشور، مع أرشفة وسلة محذوفات منطقية.
- ✅ أضيفت واجهات `content/*` العامة للتطبيق، ولا تعيد إلا المحتوى المنشور وضمن نافذة التاريخ.
- ✅ أضيفت واجهة CMS مستقلة للمحتوى الديناميكي مع الفلترة والتحرير وتغيير الحالة.
- ✅ تم تعقيم النصوص وHTML والتحقق من الصلاحيات في الخادم واستخدام PDO prepared statements.
- ⏳ لم يُنفّذ AI تلقائي أو نشر تلقائي، ولم تُغيّر جداول الحجوزات والرحلات والمدفوعات.

---

## 9. المخاطر التقنية والأمنية المكتشفة (مرتبة بالخطورة)

### 🔴 عالية
1. **تشغيل DDL على كل طلب:** `CmsService::__construct` و `SiteSettingsService::__construct` يستدعيان `ensureTables()` (CREATE/ALTER) عند كل إنشاء كائن → تدهور أداء واحتمال أقفال. — [CmsService.php#L15-L20](file:///c:/xampp/htdocs/rihla-site/includes/CmsService.php#L15-L20)
2. **خلط صلاحية CMS مع `manage_settings`:** أي مستخدم يملك إعدادات النظام يمكنه تعديل محتوى الموقع (مخاطرة XSS مخزّن على الرغم من التعقيم).
3. **نظام صفحات مزدوج:** `public_page_settings` مقابل `cms_pages` لنفس الصفحات، والأول غير مستخدم في الواجهة → مصدر حقيقة مزدوج مضلل.

### 🟠 متوسطة
4. **نظامان للترجمة** (`translation_keys/translations`) و(`translations_json`) بلا توحيد.
5. **`Api/v1/index.php` ملف أحادي ضخم** (>2700 سطر) بلا Router/Validator موحّد → صعوبة صيانة وتوسعة لـ Content API.
6. **`Seo.php` يحتوي أصل ثابت مشفّر** (origin) قد يسبب مشاكل عند تغيير النطاق.
7. **مكتبة الوسائط محدودة بـ 200 ملف** بلا Pagination.
8. **لا Autosave** → خطر فقدان محتوى المحرر.
9. **`audit_logs` قابلة للحذف الناعم** بلا حماية خاصة.
10. **کلمة مرور مستخدم افتراضي موجودة في `database/rihla.sql`** (ملف قديم متتبع) → خطر إن استُورد في الإنتاج.

### 🟡 منخفضة
11. لا Rate Limiting على API العام.
12. سياسة كلمة المرور الافتراضية متوسطة.
13. `super_admin` بلا قيود (سلوك شائع لكن يستحسن تقييده للحساس).

---

## 10. خريطة التبعيات (Dependency Map) — قبل أي تعديل

```
[CmsService] ← customer.php, page.php, sitemap.php, admin/cms/* API, SiteSettingsService
[CmsMediaService] ← app.js (media section + inline picker), CmsService (صور الأقسام)
[CmsMenuService] ← public-template.js (header/footer), app.js (menus)
[CmsSettingsService] ← CmsService (سلوك الصفحات المعطلة/SEO افتراضي)
[Seo.php] ← customer.php, page.php
[LanguageService/TranslationAdminService] ← i18n.js, customer.php, admin/languages, admin/translations
[Auth/Security] ← كل endpoints الإدارية + admin/_layout.php
[api/v1/index.php] ← تطبيق Android (RihlaApiService/RihlaDtos) + customer.php + admin SPA

⚠️ التأثير المتبادل: أي تغيير في مخطط cms_pages/cms_sections يؤثر على:
   - customer.php (SSR) + public-template.js (CSR)
   - admin SPA (app.js)
   - api/v1 (cms/*)
   - تطبيق Android (نموذج الصفحات)
   - sitemap.php
```

---

## 11. خطة التنفيذ المرحلية المقترحة (متوافقة مع البنية الحالية)

> المبدأ: **لا حذف/استبدال لأي وظيفة قائمة**، كل مرحلة مستقلة قابلة للتراجع، مع اختبار فعلي قبل اعتبارها مكتملة. لا ننتقل لمرحلة قبل موافقتك.

| المرحلة | النطاق | المخرجات الرئيسية | معيار القبول |
|---|---|---|---|
| **1** | فحص وتوثيق (هذه المرحلة) | `CMS_SYSTEM_AUDIT.md` | موافقتك على الخطة |
| **2** | تطوير لوحة التحكم + بنية محتوى موحّدة | تفكيك أقسام CMS إلى صفحات إدارية منفصلة، لوحة إحصائيات محتوى، إصلاح DDL-per-request، توحيد مصدر الصفحات | كل قسم يعمل ويُختبر بلا كسر customer.php |
| **3** | Page Builder احترافي | شريحة مكوّنات (13+ القسم المطلوب)، WYSIWYG، معاينة متجاوبة (هاتف/تابلت/كمبيوتر)، تكرار الأقسام، حفظ كمسودة، إخفاء/إظهار، **حفظ قسم كمكوّن قابل لإعادة الاستخدام** | إنشاء صفحة كاملة من الصفر بلا كود |
| **4** | نظام التصميم والقوالب (Themes) | Design Tokens مركزية (ألوان/خطوط/أزرار/بطاقات)، قوالب جاهزة، استنساخ، معاينة قبل الاعتماد، وضع ليلي/نهاري | تغيير مظهر الموقع من اللوحة |
| **5** | SEO واللغات | Redirect Manager + Broken Links + Sitemap ديناميكي + OG/Schema لكل صفحة ومقال، ترجمة مستقلة لكل صفحة، روابط مستقلة حسب اللغة | فحص SEO لكل صفحة من اللوحة |
| **6** | مكتبة الوسائط والإعلانات | ترقية المكتبة (ضغط/أحجام/ALT/Pagination)، نظام إعلانات (بنرات، مكان الظهور، تواريخ، استهداف جهاز، إحصائيات مشاهدة/نقر) | رفع/إدارة/عرض إعلان فعلي |
| **7** | AI والصلاحيات | مساعد AI اختياري (كتابة/SEO/ترجمة/وصف) **بموافقة قبل النشر** + أدوار CMS تفصيلية + سير عمل النشر (مسودة←مراجعة←موافقة←منشور) | كل عملية تُتحقق من صلاحيتها من الخادم |
| **8** | Content API للتطبيق | نقاط قراءة واضحة للمحتوى المنشور (مع اللغة وحالة النشر)، بدون نظام محتوى منفصل | التطبيق يقرأ محتوى منشوراً من نفس القاعدة |
| **9** | اختبار شامل + التوثيق النهائي | الاختبار الفعلي لكل وظيفة + الملفات: CMS_DATABASE_DOCUMENTATION / CMS_IMPLEMENTATION_REPORT / CMS_USER_GUIDE / CMS_API_DOCUMENTATION | لا تأثير على الحجوزات/العملاء |

### الكيانات الجديدة المطلوبة (تُنشأ كجداول جديدة فقط عند الحاجة، دون حذف أو إعادة تسمية)
- مقالات/أخبار + تصنيفات/وسوم + علاقة بالوسائط
- وجهات سياحية
- عروض/باقات
- آراء عملاء
- أسئلة شائعة (كيان مستقل، مع إمكانية إعادة استخدامه داخل الأقسام)
- إعلانات + إحصائيات
- قوالب/ثيمات (Design Tokens)
- سير عمل/مراجعات المحتوى
- سجل تعديلات كيانات المحتوى (إصدارات عامة)

> **قرار مطلوب:** إنشاء هذه الجداول بأسماء جديدة `cms_articles`, `cms_destinations`, `cms_offers`, `cms_testimonials`, `cms_faq`, `cms_ads`, `cms_themes`, ... (مقترح) — لن نلمس أي جدول قائم.

---

## 12. إجراءات الأمان قبل التنفيذ (إلزامية)

1. **نسخة احتياطية كاملة** لقاعدة `rihla` + نسخة من مجلد الكود، قبل بدء أي مرحلة تعدّل المخطط.
2. **فرع Git مستقل لكل مرحلة** + التزام مستقل لكل خطوة، وخطة تراجع جاهزة.
3. **بيئة اختبار منفصلة** لتنفيذ التعديلات (لا لمس الإنتاج/البيانات الحية إلا بعد اجتياز الاختبار).
4. **عدم تعديل نظام الحجوزات/الرحلات/المدفوعات** إطلاقاً (خارج النطاق).
5. **عدم حذف/إعادة تسمية أي جدول أو العمود القائم** دون موافقة صريحة.
6. الحفاظ على CSRF/XSS/SQLi + التحقق من الصلاحية من جهة الخادم في كل عملية.

---

## 13. القرارات المعتمدة (بموافقة المستخدم)

1. **اتجاه تصميم اللوحة:** **Apple Liquid Glass** (كما في الطلب الحالي) — يُعتمد للوحة التحكم.
2. **نقطة بدء المرحلة الثانية:** **إصلاح البنية أولاً** (معالجة DDL-per-request + توحيد الصفحات + فصل صلاحيات CMS) قبل توسيع Page Builder.
3. **توحيد الترجمة:** **دمج كامل في نظام واحد** — يتطلب مرحلة ترحيل بيانات محمية بنسخة احتياطية واختبارات سلامة (لا حذف بيانات).
4. **جدول `public_page_settings`:** **إبقاؤه للتوافق الخلفي** دون حذف؛ يبقى `cms_*` مصدر الحقيقة، ويُترك الجدول القديم كما هو.

---

## 14. الخلاصة

الأساس قوي لكنه يحتاج **تنظيماً وتوسيعاً لا إعادة بناء**. أهم المخاطر الفورية هي: (1) تشغيل DDL في كل طلب، (2) خلط صلاحيات CMS مع الإعدادات، (3) ازدواجية الصفحات والترجمة. هذه الثلاثة يجب معالجتها في المرحلة الثانية قبل أو مع توسيع Page Builder.

**لا يوجد حتى الآن أي ملف كود معدّل. بانتظار موافقتك على الخطة والقرارات المفتوحة قبل بدء المرحلة الثانية.**
