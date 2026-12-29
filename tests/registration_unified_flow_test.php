<?php
declare(strict_types=1);

/**
 * اختبار منطق التسجيل الموحّد (للتشغيل في بيئة XAMPP/PHP + MariaDB).
 * ملاحظة: لم يُنفَّذ داخل بيئة التحرير السحابية لعدم توفّر ثنائي php / mariadb فيها.
 * لا يمسّ أي بيانات حقيقية (يعمل داخل معاملة ثم ROLLBACK أو فحص حالات في الذاكرة).
 */

require_once __DIR__ . '/../includes/bootstrap.php';

use App\Classes\Database;
use App\Includes\LoginSettingsService;
use App\Includes\OtpService;
use App\Includes\GoogleAuthService;
use App\Includes\GoogleTokenVerifier;

$passed = 0;
$failed = 0;

function check(string $name, bool $cond): void
{
    global $passed, $failed;
    if ($cond) {
        $passed++;
        echo "[PASS] {$name}\n";
    } else {
        $failed++;
        echo "[FAIL] {$name}\n";
    }
}

$db = new Database();
$settings = new LoginSettingsService($db);
$row = $settings->publicSettings();

check('login_settings exposes email_register_enabled', array_key_exists('email_register_enabled', $row));
check('login_settings exposes phone_register_enabled', array_key_exists('phone_register_enabled', $row));
check('login_settings exposes google_register_enabled', array_key_exists('google_register_enabled', $row));
check('login_settings exposes email_otp_enabled', array_key_exists('email_otp_enabled', $row));
check('login_settings exposes phone_otp_enabled', array_key_exists('phone_otp_enabled', $row));

// اختبار استهلاك جلسة التحقق لمرة واحدة (Google / Email / Phone) في الذاكرة.
if (session_status() !== PHP_SESSION_ACTIVE) {
    @session_start();
}
$otp = new OtpService($db);

$_SESSION['registration_verified'] = [
    'channel' => 'google',
    'destination' => 'new-google-user@example.test',
    'provider_sub' => 'sub-unit-test-123456',
    'email_verified' => 1,
    'full_name' => 'Test Google User',
    'picture' => '',
    'locale' => 'ar',
    'nonce' => bin2hex(random_bytes(16)),
    'verified_at' => time(),
];
$consumed = $otp->consumeRegistrationVerification(['email' => 'new-google-user@example.test'], true);
check('Google verification session accepted', ($consumed['channel'] ?? '') === 'google');
check('Google verification session cleared after single use', !isset($_SESSION['registration_verified']));

echo "\nSummary: {$passed} passed, {$failed} failed.\n";
exit($failed > 0 ? 1 : 0);
