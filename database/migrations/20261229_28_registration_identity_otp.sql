-- =====================================================================
-- Migration 28: غرض تحقق جديد registration_identity
-- التاريخ: 2026-12-29
-- قاعدة البيانات: rihla (MariaDB 10.4, المنفذ 3307)
-- ---------------------------------------------------------------------
-- المحتوى:
--   1) otp_challenges.purpose : إضافة القيمة 'registration_identity' إلى ENUM
--      لتمكين تدفق التسجيل بالتحقق أولًا (إثبات ملكية البريد/الهاتف) قبل جمع
--      بقية بيانات الحساب.
-- ---------------------------------------------------------------------
-- ملاحظات السلامة:
--   * القيم الجديدة مجموعة جزئية فوق القيم القائمة، فلا تتأثر أي سجلات قديمة.
--   * Rollback: database/migrations/20261229_28_registration_identity_otp_rollback.sql
-- =====================================================================

ALTER TABLE otp_challenges
    MODIFY COLUMN purpose ENUM('registration','registration_identity','login','phone_change','email_change','password_reset','test') NOT NULL;
