<?php
declare(strict_types=1);

namespace App\Includes;

use App\Classes\Database;
use PDO;

/**
 * إصدارات تطبيق Android + سياسة التحديث الإجباري/الاختياري + بيانات سلامة APK (SHA-256 وبصمة التوقيع)
 * + سجل الإصدارات التاريخية وإمكانية تعطيل إصدار.
 * متوافق مع المخطط القديم والجديد (قبل/بعد الترحيل 20261227_22).
 */
final class AndroidAppVersionService
{
    private const UPDATE_TYPES = ['none', 'optional', 'forced'];

    /** @var list<string> */
    private const OPTIONAL_COLUMNS = [
        'latest_build_number', 'min_build_number', 'apk_sha256',
        'apk_signer_sha256', 'release_notes', 'published_at', 'is_disabled',
    ];

    public function __construct(private Database $database)
    {
        if (($GLOBALS['appConfig']['schema_bootstrap'] ?? false) === true) {
            $this->ensureTable();
        }
    }

    public function get(array $actor): array
    {
        $this->assertManage($actor);
        $data = $this->present($this->row());
        $data['releases_table_ready'] = $this->database->hasTable('android_app_releases');
        return $data;
    }

    /** ما يراه التطبيق: أعلى إصدار + رقم البناء + أقل إصدار مدعوم + بصمات السلامة + رسالة التحديث. */
    public function publicInfo(): array
    {
        $row = $this->row();
        return [
            'latest_version' => (string) ($row['latest_version'] ?? '1.0.0'),
            'latest_build_number' => max(1, (int) ($row['latest_build_number'] ?? 1)),
            'min_supported_version' => (string) ($row['min_supported_version'] ?? '1.0.0'),
            'min_build_number' => max(1, (int) ($row['min_build_number'] ?? 1)),
            'update_type' => (string) ($row['update_type'] ?? 'none'),
            'update_message' => (string) ($row['update_message'] ?? ''),
            'update_url' => $this->strictHttpsUrl($row['update_url'] ?? ''),
            'apk_sha256' => (string) ($row['apk_sha256'] ?? ''),
            'apk_signer_sha256' => (string) ($row['apk_signer_sha256'] ?? ''),
            'release_notes' => (string) ($row['release_notes'] ?? $row['update_message'] ?? ''),
            'published_at' => $row['published_at'] ?? $row['updated_at'] ?? null,
            'is_disabled' => (int) ($row['is_disabled'] ?? 0) === 1,
        ];
    }

    /**
     * تقييم حالة التحديث لنسخة تطبيق معيّنة.
     * @return array<string, mixed>
     */
    public function evaluate(string $currentVersion, int $currentBuild = 0): array
    {
        $info = $this->publicInfo();
        $type = $info['update_type'];
        $force = false;

        if ($info['is_disabled']) {
            // إذا كان الإصدار الحالي نفسه معطّلًا أمنيًا، نبلّغ التطبيق بعدم تقديم رابط تحديث معطّل.
            return [
                'update_type' => 'none',
                'latest_version' => $info['latest_version'],
                'latest_build_number' => $info['latest_build_number'],
                'min_supported_version' => $info['min_supported_version'],
                'min_build_number' => $info['min_build_number'],
                'update_message' => '',
                'update_url' => '',
                'apk_sha256' => '',
                'apk_signer_sha256' => '',
                'release_notes' => '',
                'published_at' => $info['published_at'],
                'is_disabled' => true,
                'force_update' => false,
            ];
        }

        $belowMinVersion = version_compare($currentVersion, $info['min_supported_version'], '<');
        $belowMinBuild = $currentBuild > 0 && $info['min_build_number'] > 1 && $currentBuild < $info['min_build_number'];

        if ($belowMinVersion || $belowMinBuild) {
            $type = 'forced';
            $force = true;
        } elseif ($type === 'forced' && version_compare($currentVersion, $info['latest_version'], '>=')) {
            $type = 'none';
        } elseif ($type === 'optional' && version_compare($currentVersion, $info['latest_version'], '>=')) {
            $type = 'none';
        } elseif ($type === 'forced') {
            $force = true;
        }

        return [
            'update_type' => $type,
            'latest_version' => $info['latest_version'],
            'latest_build_number' => $info['latest_build_number'],
            'min_supported_version' => $info['min_supported_version'],
            'min_build_number' => $info['min_build_number'],
            'update_message' => $info['update_message'],
            'update_url' => $info['update_url'],
            'apk_sha256' => $info['apk_sha256'],
            'apk_signer_sha256' => $info['apk_signer_sha256'],
            'release_notes' => $info['release_notes'],
            'published_at' => $info['published_at'],
            'is_disabled' => false,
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
        if (version_compare($min, $latest, '>')) {
            $min = $latest;
        }
        $latestBuild = max(1, (int) ($input['latest_build_number'] ?? $existing['latest_build_number'] ?? 1));
        $minBuild = max(1, (int) ($input['min_build_number'] ?? $existing['min_build_number'] ?? 1));
        if ($minBuild > $latestBuild) {
            $minBuild = $latestBuild;
        }

        $rawUrl = trim((string) ($input['update_url'] ?? $existing['update_url'] ?? ''));
        $updateUrl = $this->strictHttpsUrl($rawUrl);
        if (array_key_exists('update_url', $input) && $rawUrl !== '' && $updateUrl === '') {
            Response::error('رابط التحديث يجب أن يبدأ بـ https:// ويكون صالحًا.', 'VALIDATION_ERROR', 422);
        }

        $data = [
            'latest_version' => $latest,
            'min_supported_version' => $min,
            'update_type' => $updateType,
            'update_message' => Security::optionalText($input['update_message'] ?? $existing['update_message'] ?? null, 600),
            'update_url' => $updateUrl,
            'latest_build_number' => $latestBuild,
            'min_build_number' => $minBuild,
            'apk_sha256' => $this->sha256($input['apk_sha256'] ?? $existing['apk_sha256'] ?? ''),
            'apk_signer_sha256' => $this->signerHash($input['apk_signer_sha256'] ?? $existing['apk_signer_sha256'] ?? ''),
            'release_notes' => Security::optionalText($input['release_notes'] ?? $existing['release_notes'] ?? null, 4000),
            'published_at' => $this->nullableDate($input['published_at'] ?? $existing['published_at'] ?? null) ?? date('Y-m-d H:i:s'),
            'is_disabled' => $this->bool($input['is_disabled'] ?? $existing['is_disabled'] ?? 0, 0),
        ];

        foreach (self::OPTIONAL_COLUMNS as $col) {
            if (!$this->database->hasColumn('android_app_versions', $col)) {
                unset($data[$col]);
            }
        }

        $sets = [];
        foreach (array_keys($data) as $col) {
            $sets[] = "{$col} = :{$col}";
        }
        $sets[] = 'updated_by = :updated_by';
        $this->database->pdo()->prepare('UPDATE android_app_versions SET ' . implode(', ', $sets) . ' WHERE id = 1')
            ->execute($data + ['updated_by' => (int) ($actor['id'] ?? 0) ?: null]);

        $reason = Security::optionalText($input['reason'] ?? null, 300);
        (new AuditLogger($this->database))->log(
            (int) ($actor['id'] ?? 0) ?: null,
            null,
            'android_version_updated',
            'android_app_versions',
            1,
            $this->present($existing),
            $data + ($reason !== '' ? ['_reason' => $reason] : [])
        );

        return $this->get($actor);
    }

    /** قائمة الإصدارات التاريخية من android_app_releases. @return array<string, mixed> */
    public function listReleases(array $actor): array
    {
        $this->assertManage($actor);
        if (!$this->database->hasTable('android_app_releases')) {
            return ['items' => [], 'releases_table_ready' => false];
        }
        $rows = $this->database->pdo()->query(
            'SELECT r.*, u.full_name AS created_by_name
             FROM android_app_releases r
             LEFT JOIN users u ON u.id = r.created_by
             ORDER BY r.build_number DESC, r.id DESC
             LIMIT 100'
        )->fetchAll(PDO::FETCH_ASSOC) ?: [];
        return [
            'releases_table_ready' => true,
            'items' => array_map(static fn (array $r): array => [
                'id' => (int) $r['id'],
                'version_name' => (string) $r['version_name'],
                'build_number' => (int) $r['build_number'],
                'min_supported_version' => (string) $r['min_supported_version'],
                'min_build_number' => (int) $r['min_build_number'],
                'update_type' => (string) $r['update_type'],
                'update_url' => (string) $r['update_url'],
                'apk_sha256' => (string) ($r['apk_sha256'] ?? ''),
                'apk_signer_sha256' => (string) ($r['apk_signer_sha256'] ?? ''),
                'release_notes' => (string) ($r['release_notes'] ?? ''),
                'is_disabled' => (int) ($r['is_disabled'] ?? 0) === 1,
                'is_current' => (int) ($r['is_current'] ?? 0) === 1,
                'published_at' => $r['published_at'] ?? null,
                'created_by_name' => (string) ($r['created_by_name'] ?? ''),
                'created_at' => (string) ($r['created_at'] ?? ''),
            ], $rows),
        ];
    }

    /** إضافة إصدار جديد إلى سجل الإصدارات مع خيار تفعيله كالإصدار الحالي فورًا. */
    public function createRelease(array $actor, array $input): array
    {
        $this->assertManage($actor);
        if (!$this->database->hasTable('android_app_releases')) {
            Response::error('جدول سجل الإصدارات غير متاح بعد — نفّذ الترحيل 20261227_22 أولًا.', 'MIGRATION_REQUIRED', 409);
        }

        $rawVersion = trim((string) ($input['version_name'] ?? ''));
        $rawBuild = (int) ($input['build_number'] ?? 0);
        if ($rawVersion === '' || preg_replace('/[^0-9.]/', '', $rawVersion) === '' || $rawBuild < 1) {
            Response::error('رقم الإصدار ورقم البناء (أكبر من 0) مطلوبان.', 'VALIDATION_ERROR', 422);
        }
        $versionName = $this->normalizeVersion($rawVersion);
        $buildNumber = $rawBuild;
        $minVersion = $this->normalizeVersion($input['min_supported_version'] ?? '1.0.0');
        if (version_compare($minVersion, $versionName, '>')) {
            $minVersion = $versionName;
        }
        $minBuild = max(1, min($buildNumber, (int) ($input['min_build_number'] ?? 1)));
        $updateType = in_array((string) ($input['update_type'] ?? ''), self::UPDATE_TYPES, true)
            ? (string) $input['update_type'] : 'optional';
        $rawUrl = trim((string) ($input['update_url'] ?? ''));
        $updateUrl = $this->strictHttpsUrl($rawUrl);
        if ($rawUrl !== '' && $updateUrl === '') {
            Response::error('رابط التحديث يجب أن يبدأ بـ https://.', 'VALIDATION_ERROR', 422);
        }
        $setAsCurrent = $this->bool($input['set_as_current'] ?? 1, 1);
        $apkSha = $this->sha256($input['apk_sha256'] ?? '');
        $signerSha = $this->signerHash($input['apk_signer_sha256'] ?? '');
        $notes = Security::optionalText($input['release_notes'] ?? null, 4000);
        $publishedAt = $this->nullableDate($input['published_at'] ?? null) ?? date('Y-m-d H:i:s');

        $pdo = $this->database->pdo();
        try {
            $this->database->transaction(function () use ($pdo, $actor, $versionName, $buildNumber, $minVersion, $minBuild, $updateType, $updateUrl, $apkSha, $signerSha, $notes, $publishedAt, $setAsCurrent): void {
                if ($setAsCurrent === 1) {
                    $pdo->exec('UPDATE android_app_releases SET is_current = 0 WHERE is_current = 1');
                }
                $stmt = $pdo->prepare(
                    'INSERT INTO android_app_releases
                        (version_name, build_number, min_supported_version, min_build_number, update_type, update_url,
                         apk_sha256, apk_signer_sha256, release_notes, is_disabled, is_current, published_at, created_by)
                     VALUES
                        (:version_name, :build_number, :min_supported_version, :min_build_number, :update_type, :update_url,
                         :apk_sha256, :apk_signer_sha256, :release_notes, 0, :is_current, :published_at, :created_by)'
                );
                $stmt->execute([
                    'version_name' => $versionName,
                    'build_number' => $buildNumber,
                    'min_supported_version' => $minVersion,
                    'min_build_number' => $minBuild,
                    'update_type' => $updateType,
                    'update_url' => $updateUrl,
                    'apk_sha256' => $apkSha,
                    'apk_signer_sha256' => $signerSha,
                    'release_notes' => $notes,
                    'is_current' => $setAsCurrent,
                    'published_at' => $publishedAt,
                    'created_by' => (int) ($actor['id'] ?? 0) ?: null,
                ]);
                if ($setAsCurrent === 1) {
                    $this->update($actor, [
                        'latest_version' => $versionName,
                        'latest_build_number' => $buildNumber,
                        'min_supported_version' => $minVersion,
                        'min_build_number' => $minBuild,
                        'update_type' => $updateType,
                        'update_url' => $updateUrl,
                        'apk_sha256' => $apkSha,
                        'apk_signer_sha256' => $signerSha,
                        'release_notes' => $notes,
                        'update_message' => mb_substr($notes, 0, 600),
                        'published_at' => $publishedAt,
                        'is_disabled' => 0,
                        'reason' => "نشر الإصدار {$versionName} (build {$buildNumber})",
                    ]);
                }
            });
        } catch (\PDOException $ex) {
            if ((string) $ex->getCode() === '23000') {
                Response::error('يوجد إصدار مسجّل مسبقًا بنفس الاسم ورقم البناء.', 'DUPLICATE_RELEASE', 409);
            }
            throw $ex;
        }

        (new AuditLogger($this->database))->log(
            (int) ($actor['id'] ?? 0) ?: null,
            null,
            'android_release_created',
            'android_app_releases',
            null,
            null,
            ['version_name' => $versionName, 'build_number' => $buildNumber, 'update_type' => $updateType, 'set_as_current' => $setAsCurrent === 1]
        );
        return $this->listReleases($actor);
    }

    /** تعطيل أو تفعيل إصدار محدد في سجل الإصدارات. */
    public function toggleRelease(array $actor, int $releaseId): array
    {
        $this->assertManage($actor);
        if (!$this->database->hasTable('android_app_releases')) {
            Response::error('جدول سجل الإصدارات غير متاح بعد.', 'MIGRATION_REQUIRED', 409);
        }
        $pdo = $this->database->pdo();
        $stmt = $pdo->prepare('SELECT * FROM android_app_releases WHERE id = :id LIMIT 1');
        $stmt->execute(['id' => $releaseId]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!is_array($row)) {
            Response::error('الإصدار غير موجود.', 'NOT_FOUND', 404);
        }
        $newDisabled = (int) ($row['is_disabled'] ?? 0) === 1 ? 0 : 1;
        $pdo->prepare('UPDATE android_app_releases SET is_disabled = :d WHERE id = :id')
            ->execute(['d' => $newDisabled, 'id' => $releaseId]);
        if ((int) ($row['is_current'] ?? 0) === 1 && $this->database->hasColumn('android_app_versions', 'is_disabled')) {
            $pdo->prepare('UPDATE android_app_versions SET is_disabled = :d, updated_by = :u WHERE id = 1')
                ->execute(['d' => $newDisabled, 'u' => (int) ($actor['id'] ?? 0) ?: null]);
        }
        (new AuditLogger($this->database))->log(
            (int) ($actor['id'] ?? 0) ?: null,
            null,
            'android_release_toggled',
            'android_app_releases',
            $releaseId,
            ['is_disabled' => (int) ($row['is_disabled'] ?? 0)],
            ['is_disabled' => $newDisabled, 'version_name' => (string) $row['version_name']]
        );
        return $this->listReleases($actor);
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
            'latest_build_number' => max(1, (int) ($row['latest_build_number'] ?? 1)),
            'min_supported_version' => (string) ($row['min_supported_version'] ?? '1.0.0'),
            'min_build_number' => max(1, (int) ($row['min_build_number'] ?? 1)),
            'update_type' => (string) ($row['update_type'] ?? 'none'),
            'update_message' => (string) ($row['update_message'] ?? ''),
            'update_url' => (string) ($row['update_url'] ?? ''),
            'apk_sha256' => (string) ($row['apk_sha256'] ?? ''),
            'apk_signer_sha256' => (string) ($row['apk_signer_sha256'] ?? ''),
            'release_notes' => (string) ($row['release_notes'] ?? ''),
            'published_at' => $row['published_at'] ?? null,
            'is_disabled' => (int) ($row['is_disabled'] ?? 0) === 1,
            'updated_at' => $row['updated_at'] ?? null,
        ];
    }

    private function normalizeVersion(mixed $value): string
    {
        $version = preg_replace('/[^0-9.]/', '', (string) $value);
        $version = trim((string) $version, '.');
        return $version === '' ? '1.0.0' : mb_substr($version, 0, 32);
    }

    private function sha256(mixed $value): string
    {
        $clean = strtolower(preg_replace('/[^0-9a-fA-F]/', '', (string) $value) ?? '');
        return strlen($clean) === 64 ? $clean : '';
    }

    private function signerHash(mixed $value): string
    {
        $clean = strtoupper(preg_replace('/[^0-9a-fA-F:]/', '', (string) $value) ?? '');
        return mb_substr($clean, 0, 96);
    }

    private function nullableDate(mixed $value): ?string
    {
        $raw = trim((string) $value);
        if ($raw === '') {
            return null;
        }
        $ts = strtotime($raw);
        return $ts === false ? null : date('Y-m-d H:i:s', $ts);
    }

    private function strictHttpsUrl(mixed $value): string
    {
        $url = trim((string) $value);
        if ($url === '' || filter_var($url, FILTER_VALIDATE_URL) === false) {
            return '';
        }
        $scheme = strtolower((string) (parse_url($url, PHP_URL_SCHEME) ?? ''));
        return $scheme === 'https' ? mb_substr($url, 0, 255) : '';
    }

    private function bool(mixed $value, int $default): int
    {
        if ($value === null || $value === '') {
            return $default;
        }
        return filter_var($value, FILTER_VALIDATE_BOOLEAN, FILTER_NULL_ON_FAILURE) === true ? 1 : 0;
    }

    private function ensureTable(): void
    {
        $this->database->pdo()->exec("CREATE TABLE IF NOT EXISTS android_app_versions (
            id TINYINT UNSIGNED NOT NULL PRIMARY KEY,
            latest_version VARCHAR(32) NOT NULL DEFAULT '1.0.0',
            latest_build_number INT UNSIGNED NOT NULL DEFAULT 1,
            min_supported_version VARCHAR(32) NOT NULL DEFAULT '1.0.0',
            min_build_number INT UNSIGNED NOT NULL DEFAULT 1,
            update_type ENUM('none','optional','forced') NOT NULL DEFAULT 'none',
            update_message VARCHAR(600) NOT NULL DEFAULT '',
            update_url VARCHAR(255) NOT NULL DEFAULT '',
            apk_sha256 VARCHAR(64) NOT NULL DEFAULT '',
            apk_signer_sha256 VARCHAR(96) NOT NULL DEFAULT '',
            release_notes TEXT NULL,
            published_at DATETIME NULL,
            is_disabled TINYINT(1) NOT NULL DEFAULT 0,
            updated_by BIGINT UNSIGNED NULL,
            updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci");
        $this->database->pdo()->exec('INSERT IGNORE INTO android_app_versions (id) VALUES (1)');
    }

    private function assertManage(array $actor): void
    {
        if (!in_array('manage_app_versions', $actor['permissions'] ?? [], true)
            && !in_array('manage_android_app', $actor['permissions'] ?? [], true)
            && !in_array('manage_settings', $actor['permissions'] ?? [], true)
            && !in_array('super_admin', $actor['roles'] ?? [], true)) {
            Response::error('لا تملك صلاحية إدارة إصدارات تطبيق Android.', 'FORBIDDEN', 403);
        }
    }
}
