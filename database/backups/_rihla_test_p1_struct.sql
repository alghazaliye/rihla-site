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
) ENGINE=InnoDB AUTO_INCREMENT=48 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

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
) ENGINE=InnoDB AUTO_INCREMENT=17 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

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
  `status` enum('pending','payable','paid','cancelled') NOT NULL DEFAULT 'pending',
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_agent_commission_booking` (`agent_id`,`booking_id`),
  KEY `fk_agent_commissions_booking` (`booking_id`),
  KEY `fk_agent_commissions_currency` (`currency_id`),
  CONSTRAINT `fk_agent_commissions_agent` FOREIGN KEY (`agent_id`) REFERENCES `agents` (`id`),
  CONSTRAINT `fk_agent_commissions_booking` FOREIGN KEY (`booking_id`) REFERENCES `bookings` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_agent_commissions_currency` FOREIGN KEY (`currency_id`) REFERENCES `currencies` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=8 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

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
) ENGINE=InnoDB AUTO_INCREMENT=9 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_agent_block_after_wallet_update`
AFTER UPDATE ON `agent_wallets`
FOR EACH ROW
BEGIN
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
) ENGINE=InnoDB AUTO_INCREMENT=7 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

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
) ENGINE=InnoDB AUTO_INCREMENT=17 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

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
) ENGINE=InnoDB AUTO_INCREMENT=946 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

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
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_booking_passengers_before_insert`
BEFORE INSERT ON `booking_passengers`
FOR EACH ROW
BEGIN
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
    IF NEW.exchange_rate_used IS NULL THEN
        SET NEW.exchange_rate_used = fn_company_exchange_rate(NEW.company_id, NEW.currency_id);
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
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_bookings_before_update`
BEFORE UPDATE ON `bookings`
FOR EACH ROW
BEGIN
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
) ENGINE=InnoDB AUTO_INCREMENT=10 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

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
) ENGINE=InnoDB AUTO_INCREMENT=7 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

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
) ENGINE=InnoDB AUTO_INCREMENT=33 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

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
    IF NEW.exchange_rate IS NULL THEN
        SET NEW.exchange_rate = fn_company_exchange_rate(NEW.company_id, NEW.currency_id);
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
  KEY `idx_invoices_booking_date` (`booking_id`,`created_at`),
  KEY `fk_invoices_payment` (`payment_id`),
  KEY `fk_invoices_currency` (`currency_id`),
  CONSTRAINT `fk_invoices_booking` FOREIGN KEY (`booking_id`) REFERENCES `bookings` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_invoices_currency` FOREIGN KEY (`currency_id`) REFERENCES `currencies` (`id`),
  CONSTRAINT `fk_invoices_payment` FOREIGN KEY (`payment_id`) REFERENCES `payments` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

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
) ENGINE=InnoDB AUTO_INCREMENT=249 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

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
) ENGINE=InnoDB AUTO_INCREMENT=290 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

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
) ENGINE=InnoDB AUTO_INCREMENT=89 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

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
) ENGINE=InnoDB AUTO_INCREMENT=56 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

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
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_passengers_before_update`
BEFORE UPDATE ON `passengers`
FOR EACH ROW
BEGIN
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
    IF NEW.exchange_rate IS NULL THEN
        SELECT b.company_id INTO v_company FROM bookings b WHERE b.id = NEW.booking_id LIMIT 1;
        SET NEW.exchange_rate = fn_company_exchange_rate(v_company, NEW.currency_id);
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
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_payments_after_update`
AFTER UPDATE ON `payments`
FOR EACH ROW
BEGIN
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
) ENGINE=InnoDB AUTO_INCREMENT=1253961 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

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
  KEY `fk_refunds_payment` (`payment_id`),
  KEY `fk_refunds_currency` (`currency_id`),
  KEY `fk_refunds_approver` (`approved_by_user_id`),
  CONSTRAINT `fk_refunds_approver` FOREIGN KEY (`approved_by_user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_refunds_currency` FOREIGN KEY (`currency_id`) REFERENCES `currencies` (`id`),
  CONSTRAINT `fk_refunds_payment` FOREIGN KEY (`payment_id`) REFERENCES `payments` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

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
) ENGINE=InnoDB AUTO_INCREMENT=124814 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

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
  PRIMARY KEY (`id`),
  CONSTRAINT `chk_site_password_min_length` CHECK (`password_min_length` between 0 and 64)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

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
) ENGINE=InnoDB AUTO_INCREMENT=4724 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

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
) ENGINE=InnoDB AUTO_INCREMENT=154 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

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
) ENGINE=InnoDB AUTO_INCREMENT=76 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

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
) ENGINE=InnoDB AUTO_INCREMENT=152 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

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
) ENGINE=InnoDB AUTO_INCREMENT=53 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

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
) ENGINE=InnoDB AUTO_INCREMENT=148 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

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
  UNIQUE KEY `phone` (`phone`)
) ENGINE=InnoDB AUTO_INCREMENT=55 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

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
) ENGINE=InnoDB AUTO_INCREMENT=41185 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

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
) ENGINE=InnoDB AUTO_INCREMENT=5 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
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
    IF NEW.exchange_rate IS NULL THEN
        SET NEW.exchange_rate = fn_company_exchange_rate(NEW.company_id, NEW.currency_id);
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
/*!50003 SET time_zone             = 'SYSTEM' */ ;;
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
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;;
/*!50003 SET @saved_time_zone      = @@time_zone */ ;;
/*!50003 SET time_zone             = 'SYSTEM' */ ;;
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
/*!50003 SET time_zone             = 'SYSTEM' */ ;;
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
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
/*!50003 DROP FUNCTION IF EXISTS `fn_account_ensure` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` FUNCTION `fn_account_ensure`(p_company_id BIGINT UNSIGNED,
    p_currency_id BIGINT UNSIGNED,
    p_code VARCHAR(64),
    p_name_ar VARCHAR(160),
    p_type VARCHAR(16)) RETURNS bigint(20) unsigned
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
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
/*!50003 DROP FUNCTION IF EXISTS `fn_generate_reference` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` FUNCTION `fn_generate_reference`(p_prefix CHAR(2)) RETURNS varchar(32) CHARSET utf8mb4 COLLATE utf8mb4_general_ci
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

    
    SET v_rate = fn_company_exchange_rate(p_company_id, p_currency_id);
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
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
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
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_account_reverse_booking` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_account_reverse_booking`(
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
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_account_reverse_by_reference` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_account_reverse_by_reference`(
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
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_account_reverse_transaction` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_account_reverse_transaction`(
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
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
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
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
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
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_booking_create` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8 */ ;
/*!50003 SET character_set_results = utf8 */ ;
/*!50003 SET collation_connection  = utf8_general_ci */ ;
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
                    'booking_number', v_booking_number, 'customer_name', v_customer_name));
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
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
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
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
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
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
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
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
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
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
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_expense_reverse` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_expense_reverse`(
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
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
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
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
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
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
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

-- Dump completed on 2026-12-26  1:16:13
