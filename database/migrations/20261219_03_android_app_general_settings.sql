-- إعدادات عامة يحتاجها أي تطبيق موبايل — منصة رِحلة

ALTER TABLE android_app_settings
    ADD COLUMN support_email VARCHAR(190) NOT NULL DEFAULT '' AFTER intro_text,
    ADD COLUMN support_phone VARCHAR(40) NOT NULL DEFAULT '' AFTER support_email,
    ADD COLUMN privacy_url VARCHAR(255) NOT NULL DEFAULT '' AFTER support_phone,
    ADD COLUMN terms_url VARCHAR(255) NOT NULL DEFAULT '' AFTER privacy_url,
    ADD COLUMN play_store_url VARCHAR(255) NOT NULL DEFAULT '' AFTER terms_url,
    ADD COLUMN default_language VARCHAR(12) NOT NULL DEFAULT 'ar' AFTER play_store_url,
    ADD COLUMN allow_guest_browsing TINYINT(1) NOT NULL DEFAULT 1 AFTER default_language,
    ADD COLUMN push_notifications_enabled TINYINT(1) NOT NULL DEFAULT 1 AFTER allow_guest_browsing,
    ADD COLUMN show_support_contact TINYINT(1) NOT NULL DEFAULT 1 AFTER push_notifications_enabled;
