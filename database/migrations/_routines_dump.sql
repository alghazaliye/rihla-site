-- MariaDB dump 10.19  Distrib 10.4.28-MariaDB, for Win64 (AMD64)
--
-- Host: 127.0.0.1    Database: rihla
-- ------------------------------------------------------
-- Server version	10.4.28-MariaDB

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;

--
-- Dumping routines for database 'rihla'
--
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
/*!50003 DROP FUNCTION IF EXISTS `fn_generate_reference` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` FUNCTION `fn_generate_reference`(p_prefix CHAR(2)) RETURNS varchar(32) CHARSET utf8mb4 COLLATE utf8mb4_general_ci
    READS SQL DATA
BEGIN
    DECLARE v_ref VARCHAR(32);
    DECLARE v_exists INT DEFAULT 1;
    DECLARE v_guard INT DEFAULT 0;
    WHILE v_exists > 0 AND v_guard < 100 DO
        SET v_guard = v_guard + 1;
        SET v_ref = CONCAT(p_prefix, '-', YEAR(NOW()), '-', LPAD(FLOOR(1 + RAND() * 999999), 6, '0'));
        SELECT COUNT(*) INTO v_exists FROM (
            SELECT booking_number AS r FROM bookings WHERE booking_number = v_ref
            UNION ALL
            SELECT ticket_number FROM tickets WHERE ticket_number = v_ref
        ) x;
    END WHILE;
    RETURN v_ref;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
/*!50003 DROP FUNCTION IF EXISTS `fn_user_agent_id` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` FUNCTION `fn_user_agent_id`(p_user_id BIGINT UNSIGNED) RETURNS bigint(20) unsigned
    READS SQL DATA
BEGIN
    DECLARE v_agent BIGINT DEFAULT NULL;
    SELECT id INTO v_agent FROM agents WHERE user_id = p_user_id LIMIT 1;
    RETURN v_agent;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
/*!50003 DROP FUNCTION IF EXISTS `fn_user_can_view_internal_financials` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` FUNCTION `fn_user_can_view_internal_financials`(p_user_id BIGINT UNSIGNED) RETURNS tinyint(1)
    READS SQL DATA
BEGIN
    IF fn_user_has_permission(p_user_id, 'manage_payments') = 1
       OR fn_user_has_permission(p_user_id, 'view_financial_reports') = 1 THEN
        RETURN 1;
    END IF;
    RETURN 0;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
/*!50003 DROP FUNCTION IF EXISTS `fn_user_company_id` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` FUNCTION `fn_user_company_id`(p_user_id BIGINT UNSIGNED) RETURNS bigint(20) unsigned
    READS SQL DATA
BEGIN
    DECLARE v_company BIGINT DEFAULT NULL;
    SELECT company_id INTO v_company FROM user_roles WHERE user_id = p_user_id AND company_id IS NOT NULL ORDER BY id LIMIT 1;
    RETURN v_company;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
/*!50003 DROP FUNCTION IF EXISTS `fn_user_customer_id` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` FUNCTION `fn_user_customer_id`(p_user_id BIGINT UNSIGNED) RETURNS bigint(20) unsigned
    READS SQL DATA
BEGIN
    DECLARE v_customer BIGINT DEFAULT NULL;
    SELECT id INTO v_customer FROM customers WHERE user_id = p_user_id LIMIT 1;
    RETURN v_customer;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
/*!50003 DROP FUNCTION IF EXISTS `fn_user_has_permission` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` FUNCTION `fn_user_has_permission`(p_user_id BIGINT UNSIGNED, p_code VARCHAR(100)) RETURNS tinyint(1)
    READS SQL DATA
BEGIN
    DECLARE v_flag TINYINT DEFAULT 0;
    IF p_user_id IS NULL OR p_user_id < 1 THEN
        RETURN 0;
    END IF;
    IF fn_user_is_super_admin(p_user_id) = 1 THEN
        RETURN 1;
    END IF;
    SELECT COUNT(*) INTO v_flag
    FROM user_roles ur
    INNER JOIN role_permissions rp ON rp.role_id = ur.role_id
    INNER JOIN permissions p ON p.id = rp.permission_id
    WHERE ur.user_id = p_user_id AND p.code = p_code;
    RETURN IF(v_flag > 0, 1, 0);
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
/*!50003 DROP FUNCTION IF EXISTS `fn_user_is_super_admin` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` FUNCTION `fn_user_is_super_admin`(p_user_id BIGINT UNSIGNED) RETURNS tinyint(1)
    READS SQL DATA
BEGIN
    DECLARE v_flag TINYINT DEFAULT 0;
    IF p_user_id IS NULL OR p_user_id < 1 THEN
        RETURN 0;
    END IF;
    SELECT COUNT(*) INTO v_flag
    FROM user_roles ur
    INNER JOIN roles r ON r.id = ur.role_id
    WHERE ur.user_id = p_user_id AND r.code = 'super_admin';
    RETURN IF(v_flag > 0, 1, 0);
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_account_record_booking_payment` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_account_record_booking_payment`(
    IN p_booking_id BIGINT UNSIGNED,
    IN p_payment_id BIGINT UNSIGNED,
    IN p_actor_user_id BIGINT UNSIGNED)
BEGIN
    DECLARE v_company BIGINT UNSIGNED;
    DECLARE v_currency BIGINT UNSIGNED;
    DECLARE v_booking_number VARCHAR(32);
    DECLARE v_amount DECIMAL(14,2);
    DECLARE v_account_id BIGINT UNSIGNED;

    SELECT company_id, currency_id, booking_number INTO v_company, v_currency, v_booking_number
      FROM bookings WHERE id = p_booking_id;
    SELECT amount INTO v_amount FROM payments WHERE id = p_payment_id;

    SET v_account_id = (SELECT id FROM accounts
                         WHERE company_id = v_company AND currency_id = v_currency AND account_code = 'customer_collections'
                         LIMIT 1);
    IF v_account_id IS NULL THEN
        INSERT INTO accounts (company_id, currency_id, account_code, name_ar, account_type, current_balance, is_active)
        VALUES (v_company, v_currency, 'customer_collections', 'متحصلات العملاء', 'asset', 0.00, 1);
        SET v_account_id = LAST_INSERT_ID();
    END IF;

    UPDATE accounts SET current_balance = current_balance + v_amount, is_active = 1 WHERE id = v_account_id;

    INSERT INTO account_transactions
        (account_id, booking_id, transaction_type, debit_amount, credit_amount, reference_type, reference_id, note_ar, created_by_user_id)
    VALUES (v_account_id, p_booking_id, 'booking_payment_received', v_amount, 0.00, 'payment', p_payment_id,
            CONCAT('استلام دفعة الحجز ', v_booking_number), p_actor_user_id);
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_agent_wallet_charge` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_agent_wallet_charge`(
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

    CALL sp_notify_user(v_agent_user, v_company_id, 'wallet_updated', 'تم تحديث الحساب المالي',
                        CONCAT('تم خصم قيمة الحجز رقم ', v_booking_number, ' من حسابك.'), 'booking', p_booking_id);
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_agent_wallet_settle` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_agent_wallet_settle`(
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
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_api_token_touch` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_api_token_touch`(IN p_token_hash CHAR(64))
BEGIN
    UPDATE api_tokens
       SET last_used_at = NOW()
     WHERE token_hash = p_token_hash
       AND revoked_at IS NULL;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_audit_log` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_audit_log`(
    IN p_user_id BIGINT UNSIGNED,
    IN p_company_id BIGINT UNSIGNED,
    IN p_action VARCHAR(100),
    IN p_entity_type VARCHAR(100),
    IN p_entity_id BIGINT UNSIGNED,
    IN p_old_values LONGTEXT,
    IN p_new_values LONGTEXT)
BEGIN
    INSERT INTO audit_logs (user_id, company_id, action, entity_type, entity_id, old_values, new_values)
    VALUES (p_user_id, p_company_id, p_action, p_entity_type, p_entity_id, p_old_values, p_new_values);
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_booking_close` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_booking_close`(
    IN p_booking_id BIGINT UNSIGNED,
    IN p_actor_user_id BIGINT UNSIGNED,
    IN p_new_status VARCHAR(20),
    IN p_reason VARCHAR(500),
    IN p_notification_type VARCHAR(64),
    IN p_title VARCHAR(180),
    OUT p_error VARCHAR(500))
proc_main: BEGIN
    DECLARE v_status VARCHAR(20);
    DECLARE v_company BIGINT UNSIGNED;
    DECLARE v_agent BIGINT UNSIGNED;
    DECLARE v_customer BIGINT UNSIGNED;
    DECLARE v_owner BIGINT UNSIGNED;
    DECLARE v_actor_company BIGINT UNSIGNED;
    DECLARE v_actor_agent BIGINT UNSIGNED;
    DECLARE v_actor_customer BIGINT UNSIGNED;
    DECLARE v_found INT DEFAULT 0;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_found = 1;

    SET p_error = NULL;

    SET v_found = 0;
    SELECT status, company_id, agent_id, customer_id
      INTO v_status, v_company, v_agent, v_customer
      FROM bookings WHERE id = p_booking_id;
    IF v_found = 1 THEN
        SET p_error = 'NOT_FOUND|الحجز المطلوب غير موجود.';
        LEAVE proc_main;
    END IF;

    IF p_new_status NOT IN ('rejected','cancelled') THEN
        SET p_error = 'VALIDATION_ERROR|حالة الإغلاق غير صالحة.';
        LEAVE proc_main;
    END IF;

    SET v_actor_company = fn_user_company_id(p_actor_user_id);
    SET v_actor_agent = fn_user_agent_id(p_actor_user_id);
    SET v_actor_customer = fn_user_customer_id(p_actor_user_id);

    IF p_new_status = 'rejected' THEN
        IF fn_user_has_permission(p_actor_user_id, 'confirm_booking') <> 1 THEN
            SET p_error = 'FORBIDDEN|لا تملك صلاحية تأكيد أو رفض الحجوزات.';
            LEAVE proc_main;
        END IF;
        IF fn_user_is_super_admin(p_actor_user_id) <> 1 AND IFNULL(v_actor_company, 0) <> v_company THEN
            SET p_error = 'FORBIDDEN|لا يمكن تعديل حجز تابع لشركة أخرى.';
            LEAVE proc_main;
        END IF;
    ELSE
        IF NOT (v_customer IS NOT NULL AND v_customer = v_actor_customer)
           AND NOT (v_agent IS NOT NULL AND v_agent = v_actor_agent)
           AND fn_user_has_permission(p_actor_user_id, 'cancel_booking') <> 1 THEN
            SET p_error = 'FORBIDDEN|لا تملك صلاحية إلغاء هذا الحجز.';
            LEAVE proc_main;
        END IF;
    END IF;

    IF v_status <> 'pending' THEN
        SET p_error = 'BOOKING_CLOSED|لا يمكن إلغاء الحجز بعد تأكيده أو إغلاقه.';
        LEAVE proc_main;
    END IF;

    SET p_reason = TRIM(IFNULL(p_reason, ''));
    IF CHAR_LENGTH(p_reason) < 3 THEN
        SET p_error = 'VALIDATION_ERROR|اكتب سببًا واضحًا لا يقل عن 3 أحرف ليظهر للعميل.';
        LEAVE proc_main;
    END IF;

    UPDATE bookings
       SET status = p_new_status,
           cancellation_reason = p_reason,
           rejected_at = IF(p_new_status = 'rejected', NOW(), rejected_at),
           cancelled_at = IF(p_new_status = 'cancelled', NOW(), cancelled_at)
     WHERE id = p_booking_id;

    SET v_owner = NULL;
    IF v_customer IS NOT NULL THEN
        SET v_owner = (SELECT user_id FROM customers WHERE id = v_customer LIMIT 1);
    END IF;
    IF v_owner IS NULL AND v_agent IS NOT NULL THEN
        SET v_owner = (SELECT user_id FROM agents WHERE id = v_agent LIMIT 1);
    END IF;
    CALL sp_notify_user(v_owner, v_company, p_notification_type, p_title, p_reason, 'booking', p_booking_id);
    CALL sp_audit_log(p_actor_user_id, v_company, p_notification_type, 'booking', p_booking_id,
                      '{"status":"pending"}', JSON_OBJECT('status', p_new_status, 'reason', p_reason));
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_booking_confirm` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_booking_confirm`(
    IN p_booking_id BIGINT UNSIGNED,
    IN p_actor_user_id BIGINT UNSIGNED,
    OUT p_error VARCHAR(500))
proc_main: BEGIN
    DECLARE v_status VARCHAR(20);
    DECLARE v_held_until DATETIME;
    DECLARE v_company BIGINT UNSIGNED;
    DECLARE v_agent BIGINT UNSIGNED;
    DECLARE v_payment_status VARCHAR(20);
    DECLARE v_customer BIGINT UNSIGNED;
    DECLARE v_booking_number VARCHAR(32);
    DECLARE v_payment_id BIGINT UNSIGNED;
    DECLARE v_payment_channel VARCHAR(32);
    DECLARE v_payment_status_now VARCHAR(20);
    DECLARE v_agent_wallet_charge TINYINT DEFAULT 0;
    DECLARE v_new_payment_status VARCHAR(20);
    DECLARE v_wallet_error VARCHAR(500);
    DECLARE v_invoice_id BIGINT UNSIGNED;
    DECLARE v_invoice_error VARCHAR(500);
    DECLARE v_owner BIGINT UNSIGNED;
    DECLARE v_actor_company BIGINT UNSIGNED;
    DECLARE v_found INT DEFAULT 0;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_found = 1;

    SET p_error = NULL;

    SET v_found = 0;
    SELECT status, held_until, company_id, agent_id, payment_status, customer_id, booking_number
      INTO v_status, v_held_until, v_company, v_agent, v_payment_status, v_customer, v_booking_number
      FROM bookings WHERE id = p_booking_id;
    IF v_found = 1 THEN
        SET p_error = 'NOT_FOUND|الحجز المطلوب غير موجود.';
        LEAVE proc_main;
    END IF;

    IF fn_user_has_permission(p_actor_user_id, 'confirm_booking') <> 1 THEN
        SET p_error = 'FORBIDDEN|لا تملك صلاحية تأكيد أو رفض الحجوزات.';
        LEAVE proc_main;
    END IF;
    SET v_actor_company = fn_user_company_id(p_actor_user_id);
    IF fn_user_is_super_admin(p_actor_user_id) <> 1
       AND IFNULL(v_actor_company, 0) <> v_company THEN
        SET p_error = 'FORBIDDEN|لا يمكن تعديل حجز تابع لشركة أخرى.';
        LEAVE proc_main;
    END IF;

    IF v_status <> 'pending' THEN
        SET p_error = 'BOOKING_ALREADY_CONFIRMED|لا يمكن تأكيد حجز لا يزال خارج حالة الانتظار.';
        LEAVE proc_main;
    END IF;
    IF v_held_until < NOW() THEN
        UPDATE bookings SET status = 'expired',
               cancellation_reason = 'انتهت مهلة تأكيد الحجز قبل تنفيذ قرار التأكيد.', cancelled_at = NOW()
         WHERE id = p_booking_id;
        CALL sp_audit_log(NULL, v_company, 'booking_expired_on_confirm', 'booking', p_booking_id,
                          '{"status":"pending"}', '{"status":"expired"}');
        SET p_error = 'BOOKING_EXPIRED|انتهت مهلة الحجز وتم تحرير المقاعد.';
        LEAVE proc_main;
    END IF;

    SET v_found = 0;
    SELECT id, payment_channel, status INTO v_payment_id, v_payment_channel, v_payment_status_now
      FROM payments WHERE booking_id = p_booking_id ORDER BY id DESC LIMIT 1;
    IF v_found = 1 THEN
        SET p_error = 'PAYMENT_NOT_FOUND|لا توجد عملية دفع مرتبطة بهذا الحجز.';
        LEAVE proc_main;
    END IF;

    SET v_agent_wallet_charge = IF(v_agent IS NOT NULL AND IFNULL(v_payment_channel, '') = 'agent' AND v_payment_status <> 'paid', 1, 0);
    IF v_agent_wallet_charge = 1 THEN
        CALL sp_agent_wallet_charge(p_booking_id, p_actor_user_id, v_wallet_error);
        IF v_wallet_error IS NOT NULL THEN
            SET p_error = v_wallet_error;
            LEAVE proc_main;
        END IF;
        UPDATE payments SET status = 'completed', received_by_user_id = p_actor_user_id
         WHERE id = v_payment_id AND status <> 'completed';
    END IF;

    SET v_new_payment_status = IF(v_payment_status = 'paid' OR v_agent_wallet_charge = 1 OR v_payment_status_now = 'completed', 'paid', 'pending');
    IF v_new_payment_status = 'paid' THEN
        CALL sp_invoice_issue_for_payment(v_payment_id, v_invoice_id, v_invoice_error);
    END IF;

    UPDATE bookings SET status = 'confirmed', payment_status = v_new_payment_status, confirmed_at = NOW()
     WHERE id = p_booking_id;
    CALL sp_booking_issue_tickets(p_booking_id, p_actor_user_id);

    SET v_owner = NULL;
    IF v_customer IS NOT NULL THEN
        SET v_owner = (SELECT user_id FROM customers WHERE id = v_customer LIMIT 1);
    END IF;
    IF v_owner IS NULL AND v_agent IS NOT NULL THEN
        SET v_owner = (SELECT user_id FROM agents WHERE id = v_agent LIMIT 1);
    END IF;
    CALL sp_notify_user(v_owner, v_company, 'booking_confirmed', 'تم تأكيد الحجز',
                        CONCAT('تم تأكيد حجزك رقم ', v_booking_number, ' وإصدار التذاكر.'), 'booking', p_booking_id);

    CALL sp_audit_log(p_actor_user_id, v_company, 'booking_confirmed', 'booking', p_booking_id,
                      '{"status":"pending"}', '{"status":"confirmed"}');
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_booking_create` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_booking_create`(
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

    SET v_hold_minutes = 30;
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

        IF v_full_name IS NULL OR v_gender NOT IN ('male','female') THEN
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
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_booking_delete` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_booking_delete`(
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
    DECLARE v_run DECIMAL(16,2);
    DECLARE v_sum DECIMAL(16,2);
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

    IF NOT EXISTS (SELECT 1 FROM bookings WHERE id = p_booking_id) THEN
        SET p_error = 'NOT_FOUND|الحجز المطلوب غير موجود.';
        LEAVE proc_main;
    END IF;

    SELECT company_id, booking_number, status, total_amount, agent_id
      INTO v_company, v_booking_number, v_status, v_total, v_agent
      FROM bookings WHERE id = p_booking_id;

    
    SET v_done = 0;
    OPEN cur_wallets;
    wallet_loop: LOOP
        FETCH cur_wallets INTO v_wallet_id;
        IF v_done = 1 THEN
            LEAVE wallet_loop;
        END IF;
        SET v_balance = (SELECT balance FROM agent_wallets WHERE id = v_wallet_id LIMIT 1);
        SET v_used_debt = (SELECT used_debt FROM agent_wallets WHERE id = v_wallet_id LIMIT 1);
        IF v_balance IS NOT NULL THEN
            SET v_delta_balance = (SELECT IFNULL(SUM(balance_after - balance_before), 0) FROM agent_wallet_transactions
                                    WHERE agent_wallet_id = v_wallet_id AND booking_id = p_booking_id);
            SET v_delta_debt = (SELECT IFNULL(SUM(debt_after - debt_before), 0) FROM agent_wallet_transactions
                                 WHERE agent_wallet_id = v_wallet_id AND booking_id = p_booking_id);
            DELETE FROM agent_wallet_transactions WHERE agent_wallet_id = v_wallet_id AND booking_id = p_booking_id;
            SET v_new_balance = ROUND(v_balance - v_delta_balance, 2);
            SET v_new_debt = GREATEST(0, ROUND(v_used_debt - v_delta_debt, 2));
            SET v_sum = (SELECT IFNULL(SUM(credit_amount - debit_amount), 0) FROM agent_wallet_transactions
                          WHERE agent_wallet_id = v_wallet_id);
            SET v_run = ROUND(v_new_balance - v_sum, 2);
            
            BEGIN
                DECLARE v_tx_done INT DEFAULT 0;
                DECLARE v_tx_id BIGINT UNSIGNED;
                DECLARE v_debit DECIMAL(14,2);
                DECLARE v_credit DECIMAL(14,2);
                DECLARE v_after DECIMAL(14,2);
                DECLARE cur_tx CURSOR FOR
                    SELECT id, debit_amount, credit_amount FROM agent_wallet_transactions
                    WHERE agent_wallet_id = v_wallet_id ORDER BY created_at ASC, id ASC;
                DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_tx_done = 1;
                OPEN cur_tx;
                renumber_loop: LOOP
                    FETCH cur_tx INTO v_tx_id, v_debit, v_credit;
                    IF v_tx_done = 1 THEN
                        LEAVE renumber_loop;
                    END IF;
                    SET v_after = ROUND(v_run + v_credit - v_debit, 2);
                    UPDATE agent_wallet_transactions
                       SET balance_before = v_run, balance_after = v_after
                     WHERE id = v_tx_id;
                    SET v_run = v_after;
                END LOOP;
                CLOSE cur_tx;
            END;
            UPDATE agent_wallets SET balance = v_new_balance, used_debt = v_new_debt WHERE id = v_wallet_id;
        END IF;
    END LOOP;
    CLOSE cur_wallets;

    DELETE FROM tickets WHERE booking_id = p_booking_id;
    DELETE FROM booking_seats WHERE booking_id = p_booking_id;
    DELETE FROM booking_passengers WHERE booking_id = p_booking_id;
    DELETE FROM booking_segments WHERE booking_id = p_booking_id;
    DELETE FROM booking_requests WHERE booking_id = p_booking_id;
    DELETE FROM payments WHERE booking_id = p_booking_id;
    DELETE FROM payment_attempts WHERE booking_id = p_booking_id;
    DELETE FROM trip_reviews WHERE booking_id = p_booking_id;
    DELETE FROM agent_commissions WHERE booking_id = p_booking_id;
    DELETE FROM bookings WHERE id = p_booking_id;

    CALL sp_audit_log(p_actor_user_id, v_company, 'booking_deleted', 'booking', p_booking_id,
                      JSON_OBJECT('booking_number', v_booking_number, 'status', v_status,
                                  'total_amount', v_total, 'agent_id', v_agent), NULL);
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_booking_expire_pending` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_booking_expire_pending`(
    OUT p_expired_count INT,
    OUT p_error VARCHAR(500))
proc_main: BEGIN
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_id BIGINT UNSIGNED;
    DECLARE v_company BIGINT UNSIGNED;
    DECLARE v_customer BIGINT UNSIGNED;
    DECLARE v_agent BIGINT UNSIGNED;
    DECLARE v_owner BIGINT UNSIGNED;
    DECLARE cur CURSOR FOR
        SELECT id, company_id, customer_id, agent_id
        FROM bookings
        WHERE status = 'pending' AND held_until < NOW();
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    SET p_error = NULL;
    SET p_expired_count = 0;

    OPEN cur;
    expire_loop: LOOP
        FETCH cur INTO v_id, v_company, v_customer, v_agent;
        IF v_done = 1 THEN
            LEAVE expire_loop;
        END IF;
        UPDATE bookings
           SET status = 'expired',
               cancellation_reason = 'انتهت مهلة تأكيد الحجز وتم تحرير المقاعد.',
               cancelled_at = NOW()
         WHERE id = v_id;
        SET p_expired_count = p_expired_count + 1;
        SET v_owner = NULL;
        IF v_customer IS NOT NULL THEN
            SET v_owner = (SELECT user_id FROM customers WHERE id = v_customer LIMIT 1);
        END IF;
        IF v_owner IS NULL AND v_agent IS NOT NULL THEN
            SET v_owner = (SELECT user_id FROM agents WHERE id = v_agent LIMIT 1);
        END IF;
        CALL sp_notify_user(v_owner, v_company, 'booking_expired', 'انتهت مهلة الحجز',
                            'انتهت مهلة تأكيد الطلب وتم تحرير المقاعد المختارة.', 'booking', v_id);
        CALL sp_audit_log(NULL, v_company, 'booking_expired_on_request', 'booking', v_id,
                          '{"status":"pending"}', '{"status":"expired"}');
    END LOOP;
    CLOSE cur;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_booking_issue_tickets` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_booking_issue_tickets`(
    IN p_booking_id BIGINT UNSIGNED,
    IN p_actor_user_id BIGINT UNSIGNED)
BEGIN
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_bp BIGINT UNSIGNED;
    DECLARE v_seat_id BIGINT UNSIGNED;
    DECLARE v_currency BIGINT UNSIGNED;
    DECLARE v_amount DECIMAL(14,2);
    DECLARE v_company BIGINT UNSIGNED;
    DECLARE v_booking_number VARCHAR(32);
    DECLARE v_owner BIGINT UNSIGNED;
    DECLARE cur CURSOR FOR
        SELECT bp.id, bs.id
        FROM booking_passengers bp
        INNER JOIN booking_seats bs ON bs.booking_passenger_id = bp.id
        WHERE bp.booking_id = p_booking_id;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    SELECT currency_id, total_amount, company_id, booking_number
      INTO v_currency, v_amount, v_company, v_booking_number
      FROM bookings WHERE id = p_booking_id;

    OPEN cur;
    ticket_loop: LOOP
        FETCH cur INTO v_bp, v_seat_id;
        IF v_done = 1 THEN
            LEAVE ticket_loop;
        END IF;
        INSERT INTO tickets (ticket_number, booking_id, booking_passenger_id, booking_seat_id, currency_id, amount, qr_token)
        VALUES (fn_generate_reference('TK'), p_booking_id, v_bp, v_seat_id, v_currency, v_amount,
                SHA2(CONCAT(UUID(), RAND(), NOW(6)), 256));
    END LOOP;
    CLOSE cur;

    SET v_owner = (SELECT c.user_id FROM bookings b INNER JOIN customers c ON c.id = b.customer_id WHERE b.id = p_booking_id LIMIT 1);
    IF v_owner IS NULL THEN
        SET v_owner = (SELECT a.user_id FROM bookings b INNER JOIN agents a ON a.id = b.agent_id WHERE b.id = p_booking_id LIMIT 1);
    END IF;
    CALL sp_notify_user(v_owner, v_company, 'ticket_issued', 'تم إصدار التذاكر',
                        CONCAT('تم إصدار تذاكر الحجز رقم ', v_booking_number, ' وهي جاهزة للعرض.'), 'booking', p_booking_id);
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_booking_receive_payment` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_booking_receive_payment`(
    IN p_booking_id BIGINT UNSIGNED,
    IN p_actor_user_id BIGINT UNSIGNED,
    IN p_reference_number VARCHAR(128),
    OUT p_error VARCHAR(500))
proc_main: BEGIN
    DECLARE v_status VARCHAR(20);
    DECLARE v_company BIGINT UNSIGNED;
    DECLARE v_agent BIGINT UNSIGNED;
    DECLARE v_payment_status VARCHAR(20);
    DECLARE v_customer BIGINT UNSIGNED;
    DECLARE v_booking_number VARCHAR(32);
    DECLARE v_payment_id BIGINT UNSIGNED;
    DECLARE v_pay_status VARCHAR(20);
    DECLARE v_channel VARCHAR(32);
    DECLARE v_bank_id BIGINT UNSIGNED;
    DECLARE v_currency_id BIGINT UNSIGNED;
    DECLARE v_reference VARCHAR(128);
    DECLARE v_actor_company BIGINT UNSIGNED;
    DECLARE v_owner BIGINT UNSIGNED;
    DECLARE v_wallet_error VARCHAR(500);
    DECLARE v_invoice_id BIGINT UNSIGNED;
    DECLARE v_invoice_error VARCHAR(500);
    DECLARE v_found INT DEFAULT 0;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_found = 1;

    SET p_error = NULL;

    SET v_found = 0;
    SELECT status, company_id, agent_id, payment_status, customer_id, booking_number
      INTO v_status, v_company, v_agent, v_payment_status, v_customer, v_booking_number
      FROM bookings WHERE id = p_booking_id;
    IF v_found = 1 THEN
        SET p_error = 'NOT_FOUND|الحجز المطلوب غير موجود.';
        LEAVE proc_main;
    END IF;

    SET v_actor_company = fn_user_company_id(p_actor_user_id);
    IF fn_user_is_super_admin(p_actor_user_id) <> 1 AND IFNULL(v_actor_company, 0) <> v_company THEN
        SET p_error = 'FORBIDDEN|لا يمكن تسجيل دفعة لحجز تابع لشركة أخرى.';
        LEAVE proc_main;
    END IF;
    IF v_status IN ('cancelled','rejected','expired') THEN
        SET p_error = 'BOOKING_CLOSED|لا يمكن تسجيل دفعة لحجز مغلق أو ملغي.';
        LEAVE proc_main;
    END IF;

    SET v_found = 0;
    SELECT id, status, payment_channel, bank_id, currency_id
      INTO v_payment_id, v_pay_status, v_channel, v_bank_id, v_currency_id
      FROM payments WHERE booking_id = p_booking_id ORDER BY id DESC LIMIT 1;
    IF v_found = 1 THEN
        SET p_error = 'PAYMENT_NOT_FOUND|لا توجد عملية دفع مرتبطة بهذا الحجز.';
        LEAVE proc_main;
    END IF;
    IF v_pay_status = 'completed' THEN
        LEAVE proc_main;
    END IF;
    IF v_pay_status = 'refunded' THEN
        SET p_error = 'PAYMENT_REFUNDED|لا يمكن إكمال دفعة مستردة.';
        LEAVE proc_main;
    END IF;
    IF IFNULL(v_channel, '') NOT IN ('agent','company','bank_transfer') THEN
        SET p_error = 'PAYMENT_CHANNEL_INVALID|قناة الدفع المرتبطة بالحجز غير صالحة.';
        LEAVE proc_main;
    END IF;

    SET v_reference = NULLIF(TRIM(IFNULL(p_reference_number, '')), '');
    IF v_reference IS NOT NULL AND CHAR_LENGTH(v_reference) > 128 THEN
        SET p_error = 'VALIDATION_ERROR|رقم مرجع الدفع طويل أكثر من اللازم.';
        LEAVE proc_main;
    END IF;

    IF v_channel = 'bank_transfer' AND v_bank_id IS NOT NULL THEN
        IF (SELECT COUNT(*) FROM banks WHERE id = v_bank_id AND is_active = 1 AND currency_id = v_currency_id) < 1 THEN
            SET p_error = 'BANK_NOT_AVAILABLE|حساب التحويل البنكي غير متاح أو لا يطابق عملة الحجز.';
            LEAVE proc_main;
        END IF;
    END IF;

    IF v_channel = 'agent' AND v_agent IS NOT NULL AND v_payment_status <> 'paid' THEN
        CALL sp_agent_wallet_charge(p_booking_id, p_actor_user_id, v_wallet_error);
        IF v_wallet_error IS NOT NULL THEN
            SET p_error = v_wallet_error;
            LEAVE proc_main;
        END IF;
    END IF;

    UPDATE payments
       SET status = 'completed',
           reference_number = COALESCE(v_reference, reference_number),
           received_by_user_id = p_actor_user_id
     WHERE id = v_payment_id;
    UPDATE bookings SET payment_status = 'paid' WHERE id = p_booking_id;

    IF v_channel IN ('company','bank_transfer') THEN
        CALL sp_account_record_booking_payment(p_booking_id, v_payment_id, p_actor_user_id);
    END IF;

    CALL sp_invoice_issue_for_payment(v_payment_id, v_invoice_id, v_invoice_error);

    SET v_owner = NULL;
    IF v_customer IS NOT NULL THEN
        SET v_owner = (SELECT user_id FROM customers WHERE id = v_customer LIMIT 1);
    END IF;
    IF v_owner IS NULL AND v_agent IS NOT NULL THEN
        SET v_owner = (SELECT user_id FROM agents WHERE id = v_agent LIMIT 1);
    END IF;
    CALL sp_notify_user(v_owner, v_company, 'payment_received', 'تم تأكيد استلام الدفع',
                        CONCAT('تم تأكيد استلام دفعة الحجز رقم ', v_booking_number, '.'), 'booking', p_booking_id);

    CALL sp_audit_log(p_actor_user_id, v_company, 'payment_received', 'payment', v_payment_id,
                      JSON_OBJECT('status', v_pay_status),
                      JSON_OBJECT('status', 'completed', 'channel', v_channel));
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_booking_update_passengers` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_booking_update_passengers`(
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

        IF v_full_name IS NULL OR v_gender NOT IN ('male','female') THEN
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
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_company_finance_settings_update` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_company_finance_settings_update`(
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
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_expense_create` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_expense_create`(
    IN p_actor_user_id BIGINT UNSIGNED,
    IN p_company_id BIGINT UNSIGNED,
    IN p_currency_id BIGINT UNSIGNED,
    IN p_amount DECIMAL(14,2),
    IN p_category VARCHAR(160),
    IN p_description VARCHAR(500),
    IN p_expense_date DATE,
    OUT p_expense_id BIGINT UNSIGNED,
    OUT p_error VARCHAR(500))
proc_main: BEGIN
    DECLARE v_actor_company BIGINT UNSIGNED;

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

    INSERT INTO expenses (company_id, currency_id, amount, category_ar, description_ar, expense_date, recorded_by_user_id)
    VALUES (p_company_id, p_currency_id, p_amount, p_category,
            NULLIF(TRIM(IFNULL(p_description, '')), ''), p_expense_date, p_actor_user_id);
    SET p_expense_id = LAST_INSERT_ID();
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_invoice_issue_for_payment` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_invoice_issue_for_payment`(
    IN p_payment_id BIGINT UNSIGNED,
    OUT p_invoice_id BIGINT UNSIGNED,
    OUT p_error VARCHAR(500))
proc_main: BEGIN
    DECLARE v_vat_enabled TINYINT DEFAULT 0;
    DECLARE v_vat_rate DECIMAL(9,4) DEFAULT NULL;
    DECLARE v_invoice_mode VARCHAR(32) DEFAULT 'none';
    DECLARE v_supplier LONGTEXT DEFAULT NULL;
    DECLARE v_number VARCHAR(64) DEFAULT NULL;
    DECLARE v_guard INT DEFAULT 0;
    DECLARE v_found INT DEFAULT 0;
    DECLARE v_booking_id BIGINT UNSIGNED;
    DECLARE v_currency_id BIGINT UNSIGNED;
    DECLARE v_subtotal DECIMAL(14,2);
    DECLARE v_discount DECIMAL(14,2);
    DECLARE v_tax DECIMAL(14,2);
    DECLARE v_total DECIMAL(14,2);
    DECLARE v_tax_rate DECIMAL(9,4);
    DECLARE v_amount DECIMAL(14,2);
    DECLARE v_booking_number VARCHAR(32);
    DECLARE v_trip_number VARCHAR(64);
    DECLARE v_customer_name VARCHAR(180);
    DECLARE v_customer_email VARCHAR(190);
    DECLARE v_customer_phone VARCHAR(32);
    DECLARE v_invoice_type VARCHAR(32);
    DECLARE v_customer_snapshot LONGTEXT;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_found = 1;

    SET p_error = NULL;
    SET p_invoice_id = NULL;

    SET v_found = 0;
    SELECT p.booking_id, p.currency_id, p.amount,
           b.booking_number, b.subtotal_amount, b.discount_amount, b.tax_amount, b.tax_rate, b.total_amount,
           t.trip_number, u.full_name, u.email, u.phone
      INTO v_booking_id, v_currency_id, v_amount,
           v_booking_number, v_subtotal, v_discount, v_tax, v_tax_rate, v_total,
           v_trip_number, v_customer_name, v_customer_email, v_customer_phone
      FROM payments p
      INNER JOIN bookings b ON b.id = p.booking_id
      INNER JOIN trips t ON t.id = b.trip_id
      LEFT JOIN customers c ON c.id = b.customer_id
      LEFT JOIN users u ON u.id = c.user_id
     WHERE p.id = p_payment_id;
    IF v_found = 1 THEN
        SET p_error = 'PAYMENT_NOT_FOUND|عملية الدفع غير موجودة.';
        LEAVE proc_main;
    END IF;

    SET v_found = 0;
    SELECT vat_enabled, vat_rate, invoice_mode, supplier_snapshot_json
      INTO v_vat_enabled, v_vat_rate, v_invoice_mode, v_supplier
      FROM tax_settings WHERE id = 1;
    IF v_found = 1 THEN
        SET v_found = 0;
        SET v_vat_enabled = 0;
        SET v_invoice_mode = 'none';
    END IF;
    IF v_vat_enabled <> 1 AND v_invoice_mode = 'none' THEN
        LEAVE proc_main;
    END IF;

    IF EXISTS (SELECT 1 FROM invoices WHERE payment_id = p_payment_id) THEN
        SET p_invoice_id = (SELECT id FROM invoices WHERE payment_id = p_payment_id LIMIT 1);
        LEAVE proc_main;
    END IF;

    WHILE v_number IS NULL AND v_guard < 5 DO
        SET v_guard = v_guard + 1;
        SET v_number = CONCAT('INV-', YEAR(NOW()), '-', UPPER(SUBSTRING(REPLACE(UUID(), '-', ''), 1, 8)));
        IF EXISTS (SELECT 1 FROM invoices WHERE invoice_number = v_number) THEN
            SET v_number = NULL;
        END IF;
    END WHILE;
    IF v_number IS NULL THEN
        SET p_error = 'INVOICE_NUMBER_FAILED|تعذّر توليد رقم فاتورة فريد.';
        LEAVE proc_main;
    END IF;

    SET v_invoice_type = IF(v_invoice_mode IN ('simplified','tax'), v_invoice_mode, 'simplified');
    SET v_discount = IFNULL(v_discount, 0);
    SET v_tax = IFNULL(v_tax, 0);
    SET v_total = IFNULL(v_total, v_amount);
    SET v_subtotal = IFNULL(v_subtotal, v_amount);
    SET v_tax_rate = IFNULL(v_tax_rate, v_vat_rate);
    SET v_customer_snapshot = JSON_OBJECT(
        'name', IFNULL(v_customer_name, 'عميل مباشر'),
        'email', IFNULL(v_customer_email, ''),
        'phone', IFNULL(v_customer_phone, ''));

    INSERT INTO invoices (invoice_number, booking_id, payment_id, invoice_type, status, currency_id,
                          subtotal_amount, discount_amount, tax_amount, total_amount, tax_rate,
                          supplier_snapshot_json, customer_snapshot_json, issued_at)
    VALUES (v_number, v_booking_id, p_payment_id, v_invoice_type, 'issued', v_currency_id,
            v_subtotal, v_discount, v_tax, v_total, v_tax_rate,
            v_supplier, v_customer_snapshot, NOW());
    SET p_invoice_id = LAST_INSERT_ID();

    INSERT INTO invoice_lines (invoice_id, description_ar, quantity, unit_amount, line_subtotal, tax_rate, tax_amount, line_total, snapshot_json)
    VALUES (p_invoice_id,
            CONCAT('حجز رحلة ', v_booking_number, ' — ', IFNULL(v_trip_number, '')),
            1.000, v_subtotal, v_subtotal, v_tax_rate, v_tax, v_total, NULL);
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_notify_booking_managers` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_notify_booking_managers`(
    IN p_company_id BIGINT UNSIGNED,
    IN p_title VARCHAR(180),
    IN p_body VARCHAR(500),
    IN p_reference_id BIGINT UNSIGNED,
    IN p_exclude_user_id BIGINT UNSIGNED,
    IN p_type VARCHAR(64),
    IN p_reference_type VARCHAR(64))
BEGIN
    INSERT INTO notifications (user_id, company_id, type, title_ar, body_ar, reference_type, reference_id)
    SELECT DISTINCT ur.user_id, p_company_id, p_type, p_title, p_body, p_reference_type, p_reference_id
    FROM user_roles ur
    INNER JOIN roles r ON r.id = ur.role_id
    LEFT JOIN role_permissions rp ON rp.role_id = ur.role_id
    LEFT JOIN permissions p ON p.id = rp.permission_id
    WHERE (r.code = 'super_admin'
            OR (p.code IN ('view_all_bookings','view_company_bookings')
                AND (ur.company_id = p_company_id OR ur.company_id IS NULL)))
      AND ur.user_id > 0
      AND (p_exclude_user_id IS NULL OR ur.user_id <> p_exclude_user_id);
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_notify_user` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_notify_user`(
    IN p_user_id BIGINT UNSIGNED,
    IN p_company_id BIGINT UNSIGNED,
    IN p_type VARCHAR(64),
    IN p_title VARCHAR(180),
    IN p_body VARCHAR(500),
    IN p_reference_type VARCHAR(64),
    IN p_reference_id BIGINT UNSIGNED)
BEGIN
    IF p_user_id IS NOT NULL AND p_user_id > 0 THEN
        INSERT INTO notifications (user_id, company_id, type, title_ar, body_ar, reference_type, reference_id)
        VALUES (p_user_id, p_company_id, p_type, p_title, p_body, p_reference_type, p_reference_id);
    END IF;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_otp_cleanup_payloads` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_otp_cleanup_payloads`()
BEGIN
    DELETE FROM otp_registration_payloads
     WHERE challenge_id IN (
            SELECT challenge_id FROM otp_challenges
             WHERE status IN ('expired','failed','locked')
               AND created_at < NOW() - INTERVAL 1 HOUR
     );
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_run_expire_pending_bookings` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_run_expire_pending_bookings`()
BEGIN
    DECLARE v_count INT DEFAULT 0;
    DECLARE v_error VARCHAR(500) DEFAULT NULL;
    CALL sp_booking_expire_pending(v_count, v_error);
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_voucher_cancel` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_voucher_cancel`(
    IN p_voucher_id BIGINT UNSIGNED,
    IN p_actor_user_id BIGINT UNSIGNED,
    OUT p_error VARCHAR(500))
proc_main: BEGIN
    DECLARE v_company BIGINT UNSIGNED;
    DECLARE v_account_id BIGINT UNSIGNED;
    DECLARE v_type VARCHAR(16);
    DECLARE v_amount DECIMAL(14,2);
    DECLARE v_number VARCHAR(32);
    DECLARE v_status VARCHAR(16);
    DECLARE v_reverse VARCHAR(16);
    DECLARE v_actor_company BIGINT UNSIGNED;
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
    SELECT company_id, account_id, voucher_type, amount, voucher_number, status
      INTO v_company, v_account_id, v_type, v_amount, v_number, v_status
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

    IF v_account_id IS NOT NULL THEN
        SET v_reverse = IF(v_type = 'receipt', 'payment', 'receipt');
        INSERT INTO account_transactions (account_id, transaction_type, debit_amount, credit_amount,
                                          reference_type, reference_id, note_ar, created_by_user_id)
        VALUES (v_account_id,
                IF(v_reverse = 'receipt', 'voucher_receipt', 'voucher_payment'),
                IF(v_reverse = 'receipt', v_amount, 0),
                IF(v_reverse = 'receipt', 0, v_amount),
                'voucher', p_voucher_id,
                CONCAT(IF(v_reverse = 'receipt', 'سند قبض ', 'سند صرف '), v_number, '-REV'),
                p_actor_user_id);
        UPDATE accounts
           SET current_balance = current_balance + IF(v_reverse = 'receipt', v_amount, -v_amount)
         WHERE id = v_account_id;
    END IF;

    UPDATE vouchers SET status = 'cancelled', cancelled_at = NOW() WHERE id = p_voucher_id;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_voucher_create` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_voucher_create`(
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

    SET v_prefix = IF(p_voucher_type = 'receipt', 'RCP', 'PAY');
    SET v_seq = (SELECT IFNULL(MAX(CAST(SUBSTRING_INDEX(voucher_number, '-', -1) AS UNSIGNED)), 0)
                   FROM vouchers WHERE company_id = p_company_id AND voucher_type = p_voucher_type);
    SET p_voucher_number = CONCAT(v_prefix, '-', LPAD(v_seq + 1, 6, '0'));

    INSERT INTO vouchers (company_id, currency_id, account_id, voucher_number, voucher_type, amount,
                          party_type, party_id, party_name, payment_method, bank_id, description_ar,
                          status, created_by_user_id, posted_at)
    VALUES (p_company_id, p_currency_id, p_account_id, p_voucher_number, p_voucher_type, p_amount,
            p_party_type, p_party_id, NULLIF(TRIM(IFNULL(p_party_name, '')), ''), p_payment_method, p_bank_id,
            NULLIF(TRIM(IFNULL(p_description, '')), ''), 'posted', p_actor_user_id, NOW());
    SET p_voucher_id = LAST_INSERT_ID();

    IF p_account_id IS NOT NULL THEN
        INSERT INTO account_transactions (account_id, transaction_type, debit_amount, credit_amount,
                                          reference_type, reference_id, note_ar, created_by_user_id)
        VALUES (p_account_id,
                IF(p_voucher_type = 'receipt', 'voucher_receipt', 'voucher_payment'),
                IF(p_voucher_type = 'receipt', p_amount, 0),
                IF(p_voucher_type = 'receipt', 0, p_amount),
                'voucher', p_voucher_id,
                CONCAT(IF(p_voucher_type = 'receipt', 'سند قبض ', 'سند صرف '), p_voucher_number),
                p_actor_user_id);
        UPDATE accounts
           SET current_balance = current_balance + IF(p_voucher_type = 'receipt', p_amount, -p_amount)
         WHERE id = p_account_id;
    END IF;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;

-- Dump completed on 2026-12-18 22:51:26
