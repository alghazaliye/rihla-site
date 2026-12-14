-- Rihla: company finance vouchers (receipt/payment bonds) + company finance/audit permissions.
-- Idempotent migration. Safe to run multiple times. No demo/credentials data.

SET NAMES utf8mb4;

-- ---------------------------------------------------------------------------
-- 1) Vouchers (سندات القبض والصرف) — cash/bank receipts and payments recorded
--    per company. Mirrored into account_transactions via the service layer.
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS vouchers (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  company_id BIGINT UNSIGNED NOT NULL,
  currency_id BIGINT UNSIGNED NOT NULL,
  account_id BIGINT UNSIGNED NULL,
  voucher_number VARCHAR(32) NOT NULL,
  voucher_type ENUM('receipt','payment') NOT NULL,
  amount DECIMAL(14,2) NOT NULL DEFAULT 0,
  party_type ENUM('agent','customer','company','other') NOT NULL DEFAULT 'other',
  party_id BIGINT UNSIGNED NULL,
  party_name VARCHAR(180) NULL,
  payment_method ENUM('cash','bank_transfer','wallet','card','other') NOT NULL DEFAULT 'cash',
  bank_id BIGINT UNSIGNED NULL,
  booking_id BIGINT UNSIGNED NULL,
  description_ar VARCHAR(500) NULL,
  status ENUM('draft','posted','cancelled') NOT NULL DEFAULT 'posted',
  created_by_user_id BIGINT UNSIGNED NULL,
  posted_at DATETIME NULL,
  cancelled_at DATETIME NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_vouchers_company_number (company_id, voucher_number),
  INDEX idx_vouchers_company_date (company_id, created_at),
  INDEX idx_vouchers_type_status (voucher_type, status),
  INDEX idx_vouchers_party (party_type, party_id),
  CONSTRAINT fk_vouchers_company FOREIGN KEY (company_id) REFERENCES companies(id) ON DELETE CASCADE,
  CONSTRAINT fk_vouchers_currency FOREIGN KEY (currency_id) REFERENCES currencies(id),
  CONSTRAINT fk_vouchers_account FOREIGN KEY (account_id) REFERENCES accounts(id) ON DELETE SET NULL,
  CONSTRAINT fk_vouchers_bank FOREIGN KEY (bank_id) REFERENCES banks(id) ON DELETE SET NULL,
  CONSTRAINT fk_vouchers_booking FOREIGN KEY (booking_id) REFERENCES bookings(id) ON DELETE SET NULL,
  CONSTRAINT fk_vouchers_user FOREIGN KEY (created_by_user_id) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------------
-- 2) New permissions for company finance and audit screens.
-- ---------------------------------------------------------------------------
INSERT INTO permissions (code, name_ar, module_code) VALUES
  ('manage_company_finance', 'إدارة مالية الشركة', 'company'),
  ('view_company_finance', 'مشاهدة مالية الشركة', 'company'),
  ('view_company_audit', 'مشاهدة سجل تدقيق الشركة', 'company')
ON DUPLICATE KEY UPDATE name_ar = VALUES(name_ar), module_code = VALUES(module_code);

-- Grant company finance/audit permissions to the company admin role.
INSERT IGNORE INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r CROSS JOIN permissions p
WHERE r.code = 'company_admin' AND p.code IN (
  'manage_company_finance','view_company_finance','view_company_audit'
);

-- Accountant manages finance, and views finance + audit.
INSERT IGNORE INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r CROSS JOIN permissions p
WHERE r.code = 'accountant' AND p.code IN (
  'manage_company_finance','view_company_finance','view_company_audit'
);

-- Grant finance/audit permissions to the platform admin role.
INSERT IGNORE INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r CROSS JOIN permissions p
WHERE r.code = 'super_admin' AND p.code IN (
  'manage_company_finance','view_company_finance','view_company_audit'
);
