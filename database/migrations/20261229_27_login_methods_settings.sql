-- =====================================================================
-- Migration 27: إعدادات طرق الدخول والتسجيل (login_settings)
-- التاريخ: 2026-12-29
-- قاعدة البيانات: rihla (MariaDB 10.4, المنفذ 3307)
-- ---------------------------------------------------------------------
-- المحتوى:
--   1) login_settings : جدول صف واحد (id=1) يحوي تفعيل طرق الدخول:
--        - email_login_enabled  : تفعيل الدخول عبر البريد الإلكتروني
--        - phone_login_enabled  : تفعيل الدخول عبر رقم الهاتف (مع كلمة المرور)
--        - google_login_enabled : تفعيل الدخول عبر Google (إضافة إلى إعدادات Google)
--        - default_method       : الطريقة الافتراضية/الأساسية (email|phone|google)
-- ---------------------------------------------------------------------
-- ملاحظات السلامة:
--   * إضافة بحتة (CREATE TABLE IF NOT EXISTS + INSERT IGNORE) ولا تمسّ أي جدول قائم.
--   * Rollback: database/migrations/20261229_27_login_methods_settings_rollback.sql
-- =====================================================================

CREATE TABLE IF NOT EXISTS login_settings (
    id TINYINT UNSIGNED NOT NULL PRIMARY KEY,
    email_login_enabled TINYINT(1) NOT NULL DEFAULT 1,
    phone_login_enabled TINYINT(1) NOT NULL DEFAULT 1,
    google_login_enabled TINYINT(1) NOT NULL DEFAULT 0,
    default_method VARCHAR(16) NOT NULL DEFAULT 'email',
    updated_by BIGINT UNSIGNED NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT IGNORE INTO login_settings (id) VALUES (1);
