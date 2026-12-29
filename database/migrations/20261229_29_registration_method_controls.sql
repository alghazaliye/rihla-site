-- =====================================================================
-- Migration 29: فصل إعدادات طرق التسجيل عن طرق الدخول + تحكم OTP لكل طريقة
-- التاريخ: 2026-12-29
-- قاعدة البيانات: rihla (MariaDB 10.4, المنفذ 3307)
-- ---------------------------------------------------------------------
-- المحتوى (أعمدة إضافية فقط على login_settings صف واحد id=1):
--   - email_register_enabled  : تفعيل إنشاء حساب جديد بالبريد الإلكتروني (منفصل عن الدخول)
--   - phone_register_enabled  : تفعيل إنشاء حساب جديد برقم الهاتف (منفصل عن الدخول)
--   - google_register_enabled : تفعيل إنشاء حساب جديد عبر Google (منفصل عن الدخول)
--   - email_otp_enabled       : إلزام التحقق برمز OTP عند التسجيل بالبريد الإلكتروني
--   - phone_otp_enabled       : إلزام التحقق برمز OTP عند التسجيل برقم الهاتف
-- ---------------------------------------------------------------------
-- ملاحظات السلامة:
--   * إضافات فقط (ADD COLUMN IF NOT EXISTS) ولا تمسّ بيانات المستخدمين أو أي جدول قائم.
--   * عند الترقية، تُنسخ حالة التفعيل الحالية لطرق الدخول لضمان عدم تغيّر السلوك فجأة.
--   * Rollback: database/migrations/20261229_29_registration_method_controls_rollback.sql
-- =====================================================================

ALTER TABLE login_settings
    ADD COLUMN IF NOT EXISTS email_register_enabled TINYINT(1) NOT NULL DEFAULT 1 AFTER google_login_enabled,
    ADD COLUMN IF NOT EXISTS phone_register_enabled TINYINT(1) NOT NULL DEFAULT 1 AFTER email_register_enabled,
    ADD COLUMN IF NOT EXISTS google_register_enabled TINYINT(1) NOT NULL DEFAULT 0 AFTER phone_register_enabled,
    ADD COLUMN IF NOT EXISTS email_otp_enabled TINYINT(1) NOT NULL DEFAULT 1 AFTER google_register_enabled,
    ADD COLUMN IF NOT EXISTS phone_otp_enabled TINYINT(1) NOT NULL DEFAULT 1 AFTER email_otp_enabled;

-- مزامنة أولية آمنة للقيم الحالية عند الترقية (يمكن للأدمن لاحقًا فصلها بحرية من لوحة التحكم).
UPDATE login_settings
SET email_register_enabled = email_login_enabled,
    phone_register_enabled = phone_login_enabled,
    google_register_enabled = google_login_enabled
WHERE id = 1;
