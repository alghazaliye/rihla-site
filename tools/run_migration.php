<?php
declare(strict_types=1);

/**
 * مشغّل ترحيلات CMS يدوي/CLI فقط.
 * لا يُستدعى من Apache أو من أي endpoint HTTP.
 * الاستخدام: C:\xampp\php\php.exe tools/run_migration.php 20261226_17_cms_content_schema.sql
 */

if (PHP_SAPI !== 'cli') {
    fwrite(STDERR, "هذا الملف مخصص لسطر الأوامر فقط.\n");
    exit(1);
}

$filename = $argv[1] ?? '';
if (!preg_match('/^20\d{6}_\d{2}_[a-z0-9_-]+\.sql$/i', $filename)) {
    fwrite(STDERR, "استخدم اسم ملف ترحيل صالحًا من database/migrations.\n");
    exit(2);
}

$root = dirname(__DIR__);
$migrationPath = $root . DIRECTORY_SEPARATOR . 'database' . DIRECTORY_SEPARATOR . 'migrations' . DIRECTORY_SEPARATOR . basename($filename);
if (!is_file($migrationPath)) {
    fwrite(STDERR, "ملف الترحيل غير موجود.\n");
    exit(3);
}

/** @var array<string, mixed> $appConfig */
$appConfig = require $root . '/config/config.php';
$db = $appConfig['database'] ?? [];
$dsn = sprintf(
    'mysql:host=%s;port=%d;dbname=%s;charset=%s',
    (string) ($db['host'] ?? '127.0.0.1'),
    (int) ($db['port'] ?? 3306),
    (string) ($db['name'] ?? ''),
    (string) ($db['charset'] ?? 'utf8mb4')
);

$pdo = new PDO($dsn, (string) ($db['username'] ?? ''), (string) ($db['password'] ?? ''), [
    PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
    PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
    PDO::MYSQL_ATTR_INIT_COMMAND => 'SET NAMES utf8mb4',
]);

$sql = trim((string) file_get_contents($migrationPath));
if ($sql === '') {
    fwrite(STDERR, "ملف الترحيل فارغ.\n");
    exit(4);
}

try {
    $pdo->exec($sql);
    fwrite(STDOUT, "تم تنفيذ الترحيل: {$filename}\n");
} catch (Throwable $exception) {
    fwrite(STDERR, "فشل الترحيل: {$exception->getMessage()}\n");
    exit(5);
}
