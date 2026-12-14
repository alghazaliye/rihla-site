-- ============================================================================
-- company_tenant_governance_migration.sql
-- Rihla Site — Multi-tenant company governance foundation
--
-- Adds:
--   1. companies.manager_user_id      : explicit link between a company and its manager user.
--   2. company_role_permissions       : company-scoped role permission overrides
--                                       (a company may customise which permissions a
--                                        functional role gets WITHOUT affecting other
--                                        companies; absence => inherit global role_permissions).
--
-- Idempotent: uses IF NOT EXISTS (supported by MariaDB 10.4).
-- Safe to run repeatedly. Does not drop or truncate anything.
-- ============================================================================

ALTER TABLE `companies`
    ADD COLUMN IF NOT EXISTS `manager_user_id` BIGINT UNSIGNED NULL AFTER `base_currency_id`;

ALTER TABLE `companies`
    ADD INDEX IF NOT EXISTS `idx_companies_manager` (`manager_user_id`);

CREATE TABLE IF NOT EXISTS `company_role_permissions` (
    `company_id` BIGINT UNSIGNED NOT NULL,
    `role_id` BIGINT UNSIGNED NOT NULL,
    `permission_id` BIGINT UNSIGNED NOT NULL,
    `granted_by` BIGINT UNSIGNED NULL,
    `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`company_id`, `role_id`, `permission_id`),
    KEY `idx_crp_role` (`role_id`),
    KEY `idx_crp_permission` (`permission_id`),
    CONSTRAINT `fk_crp_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
    CONSTRAINT `fk_crp_role` FOREIGN KEY (`role_id`) REFERENCES `roles` (`id`) ON DELETE CASCADE,
    CONSTRAINT `fk_crp_permission` FOREIGN KEY (`permission_id`) REFERENCES `permissions` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Give the company manager role the ability to self-manage its own company users,
-- roles and permissions. Effective scope is still enforced per-company in code.
INSERT IGNORE INTO `role_permissions` (`role_id`, `permission_id`)
SELECT r.id, p.id
FROM `roles` r CROSS JOIN `permissions` p
WHERE r.`code` = 'company_admin'
  AND p.`code` IN ('manage_users', 'manage_roles_permissions');
