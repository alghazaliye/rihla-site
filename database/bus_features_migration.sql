-- Rihla: optional bus amenities shown on public trip cards.
ALTER TABLE buses ADD COLUMN IF NOT EXISTS is_air_conditioned TINYINT(1) NOT NULL DEFAULT 0 AFTER bus_type;
ALTER TABLE buses ADD COLUMN IF NOT EXISTS has_usb_charging TINYINT(1) NOT NULL DEFAULT 0 AFTER is_air_conditioned;
ALTER TABLE buses ADD COLUMN IF NOT EXISTS has_wifi TINYINT(1) NOT NULL DEFAULT 0 AFTER has_usb_charging;
ALTER TABLE buses ADD COLUMN IF NOT EXISTS has_toilet TINYINT(1) NOT NULL DEFAULT 0 AFTER has_wifi;
ALTER TABLE buses ADD COLUMN IF NOT EXISTS has_entertainment TINYINT(1) NOT NULL DEFAULT 0 AFTER has_toilet;
ALTER TABLE buses ADD COLUMN IF NOT EXISTS has_power_outlet TINYINT(1) NOT NULL DEFAULT 0 AFTER has_entertainment;
ALTER TABLE buses ADD COLUMN IF NOT EXISTS has_seat_belts TINYINT(1) NOT NULL DEFAULT 0 AFTER has_power_outlet;
