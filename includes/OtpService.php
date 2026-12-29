<?php

declare(strict_types=1);

namespace App\Includes;

use App\Classes\Database;
use PDO;
use RuntimeException;

final class OtpService
{
    private AuditLogger $audit;
    private PhoneService $phones;
    private const CHANNELS = ['whatsapp', 'sms', 'email'];
    private const PROVIDER_TYPES = ['email', 'sms', 'whatsapp'];
    private const PURPOSES = ['registration', 'registration_identity', 'login', 'phone_change', 'email_change', 'password_reset', 'test'];
    /** حقول الأسرار المشفّرة لكل نوع مزود. */
    private const PROVIDER_SECRETS = [
        'email' => ['smtp_password'],
        'sms' => ['api_key', 'api_secret'],
        'whatsapp' => ['access_token', 'app_secret'],
    ];
    /** لوحة ألوان الهوية البصرية لمنصة هيّا نسافر (مصدر موحّد تُبنى منه كل القوالب). */
    private const BRAND_COLORS = [
        'primary' => '#0B2D5D',
        'primary_light' => '#007BFF',
        'accent' => '#16B8A6',
        'dark' => '#081F42',
    ];
    /** الوسوم المدعومة داخل قوالب الرسائل. */
    private const TEMPLATE_TAGS = ['{OTP_CODE}', '{EXPIRY_MINUTES}', '{BRAND}', '{TAGLINE}', '{SENDER}', '{YEAR}', '{HEADING}', '{INTRO}', '{FOOTER}'];
    /** رمز المخطط (api_scheme) لمزوّد Ertiqa Soft. */
    private const ERTIQA_SCHEME = 'ertiqasoft';
    /** حالات مصادقة Ertiqa Soft المخزّنة. */
    private const ERTIQA_AUTH_STATES = ['', 'unauthenticated', 'pending_password', 'pending_verification', 'authenticated'];

    public function __construct(private Database $database)
    {
        $this->audit = new AuditLogger($database);
        $this->phones = new PhoneService();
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
        $current = $this->loadSettings();
        $enabled = $this->boolInput($input['enabled'] ?? $current['enabled'] ?? 0);
        $codeLength = max(4, min(8, (int) ($input['code_length'] ?? $current['code_length'] ?? 6)));
        $ttl = max(1, min(60, (int) ($input['ttl_minutes'] ?? $current['ttl_minutes'] ?? 5)));
        $resend = max(15, min(3600, (int) ($input['resend_after_seconds'] ?? $current['resend_after_seconds'] ?? 60)));
        $maxAttempts = max(1, min(10, (int) ($input['max_attempts'] ?? $current['max_attempts'] ?? 5)));
        $hour = max(1, min(50, (int) ($input['max_sends_per_hour'] ?? $current['max_sends_per_hour'] ?? 5)));
        $day = max($hour, min(200, (int) ($input['max_sends_per_day'] ?? $current['max_sends_per_day'] ?? 20)));
        $lockout = max(1, min(1440, (int) ($input['lockout_minutes'] ?? $current['lockout_minutes'] ?? 15)));
        $defaultChannel = strtolower(trim((string) ($input['default_channel'] ?? $current['default_channel'] ?? '')));
        $defaultChannel = in_array($defaultChannel, self::CHANNELS, true) ? $defaultChannel : null;
        $channels = [
            'whatsapp_enabled' => $this->boolInput($input['whatsapp_enabled'] ?? $current['whatsapp_enabled'] ?? 0),
            'sms_enabled' => $this->boolInput($input['sms_enabled'] ?? $current['sms_enabled'] ?? 0),
            'email_enabled' => $this->boolInput($input['email_enabled'] ?? $current['email_enabled'] ?? 0),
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
        $this->persistTemplateSettings($input, $actor);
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

    /**
     * يحفظ حقول قوالب البريد وواتساب. تُحدَّث فقط الحقول المُمرَّرة، وتُحفظ القيم الحالية لغير المُمرَّرة.
     * @param array<string,mixed> $input @param array<string,mixed> $actor
     */
    private function persistTemplateSettings(array $input, array $actor): void
    {
        $current = $this->loadSettings();
        $defaults = $this->templateDefaults();
        $style = strtolower(trim((string) ($input['email_template_style'] ?? $current['email_template_style'] ?? 'brand')));
        if (!in_array($style, ['brand', 'minimal', 'classic'], true)) $style = 'brand';
        $body = (string) ($input['whatsapp_template_body'] ?? $current['whatsapp_template_body'] ?? '');
        $body = str_replace("\r\n", "\n", trim($body));
        if (mb_strlen($body) > 1200) $body = mb_substr($body, 0, 1200);
        $fields = [
            'sender_name' => (string) ($this->nullableText($input['sender_name'] ?? $current['sender_name'] ?? '', 180) ?? ''),
            'brand_color' => $this->normalizeBrandColor($input['brand_color'] ?? $current['brand_color'] ?? ''),
            'email_template_enabled' => $this->boolInput($input['email_template_enabled'] ?? $current['email_template_enabled'] ?? 1),
            'email_template_style' => $style,
            'email_template_subject' => $this->templateFieldText($input['email_template_subject'] ?? $current['email_template_subject'] ?? $defaults['email_template_subject'], 200),
            'email_template_heading' => $this->templateFieldText($input['email_template_heading'] ?? $current['email_template_heading'] ?? '', 200),
            'email_template_intro' => $this->templateFieldText($input['email_template_intro'] ?? $current['email_template_intro'] ?? '', 600),
            'email_template_footer' => $this->templateFieldText($input['email_template_footer'] ?? $current['email_template_footer'] ?? '', 600),
            'whatsapp_template_enabled' => $this->boolInput($input['whatsapp_template_enabled'] ?? $current['whatsapp_template_enabled'] ?? 1),
            'whatsapp_template_body' => $body,
        ];
        $sets = [];
        $params = ['updated_by' => (int) ($actor['id'] ?? 0) ?: null];
        foreach ($fields as $column => $value) {
            $sets[] = "{$column} = :{$column}";
            $params[$column] = $value;
        }
        $sets[] = 'updated_by_user_id = :updated_by';
        $this->database->pdo()->prepare('UPDATE otp_settings SET ' . implode(', ', $sets) . ' WHERE id = 1')->execute($params);
    }

    /** ينظّف نص حقل قالب مع الحفاظ على الأسطر الجديدة. */
    private function templateFieldText(mixed $value, int $max): string
    {
        $value = str_replace("\r\n", "\n", trim((string) $value));
        if (mb_strlen($value) > $max) $value = mb_substr($value, 0, $max);
        return $value;
    }

    /** يقبل لونًا سداسيًا صالحًا فقط أو يعيد الفراغ. */
    private function normalizeBrandColor(mixed $value): string
    {
        $value = strtolower(trim((string) $value));
        return preg_match('/^#[0-9a-f]{6}$/', $value) === 1 ? $value : '';
    }

    /**
     * يولّد معاينة حيّة للقوالب دون حفظ أو إرسال، مع دعم تجاوزات غير محفوظة من الواجهة.
     * @param array<string,mixed> $overrides @return array<string,mixed>
     */
    public function previewTemplate(array $overrides): array
    {
        $allowed = ['sender_name', 'brand_color', 'email_template_enabled', 'email_template_style', 'email_template_subject', 'email_template_heading', 'email_template_intro', 'email_template_footer', 'whatsapp_template_enabled', 'whatsapp_template_body'];
        $clean = [];
        foreach ($allowed as $key) {
            if (!array_key_exists($key, $overrides)) continue;
            $clean[$key] = is_scalar($overrides[$key]) ? (string) $overrides[$key] : '';
        }
        if (array_key_exists('email_template_enabled', $clean)) $clean['email_template_enabled'] = $this->boolInput($clean['email_template_enabled']);
        if (array_key_exists('whatsapp_template_enabled', $clean)) $clean['whatsapp_template_enabled'] = $this->boolInput($clean['whatsapp_template_enabled']);
        if (array_key_exists('brand_color', $clean)) $clean['brand_color'] = $this->normalizeBrandColor($clean['brand_color']);
        $settings = $this->loadSettings();
        $ttl = (int) ($settings['ttl_minutes'] ?? 5);
        $code = $this->generateCode((int) ($settings['code_length'] ?? 6));
        $templates = $this->buildTemplates($code, $ttl, $clean);
        return [
            'subject' => (string) $templates['subject'],
            'html' => (string) $templates['html'],
            'text' => (string) $templates['text'],
            'whatsapp' => $this->buildChannelMessage('whatsapp', $code, $ttl, array_merge($settings, $clean)),
            'sms' => $this->buildChannelMessage('sms', $code, $ttl, $settings),
            'sample_code' => $code,
            'ttl_minutes' => $ttl,
            'brand' => [
                'name' => (string) $templates['brand']['name'],
                'tagline' => (string) $templates['brand']['tagline'],
                'sender' => (string) $templates['brand']['sender'],
                'direction' => (string) $templates['brand']['direction'],
                'has_logo' => $templates['brand']['logo'] !== null ? 1 : 0,
                'logo_path' => (string) $templates['brand']['logo_path'],
                'colors' => $templates['brand']['colors'],
            ],
            'tags' => self::TEMPLATE_TAGS,
        ];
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
        $sql = 'SELECT id FROM users WHERE email = :email OR email = :email2 OR phone = :phone OR phone = :phone2';
        $params = ['email' => $email, 'email2' => mb_strtolower($email), 'phone' => $phone, 'phone2' => (string) ($input['phone'] ?? '')];
        if ($this->phoneE164Supported()) {
            $sql .= ' OR phone_e164 = :e164';
            $params['e164'] = $phone;
        }
        $existing = $pdo->prepare($sql . ' LIMIT 1');
        $existing->execute($params);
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

    /**
     * بدء التحقق من معرّف التسجيل (البريد الإلكتروني أو رقم الهاتف) قبل جمع بقية البيانات.
     * يُنشئ تحدّيًا بغرض registration_identity ويحفظ المعرّف في وجهة التحدّي فقط،
     * ثم يُثبَّت التحقق في الجلسة ويُستكمل التسجيل لاحقًا عبر registerCustomer.
     *
     * @param array<string,mixed> $input
     * @return array<string,mixed>
     */
    public function startRegistrationIdentity(array $input): array
    {
        $rawMethod = strtolower(trim((string) ($input['method'] ?? $input['channel'] ?? '')));
        $email = filter_var(trim((string) ($input['email'] ?? '')), FILTER_VALIDATE_EMAIL);
        $phone = $this->normalizePhone((string) ($input['phone'] ?? ''));
        $isEmailMethod = $rawMethod === 'email' || ($rawMethod === '' && $email !== false);
        $resolvedMethod = $isEmailMethod ? 'email' : 'phone';

        $loginSettings = new LoginSettingsService($this->database);
        if (!$loginSettings->isRegistrationMethodEnabled($resolvedMethod)) {
            $label = $resolvedMethod === 'email' ? 'البريد الإلكتروني' : 'رقم الهاتف';
            Response::error("التسجيل باستخدام {$label} متوقف حاليًا من إعدادات المنصة.", 'METHOD_REGISTRATION_DISABLED', 403);
        }

        $pdo = $this->database->pdo();
        if ($isEmailMethod) {
            if ($email === false) Response::error('أدخل بريدًا إلكترونيًا صالحًا.', 'VALIDATION_ERROR', 422);
            $existing = $pdo->prepare('SELECT id FROM users WHERE LOWER(email) = :email LIMIT 1');
            $existing->execute(['email' => mb_strtolower((string) $email)]);
            if ($existing->fetch()) Response::error('البريد الإلكتروني مسجل مسبقًا. سجّل الدخول أو استخدم بريدًا آخر.', 'DUPLICATE_EMAIL', 409);
            if ((int) ($this->loadSettings()['enabled'] ?? 0) !== 1 || !$loginSettings->isRegistrationOtpEnabled('email')) {
                // حفظ جلسة تحقّق محدودة لتمكين الخطوة النهائية مع الالتزام بعدم تكرار البريد.
                $_SESSION['registration_verified'] = [
                    'channel' => 'email',
                    'destination' => mb_strtolower((string) $email),
                    'otp_skipped' => 1,
                    'verified_at' => time(),
                ];
                Response::error('التحقق برمز OTP للبريد غير مفعّل حاليًا.', 'OTP_DISABLED', 422);
            }
            $channel = $this->selectRequestedChannel($input['channel'] ?? 'email', (string) $email, null);
            $destination = (string) $email;
        } else {
            if ($phone === null) Response::error('أدخل رقم هاتف صالحًا.', 'VALIDATION_ERROR', 422);
            $sql = 'SELECT id FROM users WHERE phone = :phone';
            $params = ['phone' => $phone];
            $rawPhoneInput = trim((string) ($input['phone'] ?? ''));
            if ($rawPhoneInput !== '') {
                $sql .= ' OR phone = :raw';
                $params['raw'] = $rawPhoneInput;
            }
            if ($this->phoneE164Supported()) {
                $sql .= ' OR phone_e164 = :e164';
                $params['e164'] = $phone;
            }
            $existing = $pdo->prepare($sql . ' LIMIT 1');
            $existing->execute($params);
            if ($existing->fetch()) Response::error('رقم الهاتف مسجل مسبقًا. سجّل الدخول أو استخدم رقمًا آخر.', 'DUPLICATE_PHONE', 409);
            if ((int) ($this->loadSettings()['enabled'] ?? 0) !== 1 || !$loginSettings->isRegistrationOtpEnabled('phone')) {
                $_SESSION['registration_verified'] = [
                    'channel' => 'phone',
                    'destination' => $phone,
                    'otp_skipped' => 1,
                    'verified_at' => time(),
                ];
                Response::error('التحقق برمز OTP لرقم الهاتف غير مفعّل حاليًا.', 'OTP_DISABLED', 422);
            }
            $channel = $this->selectRequestedChannel($input['channel'] ?? null, '', $phone);
            $destination = $phone;
        }
        return $this->createChallenge('registration_identity', $channel, $destination, [
            'email' => $isEmailMethod ? (string) $email : null,
            'phone' => !$isEmailMethod ? $phone : null,
        ]);
    }

    /**
     * التحقق من أن الجلسة تحمل معرّف تسجيل موثّقًا (email|phone|google) مطابقًا للبيانات المُرسلة، ثم يستهلكه (Single-Use).
     * يُستخدم قبل إنشاء الحساب في تدفق «التحقق أولًا».
     *
     * @param array<string,mixed> $input
     * @return array<string,mixed>
     */
    public function consumeRegistrationVerification(array $input, bool $clearAfterRead = true): array
    {
        $verified = $_SESSION['registration_verified'] ?? null;
        if (!is_array($verified) || (int) ($verified['verified_at'] ?? 0) < time() - 1800) {
            Response::error('انتهت صلاحية جلسة التحقق. أعد التحقق من الهوية للمتابعة.', 'REGISTRATION_VERIFICATION_REQUIRED', 422);
        }
        $channel = strtolower(trim((string) ($verified['channel'] ?? '')));
        $destination = (string) ($verified['destination'] ?? '');
        $inputEmail = filter_var(trim((string) ($input['email'] ?? '')), FILTER_VALIDATE_EMAIL);
        $inputPhone = $this->normalizePhone((string) ($input['phone'] ?? ''));

        if ($channel === 'google') {
            $sub = trim((string) ($verified['provider_sub'] ?? ''));
            if ($sub === '') {
                Response::error('جلسة التحقق عبر Google غير مكتملة. أعد المحاولة.', 'REGISTRATION_VERIFICATION_REQUIRED', 422);
            }
            if ($destination !== '' && $inputEmail !== false && mb_strtolower((string) $inputEmail) !== mb_strtolower($destination)) {
                Response::error('لا يمكن تعديل البريد الإلكتروني الموثّق من Google.', 'REGISTRATION_VERIFICATION_MISMATCH', 422);
            }
        } elseif ($channel === 'email') {
            if ($inputEmail === false || mb_strtolower((string) $inputEmail) !== mb_strtolower($destination)) {
                Response::error('لا تتطابق بيانات التحقق مع البريد المُدخل. أعد التحقق من جديد.', 'REGISTRATION_VERIFICATION_MISMATCH', 422);
            }
        } else {
            if ($inputPhone === null || $inputPhone !== $destination) {
                Response::error('لا تتطابق بيانات التحقق مع رقم الهاتف المُدخل. أعد التحقق من جديد.', 'REGISTRATION_VERIFICATION_MISMATCH', 422);
            }
        }

        if ($clearAfterRead) {
            unset($_SESSION['registration_verified']);
        }
        return $verified;
    }

    /** مسح جلسة التحقق المؤقتة بعد إنشاء الحساب بنجاح (ضمان الاستخدام لمرة واحدة). */
    public function clearRegistrationVerification(): void
    {
        unset($_SESSION['registration_verified']);
    }

    /** @param array<string,mixed> $input @return array<string,mixed> */
    public function startLogin(array $input): array
    {
        $identifier = trim((string) ($input['identifier'] ?? $input['email'] ?? $input['phone'] ?? ''));
        if ($identifier === '') Response::error('أدخل البريد الإلكتروني أو رقم الهاتف.', 'VALIDATION_ERROR', 422);
        $normalizedPhone = $this->normalizePhone($identifier);
        $pdo = $this->database->pdo();
        $sql = 'SELECT id, email, phone, status FROM users WHERE email = :email OR username = :username OR phone = :phone OR phone = :raw_phone';
        $params = ['email' => $identifier, 'username' => $identifier, 'phone' => $normalizedPhone ?? $identifier, 'raw_phone' => $identifier];
        if ($normalizedPhone !== null && $this->phoneE164Supported()) {
            $sql .= ' OR phone_e164 = :e164';
            $params['e164'] = $normalizedPhone;
        }
        $statement = $pdo->prepare($sql . ' LIMIT 1');
        $statement->execute($params);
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

    /**
     * إنشاء تحدي تسجيل دخول لمستخدم تحقّقت هويته مسبقًا (مثل Google) دون إعادة كلمة المرور.
     * يهيّئ نفس مؤشرات جلسة OTP التي يستخدمها loginAfterOtp عند التحقق.
     *
     * @return array<string,mixed>
     */
    public function startLoginChallengeForUser(int $userId, ?string $channel = null): array
    {
        if ($userId < 1) Response::error('حساب المستخدم غير صالح.', 'OTP_LOGIN_INVALID', 422);
        $statement = $this->database->pdo()->prepare('SELECT id, email, phone, status FROM users WHERE id = :id LIMIT 1');
        $statement->execute(['id' => $userId]);
        $user = $statement->fetch();
        if (!is_array($user) || (string) $user['status'] !== 'active') Response::error('حسابك غير نشط حاليًا.', 'ACCOUNT_INACTIVE', 403);
        $deviceHash = (new Auth($this->database))->getCurrentDeviceHash();
        $_SESSION['otp_login_user_id'] = $userId;
        $_SESSION['otp_login_device_hash'] = $deviceHash;
        $_SESSION['otp_login_expires_at'] = time() + 600;
        $_SESSION['otp_login_reason'] = 'verified_new_device';
        $email = filter_var((string) ($user['email'] ?? ''), FILTER_VALIDATE_EMAIL) ? (string) $user['email'] : null;
        $phone = $this->normalizePhone((string) ($user['phone'] ?? ''));
        $selectedChannel = $this->selectRequestedChannel($channel, $email ?? '', $phone);
        $destination = $selectedChannel === 'email' ? ($email ?? '') : ($phone ?? '');
        return $this->createChallenge('login', $selectedChannel, $destination, ['user_id' => $userId, 'email' => $email, 'phone' => $phone]) + ['verification_reason' => 'verified_new_device'];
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
        if ($purpose === 'registration_identity') {
            // تدفق «التحقق أولًا»: لا يُنشأ الحساب هنا، بل يُثبَّت المعرّف الموثّق في الجلسة
            // ليُستكمل إنشاء الحساب عبر مسار التسجيل بعد جمع بقية البيانات.
            $destination = (string) $row['destination'];
            $_SESSION['registration_verified'] = [
                'channel' => (string) $row['channel'],
                'destination' => $destination,
                'verified_at' => time(),
            ];
            return ['identity_verified' => true, 'channel' => (string) $row['channel'], 'destination' => $this->maskDestination($destination, (string) $row['channel']), 'purpose' => $purpose];
        }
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
        $sql = "SELECT u.id, u.email, u.phone, u.status,
                    EXISTS (SELECT 1 FROM customers c WHERE c.user_id = u.id) AS has_customer,
                    EXISTS (SELECT 1 FROM user_roles ur INNER JOIN roles r ON r.id = ur.role_id WHERE ur.user_id = u.id AND r.code = 'customer') AS has_customer_role
                FROM users u
                WHERE u.email = :email OR u.username = :username OR u.phone = :phone OR u.phone = :raw_phone";
        $params = ['email' => $identifier, 'username' => $identifier, 'phone' => $phone ?? $identifier, 'raw_phone' => $identifier];
        if ($phone !== null && $this->phoneE164Supported()) {
            $sql .= ' OR u.phone_e164 = :e164';
            $params['e164'] = $phone;
        }
        $statement = $this->database->pdo()->prepare($sql . ' LIMIT 1');
        $statement->execute($params);
        $user = $statement->fetch();
        if (!is_array($user)) {
            if (!$isEmail) {
                if ($phone === null) Response::error('رقم الهاتف المدخل غير صالح. أدخل الرقم بصيغة دولية صحيحة (مثال: ‎+967777000000).', 'PHONE_INVALID', 422);
                Response::error('رقم الهاتف غير مسجل في قاعدة البيانات.', 'ACCOUNT_NOT_FOUND', 404);
            }
            Response::error('البريد الإلكتروني غير مسجل في قاعدة البيانات.', 'ACCOUNT_NOT_FOUND', 404);
        }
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
            $dupSql = 'SELECT id FROM users WHERE (phone = :value';
            $dupParams = ['value' => $value, 'id' => $userId];
            if ($this->phoneE164Supported()) {
                $dupSql .= ' OR phone_e164 = :e164';
                $dupParams['e164'] = $value;
            }
            $duplicate = $pdo->prepare($dupSql . ') AND id <> :id LIMIT 1');
            $duplicate->execute($dupParams);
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
        // تحديث JOIN يمسّ صفّين (users + otp_challenges) فيُعيد rowCount الرقم 2؛ لذا نعتبر أي قيمة ≥ 1 نجاحًا.
        if ($updated->rowCount() < 1) Response::error('رمز الاستعادة منتهي أو تم استخدامه سابقًا.', 'PASSWORD_RESET_INVALID', 422);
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

    /**
     * تطبيع رقم الهاتف إلى E.164 عبر الخدمة المركزية PhoneService.
     * أُبقي الاسم العام للتوافق مع الاستدعاءات الداخلية القائمة.
     */
    public function normalizePhone(string $value, string $defaultCountry = '+967'): ?string
    {
        return $this->phones->normalize($value, $defaultCountry);
    }

    /** هل عمود الرقم الموحّد users.phone_e164 متاح في قاعدة البيانات؟ */
    private function phoneE164Supported(): bool
    {
        return $this->database->hasColumn('users', 'phone_e164');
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
        $settings = $this->loadSettings();
        $ttl = (int) $settings['ttl_minutes'];
        if ($channel === 'email') {
            $this->sendEmail($provider, $destination, $code, $ttl);
            return;
        }
        $message = $this->buildChannelMessage($channel, $code, $ttl, $settings);
        if (strtolower(trim((string) ($provider['api_scheme'] ?? ''))) === 'ertiqasoft') {
            $this->sendViaErtiqasoft($channel, $destination, $message, $provider);
            return;
        }
        $this->sendHttpProvider($provider, $channel === 'sms' ? 'sms' : 'whatsapp', $destination, $message, $code);
    }

    /**
     * هل مزوّد Ertiqa Soft جاهز للإرسال الفعلي على القناة المطلوبة؟
     * يشترط المصادقة، ولقناة واتساب: ارتباط الجلسة (DestType يعود افتراضيًا إلى رقم الهاتف).
     * @param array<string,mixed> $provider
     */
    private function ertiqasoftProviderReady(array $provider, string $channel): bool
    {
        if (trim((string) ($provider['ertiqasoft_token'] ?? '')) === '') return false;
        if (strtolower(trim((string) ($provider['ertiqasoft_auth_state'] ?? ''))) !== 'authenticated') return false;
        if ($channel === 'whatsapp') {
            return (int) ($provider['ertiqasoft_whatsapp_linked'] ?? 0) === 1;
        }
        return true;
    }

    /**
     * إرسال رمز OTP فعليًا عبر مزوّد Ertiqa Soft.
     * يُولَّد Id فريد لكل رسالة، ويُعاد تسجيل الدخول تلقائيًا عند انتهاء صلاحية الـ Token.
     * لا يُعاد الإرسال عند غموض النتيجة؛ يُرمى استثناء ليُسجَّل الطلب كفاشل.
     * @param array<string,mixed> $provider
     */
    private function sendViaErtiqasoft(string $channel, string $destination, string $message, array $provider): void
    {
        if ($this->decryptSecret((string) ($provider['ertiqasoft_token'] ?? '')) === '') {
            throw new RuntimeException('جلسة Ertiqa Soft غير مصادقة.');
        }
        $number = (string) preg_replace('/\D+/', '', $destination);
        if ($number === '') throw new RuntimeException('رقم المستلم غير صالح للإرسال عبر Ertiqa Soft.');
        $client = $this->ertiqasoftClient($provider);
        // الإرسال عبر واتساب يكون إلى رقم هاتف دائمًا (DestType=1)؛ المجموعات (DestType=2) من واجهة الاختبار فقط.
        $destType = ErtiqaSoftClient::DEST_TYPE_PHONE;
        $result = $this->ertiqasoftSendWithToken($provider, $channel, function (string $token) use ($client, $channel, $number, $message, $destType): array {
            return $channel === 'whatsapp'
                ? $client->sendWhatsApp($token, null, [$number], $destType, $message)
                : $client->sendSms($token, null, [$number], $message);
        });
        $row = ['id' => (int) ($provider['id'] ?? 0), 'name' => (string) ($provider['name'] ?? 'Ertiqa Soft')];
        $status = !empty($result['ok']) ? 'success' : (!empty($result['duplicate']) ? 'duplicate' : 'failed');
        $this->logProviderEvent($row, $channel, $channel === 'whatsapp' ? 'send_whatsapp' : 'send_sms', $number, $status, (int) ($result['http'] ?? 0) ?: null, (string) ($result['message'] ?? ''), null);
        $this->ertiqasoftSyncProviderSignals($provider, $channel, $result, []);
        if (empty($result['ok'])) {
            throw new RuntimeException('فشل إرسال رمز التحقق عبر Ertiqa Soft: ' . (string) ($result['message'] ?? ''));
        }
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
        if (strtolower(trim((string) ($provider['api_scheme'] ?? ''))) === 'ertiqasoft') {
            return $this->ertiqasoftProviderReady($provider, $channel);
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
        $templates = $this->buildTemplates($code, $ttl);
        $brand = $templates['brand'];
        $fromName = trim((string) ($provider['from_name'] ?? ''));
        if ($fromName === '') $fromName = (string) $brand['sender'];
        $subject = (string) $templates['subject'];
        $text = (string) $templates['text'];
        $html = (string) $templates['html'];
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

    // ===================== محرّك قوالب رسائل OTP =====================

    /** @return array<string,mixed> القيم الافتراضية لقوالب الرسائل. */
    private function templateDefaults(): array
    {
        return [
            'sender_name' => '',
            'brand_color' => '',
            'email_template_enabled' => 1,
            'email_template_style' => 'brand',
            'email_template_subject' => 'تأكيد هويتك | {BRAND}',
            'email_template_heading' => 'تأكيد هويتك',
            'email_template_intro' => 'مرحبًا بك في {BRAND} 🚌 استخدم رمز التحقق التالي لإكمال عمليتك بأمان، ولا تشاركه مع أي شخص.',
            'email_template_footer' => 'رحلتك تبدأ معنا. لأي استفسار، تواصل مع فريق دعم {BRAND}.',
            'whatsapp_template_enabled' => 1,
            'whatsapp_template_body' => "مرحباً بك في {BRAND} 🚌\n\nرمز التحقق الخاص بك هو:\n\n{OTP_CODE}\n\n⏱ صالح لمدة {EXPIRY_MINUTES} دقائق.\n\nلا تشارك هذا الرمز مع أي شخص.\n\nإذا لم تطلب هذا الرمز، يمكنك تجاهل الرسالة.\n\nفريق {BRAND}\n{TAGLINE}",
        ];
    }

    /**
     * يقرأ الهوية البصرية الفعلية (الاسم، الشعار، الألوان، اتجاه اللغة) من إعدادات الموقع.
     * يمكن تمرير إعدادات مدموجة (تحوي تجاوزات غير محفوظة) لتعكس المعاينة الحيّة.
     * @param array<string,mixed> $settings @return array<string,mixed>
     */
    private function resolveBrand(array $settings = []): array
    {
        if ($settings === []) $settings = $this->loadSettings();
        $site = [];
        try {
            $site = $this->one($this->database->pdo(), "SELECT site_name_ar, tagline_ar, footer_text_ar, logo_path, icon_path, COALESCE(default_language_code,'ar') AS default_language_code FROM site_settings WHERE id = 1", []) ?? [];
        } catch (\Throwable) { /* إعدادات الموقع غير مهيّأة بعد. */
        }
        $name = trim((string) ($site['site_name_ar'] ?? ''));
        if ($name === '') $name = 'هيّا نسافر';
        $tagline = trim((string) ($site['tagline_ar'] ?? ''));
        if ($tagline === '') $tagline = 'لا تلف.. قارن واحجز!';
        $path = trim((string) ($site['logo_path'] ?? ''));
        if ($path === '') $path = trim((string) ($site['icon_path'] ?? ''));
        $colors = self::BRAND_COLORS;
        $override = trim((string) ($settings['brand_color'] ?? ''));
        if (preg_match('/^#[0-9a-f]{6}$/i', $override) === 1) {
            $colors['primary'] = strtolower($override);
            $colors['dark'] = $this->shadeColor($override, -18);
            $colors['primary_light'] = $this->shadeColor($override, 14);
        }
        $sender = trim((string) ($settings['sender_name'] ?? ''));
        if ($sender === '') $sender = $name;
        $locale = strtolower(trim((string) ($site['default_language_code'] ?? 'ar')));
        if ($locale === '') $locale = 'ar';
        return [
            'name' => $name,
            'tagline' => $tagline,
            'logo' => $this->resolveLogo($path),
            'logo_path' => $path,
            'lang' => $locale,
            'direction' => $this->resolveDirection($locale),
            'colors' => $colors,
            'sender' => $sender,
        ];
    }

    /** يخفّف أو يعتّم لونًا سداسيًا؛ القيمة السالبة تُعتّم والموجبة تُفتّح. */
    private function shadeColor(string $hex, int $percent): string
    {
        $hex = ltrim($hex, '#');
        if (strlen($hex) !== 6) return '#' . $hex;
        $adjust = static function (float $channel) use ($percent): int {
            $channel = $percent >= 0 ? $channel + (255 - $channel) * $percent / 100 : $channel * (100 + $percent) / 100;
            return (int) max(0, min(255, round($channel)));
        };
        return sprintf('#%02x%02x%02x', $adjust((float) hexdec(substr($hex, 0, 2))), $adjust((float) hexdec(substr($hex, 2, 2))), $adjust((float) hexdec(substr($hex, 4, 2))));
    }

    /** يحدّد اتجاه النص من جدول اللغات مع بديل آمن. */
    private function resolveDirection(string $code): string
    {
        $code = strtolower(trim($code));
        try {
            $statement = $this->database->pdo()->prepare('SELECT direction FROM languages WHERE code = :code LIMIT 1');
            $statement->execute(['code' => $code !== '' ? $code : 'ar']);
            $direction = strtolower(trim((string) $statement->fetchColumn()));
            if (in_array($direction, ['rtl', 'ltr'], true)) return $direction;
        } catch (\Throwable) { /* جدول اللغات غير متاح. */
        }
        return in_array($code, ['ar', 'fa', 'he', 'ur'], true) ? 'rtl' : 'ltr';
    }

    /** يستبدل وسوم القالب بالقيم الفعلية. @param array<string,string> $vars */
    private function renderTemplate(string $template, array $vars): string
    {
        return strtr($template, $vars);
    }

    /** @return array<string,string> خريطة الوسوم المتاحة لكل قالب. */
    private function templateVars(array $brand, string $code, int $ttl, string $heading = '', string $intro = '', string $footer = ''): array
    {
        return [
            '{OTP_CODE}' => $code,
            '{EXPIRY_MINUTES}' => (string) $ttl,
            '{BRAND}' => (string) $brand['name'],
            '{TAGLINE}' => (string) $brand['tagline'],
            '{SENDER}' => (string) $brand['sender'],
            '{YEAR}' => date('Y'),
            '{HEADING}' => $heading,
            '{INTRO}' => $intro,
            '{FOOTER}' => $footer,
        ];
    }

    /** يقرأ حقل قالب نصيًا من الإعدادات مع بديل عند الفراغ. */
    private function templateText(array $settings, string $key, string $fallback, int $max = 600): string
    {
        $value = trim((string) ($settings[$key] ?? ''));
        return $value === '' ? $fallback : mb_substr($value, 0, $max);
    }

    /**
     * يبني محتوى القالب مُستبدَلًا بالوسوم لكل قناة.
     * @return array{subject:string,heading:string,intro:string,footer:string,text:string,html:string,brand:array<string,mixed>,code:string,ttl:int}
     */
    private function buildTemplates(string $code, int $ttl, array $overrides = []): array
    {
        $settings = array_merge($this->loadSettings(), $overrides);
        $defaults = $this->templateDefaults();
        $brand = $this->resolveBrand($settings);
        $emailEnabled = (int) ($settings['email_template_enabled'] ?? 1) === 1;
        $style = strtolower(trim((string) ($settings['email_template_style'] ?? 'brand')));
        if (!in_array($style, ['brand', 'minimal', 'classic'], true)) $style = 'brand';
        $headingTpl = $emailEnabled ? $this->templateText($settings, 'email_template_heading', $defaults['email_template_heading'], 200) : $defaults['email_template_heading'];
        $introTpl = $emailEnabled ? $this->templateText($settings, 'email_template_intro', $defaults['email_template_intro'], 600) : $defaults['email_template_intro'];
        $footerTpl = $emailEnabled ? $this->templateText($settings, 'email_template_footer', $defaults['email_template_footer'], 600) : $defaults['email_template_footer'];
        $subjectTpl = $emailEnabled ? $this->templateText($settings, 'email_template_subject', $defaults['email_template_subject'], 200) : $defaults['email_template_subject'];
        $vars = $this->templateVars($brand, $code, $ttl);
        $heading = $this->renderTemplate($headingTpl, $vars);
        $intro = $this->renderTemplate($introTpl, $vars);
        $footer = $this->renderTemplate($footerTpl, $vars);
        $subject = $this->renderTemplate($subjectTpl, $this->templateVars($brand, $code, $ttl, $heading, $intro, $footer));
        $vars = $this->templateVars($brand, $code, $ttl, $heading, $intro, $footer);
        $html = $this->otpEmailHtml([
            'brand' => (string) $brand['name'],
            'tagline' => (string) $brand['tagline'],
            'sender' => (string) $brand['sender'],
            'lang' => (string) ($brand['lang'] ?? 'ar'),
            'direction' => (string) $brand['direction'],
            'colors' => $brand['colors'],
            'logo' => $brand['logo'],
            'style' => $style,
            'heading' => $heading,
            'intro' => $intro,
            'footer' => $footer,
            'code' => $code,
            'ttl' => $ttl,
            'year' => date('Y'),
        ]);
        $text = $heading . "\n\n" . strip_tags($intro) . "\n\nرمز التحقق: {$code}\nصالح لمدة {$ttl} دقائق.\n\n" . $footer;
        return ['subject' => $subject, 'heading' => $heading, 'intro' => $intro, 'footer' => $footer, 'text' => $text, 'html' => $html, 'brand' => $brand, 'code' => $code, 'ttl' => $ttl];
    }

    /** رسالة واتساب/SMS النصية من القالب. */
    private function buildChannelMessage(string $channel, string $code, int $ttl, array $settings): string
    {
        $brand = $this->resolveBrand($settings);
        if ($channel === 'whatsapp') {
            $defaults = $this->templateDefaults();
            $enabled = (int) ($settings['whatsapp_template_enabled'] ?? 1) === 1;
            $body = $enabled ? trim((string) ($settings['whatsapp_template_body'] ?? '')) : '';
            if ($body === '') $body = $defaults['whatsapp_template_body'];
            return $this->renderTemplate($body, $this->templateVars($brand, $code, $ttl));
        }
        return $this->renderTemplate('رمز التحقق لمنصة {BRAND} هو {OTP_CODE}. صالح لمدة {EXPIRY_MINUTES} دقائق. لا تشاركه مع أي شخص.', $this->templateVars($brand, $code, $ttl));
    }

    /**
     * قالب HTML متجاوب لرسالة رمز التحقق يدعم RTL/LTR، ويحمل الشعار والألوان من إعدادات الموقع.
     * @param array<string,mixed> $ctx
     */
    private function otpEmailHtml(array $ctx): string
    {
        $esc = static fn (string $value): string => htmlspecialchars($value, ENT_QUOTES, 'UTF-8');
        $dir = ($ctx['direction'] ?? 'rtl') === 'ltr' ? 'ltr' : 'rtl';
        $lang = $esc((string) ($ctx['lang'] ?? 'ar'));
        $center = 'center';
        $brand = $esc((string) $ctx['brand']);
        $sender = $esc((string) $ctx['sender']);
        $tagline = $esc((string) $ctx['tagline']);
        $heading = $esc((string) $ctx['heading']);
        $intro = nl2br($esc((string) $ctx['intro']));
        $footer = nl2br($esc((string) $ctx['footer']));
        $code = $esc((string) $ctx['code']);
        $ttl = (int) $ctx['ttl'];
        $year = $esc((string) $ctx['year']);
        $style = (string) ($ctx['style'] ?? 'brand');
        $colors = $ctx['colors'];
        $primary = $esc((string) $colors['primary']);
        $light = $esc((string) $colors['primary_light']);
        $dark = $esc((string) $colors['dark']);
        $accent = $esc((string) $colors['accent']);
        $headerBg = $style === 'minimal' ? '#ffffff' : "linear-gradient(135deg, {$primary} 0%, {$light} 100%)";
        $headerColor = $style === 'minimal' ? $dark : '#ffffff';
        $borderTop = $style === 'classic' ? "border-top:4px solid {$accent};" : '';
        $logoHtml = $ctx['logo'] !== null
            ? '<img src="cid:rihla-logo" alt="' . $brand . '" width="62" height="62" style="display:block;width:62px;height:62px;border-radius:16px;background:#ffffff;object-fit:contain;margin:0 auto 12px;">'
            : '';
        return <<<HTML
<!doctype html>
<html lang="{$lang}" dir="{$dir}">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="color-scheme" content="light">
<title>{$brand}</title>
<style>
@media only screen and (max-width:520px){
  .rihla-card{width:100%!important;}
  .rihla-pad{padding:22px 18px!important;}
  .rihla-code{font-size:30px!important;letter-spacing:6px!important;}
}
</style>
</head>
<body style="margin:0;padding:0;background:#eef2f7;-webkit-text-size-adjust:100%;">
<div style="display:none;max-height:0;overflow:hidden;opacity:0;">رمز التحقق الخاص بك من {$brand} صالح لمدة {$ttl} دقائق.</div>
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background:#eef2f7;padding:26px 12px;">
<tr>
<td align="{$center}">
<table role="presentation" class="rihla-card" width="500" cellpadding="0" cellspacing="0" style="width:500px;max-width:100%;background:#ffffff;border:1px solid #e2e8f0;border-radius:18px;overflow:hidden;{$borderTop}font-family:'Segoe UI',Tahoma,Arial,'Noto Kufi Arabic',sans-serif;">
<tr>
<td align="{$center}" class="rihla-pad" style="background:{$headerBg};padding:26px 26px;color:{$headerColor};text-align:{$center};">
{$logoHtml}
<div style="font-size:19px;font-weight:800;letter-spacing:.2px;">{$brand}</div>
<div style="font-size:12px;opacity:.92;margin-top:5px;">{$tagline}</div>
</td>
</tr>
<tr>
<td class="rihla-pad" style="padding:26px 26px 8px;color:#0f172a;text-align:center;">
<h1 style="margin:0 0 12px;font-size:20px;font-weight:800;color:{$dark};">{$heading}</h1>
<p style="margin:0 0 22px;font-size:14px;line-height:1.9;color:#475569;">{$intro}</p>
<div dir="ltr" style="margin:0 0 12px;">
<span id="rihlaOtpCode" class="rihla-code" style="display:inline-block;background:{$dark};border:1px solid {$dark};border-radius:14px;padding:16px 30px;font-size:34px;font-weight:800;letter-spacing:10px;color:#ffffff;font-family:'Courier New',Consolas,monospace;word-break:break-all;">{$code}</span>
</div>
<div style="margin:0 0 6px;">
<button type="button" id="rihlaCopyBtn" onclick="rihlaCopyOtp();" style="display:inline-block;background:{$primary};color:#ffffff;border:0;border-radius:10px;padding:11px 26px;font-size:14px;font-weight:700;cursor:pointer;font-family:inherit;">نسخ الرمز</button>
</div>
<p style="margin:8px 0 0;font-size:12px;color:#94a3b8;">إن لم يعمل زر النسخ، حدّد الرمز أعلاه وانسخه يدويًا.</p>
<p style="margin:16px 0 0;font-size:13px;color:#64748b;">⏱ الرمز صالح لمدة <strong style="color:{$primary};">{$ttl} دقائق</strong> فقط.</p>
</td>
</tr>
<tr>
<td class="rihla-pad" style="padding:18px 26px 10px;">
<div style="background:#fff7ed;border:1px solid #fed7aa;border-radius:12px;padding:12px 14px;font-size:12.5px;line-height:1.9;color:#9a3412;">
<b>تنبيه أمني:</b> لا تشارك هذا الرمز مع أي شخص، وفريق {$brand} لن يطلبه منك أبدًا. إذا لم تطلب هذا الرمز يمكنك تجاهل الرسالة بأمان.
</div>
</td>
</tr>
<tr>
<td class="rihla-pad" style="padding:6px 26px 24px;text-align:center;font-size:13px;color:#475569;line-height:1.9;">{$footer}</td>
</tr>
<tr>
<td style="background:{$dark};padding:16px 26px;text-align:{$center};font-size:11.5px;color:#e2e8f0;line-height:1.9;">
<div style="font-weight:700;color:#ffffff;">{$brand}</div>
<div style="opacity:.85;">رسالة آلية من {$sender} — يُرجى عدم الرد على هذا البريد.</div>
<div style="opacity:.7;">© {$year} {$brand}. جميع الحقوق محفوظة.</div>
</td>
</tr>
</table>
</td>
</tr>
</table>
<script>
function rihlaSelectOtp(){var el=document.getElementById('rihlaOtpCode');if(!el||!window.getSelection)return;try{var r=document.createRange();r.selectNodeContents(el);var s=window.getSelection();s.removeAllRanges();s.addRange(r);document.execCommand('copy');}catch(e){}}
function rihlaCopyOtp(){var el=document.getElementById('rihlaOtpCode');if(!el)return;var t=(el.textContent||'').replace(/\s+/g,'');var btn=document.getElementById('rihlaCopyBtn');var done=function(ok){if(btn)btn.textContent=ok?'تم النسخ ✓':'حدّد الرمز وانسخه';};var local=function(){if(navigator.clipboard&&navigator.clipboard.writeText){navigator.clipboard.writeText(t).then(function(){done(true);},function(){rihlaSelectOtp();done(false);});}else{rihlaSelectOtp();done(false);}};try{if(window.parent&&window.parent!==window){window.parent.postMessage({type:'rihla-otp-copy',text:t},'*');done(true);return;}}catch(e){}local();}
if(document.getElementById('rihlaCopyBtn')){document.getElementById('rihlaCopyBtn').addEventListener('click',rihlaCopyOtp);}
</script>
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

    // ===================== تكامل مزوّد Ertiqa Soft =====================

    /**
     * إعدادات وحالة تكامل Ertiqa Soft (للواجهة الإدارية).
     * @return array<string,mixed>
     */
    public function ertiqasoftSettings(): array
    {
        $whatsapp = $this->ertiqasoftRow('whatsapp');
        $sms = $this->ertiqasoftRow('sms');
        return [
            'account' => $this->ertiqasoftView($whatsapp ?? $sms),
            'whatsapp' => $this->ertiqasoftView($whatsapp),
            'sms' => $this->ertiqasoftView($sms),
            'endpoints' => [
                'base_url' => ErtiqaSoftClient::DEFAULT_BASE_URL,
                'login' => 'POST login',
                'reset_password' => 'POST resetPassword',
                'authenticator' => 'POST authenticator',
                'qr' => 'GET GetQrCode',
                'groups' => 'GET getGroups',
                'delete_session' => 'POST deleteSession',
                'whatsapp' => 'POST sendWhatsAppMsg',
                'sms' => 'POST sendSMSMsg',
            ],
            'auth_states' => [
                'unauthenticated' => 'غير مصادق',
                'pending_password' => 'بانتظار تعيين كلمة مرور جديدة',
                'pending_verification' => 'بانتظار رمز التحقق من المزود',
                'authenticated' => 'مصادق بنجاح',
            ],
            // قيم أكّدها المزود: DestType=1 لرقم و2 لمجموعة، وId فريد لكل رسالة، وQR بصيغة base64.
            // المتبقّي: رابط API الرصيد الذي أكّد المزود وجوده دون تسميته في الوثائق.
            'pending_confirmation' => [
                'اسم رابط API لجلب رصيد الرسائل (أكّد المزود وجوده دون تسميته في الوثائق).',
            ],
            'secret_storage_configured' => SecretVault::isConfigured(),
        ];
    }

    /**
     * تجهيز كلمة مرور Ertiqa Soft بالصيغة التي يطلبها المزود: SHA-512 ثم أحرف صغيرة (lowercase hex).
     * - القيمة المُجزّأة مسبقًا بـ SHA-512 (128 حرفًا hex) تُترك كما هي لتجنّب التجزئة المزدوجة.
     * - أي قيمة أخرى (نص عادي) تُجزّأ بـ SHA-512 — مطابقةً لوصف المزود في ملف الـ Postman.
     */
    private function ertiqasoftNormalizePassword(string $password): string
    {
        $password = trim($password);
        if ($password === '') return '';
        if (preg_match('/^[0-9a-f]{128}$/', $password) === 1) return $password;
        if (preg_match('/^[0-9A-F]{128}$/', $password) === 1) return strtolower($password);
        return hash('sha512', $password);
    }

    /** @param array<string,mixed> $input @param array<string,mixed> $actor @return array<string,mixed> */
    public function saveErtiqasoftSettings(array $input, array $actor): array
    {
        if (trim((string) ($input['password'] ?? '')) !== '' && !SecretVault::isConfigured()) {
            Response::error('يجب إعداد مفتاح تشفير الخادم قبل حفظ كلمة مرور المزود.', 'SECRET_STORAGE_UNAVAILABLE', 503);
        }
        $actorId = (int) ($actor['id'] ?? 0) ?: null;
        $name = $this->nullableText($input['name'] ?? null, 160) ?? 'Ertiqa Soft';
        // تنظيف لاحقة القناة قبل إعادة بنائها حتى لا يتكرر الاسم عند كل حفظ.
        $baseName = trim((string) preg_replace('/\s*[—\-]\s*(واتساب|SMS)\s*$/u', '', $name));
        $baseName = $baseName !== '' ? $baseName : 'Ertiqa Soft';
        $username = $this->nullableText($input['username'] ?? null, 190);
        $deviceId = $this->nullableText($input['device_id'] ?? null, 190);
        $baseUrl = $this->optionalUrl($input['base_url'] ?? null, 'عنوان API الأساسي') ?? ErtiqaSoftClient::DEFAULT_BASE_URL;
        $password = $this->ertiqasoftNormalizePassword((string) ($input['password'] ?? ''));
        $timeout = max(5, min(60, (int) ($input['connection_timeout'] ?? 20)));
        $waInstance = $this->intOrNull($input['whatsapp_instance_id'] ?? null);

        $this->database->transaction(function (PDO $tx) use ($baseName, $username, $deviceId, $baseUrl, $password, $timeout, $waInstance, $actorId): void {
            foreach (['whatsapp', 'sms'] as $channel) {
                $existing = $this->one($tx, 'SELECT * FROM otp_providers WHERE api_scheme = :s AND provider_type = :t LIMIT 1', ['s' => self::ERTIQA_SCHEME, 't' => $channel]);
                $label = mb_substr($channel === 'whatsapp' ? $baseName . ' — واتساب' : $baseName . ' — SMS', 0, 160);
                $storedPassword = $password !== '' ? SecretVault::encrypt($password) : (string) ($existing['ertiqasoft_password'] ?? '');
                // تغيّر بيانات الاعتماد يعني أن التوكن وحالة المصادقة السابقين لم يعودا صالحين.
                $credentialsChanged = $existing !== null && (
                    (string) ($existing['ertiqasoft_username'] ?? '') !== (string) ($username ?? '')
                    || (string) ($existing['ertiqasoft_device_id'] ?? '') !== (string) ($deviceId ?? '')
                    || ($password !== '' && $this->decryptSecret((string) ($existing['ertiqasoft_password'] ?? '')) !== $password)
                );
                $params = [
                    'name' => $label,
                    'api_url' => mb_substr($baseUrl, 0, 500),
                    'connection_timeout' => $timeout,
                    'http_method' => 'POST',
                    'auth_type' => 'token',
                    'api_scheme' => self::ERTIQA_SCHEME,
                    'ertiqasoft_username' => $username,
                    'ertiqasoft_device_id' => $deviceId,
                    'ertiqasoft_password' => $storedPassword !== '' ? $storedPassword : null,
                    'ertiqasoft_instance_id' => $channel === 'whatsapp' ? $waInstance : null,
                    'updated_by_user_id' => $actorId,
                ];
                if ($existing === null) {
                    $hasDefault = (int) $tx->query('SELECT COUNT(*) FROM otp_providers WHERE provider_type = ' . $tx->quote($channel) . ' AND is_default = 1')->fetchColumn() > 0;
                    $params['provider_type'] = $channel;
                    $params['is_enabled'] = 1;
                    $params['is_default'] = $hasDefault ? 0 : 1;
                    $params['sort_order'] = 0;
                    $tx->prepare('INSERT INTO otp_providers (provider_type, name, is_enabled, is_default, sort_order, connection_timeout, http_method, auth_type, api_scheme, api_url, ertiqasoft_username, ertiqasoft_device_id, ertiqasoft_password, ertiqasoft_instance_id, updated_by_user_id) VALUES (:provider_type, :name, :is_enabled, :is_default, :sort_order, :connection_timeout, :http_method, :auth_type, :api_scheme, :api_url, :ertiqasoft_username, :ertiqasoft_device_id, :ertiqasoft_password, :ertiqasoft_instance_id, :updated_by_user_id)')->execute($params);
                } else {
                    $params['id'] = (int) $existing['id'];
                    $resetAuthSql = '';
                    if ($credentialsChanged) {
                        $params['ertiqasoft_auth_state'] = 'unauthenticated';
                        $params['ertiqasoft_token'] = null;
                        $resetAuthSql = ', ertiqasoft_auth_state = :ertiqasoft_auth_state, ertiqasoft_token = :ertiqasoft_token';
                    }
                    $tx->prepare('UPDATE otp_providers SET name = :name, api_url = :api_url, connection_timeout = :connection_timeout, http_method = :http_method, auth_type = :auth_type, api_scheme = :api_scheme, ertiqasoft_username = :ertiqasoft_username, ertiqasoft_device_id = :ertiqasoft_device_id, ertiqasoft_password = :ertiqasoft_password, ertiqasoft_instance_id = :ertiqasoft_instance_id, updated_by_user_id = :updated_by_user_id' . $resetAuthSql . ' WHERE id = :id')->execute($params);
                }
            }
        });
        $this->audit->log($actorId, null, 'otp_ertiqasoft_settings_saved', 'otp_provider', null, null, ['username' => $username, 'base_url' => $baseUrl]);
        return $this->ertiqasoftSettings();
    }

    /** @param array<string,mixed> $input @param array<string,mixed> $actor @return array<string,mixed> */
    public function ertiqasoftLogin(array $input, array $actor): array
    {
        $row = $this->ertiqasoftRow();
        if ($row === null) Response::error('لم يتم تجهيز مزوّد Ertiqa Soft بعد. احفظ الإعدادات أولًا.', 'ERTIQA_NOT_CONFIGURED', 409);
        $username = trim((string) ($input['username'] ?? '')) !== '' ? trim((string) $input['username']) : (string) ($row['ertiqasoft_username'] ?? '');
        $providedPassword = trim((string) ($input['password'] ?? '')) !== '';
        if ($providedPassword) {
            $password = $this->ertiqasoftNormalizePassword((string) $input['password']);
        } else {
            $password = $this->decryptSecret((string) ($row['ertiqasoft_password'] ?? ''));
        }
        if ($username === '' || $password === '') {
            Response::error('اسم المستخدم وكلمة المرور مطلوبان لتسجيل الدخول إلى Ertiqa Soft.', 'VALIDATION_ERROR', 422);
        }
        if ($providedPassword) {
            if (!SecretVault::isConfigured()) Response::error('يجب إعداد مفتاح تشفير الخادم قبل حفظ بيانات الدخول.', 'SECRET_STORAGE_UNAVAILABLE', 503);
            $this->ertiqasoftStoreCredentials($username, $password, $actor);
        }
        return $this->ertiqasoftPerformLogin($row, $username, $password, $actor, true);
    }

    /** @param array<string,mixed> $input @param array<string,mixed> $actor @return array<string,mixed> */
    public function ertiqasoftResetPassword(array $input, array $actor): array
    {
        $row = $this->ertiqasoftRow();
        if ($row === null) Response::error('لم يتم تجهيز مزوّد Ertiqa Soft بعد.', 'ERTIQA_NOT_CONFIGURED', 409);
        $token = $this->decryptSecret((string) ($row['ertiqasoft_token'] ?? ''));
        if ($token === '') Response::error('لا يوجد Token صالح؛ أعد تسجيل الدخول أولًا.', 'ERTIQA_TOKEN_MISSING', 409);
        $new = (string) ($input['new_password'] ?? '');
        $confirm = (string) ($input['confirm_password'] ?? '');
        if (mb_strlen($new) < 6) Response::error('كلمة المرور الجديدة يجب أن تكون 6 أحرف على الأقل.', 'VALIDATION_ERROR', 422);
        if ($new !== $confirm) Response::error('كلمتا المرور الجديدتان غير متطابقتين.', 'VALIDATION_ERROR', 422);
        // المزود يطلب إرسال كلمة المرور الجديدة مُجزّأة بـ SHA-512 (lowercase hex).
        $newHashed = $this->ertiqasoftNormalizePassword($new);
        $actorId = (int) ($actor['id'] ?? 0) ?: null;
        $result = $this->ertiqasoftClient($row)->resetPassword($token, $newHashed, $newHashed);
        if (!$result['ok']) {
            $this->logProviderEvent($row, 'whatsapp', 'reset_password', null, 'failed', $result['http'], $result['message'], $actorId);
            Response::error($result['message'] !== '' ? $result['message'] : 'فشل تعيين كلمة المرور الجديدة.', 'ERTIQA_RESET_FAILED', 422);
        }
        $username = (string) ($row['ertiqasoft_username'] ?? '');
        if ($username !== '' && SecretVault::isConfigured()) {
            $this->ertiqasoftStoreCredentials($username, $newHashed, $actor);
        }
        $this->logProviderEvent($row, 'whatsapp', 'reset_password', null, 'success', $result['http'], null, $actorId);
        $this->audit->log($actorId, null, 'otp_ertiqasoft_reset_password', 'otp_provider', (int) $row['id']);
        // متابعة خطوة المصادقة التالية حسب استجابة المزود (بدون اعتبار العملية نجاحًا نهائيًا).
        $followup = $this->ertiqasoftPerformLogin($row, $username, $newHashed, $actor, false);
        return $followup + ['message' => 'تم تعيين كلمة المرور (' . $followup['message'] . ')'];
    }

    /** @param array<string,mixed> $input @param array<string,mixed> $actor @return array<string,mixed> */
    public function ertiqasoftAuthenticator(array $input, array $actor): array
    {
        $row = $this->ertiqasoftRow();
        if ($row === null) Response::error('لم يتم تجهيز مزوّد Ertiqa Soft بعد.', 'ERTIQA_NOT_CONFIGURED', 409);
        $token = $this->decryptSecret((string) ($row['ertiqasoft_token'] ?? ''));
        if ($token === '') Response::error('لا يوجد Token صالح؛ أعد تسجيل الدخول أولًا.', 'ERTIQA_TOKEN_MISSING', 409);
        $code = (int) ($input['activation_code'] ?? 0);
        if ($code <= 0) Response::error('أدخل رمز التحقق المرسل من المزود.', 'VALIDATION_ERROR', 422);
        $actorId = (int) ($actor['id'] ?? 0) ?: null;
        $result = $this->ertiqasoftClient($row)->authenticator($token, $code);
        if (!$result['ok']) {
            $this->logProviderEvent($row, 'whatsapp', 'authenticator', null, 'failed', $result['http'], $result['message'], $actorId);
            Response::error($result['message'] !== '' ? $result['message'] : 'فشل تأكيد رمز التحقق.', 'ERTIQA_AUTHENTICATOR_FAILED', 422);
        }
        $this->logProviderEvent($row, 'whatsapp', 'authenticator', null, 'success', $result['http'], null, $actorId);
        $this->audit->log($actorId, null, 'otp_ertiqasoft_authenticator', 'otp_provider', (int) $row['id']);
        // التحقق من حالة المصادقة قبل السماح بالإرسال.
        $username = (string) ($row['ertiqasoft_username'] ?? '');
        $password = $this->decryptSecret((string) ($row['ertiqasoft_password'] ?? ''));
        if ($username === '' || $password === '') {
            $this->updateErtiqasoftState(['auth_state' => 'pending_verification'], $actor);
            return ['ok' => true, 'authenticated' => false, 'auth_state' => 'pending_verification', 'auth_state_label' => $this->authStateLabel('pending_verification'), 'message' => 'تم تأكيد الرمز، لكن يلزم إعادة تسجيل الدخول لتثبيت حالة المصادقة.'];
        }
        return $this->ertiqasoftPerformLogin($row, $username, $password, $actor, false);
    }

    /** @param array<string,mixed> $input @param array<string,mixed> $actor @return array<string,mixed> */
    public function ertiqasoftTestConnection(array $input, array $actor): array
    {
        $row = $this->ertiqasoftRow();
        if ($row === null) return ['ok' => false, 'message' => 'لم يتم تجهيز مزوّد Ertiqa Soft بعد.'];
        $username = trim((string) ($input['username'] ?? '')) !== '' ? trim((string) $input['username']) : (string) ($row['ertiqasoft_username'] ?? '');
        $password = (string) ($input['password'] ?? '');
        if ($password === '') $password = $this->decryptSecret((string) ($row['ertiqasoft_password'] ?? ''));
        if ($username === '' || $password === '') return ['ok' => false, 'message' => 'احفظ اسم المستخدم وكلمة المرور قبل اختبار الاتصال.'];
        $result = $this->ertiqasoftPerformLogin($row, $username, $password, $actor, false);
        return ['ok' => (bool) $result['ok'], 'http' => (int) ($result['http'] ?? 0), 'type' => $result['type'] ?? null, 'authenticated' => (bool) $result['authenticated'], 'auth_state' => (string) $result['auth_state'], 'auth_state_label' => (string) $result['auth_state_label'], 'message' => (string) $result['message']];
    }

    /** @param array<string,mixed> $input @param array<string,mixed> $actor @return array<string,mixed> */
    public function ertiqasoftRefreshWhatsApp(array $input, array $actor): array
    {
        $row = $this->ertiqasoftRow('whatsapp');
        if ($row === null) Response::error('لم يتم تجهيز مزوّد واتساب Ertiqa بعد.', 'ERTIQA_NOT_CONFIGURED', 409);
        $actorId = (int) ($actor['id'] ?? 0) ?: null;
        $result = $this->ertiqasoftWithToken($row, 'whatsapp', fn (string $token): array => $this->ertiqasoftClient($row)->getQrCode($token));
        if (!$result['ok']) {
            $this->logProviderEvent($row, 'whatsapp', 'get_qr', null, 'failed', $result['http'], $result['message'], $actorId);
            Response::error($result['message'] !== '' ? $result['message'] : 'تعذّر جلب حالة واتساب.', 'ERTIQA_QR_FAILED', 502);
        }
        $checkedAt = date('Y-m-d H:i:s');
        $this->updateErtiqasoftState(['whatsapp_linked' => $result['is_linked'] ? 1 : 0, 'last_check_at' => $checkedAt], $actor, 'whatsapp');
        $this->logProviderEvent($row, 'whatsapp', 'get_qr', null, 'success', $result['http'], $result['is_linked'] ? 'الجلسة مرتبطة' : 'الجلسة تحتاج ربطًا', $actorId);
        return [
            'is_linked' => $result['is_linked'],
            'qr' => $result['is_linked'] ? '' : $result['qr'],
            'qr_kind' => $result['is_linked'] ? 'empty' : $result['qr_kind'],
            'checked_at' => $checkedAt,
            'message' => $result['is_linked'] ? 'جلسة واتساب مرتبطة حاليًا.' : 'الجلسة تحتاج إلى ربط عبر رمز QR.',
        ];
    }

    /** @param array<string,mixed> $input @param array<string,mixed> $actor @return array<string,mixed> */
    public function ertiqasoftGroups(array $input, array $actor): array
    {
        $row = $this->ertiqasoftRow('whatsapp');
        if ($row === null) Response::error('لم يتم تجهيز مزوّد واتساب Ertiqa بعد.', 'ERTIQA_NOT_CONFIGURED', 409);
        if ((int) ($row['ertiqasoft_whatsapp_linked'] ?? 0) !== 1) Response::error('لا يمكن عرض المجموعات قبل التأكد من ارتباط جلسة واتساب.', 'ERTIQA_NOT_LINKED', 409);
        $actorId = (int) ($actor['id'] ?? 0) ?: null;
        $result = $this->ertiqasoftWithToken($row, 'whatsapp', fn (string $token): array => $this->ertiqasoftClient($row)->getGroups($token));
        if (!$result['ok']) {
            $this->logProviderEvent($row, 'whatsapp', 'get_groups', null, 'failed', $result['http'], $result['message'], $actorId);
            Response::error($result['message'] !== '' ? $result['message'] : 'تعذّر جلب مجموعات واتساب.', 'ERTIQA_GROUPS_FAILED', 502);
        }
        $checkedAt = date('Y-m-d H:i:s');
        $this->updateErtiqasoftState(['last_check_at' => $checkedAt], $actor, 'whatsapp');
        $this->logProviderEvent($row, 'whatsapp', 'get_groups', null, 'success', $result['http'], 'عدد المجموعات: ' . count($result['groups']), $actorId);
        return ['groups' => $result['groups'], 'count' => count($result['groups']), 'checked_at' => $checkedAt, 'message' => 'تم جلب ' . count($result['groups']) . ' مجموعة.'];
    }

    /** @param array<string,mixed> $input @param array<string,mixed> $actor @return array<string,mixed> */
    public function ertiqasoftDeleteSession(array $input, array $actor): array
    {
        $row = $this->ertiqasoftRow('whatsapp');
        if ($row === null) Response::error('لم يتم تجهيز مزوّد واتساب Ertiqa بعد.', 'ERTIQA_NOT_CONFIGURED', 409);
        $instanceId = $this->intOrNull($input['instance_id'] ?? null);
        if ($instanceId === null) $instanceId = $this->intOrNull($row['ertiqasoft_instance_id'] ?? null);
        if ($instanceId === null || $instanceId <= 0) Response::error('معرّف الجلسة (instanceId) مطلوب لحذف الجلسة.', 'VALIDATION_ERROR', 422);
        $actorId = (int) ($actor['id'] ?? 0) ?: null;
        $result = $this->ertiqasoftWithToken($row, 'whatsapp', fn (string $token): array => $this->ertiqasoftClient($row)->deleteSession($token, $instanceId));
        $status = $result['ok'] ? 'success' : 'failed';
        $this->logProviderEvent($row, 'whatsapp', 'delete_session', null, $status, $result['http'], $result['message'], $actorId);
        if (!$result['ok']) Response::error($result['message'] !== '' ? $result['message'] : 'تعذّر حذف جلسة واتساب.', 'ERTIQA_DELETE_FAILED', 502);
        $this->updateErtiqasoftState(['whatsapp_linked' => 0, 'last_check_at' => date('Y-m-d H:i:s')], $actor, 'whatsapp');
        $this->audit->log($actorId, null, 'otp_ertiqasoft_delete_session', 'otp_provider', (int) $row['id'], null, ['instance_id' => $instanceId]);
        return ['deleted' => true, 'instance_id' => $instanceId, 'message' => 'تم حذف جلسة واتساب.'];
    }

    /** @param array<string,mixed> $input @param array<string,mixed> $actor @return array<string,mixed> */
    public function ertiqasoftTestWhatsApp(array $input, array $actor): array
    {
        return $this->ertiqasoftTestSend('whatsapp', $input, $actor);
    }

    /** @param array<string,mixed> $input @param array<string,mixed> $actor @return array<string,mixed> */
    public function ertiqasoftTestSms(array $input, array $actor): array
    {
        return $this->ertiqasoftTestSend('sms', $input, $actor);
    }

    /** @return array<string,mixed> */
    public function providerLogs(int $limit = 50): array
    {
        $limit = max(1, min(200, $limit));
        $rows = $this->database->pdo()->query('SELECT l.id, l.provider_id, l.provider_name, l.channel, l.action, l.destination, l.status, l.http_status, l.message, l.created_at, u.full_name FROM otp_provider_logs l LEFT JOIN users u ON u.id = l.created_by_user_id ORDER BY l.id DESC LIMIT ' . $limit)->fetchAll();
        $items = [];
        foreach ($rows as $row) {
            $row['channel_label'] = ['whatsapp' => 'واتساب', 'sms' => 'رسالة نصية', 'email' => 'البريد الإلكتروني'][(string) $row['channel']] ?? (string) $row['channel'];
            $row['status_label'] = ['success' => 'نجاح', 'failed' => 'فشل', 'duplicate' => 'مكرّرة', 'ambiguous' => 'غير مؤكدة'][(string) $row['status']] ?? (string) $row['status'];
            $items[] = $row;
        }
        return ['items' => $items];
    }

    /* ----------------------- دوال داخلية لتكامل Ertiqa ----------------------- */

    /** @param array<string,mixed> $input @param array<string,mixed> $actor @return array<string,mixed> */
    private function ertiqasoftTestSend(string $channel, array $input, array $actor): array
    {
        $row = $this->ertiqasoftRow($channel);
        if ($row === null) return ['ok' => false, 'message' => 'لم يتم تجهيز مزوّد ' . ($channel === 'whatsapp' ? 'واتساب' : 'SMS') . ' الخاص بـ Ertiqa بعد.'];
        if (!$this->ertiqasoftAuthenticated($row)) return ['ok' => false, 'message' => 'يجب إكمال مصادقة Ertiqa Soft قبل الإرسال.'];
        // Id يُولَّد فريدًا لكل رسالة داخل المحوّل؛ لا حاجة لتحديده من الواجهة.
        $destType = null;
        if ($channel === 'whatsapp') {
            $destType = $this->intOrNull($input['dest_type'] ?? null);
            if ($destType === null || $destType <= 0) $destType = ErtiqaSoftClient::DEST_TYPE_PHONE;
        }
        $raw = trim((string) ($input['destination'] ?? ''));
        if ($raw === '') return ['ok' => false, 'message' => 'أدخل رقمًا واحدًا أو أكثر (أو معرّف مجموعة) للاختبار.'];
        $dest = array_values(array_filter(array_map('trim', preg_split('/[\s,;]+/', $raw) ?: []), static fn(string $item): bool => $item !== ''));
        $text = trim((string) ($input['text'] ?? ''));
        if ($text === '') $text = 'رسالة اختبار من منصة هيّا نسافر عبر Ertiqa Soft.';
        // وسائط واتساب (صورة/مستند): المحتوى يُمرَّر مُرمَّزًا base64 من الواجهة.
        $mediaType = null;
        $mediaBinary = null;
        if ($channel === 'whatsapp') {
            $requested = strtolower(trim((string) ($input['media_type'] ?? 'text')));
            if ($requested === 'image' || $requested === 'document') {
                $encoded = trim((string) ($input['media_base64'] ?? ''));
                if ($encoded === '') return ['ok' => false, 'message' => 'اختر ملفًا لإرسال الصورة أو المستند.'];
                $binary = base64_decode($encoded, true);
                if ($binary === false || $binary === '') return ['ok' => false, 'message' => 'تعذّر قراءة محتوى الملف المُرسل.'];
                if (strlen($binary) > 5 * 1024 * 1024) return ['ok' => false, 'message' => 'حجم الملف يتجاوز الحد المسموح (5 ميجابايت).'];
                $mediaType = $requested;
                $mediaBinary = $binary;
            }
        }
        $result = $this->ertiqasoftSend($row, $channel, $dest, $destType, $text, $actor, $mediaType, $mediaBinary);
        return $result + ['message' => $result['message'] !== '' ? $result['message'] : ($result['ok'] ? 'تم إرسال رسالة الاختبار.' : 'فشل إرسال رسالة الاختبار.')];
    }

    /** @param array<string,mixed> $row @param list<string> $dest @param array<string,mixed> $actor @return array<string,mixed> */
    private function ertiqasoftSend(array $row, string $channel, array $dest, ?int $destType, string $text, array $actor, ?string $mediaType = null, ?string $mediaBinary = null): array
    {
        $client = $this->ertiqasoftClient($row);
        $destType = $destType !== null && $destType > 0 ? $destType : ErtiqaSoftClient::DEST_TYPE_PHONE;
        $result = $this->ertiqasoftSendWithToken($row, $channel, function (string $token) use ($client, $channel, $dest, $destType, $text, $mediaType, $mediaBinary): array {
            if ($channel === 'whatsapp') {
                if ($mediaType === 'image' && $mediaBinary !== null) {
                    return $client->sendWhatsAppImage($token, null, $dest, $destType, $mediaBinary);
                }
                if ($mediaType === 'document' && $mediaBinary !== null) {
                    return $client->sendWhatsAppDocument($token, null, $dest, $destType, $mediaBinary);
                }
                return $client->sendWhatsApp($token, null, $dest, $destType, $text);
            }
            return $client->sendSms($token, null, $dest, $text);
        });
        $status = !empty($result['ok']) ? 'success' : (!empty($result['duplicate']) ? 'duplicate' : 'failed');
        $this->logProviderEvent($row, $channel, $channel === 'whatsapp' ? 'send_whatsapp' : 'send_sms', implode(', ', $dest), $status, (int) ($result['http'] ?? 0) ?: null, (string) ($result['message'] ?? ''), (int) ($actor['id'] ?? 0) ?: null);
        $this->ertiqasoftSyncProviderSignals($row, $channel, $result, $actor);
        return ['ok' => !empty($result['ok']), 'status' => !empty($result['status']), 'duplicate' => !empty($result['duplicate']), 'http' => (int) ($result['http'] ?? 0), 'message' => (string) ($result['message'] ?? '')];
    }

    /**
     * اشتقاق حالة «اشتراك المزود» و«رصيد SMS» من نتيجة آخر إرسال، لأن وثائق المزود لا توفر
     * نقطة وصول مباشرة للرصيد/الاشتراك؛ فهما يظهران فقط ضمن ردّ الإرسال (نجاح أو خطأ محدّد).
     * - نجاح الإرسال: الاشتراك نشط والرصيد (لـ SMS) متاح.
     * - فشل يحمل إشارة باقة/اشتراك: يُسجَّل اشتراك غير مُفعّل مع سبب المزود.
     * - فشل يحمل إشارة رصيد على قناة SMS: يُسجَّل رصيد منتهٍ/غير كافٍ مع سبب المزود.
     * @param array<string,mixed> $row @param array<string,mixed> $result @param array<string,mixed> $actor
     */
    private function ertiqasoftSyncProviderSignals(array $row, string $channel, array $result, array $actor): void
    {
        $message = trim((string) ($result['message'] ?? ''));
        $lower = mb_strtolower($message);
        $has = static fn(string $needle): bool => $needle !== '' && str_contains($lower, $needle);
        $subscriptionIssue = $has('اشتراك') || $has('باقة') || $has('subscription') || $has('package');
        $balanceIssue = $has('رصيد') || $has('credit') || $has('balance') || $has('not enough');
        $updates = [];
        if (!empty($result['ok'])) {
            $updates['subscription'] = 'اشتراك نشط — آخر إرسال ناجح (' . date('Y-m-d H:i') . ')';
            if ($channel === 'sms') $updates['sms_balance'] = 'الرصيد متاح — آخر إرسال ناجح';
        } elseif ($subscriptionIssue) {
            $updates['subscription'] = 'غير مُفعّل — ' . mb_substr($message, 0, 120);
        } elseif ($channel === 'sms' && $balanceIssue) {
            $updates['sms_balance'] = 'منتهٍ — ' . mb_substr($message, 0, 45);
        }
        if ($updates === []) return;
        $this->updateErtiqasoftState($updates, $actor, $channel);
    }

    /**
     * تنفيذ عملية تتطلب Token مع إعادة تسجيل دخول تلقائية مرة واحدة عند انتهاء صلاحيته.
     * صلاحية الـ Token قصيرة (~5 دقائق كما أفاد المزود)، وعند انتهائه يرجع المزود 401 (Invalid token)؛
     * فتُعاد المحاولة بعد تسجيل دخول جديد بالبيانات المحفوظة دون تدخل المستخدم.
     * @param array<string,mixed> $row
     * @param callable(string):array<string,mixed> $invoke يستقبل الـ Token ويعيد نتيجة العملية
     * @return array<string,mixed>
     */
    private function ertiqasoftWithToken(array $row, string $channel, callable $invoke): array
    {
        $token = $this->decryptSecret((string) ($row['ertiqasoft_token'] ?? ''));
        $result = $token !== ''
            ? $invoke($token)
            : ['ok' => false, 'http' => 0, 'message' => 'لا يوجد Token صالح؛ أكمل تسجيل الدخول أولًا.', 'token_expired' => true, 'raw' => null];
        if (empty($result['token_expired'])) {
            return $result;
        }
        $username = trim((string) ($row['ertiqasoft_username'] ?? ''));
        $password = $this->decryptSecret((string) ($row['ertiqasoft_password'] ?? ''));
        if ($username === '' || $password === '') {
            return $result;
        }
        $login = $this->ertiqasoftClient($row)->login($username, $password, (string) ($row['ertiqasoft_device_id'] ?? ''));
        $newToken = (string) ($login['token'] ?? '');
        if (empty($login['ok']) || $newToken === '') {
            return $result;
        }
        $this->updateErtiqasoftState(['token' => SecretVault::encrypt($newToken), 'auth_state' => 'authenticated', 'last_test_at' => date('Y-m-d H:i:s')], ['id' => 0], $channel);
        return $invoke($newToken);
    }

    /**
     * تنفيذ إرسال مع إعادة تسجيل دخول تلقائية عند انتهاء صلاحية الـ Token، مع ضمان مفاتيح نتيجة الإرسال.
     * @param array<string,mixed> $row
     * @param callable(string):array<string,mixed> $send
     * @return array<string,mixed>
     */
    private function ertiqasoftSendWithToken(array $row, string $channel, callable $send): array
    {
        return $this->ertiqasoftWithToken($row, $channel, $send) + ['status' => false, 'duplicate' => false];
    }

    /** @param array<string,mixed> $row @param array<string,mixed> $actor @return array<string,mixed> */
    private function ertiqasoftPerformLogin(array $row, string $username, string $password, array $actor, bool $throwOnFail = true): array
    {
        $actorId = (int) ($actor['id'] ?? 0) ?: null;
        try {
            $result = $this->ertiqasoftClient($row)->login($username, $password, (string) ($row['ertiqasoft_device_id'] ?? ''));
        } catch (\Throwable) {
            $this->logProviderEvent($row, 'whatsapp', 'login', null, 'failed', null, 'خطأ اتصال بخدمة المزود', $actorId);
            if ($throwOnFail) Response::error('تعذّر الاتصال بخدمة Ertiqa Soft.', 'ERTIQA_UNREACHABLE', 502);
            return ['ok' => false, 'authenticated' => false, 'auth_state' => 'unauthenticated', 'auth_state_label' => $this->authStateLabel('unauthenticated'), 'type' => null, 'http' => 0, 'message' => 'تعذّر الاتصال بخدمة Ertiqa Soft.'];
        }
        $state = match ((int) ($result['type'] ?? 0)) {
            2 => 'authenticated',
            3 => 'pending_password',
            4 => 'pending_verification',
            default => 'unauthenticated',
        };
        if (!$result['ok']) {
            $this->updateErtiqasoftState(['auth_state' => 'unauthenticated', 'last_test_at' => date('Y-m-d H:i:s')], $actor);
            $this->logProviderEvent($row, 'whatsapp', 'login', null, 'failed', $result['http'], $result['message'], $actorId);
            if ($throwOnFail) Response::error($result['message'] !== '' ? $result['message'] : 'فشل تسجيل الدخول إلى Ertiqa Soft.', 'ERTIQA_LOGIN_FAILED', 401);
            return ['ok' => false, 'authenticated' => false, 'auth_state' => 'unauthenticated', 'auth_state_label' => $this->authStateLabel('unauthenticated'), 'type' => $result['type'], 'http' => $result['http'], 'message' => $result['message']];
        }
        $updates = ['auth_state' => $state, 'last_test_at' => date('Y-m-d H:i:s')];
        if ($result['token'] !== '') $updates['token'] = SecretVault::encrypt($result['token']);
        $this->updateErtiqasoftState($updates, $actor);
        $this->logProviderEvent($row, 'whatsapp', 'login', null, 'success', $result['http'], 'Type=' . (int) ($result['type'] ?? 0), $actorId);
        $this->audit->log($actorId, null, 'otp_ertiqasoft_login', 'otp_provider', (int) $row['id'], null, ['type' => $result['type'], 'authenticated' => $state === 'authenticated']);
        return ['ok' => true, 'authenticated' => $state === 'authenticated', 'auth_state' => $state, 'auth_state_label' => $this->authStateLabel($state), 'type' => $result['type'], 'http' => $result['http'], 'message' => $this->authStateMessage($state)];
    }

    private function ertiqasoftStoreCredentials(string $username, string $password, array $actor): void
    {
        $this->updateErtiqasoftState(['username' => $username, 'password' => SecretVault::encrypt($password)], $actor);
    }

    /** @param array<string,mixed> $updates @param array<string,mixed> $actor */
    private function updateErtiqasoftState(array $updates, array $actor, ?string $channel = null): void
    {
        $map = [
            'token' => 'ertiqasoft_token',
            'auth_state' => 'ertiqasoft_auth_state',
            'whatsapp_linked' => 'ertiqasoft_whatsapp_linked',
            'sms_balance' => 'ertiqasoft_sms_balance',
            'subscription' => 'ertiqasoft_subscription',
            'last_check_at' => 'ertiqasoft_last_check_at',
            'last_test_at' => 'ertiqasoft_last_test_at',
            'instance_id' => 'ertiqasoft_instance_id',
            'username' => 'ertiqasoft_username',
            'device_id' => 'ertiqasoft_device_id',
            'password' => 'ertiqasoft_password',
        ];
        $sets = [];
        $params = ['scheme' => self::ERTIQA_SCHEME];
        foreach ($updates as $key => $value) {
            if (!isset($map[$key])) continue;
            $column = $map[$key];
            $sets[] = $column . ' = :' . $column;
            $params[$column] = $value;
        }
        if ($sets === []) return;
        $sets[] = 'updated_by_user_id = :updated_by';
        $params['updated_by'] = (int) ($actor['id'] ?? 0) ?: null;
        $sql = 'UPDATE otp_providers SET ' . implode(', ', $sets) . ' WHERE api_scheme = :scheme';
        if ($channel !== null) {
            $sql .= ' AND provider_type = :channel';
            $params['channel'] = $channel;
        }
        $this->database->pdo()->prepare($sql)->execute($params);
    }

    /** @return list<array<string,mixed>> */
    private function ertiqasoftRows(): array
    {
        $statement = $this->database->pdo()->prepare('SELECT * FROM otp_providers WHERE api_scheme = :s ORDER BY (provider_type = \'whatsapp\') DESC, id');
        $statement->execute(['s' => self::ERTIQA_SCHEME]);
        return $statement->fetchAll();
    }

    /** @return array<string,mixed>|null */
    private function ertiqasoftRow(?string $channel = null): ?array
    {
        $sql = 'SELECT * FROM otp_providers WHERE api_scheme = :s' . ($channel !== null ? ' AND provider_type = :t' : '') . ' ORDER BY (provider_type = \'whatsapp\') DESC, id LIMIT 1';
        $params = ['s' => self::ERTIQA_SCHEME];
        if ($channel !== null) $params['t'] = $channel;
        return $this->one($this->database->pdo(), $sql, $params);
    }

    private function ertiqasoftClient(?array $row = null, ?callable $transport = null): ErtiqaSoftClient
    {
        $base = trim((string) ($row['api_url'] ?? ''));
        $timeout = max(5, min(60, (int) ($row['connection_timeout'] ?? 20)));
        return new ErtiqaSoftClient($base !== '' ? $base : ErtiqaSoftClient::DEFAULT_BASE_URL, $timeout, $transport);
    }

    /** @param array<string,mixed>|null $row */
    private function ertiqasoftAuthenticated(?array $row): bool
    {
        return $row !== null && strtolower(trim((string) ($row['ertiqasoft_auth_state'] ?? ''))) === 'authenticated';
    }

    /** @param array<string,mixed>|null $row @return array<string,mixed> */
    private function ertiqasoftView(?array $row): array
    {
        if ($row === null) {
            return [
                'provider_id' => 0, 'provider_type' => '', 'name' => 'Ertiqa Soft', 'username' => '', 'device_id' => '',
                'base_url' => ErtiqaSoftClient::DEFAULT_BASE_URL, 'connection_timeout' => 20, 'has_password' => false, 'has_token' => false,
                'auth_state' => '', 'auth_state_label' => $this->authStateLabel(''), 'authenticated' => false,
                'whatsapp_linked' => 0, 'sms_balance' => '', 'subscription' => '',
                'instance_id' => null,
                'last_check_at' => '', 'last_test_at' => '', 'is_enabled' => 0, 'is_default' => 0, 'sort_order' => 0, 'configured' => 0,
            ];
        }
        $state = (string) ($row['ertiqasoft_auth_state'] ?? '');
        return [
            'provider_id' => (int) $row['id'],
            'provider_type' => (string) ($row['provider_type'] ?? ''),
            'name' => (string) ($row['name'] ?? 'Ertiqa Soft'),
            'username' => (string) ($row['ertiqasoft_username'] ?? ''),
            'device_id' => (string) ($row['ertiqasoft_device_id'] ?? ''),
            'base_url' => trim((string) ($row['api_url'] ?? '')) !== '' ? (string) $row['api_url'] : ErtiqaSoftClient::DEFAULT_BASE_URL,
            'connection_timeout' => max(5, min(60, (int) ($row['connection_timeout'] ?? 20))),
            'has_password' => trim((string) ($row['ertiqasoft_password'] ?? '')) !== '',
            'has_token' => trim((string) ($row['ertiqasoft_token'] ?? '')) !== '',
            'auth_state' => $state,
            'auth_state_label' => $this->authStateLabel($state),
            'authenticated' => $state === 'authenticated',
            'whatsapp_linked' => (int) ($row['ertiqasoft_whatsapp_linked'] ?? 0),
            'sms_balance' => (string) ($row['ertiqasoft_sms_balance'] ?? ''),
            'subscription' => (string) ($row['ertiqasoft_subscription'] ?? ''),
            'instance_id' => $this->intOrNull($row['ertiqasoft_instance_id'] ?? null),
            'last_check_at' => (string) ($row['ertiqasoft_last_check_at'] ?? ''),
            'last_test_at' => (string) ($row['ertiqasoft_last_test_at'] ?? ''),
            'is_enabled' => (int) ($row['is_enabled'] ?? 0),
            'is_default' => (int) ($row['is_default'] ?? 0),
            'sort_order' => (int) ($row['sort_order'] ?? 0),
            'configured' => $this->providerReady($row) ? 1 : 0,
        ];
    }

    private function authStateLabel(string $state): string
    {
        return [
            '' => 'غير مسجّل الدخول',
            'unauthenticated' => 'غير مصادق',
            'pending_password' => 'بانتظار تعيين كلمة مرور جديدة',
            'pending_verification' => 'بانتظار رمز التحقق من المزود',
            'authenticated' => 'مصادق بنجاح',
        ][strtolower(trim($state))] ?? $state;
    }

    private function authStateMessage(string $state): string
    {
        return match ($state) {
            'authenticated' => 'تم تسجيل الدخول والمصادقة بنجاح.',
            'pending_password' => 'يتطلب المزود تعيين كلمة مرور جديدة للمتابعة.',
            'pending_verification' => 'يتطلب المزود إدخال رمز التحقق المرسل إليك.',
            default => 'تم الاتصال بالمزود لكن حالة المصادقة غير مؤكدة.',
        };
    }

    private function intOrNull(mixed $value): ?int
    {
        if ($value === null || $value === '' || !is_numeric($value)) return null;
        return max(0, (int) $value);
    }

    /** @param array<string,mixed>|null $row */
    private function logProviderEvent(?array $row, string $channel, string $action, ?string $destination, string $status, ?int $httpStatus, ?string $message, ?int $actorId = null): void
    {
        try {
            $this->database->pdo()->prepare('INSERT INTO otp_provider_logs (provider_id, provider_name, channel, action, destination, status, http_status, message, created_by_user_id) VALUES (:provider_id, :provider_name, :channel, :action, :destination, :status, :http_status, :message, :created_by_user_id)')->execute([
                'provider_id' => $row !== null ? (int) $row['id'] : null,
                'provider_name' => $row !== null ? mb_substr((string) ($row['name'] ?? ''), 0, 160) : null,
                'channel' => mb_substr($channel, 0, 20),
                'action' => mb_substr($action, 0, 60),
                'destination' => $destination !== null ? mb_substr($destination, 0, 190) : null,
                'status' => mb_substr($status, 0, 20),
                'http_status' => $httpStatus,
                'message' => $message !== null ? mb_substr($message, 0, 500) : null,
                'created_by_user_id' => $actorId,
            ]);
        } catch (\Throwable) { /* لا نُفشل العملية بسبب فشل كتابة السجل. */
        }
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
        if (strtolower((string) ($row['api_scheme'] ?? '')) === self::ERTIQA_SCHEME) return $this->ertiqasoftTestProviderRow($row);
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

    /**
     * اختبار اتصال مزوّد Ertiqa Soft من بطاقة المزوّد داخل اللوحة.
     * يعتمد على البيانات المحفوظة (اسم المستخدم + كلمة المرور) ويعيد نتيجة تسجيل الدخول.
     *
     * @param array<string,mixed> $row @return array<string,mixed>
     */
    private function ertiqasoftTestProviderRow(array $row): array
    {
        $username = trim((string) ($row['ertiqasoft_username'] ?? ''));
        $password = $this->decryptSecret((string) ($row['ertiqasoft_password'] ?? ''));
        if ($username === '' || $password === '') {
            return ['ok' => false, 'message' => 'لم تُحفظ بيانات دخول Ertiqa Soft بعد؛ احفظ اسم المستخدم وكلمة المرور ثم أعد الاختبار.'];
        }
        $result = $this->ertiqasoftPerformLogin($row, $username, $password, ['id' => (int) ($row['updated_by_user_id'] ?? 0)], false);
        $authenticated = (bool) ($result['authenticated'] ?? false);
        $message = (string) ($result['message'] ?? '');
        // رسائل المزوّد بالإنكليزية؛ نعرّب أشهر أخطاء تسجيل الدخول لتكون واضحة للمستخدم.
        if (!$authenticated && str_contains($message, 'UserName Or Password Invalid')) {
            $message = 'اسم المستخدم أو كلمة المرور غير صحيحة لدى المزوّد؛ حدّث البيانات المحفوظة ثم أعد الاختبار.';
        }
        return [
            'ok' => $authenticated,
            'http_status' => (int) ($result['http'] ?? 0),
            'auth_state' => (string) ($result['auth_state'] ?? ''),
            'auth_state_label' => (string) ($result['auth_state_label'] ?? ''),
            'message' => $message,
        ];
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
        $isErtiqasoft = strtolower(trim((string) ($row['api_scheme'] ?? ''))) === self::ERTIQA_SCHEME;
        $view['is_ertiqasoft'] = $isErtiqasoft;
        if ($isErtiqasoft) {
            // سرّ Ertiqa محفوظ في ertiqasoft_password/Token، فنُعرّض العلمين ليُعرضا في بطاقة المزوّد بدل api_key.
            $view['ertiqasoft_authenticated'] = strtolower(trim((string) ($row['ertiqasoft_auth_state'] ?? ''))) === 'authenticated';
            $view['has_ertiqasoft_password'] = trim((string) ($row['ertiqasoft_password'] ?? '')) !== '';
        }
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
        // مزوّد Ertiqa Soft يخزّن السر في ertiqasoft_password/Token لا في api_key، ولكل قناة شرط جهوزية خاص.
        if (strtolower(trim((string) ($row['api_scheme'] ?? ''))) === self::ERTIQA_SCHEME) {
            return $this->ertiqasoftProviderReady($row, $type);
        }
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
            'id' => (int) ($row['id'] ?? 0),
            'name' => (string) ($row['name'] ?? ''),
            'connection_timeout' => (int) ($row['connection_timeout'] ?? 15),
            'http_method' => (string) ($row['http_method'] ?? 'POST'),
            'auth_type' => (string) ($row['auth_type'] ?? ''),
            'api_scheme' => strtolower(trim((string) ($row['api_scheme'] ?? ''))),
            'ertiqasoft_auth_state' => strtolower(trim((string) ($row['ertiqasoft_auth_state'] ?? ''))),
            'ertiqasoft_whatsapp_linked' => (int) ($row['ertiqasoft_whatsapp_linked'] ?? 0),
            'ertiqasoft_token' => (string) ($row['ertiqasoft_token'] ?? ''),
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
        $settingColumns = [
            'lockout_minutes SMALLINT UNSIGNED NOT NULL DEFAULT 15',
            "default_channel VARCHAR(20) NOT NULL DEFAULT ''",
            "sender_name VARCHAR(180) NOT NULL DEFAULT ''",
            "brand_color VARCHAR(20) NOT NULL DEFAULT ''",
            'email_template_enabled TINYINT(1) NOT NULL DEFAULT 1',
            "email_template_style VARCHAR(30) NOT NULL DEFAULT 'brand'",
            "email_template_subject VARCHAR(200) NOT NULL DEFAULT ''",
            "email_template_heading VARCHAR(200) NOT NULL DEFAULT ''",
            "email_template_intro VARCHAR(600) NOT NULL DEFAULT ''",
            "email_template_footer VARCHAR(600) NOT NULL DEFAULT ''",
            'whatsapp_template_enabled TINYINT(1) NOT NULL DEFAULT 1',
            'whatsapp_template_body TEXT NULL',
        ];
        foreach ($settingColumns as $columnDefinition) {
            try {
                $pdo->exec('ALTER TABLE otp_settings ADD COLUMN ' . $columnDefinition);
            } catch (\Throwable) { /* Column already exists on updated installations. */
            }
        }
        $pdo->exec("CREATE TABLE IF NOT EXISTS otp_providers (id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY, provider_type ENUM('email','sms','whatsapp') NOT NULL, name VARCHAR(160) NOT NULL, is_enabled TINYINT(1) NOT NULL DEFAULT 0, is_default TINYINT(1) NOT NULL DEFAULT 0, sort_order SMALLINT UNSIGNED NOT NULL DEFAULT 0, connection_timeout TINYINT UNSIGNED NOT NULL DEFAULT 15, http_method VARCHAR(10) NOT NULL DEFAULT 'POST', auth_type VARCHAR(40) NULL, api_scheme VARCHAR(40) NULL, api_url VARCHAR(500) NULL, smtp_host VARCHAR(255) NULL, smtp_port SMALLINT UNSIGNED NOT NULL DEFAULT 587, smtp_username VARCHAR(255) NULL, smtp_password TEXT NULL, from_email VARCHAR(190) NULL, from_name VARCHAR(180) NULL, smtp_encryption ENUM('none','tls','ssl') NOT NULL DEFAULT 'tls', sms_provider VARCHAR(120) NULL, sender_id VARCHAR(120) NULL, api_key TEXT NULL, api_secret TEXT NULL, whatsapp_phone_number_id VARCHAR(180) NULL, whatsapp_business_account_id VARCHAR(180) NULL, access_token TEXT NULL, app_secret TEXT NULL, template_name VARCHAR(180) NULL, language_code VARCHAR(40) NULL, countries_json TEXT NULL, updated_by_user_id BIGINT UNSIGNED NULL, created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP, updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP, KEY idx_otp_providers_type (provider_type, is_default, sort_order), CONSTRAINT fk_otp_providers_user FOREIGN KEY (updated_by_user_id) REFERENCES users(id) ON DELETE SET NULL) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci");
        // أعمدة تكامل Ertiqa Soft على جدول المزودين (تُضاف مرة واحدة لكل تثبيت).
        $providerColumns = [
            'ertiqasoft_username VARCHAR(190) NULL',
            'ertiqasoft_device_id VARCHAR(190) NULL',
            'ertiqasoft_password TEXT NULL',
            'ertiqasoft_token TEXT NULL',
            "ertiqasoft_auth_state VARCHAR(40) NOT NULL DEFAULT ''",
            'ertiqasoft_whatsapp_linked TINYINT(1) NOT NULL DEFAULT 0',
            'ertiqasoft_sms_balance VARCHAR(60) NULL',
            'ertiqasoft_subscription VARCHAR(160) NULL',
            'ertiqasoft_instance_id BIGINT UNSIGNED NULL',
            'ertiqasoft_last_check_at DATETIME NULL',
            'ertiqasoft_last_test_at DATETIME NULL',
        ];
        foreach ($providerColumns as $columnDefinition) {
            try {
                $pdo->exec('ALTER TABLE otp_providers ADD COLUMN ' . $columnDefinition);
            } catch (\Throwable) { /* Column already exists on updated installations. */
            }
        }
        // سجل إرسال المزودين (يشمل عمليات Ertiqa Soft) دون تخزين أي رموز أو أسرار.
        $pdo->exec("CREATE TABLE IF NOT EXISTS otp_provider_logs (id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY, provider_id BIGINT UNSIGNED NULL, provider_name VARCHAR(160) NULL, channel VARCHAR(20) NOT NULL, action VARCHAR(60) NOT NULL, destination VARCHAR(190) NULL, status VARCHAR(20) NOT NULL, http_status SMALLINT UNSIGNED NULL, message VARCHAR(500) NULL, created_by_user_id BIGINT UNSIGNED NULL, created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP, KEY idx_otp_provider_logs_provider (provider_id, created_at), KEY idx_otp_provider_logs_channel (channel, created_at), CONSTRAINT fk_otp_provider_logs_provider FOREIGN KEY (provider_id) REFERENCES otp_providers(id) ON DELETE SET NULL, CONSTRAINT fk_otp_provider_logs_user FOREIGN KEY (created_by_user_id) REFERENCES users(id) ON DELETE SET NULL) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci");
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
