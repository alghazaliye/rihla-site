-- Rihla: per-company governance for cities & currencies (permissions).
-- Idempotent migration. Safe to run multiple times. No demo/credentials data.
--
-- This migration only adds the *permissions* needed for the per-company city/currency
-- screens. The underlying tables (company_cities, company_currencies,
-- company_exchange_rate_logs) are created by agent_portal_governance_migration.sql.

SET NAMES utf8mb4;

INSERT INTO permissions (code, name_ar, module_code) VALUES
  ('manage_company_cities', 'إدارة مدن الشركة', 'company'),
  ('manage_company_currencies', 'إدارة عملات الشركة', 'company')
ON DUPLICATE KEY UPDATE name_ar = VALUES(name_ar), module_code = VALUES(module_code);

-- Company admins manage their own company's city/currency settings.
INSERT IGNORE INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r CROSS JOIN permissions p
WHERE r.code = 'company_admin'
  AND p.code IN ('manage_company_cities', 'manage_company_currencies');

-- Super admin keeps platform-wide visibility/control over every company's settings.
INSERT IGNORE INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r CROSS JOIN permissions p
WHERE r.code = 'super_admin'
  AND p.code IN ('manage_company_cities', 'manage_company_currencies');
