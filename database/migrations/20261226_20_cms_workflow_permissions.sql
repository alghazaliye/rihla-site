-- CMS workflow permissions and roles — 20261226_20
-- Additive and repeatable. Existing cms.content.manage/manage_settings remain compatible.

INSERT INTO permissions (code, name_ar, module_code) VALUES
    ('cms.content.create',  'إنشاء المحتوى',             'cms'),
    ('cms.content.edit',    'تعديل المحتوى',              'cms'),
    ('cms.content.delete',  'حذف واستعادة المحتوى',       'cms'),
    ('cms.content.submit',  'إرسال المحتوى للمراجعة',     'cms'),
    ('cms.content.approve', 'اعتماد المحتوى',             'cms'),
    ('cms.content.publish', 'نشر المحتوى',                'cms')
ON DUPLICATE KEY UPDATE name_ar = VALUES(name_ar), module_code = VALUES(module_code);

INSERT IGNORE INTO roles (code, name_ar, is_system) VALUES
    ('content_writer', 'كاتب محتوى', 0),
    ('content_reviewer', 'مراجع محتوى', 0),
    ('content_publisher', 'ناشر محتوى', 0);

INSERT IGNORE INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM roles r
JOIN permissions p ON p.code IN ('cms.view', 'cms.content.create', 'cms.content.edit', 'cms.content.submit')
WHERE r.code = 'content_writer';

INSERT IGNORE INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM roles r
JOIN permissions p ON p.code IN ('cms.view', 'cms.content.approve')
WHERE r.code = 'content_reviewer';

INSERT IGNORE INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM roles r
JOIN permissions p ON p.code IN ('cms.view', 'cms.content.publish')
WHERE r.code = 'content_publisher';

INSERT IGNORE INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM roles r
JOIN permissions p ON p.code IN ('cms.content.create', 'cms.content.edit', 'cms.content.delete', 'cms.content.submit', 'cms.content.approve', 'cms.content.publish')
WHERE r.code = 'content_manager';

UPDATE cms_settings
SET setting_value = '2026.12.26.2'
WHERE setting_key = 'schema_version';
