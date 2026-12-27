-- =====================================================================
--  منصة رِحلة — المرحلة 7: تسوية القيود التاريخية أحادية الطرف
--  ملف الهجرة: 20261219_07_legacy_settlement.sql
--  التاريخ   : 2026-12-19
--  المرجع    : docs/system-audit/ACCOUNTING_FINANCIAL_AUDIT.md (FIN-01/FIN-02)
--              database/migrations/MIGRATION_LOG.md (المرحلة 6 — الحالة الرصدية)
--
--  الخلفية:
--   كانت هناك 4 حركات تاريخية (booking_payment_received) سُجّلت على حساب
--   «متحصلات العملاء» بجانب مدين فقط (20000 لكل حركة = 80000) بلا مقابل
--   دائن، فأصبح ميزان المراجعة غير متوازن (فرق 80000).
--
--  المعالجة (الخيار 2 — تسوية افتتاحية على حساب معلّق):
--   إضافة سطر قيد واحد (دائن بمقدار الفرق، أو مدين إن كان الفرق سالبًا) على
--   حساب «suspense_clearing» لموازنة الدفاتر، دون المساس بأي رصيد أو سجل
--   تاريخي قائم. القيد:
--     • idempotent عبر entry_key = legacy_settlement:C<company>:Y<currency>.
--     • قابل للعكس عبر sp_account_reverse_transaction (لا حذف بيانات).
--
--  ملاحظة: تُطبّق تلقائيًا على كل (شركة/عملة) فيها فرق غير متوازن.
-- =====================================================================

SET NAMES utf8mb4;

-- ---------------------------------------------------------------------
-- الإجراء: sp_legacy_settlement_apply — يوزّع تسوية افتتاحية واحدة لكل
-- (شركة/عملة) غير متوازنة، ويحدّث رصيد الحساب المعلّق.
-- ---------------------------------------------------------------------
DROP PROCEDURE IF EXISTS `sp_legacy_settlement_apply`;
DELIMITER $$
CREATE PROCEDURE `sp_legacy_settlement_apply`()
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
            -- فرق موجب (مدين زائد) ⇒ دائن بالمقدار؛ فرق سالب ⇒ مدين بالمقدار.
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
END$$
DELIMITER ;

-- ---------------------------------------------------------------------
-- التنفيذ (idempotent — لا يكرّر التسوية عند إعادة التشغيل)
-- ---------------------------------------------------------------------
CALL sp_legacy_settlement_apply();

-- ---------------------------------------------------------------------
-- التحقق
-- ---------------------------------------------------------------------
SELECT 'BOOKS_BALANCE' AS check_code, metric, severity FROM v_accounting_integrity WHERE issue_code = 'BOOKS_BALANCE';
SELECT account_code, name_ar, account_type, current_balance, total_debit, total_credit
  FROM v_trial_balance ORDER BY account_code;
