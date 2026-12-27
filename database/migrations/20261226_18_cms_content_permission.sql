-- CMS dynamic-content permission — 20261226_18
-- صلاحية مستقلة عن إدارة صفحات الموقع، مع منحها لدور مدير المحتوى الموجود.

INSERT INTO permissions (code, name_ar, module_code)
VALUES ('cms.content.manage', 'إدارة المحتوى الديناميكي', 'cms')
ON DUPLICATE KEY UPDATE
    name_ar = VALUES(name_ar),
    module_code = VALUES(module_code);

INSERT IGNORE INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM roles r
JOIN permissions p ON p.code = 'cms.content.manage'
WHERE r.code = 'content_manager';
