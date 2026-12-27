-- =====================================================================
-- المرحلة 13 (P0 / التصميم A) — حراسة المعاملات للإجراءات المستقلة والمجدولة
-- المبدأ المعتمد: PHP هو مالك المعاملة للإجراءات المُستدعاة منه (Database::transaction)
--               لذا لا نضيف START TRANSACTION لتلك الإجراءات أو للمتداخلة،
--               ونضيف الحراسة فقط للإجراءات التي تُنفَّذ بلا معاملة قائمة:
--                 - المُجدولة بالأحداث: sp_run_expire_pending_bookings, sp_otp_cleanup_payloads
--                 - اليتيمة/اليدوية:  sp_legacy_settlement_apply,
--                                     sp_agent_wallet_settle,
--                                     sp_booking_update_passengers,
--                                     sp_company_finance_settings_update
-- المرجع: MIGRATION_LOG.md (المرحلة 9.2) + القاعدة الذهبية للمعاملات.
-- ملاحظة: لا تغيير في التوقيعات أو المنطق — إضافة حماية معاملات فقط.
--          يُستخدم CREATE OR REPLACE (MariaDB) فلا يُفقد الإجراء القديم عند أي فشل.
-- =====================================================================
SET NAMES utf8mb4;

-- ---------------------------------------------------------------------
-- 1) sp_otp_cleanup_payloads — منظّف مجدول (حدث ev_otp_cleanup_payloads)
-- ---------------------------------------------------------------------
DELIMITER $$
CREATE OR REPLACE PROCEDURE `sp_otp_cleanup_payloads`()
BEGIN
    START TRANSACTION;
    DELETE FROM otp_registration_payloads
     WHERE challenge_id IN (
            SELECT challenge_id FROM otp_challenges
             WHERE status IN ('expired','failed','locked')
               AND created_at < NOW() - INTERVAL 1 HOUR
     );
    COMMIT;
END$$
DELIMITER ;

-- ---------------------------------------------------------------------
-- 2) sp_run_expire_pending_bookings — نقطة دخول الحدث (ev_expire_pending_bookings)
--    تملك المعاملة لإغلاق الحجوزات المنتهية، وتستدعي sp_booking_expire_pending (متداخل).
-- ---------------------------------------------------------------------
DELIMITER $$
CREATE OR REPLACE PROCEDURE `sp_run_expire_pending_bookings`()
BEGIN
    DECLARE v_count INT DEFAULT 0;
    DECLARE v_error VARCHAR(500) DEFAULT NULL;

    START TRANSACTION;
    CALL sp_booking_expire_pending(v_count, v_error);
    COMMIT;
END$$
DELIMITER ;

-- ---------------------------------------------------------------------
-- 3) sp_company_finance_settings_update — إعدادات مالية للشركة (يتيمة/تُستدعى مستقلة)
-- ---------------------------------------------------------------------
DELIMITER $$
CREATE OR REPLACE PROCEDURE `sp_company_finance_settings_update`(
    IN p_actor_user_id BIGINT UNSIGNED,
    IN p_company_id BIGINT UNSIGNED,
    IN p_settlement_days INT,
    IN p_payment_due_days INT,
    IN p_credit_limit DECIMAL(14,2),
    IN p_allow_agent_credit TINYINT,
    IN p_notes VARCHAR(500),
    OUT p_error VARCHAR(500))
proc_main: BEGIN
    DECLARE v_actor_company BIGINT UNSIGNED;

    SET p_error = NULL;

    IF fn_user_is_super_admin(p_actor_user_id) <> 1
       AND fn_user_has_permission(p_actor_user_id, 'manage_payments') <> 1 THEN
        SET p_error = 'FORBIDDEN|لا تملك صلاحية تعديل الإعدادات المالية للشركة.';
        LEAVE proc_main;
    END IF;
    SET v_actor_company = fn_user_company_id(p_actor_user_id);
    IF fn_user_is_super_admin(p_actor_user_id) <> 1 AND IFNULL(v_actor_company, 0) <> p_company_id THEN
        SET p_error = 'FORBIDDEN|لا يمكن تعديل إعدادات شركة أخرى.';
        LEAVE proc_main;
    END IF;
    IF p_settlement_days IS NULL OR p_settlement_days < 1 OR p_settlement_days > 365
       OR p_payment_due_days IS NULL OR p_payment_due_days < 0 OR p_payment_due_days > 365
       OR p_credit_limit IS NULL OR p_credit_limit < 0 THEN
        SET p_error = 'VALIDATION_ERROR|تحقق من إعدادات التسوية والاستحقاق والائتمان.';
        LEAVE proc_main;
    END IF;
    IF (SELECT COUNT(*) FROM companies WHERE id = p_company_id) < 1 THEN
        SET p_error = 'NOT_FOUND|الشركة المطلوبة غير موجودة.';
        LEAVE proc_main;
    END IF;

    START TRANSACTION;
    INSERT INTO company_financial_settings
        (company_id, settlement_cycle_days, payment_due_days, credit_limit_amount, allow_agent_credit, notes_ar, updated_by_user_id)
    VALUES (p_company_id, p_settlement_days, p_payment_due_days, p_credit_limit, IFNULL(p_allow_agent_credit, 0),
            NULLIF(TRIM(IFNULL(p_notes, '')), ''), p_actor_user_id)
    ON DUPLICATE KEY UPDATE
        settlement_cycle_days = VALUES(settlement_cycle_days),
        payment_due_days = VALUES(payment_due_days),
        credit_limit_amount = VALUES(credit_limit_amount),
        allow_agent_credit = VALUES(allow_agent_credit),
        notes_ar = VALUES(notes_ar),
        updated_by_user_id = VALUES(updated_by_user_id);
    COMMIT;
END$$
DELIMITER ;

-- ---------------------------------------------------------------------
-- 4) sp_agent_wallet_settle — تسوية محفظة الوكيل (يتيمة/تُستدعى مستقلة)
--    التحقق كله قبل الكتابة، ثم معاملة حول (UPDATE + INSERT + إشعار).
-- ---------------------------------------------------------------------
DELIMITER $$
CREATE OR REPLACE PROCEDURE `sp_agent_wallet_settle`(
    IN p_booking_id BIGINT UNSIGNED,
    IN p_amount DECIMAL(14,2),
    IN p_direction VARCHAR(16),
    IN p_reason VARCHAR(500),
    IN p_actor_user_id BIGINT UNSIGNED,
    OUT p_applied TINYINT,
    OUT p_error VARCHAR(500))
proc_main: BEGIN
    DECLARE v_agent_id BIGINT UNSIGNED;
    DECLARE v_company_id BIGINT UNSIGNED;
    DECLARE v_currency_id BIGINT UNSIGNED;
    DECLARE v_agent_user BIGINT UNSIGNED;
    DECLARE v_credit_enabled TINYINT DEFAULT 0;
    DECLARE v_block_min TINYINT DEFAULT 0;
    DECLARE v_wallet_id BIGINT UNSIGNED;
    DECLARE v_cash DECIMAL(14,2) DEFAULT 0;
    DECLARE v_debt DECIMAL(14,2) DEFAULT 0;
    DECLARE v_credit_limit DECIMAL(14,2) DEFAULT 0;
    DECLARE v_minimum DECIMAL(14,2) DEFAULT 0;
    DECLARE v_to_debt DECIMAL(14,2) DEFAULT 0;
    DECLARE v_from_balance DECIMAL(14,2) DEFAULT 0;
    DECLARE v_from_credit DECIMAL(14,2) DEFAULT 0;
    DECLARE v_available DECIMAL(14,2) DEFAULT 0;
    DECLARE v_new_balance DECIMAL(14,2) DEFAULT 0;
    DECLARE v_new_debt DECIMAL(14,2) DEFAULT 0;
    DECLARE v_type VARCHAR(32);
    DECLARE v_debit DECIMAL(14,2) DEFAULT 0;
    DECLARE v_credit DECIMAL(14,2) DEFAULT 0;
    DECLARE v_wallet_found INT DEFAULT 0;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_wallet_found = 1;

    SET p_error = NULL;
    SET p_applied = 0;
    SET p_amount = ROUND(IFNULL(p_amount, 0), 2);
    IF p_amount <= 0 THEN
        LEAVE proc_main;
    END IF;

    SELECT agent_id, company_id, currency_id
      INTO v_agent_id, v_company_id, v_currency_id
      FROM bookings WHERE id = p_booking_id;
    IF v_agent_id IS NULL THEN
        LEAVE proc_main;
    END IF;

    SET v_wallet_found = 0;
    SELECT a.user_id, a.credit_enabled, a.block_at_minimum_balance,
           w.id, w.balance, w.used_debt, w.credit_limit, w.minimum_balance
      INTO v_agent_user, v_credit_enabled, v_block_min,
           v_wallet_id, v_cash, v_debt, v_credit_limit, v_minimum
      FROM agents a
      INNER JOIN agent_wallets w ON w.agent_id = a.id AND w.currency_id = v_currency_id
     WHERE a.id = v_agent_id;
    IF v_wallet_found = 1 THEN
        SET p_error = 'WALLET_NOT_FOUND|لا توجد محفظة لهذا الوكيل بعملة الحجز.';
        LEAVE proc_main;
    END IF;

    IF p_direction = 'credit' THEN
        SET v_to_debt = LEAST(v_debt, p_amount);
        SET v_new_balance = ROUND(v_cash + (p_amount - v_to_debt), 2);
        SET v_new_debt = ROUND(v_debt - v_to_debt, 2);
        SET v_type = 'refund';
        SET v_debit = 0.00;
        SET v_credit = p_amount;
    ELSE
        SET v_available = GREATEST(0, v_cash - IF(v_block_min = 1, v_minimum, 0))
                        + IF(v_credit_enabled = 1, GREATEST(0, v_credit_limit - v_debt), 0);
        IF p_amount > v_available + 0.0001 THEN
            SET p_error = 'INSUFFICIENT_BALANCE|لا يمكن إتمام التعديل، الرصيد والحد الائتماني المتاحان غير كافيين لسداد المبلغ الإضافي.';
            LEAVE proc_main;
        END IF;
        SET v_from_balance = LEAST(GREATEST(0, v_cash - IF(v_block_min = 1, v_minimum, 0)), p_amount);
        SET v_from_credit = ROUND(p_amount - v_from_balance, 2);
        SET v_new_balance = ROUND(v_cash - v_from_balance, 2);
        SET v_new_debt = ROUND(v_debt + v_from_credit, 2);
        SET v_type = IF(v_from_credit > 0, 'credit_usage', 'deduction');
        SET v_debit = p_amount;
        SET v_credit = 0.00;
    END IF;

    START TRANSACTION;
    UPDATE agent_wallets SET balance = v_new_balance, used_debt = v_new_debt WHERE id = v_wallet_id;
    INSERT INTO agent_wallet_transactions
        (agent_wallet_id, booking_id, transaction_type, debit_amount, credit_amount,
         balance_before, balance_after, debt_before, debt_after, performed_by_user_id, reason)
    VALUES (v_wallet_id, p_booking_id, v_type, v_debit, v_credit,
            v_cash, v_new_balance, v_debt, v_new_debt, p_actor_user_id, p_reason);

    CALL sp_notify_user(v_agent_user, v_company_id, 'wallet_updated', 'تحديث الحساب المالي', p_reason, 'booking', p_booking_id);
    SET p_applied = 1;
    COMMIT;
END$$
DELIMITER ;

-- ---------------------------------------------------------------------
-- 5) sp_booking_update_passengers — تحديث بيانات المسافرين (يتيمة/تُستدعى مستقلة)
--    المعاملة تبدأ قبل حلقة الكتابة، وتُلغى (ROLLBACK) عند أي خطأ تحقق داخل الحلقة.
-- ---------------------------------------------------------------------
DELIMITER $$
CREATE OR REPLACE PROCEDURE `sp_booking_update_passengers`(
    IN p_booking_id BIGINT UNSIGNED,
    IN p_actor_user_id BIGINT UNSIGNED,
    IN p_passengers_json LONGTEXT,
    OUT p_error VARCHAR(500))
proc_main: BEGIN
    DECLARE v_count INT DEFAULT 0;
    DECLARE v_i INT DEFAULT 0;
    DECLARE v_company BIGINT UNSIGNED;
    DECLARE v_trip BIGINT UNSIGNED;
    DECLARE v_bp_id BIGINT UNSIGNED;
    DECLARE v_passenger_id BIGINT UNSIGNED;
    DECLARE v_current_passport VARCHAR(64);
    DECLARE v_full_name VARCHAR(220);
    DECLARE v_gender VARCHAR(10);
    DECLARE v_phone_code VARCHAR(10);
    DECLARE v_phone VARCHAR(32);
    DECLARE v_passport VARCHAR(64);
    DECLARE v_birth_date DATE;
    DECLARE v_birth_place VARCHAR(180);
    DECLARE v_issue_date DATE;
    DECLARE v_issue_place VARCHAR(180);
    DECLARE v_duplicate BIGINT UNSIGNED;
    DECLARE v_found INT DEFAULT 0;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_found = 1;

    SET p_error = NULL;

    IF fn_user_is_super_admin(p_actor_user_id) <> 1 THEN
        SET p_error = 'FORBIDDEN|تعديل بيانات المسافرين متاح لمدير النظام فقط.';
        LEAVE proc_main;
    END IF;

    SET v_count = IFNULL(JSON_LENGTH(p_passengers_json), 0);
    IF v_count < 1 THEN
        SET p_error = 'VALIDATION_ERROR|لا توجد بيانات مسافرين للتحديث.';
        LEAVE proc_main;
    END IF;

    SET v_found = 0;
    SELECT company_id, trip_id INTO v_company, v_trip FROM bookings WHERE id = p_booking_id;
    IF v_found = 1 THEN
        SET p_error = 'NOT_FOUND|الحجز المطلوب غير موجود.';
        LEAVE proc_main;
    END IF;

    START TRANSACTION;
    SET v_i = 0;
    WHILE v_i < v_count DO
        SET v_bp_id = NULLIF(JSON_EXTRACT(p_passengers_json, CONCAT('$[', v_i, '].booking_passenger_id')), NULL);
        SET v_found = 0;
        SELECT bp.passenger_id, p.passport_number INTO v_passenger_id, v_current_passport
          FROM booking_passengers bp
          INNER JOIN passengers p ON p.id = bp.passenger_id
         WHERE bp.id = v_bp_id AND bp.booking_id = p_booking_id;
        IF v_found = 1 THEN
            SET p_error = 'NOT_FOUND|أحد المسافرين لا يتبع هذا الحجز.';
            ROLLBACK;
            LEAVE proc_main;
        END IF;

        SET v_full_name = NULLIF(TRIM(JSON_UNQUOTE(JSON_EXTRACT(p_passengers_json, CONCAT('$[', v_i, '].full_name_ar')))), '');
        SET v_gender = NULLIF(LOWER(TRIM(JSON_UNQUOTE(JSON_EXTRACT(p_passengers_json, CONCAT('$[', v_i, '].gender'))))), '');
        SET v_phone_code = NULLIF(TRIM(JSON_UNQUOTE(JSON_EXTRACT(p_passengers_json, CONCAT('$[', v_i, '].phone_country_code')))), '');
        SET v_phone = NULLIF(TRIM(JSON_UNQUOTE(JSON_EXTRACT(p_passengers_json, CONCAT('$[', v_i, '].phone')))), '');
        SET v_passport = UPPER(NULLIF(TRIM(JSON_UNQUOTE(JSON_EXTRACT(p_passengers_json, CONCAT('$[', v_i, '].passport_number')))), ''));
        SET v_birth_date = NULLIF(TRIM(JSON_UNQUOTE(JSON_EXTRACT(p_passengers_json, CONCAT('$[', v_i, '].birth_date')))), '');
        SET v_birth_place = NULLIF(TRIM(JSON_UNQUOTE(JSON_EXTRACT(p_passengers_json, CONCAT('$[', v_i, '].birth_place')))), '');
        SET v_issue_date = NULLIF(TRIM(JSON_UNQUOTE(JSON_EXTRACT(p_passengers_json, CONCAT('$[', v_i, '].passport_issue_date')))), '');
        SET v_issue_place = NULLIF(TRIM(JSON_UNQUOTE(JSON_EXTRACT(p_passengers_json, CONCAT('$[', v_i, '].passport_issue_place')))), '');

        IF v_full_name IS NULL OR v_gender IS NULL OR v_gender NOT IN ('male','female') THEN
            SET p_error = 'VALIDATION_ERROR|أدخل اسم كل مسافر وجنسه (ذكر/أنثى) بشكل صحيح.';
            ROLLBACK;
            LEAVE proc_main;
        END IF;
        IF v_phone IS NULL OR v_passport IS NULL THEN
            SET p_error = 'VALIDATION_ERROR|رقم الهاتف ورقم الجواز مطلوبان لكل مسافر.';
            ROLLBACK;
            LEAVE proc_main;
        END IF;

        IF v_passport <> UPPER(IFNULL(v_current_passport, '')) THEN
            SET v_duplicate = (SELECT bp2.id FROM booking_passengers bp2
                                 INNER JOIN passengers p2 ON p2.id = bp2.passenger_id
                                 INNER JOIN bookings b2 ON b2.id = bp2.booking_id
                                WHERE b2.trip_id = v_trip AND p2.passport_number = v_passport
                                  AND bp2.passenger_id <> v_passenger_id
                                  AND b2.status IN ('pending','confirmed') LIMIT 1);
            IF v_duplicate IS NOT NULL THEN
                SET p_error = 'DUPLICATE_PASSPORT|رقم الجواز مستخدم لمسافر آخر في هذه الرحلة.';
                ROLLBACK;
                LEAVE proc_main;
            END IF;
        END IF;

        UPDATE passengers
           SET full_name_ar = v_full_name, gender = v_gender,
               phone_country_code = v_phone_code, phone = v_phone,
               passport_number = v_passport, birth_date = v_birth_date, birth_place = v_birth_place,
               passport_issue_date = v_issue_date, passport_issue_place = v_issue_place
         WHERE id = v_passenger_id;

        SET v_i = v_i + 1;
    END WHILE;

    CALL sp_audit_log(p_actor_user_id, v_company, 'booking_passengers_updated', 'booking', p_booking_id, NULL,
                      JSON_OBJECT('count', v_count));
    COMMIT;
END$$
DELIMITER ;

-- ---------------------------------------------------------------------
-- 6) sp_legacy_settlement_apply — تسوية القيود التاريخية (تُنفَّذ يدوياً/مستقلة)
--    idempotent كما هو؛ تُضاف فقط حماية معاملات حول حلقة المعالجة.
-- ---------------------------------------------------------------------
DELIMITER $$
CREATE OR REPLACE PROCEDURE `sp_legacy_settlement_apply`()
proc_main: BEGIN
    DECLARE v_done TINYINT DEFAULT 0;
    DECLARE v_company BIGINT UNSIGNED;
    DECLARE v_currency BIGINT UNSIGNED;
    DECLARE v_diff DECIMAL(14,2);
    DECLARE v_account BIGINT UNSIGNED;
    DECLARE v_key VARCHAR(160);
    DECLARE v_exists INT DEFAULT 0;
    DECLARE v_debit DECIMAL(14,2);
    DECLARE v_credit DECIMAL(14,2);

    DECLARE cur CURSOR FOR
        SELECT a.company_id, a.currency_id,
               ROUND(SUM(tx.debit_amount - tx.credit_amount), 2) AS diff
          FROM account_transactions tx
          INNER JOIN accounts a ON a.id = tx.account_id
         GROUP BY a.company_id, a.currency_id
        HAVING ABS(ROUND(SUM(tx.debit_amount - tx.credit_amount), 2)) > 0.009;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    START TRANSACTION;
    OPEN cur;
    read_loop: LOOP
        FETCH cur INTO v_company, v_currency, v_diff;
        IF v_done = 1 THEN
            LEAVE read_loop;
        END IF;

        SET v_key = CONCAT('legacy_settlement:C', v_company, ':Y', v_currency);
        SET v_exists = (SELECT COUNT(*) FROM account_transactions WHERE entry_key = v_key);

        IF v_exists = 0 THEN
            SET v_account = fn_account_ensure(v_company, v_currency, 'suspense_clearing',
                                              'حساب تسوية معلّق (قيود تاريخية)', 'equity');

            SET v_credit = IF(v_diff > 0, v_diff, 0.00);
            SET v_debit  = IF(v_diff < 0, -v_diff, 0.00);

            INSERT INTO account_transactions
                (account_id, booking_id, transaction_type, entry_key, debit_amount, credit_amount,
                 is_reversal, reference_type, reference_id, note_ar, created_by_user_id)
            VALUES
                (v_account, NULL, 'legacy_opening_settlement', v_key, v_debit, v_credit,
                 0, 'legacy_settlement', NULL,
                 CONCAT('تسوية افتتاحية لقيود تاريخية أحادية الطرف (الفرق: ', v_diff, ')'), NULL);

            UPDATE accounts
               SET current_balance = current_balance + (v_debit - v_credit)
             WHERE id = v_account;
        END IF;
    END LOOP;
    CLOSE cur;
    COMMIT;
END$$
DELIMITER ;

SELECT 'MIG13_OK' AS migration_status;
