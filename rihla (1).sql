-- phpMyAdmin SQL Dump
-- version 5.2.3
-- https://www.phpmyadmin.net/
--
-- مضيف: 127.0.0.1:3307
-- وقت الجيل: 10 ديسمبر 2026 الساعة 23:52
-- إصدار الخادم: 10.4.28-MariaDB
-- نسخة PHP: 8.2.4

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- قاعدة بيانات: `rihla`
--

-- --------------------------------------------------------

--
-- بنية الجدول `accounts`
--

CREATE TABLE `accounts` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `company_id` bigint(20) UNSIGNED NOT NULL,
  `currency_id` bigint(20) UNSIGNED NOT NULL,
  `account_code` varchar(64) NOT NULL,
  `name_ar` varchar(180) NOT NULL,
  `account_type` enum('asset','liability','income','expense','equity') NOT NULL,
  `current_balance` decimal(14,2) NOT NULL DEFAULT 0.00,
  `is_active` tinyint(1) NOT NULL DEFAULT 1
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `accounts`
--

INSERT INTO `accounts` (`id`, `company_id`, `currency_id`, `account_code`, `name_ar`, `account_type`, `current_balance`, `is_active`) VALUES
(1, 1, 1, 'customer_collections', 'متحصلات العملاء', 'asset', 80000.00, 1);

-- --------------------------------------------------------

--
-- بنية الجدول `account_transactions`
--

CREATE TABLE `account_transactions` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `account_id` bigint(20) UNSIGNED NOT NULL,
  `booking_id` bigint(20) UNSIGNED DEFAULT NULL,
  `transaction_type` varchar(64) NOT NULL,
  `debit_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `credit_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `reference_type` varchar(64) DEFAULT NULL,
  `reference_id` bigint(20) UNSIGNED DEFAULT NULL,
  `note_ar` varchar(500) DEFAULT NULL,
  `created_by_user_id` bigint(20) UNSIGNED DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `account_transactions`
--

INSERT INTO `account_transactions` (`id`, `account_id`, `booking_id`, `transaction_type`, `debit_amount`, `credit_amount`, `reference_type`, `reference_id`, `note_ar`, `created_by_user_id`, `created_at`) VALUES
(1, 1, 35, 'booking_payment_received', 20000.00, 0.00, 'payment', 1, 'استلام دفعة الحجز BK-2026-754122', 1, '2026-08-27 01:14:39'),
(2, 1, 36, 'booking_payment_received', 20000.00, 0.00, 'payment', 2, 'استلام دفعة الحجز BK-2026-257818', 1, '2026-08-27 01:14:39'),
(3, 1, 38, 'booking_payment_received', 20000.00, 0.00, 'payment', 3, 'استلام دفعة الحجز BK-2026-112062', 1, '2026-08-27 01:15:23'),
(4, 1, 39, 'booking_payment_received', 20000.00, 0.00, 'payment', 4, 'استلام دفعة الحجز BK-2026-091397', 1, '2026-08-27 01:15:23');

-- --------------------------------------------------------

--
-- بنية الجدول `agents`
--

CREATE TABLE `agents` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `company_id` bigint(20) UNSIGNED DEFAULT NULL,
  `user_id` bigint(20) UNSIGNED NOT NULL,
  `agent_code` char(10) DEFAULT NULL,
  `country_id` bigint(20) UNSIGNED NOT NULL,
  `latitude` decimal(10,7) DEFAULT NULL,
  `longitude` decimal(10,7) DEFAULT NULL,
  `commission_type` enum('percentage','fixed') NOT NULL DEFAULT 'percentage',
  `commission_value` decimal(12,4) NOT NULL DEFAULT 0.0000,
  `status` enum('active','financially_blocked','suspended') NOT NULL DEFAULT 'active',
  `credit_enabled` tinyint(1) NOT NULL DEFAULT 0,
  `block_at_minimum_balance` tinyint(1) NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `agents`
--

INSERT INTO `agents` (`id`, `company_id`, `user_id`, `agent_code`, `country_id`, `latitude`, `longitude`, `commission_type`, `commission_value`, `status`, `credit_enabled`, `block_at_minimum_balance`, `created_at`, `updated_at`) VALUES
(3, 1, 12, '7381558611', 1, NULL, NULL, 'percentage', 0.0000, 'active', 0, 0, '2026-08-27 00:13:35', '2026-08-27 00:13:35'),
(5, 2, 26, '9000000099', 1, NULL, NULL, 'percentage', 5.0000, 'active', 0, 0, '2026-12-10 22:19:56', '2026-12-10 22:19:56');

-- --------------------------------------------------------

--
-- بنية الجدول `agent_commissions`
--

CREATE TABLE `agent_commissions` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `agent_id` bigint(20) UNSIGNED NOT NULL,
  `booking_id` bigint(20) UNSIGNED NOT NULL,
  `currency_id` bigint(20) UNSIGNED NOT NULL,
  `commission_type` enum('percentage','fixed') NOT NULL,
  `rate_value` decimal(12,4) NOT NULL,
  `amount` decimal(14,2) NOT NULL,
  `status` enum('pending','payable','paid','cancelled') NOT NULL DEFAULT 'pending',
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `agent_commissions`
--

INSERT INTO `agent_commissions` (`id`, `agent_id`, `booking_id`, `currency_id`, `commission_type`, `rate_value`, `amount`, `status`, `created_at`) VALUES
(1, 3, 40, 1, 'percentage', 0.0000, 0.00, 'payable', '2026-08-27 01:15:23');

-- --------------------------------------------------------

--
-- بنية الجدول `agent_wallets`
--

CREATE TABLE `agent_wallets` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `agent_id` bigint(20) UNSIGNED NOT NULL,
  `currency_id` bigint(20) UNSIGNED NOT NULL,
  `balance` decimal(14,2) NOT NULL DEFAULT 0.00,
  `credit_limit` decimal(14,2) NOT NULL DEFAULT 0.00,
  `used_debt` decimal(14,2) NOT NULL DEFAULT 0.00,
  `minimum_balance` decimal(14,2) NOT NULL DEFAULT 0.00,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `agent_wallets`
--

INSERT INTO `agent_wallets` (`id`, `agent_id`, `currency_id`, `balance`, `credit_limit`, `used_debt`, `minimum_balance`, `updated_at`) VALUES
(3, 3, 2, 0.00, 0.00, 0.00, 0.00, '2026-08-27 00:13:35'),
(4, 3, 1, 80000.00, 0.00, 0.00, 0.00, '2026-08-27 01:35:57'),
(6, 5, 1, 0.00, 0.00, 0.00, 0.00, '2026-12-10 22:19:56');

-- --------------------------------------------------------

--
-- بنية الجدول `agent_wallet_transactions`
--

CREATE TABLE `agent_wallet_transactions` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `agent_wallet_id` bigint(20) UNSIGNED NOT NULL,
  `booking_id` bigint(20) UNSIGNED DEFAULT NULL,
  `transaction_type` enum('top_up','deduction','booking','credit_usage','debt_payment','refund','settlement','commission','admin_adjustment') NOT NULL,
  `debit_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `credit_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `balance_before` decimal(14,2) NOT NULL,
  `balance_after` decimal(14,2) NOT NULL,
  `debt_before` decimal(14,2) NOT NULL,
  `debt_after` decimal(14,2) NOT NULL,
  `performed_by_user_id` bigint(20) UNSIGNED DEFAULT NULL,
  `reason` varchar(500) NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `agent_wallet_transactions`
--

INSERT INTO `agent_wallet_transactions` (`id`, `agent_wallet_id`, `booking_id`, `transaction_type`, `debit_amount`, `credit_amount`, `balance_before`, `balance_after`, `debt_before`, `debt_after`, `performed_by_user_id`, `reason`, `created_at`) VALUES
(1, 4, NULL, 'top_up', 0.00, 50000.00, 0.00, 50000.00, 0.00, 0.00, 1, 'تحويل', '2026-08-27 00:40:40'),
(2, 4, NULL, 'top_up', 0.00, 50000.00, 50000.00, 100000.00, 0.00, 0.00, 1, 'تحويل', '2026-08-27 00:40:41'),
(3, 4, 40, 'booking', 20000.00, 0.00, 100000.00, 80000.00, 0.00, 0.00, 1, 'تأكيد الحجز BK-2026-677629', '2026-08-27 01:15:23');

-- --------------------------------------------------------

--
-- بنية الجدول `api_tokens`
--

CREATE TABLE `api_tokens` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `user_id` bigint(20) UNSIGNED NOT NULL,
  `token_name` varchar(120) NOT NULL,
  `token_hash` char(64) NOT NULL,
  `expires_at` datetime NOT NULL,
  `revoked_at` datetime DEFAULT NULL,
  `last_used_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- بنية الجدول `audit_logs`
--

CREATE TABLE `audit_logs` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `user_id` bigint(20) UNSIGNED DEFAULT NULL,
  `company_id` bigint(20) UNSIGNED DEFAULT NULL,
  `action` varchar(100) NOT NULL,
  `entity_type` varchar(100) NOT NULL,
  `entity_id` bigint(20) UNSIGNED DEFAULT NULL,
  `old_values` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL,
  `new_values` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL,
  `ip_address` varchar(45) DEFAULT NULL,
  `user_agent` varchar(500) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `audit_logs`
--

INSERT INTO `audit_logs` (`id`, `user_id`, `company_id`, `action`, `entity_type`, `entity_id`, `old_values`, `new_values`, `ip_address`, `user_agent`, `created_at`) VALUES
(1, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '127.0.0.1', '', '2026-08-26 19:52:11'),
(2, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '127.0.0.1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '2026-08-26 19:54:42'),
(3, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '2026-08-26 19:58:09'),
(4, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-08-26 19:58:23'),
(5, 1, NULL, 'customer_created_by_admin', 'user', 2, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-08-26 19:59:26'),
(7, 1, NULL, 'user_logged_out', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-08-26 20:25:07'),
(8, 1, NULL, 'user_logged_out', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '2026-08-26 20:30:58'),
(9, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '192.168.0.48', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36', '2026-08-26 20:33:50'),
(20, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-08-26 20:37:13'),
(21, 3, NULL, 'customer_registered', 'user', 3, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '2026-08-26 20:38:35'),
(22, 1, NULL, 'country_status_updated', 'country', 1, NULL, '{\"status\":\"active\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-08-26 20:39:07'),
(23, 1, NULL, 'user_logged_out', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-08-26 20:40:39'),
(24, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-08-26 20:41:44'),
(25, 1, NULL, 'country_created', 'country', 2, NULL, '{\"code\":\"SR\",\"status\":\"active\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-08-26 20:43:09'),
(26, 1, NULL, 'user_logged_out', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-08-26 20:44:04'),
(27, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-08-26 20:45:03'),
(28, 1, NULL, 'country_created', 'country', 3, NULL, '{\"code\":\"FF\",\"status\":\"active\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-08-26 20:49:01'),
(29, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '2026-08-26 20:49:40'),
(30, 1, NULL, 'city_created', 'city', 3, NULL, '{\"status\":\"active\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-08-26 21:05:57'),
(31, 1, NULL, 'user_logged_out', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '2026-08-26 21:17:21'),
(32, 1, NULL, 'city_created', 'city', 4, NULL, '{\"status\":\"active\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-08-26 21:23:12'),
(33, 1, NULL, 'city_created', 'city', 5, NULL, '{\"status\":\"active\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-08-26 21:23:23'),
(34, 1, NULL, 'city_created', 'city', 6, NULL, '{\"status\":\"active\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-08-26 21:23:34'),
(35, 4, NULL, 'customer_registered', 'user', 4, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '2026-08-26 21:24:23'),
(36, 4, NULL, 'user_logged_out', 'user', 4, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '2026-08-26 21:27:15'),
(37, 1, NULL, 'city_updated', 'city', 3, NULL, '{\"name_ar\":\"جده\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-08-26 21:28:26'),
(38, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '2026-08-26 21:30:40'),
(39, 1, NULL, 'user_logged_out', 'user', 1, NULL, NULL, '192.168.0.48', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36', '2026-08-26 21:30:57'),
(40, 1, NULL, 'country_created', 'country', 4, NULL, '{\"code\":\"ZZ\",\"status\":\"active\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '2026-08-26 21:31:00'),
(41, 1, NULL, 'user_logged_out', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-08-26 21:35:47'),
(42, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-08-26 21:38:04'),
(43, 1, NULL, 'city_created', 'city', 7, NULL, '{\"status\":\"active\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-08-26 21:39:49'),
(44, 1, NULL, 'city_created', 'city', 8, NULL, '{\"status\":\"active\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '2026-08-26 21:40:09'),
(45, 1, NULL, 'city_status_updated', 'city', 7, NULL, '{\"status\":\"inactive\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '2026-08-26 21:40:29'),
(46, 1, NULL, 'city_status_updated', 'city', 7, NULL, '{\"status\":\"active\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '2026-08-26 21:40:35'),
(47, 1, NULL, 'city_updated', 'city', 8, NULL, '{\"name_ar\":\"مدينة اختبار محدثة\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '2026-08-26 21:41:15'),
(48, 1, NULL, 'subroute_created', 'route_subroute', 2, NULL, '{\"origin_city_id\":1,\"destination_city_id\":3,\"company_amount\":40000,\"amount\":50000,\"currency_id\":1,\"times\":{\"origin_arrival_time\":null,\"origin_departure_time\":\"22:14:00\",\"destination_arrival_time\":\"21:44:00\",\"destination_departure_time\":null}}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-08-26 21:44:23'),
(49, 1, NULL, 'subroute_created', 'route_subroute', 3, NULL, '{\"origin_city_id\":4,\"destination_city_id\":3,\"company_amount\":40000,\"amount\":45000,\"currency_id\":1,\"times\":{\"origin_arrival_time\":null,\"origin_departure_time\":\"23:15:00\",\"destination_arrival_time\":\"22:45:00\",\"destination_departure_time\":null}}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-08-26 21:45:13'),
(50, 1, NULL, 'reference_created', 'currencies', 2, NULL, '{\"code\":\"TST\",\"name_ar\":\"عملة اختبار\",\"symbol_ar\":\"ت\",\"decimal_places\":2}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '2026-08-26 21:46:03'),
(51, 1, NULL, 'reference_created', 'exchange-rates', 1, NULL, '{\"base_currency_id\":1,\"quote_currency_id\":2,\"rate\":250,\"effective_at\":\"2026-08-26 18:46:03\",\"expires_at\":null,\"created_by\":1}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '2026-08-26 21:46:03'),
(52, 1, 2, 'route_composed_from_subroutes', 'route', 7, NULL, '{\"code\":\"RT-000007\",\"subroute_ids\":[2,3],\"currency_id\":1,\"composition\":\"common_destination_branch\"}', '', '', '2026-08-26 22:02:29'),
(53, 1, 2, 'main_route_created', 'route', 7, NULL, '{\"code\":\"RT-000007\",\"route_type\":\"normal\",\"status\":\"active\",\"subroute_ids\":[2,3]}', '', '', '2026-08-26 22:02:29'),
(54, 1, 2, 'main_route_updated', 'route', 7, '{\"id\":7,\"company_id\":2,\"code\":\"RT-000007\",\"name_ar\":\"مسار تجريبي المتصدار\",\"route_type\":\"normal\",\"journey_type\":\"indirect\",\"status\":\"active\"}', '{\"name_ar\":\"صنعاء - جده\",\"route_type\":\"normal\",\"status\":\"active\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-08-26 22:03:43'),
(55, 1, 2, 'recurring_trips_created', 'trip_recurrence', NULL, NULL, '{\"recurrence_group\":\"RG-5A24659939F9\",\"count\":2,\"route_id\":7,\"route_subroute_id\":2,\"bus_id\":null}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-08-26 22:04:31'),
(56, 1, NULL, 'user_logged_out', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '2026-08-26 22:19:38'),
(57, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '192.168.0.48', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36', '2026-08-26 22:24:40'),
(58, 1, NULL, 'site_brand_media_updated', 'site_settings', 1, NULL, '{\"slot\":\"logo\",\"path\":\"uploads\\/site\\/logo.png\"}', '192.168.0.48', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36', '2026-08-26 22:25:25'),
(59, 5, NULL, 'customer_registered', 'user', 5, NULL, NULL, '::1', 'curl/8.21.0', '2026-08-26 22:25:28'),
(60, 1, NULL, 'site_brand_media_updated', 'site_settings', 1, NULL, '{\"slot\":\"icon\",\"path\":\"uploads\\/site\\/icon.png\"}', '192.168.0.48', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36', '2026-08-26 22:25:31'),
(61, 1, NULL, 'site_settings_updated', 'site_settings', 1, NULL, '{\"site_name_ar\":\"منصة رحلة\",\"tagline_ar\":\"احجز رحلتك بسهولة وأمان\",\"footer_text_ar\":\"© 2026 منصة رحلة\"}', '192.168.0.48', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36', '2026-08-26 22:25:34'),
(62, 1, NULL, 'site_settings_updated', 'site_settings', 1, NULL, '{\"site_name_ar\":\"منصة رحلة\",\"tagline_ar\":\"احجز رحلتك بسهولة وأمان\",\"footer_text_ar\":\"© 2026 منصة رحلة\"}', '192.168.0.48', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36', '2026-08-26 22:25:38'),
(63, 1, NULL, 'site_settings_updated', 'site_settings', 1, NULL, '{\"site_name_ar\":\"منصة رحلة\",\"tagline_ar\":\"احجز رحلتك بسهولة وأمان\",\"footer_text_ar\":\"© 2026 منصة رحلة\"}', '192.168.0.48', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36', '2026-08-26 22:25:42'),
(64, 1, NULL, 'site_settings_updated', 'site_settings', 1, NULL, '{\"site_name_ar\":\"منصة رحلة\",\"tagline_ar\":\"احجز رحلتك بسهولة وأمان\",\"footer_text_ar\":\"© 2026 منصة رحلة\"}', '192.168.0.48', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36', '2026-08-26 22:25:43'),
(65, 1, NULL, 'site_settings_updated', 'site_settings', 1, NULL, '{\"site_name_ar\":\"منصة رحلة\",\"tagline_ar\":\"احجز رحلتك بسهولة وأمان\",\"footer_text_ar\":\"© 2026 منصة رحلة\"}', '192.168.0.48', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36', '2026-08-26 22:25:44'),
(66, 1, NULL, 'site_settings_updated', 'site_settings', 1, NULL, '{\"site_name_ar\":\"منصة رحلة\",\"tagline_ar\":\"احجز رحلتك بسهولة وأمان\",\"footer_text_ar\":\"© 2026 منصة رحلة\"}', '192.168.0.48', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36', '2026-08-26 22:25:45'),
(67, 1, NULL, 'site_settings_updated', 'site_settings', 1, NULL, '{\"site_name_ar\":\"منصة رحلة\",\"tagline_ar\":\"احجز رحلتك بسهولة وأمان\",\"footer_text_ar\":\"© 2026 منصة رحلة\"}', '192.168.0.48', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36', '2026-08-26 22:25:45'),
(68, 1, NULL, 'site_settings_updated', 'site_settings', 1, NULL, '{\"site_name_ar\":\"منصة رحلة\",\"tagline_ar\":\"احجز رحلتك بسهولة وأمان\",\"footer_text_ar\":\"© 2026 منصة رحلة\"}', '192.168.0.48', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36', '2026-08-26 22:25:46'),
(69, 1, NULL, 'site_settings_updated', 'site_settings', 1, NULL, '{\"site_name_ar\":\"منصة رحلة\",\"tagline_ar\":\"احجز رحلتك بسهولة وأمان\",\"footer_text_ar\":\"© 2026 منصة رحلة\"}', '192.168.0.48', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36', '2026-08-26 22:25:52'),
(70, 1, NULL, 'site_settings_updated', 'site_settings', 1, NULL, '{\"site_name_ar\":\"منصة رحلة\",\"tagline_ar\":\"احجز رحلتك بسهولة وأمان\",\"footer_text_ar\":\"© 2026 منصة رحلة\"}', '192.168.0.48', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36', '2026-08-26 22:25:58'),
(71, 1, NULL, 'site_settings_updated', 'site_settings', 1, NULL, '{\"site_name_ar\":\"منصة رحلة\",\"tagline_ar\":\"احجز رحلتك بسهولة وأمان\",\"footer_text_ar\":\"© 2026 منصة رحلة\"}', '192.168.0.48', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36', '2026-08-26 22:25:59'),
(72, 1, NULL, 'site_settings_updated', 'site_settings', 1, NULL, '{\"site_name_ar\":\"منصة رحلة\",\"tagline_ar\":\"احجز رحلتك بسهولة وأمان\",\"footer_text_ar\":\"© 2026 منصة رحلة\"}', '192.168.0.48', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36', '2026-08-26 22:25:59'),
(73, 5, NULL, 'user_profile_updated', 'user', 5, NULL, '{\"password_changed\":false}', '::1', 'curl/8.21.0', '2026-08-26 22:26:06'),
(74, 1, NULL, 'site_settings_updated', 'site_settings', 1, NULL, '{\"site_name_ar\":\"منصة رحلة\",\"tagline_ar\":\"احجز رحلتك بسهولة وأمان\",\"footer_text_ar\":\"© 2026 منصة رحلة\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-08-26 22:26:10'),
(75, 5, NULL, 'user_logged_in', 'user', 5, NULL, NULL, '::1', 'curl/8.21.0', '2026-08-26 22:26:22'),
(76, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'curl/8.21.0', '2026-08-26 22:26:57'),
(77, 5, 2, 'booking_created', 'booking', 1, NULL, '{\"status\":\"pending\",\"booking_number\":\"BK-2026-001171\"}', '::1', 'curl/8.21.0', '2026-08-26 22:29:56'),
(78, 6, NULL, 'customer_registered', 'user', 6, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-08-26 22:30:00'),
(79, 6, NULL, 'user_profile_image_updated', 'user', 6, NULL, '{\"path\":\"uploads\\/profiles\\/user_6_62b69ea3d2.jpg\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-08-26 22:30:01'),
(80, 5, NULL, 'user_logged_in', 'user', 5, NULL, NULL, '::1', 'curl/8.21.0', '2026-08-26 22:30:34'),
(81, 1, NULL, 'customer_updated_by_admin', 'customer', 4, NULL, NULL, '::1', 'curl/8.21.0', '2026-08-26 22:31:46'),
(82, 1, NULL, 'customer_updated_by_admin', 'customer', 4, NULL, NULL, '::1', 'curl/8.21.0', '2026-08-26 22:31:49'),
(83, 1, NULL, 'customer_updated_by_admin', 'customer', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-08-26 22:33:50'),
(84, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '10.158.235.1', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36', '2026-08-26 20:40:27'),
(85, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '10.158.235.1', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36; Manus-User/1.0', '2026-08-26 20:49:37'),
(86, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '10.16.114.1', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36', '2026-08-26 21:27:36'),
(87, 1, 2, 'trip_prices_bulk_updated', 'trip', 3, NULL, '{\"from\":\"2026-08-27\",\"to\":\"2026-08-29\"}', '10.16.114.1', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36', '2026-08-26 21:39:24'),
(88, 1, 1, 'trip_created', 'trip', 4, NULL, '{\"trip_number\":\"TEST-COMM-004442\",\"route_subroute_id\":1}', '', '', '2026-08-26 21:44:42'),
(93, 1, 1, 'trip_prices_bulk_updated', 'trip', 1, NULL, '{\"from\":\"2026-08-27\",\"to\":\"2026-08-27\"}', '', '', '2026-08-26 22:14:10'),
(94, 1, 1, 'trip_prices_bulk_updated', 'trip', 1, NULL, '{\"from\":\"2026-08-27\",\"to\":\"2026-08-27\"}', '', '', '2026-08-26 22:14:10'),
(95, 9, NULL, 'customer_registered', 'user', 9, NULL, NULL, '10.16.114.1', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/150.0.0.0 Mobile Safari/537.36', '2026-08-26 22:15:48'),
(96, 9, 2, 'booking_created', 'booking', 5, NULL, '{\"status\":\"pending\",\"booking_number\":\"BK-2026-860382\"}', '10.16.114.1', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/150.0.0.0 Mobile Safari/537.36', '2026-08-26 22:18:09'),
(97, 1, 2, 'booking_confirmed', 'booking', 5, '{\"status\":\"pending\"}', '{\"status\":\"confirmed\"}', '10.16.114.1', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36', '2026-08-26 22:20:53'),
(98, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '127.0.0.1', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36; Manus-User/1.0', '2026-08-26 22:28:26'),
(99, 1, NULL, 'user_logged_out', 'user', 1, NULL, NULL, '127.0.0.1', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36; Manus-User/1.0', '2026-08-26 22:50:22'),
(100, NULL, NULL, 'customer_registered', 'user', 10, NULL, NULL, '127.0.0.1', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36; Manus-User/1.0', '2026-08-26 22:51:48'),
(101, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '127.0.0.1', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36; Manus-User/1.0', '2026-08-26 22:53:10'),
(102, NULL, 2, 'booking_expired_on_request', 'booking', 1, '{\"status\":\"pending\"}', '{\"status\":\"expired\"}', '127.0.0.1', 'curl/8.5.0', '2026-08-26 23:02:34'),
(103, 1, 2, 'ticket_updated', 'ticket', 1, '{\"seat_id\":33}', '{\"seat_id\":33,\"gender\":\"female\"}', '10.16.114.1', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36; Manus-User/1.0', '2026-08-26 23:05:20'),
(104, 1, 2, 'ticket_updated', 'ticket', 1, '{\"seat_id\":33}', '{\"seat_id\":33,\"gender\":\"female\"}', '10.16.114.1', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36; Manus-User/1.0', '2026-08-26 23:06:58'),
(105, 11, NULL, 'customer_registered', 'user', 11, NULL, NULL, '10.16.114.1', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) SamsungBrowser/30.0 Chrome/143.0.0.0 Mobile Safari/537.36', '2026-08-26 23:10:33'),
(106, 11, 2, 'booking_created', 'booking', 31, NULL, '{\"status\":\"pending\",\"booking_number\":\"BK-2026-761472\",\"customer_name\":\"محمد محمد حسين الغزالي\"}', '10.16.114.1', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) SamsungBrowser/30.0 Chrome/143.0.0.0 Mobile Safari/537.36', '2026-08-26 23:11:51'),
(107, 1, 2, 'booking_confirmed', 'booking', 31, '{\"status\":\"pending\"}', '{\"status\":\"confirmed\"}', '10.16.114.1', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36', '2026-08-26 23:12:33'),
(108, 11, NULL, 'user_profile_updated', 'user', 11, NULL, '{\"password_changed\":false}', '10.16.114.1', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) SamsungBrowser/30.0 Chrome/143.0.0.0 Mobile Safari/537.36', '2026-08-26 23:25:37'),
(109, 11, NULL, 'user_profile_image_updated', 'user', 11, NULL, '{\"path\":\"uploads\\/profiles\\/user_11_cb0974350f.jpg\"}', '10.16.114.1', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) SamsungBrowser/30.0 Chrome/143.0.0.0 Mobile Safari/537.36', '2026-08-26 23:25:38'),
(110, 1, 1, 'agent_created_by_admin', 'agent', 3, NULL, NULL, '10.16.114.1', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36', '2026-08-27 00:13:35'),
(111, 1, NULL, 'reference_created', 'stations', 5, NULL, '{\"city_id\":4,\"name_ar\":\"الغزالي معبر\",\"address\":\"الغزالي معبر\",\"latitude\":null,\"longitude\":null,\"station_type\":\"company\",\"company_id\":2,\"agent_id\":null}', '10.16.114.1', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36', '2026-08-27 00:14:51'),
(112, 12, 1, 'user_logged_in', 'user', 12, NULL, NULL, '10.16.114.1', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36', '2026-08-27 00:23:27'),
(113, 1, NULL, 'site_settings_updated', 'site_settings', 1, NULL, '{\"site_name_ar\":\"منصة رحلتي\",\"tagline_ar\":\"احجز رحلتك بسهولة وأمان\",\"footer_text_ar\":\"© 2026 منصة رحلة\"}', '10.16.114.1', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36', '2026-08-27 00:29:39'),
(114, 1, NULL, 'site_settings_updated', 'site_settings', 1, NULL, '{\"site_name_ar\":\"منصة رحلتي\",\"tagline_ar\":\"احجز رحلتك بسهولة وأمان\",\"footer_text_ar\":\"© 2026 منصة رحلة\"}', '10.16.114.1', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36', '2026-08-27 00:29:43'),
(115, 1, 1, 'agent_wallet_credited', 'agent_wallet', 4, '{\"balance\":0}', '{\"balance\":\"50000.00\",\"reason\":\"تحويل\"}', '10.16.114.1', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36', '2026-08-27 00:40:40'),
(116, 1, 1, 'agent_wallet_credited', 'agent_wallet', 4, '{\"balance\":50000}', '{\"balance\":\"100000.00\",\"reason\":\"تحويل\"}', '10.16.114.1', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36', '2026-08-27 00:40:41'),
(117, 1, 1, 'booking_created', 'booking', 35, NULL, '{\"status\":\"pending\",\"booking_number\":\"BK-2026-754122\",\"customer_name\":\"عميل غير مسمى\"}', '', '', '2026-08-27 01:14:39'),
(118, 1, 1, 'payment_received', 'payment', 1, '{\"status\":\"pending\"}', '{\"status\":\"completed\",\"channel\":\"company\"}', '', '', '2026-08-27 01:14:39'),
(119, 1, 1, 'booking_confirmed', 'booking', 35, '{\"status\":\"pending\"}', '{\"status\":\"confirmed\"}', '', '', '2026-08-27 01:14:39'),
(120, 1, 1, 'booking_created', 'booking', 36, NULL, '{\"status\":\"pending\",\"booking_number\":\"BK-2026-257818\",\"customer_name\":\"عميل غير مسمى\"}', '', '', '2026-08-27 01:14:39'),
(121, 1, 1, 'payment_received', 'payment', 2, '{\"status\":\"pending\"}', '{\"status\":\"completed\",\"channel\":\"bank_transfer\"}', '', '', '2026-08-27 01:14:39'),
(122, 1, 1, 'booking_confirmed', 'booking', 36, '{\"status\":\"pending\"}', '{\"status\":\"confirmed\"}', '', '', '2026-08-27 01:14:39'),
(123, 1, 1, 'booking_created', 'booking', 38, NULL, '{\"status\":\"pending\",\"booking_number\":\"BK-2026-112062\",\"customer_name\":\"عميل غير مسمى\"}', '', '', '2026-08-27 01:15:23'),
(124, 1, 1, 'payment_received', 'payment', 3, '{\"status\":\"pending\"}', '{\"status\":\"completed\",\"channel\":\"company\"}', '', '', '2026-08-27 01:15:23'),
(125, 1, 1, 'booking_confirmed', 'booking', 38, '{\"status\":\"pending\"}', '{\"status\":\"confirmed\"}', '', '', '2026-08-27 01:15:23'),
(126, 1, 1, 'booking_created', 'booking', 39, NULL, '{\"status\":\"pending\",\"booking_number\":\"BK-2026-091397\",\"customer_name\":\"عميل غير مسمى\"}', '', '', '2026-08-27 01:15:23'),
(127, 1, 1, 'payment_received', 'payment', 4, '{\"status\":\"pending\"}', '{\"status\":\"completed\",\"channel\":\"bank_transfer\"}', '', '', '2026-08-27 01:15:23'),
(128, 1, 1, 'booking_confirmed', 'booking', 39, '{\"status\":\"pending\"}', '{\"status\":\"confirmed\"}', '', '', '2026-08-27 01:15:23'),
(129, 12, 1, 'booking_created', 'booking', 40, NULL, '{\"status\":\"pending\",\"booking_number\":\"BK-2026-677629\",\"customer_name\":\"عميل غير مسمى\"}', '', '', '2026-08-27 01:15:23'),
(130, 1, 1, 'payment_received', 'payment', 5, '{\"status\":\"pending\"}', '{\"status\":\"completed\",\"channel\":\"agent\"}', '', '', '2026-08-27 01:15:23'),
(131, 1, 1, 'booking_confirmed', 'booking', 40, '{\"status\":\"pending\"}', '{\"status\":\"confirmed\"}', '', '', '2026-08-27 01:15:23'),
(133, 1, 1, 'payment_received', 'payment', 6, '{\"status\":\"pending\"}', '{\"status\":\"completed\",\"channel\":\"company\"}', '', '', '2026-08-27 01:15:59'),
(136, 1, 1, 'payment_received', 'payment', 7, '{\"status\":\"pending\"}', '{\"status\":\"completed\",\"channel\":\"bank_transfer\"}', '', '', '2026-08-27 01:15:59'),
(139, 1, 1, 'payment_received', 'payment', 8, '{\"status\":\"pending\"}', '{\"status\":\"completed\",\"channel\":\"agent\"}', '', '', '2026-08-27 01:15:59'),
(142, 1, 1, 'payment_received', 'payment', 9, '{\"status\":\"pending\"}', '{\"status\":\"completed\",\"channel\":\"company\"}', '', '', '2026-08-27 01:16:14'),
(145, 1, 1, 'payment_received', 'payment', 10, '{\"status\":\"pending\"}', '{\"status\":\"completed\",\"channel\":\"bank_transfer\"}', '', '', '2026-08-27 01:16:14'),
(148, 1, 1, 'payment_received', 'payment', 11, '{\"status\":\"pending\"}', '{\"status\":\"completed\",\"channel\":\"agent\"}', '', '', '2026-08-27 01:16:14'),
(155, 1, 1, 'payment_received', 'payment', 14, '{\"status\":\"pending\"}', '{\"status\":\"completed\",\"channel\":\"company\"}', '', '', '2026-08-27 01:35:57'),
(158, 1, 1, 'payment_received', 'payment', 15, '{\"status\":\"pending\"}', '{\"status\":\"completed\",\"channel\":\"bank_transfer\"}', '', '', '2026-08-27 01:35:57'),
(161, 1, 1, 'payment_received', 'payment', 16, '{\"status\":\"pending\"}', '{\"status\":\"completed\",\"channel\":\"agent\"}', '', '', '2026-08-27 01:35:57'),
(163, 1, NULL, 'site_settings_updated', 'site_settings', 1, NULL, '{\"site_name_ar\":\"منصة رحلتي\",\"tagline_ar\":\"احجز رحلتك بسهولة وأمان\",\"footer_text_ar\":\"© 2026 منصة رحلة\"}', '127.0.0.1', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36; Manus-User/1.0', '2026-08-27 01:51:52'),
(166, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '185.97.92.116', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36; Manus-User/1.0', '2026-08-27 08:53:33'),
(167, 1, NULL, 'user_logged_out', 'user', 1, NULL, NULL, '196.188.224.101', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36; Manus-User/1.0', '2026-08-27 09:28:05'),
(168, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '196.188.224.101', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36; Manus-User/1.0', '2026-08-27 09:28:28'),
(169, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '31.31.191.242', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36', '2026-08-27 09:37:56'),
(170, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '185.80.143.163', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36', '2026-08-27 14:50:52'),
(171, 1, 2, 'trip_status_updated', 'trip', 3, NULL, '{\"status\":\"expired\"}', '185.80.143.163', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36', '2026-08-27 15:00:42'),
(172, 1, 2, 'recurring_trips_created', 'trip_recurrence', NULL, NULL, '{\"recurrence_group\":\"RG-CA1AB2652DAD\",\"count\":3,\"route_id\":7,\"route_subroute_id\":2,\"bus_id\":null}', '185.80.143.163', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36', '2026-08-27 15:01:49'),
(173, 1, 2, 'booking_created', 'booking', 61, NULL, '{\"status\":\"pending\",\"booking_number\":\"BK-2026-147267\",\"customer_name\":\"عميل غير مسمى\"}', '185.80.143.163', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36', '2026-08-27 15:04:43'),
(174, 13, NULL, 'customer_registered', 'user', 13, NULL, NULL, '196.217.87.103', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36; Manus-User/1.0', '2026-08-27 18:28:21'),
(175, 13, 2, 'booking_created', 'booking', 62, NULL, '{\"status\":\"pending\",\"booking_number\":\"BK-2026-321289\",\"customer_name\":\"سارة اختبار\"}', '196.217.87.103', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36; Manus-User/1.0', '2026-08-27 18:32:29'),
(176, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '185.80.143.183', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Mobile Safari/537.36', '2026-08-27 18:35:46'),
(177, NULL, 2, 'booking_expired_on_request', 'booking', 61, '{\"status\":\"pending\"}', '{\"status\":\"expired\"}', '95.186.151.225', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '2026-08-29 19:05:15'),
(178, NULL, 2, 'booking_expired_on_request', 'booking', 62, '{\"status\":\"pending\"}', '{\"status\":\"expired\"}', '95.186.151.225', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36', '2026-08-29 19:05:15'),
(179, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '64.65.68.192', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Mobile Safari/537.36', '2026-08-31 17:54:13'),
(191, 1, NULL, 'city_created', 'city', 9, NULL, '{\"status\":\"active\"}', '64.65.68.192', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Mobile Safari/537.36', '2026-08-31 18:01:28'),
(192, 1, NULL, 'city_created', 'city', 10, NULL, '{\"status\":\"active\"}', '64.65.68.192', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Mobile Safari/537.36', '2026-08-31 18:01:47'),
(193, 1, NULL, 'city_created', 'city', 11, NULL, '{\"status\":\"active\"}', '64.65.68.192', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Mobile Safari/537.36', '2026-08-31 18:02:01'),
(194, 1, NULL, 'city_updated', 'city', 10, NULL, '{\"name_ar\":\"تعز المدينه\"}', '64.65.68.192', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Mobile Safari/537.36', '2026-08-31 18:02:24'),
(195, 1, NULL, 'city_created', 'city', 12, NULL, '{\"status\":\"active\"}', '64.65.68.192', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Mobile Safari/537.36', '2026-08-31 18:02:44'),
(196, 1, NULL, 'city_created', 'city', 13, NULL, '{\"status\":\"active\"}', '64.65.68.192', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Mobile Safari/537.36', '2026-08-31 18:03:10'),
(197, 1, NULL, 'city_created', 'city', 14, NULL, '{\"status\":\"active\"}', '64.65.68.192', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Mobile Safari/537.36', '2026-08-31 18:03:25'),
(198, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '5.163.88.186', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Mobile Safari/537.36', '2026-09-01 21:46:22'),
(199, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '51.39.232.139', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-09-05 05:29:19'),
(200, 1, 2, 'recurring_trips_created', 'trip_recurrence', NULL, NULL, '{\"recurrence_group\":\"RG-CD2770C7ABC3\",\"count\":8,\"route_id\":7,\"route_subroute_id\":2,\"bus_id\":null}', '51.39.232.139', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-09-05 05:30:41'),
(201, 1, 2, 'booking_created', 'booking', 63, NULL, '{\"status\":\"pending\",\"booking_number\":\"BK-2026-062371\",\"customer_name\":\"عميل غير مسمى\"}', '51.39.232.139', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-09-05 05:31:40'),
(202, 1, 2, 'booking_confirmed', 'booking', 63, '{\"status\":\"pending\"}', '{\"status\":\"confirmed\"}', '51.39.232.139', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-09-05 05:32:15'),
(203, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '51.253.247.159', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Mobile Safari/537.36', '2026-09-05 05:43:22'),
(204, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '51.253.247.159', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Mobile Safari/537.36', '2026-09-05 05:44:05'),
(205, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '51.253.247.159', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Mobile Safari/537.36', '2026-09-05 05:45:51'),
(206, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '51.39.232.139', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-09-06 07:30:44'),
(207, 1, NULL, 'city_updated', 'city', 8, NULL, '{\"name_ar\":\"المدينه المنورة\"}', '51.39.232.139', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-09-06 07:31:36'),
(208, 1, NULL, 'city_created', 'city', 15, NULL, '{\"status\":\"active\"}', '51.39.232.139', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-09-06 07:31:59'),
(215, 1, NULL, 'reference_created', 'currencies', 3, NULL, '{\"code\":\"SER\",\"name_ar\":\"ريال سعودي\",\"symbol_ar\":\"ر.ي\",\"decimal_places\":2,\"is_default\":0}', '51.39.232.139', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-09-06 07:38:09'),
(216, 1, NULL, 'subroute_created', 'route_subroute', 4, NULL, '{\"origin_city_id\":3,\"destination_city_id\":5,\"company_amount\":150,\"amount\":250,\"currency_id\":3,\"times\":{\"origin_arrival_time\":null,\"origin_departure_time\":\"09:30:00\",\"destination_arrival_time\":\"09:00:00\",\"destination_departure_time\":null}}', '51.39.232.139', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-09-06 07:39:22'),
(217, 1, NULL, 'subroute_created', 'route_subroute', 5, NULL, '{\"origin_city_id\":7,\"destination_city_id\":5,\"company_amount\":150,\"amount\":250,\"currency_id\":3,\"times\":{\"origin_arrival_time\":null,\"origin_departure_time\":\"10:09:00\",\"destination_arrival_time\":\"09:39:00\",\"destination_departure_time\":null}}', '51.39.232.139', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-09-06 07:39:53'),
(218, 1, 4, 'route_composed_from_subroutes', 'route', 9, NULL, '{\"code\":\"RT-000009\",\"subroute_ids\":[5],\"currency_id\":3}', '51.39.232.139', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-09-06 07:40:43'),
(219, 1, 4, 'main_route_created', 'route', 9, NULL, '{\"code\":\"RT-000009\",\"route_type\":\"normal\",\"status\":\"active\",\"subroute_ids\":[5]}', '51.39.232.139', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-09-06 07:40:43'),
(220, 1, 4, 'recurring_trips_created', 'trip_recurrence', NULL, NULL, '{\"recurrence_group\":\"RG-14DA1DC21250\",\"count\":5,\"route_id\":9,\"route_subroute_id\":5,\"bus_id\":null}', '51.39.232.139', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-09-06 07:41:21'),
(221, 14, NULL, 'customer_registered', 'user', 14, NULL, NULL, '51.235.61.95', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Mobile Safari/537.36', '2026-09-06 07:42:34'),
(222, 14, 4, 'booking_created', 'booking', 64, NULL, '{\"status\":\"pending\",\"booking_number\":\"BK-2026-984916\",\"customer_name\":\"صلاح محمد\"}', '51.235.61.95', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Mobile Safari/537.36', '2026-09-06 07:44:17'),
(223, 1, 4, 'booking_confirmed', 'booking', 64, '{\"status\":\"pending\"}', '{\"status\":\"confirmed\"}', '51.39.232.139', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-09-06 07:45:30'),
(224, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '51.235.91.171', 'Mozilla/5.0 (Linux; Android 14; V35 Build/UP1A.231005.007; wv) AppleWebKit/537.36 (KHTML, like Gecko) Version/4.0 Chrome/151.0.7922.199 Mobile Safari/537.36', '2026-09-06 15:58:51'),
(225, 14, NULL, 'user_logged_out', 'user', 14, NULL, NULL, '5.163.70.71', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-09-06 16:01:57'),
(226, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '5.163.70.71', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-09-06 16:02:10'),
(227, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '176.16.15.27', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36', '2026-09-07 11:55:49'),
(228, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '51.253.228.173', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Mobile Safari/537.36', '2026-09-08 19:43:54'),
(229, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '110.238.41.181', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Mobile Safari/537.36', '2026-11-28 14:42:55'),
(230, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '9.246.72.160', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Mobile Safari/537.36', '2026-11-29 07:01:05'),
(231, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '9.246.72.160', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Mobile Safari/537.36', '2026-11-29 07:01:30'),
(232, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '31.31.189.187', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Mobile Safari/537.36', '2026-11-30 11:41:48'),
(233, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-01 23:51:23'),
(234, 1, 2, 'trip_created', 'trip', 23, NULL, '{\"trip_number\":\"TR-20261202-007-002\",\"route_subroute_id\":2}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-02 00:05:51'),
(235, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Trae/1.107.1 Chrome/142.0.7444.235 Electron/39.2.7 Safari/537.36', '2026-12-02 00:23:00'),
(236, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-02 00:27:24'),
(237, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-02 00:39:31'),
(238, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-02 01:00:20'),
(239, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-03 16:54:41'),
(240, 1, 2, 'recurring_trips_created', 'trip_recurrence', NULL, NULL, '{\"recurrence_group\":\"RG-642CD306F764\",\"count\":19,\"route_id\":7,\"route_subroute_id\":2,\"bus_id\":null}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-03 17:06:47'),
(241, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-03 17:09:40'),
(242, 1, 2, 'admin_user_created', 'user', 15, NULL, '{\"role_code\":\"accountant\",\"status\":\"active\"}', '', '', '2026-12-03 21:00:52'),
(243, 1, 0, 'admin_user_created', 'user', 16, NULL, '{\"role_code\":\"customer\",\"status\":\"active\"}', '', '', '2026-12-03 21:00:55'),
(244, 1, 2, 'admin_user_created', 'user', 17, NULL, '{\"role_code\":\"agent\",\"status\":\"active\"}', '', '', '2026-12-03 21:00:56'),
(245, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-03 21:24:16'),
(246, 1, 0, 'admin_user_created', 'user', 18, NULL, '{\"role_code\":\"user\",\"status\":\"active\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-03 21:25:37'),
(247, 1, NULL, 'admin_user_updated', 'user', 18, NULL, '{\"status\":\"active\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-03 21:26:09'),
(248, 1, NULL, 'admin_user_status_updated', 'user', 18, NULL, '{\"status\":\"suspended\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-03 21:26:27'),
(249, 1, NULL, 'admin_user_deleted', 'user', 18, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-03 21:30:49'),
(250, 1, NULL, 'admin_user_deleted', 'user', 17, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-03 21:31:04'),
(251, 1, 2, 'admin_user_created', 'user', 19, NULL, '{\"role_code\":\"company_admin\",\"status\":\"active\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-03 21:31:24'),
(252, 1, NULL, 'password_policy_updated', 'site_settings', 1, NULL, '{\"password_policy\":\"complex\",\"password_min_length\":14}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-03 21:51:36'),
(253, 1, 4, 'admin_user_created', 'user', 20, NULL, '{\"role_code\":\"company_admin\",\"status\":\"active\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-03 22:04:47'),
(254, 1, NULL, 'user_logged_out', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-03 22:05:28'),
(255, 20, 4, 'user_logged_in', 'user', 20, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-03 22:05:48'),
(256, 1, NULL, 'password_policy_updated', 'site_settings', 1, NULL, '{\"password_policy\":\"numeric\",\"password_min_length\":0}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-03 22:12:56'),
(257, 20, 4, 'user_logged_out', 'user', 20, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-03 22:15:50'),
(258, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-03 22:17:17'),
(259, 1, NULL, 'password_policy_updated', 'site_settings', 1, NULL, '{\"password_policy\":\"numeric\",\"password_min_length\":0}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-03 22:17:51'),
(260, 1, NULL, 'password_policy_updated', 'site_settings', 1, NULL, '{\"password_policy\":\"medium\",\"password_min_length\":10}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-03 22:18:20'),
(261, 1, NULL, 'password_policy_updated', 'site_settings', 1, NULL, '{\"password_policy\":\"numeric\",\"password_min_length\":0}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-03 22:21:08'),
(262, 1, 0, 'admin_user_created', 'user', 21, NULL, '{\"role_code\":\"customer\",\"status\":\"active\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-03 22:21:57'),
(263, 1, NULL, 'role_permissions_updated', 'role', 7, NULL, '{\"permission_ids\":[5,17,11]}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-03 22:24:42'),
(264, 1, NULL, 'role_permissions_updated', 'role', 7, NULL, '{\"permission_ids\":[5,11]}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-03 22:26:03'),
(265, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-03 22:30:32'),
(266, 1, NULL, 'role_permissions_updated', 'role', 7, NULL, '{\"permission_ids\":[5,11]}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-03 22:32:07'),
(267, 1, NULL, 'role_permissions_updated', 'role', 4, NULL, '{\"permission_ids\":[1,5,7,8,11,12,13,15,16]}', '', '', '2026-12-03 22:34:33'),
(268, 1, NULL, 'role_permissions_updated', 'role', 6, NULL, '{\"permission_ids\":[5,9,10,8119,37819,37820,37821,37822,37823,11]}', '', '', '2026-12-03 22:34:33'),
(269, 1, NULL, 'role_permissions_updated', 'role', 7, NULL, '{\"permission_ids\":[5,11,37819,37822]}', '', '', '2026-12-03 22:34:33'),
(270, 1, NULL, 'role_permissions_updated', 'role', 2, NULL, '{\"permission_ids\":[1,5]}', '', '', '2026-12-03 22:34:33'),
(271, 1, NULL, 'user_logged_out', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-03 22:45:34'),
(272, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-03 22:46:55'),
(273, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-04 19:01:27');
INSERT INTO `audit_logs` (`id`, `user_id`, `company_id`, `action`, `entity_type`, `entity_id`, `old_values`, `new_values`, `ip_address`, `user_agent`, `created_at`) VALUES
(274, 22, NULL, 'customer_registered', 'user', 22, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-04 19:02:38'),
(275, 22, NULL, 'user_logged_out', 'user', 22, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-04 19:16:23'),
(276, 22, NULL, 'user_logged_out', 'user', 22, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-04 19:16:34'),
(277, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-04 19:17:53'),
(278, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-04 19:25:25'),
(279, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-04 19:35:46'),
(280, 1, 1, 'bus_layout_updated', 'bus', 1, NULL, '{\"seats\":20,\"elements\":2}', '', '', '2026-12-04 19:47:21'),
(281, 1, NULL, 'contact_channel_updated', 'contact_channel', 1, '{\"id\":1,\"type\":\"phone\",\"title_ar\":\"الهاتف\",\"value\":\"+967 1 234 567\",\"description_ar\":\"الدعم والحجوزات من 08:00 إلى 20:00\",\"icon\":\"bi-telephone\",\"sort_order\":1,\"status\":\"active\",\"created_at\":\"2026-08-26 19:36:29\",\"updated_at\":\"2026-08-26 19:36:29\"}', '{\"type\":\"phone\",\"title_ar\":\"الهاتف\",\"value\":\"+967770105284\",\"description_ar\":\"الدعم والحجوزات من 08:00 إلى 20:00\",\"icon\":\"bi-telephone\",\"sort_order\":1,\"status\":\"active\",\"id\":1}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-04 22:26:01'),
(282, 1, NULL, 'contact_channel_updated', 'contact_channel', 1, '{\"id\":1,\"type\":\"phone\",\"title_ar\":\"الهاتف\",\"value\":\"+967770105284\",\"description_ar\":\"الدعم والحجوزات من 08:00 إلى 20:00\",\"icon\":\"bi-telephone\",\"sort_order\":1,\"status\":\"active\",\"created_at\":\"2026-08-26 19:36:29\",\"updated_at\":\"2026-12-04 22:26:01\"}', '{\"type\":\"phone\",\"title_ar\":\"الهاتف\",\"value\":\"+967 770105284\",\"description_ar\":\"الدعم والحجوزات من 08:00 إلى 20:00\",\"icon\":\"bi-telephone\",\"sort_order\":1,\"status\":\"active\",\"id\":1}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-04 22:26:46'),
(283, 1, NULL, 'contact_channel_updated', 'contact_channel', 2, '{\"id\":2,\"type\":\"whatsapp\",\"title_ar\":\"واتساب\",\"value\":\"+967 777 123 456\",\"description_ar\":\"رسائل سريعة لخدمة العملاء\",\"icon\":\"bi-whatsapp\",\"sort_order\":2,\"status\":\"active\",\"created_at\":\"2026-08-26 19:36:29\",\"updated_at\":\"2026-08-26 19:36:29\"}', '{\"type\":\"whatsapp\",\"title_ar\":\"واتساب\",\"value\":\"+967773656316\",\"description_ar\":\"رسائل سريعة لخدمة العملاء\",\"icon\":\"bi-whatsapp\",\"sort_order\":2,\"status\":\"active\",\"id\":2}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-04 22:27:18'),
(284, 1, NULL, 'cms_settings_updated', 'cms_settings', NULL, NULL, '{\"keys\":[\"disabled_page_behavior\"]}', '', '', '2026-12-04 22:48:10'),
(285, 1, NULL, 'cms_page_created', 'cms_page', 10, NULL, '{\"slug\":\"zz-test-6acf610b\",\"title_ar\":\"صفحة اختبار\",\"status\":\"draft\"}', '', '', '2026-12-04 22:48:10'),
(286, 1, NULL, 'cms_sections_synced', 'cms_page', 10, NULL, '{\"count\":2}', '', '', '2026-12-04 22:48:10'),
(287, 1, NULL, 'cms_page_status_changed', 'cms_page', 10, NULL, '{\"status\":\"published\"}', '', '', '2026-12-04 22:48:10'),
(288, 1, NULL, 'cms_page_created', 'cms_page', 11, NULL, '{\"slug\":\"zz-vt-c2b7c8\",\"title_ar\":\"vtest\",\"status\":\"draft\"}', '', '', '2026-12-04 22:49:12'),
(289, 1, NULL, 'cms_settings_updated', 'cms_settings', NULL, NULL, '{\"keys\":[\"disabled_page_behavior\"]}', '', '', '2026-12-04 22:49:50'),
(290, 1, NULL, 'cms_page_created', 'cms_page', 12, NULL, '{\"slug\":\"zz-test-7c2fb3e6\",\"title_ar\":\"صفحة اختبار\",\"status\":\"draft\"}', '', '', '2026-12-04 22:49:50'),
(291, 1, NULL, 'cms_sections_synced', 'cms_page', 12, NULL, '{\"count\":2}', '', '', '2026-12-04 22:49:50'),
(292, 1, NULL, 'cms_page_status_changed', 'cms_page', 12, NULL, '{\"status\":\"published\"}', '', '', '2026-12-04 22:49:50'),
(293, 1, NULL, 'cms_page_version_restored', 'cms_page', 12, NULL, '{\"version_id\":6}', '', '', '2026-12-04 22:49:50'),
(294, 1, NULL, 'cms_page_updated', 'cms_page', 12, '{\"slug\":\"zz-test-7c2fb3e6\",\"title_ar\":\"صفحة اختبار\",\"status\":\"published\"}', '{\"slug\":\"zz-test-7c2fb3e6-renamed\",\"title_ar\":\"صفحة اختبار 2\",\"status\":\"published\"}', '', '', '2026-12-04 22:49:50'),
(295, 1, NULL, 'cms_menu_created', 'cms_menu', 1, NULL, '{\"title_ar\":\"رابط اختبار\",\"location\":\"header\"}', '', '', '2026-12-04 22:49:50'),
(296, 1, NULL, 'cms_menu_updated', 'cms_menu', 1, NULL, '{\"title_ar\":\"رابط معدّل\",\"location\":\"footer\"}', '', '', '2026-12-04 22:49:50'),
(297, 1, NULL, 'contact_branch_created', 'contact_branch', 1, NULL, '{\"name_ar\":\"فرع اختبار\"}', '', '', '2026-12-04 22:49:50'),
(298, 1, NULL, 'contact_branch_updated', 'contact_branch', 1, NULL, '{\"name_ar\":\"فرع معدّل\"}', '', '', '2026-12-04 22:49:50'),
(299, 1, NULL, 'cms_media_folder_created', 'cms_media', 1, NULL, '{\"name_ar\":\"مجلد اختبار\"}', '', '', '2026-12-04 22:49:50'),
(300, 1, NULL, 'cms_media_folder_deleted', 'cms_media', 1, NULL, NULL, '', '', '2026-12-04 22:49:50'),
(301, 1, NULL, 'cms_page_deleted', 'cms_page', 12, '{\"slug\":\"zz-test-7c2fb3e6-renamed\",\"title_ar\":\"صفحة اختبار 2\"}', NULL, '', '', '2026-12-04 22:49:50'),
(302, NULL, NULL, 'cms_page_updated', 'cms_page', 1, '{\"slug\":\"home\",\"title_ar\":\"الصفحة الرئيسية\",\"status\":\"published\"}', '{\"slug\":\"home\",\"title_ar\":\"الرئيسية\",\"status\":\"published\"}', '', '', '2026-12-04 23:37:00'),
(303, NULL, NULL, 'cms_sections_synced', 'cms_page', 1, NULL, '{\"count\":2}', '', '', '2026-12-04 23:37:00'),
(304, NULL, NULL, 'cms_page_updated', 'cms_page', 2, '{\"slug\":\"about\",\"title_ar\":\"من نحن\",\"status\":\"published\"}', '{\"slug\":\"about\",\"title_ar\":\"من نحن\",\"status\":\"published\"}', '', '', '2026-12-04 23:37:00'),
(305, NULL, NULL, 'cms_sections_synced', 'cms_page', 2, NULL, '{\"count\":3}', '', '', '2026-12-04 23:37:00'),
(306, NULL, NULL, 'cms_page_updated', 'cms_page', 3, '{\"slug\":\"contact\",\"title_ar\":\"اتصل بنا\",\"status\":\"published\"}', '{\"slug\":\"contact\",\"title_ar\":\"اتصل بنا\",\"status\":\"published\"}', '', '', '2026-12-04 23:37:00'),
(307, NULL, NULL, 'cms_sections_synced', 'cms_page', 3, NULL, '{\"count\":2}', '', '', '2026-12-04 23:37:00'),
(308, NULL, NULL, 'cms_page_updated', 'cms_page', 4, '{\"slug\":\"privacy\",\"title_ar\":\"سياسة الخصوصية\",\"status\":\"published\"}', '{\"slug\":\"privacy\",\"title_ar\":\"سياسة الخصوصية\",\"status\":\"published\"}', '', '', '2026-12-04 23:37:00'),
(309, NULL, NULL, 'cms_sections_synced', 'cms_page', 4, NULL, '{\"count\":2}', '', '', '2026-12-04 23:37:00'),
(310, NULL, NULL, 'cms_page_updated', 'cms_page', 5, '{\"slug\":\"terms\",\"title_ar\":\"الشروط والأحكام\",\"status\":\"published\"}', '{\"slug\":\"terms\",\"title_ar\":\"الشروط والأحكام\",\"status\":\"published\"}', '', '', '2026-12-04 23:37:00'),
(311, NULL, NULL, 'cms_sections_synced', 'cms_page', 5, NULL, '{\"count\":2}', '', '', '2026-12-04 23:37:00'),
(312, NULL, NULL, 'cms_page_updated', 'cms_page', 6, '{\"slug\":\"developers\",\"title_ar\":\"مركز المطورين\",\"status\":\"published\"}', '{\"slug\":\"developers\",\"title_ar\":\"مركز المطورين\",\"status\":\"published\"}', '', '', '2026-12-04 23:37:00'),
(313, NULL, NULL, 'cms_sections_synced', 'cms_page', 6, NULL, '{\"count\":5}', '', '', '2026-12-04 23:37:00'),
(314, NULL, NULL, 'cms_page_updated', 'cms_page', 7, '{\"slug\":\"api-docs\",\"title_ar\":\"واجهة API\",\"status\":\"published\"}', '{\"slug\":\"api-docs\",\"title_ar\":\"توثيق واجهة API\",\"status\":\"published\"}', '', '', '2026-12-04 23:37:00'),
(315, NULL, NULL, 'cms_sections_synced', 'cms_page', 7, NULL, '{\"count\":3}', '', '', '2026-12-04 23:37:00'),
(316, NULL, NULL, 'cms_page_updated', 'cms_page', 8, '{\"slug\":\"faq\",\"title_ar\":\"الأسئلة الشائعة\",\"status\":\"published\"}', '{\"slug\":\"faq\",\"title_ar\":\"الأسئلة الشائعة\",\"status\":\"published\"}', '', '', '2026-12-04 23:37:00'),
(317, NULL, NULL, 'cms_sections_synced', 'cms_page', 8, NULL, '{\"count\":2}', '', '', '2026-12-04 23:37:00'),
(318, NULL, NULL, 'cms_page_updated', 'cms_page', 9, '{\"slug\":\"services\",\"title_ar\":\"الخدمات\",\"status\":\"published\"}', '{\"slug\":\"services\",\"title_ar\":\"خدمات المنصة\",\"status\":\"published\"}', '', '', '2026-12-04 23:37:00'),
(319, NULL, NULL, 'cms_sections_synced', 'cms_page', 9, NULL, '{\"count\":2}', '', '', '2026-12-04 23:37:00'),
(320, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Trae/1.107.1 Chrome/142.0.7444.235 Electron/39.2.7 Safari/537.36', '2026-12-04 23:47:32'),
(321, 1, NULL, 'city_created', 'city', 26, NULL, '{\"status\":\"active\",\"languages\":[\"ar\",\"en\"]}', '', '', '2026-12-05 01:28:24'),
(322, 1, NULL, 'city_updated', 'city', 26, NULL, '{\"name_ar\":\"مدينة اختبار الترجمة 1796423304\",\"languages\":[\"en\",\"ar\"]}', '', '', '2026-12-05 01:28:24'),
(323, NULL, NULL, 'cms_menu_created', 'cms_menu', 2, NULL, '{\"title_ar\":\"من نحن\",\"location\":\"header\"}', '', '', '2026-12-05 01:55:51'),
(324, NULL, NULL, 'cms_menu_created', 'cms_menu', 3, NULL, '{\"title_ar\":\"اتصل بنا\",\"location\":\"header\"}', '', '', '2026-12-05 01:55:51'),
(325, NULL, NULL, 'cms_menu_created', 'cms_menu', 4, NULL, '{\"title_ar\":\"السياسة والخصوصية\",\"location\":\"header\"}', '', '', '2026-12-05 01:55:51'),
(326, NULL, NULL, 'cms_menu_created', 'cms_menu', 5, NULL, '{\"title_ar\":\"مركز المطورين \\/ API\",\"location\":\"header\"}', '', '', '2026-12-05 01:55:51'),
(327, NULL, NULL, 'cms_menu_created', 'cms_menu', 6, NULL, '{\"title_ar\":\"الرئيسية\",\"location\":\"footer\"}', '', '', '2026-12-05 01:55:51'),
(328, NULL, NULL, 'cms_menu_created', 'cms_menu', 7, NULL, '{\"title_ar\":\"من نحن\",\"location\":\"footer\"}', '', '', '2026-12-05 01:55:51'),
(329, NULL, NULL, 'cms_menu_created', 'cms_menu', 8, NULL, '{\"title_ar\":\"اتصل بنا\",\"location\":\"footer\"}', '', '', '2026-12-05 01:55:51'),
(330, NULL, NULL, 'cms_menu_created', 'cms_menu', 9, NULL, '{\"title_ar\":\"السياسة والخصوصية\",\"location\":\"footer\"}', '', '', '2026-12-05 01:55:51'),
(331, NULL, NULL, 'cms_menu_created', 'cms_menu', 10, NULL, '{\"title_ar\":\"مركز المطورين \\/ API\",\"location\":\"footer\"}', '', '', '2026-12-05 01:55:51'),
(332, NULL, NULL, 'cms_menu_created', 'cms_menu', 11, NULL, '{\"title_ar\":\"البحث عن رحلة\",\"location\":\"footer\"}', '', '', '2026-12-05 01:55:51'),
(333, NULL, NULL, 'cms_menu_created', 'cms_menu', 12, NULL, '{\"title_ar\":\"خدمات المنصة\",\"location\":\"services\"}', '', '', '2026-12-05 01:55:51'),
(334, NULL, NULL, 'cms_menu_created', 'cms_menu', 13, NULL, '{\"title_ar\":\"الأسئلة الشائعة\",\"location\":\"services\"}', '', '', '2026-12-05 01:55:51'),
(335, NULL, NULL, 'cms_menu_created', 'cms_menu', 14, NULL, '{\"title_ar\":\"توثيق واجهة API\",\"location\":\"services\"}', '', '', '2026-12-05 01:55:51'),
(336, NULL, NULL, 'cms_menu_created', 'cms_menu', 15, NULL, '{\"title_ar\":\"اتصل بنا\",\"location\":\"contact\"}', '', '', '2026-12-05 01:55:51'),
(337, NULL, NULL, 'cms_menu_created', 'cms_menu', 16, NULL, '{\"title_ar\":\"الرئيسية\",\"location\":\"quick\"}', '', '', '2026-12-05 01:55:51'),
(338, NULL, NULL, 'cms_menu_created', 'cms_menu', 17, NULL, '{\"title_ar\":\"حجوزاتي\",\"location\":\"quick\"}', '', '', '2026-12-05 01:55:51'),
(339, 1, 4, 'bus_created', 'bus', 5, NULL, '{\"bus_number\":\"NOOR-220\",\"seat_count\":52}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-05 02:11:45'),
(340, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-06 23:04:16'),
(341, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-07 00:55:59'),
(342, 1, 2, 'booking_created', 'booking', 65, NULL, '{\"status\":\"pending\",\"booking_number\":\"BK-2026-518694\",\"customer_name\":\"عميل غير مسمى\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-07 01:00:28'),
(343, 1, 2, 'booking_confirmed', 'booking', 65, '{\"status\":\"pending\"}', '{\"status\":\"confirmed\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-07 01:02:45'),
(344, 1, 2, 'booking_created', 'booking', 66, NULL, '{\"status\":\"pending\",\"booking_number\":\"BK-2026-854928\",\"customer_name\":\"عميل غير مسمى\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-07 01:46:14'),
(345, NULL, 2, 'booking_expired_on_request', 'booking', 66, '{\"status\":\"pending\"}', '{\"status\":\"expired\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-07 02:17:23'),
(346, 1, 4, 'trip_status_updated', 'trip', 19, NULL, '{\"status\":\"boarding\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-07 02:21:06'),
(347, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Trae/1.107.1 Chrome/142.0.7444.235 Electron/39.2.7 Safari/537.36', '2026-12-07 02:34:10'),
(348, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-08 01:39:18'),
(349, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-08 03:17:48'),
(350, 1, NULL, 'user_logged_in_otp', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-08 04:40:48'),
(351, 1, NULL, 'user_logged_in_otp', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-08 17:11:40'),
(352, 1, NULL, 'user_logged_out', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-08 17:21:36'),
(353, 1, NULL, 'user_logged_in_otp', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-08 18:24:17'),
(354, 1, NULL, 'admin_user_deleted', 'user', 20, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-08 18:26:26'),
(355, 1, NULL, 'admin_user_deleted', 'user', 22, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-08 18:26:33'),
(356, 1, NULL, 'admin_user_deleted', 'user', 6, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-08 18:26:38'),
(357, 1, NULL, 'admin_user_deleted', 'user', 3, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-08 18:26:44'),
(358, 1, NULL, 'admin_user_deleted', 'user', 21, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-08 18:26:48'),
(359, 1, NULL, 'user_logged_out', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-08 18:35:45'),
(360, 1, NULL, 'user_logged_out', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-08 18:35:49'),
(361, 1, NULL, 'user_logged_in_otp', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-08 18:39:18'),
(362, 23, NULL, 'customer_registered', 'user', 23, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-08 18:41:55'),
(363, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-08 18:48:24'),
(364, 24, NULL, 'customer_registered', 'user', 24, NULL, NULL, '::1', 'curl/8.21.0', '2026-12-08 18:49:13'),
(365, 1, NULL, 'password_policy_updated', 'site_settings', 1, NULL, '{\"password_policy\":\"optional\",\"password_min_length\":10}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-08 18:51:37'),
(366, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '100.101.139.47', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-08 20:59:17'),
(367, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-08 21:13:34'),
(368, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-08 21:28:51'),
(369, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '127.0.0.1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-08 21:29:27'),
(370, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-08 21:44:47'),
(371, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-08 22:20:17'),
(372, 1, NULL, 'user_logged_out', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-08 22:32:10'),
(373, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-08 22:40:21'),
(374, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-08 22:56:17'),
(375, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-09 00:29:55'),
(376, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-10 19:10:33'),
(377, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-10 19:19:52'),
(378, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-10 20:34:40'),
(379, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '100.101.139.47', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Mobile Safari/537.36', '2026-12-10 21:36:57'),
(380, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-10 21:38:06'),
(381, 1, NULL, 'admin_user_deleted', 'user', 4, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-10 21:42:13'),
(382, 1, 2, 'admin_user_created', 'user', 25, NULL, '{\"role_code\":\"company_admin\",\"status\":\"active\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-10 21:46:48'),
(383, 25, 2, 'user_logged_in', 'user', 25, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-10 21:47:47'),
(384, 1, 2, 'agent_created_by_admin', 'agent', 5, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-10 22:19:56'),
(385, 26, 2, 'user_logged_in', 'user', 26, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-10 22:20:19'),
(386, 25, 2, 'user_logged_in', 'user', 25, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-10 22:41:45'),
(387, 27, NULL, 'customer_registered', 'user', 27, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-10 23:04:10'),
(388, 27, 2, 'booking_created', 'booking', 67, NULL, '{\"status\":\"pending\",\"booking_number\":\"BK-2026-470357\",\"customer_name\":\"العاصفة الرقمية\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-10 23:04:54'),
(389, 1, NULL, 'password_policy_updated', 'site_settings', 1, NULL, '{\"password_policy\":\"optional\",\"password_min_length\":10}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-10 23:05:06'),
(390, 1, NULL, 'user_logged_out', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-10 23:25:07'),
(391, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-10 23:32:50'),
(392, 1, NULL, 'user_logged_in', 'user', 1, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-10 23:32:50'),
(393, 1, NULL, 'admin_user_deleted', 'user', 25, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-10 23:34:59'),
(394, NULL, 2, 'booking_expired_on_request', 'booking', 67, '{\"status\":\"pending\"}', '{\"status\":\"expired\"}', '100.101.139.47', 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Mobile Safari/537.36', '2026-12-10 23:38:06'),
(395, 1, 2, 'admin_user_created', 'user', 28, NULL, '{\"role_code\":\"company_admin\",\"status\":\"active\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-11 00:09:08'),
(396, 28, NULL, 'otp_requested', 'otp_challenge', NULL, NULL, '{\"purpose\":\"login\",\"channel\":\"email\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-11 00:09:44'),
(397, 28, NULL, 'otp_requested', 'otp_challenge', NULL, NULL, '{\"purpose\":\"login\",\"channel\":\"email\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-11 00:09:57'),
(398, 28, NULL, 'otp_verified', 'otp_challenge', 24, NULL, '{\"purpose\":\"login\",\"channel\":\"email\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-11 00:10:14'),
(399, 28, 2, 'user_logged_in_otp', 'user', 28, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-11 00:10:14'),
(418, 1, 2, 'admin_user_updated', 'user', 26, NULL, '{\"status\":\"active\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-11 00:42:32'),
(419, 26, NULL, 'otp_requested', 'otp_challenge', NULL, NULL, '{\"purpose\":\"login\",\"channel\":\"email\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-11 00:43:17'),
(420, 26, NULL, 'otp_verified', 'otp_challenge', 26, NULL, '{\"purpose\":\"login\",\"channel\":\"email\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-11 00:43:45'),
(421, 26, 2, 'user_logged_in_otp', 'user', 26, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-11 00:43:45'),
(422, 28, NULL, 'otp_requested', 'otp_challenge', NULL, NULL, '{\"purpose\":\"login\",\"channel\":\"email\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-11 01:23:56'),
(423, 28, NULL, 'otp_requested', 'otp_challenge', NULL, NULL, '{\"purpose\":\"login\",\"channel\":\"email\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-11 01:24:08'),
(424, 28, NULL, 'otp_resent', 'otp_challenge', 27, NULL, '{\"purpose\":\"login\",\"channel\":\"email\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-11 01:25:53'),
(425, 28, NULL, 'otp_verified', 'otp_challenge', 27, NULL, '{\"purpose\":\"login\",\"channel\":\"email\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-11 01:26:10'),
(426, 28, 2, 'user_logged_in_otp', 'user', 28, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-11 01:26:10'),
(427, 26, NULL, 'otp_requested', 'otp_challenge', NULL, NULL, '{\"purpose\":\"login\",\"channel\":\"email\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-11 01:33:12'),
(428, 26, NULL, 'otp_verified', 'otp_challenge', 29, NULL, '{\"purpose\":\"login\",\"channel\":\"email\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-11 01:33:44'),
(429, 26, 2, 'user_logged_in_otp', 'user', 26, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-11 01:33:44'),
(430, 28, NULL, 'otp_requested', 'otp_challenge', NULL, NULL, '{\"purpose\":\"login\",\"channel\":\"email\"}', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-11 01:47:43'),
(431, 28, 2, 'user_logged_in', 'user', 28, NULL, NULL, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-11 01:48:30');

-- --------------------------------------------------------

--
-- بنية الجدول `banks`
--

CREATE TABLE `banks` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `name_ar` varchar(180) NOT NULL,
  `account_name_ar` varchar(180) NOT NULL,
  `account_number` varchar(128) NOT NULL,
  `iban` varchar(128) DEFAULT NULL,
  `branch_name_ar` varchar(180) DEFAULT NULL,
  `notes_ar` varchar(500) DEFAULT NULL,
  `currency_id` bigint(20) UNSIGNED NOT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `banks`
--

INSERT INTO `banks` (`id`, `name_ar`, `account_name_ar`, `account_number`, `iban`, `branch_name_ar`, `notes_ar`, `currency_id`, `is_active`, `created_at`, `updated_at`) VALUES
(1, 'الكريمي', 'الغزالي للسفريات والسياحة', '75767864', NULL, 'معبر', NULL, 1, 1, '2026-08-27 01:07:20', '2026-08-27 01:07:20');

-- --------------------------------------------------------

--
-- بنية الجدول `bookings`
--

CREATE TABLE `bookings` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `booking_number` varchar(32) NOT NULL,
  `company_id` bigint(20) UNSIGNED NOT NULL,
  `trip_id` bigint(20) UNSIGNED NOT NULL,
  `customer_id` bigint(20) UNSIGNED DEFAULT NULL,
  `agent_id` bigint(20) UNSIGNED DEFAULT NULL,
  `created_by_user_id` bigint(20) UNSIGNED NOT NULL,
  `source` enum('website','admin','agent','android','iphone','api') NOT NULL DEFAULT 'website',
  `currency_id` bigint(20) UNSIGNED NOT NULL,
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
  `status` enum('pending','confirmed','cancelled','rejected','completed','expired') NOT NULL DEFAULT 'pending',
  `payment_status` enum('unpaid','pending','paid','refunded') NOT NULL DEFAULT 'unpaid',
  `held_until` datetime NOT NULL,
  `confirmed_at` datetime DEFAULT NULL,
  `rejected_at` datetime DEFAULT NULL,
  `cancelled_at` datetime DEFAULT NULL,
  `cancellation_reason` varchar(500) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `bookings`
--

INSERT INTO `bookings` (`id`, `booking_number`, `company_id`, `trip_id`, `customer_id`, `agent_id`, `created_by_user_id`, `source`, `currency_id`, `subtotal_amount`, `discount_amount`, `commission_amount`, `agent_commission_type`, `agent_commission_rate`, `company_cost_amount`, `company_payable_amount`, `platform_commission_amount`, `total_amount`, `tax_amount`, `tax_rate`, `tax_snapshot_json`, `exchange_rate_used`, `status`, `payment_status`, `held_until`, `confirmed_at`, `rejected_at`, `cancelled_at`, `cancellation_reason`, `created_at`, `updated_at`) VALUES
(1, 'BK-2026-001171', 2, 3, 4, NULL, 5, 'website', 1, 45000.00, 0.00, 0.00, NULL, 0.0000, 40000.00, 40000.00, 5000.00, 45000.00, NULL, NULL, NULL, NULL, 'expired', 'unpaid', '2026-08-26 22:59:56', NULL, NULL, '2026-08-26 23:02:34', 'انتهت مهلة تأكيد الحجز وتم تحرير المقاعد.', '2026-08-26 22:29:56', '2026-08-26 23:02:34'),
(5, 'BK-2026-860382', 2, 3, 6, NULL, 9, 'website', 1, 50000.00, 0.00, 0.00, NULL, 0.0000, 40000.00, 40000.00, 10000.00, 50000.00, NULL, NULL, NULL, NULL, 'confirmed', 'pending', '2026-08-27 01:48:09', '2026-08-26 22:20:53', NULL, NULL, NULL, '2026-08-26 22:18:09', '2026-08-26 22:20:53'),
(31, 'BK-2026-761472', 2, 3, 8, NULL, 11, 'website', 1, 60000.00, 0.00, 0.00, NULL, 0.0000, 40000.00, 40000.00, 20000.00, 60000.00, NULL, NULL, NULL, NULL, 'confirmed', 'pending', '2026-08-27 02:41:51', '2026-08-26 23:12:33', NULL, NULL, NULL, '2026-08-26 23:11:51', '2026-08-26 23:12:33'),
(35, 'BK-2026-754122', 1, 1, NULL, NULL, 1, 'admin', 1, 20000.00, 0.00, 0.00, NULL, 0.0000, 15000.00, 15000.00, 5000.00, 20000.00, NULL, NULL, NULL, NULL, 'confirmed', 'paid', '2026-08-27 04:44:39', '2026-08-27 01:14:39', NULL, NULL, NULL, '2026-08-27 01:14:39', '2026-08-27 01:14:39'),
(36, 'BK-2026-257818', 1, 1, NULL, NULL, 1, 'admin', 1, 20000.00, 0.00, 0.00, NULL, 0.0000, 15000.00, 15000.00, 5000.00, 20000.00, NULL, NULL, NULL, NULL, 'confirmed', 'paid', '2026-08-27 04:44:39', '2026-08-27 01:14:39', NULL, NULL, NULL, '2026-08-27 01:14:39', '2026-08-27 01:14:39'),
(38, 'BK-2026-112062', 1, 1, NULL, NULL, 1, 'admin', 1, 20000.00, 0.00, 0.00, NULL, 0.0000, 15000.00, 15000.00, 5000.00, 20000.00, NULL, NULL, NULL, NULL, 'confirmed', 'paid', '2026-08-27 04:45:23', '2026-08-27 01:15:23', NULL, NULL, NULL, '2026-08-27 01:15:23', '2026-08-27 01:15:23'),
(39, 'BK-2026-091397', 1, 1, NULL, NULL, 1, 'admin', 1, 20000.00, 0.00, 0.00, NULL, 0.0000, 15000.00, 15000.00, 5000.00, 20000.00, NULL, NULL, NULL, NULL, 'confirmed', 'paid', '2026-08-27 04:45:23', '2026-08-27 01:15:23', NULL, NULL, NULL, '2026-08-27 01:15:23', '2026-08-27 01:15:23'),
(40, 'BK-2026-677629', 1, 1, NULL, 3, 12, 'agent', 1, 20000.00, 0.00, 0.00, 'percentage', 0.0000, 15000.00, 15000.00, 5000.00, 20000.00, NULL, NULL, NULL, NULL, 'confirmed', 'paid', '2026-08-27 04:45:23', '2026-08-27 01:15:23', NULL, NULL, NULL, '2026-08-27 01:15:23', '2026-08-27 01:15:23'),
(41, 'BK-2026-757733', 1, 1, NULL, NULL, 1, 'admin', 1, 20000.00, 0.00, 0.00, NULL, 0.0000, 15000.00, 15000.00, 5000.00, 20000.00, NULL, NULL, NULL, NULL, 'confirmed', 'paid', '2026-08-27 04:45:59', '2026-08-27 01:15:59', NULL, NULL, NULL, '2026-08-27 01:15:59', '2026-08-27 01:15:59'),
(42, 'BK-2026-395192', 1, 1, NULL, NULL, 1, 'admin', 1, 20000.00, 0.00, 0.00, NULL, 0.0000, 15000.00, 15000.00, 5000.00, 20000.00, NULL, NULL, NULL, NULL, 'confirmed', 'paid', '2026-08-27 04:45:59', '2026-08-27 01:15:59', NULL, NULL, NULL, '2026-08-27 01:15:59', '2026-08-27 01:15:59'),
(43, 'BK-2026-364073', 1, 1, NULL, 3, 12, 'agent', 1, 20000.00, 0.00, 0.00, 'percentage', 0.0000, 15000.00, 15000.00, 5000.00, 20000.00, NULL, NULL, NULL, NULL, 'confirmed', 'paid', '2026-08-27 04:45:59', '2026-08-27 01:15:59', NULL, NULL, NULL, '2026-08-27 01:15:59', '2026-08-27 01:15:59'),
(61, 'BK-2026-147267', 2, 7, NULL, NULL, 1, 'admin', 1, 50000.00, 0.00, 0.00, NULL, 0.0000, 40000.00, 40000.00, 10000.00, 50000.00, NULL, NULL, NULL, NULL, 'expired', 'unpaid', '2026-08-28 01:34:42', NULL, NULL, '2026-08-29 19:05:15', 'انتهت مهلة تأكيد الحجز وتم تحرير المقاعد.', '2026-08-27 15:04:43', '2026-08-29 19:05:15'),
(62, 'BK-2026-321289', 2, 7, 9, NULL, 13, 'website', 1, 50000.00, 0.00, 0.00, NULL, 0.0000, 40000.00, 40000.00, 10000.00, 50000.00, 0.00, NULL, '{\"enabled\":0,\"tax_rate\":null,\"tax_label_ar\":null,\"subtotal\":\"50000.00\",\"tax_amount\":\"0.00\",\"total\":\"50000.00\"}', NULL, 'expired', 'unpaid', '2026-08-28 05:02:29', NULL, NULL, '2026-08-29 19:05:15', 'انتهت مهلة تأكيد الحجز وتم تحرير المقاعد.', '2026-08-27 18:32:29', '2026-08-29 19:05:15'),
(63, 'BK-2026-062371', 2, 10, NULL, NULL, 1, 'admin', 1, 50000.00, 0.00, 0.00, NULL, 0.0000, 40000.00, 40000.00, 10000.00, 50000.00, 0.00, NULL, '{\"enabled\":0,\"tax_rate\":null,\"tax_label_ar\":null,\"subtotal\":\"50000.00\",\"tax_amount\":\"0.00\",\"total\":\"50000.00\"}', NULL, 'confirmed', 'pending', '2026-09-05 16:01:40', '2026-09-05 05:32:15', NULL, NULL, NULL, '2026-09-05 05:31:40', '2026-09-05 05:32:15'),
(64, 'BK-2026-984916', 4, 18, 10, NULL, 14, 'website', 3, 250.00, 0.00, 0.00, NULL, 0.0000, 150.00, 150.00, 100.00, 250.00, 0.00, NULL, '{\"enabled\":0,\"tax_rate\":null,\"tax_label_ar\":null,\"subtotal\":\"250.00\",\"tax_amount\":\"0.00\",\"total\":\"250.00\"}', NULL, 'confirmed', 'pending', '2026-09-06 18:14:17', '2026-09-06 07:45:30', NULL, NULL, NULL, '2026-09-06 07:44:17', '2026-09-06 07:45:30'),
(65, 'BK-2026-518694', 2, 33, NULL, NULL, 1, 'admin', 1, 50000.00, 0.00, 0.00, NULL, 0.0000, 40000.00, 40000.00, 10000.00, 50000.00, 0.00, NULL, '{\"enabled\":0,\"tax_rate\":null,\"tax_label_ar\":null,\"subtotal\":\"50000.00\",\"tax_amount\":\"0.00\",\"total\":\"50000.00\"}', NULL, 'confirmed', 'pending', '2026-12-07 01:30:28', '2026-12-07 01:02:45', NULL, NULL, NULL, '2026-12-07 01:00:28', '2026-12-07 01:02:45'),
(66, 'BK-2026-854928', 2, 27, NULL, NULL, 1, 'admin', 1, 50000.00, 0.00, 0.00, NULL, 0.0000, 40000.00, 40000.00, 10000.00, 50000.00, 0.00, NULL, '{\"enabled\":0,\"tax_rate\":null,\"tax_label_ar\":null,\"subtotal\":\"50000.00\",\"tax_amount\":\"0.00\",\"total\":\"50000.00\"}', NULL, 'expired', 'unpaid', '2026-12-07 02:16:14', NULL, NULL, '2026-12-07 02:17:23', 'انتهت مهلة تأكيد الحجز وتم تحرير المقاعد.', '2026-12-07 01:46:14', '2026-12-07 02:17:23'),
(67, 'BK-2026-470357', 2, 31, 16, NULL, 27, 'website', 1, 50000.00, 0.00, 0.00, NULL, 0.0000, 40000.00, 40000.00, 10000.00, 50000.00, 0.00, NULL, '{\"enabled\":0,\"tax_rate\":null,\"tax_label_ar\":null,\"subtotal\":\"50000.00\",\"tax_amount\":\"0.00\",\"total\":\"50000.00\"}', NULL, 'expired', 'unpaid', '2026-12-10 23:34:54', NULL, NULL, '2026-12-10 23:38:06', 'انتهت مهلة تأكيد الحجز وتم تحرير المقاعد.', '2026-12-10 23:04:54', '2026-12-10 23:38:06');

-- --------------------------------------------------------

--
-- بنية الجدول `booking_passengers`
--

CREATE TABLE `booking_passengers` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `booking_id` bigint(20) UNSIGNED NOT NULL,
  `passenger_id` bigint(20) UNSIGNED NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `booking_passengers`
--

INSERT INTO `booking_passengers` (`id`, `booking_id`, `passenger_id`, `created_at`) VALUES
(1, 1, 1, '2026-08-26 22:29:56'),
(4, 5, 4, '2026-08-26 22:18:09'),
(5, 31, 5, '2026-08-26 23:11:51'),
(6, 35, 6, '2026-08-27 01:14:39'),
(7, 36, 7, '2026-08-27 01:14:39'),
(8, 38, 8, '2026-08-27 01:15:23'),
(9, 39, 9, '2026-08-27 01:15:23'),
(10, 40, 10, '2026-08-27 01:15:23'),
(11, 41, 11, '2026-08-27 01:15:59'),
(12, 42, 12, '2026-08-27 01:15:59'),
(13, 43, 13, '2026-08-27 01:15:59'),
(24, 61, 24, '2026-08-27 15:04:43'),
(25, 62, 25, '2026-08-27 18:32:29'),
(26, 63, 26, '2026-09-05 05:31:40'),
(27, 64, 27, '2026-09-06 07:44:17'),
(28, 65, 28, '2026-12-07 01:00:28'),
(29, 66, 29, '2026-12-07 01:46:14'),
(30, 67, 30, '2026-12-10 23:04:54');

-- --------------------------------------------------------

--
-- بنية الجدول `booking_requests`
--

CREATE TABLE `booking_requests` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `request_number` varchar(32) NOT NULL,
  `booking_id` bigint(20) UNSIGNED NOT NULL,
  `trip_id` bigint(20) UNSIGNED DEFAULT NULL,
  `company_id` bigint(20) UNSIGNED DEFAULT NULL,
  `agent_id` bigint(20) UNSIGNED DEFAULT NULL,
  `requested_by_user_id` bigint(20) UNSIGNED NOT NULL,
  `request_type` enum('cancel','modify','route_change') NOT NULL,
  `status` enum('new','under_review','approved','rejected','executed','cancelled') NOT NULL DEFAULT 'new',
  `current_summary` varchar(600) DEFAULT NULL,
  `requested_changes_json` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`requested_changes_json`)),
  `reason` varchar(500) DEFAULT NULL,
  `decision_reason` varchar(500) DEFAULT NULL,
  `ticket_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `penalty_rate` decimal(6,3) NOT NULL DEFAULT 0.000,
  `penalty_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `refund_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `currency_id` bigint(20) UNSIGNED DEFAULT NULL,
  `fee_snapshot_json` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`fee_snapshot_json`)),
  `refund_status` enum('none','pending','refunded') NOT NULL DEFAULT 'none',
  `handled_by_user_id` bigint(20) UNSIGNED DEFAULT NULL,
  `handled_at` datetime DEFAULT NULL,
  `executed_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- بنية الجدول `booking_request_logs`
--

CREATE TABLE `booking_request_logs` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `request_id` bigint(20) UNSIGNED NOT NULL,
  `action` varchar(64) NOT NULL,
  `from_status` varchar(32) DEFAULT NULL,
  `to_status` varchar(32) DEFAULT NULL,
  `actor_user_id` bigint(20) UNSIGNED DEFAULT NULL,
  `notes` varchar(500) DEFAULT NULL,
  `meta_json` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`meta_json`)),
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- بنية الجدول `booking_seats`
--

CREATE TABLE `booking_seats` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `booking_id` bigint(20) UNSIGNED NOT NULL,
  `booking_passenger_id` bigint(20) UNSIGNED NOT NULL,
  `bus_seat_id` bigint(20) UNSIGNED NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `booking_seats`
--

INSERT INTO `booking_seats` (`id`, `booking_id`, `booking_passenger_id`, `bus_seat_id`, `created_at`) VALUES
(1, 1, 1, 32, '2026-08-26 22:29:56'),
(4, 5, 4, 33, '2026-08-26 22:18:09'),
(5, 31, 5, 32, '2026-08-26 23:11:51'),
(6, 35, 6, 1, '2026-08-27 01:14:39'),
(7, 36, 7, 2, '2026-08-27 01:14:39'),
(8, 38, 8, 3, '2026-08-27 01:15:23'),
(9, 39, 9, 4, '2026-08-27 01:15:23'),
(10, 40, 10, 5, '2026-08-27 01:15:23'),
(11, 41, 11, 6, '2026-08-27 01:15:59'),
(12, 42, 12, 7, '2026-08-27 01:15:59'),
(13, 43, 13, 8, '2026-08-27 01:15:59'),
(24, 61, 24, 60, '2026-08-27 15:04:43'),
(25, 62, 25, 32, '2026-08-27 18:32:29'),
(26, 63, 26, 32, '2026-09-05 05:31:40'),
(27, 64, 27, 103, '2026-09-06 07:44:17'),
(28, 65, 28, 65, '2026-12-07 01:00:28'),
(29, 66, 29, 69, '2026-12-07 01:46:14'),
(30, 67, 30, 33, '2026-12-10 23:04:54');

-- --------------------------------------------------------

--
-- بنية الجدول `booking_segments`
--

CREATE TABLE `booking_segments` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `booking_id` bigint(20) UNSIGNED NOT NULL,
  `route_segment_id` bigint(20) UNSIGNED NOT NULL,
  `origin_stop_order` smallint(5) UNSIGNED NOT NULL,
  `destination_stop_order` smallint(5) UNSIGNED NOT NULL,
  `origin_name_ar` varchar(180) NOT NULL,
  `destination_name_ar` varchar(180) NOT NULL,
  `company_unit_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `unit_amount` decimal(14,2) NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `booking_segments`
--

INSERT INTO `booking_segments` (`id`, `booking_id`, `route_segment_id`, `origin_stop_order`, `destination_stop_order`, `origin_name_ar`, `destination_name_ar`, `company_unit_amount`, `unit_amount`, `created_at`) VALUES
(1, 1, 3, 2, 3, 'محطة معبر', 'محطة جده', 40000.00, 45000.00, '2026-08-26 22:29:56'),
(5, 5, 3, 2, 3, 'محطة معبر', 'محطة جده', 40000.00, 50000.00, '2026-08-26 22:18:09'),
(31, 31, 2, 1, 3, 'محطة صنعاء المركزية', 'محطة جده', 40000.00, 60000.00, '2026-08-26 23:11:51'),
(35, 35, 1, 1, 2, 'محطة صنعاء المركزية', 'محطة تعز الرئيسية', 15000.00, 20000.00, '2026-08-27 01:14:39'),
(36, 36, 1, 1, 2, 'محطة صنعاء المركزية', 'محطة تعز الرئيسية', 15000.00, 20000.00, '2026-08-27 01:14:39'),
(38, 38, 1, 1, 2, 'محطة صنعاء المركزية', 'محطة تعز الرئيسية', 15000.00, 20000.00, '2026-08-27 01:15:23'),
(39, 39, 1, 1, 2, 'محطة صنعاء المركزية', 'محطة تعز الرئيسية', 15000.00, 20000.00, '2026-08-27 01:15:23'),
(40, 40, 1, 1, 2, 'محطة صنعاء المركزية', 'محطة تعز الرئيسية', 15000.00, 20000.00, '2026-08-27 01:15:23'),
(41, 41, 1, 1, 2, 'محطة صنعاء المركزية', 'محطة تعز الرئيسية', 15000.00, 20000.00, '2026-08-27 01:15:59'),
(42, 42, 1, 1, 2, 'محطة صنعاء المركزية', 'محطة تعز الرئيسية', 15000.00, 20000.00, '2026-08-27 01:15:59'),
(43, 43, 1, 1, 2, 'محطة صنعاء المركزية', 'محطة تعز الرئيسية', 15000.00, 20000.00, '2026-08-27 01:15:59'),
(61, 61, 2, 1, 3, 'محطة صنعاء المركزية', 'محطة جده', 40000.00, 50000.00, '2026-08-27 15:04:43'),
(62, 62, 2, 1, 3, 'محطة صنعاء المركزية', 'محطة جده', 40000.00, 50000.00, '2026-08-27 18:32:29'),
(63, 63, 2, 1, 3, 'محطة صنعاء المركزية', 'محطة جده', 40000.00, 50000.00, '2026-09-05 05:31:40'),
(64, 64, 4, 1, 2, 'محطة الرياض', 'محطة ذمار', 150.00, 250.00, '2026-09-06 07:44:17'),
(65, 65, 2, 1, 3, 'محطة صنعاء المركزية', 'محطة جده', 40000.00, 50000.00, '2026-12-07 01:00:28'),
(66, 66, 2, 1, 3, 'محطة صنعاء المركزية', 'محطة جده', 40000.00, 50000.00, '2026-12-07 01:46:14'),
(67, 67, 2, 1, 3, 'محطة صنعاء المركزية', 'محطة جده', 40000.00, 50000.00, '2026-12-10 23:04:54');

-- --------------------------------------------------------

--
-- بنية الجدول `buses`
--

CREATE TABLE `buses` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `company_id` bigint(20) UNSIGNED NOT NULL,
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
  `model_year` smallint(5) UNSIGNED DEFAULT NULL,
  `seat_count` smallint(5) UNSIGNED NOT NULL,
  `floor_count` tinyint(3) UNSIGNED NOT NULL DEFAULT 1,
  `status` enum('active','maintenance','inactive') NOT NULL DEFAULT 'active',
  `is_virtual` tinyint(1) NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `buses`
--

INSERT INTO `buses` (`id`, `company_id`, `name_ar`, `bus_number`, `plate_number`, `bus_type`, `is_air_conditioned`, `has_usb_charging`, `has_wifi`, `has_toilet`, `has_entertainment`, `has_power_outlet`, `has_seat_belts`, `interior_image_path`, `exterior_image_path`, `model_year`, `seat_count`, `floor_count`, `status`, `is_virtual`, `created_at`, `updated_at`) VALUES
(1, 1, 'باص النور السياحي', 'NOOR-20', 'يمن-20-001', 'VIP', 0, 0, 0, 0, 0, 0, 0, 'uploads/companies/noor/bus-interior.png', 'uploads/companies/noor/bus-exterior.png', 2024, 20, 1, 'active', 0, '2026-08-26 19:36:29', '2026-08-26 19:36:29'),
(2, 2, 'مخزون مقاعد الوسيط', 'BROKER-2', 'BROKER-2', 'broker_seat_pool', 0, 0, 0, 0, 0, 0, 0, NULL, NULL, NULL, 40, 1, 'active', 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(3, 1, 'مخزون مقاعد الوسيط', 'BROKER-1', 'BROKER-1', 'broker_seat_pool', 0, 0, 0, 0, 0, 0, 0, NULL, NULL, NULL, 2, 1, 'active', 1, '2026-08-26 21:44:42', '2026-08-26 21:44:42'),
(4, 4, 'مخزون مقاعد الوسيط', 'BROKER-4', 'BROKER-4', 'broker_seat_pool', 0, 0, 0, 0, 0, 0, 0, NULL, NULL, NULL, 40, 1, 'active', 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(5, 4, 'NOOR-220', 'NOOR-220', 'يمن-220-001', 'standard', 0, 0, 0, 0, 0, 0, 0, NULL, NULL, NULL, 52, 1, 'active', 0, '2026-12-05 02:11:45', '2026-12-05 02:11:45');

-- --------------------------------------------------------

--
-- بنية الجدول `bus_layout_elements`
--

CREATE TABLE `bus_layout_elements` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `bus_id` bigint(20) UNSIGNED NOT NULL,
  `element_type` varchar(32) NOT NULL,
  `label_ar` varchar(160) DEFAULT NULL,
  `x_position` smallint(6) NOT NULL DEFAULT 0,
  `y_position` smallint(6) NOT NULL DEFAULT 0,
  `width_units` smallint(5) UNSIGNED NOT NULL DEFAULT 2,
  `height_units` smallint(5) UNSIGNED NOT NULL DEFAULT 1,
  `rotation` smallint(6) NOT NULL DEFAULT 0,
  `floor_no` tinyint(3) UNSIGNED NOT NULL DEFAULT 1,
  `metadata_json` longtext DEFAULT NULL,
  `sort_order` int(11) NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `bus_layout_elements`
--

INSERT INTO `bus_layout_elements` (`id`, `bus_id`, `element_type`, `label_ar`, `x_position`, `y_position`, `width_units`, `height_units`, `rotation`, `floor_no`, `metadata_json`, `sort_order`, `created_at`, `updated_at`) VALUES
(1, 1, 'driver', 'السائق', 5, 0, 2, 1, 0, 1, NULL, 0, '2026-12-04 19:47:21', '2026-12-04 19:47:21'),
(2, 1, 'door', 'الباب', 0, 1, 2, 1, 0, 1, NULL, 1, '2026-12-04 19:47:21', '2026-12-04 19:47:21');

-- --------------------------------------------------------

--
-- بنية الجدول `bus_seats`
--

CREATE TABLE `bus_seats` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `bus_id` bigint(20) UNSIGNED NOT NULL,
  `seat_code` varchar(16) NOT NULL,
  `seat_row` smallint(5) UNSIGNED NOT NULL,
  `column_code` varchar(8) NOT NULL,
  `x_position` smallint(6) NOT NULL DEFAULT 0,
  `y_position` smallint(6) NOT NULL DEFAULT 0,
  `rotation` smallint(6) NOT NULL DEFAULT 0,
  `side_code` varchar(16) DEFAULT NULL,
  `floor_no` tinyint(3) UNSIGNED NOT NULL DEFAULT 1,
  `seat_type` enum('regular','vip','female_only','disabled') NOT NULL DEFAULT 'regular',
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `bus_seats`
--

INSERT INTO `bus_seats` (`id`, `bus_id`, `seat_code`, `seat_row`, `column_code`, `x_position`, `y_position`, `rotation`, `side_code`, `floor_no`, `seat_type`, `is_active`, `created_at`) VALUES
(1, 1, 'A1', 1, 'A', 0, 0, 0, NULL, 1, 'regular', 1, '2026-08-26 19:36:29'),
(2, 1, 'B1', 1, 'B', 2, 0, 0, NULL, 1, 'regular', 1, '2026-08-26 19:36:29'),
(3, 1, 'C1', 1, 'C', 8, 0, 0, NULL, 1, 'regular', 1, '2026-08-26 19:36:29'),
(4, 1, 'D1', 1, 'D', 10, 0, 0, NULL, 1, 'regular', 1, '2026-08-26 19:36:29'),
(5, 1, 'A2', 2, 'A', 0, 1, 0, NULL, 1, 'regular', 1, '2026-08-26 19:36:29'),
(6, 1, 'B2', 2, 'B', 2, 1, 0, NULL, 1, 'regular', 1, '2026-08-26 19:36:29'),
(7, 1, 'C2', 2, 'C', 8, 1, 0, NULL, 1, 'regular', 1, '2026-08-26 19:36:29'),
(8, 1, 'D2', 2, 'D', 10, 1, 0, NULL, 1, 'regular', 1, '2026-08-26 19:36:29'),
(9, 1, 'A3', 3, 'A', 0, 2, 0, NULL, 1, 'regular', 1, '2026-08-26 19:36:29'),
(10, 1, 'B3', 3, 'B', 2, 2, 0, NULL, 1, 'regular', 1, '2026-08-26 19:36:29'),
(11, 1, 'C3', 3, 'C', 8, 2, 0, NULL, 1, 'regular', 1, '2026-08-26 19:36:29'),
(12, 1, 'D3', 3, 'D', 10, 2, 0, NULL, 1, 'regular', 1, '2026-08-26 19:36:29'),
(13, 1, 'A4', 4, 'A', 0, 3, 0, NULL, 1, 'regular', 1, '2026-08-26 19:36:29'),
(14, 1, 'B4', 4, 'B', 2, 3, 0, NULL, 1, 'regular', 1, '2026-08-26 19:36:29'),
(15, 1, 'C4', 4, 'C', 8, 3, 0, NULL, 1, 'regular', 1, '2026-08-26 19:36:29'),
(16, 1, 'D4', 4, 'D', 10, 3, 0, NULL, 1, 'regular', 1, '2026-08-26 19:36:29'),
(17, 1, 'A5', 5, 'A', 0, 4, 0, NULL, 1, 'regular', 1, '2026-08-26 19:36:29'),
(18, 1, 'B5', 5, 'B', 2, 4, 0, NULL, 1, 'regular', 1, '2026-08-26 19:36:29'),
(19, 1, 'C5', 5, 'C', 8, 4, 0, NULL, 1, 'regular', 1, '2026-08-26 19:36:29'),
(20, 1, 'D5', 5, 'D', 10, 4, 0, NULL, 1, 'regular', 1, '2026-08-26 19:36:29'),
(32, 2, 'V001', 1, 'A', 0, 0, 0, NULL, 1, 'regular', 1, '2026-08-26 22:04:31'),
(33, 2, 'V002', 1, 'B', 2, 0, 0, NULL, 1, 'regular', 1, '2026-08-26 22:04:31'),
(34, 2, 'V003', 1, 'C', 8, 0, 0, NULL, 1, 'regular', 1, '2026-08-26 22:04:31'),
(35, 2, 'V004', 1, 'D', 10, 0, 0, NULL, 1, 'regular', 1, '2026-08-26 22:04:31'),
(36, 2, 'V005', 2, 'A', 0, 1, 0, NULL, 1, 'regular', 1, '2026-08-26 22:04:31'),
(37, 2, 'V006', 2, 'B', 2, 1, 0, NULL, 1, 'regular', 1, '2026-08-26 22:04:31'),
(38, 2, 'V007', 2, 'C', 8, 1, 0, NULL, 1, 'regular', 1, '2026-08-26 22:04:31'),
(39, 2, 'V008', 2, 'D', 10, 1, 0, NULL, 1, 'regular', 1, '2026-08-26 22:04:31'),
(40, 2, 'V009', 3, 'A', 0, 2, 0, NULL, 1, 'regular', 1, '2026-08-26 22:04:31'),
(41, 2, 'V010', 3, 'B', 2, 2, 0, NULL, 1, 'regular', 1, '2026-08-26 22:04:31'),
(42, 2, 'V011', 3, 'C', 8, 2, 0, NULL, 1, 'regular', 1, '2026-08-26 22:04:31'),
(43, 2, 'V012', 3, 'D', 10, 2, 0, NULL, 1, 'regular', 1, '2026-08-26 22:04:31'),
(44, 2, 'V013', 4, 'A', 0, 3, 0, NULL, 1, 'regular', 1, '2026-08-26 22:04:31'),
(45, 2, 'V014', 4, 'B', 2, 3, 0, NULL, 1, 'regular', 1, '2026-08-26 22:04:31'),
(46, 2, 'V015', 4, 'C', 8, 3, 0, NULL, 1, 'regular', 1, '2026-08-26 22:04:31'),
(47, 2, 'V016', 4, 'D', 10, 3, 0, NULL, 1, 'regular', 1, '2026-08-26 22:04:31'),
(48, 2, 'V017', 5, 'A', 0, 4, 0, NULL, 1, 'regular', 1, '2026-08-26 22:04:31'),
(49, 2, 'V018', 5, 'B', 2, 4, 0, NULL, 1, 'regular', 1, '2026-08-26 22:04:31'),
(50, 2, 'V019', 5, 'C', 8, 4, 0, NULL, 1, 'regular', 1, '2026-08-26 22:04:31'),
(51, 2, 'V020', 5, 'D', 10, 4, 0, NULL, 1, 'regular', 1, '2026-08-26 22:04:31'),
(52, 2, 'V021', 6, 'A', 0, 5, 0, NULL, 1, 'regular', 1, '2026-08-26 22:04:31'),
(53, 2, 'V022', 6, 'B', 2, 5, 0, NULL, 1, 'regular', 1, '2026-08-26 22:04:31'),
(54, 2, 'V023', 6, 'C', 8, 5, 0, NULL, 1, 'regular', 1, '2026-08-26 22:04:31'),
(55, 2, 'V024', 6, 'D', 10, 5, 0, NULL, 1, 'regular', 1, '2026-08-26 22:04:31'),
(56, 2, 'V025', 7, 'A', 0, 6, 0, NULL, 1, 'regular', 1, '2026-08-26 22:04:31'),
(57, 2, 'V026', 7, 'B', 2, 6, 0, NULL, 1, 'regular', 1, '2026-08-26 22:04:31'),
(58, 2, 'V027', 7, 'C', 8, 6, 0, NULL, 1, 'regular', 1, '2026-08-26 22:04:31'),
(59, 2, 'V028', 7, 'D', 10, 6, 0, NULL, 1, 'regular', 1, '2026-08-26 22:04:31'),
(60, 2, 'V029', 8, 'A', 0, 7, 0, NULL, 1, 'regular', 1, '2026-08-26 22:04:31'),
(61, 2, 'V030', 8, 'B', 2, 7, 0, NULL, 1, 'regular', 1, '2026-08-26 22:04:31'),
(62, 2, 'V031', 8, 'C', 8, 7, 0, NULL, 1, 'regular', 1, '2026-08-26 22:04:31'),
(63, 2, 'V032', 8, 'D', 10, 7, 0, NULL, 1, 'regular', 1, '2026-08-26 22:04:31'),
(64, 2, 'V033', 9, 'A', 0, 8, 0, NULL, 1, 'regular', 1, '2026-08-26 22:04:31'),
(65, 2, 'V034', 9, 'B', 2, 8, 0, NULL, 1, 'regular', 1, '2026-08-26 22:04:31'),
(66, 2, 'V035', 9, 'C', 8, 8, 0, NULL, 1, 'regular', 1, '2026-08-26 22:04:31'),
(67, 2, 'V036', 9, 'D', 10, 8, 0, NULL, 1, 'regular', 1, '2026-08-26 22:04:31'),
(68, 2, 'V037', 10, 'A', 0, 9, 0, NULL, 1, 'regular', 1, '2026-08-26 22:04:31'),
(69, 2, 'V038', 10, 'B', 2, 9, 0, NULL, 1, 'regular', 1, '2026-08-26 22:04:31'),
(70, 2, 'V039', 10, 'C', 8, 9, 0, NULL, 1, 'regular', 1, '2026-08-26 22:04:31'),
(71, 2, 'V040', 10, 'D', 10, 9, 0, NULL, 1, 'regular', 1, '2026-08-26 22:04:31'),
(72, 3, 'V001', 1, 'A', 0, 0, 0, NULL, 1, 'regular', 1, '2026-08-26 21:44:42'),
(73, 3, 'V002', 1, 'B', 2, 0, 0, NULL, 1, 'regular', 1, '2026-08-26 21:44:42'),
(74, 4, 'V001', 1, 'A', 0, 0, 0, NULL, 1, 'regular', 1, '2026-09-06 07:41:21'),
(75, 4, 'V002', 1, 'B', 2, 0, 0, NULL, 1, 'regular', 1, '2026-09-06 07:41:21'),
(76, 4, 'V003', 1, 'C', 8, 0, 0, NULL, 1, 'regular', 1, '2026-09-06 07:41:21'),
(77, 4, 'V004', 1, 'D', 10, 0, 0, NULL, 1, 'regular', 1, '2026-09-06 07:41:21'),
(78, 4, 'V005', 2, 'A', 0, 1, 0, NULL, 1, 'regular', 1, '2026-09-06 07:41:21'),
(79, 4, 'V006', 2, 'B', 2, 1, 0, NULL, 1, 'regular', 1, '2026-09-06 07:41:21'),
(80, 4, 'V007', 2, 'C', 8, 1, 0, NULL, 1, 'regular', 1, '2026-09-06 07:41:21'),
(81, 4, 'V008', 2, 'D', 10, 1, 0, NULL, 1, 'regular', 1, '2026-09-06 07:41:21'),
(82, 4, 'V009', 3, 'A', 0, 2, 0, NULL, 1, 'regular', 1, '2026-09-06 07:41:21'),
(83, 4, 'V010', 3, 'B', 2, 2, 0, NULL, 1, 'regular', 1, '2026-09-06 07:41:21'),
(84, 4, 'V011', 3, 'C', 8, 2, 0, NULL, 1, 'regular', 1, '2026-09-06 07:41:21'),
(85, 4, 'V012', 3, 'D', 10, 2, 0, NULL, 1, 'regular', 1, '2026-09-06 07:41:21'),
(86, 4, 'V013', 4, 'A', 0, 3, 0, NULL, 1, 'regular', 1, '2026-09-06 07:41:21'),
(87, 4, 'V014', 4, 'B', 2, 3, 0, NULL, 1, 'regular', 1, '2026-09-06 07:41:21'),
(88, 4, 'V015', 4, 'C', 8, 3, 0, NULL, 1, 'regular', 1, '2026-09-06 07:41:21'),
(89, 4, 'V016', 4, 'D', 10, 3, 0, NULL, 1, 'regular', 1, '2026-09-06 07:41:21'),
(90, 4, 'V017', 5, 'A', 0, 4, 0, NULL, 1, 'regular', 1, '2026-09-06 07:41:21'),
(91, 4, 'V018', 5, 'B', 2, 4, 0, NULL, 1, 'regular', 1, '2026-09-06 07:41:21'),
(92, 4, 'V019', 5, 'C', 8, 4, 0, NULL, 1, 'regular', 1, '2026-09-06 07:41:21'),
(93, 4, 'V020', 5, 'D', 10, 4, 0, NULL, 1, 'regular', 1, '2026-09-06 07:41:21'),
(94, 4, 'V021', 6, 'A', 0, 5, 0, NULL, 1, 'regular', 1, '2026-09-06 07:41:21'),
(95, 4, 'V022', 6, 'B', 2, 5, 0, NULL, 1, 'regular', 1, '2026-09-06 07:41:21'),
(96, 4, 'V023', 6, 'C', 8, 5, 0, NULL, 1, 'regular', 1, '2026-09-06 07:41:21'),
(97, 4, 'V024', 6, 'D', 10, 5, 0, NULL, 1, 'regular', 1, '2026-09-06 07:41:21'),
(98, 4, 'V025', 7, 'A', 0, 6, 0, NULL, 1, 'regular', 1, '2026-09-06 07:41:21'),
(99, 4, 'V026', 7, 'B', 2, 6, 0, NULL, 1, 'regular', 1, '2026-09-06 07:41:21'),
(100, 4, 'V027', 7, 'C', 8, 6, 0, NULL, 1, 'regular', 1, '2026-09-06 07:41:21'),
(101, 4, 'V028', 7, 'D', 10, 6, 0, NULL, 1, 'regular', 1, '2026-09-06 07:41:21'),
(102, 4, 'V029', 8, 'A', 0, 7, 0, NULL, 1, 'regular', 1, '2026-09-06 07:41:21'),
(103, 4, 'V030', 8, 'B', 2, 7, 0, NULL, 1, 'regular', 1, '2026-09-06 07:41:21'),
(104, 4, 'V031', 8, 'C', 8, 7, 0, NULL, 1, 'regular', 1, '2026-09-06 07:41:21'),
(105, 4, 'V032', 8, 'D', 10, 7, 0, NULL, 1, 'regular', 1, '2026-09-06 07:41:21'),
(106, 4, 'V033', 9, 'A', 0, 8, 0, NULL, 1, 'regular', 1, '2026-09-06 07:41:21'),
(107, 4, 'V034', 9, 'B', 2, 8, 0, NULL, 1, 'regular', 1, '2026-09-06 07:41:21'),
(108, 4, 'V035', 9, 'C', 8, 8, 0, NULL, 1, 'regular', 1, '2026-09-06 07:41:21'),
(109, 4, 'V036', 9, 'D', 10, 8, 0, NULL, 1, 'regular', 1, '2026-09-06 07:41:21'),
(110, 4, 'V037', 10, 'A', 0, 9, 0, NULL, 1, 'regular', 1, '2026-09-06 07:41:21'),
(111, 4, 'V038', 10, 'B', 2, 9, 0, NULL, 1, 'regular', 1, '2026-09-06 07:41:21'),
(112, 4, 'V039', 10, 'C', 8, 9, 0, NULL, 1, 'regular', 1, '2026-09-06 07:41:21'),
(113, 4, 'V040', 10, 'D', 10, 9, 0, NULL, 1, 'regular', 1, '2026-09-06 07:41:21'),
(114, 5, '1A', 1, 'A', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(115, 5, '1B', 1, 'B', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(116, 5, '1C', 1, 'C', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(117, 5, '1D', 1, 'D', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(118, 5, '2A', 2, 'A', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(119, 5, '2B', 2, 'B', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(120, 5, '2C', 2, 'C', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(121, 5, '2D', 2, 'D', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(122, 5, '3A', 3, 'A', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(123, 5, '3B', 3, 'B', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(124, 5, '3C', 3, 'C', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(125, 5, '3D', 3, 'D', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(126, 5, '4A', 4, 'A', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(127, 5, '4B', 4, 'B', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(128, 5, '4C', 4, 'C', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(129, 5, '4D', 4, 'D', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(130, 5, '5A', 5, 'A', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(131, 5, '5B', 5, 'B', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(132, 5, '5C', 5, 'C', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(133, 5, '5D', 5, 'D', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(134, 5, '6A', 6, 'A', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(135, 5, '6B', 6, 'B', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(136, 5, '6C', 6, 'C', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(137, 5, '6D', 6, 'D', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(138, 5, '7A', 7, 'A', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(139, 5, '7B', 7, 'B', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(140, 5, '7C', 7, 'C', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(141, 5, '7D', 7, 'D', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(142, 5, '8A', 8, 'A', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(143, 5, '8B', 8, 'B', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(144, 5, '8C', 8, 'C', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(145, 5, '8D', 8, 'D', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(146, 5, '9A', 9, 'A', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(147, 5, '9B', 9, 'B', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(148, 5, '9C', 9, 'C', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(149, 5, '9D', 9, 'D', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(150, 5, '10A', 10, 'A', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(151, 5, '10B', 10, 'B', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(152, 5, '10C', 10, 'C', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(153, 5, '10D', 10, 'D', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(154, 5, '11A', 11, 'A', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(155, 5, '11B', 11, 'B', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(156, 5, '11C', 11, 'C', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(157, 5, '11D', 11, 'D', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(158, 5, '12A', 12, 'A', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(159, 5, '12B', 12, 'B', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(160, 5, '12C', 12, 'C', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(161, 5, '12D', 12, 'D', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(162, 5, '13A', 13, 'A', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(163, 5, '13B', 13, 'B', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(164, 5, '13C', 13, 'C', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45'),
(165, 5, '13D', 13, 'D', 0, 0, 0, NULL, 1, 'regular', 1, '2026-12-05 02:11:45');

-- --------------------------------------------------------

--
-- بنية الجدول `cities`
--

CREATE TABLE `cities` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `country_id` bigint(20) UNSIGNED NOT NULL,
  `name_ar` varchar(140) NOT NULL,
  `translations_json` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`translations_json`)),
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `cities`
--

INSERT INTO `cities` (`id`, `country_id`, `name_ar`, `translations_json`, `is_active`, `created_at`) VALUES
(1, 1, 'صنعاء', NULL, 1, '2026-08-26 19:36:29'),
(2, 1, 'تعز', NULL, 1, '2026-08-26 19:36:29'),
(3, 2, 'جده', NULL, 1, '2026-08-26 21:05:57'),
(4, 1, 'معبر', NULL, 1, '2026-08-26 21:23:12'),
(5, 1, 'ذمار', NULL, 1, '2026-08-26 21:23:23'),
(6, 1, 'اب', NULL, 1, '2026-08-26 21:23:34'),
(7, 2, 'الرياض', NULL, 1, '2026-08-26 21:39:49'),
(8, 4, 'المدينه المنورة', NULL, 1, '2026-08-26 21:40:09'),
(9, 2, 'الدمام', NULL, 1, '2026-08-31 18:01:28'),
(10, 1, 'تعز المدينه', NULL, 1, '2026-08-31 18:01:47'),
(11, 2, 'شرورة', NULL, 1, '2026-08-31 18:02:01'),
(12, 2, 'الطائف', NULL, 1, '2026-08-31 18:02:44'),
(13, 2, 'مكة', NULL, 1, '2026-08-31 18:03:10'),
(14, 1, 'عدن', NULL, 1, '2026-08-31 18:03:25'),
(15, 1, 'المكلاء', NULL, 1, '2026-09-06 07:31:59');

-- --------------------------------------------------------

--
-- بنية الجدول `cms_media`
--

CREATE TABLE `cms_media` (
  `id` int(10) UNSIGNED NOT NULL,
  `filename` varchar(255) NOT NULL,
  `original_name` varchar(255) NOT NULL,
  `mime_type` varchar(100) NOT NULL,
  `file_size` int(10) UNSIGNED NOT NULL,
  `alt_text_ar` varchar(255) DEFAULT NULL,
  `path` varchar(255) NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `folder_id` int(10) UNSIGNED DEFAULT NULL,
  `title_ar` varchar(255) DEFAULT NULL,
  `media_type` enum('image','document','video','other') NOT NULL DEFAULT 'image',
  `width` int(10) UNSIGNED DEFAULT NULL,
  `height` int(10) UNSIGNED DEFAULT NULL,
  `checksum` char(64) DEFAULT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- بنية الجدول `cms_media_folders`
--

CREATE TABLE `cms_media_folders` (
  `id` int(10) UNSIGNED NOT NULL,
  `name_ar` varchar(180) NOT NULL,
  `parent_id` int(10) UNSIGNED DEFAULT NULL,
  `sort_order` smallint(6) NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- بنية الجدول `cms_menus`
--

CREATE TABLE `cms_menus` (
  `id` int(10) UNSIGNED NOT NULL,
  `parent_id` int(10) UNSIGNED DEFAULT NULL,
  `title_ar` varchar(100) NOT NULL,
  `url` varchar(255) DEFAULT NULL,
  `page_id` int(10) UNSIGNED DEFAULT NULL,
  `icon` varchar(50) DEFAULT NULL,
  `location` enum('header','footer','services','contact','social','quick') NOT NULL DEFAULT 'header',
  `sort_order` int(11) NOT NULL DEFAULT 0,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `target` enum('_self','_blank') NOT NULL DEFAULT '_self',
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `cms_menus`
--

INSERT INTO `cms_menus` (`id`, `parent_id`, `title_ar`, `url`, `page_id`, `icon`, `location`, `sort_order`, `is_active`, `target`, `created_at`, `updated_at`) VALUES
(2, NULL, 'من نحن', NULL, 2, 'bi-info-circle', 'header', 1, 1, '_self', '2026-12-05 01:55:51', '2026-12-05 01:55:51'),
(3, NULL, 'اتصل بنا', NULL, 3, 'bi-headset', 'header', 2, 1, '_self', '2026-12-05 01:55:51', '2026-12-05 01:55:51'),
(4, NULL, 'السياسة والخصوصية', NULL, 4, 'bi-shield-check', 'header', 3, 1, '_self', '2026-12-05 01:55:51', '2026-12-05 01:55:51'),
(5, NULL, 'مركز المطورين / API', NULL, 6, 'bi-code-slash', 'header', 4, 1, '_self', '2026-12-05 01:55:51', '2026-12-05 01:55:51'),
(6, NULL, 'الرئيسية', NULL, 1, NULL, 'footer', 1, 1, '_self', '2026-12-05 01:55:51', '2026-12-05 01:55:51'),
(7, NULL, 'من نحن', NULL, 2, NULL, 'footer', 2, 1, '_self', '2026-12-05 01:55:51', '2026-12-05 01:55:51'),
(8, NULL, 'اتصل بنا', NULL, 3, NULL, 'footer', 3, 1, '_self', '2026-12-05 01:55:51', '2026-12-05 01:55:51'),
(9, NULL, 'السياسة والخصوصية', NULL, 4, NULL, 'footer', 4, 1, '_self', '2026-12-05 01:55:51', '2026-12-05 01:55:51'),
(10, NULL, 'مركز المطورين / API', NULL, 6, NULL, 'footer', 5, 1, '_self', '2026-12-05 01:55:51', '2026-12-05 01:55:51'),
(11, NULL, 'البحث عن رحلة', 'customer.php', NULL, NULL, 'footer', 6, 1, '_self', '2026-12-05 01:55:51', '2026-12-05 01:55:51'),
(12, NULL, 'خدمات المنصة', NULL, 9, 'bi-grid-3x3-gap', 'services', 1, 1, '_self', '2026-12-05 01:55:51', '2026-12-05 01:55:51'),
(13, NULL, 'الأسئلة الشائعة', NULL, 8, 'bi-question-circle', 'services', 2, 1, '_self', '2026-12-05 01:55:51', '2026-12-05 01:55:51'),
(14, NULL, 'توثيق واجهة API', NULL, 7, 'bi-code-slash', 'services', 3, 1, '_self', '2026-12-05 01:55:51', '2026-12-05 01:55:51'),
(15, NULL, 'اتصل بنا', NULL, 3, 'bi-headset', 'contact', 1, 1, '_self', '2026-12-05 01:55:51', '2026-12-05 01:55:51'),
(16, NULL, 'الرئيسية', NULL, 1, 'bi-house-door', 'quick', 1, 1, '_self', '2026-12-05 01:55:51', '2026-12-05 01:55:51'),
(17, NULL, 'حجوزاتي', 'customer.php', NULL, 'bi-ticket-perforated', 'quick', 2, 1, '_self', '2026-12-05 01:55:51', '2026-12-05 01:55:51');

-- --------------------------------------------------------

--
-- بنية الجدول `cms_pages`
--

CREATE TABLE `cms_pages` (
  `id` int(10) UNSIGNED NOT NULL,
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
  `updated_by` bigint(20) UNSIGNED DEFAULT NULL,
  `translations_json` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`translations_json`))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `cms_pages`
--

INSERT INTO `cms_pages` (`id`, `slug`, `title_ar`, `title_en`, `status`, `show_in_header`, `show_in_footer`, `allow_search`, `seo_title`, `seo_description`, `seo_keywords`, `og_image`, `sort_order`, `created_at`, `updated_at`, `canonical_url`, `og_title`, `og_description`, `robots`, `published_at`, `is_home`, `updated_by`, `translations_json`) VALUES
(1, 'home', 'الرئيسية', 'Home', 'published', 0, 0, 1, 'احجز رحلتك بين المدن | منصة رحلة', 'ابحث عن الرحلات المتاحة، قارن بياناتها ومقاعدها، وأرسل طلب الحجز بخطوات واضحة.', 'حجز رحلات, باصات, سفر بين المدن', NULL, 0, '2026-12-04 19:59:21', '2026-12-04 23:37:00', NULL, 'ابدأ رحلتك مع منصة رحلة', 'بحث مباشر عن الرحلات ومعلومات المقاعد والأسعار.', 'index,follow', '2026-12-04 19:59:21', 1, NULL, '{\"ar\":{\"title\":\"الرئيسية\",\"seo_title\":\"احجز رحلتك بين المدن | منصة رحلة\",\"seo_description\":\"ابحث عن الرحلات المتاحة، قارن بياناتها ومقاعدها، وأرسل طلب الحجز بخطوات واضحة.\",\"seo_keywords\":\"حجز رحلات, باصات, سفر بين المدن\",\"og_title\":\"ابدأ رحلتك مع منصة رحلة\",\"og_description\":\"بحث مباشر عن الرحلات ومعلومات المقاعد والأسعار.\"},\"en\":{\"title\":\"Home\",\"seo_title\":\"Book an Intercity Trip | Rihla\",\"seo_description\":\"Find available trips, compare schedules and seats, and submit a booking request in clear steps.\",\"seo_keywords\":\"trip booking, bus travel, intercity travel\",\"og_title\":\"Start your journey with Rihla\",\"og_description\":\"Search live trips and review seat and fare details.\"}}'),
(2, 'about', 'من نحن', 'About us', 'published', 0, 0, 1, 'من نحن | منصة رحلة', 'تعرف على منصة رحلة وخدمات البحث عن رحلات النقل بين المدن.', 'من نحن, منصة رحلة, سفر', NULL, 0, '2026-12-04 19:59:21', '2026-12-04 23:37:00', NULL, 'عن منصة رحلة', 'منصة رقمية للبحث عن الرحلات وإدارة طلبات الحجز.', 'index,follow', '2026-12-04 19:59:21', 0, NULL, '{\"ar\":{\"title\":\"من نحن\",\"seo_title\":\"من نحن | منصة رحلة\",\"seo_description\":\"تعرف على منصة رحلة وخدمات البحث عن رحلات النقل بين المدن.\",\"seo_keywords\":\"من نحن, منصة رحلة, سفر\",\"og_title\":\"عن منصة رحلة\",\"og_description\":\"منصة رقمية للبحث عن الرحلات وإدارة طلبات الحجز.\"},\"en\":{\"title\":\"About us\",\"seo_title\":\"About Rihla\",\"seo_description\":\"Learn about Rihla and its intercity trip search and booking services.\",\"seo_keywords\":\"about, Rihla, travel\",\"og_title\":\"About Rihla\",\"og_description\":\"A digital platform for finding trips and managing booking requests.\"}}'),
(3, 'contact', 'اتصل بنا', 'Contact us', 'published', 0, 0, 1, 'اتصل بفريق رحلة', 'تواصل مع فريق رحلة للاستفسارات والمساعدة بشأن الرحلات والحجوزات.', 'اتصل بنا, دعم, رحلة', NULL, 0, '2026-12-04 19:59:21', '2026-12-04 23:37:00', NULL, 'نحن هنا للمساعدة', 'أرسل استفسارك إلى فريق دعم منصة رحلة.', 'index,follow', '2026-12-04 19:59:21', 0, NULL, '{\"ar\":{\"title\":\"اتصل بنا\",\"seo_title\":\"اتصل بفريق رحلة\",\"seo_description\":\"تواصل مع فريق رحلة للاستفسارات والمساعدة بشأن الرحلات والحجوزات.\",\"seo_keywords\":\"اتصل بنا, دعم, رحلة\",\"og_title\":\"نحن هنا للمساعدة\",\"og_description\":\"أرسل استفسارك إلى فريق دعم منصة رحلة.\"},\"en\":{\"title\":\"Contact us\",\"seo_title\":\"Contact Rihla support\",\"seo_description\":\"Contact the Rihla team for help with trips and bookings.\",\"seo_keywords\":\"contact, support, Rihla\",\"og_title\":\"We are here to help\",\"og_description\":\"Send your question to the Rihla support team.\"}}'),
(4, 'privacy', 'سياسة الخصوصية', 'Privacy policy', 'published', 0, 0, 1, 'سياسة الخصوصية | منصة رحلة', 'تعرف على كيفية استخدام بيانات الحساب والحجز في منصة رحلة.', 'الخصوصية, البيانات, الحجز', NULL, 0, '2026-12-04 19:59:21', '2026-12-04 23:37:00', NULL, 'خصوصيتك مهمة', 'معلومات واضحة عن بيانات الحساب والحجز.', 'index,follow', '2026-12-04 19:59:21', 0, NULL, '{\"ar\":{\"title\":\"سياسة الخصوصية\",\"seo_title\":\"سياسة الخصوصية | منصة رحلة\",\"seo_description\":\"تعرف على كيفية استخدام بيانات الحساب والحجز في منصة رحلة.\",\"seo_keywords\":\"الخصوصية, البيانات, الحجز\",\"og_title\":\"خصوصيتك مهمة\",\"og_description\":\"معلومات واضحة عن بيانات الحساب والحجز.\"},\"en\":{\"title\":\"Privacy policy\",\"seo_title\":\"Privacy policy | Rihla\",\"seo_description\":\"Learn how account and booking information is used by Rihla.\",\"seo_keywords\":\"privacy, data, booking\",\"og_title\":\"Your privacy matters\",\"og_description\":\"Clear information about account and booking data.\"}}'),
(5, 'terms', 'الشروط والأحكام', 'Terms and conditions', 'published', 0, 0, 1, 'الشروط والأحكام | منصة رحلة', 'راجع الشروط الأساسية لاستخدام البحث والحجز في منصة رحلة.', 'الشروط, الحجز, الاستخدام', NULL, 0, '2026-12-04 19:59:21', '2026-12-04 23:37:00', NULL, 'شروط استخدام منصة رحلة', 'إرشادات استخدام خدمات البحث والحجز.', 'index,follow', '2026-12-04 19:59:21', 0, NULL, '{\"ar\":{\"title\":\"الشروط والأحكام\",\"seo_title\":\"الشروط والأحكام | منصة رحلة\",\"seo_description\":\"راجع الشروط الأساسية لاستخدام البحث والحجز في منصة رحلة.\",\"seo_keywords\":\"الشروط, الحجز, الاستخدام\",\"og_title\":\"شروط استخدام منصة رحلة\",\"og_description\":\"إرشادات استخدام خدمات البحث والحجز.\"},\"en\":{\"title\":\"Terms and conditions\",\"seo_title\":\"Terms and conditions | Rihla\",\"seo_description\":\"Review the basic terms for using trip search and booking on Rihla.\",\"seo_keywords\":\"terms, booking, use\",\"og_title\":\"Rihla platform terms\",\"og_description\":\"Guidance for using trip search and booking services.\"}}'),
(6, 'developers', 'مركز المطورين', 'Developer center', 'published', 0, 0, 1, 'توثيق API للمطورين | منصة رحلة', 'توثيق مسارات API والمصادقة والبحث والحجز الآمن في منصة رحلة.', 'API, مطورين, تكامل, رحلات', NULL, 0, '2026-12-04 19:59:21', '2026-12-04 23:37:00', NULL, 'مركز مطوري منصة رحلة', 'دليل عملي للتكامل مع واجهات منصة رحلة.', 'index,follow', '2026-12-04 19:59:21', 0, NULL, '{\"ar\":{\"title\":\"مركز المطورين\",\"seo_title\":\"توثيق API للمطورين | منصة رحلة\",\"seo_description\":\"توثيق مسارات API والمصادقة والبحث والحجز الآمن في منصة رحلة.\",\"seo_keywords\":\"API, مطورين, تكامل, رحلات\",\"og_title\":\"مركز مطوري منصة رحلة\",\"og_description\":\"دليل عملي للتكامل مع واجهات منصة رحلة.\"},\"en\":{\"title\":\"Developer center\",\"seo_title\":\"Developer API guide | Rihla\",\"seo_description\":\"Rihla API route, authentication, search, and secure booking documentation.\",\"seo_keywords\":\"API, developers, integration, trips\",\"og_title\":\"Rihla developer center\",\"og_description\":\"A practical guide to integrating with Rihla APIs.\"}}'),
(7, 'api-docs', 'توثيق واجهة API', 'API documentation', 'published', 0, 0, 1, 'توثيق API | منصة رحلة', 'مرجع موجز لمسارات API العامة ومتطلبات المصادقة في منصة رحلة.', 'توثيق API, الواجهة البرمجية, تكامل', NULL, 0, '2026-12-04 19:59:21', '2026-12-04 23:37:00', NULL, 'مرجع واجهة API', 'المسارات العامة وطرق المصادقة والتعامل مع الأخطاء.', 'index,follow', '2026-12-04 19:59:21', 0, NULL, '{\"ar\":{\"title\":\"توثيق واجهة API\",\"seo_title\":\"توثيق API | منصة رحلة\",\"seo_description\":\"مرجع موجز لمسارات API العامة ومتطلبات المصادقة في منصة رحلة.\",\"seo_keywords\":\"توثيق API, الواجهة البرمجية, تكامل\",\"og_title\":\"مرجع واجهة API\",\"og_description\":\"المسارات العامة وطرق المصادقة والتعامل مع الأخطاء.\"},\"en\":{\"title\":\"API documentation\",\"seo_title\":\"API documentation | Rihla\",\"seo_description\":\"A concise reference for public API routes and authentication requirements.\",\"seo_keywords\":\"API documentation, integration, endpoints\",\"og_title\":\"API reference\",\"og_description\":\"Public routes, authentication, and error handling.\"}}'),
(8, 'faq', 'الأسئلة الشائعة', 'Frequently asked questions', 'published', 0, 0, 1, 'الأسئلة الشائعة | منصة رحلة', 'إجابات عن البحث عن الرحلات والمقاعد وطلبات الحجز في منصة رحلة.', 'الأسئلة الشائعة, حجز, رحلات', NULL, 0, '2026-12-04 19:59:21', '2026-12-04 23:37:00', NULL, 'كيف يمكننا مساعدتك؟', 'إجابات سريعة حول استخدام منصة رحلة.', 'index,follow', '2026-12-04 19:59:21', 0, NULL, '{\"ar\":{\"title\":\"الأسئلة الشائعة\",\"seo_title\":\"الأسئلة الشائعة | منصة رحلة\",\"seo_description\":\"إجابات عن البحث عن الرحلات والمقاعد وطلبات الحجز في منصة رحلة.\",\"seo_keywords\":\"الأسئلة الشائعة, حجز, رحلات\",\"og_title\":\"كيف يمكننا مساعدتك؟\",\"og_description\":\"إجابات سريعة حول استخدام منصة رحلة.\"},\"en\":{\"title\":\"Frequently asked questions\",\"seo_title\":\"Frequently asked questions | Rihla\",\"seo_description\":\"Answers about trip search, seats, and booking requests on Rihla.\",\"seo_keywords\":\"FAQ, booking, trips\",\"og_title\":\"How can we help?\",\"og_description\":\"Quick answers about using Rihla.\"}}'),
(9, 'services', 'خدمات المنصة', 'Platform services', 'published', 0, 0, 1, 'خدمات منصة رحلة', 'اكتشف أدوات البحث عن الرحلات ومراجعة المقاعد ومتابعة الحجوزات.', 'خدمات, بحث الرحلات, المقاعد, الحجوزات', NULL, 0, '2026-12-04 19:59:21', '2026-12-04 23:37:00', NULL, 'خدمات تساعدك في كل رحلة', 'ابحث وقارن وتابع رحلتك من منصة واحدة.', 'index,follow', '2026-12-04 19:59:21', 0, NULL, '{\"ar\":{\"title\":\"خدمات المنصة\",\"seo_title\":\"خدمات منصة رحلة\",\"seo_description\":\"اكتشف أدوات البحث عن الرحلات ومراجعة المقاعد ومتابعة الحجوزات.\",\"seo_keywords\":\"خدمات, بحث الرحلات, المقاعد, الحجوزات\",\"og_title\":\"خدمات تساعدك في كل رحلة\",\"og_description\":\"ابحث وقارن وتابع رحلتك من منصة واحدة.\"},\"en\":{\"title\":\"Platform services\",\"seo_title\":\"Rihla platform services\",\"seo_description\":\"Explore trip search, seat review, and booking follow-up tools.\",\"seo_keywords\":\"services, trip search, seats, bookings\",\"og_title\":\"Services for every journey\",\"og_description\":\"Search, compare, and follow your trip in one place.\"}}');

-- --------------------------------------------------------

--
-- بنية الجدول `cms_page_versions`
--

CREATE TABLE `cms_page_versions` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `page_id` int(10) UNSIGNED NOT NULL,
  `snapshot_json` longtext NOT NULL,
  `status` varchar(20) NOT NULL DEFAULT 'draft',
  `note` varchar(255) DEFAULT NULL,
  `created_by` bigint(20) UNSIGNED DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- بنية الجدول `cms_redirects`
--

CREATE TABLE `cms_redirects` (
  `id` int(10) UNSIGNED NOT NULL,
  `old_slug` varchar(150) NOT NULL,
  `new_slug` varchar(150) NOT NULL,
  `status_code` smallint(6) NOT NULL DEFAULT 301,
  `hits` int(10) UNSIGNED NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- بنية الجدول `cms_sections`
--

CREATE TABLE `cms_sections` (
  `id` int(10) UNSIGNED NOT NULL,
  `page_id` int(10) UNSIGNED NOT NULL,
  `type` varchar(50) NOT NULL,
  `title_ar` varchar(255) DEFAULT NULL,
  `title_en` varchar(255) DEFAULT NULL,
  `content_json` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`content_json`)),
  `sort_order` int(11) NOT NULL DEFAULT 0,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `updated_by` bigint(20) UNSIGNED DEFAULT NULL,
  `translations_json` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`translations_json`))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `cms_sections`
--

INSERT INTO `cms_sections` (`id`, `page_id`, `type`, `title_ar`, `title_en`, `content_json`, `sort_order`, `is_active`, `created_at`, `updated_at`, `updated_by`, `translations_json`) VALUES
(9, 2, 'hero', 'رحلتك تبدأ من بحث موثوق', 'A trusted place to start your trip', '{\"text\":\"نجمع معلومات الرحلات المتاحة في واجهة واحدة تساعدك على المقارنة والمتابعة.\",\"btn_text\":\"\",\"btn_link\":\"#\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}', 0, 1, '2026-12-04 23:37:00', '2026-12-04 23:37:00', NULL, '{\"ar\":{\"title\":\"رحلتك تبدأ من بحث موثوق\",\"content\":{\"text\":\"نجمع معلومات الرحلات المتاحة في واجهة واحدة تساعدك على المقارنة والمتابعة.\",\"btn_text\":\"\",\"btn_link\":\"#\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}},\"en\":{\"title\":\"A trusted place to start your trip\",\"content\":{\"text\":\"We bring available trip information together so you can compare options and continue with confidence.\",\"btn_text\":\"\",\"btn_link\":\"#\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}}}'),
(10, 2, 'text', 'رسالتنا', 'Our mission', '{\"text\":\"تسهل منصة رحلة على المسافرين العثور على الرحلات المنشورة، مراجعة المقاعد والأسعار، وإرسال طلب الحجز وفق بيانات التشغيل الفعلية. تبقى تفاصيل الرحلات والحجوزات مرتبطة بالنظام ومحدثة من مصادرها.\"}', 1, 1, '2026-12-04 23:37:00', '2026-12-04 23:37:00', NULL, '{\"ar\":{\"title\":\"رسالتنا\",\"content\":{\"text\":\"تسهل منصة رحلة على المسافرين العثور على الرحلات المنشورة، مراجعة المقاعد والأسعار، وإرسال طلب الحجز وفق بيانات التشغيل الفعلية. تبقى تفاصيل الرحلات والحجوزات مرتبطة بالنظام ومحدثة من مصادرها.\"}},\"en\":{\"title\":\"Our mission\",\"content\":{\"text\":\"Rihla helps passengers find published trips, review seats and fares, and submit booking requests using real operating data. Trip and booking details remain connected to the system and their authoritative sources.\"}}}'),
(11, 2, 'services', 'مميزات المنصة', 'Platform features', '{\"items\":[{\"icon\":\"bi-search\",\"title\":\"بحث واضح\",\"description\":\"حدد مدينتي الانطلاق والوصول وتاريخ سفرك.\"},{\"icon\":\"bi-grid-3x3-gap\",\"title\":\"تفاصيل المقاعد\",\"description\":\"راجع المقاعد المتاحة وبيانات الرحلة قبل المتابعة.\"},{\"icon\":\"bi-shield-check\",\"title\":\"حجز موثوق\",\"description\":\"أرسل بيانات الحجز وتابع حالته من حسابك.\"},{\"icon\":\"bi-signpost-2\",\"title\":\"معلومات منظمة\",\"description\":\"تفاصيل المسار والشركة والوقت في بطاقة سهلة القراءة.\"},{\"icon\":\"bi-ticket-perforated\",\"title\":\"متابعة الحجز\",\"description\":\"إدارة حجوزاتك وتذاكرك من حسابك.\"}]}', 2, 1, '2026-12-04 23:37:00', '2026-12-10 22:52:07', NULL, '{\"ar\":{\"title\":\"مميزات المنصة\",\"content\":{\"items\":[{\"icon\":\"bi-search\",\"title\":\"بحث واضح\",\"description\":\"حدد مدينتي الانطلاق والوصول وتاريخ سفرك.\"},{\"icon\":\"bi-grid-3x3-gap\",\"title\":\"تفاصيل المقاعد\",\"description\":\"راجع المقاعد المتاحة وبيانات الرحلة قبل المتابعة.\"},{\"icon\":\"bi-shield-check\",\"title\":\"حجز موثوق\",\"description\":\"أرسل بيانات الحجز وتابع حالته من حسابك.\"},{\"icon\":\"bi-signpost-2\",\"title\":\"معلومات منظمة\",\"description\":\"تفاصيل المسار والشركة والوقت في بطاقة سهلة القراءة.\"},{\"icon\":\"bi-ticket-perforated\",\"title\":\"متابعة الحجز\",\"description\":\"إدارة حجوزاتك وتذاكرك من حسابك.\"}]}},\"en\":{\"title\":\"Platform features\",\"content\":{\"items\":[{\"icon\":\"bi-search\",\"title\":\"Simple search\",\"description\":\"Choose your departure city, destination, and travel date.\"},{\"icon\":\"bi-grid-3x3-gap\",\"title\":\"Seat details\",\"description\":\"Review available seats and trip information before continuing.\"},{\"icon\":\"bi-shield-check\",\"title\":\"Reliable booking\",\"description\":\"Submit your booking and follow its status in your account.\"},{\"icon\":\"bi-signpost-2\",\"title\":\"Organized information\",\"description\":\"Route, company, and schedule details in a clear trip card.\"},{\"icon\":\"bi-ticket-perforated\",\"title\":\"Booking follow-up\",\"description\":\"Manage your bookings and tickets from your account.\"}]}}}'),
(12, 3, 'hero', 'يسعدنا تواصلك', 'We are happy to hear from you', '{\"text\":\"اختر قناة التواصل المناسبة أو أرسل رسالة إلى فريق الدعم.\",\"btn_text\":\"\",\"btn_link\":\"#\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}', 0, 1, '2026-12-04 23:37:00', '2026-12-04 23:37:00', NULL, '{\"ar\":{\"title\":\"يسعدنا تواصلك\",\"content\":{\"text\":\"اختر قناة التواصل المناسبة أو أرسل رسالة إلى فريق الدعم.\",\"btn_text\":\"\",\"btn_link\":\"#\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}},\"en\":{\"title\":\"We are happy to hear from you\",\"content\":{\"text\":\"Choose an available contact channel or send a message to our support team.\",\"btn_text\":\"\",\"btn_link\":\"#\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}}}'),
(13, 3, 'contact', 'قنوات التواصل', 'Contact channels', '{\"text\":\"تظهر هنا قنوات التواصل التي أضافها مدير المنصة.\",\"show_channels\":\"1\",\"show_form\":\"1\"}', 1, 1, '2026-12-04 23:37:00', '2026-12-04 23:37:00', NULL, '{\"ar\":{\"title\":\"قنوات التواصل\",\"content\":{\"text\":\"تظهر هنا قنوات التواصل التي أضافها مدير المنصة.\",\"show_channels\":\"1\",\"show_form\":\"1\"}},\"en\":{\"title\":\"Contact channels\",\"content\":{\"text\":\"Contact channels configured by the platform administrator appear here.\",\"show_channels\":\"1\",\"show_form\":\"1\"}}}'),
(14, 4, 'hero', 'خصوصيتك محل اهتمامنا', 'Your privacy matters', '{\"text\":\"نستخدم المعلومات اللازمة لتشغيل الحسابات ومعالجة طلبات الحجز وتقديم الدعم.\",\"btn_text\":\"\",\"btn_link\":\"#\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}', 0, 1, '2026-12-04 23:37:00', '2026-12-04 23:37:00', NULL, '{\"ar\":{\"title\":\"خصوصيتك محل اهتمامنا\",\"content\":{\"text\":\"نستخدم المعلومات اللازمة لتشغيل الحسابات ومعالجة طلبات الحجز وتقديم الدعم.\",\"btn_text\":\"\",\"btn_link\":\"#\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}},\"en\":{\"title\":\"Your privacy matters\",\"content\":{\"text\":\"We use the information needed to operate accounts, process booking requests, and provide support.\",\"btn_text\":\"\",\"btn_link\":\"#\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}}}'),
(15, 4, 'text', 'البيانات واستخدامها', 'Data and its use', '{\"text\":\"تُستخدم بيانات الحساب للتعريف بالمستخدم وإدارة تسجيل الدخول. وتُستخدم بيانات المسافرين التي تقدمها لإرسال طلب الحجز وإصدار التذكرة عند اعتمادها. لا تدخل بيانات الدفع بالبطاقات إلى نماذج الحجز في المنصة. يمكن طلب المساعدة عبر قنوات الاتصال المنشورة.\"}', 1, 1, '2026-12-04 23:37:00', '2026-12-04 23:37:00', NULL, '{\"ar\":{\"title\":\"البيانات واستخدامها\",\"content\":{\"text\":\"تُستخدم بيانات الحساب للتعريف بالمستخدم وإدارة تسجيل الدخول. وتُستخدم بيانات المسافرين التي تقدمها لإرسال طلب الحجز وإصدار التذكرة عند اعتمادها. لا تدخل بيانات الدفع بالبطاقات إلى نماذج الحجز في المنصة. يمكن طلب المساعدة عبر قنوات الاتصال المنشورة.\"}},\"en\":{\"title\":\"Data and its use\",\"content\":{\"text\":\"Account information is used to identify users and manage sign-in. Passenger details are used to submit a booking request and issue a ticket when approved. Card payment details are not entered into the platform booking forms. You can request help through the published contact channels.\"}}}'),
(16, 5, 'hero', 'شروط استخدام واضحة', 'Clear terms of use', '{\"text\":\"يرجى مراجعة هذه الإرشادات قبل إرسال طلب الحجز.\",\"btn_text\":\"\",\"btn_link\":\"#\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}', 0, 1, '2026-12-04 23:37:00', '2026-12-04 23:37:00', NULL, '{\"ar\":{\"title\":\"شروط استخدام واضحة\",\"content\":{\"text\":\"يرجى مراجعة هذه الإرشادات قبل إرسال طلب الحجز.\",\"btn_text\":\"\",\"btn_link\":\"#\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}},\"en\":{\"title\":\"Clear terms of use\",\"content\":{\"text\":\"Please review these guidelines before submitting a booking request.\",\"btn_text\":\"\",\"btn_link\":\"#\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}}}'),
(17, 5, 'text', 'استخدام المنصة', 'Using the platform', '{\"text\":\"تُعرض الرحلات وفق البيانات المنشورة في النظام، وقد تتغير حالة المقاعد أو الأسعار قبل تأكيد الحجز. يتحمل المستخدم مسؤولية دقة بيانات المسافرين المدخلة. إرسال طلب الحجز لا يعني تأكيده؛ راجع حالة الطلب والتذكرة من حسابك واتبع تعليمات شركة النقل.\"}', 1, 1, '2026-12-04 23:37:00', '2026-12-04 23:37:00', NULL, '{\"ar\":{\"title\":\"استخدام المنصة\",\"content\":{\"text\":\"تُعرض الرحلات وفق البيانات المنشورة في النظام، وقد تتغير حالة المقاعد أو الأسعار قبل تأكيد الحجز. يتحمل المستخدم مسؤولية دقة بيانات المسافرين المدخلة. إرسال طلب الحجز لا يعني تأكيده؛ راجع حالة الطلب والتذكرة من حسابك واتبع تعليمات شركة النقل.\"}},\"en\":{\"title\":\"Using the platform\",\"content\":{\"text\":\"Trips are displayed from data published in the system; seat availability or fares may change before a booking is confirmed. Users are responsible for accurate passenger information. Submitting a booking request does not itself confirm the booking. Check your account for request and ticket status and follow the transport company instructions.\"}}}'),
(18, 6, 'hero', 'مركز المطورين وواجهة API', 'Developer center and API', '{\"text\":\"دليل التكامل الفعلي للقراءة عن الرحلات وتنفيذ عمليات الحجز المصرح بها.\",\"btn_text\":\"\",\"btn_link\":\"#\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}', 0, 1, '2026-12-04 23:37:00', '2026-12-04 23:37:00', NULL, '{\"ar\":{\"title\":\"مركز المطورين وواجهة API\",\"content\":{\"text\":\"دليل التكامل الفعلي للقراءة عن الرحلات وتنفيذ عمليات الحجز المصرح بها.\",\"btn_text\":\"\",\"btn_link\":\"#\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}},\"en\":{\"title\":\"Developer center and API\",\"content\":{\"text\":\"Practical integration documentation for reading trips and submitting authorized bookings.\",\"btn_text\":\"\",\"btn_link\":\"#\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}}}'),
(19, 6, 'html', 'مسارات API', 'API routes', '{\"html\":\"<section class=\\\"developer-section\\\"><div class=\\\"developer-section-head\\\"><span>القراءة العامة<\\/span><h2>مسارات API المتاحة<\\/h2><\\/div><div class=\\\"developer-table-wrap\\\"><table class=\\\"developer-table\\\"><thead><tr><th>المورد<\\/th><th>الطريقة والمسار<\\/th><th>الغرض<\\/th><\\/tr><\\/thead><tbody><tr><td>حالة الخدمة<\\/td><td>GET ?route=health<\\/td><td>حالة API وإصدارها.<\\/td><\\/tr><tr><td>الدول والمدن<\\/td><td>GET ?route=countries \\/ cities<\\/td><td>الدول والمدن النشطة.<\\/td><\\/tr><tr><td>الشركات والمسارات<\\/td><td>GET ?route=companies \\/ routes<\\/td><td>الشركات والمسارات المنشورة.<\\/td><\\/tr><tr><td>الرحلات القادمة<\\/td><td>GET ?route=trips\\/upcoming&amp;limit=20<\\/td><td>حتى 50 رحلة مفتوحة وقادمة.<\\/td><\\/tr><tr><td>البحث<\\/td><td>GET ?route=trips\\/search<\\/td><td>استخدم origin_city_id وdestination_city_id وdate=YYYY-MM-DD وbus_type اختياري.<\\/td><\\/tr><tr><td>تفاصيل الرحلة والمقاعد<\\/td><td>GET ?route=trips\\/ID و trips\\/ID\\/seats<\\/td><td>تفاصيل الرحلة والمقاعد المتاحة للمقطع.<\\/td><\\/tr><\\/tbody><\\/table><\\/div><p class=\\\"developer-note\\\">عنوان API الأساسي: <code>api\\/v1\\/index.php<\\/code>. أرسل ترويسة <code>Accept: application\\/json<\\/code> واقرأ غلاف success وdata من الاستجابة.<\\/p><\\/section>\"}', 1, 1, '2026-12-04 23:37:00', '2026-12-04 23:37:00', NULL, '{\"ar\":{\"title\":\"مسارات API\",\"content\":{\"html\":\"<section class=\\\"developer-section\\\"><div class=\\\"developer-section-head\\\"><span>القراءة العامة<\\/span><h2>مسارات API المتاحة<\\/h2><\\/div><div class=\\\"developer-table-wrap\\\"><table class=\\\"developer-table\\\"><thead><tr><th>المورد<\\/th><th>الطريقة والمسار<\\/th><th>الغرض<\\/th><\\/tr><\\/thead><tbody><tr><td>حالة الخدمة<\\/td><td>GET ?route=health<\\/td><td>حالة API وإصدارها.<\\/td><\\/tr><tr><td>الدول والمدن<\\/td><td>GET ?route=countries \\/ cities<\\/td><td>الدول والمدن النشطة.<\\/td><\\/tr><tr><td>الشركات والمسارات<\\/td><td>GET ?route=companies \\/ routes<\\/td><td>الشركات والمسارات المنشورة.<\\/td><\\/tr><tr><td>الرحلات القادمة<\\/td><td>GET ?route=trips\\/upcoming&amp;limit=20<\\/td><td>حتى 50 رحلة مفتوحة وقادمة.<\\/td><\\/tr><tr><td>البحث<\\/td><td>GET ?route=trips\\/search<\\/td><td>استخدم origin_city_id وdestination_city_id وdate=YYYY-MM-DD وbus_type اختياري.<\\/td><\\/tr><tr><td>تفاصيل الرحلة والمقاعد<\\/td><td>GET ?route=trips\\/ID و trips\\/ID\\/seats<\\/td><td>تفاصيل الرحلة والمقاعد المتاحة للمقطع.<\\/td><\\/tr><\\/tbody><\\/table><\\/div><p class=\\\"developer-note\\\">عنوان API الأساسي: <code>api\\/v1\\/index.php<\\/code>. أرسل ترويسة <code>Accept: application\\/json<\\/code> واقرأ غلاف success وdata من الاستجابة.<\\/p><\\/section>\"}},\"en\":{\"title\":\"API routes\",\"content\":{\"html\":\"<section class=\\\"developer-section\\\"><div class=\\\"developer-section-head\\\"><span>Public reads<\\/span><h2>Available API routes<\\/h2><\\/div><div class=\\\"developer-table-wrap\\\"><table class=\\\"developer-table\\\"><thead><tr><th>Resource<\\/th><th>Method and route<\\/th><th>Purpose<\\/th><\\/tr><\\/thead><tbody><tr><td>Health<\\/td><td>GET ?route=health<\\/td><td>API status and version.<\\/td><\\/tr><tr><td>Countries and cities<\\/td><td>GET ?route=countries \\/ cities<\\/td><td>Active countries and cities.<\\/td><\\/tr><tr><td>Companies and routes<\\/td><td>GET ?route=companies \\/ routes<\\/td><td>Published companies and routes.<\\/td><\\/tr><tr><td>Upcoming trips<\\/td><td>GET ?route=trips\\/upcoming&amp;limit=20<\\/td><td>Up to 50 open, upcoming trips.<\\/td><\\/tr><tr><td>Search<\\/td><td>GET ?route=trips\\/search<\\/td><td>Use origin_city_id, destination_city_id, date=YYYY-MM-DD, and optional bus_type.<\\/td><\\/tr><tr><td>Trip and seat details<\\/td><td>GET ?route=trips\\/ID and trips\\/ID\\/seats<\\/td><td>Trip details and seats available for a segment.<\\/td><\\/tr><\\/tbody><\\/table><\\/div><p class=\\\"developer-note\\\">API base URL: <code>api\\/v1\\/index.php<\\/code>. Send <code>Accept: application\\/json<\\/code> and read the success and data response envelope.<\\/p><\\/section>\"}}}'),
(20, 6, 'html', 'المصادقة', 'Authentication', '{\"html\":\"<section class=\\\"developer-section\\\"><div class=\\\"developer-section-head\\\"><span>المصادقة<\\/span><h2>الجلسة ورمز Bearer<\\/h2><\\/div><div class=\\\"developer-grid-two\\\"><article class=\\\"developer-card\\\"><h3>جلسة الموقع وCSRF<\\/h3><p>العمليات المعدّلة تتطلب مستخدماً مصادقاً ورمز CSRF صالحاً في ترويسة <code>X-CSRF-Token<\\/code>. احصل على الرمز من جلسة الموقع ولا تضع أسرار الخادم في تطبيق المتصفح.<\\/p><\\/article><article class=\\\"developer-card\\\"><h3>Bearer Token<\\/h3><p>تُرسل الرموز التي يصدرها النظام في ترويسة Authorization. يخزن الخادم بصمة الرمز ولا يعرض الرمز كاملاً مرة أخرى.<\\/p><pre><code>Authorization: Bearer YOUR_API_TOKEN\\nAccept: application\\/json<\\/code><\\/pre><\\/article><\\/div><p>تُرفض الطلبات غير المصرح بها برمز HTTP مناسب ورسالة عامة، ولا ينبغي اعتبار إخفاء عناصر الواجهة بديلاً عن تحقق الخادم.<\\/p><\\/section>\"}', 2, 1, '2026-12-04 23:37:00', '2026-12-04 23:37:00', NULL, '{\"ar\":{\"title\":\"المصادقة\",\"content\":{\"html\":\"<section class=\\\"developer-section\\\"><div class=\\\"developer-section-head\\\"><span>المصادقة<\\/span><h2>الجلسة ورمز Bearer<\\/h2><\\/div><div class=\\\"developer-grid-two\\\"><article class=\\\"developer-card\\\"><h3>جلسة الموقع وCSRF<\\/h3><p>العمليات المعدّلة تتطلب مستخدماً مصادقاً ورمز CSRF صالحاً في ترويسة <code>X-CSRF-Token<\\/code>. احصل على الرمز من جلسة الموقع ولا تضع أسرار الخادم في تطبيق المتصفح.<\\/p><\\/article><article class=\\\"developer-card\\\"><h3>Bearer Token<\\/h3><p>تُرسل الرموز التي يصدرها النظام في ترويسة Authorization. يخزن الخادم بصمة الرمز ولا يعرض الرمز كاملاً مرة أخرى.<\\/p><pre><code>Authorization: Bearer YOUR_API_TOKEN\\nAccept: application\\/json<\\/code><\\/pre><\\/article><\\/div><p>تُرفض الطلبات غير المصرح بها برمز HTTP مناسب ورسالة عامة، ولا ينبغي اعتبار إخفاء عناصر الواجهة بديلاً عن تحقق الخادم.<\\/p><\\/section>\"}},\"en\":{\"title\":\"Authentication\",\"content\":{\"html\":\"<section class=\\\"developer-section\\\"><div class=\\\"developer-section-head\\\"><span>Authentication<\\/span><h2>Sessions and bearer tokens<\\/h2><\\/div><div class=\\\"developer-grid-two\\\"><article class=\\\"developer-card\\\"><h3>Site session and CSRF<\\/h3><p>Mutating operations require an authenticated user and a valid CSRF token in the <code>X-CSRF-Token<\\/code> header. Obtain the token from the site session and never expose server secrets in a browser application.<\\/p><\\/article><article class=\\\"developer-card\\\"><h3>Bearer token<\\/h3><p>Tokens issued by the system are sent in the Authorization header. The server stores a token hash and does not reveal the full token again.<\\/p><pre><code>Authorization: Bearer YOUR_API_TOKEN\\nAccept: application\\/json<\\/code><\\/pre><\\/article><\\/div><p>Unauthorized requests receive an appropriate HTTP status and a generic message. Hiding interface elements is never a replacement for server-side authorization.<\\/p><\\/section>\"}}}'),
(21, 6, 'html', 'إنشاء الحجز', 'Create a booking', '{\"html\":\"<section class=\\\"developer-section\\\"><div class=\\\"developer-section-head\\\"><span>الحجز<\\/span><h2>إنشاء الحجز والتحقق من البيانات<\\/h2><\\/div><p>تتطلب عملية إنشاء الحجز حساباً مصادقاً وCSRF صالحاً. الحقول تشمل trip_id وsegment_id وseats وpassengers وقناة الدفع المسموحة. يعيد الخادم التحقق من الرحلة والمقطع والمقاعد والسعر والعملة؛ لا تعتمد على السعر المرسل من العميل.<\\/p><pre><code>POST ?route=bookings\\nContent-Type: application\\/json\\nX-CSRF-Token: CSRF_FROM_SESSION\\n\\n{\\n  \\\"trip_id\\\": 123,\\n  \\\"segment_id\\\": 456,\\n  \\\"seats\\\": [\\\"A1\\\"],\\n  \\\"passengers\\\": [{\\n    \\\"full_name_ar\\\": \\\"اسم المسافر\\\",\\n    \\\"gender\\\": \\\"male\\\",\\n    \\\"phone\\\": \\\"رقم الهاتف\\\"\\n  }],\\n  \\\"payment_channel\\\": \\\"company\\\"\\n}<\\/code><\\/pre><p>يقفل الخادم مخزون المقاعد داخل معاملة ويرفض الحجز المكرر أو المقعد غير المتاح. إلغاء الحجز عملية مصادق عليها وتخضع لحالة الحجز والصلاحيات.<\\/p><\\/section>\"}', 3, 1, '2026-12-04 23:37:00', '2026-12-04 23:37:00', NULL, '{\"ar\":{\"title\":\"إنشاء الحجز\",\"content\":{\"html\":\"<section class=\\\"developer-section\\\"><div class=\\\"developer-section-head\\\"><span>الحجز<\\/span><h2>إنشاء الحجز والتحقق من البيانات<\\/h2><\\/div><p>تتطلب عملية إنشاء الحجز حساباً مصادقاً وCSRF صالحاً. الحقول تشمل trip_id وsegment_id وseats وpassengers وقناة الدفع المسموحة. يعيد الخادم التحقق من الرحلة والمقطع والمقاعد والسعر والعملة؛ لا تعتمد على السعر المرسل من العميل.<\\/p><pre><code>POST ?route=bookings\\nContent-Type: application\\/json\\nX-CSRF-Token: CSRF_FROM_SESSION\\n\\n{\\n  \\\"trip_id\\\": 123,\\n  \\\"segment_id\\\": 456,\\n  \\\"seats\\\": [\\\"A1\\\"],\\n  \\\"passengers\\\": [{\\n    \\\"full_name_ar\\\": \\\"اسم المسافر\\\",\\n    \\\"gender\\\": \\\"male\\\",\\n    \\\"phone\\\": \\\"رقم الهاتف\\\"\\n  }],\\n  \\\"payment_channel\\\": \\\"company\\\"\\n}<\\/code><\\/pre><p>يقفل الخادم مخزون المقاعد داخل معاملة ويرفض الحجز المكرر أو المقعد غير المتاح. إلغاء الحجز عملية مصادق عليها وتخضع لحالة الحجز والصلاحيات.<\\/p><\\/section>\"}},\"en\":{\"title\":\"Create a booking\",\"content\":{\"html\":\"<section class=\\\"developer-section\\\"><div class=\\\"developer-section-head\\\"><span>Bookings<\\/span><h2>Create a booking and validate data<\\/h2><\\/div><p>Booking creation requires an authenticated account and a valid CSRF token. Fields include trip_id, segment_id, seats, passengers, and an allowed payment channel. The server revalidates the trip, segment, seats, price, and currency; never trust a price supplied by the client.<\\/p><pre><code>POST ?route=bookings\\nContent-Type: application\\/json\\nX-CSRF-Token: CSRF_FROM_SESSION\\n\\n{\\n  \\\"trip_id\\\": 123,\\n  \\\"segment_id\\\": 456,\\n  \\\"seats\\\": [\\\"A1\\\"],\\n  \\\"passengers\\\": [{\\n    \\\"full_name_ar\\\": \\\"Passenger name\\\",\\n    \\\"gender\\\": \\\"male\\\",\\n    \\\"phone\\\": \\\"Phone number\\\"\\n  }],\\n  \\\"payment_channel\\\": \\\"company\\\"\\n}<\\/code><\\/pre><p>The server locks seat inventory in a transaction and rejects duplicate bookings or unavailable seats. Cancellation is authenticated and subject to booking state and permissions.<\\/p><\\/section>\"}}}'),
(22, 6, 'html', 'الأمان والأخطاء', 'Security and errors', '{\"html\":\"<section class=\\\"developer-section\\\"><div class=\\\"developer-section-head\\\"><span>الأمان والاستجابة<\\/span><h2>أكواد الخطأ وحدود التكامل<\\/h2><\\/div><div class=\\\"developer-table-wrap\\\"><table class=\\\"developer-table\\\"><thead><tr><th>HTTP<\\/th><th>المعنى<\\/th><th>التصرف<\\/th><\\/tr><\\/thead><tbody><tr><td>401<\\/td><td>UNAUTHORIZED<\\/td><td>سجّل الدخول أو جدّد الاعتماد.<\\/td><\\/tr><tr><td>403<\\/td><td>FORBIDDEN<\\/td><td>تحقق من صلاحيات المستخدم.<\\/td><\\/tr><tr><td>404<\\/td><td>NOT_FOUND<\\/td><td>المورد غير موجود.<\\/td><\\/tr><tr><td>409<\\/td><td>SEAT_NOT_AVAILABLE<\\/td><td>أعد تحميل مخزون المقاعد.<\\/td><\\/tr><tr><td>422<\\/td><td>VALIDATION_ERROR<\\/td><td>راجع الحقول المرسلة.<\\/td><\\/tr><tr><td>429<\\/td><td>RATE_LIMITED<\\/td><td>خفّض معدل المحاولات.<\\/td><\\/tr><tr><td>500<\\/td><td>INTERNAL_SERVER_ERROR<\\/td><td>أعد المحاولة لاحقاً دون كشف تفاصيل داخلية.<\\/td><\\/tr><\\/tbody><\\/table><\\/div><p>استخدم HTTPS في الإنتاج، واحفظ الرموز على Backend آمن، ولا ترسل بيانات البطاقة إلى API. لا تتوفر حالياً Webhooks عامة لشركات النقل أو لوحة مفاتيح API مستقلة للشركات.<\\/p><\\/section>\"}', 4, 1, '2026-12-04 23:37:00', '2026-12-04 23:37:00', NULL, '{\"ar\":{\"title\":\"الأمان والأخطاء\",\"content\":{\"html\":\"<section class=\\\"developer-section\\\"><div class=\\\"developer-section-head\\\"><span>الأمان والاستجابة<\\/span><h2>أكواد الخطأ وحدود التكامل<\\/h2><\\/div><div class=\\\"developer-table-wrap\\\"><table class=\\\"developer-table\\\"><thead><tr><th>HTTP<\\/th><th>المعنى<\\/th><th>التصرف<\\/th><\\/tr><\\/thead><tbody><tr><td>401<\\/td><td>UNAUTHORIZED<\\/td><td>سجّل الدخول أو جدّد الاعتماد.<\\/td><\\/tr><tr><td>403<\\/td><td>FORBIDDEN<\\/td><td>تحقق من صلاحيات المستخدم.<\\/td><\\/tr><tr><td>404<\\/td><td>NOT_FOUND<\\/td><td>المورد غير موجود.<\\/td><\\/tr><tr><td>409<\\/td><td>SEAT_NOT_AVAILABLE<\\/td><td>أعد تحميل مخزون المقاعد.<\\/td><\\/tr><tr><td>422<\\/td><td>VALIDATION_ERROR<\\/td><td>راجع الحقول المرسلة.<\\/td><\\/tr><tr><td>429<\\/td><td>RATE_LIMITED<\\/td><td>خفّض معدل المحاولات.<\\/td><\\/tr><tr><td>500<\\/td><td>INTERNAL_SERVER_ERROR<\\/td><td>أعد المحاولة لاحقاً دون كشف تفاصيل داخلية.<\\/td><\\/tr><\\/tbody><\\/table><\\/div><p>استخدم HTTPS في الإنتاج، واحفظ الرموز على Backend آمن، ولا ترسل بيانات البطاقة إلى API. لا تتوفر حالياً Webhooks عامة لشركات النقل أو لوحة مفاتيح API مستقلة للشركات.<\\/p><\\/section>\"}},\"en\":{\"title\":\"Security and errors\",\"content\":{\"html\":\"<section class=\\\"developer-section\\\"><div class=\\\"developer-section-head\\\"><span>Security and responses<\\/span><h2>Error codes and integration notes<\\/h2><\\/div><div class=\\\"developer-table-wrap\\\"><table class=\\\"developer-table\\\"><thead><tr><th>HTTP<\\/th><th>Meaning<\\/th><th>Action<\\/th><\\/tr><\\/thead><tbody><tr><td>401<\\/td><td>UNAUTHORIZED<\\/td><td>Sign in or renew credentials.<\\/td><\\/tr><tr><td>403<\\/td><td>FORBIDDEN<\\/td><td>Check user permissions.<\\/td><\\/tr><tr><td>404<\\/td><td>NOT_FOUND<\\/td><td>The resource does not exist.<\\/td><\\/tr><tr><td>409<\\/td><td>SEAT_NOT_AVAILABLE<\\/td><td>Reload seat inventory.<\\/td><\\/tr><tr><td>422<\\/td><td>VALIDATION_ERROR<\\/td><td>Review submitted fields.<\\/td><\\/tr><tr><td>429<\\/td><td>RATE_LIMITED<\\/td><td>Reduce request frequency.<\\/td><\\/tr><tr><td>500<\\/td><td>INTERNAL_SERVER_ERROR<\\/td><td>Retry later without exposing internal details.<\\/td><\\/tr><\\/tbody><\\/table><\\/div><p>Use HTTPS in production, keep tokens in a secure backend, and never send card data to this API. Public transport-company webhooks and a standalone company API-key portal are not currently available.<\\/p><\\/section>\"}}}'),
(23, 7, 'hero', 'مرجع المطور السريع', 'Quick developer reference', '{\"text\":\"استخدم مركز المطورين للحصول على شرح المصادقة وتدفق الحجز الكامل.\",\"btn_text\":\"مركز المطورين\",\"btn_link\":\"developers.php\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}', 0, 1, '2026-12-04 23:37:00', '2026-12-04 23:37:00', NULL, '{\"ar\":{\"title\":\"مرجع المطور السريع\",\"content\":{\"text\":\"استخدم مركز المطورين للحصول على شرح المصادقة وتدفق الحجز الكامل.\",\"btn_text\":\"مركز المطورين\",\"btn_link\":\"developers.php\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}},\"en\":{\"title\":\"Quick developer reference\",\"content\":{\"text\":\"Use the developer center for authentication details and the complete booking flow.\",\"btn_text\":\"Developer center\",\"btn_link\":\"developers.php\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}}}'),
(24, 7, 'html', 'مسارات القراءة العامة', 'Public read routes', '{\"html\":\"<section class=\\\"developer-section\\\"><div class=\\\"developer-section-head\\\"><span>القراءة العامة<\\/span><h2>مسارات API المتاحة<\\/h2><\\/div><div class=\\\"developer-table-wrap\\\"><table class=\\\"developer-table\\\"><thead><tr><th>المورد<\\/th><th>الطريقة والمسار<\\/th><th>الغرض<\\/th><\\/tr><\\/thead><tbody><tr><td>حالة الخدمة<\\/td><td>GET ?route=health<\\/td><td>حالة API وإصدارها.<\\/td><\\/tr><tr><td>الدول والمدن<\\/td><td>GET ?route=countries \\/ cities<\\/td><td>الدول والمدن النشطة.<\\/td><\\/tr><tr><td>الشركات والمسارات<\\/td><td>GET ?route=companies \\/ routes<\\/td><td>الشركات والمسارات المنشورة.<\\/td><\\/tr><tr><td>الرحلات القادمة<\\/td><td>GET ?route=trips\\/upcoming&amp;limit=20<\\/td><td>حتى 50 رحلة مفتوحة وقادمة.<\\/td><\\/tr><tr><td>البحث<\\/td><td>GET ?route=trips\\/search<\\/td><td>استخدم origin_city_id وdestination_city_id وdate=YYYY-MM-DD وbus_type اختياري.<\\/td><\\/tr><tr><td>تفاصيل الرحلة والمقاعد<\\/td><td>GET ?route=trips\\/ID و trips\\/ID\\/seats<\\/td><td>تفاصيل الرحلة والمقاعد المتاحة للمقطع.<\\/td><\\/tr><\\/tbody><\\/table><\\/div><p class=\\\"developer-note\\\">عنوان API الأساسي: <code>api\\/v1\\/index.php<\\/code>. أرسل ترويسة <code>Accept: application\\/json<\\/code> واقرأ غلاف success وdata من الاستجابة.<\\/p><\\/section>\"}', 1, 1, '2026-12-04 23:37:00', '2026-12-04 23:37:00', NULL, '{\"ar\":{\"title\":\"مسارات القراءة العامة\",\"content\":{\"html\":\"<section class=\\\"developer-section\\\"><div class=\\\"developer-section-head\\\"><span>القراءة العامة<\\/span><h2>مسارات API المتاحة<\\/h2><\\/div><div class=\\\"developer-table-wrap\\\"><table class=\\\"developer-table\\\"><thead><tr><th>المورد<\\/th><th>الطريقة والمسار<\\/th><th>الغرض<\\/th><\\/tr><\\/thead><tbody><tr><td>حالة الخدمة<\\/td><td>GET ?route=health<\\/td><td>حالة API وإصدارها.<\\/td><\\/tr><tr><td>الدول والمدن<\\/td><td>GET ?route=countries \\/ cities<\\/td><td>الدول والمدن النشطة.<\\/td><\\/tr><tr><td>الشركات والمسارات<\\/td><td>GET ?route=companies \\/ routes<\\/td><td>الشركات والمسارات المنشورة.<\\/td><\\/tr><tr><td>الرحلات القادمة<\\/td><td>GET ?route=trips\\/upcoming&amp;limit=20<\\/td><td>حتى 50 رحلة مفتوحة وقادمة.<\\/td><\\/tr><tr><td>البحث<\\/td><td>GET ?route=trips\\/search<\\/td><td>استخدم origin_city_id وdestination_city_id وdate=YYYY-MM-DD وbus_type اختياري.<\\/td><\\/tr><tr><td>تفاصيل الرحلة والمقاعد<\\/td><td>GET ?route=trips\\/ID و trips\\/ID\\/seats<\\/td><td>تفاصيل الرحلة والمقاعد المتاحة للمقطع.<\\/td><\\/tr><\\/tbody><\\/table><\\/div><p class=\\\"developer-note\\\">عنوان API الأساسي: <code>api\\/v1\\/index.php<\\/code>. أرسل ترويسة <code>Accept: application\\/json<\\/code> واقرأ غلاف success وdata من الاستجابة.<\\/p><\\/section>\"}},\"en\":{\"title\":\"Public read routes\",\"content\":{\"html\":\"<section class=\\\"developer-section\\\"><div class=\\\"developer-section-head\\\"><span>Public reads<\\/span><h2>Available API routes<\\/h2><\\/div><div class=\\\"developer-table-wrap\\\"><table class=\\\"developer-table\\\"><thead><tr><th>Resource<\\/th><th>Method and route<\\/th><th>Purpose<\\/th><\\/tr><\\/thead><tbody><tr><td>Health<\\/td><td>GET ?route=health<\\/td><td>API status and version.<\\/td><\\/tr><tr><td>Countries and cities<\\/td><td>GET ?route=countries \\/ cities<\\/td><td>Active countries and cities.<\\/td><\\/tr><tr><td>Companies and routes<\\/td><td>GET ?route=companies \\/ routes<\\/td><td>Published companies and routes.<\\/td><\\/tr><tr><td>Upcoming trips<\\/td><td>GET ?route=trips\\/upcoming&amp;limit=20<\\/td><td>Up to 50 open, upcoming trips.<\\/td><\\/tr><tr><td>Search<\\/td><td>GET ?route=trips\\/search<\\/td><td>Use origin_city_id, destination_city_id, date=YYYY-MM-DD, and optional bus_type.<\\/td><\\/tr><tr><td>Trip and seat details<\\/td><td>GET ?route=trips\\/ID and trips\\/ID\\/seats<\\/td><td>Trip details and seats available for a segment.<\\/td><\\/tr><\\/tbody><\\/table><\\/div><p class=\\\"developer-note\\\">API base URL: <code>api\\/v1\\/index.php<\\/code>. Send <code>Accept: application\\/json<\\/code> and read the success and data response envelope.<\\/p><\\/section>\"}}}'),
(25, 7, 'text', 'تنسيق الاستجابة', 'Response format', '{\"text\":\"تعيد الواجهة استجابة JSON تتضمن success وmessage وdata. تعامل مع رمز HTTP ومع قيمة success قبل استخدام البيانات، واعرض رسالة مناسبة عند تعذر الطلب.\"}', 2, 1, '2026-12-04 23:37:00', '2026-12-04 23:37:00', NULL, '{\"ar\":{\"title\":\"تنسيق الاستجابة\",\"content\":{\"text\":\"تعيد الواجهة استجابة JSON تتضمن success وmessage وdata. تعامل مع رمز HTTP ومع قيمة success قبل استخدام البيانات، واعرض رسالة مناسبة عند تعذر الطلب.\"}},\"en\":{\"title\":\"Response format\",\"content\":{\"text\":\"The API returns JSON with success, message, and data. Check both the HTTP status and success value before using the response, and show a suitable message when a request fails.\"}}}'),
(26, 8, 'hero', 'إجابات تساعدك على السفر', 'Answers to help you travel', '{\"text\":\"راجع أكثر الأسئلة شيوعاً حول البحث والحجز.\",\"btn_text\":\"\",\"btn_link\":\"#\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}', 0, 1, '2026-12-04 23:37:00', '2026-12-04 23:37:00', NULL, '{\"ar\":{\"title\":\"إجابات تساعدك على السفر\",\"content\":{\"text\":\"راجع أكثر الأسئلة شيوعاً حول البحث والحجز.\",\"btn_text\":\"\",\"btn_link\":\"#\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}},\"en\":{\"title\":\"Answers to help you travel\",\"content\":{\"text\":\"Find answers to common questions about searching and booking.\",\"btn_text\":\"\",\"btn_link\":\"#\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}}}'),
(27, 8, 'faq', 'أسئلة وأجوبة', 'Questions and answers', '{\"items\":[{\"question\":\"كيف أبحث عن رحلة؟\",\"answer\":\"اختر مدينة الانطلاق والوصول وتاريخ السفر، ثم اضغط بحث لمراجعة النتائج المتاحة.\"},{\"question\":\"هل إرسال الطلب يؤكد الحجز؟\",\"answer\":\"لا، تابع حالة الطلب من حسابك حتى يظهر تأكيد الحجز أو التذكرة.\"},{\"question\":\"كيف أرى المقاعد المتاحة؟\",\"answer\":\"افتح الرحلة المناسبة وانتقل إلى اختيار المقاعد لعرض الحالة الحالية.\"}]}', 1, 1, '2026-12-04 23:37:00', '2026-12-04 23:37:00', NULL, '{\"ar\":{\"title\":\"أسئلة وأجوبة\",\"content\":{\"items\":[{\"question\":\"كيف أبحث عن رحلة؟\",\"answer\":\"اختر مدينة الانطلاق والوصول وتاريخ السفر، ثم اضغط بحث لمراجعة النتائج المتاحة.\"},{\"question\":\"هل إرسال الطلب يؤكد الحجز؟\",\"answer\":\"لا، تابع حالة الطلب من حسابك حتى يظهر تأكيد الحجز أو التذكرة.\"},{\"question\":\"كيف أرى المقاعد المتاحة؟\",\"answer\":\"افتح الرحلة المناسبة وانتقل إلى اختيار المقاعد لعرض الحالة الحالية.\"}]}},\"en\":{\"title\":\"Questions and answers\",\"content\":{\"items\":[{\"question\":\"How do I search for a trip?\",\"answer\":\"Choose your departure city, destination, and travel date, then search to review available results.\"},{\"question\":\"Does submitting a request confirm a booking?\",\"answer\":\"No. Follow the request in your account until a booking confirmation or ticket is issued.\"},{\"question\":\"How can I see available seats?\",\"answer\":\"Open a trip and continue to seat selection to view current availability.\"}]}}}'),
(28, 9, 'hero', 'أدوات عملية لرحلتك القادمة', 'Helpful tools for your next trip', '{\"text\":\"كل ما تحتاجه للانتقال من البحث إلى متابعة الحجز.\",\"btn_text\":\"\",\"btn_link\":\"#\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}', 0, 1, '2026-12-04 23:37:00', '2026-12-04 23:37:00', NULL, '{\"ar\":{\"title\":\"أدوات عملية لرحلتك القادمة\",\"content\":{\"text\":\"كل ما تحتاجه للانتقال من البحث إلى متابعة الحجز.\",\"btn_text\":\"\",\"btn_link\":\"#\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}},\"en\":{\"title\":\"Helpful tools for your next trip\",\"content\":{\"text\":\"Everything you need from search through booking follow-up.\",\"btn_text\":\"\",\"btn_link\":\"#\",\"background_color\":\"#174a7e\",\"text_color\":\"#ffffff\"}}}'),
(29, 9, 'services', 'مميزات المنصة', 'Platform features', '{\"items\":[{\"icon\":\"bi-search\",\"title\":\"البحث عن الرحلات\",\"description\":\"صفّ النتائج حسب المسار وتاريخ السفر ونوع الباص.\"},{\"icon\":\"bi-bus-front\",\"title\":\"معلومات الرحلة\",\"description\":\"راجع بيانات الشركة والوقت والسعر قبل الاختيار.\"},{\"icon\":\"bi-person-check\",\"title\":\"إدارة الحجوزات\",\"description\":\"تابع حالة الطلب والتذاكر من حسابك.\"}]}', 1, 1, '2026-12-04 23:37:00', '2026-12-04 23:37:00', NULL, '{\"ar\":{\"title\":\"مميزات المنصة\",\"content\":{\"items\":[{\"icon\":\"bi-search\",\"title\":\"البحث عن الرحلات\",\"description\":\"صفّ النتائج حسب المسار وتاريخ السفر ونوع الباص.\"},{\"icon\":\"bi-bus-front\",\"title\":\"معلومات الرحلة\",\"description\":\"راجع بيانات الشركة والوقت والسعر قبل الاختيار.\"},{\"icon\":\"bi-person-check\",\"title\":\"إدارة الحجوزات\",\"description\":\"تابع حالة الطلب والتذاكر من حسابك.\"}]}},\"en\":{\"title\":\"Platform features\",\"content\":{\"items\":[{\"icon\":\"bi-search\",\"title\":\"Trip search\",\"description\":\"Find options by route, travel date, and bus type.\"},{\"icon\":\"bi-bus-front\",\"title\":\"Trip information\",\"description\":\"Review company, schedule, and fare details before choosing.\"},{\"icon\":\"bi-person-check\",\"title\":\"Booking management\",\"description\":\"Follow request status and tickets in your account.\"}]}}}');

-- --------------------------------------------------------

--
-- بنية الجدول `cms_settings`
--

CREATE TABLE `cms_settings` (
  `setting_key` varchar(60) NOT NULL,
  `setting_value` text DEFAULT NULL,
  `updated_by` bigint(20) UNSIGNED DEFAULT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `cms_settings`
--

INSERT INTO `cms_settings` (`setting_key`, `setting_value`, `updated_by`, `updated_at`) VALUES
('disabled_page_behavior', '404', 1, '2026-12-04 22:50:25');

-- --------------------------------------------------------

--
-- بنية الجدول `companies`
--

CREATE TABLE `companies` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `legal_name` varchar(180) NOT NULL,
  `trade_name` varchar(180) NOT NULL,
  `logo_path` varchar(500) DEFAULT NULL,
  `cover_image_path` varchar(500) DEFAULT NULL,
  `country_id` bigint(20) UNSIGNED NOT NULL,
  `city_id` bigint(20) UNSIGNED DEFAULT NULL,
  `address` varchar(500) DEFAULT NULL,
  `latitude` decimal(10,7) DEFAULT NULL,
  `longitude` decimal(10,7) DEFAULT NULL,
  `phone` varchar(32) DEFAULT NULL,
  `email` varchar(190) DEFAULT NULL,
  `base_currency_id` bigint(20) UNSIGNED NOT NULL,
  `manager_user_id` bigint(20) UNSIGNED DEFAULT NULL,
  `status` enum('active','suspended') NOT NULL DEFAULT 'active',
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `companies`
--

INSERT INTO `companies` (`id`, `legal_name`, `trade_name`, `logo_path`, `cover_image_path`, `country_id`, `city_id`, `address`, `latitude`, `longitude`, `phone`, `email`, `base_currency_id`, `manager_user_id`, `status`, `created_at`, `updated_at`) VALUES
(1, 'شركة النور اليمنية للنقل والسياحة', 'شركة النور للنقل', 'uploads/companies/noor/logo.png', 'uploads/companies/noor/cover.png', 1, 1, 'صنعاء، الجمهورية اليمنية', NULL, NULL, '+967 1 234 567', 'support@noor-transport.local', 1, NULL, 'suspended', '2026-08-26 19:36:29', '2026-08-31 17:57:54'),
(2, 'شركة المصتدر', 'شركة المتصدار', 'uploads/companies/2/logo.png', 'uploads/companies/2/cover.jpg', 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, 'active', '2026-08-26 20:24:10', '2026-08-26 20:36:50'),
(3, 'شركة ترحيب', 'شركة ترحيب', 'uploads/companies/3/logo.jpg', NULL, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, 'active', '2026-08-31 17:57:48', '2026-08-31 17:59:23'),
(4, 'شركة العاديات السريعة', 'شركة العاديات السريعة', 'uploads/companies/4/logo.jpg', 'uploads/companies/4/cover.jpg', 2, 7, NULL, NULL, NULL, '05', NULL, 1, NULL, 'active', '2026-09-06 07:36:47', '2026-09-06 07:36:47');

-- --------------------------------------------------------

--
-- بنية الجدول `company_cities`
--

CREATE TABLE `company_cities` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `company_id` bigint(20) UNSIGNED NOT NULL,
  `city_id` bigint(20) UNSIGNED NOT NULL,
  `status` enum('active','frozen') NOT NULL DEFAULT 'active',
  `updated_by_user_id` bigint(20) UNSIGNED DEFAULT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- بنية الجدول `company_currencies`
--

CREATE TABLE `company_currencies` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `company_id` bigint(20) UNSIGNED NOT NULL,
  `currency_id` bigint(20) UNSIGNED NOT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `is_default` tinyint(1) NOT NULL DEFAULT 0,
  `exchange_rate` decimal(18,8) DEFAULT NULL,
  `updated_by_user_id` bigint(20) UNSIGNED DEFAULT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- بنية الجدول `company_exchange_rate_logs`
--

CREATE TABLE `company_exchange_rate_logs` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `company_id` bigint(20) UNSIGNED NOT NULL,
  `currency_id` bigint(20) UNSIGNED NOT NULL,
  `old_rate` decimal(18,8) DEFAULT NULL,
  `new_rate` decimal(18,8) DEFAULT NULL,
  `changed_by_user_id` bigint(20) UNSIGNED DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- بنية الجدول `company_fee_policies`
--

CREATE TABLE `company_fee_policies` (
  `company_id` bigint(20) UNSIGNED NOT NULL,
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
  `updated_by_user_id` bigint(20) UNSIGNED DEFAULT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- بنية الجدول `company_financial_settings`
--

CREATE TABLE `company_financial_settings` (
  `company_id` bigint(20) UNSIGNED NOT NULL,
  `settlement_cycle_days` smallint(5) UNSIGNED NOT NULL DEFAULT 7,
  `payment_due_days` smallint(5) UNSIGNED NOT NULL DEFAULT 0,
  `credit_limit_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `allow_agent_credit` tinyint(1) NOT NULL DEFAULT 0,
  `notes_ar` varchar(500) DEFAULT NULL,
  `updated_by_user_id` bigint(20) UNSIGNED DEFAULT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- بنية الجدول `company_images`
--

CREATE TABLE `company_images` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `company_id` bigint(20) UNSIGNED NOT NULL,
  `image_path` varchar(500) NOT NULL,
  `image_order` tinyint(3) UNSIGNED NOT NULL,
  `status` enum('active','inactive') NOT NULL DEFAULT 'active',
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `company_images`
--

INSERT INTO `company_images` (`id`, `company_id`, `image_path`, `image_order`, `status`, `created_at`, `updated_at`) VALUES
(1, 1, 'uploads/companies/noor/gallery-1.png', 1, 'active', '2026-08-26 19:36:29', '2026-08-26 19:36:29'),
(2, 1, 'uploads/companies/noor/gallery-2.png', 2, 'active', '2026-08-26 19:36:29', '2026-08-26 19:36:29'),
(3, 2, 'uploads/companies/2/gallery/image-1.jpg', 1, 'active', '2026-08-26 20:36:50', '2026-08-26 20:36:50'),
(4, 2, 'uploads/companies/2/gallery/image-2.jpg', 2, 'active', '2026-08-26 20:36:51', '2026-08-26 20:36:51'),
(5, 2, 'uploads/companies/2/gallery/image-3.jpg', 3, 'active', '2026-08-26 20:36:52', '2026-08-26 20:36:52'),
(6, 2, 'uploads/companies/2/gallery/image-4.jpg', 4, 'active', '2026-08-26 20:36:53', '2026-08-26 20:36:53'),
(7, 2, 'uploads/companies/2/gallery/image-5.jpg', 5, 'active', '2026-08-26 20:36:53', '2026-08-26 20:36:53'),
(8, 2, 'uploads/companies/2/gallery/image-6.jpg', 6, 'active', '2026-08-26 20:36:54', '2026-08-26 20:36:54'),
(9, 3, 'uploads/companies/3/gallery/image-1.jpg', 1, 'active', '2026-08-31 17:58:30', '2026-08-31 17:58:30'),
(10, 3, 'uploads/companies/3/gallery/image-2.jpg', 2, 'active', '2026-08-31 17:58:30', '2026-08-31 17:58:30'),
(11, 3, 'uploads/companies/3/gallery/image-3.jpg', 3, 'active', '2026-08-31 17:58:31', '2026-08-31 17:58:31'),
(12, 3, 'uploads/companies/3/gallery/image-4.jpg', 4, 'active', '2026-08-31 17:58:31', '2026-08-31 17:58:31'),
(13, 3, 'uploads/companies/3/gallery/image-5.jpg', 5, 'active', '2026-08-31 17:58:32', '2026-08-31 17:58:32'),
(14, 3, 'uploads/companies/3/gallery/image-6.jpg', 6, 'active', '2026-08-31 17:58:32', '2026-08-31 17:58:32'),
(15, 4, 'uploads/companies/4/gallery/image-1.jpg', 1, 'active', '2026-09-06 07:36:48', '2026-09-06 07:36:48'),
(16, 4, 'uploads/companies/4/gallery/image-2.jpg', 2, 'active', '2026-09-06 07:36:48', '2026-09-06 07:36:48'),
(17, 4, 'uploads/companies/4/gallery/image-3.jpg', 3, 'active', '2026-09-06 07:36:48', '2026-09-06 07:36:48');

-- --------------------------------------------------------

--
-- بنية الجدول `company_role_permissions`
--

CREATE TABLE `company_role_permissions` (
  `company_id` bigint(20) UNSIGNED NOT NULL,
  `role_id` bigint(20) UNSIGNED NOT NULL,
  `permission_id` bigint(20) UNSIGNED NOT NULL,
  `granted_by` bigint(20) UNSIGNED DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- بنية الجدول `company_settlements`
--

CREATE TABLE `company_settlements` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `company_id` bigint(20) UNSIGNED NOT NULL,
  `agent_id` bigint(20) UNSIGNED DEFAULT NULL,
  `currency_id` bigint(20) UNSIGNED NOT NULL,
  `total_sales` decimal(14,2) NOT NULL DEFAULT 0.00,
  `total_commissions` decimal(14,2) NOT NULL DEFAULT 0.00,
  `total_paid` decimal(14,2) NOT NULL DEFAULT 0.00,
  `outstanding_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `period_start` date NOT NULL,
  `period_end` date NOT NULL,
  `settled_at` datetime DEFAULT NULL,
  `status` enum('draft','settled','cancelled') NOT NULL DEFAULT 'draft',
  `created_by_user_id` bigint(20) UNSIGNED DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- بنية الجدول `company_users`
--

CREATE TABLE `company_users` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `company_id` bigint(20) UNSIGNED NOT NULL,
  `user_id` bigint(20) UNSIGNED NOT NULL,
  `employee_code` varchar(64) DEFAULT NULL,
  `status` enum('active','suspended') NOT NULL DEFAULT 'active',
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `company_users`
--

INSERT INTO `company_users` (`id`, `company_id`, `user_id`, `employee_code`, `status`, `created_at`) VALUES
(5, 2, 28, NULL, 'active', '2026-12-11 00:09:08');

-- --------------------------------------------------------

--
-- بنية الجدول `contact_branches`
--

CREATE TABLE `contact_branches` (
  `id` int(10) UNSIGNED NOT NULL,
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
  `created_by` bigint(20) UNSIGNED DEFAULT NULL,
  `updated_by` bigint(20) UNSIGNED DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- بنية الجدول `contact_channels`
--

CREATE TABLE `contact_channels` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `type` varchar(40) NOT NULL,
  `title_ar` varchar(160) NOT NULL,
  `value` varchar(500) NOT NULL,
  `description_ar` varchar(500) DEFAULT NULL,
  `icon` varchar(80) DEFAULT NULL,
  `sort_order` smallint(6) NOT NULL DEFAULT 0,
  `status` enum('active','inactive') NOT NULL DEFAULT 'active',
  `created_by` bigint(20) UNSIGNED DEFAULT NULL,
  `updated_by` bigint(20) UNSIGNED DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `contact_channels`
--

INSERT INTO `contact_channels` (`id`, `type`, `title_ar`, `value`, `description_ar`, `icon`, `sort_order`, `status`, `created_by`, `updated_by`, `created_at`, `updated_at`) VALUES
(1, 'phone', 'الهاتف', '+967 770105284', 'الدعم والحجوزات من 08:00 إلى 20:00', 'bi-telephone', 1, 'active', NULL, 1, '2026-08-26 19:36:29', '2026-12-04 22:26:46'),
(2, 'whatsapp', 'واتساب', '+967773656316', 'رسائل سريعة لخدمة العملاء', 'bi-whatsapp', 2, 'active', NULL, 1, '2026-08-26 19:36:29', '2026-12-04 22:27:18'),
(3, 'email', 'البريد الإلكتروني', 'support@rihla.local', 'نستقبل استفساراتكم وطلبات الدعم', 'bi-envelope', 3, 'active', NULL, NULL, '2026-08-26 19:36:29', '2026-08-26 19:36:29'),
(4, 'location', 'موقع المكتب', 'صنعاء، الجمهورية اليمنية', 'مكتب خدمة العملاء الرئيسي', 'bi-geo-alt', 4, 'inactive', NULL, NULL, '2026-08-26 19:36:29', '2026-08-26 19:36:29'),
(5, 'hours', 'ساعات العمل', 'يوميًا 08:00 — 20:00', 'عدا العطلات الرسمية', 'bi-clock', 5, 'active', NULL, NULL, '2026-08-26 19:36:29', '2026-08-26 19:36:29');

-- --------------------------------------------------------

--
-- بنية الجدول `contact_messages`
--

CREATE TABLE `contact_messages` (
  `id` bigint(20) UNSIGNED NOT NULL,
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
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `contact_messages`
--

INSERT INTO `contact_messages` (`id`, `full_name`, `phone`, `email`, `subject`, `message`, `status`, `ip_address`, `user_agent`, `read_at`, `created_at`, `updated_at`) VALUES
(1, 'MOHAMED M. AL-GHAZALI', '+967770105284', 'mahumad7733@gmail.com', '9ن98', 'ن98وخز', 'new', '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', NULL, '2026-12-10 23:33:33', '2026-12-10 23:33:33');

-- --------------------------------------------------------

--
-- بنية الجدول `countries`
--

CREATE TABLE `countries` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `code` char(2) NOT NULL,
  `name_ar` varchar(120) NOT NULL,
  `phone_code` varchar(10) DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `countries`
--

INSERT INTO `countries` (`id`, `code`, `name_ar`, `phone_code`, `is_active`, `created_at`) VALUES
(1, 'YE', 'اليمن', '+967', 1, '2026-08-26 19:36:29'),
(2, 'SR', 'السعودي', '+966', 1, '2026-08-26 20:43:09'),
(3, 'JJ', 'الامارت', '+965', 1, '2026-08-26 20:49:01'),
(4, 'ZZ', 'دولة اختبار نهائية', '+999', 1, '2026-08-26 21:31:00');

-- --------------------------------------------------------

--
-- بنية الجدول `currencies`
--

CREATE TABLE `currencies` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `code` char(3) NOT NULL,
  `name_ar` varchar(120) NOT NULL,
  `symbol_ar` varchar(16) NOT NULL,
  `decimal_places` tinyint(3) UNSIGNED NOT NULL DEFAULT 2,
  `is_default` tinyint(1) NOT NULL DEFAULT 0,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `currencies`
--

INSERT INTO `currencies` (`id`, `code`, `name_ar`, `symbol_ar`, `decimal_places`, `is_default`, `is_active`, `created_at`) VALUES
(1, 'YER', 'الريال اليمني', 'ر.ي', 0, 1, 1, '2026-08-26 19:36:29'),
(2, 'TST', 'عملة اختبار محدثة', 'ت', 2, 0, 1, '2026-08-26 21:46:03'),
(3, 'SER', 'ريال سعودي', 'ر.س', 2, 0, 1, '2026-09-06 07:38:09'),
(4, 'SAR', 'الريال السعودي', 'ر.س', 2, 0, 1, '2026-12-02 00:04:04');

-- --------------------------------------------------------

--
-- بنية الجدول `customers`
--

CREATE TABLE `customers` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `user_id` bigint(20) UNSIGNED NOT NULL,
  `country_id` bigint(20) UNSIGNED NOT NULL,
  `city_id` bigint(20) UNSIGNED DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `customers`
--

INSERT INTO `customers` (`id`, `user_id`, `country_id`, `city_id`, `created_at`) VALUES
(4, 5, 1, 1, '2026-08-26 22:25:28'),
(6, 9, 1, 1, '2026-08-26 22:15:48'),
(8, 11, 1, 1, '2026-08-26 23:10:33'),
(9, 13, 1, 1, '2026-08-27 18:28:21'),
(10, 14, 1, 4, '2026-09-06 07:42:34'),
(16, 27, 1, 1, '2026-12-10 23:04:10');

-- --------------------------------------------------------

--
-- بنية الجدول `exchange_rates`
--

CREATE TABLE `exchange_rates` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `base_currency_id` bigint(20) UNSIGNED NOT NULL,
  `quote_currency_id` bigint(20) UNSIGNED NOT NULL,
  `rate` decimal(18,8) NOT NULL,
  `effective_at` datetime NOT NULL,
  `expires_at` datetime DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_by` bigint(20) UNSIGNED DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `exchange_rates`
--

INSERT INTO `exchange_rates` (`id`, `base_currency_id`, `quote_currency_id`, `rate`, `effective_at`, `expires_at`, `is_active`, `created_by`, `created_at`) VALUES
(1, 1, 2, 250.00000000, '2026-08-26 18:46:03', NULL, 1, 1, '2026-08-26 21:46:03');

-- --------------------------------------------------------

--
-- بنية الجدول `expenses`
--

CREATE TABLE `expenses` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `company_id` bigint(20) UNSIGNED NOT NULL,
  `currency_id` bigint(20) UNSIGNED NOT NULL,
  `amount` decimal(14,2) NOT NULL,
  `category_ar` varchar(160) NOT NULL,
  `description_ar` varchar(500) DEFAULT NULL,
  `expense_date` date NOT NULL,
  `recorded_by_user_id` bigint(20) UNSIGNED DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- بنية الجدول `invoices`
--

CREATE TABLE `invoices` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `invoice_number` varchar(64) NOT NULL,
  `booking_id` bigint(20) UNSIGNED DEFAULT NULL,
  `payment_id` bigint(20) UNSIGNED DEFAULT NULL,
  `invoice_type` varchar(32) NOT NULL DEFAULT 'simplified',
  `status` varchar(32) NOT NULL DEFAULT 'draft',
  `currency_id` bigint(20) UNSIGNED NOT NULL,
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
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- بنية الجدول `invoice_lines`
--

CREATE TABLE `invoice_lines` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `invoice_id` bigint(20) UNSIGNED NOT NULL,
  `description_ar` varchar(500) NOT NULL,
  `quantity` decimal(12,3) NOT NULL DEFAULT 1.000,
  `unit_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `line_subtotal` decimal(14,2) NOT NULL DEFAULT 0.00,
  `tax_rate` decimal(9,4) DEFAULT NULL,
  `tax_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `line_total` decimal(14,2) NOT NULL DEFAULT 0.00,
  `snapshot_json` longtext DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- بنية الجدول `languages`
--

CREATE TABLE `languages` (
  `id` smallint(5) UNSIGNED NOT NULL,
  `name_ar` varchar(120) NOT NULL,
  `name_native` varchar(120) NOT NULL,
  `code` varchar(16) NOT NULL,
  `direction` enum('rtl','ltr') NOT NULL DEFAULT 'ltr',
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `is_default` tinyint(1) NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `languages`
--

INSERT INTO `languages` (`id`, `name_ar`, `name_native`, `code`, `direction`, `is_active`, `is_default`, `created_at`, `updated_at`) VALUES
(1, 'العربية', 'العربية', 'ar', 'rtl', 1, 1, '2026-08-27 23:10:12', '2026-08-27 23:10:12'),
(2, 'الإنجليزية', 'English', 'en', 'ltr', 1, 0, '2026-08-27 23:10:12', '2026-08-27 23:10:12');

-- --------------------------------------------------------

--
-- بنية الجدول `login_attempts`
--

CREATE TABLE `login_attempts` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `email` varchar(190) NOT NULL,
  `ip_address` varchar(45) NOT NULL,
  `was_successful` tinyint(1) NOT NULL DEFAULT 0,
  `attempted_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `login_attempts`
--

INSERT INTO `login_attempts` (`id`, `email`, `ip_address`, `was_successful`, `attempted_at`) VALUES
(7, 'محمد', '127.0.0.1', 1, '2026-08-26 19:54:41'),
(8, 'محمد', '::1', 1, '2026-08-26 19:58:09'),
(9, 'محمد', '::1', 1, '2026-08-26 19:58:23'),
(10, 'محمد', '192.168.0.48', 1, '2026-08-26 20:33:50'),
(11, 'محمد', '::1', 1, '2026-08-26 20:37:13'),
(12, 'محمد', '::1', 1, '2026-08-26 20:41:44'),
(13, 'محمد', '::1', 1, '2026-08-26 20:45:03'),
(14, 'محمد', '::1', 1, '2026-08-26 20:49:40'),
(15, 'محمد', '::1', 1, '2026-08-26 21:30:40'),
(16, 'محمد', '::1', 1, '2026-08-26 21:38:04'),
(17, 'محمد', '192.168.0.48', 1, '2026-08-26 22:24:40'),
(18, 'e2e.customer.2018192@example.com', '::1', 0, '2026-08-26 22:26:21'),
(19, 'e2e.customer.2018192@example.com', '::1', 1, '2026-08-26 22:26:22'),
(20, 'محمد', '::1', 1, '2026-08-26 22:26:57'),
(21, 'e2e.customer.2018192@example.com', '::1', 1, '2026-08-26 22:30:34'),
(22, 'e2e.customer.2018192@example.com', '::1', 0, '2026-08-26 22:31:48'),
(23, 'محمد', '10.158.235.1', 1, '2026-08-26 20:40:27'),
(24, 'محمد', '10.158.235.1', 1, '2026-08-26 20:49:37'),
(25, 'محمد', '10.16.114.1', 1, '2026-08-26 21:27:36'),
(26, 'محمد', '127.0.0.1', 1, '2026-08-26 22:28:26'),
(27, 'محمد', '127.0.0.1', 1, '2026-08-26 22:53:10'),
(28, 'الغزالي', '10.16.114.1', 1, '2026-08-27 00:23:27'),
(29, 'محمد', '185.97.92.116', 1, '2026-08-27 08:53:33'),
(30, 'محمد', '196.188.224.101', 1, '2026-08-27 09:28:28'),
(31, 'محمد', '31.31.191.242', 0, '2026-08-27 09:37:44'),
(32, 'محمد', '31.31.191.242', 0, '2026-08-27 09:37:45'),
(33, 'محمد', '31.31.191.242', 1, '2026-08-27 09:37:56'),
(34, 'محمد', '185.80.143.163', 1, '2026-08-27 14:50:52'),
(35, 'محمد', '185.80.143.183', 1, '2026-08-27 18:35:46'),
(36, 'محمد', '64.65.68.192', 1, '2026-08-31 17:54:13'),
(37, 'محمد', '5.163.88.186', 1, '2026-09-01 21:46:22'),
(38, 'محمد', '51.39.232.139', 1, '2026-09-05 05:29:19'),
(39, 'محمد', '51.253.247.159', 1, '2026-09-05 05:43:22'),
(40, 'محمد', '51.253.247.159', 1, '2026-09-05 05:44:05'),
(41, 'محمد', '51.253.247.159', 1, '2026-09-05 05:45:51'),
(42, 'محمد', '51.39.232.139', 1, '2026-09-06 07:30:44'),
(43, 'محمد', '51.235.91.171', 1, '2026-09-06 15:58:51'),
(44, 'محمد', '5.163.70.71', 1, '2026-09-06 16:02:10'),
(45, 'محمد', '176.16.15.27', 1, '2026-09-07 11:55:49'),
(46, 'محمد', '51.253.228.173', 1, '2026-09-08 19:43:54'),
(47, 'محمد', '110.238.41.181', 1, '2026-11-28 14:42:55'),
(48, 'محمد', '9.246.72.160', 1, '2026-11-29 07:01:05'),
(49, 'محمد', '9.246.72.160', 1, '2026-11-29 07:01:30'),
(50, 'محمد', '31.31.189.187', 1, '2026-11-30 11:41:48'),
(51, 'محمد', '::1', 1, '2026-12-01 23:51:23'),
(52, 'محمد', '::1', 0, '2026-12-02 00:22:51'),
(53, 'محمد', '::1', 1, '2026-12-02 00:23:00'),
(54, 'محمد', '::1', 1, '2026-12-02 00:27:24'),
(55, 'محمد', '::1', 1, '2026-12-02 00:39:31'),
(56, 'محمد', '::1', 1, '2026-12-02 01:00:20'),
(57, 'محمد', '::1', 1, '2026-12-03 16:54:41'),
(58, 'محمد', '::1', 1, '2026-12-03 17:09:40'),
(59, 'admin@example.com', '::1', 0, '2026-12-03 21:11:46'),
(60, 'mohammad@rihla.local', '::1', 1, '2026-12-03 21:24:16'),
(61, 'شامخ', '::1', 1, '2026-12-03 22:05:48'),
(62, 'mohammad', '::1', 0, '2026-12-03 22:16:10'),
(63, 'mohammad@rihla.local', '::1', 1, '2026-12-03 22:17:17'),
(64, 'mohammad@rihla.local', '::1', 1, '2026-12-03 22:30:32'),
(65, 'mohammad@rihla.local', '::1', 1, '2026-12-03 22:46:55'),
(66, 'محمد', '100.101.139.47', 0, '2026-12-03 22:47:48'),
(67, 'محمد', '100.101.139.47', 0, '2026-12-03 22:47:55'),
(68, 'محمد', '100.101.139.47', 0, '2026-12-03 22:48:07'),
(69, 'محمد', '100.101.139.47', 0, '2026-12-03 22:48:19'),
(70, 'محمد', '100.101.139.47', 0, '2026-12-03 22:48:34'),
(71, 'محمد', '::1', 1, '2026-12-04 19:01:26'),
(72, 'شامخ', '::1', 0, '2026-12-04 19:17:21'),
(73, 'محمد', '::1', 1, '2026-12-04 19:17:53'),
(74, 'شامخ', '::1', 0, '2026-12-04 19:18:56'),
(75, 'محمد', '::1', 1, '2026-12-04 19:25:25'),
(76, 'محمد', '::1', 1, '2026-12-04 19:35:46'),
(77, 'محمد', '::1', 1, '2026-12-04 23:47:32'),
(78, 'محمد', '::1', 1, '2026-12-06 23:04:16'),
(79, 'محمد', '::1', 1, '2026-12-07 00:55:59'),
(80, 'محمد', '::1', 1, '2026-12-07 02:34:10'),
(81, 'محمد', '::1', 1, '2026-12-08 01:39:18'),
(82, 'محمد', '::1', 1, '2026-12-08 03:17:48'),
(83, 'محمد', '::1', 1, '2026-12-08 18:48:24'),
(84, 'محمد', '100.101.139.47', 1, '2026-12-08 20:59:17'),
(85, 'محمد', '::1', 1, '2026-12-08 21:13:34'),
(86, 'محمد', '::1', 1, '2026-12-08 21:28:50'),
(87, 'محمد', '127.0.0.1', 1, '2026-12-08 21:29:27'),
(88, 'محمد', '::1', 1, '2026-12-08 21:44:47'),
(89, 'محمد', '::1', 1, '2026-12-08 22:20:17'),
(90, 'محمد', '::1', 1, '2026-12-08 22:40:21'),
(91, 'محمد', '::1', 1, '2026-12-08 22:56:17'),
(92, 'محمد', '::1', 1, '2026-12-09 00:29:55'),
(93, 'محمد', '::1', 1, '2026-12-10 19:10:33'),
(94, 'محمد', '::1', 1, '2026-12-10 19:19:52'),
(95, 'محمد', '::1', 1, '2026-12-10 20:34:40'),
(96, 'محمد', '100.101.139.47', 1, '2026-12-10 21:36:57'),
(97, 'محمد', '::1', 1, '2026-12-10 21:38:06'),
(98, 'شامخ', '::1', 1, '2026-12-10 21:47:47'),
(99, 'qa.agent.01@example.com', '::1', 1, '2026-12-10 22:20:19'),
(100, 'شامخ', '::1', 1, '2026-12-10 22:41:45'),
(101, 'محمد', '::1', 1, '2026-12-10 23:32:50'),
(102, 'محمد', '::1', 1, '2026-12-10 23:32:50'),
(103, 'شامخ', '::1', 1, '2026-12-11 01:48:30');

-- --------------------------------------------------------

--
-- بنية الجدول `notifications`
--

CREATE TABLE `notifications` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `user_id` bigint(20) UNSIGNED NOT NULL,
  `company_id` bigint(20) UNSIGNED DEFAULT NULL,
  `type` varchar(64) NOT NULL,
  `title_ar` varchar(180) NOT NULL,
  `body_ar` varchar(500) NOT NULL,
  `reference_type` varchar(64) DEFAULT NULL,
  `reference_id` bigint(20) UNSIGNED DEFAULT NULL,
  `read_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `notifications`
--

INSERT INTO `notifications` (`id`, `user_id`, `company_id`, `type`, `title_ar`, `body_ar`, `reference_type`, `reference_id`, `read_at`, `created_at`) VALUES
(1, 5, 2, 'booking_created', 'تم إرسال طلب الحجز', 'تم إنشاء طلب الحجز رقم BK-2026-001171 وهو بانتظار تأكيد الإدارة.', 'booking', 1, NULL, '2026-08-26 22:29:56'),
(2, 1, 2, 'new_booking', 'حجز جديد يحتاج المراجعة', 'وصل طلب حجز جديد رقم BK-2026-001171 ويحتاج إلى المراجعة والتأكيد.', 'booking', 1, '2026-08-26 22:38:46', '2026-08-26 22:29:56'),
(7, 9, 2, 'booking_created', 'تم إرسال طلب الحجز', 'تم إنشاء طلب الحجز رقم BK-2026-860382 وهو بانتظار تأكيد الإدارة.', 'booking', 5, '2026-08-26 22:54:53', '2026-08-26 22:18:09'),
(8, 1, 2, 'new_booking', 'حجز جديد يحتاج المراجعة', 'وصل طلب حجز جديد رقم BK-2026-860382 ويحتاج إلى المراجعة والتأكيد.', 'booking', 5, '2026-08-26 22:33:39', '2026-08-26 22:18:09'),
(9, 9, 2, 'ticket_issued', 'تم إصدار التذاكر', 'تم إصدار تذاكر الحجز رقم BK-2026-860382 وهي جاهزة للعرض.', 'booking', 5, '2026-08-26 22:54:53', '2026-08-26 22:20:53'),
(10, 9, 2, 'booking_confirmed', 'تم تأكيد الحجز', 'تم تأكيد حجزك رقم BK-2026-860382 وإصدار التذاكر.', 'booking', 5, '2026-08-26 22:54:53', '2026-08-26 22:20:53'),
(14, 5, 2, 'booking_expired', 'انتهت مهلة الحجز', 'انتهت مهلة تأكيد الطلب وتم تحرير المقاعد المختارة.', 'booking', 1, NULL, '2026-08-26 23:02:34'),
(15, 11, 2, 'booking_created', 'تم إرسال طلب الحجز', 'تم إنشاء طلب الحجز رقم BK-2026-761472 للعميل محمد محمد حسين الغزالي، والحالة: قيد الانتظار.', 'booking', 31, '2026-08-26 23:12:02', '2026-08-26 23:11:51'),
(16, 1, 2, 'new_booking', 'حجز جديد — محمد محمد حسين الغزالي', 'العميل: محمد محمد حسين الغزالي · رقم الحجز: BK-2026-761472 · الحالة: قيد الانتظار. افتح التفاصيل للمراجعة والتأكيد.', 'booking', 31, '2026-08-27 01:08:44', '2026-08-26 23:11:51'),
(17, 11, 2, 'ticket_issued', 'تم إصدار التذاكر', 'تم إصدار تذاكر الحجز رقم BK-2026-761472 وهي جاهزة للعرض.', 'booking', 31, '2026-08-26 23:12:56', '2026-08-26 23:12:33'),
(18, 11, 2, 'booking_confirmed', 'تم تأكيد الحجز', 'تم تأكيد حجزك رقم BK-2026-761472 وإصدار التذاكر.', 'booking', 31, '2026-08-26 23:12:56', '2026-08-26 23:12:33'),
(19, 12, 1, 'wallet_top_up', 'تمت إضافة رصيد إلى الحساب', 'تمت إضافة رصيد إلى محفظتك. السبب: تحويل', 'agent_wallet', 4, NULL, '2026-08-27 00:40:40'),
(20, 12, 1, 'wallet_top_up', 'تمت إضافة رصيد إلى الحساب', 'تمت إضافة رصيد إلى محفظتك. السبب: تحويل', 'agent_wallet', 4, NULL, '2026-08-27 00:40:41'),
(21, 1, 1, 'booking_created', 'تم إرسال طلب الحجز', 'تم إنشاء طلب الحجز رقم BK-2026-754122 للعميل عميل غير مسمى، والحالة: قيد الانتظار.', 'booking', 35, '2026-08-27 15:52:15', '2026-08-27 01:14:39'),
(22, 1, 1, 'booking_created', 'تم إرسال طلب الحجز', 'تم إنشاء طلب الحجز رقم BK-2026-257818 للعميل عميل غير مسمى، والحالة: قيد الانتظار.', 'booking', 36, '2026-08-27 15:52:15', '2026-08-27 01:14:39'),
(23, 1, 1, 'booking_created', 'تم إرسال طلب الحجز', 'تم إنشاء طلب الحجز رقم BK-2026-112062 للعميل عميل غير مسمى، والحالة: قيد الانتظار.', 'booking', 38, '2026-08-27 15:52:15', '2026-08-27 01:15:23'),
(24, 1, 1, 'booking_created', 'تم إرسال طلب الحجز', 'تم إنشاء طلب الحجز رقم BK-2026-091397 للعميل عميل غير مسمى، والحالة: قيد الانتظار.', 'booking', 39, '2026-08-27 15:52:15', '2026-08-27 01:15:23'),
(25, 12, 1, 'booking_created', 'تم إرسال طلب الحجز', 'تم إنشاء طلب الحجز رقم BK-2026-677629 للعميل عميل غير مسمى، والحالة: قيد الانتظار.', 'booking', 40, NULL, '2026-08-27 01:15:23'),
(26, 1, 1, 'new_booking', 'حجز جديد — عميل غير مسمى', 'العميل: عميل غير مسمى · رقم الحجز: BK-2026-677629 · الحالة: قيد الانتظار. افتح التفاصيل للمراجعة والتأكيد.', 'booking', 40, '2026-08-27 01:17:24', '2026-08-27 01:15:23'),
(27, 12, 1, 'wallet_updated', 'تم تحديث الحساب المالي', 'تم خصم قيمة الحجز رقم BK-2026-677629 من حسابك.', 'booking', 40, NULL, '2026-08-27 01:15:23'),
(28, 12, 1, 'payment_received', 'تم تأكيد استلام الدفع', 'تم تأكيد استلام دفعة الحجز رقم BK-2026-677629.', 'booking', 40, NULL, '2026-08-27 01:15:23'),
(29, 12, 1, 'ticket_issued', 'تم إصدار التذاكر', 'تم إصدار تذاكر الحجز رقم BK-2026-677629 وهي جاهزة للعرض.', 'booking', 40, NULL, '2026-08-27 01:15:23'),
(30, 12, 1, 'booking_confirmed', 'تم تأكيد الحجز', 'تم تأكيد حجزك رقم BK-2026-677629 وإصدار التذاكر.', 'booking', 40, NULL, '2026-08-27 01:15:23'),
(61, 1, 2, 'booking_created', 'تم إرسال طلب الحجز', 'تم إنشاء طلب الحجز رقم BK-2026-348089 للعميل عميل غير مسمى، والحالة: قيد الانتظار.', 'booking', 56, '2026-08-27 15:52:15', '2026-08-27 02:25:50'),
(62, 1, 2, 'booking_created', 'تم إرسال طلب الحجز', 'تم إنشاء طلب الحجز رقم BK-2026-457848 للعميل عميل غير مسمى، والحالة: قيد الانتظار.', 'booking', 57, '2026-08-27 15:52:15', '2026-08-27 02:28:39'),
(63, 9, 2, 'trip_status_changed', 'تغيرت حالة الرحلة', 'تم تحديث حالة رحلتك إلى: منتهية.', 'booking', 5, NULL, '2026-08-27 15:00:42'),
(64, 11, 2, 'trip_status_changed', 'تغيرت حالة الرحلة', 'تم تحديث حالة رحلتك إلى: منتهية.', 'booking', 31, NULL, '2026-08-27 15:00:42'),
(65, 1, 2, 'booking_created', 'تم إرسال طلب الحجز', 'تم إنشاء طلب الحجز رقم BK-2026-147267 للعميل عميل غير مسمى، والحالة: قيد الانتظار.', 'booking', 61, '2026-08-27 15:52:14', '2026-08-27 15:04:43'),
(66, 1, NULL, 'new_customer', 'عميل جديد', 'تم إنشاء حساب العميل سارة اختبار ويحتاج إلى المتابعة من إدارة العملاء.', 'customer', 13, '2026-08-27 18:31:42', '2026-08-27 18:28:21'),
(67, 13, 2, 'booking_created', 'تم إرسال طلب الحجز', 'تم إنشاء طلب الحجز رقم BK-2026-321289 للعميل سارة اختبار، والحالة: قيد الانتظار.', 'booking', 62, '2026-08-27 18:33:45', '2026-08-27 18:32:29'),
(68, 1, 2, 'new_booking', 'حجز جديد — سارة اختبار', 'العميل: سارة اختبار · رقم الحجز: BK-2026-321289 · الحالة: قيد الانتظار. افتح التفاصيل للمراجعة والتأكيد.', 'booking', 62, '2026-08-31 17:54:42', '2026-08-27 18:32:29'),
(69, 13, 2, 'booking_expired', 'انتهت مهلة الحجز', 'انتهت مهلة تأكيد الطلب وتم تحرير المقاعد المختارة.', 'booking', 62, NULL, '2026-08-29 19:05:15'),
(70, 1, 2, 'booking_created', 'تم إرسال طلب الحجز', 'تم إنشاء طلب الحجز رقم BK-2026-062371 للعميل عميل غير مسمى، والحالة: قيد الانتظار.', 'booking', 63, '2026-09-06 07:46:23', '2026-09-05 05:31:40'),
(71, 1, NULL, 'new_customer', 'عميل جديد', 'تم إنشاء حساب العميل صلاح محمد ويحتاج إلى المتابعة من إدارة العملاء.', 'customer', 14, '2026-09-06 07:44:39', '2026-09-06 07:42:34'),
(72, 14, 4, 'booking_created', 'تم إرسال طلب الحجز', 'تم إنشاء طلب الحجز رقم BK-2026-984916 للعميل صلاح محمد، والحالة: قيد الانتظار.', 'booking', 64, '2026-09-06 16:01:41', '2026-09-06 07:44:17'),
(73, 1, 4, 'new_booking', 'حجز جديد — صلاح محمد', 'العميل: صلاح محمد · رقم الحجز: BK-2026-984916 · الحالة: قيد الانتظار. افتح التفاصيل للمراجعة والتأكيد.', 'booking', 64, '2026-09-06 07:44:37', '2026-09-06 07:44:17'),
(74, 14, 4, 'ticket_issued', 'تم إصدار التذاكر', 'تم إصدار تذاكر الحجز رقم BK-2026-984916 وهي جاهزة للعرض.', 'booking', 64, '2026-09-06 16:01:41', '2026-09-06 07:45:30'),
(75, 14, 4, 'booking_confirmed', 'تم تأكيد الحجز', 'تم تأكيد حجزك رقم BK-2026-984916 وإصدار التذاكر.', 'booking', 64, '2026-09-06 16:01:41', '2026-09-06 07:45:30'),
(76, 1, NULL, 'new_customer', 'عميل جديد', 'تم إنشاء حساب العميل العاصفة الرقمية ويحتاج إلى المتابعة من إدارة العملاء.', 'customer', 22, '2026-12-04 19:05:58', '2026-12-04 19:02:38'),
(77, 1, 2, 'booking_created', 'تم إرسال طلب الحجز', 'تم إنشاء طلب الحجز رقم BK-2026-518694 للعميل عميل غير مسمى، والحالة: قيد الانتظار.', 'booking', 65, NULL, '2026-12-07 01:00:28'),
(80, 1, 2, 'booking_created', 'تم إرسال طلب الحجز', 'تم إنشاء طلب الحجز رقم BK-2026-854928 للعميل عميل غير مسمى، والحالة: قيد الانتظار.', 'booking', 66, NULL, '2026-12-07 01:46:14'),
(83, 1, NULL, 'new_customer', 'عميل جديد', 'تم إنشاء حساب العميل عنوني معبر ويحتاج إلى المتابعة من إدارة العملاء.', 'customer', 23, '2026-12-08 18:49:09', '2026-12-08 18:41:55'),
(84, 1, NULL, 'new_customer', 'عميل جديد', 'تم إنشاء حساب العميل حساب اختبار ww770105 ويحتاج إلى المتابعة من إدارة العملاء.', 'customer', 24, '2026-12-08 19:09:22', '2026-12-08 18:49:13'),
(85, 1, NULL, 'new_customer', 'عميل جديد', 'تم إنشاء حساب العميل العاصفة الرقمية ويحتاج إلى المتابعة من إدارة العملاء.', 'customer', 27, '2026-12-10 23:32:55', '2026-12-10 23:04:10'),
(86, 27, 2, 'booking_created', 'تم إرسال طلب الحجز', 'تم إنشاء طلب الحجز رقم BK-2026-470357 للعميل العاصفة الرقمية، والحالة: قيد الانتظار.', 'booking', 67, NULL, '2026-12-10 23:04:54'),
(87, 26, 2, 'new_booking', 'حجز جديد — العاصفة الرقمية', 'العميل: العاصفة الرقمية · رقم الحجز: BK-2026-470357 · الحالة: قيد الانتظار. افتح التفاصيل للمراجعة والتأكيد.', 'booking', 67, '2026-12-11 00:43:53', '2026-12-10 23:04:54'),
(89, 1, 2, 'new_booking', 'حجز جديد — العاصفة الرقمية', 'العميل: العاصفة الرقمية · رقم الحجز: BK-2026-470357 · الحالة: قيد الانتظار. افتح التفاصيل للمراجعة والتأكيد.', 'booking', 67, '2026-12-10 23:06:20', '2026-12-10 23:04:54'),
(90, 27, 2, 'booking_expired', 'انتهت مهلة الحجز', 'انتهت مهلة تأكيد الطلب وتم تحرير المقاعد المختارة.', 'booking', 67, NULL, '2026-12-10 23:38:06');

-- --------------------------------------------------------

--
-- بنية الجدول `otp_challenges`
--

CREATE TABLE `otp_challenges` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `challenge_id` char(64) NOT NULL,
  `user_id` bigint(20) UNSIGNED DEFAULT NULL,
  `purpose` enum('registration','login','phone_change','email_change','password_reset','test') NOT NULL,
  `channel` enum('whatsapp','sms','email') NOT NULL,
  `destination` varchar(190) NOT NULL,
  `destination_hash` char(64) NOT NULL,
  `code_hash` char(64) NOT NULL,
  `status` enum('sent','verified','expired','failed','locked') NOT NULL DEFAULT 'sent',
  `attempts` tinyint(3) UNSIGNED NOT NULL DEFAULT 0,
  `send_count` smallint(5) UNSIGNED NOT NULL DEFAULT 1,
  `ip_address` varchar(45) DEFAULT NULL,
  `user_agent` varchar(500) DEFAULT NULL,
  `last_sent_at` datetime NOT NULL DEFAULT current_timestamp(),
  `expires_at` datetime NOT NULL,
  `used_at` datetime DEFAULT NULL,
  `verified_at` datetime DEFAULT NULL,
  `failure_reason` varchar(190) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `otp_challenges`
--

INSERT INTO `otp_challenges` (`id`, `challenge_id`, `user_id`, `purpose`, `channel`, `destination`, `destination_hash`, `code_hash`, `status`, `attempts`, `send_count`, `ip_address`, `user_agent`, `last_sent_at`, `expires_at`, `used_at`, `verified_at`, `failure_reason`, `created_at`) VALUES
(2, 'f974bca03df875c85f9e1bd6a345260ec929a429f5c4dc9fab94fe1423fdc1a8', NULL, 'test', 'email', 'alghazaliye@gmail.com', '276bbf34deb1ff61acf08380a88263eb2f8f92f4f418649f54f8a6b64dcc0726', 'd822c9089191f7e716a9eccec6aa36fcc7a2f2f2fc71970580ec88f9edd9449b', 'failed', 0, 1, NULL, NULL, '2026-12-08 04:22:45', '2026-12-08 04:27:39', NULL, NULL, 'استجاب خادم البريد برفض العملية (535).', '2026-12-08 04:22:45'),
(3, '0e0321144d15f903b0147722af8af2e1649db5cb1ff0dc30ba4f3bda78c1e53a', 1, 'test', 'email', 'alghazaliye@gmail.com', '276bbf34deb1ff61acf08380a88263eb2f8f92f4f418649f54f8a6b64dcc0726', '49e69335039fd43825a4bd2f4f6d385d5263352eb24531d0e4cd82320d7f1bea', 'verified', 1, 1, NULL, NULL, '2026-12-08 04:23:18', '2026-12-08 04:28:08', '2026-12-08 04:23:18', '2026-12-08 04:23:18', NULL, '2026-12-08 04:23:18'),
(4, '4cf49bf066122f051b453b0d58568704adb0673084ebbc85fb25cb00c2df8572', 1, 'test', 'email', 'alghazaliye@gmail.com', '276bbf34deb1ff61acf08380a88263eb2f8f92f4f418649f54f8a6b64dcc0726', '49e69335039fd43825a4bd2f4f6d385d5263352eb24531d0e4cd82320d7f1bea', 'sent', 1, 1, NULL, NULL, '2026-12-08 04:23:35', '2026-12-08 04:28:28', NULL, NULL, NULL, '2026-12-08 04:23:35'),
(5, 'dd7db431e2a2a727221713a5645a56cf813fc1a8753730d5c3702db58215a481', 1, 'test', 'email', 'alghazaliye@gmail.com', '276bbf34deb1ff61acf08380a88263eb2f8f92f4f418649f54f8a6b64dcc0726', '49e69335039fd43825a4bd2f4f6d385d5263352eb24531d0e4cd82320d7f1bea', 'expired', 0, 1, NULL, NULL, '2026-12-08 04:23:43', '2026-12-08 04:22:43', NULL, NULL, 'expired', '2026-12-08 04:23:43'),
(11, '42befb58a852fb3f9ca1c60b6ec8b16ececdb9967478cdc6a27d31a1463a2700', 1, 'test', 'email', 'ww770105ww@gmail.com', '4323796ce8bea675553ca55843a574eb35c75f3c15d9c3c0d9934a6022c28f58', '01d417702872aa34a21bb0bbbbc54c3b0bf1ad3c940f00c2a78afe625927efbd', 'sent', 0, 1, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-08 04:44:12', '2026-12-08 04:49:03', NULL, NULL, NULL, '2026-12-08 04:44:12'),
(12, 'ac29510b96cd3e57e612dd89019133f173dbad5a4b3f3b6b0252b3617f67c6e2', NULL, 'login', 'email', 'mohammad@rihla.local', '3419a1d86e7ad1197283d2b5c7359ae252d90648417cebdb7c286047b13688ab', 'dd9dbbe9e21547e9fcf7ef679bfab497edb1747436a92a465f93cc1fc719e4a4', 'failed', 0, 1, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-08 05:29:32', '2026-12-08 05:34:32', NULL, NULL, 'تعذر الاتصال بخادم البريد.', '2026-12-08 05:29:32'),
(13, '5c8d9bda192bf67c29641147c4f17509c06b581485cba72a98ea91c1d66b1602', NULL, 'login', 'email', 'mohammad@rihla.local', '3419a1d86e7ad1197283d2b5c7359ae252d90648417cebdb7c286047b13688ab', '13652a6235b690d826949381ae70df3688733eb2e83d6fea774b0022102436bc', 'failed', 0, 1, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-08 05:29:34', '2026-12-08 05:34:34', NULL, NULL, 'تعذر الاتصال بخادم البريد.', '2026-12-08 05:29:34'),
(14, '515ed78d87be25195ae94bfcd3c7ad5da4aac3284ca6048ebbdc88c31baf8a01', 1, 'login', 'email', 'mohammad@rihla.local', '3419a1d86e7ad1197283d2b5c7359ae252d90648417cebdb7c286047b13688ab', 'd13156e60f3640acf405b1e9dd3bdfda7af82561564047a335efebc5f8f7f726', 'verified', 1, 1, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-08 17:10:43', '2026-12-08 17:15:38', '2026-12-08 17:11:40', '2026-12-08 17:11:40', NULL, '2026-12-08 17:10:43'),
(15, '5878fee7b867eabb1050bbcc48eaa9269a7e6347746221c56f880cf02f1e35a2', 1, 'login', 'email', 'mohammad@rihla.local', '3419a1d86e7ad1197283d2b5c7359ae252d90648417cebdb7c286047b13688ab', 'b1e40c7c0aef32b019b74ae2fea9a4fa7cbc314aa06a49eaeb6f303567469659', 'sent', 0, 1, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-08 17:22:00', '2026-12-08 17:26:54', NULL, NULL, NULL, '2026-12-08 17:22:00'),
(16, '99acdade950ec71d4397ae1f39f676ed4c48eb0c8b9f3d2c165b4b08cf0bf3b9', 1, 'login', 'email', 'mohammad@rihla.local', '3419a1d86e7ad1197283d2b5c7359ae252d90648417cebdb7c286047b13688ab', 'a380dc5d956cef3b04fe0066af92ec99e5c29600ec4af42127c69ac5fb84e45d', 'sent', 0, 1, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-08 17:22:22', '2026-12-08 17:27:16', NULL, NULL, NULL, '2026-12-08 17:22:22'),
(17, '0a4f828241738f8a1fcb5e5063848d8f82eab3a5a3947daa127f3565f2362ccf', 1, 'login', 'email', 'mohammad@rihla.local', '3419a1d86e7ad1197283d2b5c7359ae252d90648417cebdb7c286047b13688ab', '4356f0b4e06c9fb5e4b729ceb97df7bfe3e3c65a564f06e85faebc11583f5e61', 'sent', 2, 1, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-08 17:28:45', '2026-12-08 17:33:40', NULL, NULL, NULL, '2026-12-08 17:28:45'),
(18, '2b8d1e78a3ca27e869b965a64f75bb1d7a494b8e5b7a0e85050608ba590b31ef', 1, 'login', 'email', 'mohammad@rihla.local', '3419a1d86e7ad1197283d2b5c7359ae252d90648417cebdb7c286047b13688ab', 'b842a927852991afec61b295123c9a3642f56172f687e47825d3c42df14e11c2', 'sent', 0, 1, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-08 17:29:03', '2026-12-08 17:33:57', NULL, NULL, NULL, '2026-12-08 17:29:03'),
(19, 'ea46d1fea21c7a6a67c19febe522112e8befdd73e17751a5770e329c6f41c419', NULL, 'password_reset', 'email', 'mahumad7733@gmail.com', 'f75274508557ca99eaa62fa42e40b08921225f3955bdd306298c4a66fe4f2bb3', 'da2396a9f85f226983f2c848c66200d372512983c98771a35ad681cb9322e39b', 'sent', 0, 1, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-08 18:05:11', '2026-12-08 18:09:44', NULL, NULL, NULL, '2026-12-08 18:05:11'),
(20, '7b7cc7a8dc126c0e75fedb879892f5777aed01c9a009938f6a4fe1aee54e8650', 1, 'login', 'email', 'mohammad@rihla.local', '3419a1d86e7ad1197283d2b5c7359ae252d90648417cebdb7c286047b13688ab', '3794c4f94133f2c842bcc3e84b074ef2eed63b7c048043280a8126557e891152', 'verified', 1, 1, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-08 18:22:28', '2026-12-08 18:27:22', '2026-12-08 18:24:17', '2026-12-08 18:24:17', NULL, '2026-12-08 18:22:28'),
(21, '79d3eb8f90c42e6d3c916df508548a6b50ab39e22dce7beec5c9fcb544abaf35', NULL, 'registration', 'email', 'ww770105ww@gmail.com', '4323796ce8bea675553ca55843a574eb35c75f3c15d9c3c0d9934a6022c28f58', 'da1f84c722e5eb082a29669e1d20e9c6a02dda5c2a4a239fbe790324627f0dbe', 'sent', 0, 1, NULL, NULL, '2026-12-08 18:24:35', '2026-12-08 18:29:31', NULL, NULL, NULL, '2026-12-08 18:24:35'),
(22, 'dabc01bb3ba895f169bd6256ca975734ed235ca0a23371f20caeeb0f07e0ef48', 1, 'login', 'email', 'mohammad@rihla.local', '3419a1d86e7ad1197283d2b5c7359ae252d90648417cebdb7c286047b13688ab', '8094cc8306221d592b51d0271854511c08de823cc45bda0a349d77a3ce0c6fd6', 'verified', 1, 2, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-08 18:38:49', '2026-12-08 18:43:49', '2026-12-08 18:39:18', '2026-12-08 18:39:18', NULL, '2026-12-08 18:36:15'),
(23, 'c21cdc447b3a4a0c8de7aa38b40df95729b07c6f68c3afc9dadf79c5198581e7', 1, 'login', 'email', 'mohammad@rihla.local', '3419a1d86e7ad1197283d2b5c7359ae252d90648417cebdb7c286047b13688ab', 'ac4252392ad1d34e1acbdfb740523669163c4c6cf4140c8c763fd718a82b9b47', 'sent', 0, 1, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-08 18:36:21', '2026-12-08 18:41:17', NULL, NULL, NULL, '2026-12-08 18:36:21'),
(24, '0a3dd8816a54fa8574eb157d00d84206dee8ca00c40929fd225f55b9073e9410', 28, 'login', 'email', 'ww770105ww@gmail.com', '4323796ce8bea675553ca55843a574eb35c75f3c15d9c3c0d9934a6022c28f58', 'fc85e596aef6a2747031a40dada77bf847b74129e9ab21730af6ba41621997e0', 'verified', 1, 1, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-11 00:09:44', '2026-12-11 00:14:33', '2026-12-11 00:10:14', '2026-12-11 00:10:14', NULL, '2026-12-11 00:09:44'),
(25, 'ef046aa1a2ad7f9cb197e696ba77fcd348bdeac0b4e6130c3004c4ec445a7d42', 28, 'login', 'email', 'ww770105ww@gmail.com', '4323796ce8bea675553ca55843a574eb35c75f3c15d9c3c0d9934a6022c28f58', 'fb92811d6edfb910382b19c96a5ed96cbaa2de5c24ae8a55a83c2fe7165f0d32', 'sent', 0, 1, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-11 00:09:57', '2026-12-11 00:14:45', NULL, NULL, NULL, '2026-12-11 00:09:57'),
(26, '0c11d9ee7670b6a8c055100a9d7c29f4b11b082a7b04cfc8abd4c8ed473ccafa', 26, 'login', 'email', 'qa.agent.01@example.com', '8f750a02bb9c57108ae7dff61bb49ca736acdcab7f40744aba559f5d78e7b784', 'd1d14b5a3383a9365cbbb3228c68843b858c1560048ddc74926124dc5dc2c13c', 'verified', 1, 1, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-11 00:43:17', '2026-12-11 00:48:09', '2026-12-11 00:43:45', '2026-12-11 00:43:45', NULL, '2026-12-11 00:43:17'),
(27, 'ea05750c05b3df9b5f952fe6219a9a9b6ff9d5164fe3a0a7197e4b7c94a2d461', 28, 'login', 'email', 'ww770105ww@gmail.com', '4323796ce8bea675553ca55843a574eb35c75f3c15d9c3c0d9934a6022c28f58', 'a131ddf57f69634735ea929cb437f7aff2a4f10b0cf959c436f170cf60739152', 'verified', 1, 2, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-11 01:25:53', '2026-12-11 01:30:53', '2026-12-11 01:26:10', '2026-12-11 01:26:10', NULL, '2026-12-11 01:23:56'),
(28, '025b4ed05be80416ff63f83a65573b020127e408ce83c6b46ac2bad1ab248013', 28, 'login', 'email', 'ww770105ww@gmail.com', '4323796ce8bea675553ca55843a574eb35c75f3c15d9c3c0d9934a6022c28f58', '945928de27152fef780a90af9b7b98cc8c915d9ec14258b6f390a20f90e17414', 'sent', 0, 1, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-11 01:24:08', '2026-12-11 01:28:56', NULL, NULL, NULL, '2026-12-11 01:24:08'),
(29, '5f70b69dd98edcd890aee2ea434df80daa9f597c67c5839f98cfad03d9eac539', 26, 'login', 'email', 'qa.agent.01@example.com', '8f750a02bb9c57108ae7dff61bb49ca736acdcab7f40744aba559f5d78e7b784', '952326c54c0dff41be90f1c2980c03b28cb4727d50033d60946df9bfc229daa2', 'verified', 1, 1, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-11 01:33:12', '2026-12-11 01:37:59', '2026-12-11 01:33:44', '2026-12-11 01:33:44', NULL, '2026-12-11 01:33:12'),
(30, '20274db3edda6903dc6f3195ce6913cb2ccf79d0a0667616083053001f358e09', 28, 'login', 'email', 'ww770105ww@gmail.com', '4323796ce8bea675553ca55843a574eb35c75f3c15d9c3c0d9934a6022c28f58', 'ae8ec9e406b59772faf0f04faa03ea8e73265b631324bfa3b1b0db9777dbc5a2', 'sent', 0, 1, '::1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', '2026-12-11 01:47:43', '2026-12-11 01:52:34', NULL, NULL, NULL, '2026-12-11 01:47:43');

-- --------------------------------------------------------

--
-- بنية الجدول `otp_providers`
--

CREATE TABLE `otp_providers` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `provider_type` enum('email','sms','whatsapp') NOT NULL,
  `name` varchar(160) NOT NULL,
  `is_enabled` tinyint(1) NOT NULL DEFAULT 0,
  `is_default` tinyint(1) NOT NULL DEFAULT 0,
  `sort_order` smallint(5) UNSIGNED NOT NULL DEFAULT 0,
  `connection_timeout` tinyint(3) UNSIGNED NOT NULL DEFAULT 15,
  `http_method` varchar(10) NOT NULL DEFAULT 'POST',
  `auth_type` varchar(40) DEFAULT NULL,
  `api_scheme` varchar(40) DEFAULT NULL,
  `api_url` varchar(500) DEFAULT NULL,
  `smtp_host` varchar(255) DEFAULT NULL,
  `smtp_port` smallint(5) UNSIGNED NOT NULL DEFAULT 587,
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
  `updated_by_user_id` bigint(20) UNSIGNED DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `otp_providers`
--

INSERT INTO `otp_providers` (`id`, `provider_type`, `name`, `is_enabled`, `is_default`, `sort_order`, `connection_timeout`, `http_method`, `auth_type`, `api_scheme`, `api_url`, `smtp_host`, `smtp_port`, `smtp_username`, `smtp_password`, `from_email`, `from_name`, `smtp_encryption`, `sms_provider`, `sender_id`, `api_key`, `api_secret`, `whatsapp_phone_number_id`, `whatsapp_business_account_id`, `access_token`, `app_secret`, `template_name`, `language_code`, `countries_json`, `updated_by_user_id`, `created_at`, `updated_at`) VALUES
(7, 'email', 'الغزالي Gmail SMTP', 1, 1, 0, 15, 'POST', NULL, NULL, NULL, 'smtp.gmail.com', 587, 'alghazaliye@gmail.com', 'v1:VohlIG04Bmf/zO7DJd51MPqbRzJu2BcEjFwebS4FKFNd6C0JhvOcjPI6K9M=', 'alghazaliye@gmail.com', 'الغزالي للسفريات والسياحة', 'tls', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, '[]', 1, '2026-12-08 04:20:41', '2026-12-08 04:20:41');

-- --------------------------------------------------------

--
-- بنية الجدول `otp_provider_settings`
--

CREATE TABLE `otp_provider_settings` (
  `id` tinyint(3) UNSIGNED NOT NULL,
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
  `smtp_port` smallint(5) UNSIGNED NOT NULL DEFAULT 587,
  `smtp_username` varchar(255) DEFAULT NULL,
  `smtp_password` text DEFAULT NULL,
  `smtp_encryption` enum('none','tls','ssl') NOT NULL DEFAULT 'tls',
  `from_email` varchar(190) DEFAULT NULL,
  `from_name` varchar(180) DEFAULT NULL,
  `updated_by_user_id` bigint(20) UNSIGNED DEFAULT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `otp_provider_settings`
--

INSERT INTO `otp_provider_settings` (`id`, `whatsapp_provider`, `whatsapp_api_url`, `whatsapp_api_token`, `whatsapp_phone_number_id`, `whatsapp_template_name`, `whatsapp_language`, `sms_provider`, `sms_api_url`, `sms_api_key`, `sms_sender_id`, `smtp_host`, `smtp_port`, `smtp_username`, `smtp_password`, `smtp_encryption`, `from_email`, `from_name`, `updated_by_user_id`, `updated_at`) VALUES
(1, NULL, NULL, NULL, NULL, NULL, 'ar', NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, 'tls', NULL, NULL, 1, '2026-12-08 18:40:24');

-- --------------------------------------------------------

--
-- بنية الجدول `otp_registration_payloads`
--

CREATE TABLE `otp_registration_payloads` (
  `challenge_id` char(64) NOT NULL,
  `full_name` varchar(180) NOT NULL,
  `email` varchar(190) NOT NULL,
  `phone` varchar(32) NOT NULL,
  `password_hash` varchar(255) NOT NULL,
  `country_id` bigint(20) UNSIGNED NOT NULL,
  `city_id` bigint(20) UNSIGNED DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `otp_registration_payloads`
--

INSERT INTO `otp_registration_payloads` (`challenge_id`, `full_name`, `email`, `phone`, `password_hash`, `country_id`, `city_id`, `created_at`) VALUES
('79d3eb8f90c42e6d3c916df508548a6b50ab39e22dce7beec5c9fcb544abaf35', 'حساب تجريبي ww770105', 'ww770105ww@gmail.com', '+967770105106', '$2y$10$uFXqTPyJiVG3akcLldIIZ.9DEwKzgEDT62W4mSpWZAND1ZV3F/zPK', 1, 1, '2026-12-08 18:24:35');

-- --------------------------------------------------------

--
-- بنية الجدول `otp_settings`
--

CREATE TABLE `otp_settings` (
  `id` tinyint(3) UNSIGNED NOT NULL,
  `enabled` tinyint(1) NOT NULL DEFAULT 0,
  `code_length` tinyint(3) UNSIGNED NOT NULL DEFAULT 6,
  `ttl_minutes` smallint(5) UNSIGNED NOT NULL DEFAULT 5,
  `resend_after_seconds` smallint(5) UNSIGNED NOT NULL DEFAULT 60,
  `max_attempts` tinyint(3) UNSIGNED NOT NULL DEFAULT 5,
  `max_sends_per_hour` tinyint(3) UNSIGNED NOT NULL DEFAULT 5,
  `max_sends_per_day` smallint(5) UNSIGNED NOT NULL DEFAULT 20,
  `whatsapp_enabled` tinyint(1) NOT NULL DEFAULT 0,
  `sms_enabled` tinyint(1) NOT NULL DEFAULT 0,
  `email_enabled` tinyint(1) NOT NULL DEFAULT 1,
  `updated_by_user_id` bigint(20) UNSIGNED DEFAULT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `lockout_minutes` smallint(5) UNSIGNED NOT NULL DEFAULT 15,
  `default_channel` varchar(20) NOT NULL DEFAULT ''
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `otp_settings`
--

INSERT INTO `otp_settings` (`id`, `enabled`, `code_length`, `ttl_minutes`, `resend_after_seconds`, `max_attempts`, `max_sends_per_hour`, `max_sends_per_day`, `whatsapp_enabled`, `sms_enabled`, `email_enabled`, `updated_by_user_id`, `updated_at`, `lockout_minutes`, `default_channel`) VALUES
(1, 0, 6, 5, 60, 5, 5, 20, 0, 0, 1, 1, '2026-12-11 01:48:20', 15, '');

-- --------------------------------------------------------

--
-- بنية الجدول `passengers`
--

CREATE TABLE `passengers` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `customer_id` bigint(20) UNSIGNED DEFAULT NULL,
  `full_name_ar` varchar(220) NOT NULL,
  `gender` enum('male','female') DEFAULT NULL,
  `phone_country_code` varchar(10) NOT NULL,
  `phone` varchar(32) NOT NULL,
  `passport_number` varchar(64) NOT NULL,
  `birth_date` date NOT NULL,
  `birth_place` varchar(180) NOT NULL,
  `passport_issue_date` date NOT NULL,
  `passport_issue_place` varchar(180) NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `passengers`
--

INSERT INTO `passengers` (`id`, `customer_id`, `full_name_ar`, `gender`, `phone_country_code`, `phone`, `passport_number`, `birth_date`, `birth_place`, `passport_issue_date`, `passport_issue_place`, `created_at`, `updated_at`) VALUES
(1, 4, 'عميل اختبار دورة كاملة محدث', NULL, '+967', '7782018192', 'E2E2018192', '1990-01-01', 'صنعاء', '2020-01-01', 'صنعاء', '2026-08-26 22:29:56', '2026-08-26 22:29:56'),
(4, 6, 'اصيله محمد حسين الغزالي', 'female', '+967', '737987541', '92567360', '2026-08-27', 'معبر', '2026-08-27', 'عدن', '2026-08-26 22:18:09', '2026-08-26 22:18:09'),
(5, 8, 'صلاح', 'female', '+967', '770105284', '7382727', '2026-08-27', 'ذمار', '2026-08-27', 'عدن', '2026-08-26 23:11:51', '2026-08-26 23:11:51'),
(6, NULL, 'مسافر اختبار الدفع 1', 'male', '+967', '700000001', 'TESTPAY2608270414391', '1990-01-01', 'صنعاء', '2020-01-01', 'صنعاء', '2026-08-27 01:14:39', '2026-08-27 01:14:39'),
(7, NULL, 'مسافر اختبار الدفع 3', 'male', '+967', '700000003', 'TESTPAY2608270414393', '1990-01-01', 'صنعاء', '2020-01-01', 'صنعاء', '2026-08-27 01:14:39', '2026-08-27 01:14:39'),
(8, NULL, 'مسافر اختبار الدفع 1', 'male', '+967', '700000001', 'TESTPAY2608270415231', '1990-01-01', 'صنعاء', '2020-01-01', 'صنعاء', '2026-08-27 01:15:23', '2026-08-27 01:15:23'),
(9, NULL, 'مسافر اختبار الدفع 3', 'male', '+967', '700000003', 'TESTPAY2608270415233', '1990-01-01', 'صنعاء', '2020-01-01', 'صنعاء', '2026-08-27 01:15:23', '2026-08-27 01:15:23'),
(10, NULL, 'مسافر اختبار الدفع 5', 'male', '+967', '700000005', 'TESTPAY2608270415235', '1990-01-01', 'صنعاء', '2020-01-01', 'صنعاء', '2026-08-27 01:15:23', '2026-08-27 01:15:23'),
(11, NULL, 'مسافر اختبار الدفع 1', 'male', '+967', '700000001', 'TESTPAY2608270415591', '1990-01-01', 'صنعاء', '2020-01-01', 'صنعاء', '2026-08-27 01:15:59', '2026-08-27 01:15:59'),
(12, NULL, 'مسافر اختبار الدفع 3', 'male', '+967', '700000003', 'TESTPAY2608270415593', '1990-01-01', 'صنعاء', '2020-01-01', 'صنعاء', '2026-08-27 01:15:59', '2026-08-27 01:15:59'),
(13, NULL, 'مسافر اختبار الدفع 5', 'male', '+967', '700000005', 'TESTPAY2608270415595', '1990-01-01', 'صنعاء', '2020-01-01', 'صنعاء', '2026-08-27 01:15:59', '2026-08-27 01:15:59'),
(24, NULL, 'حجز تجريي', 'female', '+967', '738155861', '38052945', '2026-08-28', 'معبر', '2026-08-28', 'عدن', '2026-08-27 15:04:43', '2026-08-27 15:04:43'),
(25, 9, 'سارة اختبار', 'female', '+967', '777000002', 'YTTEST20260002', '1990-01-01', 'صنعاء', '2020-01-01', 'صنعاء', '2026-08-27 18:32:29', '2026-08-27 18:32:29'),
(26, NULL, 'مكتب دروب اليمن', 'male', '+967', '765578678786', '58685687456', '2026-09-05', 'افتافت', '2026-09-05', 'غعه', '2026-09-05 05:31:40', '2026-09-05 05:31:40'),
(27, 10, 'نسخيتيهينيتثعستؤعيةي نيتيني', 'male', '+967', '73845454546', '38052945', '2026-09-06', 'معبر', '2026-09-06', 'عدن', '2026-09-06 07:44:17', '2026-09-06 07:44:17'),
(28, NULL, 'mohmed m alkzale', 'female', '+967', '770105284', '5342', '2026-12-07', 'ذمار', '2026-12-07', 'عدن', '2026-12-07 01:00:28', '2026-12-07 01:00:28'),
(29, NULL, 'الغزالي محمدمحمدحسين', 'male', '+967', '770105284', '5342', '2026-12-07', 'ذمار', '2026-12-07', 'عدن', '2026-12-07 01:46:14', '2026-12-07 01:46:14'),
(30, 16, 'العاصفة الرقمية', 'male', '+967', '6858', '7585', '2026-12-10', 'ةياس', '2026-12-10', 'عدن', '2026-12-10 23:04:54', '2026-12-10 23:04:54');

-- --------------------------------------------------------

--
-- بنية الجدول `payments`
--

CREATE TABLE `payments` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `booking_id` bigint(20) UNSIGNED NOT NULL,
  `currency_id` bigint(20) UNSIGNED NOT NULL,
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
  `bank_id` bigint(20) UNSIGNED DEFAULT NULL,
  `status` enum('pending','completed','failed','refunded') NOT NULL DEFAULT 'pending',
  `internal_state` varchar(32) NOT NULL DEFAULT 'pending',
  `reference_number` varchar(128) DEFAULT NULL,
  `receipt_image_path` varchar(500) DEFAULT NULL,
  `metadata_json` longtext DEFAULT NULL,
  `received_by_user_id` bigint(20) UNSIGNED DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `payments`
--

INSERT INTO `payments` (`id`, `booking_id`, `currency_id`, `amount`, `provider_fee_amount`, `provider_net_amount`, `provider_currency_code`, `payment_method`, `payment_channel`, `gateway_provider`, `provider_payment_id`, `provider_invoice_id`, `provider_status`, `gateway_environment`, `bank_id`, `status`, `internal_state`, `reference_number`, `receipt_image_path`, `metadata_json`, `received_by_user_id`, `created_at`, `updated_at`) VALUES
(1, 35, 1, 20000.00, NULL, NULL, NULL, 'cash', 'company', NULL, NULL, NULL, NULL, NULL, NULL, 'completed', 'pending', 'TEST-COMPANY', NULL, NULL, 1, '2026-08-27 01:14:39', '2026-12-02 00:04:04'),
(2, 36, 1, 20000.00, NULL, NULL, NULL, 'bank_transfer', 'bank_transfer', NULL, NULL, NULL, NULL, NULL, 2, 'completed', 'pending', 'TEST-BANK_TRANSFER', NULL, NULL, 1, '2026-08-27 01:14:39', '2026-12-02 00:04:04'),
(3, 38, 1, 20000.00, NULL, NULL, NULL, 'cash', 'company', NULL, NULL, NULL, NULL, NULL, NULL, 'completed', 'pending', 'TEST-COMPANY', NULL, NULL, 1, '2026-08-27 01:15:23', '2026-12-02 00:04:04'),
(4, 39, 1, 20000.00, NULL, NULL, NULL, 'bank_transfer', 'bank_transfer', NULL, NULL, NULL, NULL, NULL, 3, 'completed', 'pending', 'TEST-BANK_TRANSFER', NULL, NULL, 1, '2026-08-27 01:15:23', '2026-12-02 00:04:04'),
(5, 40, 1, 20000.00, NULL, NULL, NULL, 'cash', 'agent', NULL, NULL, NULL, NULL, NULL, NULL, 'completed', 'pending', 'TEST-AGENT', NULL, NULL, 1, '2026-08-27 01:15:23', '2026-12-02 00:04:04'),
(6, 41, 1, 20000.00, NULL, NULL, NULL, 'cash', 'company', NULL, NULL, NULL, NULL, NULL, NULL, 'completed', 'pending', 'TEST-COMPANY', NULL, NULL, 1, '2026-08-27 01:15:59', '2026-12-02 00:04:04'),
(7, 42, 1, 20000.00, NULL, NULL, NULL, 'bank_transfer', 'bank_transfer', NULL, NULL, NULL, NULL, NULL, 4, 'completed', 'pending', 'TEST-BANK_TRANSFER', NULL, NULL, 1, '2026-08-27 01:15:59', '2026-12-02 00:04:04'),
(8, 43, 1, 20000.00, NULL, NULL, NULL, 'cash', 'agent', NULL, NULL, NULL, NULL, NULL, NULL, 'completed', 'pending', 'TEST-AGENT', NULL, NULL, 1, '2026-08-27 01:15:59', '2026-12-02 00:04:04'),
(19, 61, 1, 50000.00, NULL, NULL, NULL, 'cash', 'agent', NULL, NULL, NULL, NULL, NULL, NULL, 'pending', 'pending', NULL, NULL, NULL, NULL, '2026-08-27 15:04:43', '2026-12-02 00:04:04'),
(20, 62, 1, 50000.00, NULL, NULL, NULL, 'cash', 'agent', NULL, NULL, NULL, NULL, NULL, NULL, 'pending', 'pending', NULL, NULL, NULL, NULL, '2026-08-27 18:32:29', '2026-12-02 00:04:04'),
(21, 63, 1, 50000.00, NULL, NULL, NULL, 'bank_transfer', 'bank_transfer', NULL, NULL, NULL, NULL, NULL, 1, 'pending', 'pending', '3475863878', NULL, NULL, NULL, '2026-09-05 05:31:40', '2026-12-02 00:04:04'),
(22, 64, 3, 250.00, NULL, NULL, NULL, 'cash', 'company', NULL, NULL, NULL, NULL, NULL, NULL, 'pending', 'pending', NULL, NULL, NULL, NULL, '2026-09-06 07:44:17', '2026-12-02 00:04:04'),
(23, 65, 1, 50000.00, NULL, NULL, NULL, 'cash', 'agent', NULL, NULL, NULL, NULL, NULL, NULL, 'pending', 'pending', NULL, NULL, NULL, NULL, '2026-12-07 01:00:28', '2026-12-07 01:00:28'),
(24, 66, 1, 50000.00, NULL, NULL, NULL, 'cash', 'agent', NULL, NULL, NULL, NULL, NULL, NULL, 'pending', 'pending', NULL, NULL, NULL, NULL, '2026-12-07 01:46:14', '2026-12-07 01:46:14'),
(25, 67, 1, 50000.00, NULL, NULL, NULL, 'cash', 'agent', NULL, NULL, NULL, NULL, NULL, NULL, 'refunded', 'pending', NULL, NULL, NULL, NULL, '2026-12-10 23:04:54', '2026-12-11 00:12:25');

-- --------------------------------------------------------

--
-- بنية الجدول `payment_attempts`
--

CREATE TABLE `payment_attempts` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `booking_id` bigint(20) UNSIGNED NOT NULL,
  `payment_id` bigint(20) UNSIGNED DEFAULT NULL,
  `provider_code` varchar(64) NOT NULL,
  `attempt_type` varchar(32) NOT NULL DEFAULT 'hosted_invoice',
  `idempotency_key` char(36) NOT NULL,
  `provider_payment_id` varchar(160) DEFAULT NULL,
  `provider_invoice_id` varchar(160) DEFAULT NULL,
  `state` varchar(32) NOT NULL DEFAULT 'created',
  `provider_status` varchar(64) DEFAULT NULL,
  `amount` decimal(14,2) NOT NULL,
  `amount_minor` bigint(20) UNSIGNED NOT NULL,
  `currency_id` bigint(20) UNSIGNED NOT NULL,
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
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- بنية الجدول `payment_gateway_settings`
--

CREATE TABLE `payment_gateway_settings` (
  `id` bigint(20) UNSIGNED NOT NULL,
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
  `updated_by_user_id` bigint(20) UNSIGNED DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `payment_gateway_settings`
--

INSERT INTO `payment_gateway_settings` (`id`, `provider_code`, `provider_name`, `payment_type`, `country_code`, `icon_url`, `sort_order`, `environment`, `display_name_ar`, `display_name_en`, `description`, `is_enabled`, `public_key`, `secret_ciphertext`, `webhook_secret_ciphertext`, `webhook_url`, `merchant_id_ciphertext`, `client_id_ciphertext`, `client_secret_ciphertext`, `min_amount`, `max_amount`, `allowed_countries_json`, `allowed_currencies_json`, `config_json`, `updated_by_user_id`, `created_at`, `updated_at`) VALUES
(1, 'moyasar', NULL, 'gateway', NULL, NULL, 0, 'sandbox', 'Moyasar — بيئة الاختبار', NULL, NULL, 0, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, '2026-12-02 00:04:05', '2026-12-02 00:04:05');

-- --------------------------------------------------------

--
-- بنية الجدول `payment_webhook_events`
--

CREATE TABLE `payment_webhook_events` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `provider_code` varchar(64) NOT NULL,
  `event_id` varchar(160) NOT NULL,
  `event_type` varchar(100) DEFAULT NULL,
  `signature_valid` tinyint(1) NOT NULL DEFAULT 0,
  `payload_hash` char(64) NOT NULL,
  `payload_json` longtext NOT NULL,
  `processing_status` varchar(32) NOT NULL DEFAULT 'received',
  `attempt_count` smallint(5) UNSIGNED NOT NULL DEFAULT 0,
  `last_error` varchar(500) DEFAULT NULL,
  `received_at` datetime NOT NULL DEFAULT current_timestamp(),
  `processed_at` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- بنية الجدول `permissions`
--

CREATE TABLE `permissions` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `code` varchar(80) NOT NULL,
  `name_ar` varchar(160) NOT NULL,
  `module_code` varchar(64) NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `permissions`
--

INSERT INTO `permissions` (`id`, `code`, `name_ar`, `module_code`, `created_at`) VALUES
(1, 'create_booking', 'إنشاء حجز', 'bookings', '2026-08-26 19:36:29'),
(2, 'manage_roles_permissions', 'إدارة الأدوار والصلاحيات', 'users', '2026-08-27 00:12:19'),
(3, 'manage_users', 'إدارة المستخدمين', 'users', '2026-08-27 00:12:19'),
(4, 'view_all_bookings', 'عرض جميع الحجوزات', 'bookings', '2026-08-27 00:12:19'),
(5, 'view_company_bookings', 'عرض حجوزات الشركة', 'bookings', '2026-08-27 00:12:19'),
(7, 'confirm_booking', 'تأكيد الحجز وإصدار التذاكر', 'bookings', '2026-08-27 00:12:19'),
(8, 'reject_booking', 'رفض أو إلغاء الحجز بسبب', 'bookings', '2026-08-27 00:12:19'),
(9, 'manage_payments', 'إدارة الدفع والمبالغ الداخلية', 'finance', '2026-08-27 00:12:19'),
(10, 'view_financial_reports', 'عرض التقارير المالية', 'finance', '2026-08-27 00:12:19'),
(11, 'view_reports', 'عرض التقارير التشغيلية', 'reports', '2026-08-27 00:12:19'),
(12, 'manage_trips', 'إدارة الرحلات', 'trips', '2026-08-27 00:12:19'),
(13, 'manage_routes', 'إدارة المسارات', 'routes', '2026-08-27 00:12:19'),
(14, 'manage_companies', 'إدارة الشركات', 'companies', '2026-08-27 00:12:19'),
(15, 'manage_agents', 'إدارة الوكلاء', 'agents', '2026-08-27 00:12:19'),
(16, 'manage_buses', 'إدارة الباصات', 'buses', '2026-08-27 00:12:19'),
(17, 'manage_countries', 'إدارة الدول والمدن', 'references', '2026-08-27 00:12:19'),
(18, 'manage_settings', 'إدارة الإعدادات والبيانات المرجعية', 'settings', '2026-08-27 00:12:19'),
(8119, 'receive_payment', 'تأكيد استلام الدفع وتسجيل الحركة المالية', 'finance', '2026-08-27 00:57:51'),
(37819, 'view_payments', 'عرض سجل المدفوعات ومحاولاتها', 'finance', '2026-08-27 17:37:35'),
(37820, 'manage_payment_settings', 'إدارة إعدادات بوابات الدفع', 'finance', '2026-08-27 17:37:35'),
(37821, 'refund_payments', 'تنفيذ أو طلب استرداد المدفوعات', 'finance', '2026-08-27 17:37:35'),
(37822, 'view_invoices', 'عرض الفواتير واللقطات الضريبية', 'finance', '2026-08-27 17:37:35'),
(37823, 'manage_tax_settings', 'إدارة إعدادات الضريبة والفوترة', 'finance', '2026-08-27 17:37:35'),
(46873, 'languages.view', 'عرض إدارة اللغات', 'languages', '2026-08-27 22:27:15'),
(46874, 'languages.create', 'إضافة لغة', 'languages', '2026-08-27 22:27:15'),
(46875, 'languages.update', 'تعديل اللغات', 'languages', '2026-08-27 22:27:15'),
(46876, 'languages.delete', 'تعطيل اللغات', 'languages', '2026-08-27 22:27:15'),
(46877, 'translations.view', 'عرض الترجمة المركزية', 'translations', '2026-08-27 22:27:15'),
(46878, 'translations.update', 'تعديل الترجمات', 'translations', '2026-08-27 22:27:15'),
(527067, 'search_trips', 'البحث عن الرحلات', 'agent_portal', '2026-12-11 00:01:13'),
(527068, 'view_available_trips', 'مشاهدة الرحلات المتاحة', 'agent_portal', '2026-12-11 00:01:13'),
(527069, 'view_own_bookings', 'مشاهدة حجوزات الوكيل', 'agent_portal', '2026-12-11 00:01:13'),
(527070, 'view_own_tickets', 'مشاهدة تذاكر الوكيل', 'agent_portal', '2026-12-11 00:01:13'),
(527071, 'print_tickets', 'طباعة التذاكر', 'agent_portal', '2026-12-11 00:01:13'),
(527072, 'request_cancel', 'تقديم طلب إلغاء', 'agent_portal', '2026-12-11 00:01:13'),
(527073, 'request_modify', 'تقديم طلب تعديل', 'agent_portal', '2026-12-11 00:01:13'),
(527074, 'request_route_change', 'تقديم طلب تغيير مسار', 'agent_portal', '2026-12-11 00:01:13'),
(527075, 'view_request_status', 'مشاهدة حالة الطلبات', 'agent_portal', '2026-12-11 00:01:13'),
(527076, 'view_agent_reports', 'مشاهدة تقارير الوكيل', 'agent_portal', '2026-12-11 00:01:13'),
(527077, 'view_company_agents', 'مشاهدة وكلاء الشركة', 'company', '2026-12-11 00:01:13'),
(527078, 'manage_agent_requests', 'إدارة طلبات الوكلاء', 'company', '2026-12-11 00:01:13'),
(527079, 'approve_agent_requests', 'قبول ورفض طلبات الوكلاء', 'company', '2026-12-11 00:01:13'),
(527080, 'manage_fee_policies', 'إدارة سياسات الغرامات', 'company', '2026-12-11 00:01:13'),
(527081, 'view_company_reports', 'مشاهدة تقارير الشركة', 'company', '2026-12-11 00:01:13'),
(527082, 'manage_company_staff', 'إدارة موظفي الشركة', 'company', '2026-12-11 00:01:13'),
(527083, 'manage_platform_requests', 'إدارة طلبات المنصة', 'platform', '2026-12-11 00:01:13'),
(527084, 'manage_platform_policies', 'إدارة السياسات العامة', 'platform', '2026-12-11 00:01:13'),
(527085, 'view_company_tickets', 'مشاهدة تذاكر الشركة', 'company', '2026-12-11 00:01:13'),
(531919, 'manage_company_cities', 'إدارة مدن الشركة', 'company', '2026-12-11 00:32:12'),
(531920, 'manage_company_currencies', 'إدارة عملات الشركة', 'company', '2026-12-11 00:32:12'),
(539026, 'manage_company_finance', 'إدارة مالية الشركة', 'company', '2026-12-11 01:19:04'),
(539027, 'view_company_finance', 'مشاهدة مالية الشركة', 'company', '2026-12-11 01:19:04'),
(539028, 'view_company_audit', 'مشاهدة سجل تدقيق الشركة', 'company', '2026-12-11 01:19:04');

-- --------------------------------------------------------

--
-- بنية الجدول `platform_fee_policy`
--

CREATE TABLE `platform_fee_policy` (
  `id` tinyint(3) UNSIGNED NOT NULL,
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
  `updated_by_user_id` bigint(20) UNSIGNED DEFAULT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `platform_fee_policy`
--

INSERT INTO `platform_fee_policy` (`id`, `cancellation_fee_percent`, `cancellation_fee_fixed`, `modification_fee_amount`, `route_change_fee_amount`, `allow_cancel`, `allow_modify`, `allow_route_change`, `cancel_min_hours_before`, `modify_min_hours_before`, `terms_ar`, `updated_by_user_id`, `updated_at`) VALUES
(1, 0.000, 0.00, 0.00, 0.00, 1, 1, 1, 0, 0, NULL, 1, '2026-12-11 00:12:07');

-- --------------------------------------------------------

--
-- بنية الجدول `public_page_settings`
--

CREATE TABLE `public_page_settings` (
  `id` tinyint(3) UNSIGNED NOT NULL,
  `page_key` varchar(40) NOT NULL,
  `is_visible` tinyint(1) NOT NULL DEFAULT 1,
  `title_ar` varchar(180) NOT NULL,
  `intro_ar` varchar(500) DEFAULT NULL,
  `body_ar` text DEFAULT NULL,
  `updated_by` bigint(20) UNSIGNED DEFAULT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `public_page_settings`
--

INSERT INTO `public_page_settings` (`id`, `page_key`, `is_visible`, `title_ar`, `intro_ar`, `body_ar`, `updated_by`, `updated_at`) VALUES
(1, 'about', 1, 'من نحن', 'منصة رقمية تساعد المسافرين على البحث عن الرحلات وإرسال طلبات الحجز بسهولة.', 'ابدأ بتحديد مدينة الانطلاق ومدينة الوصول وتاريخ السفر، ثم اختر الرحلة والمقاعد المناسبة وأكمل بيانات المسافرين.', NULL, '2026-08-27 23:48:23'),
(2, 'contact', 1, 'اتصل بنا', 'قنوات التواصل المعتمدة التي يديرها المشرف من لوحة التحكم.', 'يمكنك التواصل مع فريق منصة رِحلة عبر القنوات النشطة الظاهرة في هذه الصفحة.', NULL, '2026-08-27 23:48:23'),
(3, 'privacy', 1, 'السياسة والخصوصية', 'نحافظ على بيانات الحساب والحجز ونستخدمها لتقديم خدمات المنصة.', 'يتطلب إتمام طلب الحجز تسجيل الدخول وإدخال بيانات المسافرين المطلوبة للتذكرة. لا تعرض هذه الصفحة وعودًا أو قنوات اتصال غير منشورة في النظام.', NULL, '2026-08-27 23:48:23'),
(4, 'developers', 1, 'مركز المطورين وواجهة API', 'توثيق التكامل الفعلي مع منصة رِحلة.', 'يمكن لشركات النقل والمطورين ربط أنظمتهم مع منصة رِحلة باستخدام واجهات API وفق الصلاحيات وقواعد الأمان المعتمدة.', NULL, '2026-08-27 23:48:23');

-- --------------------------------------------------------

--
-- بنية الجدول `refunds`
--

CREATE TABLE `refunds` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `payment_id` bigint(20) UNSIGNED NOT NULL,
  `currency_id` bigint(20) UNSIGNED NOT NULL,
  `amount` decimal(14,2) NOT NULL,
  `status` varchar(32) NOT NULL DEFAULT 'pending',
  `provider_refund_id` varchar(160) DEFAULT NULL,
  `provider_payment_id` varchar(160) DEFAULT NULL,
  `idempotency_key` char(36) DEFAULT NULL,
  `gateway_fee_amount` decimal(14,2) DEFAULT NULL,
  `net_refund_amount` decimal(14,2) DEFAULT NULL,
  `reason_ar` varchar(500) NOT NULL,
  `failure_reason` varchar(500) DEFAULT NULL,
  `approved_by_user_id` bigint(20) UNSIGNED DEFAULT NULL,
  `refunded_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `refunds`
--

INSERT INTO `refunds` (`id`, `payment_id`, `currency_id`, `amount`, `status`, `provider_refund_id`, `provider_payment_id`, `idempotency_key`, `gateway_fee_amount`, `net_refund_amount`, `reason_ar`, `failure_reason`, `approved_by_user_id`, `refunded_at`, `created_at`) VALUES
(1, 25, 1, 90.00, 'pending', NULL, NULL, NULL, NULL, NULL, 'استرداد بعد تنفيذ طلب إلغاء RQ-TESTX2', NULL, 1, NULL, '2026-12-11 00:12:25');

-- --------------------------------------------------------

--
-- بنية الجدول `roles`
--

CREATE TABLE `roles` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `code` varchar(64) NOT NULL,
  `name_ar` varchar(120) NOT NULL,
  `is_system` tinyint(1) NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `roles`
--

INSERT INTO `roles` (`id`, `code`, `name_ar`, `is_system`, `created_at`) VALUES
(1, 'customer', 'عميل', 0, '2026-08-26 19:36:29'),
(2, 'agent', 'وكيل', 1, '2026-08-26 19:36:29'),
(3, 'super_admin', 'مدير النظام', 1, '2026-08-26 19:52:00'),
(4, 'company_admin', 'مدير شركة', 1, '2026-08-27 00:12:19'),
(5, 'booking_officer', 'موظف حجوزات', 1, '2026-08-27 00:12:19'),
(6, 'accountant', 'محاسب', 1, '2026-08-27 00:12:19'),
(7, 'support', 'موظف دعم', 1, '2026-08-27 00:12:19'),
(22944, 'user', 'مستخدم', 0, '2026-12-03 20:56:51'),
(22945, 'driver', 'سائق', 0, '2026-12-03 20:56:51');

-- --------------------------------------------------------

--
-- بنية الجدول `role_permissions`
--

CREATE TABLE `role_permissions` (
  `role_id` bigint(20) UNSIGNED NOT NULL,
  `permission_id` bigint(20) UNSIGNED NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `role_permissions`
--

INSERT INTO `role_permissions` (`role_id`, `permission_id`) VALUES
(1, 1),
(2, 1),
(2, 5),
(2, 527067),
(2, 527068),
(2, 527069),
(2, 527070),
(2, 527071),
(2, 527072),
(2, 527073),
(2, 527074),
(2, 527075),
(2, 527076),
(3, 527077),
(3, 527081),
(3, 527083),
(3, 527084),
(3, 531919),
(3, 531920),
(3, 539026),
(3, 539027),
(3, 539028),
(4, 1),
(4, 2),
(4, 3),
(4, 5),
(4, 7),
(4, 8),
(4, 11),
(4, 12),
(4, 13),
(4, 15),
(4, 16),
(4, 527077),
(4, 527078),
(4, 527079),
(4, 527080),
(4, 527081),
(4, 527082),
(4, 527085),
(4, 531919),
(4, 531920),
(4, 539026),
(4, 539027),
(4, 539028),
(5, 1),
(5, 5),
(5, 7),
(5, 8),
(5, 527077),
(5, 527078),
(5, 527079),
(5, 527085),
(6, 5),
(6, 9),
(6, 10),
(6, 11),
(6, 8119),
(6, 37819),
(6, 37820),
(6, 37821),
(6, 37822),
(6, 37823),
(6, 539026),
(6, 539027),
(6, 539028),
(7, 5),
(7, 11),
(7, 37819),
(7, 37822);

-- --------------------------------------------------------

--
-- بنية الجدول `routes`
--

CREATE TABLE `routes` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `company_id` bigint(20) UNSIGNED NOT NULL,
  `code` varchar(64) NOT NULL,
  `name_ar` varchar(220) NOT NULL,
  `route_type` enum('normal','tourist') NOT NULL DEFAULT 'normal',
  `journey_type` enum('direct','indirect') NOT NULL DEFAULT 'direct',
  `status` enum('active','inactive') NOT NULL DEFAULT 'active',
  `created_by` bigint(20) UNSIGNED DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `routes`
--

INSERT INTO `routes` (`id`, `company_id`, `code`, `name_ar`, `route_type`, `journey_type`, `status`, `created_by`, `created_at`, `updated_at`) VALUES
(1, 1, 'Sanaa-Taiz', 'صنعاء ← تعز', 'normal', 'direct', 'active', NULL, '2026-08-26 19:36:29', '2026-08-26 19:36:29'),
(7, 2, 'RT-000007', 'صنعاء - جده', 'normal', 'indirect', 'active', 1, '2026-08-26 22:02:29', '2026-08-26 22:03:43'),
(9, 4, 'RT-000009', 'جدة صنعاء', 'normal', 'direct', 'active', 1, '2026-09-06 07:40:43', '2026-09-06 07:40:43');

-- --------------------------------------------------------

--
-- بنية الجدول `route_segments`
--

CREATE TABLE `route_segments` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `route_id` bigint(20) UNSIGNED NOT NULL,
  `origin_stop_id` bigint(20) UNSIGNED NOT NULL,
  `destination_stop_id` bigint(20) UNSIGNED NOT NULL,
  `origin_order` smallint(5) UNSIGNED NOT NULL,
  `destination_order` smallint(5) UNSIGNED NOT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `route_segments`
--

INSERT INTO `route_segments` (`id`, `route_id`, `origin_stop_id`, `destination_stop_id`, `origin_order`, `destination_order`, `is_active`, `created_at`) VALUES
(1, 1, 1, 2, 1, 2, 1, '2026-08-26 19:36:29'),
(2, 7, 3, 5, 1, 3, 1, '2026-08-26 22:02:29'),
(3, 7, 4, 5, 2, 3, 1, '2026-08-26 22:02:29'),
(4, 9, 7, 8, 1, 2, 1, '2026-09-06 07:40:43');

-- --------------------------------------------------------

--
-- بنية الجدول `route_stops`
--

CREATE TABLE `route_stops` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `route_id` bigint(20) UNSIGNED NOT NULL,
  `station_id` bigint(20) UNSIGNED NOT NULL,
  `stop_order` smallint(5) UNSIGNED NOT NULL,
  `arrival_offset_minutes` int(11) DEFAULT NULL,
  `departure_offset_minutes` int(11) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `route_stops`
--

INSERT INTO `route_stops` (`id`, `route_id`, `station_id`, `stop_order`, `arrival_offset_minutes`, `departure_offset_minutes`, `created_at`) VALUES
(1, 1, 1, 1, 0, 0, '2026-08-26 19:36:29'),
(2, 1, 2, 2, 480, 480, '2026-08-26 19:36:29'),
(3, 7, 1, 1, 0, 0, '2026-08-26 22:02:29'),
(4, 7, 3, 2, 0, 61, '2026-08-26 22:02:29'),
(5, 7, 4, 3, 31, 0, '2026-08-26 22:02:29'),
(7, 9, 7, 1, 0, 0, '2026-09-06 07:40:43'),
(8, 9, 8, 2, 1410, 0, '2026-09-06 07:40:43');

-- --------------------------------------------------------

--
-- بنية الجدول `route_subroutes`
--

CREATE TABLE `route_subroutes` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `company_id` bigint(20) UNSIGNED DEFAULT NULL,
  `origin_city_id` bigint(20) UNSIGNED NOT NULL,
  `destination_city_id` bigint(20) UNSIGNED NOT NULL,
  `currency_id` bigint(20) UNSIGNED NOT NULL,
  `company_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `amount` decimal(14,2) NOT NULL,
  `origin_arrival_time` time DEFAULT NULL,
  `origin_departure_time` time DEFAULT NULL,
  `destination_arrival_time` time DEFAULT NULL,
  `destination_departure_time` time DEFAULT NULL,
  `status` enum('active','inactive') NOT NULL DEFAULT 'active',
  `created_by` bigint(20) UNSIGNED DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `route_subroutes`
--

INSERT INTO `route_subroutes` (`id`, `company_id`, `origin_city_id`, `destination_city_id`, `currency_id`, `company_amount`, `amount`, `origin_arrival_time`, `origin_departure_time`, `destination_arrival_time`, `destination_departure_time`, `status`, `created_by`, `created_at`, `updated_at`) VALUES
(1, 1, 1, 2, 1, 15000.00, 20000.00, '07:30:00', '08:00:00', '16:00:00', '16:15:00', 'active', NULL, '2026-08-26 19:36:29', '2026-08-26 19:36:29'),
(2, NULL, 1, 3, 1, 40000.00, 50000.00, NULL, '22:14:00', '21:44:00', NULL, 'active', 1, '2026-08-26 21:44:23', '2026-08-26 21:44:23'),
(3, NULL, 4, 3, 1, 40000.00, 45000.00, NULL, '23:15:00', '22:45:00', NULL, 'active', 1, '2026-08-26 21:45:13', '2026-08-26 21:45:13'),
(4, NULL, 3, 5, 3, 150.00, 250.00, NULL, '09:30:00', '09:00:00', NULL, 'active', 1, '2026-09-06 07:39:22', '2026-09-06 07:39:22'),
(5, NULL, 7, 5, 3, 150.00, 250.00, NULL, '10:09:00', '09:39:00', NULL, 'active', 1, '2026-09-06 07:39:53', '2026-09-06 07:39:53');

-- --------------------------------------------------------

--
-- بنية الجدول `route_subroute_links`
--

CREATE TABLE `route_subroute_links` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `route_id` bigint(20) UNSIGNED NOT NULL,
  `subroute_id` bigint(20) UNSIGNED NOT NULL,
  `route_segment_id` bigint(20) UNSIGNED NOT NULL,
  `stop_order` smallint(5) UNSIGNED NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `route_subroute_links`
--

INSERT INTO `route_subroute_links` (`id`, `route_id`, `subroute_id`, `route_segment_id`, `stop_order`, `created_at`) VALUES
(1, 1, 1, 1, 1, '2026-08-26 19:36:29'),
(2, 7, 2, 2, 1, '2026-08-26 22:02:29'),
(3, 7, 3, 3, 2, '2026-08-26 22:02:29'),
(4, 9, 5, 4, 1, '2026-09-06 07:40:43');

-- --------------------------------------------------------

--
-- بنية الجدول `security_settings`
--

CREATE TABLE `security_settings` (
  `id` tinyint(3) UNSIGNED NOT NULL,
  `allow_multiple_sessions` tinyint(1) NOT NULL DEFAULT 1,
  `allow_multiple_devices` tinyint(1) NOT NULL DEFAULT 1,
  `max_sessions_per_user` smallint(5) UNSIGNED NOT NULL DEFAULT 5,
  `max_devices_per_user` smallint(5) UNSIGNED NOT NULL DEFAULT 5,
  `idle_timeout_minutes` smallint(5) UNSIGNED NOT NULL DEFAULT 30,
  `updated_by` bigint(20) UNSIGNED DEFAULT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `security_settings`
--

INSERT INTO `security_settings` (`id`, `allow_multiple_sessions`, `allow_multiple_devices`, `max_sessions_per_user`, `max_devices_per_user`, `idle_timeout_minutes`, `updated_by`, `updated_at`) VALUES
(1, 1, 1, 5, 5, 30, NULL, '2026-12-08 19:05:31');

-- --------------------------------------------------------

--
-- بنية الجدول `segment_prices`
--

CREATE TABLE `segment_prices` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `company_id` bigint(20) UNSIGNED NOT NULL,
  `route_segment_id` bigint(20) UNSIGNED NOT NULL,
  `currency_id` bigint(20) UNSIGNED NOT NULL,
  `amount` decimal(14,2) NOT NULL,
  `starts_at` datetime NOT NULL,
  `ends_at` datetime DEFAULT NULL,
  `status` enum('active','inactive') NOT NULL DEFAULT 'active',
  `created_by` bigint(20) UNSIGNED DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `segment_prices`
--

INSERT INTO `segment_prices` (`id`, `company_id`, `route_segment_id`, `currency_id`, `amount`, `starts_at`, `ends_at`, `status`, `created_by`, `created_at`) VALUES
(1, 1, 1, 1, 20000.00, '2026-01-01 00:00:00', NULL, 'active', NULL, '2026-08-26 19:36:29'),
(2, 2, 2, 1, 50000.00, '2026-08-26 22:02:29', NULL, 'active', 1, '2026-08-26 22:02:29'),
(3, 2, 3, 1, 45000.00, '2026-08-26 22:02:29', NULL, 'active', 1, '2026-08-26 22:02:29'),
(4, 4, 4, 3, 250.00, '2026-09-06 07:40:43', NULL, 'active', 1, '2026-09-06 07:40:43');

-- --------------------------------------------------------

--
-- بنية الجدول `site_identity_translations`
--

CREATE TABLE `site_identity_translations` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `site_id` tinyint(3) UNSIGNED NOT NULL DEFAULT 1,
  `language_id` smallint(5) UNSIGNED NOT NULL,
  `site_name` varchar(180) NOT NULL,
  `tagline` varchar(255) DEFAULT NULL,
  `footer_text` varchar(255) NOT NULL,
  `updated_by` bigint(20) UNSIGNED DEFAULT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- بنية الجدول `site_settings`
--

CREATE TABLE `site_settings` (
  `id` tinyint(3) UNSIGNED NOT NULL,
  `site_name_ar` varchar(180) NOT NULL,
  `tagline_ar` varchar(255) DEFAULT NULL,
  `logo_path` varchar(255) DEFAULT NULL,
  `icon_path` varchar(255) DEFAULT NULL,
  `footer_text_ar` varchar(255) NOT NULL,
  `password_policy` enum('normal','medium','complex','numeric','optional') NOT NULL DEFAULT 'medium',
  `updated_by` bigint(20) UNSIGNED DEFAULT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `default_language_code` varchar(16) DEFAULT NULL,
  `password_min_length` tinyint(3) UNSIGNED NOT NULL DEFAULT 10
) ;

--
-- إرجاع أو استيراد بيانات الجدول `site_settings`
--

INSERT INTO `site_settings` (`id`, `site_name_ar`, `tagline_ar`, `logo_path`, `icon_path`, `footer_text_ar`, `password_policy`, `updated_by`, `updated_at`, `default_language_code`, `password_min_length`) VALUES
(1, 'منصة رحلتي', 'احجز رحلتك بسهولة وأمان', 'uploads/site/logo.png', 'uploads/site/icon.png', '© 2026 منصة رحلة', 'optional', 1, '2026-12-08 18:51:37', 'ar', 10);

-- --------------------------------------------------------

--
-- بنية الجدول `stations`
--

CREATE TABLE `stations` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `city_id` bigint(20) UNSIGNED NOT NULL,
  `name_ar` varchar(180) NOT NULL,
  `address` varchar(400) DEFAULT NULL,
  `latitude` decimal(10,7) DEFAULT NULL,
  `longitude` decimal(10,7) DEFAULT NULL,
  `station_type` enum('company','agent') NOT NULL DEFAULT 'company',
  `company_id` bigint(20) UNSIGNED DEFAULT NULL,
  `agent_id` bigint(20) UNSIGNED DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `stations`
--

INSERT INTO `stations` (`id`, `city_id`, `name_ar`, `address`, `latitude`, `longitude`, `station_type`, `company_id`, `agent_id`, `is_active`, `created_at`) VALUES
(1, 1, 'محطة صنعاء المركزية', 'شارع الستين، صنعاء', NULL, NULL, 'company', NULL, NULL, 1, '2026-08-26 19:36:29'),
(2, 2, 'محطة تعز الرئيسية', 'شارع جمال، تعز', NULL, NULL, 'company', NULL, NULL, 1, '2026-08-26 19:36:29'),
(3, 4, 'محطة معبر', NULL, NULL, NULL, 'company', NULL, NULL, 1, '2026-08-26 22:02:29'),
(4, 3, 'محطة جده', NULL, NULL, NULL, 'company', NULL, NULL, 1, '2026-08-26 22:02:29'),
(5, 4, 'الغزالي معبر', 'الغزالي معبر', NULL, NULL, 'company', 2, NULL, 1, '2026-08-27 00:14:51'),
(7, 7, 'محطة الرياض', NULL, NULL, NULL, 'company', NULL, NULL, 1, '2026-09-06 07:40:43'),
(8, 5, 'محطة ذمار', NULL, NULL, NULL, 'company', NULL, NULL, 1, '2026-09-06 07:40:43');

-- --------------------------------------------------------

--
-- بنية الجدول `tax_settings`
--

CREATE TABLE `tax_settings` (
  `id` tinyint(3) UNSIGNED NOT NULL,
  `vat_enabled` tinyint(1) NOT NULL DEFAULT 0,
  `vat_rate` decimal(9,4) DEFAULT NULL,
  `tax_label_ar` varchar(160) DEFAULT NULL,
  `invoice_mode` varchar(32) NOT NULL DEFAULT 'none',
  `zatca_integration_enabled` tinyint(1) NOT NULL DEFAULT 0,
  `supplier_snapshot_json` longtext DEFAULT NULL,
  `updated_by_user_id` bigint(20) UNSIGNED DEFAULT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `tax_settings`
--

INSERT INTO `tax_settings` (`id`, `vat_enabled`, `vat_rate`, `tax_label_ar`, `invoice_mode`, `zatca_integration_enabled`, `supplier_snapshot_json`, `updated_by_user_id`, `updated_at`) VALUES
(1, 0, NULL, NULL, 'none', 0, NULL, NULL, '2026-12-02 00:04:05');

-- --------------------------------------------------------

--
-- بنية الجدول `tickets`
--

CREATE TABLE `tickets` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `ticket_number` varchar(32) NOT NULL,
  `booking_id` bigint(20) UNSIGNED NOT NULL,
  `booking_passenger_id` bigint(20) UNSIGNED NOT NULL,
  `booking_seat_id` bigint(20) UNSIGNED NOT NULL,
  `currency_id` bigint(20) UNSIGNED NOT NULL,
  `amount` decimal(14,2) NOT NULL,
  `status` enum('active','used','cancelled','void') NOT NULL DEFAULT 'active',
  `qr_token` char(64) NOT NULL,
  `issued_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `tickets`
--

INSERT INTO `tickets` (`id`, `ticket_number`, `booking_id`, `booking_passenger_id`, `booking_seat_id`, `currency_id`, `amount`, `status`, `qr_token`, `issued_at`) VALUES
(1, 'TK-2026-773363', 5, 4, 4, 1, 50000.00, 'active', 'aaf98fe51d110c88a45d1e2944e5c3f0b44a6f730481f709a2650dddfc0b25c0', '2026-08-26 22:20:53'),
(2, 'TK-2026-749570', 31, 5, 5, 1, 60000.00, 'active', '102a2d3b6004573569ddd365974b7241b0fad36fd9bee560e17e14993ed70ee3', '2026-08-26 23:12:33'),
(3, 'TK-2026-721814', 35, 6, 6, 1, 20000.00, 'active', '471c761ee6b5c125c28c12be32bdcaa55afd73866592844e2b27699e624e66ea', '2026-08-27 01:14:39'),
(4, 'TK-2026-799030', 36, 7, 7, 1, 20000.00, 'active', '9a05dcf53d9cb9aaa11fc94fa3b96b1a677c0fed13aad7575279e4b6c12b250a', '2026-08-27 01:14:39'),
(5, 'TK-2026-196981', 38, 8, 8, 1, 20000.00, 'active', '5a7b0b8b52bc68039b4a2cbf33fc92e4d9e109da47d1ca52f8449794c8eb9ffd', '2026-08-27 01:15:23'),
(6, 'TK-2026-874397', 39, 9, 9, 1, 20000.00, 'active', '0c3456040230a4499c26f1c58c9d5317443abf8809e429939ad70103b820ba82', '2026-08-27 01:15:23'),
(7, 'TK-2026-382486', 40, 10, 10, 1, 20000.00, 'active', '52232969dbf27c475b9e25cf44bebbede96e535d17552dcfe75d268e9b866be5', '2026-08-27 01:15:23'),
(8, 'TK-2026-218310', 41, 11, 11, 1, 20000.00, 'active', 'dfa63288cb367d9a771025e0b49c1623d4c98f81e099a91b2d19df38b310ed16', '2026-08-27 01:15:59'),
(9, 'TK-2026-481111', 42, 12, 12, 1, 20000.00, 'active', '764bcf529053e7218bf1f50792741afd4b960ffe7c8ca5b076be515ed9e635f5', '2026-08-27 01:15:59'),
(10, 'TK-2026-150197', 43, 13, 13, 1, 20000.00, 'active', 'e58d42559900f58a92ec277e5f38ac81351e4f5f5158a0177a6d130f28b28b67', '2026-08-27 01:15:59'),
(17, 'TK-2026-046337', 63, 26, 26, 1, 50000.00, 'active', '8fd7c97ded162239217bfba8a6dbe93256a449f006eb59133a8d221e4c37a0e2', '2026-09-05 05:32:15'),
(18, 'TK-2026-829301', 64, 27, 27, 3, 250.00, 'active', '0c67caf09673ab8d053877a47cd05534b12887dc9947fd0dab88e9800bff7104', '2026-09-06 07:45:30'),
(19, 'TK-2026-230936', 65, 28, 28, 1, 50000.00, 'active', 'c4a8aac9799523210dbe121b41874b00e01a0b8e3e997dc19055263fcf3df2fa', '2026-12-07 01:02:45');

-- --------------------------------------------------------

--
-- بنية الجدول `translations`
--

CREATE TABLE `translations` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `language_id` smallint(5) UNSIGNED NOT NULL,
  `translation_key_id` bigint(20) UNSIGNED NOT NULL,
  `value` text DEFAULT NULL,
  `updated_by` bigint(20) UNSIGNED DEFAULT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `translations`
--

INSERT INTO `translations` (`id`, `language_id`, `translation_key_id`, `value`, `updated_by`, `updated_at`) VALUES
(1, 1, 14, 'تسجيل الدخول', NULL, '2026-08-27 23:10:12'),
(2, 1, 15, 'إنشاء حساب', NULL, '2026-08-27 23:10:12'),
(3, 1, 17, 'إلغاء الحجز', NULL, '2026-08-27 23:10:12'),
(4, 1, 16, 'تأكيد الحجز', NULL, '2026-08-27 23:10:12'),
(5, 1, 18, 'تم إنشاء الحجز بنجاح.', NULL, '2026-08-27 23:10:12'),
(6, 1, 7, 'العربية', NULL, '2026-08-27 23:10:12'),
(7, 1, 3, 'إلغاء', NULL, '2026-08-27 23:10:12'),
(8, 1, 1, 'إغلاق', NULL, '2026-08-27 23:10:12'),
(9, 1, 8, 'الإنجليزية', NULL, '2026-08-27 23:10:12'),
(10, 1, 6, 'اللغة', NULL, '2026-08-27 23:10:12'),
(11, 1, 4, 'جارٍ التحميل…', NULL, '2026-08-27 23:10:12'),
(12, 1, 2, 'حفظ', NULL, '2026-08-27 23:10:12'),
(13, 1, 5, 'بحث', NULL, '2026-08-27 23:10:12'),
(14, 1, 20, 'تهيئة النظام', NULL, '2026-08-27 23:10:12'),
(15, 1, 19, 'لوحة التحكم', NULL, '2026-08-27 23:10:12'),
(16, 1, 25, 'نشطة', NULL, '2026-08-27 23:10:12'),
(17, 1, 22, 'إضافة لغة', NULL, '2026-08-27 23:10:12'),
(18, 1, 23, 'كود اللغة', NULL, '2026-08-27 23:10:12'),
(19, 1, 26, 'اللغة الافتراضية', NULL, '2026-08-27 23:10:12'),
(20, 1, 24, 'اتجاه اللغة', NULL, '2026-08-27 23:10:12'),
(21, 1, 21, 'إدارة اللغات', NULL, '2026-08-27 23:10:12'),
(22, 1, 10, 'الحجوزات', NULL, '2026-08-27 23:10:12'),
(23, 1, 9, 'الرئيسية', NULL, '2026-08-27 23:10:12'),
(24, 1, 12, 'إدارة اللغات', NULL, '2026-08-27 23:10:12'),
(25, 1, 13, 'الترجمة المركزية', NULL, '2026-08-27 23:10:12'),
(26, 1, 11, 'الرحلات', NULL, '2026-08-27 23:10:12'),
(27, 1, 29, 'مكتملة', NULL, '2026-08-27 23:10:12'),
(28, 1, 30, 'ناقصة', NULL, '2026-08-27 23:10:12'),
(29, 1, 28, 'مفتاح الترجمة', NULL, '2026-08-27 23:10:12'),
(30, 1, 27, 'الترجمة المركزية', NULL, '2026-08-27 23:10:12'),
(31, 1, 31, 'غير مترجمة', NULL, '2026-08-27 23:10:12'),
(32, 2, 14, 'Sign in', NULL, '2026-08-27 23:10:12'),
(33, 2, 15, 'Create account', NULL, '2026-08-27 23:10:12'),
(34, 2, 17, 'Cancel booking', NULL, '2026-08-27 23:10:12'),
(35, 2, 16, 'Confirm booking', NULL, '2026-08-27 23:10:12'),
(36, 2, 18, 'Booking created successfully.', NULL, '2026-08-27 23:10:12'),
(37, 2, 7, 'Arabic', NULL, '2026-08-27 23:10:12'),
(38, 2, 3, 'Cancel', NULL, '2026-08-27 23:10:12'),
(39, 2, 1, 'Close', NULL, '2026-08-27 23:10:12'),
(40, 2, 8, 'English', NULL, '2026-08-27 23:10:12'),
(41, 2, 6, 'Language', NULL, '2026-08-27 23:10:12'),
(42, 2, 4, 'Loading…', NULL, '2026-08-27 23:10:12'),
(43, 2, 2, 'Save', NULL, '2026-08-27 23:10:12'),
(44, 2, 5, 'Search', NULL, '2026-08-27 23:10:12'),
(45, 2, 20, 'System setup', NULL, '2026-08-27 23:10:12'),
(46, 2, 19, 'Dashboard', NULL, '2026-08-27 23:10:12'),
(47, 2, 25, 'Active', NULL, '2026-08-27 23:10:12'),
(48, 2, 22, 'Add language', NULL, '2026-08-27 23:10:12'),
(49, 2, 23, 'Language code', NULL, '2026-08-27 23:10:12'),
(50, 2, 26, 'Default language', NULL, '2026-08-27 23:10:12'),
(51, 2, 24, 'Text direction', NULL, '2026-08-27 23:10:12'),
(52, 2, 21, 'Language management', NULL, '2026-08-27 23:10:12'),
(53, 2, 10, 'Bookings', NULL, '2026-08-27 23:10:12'),
(54, 2, 9, 'Home', NULL, '2026-08-27 23:10:12'),
(55, 2, 12, 'Languages', NULL, '2026-08-27 23:10:12'),
(56, 2, 13, 'Central translations', NULL, '2026-08-27 23:10:12'),
(57, 2, 11, 'Trips', NULL, '2026-08-27 23:10:12'),
(58, 2, 29, 'Complete', NULL, '2026-08-27 23:10:12'),
(59, 2, 30, 'Incomplete', NULL, '2026-08-27 23:10:12'),
(60, 2, 28, 'Translation key', NULL, '2026-08-27 23:10:12'),
(61, 2, 27, 'Central translations', NULL, '2026-08-27 23:10:12'),
(62, 2, 31, 'Untranslated', NULL, '2026-08-27 23:10:12'),
(63, 1, 32, 'من نحن', NULL, '2026-08-27 23:10:12'),
(64, 2, 32, 'About us', NULL, '2026-08-27 23:10:12'),
(65, 1, 33, 'اتصل بنا', NULL, '2026-08-27 23:10:12'),
(66, 2, 33, 'Contact us', NULL, '2026-08-27 23:10:12'),
(67, 1, 34, 'السياسة والخصوصية', NULL, '2026-08-27 23:10:12'),
(68, 2, 34, 'Privacy policy', NULL, '2026-08-27 23:10:12');

-- --------------------------------------------------------

--
-- بنية الجدول `translation_keys`
--

CREATE TABLE `translation_keys` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `key_name` varchar(190) NOT NULL,
  `description` varchar(255) DEFAULT NULL,
  `context` varchar(80) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `translation_keys`
--

INSERT INTO `translation_keys` (`id`, `key_name`, `description`, `context`, `created_at`, `updated_at`) VALUES
(1, 'common.close', 'إغلاق النوافذ', 'common', '2026-08-27 23:10:12', '2026-08-27 23:10:12'),
(2, 'common.save', 'زر الحفظ', 'common', '2026-08-27 23:10:12', '2026-08-27 23:10:12'),
(3, 'common.cancel', 'زر الإلغاء', 'common', '2026-08-27 23:10:12', '2026-08-27 23:10:12'),
(4, 'common.loading', 'رسالة التحميل', 'common', '2026-08-27 23:10:12', '2026-08-27 23:10:12'),
(5, 'common.search', 'حقل البحث', 'common', '2026-08-27 23:10:12', '2026-08-27 23:10:12'),
(6, 'common.language', 'اسم اللغة', 'common', '2026-08-27 23:10:12', '2026-08-27 23:10:12'),
(7, 'common.arabic', 'العربية', 'common', '2026-08-27 23:10:12', '2026-08-27 23:10:12'),
(8, 'common.english', 'الإنجليزية', 'common', '2026-08-27 23:10:12', '2026-08-27 23:10:12'),
(9, 'nav.home', 'الرئيسية', 'navigation', '2026-08-27 23:10:12', '2026-08-27 23:10:12'),
(10, 'nav.bookings', 'الحجوزات', 'navigation', '2026-08-27 23:10:12', '2026-08-27 23:10:12'),
(11, 'nav.trips', 'الرحلات', 'navigation', '2026-08-27 23:10:12', '2026-08-27 23:10:12'),
(12, 'nav.languages', 'إدارة اللغات', 'navigation', '2026-08-27 23:10:12', '2026-08-27 23:10:12'),
(13, 'nav.translations', 'الترجمة المركزية', 'navigation', '2026-08-27 23:10:12', '2026-08-27 23:10:12'),
(14, 'auth.login', 'تسجيل الدخول', 'auth', '2026-08-27 23:10:12', '2026-08-27 23:10:12'),
(15, 'auth.register', 'إنشاء حساب', 'auth', '2026-08-27 23:10:12', '2026-08-27 23:10:12'),
(16, 'booking.confirm', 'تأكيد الحجز', 'booking', '2026-08-27 23:10:12', '2026-08-27 23:10:12'),
(17, 'booking.cancel', 'إلغاء الحجز', 'booking', '2026-08-27 23:10:12', '2026-08-27 23:10:12'),
(18, 'booking.success', 'تم إنشاء الحجز بنجاح.', 'booking', '2026-08-27 23:10:12', '2026-08-27 23:10:12'),
(19, 'dashboard.title', 'لوحة التحكم', 'admin', '2026-08-27 23:10:12', '2026-08-27 23:10:12'),
(20, 'dashboard.system_setup', 'تهيئة النظام', 'admin', '2026-08-27 23:10:12', '2026-08-27 23:10:12'),
(21, 'languages.title', 'إدارة اللغات', 'admin', '2026-08-27 23:10:12', '2026-08-27 23:10:12'),
(22, 'languages.add', 'إضافة لغة', 'admin', '2026-08-27 23:10:12', '2026-08-27 23:10:12'),
(23, 'languages.code', 'كود اللغة', 'admin', '2026-08-27 23:10:12', '2026-08-27 23:10:12'),
(24, 'languages.direction', 'اتجاه اللغة', 'admin', '2026-08-27 23:10:12', '2026-08-27 23:10:12'),
(25, 'languages.active', 'نشطة', 'admin', '2026-08-27 23:10:12', '2026-08-27 23:10:12'),
(26, 'languages.default', 'اللغة الافتراضية', 'admin', '2026-08-27 23:10:12', '2026-08-27 23:10:12'),
(27, 'translations.title', 'الترجمة المركزية', 'admin', '2026-08-27 23:10:12', '2026-08-27 23:10:12'),
(28, 'translations.key', 'مفتاح الترجمة', 'admin', '2026-08-27 23:10:12', '2026-08-27 23:10:12'),
(29, 'translations.complete', 'مكتملة', 'admin', '2026-08-27 23:10:12', '2026-08-27 23:10:12'),
(30, 'translations.incomplete', 'ناقصة', 'admin', '2026-08-27 23:10:12', '2026-08-27 23:10:12'),
(31, 'translations.untranslated', 'غير مترجمة', 'admin', '2026-08-27 23:10:12', '2026-08-27 23:10:12'),
(32, 'nav.about', 'صفحة من نحن', 'navigation', '2026-08-27 23:10:12', '2026-08-27 23:10:12'),
(33, 'nav.contact', 'صفحة اتصل بنا', 'navigation', '2026-08-27 23:10:12', '2026-08-27 23:10:12'),
(34, 'nav.privacy', 'صفحة السياسة والخصوصية', 'navigation', '2026-08-27 23:10:12', '2026-08-27 23:10:12');

-- --------------------------------------------------------

--
-- بنية الجدول `trips`
--

CREATE TABLE `trips` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `company_id` bigint(20) UNSIGNED NOT NULL,
  `route_id` bigint(20) UNSIGNED NOT NULL,
  `route_subroute_id` bigint(20) UNSIGNED DEFAULT NULL,
  `bus_id` bigint(20) UNSIGNED NOT NULL,
  `trip_number` varchar(64) NOT NULL,
  `trip_type` varchar(30) NOT NULL DEFAULT 'local',
  `bus_type` varchar(100) DEFAULT NULL,
  `agent_commission_type` enum('percentage','fixed') DEFAULT NULL,
  `agent_commission_value` decimal(12,4) DEFAULT NULL,
  `seat_count` smallint(5) UNSIGNED NOT NULL DEFAULT 0,
  `recurrence_group` varchar(64) DEFAULT NULL,
  `recurrence_index` smallint(5) UNSIGNED DEFAULT NULL,
  `departure_at` datetime NOT NULL,
  `arrival_at` datetime NOT NULL,
  `booking_open_at` datetime DEFAULT NULL,
  `booking_close_at` datetime DEFAULT NULL,
  `status` enum('scheduled','open','boarding','completed','cancelled','expired') NOT NULL DEFAULT 'scheduled',
  `created_by` bigint(20) UNSIGNED DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `trips`
--

INSERT INTO `trips` (`id`, `company_id`, `route_id`, `route_subroute_id`, `bus_id`, `trip_number`, `trip_type`, `bus_type`, `agent_commission_type`, `agent_commission_value`, `seat_count`, `recurrence_group`, `recurrence_index`, `departure_at`, `arrival_at`, `booking_open_at`, `booking_close_at`, `status`, `created_by`, `created_at`, `updated_at`) VALUES
(1, 1, 1, 1, 1, 'NO-1001', 'local', NULL, NULL, NULL, 0, NULL, NULL, '2026-08-27 08:00:00', '2026-08-27 16:00:00', '2026-08-26 19:36:29', '2026-08-27 07:30:00', 'open', NULL, '2026-08-26 19:36:29', '2026-08-26 19:36:29'),
(2, 2, 7, 2, 2, 'TR-000001', 'international', 'VIP', NULL, NULL, 40, 'RG-5A24659939F9', 1, '2026-08-26 22:14:00', '2026-08-27 21:44:00', '2026-08-26 22:04:31', '2026-08-26 21:44:00', 'open', 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(3, 2, 7, 2, 2, 'TR-000002', 'international', 'VIP', NULL, NULL, 40, 'RG-5A24659939F9', 2, '2026-08-27 22:14:00', '2026-08-28 21:44:00', '2026-08-26 22:04:31', '2026-08-27 21:44:00', 'expired', 1, '2026-08-26 22:04:31', '2026-08-27 15:00:42'),
(7, 2, 7, 2, 2, 'TR-000003', 'international', 'VIP', 'percentage', 10.0000, 40, 'RG-CA1AB2652DAD', 1, '2026-08-29 22:14:00', '2026-08-30 21:44:00', '2026-08-27 15:01:49', '2026-08-29 21:44:00', 'open', 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(8, 2, 7, 2, 2, 'TR-000004', 'international', 'VIP', 'percentage', 10.0000, 40, 'RG-CA1AB2652DAD', 2, '2026-08-30 22:14:00', '2026-08-31 21:44:00', '2026-08-27 15:01:49', '2026-08-30 21:44:00', 'open', 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(9, 2, 7, 2, 2, 'TR-000005', 'international', 'VIP', 'percentage', 10.0000, 40, 'RG-CA1AB2652DAD', 3, '2026-08-31 22:14:00', '2026-09-01 21:44:00', '2026-08-27 15:01:49', '2026-08-31 21:44:00', 'open', 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(10, 2, 7, 2, 2, 'TR-000006', 'local', 'normal', 'fixed', 4999.9500, 40, 'RG-CD2770C7ABC3', 1, '2026-09-05 22:14:00', '2026-09-06 21:44:00', '2026-09-05 05:30:41', '2026-09-05 21:44:00', 'open', 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(11, 2, 7, 2, 2, 'TR-000007', 'local', 'normal', 'fixed', 4999.9500, 40, 'RG-CD2770C7ABC3', 2, '2026-09-06 22:14:00', '2026-09-07 21:44:00', '2026-09-05 05:30:41', '2026-09-06 21:44:00', 'open', 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(12, 2, 7, 2, 2, 'TR-000008', 'local', 'normal', 'fixed', 4999.9500, 40, 'RG-CD2770C7ABC3', 3, '2026-09-07 22:14:00', '2026-09-08 21:44:00', '2026-09-05 05:30:41', '2026-09-07 21:44:00', 'open', 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(13, 2, 7, 2, 2, 'TR-000009', 'local', 'normal', 'fixed', 4999.9500, 40, 'RG-CD2770C7ABC3', 4, '2026-09-08 22:14:00', '2026-09-09 21:44:00', '2026-09-05 05:30:41', '2026-09-08 21:44:00', 'open', 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(14, 2, 7, 2, 2, 'TR-000010', 'local', 'normal', 'fixed', 4999.9500, 40, 'RG-CD2770C7ABC3', 5, '2026-09-09 22:14:00', '2026-09-10 21:44:00', '2026-09-05 05:30:41', '2026-09-09 21:44:00', 'open', 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(15, 2, 7, 2, 2, 'TR-000011', 'local', 'normal', 'fixed', 4999.9500, 40, 'RG-CD2770C7ABC3', 6, '2026-09-10 22:14:00', '2026-09-11 21:44:00', '2026-09-05 05:30:41', '2026-09-10 21:44:00', 'open', 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(16, 2, 7, 2, 2, 'TR-000012', 'local', 'normal', 'fixed', 4999.9500, 40, 'RG-CD2770C7ABC3', 7, '2026-09-11 22:14:00', '2026-09-12 21:44:00', '2026-09-05 05:30:41', '2026-09-11 21:44:00', 'open', 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(17, 2, 7, 2, 2, 'TR-000013', 'local', 'normal', 'fixed', 4999.9500, 40, 'RG-CD2770C7ABC3', 8, '2026-09-12 22:14:00', '2026-09-13 21:44:00', '2026-09-05 05:30:41', '2026-09-12 21:44:00', 'open', 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(18, 4, 9, 5, 4, 'TR-000014', 'local', 'normal', 'fixed', 5000.0000, 40, 'RG-14DA1DC21250', 1, '2026-09-06 10:09:00', '2026-09-07 09:39:00', '2026-09-06 07:41:21', '2026-09-06 09:39:00', 'open', 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(19, 4, 9, 5, 4, 'TR-000015', 'local', 'normal', 'fixed', 5000.0000, 40, 'RG-14DA1DC21250', 2, '2026-09-07 10:09:00', '2026-09-08 09:39:00', '2026-09-06 07:41:21', '2026-09-07 09:39:00', 'boarding', 1, '2026-09-06 07:41:21', '2026-12-07 02:21:06'),
(20, 4, 9, 5, 4, 'TR-000016', 'local', 'normal', 'fixed', 5000.0000, 40, 'RG-14DA1DC21250', 3, '2026-09-08 10:09:00', '2026-09-09 09:39:00', '2026-09-06 07:41:21', '2026-09-08 09:39:00', 'open', 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(21, 4, 9, 5, 4, 'TR-000017', 'local', 'normal', 'fixed', 5000.0000, 40, 'RG-14DA1DC21250', 4, '2026-09-09 10:09:00', '2026-09-10 09:39:00', '2026-09-06 07:41:21', '2026-09-09 09:39:00', 'open', 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(22, 4, 9, 5, 4, 'TR-000018', 'local', 'normal', 'fixed', 5000.0000, 40, 'RG-14DA1DC21250', 5, '2026-09-10 10:09:00', '2026-09-11 09:39:00', '2026-09-06 07:41:21', '2026-09-10 09:39:00', 'open', 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(23, 2, 7, 2, 2, 'TR-20261202-007-002', 'international', 'VIP', 'percentage', NULL, 40, NULL, NULL, '2026-12-02 22:14:00', '2026-12-03 21:44:00', '2026-12-02 00:05:51', '2026-12-02 21:44:00', 'open', 1, '2026-12-02 00:05:51', '2026-12-02 00:05:51'),
(24, 2, 7, 2, 2, 'TR-000019', 'international', 'VIP', 'percentage', NULL, 40, 'RG-642CD306F764', 1, '2026-12-03 22:14:00', '2026-12-04 21:44:00', '2026-12-03 17:06:47', '2026-12-03 21:44:00', 'open', 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(25, 2, 7, 2, 2, 'TR-000020', 'international', 'VIP', 'percentage', NULL, 40, 'RG-642CD306F764', 2, '2026-12-05 22:14:00', '2026-12-06 21:44:00', '2026-12-03 17:06:47', '2026-12-05 21:44:00', 'open', 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(26, 2, 7, 2, 2, 'TR-000021', 'international', 'VIP', 'percentage', NULL, 40, 'RG-642CD306F764', 3, '2026-12-06 22:14:00', '2026-12-07 21:44:00', '2026-12-03 17:06:47', '2026-12-06 21:44:00', 'open', 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(27, 2, 7, 2, 2, 'TR-000022', 'international', 'VIP', 'percentage', NULL, 40, 'RG-642CD306F764', 4, '2026-12-07 22:14:00', '2026-12-08 21:44:00', '2026-12-03 17:06:47', '2026-12-07 21:44:00', 'open', 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(28, 2, 7, 2, 2, 'TR-000023', 'international', 'VIP', 'percentage', NULL, 40, 'RG-642CD306F764', 5, '2026-12-08 22:14:00', '2026-12-09 21:44:00', '2026-12-03 17:06:47', '2026-12-08 21:44:00', 'open', 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(29, 2, 7, 2, 2, 'TR-000024', 'international', 'VIP', 'percentage', NULL, 40, 'RG-642CD306F764', 6, '2026-12-09 22:14:00', '2026-12-10 21:44:00', '2026-12-03 17:06:47', '2026-12-09 21:44:00', 'open', 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(30, 2, 7, 2, 2, 'TR-000025', 'international', 'VIP', 'percentage', NULL, 40, 'RG-642CD306F764', 7, '2026-12-10 22:14:00', '2026-12-11 21:44:00', '2026-12-03 17:06:47', '2026-12-10 21:44:00', 'open', 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(31, 2, 7, 2, 2, 'TR-000026', 'international', 'VIP', 'percentage', NULL, 40, 'RG-642CD306F764', 8, '2026-12-12 22:14:00', '2026-12-13 21:44:00', '2026-12-03 17:06:47', '2026-12-12 21:44:00', 'open', 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(32, 2, 7, 2, 2, 'TR-000027', 'international', 'VIP', 'percentage', NULL, 40, 'RG-642CD306F764', 9, '2026-12-13 22:14:00', '2026-12-14 21:44:00', '2026-12-03 17:06:47', '2026-12-13 21:44:00', 'open', 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(33, 2, 7, 2, 2, 'TR-000028', 'international', 'VIP', 'percentage', NULL, 40, 'RG-642CD306F764', 10, '2026-12-14 22:14:00', '2026-12-15 21:44:00', '2026-12-03 17:06:47', '2026-12-14 21:44:00', 'open', 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(34, 2, 7, 2, 2, 'TR-000029', 'international', 'VIP', 'percentage', NULL, 40, 'RG-642CD306F764', 11, '2026-12-15 22:14:00', '2026-12-16 21:44:00', '2026-12-03 17:06:47', '2026-12-15 21:44:00', 'open', 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(35, 2, 7, 2, 2, 'TR-000030', 'international', 'VIP', 'percentage', NULL, 40, 'RG-642CD306F764', 12, '2026-12-16 22:14:00', '2026-12-17 21:44:00', '2026-12-03 17:06:47', '2026-12-16 21:44:00', 'open', 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(36, 2, 7, 2, 2, 'TR-000031', 'international', 'VIP', 'percentage', NULL, 40, 'RG-642CD306F764', 13, '2026-12-17 22:14:00', '2026-12-18 21:44:00', '2026-12-03 17:06:47', '2026-12-17 21:44:00', 'open', 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(37, 2, 7, 2, 2, 'TR-000032', 'international', 'VIP', 'percentage', NULL, 40, 'RG-642CD306F764', 14, '2026-12-19 22:14:00', '2026-12-20 21:44:00', '2026-12-03 17:06:47', '2026-12-19 21:44:00', 'open', 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(38, 2, 7, 2, 2, 'TR-000033', 'international', 'VIP', 'percentage', NULL, 40, 'RG-642CD306F764', 15, '2026-12-20 22:14:00', '2026-12-21 21:44:00', '2026-12-03 17:06:47', '2026-12-20 21:44:00', 'open', 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(39, 2, 7, 2, 2, 'TR-000034', 'international', 'VIP', 'percentage', NULL, 40, 'RG-642CD306F764', 16, '2026-12-21 22:14:00', '2026-12-22 21:44:00', '2026-12-03 17:06:47', '2026-12-21 21:44:00', 'open', 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(40, 2, 7, 2, 2, 'TR-000035', 'international', 'VIP', 'percentage', NULL, 40, 'RG-642CD306F764', 17, '2026-12-22 22:14:00', '2026-12-23 21:44:00', '2026-12-03 17:06:47', '2026-12-22 21:44:00', 'open', 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(41, 2, 7, 2, 2, 'TR-000036', 'international', 'VIP', 'percentage', NULL, 40, 'RG-642CD306F764', 18, '2026-12-23 22:14:00', '2026-12-24 21:44:00', '2026-12-03 17:06:47', '2026-12-23 21:44:00', 'open', 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(42, 2, 7, 2, 2, 'TR-000037', 'international', 'VIP', 'percentage', NULL, 40, 'RG-642CD306F764', 19, '2026-12-24 22:14:00', '2026-12-25 21:44:00', '2026-12-03 17:06:47', '2026-12-24 21:44:00', 'open', 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47');

-- --------------------------------------------------------

--
-- بنية الجدول `trip_display_settings`
--

CREATE TABLE `trip_display_settings` (
  `id` tinyint(3) UNSIGNED NOT NULL,
  `show_company_cost` tinyint(1) NOT NULL DEFAULT 0,
  `show_available_seats` tinyint(1) NOT NULL DEFAULT 1,
  `show_bookings_button` tinyint(1) NOT NULL DEFAULT 1,
  `show_agent_commission` tinyint(1) NOT NULL DEFAULT 1,
  `show_price_change_badge` tinyint(1) NOT NULL DEFAULT 0,
  `updated_by` bigint(20) UNSIGNED DEFAULT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `allow_agent_payment` tinyint(1) NOT NULL DEFAULT 1,
  `allow_company_payment` tinyint(1) NOT NULL DEFAULT 1,
  `allow_bank_transfer` tinyint(1) NOT NULL DEFAULT 1
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `trip_display_settings`
--

INSERT INTO `trip_display_settings` (`id`, `show_company_cost`, `show_available_seats`, `show_bookings_button`, `show_agent_commission`, `show_price_change_badge`, `updated_by`, `updated_at`, `allow_agent_payment`, `allow_company_payment`, `allow_bank_transfer`) VALUES
(1, 0, 1, 1, 1, 0, 1, '2026-08-26 21:56:15', 1, 1, 1);

-- --------------------------------------------------------

--
-- بنية الجدول `trip_price_change_logs`
--

CREATE TABLE `trip_price_change_logs` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `trip_id` bigint(20) UNSIGNED NOT NULL,
  `route_segment_id` bigint(20) UNSIGNED NOT NULL,
  `currency_id` bigint(20) UNSIGNED NOT NULL,
  `previous_amount` decimal(14,2) NOT NULL,
  `current_amount` decimal(14,2) NOT NULL,
  `change_type` enum('increase','decrease') NOT NULL,
  `changed_by` bigint(20) UNSIGNED DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- بنية الجدول `trip_reviews`
--

CREATE TABLE `trip_reviews` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `trip_id` bigint(20) UNSIGNED NOT NULL,
  `booking_id` bigint(20) UNSIGNED NOT NULL,
  `customer_id` bigint(20) UNSIGNED NOT NULL,
  `rating` tinyint(3) UNSIGNED NOT NULL,
  `company_rating` tinyint(3) UNSIGNED DEFAULT NULL,
  `agent_rating` tinyint(3) UNSIGNED DEFAULT NULL,
  `recommendation` tinyint(1) NOT NULL DEFAULT 1,
  `comment` varchar(1000) DEFAULT NULL,
  `status` enum('published','hidden') NOT NULL DEFAULT 'published',
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- بنية الجدول `trip_seat_inventory`
--

CREATE TABLE `trip_seat_inventory` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `trip_id` bigint(20) UNSIGNED NOT NULL,
  `bus_seat_id` bigint(20) UNSIGNED NOT NULL,
  `is_available` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `trip_seat_inventory`
--

INSERT INTO `trip_seat_inventory` (`id`, `trip_id`, `bus_seat_id`, `is_available`, `created_at`, `updated_at`) VALUES
(1, 1, 1, 1, '2026-08-26 19:36:29', '2026-08-26 19:36:29'),
(2, 1, 2, 1, '2026-08-26 19:36:29', '2026-08-26 19:36:29'),
(3, 1, 3, 1, '2026-08-26 19:36:29', '2026-08-26 19:36:29'),
(4, 1, 4, 1, '2026-08-26 19:36:29', '2026-08-26 19:36:29'),
(5, 1, 5, 1, '2026-08-26 19:36:29', '2026-08-26 19:36:29'),
(6, 1, 6, 1, '2026-08-26 19:36:29', '2026-08-26 19:36:29'),
(7, 1, 7, 1, '2026-08-26 19:36:29', '2026-08-26 19:36:29'),
(8, 1, 8, 1, '2026-08-26 19:36:29', '2026-08-26 19:36:29'),
(9, 1, 9, 1, '2026-08-26 19:36:29', '2026-08-26 19:36:29'),
(10, 1, 10, 1, '2026-08-26 19:36:29', '2026-08-26 19:36:29'),
(11, 1, 11, 1, '2026-08-26 19:36:29', '2026-08-26 19:36:29'),
(12, 1, 12, 1, '2026-08-26 19:36:29', '2026-08-26 19:36:29'),
(13, 1, 13, 1, '2026-08-26 19:36:29', '2026-08-26 19:36:29'),
(14, 1, 14, 1, '2026-08-26 19:36:29', '2026-08-26 19:36:29'),
(15, 1, 15, 1, '2026-08-26 19:36:29', '2026-08-26 19:36:29'),
(16, 1, 16, 1, '2026-08-26 19:36:29', '2026-08-26 19:36:29'),
(17, 1, 17, 1, '2026-08-26 19:36:29', '2026-08-26 19:36:29'),
(18, 1, 18, 1, '2026-08-26 19:36:29', '2026-08-26 19:36:29'),
(19, 1, 19, 1, '2026-08-26 19:36:29', '2026-08-26 19:36:29'),
(20, 1, 20, 1, '2026-08-26 19:36:29', '2026-08-26 19:36:29'),
(32, 2, 32, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(33, 2, 33, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(34, 2, 34, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(35, 2, 35, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(36, 2, 36, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(37, 2, 37, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(38, 2, 38, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(39, 2, 39, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(40, 2, 40, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(41, 2, 41, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(42, 2, 42, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(43, 2, 43, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(44, 2, 44, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(45, 2, 45, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(46, 2, 46, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(47, 2, 47, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(48, 2, 48, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(49, 2, 49, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(50, 2, 50, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(51, 2, 51, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(52, 2, 52, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(53, 2, 53, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(54, 2, 54, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(55, 2, 55, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(56, 2, 56, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(57, 2, 57, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(58, 2, 58, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(59, 2, 59, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(60, 2, 60, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(61, 2, 61, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(62, 2, 62, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(63, 2, 63, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(64, 2, 64, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(65, 2, 65, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(66, 2, 66, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(67, 2, 67, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(68, 2, 68, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(69, 2, 69, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(70, 2, 70, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(71, 2, 71, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(95, 3, 32, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(96, 3, 33, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(97, 3, 34, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(98, 3, 35, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(99, 3, 36, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(100, 3, 37, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(101, 3, 38, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(102, 3, 39, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(103, 3, 40, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(104, 3, 41, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(105, 3, 42, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(106, 3, 43, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(107, 3, 44, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(108, 3, 45, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(109, 3, 46, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(110, 3, 47, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(111, 3, 48, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(112, 3, 49, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(113, 3, 50, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(114, 3, 51, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(115, 3, 52, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(116, 3, 53, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(117, 3, 54, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(118, 3, 55, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(119, 3, 56, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(120, 3, 57, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(121, 3, 58, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(122, 3, 59, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(123, 3, 60, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(124, 3, 61, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(125, 3, 62, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(126, 3, 63, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(127, 3, 64, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(128, 3, 65, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(129, 3, 66, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(130, 3, 67, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(131, 3, 68, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(132, 3, 69, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(133, 3, 70, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(134, 3, 71, 1, '2026-08-26 22:04:31', '2026-08-26 22:04:31'),
(167, 7, 32, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(168, 7, 33, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(169, 7, 34, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(170, 7, 35, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(171, 7, 36, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(172, 7, 37, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(173, 7, 38, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(174, 7, 39, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(175, 7, 40, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(176, 7, 41, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(177, 7, 42, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(178, 7, 43, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(179, 7, 44, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(180, 7, 45, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(181, 7, 46, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(182, 7, 47, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(183, 7, 48, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(184, 7, 49, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(185, 7, 50, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(186, 7, 51, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(187, 7, 52, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(188, 7, 53, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(189, 7, 54, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(190, 7, 55, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(191, 7, 56, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(192, 7, 57, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(193, 7, 58, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(194, 7, 59, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(195, 7, 60, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(196, 7, 61, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(197, 7, 62, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(198, 7, 63, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(199, 7, 64, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(200, 7, 65, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(201, 7, 66, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(202, 7, 67, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(203, 7, 68, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(204, 7, 69, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(205, 7, 70, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(206, 7, 71, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(230, 8, 32, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(231, 8, 33, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(232, 8, 34, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(233, 8, 35, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(234, 8, 36, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(235, 8, 37, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(236, 8, 38, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(237, 8, 39, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(238, 8, 40, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(239, 8, 41, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(240, 8, 42, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(241, 8, 43, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(242, 8, 44, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(243, 8, 45, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(244, 8, 46, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(245, 8, 47, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(246, 8, 48, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(247, 8, 49, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(248, 8, 50, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(249, 8, 51, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(250, 8, 52, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(251, 8, 53, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(252, 8, 54, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(253, 8, 55, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(254, 8, 56, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(255, 8, 57, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(256, 8, 58, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(257, 8, 59, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(258, 8, 60, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(259, 8, 61, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(260, 8, 62, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(261, 8, 63, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(262, 8, 64, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(263, 8, 65, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(264, 8, 66, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(265, 8, 67, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(266, 8, 68, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(267, 8, 69, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(268, 8, 70, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(269, 8, 71, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(293, 9, 32, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(294, 9, 33, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(295, 9, 34, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(296, 9, 35, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(297, 9, 36, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(298, 9, 37, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(299, 9, 38, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(300, 9, 39, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(301, 9, 40, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(302, 9, 41, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(303, 9, 42, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(304, 9, 43, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(305, 9, 44, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(306, 9, 45, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(307, 9, 46, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(308, 9, 47, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(309, 9, 48, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(310, 9, 49, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(311, 9, 50, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(312, 9, 51, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(313, 9, 52, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(314, 9, 53, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(315, 9, 54, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(316, 9, 55, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(317, 9, 56, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(318, 9, 57, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(319, 9, 58, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(320, 9, 59, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(321, 9, 60, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(322, 9, 61, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(323, 9, 62, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(324, 9, 63, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(325, 9, 64, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(326, 9, 65, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(327, 9, 66, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(328, 9, 67, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(329, 9, 68, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(330, 9, 69, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(331, 9, 70, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(332, 9, 71, 1, '2026-08-27 15:01:49', '2026-08-27 15:01:49'),
(333, 10, 32, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(334, 10, 33, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(335, 10, 34, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(336, 10, 35, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(337, 10, 36, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(338, 10, 37, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(339, 10, 38, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(340, 10, 39, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(341, 10, 40, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(342, 10, 41, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(343, 10, 42, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(344, 10, 43, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(345, 10, 44, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(346, 10, 45, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(347, 10, 46, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(348, 10, 47, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(349, 10, 48, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(350, 10, 49, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(351, 10, 50, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(352, 10, 51, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(353, 10, 52, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(354, 10, 53, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(355, 10, 54, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(356, 10, 55, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(357, 10, 56, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(358, 10, 57, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(359, 10, 58, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(360, 10, 59, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(361, 10, 60, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(362, 10, 61, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(363, 10, 62, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(364, 10, 63, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(365, 10, 64, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(366, 10, 65, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(367, 10, 66, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(368, 10, 67, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(369, 10, 68, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(370, 10, 69, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(371, 10, 70, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(372, 10, 71, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(396, 11, 32, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(397, 11, 33, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(398, 11, 34, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(399, 11, 35, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(400, 11, 36, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(401, 11, 37, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(402, 11, 38, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(403, 11, 39, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(404, 11, 40, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(405, 11, 41, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(406, 11, 42, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(407, 11, 43, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(408, 11, 44, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(409, 11, 45, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(410, 11, 46, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(411, 11, 47, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(412, 11, 48, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(413, 11, 49, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(414, 11, 50, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(415, 11, 51, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(416, 11, 52, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(417, 11, 53, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(418, 11, 54, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(419, 11, 55, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(420, 11, 56, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(421, 11, 57, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(422, 11, 58, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(423, 11, 59, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(424, 11, 60, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(425, 11, 61, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(426, 11, 62, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(427, 11, 63, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(428, 11, 64, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(429, 11, 65, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(430, 11, 66, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(431, 11, 67, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(432, 11, 68, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(433, 11, 69, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(434, 11, 70, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(435, 11, 71, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(459, 12, 32, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(460, 12, 33, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(461, 12, 34, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(462, 12, 35, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(463, 12, 36, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(464, 12, 37, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(465, 12, 38, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(466, 12, 39, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(467, 12, 40, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(468, 12, 41, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(469, 12, 42, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(470, 12, 43, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(471, 12, 44, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(472, 12, 45, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(473, 12, 46, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(474, 12, 47, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(475, 12, 48, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(476, 12, 49, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(477, 12, 50, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(478, 12, 51, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(479, 12, 52, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(480, 12, 53, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(481, 12, 54, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(482, 12, 55, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(483, 12, 56, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(484, 12, 57, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(485, 12, 58, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(486, 12, 59, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(487, 12, 60, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(488, 12, 61, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(489, 12, 62, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(490, 12, 63, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(491, 12, 64, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(492, 12, 65, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(493, 12, 66, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(494, 12, 67, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(495, 12, 68, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(496, 12, 69, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(497, 12, 70, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(498, 12, 71, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(522, 13, 32, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(523, 13, 33, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(524, 13, 34, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(525, 13, 35, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(526, 13, 36, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(527, 13, 37, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(528, 13, 38, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(529, 13, 39, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(530, 13, 40, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(531, 13, 41, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(532, 13, 42, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(533, 13, 43, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(534, 13, 44, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(535, 13, 45, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(536, 13, 46, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(537, 13, 47, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(538, 13, 48, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(539, 13, 49, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(540, 13, 50, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(541, 13, 51, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(542, 13, 52, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(543, 13, 53, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(544, 13, 54, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(545, 13, 55, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(546, 13, 56, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(547, 13, 57, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(548, 13, 58, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(549, 13, 59, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(550, 13, 60, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(551, 13, 61, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(552, 13, 62, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(553, 13, 63, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(554, 13, 64, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(555, 13, 65, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(556, 13, 66, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(557, 13, 67, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(558, 13, 68, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(559, 13, 69, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(560, 13, 70, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(561, 13, 71, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(585, 14, 32, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(586, 14, 33, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(587, 14, 34, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(588, 14, 35, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(589, 14, 36, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(590, 14, 37, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(591, 14, 38, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(592, 14, 39, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(593, 14, 40, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(594, 14, 41, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(595, 14, 42, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(596, 14, 43, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(597, 14, 44, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(598, 14, 45, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(599, 14, 46, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(600, 14, 47, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(601, 14, 48, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(602, 14, 49, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(603, 14, 50, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(604, 14, 51, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(605, 14, 52, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(606, 14, 53, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(607, 14, 54, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(608, 14, 55, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(609, 14, 56, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(610, 14, 57, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(611, 14, 58, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(612, 14, 59, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(613, 14, 60, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(614, 14, 61, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(615, 14, 62, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(616, 14, 63, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(617, 14, 64, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(618, 14, 65, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(619, 14, 66, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(620, 14, 67, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(621, 14, 68, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(622, 14, 69, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(623, 14, 70, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(624, 14, 71, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(648, 15, 32, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(649, 15, 33, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(650, 15, 34, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(651, 15, 35, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(652, 15, 36, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(653, 15, 37, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(654, 15, 38, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(655, 15, 39, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(656, 15, 40, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(657, 15, 41, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(658, 15, 42, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(659, 15, 43, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(660, 15, 44, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(661, 15, 45, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(662, 15, 46, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(663, 15, 47, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(664, 15, 48, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(665, 15, 49, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(666, 15, 50, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(667, 15, 51, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(668, 15, 52, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(669, 15, 53, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(670, 15, 54, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(671, 15, 55, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(672, 15, 56, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(673, 15, 57, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(674, 15, 58, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(675, 15, 59, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(676, 15, 60, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(677, 15, 61, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(678, 15, 62, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(679, 15, 63, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(680, 15, 64, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(681, 15, 65, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(682, 15, 66, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(683, 15, 67, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(684, 15, 68, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(685, 15, 69, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(686, 15, 70, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(687, 15, 71, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(711, 16, 32, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(712, 16, 33, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(713, 16, 34, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(714, 16, 35, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(715, 16, 36, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(716, 16, 37, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(717, 16, 38, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(718, 16, 39, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(719, 16, 40, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(720, 16, 41, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(721, 16, 42, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(722, 16, 43, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(723, 16, 44, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(724, 16, 45, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(725, 16, 46, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(726, 16, 47, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(727, 16, 48, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(728, 16, 49, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(729, 16, 50, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(730, 16, 51, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(731, 16, 52, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(732, 16, 53, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(733, 16, 54, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(734, 16, 55, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(735, 16, 56, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(736, 16, 57, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(737, 16, 58, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(738, 16, 59, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(739, 16, 60, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(740, 16, 61, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(741, 16, 62, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(742, 16, 63, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(743, 16, 64, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(744, 16, 65, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(745, 16, 66, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(746, 16, 67, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(747, 16, 68, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(748, 16, 69, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(749, 16, 70, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(750, 16, 71, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(774, 17, 32, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(775, 17, 33, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(776, 17, 34, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(777, 17, 35, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(778, 17, 36, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(779, 17, 37, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(780, 17, 38, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(781, 17, 39, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(782, 17, 40, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(783, 17, 41, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(784, 17, 42, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(785, 17, 43, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(786, 17, 44, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(787, 17, 45, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(788, 17, 46, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(789, 17, 47, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(790, 17, 48, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(791, 17, 49, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(792, 17, 50, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(793, 17, 51, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(794, 17, 52, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(795, 17, 53, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(796, 17, 54, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(797, 17, 55, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(798, 17, 56, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(799, 17, 57, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(800, 17, 58, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(801, 17, 59, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(802, 17, 60, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(803, 17, 61, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(804, 17, 62, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(805, 17, 63, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(806, 17, 64, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(807, 17, 65, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(808, 17, 66, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(809, 17, 67, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(810, 17, 68, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(811, 17, 69, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(812, 17, 70, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(813, 17, 71, 1, '2026-09-05 05:30:41', '2026-09-05 05:30:41'),
(814, 18, 74, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(815, 18, 75, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(816, 18, 76, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(817, 18, 77, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(818, 18, 78, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(819, 18, 79, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(820, 18, 80, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(821, 18, 81, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(822, 18, 82, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(823, 18, 83, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(824, 18, 84, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(825, 18, 85, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(826, 18, 86, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(827, 18, 87, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(828, 18, 88, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(829, 18, 89, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(830, 18, 90, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(831, 18, 91, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(832, 18, 92, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(833, 18, 93, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(834, 18, 94, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(835, 18, 95, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(836, 18, 96, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(837, 18, 97, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(838, 18, 98, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(839, 18, 99, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(840, 18, 100, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(841, 18, 101, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(842, 18, 102, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(843, 18, 103, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(844, 18, 104, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(845, 18, 105, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(846, 18, 106, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(847, 18, 107, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(848, 18, 108, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(849, 18, 109, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(850, 18, 110, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(851, 18, 111, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(852, 18, 112, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(853, 18, 113, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(877, 19, 74, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(878, 19, 75, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(879, 19, 76, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(880, 19, 77, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(881, 19, 78, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(882, 19, 79, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(883, 19, 80, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(884, 19, 81, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(885, 19, 82, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(886, 19, 83, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(887, 19, 84, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(888, 19, 85, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(889, 19, 86, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(890, 19, 87, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(891, 19, 88, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(892, 19, 89, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(893, 19, 90, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(894, 19, 91, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(895, 19, 92, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(896, 19, 93, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(897, 19, 94, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(898, 19, 95, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(899, 19, 96, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(900, 19, 97, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(901, 19, 98, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(902, 19, 99, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(903, 19, 100, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(904, 19, 101, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(905, 19, 102, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(906, 19, 103, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(907, 19, 104, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(908, 19, 105, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(909, 19, 106, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(910, 19, 107, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(911, 19, 108, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(912, 19, 109, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(913, 19, 110, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(914, 19, 111, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(915, 19, 112, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(916, 19, 113, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(940, 20, 74, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(941, 20, 75, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(942, 20, 76, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(943, 20, 77, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(944, 20, 78, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(945, 20, 79, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(946, 20, 80, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(947, 20, 81, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(948, 20, 82, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(949, 20, 83, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(950, 20, 84, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(951, 20, 85, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(952, 20, 86, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(953, 20, 87, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(954, 20, 88, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(955, 20, 89, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(956, 20, 90, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(957, 20, 91, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(958, 20, 92, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(959, 20, 93, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(960, 20, 94, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(961, 20, 95, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(962, 20, 96, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(963, 20, 97, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(964, 20, 98, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(965, 20, 99, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(966, 20, 100, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(967, 20, 101, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(968, 20, 102, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(969, 20, 103, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(970, 20, 104, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(971, 20, 105, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(972, 20, 106, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(973, 20, 107, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(974, 20, 108, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(975, 20, 109, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(976, 20, 110, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(977, 20, 111, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(978, 20, 112, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(979, 20, 113, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1003, 21, 74, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1004, 21, 75, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1005, 21, 76, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1006, 21, 77, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1007, 21, 78, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1008, 21, 79, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1009, 21, 80, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1010, 21, 81, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1011, 21, 82, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1012, 21, 83, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1013, 21, 84, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1014, 21, 85, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1015, 21, 86, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1016, 21, 87, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1017, 21, 88, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1018, 21, 89, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1019, 21, 90, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1020, 21, 91, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1021, 21, 92, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1022, 21, 93, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1023, 21, 94, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1024, 21, 95, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1025, 21, 96, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1026, 21, 97, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1027, 21, 98, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1028, 21, 99, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1029, 21, 100, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1030, 21, 101, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1031, 21, 102, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1032, 21, 103, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1033, 21, 104, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1034, 21, 105, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1035, 21, 106, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1036, 21, 107, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1037, 21, 108, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1038, 21, 109, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1039, 21, 110, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1040, 21, 111, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1041, 21, 112, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1042, 21, 113, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1066, 22, 74, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1067, 22, 75, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1068, 22, 76, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1069, 22, 77, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1070, 22, 78, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1071, 22, 79, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1072, 22, 80, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1073, 22, 81, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1074, 22, 82, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1075, 22, 83, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1076, 22, 84, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1077, 22, 85, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1078, 22, 86, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1079, 22, 87, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1080, 22, 88, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1081, 22, 89, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1082, 22, 90, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1083, 22, 91, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1084, 22, 92, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1085, 22, 93, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1086, 22, 94, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1087, 22, 95, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1088, 22, 96, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1089, 22, 97, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1090, 22, 98, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1091, 22, 99, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1092, 22, 100, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1093, 22, 101, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1094, 22, 102, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1095, 22, 103, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1096, 22, 104, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1097, 22, 105, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1098, 22, 106, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1099, 22, 107, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1100, 22, 108, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1101, 22, 109, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1102, 22, 110, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1103, 22, 111, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1104, 22, 112, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1105, 22, 113, 1, '2026-09-06 07:41:21', '2026-09-06 07:41:21'),
(1106, 23, 32, 1, '2026-12-02 00:05:51', '2026-12-02 00:05:51'),
(1107, 23, 33, 1, '2026-12-02 00:05:51', '2026-12-02 00:05:51'),
(1108, 23, 34, 1, '2026-12-02 00:05:51', '2026-12-02 00:05:51'),
(1109, 23, 35, 1, '2026-12-02 00:05:51', '2026-12-02 00:05:51'),
(1110, 23, 36, 1, '2026-12-02 00:05:51', '2026-12-02 00:05:51'),
(1111, 23, 37, 1, '2026-12-02 00:05:51', '2026-12-02 00:05:51'),
(1112, 23, 38, 1, '2026-12-02 00:05:51', '2026-12-02 00:05:51'),
(1113, 23, 39, 1, '2026-12-02 00:05:51', '2026-12-02 00:05:51'),
(1114, 23, 40, 1, '2026-12-02 00:05:51', '2026-12-02 00:05:51'),
(1115, 23, 41, 1, '2026-12-02 00:05:51', '2026-12-02 00:05:51'),
(1116, 23, 42, 1, '2026-12-02 00:05:51', '2026-12-02 00:05:51'),
(1117, 23, 43, 1, '2026-12-02 00:05:51', '2026-12-02 00:05:51'),
(1118, 23, 44, 1, '2026-12-02 00:05:51', '2026-12-02 00:05:51'),
(1119, 23, 45, 1, '2026-12-02 00:05:51', '2026-12-02 00:05:51'),
(1120, 23, 46, 1, '2026-12-02 00:05:51', '2026-12-02 00:05:51'),
(1121, 23, 47, 1, '2026-12-02 00:05:51', '2026-12-02 00:05:51'),
(1122, 23, 48, 1, '2026-12-02 00:05:51', '2026-12-02 00:05:51'),
(1123, 23, 49, 1, '2026-12-02 00:05:51', '2026-12-02 00:05:51'),
(1124, 23, 50, 1, '2026-12-02 00:05:51', '2026-12-02 00:05:51'),
(1125, 23, 51, 1, '2026-12-02 00:05:51', '2026-12-02 00:05:51'),
(1126, 23, 52, 1, '2026-12-02 00:05:51', '2026-12-02 00:05:51'),
(1127, 23, 53, 1, '2026-12-02 00:05:51', '2026-12-02 00:05:51'),
(1128, 23, 54, 1, '2026-12-02 00:05:51', '2026-12-02 00:05:51'),
(1129, 23, 55, 1, '2026-12-02 00:05:51', '2026-12-02 00:05:51'),
(1130, 23, 56, 1, '2026-12-02 00:05:51', '2026-12-02 00:05:51'),
(1131, 23, 57, 1, '2026-12-02 00:05:51', '2026-12-02 00:05:51'),
(1132, 23, 58, 1, '2026-12-02 00:05:51', '2026-12-02 00:05:51'),
(1133, 23, 59, 1, '2026-12-02 00:05:51', '2026-12-02 00:05:51'),
(1134, 23, 60, 1, '2026-12-02 00:05:51', '2026-12-02 00:05:51'),
(1135, 23, 61, 1, '2026-12-02 00:05:51', '2026-12-02 00:05:51'),
(1136, 23, 62, 1, '2026-12-02 00:05:51', '2026-12-02 00:05:51'),
(1137, 23, 63, 1, '2026-12-02 00:05:51', '2026-12-02 00:05:51'),
(1138, 23, 64, 1, '2026-12-02 00:05:51', '2026-12-02 00:05:51'),
(1139, 23, 65, 1, '2026-12-02 00:05:51', '2026-12-02 00:05:51'),
(1140, 23, 66, 1, '2026-12-02 00:05:51', '2026-12-02 00:05:51'),
(1141, 23, 67, 1, '2026-12-02 00:05:51', '2026-12-02 00:05:51'),
(1142, 23, 68, 1, '2026-12-02 00:05:51', '2026-12-02 00:05:51'),
(1143, 23, 69, 1, '2026-12-02 00:05:51', '2026-12-02 00:05:51'),
(1144, 23, 70, 1, '2026-12-02 00:05:51', '2026-12-02 00:05:51'),
(1145, 23, 71, 1, '2026-12-02 00:05:51', '2026-12-02 00:05:51'),
(1146, 24, 32, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1147, 24, 33, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1148, 24, 34, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1149, 24, 35, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1150, 24, 36, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1151, 24, 37, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1152, 24, 38, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1153, 24, 39, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1154, 24, 40, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1155, 24, 41, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1156, 24, 42, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1157, 24, 43, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1158, 24, 44, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1159, 24, 45, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1160, 24, 46, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1161, 24, 47, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1162, 24, 48, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1163, 24, 49, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1164, 24, 50, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1165, 24, 51, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1166, 24, 52, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1167, 24, 53, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1168, 24, 54, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1169, 24, 55, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1170, 24, 56, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47');
INSERT INTO `trip_seat_inventory` (`id`, `trip_id`, `bus_seat_id`, `is_available`, `created_at`, `updated_at`) VALUES
(1171, 24, 57, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1172, 24, 58, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1173, 24, 59, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1174, 24, 60, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1175, 24, 61, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1176, 24, 62, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1177, 24, 63, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1178, 24, 64, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1179, 24, 65, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1180, 24, 66, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1181, 24, 67, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1182, 24, 68, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1183, 24, 69, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1184, 24, 70, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1185, 24, 71, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1209, 25, 32, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1210, 25, 33, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1211, 25, 34, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1212, 25, 35, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1213, 25, 36, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1214, 25, 37, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1215, 25, 38, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1216, 25, 39, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1217, 25, 40, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1218, 25, 41, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1219, 25, 42, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1220, 25, 43, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1221, 25, 44, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1222, 25, 45, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1223, 25, 46, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1224, 25, 47, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1225, 25, 48, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1226, 25, 49, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1227, 25, 50, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1228, 25, 51, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1229, 25, 52, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1230, 25, 53, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1231, 25, 54, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1232, 25, 55, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1233, 25, 56, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1234, 25, 57, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1235, 25, 58, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1236, 25, 59, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1237, 25, 60, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1238, 25, 61, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1239, 25, 62, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1240, 25, 63, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1241, 25, 64, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1242, 25, 65, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1243, 25, 66, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1244, 25, 67, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1245, 25, 68, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1246, 25, 69, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1247, 25, 70, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1248, 25, 71, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1272, 26, 32, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1273, 26, 33, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1274, 26, 34, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1275, 26, 35, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1276, 26, 36, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1277, 26, 37, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1278, 26, 38, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1279, 26, 39, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1280, 26, 40, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1281, 26, 41, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1282, 26, 42, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1283, 26, 43, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1284, 26, 44, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1285, 26, 45, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1286, 26, 46, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1287, 26, 47, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1288, 26, 48, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1289, 26, 49, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1290, 26, 50, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1291, 26, 51, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1292, 26, 52, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1293, 26, 53, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1294, 26, 54, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1295, 26, 55, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1296, 26, 56, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1297, 26, 57, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1298, 26, 58, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1299, 26, 59, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1300, 26, 60, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1301, 26, 61, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1302, 26, 62, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1303, 26, 63, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1304, 26, 64, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1305, 26, 65, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1306, 26, 66, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1307, 26, 67, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1308, 26, 68, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1309, 26, 69, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1310, 26, 70, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1311, 26, 71, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1335, 27, 32, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1336, 27, 33, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1337, 27, 34, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1338, 27, 35, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1339, 27, 36, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1340, 27, 37, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1341, 27, 38, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1342, 27, 39, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1343, 27, 40, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1344, 27, 41, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1345, 27, 42, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1346, 27, 43, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1347, 27, 44, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1348, 27, 45, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1349, 27, 46, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1350, 27, 47, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1351, 27, 48, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1352, 27, 49, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1353, 27, 50, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1354, 27, 51, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1355, 27, 52, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1356, 27, 53, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1357, 27, 54, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1358, 27, 55, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1359, 27, 56, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1360, 27, 57, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1361, 27, 58, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1362, 27, 59, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1363, 27, 60, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1364, 27, 61, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1365, 27, 62, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1366, 27, 63, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1367, 27, 64, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1368, 27, 65, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1369, 27, 66, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1370, 27, 67, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1371, 27, 68, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1372, 27, 69, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1373, 27, 70, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1374, 27, 71, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1398, 28, 32, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1399, 28, 33, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1400, 28, 34, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1401, 28, 35, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1402, 28, 36, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1403, 28, 37, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1404, 28, 38, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1405, 28, 39, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1406, 28, 40, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1407, 28, 41, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1408, 28, 42, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1409, 28, 43, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1410, 28, 44, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1411, 28, 45, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1412, 28, 46, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1413, 28, 47, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1414, 28, 48, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1415, 28, 49, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1416, 28, 50, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1417, 28, 51, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1418, 28, 52, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1419, 28, 53, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1420, 28, 54, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1421, 28, 55, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1422, 28, 56, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1423, 28, 57, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1424, 28, 58, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1425, 28, 59, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1426, 28, 60, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1427, 28, 61, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1428, 28, 62, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1429, 28, 63, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1430, 28, 64, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1431, 28, 65, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1432, 28, 66, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1433, 28, 67, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1434, 28, 68, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1435, 28, 69, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1436, 28, 70, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1437, 28, 71, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1461, 29, 32, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1462, 29, 33, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1463, 29, 34, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1464, 29, 35, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1465, 29, 36, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1466, 29, 37, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1467, 29, 38, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1468, 29, 39, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1469, 29, 40, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1470, 29, 41, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1471, 29, 42, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1472, 29, 43, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1473, 29, 44, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1474, 29, 45, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1475, 29, 46, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1476, 29, 47, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1477, 29, 48, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1478, 29, 49, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1479, 29, 50, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1480, 29, 51, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1481, 29, 52, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1482, 29, 53, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1483, 29, 54, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1484, 29, 55, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1485, 29, 56, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1486, 29, 57, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1487, 29, 58, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1488, 29, 59, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1489, 29, 60, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1490, 29, 61, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1491, 29, 62, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1492, 29, 63, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1493, 29, 64, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1494, 29, 65, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1495, 29, 66, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1496, 29, 67, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1497, 29, 68, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1498, 29, 69, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1499, 29, 70, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1500, 29, 71, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1524, 30, 32, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1525, 30, 33, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1526, 30, 34, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1527, 30, 35, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1528, 30, 36, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1529, 30, 37, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1530, 30, 38, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1531, 30, 39, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1532, 30, 40, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1533, 30, 41, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1534, 30, 42, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1535, 30, 43, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1536, 30, 44, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1537, 30, 45, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1538, 30, 46, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1539, 30, 47, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1540, 30, 48, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1541, 30, 49, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1542, 30, 50, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1543, 30, 51, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1544, 30, 52, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1545, 30, 53, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1546, 30, 54, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1547, 30, 55, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1548, 30, 56, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1549, 30, 57, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1550, 30, 58, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1551, 30, 59, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1552, 30, 60, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1553, 30, 61, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1554, 30, 62, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1555, 30, 63, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1556, 30, 64, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1557, 30, 65, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1558, 30, 66, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1559, 30, 67, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1560, 30, 68, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1561, 30, 69, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1562, 30, 70, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1563, 30, 71, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1587, 31, 32, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1588, 31, 33, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1589, 31, 34, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1590, 31, 35, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1591, 31, 36, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1592, 31, 37, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1593, 31, 38, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1594, 31, 39, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1595, 31, 40, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1596, 31, 41, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1597, 31, 42, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1598, 31, 43, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1599, 31, 44, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1600, 31, 45, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1601, 31, 46, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1602, 31, 47, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1603, 31, 48, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1604, 31, 49, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1605, 31, 50, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1606, 31, 51, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1607, 31, 52, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1608, 31, 53, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1609, 31, 54, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1610, 31, 55, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1611, 31, 56, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1612, 31, 57, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1613, 31, 58, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1614, 31, 59, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1615, 31, 60, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1616, 31, 61, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1617, 31, 62, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1618, 31, 63, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1619, 31, 64, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1620, 31, 65, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1621, 31, 66, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1622, 31, 67, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1623, 31, 68, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1624, 31, 69, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1625, 31, 70, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1626, 31, 71, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1650, 32, 32, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1651, 32, 33, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1652, 32, 34, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1653, 32, 35, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1654, 32, 36, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1655, 32, 37, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1656, 32, 38, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1657, 32, 39, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1658, 32, 40, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1659, 32, 41, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1660, 32, 42, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1661, 32, 43, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1662, 32, 44, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1663, 32, 45, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1664, 32, 46, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1665, 32, 47, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1666, 32, 48, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1667, 32, 49, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1668, 32, 50, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1669, 32, 51, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1670, 32, 52, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1671, 32, 53, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1672, 32, 54, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1673, 32, 55, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1674, 32, 56, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1675, 32, 57, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1676, 32, 58, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1677, 32, 59, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1678, 32, 60, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1679, 32, 61, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1680, 32, 62, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1681, 32, 63, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1682, 32, 64, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1683, 32, 65, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1684, 32, 66, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1685, 32, 67, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1686, 32, 68, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1687, 32, 69, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1688, 32, 70, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1689, 32, 71, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1713, 33, 32, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1714, 33, 33, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1715, 33, 34, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1716, 33, 35, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1717, 33, 36, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1718, 33, 37, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1719, 33, 38, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1720, 33, 39, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1721, 33, 40, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1722, 33, 41, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1723, 33, 42, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1724, 33, 43, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1725, 33, 44, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1726, 33, 45, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1727, 33, 46, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1728, 33, 47, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1729, 33, 48, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1730, 33, 49, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1731, 33, 50, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1732, 33, 51, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1733, 33, 52, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1734, 33, 53, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1735, 33, 54, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1736, 33, 55, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1737, 33, 56, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1738, 33, 57, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1739, 33, 58, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1740, 33, 59, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1741, 33, 60, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1742, 33, 61, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1743, 33, 62, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1744, 33, 63, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1745, 33, 64, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1746, 33, 65, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1747, 33, 66, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1748, 33, 67, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1749, 33, 68, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1750, 33, 69, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1751, 33, 70, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1752, 33, 71, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1776, 34, 32, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1777, 34, 33, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1778, 34, 34, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1779, 34, 35, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1780, 34, 36, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1781, 34, 37, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1782, 34, 38, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1783, 34, 39, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1784, 34, 40, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1785, 34, 41, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1786, 34, 42, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1787, 34, 43, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1788, 34, 44, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1789, 34, 45, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1790, 34, 46, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1791, 34, 47, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1792, 34, 48, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1793, 34, 49, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1794, 34, 50, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1795, 34, 51, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1796, 34, 52, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1797, 34, 53, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1798, 34, 54, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1799, 34, 55, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1800, 34, 56, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1801, 34, 57, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1802, 34, 58, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1803, 34, 59, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1804, 34, 60, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1805, 34, 61, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1806, 34, 62, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1807, 34, 63, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1808, 34, 64, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1809, 34, 65, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1810, 34, 66, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1811, 34, 67, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1812, 34, 68, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1813, 34, 69, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1814, 34, 70, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1815, 34, 71, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1839, 35, 32, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1840, 35, 33, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1841, 35, 34, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1842, 35, 35, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1843, 35, 36, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1844, 35, 37, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1845, 35, 38, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1846, 35, 39, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1847, 35, 40, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1848, 35, 41, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1849, 35, 42, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1850, 35, 43, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1851, 35, 44, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1852, 35, 45, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1853, 35, 46, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1854, 35, 47, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1855, 35, 48, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1856, 35, 49, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1857, 35, 50, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1858, 35, 51, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1859, 35, 52, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1860, 35, 53, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1861, 35, 54, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1862, 35, 55, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1863, 35, 56, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1864, 35, 57, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1865, 35, 58, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1866, 35, 59, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1867, 35, 60, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1868, 35, 61, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1869, 35, 62, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1870, 35, 63, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1871, 35, 64, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1872, 35, 65, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1873, 35, 66, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1874, 35, 67, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1875, 35, 68, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1876, 35, 69, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1877, 35, 70, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1878, 35, 71, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1902, 36, 32, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1903, 36, 33, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1904, 36, 34, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1905, 36, 35, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1906, 36, 36, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1907, 36, 37, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1908, 36, 38, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1909, 36, 39, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1910, 36, 40, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1911, 36, 41, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1912, 36, 42, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1913, 36, 43, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1914, 36, 44, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1915, 36, 45, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1916, 36, 46, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1917, 36, 47, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1918, 36, 48, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1919, 36, 49, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1920, 36, 50, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1921, 36, 51, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1922, 36, 52, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1923, 36, 53, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1924, 36, 54, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1925, 36, 55, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1926, 36, 56, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1927, 36, 57, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1928, 36, 58, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1929, 36, 59, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1930, 36, 60, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1931, 36, 61, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1932, 36, 62, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1933, 36, 63, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1934, 36, 64, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1935, 36, 65, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1936, 36, 66, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1937, 36, 67, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1938, 36, 68, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1939, 36, 69, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1940, 36, 70, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1941, 36, 71, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1965, 37, 32, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1966, 37, 33, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1967, 37, 34, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1968, 37, 35, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1969, 37, 36, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1970, 37, 37, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1971, 37, 38, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1972, 37, 39, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1973, 37, 40, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1974, 37, 41, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1975, 37, 42, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1976, 37, 43, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1977, 37, 44, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1978, 37, 45, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1979, 37, 46, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1980, 37, 47, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1981, 37, 48, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1982, 37, 49, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1983, 37, 50, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1984, 37, 51, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1985, 37, 52, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1986, 37, 53, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1987, 37, 54, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1988, 37, 55, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1989, 37, 56, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1990, 37, 57, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1991, 37, 58, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1992, 37, 59, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1993, 37, 60, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1994, 37, 61, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1995, 37, 62, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1996, 37, 63, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1997, 37, 64, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1998, 37, 65, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(1999, 37, 66, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2000, 37, 67, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2001, 37, 68, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2002, 37, 69, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2003, 37, 70, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2004, 37, 71, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2028, 38, 32, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2029, 38, 33, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2030, 38, 34, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2031, 38, 35, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2032, 38, 36, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2033, 38, 37, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2034, 38, 38, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2035, 38, 39, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2036, 38, 40, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2037, 38, 41, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2038, 38, 42, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2039, 38, 43, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2040, 38, 44, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2041, 38, 45, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2042, 38, 46, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2043, 38, 47, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2044, 38, 48, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2045, 38, 49, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2046, 38, 50, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2047, 38, 51, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2048, 38, 52, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2049, 38, 53, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2050, 38, 54, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2051, 38, 55, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2052, 38, 56, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2053, 38, 57, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2054, 38, 58, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2055, 38, 59, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2056, 38, 60, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2057, 38, 61, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2058, 38, 62, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2059, 38, 63, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2060, 38, 64, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2061, 38, 65, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2062, 38, 66, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2063, 38, 67, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2064, 38, 68, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2065, 38, 69, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2066, 38, 70, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2067, 38, 71, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2091, 39, 32, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2092, 39, 33, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2093, 39, 34, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2094, 39, 35, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2095, 39, 36, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2096, 39, 37, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2097, 39, 38, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2098, 39, 39, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2099, 39, 40, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2100, 39, 41, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2101, 39, 42, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2102, 39, 43, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2103, 39, 44, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2104, 39, 45, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2105, 39, 46, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2106, 39, 47, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2107, 39, 48, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2108, 39, 49, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2109, 39, 50, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2110, 39, 51, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2111, 39, 52, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2112, 39, 53, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2113, 39, 54, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2114, 39, 55, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2115, 39, 56, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2116, 39, 57, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2117, 39, 58, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2118, 39, 59, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2119, 39, 60, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2120, 39, 61, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2121, 39, 62, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2122, 39, 63, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2123, 39, 64, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2124, 39, 65, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2125, 39, 66, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2126, 39, 67, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2127, 39, 68, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2128, 39, 69, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2129, 39, 70, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2130, 39, 71, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2154, 40, 32, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2155, 40, 33, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2156, 40, 34, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2157, 40, 35, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2158, 40, 36, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2159, 40, 37, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2160, 40, 38, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2161, 40, 39, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2162, 40, 40, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2163, 40, 41, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2164, 40, 42, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2165, 40, 43, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2166, 40, 44, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2167, 40, 45, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2168, 40, 46, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2169, 40, 47, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2170, 40, 48, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2171, 40, 49, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2172, 40, 50, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2173, 40, 51, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2174, 40, 52, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2175, 40, 53, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2176, 40, 54, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2177, 40, 55, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2178, 40, 56, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2179, 40, 57, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2180, 40, 58, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2181, 40, 59, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2182, 40, 60, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2183, 40, 61, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2184, 40, 62, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2185, 40, 63, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2186, 40, 64, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2187, 40, 65, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2188, 40, 66, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2189, 40, 67, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2190, 40, 68, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2191, 40, 69, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2192, 40, 70, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2193, 40, 71, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2217, 41, 32, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2218, 41, 33, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2219, 41, 34, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2220, 41, 35, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2221, 41, 36, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2222, 41, 37, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2223, 41, 38, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2224, 41, 39, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2225, 41, 40, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2226, 41, 41, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2227, 41, 42, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2228, 41, 43, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2229, 41, 44, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2230, 41, 45, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2231, 41, 46, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2232, 41, 47, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2233, 41, 48, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2234, 41, 49, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2235, 41, 50, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2236, 41, 51, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2237, 41, 52, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2238, 41, 53, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2239, 41, 54, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2240, 41, 55, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2241, 41, 56, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2242, 41, 57, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2243, 41, 58, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2244, 41, 59, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2245, 41, 60, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2246, 41, 61, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2247, 41, 62, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2248, 41, 63, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2249, 41, 64, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2250, 41, 65, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2251, 41, 66, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2252, 41, 67, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2253, 41, 68, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2254, 41, 69, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2255, 41, 70, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2256, 41, 71, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2280, 42, 32, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2281, 42, 33, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2282, 42, 34, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2283, 42, 35, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2284, 42, 36, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2285, 42, 37, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2286, 42, 38, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2287, 42, 39, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2288, 42, 40, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2289, 42, 41, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2290, 42, 42, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2291, 42, 43, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2292, 42, 44, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2293, 42, 45, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2294, 42, 46, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2295, 42, 47, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2296, 42, 48, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2297, 42, 49, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2298, 42, 50, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2299, 42, 51, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2300, 42, 52, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2301, 42, 53, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2302, 42, 54, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2303, 42, 55, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2304, 42, 56, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2305, 42, 57, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2306, 42, 58, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2307, 42, 59, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2308, 42, 60, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2309, 42, 61, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2310, 42, 62, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2311, 42, 63, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2312, 42, 64, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2313, 42, 65, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2314, 42, 66, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2315, 42, 67, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2316, 42, 68, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2317, 42, 69, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2318, 42, 70, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47'),
(2319, 42, 71, 1, '2026-12-03 17:06:47', '2026-12-03 17:06:47');

-- --------------------------------------------------------

--
-- بنية الجدول `trip_segment_prices`
--

CREATE TABLE `trip_segment_prices` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `trip_id` bigint(20) UNSIGNED NOT NULL,
  `route_segment_id` bigint(20) UNSIGNED NOT NULL,
  `currency_id` bigint(20) UNSIGNED NOT NULL,
  `company_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `amount` decimal(14,2) NOT NULL,
  `source_price_id` bigint(20) UNSIGNED DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `trip_segment_prices`
--

INSERT INTO `trip_segment_prices` (`id`, `trip_id`, `route_segment_id`, `currency_id`, `company_amount`, `amount`, `source_price_id`, `created_at`) VALUES
(1, 1, 1, 1, 15000.00, 20000.00, 1, '2026-08-26 19:36:29'),
(2, 2, 2, 1, 40000.00, 50000.00, 2, '2026-08-26 22:04:31'),
(3, 2, 3, 1, 40000.00, 45000.00, 3, '2026-08-26 22:04:31'),
(5, 3, 2, 1, 40000.00, 60000.00, 2, '2026-08-26 22:04:31'),
(6, 3, 3, 1, 40000.00, 50000.00, 3, '2026-08-26 22:04:31'),
(11, 7, 2, 1, 40000.00, 50000.00, 2, '2026-08-27 15:01:49'),
(12, 7, 3, 1, 40000.00, 45000.00, 3, '2026-08-27 15:01:49'),
(14, 8, 2, 1, 40000.00, 50000.00, 2, '2026-08-27 15:01:49'),
(15, 8, 3, 1, 40000.00, 45000.00, 3, '2026-08-27 15:01:49'),
(17, 9, 2, 1, 40000.00, 50000.00, 2, '2026-08-27 15:01:49'),
(18, 9, 3, 1, 40000.00, 45000.00, 3, '2026-08-27 15:01:49'),
(19, 10, 2, 1, 40000.00, 50000.00, 2, '2026-09-05 05:30:41'),
(20, 10, 3, 1, 40000.00, 45000.00, 3, '2026-09-05 05:30:41'),
(22, 11, 2, 1, 40000.00, 50000.00, 2, '2026-09-05 05:30:41'),
(23, 11, 3, 1, 40000.00, 45000.00, 3, '2026-09-05 05:30:41'),
(25, 12, 2, 1, 40000.00, 50000.00, 2, '2026-09-05 05:30:41'),
(26, 12, 3, 1, 40000.00, 45000.00, 3, '2026-09-05 05:30:41'),
(28, 13, 2, 1, 40000.00, 50000.00, 2, '2026-09-05 05:30:41'),
(29, 13, 3, 1, 40000.00, 45000.00, 3, '2026-09-05 05:30:41'),
(31, 14, 2, 1, 40000.00, 50000.00, 2, '2026-09-05 05:30:41'),
(32, 14, 3, 1, 40000.00, 45000.00, 3, '2026-09-05 05:30:41'),
(34, 15, 2, 1, 40000.00, 50000.00, 2, '2026-09-05 05:30:41'),
(35, 15, 3, 1, 40000.00, 45000.00, 3, '2026-09-05 05:30:41'),
(37, 16, 2, 1, 40000.00, 50000.00, 2, '2026-09-05 05:30:41'),
(38, 16, 3, 1, 40000.00, 45000.00, 3, '2026-09-05 05:30:41'),
(40, 17, 2, 1, 40000.00, 50000.00, 2, '2026-09-05 05:30:41'),
(41, 17, 3, 1, 40000.00, 45000.00, 3, '2026-09-05 05:30:41'),
(42, 18, 4, 3, 150.00, 250.00, 4, '2026-09-06 07:41:21'),
(43, 19, 4, 3, 150.00, 250.00, 4, '2026-09-06 07:41:21'),
(44, 20, 4, 3, 150.00, 250.00, 4, '2026-09-06 07:41:21'),
(45, 21, 4, 3, 150.00, 250.00, 4, '2026-09-06 07:41:21'),
(46, 22, 4, 3, 150.00, 250.00, 4, '2026-09-06 07:41:21'),
(47, 23, 2, 1, 40000.00, 50000.00, 2, '2026-12-02 00:05:51'),
(48, 23, 3, 1, 40000.00, 45000.00, 3, '2026-12-02 00:05:51'),
(49, 24, 2, 1, 40000.00, 50000.00, 2, '2026-12-03 17:06:47'),
(50, 24, 3, 1, 40000.00, 45000.00, 3, '2026-12-03 17:06:47'),
(52, 25, 2, 1, 40000.00, 50000.00, 2, '2026-12-03 17:06:47'),
(53, 25, 3, 1, 40000.00, 45000.00, 3, '2026-12-03 17:06:47'),
(55, 26, 2, 1, 40000.00, 50000.00, 2, '2026-12-03 17:06:47'),
(56, 26, 3, 1, 40000.00, 45000.00, 3, '2026-12-03 17:06:47'),
(58, 27, 2, 1, 40000.00, 50000.00, 2, '2026-12-03 17:06:47'),
(59, 27, 3, 1, 40000.00, 45000.00, 3, '2026-12-03 17:06:47'),
(61, 28, 2, 1, 40000.00, 50000.00, 2, '2026-12-03 17:06:47'),
(62, 28, 3, 1, 40000.00, 45000.00, 3, '2026-12-03 17:06:47'),
(64, 29, 2, 1, 40000.00, 50000.00, 2, '2026-12-03 17:06:47'),
(65, 29, 3, 1, 40000.00, 45000.00, 3, '2026-12-03 17:06:47'),
(67, 30, 2, 1, 40000.00, 50000.00, 2, '2026-12-03 17:06:47'),
(68, 30, 3, 1, 40000.00, 45000.00, 3, '2026-12-03 17:06:47'),
(70, 31, 2, 1, 40000.00, 50000.00, 2, '2026-12-03 17:06:47'),
(71, 31, 3, 1, 40000.00, 45000.00, 3, '2026-12-03 17:06:47'),
(73, 32, 2, 1, 40000.00, 50000.00, 2, '2026-12-03 17:06:47'),
(74, 32, 3, 1, 40000.00, 45000.00, 3, '2026-12-03 17:06:47'),
(76, 33, 2, 1, 40000.00, 50000.00, 2, '2026-12-03 17:06:47'),
(77, 33, 3, 1, 40000.00, 45000.00, 3, '2026-12-03 17:06:47'),
(79, 34, 2, 1, 40000.00, 50000.00, 2, '2026-12-03 17:06:47'),
(80, 34, 3, 1, 40000.00, 45000.00, 3, '2026-12-03 17:06:47'),
(82, 35, 2, 1, 40000.00, 50000.00, 2, '2026-12-03 17:06:47'),
(83, 35, 3, 1, 40000.00, 45000.00, 3, '2026-12-03 17:06:47'),
(85, 36, 2, 1, 40000.00, 50000.00, 2, '2026-12-03 17:06:47'),
(86, 36, 3, 1, 40000.00, 45000.00, 3, '2026-12-03 17:06:47'),
(88, 37, 2, 1, 40000.00, 50000.00, 2, '2026-12-03 17:06:47'),
(89, 37, 3, 1, 40000.00, 45000.00, 3, '2026-12-03 17:06:47'),
(91, 38, 2, 1, 40000.00, 50000.00, 2, '2026-12-03 17:06:47'),
(92, 38, 3, 1, 40000.00, 45000.00, 3, '2026-12-03 17:06:47'),
(94, 39, 2, 1, 40000.00, 50000.00, 2, '2026-12-03 17:06:47'),
(95, 39, 3, 1, 40000.00, 45000.00, 3, '2026-12-03 17:06:47'),
(97, 40, 2, 1, 40000.00, 50000.00, 2, '2026-12-03 17:06:47'),
(98, 40, 3, 1, 40000.00, 45000.00, 3, '2026-12-03 17:06:47'),
(100, 41, 2, 1, 40000.00, 50000.00, 2, '2026-12-03 17:06:47'),
(101, 41, 3, 1, 40000.00, 45000.00, 3, '2026-12-03 17:06:47'),
(103, 42, 2, 1, 40000.00, 50000.00, 2, '2026-12-03 17:06:47'),
(104, 42, 3, 1, 40000.00, 45000.00, 3, '2026-12-03 17:06:47');

-- --------------------------------------------------------

--
-- بنية الجدول `users`
--

CREATE TABLE `users` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `full_name` varchar(180) NOT NULL,
  `username` varchar(80) DEFAULT NULL,
  `email` varchar(190) NOT NULL,
  `phone` varchar(32) DEFAULT NULL,
  `profile_image_path` varchar(255) DEFAULT NULL,
  `password_hash` varchar(255) NOT NULL,
  `status` enum('active','suspended','pending') NOT NULL DEFAULT 'active',
  `last_login_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `admin_notes` varchar(500) DEFAULT NULL,
  `email_verified_at` datetime DEFAULT NULL,
  `phone_verified_at` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `users`
--

INSERT INTO `users` (`id`, `full_name`, `username`, `email`, `phone`, `profile_image_path`, `password_hash`, `status`, `last_login_at`, `created_at`, `updated_at`, `admin_notes`, `email_verified_at`, `phone_verified_at`) VALUES
(1, 'محمد', 'محمد', 'mahumad7733@gmail.com', NULL, NULL, '$2y$10$8cG5DpwtX7jfX1IJphp9AOvELBcOvsL82HiXSUstLJnYgqEYKz6J.', 'active', '2026-12-10 23:32:50', '2026-08-26 19:52:00', '2026-12-10 23:32:50', NULL, NULL, NULL),
(5, 'عميل اختبار دورة كاملة محدث', NULL, 'e2e.customer.2018192@example.com', '7782018192', NULL, '$2y$10$Hop48F3Q9N8Qw5q.Rxb5guXdN3VB5Y.RiT4HaYSXiO.x1Tyfn6aGy', 'active', '2026-08-26 22:30:34', '2026-08-26 22:25:28', '2026-08-26 22:31:49', NULL, NULL, NULL),
(9, 'اصيله', NULL, 'huh02326@gmail.com', '737987541', NULL, '$2y$10$4VRi4FYBRbEmWmJhzwySBu4TzEoQ55X2X1y6QZDipy7wRdvD7hGQS', 'active', NULL, '2026-08-26 22:15:48', '2026-08-26 22:15:48', NULL, NULL, NULL),
(11, 'محمد محمد حسين الغزالي', NULL, 'mahumad776633@gmail.com', '770105286457', 'uploads/profiles/user_11_cb0974350f.jpg', '$2y$10$uk0/lOkqKn3HvNeeA1b4P./pVeQSqDPCUUgPkJ3SK9y2ltv2oIqBG', 'active', NULL, '2026-08-26 23:10:33', '2026-08-26 23:25:38', NULL, NULL, NULL),
(12, 'الغزالي', 'الغزالي', 'mahumad77333@gmail.com', '07701057284', NULL, '$2y$10$j9wsrs111NLr5rKmEmFVb.978RfMvgWk4Ju/6mV4xBAXBSKVrnbW.', 'active', '2026-08-27 00:23:27', '2026-08-27 00:13:35', '2026-08-27 00:23:27', NULL, NULL, NULL),
(13, 'سارة اختبار', NULL, 'qa.rihla.20260828.02@example.com', '777000002', NULL, '$2y$10$Ek16OMpGNX98I.MmrSWx9eqAGl/In/ZOopCYeAyj2dZwoMElphrBq', 'active', NULL, '2026-08-27 18:28:21', '2026-08-27 18:28:21', NULL, NULL, NULL),
(14, 'صلاح محمد', NULL, 'mahumad775533@gmail.com', '73815586111', NULL, '$2y$10$jpZXrZrNigE7A3ChXtc4.eBEsbO7lvMDAxGzx36qsvZlLBDLeeggq', 'active', NULL, '2026-09-06 07:42:34', '2026-09-06 07:42:34', NULL, NULL, NULL),
(26, 'وكيل اختبار QA', 'qa_agent_01', 'qa.agent.01@example.com', '0505550001', NULL, '$2y$10$XwZVNFsC9EEsdzWAAh8XsOEyBAPrWOcRCVXiasqEhebGHGvBuJx7W', 'active', '2026-12-11 01:33:44', '2026-12-10 22:19:56', '2026-12-11 01:33:44', NULL, NULL, NULL),
(27, 'العاصفة الرقمية', NULL, 'zz7381555zz@gmail.com', '+96755555', NULL, '$2y$10$Y/DwWgBIX.nymDtw0esNFuH65E4wbjVV5emsury.Gdft0XzXmQ6su', 'active', NULL, '2026-12-10 23:04:10', '2026-12-10 23:04:10', NULL, NULL, NULL),
(28, 'محمد الغزالي', 'شامخ', 'ww770105ww@gmail.com', NULL, NULL, '$2y$10$qIsVwkOEmo7NvsVMPn3uN.zHEyEeziI8CE4skPjRljNSli5njrZaS', 'active', '2026-12-11 01:48:30', '2026-12-11 00:09:08', '2026-12-11 01:48:30', NULL, NULL, NULL);

-- --------------------------------------------------------

--
-- بنية الجدول `user_devices`
--

CREATE TABLE `user_devices` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `user_id` bigint(20) UNSIGNED NOT NULL,
  `device_identifier` char(64) NOT NULL,
  `device_type` varchar(50) DEFAULT NULL,
  `operating_system` varchar(100) DEFAULT NULL,
  `browser` varchar(100) DEFAULT NULL,
  `last_ip_address` varchar(45) DEFAULT NULL,
  `last_seen_at` datetime NOT NULL DEFAULT current_timestamp(),
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `blocked` tinyint(1) NOT NULL DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `user_devices`
--

INSERT INTO `user_devices` (`id`, `user_id`, `device_identifier`, `device_type`, `operating_system`, `browser`, `last_ip_address`, `last_seen_at`, `created_at`, `blocked`) VALUES
(1, 1, '99bdf6dfc8ae39c46e30111ddd8609c1dbe97f0f35802d352e9b9431a43f5db4', 'كمبيوتر', 'Linux', 'Chrome 158.0.0.0', '100.101.139.47', '2026-12-08 20:59:17', '2026-12-08 20:59:17', 0),
(2, 1, 'c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406', 'كمبيوتر', 'Windows 10.0', 'Chrome 158.0.0.0', '::1', '2026-12-10 23:32:50', '2026-12-08 21:13:34', 0),
(3, 1, '177b20a70acdd4bf5a5c9382ff2d24874b6e20e87aabec2242537009bdd8a5ad', 'كمبيوتر', 'Windows 10.0', 'Chrome 158.0.0.0', '::1', '2026-12-08 21:28:51', '2026-12-08 21:28:51', 0),
(4, 1, 'f79a9b530f556fcd4c1bee8f3258bd1711e7ccc09e736c1812837d03b7941695', 'كمبيوتر', 'Windows 10.0', 'Chrome 158.0.0.0', '127.0.0.1', '2026-12-08 21:29:27', '2026-12-08 21:29:27', 0),
(5, 1, '2f8df1450b8cac1ca2b673dddbf2c48222dce45d36be5f70da6b49e79b2f392d', 'كمبيوتر', 'Windows 10.0', 'Chrome 158.0.0.0', '::1', '2026-12-08 22:40:21', '2026-12-08 21:44:47', 0),
(11, 1, '2bb7c56573c95f28ce1f261a5f4ee1569c49baff29a78a71fb28c2c985db85cb', 'كمبيوتر', 'Windows 10.0', 'Chrome 158.0.0.0', '::1', '2026-12-10 21:38:06', '2026-12-10 19:19:52', 0),
(13, 1, '8687e4cd39742333313b403f0eb9e19c9d84bad4d118a4b318a25ff9a70733ca', 'هاتف', 'Android 10', 'Chrome 158.0.0.0', '100.101.139.47', '2026-12-10 21:36:57', '2026-12-10 21:36:57', 0),
(16, 26, '2bb7c56573c95f28ce1f261a5f4ee1569c49baff29a78a71fb28c2c985db85cb', 'كمبيوتر', 'Windows 10.0', 'Chrome 158.0.0.0', '::1', '2026-12-10 22:20:19', '2026-12-10 22:20:19', 0),
(18, 27, '1a33e0ee052b1958fc82fa909858a18b734b6ebebe14b4e4dcc2913f3098e70c', 'كمبيوتر', 'Windows 10.0', 'Chrome 158.0.0.0', '::1', '2026-12-10 23:04:10', '2026-12-10 23:04:10', 0),
(21, 28, '1a33e0ee052b1958fc82fa909858a18b734b6ebebe14b4e4dcc2913f3098e70c', 'كمبيوتر', 'Windows 10.0', 'Chrome 158.0.0.0', '::1', '2026-12-11 01:48:30', '2026-12-11 00:10:14', 0),
(22, 26, '86370c9262e6856be4a00772caf71994f429d290fe4f39b1d27d2a96ea08798e', 'كمبيوتر', 'Windows 10.0', 'Chrome 158.0.0.0', '::1', '2026-12-11 01:33:44', '2026-12-11 00:43:45', 0);

-- --------------------------------------------------------

--
-- بنية الجدول `user_language_preferences`
--

CREATE TABLE `user_language_preferences` (
  `user_id` bigint(20) UNSIGNED NOT NULL,
  `language_id` smallint(5) UNSIGNED NOT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `user_language_preferences`
--

INSERT INTO `user_language_preferences` (`user_id`, `language_id`, `updated_at`) VALUES
(1, 1, '2026-12-08 19:38:04'),
(28, 1, '2026-12-11 00:09:08');

-- --------------------------------------------------------

--
-- بنية الجدول `user_roles`
--

CREATE TABLE `user_roles` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `user_id` bigint(20) UNSIGNED NOT NULL,
  `role_id` bigint(20) UNSIGNED NOT NULL,
  `company_id` bigint(20) UNSIGNED DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `user_roles`
--

INSERT INTO `user_roles` (`id`, `user_id`, `role_id`, `company_id`, `created_at`) VALUES
(1, 1, 3, NULL, '2026-08-26 19:52:00'),
(5, 5, 1, NULL, '2026-08-26 22:25:28'),
(7, 9, 1, NULL, '2026-08-26 22:15:48'),
(9, 11, 1, NULL, '2026-08-26 23:10:33'),
(10, 12, 2, 1, '2026-08-27 00:13:35'),
(11, 13, 1, NULL, '2026-08-27 18:28:21'),
(12, 14, 1, NULL, '2026-09-06 07:42:34'),
(24, 26, 2, 2, '2026-12-10 22:19:56'),
(25, 27, 1, NULL, '2026-12-10 23:04:10'),
(26, 28, 4, 2, '2026-12-11 00:09:08');

-- --------------------------------------------------------

--
-- بنية الجدول `user_sessions`
--

CREATE TABLE `user_sessions` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `user_id` bigint(20) UNSIGNED NOT NULL,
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
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- إرجاع أو استيراد بيانات الجدول `user_sessions`
--

INSERT INTO `user_sessions` (`id`, `user_id`, `session_hash`, `device_identifier`, `status`, `device_type`, `operating_system`, `browser`, `ip_address`, `location_label`, `last_activity_at`, `expires_at`, `ended_at`, `created_at`) VALUES
(1, 1, '952ba770451d311de3bda1b4d10948ac1695a7831ea8091fd96c59dceda0c2a2', NULL, 'revoked', 'كمبيوتر', 'Windows 10.0', 'Chrome 158.0.0.0', '::1', NULL, '2026-12-08 20:28:18', '2027-01-07 18:39:18', '2026-12-08 21:44:47', '2026-12-08 18:39:18'),
(3, 1, '0fbb65376a4ff4beb3dcf0bf2c4b33303cf9abe30300bae2eb45eac071374bcc', NULL, 'revoked', 'كمبيوتر', 'Windows 10.0', 'Chrome 158.0.0.0', '::1', NULL, '2026-12-08 20:17:43', '2027-01-07 18:48:24', '2026-12-08 21:29:27', '2026-12-08 18:48:24'),
(5, 1, '312b5ea5492119f2b913289574cb6556c024aa9b85796ddada671bb0caa1e0f6', '99bdf6dfc8ae39c46e30111ddd8609c1dbe97f0f35802d352e9b9431a43f5db4', 'revoked', 'كمبيوتر', 'Linux', 'Chrome 158.0.0.0', '100.101.139.47', NULL, '2026-12-08 20:59:17', '2027-01-07 20:59:17', '2026-12-08 22:20:17', '2026-12-08 20:59:17'),
(6, 1, '6cbf2a5a256ba48abf9fd81f220f3c7d10e866348aa7c62a09946c2d91b463a0', 'c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406', 'revoked', 'كمبيوتر', 'Windows 10.0', 'Chrome 158.0.0.0', '::1', NULL, '2026-12-08 22:11:28', '2027-01-07 21:13:34', '2026-12-10 19:19:52', '2026-12-08 21:13:34'),
(7, 1, 'efc2b4fb455e0575227c625e6b8d40ae391e8836ac2838a103200fd7941b2850', '177b20a70acdd4bf5a5c9382ff2d24874b6e20e87aabec2242537009bdd8a5ad', 'revoked', 'كمبيوتر', 'Windows 10.0', 'Chrome 158.0.0.0', '::1', NULL, '2026-12-08 21:29:23', '2027-01-07 21:28:50', '2026-12-08 22:56:17', '2026-12-08 21:28:51'),
(8, 1, 'c21b470d440a3996b3ff4ff9c453c08ed5d0b8315a67945e413e98ceccefd270', 'f79a9b530f556fcd4c1bee8f3258bd1711e7ccc09e736c1812837d03b7941695', 'revoked', 'كمبيوتر', 'Windows 10.0', 'Chrome 158.0.0.0', '127.0.0.1', NULL, '2026-12-08 21:31:34', '2027-01-07 21:29:27', '2026-12-09 00:29:55', '2026-12-08 21:29:27'),
(9, 1, 'af385a42382acb52e5e08d8e71718fe796be700c0983a61b2b1ad28e25020340', '2f8df1450b8cac1ca2b673dddbf2c48222dce45d36be5f70da6b49e79b2f392d', 'revoked', 'كمبيوتر', 'Windows 10.0', 'Chrome 158.0.0.0', '::1', NULL, '2026-12-08 22:01:17', '2027-01-07 21:44:47', '2026-12-10 19:10:33', '2026-12-08 21:44:47'),
(10, 1, '86c79bbe7b292deede1ce03dcc2591b1fc31db6ad73d22354a455a4150fe26de', 'c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406', 'logged_out', 'كمبيوتر', 'Windows 10.0', 'Chrome 158.0.0.0', '::1', NULL, '2026-12-08 22:32:10', '2027-01-07 22:20:17', '2026-12-08 22:32:10', '2026-12-08 22:20:17'),
(11, 1, 'c49dbb8f45cb8e0b902e17fb93638099829828e92726163afbafba730cc0c8f5', '2f8df1450b8cac1ca2b673dddbf2c48222dce45d36be5f70da6b49e79b2f392d', 'revoked', 'كمبيوتر', 'Windows 10.0', 'Chrome 158.0.0.0', '::1', NULL, '2026-12-08 22:55:25', '2027-01-07 22:40:21', '2026-12-10 20:34:40', '2026-12-08 22:40:21'),
(12, 1, 'cdf14f54d2cfef30f2a99a0ddcba971378781dcb9cdfe5abe7298f88feaeaef6', 'c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406', 'revoked', 'كمبيوتر', 'Windows 10.0', 'Chrome 158.0.0.0', '::1', NULL, '2026-12-08 23:44:11', '2027-01-07 22:56:17', '2026-12-10 21:36:57', '2026-12-08 22:56:17'),
(13, 1, '9937a808ccf5e03c847e5c3abb56b350f25e3a092f5503cf00e8e281dc90a6f1', 'c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406', 'revoked', 'كمبيوتر', 'Windows 10.0', 'Chrome 158.0.0.0', '::1', NULL, '2026-12-09 00:41:42', '2027-01-08 00:29:55', '2026-12-10 21:38:06', '2026-12-09 00:29:55'),
(14, 1, 'e0f94be6ec18db4595ac56072219a77a761ce7634c52ed9f876e3eb8968ccb5a', 'c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406', 'revoked', 'كمبيوتر', 'Windows 10.0', 'Chrome 158.0.0.0', '::1', NULL, '2026-12-10 19:26:01', '2027-01-09 19:10:33', '2026-12-10 23:32:50', '2026-12-10 19:10:33'),
(15, 1, 'f60c463f5af278670d5624fe84268c9f4b026466bc0977a2b714ec7e0c87e1fd', '2bb7c56573c95f28ce1f261a5f4ee1569c49baff29a78a71fb28c2c985db85cb', 'active', 'كمبيوتر', 'Windows 10.0', 'Chrome 158.0.0.0', '::1', NULL, '2026-12-10 19:32:14', '2027-01-09 19:19:52', NULL, '2026-12-10 19:19:52'),
(16, 1, '6e5b1d3f92d654be0d0552e5cd815d065194766f0ef9d85eb00bb1d8c71e5998', 'c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406', 'logged_out', 'كمبيوتر', 'Windows 10.0', 'Chrome 158.0.0.0', '::1', NULL, '2026-12-10 23:25:07', '2027-01-09 20:34:40', '2026-12-10 23:25:07', '2026-12-10 20:34:40'),
(17, 1, '4ebf575a333348a156f4f06a5c4451f3e760e3968128c18d6598fa02d08b5f50', '8687e4cd39742333313b403f0eb9e19c9d84bad4d118a4b318a25ff9a70733ca', 'active', 'هاتف', 'Android 10', 'Chrome 158.0.0.0', '100.101.139.47', NULL, '2026-12-10 21:48:40', '2027-01-09 21:36:57', NULL, '2026-12-10 21:36:57'),
(18, 1, 'c2916d9b8dd1967949fb5a44c1e1d46601307e8c8115cf287f460d0dd301b118', '2bb7c56573c95f28ce1f261a5f4ee1569c49baff29a78a71fb28c2c985db85cb', 'active', 'كمبيوتر', 'Windows 10.0', 'Chrome 158.0.0.0', '::1', NULL, '2026-12-10 22:20:20', '2027-01-09 21:38:06', NULL, '2026-12-10 21:38:06'),
(20, 26, 'def9beb9c860efc6375e1386d28fcb52924173f9cf55fd15da69263715bd6951', '2bb7c56573c95f28ce1f261a5f4ee1569c49baff29a78a71fb28c2c985db85cb', 'active', 'كمبيوتر', 'Windows 10.0', 'Chrome 158.0.0.0', '::1', NULL, '2026-12-10 23:22:59', '2027-01-09 22:20:19', NULL, '2026-12-10 22:20:19'),
(22, 27, 'b16d7b48cd5fb717ae00faa8e9f84938c52e5f65b0c455f32b956ea07d75d915', '1a33e0ee052b1958fc82fa909858a18b734b6ebebe14b4e4dcc2913f3098e70c', 'active', 'كمبيوتر', 'Windows 10.0', 'Chrome 158.0.0.0', '::1', NULL, '2026-12-10 23:08:00', '2027-01-09 23:04:10', NULL, '2026-12-10 23:04:10'),
(23, 1, 'ea762a00e0b43a45e79941113af67b0babbbeac9b0d3c02a696dae8ae18d09af', 'c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406', 'active', 'كمبيوتر', 'Windows 10.0', 'Chrome 158.0.0.0', '::1', NULL, '2026-12-11 01:48:21', '2027-01-09 23:32:50', NULL, '2026-12-10 23:32:50'),
(24, 1, 'c53dfa4781cd20fb6fd4450ee7b0ef7dfa300ee6ad4fbb94a4f46d7e1bcb4466', 'c1429815aa436ad1c0d02efad221a3f1792161ead5e785a73f274d20f924e406', 'active', 'كمبيوتر', 'Windows 10.0', 'Chrome 158.0.0.0', '::1', NULL, '2026-12-10 23:32:50', '2027-01-09 23:32:50', NULL, '2026-12-10 23:32:50'),
(25, 28, 'ae098a982ac7902d22d574d1b63f2ccbaa091ee00bdd4efb7f583e29c134e5df', '1a33e0ee052b1958fc82fa909858a18b734b6ebebe14b4e4dcc2913f3098e70c', 'active', 'كمبيوتر', 'Windows 10.0', 'Chrome 158.0.0.0', '::1', NULL, '2026-12-11 00:57:07', '2027-01-10 00:10:14', NULL, '2026-12-11 00:10:14'),
(26, 26, 'c4055b87123915110bde4808ea5a9bc5ab59845787e1709951901545aa03588e', '86370c9262e6856be4a00772caf71994f429d290fe4f39b1d27d2a96ea08798e', 'active', 'كمبيوتر', 'Windows 10.0', 'Chrome 158.0.0.0', '::1', NULL, '2026-12-11 00:57:05', '2027-01-10 00:43:45', NULL, '2026-12-11 00:43:45'),
(27, 28, '0f7fd28e3aebdf144358aa119a5f7c092cbecb3b9cdaa80cfaa722dc49268f74', '1a33e0ee052b1958fc82fa909858a18b734b6ebebe14b4e4dcc2913f3098e70c', 'active', 'كمبيوتر', 'Windows 10.0', 'Chrome 158.0.0.0', '::1', NULL, '2026-12-11 01:37:18', '2027-01-10 01:26:10', NULL, '2026-12-11 01:26:10'),
(28, 26, '791f4b03182562adcd6413f7a4de9eb83c14bb8abd6d5552c5244b45598f0fc1', '86370c9262e6856be4a00772caf71994f429d290fe4f39b1d27d2a96ea08798e', 'active', 'كمبيوتر', 'Windows 10.0', 'Chrome 158.0.0.0', '::1', NULL, '2026-12-11 01:39:44', '2027-01-10 01:33:44', NULL, '2026-12-11 01:33:44'),
(29, 28, '83ff56f2b4c946fdad4e50ca74129f61b07d054c9d4bba43658e327d2cf68abb', '1a33e0ee052b1958fc82fa909858a18b734b6ebebe14b4e4dcc2913f3098e70c', 'active', 'كمبيوتر', 'Windows 10.0', 'Chrome 158.0.0.0', '::1', NULL, '2026-12-11 01:51:52', '2027-01-10 01:48:30', NULL, '2026-12-11 01:48:30');

-- --------------------------------------------------------

--
-- بنية الجدول `vouchers`
--

CREATE TABLE `vouchers` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `company_id` bigint(20) UNSIGNED NOT NULL,
  `currency_id` bigint(20) UNSIGNED NOT NULL,
  `account_id` bigint(20) UNSIGNED DEFAULT NULL,
  `voucher_number` varchar(32) NOT NULL,
  `voucher_type` enum('receipt','payment') NOT NULL,
  `amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `party_type` enum('agent','customer','company','other') NOT NULL DEFAULT 'other',
  `party_id` bigint(20) UNSIGNED DEFAULT NULL,
  `party_name` varchar(180) DEFAULT NULL,
  `payment_method` enum('cash','bank_transfer','wallet','card','other') NOT NULL DEFAULT 'cash',
  `bank_id` bigint(20) UNSIGNED DEFAULT NULL,
  `booking_id` bigint(20) UNSIGNED DEFAULT NULL,
  `description_ar` varchar(500) DEFAULT NULL,
  `status` enum('draft','posted','cancelled') NOT NULL DEFAULT 'posted',
  `created_by_user_id` bigint(20) UNSIGNED DEFAULT NULL,
  `posted_at` datetime DEFAULT NULL,
  `cancelled_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Indexes for dumped tables
--

--
-- فهارس للجدول `accounts`
--
ALTER TABLE `accounts`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_accounts_company_code_currency` (`company_id`,`account_code`,`currency_id`),
  ADD KEY `fk_accounts_currency` (`currency_id`);

--
-- فهارس للجدول `account_transactions`
--
ALTER TABLE `account_transactions`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_account_transactions_account_date` (`account_id`,`created_at`),
  ADD KEY `fk_account_transactions_booking` (`booking_id`),
  ADD KEY `fk_account_transactions_user` (`created_by_user_id`);

--
-- فهارس للجدول `agents`
--
ALTER TABLE `agents`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `user_id` (`user_id`),
  ADD UNIQUE KEY `uq_agents_agent_code` (`agent_code`),
  ADD KEY `fk_agents_company` (`company_id`),
  ADD KEY `fk_agents_country` (`country_id`);

--
-- فهارس للجدول `agent_commissions`
--
ALTER TABLE `agent_commissions`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_agent_commission_booking` (`agent_id`,`booking_id`),
  ADD KEY `fk_agent_commissions_booking` (`booking_id`),
  ADD KEY `fk_agent_commissions_currency` (`currency_id`);

--
-- فهارس للجدول `agent_wallets`
--
ALTER TABLE `agent_wallets`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_agent_wallet_currency` (`agent_id`,`currency_id`),
  ADD KEY `fk_agent_wallet_currency` (`currency_id`);

--
-- فهارس للجدول `agent_wallet_transactions`
--
ALTER TABLE `agent_wallet_transactions`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_wallet_transactions_wallet_date` (`agent_wallet_id`,`created_at`),
  ADD KEY `fk_wallet_transactions_booking` (`booking_id`),
  ADD KEY `fk_wallet_transactions_user` (`performed_by_user_id`);

--
-- فهارس للجدول `api_tokens`
--
ALTER TABLE `api_tokens`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `token_hash` (`token_hash`),
  ADD KEY `fk_api_tokens_user` (`user_id`);

--
-- فهارس للجدول `audit_logs`
--
ALTER TABLE `audit_logs`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_audit_logs_user_date` (`user_id`,`created_at`),
  ADD KEY `idx_audit_logs_company` (`company_id`);

--
-- فهارس للجدول `banks`
--
ALTER TABLE `banks`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_banks_active_name` (`is_active`,`name_ar`),
  ADD KEY `fk_banks_currency` (`currency_id`);

--
-- فهارس للجدول `bookings`
--
ALTER TABLE `bookings`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `booking_number` (`booking_number`),
  ADD KEY `idx_bookings_company_status` (`company_id`,`status`,`created_at`),
  ADD KEY `idx_bookings_customer` (`customer_id`,`created_at`),
  ADD KEY `idx_bookings_agent` (`agent_id`,`created_at`),
  ADD KEY `idx_bookings_trip_status` (`trip_id`,`status`,`held_until`),
  ADD KEY `fk_bookings_creator` (`created_by_user_id`),
  ADD KEY `fk_bookings_currency` (`currency_id`);

--
-- فهارس للجدول `booking_passengers`
--
ALTER TABLE `booking_passengers`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_booking_passenger` (`booking_id`,`passenger_id`),
  ADD KEY `fk_booking_passengers_passenger` (`passenger_id`);

--
-- فهارس للجدول `booking_requests`
--
ALTER TABLE `booking_requests`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `request_number` (`request_number`),
  ADD KEY `idx_booking_requests_company` (`company_id`,`status`,`created_at`),
  ADD KEY `idx_booking_requests_agent` (`agent_id`,`created_at`),
  ADD KEY `idx_booking_requests_booking` (`booking_id`),
  ADD KEY `idx_booking_requests_type_status` (`request_type`,`status`),
  ADD KEY `fk_breq_requester` (`requested_by_user_id`),
  ADD KEY `fk_breq_handler` (`handled_by_user_id`),
  ADD KEY `fk_breq_currency` (`currency_id`);

--
-- فهارس للجدول `booking_request_logs`
--
ALTER TABLE `booking_request_logs`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_booking_request_logs_request` (`request_id`,`created_at`),
  ADD KEY `fk_breqlog_actor` (`actor_user_id`);

--
-- فهارس للجدول `booking_seats`
--
ALTER TABLE `booking_seats`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_booking_seat_passenger` (`booking_id`,`booking_passenger_id`),
  ADD KEY `idx_booking_seats_conflict` (`bus_seat_id`,`booking_id`),
  ADD KEY `fk_booking_seats_passenger` (`booking_passenger_id`);

--
-- فهارس للجدول `booking_segments`
--
ALTER TABLE `booking_segments`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_booking_segment` (`booking_id`,`route_segment_id`),
  ADD KEY `idx_booking_segments_overlap` (`route_segment_id`,`origin_stop_order`,`destination_stop_order`);

--
-- فهارس للجدول `buses`
--
ALTER TABLE `buses`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_buses_company_number` (`company_id`,`bus_number`),
  ADD UNIQUE KEY `uq_buses_company_plate` (`company_id`,`plate_number`);

--
-- فهارس للجدول `bus_layout_elements`
--
ALTER TABLE `bus_layout_elements`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_bus_layout_elements_bus` (`bus_id`,`sort_order`,`id`);

--
-- فهارس للجدول `bus_seats`
--
ALTER TABLE `bus_seats`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_bus_seat_code` (`bus_id`,`seat_code`);

--
-- فهارس للجدول `cities`
--
ALTER TABLE `cities`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_cities_country_name` (`country_id`,`name_ar`);

--
-- فهارس للجدول `cms_media`
--
ALTER TABLE `cms_media`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_cms_media_type` (`media_type`,`folder_id`);

--
-- فهارس للجدول `cms_media_folders`
--
ALTER TABLE `cms_media_folders`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_cms_media_folders_parent` (`parent_id`,`sort_order`);

--
-- فهارس للجدول `cms_menus`
--
ALTER TABLE `cms_menus`
  ADD PRIMARY KEY (`id`),
  ADD KEY `parent_id` (`parent_id`),
  ADD KEY `page_id` (`page_id`);

--
-- فهارس للجدول `cms_pages`
--
ALTER TABLE `cms_pages`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `slug` (`slug`),
  ADD KEY `idx_cms_pages_status` (`status`,`sort_order`),
  ADD KEY `idx_cms_pages_home` (`is_home`);

--
-- فهارس للجدول `cms_page_versions`
--
ALTER TABLE `cms_page_versions`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_cms_page_versions_page` (`page_id`,`id`);

--
-- فهارس للجدول `cms_redirects`
--
ALTER TABLE `cms_redirects`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `old_slug` (`old_slug`);

--
-- فهارس للجدول `cms_sections`
--
ALTER TABLE `cms_sections`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_cms_sections_page` (`page_id`,`sort_order`);

--
-- فهارس للجدول `cms_settings`
--
ALTER TABLE `cms_settings`
  ADD PRIMARY KEY (`setting_key`);

--
-- فهارس للجدول `companies`
--
ALTER TABLE `companies`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_companies_country_status` (`country_id`,`status`),
  ADD KEY `fk_companies_currency` (`base_currency_id`),
  ADD KEY `fk_companies_city` (`city_id`),
  ADD KEY `idx_companies_manager` (`manager_user_id`);

--
-- فهارس للجدول `company_cities`
--
ALTER TABLE `company_cities`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_company_city` (`company_id`,`city_id`),
  ADD KEY `fk_cc_city` (`city_id`);

--
-- فهارس للجدول `company_currencies`
--
ALTER TABLE `company_currencies`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_company_currency` (`company_id`,`currency_id`),
  ADD KEY `fk_ccur_currency` (`currency_id`);

--
-- فهارس للجدول `company_exchange_rate_logs`
--
ALTER TABLE `company_exchange_rate_logs`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_cerl_company` (`company_id`,`currency_id`,`created_at`),
  ADD KEY `fk_cerl_currency` (`currency_id`);

--
-- فهارس للجدول `company_fee_policies`
--
ALTER TABLE `company_fee_policies`
  ADD PRIMARY KEY (`company_id`),
  ADD KEY `fk_cfp_user` (`updated_by_user_id`);

--
-- فهارس للجدول `company_financial_settings`
--
ALTER TABLE `company_financial_settings`
  ADD PRIMARY KEY (`company_id`),
  ADD KEY `fk_company_fin_settings_user` (`updated_by_user_id`);

--
-- فهارس للجدول `company_images`
--
ALTER TABLE `company_images`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_company_image_order` (`company_id`,`image_order`),
  ADD KEY `idx_company_images_status_order` (`company_id`,`status`,`image_order`);

--
-- فهارس للجدول `company_role_permissions`
--
ALTER TABLE `company_role_permissions`
  ADD PRIMARY KEY (`company_id`,`role_id`,`permission_id`),
  ADD KEY `idx_crp_role` (`role_id`),
  ADD KEY `idx_crp_permission` (`permission_id`);

--
-- فهارس للجدول `company_settlements`
--
ALTER TABLE `company_settlements`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_settlements_company` (`company_id`),
  ADD KEY `fk_settlements_agent` (`agent_id`),
  ADD KEY `fk_settlements_currency` (`currency_id`),
  ADD KEY `fk_settlements_user` (`created_by_user_id`);

--
-- فهارس للجدول `company_users`
--
ALTER TABLE `company_users`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_company_user` (`company_id`,`user_id`),
  ADD KEY `fk_company_users_user` (`user_id`);

--
-- فهارس للجدول `contact_branches`
--
ALTER TABLE `contact_branches`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_contact_branches_status_order` (`status`,`sort_order`,`id`);

--
-- فهارس للجدول `contact_channels`
--
ALTER TABLE `contact_channels`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_contact_channels_status_order` (`status`,`sort_order`,`id`),
  ADD KEY `fk_contact_channels_created_by` (`created_by`),
  ADD KEY `fk_contact_channels_updated_by` (`updated_by`);

--
-- فهارس للجدول `contact_messages`
--
ALTER TABLE `contact_messages`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_contact_messages_status_created` (`status`,`created_at`),
  ADD KEY `idx_contact_messages_email` (`email`);

--
-- فهارس للجدول `countries`
--
ALTER TABLE `countries`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `code` (`code`);

--
-- فهارس للجدول `currencies`
--
ALTER TABLE `currencies`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `code` (`code`);

--
-- فهارس للجدول `customers`
--
ALTER TABLE `customers`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `user_id` (`user_id`),
  ADD KEY `fk_customers_country` (`country_id`),
  ADD KEY `fk_customers_city` (`city_id`);

--
-- فهارس للجدول `exchange_rates`
--
ALTER TABLE `exchange_rates`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_exchange_pair_date` (`base_currency_id`,`quote_currency_id`,`effective_at`),
  ADD KEY `fk_exchange_quote_currency` (`quote_currency_id`),
  ADD KEY `fk_exchange_created_by` (`created_by`);

--
-- فهارس للجدول `expenses`
--
ALTER TABLE `expenses`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_expenses_company` (`company_id`),
  ADD KEY `fk_expenses_currency` (`currency_id`),
  ADD KEY `fk_expenses_user` (`recorded_by_user_id`);

--
-- فهارس للجدول `invoices`
--
ALTER TABLE `invoices`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `invoice_number` (`invoice_number`),
  ADD KEY `idx_invoices_booking_date` (`booking_id`,`created_at`),
  ADD KEY `fk_invoices_payment` (`payment_id`),
  ADD KEY `fk_invoices_currency` (`currency_id`);

--
-- فهارس للجدول `invoice_lines`
--
ALTER TABLE `invoice_lines`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_invoice_lines_invoice` (`invoice_id`);

--
-- فهارس للجدول `languages`
--
ALTER TABLE `languages`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_languages_code` (`code`),
  ADD KEY `idx_languages_active` (`is_active`,`is_default`);

--
-- فهارس للجدول `login_attempts`
--
ALTER TABLE `login_attempts`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_login_attempts_email_ip_date` (`email`,`ip_address`,`attempted_at`);

--
-- فهارس للجدول `notifications`
--
ALTER TABLE `notifications`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_notifications_user_read` (`user_id`,`read_at`,`created_at`),
  ADD KEY `fk_notifications_company` (`company_id`);

--
-- فهارس للجدول `otp_challenges`
--
ALTER TABLE `otp_challenges`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_otp_challenge_id` (`challenge_id`),
  ADD KEY `idx_otp_destination_created` (`destination_hash`,`created_at`),
  ADD KEY `idx_otp_ip_created` (`ip_address`,`created_at`),
  ADD KEY `idx_otp_status_expires` (`status`,`expires_at`),
  ADD KEY `idx_otp_user_created` (`user_id`,`created_at`);

--
-- فهارس للجدول `otp_providers`
--
ALTER TABLE `otp_providers`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_otp_providers_type` (`provider_type`,`is_default`,`sort_order`),
  ADD KEY `fk_otp_providers_user` (`updated_by_user_id`);

--
-- فهارس للجدول `otp_provider_settings`
--
ALTER TABLE `otp_provider_settings`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_otp_provider_settings_user` (`updated_by_user_id`);

--
-- فهارس للجدول `otp_registration_payloads`
--
ALTER TABLE `otp_registration_payloads`
  ADD PRIMARY KEY (`challenge_id`),
  ADD KEY `fk_otp_registration_country` (`country_id`),
  ADD KEY `fk_otp_registration_city` (`city_id`);

--
-- فهارس للجدول `otp_settings`
--
ALTER TABLE `otp_settings`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_otp_settings_user` (`updated_by_user_id`);

--
-- فهارس للجدول `passengers`
--
ALTER TABLE `passengers`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_passengers_passport` (`passport_number`),
  ADD KEY `fk_passengers_customer` (`customer_id`);

--
-- فهارس للجدول `payments`
--
ALTER TABLE `payments`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_payments_booking` (`booking_id`),
  ADD KEY `fk_payments_currency` (`currency_id`),
  ADD KEY `fk_payments_receiver` (`received_by_user_id`);

--
-- فهارس للجدول `payment_attempts`
--
ALTER TABLE `payment_attempts`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_payment_attempt_idempotency` (`provider_code`,`idempotency_key`),
  ADD UNIQUE KEY `uq_payment_attempt_provider_payment` (`provider_code`,`provider_payment_id`),
  ADD UNIQUE KEY `uq_payment_attempt_provider_invoice` (`provider_code`,`provider_invoice_id`),
  ADD KEY `idx_payment_attempt_booking_state` (`booking_id`,`state`,`created_at`),
  ADD KEY `fk_payment_attempt_payment` (`payment_id`),
  ADD KEY `fk_payment_attempt_currency` (`currency_id`);

--
-- فهارس للجدول `payment_gateway_settings`
--
ALTER TABLE `payment_gateway_settings`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_gateway_provider_environment` (`provider_code`,`environment`),
  ADD KEY `fk_gateway_settings_user` (`updated_by_user_id`);

--
-- فهارس للجدول `payment_webhook_events`
--
ALTER TABLE `payment_webhook_events`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_payment_webhook_event` (`provider_code`,`event_id`),
  ADD KEY `idx_payment_webhook_status` (`processing_status`,`received_at`);

--
-- فهارس للجدول `permissions`
--
ALTER TABLE `permissions`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `code` (`code`);

--
-- فهارس للجدول `platform_fee_policy`
--
ALTER TABLE `platform_fee_policy`
  ADD PRIMARY KEY (`id`);

--
-- فهارس للجدول `public_page_settings`
--
ALTER TABLE `public_page_settings`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `page_key` (`page_key`);

--
-- فهارس للجدول `refunds`
--
ALTER TABLE `refunds`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_refunds_payment` (`payment_id`),
  ADD KEY `fk_refunds_currency` (`currency_id`),
  ADD KEY `fk_refunds_approver` (`approved_by_user_id`);

--
-- فهارس للجدول `roles`
--
ALTER TABLE `roles`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `code` (`code`);

--
-- فهارس للجدول `role_permissions`
--
ALTER TABLE `role_permissions`
  ADD PRIMARY KEY (`role_id`,`permission_id`),
  ADD KEY `fk_role_permissions_permission` (`permission_id`);

--
-- فهارس للجدول `routes`
--
ALTER TABLE `routes`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_routes_company_code` (`company_id`,`code`),
  ADD KEY `fk_routes_created_by` (`created_by`);

--
-- فهارس للجدول `route_segments`
--
ALTER TABLE `route_segments`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_route_segment` (`route_id`,`origin_stop_id`,`destination_stop_id`),
  ADD KEY `idx_segment_search` (`route_id`,`origin_order`,`destination_order`),
  ADD KEY `fk_segments_origin` (`origin_stop_id`),
  ADD KEY `fk_segments_destination` (`destination_stop_id`);

--
-- فهارس للجدول `route_stops`
--
ALTER TABLE `route_stops`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_route_stop_order` (`route_id`,`stop_order`),
  ADD UNIQUE KEY `uq_route_station` (`route_id`,`station_id`),
  ADD KEY `fk_route_stops_station` (`station_id`);

--
-- فهارس للجدول `route_subroutes`
--
ALTER TABLE `route_subroutes`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_subroutes_company_status` (`company_id`,`status`),
  ADD KEY `idx_subroutes_cities` (`origin_city_id`,`destination_city_id`),
  ADD KEY `fk_subroutes_destination_city` (`destination_city_id`),
  ADD KEY `fk_subroutes_currency` (`currency_id`),
  ADD KEY `fk_subroutes_created_by` (`created_by`);

--
-- فهارس للجدول `route_subroute_links`
--
ALTER TABLE `route_subroute_links`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_route_subroute` (`route_id`,`subroute_id`),
  ADD UNIQUE KEY `uq_route_subroute_order` (`route_id`,`stop_order`),
  ADD KEY `fk_route_subroute_links_subroute` (`subroute_id`),
  ADD KEY `fk_route_subroute_links_segment` (`route_segment_id`);

--
-- فهارس للجدول `security_settings`
--
ALTER TABLE `security_settings`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_security_settings_user` (`updated_by`);

--
-- فهارس للجدول `segment_prices`
--
ALTER TABLE `segment_prices`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_segment_prices_lookup` (`company_id`,`route_segment_id`,`currency_id`,`starts_at`,`ends_at`),
  ADD KEY `fk_segment_prices_segment` (`route_segment_id`),
  ADD KEY `fk_segment_prices_currency` (`currency_id`),
  ADD KEY `fk_segment_prices_creator` (`created_by`);

--
-- فهارس للجدول `site_identity_translations`
--
ALTER TABLE `site_identity_translations`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_site_identity_language` (`site_id`,`language_id`);

--
-- فهارس للجدول `site_settings`
--
ALTER TABLE `site_settings`
  ADD PRIMARY KEY (`id`);

--
-- فهارس للجدول `stations`
--
ALTER TABLE `stations`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_stations_city_name` (`city_id`,`name_ar`);

--
-- فهارس للجدول `tax_settings`
--
ALTER TABLE `tax_settings`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_tax_settings_user` (`updated_by_user_id`);

--
-- فهارس للجدول `tickets`
--
ALTER TABLE `tickets`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `ticket_number` (`ticket_number`),
  ADD UNIQUE KEY `qr_token` (`qr_token`),
  ADD KEY `fk_tickets_booking` (`booking_id`),
  ADD KEY `fk_tickets_passenger` (`booking_passenger_id`),
  ADD KEY `fk_tickets_seat` (`booking_seat_id`),
  ADD KEY `fk_tickets_currency` (`currency_id`);

--
-- فهارس للجدول `translations`
--
ALTER TABLE `translations`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_translations_language_key` (`language_id`,`translation_key_id`),
  ADD KEY `idx_translations_key` (`translation_key_id`),
  ADD KEY `fk_translations_user` (`updated_by`);

--
-- فهارس للجدول `translation_keys`
--
ALTER TABLE `translation_keys`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_translation_keys_name` (`key_name`);

--
-- فهارس للجدول `trips`
--
ALTER TABLE `trips`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_trips_company_number_date` (`company_id`,`trip_number`,`departure_at`),
  ADD KEY `idx_trips_search` (`company_id`,`route_id`,`status`,`departure_at`),
  ADD KEY `idx_trips_route_subroute` (`route_subroute_id`),
  ADD KEY `idx_trips_recurrence_group` (`recurrence_group`,`departure_at`),
  ADD KEY `fk_trips_route` (`route_id`),
  ADD KEY `fk_trips_bus` (`bus_id`),
  ADD KEY `fk_trips_creator` (`created_by`);

--
-- فهارس للجدول `trip_display_settings`
--
ALTER TABLE `trip_display_settings`
  ADD PRIMARY KEY (`id`);

--
-- فهارس للجدول `trip_price_change_logs`
--
ALTER TABLE `trip_price_change_logs`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_trip_price_change_trip_segment` (`trip_id`,`route_segment_id`,`created_at`),
  ADD KEY `fk_trip_price_change_segment` (`route_segment_id`),
  ADD KEY `fk_trip_price_change_currency` (`currency_id`),
  ADD KEY `fk_trip_price_change_user` (`changed_by`);

--
-- فهارس للجدول `trip_reviews`
--
ALTER TABLE `trip_reviews`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_trip_reviews_booking` (`booking_id`),
  ADD KEY `idx_trip_reviews_trip_status` (`trip_id`,`status`),
  ADD KEY `fk_trip_reviews_customer` (`customer_id`);

--
-- فهارس للجدول `trip_seat_inventory`
--
ALTER TABLE `trip_seat_inventory`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_trip_inventory_seat` (`trip_id`,`bus_seat_id`),
  ADD KEY `fk_trip_inventory_seat` (`bus_seat_id`);

--
-- فهارس للجدول `trip_segment_prices`
--
ALTER TABLE `trip_segment_prices`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_trip_segment_price` (`trip_id`,`route_segment_id`,`currency_id`),
  ADD KEY `fk_trip_segment_prices_segment` (`route_segment_id`),
  ADD KEY `fk_trip_segment_prices_currency` (`currency_id`),
  ADD KEY `fk_trip_segment_prices_source` (`source_price_id`);

--
-- فهارس للجدول `users`
--
ALTER TABLE `users`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `email` (`email`),
  ADD UNIQUE KEY `username` (`username`),
  ADD UNIQUE KEY `phone` (`phone`);

--
-- فهارس للجدول `user_devices`
--
ALTER TABLE `user_devices`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_user_device` (`user_id`,`device_identifier`);

--
-- فهارس للجدول `user_language_preferences`
--
ALTER TABLE `user_language_preferences`
  ADD PRIMARY KEY (`user_id`),
  ADD KEY `fk_user_language_language` (`language_id`);

--
-- فهارس للجدول `user_roles`
--
ALTER TABLE `user_roles`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_user_roles_scope` (`user_id`,`role_id`,`company_id`),
  ADD KEY `fk_user_roles_role` (`role_id`),
  ADD KEY `fk_user_roles_company` (`company_id`);

--
-- فهارس للجدول `user_sessions`
--
ALTER TABLE `user_sessions`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_user_sessions_hash` (`session_hash`),
  ADD KEY `idx_user_sessions_user_status` (`user_id`,`status`,`last_activity_at`),
  ADD KEY `idx_user_sessions_expiry` (`status`,`expires_at`);

--
-- فهارس للجدول `vouchers`
--
ALTER TABLE `vouchers`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_vouchers_company_number` (`company_id`,`voucher_number`),
  ADD KEY `idx_vouchers_company_date` (`company_id`,`created_at`),
  ADD KEY `idx_vouchers_type_status` (`voucher_type`,`status`),
  ADD KEY `idx_vouchers_party` (`party_type`,`party_id`),
  ADD KEY `fk_vouchers_currency` (`currency_id`),
  ADD KEY `fk_vouchers_account` (`account_id`),
  ADD KEY `fk_vouchers_bank` (`bank_id`),
  ADD KEY `fk_vouchers_booking` (`booking_id`),
  ADD KEY `fk_vouchers_user` (`created_by_user_id`);

--
-- AUTO_INCREMENT for dumped tables
--

--
-- AUTO_INCREMENT for table `accounts`
--
ALTER TABLE `accounts`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- AUTO_INCREMENT for table `account_transactions`
--
ALTER TABLE `account_transactions`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=11;

--
-- AUTO_INCREMENT for table `agents`
--
ALTER TABLE `agents`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=6;

--
-- AUTO_INCREMENT for table `agent_commissions`
--
ALTER TABLE `agent_commissions`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=5;

--
-- AUTO_INCREMENT for table `agent_wallets`
--
ALTER TABLE `agent_wallets`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=7;

--
-- AUTO_INCREMENT for table `agent_wallet_transactions`
--
ALTER TABLE `agent_wallet_transactions`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=7;

--
-- AUTO_INCREMENT for table `api_tokens`
--
ALTER TABLE `api_tokens`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `audit_logs`
--
ALTER TABLE `audit_logs`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=432;

--
-- AUTO_INCREMENT for table `banks`
--
ALTER TABLE `banks`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=7;

--
-- AUTO_INCREMENT for table `bookings`
--
ALTER TABLE `bookings`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=68;

--
-- AUTO_INCREMENT for table `booking_passengers`
--
ALTER TABLE `booking_passengers`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=31;

--
-- AUTO_INCREMENT for table `booking_requests`
--
ALTER TABLE `booking_requests`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=5;

--
-- AUTO_INCREMENT for table `booking_request_logs`
--
ALTER TABLE `booking_request_logs`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=9;

--
-- AUTO_INCREMENT for table `booking_seats`
--
ALTER TABLE `booking_seats`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=31;

--
-- AUTO_INCREMENT for table `booking_segments`
--
ALTER TABLE `booking_segments`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=68;

--
-- AUTO_INCREMENT for table `buses`
--
ALTER TABLE `buses`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=8;

--
-- AUTO_INCREMENT for table `bus_layout_elements`
--
ALTER TABLE `bus_layout_elements`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=3;

--
-- AUTO_INCREMENT for table `bus_seats`
--
ALTER TABLE `bus_seats`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=166;

--
-- AUTO_INCREMENT for table `cities`
--
ALTER TABLE `cities`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=27;

--
-- AUTO_INCREMENT for table `cms_media`
--
ALTER TABLE `cms_media`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `cms_media_folders`
--
ALTER TABLE `cms_media_folders`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- AUTO_INCREMENT for table `cms_menus`
--
ALTER TABLE `cms_menus`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=18;

--
-- AUTO_INCREMENT for table `cms_pages`
--
ALTER TABLE `cms_pages`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=13;

--
-- AUTO_INCREMENT for table `cms_page_versions`
--
ALTER TABLE `cms_page_versions`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=8;

--
-- AUTO_INCREMENT for table `cms_redirects`
--
ALTER TABLE `cms_redirects`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- AUTO_INCREMENT for table `cms_sections`
--
ALTER TABLE `cms_sections`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=30;

--
-- AUTO_INCREMENT for table `companies`
--
ALTER TABLE `companies`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=5;

--
-- AUTO_INCREMENT for table `company_cities`
--
ALTER TABLE `company_cities`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- AUTO_INCREMENT for table `company_currencies`
--
ALTER TABLE `company_currencies`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=3;

--
-- AUTO_INCREMENT for table `company_exchange_rate_logs`
--
ALTER TABLE `company_exchange_rate_logs`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- AUTO_INCREMENT for table `company_images`
--
ALTER TABLE `company_images`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=18;

--
-- AUTO_INCREMENT for table `company_settlements`
--
ALTER TABLE `company_settlements`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `company_users`
--
ALTER TABLE `company_users`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=6;

--
-- AUTO_INCREMENT for table `contact_branches`
--
ALTER TABLE `contact_branches`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- AUTO_INCREMENT for table `contact_channels`
--
ALTER TABLE `contact_channels`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=6;

--
-- AUTO_INCREMENT for table `contact_messages`
--
ALTER TABLE `contact_messages`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- AUTO_INCREMENT for table `countries`
--
ALTER TABLE `countries`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=5;

--
-- AUTO_INCREMENT for table `currencies`
--
ALTER TABLE `currencies`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=5;

--
-- AUTO_INCREMENT for table `customers`
--
ALTER TABLE `customers`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=17;

--
-- AUTO_INCREMENT for table `exchange_rates`
--
ALTER TABLE `exchange_rates`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- AUTO_INCREMENT for table `expenses`
--
ALTER TABLE `expenses`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- AUTO_INCREMENT for table `invoices`
--
ALTER TABLE `invoices`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=3;

--
-- AUTO_INCREMENT for table `invoice_lines`
--
ALTER TABLE `invoice_lines`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=3;

--
-- AUTO_INCREMENT for table `languages`
--
ALTER TABLE `languages`
  MODIFY `id` smallint(5) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=3;

--
-- AUTO_INCREMENT for table `login_attempts`
--
ALTER TABLE `login_attempts`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=104;

--
-- AUTO_INCREMENT for table `notifications`
--
ALTER TABLE `notifications`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=99;

--
-- AUTO_INCREMENT for table `otp_challenges`
--
ALTER TABLE `otp_challenges`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=31;

--
-- AUTO_INCREMENT for table `otp_providers`
--
ALTER TABLE `otp_providers`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=8;

--
-- AUTO_INCREMENT for table `passengers`
--
ALTER TABLE `passengers`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=31;

--
-- AUTO_INCREMENT for table `payments`
--
ALTER TABLE `payments`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=26;

--
-- AUTO_INCREMENT for table `payment_attempts`
--
ALTER TABLE `payment_attempts`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=5;

--
-- AUTO_INCREMENT for table `payment_gateway_settings`
--
ALTER TABLE `payment_gateway_settings`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- AUTO_INCREMENT for table `payment_webhook_events`
--
ALTER TABLE `payment_webhook_events`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=3;

--
-- AUTO_INCREMENT for table `permissions`
--
ALTER TABLE `permissions`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=544365;

--
-- AUTO_INCREMENT for table `public_page_settings`
--
ALTER TABLE `public_page_settings`
  MODIFY `id` tinyint(3) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=256;

--
-- AUTO_INCREMENT for table `refunds`
--
ALTER TABLE `refunds`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- AUTO_INCREMENT for table `roles`
--
ALTER TABLE `roles`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=106581;

--
-- AUTO_INCREMENT for table `routes`
--
ALTER TABLE `routes`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=10;

--
-- AUTO_INCREMENT for table `route_segments`
--
ALTER TABLE `route_segments`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=5;

--
-- AUTO_INCREMENT for table `route_stops`
--
ALTER TABLE `route_stops`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=9;

--
-- AUTO_INCREMENT for table `route_subroutes`
--
ALTER TABLE `route_subroutes`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=6;

--
-- AUTO_INCREMENT for table `route_subroute_links`
--
ALTER TABLE `route_subroute_links`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=5;

--
-- AUTO_INCREMENT for table `segment_prices`
--
ALTER TABLE `segment_prices`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=5;

--
-- AUTO_INCREMENT for table `site_identity_translations`
--
ALTER TABLE `site_identity_translations`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `stations`
--
ALTER TABLE `stations`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=9;

--
-- AUTO_INCREMENT for table `tickets`
--
ALTER TABLE `tickets`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=20;

--
-- AUTO_INCREMENT for table `translations`
--
ALTER TABLE `translations`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=69;

--
-- AUTO_INCREMENT for table `translation_keys`
--
ALTER TABLE `translation_keys`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=35;

--
-- AUTO_INCREMENT for table `trips`
--
ALTER TABLE `trips`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=43;

--
-- AUTO_INCREMENT for table `trip_price_change_logs`
--
ALTER TABLE `trip_price_change_logs`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=3;

--
-- AUTO_INCREMENT for table `trip_reviews`
--
ALTER TABLE `trip_reviews`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `trip_seat_inventory`
--
ALTER TABLE `trip_seat_inventory`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2320;

--
-- AUTO_INCREMENT for table `trip_segment_prices`
--
ALTER TABLE `trip_segment_prices`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=105;

--
-- AUTO_INCREMENT for table `users`
--
ALTER TABLE `users`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=29;

--
-- AUTO_INCREMENT for table `user_devices`
--
ALTER TABLE `user_devices`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=26;

--
-- AUTO_INCREMENT for table `user_roles`
--
ALTER TABLE `user_roles`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=27;

--
-- AUTO_INCREMENT for table `user_sessions`
--
ALTER TABLE `user_sessions`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=30;

--
-- AUTO_INCREMENT for table `vouchers`
--
ALTER TABLE `vouchers`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- القيود المفروضة على الجداول الملقاة
--

--
-- قيود الجداول `accounts`
--
ALTER TABLE `accounts`
  ADD CONSTRAINT `fk_accounts_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_accounts_currency` FOREIGN KEY (`currency_id`) REFERENCES `currencies` (`id`);

--
-- قيود الجداول `account_transactions`
--
ALTER TABLE `account_transactions`
  ADD CONSTRAINT `fk_account_transactions_account` FOREIGN KEY (`account_id`) REFERENCES `accounts` (`id`),
  ADD CONSTRAINT `fk_account_transactions_booking` FOREIGN KEY (`booking_id`) REFERENCES `bookings` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_account_transactions_user` FOREIGN KEY (`created_by_user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL;

--
-- قيود الجداول `agents`
--
ALTER TABLE `agents`
  ADD CONSTRAINT `fk_agents_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_agents_country` FOREIGN KEY (`country_id`) REFERENCES `countries` (`id`),
  ADD CONSTRAINT `fk_agents_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE;

--
-- قيود الجداول `agent_commissions`
--
ALTER TABLE `agent_commissions`
  ADD CONSTRAINT `fk_agent_commissions_agent` FOREIGN KEY (`agent_id`) REFERENCES `agents` (`id`),
  ADD CONSTRAINT `fk_agent_commissions_booking` FOREIGN KEY (`booking_id`) REFERENCES `bookings` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_agent_commissions_currency` FOREIGN KEY (`currency_id`) REFERENCES `currencies` (`id`);

--
-- قيود الجداول `agent_wallets`
--
ALTER TABLE `agent_wallets`
  ADD CONSTRAINT `fk_agent_wallet_agent` FOREIGN KEY (`agent_id`) REFERENCES `agents` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_agent_wallet_currency` FOREIGN KEY (`currency_id`) REFERENCES `currencies` (`id`);

--
-- قيود الجداول `agent_wallet_transactions`
--
ALTER TABLE `agent_wallet_transactions`
  ADD CONSTRAINT `fk_wallet_transactions_booking` FOREIGN KEY (`booking_id`) REFERENCES `bookings` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_wallet_transactions_user` FOREIGN KEY (`performed_by_user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_wallet_transactions_wallet` FOREIGN KEY (`agent_wallet_id`) REFERENCES `agent_wallets` (`id`);

--
-- قيود الجداول `api_tokens`
--
ALTER TABLE `api_tokens`
  ADD CONSTRAINT `fk_api_tokens_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE;

--
-- قيود الجداول `banks`
--
ALTER TABLE `banks`
  ADD CONSTRAINT `fk_banks_currency` FOREIGN KEY (`currency_id`) REFERENCES `currencies` (`id`);

--
-- قيود الجداول `bookings`
--
ALTER TABLE `bookings`
  ADD CONSTRAINT `fk_bookings_agent` FOREIGN KEY (`agent_id`) REFERENCES `agents` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_bookings_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`),
  ADD CONSTRAINT `fk_bookings_creator` FOREIGN KEY (`created_by_user_id`) REFERENCES `users` (`id`),
  ADD CONSTRAINT `fk_bookings_currency` FOREIGN KEY (`currency_id`) REFERENCES `currencies` (`id`),
  ADD CONSTRAINT `fk_bookings_customer` FOREIGN KEY (`customer_id`) REFERENCES `customers` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_bookings_trip` FOREIGN KEY (`trip_id`) REFERENCES `trips` (`id`);

--
-- قيود الجداول `booking_passengers`
--
ALTER TABLE `booking_passengers`
  ADD CONSTRAINT `fk_booking_passengers_booking` FOREIGN KEY (`booking_id`) REFERENCES `bookings` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_booking_passengers_passenger` FOREIGN KEY (`passenger_id`) REFERENCES `passengers` (`id`);

--
-- قيود الجداول `booking_requests`
--
ALTER TABLE `booking_requests`
  ADD CONSTRAINT `fk_breq_agent` FOREIGN KEY (`agent_id`) REFERENCES `agents` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_breq_booking` FOREIGN KEY (`booking_id`) REFERENCES `bookings` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_breq_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_breq_currency` FOREIGN KEY (`currency_id`) REFERENCES `currencies` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_breq_handler` FOREIGN KEY (`handled_by_user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_breq_requester` FOREIGN KEY (`requested_by_user_id`) REFERENCES `users` (`id`);

--
-- قيود الجداول `booking_request_logs`
--
ALTER TABLE `booking_request_logs`
  ADD CONSTRAINT `fk_breqlog_actor` FOREIGN KEY (`actor_user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_breqlog_request` FOREIGN KEY (`request_id`) REFERENCES `booking_requests` (`id`) ON DELETE CASCADE;

--
-- قيود الجداول `booking_seats`
--
ALTER TABLE `booking_seats`
  ADD CONSTRAINT `fk_booking_seats_booking` FOREIGN KEY (`booking_id`) REFERENCES `bookings` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_booking_seats_bus_seat` FOREIGN KEY (`bus_seat_id`) REFERENCES `bus_seats` (`id`),
  ADD CONSTRAINT `fk_booking_seats_passenger` FOREIGN KEY (`booking_passenger_id`) REFERENCES `booking_passengers` (`id`) ON DELETE CASCADE;

--
-- قيود الجداول `booking_segments`
--
ALTER TABLE `booking_segments`
  ADD CONSTRAINT `fk_booking_segments_booking` FOREIGN KEY (`booking_id`) REFERENCES `bookings` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_booking_segments_route_segment` FOREIGN KEY (`route_segment_id`) REFERENCES `route_segments` (`id`);

--
-- قيود الجداول `buses`
--
ALTER TABLE `buses`
  ADD CONSTRAINT `fk_buses_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE;

--
-- قيود الجداول `bus_layout_elements`
--
ALTER TABLE `bus_layout_elements`
  ADD CONSTRAINT `fk_bus_layout_elements_bus` FOREIGN KEY (`bus_id`) REFERENCES `buses` (`id`) ON DELETE CASCADE;

--
-- قيود الجداول `bus_seats`
--
ALTER TABLE `bus_seats`
  ADD CONSTRAINT `fk_bus_seats_bus` FOREIGN KEY (`bus_id`) REFERENCES `buses` (`id`) ON DELETE CASCADE;

--
-- قيود الجداول `cities`
--
ALTER TABLE `cities`
  ADD CONSTRAINT `fk_cities_country` FOREIGN KEY (`country_id`) REFERENCES `countries` (`id`) ON DELETE CASCADE;

--
-- قيود الجداول `cms_menus`
--
ALTER TABLE `cms_menus`
  ADD CONSTRAINT `cms_menus_ibfk_1` FOREIGN KEY (`parent_id`) REFERENCES `cms_menus` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `cms_menus_ibfk_2` FOREIGN KEY (`page_id`) REFERENCES `cms_pages` (`id`) ON DELETE SET NULL;

--
-- قيود الجداول `cms_page_versions`
--
ALTER TABLE `cms_page_versions`
  ADD CONSTRAINT `fk_cms_page_versions_page` FOREIGN KEY (`page_id`) REFERENCES `cms_pages` (`id`) ON DELETE CASCADE;

--
-- قيود الجداول `cms_sections`
--
ALTER TABLE `cms_sections`
  ADD CONSTRAINT `cms_sections_ibfk_1` FOREIGN KEY (`page_id`) REFERENCES `cms_pages` (`id`) ON DELETE CASCADE;

--
-- قيود الجداول `companies`
--
ALTER TABLE `companies`
  ADD CONSTRAINT `fk_companies_city` FOREIGN KEY (`city_id`) REFERENCES `cities` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_companies_country` FOREIGN KEY (`country_id`) REFERENCES `countries` (`id`),
  ADD CONSTRAINT `fk_companies_currency` FOREIGN KEY (`base_currency_id`) REFERENCES `currencies` (`id`);

--
-- قيود الجداول `company_cities`
--
ALTER TABLE `company_cities`
  ADD CONSTRAINT `fk_cc_city` FOREIGN KEY (`city_id`) REFERENCES `cities` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_cc_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE;

--
-- قيود الجداول `company_currencies`
--
ALTER TABLE `company_currencies`
  ADD CONSTRAINT `fk_ccur_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_ccur_currency` FOREIGN KEY (`currency_id`) REFERENCES `currencies` (`id`) ON DELETE CASCADE;

--
-- قيود الجداول `company_exchange_rate_logs`
--
ALTER TABLE `company_exchange_rate_logs`
  ADD CONSTRAINT `fk_cerl_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_cerl_currency` FOREIGN KEY (`currency_id`) REFERENCES `currencies` (`id`) ON DELETE CASCADE;

--
-- قيود الجداول `company_fee_policies`
--
ALTER TABLE `company_fee_policies`
  ADD CONSTRAINT `fk_cfp_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_cfp_user` FOREIGN KEY (`updated_by_user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL;

--
-- قيود الجداول `company_financial_settings`
--
ALTER TABLE `company_financial_settings`
  ADD CONSTRAINT `fk_company_fin_settings_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_company_fin_settings_user` FOREIGN KEY (`updated_by_user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL;

--
-- قيود الجداول `company_images`
--
ALTER TABLE `company_images`
  ADD CONSTRAINT `fk_company_images_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE;

--
-- قيود الجداول `company_role_permissions`
--
ALTER TABLE `company_role_permissions`
  ADD CONSTRAINT `fk_crp_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_crp_permission` FOREIGN KEY (`permission_id`) REFERENCES `permissions` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_crp_role` FOREIGN KEY (`role_id`) REFERENCES `roles` (`id`) ON DELETE CASCADE;

--
-- قيود الجداول `company_settlements`
--
ALTER TABLE `company_settlements`
  ADD CONSTRAINT `fk_settlements_agent` FOREIGN KEY (`agent_id`) REFERENCES `agents` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_settlements_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_settlements_currency` FOREIGN KEY (`currency_id`) REFERENCES `currencies` (`id`),
  ADD CONSTRAINT `fk_settlements_user` FOREIGN KEY (`created_by_user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL;

--
-- قيود الجداول `company_users`
--
ALTER TABLE `company_users`
  ADD CONSTRAINT `fk_company_users_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_company_users_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE;

--
-- قيود الجداول `contact_channels`
--
ALTER TABLE `contact_channels`
  ADD CONSTRAINT `fk_contact_channels_created_by` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_contact_channels_updated_by` FOREIGN KEY (`updated_by`) REFERENCES `users` (`id`) ON DELETE SET NULL;

--
-- قيود الجداول `customers`
--
ALTER TABLE `customers`
  ADD CONSTRAINT `fk_customers_city` FOREIGN KEY (`city_id`) REFERENCES `cities` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_customers_country` FOREIGN KEY (`country_id`) REFERENCES `countries` (`id`),
  ADD CONSTRAINT `fk_customers_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE;

--
-- قيود الجداول `exchange_rates`
--
ALTER TABLE `exchange_rates`
  ADD CONSTRAINT `fk_exchange_base_currency` FOREIGN KEY (`base_currency_id`) REFERENCES `currencies` (`id`),
  ADD CONSTRAINT `fk_exchange_created_by` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_exchange_quote_currency` FOREIGN KEY (`quote_currency_id`) REFERENCES `currencies` (`id`);

--
-- قيود الجداول `expenses`
--
ALTER TABLE `expenses`
  ADD CONSTRAINT `fk_expenses_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_expenses_currency` FOREIGN KEY (`currency_id`) REFERENCES `currencies` (`id`),
  ADD CONSTRAINT `fk_expenses_user` FOREIGN KEY (`recorded_by_user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL;

--
-- قيود الجداول `invoices`
--
ALTER TABLE `invoices`
  ADD CONSTRAINT `fk_invoices_booking` FOREIGN KEY (`booking_id`) REFERENCES `bookings` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_invoices_currency` FOREIGN KEY (`currency_id`) REFERENCES `currencies` (`id`),
  ADD CONSTRAINT `fk_invoices_payment` FOREIGN KEY (`payment_id`) REFERENCES `payments` (`id`) ON DELETE SET NULL;

--
-- قيود الجداول `invoice_lines`
--
ALTER TABLE `invoice_lines`
  ADD CONSTRAINT `fk_invoice_lines_invoice` FOREIGN KEY (`invoice_id`) REFERENCES `invoices` (`id`) ON DELETE CASCADE;

--
-- قيود الجداول `notifications`
--
ALTER TABLE `notifications`
  ADD CONSTRAINT `fk_notifications_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_notifications_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE;

--
-- قيود الجداول `otp_challenges`
--
ALTER TABLE `otp_challenges`
  ADD CONSTRAINT `fk_otp_challenges_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL;

--
-- قيود الجداول `otp_providers`
--
ALTER TABLE `otp_providers`
  ADD CONSTRAINT `fk_otp_providers_user` FOREIGN KEY (`updated_by_user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL;

--
-- قيود الجداول `otp_provider_settings`
--
ALTER TABLE `otp_provider_settings`
  ADD CONSTRAINT `fk_otp_provider_settings_user` FOREIGN KEY (`updated_by_user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL;

--
-- قيود الجداول `otp_registration_payloads`
--
ALTER TABLE `otp_registration_payloads`
  ADD CONSTRAINT `fk_otp_registration_challenge` FOREIGN KEY (`challenge_id`) REFERENCES `otp_challenges` (`challenge_id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_otp_registration_city` FOREIGN KEY (`city_id`) REFERENCES `cities` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_otp_registration_country` FOREIGN KEY (`country_id`) REFERENCES `countries` (`id`);

--
-- قيود الجداول `otp_settings`
--
ALTER TABLE `otp_settings`
  ADD CONSTRAINT `fk_otp_settings_user` FOREIGN KEY (`updated_by_user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL;

--
-- قيود الجداول `passengers`
--
ALTER TABLE `passengers`
  ADD CONSTRAINT `fk_passengers_customer` FOREIGN KEY (`customer_id`) REFERENCES `customers` (`id`) ON DELETE SET NULL;

--
-- قيود الجداول `payments`
--
ALTER TABLE `payments`
  ADD CONSTRAINT `fk_payments_booking` FOREIGN KEY (`booking_id`) REFERENCES `bookings` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_payments_currency` FOREIGN KEY (`currency_id`) REFERENCES `currencies` (`id`),
  ADD CONSTRAINT `fk_payments_receiver` FOREIGN KEY (`received_by_user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL;

--
-- قيود الجداول `payment_attempts`
--
ALTER TABLE `payment_attempts`
  ADD CONSTRAINT `fk_payment_attempt_booking` FOREIGN KEY (`booking_id`) REFERENCES `bookings` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_payment_attempt_currency` FOREIGN KEY (`currency_id`) REFERENCES `currencies` (`id`),
  ADD CONSTRAINT `fk_payment_attempt_payment` FOREIGN KEY (`payment_id`) REFERENCES `payments` (`id`) ON DELETE SET NULL;

--
-- قيود الجداول `payment_gateway_settings`
--
ALTER TABLE `payment_gateway_settings`
  ADD CONSTRAINT `fk_gateway_settings_user` FOREIGN KEY (`updated_by_user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL;

--
-- قيود الجداول `refunds`
--
ALTER TABLE `refunds`
  ADD CONSTRAINT `fk_refunds_approver` FOREIGN KEY (`approved_by_user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_refunds_currency` FOREIGN KEY (`currency_id`) REFERENCES `currencies` (`id`),
  ADD CONSTRAINT `fk_refunds_payment` FOREIGN KEY (`payment_id`) REFERENCES `payments` (`id`) ON DELETE CASCADE;

--
-- قيود الجداول `role_permissions`
--
ALTER TABLE `role_permissions`
  ADD CONSTRAINT `fk_role_permissions_permission` FOREIGN KEY (`permission_id`) REFERENCES `permissions` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_role_permissions_role` FOREIGN KEY (`role_id`) REFERENCES `roles` (`id`) ON DELETE CASCADE;

--
-- قيود الجداول `routes`
--
ALTER TABLE `routes`
  ADD CONSTRAINT `fk_routes_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_routes_created_by` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`) ON DELETE SET NULL;

--
-- قيود الجداول `route_segments`
--
ALTER TABLE `route_segments`
  ADD CONSTRAINT `fk_segments_destination` FOREIGN KEY (`destination_stop_id`) REFERENCES `route_stops` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_segments_origin` FOREIGN KEY (`origin_stop_id`) REFERENCES `route_stops` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_segments_route` FOREIGN KEY (`route_id`) REFERENCES `routes` (`id`) ON DELETE CASCADE;

--
-- قيود الجداول `route_stops`
--
ALTER TABLE `route_stops`
  ADD CONSTRAINT `fk_route_stops_route` FOREIGN KEY (`route_id`) REFERENCES `routes` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_route_stops_station` FOREIGN KEY (`station_id`) REFERENCES `stations` (`id`);

--
-- قيود الجداول `route_subroutes`
--
ALTER TABLE `route_subroutes`
  ADD CONSTRAINT `fk_subroutes_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_subroutes_created_by` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_subroutes_currency` FOREIGN KEY (`currency_id`) REFERENCES `currencies` (`id`),
  ADD CONSTRAINT `fk_subroutes_destination_city` FOREIGN KEY (`destination_city_id`) REFERENCES `cities` (`id`),
  ADD CONSTRAINT `fk_subroutes_origin_city` FOREIGN KEY (`origin_city_id`) REFERENCES `cities` (`id`);

--
-- قيود الجداول `route_subroute_links`
--
ALTER TABLE `route_subroute_links`
  ADD CONSTRAINT `fk_route_subroute_links_route` FOREIGN KEY (`route_id`) REFERENCES `routes` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_route_subroute_links_segment` FOREIGN KEY (`route_segment_id`) REFERENCES `route_segments` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_route_subroute_links_subroute` FOREIGN KEY (`subroute_id`) REFERENCES `route_subroutes` (`id`);

--
-- قيود الجداول `security_settings`
--
ALTER TABLE `security_settings`
  ADD CONSTRAINT `fk_security_settings_user` FOREIGN KEY (`updated_by`) REFERENCES `users` (`id`) ON DELETE SET NULL;

--
-- قيود الجداول `segment_prices`
--
ALTER TABLE `segment_prices`
  ADD CONSTRAINT `fk_segment_prices_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_segment_prices_creator` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_segment_prices_currency` FOREIGN KEY (`currency_id`) REFERENCES `currencies` (`id`),
  ADD CONSTRAINT `fk_segment_prices_segment` FOREIGN KEY (`route_segment_id`) REFERENCES `route_segments` (`id`) ON DELETE CASCADE;

--
-- قيود الجداول `stations`
--
ALTER TABLE `stations`
  ADD CONSTRAINT `fk_stations_city` FOREIGN KEY (`city_id`) REFERENCES `cities` (`id`) ON DELETE CASCADE;

--
-- قيود الجداول `tax_settings`
--
ALTER TABLE `tax_settings`
  ADD CONSTRAINT `fk_tax_settings_user` FOREIGN KEY (`updated_by_user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL;

--
-- قيود الجداول `tickets`
--
ALTER TABLE `tickets`
  ADD CONSTRAINT `fk_tickets_booking` FOREIGN KEY (`booking_id`) REFERENCES `bookings` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_tickets_currency` FOREIGN KEY (`currency_id`) REFERENCES `currencies` (`id`),
  ADD CONSTRAINT `fk_tickets_passenger` FOREIGN KEY (`booking_passenger_id`) REFERENCES `booking_passengers` (`id`),
  ADD CONSTRAINT `fk_tickets_seat` FOREIGN KEY (`booking_seat_id`) REFERENCES `booking_seats` (`id`);

--
-- قيود الجداول `translations`
--
ALTER TABLE `translations`
  ADD CONSTRAINT `fk_translations_key` FOREIGN KEY (`translation_key_id`) REFERENCES `translation_keys` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_translations_language` FOREIGN KEY (`language_id`) REFERENCES `languages` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_translations_user` FOREIGN KEY (`updated_by`) REFERENCES `users` (`id`) ON DELETE SET NULL;

--
-- قيود الجداول `trips`
--
ALTER TABLE `trips`
  ADD CONSTRAINT `fk_trips_bus` FOREIGN KEY (`bus_id`) REFERENCES `buses` (`id`),
  ADD CONSTRAINT `fk_trips_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_trips_creator` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_trips_route` FOREIGN KEY (`route_id`) REFERENCES `routes` (`id`),
  ADD CONSTRAINT `fk_trips_subroute` FOREIGN KEY (`route_subroute_id`) REFERENCES `route_subroutes` (`id`) ON DELETE SET NULL;

--
-- قيود الجداول `trip_price_change_logs`
--
ALTER TABLE `trip_price_change_logs`
  ADD CONSTRAINT `fk_trip_price_change_currency` FOREIGN KEY (`currency_id`) REFERENCES `currencies` (`id`),
  ADD CONSTRAINT `fk_trip_price_change_segment` FOREIGN KEY (`route_segment_id`) REFERENCES `route_segments` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_trip_price_change_trip` FOREIGN KEY (`trip_id`) REFERENCES `trips` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_trip_price_change_user` FOREIGN KEY (`changed_by`) REFERENCES `users` (`id`) ON DELETE SET NULL;

--
-- قيود الجداول `trip_reviews`
--
ALTER TABLE `trip_reviews`
  ADD CONSTRAINT `fk_trip_reviews_booking` FOREIGN KEY (`booking_id`) REFERENCES `bookings` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_trip_reviews_customer` FOREIGN KEY (`customer_id`) REFERENCES `customers` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_trip_reviews_trip` FOREIGN KEY (`trip_id`) REFERENCES `trips` (`id`) ON DELETE CASCADE;

--
-- قيود الجداول `trip_seat_inventory`
--
ALTER TABLE `trip_seat_inventory`
  ADD CONSTRAINT `fk_trip_inventory_seat` FOREIGN KEY (`bus_seat_id`) REFERENCES `bus_seats` (`id`),
  ADD CONSTRAINT `fk_trip_inventory_trip` FOREIGN KEY (`trip_id`) REFERENCES `trips` (`id`) ON DELETE CASCADE;

--
-- قيود الجداول `trip_segment_prices`
--
ALTER TABLE `trip_segment_prices`
  ADD CONSTRAINT `fk_trip_segment_prices_currency` FOREIGN KEY (`currency_id`) REFERENCES `currencies` (`id`),
  ADD CONSTRAINT `fk_trip_segment_prices_segment` FOREIGN KEY (`route_segment_id`) REFERENCES `route_segments` (`id`),
  ADD CONSTRAINT `fk_trip_segment_prices_source` FOREIGN KEY (`source_price_id`) REFERENCES `segment_prices` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_trip_segment_prices_trip` FOREIGN KEY (`trip_id`) REFERENCES `trips` (`id`) ON DELETE CASCADE;

--
-- قيود الجداول `user_devices`
--
ALTER TABLE `user_devices`
  ADD CONSTRAINT `fk_user_devices_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE;

--
-- قيود الجداول `user_language_preferences`
--
ALTER TABLE `user_language_preferences`
  ADD CONSTRAINT `fk_user_language_language` FOREIGN KEY (`language_id`) REFERENCES `languages` (`id`),
  ADD CONSTRAINT `fk_user_language_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE;

--
-- قيود الجداول `user_roles`
--
ALTER TABLE `user_roles`
  ADD CONSTRAINT `fk_user_roles_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_user_roles_role` FOREIGN KEY (`role_id`) REFERENCES `roles` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_user_roles_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE;

--
-- قيود الجداول `user_sessions`
--
ALTER TABLE `user_sessions`
  ADD CONSTRAINT `fk_user_sessions_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE;

--
-- قيود الجداول `vouchers`
--
ALTER TABLE `vouchers`
  ADD CONSTRAINT `fk_vouchers_account` FOREIGN KEY (`account_id`) REFERENCES `accounts` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_vouchers_bank` FOREIGN KEY (`bank_id`) REFERENCES `banks` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_vouchers_booking` FOREIGN KEY (`booking_id`) REFERENCES `bookings` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_vouchers_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_vouchers_currency` FOREIGN KEY (`currency_id`) REFERENCES `currencies` (`id`),
  ADD CONSTRAINT `fk_vouchers_user` FOREIGN KEY (`created_by_user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL;
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
