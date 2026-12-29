<?php

declare(strict_types=1);

/**
 * اختبار وظيفي لطبقة تسجيل الدخول باستخدام Google (GoogleAuthService) — طبقة الخادم.
 *
 * يتحقّق من:
 *   1) الإعدادات العامة بلا أسرار.
 *   2) إعدادات اللوحة (adminSettings) وبنيتها.
 *   3) حفظ الإعدادات + تشفير السر عبر SecretVault (اختبار ذهاب وعودة).
 *   4) مصادقة فعلية عبر رمز ID موقّع (مفاتيح JWKS مُحقونة) → إنشاء حساب + ربط هوية.
 *   5) إعادة المصادقة لنفس المعرّف الثابت (sub) → نفس المستخدم دون تكرار.
 *   6) زر «اختبار الاتصال» عبر دالة الجلب المُحقونة.
 *   7) رفض الرمز غير الصالح/غير المفعّل (في عملية منفصلة لتفادي إنهاء السكربت).
 *
 * التشغيل من جذر المشروع:
 *   C:\xampp\php\php.exe tests\google_auth_service_test.php
 *
 * ملاحظة: الاختبار يستعيد صف الإعدادات الأصلي ويحذف كل ما ينشئه في نهايته.
 */

use App\Classes\Database;
use App\Includes\GoogleAuthService;
use App\Includes\GoogleTokenVerifier;
use App\Includes\SecretVault;

const APP_ROOT = __DIR__ . '/..';

spl_autoload_register(static function (string $class): void {
    $prefixes = [
        'App\\Classes\\' => APP_ROOT . '/classes/',
        'App\\Includes\\' => APP_ROOT . '/includes/',
    ];
    foreach ($prefixes as $prefix => $directory) {
        if (str_starts_with($class, $prefix)) {
            $file = $directory . str_replace('\\', '/', substr($class, strlen($prefix))) . '.php';
            if (is_file($file)) {
                require_once $file;
            }
        }
    }
});

/** @var array<string,mixed> $appConfig */
$appConfig = require APP_ROOT . '/config/config.php';
date_default_timezone_set((string) ($appConfig['timezone'] ?? 'Asia/Aden'));

/** @var Database $database */
$database = require APP_ROOT . '/config/database.php';
$pdo = $database->pdo();

final class TestRunner
{
    public int $passed = 0;
    /** @var list<string> */
    public array $failures = [];

    public function assert(string $name, bool $condition, string $detail = ''): void
    {
        if ($condition) {
            $this->passed++;
            echo "  [PASS] {$name}\n";
            return;
        }
        $this->failures[] = $name . ($detail !== '' ? " — {$detail}" : '');
        echo "  [FAIL] {$name}" . ($detail !== '' ? " — {$detail}" : '') . "\n";
    }

    public function summary(): int
    {
        echo "\n----\n";
        echo "نجح: {$this->passed} | فشل: " . count($this->failures) . "\n";
        foreach ($this->failures as $failure) {
            echo "  - {$failure}\n";
        }
        return $this->failures === [] ? 0 : 1;
    }
}

/** @param array<string,mixed> $claims */
function makeIdToken(array $claims, \OpenSSLAsymmetricKey $privateKey, string $kid = 'test-kid-1'): string
{
    $b64url = static fn(string $data): string => rtrim(strtr(base64_encode($data), '+/', '-_'), '=');
    $header = $b64url(json_encode(['alg' => 'RS256', 'kid' => $kid, 'typ' => 'JWT']));
    $payload = $b64url(json_encode($claims));
    openssl_sign($header . '.' . $payload, $signature, $privateKey, OPENSSL_ALGO_SHA256);
    return $header . '.' . $payload . '.' . $b64url($signature);
}

/**
 * ينفّذ مصادقة في عملية PHP معزولة (لأن Response::error تُنهي التنفيذ).
 * يمرّر المعطيات عبر متغيّرات البيئة إلى ملف تشغيل مؤقّت.
 *
 * @return string مخرجات السكربت (JSON متوقعًا)
 */
function runIsolated(string $appRoot, array $env): string
{
    $runnerFile = sys_get_temp_dir() . '/rihla_google_iso_runner.php';
    $runnerSource = <<<'PHP'
<?php
declare(strict_types=1);
use App\Includes\GoogleAuthService;
use App\Includes\GoogleTokenVerifier;
$appRoot = (string) getenv('RIHLA_APP_ROOT');
spl_autoload_register(static function (string $class) use ($appRoot): void {
    $prefixes = ['App\\Classes\\' => $appRoot . '/classes/', 'App\\Includes\\' => $appRoot . '/includes/'];
    foreach ($prefixes as $prefix => $directory) {
        if (str_starts_with($class, $prefix)) {
            $file = $directory . str_replace('\\', '/', substr($class, strlen($prefix))) . '.php';
            if (is_file($file)) { require_once $file; }
        }
    }
});
$appConfig = require $appRoot . '/config/config.php';
$database = require $appRoot . '/config/database.php';
$fetcher = static function (string $url): string {
    $cache = (string) getenv('RIHLA_JWKS_FILE');
    return $cache !== '' && is_file($cache) ? (string) file_get_contents($cache) : '{}';
};
$cacheFile = (string) getenv('RIHLA_CACHE_FILE');
$service = new GoogleAuthService($database, new GoogleTokenVerifier($fetcher, $cacheFile !== '' ? $cacheFile : null));
$service->authenticate(['id_token' => (string) getenv('RIHLA_ID_TOKEN')]);
PHP;
    file_put_contents($runnerFile, $runnerSource);

    $env['RIHLA_APP_ROOT'] = $appRoot;
    $command = '"' . PHP_BINARY . '" ' . escapeshellarg($runnerFile);
    $descriptors = [1 => ['pipe', 'w'], 2 => ['pipe', 'w']];
    $environment = array_merge(getenv(), $env);
    $process = proc_open($command, $descriptors, $pipes, null, $environment);
    if (!is_resource($process)) {
        return '';
    }
    $output = (string) stream_get_contents($pipes[1]);
    $errors = (string) stream_get_contents($pipes[2]);
    fclose($pipes[1]);
    fclose($pipes[2]);
    proc_close($process);
    return trim($output . $errors);
}

$runner = new TestRunner();
$appRoot = str_replace('\\', '/', dirname(__DIR__));

// ---------------------------------------------------------------------------
// تحضير مفتاح RSA + JWKS مُحقون للتحقق من التوقيع محليًا.
// ---------------------------------------------------------------------------
$cnf = 'C:/xampp/php/extras/openssl/openssl.cnf';
$keyOptions = ['private_key_bits' => 2048, 'private_key_type' => OPENSSL_KEYTYPE_RSA];
if (is_file($cnf)) {
    putenv('OPENSSL_CONF=' . $cnf);
    $keyOptions['config'] = $cnf;
}
$privateKey = openssl_pkey_new($keyOptions);
if ($privateKey === false) {
    fwrite(STDERR, "تعذّر توليد مفتاح اختبار RSA.\n");
    exit(2);
}
$details = openssl_pkey_get_details($privateKey);
$jwksJson = json_encode([
    'keys' => [[
        'kty' => 'RSA', 'alg' => 'RS256', 'use' => 'sig', 'kid' => 'test-kid-1',
        'n' => rtrim(strtr(base64_encode($details['rsa']['n']), '+/', '-_'), '='),
        'e' => rtrim(strtr(base64_encode($details['rsa']['e']), '+/', '-_'), '='),
    ]],
], JSON_THROW_ON_ERROR);
$cacheFile = sys_get_temp_dir() . '/rihla_google_test_jwks.json';
file_put_contents($cacheFile, $jwksJson);
$fetcher = static fn(string $url): string => $jwksJson;

$verifier = new GoogleTokenVerifier($fetcher, $cacheFile);
$service = new GoogleAuthService($database, $verifier);
$actor = ['id' => 1, 'permissions' => ['manage_settings'], 'roles' => ['super_admin']];

// حفظ الصف الأصلي لاستعادته لاحقًا.
$restoreColumns = [
    'enabled', 'registration_enabled', 'auto_link_by_email', 'require_email_verified', 'otp_for_new_device',
    'default_role_code', 'link_locked_message', 'show_web', 'show_web_login', 'show_web_register', 'show_app',
    'button_order', 'button_text_ar', 'button_text_en', 'web_client_id', 'android_client_id', 'ios_client_id',
    'client_secret_ciphertext', 'hosted_domain', 'allowed_redirect_uris', 'application_package_name',
    'android_sha1', 'android_sha256', 'last_test_at', 'last_test_status', 'last_test_message',
];
$originalRow = $pdo->query('SELECT * FROM google_auth_settings WHERE id = 1')->fetch();
$maxLogId = (int) $pdo->query('SELECT COALESCE(MAX(id), 0) FROM google_login_logs')->fetchColumn();
$createdUserIds = [];
$testEmail = 'google.selftest.' . bin2hex(random_bytes(4)) . '@example.com';
$testSub = 'selftest-sub-' . bin2hex(random_bytes(6));
$testAudience = '1234567890-' . bin2hex(random_bytes(4)) . '.apps.googleusercontent.com';

$restore = static function () use ($pdo, $originalRow, $restoreColumns): void {
    if (!is_array($originalRow)) {
        return;
    }
    $assignments = implode(', ', array_map(static fn(string $column): string => "`{$column}` = :{$column}", $restoreColumns));
    $statement = $pdo->prepare("UPDATE google_auth_settings SET {$assignments} WHERE id = 1");
    $params = [];
    foreach ($restoreColumns as $column) {
        $params[$column] = $originalRow[$column] ?? null;
    }
    $statement->execute($params);
};

try {
    // -----------------------------------------------------------------------
    echo "== 1) الإعدادات العامة (بلا أسرار) ==\n";
    $public = $service->publicSettings();
    $runner->assert('publicSettings تُرجع مصفوفة', is_array($public));
    $runner->assert('لا تحتوي على أي حقل سرّي', !array_key_exists('client_secret', $public) && !array_key_exists('client_secret_ciphertext', $public));
    $runner->assert('مفاتيح العرض موجودة', isset($public['enabled'], $public['registration_enabled'], $public['web_client_id']));

    // -----------------------------------------------------------------------
    echo "\n== 2) إعدادات اللوحة (adminSettings) ==\n";
    $admin = $service->adminSettings($actor);
    $runner->assert('adminSettings تُرجع مصفوفة', is_array($admin));
    $runner->assert('تتضمن علم وجود السر (has_client_secret)', array_key_exists('has_client_secret', $admin));
    $runner->assert('تتضمن حالة اكتمال الإعداد (completeness)', isset($admin['completeness']['ready']));
    $runner->assert('لا تُسرّب السر النصّي الخام', !array_key_exists('client_secret_ciphertext', $admin));

    // -----------------------------------------------------------------------
    echo "\n== 3) حفظ الإعدادات + تشفير السر ==\n";
    $saved = $service->updateSettings($actor, [
        'enabled' => true,
        'registration_enabled' => true,
        'auto_link_by_email' => true,
        'require_email_verified' => true,
        'otp_for_new_device' => false,
        'default_role_code' => 'customer',
        'show_web' => true,
        'show_web_login' => true,
        'show_web_register' => true,
        'show_app' => true,
        'button_order' => 10,
        'web_client_id' => $testAudience,
        'client_secret' => 'selftest-secret-value',
    ]);
    $runner->assert('العلم enabled حُفظ', (int) $saved['enabled'] === 1);
    $runner->assert('معرّف عميل الويب حُفظ', $saved['web_client_id'] === $testAudience);
    $runner->assert('has_client_secret = true', $saved['has_client_secret'] === true);
    $runner->assert('السر مُقنّع ولا يساوي الخام', $saved['client_secret_masked'] !== 'selftest-secret-value' && $saved['client_secret_masked'] !== '');
    $runner->assert('الإعداد مكتمل (ready)', $saved['completeness']['ready'] === true);

    $storedCipher = (string) $pdo->query('SELECT client_secret_ciphertext FROM google_auth_settings WHERE id = 1')->fetchColumn();
    $runner->assert('السر مخزّن مشفّرًا (بادئة v1:)', str_starts_with($storedCipher, 'v1:'));
    $runner->assert('فكّ التشفير يعيد القيمة الأصلية', SecretVault::decrypt($storedCipher) === 'selftest-secret-value');

    // -----------------------------------------------------------------------
    echo "\n== 4) مصادقة فعلية → إنشاء حساب + ربط هوية ==\n";
    $claims = [
        'iss' => 'https://accounts.google.com',
        'aud' => $testAudience,
        'sub' => $testSub,
        'email' => $testEmail,
        'email_verified' => true,
        'name' => 'عميل اختبار Google',
        'iat' => time() - 10,
        'exp' => time() + 600,
    ];
    $token = makeIdToken($claims, $privateKey);
    $auth1 = $service->authenticate(['id_token' => $token]);
    $createdUserIds[] = (int) $auth1['user_id'];
    $runner->assert('أُنشئ حساب جديد (created=true)', $auth1['created'] === true);
    $runner->assert('معرّف المستخدم صالح', (int) $auth1['user_id'] > 0);

    $identityRow = $pdo->prepare('SELECT * FROM user_identities WHERE provider = :p AND provider_sub = :s LIMIT 1');
    $identityRow->execute(['p' => 'google', 's' => $testSub]);
    $identity = $identityRow->fetch();
    $runner->assert('سُجّلت هوية Google مربوطة بالمستخدم', is_array($identity) && (int) $identity['user_id'] === (int) $auth1['user_id']);
    $runner->assert('البريد مخزّن في الهوية', is_array($identity) && strtolower((string) $identity['email']) === strtolower($testEmail));

    $userRow = $pdo->prepare('SELECT status, email_verified_at FROM users WHERE id = :id');
    $userRow->execute(['id' => (int) $auth1['user_id']]);
    $user = $userRow->fetch();
    $runner->assert('حالة المستخدم active', is_array($user) && $user['status'] === 'active');
    $runner->assert('البريد موثّق (email_verified_at)', is_array($user) && $user['email_verified_at'] !== null);

    // -----------------------------------------------------------------------
    echo "\n== 5) إعادة المصادقة (نفس sub) → نفس الحساب بلا تكرار ==\n";
    $auth2 = $service->authenticate(['id_token' => makeIdToken($claims, $privateKey)]);
    $runner->assert('نفس معرّف المستخدم', (int) $auth2['user_id'] === (int) $auth1['user_id']);
    $runner->assert('created=false في المرة الثانية', $auth2['created'] === false);

    $countUsers = (int) $pdo->query("SELECT COUNT(*) FROM users WHERE LOWER(email) = LOWER(" . $pdo->quote($testEmail) . ')')->fetchColumn();
    $runner->assert('لا يوجد تكرار في جدول المستخدمين', $countUsers === 1);

    // -----------------------------------------------------------------------
    echo "\n== 6) حالة الربط + اختبار الاتصال ==\n";
    $identityForUser = $service->identityForUser((int) $auth1['user_id']);
    $runner->assert('identityForUser تُرجع الهوية', is_array($identityForUser) && (string) $identityForUser['provider_sub'] === $testSub);

    $probe = $service->testConnection($actor);
    $runner->assert('اختبار الاتصال ناجح (ok)', ($probe['status'] ?? '') === 'ok', (string) ($probe['message'] ?? ''));

    // -----------------------------------------------------------------------
    echo "\n== 7) رفض الرمز غير الصالح وغير المفعّل (عملية معزولة) ==\n";
    $badToken = makeIdToken(array_merge($claims, ['aud' => 'other.apps.googleusercontent.com']), $privateKey);
    $isolatedInvalid = runIsolated($appRoot, ['RIHLA_ID_TOKEN' => $badToken, 'RIHLA_JWKS_FILE' => $cacheFile, 'RIHLA_CACHE_FILE' => $cacheFile]);
    $runner->assert('الرمز غير الصالح يُرفض بـ GOOGLE_TOKEN_INVALID', str_contains($isolatedInvalid, 'GOOGLE_TOKEN_INVALID'), $isolatedInvalid);

    $pdo->exec('UPDATE google_auth_settings SET enabled = 0 WHERE id = 1');
    $isolatedDisabled = runIsolated($appRoot, ['RIHLA_ID_TOKEN' => 'any', 'RIHLA_JWKS_FILE' => $cacheFile, 'RIHLA_CACHE_FILE' => $cacheFile]);
    $runner->assert('الميزة المعطّلة تردّ GOOGLE_DISABLED', str_contains($isolatedDisabled, 'GOOGLE_DISABLED'), $isolatedDisabled);
} finally {
    // تنظيف: حذف بيانات الاختبار ثم استعادة صف الإعدادات الأصلي.
    foreach ($createdUserIds as $userId) {
        $pdo->prepare('DELETE FROM user_identities WHERE user_id = :id')->execute(['id' => $userId]);
        $pdo->prepare('DELETE FROM user_roles WHERE user_id = :id')->execute(['id' => $userId]);
        $pdo->prepare('DELETE FROM customers WHERE user_id = :id')->execute(['id' => $userId]);
        $pdo->prepare('DELETE FROM users WHERE id = :id')->execute(['id' => $userId]);
    }
    $pdo->prepare('DELETE FROM google_login_logs WHERE id > :max')->execute(['max' => $maxLogId]);
    $restore();
    @unlink($cacheFile);
    @unlink(sys_get_temp_dir() . '/rihla_google_iso_runner.php');
}

exit($runner->summary());
