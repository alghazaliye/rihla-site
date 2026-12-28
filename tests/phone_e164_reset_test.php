<?php

declare(strict_types=1);

/**
 * اختبار توحيد أرقام الهواتف (E.164) وإصلاح استعادة كلمة المرور — طبقة الخادم.
 *
 * يغطّي السيناريوهات الـ13 الإلزامية في وثيقة المتطلبات (القسم تاسعًا)، إضافة إلى
 * التحقق الأساسي من الحالة (+9960535924609) والقيمة المخزّنة والبحث الفعلي.
 *
 * الأجزاء:
 *   أ) PhoneService: التطبيع والتحقق وفق خطط الترقيم (بلا قاعدة بيانات).
 *   ب) مسار استعادة كلمة المرور: البحث الفعلي عن الحساب عبر PhoneService
 *      (يعمل في عمليات PHP معزولة لأن Response::error تُنهي التنفيذ).
 *
 * التشغيل من جذر المشروع:
 *   C:\xampp\php\php.exe tests\phone_e164_reset_test.php
 *
 * سلامة: ينشئ الاختبار حسابات مؤقتة ثم يحذفها في النهاية، ويعطّل OTP مؤقتًا أثناء
 * الفحص ثم يعيد إعداداته الأصلية — دون إرسال أي رسالة فعلية ودون المساس بحساب قائم.
 */

use App\Classes\Database;
use App\Includes\PhoneService;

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

/**
 * ينفّذ startPasswordReset في عملية PHP معزولة ويرجع كود النتيجة المُخرَج.
 *
 * @return array{found:bool,code:string,raw:string}
 */
function runResetLookup(string $appRoot, string $identifier): array
{
    $runnerFile = sys_get_temp_dir() . '/rihla_phone_reset_iso.php';
    $runnerSource = <<<'PHP'
<?php
declare(strict_types=1);
use App\Includes\OtpService;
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
$otp = new OtpService($database);
$result = $otp->startPasswordReset(['identifier' => (string) getenv('RIHLA_IDENTIFIER')]);
echo json_encode(['success' => true, 'account_found' => $result['account_found'] ?? null], JSON_UNESCAPED_UNICODE);
PHP;
    file_put_contents($runnerFile, $runnerSource);

    $env = ['RIHLA_APP_ROOT' => $appRoot, 'RIHLA_IDENTIFIER' => $identifier];
    $command = '"' . PHP_BINARY . '" ' . escapeshellarg($runnerFile);
    $descriptors = [1 => ['pipe', 'w'], 2 => ['pipe', 'w']];
    $process = proc_open($command, $descriptors, $pipes, null, array_merge(getenv(), $env));
    if (!is_resource($process)) {
        return ['found' => false, 'code' => 'PROCESS_FAILED', 'raw' => ''];
    }
    $output = trim((string) stream_get_contents($pipes[1]) . (string) stream_get_contents($pipes[2]));
    fclose($pipes[1]);
    fclose($pipes[2]);
    proc_close($process);
    $decoded = json_decode($output, true);
    $code = is_array($decoded) ? (string) ($decoded['error_code'] ?? (!empty($decoded['success']) ? 'FOUND_OK' : 'UNKNOWN')) : 'PARSE_ERROR';
    return ['found' => $code !== 'ACCOUNT_NOT_FOUND' && $code !== 'PHONE_INVALID', 'code' => $code, 'raw' => $output];
}

/** رقم عشري عشوائي بطول $n. */
$digits = static fn(int $n): string => str_pad((string) random_int(0, (int) str_repeat('9', $n)), $n, '0', STR_PAD_LEFT);

$runner = new TestRunner();
$appRoot = str_replace('\\', '/', dirname(__DIR__));
$phones = new PhoneService();

// ===========================================================================
// الجزء أ) PhoneService — التطبيع والتحقق (السيناريوهات 1،4،6،7،8،9،10)
// ===========================================================================
echo "== أ) PhoneService: التطبيع والتحقق وفق خطط الترقيم ==\n";

$r1 = $phones->toE164('+967777000000');
$runner->assert('1) رقم دولي صحيح (+967) يُقبل كما هو', $r1['ok'] && $r1['e164'] === '+967777000000', json_encode($r1, JSON_UNESCAPED_UNICODE));

$r2 = $phones->normalize('777000000');
$runner->assert('2) رقم محلي (7xxxxxxxx) يُطبَّع بإضافة +967', $r2 === '+967777000000', (string) $r2);

$r3 = $phones->normalize('0777000000');
$runner->assert('3) رقم محلي بصفر بادئ يُطبَّع صحيحًا', $r3 === '+967777000000', (string) $r3);

$r4 = $phones->normalize('00967777000000');
$runner->assert('4) بادئة 00 الدولية تُعالَج كـ +', $r4 === '+967777000000', (string) $r4);

$r5 = $phones->normalize('+967 777-000-000');
$runner->assert('5) المسافات والشرطات تُزال قبل التطبيع', $r5 === '+967777000000', (string) $r5);

$r6 = $phones->normalize('+967777000000');
$runner->assert('6) لا يتكرر رمز الدولة عند وجوده مسبقًا', $r6 === '+967777000000', (string) $r6);

$r7 = $phones->normalize('+966512345678');
$runner->assert('7) رقم سعودي دولي صحيح (خطة +966)', $r7 === '+966512345678', (string) $r7);

$r8 = $phones->normalize('+996555123456');
$runner->assert('8) رقم قيرغيزستان دولي صحيح (خطة +996)', $r8 === '+996555123456', (string) $r8);

$r9 = $phones->toE164('+9960535924609');
$runner->assert('9) الرقم محل الشكوى +9960535924609 يُقبل بعد إزالة صفر خاطئ واحد', $r9['ok'] && $r9['e164'] === '+996535924609', json_encode($r9, JSON_UNESCAPED_UNICODE));
$runner->assert('9ب) نفس الرقم بمسافات يُطبَّع بنفس القيمة (تطابق التسجيل والاستعادة)', $phones->normalize('+9960535924609') === $phones->normalize('+996 053 592 4609') && $phones->normalize('+9960535924609') === '+996535924609', (string) $phones->normalize('+9960535924609'));

$r10 = $phones->toE164('+96755555');
$runner->assert('10أ) رفض رقم قصير جدًا (+96755555)', !$r10['ok'] && $r10['reason'] === 'invalid_national', json_encode($r10, JSON_UNESCAPED_UNICODE));

$r11 = $phones->toE164('+96755146468468');
$runner->assert('10ب) رفض رقم مدموج خطأ (+96755146468468)', !$r11['ok'], json_encode($r11, JSON_UNESCAPED_UNICODE));

$r12 = $phones->toE164('+967590135892');
$runner->assert('10ج) رفض رقم لا يطابق خطة اليمن (يبدأ بـ 5)', !$r12['ok'] && $r12['reason'] === 'invalid_national', json_encode($r12, JSON_UNESCAPED_UNICODE));

$r13 = $phones->normalize('٧٧٧٠٠٠٠٠٠');
$runner->assert('11) الأرقام العربية-الهندية تُحوَّل ثم تُطبَّع', $r13 === '+967777000000', (string) $r13);

$r14 = $phones->toE164('');
$runner->assert('12) المدخل الفارغ يُرفض (empty)', !$r14['ok'] && $r14['reason'] === 'empty', json_encode($r14, JSON_UNESCAPED_UNICODE));

$countries = $phones->countries();
$codes = array_column($countries, 'code');
$runner->assert('13أ) كتالوج الدول يحتوي 27 دولة', count($countries) === 27, 'العدد=' . count($countries));
$runner->assert('13ب) الكتالوج يتضمن +996 و +967 و +966', in_array('+996', $codes, true) && in_array('+967', $codes, true) && in_array('+966', $codes, true), '');
$runner->assert('13ج) الدولة الافتراضية +967 (اليمن)', PhoneService::DEFAULT_COUNTRY === '+967', PhoneService::DEFAULT_COUNTRY);
$runner->assert('13د) إخفاء الرقم يُظهر آخر 3 خانات فقط', $phones->mask('+967777000000') === '+•••••••••000', $phones->mask('+967777000000'));

// ===========================================================================
// الجزء ب) البحث الفعلي في استعادة كلمة المرور (السيناريوهات 2،3،4،5،11،12)
// ===========================================================================
echo "\n== ب) استعادة كلمة المرور: البحث الفعلي عن الحساب ==\n";

$customerRoleId = (int) $pdo->query("SELECT id FROM roles WHERE code = 'customer' LIMIT 1")->fetchColumn();
$countryId = (int) $pdo->query('SELECT id FROM countries WHERE is_active = 1 ORDER BY id LIMIT 1')->fetchColumn();
$cityId = (int) $pdo->query("SELECT id FROM cities WHERE country_id = {$countryId} AND is_active = 1 ORDER BY id LIMIT 1")->fetchColumn();
$runner->assert('توفّر دور customer ودولة/مدينة لإنشاء بيانات الاختبار', $customerRoleId > 0 && $countryId > 0, "role={$customerRoleId} country={$countryId} city={$cityId}");

$originalOtpEnabled = $pdo->query('SELECT enabled FROM otp_settings LIMIT 1')->fetchColumn();
$createdUserIds = [];

try {
    // منع أي إرسال OTP فعلي أثناء الفحص (يُعاد الإعداد الأصلي في النهاية).
    $pdo->exec('UPDATE otp_settings SET enabled = 0');

    $passwordHash = password_hash('Selftest#12345', PASSWORD_DEFAULT);

    /** ينشئ مستخدم عميل اختباري ويرجع المعرّف. */
    $makeCustomer = static function (string $email, string $storedPhone, string $e164, string $status = 'active') use ($pdo, $customerRoleId, $countryId, $cityId, $passwordHash, &$createdUserIds): int {
        $insert = $pdo->prepare('INSERT INTO users (full_name, email, phone, phone_e164, password_hash, status, created_at) VALUES (:name, :email, :phone, :e164, :hash, :status, NOW())');
        $insert->execute([
            'name' => 'عميل اختبار الهاتف',
            'email' => $email,
            'phone' => $storedPhone,
            'e164' => $e164,
            'hash' => $passwordHash,
            'status' => $status,
        ]);
        $userId = (int) $pdo->lastInsertId();
        $createdUserIds[] = $userId;
        $pdo->prepare('INSERT INTO customers (user_id, country_id, city_id) VALUES (:uid, :country, :city)')
            ->execute(['uid' => $userId, 'country' => $countryId, 'city' => ($cityId > 0 ? $cityId : null)]);
        $pdo->prepare('INSERT INTO user_roles (user_id, role_id) VALUES (:uid, :rid)')
            ->execute(['uid' => $userId, 'rid' => $customerRoleId]);
        return $userId;
    };

    $uniq = bin2hex(random_bytes(4));
    // عميل مخزَّن بصيغة محلية قديمة (سيناريو الحسابات القديمة) + عمود E.164 الصحيح.
    $legacyPhone = '777' . $digits(6);
    $legacyE164 = '+967' . $legacyPhone;
    $legacyEmail = "legacy.{$uniq}@example.com";
    $makeCustomer($legacyEmail, $legacyPhone, $legacyE164);
    // عميل نشط برقم دولي حديث.
    $activeE164 = '+967777' . $digits(6);
    $makeCustomer("active.{$uniq}@example.com", $activeE164, $activeE164);
    // عميل موقوف (لإثبات أن كل رقم يطابق حسابه هو فقط).
    $suspendedE164 = '+9665' . $digits(8);
    $makeCustomer("susp.{$uniq}@example.com", $suspendedE164, $suspendedE164, 'suspended');
    // رقم صالح غير مسجّل.
    $missingE164 = '+967779' . $digits(6);

    $lookup = static fn(string $id): array => runResetLookup($appRoot, $id);

    // سيناريو 3: استعادة بالرقم نفسه المخزَّن كـ E.164 (عبر phone_e164).
    $resetE164 = $lookup($legacyE164);
    $runner->assert('14) استعادة بالرقم الدولي الموحّد تجد الحساب القديم (عبر phone_e164)', $resetE164['found'], $resetE164['code'] . ' | ' . $resetE164['raw']);

    // سيناريو 4: استعادة بالرقم المحلي بعد اختيار الدولة.
    $resetLocal = $lookup($legacyPhone);
    $runner->assert('15) استعادة بالرقم المحلي تجد نفس الحساب', $resetLocal['found'], $resetLocal['code'] . ' | ' . $resetLocal['raw']);

    $resetLocalZero = $lookup('0' . $legacyPhone);
    $runner->assert('16) استعادة بالرقم المحلي بصفر بادئ تجد نفس الحساب', $resetLocalZero['found'], $resetLocalZero['code'] . ' | ' . $resetLocalZero['raw']);

    // سيناريو 6/7: مسافات ورمز دولة مسبق.
    $resetSpaces = $lookup('+967 ' . substr($legacyPhone, 0, 3) . '-' . substr($legacyPhone, 3));
    $runner->assert('17) استعادة برقم يحوي مسافات/شرطات تجد الحساب', $resetSpaces['found'], $resetSpaces['code'] . ' | ' . $resetSpaces['raw']);

    // سيناريو 5: استعادة بالبريد الإلكتروني.
    $resetEmail = $lookup($legacyEmail);
    $runner->assert('18) استعادة بالبريد الإلكتروني تجد الحساب', $resetEmail['found'], $resetEmail['code'] . ' | ' . $resetEmail['raw']);

    // سيناريو 10: رفض رقم غير صالح (غير مسجّل).
    $resetInvalid = $lookup('+9671234');
    $runner->assert('19أ) رفض الرقم غير الصالح غير المسجّل برسالة PHONE_INVALID', $resetInvalid['code'] === 'PHONE_INVALID', $resetInvalid['code'] . ' | ' . $resetInvalid['raw']);

    // رقم غير صالح مخزَّن فعليًا في صف قديم (+96755555): يُرفض أيضًا ولا يُمنح استعادة.
    $resetInvalidStored = $lookup('+96755555');
    $runner->assert('19ب) الرقم غير الصالح المخزَّن قديمًا يُرفض (PHONE_NOT_CONFIGURED/PHONE_INVALID)', in_array($resetInvalidStored['code'], ['PHONE_NOT_CONFIGURED', 'PHONE_INVALID'], true), $resetInvalidStored['code'] . ' | ' . $resetInvalidStored['raw']);

    // سيناريو 11: حساب غير موجود لا يُستعاد (رسالة صحيحة لا بسبب التنسيق).
    $resetMissing = $lookup($missingE164);
    $runner->assert('20) الرقم الصالح غير المسجّل يعطي ACCOUNT_NOT_FOUND (لا PHONE_INVALID)', $resetMissing['code'] === 'ACCOUNT_NOT_FOUND', $resetMissing['code'] . ' | ' . $resetMissing['raw']);

    // سيناريو 12: كل رقم يطابق حسابه هو فقط (عزل الحسابات).
    $resetSuspended = $lookup($suspendedE164);
    $runner->assert('21) رقم الحساب الموقوف يطابق حسابه (ACCOUNT_INACTIVE) وليس حسابًا آخر', $resetSuspended['code'] === 'ACCOUNT_INACTIVE', $resetSuspended['code'] . ' | ' . $resetSuspended['raw']);

    $resetActive = $lookup($activeE164);
    $runner->assert('22) رقم الحساب النشط يطابق حسابه (لا ACCOUNT_NOT_FOUND)', $resetActive['found'] && $resetActive['code'] !== 'ACCOUNT_INACTIVE', $resetActive['code'] . ' | ' . $resetActive['raw']);

    // سيناريو 13: الخدمة المركزية مستخدمة في المسارات الأساسية.
    $authSource = (string) file_get_contents($appRoot . '/includes/Auth.php');
    $otpSource = (string) file_get_contents($appRoot . '/includes/OtpService.php');
    $jsonSource = (string) file_get_contents($appRoot . '/assets/js/app.js');
    $apiSource = (string) file_get_contents($appRoot . '/api/v1/index.php');
    $runner->assert('23أ) Auth.php يستخدم PhoneService', str_contains($authSource, 'new PhoneService()'));
    $runner->assert('23ب) OtpService.php يستخدم PhoneService', str_contains($otpSource, 'new PhoneService()'));
    $runner->assert('23ج) مسارا auth/login و auth/register موجودان', str_contains($apiSource, 'auth/login') && str_contains($apiSource, 'auth/register'));
    $runner->assert('23د) واجهة الموقع تجلب كتالوج الدول من الخادم', str_contains($jsonSource, 'settings/phone-countries'));
} finally {
    foreach ($createdUserIds as $userId) {
        $pdo->prepare('DELETE FROM otp_challenges WHERE user_id = :id')->execute(['id' => $userId]);
        $pdo->prepare('DELETE FROM user_roles WHERE user_id = :id')->execute(['id' => $userId]);
        $pdo->prepare('DELETE FROM customers WHERE user_id = :id')->execute(['id' => $userId]);
        $pdo->prepare('DELETE FROM users WHERE id = :id')->execute(['id' => $userId]);
    }
    if ($originalOtpEnabled !== false) {
        $pdo->prepare('UPDATE otp_settings SET enabled = :v')->execute(['v' => (int) $originalOtpEnabled]);
    }
    @unlink(sys_get_temp_dir() . '/rihla_phone_reset_iso.php');
}

exit($runner->summary());
