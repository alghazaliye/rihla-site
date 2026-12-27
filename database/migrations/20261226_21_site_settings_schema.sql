-- Site settings schema migration — 20261226_21
-- Run once through the migration procedure; runtime services must not execute DDL.

CREATE TABLE IF NOT EXISTS site_settings (
    id TINYINT UNSIGNED NOT NULL PRIMARY KEY,
    site_name_ar VARCHAR(180) NOT NULL,
    tagline_ar VARCHAR(255) NULL,
    logo_path VARCHAR(255) NULL,
    icon_path VARCHAR(255) NULL,
    footer_text_ar VARCHAR(255) NOT NULL,
    password_policy ENUM('normal','medium','complex','numeric','optional') NOT NULL DEFAULT 'medium',
    password_min_length TINYINT UNSIGNED NOT NULL DEFAULT 10,
    updated_by BIGINT UNSIGNED NULL,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT chk_site_password_min_length CHECK (password_min_length BETWEEN 0 AND 64)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

ALTER TABLE site_settings ADD COLUMN IF NOT EXISTS default_language_code VARCHAR(16) NULL;
ALTER TABLE site_settings ADD COLUMN IF NOT EXISTS password_min_length TINYINT UNSIGNED NOT NULL DEFAULT 10;
ALTER TABLE site_settings MODIFY COLUMN password_policy ENUM('normal','medium','complex','numeric','optional') NOT NULL DEFAULT 'medium';

CREATE TABLE IF NOT EXISTS site_identity_translations (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    site_id TINYINT UNSIGNED NOT NULL DEFAULT 1,
    language_id SMALLINT UNSIGNED NOT NULL,
    site_name VARCHAR(180) NOT NULL,
    tagline VARCHAR(255) NULL,
    footer_text VARCHAR(255) NOT NULL,
    updated_by BIGINT UNSIGNED NULL,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY uq_site_identity_language (site_id, language_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

UPDATE site_settings SET default_language_code = COALESCE(default_language_code, 'ar') WHERE id = 1;
INSERT IGNORE INTO site_settings (id, site_name_ar, tagline_ar, logo_path, icon_path, footer_text_ar, password_policy, default_language_code)
VALUES (1, 'هيّا نسافر', 'لا تلف.. قارن واحجز!', 'uploads/site/haya-nusafir-logo.png', 'uploads/site/icon.png', '© 2026 هيّا نسافر', 'medium', 'ar');
