<?php
declare(strict_types=1);

/**
 * اختبار الترحيل 22 (20261227_22_android_remote_control_sync.sql) + Rollback
 * على قاعدة Staging فقط.
 *
 * لا يُشغَّل إطلاقًا على قاعدة الإنتاج:
 *   - يتطلّب تزويد DSN صريح عبر متغيّر البيئة HAYYA_STAGING_DSN.
 *   - يرفض العمل على قاعدة اسمها 'rihla' (قاعدة التطوير/الإنتاج) إلا إذا ضُبط
 *     HAYYA_ALLOW_NON_STAGING=1 صراحةً.
 *
 * الاستخدام (Windows PowerShell):
 *   $env:HAYYA_STAGING_DSN="mysql:host=127.0.0.1;port=3307;dbname=hayya_staging;charset=utf8mb4"
 *   $env:HAYYA_STAGING_DB_USER="root"
 *   $env:HAYYA_STAGING_DB_PASS=""
 *   C:\xampp\php\php.exe tests\migration_22_staging_test.php
 *
 * إن لم يُزوَّد DSN فسيُطبع SKIPPED (لا ادّعاء نجاح).
 */

if (PHP_SAPI !== 'cli') {
    fwrite(STDERR, "هذا الملف مخصص لسطر الأوامر فقط.\n");
    exit(1);
}

$root = dirname(__DIR__);
$migrationFile = $root . '/database/migrations/20261227_22_android_remote_control_sync.sql';
$rollbackFile = $root . '/database/migrations/20261227_22_android_remote_control_sync_rollback.sql';

foreach ([$migrationFile, $rollbackFile] as $f) {
    if (!is_file($f)) {
        fwrite(STDERR, "ملف مفقود: {$f}\n");
        exit(2);
    }
}

$dsn = trim((string) getenv('HAYYA_STAGING_DSN'));
if ($dsn === '') {
    fwrite(STDOUT, "SKIPPED: لم يُزوَّد HAYYA_STAGING_DSN — اختبار Staging يتطلّب قاعدة منفصلة.\n");
    fwrite(STDOUT, "زيّن المتغيّرات ثم أعد التشغيل، ولا تعتمد على قاعدة الإنتاج إطلاقًا.\n");
    exit(0);
}

$dbName = '';
if (preg_match('/dbname=([^;]+)/i', $dsn, $m) === 1) {
    $dbName = trim($m[1]);
}
$allowNonStaging = getenv('HAYYA_ALLOW_NON_STAGING') === '1';
if ($dbName === '' || (strtolower($dbName) === 'rihla' && !$allowNonStaging)) {
    fwrite(STDERR, "أمان: القاعدة '{$dbName}' ليست Staging صريحة (أو تساوي 'rihla'). رُفض التنفيذ.\n");
    fwrite(STDERR, "استخدم قاعدة Staging منفصلة. للتجاوز الواعي فقط: HAYYA_ALLOW_NON_STAGING=1.\n");
    exit(3);
}

try {
    $pdo = new PDO($dsn, (string) getenv('HAYYA_STAGING_DB_USER'), (string) getenv('HAYYA_STAGING_DB_PASS'), [
        PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
        PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
        PDO::MYSQL_ATTR_INIT_COMMAND => 'SET NAMES utf8mb4',
    ]);
} catch (Throwable $e) {
    fwrite(STDERR, "تعذّر الاتصال بقاعدة Staging: {$e->getMessage()}\n");
    exit(4);
}

$pass = 0;
$fail = 0;
function check(string $label, bool $ok): void
{
    global $pass, $fail;
    if ($ok) {
        $pass++;
        fwrite(STDOUT, "  [PASS] {$label}\n");
    } else {
        $fail++;
        fwrite(STDOUT, "  [FAIL] {$label}\n");
    }
}

/** تنفيذ ملف SQL بيانًا بيانًا (يتجاهل الأسطر التعليقية والبيانات الفارغة). */
function runSqlFile(PDO $pdo, string $path): void
{
    $raw = (string) file_get_contents($path);
    $lines = preg_split('/\r\n|\r|\n/', $raw) ?: [];
    $clean = [];
    foreach ($lines as $line) {
        if (str_starts_with(ltrim($line), '--')) {
            continue;
        }
        $clean[] = $line;
    }
    $body = implode("\n", $clean);
    foreach (explode(';', $body) as $stmt) {
        $stmt = trim($stmt);
        if ($stmt !== '') {
            $pdo->exec($stmt);
        }
    }
}

function tableExists(PDO $pdo, string $db, string $table): bool
{
    $st = $pdo->prepare('SELECT COUNT(*) AS c FROM information_schema.tables WHERE table_schema = :d AND table_name = :t');
    $st->execute([':d' => $db, ':t' => $table]);
    return ((int) ($st->fetch()['c'] ?? 0)) > 0;
}

/** @return list<string> */
function columnNames(PDO $pdo, string $db, string $table): array
{
    $st = $pdo->prepare('SELECT column_name FROM information_schema.columns WHERE table_schema = :d AND table_name = :t');
    $st->execute([':d' => $db, ':t' => $table]);
    return array_map(static fn ($r) => strtolower((string) $r['column_name']), $st->fetchAll());
}

$settingsNew = ['config_revision','active_env','api_url_fallback','retry_max_attempts','sync_interval_minutes','app_description','dark_mode_policy','font_family','force_direction','price_show_fees','price_show_discounts','price_show_taxes','last_connection_test_latency_ms','last_connection_test_http_code','last_connection_test_message','last_client_sync_at','last_config_updated_at'];
$versionsNew = ['latest_build_number','min_build_number','apk_sha256','apk_signer_sha256','release_notes','published_at','is_disabled'];

fwrite(STDOUT, "== اختبار الترحيل 22 على Staging (قاعدة: {$dbName}) ==\n");

// 0) شروط مسبقة
check('جدول android_app_settings موجود', tableExists($pdo, $dbName, 'android_app_settings'));
check('جدول android_app_versions موجود', tableExists($pdo, $dbName, 'android_app_versions'));

// 1) حالة ما قبل الترحيل
$beforeSettings = columnNames($pdo, $dbName, 'android_app_settings');
$beforeVersions = columnNames($pdo, $dbName, 'android_app_versions');
fwrite(STDOUT, "-- قبل الترحيل: releases=" . (tableExists($pdo, $dbName, 'android_app_releases') ? 'موجود' : 'مفقود') . "\n");

// 2) تنفيذ الترحيل
try {
    runSqlFile($pdo, $migrationFile);
    check('تنفيذ ملف الترحيل 22', true);
} catch (Throwable $e) {
    check('تنفيذ ملف الترحيل 22 (' . $e->getMessage() . ')', false);
}

// 3) تحقّق ما بعد الترحيل
$afterSettings = columnNames($pdo, $dbName, 'android_app_settings');
$afterVersions = columnNames($pdo, $dbName, 'android_app_versions');
check('أُنشئ جدول android_app_releases', tableExists($pdo, $dbName, 'android_app_releases'));
foreach ($settingsNew as $col) {
    check("عمود android_app_settings.{$col}", in_array(strtolower($col), $afterSettings, true));
}
foreach ($versionsNew as $col) {
    check("عمود android_app_versions.{$col}", in_array(strtolower($col), $afterVersions, true));
}

// 4) بذر الإصدار إن وُجد صف id=1
$hasRow = false;
try {
    $st = $pdo->query('SELECT COUNT(*) AS c FROM android_app_versions WHERE id = 1');
    $hasRow = ((int) ($st->fetch()['c'] ?? 0)) > 0;
} catch (Throwable $e) {
    $hasRow = false;
}
if ($hasRow) {
    $st = $pdo->query('SELECT COUNT(*) AS c FROM android_app_releases');
    check('بذر إصدار حالي في android_app_releases', ((int) ($st->fetch()['c'] ?? 0)) >= 1);
} else {
    fwrite(STDOUT, "  [INFO] لا صف id=1 في android_app_versions — تجاوز فحص البذر.\n");
}

// 5) اختبار التراجع
try {
    runSqlFile($pdo, $rollbackFile);
    check('تنفيذ ملف Rollback', true);
} catch (Throwable $e) {
    check('تنفيذ ملف Rollback (' . $e->getMessage() . ')', false);
}
$rbSettings = columnNames($pdo, $dbName, 'android_app_settings');
$rbVersions = columnNames($pdo, $dbName, 'android_app_versions');
check('حُذف جدول android_app_releases', !tableExists($pdo, $dbName, 'android_app_releases'));
$rollbackClean = true;
foreach (array_merge($settingsNew, $versionsNew) as $col) {
    if (in_array(strtolower($col), $rbSettings, true) || in_array(strtolower($col), $rbVersions, true)) {
        $rollbackClean = false;
        break;
    }
}
check('أُزيلت كل الأعمدة المضافة بالتراجع', $rollbackClean);
// الأعمدة السابقة الأصلية يجب أن تبقى
$preserved = true;
foreach (array_diff($beforeSettings, $settingsNew) as $col) {
    if (!in_array($col, $rbSettings, true)) {
        $preserved = false;
        break;
    }
}
check('أعمدة android_app_settings الأصلية محفوظة بعد التراجع', $preserved);

// 6) إعادة الترحيل (Idempotency)
try {
    runSqlFile($pdo, $migrationFile);
    check('إعادة تنفيذ الترحيل (idempotent)', true);
} catch (Throwable $e) {
    check('إعادة تنفيذ الترحيل (' . $e->getMessage() . ')', false);
}
$reSettings = columnNames($pdo, $dbName, 'android_app_settings');
$allReAdded = true;
foreach ($settingsNew as $col) {
    if (!in_array(strtolower($col), $reSettings, true)) {
        $allReAdded = false;
        break;
    }
}
check('بعد إعادة الترحيل: كل الأعمدة موجودة', $allReAdded);

fwrite(STDOUT, "----\nنجح: {$pass} | فشل: {$fail}\n");
exit($fail === 0 ? 0 : 5);
