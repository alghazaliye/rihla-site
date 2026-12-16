<?php
declare(strict_types=1);

namespace App\Includes;

use App\Classes\Database;
use PDO;

/**
 * إصدارات تطبيق Android + سياسة التحديث الإجباري/الاختياري + وضع الصيانة العام.
 * لإبلاغ التطبيق بضرورة التحديث عند تشغيله. لا تنشئ تطبيقًا ولا تتحكم بملفات Android.
 */
final class AndroidAppVersionService
{
    private const UPDATE_TYPES = ['none', 'optional', 'forced'];

    public function __construct(private Database $database)
    {
        // تُنشأ الجداول عبر الترحيل؛ لا نكرّر فحص المخطط في كل طلب API.
        if (($GLOBALS['appConfig']['schema_bootstrap'] ?? false) === true) {
            $this->ensureTable();
        }
    }

    public function get(array $actor): array
    {
        $this->assertManage($actor);
        return $this->present($this->row());
    }

    /** ما يراه التطبيق: أعلى إصدار + أقل إصدار مدعوم + رسالة التحديث. */
    public function publicInfo(): array
    {
        $row = $this->row();
        return [
            'latest_version' => (string) ($row['latest_version'] ?? '1.0.0'),
            'min_supported_version' => (string) ($row['min_supported_version'] ?? '1.0.0'),
            'update_type' => (string) ($row['update_type'] ?? 'none'),
            'update_message' => (string) ($row['update_message'] ?? ''),
            'update_url' => (string) ($row['update_url'] ?? ''),
        ];
    }

    /**
     * تقييم حالة التحديث لنسخة تطبيق معيّنة.
     * @return array{update_type:string,latest_version:string,min_supported_version:string,update_message:string,update_url:string,force_update:bool}
     */
    public function evaluate(string $currentVersion): array
    {
        $info = $this->publicInfo();
        $type = $info['update_type'];
        $force = $type === 'forced' && version_compare($currentVersion, $info['min_supported_version'], '<');
        if (version_compare($currentVersion, $info['min_supported_version'], '<')) {
            // النسخة أدنى من الحد المدعوم → تحديث إجباري دائمًا.
            $type = 'forced';
            $force = true;
        } elseif ($type === 'optional' && version_compare($currentVersion, $info['latest_version'], '>=')) {
            // التطبيق محدّث بالفعل → لا حاجة لتحديث.
            $type = 'none';
        } elseif ($type === 'forced' && version_compare($currentVersion, $info['latest_version'], '>=')) {
            $type = 'none';
        }
        return [
            'update_type' => $type,
            'latest_version' => $info['latest_version'],
            'min_supported_version' => $info['min_supported_version'],
            'update_message' => $info['update_message'],
            'update_url' => $info['update_url'],
            'force_update' => $force,
        ];
    }

    public function update(array $actor, array $input): array
    {
        $this->assertManage($actor);
        $existing = $this->row();
        $updateType = in_array((string) ($input['update_type'] ?? ''), self::UPDATE_TYPES, true)
            ? (string) $input['update_type'] : (string) ($existing['update_type'] ?? 'none');
        $latest = $this->normalizeVersion($input['latest_version'] ?? $existing['latest_version'] ?? '1.0.0');
        $min = $this->normalizeVersion($input['min_supported_version'] ?? $existing['min_supported_version'] ?? '1.0.0');
        // الحد الأدنى المدعوم لا يجوز أن يتجاوز أحدث إصدار.
        if (version_compare($min, $latest, '>')) $min = $latest;
        $data = [
            'latest_version' => $latest,
            'min_supported_version' => $min,
            'update_type' => $updateType,
            'update_message' => Security::optionalText($input['update_message'] ?? $existing['update_message'] ?? null, 600),
            'update_url' => $this->url($input['update_url'] ?? $existing['update_url'] ?? null),
        ];
        $this->database->pdo()->prepare(
            'UPDATE android_app_versions SET latest_version = :latest_version, min_supported_version = :min_supported_version,
             update_type = :update_type, update_message = :update_message, update_url = :update_url, updated_by = :updated_by WHERE id = 1'
        )->execute($data + ['updated_by' => (int) $actor['id']]);
        (new AuditLogger($this->database))->log((int) $actor['id'], null, 'android_version_updated', 'android_app_versions', 1, null, $data);
        return $this->present($this->row());
    }

    /** @return array<string, mixed> */
    private function row(): array
    {
        $row = $this->database->pdo()->query('SELECT * FROM android_app_versions WHERE id = 1')->fetch(PDO::FETCH_ASSOC);
        return is_array($row) ? $row : [];
    }

    /** @return array<string, mixed> */
    private function present(array $row): array
    {
        return [
            'latest_version' => (string) ($row['latest_version'] ?? '1.0.0'),
            'min_supported_version' => (string) ($row['min_supported_version'] ?? '1.0.0'),
            'update_type' => (string) ($row['update_type'] ?? 'none'),
            'update_message' => (string) ($row['update_message'] ?? ''),
            'update_url' => (string) ($row['update_url'] ?? ''),
            'updated_at' => $row['updated_at'] ?? null,
        ];
    }

    private function normalizeVersion(mixed $value): string
    {
        $version = preg_replace('/[^0-9.]/', '', (string) $value);
        $version = trim((string) $version, '.');
        return $version === '' ? '1.0.0' : mb_substr($version, 0, 32);
    }

    private function url(mixed $value): string
    {
        $url = trim((string) $value);
        if ($url === '') return '';
        return filter_var($url, FILTER_VALIDATE_URL) !== false ? mb_substr($url, 0, 255) : '';
    }

    private function ensureTable(): void
    {
        $this->database->pdo()->exec("CREATE TABLE IF NOT EXISTS android_app_versions (
            id TINYINT UNSIGNED NOT NULL PRIMARY KEY,
            latest_version VARCHAR(32) NOT NULL DEFAULT '1.0.0',
            min_supported_version VARCHAR(32) NOT NULL DEFAULT '1.0.0',
            update_type ENUM('none','optional','forced') NOT NULL DEFAULT 'none',
            update_message VARCHAR(600) NOT NULL DEFAULT '',
            update_url VARCHAR(255) NOT NULL DEFAULT '',
            updated_by BIGINT UNSIGNED NULL,
            updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci");
        $this->database->pdo()->exec('INSERT IGNORE INTO android_app_versions (id) VALUES (1)');
    }

    private function assertManage(array $actor): void
    {
        if (!in_array('manage_android_app', $actor['permissions'] ?? [], true)
            && !in_array('manage_settings', $actor['permissions'] ?? [], true)
            && !in_array('super_admin', $actor['roles'] ?? [], true)) {
            Response::error('لا تملك صلاحية إدارة إصدارات تطبيق Android.', 'FORBIDDEN', 403);
        }
    }
}
