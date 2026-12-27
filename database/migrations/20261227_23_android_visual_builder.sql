-- =====================================================================
-- ترحيل إضافي: مصمم التطبيق المرئي بالسحب والإفلات (Visual App Builder)
-- متوافق مع: MariaDB 10.2.1+ / 10.4+ (إضافي وقابل لإعادة التشغيل بأمان)
-- لا يمس أي جدول مالي أو حجوزات أو عمولات أو أرصدة.
-- =====================================================================

CREATE TABLE IF NOT EXISTS android_app_layouts (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    screen_key VARCHAR(64) NOT NULL,
    version_number INT UNSIGNED NOT NULL DEFAULT 1,
    status ENUM('draft', 'published', 'archived') NOT NULL DEFAULT 'draft',
    layout_json LONGTEXT NOT NULL,
    min_app_version VARCHAR(32) NOT NULL DEFAULT '1.0',
    schema_version SMALLINT UNSIGNED NOT NULL DEFAULT 1,
    change_note VARCHAR(300) NOT NULL DEFAULT '',
    created_by BIGINT UNSIGNED NULL,
    published_by BIGINT UNSIGNED NULL,
    published_at DATETIME NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    INDEX idx_android_layouts_screen_status (screen_key, status),
    INDEX idx_android_layouts_screen_version (screen_key, version_number),
    INDEX idx_android_layouts_published_at (published_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
