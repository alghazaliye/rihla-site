-- ============================================================
-- CMS Schema Baseline — 20261226_15
-- الغرض: نقل إنشاء/ترقية جداول CMS من "DDL في كل طلب" إلى ترحيل صريح.
-- المرجع في الكود: includes/CmsService.php::ensureTables() و includes/SiteSettingsService.php::ensureTable()
-- ملاحظة: كل الأوامر آمنة التكرار (IF NOT EXISTS / INSERT IGNORE) ولا تحذف أي بيانات.
-- ============================================================

-- --- جداول CMS الأساسية ---
CREATE TABLE IF NOT EXISTS cms_pages (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    slug VARCHAR(100) NOT NULL UNIQUE,
    title_ar VARCHAR(255) NOT NULL,
    title_en VARCHAR(255) NULL,
    status ENUM('published', 'draft', 'disabled') NOT NULL DEFAULT 'draft',
    show_in_header TINYINT(1) NOT NULL DEFAULT 0,
    show_in_footer TINYINT(1) NOT NULL DEFAULT 0,
    allow_search TINYINT(1) NOT NULL DEFAULT 1,
    seo_title VARCHAR(255) NULL,
    seo_description TEXT NULL,
    seo_keywords VARCHAR(255) NULL,
    og_image VARCHAR(255) NULL,
    canonical_url VARCHAR(255) NULL,
    og_title VARCHAR(255) NULL,
    og_description TEXT NULL,
    robots VARCHAR(50) NULL DEFAULT 'index,follow',
    published_at DATETIME NULL,
    is_home TINYINT(1) NOT NULL DEFAULT 0,
    sort_order INT NOT NULL DEFAULT 0,
    updated_by BIGINT UNSIGNED NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_cms_pages_status (status, sort_order)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS cms_sections (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    page_id INT UNSIGNED NOT NULL,
    type VARCHAR(50) NOT NULL,
    title_ar VARCHAR(255) NULL,
    title_en VARCHAR(255) NULL,
    content_json JSON NULL,
    sort_order INT NOT NULL DEFAULT 0,
    is_active TINYINT(1) NOT NULL DEFAULT 1,
    updated_by BIGINT UNSIGNED NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_cms_sections_page (page_id, sort_order),
    FOREIGN KEY (page_id) REFERENCES cms_pages(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS cms_media (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    filename VARCHAR(255) NOT NULL,
    original_name VARCHAR(255) NOT NULL,
    mime_type VARCHAR(100) NOT NULL,
    file_size INT UNSIGNED NOT NULL,
    alt_text_ar VARCHAR(255) NULL,
    title_ar VARCHAR(255) NULL,
    path VARCHAR(255) NOT NULL,
    folder_id INT UNSIGNED NULL,
    media_type ENUM('image','document','video','other') NOT NULL DEFAULT 'image',
    width INT UNSIGNED NULL,
    height INT UNSIGNED NULL,
    checksum CHAR(64) NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS cms_menus (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    parent_id INT UNSIGNED NULL,
    title_ar VARCHAR(100) NOT NULL,
    url VARCHAR(255) NULL,
    page_id INT UNSIGNED NULL,
    icon VARCHAR(50) NULL,
    location ENUM('header','footer','services','contact','social','quick') NOT NULL DEFAULT 'header',
    target ENUM('_self','_blank') NOT NULL DEFAULT '_self',
    sort_order INT NOT NULL DEFAULT 0,
    is_active TINYINT(1) NOT NULL DEFAULT 1,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (parent_id) REFERENCES cms_menus(id) ON DELETE CASCADE,
    FOREIGN KEY (page_id) REFERENCES cms_pages(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS cms_media_folders (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    name_ar VARCHAR(180) NOT NULL,
    parent_id INT UNSIGNED NULL,
    sort_order SMALLINT NOT NULL DEFAULT 0,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_cms_media_folders_parent (parent_id, sort_order)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS cms_page_versions (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    page_id INT UNSIGNED NOT NULL,
    snapshot_json LONGTEXT NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'draft',
    note VARCHAR(255) NULL,
    created_by BIGINT UNSIGNED NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_cms_page_versions_page (page_id, id),
    CONSTRAINT fk_cms_page_versions_page FOREIGN KEY (page_id) REFERENCES cms_pages(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS cms_redirects (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    old_slug VARCHAR(150) NOT NULL UNIQUE,
    new_slug VARCHAR(150) NOT NULL,
    status_code SMALLINT NOT NULL DEFAULT 301,
    hits INT UNSIGNED NOT NULL DEFAULT 0,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS cms_settings (
    setting_key VARCHAR(60) NOT NULL PRIMARY KEY,
    setting_value TEXT NULL,
    updated_by BIGINT UNSIGNED NULL,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS contact_branches (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    name_ar VARCHAR(180) NOT NULL,
    address_ar VARCHAR(500) NULL,
    phone VARCHAR(60) NULL,
    whatsapp VARCHAR(60) NULL,
    email VARCHAR(180) NULL,
    map_url VARCHAR(1000) NULL,
    latitude DECIMAL(10,7) NULL,
    longitude DECIMAL(10,7) NULL,
    hours_ar VARCHAR(500) NULL,
    status ENUM('active','inactive') NOT NULL DEFAULT 'active',
    sort_order SMALLINT NOT NULL DEFAULT 0,
    created_by BIGINT UNSIGNED NULL,
    updated_by BIGINT UNSIGNED NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_contact_branches_status_order (status, sort_order, id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --- ترقيات آمنة للتركيبات القديمة (MariaDB: IF NOT EXISTS) ---
ALTER TABLE cms_pages ADD COLUMN IF NOT EXISTS canonical_url VARCHAR(255) NULL;
ALTER TABLE cms_pages ADD COLUMN IF NOT EXISTS og_title VARCHAR(255) NULL;
ALTER TABLE cms_pages ADD COLUMN IF NOT EXISTS og_description TEXT NULL;
ALTER TABLE cms_pages ADD COLUMN IF NOT EXISTS robots VARCHAR(50) NULL DEFAULT 'index,follow';
ALTER TABLE cms_pages ADD COLUMN IF NOT EXISTS published_at DATETIME NULL;
ALTER TABLE cms_pages ADD COLUMN IF NOT EXISTS is_home TINYINT(1) NOT NULL DEFAULT 0;
ALTER TABLE cms_pages ADD COLUMN IF NOT EXISTS updated_by BIGINT UNSIGNED NULL;
ALTER TABLE cms_pages ADD COLUMN IF NOT EXISTS title_en VARCHAR(255) NULL;
ALTER TABLE cms_pages ADD COLUMN IF NOT EXISTS translations_json JSON NULL;
ALTER TABLE cms_sections ADD COLUMN IF NOT EXISTS updated_by BIGINT UNSIGNED NULL;
ALTER TABLE cms_sections ADD COLUMN IF NOT EXISTS title_en VARCHAR(255) NULL;
ALTER TABLE cms_sections ADD COLUMN IF NOT EXISTS translations_json JSON NULL;
ALTER TABLE cms_media ADD COLUMN IF NOT EXISTS folder_id INT UNSIGNED NULL;
ALTER TABLE cms_media ADD COLUMN IF NOT EXISTS title_ar VARCHAR(255) NULL;
ALTER TABLE cms_media ADD COLUMN IF NOT EXISTS media_type ENUM('image','document','video','other') NOT NULL DEFAULT 'image';
ALTER TABLE cms_media ADD COLUMN IF NOT EXISTS width INT UNSIGNED NULL;
ALTER TABLE cms_media ADD COLUMN IF NOT EXISTS height INT UNSIGNED NULL;
ALTER TABLE cms_media ADD COLUMN IF NOT EXISTS checksum CHAR(64) NULL;
ALTER TABLE cms_media ADD COLUMN IF NOT EXISTS updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP;
ALTER TABLE cms_menus ADD COLUMN IF NOT EXISTS target ENUM('_self','_blank') NOT NULL DEFAULT '_self';
ALTER TABLE cms_menus MODIFY COLUMN location ENUM('header','footer','services','contact','social','quick') NOT NULL DEFAULT 'header';
ALTER TABLE cms_menus ADD COLUMN IF NOT EXISTS created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP;
ALTER TABLE cms_menus ADD COLUMN IF NOT EXISTS updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP;

-- --- إعدادات CMS الأساسية ---
INSERT IGNORE INTO cms_settings (setting_key, setting_value) VALUES ('disabled_page_behavior', '404');

-- --- ختم إصدار المخطط (يجب أن يطابق CmsService::SCHEMA_VERSION) ---
INSERT INTO cms_settings (setting_key, setting_value) VALUES ('schema_version', '2026.12.26.1')
    ON DUPLICATE KEY UPDATE setting_value = VALUES(setting_value);
