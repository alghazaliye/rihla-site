-- ============================================================================
-- Rollback: 20261228_24_android_image_management_rollback.sql
-- Purpose : Safely revert ONLY columns/index added by
--           20261228_24_android_image_management.sql without touching existing
--           rows or core tables (bookings, payments, companies, settings).
-- Safety  : Check backups before executing on any environment containing live
--           scheduled splash/campaign metadata.
-- ============================================================================

DROP INDEX IF EXISTS idx_ahe_category_schedule ON android_app_home_elements;

ALTER TABLE android_app_home_elements
    DROP COLUMN IF EXISTS category,
    DROP COLUMN IF EXISTS placement,
    DROP COLUMN IF EXISTS internal_note,
    DROP COLUMN IF EXISTS cta_text_ar,
    DROP COLUMN IF EXISTS cta_text_en,
    DROP COLUMN IF EXISTS starts_at,
    DROP COLUMN IF EXISTS ends_at,
    DROP COLUMN IF EXISTS duration_ms,
    DROP COLUMN IF EXISTS scale_mode,
    DROP COLUMN IF EXISTS focal_point,
    DROP COLUMN IF EXISTS show_logo,
    DROP COLUMN IF EXISTS show_text,
    DROP COLUMN IF EXISTS show_loader,
    DROP COLUMN IF EXISTS text_color,
    DROP COLUMN IF EXISTS overlay_opacity,
    DROP COLUMN IF EXISTS transition_type;

ALTER TABLE android_app_settings
    DROP COLUMN IF EXISTS splash_display_policy,
    DROP COLUMN IF EXISTS splash_max_total_ms,
    DROP COLUMN IF EXISTS splash_allow_skip,
    DROP COLUMN IF EXISTS splash_bg_color,
    DROP COLUMN IF EXISTS splash_scale_mode,
    DROP COLUMN IF EXISTS splash_focal_point,
    DROP COLUMN IF EXISTS splash_show_logo,
    DROP COLUMN IF EXISTS splash_show_text,
    DROP COLUMN IF EXISTS splash_show_loader,
    DROP COLUMN IF EXISTS splash_transition_type;

UPDATE android_app_settings
SET config_revision = config_revision + 1,
    last_config_updated_at = NOW()
WHERE id = 1;
