-- =====================================================================
-- Rollback للترحيل 26: إزالة أساس توحيد الهواتف وتسجيل الدخول بـ Google
-- ---------------------------------------------------------------------
-- تحذير: هذا التراجع يحذف الجداول والأعمدة التي أُضيفت في الترحيل 26 فقط.
--         لا يمسّ بيانات users.phone الأصلية ولا أي جدول قائم آخر.
--         يُنفّذ فقط عند الحاجة للتراجع الكامل قبل اعتماد الميزة.
-- =====================================================================

DROP TABLE IF EXISTS google_login_logs;
DROP TABLE IF EXISTS user_identities;
DROP TABLE IF EXISTS google_auth_settings;

ALTER TABLE users DROP INDEX IF EXISTS idx_users_phone_e164;
ALTER TABLE users DROP COLUMN IF EXISTS phone_e164;
