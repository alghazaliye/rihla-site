<?php
declare(strict_types=1);

namespace App\Includes;

use App\Classes\Database;
use PDO;

/**
 * استقبال أخطاء تطبيق Android وإدارتها. يستقبل تقارير من التطبيق (مستخدم مسجّل أو زائر)،
 * ويوفّر قائمة إدارية + إحصائيات + تغيير الحالة. يتجاهل البيانات الحساسة (كلمات مرور/رموز/جوايز).
 */
final class AndroidErrorReportService
{
    public const STATUSES = ['new', 'reviewing', 'fixed', 'unreproducible'];

    /** أنماط بيانات حسّاسة تُستبعد من حقل التفاصيل قبل التخزين. */
    private const SENSITIVE_KEYS = ['password', 'pass', 'token', 'access_token', 'refresh_token', 'authorization',
        'secret', 'otp', 'code', 'passport_number', 'card', 'cvv', 'pin'];

    public function __construct(private Database $database)
    {
        // تُنشأ الجداول عبر الترحيل؛ لا نكرّر فحص المخطط في كل طلب API.
        if (($GLOBALS['appConfig']['schema_bootstrap'] ?? false) === true) {
            $this->ensureTable();
        }
    }

    /**
     * استقبال تقرير خطأ من التطبيق. لا يتطلب مصادقة إلزامية (قد يفشل التطبيق قبل الدخول)،
     * لكن يربط التقرير بالمستخدم إن كان مسجّلًا.
     */
    public function report(?array $actor, array $input): array
    {
        $message = $this->optionalText($input['message'] ?? null, 1000);
        if ($message === '') Response::error('نص الخطأ مطلوب.', 'VALIDATION_ERROR', 422);

        $occurredAt = $this->datetime($input['occurred_at'] ?? null);
        $details = $this->sanitizeDetails($input['details'] ?? $input['details_json'] ?? null);
        $data = [
            'user_id' => isset($actor['id']) ? (int) $actor['id'] : null,
            'occurred_at' => $occurredAt,
            'device_type' => $this->optionalText($input['device_type'] ?? null, 60),
            'device_model' => $this->optionalText($input['device_model'] ?? null, 120),
            'os_version' => $this->optionalText($input['os_version'] ?? null, 60),
            'app_version' => preg_replace('/[^0-9.]/', '', (string) ($input['app_version'] ?? '')) ?: '',
            'screen' => $this->optionalText($input['screen'] ?? null, 160),
            'operation' => $this->optionalText($input['operation'] ?? null, 160),
            'error_code' => $this->optionalText($input['error_code'] ?? null, 64),
            'message' => $message,
            'details_json' => $details,
        ];
        $data['app_version'] = mb_substr((string) $data['app_version'], 0, 32);
        $this->database->pdo()->prepare(
            'INSERT INTO android_app_error_reports (user_id, occurred_at, device_type, device_model, os_version, app_version,
             screen, operation, error_code, message, details_json, status)
             VALUES (:user_id, :occurred_at, :device_type, :device_model, :os_version, :app_version,
             :screen, :operation, :error_code, :message, :details_json, \'new\')'
        )->execute($data);
        $id = (int) $this->database->pdo()->lastInsertId();
        return ['id' => $id, 'status' => 'new', 'received_at' => date('c')];
    }

    /**
     * قائمة التقارير (إداري).
     * @param array{status?:string,app_version?:string,user_id?:int,page?:int,per_page?:int} $filters
     */
    public function list(array $actor, array $filters = []): array
    {
        $this->assertManage($actor);
        $where = [];
        $params = [];
        $status = (string) ($filters['status'] ?? '');
        if (in_array($status, self::STATUSES, true)) { $where[] = 'r.status = :status'; $params['status'] = $status; }
        if (!empty($filters['app_version'])) { $where[] = 'r.app_version = :app_version'; $params['app_version'] = (string) $filters['app_version']; }
        if (!empty($filters['user_id'])) { $where[] = 'r.user_id = :user_id'; $params['user_id'] = (int) $filters['user_id']; }
        $search = trim((string) ($filters['search'] ?? ''));
        if ($search !== '') {
            $like = '%' . mb_substr($search, 0, 120) . '%';
            $where[] = '(r.message LIKE :q1 OR r.screen LIKE :q2 OR r.operation LIKE :q3 OR r.error_code LIKE :q4 OR r.device_model LIKE :q5)';
            $params['q1'] = $like;
            $params['q2'] = $like;
            $params['q3'] = $like;
            $params['q4'] = $like;
            $params['q5'] = $like;
        }
        $sql = 'SELECT r.*, u.full_name AS user_name, u.email AS user_email FROM android_app_error_reports r LEFT JOIN users u ON u.id = r.user_id';
        if ($where !== []) $sql .= ' WHERE ' . implode(' AND ', $where);
        $perPage = max(1, min(100, (int) ($filters['per_page'] ?? 25)));
        $page = max(1, (int) ($filters['page'] ?? 1));
        $countStatement = $this->database->pdo()->prepare(str_replace('SELECT r.*, u.full_name AS user_name, u.email AS user_email', 'SELECT COUNT(*)', $sql));
        $countStatement->execute($params);
        $total = (int) $countStatement->fetchColumn();
        $sql .= ' ORDER BY r.created_at DESC, r.id DESC LIMIT ' . $perPage . ' OFFSET ' . (($page - 1) * $perPage);
        $statement = $this->database->pdo()->prepare($sql);
        $statement->execute($params);
        $rows = array_map([$this, 'present'], $statement->fetchAll(PDO::FETCH_ASSOC));
        return ['items' => $rows, 'total' => $total, 'page' => $page, 'per_page' => $perPage];
    }

    public function updateStatus(array $actor, int $id, string $status): array
    {
        $this->assertManage($actor);
        if (!in_array($status, self::STATUSES, true)) Response::error('حالة غير صالحة.', 'VALIDATION_ERROR', 422);
        $statement = $this->database->pdo()->prepare('SELECT * FROM android_app_error_reports WHERE id = :id');
        $statement->execute(['id' => $id]);
        $existing = $statement->fetch(PDO::FETCH_ASSOC);
        if (!is_array($existing)) Response::error('التقرير غير موجود.', 'NOT_FOUND', 404);
        $this->database->pdo()->prepare(
            'UPDATE android_app_error_reports SET status = :status, reviewed_by = :reviewed_by, reviewed_at = NOW() WHERE id = :id'
        )->execute(['status' => $status, 'reviewed_by' => (int) $actor['id'], 'id' => $id]);
        (new AuditLogger($this->database))->log((int) $actor['id'], null, 'android_error_status_updated', 'android_app_error', $id, ['status' => $existing['status']], ['status' => $status]);
        $statement->execute(['id' => $id]);
        return $this->present($statement->fetch(PDO::FETCH_ASSOC) ?: []);
    }

    /** إحصائيات التقارير: الإجماليات حسب الحالة + أكثر الإصدارات إبلاغًا. */
    public function stats(array $actor): array
    {
        $this->assertManage($actor);
        $pdo = $this->database->pdo();
        $byStatus = [];
        foreach ($pdo->query('SELECT status, COUNT(*) AS total FROM android_app_error_reports GROUP BY status')->fetchAll(PDO::FETCH_ASSOC) as $row) {
            $byStatus[(string) $row['status']] = (int) $row['total'];
        }
        foreach (self::STATUSES as $status) $byStatus[$status] ??= 0;
        $total = array_sum($byStatus);
        $byVersion = $pdo->query('SELECT app_version, COUNT(*) AS total FROM android_app_error_reports WHERE app_version <> \'\' GROUP BY app_version ORDER BY total DESC LIMIT 10')->fetchAll(PDO::FETCH_ASSOC);
        $recent = (int) $pdo->query('SELECT COUNT(*) FROM android_app_error_reports WHERE created_at >= DATE_SUB(NOW(), INTERVAL 7 DAY)')->fetchColumn();
        return [
            'total' => $total,
            'by_status' => $byStatus,
            'last_7_days' => $recent,
            'by_version' => array_map(static fn ($r) => ['app_version' => (string) $r['app_version'], 'total' => (int) $r['total']], $byVersion),
        ];
    }

    /** @return array<string, mixed> */
    private function present(array $row): array
    {
        if ($row === []) return [];
        $row['id'] = (int) $row['id'];
        $row['user_id'] = $row['user_id'] === null ? null : (int) $row['user_id'];
        $row['details'] = ($row['details_json'] ?? null) !== null && $row['details_json'] !== '' ? (json_decode((string) $row['details_json'], true) ?: null) : null;
        unset($row['details_json']);
        return $row;
    }

    /** استبعاد البيانات الحساسة من التفاصيل قبل التخزين. */
    private function sanitizeDetails(mixed $details): ?string
    {
        if ($details === null || $details === '') return null;
        if (is_string($details)) {
            $decoded = json_decode($details, true);
            if (!is_array($decoded)) return null;
            $details = $decoded;
        }
        if (!is_array($details)) return null;
        $clean = $this->scrub($details);
        $encoded = json_encode($clean, JSON_UNESCAPED_UNICODE);
        if ($encoded === false) return null;
        return mb_substr($encoded, 0, 8000);
    }

    /** @param array<string, mixed> $data @return array<string, mixed> */
    private function scrub(array $data): array
    {
        $clean = [];
        foreach ($data as $key => $value) {
            $lowerKey = strtolower((string) $key);
            $sensitive = false;
            foreach (self::SENSITIVE_KEYS as $needle) {
                if (str_contains($lowerKey, $needle)) { $sensitive = true; break; }
            }
            if ($sensitive) { $clean[$key] = '[محجوب]'; continue; }
            $clean[$key] = is_array($value) ? $this->scrub($value) : (is_scalar($value) ? mb_substr((string) $value, 0, 1000) : null);
        }
        return $clean;
    }

    private function datetime(mixed $value): string
    {
        $raw = trim((string) $value);
        if ($raw === '') return date('Y-m-d H:i:s');
        $timestamp = strtotime($raw);
        return $timestamp === false ? date('Y-m-d H:i:s') : date('Y-m-d H:i:s', $timestamp);
    }

    /** نص اختياري: يُعيد '' عند الفراغ بدل رمي استثناء، مع قصر الطول على الحد الأقصى. */
    private function optionalText(mixed $value, int $maxLength): string
    {
        $text = trim(preg_replace('/\s+/u', ' ', (string) $value) ?? '');
        return mb_strlen($text) > $maxLength ? mb_substr($text, 0, $maxLength) : $text;
    }

    private function ensureTable(): void
    {
        $this->database->pdo()->exec("CREATE TABLE IF NOT EXISTS android_app_error_reports (
            id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
            user_id BIGINT UNSIGNED NULL,
            occurred_at DATETIME NOT NULL,
            device_type VARCHAR(60) NOT NULL DEFAULT '',
            device_model VARCHAR(120) NOT NULL DEFAULT '',
            os_version VARCHAR(60) NOT NULL DEFAULT '',
            app_version VARCHAR(32) NOT NULL DEFAULT '',
            screen VARCHAR(160) NOT NULL DEFAULT '',
            operation VARCHAR(160) NOT NULL DEFAULT '',
            error_code VARCHAR(64) NOT NULL DEFAULT '',
            message VARCHAR(1000) NOT NULL DEFAULT '',
            details_json TEXT NULL,
            status ENUM('new','reviewing','fixed','unreproducible') NOT NULL DEFAULT 'new',
            reviewed_by BIGINT UNSIGNED NULL,
            reviewed_at DATETIME NULL,
            created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
            KEY idx_aer_status (status, created_at),
            KEY idx_aer_version (app_version)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci");
    }

    private function assertManage(array $actor): void
    {
        if (!in_array('manage_android_app', $actor['permissions'] ?? [], true)
            && !in_array('manage_error_reports', $actor['permissions'] ?? [], true)
            && !in_array('manage_settings', $actor['permissions'] ?? [], true)
            && !in_array('super_admin', $actor['roles'] ?? [], true)) {
            Response::error('لا تملك صلاحية إدارة تقارير أخطاء التطبيق.', 'FORBIDDEN', 403);
        }
    }
}
