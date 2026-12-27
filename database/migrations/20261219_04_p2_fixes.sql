-- =====================================================================
-- المرحلة 3 (P2) — إصلاحات متوسطة الأولوية
-- منصة رِحلة | MariaDB 10.4.28 | التاريخ: 2026-12-19
-- =====================================================================

-- ---------------------------------------------------------------------
-- 3.2a [P2/DB-21] تنظيف المراجع البنكية اليتيمة في payments قبل إضافة FK
-- الوضع: 3 مدفوعات (ids 2,4,7) مكتملة تشير إلى benوك (bank_id 2,3,4) غير موجودة.
-- القيم الأصلية للتتبع: payment 2→bank 2 (booking 36) · payment 4→bank 3 (booking 39)
--                        · payment 7→bank 4 (booking 42). (بيانات اختبار TEST-BANK_TRANSFER)
-- القرار: إبطال المرجع البنكي غير الصالح (NULL) لأنه لا يوجد بنك مطابق أصلاً.
-- ---------------------------------------------------------------------
UPDATE payments
   SET bank_id = NULL
 WHERE bank_id IS NOT NULL
   AND bank_id NOT IN (SELECT id FROM banks);

-- ---------------------------------------------------------------------
-- 3.2b [P2/DB-02] فهارس الأعمدة العشرة المفتقدة للفهرسة
-- ---------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS `idx_stations_company`             ON `stations` (`company_id`);
CREATE INDEX IF NOT EXISTS `idx_stations_agent`               ON `stations` (`agent_id`);
CREATE INDEX IF NOT EXISTS `idx_payments_bank`                ON `payments` (`bank_id`);
CREATE INDEX IF NOT EXISTS `idx_booking_requests_trip`        ON `booking_requests` (`trip_id`);
CREATE INDEX IF NOT EXISTS `idx_booking_requests_new_trip`    ON `booking_requests` (`new_trip_id`);
CREATE INDEX IF NOT EXISTS `idx_booking_requests_new_segment` ON `booking_requests` (`new_segment_id`);
CREATE INDEX IF NOT EXISTS `idx_passengers_nationality`       ON `passengers` (`nationality_country_id`);
CREATE INDEX IF NOT EXISTS `idx_passengers_visa_type`         ON `passengers` (`visa_type_id`);
CREATE INDEX IF NOT EXISTS `idx_pfd_depends_visa`             ON `passenger_field_definitions` (`depends_on_visa_type_id`);
CREATE INDEX IF NOT EXISTS `idx_aer_user`                     ON `android_app_error_reports` (`user_id`);

-- ---------------------------------------------------------------------
-- 3.2c [P2/DB-02] المفاتيح الأجنبية العشرة (ON DELETE SET NULL — الأعمدة كلها nullable)
-- ملاحظة: إعادة التشغيل ستُظهر خطأ "Duplicate foreign key" — وهو آمن ومقصود.
-- ---------------------------------------------------------------------
ALTER TABLE `stations` ADD CONSTRAINT `fk_stations_company`
    FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE SET NULL;
ALTER TABLE `stations` ADD CONSTRAINT `fk_stations_agent`
    FOREIGN KEY (`agent_id`) REFERENCES `agents` (`id`) ON DELETE SET NULL;
ALTER TABLE `payments` ADD CONSTRAINT `fk_payments_bank`
    FOREIGN KEY (`bank_id`) REFERENCES `banks` (`id`) ON DELETE SET NULL;
ALTER TABLE `booking_requests` ADD CONSTRAINT `fk_breq_trip`
    FOREIGN KEY (`trip_id`) REFERENCES `trips` (`id`) ON DELETE SET NULL;
ALTER TABLE `booking_requests` ADD CONSTRAINT `fk_breq_new_trip`
    FOREIGN KEY (`new_trip_id`) REFERENCES `trips` (`id`) ON DELETE SET NULL;
ALTER TABLE `booking_requests` ADD CONSTRAINT `fk_breq_new_segment`
    FOREIGN KEY (`new_segment_id`) REFERENCES `route_segments` (`id`) ON DELETE SET NULL;
ALTER TABLE `passengers` ADD CONSTRAINT `fk_passengers_nationality`
    FOREIGN KEY (`nationality_country_id`) REFERENCES `countries` (`id`) ON DELETE SET NULL;
ALTER TABLE `passengers` ADD CONSTRAINT `fk_passengers_visa_type`
    FOREIGN KEY (`visa_type_id`) REFERENCES `visa_types` (`id`) ON DELETE SET NULL;
ALTER TABLE `passenger_field_definitions` ADD CONSTRAINT `fk_pfd_depends_visa`
    FOREIGN KEY (`depends_on_visa_type_id`) REFERENCES `visa_types` (`id`) ON DELETE SET NULL;
ALTER TABLE `android_app_error_reports` ADD CONSTRAINT `fk_aer_user`
    FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL;

-- ---------------------------------------------------------------------
-- 3.1 [P2] android_app_home_elements — عناصر الصفحة الرئيسية الافتراضية
-- (يُدرج فقط إذا كان الجدول فارغاً، لتفادي التكرار عند إعادة التشغيل)
-- ---------------------------------------------------------------------
INSERT INTO `android_app_home_elements`
    (`element_type`, `title_ar`, `title_en`, `body_ar`, `body_en`, `is_visible`, `sort_order`)
SELECT * FROM (
            SELECT 'banner'     AS element_type, 'مرحباً بك في رِحلة' AS title_ar, 'Welcome to Rihla'      AS title_en, 'احجز تذكرتك الآن' AS body_ar, 'Book your ticket now' AS body_en, 1 AS is_visible, 1 AS sort_order
  UNION ALL SELECT 'quick_link', 'اتصل بنا',          'Contact Us', '', '', 1, 2
  UNION ALL SELECT 'quick_link', 'الأسئلة الشائعة',    'FAQ',        '', '', 1, 3
) AS seed
WHERE NOT EXISTS (SELECT 1 FROM `android_app_home_elements`);

-- ---------------------------------------------------------------------
-- 3.3 [P2/DB-04] توحيد cities.translations_json إلى نوع JSON
-- تم التحقق: كل الصفوف الـ15 قيمتها NULL ⇒ التحويل آمن بلا فقدان بيانات.
-- ---------------------------------------------------------------------
ALTER TABLE `cities` MODIFY COLUMN `translations_json` JSON NULL;

-- ---------------------------------------------------------------------
-- 3.4 [P2] audit_logs — حذف ناعم (Soft Delete) بدل الحذف النهائي
-- ---------------------------------------------------------------------
ALTER TABLE `audit_logs`
    ADD COLUMN IF NOT EXISTS `deleted_at` DATETIME NULL DEFAULT NULL,
    ADD COLUMN IF NOT EXISTS `deleted_by_user_id` BIGINT(20) UNSIGNED NULL DEFAULT NULL;

-- ---------------------------------------------------------------------
-- 3.5 [P2] otp_registration_payloads — إجراء تنظيف + جدولة ساعية
-- الحذف مقيّد بحمولات التحديات المنتهية/الفاشلة/المقفلة الأقدم من ساعة.
-- ملاحظة: بدل cron (غير متاح على Windows/XAMPP) نستخدم مجدول الأحداث
-- (Event Scheduler) — وهو نفس الأسلوب المستخدم أصلاً في إجراءي المنصة.
-- ---------------------------------------------------------------------
DROP PROCEDURE IF EXISTS `sp_otp_cleanup_payloads`;
DELIMITER $$
CREATE PROCEDURE `sp_otp_cleanup_payloads`()
BEGIN
    DELETE FROM otp_registration_payloads
     WHERE challenge_id IN (
            SELECT challenge_id FROM otp_challenges
             WHERE status IN ('expired','failed','locked')
               AND created_at < NOW() - INTERVAL 1 HOUR
     );
END$$
DELIMITER ;

DROP EVENT IF EXISTS `ev_otp_cleanup_payloads`;
DELIMITER $$
CREATE EVENT `ev_otp_cleanup_payloads`
ON SCHEDULE EVERY 1 HOUR
ON COMPLETION PRESERVE
ENABLE
DO CALL sp_otp_cleanup_payloads()$$
DELIMITER ;

-- ---------------------------------------------------------------------
-- 3.x [P3/DB-03] فهارس أعمدة التقارير الخارجية (أداء فقط) — مشمولة اختيارياً
-- ---------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS `idx_audit_logs_entity`        ON `audit_logs` (`entity_id`);
CREATE INDEX IF NOT EXISTS `idx_notifications_reference`  ON `notifications` (`reference_id`);
CREATE INDEX IF NOT EXISTS `idx_acc_tx_reference`         ON `account_transactions` (`reference_id`);
