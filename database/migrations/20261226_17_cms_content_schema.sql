-- CMS dynamic content schema — 20261226_17
-- يُنفّذ مرة واحدة عبر مشغّل الترحيلات، ولا يُستدعى من طلبات HTTP/API.
-- لا يحذف بيانات أو جداول قائمة.

CREATE TABLE IF NOT EXISTS cms_content_items (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    content_type VARCHAR(32) NOT NULL,
    language_code VARCHAR(12) NOT NULL DEFAULT 'ar',
    slug VARCHAR(180) NOT NULL,
    title VARCHAR(255) NOT NULL,
    excerpt TEXT NULL,
    content_json LONGTEXT NULL,
    status ENUM('draft','review','approved','published','archived') NOT NULL DEFAULT 'draft',
    seo_title VARCHAR(255) NULL,
    seo_description TEXT NULL,
    seo_keywords VARCHAR(500) NULL,
    canonical_url VARCHAR(500) NULL,
    og_image VARCHAR(500) NULL,
    starts_at DATETIME NULL,
    ends_at DATETIME NULL,
    sort_order INT NOT NULL DEFAULT 0,
    created_by BIGINT UNSIGNED NULL,
    updated_by BIGINT UNSIGNED NULL,
    published_at DATETIME NULL,
    deleted_at DATETIME NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY uq_cms_content_type_lang_slug (content_type, language_code, slug),
    INDEX idx_cms_content_public (content_type, language_code, status, starts_at, ends_at, sort_order),
    INDEX idx_cms_content_deleted (deleted_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS cms_content_versions (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    content_id BIGINT UNSIGNED NOT NULL,
    snapshot_json LONGTEXT NOT NULL,
    status VARCHAR(20) NOT NULL,
    note VARCHAR(255) NULL,
    created_by BIGINT UNSIGNED NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_cms_content_versions (content_id, id),
    CONSTRAINT fk_cms_content_versions_item FOREIGN KEY (content_id)
        REFERENCES cms_content_items(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO cms_settings (setting_key, setting_value)
VALUES ('content_schema_version', '2026.12.26.2')
ON DUPLICATE KEY UPDATE setting_value = VALUES(setting_value);
