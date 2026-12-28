-- =====================================================================
-- تراجع المرحلة 24 — إعادة الحالة قبل 20261229_24_financial_engine_integrity.sql
-- التاريخ: 2026-12-29
-- ملاحظة: لا يحذف بيانات؛ يُعيد فقط تعريف الدالة/الإجراءات/المشغّلات
--         ويُسقط القيدين الفريدين إن وُجدا.
--         بعد التراجع تعود fn_company_exchange_rate لإرجاع 1 عند غياب السعر.
-- =====================================================================
SET NAMES utf8mb4;

-- 1) إسقاط القيدين الفريدين (إن وُجدا)
SET @idx := (SELECT COUNT(*) FROM information_schema.STATISTICS
              WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'invoices' AND INDEX_NAME = 'uq_invoices_payment');
SET @sql := IF(@idx > 0, 'ALTER TABLE `invoices` DROP INDEX `uq_invoices_payment`', 'DO 0');
PREPARE s FROM @sql; EXECUTE s; DEALLOCATE PREPARE s;

SET @idx := (SELECT COUNT(*) FROM information_schema.STATISTICS
              WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'refunds' AND INDEX_NAME = 'uq_refunds_idempotency');
SET @sql := IF(@idx > 0, 'ALTER TABLE `refunds` DROP INDEX `uq_refunds_idempotency`', 'DO 0');
PREPARE s FROM @sql; EXECUTE s; DEALLOCATE PREPARE s;

-- 2) إعادة fn_company_exchange_rate إلى نسخة المرحلة 10 (تُعيد 1 عند فقدان السعر)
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

-- 3) إعادة مشغّلات اللقطة إلى نسخة المرحلة 10 (بلا رفض)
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

SELECT 'MIG24_ROLLBACK_OK' AS rollback_status;
