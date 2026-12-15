<?php

declare(strict_types=1);

namespace App\Includes;

use App\Classes\Database;
use PDO;
use RuntimeException;

final class OtpService
{
    private AuditLogger $audit;
    private const CHANNELS = ['whatsapp', 'sms', 'email'];
    private const PROVIDER_TYPES = ['email', 'sms', 'whatsapp'];
    private const PURPOSES = ['registration', 'login', 'phone_change', 'email_change', 'password_reset', 'test'];
    /** حقول الأسرار المشفّرة لكل نوع مزود. */
    private const PROVIDER_SECRETS = [
        'email' => ['smtp_password'],
        'sms' => ['api_key', 'api_secret'],
        'whatsapp' => ['access_token', 'app_secret'],
    ];

    public function __construct(private Database $database)
    {
        $this->audit = new AuditLogger($database);
        $this->ensureSchema();
    }

    /** @return array<string,mixed> */
    public function publicSettings(): array
    {
        $settings = $this->loadSettings();
        $enabled = (int) $settings['enabled'] === 1;
        return [
            'enabled' => $enabled ? 1 : 0,
            'code_length' => (int) $settings['code_length'],
            'ttl_minutes' => (int) $settings['ttl_minutes'],
            'resend_after_seconds' => (int) $settings['resend_after_seconds'],
            'max_attempts' => (int) $settings['max_attempts'],
            'default_channel' => (string) ($settings['default_channel'] ?? ''),
            'channels' => [
                'whatsapp' => $enabled && (int) $settings['whatsapp_enabled'] === 1 && $this->channelConfigured('whatsapp', $this->providerForChannel('whatsapp')) ? 1 : 0,
                'sms' => $enabled && (int) $settings['sms_enabled'] === 1 && $this->channelConfigured('sms', $this->providerForChannel('sms')) ? 1 : 0,
                'email' => $enabled && (int) $settings['email_enabled'] === 1 && $this->channelConfigured('email', $this->providerForChannel('email')) ? 1 : 0,
            ],
        ];
    }

    /** @return array<string,mixed> */
    public function adminSettings(): array
    {
        $settings = $this->loadSettings();
        $provider = $this->loadProviderSettings();
        foreach (['whatsapp_api_token', 'sms_api_key', 'smtp_password'] as $secret) {
            $provider[$secret . '_configured'] = trim((string) ($provider[$secret] ?? '')) !== '' ? 1 : 0;
            unset($provider[$secret]);
        }
        foreach (self::CHANNELS as $channel) $provider[$channel . '_ready'] = $this->channelConfigured($channel, $this->providerForChannel($channel)) ? 1 : 0;
        return [
            'general' => $settings,
            'providers' => $provider,
            'items' => $this->providerList(),
            'secret_storage_configured' => SecretVault::isConfigured(),
        ];
    }

    /** @param array<string,mixed> $input @param array<string,mixed> $actor @return array<string,mixed> */
    public function updateSettings(array $input, array $actor): array
    {
        $pdo = $this->database->pdo();
        $enabled = $this->boolInput($input['enabled'] ?? 0);
        $codeLength = max(4, min(8, (int) ($input['code_length'] ?? 6)));
        $ttl = max(1, min(60, (int) ($input['ttl_minutes'] ?? 5)));
        $resend = max(15, min(3600, (int) ($input['resend_after_seconds'] ?? 60)));
        $maxAttempts = max(1, min(10, (int) ($input['max_attempts'] ?? 5)));
        $hour = max(1, min(50, (int) ($input['max_sends_per_hour'] ?? 5)));
        $day = max($hour, min(200, (int) ($input['max_sends_per_day'] ?? 20)));
        $lockout = max(1, min(1440, (int) ($input['lockout_minutes'] ?? 15)));
        $defaultChannel = strtolower(trim((string) ($input['default_channel'] ?? '')));
        $defaultChannel = in_array($defaultChannel, self::CHANNELS, true) ? $defaultChannel : null;
        $channels = [
            'whatsapp_enabled' => $this->boolInput($input['whatsapp_enabled'] ?? 0),
            'sms_enabled' => $this->boolInput($input['sms_enabled'] ?? 0),
            'email_enabled' => $this->boolInput($input['email_enabled'] ?? 0),
        ];
        $pdo->prepare('UPDATE otp_settings SET enabled = :enabled, code_length = :code_length, ttl_minutes = :ttl_minutes, resend_after_seconds = :resend_after_seconds, max_attempts = :max_attempts, max_sends_per_hour = :hour, max_sends_per_day = :day, lockout_minutes = :lockout, default_channel = :default_channel, whatsapp_enabled = :whatsapp_enabled, sms_enabled = :sms_enabled, email_enabled = :email_enabled, updated_by_user_id = :updated_by WHERE id = 1')->execute([
            'enabled' => $enabled,
            'code_length' => $codeLength,
            'ttl_minutes' => $ttl,
            'resend_after_seconds' => $resend,
            'max_attempts' => $maxAttempts,
            'hour' => $hour,
            'day' => $day,
            'lockout' => $lockout,
            'default_channel' => $defaultChannel,
            ...$channels,
            'updated_by' => (int) ($actor['id'] ?? 0) ?: null,
        ]);
        $provider = $this->loadProviderSettings();
        $secretMap = ['whatsapp_api_token' => 'whatsapp_api_token', 'sms_api_key' => 'sms_api_key', 'smtp_password' => 'smtp_password'];
        $providerFields = [
            'whatsapp_provider' => $this->nullableText($input['whatsapp_provider'] ?? $provider['whatsapp_provider'] ?? null, 80),
            'whatsapp_api_url' => $this->nullableUrl($input['whatsapp_api_url'] ?? $provider['whatsapp_api_url'] ?? null),
            'whatsapp_phone_number_id' => $this->nullableText($input['whatsapp_phone_number_id'] ?? $provider['whatsapp_phone_number_id'] ?? null, 180),
            'whatsapp_template_name' => $this->nullableText($input['whatsapp_template_name'] ?? $provider['whatsapp_template_name'] ?? null, 180),
            'whatsapp_language' => $this->nullableText($input['whatsapp_language'] ?? $provider['whatsapp_language'] ?? 'ar', 40) ?? 'ar',
            'sms_provider' => $this->nullableText($input['sms_provider'] ?? $provider['sms_provider'] ?? null, 80),
            'sms_api_url' => $this->nullableUrl($input['sms_api_url'] ?? $provider['sms_api_url'] ?? null),
            'sms_sender_id' => $this->nullableText($input['sms_sender_id'] ?? $provider['sms_sender_id'] ?? null, 120),
            'smtp_host' => $this->nullableText($input['smtp_host'] ?? $provider['smtp_host'] ?? null, 255),
            'smtp_port' => max(1, min(65535, (int) ($input['smtp_port'] ?? $provider['smtp_port'] ?? 587))),
            'smtp_username' => $this->nullableText($input['smtp_username'] ?? $provider['smtp_username'] ?? null, 255),
            'smtp_encryption' => in_array((string) ($input['smtp_encryption'] ?? $provider['smtp_encryption'] ?? 'tls'), ['none', 'tls', 'ssl'], true) ? (string) ($input['smtp_encryption'] ?? $provider['smtp_encryption'] ?? 'tls') : 'tls',
            'from_email' => filter_var(trim((string) ($input['from_email'] ?? $provider['from_email'] ?? '')), FILTER_VALIDATE_EMAIL) ?: null,
            'from_name' => $this->nullableText($input['from_name'] ?? $provider['from_name'] ?? null, 180),
        ];
        $params = ['updated_by' => (int) ($actor['id'] ?? 0) ?: null];
        $sets = [];
        foreach ($providerFields as $column => $value) {
            $sets[] = "{$column} = :{$column}";
            $params[$column] = $value;
        }
        foreach ($secretMap as $column => $key) {
            $secret = trim((string) ($input[$key] ?? ''));
            if ($secret !== '') {
                $sets[] = "{$column} = :{$column}";
                $params[$column] = $this->encryptSecret($secret);
            }
        }
        $sets[] = 'updated_by_user_id = :updated_by';
        $pdo->prepare('UPDATE otp_provider_settings SET ' . implode(', ', $sets) . ' WHERE id = 1')->execute($params);
        return $this->adminSettings();
    }

    /** @return list<array<string,string>> */
    public function availableChannels(?string $email, ?string $phone): array
    {
        $settings = $this->loadSettings();
        if ((int) $settings['enabled'] !== 1) return [];
        $available = [];
        if ($phone !== null && $this->normalizePhone($phone) !== null) {
            if ((int) $settings['whatsapp_enabled'] === 1 && $this->channelConfigured('whatsapp', $this->providerForChannel('whatsapp'))) $available[] = ['channel' => 'whatsapp', 'label' => 'واتساب'];
            if ((int) $settings['sms_enabled'] === 1 && $this->channelConfigured('sms', $this->providerForChannel('sms'))) $available[] = ['channel' => 'sms', 'label' => 'رسالة نصية'];
        }
        if ($email !== null && filter_var(trim($email), FILTER_VALIDATE_EMAIL) !== false && (int) $settings['email_enabled'] === 1 && $this->channelConfigured('email', $this->providerForChannel('email'))) {
            $available[] = ['channel' => 'email', 'label' => 'البريد الإلكتروني'];
        }
        return $available;
    }

    /** @param array<string,mixed> $input @return array<string,mixed> */
    public function startRegistration(array $input): array
    {
        $fullName = Security::cleanText($input['full_name'] ?? null, 180);
        $email = filter_var(trim((string) ($input['email'] ?? '')), FILTER_VALIDATE_EMAIL);
        $phone = $this->normalizePhone((string) ($input['phone'] ?? ''));
        $password = (string) ($input['password'] ?? '');
        $countryId = filter_var($input['country_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
        $cityId = filter_var($input['city_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
        if ($email === false || $phone === null) Response::error('تحقق من الاسم والبريد ورقم الهاتف.', 'VALIDATION_ERROR', 422);
        if (!$countryId || !$cityId) {
            $default = $this->database->pdo()->query("SELECT c.id AS city_id, c.country_id FROM cities c INNER JOIN countries co ON co.id = c.country_id WHERE c.is_active = 1 AND co.is_active = 1 ORDER BY c.id LIMIT 1")->fetch();
            if (is_array($default)) { $countryId = (int) $default['country_id']; $cityId = (int) $default['city_id']; }
        }
        if (!$countryId || !$cityId) Response::error('لا توجد مدينة متاحة لإنشاء الحساب حاليًا.', 'VALIDATION_ERROR', 422);
        PasswordPolicy::validate($this->database, $password);
        $pdo = $this->database->pdo();
        $existing = $pdo->prepare('SELECT id FROM users WHERE email = :email OR email = :email2 OR phone = :phone OR phone = :phone2 LIMIT 1');
        $existing->execute(['email' => $email, 'email2' => mb_strtolower($email), 'phone' => $phone, 'phone2' => (string) ($input['phone'] ?? '')]);
        if ($existing->fetch()) Response::error('البريد الإلكتروني أو رقم الهاتف مسجل مسبقًا.', 'DUPLICATE_ACCOUNT', 409);
        $country = $pdo->prepare('SELECT id FROM countries WHERE id = :id AND is_active = 1');
        $country->execute(['id' => $countryId]);
        $city = $pdo->prepare('SELECT id FROM cities WHERE id = :id AND country_id = :country_id AND is_active = 1');
        $city->execute(['id' => $cityId, 'country_id' => $countryId]);
        if (!$country->fetch() || !$city->fetch()) Response::error('الدولة أو المدينة المختارة غير متاحة.', 'VALIDATION_ERROR', 422);
        $channel = $this->selectRequestedChannel($input['channel'] ?? null, (string) $email, $phone);
        $destination = $channel === 'email' ? (string) $email : $phone;
        $challenge = $this->createChallenge('registration', $channel, $destination, [
            'full_name' => $fullName,
            'email' => (string) $email,
            'phone' => $phone,
            'password_hash' => password_hash($password, PASSWORD_DEFAULT),
            'country_id' => (int) $countryId,
            'city_id' => (int) $cityId,
        ]);
        return $challenge;
    }

    /** @param array<string,mixed> $input @return array<string,mixed> */
    public function startLogin(array $input): array
    {
        $identifier = trim((string) ($input['identifier'] ?? $input['email'] ?? $input['phone'] ?? ''));
        if ($identifier === '') Response::error('أدخل البريد الإلكتروني أو رقم الهاتف.', 'VALIDATION_ERROR', 422);
        $normalizedPhone = $this->normalizePhone($identifier);
        $pdo = $this->database->pdo();
        $statement = $pdo->prepare('SELECT id, email, phone, status FROM users WHERE email = :email OR username = :username OR phone = :phone OR phone = :raw_phone LIMIT 1');
        $statement->execute(['email' => $identifier, 'username' => $identifier, 'phone' => $normalizedPhone ?? $identifier, 'raw_phone' => $identifier]);
        $user = $statement->fetch();
        if (!is_array($user) || (string) $user['status'] !== 'active') Response::error('تعذر بدء التحقق بهذه البيانات.', 'OTP_UNAVAILABLE', 422);
        $auth = new Auth($this->database);
        $deviceHash = $auth->getCurrentDeviceHash();
        if ((int) ($_SESSION['otp_login_user_id'] ?? 0) !== (int) $user['id']
            || !hash_equals((string) ($_SESSION['otp_login_device_hash'] ?? ''), $deviceHash)
            || (int) ($_SESSION['otp_login_expires_at'] ?? 0) < time()) {
            Response::error('أعد إدخال كلمة المرور قبل طلب رمز تسجيل الدخول.', 'OTP_LOGIN_PASSWORD_REQUIRED', 401);
        }
        $email = filter_var((string) ($user['email'] ?? ''), FILTER_VALIDATE_EMAIL) ? (string) $user['email'] : null;
        $phone = $this->normalizePhone((string) ($user['phone'] ?? ''));
        $channel = $this->selectRequestedChannel($input['channel'] ?? null, $email ?? '', $phone);
        $destination = $channel === 'email' ? ($email ?? '') : ($phone ?? '');
        return $this->createChallenge('login', $channel, $destination, ['user_id' => (int) $user['id'], 'email' => $email, 'phone' => $phone]) + ['verification_reason' => (string) ($_SESSION['otp_login_reason'] ?? 'new_device')];
    }

    /** @param array<string,mixed> $input @return array<string,mixed> */
    public function verify(array $input, ?Auth $auth = null): array
    {
        $challengeId = trim((string) ($input['challenge_id'] ?? ''));
        $code = trim((string) ($input['code'] ?? ''));
        if (!preg_match('/^[0-9]{4,8}$/', $code) || !preg_match('/^[a-f0-9]{64}$/', $challengeId)) Response::error('رمز التحقق غير صحيح.', 'OTP_INVALID', 422);
        $pdo = $this->database->pdo();
        $row = $this->one($pdo, 'SELECT * FROM otp_challenges WHERE challenge_id = :challenge_id LIMIT 1', ['challenge_id' => $challengeId]);
        if (!$row) Response::error('رمز التحقق غير صحيح أو لم يعد متاحًا.', 'OTP_INVALID', 422);
        if ((string) $row['status'] !== 'sent') {
            $message = (string) $row['status'] === 'expired' ? 'انتهت صلاحية رمز التحقق، يرجى طلب رمز جديد.' : ((string) $row['status'] === 'locked' ? 'انتهت المحاولات المسموح بها، يرجى طلب رمز جديد.' : 'رمز التحقق غير صحيح أو تم استخدامه سابقًا.');
            Response::error($message, 'OTP_NOT_ACTIVE', 422);
        }
        if (strtotime((string) $row['expires_at']) < time()) {
            $this->markStatus($challengeId, 'expired', 'expired');
            Response::error('انتهت صلاحية رمز التحقق، يرجى طلب رمز جديد.', 'OTP_EXPIRED', 422);
        }
        $settings = $this->loadSettings();
        if ((int) $row['attempts'] >= (int) $settings['max_attempts']) {
            $this->markStatus($challengeId, 'locked', 'max_attempts');
            Response::error('عدد المحاولات المسموح بها انتهى.', 'OTP_LOCKED', 429);
        }
        $pdo->prepare('UPDATE otp_challenges SET attempts = attempts + 1 WHERE challenge_id = :id')->execute(['id' => $challengeId]);
        if (!hash_equals((string) $row['code_hash'], hash('sha256', $code))) {
            $newAttempts = (int) $row['attempts'] + 1;
            if ($newAttempts >= (int) $settings['max_attempts']) $this->markStatus($challengeId, 'locked', 'max_attempts');
            Response::error($newAttempts >= (int) $settings['max_attempts'] ? 'عدد المحاولات المسموح بها انتهى.' : 'رمز التحقق غير صحيح.', $newAttempts >= (int) $settings['max_attempts'] ? 'OTP_LOCKED' : 'OTP_INVALID', $newAttempts >= (int) $settings['max_attempts'] ? 429 : 422);
        }
        $this->database->transaction(function (PDO $tx) use ($challengeId): void {
            $tx->prepare("UPDATE otp_challenges SET status = 'verified', used_at = NOW(), verified_at = NOW() WHERE challenge_id = :id AND status = 'sent'")->execute(['id' => $challengeId]);
        });
        $purpose = (string) $row['purpose'];
        $this->audit->log($row['user_id'] !== null ? (int) $row['user_id'] : null, null, 'otp_verified', 'otp_challenge', (int) $row['id'], null, ['purpose' => $purpose, 'channel' => (string) $row['channel']]);
        if ($purpose === 'registration') {
            if (!$auth) $auth = new Auth($this->database);
            $payload = $this->one($pdo, 'SELECT full_name, email, phone, password_hash, country_id, city_id FROM otp_registration_payloads WHERE challenge_id = :id LIMIT 1', ['id' => $challengeId]);
            if (!$payload) Response::error('انتهت بيانات التسجيل، ابدأ التسجيل من جديد.', 'OTP_REGISTRATION_EXPIRED', 422);
            $user = $auth->registerCustomerAfterOtp($payload);
            $verifiedColumn = (string) $row['channel'] === 'email' ? 'email_verified_at' : 'phone_verified_at';
            $pdo->prepare("UPDATE users SET {$verifiedColumn} = NOW() WHERE id = :id")->execute(['id' => (int) $user['id']]);
            $user = $auth->currentUser() ?? $user;
            $pdo->prepare('DELETE FROM otp_registration_payloads WHERE challenge_id = :id')->execute(['id' => $challengeId]);
            return ['user' => $user, 'purpose' => $purpose];
        }
        if ($purpose === 'login') {
            if (!$auth) $auth = new Auth($this->database);
            $user = $auth->loginAfterOtp((int) $row['user_id']);
            return ['user' => $user, 'purpose' => $purpose];
        }
        if (in_array($purpose, ['email_change', 'phone_change'], true)) {
            $column = $purpose === 'email_change' ? 'email_verified_at' : 'phone_verified_at';
            $valueColumn = $purpose === 'email_change' ? 'email' : 'phone';
            $update = $pdo->prepare("UPDATE users SET {$column} = NOW() WHERE id = :id AND {$valueColumn} = :value AND status = 'active'");
            $update->execute(['id' => (int) $row['user_id'], 'value' => (string) $row['destination']]);
            if ($update->rowCount() !== 1) Response::error('تعذر تثبيت بيانات التحقق. أعد حفظ البيانات ثم اطلب رمزًا جديدًا.', 'VERIFICATION_STALE', 409);
            return ['purpose' => $purpose, 'verified' => true, 'field' => $valueColumn];
        }
        return ['purpose' => $purpose, 'verified' => true];
    }

    /** @param array<string,mixed> $input @return array<string,mixed> */
    public function resend(array $input): array
    {
        $challengeId = trim((string) ($input['challenge_id'] ?? ''));
        if (!preg_match('/^[a-f0-9]{64}$/', $challengeId)) Response::error('جلسة التحقق غير صالحة.', 'OTP_INVALID', 422);
        $pdo = $this->database->pdo();
        $row = $this->one($pdo, 'SELECT * FROM otp_challenges WHERE challenge_id = :id LIMIT 1', ['id' => $challengeId]);
        if (!$row || (string) $row['status'] !== 'sent') Response::error('انتهت جلسة التحقق، اطلب رمزًا جديدًا.', 'OTP_NOT_ACTIVE', 422);
        $settings = $this->loadSettings();
        if ((int) ($settings[(string) $row['channel'] . '_enabled'] ?? 0) !== 1) Response::error('قناة الإرسال هذه غير مفعلة حاليًا.', 'OTP_CHANNEL_UNAVAILABLE', 422);
        $remaining = ((int) $settings['resend_after_seconds']) - (time() - strtotime((string) $row['last_sent_at']));
        if ($remaining > 0) Response::error("يمكنك طلب رمز جديد بعد {$remaining} ثانية.", 'OTP_RESEND_WAIT', 429, ['retry_after' => $remaining]);
        $this->enforceRateLimit((string) $row['destination_hash'], (string) $row['ip_address'], (string) $row['channel']);
        $code = $this->generateCode((int) $settings['code_length']);
        try {
            $this->deliver((string) $row['channel'], (string) $row['destination'], $code);
        } catch (RuntimeException) {
            Response::error('تعذر إعادة إرسال رمز التحقق عبر القناة المختارة، يمكنك المحاولة لاحقًا أو اختيار قناة أخرى.', 'OTP_DELIVERY_FAILED', 502);
        }
        $expiresAt = date('Y-m-d H:i:s', time() + ((int) $settings['ttl_minutes'] * 60));
        $pdo->prepare('UPDATE otp_challenges SET code_hash = :hash, expires_at = :expires_at, last_sent_at = NOW(), send_count = send_count + 1, attempts = 0, failure_reason = NULL WHERE challenge_id = :id')->execute(['hash' => hash('sha256', $code), 'expires_at' => $expiresAt, 'id' => $challengeId]);
        $this->audit->log($row['user_id'] !== null ? (int) $row['user_id'] : null, null, 'otp_resent', 'otp_challenge', (int) $row['id'], null, ['purpose' => (string) $row['purpose'], 'channel' => (string) $row['channel']]);
        return ['challenge_id' => $challengeId, 'channel' => (string) $row['channel'], 'expires_at' => $expiresAt, 'resend_after_seconds' => (int) $settings['resend_after_seconds']];
    }

    /** @return array<string,mixed> */
    public function status(string $challengeId): array
    {
        if (!preg_match('/^[a-f0-9]{64}$/', $challengeId)) Response::error('جلسة التحقق غير صالحة.', 'OTP_INVALID', 422);
        $row = $this->one($this->database->pdo(), 'SELECT challenge_id, purpose, channel, status, attempts, expires_at, created_at, verified_at, used_at FROM otp_challenges WHERE challenge_id = :id LIMIT 1', ['id' => $challengeId]);
        if (!$row) Response::error('جلسة التحقق غير موجودة.', 'OTP_NOT_FOUND', 404);
        if ((string) $row['status'] === 'sent' && strtotime((string) $row['expires_at']) < time()) {
            $this->markStatus($challengeId, 'expired', 'expired');
            $row['status'] = 'expired';
        }
        return $row;
    }

    /** @param array<string,mixed> $input @return array<string,mixed> */
    public function sendTest(array $input, array $actor): array
    {
        $channel = (string) ($input['channel'] ?? '');
        if (!in_array($channel, self::CHANNELS, true)) Response::error('قناة OTP غير صالحة.', 'VALIDATION_ERROR', 422);
        $destination = trim((string) ($input['destination'] ?? ''));
        if ($channel === 'email' && filter_var($destination, FILTER_VALIDATE_EMAIL) === false) Response::error('أدخل بريدًا إلكترونيًا صالحًا للاختبار.', 'VALIDATION_ERROR', 422);
        if ($channel !== 'email') {
            $destination = $this->normalizePhone($destination) ?? '';
            if ($destination === '') Response::error('أدخل رقمًا دوليًا صالحًا للاختبار.', 'VALIDATION_ERROR', 422);
        }
        $challenge = $this->createChallenge('test', $channel, $destination, ['user_id' => (int) ($actor['id'] ?? 0)]);
        return ['challenge_id' => $challenge['challenge_id'], 'channel' => $channel, 'destination' => $this->maskDestination($destination, $channel), 'expires_at' => $challenge['expires_at']];
    }

    /** @param array<string,mixed> $input @return array<string,mixed> */
    public function startPasswordReset(array $input): array
    {
        $identifier = trim((string) ($input['identifier'] ?? $input['email'] ?? $input['phone'] ?? ''));
        if ($identifier === '') Response::error('أدخل البريد الإلكتروني أو رقم الهاتف.', 'VALIDATION_ERROR', 422);
        $phone = $this->normalizePhone($identifier);
        $isEmail = filter_var($identifier, FILTER_VALIDATE_EMAIL) !== false;
        $statement = $this->database->pdo()->prepare("SELECT u.id, u.email, u.phone, u.status,
                    EXISTS (SELECT 1 FROM customers c WHERE c.user_id = u.id) AS has_customer,
                    EXISTS (SELECT 1 FROM user_roles ur INNER JOIN roles r ON r.id = ur.role_id WHERE ur.user_id = u.id AND r.code = 'customer') AS has_customer_role
                FROM users u
                WHERE u.email = :email OR u.username = :username OR u.phone = :phone OR u.phone = :raw_phone
                LIMIT 1");
        $statement->execute(['email' => $identifier, 'username' => $identifier, 'phone' => $phone ?? $identifier, 'raw_phone' => $identifier]);
        $user = $statement->fetch();
        if (!is_array($user)) Response::error('البريد الإلكتروني أو رقم الهاتف غير مسجل في قاعدة البيانات.', 'ACCOUNT_NOT_FOUND', 404);
        if ((int) ($user['has_customer'] ?? 0) !== 1 || (int) ($user['has_customer_role'] ?? 0) !== 1) Response::error('هذا الحساب ليس حساب عميل.', 'CUSTOMER_ACCOUNT_REQUIRED', 403);
        if ((string) ($user['status'] ?? '') !== 'active') Response::error('حساب العميل غير مفعل حاليًا. تواصل مع إدارة المنصة.', 'ACCOUNT_INACTIVE', 403);
        $email = filter_var((string) ($user['email'] ?? ''), FILTER_VALIDATE_EMAIL) ? (string) $user['email'] : null;
        $userPhone = $this->normalizePhone((string) ($user['phone'] ?? ''));
        $settings = $this->loadSettings();
        $channel = null;
        if ($isEmail) {
            if ($email === null || strcasecmp($email, $identifier) !== 0) Response::error('البريد الإلكتروني غير مرتبط بهذا الحساب.', 'ACCOUNT_IDENTIFIER_MISMATCH', 422);
            if ((int) $settings['enabled'] !== 1 || (int) $settings['email_enabled'] !== 1 || !$this->channelConfigured('email', $this->providerForChannel('email'))) Response::error('إرسال رمز البريد الإلكتروني غير مفعل حاليًا.', 'OTP_EMAIL_NOT_CONFIGURED', 503);
            $channel = 'email';
        } else {
            if ($userPhone === null) Response::error('رقم الهاتف المسجل غير صالح للتحقق.', 'PHONE_NOT_CONFIGURED', 422);
            if ((int) $settings['enabled'] !== 1) Response::error('خدمة التحقق غير مفعلة حاليًا.', 'OTP_DISABLED', 503);
            if ((int) $settings['whatsapp_enabled'] === 1 && $this->channelConfigured('whatsapp', $this->providerForChannel('whatsapp'))) $channel = 'whatsapp';
            elseif ((int) $settings['sms_enabled'] === 1 && $this->channelConfigured('sms', $this->providerForChannel('sms'))) $channel = 'sms';
            else Response::error('التحقق عبر واتساب والرسائل النصية غير مفعل حاليًا أو ما زال قيد التطوير.', 'OTP_PHONE_CHANNEL_UNAVAILABLE', 503);
        }
        $destination = $channel === 'email' ? (string) $email : (string) $userPhone;
        return $this->createChallenge('password_reset', $channel, $destination, ['user_id' => (int) $user['id'], 'email' => $email, 'phone' => $userPhone]) + ['account_found' => true];
    }

    /** @return array<string,mixed> */
    public function startProfileVerification(array $input, array $actor): array
    {
        $field = (string) ($input['field'] ?? '');
        $value = trim((string) ($input['value'] ?? ''));
        $userId = (int) ($actor['id'] ?? 0);
        if ($userId < 1 || !in_array($field, ['email', 'phone'], true)) Response::error('بيانات التحقق غير صالحة.', 'VALIDATION_ERROR', 422);
        $pdo = $this->database->pdo();
        $user = $pdo->prepare('SELECT id, email, phone, status FROM users WHERE id = :id LIMIT 1');
        $user->execute(['id' => $userId]);
        $row = $user->fetch();
        if (!is_array($row) || (string) ($row['status'] ?? '') !== 'active') Response::error('الحساب غير مفعل حاليًا.', 'ACCOUNT_INACTIVE', 403);
        if ($field === 'email') {
            $value = filter_var($value, FILTER_VALIDATE_EMAIL) ?: '';
            if ($value === '') Response::error('أدخل بريدًا إلكترونيًا صحيحًا.', 'VALIDATION_ERROR', 422);
            $duplicate = $pdo->prepare('SELECT id FROM users WHERE email = :value AND id <> :id LIMIT 1');
            $duplicate->execute(['value' => $value, 'id' => $userId]);
            if ($duplicate->fetch()) Response::error('البريد الإلكتروني مرتبط بحساب آخر.', 'DUPLICATE_EMAIL', 409);
            $settings = $this->loadSettings();
            if ((int) $settings['enabled'] !== 1 || (int) $settings['email_enabled'] !== 1 || !$this->channelConfigured('email', $this->providerForChannel('email'))) Response::error('إرسال رمز البريد الإلكتروني غير مفعل حاليًا.', 'OTP_EMAIL_NOT_CONFIGURED', 503);
            $purpose = 'email_change';
            $channel = 'email';
        } else {
            $value = $this->normalizePhone($value) ?? '';
            if ($value === '') Response::error('أدخل رقم هاتف صحيحًا.', 'VALIDATION_ERROR', 422);
            $duplicate = $pdo->prepare('SELECT id FROM users WHERE phone = :value AND id <> :id LIMIT 1');
            $duplicate->execute(['value' => $value, 'id' => $userId]);
            if ($duplicate->fetch()) Response::error('رقم الهاتف مرتبط بحساب آخر.', 'DUPLICATE_PHONE', 409);
            $settings = $this->loadSettings();
            if ((int) $settings['enabled'] !== 1) Response::error('خدمة التحقق غير مفعلة حاليًا.', 'OTP_DISABLED', 503);
            if ((int) $settings['whatsapp_enabled'] === 1 && $this->channelConfigured('whatsapp', $this->providerForChannel('whatsapp'))) $channel = 'whatsapp';
            elseif ((int) $settings['sms_enabled'] === 1 && $this->channelConfigured('sms', $this->providerForChannel('sms'))) $channel = 'sms';
            else Response::error('التحقق عبر واتساب والرسائل النصية غير مفعل حاليًا أو ما زال قيد التطوير.', 'OTP_PHONE_CHANNEL_UNAVAILABLE', 503);
            $purpose = 'phone_change';
        }
        return $this->createChallenge($purpose, $channel, $value, ['user_id' => $userId, 'email' => $field === 'email' ? $value : (string) ($row['email'] ?? ''), 'phone' => $field === 'phone' ? $value : (string) ($row['phone'] ?? '')]);
    }

    /** @param array<string,mixed> $input @return array<string,bool> */
    public function completePasswordReset(array $input): array
    {
        $challengeId = trim((string) ($input['challenge_id'] ?? ''));
        $password = (string) ($input['password'] ?? '');
        if (!preg_match('/^[a-f0-9]{64}$/', $challengeId)) Response::error('جلسة الاستعادة غير صالحة.', 'PASSWORD_RESET_INVALID', 422);
        PasswordPolicy::validate($this->database, $password);
        $pdo = $this->database->pdo();
        $updated = $pdo->prepare("UPDATE users u INNER JOIN otp_challenges o ON o.user_id = u.id SET u.password_hash = :password_hash, o.failure_reason = 'password_reset_completed' WHERE o.challenge_id = :challenge_id AND o.purpose = 'password_reset' AND o.status = 'verified' AND o.failure_reason IS NULL");
        $updated->execute(['password_hash' => password_hash($password, PASSWORD_DEFAULT), 'challenge_id' => $challengeId]);
        if ($updated->rowCount() !== 1) Response::error('رمز الاستعادة منتهي أو تم استخدامه سابقًا.', 'PASSWORD_RESET_INVALID', 422);
        return ['reset' => true];
    }

    /** @return array<string,mixed> */
    public function logs(int $limit = 50): array
    {
        $limit = max(1, min(200, $limit));
        $statement = $this->database->pdo()->query('SELECT o.id, o.challenge_id, o.user_id, o.purpose, o.channel, o.destination, o.status, o.attempts, o.send_count, o.ip_address, o.expires_at, o.verified_at, o.used_at, o.created_at, u.full_name FROM otp_challenges o LEFT JOIN users u ON u.id = o.user_id ORDER BY o.id DESC LIMIT ' . $limit);
        $items = [];
        foreach ($statement->fetchAll() as $row) {
            $row['destination'] = $this->maskDestination((string) $row['destination'], (string) $row['channel']);
            $row['challenge_id'] = substr((string) $row['challenge_id'], 0, 8) . '…';
            $row['status_label'] = ['sent' => 'تم الإرسال', 'verified' => 'تم التحقق', 'expired' => 'منتهي', 'failed' => 'فشل', 'locked' => 'تجاوز المحاولات'][(string) $row['status']] ?? (string) $row['status'];
            $row['channel_label'] = ['whatsapp' => 'واتساب', 'sms' => 'رسالة نصية', 'email' => 'البريد الإلكتروني'][(string) $row['channel']] ?? (string) $row['channel'];
            $items[] = $row;
        }
        return ['items' => $items];
    }

    public function normalizePhone(string $value, string $defaultCountry = '+967'): ?string
    {
        $digits = strtr(trim($value), ['٠' => '0', '١' => '1', '٢' => '2', '٣' => '3', '٤' => '4', '٥' => '5', '٦' => '6', '٧' => '7', '٨' => '8', '٩' => '9']);
        $digits = preg_replace('/[^0-9+]/', '', $digits) ?? '';
        if (str_starts_with($digits, '00')) $digits = '+' . substr($digits, 2);
        if (!str_starts_with($digits, '+') && preg_match('/^0?(7[0-9]{8})$/', $digits, $localMatch) === 1) $digits = $defaultCountry . $localMatch[1];
        if (preg_match('/^\+[1-9][0-9]{7,14}$/', $digits) !== 1) return null;
        return $digits;
    }

    /** @param array<string,mixed> $payload @return array<string,mixed> */
    private function createChallenge(string $purpose, string $channel, string $destination, array $payload = []): array
    {
        if (!in_array($purpose, self::PURPOSES, true)) Response::error('غرض التحقق عبر OTP غير صالح.', 'VALIDATION_ERROR', 422);
        $settings = $this->loadSettings();
        if ((int) $settings['enabled'] !== 1) Response::error('التحقق عبر OTP غير مفعّل حاليًا.', 'OTP_DISABLED', 503);
        if ((int) ($settings[$channel . '_enabled'] ?? 0) !== 1) Response::error('قناة الإرسال المختارة غير مفعلة حاليًا.', 'OTP_CHANNEL_UNAVAILABLE', 422);
        $destination = $channel === 'email' ? mb_strtolower(trim($destination)) : ($this->normalizePhone($destination) ?? '');
        if (($channel === 'email' && filter_var($destination, FILTER_VALIDATE_EMAIL) === false) || ($channel !== 'email' && $destination === '')) Response::error('بيانات الإرسال غير صالحة.', 'VALIDATION_ERROR', 422);
        $this->enforceRateLimit(hash('sha256', $destination), (string) ($_SERVER['REMOTE_ADDR'] ?? ''), $channel);
        $code = $this->generateCode((int) $settings['code_length']);
        $challengeId = bin2hex(random_bytes(32));
        $expiresAt = date('Y-m-d H:i:s', time() + ((int) $settings['ttl_minutes'] * 60));
        try {
            $this->deliver($channel, $destination, $code);
        } catch (RuntimeException $exception) {
            $this->insertChallenge($challengeId, null, $purpose, $channel, $destination, $code, $expiresAt, 'failed', $exception->getMessage());
            Response::error('تعذر إرسال رمز التحقق عبر القناة المختارة، يمكنك اختيار طريقة أخرى.', 'OTP_DELIVERY_FAILED', 502);
        }
        $userId = isset($payload['user_id']) ? (int) $payload['user_id'] : null;
        $this->insertChallenge($challengeId, $userId, $purpose, $channel, $destination, $code, $expiresAt, 'sent', null);
        $this->audit->log($userId, null, 'otp_requested', 'otp_challenge', null, null, ['purpose' => $purpose, 'channel' => $channel]);
        if ($purpose === 'registration') {
            $this->database->pdo()->prepare('INSERT INTO otp_registration_payloads (challenge_id, full_name, email, phone, password_hash, country_id, city_id) VALUES (:id, :full_name, :email, :phone, :password_hash, :country_id, :city_id)')->execute([
                'id' => $challengeId,
                'full_name' => $payload['full_name'],
                'email' => $payload['email'],
                'phone' => $payload['phone'],
                'password_hash' => $payload['password_hash'],
                'country_id' => $payload['country_id'],
                'city_id' => $payload['city_id'],
            ]);
        }
        return ['challenge_id' => $challengeId, 'channel' => $channel, 'destination' => $this->maskDestination($destination, $channel), 'expires_at' => $expiresAt, 'resend_after_seconds' => (int) $settings['resend_after_seconds'], 'available_channels' => $this->availableChannels($payload['email'] ?? ($channel === 'email' ? $destination : null), $payload['phone'] ?? ($channel !== 'email' ? $destination : null))];
    }

    private function insertChallenge(string $challengeId, ?int $userId, string $purpose, string $channel, string $destination, string $code, string $expiresAt, string $status, ?string $failure): void
    {
        $this->database->pdo()->prepare('INSERT INTO otp_challenges (challenge_id, user_id, purpose, channel, destination, destination_hash, code_hash, status, ip_address, user_agent, expires_at, failure_reason) VALUES (:challenge_id, :user_id, :purpose, :channel, :destination, :destination_hash, :code_hash, :status, :ip_address, :user_agent, :expires_at, :failure_reason)')->execute([
            'challenge_id' => $challengeId,
            'user_id' => $userId ?: null,
            'purpose' => $purpose,
            'channel' => $channel,
            'destination' => $destination,
            'destination_hash' => hash('sha256', $destination),
            'code_hash' => hash('sha256', $code),
            'status' => $status,
            'ip_address' => (string) ($_SERVER['REMOTE_ADDR'] ?? '') ?: null,
            'user_agent' => mb_substr((string) ($_SERVER['HTTP_USER_AGENT'] ?? ''), 0, 500) ?: null,
            'expires_at' => $expiresAt,
            'failure_reason' => $failure,
        ]);
    }

    private function enforceRateLimit(string $destinationHash, string $ip, string $channel): void
    {
        $settings = $this->loadSettings();
        $pdo = $this->database->pdo();
        $statement = $pdo->prepare('SELECT COALESCE(SUM(send_count), 0) FROM otp_challenges WHERE destination_hash = :destination_hash AND channel = :channel AND created_at >= DATE_SUB(NOW(), INTERVAL 1 HOUR) AND created_at <= NOW()');
        $statement->execute(['destination_hash' => $destinationHash, 'channel' => $channel]);
        if ((int) $statement->fetchColumn() >= (int) $settings['max_sends_per_hour']) Response::error('تم تجاوز الحد الأقصى لطلبات التحقق خلال الساعة.', 'OTP_RATE_LIMITED', 429);
        if ($ip !== '') {
            $statement = $pdo->prepare('SELECT COALESCE(SUM(send_count), 0) FROM otp_challenges WHERE ip_address = :ip AND channel = :channel AND created_at >= DATE_SUB(NOW(), INTERVAL 1 DAY) AND created_at <= NOW()');
            $statement->execute(['ip' => $ip, 'channel' => $channel]);
            if ((int) $statement->fetchColumn() >= (int) $settings['max_sends_per_day']) Response::error('تم تجاوز الحد الأقصى لطلبات التحقق اليوم.', 'OTP_RATE_LIMITED', 429);
        }
    }

    private function selectRequestedChannel(mixed $requested, string $email, ?string $phone): string
    {
        $requested = trim((string) $requested);
        $available = array_column($this->availableChannels($email !== '' ? $email : null, $phone), 'channel');
        if ($requested !== '' && in_array($requested, $available, true)) return $requested;
        if ($requested !== '') Response::error('قناة الإرسال المختارة غير مفعلة أو غير متاحة.', 'OTP_CHANNEL_UNAVAILABLE', 422);
        if ($available === []) Response::error('لا توجد قناة تحقق مفعلة لهذه البيانات.', 'OTP_CHANNEL_UNAVAILABLE', 422);
        return (string) $available[0];
    }

    private function deliver(string $channel, string $destination, string $code): void
    {
        // تُمرَّر الأسرار مشفّرة؛ دالتا sendEmail/sendHttpProvider تفكّان التشفير داخليًا.
        $provider = $this->providerForChannel($channel);
        $ttl = (int) $this->loadSettings()['ttl_minutes'];
        $message = "رمز التحقق لمنصة رحلة هو {$code}. صالح لمدة {$ttl} دقائق. لا تشاركه مع أي شخص.";
        if ($channel === 'email') {
            $this->sendEmail($provider, $destination, $code, $ttl);
            return;
        }
        if ($channel === 'sms') {
            $this->sendHttpProvider($provider, 'sms', $destination, $message, $code);
            return;
        }
        $this->sendHttpProvider($provider, 'whatsapp', $destination, $message, $code);
    }

    /** @param array<string,mixed> $provider */
    private function channelConfigured(string $channel, array $provider): bool
    {
        if ($channel === 'email') {
            $from = filter_var((string) ($provider['from_email'] ?? ''), FILTER_VALIDATE_EMAIL);
            $host = trim((string) ($provider['smtp_host'] ?? ''));
            $password = trim((string) ($provider['smtp_password'] ?? ''));
            return $from !== false && ($host === '' || ($password !== '' || trim((string) ($provider['smtp_username'] ?? '')) === ''));
        }
        $kind = $channel === 'sms' ? 'sms' : 'whatsapp';
        $url = trim((string) ($provider[$kind . '_api_url'] ?? ''));
        $token = trim((string) ($provider[$channel === 'sms' ? 'sms_api_key' : 'whatsapp_api_token'] ?? ''));
        if ($url === '' || $token === '' || trim((string) ($provider[$kind . '_provider'] ?? '')) === '') return false;
        if ($kind === 'whatsapp' && strtolower(trim((string) ($provider['whatsapp_provider'] ?? ''))) === 'meta') {
            return trim((string) ($provider['whatsapp_phone_number_id'] ?? '')) !== '';
        }
        return true;
    }

    /** @param array<string,mixed> $provider */
    private function sendHttpProvider(array $provider, string $kind, string $destination, string $message, string $code): void
    {
        $isMeta = $kind === 'whatsapp' && strtolower((string) ($provider['whatsapp_provider'] ?? '')) === 'meta';
        $url = trim((string) ($provider[$kind . '_api_url'] ?? ''));
        if ($url === '' && $isMeta) {
            $phoneNumberId = trim((string) ($provider['whatsapp_phone_number_id'] ?? ''));
            if ($phoneNumberId !== '') $url = 'https://graph.facebook.com/v20.0/' . rawurlencode($phoneNumberId) . '/messages';
        }
        $token = $this->decryptSecret((string) ($provider[$kind === 'sms' ? 'sms_api_key' : 'whatsapp_api_token'] ?? ''));
        if ($url === '' || $token === '') throw new RuntimeException('لم يتم إعداد مزود الإرسال.');
        $payload = $isMeta
            ? ['messaging_product' => 'whatsapp', 'to' => $destination, 'type' => 'text', 'text' => ['body' => $message]]
            : ['to' => $destination, 'phone' => $destination, 'message' => $message, 'text' => $message, 'code' => $code, 'sender_id' => $provider['sms_sender_id'] ?? null, 'phone_number_id' => $provider['whatsapp_phone_number_id'] ?? null, 'template_name' => $provider['whatsapp_template_name'] ?? null, 'language' => $provider['whatsapp_language'] ?? 'ar'];
        $authType = strtolower(trim((string) ($provider['auth_type'] ?? '')));
        $headers = ['Content-Type: application/json', 'Accept: application/json'];
        if ($authType === '' || $authType === 'bearer_api_key') {
            $headers[] = 'Authorization: Bearer ' . $token;
            $headers[] = 'X-API-Key: ' . $token;
        } elseif ($authType === 'bearer') {
            $headers[] = 'Authorization: Bearer ' . $token;
        } elseif ($authType === 'api_key') {
            $headers[] = 'X-API-Key: ' . $token;
        }
        $method = strtoupper(trim((string) ($provider['http_method'] ?? 'POST')));
        if ($method !== 'GET' && $method !== 'POST') $method = 'POST';
        $timeout = max(5, min(60, (int) ($provider['connection_timeout'] ?? 15)));
        $ch = curl_init();
        if ($method === 'GET') {
            $separator = str_contains($url, '?') ? '&' : '?';
            curl_setopt_array($ch, [CURLOPT_URL => $url . $separator . http_build_query($payload), CURLOPT_HTTPHEADER => $headers, CURLOPT_HTTPGET => true]);
        } else {
            $body = json_encode($payload, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_THROW_ON_ERROR);
            curl_setopt_array($ch, [CURLOPT_URL => $url, CURLOPT_POST => true, CURLOPT_POSTFIELDS => $body, CURLOPT_HTTPHEADER => $headers]);
        }
        curl_setopt_array($ch, [CURLOPT_RETURNTRANSFER => true, CURLOPT_CONNECTTIMEOUT => min(8, $timeout), CURLOPT_TIMEOUT => $timeout, CURLOPT_SSL_VERIFYPEER => true]);
        $response = curl_exec($ch);
        $error = curl_error($ch);
        $status = (int) curl_getinfo($ch, CURLINFO_HTTP_CODE);
        curl_close($ch);
        if ($response === false || $error !== '' || $status < 200 || $status >= 300) throw new RuntimeException('فشل مزود الإرسال (رمز ' . $status . ').');
    }

    /** @param array<string,mixed> $provider */
    private function sendEmail(array $provider, string $to, string $code, int $ttl): void
    {
        $from = filter_var((string) ($provider['from_email'] ?? ''), FILTER_VALIDATE_EMAIL);
        if (!$from) throw new RuntimeException('لم يتم إعداد بريد المرسل.');
        $fromName = trim((string) ($provider['from_name'] ?? '')) !== '' ? trim((string) $provider['from_name']) : 'منصة رحلة';
        $brand = $this->platformBrand();
        $brandName = $brand['name'] !== '' ? $brand['name'] : $fromName;
        $subject = 'رمز التحقق | ' . $brandName;
        $text = "رمز التحقق لمنصة رحلة هو {$code}. صالح لمدة {$ttl} دقائق. لا تشاركه مع أي شخص.";
        $html = $this->otpEmailHtml($brandName, $code, $ttl, $brand['logo']);
        [$contentType, $body] = $this->buildMime($text, $html, $brand['logo']);
        $encodedFrom = '=?UTF-8?B?' . base64_encode($fromName) . '?=';
        $encodedSubject = '=?UTF-8?B?' . base64_encode($subject) . '?=';

        $host = trim((string) ($provider['smtp_host'] ?? ''));
        if ($host === '') {
            $headers = 'From: ' . $encodedFrom . ' <' . $from . ">\r\n"
                . "MIME-Version: 1.0\r\n"
                . 'Content-Type: ' . $contentType;
            if (!@mail($to, $encodedSubject, $body, $headers)) throw new RuntimeException('تعذر إرسال البريد.');
            return;
        }

        $port = (int) ($provider['smtp_port'] ?? 587);
        $encryption = (string) ($provider['smtp_encryption'] ?? 'tls');
        $timeout = max(5, min(60, (int) ($provider['connection_timeout'] ?? 15)));
        $transport = $encryption === 'ssl' ? 'ssl://' . $host . ':' . $port : 'tcp://' . $host . ':' . $port;
        $sslContext = stream_context_create(['ssl' => ['verify_peer' => true, 'verify_peer_name' => true, 'peer_name' => $host, 'allow_self_signed' => false]]);
        $socket = @stream_socket_client($transport, $errno, $errstr, $timeout, STREAM_CLIENT_CONNECT, $sslContext);
        if (!is_resource($socket)) throw new RuntimeException('تعذر الاتصال بخادم البريد.');
        stream_set_timeout($socket, $timeout);
        $this->smtpExpect($socket, 220);
        $this->smtpCommand($socket, 'EHLO rihla.local', 250);
        if ($encryption === 'tls') {
            $this->smtpCommand($socket, 'STARTTLS', 220);
            if (!@stream_socket_enable_crypto($socket, true, STREAM_CRYPTO_METHOD_TLS_CLIENT)) {
                fclose($socket);
                throw new RuntimeException('تعذر تفعيل تشفير البريد.');
            }
            $this->smtpCommand($socket, 'EHLO rihla.local', 250);
        }
        $username = trim((string) ($provider['smtp_username'] ?? ''));
        $password = $this->decryptSecret((string) ($provider['smtp_password'] ?? ''));
        if ($username !== '') {
            $this->smtpCommand($socket, 'AUTH LOGIN', 334);
            $this->smtpCommand($socket, base64_encode($username), 334);
            $this->smtpCommand($socket, base64_encode($password), 235);
        }
        $this->smtpCommand($socket, 'MAIL FROM:<' . $from . '>', 250);
        $this->smtpCommand($socket, 'RCPT TO:<' . $to . '>', 250);
        $this->smtpCommand($socket, 'DATA', 354);
        $headers = 'From: ' . $encodedFrom . ' <' . $from . ">\r\n"
            . 'To: <' . $to . ">\r\n"
            . 'Subject: ' . $encodedSubject . "\r\n"
            . "MIME-Version: 1.0\r\n"
            . 'Content-Type: ' . $contentType . "\r\n\r\n";
        fwrite($socket, $headers . $body . "\r\n.\r\n");
        $this->smtpExpect($socket, 250);
        fwrite($socket, "QUIT\r\n");
        fclose($socket);
    }

    /**
     * يبني جسم الرسالة MIME؛ عند توفّر شعار للمنصة يُضمَّن داخل multipart/related ليُعرض دون رابط خارجي.
     * @param array{data:string,mime:string,name:string}|null $logo
     * @return array{0:string,1:string} [نوع المحتوى الأعلى، جسم الرسالة]
     */
    private function buildMime(string $text, string $html, ?array $logo): array
    {
        $altBoundary = '=_alt_' . bin2hex(random_bytes(8));
        $alternative = $this->partsBody($altBoundary, ['text/plain' => $text, 'text/html' => $html]);
        if ($logo === null) {
            return ['multipart/alternative; boundary="' . $altBoundary . '"', $alternative];
        }
        $relBoundary = '=_rel_' . bin2hex(random_bytes(8));
        $body = '--' . $relBoundary . "\r\n"
            . 'Content-Type: multipart/alternative; boundary="' . $altBoundary . "\"\r\n\r\n"
            . $alternative . "\r\n"
            . '--' . $relBoundary . "\r\n"
            . 'Content-Type: ' . $logo['mime'] . '; name="' . $logo['name'] . "\"\r\n"
            . "Content-Transfer-Encoding: base64\r\n"
            . "Content-ID: <rihla-logo>\r\n"
            . 'Content-Disposition: inline; filename="' . $logo['name'] . "\"\r\n\r\n"
            . chunk_split(base64_encode($logo['data']), 76, "\r\n")
            . '--' . $relBoundary . '--';
        return ['multipart/related; boundary="' . $relBoundary . '"', $body];
    }

    /** @param array<string,string> $parts [نوع المحتوى => البيانات] بترميز base64. */
    private function partsBody(string $boundary, array $parts): string
    {
        $body = '';
        foreach ($parts as $type => $data) {
            $body .= '--' . $boundary . "\r\n"
                . 'Content-Type: ' . $type . "; charset=UTF-8\r\n"
                . "Content-Transfer-Encoding: base64\r\n\r\n"
                . chunk_split(base64_encode($data), 76, "\r\n");
        }
        return $body . '--' . $boundary . '--';
    }

    /**
     * يقرأ اسم المنصة وشعارها من إعدادات الموقع.
     * @return array{name:string,logo:?array{data:string,mime:string,name:string}}
     */
    private function platformBrand(): array
    {
        try {
            $row = $this->database->pdo()->query('SELECT site_name_ar, logo_path, icon_path FROM site_settings WHERE id = 1 LIMIT 1')->fetch();
        } catch (\Throwable) {
            return ['name' => '', 'logo' => null];
        }
        if (!is_array($row)) return ['name' => '', 'logo' => null];
        $path = trim((string) ($row['logo_path'] ?? ''));
        if ($path === '') $path = trim((string) ($row['icon_path'] ?? ''));
        return ['name' => trim((string) ($row['site_name_ar'] ?? '')), 'logo' => $this->resolveLogo($path)];
    }

    /** يحوّل مسار شعار المنصة إلى مرفق مضمّن. @return ?array{data:string,mime:string,name:string} */
    private function resolveLogo(string $path): ?array
    {
        $path = ltrim(trim($path), '/');
        if (preg_match('#^uploads/[a-z0-9_/-]+\.(?:jpg|jpeg|png|webp)$#i', $path) !== 1) return null;
        $file = dirname(__DIR__) . '/' . $path;
        if (!is_file($file)) return null;
        $size = (int) @filesize($file);
        if ($size < 1 || $size > 2 * 1024 * 1024) return null;
        $info = @getimagesize($file);
        $mime = is_array($info) ? (string) ($info['mime'] ?? '') : '';
        if (!in_array($mime, ['image/jpeg', 'image/png', 'image/webp'], true)) return null;
        $data = @file_get_contents($file);
        if ($data === false) return null;
        return ['data' => $data, 'mime' => $mime, 'name' => 'logo.' . strtolower((string) pathinfo($path, PATHINFO_EXTENSION))];
    }

    /** قالب HTML مرتّب لرسالة رمز التحقق يحمل اسم المنصة وشعارها. */
    private function otpEmailHtml(string $brandName, string $code, int $ttl, ?array $logo): string
    {
        $name = htmlspecialchars($brandName, ENT_QUOTES, 'UTF-8');
        $safeCode = htmlspecialchars($code, ENT_QUOTES, 'UTF-8');
        $safeTtl = htmlspecialchars((string) $ttl, ENT_QUOTES, 'UTF-8');
        $logoHtml = $logo !== null
            ? '<img src="cid:rihla-logo" alt="' . $name . '" width="56" height="56" style="display:block;width:56px;height:56px;border-radius:14px;background:#ffffff;object-fit:contain;margin:0 auto 10px;">'
            : '';
        return <<<HTML
<!doctype html>
<html lang="ar" dir="rtl">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>رمز التحقق</title>
</head>
<body style="margin:0;padding:0;background:#eef2f7;">
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background:#eef2f7;padding:26px 0;">
<tr>
<td align="center">
<table role="presentation" width="480" cellpadding="0" cellspacing="0" style="width:480px;max-width:92%;background:#ffffff;border:1px solid #e2e8f0;border-radius:16px;overflow:hidden;font-family:'Segoe UI',Tahoma,Arial,sans-serif;">
<tr>
<td style="background:#1e88c9;padding:22px 26px;color:#ffffff;text-align:center;">
{$logoHtml}
<div style="font-size:18px;font-weight:700;">{$name}</div>
<div style="font-size:13px;opacity:.9;margin-top:4px;">رمز التحقق الخاص بك</div>
</td>
</tr>
<tr>
<td style="padding:26px 26px 6px;color:#0f172a;">
<p style="margin:0 0 10px;font-size:15px;">مرحبًا،</p>
<p style="margin:0 0 20px;font-size:14px;line-height:1.8;color:#334155;">استخدم رمز التحقق التالي لإكمال عمليتك. هذا الرمز خاص بك ولا يجب مشاركته مع أي شخص آخر.</p>
<div style="text-align:center;margin:0 0 16px;">
<div dir="ltr" style="display:inline-block;background:#eef4ff;border:1px solid #cfe0ff;border-radius:12px;padding:14px 26px;font-size:32px;font-weight:800;letter-spacing:8px;color:#1d4ed8;font-family:'Courier New',Consolas,monospace;">{$safeCode}</div>
</div>
<p style="text-align:center;margin:0;font-size:13px;color:#64748b;">الرمز صالح لمدة <strong>{$safeTtl} دقائق</strong> فقط.</p>
</td>
</tr>
<tr>
<td style="padding:18px 26px 26px;">
<div style="border-top:1px dashed #e2e8f0;padding-top:14px;font-size:12px;line-height:1.8;color:#94a3b8;">إذا لم تطلب هذا الرمز فيمكنك تجاهل هذه الرسالة بأمان، ولا تشارك الرمز مع أي شخص.</div>
</td>
</tr>
<tr>
<td style="background:#f8fafc;padding:14px 26px;font-size:11px;color:#94a3b8;text-align:center;">رسالة آلية من {$name} — يُرجى عدم الرد على هذا البريد.</td>
</tr>
</table>
</td>
</tr>
</table>
</body>
</html>
HTML;
    }

    /** @param resource $socket */
    private function smtpCommand($socket, string $command, int $expected): void
    {
        fwrite($socket, $command . "\r\n");
        $this->smtpExpect($socket, $expected);
    }
    /** @param resource $socket */
    private function smtpExpect($socket, int $expected): void
    {
        $line = '';
        $code = 0;
        do {
            $line = fgets($socket, 1024);
            if ($line === false || $line === '') throw new RuntimeException('تعذر قراءة رد خادم البريد.');
            $code = (int) substr($line, 0, 3);
        } while (isset($line[3]) && $line[3] === '-');
        if ($code !== $expected) throw new RuntimeException('استجاب خادم البريد برفض العملية (' . $code . ').');
    }

    private function generateCode(int $length): string
    {
        $max = (10 ** $length) - 1;
        return str_pad((string) random_int(0, $max), $length, '0', STR_PAD_LEFT);
    }
    private function markStatus(string $id, string $status, string $reason): void
    {
        $this->database->pdo()->prepare('UPDATE otp_challenges SET status = :status, failure_reason = :reason WHERE challenge_id = :id AND status = \'sent\'')->execute(['status' => $status, 'reason' => $reason, 'id' => $id]);
    }
    private function boolInput(mixed $value): int
    {
        return in_array($value, [1, '1', true, 'on', 'yes'], true) ? 1 : 0;
    }
    private function nullableText(mixed $value, int $max): ?string
    {
        $value = trim((string) $value);
        return $value === '' ? null : mb_substr($value, 0, $max);
    }
    private function nullableUrl(mixed $value): ?string
    {
        $value = trim((string) $value);
        if ($value === '') return null;
        if (!filter_var($value, FILTER_VALIDATE_URL) || !preg_match('#^https?://#i', $value)) Response::error('رابط مزود الإرسال غير صالح.', 'VALIDATION_ERROR', 422);
        return mb_substr($value, 0, 500);
    }
    private function maskDestination(string $value, string $channel): string
    {
        if ($channel === 'email') {
            [$name, $domain] = array_pad(explode('@', $value, 2), 2, '');
            return mb_substr($name, 0, 2) . '•••@' . $domain;
        }
        return mb_substr($value, 0, 4) . '••••' . mb_substr($value, -2);
    }

    // ===================== إدارة مزودي OTP المتعددين =====================

    /** @return array<string,mixed> */
    public function adminProviders(): array
    {
        return ['items' => $this->providerList(), 'secret_storage_configured' => SecretVault::isConfigured()];
    }

    /** @return list<array<string,mixed>> */
    public function providerList(): array
    {
        $rows = $this->database->pdo()->query('SELECT * FROM otp_providers ORDER BY provider_type, is_default DESC, sort_order, id')->fetchAll();
        $items = [];
        foreach ($rows as $row) $items[] = $this->providerView($row);
        return $items;
    }

    /** @param array<string,mixed> $input @param array<string,mixed> $actor @return array<string,mixed> */
    public function saveProvider(array $input, array $actor): array
    {
        $pdo = $this->database->pdo();
        $id = (int) ($input['id'] ?? 0);
        $type = strtolower(trim((string) ($input['provider_type'] ?? '')));
        if (!in_array($type, self::PROVIDER_TYPES, true)) Response::error('نوع مزود OTP غير صالح.', 'VALIDATION_ERROR', 422);
        $name = Security::cleanText($input['name'] ?? '', 160);
        if ($name === '') Response::error('اسم المزود مطلوب.', 'VALIDATION_ERROR', 422);
        $existing = $id > 0 ? $this->one($pdo, 'SELECT * FROM otp_providers WHERE id = :id', ['id' => $id]) : null;
        if ($id > 0 && $existing === null) Response::error('المزود المطلوب غير موجود.', 'NOT_FOUND', 404);
        $enabled = $this->boolInput($input['is_enabled'] ?? 0);
        $isDefault = $this->boolInput($input['is_default'] ?? 0);
        $sortOrder = max(0, min(9999, (int) ($input['sort_order'] ?? 0)));
        $timeout = max(5, min(60, (int) ($input['connection_timeout'] ?? 15)));
        $httpMethod = strtoupper(trim((string) ($input['http_method'] ?? 'POST')));
        if (!in_array($httpMethod, ['GET', 'POST'], true)) $httpMethod = 'POST';
        $authType = $this->nullableText($input['auth_type'] ?? null, 40);
        $apiScheme = $this->nullableText($input['api_scheme'] ?? null, 40);
        $apiUrl = $this->optionalUrl($input['api_url'] ?? null, 'رابط API');
        $smtpHost = $this->nullableText($input['smtp_host'] ?? null, 255);
        $smtpPort = max(1, min(65535, (int) ($input['smtp_port'] ?? 587)));
        $smtpUser = $this->nullableText($input['smtp_username'] ?? null, 255);
        $encryption = strtolower(trim((string) ($input['smtp_encryption'] ?? 'tls')));
        if (!in_array($encryption, ['none', 'tls', 'ssl'], true)) $encryption = 'tls';
        $fromEmail = $this->validEmail($input['from_email'] ?? null);
        $fromName = $this->nullableText($input['from_name'] ?? null, 180);
        $smsProvider = $this->nullableText($input['sms_provider'] ?? null, 120);
        $senderId = $this->nullableText($input['sender_id'] ?? null, 120);
        $waPhoneId = $this->nullableText($input['whatsapp_phone_number_id'] ?? null, 180);
        $waAccountId = $this->nullableText($input['whatsapp_business_account_id'] ?? null, 180);
        $templateName = $this->nullableText($input['template_name'] ?? null, 180);
        $languageCode = $this->nullableText($input['language_code'] ?? null, 40);
        $countries = $this->cleanList($input['countries'] ?? []);

        // الأسرار: تُحدّث فقط عند إرسال قيمة جديدة، وإلا تُبقى القيمة المحفوظة.
        $secrets = [];
        foreach (['smtp_password', 'api_key', 'api_secret', 'access_token', 'app_secret'] as $column) {
            $value = trim((string) ($input[$column] ?? ''));
            $secrets[$column] = $value !== '' ? SecretVault::encrypt($value) : (string) ($existing[$column] ?? '');
        }

        if ($enabled) {
            $missing = match ($type) {
                'email' => $fromEmail === null,
                'sms' => $apiUrl === null || $smsProvider === null || $secrets['api_key'] === '',
                default => $secrets['access_token'] === '' || ($apiUrl === null && $waPhoneId === null),
            };
            if ($missing) Response::error('لا يمكن تفعيل المزود قبل استكمال الحقول الإلزامية وحفظ المفتاح السري.', 'VALIDATION_ERROR', 422);
        }

        $params = [
            'provider_type' => $type,
            'name' => $name,
            'is_enabled' => $enabled,
            'is_default' => $isDefault,
            'sort_order' => $sortOrder,
            'connection_timeout' => $timeout,
            'http_method' => $httpMethod,
            'auth_type' => $authType,
            'api_scheme' => $apiScheme,
            'api_url' => $apiUrl,
            'smtp_host' => $smtpHost,
            'smtp_port' => $smtpPort,
            'smtp_username' => $smtpUser,
            'smtp_password' => $secrets['smtp_password'] ?: null,
            'from_email' => $fromEmail,
            'from_name' => $fromName,
            'smtp_encryption' => $encryption,
            'sms_provider' => $smsProvider,
            'sender_id' => $senderId,
            'api_key' => $secrets['api_key'] ?: null,
            'api_secret' => $secrets['api_secret'] ?: null,
            'whatsapp_phone_number_id' => $waPhoneId,
            'whatsapp_business_account_id' => $waAccountId,
            'access_token' => $secrets['access_token'] ?: null,
            'app_secret' => $secrets['app_secret'] ?: null,
            'template_name' => $templateName,
            'language_code' => $languageCode,
            'countries_json' => json_encode($countries, JSON_UNESCAPED_UNICODE),
            'user_id' => (int) ($actor['id'] ?? 0) ?: null,
        ];
        $columns = ['provider_type', 'name', 'is_enabled', 'is_default', 'sort_order', 'connection_timeout', 'http_method', 'auth_type', 'api_scheme', 'api_url', 'smtp_host', 'smtp_port', 'smtp_username', 'smtp_password', 'from_email', 'from_name', 'smtp_encryption', 'sms_provider', 'sender_id', 'api_key', 'api_secret', 'whatsapp_phone_number_id', 'whatsapp_business_account_id', 'access_token', 'app_secret', 'template_name', 'language_code', 'countries_json', 'updated_by_user_id'];
        $this->database->transaction(function (PDO $tx) use ($columns, $params, $existing, $id, $type, $isDefault): void {
            if ($existing === null) {
                $placeholders = array_map(static fn(string $column): string => $column === 'updated_by_user_id' ? ':user_id' : ':' . $column, $columns);
                $tx->prepare('INSERT INTO otp_providers (' . implode(', ', $columns) . ') VALUES (' . implode(', ', $placeholders) . ')')->execute($params);
                $newId = (int) $tx->lastInsertId();
                if ($isDefault) $tx->prepare('UPDATE otp_providers SET is_default = 0 WHERE provider_type = :t AND id <> :id')->execute(['t' => $type, 'id' => $newId]);
            } else {
                $sets = implode(', ', array_map(static fn(string $column): string => $column . ' = ' . ($column === 'updated_by_user_id' ? ':user_id' : ':' . $column), $columns));
                $params['id'] = $id;
                $tx->prepare('UPDATE otp_providers SET ' . $sets . ' WHERE id = :id')->execute($params);
                if ($isDefault) $tx->prepare('UPDATE otp_providers SET is_default = 0 WHERE provider_type = :t AND id <> :id')->execute(['t' => $type, 'id' => $id]);
            }
        });
        return $this->adminProviders();
    }

    /** @return array<string,mixed> */
    public function deleteProvider(int $id): array
    {
        $pdo = $this->database->pdo();
        $row = $this->one($pdo, 'SELECT * FROM otp_providers WHERE id = :id', ['id' => $id]);
        if ($row === null) Response::error('المزود المطلوب غير موجود.', 'NOT_FOUND', 404);
        $this->database->transaction(function (PDO $tx) use ($row, $id): void {
            $tx->prepare('DELETE FROM otp_providers WHERE id = :id')->execute(['id' => $id]);
            if ((int) $row['is_default'] === 1) {
                $next = $tx->prepare('SELECT id FROM otp_providers WHERE provider_type = :t AND is_enabled = 1 ORDER BY sort_order, id LIMIT 1');
                $next->execute(['t' => (string) $row['provider_type']]);
                $promoted = $next->fetchColumn();
                if ($promoted !== false && $promoted !== null) $tx->prepare('UPDATE otp_providers SET is_default = 1 WHERE id = :id')->execute(['id' => (int) $promoted]);
            }
        });
        return $this->adminProviders();
    }

    /** @param array<string,mixed> $actor @return array<string,mixed> */
    public function setProviderStatus(int $id, bool $enabled, array $actor): array
    {
        $pdo = $this->database->pdo();
        $row = $this->one($pdo, 'SELECT * FROM otp_providers WHERE id = :id', ['id' => $id]);
        if ($row === null) Response::error('المزود المطلوب غير موجود.', 'NOT_FOUND', 404);
        $this->database->transaction(function (PDO $tx) use ($id, $enabled, $actor, $row): void {
            $tx->prepare('UPDATE otp_providers SET is_enabled = :e, is_default = :d, updated_by_user_id = :u WHERE id = :id')->execute([
                'e' => $enabled ? 1 : 0,
                'd' => !$enabled && (int) $row['is_default'] === 1 ? 0 : (int) $row['is_default'],
                'u' => (int) ($actor['id'] ?? 0) ?: null,
                'id' => $id,
            ]);
        });
        return $this->adminProviders();
    }

    /** @param array<string,mixed> $actor @return array<string,mixed> */
    public function setProviderDefault(int $id, array $actor): array
    {
        $pdo = $this->database->pdo();
        $row = $this->one($pdo, 'SELECT * FROM otp_providers WHERE id = :id', ['id' => $id]);
        if ($row === null) Response::error('المزود المطلوب غير موجود.', 'NOT_FOUND', 404);
        $this->database->transaction(function (PDO $tx) use ($id, $actor, $row): void {
            $tx->prepare('UPDATE otp_providers SET is_default = 0 WHERE provider_type = :t')->execute(['t' => (string) $row['provider_type']]);
            $tx->prepare('UPDATE otp_providers SET is_default = 1, is_enabled = 1, updated_by_user_id = :u WHERE id = :id')->execute(['u' => (int) ($actor['id'] ?? 0) ?: null, 'id' => $id]);
        });
        return $this->adminProviders();
    }

    /** @return array<string,mixed> */
    public function testProvider(int $id): array
    {
        $row = $this->one($this->database->pdo(), 'SELECT * FROM otp_providers WHERE id = :id', ['id' => $id]);
        if ($row === null) Response::error('المزود المطلوب غير موجود.', 'NOT_FOUND', 404);
        $type = (string) $row['provider_type'];
        if ($type === 'email') return $this->testSmtp($row);
        $isMeta = $type === 'whatsapp' && strtolower((string) ($row['api_scheme'] ?? '')) === 'meta';
        $url = trim((string) ($row['api_url'] ?? ''));
        if ($url === '' && $isMeta) {
            $phoneNumberId = trim((string) ($row['whatsapp_phone_number_id'] ?? ''));
            if ($phoneNumberId !== '') $url = 'https://graph.facebook.com/v20.0/' . rawurlencode($phoneNumberId) . '/messages';
        }
        if ($url === '' || !filter_var($url, FILTER_VALIDATE_URL)) return ['ok' => false, 'message' => 'رابط API غير مُعد أو غير صالح.'];
        $token = $this->decryptSecret((string) ($type === 'sms' ? ($row['api_key'] ?? '') : ($row['access_token'] ?? '')));
        if ($token === '') return ['ok' => false, 'message' => 'لم يتم حفظ مفتاح الوصول لهذا المزود.'];
        $timeout = max(5, min(60, (int) ($row['connection_timeout'] ?? 15)));
        $handle = curl_init($url);
        curl_setopt_array($handle, [CURLOPT_RETURNTRANSFER => true, CURLOPT_NOBODY => true, CURLOPT_TIMEOUT => $timeout, CURLOPT_CONNECTTIMEOUT => min(8, $timeout), CURLOPT_SSL_VERIFYPEER => true, CURLOPT_SSL_VERIFYHOST => 2, CURLOPT_HTTPHEADER => ['Authorization: Bearer ' . $token, 'Accept: application/json']]);
        curl_exec($handle);
        $error = curl_error($handle);
        $status = (int) curl_getinfo($handle, CURLINFO_RESPONSE_CODE);
        curl_close($handle);
        if ($error !== '') return ['ok' => false, 'message' => 'تعذر الوصول إلى المزود: ' . $error];
        return ['ok' => $status > 0 && $status < 500, 'http_status' => $status, 'message' => $status > 0 && $status < 500 ? 'تم الوصول إلى عنوان المزود (رمز ' . $status . ').' : 'أعاد المزود استجابة غير متوقعة (رمز ' . $status . ').'];
    }

    /** @param array<string,mixed> $row @return array<string,mixed> */
    private function testSmtp(array $row): array
    {
        $host = trim((string) ($row['smtp_host'] ?? ''));
        if ($host === '') return ['ok' => true, 'message' => 'لا يوجد خادم SMTP مُعد؛ سيُستخدم mail() الخاص بالخادم عند الإرسال.'];
        $port = (int) ($row['smtp_port'] ?? 587);
        $encryption = (string) ($row['smtp_encryption'] ?? 'tls');
        $timeout = max(5, min(60, (int) ($row['connection_timeout'] ?? 15)));
        $transport = $encryption === 'ssl' ? 'ssl://' . $host . ':' . $port : 'tcp://' . $host . ':' . $port;
        $sslContext = stream_context_create(['ssl' => ['verify_peer' => true, 'verify_peer_name' => true, 'peer_name' => $host, 'allow_self_signed' => false]]);
        $socket = @stream_socket_client($transport, $errno, $errstr, $timeout, STREAM_CLIENT_CONNECT, $sslContext);
        if (!is_resource($socket)) return ['ok' => false, 'message' => 'تعذر الاتصال بخادم البريد: ' . ($errstr !== '' ? $errstr : 'انتهت المهلة')];
        try {
            stream_set_timeout($socket, $timeout);
            $this->smtpExpect($socket, 220);
            $this->smtpCommand($socket, 'EHLO rihla.local', 250);
            if ($encryption === 'tls') {
                $this->smtpCommand($socket, 'STARTTLS', 220);
                if (!@stream_socket_enable_crypto($socket, true, STREAM_CRYPTO_METHOD_TLS_CLIENT)) throw new RuntimeException('تعذر تفعيل تشفير STARTTLS.');
                $this->smtpCommand($socket, 'EHLO rihla.local', 250);
            }
            $username = trim((string) ($row['smtp_username'] ?? ''));
            if ($username !== '') {
                $password = $this->decryptSecret((string) ($row['smtp_password'] ?? ''));
                if ($password === '') throw new RuntimeException('كلمة مرور SMTP غير محفوظة.');
                $this->smtpCommand($socket, 'AUTH LOGIN', 334);
                $this->smtpCommand($socket, base64_encode($username), 334);
                $this->smtpCommand($socket, base64_encode($password), 235);
            }
            fwrite($socket, "QUIT\r\n");
            fclose($socket);
            return ['ok' => true, 'message' => 'تم الاتصال بخادم البريد والمصادقة بنجاح.'];
        } catch (\Throwable $exception) {
            @fclose($socket);
            return ['ok' => false, 'message' => 'فشل اختبار SMTP: ' . $exception->getMessage()];
        }
    }

    /** @param array<string,mixed> $row */
    private function providerView(array $row): array
    {
        $type = (string) $row['provider_type'];
        $view = [
            'id' => (int) $row['id'],
            'provider_type' => $type,
            'name' => (string) ($row['name'] ?? ''),
            'is_enabled' => (int) $row['is_enabled'],
            'is_default' => (int) $row['is_default'],
            'sort_order' => (int) $row['sort_order'],
            'connection_timeout' => (int) ($row['connection_timeout'] ?? 15),
            'http_method' => (string) ($row['http_method'] ?? 'POST'),
            'auth_type' => (string) ($row['auth_type'] ?? ''),
            'api_scheme' => (string) ($row['api_scheme'] ?? ''),
            'api_url' => (string) ($row['api_url'] ?? ''),
            'smtp_host' => (string) ($row['smtp_host'] ?? ''),
            'smtp_port' => (int) ($row['smtp_port'] ?? 587),
            'smtp_username' => (string) ($row['smtp_username'] ?? ''),
            'smtp_encryption' => (string) ($row['smtp_encryption'] ?? 'tls'),
            'from_email' => (string) ($row['from_email'] ?? ''),
            'from_name' => (string) ($row['from_name'] ?? ''),
            'sms_provider' => (string) ($row['sms_provider'] ?? ''),
            'sender_id' => (string) ($row['sender_id'] ?? ''),
            'whatsapp_phone_number_id' => (string) ($row['whatsapp_phone_number_id'] ?? ''),
            'whatsapp_business_account_id' => (string) ($row['whatsapp_business_account_id'] ?? ''),
            'template_name' => (string) ($row['template_name'] ?? ''),
            'language_code' => (string) ($row['language_code'] ?? ''),
            'countries' => $this->jsonList($row['countries_json'] ?? null),
            'configured' => $this->providerReady($row) ? 1 : 0,
            'updated_at' => (string) ($row['updated_at'] ?? ''),
        ];
        foreach (self::PROVIDER_SECRETS[$type] ?? [] as $secret) {
            $view['has_' . $secret] = trim((string) ($row[$secret] ?? '')) !== '';
            $view[$secret . '_masked'] = SecretVault::mask($this->decryptSecret((string) ($row[$secret] ?? '')));
        }
        return $view;
    }

    /** @param array<string,mixed> $row */
    private function providerReady(array $row): bool
    {
        $type = (string) $row['provider_type'];
        if ($type === 'email') {
            $from = filter_var((string) ($row['from_email'] ?? ''), FILTER_VALIDATE_EMAIL);
            $host = trim((string) ($row['smtp_host'] ?? ''));
            $password = trim((string) ($row['smtp_password'] ?? ''));
            return $from !== false && ($host === '' || $password !== '' || trim((string) ($row['smtp_username'] ?? '')) === '');
        }
        if ($type === 'sms') {
            return trim((string) ($row['api_url'] ?? '')) !== '' && trim((string) ($row['api_key'] ?? '')) !== '' && trim((string) ($row['sms_provider'] ?? '')) !== '';
        }
        return trim((string) ($row['access_token'] ?? '')) !== '' && (trim((string) ($row['api_url'] ?? '')) !== '' || trim((string) ($row['whatsapp_phone_number_id'] ?? '')) !== '');
    }

    /** @param array<string,mixed> $row @return array<string,mixed> */
    private function normalizeProvider(array $row): array
    {
        $base = [
            'connection_timeout' => (int) ($row['connection_timeout'] ?? 15),
            'http_method' => (string) ($row['http_method'] ?? 'POST'),
            'auth_type' => (string) ($row['auth_type'] ?? ''),
        ];
        $type = (string) $row['provider_type'];
        if ($type === 'email') {
            return $base + [
                'smtp_host' => (string) ($row['smtp_host'] ?? ''),
                'smtp_port' => (int) ($row['smtp_port'] ?? 587),
                'smtp_username' => (string) ($row['smtp_username'] ?? ''),
                'smtp_password' => (string) ($row['smtp_password'] ?? ''),
                'smtp_encryption' => (string) ($row['smtp_encryption'] ?? 'tls'),
                'from_email' => (string) ($row['from_email'] ?? ''),
                'from_name' => (string) ($row['from_name'] ?? ''),
            ];
        }
        if ($type === 'sms') {
            return $base + [
                'sms_provider' => (string) ($row['sms_provider'] ?? ''),
                'sms_api_url' => (string) ($row['api_url'] ?? ''),
                'sms_api_key' => (string) ($row['api_key'] ?? ''),
                'sms_api_secret' => (string) ($row['api_secret'] ?? ''),
                'sms_sender_id' => (string) ($row['sender_id'] ?? ''),
            ];
        }
        return $base + [
            'whatsapp_provider' => strtolower((string) ($row['api_scheme'] ?? '')) === 'meta' ? 'meta' : 'custom',
            'whatsapp_api_url' => (string) ($row['api_url'] ?? ''),
            'whatsapp_api_token' => (string) ($row['access_token'] ?? ''),
            'whatsapp_app_secret' => (string) ($row['app_secret'] ?? ''),
            'whatsapp_phone_number_id' => (string) ($row['whatsapp_phone_number_id'] ?? ''),
            'whatsapp_business_account_id' => (string) ($row['whatsapp_business_account_id'] ?? ''),
            'whatsapp_template_name' => (string) ($row['template_name'] ?? ''),
            'whatsapp_language' => (string) ($row['language_code'] ?? 'ar'),
        ];
    }

    /** @return array<string,mixed>|null */
    private function activeProvider(string $channel): ?array
    {
        if (!in_array($channel, self::PROVIDER_TYPES, true)) return null;
        $statement = $this->database->pdo()->prepare('SELECT * FROM otp_providers WHERE provider_type = :t ORDER BY is_default DESC, sort_order, id');
        $statement->execute(['t' => $channel]);
        foreach ($statement->fetchAll() as $row) {
            if ((int) $row['is_enabled'] === 1) return $this->normalizeProvider($row);
        }
        return null;
    }

    /** @return array<string,mixed> */
    private function providerForChannel(string $channel, bool $decrypt = false): array
    {
        $active = $this->activeProvider($channel);
        if ($active !== null) {
            if ($decrypt) {
                foreach (['smtp_password', 'sms_api_key', 'sms_api_secret', 'whatsapp_api_token', 'whatsapp_app_secret'] as $key) {
                    if (isset($active[$key])) $active[$key] = $this->decryptSecret((string) $active[$key]);
                }
            }
            return $active;
        }
        return $this->loadProviderSettings($decrypt);
    }

    /** @return list<string> */
    private function jsonList(mixed $value): array
    {
        $decoded = json_decode((string) $value, true);
        return is_array($decoded) ? $this->cleanList($decoded) : [];
    }

    /** @param mixed $values @return list<string> */
    private function cleanList(mixed $values): array
    {
        if (is_string($values)) $values = preg_split('/[\s,]+/', $values) ?: [];
        if (!is_array($values)) return [];
        $clean = [];
        foreach ($values as $value) {
            $item = strtoupper(trim((string) $value));
            if ($item !== '' && preg_match('/^[A-Z0-9_-]{1,40}$/', $item) === 1 && !in_array($item, $clean, true)) $clean[] = $item;
        }
        return $clean;
    }

    private function optionalUrl(mixed $value, string $label): ?string
    {
        $url = trim((string) $value);
        if ($url === '') return null;
        if (!filter_var($url, FILTER_VALIDATE_URL) || !preg_match('#^https?://#i', $url)) Response::error($label . ' غير صالح.', 'VALIDATION_ERROR', 422);
        return mb_substr($url, 0, 500);
    }

    private function validEmail(mixed $value): ?string
    {
        $email = filter_var(trim((string) $value), FILTER_VALIDATE_EMAIL);
        return $email === false ? null : (string) $email;
    }

    private function encryptionKey(): string
    {
        global $appConfig;
        return hash('sha256', (string) ($appConfig['otp_encryption_key'] ?? (($appConfig['session_name'] ?? 'rihla') . '|' . ($appConfig['app_url'] ?? '') . '|' . ($appConfig['database']['name'] ?? ''))), true);
    }
    private function encryptSecret(string $value): string
    {
        return SecretVault::encrypt($value);
    }
    private function decryptSecret(string $value): string
    {
        if ($value === '') return '';
        if (str_starts_with($value, 'v1:')) return SecretVault::decrypt($value);
        // Backward-compatible read path for legacy CBC values; new writes use GCM.
        $raw = base64_decode($value, true);
        if ($raw === false || strlen($raw) < 17) return '';
        $plain = openssl_decrypt(substr($raw, 16), 'AES-256-CBC', $this->encryptionKey(), OPENSSL_RAW_DATA, substr($raw, 0, 16));
        return $plain === false ? '' : $plain;
    }
    /** @return array<string,mixed> */ private function loadSettings(): array
    {
        $row = $this->one($this->database->pdo(), 'SELECT * FROM otp_settings WHERE id = 1', []);
        return $row ?: ['id' => 1, 'enabled' => 0, 'code_length' => 6, 'ttl_minutes' => 5, 'resend_after_seconds' => 60, 'max_attempts' => 5, 'max_sends_per_hour' => 5, 'max_sends_per_day' => 20, 'whatsapp_enabled' => 0, 'sms_enabled' => 0, 'email_enabled' => 1];
    }
    /** @return array<string,mixed> */ private function loadProviderSettings(bool $decrypt = false): array
    {
        $row = $this->one($this->database->pdo(), 'SELECT * FROM otp_provider_settings WHERE id = 1', []) ?: ['id' => 1];
        if ($decrypt) foreach (['whatsapp_api_token', 'sms_api_key', 'smtp_password'] as $key) $row[$key] = $this->decryptSecret((string) ($row[$key] ?? ''));
        return $row;
    }
    /** @return array<string,mixed>|null */ private function one(PDO $pdo, string $sql, array $params): ?array
    {
        $statement = $pdo->prepare($sql);
        $statement->execute($params);
        $row = $statement->fetch();
        return is_array($row) ? $row : null;
    }

    private function ensureSchema(): void
    {
        $pdo = $this->database->pdo();
        $pdo->exec("CREATE TABLE IF NOT EXISTS otp_settings (id TINYINT UNSIGNED NOT NULL PRIMARY KEY, enabled TINYINT(1) NOT NULL DEFAULT 0, code_length TINYINT UNSIGNED NOT NULL DEFAULT 6, ttl_minutes SMALLINT UNSIGNED NOT NULL DEFAULT 5, resend_after_seconds SMALLINT UNSIGNED NOT NULL DEFAULT 60, max_attempts TINYINT UNSIGNED NOT NULL DEFAULT 5, max_sends_per_hour TINYINT UNSIGNED NOT NULL DEFAULT 5, max_sends_per_day SMALLINT UNSIGNED NOT NULL DEFAULT 20, lockout_minutes SMALLINT UNSIGNED NOT NULL DEFAULT 15, default_channel VARCHAR(20) NOT NULL DEFAULT '', whatsapp_enabled TINYINT(1) NOT NULL DEFAULT 0, sms_enabled TINYINT(1) NOT NULL DEFAULT 0, email_enabled TINYINT(1) NOT NULL DEFAULT 1, updated_by_user_id BIGINT UNSIGNED NULL, updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP, CONSTRAINT fk_otp_settings_user FOREIGN KEY (updated_by_user_id) REFERENCES users(id) ON DELETE SET NULL) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci");
        $pdo->exec('INSERT IGNORE INTO otp_settings (id) VALUES (1)');
        foreach (['lockout_minutes SMALLINT UNSIGNED NOT NULL DEFAULT 15', "default_channel VARCHAR(20) NOT NULL DEFAULT ''"] as $columnDefinition) {
            try {
                $pdo->exec('ALTER TABLE otp_settings ADD COLUMN ' . $columnDefinition);
            } catch (\Throwable) { /* Column already exists on updated installations. */
            }
        }
        $pdo->exec("CREATE TABLE IF NOT EXISTS otp_providers (id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY, provider_type ENUM('email','sms','whatsapp') NOT NULL, name VARCHAR(160) NOT NULL, is_enabled TINYINT(1) NOT NULL DEFAULT 0, is_default TINYINT(1) NOT NULL DEFAULT 0, sort_order SMALLINT UNSIGNED NOT NULL DEFAULT 0, connection_timeout TINYINT UNSIGNED NOT NULL DEFAULT 15, http_method VARCHAR(10) NOT NULL DEFAULT 'POST', auth_type VARCHAR(40) NULL, api_scheme VARCHAR(40) NULL, api_url VARCHAR(500) NULL, smtp_host VARCHAR(255) NULL, smtp_port SMALLINT UNSIGNED NOT NULL DEFAULT 587, smtp_username VARCHAR(255) NULL, smtp_password TEXT NULL, from_email VARCHAR(190) NULL, from_name VARCHAR(180) NULL, smtp_encryption ENUM('none','tls','ssl') NOT NULL DEFAULT 'tls', sms_provider VARCHAR(120) NULL, sender_id VARCHAR(120) NULL, api_key TEXT NULL, api_secret TEXT NULL, whatsapp_phone_number_id VARCHAR(180) NULL, whatsapp_business_account_id VARCHAR(180) NULL, access_token TEXT NULL, app_secret TEXT NULL, template_name VARCHAR(180) NULL, language_code VARCHAR(40) NULL, countries_json TEXT NULL, updated_by_user_id BIGINT UNSIGNED NULL, created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP, updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP, KEY idx_otp_providers_type (provider_type, is_default, sort_order), CONSTRAINT fk_otp_providers_user FOREIGN KEY (updated_by_user_id) REFERENCES users(id) ON DELETE SET NULL) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci");
        $pdo->exec("CREATE TABLE IF NOT EXISTS otp_provider_settings (id TINYINT UNSIGNED NOT NULL PRIMARY KEY, whatsapp_provider VARCHAR(80) NULL, whatsapp_api_url VARCHAR(500) NULL, whatsapp_api_token TEXT NULL, whatsapp_phone_number_id VARCHAR(180) NULL, whatsapp_template_name VARCHAR(180) NULL, whatsapp_language VARCHAR(40) NOT NULL DEFAULT 'ar', sms_provider VARCHAR(80) NULL, sms_api_url VARCHAR(500) NULL, sms_api_key TEXT NULL, sms_sender_id VARCHAR(120) NULL, smtp_host VARCHAR(255) NULL, smtp_port SMALLINT UNSIGNED NOT NULL DEFAULT 587, smtp_username VARCHAR(255) NULL, smtp_password TEXT NULL, smtp_encryption ENUM('none','tls','ssl') NOT NULL DEFAULT 'tls', from_email VARCHAR(190) NULL, from_name VARCHAR(180) NULL, updated_by_user_id BIGINT UNSIGNED NULL, updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP, CONSTRAINT fk_otp_provider_settings_user FOREIGN KEY (updated_by_user_id) REFERENCES users(id) ON DELETE SET NULL) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci");
        $pdo->exec('INSERT IGNORE INTO otp_provider_settings (id) VALUES (1)');
        try {
            $pdo->exec("ALTER TABLE otp_challenges MODIFY purpose ENUM('registration','login','phone_change','email_change','password_reset','test') NOT NULL");
        } catch (\Throwable) { /* Existing installations may already have the new enum. */
        }
        $pdo->exec("CREATE TABLE IF NOT EXISTS otp_challenges (id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY, challenge_id CHAR(64) NOT NULL, user_id BIGINT UNSIGNED NULL, purpose ENUM('registration','login','phone_change','email_change','test') NOT NULL, channel ENUM('whatsapp','sms','email') NOT NULL, destination VARCHAR(190) NOT NULL, destination_hash CHAR(64) NOT NULL, code_hash CHAR(64) NOT NULL, status ENUM('sent','verified','expired','failed','locked') NOT NULL DEFAULT 'sent', attempts TINYINT UNSIGNED NOT NULL DEFAULT 0, send_count SMALLINT UNSIGNED NOT NULL DEFAULT 1, ip_address VARCHAR(45) NULL, user_agent VARCHAR(500) NULL, last_sent_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP, expires_at DATETIME NOT NULL, used_at DATETIME NULL, verified_at DATETIME NULL, failure_reason VARCHAR(190) NULL, created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP, UNIQUE KEY uq_otp_challenge_id (challenge_id), KEY idx_otp_destination_created (destination_hash, created_at), KEY idx_otp_ip_created (ip_address, created_at), KEY idx_otp_status_expires (status, expires_at), KEY idx_otp_user_created (user_id, created_at), CONSTRAINT fk_otp_challenges_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci");
        $pdo->exec("CREATE TABLE IF NOT EXISTS otp_registration_payloads (challenge_id CHAR(64) NOT NULL PRIMARY KEY, full_name VARCHAR(180) NOT NULL, email VARCHAR(190) NOT NULL, phone VARCHAR(32) NOT NULL, password_hash VARCHAR(255) NOT NULL, country_id BIGINT UNSIGNED NOT NULL, city_id BIGINT UNSIGNED NULL, created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP, CONSTRAINT fk_otp_registration_challenge FOREIGN KEY (challenge_id) REFERENCES otp_challenges(challenge_id) ON DELETE CASCADE, CONSTRAINT fk_otp_registration_country FOREIGN KEY (country_id) REFERENCES countries(id), CONSTRAINT fk_otp_registration_city FOREIGN KEY (city_id) REFERENCES cities(id) ON DELETE SET NULL) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci");
    }
}
