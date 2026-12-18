-- قالب خريطة المقاعد وإعدادات ترقيم المقاعد داخل تطبيق Android فقط.
ALTER TABLE android_app_settings
    ADD COLUMN seat_map_template VARCHAR(24) NOT NULL DEFAULT 'web_like' AFTER seat_map_style,
    ADD COLUMN seat_numbering_visible TINYINT(1) NOT NULL DEFAULT 1 AFTER seat_map_max_columns,
    ADD COLUMN seat_numbering_format VARCHAR(12) NOT NULL DEFAULT 'arabic' AFTER seat_numbering_visible,
    ADD COLUMN seat_numbering_prefix VARCHAR(12) NOT NULL DEFAULT '' AFTER seat_numbering_format,
    ADD COLUMN seat_numbering_start SMALLINT UNSIGNED NOT NULL DEFAULT 1 AFTER seat_numbering_prefix,
    ADD COLUMN seat_numbering_order VARCHAR(20) NOT NULL DEFAULT 'row_major' AFTER seat_numbering_start,
    ADD COLUMN seat_numbering_show_row_label TINYINT(1) NOT NULL DEFAULT 0 AFTER seat_numbering_order;
