<?php
declare(strict_types=1);

namespace App\Includes;

use App\Classes\Database;
use PDO;

/**
 * إعدادات طرق الدخول والتسجيل (singleton id=1): تفعيل الدخول عبر البريد/الهاتف/Google
 * وتحديد الطريقة الافتراضية (الأساسية). تُستهلك من لوحة الإدارة، وتُعرض في صفحتي
 * الدخول وإنشاء الحساب (الموقع) وفي تطبيق Android لاحقًا.
 */
final class LoginSettingsService
{
    private const METHODS = ['email', 'phone', 'google'];

    public function __construct(private Database $database)
    {
        $this->ensureTable();
    }

    /** إعدادات طرق الدخول للعرض في لوحة الإدارة. */
    public function get(array $actor): array
    {
        $this->assertManage($actor);
        return $this->row();
    }

    /** الإعدادات العامة (بلا مصادقة) — تستخدمها صفحتا الدخول وإنشاء الحساب. */
    public function publicSettings(): array
    {
        return $this->row();
    }

    /** تحديث الإعدادات مع ضمان تفعيل طريقة دخول واحدة على الأقل واتساق الطريقة الافتراضية. */
    public function update(array $actor, array $input): array
    {
        $this->assertManage($actor);
        $current = $this->row();
        $email = $this->bool($input['email_login_enabled'] ?? null, (int) $current['email_login_enabled']);
        $phone = $this->bool($input['phone_login_enabled'] ?? null, (int) $current['phone_login_enabled']);
        $google = $this->bool($input['google_login_enabled'] ?? null, (int) $current['google_login_enabled']);
        if ($email === 0 && $phone === 0 && $google === 0) {
            Response::error('يجب تفعيل طريقة دخول واحدة على الأقل.', 'VALIDATION_ERROR', 422);
        }
        $default = strtolower(trim((string) ($input['default_method'] ?? $current['default_method'] ?? 'email')));
        if (!in_array($default, self::METHODS, true)) {
            $default = 'email';
        }
        $enabled = ['email' => $email === 1, 'phone' => $phone === 1, 'google' => $google === 1];
        if (!$enabled[$default]) {
            Response::error('الطريقة الافتراضية يجب أن تكون من الطرق المفعّلة.', 'VALIDATION_ERROR', 422);
        }

        // إعدادات التسجيل منفصلة تمامًا عن الدخول (ويُسمح بتعطيل جميع طرق التسجيل مؤقتًا).
        $emailReg = $this->bool($input['email_register_enabled'] ?? null, (int) $current['email_register_enabled']);
        $phoneReg = $this->bool($input['phone_register_enabled'] ?? null, (int) $current['phone_register_enabled']);
        $googleReg = $this->bool($input['google_register_enabled'] ?? null, (int) $current['google_register_enabled']);
        $emailOtp = $this->bool($input['email_otp_enabled'] ?? null, (int) $current['email_otp_enabled']);
        $phoneOtp = $this->bool($input['phone_otp_enabled'] ?? null, (int) $current['phone_otp_enabled']);

        $statement = $this->database->pdo()->prepare(
            'UPDATE login_settings SET
                email_login_enabled = :email_login_enabled,
                phone_login_enabled = :phone_login_enabled,
                google_login_enabled = :google_login_enabled,
                email_register_enabled = :email_register_enabled,
                phone_register_enabled = :phone_register_enabled,
                google_register_enabled = :google_register_enabled,
                email_otp_enabled = :email_otp_enabled,
                phone_otp_enabled = :phone_otp_enabled,
                default_method = :default_method,
                updated_by = :updated_by
             WHERE id = 1'
        );
        $statement->execute([
            'email_login_enabled' => $email,
            'phone_login_enabled' => $phone,
            'google_login_enabled' => $google,
            'email_register_enabled' => $emailReg,
            'phone_register_enabled' => $phoneReg,
            'google_register_enabled' => $googleReg,
            'email_otp_enabled' => $emailOtp,
            'phone_otp_enabled' => $phoneOtp,
            'default_method' => $default,
            'updated_by' => (int) ($actor['id'] ?? 0) ?: null,
        ]);
        (new AuditLogger($this->database))->log(
            (int) ($actor['id'] ?? 0) ?: null, null, 'login_settings_updated', 'login_settings', 1, null,
            [
                'email_login_enabled' => $email,
                'phone_login_enabled' => $phone,
                'google_login_enabled' => $google,
                'email_register_enabled' => $emailReg,
                'phone_register_enabled' => $phoneReg,
                'google_register_enabled' => $googleReg,
                'email_otp_enabled' => $emailOtp,
                'phone_otp_enabled' => $phoneOtp,
                'default_method' => $default,
            ]
        );
        return $this->row();
    }

    /** هل طريقة التسجيل المحددة (email|phone|google) مفعّلة في إعدادات الإدارة؟ */
    public function isRegistrationMethodEnabled(string $method): bool
    {
        $row = $this->row();
        return match (strtolower(trim($method))) {
            'email' => (int) $row['email_register_enabled'] === 1,
            'phone' => (int) $row['phone_register_enabled'] === 1,
            'google' => (int) $row['google_register_enabled'] === 1,
            default => false,
        };
    }

    /** هل يلزم التحقق عبر OTP عند التسجيل بالطريقة المحددة (email|phone)؟ */
    public function isRegistrationOtpEnabled(string $method): bool
    {
        $row = $this->row();
        return match (strtolower(trim($method))) {
            'email' => (int) $row['email_otp_enabled'] === 1,
            'phone' => (int) $row['phone_otp_enabled'] === 1,
            default => false,
        };
    }

    private function ensureTable(): void
    {
        $this->database->pdo()->exec("CREATE TABLE IF NOT EXISTS login_settings (
            id TINYINT UNSIGNED NOT NULL PRIMARY KEY,
            email_login_enabled TINYINT(1) NOT NULL DEFAULT 1,
            phone_login_enabled TINYINT(1) NOT NULL DEFAULT 1,
            google_login_enabled TINYINT(1) NOT NULL DEFAULT 0,
            email_register_enabled TINYINT(1) NOT NULL DEFAULT 1,
            phone_register_enabled TINYINT(1) NOT NULL DEFAULT 1,
            google_register_enabled TINYINT(1) NOT NULL DEFAULT 0,
            email_otp_enabled TINYINT(1) NOT NULL DEFAULT 1,
            phone_otp_enabled TINYINT(1) NOT NULL DEFAULT 1,
            default_method VARCHAR(16) NOT NULL DEFAULT 'email',
            updated_by BIGINT UNSIGNED NULL,
            created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
            updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci");
        $this->database->pdo()->exec('INSERT IGNORE INTO login_settings (id) VALUES (1)');

        $this->database->ensureColumn('login_settings', 'email_register_enabled', 'ALTER TABLE login_settings ADD email_register_enabled TINYINT(1) NOT NULL DEFAULT 1 AFTER google_login_enabled');
        $this->database->ensureColumn('login_settings', 'phone_register_enabled', 'ALTER TABLE login_settings ADD phone_register_enabled TINYINT(1) NOT NULL DEFAULT 1 AFTER email_register_enabled');
        $this->database->ensureColumn('login_settings', 'google_register_enabled', 'ALTER TABLE login_settings ADD google_register_enabled TINYINT(1) NOT NULL DEFAULT 0 AFTER phone_register_enabled');
        $this->database->ensureColumn('login_settings', 'email_otp_enabled', 'ALTER TABLE login_settings ADD email_otp_enabled TINYINT(1) NOT NULL DEFAULT 1 AFTER google_register_enabled');
        $this->database->ensureColumn('login_settings', 'phone_otp_enabled', 'ALTER TABLE login_settings ADD phone_otp_enabled TINYINT(1) NOT NULL DEFAULT 1 AFTER email_otp_enabled');
    }

    private function row(): array
    {
        $row = $this->database->pdo()->query(
            'SELECT email_login_enabled, phone_login_enabled, google_login_enabled,
                    email_register_enabled, phone_register_enabled, google_register_enabled,
                    email_otp_enabled, phone_otp_enabled, default_method
             FROM login_settings WHERE id = 1'
        )->fetch(PDO::FETCH_ASSOC) ?: [];
        $default = strtolower(trim((string) ($row['default_method'] ?? 'email')));
        if (!in_array($default, self::METHODS, true)) {
            $default = 'email';
        }
        return [
            'email_login_enabled' => (int) ($row['email_login_enabled'] ?? 1),
            'phone_login_enabled' => (int) ($row['phone_login_enabled'] ?? 1),
            'google_login_enabled' => (int) ($row['google_login_enabled'] ?? 0),
            'email_register_enabled' => (int) ($row['email_register_enabled'] ?? ($row['email_login_enabled'] ?? 1)),
            'phone_register_enabled' => (int) ($row['phone_register_enabled'] ?? ($row['phone_login_enabled'] ?? 1)),
            'google_register_enabled' => (int) ($row['google_register_enabled'] ?? ($row['google_login_enabled'] ?? 0)),
            'email_otp_enabled' => (int) ($row['email_otp_enabled'] ?? 1),
            'phone_otp_enabled' => (int) ($row['phone_otp_enabled'] ?? 1),
            'default_method' => $default,
        ];
    }

    private function bool(mixed $value, int $default): int
    {
        if ($value === null || $value === '') return $default;
        return filter_var($value, FILTER_VALIDATE_BOOLEAN, FILTER_NULL_ON_FAILURE) === true ? 1 : 0;
    }

    private function assertManage(array $actor): void
    {
        if (!in_array('manage_login_settings', $actor['permissions'] ?? [], true)
            && !in_array('manage_registration_settings', $actor['permissions'] ?? [], true)
            && !in_array('manage_settings', $actor['permissions'] ?? [], true)
            && !in_array('super_admin', $actor['roles'] ?? [], true)) {
            Response::error('لا تملك صلاحية تعديل إعدادات طرق الدخول.', 'FORBIDDEN', 403);
        }
    }
}
