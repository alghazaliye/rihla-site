<?php
declare(strict_types=1);

namespace App\Includes;

use App\Classes\Database;
use PDO;

/**
 * المركز الموحّد لإعدادات تطبيق Android:
 * الهوية البصرية + المظهر + الاتصال الديناميكي الآمن (مستويان مع بديل) + وضع الصيانة
 * + سجل الإعدادات والتصنيف + سجل التغييرات والتراجع + رقم نسخة المزامنة (config_revision).
 * متوافق تدريجيًا مع قواعد البيانات القديمة والجديدة دون كسر أي ميزة قائمة.
 */
final class AndroidAppSettingsService
{
    private const DEFAULT_PRODUCTION_URL = 'https://hayyansaffer.mihosting.site/api/v1/';
    private const DEFAULT_PRODUCTION_HOST = 'hayyansaffer.mihosting.site';

    /** @var array<string, mixed> */
    private const SAFE_DEFAULTS = [
        'app_name' => 'هيّا نسافر',
        'app_description' => 'تطبيق هيّا نسافر لحجز تذاكر الحافلات والنقل البري.',
        'primary_color' => '#0B2D5D',
        'secondary_color' => '#007BFF',
        'background_color' => '#FFFFFF',
        'intro_text' => 'تطبيق هيّا نسافر لحجز تذاكر الحافلات والنقل البري.',
        'default_language' => 'ar',
        'dark_mode_policy' => 'user_choice',
        'font_family' => 'default',
        'force_direction' => 'auto',
        'allow_guest_browsing' => 1,
        'push_notifications_enabled' => 1,
        'show_support_contact' => 1,
        'price_show_fees' => 1,
        'price_show_discounts' => 1,
        'price_show_taxes' => 0,
        'seat_map_style' => 'compact',
        'seat_map_template' => 'web_like',
        'seat_map_orientation' => 'portrait',
        'seat_map_show_legend' => 1,
        'seat_map_show_prices' => 1,
        'seat_map_show_gender' => 1,
        'seat_map_show_vehicle_shell' => 0,
        'seat_map_max_columns' => 4,
        'seat_numbering_visible' => 1,
        'seat_numbering_format' => 'arabic',
        'seat_numbering_prefix' => '',
        'seat_numbering_start' => 1,
        'seat_numbering_order' => 'row_major',
        'seat_numbering_show_row_label' => 0,
        'connect_timeout_seconds' => 15,
        'response_timeout_seconds' => 30,
        'retry_max_attempts' => 1,
        'sync_interval_minutes' => 15,
        'maintenance_mode' => 0,
        'maintenance_message' => 'التطبيق تحت الصيانة حاليًا، يرجى المحاولة لاحقًا.',
        'splash_display_policy' => 'every_launch',
        'splash_max_total_ms' => 8000,
        'splash_allow_skip' => 1,
        'splash_bg_color' => '#0B2D5D',
        'splash_scale_mode' => 'cover',
        'splash_focal_point' => 'center',
        'splash_show_logo' => 1,
        'splash_show_text' => 1,
        'splash_show_loader' => 1,
        'splash_transition_type' => 'fade',
    ];

    /** @var list<string> */
    private const EDITABLE_COLUMNS = [
        'app_name', 'app_description', 'logo_path', 'splash_logo_path', 'splash_image_path',
        'splash_display_policy', 'splash_max_total_ms', 'splash_allow_skip', 'splash_bg_color',
        'splash_scale_mode', 'splash_focal_point', 'splash_show_logo', 'splash_show_text',
        'splash_show_loader', 'splash_transition_type',
        'primary_color', 'secondary_color', 'background_color',
        'dark_mode_policy', 'font_family', 'force_direction', 'intro_text',
        'support_email', 'support_phone', 'privacy_url', 'terms_url', 'play_store_url',
        'default_language', 'allow_guest_browsing', 'push_notifications_enabled', 'show_support_contact',
        'price_show_fees', 'price_show_discounts', 'price_show_taxes',
        'seat_map_style', 'seat_map_template', 'seat_map_orientation',
        'seat_map_show_legend', 'seat_map_show_prices', 'seat_map_show_gender',
        'seat_map_show_vehicle_shell', 'seat_map_max_columns',
        'seat_numbering_visible', 'seat_numbering_format', 'seat_numbering_prefix',
        'seat_numbering_start', 'seat_numbering_order', 'seat_numbering_show_row_label',
        'active_env', 'api_url_development', 'api_url_staging', 'api_url_production', 'api_url_fallback',
        'api_version', 'connect_timeout_seconds', 'response_timeout_seconds',
        'retry_max_attempts', 'sync_interval_minutes',
        'maintenance_mode', 'maintenance_message', 'trusted_api_hosts',
    ];

    /** @var list<string> */
    private const OPTIONAL_COLUMNS = [
        'config_revision', 'active_env', 'api_url_fallback', 'retry_max_attempts', 'sync_interval_minutes',
        'app_description', 'dark_mode_policy', 'font_family', 'force_direction',
        'price_show_fees', 'price_show_discounts', 'price_show_taxes',
        'last_connection_test_latency_ms', 'last_connection_test_http_code', 'last_connection_test_message',
        'last_client_sync_at', 'last_config_updated_at',
        'splash_display_policy', 'splash_max_total_ms', 'splash_allow_skip', 'splash_bg_color',
        'splash_scale_mode', 'splash_focal_point', 'splash_show_logo', 'splash_show_text',
        'splash_show_loader', 'splash_transition_type',
    ];

    /** @var list<string> */
    private const CONNECTION_COLUMNS = [
        'active_env', 'api_url_development', 'api_url_staging', 'api_url_production',
        'api_url_fallback', 'trusted_api_hosts', 'api_version',
        'connect_timeout_seconds', 'response_timeout_seconds', 'retry_max_attempts', 'sync_interval_minutes',
    ];

    public function __construct(private Database $database)
    {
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

    /** إعدادات عامة للتطبيق (بلا أسرار أو مفاتيح داخلية). */
    public function publicSettings(): array
    {
        $row = $this->row();
        $activeEnv = $this->activeEnv($row['active_env'] ?? 'production');
        $prodUrl = $this->strictHttpsUrl($row['api_url_production'] ?? '');
        $stagingUrl = $this->strictHttpsUrl($row['api_url_staging'] ?? '');
        $fallbackUrl = $this->strictHttpsUrl($row['api_url_fallback'] ?? '');

        return [
            'config_revision' => max(1, (int) ($row['config_revision'] ?? 1)),
            'last_config_updated_at' => (string) ($row['last_config_updated_at'] ?? $row['updated_at'] ?? ''),
            'app_name' => (string) ($row['app_name'] ?? ''),
            'app_description' => (string) ($row['app_description'] ?? ''),
            'logo_path' => $row['logo_path'] ?? null,
            'splash_logo_path' => $row['splash_logo_path'] ?? null,
            'splash_image_path' => $row['splash_image_path'] ?? null,
            'splash_policy' => $this->splashPolicyArray($row),
            'primary_color' => (string) ($row['primary_color'] ?? '#0B2D5D'),
            'secondary_color' => (string) ($row['secondary_color'] ?? '#007BFF'),
            'background_color' => (string) ($row['background_color'] ?? '#FFFFFF'),
            'dark_mode_policy' => $this->darkModePolicy($row['dark_mode_policy'] ?? 'user_choice'),
            'font_family' => $this->fontFamily($row['font_family'] ?? 'default'),
            'force_direction' => $this->forceDirection($row['force_direction'] ?? 'auto'),
            'intro_text' => (string) ($row['intro_text'] ?? ''),
            'support_email' => (string) ($row['support_email'] ?? ''),
            'support_phone' => (string) ($row['support_phone'] ?? ''),
            'privacy_url' => $this->safeUrl($row['privacy_url'] ?? ''),
            'terms_url' => $this->safeUrl($row['terms_url'] ?? ''),
            'play_store_url' => $this->safeUrl($row['play_store_url'] ?? ''),
            'default_language' => $this->language($row['default_language'] ?? 'ar'),
            'allow_guest_browsing' => (int) ($row['allow_guest_browsing'] ?? 1) === 1,
            'push_notifications_enabled' => (int) ($row['push_notifications_enabled'] ?? 1) === 1,
            'show_support_contact' => (int) ($row['show_support_contact'] ?? 1) === 1,
            'price_show_fees' => (int) ($row['price_show_fees'] ?? 1) === 1,
            'price_show_discounts' => (int) ($row['price_show_discounts'] ?? 1) === 1,
            'price_show_taxes' => (int) ($row['price_show_taxes'] ?? 0) === 1,
            'seat_map_style' => $this->seatMapStyle($row['seat_map_style'] ?? 'compact'),
            'seat_map_template' => $this->seatMapTemplate($row['seat_map_template'] ?? 'web_like'),
            'seat_map_orientation' => $this->seatMapOrientation($row['seat_map_orientation'] ?? 'portrait'),
            'seat_map_show_legend' => (int) ($row['seat_map_show_legend'] ?? 1) === 1,
            'seat_map_show_prices' => (int) ($row['seat_map_show_prices'] ?? 1) === 1,
            'seat_map_show_gender' => (int) ($row['seat_map_show_gender'] ?? 1) === 1,
            'seat_map_show_vehicle_shell' => (int) ($row['seat_map_show_vehicle_shell'] ?? 0) === 1,
            'seat_map_max_columns' => $this->clampInt($row['seat_map_max_columns'] ?? 4, 2, 6),
            'seat_numbering_visible' => (int) ($row['seat_numbering_visible'] ?? 1) === 1,
            'seat_numbering_format' => $this->seatNumberingFormat($row['seat_numbering_format'] ?? 'arabic'),
            'seat_numbering_prefix' => (string) ($row['seat_numbering_prefix'] ?? ''),
            'seat_numbering_start' => $this->clampInt($row['seat_numbering_start'] ?? 1, 1, 999),
            'seat_numbering_order' => $this->seatNumberingOrder($row['seat_numbering_order'] ?? 'row_major'),
            'seat_numbering_show_row_label' => (int) ($row['seat_numbering_show_row_label'] ?? 0) === 1,
            'active_env' => $activeEnv,
            'api_url_production' => $prodUrl,
            'api_url_staging' => $stagingUrl,
            'api_url_fallback' => $fallbackUrl,
            'trusted_api_hosts' => $this->effectiveTrustedHosts($row),
            'api_version' => (string) ($row['api_version'] ?? 'v1'),
            'connect_timeout_seconds' => $this->clampInt($row['connect_timeout_seconds'] ?? 15, 5, 120),
            'response_timeout_seconds' => $this->clampInt($row['response_timeout_seconds'] ?? 30, 5, 300),
            'retry_max_attempts' => $this->clampInt($row['retry_max_attempts'] ?? 1, 0, 3),
            'sync_interval_minutes' => $this->clampInt($row['sync_interval_minutes'] ?? 15, 1, 1440),
            'maintenance_mode' => (int) ($row['maintenance_mode'] ?? 0) === 1,
            'maintenance_message' => (string) ($row['maintenance_message'] ?? ''),
        ];
    }

    /**
     * حزمة المزامنة الموحّدة لتطبيق Android مع رقم النسخة (config_revision).
     * إن أرسل التطبيق `since_revision` مطابقًا للحالي تُعاد استجابة خفيفة `up_to_date = true`.
     *
     * @param array<string, mixed> $extras (version, sections, home_elements, registration, trip_display, trusted_device_policy)
     * @return array<string, mixed>
     */
    public function syncBundle(int $sinceRevision, array $extras = []): array
    {
        $settings = $this->publicSettings();
        $revision = (int) $settings['config_revision'];

        if ($this->hasCol('last_client_sync_at')) {
            try {
                $this->database->pdo()->exec('UPDATE android_app_settings SET last_client_sync_at = NOW() WHERE id = 1');
            } catch (\Throwable) {
                // تجاهل أخطاء تحديث وقت آخر مزامنة غير الحرجة
            }
        }

        $serverTime = (new \DateTimeImmutable('now', new \DateTimeZone('UTC')))->format('c');
        if ($sinceRevision > 0 && $sinceRevision === $revision) {
            return [
                'config_revision' => $revision,
                'up_to_date' => true,
                'sync_interval_minutes' => (int) $settings['sync_interval_minutes'],
                'server_time_utc' => $serverTime,
                'maintenance_mode' => (bool) $settings['maintenance_mode'],
                'maintenance_message' => (string) $settings['maintenance_message'],
            ];
        }

        return [
            'config_revision' => $revision,
            'up_to_date' => false,
            'sync_interval_minutes' => (int) $settings['sync_interval_minutes'],
            'last_config_updated_at' => (string) $settings['last_config_updated_at'],
            'server_time_utc' => $serverTime,
            'settings' => $settings,
            'version' => $extras['version'] ?? null,
            'sections' => $extras['sections'] ?? [],
            'home_elements' => $extras['home_elements'] ?? [],
            'media' => $extras['media'] ?? null,
            'splash_policy' => $settings['splash_policy'] ?? $this->splashPolicyArray($this->row()),
            'registration' => $extras['registration'] ?? null,
            'trip_display' => $extras['trip_display'] ?? null,
            'trusted_device_policy' => $extras['trusted_device_policy'] ?? null,
            'layouts' => $extras['layouts'] ?? [],
        ];
    }

    /** تحديث الإعدادات مع التحقق من الصلاحيات والأمان وتسجيل diff كامل وزيادة رقم النسخة. */
    public function update(array $actor, array $input): array
    {
        $this->assertManage($actor);
        $touchesConnection = false;
        foreach (self::CONNECTION_COLUMNS as $col) {
            if (array_key_exists($col, $input)) {
                $touchesConnection = true;
                break;
            }
        }
        if ($touchesConnection) {
            $this->assertManageConnection($actor);
        }

        $existing = $this->row();
        $data = $this->buildValidatedData($input, $existing);
        $this->persistData($data, (int) ($actor['id'] ?? 0));

        $oldSnapshot = [];
        $newSnapshot = [];
        foreach ($data as $k => $v) {
            $oldVal = $existing[$k] ?? null;
            if ((string) ($oldVal ?? '') !== (string) ($v ?? '')) {
                $oldSnapshot[$k] = $oldVal;
                $newSnapshot[$k] = $v;
            }
        }

        $reason = Security::optionalText($input['reason'] ?? null, 300);
        if ($newSnapshot !== []) {
            $auditMeta = $reason !== '' ? ['_reason' => $reason] : [];
            (new AuditLogger($this->database))->log(
                (int) ($actor['id'] ?? 0) ?: null,
                null,
                'android_settings_updated',
                'android_app_settings',
                1,
                $oldSnapshot,
                $newSnapshot + $auditMeta
            );
        }

        return $this->present($this->row());
    }

    /** إعادة ضبط الإعدادات البصرية والسلوكية الآمنة للقيم الافتراضية دون مساس روابط API أو مهلات الاتصال أو النطاقات الموثوقة. */
    public function resetDefaults(array $actor, string $reason = ''): array
    {
        $this->assertManage($actor);
        $existing = $this->row();
        $visualDefaults = array_diff_key(self::SAFE_DEFAULTS, array_flip(self::CONNECTION_COLUMNS));
        $merged = array_merge($existing, $visualDefaults);
        $data = $this->buildValidatedData($merged, $existing);
        $this->persistData($data, (int) ($actor['id'] ?? 0));

        $cleanReason = Security::optionalText($reason, 300);
        (new AuditLogger($this->database))->log(
            (int) ($actor['id'] ?? 0) ?: null,
            null,
            'android_settings_reset_defaults',
            'android_app_settings',
            1,
            $this->pickAuditFields($existing),
            $this->pickAuditFields($data) + ($cleanReason !== '' ? ['_reason' => $cleanReason] : [])
        );

        return $this->present($this->row());
    }

    /** @param array<string, mixed> $file @return array<string, mixed> */
    public function uploadImage(array $actor, string $slot, array $file): array
    {
        $this->assertManage($actor);
        $columns = [
            'logo' => 'logo_path',
            'splash_logo' => 'splash_logo_path',
            'splash_image' => 'splash_image_path',
        ];
        if (!isset($columns[$slot])) {
            Response::error('نوع صورة تطبيق Android غير صالح.', 'VALIDATION_ERROR', 422);
        }
        if (($file['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_OK || !is_uploaded_file((string) ($file['tmp_name'] ?? ''))) {
            Response::error('تعذر قراءة ملف الصورة المرفوع.', 'UPLOAD_ERROR', 422);
        }
        if ((int) ($file['size'] ?? 0) < 1 || (int) ($file['size'] ?? 0) > 8 * 1024 * 1024) {
            Response::error('حجم الصورة يجب أن يكون حتى 8 ميغابايت.', 'UPLOAD_SIZE', 422);
        }
        $originalName = strtolower((string) ($file['name'] ?? ''));
        if (preg_match('/\.(php|phtml|phar|php[0-9]*|cgi|pl|py|sh|exe|js|html?|svg)$/i', $originalName) === 1
            || preg_match('/\.(php|phtml|phar)\./i', $originalName) === 1) {
            Response::error('امتداد الملف مرفوض أمنيًا. استخدم JPG أو PNG أو WEBP فقط.', 'UPLOAD_TYPE', 422);
        }
        $tmp = (string) $file['tmp_name'];
        $finfoMime = '';
        if (class_exists('\finfo')) {
            $finfo = new \finfo(FILEINFO_MIME_TYPE);
            $finfoMime = (string) $finfo->file($tmp);
        }
        $image = @getimagesize($tmp);
        $imageMime = (string) ($image['mime'] ?? '');
        $mime = $finfoMime !== '' ? $finfoMime : $imageMime;
        $extensions = ['image/jpeg' => 'jpg', 'image/png' => 'png', 'image/webp' => 'webp'];
        if ($image === false || !isset($extensions[$mime]) || ($imageMime !== '' && $imageMime !== $mime)
            || (int) ($image[0] ?? 0) < 1 || (int) ($image[1] ?? 0) < 1
            || (int) ($image[0] ?? 0) > 6000 || (int) ($image[1] ?? 0) > 6000) {
            Response::error('استخدم صورة JPG أو PNG أو WEBP بأبعاد مناسبة.', 'UPLOAD_TYPE', 422);
        }
        $directory = dirname(__DIR__) . '/uploads/android';
        if (!is_dir($directory) && !mkdir($directory, 0755, true) && !is_dir($directory)) {
            Response::error('تعذر تجهيز مجلد صور تطبيق Android.', 'UPLOAD_STORAGE', 500);
        }
        $root = dirname(__DIR__) . '/uploads';
        $htaccess = $root . '/.htaccess';
        if (!file_exists($htaccess)) {
            @file_put_contents($htaccess, "Options -Indexes\n<FilesMatch \"\\.(php|phtml|phar|php[0-9]*|cgi|pl|py|sh|svg)$\">\nRequire all denied\n</FilesMatch>\n");
        }
        $relative = 'uploads/android/' . $slot . '_' . bin2hex(random_bytes(8)) . '.' . $extensions[$mime];
        $target = dirname(__DIR__) . '/' . $relative;
        if (!move_uploaded_file($tmp, $target)) {
            Response::error('تعذر حفظ صورة تطبيق Android.', 'UPLOAD_STORAGE', 500);
        }
        @chmod($target, 0644);

        $oldPath = $this->row()[$columns[$slot]] ?? null;
        $sets = ["{$columns[$slot]} = :path", 'updated_by = :updated_by'];
        if ($this->hasCol('config_revision')) {
            $sets[] = 'config_revision = config_revision + 1';
        }
        if ($this->hasCol('last_config_updated_at')) {
            $sets[] = 'last_config_updated_at = NOW()';
        }
        $this->database->pdo()->prepare('UPDATE android_app_settings SET ' . implode(', ', $sets) . ' WHERE id = 1')
            ->execute(['path' => $relative, 'updated_by' => (int) ($actor['id'] ?? 0)]);

        (new AuditLogger($this->database))->log(
            (int) ($actor['id'] ?? 0) ?: null,
            null,
            'android_app_image_uploaded',
            'android_app_settings',
            1,
            [$columns[$slot] => $oldPath],
            [$columns[$slot] => $relative, 'slot' => $slot]
        );
        return ['slot' => $slot, 'path' => $relative, 'settings' => $this->present($this->row())];
    }

    /**
     * اختبار الاتصال بعنوان API مع حماية SSRF صارمة:
     * 1) يفرض بروتوكول HTTPS فقط.
     * 2) يفرض قائمة مضيفين موثوقة غير فارغة (وتعتمد نطاق الخادم الحالي/الإنتاج تلقائيًا عند خلوها).
     * 3) يمنع عناوين IP المحلية والخاصة والمحجوزة سواء كانت نصية أو عبر DNS.
     * 4) يعطّل إعادة التوجيه (Follow Redirects) لمنع الالتفاف على القائمة الموثوقة.
     */
    public function testConnection(array $actor, array $input): array
    {
        $this->assertManageConnection($actor);
        $row = $this->row();
        $target = trim((string) ($input['url'] ?? ''));
        if ($target === '') {
            $target = $this->strictHttpsUrl($row['api_url_production'] ?? '')
                ?: $this->strictHttpsUrl($row['api_url_staging'] ?? '')
                ?: self::DEFAULT_PRODUCTION_URL;
        }
        if ($target === '') {
            Response::error('لا يوجد عنوان API للاختبار.', 'VALIDATION_ERROR', 422);
        }

        $parsed = parse_url($target);
        $scheme = strtolower((string) ($parsed['scheme'] ?? ''));
        $host = strtolower((string) ($parsed['host'] ?? ''));
        if ($scheme !== 'https' || $host === '') {
            Response::error('يُسمح باختبار عناوين HTTPS الصالحة فقط.', 'INVALID_SCHEME', 422);
        }

        $trusted = $this->effectiveTrustedHosts($row);
        if (!in_array($host, $trusted, true)) {
            Response::error(
                'العنوان خارج قائمة العناوين الموثوقة. أضف المضيف إلى القائمة الموثوقة أولًا.',
                'HOST_NOT_TRUSTED',
                422,
                ['host' => $host]
            );
        }

        if (!$this->isPublicResolvableHost($host)) {
            Response::error(
                'مرفوض أمنيًا: لا يُسمح باختبار الاتصال بعناوين محلية أو داخلية.',
                'SSRF_BLOCKED',
                422,
                ['host' => $host]
            );
        }

        $result = $this->probe($target, $row);
        $status = $result['ok'] ? 'success' : 'failed';

        $sets = ['last_connection_test_at = NOW()', 'last_connection_test_status = :status'];
        $params = ['status' => $status];
        if ($this->hasCol('last_connection_test_latency_ms')) {
            $sets[] = 'last_connection_test_latency_ms = :latency_ms';
            $params['latency_ms'] = (int) $result['latency_ms'];
        }
        if ($this->hasCol('last_connection_test_http_code')) {
            $sets[] = 'last_connection_test_http_code = :http_code';
            $params['http_code'] = (int) $result['http_status'];
        }
        if ($this->hasCol('last_connection_test_message')) {
            $sets[] = 'last_connection_test_message = :msg';
            $params['msg'] = mb_substr((string) $result['message'], 0, 255);
        }
        $this->database->pdo()->prepare('UPDATE android_app_settings SET ' . implode(', ', $sets) . ' WHERE id = 1')->execute($params);

        (new AuditLogger($this->database))->log(
            (int) ($actor['id'] ?? 0) ?: null,
            null,
            'android_connection_tested',
            'android_app_settings',
            1,
            null,
            [
                'host' => $host,
                'status' => $status,
                'http_status' => $result['http_status'],
                'latency_ms' => $result['latency_ms'],
            ]
        );
        $result['checked_at'] = date('c');
        $result['host'] = $host;
        $result['status'] = $status;
        return $result;
    }

    /** ملخص حقيقي من قاعدة البيانات للوحة «ملخص التطبيق». */
    public function getOverview(array $actor, ?AndroidAppVersionService $versions = null, ?AndroidErrorReportService $errors = null): array
    {
        $this->assertManage($actor);
        $pdo = $this->database->pdo();
        $row = $this->row();

        $sectionsTotal = 0;
        $sectionsVisible = 0;
        if ($this->database->hasTable('android_app_sections')) {
            $sec = $pdo->query('SELECT COUNT(*) AS total, SUM(CASE WHEN is_visible = 1 THEN 1 ELSE 0 END) AS visible FROM android_app_sections')->fetch(PDO::FETCH_ASSOC) ?: [];
            $sectionsTotal = (int) ($sec['total'] ?? 0);
            $sectionsVisible = (int) ($sec['visible'] ?? 0);
        }

        $homeTotal = 0;
        $homeVisible = 0;
        if ($this->database->hasTable('android_app_home_elements')) {
            $he = $pdo->query('SELECT COUNT(*) AS total, SUM(CASE WHEN is_visible = 1 THEN 1 ELSE 0 END) AS visible FROM android_app_home_elements')->fetch(PDO::FETCH_ASSOC) ?: [];
            $homeTotal = (int) ($he['total'] ?? 0);
            $homeVisible = (int) ($he['visible'] ?? 0);
        }

        $activeSessions = null;
        if ($this->database->hasTable('user_sessions')) {
            $activeSessions = (int) $pdo->query("SELECT COUNT(*) FROM user_sessions WHERE revoked_at IS NULL AND (expires_at IS NULL OR expires_at > NOW())")->fetchColumn();
        } elseif ($this->database->hasTable('api_tokens')) {
            $activeSessions = (int) $pdo->query("SELECT COUNT(*) FROM api_tokens WHERE revoked_at IS NULL AND (expires_at IS NULL OR expires_at > NOW())")->fetchColumn();
        }

        $trustedDevices = null;
        if ($this->database->hasTable('user_trusted_devices')) {
            $trustedDevices = (int) $pdo->query('SELECT COUNT(*) FROM user_trusted_devices WHERE is_trusted = 1 AND blocked = 0')->fetchColumn();
        }

        $versionInfo = $versions !== null ? $versions->publicInfo() : null;
        $errorStats = $errors !== null ? $errors->stats($actor) : null;

        $alerts = [];
        if ((int) ($row['maintenance_mode'] ?? 0) === 1) {
            $alerts[] = ['level' => 'warning', 'message' => 'وضع الصيانة مفعّل حاليًا على تطبيق Android.'];
        }
        if (($row['last_connection_test_status'] ?? '') === 'failed') {
            $alerts[] = ['level' => 'error', 'message' => 'آخر اختبار اتصال بالخادم فشل — راجع تبويب «الاتصال والمزامنة».'];
        }
        if (($this->strictHttpsUrl($row['api_url_production'] ?? '')) === '') {
            $alerts[] = ['level' => 'warning', 'message' => 'عنوان API الإنتاجي فارغ أو لا يستخدم HTTPS؛ التطبيق سيلجأ للعنوان المدمج الآمن.'];
        }
        if ($errorStats !== null && (int) ($errorStats['by_status']['new'] ?? 0) > 0) {
            $alerts[] = ['level' => 'info', 'message' => 'يوجد ' . (int) $errorStats['by_status']['new'] . ' تقرير خطأ جديد بانتظار المراجعة.'];
        }

        return [
            'server_status' => 'online',
            'server_time_utc' => (new \DateTimeImmutable('now', new \DateTimeZone('UTC')))->format('c'),
            'config_revision' => max(1, (int) ($row['config_revision'] ?? 1)),
            'active_env' => $this->activeEnv($row['active_env'] ?? 'production'),
            'api_url_production' => (string) ($row['api_url_production'] ?? ''),
            'api_url_fallback' => (string) ($row['api_url_fallback'] ?? ''),
            'maintenance_mode' => (int) ($row['maintenance_mode'] ?? 0) === 1,
            'last_config_updated_at' => $row['last_config_updated_at'] ?? $row['updated_at'] ?? null,
            'last_client_sync_at' => $row['last_client_sync_at'] ?? null,
            'last_connection_test' => [
                'at' => $row['last_connection_test_at'] ?? null,
                'status' => (string) ($row['last_connection_test_status'] ?? ''),
                'latency_ms' => isset($row['last_connection_test_latency_ms']) ? (int) $row['last_connection_test_latency_ms'] : null,
                'http_code' => isset($row['last_connection_test_http_code']) ? (int) $row['last_connection_test_http_code'] : null,
                'message' => (string) ($row['last_connection_test_message'] ?? ''),
            ],
            'version' => $versionInfo,
            'errors' => $errorStats,
            'sections' => ['total' => $sectionsTotal, 'visible' => $sectionsVisible],
            'home_elements' => ['total' => $homeTotal, 'visible' => $homeVisible],
            'active_sessions' => $activeSessions,
            'trusted_devices' => $trustedDevices,
            'schema_migrated' => $this->hasCol('config_revision'),
            'alerts' => $alerts,
        ];
    }

    /** سجل تغييرات إعدادات التطبيق من جدول audit_logs القائم (دون تكرار). @return list<array<string, mixed>> */
    public function getHistory(array $actor, int $limit = 40): array
    {
        $this->assertManage($actor);
        $limit = max(1, min(100, $limit));
        $stmt = $this->database->pdo()->prepare(
            "SELECT a.id, a.user_id, a.action, a.entity_type, a.entity_id, a.old_values, a.new_values, a.ip_address, a.created_at,
                    u.full_name AS actor_name, u.email AS actor_email
             FROM audit_logs a
             LEFT JOIN users u ON u.id = a.user_id
             WHERE a.entity_type IN ('android_app_settings', 'android_app_versions', 'android_app_sections', 'android_app_section', 'android_app_home_elements', 'android_app_home_element', 'android_app_releases')
             ORDER BY a.id DESC
             LIMIT {$limit}"
        );
        $stmt->execute();
        $rows = $stmt->fetchAll(PDO::FETCH_ASSOC) ?: [];
        return array_map(static function (array $r): array {
            $oldVals = is_string($r['old_values'] ?? null) ? (json_decode($r['old_values'], true) ?: null) : null;
            $newVals = is_string($r['new_values'] ?? null) ? (json_decode($r['new_values'], true) ?: null) : null;
            $reason = is_array($newVals) ? (string) ($newVals['_reason'] ?? '') : '';
            if (is_array($newVals)) {
                unset($newVals['_reason']);
            }
            return [
                'id' => (int) $r['id'],
                'user_id' => $r['user_id'] === null ? null : (int) $r['user_id'],
                'actor_name' => (string) ($r['actor_name'] ?? 'نظام'),
                'actor_email' => (string) ($r['actor_email'] ?? ''),
                'action' => (string) $r['action'],
                'entity_type' => (string) $r['entity_type'],
                'entity_id' => $r['entity_id'] === null ? null : (int) $r['entity_id'],
                'old_values' => $oldVals,
                'new_values' => $newVals,
                'reason' => $reason,
                'ip_address' => (string) ($r['ip_address'] ?? ''),
                'created_at' => (string) ($r['created_at'] ?? ''),
                'can_rollback' => $r['entity_type'] === 'android_app_settings' && is_array($oldVals) && $oldVals !== [],
            ];
        }, $rows);
    }

    /** تراجع آمن إلى لقطة old_values من سجل التدقيق audit_logs مع زيادة رقم النسخة وتسجيل سبب التراجع. */
    public function rollback(array $actor, int $auditLogId, string $reason = ''): array
    {
        $this->assertManage($actor);
        if ($auditLogId < 1) {
            Response::error('معرّف السجل غير صالح.', 'VALIDATION_ERROR', 422);
        }
        $stmt = $this->database->pdo()->prepare(
            "SELECT * FROM audit_logs WHERE id = :id AND entity_type = 'android_app_settings' LIMIT 1"
        );
        $stmt->execute(['id' => $auditLogId]);
        $log = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!is_array($log)) {
            Response::error('سجل التغيير المطلوب غير موجود أو غير قابل للتراجع.', 'NOT_FOUND', 404);
        }
        $oldValues = json_decode((string) ($log['old_values'] ?? ''), true);
        if (!is_array($oldValues) || $oldValues === []) {
            Response::error('لا توجد لقطة سابقة صالحة للتراجع في هذا السجل.', 'VALIDATION_ERROR', 422);
        }

        // نتحقق من صلاحية الاتصال إن تضمّن التراجع أي حقل اتصال
        foreach (self::CONNECTION_COLUMNS as $col) {
            if (array_key_exists($col, $oldValues)) {
                $this->assertManageConnection($actor);
                break;
            }
        }

        $safePatch = [];
        foreach ($oldValues as $k => $v) {
            if (in_array($k, self::EDITABLE_COLUMNS, true)) {
                $safePatch[$k] = $v;
            }
        }
        if ($safePatch === []) {
            Response::error('اللقطة السابقة لا تحتوي حقولًا قابلة للاستعادة.', 'VALIDATION_ERROR', 422);
        }

        $existing = $this->row();
        $data = $this->buildValidatedData($safePatch, $existing);
        $this->persistData($data, (int) ($actor['id'] ?? 0));

        $cleanReason = Security::optionalText($reason, 300) ?: ('تراجع إلى السجل #' . $auditLogId);
        (new AuditLogger($this->database))->log(
            (int) ($actor['id'] ?? 0) ?: null,
            null,
            'android_settings_rolled_back',
            'android_app_settings',
            1,
            $this->pickAuditFields($existing, array_keys($safePatch)),
            $this->pickAuditFields($data, array_keys($safePatch)) + ['_reason' => $cleanReason, 'rolled_back_from_log_id' => $auditLogId]
        );

        return $this->present($this->row());
    }

    /**
     * سجل تصنيف الإعدادات المركزي (Registry):
     * 1 = فوري عن بُعد (instant)
     * 2 = يتطلب إعادة تحميل (reload)
     * 3 = يتطلب إصدار APK جديد (new_apk)
     * 4 = حساس أمنيًا ويتطلب صلاحية عليا (sensitive)
     *
     * @return list<array<string, mixed>>
     */
    public function getRegistry(array $actor): array
    {
        $this->assertManage($actor);
        $s = $this->present($this->row());
        $defs = [
            ['app_name', 'اسم التطبيق', 'الهوية والمظهر', 'string', 'هيّا نسافر', 'instant', true],
            ['app_description', 'وصف التطبيق', 'الهوية والمظهر', 'string', '', 'instant', true],
            ['intro_text', 'النص التعريفي', 'الهوية والمظهر', 'string', '', 'instant', true],
            ['logo_path', 'الشعار الرئيسي', 'الهوية والمظهر', 'image', '', 'instant', true],
            ['splash_logo_path', 'شعار شاشة البداية', 'الهوية والمظهر', 'image', '', 'instant', true],
            ['splash_image_path', 'خلفية شاشة البداية الافتراضية', 'الهوية والمظهر', 'image', '', 'instant', true],
            ['splash_display_policy', 'سياسة ظهور شاشة البداية', 'إدارة صور التطبيق', 'enum', 'every_launch', 'instant', true],
            ['splash_max_total_ms', 'المدة القصوى لشاشة البداية (مللي ثانية)', 'إدارة صور التطبيق', 'integer', 8000, 'instant', true],
            ['splash_allow_skip', 'السماح بتخطي شاشة البداية', 'إدارة صور التطبيق', 'boolean', true, 'instant', true],
            ['splash_transition_type', 'تأثير انتقال شاشة البداية', 'إدارة صور التطبيق', 'enum', 'fade', 'instant', true],
            ['primary_color', 'اللون الأساسي', 'الهوية والمظهر', 'color', '#0B2D5D', 'instant', true],
            ['secondary_color', 'اللون الثانوي', 'الهوية والمظهر', 'color', '#007BFF', 'instant', true],
            ['background_color', 'لون الخلفية', 'الهوية والمظهر', 'color', '#FFFFFF', 'instant', true],
            ['dark_mode_policy', 'سياسة الوضع الليلي', 'الهوية والمظهر', 'enum', 'user_choice', 'instant', true],
            ['font_family', 'عائلة الخط', 'الهوية والمظهر', 'enum', 'default', 'reload', true],
            ['force_direction', 'اتجاه الواجهة', 'الهوية والمظهر', 'enum', 'auto', 'reload', true],
            ['default_language', 'اللغة الافتراضية', 'الهوية والمظهر', 'enum', 'ar', 'reload', true],
            ['allow_guest_browsing', 'تصفح الزوار بدون دخول', 'الوصول والصلاحيات', 'boolean', true, 'instant', true],
            ['push_notifications_enabled', 'تفعيل الإشعارات', 'الإشعارات', 'boolean', true, 'instant', true],
            ['show_support_contact', 'إظهار بيانات الدعم', 'الدعم والقانونية', 'boolean', true, 'instant', true],
            ['support_email', 'بريد الدعم', 'الدعم والقانونية', 'email', '', 'instant', true],
            ['support_phone', 'هاتف الدعم', 'الدعم والقانونية', 'string', '', 'instant', true],
            ['privacy_url', 'رابط سياسة الخصوصية', 'الدعم والقانونية', 'url', '', 'instant', true],
            ['terms_url', 'رابط الشروط والأحكام', 'الدعم والقانونية', 'url', '', 'instant', true],
            ['play_store_url', 'رابط المتجر', 'الإصدارات', 'url', '', 'instant', true],
            ['price_show_fees', 'إظهار الرسوم (عرض فقط)', 'الأسعار والعرض', 'boolean', true, 'instant', true],
            ['price_show_discounts', 'إظهار الخصومات (عرض فقط)', 'الأسعار والعرض', 'boolean', true, 'instant', true],
            ['price_show_taxes', 'إظهار الضرائب (عرض فقط)', 'الأسعار والعرض', 'boolean', false, 'instant', true],
            ['seat_map_template', 'قالب خريطة المقاعد', 'خريطة المقاعد', 'enum', 'web_like', 'instant', true],
            ['seat_map_style', 'نمط خريطة المقاعد', 'خريطة المقاعد', 'enum', 'compact', 'instant', true],
            ['seat_map_orientation', 'اتجاه خريطة المقاعد', 'خريطة المقاعد', 'enum', 'portrait', 'instant', true],
            ['seat_map_max_columns', 'أقصى عدد أعمدة للمقاعد', 'خريطة المقاعد', 'integer', 4, 'instant', true],
            ['seat_map_show_legend', 'إظهار مفتاح الألوان', 'خريطة المقاعد', 'boolean', true, 'instant', true],
            ['seat_map_show_prices', 'إظهار سعر المقعد', 'خريطة المقاعد', 'boolean', true, 'instant', true],
            ['seat_map_show_gender', 'إظهار تصنيف الجنس', 'خريطة المقاعد', 'boolean', true, 'instant', true],
            ['seat_map_show_vehicle_shell', 'إظهار هيكل الحافلة', 'خريطة المقاعد', 'boolean', false, 'instant', true],
            ['seat_numbering_visible', 'إظهار أرقام المقاعد', 'خريطة المقاعد', 'boolean', true, 'instant', true],
            ['seat_numbering_format', 'صيغة أرقام المقاعد', 'خريطة المقاعد', 'enum', 'arabic', 'instant', true],
            ['seat_numbering_prefix', 'بادئة رقم المقعد', 'خريطة المقاعد', 'string', '', 'instant', true],
            ['seat_numbering_start', 'رقم البداية للمقاعد', 'خريطة المقاعد', 'integer', 1, 'instant', true],
            ['seat_numbering_order', 'ترتيب الترقيم', 'خريطة المقاعد', 'enum', 'row_major', 'instant', true],
            ['seat_numbering_show_row_label', 'إظهار اسم الصف', 'خريطة المقاعد', 'boolean', false, 'instant', true],
            ['maintenance_mode', 'وضع الصيانة', 'التشغيل', 'boolean', false, 'instant', true],
            ['maintenance_message', 'رسالة الصيانة', 'التشغيل', 'string', '', 'instant', true],
            ['active_env', 'البيئة النشطة', 'الاتصال والمزامنة', 'enum', 'production', 'sensitive', true],
            ['api_url_production', 'عنوان API الإنتاجي', 'الاتصال والمزامنة', 'url', self::DEFAULT_PRODUCTION_URL, 'sensitive', true],
            ['api_url_staging', 'عنوان API التجريبي', 'الاتصال والمزامنة', 'url', '', 'sensitive', true],
            ['api_url_fallback', 'عنوان API البديل', 'الاتصال والمزامنة', 'url', '', 'sensitive', true],
            ['api_url_development', 'عنوان API التطويري', 'الاتصال والمزامنة', 'url', '', 'sensitive', true],
            ['trusted_api_hosts', 'النطاقات الموثوقة', 'الاتصال والمزامنة', 'list', [self::DEFAULT_PRODUCTION_HOST], 'sensitive', true],
            ['connect_timeout_seconds', 'مهلة الاتصال (ثوانٍ)', 'الاتصال والمزامنة', 'integer', 15, 'reload', true],
            ['response_timeout_seconds', 'مهلة الاستجابة (ثوانٍ)', 'الاتصال والمزامنة', 'integer', 30, 'reload', true],
            ['retry_max_attempts', 'عدد إعادة المحاولة الآمنة (GET)', 'الاتصال والمزامنة', 'integer', 1, 'reload', true],
            ['sync_interval_minutes', 'فترة المزامنة (دقائق)', 'الاتصال والمزامنة', 'integer', 15, 'reload', true],
            ['application_id', 'معرّف الحزمة (applicationId)', 'بنية APK', 'string', 'com.aistudio.rihla.v2k9mx', 'new_apk', false],
            ['launcher_icon', 'أيقونة المشغّل', 'بنية APK', 'asset', 'ic_launcher', 'new_apk', false],
            ['signing_keystore', 'مفتاح التوقيع الرقمي', 'الأمان وبنية APK', 'secret', 'محمي خارج اللوحة', 'new_apk', false],
            ['network_security_config', 'سياسة أمان الشبكة الأساسية', 'الأمان وبنية APK', 'xml', 'HTTPS Only', 'new_apk', false],
        ];
        $labels = [
            'instant' => '1 — فوري عن بُعد',
            'reload' => '2 — يتطلب إعادة تحميل',
            'new_apk' => '3 — يتطلب APK جديد',
            'sensitive' => '4 — حساس أمنيًا',
        ];
        return array_map(static fn (array $d): array => [
            'key' => $d[0],
            'label_ar' => $d[1],
            'section' => $d[2],
            'type' => $d[3],
            'default_value' => $d[4],
            'current_value' => array_key_exists($d[0], $s) ? $s[$d[0]] : ($d[6] ? $d[4] : '—'),
            'classification' => $d[5],
            'classification_label_ar' => $labels[$d[5]] ?? $d[5],
            'supports_remote' => $d[6],
        ], $defs);
    }

    public function policy(): array
    {
        $row = $this->row();
        return [
            'active_env' => $this->activeEnv($row['active_env'] ?? 'production'),
            'api_url_development' => (string) ($row['api_url_development'] ?? ''),
            'api_url_staging' => $this->strictHttpsUrl($row['api_url_staging'] ?? ''),
            'api_url_production' => $this->strictHttpsUrl($row['api_url_production'] ?? ''),
            'api_url_fallback' => $this->strictHttpsUrl($row['api_url_fallback'] ?? ''),
            'trusted_api_hosts' => $this->effectiveTrustedHosts($row),
            'last_connection_test_at' => $row['last_connection_test_at'] ?? null,
            'last_connection_test_status' => (string) ($row['last_connection_test_status'] ?? ''),
        ];
    }

    /** @return list<string> */
    public function trustedHostsList(?array $row = null): array
    {
        $row ??= $this->row();
        $raw = $row['trusted_api_hosts'] ?? null;
        if ($raw === null || $raw === '') {
            return [];
        }
        $decoded = json_decode((string) $raw, true);
        if (!is_array($decoded)) {
            return [];
        }
        return array_values(array_unique(array_filter(array_map(static fn ($v) => strtolower(trim((string) $v)), $decoded))));
    }

    /** @return list<string> قائمة مضيفين موثوقة لا تكون فارغة أبدًا (تعتمد النطاق الرسمي إن خلت القاعدة). */
    private function effectiveTrustedHosts(?array $row = null): array
    {
        $hosts = $this->trustedHostsList($row);
        if ($hosts !== []) {
            return $hosts;
        }
        $defaults = [self::DEFAULT_PRODUCTION_HOST];
        $currentHost = strtolower(trim((string) ($_SERVER['HTTP_HOST'] ?? '')));
        if ($currentHost !== '') {
            $cleanHost = explode(':', $currentHost)[0];
            if ($cleanHost !== '' && !in_array($cleanHost, $defaults, true) && $this->isPublicResolvableHost($cleanHost)) {
                $defaults[] = $cleanHost;
            }
        }
        return $defaults;
    }

    private function isBlockedOrPrivateHostLiteral(string $host): bool
    {
        $host = strtolower(trim($host, "[] \t\n\r\0\x0B"));
        if ($host === '' || $host === 'localhost' || str_ends_with($host, '.local') || str_ends_with($host, '.internal')) {
            return true;
        }
        $legacy = ['100.88.166.4', '10.0.2.2', 'rihla.kesug.com', '0.0.0.0', '::1', 'your_domain'];
        foreach ($legacy as $blocked) {
            if ($host === $blocked || str_contains($host, $blocked)) {
                return true;
            }
        }
        if (str_contains($host, ':8081')) {
            return true;
        }
        if (filter_var($host, FILTER_VALIDATE_IP) !== false) {
            return filter_var($host, FILTER_VALIDATE_IP, FILTER_FLAG_NO_PRIV_RANGE | FILTER_FLAG_NO_RES_RANGE) === false;
        }
        return false;
    }

    private function isPublicResolvableHost(string $host): bool
    {
        $host = strtolower(trim($host, "[] \t\n\r\0\x0B"));
        if ($this->isBlockedOrPrivateHostLiteral($host)) {
            return false;
        }
        if (filter_var($host, FILTER_VALIDATE_IP) !== false) {
            return filter_var($host, FILTER_VALIDATE_IP, FILTER_FLAG_NO_PRIV_RANGE | FILTER_FLAG_NO_RES_RANGE) !== false;
        }
        $resolvedAny = false;
        $records = @gethostbynamel($host);
        if (is_array($records) && $records !== []) {
            $resolvedAny = true;
            foreach ($records as $ip) {
                if (filter_var($ip, FILTER_VALIDATE_IP, FILTER_FLAG_NO_PRIV_RANGE | FILTER_FLAG_NO_RES_RANGE) === false) {
                    return false;
                }
            }
        }
        if (function_exists('dns_get_record') && defined('DNS_AAAA')) {
            $aaaa = @dns_get_record($host, DNS_AAAA);
            if (is_array($aaaa) && $aaaa !== []) {
                $resolvedAny = true;
                foreach ($aaaa as $rec) {
                    $ipv6 = (string) ($rec['ipv6'] ?? '');
                    if ($ipv6 !== '' && filter_var($ipv6, FILTER_VALIDATE_IP, FILTER_FLAG_NO_PRIV_RANGE | FILTER_FLAG_NO_RES_RANGE) === false) {
                        return false;
                    }
                }
            }
        }
        return $resolvedAny;
    }

    /** @param array<string, mixed> $row @return array<string, mixed> */
    private function probe(string $url, array $row): array
    {
        $start = microtime(true);
        $httpStatus = 0;
        $error = '';
        $connectTimeout = $this->clampInt($row['connect_timeout_seconds'] ?? 15, 5, 30);
        $totalTimeout = $this->clampInt($row['response_timeout_seconds'] ?? 30, 5, 45);
        if (function_exists('curl_init')) {
            $ch = curl_init($url);
            curl_setopt_array($ch, [
                CURLOPT_NOBODY => false,
                CURLOPT_RETURNTRANSFER => true,
                CURLOPT_FOLLOWLOCATION => false,
                CURLOPT_MAXREDIRS => 0,
                CURLOPT_PROTOCOLS => CURLPROTO_HTTPS,
                CURLOPT_REDIR_PROTOCOLS => CURLPROTO_HTTPS,
                CURLOPT_CONNECTTIMEOUT => $connectTimeout,
                CURLOPT_TIMEOUT => $totalTimeout,
                CURLOPT_SSL_VERIFYPEER => true,
                CURLOPT_SSL_VERIFYHOST => 2,
                CURLOPT_HTTPHEADER => ['Accept: application/json'],
            ]);
            $body = curl_exec($ch);
            $httpStatus = (int) curl_getinfo($ch, CURLINFO_HTTP_CODE);
            if ($body === false) {
                $error = (string) curl_error($ch);
            }
            curl_close($ch);
        } else {
            $context = stream_context_create([
                'http' => [
                    'method' => 'GET',
                    'timeout' => $totalTimeout,
                    'ignore_errors' => true,
                    'follow_location' => 0,
                    'header' => "Accept: application/json\r\n",
                ],
                'ssl' => [
                    'verify_peer' => true,
                    'verify_peer_name' => true,
                ],
            ]);
            $body = @file_get_contents($url, false, $context);
            if (isset($http_response_header[0]) && preg_match('#\s(\d{3})\s#', (string) $http_response_header[0], $m) === 1) {
                $httpStatus = (int) $m[1];
            }
            if ($body === false && $httpStatus === 0) {
                $error = 'تعذّر الوصول إلى العنوان.';
            }
        }
        $ok = $httpStatus >= 200 && $httpStatus < 400;
        return [
            'ok' => $ok,
            'http_status' => $httpStatus,
            'latency_ms' => (int) round((microtime(true) - $start) * 1000),
            'message' => $ok ? 'تم الاتصال بنجاح.' : ($error !== '' ? $error : 'فشل الاتصال بالخادم (HTTP ' . $httpStatus . ').'),
        ];
    }

    /** @param array<string, mixed> $input @param array<string, mixed> $existing @return array<string, mixed> */
    private function buildValidatedData(array $input, array $existing): array
    {
        $prodUrl = $this->strictHttpsUrl($input['api_url_production'] ?? $existing['api_url_production'] ?? '');
        $stagingUrl = $this->strictHttpsUrl($input['api_url_staging'] ?? $existing['api_url_staging'] ?? '');
        $fallbackUrl = $this->strictHttpsUrl($input['api_url_fallback'] ?? $existing['api_url_fallback'] ?? '');
        $devUrl = $this->strictHttpsUrl($input['api_url_development'] ?? $existing['api_url_development'] ?? '');

        $urlChecks = [
            ['api_url_production', $prodUrl, 'عنوان API الإنتاجي'],
            ['api_url_staging', $stagingUrl, 'عنوان API التجريبي'],
            ['api_url_fallback', $fallbackUrl, 'عنوان API البديل'],
            ['api_url_development', $devUrl, 'عنوان API التطويري'],
        ];
        foreach ($urlChecks as [$key, $validatedUrl, $label]) {
            if (array_key_exists($key, $input) && trim((string) $input[$key]) !== '') {
                if ($validatedUrl === '') {
                    Response::error("{$label} يجب أن يبدأ بـ https:// ويكون رابطًا صالحًا.", 'VALIDATION_ERROR', 422);
                }
                $uHost = strtolower((string) (parse_url($validatedUrl, PHP_URL_HOST) ?? ''));
                if ($this->isBlockedOrPrivateHostLiteral($uHost)) {
                    Response::error("{$label} مرفوض أمنيًا لأنه عنوان محلي أو خاص أو قديم.", 'SSRF_BLOCKED', 422);
                }
            }
        }

        $data = [
            'app_name' => Security::optionalText($input['app_name'] ?? $existing['app_name'] ?? null, 160) ?: (string) ($existing['app_name'] ?? 'هيّا نسافر'),
            'app_description' => Security::optionalText($input['app_description'] ?? $existing['app_description'] ?? null, 600),
            'logo_path' => $this->path($input['logo_path'] ?? $existing['logo_path'] ?? null),
            'splash_logo_path' => $this->path($input['splash_logo_path'] ?? $existing['splash_logo_path'] ?? null),
            'splash_image_path' => $this->path($input['splash_image_path'] ?? $existing['splash_image_path'] ?? null),
            'splash_display_policy' => $this->splashPolicy($input['splash_display_policy'] ?? $existing['splash_display_policy'] ?? 'every_launch'),
            'splash_max_total_ms' => $this->clampInt($input['splash_max_total_ms'] ?? $existing['splash_max_total_ms'] ?? 8000, 1500, 20000),
            'splash_allow_skip' => $this->bool($input['splash_allow_skip'] ?? $existing['splash_allow_skip'] ?? 1, 1),
            'splash_bg_color' => $this->color($input['splash_bg_color'] ?? $existing['splash_bg_color'] ?? '#0B2D5D', '#0B2D5D'),
            'splash_scale_mode' => $this->splashScaleMode($input['splash_scale_mode'] ?? $existing['splash_scale_mode'] ?? 'cover'),
            'splash_focal_point' => $this->splashFocalPoint($input['splash_focal_point'] ?? $existing['splash_focal_point'] ?? 'center'),
            'splash_show_logo' => $this->bool($input['splash_show_logo'] ?? $existing['splash_show_logo'] ?? 1, 1),
            'splash_show_text' => $this->bool($input['splash_show_text'] ?? $existing['splash_show_text'] ?? 1, 1),
            'splash_show_loader' => $this->bool($input['splash_show_loader'] ?? $existing['splash_show_loader'] ?? 1, 1),
            'splash_transition_type' => $this->splashTransition($input['splash_transition_type'] ?? $existing['splash_transition_type'] ?? 'fade'),
            'primary_color' => $this->color($input['primary_color'] ?? $existing['primary_color'] ?? null, '#0B2D5D'),
            'secondary_color' => $this->color($input['secondary_color'] ?? $existing['secondary_color'] ?? null, '#007BFF'),
            'background_color' => $this->color($input['background_color'] ?? $existing['background_color'] ?? null, '#FFFFFF'),
            'dark_mode_policy' => $this->darkModePolicy($input['dark_mode_policy'] ?? $existing['dark_mode_policy'] ?? 'user_choice'),
            'font_family' => $this->fontFamily($input['font_family'] ?? $existing['font_family'] ?? 'default'),
            'force_direction' => $this->forceDirection($input['force_direction'] ?? $existing['force_direction'] ?? 'auto'),
            'intro_text' => Security::optionalText($input['intro_text'] ?? $existing['intro_text'] ?? null, 600),
            'support_email' => $this->email($input['support_email'] ?? $existing['support_email'] ?? null),
            'support_phone' => Security::optionalText($input['support_phone'] ?? $existing['support_phone'] ?? null, 40),
            'privacy_url' => $this->safeUrl($input['privacy_url'] ?? $existing['privacy_url'] ?? null),
            'terms_url' => $this->safeUrl($input['terms_url'] ?? $existing['terms_url'] ?? null),
            'play_store_url' => $this->safeUrl($input['play_store_url'] ?? $existing['play_store_url'] ?? null),
            'default_language' => $this->language($input['default_language'] ?? $existing['default_language'] ?? 'ar'),
            'allow_guest_browsing' => $this->bool($input['allow_guest_browsing'] ?? $existing['allow_guest_browsing'] ?? 1, 1),
            'push_notifications_enabled' => $this->bool($input['push_notifications_enabled'] ?? $existing['push_notifications_enabled'] ?? 1, 1),
            'show_support_contact' => $this->bool($input['show_support_contact'] ?? $existing['show_support_contact'] ?? 1, 1),
            'price_show_fees' => $this->bool($input['price_show_fees'] ?? $existing['price_show_fees'] ?? 1, 1),
            'price_show_discounts' => $this->bool($input['price_show_discounts'] ?? $existing['price_show_discounts'] ?? 1, 1),
            'price_show_taxes' => $this->bool($input['price_show_taxes'] ?? $existing['price_show_taxes'] ?? 0, 0),
            'seat_map_style' => $this->seatMapStyle($input['seat_map_style'] ?? $existing['seat_map_style'] ?? 'compact'),
            'seat_map_template' => $this->seatMapTemplate($input['seat_map_template'] ?? $existing['seat_map_template'] ?? 'web_like'),
            'seat_map_orientation' => $this->seatMapOrientation($input['seat_map_orientation'] ?? $existing['seat_map_orientation'] ?? 'portrait'),
            'seat_map_show_legend' => $this->bool($input['seat_map_show_legend'] ?? $existing['seat_map_show_legend'] ?? 1, 1),
            'seat_map_show_prices' => $this->bool($input['seat_map_show_prices'] ?? $existing['seat_map_show_prices'] ?? 1, 1),
            'seat_map_show_gender' => $this->bool($input['seat_map_show_gender'] ?? $existing['seat_map_show_gender'] ?? 1, 1),
            'seat_map_show_vehicle_shell' => $this->bool($input['seat_map_show_vehicle_shell'] ?? $existing['seat_map_show_vehicle_shell'] ?? 0, 0),
            'seat_map_max_columns' => $this->clampInt($input['seat_map_max_columns'] ?? $existing['seat_map_max_columns'] ?? 4, 2, 6),
            'seat_numbering_visible' => $this->bool($input['seat_numbering_visible'] ?? $existing['seat_numbering_visible'] ?? 1, 1),
            'seat_numbering_format' => $this->seatNumberingFormat($input['seat_numbering_format'] ?? $existing['seat_numbering_format'] ?? 'arabic'),
            'seat_numbering_prefix' => Security::optionalText($input['seat_numbering_prefix'] ?? $existing['seat_numbering_prefix'] ?? null, 12),
            'seat_numbering_start' => $this->clampInt($input['seat_numbering_start'] ?? $existing['seat_numbering_start'] ?? 1, 1, 999),
            'seat_numbering_order' => $this->seatNumberingOrder($input['seat_numbering_order'] ?? $existing['seat_numbering_order'] ?? 'row_major'),
            'seat_numbering_show_row_label' => $this->bool($input['seat_numbering_show_row_label'] ?? $existing['seat_numbering_show_row_label'] ?? 0, 0),
            'active_env' => $this->activeEnv($input['active_env'] ?? $existing['active_env'] ?? 'production'),
            'api_url_development' => $devUrl,
            'api_url_staging' => $stagingUrl,
            'api_url_production' => $prodUrl,
            'api_url_fallback' => $fallbackUrl,
            'api_version' => $this->version($input['api_version'] ?? $existing['api_version'] ?? null),
            'connect_timeout_seconds' => $this->clampInt($input['connect_timeout_seconds'] ?? $existing['connect_timeout_seconds'] ?? 15, 5, 120),
            'response_timeout_seconds' => $this->clampInt($input['response_timeout_seconds'] ?? $existing['response_timeout_seconds'] ?? 30, 5, 300),
            'retry_max_attempts' => $this->clampInt($input['retry_max_attempts'] ?? $existing['retry_max_attempts'] ?? 1, 0, 3),
            'sync_interval_minutes' => $this->clampInt($input['sync_interval_minutes'] ?? $existing['sync_interval_minutes'] ?? 15, 1, 1440),
            'maintenance_mode' => $this->bool($input['maintenance_mode'] ?? $existing['maintenance_mode'] ?? 0, 0),
            'maintenance_message' => Security::optionalText($input['maintenance_message'] ?? $existing['maintenance_message'] ?? null, 600),
            'trusted_api_hosts' => $this->normalizeHosts($input['trusted_api_hosts'] ?? $existing['trusted_api_hosts'] ?? null),
        ];

        // تصفية الأعمدة الاختيارية إذا لم يُنفَّذ الترحيل بعد
        foreach (self::OPTIONAL_COLUMNS as $opt) {
            if (array_key_exists($opt, $data) && !$this->hasCol($opt)) {
                unset($data[$opt]);
            }
        }
        return $data;
    }

    /** @param array<string, mixed> $data */
    private function persistData(array $data, int $actorId): void
    {
        $sets = [];
        $params = [];
        foreach ($data as $col => $val) {
            $sets[] = "{$col} = :{$col}";
            $params[$col] = $val;
        }
        $sets[] = 'updated_by = :updated_by';
        $params['updated_by'] = $actorId ?: null;

        if ($this->hasCol('config_revision')) {
            $sets[] = 'config_revision = config_revision + 1';
        }
        if ($this->hasCol('last_config_updated_at')) {
            $sets[] = 'last_config_updated_at = NOW()';
        }

        $sql = 'UPDATE android_app_settings SET ' . implode(', ', $sets) . ' WHERE id = 1';
        $this->database->pdo()->prepare($sql)->execute($params);
    }

    private function hasCol(string $column): bool
    {
        return $this->database->hasColumn('android_app_settings', $column);
    }

    /** @param array<string, mixed> $row @param list<string>|null $keys @return array<string, mixed> */
    private function pickAuditFields(array $row, ?array $keys = null): array
    {
        $out = [];
        $target = $keys ?? self::EDITABLE_COLUMNS;
        foreach ($target as $k) {
            if (array_key_exists($k, $row)) {
                $out[$k] = $row[$k];
            }
        }
        return $out;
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
        $row['config_revision'] = max(1, (int) ($row['config_revision'] ?? 1));
        $row['active_env'] = $this->activeEnv($row['active_env'] ?? 'production');
        $row['dark_mode_policy'] = $this->darkModePolicy($row['dark_mode_policy'] ?? 'user_choice');
        $row['font_family'] = $this->fontFamily($row['font_family'] ?? 'default');
        $row['force_direction'] = $this->forceDirection($row['force_direction'] ?? 'auto');
        $row['trusted_api_hosts'] = $this->trustedHostsList($row);
        $row['maintenance_mode'] = (int) ($row['maintenance_mode'] ?? 0);
        $row['allow_guest_browsing'] = (int) ($row['allow_guest_browsing'] ?? 1);
        $row['push_notifications_enabled'] = (int) ($row['push_notifications_enabled'] ?? 1);
        $row['show_support_contact'] = (int) ($row['show_support_contact'] ?? 1);
        $row['price_show_fees'] = (int) ($row['price_show_fees'] ?? 1);
        $row['price_show_discounts'] = (int) ($row['price_show_discounts'] ?? 1);
        $row['price_show_taxes'] = (int) ($row['price_show_taxes'] ?? 0);
        $row['connect_timeout_seconds'] = $this->clampInt($row['connect_timeout_seconds'] ?? 15, 5, 120);
        $row['response_timeout_seconds'] = $this->clampInt($row['response_timeout_seconds'] ?? 30, 5, 300);
        $row['retry_max_attempts'] = $this->clampInt($row['retry_max_attempts'] ?? 1, 0, 3);
        $row['sync_interval_minutes'] = $this->clampInt($row['sync_interval_minutes'] ?? 15, 1, 1440);
        $row['splash_policy'] = $this->splashPolicyArray($row);
        $row['splash_display_policy'] = $row['splash_policy']['display_policy'];
        $row['splash_max_total_ms'] = $row['splash_policy']['max_total_ms'];
        $row['splash_allow_skip'] = $row['splash_policy']['allow_skip'] ? 1 : 0;
        $row['splash_bg_color'] = $row['splash_policy']['bg_color'];
        $row['splash_scale_mode'] = $row['splash_policy']['scale_mode'];
        $row['splash_focal_point'] = $row['splash_policy']['focal_point'];
        $row['splash_show_logo'] = $row['splash_policy']['show_logo'] ? 1 : 0;
        $row['splash_show_text'] = $row['splash_policy']['show_text'] ? 1 : 0;
        $row['splash_show_loader'] = $row['splash_policy']['show_loader'] ? 1 : 0;
        $row['splash_transition_type'] = $row['splash_policy']['transition_type'];
        $row['schema_migrated'] = $this->hasCol('config_revision');
        $row['media_schema_migrated'] = $this->hasCol('splash_display_policy');
        return $row;
    }

    /** @param array<string, mixed> $row @return array<string, mixed> */
    private function splashPolicyArray(array $row): array
    {
        return [
            'display_policy' => $this->splashPolicy($row['splash_display_policy'] ?? 'every_launch'),
            'max_total_ms' => $this->clampInt($row['splash_max_total_ms'] ?? 8000, 1500, 20000),
            'allow_skip' => (int) ($row['splash_allow_skip'] ?? 1) === 1,
            'bg_color' => $this->color($row['splash_bg_color'] ?? '#0B2D5D', '#0B2D5D'),
            'scale_mode' => $this->splashScaleMode($row['splash_scale_mode'] ?? 'cover'),
            'focal_point' => $this->splashFocalPoint($row['splash_focal_point'] ?? 'center'),
            'show_logo' => (int) ($row['splash_show_logo'] ?? 1) === 1,
            'show_text' => (int) ($row['splash_show_text'] ?? 1) === 1,
            'show_loader' => (int) ($row['splash_show_loader'] ?? 1) === 1,
            'transition_type' => $this->splashTransition($row['splash_transition_type'] ?? 'fade'),
            'fallback_logo_path' => $row['splash_logo_path'] ?? $row['logo_path'] ?? null,
            'fallback_image_path' => $row['splash_image_path'] ?? null,
        ];
    }

    private function splashPolicy(mixed $value): string
    {
        $v = strtolower(trim((string) $value));
        return in_array($v, ['every_launch', 'once_per_session', 'daily', 'first_launch', 'campaign_only'], true) ? $v : 'every_launch';
    }

    private function splashScaleMode(mixed $value): string
    {
        $v = strtolower(trim((string) $value));
        return in_array($v, ['cover', 'contain', 'fill', 'full_screen'], true) ? $v : 'cover';
    }

    private function splashFocalPoint(mixed $value): string
    {
        $v = strtolower(trim((string) $value));
        return in_array($v, ['center', 'top', 'bottom', 'left', 'right', 'top_center', 'bottom_center'], true) ? $v : 'center';
    }

    private function splashTransition(mixed $value): string
    {
        $v = strtolower(trim((string) $value));
        return in_array($v, ['fade', 'slide', 'zoom', 'none'], true) ? $v : 'fade';
    }

    private function color(mixed $value, string $default): string
    {
        $color = trim((string) $value);
        return preg_match('/^#[0-9a-fA-F]{3,8}$/', $color) === 1 ? $color : $default;
    }

    private function safeUrl(mixed $value): string
    {
        $url = trim((string) $value);
        if ($url === '') {
            return '';
        }
        if (filter_var($url, FILTER_VALIDATE_URL) === false) {
            return '';
        }
        $scheme = strtolower((string) (parse_url($url, PHP_URL_SCHEME) ?? ''));
        if ($scheme !== 'https' && $scheme !== 'http') {
            return '';
        }
        return mb_substr($url, 0, 255);
    }

    private function strictHttpsUrl(mixed $value): string
    {
        $url = $this->safeUrl($value);
        if ($url === '') {
            return '';
        }
        $scheme = strtolower((string) (parse_url($url, PHP_URL_SCHEME) ?? ''));
        return $scheme === 'https' ? $url : '';
    }

    private function email(mixed $value): string
    {
        $email = trim((string) $value);
        return $email !== '' && filter_var($email, FILTER_VALIDATE_EMAIL) !== false ? mb_substr($email, 0, 190) : '';
    }

    private function language(mixed $value): string
    {
        $language = strtolower(trim((string) $value));
        return preg_match('/^[a-z]{2}(?:-[a-z]{2})?$/', $language) === 1 ? mb_substr($language, 0, 12) : 'ar';
    }

    private function activeEnv(mixed $value): string
    {
        $env = strtolower(trim((string) $value));
        return in_array($env, ['production', 'staging', 'development'], true) ? $env : 'production';
    }

    private function darkModePolicy(mixed $value): string
    {
        $policy = strtolower(trim((string) $value));
        return in_array($policy, ['user_choice', 'system', 'force_dark', 'force_light'], true) ? $policy : 'user_choice';
    }

    private function fontFamily(mixed $value): string
    {
        $font = strtolower(trim((string) $value));
        return in_array($font, ['default', 'cairo', 'tajawal', 'ibm_plex_arabic', 'system'], true) ? $font : 'default';
    }

    private function forceDirection(mixed $value): string
    {
        $dir = strtolower(trim((string) $value));
        return in_array($dir, ['auto', 'rtl', 'ltr'], true) ? $dir : 'auto';
    }

    private function seatMapStyle(mixed $value): string
    {
        $style = strtolower(trim((string) $value));
        return in_array($style, ['compact', 'grid', 'coach'], true) ? $style : 'compact';
    }

    private function seatMapTemplate(mixed $value): string
    {
        $template = strtolower(trim((string) $value));
        return in_array($template, ['web_like', 'mobile_compact', 'coach_shell'], true) ? $template : 'web_like';
    }

    private function seatMapOrientation(mixed $value): string
    {
        $orientation = strtolower(trim((string) $value));
        return in_array($orientation, ['portrait', 'landscape'], true) ? $orientation : 'portrait';
    }

    private function seatNumberingFormat(mixed $value): string
    {
        $format = strtolower(trim((string) $value));
        return in_array($format, ['arabic', 'western'], true) ? $format : 'arabic';
    }

    private function seatNumberingOrder(mixed $value): string
    {
        $order = strtolower(trim((string) $value));
        return in_array($order, ['row_major', 'column_major'], true) ? $order : 'row_major';
    }

    private function version(mixed $value): string
    {
        $version = preg_replace('/[^A-Za-z0-9._-]/', '', (string) $value);
        return $version === '' ? 'v1' : mb_substr($version, 0, 32);
    }

    private function path(mixed $value): ?string
    {
        $path = Security::optionalText($value, 255);
        if ($path === '') return null;
        $clean = str_replace('\\', '/', $path);
        if (str_contains($clean, '..') || str_contains($clean, "\0")) return null;
        if (preg_match('#^uploads/[a-zA-Z0-9_./\-]+\.(jpg|jpeg|png|webp)$#i', $clean) === 1) {
            return $clean;
        }
        return null;
    }

    private function clampInt(mixed $value, int $min, int $max): int
    {
        return max($min, min($max, (int) $value));
    }

    private function bool(mixed $value, int $default): int
    {
        if ($value === null || $value === '') {
            return $default;
        }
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
            $hostOnly = explode(':', $host)[0];
            if ($host !== '' && preg_match('/^[a-z0-9.\-]+$/', $hostOnly) === 1 && !$this->isBlockedOrPrivateHostLiteral($hostOnly)) {
                $hosts[$hostOnly] = true;
            }
        }
        // ضمان بقاء نطاق الإنتاج الرسمي موثوقًا دائمًا لمنع قفل التطبيق عن الخدمة.
        $hosts[self::DEFAULT_PRODUCTION_HOST] = true;
        return json_encode(array_keys($hosts), JSON_UNESCAPED_UNICODE) ?: '[]';
    }

    private function ensureTable(): void
    {
        $this->database->pdo()->exec("CREATE TABLE IF NOT EXISTS android_app_settings (
            id TINYINT UNSIGNED NOT NULL PRIMARY KEY,
            app_name VARCHAR(160) NOT NULL DEFAULT '',
            app_description VARCHAR(600) NOT NULL DEFAULT '',
            logo_path VARCHAR(255) NULL,
            splash_logo_path VARCHAR(255) NULL,
            splash_image_path VARCHAR(255) NULL,
            splash_display_policy VARCHAR(32) NOT NULL DEFAULT 'every_launch',
            splash_max_total_ms INT UNSIGNED NOT NULL DEFAULT 8000,
            splash_allow_skip TINYINT(1) NOT NULL DEFAULT 1,
            splash_bg_color VARCHAR(20) NOT NULL DEFAULT '#0B2D5D',
            splash_scale_mode VARCHAR(24) NOT NULL DEFAULT 'cover',
            splash_focal_point VARCHAR(24) NOT NULL DEFAULT 'center',
            splash_show_logo TINYINT(1) NOT NULL DEFAULT 1,
            splash_show_text TINYINT(1) NOT NULL DEFAULT 1,
            splash_show_loader TINYINT(1) NOT NULL DEFAULT 1,
            splash_transition_type VARCHAR(24) NOT NULL DEFAULT 'fade',
            primary_color VARCHAR(20) NOT NULL DEFAULT '#0B2D5D',
            secondary_color VARCHAR(20) NOT NULL DEFAULT '#007BFF',
            background_color VARCHAR(20) NOT NULL DEFAULT '#FFFFFF',
            dark_mode_policy VARCHAR(24) NOT NULL DEFAULT 'user_choice',
            font_family VARCHAR(60) NOT NULL DEFAULT 'default',
            force_direction VARCHAR(12) NOT NULL DEFAULT 'auto',
            intro_text VARCHAR(600) NOT NULL DEFAULT '',
            support_email VARCHAR(190) NOT NULL DEFAULT '',
            support_phone VARCHAR(40) NOT NULL DEFAULT '',
            privacy_url VARCHAR(255) NOT NULL DEFAULT '',
            terms_url VARCHAR(255) NOT NULL DEFAULT '',
            play_store_url VARCHAR(255) NOT NULL DEFAULT '',
            default_language VARCHAR(12) NOT NULL DEFAULT 'ar',
            allow_guest_browsing TINYINT(1) NOT NULL DEFAULT 1,
            push_notifications_enabled TINYINT(1) NOT NULL DEFAULT 1,
            show_support_contact TINYINT(1) NOT NULL DEFAULT 1,
            price_show_fees TINYINT(1) NOT NULL DEFAULT 1,
            price_show_discounts TINYINT(1) NOT NULL DEFAULT 1,
            price_show_taxes TINYINT(1) NOT NULL DEFAULT 0,
            seat_map_style VARCHAR(24) NOT NULL DEFAULT 'compact',
            seat_map_template VARCHAR(24) NOT NULL DEFAULT 'web_like',
            seat_map_orientation VARCHAR(16) NOT NULL DEFAULT 'portrait',
            seat_map_show_legend TINYINT(1) NOT NULL DEFAULT 1,
            seat_map_show_prices TINYINT(1) NOT NULL DEFAULT 1,
            seat_map_show_gender TINYINT(1) NOT NULL DEFAULT 1,
            seat_map_show_vehicle_shell TINYINT(1) NOT NULL DEFAULT 0,
            seat_map_max_columns TINYINT UNSIGNED NOT NULL DEFAULT 4,
            seat_numbering_visible TINYINT(1) NOT NULL DEFAULT 1,
            seat_numbering_format VARCHAR(12) NOT NULL DEFAULT 'arabic',
            seat_numbering_prefix VARCHAR(12) NOT NULL DEFAULT '',
            seat_numbering_start SMALLINT UNSIGNED NOT NULL DEFAULT 1,
            seat_numbering_order VARCHAR(20) NOT NULL DEFAULT 'row_major',
            seat_numbering_show_row_label TINYINT(1) NOT NULL DEFAULT 0,
            config_revision BIGINT UNSIGNED NOT NULL DEFAULT 1,
            active_env VARCHAR(24) NOT NULL DEFAULT 'production',
            api_url_development VARCHAR(255) NOT NULL DEFAULT '',
            api_url_staging VARCHAR(255) NOT NULL DEFAULT '',
            api_url_production VARCHAR(255) NOT NULL DEFAULT '',
            api_url_fallback VARCHAR(255) NOT NULL DEFAULT '',
            api_version VARCHAR(32) NOT NULL DEFAULT 'v1',
            connect_timeout_seconds SMALLINT UNSIGNED NOT NULL DEFAULT 15,
            response_timeout_seconds SMALLINT UNSIGNED NOT NULL DEFAULT 30,
            retry_max_attempts TINYINT UNSIGNED NOT NULL DEFAULT 1,
            sync_interval_minutes SMALLINT UNSIGNED NOT NULL DEFAULT 15,
            maintenance_mode TINYINT(1) NOT NULL DEFAULT 0,
            maintenance_message VARCHAR(600) NOT NULL DEFAULT '',
            last_connection_test_at DATETIME NULL,
            last_connection_test_status VARCHAR(60) NOT NULL DEFAULT '',
            last_connection_test_latency_ms INT UNSIGNED NULL,
            last_connection_test_http_code SMALLINT UNSIGNED NULL,
            last_connection_test_message VARCHAR(255) NOT NULL DEFAULT '',
            last_client_sync_at DATETIME NULL,
            last_config_updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
            trusted_api_hosts TEXT NULL,
            updated_by BIGINT UNSIGNED NULL,
            updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci");
        $this->database->pdo()->exec("INSERT IGNORE INTO android_app_settings (id, app_name, logo_path, splash_logo_path, intro_text, maintenance_message, api_url_production, trusted_api_hosts)
            VALUES (1, 'هيّا نسافر', 'uploads/site/haya-nusafir-logo.png', 'uploads/site/haya-nusafir-logo.png', 'تطبيق هيّا نسافر لحجز تذاكر الحافلات والنقل البري.', 'التطبيق تحت الصيانة حاليًا، يرجى المحاولة لاحقًا.', 'https://hayyansaffer.mihosting.site/api/v1/', '[\"hayyansaffer.mihosting.site\"]')");
    }

    private function assertManage(array $actor): void
    {
        if (!in_array('manage_android_app', $actor['permissions'] ?? [], true)
            && !in_array('manage_settings', $actor['permissions'] ?? [], true)
            && !in_array('super_admin', $actor['roles'] ?? [], true)) {
            Response::error('لا تملك صلاحية إدارة إعدادات تطبيق Android.', 'FORBIDDEN', 403);
        }
    }

    private function assertManageConnection(array $actor): void
    {
        if (!in_array('manage_android_connection', $actor['permissions'] ?? [], true)
            && !in_array('manage_settings', $actor['permissions'] ?? [], true)
            && !in_array('super_admin', $actor['roles'] ?? [], true)) {
            Response::error('لا تملك صلاحية تعديل أو اختبار اتصال خادم Android.', 'FORBIDDEN', 403);
        }
    }
}
