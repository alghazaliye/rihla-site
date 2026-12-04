-- Additive bus layout designer schema. Existing seat ids and inventory remain intact.
SET NAMES utf8mb4;

ALTER TABLE bus_seats
  ADD COLUMN IF NOT EXISTS x_position SMALLINT NOT NULL DEFAULT 0 AFTER column_code,
  ADD COLUMN IF NOT EXISTS y_position SMALLINT NOT NULL DEFAULT 0 AFTER x_position,
  ADD COLUMN IF NOT EXISTS rotation SMALLINT NOT NULL DEFAULT 0 AFTER y_position,
  ADD COLUMN IF NOT EXISTS side_code VARCHAR(16) NULL AFTER rotation,
  ADD COLUMN IF NOT EXISTS floor_no TINYINT UNSIGNED NOT NULL DEFAULT 1 AFTER side_code;

ALTER TABLE buses
  ADD COLUMN IF NOT EXISTS floor_count TINYINT UNSIGNED NOT NULL DEFAULT 1 AFTER seat_count;

CREATE TABLE IF NOT EXISTS bus_layout_elements (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  bus_id BIGINT UNSIGNED NOT NULL,
  element_type VARCHAR(32) NOT NULL,
  label_ar VARCHAR(160) NULL,
  x_position SMALLINT NOT NULL DEFAULT 0,
  y_position SMALLINT NOT NULL DEFAULT 0,
  width_units SMALLINT UNSIGNED NOT NULL DEFAULT 2,
  height_units SMALLINT UNSIGNED NOT NULL DEFAULT 1,
  rotation SMALLINT NOT NULL DEFAULT 0,
  floor_no TINYINT UNSIGNED NOT NULL DEFAULT 1,
  metadata_json LONGTEXT NULL,
  sort_order INT NOT NULL DEFAULT 0,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_bus_layout_elements_bus (bus_id, sort_order, id),
  CONSTRAINT fk_bus_layout_elements_bus FOREIGN KEY (bus_id) REFERENCES buses(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

UPDATE bus_seats SET x_position = CASE column_code WHEN 'A' THEN 0 WHEN 'B' THEN 2 WHEN 'C' THEN 8 WHEN 'D' THEN 10 ELSE 0 END,
  y_position = GREATEST(seat_row - 1, 0)
WHERE x_position = 0 AND y_position = 0;
