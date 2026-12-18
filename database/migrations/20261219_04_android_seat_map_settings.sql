-- إعدادات عرض خريطة المقاعد داخل تطبيق Android فقط.
ALTER TABLE android_app_settings
    ADD COLUMN seat_map_style VARCHAR(24) NOT NULL DEFAULT 'compact' AFTER show_support_contact,
    ADD COLUMN seat_map_orientation VARCHAR(16) NOT NULL DEFAULT 'portrait' AFTER seat_map_style,
    ADD COLUMN seat_map_show_legend TINYINT(1) NOT NULL DEFAULT 1 AFTER seat_map_orientation,
    ADD COLUMN seat_map_show_prices TINYINT(1) NOT NULL DEFAULT 1 AFTER seat_map_show_legend,
    ADD COLUMN seat_map_show_gender TINYINT(1) NOT NULL DEFAULT 1 AFTER seat_map_show_prices,
    ADD COLUMN seat_map_show_vehicle_shell TINYINT(1) NOT NULL DEFAULT 0 AFTER seat_map_show_gender,
    ADD COLUMN seat_map_max_columns TINYINT UNSIGNED NOT NULL DEFAULT 4 AFTER seat_map_show_vehicle_shell;
