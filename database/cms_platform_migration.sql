-- =====================================================================
-- ترحيل منصة رِحلة — بنية نظام إدارة المحتوى (CMS Platform Migration)
-- المحرّك: MariaDB 10.4 (يدعم IF NOT EXISTS للجداول والأعمدة والفهارس).
-- آمن لإعادة التنفيذ: لا يحذف بيانات ولا يعدّل جداول الأعمال القائمة.
-- لا ينشئ مفاتيح أجنبية على جدول users للحفاظ على توافق الترقية.
-- =====================================================================
SET NAMES utf8mb4;

-- ---------- توسيع جدول الصفحات ----------
ALTER TABLE cms_pages ADD COLUMN IF NOT EXISTS canonical_url VARCHAR(255) NULL;
ALTER TABLE cms_pages ADD COLUMN IF NOT EXISTS og_title VARCHAR(255) NULL;
ALTER TABLE cms_pages ADD COLUMN IF NOT EXISTS og_description TEXT NULL;
ALTER TABLE cms_pages ADD COLUMN IF NOT EXISTS robots VARCHAR(50) NULL DEFAULT 'index,follow';
ALTER TABLE cms_pages ADD COLUMN IF NOT EXISTS published_at DATETIME NULL;
ALTER TABLE cms_pages ADD COLUMN IF NOT EXISTS is_home TINYINT(1) NOT NULL DEFAULT 0;
ALTER TABLE cms_pages ADD COLUMN IF NOT EXISTS updated_by BIGINT UNSIGNED NULL;
ALTER TABLE cms_pages ADD INDEX IF NOT EXISTS idx_cms_pages_status (status, sort_order);
ALTER TABLE cms_pages ADD INDEX IF NOT EXISTS idx_cms_pages_home (is_home);

-- ---------- توسيع جدول الأقسام ----------
ALTER TABLE cms_sections ADD COLUMN IF NOT EXISTS updated_by BIGINT UNSIGNED NULL;
ALTER TABLE cms_sections ADD INDEX IF NOT EXISTS idx_cms_sections_page (page_id, sort_order);

-- ---------- توسيع جدول الوسائط ----------
ALTER TABLE cms_media ADD COLUMN IF NOT EXISTS folder_id INT UNSIGNED NULL;
ALTER TABLE cms_media ADD COLUMN IF NOT EXISTS title_ar VARCHAR(255) NULL;
ALTER TABLE cms_media ADD COLUMN IF NOT EXISTS media_type ENUM('image','document','video','other') NOT NULL DEFAULT 'image';
ALTER TABLE cms_media ADD COLUMN IF NOT EXISTS width INT UNSIGNED NULL;
ALTER TABLE cms_media ADD COLUMN IF NOT EXISTS height INT UNSIGNED NULL;
ALTER TABLE cms_media ADD COLUMN IF NOT EXISTS checksum CHAR(64) NULL;
ALTER TABLE cms_media ADD COLUMN IF NOT EXISTS updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP;
ALTER TABLE cms_media ADD INDEX IF NOT EXISTS idx_cms_media_type (media_type, folder_id);

-- ---------- توسيع جدول القوائم ----------
ALTER TABLE cms_menus ADD COLUMN IF NOT EXISTS target ENUM('_self','_blank') NOT NULL DEFAULT '_self';
ALTER TABLE cms_menus ADD COLUMN IF NOT EXISTS created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP;
ALTER TABLE cms_menus ADD COLUMN IF NOT EXISTS updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP;

-- ---------- مجلدات مكتبة الوسائط ----------
CREATE TABLE IF NOT EXISTS cms_media_folders (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    name_ar VARCHAR(180) NOT NULL,
    parent_id INT UNSIGNED NULL,
    sort_order SMALLINT NOT NULL DEFAULT 0,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_cms_media_folders_parent (parent_id, sort_order)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------- إصدارات الصفحات (نشر/مسودة/استعادة) ----------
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

-- ---------- إعادة توجيه الروابط القديمة عند تغيير slug ----------
CREATE TABLE IF NOT EXISTS cms_redirects (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    old_slug VARCHAR(150) NOT NULL UNIQUE,
    new_slug VARCHAR(150) NOT NULL,
    status_code SMALLINT NOT NULL DEFAULT 301,
    hits INT UNSIGNED NOT NULL DEFAULT 0,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------- إعدادات نظام المحتوى ----------
CREATE TABLE IF NOT EXISTS cms_settings (
    setting_key VARCHAR(60) NOT NULL PRIMARY KEY,
    setting_value TEXT NULL,
    updated_by BIGINT UNSIGNED NULL,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------- فروع / مكاتب الاتصال ----------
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

-- ---------- بذور آمنة ----------
INSERT IGNORE INTO cms_settings (setting_key, setting_value) VALUES ('disabled_page_behavior', '404');

-- تعبئة تاريخ النشر للصفحات المنشورة القديمة
UPDATE cms_pages SET published_at = updated_at WHERE status = 'published' AND published_at IS NULL;
