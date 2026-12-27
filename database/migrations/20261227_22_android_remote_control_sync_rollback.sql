-- ============================================================================
-- Rollback : 20261227_22_android_remote_control_sync_rollback.sql
-- Purpose  : Safely revert ONLY the additive schema changes introduced by
--            20261227_22_android_remote_control_sync.sql.
-- Warning  : Back up android_app_releases before executing if release history
--            was recorded after migration.
-- ============================================================================

DROP TABLE IF EXISTS android_app_releases;

ALTER TABLE android_app_versions
    DROP COLUMN IF EXISTS is_disabled,
    DROP COLUMN IF EXISTS published_at,
    DROP COLUMN IF EXISTS release_notes,
    DROP COLUMN IF EXISTS apk_signer_sha256,
    DROP COLUMN IF EXISTS apk_sha256,
    DROP COLUMN IF EXISTS min_build_number,
    DROP COLUMN IF EXISTS latest_build_number;

ALTER TABLE android_app_settings
    DROP COLUMN IF EXISTS last_config_updated_at,
    DROP COLUMN IF EXISTS last_client_sync_at,
    DROP COLUMN IF EXISTS last_connection_test_message,
    DROP COLUMN IF EXISTS last_connection_test_http_code,
    DROP COLUMN IF EXISTS last_connection_test_latency_ms,
    DROP COLUMN IF EXISTS price_show_taxes,
    DROP COLUMN IF EXISTS price_show_discounts,
    DROP COLUMN IF EXISTS price_show_fees,
    DROP COLUMN IF EXISTS force_direction,
    DROP COLUMN IF EXISTS font_family,
    DROP COLUMN IF EXISTS dark_mode_policy,
    DROP COLUMN IF EXISTS app_description,
    DROP COLUMN IF EXISTS sync_interval_minutes,
    DROP COLUMN IF EXISTS retry_max_attempts,
    DROP COLUMN IF EXISTS api_url_fallback,
    DROP COLUMN IF EXISTS active_env,
    DROP COLUMN IF EXISTS config_revision;
