-- Rihla security sessions: additive migration, no existing data is removed.
CREATE TABLE IF NOT EXISTS user_sessions (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NOT NULL,
  session_hash CHAR(64) NOT NULL,
  device_identifier CHAR(64) NULL,
  status ENUM('active','expired','logged_out','revoked') NOT NULL DEFAULT 'active',
  device_type VARCHAR(40) NULL,
  operating_system VARCHAR(120) NULL,
  browser VARCHAR(160) NULL,
  ip_address VARCHAR(45) NULL,
  location_label VARCHAR(180) NULL,
  last_activity_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  expires_at DATETIME NOT NULL,
  ended_at DATETIME NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_user_sessions_hash (session_hash),
  KEY idx_user_sessions_user_status (user_id, status, last_activity_at),
  KEY idx_user_sessions_expiry (status, expires_at),
  CONSTRAINT fk_user_sessions_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

ALTER TABLE user_devices ADD COLUMN IF NOT EXISTS blocked TINYINT(1) NOT NULL DEFAULT 0;
ALTER TABLE user_sessions ADD COLUMN IF NOT EXISTS device_identifier CHAR(64) NULL AFTER session_hash;

CREATE TABLE IF NOT EXISTS security_settings (
  id TINYINT UNSIGNED NOT NULL PRIMARY KEY,
  allow_multiple_sessions TINYINT(1) NOT NULL DEFAULT 1,
  allow_multiple_devices TINYINT(1) NOT NULL DEFAULT 1,
  max_sessions_per_user SMALLINT UNSIGNED NOT NULL DEFAULT 5,
  max_devices_per_user SMALLINT UNSIGNED NOT NULL DEFAULT 5,
  idle_timeout_minutes SMALLINT UNSIGNED NOT NULL DEFAULT 30,
  updated_by BIGINT UNSIGNED NULL,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_security_settings_user FOREIGN KEY (updated_by) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
INSERT IGNORE INTO security_settings (id) VALUES (1);
