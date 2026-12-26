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
