-- =====================================================================
--  منصة رِحلة — المرحلة 6: إكمال النظام المحاسبي المتكامل
--  ملف الهجرة: 20261219_06_accounting_completion.sql
--  التاريخ   : 2026-12-19
--  المرجع    : docs/system-audit/ACCOUNTING_FINANCIAL_AUDIT.md (FIN-01, FIN-02,
--              FIN-05, FIN-06, FIN-09, FIN-11, FIN-12)
--
--  الهدف (مطابقةً لقائمة تدقيق FIN):
--   • FIN-01/FIN-02: إدخال قيد مزدوج حقيقي (مدين/دائن) لترحيل المصروفات
--                    عبر إجراء ترحيل موحّد sp_account_post_entry.
--   • FIN-05/FIN-12: محرّك عكس القيود (contra entry) عند حذف/إلغاء الحجز،
--                    بحيث يُعاد أثر دفتر الحسابات ورصيد الحساب دون حذف أي سجل.
--   • FIN-09: مفتاح منع التكرار (idempotency) لكل قيد عبر entry_key.
--   • FIN-11: ربط المصروف بحساب محاسبي (expenses.account_id).
--   • ميزان مراجعة (v_trial_balance) وتقرير فحص تكامل (v_accounting_integrity).
--
--  ملاحظة تصميمية (لماذا لا تزال القيود التاريخية أحادية الطرف):
--   هذا النظام يعتمد اصطلاحًا مبسّطًا: current_balance += debit - credit
--   دون مراعاة نوع الحساب (asset/income/...). تحويل قيود استلام دفعات
--   الحجوزات التاريخية إلى قيد مزدوج بالكامل يتطلب إعادة تعريف دلالة
--   حسابات الإيراد/الالتزام (ينعكس فيها الإشارة)، ويُخاطر بكسر التقارير
--   القائمة. لذلك: نُبقي القيود التاريخية كما هي (مرئية في ميزان المراجعة)،
--   ونطبّق القيد المزدوج على المسارات الجديدة (المصروفات)، ونوفّر محرّك
--   العكس الذي يعمل على النمطين.
-- =====================================================================

SET NAMES utf8mb4;

-- =====================================================================
-- 1) تعديلات المخطط (إضافية وآمنة — لا حذف ولا تغيير لنوع بيانات قائم)
-- =====================================================================

-- FIN-11: ربط المصروف بحساب محاسبي + دعم ترحيله وعكسه
ALTER TABLE expenses
    ADD COLUMN IF NOT EXISTS account_id BIGINT UNSIGNED NULL DEFAULT NULL AFTER currency_id,
    ADD COLUMN IF NOT EXISTS status ENUM('posted','reversed') NOT NULL DEFAULT 'posted' AFTER recorded_by_user_id,
    ADD COLUMN IF NOT EXISTS posted_at DATETIME NULL DEFAULT NULL AFTER status,
    ADD COLUMN IF NOT EXISTS reversed_at DATETIME NULL DEFAULT NULL AFTER posted_at;

-- FIN-09/FIN-01/FIN-05: دعم القيد المزدوج ومنع التكرار وعكس القيود
ALTER TABLE account_transactions
    ADD COLUMN IF NOT EXISTS entry_key VARCHAR(160) NULL DEFAULT NULL AFTER transaction_type,
    ADD COLUMN IF NOT EXISTS is_reversal TINYINT(1) NOT NULL DEFAULT 0 AFTER credit_amount,
    ADD COLUMN IF NOT EXISTS reversal_of_id BIGINT UNSIGNED NULL DEFAULT NULL AFTER is_reversal,
    ADD COLUMN IF NOT EXISTS reversed_at DATETIME NULL DEFAULT NULL AFTER reversal_of_id;

-- مفتاح منع التكرار (القيم NULL القديمة مسموح تكرارها في فهارس UNIQUE)
CREATE UNIQUE INDEX IF NOT EXISTS uq_acc_tx_entry_key ON account_transactions(entry_key);
CREATE INDEX IF NOT EXISTS idx_acc_tx_reversed ON account_transactions(booking_id, reversed_at);
CREATE INDEX IF NOT EXISTS idx_acc_tx_ref_reverse ON account_transactions(reference_type, reference_id, is_reversal);

-- ربط FK لحساب المصروف (يُضاف مرة واحدة — محميّ عبر information_schema)
SET @fk_exists := (
    SELECT COUNT(*) FROM information_schema.TABLE_CONSTRAINTS
     WHERE CONSTRAINT_SCHEMA = DATABASE()
       AND TABLE_NAME = 'expenses'
       AND CONSTRAINT_NAME = 'fk_expenses_account');
SET @fk_sql := IF(@fk_exists = 0,
    'ALTER TABLE expenses ADD CONSTRAINT fk_expenses_account FOREIGN KEY (account_id) REFERENCES accounts(id) ON DELETE SET NULL',
    'DO 0');
PREPARE fk_stmt FROM @fk_sql;
EXECUTE fk_stmt;
DEALLOCATE PREPARE fk_stmt;

-- =====================================================================
-- 2) fn_account_ensure — إرجاع حساب (أو إنشاؤه) بالرمز داخل الشركة/العملة
-- =====================================================================
DROP FUNCTION IF EXISTS `fn_account_ensure`;
DELIMITER $$
CREATE FUNCTION `fn_account_ensure`(
    p_company_id BIGINT UNSIGNED,
    p_currency_id BIGINT UNSIGNED,
    p_code VARCHAR(64),
    p_name_ar VARCHAR(160),
    p_type VARCHAR(16))
RETURNS BIGINT UNSIGNED
MODIFIES SQL DATA
BEGIN
    DECLARE v_id BIGINT UNSIGNED DEFAULT NULL;

    SELECT id INTO v_id
      FROM accounts
     WHERE company_id = p_company_id
       AND currency_id = p_currency_id
       AND account_code = p_code
     LIMIT 1;

    IF v_id IS NULL THEN
        INSERT INTO accounts (company_id, currency_id, account_code, name_ar, account_type, current_balance, is_active)
        VALUES (p_company_id, p_currency_id, p_code, p_name_ar, p_type, 0.00, 1);
        SET v_id = LAST_INSERT_ID();
    END IF;

    RETURN v_id;
END$$
DELIMITER ;

-- =====================================================================
-- 3) sp_account_post_entry — الترحيل الموحّد بقيد مزدوج (مدين + دائن)
--    ينشئ سطرين متوازنين، يمنع التكرار عبر entry_key، ويحدّث الرصيدين.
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
        (account_id, booking_id, transaction_type, entry_key, debit_amount, credit_amount,
         reference_type, reference_id, note_ar, created_by_user_id)
    VALUES (v_debit_account, v_booking, p_transaction_type, v_key_d,
            p_amount, 0.00, p_reference_type, p_reference_id, p_note_ar, p_actor_user_id);
    SET p_debit_tx_id = LAST_INSERT_ID();

    INSERT INTO account_transactions
        (account_id, booking_id, transaction_type, entry_key, debit_amount, credit_amount,
         reference_type, reference_id, note_ar, created_by_user_id)
    VALUES (v_credit_account, v_booking, p_transaction_type, v_key_c,
            0.00, p_amount, p_reference_type, p_reference_id, p_note_ar, p_actor_user_id);
    SET p_credit_tx_id = LAST_INSERT_ID();

    UPDATE accounts SET current_balance = current_balance + p_amount WHERE id = v_debit_account;
    UPDATE accounts SET current_balance = current_balance - p_amount WHERE id = v_credit_account;
END$$
DELIMITER ;

-- =====================================================================
-- 4) sp_account_reverse_transaction — عكس قيد واحد بقيد مقابل (FIN-05)
--    يُنشئ سطرًا عكسيًا (تبديل مدين/دائن)، يصحّح رصيد الحساب، ويوسم
--    الأصل reversed_at دون حذف أي سجل. لا يعكس قيدًا عكسيًا ولا مُعكوسًا.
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
    DECLARE v_found INT DEFAULT 0;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_found = 1;

    SET p_error = NULL;
    SET p_reversal_id = NULL;

    SET v_found = 0;
    SELECT account_id, booking_id, transaction_type, debit_amount, credit_amount,
           reference_type, reference_id, reversed_at, is_reversal
      INTO v_account, v_booking, v_type, v_debit, v_credit,
           v_ref_type, v_ref_id, v_reversed, v_is_rev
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
         is_reversal, reversal_of_id, reference_type, reference_id, note_ar, created_by_user_id)
    VALUES (v_account, v_booking, CONCAT(v_type, '_reversal'),
            v_credit, v_debit, 1, p_transaction_id,
            v_ref_type, v_ref_id,
            CONCAT('عكس القيد رقم ', p_transaction_id,
                   IF(p_reason IS NULL OR p_reason = '', '', CONCAT(' — ', p_reason))),
            p_actor_user_id);
    SET p_reversal_id = LAST_INSERT_ID();

    -- عكس أثر الرصيد: الأصل أضاف (debit - credit)، فنطرح نفس المقدار.
    UPDATE accounts
       SET current_balance = current_balance - (v_debit - v_credit)
     WHERE id = v_account;

    UPDATE account_transactions SET reversed_at = NOW() WHERE id = p_transaction_id;
END$$
DELIMITER ;

-- =====================================================================
-- 5) sp_account_reverse_booking — عكس كل قيود حجز (FIN-05/FIN-12)
--    يُستدعى عند الحذف/الإلغاء ليعيد أثر دفتر الحسابات على الحجز.
-- =====================================================================
DROP PROCEDURE IF EXISTS `sp_account_reverse_booking`;
DELIMITER $$
CREATE PROCEDURE `sp_account_reverse_booking`(
    IN p_booking_id BIGINT UNSIGNED,
    IN p_actor_user_id BIGINT UNSIGNED,
    IN p_reason VARCHAR(500),
    OUT p_reversed_count INT,
    OUT p_error VARCHAR(500))
proc_main: BEGIN
    DECLARE v_loop TINYINT DEFAULT 0;
    DECLARE v_tx BIGINT UNSIGNED;
    DECLARE v_rev BIGINT UNSIGNED;
    DECLARE v_err VARCHAR(500);

    SET p_error = NULL;
    SET p_reversed_count = 0;

    WHILE v_loop = 0 DO
        SET v_tx = NULL;
        SELECT id INTO v_tx FROM account_transactions
         WHERE booking_id = p_booking_id
           AND reversed_at IS NULL
           AND is_reversal = 0
         ORDER BY id LIMIT 1;

        IF v_tx IS NULL THEN
            SET v_loop = 1;
        ELSE
            CALL sp_account_reverse_transaction(v_tx, p_actor_user_id, p_reason, v_rev, v_err);
            IF v_err IS NOT NULL THEN
                SET p_error = v_err;
                SET v_loop = 1;
            ELSE
                SET p_reversed_count = p_reversed_count + 1;
            END IF;
        END IF;
    END WHILE;
END$$
DELIMITER ;

-- =====================================================================
-- 6) sp_account_reverse_by_reference — عكس قيود مرجع عام (مثل المصروف)
-- =====================================================================
DROP PROCEDURE IF EXISTS `sp_account_reverse_by_reference`;
DELIMITER $$
CREATE PROCEDURE `sp_account_reverse_by_reference`(
    IN p_reference_type VARCHAR(64),
    IN p_reference_id BIGINT UNSIGNED,
    IN p_actor_user_id BIGINT UNSIGNED,
    IN p_reason VARCHAR(500),
    OUT p_reversed_count INT,
    OUT p_error VARCHAR(500))
proc_main: BEGIN
    DECLARE v_loop TINYINT DEFAULT 0;
    DECLARE v_tx BIGINT UNSIGNED;
    DECLARE v_rev BIGINT UNSIGNED;
    DECLARE v_err VARCHAR(500);

    SET p_error = NULL;
    SET p_reversed_count = 0;

    WHILE v_loop = 0 DO
        SET v_tx = NULL;
        SELECT id INTO v_tx FROM account_transactions
         WHERE reference_type = p_reference_type
           AND reference_id = p_reference_id
           AND reversed_at IS NULL
           AND is_reversal = 0
         ORDER BY id LIMIT 1;

        IF v_tx IS NULL THEN
            SET v_loop = 1;
        ELSE
            CALL sp_account_reverse_transaction(v_tx, p_actor_user_id, p_reason, v_rev, v_err);
            IF v_err IS NOT NULL THEN
                SET p_error = v_err;
                SET v_loop = 1;
            ELSE
                SET p_reversed_count = p_reversed_count + 1;
            END IF;
        END IF;
    END WHILE;
END$$
DELIMITER ;

-- =====================================================================
-- 7) sp_expense_create — ترحيل المصروف إلى دفتر الحسابات بقيد مزدوج (FIN-02/FIN-11)
--    مدين: حساب المصروفات التشغيلية (expense) — دائن: حساب الدفع (asset).
--    الوسيط الجديد p_account_id اختياري: حساب الدفع؛ إن كان NULL يُستخدم 'cash'.
-- =====================================================================
DROP PROCEDURE IF EXISTS `sp_expense_create`;
DELIMITER $$
CREATE PROCEDURE `sp_expense_create`(
    IN p_actor_user_id BIGINT UNSIGNED,
    IN p_company_id BIGINT UNSIGNED,
    IN p_currency_id BIGINT UNSIGNED,
    IN p_amount DECIMAL(14,2),
    IN p_category VARCHAR(160),
    IN p_description VARCHAR(500),
    IN p_expense_date DATE,
    IN p_account_id BIGINT UNSIGNED,
    OUT p_expense_id BIGINT UNSIGNED,
    OUT p_error VARCHAR(500))
proc_main: BEGIN
    DECLARE v_actor_company BIGINT UNSIGNED;
    DECLARE v_credit_code VARCHAR(64) DEFAULT 'cash';
    DECLARE v_credit_name VARCHAR(160) DEFAULT 'الصندوق النقدي';
    DECLARE v_credit_type VARCHAR(16) DEFAULT 'asset';
    DECLARE v_debit_tx BIGINT UNSIGNED;
    DECLARE v_credit_tx BIGINT UNSIGNED;
    DECLARE v_post_error VARCHAR(500);
    DECLARE v_note VARCHAR(500);

    SET p_error = NULL;
    SET p_expense_id = NULL;

    IF fn_user_is_super_admin(p_actor_user_id) <> 1
       AND fn_user_has_permission(p_actor_user_id, 'manage_company_finance') <> 1
       AND fn_user_has_permission(p_actor_user_id, 'manage_payments') <> 1 THEN
        SET p_error = 'FORBIDDEN|لا تملك صلاحية إدارة مالية الشركة.';
        LEAVE proc_main;
    END IF;
    SET v_actor_company = fn_user_company_id(p_actor_user_id);
    IF fn_user_is_super_admin(p_actor_user_id) <> 1 AND IFNULL(v_actor_company, 0) <> p_company_id THEN
        SET p_error = 'FORBIDDEN|لا يمكن تسجيل مصروف لشركة أخرى.';
        LEAVE proc_main;
    END IF;

    SET p_category = TRIM(IFNULL(p_category, ''));
    IF p_amount IS NULL OR p_amount < 0.01 OR CHAR_LENGTH(p_category) < 2
       OR p_expense_date IS NULL THEN
        SET p_error = 'VALIDATION_ERROR|تحقق من التصنيف والعملة والمبلغ والتاريخ.';
        LEAVE proc_main;
    END IF;
    IF (SELECT COUNT(*) FROM currencies WHERE id = p_currency_id AND is_active = 1) < 1 THEN
        SET p_error = 'VALIDATION_ERROR|العملة المختارة غير متاحة.';
        LEAVE proc_main;
    END IF;

    -- تحديد حساب الدفع (دائن) إن اختير صراحةً
    IF p_account_id IS NOT NULL THEN
        SET v_credit_code = NULL;
        SET v_credit_name = NULL;
        SET v_credit_type = NULL;
        SELECT account_code, name_ar, account_type
          INTO v_credit_code, v_credit_name, v_credit_type
          FROM accounts
         WHERE id = p_account_id AND company_id = p_company_id
         LIMIT 1;
        IF v_credit_code IS NULL THEN
            SET p_error = 'VALIDATION_ERROR|حساب الدفع المختار لا يتبع هذه الشركة.';
            LEAVE proc_main;
        END IF;
    END IF;

    INSERT INTO expenses (company_id, currency_id, account_id, amount, category_ar, description_ar, expense_date, recorded_by_user_id, status, posted_at)
    VALUES (p_company_id, p_currency_id, p_account_id, p_amount, p_category,
            NULLIF(TRIM(IFNULL(p_description, '')), ''), p_expense_date, p_actor_user_id, 'posted', NOW());
    SET p_expense_id = LAST_INSERT_ID();

    SET v_note = CONCAT('مصروف: ', p_category);
    CALL sp_account_post_entry(
        p_company_id, p_currency_id,
        'operating_expenses', 'المصروفات التشغيلية', 'expense',
        v_credit_code, v_credit_name, v_credit_type,
        p_amount, 'expense_posted', 'expense', p_expense_id,
        v_note, p_actor_user_id,
        v_debit_tx, v_credit_tx, v_post_error);
    IF v_post_error IS NOT NULL THEN
        SET p_error = v_post_error;
        LEAVE proc_main;
    END IF;

    CALL sp_audit_log(p_actor_user_id, p_company_id, 'expense_recorded', 'expense', p_expense_id, NULL,
                      JSON_OBJECT('amount', p_amount, 'category', p_category));
END$$
DELIMITER ;

-- =====================================================================
-- 8) sp_expense_reverse — عكس مصروف (قيد مقابل + وسم الحالة)
-- =====================================================================
DROP PROCEDURE IF EXISTS `sp_expense_reverse`;
DELIMITER $$
CREATE PROCEDURE `sp_expense_reverse`(
    IN p_expense_id BIGINT UNSIGNED,
    IN p_actor_user_id BIGINT UNSIGNED,
    IN p_reason VARCHAR(500),
    OUT p_error VARCHAR(500))
proc_main: BEGIN
    DECLARE v_company BIGINT UNSIGNED;
    DECLARE v_status VARCHAR(16);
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
    SELECT company_id, status INTO v_company, v_status FROM expenses WHERE id = p_expense_id;
    IF v_found = 1 THEN
        SET p_error = 'NOT_FOUND|المصروف المطلوب غير موجود.';
        LEAVE proc_main;
    END IF;
    IF v_status = 'reversed' THEN
        SET p_error = 'ALREADY_REVERSED|تم عكس هذا المصروف مسبقًا.';
        LEAVE proc_main;
    END IF;
    IF fn_user_is_super_admin(p_actor_user_id) <> 1 AND IFNULL(fn_user_company_id(p_actor_user_id), 0) <> v_company THEN
        SET p_error = 'FORBIDDEN|لا يمكن عكس مصروف شركة أخرى.';
        LEAVE proc_main;
    END IF;

    CALL sp_account_reverse_by_reference('expense', p_expense_id, p_actor_user_id, p_reason, v_count, v_rev_error);
    IF v_rev_error IS NOT NULL THEN
        SET p_error = v_rev_error;
        LEAVE proc_main;
    END IF;

    UPDATE expenses SET status = 'reversed', reversed_at = NOW() WHERE id = p_expense_id;
    CALL sp_audit_log(p_actor_user_id, v_company, 'expense_reversed', 'expense', p_expense_id, NULL,
                      JSON_OBJECT('reversed_entries', v_count, 'reason', p_reason));
END$$
DELIMITER ;

-- =====================================================================
-- 9) v_trial_balance — ميزان المراجعة لكل حساب
-- =====================================================================
CREATE OR REPLACE VIEW `v_trial_balance` AS
SELECT a.company_id,
       a.currency_id,
       a.id AS account_id,
       a.account_code,
       a.name_ar,
       a.account_type,
       a.current_balance,
       COALESCE(SUM(tx.debit_amount), 0)  AS total_debit,
       COALESCE(SUM(tx.credit_amount), 0) AS total_credit,
       COALESCE(SUM(tx.debit_amount), 0) - COALESCE(SUM(tx.credit_amount), 0) AS net_movement
  FROM accounts a
  LEFT JOIN account_transactions tx ON tx.account_id = a.id
 GROUP BY a.id, a.company_id, a.currency_id, a.account_code, a.name_ar, a.account_type, a.current_balance;

-- =====================================================================
-- 10) v_accounting_integrity — فحص تكامل الدفاتر (صف واحد لكل فحص)
-- =====================================================================
CREATE OR REPLACE VIEW `v_accounting_integrity` AS
SELECT 'BOOKS_BALANCE' AS issue_code,
       'فرق المدين والدائن في دفتر الحسابات' AS issue_title,
       (SELECT COALESCE(SUM(debit_amount), 0) - COALESCE(SUM(credit_amount), 0) FROM account_transactions) AS metric,
       CASE WHEN ABS((SELECT COALESCE(SUM(debit_amount), 0) - COALESCE(SUM(credit_amount), 0) FROM account_transactions)) > 0.009
            THEN 'critical' ELSE 'ok' END AS severity
UNION ALL
SELECT 'DELETED_BOOKING_OPEN_ENTRIES',
       'حركات دفتر لم تُعكس لحجوزات محذوفة',
       COUNT(*),
       CASE WHEN COUNT(*) > 0 THEN 'critical' ELSE 'ok' END
  FROM account_transactions tx
  INNER JOIN bookings b ON b.id = tx.booking_id
 WHERE b.status = 'deleted' AND tx.reversed_at IS NULL AND tx.is_reversal = 0
UNION ALL
SELECT 'DUPLICATE_ENTRY_KEY',
       'مفاتيح قيد مكررة (احتمال ترحيل مزدوج)',
       COUNT(*),
       CASE WHEN COUNT(*) > 0 THEN 'warning' ELSE 'ok' END
  FROM (SELECT entry_key FROM account_transactions WHERE entry_key IS NOT NULL GROUP BY entry_key HAVING COUNT(*) > 1) d
UNION ALL
SELECT 'REVERSAL_MISMATCH',
       'قيود عكسية بلا قيد أصلي',
       COUNT(*),
       CASE WHEN COUNT(*) > 0 THEN 'warning' ELSE 'ok' END
  FROM account_transactions r
 WHERE r.is_reversal = 1
   AND (r.reversal_of_id IS NULL
        OR NOT EXISTS (SELECT 1 FROM account_transactions o WHERE o.id = r.reversal_of_id));
