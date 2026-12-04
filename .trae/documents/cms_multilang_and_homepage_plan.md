# خطة تنفيذ: دعم اللغتين للمحتوى + محتوى تجريبي + ربط الصفحات الثابتة والرئيسية بـ CMS

## بحث المستودع (الوضع الحالي)

1. **جداول CMS أحادية اللغة:** `cms_pages` تحتوي `title_ar` فقط؛ `cms_sections` تحتوي `title_ar` + `content_json` بمفاتيح نصية عربية فقط (`text`, `html`, `btn_text`, ...). لا يوجد `title_en`.
2. **لغات النظام:** جدول `languages` يحتوي `ar` (افتراضي) و `en`، كلاهما نشط. الواجهة تكتشف اللغة من `document.documentElement.lang` / `body[data-language-code]`.
3. **الصفحات الثابتة تتحايل على CMS:**
   - `about.php`, `contact.php`, `privacy.php` تحدد `$_GET['page']` ثم `customer.php` يعرض محتوى من `public_page_settings` (نظام قديم) عبر `pageConfig(ctx, page)` — **لا** من أقسام CMS.
   - `developers.php` يعرض محتوى مدمج في `developer-center.js` (`RihlaDeveloperCenter`) + `public_page_settings.developers`.
4. **الرئيسية:** `renderHome` في `public-template.js` يبني hero + نموذج بحث + بطاقات رحلات **مشفّرة** (لا تُقرأ من صفحة `home` في CMS). صفحة `home` الموجودة في CMS لا تُستخدم أصلاً.
5. **صفحات CMS التسع:** `home, about, contact, privacy, terms, developers, api-docs, faq, services` — كلها `published` لكن بلا أقسام (`sections=0`).
6. **محرر الأقسام في `app.js`:** حقول أحادية اللغة (`title_ar`, `text`, `html`, ...).
7. **السلامة:** الترحيل idempotent، جميع استعلامات CmsService معاملية، تنقية HTML عبر `Security::sanitizeHtml`.

## قرارات التصميم

- **تخزين متعدد اللغات:** إضافة عمود `title_en VARCHAR(255) NULL` لجدولي `cms_pages` و `cms_sections`. للحقول القابلة للترجمة داخل `content_json` نستخدم شكل كائن `{ ar: "...", en: "..." }`. الحقول غير القابلة للترجمة (`url`, `icon`, `image_url`, `video_url`, `map_url`, `style`, `height`, `show_channels`, `show_form`, `target`) تبقى قيماً قياسية.
- **اختيار اللغة في العارض:** دالة `pickLang(ctx, val)` تُرجع قيمة اللغة الحالية، مع تراجع للغة الأخرى ثم للسلسلة النصية.
- **نوعان جديدان للأقسام (للرئيسية):** `search` (يعرض نموذج البحث) و `trips` (يعرض بطاقات الرحلات القادمة). هما "ودجتات" تسحب بيانات حية من API.
- **ربط الصفحات الثابتة بـ CMS:** `page=about|contact|privacy|developers` ستجلب صفحة CMS بالـ slug المناظر وتُعرض أقسامها (مثل `page=cms`). تبقى `public_page_settings` كـ fallback إرثي إذا كانت الصفحة بلا أقسام.
- **developers.php:** ننقل محتوى `developer-center.js` إلى أقسام CMS للصفحة `developers` (نصوص + html + روابط) كأقسام عربية/إنجليزية. تبقى الدالة كـ fallback.
- **الرئيسية:** صفحة `home` في CMS تحصل على أقسام `hero`, `search`, `trips`. `renderHome` يُعرض أقسام الصفحة ويُحمّل بيانات الرحلات للقسم `trips`.

## الملفات والوحدات

- `database/cms_multilang_migration.sql` (جديد): إضافة `title_en` إلى `cms_pages` و `cms_sections`.
- `includes/CmsService.php`: دعم `title_en`، وتخزين/تنقية محتوى متعدد اللغات، واستخراج `title_en` من الاستعلامات.
- `includes/CmsSeeder.php` (جديد): بذر محتوى تجريبي ثنائي اللغة لجميع الصفحات + إعدادات SEO.
- `assets/js/public-template.js`: `pickLang`، تحديث `cmsSection` لكل الأنواع، إضافة أنواع `search` و `trips`، جعل `renderPage` للصفحات الثابتة تُجلب من CMS.
- `assets/js/app.js`: إضافة `title_en` لمحرر الصفحات، حقول لغوية لأقسام المحرر، إضافة `search` و `trips` لمولّد الأقسام.
- `customer.php`: السماح لصفحات `about/contact/privacy/developers` بتمرير الـ slug الصحيح.

## خطوات التنفيذ (مرتبة بالاعتماد)

1. **الترحيل الآمن:** إنشاء وتشغيل `cms_multilang_migration.sql` (إضافة `title_en` NULL مع `IF NOT EXISTS` عبر `ALTER TABLE ... ADD COLUMN IF NOT EXISTS` لـ MariaDB) + نسخة احتياطية للجدولين.
2. **الخلفية (CmsService):** تحديث `createPage/updatePage/getPage/getPages/getPublishedPageBySlug/saveSection/getPageSections` لدعم `title_en`؛ تحديث `sanitizeSectionContent` لتنقية `ar` و `en` للحقول النصية/HTML.
3. **البذر (CmsSeeder):** إنشاء أقسام لجميع الصفحات التسع بالعربية والإنجليزية (hero/text/services/faq/links/html)، وتعيين SEO لكل صفحة، ونشرها. تشغيله مرة واحدة مع خيار `--force` لإعادة البذر.
4. **العارض العام (public-template.js):**
   - إضافة `pickLang(ctx, val)` و `currentLang(ctx)`.
   - تحديث `cmsSection` لكل نوع لاستخدام `pickLang` على الحقول القابلة للترجمة.
   - إضافة `search` (يستدعي `searchForm(ctx)`) و `trips` (يحمّل `trips/upcoming` ويعرض بطاقات).
   - تحديث `renderPage` للصفحات الثابتة لتجلب أقسام CMS (مع fallback لـ `public_page_settings`).
   - تحديث `renderHome` ليعرض أقسام صفحة `home` مع تحميل بيانات الرحلات.
5. **محرر الإدارة (app.js):**
   - إضافة حقل `title_en` في نموذج إنشاء/تعديل الصفحة.
   - إضافة حقل `title_en` وتبويب لغوي أو حقول `_en` في محرر الأقسام.
   - إضافة `search` و `trips` لقائمة أنواع الأقسام في مولّد الصفحات.
6. **الربط (customer.php):** التأكد أن `about/contact/privacy/developers` تمرر الـ slug الصحيح إلى العارض.
7. **التحقق:** `php -l`، `node --check`، فحص API للعامة، معاينة متصفح لكل صفحة، فحص تبديل اللغة.

## الاعتمادات والملاحظات

- **التوافق الرجعي:** `title_en` NULL (لا يكسر الصفحات الحالية). `pickLang` يتراجع للعربية إذا لم يوجد نص إنجليزي. `content_json` القديم (نص سلسلة) مدعوم عبر `pickLang`.
- **الأمان:** تنقية HTML لكل من `ar` و `en` عبر `Security::sanitizeHtml`. أقسام `search`/`trips` لا تقبل محتوى HTML حر — فقط إعدادات.
- **لا حذف بيانات:** البذر يضيف أقسامًا فقط دون لمس المحتوى الموجود. `public_page_settings` يبقى كـ fallback.
- **تحديث إصدار الأصول:** بعد تعديل `app.js` و `public-template.js` نرفع رقم الإصدار في `customer.php` و `agent.php` و `admin/_layout.php`.

## التحقق

- `php -l` لكل ملفات PHP المعدلة.
- `node --check assets/js/app.js` و `assets/js/public-template.js`.
- `GET /api/v1/cms/pages` تُرجع 9 صفحات مع أقسام.
- معاينة متصفح: `page.php?slug=home` يعرض hero + بحث + بطاقات رحلات؛ `page.php?slug=developers` يعرض محتوى المطورين من CMS؛ تبديل اللغة عربي/إنجليزي يغير النصوص.
- `admin/settings.php?section=pages` يعرض جميع الصفحات مع أقسامها قابلة للتعديل.
- لا أخطاء في الطرفية، لا أخطاء SQL.

## المخاطر

- **تغيير شكل `content_json`:** إذا كان هناك محتوى قديم بسلسلة نصية بدلاً من كائن `{ar,en}` — يعالجه `pickLang` بالتراجع.
- **تأخير تحميل الرئيسية:** قسم `trips` يستدعي `trips/upcoming` (≈1.5 ثانية) — سلوك بيئي مقبول، مع حالة تحميل.
- **تضارب المحتوى المكرر:** قد يتواجد محتوى في `public_page_settings` و CMS معًا — CMS يأخذ الأولوية، والإرث كـ fallback فقط.
