# توثيق Content API

## نقاط القراءة العامة

```text
GET /api/v1/index.php?route=content/{type}&language=ar&limit=30
GET /api/v1/index.php?route=content/{type}/{slug}&language=ar
```

القيم المتاحة لـ`type`: `article`, `destination`, `offer`, `faq`, `testimonial`, `ad`.

تُرجع النقاط العامة العناصر المنشورة فقط، وتتحقق من `starts_at` و`ends_at`، وتحترم اللغة.

## نقاط الإدارة

```text
GET    admin/cms/content?type=offer&status=draft&language=ar&search=...
POST   admin/cms/content
PUT    admin/cms/content/{id}
PUT    admin/cms/content/{id}/status   {"status":"review"}
DELETE admin/cms/content/{id}
```

تتطلب نقاط الإدارة جلسة مصادق عليها وصلاحية CMS مناسبة وCSRF للمتصفح. تستخدم طلبات JSON واستعلامات PDO المحضرة.

صلاحية الكتابة للمحتوى الديناميكي هي `cms.content.manage` مستقلة عن `cms.pages.manage`. لا تنفذ هذه النقاط أي `CREATE TABLE` أو `ALTER TABLE`؛ يجب تشغيل ملفات الترحيل من سطر الأوامر عبر `tools/run_migration.php`.

## مكتبة الوسائط

```text
GET    admin/cms/media?page=1&page_size=50&search=...&folder_id=...
GET    admin/cms/media/{id}/usage
POST   admin/cms/media                         multipart: file, title_ar, alt_text_ar, folder_id
PUT    admin/cms/media/{id}
DELETE admin/cms/media/{id}
```

قراءة القائمة ومواضع الاستخدام تتطلب `cms.view` أو `manage_settings`. الكتابة تتطلب `cms.media.manage` أو `manage_settings` وCSRF. تعرض `usage` مصادر الإشارة إلى المسار من الصفحات والأقسام والمكونات والمحتوى والقوائم وإعدادات الموقع ونسخ الصفحات/المحتوى. يرفض DELETE بـ`409 MEDIA_IN_USE` عند العثور على مرجع، ويتحقق من أن المسار يقع داخل `uploads/` قبل حذف ملف موجود. ملفات الوسائط لا تُحذف عند تشغيل الاختبارات.

## نتيجة تحقق التطوير

اختُبر endpoint الاستخدام على قاعدة `rihla` المحلية بسجلين اصطناعيين مؤقتين داخل اختبار، ثم أزيلا: كُشف مرجع محفوظ في إصدار صفحة، ورُفض الحذف بـ409، بينما نجح حذف سجل اصطناعي غير مستخدم. بقيت `cms_media=0` و`cms_page_versions=0` بعد التنظيف. كما أعاد GET للقائمة دون جلسة HTTP 401.
