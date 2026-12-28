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
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;

--
-- Current Database: `rihla`
--

CREATE DATABASE /*!32312 IF NOT EXISTS*/ `rihla` /*!40100 DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci */;

USE `rihla`;

--
-- Table structure for table `account_transactions`
--

DROP TABLE IF EXISTS `account_transactions`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `account_transactions` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `account_id` bigint(20) unsigned NOT NULL,
  `currency_id` bigint(20) unsigned DEFAULT NULL,
  `exchange_rate` decimal(18,8) DEFAULT NULL,
  `base_amount` decimal(18,2) DEFAULT NULL,
  `booking_id` bigint(20) unsigned DEFAULT NULL,
  `transaction_type` varchar(64) NOT NULL,
  `entry_key` varchar(160) DEFAULT NULL,
  `debit_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `credit_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `is_reversal` tinyint(1) NOT NULL DEFAULT 0,
  `reversal_of_id` bigint(20) unsigned DEFAULT NULL,
  `reversed_at` datetime DEFAULT NULL,
  `reference_type` varchar(64) DEFAULT NULL,
  `reference_id` bigint(20) unsigned DEFAULT NULL,
  `note_ar` varchar(500) DEFAULT NULL,
  `created_by_user_id` bigint(20) unsigned DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_acc_tx_entry_key` (`entry_key`),
  KEY `idx_account_transactions_account_date` (`account_id`,`created_at`),
  KEY `fk_account_transactions_booking` (`booking_id`),
  KEY `fk_account_transactions_user` (`created_by_user_id`),
  KEY `idx_acc_tx_reference` (`reference_id`),
  KEY `idx_acc_tx_reversed` (`booking_id`,`reversed_at`),
  KEY `idx_acc_tx_ref_reverse` (`reference_type`,`reference_id`,`is_reversal`),
  KEY `idx_acc_tx_currency` (`currency_id`),
  CONSTRAINT `fk_account_transactions_account` FOREIGN KEY (`account_id`) REFERENCES `accounts` (`id`),
  CONSTRAINT `fk_account_transactions_booking` FOREIGN KEY (`booking_id`) REFERENCES `bookings` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_account_transactions_user` FOREIGN KEY (`created_by_user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=50 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `account_transactions`
--

LOCK TABLES `account_transactions` WRITE;
/*!40000 ALTER TABLE `account_transactions` DISABLE KEYS */;
INSERT INTO `account_transactions` VALUES (1,1,1,1.00000000,20000.00,35,'booking_payment_received',NULL,20000.00,0.00,0,NULL,NULL,'payment',1,'استلام دفعة الحجز BK-2026-754122',1,'2026-08-27 01:14:39'),(2,1,1,1.00000000,20000.00,36,'booking_payment_received',NULL,20000.00,0.00,0,NULL,NULL,'payment',2,'استلام دفعة الحجز BK-2026-257818',1,'2026-08-27 01:14:39'),(3,1,1,1.00000000,20000.00,38,'booking_payment_received',NULL,20000.00,0.00,0,NULL,NULL,'payment',3,'استلام دفعة الحجز BK-2026-112062',1,'2026-08-27 01:15:23'),(4,1,1,1.00000000,20000.00,39,'booking_payment_received',NULL,20000.00,0.00,0,NULL,NULL,'payment',4,'استلام دفعة الحجز BK-2026-091397',1,'2026-08-27 01:15:23'),(21,6,1,1.00000000,80000.00,NULL,'legacy_opening_settlement','legacy_settlement:C1:Y1',0.00,80000.00,0,NULL,NULL,'legacy_settlement',NULL,'تسوية افتتاحية لقيود تاريخية أحادية الطرف (الفرق: 80000.00)',NULL,'2026-12-18 23:31:40'),(48,17,1,1.00000000,50000.00,NULL,'voucher_receipt','voucher:5:voucher_receipt:D',50000.00,0.00,0,NULL,NULL,'voucher',5,'سند قبض RCP-000001',54,'2026-12-26 03:05:58'),(49,18,1,1.00000000,50000.00,NULL,'voucher_receipt','voucher:5:voucher_receipt:C',0.00,50000.00,0,NULL,NULL,'voucher',5,'سند قبض RCP-000001',54,'2026-12-26 03:05:58');
/*!40000 ALTER TABLE `account_transactions` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `accounts`
--

DROP TABLE IF EXISTS `accounts`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `accounts` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` bigint(20) unsigned NOT NULL,
  `currency_id` bigint(20) unsigned NOT NULL,
  `account_code` varchar(64) NOT NULL,
  `name_ar` varchar(180) NOT NULL,
  `account_type` enum('asset','liability','income','expense','equity') NOT NULL,
  `current_balance` decimal(14,2) NOT NULL DEFAULT 0.00,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_accounts_company_code_currency` (`company_id`,`account_code`,`currency_id`),
  KEY `fk_accounts_currency` (`currency_id`),
  CONSTRAINT `fk_accounts_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_accounts_currency` FOREIGN KEY (`currency_id`) REFERENCES `currencies` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=20 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `accounts`
--

LOCK TABLES `accounts` WRITE;
/*!40000 ALTER TABLE `accounts` DISABLE KEYS */;
INSERT INTO `accounts` VALUES (1,1,1,'customer_collections','متحصلات العملاء','asset',80000.00,1),(4,1,1,'operating_expenses','المصروفات التشغيلية','expense',0.00,1),(5,1,1,'cash','الصندوق النقدي','asset',0.00,1),(6,1,1,'suspense_clearing','حساب تسوية معلّق (قيود تاريخية)','equity',-80000.00,1),(15,1,1,'820577','ذمم الوكيل — الغزالي','asset',0.00,1),(16,2,1,'521954','ذمم الوكيل — وكيل اختبار QA','asset',0.00,1),(17,2,1,'826948','ذمم الوكيل — سراج','asset',50000.00,1),(18,2,1,'agent_collections','متحصلات الوكلاء','asset',-50000.00,1),(19,2,1,'901563','ذمم الوكيل — وكيل (اختبار)','asset',0.00,1);
/*!40000 ALTER TABLE `accounts` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `agent_commissions`
--

DROP TABLE IF EXISTS `agent_commissions`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `agent_commissions` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `agent_id` bigint(20) unsigned NOT NULL,
  `booking_id` bigint(20) unsigned NOT NULL,
  `currency_id` bigint(20) unsigned NOT NULL,
  `commission_type` enum('percentage','fixed') NOT NULL,
  `rate_value` decimal(12,4) NOT NULL,
  `amount` decimal(14,2) NOT NULL,
  `original_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `discount_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `status` enum('pending','payable','paid','cancelled') NOT NULL DEFAULT 'pending',
  `entry_key` varchar(120) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_agent_commission_booking` (`agent_id`,`booking_id`),
  UNIQUE KEY `uq_agent_commissions_entry_key` (`entry_key`),
  KEY `fk_agent_commissions_booking` (`booking_id`),
  KEY `fk_agent_commissions_currency` (`currency_id`),
  CONSTRAINT `fk_agent_commissions_agent` FOREIGN KEY (`agent_id`) REFERENCES `agents` (`id`),
  CONSTRAINT `fk_agent_commissions_booking` FOREIGN KEY (`booking_id`) REFERENCES `bookings` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_agent_commissions_currency` FOREIGN KEY (`currency_id`) REFERENCES `currencies` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=8 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `agent_commissions`
--

LOCK TABLES `agent_commissions` WRITE;
/*!40000 ALTER TABLE `agent_commissions` DISABLE KEYS */;
INSERT INTO `agent_commissions` VALUES (1,3,40,1,'percentage',0.0000,0.00,0.00,0.00,'payable','commission_legacy:1','2026-08-27 01:15:23'),(5,5,82,1,'fixed',10000.0000,10000.00,10000.00,0.00,'payable','commission_legacy:5','2026-12-14 08:50:32'),(7,5,106,1,'fixed',5.0000,5.00,5.00,0.00,'payable','commission_legacy:7','2026-12-20 02:42:03');
/*!40000 ALTER TABLE `agent_commissions` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `agent_wallet_transactions`
--

DROP TABLE IF EXISTS `agent_wallet_transactions`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `agent_wallet_transactions` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `agent_wallet_id` bigint(20) unsigned NOT NULL,
  `booking_id` bigint(20) unsigned DEFAULT NULL,
  `transaction_type` enum('top_up','deduction','booking','credit_usage','debt_payment','refund','settlement','commission','admin_adjustment','reversal') NOT NULL,
  `debit_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `credit_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `balance_before` decimal(14,2) NOT NULL,
  `balance_after` decimal(14,2) NOT NULL,
  `debt_before` decimal(14,2) NOT NULL,
  `debt_after` decimal(14,2) NOT NULL,
  `performed_by_user_id` bigint(20) unsigned DEFAULT NULL,
  `reversal_of_transaction_id` bigint(20) unsigned DEFAULT NULL,
  `entry_key` varchar(120) DEFAULT NULL,
  `reason` varchar(500) NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_wallet_tx_entry_key` (`entry_key`),
  KEY `idx_wallet_transactions_wallet_date` (`agent_wallet_id`,`created_at`),
  KEY `fk_wallet_transactions_booking` (`booking_id`),
  KEY `fk_wallet_transactions_user` (`performed_by_user_id`),
  KEY `idx_wallet_tx_reversal` (`reversal_of_transaction_id`),
  CONSTRAINT `fk_wallet_transactions_booking` FOREIGN KEY (`booking_id`) REFERENCES `bookings` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_wallet_transactions_reversal` FOREIGN KEY (`reversal_of_transaction_id`) REFERENCES `agent_wallet_transactions` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_wallet_transactions_user` FOREIGN KEY (`performed_by_user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_wallet_transactions_wallet` FOREIGN KEY (`agent_wallet_id`) REFERENCES `agent_wallets` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=21 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `agent_wallet_transactions`
--

LOCK TABLES `agent_wallet_transactions` WRITE;
/*!40000 ALTER TABLE `agent_wallet_transactions` DISABLE KEYS */;
INSERT INTO `agent_wallet_transactions` VALUES (3,4,40,'booking',20000.00,0.00,0.00,-20000.00,0.00,0.00,1,NULL,NULL,'تأكيد الحجز BK-2026-677629','2026-08-27 01:15:23'),(14,6,82,'booking',60000.00,0.00,0.00,-60000.00,0.00,0.00,26,NULL,NULL,'تأكيد الحجز BK-2026-982421','2026-12-14 08:50:32'),(15,6,82,'commission',0.00,10000.00,-60000.00,-50000.00,0.00,0.00,26,NULL,NULL,'عمولة الوكيل عن الحجز BK-2026-982421','2026-12-14 08:50:32'),(16,6,NULL,'top_up',0.00,60000.00,-50000.00,10000.00,0.00,0.00,1,NULL,NULL,'سلفه','2026-12-14 09:11:39'),(19,6,106,'credit_usage',50000.00,0.00,10000.00,10000.00,0.00,50000.00,26,NULL,NULL,'تأكيد الحجز BK-2026-991011','2026-12-20 02:42:03'),(20,6,106,'commission',0.00,5.00,10000.00,10005.00,50000.00,50000.00,26,NULL,NULL,'عمولة الوكيل عن الحجز BK-2026-991011','2026-12-20 02:42:03');
/*!40000 ALTER TABLE `agent_wallet_transactions` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `agent_wallets`
--

DROP TABLE IF EXISTS `agent_wallets`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `agent_wallets` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `agent_id` bigint(20) unsigned NOT NULL,
  `currency_id` bigint(20) unsigned NOT NULL,
  `balance` decimal(14,2) NOT NULL DEFAULT 0.00,
  `credit_limit` decimal(14,2) NOT NULL DEFAULT 0.00,
  `used_debt` decimal(14,2) NOT NULL DEFAULT 0.00,
  `minimum_balance` decimal(14,2) NOT NULL DEFAULT 0.00,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_agent_wallet_currency` (`agent_id`,`currency_id`),
  KEY `fk_agent_wallet_currency` (`currency_id`),
  CONSTRAINT `fk_agent_wallet_agent` FOREIGN KEY (`agent_id`) REFERENCES `agents` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_agent_wallet_currency` FOREIGN KEY (`currency_id`) REFERENCES `currencies` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=11 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `agent_wallets`
--

LOCK TABLES `agent_wallets` WRITE;
/*!40000 ALTER TABLE `agent_wallets` DISABLE KEYS */;
INSERT INTO `agent_wallets` VALUES (4,3,1,-20000.00,0.00,20000.00,0.00,'2026-12-18 22:39:22'),(6,5,1,10005.00,50000.00,50000.00,50000.00,'2026-12-20 02:42:03'),(9,7,1,0.00,0.00,0.00,0.00,'2026-12-26 03:00:37'),(10,8,1,0.00,0.00,0.00,0.00,'2026-12-29 00:42:28');
/*!40000 ALTER TABLE `agent_wallets` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_agent_block_after_wallet_update` AFTER UPDATE ON `agent_wallets` FOR EACH ROW BEGIN
    IF NEW.balance < NEW.minimum_balance AND NEW.balance < -NEW.credit_limit THEN
        UPDATE agents SET status = 'financially_blocked'
         WHERE id = NEW.agent_id
           AND block_at_minimum_balance = 1
           AND status = 'active';
    END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `agents`
--

DROP TABLE IF EXISTS `agents`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `agents` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` bigint(20) unsigned DEFAULT NULL,
  `user_id` bigint(20) unsigned NOT NULL,
  `agent_code` char(10) DEFAULT NULL,
  `account_id` bigint(20) unsigned DEFAULT NULL,
  `country_id` bigint(20) unsigned NOT NULL,
  `latitude` decimal(10,7) DEFAULT NULL,
  `longitude` decimal(10,7) DEFAULT NULL,
  `commission_type` enum('percentage','fixed') NOT NULL DEFAULT 'percentage',
  `commission_value` decimal(12,4) NOT NULL DEFAULT 0.0000,
  `status` enum('active','financially_blocked','suspended') NOT NULL DEFAULT 'active',
  `credit_enabled` tinyint(1) NOT NULL DEFAULT 0,
  `block_at_minimum_balance` tinyint(1) NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `user_id` (`user_id`),
  UNIQUE KEY `uq_agents_agent_code` (`agent_code`),
  KEY `fk_agents_company` (`company_id`),
  KEY `fk_agents_country` (`country_id`),
  CONSTRAINT `fk_agents_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_agents_country` FOREIGN KEY (`country_id`) REFERENCES `countries` (`id`),
  CONSTRAINT `fk_agents_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=9 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `agents`
--

LOCK TABLES `agents` WRITE;
/*!40000 ALTER TABLE `agents` DISABLE KEYS */;
INSERT INTO `agents` VALUES (3,1,12,'7381558611',15,1,NULL,NULL,'fixed',0.0000,'financially_blocked',0,0,'2026-08-27 00:13:35','2026-12-20 02:32:13'),(5,2,26,'9000000099',16,1,NULL,NULL,'fixed',5.0000,'active',1,1,'2026-12-10 22:19:56','2026-12-26 02:58:14'),(7,2,56,NULL,17,1,NULL,NULL,'percentage',0.0000,'active',0,0,'2026-12-26 03:00:37','2026-12-26 03:00:37'),(8,2,60,'9001122233',19,1,NULL,NULL,'percentage',5.0000,'active',0,0,'2026-12-29 00:42:28','2026-12-29 00:42:28');
/*!40000 ALTER TABLE `agents` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `android_app_error_reports`
--

DROP TABLE IF EXISTS `android_app_error_reports`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `android_app_error_reports` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `user_id` bigint(20) unsigned DEFAULT NULL,
  `occurred_at` datetime NOT NULL,
  `device_type` varchar(60) NOT NULL DEFAULT '',
  `device_model` varchar(120) NOT NULL DEFAULT '',
  `os_version` varchar(60) NOT NULL DEFAULT '',
  `app_version` varchar(32) NOT NULL DEFAULT '',
  `screen` varchar(160) NOT NULL DEFAULT '',
  `operation` varchar(160) NOT NULL DEFAULT '',
  `error_code` varchar(64) NOT NULL DEFAULT '',
  `message` varchar(1000) NOT NULL DEFAULT '',
  `details_json` text DEFAULT NULL,
  `status` enum('new','reviewing','fixed','unreproducible') NOT NULL DEFAULT 'new',
  `reviewed_by` bigint(20) unsigned DEFAULT NULL,
  `reviewed_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `idx_aer_status` (`status`,`created_at`),
  KEY `idx_aer_version` (`app_version`),
  KEY `idx_aer_user` (`user_id`),
  CONSTRAINT `fk_aer_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=4 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `android_app_error_reports`
--

LOCK TABLES `android_app_error_reports` WRITE;
/*!40000 ALTER TABLE `android_app_error_reports` DISABLE KEYS */;
INSERT INTO `android_app_error_reports` VALUES (1,NULL,'2026-12-16 02:52:25','android','','','1.0.0','checkout','pay','','?????? ????? ??? ?? ???????? ?????','{\"note\": \"ok\"}','new',NULL,NULL,'2026-12-16 02:52:26');
/*!40000 ALTER TABLE `android_app_error_reports` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `android_app_home_elements`
--

DROP TABLE IF EXISTS `android_app_home_elements`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `android_app_home_elements` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `element_type` enum('banner','text','quick_link') NOT NULL DEFAULT 'banner',
  `title_ar` varchar(200) NOT NULL DEFAULT '',
  `title_en` varchar(200) NOT NULL DEFAULT '',
  `body_ar` varchar(600) NOT NULL DEFAULT '',
  `body_en` varchar(600) NOT NULL DEFAULT '',
  `image_path` varchar(255) DEFAULT NULL,
  `link_url` varchar(255) NOT NULL DEFAULT '',
  `link_target` varchar(64) NOT NULL DEFAULT '',
  `is_visible` tinyint(1) NOT NULL DEFAULT 1,
  `sort_order` smallint(6) NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `idx_ahe_visible_order` (`is_visible`,`sort_order`)
) ENGINE=InnoDB AUTO_INCREMENT=4 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `android_app_home_elements`
--

LOCK TABLES `android_app_home_elements` WRITE;
/*!40000 ALTER TABLE `android_app_home_elements` DISABLE KEYS */;
INSERT INTO `android_app_home_elements` VALUES (1,'banner','مرحباً بك في رِحلة','Welcome to Rihla','احجز تذكرتك الآن','Book your ticket now',NULL,'','',1,1,'2026-12-18 22:43:38','2026-12-18 22:43:38'),(2,'quick_link','اتصل بنا','Contact Us','','',NULL,'','',1,2,'2026-12-18 22:43:38','2026-12-18 22:43:38'),(3,'quick_link','الأسئلة الشائعة','FAQ','','',NULL,'','',1,3,'2026-12-18 22:43:38','2026-12-18 22:43:38');
/*!40000 ALTER TABLE `android_app_home_elements` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `android_app_layouts`
--

DROP TABLE IF EXISTS `android_app_layouts`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `android_app_layouts` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `screen_key` varchar(64) NOT NULL,
  `version_number` int(10) unsigned NOT NULL DEFAULT 1,
  `status` enum('draft','published','archived') NOT NULL DEFAULT 'draft',
  `layout_json` longtext NOT NULL,
  `min_app_version` varchar(32) NOT NULL DEFAULT '1.0',
  `schema_version` smallint(5) unsigned NOT NULL DEFAULT 1,
  `change_note` varchar(300) NOT NULL DEFAULT '',
  `created_by` bigint(20) unsigned DEFAULT NULL,
  `published_by` bigint(20) unsigned DEFAULT NULL,
  `published_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `idx_android_layouts_screen_status` (`screen_key`,`status`),
  KEY `idx_android_layouts_screen_version` (`screen_key`,`version_number`),
  KEY `idx_android_layouts_published_at` (`published_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `android_app_layouts`
--

LOCK TABLES `android_app_layouts` WRITE;
/*!40000 ALTER TABLE `android_app_layouts` DISABLE KEYS */;
/*!40000 ALTER TABLE `android_app_layouts` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `android_app_sections`
--

DROP TABLE IF EXISTS `android_app_sections`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `android_app_sections` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `section_key` varchar(64) NOT NULL,
  `title_ar` varchar(160) NOT NULL,
  `title_en` varchar(160) NOT NULL DEFAULT '',
  `description_ar` varchar(400) NOT NULL DEFAULT '',
  `description_en` varchar(400) NOT NULL DEFAULT '',
  `icon` varchar(80) NOT NULL DEFAULT '',
  `image_path` varchar(255) DEFAULT NULL,
  `is_visible` tinyint(1) NOT NULL DEFAULT 1,
  `show_on_home` tinyint(1) NOT NULL DEFAULT 1,
  `show_in_nav` tinyint(1) NOT NULL DEFAULT 1,
  `requires_login` tinyint(1) NOT NULL DEFAULT 0,
  `sort_order` smallint(6) NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_aas_key` (`section_key`)
) ENGINE=InnoDB AUTO_INCREMENT=13 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `android_app_sections`
--

LOCK TABLES `android_app_sections` WRITE;
/*!40000 ALTER TABLE `android_app_sections` DISABLE KEYS */;
INSERT INTO `android_app_sections` VALUES (1,'home','الرئيسية','Home','','','home',NULL,1,1,1,0,1,'2026-12-16 02:15:08','2026-12-16 02:15:08'),(2,'trips','الرحلات','Trips','','','bus',NULL,1,1,1,0,2,'2026-12-16 02:15:08','2026-12-16 02:15:08'),(3,'bookings','حجوزاتي','My Bookings','','','ticket',NULL,1,1,1,1,3,'2026-12-16 02:15:08','2026-12-16 02:15:08'),(4,'tickets','التذاكر','Tickets','','','qr',NULL,1,0,0,1,4,'2026-12-16 02:15:08','2026-12-16 02:15:08'),(5,'saved_passengers','المسافرون','Saved Passengers','','','users',NULL,1,0,0,1,5,'2026-12-16 02:15:08','2026-12-16 02:15:08'),(6,'profile','حسابي','Profile','','','user',NULL,1,0,1,1,6,'2026-12-16 02:15:08','2026-12-16 02:15:08'),(7,'support','الدعم','Support','','','headset',NULL,0,0,0,0,7,'2026-12-16 02:15:08','2026-12-19 01:30:00'),(8,'about','من نحن','About','','','info',NULL,0,0,0,0,8,'2026-12-16 02:15:08','2026-12-19 01:29:59');
/*!40000 ALTER TABLE `android_app_sections` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `android_app_settings`
--

DROP TABLE IF EXISTS `android_app_settings`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `android_app_settings` (
  `id` tinyint(3) unsigned NOT NULL,
  `app_name` varchar(160) NOT NULL DEFAULT '',
  `logo_path` varchar(255) DEFAULT NULL,
  `splash_logo_path` varchar(255) DEFAULT NULL,
  `splash_image_path` varchar(255) DEFAULT NULL,
  `primary_color` varchar(20) NOT NULL DEFAULT '#0b6e4f',
  `secondary_color` varchar(20) NOT NULL DEFAULT '#111111',
  `background_color` varchar(20) NOT NULL DEFAULT '#ffffff',
  `intro_text` varchar(600) NOT NULL DEFAULT '',
  `api_url_development` varchar(255) NOT NULL DEFAULT '',
  `api_url_staging` varchar(255) NOT NULL DEFAULT '',
  `api_url_production` varchar(255) NOT NULL DEFAULT '',
  `api_version` varchar(32) NOT NULL DEFAULT 'v1',
  `connect_timeout_seconds` smallint(5) unsigned NOT NULL DEFAULT 15,
  `response_timeout_seconds` smallint(5) unsigned NOT NULL DEFAULT 30,
  `maintenance_mode` tinyint(1) NOT NULL DEFAULT 0,
  `maintenance_message` varchar(600) NOT NULL DEFAULT '',
  `last_connection_test_at` datetime DEFAULT NULL,
  `last_connection_test_status` varchar(60) NOT NULL DEFAULT '',
  `trusted_api_hosts` text DEFAULT NULL,
  `updated_by` bigint(20) unsigned DEFAULT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `support_email` varchar(190) NOT NULL DEFAULT '',
  `support_phone` varchar(40) NOT NULL DEFAULT '',
  `privacy_url` varchar(255) NOT NULL DEFAULT '',
  `terms_url` varchar(255) NOT NULL DEFAULT '',
  `play_store_url` varchar(255) NOT NULL DEFAULT '',
  `default_language` varchar(12) NOT NULL DEFAULT 'ar',
  `allow_guest_browsing` tinyint(1) NOT NULL DEFAULT 1,
  `push_notifications_enabled` tinyint(1) NOT NULL DEFAULT 1,
  `show_support_contact` tinyint(1) NOT NULL DEFAULT 1,
  `seat_map_style` varchar(24) NOT NULL DEFAULT 'compact',
  `seat_map_template` varchar(24) NOT NULL DEFAULT 'web_like',
  `seat_map_orientation` varchar(16) NOT NULL DEFAULT 'portrait',
  `seat_map_show_legend` tinyint(1) NOT NULL DEFAULT 1,
  `seat_map_show_prices` tinyint(1) NOT NULL DEFAULT 1,
  `seat_map_show_gender` tinyint(1) NOT NULL DEFAULT 1,
  `seat_map_show_vehicle_shell` tinyint(1) NOT NULL DEFAULT 0,
  `seat_map_max_columns` tinyint(3) unsigned NOT NULL DEFAULT 4,
  `seat_numbering_visible` tinyint(1) NOT NULL DEFAULT 1,
  `seat_numbering_format` varchar(12) NOT NULL DEFAULT 'arabic',
  `seat_numbering_prefix` varchar(12) NOT NULL DEFAULT '',
  `seat_numbering_start` smallint(5) unsigned NOT NULL DEFAULT 1,
  `seat_numbering_order` varchar(20) NOT NULL DEFAULT 'row_major',
  `seat_numbering_show_row_label` tinyint(1) NOT NULL DEFAULT 0,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `android_app_settings`
--

LOCK TABLES `android_app_settings` WRITE;
/*!40000 ALTER TABLE `android_app_settings` DISABLE KEYS */;
INSERT INTO `android_app_settings` VALUES (1,'هيّا نسافر','uploads/site/haya-nusafir-logo.png','uploads/site/haya-nusafir-logo.png','uploads/android-test/android-splash-test.png','#0B2D5D','#007BFF','#FFFFFF','تطبيق هيّا نسافر لحجز تذاكر الحافلات والنقل البري.','http://10.0.2.2:8081/rihla-site/api/v1','','','v1',15,30,0,'التطبيق تحت الصيانة حاليًا، يرجى المحاولة لاحقًا.',NULL,'','[\"10.0.2.2:8081\"]',1,'2026-12-22 00:14:20','','','','','','ar',1,1,1,'compact','web_like','portrait',1,1,1,0,4,1,'arabic','',1,'row_major',0);
/*!40000 ALTER TABLE `android_app_settings` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `android_app_versions`
--

DROP TABLE IF EXISTS `android_app_versions`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `android_app_versions` (
  `id` tinyint(3) unsigned NOT NULL,
  `latest_version` varchar(32) NOT NULL DEFAULT '1.0.0',
  `min_supported_version` varchar(32) NOT NULL DEFAULT '1.0.0',
  `update_type` enum('none','optional','forced') NOT NULL DEFAULT 'none',
  `update_message` varchar(600) NOT NULL DEFAULT '',
  `update_url` varchar(255) NOT NULL DEFAULT '',
  `updated_by` bigint(20) unsigned DEFAULT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `android_app_versions`
--

LOCK TABLES `android_app_versions` WRITE;
/*!40000 ALTER TABLE `android_app_versions` DISABLE KEYS */;
INSERT INTO `android_app_versions` VALUES (1,'1.0.0','1.0.0','none','','',NULL,'2026-12-16 02:15:07');
/*!40000 ALTER TABLE `android_app_versions` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `api_tokens`
--

DROP TABLE IF EXISTS `api_tokens`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `api_tokens` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `user_id` bigint(20) unsigned NOT NULL,
  `token_name` varchar(120) NOT NULL,
  `token_hash` char(64) NOT NULL,
  `expires_at` datetime NOT NULL,
  `revoked_at` datetime DEFAULT NULL,
  `last_used_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `token_hash` (`token_hash`),
  KEY `fk_api_tokens_user` (`user_id`),
  CONSTRAINT `fk_api_tokens_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=20 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `api_tokens`
--

LOCK TABLES `api_tokens` WRITE;
/*!40000 ALTER TABLE `api_tokens` DISABLE KEYS */;
INSERT INTO `api_tokens` VALUES (1,1,'تطبيق رحلة Android','5e97eb2ad829fe3dd4d55452b8f351c53823cd0cf8d7d5dec399f3bea9b9b739','2027-01-12 02:03:23',NULL,NULL,'2026-12-13 02:03:23'),(2,30,'تطبيق رحلة Android','f94ec2f5ef338d7f078c645c4a3fc51b0c9f1d8e12f4048053f57512bd538258','2027-01-13 02:39:06',NULL,NULL,'2026-12-14 02:39:06'),(3,31,'تطبيق رحلة Android','4c96308da58417675753e2381c87c93041df29aefd5582294407dbfcfc4cf46f','2027-01-13 11:34:03',NULL,NULL,'2026-12-14 11:34:03'),(5,33,'تطبيق رحلة Android','06abd31eedff4e936875cdbceafc81160dbb20311dbf43784bbb214ff01d08a6','2027-01-13 23:09:04',NULL,NULL,'2026-12-14 23:09:04'),(6,1,'تطبيق رحلة Android','0264ea6700548a2780a4d9a9143d21135aa1b5e1abe7c70ed027e5a0392005db','2027-01-14 00:03:04',NULL,NULL,'2026-12-15 00:03:04'),(16,52,'تطبيق رحلة Android','6d20ee967bcf66bb641d258953cda355d04e10fed7cb2e55072c7aab134441f7','2027-01-16 01:36:50',NULL,'2026-12-26 02:36:28','2026-12-17 01:36:50');
/*!40000 ALTER TABLE `api_tokens` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `audit_logs`
--

DROP TABLE IF EXISTS `audit_logs`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `audit_logs` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `user_id` bigint(20) unsigned DEFAULT NULL,
  `company_id` bigint(20) unsigned DEFAULT NULL,
  `action` varchar(100) NOT NULL,
  `entity_type` varchar(100) NOT NULL,
  `entity_id` bigint(20) unsigned DEFAULT NULL,
  `old_values` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL,
  `new_values` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL,
  `ip_address` varchar(45) DEFAULT NULL,
  `user_agent` varchar(500) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `deleted_at` datetime DEFAULT NULL,
  `deleted_by_user_id` bigint(20) unsigned DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `idx_audit_logs_user_date` (`user_id`,`created_at`),
  KEY `idx_audit_logs_company` (`company_id`),
  KEY `idx_audit_logs_entity` (`entity_id`)
) ENGINE=InnoDB AUTO_INCREMENT=1052 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `audit_logs`
--

LOCK TABLES `audit_logs` WRITE;
/*!40000 ALTER TABLE `audit_logs` DISABLE KEYS */;
INSERT INTO `audit_logs` VALUES (1,1,NULL,'user_logged_in','user',1,NULL,NULL,'127.0.0.1','','2026-08-26 19:52:11',NULL,NULL),(2,1,NULL,'user_logged_in','user',1,NULL,NULL,'127.0.0.1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36','2026-08-26 19:54:42',NULL,NULL),(3,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36','2026-08-26 19:58:09',NULL,NULL),(4,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-08-26 19:58:23',NULL,NULL),(5,1,NULL,'customer_created_by_admin','user',2,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-08-26 19:59:26',NULL,NULL),(7,1,NULL,'user_logged_out','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-08-26 20:25:07',NULL,NULL),(8,1,NULL,'user_logged_out','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36','2026-08-26 20:30:58',NULL,NULL),(9,1,NULL,'user_logged_in','user',1,NULL,NULL,'192.168.0.48','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36','2026-08-26 20:33:50',NULL,NULL),(20,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-08-26 20:37:13',NULL,NULL),(21,3,NULL,'customer_registered','user',3,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36','2026-08-26 20:38:35',NULL,NULL),(22,1,NULL,'country_status_updated','country',1,NULL,'{\"status\":\"active\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-08-26 20:39:07',NULL,NULL),(23,1,NULL,'user_logged_out','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-08-26 20:40:39',NULL,NULL),(24,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-08-26 20:41:44',NULL,NULL),(25,1,NULL,'country_created','country',2,NULL,'{\"code\":\"SR\",\"status\":\"active\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-08-26 20:43:09',NULL,NULL),(26,1,NULL,'user_logged_out','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-08-26 20:44:04',NULL,NULL),(27,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-08-26 20:45:03',NULL,NULL),(28,1,NULL,'country_created','country',3,NULL,'{\"code\":\"FF\",\"status\":\"active\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-08-26 20:49:01',NULL,NULL),(29,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36','2026-08-26 20:49:40',NULL,NULL),(30,1,NULL,'city_created','city',3,NULL,'{\"status\":\"active\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-08-26 21:05:57',NULL,NULL),(31,1,NULL,'user_logged_out','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36','2026-08-26 21:17:21',NULL,NULL),(32,1,NULL,'city_created','city',4,NULL,'{\"status\":\"active\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-08-26 21:23:12',NULL,NULL),(33,1,NULL,'city_created','city',5,NULL,'{\"status\":\"active\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-08-26 21:23:23',NULL,NULL),(34,1,NULL,'city_created','city',6,NULL,'{\"status\":\"active\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-08-26 21:23:34',NULL,NULL),(35,4,NULL,'customer_registered','user',4,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36','2026-08-26 21:24:23',NULL,NULL),(36,4,NULL,'user_logged_out','user',4,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36','2026-08-26 21:27:15',NULL,NULL),(37,1,NULL,'city_updated','city',3,NULL,'{\"name_ar\":\"جده\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-08-26 21:28:26',NULL,NULL),(38,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36','2026-08-26 21:30:40',NULL,NULL),(39,1,NULL,'user_logged_out','user',1,NULL,NULL,'192.168.0.48','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36','2026-08-26 21:30:57',NULL,NULL),(40,1,NULL,'country_created','country',4,NULL,'{\"code\":\"ZZ\",\"status\":\"active\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36','2026-08-26 21:31:00',NULL,NULL),(41,1,NULL,'user_logged_out','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-08-26 21:35:47',NULL,NULL),(42,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-08-26 21:38:04',NULL,NULL),(43,1,NULL,'city_created','city',7,NULL,'{\"status\":\"active\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-08-26 21:39:49',NULL,NULL),(44,1,NULL,'city_created','city',8,NULL,'{\"status\":\"active\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36','2026-08-26 21:40:09',NULL,NULL),(45,1,NULL,'city_status_updated','city',7,NULL,'{\"status\":\"inactive\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36','2026-08-26 21:40:29',NULL,NULL),(46,1,NULL,'city_status_updated','city',7,NULL,'{\"status\":\"active\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36','2026-08-26 21:40:35',NULL,NULL),(47,1,NULL,'city_updated','city',8,NULL,'{\"name_ar\":\"مدينة اختبار محدثة\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36','2026-08-26 21:41:15',NULL,NULL),(48,1,NULL,'subroute_created','route_subroute',2,NULL,'{\"origin_city_id\":1,\"destination_city_id\":3,\"company_amount\":40000,\"amount\":50000,\"currency_id\":1,\"times\":{\"origin_arrival_time\":null,\"origin_departure_time\":\"22:14:00\",\"destination_arrival_time\":\"21:44:00\",\"destination_departure_time\":null}}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-08-26 21:44:23',NULL,NULL),(49,1,NULL,'subroute_created','route_subroute',3,NULL,'{\"origin_city_id\":4,\"destination_city_id\":3,\"company_amount\":40000,\"amount\":45000,\"currency_id\":1,\"times\":{\"origin_arrival_time\":null,\"origin_departure_time\":\"23:15:00\",\"destination_arrival_time\":\"22:45:00\",\"destination_departure_time\":null}}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-08-26 21:45:13',NULL,NULL),(50,1,NULL,'reference_created','currencies',2,NULL,'{\"code\":\"TST\",\"name_ar\":\"عملة اختبار\",\"symbol_ar\":\"ت\",\"decimal_places\":2}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36','2026-08-26 21:46:03',NULL,NULL),(51,1,NULL,'reference_created','exchange-rates',1,NULL,'{\"base_currency_id\":1,\"quote_currency_id\":2,\"rate\":250,\"effective_at\":\"2026-08-26 18:46:03\",\"expires_at\":null,\"created_by\":1}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36','2026-08-26 21:46:03',NULL,NULL),(52,1,2,'route_composed_from_subroutes','route',7,NULL,'{\"code\":\"RT-000007\",\"subroute_ids\":[2,3],\"currency_id\":1,\"composition\":\"common_destination_branch\"}','','','2026-08-26 22:02:29',NULL,NULL),(53,1,2,'main_route_created','route',7,NULL,'{\"code\":\"RT-000007\",\"route_type\":\"normal\",\"status\":\"active\",\"subroute_ids\":[2,3]}','','','2026-08-26 22:02:29',NULL,NULL),(54,1,2,'main_route_updated','route',7,'{\"id\":7,\"company_id\":2,\"code\":\"RT-000007\",\"name_ar\":\"مسار تجريبي المتصدار\",\"route_type\":\"normal\",\"journey_type\":\"indirect\",\"status\":\"active\"}','{\"name_ar\":\"صنعاء - جده\",\"route_type\":\"normal\",\"status\":\"active\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-08-26 22:03:43',NULL,NULL),(55,1,2,'recurring_trips_created','trip_recurrence',NULL,NULL,'{\"recurrence_group\":\"RG-5A24659939F9\",\"count\":2,\"route_id\":7,\"route_subroute_id\":2,\"bus_id\":null}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-08-26 22:04:31',NULL,NULL),(56,1,NULL,'user_logged_out','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36','2026-08-26 22:19:38',NULL,NULL),(57,1,NULL,'user_logged_in','user',1,NULL,NULL,'192.168.0.48','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36','2026-08-26 22:24:40',NULL,NULL),(58,1,NULL,'site_brand_media_updated','site_settings',1,NULL,'{\"slot\":\"logo\",\"path\":\"uploads\\/site\\/logo.png\"}','192.168.0.48','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36','2026-08-26 22:25:25',NULL,NULL),(59,5,NULL,'customer_registered','user',5,NULL,NULL,'::1','curl/8.21.0','2026-08-26 22:25:28',NULL,NULL),(60,1,NULL,'site_brand_media_updated','site_settings',1,NULL,'{\"slot\":\"icon\",\"path\":\"uploads\\/site\\/icon.png\"}','192.168.0.48','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36','2026-08-26 22:25:31',NULL,NULL),(61,1,NULL,'site_settings_updated','site_settings',1,NULL,'{\"site_name_ar\":\"منصة رحلة\",\"tagline_ar\":\"احجز رحلتك بسهولة وأمان\",\"footer_text_ar\":\"© 2026 منصة رحلة\"}','192.168.0.48','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36','2026-08-26 22:25:34',NULL,NULL),(62,1,NULL,'site_settings_updated','site_settings',1,NULL,'{\"site_name_ar\":\"منصة رحلة\",\"tagline_ar\":\"احجز رحلتك بسهولة وأمان\",\"footer_text_ar\":\"© 2026 منصة رحلة\"}','192.168.0.48','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36','2026-08-26 22:25:38',NULL,NULL),(63,1,NULL,'site_settings_updated','site_settings',1,NULL,'{\"site_name_ar\":\"منصة رحلة\",\"tagline_ar\":\"احجز رحلتك بسهولة وأمان\",\"footer_text_ar\":\"© 2026 منصة رحلة\"}','192.168.0.48','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36','2026-08-26 22:25:42',NULL,NULL),(64,1,NULL,'site_settings_updated','site_settings',1,NULL,'{\"site_name_ar\":\"منصة رحلة\",\"tagline_ar\":\"احجز رحلتك بسهولة وأمان\",\"footer_text_ar\":\"© 2026 منصة رحلة\"}','192.168.0.48','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36','2026-08-26 22:25:43',NULL,NULL),(65,1,NULL,'site_settings_updated','site_settings',1,NULL,'{\"site_name_ar\":\"منصة رحلة\",\"tagline_ar\":\"احجز رحلتك بسهولة وأمان\",\"footer_text_ar\":\"© 2026 منصة رحلة\"}','192.168.0.48','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36','2026-08-26 22:25:44',NULL,NULL),(66,1,NULL,'site_settings_updated','site_settings',1,NULL,'{\"site_name_ar\":\"منصة رحلة\",\"tagline_ar\":\"احجز رحلتك بسهولة وأمان\",\"footer_text_ar\":\"© 2026 منصة رحلة\"}','192.168.0.48','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36','2026-08-26 22:25:45',NULL,NULL),(67,1,NULL,'site_settings_updated','site_settings',1,NULL,'{\"site_name_ar\":\"منصة رحلة\",\"tagline_ar\":\"احجز رحلتك بسهولة وأمان\",\"footer_text_ar\":\"© 2026 منصة رحلة\"}','192.168.0.48','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36','2026-08-26 22:25:45',NULL,NULL),(68,1,NULL,'site_settings_updated','site_settings',1,NULL,'{\"site_name_ar\":\"منصة رحلة\",\"tagline_ar\":\"احجز رحلتك بسهولة وأمان\",\"footer_text_ar\":\"© 2026 منصة رحلة\"}','192.168.0.48','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36','2026-08-26 22:25:46',NULL,NULL),(69,1,NULL,'site_settings_updated','site_settings',1,NULL,'{\"site_name_ar\":\"منصة رحلة\",\"tagline_ar\":\"احجز رحلتك بسهولة وأمان\",\"footer_text_ar\":\"© 2026 منصة رحلة\"}','192.168.0.48','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36','2026-08-26 22:25:52',NULL,NULL),(70,1,NULL,'site_settings_updated','site_settings',1,NULL,'{\"site_name_ar\":\"منصة رحلة\",\"tagline_ar\":\"احجز رحلتك بسهولة وأمان\",\"footer_text_ar\":\"© 2026 منصة رحلة\"}','192.168.0.48','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36','2026-08-26 22:25:58',NULL,NULL),(71,1,NULL,'site_settings_updated','site_settings',1,NULL,'{\"site_name_ar\":\"منصة رحلة\",\"tagline_ar\":\"احجز رحلتك بسهولة وأمان\",\"footer_text_ar\":\"© 2026 منصة رحلة\"}','192.168.0.48','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36','2026-08-26 22:25:59',NULL,NULL),(72,1,NULL,'site_settings_updated','site_settings',1,NULL,'{\"site_name_ar\":\"منصة رحلة\",\"tagline_ar\":\"احجز رحلتك بسهولة وأمان\",\"footer_text_ar\":\"© 2026 منصة رحلة\"}','192.168.0.48','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36','2026-08-26 22:25:59',NULL,NULL),(73,5,NULL,'user_profile_updated','user',5,NULL,'{\"password_changed\":false}','::1','curl/8.21.0','2026-08-26 22:26:06',NULL,NULL),(74,1,NULL,'site_settings_updated','site_settings',1,NULL,'{\"site_name_ar\":\"منصة رحلة\",\"tagline_ar\":\"احجز رحلتك بسهولة وأمان\",\"footer_text_ar\":\"© 2026 منصة رحلة\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-08-26 22:26:10',NULL,NULL),(75,5,NULL,'user_logged_in','user',5,NULL,NULL,'::1','curl/8.21.0','2026-08-26 22:26:22',NULL,NULL),(76,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','curl/8.21.0','2026-08-26 22:26:57',NULL,NULL),(77,5,2,'booking_created','booking',1,NULL,'{\"status\":\"pending\",\"booking_number\":\"BK-2026-001171\"}','::1','curl/8.21.0','2026-08-26 22:29:56',NULL,NULL),(78,6,NULL,'customer_registered','user',6,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-08-26 22:30:00',NULL,NULL),(79,6,NULL,'user_profile_image_updated','user',6,NULL,'{\"path\":\"uploads\\/profiles\\/user_6_62b69ea3d2.jpg\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-08-26 22:30:01',NULL,NULL),(80,5,NULL,'user_logged_in','user',5,NULL,NULL,'::1','curl/8.21.0','2026-08-26 22:30:34',NULL,NULL),(81,1,NULL,'customer_updated_by_admin','customer',4,NULL,NULL,'::1','curl/8.21.0','2026-08-26 22:31:46',NULL,NULL),(82,1,NULL,'customer_updated_by_admin','customer',4,NULL,NULL,'::1','curl/8.21.0','2026-08-26 22:31:49',NULL,NULL),(83,1,NULL,'customer_updated_by_admin','customer',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-08-26 22:33:50',NULL,NULL),(84,1,NULL,'user_logged_in','user',1,NULL,NULL,'10.158.235.1','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36','2026-08-26 20:40:27',NULL,NULL),(85,1,NULL,'user_logged_in','user',1,NULL,NULL,'10.158.235.1','Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36; Manus-User/1.0','2026-08-26 20:49:37',NULL,NULL),(86,1,NULL,'user_logged_in','user',1,NULL,NULL,'10.16.114.1','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36','2026-08-26 21:27:36',NULL,NULL),(87,1,2,'trip_prices_bulk_updated','trip',3,NULL,'{\"from\":\"2026-08-27\",\"to\":\"2026-08-29\"}','10.16.114.1','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36','2026-08-26 21:39:24',NULL,NULL),(88,1,1,'trip_created','trip',4,NULL,'{\"trip_number\":\"TEST-COMM-004442\",\"route_subroute_id\":1}','','','2026-08-26 21:44:42',NULL,NULL),(93,1,1,'trip_prices_bulk_updated','trip',1,NULL,'{\"from\":\"2026-08-27\",\"to\":\"2026-08-27\"}','','','2026-08-26 22:14:10',NULL,NULL),(94,1,1,'trip_prices_bulk_updated','trip',1,NULL,'{\"from\":\"2026-08-27\",\"to\":\"2026-08-27\"}','','','2026-08-26 22:14:10',NULL,NULL),(95,9,NULL,'customer_registered','user',9,NULL,NULL,'10.16.114.1','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/150.0.0.0 Mobile Safari/537.36','2026-08-26 22:15:48',NULL,NULL),(96,9,2,'booking_created','booking',5,NULL,'{\"status\":\"pending\",\"booking_number\":\"BK-2026-860382\"}','10.16.114.1','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/150.0.0.0 Mobile Safari/537.36','2026-08-26 22:18:09',NULL,NULL),(97,1,2,'booking_confirmed','booking',5,'{\"status\":\"pending\"}','{\"status\":\"confirmed\"}','10.16.114.1','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36','2026-08-26 22:20:53',NULL,NULL),(98,1,NULL,'user_logged_in','user',1,NULL,NULL,'127.0.0.1','Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36; Manus-User/1.0','2026-08-26 22:28:26',NULL,NULL),(99,1,NULL,'user_logged_out','user',1,NULL,NULL,'127.0.0.1','Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36; Manus-User/1.0','2026-08-26 22:50:22',NULL,NULL),(100,NULL,NULL,'customer_registered','user',10,NULL,NULL,'127.0.0.1','Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36; Manus-User/1.0','2026-08-26 22:51:48',NULL,NULL),(101,1,NULL,'user_logged_in','user',1,NULL,NULL,'127.0.0.1','Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36; Manus-User/1.0','2026-08-26 22:53:10',NULL,NULL),(102,NULL,2,'booking_expired_on_request','booking',1,'{\"status\":\"pending\"}','{\"status\":\"expired\"}','127.0.0.1','curl/8.5.0','2026-08-26 23:02:34',NULL,NULL),(103,1,2,'ticket_updated','ticket',1,'{\"seat_id\":33}','{\"seat_id\":33,\"gender\":\"female\"}','10.16.114.1','Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36; Manus-User/1.0','2026-08-26 23:05:20',NULL,NULL),(104,1,2,'ticket_updated','ticket',1,'{\"seat_id\":33}','{\"seat_id\":33,\"gender\":\"female\"}','10.16.114.1','Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36; Manus-User/1.0','2026-08-26 23:06:58',NULL,NULL),(105,11,NULL,'customer_registered','user',11,NULL,NULL,'10.16.114.1','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) SamsungBrowser/30.0 Chrome/143.0.0.0 Mobile Safari/537.36','2026-08-26 23:10:33',NULL,NULL),(106,11,2,'booking_created','booking',31,NULL,'{\"status\":\"pending\",\"booking_number\":\"BK-2026-761472\",\"customer_name\":\"محمد محمد حسين الغزالي\"}','10.16.114.1','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) SamsungBrowser/30.0 Chrome/143.0.0.0 Mobile Safari/537.36','2026-08-26 23:11:51',NULL,NULL),(107,1,2,'booking_confirmed','booking',31,'{\"status\":\"pending\"}','{\"status\":\"confirmed\"}','10.16.114.1','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36','2026-08-26 23:12:33',NULL,NULL),(108,11,NULL,'user_profile_updated','user',11,NULL,'{\"password_changed\":false}','10.16.114.1','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) SamsungBrowser/30.0 Chrome/143.0.0.0 Mobile Safari/537.36','2026-08-26 23:25:37',NULL,NULL),(109,11,NULL,'user_profile_image_updated','user',11,NULL,'{\"path\":\"uploads\\/profiles\\/user_11_cb0974350f.jpg\"}','10.16.114.1','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) SamsungBrowser/30.0 Chrome/143.0.0.0 Mobile Safari/537.36','2026-08-26 23:25:38',NULL,NULL),(110,1,1,'agent_created_by_admin','agent',3,NULL,NULL,'10.16.114.1','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36','2026-08-27 00:13:35',NULL,NULL),(111,1,NULL,'reference_created','stations',5,NULL,'{\"city_id\":4,\"name_ar\":\"الغزالي معبر\",\"address\":\"الغزالي معبر\",\"latitude\":null,\"longitude\":null,\"station_type\":\"company\",\"company_id\":2,\"agent_id\":null}','10.16.114.1','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36','2026-08-27 00:14:51',NULL,NULL),(112,12,1,'user_logged_in','user',12,NULL,NULL,'10.16.114.1','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36','2026-08-27 00:23:27',NULL,NULL),(113,1,NULL,'site_settings_updated','site_settings',1,NULL,'{\"site_name_ar\":\"منصة رحلتي\",\"tagline_ar\":\"احجز رحلتك بسهولة وأمان\",\"footer_text_ar\":\"© 2026 منصة رحلة\"}','10.16.114.1','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36','2026-08-27 00:29:39',NULL,NULL),(114,1,NULL,'site_settings_updated','site_settings',1,NULL,'{\"site_name_ar\":\"منصة رحلتي\",\"tagline_ar\":\"احجز رحلتك بسهولة وأمان\",\"footer_text_ar\":\"© 2026 منصة رحلة\"}','10.16.114.1','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36','2026-08-27 00:29:43',NULL,NULL),(115,1,1,'agent_wallet_credited','agent_wallet',4,'{\"balance\":0}','{\"balance\":\"50000.00\",\"reason\":\"تحويل\"}','10.16.114.1','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36','2026-08-27 00:40:40',NULL,NULL),(116,1,1,'agent_wallet_credited','agent_wallet',4,'{\"balance\":50000}','{\"balance\":\"100000.00\",\"reason\":\"تحويل\"}','10.16.114.1','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36','2026-08-27 00:40:41',NULL,NULL),(117,1,1,'booking_created','booking',35,NULL,'{\"status\":\"pending\",\"booking_number\":\"BK-2026-754122\",\"customer_name\":\"عميل غير مسمى\"}','','','2026-08-27 01:14:39',NULL,NULL),(118,1,1,'payment_received','payment',1,'{\"status\":\"pending\"}','{\"status\":\"completed\",\"channel\":\"company\"}','','','2026-08-27 01:14:39',NULL,NULL),(119,1,1,'booking_confirmed','booking',35,'{\"status\":\"pending\"}','{\"status\":\"confirmed\"}','','','2026-08-27 01:14:39',NULL,NULL),(120,1,1,'booking_created','booking',36,NULL,'{\"status\":\"pending\",\"booking_number\":\"BK-2026-257818\",\"customer_name\":\"عميل غير مسمى\"}','','','2026-08-27 01:14:39',NULL,NULL),(121,1,1,'payment_received','payment',2,'{\"status\":\"pending\"}','{\"status\":\"completed\",\"channel\":\"bank_transfer\"}','','','2026-08-27 01:14:39',NULL,NULL),(122,1,1,'booking_confirmed','booking',36,'{\"status\":\"pending\"}','{\"status\":\"confirmed\"}','','','2026-08-27 01:14:39',NULL,NULL),(123,1,1,'booking_created','booking',38,NULL,'{\"status\":\"pending\",\"booking_number\":\"BK-2026-112062\",\"customer_name\":\"عميل غير مسمى\"}','','','2026-08-27 01:15:23',NULL,NULL),(124,1,1,'payment_received','payment',3,'{\"status\":\"pending\"}','{\"status\":\"completed\",\"channel\":\"company\"}','','','2026-08-27 01:15:23',NULL,NULL),(125,1,1,'booking_confirmed','booking',38,'{\"status\":\"pending\"}','{\"status\":\"confirmed\"}','','','2026-08-27 01:15:23',NULL,NULL),(126,1,1,'booking_created','booking',39,NULL,'{\"status\":\"pending\",\"booking_number\":\"BK-2026-091397\",\"customer_name\":\"عميل غير مسمى\"}','','','2026-08-27 01:15:23',NULL,NULL),(127,1,1,'payment_received','payment',4,'{\"status\":\"pending\"}','{\"status\":\"completed\",\"channel\":\"bank_transfer\"}','','','2026-08-27 01:15:23',NULL,NULL),(128,1,1,'booking_confirmed','booking',39,'{\"status\":\"pending\"}','{\"status\":\"confirmed\"}','','','2026-08-27 01:15:23',NULL,NULL),(129,12,1,'booking_created','booking',40,NULL,'{\"status\":\"pending\",\"booking_number\":\"BK-2026-677629\",\"customer_name\":\"عميل غير مسمى\"}','','','2026-08-27 01:15:23',NULL,NULL),(130,1,1,'payment_received','payment',5,'{\"status\":\"pending\"}','{\"status\":\"completed\",\"channel\":\"agent\"}','','','2026-08-27 01:15:23',NULL,NULL),(131,1,1,'booking_confirmed','booking',40,'{\"status\":\"pending\"}','{\"status\":\"confirmed\"}','','','2026-08-27 01:15:23',NULL,NULL),(133,1,1,'payment_received','payment',6,'{\"status\":\"pending\"}','{\"status\":\"completed\",\"channel\":\"company\"}','','','2026-08-27 01:15:59',NULL,NULL),(136,1,1,'payment_received','payment',7,'{\"status\":\"pending\"}','{\"status\":\"completed\",\"channel\":\"bank_transfer\"}','','','2026-08-27 01:15:59',NULL,NULL),(139,1,1,'payment_received','payment',8,'{\"status\":\"pending\"}','{\"status\":\"completed\",\"channel\":\"agent\"}','','','2026-08-27 01:15:59',NULL,NULL),(142,1,1,'payment_received','payment',9,'{\"status\":\"pending\"}','{\"status\":\"completed\",\"channel\":\"company\"}','','','2026-08-27 01:16:14',NULL,NULL),(145,1,1,'payment_received','payment',10,'{\"status\":\"pending\"}','{\"status\":\"completed\",\"channel\":\"bank_transfer\"}','','','2026-08-27 01:16:14',NULL,NULL),(148,1,1,'payment_received','payment',11,'{\"status\":\"pending\"}','{\"status\":\"completed\",\"channel\":\"agent\"}','','','2026-08-27 01:16:14',NULL,NULL),(155,1,1,'payment_received','payment',14,'{\"status\":\"pending\"}','{\"status\":\"completed\",\"channel\":\"company\"}','','','2026-08-27 01:35:57',NULL,NULL),(158,1,1,'payment_received','payment',15,'{\"status\":\"pending\"}','{\"status\":\"completed\",\"channel\":\"bank_transfer\"}','','','2026-08-27 01:35:57',NULL,NULL),(161,1,1,'payment_received','payment',16,'{\"status\":\"pending\"}','{\"status\":\"completed\",\"channel\":\"agent\"}','','','2026-08-27 01:35:57',NULL,NULL),(163,1,NULL,'site_settings_updated','site_settings',1,NULL,'{\"site_name_ar\":\"منصة رحلتي\",\"tagline_ar\":\"احجز رحلتك بسهولة وأمان\",\"footer_text_ar\":\"© 2026 منصة رحلة\"}','127.0.0.1','Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36; Manus-User/1.0','2026-08-27 01:51:52',NULL,NULL),(166,1,NULL,'user_logged_in','user',1,NULL,NULL,'185.97.92.116','Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36; Manus-User/1.0','2026-08-27 08:53:33',NULL,NULL),(167,1,NULL,'user_logged_out','user',1,NULL,NULL,'196.188.224.101','Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36; Manus-User/1.0','2026-08-27 09:28:05',NULL,NULL),(168,1,NULL,'user_logged_in','user',1,NULL,NULL,'196.188.224.101','Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36; Manus-User/1.0','2026-08-27 09:28:28',NULL,NULL),(169,1,NULL,'user_logged_in','user',1,NULL,NULL,'31.31.191.242','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36','2026-08-27 09:37:56',NULL,NULL),(170,1,NULL,'user_logged_in','user',1,NULL,NULL,'185.80.143.163','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36','2026-08-27 14:50:52',NULL,NULL),(171,1,2,'trip_status_updated','trip',3,NULL,'{\"status\":\"expired\"}','185.80.143.163','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36','2026-08-27 15:00:42',NULL,NULL),(172,1,2,'recurring_trips_created','trip_recurrence',NULL,NULL,'{\"recurrence_group\":\"RG-CA1AB2652DAD\",\"count\":3,\"route_id\":7,\"route_subroute_id\":2,\"bus_id\":null}','185.80.143.163','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36','2026-08-27 15:01:49',NULL,NULL),(173,1,2,'booking_created','booking',61,NULL,'{\"status\":\"pending\",\"booking_number\":\"BK-2026-147267\",\"customer_name\":\"عميل غير مسمى\"}','185.80.143.163','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36','2026-08-27 15:04:43',NULL,NULL),(174,13,NULL,'customer_registered','user',13,NULL,NULL,'196.217.87.103','Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36; Manus-User/1.0','2026-08-27 18:28:21',NULL,NULL),(175,13,2,'booking_created','booking',62,NULL,'{\"status\":\"pending\",\"booking_number\":\"BK-2026-321289\",\"customer_name\":\"سارة اختبار\"}','196.217.87.103','Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36; Manus-User/1.0','2026-08-27 18:32:29',NULL,NULL),(176,1,NULL,'user_logged_in','user',1,NULL,NULL,'185.80.143.183','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36','2026-08-27 18:35:46',NULL,NULL),(177,NULL,2,'booking_expired_on_request','booking',61,'{\"status\":\"pending\"}','{\"status\":\"expired\"}','95.186.151.225','Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36','2026-08-29 19:05:15',NULL,NULL),(178,NULL,2,'booking_expired_on_request','booking',62,'{\"status\":\"pending\"}','{\"status\":\"expired\"}','95.186.151.225','Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36','2026-08-29 19:05:15',NULL,NULL),(179,1,NULL,'user_logged_in','user',1,NULL,NULL,'64.65.68.192','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Mobile Safari/537.36','2026-08-31 17:54:13',NULL,NULL),(191,1,NULL,'city_created','city',9,NULL,'{\"status\":\"active\"}','64.65.68.192','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Mobile Safari/537.36','2026-08-31 18:01:28',NULL,NULL),(192,1,NULL,'city_created','city',10,NULL,'{\"status\":\"active\"}','64.65.68.192','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Mobile Safari/537.36','2026-08-31 18:01:47',NULL,NULL),(193,1,NULL,'city_created','city',11,NULL,'{\"status\":\"active\"}','64.65.68.192','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Mobile Safari/537.36','2026-08-31 18:02:01',NULL,NULL),(194,1,NULL,'city_updated','city',10,NULL,'{\"name_ar\":\"تعز المدينه\"}','64.65.68.192','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Mobile Safari/537.36','2026-08-31 18:02:24',NULL,NULL),(195,1,NULL,'city_created','city',12,NULL,'{\"status\":\"active\"}','64.65.68.192','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Mobile Safari/537.36','2026-08-31 18:02:44',NULL,NULL),(196,1,NULL,'city_created','city',13,NULL,'{\"status\":\"active\"}','64.65.68.192','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Mobile Safari/537.36','2026-08-31 18:03:10',NULL,NULL),(197,1,NULL,'city_created','city',14,NULL,'{\"status\":\"active\"}','64.65.68.192','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Mobile Safari/537.36','2026-08-31 18:03:25',NULL,NULL),(198,1,NULL,'user_logged_in','user',1,NULL,NULL,'5.163.88.186','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Mobile Safari/537.36','2026-09-01 21:46:22',NULL,NULL),(199,1,NULL,'user_logged_in','user',1,NULL,NULL,'51.39.232.139','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-09-05 05:29:19',NULL,NULL),(200,1,2,'recurring_trips_created','trip_recurrence',NULL,NULL,'{\"recurrence_group\":\"RG-CD2770C7ABC3\",\"count\":8,\"route_id\":7,\"route_subroute_id\":2,\"bus_id\":null}','51.39.232.139','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-09-05 05:30:41',NULL,NULL),(201,1,2,'booking_created','booking',63,NULL,'{\"status\":\"pending\",\"booking_number\":\"BK-2026-062371\",\"customer_name\":\"عميل غير مسمى\"}','51.39.232.139','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-09-05 05:31:40',NULL,NULL),(202,1,2,'booking_confirmed','booking',63,'{\"status\":\"pending\"}','{\"status\":\"confirmed\"}','51.39.232.139','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-09-05 05:32:15',NULL,NULL),(203,1,NULL,'user_logged_in','user',1,NULL,NULL,'51.253.247.159','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Mobile Safari/537.36','2026-09-05 05:43:22',NULL,NULL),(204,1,NULL,'user_logged_in','user',1,NULL,NULL,'51.253.247.159','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Mobile Safari/537.36','2026-09-05 05:44:05',NULL,NULL),(205,1,NULL,'user_logged_in','user',1,NULL,NULL,'51.253.247.159','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Mobile Safari/537.36','2026-09-05 05:45:51',NULL,NULL),(206,1,NULL,'user_logged_in','user',1,NULL,NULL,'51.39.232.139','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-09-06 07:30:44',NULL,NULL),(207,1,NULL,'city_updated','city',8,NULL,'{\"name_ar\":\"المدينه المنورة\"}','51.39.232.139','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-09-06 07:31:36',NULL,NULL),(208,1,NULL,'city_created','city',15,NULL,'{\"status\":\"active\"}','51.39.232.139','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-09-06 07:31:59',NULL,NULL),(215,1,NULL,'reference_created','currencies',3,NULL,'{\"code\":\"SER\",\"name_ar\":\"ريال سعودي\",\"symbol_ar\":\"ر.ي\",\"decimal_places\":2,\"is_default\":0}','51.39.232.139','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-09-06 07:38:09',NULL,NULL),(216,1,NULL,'subroute_created','route_subroute',4,NULL,'{\"origin_city_id\":3,\"destination_city_id\":5,\"company_amount\":150,\"amount\":250,\"currency_id\":3,\"times\":{\"origin_arrival_time\":null,\"origin_departure_time\":\"09:30:00\",\"destination_arrival_time\":\"09:00:00\",\"destination_departure_time\":null}}','51.39.232.139','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-09-06 07:39:22',NULL,NULL),(217,1,NULL,'subroute_created','route_subroute',5,NULL,'{\"origin_city_id\":7,\"destination_city_id\":5,\"company_amount\":150,\"amount\":250,\"currency_id\":3,\"times\":{\"origin_arrival_time\":null,\"origin_departure_time\":\"10:09:00\",\"destination_arrival_time\":\"09:39:00\",\"destination_departure_time\":null}}','51.39.232.139','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-09-06 07:39:53',NULL,NULL),(218,1,4,'route_composed_from_subroutes','route',9,NULL,'{\"code\":\"RT-000009\",\"subroute_ids\":[5],\"currency_id\":3}','51.39.232.139','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-09-06 07:40:43',NULL,NULL),(219,1,4,'main_route_created','route',9,NULL,'{\"code\":\"RT-000009\",\"route_type\":\"normal\",\"status\":\"active\",\"subroute_ids\":[5]}','51.39.232.139','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-09-06 07:40:43',NULL,NULL),(220,1,4,'recurring_trips_created','trip_recurrence',NULL,NULL,'{\"recurrence_group\":\"RG-14DA1DC21250\",\"count\":5,\"route_id\":9,\"route_subroute_id\":5,\"bus_id\":null}','51.39.232.139','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-09-06 07:41:21',NULL,NULL),(221,14,NULL,'customer_registered','user',14,NULL,NULL,'51.235.61.95','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Mobile Safari/537.36','2026-09-06 07:42:34',NULL,NULL),(222,14,4,'booking_created','booking',64,NULL,'{\"status\":\"pending\",\"booking_number\":\"BK-2026-984916\",\"customer_name\":\"صلاح محمد\"}','51.235.61.95','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Mobile Safari/537.36','2026-09-06 07:44:17',NULL,NULL),(223,1,4,'booking_confirmed','booking',64,'{\"status\":\"pending\"}','{\"status\":\"confirmed\"}','51.39.232.139','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-09-06 07:45:30',NULL,NULL),(224,1,NULL,'user_logged_in','user',1,NULL,NULL,'51.235.91.171','Mozilla/5.0 (Linux; Android 14; V35 Build/UP1A.231005.007; wv) AppleWebKit/537.36 (KHTML, like Gecko) Version/4.0 Chrome/151.0.7922.199 Mobile Safari/537.36','2026-09-06 15:58:51',NULL,NULL),(225,14,NULL,'user_logged_out','user',14,NULL,NULL,'5.163.70.71','Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-09-06 16:01:57',NULL,NULL),(226,1,NULL,'user_logged_in','user',1,NULL,NULL,'5.163.70.71','Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-09-06 16:02:10',NULL,NULL),(227,1,NULL,'user_logged_in','user',1,NULL,NULL,'176.16.15.27','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36','2026-09-07 11:55:49',NULL,NULL),(228,1,NULL,'user_logged_in','user',1,NULL,NULL,'51.253.228.173','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Mobile Safari/537.36','2026-09-08 19:43:54',NULL,NULL),(229,1,NULL,'user_logged_in','user',1,NULL,NULL,'110.238.41.181','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Mobile Safari/537.36','2026-11-28 14:42:55',NULL,NULL),(230,1,NULL,'user_logged_in','user',1,NULL,NULL,'9.246.72.160','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Mobile Safari/537.36','2026-11-29 07:01:05',NULL,NULL),(231,1,NULL,'user_logged_in','user',1,NULL,NULL,'9.246.72.160','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Mobile Safari/537.36','2026-11-29 07:01:30',NULL,NULL),(232,1,NULL,'user_logged_in','user',1,NULL,NULL,'31.31.189.187','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Mobile Safari/537.36','2026-11-30 11:41:48',NULL,NULL),(233,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-01 23:51:23',NULL,NULL),(234,1,2,'trip_created','trip',23,NULL,'{\"trip_number\":\"TR-20261202-007-002\",\"route_subroute_id\":2}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-02 00:05:51',NULL,NULL),(235,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Trae/1.107.1 Chrome/142.0.7444.235 Electron/39.2.7 Safari/537.36','2026-12-02 00:23:00',NULL,NULL),(236,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-02 00:27:24',NULL,NULL),(237,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-02 00:39:31',NULL,NULL),(238,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-02 01:00:20',NULL,NULL),(239,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-03 16:54:41',NULL,NULL),(240,1,2,'recurring_trips_created','trip_recurrence',NULL,NULL,'{\"recurrence_group\":\"RG-642CD306F764\",\"count\":19,\"route_id\":7,\"route_subroute_id\":2,\"bus_id\":null}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-03 17:06:47',NULL,NULL),(241,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-03 17:09:40',NULL,NULL),(242,1,2,'admin_user_created','user',15,NULL,'{\"role_code\":\"accountant\",\"status\":\"active\"}','','','2026-12-03 21:00:52',NULL,NULL),(243,1,0,'admin_user_created','user',16,NULL,'{\"role_code\":\"customer\",\"status\":\"active\"}','','','2026-12-03 21:00:55',NULL,NULL),(244,1,2,'admin_user_created','user',17,NULL,'{\"role_code\":\"agent\",\"status\":\"active\"}','','','2026-12-03 21:00:56',NULL,NULL),(245,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-03 21:24:16',NULL,NULL),(246,1,0,'admin_user_created','user',18,NULL,'{\"role_code\":\"user\",\"status\":\"active\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-03 21:25:37',NULL,NULL),(247,1,NULL,'admin_user_updated','user',18,NULL,'{\"status\":\"active\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-03 21:26:09',NULL,NULL),(248,1,NULL,'admin_user_status_updated','user',18,NULL,'{\"status\":\"suspended\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-03 21:26:27',NULL,NULL),(249,1,NULL,'admin_user_deleted','user',18,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-03 21:30:49',NULL,NULL),(250,1,NULL,'admin_user_deleted','user',17,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-03 21:31:04',NULL,NULL),(251,1,2,'admin_user_created','user',19,NULL,'{\"role_code\":\"company_admin\",\"status\":\"active\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-03 21:31:24',NULL,NULL),(252,1,NULL,'password_policy_updated','site_settings',1,NULL,'{\"password_policy\":\"complex\",\"password_min_length\":14}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-03 21:51:36',NULL,NULL),(253,1,4,'admin_user_created','user',20,NULL,'{\"role_code\":\"company_admin\",\"status\":\"active\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-03 22:04:47',NULL,NULL),(254,1,NULL,'user_logged_out','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-03 22:05:28',NULL,NULL),(255,20,4,'user_logged_in','user',20,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-03 22:05:48',NULL,NULL),(256,1,NULL,'password_policy_updated','site_settings',1,NULL,'{\"password_policy\":\"numeric\",\"password_min_length\":0}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-03 22:12:56',NULL,NULL),(257,20,4,'user_logged_out','user',20,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-03 22:15:50',NULL,NULL),(258,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-03 22:17:17',NULL,NULL),(259,1,NULL,'password_policy_updated','site_settings',1,NULL,'{\"password_policy\":\"numeric\",\"password_min_length\":0}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-03 22:17:51',NULL,NULL),(260,1,NULL,'password_policy_updated','site_settings',1,NULL,'{\"password_policy\":\"medium\",\"password_min_length\":10}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-03 22:18:20',NULL,NULL),(261,1,NULL,'password_policy_updated','site_settings',1,NULL,'{\"password_policy\":\"numeric\",\"password_min_length\":0}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-03 22:21:08',NULL,NULL),(262,1,0,'admin_user_created','user',21,NULL,'{\"role_code\":\"customer\",\"status\":\"active\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-03 22:21:57',NULL,NULL),(263,1,NULL,'role_permissions_updated','role',7,NULL,'{\"permission_ids\":[5,17,11]}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-03 22:24:42',NULL,NULL),(264,1,NULL,'role_permissions_updated','role',7,NULL,'{\"permission_ids\":[5,11]}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-03 22:26:03',NULL,NULL),(265,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-03 22:30:32',NULL,NULL),(266,1,NULL,'role_permissions_updated','role',7,NULL,'{\"permission_ids\":[5,11]}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-03 22:32:07',NULL,NULL),(267,1,NULL,'role_permissions_updated','role',4,NULL,'{\"permission_ids\":[1,5,7,8,11,12,13,15,16]}','','','2026-12-03 22:34:33',NULL,NULL),(268,1,NULL,'role_permissions_updated','role',6,NULL,'{\"permission_ids\":[5,9,10,8119,37819,37820,37821,37822,37823,11]}','','','2026-12-03 22:34:33',NULL,NULL),(269,1,NULL,'role_permissions_updated','role',7,NULL,'{\"permission_ids\":[5,11,37819,37822]}','','','2026-12-03 22:34:33',NULL,NULL),(270,1,NULL,'role_permissions_updated','role',2,NULL,'{\"permission_ids\":[1,5]}','','','2026-12-03 22:34:33',NULL,NULL),(271,1,NULL,'user_logged_out','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-03 22:45:34',NULL,NULL),(272,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-03 22:46:55',NULL,NULL),(273,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-04 19:01:27',NULL,NULL),(274,22,NULL,'customer_registered','user',22,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-04 19:02:38',NULL,NULL),(275,22,NULL,'user_logged_out','user',22,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-04 19:16:23',NULL,NULL),(276,22,NULL,'user_logged_out','user',22,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-04 19:16:34',NULL,NULL),(277,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-04 19:17:53',NULL,NULL),(278,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-04 19:25:25',NULL,NULL),(279,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-04 19:35:46',NULL,NULL),(280,1,1,'bus_layout_updated','bus',1,NULL,'{\"seats\":20,\"elements\":2}','','','2026-12-04 19:47:21',NULL,NULL),(281,1,NULL,'contact_channel_updated','contact_channel',1,'{\"id\":1,\"type\":\"phone\",\"title_ar\":\"الهاتف\",\"value\":\"+967 1 234 567\",\"description_ar\":\"الدعم والحجوزات من 08:00 إلى 20:00\",\"icon\":\"bi-telephone\",\"sort_order\":1,\"status\":\"active\",\"created_at\":\"2026-08-26 19:36:29\",\"updated_at\":\"2026-08-26 19:36:29\"}','{\"type\":\"phone\",\"title_ar\":\"الهاتف\",\"value\":\"+967770105284\",\"description_ar\":\"الدعم والحجوزات من 08:00 إلى 20:00\",\"icon\":\"bi-telephone\",\"sort_order\":1,\"status\":\"active\",\"id\":1}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-04 22:26:01',NULL,NULL),(282,1,NULL,'contact_channel_updated','contact_channel',1,'{\"id\":1,\"type\":\"phone\",\"title_ar\":\"الهاتف\",\"value\":\"+967770105284\",\"description_ar\":\"الدعم والحجوزات من 08:00 إلى 20:00\",\"icon\":\"bi-telephone\",\"sort_order\":1,\"status\":\"active\",\"created_at\":\"2026-08-26 19:36:29\",\"updated_at\":\"2026-12-04 22:26:01\"}','{\"type\":\"phone\",\"title_ar\":\"الهاتف\",\"value\":\"+967 770105284\",\"description_ar\":\"الدعم والحجوزات من 08:00 إلى 20:00\",\"icon\":\"bi-telephone\",\"sort_order\":1,\"status\":\"active\",\"id\":1}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-04 22:26:46',NULL,NULL),(283,1,NULL,'contact_channel_updated','contact_channel',2,'{\"id\":2,\"type\":\"whatsapp\",\"title_ar\":\"واتساب\",\"value\":\"+967 777 123 456\",\"description_ar\":\"رسائل سريعة لخدمة العملاء\",\"icon\":\"bi-whatsapp\",\"sort_order\":2,\"status\":\"active\",\"created_at\":\"2026-08-26 19:36:29\",\"updated_at\":\"2026-08-26 19:36:29\"}','{\"type\":\"whatsapp\",\"title_ar\":\"واتساب\",\"value\":\"+967773656316\",\"description_ar\":\"رسائل سريعة لخدمة العملاء\",\"icon\":\"bi-whatsapp\",\"sort_order\":2,\"status\":\"active\",\"id\":2}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-04 22:27:18',NULL,NULL),(284,1,NULL,'cms_settings_updated','cms_settings',NULL,NULL,'{\"keys\":[\"disabled_page_behavior\"]}','','','2026-12-04 22:48:10',NULL,NULL),(285,1,NULL,'cms_page_created','cms_page',10,NULL,'{\"slug\":\"zz-test-6acf610b\",\"title_ar\":\"صفحة اختبار\",\"status\":\"draft\"}','','','2026-12-04 22:48:10',NULL,NULL),(286,1,NULL,'cms_sections_synced','cms_page',10,NULL,'{\"count\":2}','','','2026-12-04 22:48:10',NULL,NULL),(287,1,NULL,'cms_page_status_changed','cms_page',10,NULL,'{\"status\":\"published\"}','','','2026-12-04 22:48:10',NULL,NULL),(288,1,NULL,'cms_page_created','cms_page',11,NULL,'{\"slug\":\"zz-vt-c2b7c8\",\"title_ar\":\"vtest\",\"status\":\"draft\"}','','','2026-12-04 22:49:12',NULL,NULL),(289,1,NULL,'cms_settings_updated','cms_settings',NULL,NULL,'{\"keys\":[\"disabled_page_behavior\"]}','','','2026-12-04 22:49:50',NULL,NULL),(290,1,NULL,'cms_page_created','cms_page',12,NULL,'{\"slug\":\"zz-test-7c2fb3e6\",\"title_ar\":\"صفحة اختبار\",\"status\":\"draft\"}','','','2026-12-04 22:49:50',NULL,NULL),(291,1,NULL,'cms_sections_synced','cms_page',12,NULL,'{\"count\":2}','','','2026-12-04 22:49:50',NULL,NULL),(292,1,NULL,'cms_page_status_changed','cms_page',12,NULL,'{\"status\":\"published\"}','','','2026-12-04 22:49:50',NULL,NULL),(293,1,NULL,'cms_page_version_restored','cms_page',12,NULL,'{\"version_id\":6}','','','2026-12-04 22:49:50',NULL,NULL),(294,1,NULL,'cms_page_updated','cms_page',12,'{\"slug\":\"zz-test-7c2fb3e6\",\"title_ar\":\"صفحة اختبار\",\"status\":\"published\"}','{\"slug\":\"zz-test-7c2fb3e6-renamed\",\"title_ar\":\"صفحة اختبار 2\",\"status\":\"published\"}','','','2026-12-04 22:49:50',NULL,NULL),(295,1,NULL,'cms_menu_created','cms_menu',1,NULL,'{\"title_ar\":\"رابط اختبار\",\"location\":\"header\"}','','','2026-12-04 22:49:50',NULL,NULL),(296,1,NULL,'cms_menu_updated','cms_menu',1,NULL,'{\"title_ar\":\"رابط معدّل\",\"location\":\"footer\"}','','','2026-12-04 22:49:50',NULL,NULL),(297,1,NULL,'contact_branch_created','contact_branch',1,NULL,'{\"name_ar\":\"فرع اختبار\"}','','','2026-12-04 22:49:50',NULL,NULL),(298,1,NULL,'contact_branch_updated','contact_branch',1,NULL,'{\"name_ar\":\"فرع معدّل\"}','','','2026-12-04 22:49:50',NULL,NULL),(299,1,NULL,'cms_media_folder_created','cms_media',1,NULL,'{\"name_ar\":\"مجلد اختبار\"}','','','2026-12-04 22:49:50',NULL,NULL),(300,1,NULL,'cms_media_folder_deleted','cms_media',1,NULL,NULL,'','','2026-12-04 22:49:50',NULL,NULL),(301,1,NULL,'cms_page_deleted','cms_page',12,'{\"slug\":\"zz-test-7c2fb3e6-renamed\",\"title_ar\":\"صفحة اختبار 2\"}',NULL,'','','2026-12-04 22:49:50',NULL,NULL),(302,NULL,NULL,'cms_page_updated','cms_page',1,'{\"slug\":\"home\",\"title_ar\":\"الصفحة الرئيسية\",\"status\":\"published\"}','{\"slug\":\"home\",\"title_ar\":\"الرئيسية\",\"status\":\"published\"}','','','2026-12-04 23:37:00',NULL,NULL),(303,NULL,NULL,'cms_sections_synced','cms_page',1,NULL,'{\"count\":2}','','','2026-12-04 23:37:00',NULL,NULL),(304,NULL,NULL,'cms_page_updated','cms_page',2,'{\"slug\":\"about\",\"title_ar\":\"من نحن\",\"status\":\"published\"}','{\"slug\":\"about\",\"title_ar\":\"من نحن\",\"status\":\"published\"}','','','2026-12-04 23:37:00',NULL,NULL),(305,NULL,NULL,'cms_sections_synced','cms_page',2,NULL,'{\"count\":3}','','','2026-12-04 23:37:00',NULL,NULL),(306,NULL,NULL,'cms_page_updated','cms_page',3,'{\"slug\":\"contact\",\"title_ar\":\"اتصل بنا\",\"status\":\"published\"}','{\"slug\":\"contact\",\"title_ar\":\"اتصل بنا\",\"status\":\"published\"}','','','2026-12-04 23:37:00',NULL,NULL),(307,NULL,NULL,'cms_sections_synced','cms_page',3,NULL,'{\"count\":2}','','','2026-12-04 23:37:00',NULL,NULL),(308,NULL,NULL,'cms_page_updated','cms_page',4,'{\"slug\":\"privacy\",\"title_ar\":\"سياسة الخصوصية\",\"status\":\"published\"}','{\"slug\":\"privacy\",\"title_ar\":\"سياسة الخصوصية\",\"status\":\"published\"}','','','2026-12-04 23:37:00',NULL,NULL),(309,NULL,NULL,'cms_sections_synced','cms_page',4,NULL,'{\"count\":2}','','','2026-12-04 23:37:00',NULL,NULL),(310,NULL,NULL,'cms_page_updated','cms_page',5,'{\"slug\":\"terms\",\"title_ar\":\"الشروط والأحكام\",\"status\":\"published\"}','{\"slug\":\"terms\",\"title_ar\":\"الشروط والأحكام\",\"status\":\"published\"}','','','2026-12-04 23:37:00',NULL,NULL),(311,NULL,NULL,'cms_sections_synced','cms_page',5,NULL,'{\"count\":2}','','','2026-12-04 23:37:00',NULL,NULL),(312,NULL,NULL,'cms_page_updated','cms_page',6,'{\"slug\":\"developers\",\"title_ar\":\"مركز المطورين\",\"status\":\"published\"}','{\"slug\":\"developers\",\"title_ar\":\"مركز المطورين\",\"status\":\"published\"}','','','2026-12-04 23:37:00',NULL,NULL),(313,NULL,NULL,'cms_sections_synced','cms_page',6,NULL,'{\"count\":5}','','','2026-12-04 23:37:00',NULL,NULL),(314,NULL,NULL,'cms_page_updated','cms_page',7,'{\"slug\":\"api-docs\",\"title_ar\":\"واجهة API\",\"status\":\"published\"}','{\"slug\":\"api-docs\",\"title_ar\":\"توثيق واجهة API\",\"status\":\"published\"}','','','2026-12-04 23:37:00',NULL,NULL),(315,NULL,NULL,'cms_sections_synced','cms_page',7,NULL,'{\"count\":3}','','','2026-12-04 23:37:00',NULL,NULL),(316,NULL,NULL,'cms_page_updated','cms_page',8,'{\"slug\":\"faq\",\"title_ar\":\"الأسئلة الشائعة\",\"status\":\"published\"}','{\"slug\":\"faq\",\"title_ar\":\"الأسئلة الشائعة\",\"status\":\"published\"}','','','2026-12-04 23:37:00',NULL,NULL),(317,NULL,NULL,'cms_sections_synced','cms_page',8,NULL,'{\"count\":2}','','','2026-12-04 23:37:00',NULL,NULL),(318,NULL,NULL,'cms_page_updated','cms_page',9,'{\"slug\":\"services\",\"title_ar\":\"الخدمات\",\"status\":\"published\"}','{\"slug\":\"services\",\"title_ar\":\"خدمات المنصة\",\"status\":\"published\"}','','','2026-12-04 23:37:00',NULL,NULL),(319,NULL,NULL,'cms_sections_synced','cms_page',9,NULL,'{\"count\":2}','','','2026-12-04 23:37:00',NULL,NULL),(320,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Trae/1.107.1 Chrome/142.0.7444.235 Electron/39.2.7 Safari/537.36','2026-12-04 23:47:32',NULL,NULL),(321,1,NULL,'city_created','city',26,NULL,'{\"status\":\"active\",\"languages\":[\"ar\",\"en\"]}','','','2026-12-05 01:28:24',NULL,NULL),(322,1,NULL,'city_updated','city',26,NULL,'{\"name_ar\":\"مدينة اختبار الترجمة 1796423304\",\"languages\":[\"en\",\"ar\"]}','','','2026-12-05 01:28:24',NULL,NULL),(323,NULL,NULL,'cms_menu_created','cms_menu',2,NULL,'{\"title_ar\":\"من نحن\",\"location\":\"header\"}','','','2026-12-05 01:55:51',NULL,NULL),(324,NULL,NULL,'cms_menu_created','cms_menu',3,NULL,'{\"title_ar\":\"اتصل بنا\",\"location\":\"header\"}','','','2026-12-05 01:55:51',NULL,NULL),(325,NULL,NULL,'cms_menu_created','cms_menu',4,NULL,'{\"title_ar\":\"السياسة والخصوصية\",\"location\":\"header\"}','','','2026-12-05 01:55:51',NULL,NULL),(326,NULL,NULL,'cms_menu_created','cms_menu',5,NULL,'{\"title_ar\":\"مركز المطورين \\/ API\",\"location\":\"header\"}','','','2026-12-05 01:55:51',NULL,NULL),(327,NULL,NULL,'cms_menu_created','cms_menu',6,NULL,'{\"title_ar\":\"الرئيسية\",\"location\":\"footer\"}','','','2026-12-05 01:55:51',NULL,NULL),(328,NULL,NULL,'cms_menu_created','cms_menu',7,NULL,'{\"title_ar\":\"من نحن\",\"location\":\"footer\"}','','','2026-12-05 01:55:51',NULL,NULL),(329,NULL,NULL,'cms_menu_created','cms_menu',8,NULL,'{\"title_ar\":\"اتصل بنا\",\"location\":\"footer\"}','','','2026-12-05 01:55:51',NULL,NULL),(330,NULL,NULL,'cms_menu_created','cms_menu',9,NULL,'{\"title_ar\":\"السياسة والخصوصية\",\"location\":\"footer\"}','','','2026-12-05 01:55:51',NULL,NULL),(331,NULL,NULL,'cms_menu_created','cms_menu',10,NULL,'{\"title_ar\":\"مركز المطورين \\/ API\",\"location\":\"footer\"}','','','2026-12-05 01:55:51',NULL,NULL),(332,NULL,NULL,'cms_menu_created','cms_menu',11,NULL,'{\"title_ar\":\"البحث عن رحلة\",\"location\":\"footer\"}','','','2026-12-05 01:55:51',NULL,NULL),(333,NULL,NULL,'cms_menu_created','cms_menu',12,NULL,'{\"title_ar\":\"خدمات المنصة\",\"location\":\"services\"}','','','2026-12-05 01:55:51',NULL,NULL),(334,NULL,NULL,'cms_menu_created','cms_menu',13,NULL,'{\"title_ar\":\"الأسئلة الشائعة\",\"location\":\"services\"}','','','2026-12-05 01:55:51',NULL,NULL),(335,NULL,NULL,'cms_menu_created','cms_menu',14,NULL,'{\"title_ar\":\"توثيق واجهة API\",\"location\":\"services\"}','','','2026-12-05 01:55:51',NULL,NULL),(336,NULL,NULL,'cms_menu_created','cms_menu',15,NULL,'{\"title_ar\":\"اتصل بنا\",\"location\":\"contact\"}','','','2026-12-05 01:55:51',NULL,NULL),(337,NULL,NULL,'cms_menu_created','cms_menu',16,NULL,'{\"title_ar\":\"الرئيسية\",\"location\":\"quick\"}','','','2026-12-05 01:55:51',NULL,NULL),(338,NULL,NULL,'cms_menu_created','cms_menu',17,NULL,'{\"title_ar\":\"حجوزاتي\",\"location\":\"quick\"}','','','2026-12-05 01:55:51',NULL,NULL),(339,1,4,'bus_created','bus',5,NULL,'{\"bus_number\":\"NOOR-220\",\"seat_count\":52}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-05 02:11:45',NULL,NULL),(340,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-06 23:04:16',NULL,NULL),(341,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-07 00:55:59',NULL,NULL),(342,1,2,'booking_created','booking',65,NULL,'{\"status\":\"pending\",\"booking_number\":\"BK-2026-518694\",\"customer_name\":\"عميل غير مسمى\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-07 01:00:28',NULL,NULL),(343,1,2,'booking_confirmed','booking',65,'{\"status\":\"pending\"}','{\"status\":\"confirmed\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-07 01:02:45',NULL,NULL),(344,1,2,'booking_created','booking',66,NULL,'{\"status\":\"pending\",\"booking_number\":\"BK-2026-854928\",\"customer_name\":\"عميل غير مسمى\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-07 01:46:14',NULL,NULL),(345,NULL,2,'booking_expired_on_request','booking',66,'{\"status\":\"pending\"}','{\"status\":\"expired\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-07 02:17:23',NULL,NULL),(346,1,4,'trip_status_updated','trip',19,NULL,'{\"status\":\"boarding\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-07 02:21:06',NULL,NULL),(347,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Trae/1.107.1 Chrome/142.0.7444.235 Electron/39.2.7 Safari/537.36','2026-12-07 02:34:10',NULL,NULL),(348,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-08 01:39:18',NULL,NULL),(349,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-08 03:17:48',NULL,NULL),(350,1,NULL,'user_logged_in_otp','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-08 04:40:48',NULL,NULL),(351,1,NULL,'user_logged_in_otp','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-08 17:11:40',NULL,NULL),(352,1,NULL,'user_logged_out','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-08 17:21:36',NULL,NULL),(353,1,NULL,'user_logged_in_otp','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-08 18:24:17',NULL,NULL),(354,1,NULL,'admin_user_deleted','user',20,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-08 18:26:26',NULL,NULL),(355,1,NULL,'admin_user_deleted','user',22,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-08 18:26:33',NULL,NULL),(356,1,NULL,'admin_user_deleted','user',6,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-08 18:26:38',NULL,NULL),(357,1,NULL,'admin_user_deleted','user',3,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-08 18:26:44',NULL,NULL),(358,1,NULL,'admin_user_deleted','user',21,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-08 18:26:48',NULL,NULL),(359,1,NULL,'user_logged_out','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-08 18:35:45',NULL,NULL),(360,1,NULL,'user_logged_out','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-08 18:35:49',NULL,NULL),(361,1,NULL,'user_logged_in_otp','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-08 18:39:18',NULL,NULL),(362,23,NULL,'customer_registered','user',23,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-08 18:41:55',NULL,NULL),(363,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-08 18:48:24',NULL,NULL),(364,24,NULL,'customer_registered','user',24,NULL,NULL,'::1','curl/8.21.0','2026-12-08 18:49:13',NULL,NULL),(365,1,NULL,'password_policy_updated','site_settings',1,NULL,'{\"password_policy\":\"optional\",\"password_min_length\":10}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-08 18:51:37',NULL,NULL),(366,1,NULL,'user_logged_in','user',1,NULL,NULL,'100.101.139.47','Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-08 20:59:17',NULL,NULL),(367,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-08 21:13:34',NULL,NULL),(368,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-08 21:28:51',NULL,NULL),(369,1,NULL,'user_logged_in','user',1,NULL,NULL,'127.0.0.1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-08 21:29:27',NULL,NULL),(370,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-08 21:44:47',NULL,NULL),(371,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-08 22:20:17',NULL,NULL),(372,1,NULL,'user_logged_out','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-08 22:32:10',NULL,NULL),(373,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-08 22:40:21',NULL,NULL),(374,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-08 22:56:17',NULL,NULL),(375,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-09 00:29:55',NULL,NULL),(376,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-10 19:10:33',NULL,NULL),(377,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-10 19:19:52',NULL,NULL),(378,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-10 20:34:40',NULL,NULL),(379,1,NULL,'user_logged_in','user',1,NULL,NULL,'100.101.139.47','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Mobile Safari/537.36','2026-12-10 21:36:57',NULL,NULL),(380,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-10 21:38:06',NULL,NULL),(381,1,NULL,'admin_user_deleted','user',4,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-10 21:42:13',NULL,NULL),(382,1,2,'admin_user_created','user',25,NULL,'{\"role_code\":\"company_admin\",\"status\":\"active\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-10 21:46:48',NULL,NULL),(383,25,2,'user_logged_in','user',25,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-10 21:47:47',NULL,NULL),(384,1,2,'agent_created_by_admin','agent',5,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-10 22:19:56',NULL,NULL),(385,26,2,'user_logged_in','user',26,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-10 22:20:19',NULL,NULL),(386,25,2,'user_logged_in','user',25,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-10 22:41:45',NULL,NULL),(387,27,NULL,'customer_registered','user',27,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-10 23:04:10',NULL,NULL),(388,27,2,'booking_created','booking',67,NULL,'{\"status\":\"pending\",\"booking_number\":\"BK-2026-470357\",\"customer_name\":\"العاصفة الرقمية\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-10 23:04:54',NULL,NULL),(389,1,NULL,'password_policy_updated','site_settings',1,NULL,'{\"password_policy\":\"optional\",\"password_min_length\":10}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-10 23:05:06',NULL,NULL),(390,1,NULL,'user_logged_out','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-10 23:25:07',NULL,NULL),(391,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-10 23:32:50',NULL,NULL),(392,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-10 23:32:50',NULL,NULL),(393,1,NULL,'admin_user_deleted','user',25,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-10 23:34:59',NULL,NULL),(394,NULL,2,'booking_expired_on_request','booking',67,'{\"status\":\"pending\"}','{\"status\":\"expired\"}','100.101.139.47','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Mobile Safari/537.36','2026-12-10 23:38:06',NULL,NULL),(395,1,2,'admin_user_created','user',28,NULL,'{\"role_code\":\"company_admin\",\"status\":\"active\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-11 00:09:08',NULL,NULL),(396,28,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"login\",\"channel\":\"email\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-11 00:09:44',NULL,NULL),(397,28,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"login\",\"channel\":\"email\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-11 00:09:57',NULL,NULL),(398,28,NULL,'otp_verified','otp_challenge',24,NULL,'{\"purpose\":\"login\",\"channel\":\"email\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-11 00:10:14',NULL,NULL),(399,28,2,'user_logged_in_otp','user',28,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-11 00:10:14',NULL,NULL),(418,1,2,'admin_user_updated','user',26,NULL,'{\"status\":\"active\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-11 00:42:32',NULL,NULL),(419,26,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"login\",\"channel\":\"email\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-11 00:43:17',NULL,NULL),(420,26,NULL,'otp_verified','otp_challenge',26,NULL,'{\"purpose\":\"login\",\"channel\":\"email\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-11 00:43:45',NULL,NULL),(421,26,2,'user_logged_in_otp','user',26,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-11 00:43:45',NULL,NULL),(422,28,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"login\",\"channel\":\"email\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-11 01:23:56',NULL,NULL),(423,28,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"login\",\"channel\":\"email\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-11 01:24:08',NULL,NULL),(424,28,NULL,'otp_resent','otp_challenge',27,NULL,'{\"purpose\":\"login\",\"channel\":\"email\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-11 01:25:53',NULL,NULL),(425,28,NULL,'otp_verified','otp_challenge',27,NULL,'{\"purpose\":\"login\",\"channel\":\"email\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-11 01:26:10',NULL,NULL),(426,28,2,'user_logged_in_otp','user',28,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-11 01:26:10',NULL,NULL),(427,26,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"login\",\"channel\":\"email\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-11 01:33:12',NULL,NULL),(428,26,NULL,'otp_verified','otp_challenge',29,NULL,'{\"purpose\":\"login\",\"channel\":\"email\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-11 01:33:44',NULL,NULL),(429,26,2,'user_logged_in_otp','user',26,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-11 01:33:44',NULL,NULL),(430,28,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"login\",\"channel\":\"email\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-11 01:47:43',NULL,NULL),(431,28,2,'user_logged_in','user',28,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-11 01:48:30',NULL,NULL),(432,26,2,'user_logged_in','user',26,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-11 01:54:56',NULL,NULL),(433,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-11 17:16:23',NULL,NULL),(434,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-11 18:39:57',NULL,NULL),(435,1,2,'booking_created','booking',68,NULL,'{\"status\":\"pending\",\"booking_number\":\"BK-2026-626678\",\"customer_name\":\"عميل غير مسمى\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-11 18:49:16',NULL,NULL),(436,1,2,'booking_confirmed','booking',68,'{\"status\":\"pending\"}','{\"status\":\"confirmed\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-11 18:50:07',NULL,NULL),(437,1,2,'trip_deleted','trip',42,'{\"id\":42,\"company_id\":2,\"trip_number\":\"TR-000037\"}','[]','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-11 18:59:38',NULL,NULL),(438,1,2,'booking_created','booking',69,NULL,'{\"status\":\"pending\",\"booking_number\":\"BK-2026-080218\",\"customer_name\":\"عميل غير مسمى\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-11 19:10:16',NULL,NULL),(439,1,2,'booking_confirmed','booking',69,'{\"status\":\"pending\"}','{\"status\":\"confirmed\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-11 19:13:53',NULL,NULL),(440,1,4,'trip_created','trip',43,NULL,'{\"trip_number\":\"TR-20261212-009-005\",\"route_subroute_id\":5}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-11 19:18:55',NULL,NULL),(441,1,2,'trip_updated','trip',40,NULL,'{\"trip_number\":\"TR-000035\",\"seat_count\":52,\"bus_type\":\"VIP\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-11 19:44:20',NULL,NULL),(442,29,NULL,'user_logged_in','user',29,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-11 20:16:14',NULL,NULL),(443,29,4,'trip_created','trip',52,NULL,'{\"trip_number\":\"TR-20261212-009-005-2\",\"route_subroute_id\":5}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-11 20:20:11',NULL,NULL),(444,29,4,'trip_created','trip',53,NULL,'{\"trip_number\":\"TR-20261212-009-005-3\",\"route_subroute_id\":5}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-11 20:20:41',NULL,NULL),(445,28,2,'user_logged_in','user',28,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-12 23:56:49',NULL,NULL),(446,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-12 23:57:11',NULL,NULL),(447,26,2,'user_logged_in','user',26,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-13 00:02:00',NULL,NULL),(448,29,NULL,'user_logged_in','user',29,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-13 00:21:04',NULL,NULL),(449,29,4,'bus_seat_status_updated','bus_seat',114,'{\"is_active\":1}','{\"is_active\":0,\"seat_code\":\"1A\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-13 00:23:37',NULL,NULL),(450,29,4,'bus_seat_status_updated','bus_seat',114,'{\"is_active\":0}','{\"is_active\":1,\"seat_code\":\"1A\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-13 00:24:11',NULL,NULL),(451,29,4,'bus_seat_status_updated','bus_seat',114,'{\"is_active\":1}','{\"is_active\":0,\"seat_code\":\"1A\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-13 00:24:12',NULL,NULL),(452,29,4,'bus_seat_status_updated','bus_seat',114,'{\"is_active\":0}','{\"is_active\":1,\"seat_code\":\"1A\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-13 00:24:20',NULL,NULL),(453,29,4,'bus_seat_status_updated','bus_seat',114,'{\"is_active\":1}','{\"is_active\":0,\"seat_code\":\"1A\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-13 00:25:53',NULL,NULL),(454,29,4,'bus_seat_status_updated','bus_seat',114,'{\"is_active\":0}','{\"is_active\":1,\"seat_code\":\"1A\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-13 00:25:54',NULL,NULL),(455,1,4,'bus_seat_status_updated','bus_seat',139,'{\"is_active\":1}','{\"is_active\":0,\"seat_code\":\"7B\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-13 00:34:47',NULL,NULL),(456,29,NULL,'user_logged_out','user',29,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-13 00:41:07',NULL,NULL),(457,26,2,'user_logged_in','user',26,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-13 00:41:22',NULL,NULL),(458,1,NULL,'user_logged_in','user',1,NULL,NULL,'100.101.139.47','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Mobile Safari/537.36','2026-12-13 01:49:53',NULL,NULL),(459,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-13 01:50:48',NULL,NULL),(460,1,2,'trip_deleted','trip',2,'{\"id\":2,\"company_id\":2,\"trip_number\":\"TR-000001\"}','[]','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-13 01:51:31',NULL,NULL),(461,1,4,'trip_deleted','trip',19,'{\"id\":19,\"company_id\":4,\"trip_number\":\"TR-000015\"}','[]','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-13 01:52:02',NULL,NULL),(462,1,2,'trip_deleted','trip',12,'{\"id\":12,\"company_id\":2,\"trip_number\":\"TR-000008\"}','[]','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-13 01:52:13',NULL,NULL),(463,1,2,'trip_created','trip',54,NULL,'{\"trip_number\":\"TR-20261213-007-002\",\"route_subroute_id\":2}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-13 01:52:38',NULL,NULL),(464,1,2,'trip_created','trip',55,NULL,'{\"trip_number\":\"TR-20261213-007-002-2\",\"route_subroute_id\":2}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-13 01:52:44',NULL,NULL),(465,1,2,'trip_created','trip',56,NULL,'{\"trip_number\":\"TR-20261213-007-002-3\",\"route_subroute_id\":2}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-13 01:52:48',NULL,NULL),(466,1,2,'trip_deleted','trip',41,'{\"id\":41,\"company_id\":2,\"trip_number\":\"TR-000036\"}','[]','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-13 01:54:05',NULL,NULL),(467,1,2,'trip_deleted','trip',8,'{\"id\":8,\"company_id\":2,\"trip_number\":\"TR-000004\"}','[]','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-13 01:55:53',NULL,NULL),(468,1,2,'trip_deleted','trip',13,'{\"id\":13,\"company_id\":2,\"trip_number\":\"TR-000009\"}','[]','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-13 01:55:58',NULL,NULL),(469,1,4,'trip_deleted','trip',20,'{\"id\":20,\"company_id\":4,\"trip_number\":\"TR-000016\"}','[]','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-13 01:56:05',NULL,NULL),(470,1,2,'trip_deleted','trip',29,'{\"id\":29,\"company_id\":2,\"trip_number\":\"TR-000024\"}','[]','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-13 01:56:10',NULL,NULL),(471,1,NULL,'user_logged_in','user',1,NULL,NULL,'100.101.139.47','okhttp/4.12.0','2026-12-13 02:03:16',NULL,NULL),(472,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-13 02:45:50',NULL,NULL),(473,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-13 03:44:55',NULL,NULL),(474,26,NULL,'login_failed','auth',NULL,NULL,'{\"identifier_type\":\"other\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-13 03:45:25',NULL,NULL),(475,26,NULL,'login_failed','auth',NULL,NULL,'{\"identifier_type\":\"other\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-13 03:45:40',NULL,NULL),(476,26,NULL,'login_failed','auth',NULL,NULL,'{\"identifier_type\":\"other\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-13 03:45:51',NULL,NULL),(477,26,NULL,'login_failed','auth',NULL,NULL,'{\"identifier_type\":\"other\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-13 03:45:53',NULL,NULL),(478,1,2,'admin_user_updated','user',26,NULL,'{\"status\":\"active\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-13 03:46:51',NULL,NULL),(479,26,2,'user_logged_in','user',26,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-13 03:47:05',NULL,NULL),(480,26,2,'user_logged_in','user',26,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-13 04:41:03',NULL,NULL),(481,26,2,'user_logged_in','user',26,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-13 04:41:04',NULL,NULL),(482,1,NULL,'login_failed','auth',NULL,NULL,'{\"identifier_type\":\"other\"}','192.168.169.175','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Mobile Safari/537.36','2026-12-13 05:09:00',NULL,NULL),(483,1,NULL,'login_failed','auth',NULL,NULL,'{\"identifier_type\":\"other\"}','192.168.169.175','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Mobile Safari/537.36','2026-12-13 05:09:14',NULL,NULL),(484,1,NULL,'user_logged_in','user',1,NULL,NULL,'192.168.169.175','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Mobile Safari/537.36','2026-12-13 05:09:22',NULL,NULL),(485,1,2,'trip_created','trip',57,NULL,'{\"trip_number\":\"TR-20261213-007-002-3\",\"route_subroute_id\":2}','192.168.169.175','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Mobile Safari/537.36','2026-12-13 05:12:36',NULL,NULL),(486,1,2,'trip_created','trip',58,NULL,'{\"trip_number\":\"TR-20261213-007-002-4\",\"route_subroute_id\":2}','192.168.169.175','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Mobile Safari/537.36','2026-12-13 05:12:52',NULL,NULL),(487,1,2,'booking_created','booking',70,NULL,'{\"status\":\"pending\",\"booking_number\":\"BK-2026-991005\",\"customer_name\":\"عميل غير مسمى\"}','192.168.169.175','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Mobile Safari/537.36','2026-12-13 05:14:52',NULL,NULL),(488,1,2,'booking_confirmed','booking',70,'{\"status\":\"pending\"}','{\"status\":\"confirmed\"}','192.168.169.175','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Mobile Safari/537.36','2026-12-13 05:16:11',NULL,NULL),(489,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-13 05:22:46',NULL,NULL),(490,1,NULL,'admin_session_revoked','user_session',47,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-13 05:23:21',NULL,NULL),(491,1,NULL,'user_logged_in','user',1,NULL,NULL,'192.168.169.175','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Mobile Safari/537.36','2026-12-13 05:24:45',NULL,NULL),(492,1,NULL,'admin_device_blocked','user_device',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-13 05:25:24',NULL,NULL),(493,26,NULL,'login_failed','auth',NULL,NULL,'{\"identifier_type\":\"other\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-13 05:37:36',NULL,NULL),(494,26,NULL,'login_failed','auth',NULL,NULL,'{\"identifier_type\":\"other\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-13 05:37:50',NULL,NULL),(495,26,NULL,'login_failed','auth',NULL,NULL,'{\"identifier_type\":\"other\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-13 05:37:53',NULL,NULL),(496,1,2,'admin_user_updated','user',26,NULL,'{\"status\":\"active\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-13 05:53:39',NULL,NULL),(497,26,2,'user_logged_in','user',26,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-13 05:53:51',NULL,NULL),(498,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-13 08:51:58',NULL,NULL),(499,26,2,'user_logged_in','user',26,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-13 08:55:24',NULL,NULL),(500,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 00:37:43',NULL,NULL),(501,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 00:37:44',NULL,NULL),(502,26,2,'user_logged_in','user',26,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 00:39:28',NULL,NULL),(503,1,2,'trip_created','trip',59,NULL,'{\"trip_number\":\"TR-20261214-007-002\",\"route_subroute_id\":2}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 01:45:43',NULL,NULL),(504,26,2,'user_logged_in','user',26,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 01:55:31',NULL,NULL),(505,1,NULL,'user_logged_out','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 01:57:07',NULL,NULL),(506,26,2,'booking_created','booking',71,NULL,'{\"status\":\"pending\",\"booking_number\":\"BK-2026-481826\",\"customer_name\":\"عميل غير مسمى\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 02:18:05',NULL,NULL),(507,26,2,'booking_cancelled','booking',71,'{\"status\":\"pending\"}','{\"status\":\"cancelled\",\"reason\":\"إلغاء حجز اختباري للتحقق\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 02:20:04',NULL,NULL),(508,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 02:29:32',NULL,NULL),(509,1,2,'trip_created','trip',60,NULL,'{\"trip_number\":\"TR-20261214-007-002-2\",\"route_subroute_id\":2}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 02:37:39',NULL,NULL),(510,30,NULL,'customer_registered','user',30,NULL,NULL,'100.101.139.47','okhttp/4.12.0','2026-12-14 02:39:05',NULL,NULL),(511,30,2,'booking_created','booking',72,NULL,'{\"status\":\"pending\",\"booking_number\":\"BK-2026-968092\",\"customer_name\":\"محمد\"}','100.101.139.47','okhttp/4.12.0','2026-12-14 02:39:47',NULL,NULL),(512,1,2,'booking_confirmed','booking',72,'{\"status\":\"pending\"}','{\"status\":\"confirmed\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 02:40:16',NULL,NULL),(513,1,2,'agent_wallet_credited','agent_wallet',6,'{\"balance\":0}','{\"balance\":\"100000.00\",\"reason\":\"سلفه\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 03:00:32',NULL,NULL),(514,1,2,'agent_wallet_credited','agent_wallet',6,'{\"balance\":100000}','{\"balance\":\"200000.00\",\"reason\":\"سلفه\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 03:00:47',NULL,NULL),(515,26,2,'booking_confirmed','booking',74,NULL,'{\"status\":\"confirmed\",\"booking_number\":\"BK-2026-543463\",\"customer_name\":\"عميل غير مسمى\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 03:02:06',NULL,NULL),(516,1,2,'agent_financial_settings_updated','agent',5,'{\"status\":\"active\",\"credit_enabled\":0,\"credit_limit\":\"0.00\"}','{\"status\":\"active\",\"credit_enabled\":true,\"credit_limit\":50000,\"minimum_balance\":50000}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 03:05:28',NULL,NULL),(517,1,2,'agent_financial_settings_updated','agent',5,'{\"status\":\"active\",\"credit_enabled\":1,\"credit_limit\":\"50000.00\"}','{\"status\":\"active\",\"credit_enabled\":true,\"credit_limit\":50000,\"minimum_balance\":50000}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 03:05:32',NULL,NULL),(518,28,2,'user_logged_in','user',28,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 03:17:09',NULL,NULL),(519,28,2,'user_logged_in','user',28,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 03:17:11',NULL,NULL),(527,1,2,'trip_created','trip',61,NULL,'{\"trip_number\":\"TR-20261215-007-002\",\"route_subroute_id\":2}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 03:32:43',NULL,NULL),(528,26,2,'booking_request_created','booking_request',8,NULL,'{\"type\":\"route_change\",\"booking_id\":74,\"extra_amount\":0,\"refundable_amount\":0}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 03:38:12',NULL,NULL),(529,1,2,'booking_request_approve','booking_request',8,'{\"status\":\"new\"}','{\"status\":\"approved\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 03:41:41',NULL,NULL),(530,1,2,'trip_prices_bulk_updated','trip',59,NULL,'{\"from\":\"2026-12-14\",\"to\":\"2026-12-14\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 03:47:18',NULL,NULL),(531,1,2,'trip_prices_bulk_updated','trip',60,NULL,'{\"from\":\"2026-12-14\",\"to\":\"2026-12-14\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 03:47:18',NULL,NULL),(532,1,2,'trip_created','trip',62,NULL,'{\"trip_number\":\"TR-20261216-007-002\",\"route_subroute_id\":2}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 03:50:10',NULL,NULL),(533,1,2,'trip_prices_bulk_updated','trip',62,NULL,'{\"from\":\"2026-12-16\",\"to\":\"2026-12-16\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 03:50:57',NULL,NULL),(534,26,2,'booking_request_created','booking_request',9,NULL,'{\"type\":\"route_change\",\"booking_id\":74,\"extra_amount\":10000,\"refundable_amount\":0}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 04:07:17',NULL,NULL),(535,1,NULL,'reference_created','currencies',5,NULL,'{\"code\":\"ZZZ\",\"name_ar\":\"عملة اختبار مؤقتة\",\"symbol_ar\":\"Z\",\"decimal_places\":2,\"is_default\":0}','','','2026-12-14 04:09:07',NULL,NULL),(536,1,NULL,'reference_deleted','currencies',5,NULL,'{\"code\":\"ZZZ\"}','','','2026-12-14 04:09:39',NULL,NULL),(537,1,NULL,'reference_created','currencies',6,NULL,'{\"code\":\"QWE\",\"name_ar\":\"عملة اختبار مؤقتة\",\"symbol_ar\":\"Q\",\"decimal_places\":2,\"is_default\":0}','','','2026-12-14 04:10:06',NULL,NULL),(538,1,NULL,'reference_created','exchange-rates',2,NULL,'{\"base_currency_id\":1,\"quote_currency_id\":6,\"rate\":0.0025,\"effective_at\":\"2026-12-14 04:10:06\",\"expires_at\":null,\"created_by\":1}','','','2026-12-14 04:10:06',NULL,NULL),(539,1,NULL,'reference_deleted','currencies',6,NULL,'{\"code\":\"QWE\"}','','','2026-12-14 04:10:14',NULL,NULL),(540,1,2,'booking_request_approve','booking_request',9,'{\"status\":\"new\"}','{\"status\":\"approved\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 04:11:15',NULL,NULL),(541,26,2,'booking_request_created','booking_request',10,NULL,'{\"type\":\"cancel\",\"booking_id\":74,\"extra_amount\":0,\"refundable_amount\":0}','','','2026-12-14 04:12:18',NULL,NULL),(542,1,2,'booking_request_approve','booking_request',10,'{\"status\":\"new\"}','{\"status\":\"approved\"}','','','2026-12-14 04:12:18',NULL,NULL),(543,26,2,'booking_request_created','booking_request',11,NULL,'{\"type\":\"cancel\",\"booking_id\":74,\"extra_amount\":0,\"refundable_amount\":0}','','','2026-12-14 04:12:18',NULL,NULL),(544,1,NULL,'user_logged_in','user',1,NULL,NULL,'100.101.139.47','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Mobile Safari/537.36','2026-12-14 04:30:39',NULL,NULL),(545,1,NULL,'agent_wallet_credit_deleted','agent_wallet_transaction',4,'{\"credit_amount\":100000,\"reason\":\"سلفه\"}',NULL,'100.101.139.47','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Mobile Safari/537.36','2026-12-14 04:31:11',NULL,NULL),(546,26,NULL,'login_failed','auth',NULL,NULL,'{\"identifier_type\":\"other\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 07:46:56',NULL,NULL),(547,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 07:47:09',NULL,NULL),(548,1,2,'admin_user_updated','user',26,NULL,'{\"status\":\"active\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 07:48:04',NULL,NULL),(549,26,2,'user_logged_in','user',26,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 07:48:08',NULL,NULL),(550,1,NULL,'agent_wallet_credit_deleted','agent_wallet_transaction',1,'{\"credit_amount\":50000,\"reason\":\"تحويل\"}',NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 08:22:47',NULL,NULL),(551,1,NULL,'agent_wallet_credit_deleted','agent_wallet_transaction',2,'{\"credit_amount\":50000,\"reason\":\"تحويل\"}',NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 08:22:58',NULL,NULL),(552,1,2,'booking_deleted','booking',74,'{\"booking_number\":\"BK-2026-543463\",\"status\":\"confirmed\",\"total_amount\":50000,\"agent_id\":5}',NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 08:38:13',NULL,NULL),(553,1,2,'booking_deleted','booking',72,'{\"booking_number\":\"BK-2026-968092\",\"status\":\"confirmed\",\"total_amount\":50000,\"agent_id\":null}',NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 08:38:25',NULL,NULL),(554,1,2,'booking_deleted','booking',71,'{\"booking_number\":\"BK-2026-481826\",\"status\":\"cancelled\",\"total_amount\":50000,\"agent_id\":5}',NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 08:38:35',NULL,NULL),(555,1,1,'booking_deleted','booking',75,'{\"booking_number\":\"BK-TEST-DEL-575194\",\"status\":\"pending\",\"total_amount\":1000,\"agent_id\":3}',NULL,'','','2026-12-14 08:41:47',NULL,NULL),(556,1,2,'booking_passengers_updated','booking',68,NULL,'[{\"booking_passenger_id\":31,\"full_name_ar\":\"MOHAMED M. AL-GHAZALI\",\"passport_number\":\"5342\"},{\"booking_passenger_id\":32,\"full_name_ar\":\"MOHAMED M. AL-GHAZALI\",\"passport_number\":\"586\"}]','','','2026-12-14 08:42:43',NULL,NULL),(557,1,2,'booking_passengers_updated','booking',68,NULL,'[{\"booking_passenger_id\":31,\"full_name_ar\":\"MOHAMED M. AL-GHAZALI\",\"passport_number\":\"5342\"}]','','','2026-12-14 08:42:43',NULL,NULL),(558,1,2,'booking_passengers_updated','booking',68,NULL,'[{\"booking_passenger_id\":31,\"full_name_ar\":\"MOHAMED M. AL-GHAZALI\",\"passport_number\":\"5342\"}]','','','2026-12-14 08:42:43',NULL,NULL),(559,1,NULL,'agent_wallet_credit_deleted','agent_wallet_transaction',5,'{\"credit_amount\":100000,\"reason\":\"سلفه\"}',NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 08:42:57',NULL,NULL),(560,1,2,'agent_wallet_credited','agent_wallet',7,'{\"balance\":0}','{\"balance\":\"60000.00\",\"reason\":\"سلفه\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 08:45:22',NULL,NULL),(561,1,NULL,'agent_wallet_credit_deleted','agent_wallet_transaction',10,'{\"credit_amount\":60000,\"reason\":\"سلفه\"}',NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 08:46:40',NULL,NULL),(562,1,2,'agent_wallet_credited','agent_wallet',6,'{\"balance\":0}','{\"balance\":\"60000.00\",\"reason\":\"سلفه\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 08:47:01',NULL,NULL),(563,26,2,'booking_confirmed','booking',81,NULL,'{\"status\":\"confirmed\",\"booking_number\":\"BK-2026-127577\",\"customer_name\":\"عميل غير مسمى\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 08:47:35',NULL,NULL),(564,1,2,'agent_financial_settings_updated','agent',5,'{\"status\":\"active\",\"credit_enabled\":1,\"credit_limit\":\"50000.00\"}','{\"status\":\"active\",\"credit_enabled\":false,\"credit_limit\":50000,\"minimum_balance\":50000}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 08:48:31',NULL,NULL),(565,1,1,'agent_financial_settings_updated','agent',3,'{\"status\":\"active\",\"credit_enabled\":0,\"credit_limit\":\"0.00\"}','{\"status\":\"active\",\"credit_enabled\":false,\"credit_limit\":0,\"minimum_balance\":0}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 08:49:04',NULL,NULL),(566,1,2,'booking_deleted','booking',81,'{\"booking_number\":\"BK-2026-127577\",\"status\":\"confirmed\",\"total_amount\":60000,\"agent_id\":5}',NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 08:49:42',NULL,NULL),(567,26,2,'booking_confirmed','booking',82,NULL,'{\"status\":\"confirmed\",\"booking_number\":\"BK-2026-982421\",\"customer_name\":\"عميل غير مسمى\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 08:50:32',NULL,NULL),(568,1,NULL,'agent_wallet_credit_deleted','agent_wallet_transaction',11,'{\"credit_amount\":60000,\"reason\":\"سلفه\"}',NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 09:08:20',NULL,NULL),(569,1,2,'agent_wallet_credited','agent_wallet',6,'{\"balance\":-50000}','{\"balance\":\"10000.00\",\"reason\":\"سلفه\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 09:11:39',NULL,NULL),(570,NULL,NULL,'login_failed','auth',NULL,NULL,'{\"identifier_type\":\"email\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 09:33:44',NULL,NULL),(571,NULL,NULL,'login_failed','auth',NULL,NULL,'{\"identifier_type\":\"email\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 09:34:48',NULL,NULL),(572,31,NULL,'customer_registered','user',31,NULL,NULL,'100.99.13.101','okhttp/4.12.0','2026-12-14 11:34:03',NULL,NULL),(573,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 11:36:49',NULL,NULL),(574,31,2,'booking_created','booking',83,NULL,'{\"status\":\"pending\",\"booking_number\":\"BK-2026-225293\",\"customer_name\":\"محد\"}','100.99.13.101','okhttp/4.12.0','2026-12-14 11:40:25',NULL,NULL),(575,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 12:00:42',NULL,NULL),(576,32,NULL,'customer_registered','user',32,NULL,NULL,'100.99.13.101','okhttp/4.12.0','2026-12-14 12:03:42',NULL,NULL),(577,1,NULL,'admin_user_deleted','user',32,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 12:05:09',NULL,NULL),(578,NULL,2,'booking_expired_on_request','booking',83,'{\"status\":\"pending\"}','{\"status\":\"expired\"}','100.99.13.101','okhttp/4.12.0','2026-12-14 12:11:45',NULL,NULL),(579,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 23:07:43',NULL,NULL),(580,33,NULL,'customer_registered','user',33,NULL,NULL,'100.99.13.101','okhttp/4.12.0','2026-12-14 23:09:03',NULL,NULL),(581,33,2,'booking_created','booking',84,NULL,'{\"status\":\"pending\",\"booking_number\":\"BK-2026-685172\",\"customer_name\":\"كفايه\"}','100.99.13.101','okhttp/4.12.0','2026-12-14 23:09:09',NULL,NULL),(582,1,2,'booking_confirmed','booking',84,'{\"status\":\"pending\"}','{\"status\":\"confirmed\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-14 23:09:30',NULL,NULL),(583,1,NULL,'user_logged_in','user',1,NULL,NULL,'100.101.139.47','okhttp/4.12.0','2026-12-15 00:03:03',NULL,NULL),(584,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 00:06:28',NULL,NULL),(585,1,NULL,'password_policy_updated','site_settings',1,NULL,'{\"password_policy\":\"optional\",\"password_min_length\":10}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 00:26:51',NULL,NULL),(586,1,NULL,'password_policy_updated','site_settings',1,NULL,'{\"password_policy\":\"optional\",\"password_min_length\":10}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 00:26:53',NULL,NULL),(587,1,NULL,'password_policy_updated','site_settings',1,NULL,'{\"password_policy\":\"optional\",\"password_min_length\":10}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 00:27:04',NULL,NULL),(588,1,2,'admin_user_created','user',34,NULL,'{\"role_code\":\"agent\",\"status\":\"active\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 00:28:09',NULL,NULL),(589,1,NULL,'user_logged_out','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 00:28:52',NULL,NULL),(590,1,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"login\",\"channel\":\"email\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 01:32:11',NULL,NULL),(591,1,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"login\",\"channel\":\"email\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 01:32:20',NULL,NULL),(592,1,NULL,'otp_verified','otp_challenge',38,NULL,'{\"purpose\":\"login\",\"channel\":\"email\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 01:32:44',NULL,NULL),(593,1,NULL,'user_logged_in_otp','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 01:32:44',NULL,NULL),(594,1,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"login\",\"channel\":\"email\"}','100.101.139.47','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Mobile Safari/537.36','2026-12-15 01:55:44',NULL,NULL),(595,1,NULL,'otp_verified','otp_challenge',40,NULL,'{\"purpose\":\"login\",\"channel\":\"email\"}','100.101.139.47','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Mobile Safari/537.36','2026-12-15 01:56:11',NULL,NULL),(596,1,NULL,'user_logged_in_otp','user',1,NULL,NULL,'100.101.139.47','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Mobile Safari/537.36','2026-12-15 01:56:11',NULL,NULL),(597,28,NULL,'login_failed','auth',NULL,NULL,'{\"identifier_type\":\"other\"}','100.101.139.47','okhttp/4.12.0','2026-12-15 02:03:26',NULL,NULL),(598,1,NULL,'user_logged_out','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 02:23:00',NULL,NULL),(599,1,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"login\",\"channel\":\"email\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 02:23:17',NULL,NULL),(600,1,NULL,'otp_verified','otp_challenge',41,NULL,'{\"purpose\":\"login\",\"channel\":\"email\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 02:23:41',NULL,NULL),(601,1,NULL,'user_logged_in_otp','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 02:23:41',NULL,NULL),(602,1,NULL,'user_logged_out','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 02:25:11',NULL,NULL),(603,1,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"login\",\"channel\":\"email\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 02:25:31',NULL,NULL),(604,1,NULL,'otp_verified','otp_challenge',42,NULL,'{\"purpose\":\"login\",\"channel\":\"email\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 02:25:46',NULL,NULL),(605,1,NULL,'user_logged_in_otp','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 02:25:46',NULL,NULL),(606,1,NULL,'user_logged_out','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 02:31:28',NULL,NULL),(607,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 02:32:30',NULL,NULL),(608,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 22:59:07',NULL,NULL),(609,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 22:59:09',NULL,NULL),(610,1,NULL,'admin_user_deleted','user',28,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 23:37:04',NULL,NULL),(611,NULL,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"registration\",\"channel\":\"email\"}','100.101.139.47','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Mobile Safari/537.36','2026-12-15 23:41:21',NULL,NULL),(612,NULL,NULL,'otp_verified','otp_challenge',43,NULL,'{\"purpose\":\"registration\",\"channel\":\"email\"}','100.101.139.47','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Mobile Safari/537.36','2026-12-15 23:42:21',NULL,NULL),(613,35,NULL,'customer_registered','user',35,NULL,NULL,'100.101.139.47','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Mobile Safari/537.36','2026-12-15 23:42:21',NULL,NULL),(614,35,NULL,'user_logged_out','user',35,NULL,NULL,'100.101.139.47','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Mobile Safari/537.36','2026-12-15 23:42:38',NULL,NULL),(615,NULL,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"registration\",\"channel\":\"email\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 23:53:06',NULL,NULL),(616,NULL,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"registration\",\"channel\":\"email\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 23:53:46',NULL,NULL),(617,NULL,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"registration\",\"channel\":\"email\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 23:54:04',NULL,NULL),(618,NULL,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"registration\",\"channel\":\"email\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 23:55:02',NULL,NULL),(619,NULL,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"registration\",\"channel\":\"email\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 23:55:07',NULL,NULL),(620,1,NULL,'admin_user_deleted','user',35,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 23:58:54',NULL,NULL),(621,NULL,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"registration\",\"channel\":\"email\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 23:59:20',NULL,NULL),(622,NULL,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"registration\",\"channel\":\"email\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 23:59:26',NULL,NULL),(623,NULL,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"registration\",\"channel\":\"email\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 23:59:33',NULL,NULL),(624,NULL,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"registration\",\"channel\":\"email\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 23:59:39',NULL,NULL),(629,1,NULL,'user_logged_in_otp','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-16 00:08:54',NULL,NULL),(630,1,4,'trip_created','trip',63,NULL,'{\"trip_number\":\"TR-20261216-009-005\",\"route_subroute_id\":5}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-16 00:11:08',NULL,NULL),(631,1,4,'trip_created','trip',64,NULL,'{\"trip_number\":\"TR-20261216-009-005-2\",\"route_subroute_id\":5}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-16 00:11:09',NULL,NULL),(633,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','curl/8.23.0','2026-12-16 00:12:42',NULL,NULL),(636,1,NULL,'user_logged_in_otp','user',1,NULL,NULL,'::1','curl/8.23.0','2026-12-16 00:14:03',NULL,NULL),(639,NULL,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"registration\",\"channel\":\"email\"}','100.101.139.47','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Mobile Safari/537.36','2026-12-16 01:06:16',NULL,NULL),(640,NULL,NULL,'otp_verified','otp_challenge',64,NULL,'{\"purpose\":\"registration\",\"channel\":\"email\"}','100.101.139.47','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Mobile Safari/537.36','2026-12-16 01:06:54',NULL,NULL),(641,36,NULL,'customer_registered','user',36,NULL,NULL,'100.101.139.47','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Mobile Safari/537.36','2026-12-16 01:06:54',NULL,NULL),(642,29,NULL,'user_logged_in','user',29,NULL,NULL,'::1','Mozilla/5.0 (Windows NT; Windows NT 10.0; en-US) WindowsPowerShell/5.1.26100.10147','2026-12-16 02:57:35',NULL,NULL),(643,29,NULL,'user_logged_in','user',29,NULL,NULL,'::1','Mozilla/5.0 (Windows NT; Windows NT 10.0; en-US) WindowsPowerShell/5.1.26100.10147','2026-12-16 02:58:07',NULL,NULL),(644,29,NULL,'user_logged_in','user',29,NULL,NULL,'::1','Mozilla/5.0 (Windows NT; Windows NT 10.0; en-US) WindowsPowerShell/5.1.26100.10147','2026-12-16 02:59:00',NULL,NULL),(645,29,NULL,'android_error_status_updated','android_app_error',2,'{\"status\":\"new\"}','{\"status\":\"reviewing\"}','::1','Mozilla/5.0 (Windows NT; Windows NT 10.0; en-US) WindowsPowerShell/5.1.26100.10147','2026-12-16 02:59:02',NULL,NULL),(646,29,NULL,'timezone_updated','user',29,NULL,'{\"timezone\":\"Asia\\/Aden\"}','::1','Mozilla/5.0 (Windows NT; Windows NT 10.0; en-US) WindowsPowerShell/5.1.26100.10147','2026-12-16 02:59:03',NULL,NULL),(647,29,NULL,'registration_settings_updated','registration_settings',1,NULL,'{\"email_visible\":1,\"email_required\":1,\"phone_visible\":1,\"phone_required\":1,\"password_min_length\":8}','::1','Mozilla/5.0 (Windows NT; Windows NT 10.0; en-US) WindowsPowerShell/5.1.26100.10147','2026-12-16 02:59:05',NULL,NULL),(648,29,NULL,'user_logged_in','user',29,NULL,NULL,'::1','Mozilla/5.0 (Windows NT; Windows NT 10.0; en-US) WindowsPowerShell/5.1.26100.10147','2026-12-16 03:02:11',NULL,NULL),(649,29,NULL,'android_error_status_updated','android_app_error',3,'{\"status\":\"new\"}','{\"status\":\"reviewing\"}','::1','Mozilla/5.0 (Windows NT; Windows NT 10.0; en-US) WindowsPowerShell/5.1.26100.10147','2026-12-16 03:02:13',NULL,NULL),(650,29,NULL,'timezone_updated','user',29,NULL,'{\"timezone\":\"Asia\\/Aden\"}','::1','Mozilla/5.0 (Windows NT; Windows NT 10.0; en-US) WindowsPowerShell/5.1.26100.10147','2026-12-16 03:02:13',NULL,NULL),(651,29,NULL,'android_settings_updated','android_app_settings',1,NULL,'{\"app_name\":\"?????\",\"maintenance_mode\":0}','::1','Mozilla/5.0 (Windows NT; Windows NT 10.0; en-US) WindowsPowerShell/5.1.26100.10147','2026-12-16 03:02:15',NULL,NULL),(652,29,NULL,'registration_settings_updated','registration_settings',1,NULL,'{\"email_visible\":1,\"email_required\":1,\"phone_visible\":1,\"phone_required\":1,\"password_min_length\":8}','::1','Mozilla/5.0 (Windows NT; Windows NT 10.0; en-US) WindowsPowerShell/5.1.26100.10147','2026-12-16 03:02:15',NULL,NULL),(653,29,NULL,'ticket_template_created','ticket_template',2,NULL,'{\"name\":\"QA Test Template\",\"channel\":\"app\"}','::1','Mozilla/5.0 (Windows NT; Windows NT 10.0; en-US) WindowsPowerShell/5.1.26100.10147','2026-12-16 03:02:16',NULL,NULL),(654,29,NULL,'ticket_template_updated','ticket_template',2,NULL,'{\"name\":\"QA Test Template v2\"}','::1','Mozilla/5.0 (Windows NT; Windows NT 10.0; en-US) WindowsPowerShell/5.1.26100.10147','2026-12-16 03:02:16',NULL,NULL),(655,29,NULL,'ticket_template_deleted','ticket_template',2,NULL,NULL,'::1','Mozilla/5.0 (Windows NT; Windows NT 10.0; en-US) WindowsPowerShell/5.1.26100.10147','2026-12-16 03:02:17',NULL,NULL),(656,29,NULL,'user_logged_in','user',29,NULL,NULL,'::1','Mozilla/5.0 (Windows NT; Windows NT 10.0; en-US) WindowsPowerShell/5.1.26100.10147','2026-12-16 03:03:03',NULL,NULL),(657,29,NULL,'visa_type_created','visa_type',2717,NULL,'{\"code\":\"qa_visa\",\"name_ar\":\"تأشيرة اختبار\",\"name_en\":\"QA Visa\",\"requires_visa_number\":1,\"is_resident\":0,\"is_active\":1,\"sort_order\":0}','::1','Mozilla/5.0 (Windows NT; Windows NT 10.0; en-US) WindowsPowerShell/5.1.26100.10147','2026-12-16 03:03:04',NULL,NULL),(658,29,NULL,'android_section_created','android_app_section',9,NULL,'{\"section_key\":\"qa-section\"}','::1','Mozilla/5.0 (Windows NT; Windows NT 10.0; en-US) WindowsPowerShell/5.1.26100.10147','2026-12-16 03:03:04',NULL,NULL),(659,29,NULL,'user_logged_in','user',29,NULL,NULL,'::1','Mozilla/5.0 (Windows NT; Windows NT 10.0; en-US) WindowsPowerShell/5.1.26100.10147','2026-12-16 03:03:35',NULL,NULL),(660,29,NULL,'visa_type_created','visa_type',2814,NULL,'{\"code\":\"qa_visa\",\"name_ar\":\"تأشيرة اختبار\",\"name_en\":\"QA Visa\",\"requires_visa_number\":1,\"is_resident\":0,\"is_active\":1,\"sort_order\":0}','::1','Mozilla/5.0 (Windows NT; Windows NT 10.0; en-US) WindowsPowerShell/5.1.26100.10147','2026-12-16 03:03:36',NULL,NULL),(661,29,NULL,'visa_type_updated','visa_type',2814,'{\"code\":\"qa_visa\",\"requires_visa_number\":1}','{\"code\":\"qa_visa\",\"name_ar\":\"تأشيرة اختبار 2\",\"name_en\":\"QA Visa\",\"requires_visa_number\":0,\"is_resident\":0,\"is_active\":1,\"sort_order\":0}','::1','Mozilla/5.0 (Windows NT; Windows NT 10.0; en-US) WindowsPowerShell/5.1.26100.10147','2026-12-16 03:03:37',NULL,NULL),(662,29,NULL,'user_logged_in','user',29,NULL,NULL,'::1','Mozilla/5.0 (Windows NT; Windows NT 10.0; en-US) WindowsPowerShell/5.1.26100.10147','2026-12-16 03:05:22',NULL,NULL),(663,29,NULL,'passenger_field_created','passenger_field',14,NULL,'{\"field_key\":\"qa_test_field\",\"name_ar\":\"حقل اختبار\",\"name_en\":\"QA Test\",\"description_ar\":\"\",\"description_en\":\"\",\"field_type\":\"text\",\"is_active\":1,\"is_required\":0,\"min_length\":null,\"max_length\":null,\"min_value\":null,\"max_value\":null,\"input_pattern\":\"\",\"error_message_ar\":\"\",\"error_message_en\":\"\",\"default_value\":\"\",\"allowed_chars\":\"\",\"allowed_languages\":\"\",\"options_json\":null,\"show_on_site\":1,\"show_on_app\":1,\"depends_on_nationality\":\"\",\"depends_on_visa_type_id\":null,\"sort_order\":50}','::1','Mozilla/5.0 (Windows NT; Windows NT 10.0; en-US) WindowsPowerShell/5.1.26100.10147','2026-12-16 03:05:22',NULL,NULL),(664,29,NULL,'passenger_field_updated','passenger_field',14,'{\"is_active\":1,\"is_required\":0}','{\"is_active\":1,\"is_required\":0}','::1','Mozilla/5.0 (Windows NT; Windows NT 10.0; en-US) WindowsPowerShell/5.1.26100.10147','2026-12-16 03:05:23',NULL,NULL),(665,29,NULL,'passenger_field_deleted','passenger_field',14,'{\"field_key\":\"qa_test_field\"}',NULL,'::1','Mozilla/5.0 (Windows NT; Windows NT 10.0; en-US) WindowsPowerShell/5.1.26100.10147','2026-12-16 03:05:24',NULL,NULL),(666,29,NULL,'visa_type_created','visa_type',3007,NULL,'{\"code\":\"qa_visa\",\"name_ar\":\"تأشيرة اختبار\",\"name_en\":\"QA Visa\",\"requires_visa_number\":1,\"is_resident\":0,\"is_active\":1,\"sort_order\":0}','::1','Mozilla/5.0 (Windows NT; Windows NT 10.0; en-US) WindowsPowerShell/5.1.26100.10147','2026-12-16 03:05:24',NULL,NULL),(667,29,NULL,'visa_type_updated','visa_type',3007,'{\"code\":\"qa_visa\",\"requires_visa_number\":1}','{\"code\":\"qa_visa\",\"name_ar\":\"تأشيرة اختبار 2\",\"name_en\":\"QA Visa\",\"requires_visa_number\":0,\"is_resident\":0,\"is_active\":1,\"sort_order\":0}','::1','Mozilla/5.0 (Windows NT; Windows NT 10.0; en-US) WindowsPowerShell/5.1.26100.10147','2026-12-16 03:05:25',NULL,NULL),(668,29,NULL,'visa_type_toggled','visa_type',3007,'{\"is_active\":1}','{\"is_active\":0}','::1','Mozilla/5.0 (Windows NT; Windows NT 10.0; en-US) WindowsPowerShell/5.1.26100.10147','2026-12-16 03:05:26',NULL,NULL),(669,29,NULL,'android_section_created','android_app_section',11,NULL,'{\"section_key\":\"qa-test-section\"}','::1','Mozilla/5.0 (Windows NT; Windows NT 10.0; en-US) WindowsPowerShell/5.1.26100.10147','2026-12-16 03:05:27',NULL,NULL),(670,29,NULL,'android_section_updated','android_app_section',11,'{\"section_key\":\"qa-test-section\"}','{\"section_key\":\"qa-test-section\"}','::1','Mozilla/5.0 (Windows NT; Windows NT 10.0; en-US) WindowsPowerShell/5.1.26100.10147','2026-12-16 03:05:28',NULL,NULL),(671,29,NULL,'android_section_deleted','android_app_section',11,NULL,NULL,'::1','Mozilla/5.0 (Windows NT; Windows NT 10.0; en-US) WindowsPowerShell/5.1.26100.10147','2026-12-16 03:05:29',NULL,NULL),(672,NULL,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"registration\",\"channel\":\"email\"}','::1','curl/8.23.0','2026-12-16 03:16:29',NULL,NULL),(673,NULL,NULL,'otp_verified','otp_challenge',65,NULL,'{\"purpose\":\"registration\",\"channel\":\"email\"}','::1','curl/8.23.0','2026-12-16 03:16:30',NULL,NULL),(674,37,NULL,'customer_registered','user',37,NULL,NULL,'::1','curl/8.23.0','2026-12-16 03:16:30',NULL,NULL),(675,37,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"login\",\"channel\":\"email\"}','::1','curl/8.23.0','2026-12-16 03:16:38',NULL,NULL),(676,37,NULL,'otp_verified','otp_challenge',66,NULL,'{\"purpose\":\"login\",\"channel\":\"email\"}','::1','curl/8.23.0','2026-12-16 03:16:39',NULL,NULL),(677,37,NULL,'user_logged_in_otp','user',37,NULL,NULL,'::1','curl/8.23.0','2026-12-16 03:16:39',NULL,NULL),(678,37,NULL,'user_logged_in','user',37,NULL,NULL,'::1','curl/8.23.0','2026-12-16 03:16:41',NULL,NULL),(679,37,NULL,'user_logged_in','user',37,NULL,NULL,'::1','curl/8.23.0','2026-12-16 03:16:42',NULL,NULL),(680,NULL,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"registration\",\"channel\":\"email\"}','::1','curl/8.23.0','2026-12-16 03:16:51',NULL,NULL),(681,NULL,NULL,'otp_verified','otp_challenge',67,NULL,'{\"purpose\":\"registration\",\"channel\":\"email\"}','::1','curl/8.23.0','2026-12-16 03:16:52',NULL,NULL),(682,38,NULL,'customer_registered','user',38,NULL,NULL,'::1','curl/8.23.0','2026-12-16 03:16:52',NULL,NULL),(683,39,NULL,'user_logged_in','user',39,NULL,NULL,'::1','curl/8.23.0','2026-12-16 03:16:57',NULL,NULL),(684,40,NULL,'user_logged_in','user',40,NULL,NULL,'::1','curl/8.23.0','2026-12-16 03:17:00',NULL,NULL),(685,40,NULL,'registration_settings_updated','registration_settings',1,NULL,'{\"email_visible\":1,\"email_required\":0,\"phone_visible\":1,\"phone_required\":1,\"password_min_length\":8}','::1','curl/8.23.0','2026-12-16 03:17:01',NULL,NULL),(686,40,NULL,'registration_settings_updated','registration_settings',1,NULL,'{\"email_visible\":1,\"email_required\":1,\"phone_visible\":1,\"phone_required\":1,\"password_min_length\":8}','::1','curl/8.23.0','2026-12-16 03:17:02',NULL,NULL),(687,NULL,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"registration\",\"channel\":\"email\"}','::1','curl/8.23.0','2026-12-16 03:19:10',NULL,NULL),(688,NULL,NULL,'otp_verified','otp_challenge',68,NULL,'{\"purpose\":\"registration\",\"channel\":\"email\"}','::1','curl/8.23.0','2026-12-16 03:19:11',NULL,NULL),(689,41,NULL,'customer_registered','user',41,NULL,NULL,'::1','curl/8.23.0','2026-12-16 03:19:11',NULL,NULL),(690,41,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"login\",\"channel\":\"email\"}','::1','curl/8.23.0','2026-12-16 03:19:18',NULL,NULL),(691,41,NULL,'otp_verified','otp_challenge',69,NULL,'{\"purpose\":\"login\",\"channel\":\"email\"}','::1','curl/8.23.0','2026-12-16 03:19:19',NULL,NULL),(692,41,NULL,'user_logged_in_otp','user',41,NULL,NULL,'::1','curl/8.23.0','2026-12-16 03:19:19',NULL,NULL),(693,41,NULL,'user_logged_in','user',41,NULL,NULL,'::1','curl/8.23.0','2026-12-16 03:19:21',NULL,NULL),(694,41,NULL,'user_logged_in','user',41,NULL,NULL,'::1','curl/8.23.0','2026-12-16 03:19:22',NULL,NULL),(695,41,NULL,'passport_document_uploaded','document',NULL,NULL,'{\"mime_type\":\"image\\/png\",\"size\":70,\"booking_id\":null}','::1','curl/8.23.0','2026-12-16 03:19:23',NULL,NULL),(696,NULL,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"registration\",\"channel\":\"email\"}','::1','curl/8.23.0','2026-12-16 03:19:30',NULL,NULL),(697,NULL,NULL,'otp_verified','otp_challenge',70,NULL,'{\"purpose\":\"registration\",\"channel\":\"email\"}','::1','curl/8.23.0','2026-12-16 03:19:30',NULL,NULL),(698,42,NULL,'customer_registered','user',42,NULL,NULL,'::1','curl/8.23.0','2026-12-16 03:19:30',NULL,NULL),(699,43,NULL,'user_logged_in','user',43,NULL,NULL,'::1','curl/8.23.0','2026-12-16 03:19:35',NULL,NULL),(700,44,NULL,'user_logged_in','user',44,NULL,NULL,'::1','curl/8.23.0','2026-12-16 03:19:37',NULL,NULL),(701,44,NULL,'registration_settings_updated','registration_settings',1,NULL,'{\"email_visible\":1,\"email_required\":0,\"phone_visible\":1,\"phone_required\":1,\"password_min_length\":8}','::1','curl/8.23.0','2026-12-16 03:19:38',NULL,NULL),(702,44,NULL,'registration_settings_updated','registration_settings',1,NULL,'{\"email_visible\":1,\"email_required\":1,\"phone_visible\":1,\"phone_required\":1,\"password_min_length\":8}','::1','curl/8.23.0','2026-12-16 03:19:40',NULL,NULL),(703,NULL,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"registration\",\"channel\":\"email\"}','::1','curl/8.23.0','2026-12-16 03:20:49',NULL,NULL),(704,NULL,NULL,'otp_verified','otp_challenge',71,NULL,'{\"purpose\":\"registration\",\"channel\":\"email\"}','::1','curl/8.23.0','2026-12-16 03:20:50',NULL,NULL),(705,45,NULL,'customer_registered','user',45,NULL,NULL,'::1','curl/8.23.0','2026-12-16 03:20:50',NULL,NULL),(706,1,NULL,'passenger_field_toggled','passenger_field',13,'{\"is_active\":1}','{\"is_active\":0}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-16 03:21:28',NULL,NULL),(707,1,NULL,'passenger_field_toggled','passenger_field',13,'{\"is_active\":0}','{\"is_active\":1}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-16 03:21:35',NULL,NULL),(708,NULL,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"registration\",\"channel\":\"email\"}','::1','curl/8.23.0','2026-12-16 03:21:42',NULL,NULL),(709,NULL,NULL,'otp_verified','otp_challenge',72,NULL,'{\"purpose\":\"registration\",\"channel\":\"email\"}','::1','curl/8.23.0','2026-12-16 03:21:43',NULL,NULL),(710,46,NULL,'customer_registered','user',46,NULL,NULL,'::1','curl/8.23.0','2026-12-16 03:21:43',NULL,NULL),(711,46,NULL,'saved_passenger_created','passenger',50,NULL,'{\"has_passport\":true,\"visa_type_id\":1}','::1','curl/8.23.0','2026-12-16 03:21:44',NULL,NULL),(712,NULL,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"registration\",\"channel\":\"email\"}','::1','curl/8.23.0','2026-12-16 03:23:31',NULL,NULL),(713,NULL,NULL,'otp_verified','otp_challenge',73,NULL,'{\"purpose\":\"registration\",\"channel\":\"email\"}','::1','curl/8.23.0','2026-12-16 03:23:32',NULL,NULL),(714,47,NULL,'customer_registered','user',47,NULL,NULL,'::1','curl/8.23.0','2026-12-16 03:23:32',NULL,NULL),(715,47,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"login\",\"channel\":\"email\"}','::1','curl/8.23.0','2026-12-16 03:23:39',NULL,NULL),(716,47,NULL,'otp_verified','otp_challenge',74,NULL,'{\"purpose\":\"login\",\"channel\":\"email\"}','::1','curl/8.23.0','2026-12-16 03:23:39',NULL,NULL),(717,47,NULL,'user_logged_in_otp','user',47,NULL,NULL,'::1','curl/8.23.0','2026-12-16 03:23:39',NULL,NULL),(718,47,NULL,'device_trusted','user_device',NULL,NULL,'{\"platform\":\"android\"}','::1','curl/8.23.0','2026-12-16 03:23:40',NULL,NULL),(719,47,NULL,'user_logged_in','user',47,NULL,NULL,'::1','curl/8.23.0','2026-12-16 03:23:41',NULL,NULL),(720,47,NULL,'device_untrusted','user_device',NULL,NULL,NULL,'::1','curl/8.23.0','2026-12-16 03:23:42',NULL,NULL),(721,47,NULL,'saved_passenger_created','passenger',51,NULL,'{\"has_passport\":true,\"visa_type_id\":1}','::1','curl/8.23.0','2026-12-16 03:23:43',NULL,NULL),(722,47,NULL,'passport_document_uploaded','document',51,NULL,'{\"mime_type\":\"image\\/png\",\"size\":70,\"booking_id\":null}','::1','curl/8.23.0','2026-12-16 03:23:44',NULL,NULL),(723,NULL,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"registration\",\"channel\":\"email\"}','::1','curl/8.23.0','2026-12-16 03:23:50',NULL,NULL),(724,NULL,NULL,'otp_verified','otp_challenge',75,NULL,'{\"purpose\":\"registration\",\"channel\":\"email\"}','::1','curl/8.23.0','2026-12-16 03:23:51',NULL,NULL),(725,48,NULL,'customer_registered','user',48,NULL,NULL,'::1','curl/8.23.0','2026-12-16 03:23:51',NULL,NULL),(726,49,NULL,'user_logged_in','user',49,NULL,NULL,'::1','curl/8.23.0','2026-12-16 03:23:55',NULL,NULL),(727,50,NULL,'user_logged_in','user',50,NULL,NULL,'::1','curl/8.23.0','2026-12-16 03:23:58',NULL,NULL),(728,50,NULL,'registration_settings_updated','registration_settings',1,NULL,'{\"email_visible\":1,\"email_required\":0,\"phone_visible\":1,\"phone_required\":1,\"password_min_length\":8}','::1','curl/8.23.0','2026-12-16 03:23:59',NULL,NULL),(729,50,NULL,'registration_settings_updated','registration_settings',1,NULL,'{\"email_visible\":1,\"email_required\":1,\"phone_visible\":1,\"phone_required\":1,\"password_min_length\":8}','::1','curl/8.23.0','2026-12-16 03:24:00',NULL,NULL),(730,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-16 03:27:54',NULL,NULL),(731,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-16 03:27:55',NULL,NULL),(732,1,NULL,'visa_type_toggled','visa_type',1,'{\"is_active\":1}','{\"is_active\":0}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-16 03:45:44',NULL,NULL),(733,1,NULL,'visa_type_toggled','visa_type',1,'{\"is_active\":0}','{\"is_active\":1}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-16 03:45:48',NULL,NULL),(734,1,NULL,'passenger_field_toggled','passenger_field',11,'{\"is_active\":1}','{\"is_active\":0}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-16 04:01:34',NULL,NULL),(735,1,NULL,'passenger_field_toggled','passenger_field',12,'{\"is_active\":1}','{\"is_active\":0}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-16 04:01:37',NULL,NULL),(736,1,NULL,'passenger_field_toggled','passenger_field',13,'{\"is_active\":1}','{\"is_active\":0}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-16 04:01:39',NULL,NULL),(737,1,NULL,'passenger_field_toggled','passenger_field',10,'{\"is_active\":1}','{\"is_active\":0}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-16 04:02:09',NULL,NULL),(738,1,NULL,'passenger_field_toggled','passenger_field',11,'{\"is_active\":0}','{\"is_active\":1}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-16 04:03:51',NULL,NULL),(739,1,NULL,'passenger_field_toggled','passenger_field',11,'{\"is_active\":1}','{\"is_active\":0}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-16 04:04:18',NULL,NULL),(740,1,NULL,'passenger_field_toggled','passenger_field',3,'{\"is_active\":1}','{\"is_active\":0}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-16 04:30:32',NULL,NULL),(741,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-16 23:56:45',NULL,NULL),(742,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"الغزالي\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','','','2026-12-17 00:02:34',NULL,NULL),(743,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"الغزالي\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','','','2026-12-17 00:23:52',NULL,NULL),(744,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-17 00:32:42',NULL,NULL),(745,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"الغزالي\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-17 00:33:46',NULL,NULL),(746,1,2,'trip_created','trip',65,NULL,'{\"trip_number\":\"TR-20261217-007-002\",\"route_subroute_id\":2}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-17 00:34:38',NULL,NULL),(747,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"الغزالي\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-17 00:35:01',NULL,NULL),(748,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"يمن درايف\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','','','2026-12-17 00:48:21',NULL,NULL),(749,1,NULL,'otp_ertiqasoft_login','otp_provider',8,NULL,'{\"type\":2,\"authenticated\":true}','','','2026-12-17 00:48:24',NULL,NULL),(750,1,NULL,'otp_ertiqasoft_login','otp_provider',8,NULL,'{\"type\":2,\"authenticated\":true}','','','2026-12-17 00:50:27',NULL,NULL),(751,1,NULL,'otp_ertiqasoft_login','otp_provider',8,NULL,'{\"type\":2,\"authenticated\":true}','','','2026-12-17 00:50:37',NULL,NULL),(752,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"الغزالي\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-17 00:53:20',NULL,NULL),(753,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"الغزالي\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','','','2026-12-17 00:56:31',NULL,NULL),(754,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"يمن درايف\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','','','2026-12-17 00:57:18',NULL,NULL),(755,1,NULL,'otp_ertiqasoft_login','otp_provider',8,NULL,'{\"type\":2,\"authenticated\":true}','','','2026-12-17 00:57:19',NULL,NULL),(756,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"يمن درايف\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-17 01:01:17',NULL,NULL),(757,1,NULL,'otp_ertiqasoft_login','otp_provider',8,NULL,'{\"type\":2,\"authenticated\":true}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-17 01:01:53',NULL,NULL),(758,NULL,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"registration\",\"channel\":\"email\"}','100.101.139.47','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Mobile Safari/537.36','2026-12-17 01:07:29',NULL,NULL),(759,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"الغزالي\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-17 01:11:15',NULL,NULL),(760,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"الغزالي\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-17 01:11:46',NULL,NULL),(761,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"الغزالي\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-17 01:21:14',NULL,NULL),(762,1,NULL,'otp_ertiqasoft_login','otp_provider',8,NULL,'{\"type\":2,\"authenticated\":true}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-17 01:22:03',NULL,NULL),(763,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"الغزالي\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-17 01:22:36',NULL,NULL),(764,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"الغزالي\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-17 01:23:24',NULL,NULL),(765,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"الغزالي\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-17 01:24:10',NULL,NULL),(766,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"الغزالي\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','','','2026-12-17 01:27:08',NULL,NULL),(767,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"الغزالي\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','','','2026-12-17 01:27:22',NULL,NULL),(768,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"الغزالي\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','','','2026-12-17 01:27:22',NULL,NULL),(769,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"الغزالي\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-17 01:28:45',NULL,NULL),(770,1,NULL,'admin_user_deleted','user',36,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-17 01:35:34',NULL,NULL),(771,NULL,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"registration\",\"channel\":\"email\"}','100.101.139.47','okhttp/4.12.0','2026-12-17 01:36:20',NULL,NULL),(772,NULL,NULL,'otp_verified','otp_challenge',81,NULL,'{\"purpose\":\"registration\",\"channel\":\"email\"}','100.101.139.47','okhttp/4.12.0','2026-12-17 01:36:48',NULL,NULL),(773,52,NULL,'customer_registered','user',52,NULL,NULL,'100.101.139.47','okhttp/4.12.0','2026-12-17 01:36:49',NULL,NULL),(774,52,NULL,'device_trusted','user_device',NULL,NULL,'{\"platform\":\"android\"}','100.101.139.47','okhttp/4.12.0','2026-12-17 01:36:51',NULL,NULL),(775,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"الغزالي\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-17 02:00:20',NULL,NULL),(776,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"الغزالي\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-17 02:01:15',NULL,NULL),(777,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"الغزالي\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-17 02:02:34',NULL,NULL),(778,1,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"login\",\"channel\":\"email\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-17 02:05:21',NULL,NULL),(779,1,NULL,'otp_verified','otp_challenge',82,NULL,'{\"purpose\":\"login\",\"channel\":\"email\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-17 02:06:08',NULL,NULL),(780,1,NULL,'user_logged_in_otp','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-17 02:06:08',NULL,NULL),(781,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"الغزالي\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-17 02:09:51',NULL,NULL),(782,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"الغزالي\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-17 02:10:09',NULL,NULL),(783,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"الغزالي\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-17 02:19:44',NULL,NULL),(784,1,NULL,'login_failed','auth',NULL,NULL,'{\"identifier_type\":\"other\"}','100.101.139.47','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Mobile Safari/537.36','2026-12-17 02:29:14',NULL,NULL),(785,1,NULL,'login_failed','auth',NULL,NULL,'{\"identifier_type\":\"other\"}','100.101.139.47','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Mobile Safari/537.36','2026-12-17 02:29:28',NULL,NULL),(786,1,NULL,'login_failed','auth',NULL,NULL,'{\"identifier_type\":\"other\"}','100.101.139.47','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Mobile Safari/537.36','2026-12-17 02:29:30',NULL,NULL),(787,1,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"login\",\"channel\":\"email\"}','100.101.139.47','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Mobile Safari/537.36','2026-12-17 02:29:55',NULL,NULL),(788,1,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"login\",\"channel\":\"email\"}','100.101.139.47','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Mobile Safari/537.36','2026-12-17 02:30:05',NULL,NULL),(789,1,NULL,'otp_verified','otp_challenge',84,NULL,'{\"purpose\":\"login\",\"channel\":\"email\"}','100.101.139.47','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Mobile Safari/537.36','2026-12-17 02:30:41',NULL,NULL),(790,1,NULL,'user_logged_in_otp','user',1,NULL,NULL,'100.101.139.47','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Mobile Safari/537.36','2026-12-17 02:30:42',NULL,NULL),(791,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"الغزالي\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\"}','100.101.139.47','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Mobile Safari/537.36','2026-12-17 02:31:38',NULL,NULL),(792,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"الغزالي\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-17 02:43:07',NULL,NULL),(793,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"الغزالي\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-17 02:48:51',NULL,NULL),(794,1,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"login\",\"channel\":\"email\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-17 02:54:27',NULL,NULL),(795,1,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"login\",\"channel\":\"email\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-17 02:54:35',NULL,NULL),(796,1,NULL,'otp_verified','otp_challenge',86,NULL,'{\"purpose\":\"login\",\"channel\":\"email\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-17 02:55:31',NULL,NULL),(797,1,NULL,'user_logged_in_otp','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-17 02:55:31',NULL,NULL),(798,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"الغزالي\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-17 02:56:17',NULL,NULL),(799,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"الغزالي\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-17 02:56:47',NULL,NULL),(800,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-17 03:13:09',NULL,NULL),(801,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"الغزالي\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-17 03:39:29',NULL,NULL),(802,1,NULL,'otp_ertiqasoft_login','otp_provider',8,NULL,'{\"type\":2,\"authenticated\":true}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-17 03:51:51',NULL,NULL),(803,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"الغزالي\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-17 03:54:11',NULL,NULL),(804,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"الغزالي\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-17 03:54:47',NULL,NULL),(805,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"الغزالي\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-17 03:55:01',NULL,NULL),(806,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"الغزالي\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-17 03:56:08',NULL,NULL),(807,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"الغزالي\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-17 03:58:34',NULL,NULL),(808,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-17 04:05:17',NULL,NULL),(809,1,NULL,'otp_ertiqasoft_login','otp_provider',8,NULL,'{\"type\":2,\"authenticated\":true}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-17 04:07:13',NULL,NULL),(810,1,NULL,'otp_ertiqasoft_login','otp_provider',8,NULL,'{\"type\":2,\"authenticated\":true}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-17 04:07:33',NULL,NULL),(811,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"محمد\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-17 04:08:32',NULL,NULL),(812,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"الغزالي\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-17 04:09:42',NULL,NULL),(813,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"الغزالي\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-17 04:10:18',NULL,NULL),(814,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"الغزالي\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-17 04:10:29',NULL,NULL),(815,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"يمن درايف\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-17 04:11:00',NULL,NULL),(816,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"يمن درايف\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-17 04:11:41',NULL,NULL),(817,1,NULL,'otp_ertiqasoft_login','otp_provider',8,NULL,'{\"type\":2,\"authenticated\":true}','','','2026-12-17 04:12:38',NULL,NULL),(818,1,NULL,'otp_ertiqasoft_login','otp_provider',9,NULL,'{\"type\":2,\"authenticated\":true}','','','2026-12-17 04:12:40',NULL,NULL),(819,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"محمد\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-17 04:27:11',NULL,NULL),(820,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"يمن درايف\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-17 04:27:25',NULL,NULL),(821,1,NULL,'otp_ertiqasoft_login','otp_provider',8,NULL,'{\"type\":2,\"authenticated\":true}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-17 04:27:37',NULL,NULL),(822,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"الغزالي\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-17 04:29:03',NULL,NULL),(823,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"يمن درايف\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-17 04:29:22',NULL,NULL),(824,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-18 04:39:59',NULL,NULL),(825,1,NULL,'otp_ertiqasoft_login','otp_provider',8,NULL,'{\"type\":2,\"authenticated\":true}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-18 04:40:52',NULL,NULL),(826,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"الغزالي\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-18 04:41:26',NULL,NULL),(827,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"يمن درايف\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-18 04:41:58',NULL,NULL),(828,1,NULL,'otp_ertiqasoft_login','otp_provider',8,NULL,'{\"type\":2,\"authenticated\":true}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-18 04:42:08',NULL,NULL),(829,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-18 22:01:54',NULL,NULL),(830,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-18 22:34:57',NULL,NULL),(831,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-18 22:34:59',NULL,NULL),(836,1,2,'recurring_trips_created','trip_recurrence',NULL,NULL,'{\"recurrence_group\":\"RG-01327CD7E9CA\",\"count\":3,\"route_id\":7,\"route_subroute_id\":2,\"bus_id\":null}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-18 23:07:56',NULL,NULL),(839,53,NULL,'customer_registered','user',53,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-18 23:21:21',NULL,NULL),(840,1,NULL,'passenger_field_toggled','passenger_field',3,'{\"is_active\":0}','{\"is_active\":1}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-18 23:22:54',NULL,NULL),(841,1,NULL,'passenger_field_updated','passenger_field',3,'{\"is_active\":1,\"is_required\":1}','{\"is_active\":0,\"is_required\":0}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-18 23:23:03',NULL,NULL),(842,1,NULL,'passenger_field_updated','passenger_field',10,'{\"is_active\":0,\"is_required\":1}','{\"is_active\":0,\"is_required\":0}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-18 23:23:18',NULL,NULL),(843,1,NULL,'passenger_field_updated','passenger_field',11,'{\"is_active\":0,\"is_required\":1}','{\"is_active\":0,\"is_required\":0}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-18 23:23:25',NULL,NULL),(844,1,NULL,'passenger_field_updated','passenger_field',12,'{\"is_active\":0,\"is_required\":0}','{\"is_active\":0,\"is_required\":0}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-18 23:23:32',NULL,NULL),(845,1,1,'expense_recorded','expense',2,NULL,'{\"amount\": \"12.34\", \"category\": \"اختبار آلي\"}',NULL,NULL,'2026-12-18 23:25:26',NULL,NULL),(846,1,1,'expense_reversed','expense',2,NULL,'{\"reversed_entries\": \"2\", \"reason\": \"إلغاء المصروف 2\"}',NULL,NULL,'2026-12-18 23:25:26',NULL,NULL),(847,1,1,'expense_recorded','expense',3,NULL,'{\"amount\": \"12.34\", \"category\": \"اختبار آلي\"}',NULL,NULL,'2026-12-18 23:28:59',NULL,NULL),(848,1,1,'expense_reversed','expense',3,NULL,'{\"reversed_entries\": \"2\", \"reason\": \"إلغاء المصروف 3\"}',NULL,NULL,'2026-12-18 23:28:59',NULL,NULL),(849,1,1,'expense_recorded','expense',4,NULL,'{\"amount\": \"12.34\", \"category\": \"اختبار آلي\"}',NULL,NULL,'2026-12-18 23:31:44',NULL,NULL),(850,1,1,'expense_reversed','expense',4,NULL,'{\"reversed_entries\": \"2\", \"reason\": \"إلغاء المصروف 4\"}',NULL,NULL,'2026-12-18 23:31:44',NULL,NULL),(851,53,2,'booking_created','booking',100,NULL,'{\"status\": \"pending\", \"booking_number\": \"BK-2026-991008\", \"customer_name\": \"كفايه احمد\"}',NULL,NULL,'2026-12-18 23:39:15',NULL,NULL),(854,53,NULL,'user_logged_out','user',53,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-18 23:57:15',NULL,NULL),(855,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-18 23:57:38',NULL,NULL),(856,NULL,2,'booking_expired_on_request','booking',100,'{\"status\":\"pending\"}','{\"status\":\"expired\"}',NULL,NULL,'2026-12-19 00:09:19',NULL,NULL),(857,1,NULL,'reference_status_updated','exchange-rates',1,NULL,'{\"status\":\"inactive\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-19 00:17:13',NULL,NULL),(858,1,NULL,'passenger_field_toggled','passenger_field',13,'{\"is_active\":0}','{\"is_active\":1}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-19 00:35:24',NULL,NULL),(859,1,NULL,'passenger_field_toggled','passenger_field',13,'{\"is_active\":1}','{\"is_active\":0}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-19 00:35:49',NULL,NULL),(860,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-19 01:26:38',NULL,NULL),(861,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-19 01:28:40',NULL,NULL),(862,1,NULL,'android_settings_updated','android_app_settings',1,NULL,'{\"app_name\":\"رِحلة\",\"maintenance_mode\":1}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-19 01:29:14',NULL,NULL),(863,1,NULL,'android_settings_updated','android_app_settings',1,NULL,'{\"app_name\":\"رِحلة\",\"maintenance_mode\":0}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-19 01:29:43',NULL,NULL),(864,1,NULL,'android_section_toggled','android_app_section',8,'{\"is_visible\":1}','{\"is_visible\":0}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-19 01:29:59',NULL,NULL),(865,1,NULL,'android_section_toggled','android_app_section',7,'{\"is_visible\":1}','{\"is_visible\":0}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-19 01:30:00',NULL,NULL),(866,52,NULL,'user_profile_updated','user',52,NULL,'{\"password_changed\":false}','100.101.139.47','okhttp/4.12.0','2026-12-19 01:31:11',NULL,NULL),(867,52,NULL,'user_profile_updated','user',52,NULL,'{\"password_changed\":false}','100.101.139.47','okhttp/4.12.0','2026-12-19 01:31:15',NULL,NULL),(868,52,2,'booking_created','booking',103,NULL,'{\"status\": \"pending\", \"booking_number\": \"BK-2026-991009\", \"customer_name\": \"صلاخ\"}',NULL,NULL,'2026-12-19 01:32:22',NULL,NULL),(869,NULL,2,'booking_expired_on_request','booking',103,'{\"status\":\"pending\"}','{\"status\":\"expired\"}',NULL,NULL,'2026-12-19 02:10:39',NULL,NULL),(870,52,2,'booking_created','booking',104,NULL,'{\"status\": \"pending\", \"booking_number\": \"BK-2026-991010\", \"customer_name\": \"محمد\"}',NULL,NULL,'2026-12-19 02:15:40',NULL,NULL),(871,1,2,'booking_confirmed','booking',104,'{\"status\":\"pending\"}','{\"status\":\"confirmed\"}',NULL,NULL,'2026-12-19 02:16:04',NULL,NULL),(872,52,NULL,'user_profile_updated','user',52,NULL,'{\"password_changed\":false}','100.101.139.47','okhttp/4.12.0','2026-12-19 02:20:32',NULL,NULL),(873,52,NULL,'user_profile_updated','user',52,NULL,'{\"password_changed\":false}','100.101.139.47','okhttp/4.12.0','2026-12-19 02:20:50',NULL,NULL),(874,52,NULL,'user_profile_image_updated','user',52,NULL,'{\"path\":\"uploads\\/profiles\\/user_52_f8770b9d5a.jpg\"}','100.101.139.47','okhttp/4.12.0','2026-12-19 02:20:51',NULL,NULL),(875,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-20 01:37:42',NULL,NULL),(876,NULL,NULL,'login_failed','auth',NULL,NULL,'{\"identifier_type\":\"other\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-20 01:39:18',NULL,NULL),(877,1,NULL,'admin_user_deleted','user',34,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-20 01:41:53',NULL,NULL),(878,1,2,'admin_user_created','user',54,NULL,'{\"role_code\":\"company_admin\",\"status\":\"active\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-20 01:42:46',NULL,NULL),(879,54,2,'user_logged_in','user',54,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-20 01:42:50',NULL,NULL),(880,26,2,'user_logged_in','user',26,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-20 01:43:58',NULL,NULL),(890,1,NULL,'subroute_created','route_subroute',6,NULL,'{\"origin_city_id\":1,\"destination_city_id\":9,\"origin_station_id\":1,\"company_amount\":60000,\"amount\":70000,\"currency_id\":1,\"times\":{\"origin_arrival_time\":null,\"origin_departure_time\":\"15:30:00\",\"destination_arrival_time\":\"15:00:00\",\"destination_departure_time\":null}}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-20 02:17:18',NULL,NULL),(891,1,2,'trip_created','trip',71,NULL,'{\"trip_number\":\"TR-20261220-007-002\",\"route_subroute_id\":2}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-20 02:38:32',NULL,NULL),(892,1,2,'agent_financial_settings_updated','agent',5,'{\"status\":\"active\",\"credit_enabled\":0,\"credit_limit\":\"50000.00\"}','{\"status\":\"active\",\"credit_enabled\":true,\"credit_limit\":50000,\"minimum_balance\":50000}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-20 02:41:56',NULL,NULL),(893,1,2,'agent_financial_settings_updated','agent',5,'{\"status\":\"active\",\"credit_enabled\":1,\"credit_limit\":\"50000.00\"}','{\"status\":\"active\",\"credit_enabled\":true,\"credit_limit\":50000,\"minimum_balance\":50000}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-20 02:41:58',NULL,NULL),(894,26,2,'booking_confirmed','booking',106,NULL,'{\"status\": \"confirmed\", \"booking_number\": \"BK-2026-991011\", \"customer_name\": \"ام معين\"}',NULL,NULL,'2026-12-20 02:42:03',NULL,NULL),(895,1,4,'route_composed_from_subroutes','route',16,NULL,'{\"code\":\"RT-000016\",\"subroute_ids\":[6],\"currency_id\":1}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-20 02:59:57',NULL,NULL),(896,1,4,'main_route_created','route',16,NULL,'{\"code\":\"RT-000016\",\"route_type\":\"normal\",\"status\":\"active\",\"subroute_ids\":[6]}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-20 02:59:57',NULL,NULL),(897,1,2,'route_composed_from_subroutes','route',17,NULL,'{\"code\":\"RT-000016\",\"subroute_ids\":[6],\"currency_id\":1}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-20 03:04:14',NULL,NULL),(898,1,2,'main_route_rebuilt','route',17,'{\"id\":16,\"company_id\":4,\"code\":\"RT-000016\",\"name_ar\":\"صنعاء - الدمام\",\"route_type\":\"normal\",\"journey_type\":\"direct\",\"status\":\"active\"}','{\"preserved_code\":\"RT-000016\",\"subroute_ids\":[6]}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-20 03:04:14',NULL,NULL),(899,1,2,'trip_created','trip',72,NULL,'{\"trip_number\":\"TR-20261220-017-006\",\"route_subroute_id\":6}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-20 03:05:05',NULL,NULL),(900,1,2,'trip_created','trip',73,NULL,'{\"trip_number\":\"TR-20261221-017-006\",\"route_subroute_id\":6}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-20 03:09:12',NULL,NULL),(901,1,NULL,'passenger_field_toggled','passenger_field',13,'{\"is_active\":0}','{\"is_active\":1}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-20 03:10:02',NULL,NULL),(902,1,NULL,'passenger_field_toggled','passenger_field',13,'{\"is_active\":1}','{\"is_active\":0}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-20 03:10:36',NULL,NULL),(903,54,2,'user_logged_in','user',54,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-20 03:11:04',NULL,NULL),(904,54,2,'bus_created','bus',6,NULL,'{\"bus_number\":\"848821\",\"seat_count\":52}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-20 03:14:12',NULL,NULL),(905,1,2,'trip_updated','trip',73,NULL,'{\"trip_number\":\"TR-20261221-017-006\",\"seat_count\":32,\"bus_type\":\"VIP\"}','','','2026-12-20 03:46:20',NULL,NULL),(906,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-20 03:55:45',NULL,NULL),(907,1,2,'trip_commission_updated','trip',70,NULL,'{\"agent_commission_type\":\"percentage\",\"agent_commission_value\":null}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-20 03:58:39',NULL,NULL),(908,1,2,'trip_commission_updated','trip',70,NULL,'{\"agent_commission_type\":\"percentage\",\"agent_commission_value\":null}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-20 04:00:28',NULL,NULL),(909,1,2,'trip_updated','trip',73,NULL,'{\"trip_number\":\"TR-20261221-017-006\",\"seat_count\":32,\"bus_type\":\"VIP\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-20 04:00:33',NULL,NULL),(910,1,2,'trip_commission_updated','trip',69,NULL,'{\"agent_commission_type\":\"percentage\",\"agent_commission_value\":null}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-20 04:00:42',NULL,NULL),(911,1,2,'trip_updated','trip',38,NULL,'{\"trip_number\":\"TR-000033\",\"seat_count\":40,\"bus_type\":\"VIP\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-20 04:00:44',NULL,NULL),(912,1,2,'trip_updated','trip',72,NULL,'{\"trip_number\":\"TR-20261220-017-006\",\"seat_count\":52,\"bus_type\":\"normal\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-20 04:00:46',NULL,NULL),(913,1,2,'trip_commission_updated','trip',68,NULL,'{\"agent_commission_type\":\"percentage\",\"agent_commission_value\":null}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-20 04:00:50',NULL,NULL),(914,1,2,'trip_updated','trip',37,NULL,'{\"trip_number\":\"TR-000032\",\"seat_count\":40,\"bus_type\":\"VIP\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-20 04:00:52',NULL,NULL),(915,1,2,'trip_updated','trip',65,NULL,'{\"trip_number\":\"TR-20261217-007-002\",\"seat_count\":52,\"bus_type\":\"normal\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-20 04:00:57',NULL,NULL),(916,1,2,'trip_updated','trip',36,NULL,'{\"trip_number\":\"TR-000031\",\"seat_count\":40,\"bus_type\":\"VIP\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-20 04:01:00',NULL,NULL),(917,1,2,'trip_commission_updated','trip',62,NULL,'{\"agent_commission_type\":\"fixed\",\"agent_commission_value\":10000}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-20 04:01:01',NULL,NULL),(918,1,4,'trip_updated','trip',63,NULL,'{\"trip_number\":\"TR-20261216-009-005\",\"seat_count\":52,\"bus_type\":\"normal\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-20 04:01:03',NULL,NULL),(919,1,4,'trip_updated','trip',64,NULL,'{\"trip_number\":\"TR-20261216-009-005-2\",\"seat_count\":52,\"bus_type\":\"normal\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-20 04:01:06',NULL,NULL),(920,1,2,'trip_updated','trip',61,NULL,'{\"trip_number\":\"TR-20261215-007-002\",\"seat_count\":52,\"bus_type\":\"normal\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-20 04:01:08',NULL,NULL),(921,1,2,'trip_commission_updated','trip',33,NULL,'{\"agent_commission_type\":\"percentage\",\"agent_commission_value\":null}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-20 04:01:10',NULL,NULL),(922,1,2,'trip_commission_updated','trip',59,NULL,'{\"agent_commission_type\":\"percentage\",\"agent_commission_value\":null}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-20 04:01:12',NULL,NULL),(923,1,2,'trip_updated','trip',60,NULL,'{\"trip_number\":\"TR-20261214-007-002-2\",\"seat_count\":32,\"bus_type\":\"VIP\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-20 04:01:14',NULL,NULL),(924,1,2,'trip_commission_updated','trip',58,NULL,'{\"agent_commission_type\":\"percentage\",\"agent_commission_value\":null}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-20 04:01:15',NULL,NULL),(925,1,2,'trip_updated','trip',9,NULL,'{\"trip_number\":\"TR-000005\",\"seat_count\":40,\"bus_type\":\"VIP\"}','::1','Mozilla/5.0 (Windows NT; Windows NT 10.0; en-US) WindowsPowerShell/5.1.26100.10147','2026-12-20 04:04:34',NULL,NULL),(926,1,2,'trip_commission_updated','trip',62,NULL,'{\"agent_commission_type\":\"percentage\",\"agent_commission_value\":null}','::1','Mozilla/5.0 (Windows NT; Windows NT 10.0; en-US) WindowsPowerShell/5.1.26100.10147','2026-12-20 04:11:06',NULL,NULL),(927,1,2,'trip_updated','trip',73,NULL,'{\"trip_number\":\"TR-20261221-017-006\",\"seat_count\":32,\"bus_type\":\"VIP\"}','::1','Mozilla/5.0 (Windows NT; Windows NT 10.0; en-US) WindowsPowerShell/5.1.26100.10147','2026-12-20 04:11:07',NULL,NULL),(928,1,1,'trip_commission_updated','trip',1,NULL,'{\"agent_commission_type\":\"percentage\",\"agent_commission_value\":null}','::1','Mozilla/5.0 (Windows NT; Windows NT 10.0; en-US) WindowsPowerShell/5.1.26100.10147','2026-12-20 04:11:08',NULL,NULL),(929,1,4,'company_currency_status_updated','company_currency',4,NULL,'{\"is_active\":1}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-20 04:11:47',NULL,NULL),(930,1,2,'trip_updated','trip',70,NULL,'{\"trip_number\":\"TR-000036\",\"seat_count\":32,\"bus_type\":\"VIP\"}','::1','Mozilla/5.0 (Windows NT; Windows NT 10.0; en-US) WindowsPowerShell/5.1.26100.10147','2026-12-20 04:14:48',NULL,NULL),(931,1,2,'trip_commission_updated','trip',62,NULL,'{\"agent_commission_type\":\"percentage\",\"agent_commission_value\":null}','::1','Mozilla/5.0 (Windows NT; Windows NT 10.0; en-US) WindowsPowerShell/5.1.26100.10147','2026-12-20 04:14:48',NULL,NULL),(932,1,2,'trip_updated','trip',71,NULL,'{\"trip_number\":\"TR-20261220-007-002\",\"seat_count\":52,\"bus_type\":\"normal\"}','::1','Mozilla/5.0 (Windows NT; Windows NT 10.0; en-US) WindowsPowerShell/5.1.26100.10147','2026-12-20 04:14:50',NULL,NULL),(933,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-21 22:09:09',NULL,NULL),(934,54,2,'user_logged_in','user',54,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-21 22:18:39',NULL,NULL),(935,54,2,'user_logged_in','user',54,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-21 22:38:46',NULL,NULL),(936,54,2,'trip_created','trip',74,NULL,'{\"trip_number\":\"TR-20261221-017-006-2\",\"route_subroute_id\":6,\"bus_id\":6,\"driver_id\":null}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-21 22:52:45',NULL,NULL),(937,54,2,'trip_created','trip',75,NULL,'{\"trip_number\":\"TR-20261222-017-006\",\"route_subroute_id\":6,\"bus_id\":6,\"driver_id\":null}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-21 22:59:37',NULL,NULL),(938,1,NULL,'site_settings_updated','site_settings',1,NULL,'{\"site_name_ar\":\"هيّا نسافر\",\"tagline_ar\":\"لا تلف.. قارن واحجز!\",\"footer_text_ar\":\"© 2026 هيّا نسافر\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-22 00:17:06',NULL,NULL),(939,1,NULL,'user_logged_in','user',1,NULL,NULL,'100.101.139.47','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Mobile Safari/537.36','2026-12-22 00:30:03',NULL,NULL),(940,1,NULL,'site_settings_updated','site_settings',1,NULL,'{\"site_name_ar\":\"هيّا نسافر\",\"tagline_ar\":\"لا تلف.. قارن واحجز!\",\"footer_text_ar\":\"© 2026 هيّا نسافر\"}','100.101.139.47','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Mobile Safari/537.36','2026-12-22 00:31:10',NULL,NULL),(941,1,NULL,'site_settings_updated','site_settings',1,NULL,'{\"site_name_ar\":\"هيّا نسافر\",\"tagline_ar\":\"لا تلف.. قارن واحجز!\",\"footer_text_ar\":\"© 2026 هيّا نسافر\"}','100.101.139.47','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Mobile Safari/537.36','2026-12-22 00:31:24',NULL,NULL),(942,1,NULL,'site_settings_updated','site_settings',1,NULL,'{\"site_name_ar\":\"هيّا نسافر\",\"tagline_ar\":\"لا تلف.. قارن واحجز!\",\"footer_text_ar\":\"© 2026 هيّا نسافر\"}','100.101.139.47','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Mobile Safari/537.36','2026-12-22 00:38:14',NULL,NULL),(943,1,NULL,'site_settings_updated','site_settings',1,NULL,'{\"site_name_ar\":\"هيّا نسافر\",\"tagline_ar\":\"لا تلف.. قارن واحجز!\",\"footer_text_ar\":\"© 2026 هيّا نسافر\"}','100.101.139.47','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Mobile Safari/537.36','2026-12-22 00:38:15',NULL,NULL),(944,1,NULL,'site_settings_updated','site_settings',1,NULL,'{\"site_name_ar\":\"هيّا نسافر\",\"tagline_ar\":\"لا تلف.. قارن واحجز!\",\"footer_text_ar\":\"© 2026 هيّا نسافر\"}','100.101.139.47','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Mobile Safari/537.36','2026-12-22 00:38:20',NULL,NULL),(945,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-25 00:23:59',NULL,NULL),(946,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-26 01:31:47',NULL,NULL),(947,54,2,'user_logged_in','user',54,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-26 01:43:42',NULL,NULL),(948,54,2,'user_logged_in','user',54,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-26 02:53:25',NULL,NULL),(949,54,2,'recurring_trips_created','trip_recurrence',NULL,NULL,'{\"recurrence_group\":\"RG-4E56E8F3C977\",\"count\":6,\"route_id\":17,\"route_subroute_id\":6,\"bus_id\":6}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-26 02:54:09',NULL,NULL),(950,54,2,'admin_user_updated','user',26,NULL,'{\"status\":\"active\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-26 02:58:14',NULL,NULL),(951,26,2,'user_logged_in','user',26,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-26 02:58:21',NULL,NULL),(952,54,2,'admin_user_created','user',56,NULL,'{\"role_code\":\"agent\",\"status\":\"active\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-26 03:00:37',NULL,NULL),(953,56,2,'user_logged_in','user',56,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-26 03:03:45',NULL,NULL),(954,54,2,'voucher_created','voucher',5,NULL,'{\"voucher_type\": \"receipt\", \"amount\": \"50000.00\", \"currency_id\": \"1\", \"exchange_rate\": \"1.00000000\"}',NULL,NULL,'2026-12-26 03:05:58',NULL,NULL),(955,56,2,'user_logged_out','user',56,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-26 03:08:10',NULL,NULL),(956,56,2,'user_logged_in','user',56,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-26 03:08:14',NULL,NULL),(962,1,NULL,'cms_page_updated','cms_page',1,'{\"slug\":\"home\",\"title_ar\":\"الرئيسية\",\"status\":\"published\"}','{\"slug\":\"home\",\"title_ar\":\"الرئيسية\",\"status\":\"published\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-26 03:28:45',NULL,NULL),(963,54,2,'user_logged_in','user',54,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-26 04:01:05',NULL,NULL),(964,1,NULL,'cms_page_status_changed','cms_page',7,NULL,'{\"status\":\"disabled\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-26 04:09:36',NULL,NULL),(965,1,NULL,'cms_page_status_changed','cms_page',6,NULL,'{\"status\":\"disabled\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-26 04:09:53',NULL,NULL),(966,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-27 22:24:11',NULL,NULL),(967,1,NULL,'design_draft_saved','design_theme',6,'[]','{\"color_primary\":\"#112233\",\"radius_card\":\"8px\"}','','','2026-12-27 22:46:42',NULL,NULL),(968,1,NULL,'design_published','design_theme',6,'[]','[]','','','2026-12-27 22:46:42',NULL,NULL),(969,1,NULL,'design_draft_saved','design_theme',7,'{\"color_primary\":\"#112233\",\"radius_card\":\"8px\"}','[]','','','2026-12-27 22:46:42',NULL,NULL),(970,1,NULL,'design_version_restored','design_theme',1,NULL,NULL,'','','2026-12-27 22:46:42',NULL,NULL),(971,1,NULL,'design_draft_saved','design_theme',8,'{\"color_primary\":\"#112233\",\"radius_card\":\"8px\"}','[]','','','2026-12-27 22:46:42',NULL,NULL),(972,1,NULL,'design_published','design_theme',8,'{\"color_primary\":\"#112233\",\"radius_card\":\"8px\"}','[]','','','2026-12-27 22:46:42',NULL,NULL),(973,1,NULL,'design_draft_saved','design_theme',9,'[]','{\"color_primary\":\"#112233\",\"radius_card\":\"8px\"}','','','2026-12-27 22:47:24',NULL,NULL),(974,1,NULL,'design_published','design_theme',9,'[]','{\"color_primary\":\"#112233\",\"radius_card\":\"8px\"}','','','2026-12-27 22:47:24',NULL,NULL),(975,1,NULL,'design_draft_saved','design_theme',10,'{\"color_primary\":\"#112233\",\"radius_card\":\"8px\"}','[]','','','2026-12-27 22:47:24',NULL,NULL),(976,1,NULL,'design_version_restored','design_theme',1,NULL,NULL,'','','2026-12-27 22:47:24',NULL,NULL),(977,1,NULL,'design_draft_saved','design_theme',11,'{\"color_primary\":\"#112233\",\"radius_card\":\"8px\"}','[]','','','2026-12-27 22:47:24',NULL,NULL),(978,1,NULL,'design_published','design_theme',11,'{\"color_primary\":\"#112233\",\"radius_card\":\"8px\"}','[]','','','2026-12-27 22:47:24',NULL,NULL),(979,54,2,'user_logged_in','user',54,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-27 22:50:40',NULL,NULL),(980,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-27 23:15:42',NULL,NULL),(981,29,NULL,'design_draft_saved','design_theme',12,'[]','{\"color_primary\":\"#c81e1e\",\"color_primary_hover\":\"#ff8800\"}','::1','curl/8.23.0','2026-12-27 23:22:21',NULL,NULL),(982,29,NULL,'design_published','design_theme',12,'[]','{\"color_primary\":\"#c81e1e\",\"color_primary_hover\":\"#ff8800\"}','::1','curl/8.23.0','2026-12-27 23:22:29',NULL,NULL),(983,29,NULL,'design_draft_saved','design_theme',13,'{\"color_primary\":\"#c81e1e\",\"color_primary_hover\":\"#ff8800\"}','[]','::1','curl/8.23.0','2026-12-27 23:22:41',NULL,NULL),(984,29,NULL,'design_version_restored','design_theme',11,NULL,NULL,'::1','curl/8.23.0','2026-12-27 23:22:41',NULL,NULL),(985,29,NULL,'design_published','design_theme',11,'{\"color_primary\":\"#c81e1e\",\"color_primary_hover\":\"#ff8800\"}','[]','::1','curl/8.23.0','2026-12-27 23:23:19',NULL,NULL),(986,54,2,'user_logged_out','user',54,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-27 23:34:46',NULL,NULL),(987,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-27 23:35:02',NULL,NULL),(988,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"الغزالي\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-27 23:38:11',NULL,NULL),(989,1,NULL,'otp_ertiqasoft_login','otp_provider',8,NULL,'{\"type\":2,\"authenticated\":true}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-27 23:38:28',NULL,NULL),(990,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-27 23:44:07',NULL,NULL),(991,54,2,'user_logged_in','user',54,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-27 23:48:56',NULL,NULL),(992,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-28 23:08:42',NULL,NULL),(993,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"الغزالي\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-28 23:10:32',NULL,NULL),(994,1,NULL,'otp_ertiqasoft_settings_saved','otp_provider',NULL,NULL,'{\"username\":\"الغزالي\",\"base_url\":\"https:\\/\\/wsm.ertiqasoft.net\\/api\\/\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-28 23:11:09',NULL,NULL),(995,1,NULL,'otp_ertiqasoft_login','otp_provider',8,NULL,'{\"type\":2,\"authenticated\":true}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-28 23:15:05',NULL,NULL),(996,NULL,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"registration\",\"channel\":\"whatsapp\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-28 23:41:18',NULL,NULL),(997,NULL,NULL,'otp_verified','otp_challenge',89,NULL,'{\"purpose\":\"registration\",\"channel\":\"whatsapp\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-28 23:41:32',NULL,NULL),(998,57,NULL,'customer_registered','user',57,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-28 23:41:32',NULL,NULL),(999,57,NULL,'user_logged_out','user',57,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-28 23:41:57',NULL,NULL),(1000,NULL,2,'data_correction_ticket_amount','ticket',20,'{\"amount\": 100000.00, \"booking_id\": 68}','{\"amount\": 50000.00, \"booking_id\": 68, \"reason\": \"FIN-TKT-02 redistribute booking total across tickets\"}',NULL,NULL,'2026-12-29 00:03:39',NULL,NULL),(1001,NULL,2,'data_correction_ticket_amount','ticket',21,'{\"amount\": 100000.00, \"booking_id\": 68}','{\"amount\": 50000.00, \"booking_id\": 68, \"reason\": \"FIN-TKT-02 redistribute booking total across tickets\"}',NULL,NULL,'2026-12-29 00:03:39',NULL,NULL),(1002,NULL,2,'data_correction_ticket_amount','ticket',22,'{\"amount\": 100000.00, \"booking_id\": 69}','{\"amount\": 50000.00, \"booking_id\": 69, \"reason\": \"FIN-TKT-02 redistribute booking total across tickets\"}',NULL,NULL,'2026-12-29 00:03:39',NULL,NULL),(1003,NULL,2,'data_correction_ticket_amount','ticket',23,'{\"amount\": 100000.00, \"booking_id\": 69}','{\"amount\": 50000.00, \"booking_id\": 69, \"reason\": \"FIN-TKT-02 redistribute booking total across tickets\"}',NULL,NULL,'2026-12-29 00:03:39',NULL,NULL),(1007,54,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"login\",\"channel\":\"email\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-29 00:04:48',NULL,NULL),(1008,54,NULL,'otp_verified','otp_challenge',90,NULL,'{\"purpose\":\"login\",\"channel\":\"email\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-29 00:05:36',NULL,NULL),(1009,54,2,'user_logged_in_otp','user',54,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-29 00:05:36',NULL,NULL),(1010,1,2,'admin_user_created','user',59,NULL,'{\"role_code\":\"company_admin\",\"status\":\"active\"}','','','2026-12-29 00:42:28',NULL,NULL),(1011,1,2,'admin_user_created','user',60,NULL,'{\"role_code\":\"agent\",\"status\":\"active\"}','','','2026-12-29 00:42:28',NULL,NULL),(1012,9,NULL,'phone_e164_backfill','user',9,'{\"phone\":\"737987541\",\"phone_e164\":null}','{\"phone_e164\":\"+967737987541\"}',NULL,NULL,'2026-12-29 01:00:41',NULL,NULL),(1013,13,NULL,'phone_e164_backfill','user',13,'{\"phone\":\"777000002\",\"phone_e164\":null}','{\"phone_e164\":\"+967777000002\"}',NULL,NULL,'2026-12-29 01:00:41',NULL,NULL),(1014,30,NULL,'phone_e164_backfill','user',30,'{\"phone\":\"770105204\",\"phone_e164\":null}','{\"phone_e164\":\"+967770105204\"}',NULL,NULL,'2026-12-29 01:00:41',NULL,NULL),(1015,33,NULL,'phone_e164_backfill','user',33,'{\"phone\":\"738155864\",\"phone_e164\":null}','{\"phone_e164\":\"+967738155864\"}',NULL,NULL,'2026-12-29 01:00:42',NULL,NULL),(1016,57,NULL,'phone_e164_backfill','user',57,'{\"phone\":\"+9660535924609\",\"phone_e164\":null}','{\"phone_e164\":\"+966535924609\"}',NULL,NULL,'2026-12-29 01:00:42',NULL,NULL),(1017,1,NULL,'user_logged_in','user',1,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-29 01:01:37',NULL,NULL),(1018,1,NULL,'admin_user_deleted','user',57,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-29 01:02:01',NULL,NULL),(1019,54,2,'user_logged_out','user',54,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-29 01:04:36',NULL,NULL),(1020,1,NULL,'google_auth_settings_updated','google_auth_settings',1,NULL,'{\"enabled\":1,\"show_web\":1,\"show_app\":1,\"client_secret_changed\":true}','','','2026-12-29 01:12:17',NULL,NULL),(1021,61,NULL,'customer_registered_google','user',61,NULL,'{\"provider\":\"google\"}','','','2026-12-29 01:12:17',NULL,NULL),(1022,1,NULL,'google_auth_tested','google_auth_settings',1,NULL,'{\"status\":\"ok\"}','','','2026-12-29 01:12:17',NULL,NULL),(1023,1,NULL,'google_auth_settings_updated','google_auth_settings',1,NULL,'{\"enabled\":1,\"show_web\":1,\"show_app\":1,\"client_secret_changed\":true}','','','2026-12-29 01:13:01',NULL,NULL),(1024,62,NULL,'customer_registered_google','user',62,NULL,'{\"provider\":\"google\"}','','','2026-12-29 01:13:01',NULL,NULL),(1025,1,NULL,'google_auth_tested','google_auth_settings',1,NULL,'{\"status\":\"ok\"}','','','2026-12-29 01:13:01',NULL,NULL),(1026,1,NULL,'google_auth_settings_updated','google_auth_settings',1,NULL,'{\"enabled\":1,\"show_web\":1,\"show_app\":1,\"client_secret_changed\":true}','','','2026-12-29 01:26:52',NULL,NULL),(1027,63,NULL,'customer_registered_google','user',63,NULL,'{\"provider\":\"google\"}','','','2026-12-29 01:26:52',NULL,NULL),(1028,1,NULL,'google_auth_tested','google_auth_settings',1,NULL,'{\"status\":\"ok\"}','','','2026-12-29 01:26:53',NULL,NULL),(1029,NULL,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"registration\",\"channel\":\"whatsapp\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-29 01:28:41',NULL,NULL),(1030,NULL,NULL,'otp_verified','otp_challenge',91,NULL,'{\"purpose\":\"registration\",\"channel\":\"whatsapp\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-29 01:28:52',NULL,NULL),(1031,64,NULL,'customer_registered','user',64,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-29 01:28:52',NULL,NULL),(1032,1,NULL,'google_auth_settings_updated','google_auth_settings',1,NULL,'{\"enabled\":1,\"show_web\":1,\"show_app\":1,\"client_secret_changed\":true}','','','2026-12-29 01:32:10',NULL,NULL),(1033,71,NULL,'customer_registered_google','user',71,NULL,'{\"provider\":\"google\"}','','','2026-12-29 01:32:10',NULL,NULL),(1034,1,NULL,'google_auth_tested','google_auth_settings',1,NULL,'{\"status\":\"ok\"}','','','2026-12-29 01:32:10',NULL,NULL),(1035,64,NULL,'user_logged_out','user',64,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-29 01:32:25',NULL,NULL),(1036,64,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"password_reset\",\"channel\":\"whatsapp\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-29 01:40:12',NULL,NULL),(1037,64,NULL,'otp_verified','otp_challenge',92,NULL,'{\"purpose\":\"password_reset\",\"channel\":\"whatsapp\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-29 01:40:29',NULL,NULL),(1038,76,NULL,'otp_verified','otp_challenge',93,NULL,'{\"purpose\":\"password_reset\",\"channel\":\"email\"}','','','2026-12-29 01:44:59',NULL,NULL),(1039,77,NULL,'otp_verified','otp_challenge',94,NULL,'{\"purpose\":\"password_reset\",\"channel\":\"email\"}','','','2026-12-29 01:45:24',NULL,NULL),(1040,79,NULL,'otp_verified','otp_challenge',96,NULL,'{\"purpose\":\"password_reset\",\"channel\":\"email\"}','','','2026-12-29 01:46:00',NULL,NULL),(1041,80,NULL,'otp_verified','otp_challenge',97,NULL,'{\"purpose\":\"password_reset\",\"channel\":\"email\"}','','','2026-12-29 01:46:10',NULL,NULL),(1042,81,NULL,'otp_verified','otp_challenge',98,NULL,'{\"purpose\":\"password_reset\",\"channel\":\"email\"}','','','2026-12-29 01:46:42',NULL,NULL),(1043,82,NULL,'otp_verified','otp_challenge',99,NULL,'{\"purpose\":\"password_reset\",\"channel\":\"email\"}','','','2026-12-29 01:46:58',NULL,NULL),(1044,83,NULL,'otp_verified','otp_challenge',100,NULL,'{\"purpose\":\"password_reset\",\"channel\":\"email\"}','','','2026-12-29 01:47:16',NULL,NULL),(1045,64,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"password_reset\",\"channel\":\"whatsapp\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-29 01:47:47',NULL,NULL),(1046,84,NULL,'otp_verified','otp_challenge',102,NULL,'{\"purpose\":\"password_reset\",\"channel\":\"email\"}','','','2026-12-29 01:47:55',NULL,NULL),(1047,64,NULL,'otp_verified','otp_challenge',101,NULL,'{\"purpose\":\"password_reset\",\"channel\":\"whatsapp\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-29 01:47:58',NULL,NULL),(1048,64,NULL,'otp_requested','otp_challenge',NULL,NULL,'{\"purpose\":\"login\",\"channel\":\"whatsapp\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-29 01:48:28',NULL,NULL),(1049,64,NULL,'otp_verified','otp_challenge',103,NULL,'{\"purpose\":\"login\",\"channel\":\"whatsapp\"}','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-29 01:48:39',NULL,NULL),(1050,64,NULL,'user_logged_in_otp','user',64,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-29 01:48:39',NULL,NULL),(1051,64,NULL,'user_logged_out','user',64,NULL,NULL,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-29 01:52:06',NULL,NULL);
/*!40000 ALTER TABLE `audit_logs` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `banks`
--

DROP TABLE IF EXISTS `banks`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `banks` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `name_ar` varchar(180) NOT NULL,
  `account_name_ar` varchar(180) NOT NULL,
  `account_number` varchar(128) NOT NULL,
  `iban` varchar(128) DEFAULT NULL,
  `branch_name_ar` varchar(180) DEFAULT NULL,
  `notes_ar` varchar(500) DEFAULT NULL,
  `currency_id` bigint(20) unsigned NOT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `idx_banks_active_name` (`is_active`,`name_ar`),
  KEY `fk_banks_currency` (`currency_id`),
  CONSTRAINT `fk_banks_currency` FOREIGN KEY (`currency_id`) REFERENCES `currencies` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `banks`
--

LOCK TABLES `banks` WRITE;
/*!40000 ALTER TABLE `banks` DISABLE KEYS */;
INSERT INTO `banks` VALUES (1,'الكريمي','الغزالي للسفريات والسياحة','75767864',NULL,'معبر',NULL,1,1,'2026-08-27 01:07:20','2026-08-27 01:07:20');
/*!40000 ALTER TABLE `banks` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `booking_passengers`
--

DROP TABLE IF EXISTS `booking_passengers`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `booking_passengers` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `booking_id` bigint(20) unsigned NOT NULL,
  `passenger_id` bigint(20) unsigned NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_booking_passenger` (`booking_id`,`passenger_id`),
  KEY `fk_booking_passengers_passenger` (`passenger_id`),
  CONSTRAINT `fk_booking_passengers_booking` FOREIGN KEY (`booking_id`) REFERENCES `bookings` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_booking_passengers_passenger` FOREIGN KEY (`passenger_id`) REFERENCES `passengers` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=59 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `booking_passengers`
--

LOCK TABLES `booking_passengers` WRITE;
/*!40000 ALTER TABLE `booking_passengers` DISABLE KEYS */;
INSERT INTO `booking_passengers` VALUES (4,5,4,'2026-08-26 22:18:09'),(5,31,5,'2026-08-26 23:11:51'),(6,35,6,'2026-08-27 01:14:39'),(7,36,7,'2026-08-27 01:14:39'),(8,38,8,'2026-08-27 01:15:23'),(9,39,9,'2026-08-27 01:15:23'),(10,40,10,'2026-08-27 01:15:23'),(11,41,11,'2026-08-27 01:15:59'),(12,42,12,'2026-08-27 01:15:59'),(13,43,13,'2026-08-27 01:15:59'),(24,61,24,'2026-08-27 15:04:43'),(25,62,25,'2026-08-27 18:32:29'),(26,63,26,'2026-09-05 05:31:40'),(27,64,27,'2026-09-06 07:44:17'),(28,65,28,'2026-12-07 01:00:28'),(31,68,31,'2026-12-11 18:49:16'),(32,68,32,'2026-12-11 18:49:16'),(33,69,33,'2026-12-11 19:10:16'),(34,69,34,'2026-12-11 19:10:16'),(35,70,35,'2026-12-13 05:14:52'),(47,82,47,'2026-12-14 08:50:32'),(48,83,48,'2026-12-14 11:40:25'),(49,84,49,'2026-12-14 23:09:09'),(52,100,54,'2026-12-18 23:39:15'),(55,103,57,'2026-12-19 01:32:22'),(56,104,58,'2026-12-19 02:15:40'),(58,106,60,'2026-12-20 02:42:03');
/*!40000 ALTER TABLE `booking_passengers` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_booking_passengers_before_insert` BEFORE INSERT ON `booking_passengers` FOR EACH ROW BEGIN
    DECLARE v_trip_id BIGINT DEFAULT NULL;
    DECLARE v_passport VARCHAR(64) DEFAULT NULL;
    DECLARE v_count INT DEFAULT 0;
    SELECT trip_id INTO v_trip_id FROM bookings WHERE id = NEW.booking_id;
    SELECT passport_number INTO v_passport FROM passengers WHERE id = NEW.passenger_id;
    IF v_trip_id IS NOT NULL AND v_passport IS NOT NULL AND v_passport <> '' THEN
        SELECT COUNT(*) INTO v_count
        FROM booking_passengers bp
        INNER JOIN passengers p ON p.id = bp.passenger_id
        INNER JOIN bookings b ON b.id = bp.booking_id
        WHERE b.trip_id = v_trip_id
          AND b.status IN ('pending','confirmed')
          AND p.passport_number = v_passport;
        IF v_count > 0 THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'DUPLICATE_PASSPORT|رقم الجواز مستخدم لمسافر آخر في هذه الرحلة.';
        END IF;
    END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `booking_request_logs`
--

DROP TABLE IF EXISTS `booking_request_logs`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `booking_request_logs` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `request_id` bigint(20) unsigned NOT NULL,
  `action` varchar(64) NOT NULL,
  `from_status` varchar(32) DEFAULT NULL,
  `to_status` varchar(32) DEFAULT NULL,
  `actor_user_id` bigint(20) unsigned DEFAULT NULL,
  `notes` varchar(500) DEFAULT NULL,
  `meta_json` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`meta_json`)),
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `idx_booking_request_logs_request` (`request_id`,`created_at`),
  KEY `fk_breqlog_actor` (`actor_user_id`),
  CONSTRAINT `fk_breqlog_actor` FOREIGN KEY (`actor_user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_breqlog_request` FOREIGN KEY (`request_id`) REFERENCES `booking_requests` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=15 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `booking_request_logs`
--

LOCK TABLES `booking_request_logs` WRITE;
/*!40000 ALTER TABLE `booking_request_logs` DISABLE KEYS */;
/*!40000 ALTER TABLE `booking_request_logs` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `booking_requests`
--

DROP TABLE IF EXISTS `booking_requests`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `booking_requests` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `request_number` varchar(32) NOT NULL,
  `booking_id` bigint(20) unsigned NOT NULL,
  `trip_id` bigint(20) unsigned DEFAULT NULL,
  `new_trip_id` bigint(20) unsigned DEFAULT NULL,
  `new_segment_id` bigint(20) unsigned DEFAULT NULL,
  `company_id` bigint(20) unsigned DEFAULT NULL,
  `agent_id` bigint(20) unsigned DEFAULT NULL,
  `requested_by_user_id` bigint(20) unsigned NOT NULL,
  `request_type` enum('cancel','modify','route_change','time_change','reschedule','refund','no_show') NOT NULL,
  `status` enum('new','under_review','approved','rejected','executed','cancelled') NOT NULL DEFAULT 'new',
  `current_summary` varchar(600) DEFAULT NULL,
  `requested_changes_json` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`requested_changes_json`)),
  `reason` varchar(500) DEFAULT NULL,
  `decision_reason` varchar(500) DEFAULT NULL,
  `ticket_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `penalty_rate` decimal(6,3) NOT NULL DEFAULT 0.000,
  `penalty_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `computed_penalty_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `approved_penalty_amount` decimal(14,2) DEFAULT NULL,
  `penalty_adjustment_reason` varchar(500) DEFAULT NULL,
  `refund_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `price_difference` decimal(14,2) NOT NULL DEFAULT 0.00,
  `extra_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `refundable_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `currency_id` bigint(20) unsigned DEFAULT NULL,
  `fee_snapshot_json` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`fee_snapshot_json`)),
  `refund_status` enum('none','pending','refunded') NOT NULL DEFAULT 'none',
  `handled_by_user_id` bigint(20) unsigned DEFAULT NULL,
  `handled_at` datetime DEFAULT NULL,
  `executed_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `penalty_adjusted_by_user_id` bigint(20) unsigned DEFAULT NULL,
  `penalty_adjusted_at` datetime DEFAULT NULL,
  `applied_tier_id` bigint(20) unsigned DEFAULT NULL,
  `applied_tier_label` varchar(191) DEFAULT NULL,
  `remaining_hours` decimal(8,2) DEFAULT NULL,
  `commission_due_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `no_show` tinyint(1) NOT NULL DEFAULT 0,
  PRIMARY KEY (`id`),
  UNIQUE KEY `request_number` (`request_number`),
  KEY `idx_booking_requests_company` (`company_id`,`status`,`created_at`),
  KEY `idx_booking_requests_agent` (`agent_id`,`created_at`),
  KEY `idx_booking_requests_booking` (`booking_id`),
  KEY `idx_booking_requests_type_status` (`request_type`,`status`),
  KEY `fk_breq_requester` (`requested_by_user_id`),
  KEY `fk_breq_handler` (`handled_by_user_id`),
  KEY `fk_breq_currency` (`currency_id`),
  KEY `idx_booking_requests_trip` (`trip_id`),
  KEY `idx_booking_requests_new_trip` (`new_trip_id`),
  KEY `idx_booking_requests_new_segment` (`new_segment_id`),
  CONSTRAINT `fk_breq_agent` FOREIGN KEY (`agent_id`) REFERENCES `agents` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_breq_booking` FOREIGN KEY (`booking_id`) REFERENCES `bookings` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_breq_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_breq_currency` FOREIGN KEY (`currency_id`) REFERENCES `currencies` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_breq_handler` FOREIGN KEY (`handled_by_user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_breq_new_segment` FOREIGN KEY (`new_segment_id`) REFERENCES `route_segments` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_breq_new_trip` FOREIGN KEY (`new_trip_id`) REFERENCES `trips` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_breq_requester` FOREIGN KEY (`requested_by_user_id`) REFERENCES `users` (`id`),
  CONSTRAINT `fk_breq_trip` FOREIGN KEY (`trip_id`) REFERENCES `trips` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=12 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `booking_requests`
--

LOCK TABLES `booking_requests` WRITE;
/*!40000 ALTER TABLE `booking_requests` DISABLE KEYS */;
/*!40000 ALTER TABLE `booking_requests` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `booking_seats`
--

DROP TABLE IF EXISTS `booking_seats`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `booking_seats` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `booking_id` bigint(20) unsigned NOT NULL,
  `booking_passenger_id` bigint(20) unsigned NOT NULL,
  `bus_seat_id` bigint(20) unsigned NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_booking_seat_passenger` (`booking_id`,`booking_passenger_id`),
  KEY `idx_booking_seats_conflict` (`bus_seat_id`,`booking_id`),
  KEY `fk_booking_seats_passenger` (`booking_passenger_id`),
  CONSTRAINT `fk_booking_seats_booking` FOREIGN KEY (`booking_id`) REFERENCES `bookings` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_booking_seats_bus_seat` FOREIGN KEY (`bus_seat_id`) REFERENCES `bus_seats` (`id`),
  CONSTRAINT `fk_booking_seats_passenger` FOREIGN KEY (`booking_passenger_id`) REFERENCES `booking_passengers` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=58 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `booking_seats`
--

LOCK TABLES `booking_seats` WRITE;
/*!40000 ALTER TABLE `booking_seats` DISABLE KEYS */;
INSERT INTO `booking_seats` VALUES (4,5,4,33,'2026-08-26 22:18:09'),(5,31,5,32,'2026-08-26 23:11:51'),(6,35,6,1,'2026-08-27 01:14:39'),(7,36,7,2,'2026-08-27 01:14:39'),(8,38,8,3,'2026-08-27 01:15:23'),(9,39,9,4,'2026-08-27 01:15:23'),(10,40,10,5,'2026-08-27 01:15:23'),(11,41,11,6,'2026-08-27 01:15:59'),(12,42,12,7,'2026-08-27 01:15:59'),(13,43,13,8,'2026-08-27 01:15:59'),(24,61,24,60,'2026-08-27 15:04:43'),(25,62,25,32,'2026-08-27 18:32:29'),(26,63,26,32,'2026-09-05 05:31:40'),(27,64,27,103,'2026-09-06 07:44:17'),(28,65,28,65,'2026-12-07 01:00:28'),(31,68,31,33,'2026-12-11 18:49:16'),(32,68,32,32,'2026-12-11 18:49:16'),(33,69,33,34,'2026-12-11 19:10:16'),(34,69,34,35,'2026-12-11 19:10:16'),(35,70,35,34,'2026-12-13 05:14:52'),(46,82,47,33,'2026-12-14 08:50:32'),(47,83,48,41,'2026-12-14 11:40:25'),(48,84,49,32,'2026-12-14 23:09:09'),(51,100,52,33,'2026-12-18 23:39:15'),(54,103,55,34,'2026-12-19 01:32:22'),(55,104,56,33,'2026-12-19 02:15:40'),(57,106,58,34,'2026-12-20 02:42:03');
/*!40000 ALTER TABLE `booking_seats` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `booking_segments`
--

DROP TABLE IF EXISTS `booking_segments`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `booking_segments` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `booking_id` bigint(20) unsigned NOT NULL,
  `route_segment_id` bigint(20) unsigned NOT NULL,
  `origin_stop_order` smallint(5) unsigned NOT NULL,
  `destination_stop_order` smallint(5) unsigned NOT NULL,
  `origin_name_ar` varchar(180) NOT NULL,
  `destination_name_ar` varchar(180) NOT NULL,
  `company_unit_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `unit_amount` decimal(14,2) NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_booking_segment` (`booking_id`,`route_segment_id`),
  KEY `idx_booking_segments_overlap` (`route_segment_id`,`origin_stop_order`,`destination_stop_order`),
  CONSTRAINT `fk_booking_segments_booking` FOREIGN KEY (`booking_id`) REFERENCES `bookings` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_booking_segments_route_segment` FOREIGN KEY (`route_segment_id`) REFERENCES `route_segments` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=104 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `booking_segments`
--

LOCK TABLES `booking_segments` WRITE;
/*!40000 ALTER TABLE `booking_segments` DISABLE KEYS */;
INSERT INTO `booking_segments` VALUES (5,5,3,2,3,'محطة معبر','محطة جده',40000.00,50000.00,'2026-08-26 22:18:09'),(31,31,2,1,3,'محطة صنعاء المركزية','محطة جده',40000.00,60000.00,'2026-08-26 23:11:51'),(35,35,1,1,2,'محطة صنعاء المركزية','محطة تعز الرئيسية',15000.00,20000.00,'2026-08-27 01:14:39'),(36,36,1,1,2,'محطة صنعاء المركزية','محطة تعز الرئيسية',15000.00,20000.00,'2026-08-27 01:14:39'),(38,38,1,1,2,'محطة صنعاء المركزية','محطة تعز الرئيسية',15000.00,20000.00,'2026-08-27 01:15:23'),(39,39,1,1,2,'محطة صنعاء المركزية','محطة تعز الرئيسية',15000.00,20000.00,'2026-08-27 01:15:23'),(40,40,1,1,2,'محطة صنعاء المركزية','محطة تعز الرئيسية',15000.00,20000.00,'2026-08-27 01:15:23'),(41,41,1,1,2,'محطة صنعاء المركزية','محطة تعز الرئيسية',15000.00,20000.00,'2026-08-27 01:15:59'),(42,42,1,1,2,'محطة صنعاء المركزية','محطة تعز الرئيسية',15000.00,20000.00,'2026-08-27 01:15:59'),(43,43,1,1,2,'محطة صنعاء المركزية','محطة تعز الرئيسية',15000.00,20000.00,'2026-08-27 01:15:59'),(61,61,2,1,3,'محطة صنعاء المركزية','محطة جده',40000.00,50000.00,'2026-08-27 15:04:43'),(62,62,2,1,3,'محطة صنعاء المركزية','محطة جده',40000.00,50000.00,'2026-08-27 18:32:29'),(63,63,2,1,3,'محطة صنعاء المركزية','محطة جده',40000.00,50000.00,'2026-09-05 05:31:40'),(64,64,4,1,2,'محطة الرياض','محطة ذمار',150.00,250.00,'2026-09-06 07:44:17'),(65,65,2,1,3,'محطة صنعاء المركزية','محطة جده',40000.00,50000.00,'2026-12-07 01:00:28'),(68,68,2,1,3,'محطة صنعاء المركزية','محطة جده',40000.00,50000.00,'2026-12-11 18:49:16'),(69,69,2,1,3,'محطة صنعاء المركزية','محطة جده',40000.00,50000.00,'2026-12-11 19:10:16'),(70,70,2,1,3,'محطة صنعاء المركزية','محطة جده',40000.00,50000.00,'2026-12-13 05:14:52'),(81,82,2,1,3,'محطة صنعاء المركزية','محطة جده',40000.00,60000.00,'2026-12-14 08:50:32'),(82,83,2,1,3,'محطة صنعاء المركزية','محطة جده',40000.00,60000.00,'2026-12-14 11:40:25'),(83,84,2,1,3,'محطة صنعاء المركزية','محطة جده',40000.00,60000.00,'2026-12-14 23:09:09'),(97,100,2,1,3,'محطة صنعاء المركزية','محطة جده',40000.00,50000.00,'2026-12-18 23:39:15'),(100,103,2,1,3,'محطة صنعاء المركزية','محطة جده',40000.00,50000.00,'2026-12-19 01:32:22'),(101,104,2,1,3,'محطة صنعاء المركزية','محطة جده',40000.00,50000.00,'2026-12-19 02:15:40'),(103,106,2,1,3,'محطة صنعاء المركزية','محطة جده',40000.00,50000.00,'2026-12-20 02:42:03');
/*!40000 ALTER TABLE `booking_segments` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `bookings`
--

DROP TABLE IF EXISTS `bookings`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `bookings` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `booking_number` varchar(32) NOT NULL,
  `company_id` bigint(20) unsigned NOT NULL,
  `trip_id` bigint(20) unsigned NOT NULL,
  `customer_id` bigint(20) unsigned DEFAULT NULL,
  `agent_id` bigint(20) unsigned DEFAULT NULL,
  `created_by_user_id` bigint(20) unsigned NOT NULL,
  `source` enum('website','admin','agent','android','iphone','api') NOT NULL DEFAULT 'website',
  `currency_id` bigint(20) unsigned NOT NULL,
  `subtotal_amount` decimal(14,2) NOT NULL,
  `discount_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `commission_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `commission_original_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `agent_commission_type` enum('percentage','fixed') DEFAULT NULL,
  `agent_commission_rate` decimal(12,4) NOT NULL DEFAULT 0.0000,
  `company_cost_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `company_payable_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `platform_commission_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `total_amount` decimal(14,2) NOT NULL,
  `tax_amount` decimal(14,2) DEFAULT NULL,
  `tax_rate` decimal(9,4) DEFAULT NULL,
  `tax_snapshot_json` longtext DEFAULT NULL,
  `exchange_rate_used` decimal(18,8) DEFAULT NULL,
  `base_amount` decimal(18,2) DEFAULT NULL,
  `status` enum('pending','confirmed','cancelled','rejected','completed','expired','deleted') NOT NULL DEFAULT 'pending',
  `payment_status` enum('unpaid','pending','paid','refunded') NOT NULL DEFAULT 'unpaid',
  `held_until` datetime NOT NULL,
  `confirmed_at` datetime DEFAULT NULL,
  `rejected_at` datetime DEFAULT NULL,
  `cancelled_at` datetime DEFAULT NULL,
  `cancellation_reason` varchar(500) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `deleted_at` datetime DEFAULT NULL,
  `deleted_by_user_id` bigint(20) unsigned DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `booking_number` (`booking_number`),
  KEY `idx_bookings_company_status` (`company_id`,`status`,`created_at`),
  KEY `idx_bookings_customer` (`customer_id`,`created_at`),
  KEY `idx_bookings_agent` (`agent_id`,`created_at`),
  KEY `idx_bookings_trip_status` (`trip_id`,`status`,`held_until`),
  KEY `fk_bookings_creator` (`created_by_user_id`),
  KEY `fk_bookings_currency` (`currency_id`),
  KEY `idx_bookings_deleted` (`deleted_at`),
  CONSTRAINT `fk_bookings_agent` FOREIGN KEY (`agent_id`) REFERENCES `agents` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_bookings_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`),
  CONSTRAINT `fk_bookings_creator` FOREIGN KEY (`created_by_user_id`) REFERENCES `users` (`id`),
  CONSTRAINT `fk_bookings_currency` FOREIGN KEY (`currency_id`) REFERENCES `currencies` (`id`),
  CONSTRAINT `fk_bookings_customer` FOREIGN KEY (`customer_id`) REFERENCES `customers` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_bookings_trip` FOREIGN KEY (`trip_id`) REFERENCES `trips` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=107 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `bookings`
--

LOCK TABLES `bookings` WRITE;
/*!40000 ALTER TABLE `bookings` DISABLE KEYS */;
INSERT INTO `bookings` VALUES (5,'BK-2026-860382',2,3,6,NULL,9,'website',1,50000.00,0.00,0.00,0.00,NULL,0.0000,40000.00,40000.00,10000.00,50000.00,NULL,NULL,NULL,1.00000000,50000.00,'confirmed','pending','2026-08-27 01:48:09','2026-08-26 22:20:53',NULL,NULL,NULL,'2026-08-26 22:18:09','2026-12-20 01:52:48',NULL,NULL),(31,'BK-2026-761472',2,3,8,NULL,11,'website',1,60000.00,0.00,0.00,0.00,NULL,0.0000,40000.00,40000.00,20000.00,60000.00,NULL,NULL,NULL,1.00000000,60000.00,'confirmed','pending','2026-08-27 02:41:51','2026-08-26 23:12:33',NULL,NULL,NULL,'2026-08-26 23:11:51','2026-12-20 01:52:48',NULL,NULL),(35,'BK-2026-754122',1,1,NULL,NULL,1,'admin',1,20000.00,0.00,0.00,0.00,NULL,0.0000,15000.00,15000.00,5000.00,20000.00,NULL,NULL,NULL,1.00000000,20000.00,'confirmed','paid','2026-08-27 04:44:39','2026-08-27 01:14:39',NULL,NULL,NULL,'2026-08-27 01:14:39','2026-12-20 01:52:48',NULL,NULL),(36,'BK-2026-257818',1,1,NULL,NULL,1,'admin',1,20000.00,0.00,0.00,0.00,NULL,0.0000,15000.00,15000.00,5000.00,20000.00,NULL,NULL,NULL,1.00000000,20000.00,'confirmed','paid','2026-08-27 04:44:39','2026-08-27 01:14:39',NULL,NULL,NULL,'2026-08-27 01:14:39','2026-12-20 01:52:48',NULL,NULL),(38,'BK-2026-112062',1,1,NULL,NULL,1,'admin',1,20000.00,0.00,0.00,0.00,NULL,0.0000,15000.00,15000.00,5000.00,20000.00,NULL,NULL,NULL,1.00000000,20000.00,'confirmed','paid','2026-08-27 04:45:23','2026-08-27 01:15:23',NULL,NULL,NULL,'2026-08-27 01:15:23','2026-12-20 01:52:48',NULL,NULL),(39,'BK-2026-091397',1,1,NULL,NULL,1,'admin',1,20000.00,0.00,0.00,0.00,NULL,0.0000,15000.00,15000.00,5000.00,20000.00,NULL,NULL,NULL,1.00000000,20000.00,'confirmed','paid','2026-08-27 04:45:23','2026-08-27 01:15:23',NULL,NULL,NULL,'2026-08-27 01:15:23','2026-12-20 01:52:48',NULL,NULL),(40,'BK-2026-677629',1,1,NULL,3,12,'agent',1,20000.00,0.00,0.00,0.00,'percentage',0.0000,15000.00,15000.00,5000.00,20000.00,NULL,NULL,NULL,1.00000000,20000.00,'confirmed','paid','2026-08-27 04:45:23','2026-08-27 01:15:23',NULL,NULL,NULL,'2026-08-27 01:15:23','2026-12-20 01:52:48',NULL,NULL),(41,'BK-2026-757733',1,1,NULL,NULL,1,'admin',1,20000.00,0.00,0.00,0.00,NULL,0.0000,15000.00,15000.00,5000.00,20000.00,NULL,NULL,NULL,1.00000000,20000.00,'confirmed','paid','2026-08-27 04:45:59','2026-08-27 01:15:59',NULL,NULL,NULL,'2026-08-27 01:15:59','2026-12-20 01:52:48',NULL,NULL),(42,'BK-2026-395192',1,1,NULL,NULL,1,'admin',1,20000.00,0.00,0.00,0.00,NULL,0.0000,15000.00,15000.00,5000.00,20000.00,NULL,NULL,NULL,1.00000000,20000.00,'confirmed','paid','2026-08-27 04:45:59','2026-08-27 01:15:59',NULL,NULL,NULL,'2026-08-27 01:15:59','2026-12-20 01:52:48',NULL,NULL),(43,'BK-2026-364073',1,1,NULL,3,12,'agent',1,20000.00,0.00,0.00,0.00,'percentage',0.0000,15000.00,15000.00,5000.00,20000.00,NULL,NULL,NULL,1.00000000,20000.00,'confirmed','paid','2026-08-27 04:45:59','2026-08-27 01:15:59',NULL,NULL,NULL,'2026-08-27 01:15:59','2026-12-20 01:52:48',NULL,NULL),(61,'BK-2026-147267',2,7,NULL,NULL,1,'admin',1,50000.00,0.00,0.00,0.00,NULL,0.0000,40000.00,40000.00,10000.00,50000.00,NULL,NULL,NULL,1.00000000,50000.00,'expired','unpaid','2026-08-28 01:34:42',NULL,NULL,'2026-08-29 19:05:15','انتهت مهلة تأكيد الحجز وتم تحرير المقاعد.','2026-08-27 15:04:43','2026-12-20 01:52:48',NULL,NULL),(62,'BK-2026-321289',2,7,9,NULL,13,'website',1,50000.00,0.00,0.00,0.00,NULL,0.0000,40000.00,40000.00,10000.00,50000.00,0.00,NULL,'{\"enabled\":0,\"tax_rate\":null,\"tax_label_ar\":null,\"subtotal\":\"50000.00\",\"tax_amount\":\"0.00\",\"total\":\"50000.00\"}',1.00000000,50000.00,'expired','unpaid','2026-08-28 05:02:29',NULL,NULL,'2026-08-29 19:05:15','انتهت مهلة تأكيد الحجز وتم تحرير المقاعد.','2026-08-27 18:32:29','2026-12-20 01:52:48',NULL,NULL),(63,'BK-2026-062371',2,10,NULL,NULL,1,'admin',1,50000.00,0.00,0.00,0.00,NULL,0.0000,40000.00,40000.00,10000.00,50000.00,0.00,NULL,'{\"enabled\":0,\"tax_rate\":null,\"tax_label_ar\":null,\"subtotal\":\"50000.00\",\"tax_amount\":\"0.00\",\"total\":\"50000.00\"}',1.00000000,50000.00,'confirmed','pending','2026-09-05 16:01:40','2026-09-05 05:32:15',NULL,NULL,NULL,'2026-09-05 05:31:40','2026-12-20 01:52:48',NULL,NULL),(64,'BK-2026-984916',4,18,10,NULL,14,'website',3,250.00,0.00,0.00,0.00,NULL,0.0000,150.00,150.00,100.00,250.00,0.00,NULL,'{\"enabled\":0,\"tax_rate\":null,\"tax_label_ar\":null,\"subtotal\":\"250.00\",\"tax_amount\":\"0.00\",\"total\":\"250.00\"}',1.00000000,250.00,'confirmed','pending','2026-09-06 18:14:17','2026-09-06 07:45:30',NULL,NULL,NULL,'2026-09-06 07:44:17','2026-12-20 01:52:48',NULL,NULL),(65,'BK-2026-518694',2,33,NULL,NULL,1,'admin',1,50000.00,0.00,0.00,0.00,NULL,0.0000,40000.00,40000.00,10000.00,50000.00,0.00,NULL,'{\"enabled\":0,\"tax_rate\":null,\"tax_label_ar\":null,\"subtotal\":\"50000.00\",\"tax_amount\":\"0.00\",\"total\":\"50000.00\"}',1.00000000,50000.00,'confirmed','pending','2026-12-07 01:30:28','2026-12-07 01:02:45',NULL,NULL,NULL,'2026-12-07 01:00:28','2026-12-20 01:52:48',NULL,NULL),(68,'BK-2026-626678',2,31,NULL,NULL,1,'admin',1,100000.00,0.00,0.00,0.00,NULL,0.0000,80000.00,80000.00,20000.00,100000.00,0.00,NULL,'{\"enabled\":0,\"tax_rate\":null,\"tax_label_ar\":null,\"subtotal\":\"100000.00\",\"tax_amount\":\"0.00\",\"total\":\"100000.00\"}',1.00000000,100000.00,'confirmed','pending','2026-12-11 19:19:16','2026-12-11 18:50:07',NULL,NULL,NULL,'2026-12-11 18:49:16','2026-12-20 01:52:48',NULL,NULL),(69,'BK-2026-080218',2,31,NULL,NULL,1,'admin',1,100000.00,0.00,0.00,0.00,NULL,0.0000,80000.00,80000.00,20000.00,100000.00,0.00,NULL,'{\"enabled\":0,\"tax_rate\":null,\"tax_label_ar\":null,\"subtotal\":\"100000.00\",\"tax_amount\":\"0.00\",\"total\":\"100000.00\"}',1.00000000,100000.00,'confirmed','pending','2026-12-11 19:40:16','2026-12-11 19:13:53',NULL,NULL,NULL,'2026-12-11 19:10:16','2026-12-20 01:52:48',NULL,NULL),(70,'BK-2026-991005',2,58,NULL,NULL,1,'admin',1,50000.00,0.00,0.00,0.00,NULL,0.0000,40000.00,40000.00,10000.00,50000.00,0.00,NULL,'{\"enabled\":0,\"tax_rate\":null,\"tax_label_ar\":null,\"subtotal\":\"50000.00\",\"tax_amount\":\"0.00\",\"total\":\"50000.00\"}',1.00000000,50000.00,'confirmed','pending','2026-12-13 05:44:52','2026-12-13 05:16:11',NULL,NULL,NULL,'2026-12-13 05:14:52','2026-12-20 01:52:48',NULL,NULL),(82,'BK-2026-982421',2,62,NULL,5,26,'agent',1,60000.00,0.00,10000.00,10000.00,'fixed',10000.0000,40000.00,40000.00,10000.00,60000.00,0.00,NULL,'{\"enabled\":0,\"tax_rate\":null,\"tax_label_ar\":null,\"subtotal\":\"60000.00\",\"tax_amount\":\"0.00\",\"total\":\"60000.00\"}',1.00000000,60000.00,'confirmed','paid','2026-12-14 09:20:32','2026-12-14 08:50:32',NULL,NULL,NULL,'2026-12-14 08:50:32','2026-12-26 01:19:02',NULL,NULL),(83,'BK-2026-225293',2,59,18,NULL,31,'website',1,60000.00,0.00,0.00,0.00,NULL,0.0000,40000.00,40000.00,20000.00,60000.00,0.00,NULL,'{\"enabled\":0,\"tax_rate\":null,\"tax_label_ar\":null,\"subtotal\":\"60000.00\",\"tax_amount\":\"0.00\",\"total\":\"60000.00\"}',1.00000000,60000.00,'expired','unpaid','2026-12-14 12:10:25',NULL,NULL,'2026-12-14 12:11:45','انتهت مهلة تأكيد الحجز وتم تحرير المقاعد.','2026-12-14 11:40:25','2026-12-20 01:52:48',NULL,NULL),(84,'BK-2026-685172',2,62,20,NULL,33,'website',1,60000.00,0.00,0.00,0.00,NULL,0.0000,40000.00,40000.00,20000.00,60000.00,0.00,NULL,'{\"enabled\":0,\"tax_rate\":null,\"tax_label_ar\":null,\"subtotal\":\"60000.00\",\"tax_amount\":\"0.00\",\"total\":\"60000.00\"}',1.00000000,60000.00,'confirmed','pending','2026-12-14 23:39:09','2026-12-14 23:09:30',NULL,NULL,NULL,'2026-12-14 23:09:09','2026-12-20 01:52:48',NULL,NULL),(100,'BK-2026-991008',2,70,32,NULL,53,'website',1,50000.00,0.00,0.00,0.00,NULL,0.0000,40000.00,40000.00,10000.00,50000.00,0.00,NULL,'{\"enabled\": 0, \"tax_rate\": null, \"tax_label_ar\": null, \"subtotal\": \"50000.00\", \"tax_amount\": \"0.00\", \"total\": \"50000.00\"}',1.00000000,50000.00,'expired','unpaid','2026-12-19 00:09:15',NULL,NULL,'2026-12-19 00:09:19','انتهت مهلة تأكيد الحجز وتم تحرير المقاعد.','2026-12-18 23:39:15','2026-12-20 01:52:48',NULL,NULL),(103,'BK-2026-991009',2,68,31,NULL,52,'website',1,50000.00,0.00,0.00,0.00,NULL,0.0000,40000.00,40000.00,10000.00,50000.00,0.00,NULL,'{\"enabled\": 0, \"tax_rate\": null, \"tax_label_ar\": null, \"subtotal\": \"50000.00\", \"tax_amount\": \"0.00\", \"total\": \"50000.00\"}',1.00000000,50000.00,'expired','unpaid','2026-12-19 02:02:22',NULL,NULL,'2026-12-19 02:10:39','انتهت مهلة تأكيد الحجز وتم تحرير المقاعد.','2026-12-19 01:32:22','2026-12-20 01:52:48',NULL,NULL),(104,'BK-2026-991010',2,68,31,NULL,52,'website',1,50000.00,0.00,0.00,0.00,NULL,0.0000,40000.00,40000.00,10000.00,50000.00,0.00,NULL,'{\"enabled\": 0, \"tax_rate\": null, \"tax_label_ar\": null, \"subtotal\": \"50000.00\", \"tax_amount\": \"0.00\", \"total\": \"50000.00\"}',1.00000000,50000.00,'confirmed','pending','2026-12-19 02:45:40','2026-12-19 02:16:04',NULL,NULL,NULL,'2026-12-19 02:15:40','2026-12-20 01:52:48',NULL,NULL),(106,'BK-2026-991011',2,69,NULL,5,26,'agent',1,50000.00,0.00,5.00,5.00,'fixed',5.0000,40000.00,40000.00,9995.00,50000.00,0.00,NULL,'{\"enabled\": 0, \"tax_rate\": null, \"tax_label_ar\": null, \"subtotal\": \"50000.00\", \"tax_amount\": \"0.00\", \"total\": \"50000.00\"}',1.00000000,50000.00,'confirmed','paid','2026-12-20 03:12:03','2026-12-20 02:42:03',NULL,NULL,NULL,'2026-12-20 02:42:03','2026-12-26 01:19:02',NULL,NULL);
/*!40000 ALTER TABLE `bookings` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_bookings_fx_snapshot` BEFORE INSERT ON `bookings`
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
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_bookings_before_update` BEFORE UPDATE ON `bookings` FOR EACH ROW BEGIN
    IF NEW.status <> OLD.status THEN
        IF NEW.status = 'confirmed' AND NEW.confirmed_at IS NULL THEN
            SET NEW.confirmed_at = NOW();
        END IF;
        IF NEW.status IN ('cancelled','expired') AND NEW.cancelled_at IS NULL THEN
            SET NEW.cancelled_at = NOW();
        END IF;
        IF NEW.status = 'rejected' AND NEW.rejected_at IS NULL THEN
            SET NEW.rejected_at = NOW();
        END IF;
    END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `bus_layout_elements`
--

DROP TABLE IF EXISTS `bus_layout_elements`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `bus_layout_elements` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `bus_id` bigint(20) unsigned NOT NULL,
  `element_type` varchar(32) NOT NULL,
  `label_ar` varchar(160) DEFAULT NULL,
  `x_position` smallint(6) NOT NULL DEFAULT 0,
  `y_position` smallint(6) NOT NULL DEFAULT 0,
  `width_units` smallint(5) unsigned NOT NULL DEFAULT 2,
  `height_units` smallint(5) unsigned NOT NULL DEFAULT 1,
  `rotation` smallint(6) NOT NULL DEFAULT 0,
  `floor_no` tinyint(3) unsigned NOT NULL DEFAULT 1,
  `metadata_json` longtext DEFAULT NULL,
  `sort_order` int(11) NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `idx_bus_layout_elements_bus` (`bus_id`,`sort_order`,`id`),
  CONSTRAINT `fk_bus_layout_elements_bus` FOREIGN KEY (`bus_id`) REFERENCES `buses` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `bus_layout_elements`
--

LOCK TABLES `bus_layout_elements` WRITE;
/*!40000 ALTER TABLE `bus_layout_elements` DISABLE KEYS */;
INSERT INTO `bus_layout_elements` VALUES (1,1,'driver','السائق',5,0,2,1,0,1,NULL,0,'2026-12-04 19:47:21','2026-12-04 19:47:21'),(2,1,'door','الباب',0,1,2,1,0,1,NULL,1,'2026-12-04 19:47:21','2026-12-04 19:47:21');
/*!40000 ALTER TABLE `bus_layout_elements` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `bus_seats`
--

DROP TABLE IF EXISTS `bus_seats`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `bus_seats` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `bus_id` bigint(20) unsigned NOT NULL,
  `seat_code` varchar(16) NOT NULL,
  `seat_row` smallint(5) unsigned NOT NULL,
  `column_code` varchar(8) NOT NULL,
  `x_position` smallint(6) NOT NULL DEFAULT 0,
  `y_position` smallint(6) NOT NULL DEFAULT 0,
  `rotation` smallint(6) NOT NULL DEFAULT 0,
  `side_code` varchar(16) DEFAULT NULL,
  `floor_no` tinyint(3) unsigned NOT NULL DEFAULT 1,
  `seat_type` enum('regular','vip','female_only','disabled') NOT NULL DEFAULT 'regular',
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_bus_seat_code` (`bus_id`,`seat_code`),
  CONSTRAINT `fk_bus_seats_bus` FOREIGN KEY (`bus_id`) REFERENCES `buses` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=338 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `bus_seats`
--

LOCK TABLES `bus_seats` WRITE;
/*!40000 ALTER TABLE `bus_seats` DISABLE KEYS */;
INSERT INTO `bus_seats` VALUES (1,1,'A1',1,'A',0,0,0,NULL,1,'regular',1,'2026-08-26 19:36:29'),(2,1,'B1',1,'B',2,0,0,NULL,1,'regular',1,'2026-08-26 19:36:29'),(3,1,'C1',1,'C',8,0,0,NULL,1,'regular',1,'2026-08-26 19:36:29'),(4,1,'D1',1,'D',10,0,0,NULL,1,'regular',1,'2026-08-26 19:36:29'),(5,1,'A2',2,'A',0,1,0,NULL,1,'regular',1,'2026-08-26 19:36:29'),(6,1,'B2',2,'B',2,1,0,NULL,1,'regular',1,'2026-08-26 19:36:29'),(7,1,'C2',2,'C',8,1,0,NULL,1,'regular',1,'2026-08-26 19:36:29'),(8,1,'D2',2,'D',10,1,0,NULL,1,'regular',1,'2026-08-26 19:36:29'),(9,1,'A3',3,'A',0,2,0,NULL,1,'regular',1,'2026-08-26 19:36:29'),(10,1,'B3',3,'B',2,2,0,NULL,1,'regular',1,'2026-08-26 19:36:29'),(11,1,'C3',3,'C',8,2,0,NULL,1,'regular',1,'2026-08-26 19:36:29'),(12,1,'D3',3,'D',10,2,0,NULL,1,'regular',1,'2026-08-26 19:36:29'),(13,1,'A4',4,'A',0,3,0,NULL,1,'regular',1,'2026-08-26 19:36:29'),(14,1,'B4',4,'B',2,3,0,NULL,1,'regular',1,'2026-08-26 19:36:29'),(15,1,'C4',4,'C',8,3,0,NULL,1,'regular',1,'2026-08-26 19:36:29'),(16,1,'D4',4,'D',10,3,0,NULL,1,'regular',1,'2026-08-26 19:36:29'),(17,1,'A5',5,'A',0,4,0,NULL,1,'regular',1,'2026-08-26 19:36:29'),(18,1,'B5',5,'B',2,4,0,NULL,1,'regular',1,'2026-08-26 19:36:29'),(19,1,'C5',5,'C',8,4,0,NULL,1,'regular',1,'2026-08-26 19:36:29'),(20,1,'D5',5,'D',10,4,0,NULL,1,'regular',1,'2026-08-26 19:36:29'),(32,2,'V001',1,'A',0,0,0,NULL,1,'regular',1,'2026-08-26 22:04:31'),(33,2,'V002',1,'B',2,0,0,NULL,1,'regular',1,'2026-08-26 22:04:31'),(34,2,'V003',1,'C',8,0,0,NULL,1,'regular',1,'2026-08-26 22:04:31'),(35,2,'V004',1,'D',10,0,0,NULL,1,'regular',1,'2026-08-26 22:04:31'),(36,2,'V005',2,'A',0,1,0,NULL,1,'regular',1,'2026-08-26 22:04:31'),(37,2,'V006',2,'B',2,1,0,NULL,1,'regular',1,'2026-08-26 22:04:31'),(38,2,'V007',2,'C',8,1,0,NULL,1,'regular',1,'2026-08-26 22:04:31'),(39,2,'V008',2,'D',10,1,0,NULL,1,'regular',1,'2026-08-26 22:04:31'),(40,2,'V009',3,'A',0,2,0,NULL,1,'regular',1,'2026-08-26 22:04:31'),(41,2,'V010',3,'B',2,2,0,NULL,1,'regular',1,'2026-08-26 22:04:31'),(42,2,'V011',3,'C',8,2,0,NULL,1,'regular',1,'2026-08-26 22:04:31'),(43,2,'V012',3,'D',10,2,0,NULL,1,'regular',1,'2026-08-26 22:04:31'),(44,2,'V013',4,'A',0,3,0,NULL,1,'regular',1,'2026-08-26 22:04:31'),(45,2,'V014',4,'B',2,3,0,NULL,1,'regular',1,'2026-08-26 22:04:31'),(46,2,'V015',4,'C',8,3,0,NULL,1,'regular',1,'2026-08-26 22:04:31'),(47,2,'V016',4,'D',10,3,0,NULL,1,'regular',1,'2026-08-26 22:04:31'),(48,2,'V017',5,'A',0,4,0,NULL,1,'regular',1,'2026-08-26 22:04:31'),(49,2,'V018',5,'B',2,4,0,NULL,1,'regular',1,'2026-08-26 22:04:31'),(50,2,'V019',5,'C',8,4,0,NULL,1,'regular',1,'2026-08-26 22:04:31'),(51,2,'V020',5,'D',10,4,0,NULL,1,'regular',1,'2026-08-26 22:04:31'),(52,2,'V021',6,'A',0,5,0,NULL,1,'regular',1,'2026-08-26 22:04:31'),(53,2,'V022',6,'B',2,5,0,NULL,1,'regular',1,'2026-08-26 22:04:31'),(54,2,'V023',6,'C',8,5,0,NULL,1,'regular',1,'2026-08-26 22:04:31'),(55,2,'V024',6,'D',10,5,0,NULL,1,'regular',1,'2026-08-26 22:04:31'),(56,2,'V025',7,'A',0,6,0,NULL,1,'regular',1,'2026-08-26 22:04:31'),(57,2,'V026',7,'B',2,6,0,NULL,1,'regular',1,'2026-08-26 22:04:31'),(58,2,'V027',7,'C',8,6,0,NULL,1,'regular',1,'2026-08-26 22:04:31'),(59,2,'V028',7,'D',10,6,0,NULL,1,'regular',1,'2026-08-26 22:04:31'),(60,2,'V029',8,'A',0,7,0,NULL,1,'regular',1,'2026-08-26 22:04:31'),(61,2,'V030',8,'B',2,7,0,NULL,1,'regular',1,'2026-08-26 22:04:31'),(62,2,'V031',8,'C',8,7,0,NULL,1,'regular',1,'2026-08-26 22:04:31'),(63,2,'V032',8,'D',10,7,0,NULL,1,'regular',1,'2026-08-26 22:04:31'),(64,2,'V033',9,'A',0,8,0,NULL,1,'regular',1,'2026-08-26 22:04:31'),(65,2,'V034',9,'B',2,8,0,NULL,1,'regular',1,'2026-08-26 22:04:31'),(66,2,'V035',9,'C',8,8,0,NULL,1,'regular',1,'2026-08-26 22:04:31'),(67,2,'V036',9,'D',10,8,0,NULL,1,'regular',1,'2026-08-26 22:04:31'),(68,2,'V037',10,'A',0,9,0,NULL,1,'regular',1,'2026-08-26 22:04:31'),(69,2,'V038',10,'B',2,9,0,NULL,1,'regular',1,'2026-08-26 22:04:31'),(70,2,'V039',10,'C',8,9,0,NULL,1,'regular',1,'2026-08-26 22:04:31'),(71,2,'V040',10,'D',10,9,0,NULL,1,'regular',1,'2026-08-26 22:04:31'),(72,3,'V001',1,'A',0,0,0,NULL,1,'regular',1,'2026-08-26 21:44:42'),(73,3,'V002',1,'B',2,0,0,NULL,1,'regular',1,'2026-08-26 21:44:42'),(74,4,'V001',1,'A',0,0,0,NULL,1,'regular',1,'2026-09-06 07:41:21'),(75,4,'V002',1,'B',2,0,0,NULL,1,'regular',1,'2026-09-06 07:41:21'),(76,4,'V003',1,'C',8,0,0,NULL,1,'regular',1,'2026-09-06 07:41:21'),(77,4,'V004',1,'D',10,0,0,NULL,1,'regular',1,'2026-09-06 07:41:21'),(78,4,'V005',2,'A',0,1,0,NULL,1,'regular',1,'2026-09-06 07:41:21'),(79,4,'V006',2,'B',2,1,0,NULL,1,'regular',1,'2026-09-06 07:41:21'),(80,4,'V007',2,'C',8,1,0,NULL,1,'regular',1,'2026-09-06 07:41:21'),(81,4,'V008',2,'D',10,1,0,NULL,1,'regular',1,'2026-09-06 07:41:21'),(82,4,'V009',3,'A',0,2,0,NULL,1,'regular',1,'2026-09-06 07:41:21'),(83,4,'V010',3,'B',2,2,0,NULL,1,'regular',1,'2026-09-06 07:41:21'),(84,4,'V011',3,'C',8,2,0,NULL,1,'regular',1,'2026-09-06 07:41:21'),(85,4,'V012',3,'D',10,2,0,NULL,1,'regular',1,'2026-09-06 07:41:21'),(86,4,'V013',4,'A',0,3,0,NULL,1,'regular',1,'2026-09-06 07:41:21'),(87,4,'V014',4,'B',2,3,0,NULL,1,'regular',1,'2026-09-06 07:41:21'),(88,4,'V015',4,'C',8,3,0,NULL,1,'regular',1,'2026-09-06 07:41:21'),(89,4,'V016',4,'D',10,3,0,NULL,1,'regular',1,'2026-09-06 07:41:21'),(90,4,'V017',5,'A',0,4,0,NULL,1,'regular',1,'2026-09-06 07:41:21'),(91,4,'V018',5,'B',2,4,0,NULL,1,'regular',1,'2026-09-06 07:41:21'),(92,4,'V019',5,'C',8,4,0,NULL,1,'regular',1,'2026-09-06 07:41:21'),(93,4,'V020',5,'D',10,4,0,NULL,1,'regular',1,'2026-09-06 07:41:21'),(94,4,'V021',6,'A',0,5,0,NULL,1,'regular',1,'2026-09-06 07:41:21'),(95,4,'V022',6,'B',2,5,0,NULL,1,'regular',1,'2026-09-06 07:41:21'),(96,4,'V023',6,'C',8,5,0,NULL,1,'regular',1,'2026-09-06 07:41:21'),(97,4,'V024',6,'D',10,5,0,NULL,1,'regular',1,'2026-09-06 07:41:21'),(98,4,'V025',7,'A',0,6,0,NULL,1,'regular',1,'2026-09-06 07:41:21'),(99,4,'V026',7,'B',2,6,0,NULL,1,'regular',1,'2026-09-06 07:41:21'),(100,4,'V027',7,'C',8,6,0,NULL,1,'regular',1,'2026-09-06 07:41:21'),(101,4,'V028',7,'D',10,6,0,NULL,1,'regular',1,'2026-09-06 07:41:21'),(102,4,'V029',8,'A',0,7,0,NULL,1,'regular',1,'2026-09-06 07:41:21'),(103,4,'V030',8,'B',2,7,0,NULL,1,'regular',1,'2026-09-06 07:41:21'),(104,4,'V031',8,'C',8,7,0,NULL,1,'regular',1,'2026-09-06 07:41:21'),(105,4,'V032',8,'D',10,7,0,NULL,1,'regular',1,'2026-09-06 07:41:21'),(106,4,'V033',9,'A',0,8,0,NULL,1,'regular',1,'2026-09-06 07:41:21'),(107,4,'V034',9,'B',2,8,0,NULL,1,'regular',1,'2026-09-06 07:41:21'),(108,4,'V035',9,'C',8,8,0,NULL,1,'regular',1,'2026-09-06 07:41:21'),(109,4,'V036',9,'D',10,8,0,NULL,1,'regular',1,'2026-09-06 07:41:21'),(110,4,'V037',10,'A',0,9,0,NULL,1,'regular',1,'2026-09-06 07:41:21'),(111,4,'V038',10,'B',2,9,0,NULL,1,'regular',1,'2026-09-06 07:41:21'),(112,4,'V039',10,'C',8,9,0,NULL,1,'regular',1,'2026-09-06 07:41:21'),(113,4,'V040',10,'D',10,9,0,NULL,1,'regular',1,'2026-09-06 07:41:21'),(114,5,'1A',1,'A',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(115,5,'1B',1,'B',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(116,5,'1C',1,'C',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(117,5,'1D',1,'D',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(118,5,'2A',2,'A',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(119,5,'2B',2,'B',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(120,5,'2C',2,'C',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(121,5,'2D',2,'D',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(122,5,'3A',3,'A',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(123,5,'3B',3,'B',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(124,5,'3C',3,'C',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(125,5,'3D',3,'D',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(126,5,'4A',4,'A',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(127,5,'4B',4,'B',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(128,5,'4C',4,'C',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(129,5,'4D',4,'D',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(130,5,'5A',5,'A',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(131,5,'5B',5,'B',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(132,5,'5C',5,'C',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(133,5,'5D',5,'D',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(134,5,'6A',6,'A',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(135,5,'6B',6,'B',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(136,5,'6C',6,'C',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(137,5,'6D',6,'D',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(138,5,'7A',7,'A',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(139,5,'7B',7,'B',0,0,0,NULL,1,'regular',0,'2026-12-05 02:11:45'),(140,5,'7C',7,'C',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(141,5,'7D',7,'D',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(142,5,'8A',8,'A',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(143,5,'8B',8,'B',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(144,5,'8C',8,'C',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(145,5,'8D',8,'D',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(146,5,'9A',9,'A',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(147,5,'9B',9,'B',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(148,5,'9C',9,'C',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(149,5,'9D',9,'D',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(150,5,'10A',10,'A',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(151,5,'10B',10,'B',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(152,5,'10C',10,'C',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(153,5,'10D',10,'D',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(154,5,'11A',11,'A',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(155,5,'11B',11,'B',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(156,5,'11C',11,'C',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(157,5,'11D',11,'D',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(158,5,'12A',12,'A',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(159,5,'12B',12,'B',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(160,5,'12C',12,'C',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(161,5,'12D',12,'D',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(162,5,'13A',13,'A',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(163,5,'13B',13,'B',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(164,5,'13C',13,'C',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(165,5,'13D',13,'D',0,0,0,NULL,1,'regular',1,'2026-12-05 02:11:45'),(202,2,'V041',11,'A',0,0,0,NULL,1,'regular',1,'2026-12-11 19:44:20'),(203,2,'V042',11,'B',0,0,0,NULL,1,'regular',1,'2026-12-11 19:44:20'),(204,2,'V043',11,'C',0,0,0,NULL,1,'regular',1,'2026-12-11 19:44:20'),(205,2,'V044',11,'D',0,0,0,NULL,1,'regular',1,'2026-12-11 19:44:20'),(206,2,'V045',12,'A',0,0,0,NULL,1,'regular',1,'2026-12-11 19:44:20'),(207,2,'V046',12,'B',0,0,0,NULL,1,'regular',1,'2026-12-11 19:44:20'),(208,2,'V047',12,'C',0,0,0,NULL,1,'regular',1,'2026-12-11 19:44:20'),(209,2,'V048',12,'D',0,0,0,NULL,1,'regular',1,'2026-12-11 19:44:20'),(210,2,'V049',13,'A',0,0,0,NULL,1,'regular',1,'2026-12-11 19:44:20'),(211,2,'V050',13,'B',0,0,0,NULL,1,'regular',1,'2026-12-11 19:44:20'),(212,2,'V051',13,'C',0,0,0,NULL,1,'regular',1,'2026-12-11 19:44:20'),(213,2,'V052',13,'D',0,0,0,NULL,1,'regular',1,'2026-12-11 19:44:20'),(274,4,'V041',11,'A',0,0,0,NULL,1,'regular',1,'2026-12-11 20:20:11'),(275,4,'V042',11,'B',0,0,0,NULL,1,'regular',1,'2026-12-11 20:20:11'),(276,4,'V043',11,'C',0,0,0,NULL,1,'regular',1,'2026-12-11 20:20:11'),(277,4,'V044',11,'D',0,0,0,NULL,1,'regular',1,'2026-12-11 20:20:11'),(278,4,'V045',12,'A',0,0,0,NULL,1,'regular',1,'2026-12-11 20:20:11'),(279,4,'V046',12,'B',0,0,0,NULL,1,'regular',1,'2026-12-11 20:20:11'),(280,4,'V047',12,'C',0,0,0,NULL,1,'regular',1,'2026-12-11 20:20:11'),(281,4,'V048',12,'D',0,0,0,NULL,1,'regular',1,'2026-12-11 20:20:11'),(282,4,'V049',13,'A',0,0,0,NULL,1,'regular',1,'2026-12-11 20:20:11'),(283,4,'V050',13,'B',0,0,0,NULL,1,'regular',1,'2026-12-11 20:20:11'),(284,4,'V051',13,'C',0,0,0,NULL,1,'regular',1,'2026-12-11 20:20:11'),(285,4,'V052',13,'D',0,0,0,NULL,1,'regular',1,'2026-12-11 20:20:11'),(286,6,'1A',1,'A',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(287,6,'1B',1,'B',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(288,6,'1C',1,'C',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(289,6,'1D',1,'D',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(290,6,'2A',2,'A',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(291,6,'2B',2,'B',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(292,6,'2C',2,'C',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(293,6,'2D',2,'D',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(294,6,'3A',3,'A',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(295,6,'3B',3,'B',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(296,6,'3C',3,'C',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(297,6,'3D',3,'D',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(298,6,'4A',4,'A',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(299,6,'4B',4,'B',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(300,6,'4C',4,'C',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(301,6,'4D',4,'D',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(302,6,'5A',5,'A',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(303,6,'5B',5,'B',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(304,6,'5C',5,'C',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(305,6,'5D',5,'D',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(306,6,'6A',6,'A',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(307,6,'6B',6,'B',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(308,6,'6C',6,'C',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(309,6,'6D',6,'D',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(310,6,'7A',7,'A',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(311,6,'7B',7,'B',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(312,6,'7C',7,'C',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(313,6,'7D',7,'D',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(314,6,'8A',8,'A',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(315,6,'8B',8,'B',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(316,6,'8C',8,'C',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(317,6,'8D',8,'D',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(318,6,'9A',9,'A',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(319,6,'9B',9,'B',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(320,6,'9C',9,'C',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(321,6,'9D',9,'D',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(322,6,'10A',10,'A',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(323,6,'10B',10,'B',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(324,6,'10C',10,'C',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(325,6,'10D',10,'D',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(326,6,'11A',11,'A',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(327,6,'11B',11,'B',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(328,6,'11C',11,'C',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(329,6,'11D',11,'D',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(330,6,'12A',12,'A',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(331,6,'12B',12,'B',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(332,6,'12C',12,'C',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(333,6,'12D',12,'D',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(334,6,'13A',13,'A',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(335,6,'13B',13,'B',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(336,6,'13C',13,'C',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12'),(337,6,'13D',13,'D',0,0,0,NULL,1,'regular',1,'2026-12-20 03:14:12');
/*!40000 ALTER TABLE `bus_seats` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `buses`
--

DROP TABLE IF EXISTS `buses`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `buses` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` bigint(20) unsigned NOT NULL,
  `name_ar` varchar(160) NOT NULL,
  `bus_number` varchar(64) NOT NULL,
  `plate_number` varchar(64) NOT NULL,
  `bus_type` varchar(100) DEFAULT NULL,
  `is_air_conditioned` tinyint(1) NOT NULL DEFAULT 0,
  `has_usb_charging` tinyint(1) NOT NULL DEFAULT 0,
  `has_wifi` tinyint(1) NOT NULL DEFAULT 0,
  `has_toilet` tinyint(1) NOT NULL DEFAULT 0,
  `has_entertainment` tinyint(1) NOT NULL DEFAULT 0,
  `has_power_outlet` tinyint(1) NOT NULL DEFAULT 0,
  `has_seat_belts` tinyint(1) NOT NULL DEFAULT 0,
  `interior_image_path` varchar(500) DEFAULT NULL,
  `exterior_image_path` varchar(500) DEFAULT NULL,
  `model_year` smallint(5) unsigned DEFAULT NULL,
  `seat_count` smallint(5) unsigned NOT NULL,
  `floor_count` tinyint(3) unsigned NOT NULL DEFAULT 1,
  `status` enum('active','maintenance','inactive') NOT NULL DEFAULT 'active',
  `is_virtual` tinyint(1) NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_buses_company_number` (`company_id`,`bus_number`),
  UNIQUE KEY `uq_buses_company_plate` (`company_id`,`plate_number`),
  CONSTRAINT `fk_buses_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=7 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `buses`
--

LOCK TABLES `buses` WRITE;
/*!40000 ALTER TABLE `buses` DISABLE KEYS */;
INSERT INTO `buses` VALUES (1,1,'باص النور السياحي','NOOR-20','يمن-20-001','VIP',0,0,0,0,0,0,0,'uploads/companies/noor/bus-interior.png','uploads/companies/noor/bus-exterior.png',2024,20,1,'active',0,'2026-08-26 19:36:29','2026-08-26 19:36:29'),(2,2,'مخزون مقاعد الوسيط','BROKER-2','BROKER-2','broker_seat_pool',0,0,0,0,0,0,0,NULL,NULL,NULL,52,1,'active',1,'2026-08-26 22:04:31','2026-12-11 19:44:20'),(3,1,'مخزون مقاعد الوسيط','BROKER-1','BROKER-1','broker_seat_pool',0,0,0,0,0,0,0,NULL,NULL,NULL,2,1,'active',1,'2026-08-26 21:44:42','2026-08-26 21:44:42'),(4,4,'مخزون مقاعد الوسيط','BROKER-4','BROKER-4','broker_seat_pool',0,0,0,0,0,0,0,NULL,NULL,NULL,52,1,'active',1,'2026-09-06 07:41:21','2026-12-11 20:20:11'),(5,4,'NOOR-220','NOOR-220','يمن-220-001','standard',0,0,0,0,0,0,0,NULL,NULL,NULL,52,1,'active',0,'2026-12-05 02:11:45','2026-12-21 22:53:34'),(6,2,'يوتونغ','848821','1415','tourist',0,0,0,0,0,0,0,NULL,NULL,NULL,52,1,'active',0,'2026-12-20 03:14:12','2026-12-20 03:14:12');
/*!40000 ALTER TABLE `buses` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `cities`
--

DROP TABLE IF EXISTS `cities`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `cities` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `country_id` bigint(20) unsigned NOT NULL,
  `name_ar` varchar(140) NOT NULL,
  `translations_json` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`translations_json`)),
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_cities_country_name` (`country_id`,`name_ar`),
  CONSTRAINT `fk_cities_country` FOREIGN KEY (`country_id`) REFERENCES `countries` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=16 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `cities`
--

LOCK TABLES `cities` WRITE;
/*!40000 ALTER TABLE `cities` DISABLE KEYS */;
INSERT INTO `cities` VALUES (1,1,'صنعاء',NULL,1,'2026-08-26 19:36:29'),(2,1,'تعز',NULL,1,'2026-08-26 19:36:29'),(3,2,'جده',NULL,1,'2026-08-26 21:05:57'),(4,1,'معبر',NULL,1,'2026-08-26 21:23:12'),(5,1,'ذمار',NULL,1,'2026-08-26 21:23:23'),(6,1,'اب',NULL,1,'2026-08-26 21:23:34'),(7,2,'الرياض',NULL,1,'2026-08-26 21:39:49'),(8,4,'المدينه المنورة',NULL,1,'2026-08-26 21:40:09'),(9,2,'الدمام',NULL,1,'2026-08-31 18:01:28'),(10,1,'تعز المدينه',NULL,1,'2026-08-31 18:01:47'),(11,2,'شرورة',NULL,1,'2026-08-31 18:02:01'),(12,2,'الطائف',NULL,1,'2026-08-31 18:02:44'),(13,2,'مكة',NULL,1,'2026-08-31 18:03:10'),(14,1,'عدن',NULL,1,'2026-08-31 18:03:25'),(15,1,'المكلاء',NULL,1,'2026-09-06 07:31:59');
/*!40000 ALTER TABLE `cities` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `cms_components`
--

DROP TABLE IF EXISTS `cms_components`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `cms_components` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `name_ar` varchar(180) NOT NULL,
  `component_type` varchar(40) NOT NULL,
  `content_json` longtext NOT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_by` bigint(20) unsigned DEFAULT NULL,
  `updated_by` bigint(20) unsigned DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `idx_cms_components_active` (`is_active`,`component_type`),
  KEY `idx_cms_components_updated` (`updated_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `cms_components`
--

LOCK TABLES `cms_components` WRITE;
/*!40000 ALTER TABLE `cms_components` DISABLE KEYS */;
/*!40000 ALTER TABLE `cms_components` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `cms_content_items`
--

DROP TABLE IF EXISTS `cms_content_items`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `cms_content_items` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `content_type` varchar(32) NOT NULL,
  `language_code` varchar(12) NOT NULL DEFAULT 'ar',
  `slug` varchar(180) NOT NULL,
  `title` varchar(255) NOT NULL,
  `excerpt` text DEFAULT NULL,
  `content_json` longtext DEFAULT NULL,
  `status` enum('draft','review','approved','published','archived') NOT NULL DEFAULT 'draft',
  `seo_title` varchar(255) DEFAULT NULL,
  `seo_description` text DEFAULT NULL,
  `seo_keywords` varchar(500) DEFAULT NULL,
  `canonical_url` varchar(500) DEFAULT NULL,
  `og_image` varchar(500) DEFAULT NULL,
  `starts_at` datetime DEFAULT NULL,
  `ends_at` datetime DEFAULT NULL,
  `sort_order` int(11) NOT NULL DEFAULT 0,
  `created_by` bigint(20) unsigned DEFAULT NULL,
  `updated_by` bigint(20) unsigned DEFAULT NULL,
  `published_at` datetime DEFAULT NULL,
  `deleted_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_cms_content_type_lang_slug` (`content_type`,`language_code`,`slug`),
  KEY `idx_cms_content_public` (`content_type`,`language_code`,`status`,`starts_at`,`ends_at`,`sort_order`),
  KEY `idx_cms_content_deleted` (`deleted_at`)
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `cms_content_items`
--

LOCK TABLES `cms_content_items` WRITE;
/*!40000 ALTER TABLE `cms_content_items` DISABLE KEYS */;
/*!40000 ALTER TABLE `cms_content_items` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `cms_content_versions`
--

DROP TABLE IF EXISTS `cms_content_versions`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `cms_content_versions` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `content_id` bigint(20) unsigned NOT NULL,
  `snapshot_json` longtext NOT NULL,
  `status` varchar(20) NOT NULL,
  `note` varchar(255) DEFAULT NULL,
  `created_by` bigint(20) unsigned DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `idx_cms_content_versions` (`content_id`,`id`),
  CONSTRAINT `fk_cms_content_versions_item` FOREIGN KEY (`content_id`) REFERENCES `cms_content_items` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=5 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `cms_content_versions`
--

LOCK TABLES `cms_content_versions` WRITE;
/*!40000 ALTER TABLE `cms_content_versions` DISABLE KEYS */;
/*!40000 ALTER TABLE `cms_content_versions` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `cms_media`
--

DROP TABLE IF EXISTS `cms_media`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `cms_media` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `filename` varchar(255) NOT NULL,
  `original_name` varchar(255) NOT NULL,
  `mime_type` varchar(100) NOT NULL,
  `file_size` int(10) unsigned NOT NULL,
  `alt_text_ar` varchar(255) DEFAULT NULL,
  `path` varchar(255) NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `folder_id` int(10) unsigned DEFAULT NULL,
  `title_ar` varchar(255) DEFAULT NULL,
  `media_type` enum('image','document','video','other') NOT NULL DEFAULT 'image',
  `width` int(10) unsigned DEFAULT NULL,
  `height` int(10) unsigned DEFAULT NULL,
  `checksum` char(64) DEFAULT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `idx_cms_media_type` (`media_type`,`folder_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `cms_media`
--

LOCK TABLES `cms_media` WRITE;
/*!40000 ALTER TABLE `cms_media` DISABLE KEYS */;
/*!40000 ALTER TABLE `cms_media` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `cms_media_folders`
--

DROP TABLE IF EXISTS `cms_media_folders`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `cms_media_folders` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `name_ar` varchar(180) NOT NULL,
  `parent_id` int(10) unsigned DEFAULT NULL,
  `sort_order` smallint(6) NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `idx_cms_media_folders_parent` (`parent_id`,`sort_order`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `cms_media_folders`
--

LOCK TABLES `cms_media_folders` WRITE;
/*!40000 ALTER TABLE `cms_media_folders` DISABLE KEYS */;
/*!40000 ALTER TABLE `cms_media_folders` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `cms_menus`
--

DROP TABLE IF EXISTS `cms_menus`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `cms_menus` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `parent_id` int(10) unsigned DEFAULT NULL,
  `title_ar` varchar(100) NOT NULL,
  `url` varchar(255) DEFAULT NULL,
  `page_id` int(10) unsigned DEFAULT NULL,
  `icon` varchar(50) DEFAULT NULL,
  `location` enum('header','footer','services','contact','social','quick') NOT NULL DEFAULT 'header',
  `sort_order` int(11) NOT NULL DEFAULT 0,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `target` enum('_self','_blank') NOT NULL DEFAULT '_self',
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `parent_id` (`parent_id`),
  KEY `page_id` (`page_id`),
  CONSTRAINT `cms_menus_ibfk_1` FOREIGN KEY (`parent_id`) REFERENCES `cms_menus` (`id`) ON DELETE CASCADE,
  CONSTRAINT `cms_menus_ibfk_2` FOREIGN KEY (`page_id`) REFERENCES `cms_pages` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=18 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `cms_menus`
--

LOCK TABLES `cms_menus` WRITE;
/*!40000 ALTER TABLE `cms_menus` DISABLE KEYS */;
INSERT INTO `cms_menus` VALUES (2,NULL,'من نحن',NULL,2,'bi-info-circle','header',1,1,'_self','2026-12-05 01:55:51','2026-12-05 01:55:51'),(3,NULL,'اتصل بنا',NULL,3,'bi-headset','header',2,1,'_self','2026-12-05 01:55:51','2026-12-05 01:55:51'),(4,NULL,'السياسة والخصوصية',NULL,4,'bi-shield-check','header',3,1,'_self','2026-12-05 01:55:51','2026-12-05 01:55:51'),(5,NULL,'مركز المطورين / API',NULL,6,'bi-code-slash','header',4,1,'_self','2026-12-05 01:55:51','2026-12-05 01:55:51'),(6,NULL,'الرئيسية',NULL,1,NULL,'footer',1,1,'_self','2026-12-05 01:55:51','2026-12-05 01:55:51'),(7,NULL,'من نحن',NULL,2,NULL,'footer',2,1,'_self','2026-12-05 01:55:51','2026-12-05 01:55:51'),(8,NULL,'اتصل بنا',NULL,3,NULL,'footer',3,1,'_self','2026-12-05 01:55:51','2026-12-05 01:55:51'),(9,NULL,'السياسة والخصوصية',NULL,4,NULL,'footer',4,1,'_self','2026-12-05 01:55:51','2026-12-05 01:55:51'),(10,NULL,'مركز المطورين / API',NULL,6,NULL,'footer',5,1,'_self','2026-12-05 01:55:51','2026-12-05 01:55:51'),(11,NULL,'البحث عن رحلة','customer.php',NULL,NULL,'footer',6,1,'_self','2026-12-05 01:55:51','2026-12-05 01:55:51'),(12,NULL,'خدمات المنصة',NULL,9,'bi-grid-3x3-gap','services',1,1,'_self','2026-12-05 01:55:51','2026-12-05 01:55:51'),(13,NULL,'الأسئلة الشائعة',NULL,8,'bi-question-circle','services',2,1,'_self','2026-12-05 01:55:51','2026-12-05 01:55:51'),(14,NULL,'توثيق واجهة API',NULL,7,'bi-code-slash','services',3,1,'_self','2026-12-05 01:55:51','2026-12-05 01:55:51'),(15,NULL,'اتصل بنا',NULL,3,'bi-headset','contact',1,1,'_self','2026-12-05 01:55:51','2026-12-05 01:55:51'),(16,NULL,'الرئيسية',NULL,1,'bi-house-door','quick',1,1,'_self','2026-12-05 01:55:51','2026-12-05 01:55:51'),(17,NULL,'حجوزاتي','customer.php',NULL,'bi-ticket-perforated','quick',2,1,'_self','2026-12-05 01:55:51','2026-12-05 01:55:51');
/*!40000 ALTER TABLE `cms_menus` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `cms_page_versions`
--

DROP TABLE IF EXISTS `cms_page_versions`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `cms_page_versions` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `page_id` int(10) unsigned NOT NULL,
  `snapshot_json` longtext NOT NULL,
  `status` varchar(20) NOT NULL DEFAULT 'draft',
  `note` varchar(255) DEFAULT NULL,
  `created_by` bigint(20) unsigned DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `idx_cms_page_versions_page` (`page_id`,`id`),
  CONSTRAINT `fk_cms_page_versions_page` FOREIGN KEY (`page_id`) REFERENCES `cms_pages` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `cms_page_versions`
--

LOCK TABLES `cms_page_versions` WRITE;
/*!40000 ALTER TABLE `cms_page_versions` DISABLE KEYS */;
/*!40000 ALTER TABLE `cms_page_versions` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `cms_pages`
--

DROP TABLE IF EXISTS `cms_pages`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `cms_pages` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `slug` varchar(100) NOT NULL,
  `title_ar` varchar(255) NOT NULL,
  `title_en` varchar(255) DEFAULT NULL,
  `status` enum('published','draft','disabled') NOT NULL DEFAULT 'draft',
  `show_in_header` tinyint(1) NOT NULL DEFAULT 0,
  `show_in_footer` tinyint(1) NOT NULL DEFAULT 0,
  `allow_search` tinyint(1) NOT NULL DEFAULT 1,
  `seo_title` varchar(255) DEFAULT NULL,
  `seo_description` text DEFAULT NULL,
  `seo_keywords` varchar(255) DEFAULT NULL,
  `og_image` varchar(255) DEFAULT NULL,
  `sort_order` int(11) NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `canonical_url` varchar(255) DEFAULT NULL,
  `og_title` varchar(255) DEFAULT NULL,
  `og_description` text DEFAULT NULL,
  `robots` varchar(50) DEFAULT 'index,follow',
  `published_at` datetime DEFAULT NULL,
  `is_home` tinyint(1) NOT NULL DEFAULT 0,
  `updated_by` bigint(20) unsigned DEFAULT NULL,
  `translations_json` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`translations_json`)),
  PRIMARY KEY (`id`),
  UNIQUE KEY `slug` (`slug`),
  KEY `idx_cms_pages_status` (`status`,`sort_order`),
  KEY `idx_cms_pages_home` (`is_home`)
) ENGINE=InnoDB AUTO_INCREMENT=12 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `cms_pages`
--

LOCK TABLES `cms_pages` WRITE;
/*!40000 ALTER TABLE `cms_pages` DISABLE KEYS */;
INSERT INTO `cms_pages` VALUES (1,'home','الرئيسية','Home','published',0,0,1,'احجز رحلتك بين المدن | منصة رحلة','ابحث عن الرحلات المتاحة، قارن بياناتها ومقاعدها، وأرسل طلب الحجز بخطوات واضحة.','حجز رحلات, باصات, سفر بين المدن',NULL,0,'2026-12-04 19:59:21','2026-12-26 03:28:45',NULL,'ابدأ رحلتك مع منصة رحلة','بحث مباشر عن الرحلات ومعلومات المقاعد والأسعار.','index,follow','2026-12-04 19:59:21',1,1,'{\"ar\":{\"title\":\"الرئيسية\",\"seo_title\":\"احجز رحلتك بين المدن | منصة رحلة\",\"seo_description\":\"ابحث عن الرحلات المتاحة، قارن بياناتها ومقاعدها، وأرسل طلب الحجز بخطوات واضحة.\",\"seo_keywords\":\"حجز رحلات, باصات, سفر بين المدن\",\"og_title\":\"ابدأ رحلتك مع منصة رحلة\",\"og_description\":\"بحث مباشر عن الرحلات ومعلومات المقاعد والأسعار.\"},\"en\":{\"title\":\"Home\",\"seo_title\":\"Book an Intercity Trip | Rihla\",\"seo_description\":\"Find available trips, compare schedules and seats, and submit a booking request in clear steps.\",\"seo_keywords\":\"trip booking, bus travel, intercity travel\",\"og_title\":\"Start your journey with Rihla\",\"og_description\":\"Search live trips and review seat and fare details.\"}}'),(2,'about','من نحن','About us','published',0,0,1,'من نحن | منصة رحلة','تعرف على منصة رحلة وخدمات البحث عن رحلات النقل بين المدن.','من نحن, منصة رحلة, سفر',NULL,0,'2026-12-04 19:59:21','2026-12-04 23:37:00',NULL,'عن منصة رحلة','منصة رقمية للبحث عن الرحلات وإدارة طلبات الحجز.','index,follow','2026-12-04 19:59:21',0,NULL,'{\"ar\":{\"title\":\"من نحن\",\"seo_title\":\"من نحن | منصة رحلة\",\"seo_description\":\"تعرف على منصة رحلة وخدمات البحث عن رحلات النقل بين المدن.\",\"seo_keywords\":\"من نحن, منصة رحلة, سفر\",\"og_title\":\"عن منصة رحلة\",\"og_description\":\"منصة رقمية للبحث عن الرحلات وإدارة طلبات الحجز.\"},\"en\":{\"title\":\"About us\",\"seo_title\":\"About Rihla\",\"seo_description\":\"Learn about Rihla and its intercity trip search and booking services.\",\"seo_keywords\":\"about, Rihla, travel\",\"og_title\":\"About Rihla\",\"og_description\":\"A digital platform for finding trips and managing booking requests.\"}}'),(3,'contact','اتصل بنا','Contact us','published',0,0,1,'اتصل بفريق رحلة','تواصل مع فريق رحلة للاستفسارات والمساعدة بشأن الرحلات والحجوزات.','اتصل بنا, دعم, رحلة',NULL,0,'2026-12-04 19:59:21','2026-12-04 23:37:00',NULL,'نحن هنا للمساعدة','أرسل استفسارك إلى فريق دعم منصة رحلة.','index,follow','2026-12-04 19:59:21',0,NULL,'{\"ar\":{\"title\":\"اتصل بنا\",\"seo_title\":\"اتصل بفريق رحلة\",\"seo_description\":\"تواصل مع فريق رحلة للاستفسارات والمساعدة بشأن الرحلات والحجوزات.\",\"seo_keywords\":\"اتصل بنا, دعم, رحلة\",\"og_title\":\"نحن هنا للمساعدة\",\"og_description\":\"أرسل استفسارك إلى فريق دعم منصة رحلة.\"},\"en\":{\"title\":\"Contact us\",\"seo_title\":\"Contact Rihla support\",\"seo_description\":\"Contact the Rihla team for help with trips and bookings.\",\"seo_keywords\":\"contact, support, Rihla\",\"og_title\":\"We are here to help\",\"og_description\":\"Send your question to the Rihla support team.\"}}'),(4,'privacy','سياسة الخصوصية','Privacy policy','published',0,0,1,'سياسة الخصوصية | منصة رحلة','تعرف على كيفية استخدام بيانات الحساب والحجز في منصة رحلة.','الخصوصية, البيانات, الحجز',NULL,0,'2026-12-04 19:59:21','2026-12-04 23:37:00',NULL,'خصوصيتك مهمة','معلومات واضحة عن بيانات الحساب والحجز.','index,follow','2026-12-04 19:59:21',0,NULL,'{\"ar\":{\"title\":\"سياسة الخصوصية\",\"seo_title\":\"سياسة الخصوصية | منصة رحلة\",\"seo_description\":\"تعرف على كيفية استخدام بيانات الحساب والحجز في منصة رحلة.\",\"seo_keywords\":\"الخصوصية, البيانات, الحجز\",\"og_title\":\"خصوصيتك مهمة\",\"og_description\":\"معلومات واضحة عن بيانات الحساب والحجز.\"},\"en\":{\"title\":\"Privacy policy\",\"seo_title\":\"Privacy policy | Rihla\",\"seo_description\":\"Learn how account and booking information is used by Rihla.\",\"seo_keywords\":\"privacy, data, booking\",\"og_title\":\"Your privacy matters\",\"og_description\":\"Clear information about account and booking data.\"}}'),(5,'terms','الشروط والأحكام','Terms and conditions','published',0,0,1,'الشروط والأحكام | منصة رحلة','راجع الشروط الأساسية لاستخدام البحث والحجز في منصة رحلة.','الشروط, الحجز, الاستخدام',NULL,0,'2026-12-04 19:59:21','2026-12-04 23:37:00',NULL,'شروط استخدام منصة رحلة','إرشادات استخدام خدمات البحث والحجز.','index,follow','2026-12-04 19:59:21',0,NULL,'{\"ar\":{\"title\":\"الشروط والأحكام\",\"seo_title\":\"الشروط والأحكام | منصة رحلة\",\"seo_description\":\"راجع الشروط الأساسية لاستخدام البحث والحجز في منصة رحلة.\",\"seo_keywords\":\"الشروط, الحجز, الاستخدام\",\"og_title\":\"شروط استخدام منصة رحلة\",\"og_description\":\"إرشادات استخدام خدمات البحث والحجز.\"},\"en\":{\"title\":\"Terms and conditions\",\"seo_title\":\"Terms and conditions | Rihla\",\"seo_description\":\"Review the basic terms for using trip search and booking on Rihla.\",\"seo_keywords\":\"terms, booking, use\",\"og_title\":\"Rihla platform terms\",\"og_description\":\"Guidance for using trip search and booking services.\"}}'),(6,'developers','مركز المطورين','Developer center','disabled',0,0,1,'توثيق API للمطورين | منصة رحلة','توثيق مسارات API والمصادقة والبحث والحجز الآمن في منصة رحلة.','API, مطورين, تكامل, رحلات',NULL,0,'2026-12-04 19:59:21','2026-12-26 04:09:53',NULL,'مركز مطوري منصة رحلة','دليل عملي للتكامل مع واجهات منصة رحلة.','index,follow','2026-12-04 19:59:21',0,1,'{\"ar\":{\"title\":\"مركز المطورين\",\"seo_title\":\"توثيق API للمطورين | منصة رحلة\",\"seo_description\":\"توثيق مسارات API والمصادقة والبحث والحجز الآمن في منصة رحلة.\",\"seo_keywords\":\"API, مطورين, تكامل, رحلات\",\"og_title\":\"مركز مطوري منصة رحلة\",\"og_description\":\"دليل عملي للتكامل مع واجهات منصة رحلة.\"},\"en\":{\"title\":\"Developer center\",\"seo_title\":\"Developer API guide | Rihla\",\"seo_description\":\"Rihla API route, authentication, search, and secure booking documentation.\",\"seo_keywords\":\"API, developers, integration, trips\",\"og_title\":\"Rihla developer center\",\"og_description\":\"A practical guide to integrating with Rihla APIs.\"}}'),(7,'api-docs','توثيق واجهة API','API documentation','disabled',0,0,1,'توثيق API | منصة رحلة','مرجع موجز لمسارات API العامة ومتطلبات المصادقة في منصة رحلة.','توثيق API, الواجهة البرمجية, تكامل',NULL,0,'2026-12-04 19:59:21','2026-12-26 04:09:36',NULL,'مرجع واجهة API','المسارات العامة وطرق المصادقة والتعامل مع الأخطاء.','index,follow','2026-12-04 19:59:21',0,1,'{\"ar\":{\"title\":\"توثيق واجهة API\",\"seo_title\":\"توثيق API | منصة رحلة\",\"seo_description\":\"مرجع موجز لمسارات API العامة ومتطلبات المصادقة في منصة رحلة.\",\"seo_keywords\":\"توثيق API, الواجهة البرمجية, تكامل\",\"og_title\":\"مرجع واجهة API\",\"og_description\":\"المسارات العامة وطرق المصادقة والتعامل مع الأخطاء.\"},\"en\":{\"title\":\"API documentation\",\"seo_title\":\"API documentation | Rihla\",\"seo_description\":\"A concise reference for public API routes and authentication requirements.\",\"seo_keywords\":\"API documentation, integration, endpoints\",\"og_title\":\"API reference\",\"og_description\":\"Public routes, authentication, and error handling.\"}}'),(8,'faq','الأسئلة الشائعة','Frequently asked questions','published',0,0,1,'الأسئلة الشائعة | منصة رحلة','إجابات عن البحث عن الرحلات والمقاعد وطلبات الحجز في منصة رحلة.','الأسئلة الشائعة, حجز, رحلات',NULL,0,'2026-12-04 19:59:21','2026-12-04 23:37:00',NULL,'كيف يمكننا مساعدتك؟','إجابات سريعة حول استخدام منصة رحلة.','index,follow','2026-12-04 19:59:21',0,NULL,'{\"ar\":{\"title\":\"الأسئلة الشائعة\",\"seo_title\":\"الأسئلة الشائعة | منصة رحلة\",\"seo_description\":\"إجابات عن البحث عن الرحلات والمقاعد وطلبات الحجز في منصة رحلة.\",\"seo_keywords\":\"الأسئلة الشائعة, حجز, رحلات\",\"og_title\":\"كيف يمكننا مساعدتك؟\",\"og_description\":\"إجابات سريعة حول استخدام منصة رحلة.\"},\"en\":{\"title\":\"Frequently asked questions\",\"seo_title\":\"Frequently asked questions | Rihla\",\"seo_description\":\"Answers about trip search, seats, and booking requests on Rihla.\",\"seo_keywords\":\"FAQ, booking, trips\",\"og_title\":\"How can we help?\",\"og_description\":\"Quick answers about using Rihla.\"}}'),(9,'services','خدمات المنصة','Platform services','published',0,0,1,'خدمات منصة رحلة','اكتشف أدوات البحث عن الرحلات ومراجعة المقاعد ومتابعة الحجوزات.','خدمات, بحث الرحلات, المقاعد, الحجوزات',NULL,0,'2026-12-04 19:59:21','2026-12-04 23:37:00',NULL,'خدمات تساعدك في كل رحلة','ابحث وقارن وتابع رحلتك من منصة واحدة.','index,follow','2026-12-04 19:59:21',0,NULL,'{\"ar\":{\"title\":\"خدمات المنصة\",\"seo_title\":\"خدمات منصة رحلة\",\"seo_description\":\"اكتشف أدوات البحث عن الرحلات ومراجعة المقاعد ومتابعة الحجوزات.\",\"seo_keywords\":\"خدمات, بحث الرحلات, المقاعد, الحجوزات\",\"og_title\":\"خدمات تساعدك في كل رحلة\",\"og_description\":\"ابحث وقارن وتابع رحلتك من منصة واحدة.\"},\"en\":{\"title\":\"Platform services\",\"seo_title\":\"Rihla platform services\",\"seo_description\":\"Explore trip search, seat review, and booking follow-up tools.\",\"seo_keywords\":\"services, trip search, seats, bookings\",\"og_title\":\"Services for every journey\",\"og_description\":\"Search, compare, and follow your trip in one place.\"}}');
/*!40000 ALTER TABLE `cms_pages` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `cms_redirects`
--

DROP TABLE IF EXISTS `cms_redirects`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `cms_redirects` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `old_slug` varchar(150) NOT NULL,
  `new_slug` varchar(150) NOT NULL,
  `status_code` smallint(6) NOT NULL DEFAULT 301,
  `hits` int(10) unsigned NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `old_slug` (`old_slug`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `cms_redirects`
--

LOCK TABLES `cms_redirects` WRITE;
/*!40000 ALTER TABLE `cms_redirects` DISABLE KEYS */;
/*!40000 ALTER TABLE `cms_redirects` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `cms_sections`
--

DROP TABLE IF EXISTS `cms_sections`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `cms_sections` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `page_id` int(10) unsigned NOT NULL,
  `type` varchar(50) NOT NULL,
  `title_ar` varchar(255) DEFAULT NULL,
  `title_en` varchar(255) DEFAULT NULL,
  `content_json` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`content_json`)),
  `sort_order` int(11) NOT NULL DEFAULT 0,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` bigint(20) unsigned DEFAULT NULL,
  `translations_json` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`translations_json`)),
  PRIMARY KEY (`id`),
  KEY `idx_cms_sections_page` (`page_id`,`sort_order`),
  CONSTRAINT `cms_sections_ibfk_1` FOREIGN KEY (`page_id`) REFERENCES `cms_pages` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=30 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `cms_sections`
--

LOCK TABLES `cms_sections` WRITE;
/*!40000 ALTER TABLE `cms_sections` DISABLE KEYS */;
INSERT INTO `cms_sections` VALUES (9,2,'hero','رحلتك تبدأ من بحث موثوق','A trusted place to start your trip','{\"text\":\"نجمع معلومات الرحلات المتاحة في واجهة واحدة تساعدك على المقارنة والمتابعة.\",\"btn_text\":\"\",\"btn_link\":\"#\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}',0,1,'2026-12-04 23:37:00','2026-12-04 23:37:00',NULL,'{\"ar\":{\"title\":\"رحلتك تبدأ من بحث موثوق\",\"content\":{\"text\":\"نجمع معلومات الرحلات المتاحة في واجهة واحدة تساعدك على المقارنة والمتابعة.\",\"btn_text\":\"\",\"btn_link\":\"#\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}},\"en\":{\"title\":\"A trusted place to start your trip\",\"content\":{\"text\":\"We bring available trip information together so you can compare options and continue with confidence.\",\"btn_text\":\"\",\"btn_link\":\"#\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}}}'),(10,2,'text','رسالتنا','Our mission','{\"text\":\"تسهل منصة رحلة على المسافرين العثور على الرحلات المنشورة، مراجعة المقاعد والأسعار، وإرسال طلب الحجز وفق بيانات التشغيل الفعلية. تبقى تفاصيل الرحلات والحجوزات مرتبطة بالنظام ومحدثة من مصادرها.\"}',1,1,'2026-12-04 23:37:00','2026-12-04 23:37:00',NULL,'{\"ar\":{\"title\":\"رسالتنا\",\"content\":{\"text\":\"تسهل منصة رحلة على المسافرين العثور على الرحلات المنشورة، مراجعة المقاعد والأسعار، وإرسال طلب الحجز وفق بيانات التشغيل الفعلية. تبقى تفاصيل الرحلات والحجوزات مرتبطة بالنظام ومحدثة من مصادرها.\"}},\"en\":{\"title\":\"Our mission\",\"content\":{\"text\":\"Rihla helps passengers find published trips, review seats and fares, and submit booking requests using real operating data. Trip and booking details remain connected to the system and their authoritative sources.\"}}}'),(11,2,'services','مميزات المنصة','Platform features','{\"items\":[{\"icon\":\"bi-search\",\"title\":\"بحث واضح\",\"description\":\"حدد مدينتي الانطلاق والوصول وتاريخ سفرك.\"},{\"icon\":\"bi-grid-3x3-gap\",\"title\":\"تفاصيل المقاعد\",\"description\":\"راجع المقاعد المتاحة وبيانات الرحلة قبل المتابعة.\"},{\"icon\":\"bi-shield-check\",\"title\":\"حجز موثوق\",\"description\":\"أرسل بيانات الحجز وتابع حالته من حسابك.\"},{\"icon\":\"bi-signpost-2\",\"title\":\"معلومات منظمة\",\"description\":\"تفاصيل المسار والشركة والوقت في بطاقة سهلة القراءة.\"},{\"icon\":\"bi-ticket-perforated\",\"title\":\"متابعة الحجز\",\"description\":\"إدارة حجوزاتك وتذاكرك من حسابك.\"}]}',2,1,'2026-12-04 23:37:00','2026-12-10 22:52:07',NULL,'{\"ar\":{\"title\":\"مميزات المنصة\",\"content\":{\"items\":[{\"icon\":\"bi-search\",\"title\":\"بحث واضح\",\"description\":\"حدد مدينتي الانطلاق والوصول وتاريخ سفرك.\"},{\"icon\":\"bi-grid-3x3-gap\",\"title\":\"تفاصيل المقاعد\",\"description\":\"راجع المقاعد المتاحة وبيانات الرحلة قبل المتابعة.\"},{\"icon\":\"bi-shield-check\",\"title\":\"حجز موثوق\",\"description\":\"أرسل بيانات الحجز وتابع حالته من حسابك.\"},{\"icon\":\"bi-signpost-2\",\"title\":\"معلومات منظمة\",\"description\":\"تفاصيل المسار والشركة والوقت في بطاقة سهلة القراءة.\"},{\"icon\":\"bi-ticket-perforated\",\"title\":\"متابعة الحجز\",\"description\":\"إدارة حجوزاتك وتذاكرك من حسابك.\"}]}},\"en\":{\"title\":\"Platform features\",\"content\":{\"items\":[{\"icon\":\"bi-search\",\"title\":\"Simple search\",\"description\":\"Choose your departure city, destination, and travel date.\"},{\"icon\":\"bi-grid-3x3-gap\",\"title\":\"Seat details\",\"description\":\"Review available seats and trip information before continuing.\"},{\"icon\":\"bi-shield-check\",\"title\":\"Reliable booking\",\"description\":\"Submit your booking and follow its status in your account.\"},{\"icon\":\"bi-signpost-2\",\"title\":\"Organized information\",\"description\":\"Route, company, and schedule details in a clear trip card.\"},{\"icon\":\"bi-ticket-perforated\",\"title\":\"Booking follow-up\",\"description\":\"Manage your bookings and tickets from your account.\"}]}}}'),(12,3,'hero','يسعدنا تواصلك','We are happy to hear from you','{\"text\":\"اختر قناة التواصل المناسبة أو أرسل رسالة إلى فريق الدعم.\",\"btn_text\":\"\",\"btn_link\":\"#\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}',0,1,'2026-12-04 23:37:00','2026-12-04 23:37:00',NULL,'{\"ar\":{\"title\":\"يسعدنا تواصلك\",\"content\":{\"text\":\"اختر قناة التواصل المناسبة أو أرسل رسالة إلى فريق الدعم.\",\"btn_text\":\"\",\"btn_link\":\"#\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}},\"en\":{\"title\":\"We are happy to hear from you\",\"content\":{\"text\":\"Choose an available contact channel or send a message to our support team.\",\"btn_text\":\"\",\"btn_link\":\"#\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}}}'),(13,3,'contact','قنوات التواصل','Contact channels','{\"text\":\"تظهر هنا قنوات التواصل التي أضافها مدير المنصة.\",\"show_channels\":\"1\",\"show_form\":\"1\"}',1,1,'2026-12-04 23:37:00','2026-12-04 23:37:00',NULL,'{\"ar\":{\"title\":\"قنوات التواصل\",\"content\":{\"text\":\"تظهر هنا قنوات التواصل التي أضافها مدير المنصة.\",\"show_channels\":\"1\",\"show_form\":\"1\"}},\"en\":{\"title\":\"Contact channels\",\"content\":{\"text\":\"Contact channels configured by the platform administrator appear here.\",\"show_channels\":\"1\",\"show_form\":\"1\"}}}'),(14,4,'hero','خصوصيتك محل اهتمامنا','Your privacy matters','{\"text\":\"نستخدم المعلومات اللازمة لتشغيل الحسابات ومعالجة طلبات الحجز وتقديم الدعم.\",\"btn_text\":\"\",\"btn_link\":\"#\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}',0,1,'2026-12-04 23:37:00','2026-12-04 23:37:00',NULL,'{\"ar\":{\"title\":\"خصوصيتك محل اهتمامنا\",\"content\":{\"text\":\"نستخدم المعلومات اللازمة لتشغيل الحسابات ومعالجة طلبات الحجز وتقديم الدعم.\",\"btn_text\":\"\",\"btn_link\":\"#\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}},\"en\":{\"title\":\"Your privacy matters\",\"content\":{\"text\":\"We use the information needed to operate accounts, process booking requests, and provide support.\",\"btn_text\":\"\",\"btn_link\":\"#\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}}}'),(15,4,'text','البيانات واستخدامها','Data and its use','{\"text\":\"تُستخدم بيانات الحساب للتعريف بالمستخدم وإدارة تسجيل الدخول. وتُستخدم بيانات المسافرين التي تقدمها لإرسال طلب الحجز وإصدار التذكرة عند اعتمادها. لا تدخل بيانات الدفع بالبطاقات إلى نماذج الحجز في المنصة. يمكن طلب المساعدة عبر قنوات الاتصال المنشورة.\"}',1,1,'2026-12-04 23:37:00','2026-12-04 23:37:00',NULL,'{\"ar\":{\"title\":\"البيانات واستخدامها\",\"content\":{\"text\":\"تُستخدم بيانات الحساب للتعريف بالمستخدم وإدارة تسجيل الدخول. وتُستخدم بيانات المسافرين التي تقدمها لإرسال طلب الحجز وإصدار التذكرة عند اعتمادها. لا تدخل بيانات الدفع بالبطاقات إلى نماذج الحجز في المنصة. يمكن طلب المساعدة عبر قنوات الاتصال المنشورة.\"}},\"en\":{\"title\":\"Data and its use\",\"content\":{\"text\":\"Account information is used to identify users and manage sign-in. Passenger details are used to submit a booking request and issue a ticket when approved. Card payment details are not entered into the platform booking forms. You can request help through the published contact channels.\"}}}'),(16,5,'hero','شروط استخدام واضحة','Clear terms of use','{\"text\":\"يرجى مراجعة هذه الإرشادات قبل إرسال طلب الحجز.\",\"btn_text\":\"\",\"btn_link\":\"#\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}',0,1,'2026-12-04 23:37:00','2026-12-04 23:37:00',NULL,'{\"ar\":{\"title\":\"شروط استخدام واضحة\",\"content\":{\"text\":\"يرجى مراجعة هذه الإرشادات قبل إرسال طلب الحجز.\",\"btn_text\":\"\",\"btn_link\":\"#\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}},\"en\":{\"title\":\"Clear terms of use\",\"content\":{\"text\":\"Please review these guidelines before submitting a booking request.\",\"btn_text\":\"\",\"btn_link\":\"#\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}}}'),(17,5,'text','استخدام المنصة','Using the platform','{\"text\":\"تُعرض الرحلات وفق البيانات المنشورة في النظام، وقد تتغير حالة المقاعد أو الأسعار قبل تأكيد الحجز. يتحمل المستخدم مسؤولية دقة بيانات المسافرين المدخلة. إرسال طلب الحجز لا يعني تأكيده؛ راجع حالة الطلب والتذكرة من حسابك واتبع تعليمات شركة النقل.\"}',1,1,'2026-12-04 23:37:00','2026-12-04 23:37:00',NULL,'{\"ar\":{\"title\":\"استخدام المنصة\",\"content\":{\"text\":\"تُعرض الرحلات وفق البيانات المنشورة في النظام، وقد تتغير حالة المقاعد أو الأسعار قبل تأكيد الحجز. يتحمل المستخدم مسؤولية دقة بيانات المسافرين المدخلة. إرسال طلب الحجز لا يعني تأكيده؛ راجع حالة الطلب والتذكرة من حسابك واتبع تعليمات شركة النقل.\"}},\"en\":{\"title\":\"Using the platform\",\"content\":{\"text\":\"Trips are displayed from data published in the system; seat availability or fares may change before a booking is confirmed. Users are responsible for accurate passenger information. Submitting a booking request does not itself confirm the booking. Check your account for request and ticket status and follow the transport company instructions.\"}}}'),(18,6,'hero','مركز المطورين وواجهة API','Developer center and API','{\"text\":\"دليل التكامل الفعلي للقراءة عن الرحلات وتنفيذ عمليات الحجز المصرح بها.\",\"btn_text\":\"\",\"btn_link\":\"#\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}',0,1,'2026-12-04 23:37:00','2026-12-04 23:37:00',NULL,'{\"ar\":{\"title\":\"مركز المطورين وواجهة API\",\"content\":{\"text\":\"دليل التكامل الفعلي للقراءة عن الرحلات وتنفيذ عمليات الحجز المصرح بها.\",\"btn_text\":\"\",\"btn_link\":\"#\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}},\"en\":{\"title\":\"Developer center and API\",\"content\":{\"text\":\"Practical integration documentation for reading trips and submitting authorized bookings.\",\"btn_text\":\"\",\"btn_link\":\"#\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}}}'),(19,6,'html','مسارات API','API routes','{\"html\":\"<section class=\\\"developer-section\\\"><div class=\\\"developer-section-head\\\"><span>القراءة العامة<\\/span><h2>مسارات API المتاحة<\\/h2><\\/div><div class=\\\"developer-table-wrap\\\"><table class=\\\"developer-table\\\"><thead><tr><th>المورد<\\/th><th>الطريقة والمسار<\\/th><th>الغرض<\\/th><\\/tr><\\/thead><tbody><tr><td>حالة الخدمة<\\/td><td>GET ?route=health<\\/td><td>حالة API وإصدارها.<\\/td><\\/tr><tr><td>الدول والمدن<\\/td><td>GET ?route=countries \\/ cities<\\/td><td>الدول والمدن النشطة.<\\/td><\\/tr><tr><td>الشركات والمسارات<\\/td><td>GET ?route=companies \\/ routes<\\/td><td>الشركات والمسارات المنشورة.<\\/td><\\/tr><tr><td>الرحلات القادمة<\\/td><td>GET ?route=trips\\/upcoming&amp;limit=20<\\/td><td>حتى 50 رحلة مفتوحة وقادمة.<\\/td><\\/tr><tr><td>البحث<\\/td><td>GET ?route=trips\\/search<\\/td><td>استخدم origin_city_id وdestination_city_id وdate=YYYY-MM-DD وbus_type اختياري.<\\/td><\\/tr><tr><td>تفاصيل الرحلة والمقاعد<\\/td><td>GET ?route=trips\\/ID و trips\\/ID\\/seats<\\/td><td>تفاصيل الرحلة والمقاعد المتاحة للمقطع.<\\/td><\\/tr><\\/tbody><\\/table><\\/div><p class=\\\"developer-note\\\">عنوان API الأساسي: <code>api\\/v1\\/index.php<\\/code>. أرسل ترويسة <code>Accept: application\\/json<\\/code> واقرأ غلاف success وdata من الاستجابة.<\\/p><\\/section>\"}',1,1,'2026-12-04 23:37:00','2026-12-04 23:37:00',NULL,'{\"ar\":{\"title\":\"مسارات API\",\"content\":{\"html\":\"<section class=\\\"developer-section\\\"><div class=\\\"developer-section-head\\\"><span>القراءة العامة<\\/span><h2>مسارات API المتاحة<\\/h2><\\/div><div class=\\\"developer-table-wrap\\\"><table class=\\\"developer-table\\\"><thead><tr><th>المورد<\\/th><th>الطريقة والمسار<\\/th><th>الغرض<\\/th><\\/tr><\\/thead><tbody><tr><td>حالة الخدمة<\\/td><td>GET ?route=health<\\/td><td>حالة API وإصدارها.<\\/td><\\/tr><tr><td>الدول والمدن<\\/td><td>GET ?route=countries \\/ cities<\\/td><td>الدول والمدن النشطة.<\\/td><\\/tr><tr><td>الشركات والمسارات<\\/td><td>GET ?route=companies \\/ routes<\\/td><td>الشركات والمسارات المنشورة.<\\/td><\\/tr><tr><td>الرحلات القادمة<\\/td><td>GET ?route=trips\\/upcoming&amp;limit=20<\\/td><td>حتى 50 رحلة مفتوحة وقادمة.<\\/td><\\/tr><tr><td>البحث<\\/td><td>GET ?route=trips\\/search<\\/td><td>استخدم origin_city_id وdestination_city_id وdate=YYYY-MM-DD وbus_type اختياري.<\\/td><\\/tr><tr><td>تفاصيل الرحلة والمقاعد<\\/td><td>GET ?route=trips\\/ID و trips\\/ID\\/seats<\\/td><td>تفاصيل الرحلة والمقاعد المتاحة للمقطع.<\\/td><\\/tr><\\/tbody><\\/table><\\/div><p class=\\\"developer-note\\\">عنوان API الأساسي: <code>api\\/v1\\/index.php<\\/code>. أرسل ترويسة <code>Accept: application\\/json<\\/code> واقرأ غلاف success وdata من الاستجابة.<\\/p><\\/section>\"}},\"en\":{\"title\":\"API routes\",\"content\":{\"html\":\"<section class=\\\"developer-section\\\"><div class=\\\"developer-section-head\\\"><span>Public reads<\\/span><h2>Available API routes<\\/h2><\\/div><div class=\\\"developer-table-wrap\\\"><table class=\\\"developer-table\\\"><thead><tr><th>Resource<\\/th><th>Method and route<\\/th><th>Purpose<\\/th><\\/tr><\\/thead><tbody><tr><td>Health<\\/td><td>GET ?route=health<\\/td><td>API status and version.<\\/td><\\/tr><tr><td>Countries and cities<\\/td><td>GET ?route=countries \\/ cities<\\/td><td>Active countries and cities.<\\/td><\\/tr><tr><td>Companies and routes<\\/td><td>GET ?route=companies \\/ routes<\\/td><td>Published companies and routes.<\\/td><\\/tr><tr><td>Upcoming trips<\\/td><td>GET ?route=trips\\/upcoming&amp;limit=20<\\/td><td>Up to 50 open, upcoming trips.<\\/td><\\/tr><tr><td>Search<\\/td><td>GET ?route=trips\\/search<\\/td><td>Use origin_city_id, destination_city_id, date=YYYY-MM-DD, and optional bus_type.<\\/td><\\/tr><tr><td>Trip and seat details<\\/td><td>GET ?route=trips\\/ID and trips\\/ID\\/seats<\\/td><td>Trip details and seats available for a segment.<\\/td><\\/tr><\\/tbody><\\/table><\\/div><p class=\\\"developer-note\\\">API base URL: <code>api\\/v1\\/index.php<\\/code>. Send <code>Accept: application\\/json<\\/code> and read the success and data response envelope.<\\/p><\\/section>\"}}}'),(20,6,'html','المصادقة','Authentication','{\"html\":\"<section class=\\\"developer-section\\\"><div class=\\\"developer-section-head\\\"><span>المصادقة<\\/span><h2>الجلسة ورمز Bearer<\\/h2><\\/div><div class=\\\"developer-grid-two\\\"><article class=\\\"developer-card\\\"><h3>جلسة الموقع وCSRF<\\/h3><p>العمليات المعدّلة تتطلب مستخدماً مصادقاً ورمز CSRF صالحاً في ترويسة <code>X-CSRF-Token<\\/code>. احصل على الرمز من جلسة الموقع ولا تضع أسرار الخادم في تطبيق المتصفح.<\\/p><\\/article><article class=\\\"developer-card\\\"><h3>Bearer Token<\\/h3><p>تُرسل الرموز التي يصدرها النظام في ترويسة Authorization. يخزن الخادم بصمة الرمز ولا يعرض الرمز كاملاً مرة أخرى.<\\/p><pre><code>Authorization: Bearer YOUR_API_TOKEN\\nAccept: application\\/json<\\/code><\\/pre><\\/article><\\/div><p>تُرفض الطلبات غير المصرح بها برمز HTTP مناسب ورسالة عامة، ولا ينبغي اعتبار إخفاء عناصر الواجهة بديلاً عن تحقق الخادم.<\\/p><\\/section>\"}',2,1,'2026-12-04 23:37:00','2026-12-04 23:37:00',NULL,'{\"ar\":{\"title\":\"المصادقة\",\"content\":{\"html\":\"<section class=\\\"developer-section\\\"><div class=\\\"developer-section-head\\\"><span>المصادقة<\\/span><h2>الجلسة ورمز Bearer<\\/h2><\\/div><div class=\\\"developer-grid-two\\\"><article class=\\\"developer-card\\\"><h3>جلسة الموقع وCSRF<\\/h3><p>العمليات المعدّلة تتطلب مستخدماً مصادقاً ورمز CSRF صالحاً في ترويسة <code>X-CSRF-Token<\\/code>. احصل على الرمز من جلسة الموقع ولا تضع أسرار الخادم في تطبيق المتصفح.<\\/p><\\/article><article class=\\\"developer-card\\\"><h3>Bearer Token<\\/h3><p>تُرسل الرموز التي يصدرها النظام في ترويسة Authorization. يخزن الخادم بصمة الرمز ولا يعرض الرمز كاملاً مرة أخرى.<\\/p><pre><code>Authorization: Bearer YOUR_API_TOKEN\\nAccept: application\\/json<\\/code><\\/pre><\\/article><\\/div><p>تُرفض الطلبات غير المصرح بها برمز HTTP مناسب ورسالة عامة، ولا ينبغي اعتبار إخفاء عناصر الواجهة بديلاً عن تحقق الخادم.<\\/p><\\/section>\"}},\"en\":{\"title\":\"Authentication\",\"content\":{\"html\":\"<section class=\\\"developer-section\\\"><div class=\\\"developer-section-head\\\"><span>Authentication<\\/span><h2>Sessions and bearer tokens<\\/h2><\\/div><div class=\\\"developer-grid-two\\\"><article class=\\\"developer-card\\\"><h3>Site session and CSRF<\\/h3><p>Mutating operations require an authenticated user and a valid CSRF token in the <code>X-CSRF-Token<\\/code> header. Obtain the token from the site session and never expose server secrets in a browser application.<\\/p><\\/article><article class=\\\"developer-card\\\"><h3>Bearer token<\\/h3><p>Tokens issued by the system are sent in the Authorization header. The server stores a token hash and does not reveal the full token again.<\\/p><pre><code>Authorization: Bearer YOUR_API_TOKEN\\nAccept: application\\/json<\\/code><\\/pre><\\/article><\\/div><p>Unauthorized requests receive an appropriate HTTP status and a generic message. Hiding interface elements is never a replacement for server-side authorization.<\\/p><\\/section>\"}}}'),(21,6,'html','إنشاء الحجز','Create a booking','{\"html\":\"<section class=\\\"developer-section\\\"><div class=\\\"developer-section-head\\\"><span>الحجز<\\/span><h2>إنشاء الحجز والتحقق من البيانات<\\/h2><\\/div><p>تتطلب عملية إنشاء الحجز حساباً مصادقاً وCSRF صالحاً. الحقول تشمل trip_id وsegment_id وseats وpassengers وقناة الدفع المسموحة. يعيد الخادم التحقق من الرحلة والمقطع والمقاعد والسعر والعملة؛ لا تعتمد على السعر المرسل من العميل.<\\/p><pre><code>POST ?route=bookings\\nContent-Type: application\\/json\\nX-CSRF-Token: CSRF_FROM_SESSION\\n\\n{\\n  \\\"trip_id\\\": 123,\\n  \\\"segment_id\\\": 456,\\n  \\\"seats\\\": [\\\"A1\\\"],\\n  \\\"passengers\\\": [{\\n    \\\"full_name_ar\\\": \\\"اسم المسافر\\\",\\n    \\\"gender\\\": \\\"male\\\",\\n    \\\"phone\\\": \\\"رقم الهاتف\\\"\\n  }],\\n  \\\"payment_channel\\\": \\\"company\\\"\\n}<\\/code><\\/pre><p>يقفل الخادم مخزون المقاعد داخل معاملة ويرفض الحجز المكرر أو المقعد غير المتاح. إلغاء الحجز عملية مصادق عليها وتخضع لحالة الحجز والصلاحيات.<\\/p><\\/section>\"}',3,1,'2026-12-04 23:37:00','2026-12-04 23:37:00',NULL,'{\"ar\":{\"title\":\"إنشاء الحجز\",\"content\":{\"html\":\"<section class=\\\"developer-section\\\"><div class=\\\"developer-section-head\\\"><span>الحجز<\\/span><h2>إنشاء الحجز والتحقق من البيانات<\\/h2><\\/div><p>تتطلب عملية إنشاء الحجز حساباً مصادقاً وCSRF صالحاً. الحقول تشمل trip_id وsegment_id وseats وpassengers وقناة الدفع المسموحة. يعيد الخادم التحقق من الرحلة والمقطع والمقاعد والسعر والعملة؛ لا تعتمد على السعر المرسل من العميل.<\\/p><pre><code>POST ?route=bookings\\nContent-Type: application\\/json\\nX-CSRF-Token: CSRF_FROM_SESSION\\n\\n{\\n  \\\"trip_id\\\": 123,\\n  \\\"segment_id\\\": 456,\\n  \\\"seats\\\": [\\\"A1\\\"],\\n  \\\"passengers\\\": [{\\n    \\\"full_name_ar\\\": \\\"اسم المسافر\\\",\\n    \\\"gender\\\": \\\"male\\\",\\n    \\\"phone\\\": \\\"رقم الهاتف\\\"\\n  }],\\n  \\\"payment_channel\\\": \\\"company\\\"\\n}<\\/code><\\/pre><p>يقفل الخادم مخزون المقاعد داخل معاملة ويرفض الحجز المكرر أو المقعد غير المتاح. إلغاء الحجز عملية مصادق عليها وتخضع لحالة الحجز والصلاحيات.<\\/p><\\/section>\"}},\"en\":{\"title\":\"Create a booking\",\"content\":{\"html\":\"<section class=\\\"developer-section\\\"><div class=\\\"developer-section-head\\\"><span>Bookings<\\/span><h2>Create a booking and validate data<\\/h2><\\/div><p>Booking creation requires an authenticated account and a valid CSRF token. Fields include trip_id, segment_id, seats, passengers, and an allowed payment channel. The server revalidates the trip, segment, seats, price, and currency; never trust a price supplied by the client.<\\/p><pre><code>POST ?route=bookings\\nContent-Type: application\\/json\\nX-CSRF-Token: CSRF_FROM_SESSION\\n\\n{\\n  \\\"trip_id\\\": 123,\\n  \\\"segment_id\\\": 456,\\n  \\\"seats\\\": [\\\"A1\\\"],\\n  \\\"passengers\\\": [{\\n    \\\"full_name_ar\\\": \\\"Passenger name\\\",\\n    \\\"gender\\\": \\\"male\\\",\\n    \\\"phone\\\": \\\"Phone number\\\"\\n  }],\\n  \\\"payment_channel\\\": \\\"company\\\"\\n}<\\/code><\\/pre><p>The server locks seat inventory in a transaction and rejects duplicate bookings or unavailable seats. Cancellation is authenticated and subject to booking state and permissions.<\\/p><\\/section>\"}}}'),(22,6,'html','الأمان والأخطاء','Security and errors','{\"html\":\"<section class=\\\"developer-section\\\"><div class=\\\"developer-section-head\\\"><span>الأمان والاستجابة<\\/span><h2>أكواد الخطأ وحدود التكامل<\\/h2><\\/div><div class=\\\"developer-table-wrap\\\"><table class=\\\"developer-table\\\"><thead><tr><th>HTTP<\\/th><th>المعنى<\\/th><th>التصرف<\\/th><\\/tr><\\/thead><tbody><tr><td>401<\\/td><td>UNAUTHORIZED<\\/td><td>سجّل الدخول أو جدّد الاعتماد.<\\/td><\\/tr><tr><td>403<\\/td><td>FORBIDDEN<\\/td><td>تحقق من صلاحيات المستخدم.<\\/td><\\/tr><tr><td>404<\\/td><td>NOT_FOUND<\\/td><td>المورد غير موجود.<\\/td><\\/tr><tr><td>409<\\/td><td>SEAT_NOT_AVAILABLE<\\/td><td>أعد تحميل مخزون المقاعد.<\\/td><\\/tr><tr><td>422<\\/td><td>VALIDATION_ERROR<\\/td><td>راجع الحقول المرسلة.<\\/td><\\/tr><tr><td>429<\\/td><td>RATE_LIMITED<\\/td><td>خفّض معدل المحاولات.<\\/td><\\/tr><tr><td>500<\\/td><td>INTERNAL_SERVER_ERROR<\\/td><td>أعد المحاولة لاحقاً دون كشف تفاصيل داخلية.<\\/td><\\/tr><\\/tbody><\\/table><\\/div><p>استخدم HTTPS في الإنتاج، واحفظ الرموز على Backend آمن، ولا ترسل بيانات البطاقة إلى API. لا تتوفر حالياً Webhooks عامة لشركات النقل أو لوحة مفاتيح API مستقلة للشركات.<\\/p><\\/section>\"}',4,1,'2026-12-04 23:37:00','2026-12-04 23:37:00',NULL,'{\"ar\":{\"title\":\"الأمان والأخطاء\",\"content\":{\"html\":\"<section class=\\\"developer-section\\\"><div class=\\\"developer-section-head\\\"><span>الأمان والاستجابة<\\/span><h2>أكواد الخطأ وحدود التكامل<\\/h2><\\/div><div class=\\\"developer-table-wrap\\\"><table class=\\\"developer-table\\\"><thead><tr><th>HTTP<\\/th><th>المعنى<\\/th><th>التصرف<\\/th><\\/tr><\\/thead><tbody><tr><td>401<\\/td><td>UNAUTHORIZED<\\/td><td>سجّل الدخول أو جدّد الاعتماد.<\\/td><\\/tr><tr><td>403<\\/td><td>FORBIDDEN<\\/td><td>تحقق من صلاحيات المستخدم.<\\/td><\\/tr><tr><td>404<\\/td><td>NOT_FOUND<\\/td><td>المورد غير موجود.<\\/td><\\/tr><tr><td>409<\\/td><td>SEAT_NOT_AVAILABLE<\\/td><td>أعد تحميل مخزون المقاعد.<\\/td><\\/tr><tr><td>422<\\/td><td>VALIDATION_ERROR<\\/td><td>راجع الحقول المرسلة.<\\/td><\\/tr><tr><td>429<\\/td><td>RATE_LIMITED<\\/td><td>خفّض معدل المحاولات.<\\/td><\\/tr><tr><td>500<\\/td><td>INTERNAL_SERVER_ERROR<\\/td><td>أعد المحاولة لاحقاً دون كشف تفاصيل داخلية.<\\/td><\\/tr><\\/tbody><\\/table><\\/div><p>استخدم HTTPS في الإنتاج، واحفظ الرموز على Backend آمن، ولا ترسل بيانات البطاقة إلى API. لا تتوفر حالياً Webhooks عامة لشركات النقل أو لوحة مفاتيح API مستقلة للشركات.<\\/p><\\/section>\"}},\"en\":{\"title\":\"Security and errors\",\"content\":{\"html\":\"<section class=\\\"developer-section\\\"><div class=\\\"developer-section-head\\\"><span>Security and responses<\\/span><h2>Error codes and integration notes<\\/h2><\\/div><div class=\\\"developer-table-wrap\\\"><table class=\\\"developer-table\\\"><thead><tr><th>HTTP<\\/th><th>Meaning<\\/th><th>Action<\\/th><\\/tr><\\/thead><tbody><tr><td>401<\\/td><td>UNAUTHORIZED<\\/td><td>Sign in or renew credentials.<\\/td><\\/tr><tr><td>403<\\/td><td>FORBIDDEN<\\/td><td>Check user permissions.<\\/td><\\/tr><tr><td>404<\\/td><td>NOT_FOUND<\\/td><td>The resource does not exist.<\\/td><\\/tr><tr><td>409<\\/td><td>SEAT_NOT_AVAILABLE<\\/td><td>Reload seat inventory.<\\/td><\\/tr><tr><td>422<\\/td><td>VALIDATION_ERROR<\\/td><td>Review submitted fields.<\\/td><\\/tr><tr><td>429<\\/td><td>RATE_LIMITED<\\/td><td>Reduce request frequency.<\\/td><\\/tr><tr><td>500<\\/td><td>INTERNAL_SERVER_ERROR<\\/td><td>Retry later without exposing internal details.<\\/td><\\/tr><\\/tbody><\\/table><\\/div><p>Use HTTPS in production, keep tokens in a secure backend, and never send card data to this API. Public transport-company webhooks and a standalone company API-key portal are not currently available.<\\/p><\\/section>\"}}}'),(23,7,'hero','مرجع المطور السريع','Quick developer reference','{\"text\":\"استخدم مركز المطورين للحصول على شرح المصادقة وتدفق الحجز الكامل.\",\"btn_text\":\"مركز المطورين\",\"btn_link\":\"developers.php\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}',0,1,'2026-12-04 23:37:00','2026-12-04 23:37:00',NULL,'{\"ar\":{\"title\":\"مرجع المطور السريع\",\"content\":{\"text\":\"استخدم مركز المطورين للحصول على شرح المصادقة وتدفق الحجز الكامل.\",\"btn_text\":\"مركز المطورين\",\"btn_link\":\"developers.php\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}},\"en\":{\"title\":\"Quick developer reference\",\"content\":{\"text\":\"Use the developer center for authentication details and the complete booking flow.\",\"btn_text\":\"Developer center\",\"btn_link\":\"developers.php\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}}}'),(24,7,'html','مسارات القراءة العامة','Public read routes','{\"html\":\"<section class=\\\"developer-section\\\"><div class=\\\"developer-section-head\\\"><span>القراءة العامة<\\/span><h2>مسارات API المتاحة<\\/h2><\\/div><div class=\\\"developer-table-wrap\\\"><table class=\\\"developer-table\\\"><thead><tr><th>المورد<\\/th><th>الطريقة والمسار<\\/th><th>الغرض<\\/th><\\/tr><\\/thead><tbody><tr><td>حالة الخدمة<\\/td><td>GET ?route=health<\\/td><td>حالة API وإصدارها.<\\/td><\\/tr><tr><td>الدول والمدن<\\/td><td>GET ?route=countries \\/ cities<\\/td><td>الدول والمدن النشطة.<\\/td><\\/tr><tr><td>الشركات والمسارات<\\/td><td>GET ?route=companies \\/ routes<\\/td><td>الشركات والمسارات المنشورة.<\\/td><\\/tr><tr><td>الرحلات القادمة<\\/td><td>GET ?route=trips\\/upcoming&amp;limit=20<\\/td><td>حتى 50 رحلة مفتوحة وقادمة.<\\/td><\\/tr><tr><td>البحث<\\/td><td>GET ?route=trips\\/search<\\/td><td>استخدم origin_city_id وdestination_city_id وdate=YYYY-MM-DD وbus_type اختياري.<\\/td><\\/tr><tr><td>تفاصيل الرحلة والمقاعد<\\/td><td>GET ?route=trips\\/ID و trips\\/ID\\/seats<\\/td><td>تفاصيل الرحلة والمقاعد المتاحة للمقطع.<\\/td><\\/tr><\\/tbody><\\/table><\\/div><p class=\\\"developer-note\\\">عنوان API الأساسي: <code>api\\/v1\\/index.php<\\/code>. أرسل ترويسة <code>Accept: application\\/json<\\/code> واقرأ غلاف success وdata من الاستجابة.<\\/p><\\/section>\"}',1,1,'2026-12-04 23:37:00','2026-12-04 23:37:00',NULL,'{\"ar\":{\"title\":\"مسارات القراءة العامة\",\"content\":{\"html\":\"<section class=\\\"developer-section\\\"><div class=\\\"developer-section-head\\\"><span>القراءة العامة<\\/span><h2>مسارات API المتاحة<\\/h2><\\/div><div class=\\\"developer-table-wrap\\\"><table class=\\\"developer-table\\\"><thead><tr><th>المورد<\\/th><th>الطريقة والمسار<\\/th><th>الغرض<\\/th><\\/tr><\\/thead><tbody><tr><td>حالة الخدمة<\\/td><td>GET ?route=health<\\/td><td>حالة API وإصدارها.<\\/td><\\/tr><tr><td>الدول والمدن<\\/td><td>GET ?route=countries \\/ cities<\\/td><td>الدول والمدن النشطة.<\\/td><\\/tr><tr><td>الشركات والمسارات<\\/td><td>GET ?route=companies \\/ routes<\\/td><td>الشركات والمسارات المنشورة.<\\/td><\\/tr><tr><td>الرحلات القادمة<\\/td><td>GET ?route=trips\\/upcoming&amp;limit=20<\\/td><td>حتى 50 رحلة مفتوحة وقادمة.<\\/td><\\/tr><tr><td>البحث<\\/td><td>GET ?route=trips\\/search<\\/td><td>استخدم origin_city_id وdestination_city_id وdate=YYYY-MM-DD وbus_type اختياري.<\\/td><\\/tr><tr><td>تفاصيل الرحلة والمقاعد<\\/td><td>GET ?route=trips\\/ID و trips\\/ID\\/seats<\\/td><td>تفاصيل الرحلة والمقاعد المتاحة للمقطع.<\\/td><\\/tr><\\/tbody><\\/table><\\/div><p class=\\\"developer-note\\\">عنوان API الأساسي: <code>api\\/v1\\/index.php<\\/code>. أرسل ترويسة <code>Accept: application\\/json<\\/code> واقرأ غلاف success وdata من الاستجابة.<\\/p><\\/section>\"}},\"en\":{\"title\":\"Public read routes\",\"content\":{\"html\":\"<section class=\\\"developer-section\\\"><div class=\\\"developer-section-head\\\"><span>Public reads<\\/span><h2>Available API routes<\\/h2><\\/div><div class=\\\"developer-table-wrap\\\"><table class=\\\"developer-table\\\"><thead><tr><th>Resource<\\/th><th>Method and route<\\/th><th>Purpose<\\/th><\\/tr><\\/thead><tbody><tr><td>Health<\\/td><td>GET ?route=health<\\/td><td>API status and version.<\\/td><\\/tr><tr><td>Countries and cities<\\/td><td>GET ?route=countries \\/ cities<\\/td><td>Active countries and cities.<\\/td><\\/tr><tr><td>Companies and routes<\\/td><td>GET ?route=companies \\/ routes<\\/td><td>Published companies and routes.<\\/td><\\/tr><tr><td>Upcoming trips<\\/td><td>GET ?route=trips\\/upcoming&amp;limit=20<\\/td><td>Up to 50 open, upcoming trips.<\\/td><\\/tr><tr><td>Search<\\/td><td>GET ?route=trips\\/search<\\/td><td>Use origin_city_id, destination_city_id, date=YYYY-MM-DD, and optional bus_type.<\\/td><\\/tr><tr><td>Trip and seat details<\\/td><td>GET ?route=trips\\/ID and trips\\/ID\\/seats<\\/td><td>Trip details and seats available for a segment.<\\/td><\\/tr><\\/tbody><\\/table><\\/div><p class=\\\"developer-note\\\">API base URL: <code>api\\/v1\\/index.php<\\/code>. Send <code>Accept: application\\/json<\\/code> and read the success and data response envelope.<\\/p><\\/section>\"}}}'),(25,7,'text','تنسيق الاستجابة','Response format','{\"text\":\"تعيد الواجهة استجابة JSON تتضمن success وmessage وdata. تعامل مع رمز HTTP ومع قيمة success قبل استخدام البيانات، واعرض رسالة مناسبة عند تعذر الطلب.\"}',2,1,'2026-12-04 23:37:00','2026-12-04 23:37:00',NULL,'{\"ar\":{\"title\":\"تنسيق الاستجابة\",\"content\":{\"text\":\"تعيد الواجهة استجابة JSON تتضمن success وmessage وdata. تعامل مع رمز HTTP ومع قيمة success قبل استخدام البيانات، واعرض رسالة مناسبة عند تعذر الطلب.\"}},\"en\":{\"title\":\"Response format\",\"content\":{\"text\":\"The API returns JSON with success, message, and data. Check both the HTTP status and success value before using the response, and show a suitable message when a request fails.\"}}}'),(26,8,'hero','إجابات تساعدك على السفر','Answers to help you travel','{\"text\":\"راجع أكثر الأسئلة شيوعاً حول البحث والحجز.\",\"btn_text\":\"\",\"btn_link\":\"#\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}',0,1,'2026-12-04 23:37:00','2026-12-04 23:37:00',NULL,'{\"ar\":{\"title\":\"إجابات تساعدك على السفر\",\"content\":{\"text\":\"راجع أكثر الأسئلة شيوعاً حول البحث والحجز.\",\"btn_text\":\"\",\"btn_link\":\"#\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}},\"en\":{\"title\":\"Answers to help you travel\",\"content\":{\"text\":\"Find answers to common questions about searching and booking.\",\"btn_text\":\"\",\"btn_link\":\"#\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}}}'),(27,8,'faq','أسئلة وأجوبة','Questions and answers','{\"items\":[{\"question\":\"كيف أبحث عن رحلة؟\",\"answer\":\"اختر مدينة الانطلاق والوصول وتاريخ السفر، ثم اضغط بحث لمراجعة النتائج المتاحة.\"},{\"question\":\"هل إرسال الطلب يؤكد الحجز؟\",\"answer\":\"لا، تابع حالة الطلب من حسابك حتى يظهر تأكيد الحجز أو التذكرة.\"},{\"question\":\"كيف أرى المقاعد المتاحة؟\",\"answer\":\"افتح الرحلة المناسبة وانتقل إلى اختيار المقاعد لعرض الحالة الحالية.\"}]}',1,1,'2026-12-04 23:37:00','2026-12-04 23:37:00',NULL,'{\"ar\":{\"title\":\"أسئلة وأجوبة\",\"content\":{\"items\":[{\"question\":\"كيف أبحث عن رحلة؟\",\"answer\":\"اختر مدينة الانطلاق والوصول وتاريخ السفر، ثم اضغط بحث لمراجعة النتائج المتاحة.\"},{\"question\":\"هل إرسال الطلب يؤكد الحجز؟\",\"answer\":\"لا، تابع حالة الطلب من حسابك حتى يظهر تأكيد الحجز أو التذكرة.\"},{\"question\":\"كيف أرى المقاعد المتاحة؟\",\"answer\":\"افتح الرحلة المناسبة وانتقل إلى اختيار المقاعد لعرض الحالة الحالية.\"}]}},\"en\":{\"title\":\"Questions and answers\",\"content\":{\"items\":[{\"question\":\"How do I search for a trip?\",\"answer\":\"Choose your departure city, destination, and travel date, then search to review available results.\"},{\"question\":\"Does submitting a request confirm a booking?\",\"answer\":\"No. Follow the request in your account until a booking confirmation or ticket is issued.\"},{\"question\":\"How can I see available seats?\",\"answer\":\"Open a trip and continue to seat selection to view current availability.\"}]}}}'),(28,9,'hero','أدوات عملية لرحلتك القادمة','Helpful tools for your next trip','{\"text\":\"كل ما تحتاجه للانتقال من البحث إلى متابعة الحجز.\",\"btn_text\":\"\",\"btn_link\":\"#\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}',0,1,'2026-12-04 23:37:00','2026-12-04 23:37:00',NULL,'{\"ar\":{\"title\":\"أدوات عملية لرحلتك القادمة\",\"content\":{\"text\":\"كل ما تحتاجه للانتقال من البحث إلى متابعة الحجز.\",\"btn_text\":\"\",\"btn_link\":\"#\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}},\"en\":{\"title\":\"Helpful tools for your next trip\",\"content\":{\"text\":\"Everything you need from search through booking follow-up.\",\"btn_text\":\"\",\"btn_link\":\"#\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}}}'),(29,9,'services','مميزات المنصة','Platform features','{\"items\":[{\"icon\":\"bi-search\",\"title\":\"البحث عن الرحلات\",\"description\":\"صفّ النتائج حسب المسار وتاريخ السفر ونوع الباص.\"},{\"icon\":\"bi-bus-front\",\"title\":\"معلومات الرحلة\",\"description\":\"راجع بيانات الشركة والوقت والسعر قبل الاختيار.\"},{\"icon\":\"bi-person-check\",\"title\":\"إدارة الحجوزات\",\"description\":\"تابع حالة الطلب والتذاكر من حسابك.\"}]}',1,1,'2026-12-04 23:37:00','2026-12-04 23:37:00',NULL,'{\"ar\":{\"title\":\"مميزات المنصة\",\"content\":{\"items\":[{\"icon\":\"bi-search\",\"title\":\"البحث عن الرحلات\",\"description\":\"صفّ النتائج حسب المسار وتاريخ السفر ونوع الباص.\"},{\"icon\":\"bi-bus-front\",\"title\":\"معلومات الرحلة\",\"description\":\"راجع بيانات الشركة والوقت والسعر قبل الاختيار.\"},{\"icon\":\"bi-person-check\",\"title\":\"إدارة الحجوزات\",\"description\":\"تابع حالة الطلب والتذاكر من حسابك.\"}]}},\"en\":{\"title\":\"Platform features\",\"content\":{\"items\":[{\"icon\":\"bi-search\",\"title\":\"Trip search\",\"description\":\"Find options by route, travel date, and bus type.\"},{\"icon\":\"bi-bus-front\",\"title\":\"Trip information\",\"description\":\"Review company, schedule, and fare details before choosing.\"},{\"icon\":\"bi-person-check\",\"title\":\"Booking management\",\"description\":\"Follow request status and tickets in your account.\"}]}}}');
/*!40000 ALTER TABLE `cms_sections` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `cms_settings`
--

DROP TABLE IF EXISTS `cms_settings`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `cms_settings` (
  `setting_key` varchar(60) NOT NULL,
  `setting_value` text DEFAULT NULL,
  `updated_by` bigint(20) unsigned DEFAULT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`setting_key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `cms_settings`
--

LOCK TABLES `cms_settings` WRITE;
/*!40000 ALTER TABLE `cms_settings` DISABLE KEYS */;
INSERT INTO `cms_settings` VALUES ('content_schema_version','2026.12.26.2',NULL,'2026-12-26 04:01:14'),('disabled_page_behavior','404',1,'2026-12-04 22:50:25'),('schema_version','2026.12.26.2',NULL,'2026-12-27 22:22:42');
/*!40000 ALTER TABLE `cms_settings` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `companies`
--

DROP TABLE IF EXISTS `companies`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `companies` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `legal_name` varchar(180) NOT NULL,
  `trade_name` varchar(180) NOT NULL,
  `logo_path` varchar(500) DEFAULT NULL,
  `cover_image_path` varchar(500) DEFAULT NULL,
  `country_id` bigint(20) unsigned NOT NULL,
  `city_id` bigint(20) unsigned DEFAULT NULL,
  `address` varchar(500) DEFAULT NULL,
  `latitude` decimal(10,7) DEFAULT NULL,
  `longitude` decimal(10,7) DEFAULT NULL,
  `phone` varchar(32) DEFAULT NULL,
  `email` varchar(190) DEFAULT NULL,
  `base_currency_id` bigint(20) unsigned NOT NULL,
  `manager_user_id` bigint(20) unsigned DEFAULT NULL,
  `status` enum('active','suspended') NOT NULL DEFAULT 'active',
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `idx_companies_country_status` (`country_id`,`status`),
  KEY `fk_companies_currency` (`base_currency_id`),
  KEY `fk_companies_city` (`city_id`),
  KEY `idx_companies_manager` (`manager_user_id`),
  CONSTRAINT `fk_companies_city` FOREIGN KEY (`city_id`) REFERENCES `cities` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_companies_country` FOREIGN KEY (`country_id`) REFERENCES `countries` (`id`),
  CONSTRAINT `fk_companies_currency` FOREIGN KEY (`base_currency_id`) REFERENCES `currencies` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=5 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `companies`
--

LOCK TABLES `companies` WRITE;
/*!40000 ALTER TABLE `companies` DISABLE KEYS */;
INSERT INTO `companies` VALUES (1,'شركة النور اليمنية للنقل والسياحة','شركة النور للنقل','uploads/companies/noor/logo.png','uploads/companies/noor/cover.png',1,1,'صنعاء، الجمهورية اليمنية',NULL,NULL,'+967 1 234 567','support@noor-transport.local',1,NULL,'suspended','2026-08-26 19:36:29','2026-08-31 17:57:54'),(2,'شركة المصتدر','شركة المتصدار','uploads/companies/2/logo.png','uploads/companies/2/cover.jpg',1,1,NULL,NULL,NULL,NULL,NULL,1,59,'active','2026-08-26 20:24:10','2026-12-29 00:42:28'),(3,'شركة ترحيب','شركة ترحيب','uploads/companies/3/logo.jpg',NULL,1,1,NULL,NULL,NULL,NULL,NULL,1,NULL,'active','2026-08-31 17:57:48','2026-08-31 17:59:23'),(4,'شركة العاديات السريعة','شركة العاديات السريعة','uploads/companies/4/logo.jpg','uploads/companies/4/cover.jpg',2,7,NULL,NULL,NULL,'05',NULL,1,NULL,'active','2026-09-06 07:36:47','2026-09-06 07:36:47');
/*!40000 ALTER TABLE `companies` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `company_cities`
--

DROP TABLE IF EXISTS `company_cities`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `company_cities` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` bigint(20) unsigned NOT NULL,
  `city_id` bigint(20) unsigned NOT NULL,
  `status` enum('active','frozen') NOT NULL DEFAULT 'active',
  `updated_by_user_id` bigint(20) unsigned DEFAULT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_company_city` (`company_id`,`city_id`),
  KEY `fk_cc_city` (`city_id`),
  CONSTRAINT `fk_cc_city` FOREIGN KEY (`city_id`) REFERENCES `cities` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_cc_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `company_cities`
--

LOCK TABLES `company_cities` WRITE;
/*!40000 ALTER TABLE `company_cities` DISABLE KEYS */;
/*!40000 ALTER TABLE `company_cities` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `company_currencies`
--

DROP TABLE IF EXISTS `company_currencies`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `company_currencies` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` bigint(20) unsigned NOT NULL,
  `currency_id` bigint(20) unsigned NOT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `is_default` tinyint(1) NOT NULL DEFAULT 0,
  `exchange_rate` decimal(18,8) DEFAULT NULL,
  `updated_by_user_id` bigint(20) unsigned DEFAULT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_company_currency` (`company_id`,`currency_id`),
  KEY `fk_ccur_currency` (`currency_id`),
  CONSTRAINT `fk_ccur_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_ccur_currency` FOREIGN KEY (`currency_id`) REFERENCES `currencies` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=11 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `company_currencies`
--

LOCK TABLES `company_currencies` WRITE;
/*!40000 ALTER TABLE `company_currencies` DISABLE KEYS */;
INSERT INTO `company_currencies` VALUES (1,1,1,1,1,1.00000000,NULL,'2026-12-20 01:52:47'),(2,2,1,1,1,1.00000000,NULL,'2026-12-20 01:52:47'),(3,3,1,1,1,1.00000000,NULL,'2026-12-20 01:52:47'),(4,4,1,1,1,1.00000000,NULL,'2026-12-20 01:52:47'),(10,4,4,1,0,NULL,NULL,'2026-12-20 04:11:47');
/*!40000 ALTER TABLE `company_currencies` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `company_exchange_rate_logs`
--

DROP TABLE IF EXISTS `company_exchange_rate_logs`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `company_exchange_rate_logs` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` bigint(20) unsigned NOT NULL,
  `currency_id` bigint(20) unsigned NOT NULL,
  `old_rate` decimal(18,8) DEFAULT NULL,
  `new_rate` decimal(18,8) DEFAULT NULL,
  `changed_by_user_id` bigint(20) unsigned DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `idx_cerl_company` (`company_id`,`currency_id`,`created_at`),
  KEY `fk_cerl_currency` (`currency_id`),
  CONSTRAINT `fk_cerl_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_cerl_currency` FOREIGN KEY (`currency_id`) REFERENCES `currencies` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `company_exchange_rate_logs`
--

LOCK TABLES `company_exchange_rate_logs` WRITE;
/*!40000 ALTER TABLE `company_exchange_rate_logs` DISABLE KEYS */;
/*!40000 ALTER TABLE `company_exchange_rate_logs` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `company_fee_policies`
--

DROP TABLE IF EXISTS `company_fee_policies`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `company_fee_policies` (
  `company_id` bigint(20) unsigned NOT NULL,
  `cancellation_fee_percent` decimal(6,3) NOT NULL DEFAULT 0.000,
  `cancellation_fee_fixed` decimal(14,2) NOT NULL DEFAULT 0.00,
  `modification_fee_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `route_change_fee_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `allow_cancel` tinyint(1) NOT NULL DEFAULT 1,
  `allow_modify` tinyint(1) NOT NULL DEFAULT 1,
  `allow_route_change` tinyint(1) NOT NULL DEFAULT 1,
  `cancel_min_hours_before` int(11) NOT NULL DEFAULT 0,
  `modify_min_hours_before` int(11) NOT NULL DEFAULT 0,
  `terms_ar` varchar(1200) DEFAULT NULL,
  `updated_by_user_id` bigint(20) unsigned DEFAULT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `allow_reschedule` tinyint(1) NOT NULL DEFAULT 1,
  `reschedule_fee_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `reschedule_min_hours_before` int(11) NOT NULL DEFAULT 0,
  `policy_name` varchar(191) DEFAULT NULL,
  `policy_description` varchar(1000) DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `effective_from` datetime DEFAULT NULL,
  `effective_to` datetime DEFAULT NULL,
  `currency_id` bigint(20) unsigned DEFAULT NULL,
  `min_penalty` decimal(14,2) NOT NULL DEFAULT 0.00,
  `max_penalty` decimal(14,2) DEFAULT NULL,
  `requires_approval` tinyint(1) NOT NULL DEFAULT 0,
  `notes_ar` varchar(1000) DEFAULT NULL,
  `free_period_hours` int(11) NOT NULL DEFAULT 0,
  `free_period_unit` enum('hours','days') NOT NULL DEFAULT 'hours',
  `cancel_calc_method` enum('percent','fixed','both') NOT NULL DEFAULT 'both',
  `allow_modify_count` int(11) NOT NULL DEFAULT 0,
  `modify_last_hours_before` int(11) NOT NULL DEFAULT 0,
  `route_change_last_hours_before` int(11) NOT NULL DEFAULT 0,
  `no_show_enabled` tinyint(1) NOT NULL DEFAULT 0,
  `no_show_fee_percent` decimal(6,3) NOT NULL DEFAULT 0.000,
  `no_show_fee_fixed` decimal(14,2) NOT NULL DEFAULT 0.00,
  `no_show_non_refundable_percent` decimal(6,3) NOT NULL DEFAULT 0.000,
  `no_show_requires_approval` tinyint(1) NOT NULL DEFAULT 0,
  `refund_enabled` tinyint(1) NOT NULL DEFAULT 0,
  `refund_period_hours` int(11) NOT NULL DEFAULT 0,
  `refund_fee_percent` decimal(6,3) NOT NULL DEFAULT 0.000,
  `refund_fee_fixed` decimal(14,2) NOT NULL DEFAULT 0.00,
  `refund_min_fee` decimal(14,2) NOT NULL DEFAULT 0.00,
  `refund_max_fee` decimal(14,2) DEFAULT NULL,
  `refund_requires_approval` tinyint(1) NOT NULL DEFAULT 0,
  `refund_method` varchar(191) DEFAULT NULL,
  `refund_processing_days` int(11) NOT NULL DEFAULT 0,
  PRIMARY KEY (`company_id`),
  KEY `fk_cfp_user` (`updated_by_user_id`),
  CONSTRAINT `fk_cfp_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_cfp_user` FOREIGN KEY (`updated_by_user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `company_fee_policies`
--

LOCK TABLES `company_fee_policies` WRITE;
/*!40000 ALTER TABLE `company_fee_policies` DISABLE KEYS */;
/*!40000 ALTER TABLE `company_fee_policies` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `company_financial_settings`
--

DROP TABLE IF EXISTS `company_financial_settings`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `company_financial_settings` (
  `company_id` bigint(20) unsigned NOT NULL,
  `settlement_cycle_days` smallint(5) unsigned NOT NULL DEFAULT 7,
  `payment_due_days` smallint(5) unsigned NOT NULL DEFAULT 0,
  `credit_limit_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `allow_agent_credit` tinyint(1) NOT NULL DEFAULT 0,
  `notes_ar` varchar(500) DEFAULT NULL,
  `updated_by_user_id` bigint(20) unsigned DEFAULT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`company_id`),
  KEY `fk_company_fin_settings_user` (`updated_by_user_id`),
  CONSTRAINT `fk_company_fin_settings_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_company_fin_settings_user` FOREIGN KEY (`updated_by_user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `company_financial_settings`
--

LOCK TABLES `company_financial_settings` WRITE;
/*!40000 ALTER TABLE `company_financial_settings` DISABLE KEYS */;
/*!40000 ALTER TABLE `company_financial_settings` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `company_images`
--

DROP TABLE IF EXISTS `company_images`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `company_images` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` bigint(20) unsigned NOT NULL,
  `image_path` varchar(500) NOT NULL,
  `image_order` tinyint(3) unsigned NOT NULL,
  `status` enum('active','inactive') NOT NULL DEFAULT 'active',
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_company_image_order` (`company_id`,`image_order`),
  KEY `idx_company_images_status_order` (`company_id`,`status`,`image_order`),
  CONSTRAINT `fk_company_images_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=18 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `company_images`
--

LOCK TABLES `company_images` WRITE;
/*!40000 ALTER TABLE `company_images` DISABLE KEYS */;
INSERT INTO `company_images` VALUES (1,1,'uploads/companies/noor/gallery-1.png',1,'active','2026-08-26 19:36:29','2026-08-26 19:36:29'),(2,1,'uploads/companies/noor/gallery-2.png',2,'active','2026-08-26 19:36:29','2026-08-26 19:36:29'),(3,2,'uploads/companies/2/gallery/image-1.jpg',1,'active','2026-08-26 20:36:50','2026-08-26 20:36:50'),(4,2,'uploads/companies/2/gallery/image-2.jpg',2,'active','2026-08-26 20:36:51','2026-08-26 20:36:51'),(5,2,'uploads/companies/2/gallery/image-3.jpg',3,'active','2026-08-26 20:36:52','2026-08-26 20:36:52'),(6,2,'uploads/companies/2/gallery/image-4.jpg',4,'active','2026-08-26 20:36:53','2026-08-26 20:36:53'),(7,2,'uploads/companies/2/gallery/image-5.jpg',5,'active','2026-08-26 20:36:53','2026-08-26 20:36:53'),(8,2,'uploads/companies/2/gallery/image-6.jpg',6,'active','2026-08-26 20:36:54','2026-08-26 20:36:54'),(9,3,'uploads/companies/3/gallery/image-1.jpg',1,'active','2026-08-31 17:58:30','2026-08-31 17:58:30'),(10,3,'uploads/companies/3/gallery/image-2.jpg',2,'active','2026-08-31 17:58:30','2026-08-31 17:58:30'),(11,3,'uploads/companies/3/gallery/image-3.jpg',3,'active','2026-08-31 17:58:31','2026-08-31 17:58:31'),(12,3,'uploads/companies/3/gallery/image-4.jpg',4,'active','2026-08-31 17:58:31','2026-08-31 17:58:31'),(13,3,'uploads/companies/3/gallery/image-5.jpg',5,'active','2026-08-31 17:58:32','2026-08-31 17:58:32'),(14,3,'uploads/companies/3/gallery/image-6.jpg',6,'active','2026-08-31 17:58:32','2026-08-31 17:58:32'),(15,4,'uploads/companies/4/gallery/image-1.jpg',1,'active','2026-09-06 07:36:48','2026-09-06 07:36:48'),(16,4,'uploads/companies/4/gallery/image-2.jpg',2,'active','2026-09-06 07:36:48','2026-09-06 07:36:48'),(17,4,'uploads/companies/4/gallery/image-3.jpg',3,'active','2026-09-06 07:36:48','2026-09-06 07:36:48');
/*!40000 ALTER TABLE `company_images` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `company_role_permissions`
--

DROP TABLE IF EXISTS `company_role_permissions`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `company_role_permissions` (
  `company_id` bigint(20) unsigned NOT NULL,
  `role_id` bigint(20) unsigned NOT NULL,
  `permission_id` bigint(20) unsigned NOT NULL,
  `granted_by` bigint(20) unsigned DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`company_id`,`role_id`,`permission_id`),
  KEY `idx_crp_role` (`role_id`),
  KEY `idx_crp_permission` (`permission_id`),
  CONSTRAINT `fk_crp_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_crp_permission` FOREIGN KEY (`permission_id`) REFERENCES `permissions` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_crp_role` FOREIGN KEY (`role_id`) REFERENCES `roles` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `company_role_permissions`
--

LOCK TABLES `company_role_permissions` WRITE;
/*!40000 ALTER TABLE `company_role_permissions` DISABLE KEYS */;
/*!40000 ALTER TABLE `company_role_permissions` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `company_settlements`
--

DROP TABLE IF EXISTS `company_settlements`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `company_settlements` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` bigint(20) unsigned NOT NULL,
  `agent_id` bigint(20) unsigned DEFAULT NULL,
  `currency_id` bigint(20) unsigned NOT NULL,
  `total_sales` decimal(14,2) NOT NULL DEFAULT 0.00,
  `total_commissions` decimal(14,2) NOT NULL DEFAULT 0.00,
  `total_paid` decimal(14,2) NOT NULL DEFAULT 0.00,
  `outstanding_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `period_start` date NOT NULL,
  `period_end` date NOT NULL,
  `settled_at` datetime DEFAULT NULL,
  `status` enum('draft','settled','cancelled') NOT NULL DEFAULT 'draft',
  `created_by_user_id` bigint(20) unsigned DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `fk_settlements_company` (`company_id`),
  KEY `fk_settlements_agent` (`agent_id`),
  KEY `fk_settlements_currency` (`currency_id`),
  KEY `fk_settlements_user` (`created_by_user_id`),
  CONSTRAINT `fk_settlements_agent` FOREIGN KEY (`agent_id`) REFERENCES `agents` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_settlements_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_settlements_currency` FOREIGN KEY (`currency_id`) REFERENCES `currencies` (`id`),
  CONSTRAINT `fk_settlements_user` FOREIGN KEY (`created_by_user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `company_settlements`
--

LOCK TABLES `company_settlements` WRITE;
/*!40000 ALTER TABLE `company_settlements` DISABLE KEYS */;
/*!40000 ALTER TABLE `company_settlements` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `company_users`
--

DROP TABLE IF EXISTS `company_users`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `company_users` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` bigint(20) unsigned NOT NULL,
  `user_id` bigint(20) unsigned NOT NULL,
  `employee_code` varchar(64) DEFAULT NULL,
  `status` enum('active','suspended') NOT NULL DEFAULT 'active',
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_company_user` (`company_id`,`user_id`),
  KEY `fk_company_users_user` (`user_id`),
  CONSTRAINT `fk_company_users_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_company_users_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=8 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `company_users`
--

LOCK TABLES `company_users` WRITE;
/*!40000 ALTER TABLE `company_users` DISABLE KEYS */;
INSERT INTO `company_users` VALUES (6,2,54,NULL,'active','2026-12-20 01:42:46'),(7,2,59,NULL,'active','2026-12-29 00:42:28');
/*!40000 ALTER TABLE `company_users` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `contact_branches`
--

DROP TABLE IF EXISTS `contact_branches`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `contact_branches` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `name_ar` varchar(180) NOT NULL,
  `address_ar` varchar(500) DEFAULT NULL,
  `phone` varchar(60) DEFAULT NULL,
  `whatsapp` varchar(60) DEFAULT NULL,
  `email` varchar(180) DEFAULT NULL,
  `map_url` varchar(1000) DEFAULT NULL,
  `latitude` decimal(10,7) DEFAULT NULL,
  `longitude` decimal(10,7) DEFAULT NULL,
  `hours_ar` varchar(500) DEFAULT NULL,
  `status` enum('active','inactive') NOT NULL DEFAULT 'active',
  `sort_order` smallint(6) NOT NULL DEFAULT 0,
  `created_by` bigint(20) unsigned DEFAULT NULL,
  `updated_by` bigint(20) unsigned DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `idx_contact_branches_status_order` (`status`,`sort_order`,`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `contact_branches`
--

LOCK TABLES `contact_branches` WRITE;
/*!40000 ALTER TABLE `contact_branches` DISABLE KEYS */;
/*!40000 ALTER TABLE `contact_branches` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `contact_channels`
--

DROP TABLE IF EXISTS `contact_channels`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `contact_channels` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `type` varchar(40) NOT NULL,
  `title_ar` varchar(160) NOT NULL,
  `value` varchar(500) NOT NULL,
  `description_ar` varchar(500) DEFAULT NULL,
  `icon` varchar(80) DEFAULT NULL,
  `sort_order` smallint(6) NOT NULL DEFAULT 0,
  `status` enum('active','inactive') NOT NULL DEFAULT 'active',
  `created_by` bigint(20) unsigned DEFAULT NULL,
  `updated_by` bigint(20) unsigned DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `idx_contact_channels_status_order` (`status`,`sort_order`,`id`),
  KEY `fk_contact_channels_created_by` (`created_by`),
  KEY `fk_contact_channels_updated_by` (`updated_by`),
  CONSTRAINT `fk_contact_channels_created_by` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_contact_channels_updated_by` FOREIGN KEY (`updated_by`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `contact_channels`
--

LOCK TABLES `contact_channels` WRITE;
/*!40000 ALTER TABLE `contact_channels` DISABLE KEYS */;
INSERT INTO `contact_channels` VALUES (1,'phone','الهاتف','+967 770105284','الدعم والحجوزات من 08:00 إلى 20:00','bi-telephone',1,'active',NULL,1,'2026-08-26 19:36:29','2026-12-04 22:26:46'),(2,'whatsapp','واتساب','+967773656316','رسائل سريعة لخدمة العملاء','bi-whatsapp',2,'active',NULL,1,'2026-08-26 19:36:29','2026-12-04 22:27:18'),(3,'email','البريد الإلكتروني','support@rihla.local','نستقبل استفساراتكم وطلبات الدعم','bi-envelope',3,'active',NULL,NULL,'2026-08-26 19:36:29','2026-08-26 19:36:29'),(4,'location','موقع المكتب','صنعاء، الجمهورية اليمنية','مكتب خدمة العملاء الرئيسي','bi-geo-alt',4,'inactive',NULL,NULL,'2026-08-26 19:36:29','2026-08-26 19:36:29'),(5,'hours','ساعات العمل','يوميًا 08:00 — 20:00','عدا العطلات الرسمية','bi-clock',5,'active',NULL,NULL,'2026-08-26 19:36:29','2026-08-26 19:36:29');
/*!40000 ALTER TABLE `contact_channels` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `contact_messages`
--

DROP TABLE IF EXISTS `contact_messages`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `contact_messages` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `full_name` varchar(120) NOT NULL,
  `phone` varchar(40) NOT NULL,
  `email` varchar(190) NOT NULL,
  `subject` varchar(180) NOT NULL,
  `message` text NOT NULL,
  `status` enum('new','in_progress','resolved','failed','cancelled') NOT NULL DEFAULT 'new',
  `ip_address` varchar(45) DEFAULT NULL,
  `user_agent` varchar(500) DEFAULT NULL,
  `read_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `idx_contact_messages_status_created` (`status`,`created_at`),
  KEY `idx_contact_messages_email` (`email`)
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `contact_messages`
--

LOCK TABLES `contact_messages` WRITE;
/*!40000 ALTER TABLE `contact_messages` DISABLE KEYS */;
INSERT INTO `contact_messages` VALUES (1,'MOHAMED M. AL-GHAZALI','+967770105284','mahumad7733@gmail.com','9ن98','ن98وخز','new','::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36',NULL,'2026-12-10 23:33:33','2026-12-10 23:33:33');
/*!40000 ALTER TABLE `contact_messages` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `countries`
--

DROP TABLE IF EXISTS `countries`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `countries` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `code` char(2) NOT NULL,
  `name_ar` varchar(120) NOT NULL,
  `phone_code` varchar(10) DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `code` (`code`)
) ENGINE=InnoDB AUTO_INCREMENT=5 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `countries`
--

LOCK TABLES `countries` WRITE;
/*!40000 ALTER TABLE `countries` DISABLE KEYS */;
INSERT INTO `countries` VALUES (1,'YE','اليمن','+967',1,'2026-08-26 19:36:29'),(2,'SR','السعودي','+966',1,'2026-08-26 20:43:09'),(3,'JJ','الامارت','+965',1,'2026-08-26 20:49:01'),(4,'ZZ','دولة اختبار نهائية','+999',1,'2026-08-26 21:31:00');
/*!40000 ALTER TABLE `countries` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `currencies`
--

DROP TABLE IF EXISTS `currencies`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `currencies` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `code` char(3) NOT NULL,
  `name_ar` varchar(120) NOT NULL,
  `symbol_ar` varchar(16) NOT NULL,
  `decimal_places` tinyint(3) unsigned NOT NULL DEFAULT 2,
  `is_default` tinyint(1) NOT NULL DEFAULT 0,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `code` (`code`)
) ENGINE=InnoDB AUTO_INCREMENT=7 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `currencies`
--

LOCK TABLES `currencies` WRITE;
/*!40000 ALTER TABLE `currencies` DISABLE KEYS */;
INSERT INTO `currencies` VALUES (1,'YER','الريال اليمني','ر.ي',0,1,1,'2026-08-26 19:36:29'),(3,'SER','ريال سعودي','ر.س',2,0,0,'2026-09-06 07:38:09'),(4,'SAR','الريال السعودي','ر.س',2,0,1,'2026-12-02 00:04:04');
/*!40000 ALTER TABLE `currencies` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `customers`
--

DROP TABLE IF EXISTS `customers`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `customers` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `user_id` bigint(20) unsigned NOT NULL,
  `country_id` bigint(20) unsigned NOT NULL,
  `city_id` bigint(20) unsigned DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `user_id` (`user_id`),
  KEY `fk_customers_country` (`country_id`),
  KEY `fk_customers_city` (`city_id`),
  CONSTRAINT `fk_customers_city` FOREIGN KEY (`city_id`) REFERENCES `cities` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_customers_country` FOREIGN KEY (`country_id`) REFERENCES `countries` (`id`),
  CONSTRAINT `fk_customers_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=52 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `customers`
--

LOCK TABLES `customers` WRITE;
/*!40000 ALTER TABLE `customers` DISABLE KEYS */;
INSERT INTO `customers` VALUES (4,5,1,1,'2026-08-26 22:25:28'),(6,9,1,1,'2026-08-26 22:15:48'),(8,11,1,1,'2026-08-26 23:10:33'),(9,13,1,1,'2026-08-27 18:28:21'),(10,14,1,4,'2026-09-06 07:42:34'),(16,27,1,1,'2026-12-10 23:04:10'),(17,30,1,1,'2026-12-14 02:39:05'),(18,31,1,1,'2026-12-14 11:34:02'),(20,33,1,1,'2026-12-14 23:09:03'),(31,52,1,1,'2026-12-17 01:36:48'),(32,53,2,9,'2026-12-18 23:21:21'),(37,64,2,9,'2026-12-29 01:28:52');
/*!40000 ALTER TABLE `customers` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `design_themes`
--

DROP TABLE IF EXISTS `design_themes`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `design_themes` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `surface` varchar(32) NOT NULL COMMENT 'public|admin|agent|company|customer',
  `name` varchar(160) NOT NULL,
  `status` enum('draft','published','archived') NOT NULL DEFAULT 'draft',
  `tokens` longtext NOT NULL,
  `note` varchar(255) DEFAULT NULL,
  `based_on` bigint(20) unsigned DEFAULT NULL,
  `created_by` bigint(20) unsigned DEFAULT NULL,
  `updated_by` bigint(20) unsigned DEFAULT NULL,
  `published_by` bigint(20) unsigned DEFAULT NULL,
  `published_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `idx_design_surface_status` (`surface`,`status`),
  KEY `idx_design_surface_created` (`surface`,`created_at`)
) ENGINE=InnoDB AUTO_INCREMENT=14 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `design_themes`
--

LOCK TABLES `design_themes` WRITE;
/*!40000 ALTER TABLE `design_themes` DISABLE KEYS */;
INSERT INTO `design_themes` VALUES (1,'public','الافتراضي — الموقع العام','archived','{}','النسخة الأساسية عند التنصيب',NULL,NULL,NULL,NULL,'2026-12-27 22:45:32','2026-12-27 22:45:32','2026-12-27 22:46:42'),(2,'admin','الافتراضي — لوحة الإدارة','published','{}','النسخة الأساسية عند التنصيب',NULL,NULL,NULL,NULL,'2026-12-27 22:45:32','2026-12-27 22:45:32','2026-12-27 22:45:32'),(3,'agent','الافتراضي — لوحة الوكيل','published','{}','النسخة الأساسية عند التنصيب',NULL,NULL,NULL,NULL,'2026-12-27 22:45:32','2026-12-27 22:45:32','2026-12-27 22:45:32'),(4,'company','الافتراضي — لوحة شركة النقل','published','{}','النسخة الأساسية عند التنصيب',NULL,NULL,NULL,NULL,'2026-12-27 22:45:32','2026-12-27 22:45:32','2026-12-27 22:45:32'),(5,'customer','الافتراضي — واجهة العميل','published','{}','النسخة الأساسية عند التنصيب',NULL,NULL,NULL,NULL,'2026-12-27 22:45:32','2026-12-27 22:45:32','2026-12-27 22:45:32'),(6,'public','الموقع العام — مسودة','archived','{\"color_primary\":\"#112233\",\"radius_card\":\"8px\"}','اختبار ذاتي',1,1,1,1,'2026-12-27 22:46:42','2026-12-27 22:46:42','2026-12-27 22:46:42'),(7,'public','الموقع العام — مسودة','draft','[]','استعادة من إصدار #1',6,1,1,NULL,NULL,'2026-12-27 22:46:42','2026-12-27 22:46:42'),(8,'public','الموقع العام — مسودة','archived','[]','إرجاع إلى الافتراضي بعد الاختبار',6,1,1,1,'2026-12-27 22:46:42','2026-12-27 22:46:42','2026-12-27 22:47:24'),(9,'public','الموقع العام — مسودة','archived','{\"color_primary\":\"#112233\",\"radius_card\":\"8px\"}','اختبار ذاتي',8,1,1,1,'2026-12-27 22:47:24','2026-12-27 22:47:24','2026-12-27 22:47:24'),(10,'public','الموقع العام — مسودة','draft','[]','استعادة من إصدار #1',9,1,1,NULL,NULL,'2026-12-27 22:47:24','2026-12-27 22:47:24'),(11,'public','الموقع العام — مسودة','published','[]','إرجاع إلى الافتراضي بعد الاختبار',9,1,29,29,'2026-12-27 23:23:19','2026-12-27 22:47:24','2026-12-27 23:23:19');
/*!40000 ALTER TABLE `design_themes` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `drivers`
--

DROP TABLE IF EXISTS `drivers`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `drivers` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` bigint(20) unsigned NOT NULL,
  `full_name` varchar(180) NOT NULL,
  `phone` varchar(40) DEFAULT NULL,
  `license_number` varchar(80) DEFAULT NULL,
  `notes` varchar(255) DEFAULT NULL,
  `status` enum('active','inactive') NOT NULL DEFAULT 'active',
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `idx_drivers_company` (`company_id`,`status`,`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `drivers`
--

LOCK TABLES `drivers` WRITE;
/*!40000 ALTER TABLE `drivers` DISABLE KEYS */;
/*!40000 ALTER TABLE `drivers` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `exchange_rates`
--

DROP TABLE IF EXISTS `exchange_rates`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `exchange_rates` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `base_currency_id` bigint(20) unsigned NOT NULL,
  `quote_currency_id` bigint(20) unsigned NOT NULL,
  `rate` decimal(18,8) NOT NULL,
  `effective_at` datetime NOT NULL,
  `expires_at` datetime DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_by` bigint(20) unsigned DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `idx_exchange_pair_date` (`base_currency_id`,`quote_currency_id`,`effective_at`),
  KEY `fk_exchange_quote_currency` (`quote_currency_id`),
  KEY `fk_exchange_created_by` (`created_by`),
  CONSTRAINT `fk_exchange_base_currency` FOREIGN KEY (`base_currency_id`) REFERENCES `currencies` (`id`),
  CONSTRAINT `fk_exchange_created_by` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_exchange_quote_currency` FOREIGN KEY (`quote_currency_id`) REFERENCES `currencies` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `exchange_rates`
--

LOCK TABLES `exchange_rates` WRITE;
/*!40000 ALTER TABLE `exchange_rates` DISABLE KEYS */;
/*!40000 ALTER TABLE `exchange_rates` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `expenses`
--

DROP TABLE IF EXISTS `expenses`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `expenses` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` bigint(20) unsigned NOT NULL,
  `currency_id` bigint(20) unsigned NOT NULL,
  `account_id` bigint(20) unsigned DEFAULT NULL,
  `amount` decimal(14,2) NOT NULL,
  `exchange_rate` decimal(18,8) DEFAULT NULL,
  `base_amount` decimal(18,2) DEFAULT NULL,
  `category_ar` varchar(160) NOT NULL,
  `description_ar` varchar(500) DEFAULT NULL,
  `expense_date` date NOT NULL,
  `recorded_by_user_id` bigint(20) unsigned DEFAULT NULL,
  `status` enum('posted','reversed') NOT NULL DEFAULT 'posted',
  `posted_at` datetime DEFAULT NULL,
  `reversed_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `fk_expenses_company` (`company_id`),
  KEY `fk_expenses_currency` (`currency_id`),
  KEY `fk_expenses_user` (`recorded_by_user_id`),
  KEY `fk_expenses_account` (`account_id`),
  CONSTRAINT `fk_expenses_account` FOREIGN KEY (`account_id`) REFERENCES `accounts` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_expenses_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_expenses_currency` FOREIGN KEY (`currency_id`) REFERENCES `currencies` (`id`),
  CONSTRAINT `fk_expenses_user` FOREIGN KEY (`recorded_by_user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `expenses`
--

LOCK TABLES `expenses` WRITE;
/*!40000 ALTER TABLE `expenses` DISABLE KEYS */;
/*!40000 ALTER TABLE `expenses` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_expenses_fx_snapshot` BEFORE INSERT ON `expenses`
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
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `fee_policy_tiers`
--

DROP TABLE IF EXISTS `fee_policy_tiers`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `fee_policy_tiers` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `scope` enum('platform','company') NOT NULL DEFAULT 'platform',
  `company_id` bigint(20) unsigned DEFAULT NULL,
  `request_type` enum('cancel','modify','route_change','time_change','reschedule','no_show','refund') NOT NULL,
  `position` int(11) NOT NULL DEFAULT 0,
  `hours_from` decimal(8,2) DEFAULT NULL COMMENT 'الحد الأدنى للساعات المتبقية (شامل)',
  `hours_to` decimal(8,2) DEFAULT NULL COMMENT 'الحد الأعلى للساعات المتبقية (غير شامل)، NULL = بلا نهاية',
  `calc_method` enum('percent','fixed','free') NOT NULL DEFAULT 'percent',
  `fee_percent` decimal(6,3) NOT NULL DEFAULT 0.000,
  `fee_fixed` decimal(14,2) NOT NULL DEFAULT 0.00,
  `is_free` tinyint(1) NOT NULL DEFAULT 0,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `notes_ar` varchar(500) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `idx_fee_tiers_lookup` (`scope`,`company_id`,`request_type`,`is_active`,`position`),
  KEY `fk_fee_tier_company` (`company_id`),
  CONSTRAINT `fk_fee_tier_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `fee_policy_tiers`
--

LOCK TABLES `fee_policy_tiers` WRITE;
/*!40000 ALTER TABLE `fee_policy_tiers` DISABLE KEYS */;
/*!40000 ALTER TABLE `fee_policy_tiers` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `google_auth_settings`
--

DROP TABLE IF EXISTS `google_auth_settings`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `google_auth_settings` (
  `id` tinyint(3) unsigned NOT NULL,
  `enabled` tinyint(1) NOT NULL DEFAULT 0,
  `registration_enabled` tinyint(1) NOT NULL DEFAULT 1,
  `auto_link_by_email` tinyint(1) NOT NULL DEFAULT 1,
  `require_email_verified` tinyint(1) NOT NULL DEFAULT 1,
  `otp_for_new_device` tinyint(1) NOT NULL DEFAULT 0,
  `default_role_code` varchar(40) NOT NULL DEFAULT 'customer',
  `link_locked_message` varchar(255) DEFAULT NULL,
  `show_web` tinyint(1) NOT NULL DEFAULT 1,
  `show_web_login` tinyint(1) NOT NULL DEFAULT 1,
  `show_web_register` tinyint(1) NOT NULL DEFAULT 1,
  `show_app` tinyint(1) NOT NULL DEFAULT 1,
  `button_order` tinyint(3) unsigned NOT NULL DEFAULT 10,
  `button_text_ar` varchar(80) NOT NULL DEFAULT 'المتابعة باستخدام Google',
  `button_text_en` varchar(80) NOT NULL DEFAULT 'Continue with Google',
  `web_client_id` varchar(255) DEFAULT NULL,
  `android_client_id` varchar(255) DEFAULT NULL,
  `ios_client_id` varchar(255) DEFAULT NULL,
  `client_secret_ciphertext` text DEFAULT NULL,
  `hosted_domain` varchar(190) DEFAULT NULL,
  `allowed_redirect_uris` text DEFAULT NULL,
  `application_package_name` varchar(190) DEFAULT NULL,
  `android_sha1` varchar(120) DEFAULT NULL,
  `android_sha256` varchar(120) DEFAULT NULL,
  `last_test_at` datetime DEFAULT NULL,
  `last_test_status` varchar(20) DEFAULT NULL,
  `last_test_message` varchar(500) DEFAULT NULL,
  `updated_by` bigint(20) unsigned DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `google_auth_settings`
--

LOCK TABLES `google_auth_settings` WRITE;
/*!40000 ALTER TABLE `google_auth_settings` DISABLE KEYS */;
INSERT INTO `google_auth_settings` VALUES (1,0,1,1,1,0,'customer',NULL,1,1,1,1,10,'المتابعة باستخدام Google','Continue with Google',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,1,'2026-12-29 01:00:31','2026-12-29 01:32:11');
/*!40000 ALTER TABLE `google_auth_settings` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `google_login_logs`
--

DROP TABLE IF EXISTS `google_login_logs`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `google_login_logs` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `user_id` bigint(20) unsigned DEFAULT NULL,
  `provider` varchar(40) NOT NULL DEFAULT 'google',
  `provider_sub` varchar(190) DEFAULT NULL,
  `email` varchar(190) DEFAULT NULL,
  `event` varchar(40) NOT NULL,
  `outcome` varchar(20) NOT NULL,
  `reason` varchar(190) DEFAULT NULL,
  `ip_address` varchar(64) DEFAULT NULL,
  `user_agent` varchar(255) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `idx_google_logs_user` (`user_id`),
  KEY `idx_google_logs_created` (`created_at`),
  KEY `idx_google_logs_event` (`event`)
) ENGINE=InnoDB AUTO_INCREMENT=13 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `google_login_logs`
--

LOCK TABLES `google_login_logs` WRITE;
/*!40000 ALTER TABLE `google_login_logs` DISABLE KEYS */;
/*!40000 ALTER TABLE `google_login_logs` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `invoice_lines`
--

DROP TABLE IF EXISTS `invoice_lines`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `invoice_lines` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `invoice_id` bigint(20) unsigned NOT NULL,
  `description_ar` varchar(500) NOT NULL,
  `quantity` decimal(12,3) NOT NULL DEFAULT 1.000,
  `unit_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `line_subtotal` decimal(14,2) NOT NULL DEFAULT 0.00,
  `tax_rate` decimal(9,4) DEFAULT NULL,
  `tax_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `line_total` decimal(14,2) NOT NULL DEFAULT 0.00,
  `snapshot_json` longtext DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `fk_invoice_lines_invoice` (`invoice_id`),
  CONSTRAINT `fk_invoice_lines_invoice` FOREIGN KEY (`invoice_id`) REFERENCES `invoices` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `invoice_lines`
--

LOCK TABLES `invoice_lines` WRITE;
/*!40000 ALTER TABLE `invoice_lines` DISABLE KEYS */;
/*!40000 ALTER TABLE `invoice_lines` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `invoices`
--

DROP TABLE IF EXISTS `invoices`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `invoices` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `invoice_number` varchar(64) NOT NULL,
  `booking_id` bigint(20) unsigned DEFAULT NULL,
  `payment_id` bigint(20) unsigned DEFAULT NULL,
  `invoice_type` varchar(32) NOT NULL DEFAULT 'simplified',
  `status` varchar(32) NOT NULL DEFAULT 'draft',
  `currency_id` bigint(20) unsigned NOT NULL,
  `subtotal_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `discount_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `tax_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `total_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `tax_rate` decimal(9,4) DEFAULT NULL,
  `supplier_snapshot_json` longtext DEFAULT NULL,
  `customer_snapshot_json` longtext DEFAULT NULL,
  `zatca_uuid` varchar(160) DEFAULT NULL,
  `zatca_status` varchar(64) DEFAULT NULL,
  `issued_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `invoice_number` (`invoice_number`),
  UNIQUE KEY `uq_invoices_payment` (`payment_id`),
  KEY `idx_invoices_booking_date` (`booking_id`,`created_at`),
  KEY `fk_invoices_payment` (`payment_id`),
  KEY `fk_invoices_currency` (`currency_id`),
  CONSTRAINT `fk_invoices_booking` FOREIGN KEY (`booking_id`) REFERENCES `bookings` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_invoices_currency` FOREIGN KEY (`currency_id`) REFERENCES `currencies` (`id`),
  CONSTRAINT `fk_invoices_payment` FOREIGN KEY (`payment_id`) REFERENCES `payments` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `invoices`
--

LOCK TABLES `invoices` WRITE;
/*!40000 ALTER TABLE `invoices` DISABLE KEYS */;
/*!40000 ALTER TABLE `invoices` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `languages`
--

DROP TABLE IF EXISTS `languages`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `languages` (
  `id` smallint(5) unsigned NOT NULL AUTO_INCREMENT,
  `name_ar` varchar(120) NOT NULL,
  `name_native` varchar(120) NOT NULL,
  `code` varchar(16) NOT NULL,
  `direction` enum('rtl','ltr') NOT NULL DEFAULT 'ltr',
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `is_default` tinyint(1) NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_languages_code` (`code`),
  KEY `idx_languages_active` (`is_active`,`is_default`)
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `languages`
--

LOCK TABLES `languages` WRITE;
/*!40000 ALTER TABLE `languages` DISABLE KEYS */;
INSERT INTO `languages` VALUES (1,'العربية','العربية','ar','rtl',1,1,'2026-08-27 23:10:12','2026-08-27 23:10:12'),(2,'الإنجليزية','English','en','ltr',1,0,'2026-08-27 23:10:12','2026-08-27 23:10:12');
/*!40000 ALTER TABLE `languages` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `login_attempts`
--

DROP TABLE IF EXISTS `login_attempts`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `login_attempts` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `email` varchar(190) NOT NULL,
  `ip_address` varchar(45) NOT NULL,
  `was_successful` tinyint(1) NOT NULL DEFAULT 0,
  `attempted_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `idx_login_attempts_email_ip_date` (`email`,`ip_address`,`attempted_at`)
) ENGINE=InnoDB AUTO_INCREMENT=267 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `login_attempts`
--

LOCK TABLES `login_attempts` WRITE;
/*!40000 ALTER TABLE `login_attempts` DISABLE KEYS */;
INSERT INTO `login_attempts` VALUES (7,'محمد','127.0.0.1',1,'2026-08-26 19:54:41'),(8,'محمد','::1',1,'2026-08-26 19:58:09'),(9,'محمد','::1',1,'2026-08-26 19:58:23'),(10,'محمد','192.168.0.48',1,'2026-08-26 20:33:50'),(11,'محمد','::1',1,'2026-08-26 20:37:13'),(12,'محمد','::1',1,'2026-08-26 20:41:44'),(13,'محمد','::1',1,'2026-08-26 20:45:03'),(14,'محمد','::1',1,'2026-08-26 20:49:40'),(15,'محمد','::1',1,'2026-08-26 21:30:40'),(16,'محمد','::1',1,'2026-08-26 21:38:04'),(17,'محمد','192.168.0.48',1,'2026-08-26 22:24:40'),(18,'e2e.customer.2018192@example.com','::1',0,'2026-08-26 22:26:21'),(19,'e2e.customer.2018192@example.com','::1',1,'2026-08-26 22:26:22'),(20,'محمد','::1',1,'2026-08-26 22:26:57'),(21,'e2e.customer.2018192@example.com','::1',1,'2026-08-26 22:30:34'),(22,'e2e.customer.2018192@example.com','::1',0,'2026-08-26 22:31:48'),(23,'محمد','10.158.235.1',1,'2026-08-26 20:40:27'),(24,'محمد','10.158.235.1',1,'2026-08-26 20:49:37'),(25,'محمد','10.16.114.1',1,'2026-08-26 21:27:36'),(26,'محمد','127.0.0.1',1,'2026-08-26 22:28:26'),(27,'محمد','127.0.0.1',1,'2026-08-26 22:53:10'),(28,'الغزالي','10.16.114.1',1,'2026-08-27 00:23:27'),(29,'محمد','185.97.92.116',1,'2026-08-27 08:53:33'),(30,'محمد','196.188.224.101',1,'2026-08-27 09:28:28'),(31,'محمد','31.31.191.242',0,'2026-08-27 09:37:44'),(32,'محمد','31.31.191.242',0,'2026-08-27 09:37:45'),(33,'محمد','31.31.191.242',1,'2026-08-27 09:37:56'),(34,'محمد','185.80.143.163',1,'2026-08-27 14:50:52'),(35,'محمد','185.80.143.183',1,'2026-08-27 18:35:46'),(36,'محمد','64.65.68.192',1,'2026-08-31 17:54:13'),(37,'محمد','5.163.88.186',1,'2026-09-01 21:46:22'),(38,'محمد','51.39.232.139',1,'2026-09-05 05:29:19'),(39,'محمد','51.253.247.159',1,'2026-09-05 05:43:22'),(40,'محمد','51.253.247.159',1,'2026-09-05 05:44:05'),(41,'محمد','51.253.247.159',1,'2026-09-05 05:45:51'),(42,'محمد','51.39.232.139',1,'2026-09-06 07:30:44'),(43,'محمد','51.235.91.171',1,'2026-09-06 15:58:51'),(44,'محمد','5.163.70.71',1,'2026-09-06 16:02:10'),(45,'محمد','176.16.15.27',1,'2026-09-07 11:55:49'),(46,'محمد','51.253.228.173',1,'2026-09-08 19:43:54'),(47,'محمد','110.238.41.181',1,'2026-11-28 14:42:55'),(48,'محمد','9.246.72.160',1,'2026-11-29 07:01:05'),(49,'محمد','9.246.72.160',1,'2026-11-29 07:01:30'),(50,'محمد','31.31.189.187',1,'2026-11-30 11:41:48'),(51,'محمد','::1',1,'2026-12-01 23:51:23'),(52,'محمد','::1',0,'2026-12-02 00:22:51'),(53,'محمد','::1',1,'2026-12-02 00:23:00'),(54,'محمد','::1',1,'2026-12-02 00:27:24'),(55,'محمد','::1',1,'2026-12-02 00:39:31'),(56,'محمد','::1',1,'2026-12-02 01:00:20'),(57,'محمد','::1',1,'2026-12-03 16:54:41'),(58,'محمد','::1',1,'2026-12-03 17:09:40'),(59,'admin@example.com','::1',0,'2026-12-03 21:11:46'),(60,'mohammad@rihla.local','::1',1,'2026-12-03 21:24:16'),(61,'شامخ','::1',1,'2026-12-03 22:05:48'),(62,'mohammad','::1',0,'2026-12-03 22:16:10'),(63,'mohammad@rihla.local','::1',1,'2026-12-03 22:17:17'),(64,'mohammad@rihla.local','::1',1,'2026-12-03 22:30:32'),(65,'mohammad@rihla.local','::1',1,'2026-12-03 22:46:55'),(66,'محمد','100.101.139.47',0,'2026-12-03 22:47:48'),(67,'محمد','100.101.139.47',0,'2026-12-03 22:47:55'),(68,'محمد','100.101.139.47',0,'2026-12-03 22:48:07'),(69,'محمد','100.101.139.47',0,'2026-12-03 22:48:19'),(70,'محمد','100.101.139.47',0,'2026-12-03 22:48:34'),(71,'محمد','::1',1,'2026-12-04 19:01:26'),(72,'شامخ','::1',0,'2026-12-04 19:17:21'),(73,'محمد','::1',1,'2026-12-04 19:17:53'),(74,'شامخ','::1',0,'2026-12-04 19:18:56'),(75,'محمد','::1',1,'2026-12-04 19:25:25'),(76,'محمد','::1',1,'2026-12-04 19:35:46'),(77,'محمد','::1',1,'2026-12-04 23:47:32'),(78,'محمد','::1',1,'2026-12-06 23:04:16'),(79,'محمد','::1',1,'2026-12-07 00:55:59'),(80,'محمد','::1',1,'2026-12-07 02:34:10'),(81,'محمد','::1',1,'2026-12-08 01:39:18'),(82,'محمد','::1',1,'2026-12-08 03:17:48'),(83,'محمد','::1',1,'2026-12-08 18:48:24'),(84,'محمد','100.101.139.47',1,'2026-12-08 20:59:17'),(85,'محمد','::1',1,'2026-12-08 21:13:34'),(86,'محمد','::1',1,'2026-12-08 21:28:50'),(87,'محمد','127.0.0.1',1,'2026-12-08 21:29:27'),(88,'محمد','::1',1,'2026-12-08 21:44:47'),(89,'محمد','::1',1,'2026-12-08 22:20:17'),(90,'محمد','::1',1,'2026-12-08 22:40:21'),(91,'محمد','::1',1,'2026-12-08 22:56:17'),(92,'محمد','::1',1,'2026-12-09 00:29:55'),(93,'محمد','::1',1,'2026-12-10 19:10:33'),(94,'محمد','::1',1,'2026-12-10 19:19:52'),(95,'محمد','::1',1,'2026-12-10 20:34:40'),(96,'محمد','100.101.139.47',1,'2026-12-10 21:36:57'),(97,'محمد','::1',1,'2026-12-10 21:38:06'),(98,'شامخ','::1',1,'2026-12-10 21:47:47'),(99,'qa.agent.01@example.com','::1',1,'2026-12-10 22:20:19'),(100,'شامخ','::1',1,'2026-12-10 22:41:45'),(101,'محمد','::1',1,'2026-12-10 23:32:50'),(102,'محمد','::1',1,'2026-12-10 23:32:50'),(103,'شامخ','::1',1,'2026-12-11 01:48:30'),(104,'qa_agent_01','::1',1,'2026-12-11 01:54:56'),(105,'محمد','::1',1,'2026-12-11 17:16:23'),(106,'محمد','::1',1,'2026-12-11 18:39:57'),(107,'temp.qa.admin@rihla.test','::1',1,'2026-12-11 20:16:13'),(108,'شامخ','::1',1,'2026-12-12 23:56:49'),(109,'محمد','::1',1,'2026-12-12 23:57:11'),(110,'qa_agent_01','::1',1,'2026-12-13 00:02:00'),(111,'temp.qa.admin@rihla.test','::1',1,'2026-12-13 00:21:04'),(112,'qa.agent.01@example.com','::1',1,'2026-12-13 00:41:22'),(113,'محمد','100.101.139.47',1,'2026-12-13 01:49:52'),(114,'محمد','::1',1,'2026-12-13 01:50:48'),(115,'محمد','100.101.139.47',1,'2026-12-13 02:03:16'),(116,'محمد','::1',1,'2026-12-13 02:45:50'),(117,'محمد','::1',1,'2026-12-13 03:44:54'),(118,'qa_agent_01','::1',0,'2026-12-13 03:45:25'),(119,'qa_agent_01','::1',0,'2026-12-13 03:45:40'),(120,'qa_agent_01','::1',0,'2026-12-13 03:45:51'),(121,'qa_agent_01','::1',0,'2026-12-13 03:45:53'),(122,'qa_agent_01','::1',1,'2026-12-13 03:47:05'),(123,'qa_agent_01','::1',1,'2026-12-13 04:41:03'),(124,'qa_agent_01','::1',1,'2026-12-13 04:41:03'),(125,'محمد','192.168.169.175',0,'2026-12-13 05:09:00'),(126,'محمد','192.168.169.175',0,'2026-12-13 05:09:14'),(127,'محمد','192.168.169.175',1,'2026-12-13 05:09:22'),(128,'محمد','::1',1,'2026-12-13 05:22:46'),(129,'محمد','192.168.169.175',1,'2026-12-13 05:24:45'),(130,'محمد','192.168.169.175',1,'2026-12-13 05:25:56'),(131,'محمد','192.168.169.175',1,'2026-12-13 05:26:50'),(132,'محمد','192.168.169.175',1,'2026-12-13 05:27:17'),(133,'qa_agent_01','::1',0,'2026-12-13 05:37:36'),(134,'qa_agent_01','::1',0,'2026-12-13 05:37:50'),(135,'qa_agent_01','::1',0,'2026-12-13 05:37:53'),(136,'qa_agent_01','::1',1,'2026-12-13 05:53:51'),(137,'محمد','::1',1,'2026-12-13 08:51:58'),(138,'qa_agent_01','::1',1,'2026-12-13 08:55:24'),(139,'محمد','::1',1,'2026-12-14 00:37:43'),(140,'محمد','::1',1,'2026-12-14 00:37:44'),(141,'qa_agent_01','::1',1,'2026-12-14 00:39:28'),(142,'qa_agent_01','::1',1,'2026-12-14 01:55:31'),(143,'محمد','::1',1,'2026-12-14 02:29:31'),(144,'شامخ','::1',1,'2026-12-14 03:17:09'),(145,'شامخ','::1',1,'2026-12-14 03:17:10'),(146,'محمد','100.101.139.47',1,'2026-12-14 04:30:39'),(147,'qa_agent_01','::1',0,'2026-12-14 07:46:56'),(148,'محمد','::1',1,'2026-12-14 07:47:09'),(149,'qa_agent_01','::1',1,'2026-12-14 07:48:08'),(150,'agent@example.com','::1',0,'2026-12-14 09:33:44'),(151,'agent@example.com','::1',0,'2026-12-14 09:34:48'),(152,'محمد','::1',1,'2026-12-14 11:36:49'),(153,'محمد','::1',1,'2026-12-14 12:00:42'),(154,'محمد','::1',1,'2026-12-14 23:07:42'),(155,'محمد','100.101.139.47',1,'2026-12-15 00:03:03'),(156,'محمد','::1',1,'2026-12-15 00:06:28'),(157,'شامخ','100.101.139.47',0,'2026-12-15 02:03:26'),(158,'محمد','100.101.139.47',1,'2026-12-15 02:03:44'),(159,'محمد','100.101.139.47',1,'2026-12-15 02:03:55'),(160,'محمد','100.101.139.47',1,'2026-12-15 02:04:01'),(161,'محمد','100.101.139.47',1,'2026-12-15 02:04:06'),(162,'محمد','::1',1,'2026-12-15 02:24:04'),(163,'محمد','::1',1,'2026-12-15 02:24:07'),(164,'محمد','::1',1,'2026-12-15 02:24:13'),(165,'محمد','::1',1,'2026-12-15 02:24:15'),(166,'محمد','::1',1,'2026-12-15 02:24:18'),(167,'محمد','::1',1,'2026-12-15 02:25:50'),(168,'محمد','::1',1,'2026-12-15 02:26:49'),(169,'محمد','::1',1,'2026-12-15 02:32:30'),(170,'محمد','100.101.139.47',1,'2026-12-15 02:35:20'),(171,'محمد','100.101.139.47',1,'2026-12-15 02:39:09'),(172,'محمد','100.101.139.47',1,'2026-12-15 02:39:10'),(173,'محمد','100.101.139.47',1,'2026-12-15 02:39:21'),(174,'محمد','100.101.139.47',1,'2026-12-15 02:39:22'),(175,'محمد','100.101.139.47',1,'2026-12-15 02:40:01'),(176,'محمد','100.101.139.47',1,'2026-12-15 02:41:10'),(177,'محمد','100.101.139.47',1,'2026-12-15 02:41:12'),(178,'محمد','::1',1,'2026-12-15 03:01:17'),(179,'محمد','::1',1,'2026-12-15 03:08:43'),(180,'محمد','127.0.0.1',1,'2026-12-15 03:12:51'),(181,'محمد','::1',1,'2026-12-15 22:59:07'),(182,'محمد','::1',1,'2026-12-15 22:59:09'),(183,'ww770105ww@gmail.com','100.101.139.47',1,'2026-12-15 23:45:08'),(184,'ww770105ww@gmail.com','::1',1,'2026-12-15 23:50:12'),(185,'محمد','::1',1,'2026-12-16 00:07:31'),(186,'محمد','::1',1,'2026-12-16 00:08:18'),(187,'محمد','::1',1,'2026-12-16 00:08:35'),(188,'محمد','::1',1,'2026-12-16 00:08:46'),(189,'محمد','::1',1,'2026-12-16 00:11:17'),(190,'محمد','::1',1,'2026-12-16 00:12:42'),(191,'محمد','::1',1,'2026-12-16 00:13:27'),(192,'temp.qa.admin@rihla.test','::1',1,'2026-12-16 02:57:02'),(193,'temp.qa.admin@rihla.test','::1',1,'2026-12-16 02:57:08'),(194,'temp.qa.admin@rihla.test','::1',1,'2026-12-16 02:57:35'),(195,'temp.qa.admin@rihla.test','::1',1,'2026-12-16 02:58:07'),(196,'temp.qa.admin@rihla.test','::1',1,'2026-12-16 02:59:00'),(197,'temp.qa.admin@rihla.test','::1',1,'2026-12-16 03:02:11'),(198,'temp.qa.admin@rihla.test','::1',1,'2026-12-16 03:03:03'),(199,'temp.qa.admin@rihla.test','::1',1,'2026-12-16 03:03:35'),(200,'temp.qa.admin@rihla.test','::1',1,'2026-12-16 03:05:21'),(201,'qa.reg.20261216031622@example.com','::1',1,'2026-12-16 03:16:31'),(202,'qa.reg.20261216031622@example.com','::1',1,'2026-12-16 03:16:41'),(203,'qa.reg.20261216031622@example.com','::1',1,'2026-12-16 03:16:42'),(204,'qa.staff.20261216031622@example.com','::1',1,'2026-12-16 03:16:57'),(205,'qa.superadmin.20261216031622@example.com','::1',1,'2026-12-16 03:17:00'),(206,'qa.reg.20261216031903@example.com','::1',1,'2026-12-16 03:19:12'),(207,'qa.reg.20261216031903@example.com','::1',1,'2026-12-16 03:19:21'),(208,'qa.reg.20261216031903@example.com','::1',1,'2026-12-16 03:19:22'),(209,'qa.staff.20261216031903@example.com','::1',1,'2026-12-16 03:19:35'),(210,'qa.superadmin.20261216031903@example.com','::1',1,'2026-12-16 03:19:37'),(211,'qa.reg.20261216032324@example.com','::1',1,'2026-12-16 03:23:34'),(212,'qa.reg.20261216032324@example.com','::1',1,'2026-12-16 03:23:41'),(213,'qa.reg.20261216032324@example.com','::1',1,'2026-12-16 03:23:43'),(214,'qa.staff.20261216032324@example.com','::1',1,'2026-12-16 03:23:55'),(215,'qa.superadmin.20261216032324@example.com','::1',1,'2026-12-16 03:23:58'),(216,'محمد','::1',1,'2026-12-16 03:27:54'),(217,'محمد','::1',1,'2026-12-16 03:27:55'),(218,'محمد','::1',1,'2026-12-16 23:56:45'),(219,'محمد','::1',1,'2026-12-17 00:32:41'),(220,'محمد','::1',1,'2026-12-17 02:05:11'),(221,'محمد','100.101.139.47',0,'2026-12-17 02:29:14'),(222,'محمد','100.101.139.47',0,'2026-12-17 02:29:28'),(223,'محمد','100.101.139.47',0,'2026-12-17 02:29:30'),(224,'محمد','100.101.139.47',1,'2026-12-17 02:29:41'),(225,'محمد','100.101.139.47',1,'2026-12-17 02:29:57'),(226,'محمد','::1',1,'2026-12-17 02:54:21'),(227,'محمد','::1',1,'2026-12-17 02:54:28'),(228,'محمد','::1',1,'2026-12-17 02:54:28'),(229,'محمد','::1',1,'2026-12-17 03:13:08'),(230,'محمد','::1',1,'2026-12-17 04:05:17'),(231,'محمد','::1',1,'2026-12-18 04:39:59'),(232,'محمد','::1',1,'2026-12-18 22:01:54'),(233,'محمد','::1',1,'2026-12-18 22:34:57'),(234,'محمد','::1',1,'2026-12-18 22:34:59'),(235,'محمد','::1',1,'2026-12-18 23:57:38'),(236,'محمد','::1',1,'2026-12-19 01:26:38'),(237,'محمد','::1',1,'2026-12-19 01:28:40'),(238,'محمد','::1',1,'2026-12-20 01:37:42'),(239,'شامخ','::1',0,'2026-12-20 01:39:18'),(240,'شامخ','::1',1,'2026-12-20 01:42:50'),(241,'qa_agent_01','::1',1,'2026-12-20 01:43:58'),(242,'شامخ','::1',1,'2026-12-20 03:11:04'),(243,'محمد','::1',1,'2026-12-20 03:55:44'),(244,'محمد','::1',1,'2026-12-21 22:09:08'),(245,'شامخ','::1',1,'2026-12-21 22:18:39'),(246,'شامخ','::1',1,'2026-12-21 22:38:46'),(247,'محمد','100.101.139.47',1,'2026-12-22 00:30:03'),(248,'محمد','::1',1,'2026-12-25 00:23:59'),(249,'محمد','::1',1,'2026-12-26 01:31:47'),(250,'شامخ','::1',1,'2026-12-26 01:43:42'),(251,'شامخ','::1',1,'2026-12-26 02:53:25'),(252,'qa_agent_01','::1',1,'2026-12-26 02:58:21'),(253,'سراج','::1',1,'2026-12-26 03:03:45'),(254,'سراج','::1',1,'2026-12-26 03:08:14'),(255,'شامخ','::1',1,'2026-12-26 04:01:05'),(256,'محمد','::1',1,'2026-12-27 22:24:11'),(257,'شامخ','::1',1,'2026-12-27 22:50:40'),(258,'محمد','::1',1,'2026-12-27 23:15:42'),(259,'محمد','::1',1,'2026-12-27 23:35:02'),(260,'محمد','::1',1,'2026-12-27 23:44:07'),(261,'شامخ','::1',1,'2026-12-27 23:48:56'),(262,'محمد','::1',1,'2026-12-28 23:05:48'),(263,'محمد','::1',1,'2026-12-28 23:08:42'),(264,'شامخ','::1',1,'2026-12-29 00:04:40'),(265,'محمد','::1',1,'2026-12-29 01:01:37'),(266,'+9660535924609','::1',1,'2026-12-29 01:48:26');
/*!40000 ALTER TABLE `login_attempts` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `login_settings`
--

DROP TABLE IF EXISTS `login_settings`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `login_settings` (
  `id` tinyint(3) unsigned NOT NULL,
  `email_login_enabled` tinyint(1) NOT NULL DEFAULT 1,
  `phone_login_enabled` tinyint(1) NOT NULL DEFAULT 1,
  `google_login_enabled` tinyint(1) NOT NULL DEFAULT 0,
  `default_method` varchar(16) NOT NULL DEFAULT 'email',
  `updated_by` bigint(20) unsigned DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `login_settings`
--

LOCK TABLES `login_settings` WRITE;
/*!40000 ALTER TABLE `login_settings` DISABLE KEYS */;
INSERT INTO `login_settings` VALUES (1,1,1,0,'email',NULL,'2026-12-29 01:57:31','2026-12-29 01:57:31');
/*!40000 ALTER TABLE `login_settings` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `notifications`
--

DROP TABLE IF EXISTS `notifications`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `notifications` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `user_id` bigint(20) unsigned NOT NULL,
  `company_id` bigint(20) unsigned DEFAULT NULL,
  `type` varchar(64) NOT NULL,
  `title_ar` varchar(180) NOT NULL,
  `body_ar` varchar(500) NOT NULL,
  `reference_type` varchar(64) DEFAULT NULL,
  `reference_id` bigint(20) unsigned DEFAULT NULL,
  `read_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `idx_notifications_user_read` (`user_id`,`read_at`,`created_at`),
  KEY `fk_notifications_company` (`company_id`),
  KEY `idx_notifications_reference` (`reference_id`),
  CONSTRAINT `fk_notifications_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_notifications_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=318 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `notifications`
--

LOCK TABLES `notifications` WRITE;
/*!40000 ALTER TABLE `notifications` DISABLE KEYS */;
INSERT INTO `notifications` VALUES (1,5,2,'booking_created','تم إرسال طلب الحجز','تم إنشاء طلب الحجز رقم BK-2026-001171 وهو بانتظار تأكيد الإدارة.','booking',1,NULL,'2026-08-26 22:29:56'),(2,1,2,'new_booking','حجز جديد يحتاج المراجعة','وصل طلب حجز جديد رقم BK-2026-001171 ويحتاج إلى المراجعة والتأكيد.','booking',1,'2026-08-26 22:38:46','2026-08-26 22:29:56'),(7,9,2,'booking_created','تم إرسال طلب الحجز','تم إنشاء طلب الحجز رقم BK-2026-860382 وهو بانتظار تأكيد الإدارة.','booking',5,'2026-08-26 22:54:53','2026-08-26 22:18:09'),(8,1,2,'new_booking','حجز جديد يحتاج المراجعة','وصل طلب حجز جديد رقم BK-2026-860382 ويحتاج إلى المراجعة والتأكيد.','booking',5,'2026-08-26 22:33:39','2026-08-26 22:18:09'),(9,9,2,'ticket_issued','تم إصدار التذاكر','تم إصدار تذاكر الحجز رقم BK-2026-860382 وهي جاهزة للعرض.','booking',5,'2026-08-26 22:54:53','2026-08-26 22:20:53'),(10,9,2,'booking_confirmed','تم تأكيد الحجز','تم تأكيد حجزك رقم BK-2026-860382 وإصدار التذاكر.','booking',5,'2026-08-26 22:54:53','2026-08-26 22:20:53'),(14,5,2,'booking_expired','انتهت مهلة الحجز','انتهت مهلة تأكيد الطلب وتم تحرير المقاعد المختارة.','booking',1,NULL,'2026-08-26 23:02:34'),(15,11,2,'booking_created','تم إرسال طلب الحجز','تم إنشاء طلب الحجز رقم BK-2026-761472 للعميل محمد محمد حسين الغزالي، والحالة: قيد الانتظار.','booking',31,'2026-08-26 23:12:02','2026-08-26 23:11:51'),(16,1,2,'new_booking','حجز جديد — محمد محمد حسين الغزالي','العميل: محمد محمد حسين الغزالي · رقم الحجز: BK-2026-761472 · الحالة: قيد الانتظار. افتح التفاصيل للمراجعة والتأكيد.','booking',31,'2026-08-27 01:08:44','2026-08-26 23:11:51'),(17,11,2,'ticket_issued','تم إصدار التذاكر','تم إصدار تذاكر الحجز رقم BK-2026-761472 وهي جاهزة للعرض.','booking',31,'2026-08-26 23:12:56','2026-08-26 23:12:33'),(18,11,2,'booking_confirmed','تم تأكيد الحجز','تم تأكيد حجزك رقم BK-2026-761472 وإصدار التذاكر.','booking',31,'2026-08-26 23:12:56','2026-08-26 23:12:33'),(19,12,1,'wallet_top_up','تمت إضافة رصيد إلى الحساب','تمت إضافة رصيد إلى محفظتك. السبب: تحويل','agent_wallet',4,NULL,'2026-08-27 00:40:40'),(20,12,1,'wallet_top_up','تمت إضافة رصيد إلى الحساب','تمت إضافة رصيد إلى محفظتك. السبب: تحويل','agent_wallet',4,NULL,'2026-08-27 00:40:41'),(21,1,1,'booking_created','تم إرسال طلب الحجز','تم إنشاء طلب الحجز رقم BK-2026-754122 للعميل عميل غير مسمى، والحالة: قيد الانتظار.','booking',35,'2026-08-27 15:52:15','2026-08-27 01:14:39'),(22,1,1,'booking_created','تم إرسال طلب الحجز','تم إنشاء طلب الحجز رقم BK-2026-257818 للعميل عميل غير مسمى، والحالة: قيد الانتظار.','booking',36,'2026-08-27 15:52:15','2026-08-27 01:14:39'),(23,1,1,'booking_created','تم إرسال طلب الحجز','تم إنشاء طلب الحجز رقم BK-2026-112062 للعميل عميل غير مسمى، والحالة: قيد الانتظار.','booking',38,'2026-08-27 15:52:15','2026-08-27 01:15:23'),(24,1,1,'booking_created','تم إرسال طلب الحجز','تم إنشاء طلب الحجز رقم BK-2026-091397 للعميل عميل غير مسمى، والحالة: قيد الانتظار.','booking',39,'2026-08-27 15:52:15','2026-08-27 01:15:23'),(25,12,1,'booking_created','تم إرسال طلب الحجز','تم إنشاء طلب الحجز رقم BK-2026-677629 للعميل عميل غير مسمى، والحالة: قيد الانتظار.','booking',40,NULL,'2026-08-27 01:15:23'),(26,1,1,'new_booking','حجز جديد — عميل غير مسمى','العميل: عميل غير مسمى · رقم الحجز: BK-2026-677629 · الحالة: قيد الانتظار. افتح التفاصيل للمراجعة والتأكيد.','booking',40,'2026-08-27 01:17:24','2026-08-27 01:15:23'),(27,12,1,'wallet_updated','تم تحديث الحساب المالي','تم خصم قيمة الحجز رقم BK-2026-677629 من حسابك.','booking',40,NULL,'2026-08-27 01:15:23'),(28,12,1,'payment_received','تم تأكيد استلام الدفع','تم تأكيد استلام دفعة الحجز رقم BK-2026-677629.','booking',40,NULL,'2026-08-27 01:15:23'),(29,12,1,'ticket_issued','تم إصدار التذاكر','تم إصدار تذاكر الحجز رقم BK-2026-677629 وهي جاهزة للعرض.','booking',40,NULL,'2026-08-27 01:15:23'),(30,12,1,'booking_confirmed','تم تأكيد الحجز','تم تأكيد حجزك رقم BK-2026-677629 وإصدار التذاكر.','booking',40,NULL,'2026-08-27 01:15:23'),(61,1,2,'booking_created','تم إرسال طلب الحجز','تم إنشاء طلب الحجز رقم BK-2026-348089 للعميل عميل غير مسمى، والحالة: قيد الانتظار.','booking',56,'2026-08-27 15:52:15','2026-08-27 02:25:50'),(62,1,2,'booking_created','تم إرسال طلب الحجز','تم إنشاء طلب الحجز رقم BK-2026-457848 للعميل عميل غير مسمى، والحالة: قيد الانتظار.','booking',57,'2026-08-27 15:52:15','2026-08-27 02:28:39'),(63,9,2,'trip_status_changed','تغيرت حالة الرحلة','تم تحديث حالة رحلتك إلى: منتهية.','booking',5,NULL,'2026-08-27 15:00:42'),(64,11,2,'trip_status_changed','تغيرت حالة الرحلة','تم تحديث حالة رحلتك إلى: منتهية.','booking',31,NULL,'2026-08-27 15:00:42'),(65,1,2,'booking_created','تم إرسال طلب الحجز','تم إنشاء طلب الحجز رقم BK-2026-147267 للعميل عميل غير مسمى، والحالة: قيد الانتظار.','booking',61,'2026-08-27 15:52:14','2026-08-27 15:04:43'),(66,1,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل سارة اختبار ويحتاج إلى المتابعة من إدارة العملاء.','customer',13,'2026-08-27 18:31:42','2026-08-27 18:28:21'),(67,13,2,'booking_created','تم إرسال طلب الحجز','تم إنشاء طلب الحجز رقم BK-2026-321289 للعميل سارة اختبار، والحالة: قيد الانتظار.','booking',62,'2026-08-27 18:33:45','2026-08-27 18:32:29'),(68,1,2,'new_booking','حجز جديد — سارة اختبار','العميل: سارة اختبار · رقم الحجز: BK-2026-321289 · الحالة: قيد الانتظار. افتح التفاصيل للمراجعة والتأكيد.','booking',62,'2026-08-31 17:54:42','2026-08-27 18:32:29'),(69,13,2,'booking_expired','انتهت مهلة الحجز','انتهت مهلة تأكيد الطلب وتم تحرير المقاعد المختارة.','booking',62,NULL,'2026-08-29 19:05:15'),(70,1,2,'booking_created','تم إرسال طلب الحجز','تم إنشاء طلب الحجز رقم BK-2026-062371 للعميل عميل غير مسمى، والحالة: قيد الانتظار.','booking',63,'2026-09-06 07:46:23','2026-09-05 05:31:40'),(71,1,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل صلاح محمد ويحتاج إلى المتابعة من إدارة العملاء.','customer',14,'2026-09-06 07:44:39','2026-09-06 07:42:34'),(72,14,4,'booking_created','تم إرسال طلب الحجز','تم إنشاء طلب الحجز رقم BK-2026-984916 للعميل صلاح محمد، والحالة: قيد الانتظار.','booking',64,'2026-09-06 16:01:41','2026-09-06 07:44:17'),(73,1,4,'new_booking','حجز جديد — صلاح محمد','العميل: صلاح محمد · رقم الحجز: BK-2026-984916 · الحالة: قيد الانتظار. افتح التفاصيل للمراجعة والتأكيد.','booking',64,'2026-09-06 07:44:37','2026-09-06 07:44:17'),(74,14,4,'ticket_issued','تم إصدار التذاكر','تم إصدار تذاكر الحجز رقم BK-2026-984916 وهي جاهزة للعرض.','booking',64,'2026-09-06 16:01:41','2026-09-06 07:45:30'),(75,14,4,'booking_confirmed','تم تأكيد الحجز','تم تأكيد حجزك رقم BK-2026-984916 وإصدار التذاكر.','booking',64,'2026-09-06 16:01:41','2026-09-06 07:45:30'),(76,1,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل العاصفة الرقمية ويحتاج إلى المتابعة من إدارة العملاء.','customer',22,'2026-12-04 19:05:58','2026-12-04 19:02:38'),(77,1,2,'booking_created','تم إرسال طلب الحجز','تم إنشاء طلب الحجز رقم BK-2026-518694 للعميل عميل غير مسمى، والحالة: قيد الانتظار.','booking',65,NULL,'2026-12-07 01:00:28'),(80,1,2,'booking_created','تم إرسال طلب الحجز','تم إنشاء طلب الحجز رقم BK-2026-854928 للعميل عميل غير مسمى، والحالة: قيد الانتظار.','booking',66,NULL,'2026-12-07 01:46:14'),(83,1,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل عنوني معبر ويحتاج إلى المتابعة من إدارة العملاء.','customer',23,'2026-12-08 18:49:09','2026-12-08 18:41:55'),(84,1,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل حساب اختبار ww770105 ويحتاج إلى المتابعة من إدارة العملاء.','customer',24,'2026-12-08 19:09:22','2026-12-08 18:49:13'),(85,1,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل العاصفة الرقمية ويحتاج إلى المتابعة من إدارة العملاء.','customer',27,'2026-12-10 23:32:55','2026-12-10 23:04:10'),(86,27,2,'booking_created','تم إرسال طلب الحجز','تم إنشاء طلب الحجز رقم BK-2026-470357 للعميل العاصفة الرقمية، والحالة: قيد الانتظار.','booking',67,NULL,'2026-12-10 23:04:54'),(87,26,2,'new_booking','حجز جديد — العاصفة الرقمية','العميل: العاصفة الرقمية · رقم الحجز: BK-2026-470357 · الحالة: قيد الانتظار. افتح التفاصيل للمراجعة والتأكيد.','booking',67,'2026-12-11 00:43:53','2026-12-10 23:04:54'),(89,1,2,'new_booking','حجز جديد — العاصفة الرقمية','العميل: العاصفة الرقمية · رقم الحجز: BK-2026-470357 · الحالة: قيد الانتظار. افتح التفاصيل للمراجعة والتأكيد.','booking',67,'2026-12-10 23:06:20','2026-12-10 23:04:54'),(90,27,2,'booking_expired','انتهت مهلة الحجز','انتهت مهلة تأكيد الطلب وتم تحرير المقاعد المختارة.','booking',67,NULL,'2026-12-10 23:38:06'),(99,1,2,'booking_created','تم إرسال طلب الحجز','تم إنشاء طلب الحجز رقم BK-2026-626678 للعميل عميل غير مسمى، والحالة: قيد الانتظار.','booking',68,NULL,'2026-12-11 18:49:16'),(100,26,2,'new_booking','حجز جديد — عميل غير مسمى','العميل: عميل غير مسمى · رقم الحجز: BK-2026-626678 · الحالة: قيد الانتظار. افتح التفاصيل للمراجعة والتأكيد.','booking',68,'2026-12-13 00:02:04','2026-12-11 18:49:16'),(102,1,2,'booking_created','تم إرسال طلب الحجز','تم إنشاء طلب الحجز رقم BK-2026-080218 للعميل عميل غير مسمى، والحالة: قيد الانتظار.','booking',69,NULL,'2026-12-11 19:10:16'),(103,26,2,'new_booking','حجز جديد — عميل غير مسمى','العميل: عميل غير مسمى · رقم الحجز: BK-2026-080218 · الحالة: قيد الانتظار. افتح التفاصيل للمراجعة والتأكيد.','booking',69,'2026-12-13 00:02:05','2026-12-11 19:10:16'),(105,1,2,'booking_created','تم إرسال طلب الحجز','تم إنشاء طلب الحجز رقم BK-2026-991005 للعميل عميل غير مسمى، والحالة: قيد الانتظار.','booking',70,NULL,'2026-12-13 05:14:52'),(106,26,2,'new_booking','حجز جديد — عميل غير مسمى','العميل: عميل غير مسمى · رقم الحجز: BK-2026-991005 · الحالة: قيد الانتظار. افتح التفاصيل للمراجعة والتأكيد.','booking',70,'2026-12-13 05:55:05','2026-12-13 05:14:52'),(108,29,2,'new_booking','حجز جديد — عميل غير مسمى','العميل: عميل غير مسمى · رقم الحجز: BK-2026-991005 · الحالة: قيد الانتظار. افتح التفاصيل للمراجعة والتأكيد.','booking',70,NULL,'2026-12-13 05:14:52'),(117,26,2,'booking_created','تم إرسال طلب الحجز','تم إنشاء طلب الحجز رقم BK-2026-481826 للعميل عميل غير مسمى، والحالة: قيد الانتظار.','booking',71,NULL,'2026-12-14 02:18:05'),(119,1,2,'new_booking','حجز جديد — عميل غير مسمى','العميل: عميل غير مسمى · رقم الحجز: BK-2026-481826 · الحالة: قيد الانتظار. افتح التفاصيل للمراجعة والتأكيد.','booking',71,'2026-12-14 02:39:55','2026-12-14 02:18:05'),(120,29,2,'new_booking','حجز جديد — عميل غير مسمى','العميل: عميل غير مسمى · رقم الحجز: BK-2026-481826 · الحالة: قيد الانتظار. افتح التفاصيل للمراجعة والتأكيد.','booking',71,NULL,'2026-12-14 02:18:05'),(121,26,2,'booking_cancelled','تم إلغاء الحجز','إلغاء حجز اختباري للتحقق','booking',71,NULL,'2026-12-14 02:20:04'),(123,1,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل محمد ويحتاج إلى المتابعة من إدارة العملاء.','customer',30,'2026-12-14 12:04:42','2026-12-14 02:39:05'),(124,29,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل محمد ويحتاج إلى المتابعة من إدارة العملاء.','customer',30,NULL,'2026-12-14 02:39:05'),(125,30,2,'booking_created','تم إرسال طلب الحجز','تم إنشاء طلب الحجز رقم BK-2026-968092 للعميل محمد، والحالة: قيد الانتظار.','booking',72,'2026-12-14 03:41:52','2026-12-14 02:39:47'),(126,26,2,'new_booking','حجز جديد — محمد','العميل: محمد · رقم الحجز: BK-2026-968092 · الحالة: قيد الانتظار. افتح التفاصيل للمراجعة والتأكيد.','booking',72,'2026-12-14 02:52:04','2026-12-14 02:39:47'),(128,1,2,'new_booking','حجز جديد — محمد','العميل: محمد · رقم الحجز: BK-2026-968092 · الحالة: قيد الانتظار. افتح التفاصيل للمراجعة والتأكيد.','booking',72,'2026-12-14 02:39:55','2026-12-14 02:39:47'),(129,29,2,'new_booking','حجز جديد — محمد','العميل: محمد · رقم الحجز: BK-2026-968092 · الحالة: قيد الانتظار. افتح التفاصيل للمراجعة والتأكيد.','booking',72,NULL,'2026-12-14 02:39:47'),(130,30,2,'ticket_issued','تم إصدار التذاكر','تم إصدار تذاكر الحجز رقم BK-2026-968092 وهي جاهزة للعرض.','booking',72,'2026-12-14 03:19:51','2026-12-14 02:40:16'),(131,30,2,'booking_confirmed','تم تأكيد الحجز','تم تأكيد حجزك رقم BK-2026-968092 وإصدار التذاكر.','booking',72,'2026-12-14 03:41:51','2026-12-14 02:40:16'),(132,26,2,'wallet_top_up','تمت إضافة رصيد إلى الحساب','تمت إضافة رصيد إلى محفظتك. السبب: سلفه','agent_wallet',6,NULL,'2026-12-14 03:00:32'),(133,26,2,'wallet_top_up','تمت إضافة رصيد إلى الحساب','تمت إضافة رصيد إلى محفظتك. السبب: سلفه','agent_wallet',6,NULL,'2026-12-14 03:00:47'),(134,26,2,'wallet_updated','تم تحديث الحساب المالي','تم خصم قيمة الحجز رقم BK-2026-543463 من حسابك.','booking',74,NULL,'2026-12-14 03:02:05'),(135,26,2,'ticket_issued','تم إصدار التذاكر','تم إصدار تذاكر الحجز رقم BK-2026-543463 وهي جاهزة للعرض.','booking',74,NULL,'2026-12-14 03:02:05'),(136,26,2,'booking_confirmed','تم تأكيد الحجز','تم تأكيد الحجز رقم BK-2026-543463 للعميل عميل غير مسمى وخصمه من محفظة الوكيل، وصدرت التذاكر.','booking',74,NULL,'2026-12-14 03:02:05'),(138,1,2,'new_booking','حجز جديد — عميل غير مسمى','العميل: عميل غير مسمى · رقم الحجز: BK-2026-543463 · الحالة: مؤكد ومدفوع من محفظة الوكيل.','booking',74,'2026-12-14 03:14:04','2026-12-14 03:02:05'),(139,29,2,'new_booking','حجز جديد — عميل غير مسمى','العميل: عميل غير مسمى · رقم الحجز: BK-2026-543463 · الحالة: مؤكد ومدفوع من محفظة الوكيل.','booking',74,NULL,'2026-12-14 03:02:05'),(140,26,2,'agent_financial_settings_updated','تم تحديث إعدادات حسابك','تم تعديل إعدادات الائتمان أو الحد المالي لحساب الوكيل.','agent',5,NULL,'2026-12-14 03:05:28'),(141,26,2,'agent_financial_settings_updated','تم تحديث إعدادات حسابك','تم تعديل إعدادات الائتمان أو الحد المالي لحساب الوكيل.','agent',5,NULL,'2026-12-14 03:05:32'),(159,1,2,'booking_request','طلب جديد من وكيل','تم تقديم طلب تغيير مسار على الحجز BK-2026-543463.','booking_request',8,NULL,'2026-12-14 03:38:12'),(160,29,2,'booking_request','طلب جديد من وكيل','تم تقديم طلب تغيير مسار على الحجز BK-2026-543463.','booking_request',8,NULL,'2026-12-14 03:38:12'),(161,26,2,'booking_request_approved','تحديث طلب RQ-261214-7CCE22','حالة الطلب الآن: مقبول.','booking_request',8,NULL,'2026-12-14 03:41:41'),(163,1,2,'booking_request','طلب جديد من وكيل','تم تقديم طلب تغيير مسار على الحجز BK-2026-543463.','booking_request',9,NULL,'2026-12-14 04:07:17'),(164,29,2,'booking_request','طلب جديد من وكيل','تم تقديم طلب تغيير مسار على الحجز BK-2026-543463.','booking_request',9,NULL,'2026-12-14 04:07:17'),(165,26,2,'booking_request_fee','مبلغ إضافي مطلوب للطلب RQ-261214-201141','يتطلب هذا الطلب سداد مبلغ إضافي قدره 10,000.00 عند الموافقة والتنفيذ.','booking_request',9,NULL,'2026-12-14 04:07:17'),(166,26,2,'booking_request_approved','تحديث طلب RQ-261214-201141','حالة الطلب الآن: مقبول.','booking_request',9,NULL,'2026-12-14 04:11:15'),(174,26,2,'wallet_top_up','تمت إضافة رصيد إلى الحساب','تمت إضافة رصيد إلى محفظتك. السبب: سلفه','agent_wallet',7,NULL,'2026-12-14 08:45:22'),(175,26,2,'wallet_top_up','تمت إضافة رصيد إلى الحساب','تمت إضافة رصيد إلى محفظتك. السبب: سلفه','agent_wallet',6,NULL,'2026-12-14 08:47:01'),(176,26,2,'wallet_updated','تم تحديث الحساب المالي','تم خصم قيمة الحجز رقم BK-2026-127577 من حسابك.','booking',81,NULL,'2026-12-14 08:47:35'),(177,26,2,'ticket_issued','تم إصدار التذاكر','تم إصدار تذاكر الحجز رقم BK-2026-127577 وهي جاهزة للعرض.','booking',81,NULL,'2026-12-14 08:47:35'),(178,26,2,'booking_confirmed','تم تأكيد الحجز','تم تأكيد الحجز رقم BK-2026-127577 للعميل عميل غير مسمى وخصمه من محفظة الوكيل، وصدرت التذاكر.','booking',81,NULL,'2026-12-14 08:47:35'),(180,1,2,'new_booking','حجز جديد — عميل غير مسمى','العميل: عميل غير مسمى · رقم الحجز: BK-2026-127577 · الحالة: مؤكد ومدفوع من محفظة الوكيل.','booking',81,'2026-12-14 08:49:37','2026-12-14 08:47:35'),(181,29,2,'new_booking','حجز جديد — عميل غير مسمى','العميل: عميل غير مسمى · رقم الحجز: BK-2026-127577 · الحالة: مؤكد ومدفوع من محفظة الوكيل.','booking',81,NULL,'2026-12-14 08:47:35'),(182,26,2,'agent_financial_settings_updated','تم تحديث إعدادات حسابك','تم تعديل إعدادات الائتمان أو الحد المالي لحساب الوكيل.','agent',5,NULL,'2026-12-14 08:48:31'),(183,12,1,'agent_financial_settings_updated','تم تحديث إعدادات حسابك','تم تعديل إعدادات الائتمان أو الحد المالي لحساب الوكيل.','agent',3,NULL,'2026-12-14 08:49:04'),(184,26,2,'wallet_updated','تم تحديث الحساب المالي','تم خصم قيمة الحجز رقم BK-2026-982421 من حسابك.','booking',82,NULL,'2026-12-14 08:50:32'),(185,26,2,'ticket_issued','تم إصدار التذاكر','تم إصدار تذاكر الحجز رقم BK-2026-982421 وهي جاهزة للعرض.','booking',82,NULL,'2026-12-14 08:50:32'),(186,26,2,'booking_confirmed','تم تأكيد الحجز','تم تأكيد الحجز رقم BK-2026-982421 للعميل عميل غير مسمى وخصمه من محفظة الوكيل، وصدرت التذاكر.','booking',82,NULL,'2026-12-14 08:50:32'),(188,1,2,'new_booking','حجز جديد — عميل غير مسمى','العميل: عميل غير مسمى · رقم الحجز: BK-2026-982421 · الحالة: مؤكد ومدفوع من محفظة الوكيل.','booking',82,'2026-12-14 23:08:10','2026-12-14 08:50:32'),(189,29,2,'new_booking','حجز جديد — عميل غير مسمى','العميل: عميل غير مسمى · رقم الحجز: BK-2026-982421 · الحالة: مؤكد ومدفوع من محفظة الوكيل.','booking',82,NULL,'2026-12-14 08:50:32'),(190,26,2,'wallet_top_up','تمت إضافة رصيد إلى الحساب','تمت إضافة رصيد إلى محفظتك. السبب: سلفه','agent_wallet',6,NULL,'2026-12-14 09:11:39'),(192,1,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل محد ويحتاج إلى المتابعة من إدارة العملاء.','customer',31,'2026-12-14 12:04:42','2026-12-14 11:34:03'),(193,29,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل محد ويحتاج إلى المتابعة من إدارة العملاء.','customer',31,NULL,'2026-12-14 11:34:03'),(194,31,2,'booking_created','تم إرسال طلب الحجز','تم إنشاء طلب الحجز رقم BK-2026-225293 للعميل محد، والحالة: قيد الانتظار.','booking',83,NULL,'2026-12-14 11:40:25'),(195,26,2,'new_booking','حجز جديد — محد','العميل: محد · رقم الحجز: BK-2026-225293 · الحالة: قيد الانتظار. افتح التفاصيل للمراجعة والتأكيد.','booking',83,'2026-12-20 01:45:11','2026-12-14 11:40:25'),(197,1,2,'new_booking','حجز جديد — محد','العميل: محد · رقم الحجز: BK-2026-225293 · الحالة: قيد الانتظار. افتح التفاصيل للمراجعة والتأكيد.','booking',83,'2026-12-14 23:08:09','2026-12-14 11:40:25'),(198,29,2,'new_booking','حجز جديد — محد','العميل: محد · رقم الحجز: BK-2026-225293 · الحالة: قيد الانتظار. افتح التفاصيل للمراجعة والتأكيد.','booking',83,NULL,'2026-12-14 11:40:25'),(200,1,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل صلاح محمد ويحتاج إلى المتابعة من إدارة العملاء.','customer',32,'2026-12-14 12:04:42','2026-12-14 12:03:42'),(201,29,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل صلاح محمد ويحتاج إلى المتابعة من إدارة العملاء.','customer',32,NULL,'2026-12-14 12:03:42'),(202,31,2,'booking_expired','انتهت مهلة الحجز','انتهت مهلة تأكيد الطلب وتم تحرير المقاعد المختارة.','booking',83,NULL,'2026-12-14 12:11:45'),(204,1,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل كفايه ويحتاج إلى المتابعة من إدارة العملاء.','customer',33,'2026-12-16 03:22:15','2026-12-14 23:09:03'),(205,29,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل كفايه ويحتاج إلى المتابعة من إدارة العملاء.','customer',33,NULL,'2026-12-14 23:09:03'),(206,33,2,'booking_created','تم إرسال طلب الحجز','تم إنشاء طلب الحجز رقم BK-2026-685172 للعميل كفايه، والحالة: قيد الانتظار.','booking',84,NULL,'2026-12-14 23:09:09'),(207,26,2,'new_booking','حجز جديد — كفايه','العميل: كفايه · رقم الحجز: BK-2026-685172 · الحالة: قيد الانتظار. افتح التفاصيل للمراجعة والتأكيد.','booking',84,'2026-12-20 01:45:10','2026-12-14 23:09:09'),(209,1,2,'new_booking','حجز جديد — كفايه','العميل: كفايه · رقم الحجز: BK-2026-685172 · الحالة: قيد الانتظار. افتح التفاصيل للمراجعة والتأكيد.','booking',84,'2026-12-14 23:09:14','2026-12-14 23:09:09'),(210,29,2,'new_booking','حجز جديد — كفايه','العميل: كفايه · رقم الحجز: BK-2026-685172 · الحالة: قيد الانتظار. افتح التفاصيل للمراجعة والتأكيد.','booking',84,NULL,'2026-12-14 23:09:09'),(211,33,2,'ticket_issued','تم إصدار التذاكر','تم إصدار تذاكر الحجز رقم BK-2026-685172 وهي جاهزة للعرض.','booking',84,'2026-12-14 23:09:45','2026-12-14 23:09:30'),(212,33,2,'booking_confirmed','تم تأكيد الحجز','تم تأكيد حجزك رقم BK-2026-685172 وإصدار التذاكر.','booking',84,NULL,'2026-12-14 23:09:30'),(213,1,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل محمد بعد التحقق من OTP.','customer',35,'2026-12-16 03:22:15','2026-12-15 23:42:21'),(214,29,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل محمد بعد التحقق من OTP.','customer',35,NULL,'2026-12-15 23:42:21'),(215,1,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل شامخ بعد التحقق من OTP.','customer',36,'2026-12-16 03:22:15','2026-12-16 01:06:54'),(216,29,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل شامخ بعد التحقق من OTP.','customer',36,NULL,'2026-12-16 01:06:54'),(217,1,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل ظ…ط³طھط®ط¯ظ… ط§ط®طھط¨ط§ط± API بعد التحقق من OTP.','customer',37,'2026-12-16 03:22:14','2026-12-16 03:16:30'),(218,29,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل ظ…ط³طھط®ط¯ظ… ط§ط®طھط¨ط§ط± API بعد التحقق من OTP.','customer',37,NULL,'2026-12-16 03:16:30'),(219,1,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل ط¹ظ…ظٹظ„ ط«ط§ظ†ظچ ط§ط®طھط¨ط§ط± بعد التحقق من OTP.','customer',38,'2026-12-16 03:22:14','2026-12-16 03:16:52'),(220,29,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل ط¹ظ…ظٹظ„ ط«ط§ظ†ظچ ط§ط®طھط¨ط§ط± بعد التحقق من OTP.','customer',38,NULL,'2026-12-16 03:16:52'),(221,1,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل ظ…ط³طھط®ط¯ظ… ط§ط®طھط¨ط§ط± API بعد التحقق من OTP.','customer',41,'2026-12-16 03:22:13','2026-12-16 03:19:11'),(222,29,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل ظ…ط³طھط®ط¯ظ… ط§ط®طھط¨ط§ط± API بعد التحقق من OTP.','customer',41,NULL,'2026-12-16 03:19:11'),(223,1,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل ط¹ظ…ظٹظ„ ط«ط§ظ†ظچ ط§ط®طھط¨ط§ط± بعد التحقق من OTP.','customer',42,'2026-12-16 03:22:12','2026-12-16 03:19:30'),(224,29,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل ط¹ظ…ظٹظ„ ط«ط§ظ†ظچ ط§ط®طھط¨ط§ط± بعد التحقق من OTP.','customer',42,NULL,'2026-12-16 03:19:30'),(225,1,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل QA T4a بعد التحقق من OTP.','customer',45,'2026-12-16 03:22:13','2026-12-16 03:20:50'),(226,29,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل QA T4a بعد التحقق من OTP.','customer',45,NULL,'2026-12-16 03:20:50'),(227,1,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل QA T4a بعد التحقق من OTP.','customer',46,'2026-12-16 03:22:12','2026-12-16 03:21:43'),(228,29,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل QA T4a بعد التحقق من OTP.','customer',46,NULL,'2026-12-16 03:21:43'),(229,1,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل ظ…ط³طھط®ط¯ظ… ط§ط®طھط¨ط§ط± API بعد التحقق من OTP.','customer',47,NULL,'2026-12-16 03:23:32'),(230,29,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل ظ…ط³طھط®ط¯ظ… ط§ط®طھط¨ط§ط± API بعد التحقق من OTP.','customer',47,NULL,'2026-12-16 03:23:32'),(231,1,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل ط¹ظ…ظٹظ„ ط«ط§ظ†ظچ ط§ط®طھط¨ط§ط± بعد التحقق من OTP.','customer',48,NULL,'2026-12-16 03:23:51'),(232,29,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل ط¹ظ…ظٹظ„ ط«ط§ظ†ظچ ط§ط®طھط¨ط§ط± بعد التحقق من OTP.','customer',48,NULL,'2026-12-16 03:23:51'),(233,1,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل محمد بعد التحقق من OTP.','customer',52,NULL,'2026-12-17 01:36:49'),(234,29,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل محمد بعد التحقق من OTP.','customer',52,NULL,'2026-12-17 01:36:49'),(244,1,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل كفايه احمد ويحتاج إلى المتابعة من إدارة العملاء.','customer',53,NULL,'2026-12-18 23:21:21'),(245,29,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل كفايه احمد ويحتاج إلى المتابعة من إدارة العملاء.','customer',53,NULL,'2026-12-18 23:21:21'),(246,53,2,'booking_created','تم إرسال طلب الحجز','تم إنشاء طلب الحجز رقم BK-2026-991008 للعميل كفايه احمد، والحالة: قيد الانتظار.','booking',100,NULL,'2026-12-18 23:39:15'),(247,26,2,'booking_created','حجز جديد — كفايه احمد','العميل: كفايه احمد · رقم الحجز: BK-2026-991008 · الحالة: قيد الانتظار. افتح التفاصيل للمراجعة والتأكيد.','booking',100,NULL,'2026-12-18 23:39:15'),(249,1,2,'booking_created','حجز جديد — كفايه احمد','العميل: كفايه احمد · رقم الحجز: BK-2026-991008 · الحالة: قيد الانتظار. افتح التفاصيل للمراجعة والتأكيد.','booking',100,NULL,'2026-12-18 23:39:15'),(250,29,2,'booking_created','حجز جديد — كفايه احمد','العميل: كفايه احمد · رقم الحجز: BK-2026-991008 · الحالة: قيد الانتظار. افتح التفاصيل للمراجعة والتأكيد.','booking',100,NULL,'2026-12-18 23:39:15'),(262,53,2,'booking_expired','انتهت مهلة الحجز','انتهت مهلة تأكيد الطلب وتم تحرير المقاعد المختارة.','booking',100,NULL,'2026-12-19 00:09:19'),(263,52,2,'booking_created','تم إرسال طلب الحجز','تم إنشاء طلب الحجز رقم BK-2026-991009 للعميل صلاخ، والحالة: قيد الانتظار.','booking',103,'2026-12-19 02:13:07','2026-12-19 01:32:22'),(264,26,2,'booking_created','حجز جديد — صلاخ','العميل: صلاخ · رقم الحجز: BK-2026-991009 · الحالة: قيد الانتظار. افتح التفاصيل للمراجعة والتأكيد.','booking',103,NULL,'2026-12-19 01:32:22'),(266,1,2,'booking_created','حجز جديد — صلاخ','العميل: صلاخ · رقم الحجز: BK-2026-991009 · الحالة: قيد الانتظار. افتح التفاصيل للمراجعة والتأكيد.','booking',103,'2026-12-19 02:15:49','2026-12-19 01:32:22'),(267,29,2,'booking_created','حجز جديد — صلاخ','العميل: صلاخ · رقم الحجز: BK-2026-991009 · الحالة: قيد الانتظار. افتح التفاصيل للمراجعة والتأكيد.','booking',103,NULL,'2026-12-19 01:32:22'),(271,52,2,'booking_expired','انتهت مهلة الحجز','انتهت مهلة تأكيد الطلب وتم تحرير المقاعد المختارة.','booking',103,NULL,'2026-12-19 02:10:39'),(272,52,2,'booking_created','تم إرسال طلب الحجز','تم إنشاء طلب الحجز رقم BK-2026-991010 للعميل محمد، والحالة: قيد الانتظار.','booking',104,NULL,'2026-12-19 02:15:40'),(273,26,2,'booking_created','حجز جديد — محمد','العميل: محمد · رقم الحجز: BK-2026-991010 · الحالة: قيد الانتظار. افتح التفاصيل للمراجعة والتأكيد.','booking',104,NULL,'2026-12-19 02:15:40'),(275,1,2,'booking_created','حجز جديد — محمد','العميل: محمد · رقم الحجز: BK-2026-991010 · الحالة: قيد الانتظار. افتح التفاصيل للمراجعة والتأكيد.','booking',104,'2026-12-19 02:15:48','2026-12-19 02:15:40'),(276,29,2,'booking_created','حجز جديد — محمد','العميل: محمد · رقم الحجز: BK-2026-991010 · الحالة: قيد الانتظار. افتح التفاصيل للمراجعة والتأكيد.','booking',104,NULL,'2026-12-19 02:15:40'),(280,52,2,'ticket_issued','تم إصدار التذاكر','تم إصدار تذاكر الحجز رقم BK-2026-991010 وهي جاهزة للعرض.','booking',104,NULL,'2026-12-19 02:16:04'),(281,52,2,'booking_confirmed','تم تأكيد الحجز','تم تأكيد حجزك رقم BK-2026-991010 وإصدار التذاكر.','booking',104,NULL,'2026-12-19 02:16:04'),(282,26,2,'agent_financial_settings_updated','تم تحديث إعدادات حسابك','تم تعديل إعدادات الائتمان أو الحد المالي لحساب الوكيل.','agent',5,NULL,'2026-12-20 02:41:56'),(283,26,2,'agent_financial_settings_updated','تم تحديث إعدادات حسابك','تم تعديل إعدادات الائتمان أو الحد المالي لحساب الوكيل.','agent',5,NULL,'2026-12-20 02:41:58'),(284,26,2,'wallet_updated','تم تحديث الحساب المالي','تم خصم قيمة الحجز رقم BK-2026-991011 من حسابك.','booking',106,NULL,'2026-12-20 02:42:03'),(285,26,2,'ticket_issued','تم إصدار التذاكر','تم إصدار تذاكر الحجز رقم BK-2026-991011 وهي جاهزة للعرض.','booking',106,NULL,'2026-12-20 02:42:03'),(286,26,2,'booking_confirmed','تم تأكيد الحجز','تم تأكيد الحجز رقم BK-2026-991011 للعميل ام معين وخصمه من محفظة الوكيل، وصدرت التذاكر.','booking',106,NULL,'2026-12-20 02:42:03'),(287,54,2,'booking_confirmed','حجز جديد — ام معين','العميل: ام معين · رقم الحجز: BK-2026-991011 · الحالة: مؤكد ومدفوع من محفظة الوكيل.','booking',106,NULL,'2026-12-20 02:42:03'),(288,1,2,'booking_confirmed','حجز جديد — ام معين','العميل: ام معين · رقم الحجز: BK-2026-991011 · الحالة: مؤكد ومدفوع من محفظة الوكيل.','booking',106,NULL,'2026-12-20 02:42:03'),(289,29,2,'booking_confirmed','حجز جديد — ام معين','العميل: ام معين · رقم الحجز: BK-2026-991011 · الحالة: مؤكد ومدفوع من محفظة الوكيل.','booking',106,NULL,'2026-12-20 02:42:03'),(290,1,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل العاصفة الرقمية بعد التحقق من OTP.','customer',57,NULL,'2026-12-28 23:41:32'),(291,29,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل العاصفة الرقمية بعد التحقق من OTP.','customer',57,NULL,'2026-12-28 23:41:32'),(292,54,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل العاصفة الرقمية بعد التحقق من OTP.','customer',57,NULL,'2026-12-28 23:41:32'),(293,1,NULL,'new_customer','عميل جديد','تم إنشاء حساب عميل عبر Google: عميل اختبار Google.','customer',61,NULL,'2026-12-29 01:12:17'),(294,29,NULL,'new_customer','عميل جديد','تم إنشاء حساب عميل عبر Google: عميل اختبار Google.','customer',61,NULL,'2026-12-29 01:12:17'),(295,54,NULL,'new_customer','عميل جديد','تم إنشاء حساب عميل عبر Google: عميل اختبار Google.','customer',61,NULL,'2026-12-29 01:12:17'),(296,58,NULL,'new_customer','عميل جديد','تم إنشاء حساب عميل عبر Google: عميل اختبار Google.','customer',61,NULL,'2026-12-29 01:12:17'),(297,59,NULL,'new_customer','عميل جديد','تم إنشاء حساب عميل عبر Google: عميل اختبار Google.','customer',61,NULL,'2026-12-29 01:12:17'),(298,1,NULL,'new_customer','عميل جديد','تم إنشاء حساب عميل عبر Google: عميل اختبار Google.','customer',62,NULL,'2026-12-29 01:13:01'),(299,29,NULL,'new_customer','عميل جديد','تم إنشاء حساب عميل عبر Google: عميل اختبار Google.','customer',62,NULL,'2026-12-29 01:13:01'),(300,54,NULL,'new_customer','عميل جديد','تم إنشاء حساب عميل عبر Google: عميل اختبار Google.','customer',62,NULL,'2026-12-29 01:13:01'),(301,58,NULL,'new_customer','عميل جديد','تم إنشاء حساب عميل عبر Google: عميل اختبار Google.','customer',62,NULL,'2026-12-29 01:13:01'),(302,59,NULL,'new_customer','عميل جديد','تم إنشاء حساب عميل عبر Google: عميل اختبار Google.','customer',62,NULL,'2026-12-29 01:13:01'),(303,1,NULL,'new_customer','عميل جديد','تم إنشاء حساب عميل عبر Google: عميل اختبار Google.','customer',63,NULL,'2026-12-29 01:26:53'),(304,29,NULL,'new_customer','عميل جديد','تم إنشاء حساب عميل عبر Google: عميل اختبار Google.','customer',63,NULL,'2026-12-29 01:26:53'),(305,54,NULL,'new_customer','عميل جديد','تم إنشاء حساب عميل عبر Google: عميل اختبار Google.','customer',63,NULL,'2026-12-29 01:26:53'),(306,58,NULL,'new_customer','عميل جديد','تم إنشاء حساب عميل عبر Google: عميل اختبار Google.','customer',63,NULL,'2026-12-29 01:26:53'),(307,59,NULL,'new_customer','عميل جديد','تم إنشاء حساب عميل عبر Google: عميل اختبار Google.','customer',63,NULL,'2026-12-29 01:26:53'),(308,1,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل العاصفة الرقمية بعد التحقق من OTP.','customer',64,NULL,'2026-12-29 01:28:52'),(309,29,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل العاصفة الرقمية بعد التحقق من OTP.','customer',64,NULL,'2026-12-29 01:28:52'),(310,54,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل العاصفة الرقمية بعد التحقق من OTP.','customer',64,NULL,'2026-12-29 01:28:52'),(311,58,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل العاصفة الرقمية بعد التحقق من OTP.','customer',64,NULL,'2026-12-29 01:28:52'),(312,59,NULL,'new_customer','عميل جديد','تم إنشاء حساب العميل العاصفة الرقمية بعد التحقق من OTP.','customer',64,NULL,'2026-12-29 01:28:52'),(313,1,NULL,'new_customer','عميل جديد','تم إنشاء حساب عميل عبر Google: عميل اختبار Google.','customer',71,NULL,'2026-12-29 01:32:10'),(314,29,NULL,'new_customer','عميل جديد','تم إنشاء حساب عميل عبر Google: عميل اختبار Google.','customer',71,NULL,'2026-12-29 01:32:10'),(315,54,NULL,'new_customer','عميل جديد','تم إنشاء حساب عميل عبر Google: عميل اختبار Google.','customer',71,NULL,'2026-12-29 01:32:10'),(316,58,NULL,'new_customer','عميل جديد','تم إنشاء حساب عميل عبر Google: عميل اختبار Google.','customer',71,NULL,'2026-12-29 01:32:10'),(317,59,NULL,'new_customer','عميل جديد','تم إنشاء حساب عميل عبر Google: عميل اختبار Google.','customer',71,NULL,'2026-12-29 01:32:10');
/*!40000 ALTER TABLE `notifications` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `otp_challenges`
--

DROP TABLE IF EXISTS `otp_challenges`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `otp_challenges` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `challenge_id` char(64) NOT NULL,
  `user_id` bigint(20) unsigned DEFAULT NULL,
  `purpose` enum('registration','login','phone_change','email_change','password_reset','test') NOT NULL,
  `channel` enum('whatsapp','sms','email') NOT NULL,
  `destination` varchar(190) NOT NULL,
  `destination_hash` char(64) NOT NULL,
  `code_hash` char(64) NOT NULL,
  `status` enum('sent','verified','expired','failed','locked') NOT NULL DEFAULT 'sent',
  `attempts` tinyint(3) unsigned NOT NULL DEFAULT 0,
  `send_count` smallint(5) unsigned NOT NULL DEFAULT 1,
  `ip_address` varchar(45) DEFAULT NULL,
  `user_agent` varchar(500) DEFAULT NULL,
  `last_sent_at` datetime NOT NULL DEFAULT current_timestamp(),
  `expires_at` datetime NOT NULL,
  `used_at` datetime DEFAULT NULL,
  `verified_at` datetime DEFAULT NULL,
  `failure_reason` varchar(190) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_otp_challenge_id` (`challenge_id`),
  KEY `idx_otp_destination_created` (`destination_hash`,`created_at`),
  KEY `idx_otp_ip_created` (`ip_address`,`created_at`),
  KEY `idx_otp_status_expires` (`status`,`expires_at`),
  KEY `idx_otp_user_created` (`user_id`,`created_at`),
  CONSTRAINT `fk_otp_challenges_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=105 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `otp_challenges`
--

LOCK TABLES `otp_challenges` WRITE;
/*!40000 ALTER TABLE `otp_challenges` DISABLE KEYS */;
INSERT INTO `otp_challenges` VALUES (2,'f974bca03df875c85f9e1bd6a345260ec929a429f5c4dc9fab94fe1423fdc1a8',NULL,'test','email','alghazaliye@gmail.com','276bbf34deb1ff61acf08380a88263eb2f8f92f4f418649f54f8a6b64dcc0726','d822c9089191f7e716a9eccec6aa36fcc7a2f2f2fc71970580ec88f9edd9449b','failed',0,1,NULL,NULL,'2026-12-08 04:22:45','2026-12-08 04:27:39',NULL,NULL,'استجاب خادم البريد برفض العملية (535).','2026-12-08 04:22:45'),(3,'0e0321144d15f903b0147722af8af2e1649db5cb1ff0dc30ba4f3bda78c1e53a',1,'test','email','alghazaliye@gmail.com','276bbf34deb1ff61acf08380a88263eb2f8f92f4f418649f54f8a6b64dcc0726','49e69335039fd43825a4bd2f4f6d385d5263352eb24531d0e4cd82320d7f1bea','verified',1,1,NULL,NULL,'2026-12-08 04:23:18','2026-12-08 04:28:08','2026-12-08 04:23:18','2026-12-08 04:23:18',NULL,'2026-12-08 04:23:18'),(4,'4cf49bf066122f051b453b0d58568704adb0673084ebbc85fb25cb00c2df8572',1,'test','email','alghazaliye@gmail.com','276bbf34deb1ff61acf08380a88263eb2f8f92f4f418649f54f8a6b64dcc0726','49e69335039fd43825a4bd2f4f6d385d5263352eb24531d0e4cd82320d7f1bea','sent',1,1,NULL,NULL,'2026-12-08 04:23:35','2026-12-08 04:28:28',NULL,NULL,NULL,'2026-12-08 04:23:35'),(5,'dd7db431e2a2a727221713a5645a56cf813fc1a8753730d5c3702db58215a481',1,'test','email','alghazaliye@gmail.com','276bbf34deb1ff61acf08380a88263eb2f8f92f4f418649f54f8a6b64dcc0726','49e69335039fd43825a4bd2f4f6d385d5263352eb24531d0e4cd82320d7f1bea','expired',0,1,NULL,NULL,'2026-12-08 04:23:43','2026-12-08 04:22:43',NULL,NULL,'expired','2026-12-08 04:23:43'),(11,'42befb58a852fb3f9ca1c60b6ec8b16ececdb9967478cdc6a27d31a1463a2700',1,'test','email','ww770105ww@gmail.com','4323796ce8bea675553ca55843a574eb35c75f3c15d9c3c0d9934a6022c28f58','01d417702872aa34a21bb0bbbbc54c3b0bf1ad3c940f00c2a78afe625927efbd','sent',0,1,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-08 04:44:12','2026-12-08 04:49:03',NULL,NULL,NULL,'2026-12-08 04:44:12'),(12,'ac29510b96cd3e57e612dd89019133f173dbad5a4b3f3b6b0252b3617f67c6e2',NULL,'login','email','mohammad@rihla.local','3419a1d86e7ad1197283d2b5c7359ae252d90648417cebdb7c286047b13688ab','dd9dbbe9e21547e9fcf7ef679bfab497edb1747436a92a465f93cc1fc719e4a4','failed',0,1,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-08 05:29:32','2026-12-08 05:34:32',NULL,NULL,'تعذر الاتصال بخادم البريد.','2026-12-08 05:29:32'),(13,'5c8d9bda192bf67c29641147c4f17509c06b581485cba72a98ea91c1d66b1602',NULL,'login','email','mohammad@rihla.local','3419a1d86e7ad1197283d2b5c7359ae252d90648417cebdb7c286047b13688ab','13652a6235b690d826949381ae70df3688733eb2e83d6fea774b0022102436bc','failed',0,1,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-08 05:29:34','2026-12-08 05:34:34',NULL,NULL,'تعذر الاتصال بخادم البريد.','2026-12-08 05:29:34'),(14,'515ed78d87be25195ae94bfcd3c7ad5da4aac3284ca6048ebbdc88c31baf8a01',1,'login','email','mohammad@rihla.local','3419a1d86e7ad1197283d2b5c7359ae252d90648417cebdb7c286047b13688ab','d13156e60f3640acf405b1e9dd3bdfda7af82561564047a335efebc5f8f7f726','verified',1,1,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-08 17:10:43','2026-12-08 17:15:38','2026-12-08 17:11:40','2026-12-08 17:11:40',NULL,'2026-12-08 17:10:43'),(15,'5878fee7b867eabb1050bbcc48eaa9269a7e6347746221c56f880cf02f1e35a2',1,'login','email','mohammad@rihla.local','3419a1d86e7ad1197283d2b5c7359ae252d90648417cebdb7c286047b13688ab','b1e40c7c0aef32b019b74ae2fea9a4fa7cbc314aa06a49eaeb6f303567469659','sent',0,1,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-08 17:22:00','2026-12-08 17:26:54',NULL,NULL,NULL,'2026-12-08 17:22:00'),(16,'99acdade950ec71d4397ae1f39f676ed4c48eb0c8b9f3d2c165b4b08cf0bf3b9',1,'login','email','mohammad@rihla.local','3419a1d86e7ad1197283d2b5c7359ae252d90648417cebdb7c286047b13688ab','a380dc5d956cef3b04fe0066af92ec99e5c29600ec4af42127c69ac5fb84e45d','sent',0,1,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-08 17:22:22','2026-12-08 17:27:16',NULL,NULL,NULL,'2026-12-08 17:22:22'),(17,'0a4f828241738f8a1fcb5e5063848d8f82eab3a5a3947daa127f3565f2362ccf',1,'login','email','mohammad@rihla.local','3419a1d86e7ad1197283d2b5c7359ae252d90648417cebdb7c286047b13688ab','4356f0b4e06c9fb5e4b729ceb97df7bfe3e3c65a564f06e85faebc11583f5e61','sent',2,1,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-08 17:28:45','2026-12-08 17:33:40',NULL,NULL,NULL,'2026-12-08 17:28:45'),(18,'2b8d1e78a3ca27e869b965a64f75bb1d7a494b8e5b7a0e85050608ba590b31ef',1,'login','email','mohammad@rihla.local','3419a1d86e7ad1197283d2b5c7359ae252d90648417cebdb7c286047b13688ab','b842a927852991afec61b295123c9a3642f56172f687e47825d3c42df14e11c2','sent',0,1,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-08 17:29:03','2026-12-08 17:33:57',NULL,NULL,NULL,'2026-12-08 17:29:03'),(19,'ea46d1fea21c7a6a67c19febe522112e8befdd73e17751a5770e329c6f41c419',NULL,'password_reset','email','mahumad7733@gmail.com','f75274508557ca99eaa62fa42e40b08921225f3955bdd306298c4a66fe4f2bb3','da2396a9f85f226983f2c848c66200d372512983c98771a35ad681cb9322e39b','sent',0,1,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-08 18:05:11','2026-12-08 18:09:44',NULL,NULL,NULL,'2026-12-08 18:05:11'),(20,'7b7cc7a8dc126c0e75fedb879892f5777aed01c9a009938f6a4fe1aee54e8650',1,'login','email','mohammad@rihla.local','3419a1d86e7ad1197283d2b5c7359ae252d90648417cebdb7c286047b13688ab','3794c4f94133f2c842bcc3e84b074ef2eed63b7c048043280a8126557e891152','verified',1,1,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-08 18:22:28','2026-12-08 18:27:22','2026-12-08 18:24:17','2026-12-08 18:24:17',NULL,'2026-12-08 18:22:28'),(21,'79d3eb8f90c42e6d3c916df508548a6b50ab39e22dce7beec5c9fcb544abaf35',NULL,'registration','email','ww770105ww@gmail.com','4323796ce8bea675553ca55843a574eb35c75f3c15d9c3c0d9934a6022c28f58','da1f84c722e5eb082a29669e1d20e9c6a02dda5c2a4a239fbe790324627f0dbe','sent',0,1,NULL,NULL,'2026-12-08 18:24:35','2026-12-08 18:29:31',NULL,NULL,NULL,'2026-12-08 18:24:35'),(22,'dabc01bb3ba895f169bd6256ca975734ed235ca0a23371f20caeeb0f07e0ef48',1,'login','email','mohammad@rihla.local','3419a1d86e7ad1197283d2b5c7359ae252d90648417cebdb7c286047b13688ab','8094cc8306221d592b51d0271854511c08de823cc45bda0a349d77a3ce0c6fd6','verified',1,2,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-08 18:38:49','2026-12-08 18:43:49','2026-12-08 18:39:18','2026-12-08 18:39:18',NULL,'2026-12-08 18:36:15'),(23,'c21cdc447b3a4a0c8de7aa38b40df95729b07c6f68c3afc9dadf79c5198581e7',1,'login','email','mohammad@rihla.local','3419a1d86e7ad1197283d2b5c7359ae252d90648417cebdb7c286047b13688ab','ac4252392ad1d34e1acbdfb740523669163c4c6cf4140c8c763fd718a82b9b47','sent',0,1,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-08 18:36:21','2026-12-08 18:41:17',NULL,NULL,NULL,'2026-12-08 18:36:21'),(24,'0a3dd8816a54fa8574eb157d00d84206dee8ca00c40929fd225f55b9073e9410',NULL,'login','email','ww770105ww@gmail.com','4323796ce8bea675553ca55843a574eb35c75f3c15d9c3c0d9934a6022c28f58','fc85e596aef6a2747031a40dada77bf847b74129e9ab21730af6ba41621997e0','verified',1,1,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-11 00:09:44','2026-12-11 00:14:33','2026-12-11 00:10:14','2026-12-11 00:10:14',NULL,'2026-12-11 00:09:44'),(25,'ef046aa1a2ad7f9cb197e696ba77fcd348bdeac0b4e6130c3004c4ec445a7d42',NULL,'login','email','ww770105ww@gmail.com','4323796ce8bea675553ca55843a574eb35c75f3c15d9c3c0d9934a6022c28f58','fb92811d6edfb910382b19c96a5ed96cbaa2de5c24ae8a55a83c2fe7165f0d32','sent',0,1,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-11 00:09:57','2026-12-11 00:14:45',NULL,NULL,NULL,'2026-12-11 00:09:57'),(26,'0c11d9ee7670b6a8c055100a9d7c29f4b11b082a7b04cfc8abd4c8ed473ccafa',26,'login','email','qa.agent.01@example.com','8f750a02bb9c57108ae7dff61bb49ca736acdcab7f40744aba559f5d78e7b784','d1d14b5a3383a9365cbbb3228c68843b858c1560048ddc74926124dc5dc2c13c','verified',1,1,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-11 00:43:17','2026-12-11 00:48:09','2026-12-11 00:43:45','2026-12-11 00:43:45',NULL,'2026-12-11 00:43:17'),(27,'ea05750c05b3df9b5f952fe6219a9a9b6ff9d5164fe3a0a7197e4b7c94a2d461',NULL,'login','email','ww770105ww@gmail.com','4323796ce8bea675553ca55843a574eb35c75f3c15d9c3c0d9934a6022c28f58','a131ddf57f69634735ea929cb437f7aff2a4f10b0cf959c436f170cf60739152','verified',1,2,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-11 01:25:53','2026-12-11 01:30:53','2026-12-11 01:26:10','2026-12-11 01:26:10',NULL,'2026-12-11 01:23:56'),(28,'025b4ed05be80416ff63f83a65573b020127e408ce83c6b46ac2bad1ab248013',NULL,'login','email','ww770105ww@gmail.com','4323796ce8bea675553ca55843a574eb35c75f3c15d9c3c0d9934a6022c28f58','945928de27152fef780a90af9b7b98cc8c915d9ec14258b6f390a20f90e17414','sent',0,1,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-11 01:24:08','2026-12-11 01:28:56',NULL,NULL,NULL,'2026-12-11 01:24:08'),(29,'5f70b69dd98edcd890aee2ea434df80daa9f597c67c5839f98cfad03d9eac539',26,'login','email','qa.agent.01@example.com','8f750a02bb9c57108ae7dff61bb49ca736acdcab7f40744aba559f5d78e7b784','952326c54c0dff41be90f1c2980c03b28cb4727d50033d60946df9bfc229daa2','verified',1,1,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-11 01:33:12','2026-12-11 01:37:59','2026-12-11 01:33:44','2026-12-11 01:33:44',NULL,'2026-12-11 01:33:12'),(30,'20274db3edda6903dc6f3195ce6913cb2ccf79d0a0667616083053001f358e09',NULL,'login','email','ww770105ww@gmail.com','4323796ce8bea675553ca55843a574eb35c75f3c15d9c3c0d9934a6022c28f58','ae8ec9e406b59772faf0f04faa03ea8e73265b631324bfa3b1b0db9777dbc5a2','sent',0,1,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-11 01:47:43','2026-12-11 01:52:34',NULL,NULL,NULL,'2026-12-11 01:47:43'),(31,'10a5010cf7ea9b0e8a302666c28eca6ce66fb5a695adc6bb93148ba52715ab10',NULL,'login','email','mahumad77733@gmail.com','aca7f675b10dbc7118945ec94e5559ccde72e9bb141da8d316265439b29d2807','e519d416c8b2623331c17695e7c6ab641e96cd0ce3f636b097b1be68fd793e16','failed',0,1,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 00:28:57','2026-12-15 00:33:45',NULL,NULL,'تعذر الاتصال بخادم البريد.','2026-12-15 00:28:57'),(32,'d7af7046a9f0f7a42a702a8f33d712dd7130ae52d6ccddf32ea1b6555b5c30df',NULL,'login','email','mahumad77733@gmail.com','aca7f675b10dbc7118945ec94e5559ccde72e9bb141da8d316265439b29d2807','21998753513b1f1b59e8bbe959da99cecda5474e3b6809ad52f2470d9ff5bb4e','failed',0,1,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 00:29:10','2026-12-15 00:33:58',NULL,NULL,'تعذر الاتصال بخادم البريد.','2026-12-15 00:29:10'),(33,'eff83ac2eb6447bf0537234747db88140f54692aadcd98b629dd699ab117ff5d',NULL,'login','email','mahumad77733@gmail.com','aca7f675b10dbc7118945ec94e5559ccde72e9bb141da8d316265439b29d2807','2692ad4b0ec3a0fd5a85a721119569c9f03fb9a7c8a21b4611eb7b3b25b074c9','failed',0,1,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 00:29:23','2026-12-15 00:34:11',NULL,NULL,'تعذر الاتصال بخادم البريد.','2026-12-15 00:29:23'),(34,'5ac6eea36114d63b3dc9f0a6bdfb5cc593e7c04e9770812d0022fa3a67571925',NULL,'login','email','mahumad7733@gmail.com','f75274508557ca99eaa62fa42e40b08921225f3955bdd306298c4a66fe4f2bb3','6a179369f7cd1e8c3b5882391ca44361e95af0f6a9fc7f9338c8a6273fd955bc','failed',0,1,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 00:29:58','2026-12-15 00:34:46',NULL,NULL,'تعذر الاتصال بخادم البريد.','2026-12-15 00:29:58'),(35,'f9867dd3c141d5a9d6d73671b234ca9b3d3209e1368fb8ccb4c8ae12fd8082f5',NULL,'login','email','mahumad7733@gmail.com','f75274508557ca99eaa62fa42e40b08921225f3955bdd306298c4a66fe4f2bb3','33a4678d1ca4d9960460f50fbe7dad49214b3221e78df452da4bfe7b8d101a37','failed',0,1,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 00:30:11','2026-12-15 00:34:59',NULL,NULL,'تعذر الاتصال بخادم البريد.','2026-12-15 00:30:11'),(36,'bed1aaa1198051da86a96eee4c6668e9b1854f74b12abb14685dbbcf2041a649',NULL,'login','email','mahumad7733@gmail.com','f75274508557ca99eaa62fa42e40b08921225f3955bdd306298c4a66fe4f2bb3','988b15b894458531134064796560d2877c9f897a16b06eb9172426811ae5ebdd','failed',0,1,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 00:31:45','2026-12-15 00:36:33',NULL,NULL,'تعذر الاتصال بخادم البريد.','2026-12-15 00:31:45'),(37,'713e51e47f71b5a946a59ca2d81c2452ee5f87593f422e4c904191f93da33760',NULL,'login','email','mahumad7733@gmail.com','f75274508557ca99eaa62fa42e40b08921225f3955bdd306298c4a66fe4f2bb3','093817a5c6104664910e24b84688300d68e1b4f8602d497c224a591716cd3db6','failed',0,1,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 00:31:49','2026-12-15 00:36:49',NULL,NULL,'تعذر الاتصال بخادم البريد.','2026-12-15 00:31:49'),(38,'b9d8fa6f934e5e44e784e2b07e9c0b024562ebafb50e411f4d56f8b8d2592c3b',1,'login','email','mahumad7733@gmail.com','f75274508557ca99eaa62fa42e40b08921225f3955bdd306298c4a66fe4f2bb3','8f0f456861093ca2d0740cf08838ae9650940c06a0e099c6e29d67c4a3fb8769','verified',1,1,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 01:32:11','2026-12-15 01:37:04','2026-12-15 01:32:44','2026-12-15 01:32:44',NULL,'2026-12-15 01:32:11'),(39,'3d2bd0397effcbe34ee53d0d94335d93efa78c97efb1414730ee8898f9020b06',1,'login','email','mahumad7733@gmail.com','f75274508557ca99eaa62fa42e40b08921225f3955bdd306298c4a66fe4f2bb3','ebf6ac7a5b9d13c2e6546ca13ff96a5fa04686033ea360475a80317203a1064e','sent',0,1,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 01:32:20','2026-12-15 01:37:11',NULL,NULL,NULL,'2026-12-15 01:32:20'),(40,'cd23d6c9cee9495773d420e334d83f7bb9e137e5754def220ea46f80007a6735',1,'login','email','mahumad7733@gmail.com','f75274508557ca99eaa62fa42e40b08921225f3955bdd306298c4a66fe4f2bb3','ea8385ef469a32b031b61580fb5170bd112dcbf1c1f980e9ae3df9dc25412c7b','verified',1,1,'100.101.139.47','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Mobile Safari/537.36','2026-12-15 01:55:44','2026-12-15 02:00:40','2026-12-15 01:56:11','2026-12-15 01:56:11',NULL,'2026-12-15 01:55:44'),(41,'112d54ef1d668e1dea2d44c62c5c10282287e3832aa11bcebcb0622285132351',1,'login','email','mahumad7733@gmail.com','f75274508557ca99eaa62fa42e40b08921225f3955bdd306298c4a66fe4f2bb3','cfec27ecff00de337b8851a82b352cb6185565d979a3d0ac349565fbf1d3b54c','verified',1,1,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 02:23:17','2026-12-15 02:28:12','2026-12-15 02:23:41','2026-12-15 02:23:41',NULL,'2026-12-15 02:23:17'),(42,'8e181549b6ac345f99dcb23db20ecba012d7ea4651d4e4295485a35a42542560',1,'login','email','mahumad7733@gmail.com','f75274508557ca99eaa62fa42e40b08921225f3955bdd306298c4a66fe4f2bb3','d68b041241d62054d8269d6f279ed524719240bb8103b6f2e44244e45cab8175','verified',1,1,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-15 02:25:31','2026-12-15 02:30:24','2026-12-15 02:25:46','2026-12-15 02:25:46',NULL,'2026-12-15 02:25:31'),(43,'10333ff08a1aa60d39c9c5496505b205de6c593730b7911217d5750400cada25',NULL,'registration','email','ww770105ww@gmail.com','4323796ce8bea675553ca55843a574eb35c75f3c15d9c3c0d9934a6022c28f58','b681ccc6a2a71b60db122f5162bd401858d612b7ae56b297a126a63218459d9b','verified',1,1,'100.101.139.47','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Mobile Safari/537.36','2026-12-15 23:41:21','2026-12-15 23:46:11','2026-12-15 23:42:21','2026-12-15 23:42:21',NULL,'2026-12-15 23:41:21'),(54,'41738d6c8563d06a870df57f8a7c04a8fb664b907960819d97d273df9894bed8',1,'login','email','mahumad7733@gmail.com','f75274508557ca99eaa62fa42e40b08921225f3955bdd306298c4a66fe4f2bb3','42cd4814bb4ce450134196c5e7cf43461f700ae28b0d6607dfdb2824c73be103','verified',1,1,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-16 00:08:34','2026-12-16 00:13:18','2026-12-16 00:08:54','2026-12-16 00:08:54',NULL,'2026-12-16 00:08:34'),(55,'6f224441170f5eafd05014be868bf8d8fdb32d9ea5f9c5ba33bdd200ee1234ef',1,'login','email','mahumad7733@gmail.com','f75274508557ca99eaa62fa42e40b08921225f3955bdd306298c4a66fe4f2bb3','cc74188cbbe0cc7b99cd9da334064db0726132e34cd14c00d9e16de055143ae7','sent',0,1,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-16 00:08:45','2026-12-16 00:13:36',NULL,NULL,NULL,'2026-12-16 00:08:45'),(56,'d688bfae87dd0f0fba8aac88422529da446bd031814525651b91614a3c5f4185',1,'login','email','mahumad7733@gmail.com','f75274508557ca99eaa62fa42e40b08921225f3955bdd306298c4a66fe4f2bb3','972e46e9390938985dd69d5d163953d6e7b0ff5e6603c518230d1a4de910e7ae','sent',0,1,'::1','curl/8.23.0','2026-12-16 00:11:24','2026-12-16 00:16:17',NULL,NULL,NULL,'2026-12-16 00:11:24'),(57,'60feb6e736bccfbd94d8c6e0bcb38030e6de7a9fad919a3aeebe6327ab6f7b71',1,'login','email','mahumad7733@gmail.com','f75274508557ca99eaa62fa42e40b08921225f3955bdd306298c4a66fe4f2bb3','8d969eef6ecad3c29a3a629280e686cf0c3f5d5a86aff3ca12020c923adc6c92','verified',1,1,'::1','curl/8.23.0','2026-12-16 00:13:53','2026-12-16 00:18:27','2026-12-16 00:14:03','2026-12-16 00:14:03',NULL,'2026-12-16 00:13:53'),(64,'4f247dd1e01fafefb18e48fbf58e55aa8901f3af585b58b83ab4a48f29016d1a',NULL,'registration','email','ww770105ww@gmail.com','4323796ce8bea675553ca55843a574eb35c75f3c15d9c3c0d9934a6022c28f58','0fca9a3011a09cba32bc44cbe9b2f08013976a4d77655f22f10f843f4cde5552','verified',1,1,'100.101.139.47','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Mobile Safari/537.36','2026-12-16 01:06:16','2026-12-16 01:11:12','2026-12-16 01:06:54','2026-12-16 01:06:54',NULL,'2026-12-16 01:06:16'),(71,'4edfeaac7f868b8584663b6da19ff3e15b288ef85e452529f9c993ca7cda6e34',NULL,'registration','email','qa.t4a.20261216032043@example.com','b2d1a0ea0a585cee977b31e59043c24d492111c5aab1114df4e2868e79fcd365','8d969eef6ecad3c29a3a629280e686cf0c3f5d5a86aff3ca12020c923adc6c92','verified',1,1,'::1','curl/8.23.0','2026-12-16 03:20:49','2026-12-16 03:25:45','2026-12-16 03:20:50','2026-12-16 03:20:50',NULL,'2026-12-16 03:20:49'),(72,'cf5334231cb5ae25ce8d27f006c0407ff4493ab6e3d6f40eaaa94f9308b46485',NULL,'registration','email','qa.t4a.20261216032135@example.com','cfb1957ef84f5802ae504a422529a12c81dfc5069a051b6f3f0bd9a69528501d','8d969eef6ecad3c29a3a629280e686cf0c3f5d5a86aff3ca12020c923adc6c92','verified',1,1,'::1','curl/8.23.0','2026-12-16 03:21:42','2026-12-16 03:26:37','2026-12-16 03:21:43','2026-12-16 03:21:43',NULL,'2026-12-16 03:21:42'),(76,'e469b26bff0a4751cdf917eb02a7cf8c108f7d37738a81f72d336a8c29c50588',NULL,'registration','email','ahsush6262626@gmail.com','9f198fd18c9e2a12c216932374dddf86de911eac0cc5358ebbe20861e025b2fd','c84e9dc98d9212e1d511cd62a9dba3d14cabc7fc779c0ab58a0637ebb4432d61','sent',0,1,'100.101.139.47','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Mobile Safari/537.36','2026-12-17 01:07:29','2026-12-17 01:12:22',NULL,NULL,NULL,'2026-12-17 01:07:29'),(77,'6e3832a3b491bf3766bc5b65386d1437a46676727644c51e4b1c6034d97a79ce',NULL,'registration','whatsapp','+967773656316','efe30119b04fc17a6a794cbfefc0a6d40d95b518b09716e52b5dd5b42fbefec0','ce3b8e748b1e5079728542d4e02a821c0d62321d1819c5865b42fafd04702d15','failed',0,1,'100.101.139.47','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Mobile Safari/537.36','2026-12-17 01:25:36','2026-12-17 01:30:34',NULL,NULL,'فشل إرسال رمز التحقق عبر Ertiqa Soft: لم يتم العثور على باقة نشطة','2026-12-17 01:25:36'),(78,'2aa28ae99a86ec8ffe53ca138bc002f509302cd493a3e649deb85af083356033',NULL,'registration','whatsapp','+967773656316','efe30119b04fc17a6a794cbfefc0a6d40d95b518b09716e52b5dd5b42fbefec0','225c0a516120c2d1b48af7ec5712e21a7f50fb3afb9547db328e4800ce414810','failed',0,1,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-17 01:28:18','2026-12-17 01:33:16',NULL,NULL,'فشل إرسال رمز التحقق عبر Ertiqa Soft: لم يتم العثور على باقة نشطة','2026-12-17 01:28:18'),(79,'275ffc5c40c1fb69172e31fada30e710031ae1f75271ad9842497adf5591ba19',NULL,'registration','whatsapp','+967773656316','efe30119b04fc17a6a794cbfefc0a6d40d95b518b09716e52b5dd5b42fbefec0','bae4dee7bb89569bccd190488babbbac643bf1ea2b22dbccb24d0424a688536c','failed',0,1,'100.101.139.47','okhttp/4.12.0','2026-12-17 01:35:41','2026-12-17 01:40:38',NULL,NULL,'فشل إرسال رمز التحقق عبر Ertiqa Soft: لم يتم العثور على باقة نشطة','2026-12-17 01:35:41'),(80,'38563a87ba980343d2cba167682f4ff4f82a6a0fce0f6a086060e44711c4f6ca',NULL,'registration','whatsapp','+967773656316','efe30119b04fc17a6a794cbfefc0a6d40d95b518b09716e52b5dd5b42fbefec0','7c295482db3b8ccc280ba312c77299847ce3ad1b518dbe6d061cc4d655a56ae5','failed',0,1,'100.101.139.47','okhttp/4.12.0','2026-12-17 01:36:00','2026-12-17 01:40:57',NULL,NULL,'فشل إرسال رمز التحقق عبر Ertiqa Soft: لم يتم العثور على باقة نشطة','2026-12-17 01:36:00'),(81,'2e63798e5b4f76c42c5b81dfb1f796d092410bfc49f353709d6ceb06076e189f',NULL,'registration','email','ww770105ww@gmail.com','4323796ce8bea675553ca55843a574eb35c75f3c15d9c3c0d9934a6022c28f58','34dbbd028438b70b51fa52b52a1f643c0c4f62761eb17abb9a5799229ec16913','verified',1,1,'100.101.139.47','okhttp/4.12.0','2026-12-17 01:36:20','2026-12-17 01:41:13','2026-12-17 01:36:48','2026-12-17 01:36:48',NULL,'2026-12-17 01:36:20'),(82,'d4dc0a68993bd72fba40dc9402bee29b8dace3fa393da974e632b95d4f6795a6',1,'login','email','mahumad7733@gmail.com','f75274508557ca99eaa62fa42e40b08921225f3955bdd306298c4a66fe4f2bb3','118b06b46356b09baa8f29b6897b9865e637a18e4d6d77d13b3e1e73916709f4','verified',1,1,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-17 02:05:21','2026-12-17 02:10:15','2026-12-17 02:06:08','2026-12-17 02:06:08',NULL,'2026-12-17 02:05:21'),(83,'e2b04bed4733a6ad10b5bef241c521336d1ea36c877f42093f44576f4cd83593',NULL,'test','whatsapp','+967773656316','efe30119b04fc17a6a794cbfefc0a6d40d95b518b09716e52b5dd5b42fbefec0','eb1fc092c9a0b8d0f0dabd96822227bc8c49ad60a96216654ac0a81cab6b988b','failed',0,1,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36','2026-12-17 02:08:33','2026-12-17 02:13:33',NULL,NULL,'جلسة Ertiqa Soft غير مصادقة.','2026-12-17 02:08:33'),(84,'6d6614b7cb69846ffdde80d8f943cc14fb9e4f8386396f32fec19e9f8275cfc7',1,'login','email','mahumad7733@gmail.com','f75274508557ca99eaa62fa42e40b08921225f3955bdd306298c4a66fe4f2bb3','d857462cbbc0208d7e864f032393e59aaffedc3f7feb799cd7bc13c38bfca2fe','verified',2,1,'100.101.139.47','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Mobile Safari/537.36','2026-12-17 02:29:55','2026-12-17 02:34:43','2026-12-17 02:30:41','2026-12-17 02:30:41',NULL,'2026-12-17 02:29:55'),(85,'a961e06fcf32a2dd0ad58b4c0c25c22f86beb12f5f9cc651f5b2fcfcfa205d53',1,'login','email','mahumad7733@gmail.com','f75274508557ca99eaa62fa42e40b08921225f3955bdd306298c4a66fe4f2bb3','6850d9c519cb1faf9f6d6ce2b89e7df9bf96ac72e62c7d8007a40f7c5fd9c306','sent',0,1,'100.101.139.47','Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Mobile Safari/537.36','2026-12-17 02:30:05','2026-12-17 02:34:59',NULL,NULL,NULL,'2026-12-17 02:30:05'),(86,'bb72c6bab931e9e3272082ac02408231906e0fc8e41222b8b3377684dd8c6a90',1,'login','email','mahumad7733@gmail.com','f75274508557ca99eaa62fa42e40b08921225f3955bdd306298c4a66fe4f2bb3','9ef253458390720ad3afb360dcb5bf5e15260fc5e17d6f3ad6b61b7deebf1c42','verified',4,1,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-17 02:54:27','2026-12-17 02:59:21','2026-12-17 02:55:31','2026-12-17 02:55:31',NULL,'2026-12-17 02:54:27'),(87,'cdc26d1a35aaf4dc950bf3393626f70fad27702b0159318df55cd40841c21bdd',1,'login','email','mahumad7733@gmail.com','f75274508557ca99eaa62fa42e40b08921225f3955bdd306298c4a66fe4f2bb3','544448a6f1adfb83becabba21afbe5ac1e297c58365c64903c0fc76b9d05713b','sent',0,1,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-17 02:54:35','2026-12-17 02:59:29',NULL,NULL,NULL,'2026-12-17 02:54:35'),(88,'88c43f0abec8a901ebf2c6b855b99bccd60b00352b04a65559484bfd628ce804',NULL,'registration','whatsapp','+96755146468468','98a199622fcd81b4ade7d7da3f91fa8bb813ae76a0bcc3eef81578b161a1863e','c2a406bdc865def73649e440a1dc2fb98de7e78db4700194d60ad01ba4cc15da','failed',0,1,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-18 23:20:45','2026-12-18 23:25:43',NULL,NULL,'فشل إرسال رمز التحقق عبر Ertiqa Soft: لم يتم العثور على باقة نشطة','2026-12-18 23:20:45'),(89,'7bab70bd2ab3f62e1ffb1b0608b4d7797ff987ee4a71f9c891dc00b903c4a335',NULL,'registration','whatsapp','+9660535924609','91d42c48b12a448d279478d04114379f15da4cb194ba78f2b1666f3890b02d1a','d4a12ce299e5b1722af95a974988447c0a96ecd69f6f0fc6d0243ed43fca2823','verified',1,1,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-28 23:41:18','2026-12-28 23:46:16','2026-12-28 23:41:32','2026-12-28 23:41:32',NULL,'2026-12-28 23:41:18'),(90,'a9ce1785b4c38bc0a945c22e032ae1b119c842b0ebb8f08b3d28faaac011162b',54,'login','email','mahumad77335555@gmail.com','34ad603be7b752dc6845b70273237ac94ddc4de5d08620a98fb576bfc37c2f44','b2b2d6b54ddad38b9cd59f20707a7f6491cafea7aa105ca074163821cc2f56b6','verified',1,1,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-29 00:04:48','2026-12-29 00:09:41','2026-12-29 00:05:36','2026-12-29 00:05:36',NULL,'2026-12-29 00:04:48'),(91,'f8e8394cd36a5978ad029dcf563b74ad0f64f452b5e3f2fb35de15b540673d07',NULL,'registration','whatsapp','+966535924609','b138a08506c0ae644dd5db8a9ce6f1880ee6c91b70f00e099ad3bffdc9e6dbba','1679e04a256697b2275485c5706a5811bebd809e5dfbe2f2875f64cc9cf83c62','verified',1,1,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-29 01:28:41','2026-12-29 01:33:39','2026-12-29 01:28:52','2026-12-29 01:28:52',NULL,'2026-12-29 01:28:41'),(92,'b11a5d13b11df03ca76c2072fb505f2c0c72b13e45e61900cc23733c4b3ad656',64,'password_reset','whatsapp','+966535924609','b138a08506c0ae644dd5db8a9ce6f1880ee6c91b70f00e099ad3bffdc9e6dbba','c55c2c5be5dac5e67810b83226c29f275715d17af75a5711ccb73edd7ee57be6','verified',1,1,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-29 01:40:12','2026-12-29 01:45:11','2026-12-29 01:40:29','2026-12-29 01:40:29','password_reset_completed','2026-12-29 01:40:12'),(101,'eac5a560d617015fcd8974abda4c4d2ad09a7bbedbf1d098ba27e70c49c5c7c3',64,'password_reset','whatsapp','+966535924609','b138a08506c0ae644dd5db8a9ce6f1880ee6c91b70f00e099ad3bffdc9e6dbba','502bda0acbaa6be2a11480e3c0eccd7550ab75a1d2435acb5e41f4ecb4b3f8d0','verified',1,1,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-29 01:47:47','2026-12-29 01:52:46','2026-12-29 01:47:58','2026-12-29 01:47:58','password_reset_completed','2026-12-29 01:47:47'),(103,'5b6dcc4f69d424e897467d6441e2f93a58921be26177b77b50e4a44be75d827c',64,'login','whatsapp','+966535924609','b138a08506c0ae644dd5db8a9ce6f1880ee6c91b70f00e099ad3bffdc9e6dbba','60b47eecabde95ec80f40c0d01920e31e83d5f9e6169549c9463f0f52151f0ea','verified',1,1,'::1','Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36','2026-12-29 01:48:28','2026-12-29 01:53:27','2026-12-29 01:48:39','2026-12-29 01:48:39',NULL,'2026-12-29 01:48:28');
/*!40000 ALTER TABLE `otp_challenges` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `otp_provider_logs`
--

DROP TABLE IF EXISTS `otp_provider_logs`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `otp_provider_logs` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `provider_id` bigint(20) unsigned DEFAULT NULL,
  `provider_name` varchar(160) DEFAULT NULL,
  `channel` varchar(20) NOT NULL,
  `action` varchar(60) NOT NULL,
  `destination` varchar(190) DEFAULT NULL,
  `status` varchar(20) NOT NULL,
  `http_status` smallint(5) unsigned DEFAULT NULL,
  `message` varchar(500) DEFAULT NULL,
  `created_by_user_id` bigint(20) unsigned DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `idx_otp_provider_logs_provider` (`provider_id`,`created_at`),
  KEY `idx_otp_provider_logs_channel` (`channel`,`created_at`),
  KEY `fk_otp_provider_logs_user` (`created_by_user_id`),
  CONSTRAINT `fk_otp_provider_logs_provider` FOREIGN KEY (`provider_id`) REFERENCES `otp_providers` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_otp_provider_logs_user` FOREIGN KEY (`created_by_user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=66 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `otp_provider_logs`
--

LOCK TABLES `otp_provider_logs` WRITE;
/*!40000 ALTER TABLE `otp_provider_logs` DISABLE KEYS */;
INSERT INTO `otp_provider_logs` VALUES (1,8,'Ertiqa Soft — واتساب','whatsapp','login',NULL,'failed',400,'UserName Or Password Invalid',1,'2026-12-17 00:02:50'),(2,8,'Ertiqa Soft — واتساب','whatsapp','login',NULL,'failed',400,'UserName Or Password Invalid',1,'2026-12-17 00:23:53'),(3,8,'Ertiqa Soft — واتساب','whatsapp','login',NULL,'success',200,'Type=2',1,'2026-12-17 00:48:24'),(4,8,'Ertiqa Soft — واتساب','whatsapp','login',NULL,'success',200,'Type=2',1,'2026-12-17 00:50:27'),(5,8,'Ertiqa Soft — واتساب','whatsapp','login',NULL,'success',200,'Type=2',1,'2026-12-17 00:50:37'),(6,8,'Ertiqa Soft — واتساب','whatsapp','login',NULL,'failed',400,'UserName Or Password Invalid',1,'2026-12-17 00:56:32'),(7,8,'Ertiqa Soft — واتساب','whatsapp','login',NULL,'success',200,'Type=2',1,'2026-12-17 00:57:19'),(8,8,'Ertiqa Soft — واتساب','whatsapp','login',NULL,'success',200,'Type=2',1,'2026-12-17 01:01:53'),(9,8,'Ertiqa Soft — واتساب','whatsapp','get_qr',NULL,'success',200,'الجلسة تحتاج ربطًا',1,'2026-12-17 01:02:06'),(10,8,'Ertiqa Soft — واتساب','whatsapp','get_qr',NULL,'success',200,'الجلسة مرتبطة',1,'2026-12-17 01:04:45'),(11,8,'Ertiqa Soft — واتساب','whatsapp','login',NULL,'failed',400,'UserName Or Password Invalid',1,'2026-12-17 01:05:26'),(12,8,'Ertiqa Soft — واتساب','whatsapp','login',NULL,'failed',400,'UserName Or Password Invalid',1,'2026-12-17 01:10:35'),(13,8,'Ertiqa Soft — واتساب','whatsapp','login',NULL,'failed',400,'UserName Or Password Invalid',1,'2026-12-17 01:10:46'),(14,8,'Ertiqa Soft — واتساب','whatsapp','login',NULL,'failed',400,'رفض المزود الطلب (رمز 400).',1,'2026-12-17 01:14:04'),(15,8,'Ertiqa Soft — واتساب','whatsapp','login',NULL,'failed',400,'UserName Or Password Invalid',1,'2026-12-17 01:21:24'),(16,8,'Ertiqa Soft — واتساب','whatsapp','login',NULL,'success',200,'Type=2',1,'2026-12-17 01:22:03'),(17,8,'Ertiqa Soft — واتساب','whatsapp','send_whatsapp','967773656316','failed',400,'لم يتم العثور على باقة نشطة',NULL,'2026-12-17 01:25:36'),(18,8,'Ertiqa Soft — واتساب','whatsapp','send_whatsapp','967773656316','failed',400,'لم يتم العثور على باقة نشطة',NULL,'2026-12-17 01:28:18'),(19,8,'Ertiqa Soft — واتساب','whatsapp','send_whatsapp','967773656316','failed',400,'لم يتم العثور على باقة نشطة',NULL,'2026-12-17 01:35:41'),(20,8,'Ertiqa Soft — واتساب','whatsapp','send_whatsapp','967773656316','failed',400,'لم يتم العثور على باقة نشطة',NULL,'2026-12-17 01:36:00'),(21,8,'Ertiqa Soft — واتساب','whatsapp','login',NULL,'failed',400,'UserName Or Password Invalid',1,'2026-12-17 02:00:32'),(22,8,'Ertiqa Soft — واتساب','whatsapp','login',NULL,'failed',400,'UserName Or Password Invalid',1,'2026-12-17 02:07:01'),(23,8,'Ertiqa Soft — واتساب','whatsapp','login',NULL,'failed',400,'UserName Or Password Invalid',1,'2026-12-17 02:08:08'),(24,8,'Ertiqa Soft — واتساب','whatsapp','login',NULL,'failed',400,'UserName Or Password Invalid',1,'2026-12-17 02:11:40'),(25,8,'Ertiqa Soft — واتساب','whatsapp','login',NULL,'failed',400,'UserName Or Password Invalid',1,'2026-12-17 03:38:13'),(26,8,'Ertiqa Soft — واتساب','whatsapp','login',NULL,'failed',400,'UserName Or Password Invalid',1,'2026-12-17 03:38:16'),(27,8,'Ertiqa Soft — واتساب','whatsapp','get_qr',NULL,'failed',0,'تعذّر الاتصال بخدمة Ertiqa Soft: SSL connection timeout',1,'2026-12-17 03:47:07'),(28,8,'Ertiqa Soft — واتساب','whatsapp','get_qr',NULL,'success',200,'الجلسة مرتبطة',1,'2026-12-17 03:47:32'),(29,8,'Ertiqa Soft — واتساب','whatsapp','get_qr',NULL,'success',200,'الجلسة مرتبطة',1,'2026-12-17 03:47:33'),(30,8,'Ertiqa Soft — واتساب','whatsapp','get_qr',NULL,'success',200,'الجلسة مرتبطة',1,'2026-12-17 03:50:56'),(31,8,'Ertiqa Soft — واتساب','whatsapp','send_whatsapp','+967773656316','failed',400,'لم يتم العثور على باقة نشطة',1,'2026-12-17 03:51:27'),(32,8,'Ertiqa Soft — واتساب','whatsapp','get_qr',NULL,'success',200,'الجلسة مرتبطة',NULL,'2026-12-17 03:51:49'),(33,8,'Ertiqa Soft — واتساب','whatsapp','login',NULL,'success',200,'Type=2',1,'2026-12-17 03:51:51'),(34,8,'Ertiqa Soft — واتساب','whatsapp','login',NULL,'failed',400,'UserName Or Password Invalid',1,'2026-12-17 03:57:06'),(35,8,'Ertiqa Soft — واتساب','whatsapp','login',NULL,'failed',400,'UserName Or Password Invalid',1,'2026-12-17 03:57:11'),(36,8,'Ertiqa Soft — واتساب','whatsapp','get_qr',NULL,'success',200,'الجلسة مرتبطة',NULL,'2026-12-17 04:00:43'),(37,8,'Ertiqa Soft — واتساب','whatsapp','get_qr',NULL,'success',200,'الجلسة مرتبطة',1,'2026-12-17 04:03:20'),(38,8,'Ertiqa Soft — واتساب','whatsapp','send_whatsapp','+967773656316','failed',400,'لم يتم العثور على باقة نشطة',1,'2026-12-17 04:03:30'),(39,8,'Ertiqa Soft — واتساب','whatsapp','login',NULL,'success',200,'Type=2',1,'2026-12-17 04:07:13'),(40,8,'Ertiqa Soft — واتساب','whatsapp','get_qr',NULL,'success',200,'الجلسة مرتبطة',1,'2026-12-17 04:07:29'),(41,8,'Ertiqa Soft — واتساب','whatsapp','login',NULL,'success',200,'Type=2',1,'2026-12-17 04:07:33'),(42,8,'Ertiqa Soft — واتساب','whatsapp','login',NULL,'failed',400,'UserName Or Password Invalid',1,'2026-12-17 04:09:14'),(43,9,'Ertiqa Soft — SMS','whatsapp','login',NULL,'failed',400,'UserName Or Password Invalid',1,'2026-12-17 04:09:17'),(44,8,'Ertiqa Soft — واتساب','whatsapp','login',NULL,'failed',400,'UserName Or Password Invalid',1,'2026-12-17 04:10:27'),(45,9,'Ertiqa Soft — SMS','whatsapp','login',NULL,'failed',400,'UserName Or Password Invalid',1,'2026-12-17 04:10:29'),(46,8,'Ertiqa Soft — واتساب','whatsapp','login',NULL,'success',200,'Type=2',1,'2026-12-17 04:12:38'),(47,9,'Ertiqa Soft — SMS','whatsapp','login',NULL,'success',200,'Type=2',1,'2026-12-17 04:12:40'),(48,8,'Ertiqa Soft — واتساب','whatsapp','login',NULL,'success',200,'Type=2',1,'2026-12-17 04:27:37'),(49,8,'Ertiqa Soft — واتساب','whatsapp','login',NULL,'success',200,'Type=2',1,'2026-12-18 04:40:52'),(50,8,'Ertiqa Soft — واتساب','whatsapp','login',NULL,'failed',400,'UserName Or Password Invalid',1,'2026-12-18 04:41:44'),(51,8,'Ertiqa Soft — واتساب','whatsapp','get_qr',NULL,'failed',0,'لا يوجد Token صالح؛ أكمل تسجيل الدخول أولًا.',1,'2026-12-18 04:41:51'),(52,8,'Ertiqa Soft — واتساب','whatsapp','login',NULL,'success',200,'Type=2',1,'2026-12-18 04:42:08'),(53,8,'Ertiqa Soft — واتساب','whatsapp','send_whatsapp','+967773656316','failed',400,'لم يتم العثور على باقة نشطة',1,'2026-12-18 04:42:24'),(54,8,'Ertiqa Soft — واتساب','whatsapp','get_qr',NULL,'success',200,'الجلسة مرتبطة',1,'2026-12-18 04:43:25'),(55,8,'Ertiqa Soft — واتساب','whatsapp','send_whatsapp','96755146468468','failed',400,'لم يتم العثور على باقة نشطة',NULL,'2026-12-18 23:20:45'),(56,8,'Ertiqa Soft — واتساب','whatsapp','login',NULL,'success',200,'Type=2',1,'2026-12-27 23:38:28'),(57,8,'Ertiqa Soft — واتساب','whatsapp','login',NULL,'failed',0,'تعذّر الاتصال بخدمة Ertiqa Soft: Resolving timed out after 10018 milliseconds',1,'2026-12-28 23:10:48'),(58,8,'Ertiqa Soft — واتساب','whatsapp','get_qr',NULL,'failed',0,'تعذّر الاتصال بخدمة Ertiqa Soft: Resolving timed out after 10007 milliseconds',1,'2026-12-28 23:11:00'),(59,8,'Ertiqa Soft — واتساب','whatsapp','login',NULL,'success',200,'Type=2',1,'2026-12-28 23:15:05'),(60,8,'Ertiqa Soft — واتساب','whatsapp','get_qr',NULL,'success',200,'الجلسة مرتبطة',1,'2026-12-28 23:15:14'),(61,8,'Ertiqa Soft — واتساب','whatsapp','send_whatsapp','9660535924609','success',200,'تم الحفظ بنجاح',NULL,'2026-12-28 23:41:18'),(62,8,'Ertiqa Soft — واتساب','whatsapp','send_whatsapp','966535924609','success',200,'تم الحفظ بنجاح',NULL,'2026-12-29 01:28:41'),(63,8,'Ertiqa Soft — واتساب','whatsapp','send_whatsapp','966535924609','success',200,'تم الحفظ بنجاح',NULL,'2026-12-29 01:40:12'),(64,8,'Ertiqa Soft — واتساب','whatsapp','send_whatsapp','966535924609','success',200,'تم الحفظ بنجاح',NULL,'2026-12-29 01:47:47'),(65,8,'Ertiqa Soft — واتساب','whatsapp','send_whatsapp','966535924609','success',200,'تم الحفظ بنجاح',NULL,'2026-12-29 01:48:28');
/*!40000 ALTER TABLE `otp_provider_logs` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `otp_provider_settings`
--

DROP TABLE IF EXISTS `otp_provider_settings`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `otp_provider_settings` (
  `id` tinyint(3) unsigned NOT NULL,
  `whatsapp_provider` varchar(80) DEFAULT NULL,
  `whatsapp_api_url` varchar(500) DEFAULT NULL,
  `whatsapp_api_token` text DEFAULT NULL,
  `whatsapp_phone_number_id` varchar(180) DEFAULT NULL,
  `whatsapp_template_name` varchar(180) DEFAULT NULL,
  `whatsapp_language` varchar(40) NOT NULL DEFAULT 'ar',
  `sms_provider` varchar(80) DEFAULT NULL,
  `sms_api_url` varchar(500) DEFAULT NULL,
  `sms_api_key` text DEFAULT NULL,
  `sms_sender_id` varchar(120) DEFAULT NULL,
  `smtp_host` varchar(255) DEFAULT NULL,
  `smtp_port` smallint(5) unsigned NOT NULL DEFAULT 587,
  `smtp_username` varchar(255) DEFAULT NULL,
  `smtp_password` text DEFAULT NULL,
  `smtp_encryption` enum('none','tls','ssl') NOT NULL DEFAULT 'tls',
  `from_email` varchar(190) DEFAULT NULL,
  `from_name` varchar(180) DEFAULT NULL,
  `updated_by_user_id` bigint(20) unsigned DEFAULT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `fk_otp_provider_settings_user` (`updated_by_user_id`),
  CONSTRAINT `fk_otp_provider_settings_user` FOREIGN KEY (`updated_by_user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `otp_provider_settings`
--

LOCK TABLES `otp_provider_settings` WRITE;
/*!40000 ALTER TABLE `otp_provider_settings` DISABLE KEYS */;
INSERT INTO `otp_provider_settings` VALUES (1,NULL,NULL,NULL,NULL,NULL,'ar',NULL,NULL,NULL,NULL,NULL,1,NULL,NULL,'tls',NULL,NULL,1,'2026-12-08 18:40:24');
/*!40000 ALTER TABLE `otp_provider_settings` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `otp_providers`
--

DROP TABLE IF EXISTS `otp_providers`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `otp_providers` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `provider_type` enum('email','sms','whatsapp') NOT NULL,
  `name` varchar(160) NOT NULL,
  `is_enabled` tinyint(1) NOT NULL DEFAULT 0,
  `is_default` tinyint(1) NOT NULL DEFAULT 0,
  `sort_order` smallint(5) unsigned NOT NULL DEFAULT 0,
  `connection_timeout` tinyint(3) unsigned NOT NULL DEFAULT 15,
  `http_method` varchar(10) NOT NULL DEFAULT 'POST',
  `auth_type` varchar(40) DEFAULT NULL,
  `api_scheme` varchar(40) DEFAULT NULL,
  `api_url` varchar(500) DEFAULT NULL,
  `smtp_host` varchar(255) DEFAULT NULL,
  `smtp_port` smallint(5) unsigned NOT NULL DEFAULT 587,
  `smtp_username` varchar(255) DEFAULT NULL,
  `smtp_password` text DEFAULT NULL,
  `from_email` varchar(190) DEFAULT NULL,
  `from_name` varchar(180) DEFAULT NULL,
  `smtp_encryption` enum('none','tls','ssl') NOT NULL DEFAULT 'tls',
  `sms_provider` varchar(120) DEFAULT NULL,
  `sender_id` varchar(120) DEFAULT NULL,
  `api_key` text DEFAULT NULL,
  `api_secret` text DEFAULT NULL,
  `whatsapp_phone_number_id` varchar(180) DEFAULT NULL,
  `whatsapp_business_account_id` varchar(180) DEFAULT NULL,
  `access_token` text DEFAULT NULL,
  `app_secret` text DEFAULT NULL,
  `template_name` varchar(180) DEFAULT NULL,
  `language_code` varchar(40) DEFAULT NULL,
  `countries_json` text DEFAULT NULL,
  `updated_by_user_id` bigint(20) unsigned DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `ertiqasoft_username` varchar(190) DEFAULT NULL,
  `ertiqasoft_password` text DEFAULT NULL,
  `ertiqasoft_token` text DEFAULT NULL,
  `ertiqasoft_auth_state` varchar(40) NOT NULL DEFAULT '',
  `ertiqasoft_whatsapp_linked` tinyint(1) NOT NULL DEFAULT 0,
  `ertiqasoft_sms_balance` varchar(60) DEFAULT NULL,
  `ertiqasoft_subscription` varchar(160) DEFAULT NULL,
  `ertiqasoft_send_id` bigint(20) unsigned DEFAULT NULL,
  `ertiqasoft_dest_type` tinyint(3) unsigned DEFAULT NULL,
  `ertiqasoft_instance_id` bigint(20) unsigned DEFAULT NULL,
  `ertiqasoft_last_check_at` datetime DEFAULT NULL,
  `ertiqasoft_last_test_at` datetime DEFAULT NULL,
  `ertiqasoft_device_id` varchar(190) DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `idx_otp_providers_type` (`provider_type`,`is_default`,`sort_order`),
  KEY `fk_otp_providers_user` (`updated_by_user_id`),
  CONSTRAINT `fk_otp_providers_user` FOREIGN KEY (`updated_by_user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=10 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `otp_providers`
--

LOCK TABLES `otp_providers` WRITE;
/*!40000 ALTER TABLE `otp_providers` DISABLE KEYS */;
INSERT INTO `otp_providers` VALUES (7,'email','الغزالي Gmail SMTP',1,1,0,15,'POST',NULL,NULL,NULL,'smtp.gmail.com',587,'alghazaliye@gmail.com','v1:VohlIG04Bmf/zO7DJd51MPqbRzJu2BcEjFwebS4FKFNd6C0JhvOcjPI6K9M=','alghazaliye@gmail.com','الغزالي للسفريات والسياحة','tls',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'[]',1,'2026-12-08 04:20:41','2026-12-08 04:20:41',NULL,NULL,NULL,'',0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL),(8,'whatsapp','Ertiqa Soft — واتساب',1,1,0,20,'POST','token','ertiqasoft','https://wsm.ertiqasoft.net/api/',NULL,587,NULL,NULL,NULL,NULL,'tls',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'2026-12-17 00:02:34','2026-12-29 01:48:28','الغزالي','v1:DKyIu1kpkjCY/a6qu3o/1S5CepPuyBpLv/ubB/D/smClAj6MVZvlptY6kvuQtOh8clgkRvIOXGr5zdai3TLQMfwIZtv/AvqYOXp5MLKy2BunNYTOZgbQEskYrMDlSY8C8N9lcEIBlAy7Yu8JvfV1YNlpI/oZjcYf8XWstyDsShgkZvkr3sCsNdXdI5PBUnEkn25J1FRuC7TDKX8D','v1:ibEvZxWWV2hv0jm5hgL7crPgRcxxQ/oOAvrOaoH7UdizyR4Rlg+CbxfmLylmjYLNHh/apsiriGncdc5YJnkI36Ejj8mma9k2+m9j0votaVGZ7HLgiEilp6J/mbvFV9v6sqaLFBpWDCCGM+8VXKG96pz0hzLtBQ5z0YbWxogT3v1qLojs/DJL/w2QbEfbKcbhe8ZagJ9+gTyG6n3WfxVb9HJ7o6bILR1726hGkRhr1Ut+8z6mUCck+ibC9ak9CGuu4i2kl2EUPyhEQ6s+OswWk4uoO0ffPJQITtEPG9lYqrMkF9Kx95w49K8sCWayUspKLXer+NknApQB1t3TEa78T3t+aH35hAp8VhiM1hp9czXQiNJzwG2jgeaN6EH4scqW8fnAZL4ihAXTJXTAP6Y4a5iFOqF3XaLLdmDcAziAWTBFUmBJjU7o7g==','authenticated',1,NULL,'اشتراك نشط — آخر إرسال ناجح (2026-12-29 01:48)',NULL,NULL,NULL,'2026-12-28 23:15:14','2026-12-28 23:15:05','de785654663bef53e927ca3daac17f21166f6309e12800bc8271d29a27c8e200'),(9,'sms','Ertiqa Soft — SMS',1,1,0,20,'POST','token','ertiqasoft','https://wsm.ertiqasoft.net/api/',NULL,587,NULL,NULL,NULL,NULL,'tls',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,1,'2026-12-17 00:02:34','2026-12-28 23:15:05','الغزالي','v1:SE38oD9/HWqXvmIj1GhK7WDKIalJaYKou2Ms+akK7eBdWgFboyb0kM6jG4gBTMPZLtW5HiWn79obKR6lYsDIKdKjcmTU3BfvD/eiBTkS4EPAJpAsM/75vvcV2qqGcvugQJfVYvpb3zQMmcx6POvM9Ox7yTvttmC3UkFhoOPHWLWZ4qdtpBZslDFkKNB4mVDWFqFRL1574dEW9AxU','v1:ibEvZxWWV2hv0jm5hgL7crPgRcxxQ/oOAvrOaoH7UdizyR4Rlg+CbxfmLylmjYLNHh/apsiriGncdc5YJnkI36Ejj8mma9k2+m9j0votaVGZ7HLgiEilp6J/mbvFV9v6sqaLFBpWDCCGM+8VXKG96pz0hzLtBQ5z0YbWxogT3v1qLojs/DJL/w2QbEfbKcbhe8ZagJ9+gTyG6n3WfxVb9HJ7o6bILR1726hGkRhr1Ut+8z6mUCck+ibC9ak9CGuu4i2kl2EUPyhEQ6s+OswWk4uoO0ffPJQITtEPG9lYqrMkF9Kx95w49K8sCWayUspKLXer+NknApQB1t3TEa78T3t+aH35hAp8VhiM1hp9czXQiNJzwG2jgeaN6EH4scqW8fnAZL4ihAXTJXTAP6Y4a5iFOqF3XaLLdmDcAziAWTBFUmBJjU7o7g==','authenticated',1,NULL,NULL,NULL,NULL,NULL,'2026-12-17 03:44:47','2026-12-28 23:15:05','de785654663bef53e927ca3daac17f21166f6309e12800bc8271d29a27c8e200');
/*!40000 ALTER TABLE `otp_providers` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `otp_registration_payloads`
--

DROP TABLE IF EXISTS `otp_registration_payloads`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `otp_registration_payloads` (
  `challenge_id` char(64) NOT NULL,
  `full_name` varchar(180) NOT NULL,
  `email` varchar(190) NOT NULL,
  `phone` varchar(32) NOT NULL,
  `password_hash` varchar(255) NOT NULL,
  `country_id` bigint(20) unsigned NOT NULL,
  `city_id` bigint(20) unsigned DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`challenge_id`),
  KEY `fk_otp_registration_country` (`country_id`),
  KEY `fk_otp_registration_city` (`city_id`),
  CONSTRAINT `fk_otp_registration_challenge` FOREIGN KEY (`challenge_id`) REFERENCES `otp_challenges` (`challenge_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_otp_registration_city` FOREIGN KEY (`city_id`) REFERENCES `cities` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_otp_registration_country` FOREIGN KEY (`country_id`) REFERENCES `countries` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `otp_registration_payloads`
--

LOCK TABLES `otp_registration_payloads` WRITE;
/*!40000 ALTER TABLE `otp_registration_payloads` DISABLE KEYS */;
INSERT INTO `otp_registration_payloads` VALUES ('79d3eb8f90c42e6d3c916df508548a6b50ab39e22dce7beec5c9fcb544abaf35','حساب تجريبي ww770105','ww770105ww@gmail.com','+967770105106','$2y$10$uFXqTPyJiVG3akcLldIIZ.9DEwKzgEDT62W4mSpWZAND1ZV3F/zPK',1,1,'2026-12-08 18:24:35'),('e469b26bff0a4751cdf917eb02a7cf8c108f7d37738a81f72d336a8c29c50588','محمد','ahsush6262626@gmail.com','+967773656316','$2y$10$n0MTqh.IYg5CjuHzBH04xuYiVvTKDqVAIAW5Awc0HaMcXPg/Z1.MO',2,9,'2026-12-17 01:07:29');
/*!40000 ALTER TABLE `otp_registration_payloads` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `otp_settings`
--

DROP TABLE IF EXISTS `otp_settings`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `otp_settings` (
  `id` tinyint(3) unsigned NOT NULL,
  `enabled` tinyint(1) NOT NULL DEFAULT 0,
  `code_length` tinyint(3) unsigned NOT NULL DEFAULT 6,
  `ttl_minutes` smallint(5) unsigned NOT NULL DEFAULT 5,
  `resend_after_seconds` smallint(5) unsigned NOT NULL DEFAULT 60,
  `max_attempts` tinyint(3) unsigned NOT NULL DEFAULT 5,
  `max_sends_per_hour` tinyint(3) unsigned NOT NULL DEFAULT 5,
  `max_sends_per_day` smallint(5) unsigned NOT NULL DEFAULT 20,
  `whatsapp_enabled` tinyint(1) NOT NULL DEFAULT 0,
  `sms_enabled` tinyint(1) NOT NULL DEFAULT 0,
  `email_enabled` tinyint(1) NOT NULL DEFAULT 1,
  `updated_by_user_id` bigint(20) unsigned DEFAULT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `lockout_minutes` smallint(5) unsigned NOT NULL DEFAULT 15,
  `default_channel` varchar(20) NOT NULL DEFAULT '',
  `sender_name` varchar(180) NOT NULL DEFAULT '',
  `brand_color` varchar(20) NOT NULL DEFAULT '',
  `email_template_enabled` tinyint(1) NOT NULL DEFAULT 1,
  `email_template_style` varchar(30) NOT NULL DEFAULT 'brand',
  `email_template_subject` varchar(200) NOT NULL DEFAULT '',
  `email_template_heading` varchar(200) NOT NULL DEFAULT '',
  `email_template_intro` varchar(600) NOT NULL DEFAULT '',
  `email_template_footer` varchar(600) NOT NULL DEFAULT '',
  `whatsapp_template_enabled` tinyint(1) NOT NULL DEFAULT 1,
  `whatsapp_template_body` text DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `fk_otp_settings_user` (`updated_by_user_id`),
  CONSTRAINT `fk_otp_settings_user` FOREIGN KEY (`updated_by_user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `otp_settings`
--

LOCK TABLES `otp_settings` WRITE;
/*!40000 ALTER TABLE `otp_settings` DISABLE KEYS */;
INSERT INTO `otp_settings` VALUES (1,1,6,5,60,5,5,20,1,1,1,1,'2026-12-29 01:48:06',15,'','','',1,'brand','','تأكيد هويتك','','',1,'مرحباً بك في {BRAND} 🚌\n\nرمز التحقق الخاص بك هو:\n\n{OTP_CODE}\n\n⏱ صالح لمدة {EXPIRY_MINUTES} دقائق.\n\nلا تشارك هذا الرمز مع أي شخص.\n\nإذا لم تطلب هذا الرمز، يمكنك تجاهل الرسالة.\n\nفريق {BRAND}\n{TAGLINE}');
/*!40000 ALTER TABLE `otp_settings` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `passenger_field_definitions`
--

DROP TABLE IF EXISTS `passenger_field_definitions`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `passenger_field_definitions` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `field_key` varchar(64) NOT NULL,
  `name_ar` varchar(160) NOT NULL,
  `name_en` varchar(160) NOT NULL DEFAULT '',
  `description_ar` varchar(400) NOT NULL DEFAULT '',
  `description_en` varchar(400) NOT NULL DEFAULT '',
  `field_type` enum('text','number','date','select','multiselect','passport_number','visa_number','phone','email','file','image') NOT NULL DEFAULT 'text',
  `is_core` tinyint(1) NOT NULL DEFAULT 0,
  `is_active` tinyint(1) NOT NULL DEFAULT 0,
  `is_required` tinyint(1) NOT NULL DEFAULT 0,
  `min_length` smallint(5) unsigned DEFAULT NULL,
  `max_length` smallint(5) unsigned DEFAULT NULL,
  `min_value` decimal(14,2) DEFAULT NULL,
  `max_value` decimal(14,2) DEFAULT NULL,
  `input_pattern` varchar(255) NOT NULL DEFAULT '',
  `error_message_ar` varchar(255) NOT NULL DEFAULT '',
  `error_message_en` varchar(255) NOT NULL DEFAULT '',
  `default_value` varchar(255) NOT NULL DEFAULT '',
  `allowed_chars` varchar(160) NOT NULL DEFAULT '',
  `allowed_languages` varchar(160) NOT NULL DEFAULT '',
  `options_json` text DEFAULT NULL,
  `show_on_site` tinyint(1) NOT NULL DEFAULT 1,
  `show_on_app` tinyint(1) NOT NULL DEFAULT 1,
  `depends_on_nationality` varchar(8) NOT NULL DEFAULT '',
  `depends_on_visa_type_id` bigint(20) unsigned DEFAULT NULL,
  `sort_order` smallint(6) NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_pfd_key` (`field_key`),
  KEY `idx_pfd_active_order` (`is_active`,`sort_order`),
  KEY `idx_pfd_depends_visa` (`depends_on_visa_type_id`),
  CONSTRAINT `fk_pfd_depends_visa` FOREIGN KEY (`depends_on_visa_type_id`) REFERENCES `visa_types` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=15 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `passenger_field_definitions`
--

LOCK TABLES `passenger_field_definitions` WRITE;
/*!40000 ALTER TABLE `passenger_field_definitions` DISABLE KEYS */;
INSERT INTO `passenger_field_definitions` VALUES (1,'full_name_ar','الاسم الكامل','Full name','','','text',1,1,1,NULL,NULL,NULL,NULL,'','','','','','',NULL,1,1,'',NULL,1,'2026-12-16 02:15:07','2026-12-16 02:15:07'),(2,'gender','الجنس','Gender','','','select',1,1,1,NULL,NULL,NULL,NULL,'','','','','','',NULL,1,1,'',NULL,2,'2026-12-16 02:15:07','2026-12-16 02:15:07'),(3,'nationality','الجنسية','Nationality','','','select',1,0,0,NULL,NULL,NULL,NULL,'','','','','','','[]',1,1,'',NULL,3,'2026-12-16 02:15:07','2026-12-18 23:23:03'),(4,'phone_country_code','رمز الدولة','Country code','','','text',1,1,1,NULL,NULL,NULL,NULL,'','','','','','',NULL,1,1,'',NULL,4,'2026-12-16 02:15:07','2026-12-16 02:15:07'),(5,'phone','رقم الهاتف','Phone number','','','phone',1,1,1,NULL,NULL,NULL,NULL,'','','','','','',NULL,1,1,'',NULL,5,'2026-12-16 02:15:07','2026-12-16 02:15:07'),(6,'birth_date','تاريخ الميلاد','Birth date','','','date',1,1,1,NULL,NULL,NULL,NULL,'','','','','','',NULL,1,1,'',NULL,6,'2026-12-16 02:15:07','2026-12-16 02:15:07'),(7,'birth_place','مكان الميلاد','Birth place','','','text',1,1,1,NULL,NULL,NULL,NULL,'','','','','','',NULL,1,1,'',NULL,7,'2026-12-16 02:15:07','2026-12-16 03:59:51'),(8,'passport_number','رقم الجواز','Passport number','','','passport_number',1,1,1,NULL,NULL,NULL,NULL,'','','','','','',NULL,1,1,'',NULL,8,'2026-12-16 02:15:07','2026-12-16 02:15:07'),(9,'passport_issue_date','تاريخ إصدار الجواز','Passport issue date','','','date',1,1,1,NULL,NULL,NULL,NULL,'','','','','','',NULL,1,1,'',NULL,9,'2026-12-16 02:15:07','2026-12-16 02:15:07'),(10,'passport_issue_place','مكان إصدار الجواز','Passport issue place','','','text',1,0,0,NULL,NULL,NULL,NULL,'','','','','','','[]',1,1,'',NULL,10,'2026-12-16 02:15:07','2026-12-18 23:23:18'),(11,'visa_type','نوع التأشيرة','Visa type','','','select',1,0,0,NULL,NULL,NULL,NULL,'','','','','','','[]',1,1,'',NULL,11,'2026-12-16 02:15:07','2026-12-18 23:23:25'),(12,'visa_number','رقم التأشيرة','Visa number','','','visa_number',1,0,0,NULL,NULL,NULL,NULL,'','','','','','','[]',1,1,'',NULL,12,'2026-12-16 02:15:07','2026-12-18 23:23:32'),(13,'passport_image','صورة الجواز','Passport image','','','image',1,0,0,NULL,NULL,NULL,NULL,'','','','','','',NULL,1,1,'',NULL,13,'2026-12-16 02:15:07','2026-12-20 03:10:36');
/*!40000 ALTER TABLE `passenger_field_definitions` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `passenger_field_values`
--

DROP TABLE IF EXISTS `passenger_field_values`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `passenger_field_values` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `passenger_id` bigint(20) unsigned DEFAULT NULL,
  `booking_id` bigint(20) unsigned DEFAULT NULL,
  `customer_id` bigint(20) unsigned DEFAULT NULL,
  `field_key` varchar(64) NOT NULL,
  `value_text` text DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_pfv_passenger_field` (`passenger_id`,`field_key`),
  KEY `idx_pfv_booking` (`booking_id`),
  KEY `idx_pfv_customer` (`customer_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `passenger_field_values`
--

LOCK TABLES `passenger_field_values` WRITE;
/*!40000 ALTER TABLE `passenger_field_values` DISABLE KEYS */;
/*!40000 ALTER TABLE `passenger_field_values` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `passengers`
--

DROP TABLE IF EXISTS `passengers`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `passengers` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `customer_id` bigint(20) unsigned DEFAULT NULL,
  `nationality_country_id` bigint(20) unsigned DEFAULT NULL,
  `full_name_ar` varchar(220) NOT NULL,
  `gender` enum('male','female') DEFAULT NULL,
  `phone_country_code` varchar(10) NOT NULL,
  `phone` varchar(32) NOT NULL,
  `passport_number` varchar(64) NOT NULL,
  `birth_date` date NOT NULL,
  `birth_place` varchar(180) NOT NULL,
  `passport_issue_date` date NOT NULL,
  `passport_issue_place` varchar(180) NOT NULL,
  `visa_type_id` bigint(20) unsigned DEFAULT NULL,
  `visa_number` varchar(64) DEFAULT NULL,
  `passport_image_path` varchar(255) DEFAULT NULL,
  `is_saved` tinyint(1) NOT NULL DEFAULT 0,
  `consent_save` tinyint(1) NOT NULL DEFAULT 0,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `saved_at` datetime DEFAULT NULL,
  `updated_by` bigint(20) unsigned DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `idx_passengers_passport` (`passport_number`),
  KEY `fk_passengers_customer` (`customer_id`),
  KEY `idx_passengers_nationality` (`nationality_country_id`),
  KEY `idx_passengers_visa_type` (`visa_type_id`),
  CONSTRAINT `fk_passengers_customer` FOREIGN KEY (`customer_id`) REFERENCES `customers` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_passengers_nationality` FOREIGN KEY (`nationality_country_id`) REFERENCES `countries` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_passengers_visa_type` FOREIGN KEY (`visa_type_id`) REFERENCES `visa_types` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=61 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `passengers`
--

LOCK TABLES `passengers` WRITE;
/*!40000 ALTER TABLE `passengers` DISABLE KEYS */;
INSERT INTO `passengers` VALUES (1,4,NULL,'عميل اختبار دورة كاملة محدث',NULL,'+967','7782018192','E2E2018192','1990-01-01','صنعاء','2020-01-01','صنعاء',NULL,NULL,NULL,0,0,1,NULL,NULL,'2026-08-26 22:29:56','2026-08-26 22:29:56'),(4,6,NULL,'اصيله محمد حسين الغزالي','female','+967','737987541','92567360','2026-08-27','معبر','2026-08-27','عدن',NULL,NULL,NULL,0,0,1,NULL,NULL,'2026-08-26 22:18:09','2026-08-26 22:18:09'),(5,8,NULL,'صلاح','female','+967','770105284','7382727','2026-08-27','ذمار','2026-08-27','عدن',NULL,NULL,NULL,0,0,1,NULL,NULL,'2026-08-26 23:11:51','2026-08-26 23:11:51'),(6,NULL,NULL,'مسافر اختبار الدفع 1','male','+967','700000001','TESTPAY2608270414391','1990-01-01','صنعاء','2020-01-01','صنعاء',NULL,NULL,NULL,0,0,1,NULL,NULL,'2026-08-27 01:14:39','2026-08-27 01:14:39'),(7,NULL,NULL,'مسافر اختبار الدفع 3','male','+967','700000003','TESTPAY2608270414393','1990-01-01','صنعاء','2020-01-01','صنعاء',NULL,NULL,NULL,0,0,1,NULL,NULL,'2026-08-27 01:14:39','2026-08-27 01:14:39'),(8,NULL,NULL,'مسافر اختبار الدفع 1','male','+967','700000001','TESTPAY2608270415231','1990-01-01','صنعاء','2020-01-01','صنعاء',NULL,NULL,NULL,0,0,1,NULL,NULL,'2026-08-27 01:15:23','2026-08-27 01:15:23'),(9,NULL,NULL,'مسافر اختبار الدفع 3','male','+967','700000003','TESTPAY2608270415233','1990-01-01','صنعاء','2020-01-01','صنعاء',NULL,NULL,NULL,0,0,1,NULL,NULL,'2026-08-27 01:15:23','2026-08-27 01:15:23'),(10,NULL,NULL,'مسافر اختبار الدفع 5','male','+967','700000005','TESTPAY2608270415235','1990-01-01','صنعاء','2020-01-01','صنعاء',NULL,NULL,NULL,0,0,1,NULL,NULL,'2026-08-27 01:15:23','2026-08-27 01:15:23'),(11,NULL,NULL,'مسافر اختبار الدفع 1','male','+967','700000001','TESTPAY2608270415591','1990-01-01','صنعاء','2020-01-01','صنعاء',NULL,NULL,NULL,0,0,1,NULL,NULL,'2026-08-27 01:15:59','2026-08-27 01:15:59'),(12,NULL,NULL,'مسافر اختبار الدفع 3','male','+967','700000003','TESTPAY2608270415593','1990-01-01','صنعاء','2020-01-01','صنعاء',NULL,NULL,NULL,0,0,1,NULL,NULL,'2026-08-27 01:15:59','2026-08-27 01:15:59'),(13,NULL,NULL,'مسافر اختبار الدفع 5','male','+967','700000005','TESTPAY2608270415595','1990-01-01','صنعاء','2020-01-01','صنعاء',NULL,NULL,NULL,0,0,1,NULL,NULL,'2026-08-27 01:15:59','2026-08-27 01:15:59'),(24,NULL,NULL,'حجز تجريي','female','+967','738155861','38052945','2026-08-28','معبر','2026-08-28','عدن',NULL,NULL,NULL,0,0,1,NULL,NULL,'2026-08-27 15:04:43','2026-08-27 15:04:43'),(25,9,NULL,'سارة اختبار','female','+967','777000002','YTTEST20260002','1990-01-01','صنعاء','2020-01-01','صنعاء',NULL,NULL,NULL,0,0,1,NULL,NULL,'2026-08-27 18:32:29','2026-08-27 18:32:29'),(26,NULL,NULL,'مكتب دروب اليمن','male','+967','765578678786','58685687456','2026-09-05','افتافت','2026-09-05','غعه',NULL,NULL,NULL,0,0,1,NULL,NULL,'2026-09-05 05:31:40','2026-09-05 05:31:40'),(27,10,NULL,'نسخيتيهينيتثعستؤعيةي نيتيني','male','+967','73845454546','38052945','2026-09-06','معبر','2026-09-06','عدن',NULL,NULL,NULL,0,0,1,NULL,NULL,'2026-09-06 07:44:17','2026-09-06 07:44:17'),(28,NULL,NULL,'mohmed m alkzale','female','+967','770105284','5342','2026-12-07','ذمار','2026-12-07','عدن',NULL,NULL,NULL,0,0,1,NULL,NULL,'2026-12-07 01:00:28','2026-12-07 01:00:28'),(29,NULL,NULL,'الغزالي محمدمحمدحسين','male','+967','770105284','5342','2026-12-07','ذمار','2026-12-07','عدن',NULL,NULL,NULL,0,0,1,NULL,NULL,'2026-12-07 01:46:14','2026-12-07 01:46:14'),(30,16,NULL,'العاصفة الرقمية','male','+967','6858','7585','2026-12-10','ةياس','2026-12-10','عدن',NULL,NULL,NULL,0,0,1,NULL,NULL,'2026-12-10 23:04:54','2026-12-10 23:04:54'),(31,NULL,NULL,'MOHAMED M. AL-GHAZALI','male','+967','770105284','5342','2026-12-04','ذمار','2026-12-11','عدن',NULL,NULL,NULL,0,0,1,NULL,NULL,'2026-12-11 18:49:16','2026-12-14 08:42:43'),(32,NULL,NULL,'MOHAMED M. AL-GHAZALI','male','+967','770105284','586','2026-12-11','ذمار','2026-12-11','بء',NULL,NULL,NULL,0,0,1,NULL,NULL,'2026-12-11 18:49:16','2026-12-11 18:49:16'),(33,NULL,NULL,'الغزالي محمدمحمدحسين','female','+967','6868','5342','2026-12-11','ذمار','2026-12-11','عدن',NULL,NULL,NULL,0,0,1,NULL,NULL,'2026-12-11 19:10:16','2026-12-11 19:10:16'),(34,NULL,NULL,'محمد الغزالي','female','+967','770105284','5757547\\','2026-12-16','ذمار','2026-12-11','ققافتف',NULL,NULL,NULL,0,0,1,NULL,NULL,'2026-12-11 19:10:16','2026-12-11 19:10:16'),(35,NULL,NULL,'محمد محمد حسين الغزالي','male','+967','770105284','58666','2026-12-13','معبر','2026-12-13','عدن',NULL,NULL,NULL,0,0,1,NULL,NULL,'2026-12-13 05:14:52','2026-12-13 05:14:52'),(36,NULL,NULL,'مسافر اختبار وكيل','male','+967','770000001','QA1234567','1990-01-01','صنعاء','2020-01-01','صنعاء',NULL,NULL,NULL,0,0,1,NULL,NULL,'2026-12-14 02:18:03','2026-12-14 02:18:03'),(37,17,NULL,'محمد','male','+967','7381555861','5467676','2026-12-17','صنعاء','2026-12-15','عدن',NULL,NULL,NULL,0,0,1,NULL,NULL,'2026-12-14 02:39:47','2026-12-14 02:39:47'),(39,NULL,NULL,'ام معين','female','+967','12532742','89848122','2026-12-14','ذت','2026-12-14','مرعلت',NULL,NULL,NULL,0,0,1,NULL,NULL,'2026-12-14 03:02:05','2026-12-14 03:02:05'),(46,NULL,NULL,'ام معين','female','+967','12532742','89848','2026-12-14','ذمار','2026-12-14','عدن',NULL,NULL,NULL,0,0,1,NULL,NULL,'2026-12-14 08:47:35','2026-12-14 08:47:35'),(47,NULL,NULL,'ام معين','female','+967','4245324','89848','2026-12-13','ذمار','2026-12-14','مرعلت',NULL,NULL,NULL,0,0,1,NULL,NULL,'2026-12-14 08:50:32','2026-12-14 08:50:32'),(48,18,NULL,'محمد م٩مد','female','+967','5556876464664','6776273727','2026-12-16','معبر','2026-12-17','عدن',NULL,NULL,NULL,0,0,1,NULL,NULL,'2026-12-14 11:40:25','2026-12-14 11:40:25'),(49,20,NULL,'محمد احمد معروف','male','+967','738158864','677776','2026-12-21','معبر','2026-12-15','عدن',NULL,NULL,NULL,0,0,1,NULL,NULL,'2026-12-14 23:09:09','2026-12-14 23:09:09'),(54,32,NULL,'كفايه احمد','male','+967','3553543','656','2026-12-18','معبر','2026-12-18','',NULL,NULL,NULL,0,0,1,NULL,NULL,'2026-12-18 23:39:15','2026-12-18 23:39:15'),(57,31,NULL,'صلاخ','female','+967','75484845','245757','1995-01-01','معبر','2026-12-19','',NULL,NULL,NULL,0,0,1,NULL,NULL,'2026-12-19 01:32:22','2026-12-19 01:32:22'),(58,31,NULL,'محمد','male','+967','8764646','24545546464','1995-01-01','معبر','2026-12-19','',NULL,NULL,NULL,0,0,1,NULL,NULL,'2026-12-19 02:15:40','2026-12-19 02:15:40'),(60,NULL,NULL,'ام معين','male','+967','5487888','89848','2026-12-20','ذمار','2026-12-20','',NULL,NULL,NULL,0,0,1,NULL,NULL,'2026-12-20 02:42:03','2026-12-20 02:42:03');
/*!40000 ALTER TABLE `passengers` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_passengers_before_update` BEFORE UPDATE ON `passengers` FOR EACH ROW BEGIN
    DECLARE v_count INT DEFAULT 0;
    IF NEW.passport_number IS NOT NULL AND NEW.passport_number <> ''
       AND (OLD.passport_number IS NULL OR NEW.passport_number <> OLD.passport_number) THEN
        SELECT COUNT(*) INTO v_count
        FROM booking_passengers bp_self
        INNER JOIN bookings b_self ON b_self.id = bp_self.booking_id AND b_self.status IN ('pending','confirmed')
        INNER JOIN booking_passengers bp_other ON bp_other.booking_id <> bp_self.booking_id
        INNER JOIN bookings b_other ON b_other.id = bp_other.booking_id
                                   AND b_other.trip_id = b_self.trip_id
                                   AND b_other.status IN ('pending','confirmed')
        INNER JOIN passengers p_other ON p_other.id = bp_other.passenger_id
                                     AND p_other.passport_number = NEW.passport_number
        WHERE bp_self.passenger_id = OLD.id;
        IF v_count > 0 THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'DUPLICATE_PASSPORT|رقم الجواز مستخدم لمسافر آخر في هذه الرحلة.';
        END IF;
    END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `passport_rules`
--

DROP TABLE IF EXISTS `passport_rules`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `passport_rules` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `country_id` bigint(20) unsigned DEFAULT NULL,
  `is_enabled` tinyint(1) NOT NULL DEFAULT 0,
  `min_length` smallint(5) unsigned NOT NULL DEFAULT 6,
  `max_length` smallint(5) unsigned NOT NULL DEFAULT 20,
  `allowed_chars` varchar(160) NOT NULL DEFAULT 'latin,digits',
  `regex` varchar(255) NOT NULL DEFAULT '',
  `error_message_ar` varchar(255) NOT NULL DEFAULT '',
  `error_message_en` varchar(255) NOT NULL DEFAULT '',
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `idx_passport_rules_country` (`country_id`)
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `passport_rules`
--

LOCK TABLES `passport_rules` WRITE;
/*!40000 ALTER TABLE `passport_rules` DISABLE KEYS */;
INSERT INTO `passport_rules` VALUES (1,NULL,0,6,20,'latin,digits','','رقم الجواز غير صالح.','Invalid passport number.','2026-12-16 02:15:07','2026-12-16 02:15:07');
/*!40000 ALTER TABLE `passport_rules` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `payment_attempts`
--

DROP TABLE IF EXISTS `payment_attempts`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `payment_attempts` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `booking_id` bigint(20) unsigned NOT NULL,
  `payment_id` bigint(20) unsigned DEFAULT NULL,
  `provider_code` varchar(64) NOT NULL,
  `attempt_type` varchar(32) NOT NULL DEFAULT 'hosted_invoice',
  `idempotency_key` char(36) NOT NULL,
  `provider_payment_id` varchar(160) DEFAULT NULL,
  `provider_invoice_id` varchar(160) DEFAULT NULL,
  `state` varchar(32) NOT NULL DEFAULT 'created',
  `provider_status` varchar(64) DEFAULT NULL,
  `amount` decimal(14,2) NOT NULL,
  `amount_minor` bigint(20) unsigned NOT NULL,
  `currency_id` bigint(20) unsigned NOT NULL,
  `currency_code` char(3) NOT NULL,
  `provider_fee_amount` decimal(14,2) DEFAULT NULL,
  `provider_net_amount` decimal(14,2) DEFAULT NULL,
  `checkout_url` text DEFAULT NULL,
  `request_hash` char(64) DEFAULT NULL,
  `response_json` longtext DEFAULT NULL,
  `last_error` varchar(500) DEFAULT NULL,
  `expires_at` datetime DEFAULT NULL,
  `completed_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_payment_attempt_idempotency` (`provider_code`,`idempotency_key`),
  UNIQUE KEY `uq_payment_attempt_provider_payment` (`provider_code`,`provider_payment_id`),
  UNIQUE KEY `uq_payment_attempt_provider_invoice` (`provider_code`,`provider_invoice_id`),
  KEY `idx_payment_attempt_booking_state` (`booking_id`,`state`,`created_at`),
  KEY `fk_payment_attempt_payment` (`payment_id`),
  KEY `fk_payment_attempt_currency` (`currency_id`),
  CONSTRAINT `fk_payment_attempt_booking` FOREIGN KEY (`booking_id`) REFERENCES `bookings` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_payment_attempt_currency` FOREIGN KEY (`currency_id`) REFERENCES `currencies` (`id`),
  CONSTRAINT `fk_payment_attempt_payment` FOREIGN KEY (`payment_id`) REFERENCES `payments` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `payment_attempts`
--

LOCK TABLES `payment_attempts` WRITE;
/*!40000 ALTER TABLE `payment_attempts` DISABLE KEYS */;
/*!40000 ALTER TABLE `payment_attempts` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `payment_gateway_settings`
--

DROP TABLE IF EXISTS `payment_gateway_settings`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `payment_gateway_settings` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `provider_code` varchar(64) NOT NULL,
  `provider_name` varchar(160) DEFAULT NULL,
  `payment_type` varchar(32) NOT NULL DEFAULT 'gateway',
  `country_code` char(2) DEFAULT NULL,
  `icon_url` varchar(500) DEFAULT NULL,
  `sort_order` int(11) NOT NULL DEFAULT 0,
  `environment` varchar(16) NOT NULL DEFAULT 'sandbox',
  `display_name_ar` varchar(160) NOT NULL,
  `display_name_en` varchar(160) DEFAULT NULL,
  `description` text DEFAULT NULL,
  `is_enabled` tinyint(1) NOT NULL DEFAULT 0,
  `public_key` varchar(500) DEFAULT NULL,
  `secret_ciphertext` text DEFAULT NULL,
  `webhook_secret_ciphertext` text DEFAULT NULL,
  `webhook_url` varchar(500) DEFAULT NULL,
  `merchant_id_ciphertext` text DEFAULT NULL,
  `client_id_ciphertext` text DEFAULT NULL,
  `client_secret_ciphertext` text DEFAULT NULL,
  `min_amount` decimal(14,2) DEFAULT NULL,
  `max_amount` decimal(14,2) DEFAULT NULL,
  `allowed_countries_json` longtext DEFAULT NULL,
  `allowed_currencies_json` longtext DEFAULT NULL,
  `config_json` longtext DEFAULT NULL,
  `updated_by_user_id` bigint(20) unsigned DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_gateway_provider_environment` (`provider_code`,`environment`),
  KEY `fk_gateway_settings_user` (`updated_by_user_id`),
  CONSTRAINT `fk_gateway_settings_user` FOREIGN KEY (`updated_by_user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `payment_gateway_settings`
--

LOCK TABLES `payment_gateway_settings` WRITE;
/*!40000 ALTER TABLE `payment_gateway_settings` DISABLE KEYS */;
INSERT INTO `payment_gateway_settings` VALUES (1,'moyasar',NULL,'gateway',NULL,NULL,0,'sandbox','Moyasar — بيئة الاختبار',NULL,NULL,0,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'2026-12-02 00:04:05','2026-12-02 00:04:05');
/*!40000 ALTER TABLE `payment_gateway_settings` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `payment_webhook_events`
--

DROP TABLE IF EXISTS `payment_webhook_events`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `payment_webhook_events` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `provider_code` varchar(64) NOT NULL,
  `event_id` varchar(160) NOT NULL,
  `event_type` varchar(100) DEFAULT NULL,
  `signature_valid` tinyint(1) NOT NULL DEFAULT 0,
  `payload_hash` char(64) NOT NULL,
  `payload_json` longtext NOT NULL,
  `processing_status` varchar(32) NOT NULL DEFAULT 'received',
  `attempt_count` smallint(5) unsigned NOT NULL DEFAULT 0,
  `last_error` varchar(500) DEFAULT NULL,
  `received_at` datetime NOT NULL DEFAULT current_timestamp(),
  `processed_at` datetime DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_payment_webhook_event` (`provider_code`,`event_id`),
  KEY `idx_payment_webhook_status` (`processing_status`,`received_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `payment_webhook_events`
--

LOCK TABLES `payment_webhook_events` WRITE;
/*!40000 ALTER TABLE `payment_webhook_events` DISABLE KEYS */;
/*!40000 ALTER TABLE `payment_webhook_events` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `payments`
--

DROP TABLE IF EXISTS `payments`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `payments` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `booking_id` bigint(20) unsigned NOT NULL,
  `currency_id` bigint(20) unsigned NOT NULL,
  `exchange_rate` decimal(18,8) DEFAULT NULL,
  `base_amount` decimal(18,2) DEFAULT NULL,
  `amount` decimal(14,2) NOT NULL,
  `provider_fee_amount` decimal(14,2) DEFAULT NULL,
  `provider_net_amount` decimal(14,2) DEFAULT NULL,
  `provider_currency_code` char(3) DEFAULT NULL,
  `payment_method` enum('cash','bank_transfer','wallet','card','other') NOT NULL,
  `payment_channel` varchar(32) DEFAULT NULL,
  `gateway_provider` varchar(64) DEFAULT NULL,
  `provider_payment_id` varchar(160) DEFAULT NULL,
  `provider_invoice_id` varchar(160) DEFAULT NULL,
  `provider_status` varchar(64) DEFAULT NULL,
  `gateway_environment` varchar(16) DEFAULT NULL,
  `bank_id` bigint(20) unsigned DEFAULT NULL,
  `status` enum('pending','completed','failed','refunded') NOT NULL DEFAULT 'pending',
  `internal_state` varchar(32) NOT NULL DEFAULT 'pending',
  `reference_number` varchar(128) DEFAULT NULL,
  `receipt_image_path` varchar(500) DEFAULT NULL,
  `metadata_json` longtext DEFAULT NULL,
  `received_by_user_id` bigint(20) unsigned DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `fk_payments_booking` (`booking_id`),
  KEY `fk_payments_currency` (`currency_id`),
  KEY `fk_payments_receiver` (`received_by_user_id`),
  KEY `idx_payments_bank` (`bank_id`),
  CONSTRAINT `fk_payments_bank` FOREIGN KEY (`bank_id`) REFERENCES `banks` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_payments_booking` FOREIGN KEY (`booking_id`) REFERENCES `bookings` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_payments_currency` FOREIGN KEY (`currency_id`) REFERENCES `currencies` (`id`),
  CONSTRAINT `fk_payments_receiver` FOREIGN KEY (`received_by_user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=51 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `payments`
--

LOCK TABLES `payments` WRITE;
/*!40000 ALTER TABLE `payments` DISABLE KEYS */;
INSERT INTO `payments` VALUES (1,35,1,1.00000000,20000.00,20000.00,NULL,NULL,NULL,'cash','company',NULL,NULL,NULL,NULL,NULL,NULL,'completed','pending','TEST-COMPANY',NULL,NULL,1,'2026-08-27 01:14:39','2026-12-20 01:52:48'),(2,36,1,1.00000000,20000.00,20000.00,NULL,NULL,NULL,'bank_transfer','bank_transfer',NULL,NULL,NULL,NULL,NULL,NULL,'completed','pending','TEST-BANK_TRANSFER',NULL,NULL,1,'2026-08-27 01:14:39','2026-12-20 01:52:48'),(3,38,1,1.00000000,20000.00,20000.00,NULL,NULL,NULL,'cash','company',NULL,NULL,NULL,NULL,NULL,NULL,'completed','pending','TEST-COMPANY',NULL,NULL,1,'2026-08-27 01:15:23','2026-12-20 01:52:48'),(4,39,1,1.00000000,20000.00,20000.00,NULL,NULL,NULL,'bank_transfer','bank_transfer',NULL,NULL,NULL,NULL,NULL,NULL,'completed','pending','TEST-BANK_TRANSFER',NULL,NULL,1,'2026-08-27 01:15:23','2026-12-20 01:52:48'),(5,40,1,1.00000000,20000.00,20000.00,NULL,NULL,NULL,'cash','agent',NULL,NULL,NULL,NULL,NULL,NULL,'completed','pending','TEST-AGENT',NULL,NULL,1,'2026-08-27 01:15:23','2026-12-20 01:52:48'),(6,41,1,1.00000000,20000.00,20000.00,NULL,NULL,NULL,'cash','company',NULL,NULL,NULL,NULL,NULL,NULL,'completed','pending','TEST-COMPANY',NULL,NULL,1,'2026-08-27 01:15:59','2026-12-20 01:52:48'),(7,42,1,1.00000000,20000.00,20000.00,NULL,NULL,NULL,'bank_transfer','bank_transfer',NULL,NULL,NULL,NULL,NULL,NULL,'completed','pending','TEST-BANK_TRANSFER',NULL,NULL,1,'2026-08-27 01:15:59','2026-12-20 01:52:48'),(8,43,1,1.00000000,20000.00,20000.00,NULL,NULL,NULL,'cash','agent',NULL,NULL,NULL,NULL,NULL,NULL,'completed','pending','TEST-AGENT',NULL,NULL,1,'2026-08-27 01:15:59','2026-12-20 01:52:48'),(19,61,1,1.00000000,50000.00,50000.00,NULL,NULL,NULL,'cash','agent',NULL,NULL,NULL,NULL,NULL,NULL,'pending','pending',NULL,NULL,NULL,NULL,'2026-08-27 15:04:43','2026-12-20 01:52:48'),(20,62,1,1.00000000,50000.00,50000.00,NULL,NULL,NULL,'cash','agent',NULL,NULL,NULL,NULL,NULL,NULL,'pending','pending',NULL,NULL,NULL,NULL,'2026-08-27 18:32:29','2026-12-20 01:52:48'),(21,63,1,1.00000000,50000.00,50000.00,NULL,NULL,NULL,'bank_transfer','bank_transfer',NULL,NULL,NULL,NULL,NULL,1,'pending','pending','3475863878',NULL,NULL,NULL,'2026-09-05 05:31:40','2026-12-20 01:52:48'),(22,64,3,1.00000000,250.00,250.00,NULL,NULL,NULL,'cash','company',NULL,NULL,NULL,NULL,NULL,NULL,'pending','pending',NULL,NULL,NULL,NULL,'2026-09-06 07:44:17','2026-12-20 01:52:48'),(23,65,1,1.00000000,50000.00,50000.00,NULL,NULL,NULL,'cash','agent',NULL,NULL,NULL,NULL,NULL,NULL,'pending','pending',NULL,NULL,NULL,NULL,'2026-12-07 01:00:28','2026-12-20 01:52:48'),(26,68,1,1.00000000,100000.00,100000.00,NULL,NULL,NULL,'cash','agent',NULL,NULL,NULL,NULL,NULL,NULL,'pending','pending',NULL,NULL,NULL,NULL,'2026-12-11 18:49:16','2026-12-20 01:52:48'),(27,69,1,1.00000000,100000.00,100000.00,NULL,NULL,NULL,'cash','agent',NULL,NULL,NULL,NULL,NULL,NULL,'pending','pending',NULL,NULL,NULL,NULL,'2026-12-11 19:10:16','2026-12-20 01:52:48'),(28,70,1,1.00000000,50000.00,50000.00,NULL,NULL,NULL,'cash','agent',NULL,NULL,NULL,NULL,NULL,NULL,'pending','pending',NULL,NULL,NULL,NULL,'2026-12-13 05:14:52','2026-12-20 01:52:48'),(39,82,1,1.00000000,60000.00,60000.00,NULL,NULL,NULL,'cash','agent',NULL,NULL,NULL,NULL,NULL,NULL,'completed','pending',NULL,NULL,NULL,26,'2026-12-14 08:50:32','2026-12-20 01:52:48'),(40,83,1,1.00000000,60000.00,60000.00,NULL,NULL,NULL,'cash','agent',NULL,NULL,NULL,NULL,NULL,NULL,'pending','pending','6672',NULL,NULL,NULL,'2026-12-14 11:40:25','2026-12-20 01:52:48'),(41,84,1,1.00000000,60000.00,60000.00,NULL,NULL,NULL,'cash','agent',NULL,NULL,NULL,NULL,NULL,NULL,'pending','pending',NULL,NULL,NULL,NULL,'2026-12-14 23:09:09','2026-12-20 01:52:48'),(44,100,1,1.00000000,50000.00,50000.00,NULL,NULL,NULL,'cash','agent',NULL,NULL,NULL,NULL,NULL,NULL,'pending','pending',NULL,NULL,NULL,NULL,'2026-12-18 23:39:15','2026-12-20 01:52:48'),(47,103,1,1.00000000,50000.00,50000.00,NULL,NULL,NULL,'cash','agent',NULL,NULL,NULL,NULL,NULL,NULL,'pending','pending',NULL,NULL,NULL,NULL,'2026-12-19 01:32:22','2026-12-20 01:52:48'),(48,104,1,1.00000000,50000.00,50000.00,NULL,NULL,NULL,'cash','agent',NULL,NULL,NULL,NULL,NULL,NULL,'pending','pending',NULL,NULL,NULL,NULL,'2026-12-19 02:15:40','2026-12-20 01:52:48'),(50,106,1,1.00000000,50000.00,50000.00,NULL,NULL,NULL,'cash','agent',NULL,NULL,NULL,NULL,NULL,NULL,'completed','pending',NULL,NULL,NULL,26,'2026-12-20 02:42:03','2026-12-20 02:42:03');
/*!40000 ALTER TABLE `payments` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_payments_fx_snapshot` BEFORE INSERT ON `payments`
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
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_payments_after_update` AFTER UPDATE ON `payments` FOR EACH ROW BEGIN
    IF NEW.status = 'completed' AND OLD.status <> 'completed' THEN
        UPDATE bookings
        SET payment_status = 'paid'
        WHERE id = NEW.booking_id AND payment_status <> 'paid';
    END IF;
    IF NEW.status = 'refunded' AND OLD.status <> 'refunded' THEN
        UPDATE bookings
        SET payment_status = 'refunded'
        WHERE id = NEW.booking_id;
    END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `permissions`
--

DROP TABLE IF EXISTS `permissions`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `permissions` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `code` varchar(80) NOT NULL,
  `name_ar` varchar(160) NOT NULL,
  `module_code` varchar(64) NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `code` (`code`)
) ENGINE=InnoDB AUTO_INCREMENT=1446919 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `permissions`
--

LOCK TABLES `permissions` WRITE;
/*!40000 ALTER TABLE `permissions` DISABLE KEYS */;
INSERT INTO `permissions` VALUES (1,'create_booking','إنشاء حجز','bookings','2026-08-26 19:36:29'),(2,'manage_roles_permissions','إدارة الأدوار والصلاحيات','users','2026-08-27 00:12:19'),(3,'manage_users','إدارة المستخدمين','users','2026-08-27 00:12:19'),(4,'view_all_bookings','عرض جميع الحجوزات','bookings','2026-08-27 00:12:19'),(5,'view_company_bookings','عرض حجوزات الشركة','bookings','2026-08-27 00:12:19'),(7,'confirm_booking','تأكيد الحجز وإصدار التذاكر','bookings','2026-08-27 00:12:19'),(8,'reject_booking','رفض أو إلغاء الحجز بسبب','bookings','2026-08-27 00:12:19'),(9,'manage_payments','إدارة الدفع والمبالغ الداخلية','finance','2026-08-27 00:12:19'),(10,'view_financial_reports','عرض التقارير المالية','finance','2026-08-27 00:12:19'),(11,'view_reports','عرض التقارير التشغيلية','reports','2026-08-27 00:12:19'),(12,'manage_trips','إدارة الرحلات','trips','2026-08-27 00:12:19'),(13,'manage_routes','إدارة المسارات','routes','2026-08-27 00:12:19'),(14,'manage_companies','إدارة الشركات','companies','2026-08-27 00:12:19'),(15,'manage_agents','إدارة الوكلاء','agents','2026-08-27 00:12:19'),(16,'manage_buses','إدارة الباصات','buses','2026-08-27 00:12:19'),(17,'manage_countries','إدارة الدول والمدن','references','2026-08-27 00:12:19'),(18,'manage_settings','إدارة الإعدادات والبيانات المرجعية','settings','2026-08-27 00:12:19'),(8119,'receive_payment','تأكيد استلام الدفع وتسجيل الحركة المالية','finance','2026-08-27 00:57:51'),(37819,'view_payments','عرض سجل المدفوعات ومحاولاتها','finance','2026-08-27 17:37:35'),(37820,'manage_payment_settings','إدارة إعدادات بوابات الدفع','finance','2026-08-27 17:37:35'),(37821,'refund_payments','تنفيذ أو طلب استرداد المدفوعات','finance','2026-08-27 17:37:35'),(37822,'view_invoices','عرض الفواتير واللقطات الضريبية','finance','2026-08-27 17:37:35'),(37823,'manage_tax_settings','إدارة إعدادات الضريبة والفوترة','finance','2026-08-27 17:37:35'),(46873,'languages.view','عرض إدارة اللغات','languages','2026-08-27 22:27:15'),(46874,'languages.create','إضافة لغة','languages','2026-08-27 22:27:15'),(46875,'languages.update','تعديل اللغات','languages','2026-08-27 22:27:15'),(46876,'languages.delete','تعطيل اللغات','languages','2026-08-27 22:27:15'),(46877,'translations.view','عرض الترجمة المركزية','translations','2026-08-27 22:27:15'),(46878,'translations.update','تعديل الترجمات','translations','2026-08-27 22:27:15'),(527067,'search_trips','البحث عن الرحلات','agent_portal','2026-12-11 00:01:13'),(527068,'view_available_trips','مشاهدة الرحلات المتاحة','agent_portal','2026-12-11 00:01:13'),(527069,'view_own_bookings','مشاهدة حجوزات الوكيل','agent_portal','2026-12-11 00:01:13'),(527070,'view_own_tickets','مشاهدة تذاكر الوكيل','agent_portal','2026-12-11 00:01:13'),(527071,'print_tickets','طباعة التذاكر','agent_portal','2026-12-11 00:01:13'),(527072,'request_cancel','تقديم طلب إلغاء','agent_portal','2026-12-11 00:01:13'),(527073,'request_modify','تقديم طلب تعديل','agent_portal','2026-12-11 00:01:13'),(527074,'request_route_change','تقديم طلب تغيير مسار','agent_portal','2026-12-11 00:01:13'),(527075,'view_request_status','مشاهدة حالة الطلبات','agent_portal','2026-12-11 00:01:13'),(527076,'view_agent_reports','مشاهدة تقارير الوكيل','agent_portal','2026-12-11 00:01:13'),(527077,'view_company_agents','مشاهدة وكلاء الشركة','company','2026-12-11 00:01:13'),(527078,'manage_agent_requests','إدارة طلبات الوكلاء','company','2026-12-11 00:01:13'),(527079,'approve_agent_requests','قبول ورفض طلبات الوكلاء','company','2026-12-11 00:01:13'),(527080,'manage_fee_policies','إدارة سياسات الغرامات','company','2026-12-11 00:01:13'),(527081,'view_company_reports','مشاهدة تقارير الشركة','company','2026-12-11 00:01:13'),(527082,'manage_company_staff','إدارة موظفي الشركة','company','2026-12-11 00:01:13'),(527083,'manage_platform_requests','إدارة طلبات المنصة','platform','2026-12-11 00:01:13'),(527084,'manage_platform_policies','إدارة السياسات العامة','platform','2026-12-11 00:01:13'),(527085,'view_company_tickets','مشاهدة تذاكر الشركة','company','2026-12-11 00:01:13'),(531919,'manage_company_cities','إدارة مدن الشركة','company','2026-12-11 00:32:12'),(531920,'manage_company_currencies','إدارة عملات الشركة','company','2026-12-11 00:32:12'),(539026,'manage_company_finance','إدارة مالية الشركة','company','2026-12-11 01:19:04'),(539027,'view_company_finance','مشاهدة مالية الشركة','company','2026-12-11 01:19:04'),(539028,'view_company_audit','مشاهدة سجل تدقيق الشركة','company','2026-12-11 01:19:04'),(616662,'request_reschedule','تقديم طلب تأجيل رحلة','agent_portal','2026-12-13 03:38:52'),(652362,'request_time_change','تقديم طلب تعديل وقت الرحلة','agent_portal','2026-12-14 03:09:35'),(809105,'manage_passenger_fields','إدارة حقول المسافرين الديناميكية','bookings','2026-12-16 02:22:27'),(809106,'manage_visa_types','إدارة أنواع التأشيرات','bookings','2026-12-16 02:22:27'),(809107,'manage_passport_rules','إدارة قواعد رقم الجواز','bookings','2026-12-16 02:22:27'),(809108,'manage_registration_settings','إدارة إعدادات تسجيل العملاء','settings','2026-12-16 02:22:27'),(809109,'manage_customer_accounts','إدارة إعدادات حساب العميل','customers','2026-12-16 02:22:27'),(809110,'manage_saved_passengers','إدارة المسافرين المحفوظين','customers','2026-12-16 02:22:27'),(809111,'manage_trusted_devices','إدارة الأجهزة الموثوقة','security','2026-12-16 02:22:27'),(809112,'manage_sessions','إدارة الجلسات','security','2026-12-16 02:22:27'),(809113,'manage_otp_settings','إدارة إعدادات OTP','security','2026-12-16 02:22:27'),(809114,'manage_ticket_templates','إدارة تصميم التذاكر','ticket','2026-12-16 02:22:27'),(809115,'manage_android_app','إدارة تطبيق Android','android','2026-12-16 02:22:27'),(809116,'manage_android_connection','إدارة إعدادات الاتصال بالخادم','android','2026-12-16 02:22:27'),(809117,'manage_app_versions','إدارة إصدارات التطبيق','android','2026-12-16 02:22:27'),(809118,'manage_error_reports','إدارة سجل أخطاء التطبيق','android','2026-12-16 02:22:27'),(1171609,'adjust_approved_penalty','تعديل الغرامة المعتمدة لطلب','fee_policies','2026-12-20 03:06:59'),(1171610,'view_penalties_log','عرض سجل الغرامات والعمليات المالية','fee_policies','2026-12-20 03:06:59'),(1172303,'request_refund','تقديم طلب استرداد مالي','agent_portal','2026-12-20 03:07:35'),(1258390,'cms.view','عرض محتوى الموقع','cms','2026-12-26 02:35:04'),(1258391,'cms.pages.manage','إدارة صفحات الموقع','cms','2026-12-26 02:35:04'),(1258392,'cms.media.manage','إدارة مكتبة الوسائط','cms','2026-12-26 02:35:04'),(1258393,'cms.menus.manage','إدارة القوائم والروابط','cms','2026-12-26 02:35:04'),(1258394,'cms.seo.manage','إدارة SEO وإعادة التوجيه','cms','2026-12-26 02:35:04'),(1258395,'cms.settings.manage','إدارة إعدادات المحتوى','cms','2026-12-26 02:35:04'),(1293226,'cms.content.manage','إدارة المحتوى الديناميكي','cms','2026-12-26 04:03:19'),(1306299,'cms.components.manage','إدارة مكونات CMS القابلة لإعادة الاستخدام','cms','2026-12-26 04:35:16'),(1309354,'cms.content.create','إنشاء المحتوى','cms','2026-12-27 22:22:42'),(1309355,'cms.content.edit','تعديل المحتوى','cms','2026-12-27 22:22:42'),(1309356,'cms.content.delete','حذف واستعادة المحتوى','cms','2026-12-27 22:22:42'),(1309357,'cms.content.submit','إرسال المحتوى للمراجعة','cms','2026-12-27 22:22:42'),(1309358,'cms.content.approve','اعتماد المحتوى','cms','2026-12-27 22:22:42'),(1309359,'cms.content.publish','نشر المحتوى','cms','2026-12-27 22:22:42'),(1326302,'cms.design.manage','تحرير تصميم الموقع بالكامل','cms','2026-12-27 22:45:32'),(1326303,'cms.design.publish','نشر تصميم الموقع','cms','2026-12-27 22:45:32');
/*!40000 ALTER TABLE `permissions` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `platform_fee_policy`
--

DROP TABLE IF EXISTS `platform_fee_policy`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `platform_fee_policy` (
  `id` tinyint(3) unsigned NOT NULL,
  `policy_name` varchar(191) DEFAULT NULL,
  `cancellation_fee_percent` decimal(6,3) NOT NULL DEFAULT 0.000,
  `cancellation_fee_fixed` decimal(14,2) NOT NULL DEFAULT 0.00,
  `modification_fee_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `route_change_fee_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `allow_cancel` tinyint(1) NOT NULL DEFAULT 1,
  `allow_modify` tinyint(1) NOT NULL DEFAULT 1,
  `allow_route_change` tinyint(1) NOT NULL DEFAULT 1,
  `cancel_min_hours_before` int(11) NOT NULL DEFAULT 0,
  `modify_min_hours_before` int(11) NOT NULL DEFAULT 0,
  `terms_ar` varchar(1200) DEFAULT NULL,
  `updated_by_user_id` bigint(20) unsigned DEFAULT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `allow_reschedule` tinyint(1) NOT NULL DEFAULT 1,
  `reschedule_fee_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `reschedule_min_hours_before` int(11) NOT NULL DEFAULT 0,
  `policy_description` varchar(1000) DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `effective_from` datetime DEFAULT NULL,
  `effective_to` datetime DEFAULT NULL,
  `currency_id` bigint(20) unsigned DEFAULT NULL,
  `min_penalty` decimal(14,2) NOT NULL DEFAULT 0.00,
  `max_penalty` decimal(14,2) DEFAULT NULL,
  `requires_approval` tinyint(1) NOT NULL DEFAULT 0,
  `notes_ar` varchar(1000) DEFAULT NULL,
  `free_period_hours` int(11) NOT NULL DEFAULT 0,
  `free_period_unit` enum('hours','days') NOT NULL DEFAULT 'hours',
  `cancel_calc_method` enum('percent','fixed','both') NOT NULL DEFAULT 'both',
  `allow_modify_count` int(11) NOT NULL DEFAULT 0,
  `modify_last_hours_before` int(11) NOT NULL DEFAULT 0,
  `route_change_last_hours_before` int(11) NOT NULL DEFAULT 0,
  `no_show_enabled` tinyint(1) NOT NULL DEFAULT 0,
  `no_show_fee_percent` decimal(6,3) NOT NULL DEFAULT 0.000,
  `no_show_fee_fixed` decimal(14,2) NOT NULL DEFAULT 0.00,
  `no_show_non_refundable_percent` decimal(6,3) NOT NULL DEFAULT 0.000,
  `no_show_requires_approval` tinyint(1) NOT NULL DEFAULT 0,
  `refund_enabled` tinyint(1) NOT NULL DEFAULT 0,
  `refund_period_hours` int(11) NOT NULL DEFAULT 0,
  `refund_fee_percent` decimal(6,3) NOT NULL DEFAULT 0.000,
  `refund_fee_fixed` decimal(14,2) NOT NULL DEFAULT 0.00,
  `refund_min_fee` decimal(14,2) NOT NULL DEFAULT 0.00,
  `refund_max_fee` decimal(14,2) DEFAULT NULL,
  `refund_requires_approval` tinyint(1) NOT NULL DEFAULT 0,
  `refund_method` varchar(191) DEFAULT NULL,
  `refund_processing_days` int(11) NOT NULL DEFAULT 0,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `platform_fee_policy`
--

LOCK TABLES `platform_fee_policy` WRITE;
/*!40000 ALTER TABLE `platform_fee_policy` DISABLE KEYS */;
INSERT INTO `platform_fee_policy` VALUES (1,NULL,0.000,0.00,0.00,0.00,1,1,1,0,0,NULL,1,'2026-12-11 00:12:07',1,0.00,0,NULL,1,NULL,NULL,NULL,0.00,NULL,0,NULL,0,'hours','both',0,0,0,0,0.000,0.00,0.000,0,0,0,0.000,0.00,0.00,NULL,0,NULL,0);
/*!40000 ALTER TABLE `platform_fee_policy` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `public_page_settings`
--

DROP TABLE IF EXISTS `public_page_settings`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `public_page_settings` (
  `id` tinyint(3) unsigned NOT NULL AUTO_INCREMENT,
  `page_key` varchar(40) NOT NULL,
  `is_visible` tinyint(1) NOT NULL DEFAULT 1,
  `title_ar` varchar(180) NOT NULL,
  `intro_ar` varchar(500) DEFAULT NULL,
  `body_ar` text DEFAULT NULL,
  `updated_by` bigint(20) unsigned DEFAULT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `page_key` (`page_key`)
) ENGINE=InnoDB AUTO_INCREMENT=256 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `public_page_settings`
--

LOCK TABLES `public_page_settings` WRITE;
/*!40000 ALTER TABLE `public_page_settings` DISABLE KEYS */;
INSERT INTO `public_page_settings` VALUES (1,'about',1,'من نحن','منصة رقمية تساعد المسافرين على البحث عن الرحلات وإرسال طلبات الحجز بسهولة.','ابدأ بتحديد مدينة الانطلاق ومدينة الوصول وتاريخ السفر، ثم اختر الرحلة والمقاعد المناسبة وأكمل بيانات المسافرين.',NULL,'2026-08-27 23:48:23'),(2,'contact',1,'اتصل بنا','قنوات التواصل المعتمدة التي يديرها المشرف من لوحة التحكم.','يمكنك التواصل مع فريق منصة رِحلة عبر القنوات النشطة الظاهرة في هذه الصفحة.',NULL,'2026-08-27 23:48:23'),(3,'privacy',1,'السياسة والخصوصية','نحافظ على بيانات الحساب والحجز ونستخدمها لتقديم خدمات المنصة.','يتطلب إتمام طلب الحجز تسجيل الدخول وإدخال بيانات المسافرين المطلوبة للتذكرة. لا تعرض هذه الصفحة وعودًا أو قنوات اتصال غير منشورة في النظام.',NULL,'2026-08-27 23:48:23'),(4,'developers',1,'مركز المطورين وواجهة API','توثيق التكامل الفعلي مع منصة رِحلة.','يمكن لشركات النقل والمطورين ربط أنظمتهم مع منصة رِحلة باستخدام واجهات API وفق الصلاحيات وقواعد الأمان المعتمدة.',NULL,'2026-08-27 23:48:23');
/*!40000 ALTER TABLE `public_page_settings` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `reference_sequences`
--

DROP TABLE IF EXISTS `reference_sequences`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `reference_sequences` (
  `prefix` char(2) NOT NULL,
  `next_value` bigint(20) unsigned NOT NULL DEFAULT 0,
  PRIMARY KEY (`prefix`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `reference_sequences`
--

LOCK TABLES `reference_sequences` WRITE;
/*!40000 ALTER TABLE `reference_sequences` DISABLE KEYS */;
INSERT INTO `reference_sequences` VALUES ('BK',991011),('TK',874400);
/*!40000 ALTER TABLE `reference_sequences` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `refunds`
--

DROP TABLE IF EXISTS `refunds`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `refunds` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `payment_id` bigint(20) unsigned NOT NULL,
  `currency_id` bigint(20) unsigned NOT NULL,
  `amount` decimal(14,2) NOT NULL,
  `status` varchar(32) NOT NULL DEFAULT 'pending',
  `provider_refund_id` varchar(160) DEFAULT NULL,
  `provider_payment_id` varchar(160) DEFAULT NULL,
  `idempotency_key` char(36) DEFAULT NULL,
  `gateway_fee_amount` decimal(14,2) DEFAULT NULL,
  `net_refund_amount` decimal(14,2) DEFAULT NULL,
  `reason_ar` varchar(500) NOT NULL,
  `failure_reason` varchar(500) DEFAULT NULL,
  `approved_by_user_id` bigint(20) unsigned DEFAULT NULL,
  `refunded_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_refunds_idempotency` (`idempotency_key`),
  KEY `fk_refunds_payment` (`payment_id`),
  KEY `fk_refunds_currency` (`currency_id`),
  KEY `fk_refunds_approver` (`approved_by_user_id`),
  CONSTRAINT `fk_refunds_approver` FOREIGN KEY (`approved_by_user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_refunds_currency` FOREIGN KEY (`currency_id`) REFERENCES `currencies` (`id`),
  CONSTRAINT `fk_refunds_payment` FOREIGN KEY (`payment_id`) REFERENCES `payments` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `refunds`
--

LOCK TABLES `refunds` WRITE;
/*!40000 ALTER TABLE `refunds` DISABLE KEYS */;
/*!40000 ALTER TABLE `refunds` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `registration_settings`
--

DROP TABLE IF EXISTS `registration_settings`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `registration_settings` (
  `id` tinyint(3) unsigned NOT NULL,
  `email_visible` tinyint(1) NOT NULL DEFAULT 1,
  `email_required` tinyint(1) NOT NULL DEFAULT 1,
  `phone_visible` tinyint(1) NOT NULL DEFAULT 1,
  `phone_required` tinyint(1) NOT NULL DEFAULT 1,
  `full_name_required` tinyint(1) NOT NULL DEFAULT 1,
  `username_enabled` tinyint(1) NOT NULL DEFAULT 0,
  `password_min_length` tinyint(3) unsigned NOT NULL DEFAULT 8,
  `updated_by` bigint(20) unsigned DEFAULT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `registration_settings`
--

LOCK TABLES `registration_settings` WRITE;
/*!40000 ALTER TABLE `registration_settings` DISABLE KEYS */;
INSERT INTO `registration_settings` VALUES (1,1,1,1,1,1,0,8,50,'2026-12-16 03:24:00');
/*!40000 ALTER TABLE `registration_settings` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `role_permissions`
--

DROP TABLE IF EXISTS `role_permissions`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `role_permissions` (
  `role_id` bigint(20) unsigned NOT NULL,
  `permission_id` bigint(20) unsigned NOT NULL,
  PRIMARY KEY (`role_id`,`permission_id`),
  KEY `fk_role_permissions_permission` (`permission_id`),
  CONSTRAINT `fk_role_permissions_permission` FOREIGN KEY (`permission_id`) REFERENCES `permissions` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_role_permissions_role` FOREIGN KEY (`role_id`) REFERENCES `roles` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `role_permissions`
--

LOCK TABLES `role_permissions` WRITE;
/*!40000 ALTER TABLE `role_permissions` DISABLE KEYS */;
INSERT INTO `role_permissions` VALUES (1,1),(2,1),(2,5),(2,527067),(2,527068),(2,527069),(2,527070),(2,527071),(2,527072),(2,527073),(2,527074),(2,527075),(2,527076),(2,616662),(2,652362),(2,1172303),(3,527077),(3,527081),(3,527083),(3,527084),(3,531919),(3,531920),(3,539026),(3,539027),(3,539028),(3,1326302),(3,1326303),(4,1),(4,2),(4,3),(4,5),(4,7),(4,8),(4,11),(4,12),(4,13),(4,15),(4,16),(4,527077),(4,527078),(4,527079),(4,527080),(4,527081),(4,527082),(4,527085),(4,531919),(4,531920),(4,539026),(4,539027),(4,539028),(4,809105),(4,809106),(4,809107),(4,809108),(4,809109),(4,809110),(4,809111),(4,809112),(4,809113),(4,809114),(4,809115),(4,809116),(4,809117),(4,809118),(4,1171609),(4,1171610),(5,1),(5,5),(5,7),(5,8),(5,527077),(5,527078),(5,527079),(5,527085),(5,1171609),(5,1171610),(6,5),(6,9),(6,10),(6,11),(6,8119),(6,37819),(6,37820),(6,37821),(6,37822),(6,37823),(6,539026),(6,539027),(6,539028),(6,1171609),(6,1171610),(7,5),(7,11),(7,37819),(7,37822),(7,809110),(125432,1258390),(125432,1258391),(125432,1258392),(125432,1258393),(125432,1258394),(125432,1258395),(125432,1293226),(125432,1306299),(125432,1309354),(125432,1309355),(125432,1309356),(125432,1309357),(125432,1309358),(125432,1309359),(125432,1326302),(125432,1326303),(132543,1258390),(132543,1309354),(132543,1309355),(132543,1309357),(132544,1258390),(132544,1309358),(132545,1258390),(132545,1309359);
/*!40000 ALTER TABLE `role_permissions` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `roles`
--

DROP TABLE IF EXISTS `roles`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `roles` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `code` varchar(64) NOT NULL,
  `name_ar` varchar(120) NOT NULL,
  `is_system` tinyint(1) NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `code` (`code`)
) ENGINE=InnoDB AUTO_INCREMENT=151740 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `roles`
--

LOCK TABLES `roles` WRITE;
/*!40000 ALTER TABLE `roles` DISABLE KEYS */;
INSERT INTO `roles` VALUES (1,'customer','عميل',0,'2026-08-26 19:36:29'),(2,'agent','وكيل',1,'2026-08-26 19:36:29'),(3,'super_admin','مدير النظام',1,'2026-08-26 19:52:00'),(4,'company_admin','مدير شركة',1,'2026-08-27 00:12:19'),(5,'booking_officer','موظف حجوزات',1,'2026-08-27 00:12:19'),(6,'accountant','محاسب',1,'2026-08-27 00:12:19'),(7,'support','موظف دعم',1,'2026-08-27 00:12:19'),(22944,'user','مستخدم',0,'2026-12-03 20:56:51'),(22945,'driver','سائق',0,'2026-12-03 20:56:51'),(125432,'content_manager','مدير المحتوى',0,'2026-12-26 02:35:04'),(132543,'content_writer','كاتب محتوى',0,'2026-12-27 22:22:42'),(132544,'content_reviewer','مراجع محتوى',0,'2026-12-27 22:22:42'),(132545,'content_publisher','ناشر محتوى',0,'2026-12-27 22:22:42');
/*!40000 ALTER TABLE `roles` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `route_segments`
--

DROP TABLE IF EXISTS `route_segments`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `route_segments` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `route_id` bigint(20) unsigned NOT NULL,
  `origin_stop_id` bigint(20) unsigned NOT NULL,
  `destination_stop_id` bigint(20) unsigned NOT NULL,
  `origin_order` smallint(5) unsigned NOT NULL,
  `destination_order` smallint(5) unsigned NOT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_route_segment` (`route_id`,`origin_stop_id`,`destination_stop_id`),
  KEY `idx_segment_search` (`route_id`,`origin_order`,`destination_order`),
  KEY `fk_segments_origin` (`origin_stop_id`),
  KEY `fk_segments_destination` (`destination_stop_id`),
  CONSTRAINT `fk_segments_destination` FOREIGN KEY (`destination_stop_id`) REFERENCES `route_stops` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_segments_origin` FOREIGN KEY (`origin_stop_id`) REFERENCES `route_stops` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_segments_route` FOREIGN KEY (`route_id`) REFERENCES `routes` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=7 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `route_segments`
--

LOCK TABLES `route_segments` WRITE;
/*!40000 ALTER TABLE `route_segments` DISABLE KEYS */;
INSERT INTO `route_segments` VALUES (1,1,1,2,1,2,1,'2026-08-26 19:36:29'),(2,7,3,5,1,3,1,'2026-08-26 22:02:29'),(3,7,4,5,2,3,1,'2026-08-26 22:02:29'),(4,9,7,8,1,2,1,'2026-09-06 07:40:43'),(6,17,11,12,1,2,1,'2026-12-20 03:04:14');
/*!40000 ALTER TABLE `route_segments` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `route_stops`
--

DROP TABLE IF EXISTS `route_stops`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `route_stops` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `route_id` bigint(20) unsigned NOT NULL,
  `station_id` bigint(20) unsigned NOT NULL,
  `stop_order` smallint(5) unsigned NOT NULL,
  `arrival_offset_minutes` int(11) DEFAULT NULL,
  `departure_offset_minutes` int(11) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_route_stop_order` (`route_id`,`stop_order`),
  UNIQUE KEY `uq_route_station` (`route_id`,`station_id`),
  KEY `fk_route_stops_station` (`station_id`),
  CONSTRAINT `fk_route_stops_route` FOREIGN KEY (`route_id`) REFERENCES `routes` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_route_stops_station` FOREIGN KEY (`station_id`) REFERENCES `stations` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=13 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `route_stops`
--

LOCK TABLES `route_stops` WRITE;
/*!40000 ALTER TABLE `route_stops` DISABLE KEYS */;
INSERT INTO `route_stops` VALUES (1,1,1,1,0,0,'2026-08-26 19:36:29'),(2,1,2,2,480,480,'2026-08-26 19:36:29'),(3,7,1,1,0,0,'2026-08-26 22:02:29'),(4,7,3,2,0,61,'2026-08-26 22:02:29'),(5,7,4,3,31,0,'2026-08-26 22:02:29'),(7,9,7,1,0,0,'2026-09-06 07:40:43'),(8,9,8,2,1410,0,'2026-09-06 07:40:43'),(11,17,1,1,0,0,'2026-12-20 03:04:14'),(12,17,9,2,1410,0,'2026-12-20 03:04:14');
/*!40000 ALTER TABLE `route_stops` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `route_subroute_links`
--

DROP TABLE IF EXISTS `route_subroute_links`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `route_subroute_links` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `route_id` bigint(20) unsigned NOT NULL,
  `subroute_id` bigint(20) unsigned NOT NULL,
  `route_segment_id` bigint(20) unsigned NOT NULL,
  `stop_order` smallint(5) unsigned NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_route_subroute` (`route_id`,`subroute_id`),
  UNIQUE KEY `uq_route_subroute_order` (`route_id`,`stop_order`),
  KEY `fk_route_subroute_links_subroute` (`subroute_id`),
  KEY `fk_route_subroute_links_segment` (`route_segment_id`),
  CONSTRAINT `fk_route_subroute_links_route` FOREIGN KEY (`route_id`) REFERENCES `routes` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_route_subroute_links_segment` FOREIGN KEY (`route_segment_id`) REFERENCES `route_segments` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_route_subroute_links_subroute` FOREIGN KEY (`subroute_id`) REFERENCES `route_subroutes` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=7 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `route_subroute_links`
--

LOCK TABLES `route_subroute_links` WRITE;
/*!40000 ALTER TABLE `route_subroute_links` DISABLE KEYS */;
INSERT INTO `route_subroute_links` VALUES (1,1,1,1,1,'2026-08-26 19:36:29'),(2,7,2,2,1,'2026-08-26 22:02:29'),(3,7,3,3,2,'2026-08-26 22:02:29'),(4,9,5,4,1,'2026-09-06 07:40:43'),(6,17,6,6,1,'2026-12-20 03:04:14');
/*!40000 ALTER TABLE `route_subroute_links` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `route_subroutes`
--

DROP TABLE IF EXISTS `route_subroutes`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `route_subroutes` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` bigint(20) unsigned DEFAULT NULL,
  `origin_city_id` bigint(20) unsigned NOT NULL,
  `destination_city_id` bigint(20) unsigned NOT NULL,
  `origin_station_id` bigint(20) unsigned DEFAULT NULL,
  `currency_id` bigint(20) unsigned NOT NULL,
  `company_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `amount` decimal(14,2) NOT NULL,
  `origin_arrival_time` time DEFAULT NULL,
  `origin_departure_time` time DEFAULT NULL,
  `destination_arrival_time` time DEFAULT NULL,
  `destination_departure_time` time DEFAULT NULL,
  `status` enum('active','inactive') NOT NULL DEFAULT 'active',
  `created_by` bigint(20) unsigned DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `idx_subroutes_company_status` (`company_id`,`status`),
  KEY `idx_subroutes_cities` (`origin_city_id`,`destination_city_id`),
  KEY `fk_subroutes_destination_city` (`destination_city_id`),
  KEY `fk_subroutes_currency` (`currency_id`),
  KEY `fk_subroutes_created_by` (`created_by`),
  CONSTRAINT `fk_subroutes_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_subroutes_created_by` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_subroutes_currency` FOREIGN KEY (`currency_id`) REFERENCES `currencies` (`id`),
  CONSTRAINT `fk_subroutes_destination_city` FOREIGN KEY (`destination_city_id`) REFERENCES `cities` (`id`),
  CONSTRAINT `fk_subroutes_origin_city` FOREIGN KEY (`origin_city_id`) REFERENCES `cities` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=7 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `route_subroutes`
--

LOCK TABLES `route_subroutes` WRITE;
/*!40000 ALTER TABLE `route_subroutes` DISABLE KEYS */;
INSERT INTO `route_subroutes` VALUES (1,1,1,2,NULL,1,15000.00,20000.00,'07:30:00','08:00:00','16:00:00','16:15:00','active',NULL,'2026-08-26 19:36:29','2026-08-26 19:36:29'),(2,NULL,1,3,NULL,1,40000.00,50000.00,NULL,'22:14:00','21:44:00',NULL,'active',1,'2026-08-26 21:44:23','2026-08-26 21:44:23'),(3,NULL,4,3,NULL,1,40000.00,45000.00,NULL,'23:15:00','22:45:00',NULL,'active',1,'2026-08-26 21:45:13','2026-08-26 21:45:13'),(4,NULL,3,5,NULL,3,150.00,250.00,NULL,'09:30:00','09:00:00',NULL,'active',1,'2026-09-06 07:39:22','2026-09-06 07:39:22'),(5,NULL,7,5,NULL,3,150.00,250.00,NULL,'10:09:00','09:39:00',NULL,'active',1,'2026-09-06 07:39:53','2026-09-06 07:39:53'),(6,NULL,1,9,1,1,60000.00,70000.00,NULL,'15:30:00','15:00:00',NULL,'active',1,'2026-12-20 02:17:18','2026-12-20 02:17:18');
/*!40000 ALTER TABLE `route_subroutes` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `routes`
--

DROP TABLE IF EXISTS `routes`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `routes` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` bigint(20) unsigned NOT NULL,
  `code` varchar(64) NOT NULL,
  `name_ar` varchar(220) NOT NULL,
  `route_type` enum('normal','tourist') NOT NULL DEFAULT 'normal',
  `journey_type` enum('direct','indirect') NOT NULL DEFAULT 'direct',
  `status` enum('active','inactive') NOT NULL DEFAULT 'active',
  `created_by` bigint(20) unsigned DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_routes_company_code` (`company_id`,`code`),
  KEY `fk_routes_created_by` (`created_by`),
  CONSTRAINT `fk_routes_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_routes_created_by` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=18 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `routes`
--

LOCK TABLES `routes` WRITE;
/*!40000 ALTER TABLE `routes` DISABLE KEYS */;
INSERT INTO `routes` VALUES (1,1,'Sanaa-Taiz','صنعاء ← تعز','normal','direct','active',NULL,'2026-08-26 19:36:29','2026-08-26 19:36:29'),(7,2,'RT-000007','صنعاء - جده','normal','indirect','active',1,'2026-08-26 22:02:29','2026-08-26 22:03:43'),(9,4,'RT-000009','جدة صنعاء','normal','direct','active',1,'2026-09-06 07:40:43','2026-09-06 07:40:43'),(17,2,'RT-000016','صنعاء - الدمام','normal','direct','active',1,'2026-12-20 03:04:14','2026-12-20 03:04:14');
/*!40000 ALTER TABLE `routes` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `security_settings`
--

DROP TABLE IF EXISTS `security_settings`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `security_settings` (
  `id` tinyint(3) unsigned NOT NULL,
  `allow_multiple_sessions` tinyint(1) NOT NULL DEFAULT 1,
  `allow_multiple_devices` tinyint(1) NOT NULL DEFAULT 1,
  `max_sessions_per_user` smallint(5) unsigned NOT NULL DEFAULT 5,
  `max_devices_per_user` smallint(5) unsigned NOT NULL DEFAULT 5,
  `idle_timeout_minutes` smallint(5) unsigned NOT NULL DEFAULT 30,
  `updated_by` bigint(20) unsigned DEFAULT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `trusted_devices_enabled` tinyint(1) NOT NULL DEFAULT 1,
  `trust_days` smallint(5) unsigned NOT NULL DEFAULT 30,
  `session_days` smallint(5) unsigned NOT NULL DEFAULT 30,
  `require_otp_new_device` tinyint(1) NOT NULL DEFAULT 1,
  `reverify_on_security_event` tinyint(1) NOT NULL DEFAULT 1,
  `untrust_policy` enum('manual','on_password_change','on_security_event') NOT NULL DEFAULT 'on_password_change',
  PRIMARY KEY (`id`),
  KEY `fk_security_settings_user` (`updated_by`),
  CONSTRAINT `fk_security_settings_user` FOREIGN KEY (`updated_by`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `security_settings`
--

LOCK TABLES `security_settings` WRITE;
/*!40000 ALTER TABLE `security_settings` DISABLE KEYS */;
INSERT INTO `security_settings` VALUES (1,1,1,5,5,30,NULL,'2026-12-08 19:05:31',1,30,30,1,1,'on_password_change');
/*!40000 ALTER TABLE `security_settings` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `segment_prices`
--

DROP TABLE IF EXISTS `segment_prices`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `segment_prices` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` bigint(20) unsigned NOT NULL,
  `route_segment_id` bigint(20) unsigned NOT NULL,
  `currency_id` bigint(20) unsigned NOT NULL,
  `amount` decimal(14,2) NOT NULL,
  `starts_at` datetime NOT NULL,
  `ends_at` datetime DEFAULT NULL,
  `status` enum('active','inactive') NOT NULL DEFAULT 'active',
  `created_by` bigint(20) unsigned DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `idx_segment_prices_lookup` (`company_id`,`route_segment_id`,`currency_id`,`starts_at`,`ends_at`),
  KEY `fk_segment_prices_segment` (`route_segment_id`),
  KEY `fk_segment_prices_currency` (`currency_id`),
  KEY `fk_segment_prices_creator` (`created_by`),
  CONSTRAINT `fk_segment_prices_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_segment_prices_creator` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_segment_prices_currency` FOREIGN KEY (`currency_id`) REFERENCES `currencies` (`id`),
  CONSTRAINT `fk_segment_prices_segment` FOREIGN KEY (`route_segment_id`) REFERENCES `route_segments` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=7 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `segment_prices`
--

LOCK TABLES `segment_prices` WRITE;
/*!40000 ALTER TABLE `segment_prices` DISABLE KEYS */;
INSERT INTO `segment_prices` VALUES (1,1,1,1,20000.00,'2026-01-01 00:00:00',NULL,'active',NULL,'2026-08-26 19:36:29'),(2,2,2,1,50000.00,'2026-08-26 22:02:29',NULL,'active',1,'2026-08-26 22:02:29'),(3,2,3,1,45000.00,'2026-08-26 22:02:29',NULL,'active',1,'2026-08-26 22:02:29'),(4,4,4,3,250.00,'2026-09-06 07:40:43',NULL,'active',1,'2026-09-06 07:40:43'),(6,2,6,1,70000.00,'2026-12-20 03:04:14',NULL,'active',1,'2026-12-20 03:04:14');
/*!40000 ALTER TABLE `segment_prices` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `site_identity_translations`
--

DROP TABLE IF EXISTS `site_identity_translations`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `site_identity_translations` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `site_id` tinyint(3) unsigned NOT NULL DEFAULT 1,
  `language_id` smallint(5) unsigned NOT NULL,
  `site_name` varchar(180) NOT NULL,
  `tagline` varchar(255) DEFAULT NULL,
  `footer_text` varchar(255) NOT NULL,
  `updated_by` bigint(20) unsigned DEFAULT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_site_identity_language` (`site_id`,`language_id`)
) ENGINE=InnoDB AUTO_INCREMENT=15 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `site_identity_translations`
--

LOCK TABLES `site_identity_translations` WRITE;
/*!40000 ALTER TABLE `site_identity_translations` DISABLE KEYS */;
INSERT INTO `site_identity_translations` VALUES (1,1,1,'هيّا نسافر','لا تلف.. قارن واحجز!','© 2026 هيّا نسافر',1,'2026-12-22 00:17:06'),(2,1,2,'HAYYA NSAFFER','Don\'t Wander. Compare & Book!','© 2026 HAYYA NSAFFER',1,'2026-12-22 00:17:06');
/*!40000 ALTER TABLE `site_identity_translations` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `site_settings`
--

DROP TABLE IF EXISTS `site_settings`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `site_settings` (
  `id` tinyint(3) unsigned NOT NULL,
  `site_name_ar` varchar(180) NOT NULL,
  `tagline_ar` varchar(255) DEFAULT NULL,
  `logo_path` varchar(255) DEFAULT NULL,
  `icon_path` varchar(255) DEFAULT NULL,
  `footer_text_ar` varchar(255) NOT NULL,
  `password_policy` enum('normal','medium','complex','numeric','optional') NOT NULL DEFAULT 'medium',
  `updated_by` bigint(20) unsigned DEFAULT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `default_language_code` varchar(16) DEFAULT NULL,
  `password_min_length` tinyint(3) unsigned NOT NULL DEFAULT 10,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `site_settings`
--

LOCK TABLES `site_settings` WRITE;
/*!40000 ALTER TABLE `site_settings` DISABLE KEYS */;
INSERT INTO `site_settings` VALUES (1,'هيّا نسافر','لا تلف.. قارن واحجز!','uploads/site/haya-nusafir-logo.png','uploads/site/icon.png','© 2026 هيّا نسافر','optional',1,'2026-12-22 00:14:19','ar',0);
/*!40000 ALTER TABLE `site_settings` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `stations`
--

DROP TABLE IF EXISTS `stations`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `stations` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `city_id` bigint(20) unsigned NOT NULL,
  `name_ar` varchar(180) NOT NULL,
  `address` varchar(400) DEFAULT NULL,
  `latitude` decimal(10,7) DEFAULT NULL,
  `longitude` decimal(10,7) DEFAULT NULL,
  `station_type` enum('company','agent') NOT NULL DEFAULT 'company',
  `company_id` bigint(20) unsigned DEFAULT NULL,
  `agent_id` bigint(20) unsigned DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_stations_city_name` (`city_id`,`name_ar`),
  KEY `idx_stations_company` (`company_id`),
  KEY `idx_stations_agent` (`agent_id`),
  CONSTRAINT `fk_stations_agent` FOREIGN KEY (`agent_id`) REFERENCES `agents` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_stations_city` FOREIGN KEY (`city_id`) REFERENCES `cities` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_stations_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=10 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `stations`
--

LOCK TABLES `stations` WRITE;
/*!40000 ALTER TABLE `stations` DISABLE KEYS */;
INSERT INTO `stations` VALUES (1,1,'محطة صنعاء المركزية','شارع الستين، صنعاء',NULL,NULL,'company',NULL,NULL,1,'2026-08-26 19:36:29'),(2,2,'محطة تعز الرئيسية','شارع جمال، تعز',NULL,NULL,'company',NULL,NULL,1,'2026-08-26 19:36:29'),(3,4,'محطة معبر',NULL,NULL,NULL,'company',NULL,NULL,1,'2026-08-26 22:02:29'),(4,3,'محطة جده',NULL,NULL,NULL,'company',NULL,NULL,1,'2026-08-26 22:02:29'),(5,4,'الغزالي معبر','الغزالي معبر',NULL,NULL,'company',2,NULL,1,'2026-08-27 00:14:51'),(7,7,'محطة الرياض',NULL,NULL,NULL,'company',NULL,NULL,1,'2026-09-06 07:40:43'),(8,5,'محطة ذمار',NULL,NULL,NULL,'company',NULL,NULL,1,'2026-09-06 07:40:43'),(9,9,'محطة الدمام',NULL,NULL,NULL,'company',NULL,NULL,1,'2026-12-20 02:59:57');
/*!40000 ALTER TABLE `stations` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `tax_settings`
--

DROP TABLE IF EXISTS `tax_settings`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `tax_settings` (
  `id` tinyint(3) unsigned NOT NULL,
  `vat_enabled` tinyint(1) NOT NULL DEFAULT 0,
  `vat_rate` decimal(9,4) DEFAULT NULL,
  `tax_label_ar` varchar(160) DEFAULT NULL,
  `invoice_mode` varchar(32) NOT NULL DEFAULT 'none',
  `zatca_integration_enabled` tinyint(1) NOT NULL DEFAULT 0,
  `supplier_snapshot_json` longtext DEFAULT NULL,
  `updated_by_user_id` bigint(20) unsigned DEFAULT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `fk_tax_settings_user` (`updated_by_user_id`),
  CONSTRAINT `fk_tax_settings_user` FOREIGN KEY (`updated_by_user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `tax_settings`
--

LOCK TABLES `tax_settings` WRITE;
/*!40000 ALTER TABLE `tax_settings` DISABLE KEYS */;
INSERT INTO `tax_settings` VALUES (1,0,NULL,NULL,'none',0,NULL,NULL,'2026-12-02 00:04:05');
/*!40000 ALTER TABLE `tax_settings` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `ticket_templates`
--

DROP TABLE IF EXISTS `ticket_templates`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `ticket_templates` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `name` varchar(160) NOT NULL,
  `channel` enum('site','app','shared') NOT NULL DEFAULT 'shared',
  `is_default` tinyint(1) NOT NULL DEFAULT 0,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `logo_path` varchar(255) DEFAULT NULL,
  `title` varchar(200) NOT NULL DEFAULT '',
  `primary_color` varchar(20) NOT NULL DEFAULT '#0b6e4f',
  `secondary_color` varchar(20) NOT NULL DEFAULT '#111111',
  `background_color` varchar(20) NOT NULL DEFAULT '#ffffff',
  `text_color` varchar(20) NOT NULL DEFAULT '#111111',
  `font_family` varchar(120) NOT NULL DEFAULT 'IBM Plex Sans Arabic',
  `font_size_scale` tinyint(3) unsigned NOT NULL DEFAULT 100,
  `border_style` varchar(40) NOT NULL DEFAULT 'solid',
  `border_color` varchar(20) NOT NULL DEFAULT '#dddddd',
  `info_order_json` text DEFAULT NULL,
  `header_html` text DEFAULT NULL,
  `footer_html` text DEFAULT NULL,
  `contact_info` text DEFAULT NULL,
  `terms` text DEFAULT NULL,
  `show_qr` tinyint(1) NOT NULL DEFAULT 1,
  `layout_json` text DEFAULT NULL,
  `created_by` bigint(20) unsigned DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `idx_ticket_templates_default` (`is_default`,`is_active`)
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `ticket_templates`
--

LOCK TABLES `ticket_templates` WRITE;
/*!40000 ALTER TABLE `ticket_templates` DISABLE KEYS */;
INSERT INTO `ticket_templates` VALUES (1,'القالب الافتراضي','shared',1,1,NULL,'تذكرة سفر','#0b6e4f','#111111','#ffffff','#111111','IBM Plex Sans Arabic',100,'solid','#dddddd','[\"booking_number\",\"passenger_name\",\"route\",\"date\",\"time\",\"seat\",\"price\",\"qr\"]',NULL,NULL,NULL,NULL,1,NULL,NULL,'2026-12-16 02:15:07','2026-12-16 02:15:07');
/*!40000 ALTER TABLE `ticket_templates` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `tickets`
--

DROP TABLE IF EXISTS `tickets`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `tickets` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `ticket_number` varchar(32) NOT NULL,
  `booking_id` bigint(20) unsigned NOT NULL,
  `booking_passenger_id` bigint(20) unsigned NOT NULL,
  `booking_seat_id` bigint(20) unsigned NOT NULL,
  `currency_id` bigint(20) unsigned NOT NULL,
  `amount` decimal(14,2) NOT NULL,
  `status` enum('active','used','cancelled','void') NOT NULL DEFAULT 'active',
  `qr_token` char(64) NOT NULL,
  `issued_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `ticket_number` (`ticket_number`),
  UNIQUE KEY `qr_token` (`qr_token`),
  KEY `fk_tickets_booking` (`booking_id`),
  KEY `fk_tickets_passenger` (`booking_passenger_id`),
  KEY `fk_tickets_seat` (`booking_seat_id`),
  KEY `fk_tickets_currency` (`currency_id`),
  CONSTRAINT `fk_tickets_booking` FOREIGN KEY (`booking_id`) REFERENCES `bookings` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_tickets_currency` FOREIGN KEY (`currency_id`) REFERENCES `currencies` (`id`),
  CONSTRAINT `fk_tickets_passenger` FOREIGN KEY (`booking_passenger_id`) REFERENCES `booking_passengers` (`id`),
  CONSTRAINT `fk_tickets_seat` FOREIGN KEY (`booking_seat_id`) REFERENCES `booking_seats` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=32 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `tickets`
--

LOCK TABLES `tickets` WRITE;
/*!40000 ALTER TABLE `tickets` DISABLE KEYS */;
INSERT INTO `tickets` VALUES (1,'TK-2026-773363',5,4,4,1,50000.00,'active','aaf98fe51d110c88a45d1e2944e5c3f0b44a6f730481f709a2650dddfc0b25c0','2026-08-26 22:20:53'),(2,'TK-2026-749570',31,5,5,1,60000.00,'active','102a2d3b6004573569ddd365974b7241b0fad36fd9bee560e17e14993ed70ee3','2026-08-26 23:12:33'),(3,'TK-2026-721814',35,6,6,1,20000.00,'active','471c761ee6b5c125c28c12be32bdcaa55afd73866592844e2b27699e624e66ea','2026-08-27 01:14:39'),(4,'TK-2026-799030',36,7,7,1,20000.00,'active','9a05dcf53d9cb9aaa11fc94fa3b96b1a677c0fed13aad7575279e4b6c12b250a','2026-08-27 01:14:39'),(5,'TK-2026-196981',38,8,8,1,20000.00,'active','5a7b0b8b52bc68039b4a2cbf33fc92e4d9e109da47d1ca52f8449794c8eb9ffd','2026-08-27 01:15:23'),(6,'TK-2026-874397',39,9,9,1,20000.00,'active','0c3456040230a4499c26f1c58c9d5317443abf8809e429939ad70103b820ba82','2026-08-27 01:15:23'),(7,'TK-2026-382486',40,10,10,1,20000.00,'active','52232969dbf27c475b9e25cf44bebbede96e535d17552dcfe75d268e9b866be5','2026-08-27 01:15:23'),(8,'TK-2026-218310',41,11,11,1,20000.00,'active','dfa63288cb367d9a771025e0b49c1623d4c98f81e099a91b2d19df38b310ed16','2026-08-27 01:15:59'),(9,'TK-2026-481111',42,12,12,1,20000.00,'active','764bcf529053e7218bf1f50792741afd4b960ffe7c8ca5b076be515ed9e635f5','2026-08-27 01:15:59'),(10,'TK-2026-150197',43,13,13,1,20000.00,'active','e58d42559900f58a92ec277e5f38ac81351e4f5f5158a0177a6d130f28b28b67','2026-08-27 01:15:59'),(17,'TK-2026-046337',63,26,26,1,50000.00,'active','8fd7c97ded162239217bfba8a6dbe93256a449f006eb59133a8d221e4c37a0e2','2026-09-05 05:32:15'),(18,'TK-2026-829301',64,27,27,3,250.00,'active','0c67caf09673ab8d053877a47cd05534b12887dc9947fd0dab88e9800bff7104','2026-09-06 07:45:30'),(19,'TK-2026-230936',65,28,28,1,50000.00,'active','c4a8aac9799523210dbe121b41874b00e01a0b8e3e997dc19055263fcf3df2fa','2026-12-07 01:02:45'),(20,'TK-2026-550300',68,31,31,1,50000.00,'active','77ece83ca5c2a1393894442519c2bc0b4c81627fadfbe93c046e8b62314e5fd1','2026-12-11 18:50:07'),(21,'TK-2026-582106',68,32,32,1,50000.00,'active','4265e2de1a7fbef31d29de72782afaf0c5d86c238c886fc21a7e962aa58a9492','2026-12-11 18:50:07'),(22,'TK-2026-581605',69,33,33,1,50000.00,'active','6a9dea25c8c48b3dc7d868951d3479b745227af15385111ca7279de3b46339f9','2026-12-11 19:13:53'),(23,'TK-2026-680771',69,34,34,1,50000.00,'active','d40cdf89d98201133e80b80e24cc3ed565f9b18bebbaf966e51b3ea5ccd880ce','2026-12-11 19:13:53'),(24,'TK-2026-315821',70,35,35,1,50000.00,'active','2db10c4ad4eda24dd095180d06ef1ae548be582895c2b4a9b0690311a183015f','2026-12-13 05:16:11'),(28,'TK-2026-169390',82,47,46,1,60000.00,'active','6cd14bcc0fc1eac7eb9587de06859c24c81d8c6ae7bcdb312763a4d714c2d51e','2026-12-14 08:50:32'),(29,'TK-2026-309010',84,49,48,1,60000.00,'active','9c5cd12a37aa6830fd6dd55c8dca0018add1711cb747d41bf62c9aab752cdcfe','2026-12-14 23:09:30'),(30,'TK-2026-874399',104,56,55,1,50000.00,'active','e242297ddaaeff027e00772a67783ec420f3294b43de498681ec366bf3404097','2026-12-19 02:16:04'),(31,'TK-2026-874400',106,58,57,1,50000.00,'active','e77082b85a02823cc1f5a1d2633f7a017fc644d3cc44e64872b849faa6e629d4','2026-12-20 02:42:03');
/*!40000 ALTER TABLE `tickets` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `translation_keys`
--

DROP TABLE IF EXISTS `translation_keys`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `translation_keys` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `key_name` varchar(190) NOT NULL,
  `description` varchar(255) DEFAULT NULL,
  `context` varchar(80) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_translation_keys_name` (`key_name`)
) ENGINE=InnoDB AUTO_INCREMENT=35 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `translation_keys`
--

LOCK TABLES `translation_keys` WRITE;
/*!40000 ALTER TABLE `translation_keys` DISABLE KEYS */;
INSERT INTO `translation_keys` VALUES (1,'common.close','إغلاق النوافذ','common','2026-08-27 23:10:12','2026-08-27 23:10:12'),(2,'common.save','زر الحفظ','common','2026-08-27 23:10:12','2026-08-27 23:10:12'),(3,'common.cancel','زر الإلغاء','common','2026-08-27 23:10:12','2026-08-27 23:10:12'),(4,'common.loading','رسالة التحميل','common','2026-08-27 23:10:12','2026-08-27 23:10:12'),(5,'common.search','حقل البحث','common','2026-08-27 23:10:12','2026-08-27 23:10:12'),(6,'common.language','اسم اللغة','common','2026-08-27 23:10:12','2026-08-27 23:10:12'),(7,'common.arabic','العربية','common','2026-08-27 23:10:12','2026-08-27 23:10:12'),(8,'common.english','الإنجليزية','common','2026-08-27 23:10:12','2026-08-27 23:10:12'),(9,'nav.home','الرئيسية','navigation','2026-08-27 23:10:12','2026-08-27 23:10:12'),(10,'nav.bookings','الحجوزات','navigation','2026-08-27 23:10:12','2026-08-27 23:10:12'),(11,'nav.trips','الرحلات','navigation','2026-08-27 23:10:12','2026-08-27 23:10:12'),(12,'nav.languages','إدارة اللغات','navigation','2026-08-27 23:10:12','2026-08-27 23:10:12'),(13,'nav.translations','الترجمة المركزية','navigation','2026-08-27 23:10:12','2026-08-27 23:10:12'),(14,'auth.login','تسجيل الدخول','auth','2026-08-27 23:10:12','2026-08-27 23:10:12'),(15,'auth.register','إنشاء حساب','auth','2026-08-27 23:10:12','2026-08-27 23:10:12'),(16,'booking.confirm','تأكيد الحجز','booking','2026-08-27 23:10:12','2026-08-27 23:10:12'),(17,'booking.cancel','إلغاء الحجز','booking','2026-08-27 23:10:12','2026-08-27 23:10:12'),(18,'booking.success','تم إنشاء الحجز بنجاح.','booking','2026-08-27 23:10:12','2026-08-27 23:10:12'),(19,'dashboard.title','لوحة التحكم','admin','2026-08-27 23:10:12','2026-08-27 23:10:12'),(20,'dashboard.system_setup','تهيئة النظام','admin','2026-08-27 23:10:12','2026-08-27 23:10:12'),(21,'languages.title','إدارة اللغات','admin','2026-08-27 23:10:12','2026-08-27 23:10:12'),(22,'languages.add','إضافة لغة','admin','2026-08-27 23:10:12','2026-08-27 23:10:12'),(23,'languages.code','كود اللغة','admin','2026-08-27 23:10:12','2026-08-27 23:10:12'),(24,'languages.direction','اتجاه اللغة','admin','2026-08-27 23:10:12','2026-08-27 23:10:12'),(25,'languages.active','نشطة','admin','2026-08-27 23:10:12','2026-08-27 23:10:12'),(26,'languages.default','اللغة الافتراضية','admin','2026-08-27 23:10:12','2026-08-27 23:10:12'),(27,'translations.title','الترجمة المركزية','admin','2026-08-27 23:10:12','2026-08-27 23:10:12'),(28,'translations.key','مفتاح الترجمة','admin','2026-08-27 23:10:12','2026-08-27 23:10:12'),(29,'translations.complete','مكتملة','admin','2026-08-27 23:10:12','2026-08-27 23:10:12'),(30,'translations.incomplete','ناقصة','admin','2026-08-27 23:10:12','2026-08-27 23:10:12'),(31,'translations.untranslated','غير مترجمة','admin','2026-08-27 23:10:12','2026-08-27 23:10:12'),(32,'nav.about','صفحة من نحن','navigation','2026-08-27 23:10:12','2026-08-27 23:10:12'),(33,'nav.contact','صفحة اتصل بنا','navigation','2026-08-27 23:10:12','2026-08-27 23:10:12'),(34,'nav.privacy','صفحة السياسة والخصوصية','navigation','2026-08-27 23:10:12','2026-08-27 23:10:12');
/*!40000 ALTER TABLE `translation_keys` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `translations`
--

DROP TABLE IF EXISTS `translations`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `translations` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `language_id` smallint(5) unsigned NOT NULL,
  `translation_key_id` bigint(20) unsigned NOT NULL,
  `value` text DEFAULT NULL,
  `updated_by` bigint(20) unsigned DEFAULT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_translations_language_key` (`language_id`,`translation_key_id`),
  KEY `idx_translations_key` (`translation_key_id`),
  KEY `fk_translations_user` (`updated_by`),
  CONSTRAINT `fk_translations_key` FOREIGN KEY (`translation_key_id`) REFERENCES `translation_keys` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_translations_language` FOREIGN KEY (`language_id`) REFERENCES `languages` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_translations_user` FOREIGN KEY (`updated_by`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=69 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `translations`
--

LOCK TABLES `translations` WRITE;
/*!40000 ALTER TABLE `translations` DISABLE KEYS */;
INSERT INTO `translations` VALUES (1,1,14,'تسجيل الدخول',NULL,'2026-08-27 23:10:12'),(2,1,15,'إنشاء حساب',NULL,'2026-08-27 23:10:12'),(3,1,17,'إلغاء الحجز',NULL,'2026-08-27 23:10:12'),(4,1,16,'تأكيد الحجز',NULL,'2026-08-27 23:10:12'),(5,1,18,'تم إنشاء الحجز بنجاح.',NULL,'2026-08-27 23:10:12'),(6,1,7,'العربية',NULL,'2026-08-27 23:10:12'),(7,1,3,'إلغاء',NULL,'2026-08-27 23:10:12'),(8,1,1,'إغلاق',NULL,'2026-08-27 23:10:12'),(9,1,8,'الإنجليزية',NULL,'2026-08-27 23:10:12'),(10,1,6,'اللغة',NULL,'2026-08-27 23:10:12'),(11,1,4,'جارٍ التحميل…',NULL,'2026-08-27 23:10:12'),(12,1,2,'حفظ',NULL,'2026-08-27 23:10:12'),(13,1,5,'بحث',NULL,'2026-08-27 23:10:12'),(14,1,20,'تهيئة النظام',NULL,'2026-08-27 23:10:12'),(15,1,19,'لوحة التحكم',NULL,'2026-08-27 23:10:12'),(16,1,25,'نشطة',NULL,'2026-08-27 23:10:12'),(17,1,22,'إضافة لغة',NULL,'2026-08-27 23:10:12'),(18,1,23,'كود اللغة',NULL,'2026-08-27 23:10:12'),(19,1,26,'اللغة الافتراضية',NULL,'2026-08-27 23:10:12'),(20,1,24,'اتجاه اللغة',NULL,'2026-08-27 23:10:12'),(21,1,21,'إدارة اللغات',NULL,'2026-08-27 23:10:12'),(22,1,10,'الحجوزات',NULL,'2026-08-27 23:10:12'),(23,1,9,'الرئيسية',NULL,'2026-08-27 23:10:12'),(24,1,12,'إدارة اللغات',NULL,'2026-08-27 23:10:12'),(25,1,13,'الترجمة المركزية',NULL,'2026-08-27 23:10:12'),(26,1,11,'الرحلات',NULL,'2026-08-27 23:10:12'),(27,1,29,'مكتملة',NULL,'2026-08-27 23:10:12'),(28,1,30,'ناقصة',NULL,'2026-08-27 23:10:12'),(29,1,28,'مفتاح الترجمة',NULL,'2026-08-27 23:10:12'),(30,1,27,'الترجمة المركزية',NULL,'2026-08-27 23:10:12'),(31,1,31,'غير مترجمة',NULL,'2026-08-27 23:10:12'),(32,2,14,'Sign in',NULL,'2026-08-27 23:10:12'),(33,2,15,'Create account',NULL,'2026-08-27 23:10:12'),(34,2,17,'Cancel booking',NULL,'2026-08-27 23:10:12'),(35,2,16,'Confirm booking',NULL,'2026-08-27 23:10:12'),(36,2,18,'Booking created successfully.',NULL,'2026-08-27 23:10:12'),(37,2,7,'Arabic',NULL,'2026-08-27 23:10:12'),(38,2,3,'Cancel',NULL,'2026-08-27 23:10:12'),(39,2,1,'Close',NULL,'2026-08-27 23:10:12'),(40,2,8,'English',NULL,'2026-08-27 23:10:12'),(41,2,6,'Language',NULL,'2026-08-27 23:10:12'),(42,2,4,'Loading…',NULL,'2026-08-27 23:10:12'),(43,2,2,'Save',NULL,'2026-08-27 23:10:12'),(44,2,5,'Search',NULL,'2026-08-27 23:10:12'),(45,2,20,'System setup',NULL,'2026-08-27 23:10:12'),(46,2,19,'Dashboard',NULL,'2026-08-27 23:10:12'),(47,2,25,'Active',NULL,'2026-08-27 23:10:12'),(48,2,22,'Add language',NULL,'2026-08-27 23:10:12'),(49,2,23,'Language code',NULL,'2026-08-27 23:10:12'),(50,2,26,'Default language',NULL,'2026-08-27 23:10:12'),(51,2,24,'Text direction',NULL,'2026-08-27 23:10:12'),(52,2,21,'Language management',NULL,'2026-08-27 23:10:12'),(53,2,10,'Bookings',NULL,'2026-08-27 23:10:12'),(54,2,9,'Home',NULL,'2026-08-27 23:10:12'),(55,2,12,'Languages',NULL,'2026-08-27 23:10:12'),(56,2,13,'Central translations',NULL,'2026-08-27 23:10:12'),(57,2,11,'Trips',NULL,'2026-08-27 23:10:12'),(58,2,29,'Complete',NULL,'2026-08-27 23:10:12'),(59,2,30,'Incomplete',NULL,'2026-08-27 23:10:12'),(60,2,28,'Translation key',NULL,'2026-08-27 23:10:12'),(61,2,27,'Central translations',NULL,'2026-08-27 23:10:12'),(62,2,31,'Untranslated',NULL,'2026-08-27 23:10:12'),(63,1,32,'من نحن',NULL,'2026-08-27 23:10:12'),(64,2,32,'About us',NULL,'2026-08-27 23:10:12'),(65,1,33,'اتصل بنا',NULL,'2026-08-27 23:10:12'),(66,2,33,'Contact us',NULL,'2026-08-27 23:10:12'),(67,1,34,'السياسة والخصوصية',NULL,'2026-08-27 23:10:12'),(68,2,34,'Privacy policy',NULL,'2026-08-27 23:10:12');
/*!40000 ALTER TABLE `translations` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `trip_display_settings`
--

DROP TABLE IF EXISTS `trip_display_settings`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `trip_display_settings` (
  `id` tinyint(3) unsigned NOT NULL,
  `show_company_cost` tinyint(1) NOT NULL DEFAULT 0,
  `show_available_seats` tinyint(1) NOT NULL DEFAULT 1,
  `show_bookings_button` tinyint(1) NOT NULL DEFAULT 1,
  `show_agent_commission` tinyint(1) NOT NULL DEFAULT 1,
  `show_price_change_badge` tinyint(1) NOT NULL DEFAULT 0,
  `updated_by` bigint(20) unsigned DEFAULT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `allow_agent_payment` tinyint(1) NOT NULL DEFAULT 1,
  `allow_company_payment` tinyint(1) NOT NULL DEFAULT 1,
  `allow_bank_transfer` tinyint(1) NOT NULL DEFAULT 1,
  `hold_minutes` int(11) NOT NULL DEFAULT 30,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `trip_display_settings`
--

LOCK TABLES `trip_display_settings` WRITE;
/*!40000 ALTER TABLE `trip_display_settings` DISABLE KEYS */;
INSERT INTO `trip_display_settings` VALUES (1,0,1,1,1,0,1,'2026-08-26 21:56:15',1,1,1,30);
/*!40000 ALTER TABLE `trip_display_settings` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `trip_price_change_logs`
--

DROP TABLE IF EXISTS `trip_price_change_logs`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `trip_price_change_logs` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `trip_id` bigint(20) unsigned NOT NULL,
  `route_segment_id` bigint(20) unsigned NOT NULL,
  `currency_id` bigint(20) unsigned NOT NULL,
  `previous_amount` decimal(14,2) NOT NULL,
  `current_amount` decimal(14,2) NOT NULL,
  `change_type` enum('increase','decrease') NOT NULL,
  `changed_by` bigint(20) unsigned DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `idx_trip_price_change_trip_segment` (`trip_id`,`route_segment_id`,`created_at`),
  KEY `fk_trip_price_change_segment` (`route_segment_id`),
  KEY `fk_trip_price_change_currency` (`currency_id`),
  KEY `fk_trip_price_change_user` (`changed_by`),
  CONSTRAINT `fk_trip_price_change_currency` FOREIGN KEY (`currency_id`) REFERENCES `currencies` (`id`),
  CONSTRAINT `fk_trip_price_change_segment` FOREIGN KEY (`route_segment_id`) REFERENCES `route_segments` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_trip_price_change_trip` FOREIGN KEY (`trip_id`) REFERENCES `trips` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_trip_price_change_user` FOREIGN KEY (`changed_by`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=4 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `trip_price_change_logs`
--

LOCK TABLES `trip_price_change_logs` WRITE;
/*!40000 ALTER TABLE `trip_price_change_logs` DISABLE KEYS */;
INSERT INTO `trip_price_change_logs` VALUES (1,59,2,1,50000.00,60000.00,'increase',1,'2026-12-14 03:47:18'),(2,60,2,1,50000.00,60000.00,'increase',1,'2026-12-14 03:47:18'),(3,62,2,1,50000.00,60000.00,'increase',1,'2026-12-14 03:50:57');
/*!40000 ALTER TABLE `trip_price_change_logs` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `trip_reviews`
--

DROP TABLE IF EXISTS `trip_reviews`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `trip_reviews` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `trip_id` bigint(20) unsigned NOT NULL,
  `booking_id` bigint(20) unsigned NOT NULL,
  `customer_id` bigint(20) unsigned NOT NULL,
  `rating` tinyint(3) unsigned NOT NULL,
  `company_rating` tinyint(3) unsigned DEFAULT NULL,
  `agent_rating` tinyint(3) unsigned DEFAULT NULL,
  `recommendation` tinyint(1) NOT NULL DEFAULT 1,
  `comment` varchar(1000) DEFAULT NULL,
  `status` enum('published','hidden') NOT NULL DEFAULT 'published',
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_trip_reviews_booking` (`booking_id`),
  KEY `idx_trip_reviews_trip_status` (`trip_id`,`status`),
  KEY `fk_trip_reviews_customer` (`customer_id`),
  CONSTRAINT `fk_trip_reviews_booking` FOREIGN KEY (`booking_id`) REFERENCES `bookings` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_trip_reviews_customer` FOREIGN KEY (`customer_id`) REFERENCES `customers` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_trip_reviews_trip` FOREIGN KEY (`trip_id`) REFERENCES `trips` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `trip_reviews`
--

LOCK TABLES `trip_reviews` WRITE;
/*!40000 ALTER TABLE `trip_reviews` DISABLE KEYS */;
/*!40000 ALTER TABLE `trip_reviews` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `trip_seat_inventory`
--

DROP TABLE IF EXISTS `trip_seat_inventory`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `trip_seat_inventory` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `trip_id` bigint(20) unsigned NOT NULL,
  `bus_seat_id` bigint(20) unsigned NOT NULL,
  `is_available` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_trip_inventory_seat` (`trip_id`,`bus_seat_id`),
  KEY `fk_trip_inventory_seat` (`bus_seat_id`),
  CONSTRAINT `fk_trip_inventory_seat` FOREIGN KEY (`bus_seat_id`) REFERENCES `bus_seats` (`id`),
  CONSTRAINT `fk_trip_inventory_trip` FOREIGN KEY (`trip_id`) REFERENCES `trips` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=5102 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `trip_seat_inventory`
--

LOCK TABLES `trip_seat_inventory` WRITE;
/*!40000 ALTER TABLE `trip_seat_inventory` DISABLE KEYS */;
INSERT INTO `trip_seat_inventory` VALUES (1,1,1,1,'2026-08-26 19:36:29','2026-08-26 19:36:29'),(2,1,2,1,'2026-08-26 19:36:29','2026-08-26 19:36:29'),(3,1,3,1,'2026-08-26 19:36:29','2026-08-26 19:36:29'),(4,1,4,1,'2026-08-26 19:36:29','2026-08-26 19:36:29'),(5,1,5,1,'2026-08-26 19:36:29','2026-08-26 19:36:29'),(6,1,6,1,'2026-08-26 19:36:29','2026-08-26 19:36:29'),(7,1,7,1,'2026-08-26 19:36:29','2026-08-26 19:36:29'),(8,1,8,1,'2026-08-26 19:36:29','2026-08-26 19:36:29'),(9,1,9,1,'2026-08-26 19:36:29','2026-08-26 19:36:29'),(10,1,10,1,'2026-08-26 19:36:29','2026-08-26 19:36:29'),(11,1,11,1,'2026-08-26 19:36:29','2026-08-26 19:36:29'),(12,1,12,1,'2026-08-26 19:36:29','2026-08-26 19:36:29'),(13,1,13,1,'2026-08-26 19:36:29','2026-08-26 19:36:29'),(14,1,14,1,'2026-08-26 19:36:29','2026-08-26 19:36:29'),(15,1,15,1,'2026-08-26 19:36:29','2026-08-26 19:36:29'),(16,1,16,1,'2026-08-26 19:36:29','2026-08-26 19:36:29'),(17,1,17,1,'2026-08-26 19:36:29','2026-08-26 19:36:29'),(18,1,18,1,'2026-08-26 19:36:29','2026-08-26 19:36:29'),(19,1,19,1,'2026-08-26 19:36:29','2026-08-26 19:36:29'),(20,1,20,1,'2026-08-26 19:36:29','2026-08-26 19:36:29'),(95,3,32,1,'2026-08-26 22:04:31','2026-08-26 22:04:31'),(96,3,33,1,'2026-08-26 22:04:31','2026-08-26 22:04:31'),(97,3,34,1,'2026-08-26 22:04:31','2026-08-26 22:04:31'),(98,3,35,1,'2026-08-26 22:04:31','2026-08-26 22:04:31'),(99,3,36,1,'2026-08-26 22:04:31','2026-08-26 22:04:31'),(100,3,37,1,'2026-08-26 22:04:31','2026-08-26 22:04:31'),(101,3,38,1,'2026-08-26 22:04:31','2026-08-26 22:04:31'),(102,3,39,1,'2026-08-26 22:04:31','2026-08-26 22:04:31'),(103,3,40,1,'2026-08-26 22:04:31','2026-08-26 22:04:31'),(104,3,41,1,'2026-08-26 22:04:31','2026-08-26 22:04:31'),(105,3,42,1,'2026-08-26 22:04:31','2026-08-26 22:04:31'),(106,3,43,1,'2026-08-26 22:04:31','2026-08-26 22:04:31'),(107,3,44,1,'2026-08-26 22:04:31','2026-08-26 22:04:31'),(108,3,45,1,'2026-08-26 22:04:31','2026-08-26 22:04:31'),(109,3,46,1,'2026-08-26 22:04:31','2026-08-26 22:04:31'),(110,3,47,1,'2026-08-26 22:04:31','2026-08-26 22:04:31'),(111,3,48,1,'2026-08-26 22:04:31','2026-08-26 22:04:31'),(112,3,49,1,'2026-08-26 22:04:31','2026-08-26 22:04:31'),(113,3,50,1,'2026-08-26 22:04:31','2026-08-26 22:04:31'),(114,3,51,1,'2026-08-26 22:04:31','2026-08-26 22:04:31'),(115,3,52,1,'2026-08-26 22:04:31','2026-08-26 22:04:31'),(116,3,53,1,'2026-08-26 22:04:31','2026-08-26 22:04:31'),(117,3,54,1,'2026-08-26 22:04:31','2026-08-26 22:04:31'),(118,3,55,1,'2026-08-26 22:04:31','2026-08-26 22:04:31'),(119,3,56,1,'2026-08-26 22:04:31','2026-08-26 22:04:31'),(120,3,57,1,'2026-08-26 22:04:31','2026-08-26 22:04:31'),(121,3,58,1,'2026-08-26 22:04:31','2026-08-26 22:04:31'),(122,3,59,1,'2026-08-26 22:04:31','2026-08-26 22:04:31'),(123,3,60,1,'2026-08-26 22:04:31','2026-08-26 22:04:31'),(124,3,61,1,'2026-08-26 22:04:31','2026-08-26 22:04:31'),(125,3,62,1,'2026-08-26 22:04:31','2026-08-26 22:04:31'),(126,3,63,1,'2026-08-26 22:04:31','2026-08-26 22:04:31'),(127,3,64,1,'2026-08-26 22:04:31','2026-08-26 22:04:31'),(128,3,65,1,'2026-08-26 22:04:31','2026-08-26 22:04:31'),(129,3,66,1,'2026-08-26 22:04:31','2026-08-26 22:04:31'),(130,3,67,1,'2026-08-26 22:04:31','2026-08-26 22:04:31'),(131,3,68,1,'2026-08-26 22:04:31','2026-08-26 22:04:31'),(132,3,69,1,'2026-08-26 22:04:31','2026-08-26 22:04:31'),(133,3,70,1,'2026-08-26 22:04:31','2026-08-26 22:04:31'),(134,3,71,1,'2026-08-26 22:04:31','2026-08-26 22:04:31'),(167,7,32,1,'2026-08-27 15:01:49','2026-08-27 15:01:49'),(168,7,33,1,'2026-08-27 15:01:49','2026-08-27 15:01:49'),(169,7,34,1,'2026-08-27 15:01:49','2026-08-27 15:01:49'),(170,7,35,1,'2026-08-27 15:01:49','2026-08-27 15:01:49'),(171,7,36,1,'2026-08-27 15:01:49','2026-08-27 15:01:49'),(172,7,37,1,'2026-08-27 15:01:49','2026-08-27 15:01:49'),(173,7,38,1,'2026-08-27 15:01:49','2026-08-27 15:01:49'),(174,7,39,1,'2026-08-27 15:01:49','2026-08-27 15:01:49'),(175,7,40,1,'2026-08-27 15:01:49','2026-08-27 15:01:49'),(176,7,41,1,'2026-08-27 15:01:49','2026-08-27 15:01:49'),(177,7,42,1,'2026-08-27 15:01:49','2026-08-27 15:01:49'),(178,7,43,1,'2026-08-27 15:01:49','2026-08-27 15:01:49'),(179,7,44,1,'2026-08-27 15:01:49','2026-08-27 15:01:49'),(180,7,45,1,'2026-08-27 15:01:49','2026-08-27 15:01:49'),(181,7,46,1,'2026-08-27 15:01:49','2026-08-27 15:01:49'),(182,7,47,1,'2026-08-27 15:01:49','2026-08-27 15:01:49'),(183,7,48,1,'2026-08-27 15:01:49','2026-08-27 15:01:49'),(184,7,49,1,'2026-08-27 15:01:49','2026-08-27 15:01:49'),(185,7,50,1,'2026-08-27 15:01:49','2026-08-27 15:01:49'),(186,7,51,1,'2026-08-27 15:01:49','2026-08-27 15:01:49'),(187,7,52,1,'2026-08-27 15:01:49','2026-08-27 15:01:49'),(188,7,53,1,'2026-08-27 15:01:49','2026-08-27 15:01:49'),(189,7,54,1,'2026-08-27 15:01:49','2026-08-27 15:01:49'),(190,7,55,1,'2026-08-27 15:01:49','2026-08-27 15:01:49'),(191,7,56,1,'2026-08-27 15:01:49','2026-08-27 15:01:49'),(192,7,57,1,'2026-08-27 15:01:49','2026-08-27 15:01:49'),(193,7,58,1,'2026-08-27 15:01:49','2026-08-27 15:01:49'),(194,7,59,1,'2026-08-27 15:01:49','2026-08-27 15:01:49'),(195,7,60,1,'2026-08-27 15:01:49','2026-08-27 15:01:49'),(196,7,61,1,'2026-08-27 15:01:49','2026-08-27 15:01:49'),(197,7,62,1,'2026-08-27 15:01:49','2026-08-27 15:01:49'),(198,7,63,1,'2026-08-27 15:01:49','2026-08-27 15:01:49'),(199,7,64,1,'2026-08-27 15:01:49','2026-08-27 15:01:49'),(200,7,65,1,'2026-08-27 15:01:49','2026-08-27 15:01:49'),(201,7,66,1,'2026-08-27 15:01:49','2026-08-27 15:01:49'),(202,7,67,1,'2026-08-27 15:01:49','2026-08-27 15:01:49'),(203,7,68,1,'2026-08-27 15:01:49','2026-08-27 15:01:49'),(204,7,69,1,'2026-08-27 15:01:49','2026-08-27 15:01:49'),(205,7,70,1,'2026-08-27 15:01:49','2026-08-27 15:01:49'),(206,7,71,1,'2026-08-27 15:01:49','2026-08-27 15:01:49'),(333,10,32,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(334,10,33,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(335,10,34,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(336,10,35,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(337,10,36,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(338,10,37,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(339,10,38,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(340,10,39,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(341,10,40,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(342,10,41,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(343,10,42,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(344,10,43,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(345,10,44,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(346,10,45,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(347,10,46,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(348,10,47,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(349,10,48,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(350,10,49,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(351,10,50,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(352,10,51,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(353,10,52,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(354,10,53,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(355,10,54,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(356,10,55,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(357,10,56,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(358,10,57,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(359,10,58,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(360,10,59,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(361,10,60,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(362,10,61,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(363,10,62,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(364,10,63,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(365,10,64,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(366,10,65,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(367,10,66,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(368,10,67,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(369,10,68,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(370,10,69,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(371,10,70,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(372,10,71,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(396,11,32,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(397,11,33,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(398,11,34,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(399,11,35,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(400,11,36,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(401,11,37,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(402,11,38,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(403,11,39,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(404,11,40,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(405,11,41,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(406,11,42,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(407,11,43,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(408,11,44,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(409,11,45,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(410,11,46,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(411,11,47,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(412,11,48,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(413,11,49,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(414,11,50,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(415,11,51,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(416,11,52,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(417,11,53,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(418,11,54,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(419,11,55,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(420,11,56,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(421,11,57,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(422,11,58,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(423,11,59,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(424,11,60,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(425,11,61,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(426,11,62,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(427,11,63,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(428,11,64,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(429,11,65,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(430,11,66,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(431,11,67,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(432,11,68,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(433,11,69,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(434,11,70,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(435,11,71,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(585,14,32,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(586,14,33,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(587,14,34,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(588,14,35,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(589,14,36,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(590,14,37,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(591,14,38,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(592,14,39,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(593,14,40,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(594,14,41,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(595,14,42,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(596,14,43,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(597,14,44,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(598,14,45,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(599,14,46,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(600,14,47,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(601,14,48,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(602,14,49,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(603,14,50,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(604,14,51,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(605,14,52,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(606,14,53,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(607,14,54,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(608,14,55,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(609,14,56,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(610,14,57,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(611,14,58,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(612,14,59,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(613,14,60,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(614,14,61,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(615,14,62,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(616,14,63,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(617,14,64,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(618,14,65,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(619,14,66,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(620,14,67,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(621,14,68,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(622,14,69,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(623,14,70,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(624,14,71,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(648,15,32,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(649,15,33,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(650,15,34,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(651,15,35,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(652,15,36,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(653,15,37,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(654,15,38,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(655,15,39,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(656,15,40,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(657,15,41,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(658,15,42,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(659,15,43,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(660,15,44,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(661,15,45,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(662,15,46,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(663,15,47,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(664,15,48,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(665,15,49,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(666,15,50,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(667,15,51,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(668,15,52,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(669,15,53,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(670,15,54,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(671,15,55,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(672,15,56,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(673,15,57,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(674,15,58,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(675,15,59,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(676,15,60,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(677,15,61,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(678,15,62,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(679,15,63,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(680,15,64,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(681,15,65,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(682,15,66,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(683,15,67,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(684,15,68,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(685,15,69,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(686,15,70,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(687,15,71,1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(814,18,74,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(815,18,75,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(816,18,76,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(817,18,77,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(818,18,78,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(819,18,79,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(820,18,80,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(821,18,81,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(822,18,82,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(823,18,83,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(824,18,84,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(825,18,85,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(826,18,86,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(827,18,87,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(828,18,88,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(829,18,89,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(830,18,90,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(831,18,91,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(832,18,92,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(833,18,93,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(834,18,94,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(835,18,95,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(836,18,96,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(837,18,97,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(838,18,98,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(839,18,99,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(840,18,100,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(841,18,101,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(842,18,102,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(843,18,103,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(844,18,104,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(845,18,105,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(846,18,106,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(847,18,107,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(848,18,108,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(849,18,109,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(850,18,110,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(851,18,111,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(852,18,112,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(853,18,113,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(1003,21,74,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(1004,21,75,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(1005,21,76,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(1006,21,77,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(1007,21,78,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(1008,21,79,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(1009,21,80,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(1010,21,81,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(1011,21,82,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(1012,21,83,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(1013,21,84,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(1014,21,85,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(1015,21,86,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(1016,21,87,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(1017,21,88,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(1018,21,89,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(1019,21,90,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(1020,21,91,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(1021,21,92,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(1022,21,93,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(1023,21,94,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(1024,21,95,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(1025,21,96,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(1026,21,97,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(1027,21,98,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(1028,21,99,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(1029,21,100,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(1030,21,101,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(1031,21,102,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(1032,21,103,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(1033,21,104,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(1034,21,105,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(1035,21,106,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(1036,21,107,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(1037,21,108,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(1038,21,109,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(1039,21,110,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(1040,21,111,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(1041,21,112,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(1042,21,113,1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(1106,23,32,1,'2026-12-02 00:05:51','2026-12-02 00:05:51'),(1107,23,33,1,'2026-12-02 00:05:51','2026-12-02 00:05:51'),(1108,23,34,1,'2026-12-02 00:05:51','2026-12-02 00:05:51'),(1109,23,35,1,'2026-12-02 00:05:51','2026-12-02 00:05:51'),(1110,23,36,1,'2026-12-02 00:05:51','2026-12-02 00:05:51'),(1111,23,37,1,'2026-12-02 00:05:51','2026-12-02 00:05:51'),(1112,23,38,1,'2026-12-02 00:05:51','2026-12-02 00:05:51'),(1113,23,39,1,'2026-12-02 00:05:51','2026-12-02 00:05:51'),(1114,23,40,1,'2026-12-02 00:05:51','2026-12-02 00:05:51'),(1115,23,41,1,'2026-12-02 00:05:51','2026-12-02 00:05:51'),(1116,23,42,1,'2026-12-02 00:05:51','2026-12-02 00:05:51'),(1117,23,43,1,'2026-12-02 00:05:51','2026-12-02 00:05:51'),(1118,23,44,1,'2026-12-02 00:05:51','2026-12-02 00:05:51'),(1119,23,45,1,'2026-12-02 00:05:51','2026-12-02 00:05:51'),(1120,23,46,1,'2026-12-02 00:05:51','2026-12-02 00:05:51'),(1121,23,47,1,'2026-12-02 00:05:51','2026-12-02 00:05:51'),(1122,23,48,1,'2026-12-02 00:05:51','2026-12-02 00:05:51'),(1123,23,49,1,'2026-12-02 00:05:51','2026-12-02 00:05:51'),(1124,23,50,1,'2026-12-02 00:05:51','2026-12-02 00:05:51'),(1125,23,51,1,'2026-12-02 00:05:51','2026-12-02 00:05:51'),(1126,23,52,1,'2026-12-02 00:05:51','2026-12-02 00:05:51'),(1127,23,53,1,'2026-12-02 00:05:51','2026-12-02 00:05:51'),(1128,23,54,1,'2026-12-02 00:05:51','2026-12-02 00:05:51'),(1129,23,55,1,'2026-12-02 00:05:51','2026-12-02 00:05:51'),(1130,23,56,1,'2026-12-02 00:05:51','2026-12-02 00:05:51'),(1131,23,57,1,'2026-12-02 00:05:51','2026-12-02 00:05:51'),(1132,23,58,1,'2026-12-02 00:05:51','2026-12-02 00:05:51'),(1133,23,59,1,'2026-12-02 00:05:51','2026-12-02 00:05:51'),(1134,23,60,1,'2026-12-02 00:05:51','2026-12-02 00:05:51'),(1135,23,61,1,'2026-12-02 00:05:51','2026-12-02 00:05:51'),(1136,23,62,1,'2026-12-02 00:05:51','2026-12-02 00:05:51'),(1137,23,63,1,'2026-12-02 00:05:51','2026-12-02 00:05:51'),(1138,23,64,1,'2026-12-02 00:05:51','2026-12-02 00:05:51'),(1139,23,65,1,'2026-12-02 00:05:51','2026-12-02 00:05:51'),(1140,23,66,1,'2026-12-02 00:05:51','2026-12-02 00:05:51'),(1141,23,67,1,'2026-12-02 00:05:51','2026-12-02 00:05:51'),(1142,23,68,1,'2026-12-02 00:05:51','2026-12-02 00:05:51'),(1143,23,69,1,'2026-12-02 00:05:51','2026-12-02 00:05:51'),(1144,23,70,1,'2026-12-02 00:05:51','2026-12-02 00:05:51'),(1145,23,71,1,'2026-12-02 00:05:51','2026-12-02 00:05:51'),(1146,24,32,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1147,24,33,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1148,24,34,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1149,24,35,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1150,24,36,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1151,24,37,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1152,24,38,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1153,24,39,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1154,24,40,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1155,24,41,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1156,24,42,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1157,24,43,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1158,24,44,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1159,24,45,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1160,24,46,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1161,24,47,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1162,24,48,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1163,24,49,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1164,24,50,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1165,24,51,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1166,24,52,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1167,24,53,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1168,24,54,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1169,24,55,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1170,24,56,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1171,24,57,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1172,24,58,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1173,24,59,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1174,24,60,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1175,24,61,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1176,24,62,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1177,24,63,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1178,24,64,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1179,24,65,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1180,24,66,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1181,24,67,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1182,24,68,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1183,24,69,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1184,24,70,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1185,24,71,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1209,25,32,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1210,25,33,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1211,25,34,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1212,25,35,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1213,25,36,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1214,25,37,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1215,25,38,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1216,25,39,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1217,25,40,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1218,25,41,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1219,25,42,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1220,25,43,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1221,25,44,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1222,25,45,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1223,25,46,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1224,25,47,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1225,25,48,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1226,25,49,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1227,25,50,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1228,25,51,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1229,25,52,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1230,25,53,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1231,25,54,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1232,25,55,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1233,25,56,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1234,25,57,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1235,25,58,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1236,25,59,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1237,25,60,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1238,25,61,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1239,25,62,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1240,25,63,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1241,25,64,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1242,25,65,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1243,25,66,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1244,25,67,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1245,25,68,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1246,25,69,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1247,25,70,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1248,25,71,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1335,27,32,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1336,27,33,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1337,27,34,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1338,27,35,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1339,27,36,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1340,27,37,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1341,27,38,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1342,27,39,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1343,27,40,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1344,27,41,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1345,27,42,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1346,27,43,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1347,27,44,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1348,27,45,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1349,27,46,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1350,27,47,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1351,27,48,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1352,27,49,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1353,27,50,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1354,27,51,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1355,27,52,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1356,27,53,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1357,27,54,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1358,27,55,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1359,27,56,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1360,27,57,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1361,27,58,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1362,27,59,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1363,27,60,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1364,27,61,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1365,27,62,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1366,27,63,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1367,27,64,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1368,27,65,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1369,27,66,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1370,27,67,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1371,27,68,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1372,27,69,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1373,27,70,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1374,27,71,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1398,28,32,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1399,28,33,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1400,28,34,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1401,28,35,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1402,28,36,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1403,28,37,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1404,28,38,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1405,28,39,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1406,28,40,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1407,28,41,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1408,28,42,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1409,28,43,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1410,28,44,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1411,28,45,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1412,28,46,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1413,28,47,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1414,28,48,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1415,28,49,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1416,28,50,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1417,28,51,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1418,28,52,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1419,28,53,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1420,28,54,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1421,28,55,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1422,28,56,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1423,28,57,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1424,28,58,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1425,28,59,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1426,28,60,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1427,28,61,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1428,28,62,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1429,28,63,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1430,28,64,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1431,28,65,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1432,28,66,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1433,28,67,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1434,28,68,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1435,28,69,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1436,28,70,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1437,28,71,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1524,30,32,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1525,30,33,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1526,30,34,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1527,30,35,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1528,30,36,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1529,30,37,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1530,30,38,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1531,30,39,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1532,30,40,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1533,30,41,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1534,30,42,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1535,30,43,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1536,30,44,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1537,30,45,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1538,30,46,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1539,30,47,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1540,30,48,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1541,30,49,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1542,30,50,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1543,30,51,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1544,30,52,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1545,30,53,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1546,30,54,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1547,30,55,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1548,30,56,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1549,30,57,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1550,30,58,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1551,30,59,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1552,30,60,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1553,30,61,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1554,30,62,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1555,30,63,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1556,30,64,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1557,30,65,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1558,30,66,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1559,30,67,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1560,30,68,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1561,30,69,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1562,30,70,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1563,30,71,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1587,31,32,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1588,31,33,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1589,31,34,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1590,31,35,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1591,31,36,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1592,31,37,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1593,31,38,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1594,31,39,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1595,31,40,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1596,31,41,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1597,31,42,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1598,31,43,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1599,31,44,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1600,31,45,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1601,31,46,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1602,31,47,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1603,31,48,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1604,31,49,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1605,31,50,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1606,31,51,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1607,31,52,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1608,31,53,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1609,31,54,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1610,31,55,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1611,31,56,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1612,31,57,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1613,31,58,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1614,31,59,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1615,31,60,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1616,31,61,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1617,31,62,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1618,31,63,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1619,31,64,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1620,31,65,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1621,31,66,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1622,31,67,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1623,31,68,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1624,31,69,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1625,31,70,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1626,31,71,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1713,33,32,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1714,33,33,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1715,33,34,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1716,33,35,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1717,33,36,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1718,33,37,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1719,33,38,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1720,33,39,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1721,33,40,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1722,33,41,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1723,33,42,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1724,33,43,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1725,33,44,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1726,33,45,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1727,33,46,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1728,33,47,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1729,33,48,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1730,33,49,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1731,33,50,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1732,33,51,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1733,33,52,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1734,33,53,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1735,33,54,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1736,33,55,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1737,33,56,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1738,33,57,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1739,33,58,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1740,33,59,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1741,33,60,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1742,33,61,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1743,33,62,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1744,33,63,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1745,33,64,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1746,33,65,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1747,33,66,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1748,33,67,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1749,33,68,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1750,33,69,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1751,33,70,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(1752,33,71,1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(2320,43,74,1,'2026-12-11 19:18:55','2026-12-11 19:18:55'),(2321,43,75,1,'2026-12-11 19:18:55','2026-12-11 19:18:55'),(2322,43,76,1,'2026-12-11 19:18:55','2026-12-11 19:18:55'),(2323,43,77,1,'2026-12-11 19:18:55','2026-12-11 19:18:55'),(2324,43,78,1,'2026-12-11 19:18:55','2026-12-11 19:18:55'),(2325,43,79,1,'2026-12-11 19:18:55','2026-12-11 19:18:55'),(2326,43,80,1,'2026-12-11 19:18:55','2026-12-11 19:18:55'),(2327,43,81,1,'2026-12-11 19:18:55','2026-12-11 19:18:55'),(2328,43,82,1,'2026-12-11 19:18:55','2026-12-11 19:18:55'),(2329,43,83,1,'2026-12-11 19:18:55','2026-12-11 19:18:55'),(2330,43,84,1,'2026-12-11 19:18:55','2026-12-11 19:18:55'),(2331,43,85,1,'2026-12-11 19:18:55','2026-12-11 19:18:55'),(2332,43,86,1,'2026-12-11 19:18:55','2026-12-11 19:18:55'),(2333,43,87,1,'2026-12-11 19:18:55','2026-12-11 19:18:55'),(2334,43,88,1,'2026-12-11 19:18:55','2026-12-11 19:18:55'),(2335,43,89,1,'2026-12-11 19:18:55','2026-12-11 19:18:55'),(2336,43,90,1,'2026-12-11 19:18:55','2026-12-11 19:18:55'),(2337,43,91,1,'2026-12-11 19:18:55','2026-12-11 19:18:55'),(2338,43,92,1,'2026-12-11 19:18:55','2026-12-11 19:18:55'),(2339,43,93,1,'2026-12-11 19:18:55','2026-12-11 19:18:55'),(2340,43,94,1,'2026-12-11 19:18:55','2026-12-11 19:18:55'),(2341,43,95,1,'2026-12-11 19:18:55','2026-12-11 19:18:55'),(2342,43,96,1,'2026-12-11 19:18:55','2026-12-11 19:18:55'),(2343,43,97,1,'2026-12-11 19:18:55','2026-12-11 19:18:55'),(2344,43,98,1,'2026-12-11 19:18:55','2026-12-11 19:18:55'),(2345,43,99,1,'2026-12-11 19:18:55','2026-12-11 19:18:55'),(2346,43,100,1,'2026-12-11 19:18:55','2026-12-11 19:18:55'),(2347,43,101,1,'2026-12-11 19:18:55','2026-12-11 19:18:55'),(2348,43,102,1,'2026-12-11 19:18:55','2026-12-11 19:18:55'),(2349,43,103,1,'2026-12-11 19:18:55','2026-12-11 19:18:55'),(2350,43,104,1,'2026-12-11 19:18:55','2026-12-11 19:18:55'),(2351,43,105,1,'2026-12-11 19:18:55','2026-12-11 19:18:55'),(2446,52,74,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2447,52,75,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2448,52,76,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2449,52,77,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2450,52,78,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2451,52,79,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2452,52,80,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2453,52,81,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2454,52,82,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2455,52,83,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2456,52,84,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2457,52,85,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2458,52,86,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2459,52,87,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2460,52,88,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2461,52,89,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2462,52,90,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2463,52,91,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2464,52,92,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2465,52,93,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2466,52,94,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2467,52,95,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2468,52,96,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2469,52,97,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2470,52,98,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2471,52,99,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2472,52,100,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2473,52,101,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2474,52,102,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2475,52,103,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2476,52,104,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2477,52,105,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2478,52,106,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2479,52,107,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2480,52,108,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2481,52,109,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2482,52,110,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2483,52,111,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2484,52,112,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2485,52,113,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2486,52,274,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2487,52,275,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2488,52,276,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2489,52,277,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2490,52,278,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2491,52,279,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2492,52,280,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2493,52,281,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2494,52,282,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2495,52,283,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2496,52,284,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2497,52,285,1,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(2509,53,74,1,'2026-12-11 20:20:41','2026-12-11 20:20:41'),(2510,53,75,1,'2026-12-11 20:20:41','2026-12-11 20:20:41'),(2511,53,76,1,'2026-12-11 20:20:41','2026-12-11 20:20:41'),(2512,53,77,1,'2026-12-11 20:20:41','2026-12-11 20:20:41'),(2513,53,78,1,'2026-12-11 20:20:41','2026-12-11 20:20:41'),(2514,53,79,1,'2026-12-11 20:20:41','2026-12-11 20:20:41'),(2515,53,80,1,'2026-12-11 20:20:41','2026-12-11 20:20:41'),(2516,53,81,1,'2026-12-11 20:20:41','2026-12-11 20:20:41'),(2517,53,82,1,'2026-12-11 20:20:41','2026-12-11 20:20:41'),(2518,53,83,1,'2026-12-11 20:20:41','2026-12-11 20:20:41'),(2519,53,84,1,'2026-12-11 20:20:41','2026-12-11 20:20:41'),(2520,53,85,1,'2026-12-11 20:20:41','2026-12-11 20:20:41'),(2521,53,86,1,'2026-12-11 20:20:41','2026-12-11 20:20:41'),(2522,53,87,1,'2026-12-11 20:20:41','2026-12-11 20:20:41'),(2523,53,88,1,'2026-12-11 20:20:41','2026-12-11 20:20:41'),(2524,53,89,1,'2026-12-11 20:20:41','2026-12-11 20:20:41'),(2525,53,90,1,'2026-12-11 20:20:41','2026-12-11 20:20:41'),(2526,53,91,1,'2026-12-11 20:20:41','2026-12-11 20:20:41'),(2527,53,92,1,'2026-12-11 20:20:41','2026-12-11 20:20:41'),(2528,53,93,1,'2026-12-11 20:20:41','2026-12-11 20:20:41'),(2529,53,94,1,'2026-12-11 20:20:41','2026-12-11 20:20:41'),(2530,53,95,1,'2026-12-11 20:20:41','2026-12-11 20:20:41'),(2531,53,96,1,'2026-12-11 20:20:41','2026-12-11 20:20:41'),(2532,53,97,1,'2026-12-11 20:20:41','2026-12-11 20:20:41'),(2533,53,98,1,'2026-12-11 20:20:41','2026-12-11 20:20:41'),(2534,53,99,1,'2026-12-11 20:20:41','2026-12-11 20:20:41'),(2535,53,100,1,'2026-12-11 20:20:41','2026-12-11 20:20:41'),(2536,53,101,1,'2026-12-11 20:20:41','2026-12-11 20:20:41'),(2537,53,102,1,'2026-12-11 20:20:41','2026-12-11 20:20:41'),(2538,53,103,1,'2026-12-11 20:20:41','2026-12-11 20:20:41'),(2539,53,104,1,'2026-12-11 20:20:41','2026-12-11 20:20:41'),(2540,53,105,1,'2026-12-11 20:20:41','2026-12-11 20:20:41'),(2541,54,32,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2542,54,33,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2543,54,34,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2544,54,35,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2545,54,36,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2546,54,37,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2547,54,38,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2548,54,39,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2549,54,40,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2550,54,41,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2551,54,42,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2552,54,43,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2553,54,44,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2554,54,45,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2555,54,46,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2556,54,47,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2557,54,48,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2558,54,49,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2559,54,50,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2560,54,51,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2561,54,52,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2562,54,53,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2563,54,54,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2564,54,55,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2565,54,56,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2566,54,57,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2567,54,58,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2568,54,59,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2569,54,60,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2570,54,61,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2571,54,62,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2572,54,63,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2573,54,64,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2574,54,65,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2575,54,66,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2576,54,67,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2577,54,68,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2578,54,69,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2579,54,70,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2580,54,71,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2581,54,202,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2582,54,203,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2583,54,204,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2584,54,205,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2585,54,206,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2586,54,207,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2587,54,208,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2588,54,209,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2589,54,210,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2590,54,211,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2591,54,212,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2592,54,213,1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(2604,55,32,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2605,55,33,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2606,55,34,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2607,55,35,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2608,55,36,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2609,55,37,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2610,55,38,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2611,55,39,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2612,55,40,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2613,55,41,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2614,55,42,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2615,55,43,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2616,55,44,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2617,55,45,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2618,55,46,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2619,55,47,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2620,55,48,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2621,55,49,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2622,55,50,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2623,55,51,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2624,55,52,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2625,55,53,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2626,55,54,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2627,55,55,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2628,55,56,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2629,55,57,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2630,55,58,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2631,55,59,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2632,55,60,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2633,55,61,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2634,55,62,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2635,55,63,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2636,55,64,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2637,55,65,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2638,55,66,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2639,55,67,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2640,55,68,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2641,55,69,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2642,55,70,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2643,55,71,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2644,55,202,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2645,55,203,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2646,55,204,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2647,55,205,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2648,55,206,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2649,55,207,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2650,55,208,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2651,55,209,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2652,55,210,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2653,55,211,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2654,55,212,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2655,55,213,1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(2719,57,32,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2720,57,33,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2721,57,34,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2722,57,35,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2723,57,36,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2724,57,37,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2725,57,38,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2726,57,39,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2727,57,40,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2728,57,41,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2729,57,42,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2730,57,43,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2731,57,44,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2732,57,45,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2733,57,46,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2734,57,47,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2735,57,48,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2736,57,49,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2737,57,50,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2738,57,51,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2739,57,52,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2740,57,53,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2741,57,54,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2742,57,55,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2743,57,56,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2744,57,57,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2745,57,58,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2746,57,59,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2747,57,60,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2748,57,61,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2749,57,62,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2750,57,63,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2751,57,64,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2752,57,65,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2753,57,66,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2754,57,67,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2755,57,68,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2756,57,69,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2757,57,70,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2758,57,71,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2759,57,202,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2760,57,203,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2761,57,204,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2762,57,205,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2763,57,206,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2764,57,207,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2765,57,208,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2766,57,209,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2767,57,210,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2768,57,211,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2769,57,212,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2770,57,213,1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(2782,58,32,1,'2026-12-13 05:12:52','2026-12-13 05:12:52'),(2783,58,33,1,'2026-12-13 05:12:52','2026-12-13 05:12:52'),(2784,58,34,1,'2026-12-13 05:12:52','2026-12-13 05:12:52'),(2785,58,35,1,'2026-12-13 05:12:52','2026-12-13 05:12:52'),(2786,58,36,1,'2026-12-13 05:12:52','2026-12-13 05:12:52'),(2787,58,37,1,'2026-12-13 05:12:52','2026-12-13 05:12:52'),(2788,58,38,1,'2026-12-13 05:12:52','2026-12-13 05:12:52'),(2789,58,39,1,'2026-12-13 05:12:52','2026-12-13 05:12:52'),(2790,58,40,1,'2026-12-13 05:12:52','2026-12-13 05:12:52'),(2791,58,41,1,'2026-12-13 05:12:52','2026-12-13 05:12:52'),(2792,58,42,1,'2026-12-13 05:12:52','2026-12-13 05:12:52'),(2793,58,43,1,'2026-12-13 05:12:52','2026-12-13 05:12:52'),(2794,58,44,1,'2026-12-13 05:12:52','2026-12-13 05:12:52'),(2795,58,45,1,'2026-12-13 05:12:52','2026-12-13 05:12:52'),(2796,58,46,1,'2026-12-13 05:12:52','2026-12-13 05:12:52'),(2797,58,47,1,'2026-12-13 05:12:52','2026-12-13 05:12:52'),(2798,58,48,1,'2026-12-13 05:12:52','2026-12-13 05:12:52'),(2799,58,49,1,'2026-12-13 05:12:52','2026-12-13 05:12:52'),(2800,58,50,1,'2026-12-13 05:12:52','2026-12-13 05:12:52'),(2801,58,51,1,'2026-12-13 05:12:52','2026-12-13 05:12:52'),(2802,58,52,1,'2026-12-13 05:12:52','2026-12-13 05:12:52'),(2803,58,53,1,'2026-12-13 05:12:52','2026-12-13 05:12:52'),(2804,58,54,1,'2026-12-13 05:12:52','2026-12-13 05:12:52'),(2805,58,55,1,'2026-12-13 05:12:52','2026-12-13 05:12:52'),(2806,58,56,1,'2026-12-13 05:12:52','2026-12-13 05:12:52'),(2807,58,57,1,'2026-12-13 05:12:52','2026-12-13 05:12:52'),(2808,58,58,1,'2026-12-13 05:12:52','2026-12-13 05:12:52'),(2809,58,59,1,'2026-12-13 05:12:52','2026-12-13 05:12:52'),(2810,58,60,1,'2026-12-13 05:12:52','2026-12-13 05:12:52'),(2811,58,61,1,'2026-12-13 05:12:52','2026-12-13 05:12:52'),(2812,58,62,1,'2026-12-13 05:12:52','2026-12-13 05:12:52'),(2813,58,63,1,'2026-12-13 05:12:52','2026-12-13 05:12:52'),(2814,59,32,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2815,59,33,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2816,59,34,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2817,59,35,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2818,59,36,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2819,59,37,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2820,59,38,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2821,59,39,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2822,59,40,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2823,59,41,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2824,59,42,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2825,59,43,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2826,59,44,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2827,59,45,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2828,59,46,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2829,59,47,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2830,59,48,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2831,59,49,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2832,59,50,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2833,59,51,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2834,59,52,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2835,59,53,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2836,59,54,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2837,59,55,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2838,59,56,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2839,59,57,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2840,59,58,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2841,59,59,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2842,59,60,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2843,59,61,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2844,59,62,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2845,59,63,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2846,59,64,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2847,59,65,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2848,59,66,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2849,59,67,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2850,59,68,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2851,59,69,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2852,59,70,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2853,59,71,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2854,59,202,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2855,59,203,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2856,59,204,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2857,59,205,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2858,59,206,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2859,59,207,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2860,59,208,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2861,59,209,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2862,59,210,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2863,59,211,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2864,59,212,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(2865,59,213,1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(3003,62,32,1,'2026-12-14 03:50:10','2026-12-14 03:50:10'),(3004,62,33,1,'2026-12-14 03:50:10','2026-12-14 03:50:10'),(3005,62,34,1,'2026-12-14 03:50:10','2026-12-14 03:50:10'),(3006,62,35,1,'2026-12-14 03:50:10','2026-12-14 03:50:10'),(3007,62,36,1,'2026-12-14 03:50:10','2026-12-14 03:50:10'),(3008,62,37,1,'2026-12-14 03:50:10','2026-12-14 03:50:10'),(3009,62,38,1,'2026-12-14 03:50:10','2026-12-14 03:50:10'),(3010,62,39,1,'2026-12-14 03:50:10','2026-12-14 03:50:10'),(3011,62,40,1,'2026-12-14 03:50:10','2026-12-14 03:50:10'),(3012,62,41,1,'2026-12-14 03:50:10','2026-12-14 03:50:10'),(3013,62,42,1,'2026-12-14 03:50:10','2026-12-14 03:50:10'),(3014,62,43,1,'2026-12-14 03:50:10','2026-12-14 03:50:10'),(3015,62,44,1,'2026-12-14 03:50:10','2026-12-14 03:50:10'),(3016,62,45,1,'2026-12-14 03:50:10','2026-12-14 03:50:10'),(3017,62,46,1,'2026-12-14 03:50:10','2026-12-14 03:50:10'),(3018,62,47,1,'2026-12-14 03:50:10','2026-12-14 03:50:10'),(3019,62,48,1,'2026-12-14 03:50:10','2026-12-14 03:50:10'),(3020,62,49,1,'2026-12-14 03:50:10','2026-12-14 03:50:10'),(3021,62,50,1,'2026-12-14 03:50:10','2026-12-14 03:50:10'),(3022,62,51,1,'2026-12-14 03:50:10','2026-12-14 03:50:10'),(3023,62,52,1,'2026-12-14 03:50:10','2026-12-14 03:50:10'),(3024,62,53,1,'2026-12-14 03:50:10','2026-12-14 03:50:10'),(3025,62,54,1,'2026-12-14 03:50:10','2026-12-14 03:50:10'),(3026,62,55,1,'2026-12-14 03:50:10','2026-12-14 03:50:10'),(3027,62,56,1,'2026-12-14 03:50:10','2026-12-14 03:50:10'),(3028,62,57,1,'2026-12-14 03:50:10','2026-12-14 03:50:10'),(3029,62,58,1,'2026-12-14 03:50:10','2026-12-14 03:50:10'),(3030,62,59,1,'2026-12-14 03:50:10','2026-12-14 03:50:10'),(3031,62,60,1,'2026-12-14 03:50:10','2026-12-14 03:50:10'),(3032,62,61,1,'2026-12-14 03:50:10','2026-12-14 03:50:10'),(3033,62,62,1,'2026-12-14 03:50:10','2026-12-14 03:50:10'),(3034,62,63,1,'2026-12-14 03:50:10','2026-12-14 03:50:10'),(3328,68,32,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3329,68,33,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3330,68,34,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3331,68,35,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3332,68,36,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3333,68,37,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3334,68,38,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3335,68,39,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3336,68,40,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3337,68,41,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3338,68,42,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3339,68,43,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3340,68,44,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3341,68,45,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3342,68,46,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3343,68,47,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3344,68,48,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3345,68,49,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3346,68,50,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3347,68,51,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3348,68,52,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3349,68,53,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3350,68,54,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3351,68,55,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3352,68,56,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3353,68,57,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3354,68,58,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3355,68,59,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3356,68,60,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3357,68,61,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3358,68,62,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3359,68,63,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3391,69,32,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3392,69,33,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3393,69,34,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3394,69,35,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3395,69,36,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3396,69,37,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3397,69,38,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3398,69,39,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3399,69,40,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3400,69,41,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3401,69,42,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3402,69,43,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3403,69,44,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3404,69,45,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3405,69,46,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3406,69,47,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3407,69,48,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3408,69,49,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3409,69,50,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3410,69,51,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3411,69,52,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3412,69,53,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3413,69,54,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3414,69,55,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3415,69,56,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3416,69,57,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3417,69,58,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3418,69,59,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3419,69,60,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3420,69,61,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3421,69,62,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3422,69,63,1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(3801,38,32,1,'2026-12-20 04:00:44','2026-12-20 04:00:44'),(3802,38,33,1,'2026-12-20 04:00:44','2026-12-20 04:00:44'),(3803,38,34,1,'2026-12-20 04:00:44','2026-12-20 04:00:44'),(3804,38,35,1,'2026-12-20 04:00:44','2026-12-20 04:00:44'),(3805,38,36,1,'2026-12-20 04:00:44','2026-12-20 04:00:44'),(3806,38,37,1,'2026-12-20 04:00:44','2026-12-20 04:00:44'),(3807,38,38,1,'2026-12-20 04:00:44','2026-12-20 04:00:44'),(3808,38,39,1,'2026-12-20 04:00:44','2026-12-20 04:00:44'),(3809,38,40,1,'2026-12-20 04:00:44','2026-12-20 04:00:44'),(3810,38,41,1,'2026-12-20 04:00:44','2026-12-20 04:00:44'),(3811,38,42,1,'2026-12-20 04:00:44','2026-12-20 04:00:44'),(3812,38,43,1,'2026-12-20 04:00:44','2026-12-20 04:00:44'),(3813,38,44,1,'2026-12-20 04:00:44','2026-12-20 04:00:44'),(3814,38,45,1,'2026-12-20 04:00:44','2026-12-20 04:00:44'),(3815,38,46,1,'2026-12-20 04:00:44','2026-12-20 04:00:44'),(3816,38,47,1,'2026-12-20 04:00:44','2026-12-20 04:00:44'),(3817,38,48,1,'2026-12-20 04:00:44','2026-12-20 04:00:44'),(3818,38,49,1,'2026-12-20 04:00:44','2026-12-20 04:00:44'),(3819,38,50,1,'2026-12-20 04:00:44','2026-12-20 04:00:44'),(3820,38,51,1,'2026-12-20 04:00:44','2026-12-20 04:00:44'),(3821,38,52,1,'2026-12-20 04:00:44','2026-12-20 04:00:44'),(3822,38,53,1,'2026-12-20 04:00:44','2026-12-20 04:00:44'),(3823,38,54,1,'2026-12-20 04:00:44','2026-12-20 04:00:44'),(3824,38,55,1,'2026-12-20 04:00:44','2026-12-20 04:00:44'),(3825,38,56,1,'2026-12-20 04:00:44','2026-12-20 04:00:44'),(3826,38,57,1,'2026-12-20 04:00:44','2026-12-20 04:00:44'),(3827,38,58,1,'2026-12-20 04:00:44','2026-12-20 04:00:44'),(3828,38,59,1,'2026-12-20 04:00:44','2026-12-20 04:00:44'),(3829,38,60,1,'2026-12-20 04:00:44','2026-12-20 04:00:44'),(3830,38,61,1,'2026-12-20 04:00:44','2026-12-20 04:00:44'),(3831,38,62,1,'2026-12-20 04:00:44','2026-12-20 04:00:44'),(3832,38,63,1,'2026-12-20 04:00:44','2026-12-20 04:00:44'),(3833,38,64,1,'2026-12-20 04:00:44','2026-12-20 04:00:44'),(3834,38,65,1,'2026-12-20 04:00:44','2026-12-20 04:00:44'),(3835,38,66,1,'2026-12-20 04:00:44','2026-12-20 04:00:44'),(3836,38,67,1,'2026-12-20 04:00:44','2026-12-20 04:00:44'),(3837,38,68,1,'2026-12-20 04:00:44','2026-12-20 04:00:44'),(3838,38,69,1,'2026-12-20 04:00:44','2026-12-20 04:00:44'),(3839,38,70,1,'2026-12-20 04:00:44','2026-12-20 04:00:44'),(3840,38,71,1,'2026-12-20 04:00:44','2026-12-20 04:00:44'),(3864,72,32,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3865,72,33,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3866,72,34,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3867,72,35,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3868,72,36,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3869,72,37,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3870,72,38,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3871,72,39,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3872,72,40,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3873,72,41,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3874,72,42,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3875,72,43,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3876,72,44,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3877,72,45,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3878,72,46,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3879,72,47,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3880,72,48,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3881,72,49,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3882,72,50,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3883,72,51,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3884,72,52,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3885,72,53,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3886,72,54,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3887,72,55,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3888,72,56,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3889,72,57,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3890,72,58,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3891,72,59,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3892,72,60,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3893,72,61,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3894,72,62,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3895,72,63,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3896,72,64,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3897,72,65,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3898,72,66,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3899,72,67,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3900,72,68,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3901,72,69,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3902,72,70,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3903,72,71,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3904,72,202,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3905,72,203,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3906,72,204,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3907,72,205,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3908,72,206,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3909,72,207,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3910,72,208,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3911,72,209,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3912,72,210,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3913,72,211,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3914,72,212,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3915,72,213,1,'2026-12-20 04:00:46','2026-12-20 04:00:46'),(3927,37,32,1,'2026-12-20 04:00:52','2026-12-20 04:00:52'),(3928,37,33,1,'2026-12-20 04:00:52','2026-12-20 04:00:52'),(3929,37,34,1,'2026-12-20 04:00:52','2026-12-20 04:00:52'),(3930,37,35,1,'2026-12-20 04:00:52','2026-12-20 04:00:52'),(3931,37,36,1,'2026-12-20 04:00:52','2026-12-20 04:00:52'),(3932,37,37,1,'2026-12-20 04:00:52','2026-12-20 04:00:52'),(3933,37,38,1,'2026-12-20 04:00:52','2026-12-20 04:00:52'),(3934,37,39,1,'2026-12-20 04:00:52','2026-12-20 04:00:52'),(3935,37,40,1,'2026-12-20 04:00:52','2026-12-20 04:00:52'),(3936,37,41,1,'2026-12-20 04:00:52','2026-12-20 04:00:52'),(3937,37,42,1,'2026-12-20 04:00:52','2026-12-20 04:00:52'),(3938,37,43,1,'2026-12-20 04:00:52','2026-12-20 04:00:52'),(3939,37,44,1,'2026-12-20 04:00:52','2026-12-20 04:00:52'),(3940,37,45,1,'2026-12-20 04:00:52','2026-12-20 04:00:52'),(3941,37,46,1,'2026-12-20 04:00:52','2026-12-20 04:00:52'),(3942,37,47,1,'2026-12-20 04:00:52','2026-12-20 04:00:52'),(3943,37,48,1,'2026-12-20 04:00:52','2026-12-20 04:00:52'),(3944,37,49,1,'2026-12-20 04:00:52','2026-12-20 04:00:52'),(3945,37,50,1,'2026-12-20 04:00:52','2026-12-20 04:00:52'),(3946,37,51,1,'2026-12-20 04:00:52','2026-12-20 04:00:52'),(3947,37,52,1,'2026-12-20 04:00:52','2026-12-20 04:00:52'),(3948,37,53,1,'2026-12-20 04:00:52','2026-12-20 04:00:52'),(3949,37,54,1,'2026-12-20 04:00:52','2026-12-20 04:00:52'),(3950,37,55,1,'2026-12-20 04:00:52','2026-12-20 04:00:52'),(3951,37,56,1,'2026-12-20 04:00:52','2026-12-20 04:00:52'),(3952,37,57,1,'2026-12-20 04:00:52','2026-12-20 04:00:52'),(3953,37,58,1,'2026-12-20 04:00:52','2026-12-20 04:00:52'),(3954,37,59,1,'2026-12-20 04:00:52','2026-12-20 04:00:52'),(3955,37,60,1,'2026-12-20 04:00:52','2026-12-20 04:00:52'),(3956,37,61,1,'2026-12-20 04:00:52','2026-12-20 04:00:52'),(3957,37,62,1,'2026-12-20 04:00:52','2026-12-20 04:00:52'),(3958,37,63,1,'2026-12-20 04:00:52','2026-12-20 04:00:52'),(3959,37,64,1,'2026-12-20 04:00:52','2026-12-20 04:00:52'),(3960,37,65,1,'2026-12-20 04:00:52','2026-12-20 04:00:52'),(3961,37,66,1,'2026-12-20 04:00:52','2026-12-20 04:00:52'),(3962,37,67,1,'2026-12-20 04:00:52','2026-12-20 04:00:52'),(3963,37,68,1,'2026-12-20 04:00:52','2026-12-20 04:00:52'),(3964,37,69,1,'2026-12-20 04:00:52','2026-12-20 04:00:52'),(3965,37,70,1,'2026-12-20 04:00:52','2026-12-20 04:00:52'),(3966,37,71,1,'2026-12-20 04:00:52','2026-12-20 04:00:52'),(3990,65,32,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(3991,65,33,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(3992,65,34,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(3993,65,35,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(3994,65,36,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(3995,65,37,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(3996,65,38,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(3997,65,39,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(3998,65,40,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(3999,65,41,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(4000,65,42,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(4001,65,43,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(4002,65,44,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(4003,65,45,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(4004,65,46,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(4005,65,47,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(4006,65,48,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(4007,65,49,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(4008,65,50,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(4009,65,51,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(4010,65,52,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(4011,65,53,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(4012,65,54,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(4013,65,55,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(4014,65,56,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(4015,65,57,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(4016,65,58,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(4017,65,59,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(4018,65,60,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(4019,65,61,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(4020,65,62,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(4021,65,63,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(4022,65,64,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(4023,65,65,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(4024,65,66,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(4025,65,67,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(4026,65,68,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(4027,65,69,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(4028,65,70,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(4029,65,71,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(4030,65,202,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(4031,65,203,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(4032,65,204,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(4033,65,205,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(4034,65,206,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(4035,65,207,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(4036,65,208,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(4037,65,209,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(4038,65,210,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(4039,65,211,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(4040,65,212,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(4041,65,213,1,'2026-12-20 04:00:57','2026-12-20 04:00:57'),(4053,36,32,1,'2026-12-20 04:01:00','2026-12-20 04:01:00'),(4054,36,33,1,'2026-12-20 04:01:00','2026-12-20 04:01:00'),(4055,36,34,1,'2026-12-20 04:01:00','2026-12-20 04:01:00'),(4056,36,35,1,'2026-12-20 04:01:00','2026-12-20 04:01:00'),(4057,36,36,1,'2026-12-20 04:01:00','2026-12-20 04:01:00'),(4058,36,37,1,'2026-12-20 04:01:00','2026-12-20 04:01:00'),(4059,36,38,1,'2026-12-20 04:01:00','2026-12-20 04:01:00'),(4060,36,39,1,'2026-12-20 04:01:00','2026-12-20 04:01:00'),(4061,36,40,1,'2026-12-20 04:01:00','2026-12-20 04:01:00'),(4062,36,41,1,'2026-12-20 04:01:00','2026-12-20 04:01:00'),(4063,36,42,1,'2026-12-20 04:01:00','2026-12-20 04:01:00'),(4064,36,43,1,'2026-12-20 04:01:00','2026-12-20 04:01:00'),(4065,36,44,1,'2026-12-20 04:01:00','2026-12-20 04:01:00'),(4066,36,45,1,'2026-12-20 04:01:00','2026-12-20 04:01:00'),(4067,36,46,1,'2026-12-20 04:01:00','2026-12-20 04:01:00'),(4068,36,47,1,'2026-12-20 04:01:00','2026-12-20 04:01:00'),(4069,36,48,1,'2026-12-20 04:01:00','2026-12-20 04:01:00'),(4070,36,49,1,'2026-12-20 04:01:00','2026-12-20 04:01:00'),(4071,36,50,1,'2026-12-20 04:01:00','2026-12-20 04:01:00'),(4072,36,51,1,'2026-12-20 04:01:00','2026-12-20 04:01:00'),(4073,36,52,1,'2026-12-20 04:01:00','2026-12-20 04:01:00'),(4074,36,53,1,'2026-12-20 04:01:00','2026-12-20 04:01:00'),(4075,36,54,1,'2026-12-20 04:01:00','2026-12-20 04:01:00'),(4076,36,55,1,'2026-12-20 04:01:00','2026-12-20 04:01:00'),(4077,36,56,1,'2026-12-20 04:01:00','2026-12-20 04:01:00'),(4078,36,57,1,'2026-12-20 04:01:00','2026-12-20 04:01:00'),(4079,36,58,1,'2026-12-20 04:01:00','2026-12-20 04:01:00'),(4080,36,59,1,'2026-12-20 04:01:00','2026-12-20 04:01:00'),(4081,36,60,1,'2026-12-20 04:01:00','2026-12-20 04:01:00'),(4082,36,61,1,'2026-12-20 04:01:00','2026-12-20 04:01:00'),(4083,36,62,1,'2026-12-20 04:01:00','2026-12-20 04:01:00'),(4084,36,63,1,'2026-12-20 04:01:00','2026-12-20 04:01:00'),(4085,36,64,1,'2026-12-20 04:01:00','2026-12-20 04:01:00'),(4086,36,65,1,'2026-12-20 04:01:00','2026-12-20 04:01:00'),(4087,36,66,1,'2026-12-20 04:01:00','2026-12-20 04:01:00'),(4088,36,67,1,'2026-12-20 04:01:00','2026-12-20 04:01:00'),(4089,36,68,1,'2026-12-20 04:01:00','2026-12-20 04:01:00'),(4090,36,69,1,'2026-12-20 04:01:00','2026-12-20 04:01:00'),(4091,36,70,1,'2026-12-20 04:01:00','2026-12-20 04:01:00'),(4092,36,71,1,'2026-12-20 04:01:00','2026-12-20 04:01:00'),(4116,63,74,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4117,63,75,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4118,63,76,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4119,63,77,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4120,63,78,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4121,63,79,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4122,63,80,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4123,63,81,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4124,63,82,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4125,63,83,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4126,63,84,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4127,63,85,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4128,63,86,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4129,63,87,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4130,63,88,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4131,63,89,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4132,63,90,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4133,63,91,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4134,63,92,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4135,63,93,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4136,63,94,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4137,63,95,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4138,63,96,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4139,63,97,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4140,63,98,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4141,63,99,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4142,63,100,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4143,63,101,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4144,63,102,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4145,63,103,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4146,63,104,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4147,63,105,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4148,63,106,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4149,63,107,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4150,63,108,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4151,63,109,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4152,63,110,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4153,63,111,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4154,63,112,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4155,63,113,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4156,63,274,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4157,63,275,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4158,63,276,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4159,63,277,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4160,63,278,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4161,63,279,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4162,63,280,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4163,63,281,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4164,63,282,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4165,63,283,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4166,63,284,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4167,63,285,1,'2026-12-20 04:01:03','2026-12-20 04:01:03'),(4179,64,74,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4180,64,75,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4181,64,76,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4182,64,77,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4183,64,78,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4184,64,79,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4185,64,80,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4186,64,81,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4187,64,82,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4188,64,83,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4189,64,84,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4190,64,85,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4191,64,86,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4192,64,87,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4193,64,88,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4194,64,89,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4195,64,90,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4196,64,91,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4197,64,92,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4198,64,93,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4199,64,94,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4200,64,95,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4201,64,96,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4202,64,97,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4203,64,98,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4204,64,99,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4205,64,100,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4206,64,101,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4207,64,102,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4208,64,103,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4209,64,104,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4210,64,105,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4211,64,106,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4212,64,107,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4213,64,108,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4214,64,109,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4215,64,110,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4216,64,111,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4217,64,112,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4218,64,113,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4219,64,274,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4220,64,275,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4221,64,276,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4222,64,277,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4223,64,278,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4224,64,279,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4225,64,280,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4226,64,281,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4227,64,282,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4228,64,283,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4229,64,284,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4230,64,285,1,'2026-12-20 04:01:06','2026-12-20 04:01:06'),(4242,61,32,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4243,61,33,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4244,61,34,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4245,61,35,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4246,61,36,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4247,61,37,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4248,61,38,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4249,61,39,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4250,61,40,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4251,61,41,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4252,61,42,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4253,61,43,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4254,61,44,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4255,61,45,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4256,61,46,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4257,61,47,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4258,61,48,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4259,61,49,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4260,61,50,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4261,61,51,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4262,61,52,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4263,61,53,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4264,61,54,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4265,61,55,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4266,61,56,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4267,61,57,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4268,61,58,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4269,61,59,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4270,61,60,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4271,61,61,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4272,61,62,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4273,61,63,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4274,61,64,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4275,61,65,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4276,61,66,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4277,61,67,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4278,61,68,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4279,61,69,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4280,61,70,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4281,61,71,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4282,61,202,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4283,61,203,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4284,61,204,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4285,61,205,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4286,61,206,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4287,61,207,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4288,61,208,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4289,61,209,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4290,61,210,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4291,61,211,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4292,61,212,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4293,61,213,1,'2026-12-20 04:01:08','2026-12-20 04:01:08'),(4305,60,32,1,'2026-12-20 04:01:14','2026-12-20 04:01:14'),(4306,60,33,1,'2026-12-20 04:01:14','2026-12-20 04:01:14'),(4307,60,34,1,'2026-12-20 04:01:14','2026-12-20 04:01:14'),(4308,60,35,1,'2026-12-20 04:01:14','2026-12-20 04:01:14'),(4309,60,36,1,'2026-12-20 04:01:14','2026-12-20 04:01:14'),(4310,60,37,1,'2026-12-20 04:01:14','2026-12-20 04:01:14'),(4311,60,38,1,'2026-12-20 04:01:14','2026-12-20 04:01:14'),(4312,60,39,1,'2026-12-20 04:01:14','2026-12-20 04:01:14'),(4313,60,40,1,'2026-12-20 04:01:14','2026-12-20 04:01:14'),(4314,60,41,1,'2026-12-20 04:01:14','2026-12-20 04:01:14'),(4315,60,42,1,'2026-12-20 04:01:14','2026-12-20 04:01:14'),(4316,60,43,1,'2026-12-20 04:01:14','2026-12-20 04:01:14'),(4317,60,44,1,'2026-12-20 04:01:14','2026-12-20 04:01:14'),(4318,60,45,1,'2026-12-20 04:01:14','2026-12-20 04:01:14'),(4319,60,46,1,'2026-12-20 04:01:14','2026-12-20 04:01:14'),(4320,60,47,1,'2026-12-20 04:01:14','2026-12-20 04:01:14'),(4321,60,48,1,'2026-12-20 04:01:14','2026-12-20 04:01:14'),(4322,60,49,1,'2026-12-20 04:01:14','2026-12-20 04:01:14'),(4323,60,50,1,'2026-12-20 04:01:14','2026-12-20 04:01:14'),(4324,60,51,1,'2026-12-20 04:01:14','2026-12-20 04:01:14'),(4325,60,52,1,'2026-12-20 04:01:14','2026-12-20 04:01:14'),(4326,60,53,1,'2026-12-20 04:01:14','2026-12-20 04:01:14'),(4327,60,54,1,'2026-12-20 04:01:14','2026-12-20 04:01:14'),(4328,60,55,1,'2026-12-20 04:01:14','2026-12-20 04:01:14'),(4329,60,56,1,'2026-12-20 04:01:14','2026-12-20 04:01:14'),(4330,60,57,1,'2026-12-20 04:01:14','2026-12-20 04:01:14'),(4331,60,58,1,'2026-12-20 04:01:14','2026-12-20 04:01:14'),(4332,60,59,1,'2026-12-20 04:01:14','2026-12-20 04:01:14'),(4333,60,60,1,'2026-12-20 04:01:14','2026-12-20 04:01:14'),(4334,60,61,1,'2026-12-20 04:01:14','2026-12-20 04:01:14'),(4335,60,62,1,'2026-12-20 04:01:14','2026-12-20 04:01:14'),(4336,60,63,1,'2026-12-20 04:01:14','2026-12-20 04:01:14'),(4368,9,32,1,'2026-12-20 04:04:34','2026-12-20 04:04:34'),(4369,9,33,1,'2026-12-20 04:04:34','2026-12-20 04:04:34'),(4370,9,34,1,'2026-12-20 04:04:34','2026-12-20 04:04:34'),(4371,9,35,1,'2026-12-20 04:04:34','2026-12-20 04:04:34'),(4372,9,36,1,'2026-12-20 04:04:34','2026-12-20 04:04:34'),(4373,9,37,1,'2026-12-20 04:04:34','2026-12-20 04:04:34'),(4374,9,38,1,'2026-12-20 04:04:34','2026-12-20 04:04:34'),(4375,9,39,1,'2026-12-20 04:04:34','2026-12-20 04:04:34'),(4376,9,40,1,'2026-12-20 04:04:34','2026-12-20 04:04:34'),(4377,9,41,1,'2026-12-20 04:04:34','2026-12-20 04:04:34'),(4378,9,42,1,'2026-12-20 04:04:34','2026-12-20 04:04:34'),(4379,9,43,1,'2026-12-20 04:04:34','2026-12-20 04:04:34'),(4380,9,44,1,'2026-12-20 04:04:34','2026-12-20 04:04:34'),(4381,9,45,1,'2026-12-20 04:04:34','2026-12-20 04:04:34'),(4382,9,46,1,'2026-12-20 04:04:34','2026-12-20 04:04:34'),(4383,9,47,1,'2026-12-20 04:04:34','2026-12-20 04:04:34'),(4384,9,48,1,'2026-12-20 04:04:34','2026-12-20 04:04:34'),(4385,9,49,1,'2026-12-20 04:04:34','2026-12-20 04:04:34'),(4386,9,50,1,'2026-12-20 04:04:34','2026-12-20 04:04:34'),(4387,9,51,1,'2026-12-20 04:04:34','2026-12-20 04:04:34'),(4388,9,52,1,'2026-12-20 04:04:34','2026-12-20 04:04:34'),(4389,9,53,1,'2026-12-20 04:04:34','2026-12-20 04:04:34'),(4390,9,54,1,'2026-12-20 04:04:34','2026-12-20 04:04:34'),(4391,9,55,1,'2026-12-20 04:04:34','2026-12-20 04:04:34'),(4392,9,56,1,'2026-12-20 04:04:34','2026-12-20 04:04:34'),(4393,9,57,1,'2026-12-20 04:04:34','2026-12-20 04:04:34'),(4394,9,58,1,'2026-12-20 04:04:34','2026-12-20 04:04:34'),(4395,9,59,1,'2026-12-20 04:04:34','2026-12-20 04:04:34'),(4396,9,60,1,'2026-12-20 04:04:34','2026-12-20 04:04:34'),(4397,9,61,1,'2026-12-20 04:04:34','2026-12-20 04:04:34'),(4398,9,62,1,'2026-12-20 04:04:34','2026-12-20 04:04:34'),(4399,9,63,1,'2026-12-20 04:04:34','2026-12-20 04:04:34'),(4400,9,64,1,'2026-12-20 04:04:34','2026-12-20 04:04:34'),(4401,9,65,1,'2026-12-20 04:04:34','2026-12-20 04:04:34'),(4402,9,66,1,'2026-12-20 04:04:34','2026-12-20 04:04:34'),(4403,9,67,1,'2026-12-20 04:04:34','2026-12-20 04:04:34'),(4404,9,68,1,'2026-12-20 04:04:34','2026-12-20 04:04:34'),(4405,9,69,1,'2026-12-20 04:04:34','2026-12-20 04:04:34'),(4406,9,70,1,'2026-12-20 04:04:34','2026-12-20 04:04:34'),(4407,9,71,1,'2026-12-20 04:04:34','2026-12-20 04:04:34'),(4431,73,32,1,'2026-12-20 04:11:07','2026-12-20 04:11:07'),(4432,73,33,1,'2026-12-20 04:11:07','2026-12-20 04:11:07'),(4433,73,34,1,'2026-12-20 04:11:07','2026-12-20 04:11:07'),(4434,73,35,1,'2026-12-20 04:11:07','2026-12-20 04:11:07'),(4435,73,36,1,'2026-12-20 04:11:07','2026-12-20 04:11:07'),(4436,73,37,1,'2026-12-20 04:11:07','2026-12-20 04:11:07'),(4437,73,38,1,'2026-12-20 04:11:07','2026-12-20 04:11:07'),(4438,73,39,1,'2026-12-20 04:11:07','2026-12-20 04:11:07'),(4439,73,40,1,'2026-12-20 04:11:07','2026-12-20 04:11:07'),(4440,73,41,1,'2026-12-20 04:11:07','2026-12-20 04:11:07'),(4441,73,42,1,'2026-12-20 04:11:07','2026-12-20 04:11:07'),(4442,73,43,1,'2026-12-20 04:11:07','2026-12-20 04:11:07'),(4443,73,44,1,'2026-12-20 04:11:07','2026-12-20 04:11:07'),(4444,73,45,1,'2026-12-20 04:11:07','2026-12-20 04:11:07'),(4445,73,46,1,'2026-12-20 04:11:07','2026-12-20 04:11:07'),(4446,73,47,1,'2026-12-20 04:11:07','2026-12-20 04:11:07'),(4447,73,48,1,'2026-12-20 04:11:07','2026-12-20 04:11:07'),(4448,73,49,1,'2026-12-20 04:11:07','2026-12-20 04:11:07'),(4449,73,50,1,'2026-12-20 04:11:07','2026-12-20 04:11:07'),(4450,73,51,1,'2026-12-20 04:11:07','2026-12-20 04:11:07'),(4451,73,52,1,'2026-12-20 04:11:07','2026-12-20 04:11:07'),(4452,73,53,1,'2026-12-20 04:11:07','2026-12-20 04:11:07'),(4453,73,54,1,'2026-12-20 04:11:07','2026-12-20 04:11:07'),(4454,73,55,1,'2026-12-20 04:11:07','2026-12-20 04:11:07'),(4455,73,56,1,'2026-12-20 04:11:07','2026-12-20 04:11:07'),(4456,73,57,1,'2026-12-20 04:11:07','2026-12-20 04:11:07'),(4457,73,58,1,'2026-12-20 04:11:07','2026-12-20 04:11:07'),(4458,73,59,1,'2026-12-20 04:11:07','2026-12-20 04:11:07'),(4459,73,60,1,'2026-12-20 04:11:07','2026-12-20 04:11:07'),(4460,73,61,1,'2026-12-20 04:11:07','2026-12-20 04:11:07'),(4461,73,62,1,'2026-12-20 04:11:07','2026-12-20 04:11:07'),(4462,73,63,1,'2026-12-20 04:11:07','2026-12-20 04:11:07'),(4494,70,32,1,'2026-12-20 04:14:48','2026-12-20 04:14:48'),(4495,70,33,1,'2026-12-20 04:14:48','2026-12-20 04:14:48'),(4496,70,34,1,'2026-12-20 04:14:48','2026-12-20 04:14:48'),(4497,70,35,1,'2026-12-20 04:14:48','2026-12-20 04:14:48'),(4498,70,36,1,'2026-12-20 04:14:48','2026-12-20 04:14:48'),(4499,70,37,1,'2026-12-20 04:14:48','2026-12-20 04:14:48'),(4500,70,38,1,'2026-12-20 04:14:48','2026-12-20 04:14:48'),(4501,70,39,1,'2026-12-20 04:14:48','2026-12-20 04:14:48'),(4502,70,40,1,'2026-12-20 04:14:48','2026-12-20 04:14:48'),(4503,70,41,1,'2026-12-20 04:14:48','2026-12-20 04:14:48'),(4504,70,42,1,'2026-12-20 04:14:48','2026-12-20 04:14:48'),(4505,70,43,1,'2026-12-20 04:14:48','2026-12-20 04:14:48'),(4506,70,44,1,'2026-12-20 04:14:48','2026-12-20 04:14:48'),(4507,70,45,1,'2026-12-20 04:14:48','2026-12-20 04:14:48'),(4508,70,46,1,'2026-12-20 04:14:48','2026-12-20 04:14:48'),(4509,70,47,1,'2026-12-20 04:14:48','2026-12-20 04:14:48'),(4510,70,48,1,'2026-12-20 04:14:48','2026-12-20 04:14:48'),(4511,70,49,1,'2026-12-20 04:14:48','2026-12-20 04:14:48'),(4512,70,50,1,'2026-12-20 04:14:48','2026-12-20 04:14:48'),(4513,70,51,1,'2026-12-20 04:14:48','2026-12-20 04:14:48'),(4514,70,52,1,'2026-12-20 04:14:48','2026-12-20 04:14:48'),(4515,70,53,1,'2026-12-20 04:14:48','2026-12-20 04:14:48'),(4516,70,54,1,'2026-12-20 04:14:48','2026-12-20 04:14:48'),(4517,70,55,1,'2026-12-20 04:14:48','2026-12-20 04:14:48'),(4518,70,56,1,'2026-12-20 04:14:48','2026-12-20 04:14:48'),(4519,70,57,1,'2026-12-20 04:14:48','2026-12-20 04:14:48'),(4520,70,58,1,'2026-12-20 04:14:48','2026-12-20 04:14:48'),(4521,70,59,1,'2026-12-20 04:14:48','2026-12-20 04:14:48'),(4522,70,60,1,'2026-12-20 04:14:48','2026-12-20 04:14:48'),(4523,70,61,1,'2026-12-20 04:14:48','2026-12-20 04:14:48'),(4524,70,62,1,'2026-12-20 04:14:48','2026-12-20 04:14:48'),(4525,70,63,1,'2026-12-20 04:14:48','2026-12-20 04:14:48'),(4557,71,32,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4558,71,33,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4559,71,34,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4560,71,35,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4561,71,36,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4562,71,37,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4563,71,38,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4564,71,39,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4565,71,40,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4566,71,41,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4567,71,42,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4568,71,43,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4569,71,44,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4570,71,45,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4571,71,46,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4572,71,47,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4573,71,48,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4574,71,49,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4575,71,50,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4576,71,51,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4577,71,52,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4578,71,53,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4579,71,54,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4580,71,55,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4581,71,56,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4582,71,57,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4583,71,58,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4584,71,59,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4585,71,60,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4586,71,61,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4587,71,62,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4588,71,63,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4589,71,64,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4590,71,65,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4591,71,66,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4592,71,67,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4593,71,68,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4594,71,69,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4595,71,70,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4596,71,71,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4597,71,202,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4598,71,203,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4599,71,204,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4600,71,205,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4601,71,206,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4602,71,207,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4603,71,208,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4604,71,209,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4605,71,210,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4606,71,211,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4607,71,212,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4608,71,213,1,'2026-12-20 04:14:50','2026-12-20 04:14:50'),(4609,74,322,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4610,74,323,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4611,74,324,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4612,74,325,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4613,74,326,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4614,74,327,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4615,74,328,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4616,74,329,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4617,74,330,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4618,74,331,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4619,74,332,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4620,74,333,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4621,74,334,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4622,74,335,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4623,74,336,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4624,74,337,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4625,74,286,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4626,74,287,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4627,74,288,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4628,74,289,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4629,74,290,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4630,74,291,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4631,74,292,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4632,74,293,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4633,74,294,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4634,74,295,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4635,74,296,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4636,74,297,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4637,74,298,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4638,74,299,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4639,74,300,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4640,74,301,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4641,74,302,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4642,74,303,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4643,74,304,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4644,74,305,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4645,74,306,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4646,74,307,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4647,74,308,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4648,74,309,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4649,74,310,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4650,74,311,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4651,74,312,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4652,74,313,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4653,74,314,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4654,74,315,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4655,74,316,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4656,74,317,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4657,74,318,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4658,74,319,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4659,74,320,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4660,74,321,1,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(4672,75,322,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4673,75,323,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4674,75,324,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4675,75,325,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4676,75,326,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4677,75,327,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4678,75,328,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4679,75,329,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4680,75,330,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4681,75,331,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4682,75,332,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4683,75,333,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4684,75,334,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4685,75,335,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4686,75,336,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4687,75,337,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4688,75,286,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4689,75,287,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4690,75,288,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4691,75,289,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4692,75,290,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4693,75,291,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4694,75,292,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4695,75,293,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4696,75,294,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4697,75,295,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4698,75,296,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4699,75,297,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4700,75,298,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4701,75,299,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4702,75,300,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4703,75,301,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4704,75,302,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4705,75,303,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4706,75,304,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4707,75,305,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4708,75,306,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4709,75,307,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4710,75,308,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4711,75,309,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4712,75,310,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4713,75,311,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4714,75,312,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4715,75,313,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4716,75,314,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4717,75,315,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4718,75,316,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4719,75,317,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4720,75,318,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4721,75,319,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4722,75,320,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4723,75,321,1,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(4724,76,322,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4725,76,323,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4726,76,324,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4727,76,325,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4728,76,326,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4729,76,327,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4730,76,328,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4731,76,329,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4732,76,330,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4733,76,331,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4734,76,332,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4735,76,333,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4736,76,334,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4737,76,335,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4738,76,336,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4739,76,337,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4740,76,286,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4741,76,287,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4742,76,288,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4743,76,289,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4744,76,290,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4745,76,291,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4746,76,292,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4747,76,293,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4748,76,294,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4749,76,295,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4750,76,296,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4751,76,297,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4752,76,298,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4753,76,299,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4754,76,300,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4755,76,301,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4756,76,302,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4757,76,303,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4758,76,304,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4759,76,305,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4760,76,306,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4761,76,307,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4762,76,308,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4763,76,309,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4764,76,310,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4765,76,311,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4766,76,312,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4767,76,313,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4768,76,314,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4769,76,315,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4770,76,316,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4771,76,317,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4772,76,318,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4773,76,319,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4774,76,320,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4775,76,321,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4787,77,322,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4788,77,323,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4789,77,324,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4790,77,325,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4791,77,326,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4792,77,327,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4793,77,328,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4794,77,329,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4795,77,330,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4796,77,331,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4797,77,332,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4798,77,333,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4799,77,334,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4800,77,335,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4801,77,336,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4802,77,337,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4803,77,286,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4804,77,287,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4805,77,288,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4806,77,289,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4807,77,290,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4808,77,291,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4809,77,292,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4810,77,293,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4811,77,294,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4812,77,295,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4813,77,296,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4814,77,297,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4815,77,298,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4816,77,299,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4817,77,300,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4818,77,301,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4819,77,302,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4820,77,303,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4821,77,304,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4822,77,305,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4823,77,306,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4824,77,307,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4825,77,308,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4826,77,309,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4827,77,310,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4828,77,311,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4829,77,312,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4830,77,313,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4831,77,314,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4832,77,315,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4833,77,316,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4834,77,317,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4835,77,318,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4836,77,319,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4837,77,320,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4838,77,321,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4850,78,322,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4851,78,323,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4852,78,324,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4853,78,325,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4854,78,326,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4855,78,327,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4856,78,328,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4857,78,329,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4858,78,330,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4859,78,331,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4860,78,332,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4861,78,333,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4862,78,334,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4863,78,335,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4864,78,336,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4865,78,337,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4866,78,286,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4867,78,287,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4868,78,288,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4869,78,289,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4870,78,290,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4871,78,291,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4872,78,292,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4873,78,293,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4874,78,294,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4875,78,295,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4876,78,296,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4877,78,297,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4878,78,298,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4879,78,299,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4880,78,300,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4881,78,301,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4882,78,302,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4883,78,303,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4884,78,304,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4885,78,305,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4886,78,306,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4887,78,307,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4888,78,308,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4889,78,309,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4890,78,310,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4891,78,311,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4892,78,312,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4893,78,313,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4894,78,314,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4895,78,315,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4896,78,316,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4897,78,317,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4898,78,318,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4899,78,319,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4900,78,320,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4901,78,321,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4913,79,322,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4914,79,323,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4915,79,324,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4916,79,325,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4917,79,326,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4918,79,327,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4919,79,328,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4920,79,329,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4921,79,330,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4922,79,331,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4923,79,332,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4924,79,333,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4925,79,334,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4926,79,335,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4927,79,336,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4928,79,337,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4929,79,286,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4930,79,287,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4931,79,288,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4932,79,289,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4933,79,290,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4934,79,291,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4935,79,292,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4936,79,293,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4937,79,294,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4938,79,295,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4939,79,296,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4940,79,297,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4941,79,298,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4942,79,299,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4943,79,300,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4944,79,301,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4945,79,302,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4946,79,303,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4947,79,304,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4948,79,305,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4949,79,306,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4950,79,307,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4951,79,308,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4952,79,309,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4953,79,310,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4954,79,311,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4955,79,312,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4956,79,313,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4957,79,314,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4958,79,315,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4959,79,316,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4960,79,317,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4961,79,318,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4962,79,319,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4963,79,320,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4964,79,321,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4976,80,322,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4977,80,323,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4978,80,324,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4979,80,325,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4980,80,326,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4981,80,327,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4982,80,328,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4983,80,329,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4984,80,330,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4985,80,331,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4986,80,332,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4987,80,333,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4988,80,334,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4989,80,335,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4990,80,336,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4991,80,337,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4992,80,286,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4993,80,287,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4994,80,288,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4995,80,289,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4996,80,290,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4997,80,291,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4998,80,292,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(4999,80,293,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5000,80,294,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5001,80,295,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5002,80,296,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5003,80,297,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5004,80,298,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5005,80,299,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5006,80,300,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5007,80,301,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5008,80,302,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5009,80,303,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5010,80,304,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5011,80,305,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5012,80,306,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5013,80,307,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5014,80,308,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5015,80,309,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5016,80,310,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5017,80,311,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5018,80,312,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5019,80,313,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5020,80,314,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5021,80,315,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5022,80,316,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5023,80,317,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5024,80,318,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5025,80,319,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5026,80,320,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5027,80,321,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5039,81,322,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5040,81,323,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5041,81,324,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5042,81,325,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5043,81,326,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5044,81,327,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5045,81,328,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5046,81,329,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5047,81,330,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5048,81,331,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5049,81,332,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5050,81,333,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5051,81,334,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5052,81,335,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5053,81,336,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5054,81,337,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5055,81,286,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5056,81,287,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5057,81,288,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5058,81,289,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5059,81,290,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5060,81,291,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5061,81,292,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5062,81,293,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5063,81,294,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5064,81,295,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5065,81,296,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5066,81,297,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5067,81,298,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5068,81,299,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5069,81,300,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5070,81,301,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5071,81,302,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5072,81,303,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5073,81,304,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5074,81,305,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5075,81,306,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5076,81,307,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5077,81,308,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5078,81,309,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5079,81,310,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5080,81,311,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5081,81,312,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5082,81,313,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5083,81,314,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5084,81,315,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5085,81,316,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5086,81,317,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5087,81,318,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5088,81,319,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5089,81,320,1,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(5090,81,321,1,'2026-12-26 02:54:09','2026-12-26 02:54:09');
/*!40000 ALTER TABLE `trip_seat_inventory` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `trip_segment_prices`
--

DROP TABLE IF EXISTS `trip_segment_prices`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `trip_segment_prices` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `trip_id` bigint(20) unsigned NOT NULL,
  `route_segment_id` bigint(20) unsigned NOT NULL,
  `currency_id` bigint(20) unsigned NOT NULL,
  `company_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `amount` decimal(14,2) NOT NULL,
  `source_price_id` bigint(20) unsigned DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_trip_segment_price` (`trip_id`,`route_segment_id`,`currency_id`),
  KEY `fk_trip_segment_prices_segment` (`route_segment_id`),
  KEY `fk_trip_segment_prices_currency` (`currency_id`),
  KEY `fk_trip_segment_prices_source` (`source_price_id`),
  CONSTRAINT `fk_trip_segment_prices_currency` FOREIGN KEY (`currency_id`) REFERENCES `currencies` (`id`),
  CONSTRAINT `fk_trip_segment_prices_segment` FOREIGN KEY (`route_segment_id`) REFERENCES `route_segments` (`id`),
  CONSTRAINT `fk_trip_segment_prices_source` FOREIGN KEY (`source_price_id`) REFERENCES `segment_prices` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_trip_segment_prices_trip` FOREIGN KEY (`trip_id`) REFERENCES `trips` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=160 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `trip_segment_prices`
--

LOCK TABLES `trip_segment_prices` WRITE;
/*!40000 ALTER TABLE `trip_segment_prices` DISABLE KEYS */;
INSERT INTO `trip_segment_prices` VALUES (116,57,2,1,40000.00,50000.00,2,'2026-12-13 05:12:36'),(117,57,3,1,40000.00,45000.00,3,'2026-12-13 05:12:36'),(119,58,2,1,40000.00,50000.00,2,'2026-12-13 05:12:52'),(120,58,3,1,40000.00,45000.00,3,'2026-12-13 05:12:52'),(121,59,2,1,40000.00,60000.00,2,'2026-12-14 01:45:43'),(122,59,3,1,40000.00,45000.00,3,'2026-12-14 01:45:43'),(124,60,2,1,40000.00,60000.00,2,'2026-12-14 02:37:39'),(125,60,3,1,40000.00,45000.00,3,'2026-12-14 02:37:39'),(127,61,2,1,40000.00,50000.00,2,'2026-12-14 03:32:43'),(128,61,3,1,40000.00,45000.00,3,'2026-12-14 03:32:43'),(130,62,2,1,40000.00,60000.00,2,'2026-12-14 03:50:10'),(131,62,3,1,40000.00,45000.00,3,'2026-12-14 03:50:10'),(132,63,4,3,150.00,250.00,4,'2026-12-16 00:11:08'),(133,64,4,3,150.00,250.00,4,'2026-12-16 00:11:09'),(134,65,2,1,40000.00,50000.00,2,'2026-12-17 00:34:38'),(135,65,3,1,40000.00,45000.00,3,'2026-12-17 00:34:38'),(139,68,2,1,40000.00,50000.00,2,'2026-12-18 23:07:56'),(140,68,3,1,40000.00,45000.00,3,'2026-12-18 23:07:56'),(142,69,2,1,40000.00,50000.00,2,'2026-12-18 23:07:56'),(143,69,3,1,40000.00,45000.00,3,'2026-12-18 23:07:56'),(145,70,2,1,40000.00,50000.00,2,'2026-12-18 23:07:56'),(146,70,3,1,40000.00,45000.00,3,'2026-12-18 23:07:56'),(147,71,2,1,40000.00,50000.00,2,'2026-12-20 02:38:32'),(148,71,3,1,40000.00,45000.00,3,'2026-12-20 02:38:32'),(150,72,6,1,60000.00,70000.00,6,'2026-12-20 03:05:05'),(151,73,6,1,60000.00,70000.00,6,'2026-12-20 03:09:12'),(152,74,6,1,60000.00,70000.00,6,'2026-12-21 22:52:45'),(153,75,6,1,60000.00,70000.00,6,'2026-12-21 22:59:37'),(154,76,6,1,60000.00,70000.00,6,'2026-12-26 02:54:09'),(155,77,6,1,60000.00,70000.00,6,'2026-12-26 02:54:09'),(156,78,6,1,60000.00,70000.00,6,'2026-12-26 02:54:09'),(157,79,6,1,60000.00,70000.00,6,'2026-12-26 02:54:09'),(158,80,6,1,60000.00,70000.00,6,'2026-12-26 02:54:09'),(159,81,6,1,60000.00,70000.00,6,'2026-12-26 02:54:09');
/*!40000 ALTER TABLE `trip_segment_prices` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `trips`
--

DROP TABLE IF EXISTS `trips`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `trips` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` bigint(20) unsigned NOT NULL,
  `route_id` bigint(20) unsigned NOT NULL,
  `route_subroute_id` bigint(20) unsigned DEFAULT NULL,
  `bus_id` bigint(20) unsigned NOT NULL,
  `driver_id` bigint(20) unsigned DEFAULT NULL,
  `trip_number` varchar(64) NOT NULL,
  `trip_type` varchar(30) NOT NULL DEFAULT 'local',
  `bus_type` varchar(100) DEFAULT NULL,
  `agent_commission_type` enum('percentage','fixed') DEFAULT NULL,
  `agent_commission_value` decimal(12,4) DEFAULT NULL,
  `seat_count` smallint(5) unsigned NOT NULL DEFAULT 0,
  `recurrence_group` varchar(64) DEFAULT NULL,
  `recurrence_index` smallint(5) unsigned DEFAULT NULL,
  `departure_at` datetime NOT NULL,
  `arrival_at` datetime NOT NULL,
  `booking_open_at` datetime DEFAULT NULL,
  `booking_close_at` datetime DEFAULT NULL,
  `status` enum('scheduled','open','boarding','completed','cancelled','expired') NOT NULL DEFAULT 'scheduled',
  `created_by` bigint(20) unsigned DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_trips_company_number_date` (`company_id`,`trip_number`,`departure_at`),
  KEY `idx_trips_search` (`company_id`,`route_id`,`status`,`departure_at`),
  KEY `idx_trips_route_subroute` (`route_subroute_id`),
  KEY `idx_trips_recurrence_group` (`recurrence_group`,`departure_at`),
  KEY `fk_trips_route` (`route_id`),
  KEY `fk_trips_bus` (`bus_id`),
  KEY `fk_trips_creator` (`created_by`),
  KEY `idx_trips_driver` (`driver_id`,`departure_at`),
  CONSTRAINT `fk_trips_bus` FOREIGN KEY (`bus_id`) REFERENCES `buses` (`id`),
  CONSTRAINT `fk_trips_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_trips_creator` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_trips_route` FOREIGN KEY (`route_id`) REFERENCES `routes` (`id`),
  CONSTRAINT `fk_trips_subroute` FOREIGN KEY (`route_subroute_id`) REFERENCES `route_subroutes` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=82 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `trips`
--

LOCK TABLES `trips` WRITE;
/*!40000 ALTER TABLE `trips` DISABLE KEYS */;
INSERT INTO `trips` VALUES (1,1,1,1,1,NULL,'NO-1001','local',NULL,'percentage',NULL,0,NULL,NULL,'2026-08-27 08:00:00','2026-08-27 16:00:00','2026-08-26 19:36:29','2026-08-27 07:30:00','open',NULL,'2026-08-26 19:36:29','2026-12-20 04:11:08'),(3,2,7,2,2,NULL,'TR-000002','international','VIP',NULL,NULL,40,'RG-5A24659939F9',2,'2026-08-27 22:14:00','2026-08-28 21:44:00','2026-08-26 22:04:31','2026-08-27 21:44:00','expired',1,'2026-08-26 22:04:31','2026-08-27 15:00:42'),(7,2,7,2,2,NULL,'TR-000003','international','VIP','percentage',10.0000,40,'RG-CA1AB2652DAD',1,'2026-08-29 22:14:00','2026-08-30 21:44:00','2026-08-27 15:01:49','2026-08-29 21:44:00','open',1,'2026-08-27 15:01:49','2026-08-27 15:01:49'),(9,2,7,2,2,NULL,'TR-000005','local','VIP','percentage',NULL,40,'RG-CA1AB2652DAD',3,'2026-08-31 22:14:00','2026-09-01 21:44:00','2026-08-27 15:01:49','2026-08-31 21:44:00','open',1,'2026-08-27 15:01:49','2026-12-20 04:04:34'),(10,2,7,2,2,NULL,'TR-000006','local','normal','fixed',4999.9500,40,'RG-CD2770C7ABC3',1,'2026-09-05 22:14:00','2026-09-06 21:44:00','2026-09-05 05:30:41','2026-09-05 21:44:00','open',1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(11,2,7,2,2,NULL,'TR-000007','local','normal','fixed',4999.9500,40,'RG-CD2770C7ABC3',2,'2026-09-06 22:14:00','2026-09-07 21:44:00','2026-09-05 05:30:41','2026-09-06 21:44:00','open',1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(14,2,7,2,2,NULL,'TR-000010','local','normal','fixed',4999.9500,40,'RG-CD2770C7ABC3',5,'2026-09-09 22:14:00','2026-09-10 21:44:00','2026-09-05 05:30:41','2026-09-09 21:44:00','open',1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(15,2,7,2,2,NULL,'TR-000011','local','normal','fixed',4999.9500,40,'RG-CD2770C7ABC3',6,'2026-09-10 22:14:00','2026-09-11 21:44:00','2026-09-05 05:30:41','2026-09-10 21:44:00','open',1,'2026-09-05 05:30:41','2026-09-05 05:30:41'),(18,4,9,5,4,NULL,'TR-000014','local','normal','fixed',5000.0000,40,'RG-14DA1DC21250',1,'2026-09-06 10:09:00','2026-09-07 09:39:00','2026-09-06 07:41:21','2026-09-06 09:39:00','open',1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(21,4,9,5,4,NULL,'TR-000017','local','normal','fixed',5000.0000,40,'RG-14DA1DC21250',4,'2026-09-09 10:09:00','2026-09-10 09:39:00','2026-09-06 07:41:21','2026-09-09 09:39:00','open',1,'2026-09-06 07:41:21','2026-09-06 07:41:21'),(23,2,7,2,2,NULL,'TR-20261202-007-002','international','VIP','percentage',NULL,40,NULL,NULL,'2026-12-02 22:14:00','2026-12-03 21:44:00','2026-12-02 00:05:51','2026-12-02 21:44:00','open',1,'2026-12-02 00:05:51','2026-12-02 00:05:51'),(24,2,7,2,2,NULL,'TR-000019','international','VIP','percentage',NULL,40,'RG-642CD306F764',1,'2026-12-03 22:14:00','2026-12-04 21:44:00','2026-12-03 17:06:47','2026-12-03 21:44:00','open',1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(25,2,7,2,2,NULL,'TR-000020','international','VIP','percentage',NULL,40,'RG-642CD306F764',2,'2026-12-05 22:14:00','2026-12-06 21:44:00','2026-12-03 17:06:47','2026-12-05 21:44:00','open',1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(27,2,7,2,2,NULL,'TR-000022','international','VIP','percentage',NULL,40,'RG-642CD306F764',4,'2026-12-07 22:14:00','2026-12-08 21:44:00','2026-12-03 17:06:47','2026-12-07 21:44:00','open',1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(28,2,7,2,2,NULL,'TR-000023','international','VIP','percentage',NULL,40,'RG-642CD306F764',5,'2026-12-08 22:14:00','2026-12-09 21:44:00','2026-12-03 17:06:47','2026-12-08 21:44:00','open',1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(30,2,7,2,2,NULL,'TR-000025','international','VIP','percentage',NULL,40,'RG-642CD306F764',7,'2026-12-10 22:14:00','2026-12-11 21:44:00','2026-12-03 17:06:47','2026-12-10 21:44:00','open',1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(31,2,7,2,2,NULL,'TR-000026','international','VIP','percentage',NULL,40,'RG-642CD306F764',8,'2026-12-12 22:14:00','2026-12-13 21:44:00','2026-12-03 17:06:47','2026-12-12 21:44:00','open',1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(33,2,7,2,2,NULL,'TR-000028','international','VIP','percentage',NULL,40,'RG-642CD306F764',10,'2026-12-14 22:14:00','2026-12-15 21:44:00','2026-12-03 17:06:47','2026-12-14 21:44:00','open',1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(36,2,7,2,2,NULL,'TR-000031','international','VIP','percentage',NULL,40,'RG-642CD306F764',13,'2026-12-17 22:14:00','2026-12-18 21:44:00','2026-12-03 17:06:47','2026-12-17 21:44:00','open',1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(37,2,7,2,2,NULL,'TR-000032','international','VIP','percentage',NULL,40,'RG-642CD306F764',14,'2026-12-19 22:14:00','2026-12-20 21:44:00','2026-12-03 17:06:47','2026-12-19 21:44:00','open',1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(38,2,7,2,2,NULL,'TR-000033','international','VIP','percentage',NULL,40,'RG-642CD306F764',15,'2026-12-20 22:14:00','2026-12-21 21:44:00','2026-12-03 17:06:47','2026-12-20 21:44:00','open',1,'2026-12-03 17:06:47','2026-12-03 17:06:47'),(43,4,9,5,4,NULL,'TR-20261212-009-005','international','VIP','percentage',NULL,32,NULL,NULL,'2026-12-12 10:09:00','2026-12-13 09:39:00','2026-12-11 19:18:55','2026-12-12 09:39:00','open',1,'2026-12-11 19:18:55','2026-12-11 19:18:55'),(52,4,9,5,4,NULL,'TR-20261212-009-005-2','local','normal','percentage',NULL,52,NULL,NULL,'2026-12-12 10:09:00','2026-12-13 09:39:00','2026-12-11 20:20:11','2026-12-12 09:39:00','open',29,'2026-12-11 20:20:11','2026-12-11 20:20:11'),(53,4,9,5,4,NULL,'TR-20261212-009-005-3','local','VIP','percentage',NULL,32,NULL,NULL,'2026-12-12 10:09:00','2026-12-13 09:39:00','2026-12-11 20:20:41','2026-12-12 09:39:00','open',29,'2026-12-11 20:20:41','2026-12-11 20:20:41'),(54,2,7,2,2,NULL,'TR-20261213-007-002','international','normal','percentage',NULL,52,NULL,NULL,'2026-12-13 22:14:00','2026-12-14 21:44:00','2026-12-13 01:52:38','2026-12-13 21:44:00','open',1,'2026-12-13 01:52:38','2026-12-13 01:52:38'),(55,2,7,2,2,NULL,'TR-20261213-007-002-2','international','normal','percentage',NULL,52,NULL,NULL,'2026-12-13 22:14:00','2026-12-14 21:44:00','2026-12-13 01:52:44','2026-12-13 21:44:00','open',1,'2026-12-13 01:52:44','2026-12-13 01:52:44'),(57,2,7,2,2,NULL,'TR-20261213-007-002-3','international','normal','percentage',NULL,52,NULL,NULL,'2026-12-13 22:14:00','2026-12-14 21:44:00','2026-12-13 05:12:36','2026-12-13 21:44:00','open',1,'2026-12-13 05:12:36','2026-12-13 05:12:36'),(58,2,7,2,2,NULL,'TR-20261213-007-002-4','local','VIP','percentage',NULL,32,NULL,NULL,'2026-12-13 22:14:00','2026-12-14 21:44:00','2026-12-13 05:12:52','2026-12-13 21:44:00','open',1,'2026-12-13 05:12:52','2026-12-13 05:12:52'),(59,2,7,2,2,NULL,'TR-20261214-007-002','international','normal','percentage',NULL,52,NULL,NULL,'2026-12-14 22:14:00','2026-12-15 21:44:00','2026-12-14 01:45:43','2026-12-14 21:44:00','open',1,'2026-12-14 01:45:43','2026-12-14 01:45:43'),(60,2,7,2,2,NULL,'TR-20261214-007-002-2','local','VIP','percentage',NULL,32,NULL,NULL,'2026-12-14 22:14:00','2026-12-15 21:44:00','2026-12-14 02:37:39','2026-12-14 21:44:00','open',1,'2026-12-14 02:37:39','2026-12-14 02:37:39'),(61,2,7,2,2,NULL,'TR-20261215-007-002','local','normal','percentage',NULL,52,NULL,NULL,'2026-12-15 22:14:00','2026-12-16 21:44:00','2026-12-14 03:32:43','2026-12-15 21:44:00','open',1,'2026-12-14 03:32:43','2026-12-14 03:32:43'),(62,2,7,2,2,NULL,'TR-20261216-007-002','international','VIP','percentage',NULL,32,NULL,NULL,'2026-12-16 22:14:00','2026-12-17 21:44:00','2026-12-14 03:50:10','2026-12-16 21:44:00','open',1,'2026-12-14 03:50:10','2026-12-20 04:11:06'),(63,4,9,5,4,NULL,'TR-20261216-009-005','international','normal','percentage',NULL,52,NULL,NULL,'2026-12-16 10:09:00','2026-12-17 09:39:00','2026-12-16 00:11:08','2026-12-16 09:39:00','open',1,'2026-12-16 00:11:08','2026-12-16 00:11:08'),(64,4,9,5,4,NULL,'TR-20261216-009-005-2','international','normal','percentage',NULL,52,NULL,NULL,'2026-12-16 10:09:00','2026-12-17 09:39:00','2026-12-16 00:11:09','2026-12-16 09:39:00','open',1,'2026-12-16 00:11:09','2026-12-16 00:11:09'),(65,2,7,2,2,NULL,'TR-20261217-007-002','international','normal','percentage',NULL,52,NULL,NULL,'2026-12-17 22:14:00','2026-12-18 21:44:00','2026-12-17 00:34:38','2026-12-17 21:44:00','open',1,'2026-12-17 00:34:38','2026-12-17 00:34:38'),(68,2,7,2,2,NULL,'TR-000034','international','VIP','percentage',NULL,32,'RG-01327CD7E9CA',1,'2026-12-19 22:14:00','2026-12-20 21:44:00','2026-12-18 23:07:55','2026-12-19 21:44:00','open',1,'2026-12-18 23:07:55','2026-12-18 23:07:55'),(69,2,7,2,2,NULL,'TR-000035','international','VIP','percentage',NULL,32,'RG-01327CD7E9CA',2,'2026-12-20 22:14:00','2026-12-21 21:44:00','2026-12-18 23:07:56','2026-12-20 21:44:00','open',1,'2026-12-18 23:07:56','2026-12-18 23:07:56'),(70,2,7,2,2,NULL,'TR-000036','local','VIP','percentage',NULL,32,'RG-01327CD7E9CA',3,'2026-12-21 22:14:00','2026-12-22 21:44:00','2026-12-18 23:07:56','2026-12-21 21:44:00','open',1,'2026-12-18 23:07:56','2026-12-20 04:14:48'),(71,2,7,2,2,NULL,'TR-20261220-007-002','local','normal','percentage',NULL,52,NULL,NULL,'2026-12-20 22:14:00','2026-12-21 21:44:00','2026-12-20 02:38:32','2026-12-20 21:44:00','open',1,'2026-12-20 02:38:32','2026-12-20 04:14:50'),(72,2,17,6,2,NULL,'TR-20261220-017-006','international','normal','fixed',5000.0000,52,NULL,NULL,'2026-12-20 15:30:00','2026-12-21 15:00:00','2026-12-20 03:05:05','2026-12-20 15:00:00','open',1,'2026-12-20 03:05:05','2026-12-20 03:05:05'),(73,2,17,6,2,NULL,'TR-20261221-017-006','local','VIP','percentage',NULL,32,NULL,NULL,'2026-12-21 15:30:00','2026-12-22 15:00:00','2026-12-20 03:09:12','2026-12-21 15:00:00','open',1,'2026-12-20 03:09:12','2026-12-20 03:46:20'),(74,2,17,6,6,NULL,'TR-20261221-017-006-2','international','VIP',NULL,NULL,52,NULL,NULL,'2026-12-21 15:30:00','2026-12-22 15:00:00','2026-12-21 22:52:45','2026-12-21 15:00:00','open',54,'2026-12-21 22:52:45','2026-12-21 22:52:45'),(75,2,17,6,6,NULL,'TR-20261222-017-006','local','VIP',NULL,NULL,52,NULL,NULL,'2026-12-22 15:30:00','2026-12-23 15:00:00','2026-12-21 22:59:37','2026-12-22 15:00:00','open',54,'2026-12-21 22:59:37','2026-12-21 22:59:37'),(76,2,17,6,6,NULL,'TR-000037','international','VIP',NULL,NULL,52,'RG-4E56E8F3C977',1,'2026-12-26 15:30:00','2026-12-27 15:00:00','2026-12-26 02:54:09','2026-12-26 15:00:00','open',54,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(77,2,17,6,6,NULL,'TR-000038','international','VIP',NULL,NULL,52,'RG-4E56E8F3C977',2,'2026-12-27 15:30:00','2026-12-28 15:00:00','2026-12-26 02:54:09','2026-12-27 15:00:00','open',54,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(78,2,17,6,6,NULL,'TR-000039','international','VIP',NULL,NULL,52,'RG-4E56E8F3C977',3,'2026-12-28 15:30:00','2026-12-29 15:00:00','2026-12-26 02:54:09','2026-12-28 15:00:00','open',54,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(79,2,17,6,6,NULL,'TR-000040','international','VIP',NULL,NULL,52,'RG-4E56E8F3C977',4,'2026-12-29 15:30:00','2026-12-30 15:00:00','2026-12-26 02:54:09','2026-12-29 15:00:00','open',54,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(80,2,17,6,6,NULL,'TR-000041','international','VIP',NULL,NULL,52,'RG-4E56E8F3C977',5,'2026-12-30 15:30:00','2026-12-31 15:00:00','2026-12-26 02:54:09','2026-12-30 15:00:00','open',54,'2026-12-26 02:54:09','2026-12-26 02:54:09'),(81,2,17,6,6,NULL,'TR-000042','international','VIP',NULL,NULL,52,'RG-4E56E8F3C977',6,'2026-12-31 15:30:00','2027-01-01 15:00:00','2026-12-26 02:54:09','2026-12-31 15:00:00','open',54,'2026-12-26 02:54:09','2026-12-26 02:54:09');
/*!40000 ALTER TABLE `trips` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `user_devices`
--

DROP TABLE IF EXISTS `user_devices`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `user_devices` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `user_id` bigint(20) unsigned NOT NULL,
  `device_identifier` char(64) NOT NULL,
  `device_name` varchar(120) DEFAULT NULL,
  `device_type` varchar(50) DEFAULT NULL,
  `platform` varchar(40) DEFAULT NULL,
  `operating_system` varchar(100) DEFAULT NULL,
  `browser` varchar(100) DEFAULT NULL,
  `last_user_agent` varchar(500) DEFAULT NULL,
  `last_ip_address` varchar(45) DEFAULT NULL,
  `last_seen_at` datetime NOT NULL DEFAULT current_timestamp(),
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `blocked` tinyint(1) NOT NULL DEFAULT 0,
  `revoked_at` datetime DEFAULT NULL,
  `is_trusted` tinyint(1) NOT NULL DEFAULT 0,
  `trust_token_hash` char(64) DEFAULT NULL,
  `trust_expires_at` datetime DEFAULT NULL,
  `unlimited_trust` tinyint(1) NOT NULL DEFAULT 0,
  `last_otp_verified_at` datetime DEFAULT NULL,
  `trusted_at` datetime DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_user_device` (`user_id`,`device_identifier`),
  CONSTRAINT `fk_user_devices_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=173 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `user_devices`
--

LOCK TABLES `user_devices` WRITE;
/*!40000 ALTER TABLE `user_devices` DISABLE KEYS */;
INSERT INTO `user_devices` VALUES (1,1,'99bdf6dfc8ae39c46e30111ddd8609c1dbe97f0f35802d352e9b9431a43f5db4',NULL,'كمبيوتر',NULL,'Linux','Chrome 158.0.0.0',NULL,'100.101.139.47','2026-12-08 20:59:17','2026-12-08 20:59:17',0,NULL,0,NULL,NULL,0,NULL,NULL),(2,1,'c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406',NULL,'كمبيوتر',NULL,'Windows 10.0','Chrome 159.0.0.0',NULL,'::1','2026-12-29 01:01:37','2026-12-08 21:13:34',0,NULL,1,NULL,NULL,0,NULL,'2026-12-15 02:25:46'),(3,1,'177b20a70acdd4bf5a5c9382ff2d24874b6e20e87aabec2242537009bdd8a5ad',NULL,'كمبيوتر',NULL,'Windows 10.0','Chrome 158.0.0.0',NULL,'::1','2026-12-08 21:28:51','2026-12-08 21:28:51',0,NULL,0,NULL,NULL,0,NULL,NULL),(4,1,'f79a9b530f556fcd4c1bee8f3258bd1711e7ccc09e736c1812837d03b7941695',NULL,'كمبيوتر',NULL,'Windows 10.0','Chrome 159.0.0.0',NULL,'::1','2026-12-17 02:55:31','2026-12-08 21:29:27',0,NULL,1,NULL,NULL,0,NULL,'2026-12-17 02:55:31'),(5,1,'2f8df1450b8cac1ca2b673dddbf2c48222dce45d36be5f70da6b49e79b2f392d',NULL,'كمبيوتر',NULL,'Windows 10.0','Chrome 159.0.0.0',NULL,'::1','2026-12-19 01:28:40','2026-12-08 21:44:47',0,NULL,1,NULL,NULL,0,NULL,'2026-12-17 02:06:08'),(11,1,'2bb7c56573c95f28ce1f261a5f4ee1569c49baff29a78a71fb28c2c985db85cb',NULL,'كمبيوتر',NULL,'Windows 10.0','Chrome 159.0.0.0',NULL,'::1','2026-12-27 23:15:42','2026-12-10 19:19:52',0,NULL,1,NULL,NULL,0,NULL,'2026-12-16 00:08:54'),(13,1,'8687e4cd39742333313b403f0eb9e19c9d84bad4d118a4b318a25ff9a70733ca',NULL,'هاتف',NULL,'Android 10','Chrome 159.0.0.0',NULL,'100.101.139.47','2026-12-22 00:30:03','2026-12-10 21:36:57',0,NULL,1,NULL,NULL,0,NULL,'2026-12-17 02:30:41'),(16,26,'2bb7c56573c95f28ce1f261a5f4ee1569c49baff29a78a71fb28c2c985db85cb',NULL,'كمبيوتر',NULL,'Windows 10.0','Chrome 158.0.0.0',NULL,'::1','2026-12-14 01:55:31','2026-12-10 22:20:19',0,NULL,0,NULL,NULL,0,NULL,NULL),(18,27,'1a33e0ee052b1958fc82fa909858a18b734b6ebebe14b4e4dcc2913f3098e70c',NULL,'كمبيوتر',NULL,'Windows 10.0','Chrome 158.0.0.0',NULL,'::1','2026-12-10 23:04:10','2026-12-10 23:04:10',0,NULL,0,NULL,NULL,0,NULL,NULL),(22,26,'86370c9262e6856be4a00772caf71994f429d290fe4f39b1d27d2a96ea08798e',NULL,'كمبيوتر',NULL,'Windows 10.0','Chrome 158.0.0.0',NULL,'::1','2026-12-11 01:54:56','2026-12-11 00:43:45',0,NULL,0,NULL,NULL,0,NULL,NULL),(29,29,'2bb7c56573c95f28ce1f261a5f4ee1569c49baff29a78a71fb28c2c985db85cb',NULL,'كمبيوتر',NULL,'Windows 10.0','Chrome 158.0.0.0',NULL,'::1','2026-12-13 00:21:04','2026-12-11 20:16:14',0,NULL,0,NULL,NULL,0,NULL,NULL),(32,26,'df364f474ed75c958aadfd1fc6be4511197cba7a3e89986cd7f4db6e1d49c2ac',NULL,'كمبيوتر',NULL,'Windows 10.0','Chrome 159.0.0.0',NULL,'::1','2026-12-20 01:43:58','2026-12-13 00:02:00',0,NULL,0,NULL,NULL,0,NULL,NULL),(37,1,'903668e20689d1fbea69139bf0ef8c71c4bd347517fafab72a6609270ef5e024',NULL,'كمبيوتر',NULL,'غير معروف','غير معروف',NULL,'100.101.139.47','2026-12-13 02:03:16','2026-12-13 02:03:16',0,NULL,0,NULL,NULL,0,NULL,NULL),(43,1,'3ca34a5e5638dee3f244f584f192606c6b335c8f5489b1ec77b0035137c454e4',NULL,'هاتف',NULL,'Android 10','Chrome 158.0.0.0',NULL,'192.168.169.175','2026-12-13 05:24:45','2026-12-13 05:09:22',1,NULL,0,NULL,NULL,0,NULL,NULL),(47,26,'a65a5389052f33244594c13972cdc4f99940e9ee4b904c5537546d24737c2b33',NULL,'desktop',NULL,'Windows','Chrome',NULL,'127.0.0.1','2026-12-14 01:54:36','2026-12-14 01:54:36',0,NULL,0,NULL,NULL,0,NULL,NULL),(50,30,'e6b8b6b71f87114c61191e061d7fb38c179dd71e548699fb864c1165c051f390',NULL,'كمبيوتر',NULL,'غير معروف','غير معروف',NULL,'100.101.139.47','2026-12-14 02:39:05','2026-12-14 02:39:05',0,NULL,0,NULL,NULL,0,NULL,NULL),(56,31,'8c8938be13c0bdd7ec8e7a2bf775ded8ca6974d9aeef5a6cdb6a2559cdf99f93',NULL,'كمبيوتر',NULL,'غير معروف','غير معروف',NULL,'100.99.13.101','2026-12-14 11:34:03','2026-12-14 11:34:03',0,NULL,0,NULL,NULL,0,NULL,NULL),(61,33,'7e284d1052f3f0cc5b7ae2fad30468e81b56905b8b30f57ecb913c19094ca20e',NULL,'كمبيوتر',NULL,'غير معروف','غير معروف',NULL,'100.99.13.101','2026-12-14 23:09:03','2026-12-14 23:09:03',0,NULL,0,NULL,NULL,0,NULL,NULL),(62,1,'efc2ece9bec23864a6ddcb2cb62118c1712faebacae346d8aef837fcb1348920',NULL,'كمبيوتر',NULL,'غير معروف','غير معروف',NULL,'100.101.139.47','2026-12-15 00:03:03','2026-12-15 00:03:03',0,NULL,0,NULL,NULL,0,NULL,NULL),(124,52,'afdf62fe7f89de3dedd69fa86ee06700c500e14518f9d5271ff11bf50688283b',NULL,'كمبيوتر',NULL,'غير معروف','غير معروف',NULL,'100.101.139.47','2026-12-17 01:36:48','2026-12-17 01:36:48',0,NULL,0,NULL,NULL,0,NULL,NULL),(125,52,'81de276c-4896-4058-9965-0d48482f465e','INFINIX Infinix X6857','mobile','android','Android 16','Rihla-Android','okhttp/4.12.0','100.101.139.47','2026-12-17 01:36:51','2026-12-17 01:36:51',0,NULL,1,'3eab4b644d6be5b06788a56acf59c96372e0420080b04e6937675566932e45c6','2027-01-16 01:36:51',0,'2026-12-17 01:36:51','2026-12-17 01:36:51'),(138,53,'5e141bd247f40bce10aee0c40dc489810fd2715e3eb26ab9b2089ac74e217aeb',NULL,'كمبيوتر',NULL,'Windows 10.0','Chrome 159.0.0.0',NULL,'::1','2026-12-18 23:21:21','2026-12-18 23:21:21',0,NULL,0,NULL,NULL,0,NULL,NULL),(139,1,'5e141bd247f40bce10aee0c40dc489810fd2715e3eb26ab9b2089ac74e217aeb',NULL,'كمبيوتر',NULL,'Windows 10.0','Chrome 159.0.0.0',NULL,'::1','2026-12-18 23:57:38','2026-12-18 23:57:38',0,NULL,0,NULL,NULL,0,NULL,NULL),(143,54,'1a33e0ee052b1958fc82fa909858a18b734b6ebebe14b4e4dcc2913f3098e70c',NULL,'كمبيوتر',NULL,'Windows 10.0','Chrome 159.0.0.0',NULL,'::1','2026-12-29 00:05:36','2026-12-20 01:42:50',0,NULL,1,NULL,NULL,0,NULL,'2026-12-29 00:05:36'),(155,26,'ed89a91059aa9358e347694db83e454f711119e06d8c19bb1df34c0c3b168e88',NULL,'كمبيوتر',NULL,'Windows 10.0','Chrome 159.0.0.0',NULL,'::1','2026-12-26 02:58:21','2026-12-26 02:58:21',0,NULL,0,NULL,NULL,0,NULL,NULL),(156,56,'4a1f6b28c927a563240840e66f975f5976830b80e238a6cc14a22d308d270451',NULL,'كمبيوتر',NULL,'Windows 10.0','Chrome 159.0.0.0',NULL,'::1','2026-12-26 03:08:14','2026-12-26 03:03:45',0,NULL,0,NULL,NULL,0,NULL,NULL),(162,1,'1a33e0ee052b1958fc82fa909858a18b734b6ebebe14b4e4dcc2913f3098e70c',NULL,'كمبيوتر',NULL,'Windows 10.0','Chrome 159.0.0.0',NULL,'::1','2026-12-27 23:35:02','2026-12-27 23:35:02',0,NULL,0,NULL,NULL,0,NULL,NULL),(163,1,'07e22c0ba5b4c8f8bbf52eb62ec2e2b987308ddf91aed32d7e4779796f980935',NULL,'كمبيوتر',NULL,'Windows 10.0','Chrome 159.0.0.0',NULL,'::1','2026-12-27 23:44:07','2026-12-27 23:44:07',0,NULL,0,NULL,NULL,0,NULL,NULL),(164,54,'2bb7c56573c95f28ce1f261a5f4ee1569c49baff29a78a71fb28c2c985db85cb',NULL,'كمبيوتر',NULL,'Windows 10.0','Chrome 159.0.0.0',NULL,'::1','2026-12-27 23:48:56','2026-12-27 23:48:56',0,NULL,0,NULL,NULL,0,NULL,NULL),(170,64,'1a33e0ee052b1958fc82fa909858a18b734b6ebebe14b4e4dcc2913f3098e70c',NULL,'كمبيوتر',NULL,'Windows 10.0','Chrome 159.0.0.0',NULL,'::1','2026-12-29 01:48:39','2026-12-29 01:28:52',0,NULL,1,NULL,NULL,0,NULL,'2026-12-29 01:48:39');
/*!40000 ALTER TABLE `user_devices` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `user_identities`
--

DROP TABLE IF EXISTS `user_identities`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `user_identities` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `user_id` bigint(20) unsigned NOT NULL,
  `provider` varchar(40) NOT NULL DEFAULT 'google',
  `provider_sub` varchar(190) NOT NULL,
  `email` varchar(190) DEFAULT NULL,
  `email_verified` tinyint(1) NOT NULL DEFAULT 0,
  `display_name` varchar(190) DEFAULT NULL,
  `picture_url` varchar(500) DEFAULT NULL,
  `locale` varchar(20) DEFAULT NULL,
  `linked_via` varchar(20) DEFAULT NULL,
  `last_login_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uniq_provider_sub` (`provider`,`provider_sub`),
  UNIQUE KEY `uniq_user_provider` (`user_id`,`provider`),
  KEY `idx_identities_email` (`email`),
  CONSTRAINT `fk_user_identities_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=5 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `user_identities`
--

LOCK TABLES `user_identities` WRITE;
/*!40000 ALTER TABLE `user_identities` DISABLE KEYS */;
/*!40000 ALTER TABLE `user_identities` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `user_language_preferences`
--

DROP TABLE IF EXISTS `user_language_preferences`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `user_language_preferences` (
  `user_id` bigint(20) unsigned NOT NULL,
  `language_id` smallint(5) unsigned NOT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`user_id`),
  KEY `fk_user_language_language` (`language_id`),
  CONSTRAINT `fk_user_language_language` FOREIGN KEY (`language_id`) REFERENCES `languages` (`id`),
  CONSTRAINT `fk_user_language_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `user_language_preferences`
--

LOCK TABLES `user_language_preferences` WRITE;
/*!40000 ALTER TABLE `user_language_preferences` DISABLE KEYS */;
INSERT INTO `user_language_preferences` VALUES (1,1,'2026-12-08 19:38:04'),(26,1,'2026-12-26 02:58:14'),(54,1,'2026-12-20 01:42:46'),(56,1,'2026-12-26 03:00:37');
/*!40000 ALTER TABLE `user_language_preferences` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `user_roles`
--

DROP TABLE IF EXISTS `user_roles`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `user_roles` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `user_id` bigint(20) unsigned NOT NULL,
  `role_id` bigint(20) unsigned NOT NULL,
  `company_id` bigint(20) unsigned DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_user_roles_scope` (`user_id`,`role_id`,`company_id`),
  KEY `fk_user_roles_role` (`role_id`),
  KEY `fk_user_roles_company` (`company_id`),
  CONSTRAINT `fk_user_roles_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_user_roles_role` FOREIGN KEY (`role_id`) REFERENCES `roles` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_user_roles_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=76 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `user_roles`
--

LOCK TABLES `user_roles` WRITE;
/*!40000 ALTER TABLE `user_roles` DISABLE KEYS */;
INSERT INTO `user_roles` VALUES (1,1,3,NULL,'2026-08-26 19:52:00'),(5,5,1,NULL,'2026-08-26 22:25:28'),(7,9,1,NULL,'2026-08-26 22:15:48'),(9,11,1,NULL,'2026-08-26 23:10:33'),(10,12,2,1,'2026-08-27 00:13:35'),(11,13,1,NULL,'2026-08-27 18:28:21'),(12,14,1,NULL,'2026-09-06 07:42:34'),(24,26,2,2,'2026-12-10 22:19:56'),(25,27,1,NULL,'2026-12-10 23:04:10'),(27,29,3,NULL,'2026-12-11 20:15:53'),(28,30,1,NULL,'2026-12-14 02:39:05'),(29,31,1,NULL,'2026-12-14 11:34:02'),(31,33,1,NULL,'2026-12-14 23:09:03'),(50,52,1,NULL,'2026-12-17 01:36:48'),(51,53,1,NULL,'2026-12-18 23:21:21'),(52,54,4,2,'2026-12-20 01:42:46'),(54,56,2,2,'2026-12-26 03:00:37'),(56,58,3,NULL,'2026-12-29 00:42:28'),(57,59,4,2,'2026-12-29 00:42:28'),(58,60,2,2,'2026-12-29 00:42:28'),(62,64,1,NULL,'2026-12-29 01:28:52');
/*!40000 ALTER TABLE `user_roles` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `user_sessions`
--

DROP TABLE IF EXISTS `user_sessions`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `user_sessions` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `user_id` bigint(20) unsigned NOT NULL,
  `session_hash` char(64) NOT NULL,
  `device_identifier` char(64) DEFAULT NULL,
  `status` enum('active','expired','logged_out','revoked') NOT NULL DEFAULT 'active',
  `device_type` varchar(40) DEFAULT NULL,
  `operating_system` varchar(120) DEFAULT NULL,
  `browser` varchar(160) DEFAULT NULL,
  `ip_address` varchar(45) DEFAULT NULL,
  `location_label` varchar(180) DEFAULT NULL,
  `last_activity_at` datetime NOT NULL DEFAULT current_timestamp(),
  `expires_at` datetime NOT NULL,
  `ended_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_user_sessions_hash` (`session_hash`),
  KEY `idx_user_sessions_user_status` (`user_id`,`status`,`last_activity_at`),
  KEY `idx_user_sessions_expiry` (`status`,`expires_at`),
  CONSTRAINT `fk_user_sessions_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=169 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `user_sessions`
--

LOCK TABLES `user_sessions` WRITE;
/*!40000 ALTER TABLE `user_sessions` DISABLE KEYS */;
INSERT INTO `user_sessions` VALUES (1,1,'952ba770451d311de3bda1b4d10948ac1695a7831ea8091fd96c59dceda0c2a2',NULL,'revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-08 20:28:18','2027-01-07 18:39:18','2026-12-08 21:44:47','2026-12-08 18:39:18'),(3,1,'0fbb65376a4ff4beb3dcf0bf2c4b33303cf9abe30300bae2eb45eac071374bcc',NULL,'revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-08 20:17:43','2027-01-07 18:48:24','2026-12-08 21:29:27','2026-12-08 18:48:24'),(5,1,'312b5ea5492119f2b913289574cb6556c024aa9b85796ddada671bb0caa1e0f6','99bdf6dfc8ae39c46e30111ddd8609c1dbe97f0f35802d352e9b9431a43f5db4','revoked','كمبيوتر','Linux','Chrome 158.0.0.0','100.101.139.47',NULL,'2026-12-08 20:59:17','2027-01-07 20:59:17','2026-12-08 22:20:17','2026-12-08 20:59:17'),(6,1,'6cbf2a5a256ba48abf9fd81f220f3c7d10e866348aa7c62a09946c2d91b463a0','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-08 22:11:28','2027-01-07 21:13:34','2026-12-10 19:19:52','2026-12-08 21:13:34'),(7,1,'efc2b4fb455e0575227c625e6b8d40ae391e8836ac2838a103200fd7941b2850','177b20a70acdd4bf5a5c9382ff2d24874b6e20e87aabec2242537009bdd8a5ad','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-08 21:29:23','2027-01-07 21:28:50','2026-12-08 22:56:17','2026-12-08 21:28:51'),(8,1,'c21b470d440a3996b3ff4ff9c453c08ed5d0b8315a67945e413e98ceccefd270','f79a9b530f556fcd4c1bee8f3258bd1711e7ccc09e736c1812837d03b7941695','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','127.0.0.1',NULL,'2026-12-08 21:31:34','2027-01-07 21:29:27','2026-12-09 00:29:55','2026-12-08 21:29:27'),(9,1,'af385a42382acb52e5e08d8e71718fe796be700c0983a61b2b1ad28e25020340','2f8df1450b8cac1ca2b673dddbf2c48222dce45d36be5f70da6b49e79b2f392d','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-08 22:01:17','2027-01-07 21:44:47','2026-12-10 19:10:33','2026-12-08 21:44:47'),(10,1,'86c79bbe7b292deede1ce03dcc2591b1fc31db6ad73d22354a455a4150fe26de','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','logged_out','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-08 22:32:10','2027-01-07 22:20:17','2026-12-08 22:32:10','2026-12-08 22:20:17'),(11,1,'c49dbb8f45cb8e0b902e17fb93638099829828e92726163afbafba730cc0c8f5','2f8df1450b8cac1ca2b673dddbf2c48222dce45d36be5f70da6b49e79b2f392d','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-08 22:55:25','2027-01-07 22:40:21','2026-12-10 20:34:40','2026-12-08 22:40:21'),(12,1,'cdf14f54d2cfef30f2a99a0ddcba971378781dcb9cdfe5abe7298f88feaeaef6','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-08 23:44:11','2027-01-07 22:56:17','2026-12-10 21:36:57','2026-12-08 22:56:17'),(13,1,'9937a808ccf5e03c847e5c3abb56b350f25e3a092f5503cf00e8e281dc90a6f1','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-09 00:41:42','2027-01-08 00:29:55','2026-12-10 21:38:06','2026-12-09 00:29:55'),(14,1,'e0f94be6ec18db4595ac56072219a77a761ce7634c52ed9f876e3eb8968ccb5a','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-10 19:26:01','2027-01-09 19:10:33','2026-12-10 23:32:50','2026-12-10 19:10:33'),(15,1,'f60c463f5af278670d5624fe84268c9f4b026466bc0977a2b714ec7e0c87e1fd','2bb7c56573c95f28ce1f261a5f4ee1569c49baff29a78a71fb28c2c985db85cb','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-10 19:32:14','2027-01-09 19:19:52','2026-12-11 17:16:23','2026-12-10 19:19:52'),(16,1,'6e5b1d3f92d654be0d0552e5cd815d065194766f0ef9d85eb00bb1d8c71e5998','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','logged_out','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-10 23:25:07','2027-01-09 20:34:40','2026-12-10 23:25:07','2026-12-10 20:34:40'),(17,1,'4ebf575a333348a156f4f06a5c4451f3e760e3968128c18d6598fa02d08b5f50','8687e4cd39742333313b403f0eb9e19c9d84bad4d118a4b318a25ff9a70733ca','revoked','هاتف','Android 10','Chrome 158.0.0.0','100.101.139.47',NULL,'2026-12-10 21:48:40','2027-01-09 21:36:57','2026-12-11 18:39:57','2026-12-10 21:36:57'),(18,1,'c2916d9b8dd1967949fb5a44c1e1d46601307e8c8115cf287f460d0dd301b118','2bb7c56573c95f28ce1f261a5f4ee1569c49baff29a78a71fb28c2c985db85cb','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-10 22:20:20','2027-01-09 21:38:06','2026-12-12 23:57:11','2026-12-10 21:38:06'),(20,26,'def9beb9c860efc6375e1386d28fcb52924173f9cf55fd15da69263715bd6951','2bb7c56573c95f28ce1f261a5f4ee1569c49baff29a78a71fb28c2c985db85cb','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-10 23:22:59','2027-01-09 22:20:19','2026-12-13 00:41:22','2026-12-10 22:20:19'),(22,27,'b16d7b48cd5fb717ae00faa8e9f84938c52e5f65b0c455f32b956ea07d75d915','1a33e0ee052b1958fc82fa909858a18b734b6ebebe14b4e4dcc2913f3098e70c','active','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-10 23:08:00','2027-01-09 23:04:10',NULL,'2026-12-10 23:04:10'),(23,1,'ea762a00e0b43a45e79941113af67b0babbbeac9b0d3c02a696dae8ae18d09af','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-11 01:48:21','2027-01-09 23:32:50','2026-12-13 01:50:48','2026-12-10 23:32:50'),(24,1,'c53dfa4781cd20fb6fd4450ee7b0ef7dfa300ee6ad4fbb94a4f46d7e1bcb4466','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-10 23:32:50','2027-01-09 23:32:50','2026-12-13 01:49:53','2026-12-10 23:32:50'),(26,26,'c4055b87123915110bde4808ea5a9bc5ab59845787e1709951901545aa03588e','86370c9262e6856be4a00772caf71994f429d290fe4f39b1d27d2a96ea08798e','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-11 00:57:05','2027-01-10 00:43:45','2026-12-13 03:47:05','2026-12-11 00:43:45'),(28,26,'791f4b03182562adcd6413f7a4de9eb83c14bb8abd6d5552c5244b45598f0fc1','86370c9262e6856be4a00772caf71994f429d290fe4f39b1d27d2a96ea08798e','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-11 01:39:44','2027-01-10 01:33:44','2026-12-13 04:41:03','2026-12-11 01:33:44'),(30,26,'356cbe2741be4976bff71453538c45b3b717d3e78f93c9d2a918799761dfd276','86370c9262e6856be4a00772caf71994f429d290fe4f39b1d27d2a96ea08798e','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-11 01:55:18','2027-01-10 01:54:56','2026-12-13 04:41:03','2026-12-11 01:54:56'),(31,1,'3c85ed05e9e15615f96cafa158ca40b8f2915dbeffa90b8bade8cfb1db27b58a','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-11 17:52:29','2027-01-10 17:16:23','2026-12-13 02:03:16','2026-12-11 17:16:23'),(32,1,'bed1b6741f4758387760ad365eb627f0f4ed8e8a58a1a36e529522d4520294e4','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-11 20:27:16','2027-01-10 18:39:57','2026-12-13 02:45:50','2026-12-11 18:39:57'),(33,29,'106fc65aeb1ea95823feee6799dc588474ebff800abe05963d64f36b24fe0891','2bb7c56573c95f28ce1f261a5f4ee1569c49baff29a78a71fb28c2c985db85cb','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-11 20:28:39','2027-01-10 20:16:14','2026-12-16 03:03:03','2026-12-11 20:16:14'),(35,1,'427fd53d42efa19d4964f12482af8c4f22527b465ac22b3677bc0ec9dc50d8f3','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-13 01:05:18','2027-01-11 23:57:11','2026-12-13 03:44:54','2026-12-12 23:57:11'),(36,26,'81d12a9239552b0be11afbf468084be77c30a1ad49fff587a95da4269768327a','df364f474ed75c958aadfd1fc6be4511197cba7a3e89986cd7f4db6e1d49c2ac','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-13 02:21:38','2027-01-12 00:02:00','2026-12-13 08:55:24','2026-12-13 00:02:00'),(37,29,'044b5924ddc57a0a7ceda0fb3006fd7967fc05546b18d9bd539c8cfaa00fcc8f','2bb7c56573c95f28ce1f261a5f4ee1569c49baff29a78a71fb28c2c985db85cb','logged_out','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-13 00:41:07','2027-01-12 00:21:04','2026-12-13 00:41:07','2026-12-13 00:21:04'),(38,26,'7abcc55704a4a9d3283894943adb4141c39d80fff47868a0262411dc3bee5aa5','2bb7c56573c95f28ce1f261a5f4ee1569c49baff29a78a71fb28c2c985db85cb','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-13 02:16:46','2027-01-12 00:41:22','2026-12-13 05:53:51','2026-12-13 00:41:22'),(39,1,'3dccd926ff7e771ae3a0c371514d92566426be03f0969c1fda7b8f7affecb41a','8687e4cd39742333313b403f0eb9e19c9d84bad4d118a4b318a25ff9a70733ca','revoked','هاتف','Android 10','Chrome 158.0.0.0','100.101.139.47',NULL,'2026-12-13 01:56:16','2027-01-12 01:49:53','2026-12-13 05:09:22','2026-12-13 01:49:53'),(40,1,'a884abfe1235a70ff7c3bd285a666ec9968b422fc9ad63a1a33d4b0dd42f30f8','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-13 01:58:43','2027-01-12 01:50:48','2026-12-13 05:22:46','2026-12-13 01:50:48'),(41,1,'86abbbac4cba80ea819ca6e95697662a5d6df58eb54f876eb29945eec2592ac8','903668e20689d1fbea69139bf0ef8c71c4bd347517fafab72a6609270ef5e024','revoked','كمبيوتر','غير معروف','غير معروف','100.101.139.47',NULL,'2026-12-13 02:06:48','2027-01-12 02:03:16','2026-12-14 00:37:43','2026-12-13 02:03:16'),(42,1,'2f6e1b40b15c431842ba2dc84181217e35765da7243a3ece9f9902af0911f074','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-13 03:10:57','2027-01-12 02:45:50','2026-12-14 00:37:44','2026-12-13 02:45:50'),(43,1,'c6f9bc4482882cc0be799b067f5be6dc920047a957b29f83c55b131fa94c23dc','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-13 04:57:51','2027-01-12 03:44:54','2026-12-14 04:30:39','2026-12-13 03:44:54'),(44,26,'3fa035ac6aea5ea8c16d23d60a5ea712b954856ffccec472d0db48e8cc0cd79e','df364f474ed75c958aadfd1fc6be4511197cba7a3e89986cd7f4db6e1d49c2ac','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-13 04:18:15','2027-01-12 03:47:05','2026-12-14 00:39:28','2026-12-13 03:47:05'),(45,26,'9c36c97b1284e5ee252f226ceee09f6950defe9b1d0ea9ade579d640bd7dced2','df364f474ed75c958aadfd1fc6be4511197cba7a3e89986cd7f4db6e1d49c2ac','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-13 04:55:48','2027-01-12 04:41:03','2026-12-14 01:55:31','2026-12-13 04:41:03'),(46,26,'7a1dcd34133cbb2b272fd02785beedb5861c1ab84d1736cc3fc854b8e8ffc271','df364f474ed75c958aadfd1fc6be4511197cba7a3e89986cd7f4db6e1d49c2ac','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-13 04:41:04','2027-01-12 04:41:03','2026-12-14 01:55:31','2026-12-13 04:41:04'),(47,1,'c1fd864f1fa8445bdb77b4e178755415d4bd08068be23b2635e2d588c4ac5bd5','3ca34a5e5638dee3f244f584f192606c6b335c8f5489b1ec77b0035137c454e4','revoked','هاتف','Android 10','Chrome 158.0.0.0','192.168.169.175',NULL,'2026-12-13 05:23:02','2027-01-12 05:09:22','2026-12-13 05:23:21','2026-12-13 05:09:22'),(48,1,'87f7c89c0e2dc2037bc839ea29fbbb6ef18c99a4c724af4c8c28b9521b75532c','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-13 05:59:19','2027-01-12 05:22:46','2026-12-14 07:47:09','2026-12-13 05:22:46'),(49,1,'28189898a6c175fd2750089c6b2b1ae6858988fe2d0d44c4c3d862a375edca23','3ca34a5e5638dee3f244f584f192606c6b335c8f5489b1ec77b0035137c454e4','revoked','هاتف','Android 10','Chrome 158.0.0.0','192.168.169.175',NULL,'2026-12-13 05:25:23','2027-01-12 05:24:45','2026-12-13 05:25:24','2026-12-13 05:24:45'),(50,26,'6fe11a14fd4304ea05344aec9aaeb6197422a19e4c52708a07afc1cc4e9e12a2','df364f474ed75c958aadfd1fc6be4511197cba7a3e89986cd7f4db6e1d49c2ac','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-13 05:55:25','2027-01-12 05:53:51','2026-12-14 07:48:08','2026-12-13 05:53:51'),(51,1,'d1eb23174ad6fc15fa24ae1b26c4006ac9760b7d1e03b103691892fbd559a2e6','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-13 08:55:06','2027-01-12 08:51:58','2026-12-14 11:36:49','2026-12-13 08:51:58'),(52,26,'5b7947a8f198a03f273ec323c1c6fc451695ebce834335ee9703db5b27deb3b9','df364f474ed75c958aadfd1fc6be4511197cba7a3e89986cd7f4db6e1d49c2ac','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-13 08:57:25','2027-01-12 08:55:24','2026-12-20 01:43:58','2026-12-13 08:55:24'),(53,1,'0216769df85274170fae63c30f2bcb597d2cf9c2ec56c39c7f98ca65bfed0ca5','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','logged_out','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-14 01:57:07','2027-01-13 00:37:43','2026-12-14 01:57:07','2026-12-14 00:37:43'),(54,1,'9d2cfa65ce5e3ea80d12acbc304e74690aa2a1f75b57ed98d90bc24b2fdf76a2','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-14 00:37:44','2027-01-13 00:37:44','2026-12-14 12:00:42','2026-12-14 00:37:44'),(55,26,'5a6c115e265de130af3f8ce1cc02f9b1f68ed77bb0e1144f8cf2d78d7e62e728','df364f474ed75c958aadfd1fc6be4511197cba7a3e89986cd7f4db6e1d49c2ac','active','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-14 04:27:32','2027-01-13 00:39:28',NULL,'2026-12-14 00:39:28'),(56,26,'4134a8847ecdda74e983c247700aaf4c19ff3a8d8fb616710699cbacf19f731f','a65a5389052f33244594c13972cdc4f99940e9ee4b904c5537546d24737c2b33','revoked','desktop','Windows','Chrome','127.0.0.1',NULL,'2026-12-14 01:54:36','2027-01-13 01:54:36','2026-12-26 02:58:21','2026-12-14 01:54:36'),(57,26,'8a81c5a8aa2aa514113a5bb70b2c8ed26a23fdcead337b1aa735aa6dab84d872','2bb7c56573c95f28ce1f261a5f4ee1569c49baff29a78a71fb28c2c985db85cb','active','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-14 02:31:23','2027-01-13 01:55:31',NULL,'2026-12-14 01:55:31'),(58,1,'f9d4ddca8e803d18de231d8cd348185fc616667e42b23361139bb890046a444b','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-14 04:17:22','2027-01-13 02:29:31','2026-12-14 23:07:42','2026-12-14 02:29:32'),(59,30,'f323b3c72f1f245d28e76da7678ef01d0f4b81263026f7568152c53d9682d19d','e6b8b6b71f87114c61191e061d7fb38c179dd71e548699fb864c1165c051f390','active','كمبيوتر','غير معروف','غير معروف','100.101.139.47',NULL,'2026-12-14 04:26:19','2027-01-13 02:39:05',NULL,'2026-12-14 02:39:05'),(62,1,'1e5d0b76e7d8ea862d691adae013e5a20a7dd141f8a482c2320cf98b1e2620aa','8687e4cd39742333313b403f0eb9e19c9d84bad4d118a4b318a25ff9a70733ca','revoked','هاتف','Android 10','Chrome 159.0.0.0','100.101.139.47',NULL,'2026-12-14 04:32:10','2027-01-13 04:30:39','2026-12-15 00:03:03','2026-12-14 04:30:39'),(63,1,'eb1ab96b25cbdf7bdd46e604e32c7705e36571c491d473134777a77715b69bad','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-14 10:10:11','2027-01-13 07:47:09','2026-12-15 00:06:28','2026-12-14 07:47:09'),(64,26,'b35fdbfad41921ca295942933945bd8cc8ea21e3e6f73bfaec245e3e69ffde87','df364f474ed75c958aadfd1fc6be4511197cba7a3e89986cd7f4db6e1d49c2ac','active','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-14 09:38:54','2027-01-13 07:48:08',NULL,'2026-12-14 07:48:08'),(65,31,'83b6071b759268b5e3607fbde02ad1d2013827696dd28a9e817b8b2168d420b1','8c8938be13c0bdd7ec8e7a2bf775ded8ca6974d9aeef5a6cdb6a2559cdf99f93','active','كمبيوتر','غير معروف','غير معروف','100.99.13.101',NULL,'2026-12-14 11:51:10','2027-01-13 11:34:03',NULL,'2026-12-14 11:34:03'),(66,1,'f749b2eb1872c3fb904eb9976a6099b4923b6e43596d042a4ea06b55fb7ad0f4','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-14 11:36:49','2027-01-13 11:36:49','2026-12-15 01:56:11','2026-12-14 11:36:49'),(67,1,'33e8e3d77a523924d235cb697dd3efe475d9b8fed8eda9b271c654e62b17bfd4','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-14 12:05:09','2027-01-13 12:00:42','2026-12-15 22:59:07','2026-12-14 12:00:42'),(69,1,'118946517d1e977cb1be3abf409efd4a77582aecd76181ec44440f6fbeeff99b','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-14 23:14:14','2027-01-13 23:07:42','2026-12-15 22:59:09','2026-12-14 23:07:42'),(70,33,'c7fb29297ca8f9d4f5247cf6afdf1ff316129ac74b6b87fef6e0845a96ef6928','7e284d1052f3f0cc5b7ae2fad30468e81b56905b8b30f57ecb913c19094ca20e','active','كمبيوتر','غير معروف','غير معروف','100.99.13.101',NULL,'2026-12-14 23:09:47','2027-01-13 23:09:03',NULL,'2026-12-14 23:09:03'),(71,1,'477886fa1fbc73fd6cc1338d2b0fc3ade26cdad4802f887f4c88b0228f342dc1','efc2ece9bec23864a6ddcb2cb62118c1712faebacae346d8aef837fcb1348920','revoked','كمبيوتر','غير معروف','غير معروف','100.101.139.47',NULL,'2026-12-15 00:35:40','2027-01-14 00:03:03','2026-12-16 00:08:54','2026-12-15 00:03:03'),(72,1,'d70ea3a0c6997f8bf56813a16b7964b0a060be58ee4eb549a4db4bb912087c04','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','logged_out','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-15 00:28:52','2027-01-14 00:06:28','2026-12-15 00:28:52','2026-12-15 00:06:28'),(73,1,'89c0d63d5103e7c410ac9c8dfb2c97553c2077282966bc57e97a604dd426e7d7','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','logged_out','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-15 02:23:00','2027-01-14 01:32:44','2026-12-15 02:23:00','2026-12-15 01:32:44'),(74,1,'3f0014405ce4d2179a82f9c83836f9fb46a9386de66fd7191622eee54d20ac2a','8687e4cd39742333313b403f0eb9e19c9d84bad4d118a4b318a25ff9a70733ca','revoked','هاتف','Android 10','Chrome 159.0.0.0','100.101.139.47',NULL,'2026-12-15 01:57:10','2027-01-14 01:56:11','2026-12-16 00:12:42','2026-12-15 01:56:11'),(75,1,'f9c05569c9760c209730705aa1ad4f43042cf117da199d986e5285672046e146','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','logged_out','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-15 02:25:11','2027-01-14 02:23:41','2026-12-15 02:25:11','2026-12-15 02:23:41'),(76,1,'0fec037360e79350167a094dc765e902edcbc7a91d72414e5edd07415f04b16f','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','logged_out','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-15 02:31:28','2027-01-14 02:25:46','2026-12-15 02:31:28','2026-12-15 02:25:46'),(77,1,'b63b477877f526250a76244918dedf366c4986b9f1f039d6976abafe67c1f422','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-15 03:13:20','2027-01-14 02:32:30','2026-12-16 00:14:03','2026-12-15 02:32:30'),(78,1,'95cbe616dbe9834568e5e2c5f22c343c21833c8e4fff515b14f2e8810ecc7258','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-16 04:50:02','2027-01-14 22:59:07','2026-12-17 02:30:42','2026-12-15 22:59:07'),(79,1,'d4eb0f866c8b104ca35e9a67c61e616d3a0eb785a4c0be6f9b5e4ee760bb9753','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-15 22:59:09','2027-01-14 22:59:09','2026-12-16 23:56:45','2026-12-15 22:59:09'),(81,1,'35cef6757b2a4718a68c6a609b47ed3a3c889163f863d344513bf351101eeda4','2bb7c56573c95f28ce1f261a5f4ee1569c49baff29a78a71fb28c2c985db85cb','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-16 03:07:37','2027-01-15 00:08:54','2026-12-17 00:32:42','2026-12-16 00:08:54'),(85,29,'610f954cb2631248a380946ef2cae6af6b6462f6e3bd62cc8ccb9fc8977ad8cc','210e56cbbe28da059a4a2fc84ae7370e1f459b95b481926bf4f6f85ba9379b42','revoked','كمبيوتر','Windows 10.0','غير معروف','::1',NULL,'2026-12-16 02:57:35','2027-01-15 02:57:35','2026-12-16 03:03:35','2026-12-16 02:57:35'),(86,29,'a83ebd2a36756ae8d3c00bb9343265bf2f72247b9e7f52401a787ccdae2d126a','210e56cbbe28da059a4a2fc84ae7370e1f459b95b481926bf4f6f85ba9379b42','revoked','كمبيوتر','Windows 10.0','غير معروف','::1',NULL,'2026-12-16 02:58:20','2027-01-15 02:58:07','2026-12-16 03:05:22','2026-12-16 02:58:07'),(87,29,'4a9761e01934e938ccce7bd6bda39cc70f1e2e4a4c1478b8b354f153f1b47f39','210e56cbbe28da059a4a2fc84ae7370e1f459b95b481926bf4f6f85ba9379b42','active','كمبيوتر','Windows 10.0','غير معروف','::1',NULL,'2026-12-16 02:59:07','2027-01-15 02:59:00',NULL,'2026-12-16 02:59:00'),(88,29,'8d79035f76822bf4f457987f1956ee37cde4b10725f1d866750636f88ae92210','210e56cbbe28da059a4a2fc84ae7370e1f459b95b481926bf4f6f85ba9379b42','active','كمبيوتر','Windows 10.0','غير معروف','::1',NULL,'2026-12-16 03:02:18','2027-01-15 03:02:11',NULL,'2026-12-16 03:02:11'),(89,29,'c18cc60a9d39fc8a0f1aa8f12c63d46b35dff82be30318cb6003a5ddf3d57e0a','210e56cbbe28da059a4a2fc84ae7370e1f459b95b481926bf4f6f85ba9379b42','active','كمبيوتر','Windows 10.0','غير معروف','::1',NULL,'2026-12-16 03:03:04','2027-01-15 03:03:03',NULL,'2026-12-16 03:03:03'),(90,29,'aa0cf8add89387f8fee13b4cc3d8b45d738deb7350dec60eb3a41b21a1bfa46f','210e56cbbe28da059a4a2fc84ae7370e1f459b95b481926bf4f6f85ba9379b42','active','كمبيوتر','Windows 10.0','غير معروف','::1',NULL,'2026-12-16 03:03:38','2027-01-15 03:03:35',NULL,'2026-12-16 03:03:35'),(91,29,'7ba4710e6b707da44daf4549ffdd50d65b250e855e75bae2ff8cb8cc97533f3a','210e56cbbe28da059a4a2fc84ae7370e1f459b95b481926bf4f6f85ba9379b42','active','كمبيوتر','Windows 10.0','غير معروف','::1',NULL,'2026-12-16 03:05:29','2027-01-15 03:05:22',NULL,'2026-12-16 03:05:22'),(114,1,'46d5fd3f058ef1d60a9ad8cd5d1a2b6541b4c1d0e726137fe211477e017d2d6c','2bb7c56573c95f28ce1f261a5f4ee1569c49baff29a78a71fb28c2c985db85cb','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-16 04:50:58','2027-01-15 03:27:54','2026-12-17 02:55:31','2026-12-16 03:27:54'),(115,1,'d8b480e28e358d7f7757b5fef94422fbc999029faa2d280223490ae359b5f40f','2bb7c56573c95f28ce1f261a5f4ee1569c49baff29a78a71fb28c2c985db85cb','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-16 03:27:55','2027-01-15 03:27:55','2026-12-17 02:06:08','2026-12-16 03:27:55'),(116,1,'fee7f1f8350e3adb4cd7d0e3b0b4a92b536e9ac5ab82116622da7fdd5625f71a','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-17 02:59:46','2027-01-15 23:56:45','2026-12-18 04:39:59','2026-12-16 23:56:45'),(117,1,'5b077b244518e6b1aeac267f9ba7f7ba2e4b9d86f4b80c7bcabfe1f599be80b1','2bb7c56573c95f28ce1f261a5f4ee1569c49baff29a78a71fb28c2c985db85cb','revoked','كمبيوتر','Windows 10.0','Chrome 158.0.0.0','::1',NULL,'2026-12-17 01:51:05','2027-01-16 00:32:42','2026-12-17 03:13:08','2026-12-17 00:32:42'),(118,52,'a46fc4afd32e86ec9d20cd52475dbba06029c9682833356b9e96bca219e64d7c','afdf62fe7f89de3dedd69fa86ee06700c500e14518f9d5271ff11bf50688283b','active','كمبيوتر','غير معروف','غير معروف','100.101.139.47',NULL,'2026-12-17 01:45:53','2027-01-16 01:36:49',NULL,'2026-12-17 01:36:49'),(119,1,'22436db4156294c1ea4dabf76d242411bdf6efa2aebd9b6eb1ce2e8c69055eb4','2f8df1450b8cac1ca2b673dddbf2c48222dce45d36be5f70da6b49e79b2f392d','revoked','كمبيوتر','Windows 10.0','Chrome 159.0.0.0','::1',NULL,'2026-12-17 04:52:18','2027-01-16 02:06:08','2026-12-18 22:34:59','2026-12-17 02:06:08'),(120,1,'06802858d0a1921f1ea18705135a41de53db4ce3b741add25559d9cac693781c','8687e4cd39742333313b403f0eb9e19c9d84bad4d118a4b318a25ff9a70733ca','revoked','هاتف','Android 10','Chrome 159.0.0.0','100.101.139.47',NULL,'2026-12-17 02:32:02','2027-01-16 02:30:42','2026-12-17 04:05:17','2026-12-17 02:30:42'),(121,1,'64d90f346f07d0716772c89f2e56eacbdaa68baeaa2624ac72602f0283158af1','f79a9b530f556fcd4c1bee8f3258bd1711e7ccc09e736c1812837d03b7941695','revoked','كمبيوتر','Windows 10.0','Chrome 159.0.0.0','::1',NULL,'2026-12-17 03:50:32','2027-01-16 02:55:31','2026-12-18 22:01:54','2026-12-17 02:55:31'),(122,1,'e59668b45816a29038301cc8efd195bd41acaf3e1db2c7facbb4f1e818abf165','2bb7c56573c95f28ce1f261a5f4ee1569c49baff29a78a71fb28c2c985db85cb','revoked','كمبيوتر','Windows 10.0','Chrome 159.0.0.0','::1',NULL,'2026-12-17 04:52:45','2027-01-16 03:13:08','2026-12-18 23:57:38','2026-12-17 03:13:08'),(123,1,'53cd98e7717308b5894312f4cd562ea0dfa5ef5ea0db002e763dd610e299b595','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','revoked','كمبيوتر','Windows 10.0','Chrome 159.0.0.0','::1',NULL,'2026-12-17 04:50:24','2027-01-16 04:05:17','2026-12-18 22:34:57','2026-12-17 04:05:17'),(124,1,'daa10bc82b4cb173f0f046be3bbb92ec169fe09b735e8c09d2ac6106c454afe1','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','revoked','كمبيوتر','Windows 10.0','Chrome 159.0.0.0','::1',NULL,'2026-12-18 05:43:01','2027-01-17 04:39:59','2026-12-19 01:26:38','2026-12-18 04:39:59'),(125,1,'3b275a5ac02f27027fcf93c20ad930087f8a0e92aca43dbf4d62c44627104755','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','revoked','كمبيوتر','Windows 10.0','Chrome 159.0.0.0','::1',NULL,'2026-12-18 22:02:18','2027-01-17 22:01:54','2026-12-19 01:28:40','2026-12-18 22:01:54'),(126,1,'eb62541d5b5d98cf7c7bd51efe2cd277df8751d92f220e977664c5fb24d306a6','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','revoked','كمبيوتر','Windows 10.0','Chrome 159.0.0.0','::1',NULL,'2026-12-19 00:40:03','2027-01-17 22:34:57','2026-12-21 22:09:08','2026-12-18 22:34:57'),(127,1,'09ba51fddb859a90289384eea3eb9aac14842b4d8af4bb2ef2e57ebb62cbee69','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','revoked','كمبيوتر','Windows 10.0','Chrome 159.0.0.0','::1',NULL,'2026-12-18 22:34:59','2027-01-17 22:34:59','2026-12-20 01:37:42','2026-12-18 22:34:59'),(128,53,'1dbd79b9bf6aff3e0e539da3a92ece98f0538db551e855ea3a922c77080dcf9e','5e141bd247f40bce10aee0c40dc489810fd2715e3eb26ab9b2089ac74e217aeb','logged_out','كمبيوتر','Windows 10.0','Chrome 159.0.0.0','::1',NULL,'2026-12-18 23:57:15','2027-01-17 23:21:21','2026-12-18 23:57:15','2026-12-18 23:21:21'),(129,1,'ec35283d4445806b5639cdb81e6c3efaad7c881f5765724ef1e27d45f0a2ecff','5e141bd247f40bce10aee0c40dc489810fd2715e3eb26ab9b2089ac74e217aeb','revoked','كمبيوتر','Windows 10.0','Chrome 159.0.0.0','::1',NULL,'2026-12-19 00:37:36','2027-01-17 23:57:38','2026-12-20 03:55:45','2026-12-18 23:57:38'),(130,1,'04ddf8002d4dde8f9ed51bd13a13ecf1b7dbc51fd586252ecf8c3c48cc06aaf2','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','revoked','كمبيوتر','Windows 10.0','Chrome 159.0.0.0','::1',NULL,'2026-12-19 03:01:32','2027-01-18 01:26:38','2026-12-21 22:09:08','2026-12-19 01:26:38'),(131,1,'4c03e779ea79bfa907b42320a679b68f5d47c9b2aab4af20a5abab1c5bb7511e','2f8df1450b8cac1ca2b673dddbf2c48222dce45d36be5f70da6b49e79b2f392d','revoked','كمبيوتر','Windows 10.0','Chrome 159.0.0.0','::1',NULL,'2026-12-19 02:02:37','2027-01-18 01:28:40','2026-12-21 22:09:08','2026-12-19 01:28:40'),(132,1,'9ec143658963aac06d750f72b4a8c7f358878a934c3c7d3429718c2ebc673c88','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','revoked','كمبيوتر','Windows 10.0','Chrome 159.0.0.0','::1',NULL,'2026-12-20 05:02:12','2027-01-19 01:37:42','2026-12-26 01:31:47','2026-12-20 01:37:42'),(133,54,'3d6d413f7974087474b5c8a35813f43dd275554665ffb021b0061bffad0b387e','1a33e0ee052b1958fc82fa909858a18b734b6ebebe14b4e4dcc2913f3098e70c','revoked','كمبيوتر','Windows 10.0','Chrome 159.0.0.0','::1',NULL,'2026-12-20 01:45:35','2027-01-19 01:42:50','2026-12-26 02:53:25','2026-12-20 01:42:50'),(134,26,'f48185a0035e3f7008651bfe72747a03b1614f1229e48491823a4f42b3b1ea07','df364f474ed75c958aadfd1fc6be4511197cba7a3e89986cd7f4db6e1d49c2ac','active','كمبيوتر','Windows 10.0','Chrome 159.0.0.0','::1',NULL,'2026-12-20 03:57:18','2027-01-19 01:43:58',NULL,'2026-12-20 01:43:58'),(135,54,'555e6fc6f7a3cd69ca97fb2cc4f37beb07a24bf3ec18c69d0a7902c762e7cf4d','1a33e0ee052b1958fc82fa909858a18b734b6ebebe14b4e4dcc2913f3098e70c','revoked','كمبيوتر','Windows 10.0','Chrome 159.0.0.0','::1',NULL,'2026-12-20 03:51:07','2027-01-19 03:11:04','2026-12-26 04:01:05','2026-12-20 03:11:04'),(136,1,'6452e94c0f386edc8075db142e15c6f7d9ecf7b1b47afc88c53b4419371e0eed','2bb7c56573c95f28ce1f261a5f4ee1569c49baff29a78a71fb28c2c985db85cb','revoked','كمبيوتر','Windows 10.0','Chrome 159.0.0.0','::1',NULL,'2026-12-20 05:08:42','2027-01-19 03:55:45','2026-12-27 22:24:11','2026-12-20 03:55:45'),(138,1,'ffcbfcc36fecbb391df96e3ea6b2bb72ab4a6cb0b71f8c8765ba74675e5809df','dev_5c64f4bda8ef224a','revoked','كمبيوتر','Windows 10','Chrome','::1',NULL,'2026-12-20 04:04:34','2027-01-19 04:04:33','2026-12-21 22:09:08','2026-12-20 04:04:33'),(140,1,'7444ff334007f29b89de11fda118a647bdf0ef83397ffa1b9d6b3f360196fc7b','dev_e7cdc87efed18371','revoked','كمبيوتر','Windows 10','Chrome','127.0.0.1',NULL,'2026-12-20 04:10:57','2027-01-19 04:10:57','2026-12-21 22:09:08','2026-12-20 04:10:57'),(141,1,'0117197fbd5e25864a699fb9f98a4178234ae24a79ad725543ca3bc7d793d94a','dev_17786737af1dba6f','revoked','كمبيوتر','Windows 10','Chrome','::1',NULL,'2026-12-20 04:11:08','2027-01-19 04:11:06','2026-12-22 00:30:03','2026-12-20 04:11:06'),(142,1,'09198778de4142e3365f9ae8b2e9e484d62b16d3c751984b5e30e81449d12e03','dev_a000ab8b954cf89d','revoked','كمبيوتر','Windows 10','Chrome','::1',NULL,'2026-12-20 04:14:50','2027-01-19 04:14:46','2026-12-25 00:23:59','2026-12-20 04:14:46'),(143,1,'ac84f2498c830ea7168f4ee127fda8e6623cf17a973723fdd0f38a598b543835','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','revoked','كمبيوتر','Windows 10.0','Chrome 159.0.0.0','::1',NULL,'2026-12-22 00:41:50','2027-01-20 22:09:09','2026-12-27 23:15:42','2026-12-21 22:09:09'),(144,54,'74e6c2f36bf4a7fff5707809c1ee9c1399f639b05aa51c63491dd99d4d6c8e0e','1a33e0ee052b1958fc82fa909858a18b734b6ebebe14b4e4dcc2913f3098e70c','revoked','كمبيوتر','Windows 10.0','Chrome 159.0.0.0','::1',NULL,'2026-12-21 22:19:14','2027-01-20 22:18:39','2026-12-27 22:50:40','2026-12-21 22:18:39'),(145,54,'41310d679b5e6160335731016286495b94306e34027cc3f79734b94499499b1f','1a33e0ee052b1958fc82fa909858a18b734b6ebebe14b4e4dcc2913f3098e70c','revoked','كمبيوتر','Windows 10.0','Chrome 159.0.0.0','::1',NULL,'2026-12-21 23:02:30','2027-01-20 22:38:46','2026-12-29 00:05:36','2026-12-21 22:38:46'),(146,1,'d358f0d65fe7f60460b0d2df7ca1a7bc55f073c55834f46b21f4453dc10168ae','8687e4cd39742333313b403f0eb9e19c9d84bad4d118a4b318a25ff9a70733ca','revoked','هاتف','Android 10','Chrome 159.0.0.0','100.101.139.47',NULL,'2026-12-22 00:46:41','2027-01-21 00:30:03','2026-12-27 23:35:02','2026-12-22 00:30:03'),(147,1,'c1af04f905c5066311df4704946b27542d76943a745affcc68fd6b1562b6e2f5','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','revoked','كمبيوتر','Windows 10.0','Chrome 159.0.0.0','::1',NULL,'2026-12-25 00:55:16','2027-01-24 00:23:59','2026-12-27 23:44:07','2026-12-25 00:23:59'),(148,1,'a52a5eeb3a22b34375ee7b3fdd058f0416f469eb8fd3e87671c08bf5e5971636','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','revoked','كمبيوتر','Windows 10.0','Chrome 159.0.0.0','::1',NULL,'2026-12-26 04:41:31','2027-01-25 01:31:47','2026-12-28 23:05:48','2026-12-26 01:31:47'),(149,54,'b3cf627b0d57aefa6df1ef6ce840c4f7d745aff9f5d0cfb01b55538193854677','1a33e0ee052b1958fc82fa909858a18b734b6ebebe14b4e4dcc2913f3098e70c','active','كمبيوتر','Windows 10.0','Chrome 159.0.0.0','::1',NULL,'2026-12-26 01:44:06','2027-01-25 01:43:42',NULL,'2026-12-26 01:43:42'),(150,54,'07cd84caa1f63d13bceb851c9f98963cbfc74bdfa88cce6bb46d6c26c81d85c0','1a33e0ee052b1958fc82fa909858a18b734b6ebebe14b4e4dcc2913f3098e70c','active','كمبيوتر','Windows 10.0','Chrome 159.0.0.0','::1',NULL,'2026-12-26 03:08:08','2027-01-25 02:53:25',NULL,'2026-12-26 02:53:25'),(151,26,'adacd3c0fcac83146172f28cec5bfe966efd798c344939e0e27c7b018655afb2','ed89a91059aa9358e347694db83e454f711119e06d8c19bb1df34c0c3b168e88','active','كمبيوتر','Windows 10.0','Chrome 159.0.0.0','::1',NULL,'2026-12-26 03:03:19','2027-01-25 02:58:21',NULL,'2026-12-26 02:58:21'),(152,56,'65b8698ad8234698d77391d009019ead4f1265251e14f7170ff1261471e73ca4','4a1f6b28c927a563240840e66f975f5976830b80e238a6cc14a22d308d270451','logged_out','كمبيوتر','Windows 10.0','Chrome 159.0.0.0','::1',NULL,'2026-12-26 03:08:10','2027-01-25 03:03:45','2026-12-26 03:08:10','2026-12-26 03:03:45'),(153,56,'1be071ecf619c81f21f3e7b6d84b7ba429234195384442b759ee0c55f1bf9089','4a1f6b28c927a563240840e66f975f5976830b80e238a6cc14a22d308d270451','active','كمبيوتر','Windows 10.0','Chrome 159.0.0.0','::1',NULL,'2026-12-26 04:01:45','2027-01-25 03:08:14',NULL,'2026-12-26 03:08:14'),(154,54,'5e9c06e67b35c3a43e76c980550207baabbb67f9e171a0dd6b6623f685e12cb2','1a33e0ee052b1958fc82fa909858a18b734b6ebebe14b4e4dcc2913f3098e70c','active','كمبيوتر','Windows 10.0','Chrome 159.0.0.0','::1',NULL,'2026-12-26 04:01:27','2027-01-25 04:01:05',NULL,'2026-12-26 04:01:05'),(155,1,'2dcf6686ab87e8b7d7a62f18c802647d2cec95f57332b052fe09d0a01f995957','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','active','كمبيوتر','Windows 10.0','Chrome 159.0.0.0','::1',NULL,'2026-12-28 00:02:57','2027-01-26 22:24:11',NULL,'2026-12-27 22:24:11'),(156,54,'2be442b02c583f4b33c9e132916e211abb1f4366586a2858d387e6254cea1309','1a33e0ee052b1958fc82fa909858a18b734b6ebebe14b4e4dcc2913f3098e70c','logged_out','كمبيوتر','Windows 10.0','Chrome 159.0.0.0','::1',NULL,'2026-12-27 23:34:46','2027-01-26 22:50:40','2026-12-27 23:34:46','2026-12-27 22:50:40'),(157,1,'07dcef332f967d2a80572261d65998d8fce54c5ee9dfcebc6762a6d9920c4da9','2bb7c56573c95f28ce1f261a5f4ee1569c49baff29a78a71fb28c2c985db85cb','revoked','كمبيوتر','Windows 10.0','Chrome 159.0.0.0','::1',NULL,'2026-12-27 23:44:14','2027-01-26 23:15:42','2026-12-29 01:01:37','2026-12-27 23:15:42'),(160,1,'4de72de274eaa85ce60355aa9861342846c4d32847eb99cb3dfea42b4f4e68aa','1a33e0ee052b1958fc82fa909858a18b734b6ebebe14b4e4dcc2913f3098e70c','active','كمبيوتر','Windows 10.0','Chrome 159.0.0.0','::1',NULL,'2026-12-27 23:45:34','2027-01-26 23:35:02',NULL,'2026-12-27 23:35:02'),(161,1,'ae202662a1515ced8b2eddc41501068108eaf28aa7f4e5446faee179d52dc59c','07e22c0ba5b4c8f8bbf52eb62ec2e2b987308ddf91aed32d7e4779796f980935','active','كمبيوتر','Windows 10.0','Chrome 159.0.0.0','::1',NULL,'2026-12-28 01:06:02','2027-01-26 23:44:07',NULL,'2026-12-27 23:44:07'),(162,54,'d905c761053ec8edb265bf5b945aa8e018cc0b4ee197a93f20ca3b54343eb0fe','2bb7c56573c95f28ce1f261a5f4ee1569c49baff29a78a71fb28c2c985db85cb','active','كمبيوتر','Windows 10.0','Chrome 159.0.0.0','::1',NULL,'2026-12-28 01:05:50','2027-01-26 23:48:56',NULL,'2026-12-27 23:48:56'),(163,1,'a6d99bf0a7d78334b831387caaf26a5ff5f65a857da0c33343efb96b43a82270','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','active','كمبيوتر','Windows 10.0','Chrome 159.0.0.0','::1',NULL,'2026-12-28 23:54:57','2027-01-27 23:08:42',NULL,'2026-12-28 23:08:42'),(165,54,'6991ca028c4473f2bc0fbdeb2738c98805605fcc56bd60358f9ef4faaf858597','1a33e0ee052b1958fc82fa909858a18b734b6ebebe14b4e4dcc2913f3098e70c','logged_out','كمبيوتر','Windows 10.0','Chrome 159.0.0.0','::1',NULL,'2026-12-29 01:04:36','2027-01-28 00:05:36','2026-12-29 01:04:36','2026-12-29 00:05:36'),(166,1,'4b64c57e8208269dd56e65d4ac1977d2f29a7e717356f91f859a5ac49b5dde57','c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406','active','كمبيوتر','Windows 10.0','Chrome 159.0.0.0','::1',NULL,'2026-12-29 02:07:56','2027-01-28 01:01:37',NULL,'2026-12-29 01:01:37'),(167,64,'9b1fc307decfc633e22eaf9624d8825a24db8a79231071bea0e23b2c13821744','1a33e0ee052b1958fc82fa909858a18b734b6ebebe14b4e4dcc2913f3098e70c','logged_out','كمبيوتر','Windows 10.0','Chrome 159.0.0.0','::1',NULL,'2026-12-29 01:32:25','2027-01-28 01:28:52','2026-12-29 01:32:25','2026-12-29 01:28:52'),(168,64,'a886fa7f60f09dcc14a2d3b755949f70e755789422479eeb320971f9907113d7','1a33e0ee052b1958fc82fa909858a18b734b6ebebe14b4e4dcc2913f3098e70c','logged_out','كمبيوتر','Windows 10.0','Chrome 159.0.0.0','::1',NULL,'2026-12-29 01:52:06','2027-01-28 01:48:39','2026-12-29 01:52:06','2026-12-29 01:48:39');
/*!40000 ALTER TABLE `user_sessions` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `users`
--

DROP TABLE IF EXISTS `users`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `users` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `full_name` varchar(180) NOT NULL,
  `username` varchar(80) DEFAULT NULL,
  `email` varchar(190) DEFAULT NULL,
  `phone` varchar(32) DEFAULT NULL,
  `phone_e164` varchar(20) DEFAULT NULL,
  `timezone` varchar(64) DEFAULT NULL,
  `profile_image_path` varchar(255) DEFAULT NULL,
  `password_hash` varchar(255) NOT NULL,
  `status` enum('active','suspended','pending') NOT NULL DEFAULT 'active',
  `last_login_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `admin_notes` varchar(500) DEFAULT NULL,
  `email_verified_at` datetime DEFAULT NULL,
  `phone_verified_at` datetime DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `email` (`email`),
  UNIQUE KEY `username` (`username`),
  UNIQUE KEY `phone` (`phone`),
  KEY `idx_users_phone_e164` (`phone_e164`)
) ENGINE=InnoDB AUTO_INCREMENT=88 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `users`
--

LOCK TABLES `users` WRITE;
/*!40000 ALTER TABLE `users` DISABLE KEYS */;
INSERT INTO `users` VALUES (1,'محمد','محمد','mahumad7733@gmail.com',NULL,NULL,NULL,NULL,'$2y$10$8cG5DpwtX7jfX1IJphp9AOvELBcOvsL82HiXSUstLJnYgqEYKz6J.','active','2026-12-29 01:01:37','2026-08-26 19:52:00','2026-12-29 01:01:37',NULL,NULL,NULL),(5,'عميل اختبار دورة كاملة محدث',NULL,'e2e.customer.2018192@example.com','7782018192',NULL,NULL,NULL,'$2y$10$Hop48F3Q9N8Qw5q.Rxb5guXdN3VB5Y.RiT4HaYSXiO.x1Tyfn6aGy','active','2026-08-26 22:30:34','2026-08-26 22:25:28','2026-08-26 22:31:49',NULL,NULL,NULL),(9,'اصيله',NULL,'huh02326@gmail.com','737987541','+967737987541',NULL,NULL,'$2y$10$4VRi4FYBRbEmWmJhzwySBu4TzEoQ55X2X1y6QZDipy7wRdvD7hGQS','active',NULL,'2026-08-26 22:15:48','2026-12-29 01:00:41',NULL,NULL,NULL),(11,'محمد محمد حسين الغزالي',NULL,'mahumad776633@gmail.com','770105286457',NULL,NULL,'uploads/profiles/user_11_cb0974350f.jpg','$2y$10$uk0/lOkqKn3HvNeeA1b4P./pVeQSqDPCUUgPkJ3SK9y2ltv2oIqBG','active',NULL,'2026-08-26 23:10:33','2026-08-26 23:25:38',NULL,NULL,NULL),(12,'الغزالي','الغزالي','mahumad77333@gmail.com','07701057284',NULL,NULL,NULL,'$2y$10$j9wsrs111NLr5rKmEmFVb.978RfMvgWk4Ju/6mV4xBAXBSKVrnbW.','active','2026-08-27 00:23:27','2026-08-27 00:13:35','2026-08-27 00:23:27',NULL,NULL,NULL),(13,'سارة اختبار',NULL,'qa.rihla.20260828.02@example.com','777000002','+967777000002',NULL,NULL,'$2y$10$Ek16OMpGNX98I.MmrSWx9eqAGl/In/ZOopCYeAyj2dZwoMElphrBq','active',NULL,'2026-08-27 18:28:21','2026-12-29 01:00:41',NULL,NULL,NULL),(14,'صلاح محمد',NULL,'mahumad775533@gmail.com','73815586111',NULL,NULL,NULL,'$2y$10$jpZXrZrNigE7A3ChXtc4.eBEsbO7lvMDAxGzx36qsvZlLBDLeeggq','active',NULL,'2026-09-06 07:42:34','2026-09-06 07:42:34',NULL,NULL,NULL),(26,'وكيل اختبار QA','qa_agent_01','qa.agent.01@example.com','0505550001',NULL,NULL,NULL,'$2y$10$GVieQsGGUlm7MheLW/7zQur5dmJNtxDlg0L0rrTqF0PpHvWSCQL.K','active','2026-12-26 02:58:21','2026-12-10 22:19:56','2026-12-26 02:58:21',NULL,NULL,NULL),(27,'العاصفة الرقمية',NULL,'zz7381555zz@gmail.com','+96755555',NULL,NULL,NULL,'$2y$10$Y/DwWgBIX.nymDtw0esNFuH65E4wbjVV5emsury.Gdft0XzXmQ6su','active',NULL,'2026-12-10 23:04:10','2026-12-10 23:04:10',NULL,NULL,NULL),(29,'Temp QA Admin','temp_qa_admin','temp.qa.admin@rihla.test',NULL,NULL,'Asia/Aden',NULL,'$2y$10$9TP937QDjS7DC487GNUPBOYlyH6iK1smj.A4mwxq5J3POZvBMbS/O','active','2026-12-16 03:05:22','2026-12-11 20:15:53','2026-12-16 03:06:45',NULL,NULL,NULL),(30,'محمد',NULL,'aa738155864@gmail.com','770105204','+967770105204',NULL,NULL,'$2y$10$/6Y7NuHBG.5vB96H3e0CkOj8a7scqV.luD8XyBba4oEkVfYMpfXmm','active',NULL,'2026-12-14 02:39:05','2026-12-29 01:00:41',NULL,NULL,NULL),(31,'محد',NULL,'mahumad77hh33@gmail.com','73815555555',NULL,NULL,NULL,'$2y$10$3t5zhiAxrxOIYJAR59l3COS.Bkni46RaWTPq3RYxmMQsfJFQt31X6','active',NULL,'2026-12-14 11:34:02','2026-12-14 11:34:02',NULL,NULL,NULL),(33,'كفايه',NULL,'mahumagshzh@gmail.com','738155864','+967738155864',NULL,NULL,'$2y$10$bdFz8LXdIkvIXvE/Fo5PwuZ85HbqkCxejOFWvdpNgzBUZKPHzuRq2','active',NULL,'2026-12-14 23:09:03','2026-12-29 01:00:42',NULL,NULL,NULL),(52,'صلاح',NULL,'ww770105ww@gmail.com','590135892',NULL,NULL,'uploads/profiles/user_52_f8770b9d5a.jpg','$2y$10$.tRIwr.i/6H7nHPn4V0lUuzHQVejKA2VQaZKCYFqNPrxL2b4d6I.y','active',NULL,'2026-12-17 01:36:48','2026-12-19 02:20:51',NULL,'2026-12-17 01:36:49',NULL),(53,'كفايه احمد',NULL,'kfayhahmd408@gmail.com','+96755146468468',NULL,NULL,NULL,'$2y$10$fU.OpdZsjg0su/deStuxOu3H4BV6smOxOfYZ41603R6zYssSZ/dKu','active',NULL,'2026-12-18 23:21:21','2026-12-18 23:21:21',NULL,NULL,NULL),(54,'شامخ','شامخ','mahumad77335555@gmail.com','07701052845',NULL,NULL,NULL,'$2y$10$DiszKKZF71pgfmxtqZFEdOAB6jqlh3jtEyMC1cgr2f3455yy7dhsu','active','2026-12-29 00:05:36','2026-12-20 01:42:46','2026-12-29 00:05:36',NULL,NULL,NULL),(56,'سراج','سراج','zz738555155zz@gmail.com',NULL,NULL,NULL,NULL,'$2y$10$aZqnN1H1iovvsvY53iqkIuvIcMioc/fUt8jdVmzVLDCmpW/gVZo3e','active','2026-12-26 03:08:14','2026-12-26 03:00:37','2026-12-26 03:08:14',NULL,NULL,NULL),(58,'مالك النظام (اختبار)','owner_admin','owner.admin@rihla.local',NULL,NULL,NULL,NULL,'$2y$10$1V21Un.b7ZPPM1CEVeFQXuDHKX7PMSM7iFvEGy5nqFvhkFzp8Z4G2','active',NULL,'2026-12-29 00:42:28','2026-12-29 00:42:28',NULL,NULL,NULL),(59,'مدير شركة (اختبار)','owner_company','owner.company@rihla.local',NULL,NULL,NULL,NULL,'$2y$10$SzuUkLMc2di1ktSP6TC31uds/3JAxPC19aP1mjzeWIu5HbAaBPR/2','active',NULL,'2026-12-29 00:42:28','2026-12-29 00:42:28',NULL,NULL,NULL),(60,'وكيل (اختبار)','owner_agent','owner.agent@rihla.local',NULL,NULL,NULL,NULL,'$2y$10$28mxfN3jYmF.3VXx3HCXoengfpD19Lg2ijLvQWisMbd7y7/mI6XTu','active',NULL,'2026-12-29 00:42:28','2026-12-29 00:42:28',NULL,NULL,NULL),(64,'العاصفة الرقمية',NULL,'zz73815555zz@gmail.com','+966535924609','+966535924609',NULL,NULL,'$2y$10$UvdO6lDyxuv7eRzeNT4thO2XXjKdebwD5AZFpVNKAis.clQRbPYKO','active','2026-12-29 01:48:39','2026-12-29 01:28:52','2026-12-29 01:48:39',NULL,NULL,'2026-12-29 01:28:52');
/*!40000 ALTER TABLE `users` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Temporary table structure for view `v_accounting_integrity`
--

DROP TABLE IF EXISTS `v_accounting_integrity`;
/*!50001 DROP VIEW IF EXISTS `v_accounting_integrity`*/;
SET @saved_cs_client     = @@character_set_client;
SET character_set_client = utf8;
/*!50001 CREATE VIEW `v_accounting_integrity` AS SELECT
 1 AS `issue_code`,
  1 AS `issue_title`,
  1 AS `metric`,
  1 AS `severity` */;
SET character_set_client = @saved_cs_client;

--
-- Temporary table structure for view `v_agent_bookings_commission`
--

DROP TABLE IF EXISTS `v_agent_bookings_commission`;
/*!50001 DROP VIEW IF EXISTS `v_agent_bookings_commission`*/;
SET @saved_cs_client     = @@character_set_client;
SET character_set_client = utf8;
/*!50001 CREATE VIEW `v_agent_bookings_commission` AS SELECT
 1 AS `id`,
  1 AS `agent_id`,
  1 AS `booking_id`,
  1 AS `currency_id`,
  1 AS `commission_type`,
  1 AS `rate_value`,
  1 AS `amount`,
  1 AS `status`,
  1 AS `created_at`,
  1 AS `booking_number`,
  1 AS `company_id`,
  1 AS `total_amount`,
  1 AS `booking_status` */;
SET character_set_client = @saved_cs_client;

--
-- Temporary table structure for view `v_agent_wallet_overview`
--

DROP TABLE IF EXISTS `v_agent_wallet_overview`;
/*!50001 DROP VIEW IF EXISTS `v_agent_wallet_overview`*/;
SET @saved_cs_client     = @@character_set_client;
SET character_set_client = utf8;
/*!50001 CREATE VIEW `v_agent_wallet_overview` AS SELECT
 1 AS `wallet_id`,
  1 AS `agent_id`,
  1 AS `currency_id`,
  1 AS `balance`,
  1 AS `credit_limit`,
  1 AS `used_debt`,
  1 AS `minimum_balance`,
  1 AS `updated_at`,
  1 AS `company_id`,
  1 AS `user_id`,
  1 AS `agent_code`,
  1 AS `commission_type`,
  1 AS `commission_value`,
  1 AS `agent_status`,
  1 AS `credit_enabled`,
  1 AS `block_at_minimum_balance`,
  1 AS `agent_name`,
  1 AS `agent_phone`,
  1 AS `agent_email`,
  1 AS `currency_code`,
  1 AS `currency_symbol`,
  1 AS `available_amount` */;
SET character_set_client = @saved_cs_client;

--
-- Temporary table structure for view `v_booking_details`
--

DROP TABLE IF EXISTS `v_booking_details`;
/*!50001 DROP VIEW IF EXISTS `v_booking_details`*/;
SET @saved_cs_client     = @@character_set_client;
SET character_set_client = utf8;
/*!50001 CREATE VIEW `v_booking_details` AS SELECT
 1 AS `id`,
  1 AS `booking_number`,
  1 AS `company_id`,
  1 AS `trip_id`,
  1 AS `customer_id`,
  1 AS `agent_id`,
  1 AS `created_by_user_id`,
  1 AS `source`,
  1 AS `currency_id`,
  1 AS `subtotal_amount`,
  1 AS `discount_amount`,
  1 AS `commission_amount`,
  1 AS `agent_commission_type`,
  1 AS `agent_commission_rate`,
  1 AS `company_cost_amount`,
  1 AS `company_payable_amount`,
  1 AS `platform_commission_amount`,
  1 AS `total_amount`,
  1 AS `tax_amount`,
  1 AS `tax_rate`,
  1 AS `tax_snapshot_json`,
  1 AS `exchange_rate_used`,
  1 AS `status`,
  1 AS `payment_status`,
  1 AS `held_until`,
  1 AS `confirmed_at`,
  1 AS `rejected_at`,
  1 AS `cancelled_at`,
  1 AS `cancellation_reason`,
  1 AS `created_at`,
  1 AS `updated_at`,
  1 AS `company_name`,
  1 AS `company_phone`,
  1 AS `company_email`,
  1 AS `trip_number`,
  1 AS `departure_at`,
  1 AS `arrival_at`,
  1 AS `trip_status`,
  1 AS `route_name`,
  1 AS `currency_code`,
  1 AS `currency_symbol`,
  1 AS `customer_name`,
  1 AS `customer_email`,
  1 AS `customer_phone`,
  1 AS `payment_channel`,
  1 AS `payment_bank_id`,
  1 AS `payment_bank_name`,
  1 AS `payment_bank_account`,
  1 AS `payment_reference_number`,
  1 AS `payment_receipt_image_path`,
  1 AS `review_submitted` */;
SET character_set_client = @saved_cs_client;

--
-- Temporary table structure for view `v_booking_list`
--

DROP TABLE IF EXISTS `v_booking_list`;
/*!50001 DROP VIEW IF EXISTS `v_booking_list`*/;
SET @saved_cs_client     = @@character_set_client;
SET character_set_client = utf8;
/*!50001 CREATE VIEW `v_booking_list` AS SELECT
 1 AS `id`,
  1 AS `booking_number`,
  1 AS `status`,
  1 AS `payment_status`,
  1 AS `total_amount`,
  1 AS `held_until`,
  1 AS `created_at`,
  1 AS `company_id`,
  1 AS `trip_id`,
  1 AS `customer_id`,
  1 AS `agent_id`,
  1 AS `currency_code`,
  1 AS `currency_symbol`,
  1 AS `trip_number`,
  1 AS `departure_at`,
  1 AS `company_name`,
  1 AS `customer_name`,
  1 AS `customer_email`,
  1 AS `customer_phone`,
  1 AS `payment_channel`,
  1 AS `payment_bank_id`,
  1 AS `cancellation_reason`,
  1 AS `review_submitted` */;
SET character_set_client = @saved_cs_client;

--
-- Temporary table structure for view `v_booking_passengers`
--

DROP TABLE IF EXISTS `v_booking_passengers`;
/*!50001 DROP VIEW IF EXISTS `v_booking_passengers`*/;
SET @saved_cs_client     = @@character_set_client;
SET character_set_client = utf8;
/*!50001 CREATE VIEW `v_booking_passengers` AS SELECT
 1 AS `booking_passenger_id`,
  1 AS `booking_id`,
  1 AS `passenger_id`,
  1 AS `full_name_ar`,
  1 AS `gender`,
  1 AS `phone_country_code`,
  1 AS `phone`,
  1 AS `passport_number`,
  1 AS `birth_date`,
  1 AS `birth_place`,
  1 AS `passport_issue_date`,
  1 AS `passport_issue_place`,
  1 AS `seat_code`,
  1 AS `booking_seat_id`,
  1 AS `bus_seat_id` */;
SET character_set_client = @saved_cs_client;

--
-- Temporary table structure for view `v_booking_segments`
--

DROP TABLE IF EXISTS `v_booking_segments`;
/*!50001 DROP VIEW IF EXISTS `v_booking_segments`*/;
SET @saved_cs_client     = @@character_set_client;
SET character_set_client = utf8;
/*!50001 CREATE VIEW `v_booking_segments` AS SELECT
 1 AS `id`,
  1 AS `booking_id`,
  1 AS `route_segment_id`,
  1 AS `origin_name_ar`,
  1 AS `destination_name_ar`,
  1 AS `company_unit_amount`,
  1 AS `unit_amount`,
  1 AS `origin_city_id`,
  1 AS `destination_city_id`,
  1 AS `origin_station_address`,
  1 AS `origin_station_latitude`,
  1 AS `origin_station_longitude`,
  1 AS `destination_station_address`,
  1 AS `destination_station_latitude`,
  1 AS `destination_station_longitude` */;
SET character_set_client = @saved_cs_client;

--
-- Temporary table structure for view `v_booking_tickets`
--

DROP TABLE IF EXISTS `v_booking_tickets`;
/*!50001 DROP VIEW IF EXISTS `v_booking_tickets`*/;
SET @saved_cs_client     = @@character_set_client;
SET character_set_client = utf8;
/*!50001 CREATE VIEW `v_booking_tickets` AS SELECT
 1 AS `id`,
  1 AS `booking_id`,
  1 AS `ticket_number`,
  1 AS `status`,
  1 AS `amount`,
  1 AS `issued_at`,
  1 AS `seat_code` */;
SET character_set_client = @saved_cs_client;

--
-- Temporary table structure for view `v_company_accounts`
--

DROP TABLE IF EXISTS `v_company_accounts`;
/*!50001 DROP VIEW IF EXISTS `v_company_accounts`*/;
SET @saved_cs_client     = @@character_set_client;
SET character_set_client = utf8;
/*!50001 CREATE VIEW `v_company_accounts` AS SELECT
 1 AS `id`,
  1 AS `company_id`,
  1 AS `account_code`,
  1 AS `name_ar`,
  1 AS `account_type`,
  1 AS `current_balance`,
  1 AS `is_active`,
  1 AS `currency_id`,
  1 AS `currency_code`,
  1 AS `currency_name`,
  1 AS `currency_symbol` */;
SET character_set_client = @saved_cs_client;

--
-- Temporary table structure for view `v_company_books_base`
--

DROP TABLE IF EXISTS `v_company_books_base`;
/*!50001 DROP VIEW IF EXISTS `v_company_books_base`*/;
SET @saved_cs_client     = @@character_set_client;
SET character_set_client = utf8;
/*!50001 CREATE VIEW `v_company_books_base` AS SELECT
 1 AS `company_id`,
  1 AS `base_debit`,
  1 AS `base_credit` */;
SET character_set_client = @saved_cs_client;

--
-- Temporary table structure for view `v_company_expenses`
--

DROP TABLE IF EXISTS `v_company_expenses`;
/*!50001 DROP VIEW IF EXISTS `v_company_expenses`*/;
SET @saved_cs_client     = @@character_set_client;
SET character_set_client = utf8;
/*!50001 CREATE VIEW `v_company_expenses` AS SELECT
 1 AS `id`,
  1 AS `company_id`,
  1 AS `amount`,
  1 AS `category_ar`,
  1 AS `description_ar`,
  1 AS `expense_date`,
  1 AS `created_at`,
  1 AS `currency_code`,
  1 AS `currency_symbol`,
  1 AS `created_by` */;
SET character_set_client = @saved_cs_client;

--
-- Temporary table structure for view `v_company_finance_summary`
--

DROP TABLE IF EXISTS `v_company_finance_summary`;
/*!50001 DROP VIEW IF EXISTS `v_company_finance_summary`*/;
SET @saved_cs_client     = @@character_set_client;
SET character_set_client = utf8;
/*!50001 CREATE VIEW `v_company_finance_summary` AS SELECT
 1 AS `company_id`,
  1 AS `currency_id`,
  1 AS `account_count`,
  1 AS `total_balance`,
  1 AS `total_assets`,
  1 AS `total_liabilities` */;
SET character_set_client = @saved_cs_client;

--
-- Temporary table structure for view `v_company_transactions`
--

DROP TABLE IF EXISTS `v_company_transactions`;
/*!50001 DROP VIEW IF EXISTS `v_company_transactions`*/;
SET @saved_cs_client     = @@character_set_client;
SET character_set_client = utf8;
/*!50001 CREATE VIEW `v_company_transactions` AS SELECT
 1 AS `id`,
  1 AS `transaction_type`,
  1 AS `debit_amount`,
  1 AS `credit_amount`,
  1 AS `reference_type`,
  1 AS `reference_id`,
  1 AS `note_ar`,
  1 AS `created_at`,
  1 AS `account_id`,
  1 AS `company_id`,
  1 AS `account_code`,
  1 AS `account_name`,
  1 AS `currency_code`,
  1 AS `currency_name`,
  1 AS `currency_symbol`,
  1 AS `booking_number`,
  1 AS `booking_status`,
  1 AS `created_by` */;
SET character_set_client = @saved_cs_client;

--
-- Temporary table structure for view `v_company_vouchers`
--

DROP TABLE IF EXISTS `v_company_vouchers`;
/*!50001 DROP VIEW IF EXISTS `v_company_vouchers`*/;
SET @saved_cs_client     = @@character_set_client;
SET character_set_client = utf8;
/*!50001 CREATE VIEW `v_company_vouchers` AS SELECT
 1 AS `id`,
  1 AS `company_id`,
  1 AS `voucher_number`,
  1 AS `voucher_type`,
  1 AS `amount`,
  1 AS `party_type`,
  1 AS `party_id`,
  1 AS `party_name`,
  1 AS `payment_method`,
  1 AS `description_ar`,
  1 AS `status`,
  1 AS `created_at`,
  1 AS `posted_at`,
  1 AS `cancelled_at`,
  1 AS `currency_code`,
  1 AS `currency_symbol`,
  1 AS `account_name`,
  1 AS `created_by` */;
SET character_set_client = @saved_cs_client;

--
-- Temporary table structure for view `v_trial_balance`
--

DROP TABLE IF EXISTS `v_trial_balance`;
/*!50001 DROP VIEW IF EXISTS `v_trial_balance`*/;
SET @saved_cs_client     = @@character_set_client;
SET character_set_client = utf8;
/*!50001 CREATE VIEW `v_trial_balance` AS SELECT
 1 AS `company_id`,
  1 AS `currency_id`,
  1 AS `account_id`,
  1 AS `account_code`,
  1 AS `name_ar`,
  1 AS `account_type`,
  1 AS `current_balance`,
  1 AS `total_debit`,
  1 AS `total_credit`,
  1 AS `net_movement` */;
SET character_set_client = @saved_cs_client;

--
-- Table structure for table `visa_types`
--

DROP TABLE IF EXISTS `visa_types`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `visa_types` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `code` varchar(40) NOT NULL,
  `name_ar` varchar(120) NOT NULL,
  `name_en` varchar(120) NOT NULL DEFAULT '',
  `requires_visa_number` tinyint(1) NOT NULL DEFAULT 1,
  `is_resident` tinyint(1) NOT NULL DEFAULT 0,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `sort_order` smallint(6) NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_visa_types_code` (`code`)
) ENGINE=InnoDB AUTO_INCREMENT=59003 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `visa_types`
--

LOCK TABLES `visa_types` WRITE;
/*!40000 ALTER TABLE `visa_types` DISABLE KEYS */;
INSERT INTO `visa_types` VALUES (1,'umrah','تأشيرة عمرة','Umrah Visa',1,0,1,1,'2026-12-16 02:15:06','2026-12-16 03:45:48'),(2,'visit','تأشيرة زيارة','Visit Visa',1,0,1,2,'2026-12-16 02:15:06','2026-12-16 02:15:06'),(3,'work','تأشيرة عمل','Work Visa',1,0,1,3,'2026-12-16 02:15:06','2026-12-16 02:15:06'),(4,'resident','مقيم','Resident',0,1,1,4,'2026-12-16 02:15:06','2026-12-16 02:15:06');
/*!40000 ALTER TABLE `visa_types` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `vouchers`
--

DROP TABLE IF EXISTS `vouchers`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `vouchers` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `company_id` bigint(20) unsigned NOT NULL,
  `currency_id` bigint(20) unsigned NOT NULL,
  `account_id` bigint(20) unsigned DEFAULT NULL,
  `voucher_number` varchar(32) NOT NULL,
  `voucher_type` enum('receipt','payment') NOT NULL,
  `amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `exchange_rate` decimal(18,8) DEFAULT NULL,
  `base_amount` decimal(18,2) DEFAULT NULL,
  `party_type` enum('agent','customer','company','other') NOT NULL DEFAULT 'other',
  `party_id` bigint(20) unsigned DEFAULT NULL,
  `party_name` varchar(180) DEFAULT NULL,
  `payment_method` enum('cash','bank_transfer','wallet','card','other') NOT NULL DEFAULT 'cash',
  `bank_id` bigint(20) unsigned DEFAULT NULL,
  `booking_id` bigint(20) unsigned DEFAULT NULL,
  `description_ar` varchar(500) DEFAULT NULL,
  `status` enum('draft','posted','cancelled') NOT NULL DEFAULT 'posted',
  `created_by_user_id` bigint(20) unsigned DEFAULT NULL,
  `posted_at` datetime DEFAULT NULL,
  `cancelled_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_vouchers_company_number` (`company_id`,`voucher_number`),
  KEY `idx_vouchers_company_date` (`company_id`,`created_at`),
  KEY `idx_vouchers_type_status` (`voucher_type`,`status`),
  KEY `idx_vouchers_party` (`party_type`,`party_id`),
  KEY `fk_vouchers_currency` (`currency_id`),
  KEY `fk_vouchers_account` (`account_id`),
  KEY `fk_vouchers_bank` (`bank_id`),
  KEY `fk_vouchers_booking` (`booking_id`),
  KEY `fk_vouchers_user` (`created_by_user_id`),
  CONSTRAINT `fk_vouchers_account` FOREIGN KEY (`account_id`) REFERENCES `accounts` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_vouchers_bank` FOREIGN KEY (`bank_id`) REFERENCES `banks` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_vouchers_booking` FOREIGN KEY (`booking_id`) REFERENCES `bookings` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_vouchers_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_vouchers_currency` FOREIGN KEY (`currency_id`) REFERENCES `currencies` (`id`),
  CONSTRAINT `fk_vouchers_user` FOREIGN KEY (`created_by_user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `vouchers`
--

LOCK TABLES `vouchers` WRITE;
/*!40000 ALTER TABLE `vouchers` DISABLE KEYS */;
INSERT INTO `vouchers` VALUES (5,2,1,17,'RCP-000001','receipt',50000.00,1.00000000,50000.00,'agent',NULL,NULL,'bank_transfer',NULL,NULL,'غهمعفبرعفف','posted',54,'2026-12-26 03:05:58',NULL,'2026-12-26 03:05:58','2026-12-26 03:05:58');
/*!40000 ALTER TABLE `vouchers` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_vouchers_fx_snapshot` BEFORE INSERT ON `vouchers`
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
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Dumping events for database 'rihla'
--
/*!50106 SET @save_time_zone= @@TIME_ZONE */ ;
/*!50106 DROP EVENT IF EXISTS `ev_expire_pending_bookings` */;
DELIMITER ;;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;;
/*!50003 SET character_set_client  = utf8mb4 */ ;;
/*!50003 SET character_set_results = utf8mb4 */ ;;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;;
/*!50003 SET @saved_time_zone      = @@time_zone */ ;;
/*!50003 SET time_zone             = '+00:00' */ ;;
/*!50106 CREATE*/ /*!50117 DEFINER=`root`@`localhost`*/ /*!50106 EVENT `ev_expire_pending_bookings` ON SCHEDULE EVERY 1 MINUTE STARTS '2026-12-18 22:38:19' ON COMPLETION PRESERVE ENABLE DO CALL sp_run_expire_pending_bookings() */ ;;
/*!50003 SET time_zone             = @saved_time_zone */ ;;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;;
/*!50003 SET character_set_client  = @saved_cs_client */ ;;
/*!50003 SET character_set_results = @saved_cs_results */ ;;
/*!50003 SET collation_connection  = @saved_col_connection */ ;;
/*!50106 DROP EVENT IF EXISTS `ev_otp_cleanup_payloads` */;;
DELIMITER ;;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;;
/*!50003 SET character_set_client  = utf8mb4 */ ;;
/*!50003 SET character_set_results = utf8mb4 */ ;;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;;
/*!50003 SET @saved_time_zone      = @@time_zone */ ;;
/*!50003 SET time_zone             = '+00:00' */ ;;
/*!50106 CREATE*/ /*!50117 DEFINER=`root`@`localhost`*/ /*!50106 EVENT `ev_otp_cleanup_payloads` ON SCHEDULE EVERY 1 HOUR STARTS '2026-12-18 22:43:38' ON COMPLETION PRESERVE ENABLE DO CALL sp_otp_cleanup_payloads() */ ;;
/*!50003 SET time_zone             = @saved_time_zone */ ;;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;;
/*!50003 SET character_set_client  = @saved_cs_client */ ;;
/*!50003 SET character_set_results = @saved_cs_results */ ;;
/*!50003 SET collation_connection  = @saved_col_connection */ ;;
/*!50106 DROP EVENT IF EXISTS `ev_trips_close_booking_window` */;;
DELIMITER ;;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;;
/*!50003 SET character_set_client  = utf8mb4 */ ;;
/*!50003 SET character_set_results = utf8mb4 */ ;;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;;
/*!50003 SET @saved_time_zone      = @@time_zone */ ;;
/*!50003 SET time_zone             = '+00:00' */ ;;
/*!50106 CREATE*/ /*!50117 DEFINER=`root`@`localhost`*/ /*!50106 EVENT `ev_trips_close_booking_window` ON SCHEDULE EVERY 5 MINUTE STARTS '2026-12-18 22:38:19' ON COMPLETION PRESERVE ENABLE DO BEGIN
    UPDATE trips
       SET status = 'open'
     WHERE status = 'scheduled'
       AND (booking_open_at IS NULL OR booking_open_at <= NOW())
       AND (booking_close_at IS NULL OR booking_close_at > NOW())
       AND departure_at > NOW();
END */ ;;
/*!50003 SET time_zone             = @saved_time_zone */ ;;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;;
/*!50003 SET character_set_client  = @saved_cs_client */ ;;
/*!50003 SET character_set_results = @saved_cs_results */ ;;
/*!50003 SET collation_connection  = @saved_col_connection */ ;;
DELIMITER ;
/*!50106 SET TIME_ZONE= @save_time_zone */ ;

--
-- Dumping routines for database 'rihla'
--
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
/*!50003 DROP FUNCTION IF EXISTS `fn_account_ensure` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` FUNCTION `fn_account_ensure`(`p_company_id` BIGINT UNSIGNED, `p_currency_id` BIGINT UNSIGNED, `p_code` VARCHAR(64), `p_name_ar` VARCHAR(160), `p_type` VARCHAR(16)) RETURNS bigint(20) unsigned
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
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
/*!50003 DROP FUNCTION IF EXISTS `fn_company_exchange_rate` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` FUNCTION `fn_company_exchange_rate`(p_company_id BIGINT UNSIGNED,
    p_currency_id BIGINT UNSIGNED) RETURNS decimal(18,8)
    READS SQL DATA
BEGIN
    DECLARE v_base BIGINT UNSIGNED DEFAULT NULL;
    DECLARE v_rate DECIMAL(18,8) DEFAULT NULL;

    
    IF p_company_id IS NULL OR p_currency_id IS NULL THEN
        RETURN NULL;
    END IF;

    SELECT `base_currency_id` INTO v_base FROM `companies` WHERE `id` = p_company_id LIMIT 1;
    IF v_base IS NULL THEN
        RETURN NULL;
    END IF;

    
    IF v_base = p_currency_id THEN
        RETURN 1.00000000;
    END IF;

    SELECT `exchange_rate` INTO v_rate
      FROM `company_currencies`
     WHERE `company_id` = p_company_id AND `currency_id` = p_currency_id
     LIMIT 1;

    
    IF v_rate IS NULL OR v_rate <= 0 THEN
        RETURN NULL;
    END IF;

    RETURN v_rate;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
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
CREATE DEFINER=`root`@`localhost` FUNCTION `fn_generate_reference`(`p_prefix` CHAR(2)) RETURNS varchar(32) CHARSET utf8mb4 COLLATE utf8mb4_general_ci
    MODIFIES SQL DATA
BEGIN
    DECLARE v_seq BIGINT UNSIGNED DEFAULT 0;
    DECLARE v_ref VARCHAR(32);
    DECLARE v_guard INT DEFAULT 0;

    WHILE v_guard < 50 DO
        SET v_guard = v_guard + 1;

        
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

    
    RETURN CONCAT(p_prefix, '-', YEAR(NOW()), '-', LPAD(FLOOR(1 + RAND() * 999999), 6, '0'));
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
CREATE DEFINER=`root`@`localhost` FUNCTION `fn_user_agent_id`(`p_user_id` BIGINT UNSIGNED) RETURNS bigint(20) unsigned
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
CREATE DEFINER=`root`@`localhost` FUNCTION `fn_user_can_view_internal_financials`(`p_user_id` BIGINT UNSIGNED) RETURNS tinyint(1)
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
CREATE DEFINER=`root`@`localhost` FUNCTION `fn_user_company_id`(`p_user_id` BIGINT UNSIGNED) RETURNS bigint(20) unsigned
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
CREATE DEFINER=`root`@`localhost` FUNCTION `fn_user_customer_id`(`p_user_id` BIGINT UNSIGNED) RETURNS bigint(20) unsigned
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
CREATE DEFINER=`root`@`localhost` FUNCTION `fn_user_has_permission`(`p_user_id` BIGINT UNSIGNED, `p_code` VARCHAR(100)) RETURNS tinyint(1)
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
CREATE DEFINER=`root`@`localhost` FUNCTION `fn_user_is_super_admin`(`p_user_id` BIGINT UNSIGNED) RETURNS tinyint(1)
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
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_account_post_entry` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_account_post_entry`(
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

    
    SET v_rate = fn_company_exchange_rate(p_company_id, p_currency_id);
    IF v_rate IS NULL THEN
        SET p_error = 'EXCHANGE_RATE_MISSING|لا يوجد سعر صرف صالح لهذه العملة، لا يمكن ترحيل القيد.';
        LEAVE proc_main;
    END IF;
    SET v_base = ROUND(p_amount * v_rate, 2);

    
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
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_account_record_booking_payment`(IN `p_booking_id` BIGINT UNSIGNED, IN `p_payment_id` BIGINT UNSIGNED, IN `p_actor_user_id` BIGINT UNSIGNED)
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

    
    IF v_company IS NOT NULL AND v_currency IS NOT NULL AND v_amount IS NOT NULL THEN
        CALL sp_account_post_entry(
            v_company, v_currency,
            'customer_collections', 'متحصلات العملاء', 'asset',
            'service_revenue', 'إيرادات الخدمة', 'income',
            v_amount, 'booking_payment_received', 'payment', p_payment_id,
            CONCAT('استلام دفعة الحجز ', IFNULL(v_booking_number, '')), p_actor_user_id,
            v_debit_tx, v_credit_tx, v_post_error);
        
    END IF;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_account_reverse_booking` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_account_reverse_booking`(IN `p_booking_id` BIGINT UNSIGNED, IN `p_actor_user_id` BIGINT UNSIGNED, IN `p_reason` VARCHAR(500), OUT `p_reversed_count` INT, OUT `p_error` VARCHAR(500))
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
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_account_reverse_by_reference` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_account_reverse_by_reference`(IN `p_reference_type` VARCHAR(64), IN `p_reference_id` BIGINT UNSIGNED, IN `p_actor_user_id` BIGINT UNSIGNED, IN `p_reason` VARCHAR(500), OUT `p_reversed_count` INT, OUT `p_error` VARCHAR(500))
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
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_account_reverse_transaction` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_account_reverse_transaction`(IN `p_transaction_id` BIGINT UNSIGNED, IN `p_actor_user_id` BIGINT UNSIGNED, IN `p_reason` VARCHAR(500), OUT `p_reversal_id` BIGINT UNSIGNED, OUT `p_error` VARCHAR(500))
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

    
    UPDATE accounts
       SET current_balance = current_balance - (v_debit - v_credit)
     WHERE id = v_account;

    UPDATE account_transactions SET reversed_at = NOW() WHERE id = p_transaction_id;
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
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_agent_wallet_charge`(IN `p_booking_id` BIGINT UNSIGNED, IN `p_actor_user_id` BIGINT UNSIGNED, OUT `p_error` VARCHAR(500))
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

    
    SET v_already_charged = 0;
    SELECT COUNT(*) INTO v_already_charged
      FROM agent_wallet_transactions
     WHERE booking_id = p_booking_id
       AND transaction_type IN ('booking','credit_usage')
       AND reversal_of_transaction_id IS NULL;

    IF v_already_charged > 0 THEN
        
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
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_agent_wallet_settle`(IN `p_booking_id` BIGINT UNSIGNED, IN `p_amount` DECIMAL(14,2), IN `p_direction` VARCHAR(16), IN `p_reason` VARCHAR(500), IN `p_actor_user_id` BIGINT UNSIGNED, OUT `p_applied` TINYINT, OUT `p_error` VARCHAR(500))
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
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_api_token_touch` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_api_token_touch`(IN `p_token_hash` CHAR(64))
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
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_audit_log`(IN `p_user_id` BIGINT UNSIGNED, IN `p_company_id` BIGINT UNSIGNED, IN `p_action` VARCHAR(100), IN `p_entity_type` VARCHAR(100), IN `p_entity_id` BIGINT UNSIGNED, IN `p_old_values` LONGTEXT, IN `p_new_values` LONGTEXT)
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
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_booking_close`(IN `p_booking_id` BIGINT UNSIGNED, IN `p_actor_user_id` BIGINT UNSIGNED, IN `p_new_status` VARCHAR(20), IN `p_reason` VARCHAR(500), IN `p_notification_type` VARCHAR(64), IN `p_title` VARCHAR(180), OUT `p_error` VARCHAR(500))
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
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_booking_confirm`(IN `p_booking_id` BIGINT UNSIGNED, IN `p_actor_user_id` BIGINT UNSIGNED, OUT `p_error` VARCHAR(500))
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
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_booking_create`(IN `p_actor_user_id` BIGINT UNSIGNED, IN `p_trip_id` BIGINT UNSIGNED, IN `p_segment_id` BIGINT UNSIGNED, IN `p_seats_json` LONGTEXT, IN `p_passengers_json` LONGTEXT, IN `p_payment_channel` VARCHAR(32), IN `p_bank_id` BIGINT UNSIGNED, IN `p_reference_number` VARCHAR(128), IN `p_discount_amount` DECIMAL(14,2), OUT `p_booking_id` BIGINT UNSIGNED, OUT `p_error` VARCHAR(500))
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

    
    SET v_commission_original = v_commission;
    SET v_discount = ROUND(GREATEST(0, IFNULL(p_discount_amount, 0)), 2);
    IF v_discount > 0 THEN
        IF v_agent_id IS NULL THEN
            SET p_error = 'VALIDATION_ERROR|الخصم متاح لحجوزات الوكلاء فقط.';
            LEAVE proc_main;
        END IF;
        
        IF v_discount > GREATEST(0, v_commission_original) + 0.0001
           AND fn_user_is_super_admin(p_actor_user_id) <> 1 THEN
            SET p_error = 'DISCOUNT_EXCEEDS_COMMISSION|لا يمكن أن يتجاوز خصم الوكيل عمولته.';
            LEAVE proc_main;
        END IF;
        SET v_grand_total = ROUND(v_grand_total - v_discount, 2);
    END IF;
    SET v_commission = GREATEST(0, ROUND(v_commission_original - v_discount, 2));
    SET v_company_payable = ROUND(v_company_cost, 2);
    
    SET v_platform_commission = ROUND(v_gross - v_commission_original, 2);
    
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
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_booking_delete`(IN `p_booking_id` BIGINT UNSIGNED, IN `p_actor_user_id` BIGINT UNSIGNED, OUT `p_error` VARCHAR(500))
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

    
    UPDATE tickets SET status = 'void' WHERE booking_id = p_booking_id AND status <> 'void';

    
    UPDATE bookings
       SET status = 'deleted',
           deleted_at = NOW(),
           deleted_by_user_id = p_actor_user_id
     WHERE id = p_booking_id;

    CALL sp_audit_log(p_actor_user_id, v_company, 'booking_deleted', 'booking', p_booking_id,
                      JSON_OBJECT('booking_number', v_booking_number, 'status', v_status,
                                  'total_amount', v_total, 'agent_id', v_agent),
                      JSON_OBJECT('status', 'deleted'));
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
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_booking_expire_pending`(OUT `p_expired_count` INT, OUT `p_error` VARCHAR(500))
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
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_booking_issue_tickets`(IN `p_booking_id` BIGINT UNSIGNED, IN `p_actor_user_id` BIGINT UNSIGNED)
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
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_booking_receive_payment`(IN `p_booking_id` BIGINT UNSIGNED, IN `p_actor_user_id` BIGINT UNSIGNED, IN `p_reference_number` VARCHAR(128), OUT `p_error` VARCHAR(500))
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
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_booking_update_passengers`(IN `p_booking_id` BIGINT UNSIGNED, IN `p_actor_user_id` BIGINT UNSIGNED, IN `p_passengers_json` LONGTEXT, OUT `p_error` VARCHAR(500))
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
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_company_finance_settings_update`(IN `p_actor_user_id` BIGINT UNSIGNED, IN `p_company_id` BIGINT UNSIGNED, IN `p_settlement_days` INT, IN `p_payment_due_days` INT, IN `p_credit_limit` DECIMAL(14,2), IN `p_allow_agent_credit` TINYINT, IN `p_notes` VARCHAR(500), OUT `p_error` VARCHAR(500))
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
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_expense_create`(IN `p_actor_user_id` BIGINT UNSIGNED, IN `p_company_id` BIGINT UNSIGNED, IN `p_currency_id` BIGINT UNSIGNED, IN `p_amount` DECIMAL(14,2), IN `p_category` VARCHAR(160), IN `p_description` VARCHAR(500), IN `p_expense_date` DATE, IN `p_account_id` BIGINT UNSIGNED, OUT `p_expense_id` BIGINT UNSIGNED, OUT `p_error` VARCHAR(500))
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
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_expense_reverse` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_expense_reverse`(IN `p_expense_id` BIGINT UNSIGNED, IN `p_actor_user_id` BIGINT UNSIGNED, IN `p_reason` VARCHAR(500), OUT `p_error` VARCHAR(500))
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
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_invoice_issue_for_payment`(IN `p_payment_id` BIGINT UNSIGNED, OUT `p_invoice_id` BIGINT UNSIGNED, OUT `p_error` VARCHAR(500))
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
/*!50003 DROP PROCEDURE IF EXISTS `sp_legacy_settlement_apply` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_legacy_settlement_apply`()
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
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_notify_booking_managers`(IN `p_company_id` BIGINT UNSIGNED, IN `p_title` VARCHAR(180), IN `p_body` VARCHAR(500), IN `p_reference_id` BIGINT UNSIGNED, IN `p_exclude_user_id` BIGINT UNSIGNED, IN `p_type` VARCHAR(64), IN `p_reference_type` VARCHAR(64))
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
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_notify_user`(IN `p_user_id` BIGINT UNSIGNED, IN `p_company_id` BIGINT UNSIGNED, IN `p_type` VARCHAR(64), IN `p_title` VARCHAR(180), IN `p_body` VARCHAR(500), IN `p_reference_type` VARCHAR(64), IN `p_reference_id` BIGINT UNSIGNED)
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
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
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
    START TRANSACTION;
    DELETE FROM otp_registration_payloads
     WHERE challenge_id IN (
            SELECT challenge_id FROM otp_challenges
             WHERE status IN ('expired','failed','locked')
               AND created_at < NOW() - INTERVAL 1 HOUR
     );
    COMMIT;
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

    START TRANSACTION;
    CALL sp_booking_expire_pending(v_count, v_error);
    COMMIT;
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
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_voucher_cancel`(IN `p_voucher_id` BIGINT UNSIGNED, IN `p_actor_user_id` BIGINT UNSIGNED, OUT `p_error` VARCHAR(500))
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

    
    CALL sp_account_reverse_by_reference('voucher', p_voucher_id, p_actor_user_id, 'إلغاء سند', v_count, v_rev_error);
    IF v_rev_error IS NOT NULL THEN
        SET p_error = v_rev_error;
        LEAVE proc_main;
    END IF;

    UPDATE vouchers SET status = 'cancelled', cancelled_at = NOW() WHERE id = p_voucher_id;
    CALL sp_audit_log(p_actor_user_id, v_company, 'voucher_cancelled', 'voucher', p_voucher_id, NULL,
                      JSON_OBJECT('reversed_entries', v_count));
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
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

    
    IF p_account_id IS NOT NULL THEN
        SELECT account_code, name_ar, account_type
          INTO v_pay_code, v_pay_name, v_pay_type
          FROM accounts WHERE id = p_account_id AND company_id = p_company_id LIMIT 1;
    END IF;

    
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
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Current Database: `rihla`
--

USE `rihla`;

--
-- Final view structure for view `v_accounting_integrity`
--

/*!50001 DROP VIEW IF EXISTS `v_accounting_integrity`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_general_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `v_accounting_integrity` AS select 'BOOKS_BALANCE' AS `issue_code`,'فرق المدين والدائن في دفتر الحسابات' AS `issue_title`,(select coalesce(sum(`account_transactions`.`debit_amount`),0) - coalesce(sum(`account_transactions`.`credit_amount`),0) from `account_transactions`) AS `metric`,case when abs((select coalesce(sum(`account_transactions`.`debit_amount`),0) - coalesce(sum(`account_transactions`.`credit_amount`),0) from `account_transactions`)) > 0.009 then 'critical' else 'ok' end AS `severity` union all select 'DELETED_BOOKING_OPEN_ENTRIES' AS `DELETED_BOOKING_OPEN_ENTRIES`,'حركات دفتر لم تُعكس لحجوزات محذوفة' AS `حركات دفتر لم تُعكس لحجوزات محذوفة`,count(0) AS `COUNT(*)`,case when count(0) > 0 then 'critical' else 'ok' end AS `CASE WHEN COUNT(*) > 0 THEN 'critical' ELSE 'ok' END` from (`account_transactions` `tx` join `bookings` `b` on(`b`.`id` = `tx`.`booking_id`)) where `b`.`status` = 'deleted' and `tx`.`reversed_at` is null and `tx`.`is_reversal` = 0 union all select 'DUPLICATE_ENTRY_KEY' AS `DUPLICATE_ENTRY_KEY`,'مفاتيح قيد مكررة (احتمال ترحيل مزدوج)' AS `مفاتيح قيد مكررة (احتمال ترحيل مزدوج)`,count(0) AS `COUNT(*)`,case when count(0) > 0 then 'warning' else 'ok' end AS `CASE WHEN COUNT(*) > 0 THEN 'warning' ELSE 'ok' END` from (select `account_transactions`.`entry_key` AS `entry_key` from `account_transactions` where `account_transactions`.`entry_key` is not null group by `account_transactions`.`entry_key` having count(0) > 1) `d` union all select 'REVERSAL_MISMATCH' AS `REVERSAL_MISMATCH`,'قيود عكسية بلا قيد أصلي' AS `قيود عكسية بلا قيد أصلي`,count(0) AS `COUNT(*)`,case when count(0) > 0 then 'warning' else 'ok' end AS `CASE WHEN COUNT(*) > 0 THEN 'warning' ELSE 'ok' END` from `account_transactions` `r` where `r`.`is_reversal` = 1 and (`r`.`reversal_of_id` is null or !exists(select 1 from `account_transactions` `o` where `o`.`id` = `r`.`reversal_of_id` limit 1)) */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `v_agent_bookings_commission`
--

/*!50001 DROP VIEW IF EXISTS `v_agent_bookings_commission`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_general_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `v_agent_bookings_commission` AS select `ac`.`id` AS `id`,`ac`.`agent_id` AS `agent_id`,`ac`.`booking_id` AS `booking_id`,`ac`.`currency_id` AS `currency_id`,`ac`.`commission_type` AS `commission_type`,`ac`.`rate_value` AS `rate_value`,`ac`.`amount` AS `amount`,`ac`.`status` AS `status`,`ac`.`created_at` AS `created_at`,`b`.`booking_number` AS `booking_number`,`b`.`company_id` AS `company_id`,`b`.`total_amount` AS `total_amount`,`b`.`status` AS `booking_status` from (`agent_commissions` `ac` join `bookings` `b` on(`b`.`id` = `ac`.`booking_id`)) */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `v_agent_wallet_overview`
--

/*!50001 DROP VIEW IF EXISTS `v_agent_wallet_overview`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_general_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `v_agent_wallet_overview` AS select `w`.`id` AS `wallet_id`,`w`.`agent_id` AS `agent_id`,`w`.`currency_id` AS `currency_id`,`w`.`balance` AS `balance`,`w`.`credit_limit` AS `credit_limit`,`w`.`used_debt` AS `used_debt`,`w`.`minimum_balance` AS `minimum_balance`,`w`.`updated_at` AS `updated_at`,`a`.`company_id` AS `company_id`,`a`.`user_id` AS `user_id`,`a`.`agent_code` AS `agent_code`,`a`.`commission_type` AS `commission_type`,`a`.`commission_value` AS `commission_value`,`a`.`status` AS `agent_status`,`a`.`credit_enabled` AS `credit_enabled`,`a`.`block_at_minimum_balance` AS `block_at_minimum_balance`,`u`.`full_name` AS `agent_name`,`u`.`phone` AS `agent_phone`,`u`.`email` AS `agent_email`,`c`.`code` AS `currency_code`,`c`.`symbol_ar` AS `currency_symbol`,greatest(0,`w`.`balance` - if(`a`.`block_at_minimum_balance` = 1,`w`.`minimum_balance`,0)) + if(`a`.`credit_enabled` = 1,greatest(0,`w`.`credit_limit` - `w`.`used_debt`),0) AS `available_amount` from (((`agent_wallets` `w` join `agents` `a` on(`a`.`id` = `w`.`agent_id`)) join `users` `u` on(`u`.`id` = `a`.`user_id`)) join `currencies` `c` on(`c`.`id` = `w`.`currency_id`)) */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `v_booking_details`
--

/*!50001 DROP VIEW IF EXISTS `v_booking_details`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_general_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `v_booking_details` AS select `b`.`id` AS `id`,`b`.`booking_number` AS `booking_number`,`b`.`company_id` AS `company_id`,`b`.`trip_id` AS `trip_id`,`b`.`customer_id` AS `customer_id`,`b`.`agent_id` AS `agent_id`,`b`.`created_by_user_id` AS `created_by_user_id`,`b`.`source` AS `source`,`b`.`currency_id` AS `currency_id`,`b`.`subtotal_amount` AS `subtotal_amount`,`b`.`discount_amount` AS `discount_amount`,`b`.`commission_amount` AS `commission_amount`,`b`.`agent_commission_type` AS `agent_commission_type`,`b`.`agent_commission_rate` AS `agent_commission_rate`,`b`.`company_cost_amount` AS `company_cost_amount`,`b`.`company_payable_amount` AS `company_payable_amount`,`b`.`platform_commission_amount` AS `platform_commission_amount`,`b`.`total_amount` AS `total_amount`,`b`.`tax_amount` AS `tax_amount`,`b`.`tax_rate` AS `tax_rate`,`b`.`tax_snapshot_json` AS `tax_snapshot_json`,`b`.`exchange_rate_used` AS `exchange_rate_used`,`b`.`status` AS `status`,`b`.`payment_status` AS `payment_status`,`b`.`held_until` AS `held_until`,`b`.`confirmed_at` AS `confirmed_at`,`b`.`rejected_at` AS `rejected_at`,`b`.`cancelled_at` AS `cancelled_at`,`b`.`cancellation_reason` AS `cancellation_reason`,`b`.`created_at` AS `created_at`,`b`.`updated_at` AS `updated_at`,`co`.`trade_name` AS `company_name`,`co`.`phone` AS `company_phone`,`co`.`email` AS `company_email`,`t`.`trip_number` AS `trip_number`,`t`.`departure_at` AS `departure_at`,`t`.`arrival_at` AS `arrival_at`,`t`.`status` AS `trip_status`,`r`.`name_ar` AS `route_name`,`cu`.`code` AS `currency_code`,`cu`.`symbol_ar` AS `currency_symbol`,`u`.`full_name` AS `customer_name`,`u`.`email` AS `customer_email`,`u`.`phone` AS `customer_phone`,(select `pay`.`payment_channel` from `payments` `pay` where `pay`.`booking_id` = `b`.`id` order by `pay`.`id` desc limit 1) AS `payment_channel`,(select `pay`.`bank_id` from `payments` `pay` where `pay`.`booking_id` = `b`.`id` order by `pay`.`id` desc limit 1) AS `payment_bank_id`,(select `bk`.`name_ar` from (`payments` `pay` join `banks` `bk` on(`bk`.`id` = `pay`.`bank_id`)) where `pay`.`booking_id` = `b`.`id` order by `pay`.`id` desc limit 1) AS `payment_bank_name`,(select `bk`.`account_number` from (`payments` `pay` join `banks` `bk` on(`bk`.`id` = `pay`.`bank_id`)) where `pay`.`booking_id` = `b`.`id` order by `pay`.`id` desc limit 1) AS `payment_bank_account`,(select `pay`.`reference_number` from `payments` `pay` where `pay`.`booking_id` = `b`.`id` order by `pay`.`id` desc limit 1) AS `payment_reference_number`,(select `pay`.`receipt_image_path` from `payments` `pay` where `pay`.`booking_id` = `b`.`id` order by `pay`.`id` desc limit 1) AS `payment_receipt_image_path`,(select count(0) from `trip_reviews` `rv` where `rv`.`booking_id` = `b`.`id`) AS `review_submitted` from ((((((`bookings` `b` join `companies` `co` on(`co`.`id` = `b`.`company_id`)) join `trips` `t` on(`t`.`id` = `b`.`trip_id`)) join `routes` `r` on(`r`.`id` = `t`.`route_id`)) join `currencies` `cu` on(`cu`.`id` = `b`.`currency_id`)) left join `customers` `c` on(`c`.`id` = `b`.`customer_id`)) left join `users` `u` on(`u`.`id` = `c`.`user_id`)) */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `v_booking_list`
--

/*!50001 DROP VIEW IF EXISTS `v_booking_list`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_general_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `v_booking_list` AS select `b`.`id` AS `id`,`b`.`booking_number` AS `booking_number`,`b`.`status` AS `status`,`b`.`payment_status` AS `payment_status`,`b`.`total_amount` AS `total_amount`,`b`.`held_until` AS `held_until`,`b`.`created_at` AS `created_at`,`b`.`company_id` AS `company_id`,`b`.`trip_id` AS `trip_id`,`b`.`customer_id` AS `customer_id`,`b`.`agent_id` AS `agent_id`,`cu`.`code` AS `currency_code`,`cu`.`symbol_ar` AS `currency_symbol`,`t`.`trip_number` AS `trip_number`,`t`.`departure_at` AS `departure_at`,`co`.`trade_name` AS `company_name`,coalesce(`u`.`full_name`,(select `p0`.`full_name_ar` from (`booking_passengers` `bp0` join `passengers` `p0` on(`p0`.`id` = `bp0`.`passenger_id`)) where `bp0`.`booking_id` = `b`.`id` order by `bp0`.`id` limit 1)) AS `customer_name`,`u`.`email` AS `customer_email`,coalesce(`u`.`phone`,(select `p1`.`phone` from (`booking_passengers` `bp1` join `passengers` `p1` on(`p1`.`id` = `bp1`.`passenger_id`)) where `bp1`.`booking_id` = `b`.`id` order by `bp1`.`id` limit 1)) AS `customer_phone`,(select `pay`.`payment_channel` from `payments` `pay` where `pay`.`booking_id` = `b`.`id` order by `pay`.`id` desc limit 1) AS `payment_channel`,(select `pay`.`bank_id` from `payments` `pay` where `pay`.`booking_id` = `b`.`id` order by `pay`.`id` desc limit 1) AS `payment_bank_id`,`b`.`cancellation_reason` AS `cancellation_reason`,(select count(0) from `trip_reviews` `rv` where `rv`.`booking_id` = `b`.`id`) AS `review_submitted` from (((((`bookings` `b` join `currencies` `cu` on(`cu`.`id` = `b`.`currency_id`)) join `trips` `t` on(`t`.`id` = `b`.`trip_id`)) join `companies` `co` on(`co`.`id` = `b`.`company_id`)) left join `customers` `c` on(`c`.`id` = `b`.`customer_id`)) left join `users` `u` on(`u`.`id` = `c`.`user_id`)) */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `v_booking_passengers`
--

/*!50001 DROP VIEW IF EXISTS `v_booking_passengers`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_general_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `v_booking_passengers` AS select `bp`.`id` AS `booking_passenger_id`,`bp`.`booking_id` AS `booking_id`,`p`.`id` AS `passenger_id`,`p`.`full_name_ar` AS `full_name_ar`,`p`.`gender` AS `gender`,`p`.`phone_country_code` AS `phone_country_code`,`p`.`phone` AS `phone`,`p`.`passport_number` AS `passport_number`,`p`.`birth_date` AS `birth_date`,`p`.`birth_place` AS `birth_place`,`p`.`passport_issue_date` AS `passport_issue_date`,`p`.`passport_issue_place` AS `passport_issue_place`,`bs`.`seat_code` AS `seat_code`,`bks`.`id` AS `booking_seat_id`,`bks`.`bus_seat_id` AS `bus_seat_id` from (((`booking_passengers` `bp` join `passengers` `p` on(`p`.`id` = `bp`.`passenger_id`)) join `booking_seats` `bks` on(`bks`.`booking_passenger_id` = `bp`.`id`)) join `bus_seats` `bs` on(`bs`.`id` = `bks`.`bus_seat_id`)) */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `v_booking_segments`
--

/*!50001 DROP VIEW IF EXISTS `v_booking_segments`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_general_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `v_booking_segments` AS select `bs`.`id` AS `id`,`bs`.`booking_id` AS `booking_id`,`bs`.`route_segment_id` AS `route_segment_id`,`bs`.`origin_name_ar` AS `origin_name_ar`,`bs`.`destination_name_ar` AS `destination_name_ar`,`bs`.`company_unit_amount` AS `company_unit_amount`,`bs`.`unit_amount` AS `unit_amount`,`ost`.`city_id` AS `origin_city_id`,`dst`.`city_id` AS `destination_city_id`,`ost`.`address` AS `origin_station_address`,`ost`.`latitude` AS `origin_station_latitude`,`ost`.`longitude` AS `origin_station_longitude`,`dst`.`address` AS `destination_station_address`,`dst`.`latitude` AS `destination_station_latitude`,`dst`.`longitude` AS `destination_station_longitude` from (((((`booking_segments` `bs` left join `route_segments` `rs` on(`rs`.`id` = `bs`.`route_segment_id`)) left join `route_stops` `ros` on(`ros`.`id` = `rs`.`origin_stop_id`)) left join `route_stops` `rds` on(`rds`.`id` = `rs`.`destination_stop_id`)) left join `stations` `ost` on(`ost`.`id` = `ros`.`station_id`)) left join `stations` `dst` on(`dst`.`id` = `rds`.`station_id`)) */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `v_booking_tickets`
--

/*!50001 DROP VIEW IF EXISTS `v_booking_tickets`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_general_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `v_booking_tickets` AS select `tk`.`id` AS `id`,`tk`.`booking_id` AS `booking_id`,`tk`.`ticket_number` AS `ticket_number`,`tk`.`status` AS `status`,`tk`.`amount` AS `amount`,`tk`.`issued_at` AS `issued_at`,`bs`.`seat_code` AS `seat_code` from ((`tickets` `tk` join `booking_seats` `bks` on(`bks`.`id` = `tk`.`booking_seat_id`)) join `bus_seats` `bs` on(`bs`.`id` = `bks`.`bus_seat_id`)) */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `v_company_accounts`
--

/*!50001 DROP VIEW IF EXISTS `v_company_accounts`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_general_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `v_company_accounts` AS select `a`.`id` AS `id`,`a`.`company_id` AS `company_id`,`a`.`account_code` AS `account_code`,`a`.`name_ar` AS `name_ar`,`a`.`account_type` AS `account_type`,`a`.`current_balance` AS `current_balance`,`a`.`is_active` AS `is_active`,`c`.`id` AS `currency_id`,`c`.`code` AS `currency_code`,`c`.`name_ar` AS `currency_name`,`c`.`symbol_ar` AS `currency_symbol` from (`accounts` `a` join `currencies` `c` on(`c`.`id` = `a`.`currency_id`)) */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `v_company_books_base`
--

/*!50001 DROP VIEW IF EXISTS `v_company_books_base`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_general_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `v_company_books_base` AS select `a`.`company_id` AS `company_id`,round(coalesce(sum(case when `tx`.`debit_amount` > 0 then coalesce(`tx`.`base_amount`,`tx`.`debit_amount` * coalesce(`cc`.`exchange_rate`,1)) else 0 end),0),2) AS `base_debit`,round(coalesce(sum(case when `tx`.`credit_amount` > 0 then coalesce(`tx`.`base_amount`,`tx`.`credit_amount` * coalesce(`cc`.`exchange_rate`,1)) else 0 end),0),2) AS `base_credit` from ((`accounts` `a` left join `account_transactions` `tx` on(`tx`.`account_id` = `a`.`id`)) left join `company_currencies` `cc` on(`cc`.`company_id` = `a`.`company_id` and `cc`.`currency_id` = `a`.`currency_id`)) group by `a`.`company_id` */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `v_company_expenses`
--

/*!50001 DROP VIEW IF EXISTS `v_company_expenses`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_general_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `v_company_expenses` AS select `e`.`id` AS `id`,`e`.`company_id` AS `company_id`,`e`.`amount` AS `amount`,`e`.`category_ar` AS `category_ar`,`e`.`description_ar` AS `description_ar`,`e`.`expense_date` AS `expense_date`,`e`.`created_at` AS `created_at`,`c`.`code` AS `currency_code`,`c`.`symbol_ar` AS `currency_symbol`,`u`.`full_name` AS `created_by` from ((`expenses` `e` join `currencies` `c` on(`c`.`id` = `e`.`currency_id`)) left join `users` `u` on(`u`.`id` = `e`.`recorded_by_user_id`)) */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `v_company_finance_summary`
--

/*!50001 DROP VIEW IF EXISTS `v_company_finance_summary`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_general_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `v_company_finance_summary` AS select `a`.`company_id` AS `company_id`,`a`.`currency_id` AS `currency_id`,count(0) AS `account_count`,sum(`a`.`current_balance`) AS `total_balance`,sum(if(`a`.`account_type` = 'asset',`a`.`current_balance`,0)) AS `total_assets`,sum(if(`a`.`account_type` = 'liability',`a`.`current_balance`,0)) AS `total_liabilities` from `accounts` `a` group by `a`.`company_id`,`a`.`currency_id` */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `v_company_transactions`
--

/*!50001 DROP VIEW IF EXISTS `v_company_transactions`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_general_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `v_company_transactions` AS select `tx`.`id` AS `id`,`tx`.`transaction_type` AS `transaction_type`,`tx`.`debit_amount` AS `debit_amount`,`tx`.`credit_amount` AS `credit_amount`,`tx`.`reference_type` AS `reference_type`,`tx`.`reference_id` AS `reference_id`,`tx`.`note_ar` AS `note_ar`,`tx`.`created_at` AS `created_at`,`a`.`id` AS `account_id`,`a`.`company_id` AS `company_id`,`a`.`account_code` AS `account_code`,`a`.`name_ar` AS `account_name`,`c`.`code` AS `currency_code`,`c`.`name_ar` AS `currency_name`,`c`.`symbol_ar` AS `currency_symbol`,`b`.`booking_number` AS `booking_number`,`b`.`status` AS `booking_status`,`u`.`full_name` AS `created_by` from ((((`account_transactions` `tx` join `accounts` `a` on(`a`.`id` = `tx`.`account_id`)) join `currencies` `c` on(`c`.`id` = `a`.`currency_id`)) left join `bookings` `b` on(`b`.`id` = `tx`.`booking_id`)) left join `users` `u` on(`u`.`id` = `tx`.`created_by_user_id`)) */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `v_company_vouchers`
--

/*!50001 DROP VIEW IF EXISTS `v_company_vouchers`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_general_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `v_company_vouchers` AS select `v`.`id` AS `id`,`v`.`company_id` AS `company_id`,`v`.`voucher_number` AS `voucher_number`,`v`.`voucher_type` AS `voucher_type`,`v`.`amount` AS `amount`,`v`.`party_type` AS `party_type`,`v`.`party_id` AS `party_id`,`v`.`party_name` AS `party_name`,`v`.`payment_method` AS `payment_method`,`v`.`description_ar` AS `description_ar`,`v`.`status` AS `status`,`v`.`created_at` AS `created_at`,`v`.`posted_at` AS `posted_at`,`v`.`cancelled_at` AS `cancelled_at`,`c`.`code` AS `currency_code`,`c`.`symbol_ar` AS `currency_symbol`,`a`.`name_ar` AS `account_name`,`u`.`full_name` AS `created_by` from (((`vouchers` `v` join `currencies` `c` on(`c`.`id` = `v`.`currency_id`)) left join `accounts` `a` on(`a`.`id` = `v`.`account_id`)) left join `users` `u` on(`u`.`id` = `v`.`created_by_user_id`)) */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `v_trial_balance`
--

/*!50001 DROP VIEW IF EXISTS `v_trial_balance`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_general_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `v_trial_balance` AS select `a`.`company_id` AS `company_id`,`a`.`currency_id` AS `currency_id`,`a`.`id` AS `account_id`,`a`.`account_code` AS `account_code`,`a`.`name_ar` AS `name_ar`,`a`.`account_type` AS `account_type`,`a`.`current_balance` AS `current_balance`,coalesce(sum(`tx`.`debit_amount`),0) AS `total_debit`,coalesce(sum(`tx`.`credit_amount`),0) AS `total_credit`,coalesce(sum(`tx`.`debit_amount`),0) - coalesce(sum(`tx`.`credit_amount`),0) AS `net_movement` from (`accounts` `a` left join `account_transactions` `tx` on(`tx`.`account_id` = `a`.`id`)) group by `a`.`id`,`a`.`company_id`,`a`.`currency_id`,`a`.`account_code`,`a`.`name_ar`,`a`.`account_type`,`a`.`current_balance` */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;

-- Dump completed on 2026-12-29  2:11:53
