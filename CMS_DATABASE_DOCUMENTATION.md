# توثيق قاعدة بيانات CMS

## الجداول الأساسية

تستخدم المنصة الجداول الموجودة `cms_pages`, `cms_sections`, `cms_media`, `cms_menus`, `cms_page_versions`, `cms_redirects` و`cms_settings`.

## المحتوى الديناميكي

### `cms_content_items`

سجل موحّد للأنواع: `article`, `destination`, `offer`, `faq`, `testimonial`, `ad`.

- `content_type`, `language_code`, `slug`, `title`, `excerpt`: الفهرسة والهوية اللغوية.
- `content_json`: خصائص النوع مثل `body`, `image_url`, `cta_url` بصيغة JSON.
- `status`: `draft`, `review`, `approved`, `published`, `archived`.
- `seo_*`, `canonical_url`, `og_image`: بيانات تحسين الظهور.
- `starts_at`, `ends_at`: جدولة ظهور الإعلانات والعروض والمحتوى.
- `deleted_at`: سلة محذوفات منطقية دون فقدان السجل.

المفتاح الفريد هو `(content_type, language_code, slug)`، لذلك لا تختلط ترجمة العربية بالإنجليزية.

### `cms_content_versions`

يحفظ لقطة JSON وحالة المحتوى والمستخدم والتاريخ عند الإنشاء والتعديل وتغيير الحالة.

لا توجد علاقة مباشرة مع الحجوزات أو الرحلات أو المدفوعات؛ هذا مقصود للحفاظ على النطاق التشغيلي الحالي.

## تشغيل ترحيلات CMS

تُشغّل الترحيلات صراحةً من CLI فقط:

```text
C:\xampp\php\php.exe tools/run_migration.php 20261226_17_cms_content_schema.sql
C:\xampp\php\php.exe tools/run_migration.php 20261226_18_cms_content_permission.sql
```

لا يُسمح للخدمات أو طلبات HTTP بإنشاء جداول CMS أثناء التشغيل الطبيعي.
