<?php
declare(strict_types=1);

namespace App\Includes;

use App\Classes\Database;
use PDO;

/**
 * إعدادات وربط تسجيل الدخول باستخدام Google (OAuth 2.0 / OpenID Connect).
 *
 * - الإعدادات في جدول صف واحد `google_auth_settings` (id=1) بنمط RegistrationSettingsService.
 * - السر (Client Secret) يُشفَّر عبر SecretVault ولا يُعاد إلى المتصفح أبدًا.
 * - المعرّف الثابت للحساب هو `sub` وليس البريد، ويُخزَّن في `user_identities`.
 * - التحقق من رمز التعريف على الخادم عبر GoogleTokenVerifier (توقيع + aud/iss/exp).
 * - لا ينشئ هذا الصنف جلسات بنفسه؛ يعيد `user_id` ليُنشئها Auth عبر نظامه المعتاد.
 */
final class GoogleAuthService
{
    public const PROVIDER = 'google';

    /** الأعمدة المسموح بقراءتها/كتابتها في جدول الإعدادات. */
    private const FIELDS = [
        'enabled', 'registration_enabled', 'auto_link_by_email', 'require_email_verified',
        'otp_for_new_device', 'default_role_code', 'link_locked_message',
        'show_web', 'show_web_login', 'show_web_register', 'show_app', 'button_order',
        'button_text_ar', 'button_text_en',
        'web_client_id', 'android_client_id', 'ios_client_id', 'client_secret_ciphertext',
        'hosted_domain', 'allowed_redirect_uris', 'application_package_name',
        'android_sha1', 'android_sha256',
    ];

    private GoogleTokenVerifier $verifier;

    public function __construct(private Database $database, ?GoogleTokenVerifier $verifier = null)
    {
        $this->verifier = $verifier ?? new GoogleTokenVerifier();
    }

    /** الإعدادات العامة التي تحتاجها واجهة الموقع/التطبيق (بلا أسرار). */
    public function publicSettings(): array
    {
        $row = $this->row();
        $enabled = (int) $row['enabled'] === 1;
        $clientReady = trim((string) ($row['web_client_id'] ?? '')) !== '';
        return [
            'enabled' => $enabled && $clientReady,
            'registration_enabled' => (int) $row['registration_enabled'],
            'button_order' => (int) $row['button_order'],
            'button_text_ar' => (string) ($row['button_text_ar'] ?? 'المتابعة باستخدام Google'),
            'button_text_en' => (string) ($row['button_text_en'] ?? 'Continue with Google'),
            'show_web' => (int) $row['show_web'],
            'show_web_login' => (int) $row['show_web_login'],
            'show_web_register' => (int) $row['show_web_register'],
            'show_app' => (int) $row['show_app'],
            'web_client_id' => (string) ($row['web_client_id'] ?? ''),
            'hosted_domain' => (string) ($row['hosted_domain'] ?? ''),
        ];
    }

    /** هل يجب إلزام OTP عند الدخول من جهاز جديد عبر Google؟ */
    public function otpForNewDevice(): bool
    {
        return (int) $this->row()['otp_for_new_device'] === 1;
    }

    /** الإعدادات الكاملة للوحة التحكم (السر مُقنّع). */
    public function adminSettings(array $actor): array
    {
        $this->assertManage($actor);
        $row = $this->row();
        $secret = SecretVault::decrypt((string) ($row['client_secret_ciphertext'] ?? ''));
        $settings = [];
        foreach (self::FIELDS as $field) {
            if ($field === 'client_secret_ciphertext') {
                continue;
            }
            $settings[$field] = $row[$field] ?? null;
        }
        foreach (['enabled', 'registration_enabled', 'auto_link_by_email', 'require_email_verified', 'otp_for_new_device', 'show_web', 'show_web_login', 'show_web_register', 'show_app'] as $boolField) {
            $settings[$boolField] = (int) ($row[$boolField] ?? 0);
        }
        $settings['button_order'] = (int) ($row['button_order'] ?? 10);
        $settings['has_client_secret'] = $secret !== '';
        $settings['client_secret_masked'] = $secret !== '' ? SecretVault::mask($secret) : '';
        $settings['secret_storage_configured'] = SecretVault::isConfigured();
        $settings['last_test_at'] = $row['last_test_at'] ?? null;
        $settings['last_test_status'] = $row['last_test_status'] ?? null;
        $settings['last_test_message'] = $row['last_test_message'] ?? null;
        $settings['completeness'] = $this->completeness($row);
        return $settings;
    }

    /** تحديث الإعدادات مع تشفير السر عند توفره. */
    public function updateSettings(array $actor, array $input): array
    {
        $this->assertManage($actor);
        $boolKeys = ['enabled', 'registration_enabled', 'auto_link_by_email', 'require_email_verified', 'otp_for_new_device', 'show_web', 'show_web_login', 'show_web_register', 'show_app'];

        $hostedDomain = strtolower(trim((string) ($input['hosted_domain'] ?? '')));
        if ($hostedDomain !== '' && preg_match('/^[a-z0-9.-]+\.[a-z]{2,}$/', $hostedDomain) !== 1) {
            Response::error('نطاق Google (hosted domain) غير صالح. اتركه فارغًا للسماح بكل الحسابات.', 'VALIDATION_ERROR', 422);
        }
        $webClientId = trim((string) ($input['web_client_id'] ?? ''));
        if ($webClientId !== '' && !str_ends_with($webClientId, '.apps.googleusercontent.com')) {
            Response::error('معرّف عميل الويب (Web Client ID) غير صالح.', 'VALIDATION_ERROR', 422);
        }
        $buttonOrder = max(0, min(999, (int) ($input['button_order'] ?? 10)));
        $defaultRole = trim((string) ($input['default_role_code'] ?? 'customer'));
        if ($defaultRole === '') {
            $defaultRole = 'customer';
        }

        $secret = trim((string) ($input['client_secret'] ?? ''));
        $clearSecret = filter_var($input['clear_client_secret'] ?? false, FILTER_VALIDATE_BOOLEAN) === true;
        $secretCiphertext = (string) ($this->row()['client_secret_ciphertext'] ?? '');
        if ($clearSecret) {
            $secretCiphertext = '';
        } elseif ($secret !== '') {
            if (!SecretVault::isConfigured()) {
                Response::error('مفتاح تشفير الخادم غير مهيأ؛ تعذّر حفظ السر.', 'ENCRYPTION_NOT_CONFIGURED', 503);
            }
            $secretCiphertext = SecretVault::encrypt($secret);
        }

        $statement = $this->database->pdo()->prepare(
            'UPDATE google_auth_settings SET
                enabled = :enabled, registration_enabled = :registration_enabled,
                auto_link_by_email = :auto_link_by_email, require_email_verified = :require_email_verified,
                otp_for_new_device = :otp_for_new_device, default_role_code = :default_role_code,
                link_locked_message = :link_locked_message,
                show_web = :show_web, show_web_login = :show_web_login, show_web_register = :show_web_register, show_app = :show_app,
                button_order = :button_order, button_text_ar = :button_text_ar, button_text_en = :button_text_en,
                web_client_id = :web_client_id, android_client_id = :android_client_id, ios_client_id = :ios_client_id,
                client_secret_ciphertext = :client_secret_ciphertext, hosted_domain = :hosted_domain,
                allowed_redirect_uris = :allowed_redirect_uris, application_package_name = :application_package_name,
                android_sha1 = :android_sha1, android_sha256 = :android_sha256, updated_by = :updated_by
             WHERE id = 1'
        );
        $params = [
            'enabled' => $this->flag($input, 'enabled', false),
            'registration_enabled' => $this->flag($input, 'registration_enabled', true),
            'auto_link_by_email' => $this->flag($input, 'auto_link_by_email', true),
            'require_email_verified' => $this->flag($input, 'require_email_verified', true),
            'otp_for_new_device' => $this->flag($input, 'otp_for_new_device', false),
            'default_role_code' => $defaultRole,
            'link_locked_message' => $this->text($input, 'link_locked_message', 255),
            'show_web' => $this->flag($input, 'show_web', true),
            'show_web_login' => $this->flag($input, 'show_web_login', true),
            'show_web_register' => $this->flag($input, 'show_web_register', true),
            'show_app' => $this->flag($input, 'show_app', true),
            'button_order' => $buttonOrder,
            'button_text_ar' => $this->text($input, 'button_text_ar', 80, 'المتابعة باستخدام Google'),
            'button_text_en' => $this->text($input, 'button_text_en', 80, 'Continue with Google'),
            'web_client_id' => $webClientId !== '' ? $webClientId : null,
            'android_client_id' => $this->text($input, 'android_client_id', 255) ?: null,
            'ios_client_id' => $this->text($input, 'ios_client_id', 255) ?: null,
            'client_secret_ciphertext' => $secretCiphertext !== '' ? $secretCiphertext : null,
            'hosted_domain' => $hostedDomain !== '' ? $hostedDomain : null,
            'allowed_redirect_uris' => $this->text($input, 'allowed_redirect_uris', 1000) ?: null,
            'application_package_name' => $this->text($input, 'application_package_name', 190) ?: null,
            'android_sha1' => $this->text($input, 'android_sha1', 120) ?: null,
            'android_sha256' => $this->text($input, 'android_sha256', 120) ?: null,
            'updated_by' => (int) ($actor['id'] ?? 0) ?: null,
        ];
        $statement->execute($params);

        (new AuditLogger($this->database))->log(
            (int) ($actor['id'] ?? 0) ?: null,
            null,
            'google_auth_settings_updated',
            'google_auth_settings',
            1,
            null,
            ['enabled' => $params['enabled'], 'show_web' => $params['show_web'], 'show_app' => $params['show_app'], 'client_secret_changed' => $secret !== '' || $clearSecret]
        );

        return $this->adminSettings($actor);
    }

    /**
     * المصادقة عبر رمز تعريف Google: التحقق ثم إيجاد/ربط/إنشاء الحساب.
     *
     * @return array{user_id:int, created:bool, linked:bool, email:?string, claims:array<string,mixed>}
     */
    public function authenticate(array $input): array
    {
        $settings = $this->row();
        if ((int) $settings['enabled'] !== 1) {
            Response::error('تسجيل الدخول باستخدام Google غير مفعّل حاليًا.', 'GOOGLE_DISABLED', 503);
        }
        $idToken = trim((string) ($input['id_token'] ?? ''));
        if ($idToken === '') {
            Response::error('لم يصل رمز Google (id_token).', 'GOOGLE_TOKEN_MISSING', 422);
        }

        $audiences = array_values(array_filter([
            trim((string) ($settings['web_client_id'] ?? '')),
            trim((string) ($settings['android_client_id'] ?? '')),
            trim((string) ($settings['ios_client_id'] ?? '')),
        ], static fn(string $value): bool => $value !== ''));

        try {
            $claims = $this->verifier->verify($idToken, $audiences, (int) $settings['require_email_verified'] === 1);
        } catch (\RuntimeException $exception) {
            $this->logEvent(null, null, null, 'login', 'failed', $exception->getMessage());
            Response::error('تعذّر التحقق من حساب Google: ' . $exception->getMessage(), 'GOOGLE_TOKEN_INVALID', 401);
        }

        $hostedDomain = trim((string) ($settings['hosted_domain'] ?? ''));
        if ($hostedDomain !== '') {
            $claimDomain = strtolower(trim((string) ($claims['hd'] ?? '')));
            $emailDomain = strtolower((string) substr(strrchr('@' . (string) ($claims['email'] ?? ''), '@') ?: '', 1));
            if ($claimDomain !== $hostedDomain && $emailDomain !== $hostedDomain) {
                Response::error('يُسمح فقط بحسابات Google التابعة للنطاق المحدد.', 'GOOGLE_DOMAIN_RESTRICTED', 403);
            }
        }

        $sub = trim((string) ($claims['sub'] ?? ''));
        $email = strtolower(trim((string) ($claims['email'] ?? '')));
        $result = $this->resolveUser($sub, $email, $claims, $settings);
        $this->logEvent((int) $result['user_id'], $sub, $email !== '' ? $email : null, $result['created'] ? 'register' : 'login', 'success', $result['linked'] ? 'linked_by_email' : null);
        return $result;
    }

    /**
     * التحقق من حساب Google ضمن تدفق «إنشاء حساب جديد» الموحّد:
     * - الحالة 1 (جديد تمامًا): لا ينشئ حسابًا بصمت؛ يُصدر جلسة تحقق مؤقتة صالحة مرة واحدة ويطلب استكمال البيانات.
     * - الحالة 2 (مرتبط مسبقًا بنفس sub): يُعيد mode='login' لتسجيل الدخول وفق السياسات الحالية.
     * - الحالة 3 (البريد مستخدم لحساب آخر): يرفض الربط التلقائي بالبريد وحده ويُرجع 409 GOOGLE_EMAIL_EXISTS_SIGN_IN_TO_LINK.
     *
     * @return array<string,mixed>
     */
    public function verifyForRegistration(array $input): array
    {
        $settings = $this->row();
        if ((int) ($settings['enabled'] ?? 0) !== 1) {
            Response::error('التسجيل باستخدام Google غير مفعّل حاليًا.', 'GOOGLE_DISABLED', 503);
        }
        $loginSettings = new LoginSettingsService($this->database);
        if (!$loginSettings->isRegistrationMethodEnabled('google') || (int) ($settings['registration_enabled'] ?? 0) !== 1) {
            Response::error('إنشاء حساب جديد عبر Google متوقف حاليًا من إعدادات المنصة.', 'GOOGLE_REGISTRATION_DISABLED', 403);
        }
        $idToken = trim((string) ($input['id_token'] ?? ''));
        if ($idToken === '') {
            Response::error('لم يصل رمز التحقق من Google (id_token).', 'GOOGLE_TOKEN_MISSING', 422);
        }
        $audiences = array_values(array_filter([
            trim((string) ($settings['web_client_id'] ?? '')),
            trim((string) ($settings['android_client_id'] ?? '')),
            trim((string) ($settings['ios_client_id'] ?? '')),
        ], static fn(string $value): bool => $value !== ''));

        try {
            $claims = $this->verifier->verify($idToken, $audiences, (int) ($settings['require_email_verified'] ?? 1) === 1);
        } catch (\RuntimeException $exception) {
            $this->logEvent(null, null, null, 'register', 'failed', $exception->getMessage());
            Response::error('تعذّر التحقق من حساب Google: ' . $exception->getMessage(), 'GOOGLE_TOKEN_INVALID', 401);
        }

        $hostedDomain = trim((string) ($settings['hosted_domain'] ?? ''));
        if ($hostedDomain !== '') {
            $claimDomain = strtolower(trim((string) ($claims['hd'] ?? '')));
            $emailDomain = strtolower((string) substr(strrchr('@' . (string) ($claims['email'] ?? ''), '@') ?: '', 1));
            if ($claimDomain !== $hostedDomain && $emailDomain !== $hostedDomain) {
                Response::error('يُسمح فقط بحسابات Google التابعة للنطاق المحدد.', 'GOOGLE_DOMAIN_RESTRICTED', 403);
            }
        }

        $sub = trim((string) ($claims['sub'] ?? ''));
        $email = strtolower(trim((string) ($claims['email'] ?? '')));
        $emailVerified = $this->claimVerified($claims['email_verified'] ?? false);
        if ($sub === '') {
            Response::error('تعذّر استخراج معرّف Google الثابت (sub).', 'GOOGLE_TOKEN_INVALID', 401);
        }

        $pdo = $this->database->pdo();
        // الحالة 2: حساب Google مرتبط مسبقًا بنفس المعرّف الثابت sub -> دخول مباشر حسب السياسة.
        $identity = $this->identityBySub($sub);
        if (is_array($identity)) {
            $userId = (int) $identity['user_id'];
            $statusStmt = $pdo->prepare('SELECT status FROM users WHERE id = :id LIMIT 1');
            $statusStmt->execute(['id' => $userId]);
            $status = (string) $statusStmt->fetchColumn();
            if ($status !== 'active') {
                $this->logEvent($userId, $sub, $email ?: null, 'login', 'failed', 'account_inactive');
                Response::error('حسابك غير نشط حاليًا. تواصل مع الإدارة.', 'ACCOUNT_INACTIVE', 403);
            }
            $pdo->prepare('UPDATE user_identities SET email = :email, display_name = :name, picture_url = :picture, last_login_at = NOW() WHERE id = :id')
                ->execute([
                    'email' => $this->nullableText($email, 190),
                    'name' => $this->nullableText($claims['name'] ?? null, 190),
                    'picture' => $this->nullableText($claims['picture'] ?? null, 500),
                    'id' => (int) $identity['id'],
                ]);
            $this->logEvent($userId, $sub, $email ?: null, 'login', 'success', 'register_screen_existing_sub');
            return [
                'mode' => 'login',
                'user_id' => $userId,
                'created' => false,
                'email' => $email !== '' ? $email : null,
                'claims' => $claims,
            ];
        }

        // الحالة 3: البريد مستخدم لحساب موجود -> ممنوع الربط التلقائي بالبريد وحده في مسار التسجيل.
        if ($email !== '') {
            $lookup = $pdo->prepare('SELECT id FROM users WHERE LOWER(email) = :email LIMIT 1');
            $lookup->execute(['email' => $email]);
            if ($lookup->fetchColumn()) {
                $this->logEvent(null, $sub, $email, 'register', 'conflict', 'email_exists_manual_link_required');
                Response::error(
                    'هذا البريد الإلكتروني مرتبط بحساب موجود بالفعل. يرجى تسجيل الدخول بحسابك أولًا ثم ربط Google من إعدادات الأمان.',
                    'GOOGLE_EMAIL_EXISTS_SIGN_IN_TO_LINK',
                    409
                );
            }
        }

        // الحالة 1: حساب جديد -> إصدار جلسة تحقق مؤقتة صالحة للاستخدام لمرة واحدة فقط (30 دقيقة).
        $fullName = trim((string) ($claims['name'] ?? ''));
        $picture = $this->nullableText($claims['picture'] ?? null, 500);
        $locale = $this->nullableText($claims['locale'] ?? null, 20);
        $nonce = bin2hex(random_bytes(24));
        $_SESSION['registration_verified'] = [
            'channel' => 'google',
            'destination' => $email,
            'provider_sub' => $sub,
            'email_verified' => $emailVerified ? 1 : 0,
            'full_name' => mb_substr($fullName, 0, 180),
            'picture' => $picture,
            'locale' => $locale,
            'nonce' => $nonce,
            'verified_at' => time(),
        ];
        $this->logEvent(null, $sub, $email ?: null, 'register', 'pending_profile', 'awaiting_completion');
        return [
            'mode' => 'complete_registration',
            'email' => $email !== '' ? $email : null,
            'email_verified' => $emailVerified,
            'full_name' => mb_substr($fullName, 0, 180),
            'picture' => $picture,
            'expires_in' => 1800,
        ];
    }

    /**
     * ربط هوية Google بالحساب الجديد فور إنشائه من شاشة «أكمل بيانات حسابك».
     *
     * @param array<string,mixed> $verifiedSession
     */
    public function completeRegistrationLink(int $userId, array $verifiedSession): void
    {
        $sub = trim((string) ($verifiedSession['provider_sub'] ?? ''));
        if ($userId < 1 || $sub === '') {
            Response::error('بيانات ربط Google غير صالحة.', 'REGISTRATION_VERIFICATION_REQUIRED', 422);
        }
        $existing = $this->identityBySub($sub);
        if (is_array($existing) && (int) $existing['user_id'] !== $userId) {
            Response::error('حساب Google هذا مرتبط بمستخدم آخر بالفعل.', 'GOOGLE_ALREADY_LINKED', 409);
        }
        $claims = [
            'email' => (string) ($verifiedSession['destination'] ?? ''),
            'email_verified' => !empty($verifiedSession['email_verified']),
            'name' => (string) ($verifiedSession['full_name'] ?? ''),
            'picture' => (string) ($verifiedSession['picture'] ?? ''),
            'locale' => (string) ($verifiedSession['locale'] ?? ''),
        ];
        $this->linkIdentity($userId, $sub, $claims, 'google_signup');
        (new AuditLogger($this->database))->log($userId, null, 'customer_registered_google', 'user', $userId, null, ['provider' => self::PROVIDER]);
        $this->logEvent($userId, $sub, $claims['email'] !== '' ? $claims['email'] : null, 'register', 'success', 'completed_profile');
    }

    /** ربط حساب Google بالحساب الحالي (يتطلب جلسة مصادقة). */
    public function linkCurrentUser(array $actor, array $input): array
    {
        $settings = $this->row();
        $userId = (int) ($actor['id'] ?? 0);
        if ($userId < 1) {
            Response::error('جلسة المستخدم غير صالحة.', 'UNAUTHORIZED', 401);
        }
        $idToken = trim((string) ($input['id_token'] ?? ''));
        if ($idToken === '') {
            Response::error('لم يصل رمز Google (id_token).', 'GOOGLE_TOKEN_MISSING', 422);
        }
        $audiences = array_values(array_filter([
            trim((string) ($settings['web_client_id'] ?? '')),
            trim((string) ($settings['android_client_id'] ?? '')),
            trim((string) ($settings['ios_client_id'] ?? '')),
        ], static fn(string $value): bool => $value !== ''));
        try {
            $claims = $this->verifier->verify($idToken, $audiences, (int) $settings['require_email_verified'] === 1);
        } catch (\RuntimeException $exception) {
            Response::error('تعذّر التحقق من حساب Google: ' . $exception->getMessage(), 'GOOGLE_TOKEN_INVALID', 401);
        }
        $sub = trim((string) ($claims['sub'] ?? ''));
        $existing = $this->identityBySub($sub);
        if (is_array($existing) && (int) $existing['user_id'] !== $userId) {
            Response::error('حساب Google هذا مرتبط بمستخدم آخر.', 'GOOGLE_ALREADY_LINKED', 409);
        }
        if ($this->identityByUser($userId) !== null) {
            Response::error('حسابك مرتبط بالفعل بحساب Google. افصل الربط أولًا.', 'GOOGLE_ALREADY_LINKED_SELF', 409);
        }
        $this->linkIdentity($userId, $sub, $claims, 'manual');
        (new AuditLogger($this->database))->log($userId, null, 'google_identity_linked', 'user', $userId, null, ['provider' => self::PROVIDER]);
        return ['linked' => true];
    }

    /** فصل ربط Google عن الحساب الحالي. */
    public function unlinkCurrentUser(array $actor): array
    {
        $userId = (int) ($actor['id'] ?? 0);
        if ($userId < 1) {
            Response::error('جلسة المستخدم غير صالحة.', 'UNAUTHORIZED', 401);
        }
        $identity = $this->identityByUser($userId);
        if ($identity === null) {
            Response::error('لا يوجد ربط Google بهذا الحساب.', 'GOOGLE_NOT_LINKED', 404);
        }
        // منع فقدان الوصول: يجب أن يبقى للحساب بريد موثّق أو كلمة مرور قابلة للاستخدام.
        $hasPassword = (string) $this->database->pdo()->query('SELECT password_hash FROM users WHERE id = ' . $userId)->fetchColumn() !== '';
        if (!$hasPassword) {
            Response::error('لا يمكن فصل الربط لأن الحساب لا يملك كلمة مرور. عيّن كلمة مرور أولًا.', 'GOOGLE_UNLINK_BLOCKED', 409);
        }
        $this->database->pdo()->prepare('DELETE FROM user_identities WHERE user_id = :user_id AND provider = :provider')
            ->execute(['user_id' => $userId, 'provider' => self::PROVIDER]);
        (new AuditLogger($this->database))->log($userId, null, 'google_identity_unlinked', 'user', $userId, ['provider' => self::PROVIDER], null);
        return ['linked' => false];
    }

    /** حالة ربط Google للحساب الحالي لعرضها في الواجهة. */
    public function identityForUser(int $userId): ?array
    {
        return $this->identityByUser($userId);
    }

    /** اختبار فعلي لاتصال الخادم بخدمة مفاتيح Google + تحقق من اكتمال الإعداد. */
    public function testConnection(array $actor): array
    {
        $this->assertManage($actor);
        $row = $this->row();
        $completeness = $this->completeness($row);
        $message = 'تم الاتصال بخدمة مفاتيح Google بنجاح.';
        $status = 'ok';
        try {
            $this->verifier->probe();
        } catch (\Throwable $exception) {
            $status = 'failed';
            $message = 'تعذّر الاتصال بخدمة Google: ' . $exception->getMessage();
        }
        if ($status === 'ok' && !$completeness['ready']) {
            $status = 'incomplete';
            $message = 'الاتصال ناجح لكن الإعداد غير مكتمل: ' . implode('، ', $completeness['missing']) . '.';
        }
        $this->database->pdo()->prepare('UPDATE google_auth_settings SET last_test_at = NOW(), last_test_status = :status, last_test_message = :message WHERE id = 1')
            ->execute(['status' => $status, 'message' => mb_substr($message, 0, 500)]);
        (new AuditLogger($this->database))->log((int) ($actor['id'] ?? 0) ?: null, null, 'google_auth_tested', 'google_auth_settings', 1, null, ['status' => $status]);
        return ['status' => $status, 'message' => $message, 'completeness' => $completeness];
    }

    /** حذف+إدراج هوية Google لمستخدم (المعرّف الثابت sub). */
    private function linkIdentity(int $userId, string $sub, array $claims, string $linkedVia): void
    {
        $pdo = $this->database->pdo();
        $pdo->prepare('DELETE FROM user_identities WHERE provider = :provider AND provider_sub = :sub')->execute(['provider' => self::PROVIDER, 'sub' => $sub]);
        $pdo->prepare(
            'INSERT INTO user_identities (user_id, provider, provider_sub, email, email_verified, display_name, picture_url, locale, linked_via, last_login_at)
             VALUES (:user_id, :provider, :sub, :email, :email_verified, :name, :picture, :locale, :linked_via, NOW())
             ON DUPLICATE KEY UPDATE user_id = VALUES(user_id), email = VALUES(email), email_verified = VALUES(email_verified), display_name = VALUES(display_name), picture_url = VALUES(picture_url), locale = VALUES(locale), last_login_at = NOW()'
        )->execute([
            'user_id' => $userId,
            'provider' => self::PROVIDER,
            'sub' => $sub,
            'email' => $this->nullableText($claims['email'] ?? null, 190),
            'email_verified' => $this->claimVerified($claims['email_verified'] ?? false) ? 1 : 0,
            'name' => $this->nullableText($claims['name'] ?? null, 190),
            'picture' => $this->nullableText($claims['picture'] ?? null, 500),
            'locale' => $this->nullableText($claims['locale'] ?? null, 20),
            'linked_via' => $linkedVia,
        ]);
    }

    /**
     * إيجاد المستخدم المرتبط، أو ربطه بالبريد، أو إنشاء حساب عميل جديد.
     *
     * @param array<string,mixed> $claims
     * @param array<string,mixed> $settings
     * @return array{user_id:int, created:bool, linked:bool, email:?string, claims:array<string,mixed>}
     */
    private function resolveUser(string $sub, string $email, array $claims, array $settings): array
    {
        $pdo = $this->database->pdo();
        $identity = $this->identityBySub($sub);

        if (is_array($identity)) {
            $userId = (int) $identity['user_id'];
            $status = (string) $pdo->query('SELECT status FROM users WHERE id = ' . $userId)->fetchColumn();
            if ($status !== 'active') {
                $this->logEvent($userId, $sub, $email ?: null, 'login', 'failed', 'account_inactive');
                Response::error('حسابك غير نشط حاليًا. تواصل مع الإدارة.', 'ACCOUNT_INACTIVE', 403);
            }
            $pdo->prepare('UPDATE user_identities SET email = :email, display_name = :name, picture_url = :picture, last_login_at = NOW() WHERE id = :id')
                ->execute([
                    'email' => $this->nullableText($email, 190),
                    'name' => $this->nullableText($claims['name'] ?? null, 190),
                    'picture' => $this->nullableText($claims['picture'] ?? null, 500),
                    'id' => (int) $identity['id'],
                ]);
            return ['user_id' => $userId, 'created' => false, 'linked' => false, 'email' => $email ?: null, 'claims' => $claims];
        }

        $emailVerified = $this->claimVerified($claims['email_verified'] ?? false);
        if ((int) $settings['auto_link_by_email'] === 1 && $emailVerified && $email !== '') {
            $lookup = $pdo->prepare('SELECT id, status FROM users WHERE LOWER(email) = :email LIMIT 1');
            $lookup->execute(['email' => $email]);
            $existing = $lookup->fetch();
            if (is_array($existing)) {
                if ((string) $existing['status'] !== 'active') {
                    Response::error('حساب مرتبط بهذا البريد غير نشط. تواصل مع الإدارة.', 'ACCOUNT_INACTIVE', 403);
                }
                $userId = (int) $existing['id'];
                $already = $this->identityByUser($userId);
                if ($already !== null && (string) $already['provider_sub'] !== $sub) {
                    Response::error((string) ($settings['link_locked_message'] ?? '') ?: 'هذا الحساب مرتبط بحساب Google آخر.', 'GOOGLE_LINK_LOCKED', 409);
                }
                $this->linkIdentity($userId, $sub, $claims, 'email');
                (new AuditLogger($this->database))->log($userId, null, 'google_identity_auto_linked', 'user', $userId, null, ['provider' => self::PROVIDER, 'email' => $email]);
                return ['user_id' => $userId, 'created' => false, 'linked' => true, 'email' => $email, 'claims' => $claims];
            }
        }

        if ((int) $settings['registration_enabled'] !== 1) {
            $this->logEvent(null, $sub, $email ?: null, 'register', 'failed', 'registration_disabled');
            Response::error('إنشاء حساب جديد عبر Google غير مفعّل. سجّل بالبريد ثم اربط حسابك من الملف الشخصي.', 'GOOGLE_REGISTRATION_DISABLED', 403);
        }

        return $this->createCustomerFromGoogle($sub, $email, $claims, $settings);
    }

    /**
     * @param array<string,mixed> $claims
     * @param array<string,mixed> $settings
     * @return array{user_id:int, created:bool, linked:bool, email:?string, claims:array<string,mixed>}
     */
    private function createCustomerFromGoogle(string $sub, string $email, array $claims, array $settings): array
    {
        $pdo = $this->database->pdo();
        $emailVerified = $this->claimVerified($claims['email_verified'] ?? false);

        if ($email !== '') {
            $check = $pdo->prepare('SELECT id FROM users WHERE LOWER(email) = :email LIMIT 1');
            $check->execute(['email' => $email]);
            if ($check->fetchColumn()) {
                Response::error('البريد الإلكتروني مسجّل مسبقًا. سجّل الدخول بالبريد ثم اربط حساب Google من الملف الشخصي.', 'DUPLICATE_ACCOUNT', 409);
            }
        }

        $roleCode = (string) ($settings['default_role_code'] ?? 'customer');
        $roleId = (int) $pdo->query('SELECT id FROM roles WHERE code = ' . $pdo->quote($roleCode) . ' LIMIT 1')->fetchColumn();
        if ($roleId < 1) {
            Response::error('دور الحساب الافتراضي غير مهيأ في النظام.', 'SERVER_ERROR', 500);
        }

        $fullName = trim((string) ($claims['name'] ?? ''));
        if ($fullName === '') {
            $fullName = $email !== '' ? (string) strstr($email, '@', true) : 'عميل Google';
        }
        $fullName = Security::cleanText($fullName, 180) ?: 'عميل Google';

        $userId = $this->database->transaction(function (PDO $tx) use ($fullName, $email, $emailVerified, $roleId): int {
            $columns = 'full_name, email, password_hash, status';
            $values = ':full_name, :email, :password_hash, :status';
            $params = [
                'full_name' => $fullName,
                'email' => $email !== '' ? $email : null,
                'password_hash' => password_hash(bin2hex(random_bytes(32)), PASSWORD_DEFAULT),
                'status' => 'active',
            ];
            if ($emailVerified) {
                $columns .= ', email_verified_at';
                $values .= ', NOW()';
            }
            $insert = $tx->prepare("INSERT INTO users ({$columns}) VALUES ({$values})");
            $insert->execute($params);
            $newId = (int) $tx->lastInsertId();
            $tx->prepare('INSERT INTO user_roles (user_id, role_id, company_id) VALUES (:user_id, :role_id, NULL)')->execute(['user_id' => $newId, 'role_id' => $roleId]);

            // تثبيت دور عميل + سجل customers إن توفّر تعيين مدينة/دولة افتراضي.
            $default = $tx->query("SELECT c.id AS city_id, c.country_id FROM cities c INNER JOIN countries co ON co.id = c.country_id WHERE c.is_active = 1 AND co.is_active = 1 ORDER BY c.id LIMIT 1")->fetch();
            if (is_array($default)) {
                $tx->prepare('INSERT INTO customers (user_id, country_id, city_id) VALUES (:user_id, :country_id, :city_id)')
                    ->execute(['user_id' => $newId, 'country_id' => (int) $default['country_id'], 'city_id' => (int) $default['city_id']]);
            }
            return $newId;
        });

        $this->linkIdentity($userId, $sub, $claims, 'google_signup');
        (new AuditLogger($this->database))->log($userId, null, 'customer_registered_google', 'user', $userId, null, ['provider' => self::PROVIDER]);
        (new NotificationService($this->database))->sendToCustomerManagers('عميل جديد', "تم إنشاء حساب عميل عبر Google: {$fullName}.", $userId);

        return ['user_id' => $userId, 'created' => true, 'linked' => false, 'email' => $email ?: null, 'claims' => $claims];
    }

    /** @return array<string,mixed>|null */
    private function identityBySub(string $sub): ?array
    {
        $statement = $this->database->pdo()->prepare('SELECT * FROM user_identities WHERE provider = :provider AND provider_sub = :sub LIMIT 1');
        $statement->execute(['provider' => self::PROVIDER, 'sub' => $sub]);
        $row = $statement->fetch();
        return is_array($row) ? $row : null;
    }

    /** @return array<string,mixed>|null */
    private function identityByUser(int $userId): ?array
    {
        $statement = $this->database->pdo()->prepare('SELECT * FROM user_identities WHERE user_id = :user_id AND provider = :provider LIMIT 1');
        $statement->execute(['user_id' => $userId, 'provider' => self::PROVIDER]);
        $row = $statement->fetch();
        return is_array($row) ? $row : null;
    }

    private function logEvent(?int $userId, ?string $sub, ?string $email, string $event, string $outcome, ?string $reason): void
    {
        try {
            $this->database->pdo()->prepare(
                'INSERT INTO google_login_logs (user_id, provider, provider_sub, email, event, outcome, reason, ip_address, user_agent)
                 VALUES (:user_id, :provider, :sub, :email, :event, :outcome, :reason, :ip, :agent)'
            )->execute([
                'user_id' => $userId,
                'provider' => self::PROVIDER,
                'sub' => $sub,
                'email' => $email,
                'event' => $event,
                'outcome' => $outcome,
                'reason' => $reason !== null ? mb_substr($reason, 0, 255) : null,
                'ip' => mb_substr((string) ($_SERVER['REMOTE_ADDR'] ?? ''), 0, 45),
                'agent' => mb_substr((string) ($_SERVER['HTTP_USER_AGENT'] ?? ''), 0, 255),
            ]);
        } catch (\Throwable) {
            // السجل تشخيصي؛ لا يُفشل عملية الدخول عند تعذّر الكتابة.
        }
    }

    /** @param array<string,mixed> $row @return array{ready:bool,missing:list<string>} */
    private function completeness(array $row): array
    {
        $missing = [];
        if (trim((string) ($row['web_client_id'] ?? '')) === '') {
            $missing[] = 'معرّف عميل الويب (Web Client ID)';
        }
        if (SecretVault::decrypt((string) ($row['client_secret_ciphertext'] ?? '')) === '') {
            $missing[] = 'سر العميل (Client Secret) — مطلوب لتبادل رموز الخادم';
        }
        // الحد الأدنى للتشغيل هو توفّر Web Client ID؛ باقي الحقول تُعرض كتنبيهات فقط.
        $ready = trim((string) ($row['web_client_id'] ?? '')) !== '';
        return ['ready' => $ready, 'missing' => $missing];
    }

    /** @return array<string,mixed> */
    private function row(): array
    {
        $row = $this->database->pdo()->query('SELECT * FROM google_auth_settings WHERE id = 1')->fetch(PDO::FETCH_ASSOC);
        return is_array($row) ? $row : [];
    }

    private function flag(array $input, string $key, bool $default): int
    {
        if (!array_key_exists($key, $input)) {
            return $default ? 1 : 0;
        }
        return filter_var($input[$key], FILTER_VALIDATE_BOOLEAN, FILTER_NULL_ON_FAILURE) === true ? 1 : 0;
    }

    private function text(array $input, string $key, int $max, string $default = ''): string
    {
        $value = trim((string) ($input[$key] ?? ''));
        if ($value === '') {
            $value = $default;
        }
        return mb_substr($value, 0, $max);
    }

    private function nullableText(mixed $value, int $max): ?string
    {
        $value = trim((string) $value);
        return $value === '' ? null : mb_substr($value, 0, $max);
    }

    private function claimVerified(mixed $value): bool
    {
        return $value === true || $value === 'true' || $value === 1 || $value === '1';
    }

    private function assertManage(array $actor): void
    {
        if (!in_array('manage_settings', $actor['permissions'] ?? [], true)
            && !in_array('manage_registration_settings', $actor['permissions'] ?? [], true)
            && !in_array('super_admin', $actor['roles'] ?? [], true)) {
            Response::error('لا تملك صلاحية تعديل إعدادات Google.', 'FORBIDDEN', 403);
        }
    }
}
