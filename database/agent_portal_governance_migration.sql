-- Rihla: tenant governance for agents portal (requests, fee policies, per-company cities/currencies).
-- Idempotent migration. Safe to run multiple times. No demo/credentials data.

SET NAMES utf8mb4;

-- ---------------------------------------------------------------------------
-- 1) Allow "system agents" (agents added by the platform admin without a company).
--    A NULL company_id means the agent can operate across all active companies.
-- ---------------------------------------------------------------------------
ALTER TABLE agents MODIFY COLUMN company_id BIGINT UNSIGNED NULL;

-- ---------------------------------------------------------------------------
-- 2) Booking requests: cancellation / modification / route change.
--    company_id is the *owning* company of the booking (the approval authority).
--    It is denormalized from the booking to enforce tenant isolation on queries.
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS booking_requests (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  request_number VARCHAR(32) NOT NULL UNIQUE,
  booking_id BIGINT UNSIGNED NOT NULL,
  trip_id BIGINT UNSIGNED NULL,
  company_id BIGINT UNSIGNED NULL,
  agent_id BIGINT UNSIGNED NULL,
  requested_by_user_id BIGINT UNSIGNED NOT NULL,
  request_type ENUM('cancel','modify','route_change') NOT NULL,
  status ENUM('new','under_review','approved','rejected','executed','cancelled') NOT NULL DEFAULT 'new',
  current_summary VARCHAR(600) NULL,
  requested_changes_json JSON NULL,
  reason VARCHAR(500) NULL,
  decision_reason VARCHAR(500) NULL,
  ticket_amount DECIMAL(14,2) NOT NULL DEFAULT 0,
  penalty_rate DECIMAL(6,3) NOT NULL DEFAULT 0,
  penalty_amount DECIMAL(14,2) NOT NULL DEFAULT 0,
  refund_amount DECIMAL(14,2) NOT NULL DEFAULT 0,
  currency_id BIGINT UNSIGNED NULL,
  fee_snapshot_json JSON NULL,
  refund_status ENUM('none','pending','refunded') NOT NULL DEFAULT 'none',
  handled_by_user_id BIGINT UNSIGNED NULL,
  handled_at DATETIME NULL,
  executed_at DATETIME NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_booking_requests_company (company_id, status, created_at),
  INDEX idx_booking_requests_agent (agent_id, created_at),
  INDEX idx_booking_requests_booking (booking_id),
  INDEX idx_booking_requests_type_status (request_type, status),
  CONSTRAINT fk_breq_booking FOREIGN KEY (booking_id) REFERENCES bookings(id) ON DELETE CASCADE,
  CONSTRAINT fk_breq_company FOREIGN KEY (company_id) REFERENCES companies(id) ON DELETE SET NULL,
  CONSTRAINT fk_breq_agent FOREIGN KEY (agent_id) REFERENCES agents(id) ON DELETE SET NULL,
  CONSTRAINT fk_breq_requester FOREIGN KEY (requested_by_user_id) REFERENCES users(id),
  CONSTRAINT fk_breq_handler FOREIGN KEY (handled_by_user_id) REFERENCES users(id) ON DELETE SET NULL,
  CONSTRAINT fk_breq_currency FOREIGN KEY (currency_id) REFERENCES currencies(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- 3) Append-only history for each request (never overwrite past actions).
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS booking_request_logs (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  request_id BIGINT UNSIGNED NOT NULL,
  action VARCHAR(64) NOT NULL,
  from_status VARCHAR(32) NULL,
  to_status VARCHAR(32) NULL,
  actor_user_id BIGINT UNSIGNED NULL,
  notes VARCHAR(500) NULL,
  meta_json JSON NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_booking_request_logs_request (request_id, created_at),
  CONSTRAINT fk_breqlog_request FOREIGN KEY (request_id) REFERENCES booking_requests(id) ON DELETE CASCADE,
  CONSTRAINT fk_breqlog_actor FOREIGN KEY (actor_user_id) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- 4) Platform-wide fee/penalty policy (single row, id = 1).
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS platform_fee_policy (
  id TINYINT UNSIGNED NOT NULL PRIMARY KEY,
  cancellation_fee_percent DECIMAL(6,3) NOT NULL DEFAULT 0,
  cancellation_fee_fixed DECIMAL(14,2) NOT NULL DEFAULT 0,
  modification_fee_amount DECIMAL(14,2) NOT NULL DEFAULT 0,
  route_change_fee_amount DECIMAL(14,2) NOT NULL DEFAULT 0,
  allow_cancel TINYINT(1) NOT NULL DEFAULT 1,
  allow_modify TINYINT(1) NOT NULL DEFAULT 1,
  allow_route_change TINYINT(1) NOT NULL DEFAULT 1,
  cancel_min_hours_before INT NOT NULL DEFAULT 0,
  modify_min_hours_before INT NOT NULL DEFAULT 0,
  terms_ar VARCHAR(1200) NULL,
  updated_by_user_id BIGINT UNSIGNED NULL,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT IGNORE INTO platform_fee_policy (id) VALUES (1);

-- ---------------------------------------------------------------------------
-- 5) Per-company fee/penalty policy. Independent from other companies.
--    When absent, the platform policy applies.
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS company_fee_policies (
  company_id BIGINT UNSIGNED NOT NULL PRIMARY KEY,
  cancellation_fee_percent DECIMAL(6,3) NOT NULL DEFAULT 0,
  cancellation_fee_fixed DECIMAL(14,2) NOT NULL DEFAULT 0,
  modification_fee_amount DECIMAL(14,2) NOT NULL DEFAULT 0,
  route_change_fee_amount DECIMAL(14,2) NOT NULL DEFAULT 0,
  allow_cancel TINYINT(1) NOT NULL DEFAULT 1,
  allow_modify TINYINT(1) NOT NULL DEFAULT 1,
  allow_route_change TINYINT(1) NOT NULL DEFAULT 1,
  cancel_min_hours_before INT NOT NULL DEFAULT 0,
  modify_min_hours_before INT NOT NULL DEFAULT 0,
  terms_ar VARCHAR(1200) NULL,
  updated_by_user_id BIGINT UNSIGNED NULL,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_cfp_company FOREIGN KEY (company_id) REFERENCES companies(id) ON DELETE CASCADE,
  CONSTRAINT fk_cfp_user FOREIGN KEY (updated_by_user_id) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- 6) Per-company city activation / freeze (public city data stays shared).
--    A company freezing a city does not affect other companies.
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS company_cities (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  company_id BIGINT UNSIGNED NOT NULL,
  city_id BIGINT UNSIGNED NOT NULL,
  status ENUM('active','frozen') NOT NULL DEFAULT 'active',
  updated_by_user_id BIGINT UNSIGNED NULL,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_company_city (company_id, city_id),
  CONSTRAINT fk_cc_company FOREIGN KEY (company_id) REFERENCES companies(id) ON DELETE CASCADE,
  CONSTRAINT fk_cc_city FOREIGN KEY (city_id) REFERENCES cities(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- 7) Per-company currency settings + independent exchange rate.
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS company_currencies (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  company_id BIGINT UNSIGNED NOT NULL,
  currency_id BIGINT UNSIGNED NOT NULL,
  is_active TINYINT(1) NOT NULL DEFAULT 1,
  is_default TINYINT(1) NOT NULL DEFAULT 0,
  exchange_rate DECIMAL(18,8) NULL,
  updated_by_user_id BIGINT UNSIGNED NULL,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_company_currency (company_id, currency_id),
  CONSTRAINT fk_ccur_company FOREIGN KEY (company_id) REFERENCES companies(id) ON DELETE CASCADE,
  CONSTRAINT fk_ccur_currency FOREIGN KEY (currency_id) REFERENCES currencies(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- 8) Exchange-rate change history per company (safe for prior financial rows).
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS company_exchange_rate_logs (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  company_id BIGINT UNSIGNED NOT NULL,
  currency_id BIGINT UNSIGNED NOT NULL,
  old_rate DECIMAL(18,8) NULL,
  new_rate DECIMAL(18,8) NULL,
  changed_by_user_id BIGINT UNSIGNED NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_cerl_company (company_id, currency_id, created_at),
  CONSTRAINT fk_cerl_company FOREIGN KEY (company_id) REFERENCES companies(id) ON DELETE CASCADE,
  CONSTRAINT fk_cerl_currency FOREIGN KEY (currency_id) REFERENCES currencies(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- 9) New permissions for the agent portal and request governance.
-- ---------------------------------------------------------------------------
INSERT INTO permissions (code, name_ar, module_code) VALUES
  ('search_trips', 'البحث عن الرحلات', 'agent_portal'),
  ('view_available_trips', 'مشاهدة الرحلات المتاحة', 'agent_portal'),
  ('view_own_bookings', 'مشاهدة حجوزات الوكيل', 'agent_portal'),
  ('view_own_tickets', 'مشاهدة تذاكر الوكيل', 'agent_portal'),
  ('print_tickets', 'طباعة التذاكر', 'agent_portal'),
  ('request_cancel', 'تقديم طلب إلغاء', 'agent_portal'),
  ('request_modify', 'تقديم طلب تعديل', 'agent_portal'),
  ('request_route_change', 'تقديم طلب تغيير مسار', 'agent_portal'),
  ('view_request_status', 'مشاهدة حالة الطلبات', 'agent_portal'),
  ('view_agent_reports', 'مشاهدة تقارير الوكيل', 'agent_portal'),
  ('view_company_agents', 'مشاهدة وكلاء الشركة', 'company'),
  ('manage_agent_requests', 'إدارة طلبات الوكلاء', 'company'),
  ('approve_agent_requests', 'قبول ورفض طلبات الوكلاء', 'company'),
  ('manage_fee_policies', 'إدارة سياسات الغرامات', 'company'),
  ('view_company_reports', 'مشاهدة تقارير الشركة', 'company'),
  ('manage_company_staff', 'إدارة موظفي الشركة', 'company'),
  ('manage_platform_requests', 'إدارة طلبات المنصة', 'platform'),
  ('manage_platform_policies', 'إدارة السياسات العامة', 'platform'),
  ('view_company_tickets', 'مشاهدة تذاكر الشركة', 'company')
ON DUPLICATE KEY UPDATE name_ar = VALUES(name_ar), module_code = VALUES(module_code);

-- Grant agent portal permissions to the agent role.
INSERT IGNORE INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r CROSS JOIN permissions p
WHERE r.code = 'agent' AND p.code IN (
  'search_trips','view_available_trips','view_own_bookings','view_own_tickets',
  'print_tickets','request_cancel','request_modify','request_route_change',
  'view_request_status','view_agent_reports','create_booking'
);

-- Grant company governance permissions to the company admin role.
INSERT IGNORE INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r CROSS JOIN permissions p
WHERE r.code = 'company_admin' AND p.code IN (
  'view_company_agents','manage_agent_requests','approve_agent_requests',
  'manage_fee_policies','view_company_reports','manage_company_staff','view_company_tickets'
);

-- Booking officer can manage/approve agent requests and view company tickets.
INSERT IGNORE INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r CROSS JOIN permissions p
WHERE r.code = 'booking_officer' AND p.code IN (
  'manage_agent_requests','approve_agent_requests','view_company_tickets','view_company_agents'
);

-- Grant platform governance permissions to the super admin role.
INSERT IGNORE INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r CROSS JOIN permissions p
WHERE r.code = 'super_admin' AND p.code IN (
  'manage_platform_requests','manage_platform_policies','view_company_reports','view_company_agents'
);
