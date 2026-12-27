-- =====================================================================
-- المرحلة 14 — إصلاح المشكلات المالية للوكلاء (P0)
-- المرجع: «مهمة إصلاح شاملة للمشكلات المالية في نظام الوكلاء والحجوزات».
--
-- نطاق هذا الملف (P0 فقط):
--   1) بنية ربط الحركات العكسية على agent_wallet_transactions:
--        - reversal_of_transaction_id  : مرجع الحركة الأصلية التي تُعكس.
--        - entry_key (UNIQUE)          : مفتاح عمل idempotency لمنع تكرار الحركة.
--        - إضافة القيمة 'reversal' إلى transaction_type.
--   2) إصلاح توزيع قيمة الحجز على التذاكر في sp_booking_issue_tickets
--        بحيث يكون مجموع قيم التذاكر = إجمالي الحجز تمامًا (لا تكرار للإجمالي).
--
-- المبادئ:
--   - لا تغيير على التوقيعات ولا منطق العمل عدا ما هو مطلوب.
--   - لا تُضاف START TRANSACTION (الإجراء متداخل يُستدعى من sp_booking_create/PHP مالك المعاملة).
--   - CREATE OR REPLACE PROCEDURE (MariaDB) فلا يُفقد الإجراء القديم عند أي فشل.
--   - idempotent قدر الإمكان (ADD COLUMN IF NOT EXISTS / ADD INDEX IF NOT EXISTS + حراسة FK).
--
-- النسخة الاحتياطية قبل التنفيذ (Rollback):
--   database/backups/backup_20261225_pre_agent_financial_fix.sql (كامل)
--   database/backups/routines_pre_agent_financial_fix_20261225.sql (الإجراءات/الدوال)
-- =====================================================================
SET NAMES utf8mb4;

-- ---------------------------------------------------------------------
-- 1) توسيع transaction_type لدعم نوع «reversal» (حركة عكسية موثّقة)
-- ---------------------------------------------------------------------
ALTER TABLE agent_wallet_transactions
    MODIFY COLUMN transaction_type
    ENUM('top_up','deduction','booking','credit_usage','debt_payment','refund','settlement','commission','admin_adjustment','reversal')
    NOT NULL;

-- ---------------------------------------------------------------------
-- 2) عمود ربط الحركة العكسية بالحركة الأصلية
-- ---------------------------------------------------------------------
ALTER TABLE agent_wallet_transactions
    ADD COLUMN IF NOT EXISTS reversal_of_transaction_id BIGINT UNSIGNED NULL AFTER performed_by_user_id;

ALTER TABLE agent_wallet_transactions
    ADD INDEX IF NOT EXISTS idx_wallet_tx_reversal (reversal_of_transaction_id);

-- ---------------------------------------------------------------------
-- 3) مفتاح عمل idempotency (يسمح بتكرار NULL، ويمنع تكرار نفس المفتاح)
-- ---------------------------------------------------------------------
ALTER TABLE agent_wallet_transactions
    ADD COLUMN IF NOT EXISTS entry_key VARCHAR(120) NULL AFTER reversal_of_transaction_id;

ALTER TABLE agent_wallet_transactions
    ADD UNIQUE KEY IF NOT EXISTS uq_wallet_tx_entry_key (entry_key);

-- ---------------------------------------------------------------------
-- 4) مفتاح أجنبي ذاتي (FK) لربط العكسية بالأصلية — بحراسة idempotent
-- ---------------------------------------------------------------------
SET @fk_exists := (SELECT COUNT(*) FROM information_schema.TABLE_CONSTRAINTS
                    WHERE CONSTRAINT_SCHEMA = DATABASE()
                      AND TABLE_NAME = 'agent_wallet_transactions'
                      AND CONSTRAINT_NAME = 'fk_wallet_transactions_reversal');
SET @sql := IF(@fk_exists = 0,
    'ALTER TABLE agent_wallet_transactions ADD CONSTRAINT fk_wallet_transactions_reversal FOREIGN KEY (reversal_of_transaction_id) REFERENCES agent_wallet_transactions(id) ON DELETE SET NULL',
    'DO 0');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- ---------------------------------------------------------------------
-- 5) إصلاح sp_booking_issue_tickets: توزيع الإجمالي على التذاكر بلا تكرار
--    - share = ROUND(total / count, 2) لكل تذكرة.
--    - آخر تذكرة تستوعب فرق التقريب: total - الموزَّع حتى الآن.
--    - المجموع الناتج = إجمالي الحجز تمامًا.
-- ---------------------------------------------------------------------
DELIMITER $$
CREATE OR REPLACE PROCEDURE `sp_booking_issue_tickets`(
    IN p_booking_id BIGINT UNSIGNED,
    IN p_actor_user_id BIGINT UNSIGNED)
BEGIN
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_bp BIGINT UNSIGNED;
    DECLARE v_seat_id BIGINT UNSIGNED;
    DECLARE v_currency BIGINT UNSIGNED;
    DECLARE v_total DECIMAL(14,2) DEFAULT 0;
    DECLARE v_company BIGINT UNSIGNED;
    DECLARE v_booking_number VARCHAR(32);
    DECLARE v_owner BIGINT UNSIGNED;
    DECLARE v_count INT DEFAULT 0;
    DECLARE v_index INT DEFAULT 0;
    DECLARE v_share DECIMAL(14,2) DEFAULT 0;
    DECLARE v_distributed DECIMAL(14,2) DEFAULT 0;
    DECLARE v_ticket_amount DECIMAL(14,2) DEFAULT 0;
    DECLARE cur CURSOR FOR
        SELECT bp.id, bs.id
        FROM booking_passengers bp
        INNER JOIN booking_seats bs ON bs.booking_passenger_id = bp.id
        WHERE bp.booking_id = p_booking_id
        ORDER BY bp.id;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    SELECT currency_id, IFNULL(total_amount, 0), company_id, booking_number
      INTO v_currency, v_total, v_company, v_booking_number
      FROM bookings WHERE id = p_booking_id;

    SELECT COUNT(*)
      INTO v_count
      FROM booking_passengers bp
      INNER JOIN booking_seats bs ON bs.booking_passenger_id = bp.id
     WHERE bp.booking_id = p_booking_id;

    IF v_count > 0 THEN
        SET v_share = ROUND(v_total / v_count, 2);
    END IF;

    OPEN cur;
    ticket_loop: LOOP
        FETCH cur INTO v_bp, v_seat_id;
        IF v_done = 1 THEN
            LEAVE ticket_loop;
        END IF;
        SET v_index = v_index + 1;
        IF v_index = v_count THEN
            -- آخر تذكرة تستوعب فرق التقريب فيساوي المجموع الإجمالي تمامًا.
            SET v_ticket_amount = v_total - v_distributed;
        ELSE
            SET v_ticket_amount = v_share;
        END IF;
        SET v_distributed = v_distributed + v_ticket_amount;
        INSERT INTO tickets (ticket_number, booking_id, booking_passenger_id, booking_seat_id, currency_id, amount, qr_token)
        VALUES (fn_generate_reference('TK'), p_booking_id, v_bp, v_seat_id, v_currency, v_ticket_amount,
                SHA2(CONCAT(UUID(), RAND(), NOW(6)), 256));
    END LOOP;
    CLOSE cur;

    SET v_owner = (SELECT c.user_id FROM bookings b INNER JOIN customers c ON c.id = b.customer_id WHERE b.id = p_booking_id LIMIT 1);
    IF v_owner IS NULL THEN
        SET v_owner = (SELECT a.user_id FROM bookings b INNER JOIN agents a ON a.id = b.agent_id WHERE b.id = p_booking_id LIMIT 1);
    END IF;
    CALL sp_notify_user(v_owner, v_company, 'ticket_issued', 'تم إصدار التذاكر',
                        CONCAT('تم إصدار تذاكر الحجز رقم ', v_booking_number, ' وهي جاهزة للعرض.'), 'booking', p_booking_id);
END$$
DELIMITER ;

-- ---------------------------------------------------------------------
-- تحقق
-- ---------------------------------------------------------------------
SELECT 'MIG14_P0_OK' AS result;
