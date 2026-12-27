-- =============================================================================
-- المرحلة 11 — نظام سياسات الغرامات المالية (الشرائح الزمنية + عدم الحضور + الاسترداد
--                + تعديل الغرامة المعتمدة + سجل الغرامات)
-- التاريخ: 2026-12-20
-- الطبيعة: إضافي بحت (Additive) وآمن وقابل لإعادة التنفيذ (Idempotent).
--   لا يُحذف أي جدول/عمود/بيانات، ولا تُعدّل أي قيمة قائمة.
-- ملاحظة: MariaDB 10.4 يدعم ALTER TABLE ... ADD COLUMN IF NOT EXISTS.
-- =============================================================================

SET NAMES utf8mb4;
SET @db := DATABASE();

-- -----------------------------------------------------------------------------
-- 1) توسيع جدولي السياسة (العامة + الشركات): الحقول العامة + الإلغاء + التعديل
--    + تغيير المسار + عدم الحضور + الاسترداد. القيم الافتراضية تحافظ على السلوك
--    الحالي تمامًا (بدون أي غرامة جديدة تُفرض تلقائيًا على بيانات قديمة).
-- -----------------------------------------------------------------------------
ALTER TABLE platform_fee_policy
    ADD COLUMN IF NOT EXISTS policy_name             VARCHAR(191)          NULL AFTER id,
    ADD COLUMN IF NOT EXISTS policy_description      VARCHAR(1000)         NULL,
    ADD COLUMN IF NOT EXISTS is_active               TINYINT(1)   NOT NULL DEFAULT 1,
    ADD COLUMN IF NOT EXISTS effective_from          DATETIME              NULL,
    ADD COLUMN IF NOT EXISTS effective_to            DATETIME              NULL,
    ADD COLUMN IF NOT EXISTS currency_id             BIGINT UNSIGNED       NULL,
    ADD COLUMN IF NOT EXISTS min_penalty             DECIMAL(14,2) NOT NULL DEFAULT 0.00,
    ADD COLUMN IF NOT EXISTS max_penalty             DECIMAL(14,2)         NULL,
    ADD COLUMN IF NOT EXISTS requires_approval       TINYINT(1)   NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS notes_ar                VARCHAR(1000)         NULL,
    ADD COLUMN IF NOT EXISTS free_period_hours       INT          NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS free_period_unit        ENUM('hours','days') NOT NULL DEFAULT 'hours',
    ADD COLUMN IF NOT EXISTS cancel_calc_method      ENUM('percent','fixed','both') NOT NULL DEFAULT 'both',
    ADD COLUMN IF NOT EXISTS allow_modify_count      INT          NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS modify_last_hours_before INT         NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS route_change_last_hours_before INT   NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS no_show_enabled         TINYINT(1)   NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS no_show_fee_percent     DECIMAL(6,3) NOT NULL DEFAULT 0.000,
    ADD COLUMN IF NOT EXISTS no_show_fee_fixed       DECIMAL(14,2) NOT NULL DEFAULT 0.00,
    ADD COLUMN IF NOT EXISTS no_show_non_refundable_percent DECIMAL(6,3) NOT NULL DEFAULT 0.000,
    ADD COLUMN IF NOT EXISTS no_show_requires_approval TINYINT(1) NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS refund_enabled          TINYINT(1)   NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS refund_period_hours     INT          NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS refund_fee_percent      DECIMAL(6,3) NOT NULL DEFAULT 0.000,
    ADD COLUMN IF NOT EXISTS refund_fee_fixed        DECIMAL(14,2) NOT NULL DEFAULT 0.00,
    ADD COLUMN IF NOT EXISTS refund_min_fee          DECIMAL(14,2) NOT NULL DEFAULT 0.00,
    ADD COLUMN IF NOT EXISTS refund_max_fee          DECIMAL(14,2)         NULL,
    ADD COLUMN IF NOT EXISTS refund_requires_approval TINYINT(1)  NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS refund_method           VARCHAR(191)          NULL,
    ADD COLUMN IF NOT EXISTS refund_processing_days  INT          NOT NULL DEFAULT 0;

ALTER TABLE company_fee_policies
    ADD COLUMN IF NOT EXISTS policy_name             VARCHAR(191)          NULL,
    ADD COLUMN IF NOT EXISTS policy_description      VARCHAR(1000)         NULL,
    ADD COLUMN IF NOT EXISTS is_active               TINYINT(1)   NOT NULL DEFAULT 1,
    ADD COLUMN IF NOT EXISTS effective_from          DATETIME              NULL,
    ADD COLUMN IF NOT EXISTS effective_to            DATETIME              NULL,
    ADD COLUMN IF NOT EXISTS currency_id             BIGINT UNSIGNED       NULL,
    ADD COLUMN IF NOT EXISTS min_penalty             DECIMAL(14,2) NOT NULL DEFAULT 0.00,
    ADD COLUMN IF NOT EXISTS max_penalty             DECIMAL(14,2)         NULL,
    ADD COLUMN IF NOT EXISTS requires_approval       TINYINT(1)   NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS notes_ar                VARCHAR(1000)         NULL,
    ADD COLUMN IF NOT EXISTS free_period_hours       INT          NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS free_period_unit        ENUM('hours','days') NOT NULL DEFAULT 'hours',
    ADD COLUMN IF NOT EXISTS cancel_calc_method      ENUM('percent','fixed','both') NOT NULL DEFAULT 'both',
    ADD COLUMN IF NOT EXISTS allow_modify_count      INT          NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS modify_last_hours_before INT         NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS route_change_last_hours_before INT   NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS no_show_enabled         TINYINT(1)   NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS no_show_fee_percent     DECIMAL(6,3) NOT NULL DEFAULT 0.000,
    ADD COLUMN IF NOT EXISTS no_show_fee_fixed       DECIMAL(14,2) NOT NULL DEFAULT 0.00,
    ADD COLUMN IF NOT EXISTS no_show_non_refundable_percent DECIMAL(6,3) NOT NULL DEFAULT 0.000,
    ADD COLUMN IF NOT EXISTS no_show_requires_approval TINYINT(1) NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS refund_enabled          TINYINT(1)   NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS refund_period_hours     INT          NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS refund_fee_percent      DECIMAL(6,3) NOT NULL DEFAULT 0.000,
    ADD COLUMN IF NOT EXISTS refund_fee_fixed        DECIMAL(14,2) NOT NULL DEFAULT 0.00,
    ADD COLUMN IF NOT EXISTS refund_min_fee          DECIMAL(14,2) NOT NULL DEFAULT 0.00,
    ADD COLUMN IF NOT EXISTS refund_max_fee          DECIMAL(14,2)         NULL,
    ADD COLUMN IF NOT EXISTS refund_requires_approval TINYINT(1)  NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS refund_method           VARCHAR(191)          NULL,
    ADD COLUMN IF NOT EXISTS refund_processing_days  INT          NOT NULL DEFAULT 0;

-- -----------------------------------------------------------------------------
-- 2) جدول الشرائح الزمنية للغرامات (كما في البرومبت: أكثر من شريحة لكل نوع عملية)
--    hours_from شامل (>=) و hours_to غير شامل (<)؛ NULL = بلا حد.
--    يُمنع التداخل/الفجوات في طبقة الخدمة (BookingRequestService) قبل الحفظ.
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS fee_policy_tiers (
    id            BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    scope         ENUM('platform','company') NOT NULL DEFAULT 'platform',
    company_id    BIGINT UNSIGNED NULL,
    request_type  ENUM('cancel','modify','route_change','time_change','reschedule','no_show','refund') NOT NULL,
    position      INT NOT NULL DEFAULT 0,
    hours_from    DECIMAL(8,2) NULL COMMENT 'الحد الأدنى للساعات المتبقية (شامل)',
    hours_to      DECIMAL(8,2) NULL COMMENT 'الحد الأعلى للساعات المتبقية (غير شامل)، NULL = بلا نهاية',
    calc_method   ENUM('percent','fixed','free') NOT NULL DEFAULT 'percent',
    fee_percent   DECIMAL(6,3) NOT NULL DEFAULT 0.000,
    fee_fixed     DECIMAL(14,2) NOT NULL DEFAULT 0.00,
    is_free       TINYINT(1) NOT NULL DEFAULT 0,
    is_active     TINYINT(1) NOT NULL DEFAULT 1,
    notes_ar      VARCHAR(500) NULL,
    created_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_fee_tiers_lookup (scope, company_id, request_type, is_active, position)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- إضافة المفتاح الأجنبي على company_id مرة واحدة فقط (يسمح بـ NULL لنطاق المنصة).
SET @fk_exists := (SELECT COUNT(*) FROM information_schema.TABLE_CONSTRAINTS
    WHERE CONSTRAINT_SCHEMA = @db AND TABLE_NAME = 'fee_policy_tiers' AND CONSTRAINT_NAME = 'fk_fee_tier_company');
SET @sql := IF(@fk_exists = 0,
    'ALTER TABLE fee_policy_tiers ADD CONSTRAINT fk_fee_tier_company FOREIGN KEY (company_id) REFERENCES companies(id) ON DELETE CASCADE',
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- -----------------------------------------------------------------------------
-- 3) توسيع booking_requests: الفصل بين الغرامة المحسوبة والمعتمدة + سبب التعديل
--    + الشريحة المطبقة + الوقت المتبقي + العمولة المستحقة + علم عدم الحضور.
-- -----------------------------------------------------------------------------
ALTER TABLE booking_requests
    ADD COLUMN IF NOT EXISTS computed_penalty_amount   DECIMAL(14,2) NOT NULL DEFAULT 0.00 AFTER penalty_amount,
    ADD COLUMN IF NOT EXISTS approved_penalty_amount   DECIMAL(14,2) NULL AFTER computed_penalty_amount,
    ADD COLUMN IF NOT EXISTS penalty_adjustment_reason VARCHAR(500)  NULL AFTER approved_penalty_amount,
    ADD COLUMN IF NOT EXISTS penalty_adjusted_by_user_id BIGINT UNSIGNED NULL,
    ADD COLUMN IF NOT EXISTS penalty_adjusted_at       DATETIME      NULL,
    ADD COLUMN IF NOT EXISTS applied_tier_id           BIGINT UNSIGNED NULL,
    ADD COLUMN IF NOT EXISTS applied_tier_label        VARCHAR(191)  NULL,
    ADD COLUMN IF NOT EXISTS remaining_hours           DECIMAL(8,2)  NULL,
    ADD COLUMN IF NOT EXISTS commission_due_amount     DECIMAL(14,2) NOT NULL DEFAULT 0.00,
    ADD COLUMN IF NOT EXISTS no_show                   TINYINT(1)    NOT NULL DEFAULT 0;

-- تعبئة رجعية آمنة: الطلبات القديمة التي لها غرامة تُعتبر غرامة محسوبة = المعتمدة الحالية.
UPDATE booking_requests
   SET computed_penalty_amount = penalty_amount
 WHERE computed_penalty_amount = 0 AND penalty_amount > 0;

-- -----------------------------------------------------------------------------
-- 4) الصلاحيات: تعديل الغرامة المعتمدة + عرض سجل الغرامات.
--    (إدارة السياسات تستخدم الصلاحيات القائمة manage_fee_policies/manage_platform_policies)
-- -----------------------------------------------------------------------------
INSERT INTO permissions (code, name_ar, module_code) VALUES
    ('adjust_approved_penalty', 'تعديل الغرامة المعتمدة لطلب', 'fee_policies'),
    ('view_penalties_log', 'عرض سجل الغرامات والعمليات المالية', 'fee_policies')
ON DUPLICATE KEY UPDATE name_ar = VALUES(name_ar), module_code = VALUES(module_code);

-- منح الصلاحيتين لأدوار الإدارة التشغيلية (company_admin / booking_officer / accountant).
INSERT IGNORE INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r CROSS JOIN permissions p
 WHERE r.code IN ('company_admin','booking_officer','accountant')
   AND p.code IN ('adjust_approved_penalty','view_penalties_log');

-- ملاحظة: super_admin يتجاوز فحص الصلاحيات في الكود (TenantScope::isSuperAdmin).

-- -----------------------------------------------------------------------------
-- 5) توسيع أنواع الطلبات لتشمل «الاسترداد» و«عدم الحضور» (إضافة قيم فقط، بلا حذف).
--    يُنفَّذ مرة واحدة عند الحاجة فقط (idempotent).
-- -----------------------------------------------------------------------------
SET @rt := (SELECT COLUMN_TYPE FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = @db AND TABLE_NAME = 'booking_requests' AND COLUMN_NAME = 'request_type');
SET @sql := IF(@rt NOT LIKE '%refund%' OR @rt NOT LIKE '%no_show%',
    "ALTER TABLE booking_requests MODIFY COLUMN request_type ENUM('cancel','modify','route_change','time_change','reschedule','refund','no_show') NOT NULL",
    'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- صلاحية تقديم طلب استرداد للوكيل.
INSERT INTO permissions (code, name_ar, module_code) VALUES
    ('request_refund', 'تقديم طلب استرداد مالي', 'agent_portal')
ON DUPLICATE KEY UPDATE name_ar = VALUES(name_ar), module_code = VALUES(module_code);
INSERT IGNORE INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r CROSS JOIN permissions p
 WHERE r.code = 'agent' AND p.code = 'request_refund';

SELECT 'MIG11_OK' AS result;
