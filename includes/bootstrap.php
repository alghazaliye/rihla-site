<?php
declare(strict_types=1);

use App\Classes\Database;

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

if (!is_file(APP_ROOT . '/config/config.php')) {
    http_response_code(503);
    exit('لم يتم إعداد ملف config/config.php بعد. راجع INSTALL_AR.md.');
}

/** @var array<string, mixed> $appConfig */
$appConfig = require APP_ROOT . '/config/config.php';
date_default_timezone_set((string) ($appConfig['timezone'] ?? 'Asia/Aden'));

$forwardedProto = strtolower(trim(explode(',', (string) ($_SERVER['HTTP_X_FORWARDED_PROTO'] ?? ''))[0]));
$secureRequest = (!empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off')
    || $forwardedProto === 'https'
    || str_starts_with(strtolower((string) ($appConfig['app_url'] ?? '')), 'https://');
ini_set('session.use_strict_mode', '1');
ini_set('session.use_cookies', '1');
ini_set('session.use_only_cookies', '1');
ini_set('session.use_trans_sid', '0');
ini_set('session.gc_maxlifetime', '3600');
session_name((string) ($appConfig['session_name'] ?? 'bus_booking_session'));
session_set_cookie_params([
    'httponly' => true,
    'secure' => $secureRequest,
    'samesite' => 'Lax',
    'path' => '/',
]);
session_start();

/** @var Database $database */
$database = require APP_ROOT . '/config/database.php';

/** @var \App\Includes\LanguageService $languageService */
$languageService = new \App\Includes\LanguageService($database);
if (!function_exists('__')) {
    /** @param array<string, scalar> $replace */
    function __(string $key, ?string $fallback = null, array $replace = []): string
    {
        global $languageService;
        return $languageService->translate($key, $fallback, $replace);
    }
}
