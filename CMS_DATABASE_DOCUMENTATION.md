# توثيق قاعدة بيانات CMS

## الجداول الأساسية

تستخدم المنصة الجداول الموجودة `cms_pages`, `cms_sections`, `cms_media`, `cms_media_folders`, `cms_menus`, `cms_page_versions`, `cms_redirects`, `cms_settings`, `cms_components`, `cms_content_items` و`cms_content_versions`. إعدادات هوية الموقع واللغة محفوظة في `site_settings`.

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

### مكونات CMS والوسائط

- `cms_components`: مكونات مشتركة ذات `component_type` و`content_json` وحالة تفعيل، ينشئها/يحدثها مستخدم CMS وفق صلاحية المكونات.
- `cms_media` و`cms_media_folders`: ملفات ومجلدات المكتبة، مع metadata وMIME والحجم والمسار والأبعاد وchecksum عند توافره. حماية الاستخدام تفحص كذلك `cms_sections`, `cms_components`, `cms_content_items`, `cms_pages`, `cms_menus`, `site_settings` ونسخ الصفحات/المحتوى قبل الحذف.
- CMS الحالي مركزي على مستوى المنصة بحسب الخدمات التي راجعتها هذه المرحلة؛ قرار عزل بيانات CMS حسب الشركة لم يُحسم، ولا تمثل هذه العبارة ضمانًا لعزل tenant.

## تشغيل ترحيلات CMS

تُشغّل الترحيلات صراحةً من CLI فقط:

```text
php tools/run_migration.php database/migrations/20261226_15_cms_schema_baseline.sql
php tools/run_migration.php database/migrations/20261226_16_cms_permissions.sql
php tools/run_migration.php database/migrations/20261226_17_cms_content_schema.sql
php tools/run_migration.php database/migrations/20261226_18_cms_content_permission.sql
php tools/run_migration.php database/migrations/20261226_19_cms_components.sql
php tools/run_migration.php database/migrations/20261226_20_cms_workflow_permissions.sql
php tools/run_migration.php database/migrations/20261226_21_site_settings_schema.sql
```

لا يُسمح للخدمات أو طلبات HTTP بإنشاء جداول CMS أثناء التشغيل الطبيعي.

## حالة التطوير في 2026-12-26

قاعدة `rihla` المحلية للاختبار تحمل `schema_version=2026.12.26.2`، والجدول `cms_components` واللغتان `ar` و`en` موجودة. بعد تنظيف بيانات الاختبار كانت الأعداد: `cms_media=0`, `cms_content_items=0`, `cms_content_versions=0`. هذه أعداد لحظة القياس وليست حالة إنتاج. لم تضف مرحلة التحقق الأخيرة جداول أو تعدل بيانات الحجوزات أو الحسابات.
