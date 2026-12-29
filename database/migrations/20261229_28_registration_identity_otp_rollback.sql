-- =====================================================================
-- Rollback Migration 28: إعادة otp_challenges.purpose إلى القيم الأصلية
-- التاريخ: 2026-12-29
-- ---------------------------------------------------------------------
-- تنبيه: يجب ألا توجد سجلات بالقيمة 'registration_identity' قبل التراجع.
-- =====================================================================

ALTER TABLE otp_challenges
    MODIFY COLUMN purpose ENUM('registration','login','phone_change','email_change','password_reset','test') NOT NULL;
