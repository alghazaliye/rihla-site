-- =====================================================================
-- المرحلة 10 — تعدد العملات (YER/SAR) + لقطة سعر الصرف + إكمال القيد المزدوج
-- ---------------------------------------------------------------------
-- الهدف:
--   1) دعم تشغيل المنصة بعملتين (الريال اليمني YER والريال السعودي SAR).
--   2) حفظ «لقطة» سعر الصرف التاريخية عند كل عملية مالية (booking/payment/
--      voucher/expense/account_transaction) حتى لا تتغيّر التقارير التاريخية.
--   3) إكمال القيد المزدوج للمسارين المتبقّيين: استلام دفعات الحجوزات، والسندات.
--
-- المرجع: docs/system-audit/ACCOUNTING_FINANCIAL_AUDIT.md (FIN-01, FIN-06, FIN-08, FIN-13)
-- قواعد: لا حذف بيانات، لا كسر للإجراءات القائمة (التواقيع لم تتغيّر)، idempotent.
-- الدولة الأساسية لكل شركة = companies.base_currency_id.
-- مصدر سعر الصرف = company_currencies.exchange_rate (سعر الشركة).
-- =====================================================================
SET NAMES utf8mb4;

-- =====================================================================
-- 1) تعديلات المخطط (idempotent) — أعمدة العملة وسعر الصرف واللقطة بالأساس
-- =====================================================================
-- bookings: سعر الصرف المستخدم محفوظ مسبقًا كـ exchange_rate_used؛ نضيف مبلغ الأساس
ALTER TABLE `bookings` ADD COLUMN IF NOT EXISTS `base_amount` DECIMAL(18,2) NULL AFTER `exchange_rate_used`;

-- payments: لقطة سعر الصرف + مبلغ الأساس
ALTER TABLE `payments` ADD COLUMN IF NOT EXISTS `exchange_rate` DECIMAL(18,8) NULL AFTER `currency_id`;
ALTER TABLE `payments` ADD COLUMN IF NOT EXISTS `base_amount` DECIMAL(18,2) NULL AFTER `exchange_rate`;

-- account_transactions: عملة القيد + سعر الصرف + مبلغ الأساس
ALTER TABLE `account_transactions` ADD COLUMN IF NOT EXISTS `currency_id` BIGINT UNSIGNED NULL AFTER `account_id`;
ALTER TABLE `account_transactions` ADD COLUMN IF NOT EXISTS `exchange_rate` DECIMAL(18,8) NULL AFTER `currency_id`;
ALTER TABLE `account_transactions` ADD COLUMN IF NOT EXISTS `base_amount` DECIMAL(18,2) NULL AFTER `exchange_rate`;

-- vouchers: لقطة سعر الصرف + مبلغ الأساس
ALTER TABLE `vouchers` ADD COLUMN IF NOT EXISTS `exchange_rate` DECIMAL(18,8) NULL AFTER `amount`;
ALTER TABLE `vouchers` ADD COLUMN IF NOT EXISTS `base_amount` DECIMAL(18,2) NULL AFTER `exchange_rate`;

-- expenses: لقطة سعر الصرف + مبلغ الأساس
ALTER TABLE `expenses` ADD COLUMN IF NOT EXISTS `exchange_rate` DECIMAL(18,8) NULL AFTER `amount`;
ALTER TABLE `expenses` ADD COLUMN IF NOT EXISTS `base_amount` DECIMAL(18,2) NULL AFTER `exchange_rate`;

-- فهارس مساعدة للتقارير حسب العملة
ALTER TABLE `account_transactions` ADD INDEX IF NOT EXISTS `idx_acc_tx_currency` (`currency_id`);

-- =====================================================================
-- 2) قيد فريد (شركة, عملة) على company_currencies لتوحيد ضبط العملات
-- =====================================================================
SET @idx_exists := (SELECT COUNT(*) FROM information_schema.STATISTICS
                     WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'company_currencies'
                       AND INDEX_NAME = 'uq_company_currency');
SET @sql := IF(@idx_exists = 0,
    'ALTER TABLE `company_currencies` ADD UNIQUE KEY `uq_company_currency` (`company_id`,`currency_id`)',
    'DO 0');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- =====================================================================
-- 3) بذر company_currencies: تفعيل عملة الأساس الافتراضية لكل شركة (سعر = 1)
--    (لا يمسّ أي صف قائم — يضيف الناقص فقط)
-- =====================================================================
INSERT INTO `company_currencies` (`company_id`, `currency_id`, `is_active`, `is_default`, `exchange_rate`, `updated_at`)
SELECT co.`id`, co.`base_currency_id`, 1, 1, 1.00000000, NOW()
  FROM `companies` co
 WHERE co.`base_currency_id` IS NOT NULL
   AND NOT EXISTS (
        SELECT 1 FROM `company_currencies` cc
         WHERE cc.`company_id` = co.`id` AND cc.`currency_id` = co.`base_currency_id`);

-- =====================================================================
-- 4) fn_company_exchange_rate — سعر صرف عملة مقابل عملة الشركة الأساسية
--    تُعيد 1 عند تساوي العملة مع الأساس أو عند غياب سعر معرّف (سلوك آمن).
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

    IF p_company_id IS NULL OR p_currency_id IS NULL THEN
        RETURN 1.00000000;
    END IF;

    SELECT `base_currency_id` INTO v_base FROM `companies` WHERE `id` = p_company_id LIMIT 1;
    IF v_base IS NULL OR v_base = p_currency_id THEN
        RETURN 1.00000000;
    END IF;

    SELECT `exchange_rate` INTO v_rate
      FROM `company_currencies`
     WHERE `company_id` = p_company_id AND `currency_id` = p_currency_id
     LIMIT 1;

    IF v_rate IS NULL OR v_rate <= 0 THEN
        RETURN 1.00000000;
    END IF;

    RETURN v_rate;
END$$
DELIMITER ;

-- =====================================================================
-- 5) sp_account_post_entry — إضافة لقطة العملة/سعر الصرف/مبلغ الأساس
--    (نفس التوقيع تمامًا — لا كسر لأي مُستدعٍ)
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
    DECLARE v_rate DECIMAL(18,8) DEFAULT 1;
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
-- 6) sp_account_record_booking_payment — تحويل استلام دفعة الحجز إلى قيد مزدوج
--    مدين: متحصلات العملاء (asset) — دائن: إيرادات الخدمة (income)
--    الفجوة FIN-01 (المسار المتبقّي). نفس التوقيع تمامًا.
-- =====================================================================
DROP PROCEDURE IF EXISTS `sp_account_record_booking_payment`;
DELIMITER $$
CREATE PROCEDURE `sp_account_record_booking_payment`(
    IN p_booking_id BIGINT UNSIGNED,
    IN p_payment_id BIGINT UNSIGNED,
    IN p_actor_user_id BIGINT UNSIGNED)
proc_main: BEGIN
    DECLARE v_company BIGINT UNSIGNED DEFAULT NULL;
    DECLARE v_currency BIGINT UNSIGNED DEFAULT NULL;
    DECLARE v_booking_number VARCHAR(32) DEFAULT NULL;
    DECLARE v_amount DECIMAL(14,2) DEFAULT NULL;
    DECLARE v_debit_tx BIGINT UNSIGNED;
    DECLARE v_credit_tx BIGINT UNSIGNED;
    DECLARE v_post_error VARCHAR(500);

    SET v_company := NULL; SET v_currency := NULL; SET v_booking_number := NULL;
    SET v_amount := NULL;

    SELECT company_id, currency_id, booking_number INTO v_company, v_currency, v_booking_number
      FROM bookings WHERE id = p_booking_id LIMIT 1;
    SELECT amount INTO v_amount FROM payments WHERE id = p_payment_id LIMIT 1;

    -- لا نُصدر خطأ (الإجراء بلا معامل إخراج خطأ في النسخة الأصلية)؛ نتجاهل النقص بصمت.
    IF v_company IS NOT NULL AND v_currency IS NOT NULL AND v_amount IS NOT NULL THEN
        CALL sp_account_post_entry(
            v_company, v_currency,
            'customer_collections', 'متحصلات العملاء', 'asset',
            'service_revenue', 'إيرادات الخدمة', 'income',
            v_amount, 'booking_payment_received', 'payment', p_payment_id,
            CONCAT('استلام دفعة الحجز ', IFNULL(v_booking_number, '')), p_actor_user_id,
            v_debit_tx, v_credit_tx, v_post_error);
        -- إن كان القيد مُرحّلًا مسبقًا (DUPLICATE_ENTRY) نتركه كما هو (idempotent).
    END IF;
END$$
DELIMITER ;

-- =====================================================================
-- 7) sp_voucher_create — قيد مزدوج للسندات + لقطة سعر الصرف
--    سند قبض:  مدين حساب الدفع (أو cash)   / دائن حساب الطرف
--    سند صرف:  مدين حساب الطرف            / دائن حساب الدفع (أو cash)
--    الفجوة FIN-13. نفس التوقيع تمامًا.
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
    DECLARE v_rate DECIMAL(18,8) DEFAULT 1;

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
-- 8) sp_voucher_cancel — عكس قيود السند (قيد مقابل) بدل التعديل اليدوي
-- =====================================================================
DROP PROCEDURE IF EXISTS `sp_voucher_cancel`;
DELIMITER $$
CREATE PROCEDURE `sp_voucher_cancel`(
    IN p_voucher_id BIGINT UNSIGNED,
    IN p_actor_user_id BIGINT UNSIGNED,
    OUT p_error VARCHAR(500))
proc_main: BEGIN
    DECLARE v_company BIGINT UNSIGNED;
    DECLARE v_number VARCHAR(32);
    DECLARE v_status VARCHAR(16);
    DECLARE v_actor_company BIGINT UNSIGNED;
    DECLARE v_count INT DEFAULT 0;
    DECLARE v_rev_error VARCHAR(500);
    DECLARE v_found INT DEFAULT 0;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_found = 1;

    SET p_error = NULL;

    IF fn_user_is_super_admin(p_actor_user_id) <> 1
       AND fn_user_has_permission(p_actor_user_id, 'manage_company_finance') <> 1
       AND fn_user_has_permission(p_actor_user_id, 'manage_payments') <> 1 THEN
        SET p_error = 'FORBIDDEN|لا تملك صلاحية إدارة مالية الشركة.';
        LEAVE proc_main;
    END IF;

    SET v_found = 0;
    SELECT company_id, voucher_number, status
      INTO v_company, v_number, v_status
      FROM vouchers WHERE id = p_voucher_id;
    IF v_found = 1 THEN
        SET p_error = 'NOT_FOUND|السند غير موجود.';
        LEAVE proc_main;
    END IF;

    SET v_actor_company = fn_user_company_id(p_actor_user_id);
    IF fn_user_is_super_admin(p_actor_user_id) <> 1 AND IFNULL(v_actor_company, 0) <> v_company THEN
        SET p_error = 'FORBIDDEN|لا يمكن تعديل سند شركة أخرى.';
        LEAVE proc_main;
    END IF;
    IF v_status <> 'posted' THEN
        SET p_error = 'VALIDATION_ERROR|لا يمكن إلغاء سند غير مُرحّل.';
        LEAVE proc_main;
    END IF;

    -- عكس كل قيود السند غير المعكوسة بقيد مقابل (لا حذف بيانات)
    CALL sp_account_reverse_by_reference('voucher', p_voucher_id, p_actor_user_id, 'إلغاء سند', v_count, v_rev_error);
    IF v_rev_error IS NOT NULL THEN
        SET p_error = v_rev_error;
        LEAVE proc_main;
    END IF;

    UPDATE vouchers SET status = 'cancelled', cancelled_at = NOW() WHERE id = p_voucher_id;
    CALL sp_audit_log(p_actor_user_id, v_company, 'voucher_cancelled', 'voucher', p_voucher_id, NULL,
                      JSON_OBJECT('reversed_entries', v_count));
END$$
DELIMITER ;

-- =====================================================================
-- 9) مشغّلات اللقطة (BEFORE INSERT) — تعبئة سعر الصرف ومبلغ الأساس آليًا
--    لا تمسّ أي منطق قائم؛ تملأ الأعمدة الجديدة فقط.
-- =====================================================================
DROP TRIGGER IF EXISTS `trg_bookings_fx_snapshot`;
DELIMITER $$
CREATE TRIGGER `trg_bookings_fx_snapshot` BEFORE INSERT ON `bookings`
FOR EACH ROW
BEGIN
    IF NEW.exchange_rate_used IS NULL THEN
        SET NEW.exchange_rate_used = fn_company_exchange_rate(NEW.company_id, NEW.currency_id);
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
    IF NEW.exchange_rate IS NULL THEN
        SELECT b.company_id INTO v_company FROM bookings b WHERE b.id = NEW.booking_id LIMIT 1;
        SET NEW.exchange_rate = fn_company_exchange_rate(v_company, NEW.currency_id);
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
    IF NEW.exchange_rate IS NULL THEN
        SET NEW.exchange_rate = fn_company_exchange_rate(NEW.company_id, NEW.currency_id);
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
    IF NEW.exchange_rate IS NULL THEN
        SET NEW.exchange_rate = fn_company_exchange_rate(NEW.company_id, NEW.currency_id);
    END IF;
    IF NEW.base_amount IS NULL THEN
        SET NEW.base_amount = ROUND(NEW.amount * NEW.exchange_rate, 2);
    END IF;
END$$
DELIMITER ;

-- =====================================================================
-- 10) تعبئة اللقطة بأثر رجعي للسجلات القائمة (idempotent — للأعمدة الفارغة فقط)
-- =====================================================================
UPDATE `bookings` b
   SET b.exchange_rate_used = fn_company_exchange_rate(b.company_id, b.currency_id),
       b.base_amount = ROUND(b.total_amount * fn_company_exchange_rate(b.company_id, b.currency_id), 2)
 WHERE b.exchange_rate_used IS NULL;

UPDATE `payments` p
   INNER JOIN `bookings` b ON b.id = p.booking_id
   SET p.exchange_rate = fn_company_exchange_rate(b.company_id, p.currency_id),
       p.base_amount = ROUND(p.amount * fn_company_exchange_rate(b.company_id, p.currency_id), 2)
 WHERE p.exchange_rate IS NULL;

-- القيود التاريخية: تعبئة العملة (من الحساب) وسعر الصرف ومبلغ الأساس
UPDATE `account_transactions` tx
   INNER JOIN `accounts` a ON a.id = tx.account_id
   SET tx.currency_id = IFNULL(tx.currency_id, a.currency_id),
       tx.exchange_rate = IFNULL(tx.exchange_rate, fn_company_exchange_rate(a.company_id, a.currency_id)),
       tx.base_amount = IFNULL(tx.base_amount,
            ROUND((tx.debit_amount + tx.credit_amount) * fn_company_exchange_rate(a.company_id, a.currency_id), 2))
 WHERE tx.currency_id IS NULL OR tx.exchange_rate IS NULL OR tx.base_amount IS NULL;

-- =====================================================================
-- 11) v_company_books_base — إجماليات الدفاتر محوّلة إلى عملة الشركة الأساسية
--     تقرير موحّد يعمل عبر العملات (YER + SAR) دون كسر التفصيل حسب العملة.
-- =====================================================================
CREATE OR REPLACE VIEW `v_company_books_base` AS
SELECT a.`company_id`,
       ROUND(COALESCE(SUM(CASE WHEN tx.`debit_amount`  > 0
                               THEN COALESCE(tx.`base_amount`, tx.`debit_amount`  * COALESCE(cc.`exchange_rate`, 1))
                               ELSE 0 END), 0), 2) AS `base_debit`,
       ROUND(COALESCE(SUM(CASE WHEN tx.`credit_amount` > 0
                               THEN COALESCE(tx.`base_amount`, tx.`credit_amount` * COALESCE(cc.`exchange_rate`, 1))
                               ELSE 0 END), 0), 2) AS `base_credit`
  FROM `accounts` a
  LEFT JOIN `account_transactions` tx ON tx.`account_id` = a.`id`
  LEFT JOIN `company_currencies` cc ON cc.`company_id` = a.`company_id` AND cc.`currency_id` = a.`currency_id`
 GROUP BY a.`company_id`;

-- =====================================================================
-- 12) sp_account_reverse_transaction — إضافة لقطة العملة/سعر الصرف/مبلغ الأساس
--     للقيود العكسية (نفس التوقيع تمامًا — لا كسر لأي مُستدعٍ).
--     بدون هذا: تخرج القيود العكسية بـ base_amount = NULL فتتشوّه تقارير
--     العملة الأساسية عند الإلغاء/العكس.
-- =====================================================================
DROP PROCEDURE IF EXISTS `sp_account_reverse_transaction`;
DELIMITER $$
CREATE PROCEDURE `sp_account_reverse_transaction`(
    IN p_transaction_id BIGINT UNSIGNED,
    IN p_actor_user_id BIGINT UNSIGNED,
    IN p_reason VARCHAR(500),
    OUT p_reversal_id BIGINT UNSIGNED,
    OUT p_error VARCHAR(500))
proc_main: BEGIN
    DECLARE v_account BIGINT UNSIGNED;
    DECLARE v_booking BIGINT UNSIGNED;
    DECLARE v_type VARCHAR(64);
    DECLARE v_debit DECIMAL(14,2);
    DECLARE v_credit DECIMAL(14,2);
    DECLARE v_ref_type VARCHAR(64);
    DECLARE v_ref_id BIGINT UNSIGNED;
    DECLARE v_reversed DATETIME;
    DECLARE v_is_rev TINYINT;
    DECLARE v_currency BIGINT UNSIGNED;
    DECLARE v_rate DECIMAL(18,8);
    DECLARE v_base DECIMAL(18,2);
    DECLARE v_found INT DEFAULT 0;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_found = 1;

    SET p_error = NULL;
    SET p_reversal_id = NULL;

    SET v_found = 0;
    SELECT account_id, booking_id, transaction_type, debit_amount, credit_amount,
           reference_type, reference_id, reversed_at, is_reversal,
           currency_id, exchange_rate, base_amount
      INTO v_account, v_booking, v_type, v_debit, v_credit,
           v_ref_type, v_ref_id, v_reversed, v_is_rev,
           v_currency, v_rate, v_base
      FROM account_transactions WHERE id = p_transaction_id;

    IF v_found = 1 THEN
        SET p_error = 'NOT_FOUND|القيد المحاسبي غير موجود.';
        LEAVE proc_main;
    END IF;
    IF v_reversed IS NOT NULL THEN
        SET p_error = 'ALREADY_REVERSED|تم عكس هذا القيد مسبقًا.';
        LEAVE proc_main;
    END IF;
    IF v_is_rev = 1 THEN
        SET p_error = 'VALIDATION_ERROR|لا يمكن عكس قيد عكسي.';
        LEAVE proc_main;
    END IF;

    INSERT INTO account_transactions
        (account_id, booking_id, transaction_type, debit_amount, credit_amount,
         is_reversal, reversal_of_id, reference_type, reference_id, note_ar, created_by_user_id,
         currency_id, exchange_rate, base_amount)
    VALUES (v_account, v_booking, CONCAT(v_type, '_reversal'),
            v_credit, v_debit, 1, p_transaction_id,
            v_ref_type, v_ref_id,
            CONCAT('عكس القيد رقم ', p_transaction_id,
                   IF(p_reason IS NULL OR p_reason = '', '', CONCAT(' — ', p_reason))),
            p_actor_user_id,
            v_currency, v_rate, v_base);
    SET p_reversal_id = LAST_INSERT_ID();

    -- عكس أثر الرصيد: الأصل أضاف (debit - credit)، فنطرح نفس المقدار.
    UPDATE accounts
       SET current_balance = current_balance - (v_debit - v_credit)
     WHERE id = v_account;

    UPDATE account_transactions SET reversed_at = NOW() WHERE id = p_transaction_id;
END$$
DELIMITER ;

-- تعبئة لقطة العملة للقيود العكسية القائمة من القيد الأصلي (idempotent)
UPDATE `account_transactions` r
   INNER JOIN `account_transactions` o ON o.id = r.`reversal_of_id`
   SET r.`currency_id` = IFNULL(r.`currency_id`, o.`currency_id`),
       r.`exchange_rate` = IFNULL(r.`exchange_rate`, o.`exchange_rate`),
       r.`base_amount` = IFNULL(r.`base_amount`, o.`base_amount`)
 WHERE r.`is_reversal` = 1
   AND (r.`currency_id` IS NULL OR r.`exchange_rate` IS NULL OR r.`base_amount` IS NULL);

-- =====================================================================
-- 13) تحقق سريع (تعليقات للتوثيق)
-- =====================================================================
-- SHOW COLUMNS FROM bookings LIKE 'base_amount';
-- SHOW COLUMNS FROM account_transactions LIKE 'currency_id';
-- SELECT * FROM company_currencies;
-- SELECT fn_company_exchange_rate(1, 1) AS base_rate;
-- SELECT * FROM v_company_books_base;
-- SELECT * FROM v_accounting_integrity;
