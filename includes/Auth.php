<?php
declare(strict_types=1);

namespace App\Includes;

use App\Classes\Database;
use PDO;

final class Auth
{
    private AuditLogger $audit;
    private NotificationService $notifications;
    private PhoneService $phones;

    public function __construct(private Database $database)
    {
        $this->audit = new AuditLogger($database);
        $this->notifications = new NotificationService($database);
        $this->phones = new PhoneService();
        // Schema checks used to run on every page/API request and could hold
        // the first auth request while MySQL was taking a metadata lock. The
        // local schema is provisioned by the migrations; keep the repair path
        // available but opt into it explicitly during installation only.
        if (($GLOBALS['appConfig']['schema_bootstrap'] ?? false) === true) {
            $this->ensureProfileImageColumn();
            $this->ensureVerificationColumns();
            $this->ensureSecuritySessionTable();
            $this->ensureDeviceColumns();
            $this->ensureSecuritySettingsTable();
        }
    }

    /** هل عمود الرقم الموحّد users.phone_e164 متاح في قاعدة البيانات؟ */
    private function phoneE164Supported(): bool
    {
        return $this->database->hasColumn('users', 'phone_e164');
    }

    /** تطبيع رقم الهاتف إلى E.164 عبر PhoneService، أو null عند التعذّر. */
    private function canonicalPhone(?string $input): ?string
    {
        $value = trim((string) $input);
        if ($value === '') {
            return null;
        }
        return $this->phones->normalize($value);
    }

    /** @return array<string, mixed> */
    public function registerCustomer(array $input): array
    {
        $fullName = Security::cleanText($input['full_name'] ?? null, 180);
        $emailInput = trim((string) ($input['email'] ?? ''));
        $email = $emailInput === '' ? null : filter_var($emailInput, FILTER_VALIDATE_EMAIL);
        $e164 = $this->canonicalPhone($input['phone'] ?? null);
        $rawPhone = Security::optionalText($input['phone'] ?? null, 32);
        $phone = $e164 ?? ($rawPhone !== '' ? $rawPhone : null);
        $password = (string) ($input['password'] ?? '');
        $countryId = filter_var($input['country_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
        $cityId = filter_var($input['city_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);

        if ($fullName === '' || $email === false) {
            Response::error('تحقق من الاسم والبريد والهاتف وكلمة المرور.', 'VALIDATION_ERROR', 422);
        }
        if (array_key_exists('password_confirmation', $input) && (string) $input['password_confirmation'] !== $password) {
            Response::error('كلمتا المرور غير متطابقتين.', 'VALIDATION_ERROR', 422);
        }
        if (!$countryId || !$cityId) {
            $default = $this->database->pdo()->query("SELECT c.id AS city_id, c.country_id FROM cities c INNER JOIN countries co ON co.id = c.country_id WHERE c.is_active = 1 AND co.is_active = 1 ORDER BY c.id LIMIT 1")->fetch();
            if (is_array($default)) { $countryId = (int) $default['country_id']; $cityId = (int) $default['city_id']; }
        }
        if (!$countryId || !$cityId) Response::error('لا توجد مدينة متاحة لإنشاء الحساب حاليًا.', 'VALIDATION_ERROR', 422);
        PasswordPolicy::validate($this->database, $password);

        $result = $this->database->transaction(function (PDO $pdo) use ($fullName, $email, $phone, $e164, $password, $countryId, $cityId): array {
            $country = $pdo->prepare('SELECT id FROM countries WHERE id = :id AND is_active = 1');
            $country->execute(['id' => $countryId]);
            $city = $pdo->prepare('SELECT id FROM cities WHERE id = :id AND country_id = :country_id AND is_active = 1');
            $city->execute(['id' => $cityId, 'country_id' => $countryId]);
            if (!$country->fetch() || !$city->fetch()) {
                Response::error('الدولة أو المدينة المختارة غير متاحة.', 'VALIDATION_ERROR', 422);
            }

            if ($email !== null) {
                $emailCheck = $pdo->prepare('SELECT id FROM users WHERE LOWER(email) = :email LIMIT 1');
                $emailCheck->execute(['email' => mb_strtolower((string) $email)]);
                if ($emailCheck->fetch()) {
                    Response::error('البريد الإلكتروني مسجل مسبقًا. يمكنك تسجيل الدخول مباشرة.', 'DUPLICATE_EMAIL', 409);
                }
            }
            if ($phone !== null && $phone !== '') {
                $phoneSql = 'SELECT id FROM users WHERE phone = :phone';
                $phoneParams = ['phone' => $phone];
                if ($e164 !== null && $this->phoneE164Supported()) {
                    $phoneSql .= ' OR phone_e164 = :e164';
                    $phoneParams['e164'] = $e164;
                }
                $phoneCheck = $pdo->prepare($phoneSql . ' LIMIT 1');
                $phoneCheck->execute($phoneParams);
                if ($phoneCheck->fetch()) {
                    Response::error('رقم الهاتف مسجل مسبقًا. يمكنك تسجيل الدخول مباشرة.', 'DUPLICATE_PHONE', 409);
                }
            }

            $columns = 'full_name, email, phone, password_hash';
            $values = ':full_name, :email, :phone, :password_hash';
            $params = ['full_name' => $fullName, 'email' => $email, 'phone' => $phone, 'password_hash' => password_hash($password, PASSWORD_DEFAULT)];
            if ($this->phoneE164Supported()) {
                $columns = 'full_name, email, phone, phone_e164, password_hash';
                $values = ':full_name, :email, :phone, :phone_e164, :password_hash';
                $params['phone_e164'] = $e164;
            }
            $user = $pdo->prepare("INSERT INTO users ({$columns}) VALUES ({$values})");
            $user->execute($params);
            $userId = (int) $pdo->lastInsertId();

            $customerRole = $pdo->query("SELECT id FROM roles WHERE code = 'customer' LIMIT 1")->fetchColumn();
            $role = $pdo->prepare('INSERT INTO user_roles (user_id, role_id, company_id) VALUES (:user_id, :role_id, NULL)');
            $role->execute(['user_id' => $userId, 'role_id' => $customerRole]);
            $customer = $pdo->prepare('INSERT INTO customers (user_id, country_id, city_id) VALUES (:user_id, :country_id, :city_id)');
            $customer->execute(['user_id' => $userId, 'country_id' => $countryId, 'city_id' => $cityId]);

            return ['id' => $userId, 'full_name' => $fullName, 'email' => $email];
        });

        $this->createSession((int) $result['id']);
        $this->audit->log((int) $result['id'], null, 'customer_registered', 'user', (int) $result['id']);
        $this->notifications->sendToCustomerManagers('عميل جديد', "تم إنشاء حساب العميل {$result['full_name']} ويحتاج إلى المتابعة من إدارة العملاء.", (int) $result['id']);
        return $this->currentUser() ?? $result;
    }

    /** @param array<string,mixed> $payload @return array<string,mixed> */
    public function registerCustomerAfterOtp(array $payload): array
    {
        $fullName = Security::cleanText($payload['full_name'] ?? null, 180);
        $email = filter_var(trim((string) ($payload['email'] ?? '')), FILTER_VALIDATE_EMAIL);
        $e164 = $this->canonicalPhone($payload['phone'] ?? null);
        $phone = $e164 ?? Security::cleanText($payload['phone'] ?? null, 32);
        $countryId = (int) ($payload['country_id'] ?? 0);
        $cityId = (int) ($payload['city_id'] ?? 0);
        $passwordHash = trim((string) ($payload['password_hash'] ?? ''));
        if ($email === false || $countryId < 1 || $cityId < 1 || $passwordHash === '') {
            Response::error('تعذر إكمال إنشاء الحساب بعد التحقق.', 'OTP_REGISTRATION_INVALID', 422);
        }
        $result = $this->database->transaction(function (PDO $pdo) use ($fullName, $email, $phone, $e164, $countryId, $cityId, $passwordHash): array {
            $country = $pdo->prepare('SELECT id FROM countries WHERE id = :id AND is_active = 1');
            $country->execute(['id' => $countryId]);
            $city = $pdo->prepare('SELECT id FROM cities WHERE id = :id AND country_id = :country_id AND is_active = 1');
            $city->execute(['id' => $cityId, 'country_id' => $countryId]);
            if (!$country->fetch() || !$city->fetch()) Response::error('الدولة أو المدينة المختارة لم تعد متاحة.', 'VALIDATION_ERROR', 422);
            $dupSql = 'SELECT id FROM users WHERE email = :email OR phone = :phone';
            $dupParams = ['email' => $email, 'phone' => $phone];
            if ($e164 !== null && $this->phoneE164Supported()) {
                $dupSql .= ' OR phone_e164 = :e164';
                $dupParams['e164'] = $e164;
            }
            $exists = $pdo->prepare($dupSql . ' LIMIT 1');
            $exists->execute($dupParams);
            if ($exists->fetch()) Response::error('البريد الإلكتروني أو رقم الهاتف مسجل مسبقًا.', 'DUPLICATE_ACCOUNT', 409);
            $columns = 'full_name, email, phone, password_hash';
            $values = ':full_name, :email, :phone, :password_hash';
            $params = ['full_name' => $fullName, 'email' => $email, 'phone' => $phone, 'password_hash' => $passwordHash];
            if ($this->phoneE164Supported()) {
                $columns = 'full_name, email, phone, phone_e164, password_hash';
                $values = ':full_name, :email, :phone, :phone_e164, :password_hash';
                $params['phone_e164'] = $e164;
            }
            $user = $pdo->prepare("INSERT INTO users ({$columns}) VALUES ({$values})");
            $user->execute($params);
            $userId = (int) $pdo->lastInsertId();
            $roleId = (int) $pdo->query("SELECT id FROM roles WHERE code = 'customer' LIMIT 1")->fetchColumn();
            if ($roleId < 1) Response::error('دور العميل غير مهيأ في النظام.', 'SERVER_ERROR', 500);
            $pdo->prepare('INSERT INTO user_roles (user_id, role_id, company_id) VALUES (:user_id, :role_id, NULL)')->execute(['user_id' => $userId, 'role_id' => $roleId]);
            $pdo->prepare('INSERT INTO customers (user_id, country_id, city_id) VALUES (:user_id, :country_id, :city_id)')->execute(['user_id' => $userId, 'country_id' => $countryId, 'city_id' => $cityId]);
            return ['id' => $userId, 'full_name' => $fullName, 'email' => $email];
        });
        $this->createSession((int) $result['id']);
        $this->audit->log((int) $result['id'], null, 'customer_registered', 'user', (int) $result['id']);
        $this->notifications->sendToCustomerManagers('عميل جديد', "تم إنشاء حساب العميل {$result['full_name']} بعد التحقق من OTP.", (int) $result['id']);
        return $this->currentUser() ?? $result;
    }

    /** توثيق قناة الاتصال (البريد أو الهاتف أو Google) بعد نجاح التحقق في تدفق التسجيل. */
    public function markChannelVerified(int $userId, string $channel): void
    {
        $normalized = strtolower(trim($channel));
        $column = in_array($normalized, ['email', 'google'], true) ? 'email_verified_at' : 'phone_verified_at';
        try {
            $this->database->pdo()->prepare("UPDATE users SET {$column} = NOW() WHERE id = :id")->execute(['id' => $userId]);
        } catch (\Throwable) {
            // الأعمدة اختيارية؛ نتجاهل الفشل حتى لا نُعطّل إنشاء الحساب بعد التحقق الناجح.
        }
    }

    /** @return array<string,mixed> */
    public function loginAfterOtp(int $userId): array
    {
        if ($userId < 1) Response::error('حساب المستخدم غير صالح.', 'OTP_LOGIN_INVALID', 422);
        $deviceHash = $this->getCurrentDeviceHash();
        if ((int) ($_SESSION['otp_login_user_id'] ?? 0) !== $userId
            || !hash_equals((string) ($_SESSION['otp_login_device_hash'] ?? ''), $deviceHash)
            || (int) ($_SESSION['otp_login_expires_at'] ?? 0) < time()) {
            Response::error('انتهت جلسة تسجيل الدخول الآمن. أعد إدخال كلمة المرور.', 'OTP_LOGIN_SESSION_EXPIRED', 401);
        }
        $statement = $this->database->pdo()->prepare('SELECT id, status FROM users WHERE id = :id LIMIT 1');
        $statement->execute(['id' => $userId]);
        $row = $statement->fetch();
        if (!is_array($row) || (string) $row['status'] !== 'active') Response::error('حسابك غير نشط حاليًا.', 'ACCOUNT_INACTIVE', 403);

        // توثيق الجهاز الحالي بعد نجاح OTP. استخدم upsert حتى لا تضيع الثقة
        // إذا كان هذا أول دخول للجهاز ولم يوجد له سجل سابق.
        $blocked = $this->database->pdo()->prepare('SELECT blocked FROM user_devices WHERE user_id = :user_id AND device_identifier = :device_identifier LIMIT 1');
        $blocked->execute(['user_id' => $userId, 'device_identifier' => $deviceHash]);
        if ((int) $blocked->fetchColumn() === 1) Response::error('تم حظر هذا الجهاز أمنيًا. تواصل مع الإدارة.', 'DEVICE_BLOCKED', 403);
        $parser = $this->parseUserAgent((string) ($_SERVER['HTTP_USER_AGENT'] ?? ''));
        $this->database->pdo()->prepare('INSERT INTO user_devices (user_id, device_identifier, device_type, operating_system, browser, last_ip_address, last_seen_at, blocked, is_trusted, trusted_at) VALUES (:user_id, :device_identifier, :device_type, :operating_system, :browser, :ip_address, NOW(), 0, 1, NOW()) ON DUPLICATE KEY UPDATE device_type = VALUES(device_type), operating_system = VALUES(operating_system), browser = VALUES(browser), last_ip_address = VALUES(last_ip_address), last_seen_at = NOW(), is_trusted = 1, trusted_at = NOW()')
            ->execute(['user_id' => $userId, 'device_identifier' => $deviceHash, 'device_type' => $parser['device_type'], 'operating_system' => $parser['operating_system'], 'browser' => $parser['browser'], 'ip_address' => (string) ($_SERVER['REMOTE_ADDR'] ?? '')]);

        $this->createSession($userId);
        unset($_SESSION['otp_login_user_id'], $_SESSION['otp_login_device_hash'], $_SESSION['otp_login_expires_at'], $_SESSION['otp_login_reason']);
        $this->database->pdo()->prepare('UPDATE users SET last_login_at = NOW() WHERE id = :id')->execute(['id' => $userId]);
        $this->audit->log($userId, $this->companyIdForUser($userId), 'user_logged_in_otp', 'user', $userId);
        return $this->currentUser() ?? [];
    }

    public function login(array $input): array
    {
        $identifier = trim((string) ($input['identifier'] ?? $input['email'] ?? $input['username'] ?? ''));
        $password = (string) ($input['password'] ?? '');
        $ipAddress = (string) ($_SERVER['REMOTE_ADDR'] ?? '');
        if (mb_strlen($identifier) < 2 || $password === '') {
            Response::error('بيانات الدخول غير صحيحة.', 'INVALID_CREDENTIALS', 422);
        }

        $attempts = $this->database->pdo()->prepare(
            'SELECT COUNT(*) FROM login_attempts WHERE email = :email AND ip_address = :ip AND was_successful = 0 AND attempted_at >= DATE_SUB(NOW(), INTERVAL 15 MINUTE)'
        );
        $attempts->execute(['email' => $identifier, 'ip' => $ipAddress]);
        if ((int) $attempts->fetchColumn() >= 5) {
            Response::error('تم تجاوز عدد محاولات تسجيل الدخول. يرجى المحاولة بعد 15 دقيقة.', 'RATE_LIMITED', 429);
        }

        $identifierE164 = $this->canonicalPhone($identifier);
        $loginSql = 'SELECT id, password_hash, status FROM users WHERE email = :email OR username = :username OR phone = :phone';
        $loginParams = ['email' => $identifier, 'username' => $identifier, 'phone' => $identifier];
        if ($identifierE164 !== null && $this->phoneE164Supported()) {
            $loginSql .= ' OR phone_e164 = :e164';
            $loginParams['e164'] = $identifierE164;
        }
        $statement = $this->database->pdo()->prepare($loginSql . ' LIMIT 1');
        $statement->execute($loginParams);
        $user = $statement->fetch();
        $isValid = is_array($user) && $user['status'] === 'active' && password_verify($password, (string) $user['password_hash']);
        $this->recordLoginAttempt($identifier, $ipAddress, $isValid);

        if (is_array($user) && $user['status'] !== 'active' && password_verify($password, (string) $user['password_hash'])) {
            Response::error('حسابك غير نشط حاليًا. يرجى التواصل مع الإدارة.', 'ACCOUNT_INACTIVE', 403);
        }

        if (!$isValid) {
            $this->audit->log(is_array($user) ? (int) $user['id'] : null, null, 'login_failed', 'auth', null, null, ['identifier_type' => filter_var($identifier, FILTER_VALIDATE_EMAIL) ? 'email' : 'other']);
            Response::error('بيانات الدخول غير صحيحة.', 'INVALID_CREDENTIALS', 401);
        }

        $userId = (int) $user['id'];

        // التحقق من الحاجة لـ OTP (إذا لم يكن الجهاز موثقاً)
        $otpService = new OtpService($this->database);
        if ((int) ($otpService->publicSettings()['enabled'] ?? 0) === 1) {
            $deviceHash = $this->getCurrentDeviceHash();
            $deviceQuery = $this->database->pdo()->prepare('SELECT is_trusted, blocked FROM user_devices WHERE user_id = :user_id AND device_identifier = :device_identifier LIMIT 1');
            $deviceQuery->execute(['user_id' => $userId, 'device_identifier' => $deviceHash]);
            $device = $deviceQuery->fetch();

            if ($device && (int) $device['blocked'] === 1) {
                Response::error('تم حظر هذا الجهاز أمنيًا. تواصل مع الإدارة.', 'DEVICE_BLOCKED', 403);
            }

            $isTrusted = $device ? (int) $device['is_trusted'] : 0;

            if (!$isTrusted) {
                $reason = $device ? 'device_reverification' : 'new_device';
                $_SESSION['otp_login_user_id'] = $userId;
                $_SESSION['otp_login_device_hash'] = $deviceHash;
                $_SESSION['otp_login_expires_at'] = time() + 600;
                $_SESSION['otp_login_reason'] = $reason;
                return ['otp_required' => true, 'otp_reason' => $reason, 'user_id' => $userId];
            }
        }

        $this->createSession($userId);
        $update = $this->database->pdo()->prepare('UPDATE users SET last_login_at = NOW() WHERE id = :id');
        $update->execute(['id' => $userId]);
        $this->audit->log($userId, $this->companyIdForUser($userId), 'user_logged_in', 'user', $userId);

        return $this->currentUser() ?? [];
    }

    public function getCurrentDeviceHash(): string
    {
        // يسبق رأس التطبيق الكوكي حتى لا يختلط معرف Android بمعرف متصفح سابق.
        $headerToken = trim((string) ($_SERVER['HTTP_X_DEVICE_ID'] ?? ''));
        $cookieToken = trim((string) ($_COOKIE['rihla_device_id'] ?? ''));
        $sessionToken = trim((string) ($_SESSION['device_token'] ?? ''));
        $deviceToken = $headerToken !== '' ? $headerToken : ($cookieToken !== '' ? $cookieToken : $sessionToken);
        // اسمح بمعرف ثابت من Android (UUID أو قيمة عشوائية آمنة)، مع رفض
        // القيم الضخمة/غير القابلة للطباعة. لا يُحفظ النص الخام في قاعدة البيانات.
        if ($deviceToken === '' || strlen($deviceToken) > 128 || preg_match('/[^A-Za-z0-9._:-]/', $deviceToken) === 1) {
            $deviceToken = bin2hex(random_bytes(32));
        }
        $_SESSION['device_token'] = $deviceToken;
        if ($headerToken === '') {
            // جدّد خصائص الكوكي في كل طلب متصفح؛ هذا يصلح تلقائيًا أي كوكي
            // قديم أُنشئ بصفة Secure أثناء تشغيل الموقع عبر HTTP المحلي.
            $forwardedProto = strtolower(trim(explode(',', (string) ($_SERVER['HTTP_X_FORWARDED_PROTO'] ?? ''))[0]));
            $secureRequest = (!empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off')
                || $forwardedProto === 'https'
                || str_starts_with(strtolower((string) (($GLOBALS['appConfig']['app_url'] ?? '') )), 'https://');
            setcookie('rihla_device_id', $deviceToken, [
                'expires' => time() + (86400 * 365),
                'path' => '/',
                'secure' => $secureRequest,
                'httponly' => true,
                'samesite' => 'Lax'
            ]);
        }
        return hash('sha256', $deviceToken);
    }

    /** هل الجهاز الحالي موثوق لهذا المستخدم؟ (يُرجع false إن كان محظورًا أو غير مسجّل). */
    public function isCurrentDeviceTrusted(int $userId): bool
    {
        $statement = $this->database->pdo()->prepare('SELECT is_trusted, blocked FROM user_devices WHERE user_id = :user_id AND device_identifier = :device_identifier LIMIT 1');
        $statement->execute(['user_id' => $userId, 'device_identifier' => $this->getCurrentDeviceHash()]);
        $device = $statement->fetch();
        if (!is_array($device)) {
            return false;
        }
        return (int) $device['is_trusted'] === 1 && (int) $device['blocked'] !== 1;
    }

    /**
     * تسجيل دخول مستخدم تم التحقق من هويته مسبقًا (مثل Google) عبر نفس نظام الجلسات.
     *
     * @return array<string,mixed>
     */
    public function loginVerifiedUser(int $userId, string $auditAction = 'user_logged_in'): array
    {
        if ($userId < 1) {
            Response::error('حساب المستخدم غير صالح.', 'AUTH_REQUIRED', 422);
        }
        $statement = $this->database->pdo()->prepare('SELECT id, status FROM users WHERE id = :id LIMIT 1');
        $statement->execute(['id' => $userId]);
        $row = $statement->fetch();
        if (!is_array($row) || (string) $row['status'] !== 'active') {
            Response::error('حسابك غير نشط حاليًا. تواصل مع الإدارة.', 'ACCOUNT_INACTIVE', 403);
        }
        $deviceHash = $this->getCurrentDeviceHash();
        $deviceQuery = $this->database->pdo()->prepare('SELECT is_trusted, blocked FROM user_devices WHERE user_id = :user_id AND device_identifier = :device_identifier LIMIT 1');
        $deviceQuery->execute(['user_id' => $userId, 'device_identifier' => $deviceHash]);
        $device = $deviceQuery->fetch();
        if ($device && (int) $device['blocked'] === 1) {
            Response::error('تم حظر هذا الجهاز أمنيًا. تواصل مع الإدارة.', 'DEVICE_BLOCKED', 403);
        }
        $parser = $this->parseUserAgent((string) ($_SERVER['HTTP_USER_AGENT'] ?? ''));
        $this->database->pdo()->prepare('INSERT INTO user_devices (user_id, device_identifier, device_type, operating_system, browser, last_ip_address, last_seen_at, blocked, is_trusted, trusted_at) VALUES (:user_id, :device_identifier, :device_type, :operating_system, :browser, :ip_address, NOW(), 0, 1, NOW()) ON DUPLICATE KEY UPDATE device_type = VALUES(device_type), operating_system = VALUES(operating_system), browser = VALUES(browser), last_ip_address = VALUES(last_ip_address), last_seen_at = NOW(), is_trusted = 1, trusted_at = NOW()')
            ->execute(['user_id' => $userId, 'device_identifier' => $deviceHash, 'device_type' => $parser['device_type'], 'operating_system' => $parser['operating_system'], 'browser' => $parser['browser'], 'ip_address' => (string) ($_SERVER['REMOTE_ADDR'] ?? '')]);
        $this->createSession($userId);
        $this->database->pdo()->prepare('UPDATE users SET last_login_at = NOW() WHERE id = :id')->execute(['id' => $userId]);
        $this->audit->log($userId, $this->companyIdForUser($userId), $auditAction, 'user', $userId);
        return $this->currentUser() ?? [];
    }

    /** @return array<string, mixed> */
    public function updateCurrentUser(array $actor, array $input): array
    {
        $userId = (int) ($actor['id'] ?? 0);
        if ($userId < 1) {
            Response::error('جلسة المستخدم غير صالحة.', 'UNAUTHORIZED', 401);
        }
        $fullName = Security::cleanText($input['full_name'] ?? null, 180);
        $email = filter_var(trim((string) ($input['email'] ?? '')), FILTER_VALIDATE_EMAIL);
        $e164 = $this->canonicalPhone($input['phone'] ?? null);
        $phone = $e164 ?? Security::cleanText($input['phone'] ?? null, 32);
        $newPassword = (string) ($input['password'] ?? '');
        if (mb_strlen($fullName) < 3 || $email === false || mb_strlen($phone) < 5) {
            Response::error('تحقق من الاسم والبريد الإلكتروني ورقم الهاتف.', 'VALIDATION_ERROR', 422);
        }
        if ($newPassword !== '') PasswordPolicy::validate($this->database, $newPassword);
        $pdo = $this->database->pdo();
        $emailDuplicate = $pdo->prepare('SELECT id FROM users WHERE email = :email AND id <> :id LIMIT 1');
        $emailDuplicate->execute(['email' => $email, 'id' => $userId]);
        if ($emailDuplicate->fetch()) Response::error('البريد الإلكتروني مرتبط بحساب آخر.', 'DUPLICATE_EMAIL', 409);
        $phoneDupSql = 'SELECT id FROM users WHERE (phone = :phone';
        $phoneDupParams = ['phone' => $phone, 'id' => $userId];
        if ($e164 !== null && $this->phoneE164Supported()) {
            $phoneDupSql .= ' OR phone_e164 = :e164';
            $phoneDupParams['e164'] = $e164;
        }
        $phoneDuplicate = $pdo->prepare($phoneDupSql . ') AND id <> :id LIMIT 1');
        $phoneDuplicate->execute($phoneDupParams);
        if ($phoneDuplicate->fetch()) Response::error('رقم الهاتف مرتبط بحساب آخر.', 'DUPLICATE_PHONE', 409);
        $current = $pdo->prepare('SELECT email, phone, email_verified_at, phone_verified_at FROM users WHERE id = :id LIMIT 1');
        $current->execute(['id' => $userId]);
        $currentUser = $current->fetch() ?: [];
        $emailVerifiedAt = strcasecmp((string) ($currentUser['email'] ?? ''), (string) $email) === 0 ? ($currentUser['email_verified_at'] ?? null) : null;
        $phoneVerifiedAt = (string) ($currentUser['phone'] ?? '') === (string) $phone ? ($currentUser['phone_verified_at'] ?? null) : null;
        $sql = 'UPDATE users SET full_name = :full_name, email = :email, phone = :phone, phone_e164 = :phone_e164, email_verified_at = :email_verified_at, phone_verified_at = :phone_verified_at';
        $params = ['full_name' => $fullName, 'email' => $email, 'phone' => $phone, 'email_verified_at' => $emailVerifiedAt, 'phone_verified_at' => $phoneVerifiedAt, 'id' => $userId];
        if ($this->phoneE164Supported()) {
            $params['phone_e164'] = $e164;
        } else {
            $sql = str_replace(', phone_e164 = :phone_e164', '', $sql);
        }
        if ($newPassword !== '') {
            $sql .= ', password_hash = :password_hash';
            $params['password_hash'] = password_hash($newPassword, PASSWORD_DEFAULT);
        }
        $sql .= ' WHERE id = :id';
        $pdo->prepare($sql)->execute($params);
        $this->audit->log($userId, $actor['company_id'] ? (int) $actor['company_id'] : null, 'user_profile_updated', 'user', $userId, null, ['password_changed' => $newPassword !== '']);
        return $this->currentUser() ?? [];
    }

    /** @return array<string, mixed>|null */
    public function customerProfile(array $actor): ?array
    {
        $customerId = (int) ($actor['customer_id'] ?? 0);
        if ($customerId < 1) {
            Response::error('بياناتي متاحة للعملاء المسجلين فقط.', 'FORBIDDEN', 403);
        }
        $statement = $this->database->pdo()->prepare(
            'SELECT id, full_name_ar, gender, phone_country_code, phone, passport_number, birth_date, birth_place, passport_issue_date, passport_issue_place
             FROM passengers WHERE customer_id = :customer_id ORDER BY updated_at DESC, id DESC LIMIT 1'
        );
        $statement->execute(['customer_id' => $customerId]);
        $profile = $statement->fetch();
        return is_array($profile) ? $profile : null;
    }

    /** @return array<string, mixed> */
    public function updateCustomerProfile(array $actor, array $input): array
    {
        $customerId = (int) ($actor['customer_id'] ?? 0);
        if ($customerId < 1) {
            Response::error('بياناتي متاحة للعملاء المسجلين فقط.', 'FORBIDDEN', 403);
        }
        $profile = $this->normalizeCustomerProfile($input);
        $pdo = $this->database->pdo();
        $existing = $pdo->prepare('SELECT id FROM passengers WHERE customer_id = :customer_id ORDER BY updated_at DESC, id DESC LIMIT 1');
        $existing->execute(['customer_id' => $customerId]);
        $passengerId = (int) ($existing->fetchColumn() ?: 0);
        if ($passengerId > 0) {
            $pdo->prepare(
                'UPDATE passengers SET full_name_ar = :full_name_ar, gender = :gender, phone_country_code = :phone_country_code,
                 phone = :phone, passport_number = :passport_number, birth_date = :birth_date, birth_place = :birth_place,
                 passport_issue_date = :passport_issue_date, passport_issue_place = :passport_issue_place WHERE id = :id AND customer_id = :customer_id'
            )->execute([...$profile, 'id' => $passengerId, 'customer_id' => $customerId]);
        } else {
            $pdo->prepare(
                'INSERT INTO passengers (customer_id, full_name_ar, gender, phone_country_code, phone, passport_number, birth_date, birth_place, passport_issue_date, passport_issue_place)
                 VALUES (:customer_id, :full_name_ar, :gender, :phone_country_code, :phone, :passport_number, :birth_date, :birth_place, :passport_issue_date, :passport_issue_place)'
            )->execute(['customer_id' => $customerId, ...$profile]);
            $passengerId = (int) $pdo->lastInsertId();
        }
        $this->audit->log((int) $actor['id'], null, 'customer_profile_updated', 'passenger', $passengerId);
        return $this->customerProfile($actor) ?? ['id' => $passengerId, ...$profile];
    }

    /** @return array<string, string> */
    private function normalizeCustomerProfile(array $input): array
    {
        $fullName = Security::cleanText($input['full_name_ar'] ?? null, 220);
        $gender = (string) ($input['gender'] ?? '');
        $phoneCountryCode = Security::cleanText($input['phone_country_code'] ?? null, 10);
        $phone = Security::cleanText($input['phone'] ?? null, 32);
        $passport = strtoupper(Security::cleanText($input['passport_number'] ?? null, 64));
        $birthDate = trim((string) ($input['birth_date'] ?? ''));
        $birthPlace = Security::cleanText($input['birth_place'] ?? null, 180);
        $issueDate = trim((string) ($input['passport_issue_date'] ?? ''));
        $issuePlace = Security::cleanText($input['passport_issue_place'] ?? null, 180);
        $validDate = static function (string $value): bool {
            if (!preg_match('/^\\d{4}-\\d{2}-\\d{2}$/', $value)) return false;
            [$year, $month, $day] = array_map('intval', explode('-', $value));
            return checkdate($month, $day, $year);
        };
        if (mb_strlen($fullName) < 3 || !in_array($gender, ['male', 'female'], true) || mb_strlen($phoneCountryCode) < 2 || mb_strlen($phone) < 5 || $passport === '' || !$validDate($birthDate) || $birthPlace === '' || !$validDate($issueDate) || $issuePlace === '') {
            Response::error('تحقق من جميع بيانات المسافر المطلوبة.', 'VALIDATION_ERROR', 422);
        }
        return [
            'full_name_ar' => $fullName,
            'gender' => $gender,
            'phone_country_code' => $phoneCountryCode,
            'phone' => $phone,
            'passport_number' => $passport,
            'birth_date' => $birthDate,
            'birth_place' => $birthPlace,
            'passport_issue_date' => $issueDate,
            'passport_issue_place' => $issuePlace,
        ];
    }

    public function logout(): void
    {
        $header = Security::authorizationHeader();
        if (preg_match('/^Bearer\s+(.+)$/i', $header, $matches) === 1) {
            $tokenHash = hash('sha256', trim($matches[1]));
            $revoke = $this->database->pdo()->prepare(
                'UPDATE api_tokens SET revoked_at = NOW() WHERE token_hash = :token_hash AND revoked_at IS NULL'
            );
            $revoke->execute(['token_hash' => $tokenHash]);
        }

        $current = $this->currentUser();
        if ($current !== null) {
            $this->endCurrentSession('logged_out');
            $this->audit->log((int) $current['id'], $current['company_id'] ? (int) $current['company_id'] : null, 'user_logged_out', 'user', (int) $current['id']);
        }

        $_SESSION = [];
        if (ini_get('session.use_cookies')) {
            $params = session_get_cookie_params();
            setcookie(session_name(), '', time() - 42000, $params['path'], $params['domain'], (bool) $params['secure'], (bool) $params['httponly']);
        }
        if (session_status() === PHP_SESSION_ACTIVE) {
            session_destroy();
        }
    }

    /** @return array<string, mixed> */
    public function uploadProfileImage(array $actor, array $file): array
    {
        $userId = (int) ($actor['id'] ?? 0);
        if ($userId < 1 || (int) ($file['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_OK) {
            Response::error('اختر صورة صحيحة أولًا.', 'VALIDATION_ERROR', 422);
        }
        if ((int) ($file['size'] ?? 0) > 2 * 1024 * 1024) Response::error('حجم الصورة يجب ألا يتجاوز 2 ميجابايت.', 'VALIDATION_ERROR', 422);
        $image = @getimagesize((string) ($file['tmp_name'] ?? ''));
        $mime = (string) ($image['mime'] ?? '');
        $extensions = ['image/jpeg' => 'jpg', 'image/png' => 'png', 'image/webp' => 'webp'];
        if (!isset($extensions[$mime]) || (int) ($image[0] ?? 0) > 3000 || (int) ($image[1] ?? 0) > 3000) {
            Response::error('صيغة الصورة غير مدعومة أو أبعادها كبيرة.', 'VALIDATION_ERROR', 422);
        }
        $folder = APP_ROOT . '/uploads/profiles';
        if (!is_dir($folder) && !mkdir($folder, 0755, true) && !is_dir($folder)) Response::error('تعذر تجهيز مجلد الصور.', 'SERVER_ERROR', 500);
        $relative = 'uploads/profiles/user_' . $userId . '_' . bin2hex(random_bytes(5)) . '.' . $extensions[$mime];
        if (!move_uploaded_file((string) $file['tmp_name'], APP_ROOT . '/' . $relative)) Response::error('تعذر حفظ صورة المستخدم.', 'SERVER_ERROR', 500);
        $this->database->pdo()->prepare('UPDATE users SET profile_image_path = :path WHERE id = :id')->execute(['path' => $relative, 'id' => $userId]);
        $this->audit->log($userId, null, 'user_profile_image_updated', 'user', $userId, null, ['path' => $relative]);
        return ['profile_image_path' => $relative];
    }

    /** @return array<string, mixed>|null */
    public function currentUser(): ?array
    {
        $sessionUserId = isset($_SESSION['user_id']) ? (int) $_SESSION['user_id'] : 0;
        if ($sessionUserId > 0) {
            if (!$this->validateWebSession($sessionUserId)) {
                $_SESSION = [];
                return null;
            }
            return $this->loadUser($sessionUserId);
        }

        $header = Security::authorizationHeader();
        if (preg_match('/^Bearer\s+(.+)$/i', $header, $matches) !== 1) {
            return null;
        }

        $tokenHash = hash('sha256', $matches[1]);
        $token = $this->database->pdo()->prepare(
            'SELECT user_id FROM api_tokens WHERE token_hash = :token_hash AND revoked_at IS NULL AND expires_at > NOW() LIMIT 1'
        );
        $token->execute(['token_hash' => $tokenHash]);
        $userId = (int) $token->fetchColumn();
        if ($userId <= 0) {
            return null;
        }

        $this->database->pdo()->prepare('UPDATE api_tokens SET last_used_at = NOW() WHERE token_hash = :token_hash')->execute(['token_hash' => $tokenHash]);
        return $this->loadUser($userId);
    }

    /** @return array<string, mixed> */
    public function requireUser(): array
    {
        $user = $this->currentUser();
        if ($user === null) {
            Response::error('يجب تسجيل الدخول للوصول إلى هذا المورد.', 'UNAUTHORIZED', 401);
        }
        return $user;
    }

    /** @param list<string> $requiredPermissions */
    public function requirePermissions(array $requiredPermissions): array
    {
        $user = $this->requireUser();
        if (in_array('super_admin', $user['roles'], true)) {
            return $user;
        }
        foreach ($requiredPermissions as $permission) {
            if (!in_array($permission, $user['permissions'], true)) {
                Response::error('لا تملك الصلاحية المطلوبة لتنفيذ هذه العملية.', 'FORBIDDEN', 403);
            }
        }
        return $user;
    }

    /**
     * يسمح بالوصول عند امتلاك أيّ صلاحية من القائمة (منطق OR).
     * يُستخدم لمسارات CMS للتوافق الخلفي: صلاحية cms.* الجديدة أو manage_settings القديمة.
     *
     * @param list<string> $anyPermissions
     */
    public function requireAnyPermissions(array $anyPermissions): array
    {
        $user = $this->requireUser();
        if (in_array('super_admin', $user['roles'], true)) {
            return $user;
        }
        foreach ($anyPermissions as $permission) {
            if (in_array($permission, $user['permissions'], true)) {
                return $user;
            }
        }
        Response::error('لا تملك الصلاحية المطلوبة لتنفيذ هذه العملية.', 'FORBIDDEN', 403);
    }

    public function assertCompanyAccess(array $user, int $companyId): void
    {
        if (in_array('super_admin', $user['roles'], true)) {
            return;
        }
        if ((int) ($user['company_id'] ?? 0) !== $companyId) {
            Response::error('لا يمكن الوصول إلى بيانات شركة أخرى.', 'FORBIDDEN', 403);
        }
    }

    /** @return array{token:string,expires_at:string} */
    public function issueApiToken(int $userId, string $name = 'جلسة تطبيق'): array
    {
        $rawToken = bin2hex(random_bytes(32));
        $expiresAt = date('Y-m-d H:i:s', strtotime('+30 days'));
        $statement = $this->database->pdo()->prepare(
            'INSERT INTO api_tokens (user_id, token_name, token_hash, expires_at) VALUES (:user_id, :token_name, :token_hash, :expires_at)'
        );
        $statement->execute([
            'user_id' => $userId,
            'token_name' => mb_substr($name, 0, 120),
            'token_hash' => hash('sha256', $rawToken),
            'expires_at' => $expiresAt,
        ]);
        return ['token' => $rawToken, 'expires_at' => $expiresAt];
    }

    /** @return array<string, mixed>|null */
    private function loadUser(int $userId): ?array
    {
        $statement = $this->database->pdo()->prepare('SELECT id, full_name, email, phone, profile_image_path, email_verified_at, phone_verified_at, status FROM users WHERE id = :id AND status = \'active\' LIMIT 1');
        $statement->execute(['id' => $userId]);
        $user = $statement->fetch();
        if (!is_array($user)) {
            return null;
        }

        $roles = $this->database->pdo()->prepare(
            'SELECT r.code, ur.company_id FROM user_roles ur INNER JOIN roles r ON r.id = ur.role_id WHERE ur.user_id = :user_id'
        );
        $roles->execute(['user_id' => $userId]);
        $roleRows = $roles->fetchAll();
        $roleCodes = array_values(array_unique(array_map(static fn(array $row): string => (string) $row['code'], $roleRows)));
        $companyId = null;
        foreach ($roleRows as $roleRow) {
            if ($roleRow['company_id'] !== null) {
                $companyId = (int) $roleRow['company_id'];
                break;
            }
        }

        $pdo = $this->database->pdo();
        $permissionRows = $pdo->prepare(
            'SELECT DISTINCT r.id AS role_id, ur.company_id AS company_id, p.code AS code
             FROM user_roles ur
             INNER JOIN roles r ON r.id = ur.role_id
             INNER JOIN role_permissions rp ON rp.role_id = ur.role_id
             INNER JOIN permissions p ON p.id = rp.permission_id
             WHERE ur.user_id = :user_id'
        );
        $permissionRows->execute(['user_id' => $userId]);
        $globalPermissionRows = $permissionRows->fetchAll();

        // A company may override the permission set of its functional roles via
        // company_role_permissions. When an override exists for a (company, role)
        // pair it fully replaces the global role permissions for that company only.
        $overridePairs = [];
        $overridePermissions = [];
        $overrideStatement = $pdo->prepare(
            'SELECT DISTINCT crp.role_id, crp.company_id, p.code AS code
             FROM company_role_permissions crp
             INNER JOIN permissions p ON p.id = crp.permission_id
             INNER JOIN user_roles ur ON ur.role_id = crp.role_id AND ur.company_id = crp.company_id
             WHERE ur.user_id = :user_id'
        );
        $overrideStatement->execute(['user_id' => $userId]);
        foreach ($overrideStatement->fetchAll() as $row) {
            $overridePermissions[] = (string) $row['code'];
        }
        $pairStatement = $pdo->prepare(
            'SELECT DISTINCT crp.role_id, crp.company_id
             FROM company_role_permissions crp
             INNER JOIN user_roles ur ON ur.role_id = crp.role_id AND ur.company_id = crp.company_id
             WHERE ur.user_id = :user_id'
        );
        $pairStatement->execute(['user_id' => $userId]);
        foreach ($pairStatement->fetchAll() as $row) {
            $overridePairs[(int) $row['company_id'] . ':' . (int) $row['role_id']] = true;
        }
        $permissionCodes = [];
        foreach ($globalPermissionRows as $row) {
            $pairKey = ((int) $row['company_id']) . ':' . ((int) $row['role_id']);
            if (!isset($overridePairs[$pairKey])) {
                $permissionCodes[(string) $row['code']] = true;
            }
        }
        foreach ($overridePermissions as $code) {
            $permissionCodes[$code] = true;
        }
        $permissionCodes = array_keys($permissionCodes);

        $customerId = $this->scalar('SELECT id FROM customers WHERE user_id = :user_id LIMIT 1', ['user_id' => $userId]);
        $agentId = $this->scalar('SELECT id FROM agents WHERE user_id = :user_id LIMIT 1', ['user_id' => $userId]);
        // الشركة المالكة للوكيل تُشتق من سجل الوكيل نفسه (المصدر الموثوق)،
        // وقيمتها null تعني وكيل نظام غير مقيّد بشركة واحدة.
        $agentCompanyId = $agentId === null ? null : $this->scalar('SELECT company_id FROM agents WHERE id = :id LIMIT 1', ['id' => $agentId]);

        return [
            'id' => (int) $user['id'],
            'full_name' => (string) $user['full_name'],
            'email' => (string) $user['email'],
            'phone' => $user['phone'],
            'email_verified' => !empty($user['email_verified_at']),
            'phone_verified' => !empty($user['phone_verified_at']),
            'profile_image_path' => $user['profile_image_path'] ?? null,
            'roles' => $roleCodes,
            'permissions' => $permissionCodes,
            'company_id' => $companyId,
            'agent_company_id' => $agentCompanyId === null ? null : (int) $agentCompanyId,
            'customer_id' => $customerId,
            'agent_id' => $agentId,
        ];
    }

    private function createSession(int $userId): void
    {
        session_regenerate_id(true);
        $_SESSION['user_id'] = $userId;
        $_SESSION['authenticated_at'] = time();
        $_SESSION['csrf_token'] = bin2hex(random_bytes(32));
        $sessionHash = hash('sha256', session_id());
        $_SESSION['security_session_hash'] = $sessionHash;
        $parser = $this->parseUserAgent((string) ($_SERVER['HTTP_USER_AGENT'] ?? ''));
        // استخدم نفس مصدر هوية الجهاز الذي فحصه login() وloginAfterOtp().
        // هذا مهم لتطبيق Android الذي يرسل X-DEVICE-ID ولا يملك Cookie متصفح.
        $deviceHash = $this->getCurrentDeviceHash();
        $security = $this->securitySettings();
        if ((int) $security['allow_multiple_sessions'] !== 1) {
            $this->database->pdo()->prepare("UPDATE user_sessions SET status = 'revoked', ended_at = NOW() WHERE user_id = :user_id AND status = 'active'")->execute(['user_id' => $userId]);
        }
        if ((int) $security['allow_multiple_devices'] !== 1) {
            $this->database->pdo()->prepare("UPDATE user_sessions SET status = 'revoked', ended_at = NOW() WHERE user_id = :user_id AND status = 'active' AND device_identifier <> :device_identifier")->execute(['user_id' => $userId, 'device_identifier' => $deviceHash]);
        }
        $this->trimSessionLimits($userId, $deviceHash, (int) $security['max_sessions_per_user'], (int) $security['max_devices_per_user']);
        $this->database->pdo()->prepare("UPDATE user_sessions SET status = 'expired', ended_at = NOW() WHERE user_id = :user_id AND status = 'active' AND expires_at <= NOW()")->execute(['user_id' => $userId]);
        $blocked = $this->database->pdo()->prepare('SELECT blocked FROM user_devices WHERE user_id = :user_id AND device_identifier = :device_identifier LIMIT 1');
        $blocked->execute(['user_id' => $userId, 'device_identifier' => $deviceHash]);
        if ((int) $blocked->fetchColumn() === 1) Response::error('تم حظر هذا الجهاز أمنيًا. تواصل مع إدارة المنصة.', 'DEVICE_BLOCKED', 403);
        $this->database->pdo()->prepare('INSERT INTO user_devices (user_id, device_identifier, device_type, operating_system, browser, last_ip_address, last_seen_at, blocked) VALUES (:user_id, :device_identifier, :device_type, :operating_system, :browser, :ip_address, NOW(), 0) ON DUPLICATE KEY UPDATE device_type = VALUES(device_type), operating_system = VALUES(operating_system), browser = VALUES(browser), last_ip_address = VALUES(last_ip_address), last_seen_at = NOW()')->execute(['user_id' => $userId, 'device_identifier' => $deviceHash, 'device_type' => $parser['device_type'], 'operating_system' => $parser['operating_system'], 'browser' => $parser['browser'], 'ip_address' => (string) ($_SERVER['REMOTE_ADDR'] ?? '')]);
        $this->database->pdo()->prepare('INSERT INTO user_sessions (user_id, session_hash, device_identifier, device_type, operating_system, browser, ip_address, expires_at) VALUES (:user_id, :session_hash, :device_identifier, :device_type, :operating_system, :browser, :ip_address, DATE_ADD(NOW(), INTERVAL 30 DAY))')->execute([
            'user_id' => $userId, 'session_hash' => $sessionHash, 'device_identifier' => $deviceHash, 'device_type' => $parser['device_type'], 'operating_system' => $parser['operating_system'], 'browser' => $parser['browser'], 'ip_address' => (string) ($_SERVER['REMOTE_ADDR'] ?? ''),
        ]);
    }

    /** @return array<string,mixed> */
    public function sessions(array $actor, bool $activeOnly = true): array
    {
        $sql = 'SELECT id, status, device_type, operating_system, browser, ip_address, location_label, last_activity_at, expires_at, ended_at, created_at, session_hash FROM user_sessions WHERE user_id = :user_id';
        if ($activeOnly) $sql .= " AND status = 'active' AND expires_at > NOW()";
        $sql .= ' ORDER BY last_activity_at DESC, id DESC';
        $statement = $this->database->pdo()->prepare($sql);
        $statement->execute(['user_id' => (int) $actor['id']]);
        $currentHash = (string) ($_SESSION['security_session_hash'] ?? '');
        return ['items' => array_map(static function (array $row) use ($currentHash): array {
            $isCurrent = $currentHash !== '' && hash_equals($currentHash, (string) $row['session_hash']);
            unset($row['session_hash']);
            $row['is_current'] = $isCurrent;
            return $row;
        }, $statement->fetchAll())];
    }

    public function revokeSession(array $actor, int $sessionId): void
    {
        if ($sessionId < 1) Response::error('معرف الجلسة غير صالح.', 'VALIDATION_ERROR', 422);
        $statement = $this->database->pdo()->prepare("UPDATE user_sessions SET status = 'revoked', ended_at = NOW() WHERE id = :id AND user_id = :user_id AND status = 'active'");
        $statement->execute(['id' => $sessionId, 'user_id' => (int) $actor['id']]);
        if ($statement->rowCount() !== 1) Response::error('الجلسة غير موجودة أو منتهية مسبقًا.', 'SESSION_NOT_ACTIVE', 404);
        $this->audit->log((int) $actor['id'], $actor['company_id'] ? (int) $actor['company_id'] : null, 'session_revoked', 'user_session', $sessionId);
        if ($this->isCurrentSession($sessionId)) {
            $_SESSION = [];
        }
    }

    public function revokeOtherSessions(array $actor): int
    {
        $currentHash = (string) ($_SESSION['security_session_hash'] ?? '');
        $statement = $this->database->pdo()->prepare("UPDATE user_sessions SET status = 'revoked', ended_at = NOW() WHERE user_id = :user_id AND status = 'active' AND session_hash <> :session_hash");
        $statement->execute(['user_id' => (int) $actor['id'], 'session_hash' => $currentHash]);
        $count = $statement->rowCount();
        $this->audit->log((int) $actor['id'], $actor['company_id'] ? (int) $actor['company_id'] : null, 'sessions_revoked_others', 'user', (int) $actor['id'], null, ['count' => $count]);
        return $count;
    }

    /** @return array<string,mixed> */
    public function activity(array $actor, array $filters = []): array
    {
        $sql = 'SELECT id, action, entity_type, entity_id, new_values, ip_address, user_agent, created_at FROM audit_logs WHERE user_id = :user_id';
        $params = ['user_id' => (int) $actor['id']];
        if (($filters['action'] ?? '') !== '') { $sql .= ' AND action = :action'; $params['action'] = mb_substr((string) $filters['action'], 0, 100); }
        if (($filters['from'] ?? '') !== '') { $sql .= ' AND created_at >= :date_from'; $params['date_from'] = (string) $filters['from'] . ' 00:00:00'; }
        if (($filters['to'] ?? '') !== '') { $sql .= ' AND created_at <= :date_to'; $params['date_to'] = (string) $filters['to'] . ' 23:59:59'; }
        $sql .= ' ORDER BY created_at DESC, id DESC LIMIT 200';
        $statement = $this->database->pdo()->prepare($sql); $statement->execute($params);
        return ['items' => $statement->fetchAll()];
    }

    /** @return array<string,mixed> */
    public function adminSessions(array $admin, int $userId, bool $activeOnly = true): array
    {
        if ($userId < 1) Response::error('معرف العميل غير صالح.', 'VALIDATION_ERROR', 422);
        $this->assertUserAdminScope($admin, $userId);
        return $this->sessions(['id' => $userId], $activeOnly);
    }

    /** @return array<string,mixed> */
    public function adminActivity(array $admin, int $userId, array $filters = []): array
    {
        if ($userId < 1) Response::error('معرف العميل غير صالح.', 'VALIDATION_ERROR', 422);
        $this->assertUserAdminScope($admin, $userId);
        return $this->activity(['id' => $userId], $filters);
    }

    /** @return array<string,mixed> */
    public function adminSessionOverview(array $filters = []): array
    {
        $pdo = $this->database->pdo();
        // عند تمرير company_id تُقيَّد العدادات والقائمة بنطاق الشركة، وإلا فهي عامة على كل الجلسات.
        $companyId = filter_var($filters['company_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
        $companyId = $companyId === false ? null : $companyId;
        $companyWhere = '';
        $companyParams = [];
        if ($companyId !== null) {
            $companyWhere = ' AND (EXISTS (SELECT 1 FROM company_users cu WHERE cu.user_id = u.id AND cu.company_id = :company_user_scope) OR EXISTS (SELECT 1 FROM user_roles urc WHERE urc.user_id = u.id AND urc.company_id = :role_user_scope))';
            $companyParams['company_user_scope'] = $companyId;
            $companyParams['role_user_scope'] = $companyId;
        }
        $summaryStatement = $pdo->prepare("SELECT SUM(s.status = 'active' AND s.expires_at > NOW()) AS active_count, SUM(s.status = 'active' AND s.expires_at > NOW() AND s.last_activity_at >= NOW() - INTERVAL 5 MINUTE) AS online_count, SUM(s.status = 'expired') AS expired_count, SUM(s.status = 'revoked') AS revoked_count, SUM(s.status = 'logged_out') AS logged_out_count FROM user_sessions s INNER JOIN users u ON u.id = s.user_id WHERE 1=1{$companyWhere}");
        $summaryStatement->execute($companyParams);
        $summary = $summaryStatement->fetch() ?: [];
        $stats = ['active' => (int) ($summary['active_count'] ?? 0), 'online' => (int) ($summary['online_count'] ?? 0), 'expired' => (int) ($summary['expired_count'] ?? 0), 'revoked' => (int) ($summary['revoked_count'] ?? 0), 'logged_out' => (int) ($summary['logged_out_count'] ?? 0)];
        $sql = 'SELECT s.id, s.user_id, u.full_name, u.email, u.phone, u.status AS account_status, u.last_login_at, s.status, s.device_identifier, s.device_type, s.operating_system, s.browser, s.ip_address, s.location_label, s.last_activity_at, s.expires_at, s.ended_at, s.created_at, COALESCE(d.is_trusted, 0) AS device_is_trusted, COALESCE(d.blocked, 0) AS device_is_blocked, d.trusted_at, (SELECT COUNT(*) FROM user_sessions sx WHERE sx.user_id = s.user_id AND sx.status = \'active\' AND sx.expires_at > NOW()) AS active_session_count, (SELECT COUNT(DISTINCT sd.device_identifier) FROM user_sessions sd WHERE sd.user_id = s.user_id AND sd.status = \'active\' AND sd.expires_at > NOW()) AS active_device_count, COALESCE((SELECT r.code FROM user_roles ur INNER JOIN roles r ON r.id = ur.role_id WHERE ur.user_id = u.id ORDER BY r.code = \'customer\' DESC, r.code = \'agent\' DESC LIMIT 1), \'user\') AS role_code FROM user_sessions s INNER JOIN users u ON u.id = s.user_id LEFT JOIN user_devices d ON d.user_id = s.user_id AND d.device_identifier = s.device_identifier WHERE 1=1' . $companyWhere;
        $params = $companyParams;
        $scope = (string) ($filters['scope'] ?? 'active');
        if ($scope === 'active') { $sql .= " AND s.status = 'active' AND s.expires_at > NOW()"; }
        elseif ($scope === 'online') { $sql .= " AND s.status = 'active' AND s.expires_at > NOW() AND s.last_activity_at >= NOW() - INTERVAL 5 MINUTE"; }
        elseif (in_array($scope, ['expired', 'revoked', 'logged_out'], true)) { $sql .= ' AND s.status = :scope_status'; $params['scope_status'] = $scope; }
        elseif (($filters['status'] ?? '') !== '') { $sql .= ' AND s.status = :status'; $params['status'] = (string) $filters['status']; }
        if (($filters['q'] ?? '') !== '') { $sql .= ' AND (u.full_name LIKE :query OR u.email LIKE :query OR u.phone LIKE :query OR s.ip_address LIKE :query)'; $params['query'] = '%' . mb_substr((string) $filters['q'], 0, 100) . '%'; }
        $role = (string) ($filters['role'] ?? '');
        if (in_array($role, ['customer', 'agent', 'user'], true)) { $sql .= ' AND EXISTS (SELECT 1 FROM user_roles urf INNER JOIN roles rf ON rf.id = urf.role_id WHERE urf.user_id = u.id AND rf.code = :role_code)'; $params['role_code'] = $role; }
        $sql .= ' ORDER BY (s.status = \'active\') DESC, s.last_activity_at DESC, s.id DESC LIMIT 500';
        $statement = $pdo->prepare($sql); $statement->execute($params);
        return ['items' => $statement->fetchAll(), 'stats' => $stats, 'refreshed_at' => date('Y-m-d H:i:s')];
    }

    /** @return array<string,int|string> */
    public function getSecuritySettings(): array
    {
        return $this->securitySettings();
    }

    /** @return array<string,int|string> */
    public function updateSecuritySettings(array $input, array $admin): array
    {
        $current = $this->securitySettings();
        $values = [
            'allow_multiple_sessions' => array_key_exists('allow_multiple_sessions', $input) ? (!empty($input['allow_multiple_sessions']) ? 1 : 0) : (int) $current['allow_multiple_sessions'],
            'allow_multiple_devices' => array_key_exists('allow_multiple_devices', $input) ? (!empty($input['allow_multiple_devices']) ? 1 : 0) : (int) $current['allow_multiple_devices'],
            'max_sessions_per_user' => max(1, min(50, (int) ($input['max_sessions_per_user'] ?? $current['max_sessions_per_user']))),
            'max_devices_per_user' => max(1, min(20, (int) ($input['max_devices_per_user'] ?? $current['max_devices_per_user']))),
            'idle_timeout_minutes' => max(5, min(1440, (int) ($input['idle_timeout_minutes'] ?? $current['idle_timeout_minutes']))),
            // سياسة الأجهزة الموثوقة (تُحدَّث فقط عند إرسالها لتفادي مسح بيانات اللوحات القديمة).
            'trusted_devices_enabled' => array_key_exists('trusted_devices_enabled', $input) ? (!empty($input['trusted_devices_enabled']) ? 1 : 0) : (int) $current['trusted_devices_enabled'],
            'trust_days' => max(1, min(365, (int) ($input['trust_days'] ?? $current['trust_days']))),
            'session_days' => max(1, min(365, (int) ($input['session_days'] ?? $current['session_days']))),
            'require_otp_new_device' => array_key_exists('require_otp_new_device', $input) ? (!empty($input['require_otp_new_device']) ? 1 : 0) : (int) $current['require_otp_new_device'],
            'reverify_on_security_event' => array_key_exists('reverify_on_security_event', $input) ? (!empty($input['reverify_on_security_event']) ? 1 : 0) : (int) $current['reverify_on_security_event'],
            'untrust_policy' => in_array((string) ($input['untrust_policy'] ?? ''), ['manual', 'on_password_change', 'on_security_event'], true) ? (string) $input['untrust_policy'] : (string) $current['untrust_policy'],
        ];
        $this->database->pdo()->prepare('UPDATE security_settings SET allow_multiple_sessions=:allow_multiple_sessions, allow_multiple_devices=:allow_multiple_devices, max_sessions_per_user=:max_sessions_per_user, max_devices_per_user=:max_devices_per_user, idle_timeout_minutes=:idle_timeout_minutes, trusted_devices_enabled=:trusted_devices_enabled, trust_days=:trust_days, session_days=:session_days, require_otp_new_device=:require_otp_new_device, reverify_on_security_event=:reverify_on_security_event, untrust_policy=:untrust_policy, updated_by=:updated_by WHERE id=1')->execute($values + ['updated_by' => (int) $admin['id']]);
        $this->audit->log((int) $admin['id'], $admin['company_id'] ? (int) $admin['company_id'] : null, 'security_settings_updated', 'security_settings', 1, null, $values);
        return $this->securitySettings();
    }

    public function adminRevokeSession(array $admin, int $sessionId): void
    {
        if ($sessionId < 1) Response::error('معرف الجلسة غير صالح.', 'VALIDATION_ERROR', 422);
        $this->assertSessionAdminScope($admin, $sessionId);
        $statement = $this->database->pdo()->prepare("UPDATE user_sessions SET status = 'revoked', ended_at = NOW() WHERE id = :id AND status = 'active'");
        $statement->execute(['id' => $sessionId]);
        if ($statement->rowCount() !== 1) Response::error('الجلسة غير موجودة أو منتهية مسبقًا.', 'SESSION_NOT_ACTIVE', 404);
        $this->audit->log((int) $admin['id'], $admin['company_id'] ? (int) $admin['company_id'] : null, 'admin_session_revoked', 'user_session', $sessionId);
    }

    public function adminBlockDevice(array $admin, int $sessionId): void
    {
        $this->assertSessionAdminScope($admin, $sessionId);
        $query = $this->database->pdo()->prepare('SELECT user_id, device_identifier FROM user_sessions WHERE id = :id LIMIT 1');
        $query->execute(['id' => $sessionId]); $row = $query->fetch();
        if (!is_array($row) || trim((string) ($row['device_identifier'] ?? '')) === '') Response::error('الجهاز غير موجود أو لا يملك معرفًا آمنًا.', 'DEVICE_NOT_FOUND', 404);
        $this->database->pdo()->prepare('UPDATE user_devices SET blocked = 1, is_trusted = 0, trusted_at = NULL WHERE user_id = :user_id AND device_identifier = :device_identifier')->execute(['user_id' => (int) $row['user_id'], 'device_identifier' => $row['device_identifier']]);
        $this->database->pdo()->prepare("UPDATE user_sessions SET status = 'revoked', ended_at = NOW() WHERE user_id = :user_id AND device_identifier = :device_identifier AND status = 'active'")->execute(['user_id' => (int) $row['user_id'], 'device_identifier' => $row['device_identifier']]);
        $this->audit->log((int) $admin['id'], $admin['company_id'] ? (int) $admin['company_id'] : null, 'admin_device_blocked', 'user_device', (int) $row['user_id']);
    }

    public function adminUnblockDevice(array $admin, int $userId, string $deviceIdentifier): void
    {
        $this->assertUserAdminScope($admin, $userId);
        $this->database->pdo()->prepare('UPDATE user_devices SET blocked = 0 WHERE user_id = :user_id AND device_identifier = :device_identifier')
            ->execute(['user_id' => $userId, 'device_identifier' => $deviceIdentifier]);
        $this->audit->log((int) $admin['id'], $admin['company_id'] ? (int) $admin['company_id'] : null, 'admin_device_unblocked', 'user_device', $userId);
    }

    public function adminBlockDeviceByIdentifier(array $admin, int $userId, string $deviceIdentifier): void
    {
        $this->assertUserAdminScope($admin, $userId);
        $this->database->transaction(function (PDO $pdo) use ($userId, $deviceIdentifier): void {
            $device = $pdo->prepare('UPDATE user_devices SET blocked = 1, is_trusted = 0, trusted_at = NULL WHERE user_id = :user_id AND device_identifier = :device_identifier');
            $device->execute(['user_id' => $userId, 'device_identifier' => $deviceIdentifier]);
            if ($device->rowCount() !== 1) Response::error('الجهاز غير موجود.', 'DEVICE_NOT_FOUND', 404);
            $pdo->prepare("UPDATE user_sessions SET status = 'revoked', ended_at = NOW() WHERE user_id = :user_id AND device_identifier = :device_identifier AND status = 'active'")
                ->execute(['user_id' => $userId, 'device_identifier' => $deviceIdentifier]);
        });
        $this->audit->log((int) $admin['id'], $admin['company_id'] ? (int) $admin['company_id'] : null, 'admin_device_blocked', 'user_device', $userId);
    }

    public function adminUntrustDevice(array $admin, int $userId, string $deviceIdentifier): void
    {
        $this->assertUserAdminScope($admin, $userId);
        $this->database->pdo()->prepare('UPDATE user_devices SET is_trusted = 0, trusted_at = NULL WHERE user_id = :user_id AND device_identifier = :device_identifier')
            ->execute(['user_id' => $userId, 'device_identifier' => $deviceIdentifier]);
        $this->audit->log((int) $admin['id'], $admin['company_id'] ? (int) $admin['company_id'] : null, 'admin_device_untrusted', 'user_device', $userId);
    }

    public function adminRemoveDevice(array $admin, int $userId, string $deviceIdentifier): void
    {
        $this->assertUserAdminScope($admin, $userId);
        $this->database->transaction(function (PDO $pdo) use ($userId, $deviceIdentifier): void {
            $device = $pdo->prepare('DELETE FROM user_devices WHERE user_id = :user_id AND device_identifier = :device_identifier');
            $device->execute(['user_id' => $userId, 'device_identifier' => $deviceIdentifier]);
            if ($device->rowCount() !== 1) Response::error('الجهاز غير موجود.', 'DEVICE_NOT_FOUND', 404);
            $pdo->prepare("UPDATE user_sessions SET status = 'revoked', ended_at = NOW() WHERE user_id = :user_id AND device_identifier = :device_identifier AND status = 'active'")
                ->execute(['user_id' => $userId, 'device_identifier' => $deviceIdentifier]);
        });
        $this->audit->log((int) $admin['id'], $admin['company_id'] ? (int) $admin['company_id'] : null, 'admin_device_removed', 'user_device', $userId);
    }

    public function adminRevokeDeviceSessions(array $admin, int $userId, string $deviceIdentifier): void
    {
        $this->assertUserAdminScope($admin, $userId);
        $this->database->pdo()->prepare("UPDATE user_sessions SET status = 'revoked', ended_at = NOW() WHERE user_id = :user_id AND device_identifier = :device_identifier AND status = 'active'")
            ->execute(['user_id' => $userId, 'device_identifier' => $deviceIdentifier]);
        $this->audit->log((int) $admin['id'], $admin['company_id'] ? (int) $admin['company_id'] : null, 'admin_device_sessions_revoked', 'user_device', $userId);
    }

    public function adminRevokeAllUserSessions(array $admin, int $userId): void
    {
        $this->assertUserAdminScope($admin, $userId);
        $this->database->pdo()->prepare("UPDATE user_sessions SET status = 'revoked', ended_at = NOW() WHERE user_id = :user_id AND status = 'active'")
            ->execute(['user_id' => $userId]);
        $this->audit->log((int) $admin['id'], $admin['company_id'] ? (int) $admin['company_id'] : null, 'admin_user_sessions_revoked_all', 'user', $userId);
    }

    public function adminUserDevices(array $admin, int $userId): array
    {
        $this->assertUserAdminScope($admin, $userId);
        $statement = $this->database->pdo()->prepare('SELECT * FROM user_devices WHERE user_id = :user_id ORDER BY last_seen_at DESC');
        $statement->execute(['user_id' => $userId]);
        return ['items' => $statement->fetchAll()];
    }

    /** Guard: a non super-admin actor may only manage users inside its own company. */
    private function assertUserAdminScope(array $admin, int $userId): void
    {
        if (in_array('super_admin', $admin['roles'] ?? [], true)) {
            return;
        }
        $companyId = (int) ($admin['company_id'] ?? 0);
        if ($companyId <= 0) {
            Response::error('لا يمكنك إدارة بيانات مستخدم خارج نطاق شركتك.', 'FORBIDDEN', 403);
        }
        $belongs = $this->scalar('SELECT 1 FROM company_users WHERE user_id = :user_id AND company_id = :company_id LIMIT 1', ['user_id' => $userId, 'company_id' => $companyId])
            ?? $this->scalar('SELECT 1 FROM user_roles WHERE user_id = :uid AND company_id = :cid LIMIT 1', ['uid' => $userId, 'cid' => $companyId]);
        if ($belongs === null) {
            Response::error('لا يمكنك إدارة بيانات مستخدم خارج نطاق شركتك.', 'FORBIDDEN', 403);
        }
    }

    /** Guard: a non super-admin actor may only manage sessions of users inside its own company. */
    private function assertSessionAdminScope(array $admin, int $sessionId): void
    {
        if (in_array('super_admin', $admin['roles'] ?? [], true)) {
            return;
        }
        $companyId = (int) ($admin['company_id'] ?? 0);
        if ($companyId <= 0) {
            Response::error('لا يمكنك إدارة جلسات مستخدم خارج نطاق شركتك.', 'FORBIDDEN', 403);
        }
        $statement = $this->database->pdo()->prepare('SELECT user_id FROM user_sessions WHERE id = :id LIMIT 1');
        $statement->execute(['id' => $sessionId]);
        $userId = (int) $statement->fetchColumn();
        if ($userId <= 0) {
            return;
        }
        $belongs = $this->scalar('SELECT 1 FROM company_users WHERE user_id = :user_id AND company_id = :company_id LIMIT 1', ['user_id' => $userId, 'company_id' => $companyId])
            ?? $this->scalar('SELECT 1 FROM user_roles WHERE user_id = :uid AND company_id = :cid LIMIT 1', ['uid' => $userId, 'cid' => $companyId]);
        if ($belongs === null) {
            Response::error('لا يمكنك إدارة جلسات مستخدم خارج نطاق شركتك.', 'FORBIDDEN', 403);
        }
    }

    private function recordLoginAttempt(string $email, string $ipAddress, bool $wasSuccessful): void
    {
        $statement = $this->database->pdo()->prepare('INSERT INTO login_attempts (email, ip_address, was_successful) VALUES (:email, :ip_address, :was_successful)');
        $statement->execute(['email' => $email, 'ip_address' => $ipAddress, 'was_successful' => $wasSuccessful ? 1 : 0]);
    }

    private function companyIdForUser(int $userId): ?int
    {
        $companyId = $this->scalar('SELECT company_id FROM user_roles WHERE user_id = :user_id AND company_id IS NOT NULL LIMIT 1', ['user_id' => $userId]);
        return $companyId === null ? null : (int) $companyId;
    }

    /** @param array<string, mixed> $params */
    private function scalar(string $sql, array $params): mixed
    {
        $statement = $this->database->pdo()->prepare($sql);
        $statement->execute($params);
        $value = $statement->fetchColumn();
        return $value === false ? null : $value;
    }

    private function ensureProfileImageColumn(): void
    {
        $this->database->ensureColumn('users', 'profile_image_path', "ALTER TABLE users ADD profile_image_path VARCHAR(255) NULL AFTER phone");
    }

    private function ensureVerificationColumns(): void
    {
        foreach (['email_verified_at', 'phone_verified_at'] as $column) {
            $this->database->ensureColumn('users', $column, "ALTER TABLE users ADD {$column} DATETIME NULL");
        }
    }

    private function ensureSecuritySessionTable(): void
    {
        $this->database->pdo()->exec("CREATE TABLE IF NOT EXISTS user_sessions (
            id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
            user_id BIGINT UNSIGNED NOT NULL,
            session_hash CHAR(64) NOT NULL,
            status ENUM('active','expired','logged_out','revoked') NOT NULL DEFAULT 'active',
            device_type VARCHAR(40) NULL,
            operating_system VARCHAR(120) NULL,
            browser VARCHAR(160) NULL,
            ip_address VARCHAR(45) NULL,
            location_label VARCHAR(180) NULL,
            last_activity_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
            expires_at DATETIME NOT NULL,
            ended_at DATETIME NULL,
            created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
            UNIQUE KEY uq_user_sessions_hash (session_hash),
            KEY idx_user_sessions_user_status (user_id, status, last_activity_at),
            KEY idx_user_sessions_expiry (status, expires_at),
            CONSTRAINT fk_user_sessions_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci");
    }

    private function ensureDeviceColumns(): void
    {
        $this->database->ensureColumn('user_devices', 'blocked', "ALTER TABLE user_devices ADD blocked TINYINT(1) NOT NULL DEFAULT 0");
        $this->database->ensureColumn('user_devices', 'is_trusted', "ALTER TABLE user_devices ADD is_trusted TINYINT(1) NOT NULL DEFAULT 0 AFTER blocked");
        $this->database->ensureColumn('user_devices', 'trusted_at', "ALTER TABLE user_devices ADD trusted_at DATETIME NULL AFTER is_trusted");
        $this->database->ensureColumn('user_sessions', 'device_identifier', "ALTER TABLE user_sessions ADD device_identifier CHAR(64) NULL AFTER session_hash");
    }

    private function ensureSecuritySettingsTable(): void
    {
        $this->database->pdo()->exec("CREATE TABLE IF NOT EXISTS security_settings (id TINYINT UNSIGNED NOT NULL PRIMARY KEY, allow_multiple_sessions TINYINT(1) NOT NULL DEFAULT 1, allow_multiple_devices TINYINT(1) NOT NULL DEFAULT 1, max_sessions_per_user SMALLINT UNSIGNED NOT NULL DEFAULT 5, max_devices_per_user SMALLINT UNSIGNED NOT NULL DEFAULT 5, idle_timeout_minutes SMALLINT UNSIGNED NOT NULL DEFAULT 30, updated_by BIGINT UNSIGNED NULL, updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP, CONSTRAINT fk_security_settings_user FOREIGN KEY (updated_by) REFERENCES users(id) ON DELETE SET NULL) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci");
        $this->database->pdo()->exec('INSERT IGNORE INTO security_settings (id) VALUES (1)');
    }

    /** @return array<string,int> */
    private function securitySettings(): array
    {
        $row = $this->database->pdo()->query('SELECT allow_multiple_sessions, allow_multiple_devices, max_sessions_per_user, max_devices_per_user, idle_timeout_minutes, trusted_devices_enabled, trust_days, session_days, require_otp_new_device, reverify_on_security_event, untrust_policy FROM security_settings WHERE id=1')->fetch() ?: [];
        return [
            'allow_multiple_sessions' => (int) ($row['allow_multiple_sessions'] ?? 1),
            'allow_multiple_devices' => (int) ($row['allow_multiple_devices'] ?? 1),
            'max_sessions_per_user' => (int) ($row['max_sessions_per_user'] ?? 5),
            'max_devices_per_user' => (int) ($row['max_devices_per_user'] ?? 5),
            'idle_timeout_minutes' => (int) ($row['idle_timeout_minutes'] ?? 30),
            'trusted_devices_enabled' => (int) ($row['trusted_devices_enabled'] ?? 1),
            'trust_days' => (int) ($row['trust_days'] ?? 30),
            'session_days' => (int) ($row['session_days'] ?? 30),
            'require_otp_new_device' => (int) ($row['require_otp_new_device'] ?? 1),
            'reverify_on_security_event' => (int) ($row['reverify_on_security_event'] ?? 1),
            'untrust_policy' => (string) ($row['untrust_policy'] ?? 'on_password_change'),
        ];
    }

    private function trimSessionLimits(int $userId, string $deviceHash, int $maxSessions, int $maxDevices): void
    {
        $pdo = $this->database->pdo();
        $q = $pdo->prepare("SELECT id FROM user_sessions WHERE user_id=:user_id AND status='active' AND expires_at>NOW() ORDER BY last_activity_at ASC, id ASC"); $q->execute(['user_id' => $userId]);
        $ids = array_map('intval', $q->fetchAll(PDO::FETCH_COLUMN));
        while (count($ids) >= $maxSessions) { $id = array_shift($ids); $pdo->prepare("UPDATE user_sessions SET status='revoked', ended_at=NOW() WHERE id=:id")->execute(['id' => $id]); }
        $q = $pdo->prepare("SELECT device_identifier FROM user_sessions WHERE user_id=:user_id AND status='active' AND expires_at>NOW() GROUP BY device_identifier ORDER BY MIN(last_activity_at) ASC"); $q->execute(['user_id' => $userId]); $devices = $q->fetchAll(PDO::FETCH_COLUMN);
        while (count($devices) >= $maxDevices && !in_array($deviceHash, $devices, true)) { $old = array_shift($devices); $pdo->prepare("UPDATE user_sessions SET status='revoked', ended_at=NOW() WHERE user_id=:user_id AND device_identifier=:device")->execute(['user_id' => $userId, 'device' => $old]); }
    }

    private function validateWebSession(int $userId): bool
    {
        $hash = (string) ($_SESSION['security_session_hash'] ?? '');
        if ($hash === '') return false;
        $idleMinutes = max(1, min(10080, $this->securitySettings()['idle_timeout_minutes']));
        $statement = $this->database->pdo()->prepare("SELECT s.id FROM user_sessions s LEFT JOIN user_devices d ON d.user_id = s.user_id AND d.device_identifier = s.device_identifier WHERE s.user_id = :user_id AND s.session_hash = :session_hash AND s.status = 'active' AND s.expires_at > NOW() AND s.last_activity_at >= DATE_SUB(NOW(), INTERVAL {$idleMinutes} MINUTE) AND COALESCE(d.blocked, 0) = 0 LIMIT 1");
        $statement->execute(['user_id' => $userId, 'session_hash' => $hash]);
        if (!$statement->fetchColumn()) return false;
        $this->database->pdo()->prepare('UPDATE user_sessions SET last_activity_at = NOW(), ip_address = :ip_address WHERE session_hash = :session_hash')->execute(['ip_address' => (string) ($_SERVER['REMOTE_ADDR'] ?? ''), 'session_hash' => $hash]);
        return true;
    }

    private function endCurrentSession(string $status): void
    {
        $hash = (string) ($_SESSION['security_session_hash'] ?? '');
        if ($hash === '') return;
        $this->database->pdo()->prepare('UPDATE user_sessions SET status = :status, ended_at = NOW() WHERE session_hash = :session_hash AND status = \'active\'')->execute(['status' => $status, 'session_hash' => $hash]);
    }

    private function isCurrentSession(int $sessionId): bool
    {
        $hash = (string) ($_SESSION['security_session_hash'] ?? '');
        if ($hash === '') return false;
        $statement = $this->database->pdo()->prepare('SELECT session_hash FROM user_sessions WHERE id = :id LIMIT 1');
        $statement->execute(['id' => $sessionId]);
        return hash_equals($hash, (string) ($statement->fetchColumn() ?: ''));
    }

    /** @return array{device_type:string,operating_system:string,browser:string} */
    private function parseUserAgent(string $userAgent): array
    {
        $device = preg_match('/Mobile|Android|iPhone|iPad/i', $userAgent) ? (preg_match('/iPad|Tablet/i', $userAgent) ? 'جهاز لوحي' : 'هاتف') : 'كمبيوتر';
        $os = preg_match('/Windows NT ([0-9.]+)/i', $userAgent, $m) ? 'Windows ' . $m[1] : (preg_match('/Android ([0-9.]+)/i', $userAgent, $m) ? 'Android ' . $m[1] : (preg_match('/(iPhone|iPad).*OS ([0-9_]+)/i', $userAgent, $m) ? $m[1] . ' ' . str_replace('_', '.', $m[2]) : (stripos($userAgent, 'Mac OS X') !== false ? 'macOS' : (stripos($userAgent, 'Linux') !== false ? 'Linux' : 'غير معروف'))));
        $browser = preg_match('/Edg\/([0-9.]+)/i', $userAgent, $m) ? 'Edge ' . $m[1] : (preg_match('/Chrome\/([0-9.]+)/i', $userAgent, $m) ? 'Chrome ' . $m[1] : (preg_match('/Firefox\/([0-9.]+)/i', $userAgent, $m) ? 'Firefox ' . $m[1] : (preg_match('/Version\/([0-9.]+).*Safari/i', $userAgent, $m) ? 'Safari ' . $m[1] : 'غير معروف')));
        return ['device_type' => $device, 'operating_system' => mb_substr($os, 0, 120), 'browser' => mb_substr($browser, 0, 160)];
    }
}
