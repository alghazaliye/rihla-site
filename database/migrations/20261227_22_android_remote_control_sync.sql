-- ============================================================================
-- Migration: 20261227_22_android_remote_control_sync.sql
-- Purpose  : Additive remote-control, dynamic connection, sync revision,
--            theme/price-display flags, APK release metadata, and release
--            history table for the Android application & Admin Panel.
-- Safety   : Strictly additive & idempotent (MariaDB 10.4+). Does NOT touch
--            any financial, booking, commission, wallet, or accounting tables.
--            Existing rows and audit_logs are reused without duplication.
-- Rollback : See 20261227_22_android_remote_control_sync_rollback.sql
-- ============================================================================

-- 1) Extend android_app_settings with remote sync, theme, connection & display flags
ALTER TABLE android_app_settings
    ADD COLUMN IF NOT EXISTS config_revision BIGINT UNSIGNED NOT NULL DEFAULT 1,
    ADD COLUMN IF NOT EXISTS active_env VARCHAR(24) NOT NULL DEFAULT 'production',
    ADD COLUMN IF NOT EXISTS api_url_fallback VARCHAR(255) NOT NULL DEFAULT '',
    ADD COLUMN IF NOT EXISTS retry_max_attempts TINYINT UNSIGNED NOT NULL DEFAULT 1,
    ADD COLUMN IF NOT EXISTS sync_interval_minutes SMALLINT UNSIGNED NOT NULL DEFAULT 15,
    ADD COLUMN IF NOT EXISTS app_description VARCHAR(600) NOT NULL DEFAULT '',
    ADD COLUMN IF NOT EXISTS dark_mode_policy VARCHAR(24) NOT NULL DEFAULT 'user_choice',
    ADD COLUMN IF NOT EXISTS font_family VARCHAR(60) NOT NULL DEFAULT 'default',
    ADD COLUMN IF NOT EXISTS force_direction VARCHAR(12) NOT NULL DEFAULT 'auto',
    ADD COLUMN IF NOT EXISTS price_show_fees TINYINT(1) NOT NULL DEFAULT 1,
    ADD COLUMN IF NOT EXISTS price_show_discounts TINYINT(1) NOT NULL DEFAULT 1,
    ADD COLUMN IF NOT EXISTS price_show_taxes TINYINT(1) NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS last_connection_test_latency_ms INT UNSIGNED NULL,
    ADD COLUMN IF NOT EXISTS last_connection_test_http_code SMALLINT UNSIGNED NULL,
    ADD COLUMN IF NOT EXISTS last_connection_test_message VARCHAR(255) NOT NULL DEFAULT '',
    ADD COLUMN IF NOT EXISTS last_client_sync_at DATETIME NULL,
    ADD COLUMN IF NOT EXISTS last_config_updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP;

-- 2) Extend android_app_versions with build numbers, APK integrity hashes, notes & disable flag
ALTER TABLE android_app_versions
    ADD COLUMN IF NOT EXISTS latest_build_number INT UNSIGNED NOT NULL DEFAULT 1,
    ADD COLUMN IF NOT EXISTS min_build_number INT UNSIGNED NOT NULL DEFAULT 1,
    ADD COLUMN IF NOT EXISTS apk_sha256 VARCHAR(64) NOT NULL DEFAULT '',
    ADD COLUMN IF NOT EXISTS apk_signer_sha256 VARCHAR(96) NOT NULL DEFAULT '',
    ADD COLUMN IF NOT EXISTS release_notes TEXT NULL,
    ADD COLUMN IF NOT EXISTS published_at DATETIME NULL,
    ADD COLUMN IF NOT EXISTS is_disabled TINYINT(1) NOT NULL DEFAULT 0;

-- 3) Multi-release history table (needed because android_app_versions is singleton id=1)
--    Reuses no duplicate settings; stores historical APK release metadata & disable flag.
CREATE TABLE IF NOT EXISTS android_app_releases (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    version_name VARCHAR(32) NOT NULL,
    build_number INT UNSIGNED NOT NULL,
    min_supported_version VARCHAR(32) NOT NULL DEFAULT '1.0.0',
    min_build_number INT UNSIGNED NOT NULL DEFAULT 1,
    update_type ENUM('none','optional','forced') NOT NULL DEFAULT 'optional',
    update_url VARCHAR(255) NOT NULL DEFAULT '',
    apk_sha256 VARCHAR(64) NOT NULL DEFAULT '',
    apk_signer_sha256 VARCHAR(96) NOT NULL DEFAULT '',
    release_notes TEXT NULL,
    is_disabled TINYINT(1) NOT NULL DEFAULT 0,
    is_current TINYINT(1) NOT NULL DEFAULT 0,
    published_at DATETIME NULL,
    created_by BIGINT UNSIGNED NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY uq_aar_version_build (version_name, build_number),
    KEY idx_aar_current (is_current, is_disabled),
    KEY idx_aar_created (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 4) Seed initial current release from android_app_versions if table is empty (idempotent)
INSERT INTO android_app_releases
    (version_name, build_number, min_supported_version, min_build_number, update_type, update_url, release_notes, is_disabled, is_current, published_at)
SELECT
    v.latest_version,
    GREATEST(1, COALESCE(v.latest_build_number, 1)),
    v.min_supported_version,
    GREATEST(1, COALESCE(v.min_build_number, 1)),
    v.update_type,
    v.update_url,
    v.update_message,
    COALESCE(v.is_disabled, 0),
    1,
    COALESCE(v.published_at, v.updated_at, NOW())
FROM android_app_versions v
WHERE v.id = 1
  AND NOT EXISTS (SELECT 1 FROM android_app_releases LIMIT 1);

-- 5) Ensure trusted_api_hosts defaults safely to production domain ONLY when empty
UPDATE android_app_settings
SET api_url_production = 'https://hayyansaffer.mihosting.site/api/v1/',
    last_config_updated_at = COALESCE(last_config_updated_at, NOW())
WHERE id = 1
  AND (api_url_production IS NULL OR TRIM(api_url_production) = '');

UPDATE android_app_settings
SET trusted_api_hosts = '["hayyansaffer.mihosting.site"]'
WHERE id = 1
  AND (trusted_api_hosts IS NULL OR TRIM(trusted_api_hosts) = '' OR TRIM(trusted_api_hosts) = '[]');
