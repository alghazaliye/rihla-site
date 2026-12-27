-- ============================================================
-- CMS Permissions Separation — 20261226_16
-- الغرض: فصل صلاحيات إدارة المحتوى (CMS) عن صلاحية manage_settings العامة،
--        وإضافة دور «مدير المحتوى» ليكون المسؤول المخصّص عن محتوى الموقع.
-- المرجع في الكود: includes/Auth.php · api/v1/index.php (مسارات admin/cms/*) ·
--                  includes/CmsService.php::assertCanManage() وبقية خدمات CMS.
-- مبدأ التوافق الخلفي: أي حامل لصلاحية manage_settings يبقى قادرًا على الوصول (لا كسر).
-- ملاحظة: كل الأوامر آمنة التكرار (INSERT IGNORE / PK) ولا تحذف أي بيانات.
-- ============================================================

-- --- 1) رموز صلاحيات CMS الجديدة ---
INSERT IGNORE INTO `permissions` (`code`, `name_ar`, `module_code`) VALUES
    ('cms.view',            'عرض محتوى الموقع',          'cms'),
    ('cms.pages.manage',    'إدارة صفحات الموقع',         'cms'),
    ('cms.media.manage',    'إدارة مكتبة الوسائط',        'cms'),
    ('cms.menus.manage',    'إدارة القوائم والروابط',     'cms'),
    ('cms.seo.manage',      'إدارة SEO وإعادة التوجيه',   'cms'),
    ('cms.settings.manage', 'إدارة إعدادات المحتوى',      'cms');

-- --- 2) دور «مدير المحتوى» (دور محتوى عام واحد كما اعتمده المالك) ---
INSERT IGNORE INTO `roles` (`code`, `name_ar`, `is_system`) VALUES
    ('content_manager', 'مدير المحتوى', 0);

-- --- 3) ربط الدور بصلاحيات المحتوى ---
INSERT IGNORE INTO `role_permissions` (`role_id`, `permission_id`)
SELECT r.id, p.id
FROM `roles` r
JOIN `permissions` p
  ON p.code IN ('cms.view', 'cms.pages.manage', 'cms.media.manage', 'cms.menus.manage', 'cms.seo.manage', 'cms.settings.manage')
WHERE r.code = 'content_manager';
