-- Rihla: agent trip requests — add reschedule support, price-difference columns,
-- and wallet settlement for refunds on cancellation/modification/reschedule.
-- Idempotent migration. Safe to run multiple times. No demo data.

SET NAMES utf8mb4;

-- ---------------------------------------------------------------------------
-- 1) Allow the new request type "reschedule" (تأجيل الرحلة) alongside the
--    existing cancel / modify / route_change types.
-- ---------------------------------------------------------------------------
ALTER TABLE booking_requests
  MODIFY COLUMN request_type ENUM('cancel','modify','route_change','reschedule') NOT NULL;

-- ---------------------------------------------------------------------------
-- 2) Alternative trip / segment and the resulting price difference.
--    price_difference = new_total - old_total (positive = amount due).
--    extra_amount / refundable_amount are the split of the difference.
-- ---------------------------------------------------------------------------
ALTER TABLE booking_requests
  ADD COLUMN IF NOT EXISTS new_trip_id BIGINT UNSIGNED NULL AFTER trip_id,
  ADD COLUMN IF NOT EXISTS new_segment_id BIGINT UNSIGNED NULL AFTER new_trip_id,
  ADD COLUMN IF NOT EXISTS price_difference DECIMAL(14,2) NOT NULL DEFAULT 0 AFTER refund_amount,
  ADD COLUMN IF NOT EXISTS extra_amount DECIMAL(14,2) NOT NULL DEFAULT 0 AFTER price_difference,
  ADD COLUMN IF NOT EXISTS refundable_amount DECIMAL(14,2) NOT NULL DEFAULT 0 AFTER extra_amount;

-- ---------------------------------------------------------------------------
-- 3) Reschedule settings on the platform and per-company fee policies.
-- ---------------------------------------------------------------------------
ALTER TABLE platform_fee_policy
  ADD COLUMN IF NOT EXISTS allow_reschedule TINYINT(1) NOT NULL DEFAULT 1,
  ADD COLUMN IF NOT EXISTS reschedule_fee_amount DECIMAL(14,2) NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS reschedule_min_hours_before INT NOT NULL DEFAULT 0;

ALTER TABLE company_fee_policies
  ADD COLUMN IF NOT EXISTS allow_reschedule TINYINT(1) NOT NULL DEFAULT 1,
  ADD COLUMN IF NOT EXISTS reschedule_fee_amount DECIMAL(14,2) NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS reschedule_min_hours_before INT NOT NULL DEFAULT 0;

-- ---------------------------------------------------------------------------
-- 4) Permission for requesting a trip reschedule + grant it to the agent role.
-- ---------------------------------------------------------------------------
INSERT INTO permissions (code, name_ar, module_code) VALUES
  ('request_reschedule', 'تقديم طلب تأجيل رحلة', 'agent_portal')
ON DUPLICATE KEY UPDATE name_ar = VALUES(name_ar), module_code = VALUES(module_code);

INSERT IGNORE INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r CROSS JOIN permissions p
WHERE r.code = 'agent' AND p.code = 'request_reschedule';
