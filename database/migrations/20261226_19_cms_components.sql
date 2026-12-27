-- CMS reusable components — 20261226_19
CREATE TABLE IF NOT EXISTS cms_components (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    name_ar VARCHAR(180) NOT NULL,
    component_type VARCHAR(40) NOT NULL,
    content_json LONGTEXT NOT NULL,
    is_active TINYINT(1) NOT NULL DEFAULT 1,
    created_by BIGINT UNSIGNED NULL,
    updated_by BIGINT UNSIGNED NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_cms_components_active (is_active, component_type),
    INDEX idx_cms_components_updated (updated_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO permissions (code, name_ar, module_code)
VALUES ('cms.components.manage', 'إدارة مكونات CMS القابلة لإعادة الاستخدام', 'cms')
ON DUPLICATE KEY UPDATE name_ar = VALUES(name_ar), module_code = VALUES(module_code);

INSERT IGNORE INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'cms.components.manage'
WHERE r.code = 'content_manager';
