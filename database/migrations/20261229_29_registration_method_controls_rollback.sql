-- =====================================================================
-- Rollback for Migration 29: التراجع عن أعمدة فصل طرق التسجيل عن الدخول
-- التاريخ: 2026-12-29
-- ---------------------------------------------------------------------
-- يُعيد جدول login_settings إلى حالته بعد Migration 27 دون المساس بأي بيانات دخول.
-- =====================================================================

ALTER TABLE login_settings
    DROP COLUMN IF EXISTS phone_otp_enabled,
    DROP COLUMN IF EXISTS email_otp_enabled,
    DROP COLUMN IF EXISTS google_register_enabled,
    DROP COLUMN IF EXISTS phone_register_enabled,
    DROP COLUMN IF EXISTS email_register_enabled;
