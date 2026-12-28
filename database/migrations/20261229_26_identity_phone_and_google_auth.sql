-- =====================================================================
-- Migration 26: توحيد أرقام الهواتف (E.164) + أساس تسجيل الدخول بـ Google
-- التاريخ: 2026-12-29
-- قاعدة البيانات: rihla (MariaDB 10.4, المنفذ 3307)
-- ---------------------------------------------------------------------
-- المحتوى:
--   1) users.phone_e164  : القيمة الموحّدة القابلة للمقارنة (لا تُعدّل users.phone الأصلي)
--   2) google_auth_settings : إعدادات تسجيل الدخول بـ Google (صف واحد id=1)
--   3) user_identities   : ربط الهويات الخارجية (Google) بحسابات المستخدمين
--   4) google_login_logs : سجل عمليات الدخول/الربط بـ Google لعرضه في اللوحة
-- ---------------------------------------------------------------------
-- ملاحظات السلامة:
--   * لا تُحذف أو تُعدّل أي قيمة قائمة في users.phone (تعبئة phone_e164 فقط).
--   * التعبئة الرجعية (Backfill) تُنفّذ عبر PhoneService لحساب القيم الموحّدة مع
--     تسجيل القيم الأصلية في audit_logs (لا دمج حسابات ولا حذف صفوف).
--   * Rollback: database/migrations/20261229_26_identity_phone_and_google_auth_rollback.sql
-- =====================================================================

-- 1) عمود الرقم الموحّد E.164 -------------------------------------------------
ALTER TABLE users ADD COLUMN IF NOT EXISTS phone_e164 VARCHAR(20) NULL AFTER phone;
ALTER TABLE users ADD INDEX IF NOT EXISTS idx_users_phone_e164 (phone_e164);

-- 2) إعدادات تسجيل الدخول بـ Google (صف واحد) ---------------------------------
CREATE TABLE IF NOT EXISTS google_auth_settings (
    id TINYINT UNSIGNED NOT NULL PRIMARY KEY,
    enabled TINYINT(1) NOT NULL DEFAULT 0,
    registration_enabled TINYINT(1) NOT NULL DEFAULT 1,
    auto_link_by_email TINYINT(1) NOT NULL DEFAULT 1,
    require_email_verified TINYINT(1) NOT NULL DEFAULT 1,
    otp_for_new_device TINYINT(1) NOT NULL DEFAULT 0,
    default_role_code VARCHAR(40) NOT NULL DEFAULT 'customer',
    link_locked_message VARCHAR(255) NULL,
    show_web TINYINT(1) NOT NULL DEFAULT 1,
    show_web_login TINYINT(1) NOT NULL DEFAULT 1,
    show_web_register TINYINT(1) NOT NULL DEFAULT 1,
    show_app TINYINT(1) NOT NULL DEFAULT 1,
    button_order TINYINT UNSIGNED NOT NULL DEFAULT 10,
    button_text_ar VARCHAR(80) NOT NULL DEFAULT 'المتابعة باستخدام Google',
    button_text_en VARCHAR(80) NOT NULL DEFAULT 'Continue with Google',
    web_client_id VARCHAR(255) NULL,
    android_client_id VARCHAR(255) NULL,
    ios_client_id VARCHAR(255) NULL,
    client_secret_ciphertext TEXT NULL,
    hosted_domain VARCHAR(190) NULL,
    allowed_redirect_uris TEXT NULL,
    application_package_name VARCHAR(190) NULL,
    android_sha1 VARCHAR(120) NULL,
    android_sha256 VARCHAR(120) NULL,
    last_test_at DATETIME NULL,
    last_test_status VARCHAR(20) NULL,
    last_test_message VARCHAR(500) NULL,
    updated_by BIGINT UNSIGNED NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT IGNORE INTO google_auth_settings (id) VALUES (1);

-- 3) الهويات الخارجية المرتبطة بحسابات المستخدمين ------------------------------
CREATE TABLE IF NOT EXISTS user_identities (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT UNSIGNED NOT NULL,
    provider VARCHAR(40) NOT NULL DEFAULT 'google',
    provider_sub VARCHAR(190) NOT NULL,
    email VARCHAR(190) NULL,
    email_verified TINYINT(1) NOT NULL DEFAULT 0,
    display_name VARCHAR(190) NULL,
    picture_url VARCHAR(500) NULL,
    locale VARCHAR(20) NULL,
    linked_via VARCHAR(20) NULL,
    last_login_at DATETIME NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY uniq_provider_sub (provider, provider_sub),
    UNIQUE KEY uniq_user_provider (user_id, provider),
    KEY idx_identities_email (email),
    CONSTRAINT fk_user_identities_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 4) سجل عمليات الدخول والربط بـ Google ----------------------------------------
CREATE TABLE IF NOT EXISTS google_login_logs (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT UNSIGNED NULL,
    provider VARCHAR(40) NOT NULL DEFAULT 'google',
    provider_sub VARCHAR(190) NULL,
    email VARCHAR(190) NULL,
    event VARCHAR(40) NOT NULL,
    outcome VARCHAR(20) NOT NULL,
    reason VARCHAR(190) NULL,
    ip_address VARCHAR(64) NULL,
    user_agent VARCHAR(255) NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    KEY idx_google_logs_user (user_id),
    KEY idx_google_logs_created (created_at),
    KEY idx_google_logs_event (event)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
