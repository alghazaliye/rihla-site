-- ============================================================================
-- Migration: 20261228_24_android_image_management.sql
-- Purpose  : Extend existing android_app_home_elements & android_app_settings
--            to support centralized Android/Flutter image management (Splash,
--            Hero Banner, Home Ads, Offers/Campaigns, Additional images) with
--            scheduling, display settings, focal point, duration, overlay &
--            splash display policy — WITHOUT duplicating tables or media libs.
-- Safety   : Strictly additive & idempotent (MariaDB 10.4+). Does NOT drop or
--            modify existing element_type values, bookings, payments, or
--            companies data. Compatible with pre-existing API clients.
-- Rollback : See 20261228_24_android_image_management_rollback.sql
-- ============================================================================

-- 1) Extend existing android_app_home_elements with media category, placement,
--    scheduling, CTA label, display settings & overlay controls.
ALTER TABLE android_app_home_elements
    ADD COLUMN IF NOT EXISTS category VARCHAR(32) NOT NULL DEFAULT 'hero_banner',
    ADD COLUMN IF NOT EXISTS placement VARCHAR(48) NOT NULL DEFAULT 'home_hero',
    ADD COLUMN IF NOT EXISTS internal_note VARCHAR(300) NOT NULL DEFAULT '',
    ADD COLUMN IF NOT EXISTS cta_text_ar VARCHAR(80) NOT NULL DEFAULT '',
    ADD COLUMN IF NOT EXISTS cta_text_en VARCHAR(80) NOT NULL DEFAULT '',
    ADD COLUMN IF NOT EXISTS starts_at DATETIME NULL DEFAULT NULL,
    ADD COLUMN IF NOT EXISTS ends_at DATETIME NULL DEFAULT NULL,
    ADD COLUMN IF NOT EXISTS duration_ms INT UNSIGNED NOT NULL DEFAULT 3500,
    ADD COLUMN IF NOT EXISTS scale_mode VARCHAR(24) NOT NULL DEFAULT 'cover',
    ADD COLUMN IF NOT EXISTS focal_point VARCHAR(24) NOT NULL DEFAULT 'center',
    ADD COLUMN IF NOT EXISTS show_logo TINYINT(1) NOT NULL DEFAULT 1,
    ADD COLUMN IF NOT EXISTS show_text TINYINT(1) NOT NULL DEFAULT 1,
    ADD COLUMN IF NOT EXISTS show_loader TINYINT(1) NOT NULL DEFAULT 1,
    ADD COLUMN IF NOT EXISTS text_color VARCHAR(20) NOT NULL DEFAULT '#FFFFFF',
    ADD COLUMN IF NOT EXISTS overlay_opacity TINYINT UNSIGNED NOT NULL DEFAULT 30,
    ADD COLUMN IF NOT EXISTS transition_type VARCHAR(24) NOT NULL DEFAULT 'fade';

-- Index for fast public active+scheduled lookup by category & display order
CREATE INDEX IF NOT EXISTS idx_ahe_category_schedule
    ON android_app_home_elements (category, is_visible, sort_order, starts_at, ends_at);

-- Backfill existing legacy rows safely without overwriting admin edits
UPDATE android_app_home_elements
SET category = 'extra',
    placement = 'general'
WHERE element_type IN ('text', 'quick_link')
  AND category = 'hero_banner'
  AND placement = 'home_hero';

-- 2) Extend existing android_app_settings with centralized Splash screen policy
ALTER TABLE android_app_settings
    ADD COLUMN IF NOT EXISTS splash_display_policy VARCHAR(32) NOT NULL DEFAULT 'every_launch',
    ADD COLUMN IF NOT EXISTS splash_max_total_ms INT UNSIGNED NOT NULL DEFAULT 8000,
    ADD COLUMN IF NOT EXISTS splash_allow_skip TINYINT(1) NOT NULL DEFAULT 1,
    ADD COLUMN IF NOT EXISTS splash_bg_color VARCHAR(20) NOT NULL DEFAULT '#0B2D5D',
    ADD COLUMN IF NOT EXISTS splash_scale_mode VARCHAR(24) NOT NULL DEFAULT 'cover',
    ADD COLUMN IF NOT EXISTS splash_focal_point VARCHAR(24) NOT NULL DEFAULT 'center',
    ADD COLUMN IF NOT EXISTS splash_show_logo TINYINT(1) NOT NULL DEFAULT 1,
    ADD COLUMN IF NOT EXISTS splash_show_text TINYINT(1) NOT NULL DEFAULT 1,
    ADD COLUMN IF NOT EXISTS splash_show_loader TINYINT(1) NOT NULL DEFAULT 1,
    ADD COLUMN IF NOT EXISTS splash_transition_type VARCHAR(24) NOT NULL DEFAULT 'fade';

-- 3) Bump config_revision so clients sync the updated schema metadata cleanly
UPDATE android_app_settings
SET config_revision = config_revision + 1,
    last_config_updated_at = NOW()
WHERE id = 1;
