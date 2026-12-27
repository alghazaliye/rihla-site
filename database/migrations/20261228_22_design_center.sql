-- Design Center schema migration — 20261228_22
-- Adds the central design-token store used by the "تحرير تصميم الموقع بالكامل" control center.
-- Runtime services must never execute DDL; run once through tools/run_migration.php.
--
-- ROLLBACK PLAN (documented, executed manually if needed):
--   DROP TABLE IF EXISTS design_themes;
--   DELETE FROM role_permissions WHERE permission_id IN (SELECT id FROM permissions WHERE code IN ('cms.design.manage','cms.design.publish'));
--   DELETE FROM permissions WHERE code IN ('cms.design.manage','cms.design.publish');
-- No existing table or column is altered or dropped by this migration.

CREATE TABLE IF NOT EXISTS design_themes (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    surface VARCHAR(32) NOT NULL COMMENT 'public|admin|agent|company|customer',
    name VARCHAR(160) NOT NULL,
    status ENUM('draft','published','archived') NOT NULL DEFAULT 'draft',
    tokens LONGTEXT NOT NULL,
    note VARCHAR(255) NULL,
    based_on BIGINT UNSIGNED NULL,
    created_by BIGINT UNSIGNED NULL,
    updated_by BIGINT UNSIGNED NULL,
    published_by BIGINT UNSIGNED NULL,
    published_at DATETIME NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    KEY idx_design_surface_status (surface, status),
    KEY idx_design_surface_created (surface, created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Seed one published baseline theme per surface. Empty token object means
-- "use the PHP defaults in DesignTokenService::defaults()".
INSERT IGNORE INTO design_themes (surface, name, status, tokens, note, published_at)
VALUES
    ('public',   'الافتراضي — الموقع العام',   'published', '{}', 'النسخة الأساسية عند التنصيب', NOW()),
    ('admin',    'الافتراضي — لوحة الإدارة',    'published', '{}', 'النسخة الأساسية عند التنصيب', NOW()),
    ('agent',    'الافتراضي — لوحة الوكيل',     'published', '{}', 'النسخة الأساسية عند التنصيب', NOW()),
    ('company',  'الافتراضي — لوحة شركة النقل', 'published', '{}', 'النسخة الأساسية عند التنصيب', NOW()),
    ('customer', 'الافتراضي — واجهة العميل',    'published', '{}', 'النسخة الأساسية عند التنصيب', NOW());

-- Permission catalog entries for design editing / publishing.
INSERT IGNORE INTO permissions (code, name_ar, module_code) VALUES
    ('cms.design.manage',  'تحرير تصميم الموقع بالكامل', 'cms'),
    ('cms.design.publish', 'نشر تصميم الموقع',           'cms');

-- Grant both permissions to the system administrator and the content manager roles.
INSERT IGNORE INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM roles r
JOIN permissions p ON p.code IN ('cms.design.manage', 'cms.design.publish')
WHERE r.code IN ('super_admin', 'content_manager');
