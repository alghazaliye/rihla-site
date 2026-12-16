<?php
declare(strict_types=1);

namespace App\Includes;

use App\Classes\Database;
use PDO;

/**
 * إعدادات تسجيل العملاء (singleton id=1): إظهار/إلزام البريد والهاتف.
 * تُطبَّق على التسجيل من الموقع ومن API لتستهلكها واجهات تطبيق Android لاحقًا.
 */
final class RegistrationSettingsService
{
    public function __construct(private Database $database)
    {
        $this->ensureTable();
    }

    /** إعدادات التسجيل للعرض في لوحة الإدارة. */
    public function get(array $actor): array
    {
        $this->assertManage($actor);
        return $this->row();
    }

    /** الإعدادات العامة (بلا مصادقة) — يستخدمها نموذج التسجيل في الموقع/التطبيق. */
    public function publicSettings(): array
    {
        return $this->row();
    }

    /** تحديث الإعدادات مع ضمان وجود وسيلة تعريف واحدة على الأقل. */
    public function update(array $actor, array $input): array
    {
        $this->assertManage($actor);
        $emailVisible = $this->bool($input['email_visible'] ?? null, 1);
        $phoneVisible = $this->bool($input['phone_visible'] ?? null, 1);
        if ($emailVisible === 0 && $phoneVisible === 0) {
            Response::error('يجب إبقاء وسيلة تعريف واحدة على الأقل (البريد أو الهاتف) ظاهرة.', 'VALIDATION_ERROR', 422);
        }
        $emailRequired = $emailVisible === 1 ? $this->bool($input['email_required'] ?? null, 1) : 0;
        $phoneRequired = $phoneVisible === 1 ? $this->bool($input['phone_required'] ?? null, 1) : 0;
        if ($emailRequired === 0 && $phoneRequired === 0) {
            Response::error('يجب إلزام البريد أو الهاتف على الأقل لتمكين تعريف الحساب واسترداده.', 'VALIDATION_ERROR', 422);
        }
        $passwordMin = max(6, min(64, (int) ($input['password_min_length'] ?? 8)));
        $statement = $this->database->pdo()->prepare(
            'UPDATE registration_settings SET email_visible = :email_visible, email_required = :email_required,
             phone_visible = :phone_visible, phone_required = :phone_required, full_name_required = :full_name_required,
             username_enabled = :username_enabled, password_min_length = :password_min_length, updated_by = :updated_by WHERE id = 1'
        );
        $statement->execute([
            'email_visible' => $emailVisible,
            'email_required' => $emailRequired,
            'phone_visible' => $phoneVisible,
            'phone_required' => $phoneRequired,
            'full_name_required' => $this->bool($input['full_name_required'] ?? null, 1),
            'username_enabled' => $this->bool($input['username_enabled'] ?? null, 0),
            'password_min_length' => $passwordMin,
            'updated_by' => (int) ($actor['id'] ?? 0) ?: null,
        ]);
        (new AuditLogger($this->database))->log(
            (int) ($actor['id'] ?? 0) ?: null, null, 'registration_settings_updated', 'registration_settings', 1, null,
            ['email_visible' => $emailVisible, 'email_required' => $emailRequired, 'phone_visible' => $phoneVisible, 'phone_required' => $phoneRequired, 'password_min_length' => $passwordMin]
        );
        return $this->row();
    }

    private function ensureTable(): void
    {
        $this->database->pdo()->exec("CREATE TABLE IF NOT EXISTS registration_settings (
            id TINYINT UNSIGNED NOT NULL PRIMARY KEY,
            email_visible TINYINT(1) NOT NULL DEFAULT 1,
            email_required TINYINT(1) NOT NULL DEFAULT 1,
            phone_visible TINYINT(1) NOT NULL DEFAULT 1,
            phone_required TINYINT(1) NOT NULL DEFAULT 1,
            full_name_required TINYINT(1) NOT NULL DEFAULT 1,
            username_enabled TINYINT(1) NOT NULL DEFAULT 0,
            password_min_length TINYINT UNSIGNED NOT NULL DEFAULT 8,
            updated_by BIGINT UNSIGNED NULL,
            updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci");
        $this->database->pdo()->exec('INSERT IGNORE INTO registration_settings (id) VALUES (1)');
    }

    private function row(): array
    {
        $row = $this->database->pdo()->query('SELECT email_visible, email_required, phone_visible, phone_required, full_name_required, username_enabled, password_min_length FROM registration_settings WHERE id = 1')->fetch(PDO::FETCH_ASSOC) ?: [];
        return [
            'email_visible' => (int) ($row['email_visible'] ?? 1),
            'email_required' => (int) ($row['email_required'] ?? 1),
            'phone_visible' => (int) ($row['phone_visible'] ?? 1),
            'phone_required' => (int) ($row['phone_required'] ?? 1),
            'full_name_required' => (int) ($row['full_name_required'] ?? 1),
            'username_enabled' => (int) ($row['username_enabled'] ?? 0),
            'password_min_length' => (int) ($row['password_min_length'] ?? 8),
        ];
    }

    private function bool(mixed $value, int $default): int
    {
        if ($value === null || $value === '') return $default;
        return filter_var($value, FILTER_VALIDATE_BOOLEAN, FILTER_NULL_ON_FAILURE) === true ? 1 : 0;
    }

    private function assertManage(array $actor): void
    {
        if (!in_array('manage_registration_settings', $actor['permissions'] ?? [], true)
            && !in_array('manage_settings', $actor['permissions'] ?? [], true)
            && !in_array('super_admin', $actor['roles'] ?? [], true)) {
            Response::error('لا تملك صلاحية تعديل إعدادات التسجيل.', 'FORBIDDEN', 403);
        }
    }
}
