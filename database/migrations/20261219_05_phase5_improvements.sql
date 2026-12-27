-- =====================================================================
--  منصة رِحلة — المرحلة 5: تحسينات الإجراءات (أسبوع 4)
--  ملف الهجرة: 20261219_05_phase5_improvements.sql
--  التاريخ   : 2026-12-19
--  المصدر    : نسخة الإجراءات قبل التعديل محفوظة في _routines_dump.sql
--  المرجع    : البرومبت التشغيلي — البنود 4.4 و 5.1 → 5.5 و 6.3
--
--  ملاحظة تصميمية (لماذا بعض الـ triggers في البرومبت لم تُطبَّق هنا):
--   • trg_wallet_before_update (بند 6.1): يفرض SIGNAL عند balance < -credit_limit
--     و يُعيد كتابة used_debt = GREATEST(0, -balance). هذا يكسر نموذج الائتمان
--     الحالي (الرصيد السالب مشروع، و used_debt يُدار صريحًا في إجراءات المحفظة)
--     كما يمنع أي تعديل على المحفظة 4 (balance=-20000, credit_limit=0).
--     لم يُطبَّق. التحقق من الرصيد مضمون داخل sp_agent_wallet_charge / sp_agent_wallet_settle.
--   • trg_account_tx_after_insert (بند 6.2): يُحدّث accounts.current_balance تلقائيًا
--     بينما هناك مسارات PHP تُحدّث نفس العمود يدويًا (BookingService:713,
--     CompanyFinanceService:315) → ازدواج حساب. لم يُطبَّق لتجنّب كسر الأرصدة.
-- =====================================================================

SET NAMES utf8mb4;

-- =====================================================================
-- 1) تعديلات المخطط المطلوبة
-- =====================================================================

-- 5.4 — عمود مدة تثبيت المقعد (بالدقائق) قابل للتخصيص من إعدادات عرض الرحلة
ALTER TABLE trip_display_settings
    ADD COLUMN IF NOT EXISTS hold_minutes INT NOT NULL DEFAULT 30;

-- 4.4 — دعم الحذف المنطقي (soft delete) للحجوزات
ALTER TABLE bookings
    ADD COLUMN IF NOT EXISTS deleted_at DATETIME NULL DEFAULT NULL,
    ADD COLUMN IF NOT EXISTS deleted_by_user_id BIGINT UNSIGNED NULL DEFAULT NULL;

-- توسيع enum الحالة بإضافة 'deleted' (لا نحذف قيمًا موجودة → آمن للكود الحالي)
ALTER TABLE bookings
    MODIFY COLUMN status ENUM('pending','confirmed','cancelled','rejected','completed','expired','deleted')
    NOT NULL DEFAULT 'pending';

-- فهرس مساعد لفلترة الحجوزات غير المحذوفة
CREATE INDEX IF NOT EXISTS idx_bookings_deleted ON bookings(deleted_at);

-- 5.3 — جدول تسلسلات مرجعية (يضمن توليد مرجع ذرّي آمن ضد التزامن)
CREATE TABLE IF NOT EXISTS reference_sequences (
    prefix     CHAR(2)         NOT NULL,
    next_value BIGINT UNSIGNED NOT NULL DEFAULT 0,
    PRIMARY KEY (prefix)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- بذر التسلسل بأعلى قيمة مستخدمة فعليًا لكل بادئة (حتى لا يُعاد استخدام مرجع موجود)
INSERT IGNORE INTO reference_sequences (prefix, next_value) VALUES ('BK', 0), ('TK', 0);

UPDATE reference_sequences
   SET next_value = GREATEST(next_value,
        (SELECT COALESCE(MAX(CAST(SUBSTRING_INDEX(booking_number, '-', -1) AS UNSIGNED)), 0)
           FROM bookings WHERE booking_number LIKE 'BK-%'))
 WHERE prefix = 'BK';

UPDATE reference_sequences
   SET next_value = GREATEST(next_value,
        (SELECT COALESCE(MAX(CAST(SUBSTRING_INDEX(ticket_number, '-', -1) AS UNSIGNED)), 0)
           FROM tickets WHERE ticket_number LIKE 'TK-%'))
 WHERE prefix = 'TK';

-- =====================================================================
-- 2) fn_generate_reference — إصلاح حالة التسابق (Race Condition) — بند 5.3
--    بدل الاعتماد على RAND() عشوائي (عرضة للتضارب)، نولّد رقمًا تسلسليًا
--    ذرّيًا من جدول التسلسلات ثم نتأكد من عدم استخدامه.
-- =====================================================================
DROP FUNCTION IF EXISTS `fn_generate_reference`;
DELIMITER $$
CREATE FUNCTION `fn_generate_reference`(p_prefix CHAR(2))
RETURNS VARCHAR(32) CHARSET utf8mb4 COLLATE utf8mb4_general_ci
MODIFIES SQL DATA
BEGIN
    DECLARE v_seq BIGINT UNSIGNED DEFAULT 0;
    DECLARE v_ref VARCHAR(32);
    DECLARE v_guard INT DEFAULT 0;

    WHILE v_guard < 50 DO
        SET v_guard = v_guard + 1;

        -- تخصيص رقم تسلسلي ذرّي: INSERT جديد ⇒ LAST_INSERT_ID(1)؛ موجود ⇒ زيادة ذرّية.
        INSERT INTO reference_sequences (prefix, next_value)
        VALUES (p_prefix, LAST_INSERT_ID(1))
        ON DUPLICATE KEY UPDATE next_value = LAST_INSERT_ID(next_value + 1);
        SET v_seq = LAST_INSERT_ID();

        SET v_ref = CONCAT(p_prefix, '-', YEAR(NOW()), '-', LPAD(v_seq, 6, '0'));
        IF NOT EXISTS (
            SELECT 1 FROM bookings WHERE booking_number = v_ref
            UNION ALL
            SELECT 1 FROM tickets WHERE ticket_number = v_ref
        ) THEN
            RETURN v_ref;
        END IF;
    END WHILE;

    -- احتياط نادر جدًا إن استنفدت المحاولات
    RETURN CONCAT(p_prefix, '-', YEAR(NOW()), '-', LPAD(FLOOR(1 + RAND() * 999999), 6, '0'));
END$$
DELIMITER ;

-- =====================================================================
-- 3) sp_agent_wallet_charge — تحديث حالة الوكيل عند تجاوز الحد الأدنى — بند 5.1
-- =====================================================================
DROP PROCEDURE IF EXISTS `sp_agent_wallet_charge`;
DELIMITER $$
CREATE PROCEDURE `sp_agent_wallet_charge`(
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
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_wallet_found = 1;

    SET p_error = NULL;
    SELECT booking_number, agent_id, company_id, currency_id, total_amount, commission_amount,
           agent_commission_type, agent_commission_rate
      INTO v_booking_number, v_agent_id, v_company_id, v_currency_id, v_total, v_commission,
           v_commission_type, v_commission_rate
      FROM bookings WHERE id = p_booking_id;

    IF v_agent_id IS NULL THEN
        SET p_error = 'NO_AGENT|الحجز لا يتبع وكيلاً.';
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
         balance_before, balance_after, debt_before, debt_after, performed_by_user_id, reason)
    VALUES (v_wallet_id, p_booking_id, IF(v_from_credit > 0, 'credit_usage', 'booking'), v_total, 0.00,
            v_cash, v_new_balance, v_used_debt, v_new_debt, p_actor_user_id,
            CONCAT('تأكيد الحجز ', v_booking_number));

    INSERT INTO agent_commissions
        (agent_id, booking_id, currency_id, commission_type, rate_value, amount, status)
    VALUES (v_agent_id, p_booking_id, v_currency_id,
            IFNULL(v_commission_type, 'percentage'), IFNULL(v_commission_rate, 0), IFNULL(v_commission, 0), 'payable');

    IF v_commission IS NOT NULL AND v_commission > 0 THEN
        SET v_comm_after = ROUND(v_new_balance + v_commission, 2);
        UPDATE agent_wallets SET balance = v_comm_after WHERE id = v_wallet_id;
        INSERT INTO agent_wallet_transactions
            (agent_wallet_id, booking_id, transaction_type, debit_amount, credit_amount,
             balance_before, balance_after, debt_before, debt_after, performed_by_user_id, reason)
        VALUES (v_wallet_id, p_booking_id, 'commission', 0.00, v_commission,
                v_new_balance, v_comm_after, v_new_debt, v_new_debt, p_actor_user_id,
                CONCAT('عمولة الوكيل عن الحجز ', v_booking_number));
    END IF;

    -- 5.1: حظر الوكيل ماليًا عند هبوط الرصيد دون الحد الأدنى (إن كان الحظر مُفعّلًا)
    SET v_final_balance = IF(v_commission IS NOT NULL AND v_commission > 0, v_comm_after, v_new_balance);
    IF v_block_min = 1 AND v_final_balance < v_minimum THEN
        UPDATE agents SET status = 'financially_blocked'
         WHERE id = v_agent_id AND status = 'active';
    END IF;

    CALL sp_notify_user(v_agent_user, v_company_id, 'wallet_updated', 'تم تحديث الحساب المالي',
                        CONCAT('تم خصم قيمة الحجز رقم ', v_booking_number, ' من حسابك.'), 'booking', p_booking_id);
END$$
DELIMITER ;

-- =====================================================================
-- 4) sp_agent_wallet_settle — إرجاع خطأ صريح عند عدم وجود محفظة — بند 5.2
-- =====================================================================
DROP PROCEDURE IF EXISTS `sp_agent_wallet_settle`;
DELIMITER $$
CREATE PROCEDURE `sp_agent_wallet_settle`(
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
        -- 5.2: كان يعود بصمت؛ الآن يُرجع خطأً صريحًا.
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

    UPDATE agent_wallets SET balance = v_new_balance, used_debt = v_new_debt WHERE id = v_wallet_id;
    INSERT INTO agent_wallet_transactions
        (agent_wallet_id, booking_id, transaction_type, debit_amount, credit_amount,
         balance_before, balance_after, debt_before, debt_after, performed_by_user_id, reason)
    VALUES (v_wallet_id, p_booking_id, v_type, v_debit, v_credit,
            v_cash, v_new_balance, v_debt, v_new_debt, p_actor_user_id, p_reason);

    CALL sp_notify_user(v_agent_user, v_company_id, 'wallet_updated', 'تحديث الحساب المالي', p_reason, 'booking', p_booking_id);
    SET p_applied = 1;
END$$
DELIMITER ;

-- =====================================================================
-- 5) sp_booking_create — hold_minutes قابل للتخصيص (5.4) + فحص gender صريح (5.5)
--    (باقي المنطق كما هو دون تغيير)
-- =====================================================================
DROP PROCEDURE IF EXISTS `sp_booking_create`;
DELIMITER $$
CREATE PROCEDURE `sp_booking_create`(
    IN p_actor_user_id BIGINT UNSIGNED,
    IN p_trip_id BIGINT UNSIGNED,
    IN p_segment_id BIGINT UNSIGNED,
    IN p_seats_json LONGTEXT,
    IN p_passengers_json LONGTEXT,
    IN p_payment_channel VARCHAR(32),
    IN p_bank_id BIGINT UNSIGNED,
    IN p_reference_number VARCHAR(128),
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
    SET v_company_payable = ROUND(v_company_cost, 2);
    SET v_platform_commission = ROUND(v_gross - v_commission, 2);

    -- 5.4: قراءة مدة التثبيت من الإعدادات بدل القيمة الثابتة (30 افتراضيًا)
    SET v_hold_minutes = (SELECT COALESCE(hold_minutes, 30) FROM trip_display_settings WHERE id = 1 LIMIT 1);
    IF v_hold_minutes IS NULL OR v_hold_minutes < 1 THEN
        SET v_hold_minutes = 30;
    END IF;
    SET v_booking_number = fn_generate_reference('BK');
    SET v_held_until = DATE_ADD(NOW(), INTERVAL v_hold_minutes MINUTE);
    SET v_source = IF(v_agent_id IS NOT NULL, 'agent',
                      IF(fn_user_is_super_admin(p_actor_user_id) = 1, 'admin', 'website'));

    INSERT INTO bookings (booking_number, company_id, trip_id, customer_id, agent_id, created_by_user_id,
                          source, currency_id, subtotal_amount, total_amount, tax_amount, tax_rate, tax_snapshot_json,
                          commission_amount, agent_commission_type, agent_commission_rate,
                          company_cost_amount, company_payable_amount, platform_commission_amount, held_until)
    VALUES (v_booking_number, v_company_id, p_trip_id, v_actor_customer, v_agent_id, p_actor_user_id,
            v_source, v_currency_id, v_subtotal, v_grand_total, v_tax_amount, v_vat_rate, v_tax_snapshot,
            v_commission, v_commission_type, v_commission_rate,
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

        -- 5.5: فحص صريح لـ NULL (كان NULL يُفلت لأن NULL NOT IN (...) يُقيّم NULL وليس TRUE)
        IF v_full_name IS NULL OR v_gender IS NULL OR v_gender NOT IN ('male','female') THEN
            SET p_error = 'VALIDATION_ERROR|أدخل اسم كل مسافر وجنسه (ذكر/أنثى) بشكل صحيح.';
            LEAVE proc_main;
        END IF;
        IF v_phone IS NULL OR v_passport IS NULL OR v_birth_date IS NULL OR v_issue_date IS NULL
           OR v_birth_place IS NULL OR v_issue_place IS NULL OR v_phone_code IS NULL THEN
            SET p_error = 'VALIDATION_ERROR|بيانات المسافر (الهاتف/الجواز/الميلاد/الإصدار) مطلوبة لكل مسافر.';
            LEAVE proc_main;
        END IF;

        INSERT INTO passengers (customer_id, full_name_ar, gender, phone_country_code, phone, passport_number,
                                birth_date, birth_place, passport_issue_date, passport_issue_place,
                                nationality_country_id, visa_type_id, visa_number)
        VALUES (v_actor_customer, v_full_name, v_gender, v_phone_code, v_phone, v_passport,
                v_birth_date, v_birth_place, v_issue_date, v_issue_place,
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
                    'booking_number', v_booking_number, 'customer_name', v_customer_name));
END$$
DELIMITER ;

-- =====================================================================
-- 6) sp_booking_update_passengers — فحص gender صريح (5.5) — تعديل مطابق
-- =====================================================================
DROP PROCEDURE IF EXISTS `sp_booking_update_passengers`;
DELIMITER $$
CREATE PROCEDURE `sp_booking_update_passengers`(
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

        -- 5.5: فحص صريح لـ NULL
        IF v_full_name IS NULL OR v_gender IS NULL OR v_gender NOT IN ('male','female') THEN
            SET p_error = 'VALIDATION_ERROR|أدخل اسم كل مسافر وجنسه (ذكر/أنثى) بشكل صحيح.';
            LEAVE proc_main;
        END IF;
        IF v_phone IS NULL OR v_passport IS NULL THEN
            SET p_error = 'VALIDATION_ERROR|رقم الهاتف ورقم الجواز مطلوبان لكل مسافر.';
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
END$$
DELIMITER ;

-- =====================================================================
-- 7) sp_booking_delete — الحذف المنطقي (Soft Delete) بدل الحذف النهائي — بند 4.4
--    • لا تُحذف أي سجلات مرتبطة (تذاكر/مقاعد/دفعات/مسافرون تُبقى).
--    • يُعكس أثر الحجز على محفظة الوكيل بحركة عكسية (refund) بدل حذف الحركات.
--    • تُبطَل التذاكر (void) ويُوسم الحجز status='deleted' مع deleted_at.
--    ملاحظة: لا يتحكم الإجراء في المعاملة (يتركها للمستدعي) — مطابق لباقي الإجراءات.
-- =====================================================================
DROP PROCEDURE IF EXISTS `sp_booking_delete`;
DELIMITER $$
CREATE PROCEDURE `sp_booking_delete`(
    IN p_booking_id BIGINT UNSIGNED,
    IN p_actor_user_id BIGINT UNSIGNED,
    OUT p_error VARCHAR(500))
proc_main: BEGIN
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_wallet_id BIGINT UNSIGNED;
    DECLARE v_balance DECIMAL(14,2);
    DECLARE v_used_debt DECIMAL(14,2);
    DECLARE v_delta_balance DECIMAL(16,2);
    DECLARE v_delta_debt DECIMAL(16,2);
    DECLARE v_new_balance DECIMAL(14,2);
    DECLARE v_new_debt DECIMAL(14,2);
    DECLARE v_rev DECIMAL(16,2);
    DECLARE v_debit DECIMAL(14,2);
    DECLARE v_credit DECIMAL(14,2);
    DECLARE v_company BIGINT UNSIGNED;
    DECLARE v_booking_number VARCHAR(32);
    DECLARE v_status VARCHAR(20);
    DECLARE v_total DECIMAL(14,2);
    DECLARE v_agent BIGINT UNSIGNED;
    DECLARE cur_wallets CURSOR FOR
        SELECT DISTINCT agent_wallet_id FROM agent_wallet_transactions WHERE booking_id = p_booking_id;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    SET p_error = NULL;

    IF fn_user_is_super_admin(p_actor_user_id) <> 1 THEN
        SET p_error = 'FORBIDDEN|حذف الحجوزات متاح لمدير النظام فقط.';
        LEAVE proc_main;
    END IF;

    SET v_done = 0;
    SELECT company_id, booking_number, status, total_amount, agent_id
      INTO v_company, v_booking_number, v_status, v_total, v_agent
      FROM bookings WHERE id = p_booking_id;
    IF v_done = 1 THEN
        SET p_error = 'NOT_FOUND|الحجز المطلوب غير موجود.';
        LEAVE proc_main;
    END IF;
    IF v_status = 'deleted' THEN
        SET p_error = 'ALREADY_DELETED|تم حذف الحجز مسبقًا.';
        LEAVE proc_main;
    END IF;
    SET v_done = 0;

    -- عكس أثر الحجز على محافظ الوكلاء بحركة عكسية (بدون حذف الحركات الأصلية)
    OPEN cur_wallets;
    wallet_loop: LOOP
        FETCH cur_wallets INTO v_wallet_id;
        IF v_done = 1 THEN
            LEAVE wallet_loop;
        END IF;
        SELECT balance, used_debt INTO v_balance, v_used_debt
          FROM agent_wallets WHERE id = v_wallet_id;
        IF v_balance IS NOT NULL THEN
            SET v_delta_balance = (SELECT IFNULL(SUM(balance_after - balance_before), 0)
                                     FROM agent_wallet_transactions
                                    WHERE agent_wallet_id = v_wallet_id AND booking_id = p_booking_id);
            SET v_delta_debt = (SELECT IFNULL(SUM(debt_after - debt_before), 0)
                                  FROM agent_wallet_transactions
                                 WHERE agent_wallet_id = v_wallet_id AND booking_id = p_booking_id);
            SET v_new_balance = ROUND(v_balance - v_delta_balance, 2);
            SET v_new_debt = GREATEST(0, ROUND(v_used_debt - v_delta_debt, 2));
            SET v_rev = ROUND(-v_delta_balance, 2);
            IF v_rev > 0 THEN
                SET v_credit = v_rev;  SET v_debit = 0.00;
            ELSEIF v_rev < 0 THEN
                SET v_debit = -v_rev;  SET v_credit = 0.00;
            ELSE
                SET v_debit = 0.00;    SET v_credit = 0.00;
            END IF;
            IF v_rev <> 0 THEN
                INSERT INTO agent_wallet_transactions
                    (agent_wallet_id, booking_id, transaction_type, debit_amount, credit_amount,
                     balance_before, balance_after, debt_before, debt_after, performed_by_user_id, reason)
                VALUES (v_wallet_id, p_booking_id, 'refund', v_debit, v_credit,
                        v_balance, v_new_balance, v_used_debt, v_new_debt, p_actor_user_id,
                        CONCAT('عكس حركة الحجز ', v_booking_number));
            END IF;
            UPDATE agent_wallets
               SET balance = v_new_balance, used_debt = v_new_debt
             WHERE id = v_wallet_id;
        END IF;
    END LOOP;
    CLOSE cur_wallets;

    -- إبطال التذاكر (soft) بدل حذفها
    UPDATE tickets SET status = 'void' WHERE booking_id = p_booking_id AND status <> 'void';

    -- وسم الحجز كمحذوف منطقيًا (لا حذف لأي سجل مرتبط)
    UPDATE bookings
       SET status = 'deleted',
           deleted_at = NOW(),
           deleted_by_user_id = p_actor_user_id
     WHERE id = p_booking_id;

    CALL sp_audit_log(p_actor_user_id, v_company, 'booking_deleted', 'booking', p_booking_id,
                      JSON_OBJECT('booking_number', v_booking_number, 'status', v_status,
                                  'total_amount', v_total, 'agent_id', v_agent),
                      JSON_OBJECT('status', 'deleted'));
END$$
DELIMITER ;

-- =====================================================================
-- 8) trg_agent_block_after_wallet_update — حظر الوكيل تلقائيًا — بند 6.3
--    (نسخة معدّلة: block_at_minimum_balance على جدول agents لا agent_wallets،
--     والشرط مطابق للبرومبت: balance < minimum_balance AND balance < -credit_limit)
-- =====================================================================
DROP TRIGGER IF EXISTS `trg_agent_block_after_wallet_update`;
DELIMITER $$
CREATE TRIGGER `trg_agent_block_after_wallet_update`
AFTER UPDATE ON `agent_wallets`
FOR EACH ROW
BEGIN
    IF NEW.balance < NEW.minimum_balance AND NEW.balance < -NEW.credit_limit THEN
        UPDATE agents SET status = 'financially_blocked'
         WHERE id = NEW.agent_id
           AND block_at_minimum_balance = 1
           AND status = 'active';
    END IF;
END$$
DELIMITER ;
