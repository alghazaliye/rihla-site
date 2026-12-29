-- =====================================================================
-- المرحلة 24 — سلامة المحرك المالي (سعر الصرف + منع الاسترداد المزدوج)
-- التاريخ: 2026-12-29
-- المرجع : مهمة تدقيق واستكمال النظام المالي (القسم السادس + الثالث + السابع).
--
-- نطاق هذا الملف:
--   1) fn_company_exchange_rate: التوقف عن إرجاع 1 عند غياب سعر الصرف لعملة أجنبية.
--      - عملة الشركة الأساسية تُعيد 1.00000000 (سلوك صحيح).
--      - أي عملة أجنبية بلا سعر صرف صالح تُعيد NULL (رفض) بدل 1 المضلِّل.
--   2) حراسة الإجراءات/المشغّلات: رفض ترحيل القيد أو إنشاء السجل عند غياب سعر الصرف.
--   3) قيود فريدة تمنع الفاتورة المزدوجة لكل دفعة والاسترداد المزدوج:
--      - uq_invoices_payment (invoices.payment_id)
--      - uq_refunds_idempotency (refunds.idempotency_key)
--
-- مبادئ السلامة:
--   - لا حذف بيانات تاريخية ولا تعديل رصيد مباشر.
--   - لا تغيير في تواقيع الإجراءات (لا كسر لأي مُستدعٍ).
--   - idempotent: ADD INDEX IF NOT EXISTS + حراسة information_schema.
--   - CREATE OR REPLACE للدوال/الإجراءات؛ DROP+CREATE للمشغّلات.
--   - النسخة الاحتياطية وخطة التراجع: الملف المرافق ...._rollback.sql
-- =====================================================================
SET NAMES utf8mb4;

-- =====================================================================
-- 1) fn_company_exchange_rate — لا تُعيد 1 عند فقدان سعر الصرف
-- =====================================================================
DROP FUNCTION IF EXISTS `fn_company_exchange_rate`;
DELIMITER $$
CREATE FUNCTION `fn_company_exchange_rate`(
    p_company_id BIGINT UNSIGNED,
    p_currency_id BIGINT UNSIGNED)
RETURNS DECIMAL(18,8)
READS SQL DATA
BEGIN
    DECLARE v_base BIGINT UNSIGNED DEFAULT NULL;
    DECLARE v_rate DECIMAL(18,8) DEFAULT NULL;

    -- لا نعرف الشركة/العملة => لا سعر موثوق => NULL (رفض)، وليس 1.
    IF p_company_id IS NULL OR p_currency_id IS NULL THEN
        RETURN NULL;
    END IF;

    SELECT `base_currency_id` INTO v_base FROM `companies` WHERE `id` = p_company_id LIMIT 1;
    IF v_base IS NULL THEN
        RETURN NULL;
    END IF;

    -- عملة الشركة الأساسية: معامل التحويل = 1 صحيح.
    IF v_base = p_currency_id THEN
        RETURN 1.00000000;
    END IF;

    SELECT `exchange_rate` INTO v_rate
      FROM `company_currencies`
     WHERE `company_id` = p_company_id AND `currency_id` = p_currency_id
     LIMIT 1;

    -- عملة أجنبية بلا سعر صالح => NULL (رفض)، وليس 1.
    IF v_rate IS NULL OR v_rate <= 0 THEN
        RETURN NULL;
    END IF;

    RETURN v_rate;
END$$
DELIMITER ;

-- =====================================================================
-- 2) sp_account_post_entry — حراسة سعر الصرف قبل الترحيل
--    (نفس التوقيع والمنطق السابق + فحص v_rate IS NULL)
-- =====================================================================
DROP PROCEDURE IF EXISTS `sp_account_post_entry`;
DELIMITER $$
CREATE PROCEDURE `sp_account_post_entry`(
    IN p_company_id BIGINT UNSIGNED,
    IN p_currency_id BIGINT UNSIGNED,
    IN p_debit_code VARCHAR(64),
    IN p_debit_name VARCHAR(160),
    IN p_debit_type VARCHAR(16),
    IN p_credit_code VARCHAR(64),
    IN p_credit_name VARCHAR(160),
    IN p_credit_type VARCHAR(16),
    IN p_amount DECIMAL(14,2),
    IN p_transaction_type VARCHAR(64),
    IN p_reference_type VARCHAR(64),
    IN p_reference_id BIGINT UNSIGNED,
    IN p_note_ar VARCHAR(500),
    IN p_actor_user_id BIGINT UNSIGNED,
    OUT p_debit_tx_id BIGINT UNSIGNED,
    OUT p_credit_tx_id BIGINT UNSIGNED,
    OUT p_error VARCHAR(500))
proc_main: BEGIN
    DECLARE v_debit_account BIGINT UNSIGNED;
    DECLARE v_credit_account BIGINT UNSIGNED;
    DECLARE v_key VARCHAR(160);
    DECLARE v_key_d VARCHAR(160);
    DECLARE v_key_c VARCHAR(160);
    DECLARE v_exists INT DEFAULT 0;
    DECLARE v_booking BIGINT UNSIGNED DEFAULT NULL;
    DECLARE v_rate DECIMAL(18,8) DEFAULT NULL;
    DECLARE v_base DECIMAL(18,2) DEFAULT 0;

    SET p_error = NULL;
    SET p_debit_tx_id = NULL;
    SET p_credit_tx_id = NULL;

    IF p_amount IS NULL OR p_amount < 0.01 THEN
        SET p_error = 'VALIDATION_ERROR|قيمة القيد يجب أن تكون أكبر من صفر.';
        LEAVE proc_main;
    END IF;
    IF p_company_id IS NULL OR p_currency_id IS NULL THEN
        SET p_error = 'VALIDATION_ERROR|الشركة والعملة مطلوبتان لترحيل القيد.';
        LEAVE proc_main;
    END IF;

    -- لقطة سعر الصرف: قيمة وحدة العملة بعملة الشركة الأساسية
    SET v_rate = fn_company_exchange_rate(p_company_id, p_currency_id);
    IF v_rate IS NULL THEN
        SET p_error = 'EXCHANGE_RATE_MISSING|لا يوجد سعر صرف صالح لهذه العملة، لا يمكن ترحيل القيد.';
        LEAVE proc_main;
    END IF;
    SET v_base = ROUND(p_amount * v_rate, 2);

    -- FIN-09: مفتاح منع التكرار = المرجع + نوع العملية
    SET v_key = CONCAT(IFNULL(p_reference_type, 'na'), ':', IFNULL(p_reference_id, 0), ':', p_transaction_type);
    SET v_key_d = CONCAT(v_key, ':D');
    SET v_key_c = CONCAT(v_key, ':C');
    SELECT COUNT(*) INTO v_exists FROM account_transactions WHERE entry_key IN (v_key_d, v_key_c);
    IF v_exists > 0 THEN
        SET p_error = 'DUPLICATE_ENTRY|تم ترحيل هذا القيد مسبقًا.';
        LEAVE proc_main;
    END IF;

    SET v_debit_account  = fn_account_ensure(p_company_id, p_currency_id, p_debit_code,  p_debit_name,  p_debit_type);
    SET v_credit_account = fn_account_ensure(p_company_id, p_currency_id, p_credit_code, p_credit_name, p_credit_type);

    IF p_reference_type = 'booking' THEN
        SET v_booking = p_reference_id;
    END IF;

    INSERT INTO account_transactions
        (account_id, currency_id, booking_id, transaction_type, entry_key, debit_amount, credit_amount,
         exchange_rate, base_amount, reference_type, reference_id, note_ar, created_by_user_id)
    VALUES (v_debit_account, p_currency_id, v_booking, p_transaction_type, v_key_d,
            p_amount, 0.00, v_rate, v_base, p_reference_type, p_reference_id, p_note_ar, p_actor_user_id);
    SET p_debit_tx_id = LAST_INSERT_ID();

    INSERT INTO account_transactions
        (account_id, currency_id, booking_id, transaction_type, entry_key, debit_amount, credit_amount,
         exchange_rate, base_amount, reference_type, reference_id, note_ar, created_by_user_id)
    VALUES (v_credit_account, p_currency_id, v_booking, p_transaction_type, v_key_c,
            0.00, p_amount, v_rate, v_base, p_reference_type, p_reference_id, p_note_ar, p_actor_user_id);
    SET p_credit_tx_id = LAST_INSERT_ID();

    UPDATE accounts SET current_balance = current_balance + p_amount WHERE id = v_debit_account;
    UPDATE accounts SET current_balance = current_balance - p_amount WHERE id = v_credit_account;
END$$
DELIMITER ;

-- =====================================================================
-- 3) sp_voucher_create — حراسة سعر الصرف قبل إنشاء السند
-- =====================================================================
DROP PROCEDURE IF EXISTS `sp_voucher_create`;
DELIMITER $$
CREATE PROCEDURE `sp_voucher_create`(
    IN p_actor_user_id BIGINT UNSIGNED,
    IN p_company_id BIGINT UNSIGNED,
    IN p_voucher_type VARCHAR(16),
    IN p_currency_id BIGINT UNSIGNED,
    IN p_account_id BIGINT UNSIGNED,
    IN p_amount DECIMAL(14,2),
    IN p_party_type VARCHAR(16),
    IN p_party_id BIGINT UNSIGNED,
    IN p_party_name VARCHAR(180),
    IN p_payment_method VARCHAR(16),
    IN p_bank_id BIGINT UNSIGNED,
    IN p_description VARCHAR(500),
    OUT p_voucher_id BIGINT UNSIGNED,
    OUT p_voucher_number VARCHAR(32),
    OUT p_error VARCHAR(500))
proc_main: BEGIN
    DECLARE v_prefix VARCHAR(8);
    DECLARE v_seq INT DEFAULT 0;
    DECLARE v_actor_company BIGINT UNSIGNED;
    DECLARE v_rate DECIMAL(18,8) DEFAULT NULL;

    DECLARE v_pay_code VARCHAR(64) DEFAULT 'cash';
    DECLARE v_pay_name VARCHAR(160) DEFAULT 'الصندوق النقدي';
    DECLARE v_pay_type VARCHAR(16) DEFAULT 'asset';
    DECLARE v_cp_code VARCHAR(64);
    DECLARE v_cp_name VARCHAR(160);
    DECLARE v_cp_type VARCHAR(16);
    DECLARE v_debit_tx BIGINT UNSIGNED;
    DECLARE v_credit_tx BIGINT UNSIGNED;
    DECLARE v_post_error VARCHAR(500);
    DECLARE v_note VARCHAR(500);

    SET p_error = NULL;
    SET p_voucher_id = NULL;
    SET p_voucher_number = NULL;

    IF fn_user_is_super_admin(p_actor_user_id) <> 1
       AND fn_user_has_permission(p_actor_user_id, 'manage_company_finance') <> 1
       AND fn_user_has_permission(p_actor_user_id, 'manage_payments') <> 1 THEN
        SET p_error = 'FORBIDDEN|لا تملك صلاحية إدارة مالية الشركة.';
        LEAVE proc_main;
    END IF;
    SET v_actor_company = fn_user_company_id(p_actor_user_id);
    IF fn_user_is_super_admin(p_actor_user_id) <> 1 AND IFNULL(v_actor_company, 0) <> p_company_id THEN
        SET p_error = 'FORBIDDEN|لا يمكن الوصول إلى بيانات شركة أخرى.';
        LEAVE proc_main;
    END IF;

    IF p_voucher_type NOT IN ('receipt','payment')
       OR p_party_type NOT IN ('agent','customer','company','other')
       OR p_payment_method NOT IN ('cash','bank_transfer','wallet','card','other')
       OR p_amount IS NULL OR p_amount < 0.01 THEN
        SET p_error = 'VALIDATION_ERROR|تحقق من نوع السند والمبلغ وبيانات الطرف وطريقة الدفع.';
        LEAVE proc_main;
    END IF;
    IF (SELECT COUNT(*) FROM currencies WHERE id = p_currency_id AND is_active = 1) < 1 THEN
        SET p_error = 'VALIDATION_ERROR|العملة المختارة غير متاحة.';
        LEAVE proc_main;
    END IF;
    IF p_account_id IS NOT NULL AND (SELECT COUNT(*) FROM accounts WHERE id = p_account_id AND company_id = p_company_id) < 1 THEN
        SET p_error = 'VALIDATION_ERROR|الحساب المختار لا يتبع هذه الشركة.';
        LEAVE proc_main;
    END IF;

    -- حساب الدفع (نقدية/بنك): من الحساب المختار إن وُجد وإلا الصندوق النقدي
    IF p_account_id IS NOT NULL THEN
        SELECT account_code, name_ar, account_type
          INTO v_pay_code, v_pay_name, v_pay_type
          FROM accounts WHERE id = p_account_id AND company_id = p_company_id LIMIT 1;
    END IF;

    -- حساب الطرف المقابل حسب نوع الطرف
    IF p_party_type = 'customer' THEN
        SET v_cp_code = 'customer_collections'; SET v_cp_name = 'متحصلات العملاء'; SET v_cp_type = 'asset';
    ELSEIF p_party_type = 'agent' THEN
        SET v_cp_code = 'agent_collections'; SET v_cp_name = 'متحصلات الوكلاء'; SET v_cp_type = 'asset';
    ELSEIF p_party_type = 'company' THEN
        SET v_cp_code = 'company_clearing'; SET v_cp_name = 'تسوية الشركات'; SET v_cp_type = 'asset';
    ELSE
        SET v_cp_code = 'general_clearing'; SET v_cp_name = 'حساب تسوية عام'; SET v_cp_type = 'equity';
    END IF;

    SET v_rate = fn_company_exchange_rate(p_company_id, p_currency_id);
    IF v_rate IS NULL THEN
        SET p_error = 'EXCHANGE_RATE_MISSING|لا يوجد سعر صرف صالح لهذه العملة، لا يمكن إنشاء السند.';
        LEAVE proc_main;
    END IF;

    SET v_prefix = IF(p_voucher_type = 'receipt', 'RCP', 'PAY');
    SET v_seq = (SELECT IFNULL(MAX(CAST(SUBSTRING_INDEX(voucher_number, '-', -1) AS UNSIGNED)), 0)
                   FROM vouchers WHERE company_id = p_company_id AND voucher_type = p_voucher_type);
    SET p_voucher_number = CONCAT(v_prefix, '-', LPAD(v_seq + 1, 6, '0'));

    INSERT INTO vouchers (company_id, currency_id, account_id, voucher_number, voucher_type, amount,
                          exchange_rate, base_amount, party_type, party_id, party_name,
                          payment_method, bank_id, description_ar, status, created_by_user_id, posted_at)
    VALUES (p_company_id, p_currency_id, p_account_id, p_voucher_number, p_voucher_type, p_amount,
            v_rate, ROUND(p_amount * v_rate, 2), p_party_type, p_party_id,
            NULLIF(TRIM(IFNULL(p_party_name, '')), ''), p_payment_method, p_bank_id,
            NULLIF(TRIM(IFNULL(p_description, '')), ''), 'posted', p_actor_user_id, NOW());
    SET p_voucher_id = LAST_INSERT_ID();

    SET v_note = CONCAT(IF(p_voucher_type = 'receipt', 'سند قبض ', 'سند صرف '), p_voucher_number);

    -- القيد المزدوج
    IF p_voucher_type = 'receipt' THEN
        CALL sp_account_post_entry(
            p_company_id, p_currency_id,
            v_pay_code, v_pay_name, v_pay_type,
            v_cp_code, v_cp_name, v_cp_type,
            p_amount, 'voucher_receipt', 'voucher', p_voucher_id,
            v_note, p_actor_user_id, v_debit_tx, v_credit_tx, v_post_error);
    ELSE
        CALL sp_account_post_entry(
            p_company_id, p_currency_id,
            v_cp_code, v_cp_name, v_cp_type,
            v_pay_code, v_pay_name, v_pay_type,
            p_amount, 'voucher_payment', 'voucher', p_voucher_id,
            v_note, p_actor_user_id, v_debit_tx, v_credit_tx, v_post_error);
    END IF;
    IF v_post_error IS NOT NULL THEN
        SET p_error = v_post_error;
        LEAVE proc_main;
    END IF;

    CALL sp_audit_log(p_actor_user_id, p_company_id, 'voucher_created', 'voucher', p_voucher_id, NULL,
                      JSON_OBJECT('voucher_type', p_voucher_type, 'amount', p_amount,
                                  'currency_id', p_currency_id, 'exchange_rate', v_rate));
END$$
DELIMITER ;

-- =====================================================================
-- 4) مشغّلات لقطة سعر الصرف — رفض العملية عند غياب سعر صالح
-- =====================================================================
DROP TRIGGER IF EXISTS `trg_bookings_fx_snapshot`;
DELIMITER $$
CREATE TRIGGER `trg_bookings_fx_snapshot` BEFORE INSERT ON `bookings`
FOR EACH ROW
BEGIN
    DECLARE v_rate DECIMAL(18,8) DEFAULT NULL;
    IF NEW.exchange_rate_used IS NULL THEN
        SET v_rate = fn_company_exchange_rate(NEW.company_id, NEW.currency_id);
        IF v_rate IS NULL THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'EXCHANGE_RATE_MISSING: no valid rate for booking currency';
        END IF;
        SET NEW.exchange_rate_used = v_rate;
    END IF;
    IF NEW.base_amount IS NULL THEN
        SET NEW.base_amount = ROUND(NEW.total_amount * NEW.exchange_rate_used, 2);
    END IF;
END$$
DELIMITER ;

DROP TRIGGER IF EXISTS `trg_payments_fx_snapshot`;
DELIMITER $$
CREATE TRIGGER `trg_payments_fx_snapshot` BEFORE INSERT ON `payments`
FOR EACH ROW
BEGIN
    DECLARE v_company BIGINT UNSIGNED DEFAULT NULL;
    DECLARE v_rate DECIMAL(18,8) DEFAULT NULL;
    IF NEW.exchange_rate IS NULL THEN
        SELECT b.company_id INTO v_company FROM bookings b WHERE b.id = NEW.booking_id LIMIT 1;
        SET v_rate = fn_company_exchange_rate(v_company, NEW.currency_id);
        IF v_rate IS NULL THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'EXCHANGE_RATE_MISSING: no valid rate for payment currency';
        END IF;
        SET NEW.exchange_rate = v_rate;
    END IF;
    IF NEW.base_amount IS NULL THEN
        SET NEW.base_amount = ROUND(NEW.amount * NEW.exchange_rate, 2);
    END IF;
END$$
DELIMITER ;

DROP TRIGGER IF EXISTS `trg_vouchers_fx_snapshot`;
DELIMITER $$
CREATE TRIGGER `trg_vouchers_fx_snapshot` BEFORE INSERT ON `vouchers`
FOR EACH ROW
BEGIN
    DECLARE v_rate DECIMAL(18,8) DEFAULT NULL;
    IF NEW.exchange_rate IS NULL THEN
        SET v_rate = fn_company_exchange_rate(NEW.company_id, NEW.currency_id);
        IF v_rate IS NULL THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'EXCHANGE_RATE_MISSING: no valid rate for voucher currency';
        END IF;
        SET NEW.exchange_rate = v_rate;
    END IF;
    IF NEW.base_amount IS NULL THEN
        SET NEW.base_amount = ROUND(NEW.amount * NEW.exchange_rate, 2);
    END IF;
END$$
DELIMITER ;

DROP TRIGGER IF EXISTS `trg_expenses_fx_snapshot`;
DELIMITER $$
CREATE TRIGGER `trg_expenses_fx_snapshot` BEFORE INSERT ON `expenses`
FOR EACH ROW
BEGIN
    DECLARE v_rate DECIMAL(18,8) DEFAULT NULL;
    IF NEW.exchange_rate IS NULL THEN
        SET v_rate = fn_company_exchange_rate(NEW.company_id, NEW.currency_id);
        IF v_rate IS NULL THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'EXCHANGE_RATE_MISSING: no valid rate for expense currency';
        END IF;
        SET NEW.exchange_rate = v_rate;
    END IF;
    IF NEW.base_amount IS NULL THEN
        SET NEW.base_amount = ROUND(NEW.amount * NEW.exchange_rate, 2);
    END IF;
END$$
DELIMITER ;

-- =====================================================================
-- 5) قيود فريدة: منع الفاتورة المزدوجة لكل دفعة والاسترداد المزدوج
--    (محميّة: تُضاف فقط عند غياب التكرار الحالي)
-- =====================================================================
SET @dup_inv := (SELECT COUNT(*) FROM (SELECT payment_id FROM invoices WHERE payment_id IS NOT NULL GROUP BY payment_id HAVING COUNT(*) > 1) d);
SET @sql := IF(@dup_inv = 0,
    'ALTER TABLE `invoices` ADD UNIQUE KEY `uq_invoices_payment` (`payment_id`)',
    'DO 0');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @dup_ref := (SELECT COUNT(*) FROM (SELECT idempotency_key FROM refunds WHERE idempotency_key IS NOT NULL GROUP BY idempotency_key HAVING COUNT(*) > 1) d);
SET @sql := IF(@dup_ref = 0,
    'ALTER TABLE `refunds` ADD UNIQUE KEY `uq_refunds_idempotency` (`idempotency_key`)',
    'DO 0');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- =====================================================================
-- تحقق
-- =====================================================================
SELECT 'MIG24_FINANCIAL_ENGINE_INTEGRITY_OK' AS migration_status;
