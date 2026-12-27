# جرد مخطط قاعدة بيانات هيا نسافر

أُنشئ هذا الجرد من استعادة `database/rihla.sql` في قاعدة MariaDB محلية مؤقتة ومعزولة، إصدار 10.11.14. لا يتضمن قيم صفوف أو كلمات مرور أو بيانات عملاء.

## ملخص الكائنات

| النوع | العدد |
|---|---:|
| جداول أساسية | 109 |
| عروض | 15 |
| علاقات المفاتيح الخارجية | 183 |
| الفهارس المسماة | 374 |
| إجراءات ودوال مخزنة | 37 |
| مشغلات | 9 |
| أحداث | 3 |

## الجداول والأعمدة والفهارس والعلاقات

### `accounts` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `company_id` | `bigint(20) unsigned` | لا | MUL | — |
| `currency_id` | `bigint(20) unsigned` | لا | MUL | — |
| `account_code` | `varchar(64)` | لا | — | — |
| `name_ar` | `varchar(180)` | لا | — | — |
| `account_type` | `enum('asset','liability','income','expense','equity')` | لا | — | — |
| `current_balance` | `decimal(14,2)` | لا | — | — |
| `is_active` | `tinyint(1)` | لا | — | — |

**الفهارس:**

- `fk_accounts_currency` — غير فريد; الأعمدة: `currency_id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `uq_accounts_company_code_currency` — فريد; الأعمدة: `company_id`, `account_code`, `currency_id`; النوع: `BTREE`.

**العلاقات:**

- `fk_accounts_company`: `company_id` → `companies.id`.
- `fk_accounts_currency`: `currency_id` → `currencies.id`.

### `account_transactions` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `account_id` | `bigint(20) unsigned` | لا | MUL | — |
| `currency_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `exchange_rate` | `decimal(18,8)` | نعم | — | — |
| `base_amount` | `decimal(18,2)` | نعم | — | — |
| `booking_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `transaction_type` | `varchar(64)` | لا | — | — |
| `entry_key` | `varchar(160)` | نعم | UNI | — |
| `debit_amount` | `decimal(14,2)` | لا | — | — |
| `credit_amount` | `decimal(14,2)` | لا | — | — |
| `is_reversal` | `tinyint(1)` | لا | — | — |
| `reversal_of_id` | `bigint(20) unsigned` | نعم | — | — |
| `reversed_at` | `datetime` | نعم | — | — |
| `reference_type` | `varchar(64)` | نعم | MUL | — |
| `reference_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `note_ar` | `varchar(500)` | نعم | — | — |
| `created_by_user_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `created_at` | `datetime` | لا | — | — |

**الفهارس:**

- `fk_account_transactions_booking` — غير فريد; الأعمدة: `booking_id`; النوع: `BTREE`.
- `fk_account_transactions_user` — غير فريد; الأعمدة: `created_by_user_id`; النوع: `BTREE`.
- `idx_account_transactions_account_date` — غير فريد; الأعمدة: `account_id`, `created_at`; النوع: `BTREE`.
- `idx_acc_tx_currency` — غير فريد; الأعمدة: `currency_id`; النوع: `BTREE`.
- `idx_acc_tx_reference` — غير فريد; الأعمدة: `reference_id`; النوع: `BTREE`.
- `idx_acc_tx_ref_reverse` — غير فريد; الأعمدة: `reference_type`, `reference_id`, `is_reversal`; النوع: `BTREE`.
- `idx_acc_tx_reversed` — غير فريد; الأعمدة: `booking_id`, `reversed_at`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `uq_acc_tx_entry_key` — فريد; الأعمدة: `entry_key`; النوع: `BTREE`.

**العلاقات:**

- `fk_account_transactions_account`: `account_id` → `accounts.id`.
- `fk_account_transactions_booking`: `booking_id` → `bookings.id`.
- `fk_account_transactions_user`: `created_by_user_id` → `users.id`.

### `agents` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `company_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `user_id` | `bigint(20) unsigned` | لا | UNI | — |
| `agent_code` | `char(10)` | نعم | UNI | — |
| `account_id` | `bigint(20) unsigned` | نعم | — | — |
| `country_id` | `bigint(20) unsigned` | لا | MUL | — |
| `latitude` | `decimal(10,7)` | نعم | — | — |
| `longitude` | `decimal(10,7)` | نعم | — | — |
| `commission_type` | `enum('percentage','fixed')` | لا | — | — |
| `commission_value` | `decimal(12,4)` | لا | — | — |
| `status` | `enum('active','financially_blocked','suspended')` | لا | — | — |
| `credit_enabled` | `tinyint(1)` | لا | — | — |
| `block_at_minimum_balance` | `tinyint(1)` | لا | — | — |
| `created_at` | `datetime` | لا | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `fk_agents_company` — غير فريد; الأعمدة: `company_id`; النوع: `BTREE`.
- `fk_agents_country` — غير فريد; الأعمدة: `country_id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `uq_agents_agent_code` — فريد; الأعمدة: `agent_code`; النوع: `BTREE`.
- `user_id` — فريد; الأعمدة: `user_id`; النوع: `BTREE`.

**العلاقات:**

- `fk_agents_company`: `company_id` → `companies.id`.
- `fk_agents_country`: `country_id` → `countries.id`.
- `fk_agents_user`: `user_id` → `users.id`.

### `agent_commissions` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `agent_id` | `bigint(20) unsigned` | لا | MUL | — |
| `booking_id` | `bigint(20) unsigned` | لا | MUL | — |
| `currency_id` | `bigint(20) unsigned` | لا | MUL | — |
| `commission_type` | `enum('percentage','fixed')` | لا | — | — |
| `rate_value` | `decimal(12,4)` | لا | — | — |
| `amount` | `decimal(14,2)` | لا | — | — |
| `original_amount` | `decimal(14,2)` | لا | — | — |
| `discount_amount` | `decimal(14,2)` | لا | — | — |
| `status` | `enum('pending','payable','paid','cancelled')` | لا | — | — |
| `entry_key` | `varchar(120)` | نعم | UNI | — |
| `created_at` | `datetime` | لا | — | — |

**الفهارس:**

- `fk_agent_commissions_booking` — غير فريد; الأعمدة: `booking_id`; النوع: `BTREE`.
- `fk_agent_commissions_currency` — غير فريد; الأعمدة: `currency_id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `uq_agent_commissions_entry_key` — فريد; الأعمدة: `entry_key`; النوع: `BTREE`.
- `uq_agent_commission_booking` — فريد; الأعمدة: `agent_id`, `booking_id`; النوع: `BTREE`.

**العلاقات:**

- `fk_agent_commissions_agent`: `agent_id` → `agents.id`.
- `fk_agent_commissions_booking`: `booking_id` → `bookings.id`.
- `fk_agent_commissions_currency`: `currency_id` → `currencies.id`.

### `agent_wallets` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `agent_id` | `bigint(20) unsigned` | لا | MUL | — |
| `currency_id` | `bigint(20) unsigned` | لا | MUL | — |
| `balance` | `decimal(14,2)` | لا | — | — |
| `credit_limit` | `decimal(14,2)` | لا | — | — |
| `used_debt` | `decimal(14,2)` | لا | — | — |
| `minimum_balance` | `decimal(14,2)` | لا | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `fk_agent_wallet_currency` — غير فريد; الأعمدة: `currency_id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `uq_agent_wallet_currency` — فريد; الأعمدة: `agent_id`, `currency_id`; النوع: `BTREE`.

**العلاقات:**

- `fk_agent_wallet_agent`: `agent_id` → `agents.id`.
- `fk_agent_wallet_currency`: `currency_id` → `currencies.id`.

### `agent_wallet_transactions` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `agent_wallet_id` | `bigint(20) unsigned` | لا | MUL | — |
| `booking_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `transaction_type` | `enum('top_up','deduction','booking','credit_usage','debt_payment','refund','settlement','commission','admin_adjustment','reversal')` | لا | — | — |
| `debit_amount` | `decimal(14,2)` | لا | — | — |
| `credit_amount` | `decimal(14,2)` | لا | — | — |
| `balance_before` | `decimal(14,2)` | لا | — | — |
| `balance_after` | `decimal(14,2)` | لا | — | — |
| `debt_before` | `decimal(14,2)` | لا | — | — |
| `debt_after` | `decimal(14,2)` | لا | — | — |
| `performed_by_user_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `reversal_of_transaction_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `entry_key` | `varchar(120)` | نعم | UNI | — |
| `reason` | `varchar(500)` | لا | — | — |
| `created_at` | `datetime` | لا | — | — |

**الفهارس:**

- `fk_wallet_transactions_booking` — غير فريد; الأعمدة: `booking_id`; النوع: `BTREE`.
- `fk_wallet_transactions_user` — غير فريد; الأعمدة: `performed_by_user_id`; النوع: `BTREE`.
- `idx_wallet_transactions_wallet_date` — غير فريد; الأعمدة: `agent_wallet_id`, `created_at`; النوع: `BTREE`.
- `idx_wallet_tx_reversal` — غير فريد; الأعمدة: `reversal_of_transaction_id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `uq_wallet_tx_entry_key` — فريد; الأعمدة: `entry_key`; النوع: `BTREE`.

**العلاقات:**

- `fk_wallet_transactions_booking`: `booking_id` → `bookings.id`.
- `fk_wallet_transactions_reversal`: `reversal_of_transaction_id` → `agent_wallet_transactions.id`.
- `fk_wallet_transactions_user`: `performed_by_user_id` → `users.id`.
- `fk_wallet_transactions_wallet`: `agent_wallet_id` → `agent_wallets.id`.

### `android_app_error_reports` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `user_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `occurred_at` | `datetime` | لا | — | — |
| `device_type` | `varchar(60)` | لا | — | — |
| `device_model` | `varchar(120)` | لا | — | — |
| `os_version` | `varchar(60)` | لا | — | — |
| `app_version` | `varchar(32)` | لا | MUL | — |
| `screen` | `varchar(160)` | لا | — | — |
| `operation` | `varchar(160)` | لا | — | — |
| `error_code` | `varchar(64)` | لا | — | — |
| `message` | `varchar(1000)` | لا | — | — |
| `details_json` | `text` | نعم | — | — |
| `status` | `enum('new','reviewing','fixed','unreproducible')` | لا | MUL | — |
| `reviewed_by` | `bigint(20) unsigned` | نعم | — | — |
| `reviewed_at` | `datetime` | نعم | — | — |
| `created_at` | `datetime` | لا | — | — |

**الفهارس:**

- `idx_aer_status` — غير فريد; الأعمدة: `status`, `created_at`; النوع: `BTREE`.
- `idx_aer_user` — غير فريد; الأعمدة: `user_id`; النوع: `BTREE`.
- `idx_aer_version` — غير فريد; الأعمدة: `app_version`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

**العلاقات:**

- `fk_aer_user`: `user_id` → `users.id`.

### `android_app_home_elements` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `element_type` | `enum('banner','text','quick_link')` | لا | — | — |
| `title_ar` | `varchar(200)` | لا | — | — |
| `title_en` | `varchar(200)` | لا | — | — |
| `body_ar` | `varchar(600)` | لا | — | — |
| `body_en` | `varchar(600)` | لا | — | — |
| `image_path` | `varchar(255)` | نعم | — | — |
| `link_url` | `varchar(255)` | لا | — | — |
| `link_target` | `varchar(64)` | لا | — | — |
| `is_visible` | `tinyint(1)` | لا | MUL | — |
| `sort_order` | `smallint(6)` | لا | — | — |
| `created_at` | `datetime` | لا | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `idx_ahe_visible_order` — غير فريد; الأعمدة: `is_visible`, `sort_order`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

### `android_app_sections` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `section_key` | `varchar(64)` | لا | UNI | — |
| `title_ar` | `varchar(160)` | لا | — | — |
| `title_en` | `varchar(160)` | لا | — | — |
| `description_ar` | `varchar(400)` | لا | — | — |
| `description_en` | `varchar(400)` | لا | — | — |
| `icon` | `varchar(80)` | لا | — | — |
| `image_path` | `varchar(255)` | نعم | — | — |
| `is_visible` | `tinyint(1)` | لا | — | — |
| `show_on_home` | `tinyint(1)` | لا | — | — |
| `show_in_nav` | `tinyint(1)` | لا | — | — |
| `requires_login` | `tinyint(1)` | لا | — | — |
| `sort_order` | `smallint(6)` | لا | — | — |
| `created_at` | `datetime` | لا | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `uq_aas_key` — فريد; الأعمدة: `section_key`; النوع: `BTREE`.

### `android_app_settings` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `tinyint(3) unsigned` | لا | PRI | — |
| `app_name` | `varchar(160)` | لا | — | — |
| `logo_path` | `varchar(255)` | نعم | — | — |
| `splash_logo_path` | `varchar(255)` | نعم | — | — |
| `splash_image_path` | `varchar(255)` | نعم | — | — |
| `primary_color` | `varchar(20)` | لا | — | — |
| `secondary_color` | `varchar(20)` | لا | — | — |
| `background_color` | `varchar(20)` | لا | — | — |
| `intro_text` | `varchar(600)` | لا | — | — |
| `api_url_development` | `varchar(255)` | لا | — | — |
| `api_url_staging` | `varchar(255)` | لا | — | — |
| `api_url_production` | `varchar(255)` | لا | — | — |
| `api_version` | `varchar(32)` | لا | — | — |
| `connect_timeout_seconds` | `smallint(5) unsigned` | لا | — | — |
| `response_timeout_seconds` | `smallint(5) unsigned` | لا | — | — |
| `maintenance_mode` | `tinyint(1)` | لا | — | — |
| `maintenance_message` | `varchar(600)` | لا | — | — |
| `last_connection_test_at` | `datetime` | نعم | — | — |
| `last_connection_test_status` | `varchar(60)` | لا | — | — |
| `trusted_api_hosts` | `text` | نعم | — | — |
| `updated_by` | `bigint(20) unsigned` | نعم | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |
| `support_email` | `varchar(190)` | لا | — | — |
| `support_phone` | `varchar(40)` | لا | — | — |
| `privacy_url` | `varchar(255)` | لا | — | — |
| `terms_url` | `varchar(255)` | لا | — | — |
| `play_store_url` | `varchar(255)` | لا | — | — |
| `default_language` | `varchar(12)` | لا | — | — |
| `allow_guest_browsing` | `tinyint(1)` | لا | — | — |
| `push_notifications_enabled` | `tinyint(1)` | لا | — | — |
| `show_support_contact` | `tinyint(1)` | لا | — | — |
| `seat_map_style` | `varchar(24)` | لا | — | — |
| `seat_map_template` | `varchar(24)` | لا | — | — |
| `seat_map_orientation` | `varchar(16)` | لا | — | — |
| `seat_map_show_legend` | `tinyint(1)` | لا | — | — |
| `seat_map_show_prices` | `tinyint(1)` | لا | — | — |
| `seat_map_show_gender` | `tinyint(1)` | لا | — | — |
| `seat_map_show_vehicle_shell` | `tinyint(1)` | لا | — | — |
| `seat_map_max_columns` | `tinyint(3) unsigned` | لا | — | — |
| `seat_numbering_visible` | `tinyint(1)` | لا | — | — |
| `seat_numbering_format` | `varchar(12)` | لا | — | — |
| `seat_numbering_prefix` | `varchar(12)` | لا | — | — |
| `seat_numbering_start` | `smallint(5) unsigned` | لا | — | — |
| `seat_numbering_order` | `varchar(20)` | لا | — | — |
| `seat_numbering_show_row_label` | `tinyint(1)` | لا | — | — |

**الفهارس:**

- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

### `android_app_versions` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `tinyint(3) unsigned` | لا | PRI | — |
| `latest_version` | `varchar(32)` | لا | — | — |
| `min_supported_version` | `varchar(32)` | لا | — | — |
| `update_type` | `enum('none','optional','forced')` | لا | — | — |
| `update_message` | `varchar(600)` | لا | — | — |
| `update_url` | `varchar(255)` | لا | — | — |
| `updated_by` | `bigint(20) unsigned` | نعم | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

### `api_tokens` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `user_id` | `bigint(20) unsigned` | لا | MUL | — |
| `token_name` | `varchar(120)` | لا | — | — |
| `token_hash` | `char(64)` | لا | UNI | — |
| `expires_at` | `datetime` | لا | — | — |
| `revoked_at` | `datetime` | نعم | — | — |
| `last_used_at` | `datetime` | نعم | — | — |
| `created_at` | `datetime` | لا | — | — |

**الفهارس:**

- `fk_api_tokens_user` — غير فريد; الأعمدة: `user_id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `token_hash` — فريد; الأعمدة: `token_hash`; النوع: `BTREE`.

**العلاقات:**

- `fk_api_tokens_user`: `user_id` → `users.id`.

### `audit_logs` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `user_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `company_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `action` | `varchar(100)` | لا | — | — |
| `entity_type` | `varchar(100)` | لا | — | — |
| `entity_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `old_values` | `longtext` | نعم | — | — |
| `new_values` | `longtext` | نعم | — | — |
| `ip_address` | `varchar(45)` | نعم | — | — |
| `user_agent` | `varchar(500)` | نعم | — | — |
| `created_at` | `datetime` | لا | — | — |
| `deleted_at` | `datetime` | نعم | — | — |
| `deleted_by_user_id` | `bigint(20) unsigned` | نعم | — | — |

**الفهارس:**

- `idx_audit_logs_company` — غير فريد; الأعمدة: `company_id`; النوع: `BTREE`.
- `idx_audit_logs_entity` — غير فريد; الأعمدة: `entity_id`; النوع: `BTREE`.
- `idx_audit_logs_user_date` — غير فريد; الأعمدة: `user_id`, `created_at`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

### `banks` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `name_ar` | `varchar(180)` | لا | — | — |
| `account_name_ar` | `varchar(180)` | لا | — | — |
| `account_number` | `varchar(128)` | لا | — | — |
| `iban` | `varchar(128)` | نعم | — | — |
| `branch_name_ar` | `varchar(180)` | نعم | — | — |
| `notes_ar` | `varchar(500)` | نعم | — | — |
| `currency_id` | `bigint(20) unsigned` | لا | MUL | — |
| `is_active` | `tinyint(1)` | لا | MUL | — |
| `created_at` | `datetime` | لا | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `fk_banks_currency` — غير فريد; الأعمدة: `currency_id`; النوع: `BTREE`.
- `idx_banks_active_name` — غير فريد; الأعمدة: `is_active`, `name_ar`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

**العلاقات:**

- `fk_banks_currency`: `currency_id` → `currencies.id`.

### `bookings` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `booking_number` | `varchar(32)` | لا | UNI | — |
| `company_id` | `bigint(20) unsigned` | لا | MUL | — |
| `trip_id` | `bigint(20) unsigned` | لا | MUL | — |
| `customer_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `agent_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `created_by_user_id` | `bigint(20) unsigned` | لا | MUL | — |
| `source` | `enum('website','admin','agent','android','iphone','api')` | لا | — | — |
| `currency_id` | `bigint(20) unsigned` | لا | MUL | — |
| `subtotal_amount` | `decimal(14,2)` | لا | — | — |
| `discount_amount` | `decimal(14,2)` | لا | — | — |
| `commission_amount` | `decimal(14,2)` | لا | — | — |
| `commission_original_amount` | `decimal(14,2)` | لا | — | — |
| `agent_commission_type` | `enum('percentage','fixed')` | نعم | — | — |
| `agent_commission_rate` | `decimal(12,4)` | لا | — | — |
| `company_cost_amount` | `decimal(14,2)` | لا | — | — |
| `company_payable_amount` | `decimal(14,2)` | لا | — | — |
| `platform_commission_amount` | `decimal(14,2)` | لا | — | — |
| `total_amount` | `decimal(14,2)` | لا | — | — |
| `tax_amount` | `decimal(14,2)` | نعم | — | — |
| `tax_rate` | `decimal(9,4)` | نعم | — | — |
| `tax_snapshot_json` | `longtext` | نعم | — | — |
| `exchange_rate_used` | `decimal(18,8)` | نعم | — | — |
| `base_amount` | `decimal(18,2)` | نعم | — | — |
| `status` | `enum('pending','confirmed','cancelled','rejected','completed','expired','deleted')` | لا | — | — |
| `payment_status` | `enum('unpaid','pending','paid','refunded')` | لا | — | — |
| `held_until` | `datetime` | لا | — | — |
| `confirmed_at` | `datetime` | نعم | — | — |
| `rejected_at` | `datetime` | نعم | — | — |
| `cancelled_at` | `datetime` | نعم | — | — |
| `cancellation_reason` | `varchar(500)` | نعم | — | — |
| `created_at` | `datetime` | لا | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |
| `deleted_at` | `datetime` | نعم | MUL | — |
| `deleted_by_user_id` | `bigint(20) unsigned` | نعم | — | — |

**الفهارس:**

- `booking_number` — فريد; الأعمدة: `booking_number`; النوع: `BTREE`.
- `fk_bookings_creator` — غير فريد; الأعمدة: `created_by_user_id`; النوع: `BTREE`.
- `fk_bookings_currency` — غير فريد; الأعمدة: `currency_id`; النوع: `BTREE`.
- `idx_bookings_agent` — غير فريد; الأعمدة: `agent_id`, `created_at`; النوع: `BTREE`.
- `idx_bookings_company_status` — غير فريد; الأعمدة: `company_id`, `status`, `created_at`; النوع: `BTREE`.
- `idx_bookings_customer` — غير فريد; الأعمدة: `customer_id`, `created_at`; النوع: `BTREE`.
- `idx_bookings_deleted` — غير فريد; الأعمدة: `deleted_at`; النوع: `BTREE`.
- `idx_bookings_trip_status` — غير فريد; الأعمدة: `trip_id`, `status`, `held_until`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

**العلاقات:**

- `fk_bookings_agent`: `agent_id` → `agents.id`.
- `fk_bookings_company`: `company_id` → `companies.id`.
- `fk_bookings_creator`: `created_by_user_id` → `users.id`.
- `fk_bookings_currency`: `currency_id` → `currencies.id`.
- `fk_bookings_customer`: `customer_id` → `customers.id`.
- `fk_bookings_trip`: `trip_id` → `trips.id`.

### `booking_passengers` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `booking_id` | `bigint(20) unsigned` | لا | MUL | — |
| `passenger_id` | `bigint(20) unsigned` | لا | MUL | — |
| `created_at` | `datetime` | لا | — | — |

**الفهارس:**

- `fk_booking_passengers_passenger` — غير فريد; الأعمدة: `passenger_id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `uq_booking_passenger` — فريد; الأعمدة: `booking_id`, `passenger_id`; النوع: `BTREE`.

**العلاقات:**

- `fk_booking_passengers_booking`: `booking_id` → `bookings.id`.
- `fk_booking_passengers_passenger`: `passenger_id` → `passengers.id`.

### `booking_requests` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `request_number` | `varchar(32)` | لا | UNI | — |
| `booking_id` | `bigint(20) unsigned` | لا | MUL | — |
| `trip_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `new_trip_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `new_segment_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `company_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `agent_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `requested_by_user_id` | `bigint(20) unsigned` | لا | MUL | — |
| `request_type` | `enum('cancel','modify','route_change','time_change','reschedule','refund','no_show')` | لا | MUL | — |
| `status` | `enum('new','under_review','approved','rejected','executed','cancelled')` | لا | — | — |
| `current_summary` | `varchar(600)` | نعم | — | — |
| `requested_changes_json` | `longtext` | نعم | — | — |
| `reason` | `varchar(500)` | نعم | — | — |
| `decision_reason` | `varchar(500)` | نعم | — | — |
| `ticket_amount` | `decimal(14,2)` | لا | — | — |
| `penalty_rate` | `decimal(6,3)` | لا | — | — |
| `penalty_amount` | `decimal(14,2)` | لا | — | — |
| `computed_penalty_amount` | `decimal(14,2)` | لا | — | — |
| `approved_penalty_amount` | `decimal(14,2)` | نعم | — | — |
| `penalty_adjustment_reason` | `varchar(500)` | نعم | — | — |
| `refund_amount` | `decimal(14,2)` | لا | — | — |
| `price_difference` | `decimal(14,2)` | لا | — | — |
| `extra_amount` | `decimal(14,2)` | لا | — | — |
| `refundable_amount` | `decimal(14,2)` | لا | — | — |
| `currency_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `fee_snapshot_json` | `longtext` | نعم | — | — |
| `refund_status` | `enum('none','pending','refunded')` | لا | — | — |
| `handled_by_user_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `handled_at` | `datetime` | نعم | — | — |
| `executed_at` | `datetime` | نعم | — | — |
| `created_at` | `datetime` | لا | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |
| `penalty_adjusted_by_user_id` | `bigint(20) unsigned` | نعم | — | — |
| `penalty_adjusted_at` | `datetime` | نعم | — | — |
| `applied_tier_id` | `bigint(20) unsigned` | نعم | — | — |
| `applied_tier_label` | `varchar(191)` | نعم | — | — |
| `remaining_hours` | `decimal(8,2)` | نعم | — | — |
| `commission_due_amount` | `decimal(14,2)` | لا | — | — |
| `no_show` | `tinyint(1)` | لا | — | — |

**الفهارس:**

- `fk_breq_currency` — غير فريد; الأعمدة: `currency_id`; النوع: `BTREE`.
- `fk_breq_handler` — غير فريد; الأعمدة: `handled_by_user_id`; النوع: `BTREE`.
- `fk_breq_requester` — غير فريد; الأعمدة: `requested_by_user_id`; النوع: `BTREE`.
- `idx_booking_requests_agent` — غير فريد; الأعمدة: `agent_id`, `created_at`; النوع: `BTREE`.
- `idx_booking_requests_booking` — غير فريد; الأعمدة: `booking_id`; النوع: `BTREE`.
- `idx_booking_requests_company` — غير فريد; الأعمدة: `company_id`, `status`, `created_at`; النوع: `BTREE`.
- `idx_booking_requests_new_segment` — غير فريد; الأعمدة: `new_segment_id`; النوع: `BTREE`.
- `idx_booking_requests_new_trip` — غير فريد; الأعمدة: `new_trip_id`; النوع: `BTREE`.
- `idx_booking_requests_trip` — غير فريد; الأعمدة: `trip_id`; النوع: `BTREE`.
- `idx_booking_requests_type_status` — غير فريد; الأعمدة: `request_type`, `status`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `request_number` — فريد; الأعمدة: `request_number`; النوع: `BTREE`.

**العلاقات:**

- `fk_breq_agent`: `agent_id` → `agents.id`.
- `fk_breq_booking`: `booking_id` → `bookings.id`.
- `fk_breq_company`: `company_id` → `companies.id`.
- `fk_breq_currency`: `currency_id` → `currencies.id`.
- `fk_breq_handler`: `handled_by_user_id` → `users.id`.
- `fk_breq_new_segment`: `new_segment_id` → `route_segments.id`.
- `fk_breq_new_trip`: `new_trip_id` → `trips.id`.
- `fk_breq_requester`: `requested_by_user_id` → `users.id`.
- `fk_breq_trip`: `trip_id` → `trips.id`.

### `booking_request_logs` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `request_id` | `bigint(20) unsigned` | لا | MUL | — |
| `action` | `varchar(64)` | لا | — | — |
| `from_status` | `varchar(32)` | نعم | — | — |
| `to_status` | `varchar(32)` | نعم | — | — |
| `actor_user_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `notes` | `varchar(500)` | نعم | — | — |
| `meta_json` | `longtext` | نعم | — | — |
| `created_at` | `datetime` | لا | — | — |

**الفهارس:**

- `fk_breqlog_actor` — غير فريد; الأعمدة: `actor_user_id`; النوع: `BTREE`.
- `idx_booking_request_logs_request` — غير فريد; الأعمدة: `request_id`, `created_at`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

**العلاقات:**

- `fk_breqlog_actor`: `actor_user_id` → `users.id`.
- `fk_breqlog_request`: `request_id` → `booking_requests.id`.

### `booking_seats` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `booking_id` | `bigint(20) unsigned` | لا | MUL | — |
| `booking_passenger_id` | `bigint(20) unsigned` | لا | MUL | — |
| `bus_seat_id` | `bigint(20) unsigned` | لا | MUL | — |
| `created_at` | `datetime` | لا | — | — |

**الفهارس:**

- `fk_booking_seats_passenger` — غير فريد; الأعمدة: `booking_passenger_id`; النوع: `BTREE`.
- `idx_booking_seats_conflict` — غير فريد; الأعمدة: `bus_seat_id`, `booking_id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `uq_booking_seat_passenger` — فريد; الأعمدة: `booking_id`, `booking_passenger_id`; النوع: `BTREE`.

**العلاقات:**

- `fk_booking_seats_booking`: `booking_id` → `bookings.id`.
- `fk_booking_seats_bus_seat`: `bus_seat_id` → `bus_seats.id`.
- `fk_booking_seats_passenger`: `booking_passenger_id` → `booking_passengers.id`.

### `booking_segments` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `booking_id` | `bigint(20) unsigned` | لا | MUL | — |
| `route_segment_id` | `bigint(20) unsigned` | لا | MUL | — |
| `origin_stop_order` | `smallint(5) unsigned` | لا | — | — |
| `destination_stop_order` | `smallint(5) unsigned` | لا | — | — |
| `origin_name_ar` | `varchar(180)` | لا | — | — |
| `destination_name_ar` | `varchar(180)` | لا | — | — |
| `company_unit_amount` | `decimal(14,2)` | لا | — | — |
| `unit_amount` | `decimal(14,2)` | لا | — | — |
| `created_at` | `datetime` | لا | — | — |

**الفهارس:**

- `idx_booking_segments_overlap` — غير فريد; الأعمدة: `route_segment_id`, `origin_stop_order`, `destination_stop_order`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `uq_booking_segment` — فريد; الأعمدة: `booking_id`, `route_segment_id`; النوع: `BTREE`.

**العلاقات:**

- `fk_booking_segments_booking`: `booking_id` → `bookings.id`.
- `fk_booking_segments_route_segment`: `route_segment_id` → `route_segments.id`.

### `buses` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `company_id` | `bigint(20) unsigned` | لا | MUL | — |
| `name_ar` | `varchar(160)` | لا | — | — |
| `bus_number` | `varchar(64)` | لا | — | — |
| `plate_number` | `varchar(64)` | لا | — | — |
| `bus_type` | `varchar(100)` | نعم | — | — |
| `is_air_conditioned` | `tinyint(1)` | لا | — | — |
| `has_usb_charging` | `tinyint(1)` | لا | — | — |
| `has_wifi` | `tinyint(1)` | لا | — | — |
| `has_toilet` | `tinyint(1)` | لا | — | — |
| `has_entertainment` | `tinyint(1)` | لا | — | — |
| `has_power_outlet` | `tinyint(1)` | لا | — | — |
| `has_seat_belts` | `tinyint(1)` | لا | — | — |
| `interior_image_path` | `varchar(500)` | نعم | — | — |
| `exterior_image_path` | `varchar(500)` | نعم | — | — |
| `model_year` | `smallint(5) unsigned` | نعم | — | — |
| `seat_count` | `smallint(5) unsigned` | لا | — | — |
| `floor_count` | `tinyint(3) unsigned` | لا | — | — |
| `status` | `enum('active','maintenance','inactive')` | لا | — | — |
| `is_virtual` | `tinyint(1)` | لا | — | — |
| `created_at` | `datetime` | لا | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `uq_buses_company_number` — فريد; الأعمدة: `company_id`, `bus_number`; النوع: `BTREE`.
- `uq_buses_company_plate` — فريد; الأعمدة: `company_id`, `plate_number`; النوع: `BTREE`.

**العلاقات:**

- `fk_buses_company`: `company_id` → `companies.id`.

### `bus_layout_elements` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `bus_id` | `bigint(20) unsigned` | لا | MUL | — |
| `element_type` | `varchar(32)` | لا | — | — |
| `label_ar` | `varchar(160)` | نعم | — | — |
| `x_position` | `smallint(6)` | لا | — | — |
| `y_position` | `smallint(6)` | لا | — | — |
| `width_units` | `smallint(5) unsigned` | لا | — | — |
| `height_units` | `smallint(5) unsigned` | لا | — | — |
| `rotation` | `smallint(6)` | لا | — | — |
| `floor_no` | `tinyint(3) unsigned` | لا | — | — |
| `metadata_json` | `longtext` | نعم | — | — |
| `sort_order` | `int(11)` | لا | — | — |
| `created_at` | `datetime` | لا | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `idx_bus_layout_elements_bus` — غير فريد; الأعمدة: `bus_id`, `sort_order`, `id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

**العلاقات:**

- `fk_bus_layout_elements_bus`: `bus_id` → `buses.id`.

### `bus_seats` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `bus_id` | `bigint(20) unsigned` | لا | MUL | — |
| `seat_code` | `varchar(16)` | لا | — | — |
| `seat_row` | `smallint(5) unsigned` | لا | — | — |
| `column_code` | `varchar(8)` | لا | — | — |
| `x_position` | `smallint(6)` | لا | — | — |
| `y_position` | `smallint(6)` | لا | — | — |
| `rotation` | `smallint(6)` | لا | — | — |
| `side_code` | `varchar(16)` | نعم | — | — |
| `floor_no` | `tinyint(3) unsigned` | لا | — | — |
| `seat_type` | `enum('regular','vip','female_only','disabled')` | لا | — | — |
| `is_active` | `tinyint(1)` | لا | — | — |
| `created_at` | `datetime` | لا | — | — |

**الفهارس:**

- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `uq_bus_seat_code` — فريد; الأعمدة: `bus_id`, `seat_code`; النوع: `BTREE`.

**العلاقات:**

- `fk_bus_seats_bus`: `bus_id` → `buses.id`.

### `cities` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `country_id` | `bigint(20) unsigned` | لا | MUL | — |
| `name_ar` | `varchar(140)` | لا | — | — |
| `translations_json` | `longtext` | نعم | — | — |
| `is_active` | `tinyint(1)` | لا | — | — |
| `created_at` | `datetime` | لا | — | — |

**الفهارس:**

- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `uq_cities_country_name` — فريد; الأعمدة: `country_id`, `name_ar`; النوع: `BTREE`.

**العلاقات:**

- `fk_cities_country`: `country_id` → `countries.id`.

### `cms_content_items` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `content_type` | `varchar(32)` | لا | MUL | — |
| `language_code` | `varchar(12)` | لا | — | — |
| `slug` | `varchar(180)` | لا | — | — |
| `title` | `varchar(255)` | لا | — | — |
| `excerpt` | `text` | نعم | — | — |
| `content_json` | `longtext` | نعم | — | — |
| `status` | `enum('draft','review','approved','published','archived')` | لا | — | — |
| `seo_title` | `varchar(255)` | نعم | — | — |
| `seo_description` | `text` | نعم | — | — |
| `seo_keywords` | `varchar(500)` | نعم | — | — |
| `canonical_url` | `varchar(500)` | نعم | — | — |
| `og_image` | `varchar(500)` | نعم | — | — |
| `starts_at` | `datetime` | نعم | — | — |
| `ends_at` | `datetime` | نعم | — | — |
| `sort_order` | `int(11)` | لا | — | — |
| `created_by` | `bigint(20) unsigned` | نعم | — | — |
| `updated_by` | `bigint(20) unsigned` | نعم | — | — |
| `published_at` | `datetime` | نعم | — | — |
| `deleted_at` | `datetime` | نعم | MUL | — |
| `created_at` | `datetime` | لا | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `idx_cms_content_deleted` — غير فريد; الأعمدة: `deleted_at`; النوع: `BTREE`.
- `idx_cms_content_public` — غير فريد; الأعمدة: `content_type`, `language_code`, `status`, `starts_at`, `ends_at`, `sort_order`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `uq_cms_content_type_lang_slug` — فريد; الأعمدة: `content_type`, `language_code`, `slug`; النوع: `BTREE`.

### `cms_content_versions` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `content_id` | `bigint(20) unsigned` | لا | MUL | — |
| `snapshot_json` | `longtext` | لا | — | — |
| `status` | `varchar(20)` | لا | — | — |
| `note` | `varchar(255)` | نعم | — | — |
| `created_by` | `bigint(20) unsigned` | نعم | — | — |
| `created_at` | `datetime` | لا | — | — |

**الفهارس:**

- `idx_cms_content_versions` — غير فريد; الأعمدة: `content_id`, `id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

**العلاقات:**

- `fk_cms_content_versions_item`: `content_id` → `cms_content_items.id`.

### `cms_media` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `int(10) unsigned` | لا | PRI | auto_increment |
| `filename` | `varchar(255)` | لا | — | — |
| `original_name` | `varchar(255)` | لا | — | — |
| `mime_type` | `varchar(100)` | لا | — | — |
| `file_size` | `int(10) unsigned` | لا | — | — |
| `alt_text_ar` | `varchar(255)` | نعم | — | — |
| `path` | `varchar(255)` | لا | — | — |
| `created_at` | `datetime` | لا | — | — |
| `folder_id` | `int(10) unsigned` | نعم | — | — |
| `title_ar` | `varchar(255)` | نعم | — | — |
| `media_type` | `enum('image','document','video','other')` | لا | MUL | — |
| `width` | `int(10) unsigned` | نعم | — | — |
| `height` | `int(10) unsigned` | نعم | — | — |
| `checksum` | `char(64)` | نعم | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `idx_cms_media_type` — غير فريد; الأعمدة: `media_type`, `folder_id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

### `cms_media_folders` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `int(10) unsigned` | لا | PRI | auto_increment |
| `name_ar` | `varchar(180)` | لا | — | — |
| `parent_id` | `int(10) unsigned` | نعم | MUL | — |
| `sort_order` | `smallint(6)` | لا | — | — |
| `created_at` | `datetime` | لا | — | — |

**الفهارس:**

- `idx_cms_media_folders_parent` — غير فريد; الأعمدة: `parent_id`, `sort_order`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

### `cms_menus` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `int(10) unsigned` | لا | PRI | auto_increment |
| `parent_id` | `int(10) unsigned` | نعم | MUL | — |
| `title_ar` | `varchar(100)` | لا | — | — |
| `url` | `varchar(255)` | نعم | — | — |
| `page_id` | `int(10) unsigned` | نعم | MUL | — |
| `icon` | `varchar(50)` | نعم | — | — |
| `location` | `enum('header','footer','services','contact','social','quick')` | لا | — | — |
| `sort_order` | `int(11)` | لا | — | — |
| `is_active` | `tinyint(1)` | لا | — | — |
| `target` | `enum('_self','_blank')` | لا | — | — |
| `created_at` | `datetime` | لا | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `page_id` — غير فريد; الأعمدة: `page_id`; النوع: `BTREE`.
- `parent_id` — غير فريد; الأعمدة: `parent_id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

**العلاقات:**

- `cms_menus_ibfk_1`: `parent_id` → `cms_menus.id`.
- `cms_menus_ibfk_2`: `page_id` → `cms_pages.id`.

### `cms_pages` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `int(10) unsigned` | لا | PRI | auto_increment |
| `slug` | `varchar(100)` | لا | UNI | — |
| `title_ar` | `varchar(255)` | لا | — | — |
| `title_en` | `varchar(255)` | نعم | — | — |
| `status` | `enum('published','draft','disabled')` | لا | MUL | — |
| `show_in_header` | `tinyint(1)` | لا | — | — |
| `show_in_footer` | `tinyint(1)` | لا | — | — |
| `allow_search` | `tinyint(1)` | لا | — | — |
| `seo_title` | `varchar(255)` | نعم | — | — |
| `seo_description` | `text` | نعم | — | — |
| `seo_keywords` | `varchar(255)` | نعم | — | — |
| `og_image` | `varchar(255)` | نعم | — | — |
| `sort_order` | `int(11)` | لا | — | — |
| `created_at` | `datetime` | لا | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |
| `canonical_url` | `varchar(255)` | نعم | — | — |
| `og_title` | `varchar(255)` | نعم | — | — |
| `og_description` | `text` | نعم | — | — |
| `robots` | `varchar(50)` | نعم | — | — |
| `published_at` | `datetime` | نعم | — | — |
| `is_home` | `tinyint(1)` | لا | MUL | — |
| `updated_by` | `bigint(20) unsigned` | نعم | — | — |
| `translations_json` | `longtext` | نعم | — | — |

**الفهارس:**

- `idx_cms_pages_home` — غير فريد; الأعمدة: `is_home`; النوع: `BTREE`.
- `idx_cms_pages_status` — غير فريد; الأعمدة: `status`, `sort_order`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `slug` — فريد; الأعمدة: `slug`; النوع: `BTREE`.

### `cms_page_versions` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `page_id` | `int(10) unsigned` | لا | MUL | — |
| `snapshot_json` | `longtext` | لا | — | — |
| `status` | `varchar(20)` | لا | — | — |
| `note` | `varchar(255)` | نعم | — | — |
| `created_by` | `bigint(20) unsigned` | نعم | — | — |
| `created_at` | `datetime` | لا | — | — |

**الفهارس:**

- `idx_cms_page_versions_page` — غير فريد; الأعمدة: `page_id`, `id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

**العلاقات:**

- `fk_cms_page_versions_page`: `page_id` → `cms_pages.id`.

### `cms_redirects` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `int(10) unsigned` | لا | PRI | auto_increment |
| `old_slug` | `varchar(150)` | لا | UNI | — |
| `new_slug` | `varchar(150)` | لا | — | — |
| `status_code` | `smallint(6)` | لا | — | — |
| `hits` | `int(10) unsigned` | لا | — | — |
| `created_at` | `datetime` | لا | — | — |

**الفهارس:**

- `old_slug` — فريد; الأعمدة: `old_slug`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

### `cms_sections` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `int(10) unsigned` | لا | PRI | auto_increment |
| `page_id` | `int(10) unsigned` | لا | MUL | — |
| `type` | `varchar(50)` | لا | — | — |
| `title_ar` | `varchar(255)` | نعم | — | — |
| `title_en` | `varchar(255)` | نعم | — | — |
| `content_json` | `longtext` | نعم | — | — |
| `sort_order` | `int(11)` | لا | — | — |
| `is_active` | `tinyint(1)` | لا | — | — |
| `created_at` | `datetime` | لا | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |
| `updated_by` | `bigint(20) unsigned` | نعم | — | — |
| `translations_json` | `longtext` | نعم | — | — |

**الفهارس:**

- `idx_cms_sections_page` — غير فريد; الأعمدة: `page_id`, `sort_order`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

**العلاقات:**

- `cms_sections_ibfk_1`: `page_id` → `cms_pages.id`.

### `cms_settings` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `setting_key` | `varchar(60)` | لا | PRI | — |
| `setting_value` | `text` | نعم | — | — |
| `updated_by` | `bigint(20) unsigned` | نعم | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `PRIMARY` — أساسي; الأعمدة: `setting_key`; النوع: `BTREE`.

### `companies` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `legal_name` | `varchar(180)` | لا | — | — |
| `trade_name` | `varchar(180)` | لا | — | — |
| `logo_path` | `varchar(500)` | نعم | — | — |
| `cover_image_path` | `varchar(500)` | نعم | — | — |
| `country_id` | `bigint(20) unsigned` | لا | MUL | — |
| `city_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `address` | `varchar(500)` | نعم | — | — |
| `latitude` | `decimal(10,7)` | نعم | — | — |
| `longitude` | `decimal(10,7)` | نعم | — | — |
| `phone` | `varchar(32)` | نعم | — | — |
| `email` | `varchar(190)` | نعم | — | — |
| `base_currency_id` | `bigint(20) unsigned` | لا | MUL | — |
| `manager_user_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `status` | `enum('active','suspended')` | لا | — | — |
| `created_at` | `datetime` | لا | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `fk_companies_city` — غير فريد; الأعمدة: `city_id`; النوع: `BTREE`.
- `fk_companies_currency` — غير فريد; الأعمدة: `base_currency_id`; النوع: `BTREE`.
- `idx_companies_country_status` — غير فريد; الأعمدة: `country_id`, `status`; النوع: `BTREE`.
- `idx_companies_manager` — غير فريد; الأعمدة: `manager_user_id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

**العلاقات:**

- `fk_companies_city`: `city_id` → `cities.id`.
- `fk_companies_country`: `country_id` → `countries.id`.
- `fk_companies_currency`: `base_currency_id` → `currencies.id`.

### `company_cities` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `company_id` | `bigint(20) unsigned` | لا | MUL | — |
| `city_id` | `bigint(20) unsigned` | لا | MUL | — |
| `status` | `enum('active','frozen')` | لا | — | — |
| `updated_by_user_id` | `bigint(20) unsigned` | نعم | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `fk_cc_city` — غير فريد; الأعمدة: `city_id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `uq_company_city` — فريد; الأعمدة: `company_id`, `city_id`; النوع: `BTREE`.

**العلاقات:**

- `fk_cc_city`: `city_id` → `cities.id`.
- `fk_cc_company`: `company_id` → `companies.id`.

### `company_currencies` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `company_id` | `bigint(20) unsigned` | لا | MUL | — |
| `currency_id` | `bigint(20) unsigned` | لا | MUL | — |
| `is_active` | `tinyint(1)` | لا | — | — |
| `is_default` | `tinyint(1)` | لا | — | — |
| `exchange_rate` | `decimal(18,8)` | نعم | — | — |
| `updated_by_user_id` | `bigint(20) unsigned` | نعم | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `fk_ccur_currency` — غير فريد; الأعمدة: `currency_id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `uq_company_currency` — فريد; الأعمدة: `company_id`, `currency_id`; النوع: `BTREE`.

**العلاقات:**

- `fk_ccur_company`: `company_id` → `companies.id`.
- `fk_ccur_currency`: `currency_id` → `currencies.id`.

### `company_exchange_rate_logs` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `company_id` | `bigint(20) unsigned` | لا | MUL | — |
| `currency_id` | `bigint(20) unsigned` | لا | MUL | — |
| `old_rate` | `decimal(18,8)` | نعم | — | — |
| `new_rate` | `decimal(18,8)` | نعم | — | — |
| `changed_by_user_id` | `bigint(20) unsigned` | نعم | — | — |
| `created_at` | `datetime` | لا | — | — |

**الفهارس:**

- `fk_cerl_currency` — غير فريد; الأعمدة: `currency_id`; النوع: `BTREE`.
- `idx_cerl_company` — غير فريد; الأعمدة: `company_id`, `currency_id`, `created_at`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

**العلاقات:**

- `fk_cerl_company`: `company_id` → `companies.id`.
- `fk_cerl_currency`: `currency_id` → `currencies.id`.

### `company_fee_policies` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `company_id` | `bigint(20) unsigned` | لا | PRI | — |
| `cancellation_fee_percent` | `decimal(6,3)` | لا | — | — |
| `cancellation_fee_fixed` | `decimal(14,2)` | لا | — | — |
| `modification_fee_amount` | `decimal(14,2)` | لا | — | — |
| `route_change_fee_amount` | `decimal(14,2)` | لا | — | — |
| `allow_cancel` | `tinyint(1)` | لا | — | — |
| `allow_modify` | `tinyint(1)` | لا | — | — |
| `allow_route_change` | `tinyint(1)` | لا | — | — |
| `cancel_min_hours_before` | `int(11)` | لا | — | — |
| `modify_min_hours_before` | `int(11)` | لا | — | — |
| `terms_ar` | `varchar(1200)` | نعم | — | — |
| `updated_by_user_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |
| `allow_reschedule` | `tinyint(1)` | لا | — | — |
| `reschedule_fee_amount` | `decimal(14,2)` | لا | — | — |
| `reschedule_min_hours_before` | `int(11)` | لا | — | — |
| `policy_name` | `varchar(191)` | نعم | — | — |
| `policy_description` | `varchar(1000)` | نعم | — | — |
| `is_active` | `tinyint(1)` | لا | — | — |
| `effective_from` | `datetime` | نعم | — | — |
| `effective_to` | `datetime` | نعم | — | — |
| `currency_id` | `bigint(20) unsigned` | نعم | — | — |
| `min_penalty` | `decimal(14,2)` | لا | — | — |
| `max_penalty` | `decimal(14,2)` | نعم | — | — |
| `requires_approval` | `tinyint(1)` | لا | — | — |
| `notes_ar` | `varchar(1000)` | نعم | — | — |
| `free_period_hours` | `int(11)` | لا | — | — |
| `free_period_unit` | `enum('hours','days')` | لا | — | — |
| `cancel_calc_method` | `enum('percent','fixed','both')` | لا | — | — |
| `allow_modify_count` | `int(11)` | لا | — | — |
| `modify_last_hours_before` | `int(11)` | لا | — | — |
| `route_change_last_hours_before` | `int(11)` | لا | — | — |
| `no_show_enabled` | `tinyint(1)` | لا | — | — |
| `no_show_fee_percent` | `decimal(6,3)` | لا | — | — |
| `no_show_fee_fixed` | `decimal(14,2)` | لا | — | — |
| `no_show_non_refundable_percent` | `decimal(6,3)` | لا | — | — |
| `no_show_requires_approval` | `tinyint(1)` | لا | — | — |
| `refund_enabled` | `tinyint(1)` | لا | — | — |
| `refund_period_hours` | `int(11)` | لا | — | — |
| `refund_fee_percent` | `decimal(6,3)` | لا | — | — |
| `refund_fee_fixed` | `decimal(14,2)` | لا | — | — |
| `refund_min_fee` | `decimal(14,2)` | لا | — | — |
| `refund_max_fee` | `decimal(14,2)` | نعم | — | — |
| `refund_requires_approval` | `tinyint(1)` | لا | — | — |
| `refund_method` | `varchar(191)` | نعم | — | — |
| `refund_processing_days` | `int(11)` | لا | — | — |

**الفهارس:**

- `fk_cfp_user` — غير فريد; الأعمدة: `updated_by_user_id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `company_id`; النوع: `BTREE`.

**العلاقات:**

- `fk_cfp_company`: `company_id` → `companies.id`.
- `fk_cfp_user`: `updated_by_user_id` → `users.id`.

### `company_financial_settings` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `company_id` | `bigint(20) unsigned` | لا | PRI | — |
| `settlement_cycle_days` | `smallint(5) unsigned` | لا | — | — |
| `payment_due_days` | `smallint(5) unsigned` | لا | — | — |
| `credit_limit_amount` | `decimal(14,2)` | لا | — | — |
| `allow_agent_credit` | `tinyint(1)` | لا | — | — |
| `notes_ar` | `varchar(500)` | نعم | — | — |
| `updated_by_user_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `fk_company_fin_settings_user` — غير فريد; الأعمدة: `updated_by_user_id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `company_id`; النوع: `BTREE`.

**العلاقات:**

- `fk_company_fin_settings_company`: `company_id` → `companies.id`.
- `fk_company_fin_settings_user`: `updated_by_user_id` → `users.id`.

### `company_images` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `company_id` | `bigint(20) unsigned` | لا | MUL | — |
| `image_path` | `varchar(500)` | لا | — | — |
| `image_order` | `tinyint(3) unsigned` | لا | — | — |
| `status` | `enum('active','inactive')` | لا | — | — |
| `created_at` | `datetime` | لا | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `idx_company_images_status_order` — غير فريد; الأعمدة: `company_id`, `status`, `image_order`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `uq_company_image_order` — فريد; الأعمدة: `company_id`, `image_order`; النوع: `BTREE`.

**العلاقات:**

- `fk_company_images_company`: `company_id` → `companies.id`.

### `company_role_permissions` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `company_id` | `bigint(20) unsigned` | لا | PRI | — |
| `role_id` | `bigint(20) unsigned` | لا | PRI | — |
| `permission_id` | `bigint(20) unsigned` | لا | PRI | — |
| `granted_by` | `bigint(20) unsigned` | نعم | — | — |
| `created_at` | `datetime` | لا | — | — |

**الفهارس:**

- `idx_crp_permission` — غير فريد; الأعمدة: `permission_id`; النوع: `BTREE`.
- `idx_crp_role` — غير فريد; الأعمدة: `role_id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `company_id`, `role_id`, `permission_id`; النوع: `BTREE`.

**العلاقات:**

- `fk_crp_company`: `company_id` → `companies.id`.
- `fk_crp_permission`: `permission_id` → `permissions.id`.
- `fk_crp_role`: `role_id` → `roles.id`.

### `company_settlements` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `company_id` | `bigint(20) unsigned` | لا | MUL | — |
| `agent_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `currency_id` | `bigint(20) unsigned` | لا | MUL | — |
| `total_sales` | `decimal(14,2)` | لا | — | — |
| `total_commissions` | `decimal(14,2)` | لا | — | — |
| `total_paid` | `decimal(14,2)` | لا | — | — |
| `outstanding_amount` | `decimal(14,2)` | لا | — | — |
| `period_start` | `date` | لا | — | — |
| `period_end` | `date` | لا | — | — |
| `settled_at` | `datetime` | نعم | — | — |
| `status` | `enum('draft','settled','cancelled')` | لا | — | — |
| `created_by_user_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `created_at` | `datetime` | لا | — | — |

**الفهارس:**

- `fk_settlements_agent` — غير فريد; الأعمدة: `agent_id`; النوع: `BTREE`.
- `fk_settlements_company` — غير فريد; الأعمدة: `company_id`; النوع: `BTREE`.
- `fk_settlements_currency` — غير فريد; الأعمدة: `currency_id`; النوع: `BTREE`.
- `fk_settlements_user` — غير فريد; الأعمدة: `created_by_user_id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

**العلاقات:**

- `fk_settlements_agent`: `agent_id` → `agents.id`.
- `fk_settlements_company`: `company_id` → `companies.id`.
- `fk_settlements_currency`: `currency_id` → `currencies.id`.
- `fk_settlements_user`: `created_by_user_id` → `users.id`.

### `company_users` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `company_id` | `bigint(20) unsigned` | لا | MUL | — |
| `user_id` | `bigint(20) unsigned` | لا | MUL | — |
| `employee_code` | `varchar(64)` | نعم | — | — |
| `status` | `enum('active','suspended')` | لا | — | — |
| `created_at` | `datetime` | لا | — | — |

**الفهارس:**

- `fk_company_users_user` — غير فريد; الأعمدة: `user_id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `uq_company_user` — فريد; الأعمدة: `company_id`, `user_id`; النوع: `BTREE`.

**العلاقات:**

- `fk_company_users_company`: `company_id` → `companies.id`.
- `fk_company_users_user`: `user_id` → `users.id`.

### `contact_branches` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `int(10) unsigned` | لا | PRI | auto_increment |
| `name_ar` | `varchar(180)` | لا | — | — |
| `address_ar` | `varchar(500)` | نعم | — | — |
| `phone` | `varchar(60)` | نعم | — | — |
| `whatsapp` | `varchar(60)` | نعم | — | — |
| `email` | `varchar(180)` | نعم | — | — |
| `map_url` | `varchar(1000)` | نعم | — | — |
| `latitude` | `decimal(10,7)` | نعم | — | — |
| `longitude` | `decimal(10,7)` | نعم | — | — |
| `hours_ar` | `varchar(500)` | نعم | — | — |
| `status` | `enum('active','inactive')` | لا | MUL | — |
| `sort_order` | `smallint(6)` | لا | — | — |
| `created_by` | `bigint(20) unsigned` | نعم | — | — |
| `updated_by` | `bigint(20) unsigned` | نعم | — | — |
| `created_at` | `datetime` | لا | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `idx_contact_branches_status_order` — غير فريد; الأعمدة: `status`, `sort_order`, `id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

### `contact_channels` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `type` | `varchar(40)` | لا | — | — |
| `title_ar` | `varchar(160)` | لا | — | — |
| `value` | `varchar(500)` | لا | — | — |
| `description_ar` | `varchar(500)` | نعم | — | — |
| `icon` | `varchar(80)` | نعم | — | — |
| `sort_order` | `smallint(6)` | لا | — | — |
| `status` | `enum('active','inactive')` | لا | MUL | — |
| `created_by` | `bigint(20) unsigned` | نعم | MUL | — |
| `updated_by` | `bigint(20) unsigned` | نعم | MUL | — |
| `created_at` | `datetime` | لا | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `fk_contact_channels_created_by` — غير فريد; الأعمدة: `created_by`; النوع: `BTREE`.
- `fk_contact_channels_updated_by` — غير فريد; الأعمدة: `updated_by`; النوع: `BTREE`.
- `idx_contact_channels_status_order` — غير فريد; الأعمدة: `status`, `sort_order`, `id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

**العلاقات:**

- `fk_contact_channels_created_by`: `created_by` → `users.id`.
- `fk_contact_channels_updated_by`: `updated_by` → `users.id`.

### `contact_messages` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `full_name` | `varchar(120)` | لا | — | — |
| `phone` | `varchar(40)` | لا | — | — |
| `email` | `varchar(190)` | لا | MUL | — |
| `subject` | `varchar(180)` | لا | — | — |
| `message` | `text` | لا | — | — |
| `status` | `enum('new','in_progress','resolved','failed','cancelled')` | لا | MUL | — |
| `ip_address` | `varchar(45)` | نعم | — | — |
| `user_agent` | `varchar(500)` | نعم | — | — |
| `read_at` | `datetime` | نعم | — | — |
| `created_at` | `datetime` | لا | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `idx_contact_messages_email` — غير فريد; الأعمدة: `email`; النوع: `BTREE`.
- `idx_contact_messages_status_created` — غير فريد; الأعمدة: `status`, `created_at`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

### `countries` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `code` | `char(2)` | لا | UNI | — |
| `name_ar` | `varchar(120)` | لا | — | — |
| `phone_code` | `varchar(10)` | نعم | — | — |
| `is_active` | `tinyint(1)` | لا | — | — |
| `created_at` | `datetime` | لا | — | — |

**الفهارس:**

- `code` — فريد; الأعمدة: `code`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

### `currencies` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `code` | `char(3)` | لا | UNI | — |
| `name_ar` | `varchar(120)` | لا | — | — |
| `symbol_ar` | `varchar(16)` | لا | — | — |
| `decimal_places` | `tinyint(3) unsigned` | لا | — | — |
| `is_default` | `tinyint(1)` | لا | — | — |
| `is_active` | `tinyint(1)` | لا | — | — |
| `created_at` | `datetime` | لا | — | — |

**الفهارس:**

- `code` — فريد; الأعمدة: `code`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

### `customers` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `user_id` | `bigint(20) unsigned` | لا | UNI | — |
| `country_id` | `bigint(20) unsigned` | لا | MUL | — |
| `city_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `created_at` | `datetime` | لا | — | — |

**الفهارس:**

- `fk_customers_city` — غير فريد; الأعمدة: `city_id`; النوع: `BTREE`.
- `fk_customers_country` — غير فريد; الأعمدة: `country_id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `user_id` — فريد; الأعمدة: `user_id`; النوع: `BTREE`.

**العلاقات:**

- `fk_customers_city`: `city_id` → `cities.id`.
- `fk_customers_country`: `country_id` → `countries.id`.
- `fk_customers_user`: `user_id` → `users.id`.

### `drivers` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `company_id` | `bigint(20) unsigned` | لا | MUL | — |
| `full_name` | `varchar(180)` | لا | — | — |
| `phone` | `varchar(40)` | نعم | — | — |
| `license_number` | `varchar(80)` | نعم | — | — |
| `notes` | `varchar(255)` | نعم | — | — |
| `status` | `enum('active','inactive')` | لا | — | — |
| `created_at` | `datetime` | لا | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `idx_drivers_company` — غير فريد; الأعمدة: `company_id`, `status`, `id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

### `exchange_rates` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `base_currency_id` | `bigint(20) unsigned` | لا | MUL | — |
| `quote_currency_id` | `bigint(20) unsigned` | لا | MUL | — |
| `rate` | `decimal(18,8)` | لا | — | — |
| `effective_at` | `datetime` | لا | — | — |
| `expires_at` | `datetime` | نعم | — | — |
| `is_active` | `tinyint(1)` | لا | — | — |
| `created_by` | `bigint(20) unsigned` | نعم | MUL | — |
| `created_at` | `datetime` | لا | — | — |

**الفهارس:**

- `fk_exchange_created_by` — غير فريد; الأعمدة: `created_by`; النوع: `BTREE`.
- `fk_exchange_quote_currency` — غير فريد; الأعمدة: `quote_currency_id`; النوع: `BTREE`.
- `idx_exchange_pair_date` — غير فريد; الأعمدة: `base_currency_id`, `quote_currency_id`, `effective_at`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

**العلاقات:**

- `fk_exchange_base_currency`: `base_currency_id` → `currencies.id`.
- `fk_exchange_created_by`: `created_by` → `users.id`.
- `fk_exchange_quote_currency`: `quote_currency_id` → `currencies.id`.

### `expenses` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `company_id` | `bigint(20) unsigned` | لا | MUL | — |
| `currency_id` | `bigint(20) unsigned` | لا | MUL | — |
| `account_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `amount` | `decimal(14,2)` | لا | — | — |
| `exchange_rate` | `decimal(18,8)` | نعم | — | — |
| `base_amount` | `decimal(18,2)` | نعم | — | — |
| `category_ar` | `varchar(160)` | لا | — | — |
| `description_ar` | `varchar(500)` | نعم | — | — |
| `expense_date` | `date` | لا | — | — |
| `recorded_by_user_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `status` | `enum('posted','reversed')` | لا | — | — |
| `posted_at` | `datetime` | نعم | — | — |
| `reversed_at` | `datetime` | نعم | — | — |
| `created_at` | `datetime` | لا | — | — |

**الفهارس:**

- `fk_expenses_account` — غير فريد; الأعمدة: `account_id`; النوع: `BTREE`.
- `fk_expenses_company` — غير فريد; الأعمدة: `company_id`; النوع: `BTREE`.
- `fk_expenses_currency` — غير فريد; الأعمدة: `currency_id`; النوع: `BTREE`.
- `fk_expenses_user` — غير فريد; الأعمدة: `recorded_by_user_id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

**العلاقات:**

- `fk_expenses_account`: `account_id` → `accounts.id`.
- `fk_expenses_company`: `company_id` → `companies.id`.
- `fk_expenses_currency`: `currency_id` → `currencies.id`.
- `fk_expenses_user`: `recorded_by_user_id` → `users.id`.

### `fee_policy_tiers` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `scope` | `enum('platform','company')` | لا | MUL | — |
| `company_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `request_type` | `enum('cancel','modify','route_change','time_change','reschedule','no_show','refund')` | لا | — | — |
| `position` | `int(11)` | لا | — | — |
| `hours_from` | `decimal(8,2)` | نعم | — | — |
| `hours_to` | `decimal(8,2)` | نعم | — | — |
| `calc_method` | `enum('percent','fixed','free')` | لا | — | — |
| `fee_percent` | `decimal(6,3)` | لا | — | — |
| `fee_fixed` | `decimal(14,2)` | لا | — | — |
| `is_free` | `tinyint(1)` | لا | — | — |
| `is_active` | `tinyint(1)` | لا | — | — |
| `notes_ar` | `varchar(500)` | نعم | — | — |
| `created_at` | `datetime` | لا | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `fk_fee_tier_company` — غير فريد; الأعمدة: `company_id`; النوع: `BTREE`.
- `idx_fee_tiers_lookup` — غير فريد; الأعمدة: `scope`, `company_id`, `request_type`, `is_active`, `position`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

**العلاقات:**

- `fk_fee_tier_company`: `company_id` → `companies.id`.

### `invoices` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `invoice_number` | `varchar(64)` | لا | UNI | — |
| `booking_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `payment_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `invoice_type` | `varchar(32)` | لا | — | — |
| `status` | `varchar(32)` | لا | — | — |
| `currency_id` | `bigint(20) unsigned` | لا | MUL | — |
| `subtotal_amount` | `decimal(14,2)` | لا | — | — |
| `discount_amount` | `decimal(14,2)` | لا | — | — |
| `tax_amount` | `decimal(14,2)` | لا | — | — |
| `total_amount` | `decimal(14,2)` | لا | — | — |
| `tax_rate` | `decimal(9,4)` | نعم | — | — |
| `supplier_snapshot_json` | `longtext` | نعم | — | — |
| `customer_snapshot_json` | `longtext` | نعم | — | — |
| `zatca_uuid` | `varchar(160)` | نعم | — | — |
| `zatca_status` | `varchar(64)` | نعم | — | — |
| `issued_at` | `datetime` | نعم | — | — |
| `created_at` | `datetime` | لا | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `fk_invoices_currency` — غير فريد; الأعمدة: `currency_id`; النوع: `BTREE`.
- `fk_invoices_payment` — غير فريد; الأعمدة: `payment_id`; النوع: `BTREE`.
- `idx_invoices_booking_date` — غير فريد; الأعمدة: `booking_id`, `created_at`; النوع: `BTREE`.
- `invoice_number` — فريد; الأعمدة: `invoice_number`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

**العلاقات:**

- `fk_invoices_booking`: `booking_id` → `bookings.id`.
- `fk_invoices_currency`: `currency_id` → `currencies.id`.
- `fk_invoices_payment`: `payment_id` → `payments.id`.

### `invoice_lines` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `invoice_id` | `bigint(20) unsigned` | لا | MUL | — |
| `description_ar` | `varchar(500)` | لا | — | — |
| `quantity` | `decimal(12,3)` | لا | — | — |
| `unit_amount` | `decimal(14,2)` | لا | — | — |
| `line_subtotal` | `decimal(14,2)` | لا | — | — |
| `tax_rate` | `decimal(9,4)` | نعم | — | — |
| `tax_amount` | `decimal(14,2)` | لا | — | — |
| `line_total` | `decimal(14,2)` | لا | — | — |
| `snapshot_json` | `longtext` | نعم | — | — |
| `created_at` | `datetime` | لا | — | — |

**الفهارس:**

- `fk_invoice_lines_invoice` — غير فريد; الأعمدة: `invoice_id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

**العلاقات:**

- `fk_invoice_lines_invoice`: `invoice_id` → `invoices.id`.

### `languages` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `smallint(5) unsigned` | لا | PRI | auto_increment |
| `name_ar` | `varchar(120)` | لا | — | — |
| `name_native` | `varchar(120)` | لا | — | — |
| `code` | `varchar(16)` | لا | UNI | — |
| `direction` | `enum('rtl','ltr')` | لا | — | — |
| `is_active` | `tinyint(1)` | لا | MUL | — |
| `is_default` | `tinyint(1)` | لا | — | — |
| `created_at` | `datetime` | لا | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `idx_languages_active` — غير فريد; الأعمدة: `is_active`, `is_default`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `uq_languages_code` — فريد; الأعمدة: `code`; النوع: `BTREE`.

### `login_attempts` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `email` | `varchar(190)` | لا | MUL | — |
| `ip_address` | `varchar(45)` | لا | — | — |
| `was_successful` | `tinyint(1)` | لا | — | — |
| `attempted_at` | `datetime` | لا | — | — |

**الفهارس:**

- `idx_login_attempts_email_ip_date` — غير فريد; الأعمدة: `email`, `ip_address`, `attempted_at`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

### `notifications` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `user_id` | `bigint(20) unsigned` | لا | MUL | — |
| `company_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `type` | `varchar(64)` | لا | — | — |
| `title_ar` | `varchar(180)` | لا | — | — |
| `body_ar` | `varchar(500)` | لا | — | — |
| `reference_type` | `varchar(64)` | نعم | — | — |
| `reference_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `read_at` | `datetime` | نعم | — | — |
| `created_at` | `datetime` | لا | — | — |

**الفهارس:**

- `fk_notifications_company` — غير فريد; الأعمدة: `company_id`; النوع: `BTREE`.
- `idx_notifications_reference` — غير فريد; الأعمدة: `reference_id`; النوع: `BTREE`.
- `idx_notifications_user_read` — غير فريد; الأعمدة: `user_id`, `read_at`, `created_at`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

**العلاقات:**

- `fk_notifications_company`: `company_id` → `companies.id`.
- `fk_notifications_user`: `user_id` → `users.id`.

### `otp_challenges` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `challenge_id` | `char(64)` | لا | UNI | — |
| `user_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `purpose` | `enum('registration','login','phone_change','email_change','password_reset','test')` | لا | — | — |
| `channel` | `enum('whatsapp','sms','email')` | لا | — | — |
| `destination` | `varchar(190)` | لا | — | — |
| `destination_hash` | `char(64)` | لا | MUL | — |
| `code_hash` | `char(64)` | لا | — | — |
| `status` | `enum('sent','verified','expired','failed','locked')` | لا | MUL | — |
| `attempts` | `tinyint(3) unsigned` | لا | — | — |
| `send_count` | `smallint(5) unsigned` | لا | — | — |
| `ip_address` | `varchar(45)` | نعم | MUL | — |
| `user_agent` | `varchar(500)` | نعم | — | — |
| `last_sent_at` | `datetime` | لا | — | — |
| `expires_at` | `datetime` | لا | — | — |
| `used_at` | `datetime` | نعم | — | — |
| `verified_at` | `datetime` | نعم | — | — |
| `failure_reason` | `varchar(190)` | نعم | — | — |
| `created_at` | `datetime` | لا | — | — |

**الفهارس:**

- `idx_otp_destination_created` — غير فريد; الأعمدة: `destination_hash`, `created_at`; النوع: `BTREE`.
- `idx_otp_ip_created` — غير فريد; الأعمدة: `ip_address`, `created_at`; النوع: `BTREE`.
- `idx_otp_status_expires` — غير فريد; الأعمدة: `status`, `expires_at`; النوع: `BTREE`.
- `idx_otp_user_created` — غير فريد; الأعمدة: `user_id`, `created_at`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `uq_otp_challenge_id` — فريد; الأعمدة: `challenge_id`; النوع: `BTREE`.

**العلاقات:**

- `fk_otp_challenges_user`: `user_id` → `users.id`.

### `otp_providers` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `provider_type` | `enum('email','sms','whatsapp')` | لا | MUL | — |
| `name` | `varchar(160)` | لا | — | — |
| `is_enabled` | `tinyint(1)` | لا | — | — |
| `is_default` | `tinyint(1)` | لا | — | — |
| `sort_order` | `smallint(5) unsigned` | لا | — | — |
| `connection_timeout` | `tinyint(3) unsigned` | لا | — | — |
| `http_method` | `varchar(10)` | لا | — | — |
| `auth_type` | `varchar(40)` | نعم | — | — |
| `api_scheme` | `varchar(40)` | نعم | — | — |
| `api_url` | `varchar(500)` | نعم | — | — |
| `smtp_host` | `varchar(255)` | نعم | — | — |
| `smtp_port` | `smallint(5) unsigned` | لا | — | — |
| `smtp_username` | `varchar(255)` | نعم | — | — |
| `smtp_password` | `text` | نعم | — | — |
| `from_email` | `varchar(190)` | نعم | — | — |
| `from_name` | `varchar(180)` | نعم | — | — |
| `smtp_encryption` | `enum('none','tls','ssl')` | لا | — | — |
| `sms_provider` | `varchar(120)` | نعم | — | — |
| `sender_id` | `varchar(120)` | نعم | — | — |
| `api_key` | `text` | نعم | — | — |
| `api_secret` | `text` | نعم | — | — |
| `whatsapp_phone_number_id` | `varchar(180)` | نعم | — | — |
| `whatsapp_business_account_id` | `varchar(180)` | نعم | — | — |
| `access_token` | `text` | نعم | — | — |
| `app_secret` | `text` | نعم | — | — |
| `template_name` | `varchar(180)` | نعم | — | — |
| `language_code` | `varchar(40)` | نعم | — | — |
| `countries_json` | `text` | نعم | — | — |
| `updated_by_user_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `created_at` | `datetime` | لا | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |
| `ertiqasoft_username` | `varchar(190)` | نعم | — | — |
| `ertiqasoft_password` | `text` | نعم | — | — |
| `ertiqasoft_token` | `text` | نعم | — | — |
| `ertiqasoft_auth_state` | `varchar(40)` | لا | — | — |
| `ertiqasoft_whatsapp_linked` | `tinyint(1)` | لا | — | — |
| `ertiqasoft_sms_balance` | `varchar(60)` | نعم | — | — |
| `ertiqasoft_subscription` | `varchar(160)` | نعم | — | — |
| `ertiqasoft_send_id` | `bigint(20) unsigned` | نعم | — | — |
| `ertiqasoft_dest_type` | `tinyint(3) unsigned` | نعم | — | — |
| `ertiqasoft_instance_id` | `bigint(20) unsigned` | نعم | — | — |
| `ertiqasoft_last_check_at` | `datetime` | نعم | — | — |
| `ertiqasoft_last_test_at` | `datetime` | نعم | — | — |
| `ertiqasoft_device_id` | `varchar(190)` | نعم | — | — |

**الفهارس:**

- `fk_otp_providers_user` — غير فريد; الأعمدة: `updated_by_user_id`; النوع: `BTREE`.
- `idx_otp_providers_type` — غير فريد; الأعمدة: `provider_type`, `is_default`, `sort_order`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

**العلاقات:**

- `fk_otp_providers_user`: `updated_by_user_id` → `users.id`.

### `otp_provider_logs` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `provider_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `provider_name` | `varchar(160)` | نعم | — | — |
| `channel` | `varchar(20)` | لا | MUL | — |
| `action` | `varchar(60)` | لا | — | — |
| `destination` | `varchar(190)` | نعم | — | — |
| `status` | `varchar(20)` | لا | — | — |
| `http_status` | `smallint(5) unsigned` | نعم | — | — |
| `message` | `varchar(500)` | نعم | — | — |
| `created_by_user_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `created_at` | `datetime` | لا | — | — |

**الفهارس:**

- `fk_otp_provider_logs_user` — غير فريد; الأعمدة: `created_by_user_id`; النوع: `BTREE`.
- `idx_otp_provider_logs_channel` — غير فريد; الأعمدة: `channel`, `created_at`; النوع: `BTREE`.
- `idx_otp_provider_logs_provider` — غير فريد; الأعمدة: `provider_id`, `created_at`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

**العلاقات:**

- `fk_otp_provider_logs_provider`: `provider_id` → `otp_providers.id`.
- `fk_otp_provider_logs_user`: `created_by_user_id` → `users.id`.

### `otp_provider_settings` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `tinyint(3) unsigned` | لا | PRI | — |
| `whatsapp_provider` | `varchar(80)` | نعم | — | — |
| `whatsapp_api_url` | `varchar(500)` | نعم | — | — |
| `whatsapp_api_token` | `text` | نعم | — | — |
| `whatsapp_phone_number_id` | `varchar(180)` | نعم | — | — |
| `whatsapp_template_name` | `varchar(180)` | نعم | — | — |
| `whatsapp_language` | `varchar(40)` | لا | — | — |
| `sms_provider` | `varchar(80)` | نعم | — | — |
| `sms_api_url` | `varchar(500)` | نعم | — | — |
| `sms_api_key` | `text` | نعم | — | — |
| `sms_sender_id` | `varchar(120)` | نعم | — | — |
| `smtp_host` | `varchar(255)` | نعم | — | — |
| `smtp_port` | `smallint(5) unsigned` | لا | — | — |
| `smtp_username` | `varchar(255)` | نعم | — | — |
| `smtp_password` | `text` | نعم | — | — |
| `smtp_encryption` | `enum('none','tls','ssl')` | لا | — | — |
| `from_email` | `varchar(190)` | نعم | — | — |
| `from_name` | `varchar(180)` | نعم | — | — |
| `updated_by_user_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `fk_otp_provider_settings_user` — غير فريد; الأعمدة: `updated_by_user_id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

**العلاقات:**

- `fk_otp_provider_settings_user`: `updated_by_user_id` → `users.id`.

### `otp_registration_payloads` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `challenge_id` | `char(64)` | لا | PRI | — |
| `full_name` | `varchar(180)` | لا | — | — |
| `email` | `varchar(190)` | لا | — | — |
| `phone` | `varchar(32)` | لا | — | — |
| `password_hash` | `varchar(255)` | لا | — | — |
| `country_id` | `bigint(20) unsigned` | لا | MUL | — |
| `city_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `created_at` | `datetime` | لا | — | — |

**الفهارس:**

- `fk_otp_registration_city` — غير فريد; الأعمدة: `city_id`; النوع: `BTREE`.
- `fk_otp_registration_country` — غير فريد; الأعمدة: `country_id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `challenge_id`; النوع: `BTREE`.

**العلاقات:**

- `fk_otp_registration_challenge`: `challenge_id` → `otp_challenges.challenge_id`.
- `fk_otp_registration_city`: `city_id` → `cities.id`.
- `fk_otp_registration_country`: `country_id` → `countries.id`.

### `otp_settings` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `tinyint(3) unsigned` | لا | PRI | — |
| `enabled` | `tinyint(1)` | لا | — | — |
| `code_length` | `tinyint(3) unsigned` | لا | — | — |
| `ttl_minutes` | `smallint(5) unsigned` | لا | — | — |
| `resend_after_seconds` | `smallint(5) unsigned` | لا | — | — |
| `max_attempts` | `tinyint(3) unsigned` | لا | — | — |
| `max_sends_per_hour` | `tinyint(3) unsigned` | لا | — | — |
| `max_sends_per_day` | `smallint(5) unsigned` | لا | — | — |
| `whatsapp_enabled` | `tinyint(1)` | لا | — | — |
| `sms_enabled` | `tinyint(1)` | لا | — | — |
| `email_enabled` | `tinyint(1)` | لا | — | — |
| `updated_by_user_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |
| `lockout_minutes` | `smallint(5) unsigned` | لا | — | — |
| `default_channel` | `varchar(20)` | لا | — | — |
| `sender_name` | `varchar(180)` | لا | — | — |
| `brand_color` | `varchar(20)` | لا | — | — |
| `email_template_enabled` | `tinyint(1)` | لا | — | — |
| `email_template_style` | `varchar(30)` | لا | — | — |
| `email_template_subject` | `varchar(200)` | لا | — | — |
| `email_template_heading` | `varchar(200)` | لا | — | — |
| `email_template_intro` | `varchar(600)` | لا | — | — |
| `email_template_footer` | `varchar(600)` | لا | — | — |
| `whatsapp_template_enabled` | `tinyint(1)` | لا | — | — |
| `whatsapp_template_body` | `text` | نعم | — | — |

**الفهارس:**

- `fk_otp_settings_user` — غير فريد; الأعمدة: `updated_by_user_id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

**العلاقات:**

- `fk_otp_settings_user`: `updated_by_user_id` → `users.id`.

### `passengers` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `customer_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `nationality_country_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `full_name_ar` | `varchar(220)` | لا | — | — |
| `gender` | `enum('male','female')` | نعم | — | — |
| `phone_country_code` | `varchar(10)` | لا | — | — |
| `phone` | `varchar(32)` | لا | — | — |
| `passport_number` | `varchar(64)` | لا | MUL | — |
| `birth_date` | `date` | لا | — | — |
| `birth_place` | `varchar(180)` | لا | — | — |
| `passport_issue_date` | `date` | لا | — | — |
| `passport_issue_place` | `varchar(180)` | لا | — | — |
| `visa_type_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `visa_number` | `varchar(64)` | نعم | — | — |
| `passport_image_path` | `varchar(255)` | نعم | — | — |
| `is_saved` | `tinyint(1)` | لا | — | — |
| `consent_save` | `tinyint(1)` | لا | — | — |
| `is_active` | `tinyint(1)` | لا | — | — |
| `saved_at` | `datetime` | نعم | — | — |
| `updated_by` | `bigint(20) unsigned` | نعم | — | — |
| `created_at` | `datetime` | لا | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `fk_passengers_customer` — غير فريد; الأعمدة: `customer_id`; النوع: `BTREE`.
- `idx_passengers_nationality` — غير فريد; الأعمدة: `nationality_country_id`; النوع: `BTREE`.
- `idx_passengers_passport` — غير فريد; الأعمدة: `passport_number`; النوع: `BTREE`.
- `idx_passengers_visa_type` — غير فريد; الأعمدة: `visa_type_id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

**العلاقات:**

- `fk_passengers_customer`: `customer_id` → `customers.id`.
- `fk_passengers_nationality`: `nationality_country_id` → `countries.id`.
- `fk_passengers_visa_type`: `visa_type_id` → `visa_types.id`.

### `passenger_field_definitions` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `field_key` | `varchar(64)` | لا | UNI | — |
| `name_ar` | `varchar(160)` | لا | — | — |
| `name_en` | `varchar(160)` | لا | — | — |
| `description_ar` | `varchar(400)` | لا | — | — |
| `description_en` | `varchar(400)` | لا | — | — |
| `field_type` | `enum('text','number','date','select','multiselect','passport_number','visa_number','phone','email','file','image')` | لا | — | — |
| `is_core` | `tinyint(1)` | لا | — | — |
| `is_active` | `tinyint(1)` | لا | MUL | — |
| `is_required` | `tinyint(1)` | لا | — | — |
| `min_length` | `smallint(5) unsigned` | نعم | — | — |
| `max_length` | `smallint(5) unsigned` | نعم | — | — |
| `min_value` | `decimal(14,2)` | نعم | — | — |
| `max_value` | `decimal(14,2)` | نعم | — | — |
| `input_pattern` | `varchar(255)` | لا | — | — |
| `error_message_ar` | `varchar(255)` | لا | — | — |
| `error_message_en` | `varchar(255)` | لا | — | — |
| `default_value` | `varchar(255)` | لا | — | — |
| `allowed_chars` | `varchar(160)` | لا | — | — |
| `allowed_languages` | `varchar(160)` | لا | — | — |
| `options_json` | `text` | نعم | — | — |
| `show_on_site` | `tinyint(1)` | لا | — | — |
| `show_on_app` | `tinyint(1)` | لا | — | — |
| `depends_on_nationality` | `varchar(8)` | لا | — | — |
| `depends_on_visa_type_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `sort_order` | `smallint(6)` | لا | — | — |
| `created_at` | `datetime` | لا | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `idx_pfd_active_order` — غير فريد; الأعمدة: `is_active`, `sort_order`; النوع: `BTREE`.
- `idx_pfd_depends_visa` — غير فريد; الأعمدة: `depends_on_visa_type_id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `uq_pfd_key` — فريد; الأعمدة: `field_key`; النوع: `BTREE`.

**العلاقات:**

- `fk_pfd_depends_visa`: `depends_on_visa_type_id` → `visa_types.id`.

### `passenger_field_values` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `passenger_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `booking_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `customer_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `field_key` | `varchar(64)` | لا | — | — |
| `value_text` | `text` | نعم | — | — |
| `created_at` | `datetime` | لا | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `idx_pfv_booking` — غير فريد; الأعمدة: `booking_id`; النوع: `BTREE`.
- `idx_pfv_customer` — غير فريد; الأعمدة: `customer_id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `uq_pfv_passenger_field` — فريد; الأعمدة: `passenger_id`, `field_key`; النوع: `BTREE`.

### `passport_rules` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `country_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `is_enabled` | `tinyint(1)` | لا | — | — |
| `min_length` | `smallint(5) unsigned` | لا | — | — |
| `max_length` | `smallint(5) unsigned` | لا | — | — |
| `allowed_chars` | `varchar(160)` | لا | — | — |
| `regex` | `varchar(255)` | لا | — | — |
| `error_message_ar` | `varchar(255)` | لا | — | — |
| `error_message_en` | `varchar(255)` | لا | — | — |
| `created_at` | `datetime` | لا | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `idx_passport_rules_country` — غير فريد; الأعمدة: `country_id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

### `payments` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `booking_id` | `bigint(20) unsigned` | لا | MUL | — |
| `currency_id` | `bigint(20) unsigned` | لا | MUL | — |
| `exchange_rate` | `decimal(18,8)` | نعم | — | — |
| `base_amount` | `decimal(18,2)` | نعم | — | — |
| `amount` | `decimal(14,2)` | لا | — | — |
| `provider_fee_amount` | `decimal(14,2)` | نعم | — | — |
| `provider_net_amount` | `decimal(14,2)` | نعم | — | — |
| `provider_currency_code` | `char(3)` | نعم | — | — |
| `payment_method` | `enum('cash','bank_transfer','wallet','card','other')` | لا | — | — |
| `payment_channel` | `varchar(32)` | نعم | — | — |
| `gateway_provider` | `varchar(64)` | نعم | — | — |
| `provider_payment_id` | `varchar(160)` | نعم | — | — |
| `provider_invoice_id` | `varchar(160)` | نعم | — | — |
| `provider_status` | `varchar(64)` | نعم | — | — |
| `gateway_environment` | `varchar(16)` | نعم | — | — |
| `bank_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `status` | `enum('pending','completed','failed','refunded')` | لا | — | — |
| `internal_state` | `varchar(32)` | لا | — | — |
| `reference_number` | `varchar(128)` | نعم | — | — |
| `receipt_image_path` | `varchar(500)` | نعم | — | — |
| `metadata_json` | `longtext` | نعم | — | — |
| `received_by_user_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `created_at` | `datetime` | لا | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `fk_payments_booking` — غير فريد; الأعمدة: `booking_id`; النوع: `BTREE`.
- `fk_payments_currency` — غير فريد; الأعمدة: `currency_id`; النوع: `BTREE`.
- `fk_payments_receiver` — غير فريد; الأعمدة: `received_by_user_id`; النوع: `BTREE`.
- `idx_payments_bank` — غير فريد; الأعمدة: `bank_id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

**العلاقات:**

- `fk_payments_bank`: `bank_id` → `banks.id`.
- `fk_payments_booking`: `booking_id` → `bookings.id`.
- `fk_payments_currency`: `currency_id` → `currencies.id`.
- `fk_payments_receiver`: `received_by_user_id` → `users.id`.

### `payment_attempts` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `booking_id` | `bigint(20) unsigned` | لا | MUL | — |
| `payment_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `provider_code` | `varchar(64)` | لا | MUL | — |
| `attempt_type` | `varchar(32)` | لا | — | — |
| `idempotency_key` | `char(36)` | لا | — | — |
| `provider_payment_id` | `varchar(160)` | نعم | — | — |
| `provider_invoice_id` | `varchar(160)` | نعم | — | — |
| `state` | `varchar(32)` | لا | — | — |
| `provider_status` | `varchar(64)` | نعم | — | — |
| `amount` | `decimal(14,2)` | لا | — | — |
| `amount_minor` | `bigint(20) unsigned` | لا | — | — |
| `currency_id` | `bigint(20) unsigned` | لا | MUL | — |
| `currency_code` | `char(3)` | لا | — | — |
| `provider_fee_amount` | `decimal(14,2)` | نعم | — | — |
| `provider_net_amount` | `decimal(14,2)` | نعم | — | — |
| `checkout_url` | `text` | نعم | — | — |
| `request_hash` | `char(64)` | نعم | — | — |
| `response_json` | `longtext` | نعم | — | — |
| `last_error` | `varchar(500)` | نعم | — | — |
| `expires_at` | `datetime` | نعم | — | — |
| `completed_at` | `datetime` | نعم | — | — |
| `created_at` | `datetime` | لا | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `fk_payment_attempt_currency` — غير فريد; الأعمدة: `currency_id`; النوع: `BTREE`.
- `fk_payment_attempt_payment` — غير فريد; الأعمدة: `payment_id`; النوع: `BTREE`.
- `idx_payment_attempt_booking_state` — غير فريد; الأعمدة: `booking_id`, `state`, `created_at`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `uq_payment_attempt_idempotency` — فريد; الأعمدة: `provider_code`, `idempotency_key`; النوع: `BTREE`.
- `uq_payment_attempt_provider_invoice` — فريد; الأعمدة: `provider_code`, `provider_invoice_id`; النوع: `BTREE`.
- `uq_payment_attempt_provider_payment` — فريد; الأعمدة: `provider_code`, `provider_payment_id`; النوع: `BTREE`.

**العلاقات:**

- `fk_payment_attempt_booking`: `booking_id` → `bookings.id`.
- `fk_payment_attempt_currency`: `currency_id` → `currencies.id`.
- `fk_payment_attempt_payment`: `payment_id` → `payments.id`.

### `payment_gateway_settings` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `provider_code` | `varchar(64)` | لا | MUL | — |
| `provider_name` | `varchar(160)` | نعم | — | — |
| `payment_type` | `varchar(32)` | لا | — | — |
| `country_code` | `char(2)` | نعم | — | — |
| `icon_url` | `varchar(500)` | نعم | — | — |
| `sort_order` | `int(11)` | لا | — | — |
| `environment` | `varchar(16)` | لا | — | — |
| `display_name_ar` | `varchar(160)` | لا | — | — |
| `display_name_en` | `varchar(160)` | نعم | — | — |
| `description` | `text` | نعم | — | — |
| `is_enabled` | `tinyint(1)` | لا | — | — |
| `public_key` | `varchar(500)` | نعم | — | — |
| `secret_ciphertext` | `text` | نعم | — | — |
| `webhook_secret_ciphertext` | `text` | نعم | — | — |
| `webhook_url` | `varchar(500)` | نعم | — | — |
| `merchant_id_ciphertext` | `text` | نعم | — | — |
| `client_id_ciphertext` | `text` | نعم | — | — |
| `client_secret_ciphertext` | `text` | نعم | — | — |
| `min_amount` | `decimal(14,2)` | نعم | — | — |
| `max_amount` | `decimal(14,2)` | نعم | — | — |
| `allowed_countries_json` | `longtext` | نعم | — | — |
| `allowed_currencies_json` | `longtext` | نعم | — | — |
| `config_json` | `longtext` | نعم | — | — |
| `updated_by_user_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `created_at` | `datetime` | لا | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `fk_gateway_settings_user` — غير فريد; الأعمدة: `updated_by_user_id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `uq_gateway_provider_environment` — فريد; الأعمدة: `provider_code`, `environment`; النوع: `BTREE`.

**العلاقات:**

- `fk_gateway_settings_user`: `updated_by_user_id` → `users.id`.

### `payment_webhook_events` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `provider_code` | `varchar(64)` | لا | MUL | — |
| `event_id` | `varchar(160)` | لا | — | — |
| `event_type` | `varchar(100)` | نعم | — | — |
| `signature_valid` | `tinyint(1)` | لا | — | — |
| `payload_hash` | `char(64)` | لا | — | — |
| `payload_json` | `longtext` | لا | — | — |
| `processing_status` | `varchar(32)` | لا | MUL | — |
| `attempt_count` | `smallint(5) unsigned` | لا | — | — |
| `last_error` | `varchar(500)` | نعم | — | — |
| `received_at` | `datetime` | لا | — | — |
| `processed_at` | `datetime` | نعم | — | — |

**الفهارس:**

- `idx_payment_webhook_status` — غير فريد; الأعمدة: `processing_status`, `received_at`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `uq_payment_webhook_event` — فريد; الأعمدة: `provider_code`, `event_id`; النوع: `BTREE`.

### `permissions` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `code` | `varchar(80)` | لا | UNI | — |
| `name_ar` | `varchar(160)` | لا | — | — |
| `module_code` | `varchar(64)` | لا | — | — |
| `created_at` | `datetime` | لا | — | — |

**الفهارس:**

- `code` — فريد; الأعمدة: `code`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

### `platform_fee_policy` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `tinyint(3) unsigned` | لا | PRI | — |
| `policy_name` | `varchar(191)` | نعم | — | — |
| `cancellation_fee_percent` | `decimal(6,3)` | لا | — | — |
| `cancellation_fee_fixed` | `decimal(14,2)` | لا | — | — |
| `modification_fee_amount` | `decimal(14,2)` | لا | — | — |
| `route_change_fee_amount` | `decimal(14,2)` | لا | — | — |
| `allow_cancel` | `tinyint(1)` | لا | — | — |
| `allow_modify` | `tinyint(1)` | لا | — | — |
| `allow_route_change` | `tinyint(1)` | لا | — | — |
| `cancel_min_hours_before` | `int(11)` | لا | — | — |
| `modify_min_hours_before` | `int(11)` | لا | — | — |
| `terms_ar` | `varchar(1200)` | نعم | — | — |
| `updated_by_user_id` | `bigint(20) unsigned` | نعم | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |
| `allow_reschedule` | `tinyint(1)` | لا | — | — |
| `reschedule_fee_amount` | `decimal(14,2)` | لا | — | — |
| `reschedule_min_hours_before` | `int(11)` | لا | — | — |
| `policy_description` | `varchar(1000)` | نعم | — | — |
| `is_active` | `tinyint(1)` | لا | — | — |
| `effective_from` | `datetime` | نعم | — | — |
| `effective_to` | `datetime` | نعم | — | — |
| `currency_id` | `bigint(20) unsigned` | نعم | — | — |
| `min_penalty` | `decimal(14,2)` | لا | — | — |
| `max_penalty` | `decimal(14,2)` | نعم | — | — |
| `requires_approval` | `tinyint(1)` | لا | — | — |
| `notes_ar` | `varchar(1000)` | نعم | — | — |
| `free_period_hours` | `int(11)` | لا | — | — |
| `free_period_unit` | `enum('hours','days')` | لا | — | — |
| `cancel_calc_method` | `enum('percent','fixed','both')` | لا | — | — |
| `allow_modify_count` | `int(11)` | لا | — | — |
| `modify_last_hours_before` | `int(11)` | لا | — | — |
| `route_change_last_hours_before` | `int(11)` | لا | — | — |
| `no_show_enabled` | `tinyint(1)` | لا | — | — |
| `no_show_fee_percent` | `decimal(6,3)` | لا | — | — |
| `no_show_fee_fixed` | `decimal(14,2)` | لا | — | — |
| `no_show_non_refundable_percent` | `decimal(6,3)` | لا | — | — |
| `no_show_requires_approval` | `tinyint(1)` | لا | — | — |
| `refund_enabled` | `tinyint(1)` | لا | — | — |
| `refund_period_hours` | `int(11)` | لا | — | — |
| `refund_fee_percent` | `decimal(6,3)` | لا | — | — |
| `refund_fee_fixed` | `decimal(14,2)` | لا | — | — |
| `refund_min_fee` | `decimal(14,2)` | لا | — | — |
| `refund_max_fee` | `decimal(14,2)` | نعم | — | — |
| `refund_requires_approval` | `tinyint(1)` | لا | — | — |
| `refund_method` | `varchar(191)` | نعم | — | — |
| `refund_processing_days` | `int(11)` | لا | — | — |

**الفهارس:**

- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

### `public_page_settings` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `tinyint(3) unsigned` | لا | PRI | auto_increment |
| `page_key` | `varchar(40)` | لا | UNI | — |
| `is_visible` | `tinyint(1)` | لا | — | — |
| `title_ar` | `varchar(180)` | لا | — | — |
| `intro_ar` | `varchar(500)` | نعم | — | — |
| `body_ar` | `text` | نعم | — | — |
| `updated_by` | `bigint(20) unsigned` | نعم | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `page_key` — فريد; الأعمدة: `page_key`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

### `reference_sequences` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `prefix` | `char(2)` | لا | PRI | — |
| `next_value` | `bigint(20) unsigned` | لا | — | — |

**الفهارس:**

- `PRIMARY` — أساسي; الأعمدة: `prefix`; النوع: `BTREE`.

### `refunds` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `payment_id` | `bigint(20) unsigned` | لا | MUL | — |
| `currency_id` | `bigint(20) unsigned` | لا | MUL | — |
| `amount` | `decimal(14,2)` | لا | — | — |
| `status` | `varchar(32)` | لا | — | — |
| `provider_refund_id` | `varchar(160)` | نعم | — | — |
| `provider_payment_id` | `varchar(160)` | نعم | — | — |
| `idempotency_key` | `char(36)` | نعم | — | — |
| `gateway_fee_amount` | `decimal(14,2)` | نعم | — | — |
| `net_refund_amount` | `decimal(14,2)` | نعم | — | — |
| `reason_ar` | `varchar(500)` | لا | — | — |
| `failure_reason` | `varchar(500)` | نعم | — | — |
| `approved_by_user_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `refunded_at` | `datetime` | نعم | — | — |
| `created_at` | `datetime` | لا | — | — |

**الفهارس:**

- `fk_refunds_approver` — غير فريد; الأعمدة: `approved_by_user_id`; النوع: `BTREE`.
- `fk_refunds_currency` — غير فريد; الأعمدة: `currency_id`; النوع: `BTREE`.
- `fk_refunds_payment` — غير فريد; الأعمدة: `payment_id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

**العلاقات:**

- `fk_refunds_approver`: `approved_by_user_id` → `users.id`.
- `fk_refunds_currency`: `currency_id` → `currencies.id`.
- `fk_refunds_payment`: `payment_id` → `payments.id`.

### `registration_settings` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `tinyint(3) unsigned` | لا | PRI | — |
| `email_visible` | `tinyint(1)` | لا | — | — |
| `email_required` | `tinyint(1)` | لا | — | — |
| `phone_visible` | `tinyint(1)` | لا | — | — |
| `phone_required` | `tinyint(1)` | لا | — | — |
| `full_name_required` | `tinyint(1)` | لا | — | — |
| `username_enabled` | `tinyint(1)` | لا | — | — |
| `password_min_length` | `tinyint(3) unsigned` | لا | — | — |
| `updated_by` | `bigint(20) unsigned` | نعم | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

### `roles` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `code` | `varchar(64)` | لا | UNI | — |
| `name_ar` | `varchar(120)` | لا | — | — |
| `is_system` | `tinyint(1)` | لا | — | — |
| `created_at` | `datetime` | لا | — | — |

**الفهارس:**

- `code` — فريد; الأعمدة: `code`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

### `role_permissions` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `role_id` | `bigint(20) unsigned` | لا | PRI | — |
| `permission_id` | `bigint(20) unsigned` | لا | PRI | — |

**الفهارس:**

- `fk_role_permissions_permission` — غير فريد; الأعمدة: `permission_id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `role_id`, `permission_id`; النوع: `BTREE`.

**العلاقات:**

- `fk_role_permissions_permission`: `permission_id` → `permissions.id`.
- `fk_role_permissions_role`: `role_id` → `roles.id`.

### `routes` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `company_id` | `bigint(20) unsigned` | لا | MUL | — |
| `code` | `varchar(64)` | لا | — | — |
| `name_ar` | `varchar(220)` | لا | — | — |
| `route_type` | `enum('normal','tourist')` | لا | — | — |
| `journey_type` | `enum('direct','indirect')` | لا | — | — |
| `status` | `enum('active','inactive')` | لا | — | — |
| `created_by` | `bigint(20) unsigned` | نعم | MUL | — |
| `created_at` | `datetime` | لا | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `fk_routes_created_by` — غير فريد; الأعمدة: `created_by`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `uq_routes_company_code` — فريد; الأعمدة: `company_id`, `code`; النوع: `BTREE`.

**العلاقات:**

- `fk_routes_company`: `company_id` → `companies.id`.
- `fk_routes_created_by`: `created_by` → `users.id`.

### `route_segments` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `route_id` | `bigint(20) unsigned` | لا | MUL | — |
| `origin_stop_id` | `bigint(20) unsigned` | لا | MUL | — |
| `destination_stop_id` | `bigint(20) unsigned` | لا | MUL | — |
| `origin_order` | `smallint(5) unsigned` | لا | — | — |
| `destination_order` | `smallint(5) unsigned` | لا | — | — |
| `is_active` | `tinyint(1)` | لا | — | — |
| `created_at` | `datetime` | لا | — | — |

**الفهارس:**

- `fk_segments_destination` — غير فريد; الأعمدة: `destination_stop_id`; النوع: `BTREE`.
- `fk_segments_origin` — غير فريد; الأعمدة: `origin_stop_id`; النوع: `BTREE`.
- `idx_segment_search` — غير فريد; الأعمدة: `route_id`, `origin_order`, `destination_order`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `uq_route_segment` — فريد; الأعمدة: `route_id`, `origin_stop_id`, `destination_stop_id`; النوع: `BTREE`.

**العلاقات:**

- `fk_segments_destination`: `destination_stop_id` → `route_stops.id`.
- `fk_segments_origin`: `origin_stop_id` → `route_stops.id`.
- `fk_segments_route`: `route_id` → `routes.id`.

### `route_stops` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `route_id` | `bigint(20) unsigned` | لا | MUL | — |
| `station_id` | `bigint(20) unsigned` | لا | MUL | — |
| `stop_order` | `smallint(5) unsigned` | لا | — | — |
| `arrival_offset_minutes` | `int(11)` | نعم | — | — |
| `departure_offset_minutes` | `int(11)` | نعم | — | — |
| `created_at` | `datetime` | لا | — | — |

**الفهارس:**

- `fk_route_stops_station` — غير فريد; الأعمدة: `station_id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `uq_route_station` — فريد; الأعمدة: `route_id`, `station_id`; النوع: `BTREE`.
- `uq_route_stop_order` — فريد; الأعمدة: `route_id`, `stop_order`; النوع: `BTREE`.

**العلاقات:**

- `fk_route_stops_route`: `route_id` → `routes.id`.
- `fk_route_stops_station`: `station_id` → `stations.id`.

### `route_subroutes` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `company_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `origin_city_id` | `bigint(20) unsigned` | لا | MUL | — |
| `destination_city_id` | `bigint(20) unsigned` | لا | MUL | — |
| `origin_station_id` | `bigint(20) unsigned` | نعم | — | — |
| `currency_id` | `bigint(20) unsigned` | لا | MUL | — |
| `company_amount` | `decimal(14,2)` | لا | — | — |
| `amount` | `decimal(14,2)` | لا | — | — |
| `origin_arrival_time` | `time` | نعم | — | — |
| `origin_departure_time` | `time` | نعم | — | — |
| `destination_arrival_time` | `time` | نعم | — | — |
| `destination_departure_time` | `time` | نعم | — | — |
| `status` | `enum('active','inactive')` | لا | — | — |
| `created_by` | `bigint(20) unsigned` | نعم | MUL | — |
| `created_at` | `datetime` | لا | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `fk_subroutes_created_by` — غير فريد; الأعمدة: `created_by`; النوع: `BTREE`.
- `fk_subroutes_currency` — غير فريد; الأعمدة: `currency_id`; النوع: `BTREE`.
- `fk_subroutes_destination_city` — غير فريد; الأعمدة: `destination_city_id`; النوع: `BTREE`.
- `idx_subroutes_cities` — غير فريد; الأعمدة: `origin_city_id`, `destination_city_id`; النوع: `BTREE`.
- `idx_subroutes_company_status` — غير فريد; الأعمدة: `company_id`, `status`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

**العلاقات:**

- `fk_subroutes_company`: `company_id` → `companies.id`.
- `fk_subroutes_created_by`: `created_by` → `users.id`.
- `fk_subroutes_currency`: `currency_id` → `currencies.id`.
- `fk_subroutes_destination_city`: `destination_city_id` → `cities.id`.
- `fk_subroutes_origin_city`: `origin_city_id` → `cities.id`.

### `route_subroute_links` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `route_id` | `bigint(20) unsigned` | لا | MUL | — |
| `subroute_id` | `bigint(20) unsigned` | لا | MUL | — |
| `route_segment_id` | `bigint(20) unsigned` | لا | MUL | — |
| `stop_order` | `smallint(5) unsigned` | لا | — | — |
| `created_at` | `datetime` | لا | — | — |

**الفهارس:**

- `fk_route_subroute_links_segment` — غير فريد; الأعمدة: `route_segment_id`; النوع: `BTREE`.
- `fk_route_subroute_links_subroute` — غير فريد; الأعمدة: `subroute_id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `uq_route_subroute` — فريد; الأعمدة: `route_id`, `subroute_id`; النوع: `BTREE`.
- `uq_route_subroute_order` — فريد; الأعمدة: `route_id`, `stop_order`; النوع: `BTREE`.

**العلاقات:**

- `fk_route_subroute_links_route`: `route_id` → `routes.id`.
- `fk_route_subroute_links_segment`: `route_segment_id` → `route_segments.id`.
- `fk_route_subroute_links_subroute`: `subroute_id` → `route_subroutes.id`.

### `security_settings` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `tinyint(3) unsigned` | لا | PRI | — |
| `allow_multiple_sessions` | `tinyint(1)` | لا | — | — |
| `allow_multiple_devices` | `tinyint(1)` | لا | — | — |
| `max_sessions_per_user` | `smallint(5) unsigned` | لا | — | — |
| `max_devices_per_user` | `smallint(5) unsigned` | لا | — | — |
| `idle_timeout_minutes` | `smallint(5) unsigned` | لا | — | — |
| `updated_by` | `bigint(20) unsigned` | نعم | MUL | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |
| `trusted_devices_enabled` | `tinyint(1)` | لا | — | — |
| `trust_days` | `smallint(5) unsigned` | لا | — | — |
| `session_days` | `smallint(5) unsigned` | لا | — | — |
| `require_otp_new_device` | `tinyint(1)` | لا | — | — |
| `reverify_on_security_event` | `tinyint(1)` | لا | — | — |
| `untrust_policy` | `enum('manual','on_password_change','on_security_event')` | لا | — | — |

**الفهارس:**

- `fk_security_settings_user` — غير فريد; الأعمدة: `updated_by`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

**العلاقات:**

- `fk_security_settings_user`: `updated_by` → `users.id`.

### `segment_prices` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `company_id` | `bigint(20) unsigned` | لا | MUL | — |
| `route_segment_id` | `bigint(20) unsigned` | لا | MUL | — |
| `currency_id` | `bigint(20) unsigned` | لا | MUL | — |
| `amount` | `decimal(14,2)` | لا | — | — |
| `starts_at` | `datetime` | لا | — | — |
| `ends_at` | `datetime` | نعم | — | — |
| `status` | `enum('active','inactive')` | لا | — | — |
| `created_by` | `bigint(20) unsigned` | نعم | MUL | — |
| `created_at` | `datetime` | لا | — | — |

**الفهارس:**

- `fk_segment_prices_creator` — غير فريد; الأعمدة: `created_by`; النوع: `BTREE`.
- `fk_segment_prices_currency` — غير فريد; الأعمدة: `currency_id`; النوع: `BTREE`.
- `fk_segment_prices_segment` — غير فريد; الأعمدة: `route_segment_id`; النوع: `BTREE`.
- `idx_segment_prices_lookup` — غير فريد; الأعمدة: `company_id`, `route_segment_id`, `currency_id`, `starts_at`, `ends_at`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

**العلاقات:**

- `fk_segment_prices_company`: `company_id` → `companies.id`.
- `fk_segment_prices_creator`: `created_by` → `users.id`.
- `fk_segment_prices_currency`: `currency_id` → `currencies.id`.
- `fk_segment_prices_segment`: `route_segment_id` → `route_segments.id`.

### `site_identity_translations` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `site_id` | `tinyint(3) unsigned` | لا | MUL | — |
| `language_id` | `smallint(5) unsigned` | لا | — | — |
| `site_name` | `varchar(180)` | لا | — | — |
| `tagline` | `varchar(255)` | نعم | — | — |
| `footer_text` | `varchar(255)` | لا | — | — |
| `updated_by` | `bigint(20) unsigned` | نعم | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `uq_site_identity_language` — فريد; الأعمدة: `site_id`, `language_id`; النوع: `BTREE`.

### `site_settings` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `tinyint(3) unsigned` | لا | PRI | — |
| `site_name_ar` | `varchar(180)` | لا | — | — |
| `tagline_ar` | `varchar(255)` | نعم | — | — |
| `logo_path` | `varchar(255)` | نعم | — | — |
| `icon_path` | `varchar(255)` | نعم | — | — |
| `footer_text_ar` | `varchar(255)` | لا | — | — |
| `password_policy` | `enum('normal','medium','complex','numeric','optional')` | لا | — | — |
| `updated_by` | `bigint(20) unsigned` | نعم | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |
| `default_language_code` | `varchar(16)` | نعم | — | — |
| `password_min_length` | `tinyint(3) unsigned` | لا | — | — |

**الفهارس:**

- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

### `stations` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `city_id` | `bigint(20) unsigned` | لا | MUL | — |
| `name_ar` | `varchar(180)` | لا | — | — |
| `address` | `varchar(400)` | نعم | — | — |
| `latitude` | `decimal(10,7)` | نعم | — | — |
| `longitude` | `decimal(10,7)` | نعم | — | — |
| `station_type` | `enum('company','agent')` | لا | — | — |
| `company_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `agent_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `is_active` | `tinyint(1)` | لا | — | — |
| `created_at` | `datetime` | لا | — | — |

**الفهارس:**

- `idx_stations_agent` — غير فريد; الأعمدة: `agent_id`; النوع: `BTREE`.
- `idx_stations_company` — غير فريد; الأعمدة: `company_id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `uq_stations_city_name` — فريد; الأعمدة: `city_id`, `name_ar`; النوع: `BTREE`.

**العلاقات:**

- `fk_stations_agent`: `agent_id` → `agents.id`.
- `fk_stations_city`: `city_id` → `cities.id`.
- `fk_stations_company`: `company_id` → `companies.id`.

### `tax_settings` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `tinyint(3) unsigned` | لا | PRI | — |
| `vat_enabled` | `tinyint(1)` | لا | — | — |
| `vat_rate` | `decimal(9,4)` | نعم | — | — |
| `tax_label_ar` | `varchar(160)` | نعم | — | — |
| `invoice_mode` | `varchar(32)` | لا | — | — |
| `zatca_integration_enabled` | `tinyint(1)` | لا | — | — |
| `supplier_snapshot_json` | `longtext` | نعم | — | — |
| `updated_by_user_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `fk_tax_settings_user` — غير فريد; الأعمدة: `updated_by_user_id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

**العلاقات:**

- `fk_tax_settings_user`: `updated_by_user_id` → `users.id`.

### `tickets` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `ticket_number` | `varchar(32)` | لا | UNI | — |
| `booking_id` | `bigint(20) unsigned` | لا | MUL | — |
| `booking_passenger_id` | `bigint(20) unsigned` | لا | MUL | — |
| `booking_seat_id` | `bigint(20) unsigned` | لا | MUL | — |
| `currency_id` | `bigint(20) unsigned` | لا | MUL | — |
| `amount` | `decimal(14,2)` | لا | — | — |
| `status` | `enum('active','used','cancelled','void')` | لا | — | — |
| `qr_token` | `char(64)` | لا | UNI | — |
| `issued_at` | `datetime` | لا | — | — |

**الفهارس:**

- `fk_tickets_booking` — غير فريد; الأعمدة: `booking_id`; النوع: `BTREE`.
- `fk_tickets_currency` — غير فريد; الأعمدة: `currency_id`; النوع: `BTREE`.
- `fk_tickets_passenger` — غير فريد; الأعمدة: `booking_passenger_id`; النوع: `BTREE`.
- `fk_tickets_seat` — غير فريد; الأعمدة: `booking_seat_id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `qr_token` — فريد; الأعمدة: `qr_token`; النوع: `BTREE`.
- `ticket_number` — فريد; الأعمدة: `ticket_number`; النوع: `BTREE`.

**العلاقات:**

- `fk_tickets_booking`: `booking_id` → `bookings.id`.
- `fk_tickets_currency`: `currency_id` → `currencies.id`.
- `fk_tickets_passenger`: `booking_passenger_id` → `booking_passengers.id`.
- `fk_tickets_seat`: `booking_seat_id` → `booking_seats.id`.

### `ticket_templates` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `name` | `varchar(160)` | لا | — | — |
| `channel` | `enum('site','app','shared')` | لا | — | — |
| `is_default` | `tinyint(1)` | لا | MUL | — |
| `is_active` | `tinyint(1)` | لا | — | — |
| `logo_path` | `varchar(255)` | نعم | — | — |
| `title` | `varchar(200)` | لا | — | — |
| `primary_color` | `varchar(20)` | لا | — | — |
| `secondary_color` | `varchar(20)` | لا | — | — |
| `background_color` | `varchar(20)` | لا | — | — |
| `text_color` | `varchar(20)` | لا | — | — |
| `font_family` | `varchar(120)` | لا | — | — |
| `font_size_scale` | `tinyint(3) unsigned` | لا | — | — |
| `border_style` | `varchar(40)` | لا | — | — |
| `border_color` | `varchar(20)` | لا | — | — |
| `info_order_json` | `text` | نعم | — | — |
| `header_html` | `text` | نعم | — | — |
| `footer_html` | `text` | نعم | — | — |
| `contact_info` | `text` | نعم | — | — |
| `terms` | `text` | نعم | — | — |
| `show_qr` | `tinyint(1)` | لا | — | — |
| `layout_json` | `text` | نعم | — | — |
| `created_by` | `bigint(20) unsigned` | نعم | — | — |
| `created_at` | `datetime` | لا | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `idx_ticket_templates_default` — غير فريد; الأعمدة: `is_default`, `is_active`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

### `translations` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `language_id` | `smallint(5) unsigned` | لا | MUL | — |
| `translation_key_id` | `bigint(20) unsigned` | لا | MUL | — |
| `value` | `text` | نعم | — | — |
| `updated_by` | `bigint(20) unsigned` | نعم | MUL | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `fk_translations_user` — غير فريد; الأعمدة: `updated_by`; النوع: `BTREE`.
- `idx_translations_key` — غير فريد; الأعمدة: `translation_key_id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `uq_translations_language_key` — فريد; الأعمدة: `language_id`, `translation_key_id`; النوع: `BTREE`.

**العلاقات:**

- `fk_translations_key`: `translation_key_id` → `translation_keys.id`.
- `fk_translations_language`: `language_id` → `languages.id`.
- `fk_translations_user`: `updated_by` → `users.id`.

### `translation_keys` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `key_name` | `varchar(190)` | لا | UNI | — |
| `description` | `varchar(255)` | نعم | — | — |
| `context` | `varchar(80)` | نعم | — | — |
| `created_at` | `datetime` | لا | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `uq_translation_keys_name` — فريد; الأعمدة: `key_name`; النوع: `BTREE`.

### `trips` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `company_id` | `bigint(20) unsigned` | لا | MUL | — |
| `route_id` | `bigint(20) unsigned` | لا | MUL | — |
| `route_subroute_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `bus_id` | `bigint(20) unsigned` | لا | MUL | — |
| `driver_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `trip_number` | `varchar(64)` | لا | — | — |
| `trip_type` | `varchar(30)` | لا | — | — |
| `bus_type` | `varchar(100)` | نعم | — | — |
| `agent_commission_type` | `enum('percentage','fixed')` | نعم | — | — |
| `agent_commission_value` | `decimal(12,4)` | نعم | — | — |
| `seat_count` | `smallint(5) unsigned` | لا | — | — |
| `recurrence_group` | `varchar(64)` | نعم | MUL | — |
| `recurrence_index` | `smallint(5) unsigned` | نعم | — | — |
| `departure_at` | `datetime` | لا | — | — |
| `arrival_at` | `datetime` | لا | — | — |
| `booking_open_at` | `datetime` | نعم | — | — |
| `booking_close_at` | `datetime` | نعم | — | — |
| `status` | `enum('scheduled','open','boarding','completed','cancelled','expired')` | لا | — | — |
| `created_by` | `bigint(20) unsigned` | نعم | MUL | — |
| `created_at` | `datetime` | لا | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `fk_trips_bus` — غير فريد; الأعمدة: `bus_id`; النوع: `BTREE`.
- `fk_trips_creator` — غير فريد; الأعمدة: `created_by`; النوع: `BTREE`.
- `fk_trips_route` — غير فريد; الأعمدة: `route_id`; النوع: `BTREE`.
- `idx_trips_driver` — غير فريد; الأعمدة: `driver_id`, `departure_at`; النوع: `BTREE`.
- `idx_trips_recurrence_group` — غير فريد; الأعمدة: `recurrence_group`, `departure_at`; النوع: `BTREE`.
- `idx_trips_route_subroute` — غير فريد; الأعمدة: `route_subroute_id`; النوع: `BTREE`.
- `idx_trips_search` — غير فريد; الأعمدة: `company_id`, `route_id`, `status`, `departure_at`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `uq_trips_company_number_date` — فريد; الأعمدة: `company_id`, `trip_number`, `departure_at`; النوع: `BTREE`.

**العلاقات:**

- `fk_trips_bus`: `bus_id` → `buses.id`.
- `fk_trips_company`: `company_id` → `companies.id`.
- `fk_trips_creator`: `created_by` → `users.id`.
- `fk_trips_route`: `route_id` → `routes.id`.
- `fk_trips_subroute`: `route_subroute_id` → `route_subroutes.id`.

### `trip_display_settings` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `tinyint(3) unsigned` | لا | PRI | — |
| `show_company_cost` | `tinyint(1)` | لا | — | — |
| `show_available_seats` | `tinyint(1)` | لا | — | — |
| `show_bookings_button` | `tinyint(1)` | لا | — | — |
| `show_agent_commission` | `tinyint(1)` | لا | — | — |
| `show_price_change_badge` | `tinyint(1)` | لا | — | — |
| `updated_by` | `bigint(20) unsigned` | نعم | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |
| `allow_agent_payment` | `tinyint(1)` | لا | — | — |
| `allow_company_payment` | `tinyint(1)` | لا | — | — |
| `allow_bank_transfer` | `tinyint(1)` | لا | — | — |
| `hold_minutes` | `int(11)` | لا | — | — |

**الفهارس:**

- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

### `trip_price_change_logs` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `trip_id` | `bigint(20) unsigned` | لا | MUL | — |
| `route_segment_id` | `bigint(20) unsigned` | لا | MUL | — |
| `currency_id` | `bigint(20) unsigned` | لا | MUL | — |
| `previous_amount` | `decimal(14,2)` | لا | — | — |
| `current_amount` | `decimal(14,2)` | لا | — | — |
| `change_type` | `enum('increase','decrease')` | لا | — | — |
| `changed_by` | `bigint(20) unsigned` | نعم | MUL | — |
| `created_at` | `datetime` | لا | — | — |

**الفهارس:**

- `fk_trip_price_change_currency` — غير فريد; الأعمدة: `currency_id`; النوع: `BTREE`.
- `fk_trip_price_change_segment` — غير فريد; الأعمدة: `route_segment_id`; النوع: `BTREE`.
- `fk_trip_price_change_user` — غير فريد; الأعمدة: `changed_by`; النوع: `BTREE`.
- `idx_trip_price_change_trip_segment` — غير فريد; الأعمدة: `trip_id`, `route_segment_id`, `created_at`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.

**العلاقات:**

- `fk_trip_price_change_currency`: `currency_id` → `currencies.id`.
- `fk_trip_price_change_segment`: `route_segment_id` → `route_segments.id`.
- `fk_trip_price_change_trip`: `trip_id` → `trips.id`.
- `fk_trip_price_change_user`: `changed_by` → `users.id`.

### `trip_reviews` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `trip_id` | `bigint(20) unsigned` | لا | MUL | — |
| `booking_id` | `bigint(20) unsigned` | لا | UNI | — |
| `customer_id` | `bigint(20) unsigned` | لا | MUL | — |
| `rating` | `tinyint(3) unsigned` | لا | — | — |
| `company_rating` | `tinyint(3) unsigned` | نعم | — | — |
| `agent_rating` | `tinyint(3) unsigned` | نعم | — | — |
| `recommendation` | `tinyint(1)` | لا | — | — |
| `comment` | `varchar(1000)` | نعم | — | — |
| `status` | `enum('published','hidden')` | لا | — | — |
| `created_at` | `datetime` | لا | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `fk_trip_reviews_customer` — غير فريد; الأعمدة: `customer_id`; النوع: `BTREE`.
- `idx_trip_reviews_trip_status` — غير فريد; الأعمدة: `trip_id`, `status`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `uq_trip_reviews_booking` — فريد; الأعمدة: `booking_id`; النوع: `BTREE`.

**العلاقات:**

- `fk_trip_reviews_booking`: `booking_id` → `bookings.id`.
- `fk_trip_reviews_customer`: `customer_id` → `customers.id`.
- `fk_trip_reviews_trip`: `trip_id` → `trips.id`.

### `trip_seat_inventory` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `trip_id` | `bigint(20) unsigned` | لا | MUL | — |
| `bus_seat_id` | `bigint(20) unsigned` | لا | MUL | — |
| `is_available` | `tinyint(1)` | لا | — | — |
| `created_at` | `datetime` | لا | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `fk_trip_inventory_seat` — غير فريد; الأعمدة: `bus_seat_id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `uq_trip_inventory_seat` — فريد; الأعمدة: `trip_id`, `bus_seat_id`; النوع: `BTREE`.

**العلاقات:**

- `fk_trip_inventory_seat`: `bus_seat_id` → `bus_seats.id`.
- `fk_trip_inventory_trip`: `trip_id` → `trips.id`.

### `trip_segment_prices` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `trip_id` | `bigint(20) unsigned` | لا | MUL | — |
| `route_segment_id` | `bigint(20) unsigned` | لا | MUL | — |
| `currency_id` | `bigint(20) unsigned` | لا | MUL | — |
| `company_amount` | `decimal(14,2)` | لا | — | — |
| `amount` | `decimal(14,2)` | لا | — | — |
| `source_price_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `created_at` | `datetime` | لا | — | — |

**الفهارس:**

- `fk_trip_segment_prices_currency` — غير فريد; الأعمدة: `currency_id`; النوع: `BTREE`.
- `fk_trip_segment_prices_segment` — غير فريد; الأعمدة: `route_segment_id`; النوع: `BTREE`.
- `fk_trip_segment_prices_source` — غير فريد; الأعمدة: `source_price_id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `uq_trip_segment_price` — فريد; الأعمدة: `trip_id`, `route_segment_id`, `currency_id`; النوع: `BTREE`.

**العلاقات:**

- `fk_trip_segment_prices_currency`: `currency_id` → `currencies.id`.
- `fk_trip_segment_prices_segment`: `route_segment_id` → `route_segments.id`.
- `fk_trip_segment_prices_source`: `source_price_id` → `segment_prices.id`.
- `fk_trip_segment_prices_trip`: `trip_id` → `trips.id`.

### `users` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `full_name` | `varchar(180)` | لا | — | — |
| `username` | `varchar(80)` | نعم | UNI | — |
| `email` | `varchar(190)` | نعم | UNI | — |
| `phone` | `varchar(32)` | نعم | UNI | — |
| `timezone` | `varchar(64)` | نعم | — | — |
| `profile_image_path` | `varchar(255)` | نعم | — | — |
| `password_hash` | `varchar(255)` | لا | — | — |
| `status` | `enum('active','suspended','pending')` | لا | — | — |
| `last_login_at` | `datetime` | نعم | — | — |
| `created_at` | `datetime` | لا | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |
| `admin_notes` | `varchar(500)` | نعم | — | — |
| `email_verified_at` | `datetime` | نعم | — | — |
| `phone_verified_at` | `datetime` | نعم | — | — |

**الفهارس:**

- `email` — فريد; الأعمدة: `email`; النوع: `BTREE`.
- `phone` — فريد; الأعمدة: `phone`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `username` — فريد; الأعمدة: `username`; النوع: `BTREE`.

### `user_devices` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `user_id` | `bigint(20) unsigned` | لا | MUL | — |
| `device_identifier` | `char(64)` | لا | — | — |
| `device_name` | `varchar(120)` | نعم | — | — |
| `device_type` | `varchar(50)` | نعم | — | — |
| `platform` | `varchar(40)` | نعم | — | — |
| `operating_system` | `varchar(100)` | نعم | — | — |
| `browser` | `varchar(100)` | نعم | — | — |
| `last_user_agent` | `varchar(500)` | نعم | — | — |
| `last_ip_address` | `varchar(45)` | نعم | — | — |
| `last_seen_at` | `datetime` | لا | — | — |
| `created_at` | `datetime` | لا | — | — |
| `blocked` | `tinyint(1)` | لا | — | — |
| `revoked_at` | `datetime` | نعم | — | — |
| `is_trusted` | `tinyint(1)` | لا | — | — |
| `trust_token_hash` | `char(64)` | نعم | — | — |
| `trust_expires_at` | `datetime` | نعم | — | — |
| `unlimited_trust` | `tinyint(1)` | لا | — | — |
| `last_otp_verified_at` | `datetime` | نعم | — | — |
| `trusted_at` | `datetime` | نعم | — | — |

**الفهارس:**

- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `uq_user_device` — فريد; الأعمدة: `user_id`, `device_identifier`; النوع: `BTREE`.

**العلاقات:**

- `fk_user_devices_user`: `user_id` → `users.id`.

### `user_language_preferences` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `user_id` | `bigint(20) unsigned` | لا | PRI | — |
| `language_id` | `smallint(5) unsigned` | لا | MUL | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `fk_user_language_language` — غير فريد; الأعمدة: `language_id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `user_id`; النوع: `BTREE`.

**العلاقات:**

- `fk_user_language_language`: `language_id` → `languages.id`.
- `fk_user_language_user`: `user_id` → `users.id`.

### `user_roles` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `user_id` | `bigint(20) unsigned` | لا | MUL | — |
| `role_id` | `bigint(20) unsigned` | لا | MUL | — |
| `company_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `created_at` | `datetime` | لا | — | — |

**الفهارس:**

- `fk_user_roles_company` — غير فريد; الأعمدة: `company_id`; النوع: `BTREE`.
- `fk_user_roles_role` — غير فريد; الأعمدة: `role_id`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `uq_user_roles_scope` — فريد; الأعمدة: `user_id`, `role_id`, `company_id`; النوع: `BTREE`.

**العلاقات:**

- `fk_user_roles_company`: `company_id` → `companies.id`.
- `fk_user_roles_role`: `role_id` → `roles.id`.
- `fk_user_roles_user`: `user_id` → `users.id`.

### `user_sessions` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `user_id` | `bigint(20) unsigned` | لا | MUL | — |
| `session_hash` | `char(64)` | لا | UNI | — |
| `device_identifier` | `char(64)` | نعم | — | — |
| `status` | `enum('active','expired','logged_out','revoked')` | لا | MUL | — |
| `device_type` | `varchar(40)` | نعم | — | — |
| `operating_system` | `varchar(120)` | نعم | — | — |
| `browser` | `varchar(160)` | نعم | — | — |
| `ip_address` | `varchar(45)` | نعم | — | — |
| `location_label` | `varchar(180)` | نعم | — | — |
| `last_activity_at` | `datetime` | لا | — | — |
| `expires_at` | `datetime` | لا | — | — |
| `ended_at` | `datetime` | نعم | — | — |
| `created_at` | `datetime` | لا | — | — |

**الفهارس:**

- `idx_user_sessions_expiry` — غير فريد; الأعمدة: `status`, `expires_at`; النوع: `BTREE`.
- `idx_user_sessions_user_status` — غير فريد; الأعمدة: `user_id`, `status`, `last_activity_at`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `uq_user_sessions_hash` — فريد; الأعمدة: `session_hash`; النوع: `BTREE`.

**العلاقات:**

- `fk_user_sessions_user`: `user_id` → `users.id`.

### `visa_types` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `code` | `varchar(40)` | لا | UNI | — |
| `name_ar` | `varchar(120)` | لا | — | — |
| `name_en` | `varchar(120)` | لا | — | — |
| `requires_visa_number` | `tinyint(1)` | لا | — | — |
| `is_resident` | `tinyint(1)` | لا | — | — |
| `is_active` | `tinyint(1)` | لا | — | — |
| `sort_order` | `smallint(6)` | لا | — | — |
| `created_at` | `datetime` | لا | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `uq_visa_types_code` — فريد; الأعمدة: `code`; النوع: `BTREE`.

### `vouchers` — جدول

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | PRI | auto_increment |
| `company_id` | `bigint(20) unsigned` | لا | MUL | — |
| `currency_id` | `bigint(20) unsigned` | لا | MUL | — |
| `account_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `voucher_number` | `varchar(32)` | لا | — | — |
| `voucher_type` | `enum('receipt','payment')` | لا | MUL | — |
| `amount` | `decimal(14,2)` | لا | — | — |
| `exchange_rate` | `decimal(18,8)` | نعم | — | — |
| `base_amount` | `decimal(18,2)` | نعم | — | — |
| `party_type` | `enum('agent','customer','company','other')` | لا | MUL | — |
| `party_id` | `bigint(20) unsigned` | نعم | — | — |
| `party_name` | `varchar(180)` | نعم | — | — |
| `payment_method` | `enum('cash','bank_transfer','wallet','card','other')` | لا | — | — |
| `bank_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `booking_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `description_ar` | `varchar(500)` | نعم | — | — |
| `status` | `enum('draft','posted','cancelled')` | لا | — | — |
| `created_by_user_id` | `bigint(20) unsigned` | نعم | MUL | — |
| `posted_at` | `datetime` | نعم | — | — |
| `cancelled_at` | `datetime` | نعم | — | — |
| `created_at` | `datetime` | لا | — | — |
| `updated_at` | `datetime` | لا | — | on update current_timestamp() |

**الفهارس:**

- `fk_vouchers_account` — غير فريد; الأعمدة: `account_id`; النوع: `BTREE`.
- `fk_vouchers_bank` — غير فريد; الأعمدة: `bank_id`; النوع: `BTREE`.
- `fk_vouchers_booking` — غير فريد; الأعمدة: `booking_id`; النوع: `BTREE`.
- `fk_vouchers_currency` — غير فريد; الأعمدة: `currency_id`; النوع: `BTREE`.
- `fk_vouchers_user` — غير فريد; الأعمدة: `created_by_user_id`; النوع: `BTREE`.
- `idx_vouchers_company_date` — غير فريد; الأعمدة: `company_id`, `created_at`; النوع: `BTREE`.
- `idx_vouchers_party` — غير فريد; الأعمدة: `party_type`, `party_id`; النوع: `BTREE`.
- `idx_vouchers_type_status` — غير فريد; الأعمدة: `voucher_type`, `status`; النوع: `BTREE`.
- `PRIMARY` — أساسي; الأعمدة: `id`; النوع: `BTREE`.
- `uq_vouchers_company_number` — فريد; الأعمدة: `company_id`, `voucher_number`; النوع: `BTREE`.

**العلاقات:**

- `fk_vouchers_account`: `account_id` → `accounts.id`.
- `fk_vouchers_bank`: `bank_id` → `banks.id`.
- `fk_vouchers_booking`: `booking_id` → `bookings.id`.
- `fk_vouchers_company`: `company_id` → `companies.id`.
- `fk_vouchers_currency`: `currency_id` → `currencies.id`.
- `fk_vouchers_user`: `created_by_user_id` → `users.id`.

### `v_accounting_integrity` — عرض

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `issue_code` | `varchar(28)` | لا | — | — |
| `issue_title` | `varchar(37)` | لا | — | — |
| `metric` | `decimal(37,2)` | نعم | — | — |
| `severity` | `varchar(8)` | نعم | — | — |

### `v_agent_bookings_commission` — عرض

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | — | — |
| `agent_id` | `bigint(20) unsigned` | لا | — | — |
| `booking_id` | `bigint(20) unsigned` | لا | — | — |
| `currency_id` | `bigint(20) unsigned` | لا | — | — |
| `commission_type` | `enum('percentage','fixed')` | لا | — | — |
| `rate_value` | `decimal(12,4)` | لا | — | — |
| `amount` | `decimal(14,2)` | لا | — | — |
| `status` | `enum('pending','payable','paid','cancelled')` | لا | — | — |
| `created_at` | `datetime` | لا | — | — |
| `booking_number` | `varchar(32)` | لا | — | — |
| `company_id` | `bigint(20) unsigned` | لا | — | — |
| `total_amount` | `decimal(14,2)` | لا | — | — |
| `booking_status` | `enum('pending','confirmed','cancelled','rejected','completed','expired','deleted')` | لا | — | — |

### `v_agent_wallet_overview` — عرض

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `wallet_id` | `bigint(20) unsigned` | لا | — | — |
| `agent_id` | `bigint(20) unsigned` | لا | — | — |
| `currency_id` | `bigint(20) unsigned` | لا | — | — |
| `balance` | `decimal(14,2)` | لا | — | — |
| `credit_limit` | `decimal(14,2)` | لا | — | — |
| `used_debt` | `decimal(14,2)` | لا | — | — |
| `minimum_balance` | `decimal(14,2)` | لا | — | — |
| `updated_at` | `datetime` | لا | — | — |
| `company_id` | `bigint(20) unsigned` | نعم | — | — |
| `user_id` | `bigint(20) unsigned` | لا | — | — |
| `agent_code` | `char(10)` | نعم | — | — |
| `commission_type` | `enum('percentage','fixed')` | لا | — | — |
| `commission_value` | `decimal(12,4)` | لا | — | — |
| `agent_status` | `enum('active','financially_blocked','suspended')` | لا | — | — |
| `credit_enabled` | `tinyint(1)` | لا | — | — |
| `block_at_minimum_balance` | `tinyint(1)` | لا | — | — |
| `agent_name` | `varchar(180)` | لا | — | — |
| `agent_phone` | `varchar(32)` | نعم | — | — |
| `agent_email` | `varchar(190)` | نعم | — | — |
| `currency_code` | `char(3)` | لا | — | — |
| `currency_symbol` | `varchar(16)` | لا | — | — |
| `available_amount` | `decimal(16,2)` | لا | — | — |

### `v_booking_details` — عرض

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | — | — |
| `booking_number` | `varchar(32)` | لا | — | — |
| `company_id` | `bigint(20) unsigned` | لا | — | — |
| `trip_id` | `bigint(20) unsigned` | لا | — | — |
| `customer_id` | `bigint(20) unsigned` | نعم | — | — |
| `agent_id` | `bigint(20) unsigned` | نعم | — | — |
| `created_by_user_id` | `bigint(20) unsigned` | لا | — | — |
| `source` | `enum('website','admin','agent','android','iphone','api')` | لا | — | — |
| `currency_id` | `bigint(20) unsigned` | لا | — | — |
| `subtotal_amount` | `decimal(14,2)` | لا | — | — |
| `discount_amount` | `decimal(14,2)` | لا | — | — |
| `commission_amount` | `decimal(14,2)` | لا | — | — |
| `agent_commission_type` | `enum('percentage','fixed')` | نعم | — | — |
| `agent_commission_rate` | `decimal(12,4)` | لا | — | — |
| `company_cost_amount` | `decimal(14,2)` | لا | — | — |
| `company_payable_amount` | `decimal(14,2)` | لا | — | — |
| `platform_commission_amount` | `decimal(14,2)` | لا | — | — |
| `total_amount` | `decimal(14,2)` | لا | — | — |
| `tax_amount` | `decimal(14,2)` | نعم | — | — |
| `tax_rate` | `decimal(9,4)` | نعم | — | — |
| `tax_snapshot_json` | `longtext` | نعم | — | — |
| `exchange_rate_used` | `decimal(18,8)` | نعم | — | — |
| `status` | `enum('pending','confirmed','cancelled','rejected','completed','expired','deleted')` | لا | — | — |
| `payment_status` | `enum('unpaid','pending','paid','refunded')` | لا | — | — |
| `held_until` | `datetime` | لا | — | — |
| `confirmed_at` | `datetime` | نعم | — | — |
| `rejected_at` | `datetime` | نعم | — | — |
| `cancelled_at` | `datetime` | نعم | — | — |
| `cancellation_reason` | `varchar(500)` | نعم | — | — |
| `created_at` | `datetime` | لا | — | — |
| `updated_at` | `datetime` | لا | — | — |
| `company_name` | `varchar(180)` | لا | — | — |
| `company_phone` | `varchar(32)` | نعم | — | — |
| `company_email` | `varchar(190)` | نعم | — | — |
| `trip_number` | `varchar(64)` | لا | — | — |
| `departure_at` | `datetime` | لا | — | — |
| `arrival_at` | `datetime` | لا | — | — |
| `trip_status` | `enum('scheduled','open','boarding','completed','cancelled','expired')` | لا | — | — |
| `route_name` | `varchar(220)` | لا | — | — |
| `currency_code` | `char(3)` | لا | — | — |
| `currency_symbol` | `varchar(16)` | لا | — | — |
| `customer_name` | `varchar(180)` | نعم | — | — |
| `customer_email` | `varchar(190)` | نعم | — | — |
| `customer_phone` | `varchar(32)` | نعم | — | — |
| `payment_channel` | `varchar(32)` | نعم | — | — |
| `payment_bank_id` | `bigint(20) unsigned` | نعم | — | — |
| `payment_bank_name` | `varchar(180)` | نعم | — | — |
| `payment_bank_account` | `varchar(128)` | نعم | — | — |
| `payment_reference_number` | `varchar(128)` | نعم | — | — |
| `payment_receipt_image_path` | `varchar(500)` | نعم | — | — |
| `review_submitted` | `bigint(21)` | نعم | — | — |

### `v_booking_list` — عرض

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | — | — |
| `booking_number` | `varchar(32)` | لا | — | — |
| `status` | `enum('pending','confirmed','cancelled','rejected','completed','expired','deleted')` | لا | — | — |
| `payment_status` | `enum('unpaid','pending','paid','refunded')` | لا | — | — |
| `total_amount` | `decimal(14,2)` | لا | — | — |
| `held_until` | `datetime` | لا | — | — |
| `created_at` | `datetime` | لا | — | — |
| `company_id` | `bigint(20) unsigned` | لا | — | — |
| `trip_id` | `bigint(20) unsigned` | لا | — | — |
| `customer_id` | `bigint(20) unsigned` | نعم | — | — |
| `agent_id` | `bigint(20) unsigned` | نعم | — | — |
| `currency_code` | `char(3)` | لا | — | — |
| `currency_symbol` | `varchar(16)` | لا | — | — |
| `trip_number` | `varchar(64)` | لا | — | — |
| `departure_at` | `datetime` | لا | — | — |
| `company_name` | `varchar(180)` | لا | — | — |
| `customer_name` | `varchar(220)` | نعم | — | — |
| `customer_email` | `varchar(190)` | نعم | — | — |
| `customer_phone` | `varchar(32)` | نعم | — | — |
| `payment_channel` | `varchar(32)` | نعم | — | — |
| `payment_bank_id` | `bigint(20) unsigned` | نعم | — | — |
| `cancellation_reason` | `varchar(500)` | نعم | — | — |
| `review_submitted` | `bigint(21)` | نعم | — | — |

### `v_booking_passengers` — عرض

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `booking_passenger_id` | `bigint(20) unsigned` | لا | — | — |
| `booking_id` | `bigint(20) unsigned` | لا | — | — |
| `passenger_id` | `bigint(20) unsigned` | لا | — | — |
| `full_name_ar` | `varchar(220)` | لا | — | — |
| `gender` | `enum('male','female')` | نعم | — | — |
| `phone_country_code` | `varchar(10)` | لا | — | — |
| `phone` | `varchar(32)` | لا | — | — |
| `passport_number` | `varchar(64)` | لا | — | — |
| `birth_date` | `date` | لا | — | — |
| `birth_place` | `varchar(180)` | لا | — | — |
| `passport_issue_date` | `date` | لا | — | — |
| `passport_issue_place` | `varchar(180)` | لا | — | — |
| `seat_code` | `varchar(16)` | لا | — | — |
| `booking_seat_id` | `bigint(20) unsigned` | لا | — | — |
| `bus_seat_id` | `bigint(20) unsigned` | لا | — | — |

### `v_booking_segments` — عرض

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | — | — |
| `booking_id` | `bigint(20) unsigned` | لا | — | — |
| `route_segment_id` | `bigint(20) unsigned` | لا | — | — |
| `origin_name_ar` | `varchar(180)` | لا | — | — |
| `destination_name_ar` | `varchar(180)` | لا | — | — |
| `company_unit_amount` | `decimal(14,2)` | لا | — | — |
| `unit_amount` | `decimal(14,2)` | لا | — | — |
| `origin_city_id` | `bigint(20) unsigned` | نعم | — | — |
| `destination_city_id` | `bigint(20) unsigned` | نعم | — | — |
| `origin_station_address` | `varchar(400)` | نعم | — | — |
| `origin_station_latitude` | `decimal(10,7)` | نعم | — | — |
| `origin_station_longitude` | `decimal(10,7)` | نعم | — | — |
| `destination_station_address` | `varchar(400)` | نعم | — | — |
| `destination_station_latitude` | `decimal(10,7)` | نعم | — | — |
| `destination_station_longitude` | `decimal(10,7)` | نعم | — | — |

### `v_booking_tickets` — عرض

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | — | — |
| `booking_id` | `bigint(20) unsigned` | لا | — | — |
| `ticket_number` | `varchar(32)` | لا | — | — |
| `status` | `enum('active','used','cancelled','void')` | لا | — | — |
| `amount` | `decimal(14,2)` | لا | — | — |
| `issued_at` | `datetime` | لا | — | — |
| `seat_code` | `varchar(16)` | لا | — | — |

### `v_company_accounts` — عرض

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | — | — |
| `company_id` | `bigint(20) unsigned` | لا | — | — |
| `account_code` | `varchar(64)` | لا | — | — |
| `name_ar` | `varchar(180)` | لا | — | — |
| `account_type` | `enum('asset','liability','income','expense','equity')` | لا | — | — |
| `current_balance` | `decimal(14,2)` | لا | — | — |
| `is_active` | `tinyint(1)` | لا | — | — |
| `currency_id` | `bigint(20) unsigned` | لا | — | — |
| `currency_code` | `char(3)` | لا | — | — |
| `currency_name` | `varchar(120)` | لا | — | — |
| `currency_symbol` | `varchar(16)` | لا | — | — |

### `v_company_books_base` — عرض

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `company_id` | `bigint(20) unsigned` | لا | — | — |
| `base_debit` | `decimal(47,2)` | لا | — | — |
| `base_credit` | `decimal(47,2)` | لا | — | — |

### `v_company_expenses` — عرض

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | — | — |
| `company_id` | `bigint(20) unsigned` | لا | — | — |
| `amount` | `decimal(14,2)` | لا | — | — |
| `category_ar` | `varchar(160)` | لا | — | — |
| `description_ar` | `varchar(500)` | نعم | — | — |
| `expense_date` | `date` | لا | — | — |
| `created_at` | `datetime` | لا | — | — |
| `currency_code` | `char(3)` | لا | — | — |
| `currency_symbol` | `varchar(16)` | لا | — | — |
| `created_by` | `varchar(180)` | نعم | — | — |

### `v_company_finance_summary` — عرض

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `company_id` | `bigint(20) unsigned` | لا | — | — |
| `currency_id` | `bigint(20) unsigned` | لا | — | — |
| `account_count` | `bigint(21)` | لا | — | — |
| `total_balance` | `decimal(36,2)` | نعم | — | — |
| `total_assets` | `decimal(36,2)` | نعم | — | — |
| `total_liabilities` | `decimal(36,2)` | نعم | — | — |

### `v_company_transactions` — عرض

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | — | — |
| `transaction_type` | `varchar(64)` | لا | — | — |
| `debit_amount` | `decimal(14,2)` | لا | — | — |
| `credit_amount` | `decimal(14,2)` | لا | — | — |
| `reference_type` | `varchar(64)` | نعم | — | — |
| `reference_id` | `bigint(20) unsigned` | نعم | — | — |
| `note_ar` | `varchar(500)` | نعم | — | — |
| `created_at` | `datetime` | لا | — | — |
| `account_id` | `bigint(20) unsigned` | لا | — | — |
| `company_id` | `bigint(20) unsigned` | لا | — | — |
| `account_code` | `varchar(64)` | لا | — | — |
| `account_name` | `varchar(180)` | لا | — | — |
| `currency_code` | `char(3)` | لا | — | — |
| `currency_name` | `varchar(120)` | لا | — | — |
| `currency_symbol` | `varchar(16)` | لا | — | — |
| `booking_number` | `varchar(32)` | نعم | — | — |
| `booking_status` | `enum('pending','confirmed','cancelled','rejected','completed','expired','deleted')` | نعم | — | — |
| `created_by` | `varchar(180)` | نعم | — | — |

### `v_company_vouchers` — عرض

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `id` | `bigint(20) unsigned` | لا | — | — |
| `company_id` | `bigint(20) unsigned` | لا | — | — |
| `voucher_number` | `varchar(32)` | لا | — | — |
| `voucher_type` | `enum('receipt','payment')` | لا | — | — |
| `amount` | `decimal(14,2)` | لا | — | — |
| `party_type` | `enum('agent','customer','company','other')` | لا | — | — |
| `party_id` | `bigint(20) unsigned` | نعم | — | — |
| `party_name` | `varchar(180)` | نعم | — | — |
| `payment_method` | `enum('cash','bank_transfer','wallet','card','other')` | لا | — | — |
| `description_ar` | `varchar(500)` | نعم | — | — |
| `status` | `enum('draft','posted','cancelled')` | لا | — | — |
| `created_at` | `datetime` | لا | — | — |
| `posted_at` | `datetime` | نعم | — | — |
| `cancelled_at` | `datetime` | نعم | — | — |
| `currency_code` | `char(3)` | لا | — | — |
| `currency_symbol` | `varchar(16)` | لا | — | — |
| `account_name` | `varchar(180)` | نعم | — | — |
| `created_by` | `varchar(180)` | نعم | — | — |

### `v_trial_balance` — عرض

| العمود | النوع | NULL | المفتاح | خصائص |
|---|---|---|---|---|
| `company_id` | `bigint(20) unsigned` | لا | — | — |
| `currency_id` | `bigint(20) unsigned` | لا | — | — |
| `account_id` | `bigint(20) unsigned` | لا | — | — |
| `account_code` | `varchar(64)` | لا | — | — |
| `name_ar` | `varchar(180)` | لا | — | — |
| `account_type` | `enum('asset','liability','income','expense','equity')` | لا | — | — |
| `current_balance` | `decimal(14,2)` | لا | — | — |
| `total_debit` | `decimal(36,2)` | لا | — | — |
| `total_credit` | `decimal(36,2)` | لا | — | — |
| `net_movement` | `decimal(37,2)` | لا | — | — |

## الإجراءات والدوال المخزنة

- دالة `fn_account_ensure`.
- دالة `fn_company_exchange_rate`.
- دالة `fn_generate_reference`.
- دالة `fn_user_agent_id`.
- دالة `fn_user_can_view_internal_financials`.
- دالة `fn_user_company_id`.
- دالة `fn_user_customer_id`.
- دالة `fn_user_has_permission`.
- دالة `fn_user_is_super_admin`.
- إجراء `sp_account_post_entry`.
- إجراء `sp_account_record_booking_payment`.
- إجراء `sp_account_reverse_booking`.
- إجراء `sp_account_reverse_by_reference`.
- إجراء `sp_account_reverse_transaction`.
- إجراء `sp_agent_wallet_charge`.
- إجراء `sp_agent_wallet_settle`.
- إجراء `sp_api_token_touch`.
- إجراء `sp_audit_log`.
- إجراء `sp_booking_close`.
- إجراء `sp_booking_confirm`.
- إجراء `sp_booking_create`.
- إجراء `sp_booking_delete`.
- إجراء `sp_booking_expire_pending`.
- إجراء `sp_booking_issue_tickets`.
- إجراء `sp_booking_receive_payment`.
- إجراء `sp_booking_update_passengers`.
- إجراء `sp_company_finance_settings_update`.
- إجراء `sp_expense_create`.
- إجراء `sp_expense_reverse`.
- إجراء `sp_invoice_issue_for_payment`.
- إجراء `sp_legacy_settlement_apply`.
- إجراء `sp_notify_booking_managers`.
- إجراء `sp_notify_user`.
- إجراء `sp_otp_cleanup_payloads`.
- إجراء `sp_run_expire_pending_bookings`.
- إجراء `sp_voucher_cancel`.
- إجراء `sp_voucher_create`.

## المشغلات

| الاسم | الجدول | التوقيت | الحدث |
|---|---|---|---|
| `trg_agent_block_after_wallet_update` | `agent_wallets` | AFTER | UPDATE |
| `trg_bookings_before_update` | `bookings` | BEFORE | UPDATE |
| `trg_bookings_fx_snapshot` | `bookings` | BEFORE | INSERT |
| `trg_booking_passengers_before_insert` | `booking_passengers` | BEFORE | INSERT |
| `trg_expenses_fx_snapshot` | `expenses` | BEFORE | INSERT |
| `trg_passengers_before_update` | `passengers` | BEFORE | UPDATE |
| `trg_payments_after_update` | `payments` | AFTER | UPDATE |
| `trg_payments_fx_snapshot` | `payments` | BEFORE | INSERT |
| `trg_vouchers_fx_snapshot` | `vouchers` | BEFORE | INSERT |

## الأحداث

| الاسم | النوع | الحالة |
|---|---|---|
| `ev_expire_pending_bookings` | RECURRING | ENABLED |
| `ev_otp_cleanup_payloads` | RECURRING | ENABLED |
| `ev_trips_close_booking_window` | RECURRING | ENABLED |

## ملاحظة الترحيلات

تم اختبار 23 ملف ترحيل مرقّم بالترتيب المعجمي بعد استعادة نسخة أقدم. نتج عن هذا التسلسل العدد نفسه من الجداول والعروض والإجراءات والمشغلات والأحداث في الملف الرئيسي. ملف `_routines_dump.sql` تكميلي وغير مرقّم، وليس ضمن سلسلة الترحيلات المرقّمة.
