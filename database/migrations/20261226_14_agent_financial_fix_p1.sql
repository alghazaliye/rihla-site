-- =====================================================================
-- المرحلة 15 — إصلاح المشكلات المالية للوكلاء والحجوزات (P1)
-- المرجع: «مهمة إصلاح شاملة للمشكلات المالية في نظام الوكلاء والحجوزات» — رابعًا/خامسًا.
--
-- نطاق هذا الملف (P1 — قاعدة البيانات والمنطق المالي):
--   1) سكيما: حفظ العمولة الأصلية والنهائية والخصم الفعلي (RC-3).
--        - bookings.commission_original_amount        : العمولة الأصلية قبل الخصم.
--        - agent_commissions.original_amount          : العمولة الأصلية.
--        - agent_commissions.discount_amount          : الخصم الفعلي المطبّق.
--        - agent_commissions.entry_key (UNIQUE)        : مفتاح idempotency (RC-7).
--   2) إعادة كتابة sp_agent_wallet_charge (RC-7 + منع تكرار الخصم):
--        - upsert لسجل العمولة (ON DUPLICATE KEY) فلا يفشل على القيد الفريد.
--        - منع خصم الحجز من محفظة الوكيل مرتين (idempotency عبر entry_key + حراسة الوجود).
--        - قيد عمولة الوكيل النهائية (بعد الخصم) بدل الأصلية.
--   3) إعادة كتابة sp_booking_create لدعم خصم الوكيل (RC-3):
--        - معامل جديد p_discount_amount.
--        - العمولة النهائية = العمولة الأصلية - الخصم، ومستحق الشركة لا يتأثّر بالخصم.
--        - حفظ العمولة الأصلية والخصمية والخصم الفعلي في الحجز.
--
-- المبادئ:
--   - لا حذف لأي بيانات/حركات مالية قديمة (تُملأ الأعمدة الجديدة بالقيم الحالية عند الحاجة).
--   - لا تعديل على الحركات المالية المُرحّلة؛ تُتاح فقط حركات عكسية جديدة (يُنفّذ ذلك في الطبقة الأعلى/P2).
--   - CREATE OR REPLACE PROCEDURE (MariaDB) فلا يُفقد الإجراء القديم عند أي فشل.
--   - لا تُضاف START TRANSACTION (الإجراءات متداخلة تُستدعى من sp_booking_create/PHP مالك المعاملة).
--
-- النسخة الاحتياطية قبل التنفيذ (Rollback):
--   database/backups/backup_20261225_pre_p1.sql (كامل)
--   database/backups/routines_pre_p1_20261225.sql (الإجراءات/الدوال)
-- =====================================================================
SET NAMES utf8mb4;

-- ---------------------------------------------------------------------
-- 1) سكيما: العمولة الأصلية/النهائية/الخصم الفعلي
-- ---------------------------------------------------------------------
ALTER TABLE bookings
    ADD COLUMN IF NOT EXISTS commission_original_amount DECIMAL(14,2) NOT NULL DEFAULT 0.00 AFTER commission_amount;

-- تعبئة القيمة الأصلية للحجوزات القديمة من العمولة الحالية (بلا تغيير قيمها الأصلية).
UPDATE bookings
   SET commission_original_amount = commission_amount
 WHERE commission_original_amount = 0.00 AND commission_amount <> 0.00;

ALTER TABLE agent_commissions
    ADD COLUMN IF NOT EXISTS original_amount DECIMAL(14,2) NOT NULL DEFAULT 0.00 AFTER amount;

ALTER TABLE agent_commissions
    ADD COLUMN IF NOT EXISTS discount_amount DECIMAL(14,2) NOT NULL DEFAULT 0.00 AFTER original_amount;

ALTER TABLE agent_commissions
    ADD COLUMN IF NOT EXISTS entry_key VARCHAR(120) NULL AFTER status;

ALTER TABLE agent_commissions
    ADD UNIQUE KEY IF NOT EXISTS uq_agent_commissions_entry_key (entry_key);

UPDATE agent_commissions
   SET original_amount = amount
 WHERE original_amount = 0.00 AND amount <> 0.00;

UPDATE agent_commissions
   SET entry_key = CONCAT('commission_legacy:', id)
 WHERE entry_key IS NULL;

-- ---------------------------------------------------------------------
-- 2) إعادة كتابة sp_agent_wallet_charge (RC-7 + idempotency الخصم)
-- ---------------------------------------------------------------------
DELIMITER $$
CREATE OR REPLACE PROCEDURE `sp_agent_wallet_charge`(
    IN p_booking_id BIGINT UNSIGNED,
    IN p_actor_user_id BIGINT UNSIGNED,
    OUT p_error VARCHAR(500))
proc_main: BEGIN
    DECLARE v_booking_number VARCHAR(32);
    DECLARE v_agent_id BIGINT UNSIGNED;
    DECLARE v_company_id BIGINT UNSIGNED;
    DECLARE v_currency_id BIGINT UNSIGNED;
    DECLARE v_total DECIMAL(14,2);
    DECLARE v_commission DECIMAL(14,2);
    DECLARE v_commission_original DECIMAL(14,2);
    DECLARE v_discount DECIMAL(14,2);
    DECLARE v_commission_type VARCHAR(20);
    DECLARE v_commission_rate DECIMAL(12,4);
    DECLARE v_agent_user BIGINT UNSIGNED;
    DECLARE v_agent_status VARCHAR(20);
    DECLARE v_credit_enabled TINYINT DEFAULT 0;
    DECLARE v_block_min TINYINT DEFAULT 0;
    DECLARE v_wallet_id BIGINT UNSIGNED;
    DECLARE v_balance DECIMAL(14,2) DEFAULT 0;
    DECLARE v_credit_limit DECIMAL(14,2) DEFAULT 0;
    DECLARE v_used_debt DECIMAL(14,2) DEFAULT 0;
    DECLARE v_minimum DECIMAL(14,2) DEFAULT 0;
    DECLARE v_cash DECIMAL(14,2) DEFAULT 0;
    DECLARE v_credit_avail DECIMAL(14,2) DEFAULT 0;
    DECLARE v_blocked DECIMAL(14,2) DEFAULT 0;
    DECLARE v_available DECIMAL(14,2) DEFAULT 0;
    DECLARE v_from_balance DECIMAL(14,2) DEFAULT 0;
    DECLARE v_from_credit DECIMAL(14,2) DEFAULT 0;
    DECLARE v_new_balance DECIMAL(14,2) DEFAULT 0;
    DECLARE v_new_debt DECIMAL(14,2) DEFAULT 0;
    DECLARE v_comm_after DECIMAL(14,2) DEFAULT 0;
    DECLARE v_final_balance DECIMAL(14,2) DEFAULT 0;
    DECLARE v_wallet_found INT DEFAULT 0;
    DECLARE v_already_charged INT DEFAULT 0;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_wallet_found = 1;

    SET p_error = NULL;
    SELECT booking_number, agent_id, company_id, currency_id, total_amount, commission_amount,
           commission_original_amount, discount_amount,
           agent_commission_type, agent_commission_rate
      INTO v_booking_number, v_agent_id, v_company_id, v_currency_id, v_total, v_commission,
           v_commission_original, v_discount,
           v_commission_type, v_commission_rate
      FROM bookings WHERE id = p_booking_id;

    IF v_agent_id IS NULL THEN
        SET p_error = 'NO_AGENT|الحجز لا يتبع وكيلاً.';
        LEAVE proc_main;
    END IF;

    -- منع تكرار خصم الحجز من المحفظة (idempotency): لا تخصم إن سبق الخصم.
    SET v_already_charged = 0;
    SELECT COUNT(*) INTO v_already_charged
      FROM agent_wallet_transactions
     WHERE booking_id = p_booking_id
       AND transaction_type IN ('booking','credit_usage')
       AND reversal_of_transaction_id IS NULL;

    IF v_already_charged > 0 THEN
        -- الحجز خُصم مسبقًا: تأكّد فقط من وجود سجل العمولة المستحقة (upsert) ثم اخرج بنجاح.
        INSERT INTO agent_commissions
            (agent_id, booking_id, currency_id, commission_type, rate_value, amount,
             original_amount, discount_amount, status, entry_key)
        VALUES (v_agent_id, p_booking_id, v_currency_id,
                IFNULL(v_commission_type, 'percentage'), IFNULL(v_commission_rate, 0),
                IFNULL(v_commission, 0), IFNULL(NULLIF(v_commission_original, 0), v_commission),
                IFNULL(v_discount, 0), 'payable', CONCAT('commission:', p_booking_id))
        ON DUPLICATE KEY UPDATE
            currency_id = VALUES(currency_id), commission_type = VALUES(commission_type),
            rate_value = VALUES(rate_value), amount = VALUES(amount),
            original_amount = VALUES(original_amount), discount_amount = VALUES(discount_amount),
            entry_key = VALUES(entry_key);
        LEAVE proc_main;
    END IF;

    SET v_wallet_found = 0;
    SELECT a.user_id, a.status, a.credit_enabled, a.block_at_minimum_balance,
           w.id, w.balance, w.credit_limit, w.used_debt, w.minimum_balance
      INTO v_agent_user, v_agent_status, v_credit_enabled, v_block_min,
           v_wallet_id, v_balance, v_credit_limit, v_used_debt, v_minimum
      FROM agents a
      INNER JOIN agent_wallets w ON w.agent_id = a.id AND w.currency_id = v_currency_id
     WHERE a.id = v_agent_id;

    IF v_wallet_found = 1 OR v_agent_status IS NULL OR v_agent_status <> 'active' THEN
        SET p_error = 'AGENT_FINANCIALLY_BLOCKED|لا يمكن إتمام العملية المالية: حساب الوكيل غير نشط أو لا يوجد رصيد لهذه العملة.';
        LEAVE proc_main;
    END IF;

    SET v_cash = v_balance;
    SET v_credit_avail = IF(v_credit_enabled = 1, GREATEST(0, v_credit_limit - v_used_debt), 0);
    SET v_blocked = IF(v_block_min = 1, v_minimum, 0);
    SET v_available = GREATEST(0, v_cash - v_blocked) + v_credit_avail;

    IF v_credit_enabled <> 1 AND v_total > GREATEST(0, v_cash - v_blocked) + 0.0001 THEN
        SET p_error = 'CREDIT_DISABLED|لا يمكن استخدام الحد الائتماني لأن الشراء الآجل موقوف لهذا الوكيل.';
        LEAVE proc_main;
    END IF;
    IF v_total > v_available + 0.0001 THEN
        SET p_error = 'INSUFFICIENT_BALANCE|لا يمكن إتمام الحجز، الرصيد والحد الائتماني المتاحان غير كافيين.';
        LEAVE proc_main;
    END IF;

    SET v_from_balance = LEAST(GREATEST(0, v_cash - v_blocked), v_total);
    SET v_from_credit = v_total - v_from_balance;
    SET v_new_balance = v_cash - v_from_balance;
    SET v_new_debt = v_used_debt + v_from_credit;

    UPDATE agent_wallets
       SET balance = v_new_balance, used_debt = v_new_debt
     WHERE id = v_wallet_id;

    INSERT INTO agent_wallet_transactions
        (agent_wallet_id, booking_id, transaction_type, debit_amount, credit_amount,
         balance_before, balance_after, debt_before, debt_after, performed_by_user_id, reason,
         entry_key, reversal_of_transaction_id)
    VALUES (v_wallet_id, p_booking_id, IF(v_from_credit > 0, 'credit_usage', 'booking'), v_total, 0.00,
            v_cash, v_new_balance, v_used_debt, v_new_debt, p_actor_user_id,
            CONCAT('تأكيد الحجز ', v_booking_number), CONCAT('booking_charge:', p_booking_id), NULL);

    -- upsert لسجل العمولة: لا يفشل عند إعادة التأكيد (RC-7)، ويحفظ الأصلية/الخصم.
    INSERT INTO agent_commissions
        (agent_id, booking_id, currency_id, commission_type, rate_value, amount,
         original_amount, discount_amount, status, entry_key)
    VALUES (v_agent_id, p_booking_id, v_currency_id,
            IFNULL(v_commission_type, 'percentage'), IFNULL(v_commission_rate, 0),
            IFNULL(v_commission, 0), IFNULL(NULLIF(v_commission_original, 0), v_commission),
            IFNULL(v_discount, 0), 'payable', CONCAT('commission:', p_booking_id))
    ON DUPLICATE KEY UPDATE
        currency_id = VALUES(currency_id), commission_type = VALUES(commission_type),
        rate_value = VALUES(rate_value), amount = VALUES(amount),
        original_amount = VALUES(original_amount), discount_amount = VALUES(discount_amount),
        entry_key = VALUES(entry_key);

    -- إضافة العمولة النهائية (بعد الخصم) إلى محفظة الوكيل.
    IF v_commission IS NOT NULL AND v_commission > 0 THEN
        SET v_comm_after = ROUND(v_new_balance + v_commission, 2);
        UPDATE agent_wallets SET balance = v_comm_after WHERE id = v_wallet_id;
        INSERT INTO agent_wallet_transactions
            (agent_wallet_id, booking_id, transaction_type, debit_amount, credit_amount,
             balance_before, balance_after, debt_before, debt_after, performed_by_user_id, reason,
             entry_key, reversal_of_transaction_id)
        VALUES (v_wallet_id, p_booking_id, 'commission', 0.00, v_commission,
                v_new_balance, v_comm_after, v_new_debt, v_new_debt, p_actor_user_id,
                CONCAT('عمولة الوكيل عن الحجز ', v_booking_number), CONCAT('commission_credit:', p_booking_id), NULL);
    END IF;

    SET v_final_balance = IF(v_commission IS NOT NULL AND v_commission > 0, v_comm_after, v_new_balance);
    IF v_block_min = 1 AND v_final_balance < v_minimum THEN
        UPDATE agents SET status = 'financially_blocked'
         WHERE id = v_agent_id AND status = 'active';
    END IF;

    CALL sp_notify_user(v_agent_user, v_company_id, 'wallet_updated', 'تم تحديث الحساب المالي',
                        CONCAT('تم خصم قيمة الحجز رقم ', v_booking_number, ' من حسابك.'), 'booking', p_booking_id);
END $$
DELIMITER ;

-- ---------------------------------------------------------------------
-- 3) إعادة كتابة sp_booking_create لدعم خصم الوكيل (RC-3)
--    - معامل جديد: p_discount_amount (قبل معاملي OUT مباشرةً).
--    - الخصم يتحمّله الوكيل من عمولته، ولا يخفّض مستحقات الشركة.
-- ---------------------------------------------------------------------
DELIMITER $$
CREATE OR REPLACE PROCEDURE `sp_booking_create`(
    IN p_actor_user_id BIGINT UNSIGNED,
    IN p_trip_id BIGINT UNSIGNED,
    IN p_segment_id BIGINT UNSIGNED,
    IN p_seats_json LONGTEXT,
    IN p_passengers_json LONGTEXT,
    IN p_payment_channel VARCHAR(32),
    IN p_bank_id BIGINT UNSIGNED,
    IN p_reference_number VARCHAR(128),
    IN p_discount_amount DECIMAL(14,2),
    OUT p_booking_id BIGINT UNSIGNED,
    OUT p_error VARCHAR(500))
proc_main: BEGIN
    DECLARE v_seat_count INT DEFAULT 0;
    DECLARE v_pax_count INT DEFAULT 0;
    DECLARE v_i INT DEFAULT 0;
    DECLARE v_j INT DEFAULT 0;
    DECLARE v_notfound INT DEFAULT 0;

    DECLARE v_company_id BIGINT UNSIGNED;
    DECLARE v_bus_id BIGINT UNSIGNED;
    DECLARE v_currency_id BIGINT UNSIGNED;
    DECLARE v_origin_order SMALLINT;
    DECLARE v_dest_order SMALLINT;
    DECLARE v_segment_amount DECIMAL(14,2);
    DECLARE v_segment_company_amount DECIMAL(14,2);
    DECLARE v_trip_comm_type VARCHAR(20);
    DECLARE v_trip_comm_value DECIMAL(12,4);

    DECLARE v_actor_agent BIGINT UNSIGNED;
    DECLARE v_actor_customer BIGINT UNSIGNED;
    DECLARE v_actor_company BIGINT UNSIGNED;
    DECLARE v_agent_status VARCHAR(20);
    DECLARE v_agent_comm_type VARCHAR(20);
    DECLARE v_agent_comm_value DECIMAL(12,4);

    DECLARE v_channel VARCHAR(32);
    DECLARE v_payment_method VARCHAR(32);
    DECLARE v_bank_id BIGINT UNSIGNED DEFAULT NULL;
    DECLARE v_reference VARCHAR(128) DEFAULT NULL;
    DECLARE v_allow TINYINT DEFAULT 1;

    DECLARE v_subtotal DECIMAL(14,2);
    DECLARE v_tax_rate DECIMAL(9,4) DEFAULT NULL;
    DECLARE v_tax_amount DECIMAL(14,2) DEFAULT 0;
    DECLARE v_grand_total DECIMAL(14,2);
    DECLARE v_company_cost DECIMAL(14,2);
    DECLARE v_gross DECIMAL(14,2);
    DECLARE v_commission DECIMAL(14,2) DEFAULT 0;
    DECLARE v_commission_original DECIMAL(14,2) DEFAULT 0;
    DECLARE v_discount DECIMAL(14,2) DEFAULT 0;
    DECLARE v_commission_type VARCHAR(20) DEFAULT NULL;
    DECLARE v_commission_rate DECIMAL(12,4) DEFAULT 0;
    DECLARE v_company_payable DECIMAL(14,2);
    DECLARE v_platform_commission DECIMAL(14,2);
    DECLARE v_tax_snapshot LONGTEXT DEFAULT NULL;
    DECLARE v_vat_enabled TINYINT DEFAULT 0;
    DECLARE v_vat_rate DECIMAL(9,4) DEFAULT NULL;
    DECLARE v_tax_label VARCHAR(160);

    DECLARE v_booking_number VARCHAR(32);
    DECLARE v_held_until DATETIME;
    DECLARE v_hold_minutes INT DEFAULT 30;
    DECLARE v_source VARCHAR(20);
    DECLARE v_agent_id BIGINT UNSIGNED DEFAULT NULL;

    DECLARE v_seat_code VARCHAR(16);
    DECLARE v_seat_dup INT DEFAULT 0;
    DECLARE v_bus_seat_id BIGINT UNSIGNED;
    DECLARE v_conflict BIGINT UNSIGNED;

    DECLARE v_passenger_id BIGINT UNSIGNED;
    DECLARE v_booking_passenger_id BIGINT UNSIGNED;

    DECLARE v_full_name VARCHAR(220);
    DECLARE v_gender VARCHAR(10);
    DECLARE v_phone_code VARCHAR(10);
    DECLARE v_phone VARCHAR(32);
    DECLARE v_passport VARCHAR(64);
    DECLARE v_birth_date DATE;
    DECLARE v_birth_place VARCHAR(180);
    DECLARE v_issue_date DATE;
    DECLARE v_issue_place VARCHAR(180);
    DECLARE v_nationality BIGINT UNSIGNED;
    DECLARE v_visa_type BIGINT UNSIGNED;
    DECLARE v_visa_number VARCHAR(64);

    DECLARE v_payment_id BIGINT UNSIGNED;
    DECLARE v_auto_confirmed TINYINT DEFAULT 0;
    DECLARE v_wallet_error VARCHAR(500);
    DECLARE v_invoice_id BIGINT UNSIGNED;
    DECLARE v_invoice_error VARCHAR(500);
    DECLARE v_customer_name VARCHAR(180);

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_notfound = 1;

    SET p_error = NULL;
    SET p_booking_id = NULL;

    IF p_actor_user_id IS NULL OR p_actor_user_id < 1 THEN
        SET p_error = 'FORBIDDEN|جلسة غير صالحة.';
        LEAVE proc_main;
    END IF;
    IF fn_user_has_permission(p_actor_user_id, 'create_booking') <> 1
       AND fn_user_is_super_admin(p_actor_user_id) <> 1 THEN
        SET p_error = 'FORBIDDEN|لا تملك صلاحية إنشاء حجز.';
        LEAVE proc_main;
    END IF;

    SET v_seat_count = IFNULL(JSON_LENGTH(p_seats_json), 0);
    SET v_pax_count = IFNULL(JSON_LENGTH(p_passengers_json), 0);
    IF v_seat_count < 1 OR v_seat_count <> v_pax_count THEN
        SET p_error = 'VALIDATION_ERROR|يجب اختيار مقعد وإدخال بيانات كاملة لكل مسافر.';
        LEAVE proc_main;
    END IF;
    IF v_seat_count > 8 THEN
        SET p_error = 'VALIDATION_ERROR|الحد الأقصى لعدد المسافرين في الحجز الواحد هو 8.';
        LEAVE proc_main;
    END IF;

    SET v_notfound = 0;
    SELECT t.company_id, t.bus_id, tsp.currency_id, rs.origin_order, rs.destination_order,
           tsp.amount, tsp.company_amount, t.agent_commission_type, t.agent_commission_value
      INTO v_company_id, v_bus_id, v_currency_id, v_origin_order, v_dest_order,
           v_segment_amount, v_segment_company_amount, v_trip_comm_type, v_trip_comm_value
      FROM trips t
      INNER JOIN route_segments rs ON rs.id = p_segment_id AND rs.route_id = t.route_id AND rs.is_active = 1
      INNER JOIN trip_segment_prices tsp ON tsp.trip_id = t.id AND tsp.route_segment_id = rs.id
     WHERE t.id = p_trip_id AND t.status = 'open' AND t.departure_at > NOW()
     LIMIT 1;
    IF v_notfound = 1 OR v_company_id IS NULL THEN
        SET p_error = 'BOOKING_CLOSED|الرحلة أو المسار المطلوب غير متاح للحجز.';
        LEAVE proc_main;
    END IF;

    SET v_actor_agent = fn_user_agent_id(p_actor_user_id);
    SET v_actor_customer = fn_user_customer_id(p_actor_user_id);
    SET v_actor_company = fn_user_company_id(p_actor_user_id);

    IF v_actor_agent IS NOT NULL THEN
        SET v_notfound = 0;
        SELECT status, commission_type, commission_value
          INTO v_agent_status, v_agent_comm_type, v_agent_comm_value
          FROM agents WHERE id = v_actor_agent;
        IF v_notfound = 1 OR v_agent_status = 'financially_blocked' THEN
            SET p_error = 'AGENT_FINANCIALLY_BLOCKED|لا يمكن إنشاء حجز جديد لأن حساب الوكيل موقوف ماليًا.';
            LEAVE proc_main;
        END IF;
        IF v_agent_status <> 'active' THEN
            SET p_error = 'FORBIDDEN|حساب الوكيل غير نشط.';
            LEAVE proc_main;
        END IF;
        SET v_agent_id = v_actor_agent;
        IF v_actor_company IS NOT NULL AND v_actor_company <> v_company_id THEN
            SET p_error = 'FORBIDDEN|لا يمكن للوكيل إنشاء حجز لشركة أخرى.';
            LEAVE proc_main;
        END IF;
    END IF;

    SET v_channel = LOWER(TRIM(IFNULL(p_payment_channel, 'agent')));
    IF v_channel NOT IN ('agent','company','bank_transfer','gateway') THEN
        SET p_error = 'VALIDATION_ERROR|طريقة الدفع المختارة غير صالحة.';
        LEAVE proc_main;
    END IF;
    IF v_channel = 'gateway' THEN
        IF (SELECT COUNT(*) FROM payment_gateway_settings WHERE provider_code = 'moyasar' AND is_enabled = 1) < 1 THEN
            SET p_error = 'PAYMENT_METHOD_DISABLED|الدفع الإلكتروني غير مفعّل حاليًا.';
            LEAVE proc_main;
        END IF;
        SET v_payment_method = 'card';
        SET v_bank_id = NULL;
    ELSE
        SET v_allow = 1;
        IF v_channel = 'agent' THEN
            SET v_allow = (SELECT IFNULL(allow_agent_payment, 1) FROM trip_display_settings WHERE id = 1 LIMIT 1);
        ELSEIF v_channel = 'company' THEN
            SET v_allow = (SELECT IFNULL(allow_company_payment, 1) FROM trip_display_settings WHERE id = 1 LIMIT 1);
        ELSE
            SET v_allow = (SELECT IFNULL(allow_bank_transfer, 1) FROM trip_display_settings WHERE id = 1 LIMIT 1);
        END IF;
        IF IFNULL(v_allow, 1) <> 1 THEN
            SET p_error = 'PAYMENT_METHOD_DISABLED|طريقة الدفع المختارة غير متاحة حاليًا.';
            LEAVE proc_main;
        END IF;
        SET v_payment_method = IF(v_channel = 'bank_transfer', 'bank_transfer', 'cash');
    END IF;

    SET v_reference = NULLIF(TRIM(IFNULL(p_reference_number, '')), '');
    IF v_reference IS NOT NULL AND CHAR_LENGTH(v_reference) > 128 THEN
        SET p_error = 'VALIDATION_ERROR|رقم مرجع العملية طويل أكثر من اللازم.';
        LEAVE proc_main;
    END IF;

    IF v_channel = 'bank_transfer' THEN
        SET v_bank_id = p_bank_id;
        IF v_bank_id IS NULL OR v_bank_id < 1 THEN
            SET p_error = 'VALIDATION_ERROR|اختر الحساب البنكي للتحويل.';
            LEAVE proc_main;
        END IF;
        IF (SELECT COUNT(*) FROM banks WHERE id = v_bank_id AND is_active = 1) < 1 THEN
            SET p_error = 'BANK_NOT_AVAILABLE|الحساب البنكي المختار غير متاح.';
            LEAVE proc_main;
        END IF;
        IF (SELECT currency_id FROM banks WHERE id = v_bank_id) <> v_currency_id THEN
            SET p_error = 'BANK_CURRENCY_MISMATCH|عملة الحساب البنكي لا تطابق عملة سعر الرحلة.';
            LEAVE proc_main;
        END IF;
        IF v_reference IS NULL OR CHAR_LENGTH(v_reference) < 3 THEN
            SET p_error = 'VALIDATION_ERROR|رقم العملية مطلوب عند اختيار التحويل البنكي.';
            LEAVE proc_main;
        END IF;
    END IF;

    SET v_i = 0;
    WHILE v_i < v_seat_count DO
        SET v_seat_code = TRIM(JSON_UNQUOTE(JSON_EXTRACT(p_seats_json, CONCAT('$[', v_i, ']'))));
        IF v_seat_code IS NULL OR v_seat_code = '' OR CHAR_LENGTH(v_seat_code) > 16 THEN
            SET p_error = 'VALIDATION_ERROR|اختيار المقعد غير صالح.';
            LEAVE proc_main;
        END IF;
        SET v_seat_dup = 0;
        SET v_j = 0;
        WHILE v_j < v_seat_count DO
            IF TRIM(JSON_UNQUOTE(JSON_EXTRACT(p_seats_json, CONCAT('$[', v_j, ']')))) = v_seat_code THEN
                SET v_seat_dup = v_seat_dup + 1;
            END IF;
            SET v_j = v_j + 1;
        END WHILE;
        IF v_seat_dup > 1 THEN
            SET p_error = 'VALIDATION_ERROR|لا يمكن اختيار المقعد نفسه أكثر من مرة.';
            LEAVE proc_main;
        END IF;
        SET v_bus_seat_id = (SELECT bs.id FROM trip_seat_inventory inv
                                INNER JOIN bus_seats bs ON bs.id = inv.bus_seat_id
                              WHERE inv.trip_id = p_trip_id AND bs.bus_id = v_bus_id
                                AND bs.seat_code = v_seat_code AND bs.is_active = 1
                                AND inv.is_available = 1 LIMIT 1);
        IF v_bus_seat_id IS NULL THEN
            SET p_error = CONCAT('SEAT_NOT_AVAILABLE|المقعد ', v_seat_code, ' غير متاح.');
            LEAVE proc_main;
        END IF;
        SET v_conflict = (SELECT bks.id FROM booking_seats bks
                            INNER JOIN bookings b ON b.id = bks.booking_id
                            INNER JOIN booking_segments bsg ON bsg.booking_id = b.id
                           WHERE b.trip_id = p_trip_id AND bks.bus_seat_id = v_bus_seat_id
                             AND b.status IN ('pending','confirmed')
                             AND bsg.origin_stop_order < v_dest_order
                             AND bsg.destination_stop_order > v_origin_order
                           LIMIT 1);
        IF v_conflict IS NOT NULL THEN
            SET p_error = CONCAT('SEAT_CONFLICT|المقعد ', v_seat_code, ' محجوز في جزء متداخل من الرحلة.');
            LEAVE proc_main;
        END IF;
        SET v_i = v_i + 1;
    END WHILE;

    SET v_subtotal = ROUND(v_segment_amount * v_pax_count, 2);
    SET v_vat_enabled = 0;
    SET v_vat_rate = NULL;
    SET v_tax_label = NULL;
    IF (SELECT COUNT(*) FROM tax_settings WHERE id = 1) > 0 THEN
        SELECT vat_enabled, vat_rate, tax_label_ar INTO v_vat_enabled, v_vat_rate, v_tax_label
          FROM tax_settings WHERE id = 1;
    END IF;
    IF IFNULL(v_vat_enabled, 0) = 1 AND v_vat_rate IS NOT NULL AND v_vat_rate >= 0 AND v_vat_rate <= 100 THEN
        SET v_tax_amount = ROUND(v_subtotal * (v_vat_rate / 100), 2);
    ELSE
        SET v_vat_rate = NULL;
        SET v_tax_amount = 0.00;
    END IF;
    SET v_grand_total = ROUND(v_subtotal + v_tax_amount, 2);
    SET v_tax_snapshot = JSON_OBJECT(
        'enabled', IF(v_vat_rate IS NULL, 0, 1),
        'tax_rate', IF(v_vat_rate IS NULL, NULL, CAST(v_vat_rate AS CHAR)),
        'tax_label_ar', v_tax_label,
        'subtotal', CAST(v_subtotal AS CHAR),
        'tax_amount', CAST(v_tax_amount AS CHAR),
        'total', CAST(v_grand_total AS CHAR));

    SET v_company_cost = ROUND(v_segment_company_amount * v_pax_count, 2);
    SET v_gross = GREATEST(0, v_subtotal - v_company_cost);
    IF v_agent_id IS NOT NULL THEN
        IF v_trip_comm_type IS NOT NULL AND v_trip_comm_value IS NOT NULL THEN
            SET v_commission_type = v_trip_comm_type;
            SET v_commission_rate = v_trip_comm_value;
        ELSE
            SET v_commission_type = v_agent_comm_type;
            SET v_commission_rate = v_agent_comm_value;
        END IF;
        IF v_commission_type = 'percentage' THEN
            SET v_commission = LEAST(v_gross, ROUND(v_gross * (v_commission_rate / 100), 2));
        ELSE
            SET v_commission = LEAST(v_gross, GREATEST(0, v_commission_rate));
        END IF;
    ELSE
        SET v_commission = 0.00;
        SET v_commission_type = NULL;
        SET v_commission_rate = 0;
    END IF;

    -- خصم الوكيل: يتحمّله الوكيل من عمولته ولا يخفّض مستحقات الشركة.
    SET v_commission_original = v_commission;
    SET v_discount = ROUND(GREATEST(0, IFNULL(p_discount_amount, 0)), 2);
    IF v_discount > 0 THEN
        IF v_agent_id IS NULL THEN
            SET p_error = 'VALIDATION_ERROR|الخصم متاح لحجوزات الوكلاء فقط.';
            LEAVE proc_main;
        END IF;
        -- منع تجاوز الخصم للعمولة إلا بصلاحية إدارية (مدير النظام).
        IF v_discount > GREATEST(0, v_commission_original) + 0.0001
           AND fn_user_is_super_admin(p_actor_user_id) <> 1 THEN
            SET p_error = 'DISCOUNT_EXCEEDS_COMMISSION|لا يمكن أن يتجاوز خصم الوكيل عمولته.';
            LEAVE proc_main;
        END IF;
        SET v_grand_total = ROUND(v_grand_total - v_discount, 2);
    END IF;
    SET v_commission = GREATEST(0, ROUND(v_commission_original - v_discount, 2));
    SET v_company_payable = ROUND(v_company_cost, 2);
    -- منصة المنصة = إجمالي الربح - العمولة الأصلية (الخصم لا يزيد حصة المنصة).
    SET v_platform_commission = ROUND(v_gross - v_commission_original, 2);
    -- إعادة بناء لقطة الضريبة بالإجمالي بعد الخصم.
    SET v_tax_snapshot = JSON_OBJECT(
        'enabled', IF(v_vat_rate IS NULL, 0, 1),
        'tax_rate', IF(v_vat_rate IS NULL, NULL, CAST(v_vat_rate AS CHAR)),
        'tax_label_ar', v_tax_label,
        'subtotal', CAST(v_subtotal AS CHAR),
        'discount', CAST(v_discount AS CHAR),
        'tax_amount', CAST(v_tax_amount AS CHAR),
        'total', CAST(v_grand_total AS CHAR));

    SET v_hold_minutes = (SELECT COALESCE(hold_minutes, 30) FROM trip_display_settings WHERE id = 1 LIMIT 1);
    IF v_hold_minutes IS NULL OR v_hold_minutes < 1 THEN
        SET v_hold_minutes = 30;
    END IF;
    SET v_booking_number = fn_generate_reference('BK');
    SET v_held_until = DATE_ADD(NOW(), INTERVAL v_hold_minutes MINUTE);
    SET v_source = IF(v_agent_id IS NOT NULL, 'agent',
                      IF(fn_user_is_super_admin(p_actor_user_id) = 1, 'admin', 'website'));

    INSERT INTO bookings (booking_number, company_id, trip_id, customer_id, agent_id, created_by_user_id,
                          source, currency_id, subtotal_amount, discount_amount, total_amount, tax_amount, tax_rate, tax_snapshot_json,
                          commission_amount, commission_original_amount, agent_commission_type, agent_commission_rate,
                          company_cost_amount, company_payable_amount, platform_commission_amount, held_until)
    VALUES (v_booking_number, v_company_id, p_trip_id, v_actor_customer, v_agent_id, p_actor_user_id,
            v_source, v_currency_id, v_subtotal, v_discount, v_grand_total, v_tax_amount, v_vat_rate, v_tax_snapshot,
            v_commission, v_commission_original, v_commission_type, v_commission_rate,
            v_company_cost, v_company_payable, v_platform_commission, v_held_until);
    SET p_booking_id = LAST_INSERT_ID();

    INSERT INTO booking_segments (booking_id, route_segment_id, origin_stop_order, destination_stop_order,
                                  origin_name_ar, destination_name_ar, company_unit_amount, unit_amount)
    SELECT p_booking_id, p_segment_id, v_origin_order, v_dest_order,
           ost.name_ar, dst.name_ar, v_segment_company_amount, v_segment_amount
      FROM route_segments seg
      INNER JOIN route_stops o ON o.id = seg.origin_stop_id
      INNER JOIN route_stops d ON d.id = seg.destination_stop_id
      INNER JOIN stations ost ON ost.id = o.station_id
      INNER JOIN stations dst ON dst.id = d.station_id
     WHERE seg.id = p_segment_id;

    SET v_i = 0;
    WHILE v_i < v_pax_count DO
        SET v_full_name = NULLIF(TRIM(JSON_UNQUOTE(JSON_EXTRACT(p_passengers_json, CONCAT('$[', v_i, '].full_name_ar')))), '');
        SET v_gender = NULLIF(LOWER(TRIM(JSON_UNQUOTE(JSON_EXTRACT(p_passengers_json, CONCAT('$[', v_i, '].gender'))))), '');
        SET v_phone_code = NULLIF(TRIM(JSON_UNQUOTE(JSON_EXTRACT(p_passengers_json, CONCAT('$[', v_i, '].phone_country_code')))), '');
        SET v_phone = NULLIF(TRIM(JSON_UNQUOTE(JSON_EXTRACT(p_passengers_json, CONCAT('$[', v_i, '].phone')))), '');
        SET v_passport = UPPER(NULLIF(TRIM(JSON_UNQUOTE(JSON_EXTRACT(p_passengers_json, CONCAT('$[', v_i, '].passport_number')))), ''));
        SET v_birth_place = NULLIF(TRIM(JSON_UNQUOTE(JSON_EXTRACT(p_passengers_json, CONCAT('$[', v_i, '].birth_place')))), '');
        SET v_issue_place = NULLIF(TRIM(JSON_UNQUOTE(JSON_EXTRACT(p_passengers_json, CONCAT('$[', v_i, '].passport_issue_place')))), '');
        SET v_visa_number = NULLIF(TRIM(JSON_UNQUOTE(JSON_EXTRACT(p_passengers_json, CONCAT('$[', v_i, '].visa_number')))), '');
        SET v_birth_date = NULLIF(TRIM(JSON_UNQUOTE(JSON_EXTRACT(p_passengers_json, CONCAT('$[', v_i, '].birth_date')))), '');
        SET v_issue_date = NULLIF(TRIM(JSON_UNQUOTE(JSON_EXTRACT(p_passengers_json, CONCAT('$[', v_i, '].passport_issue_date')))), '');
        SET v_nationality = NULLIF(JSON_EXTRACT(p_passengers_json, CONCAT('$[', v_i, '].nationality_country_id')), NULL);
        SET v_visa_type = NULLIF(JSON_EXTRACT(p_passengers_json, CONCAT('$[', v_i, '].visa_type_id')), NULL);

        IF v_full_name IS NULL OR v_gender IS NULL OR v_gender NOT IN ('male','female') THEN
            SET p_error = 'VALIDATION_ERROR|أدخل اسم كل مسافر وجنسه (ذكر/أنثى) بشكل صحيح.';
            LEAVE proc_main;
        END IF;

        IF v_phone IS NULL OR v_passport IS NULL OR v_birth_date IS NULL OR v_issue_date IS NULL
           OR v_phone_code IS NULL THEN
            SET p_error = 'VALIDATION_ERROR|بيانات المسافر (الهاتف/الجواز/الميلاد/الإصدار) مطلوبة لكل مسافر.';
            LEAVE proc_main;
        END IF;

        INSERT INTO passengers (customer_id, full_name_ar, gender, phone_country_code, phone, passport_number,
                                birth_date, birth_place, passport_issue_date, passport_issue_place,
                                nationality_country_id, visa_type_id, visa_number)
        VALUES (v_actor_customer, v_full_name, v_gender, v_phone_code, v_phone, v_passport,
                v_birth_date, IFNULL(v_birth_place, ''), v_issue_date, IFNULL(v_issue_place, ''),
                v_nationality, v_visa_type, v_visa_number);
        SET v_passenger_id = LAST_INSERT_ID();

        INSERT INTO booking_passengers (booking_id, passenger_id) VALUES (p_booking_id, v_passenger_id);
        SET v_booking_passenger_id = LAST_INSERT_ID();

        SET v_seat_code = TRIM(JSON_UNQUOTE(JSON_EXTRACT(p_seats_json, CONCAT('$[', v_i, ']'))));
        SET v_bus_seat_id = (SELECT bs.id FROM trip_seat_inventory inv
                                INNER JOIN bus_seats bs ON bs.id = inv.bus_seat_id
                              WHERE inv.trip_id = p_trip_id AND bs.bus_id = v_bus_id
                                AND bs.seat_code = v_seat_code LIMIT 1);
        INSERT INTO booking_seats (booking_id, booking_passenger_id, bus_seat_id)
        VALUES (p_booking_id, v_booking_passenger_id, v_bus_seat_id);

        SET v_i = v_i + 1;
    END WHILE;

    INSERT INTO payments (booking_id, currency_id, amount, payment_method, payment_channel, bank_id, status, reference_number)
    VALUES (p_booking_id, v_currency_id, v_grand_total, v_payment_method, v_channel, v_bank_id, 'pending', v_reference);
    SET v_payment_id = LAST_INSERT_ID();

    IF v_agent_id IS NOT NULL AND v_channel = 'agent' THEN
        CALL sp_agent_wallet_charge(p_booking_id, p_actor_user_id, v_wallet_error);
        IF v_wallet_error IS NOT NULL THEN
            SET p_error = v_wallet_error;
            LEAVE proc_main;
        END IF;
        UPDATE payments SET status = 'completed', received_by_user_id = p_actor_user_id WHERE id = v_payment_id;
        CALL sp_invoice_issue_for_payment(v_payment_id, v_invoice_id, v_invoice_error);
        UPDATE bookings SET status = 'confirmed', payment_status = 'paid', confirmed_at = NOW() WHERE id = p_booking_id;
        CALL sp_booking_issue_tickets(p_booking_id, p_actor_user_id);
        SET v_auto_confirmed = 1;
    END IF;

    SET v_customer_name = IFNULL((SELECT full_name_ar FROM booking_passengers bp
                                     INNER JOIN passengers p ON p.id = bp.passenger_id
                                   WHERE bp.booking_id = p_booking_id ORDER BY bp.id LIMIT 1), 'عميل غير مسمى');

    CALL sp_notify_user(p_actor_user_id, v_company_id,
        IF(v_auto_confirmed = 1, 'booking_confirmed', 'booking_created'),
        IF(v_auto_confirmed = 1, 'تم تأكيد الحجز', 'تم إرسال طلب الحجز'),
        IF(v_auto_confirmed = 1,
           CONCAT('تم تأكيد الحجز رقم ', v_booking_number, ' للعميل ', v_customer_name, ' وخصمه من محفظة الوكيل، وصدرت التذاكر.'),
           CONCAT('تم إنشاء طلب الحجز رقم ', v_booking_number, ' للعميل ', v_customer_name, '، والحالة: قيد الانتظار.')),
        'booking', p_booking_id);

    CALL sp_notify_booking_managers(v_company_id,
        CONCAT('حجز جديد — ', v_customer_name),
        IF(v_auto_confirmed = 1,
           CONCAT('العميل: ', v_customer_name, ' · رقم الحجز: ', v_booking_number, ' · الحالة: مؤكد ومدفوع من محفظة الوكيل.'),
           CONCAT('العميل: ', v_customer_name, ' · رقم الحجز: ', v_booking_number, ' · الحالة: قيد الانتظار. افتح التفاصيل للمراجعة والتأكيد.')),
        p_booking_id, p_actor_user_id,
        IF(v_auto_confirmed = 1, 'booking_confirmed', 'booking_created'), 'booking');

    CALL sp_audit_log(p_actor_user_id, v_company_id,
        IF(v_auto_confirmed = 1, 'booking_confirmed', 'booking_created'),
        'booking', p_booking_id, NULL,
        JSON_OBJECT('status', IF(v_auto_confirmed = 1, 'confirmed', 'pending'),
                    'booking_number', v_booking_number, 'customer_name', v_customer_name,
                    'discount_amount', v_discount, 'commission_original', v_commission_original, 'commission_final', v_commission));
END $$
DELIMITER ;

-- ---------------------------------------------------------------------
-- تحقق
-- ---------------------------------------------------------------------
SELECT 'MIG15_P1_OK' AS result;
