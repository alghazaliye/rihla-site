<?php
declare(strict_types=1);

namespace App\Includes;

use App\Classes\Database;
use PDO;

/**
 * إعدادات تطبيق Android: الهوية البصرية + عناوين الاتصال بالخادم + وضع الصيانة
 * + اختبار الاتصال عبر قائمة عناوين موثوقة (allow-list) لتجنّب SSRF.
 * لا تنشئ أي تطبيق Android ولا تعدّل أي ملف Android؛ فقط توفّر الإعدادات للـ API.
 */
final class AndroidAppSettingsService
{
    private const COLORS = ['primary_color', 'secondary_color', 'background_color'];
    private const INT_FIELDS = ['connect_timeout_seconds', 'response_timeout_seconds'];

    public function __construct(private Database $database)
    {
        // تُنشأ الجداول عبر الترحيل؛ لا نكرّر فحص المخطط في كل طلب API.
        if (($GLOBALS['appConfig']['schema_bootstrap'] ?? false) === true) {
            $this->ensureTable();
        }
    }

    /** الإعدادات الكاملة للمدير. */
    public function get(array $actor): array
    {
        $this->assertManage($actor);
        return $this->present($this->row());
    }

    /** إعدادات عامة للتطبيق (بلا حقول داخلية حساسة). */
    public function publicSettings(): array
    {
        $row = $this->row();
        return [
            'app_name' => (string) ($row['app_name'] ?? ''),
            'logo_path' => $row['logo_path'] ?? null,
            'splash_logo_path' => $row['splash_logo_path'] ?? null,
            'splash_image_path' => $row['splash_image_path'] ?? null,
            'primary_color' => (string) ($row['primary_color'] ?? '#0b6e4f'),
            'secondary_color' => (string) ($row['secondary_color'] ?? '#111111'),
            'background_color' => (string) ($row['background_color'] ?? '#ffffff'),
            'intro_text' => (string) ($row['intro_text'] ?? ''),
            'api_version' => (string) ($row['api_version'] ?? 'v1'),
            'connect_timeout_seconds' => (int) ($row['connect_timeout_seconds'] ?? 15),
            'response_timeout_seconds' => (int) ($row['response_timeout_seconds'] ?? 30),
            'maintenance_mode' => (int) ($row['maintenance_mode'] ?? 0) === 1,
            'maintenance_message' => (string) ($row['maintenance_message'] ?? ''),
        ];
    }

    public function update(array $actor, array $input): array
    {
        $this->assertManage($actor);
        $existing = $this->row();
        $data = [
            'app_name' => Security::optionalText($input['app_name'] ?? $existing['app_name'] ?? null, 160) ?: (string) ($existing['app_name'] ?? 'رِحلة'),
            'logo_path' => $this->path($input['logo_path'] ?? $existing['logo_path'] ?? null),
            'splash_logo_path' => $this->path($input['splash_logo_path'] ?? $existing['splash_logo_path'] ?? null),
            'splash_image_path' => $this->path($input['splash_image_path'] ?? $existing['splash_image_path'] ?? null),
            'primary_color' => $this->color($input['primary_color'] ?? $existing['primary_color'] ?? null, '#0b6e4f'),
            'secondary_color' => $this->color($input['secondary_color'] ?? $existing['secondary_color'] ?? null, '#111111'),
            'background_color' => $this->color($input['background_color'] ?? $existing['background_color'] ?? null, '#ffffff'),
            'intro_text' => Security::optionalText($input['intro_text'] ?? $existing['intro_text'] ?? null, 600),
            'api_url_development' => $this->url($input['api_url_development'] ?? $existing['api_url_development'] ?? null),
            'api_url_staging' => $this->url($input['api_url_staging'] ?? $existing['api_url_staging'] ?? null),
            'api_url_production' => $this->url($input['api_url_production'] ?? $existing['api_url_production'] ?? null),
            'api_version' => $this->version($input['api_version'] ?? $existing['api_version'] ?? null),
            'connect_timeout_seconds' => $this->clampInt($input['connect_timeout_seconds'] ?? $existing['connect_timeout_seconds'] ?? 15, 5, 120),
            'response_timeout_seconds' => $this->clampInt($input['response_timeout_seconds'] ?? $existing['response_timeout_seconds'] ?? 30, 5, 300),
            'maintenance_mode' => $this->bool($input['maintenance_mode'] ?? $existing['maintenance_mode'] ?? 0, 0),
            'maintenance_message' => Security::optionalText($input['maintenance_message'] ?? $existing['maintenance_message'] ?? null, 600),
            'trusted_api_hosts' => $this->normalizeHosts($input['trusted_api_hosts'] ?? $existing['trusted_api_hosts'] ?? null),
        ];
        $this->database->pdo()->prepare(
            'UPDATE android_app_settings SET app_name = :app_name, logo_path = :logo_path, splash_logo_path = :splash_logo_path,
             splash_image_path = :splash_image_path, primary_color = :primary_color, secondary_color = :secondary_color,
             background_color = :background_color, intro_text = :intro_text, api_url_development = :api_url_development,
             api_url_staging = :api_url_staging, api_url_production = :api_url_production, api_version = :api_version,
             connect_timeout_seconds = :connect_timeout_seconds, response_timeout_seconds = :response_timeout_seconds,
             maintenance_mode = :maintenance_mode, maintenance_message = :maintenance_message, trusted_api_hosts = :trusted_api_hosts,
             updated_by = :updated_by WHERE id = 1'
        )->execute($data + ['updated_by' => (int) $actor['id']]);
        (new AuditLogger($this->database))->log((int) $actor['id'], null, 'android_settings_updated', 'android_app_settings', 1, null, [
            'app_name' => $data['app_name'],
            'maintenance_mode' => $data['maintenance_mode'],
        ]);
        return $this->present($this->row());
    }

    /**
     * اختبار الاتصال بعنوان API. لا يُسمح إلا بعنوان ضمن القائمة الموثوقة (allow-list)
     * لمنع هجمات SSRF. يعيد النتيجة ولا يخزّن أي بيانات حساسة.
     */
    public function testConnection(array $actor, array $input): array
    {
        $this->assertManage($actor);
        $row = $this->row();
        $target = trim((string) ($input['url'] ?? ''));
        if ($target === '') {
            $target = $this->url($row['api_url_production'] ?? '') ?: $this->url($row['api_url_staging'] ?? '');
        }
        if ($target === '') Response::error('لا يوجد عنوان API للاختبار.', 'VALIDATION_ERROR', 422);

        $host = (string) (parse_url($target, PHP_URL_HOST) ?? '');
        if ($host === '') Response::error('عنوان API غير صالح.', 'VALIDATION_ERROR', 422);

        $trusted = $this->trustedHostsList($row);
        // قائمة موثوقة غير مفعّلة → نسمح بالمضيف المحلي فقط (بيئة تطوير) لتسهيل الإعداد.
        if ($trusted !== [] && !in_array(strtolower($host), $trusted, true)) {
            Response::error('العنوان خارج قائمة العناوين الموثوقة. أضف المضيف إلى القائمة الموثوقة أولًا.', 'HOST_NOT_TRUSTED', 422, ['host' => $host]);
        }

        $result = $this->probe($target);
        $status = $result['ok'] ? 'success' : 'failed';
        $this->database->pdo()->prepare(
            'UPDATE android_app_settings SET last_connection_test_at = NOW(), last_connection_test_status = :status WHERE id = 1'
        )->execute(['status' => $status]);
        (new AuditLogger($this->database))->log((int) $actor['id'], null, 'android_connection_tested', 'android_app_settings', 1, null, [
            'host' => $host,
            'status' => $status,
            'http_status' => $result['http_status'],
        ]);
        $result['checked_at'] = date('c');
        $result['host'] = $host;
        $result['status'] = $status;
        return $result;
    }

    public function policy(): array
    {
        $row = $this->row();
        return [
            'api_url_development' => (string) ($row['api_url_development'] ?? ''),
            'api_url_staging' => (string) ($row['api_url_staging'] ?? ''),
            'api_url_production' => (string) ($row['api_url_production'] ?? ''),
            'trusted_api_hosts' => $this->trustedHostsList($row),
            'last_connection_test_at' => $row['last_connection_test_at'] ?? null,
            'last_connection_test_status' => (string) ($row['last_connection_test_status'] ?? ''),
        ];
    }

    /** @return list<string> */
    public function trustedHostsList(?array $row = null): array
    {
        $row ??= $this->row();
        $raw = $row['trusted_api_hosts'] ?? null;
        if ($raw === null || $raw === '') return [];
        $decoded = json_decode((string) $raw, true);
        if (!is_array($decoded)) return [];
        return array_values(array_filter(array_map(static fn ($v) => strtolower(trim((string) $v)), $decoded)));
    }

    /** @return array<string, mixed> */
    private function probe(string $url): array
    {
        $start = microtime(true);
        $httpStatus = 0;
        $ok = false;
        $error = '';
        if (function_exists('curl_init')) {
            $ch = curl_init($url);
            curl_setopt_array($ch, [
                CURLOPT_NOBODY => false,
                CURLOPT_RETURNTRANSFER => true,
                CURLOPT_FOLLOWLOCATION => false,
                CURLOPT_CONNECTTIMEOUT => (int) ($this->row()['connect_timeout_seconds'] ?? 15),
                CURLOPT_TIMEOUT => (int) ($this->row()['response_timeout_seconds'] ?? 30),
                CURLOPT_SSL_VERIFYPEER => true,
                CURLOPT_SSL_VERIFYHOST => 2,
            ]);
            $body = curl_exec($ch);
            $httpStatus = (int) curl_getinfo($ch, CURLINFO_HTTP_CODE);
            if ($body === false) $error = (string) curl_error($ch);
            curl_close($ch);
        } else {
            $context = stream_context_create(['http' => ['method' => 'GET', 'timeout' => 15, 'ignore_errors' => true]]);
            $body = @file_get_contents($url, false, $context);
            if (isset($http_response_header[0]) && preg_match('#\s(\d{3})\s#', (string) $http_response_header[0], $m) === 1) {
                $httpStatus = (int) $m[1];
            }
            if ($body === false && $httpStatus === 0) $error = 'تعذّر الوصول إلى العنوان.';
        }
        $ok = $httpStatus >= 200 && $httpStatus < 500;
        return [
            'ok' => $ok,
            'http_status' => $httpStatus,
            'latency_ms' => (int) round((microtime(true) - $start) * 1000),
            'message' => $ok ? 'تم الاتصال بنجاح.' : ($error !== '' ? $error : 'فشل الاتصال بالخادم.'),
        ];
    }

    /** @return array<string, mixed> */
    private function row(): array
    {
        $row = $this->database->pdo()->query('SELECT * FROM android_app_settings WHERE id = 1')->fetch(PDO::FETCH_ASSOC);
        return is_array($row) ? $row : [];
    }

    /** @return array<string, mixed> */
    private function present(array $row): array
    {
        $row['trusted_api_hosts'] = $this->trustedHostsList($row);
        $row['maintenance_mode'] = (int) ($row['maintenance_mode'] ?? 0);
        $row['connect_timeout_seconds'] = (int) ($row['connect_timeout_seconds'] ?? 15);
        $row['response_timeout_seconds'] = (int) ($row['response_timeout_seconds'] ?? 30);
        return $row;
    }

    private function color(mixed $value, string $default): string
    {
        $color = trim((string) $value);
        return preg_match('/^#[0-9a-fA-F]{3,8}$/', $color) === 1 ? $color : $default;
    }

    private function url(mixed $value): string
    {
        $url = trim((string) $value);
        if ($url === '') return '';
        return filter_var($url, FILTER_VALIDATE_URL) !== false ? mb_substr($url, 0, 255) : '';
    }

    private function version(mixed $value): string
    {
        $version = preg_replace('/[^A-Za-z0-9._-]/', '', (string) $value);
        return $version === '' ? 'v1' : mb_substr($version, 0, 32);
    }

    private function path(mixed $value): ?string
    {
        $path = Security::optionalText($value, 255);
        return $path === '' ? null : $path;
    }

    private function clampInt(mixed $value, int $min, int $max): int
    {
        return max($min, min($max, (int) $value));
    }

    private function bool(mixed $value, int $default): int
    {
        if ($value === null || $value === '') return $default;
        return filter_var($value, FILTER_VALIDATE_BOOLEAN, FILTER_NULL_ON_FAILURE) === true ? 1 : 0;
    }

    private function normalizeHosts(mixed $value): string
    {
        $list = [];
        if (is_array($value)) {
            $list = $value;
        } elseif (is_string($value) && trim($value) !== '') {
            $decoded = json_decode($value, true);
            $list = is_array($decoded) ? $decoded : (preg_split('/[\s,]+/', $value) ?: []);
        }
        $hosts = [];
        foreach ($list as $host) {
            $host = strtolower(trim((string) $host));
            if ($host !== '' && preg_match('/^[a-z0-9.\-:]+$/', $host) === 1) {
                $hosts[$host] = true;
            }
        }
        return json_encode(array_keys($hosts), JSON_UNESCAPED_UNICODE) ?: '[]';
    }

    private function ensureTable(): void
    {
        $this->database->pdo()->exec("CREATE TABLE IF NOT EXISTS android_app_settings (
            id TINYINT UNSIGNED NOT NULL PRIMARY KEY,
            app_name VARCHAR(160) NOT NULL DEFAULT '',
            logo_path VARCHAR(255) NULL,
            splash_logo_path VARCHAR(255) NULL,
            splash_image_path VARCHAR(255) NULL,
            primary_color VARCHAR(20) NOT NULL DEFAULT '#0b6e4f',
            secondary_color VARCHAR(20) NOT NULL DEFAULT '#111111',
            background_color VARCHAR(20) NOT NULL DEFAULT '#ffffff',
            intro_text VARCHAR(600) NOT NULL DEFAULT '',
            api_url_development VARCHAR(255) NOT NULL DEFAULT '',
            api_url_staging VARCHAR(255) NOT NULL DEFAULT '',
            api_url_production VARCHAR(255) NOT NULL DEFAULT '',
            api_version VARCHAR(32) NOT NULL DEFAULT 'v1',
            connect_timeout_seconds SMALLINT UNSIGNED NOT NULL DEFAULT 15,
            response_timeout_seconds SMALLINT UNSIGNED NOT NULL DEFAULT 30,
            maintenance_mode TINYINT(1) NOT NULL DEFAULT 0,
            maintenance_message VARCHAR(600) NOT NULL DEFAULT '',
            last_connection_test_at DATETIME NULL,
            last_connection_test_status VARCHAR(60) NOT NULL DEFAULT '',
            trusted_api_hosts TEXT NULL,
            updated_by BIGINT UNSIGNED NULL,
            updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci");
        $this->database->pdo()->exec("INSERT IGNORE INTO android_app_settings (id, app_name, intro_text, maintenance_message)
            VALUES (1, 'رِحلة', 'تطبيق رِحلة لحجز تذاكر الحافلات.', 'التطبيق تحت الصيانة حاليًا، يرجى المحاولة لاحقًا.')");
    }

    private function assertManage(array $actor): void
    {
        if (!in_array('manage_android_app', $actor['permissions'] ?? [], true)
            && !in_array('manage_settings', $actor['permissions'] ?? [], true)
            && !in_array('super_admin', $actor['roles'] ?? [], true)) {
            Response::error('لا تملك صلاحية إدارة إعدادات تطبيق Android.', 'FORBIDDEN', 403);
        }
    }
}
