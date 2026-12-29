<?php

declare(strict_types=1);

require_once __DIR__ . '/../../includes/bootstrap.php';

// منع إظهار الأخطاء كـ HTML لضمان صحة استجابة JSON
ini_set('display_errors', '0');
error_reporting(E_ALL);
set_exception_handler(function (\Throwable $e) use ($appConfig) {
    error_log(sprintf('Rihla API exception: %s in %s:%d', $e->getMessage(), $e->getFile(), $e->getLine()));
    $isLocal = (string) ($appConfig['environment'] ?? '') === 'local';
    // ملاحظة: هذا المعالج يُعرَّف قبل أسطر use؛ لذا نستخدم الاسم الكامل للصنف (FQCN)
    // لضمان توفر App\Includes\Response أثناء معالجة الاستثناء بدل انهيار المعالج نفسه.
    // أخطاء قاعدة البيانات: ترجَمها إلى رسائل واضحة قابلة للتنفيذ بدل الرسالة العامة.
    if ($e instanceof \PDOException) {
        $sqlState = (string) $e->getCode();
        $raw = $e->getMessage();
        if (str_starts_with($sqlState, '23')) {
            if (stripos($raw, 'Duplicate entry') !== false) {
                \App\Includes\Response::error('البيانات مُسجّلة مسبقًا (قيمة مكرّرة). تحقّق من الحقول الفريدة مثل الرمز أو الكود ثم أعد المحاولة.', 'DUPLICATE_ENTRY', 409, ['hint' => 'استخدم رمزًا مختلفًا أو عدّل السجل القائم بدل إضافة سجل مكرر.']);
            }
            if (stripos($raw, 'foreign key') !== false) {
                \App\Includes\Response::error('لا يمكن إتمام العملية لوجود سجلات مرتبطة بهذا العنصر.', 'DEPENDENCY_EXISTS', 409, ['hint' => 'أزل الارتباطات أو أوقف العنصر بدلًا من حذفه.']);
            }
            \App\Includes\Response::error('البيانات المدخلة تتعارض مع قيود قاعدة البيانات.', 'DATA_INTEGRITY_VIOLATION', 409, ['hint' => 'راجع الحقول المطلوبة والقيم الفريدة ثم أعد المحاولة.']);
        }
        \App\Includes\Response::error('تعذّر تنفيذ العملية على قاعدة البيانات.', 'DATABASE_ERROR', 500, ['hint' => 'تحقّق من اتصال قاعدة البيانات أو بنية الجداول، وإذا تكرّر الخطأ راجع سجل الخادم.']);
    }
    if ($e instanceof \JsonException) {
        \App\Includes\Response::error('تعذّر تحليل بيانات الطلب. تأكّد من إرسال JSON صالح.', 'INVALID_JSON', 400, ['hint' => 'أعد تحميل الصفحة ثم كرّر العملية.']);
    }
    \App\Includes\Response::error(
        $isLocal ? ('خطأ غير متوقع: ' . $e->getMessage()) : 'حدث خطأ غير متوقع في الخادم.',
        'INTERNAL_SERVER_ERROR',
        500,
        $isLocal ? ['hint' => 'راجع سجل الخادم لمعرفة السبب التفصيلي.', 'exception' => get_class($e)] : ['hint' => 'أعد المحاولة، وإذا تكرّر الخطأ أبلغ الدعم الفني.']
    );
});

use App\Includes\Response;
use App\Includes\Security;
use App\Includes\Auth;
use App\Includes\BookingService;
use App\Includes\ReferenceService;
use App\Includes\TenantScope;
use App\Includes\BookingRequestService;
use App\Includes\AgentService;
use App\Includes\DashboardService;
use App\Includes\AdminService;
use App\Includes\ContactService;
use App\Includes\ContactMessageService;
use App\Includes\SiteSettingsService;
use App\Includes\PasswordPolicy;
use App\Includes\TripDisplaySettingsService;
use App\Includes\BankService;
use App\Includes\CompanyFinanceService;
use App\Includes\OtpService;
use App\Includes\PhoneService;
use App\Includes\GoogleAuthService;
use App\Includes\PaymentService;
use App\Includes\LanguageService;
use App\Includes\TranslationAdminService;
use App\Includes\PublicPageSettingsService;
use App\Includes\CmsService;
use App\Includes\CmsMediaService;
use App\Includes\CmsMenuService;
use App\Includes\ContactBranchService;
use App\Includes\CmsSettingsService;
use App\Includes\CmsContentService;
use App\Includes\CmsComponentService;
use App\Includes\CmsSeoAuditService;
use App\Includes\DesignTokenService;
use App\Includes\CompanyGovernanceService;
use App\Includes\RegistrationSettingsService;
use App\Includes\LoginSettingsService;
use App\Includes\VisaTypeService;
use App\Includes\PassportRuleService;
use App\Includes\PassengerFieldService;
use App\Includes\SavedPassengerService;
use App\Includes\SecureDocumentService;
use App\Includes\TrustedDeviceService;
use App\Includes\TicketTemplateService;
use App\Includes\AndroidAppSettingsService;
use App\Includes\AndroidAppVersionService;
use App\Includes\AndroidAppSectionService;
use App\Includes\AndroidErrorReportService;
use App\Includes\AndroidVisualBuilderService;
use App\Includes\TimezoneService;

header('X-Content-Type-Options: nosniff');
header('X-Frame-Options: SAMEORIGIN');
header('Referrer-Policy: strict-origin-when-cross-origin');

$method = strtoupper((string) ($_SERVER['REQUEST_METHOD'] ?? 'GET'));
$route = trim((string) ($_GET['route'] ?? ''), '/');
// فتح نقطة الدخول الأساسية مباشرة يعرض حالة الخدمة بدل رسالة مسار غير موجود.
if ($route === '' && $method === 'GET') {
    $route = 'health';
}
$auth = new Auth($database);

// This endpoint is used by every shell (public and admin). Return it before
// constructing the optional admin/CMS/payment services, some of which perform
// legacy schema checks and can otherwise delay the first paint.
if ($route === 'auth/me' && $method === 'GET') {
    $user = $auth->currentUser();
    if ($user === null) {
        Response::error('يجب تسجيل الدخول أولًا.', 'AUTH_REQUIRED', 401);
    }
    Response::success('تم جلب بيانات الحساب.', ['user' => $user, 'csrf_token' => Security::csrfToken()]);
}

$bookingService = new BookingService($database, (int) ($appConfig['booking_hold_minutes'] ?? 30));
$references = new ReferenceService($database, $bookingService);
$bookingRequests = new BookingRequestService($database, $bookingService);
$agents = new AgentService($database);
$dashboard = new DashboardService($database, $bookingService);
$adminOps = new AdminService($database);
$contacts = new ContactService($database);
$contactMessages = new ContactMessageService($database);
$siteSettings = new SiteSettingsService($database);
$tripDisplaySettings = new TripDisplaySettingsService($database);
$banks = new BankService($database);
$companyFinance = new CompanyFinanceService($database);
$otp = new OtpService($database);
$phoneCatalog = new PhoneService();
$googleAuth = new GoogleAuthService($database);
$payments = new PaymentService($database, $appConfig);
$languageService = $GLOBALS['languageService'] instanceof LanguageService ? $GLOBALS['languageService'] : new LanguageService($database);
$translationAdmin = new TranslationAdminService($database);
$pageSettings = new PublicPageSettingsService($database);
$cms = new CmsService($database);
$cmsMedia = new CmsMediaService($database);
$cmsMenus = new CmsMenuService($database);
$contactBranches = new ContactBranchService($database);
$cmsSettings = new CmsSettingsService($database);
$cmsContent = new CmsContentService($database);
$cmsComponents = new CmsComponentService($database);
$cmsSeoAudit = new CmsSeoAuditService($database, (string) ($appConfig['app_url'] ?? ''));
$companyGovernance = new CompanyGovernanceService($database);
// خدمات التطوير الجديدة (المرحلة 3): حقول المسافرين/التأشيرات/الجواز/التسجيل/الوثائق/الأجهزة/التذاكر/Android.
$registrationSettings = new RegistrationSettingsService($database);
$loginSettings = new LoginSettingsService($database);
$visaTypes = new VisaTypeService($database);
$passportRules = new PassportRuleService($database);
$passengerFields = new PassengerFieldService($database);
$savedPassengers = new SavedPassengerService($database);
$secureDocuments = new SecureDocumentService($database);
$trustedDevices = new TrustedDeviceService($database);
$ticketTemplates = new TicketTemplateService($database);
$androidSettings = new AndroidAppSettingsService($database);
$androidVersions = new AndroidAppVersionService($database);
$androidSections = new AndroidAppSectionService($database);
$androidErrors = new AndroidErrorReportService($database);
$visualBuilder = new AndroidVisualBuilderService($database);
$timezones = new TimezoneService($database);

if ($method === 'OPTIONS') {
    http_response_code(204);
    exit;
}

if ($route === 'language/context' && $method === 'GET') {
    Response::success('تم جلب سياق اللغة.', [
        'language' => $languageService->context(),
        'translations' => $languageService->translationsForClient(),
    ]);
}

if ($route === 'language/set' && $method === 'POST') {
    Security::assertCsrfOrBearer();
    $input = Security::jsonInput();
    $actor = $auth->currentUser();
    try {
        $selected = $languageService->setLanguage((string) ($input['code'] ?? ''), $actor !== null ? (int) $actor['id'] : null);
        Response::success('تم تغيير اللغة.', ['language' => $selected, 'context' => $languageService->context()]);
    } catch (\InvalidArgumentException $exception) {
        Response::error($exception->getMessage(), 'VALIDATION_ERROR', 422);
    }
}

if ($route === 'admin/languages' && $method === 'GET') {
    $auth->requirePermissions(['languages.view']);
    try {
        Response::success('تم جلب اللغات.', ['items' => $translationAdmin->languages()]);
    } catch (\Throwable $exception) {
        Response::error($exception->getMessage(), 'LANGUAGE_SCHEMA_NOT_READY', 503);
    }
}

if ($route === 'admin/languages' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['languages.create']);
    try {
        Response::success('تمت إضافة اللغة.', ['language' => $translationAdmin->createLanguage(Security::jsonInput())], 201);
    } catch (\InvalidArgumentException $exception) {
        Response::error($exception->getMessage(), 'VALIDATION_ERROR', 422);
    } catch (\PDOException $exception) {
        Response::error('تعذر حفظ اللغة؛ قد يكون الكود مستخدمًا.', 'LANGUAGE_CONFLICT', 409);
    }
}

if (preg_match('#^admin/languages/(\d+)$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['languages.update']);
    try {
        Response::success('تم تعديل اللغة.', ['language' => $translationAdmin->updateLanguage((int) $matches[1], Security::jsonInput())]);
    } catch (\InvalidArgumentException $exception) {
        Response::error($exception->getMessage(), 'VALIDATION_ERROR', 422);
    } catch (\PDOException $exception) {
        Response::error('تعذر حفظ اللغة؛ قد يكون الكود مستخدمًا.', 'LANGUAGE_CONFLICT', 409);
    }
}

if ($route === 'admin/translations' && $method === 'GET') {
    $auth->requirePermissions(['translations.view']);
    try {
        Response::success('تم جلب الترجمة المركزية.', $translationAdmin->translationCatalog((string) ($_GET['search'] ?? ''), (int) ($_GET['limit'] ?? 250)));
    } catch (\Throwable $exception) {
        Response::error($exception->getMessage(), 'LANGUAGE_SCHEMA_NOT_READY', 503);
    }
}

if ($route === 'admin/translations' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['translations.update']);
    try {
        Response::success('تم إنشاء مفتاح الترجمة.', ['item' => $translationAdmin->createTranslationKey(Security::jsonInput(), (int) $actor['id'])], 201);
    } catch (\InvalidArgumentException $exception) {
        Response::error($exception->getMessage(), 'VALIDATION_ERROR', 422);
    } catch (\PDOException $exception) {
        Response::error('تعذر إنشاء مفتاح الترجمة؛ قد يكون المفتاح مستخدمًا.', 'TRANSLATION_CONFLICT', 409);
    }
}
if (preg_match('#^admin/translations/(\d+)$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['translations.update']);
    $input = Security::jsonInput();
    try {
        Response::success('تم حفظ الترجمة.', ['translation' => $translationAdmin->updateTranslation((int) $matches[1], (int) ($input['language_id'] ?? 0), (string) ($input['value'] ?? ''), (int) $actor['id'])]);
    } catch (\InvalidArgumentException $exception) {
        Response::error($exception->getMessage(), 'VALIDATION_ERROR', 422);
    }
}

if ($route === 'health' && $method === 'GET') {
    Response::success('خدمة واجهة البرمجة تعمل.', [
        'service' => 'bus-booking-api',
        'version' => 'v1',
        'csrf_token' => Security::csrfToken(),
    ]);
}

if ($route === 'auth/otp/channels' && $method === 'GET') {
    $email = trim((string) ($_GET['email'] ?? ''));
    $phone = trim((string) ($_GET['phone'] ?? ''));
    Response::success('تم جلب قنوات التحقق المتاحة.', ['settings' => $otp->publicSettings(), 'channels' => $otp->availableChannels($email !== '' ? $email : null, $phone !== '' ? $phone : null)]);
}

if ($route === 'auth/otp/registration/request' && $method === 'POST') {
    Security::assertCsrf();
    Response::success('تم إرسال رمز التحقق.', $otp->startRegistration(Security::jsonInput()), 202);
}

if ($route === 'auth/otp/login/request' && $method === 'POST') {
    Security::assertCsrf();
    Response::success('تم إرسال رمز التحقق.', $otp->startLogin(Security::jsonInput()), 202);
}

if ($route === 'auth/otp/password-reset/request' && $method === 'POST') {
    Security::assertCsrf();
    Response::success('تم تجهيز رمز استعادة كلمة المرور.', $otp->startPasswordReset(Security::jsonInput()), 202);
}

if ($route === 'auth/otp/verify' && $method === 'POST') {
    Security::assertCsrf();
    $result = $otp->verify(Security::jsonInput(), $auth);
    $csrfToken = Security::csrfToken();
    session_write_close();
    Response::success('تم التحقق بنجاح.', [...$result, 'csrf_token' => $csrfToken]);
}

if ($route === 'auth/password/reset' && $method === 'POST') {
    Security::assertCsrf();
    Response::success('تم تغيير كلمة المرور بنجاح.', $otp->completePasswordReset(Security::jsonInput()));
}

if ($route === 'auth/otp/resend' && $method === 'POST') {
    Security::assertCsrf();
    Response::success('تمت إعادة إرسال رمز التحقق.', $otp->resend(Security::jsonInput()), 202);
}

if ($route === 'auth/otp/status' && $method === 'GET') {
    Response::success('تم جلب حالة التحقق.', $otp->status((string) ($_GET['challenge_id'] ?? '')));
}

if ($route === 'auth/register' && $method === 'POST') {
    Security::assertCsrf();
    $input = Security::jsonInput();
    if ((int) ($otp->publicSettings()['enabled'] ?? 0) === 1) {
        Response::success('تم تجهيز طلب التسجيل وإرسال رمز التحقق.', $otp->startRegistration($input), 202);
    }
    $user = $auth->registerCustomer($input);
    $csrfToken = Security::csrfToken();
    session_write_close();
    Response::success('تم إنشاء حساب العميل وتسجيل الدخول بنجاح.', ['user' => $user, 'csrf_token' => $csrfToken], 201);
}

// ===================== التسجيل بالتحقق أولًا: إثبات ملكية البريد/الهاتف ثم استكمال البيانات =====================
if ($route === 'auth/registration/identity' && $method === 'POST') {
    Security::assertCsrf();
    Response::success('تم إرسال رمز التحقق.', $otp->startRegistrationIdentity(Security::jsonInput()), 202);
}

if ($route === 'auth/registration/complete' && $method === 'POST') {
    Security::assertCsrf();
    $input = Security::jsonInput();
    $requestedMethod = strtolower(trim((string) ($input['method'] ?? '')));
    $otpEnabled = (int) ($otp->publicSettings()['enabled'] ?? 0) === 1;
    $sessionHasVerified = is_array($_SESSION['registration_verified'] ?? null);
    $verified = [];
    $verifiedChannel = '';

    if ($requestedMethod === 'google' || ($sessionHasVerified && (string) ($_SESSION['registration_verified']['channel'] ?? '') === 'google')) {
        $verified = $otp->consumeRegistrationVerification($input, false);
        $verifiedChannel = 'google';
        if (!$loginSettings->isRegistrationMethodEnabled('google')) {
            Response::error('إنشاء حساب جديد عبر Google متوقف حاليًا من إعدادات المنصة.', 'GOOGLE_REGISTRATION_DISABLED', 403);
        }
        $input['email'] = (string) ($verified['destination'] ?? '');
    } else {
        $resolvedMethod = $requestedMethod === 'phone' ? 'phone' : ($requestedMethod === 'email' ? 'email' : (trim((string) ($input['email'] ?? '')) === '' ? 'phone' : 'email'));
        if (!$loginSettings->isRegistrationMethodEnabled($resolvedMethod)) {
            $label = $resolvedMethod === 'email' ? 'البريد الإلكتروني' : 'رقم الهاتف';
            Response::error("التسجيل باستخدام {$label} متوقف حاليًا من إعدادات المنصة.", 'METHOD_REGISTRATION_DISABLED', 403);
        }
        $methodOtpRequired = $otpEnabled && $loginSettings->isRegistrationOtpEnabled($resolvedMethod);
        if ($methodOtpRequired || $sessionHasVerified) {
            $verified = $otp->consumeRegistrationVerification($input, false);
            $verifiedChannel = (string) ($verified['channel'] ?? '');
            if ($verifiedChannel === 'email') {
                $input['email'] = (string) ($verified['destination'] ?? $input['email'] ?? '');
            } elseif (in_array($verifiedChannel, ['phone', 'whatsapp', 'sms'], true)) {
                $input['phone'] = (string) ($verified['destination'] ?? $input['phone'] ?? '');
                $input['email'] = '';
            }
        }
    }

    $user = $auth->registerCustomer($input);
    $otp->clearRegistrationVerification();

    if ($verifiedChannel === 'google') {
        $googleAuth->completeRegistrationLink((int) $user['id'], $verified);
        if (!empty($verified['email_verified'])) {
            $auth->markChannelVerified((int) $user['id'], 'google');
        }
        $user = $auth->currentUser() ?? $user;
    } elseif ($verifiedChannel !== '' && empty($verified['otp_skipped'])) {
        $auth->markChannelVerified((int) $user['id'], $verifiedChannel);
        $user = $auth->currentUser() ?? $user;
    }

    $csrfToken = Security::csrfToken();
    session_write_close();
    Response::success('تم إنشاء حساب العميل وتسجيل الدخول بنجاح.', ['user' => $user, 'csrf_token' => $csrfToken], 201);
}

if ($route === 'auth/login' && $method === 'POST') {
    Security::assertCsrf();
    $input = Security::jsonInput();
    if ((int) ($otp->publicSettings()['enabled'] ?? 0) === 1 && !empty($input['otp_mode'])) {
        $login = $auth->login($input);
        if (!empty($login['otp_required'])) {
            Response::success('تم تجهيز طلب الدخول وإرسال رمز التحقق.', $otp->startLogin($input), 202);
        }
        $csrfToken = Security::csrfToken();
        session_write_close();
        Response::success('تم تسجيل الدخول بنجاح.', ['user' => $login, 'csrf_token' => $csrfToken]);
    }
    $user = $auth->login($input);
    $csrfToken = Security::csrfToken();
    session_write_close();
    Response::success('تم تسجيل الدخول بنجاح.', ['user' => $user, 'csrf_token' => $csrfToken]);
}

// ===================== تسجيل الدخول باستخدام Google (OAuth 2.0 / OIDC) =====================
if ($route === 'auth/google/settings' && $method === 'GET') {
    Response::success('تم جلب إعدادات تسجيل الدخول باستخدام Google.', ['settings' => $googleAuth->publicSettings()]);
}

if ($route === 'auth/google/register' && $method === 'POST') {
    Security::assertCsrf();
    $input = Security::jsonInput();
    $result = $googleAuth->verifyForRegistration($input);
    if (($result['mode'] ?? '') === 'login') {
        $userId = (int) $result['user_id'];
        $otpEnabled = (int) ($otp->publicSettings()['enabled'] ?? 0) === 1;
        if ($otpEnabled && $googleAuth->otpForNewDevice() && !$auth->isCurrentDeviceTrusted($userId)) {
            $challenge = $otp->startLoginChallengeForUser($userId, $input['channel'] ?? null);
            Response::success('تم التحقق من حساب Google. أكمل التحقق برمز إضافي لهذا الجهاز الجديد.', ['mode' => 'otp_required', 'otp_required' => true, 'created' => false, ...$challenge], 202);
        }
        $user = $auth->loginVerifiedUser($userId, 'user_logged_in_google');
        $csrfToken = Security::csrfToken();
        session_write_close();
        Response::success('تم تسجيل الدخول بحساب Google المرتبط مسبقًا.', ['mode' => 'login', 'user' => $user, 'created' => false, 'csrf_token' => $csrfToken]);
    }
    $csrfToken = Security::csrfToken();
    session_write_close();
    Response::success('تم التحقق من حساب Google. أكمل بيانات حسابك للمتابعة.', [...$result, 'csrf_token' => $csrfToken], 200);
}

if ($route === 'auth/google/login' && $method === 'POST') {
    Security::assertCsrf();
    $input = Security::jsonInput();
    $result = $googleAuth->authenticate($input);
    $userId = (int) $result['user_id'];
    $otpEnabled = (int) ($otp->publicSettings()['enabled'] ?? 0) === 1;
    if ($otpEnabled && $googleAuth->otpForNewDevice() && !$auth->isCurrentDeviceTrusted($userId)) {
        $challenge = $otp->startLoginChallengeForUser($userId, $input['channel'] ?? null);
        Response::success('تم التحقق من حساب Google. أكمل التحقق برمز إضافي لهذا الجهاز الجديد.', ['otp_required' => true, 'created' => $result['created'], ...$challenge], 202);
    }
    $user = $auth->loginVerifiedUser($userId, 'user_logged_in_google');
    $csrfToken = Security::csrfToken();
    session_write_close();
    Response::success('تم تسجيل الدخول باستخدام Google بنجاح.', ['user' => $user, 'created' => $result['created'], 'csrf_token' => $csrfToken]);
}

if ($route === 'auth/google/status' && $method === 'GET') {
    $actor = $auth->requireUser();
    $identity = $googleAuth->identityForUser((int) $actor['id']);
    Response::success('تم جلب حالة ربط Google.', [
        'linked' => $identity !== null,
        'settings' => $googleAuth->publicSettings(),
        'identity' => $identity === null ? null : [
            'email' => $identity['email'],
            'display_name' => $identity['display_name'],
            'linked_via' => $identity['linked_via'],
            'last_login_at' => $identity['last_login_at'],
        ],
    ]);
}

if ($route === 'auth/google/link' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    Response::success('تم ربط حساب Google بحسابك.', $googleAuth->linkCurrentUser($actor, Security::jsonInput()));
}

if ($route === 'auth/google/link' && $method === 'DELETE') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    Response::success('تم فصل ربط حساب Google.', $googleAuth->unlinkCurrentUser($actor));
}

if ($route === 'admin/google-settings' && $method === 'GET') {
    $actor = $auth->requirePermissions(['manage_settings']);
    Response::success('تم جلب إعدادات Google.', ['settings' => $googleAuth->adminSettings($actor)]);
}

if ($route === 'admin/google-settings' && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_settings']);
    Response::success('تم حفظ إعدادات Google.', ['settings' => $googleAuth->updateSettings($actor, Security::jsonInput())]);
}

if ($route === 'admin/google-settings/test' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_settings']);
    Response::success('تم تنفيذ اختبار اتصال Google.', $googleAuth->testConnection($actor));
}

if ($route === 'admin/otp-settings' && $method === 'GET') {
    $auth->requirePermissions(['manage_settings']);
    Response::success('تم جلب إعدادات OTP.', $otp->adminSettings());
}

if ($route === 'admin/otp-settings' && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_settings']);
    Response::success('تم حفظ إعدادات OTP.', $otp->updateSettings(Security::jsonInput(), $actor));
}

if ($route === 'admin/otp-template/preview' && $method === 'POST') {
    Security::assertCsrf();
    $auth->requirePermissions(['manage_settings']);
    Response::success('تم توليد معاينة القالب.', $otp->previewTemplate(Security::jsonInput()));
}

if ($route === 'admin/otp-logs' && $method === 'GET') {
    $auth->requirePermissions(['manage_settings']);
    Response::success('تم جلب سجل OTP.', $otp->logs((int) ($_GET['limit'] ?? 50)));
}

if ($route === 'admin/otp-test' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_settings']);
    Response::success('تم تنفيذ اختبار قناة OTP.', $otp->sendTest(Security::jsonInput(), $actor), 202);
}

if ($route === 'admin/otp-providers' && $method === 'GET') {
    $auth->requirePermissions(['manage_settings']);
    Response::success('تم جلب مزودي OTP.', $otp->adminProviders());
}

if ($route === 'admin/otp-providers' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_settings']);
    Response::success('تم إضافة مزود OTP.', $otp->saveProvider(Security::jsonInput(), $actor), 201);
}

if (preg_match('#^admin/otp-providers/(\d+)$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_settings']);
    $input = Security::jsonInput();
    $input['id'] = (int) $matches[1];
    Response::success('تم تحديث مزود OTP.', $otp->saveProvider($input, $actor));
}

if (preg_match('#^admin/otp-providers/(\d+)$#', $route, $matches) === 1 && $method === 'DELETE') {
    Security::assertCsrf();
    $auth->requirePermissions(['manage_settings']);
    Response::success('تم حذف مزود OTP.', $otp->deleteProvider((int) $matches[1]));
}

if (preg_match('#^admin/otp-providers/(\d+)/status$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_settings']);
    $input = Security::jsonInput();
    Response::success('تم تحديث حالة مزود OTP.', $otp->setProviderStatus((int) $matches[1], !empty($input['is_enabled']), $actor));
}

if (preg_match('#^admin/otp-providers/(\d+)/default$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_settings']);
    Response::success('تم تعيين مزود OTP الافتراضي.', $otp->setProviderDefault((int) $matches[1], $actor));
}

if (preg_match('#^admin/otp-providers/(\d+)/test$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrf();
    $auth->requirePermissions(['manage_settings']);
    Response::success('تم اختبار اتصال مزود OTP.', $otp->testProvider((int) $matches[1]));
}

// ===================== تكامل مزوّد Ertiqa Soft (WhatsApp / SMS) =====================
if ($route === 'admin/otp-ertiqasoft' && $method === 'GET') {
    $auth->requirePermissions(['manage_settings']);
    Response::success('تم جلب إعدادات وحالة Ertiqa Soft.', $otp->ertiqasoftSettings());
}

if ($route === 'admin/otp-ertiqasoft/settings' && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_settings']);
    Response::success('تم حفظ إعدادات Ertiqa Soft.', $otp->saveErtiqasoftSettings(Security::jsonInput(), $actor));
}

if ($route === 'admin/otp-ertiqasoft/login' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_settings']);
    Response::success('تم تنفيذ تسجيل الدخول إلى Ertiqa Soft.', $otp->ertiqasoftLogin(Security::jsonInput(), $actor));
}

if ($route === 'admin/otp-ertiqasoft/reset-password' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_settings']);
    Response::success('تم تنفيذ تعيين كلمة المرور لدى Ertiqa Soft.', $otp->ertiqasoftResetPassword(Security::jsonInput(), $actor));
}

if ($route === 'admin/otp-ertiqasoft/authenticator' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_settings']);
    Response::success('تم تنفيذ تأكيد رمز التحقق لدى Ertiqa Soft.', $otp->ertiqasoftAuthenticator(Security::jsonInput(), $actor));
}

if ($route === 'admin/otp-ertiqasoft/test' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_settings']);
    Response::success('تم تنفيذ اختبار الاتصال بمزود Ertiqa Soft.', $otp->ertiqasoftTestConnection(Security::jsonInput(), $actor));
}

if ($route === 'admin/otp-ertiqasoft/whatsapp/status' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_settings']);
    Response::success('تم جلب حالة جلسة واتساب.', $otp->ertiqasoftRefreshWhatsApp(Security::jsonInput(), $actor));
}

if ($route === 'admin/otp-ertiqasoft/whatsapp/groups' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_settings']);
    Response::success('تم جلب مجموعات واتساب.', $otp->ertiqasoftGroups(Security::jsonInput(), $actor));
}

if ($route === 'admin/otp-ertiqasoft/whatsapp/session' && $method === 'DELETE') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_settings']);
    Response::success('تم حذف جلسة واتساب.', $otp->ertiqasoftDeleteSession(Security::jsonInput(), $actor));
}

if ($route === 'admin/otp-ertiqasoft/test-whatsapp' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_settings']);
    Response::success('تم تنفيذ اختبار إرسال واتساب.', $otp->ertiqasoftTestWhatsApp(Security::jsonInput(), $actor), 202);
}

if ($route === 'admin/otp-ertiqasoft/test-sms' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_settings']);
    Response::success('تم تنفيذ اختبار إرسال SMS.', $otp->ertiqasoftTestSms(Security::jsonInput(), $actor), 202);
}

if ($route === 'admin/otp-provider-logs' && $method === 'GET') {
    $auth->requirePermissions(['manage_settings']);
    Response::success('تم جلب سجل إرسال المزودين.', $otp->providerLogs((int) ($_GET['limit'] ?? 50)));
}

if ($route === 'auth/logout' && $method === 'POST') {
    Security::assertCsrfOrBearer();
    $auth->logout();
    Response::success('تم تسجيل الخروج بنجاح.');
}

if ($route === 'auth/me' && $method === 'GET') {
    $user = $auth->requireUser();
    Response::success('تم جلب بيانات المستخدم.', ['user' => $user, 'csrf_token' => Security::csrfToken()]);
}

if ($route === 'auth/me' && $method === 'PUT') {
    Security::assertCsrfOrBearer();
    $actor = $auth->requireUser();
    $user = $auth->updateCurrentUser($actor, Security::jsonInput());
    Response::success('تم تحديث بيانات الحساب.', ['user' => $user, 'csrf_token' => Security::csrfToken()]);
}

if ($route === 'auth/me/verification/request' && $method === 'POST') {
    Security::assertCsrfOrBearer();
    $actor = $auth->requireUser();
    Response::success('تم إرسال رمز التحقق.', $otp->startProfileVerification(Security::jsonInput(), $actor), 202);
}

if ($route === 'auth/me/sessions' && $method === 'GET') {
    $actor = $auth->requireUser();
    Response::success('تم جلب جلسات الحساب.', $auth->sessions($actor, (string) ($_GET['scope'] ?? 'active') !== 'all'));
}

if (preg_match('#^auth/me/sessions/(\d+)/revoke$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrfOrBearer();
    $actor = $auth->requireUser();
    $auth->revokeSession($actor, (int) $matches[1]);
    Response::success('تم إنهاء الجلسة المحددة.');
}

if ($route === 'auth/me/sessions/revoke-others' && $method === 'POST') {
    Security::assertCsrfOrBearer();
    $actor = $auth->requireUser();
    Response::success('تم إنهاء جلسات الأجهزة الأخرى.', ['count' => $auth->revokeOtherSessions($actor)]);
}

if ($route === 'auth/me/activity' && $method === 'GET') {
    $actor = $auth->requireUser();
    Response::success('تم جلب سجل النشاط الأمني.', $auth->activity($actor, $_GET));
}

if ($route === 'admin/security/sessions' && $method === 'GET') {
    $admin = $auth->requirePermissions(['manage_users']);
    Response::success('تم جلب جلسات المستخدم.', $auth->adminSessions($admin, (int) ($_GET['user_id'] ?? 0), (string) ($_GET['scope'] ?? 'active') !== 'all'));
}

if ($route === 'admin/security/overview' && $method === 'GET') {
    $actor = $auth->requirePermissions(['manage_users']);
    $filters = $_GET;
    if (!in_array('super_admin', $actor['roles'] ?? [], true)) {
        // موظف الشركة يرى جلسات شركته فقط، ولا يمكنه تجاوز النطاق عبر تمرير company_id.
        $filters['company_id'] = (int) ($actor['company_id'] ?? 0) ?: null;
    }
    Response::success('تم تحديث لوحة الجلسات النشطة.', $auth->adminSessionOverview($filters));
}

if ($route === 'admin/security/settings' && $method === 'GET') {
    $auth->requirePermissions(['manage_users']);
    Response::success('تم جلب إعدادات الجلسات.', ['settings' => $auth->getSecuritySettings()]);
}

if ($route === 'admin/security/settings' && $method === 'PUT') {
    Security::assertCsrf();
    $admin = $auth->requirePermissions(['manage_users']);
    Response::success('تم حفظ إعدادات الجلسات.', ['settings' => $auth->updateSecuritySettings(Security::jsonInput(), $admin)]);
}

if ($route === 'admin/security/activity' && $method === 'GET') {
    $admin = $auth->requirePermissions(['manage_users']);
    Response::success('تم جلب نشاط المستخدم الأمني.', $auth->adminActivity($admin, (int) ($_GET['user_id'] ?? 0), $_GET));
}

if (preg_match('#^admin/security/users/(\d+)/devices$#', $route, $matches) === 1 && $method === 'GET') {
    $admin = $auth->requirePermissions(['manage_users']);
    Response::success('تم جلب أجهزة المستخدم الموثقة.', $auth->adminUserDevices($admin, (int) $matches[1]));
}

if (preg_match('#^admin/security/users/(\d+)/devices/([a-f0-9]{64})/unblock$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrf();
    $admin = $auth->requirePermissions(['manage_users']);
    $auth->adminUnblockDevice($admin, (int) $matches[1], $matches[2]);
    Response::success('تم إلغاء حظر الجهاز.');
}

if (preg_match('#^admin/security/users/(\d+)/devices/([a-f0-9]{64})/block$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrf();
    $admin = $auth->requirePermissions(['manage_users']);
    $auth->adminBlockDeviceByIdentifier($admin, (int) $matches[1], $matches[2]);
    Response::success('تم حظر الجهاز وإنهاء جلساته الحالية.');
}

if (preg_match('#^admin/security/users/(\d+)/devices/([a-f0-9]{64})/untrust$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrf();
    $admin = $auth->requirePermissions(['manage_users']);
    $auth->adminUntrustDevice($admin, (int) $matches[1], $matches[2]);
    Response::success('تم إلغاء توثيق الجهاز.');
}

if (preg_match('#^admin/security/users/(\d+)/devices/([a-f0-9]{64})$#', $route, $matches) === 1 && $method === 'DELETE') {
    Security::assertCsrf();
    $admin = $auth->requirePermissions(['manage_users']);
    $auth->adminRemoveDevice($admin, (int) $matches[1], $matches[2]);
    Response::success('تم حذف الجهاز وإبطال توثيقه وجلساته.');
}

if (preg_match('#^admin/security/users/(\d+)/devices/([a-f0-9]{64})/revoke-sessions$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrf();
    $admin = $auth->requirePermissions(['manage_users']);
    $auth->adminRevokeDeviceSessions($admin, (int) $matches[1], $matches[2]);
    Response::success('تم إنهاء جميع جلسات هذا الجهاز.');
}

if (preg_match('#^admin/security/users/(\d+)/revoke-all-sessions$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrf();
    $admin = $auth->requirePermissions(['manage_users']);
    $auth->adminRevokeAllUserSessions($admin, (int) $matches[1]);
    Response::success('تم إنهاء جميع جلسات المستخدم.');
}

if (preg_match('#^admin/security/sessions/(\d+)/revoke$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrf();
    $admin = $auth->requirePermissions(['manage_users']);
    $auth->adminRevokeSession($admin, (int) $matches[1]);
    Response::success('تم إنهاء جلسة المستخدم من قبل الإدارة.');
}

if (preg_match('#^admin/security/sessions/(\d+)/block-device$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrf();
    $admin = $auth->requirePermissions(['manage_users']);
    $auth->adminBlockDevice($admin, (int) $matches[1]);
    Response::success('تم حظر الجهاز وإنهاء جلساته الحالية.');
}

if ($route === 'auth/me/customer-profile' && $method === 'GET') {
    $actor = $auth->requireUser();
    Response::success('تم جلب بيانات المسافر المحفوظة.', ['profile' => $auth->customerProfile($actor)]);
}

if ($route === 'auth/me/customer-profile' && $method === 'PUT') {
    Security::assertCsrfOrBearer();
    $actor = $auth->requireUser();
    Response::success('تم حفظ بيانات المسافر لاستخدامها لاحقًا.', ['profile' => $auth->updateCustomerProfile($actor, Security::jsonInput())]);
}

if ($route === 'auth/me/profile-image' && $method === 'POST') {
    Security::assertCsrfOrBearer();
    $actor = $auth->requireUser();
    $media = $auth->uploadProfileImage($actor, $_FILES['file'] ?? []);
    Response::success('تم حفظ صورة المستخدم.', ['media' => $media, 'user' => $auth->currentUser(), 'csrf_token' => Security::csrfToken()]);
}

if ($route === 'auth/token' && $method === 'POST') {
    Security::assertCsrf();
    $user = $auth->requireUser();
    $input = Security::jsonInput();
    $token = $auth->issueApiToken((int) $user['id'], (string) ($input['name'] ?? 'جلسة تطبيق'));
    Response::success('تم إنشاء رمز وصول للتطبيق. احتفظ به في مكان آمن، إذ لن يظهر مجددًا.', $token, 201);
}

if ($route === 'auth/refresh' && $method === 'POST') {
    Security::assertCsrfOrBearer();
    $user = $auth->requireUser();
    Response::success('تم تجديد جلسة الوصول.', ['user' => $user, 'csrf_token' => Security::csrfToken()]);
}

// كتالوج رموز الدول للموقع والتطبيق — مصدره PhoneService (توحيد E.164)، بلا أسرار.
if ($route === 'settings/phone-countries' && $method === 'GET') {
    Response::success('تم جلب رموز الدول للهاتف.', ['items' => $phoneCatalog->countries(), 'default' => PhoneService::DEFAULT_COUNTRY]);
}

if ($route === 'countries' && $method === 'GET') {
    Response::success('تم جلب الدول.', ['items' => $references->countries()]);
}

if ($route === 'currencies' && $method === 'GET') {
    Response::success('تم جلب العملات.', ['items' => $references->currencies()]);
}

if ($route === 'cities' && $method === 'GET') {
    $countryId = filter_var($_GET['country_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
    if ($countryId === false) {
        Response::error('معرّف الدولة مطلوب وصالح.', 'VALIDATION_ERROR', 422);
    }
    Response::success('تم جلب المدن.', ['items' => $references->cities($countryId, (string) ($languageService->context()['code'] ?? 'ar'))]);
}

if ($route === 'stations' && $method === 'GET') {
    $cityId = filter_var($_GET['city_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
    if ($cityId === false) {
        Response::error('معرّف المدينة مطلوب وصالح.', 'VALIDATION_ERROR', 422);
    }
    Response::success('تم جلب المحطات.', ['items' => $references->stations($cityId)]);
}

if ($route === 'companies' && $method === 'GET') {
    Response::success('تم جلب شركات النقل.', ['items' => $references->companies()]);
}

if ($route === 'contact-channels' && $method === 'GET') {
    Response::success('تم جلب قنوات التواصل.', ['items' => $contacts->publicChannels()]);
}

if ($route === 'site-settings' && $method === 'GET') {
    Response::success('تم جلب إعدادات الموقع.', ['settings' => $siteSettings->publicSettings((string) ($languageService->context()['code'] ?? 'ar')), 'pages' => $pageSettings->publicPages()]);
}

if ($route === 'public-page-settings' && $method === 'GET') {
    $key = trim((string) ($_GET['page'] ?? ''));
    $pages = $pageSettings->publicPages();
    Response::success('تم جلب إعداد الصفحة العامة.', ['page' => $pages[$key] ?? null]);
}

if ($route === 'admin/public-page-settings' && $method === 'GET') {
    $actor = $auth->requirePermissions(['manage_settings']);
    Response::success('تم جلب إعدادات الصفحات العامة.', ['pages' => $pageSettings->adminPages($actor)]);
}

if (preg_match('#^admin/public-page-settings/([a-z-]+)$#', $route, $matches) && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_settings']);
    Response::success('تم حفظ إعداد الصفحة العامة.', ['page' => $pageSettings->update($actor, $matches[1], Security::jsonInput())]);
}

if ($route === 'admin/site-settings' && $method === 'GET') {
    $auth->requirePermissions(['manage_settings']);
    Response::success('تم جلب إعدادات الموقع للإدارة.', ['settings' => $siteSettings->publicSettings((string) ($languageService->context()['code'] ?? 'ar'))]);
}

if ($route === 'admin/site-settings' && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_settings']);
    Response::success('تم حفظ إعدادات الموقع.', ['settings' => $siteSettings->update($actor, Security::jsonInput())]);
}

if ($route === 'admin/password-policy' && $method === 'GET') {
    $auth->requirePermissions(['manage_settings']);
    Response::success('تم جلب سياسة كلمة المرور.', ['policy' => PasswordPolicy::settings($database)]);
}

if ($route === 'admin/password-policy' && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_settings']);
    Response::success('تم حفظ سياسة كلمة المرور.', ['policy' => $siteSettings->updatePasswordPolicy($actor, Security::jsonInput())]);
}

// ===================== الإدارة: إعدادات طرق الدخول والتسجيل =====================

if ($route === 'admin/login-settings' && $method === 'GET') {
    $actor = $auth->requireAnyPermissions(['manage_login_settings', 'manage_registration_settings', 'manage_settings']);
    Response::success('تم جلب إعدادات طرق الدخول.', ['settings' => $loginSettings->get($actor)]);
}

if ($route === 'admin/login-settings' && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireAnyPermissions(['manage_login_settings', 'manage_registration_settings', 'manage_settings']);
    Response::success('تم حفظ إعدادات طرق الدخول.', ['settings' => $loginSettings->update($actor, Security::jsonInput())]);
}

if ($route === 'admin/trip-display-settings' && $method === 'GET') {
    $actor = $auth->requirePermissions(['manage_settings']);
    Response::success('تم جلب إعدادات عرض الرحلات.', ['settings' => $tripDisplaySettings->get($actor)]);
}

if ($route === 'trip-display-public' && $method === 'GET') {
    Response::success('تم جلب إعداد العرض العام.', ['settings' => $tripDisplaySettings->publicPriceBadgeSetting()]);
}

if ($route === 'payment-options' && $method === 'GET') {
    Response::success('تم جلب طرق الدفع المتاحة.', [
        'settings' => $tripDisplaySettings->publicPaymentSettings(),
        'banks' => $banks->active(),
        'gateway' => $payments->publicOptions(),
        'tax' => $payments->publicTaxSettings(),
    ]);
}

if ($route === 'payments/webhook/moyasar' && $method === 'POST') {
    $rawPayload = (string) file_get_contents('php://input');
    $headers = [
        'x-webhook-secret' => (string) ($_SERVER['HTTP_X_WEBHOOK_SECRET'] ?? ''),
        'x-moyasar-secret' => (string) ($_SERVER['HTTP_X_MOYASAR_SECRET'] ?? ''),
    ];
    try {
        Response::success('تم استلام webhook.', $payments->handleWebhook('moyasar', $rawPayload, $headers));
    } catch (Throwable $exception) {
        Response::error('تم رفض webhook أو تعذر معالجته.', 'WEBHOOK_REJECTED', 400);
    }
}

if ($route === 'admin/tax-settings' && $method === 'GET') {
    $auth->requirePermissions(['manage_settings']);
    Response::success('تم جلب إعدادات الضريبة والفوترة.', $payments->adminTaxSettings());
}

if ($route === 'admin/tax-settings' && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_settings']);
    Response::success('تم حفظ إعدادات الضريبة والفوترة.', $payments->updateTaxSettings($actor, Security::jsonInput()));
}

if ($route === 'admin/payment-settings' && $method === 'GET') {
    $auth->requirePermissions(['manage_settings']);
    Response::success('تم جلب إعدادات بوابات الدفع.', $payments->adminSettings());
}

if ($route === 'admin/payment-settings' && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_settings']);
    Response::success('تم حفظ إعدادات بوابة الدفع.', $payments->updateSettings($actor, Security::jsonInput()));
}

if ($route === 'admin/payment-settings' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_settings']);
    Response::success('تم حفظ وسيلة الدفع.', $payments->updateSettings($actor, Security::jsonInput()), 201);
}

if (preg_match('#^admin/payment-settings/(\d+)$#', $route, $matches) === 1 && $method === 'DELETE') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_settings']);
    Response::success('تم حذف إعداد وسيلة الدفع.', $payments->deleteSettings($actor, (int) $matches[1]));
}

if (preg_match('#^admin/payment-settings/(\d+)/test$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrf();
    $auth->requirePermissions(['manage_settings']);
    Response::success('تم اختبار اتصال بوابة الدفع.', $payments->testConnection((int) $matches[1]));
}

if (preg_match('#^bookings/(\\d+)/payments/hosted$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrfOrBearer();
    $actor = $auth->requireUser();
    Response::success('تم تجهيز صفحة الدفع الآمنة.', ['attempt' => $payments->createHostedCheckout($actor, (int) $matches[1])], 201);
}

if (preg_match('#^payments/attempts/(\\d+)$#', $route, $matches) === 1 && $method === 'GET') {
    $actor = $auth->requireUser();
    Response::success('تم جلب حالة محاولة الدفع.', ['attempt' => $payments->attemptStatus($actor, (int) $matches[1])]);
}

if ($route === 'payments/return' && $method === 'GET') {
    $actor = $auth->requireUser();
    Response::success('تم جلب حالة العودة من الدفع.', ['attempt' => $payments->attemptStatusByKey($actor, (string) ($_GET['key'] ?? ''))]);
}

if ($route === 'admin/payments' && $method === 'GET') {
    $actor = $auth->requirePermissions(['manage_settings']);
    Response::success('تم جلب سجل المدفوعات.', $payments->adminPayments($actor, (int) ($_GET['limit'] ?? 100)));
}

if ($route === 'admin/invoices' && $method === 'GET') {
    $actor = $auth->requirePermissions(['manage_settings']);
    Response::success('تم جلب الفواتير.', $payments->adminInvoices($actor, (int) ($_GET['limit'] ?? 100)));
}

if (preg_match('#^admin/payments/(\\d+)/refund$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_settings']);
    $input = Security::jsonInput();
    Response::success('تم إرسال طلب الاسترداد.', ['refund' => $payments->refund($actor, (int) $matches[1], isset($input['amount']) ? (string) $input['amount'] : null, (string) ($input['reason'] ?? ''), isset($input['idempotency_key']) ? (string) $input['idempotency_key'] : null)], 201);
}

if ($route === 'admin/trip-display-settings' && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_settings']);
    Response::success('تم حفظ إعدادات عرض الرحلات.', ['settings' => $tripDisplaySettings->update($actor, Security::jsonInput())]);
}

if ($route === 'admin/banks' && $method === 'GET') {
    $actor = $auth->requirePermissions(['manage_settings']);
    Response::success('تم جلب الحسابات البنكية.', ['items' => $banks->all($actor)]);
}

if ($route === 'admin/banks' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_settings']);
    Response::success('تمت إضافة الحساب البنكي.', ['bank' => $banks->create($actor, Security::jsonInput())], 201);
}

if (preg_match('#^admin/banks/(\\d+)$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_settings']);
    Response::success('تم تعديل الحساب البنكي.', ['bank' => $banks->update($actor, (int) $matches[1], Security::jsonInput())]);
}

if (preg_match('#^admin/banks/(\\d+)/status$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_settings']);
    $input = Security::jsonInput();
    Response::success('تم تحديث حالة الحساب البنكي.', ['bank' => $banks->setStatus($actor, (int) $matches[1], (string) ($input['status'] ?? 'inactive'))]);
}

if (preg_match('#^admin/trips/(\\d+)/bookings$#', $route, $matches) === 1 && $method === 'GET') {
    $actor = $auth->requirePermissions(['manage_trips']);
    Response::success('تم جلب حجوزات الرحلة.', ['items' => $adminOps->tripBookings($actor, (int) $matches[1])]);
}

if ($route === 'admin/site-settings/media' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_settings']);
    Response::success('تم حفظ هوية الموقع.', ['media' => $siteSettings->uploadBrandMedia($actor, (string) ($_POST['slot'] ?? ''), $_FILES['file'] ?? [])]);
}

if ($route === 'contact-messages' && $method === 'POST') {
    Security::assertCsrf();
    $message = $contactMessages->createPublic(Security::jsonInput());
    Response::success('تم استلام رسالتك، وسيتواصل معك فريق الدعم قريبًا.', ['message' => $message], 201);
}

if ($route === 'admin/contact-messages' && $method === 'GET') {
    $actor = $auth->requirePermissions(['manage_settings']);
    Response::success('تم جلب رسائل التواصل.', ['items' => $contactMessages->adminMessages()]);
}

if (preg_match('#^admin/contact-messages/(\\d+)/status$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_settings']);
    $message = $contactMessages->updateStatus($actor, (int) $matches[1], Security::jsonInput());
    Response::success('تم تحديث حالة رسالة التواصل.', ['message' => $message]);
}

if ($route === 'routes' && $method === 'GET') {
    $statement = $database->pdo()->query(
        "SELECT r.id, r.company_id, r.code, r.name_ar, r.status, co.trade_name AS company_name
         FROM routes r INNER JOIN companies co ON co.id = r.company_id WHERE r.status = 'active' AND co.status = 'active' ORDER BY r.name_ar"
    );
    Response::success('تم جلب المسارات.', ['items' => $statement->fetchAll()]);
}

if (preg_match('#^routes/(\d+)$#', $route, $matches) === 1 && $method === 'GET') {
    $statement = $database->pdo()->prepare(
        'SELECT r.id, r.company_id, r.code, r.name_ar, r.status, co.trade_name AS company_name FROM routes r INNER JOIN companies co ON co.id = r.company_id WHERE r.id = :id LIMIT 1'
    );
    $statement->execute(['id' => $matches[1]]);
    $routeItem = $statement->fetch();
    if (!is_array($routeItem)) {
        Response::error('المسار المطلوب غير موجود.', 'NOT_FOUND', 404);
    }
    $stops = $database->pdo()->prepare('SELECT rs.stop_order, c.name_ar AS city_name, s.name_ar AS station_name, rs.arrival_offset_minutes, rs.departure_offset_minutes FROM route_stops rs INNER JOIN stations s ON s.id = rs.station_id INNER JOIN cities c ON c.id = s.city_id WHERE rs.route_id = :route_id ORDER BY rs.stop_order');
    $stops->execute(['route_id' => $routeItem['id']]);
    $routeItem['stops'] = $stops->fetchAll();
    Response::success('تم جلب تفاصيل المسار.', ['item' => $routeItem]);
}

if ($route === 'trips/upcoming' && $method === 'GET') {
    $limit = filter_var($_GET['limit'] ?? 20, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1, 'max_range' => 50]]);
    $tripActor = $auth->currentUser();
    $tripScope = $tripActor === null ? null : TenantScope::companyIdFor($tripActor);
    $allowInternal = $tripActor !== null && (
        in_array('super_admin', $tripActor['roles'] ?? [], true)
        || in_array('manage_trips', $tripActor['permissions'] ?? [], true)
        || in_array('view_company_bookings', $tripActor['permissions'] ?? [], true)
        || ($tripActor['agent_id'] ?? null) !== null
    );
    Response::success('تم جلب الرحلات القادمة.', ['items' => $references->upcomingTrips($limit === false ? 20 : $limit, $tripScope, $allowInternal)]);
}

if ($route === 'trips/search' && $method === 'GET') {
    $originCityId = filter_var($_GET['origin_city_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
    $destinationCityId = filter_var($_GET['destination_city_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
    $date = (string) ($_GET['date'] ?? '');
    $busType = trim((string) ($_GET['bus_type'] ?? ''));
    $validDate = DateTimeImmutable::createFromFormat('Y-m-d', $date);
    if ($originCityId === false || $destinationCityId === false || $originCityId === $destinationCityId || $validDate === false || $validDate->format('Y-m-d') !== $date || mb_strlen($busType) > 100) {
        Response::error('تحقق من مدينة الانطلاق والوصول وتاريخ السفر.', 'VALIDATION_ERROR', 422);
    }
    // عزل النطاق: وكيل الشركة يرى رحلات شركته فقط، ووكيل النظام/مدير النظام يرى الكل.
    $tripActor = $auth->currentUser();
    $tripScope = $tripActor === null ? null : TenantScope::companyIdFor($tripActor);
    $allowInternal = $tripActor !== null && (
        in_array('super_admin', $tripActor['roles'] ?? [], true)
        || in_array('manage_trips', $tripActor['permissions'] ?? [], true)
        || in_array('view_company_bookings', $tripActor['permissions'] ?? [], true)
        || ($tripActor['agent_id'] ?? null) !== null
    );
    Response::success('تم جلب الرحلات المتاحة.', ['items' => $references->searchTrips($originCityId, $destinationCityId, $date, $busType, $tripScope, $allowInternal)]);
}

if (preg_match('#^trips/(\d+)/seats$#', $route, $matches) === 1 && $method === 'GET') {
    $segmentId = filter_var($_GET['segment_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
    if ($segmentId === false) {
        Response::error('معرّف المسار الفرعي مطلوب.', 'VALIDATION_ERROR', 422);
    }
    $tripActor = $auth->currentUser();
    $tripScope = $tripActor === null ? null : TenantScope::companyIdFor($tripActor);
    Response::success('تم جلب مخطط المقاعد.', ['items' => $references->seats((int) $matches[1], $segmentId, $tripScope)]);
}

if (preg_match('#^trips/(\d+)$#', $route, $matches) === 1 && $method === 'GET') {
    $tripActor = $auth->currentUser();
    $tripScope = $tripActor === null ? null : TenantScope::companyIdFor($tripActor);
    $allowInternal = $tripActor !== null && (
        in_array('super_admin', $tripActor['roles'] ?? [], true)
        || in_array('manage_trips', $tripActor['permissions'] ?? [], true)
        || in_array('view_company_bookings', $tripActor['permissions'] ?? [], true)
        || ($tripActor['agent_id'] ?? null) !== null
    );
    Response::success('تم جلب تفاصيل الرحلة.', ['item' => $references->trip((int) $matches[1], $tripScope, $allowInternal)]);
}

if ($route === 'bookings' && $method === 'POST') {
    Security::assertCsrfOrBearer();
    $actor = $auth->requireUser();
    $booking = $bookingService->create($actor, Security::jsonInput());
    Response::success('تم إنشاء طلب الحجز وهو بانتظار تأكيد الإدارة.', ['booking' => $booking], 201);
}

if ($route === 'bookings' && $method === 'GET') {
    $actor = $auth->requireUser();
    Response::success('تم جلب الحجوزات.', ['items' => $bookingService->listFor($actor)]);
}

if (preg_match('#^bookings/(\d+)/confirm$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['confirm_booking']);
    $booking = $bookingService->confirm($actor, (int) $matches[1]);
    Response::success('تم تأكيد الحجز وإصدار التذاكر.', ['booking' => $booking]);
}

if (preg_match('#^bookings/(\d+)/payment$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['receive_payment']);
    $booking = $bookingService->receivePayment($actor, (int) $matches[1], Security::jsonInput());
    Response::success('تم تأكيد استلام الدفع وتحديث الحساب المالي.', ['booking' => $booking]);
}

if (preg_match('#^bookings/(\d+)/reject$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['reject_booking']);
    $input = Security::jsonInput();
    $booking = $bookingService->reject($actor, (int) $matches[1], (string) ($input['reason'] ?? 'تعذر قبول طلب الحجز.'));
    Response::success('تم رفض الحجز وتحرير المقاعد.', ['booking' => $booking]);
}

if (preg_match('#^bookings/(\d+)/receipt$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrfOrBearer();
    $actor = $auth->requireUser();
    $media = $bookingService->uploadPaymentReceipt($actor, (int) $matches[1], $_FILES['file'] ?? []);
    Response::success('تم حفظ صورة إشعار التحويل.', ['media' => $media]);
}

if (preg_match('#^bookings/(\d+)/cancel$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrfOrBearer();
    $actor = $auth->requireUser();
    $input = Security::jsonInput();
    $booking = $bookingService->cancel($actor, (int) $matches[1], (string) ($input['reason'] ?? 'تم إلغاء الحجز بناءً على طلب المستخدم.'));
    Response::success('تم إلغاء الحجز وتحرير المقاعد.', ['booking' => $booking]);
}

if (preg_match('#^bookings/(\d+)$#', $route, $matches) === 1 && $method === 'GET') {
    $actor = $auth->requireUser();
    Response::success('تم جلب تفاصيل الحجز.', ['booking' => $bookingService->detailsFor($actor, (int) $matches[1])]);
}

if (preg_match('#^bookings/(\d+)$#', $route, $matches) === 1 && $method === 'DELETE') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $bookingService->deleteBooking($actor, (int) $matches[1]);
    Response::success('تم حذف الحجز (حذف منطقي) وعكس أثره على محفظة الوكيل.');
}

if (preg_match('#^bookings/(\d+)/passengers$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $booking = $bookingService->updateBookingPassengers($actor, (int) $matches[1], Security::jsonInput());
    Response::success('تم تحديث بيانات المسافرين.', ['booking' => $booking]);
}

if (preg_match('#^bookings/(\d+)/review$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrfOrBearer();
    $actor = $auth->requireUser();
    $review = $bookingService->createReview($actor, (int) $matches[1], Security::jsonInput());
    Response::success('تم حفظ تقييمك للرحلة.', ['review' => $review], 201);
}

if (preg_match('#^tickets/verify/([a-f0-9]{64})$#', $route, $matches) === 1 && $method === 'GET') {
    $statement = $database->pdo()->prepare(
        'SELECT tk.ticket_number, tk.status, tk.issued_at, p.full_name_ar, bs.seat_code, t.trip_number, t.departure_at, co.trade_name AS company_name
         FROM tickets tk INNER JOIN booking_passengers bp ON bp.id = tk.booking_passenger_id INNER JOIN passengers p ON p.id = bp.passenger_id
         INNER JOIN booking_seats bks ON bks.id = tk.booking_seat_id INNER JOIN bus_seats bs ON bs.id = bks.bus_seat_id
         INNER JOIN bookings b ON b.id = tk.booking_id INNER JOIN trips t ON t.id = b.trip_id INNER JOIN companies co ON co.id = b.company_id
         WHERE tk.qr_token = :token LIMIT 1'
    );
    $statement->execute(['token' => $matches[1]]);
    $ticket = $statement->fetch();
    if (!is_array($ticket)) {
        Response::error('رمز التذكرة غير صالح.', 'NOT_FOUND', 404);
    }
    Response::success('تم التحقق من التذكرة.', ['ticket' => $ticket]);
}

if ($route === 'tickets' && $method === 'GET') {
    $actor = $auth->requireUser();
    $params = [];
    if (in_array('super_admin', $actor['roles'], true)) {
        $scope = '1=1';
    } elseif ($actor['agent_id'] !== null) {
        $scope = 'b.agent_id = :agent_id';
        $params['agent_id'] = $actor['agent_id'];
    } elseif ($actor['customer_id'] !== null) {
        $scope = 'b.customer_id = :customer_id';
        $params['customer_id'] = $actor['customer_id'];
    } elseif ($actor['company_id'] !== null && in_array('view_company_bookings', $actor['permissions'], true)) {
        $scope = 'b.company_id = :company_id';
        $params['company_id'] = $actor['company_id'];
    } else {
        Response::error('لا تملك صلاحية عرض التذاكر.', 'FORBIDDEN', 403);
    }
    $filters = [];
    $ticketStatus = (string) ($_GET['ticket_status'] ?? 'all');
    if (in_array($ticketStatus, ['active', 'used', 'cancelled', 'void'], true)) {
        $filters[] = 'tk.status = :ticket_status';
        $params['ticket_status'] = $ticketStatus;
    } elseif ($ticketStatus === 'expired') {
        $filters[] = "tk.status IN ('cancelled','void')";
    }
    // فلاتر التاريخ (تاريخ الحجز / تاريخ السفر) بصيغة YYYY-MM-DD — تُتجاهل القيم غير الصالحة.
    foreach (['booking_date_from' => ['DATE(b.created_at)', '>='], 'booking_date_to' => ['DATE(b.created_at)', '<='], 'travel_date_from' => ['DATE(t.departure_at)', '>='], 'travel_date_to' => ['DATE(t.departure_at)', '<=']] as $field => [$column, $operator]) {
        $value = trim((string) ($_GET[$field] ?? ''));
        if (preg_match('/^\d{4}-\d{2}-\d{2}$/', $value) !== 1) {
            continue;
        }
        $filters[] = "{$column} {$operator} :{$field}";
        $params[$field] = $value;
    }
    $where = $scope . " AND b.status <> 'deleted'" . ($filters === [] ? '' : ' AND ' . implode(' AND ', $filters));
    $tickets = $database->pdo()->prepare(
        "SELECT tk.id, tk.ticket_number, tk.status, tk.qr_token, tk.issued_at, tk.amount, cu.code AS currency_code, cu.symbol_ar AS currency_symbol,
                b.booking_number, b.status AS booking_status, b.payment_status, b.created_at AS booking_created_at, b.source AS booking_source,
                (SELECT CONCAT(s.origin_name_ar, ' ← ', s.destination_name_ar) FROM booking_segments s WHERE s.booking_id = b.id ORDER BY s.origin_stop_order, s.id LIMIT 1) AS route_label,
                (SELECT pay.payment_channel FROM payments pay WHERE pay.booking_id = b.id ORDER BY pay.id DESC LIMIT 1) AS payment_channel, (SELECT pay.reference_number FROM payments pay WHERE pay.booking_id = b.id ORDER BY pay.id DESC LIMIT 1) AS payment_reference_number, (SELECT pay.receipt_image_path FROM payments pay WHERE pay.booking_id = b.id ORDER BY pay.id DESC LIMIT 1) AS payment_receipt_image_path, p.full_name_ar, p.gender, bs.seat_code, t.trip_number, t.departure_at, co.trade_name AS company_name, co.latitude AS company_latitude, co.longitude AS company_longitude
         FROM tickets tk INNER JOIN bookings b ON b.id = tk.booking_id INNER JOIN booking_passengers bp ON bp.id = tk.booking_passenger_id
         INNER JOIN passengers p ON p.id = bp.passenger_id INNER JOIN booking_seats bks ON bks.id = tk.booking_seat_id INNER JOIN bus_seats bs ON bs.id = bks.bus_seat_id
         INNER JOIN trips t ON t.id = b.trip_id INNER JOIN companies co ON co.id = b.company_id INNER JOIN currencies cu ON cu.id = tk.currency_id
         WHERE {$where} ORDER BY tk.issued_at DESC"
    );
    $tickets->execute($params);
    Response::success('تم جلب التذاكر.', ['items' => $tickets->fetchAll()]);
}

if (preg_match('#^tickets/(\d+)$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['confirm_booking']);
    $ticket = $bookingService->updateTicket($actor, (int) $matches[1], Security::jsonInput());
    Response::success('تم تحديث بيانات التذكرة.', ['ticket' => $ticket]);
}

if (preg_match('#^tickets/(\d+)$#', $route, $matches) === 1 && $method === 'GET') {
    $actor = $auth->requireUser();
    $ticket = $database->pdo()->prepare(
        'SELECT tk.*, b.booking_number, b.status AS booking_status, b.payment_status, b.created_at AS booking_created_at, (SELECT CONCAT(s.origin_name_ar, \' ← \', s.destination_name_ar) FROM booking_segments s WHERE s.booking_id = b.id ORDER BY s.origin_stop_order, s.id LIMIT 1) AS route_label, (SELECT pay.payment_channel FROM payments pay WHERE pay.booking_id = b.id ORDER BY pay.id DESC LIMIT 1) AS payment_channel, (SELECT pay.reference_number FROM payments pay WHERE pay.booking_id = b.id ORDER BY pay.id DESC LIMIT 1) AS payment_reference_number, (SELECT pay.receipt_image_path FROM payments pay WHERE pay.booking_id = b.id ORDER BY pay.id DESC LIMIT 1) AS payment_receipt_image_path, b.trip_id, b.company_id, b.customer_id, b.agent_id, seg.route_segment_id AS segment_id, bks.bus_seat_id, p.full_name_ar, p.gender, bs.seat_code, t.trip_number, t.departure_at, co.trade_name AS company_name, co.latitude AS company_latitude, co.longitude AS company_longitude, cu.code AS currency_code, cu.symbol_ar AS currency_symbol
         FROM tickets tk INNER JOIN bookings b ON b.id = tk.booking_id INNER JOIN booking_passengers bp ON bp.id = tk.booking_passenger_id INNER JOIN passengers p ON p.id = bp.passenger_id
         INNER JOIN booking_seats bks ON bks.id = tk.booking_seat_id INNER JOIN booking_segments seg ON seg.booking_id = b.id INNER JOIN bus_seats bs ON bs.id = bks.bus_seat_id INNER JOIN trips t ON t.id = b.trip_id INNER JOIN companies co ON co.id = b.company_id INNER JOIN currencies cu ON cu.id = tk.currency_id
         WHERE tk.id = :id LIMIT 1'
    );
    $ticket->execute(['id' => $matches[1]]);
    $ticketItem = $ticket->fetch();
    if (!is_array($ticketItem)) {
        Response::error('التذكرة المطلوبة غير موجودة.', 'NOT_FOUND', 404);
    }
    $isOwner = ((int) ($ticketItem['customer_id'] ?? 0) === (int) ($actor['customer_id'] ?? 0) && $actor['customer_id'] !== null) || ((int) ($ticketItem['agent_id'] ?? 0) === (int) ($actor['agent_id'] ?? 0) && $actor['agent_id'] !== null);
    if (!in_array('super_admin', $actor['roles'], true) && !$isOwner && (int) ($ticketItem['company_id'] ?? 0) !== (int) ($actor['company_id'] ?? 0)) {
        Response::error('لا يمكن الوصول إلى هذه التذكرة.', 'FORBIDDEN', 403);
    }
    Response::success('تم جلب التذكرة.', ['ticket' => $ticketItem]);
}

// --- CMS Routes (Public) ---

if ($route === 'cms/pages' && $method === 'GET') {
    $languageCode = (string) ($languageService->resolve()['code'] ?? 'ar');
    $items = array_map(fn(array $page): array => $cms->localizePage($page, $languageCode), $cms->getPages(true));
    Response::success('تم جلب الصفحات العامة.', ['items' => $items]);
}

if ($route === 'cms/menus' && $method === 'GET') {
    Response::success('تم جلب قوائم الموقع.', ['menus' => $cmsMenus->publicMenus()]);
}

if ($route === 'cms/contact-branches' && $method === 'GET') {
    Response::success('تم جلب فروع الاتصال.', ['items' => $contactBranches->publicBranches()]);
}

if ($route === 'cms/settings' && $method === 'GET') {
    Response::success('تم جلب إعدادات المحتوى العامة.', ['settings' => $cmsSettings->all()]);
}

// Content API عام للتطبيق والموقع: لا يعيد إلا المحتوى المنشور وضمن نافذة العرض.
if (preg_match('#^content/(article|destination|offer|faq|testimonial|ad)$#', $route, $matches) === 1 && $method === 'GET') {
    $language = (string) ($_GET['language'] ?? $languageService->resolve()['code'] ?? 'ar');
    $limit = (int) ($_GET['limit'] ?? 30);
    Response::success('تم جلب المحتوى المنشور.', ['items' => $cmsContent->publicList($matches[1], $language, $limit), 'type' => $matches[1], 'language' => $language]);
}
if (preg_match('#^content/(article|destination|offer|faq|testimonial|ad)/([a-z0-9-]+)$#', $route, $matches) === 1 && $method === 'GET') {
    $language = (string) ($_GET['language'] ?? $languageService->resolve()['code'] ?? 'ar');
    $item = $cmsContent->publicBySlug($matches[1], $matches[2], $language);
    if (!$item) Response::error('المحتوى غير موجود أو غير منشور.', 'NOT_FOUND', 404);
    Response::success('تم جلب المحتوى.', ['item' => $item]);
}

if (preg_match('#^cms/pages/([a-z0-9-]+)$#', $route, $matches) === 1 && $method === 'GET') {
    $page = $cms->getPageBySlug($matches[1]);
    if (!$page) {
        Response::error('الصفحة المطلوبة غير موجودة أو معطلة.', 'NOT_FOUND', 404);
    }
    $page = $cms->localizePage($page, (string) ($languageService->resolve()['code'] ?? 'ar'));
    Response::success('تم جلب بيانات الصفحة.', ['page' => $page]);
}

// --- CMS Routes (Admin) ---

// =====================================================================
// مركز التصميم (Design Center) — نظام التصميم الموحّد القابل للتحرير
// =====================================================================
if ($route === 'admin/design/meta' && $method === 'GET') {
    $user = $auth->requireUser();
    $allowedSurfaces = DesignTokenService::allowedSurfaces($user);
    if ($allowedSurfaces === []) {
        Response::error('لا تملك صلاحية تعديل أي تصميم في المنصة.', 'FORBIDDEN', 403);
    }
    Response::success('تم جلب تعريفات نظام التصميم.', [
        'schema' => DesignTokenService::schema(),
        'surfaces' => $allowedSurfaces,
        'surface_labels' => DesignTokenService::SURFACE_LABELS,
        'defaults' => DesignTokenService::defaults(),
        'can_publish' => array_values(array_filter($allowedSurfaces, static fn(string $surface): bool => DesignTokenService::canPublish($user, $surface))),
    ]);
}

if ($route === 'admin/design/state' && $method === 'GET') {
    $user = $auth->requireUser();
    $surface = (string) ($_GET['surface'] ?? 'public');
    DesignTokenService::assertCanManage($user, $surface);
    $service = new DesignTokenService($database);
    Response::success('تم جلب حالة تصميم الواجهة.', [
        'state' => $service->editorState($surface),
        'published' => $service->publishedRow($surface),
        'history' => $service->history($surface, 20),
    ]);
}

if ($route === 'admin/design/history' && $method === 'GET') {
    $user = $auth->requireUser();
    $surface = (string) ($_GET['surface'] ?? 'public');
    DesignTokenService::assertCanManage($user, $surface);
    Response::success('تم جلب سجل إصدارات التصميم.', ['items' => (new DesignTokenService($database))->history($surface, 50)]);
}

// CSS الإصدار المنشور أو المسودة — يُستخدم لتغذية معاينة حقيقية داخل المحرر.
if ($route === 'admin/design/preview-css' && $method === 'GET') {
    $user = $auth->requireUser();
    $surface = (string) ($_GET['surface'] ?? 'public');
    DesignTokenService::assertCanManage($user, $surface);
    $service = new DesignTokenService($database);
    $useDraft = (string) ($_GET['mode'] ?? 'published') === 'draft';
    $tokens = $useDraft ? $service->draftResolved($surface) : $service->resolved($surface);
    Response::success('تم توليد CSS المعاينة.', [
        'surface' => $surface,
        'mode' => $useDraft ? 'draft' : 'published',
        'css' => $service->cssBlock($surface),
        'tokens' => $tokens,
    ]);
}

if ($route === 'admin/design/draft' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $input = Security::jsonInput();
    $surface = (string) ($input['surface'] ?? 'public');
    $tokens = is_array($input['tokens'] ?? null) ? $input['tokens'] : [];
    $service = new DesignTokenService($database);
    Response::success('تم حفظ مسودة التصميم.', $service->saveDraft($actor, $surface, $tokens, isset($input['note']) ? (string) $input['note'] : null), 201);
}

if ($route === 'admin/design/publish' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $input = Security::jsonInput();
    $surface = (string) ($input['surface'] ?? 'public');
    $themeId = filter_var($input['theme_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]) ?: null;
    $service = new DesignTokenService($database);
    Response::success('تم نشر التصميم بنجاح.', $service->publish($actor, $surface, $themeId));
}

if ($route === 'admin/design/restore' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $input = Security::jsonInput();
    $themeId = (int) ($input['theme_id'] ?? 0);
    $service = new DesignTokenService($database);
    Response::success('تمت استعادة الإصدار كمسودة.', $service->restore($actor, $themeId));
}

if ($route === 'admin/cms/pages' && $method === 'GET') {
    $auth->requireAnyPermissions(['cms.view', 'manage_settings']);
    Response::success('تم جلب قائمة صفحات الإدارة.', ['items' => $cms->getPages(), 'stats' => $cms->stats(), 'languages' => $cms->getLanguages()]);
}

if ($route === 'admin/cms/languages' && $method === 'GET') {
    $auth->requireAnyPermissions(['cms.view', 'manage_settings']);
    Response::success('تم جلب لغات المحتوى النشطة.', ['items' => $cms->getLanguages()]);
}

if ($route === 'admin/cms/pages' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireAnyPermissions(['cms.pages.manage', 'manage_settings']);
    Response::success('تم إنشاء الصفحة الجديدة.', ['page' => $cms->createPage($actor, Security::jsonInput())], 201);
}

if (preg_match('#^admin/cms/pages/(\d+)/duplicate$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireAnyPermissions(['cms.pages.manage', 'manage_settings']);
    Response::success('تم نسخ الصفحة كمسودة.', ['page' => $cms->duplicatePage($actor, (int) $matches[1], Security::jsonInput())], 201);
}

if ($route === 'admin/cms/pages/reorder' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireAnyPermissions(['cms.pages.manage', 'manage_settings']);
    $cms->reorderPages($actor, (array) (Security::jsonInput()['order'] ?? []));
    Response::success('تم تحديث ترتيب الصفحات.');
}

if (preg_match('#^admin/cms/pages/(\d+)$#', $route, $matches) === 1 && $method === 'GET') {
    $auth->requireAnyPermissions(['cms.view', 'manage_settings']);
    $page = $cms->getPage((int) $matches[1]);
    if (!$page) {
        Response::error('الصفحة غير موجودة.', 'NOT_FOUND', 404);
    }
    Response::success('تم جلب بيانات الصفحة.', ['page' => $page]);
}

if (preg_match('#^admin/cms/pages/(\d+)$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireAnyPermissions(['cms.pages.manage', 'manage_settings']);
    Response::success('تم تحديث الصفحة.', ['page' => $cms->updatePage($actor, (int) $matches[1], Security::jsonInput())]);
}

if (preg_match('#^admin/cms/pages/(\d+)$#', $route, $matches) === 1 && $method === 'DELETE') {
    Security::assertCsrf();
    $actor = $auth->requireAnyPermissions(['cms.pages.manage', 'manage_settings']);
    Response::success('تم حذف الصفحة.', ['success' => $cms->deletePage($actor, (int) $matches[1])]);
}

if (preg_match('#^admin/cms/pages/(\d+)/status$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireAnyPermissions(['cms.pages.manage', 'manage_settings']);
    $input = Security::jsonInput();
    Response::success('تم تحديث حالة الصفحة.', ['page' => $cms->updatePageStatus($actor, (int) $matches[1], (string) ($input['status'] ?? 'draft'))]);
}

if (preg_match('#^admin/cms/pages/(\d+)/publish$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireAnyPermissions(['cms.pages.manage', 'manage_settings']);
    Response::success('تم نشر الصفحة.', ['page' => $cms->publishPage($actor, (int) $matches[1])]);
}

if (preg_match('#^admin/cms/pages/(\d+)/unpublish$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireAnyPermissions(['cms.pages.manage', 'manage_settings']);
    Response::success('تم إلغاء نشر الصفحة.', ['page' => $cms->unpublishPage($actor, (int) $matches[1])]);
}

if (preg_match('#^admin/cms/pages/(\d+)/sections/sync$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireAnyPermissions(['cms.pages.manage', 'manage_settings']);
    $input = Security::jsonInput();
    $cms->syncSections($actor, (int) $matches[1], (array) ($input['sections'] ?? []));
    Response::success('تمت مزامنة أقسام الصفحة بنجاح.', ['page' => $cms->getPage((int) $matches[1])]);
}

if (preg_match('#^admin/cms/pages/(\d+)/versions$#', $route, $matches) === 1 && $method === 'GET') {
    $auth->requireAnyPermissions(['cms.view', 'manage_settings']);
    Response::success('تم جلب إصدارات الصفحة.', ['items' => $cms->getVersions((int) $matches[1])]);
}

if (preg_match('#^admin/cms/pages/(\d+)/versions$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireAnyPermissions(['cms.pages.manage', 'manage_settings']);
    $input = Security::jsonInput();
    $versionId = $cms->createVersion((int) $matches[1], (string) ($input['status'] ?? 'draft'), $input['note'] ?? null, (int) ($actor['id'] ?? 0) ?: null);
    Response::success('تم إنشاء نسخة جديدة.', ['version_id' => $versionId], 201);
}

if (preg_match('#^admin/cms/versions/(\d+)/restore$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireAnyPermissions(['cms.pages.manage', 'manage_settings']);
    Response::success('تمت استعادة النسخة.', ['page' => $cms->restoreVersion($actor, (int) $matches[1])]);
}

if ($route === 'admin/cms/redirects' && $method === 'GET') {
    $auth->requireAnyPermissions(['cms.view', 'manage_settings']);
    Response::success('تم جلب قائمة إعادة التوجيه.', ['items' => $cms->getRedirects()]);
}

if (preg_match('#^admin/cms/redirects/(\d+)$#', $route, $matches) === 1 && $method === 'DELETE') {
    Security::assertCsrf();
    $actor = $auth->requireAnyPermissions(['cms.seo.manage', 'manage_settings']);
    Response::success('تم حذف قاعدة إعادة التوجيه.', ['success' => $cms->deleteRedirect($actor, (int) $matches[1])]);
}

// --- مكتبة الوسائط ---

if ($route === 'admin/cms/media/folders' && $method === 'GET') {
    $auth->requireAnyPermissions(['cms.view', 'manage_settings']);
    Response::success('تم جلب مجلدات الوسائط.', ['items' => $cmsMedia->folders()]);
}

if ($route === 'admin/cms/media/folders' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireAnyPermissions(['cms.media.manage', 'manage_settings']);
    Response::success('تم إنشاء المجلد.', ['folder' => $cmsMedia->createFolder($actor, Security::jsonInput())], 201);
}

if (preg_match('#^admin/cms/media/folders/(\d+)$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireAnyPermissions(['cms.media.manage', 'manage_settings']);
    Response::success('تم تحديث المجلد.', ['folder' => $cmsMedia->updateFolder($actor, (int) $matches[1], Security::jsonInput())]);
}

if (preg_match('#^admin/cms/media/folders/(\d+)$#', $route, $matches) === 1 && $method === 'DELETE') {
    Security::assertCsrf();
    $actor = $auth->requireAnyPermissions(['cms.media.manage', 'manage_settings']);
    Response::success('تم حذف المجلد.', ['success' => $cmsMedia->deleteFolder($actor, (int) $matches[1])]);
}

if ($route === 'admin/cms/media' && $method === 'GET') {
    $auth->requireAnyPermissions(['cms.view', 'manage_settings']);
    Response::success('تم جلب مكتبة الوسائط.', $cmsMedia->listPage($_GET));
}

if ($route === 'admin/cms/media' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireAnyPermissions(['cms.media.manage', 'manage_settings']);
    if (!isset($_FILES['file']) || !is_array($_FILES['file'])) {
        Response::error('لم يتم إرسال أي ملف للرفع.', 'VALIDATION_ERROR', 422);
    }
    Response::success('تم رفع الملف بنجاح.', ['media' => $cmsMedia->upload($actor, $_FILES['file'], $_POST)], 201);
}

if (preg_match('#^admin/cms/media/(\d+)/usage$#', $route, $matches) === 1 && $method === 'GET') {
    $auth->requireAnyPermissions(['cms.view', 'manage_settings']);
    Response::success('تم جلب مواضع استخدام الملف.', $cmsMedia->usages((int) $matches[1]));
}

if (preg_match('#^admin/cms/media/(\d+)$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireAnyPermissions(['cms.media.manage', 'manage_settings']);
    Response::success('تم تحديث بيانات الملف.', ['media' => $cmsMedia->update($actor, (int) $matches[1], Security::jsonInput())]);
}

if (preg_match('#^admin/cms/media/(\d+)$#', $route, $matches) === 1 && $method === 'DELETE') {
    Security::assertCsrf();
    $actor = $auth->requireAnyPermissions(['cms.media.manage', 'manage_settings']);
    Response::success('تم حذف الملف.', ['success' => $cmsMedia->delete($actor, (int) $matches[1])]);
}

// --- القوائم ---

if ($route === 'admin/cms/menus' && $method === 'GET') {
    $auth->requireAnyPermissions(['cms.view', 'manage_settings']);
    Response::success('تم جلب عناصر القوائم.', ['items' => $cmsMenus->listAll(), 'pages' => $cms->getMenuPages()]);
}

if ($route === 'admin/cms/menus' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireAnyPermissions(['cms.menus.manage', 'manage_settings']);
    Response::success('تم إنشاء عنصر القائمة.', ['menu' => $cmsMenus->create($actor, Security::jsonInput())], 201);
}

if ($route === 'admin/cms/menus/reorder' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireAnyPermissions(['cms.menus.manage', 'manage_settings']);
    $cmsMenus->reorder($actor, (array) (Security::jsonInput()['order'] ?? []));
    Response::success('تم تحديث ترتيب القوائم.');
}

if (preg_match('#^admin/cms/menus/(\d+)$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireAnyPermissions(['cms.menus.manage', 'manage_settings']);
    Response::success('تم تحديث عنصر القائمة.', ['menu' => $cmsMenus->update($actor, (int) $matches[1], Security::jsonInput())]);
}

if (preg_match('#^admin/cms/menus/(\d+)$#', $route, $matches) === 1 && $method === 'DELETE') {
    Security::assertCsrf();
    $actor = $auth->requireAnyPermissions(['cms.menus.manage', 'manage_settings']);
    Response::success('تم حذف عنصر القائمة.', ['success' => $cmsMenus->delete($actor, (int) $matches[1])]);
}

// --- فروع الاتصال ---

if ($route === 'admin/cms/branches' && $method === 'GET') {
    $auth->requireAnyPermissions(['cms.view', 'manage_settings']);
    Response::success('تم جلب فروع الاتصال.', ['items' => $contactBranches->listAll()]);
}

if ($route === 'admin/cms/branches' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireAnyPermissions(['cms.menus.manage', 'manage_settings']);
    Response::success('تم إنشاء الفرع.', ['branch' => $contactBranches->create($actor, Security::jsonInput())], 201);
}

if (preg_match('#^admin/cms/branches/(\d+)$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireAnyPermissions(['cms.menus.manage', 'manage_settings']);
    Response::success('تم تحديث الفرع.', ['branch' => $contactBranches->update($actor, (int) $matches[1], Security::jsonInput())]);
}

if (preg_match('#^admin/cms/branches/(\d+)$#', $route, $matches) === 1 && $method === 'DELETE') {
    Security::assertCsrf();
    $actor = $auth->requireAnyPermissions(['cms.menus.manage', 'manage_settings']);
    Response::success('تم حذف الفرع.', ['success' => $contactBranches->delete($actor, (int) $matches[1])]);
}

// --- إعدادات المحتوى ---

if ($route === 'admin/cms/settings' && $method === 'GET') {
    $auth->requireAnyPermissions(['cms.view', 'manage_settings']);
    Response::success('تم جلب إعدادات المحتوى.', ['settings' => $cmsSettings->all()]);
}

if ($route === 'admin/cms/settings' && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireAnyPermissions(['cms.settings.manage', 'manage_settings']);
    Response::success('تم تحديث إعدادات المحتوى.', ['settings' => $cmsSettings->update($actor, Security::jsonInput())]);
}

if ($route === 'admin/cms/content' && $method === 'GET') {
    $actor = $auth->requireAnyPermissions(['cms.view', 'cms.content.manage', 'manage_settings']);
    $page = max(1, (int) ($_GET['page'] ?? 1));
    $pageSize = max(1, min(100, (int) ($_GET['page_size'] ?? 50)));
    $trash = filter_var($_GET['trash'] ?? false, FILTER_VALIDATE_BOOLEAN);
    Response::success('تم جلب محتوى CMS.', [
        ...$cmsContent->listAdminPage($actor, $_GET['type'] ?? null, $_GET['status'] ?? null, $_GET['language'] ?? null, (string) ($_GET['search'] ?? ''), $page, $pageSize, $trash),
        'types' => array_map(static fn(string $type): array => ['value' => $type, 'label' => CmsContentService::typeLabel($type)], CmsContentService::types()),
        'statuses' => ['draft' => 'مسودة', 'review' => 'قيد المراجعة', 'approved' => 'موافق عليه', 'published' => 'منشور', 'archived' => 'مؤرشف'],
    ]);
}
if ($route === 'admin/cms/content' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireAnyPermissions(['cms.content.create', 'cms.content.manage', 'manage_settings']);
    Response::success('تم إنشاء عنصر المحتوى.', ['item' => $cmsContent->create($actor, Security::jsonInput())], 201);
}
if (preg_match('#^admin/cms/content/(\d+)$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireAnyPermissions(['cms.content.edit', 'cms.content.manage', 'manage_settings']);
    Response::success('تم تحديث عنصر المحتوى.', ['item' => $cmsContent->update($actor, (int) $matches[1], Security::jsonInput())]);
}
if (preg_match('#^admin/cms/content/(\d+)/status$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireAnyPermissions(['cms.content.submit', 'cms.content.approve', 'cms.content.publish', 'cms.content.edit', 'cms.content.manage', 'manage_settings']);
    $input = Security::jsonInput();
    Response::success('تم تحديث حالة المحتوى.', ['item' => $cmsContent->changeStatus($actor, (int) $matches[1], (string) ($input['status'] ?? 'draft'))]);
}
if (preg_match('#^admin/cms/content/(\d+)$#', $route, $matches) === 1 && $method === 'DELETE') {
    Security::assertCsrf();
    $actor = $auth->requireAnyPermissions(['cms.content.delete', 'cms.content.manage', 'manage_settings']);
    Response::success('تم نقل المحتوى إلى سلة المحذوفات.', ['deleted' => $cmsContent->delete($actor, (int) $matches[1])]);
}
if (preg_match('#^admin/cms/content/(\d+)/restore$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireAnyPermissions(['cms.content.delete', 'cms.content.manage', 'manage_settings']);
    Response::success('تمت استعادة المحتوى من سلة المحذوفات.', ['item' => $cmsContent->restore($actor, (int) $matches[1])]);
}
if (preg_match('#^admin/cms/content/(\d+)/versions$#', $route, $matches) === 1 && $method === 'GET') {
    $actor = $auth->requireAnyPermissions(['cms.view', 'cms.content.manage', 'manage_settings']);
    Response::success('تم جلب إصدارات المحتوى.', ['items' => $cmsContent->versions($actor, (int) $matches[1])]);
}
if (preg_match('#^admin/cms/content/versions/(\d+)/restore$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireAnyPermissions(['cms.content.edit', 'cms.content.manage', 'manage_settings']);
    Response::success('تمت استعادة إصدار المحتوى كمسودة.', ['item' => $cmsContent->restoreVersion($actor, (int) $matches[1])]);
}

if ($route === 'admin/cms/components' && $method === 'GET') {
    $actor = $auth->requireAnyPermissions(['cms.view', 'cms.components.manage', 'manage_settings']);
    Response::success('تم جلب مكونات CMS.', ['items' => $cmsComponents->list($actor)]);
}
if ($route === 'admin/cms/components' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireAnyPermissions(['cms.components.manage', 'manage_settings']);
    Response::success('تم حفظ المكوّن القابل لإعادة الاستخدام.', ['item' => $cmsComponents->create($actor, Security::jsonInput())], 201);
}
if (preg_match('#^admin/cms/components/(\d+)$#', $route, $matches) === 1 && $method === 'DELETE') {
    Security::assertCsrf();
    $actor = $auth->requireAnyPermissions(['cms.components.manage', 'manage_settings']);
    Response::success('تمت إزالة المكوّن من المكتبة.', ['deleted' => $cmsComponents->archive($actor, (int) $matches[1])]);
}
if ($route === 'admin/cms/seo-audit' && $method === 'GET') {
    $actor = $auth->requireAnyPermissions(['cms.seo.manage', 'manage_settings']);
    $items = $cmsSeoAudit->internalLinks($actor);
    Response::success('تم تنفيذ تدقيق الروابط الداخلية.', ['items' => $items, 'broken' => count(array_filter($items, static fn(array $item): bool => $item['status'] === 0 || $item['status'] >= 400)), 'total' => count($items), 'duplicates' => $cmsSeoAudit->duplicateMeta($actor)]);
}

if ($route === 'agent/wallet' && $method === 'GET') {
    $actor = $auth->requireUser();
    Response::success('تم جلب أرصدة الوكيل.', ['items' => $agents->walletsFor($actor)]);
}

if (preg_match('#^admin/agents/(\d+)/transactions$#', $route, $matches) === 1 && $method === 'GET') {
    $actor = $auth->requirePermissions(['manage_agents']);
    Response::success('تم جلب كشف حساب الوكيل.', ['items' => $agents->transactionsForAdmin($actor, (int) $matches[1])]);
}

if ($route === 'agent/transactions' && $method === 'GET') {
    $actor = $auth->requireUser();
    Response::success('تم جلب كشف الحساب.', ['items' => $agents->transactionsFor($actor)]);
}

if ($route === 'agent/commissions' && $method === 'GET') {
    $actor = $auth->requireUser();
    Response::success('تم جلب العمولات.', ['items' => $agents->commissionsFor($actor)]);
}

if ($route === 'agent/bookings' && $method === 'GET') {
    $actor = $auth->requireUser();
    if ($actor['agent_id'] === null) {
        Response::error('هذا المورد مخصص لحسابات الوكلاء فقط.', 'FORBIDDEN', 403);
    }
    Response::success('تم جلب حجوزات الوكيل.', ['items' => $bookingService->listFor($actor)]);
}

// --- طلبات الإلغاء والتعديل وتغيير المسار (بوابة الوكيل + إدارة الشركة/المنصة) ---

if ($route === 'booking-requests' && $method === 'GET') {
    $actor = $auth->requireUser();
    $filters = [
        'status' => $_GET['status'] ?? null,
        'request_type' => $_GET['request_type'] ?? null,
        'date_from' => $_GET['date_from'] ?? null,
        'date_to' => $_GET['date_to'] ?? null,
        'company_id' => isset($_GET['company_id']) ? (int) $_GET['company_id'] : null,
        'limit' => $_GET['limit'] ?? null,
    ];
    Response::success('تم جلب الطلبات.', ['items' => $bookingRequests->listFor($actor, $filters)]);
}

if ($route === 'booking-requests/report' && $method === 'GET') {
    $actor = $auth->requireUser();
    $filters = [
        'status' => $_GET['status'] ?? null,
        'request_type' => $_GET['request_type'] ?? null,
        'date_from' => $_GET['date_from'] ?? null,
        'date_to' => $_GET['date_to'] ?? null,
        'company_id' => isset($_GET['company_id']) ? (int) $_GET['company_id'] : null,
    ];
    Response::success('تم جلب تقرير الطلبات.', ['report' => $bookingRequests->report($actor, $filters)]);
}

// معاينة الرسوم المتوقعة على الخادم (للوكيل/الشركة) قبل تقديم الطلب — لا يُعتمد أي مبلغ من المتصفح.
if ($route === 'booking-requests/preview' && $method === 'GET') {
    $actor = $auth->requireUser();
    $bookingId = filter_var($_GET['booking_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
    if ($bookingId === false) {
        Response::error('معرّف الحجز مطلوب.', 'VALIDATION_ERROR', 422);
    }
    Response::success('تم احتساب الرسوم المتوقعة.', ['preview' => $bookingRequests->previewFees($actor, (int) $bookingId, (string) ($_GET['type'] ?? 'cancel'))]);
}

// تعديل الغرامة المعتمدة من الإدارة (يحتاج صلاحية مستقلة وسببًا إلزاميًا).
if (preg_match('#^booking-requests/(\d+)/adjust-penalty$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    Response::success('تم تعديل الغرامة المعتمدة.', ['request' => $bookingRequests->adjustApprovedPenalty($actor, (int) $matches[1], Security::jsonInput())]);
}

if ($route === 'booking-requests' && $method === 'POST') {
    Security::assertCsrfOrBearer();
    $actor = $auth->requireUser();
    Response::success('تم تقديم الطلب وهو بانتظار المراجعة.', ['request' => $bookingRequests->create($actor, Security::jsonInput())], 201);
}

if (preg_match('#^booking-requests/(\d+)/decide$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $input = Security::jsonInput();
    $decision = (string) ($input['decision'] ?? '');
    Response::success('تم تحديث قرار الطلب.', ['request' => $bookingRequests->decide($actor, (int) $matches[1], $decision, $input)]);
}

if (preg_match('#^booking-requests/(\d+)/execute$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    Response::success('تم تنفيذ الطلب.', ['request' => $bookingRequests->execute($actor, (int) $matches[1])]);
}

if (preg_match('#^booking-requests/(\d+)$#', $route, $matches) === 1 && $method === 'GET') {
    $actor = $auth->requireUser();
    Response::success('تم جلب تفاصيل الطلب.', ['request' => $bookingRequests->details($actor, (int) $matches[1])]);
}

// --- سياسات الرسوم والغرامات (عامة للمنصة + مستقلة لكل شركة) ---

if ($route === 'fee-policy' && $method === 'GET') {
    $actor = $auth->requireUser();
    $companyId = TenantScope::companyIdFor($actor);
    if ($companyId === null && TenantScope::isSuperAdmin($actor) && isset($_GET['company_id'])) {
        $companyId = (int) $_GET['company_id'];
    }
    // يُتيح للوكيل/الشركة عرض السياسة الفعلية لشركة حجز معيّن قبل تقديم الطلب (detailsFor يتحقق من نطاق الوصول).
    if (!empty($_GET['booking_id'])) {
        $bookingCompanyId = $bookingService->detailsFor($actor, (int) $_GET['booking_id'])['company_id'] ?? null;
        if ($bookingCompanyId !== null) {
            $companyId = (int) $bookingCompanyId;
        }
    }
    Response::success('تم جلب سياسة الرسوم المطبّقة.', ['policy' => $bookingRequests->policy($companyId)]);
}

if ($route === 'company/fee-policy' && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_fee_policies']);
    $input = Security::jsonInput();
    $companyId = TenantScope::companyIdFor($actor);
    if ($companyId === null && TenantScope::isSuperAdmin($actor) && !empty($input['company_id'])) {
        $companyId = (int) $input['company_id'];
    }
    if ($companyId === null) {
        Response::error('حدّد الشركة المطلوبة.', 'VALIDATION_ERROR', 422);
    }
    Response::success('تم تحديث سياسة رسوم الشركة.', ['policy' => $bookingRequests->saveCompanyPolicy($actor, $companyId, $input)]);
}

if ($route === 'platform/fee-policy' && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_platform_policies']);
    Response::success('تم تحديث السياسة العامة للمنصة.', ['policy' => $bookingRequests->savePlatformPolicy($actor, Security::jsonInput())]);
}

// شرائح الغرامات الزمنية: قراءة النطاق (منصة/شركة) وحفظ شرائح نوع عملية واحد.
if ($route === 'fee-policy/tiers' && $method === 'GET') {
    $actor = $auth->requireUser();
    $scope = in_array((string) ($_GET['scope'] ?? 'platform'), ['platform', 'company'], true) ? (string) $_GET['scope'] : 'platform';
    $companyId = isset($_GET['company_id']) ? (int) $_GET['company_id'] : null;
    Response::success('تم جلب الشرائح الزمنية.', ['tiers' => $bookingRequests->tiers($actor, $scope, $companyId)]);
}

if ($route === 'fee-policy/tiers' && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $input = Security::jsonInput();
    $scope = in_array((string) ($input['scope'] ?? 'platform'), ['platform', 'company'], true) ? (string) $input['scope'] : 'platform';
    $companyId = isset($input['company_id']) ? (int) $input['company_id'] : null;
    Response::success('تم حفظ الشرائح الزمنية.', ['tiers' => $bookingRequests->saveTiers($actor, $scope, $companyId, (string) ($input['request_type'] ?? ''), is_array($input['tiers'] ?? null) ? $input['tiers'] : [])]);
}

// سجل الغرامات والعمليات المالية (يحتاج صلاحية عرض السجل/إدارة الطلبات).
if ($route === 'booking-requests/penalties-log' && $method === 'GET') {
    $actor = $auth->requireUser();
    $perms = $actor['permissions'] ?? [];
    if (!TenantScope::isSuperAdmin($actor) && array_intersect(['view_penalties_log', 'manage_agent_requests', 'manage_platform_requests'], $perms) === []) {
        Response::error('لا تملك الصلاحية المطلوبة لعرض سجل الغرامات.', 'FORBIDDEN', 403);
    }
    $filters = [
        'status' => $_GET['status'] ?? null,
        'request_type' => $_GET['request_type'] ?? null,
        'company_id' => isset($_GET['company_id']) && $_GET['company_id'] !== '' ? (int) $_GET['company_id'] : null,
        'date_from' => $_GET['date_from'] ?? null,
        'date_to' => $_GET['date_to'] ?? null,
    ];
    Response::success('تم جلب سجل الغرامات.', ['log' => $bookingRequests->penaltiesLog($actor, $filters)]);
}

// --- مدن وعملات الشركة المستقلة (عزل كامل لكل شركة) ---

if ($route === 'company/cities' && $method === 'GET') {
    $actor = $auth->requireUser();
    $requested = filter_var($_GET['company_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
    Response::success('تم جلب مدن الشركة.', $companyGovernance->cities($actor, $requested === false ? null : $requested));
}

if (preg_match('#^company/cities/(\d+)/status$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $input = Security::jsonInput();
    $requested = filter_var($input['company_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
    Response::success('تم تحديث حالة المدينة للشركة.', ['city' => $companyGovernance->cityStatus($actor, (int) $matches[1], (string) ($input['status'] ?? ''), $requested === false ? null : $requested)]);
}

if ($route === 'company/currencies' && $method === 'GET') {
    $actor = $auth->requireUser();
    $requested = filter_var($_GET['company_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
    Response::success('تم جلب عملات الشركة.', $companyGovernance->currencies($actor, $requested === false ? null : $requested));
}

if (preg_match('#^company/currencies/(\d+)/status$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $input = Security::jsonInput();
    $requested = filter_var($input['company_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
    Response::success('تم تحديث حالة العملة للشركة.', ['currency' => $companyGovernance->currencyStatus($actor, (int) $matches[1], (bool) ($input['is_active'] ?? false), $requested === false ? null : $requested)]);
}

if (preg_match('#^company/currencies/(\d+)/default$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $input = Security::jsonInput();
    $requested = filter_var($input['company_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
    Response::success('تم تعيين العملة الافتراضية للشركة.', ['currency' => $companyGovernance->currencyDefault($actor, (int) $matches[1], $requested === false ? null : $requested)]);
}

if (preg_match('#^company/currencies/(\d+)/rate$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $input = Security::jsonInput();
    $requested = filter_var($input['company_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
    Response::success('تم تحديث سعر صرف العملة للشركة.', ['currency' => $companyGovernance->currencyRate($actor, (int) $matches[1], (float) ($input['exchange_rate'] ?? 0), $requested === false ? null : $requested)]);
}

if (preg_match('#^company/currencies/(\d+)/rate-history$#', $route, $matches) === 1 && $method === 'GET') {
    $actor = $auth->requireUser();
    $requested = filter_var($_GET['company_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
    Response::success('تم جلب سجل أسعار الصرف.', ['items' => $companyGovernance->rateHistory($actor, (int) $matches[1], $requested === false ? null : $requested)]);
}

if (preg_match('#^admin/agents/(\d+)/wallet/credit$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_agents']);
    $creditInput = Security::jsonInput();
    $wallet = $agents->creditWallet($actor, (int) $matches[1], $creditInput, isset($creditInput['idempotency_key']) ? (string) $creditInput['idempotency_key'] : null);
    Response::success('تمت إضافة الرصيد وتسجيل الحركة المالية.', ['wallet' => $wallet]);
}

if (preg_match('#^admin/agents/(\d+)/credits$#', $route, $matches) === 1 && $method === 'GET') {
    $actor = $auth->requirePermissions(['manage_agents']);
    Response::success('تم جلب سجل شحن رصيد الوكيل.', ['items' => $agents->creditsForAdmin($actor, (int) $matches[1])]);
}

if (preg_match('#^admin/agents/(\d+)/wallet/transactions/(\d+)$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_agents']);
    $wallet = $agents->updateCredit($actor, (int) $matches[1], (int) $matches[2], Security::jsonInput());
    Response::success('تم عكس حركة الشحن الأصلية وتسجيل المبلغ المصحَّح كحركة جديدة.', ['wallet' => $wallet]);
}

if (preg_match('#^admin/agents/(\d+)/wallet/transactions/(\d+)$#', $route, $matches) === 1 && $method === 'DELETE') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_agents']);
    $wallet = $agents->deleteCredit($actor, (int) $matches[1], (int) $matches[2]);
    Response::success('تم عكس حركة الشحن وتحديث رصيد المحفظة.', ['wallet' => $wallet]);
}

if (preg_match('#^admin/agents/(\d+)/financial-settings$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_agents']);
    $wallet = $agents->updateFinancialSettings($actor, (int) $matches[1], Security::jsonInput());
    Response::success('تم تحديث الإعدادات المالية للوكيل.', ['wallet' => $wallet]);
}

if ($route === 'admin/operations' && $method === 'GET') {
    $actor = $auth->requirePermissions(['manage_trips']);
    Response::success('تم جلب بيانات الإدارة التشغيلية.', ['operations' => $adminOps->operations($actor)]);
}

if ($route === 'admin/seat-management' && $method === 'GET') {
    $actor = $auth->requirePermissions(['manage_buses']);
    Response::success('تم جلب إدارة المقاعد.', $adminOps->seatManagement($actor));
}

if (preg_match('#^admin/buses/(\d+)/seats/(\d+)/status$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_buses']);
    $seat = $adminOps->updateBusSeatStatus($actor, (int) $matches[1], (int) $matches[2], Security::jsonInput());
    Response::success('تم تحديث حالة المقعد.', ['seat' => $seat]);
}

if (preg_match('#^admin/trips/(\d+)/seats$#', $route, $matches) === 1 && $method === 'GET') {
    $actor = $auth->requirePermissions(['manage_buses']);
    Response::success('تم جلب مقاعد الرحلة.', $adminOps->tripSeats($actor, (int) $matches[1]));
}

if (preg_match('#^admin/buses/(\d+)/layout$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_buses']);
    Response::success('تم حفظ مخطط الباص.', ['layout' => $adminOps->updateBusLayout($actor, (int) $matches[1], Security::jsonInput())]);
}

if ($route === 'admin/contacts' && $method === 'GET') {
    $actor = $auth->requirePermissions(['manage_settings']);
    Response::success('تم جلب قنوات التواصل للإدارة.', ['items' => $contacts->adminChannels()]);
}

if ($route === 'admin/contacts' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_settings']);
    Response::success('تمت إضافة قناة التواصل.', ['contact' => $contacts->create($actor, Security::jsonInput())], 201);
}

if (preg_match('#^admin/contacts/(\\d+)$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_settings']);
    Response::success('تم تعديل قناة التواصل.', ['contact' => $contacts->update($actor, (int) $matches[1], Security::jsonInput())]);
}

if (preg_match('#^admin/contacts/(\\d+)/status$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_settings']);
    Response::success('تم تحديث حالة قناة التواصل.', ['contact' => $contacts->updateStatus($actor, (int) $matches[1], Security::jsonInput())]);
}

if (preg_match('#^admin/contacts/(\\d+)$#', $route, $matches) === 1 && $method === 'DELETE') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_settings']);
    Response::success('تم حذف قناة التواصل.', ['contact' => $contacts->delete($actor, (int) $matches[1])]);
}

if ($route === 'admin/catalog' && $method === 'GET') {
    $actor = $auth->requireUser();
    Response::success('تم جلب فهرس الإدارة.', ['catalog' => $adminOps->catalog($actor)]);
}

if ($route === 'admin/audit-logs' && $method === 'GET') {
    $actor = $auth->requireUser();
    $roles = $actor['roles'] ?? [];
    $permissions = $actor['permissions'] ?? [];
    if (!in_array('super_admin', $roles, true) && !in_array('view_company_audit', $permissions, true) && !in_array('manage_users', $permissions, true)) {
        Response::error('لا تملك صلاحية عرض سجل التدقيق.', 'FORBIDDEN', 403);
    }
    $requestedCompanyId = filter_var($_GET['company_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
    Response::success('تم جلب سجل التدقيق.', $adminOps->auditLog($actor, $requestedCompanyId === false ? null : $requestedCompanyId, $_GET));
}

if ($route === 'admin/company-staff' && $method === 'GET') {
    $actor = $auth->requireUser();
    $requestedCompanyId = filter_var($_GET['company_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
    Response::success('تم جلب موظفي الشركة.', $adminOps->companyStaff($actor, $requestedCompanyId === false ? null : $requestedCompanyId, $_GET));
}

if ($route === 'admin/company-finance/accounts' && $method === 'GET') {
    $actor = $auth->requireUser();
    if (!in_array('super_admin', $actor['roles'], true) && !in_array('manage_payments', $actor['permissions'], true) && !in_array('view_financial_reports', $actor['permissions'], true) && !in_array('view_company_finance', $actor['permissions'], true)) {
        Response::error('لا تملك صلاحية عرض حسابات الشركة.', 'FORBIDDEN', 403);
    }
    $requestedCompanyId = filter_var($_GET['company_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
    Response::success('تم جلب الحسابات المالية للشركة.', $companyFinance->accounts($actor, $requestedCompanyId === false ? null : $requestedCompanyId));
}

if ($route === 'admin/company-finance/vouchers' && $method === 'GET') {
    $actor = $auth->requireUser();
    if (!in_array('super_admin', $actor['roles'], true) && !in_array('manage_payments', $actor['permissions'], true) && !in_array('view_company_finance', $actor['permissions'], true) && !in_array('view_financial_reports', $actor['permissions'], true)) {
        Response::error('لا تملك صلاحية عرض سندات الشركة.', 'FORBIDDEN', 403);
    }
    $requestedCompanyId = filter_var($_GET['company_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
    Response::success('تم جلب سندات الشركة.', ['items' => $companyFinance->vouchers($actor, $requestedCompanyId === false ? null : $requestedCompanyId, $_GET)]);
}

if ($route === 'admin/company-finance/vouchers' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    Response::success('تم إنشاء السند وترحيله على الحساب.', ['voucher' => $companyFinance->createVoucher($actor, Security::jsonInput())], 201);
}

if (preg_match('#^admin/company-finance/vouchers/(\d+)/cancel$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    Response::success('تم إلغاء السند وعكس حركته المالية.', ['voucher' => $companyFinance->cancelVoucher($actor, (int) $matches[1])]);
}

if ($route === 'admin/company-finance/expenses' && $method === 'GET') {
    $actor = $auth->requireUser();
    if (!in_array('super_admin', $actor['roles'], true) && !in_array('manage_payments', $actor['permissions'], true) && !in_array('view_company_finance', $actor['permissions'], true) && !in_array('view_financial_reports', $actor['permissions'], true)) {
        Response::error('لا تملك صلاحية عرض مصروفات الشركة.', 'FORBIDDEN', 403);
    }
    $requestedCompanyId = filter_var($_GET['company_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
    Response::success('تم جلب مصروفات الشركة.', ['items' => $companyFinance->expenses($actor, $requestedCompanyId === false ? null : $requestedCompanyId, $_GET)]);
}

if ($route === 'admin/company-finance/expenses' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    Response::success('تم تسجيل مصروف الشركة.', ['expense' => $companyFinance->createExpense($actor, Security::jsonInput())], 201);
}

if (preg_match('#^admin/company-finance/expenses/(\d+)/cancel$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    Response::success('تم إلغاء المصروف وعكس قيده المحاسبي.', ['expense' => $companyFinance->cancelExpense($actor, (int) $matches[1])]);
}

if ($route === 'admin/company-finance/summary' && $method === 'GET') {
    $actor = $auth->requireUser();
    if (!in_array('super_admin', $actor['roles'], true) && !in_array('manage_payments', $actor['permissions'], true) && !in_array('view_financial_reports', $actor['permissions'], true)) {
        Response::error('لا تملك صلاحية عرض كشف حساب الشركة.', 'FORBIDDEN', 403);
    }
    $requestedCompanyId = filter_var($_GET['company_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
    Response::success('تم جلب ملخص الحسابات المالية للشركة.', $companyFinance->summary($actor, $requestedCompanyId === false ? null : $requestedCompanyId));
}

if ($route === 'admin/company-finance/transactions' && $method === 'GET') {
    $actor = $auth->requireUser();
    if (!in_array('super_admin', $actor['roles'], true) && !in_array('manage_payments', $actor['permissions'], true) && !in_array('view_financial_reports', $actor['permissions'], true)) {
        Response::error('لا تملك صلاحية عرض حركات الشركة المالية.', 'FORBIDDEN', 403);
    }
    $requestedCompanyId = filter_var($_GET['company_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
    $startDate = trim((string) ($_GET['start_date'] ?? '')) ?: null;
    $endDate = trim((string) ($_GET['end_date'] ?? '')) ?: null;
    Response::success('تم جلب حركات الحساب المالي للشركة.', ['items' => $companyFinance->transactions($actor, $requestedCompanyId === false ? null : $requestedCompanyId, $startDate, $endDate)]);
}

if ($route === 'admin/company-finance/settings' && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $companyId = filter_var($_GET['company_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
    if ($companyId === false) {
        Response::error('معرّف الشركة غير صالح.', 'VALIDATION_ERROR', 422);
    }
    Response::success('تم حفظ إعدادات الشركة المالية.', ['settings' => $companyFinance->updateSettings($actor, (int) $companyId, Security::jsonInput()), 'csrf_token' => Security::csrfToken()]);
}

if ($route === 'admin/company-finance/trial-balance' && $method === 'GET') {
    $actor = $auth->requireUser();
    if (!in_array('super_admin', $actor['roles'], true) && !in_array('manage_payments', $actor['permissions'], true) && !in_array('view_financial_reports', $actor['permissions'], true) && !in_array('view_company_finance', $actor['permissions'], true)) {
        Response::error('لا تملك صلاحية عرض ميزان المراجعة.', 'FORBIDDEN', 403);
    }
    $requestedCompanyId = filter_var($_GET['company_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
    Response::success('تم جلب ميزان المراجعة.', $companyFinance->trialBalance($actor, $requestedCompanyId === false ? null : $requestedCompanyId));
}

if ($route === 'admin/company-finance/integrity' && $method === 'GET') {
    $actor = $auth->requireUser();
    if (!in_array('super_admin', $actor['roles'], true) && !in_array('manage_payments', $actor['permissions'], true) && !in_array('view_financial_reports', $actor['permissions'], true) && !in_array('view_company_finance', $actor['permissions'], true)) {
        Response::error('لا تملك صلاحية عرض فحص سلامة القيود المحاسبية.', 'FORBIDDEN', 403);
    }
    Response::success('تم جلب فحص سلامة القيود المحاسبية.', $companyFinance->integrity($actor));
}

if ($route === 'admin/company-reviews' && $method === 'GET') {
    $actor = $auth->requireUser();
    $requestedCompanyId = filter_var($_GET['company_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
    Response::success('تم جلب تقييمات العملاء.', ['items' => $adminOps->companyReviews($actor, $requestedCompanyId === false ? null : $requestedCompanyId)]);
}

if ($route === 'admin/people' && $method === 'GET') {
    $actor = $auth->requireUser();
    Response::success('تم جلب الوكلاء والعملاء.', $adminOps->people($actor));
}

if ($route === 'admin/users' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    Response::success('تم إنشاء المستخدم الإداري.', ['user' => $adminOps->createAdminUser($actor, Security::jsonInput())], 201);
}

if (preg_match('#^admin/users/(\d+)$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    Response::success('تم تحديث بيانات المستخدم.', ['user' => $adminOps->updateAdminUser($actor, (int) $matches[1], Security::jsonInput())]);
}

if (preg_match('#^admin/users/(\d+)/status$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    Response::success('تم تحديث حالة المستخدم.', ['user' => $adminOps->updateUserStatus($actor, (int) $matches[1], Security::jsonInput())]);
}

if (preg_match('#^admin/users/(\d+)$#', $route, $matches) === 1 && $method === 'DELETE') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    Response::success('تم حذف المستخدم.', ['user' => $adminOps->deleteUser($actor, (int) $matches[1])]);
}

if (preg_match('#^admin/users/(\d+)/profile-image$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $media = $adminOps->uploadUserProfileImage($actor, (int) $matches[1], $_FILES['file'] ?? []);
    Response::success('تم حفظ صورة المستخدم.', ['media' => $media]);
}

if ($route === 'admin/agents' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    Response::success('تم إنشاء حساب الوكيل.', ['agent' => $adminOps->createAgent($actor, Security::jsonInput())], 201);
}

if ($route === 'admin/customers' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    Response::success('تم إنشاء حساب العميل.', ['customer' => $adminOps->createCustomer($actor, Security::jsonInput())], 201);
}

if (preg_match('#^admin/(agents|customers)/(\\d+)$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $person = $adminOps->updatePerson($actor, $matches[1] === 'agents' ? 'agent' : 'customer', (int) $matches[2], Security::jsonInput());
    Response::success('تم تعديل بيانات الحساب.', ['person' => $person]);
}

if (preg_match('#^admin/(agents|customers)/(\\d+)$#', $route, $matches) === 1 && $method === 'DELETE') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $person = $adminOps->deletePerson($actor, $matches[1] === 'agents' ? 'agent' : 'customer', (int) $matches[2]);
    Response::success('تم حذف الحساب.', ['person' => $person]);
}

if ($route === 'admin/companies' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $company = $adminOps->createCompany($actor, Security::jsonInput());
    Response::success('تم إنشاء شركة النقل.', ['company' => $company], 201);
}

if (preg_match('#^admin/companies/(\d+)$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $company = $adminOps->updateCompany($actor, (int) $matches[1], Security::jsonInput());
    Response::success('تم تعديل بيانات الشركة.', ['company' => $company]);
}

if (preg_match('#^admin/companies/(\d+)/status$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $company = $adminOps->updateCompanyStatus($actor, (int) $matches[1], Security::jsonInput());
    Response::success('تم تحديث حالة الشركة.', ['company' => $company]);
}

if (preg_match('#^admin/companies/(\d+)/manager$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $manager = $adminOps->assignCompanyManager($actor, (int) $matches[1], Security::jsonInput());
    Response::success('تم تعيين مدير الشركة.', ['manager' => $manager]);
}

if (preg_match('#^admin/companies/(\d+)$#', $route, $matches) === 1 && $method === 'DELETE') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $company = $adminOps->deleteCompany($actor, (int) $matches[1]);
    Response::success('تم حذف الشركة.', ['company' => $company]);
}

if ($route === 'admin/countries' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $country = $adminOps->createCountry($actor, Security::jsonInput());
    Response::success('تمت إضافة الدولة.', ['country' => $country], 201);
}

if (preg_match('#^admin/countries/(\d+)/status$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $country = $adminOps->updateCountryStatus($actor, (int) $matches[1], Security::jsonInput());
    Response::success('تم تحديث حالة الدولة.', ['country' => $country]);
}

if ($route === 'admin/cities' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $city = $adminOps->createCity($actor, Security::jsonInput());
    Response::success('تمت إضافة المدينة.', ['city' => $city], 201);
}

if (preg_match('#^admin/cities/(\d+)/status$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $city = $adminOps->updateCityStatus($actor, (int) $matches[1], Security::jsonInput());
    Response::success('تم تحديث حالة المدينة.', ['city' => $city]);
}

if (preg_match('#^admin/cities/(\d+)$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $city = $adminOps->updateCity($actor, (int) $matches[1], Security::jsonInput());
    Response::success('تم تعديل المدينة.', ['city' => $city]);
}

if (preg_match('#^admin/cities/(\d+)$#', $route, $matches) === 1 && $method === 'DELETE') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $city = $adminOps->deleteCity($actor, (int) $matches[1]);
    Response::success('تم حذف المدينة.', ['city' => $city]);
}

if (preg_match('#^admin/companies/(\d+)/media$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $media = $adminOps->uploadCompanyMedia($actor, (int) $matches[1], (string) ($_POST['slot'] ?? ''), $_FILES['file'] ?? []);
    Response::success('تم حفظ وسائط الشركة.', ['media' => $media]);
}

if (preg_match('#^admin/companies/(\d+)/gallery$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $imageOrder = filter_var($_POST['image_order'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1, 'max_range' => 6]]);
    if ($imageOrder === false) {
        Response::error('موضع صورة المعرض مطلوب بين 1 و6.', 'VALIDATION_ERROR', 422);
    }
    $media = $adminOps->uploadCompanyGalleryImage($actor, (int) $matches[1], (int) $imageOrder, $_FILES['file'] ?? []);
    Response::success('تم حفظ صورة المعرض.', ['media' => $media]);
}

if (preg_match('#^admin/companies/(\d+)/gallery$#', $route, $matches) === 1 && $method === 'GET') {
    $actor = $auth->requireUser();
    $adminOps->assertCompanyGalleryAccess($actor, (int) $matches[1]);
    Response::success('تم جلب معرض الشركة.', ['items' => $adminOps->companyGallery((int) $matches[1])]);
}

if (preg_match('#^admin/company-gallery/(\d+)$#', $route, $matches) === 1 && $method === 'DELETE') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $image = $adminOps->deleteCompanyGalleryImage($actor, (int) $matches[1]);
    Response::success('تم حذف صورة المعرض.', ['image' => $image]);
}

if ($route === 'admin/countries' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $country = $adminOps->createCountry($actor, Security::jsonInput());
    Response::success('تمت إضافة الدولة.', ['country' => $country], 201);
}

if (preg_match('#^admin/countries/(\\d+)$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $country = $adminOps->updateCountry($actor, (int) $matches[1], Security::jsonInput());
    Response::success('تم تعديل الدولة.', ['country' => $country]);
}

if (preg_match('#^admin/countries/(\\d+)/status$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $country = $adminOps->updateCountryStatus($actor, (int) $matches[1], Security::jsonInput());
    Response::success('تم تحديث حالة الدولة.', ['country' => $country]);
}

if (preg_match('#^admin/countries/(\\d+)$#', $route, $matches) === 1 && $method === 'DELETE') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $country = $adminOps->deleteCountry($actor, (int) $matches[1]);
    Response::success('تم حذف الدولة.', ['country' => $country]);
}

if (preg_match('#^admin/references/(currencies|exchange-rates)$#', $route, $matches) === 1 && $method === 'GET') {
    $actor = $auth->requirePermissions(['manage_settings']);
    Response::success('تم جلب البيانات المرجعية.', ['items' => $adminOps->references($actor, $matches[1])]);
}

if (preg_match('#^admin/references/(currencies|exchange-rates)/(\d+)/status$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_settings']);
    Response::success('تم تحديث حالة البيانات المرجعية.', ['item' => $adminOps->updateReferenceStatus($actor, $matches[1], (int) $matches[2], Security::jsonInput())]);
}

if (preg_match('#^admin/references/(countries|cities|stations|currencies|exchange-rates)$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $reference = $adminOps->createReference($actor, $matches[1], Security::jsonInput());
    Response::success('تمت إضافة البيانات المرجعية.', ['reference' => $reference], 201);
}

if (preg_match('#^admin/references/stations/(\d+)/status$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    Response::success('تم تحديث حالة المحطة.', ['item' => $adminOps->updateStationStatus($actor, (int) $matches[1], Security::jsonInput())]);
}

if (preg_match('#^admin/references/stations/(\d+)$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    Response::success('تم تعديل بيانات المحطة.', ['station' => $adminOps->updateStation($actor, (int) $matches[1], Security::jsonInput())]);
}

if (preg_match('#^admin/references/stations/(\d+)$#', $route, $matches) === 1 && $method === 'DELETE') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    Response::success('تم حذف المحطة.', ['station' => $adminOps->deleteStation($actor, (int) $matches[1])]);
}

if (preg_match('#^admin/references/(currencies|exchange-rates)/(\d+)$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    Response::success('تم تعديل البيانات المرجعية.', ['item' => $adminOps->updateReference($actor, $matches[1], (int) $matches[2], Security::jsonInput())]);
}

if (preg_match('#^admin/references/(currencies|exchange-rates)/(\d+)$#', $route, $matches) === 1 && $method === 'DELETE') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    Response::success('تم حذف البيانات المرجعية.', ['item' => $adminOps->deleteReference($actor, $matches[1], (int) $matches[2])]);
}

if (preg_match('#^admin/users/(\d+)/roles$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $assignment = $adminOps->assignUserRole($actor, (int) $matches[1], Security::jsonInput());
    Response::success('تم تعيين الدور للمستخدم.', ['assignment' => $assignment], 201);
}

if (preg_match('#^admin/roles/(\d+)/permissions$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $role = $adminOps->updateRolePermissions($actor, (int) $matches[1], Security::jsonInput());
    Response::success('تم تحديث صلاحيات الدور.', ['role' => $role]);
}

if ($route === 'admin/routes' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $routeItem = $adminOps->createRoute($actor, Security::jsonInput());
    Response::success('تم إنشاء المسار الرئيسي.', ['route' => $routeItem], 201);
}

if (preg_match('#^admin/routes/(\d+)$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $routeItem = $adminOps->updateRoute($actor, (int) $matches[1], Security::jsonInput());
    Response::success('تم تعديل المسار الرئيسي.', ['route' => $routeItem]);
}

if (preg_match('#^admin/routes/(\d+)/status$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $routeItem = $adminOps->updateRouteStatus($actor, (int) $matches[1], Security::jsonInput());
    Response::success('تم تحديث حالة المسار الرئيسي.', ['route' => $routeItem]);
}

if (preg_match('#^admin/routes/(\d+)$#', $route, $matches) === 1 && $method === 'DELETE') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $routeItem = $adminOps->deleteRoute($actor, (int) $matches[1]);
    Response::success('تم حذف المسار الرئيسي.', ['route' => $routeItem]);
}

if ($route === 'admin/subroutes' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $subroute = $adminOps->createSubroute($actor, Security::jsonInput());
    Response::success('تم إنشاء المسار الفرعي وتسعيره.', ['subroute' => $subroute], 201);
}

if (preg_match('#^admin/subroutes/(\d+)$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $subroute = $adminOps->updateSubroute($actor, (int) $matches[1], Security::jsonInput());
    Response::success('تم تعديل المسار الفرعي.', ['subroute' => $subroute]);
}

if (preg_match('#^admin/subroutes/(\d+)/status$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $subroute = $adminOps->updateSubrouteStatus($actor, (int) $matches[1], Security::jsonInput());
    Response::success('تم تحديث حالة المسار الفرعي.', ['subroute' => $subroute]);
}

if (preg_match('#^admin/subroutes/(\d+)$#', $route, $matches) === 1 && $method === 'DELETE') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $subroute = $adminOps->deleteSubroute($actor, (int) $matches[1]);
    Response::success('تم حذف المسار الفرعي.', ['subroute' => $subroute]);
}

if ($route === 'admin/buses' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $bus = $adminOps->createBus($actor, Security::jsonInput());
    Response::success('تم إنشاء الباص ومخطط مقاعده.', ['bus' => $bus], 201);
}

if (preg_match('#^admin/buses/(\d+)$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $bus = $adminOps->updateBus($actor, (int) $matches[1], Security::jsonInput());
    Response::success('تم تعديل الباص.', ['bus' => $bus]);
}

if (preg_match('#^admin/buses/(\d+)/status$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $bus = $adminOps->updateBusStatus($actor, (int) $matches[1], Security::jsonInput());
    Response::success('تم تحديث حالة الباص.', ['bus' => $bus]);
}

if (preg_match('#^admin/buses/(\d+)$#', $route, $matches) === 1 && $method === 'DELETE') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $bus = $adminOps->deleteBus($actor, (int) $matches[1]);
    Response::success('تم حذف الباص.', ['bus' => $bus]);
}

if (preg_match('#^admin/buses/(\d+)/media$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $media = $adminOps->uploadBusMedia($actor, (int) $matches[1], (string) ($_POST['slot'] ?? ''), $_FILES['file'] ?? []);
    Response::success('تم حفظ صورة الباص.', ['media' => $media]);
}

if ($route === 'admin/drivers' && $method === 'GET') {
    $actor = $auth->requireUser();
    Response::success('تم جلب السائقين.', ['drivers' => $adminOps->drivers($actor)]);
}

if ($route === 'admin/drivers' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $driver = $adminOps->createDriver($actor, Security::jsonInput());
    Response::success('تم إضافة السائق.', ['driver' => $driver], 201);
}

if (preg_match('#^admin/drivers/(\d+)$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $driver = $adminOps->updateDriver($actor, (int) $matches[1], Security::jsonInput());
    Response::success('تم تعديل بيانات السائق.', ['driver' => $driver]);
}

if (preg_match('#^admin/drivers/(\d+)/status$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $driver = $adminOps->updateDriverStatus($actor, (int) $matches[1], Security::jsonInput());
    Response::success('تم تحديث حالة السائق.', ['driver' => $driver]);
}

if (preg_match('#^admin/drivers/(\d+)$#', $route, $matches) === 1 && $method === 'DELETE') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $driver = $adminOps->deleteDriver($actor, (int) $matches[1]);
    Response::success('تم حذف السائق.', ['driver' => $driver]);
}

if (preg_match('#^admin/routes/(\d+)/stops$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $stop = $adminOps->addRouteStop($actor, (int) $matches[1], Security::jsonInput());
    Response::success('تمت إضافة محطة وإعادة بناء مقاطع المسار.', ['stop' => $stop], 201);
}

if ($route === 'admin/segment-prices' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $price = $adminOps->createSegmentPrice($actor, Security::jsonInput());
    Response::success('تمت إضافة سعر المقطع.', ['price' => $price], 201);
}

if ($route === 'admin/trips' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $trip = $adminOps->createTrip($actor, Security::jsonInput());
    Response::success('تم إنشاء الرحلة ونسخ المقاعد والأسعار الحالية.', ['trip' => $trip], 201);
}

if ($route === 'admin/trips/recurring/preview' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $preview = $adminOps->previewRecurringTrips($actor, Security::jsonInput());
    Response::success('تمت معاينة الرحلات المتكررة.', ['preview' => $preview]);
}

if ($route === 'admin/trips/recurring' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $result = $adminOps->createRecurringTrips($actor, Security::jsonInput());
    Response::success('تم إنشاء الرحلات المتكررة ونسخ المقاعد والأسعار الحالية.', ['result' => $result], 201);
}

if ($route === 'admin/trips/prices/preview' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $preview = $adminOps->previewTripPriceUpdate($actor, Security::jsonInput());
    Response::success('تمت معاينة أسعار الرحلات المحددة.', ['preview' => $preview]);
}

if ($route === 'admin/trips/prices' && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $result = $adminOps->applyTripPriceUpdate($actor, Security::jsonInput());
    Response::success('تم حفظ أسعار الرحلات المحددة.', ['result' => $result]);
}

if ($route === 'admin/trips/bulk/preview' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $preview = $adminOps->previewBulkTripUpdate($actor, Security::jsonInput());
    Response::success('تمت معاينة التعديل الجماعي للرحلات.', ['preview' => $preview]);
}

if ($route === 'admin/trips/bulk' && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $result = $adminOps->applyBulkTripUpdate($actor, Security::jsonInput());
    Response::success('تم تطبيق التعديل الجماعي على الرحلات.', ['result' => $result]);
}

if (preg_match('#^admin/trips/(\d+)$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $trip = $adminOps->updateTrip($actor, (int) $matches[1], Security::jsonInput());
    Response::success('تم تعديل الرحلة.', ['trip' => $trip]);
}

if (preg_match('#^admin/trips/(\d+)/status$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $trip = $adminOps->updateTripStatus($actor, (int) $matches[1], Security::jsonInput());
    Response::success('تم تحديث حالة الرحلة.', ['trip' => $trip]);
}

if (preg_match('#^admin/trips/(\d+)$#', $route, $matches) === 1 && $method === 'DELETE') {
    Security::assertCsrf();
    $actor = $auth->requireUser();
    $trip = $adminOps->deleteTrip($actor, (int) $matches[1]);
    Response::success('تم حذف الرحلة.', ['trip' => $trip]);
}

if ($route === 'dashboard/summary' && $method === 'GET') {
    $actor = $auth->requireUser();
    Response::success('تم جلب مؤشرات لوحة التحكم.', ['summary' => $dashboard->summary($actor)]);
}

if ($route === 'dashboard/overview' && $method === 'GET') {
    $actor = $auth->requireUser();
    $filters = [
        'period' => $_GET['period'] ?? 'this_month',
        'company_id' => $_GET['company_id'] ?? null,
        'agent_id' => $_GET['agent_id'] ?? null,
        'route_id' => $_GET['route_id'] ?? null,
        'route_subroute_id' => $_GET['route_subroute_id'] ?? null,
        'currency_id' => $_GET['currency_id'] ?? null,
        'start_date' => $_GET['start_date'] ?? null,
        'end_date' => $_GET['end_date'] ?? null,
    ];
    Response::success('تم جلب بيانات لوحة التحكم المتقدمة.', ['overview' => $dashboard->overview($actor, $filters)]);
}

if ($route === 'reports/overview' && $method === 'GET') {
    $actor = $auth->requireUser();
    $filters = [
        'country_id' => $_GET['country_id'] ?? null,
        'company_id' => $_GET['company_id'] ?? null,
        'agent_id' => $_GET['agent_id'] ?? null,
        'currency_id' => $_GET['currency_id'] ?? null,
        'trip_id' => $_GET['trip_id'] ?? null,
        'start_date' => $_GET['start_date'] ?? null,
        'end_date' => $_GET['end_date'] ?? null,
    ];
    Response::success('تم جلب التقرير حسب عوامل التصفية المحددة.', ['report' => $dashboard->report($actor, $filters)]);
}

if ($route === 'admin/sidebar-badges' && $method === 'GET') {
    $actor = $auth->requireUser();
    $statement = $database->pdo()->prepare("SELECT type, COUNT(*) AS total FROM notifications WHERE user_id = :user_id AND read_at IS NULL AND type IN ('new_booking', 'new_customer') GROUP BY type");
    $statement->execute(['user_id' => $actor['id']]);
    $badges = ['bookings' => 0, 'customers' => 0];
    foreach ($statement->fetchAll() as $row) {
        $key = $row['type'] === 'new_customer' ? 'customers' : 'bookings';
        $badges[$key] = (int) ($row['total'] ?? 0);
    }
    Response::success('تم جلب عدادات الشريط الجانبي.', ['badges' => $badges]);
}

if ($route === 'notifications' && $method === 'GET') {
    $actor = $auth->requireUser();
    $statement = $database->pdo()->prepare('SELECT id, type, title_ar, body_ar, reference_type, reference_id, read_at, created_at FROM notifications WHERE user_id = :user_id ORDER BY created_at DESC LIMIT 100');
    $statement->execute(['user_id' => $actor['id']]);
    $unread = $database->pdo()->prepare('SELECT COUNT(*) FROM notifications WHERE user_id = :user_id AND read_at IS NULL');
    $unread->execute(['user_id' => $actor['id']]);
    Response::success('تم جلب الإشعارات.', ['items' => $statement->fetchAll(), 'unread_count' => (int) $unread->fetchColumn()]);
}

if (preg_match('#^notifications/(\d+)/read$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrfOrBearer();
    $actor = $auth->requireUser();
    $statement = $database->pdo()->prepare('UPDATE notifications SET read_at = NOW() WHERE id = :id AND user_id = :user_id');
    $statement->execute(['id' => $matches[1], 'user_id' => $actor['id']]);
    if ($statement->rowCount() === 0) {
        Response::error('الإشعار المطلوب غير موجود.', 'NOT_FOUND', 404);
    }
    Response::success('تم تعليم الإشعار كمقروء.');
}

// ===================== إعدادات عامة يستهلكها الموقع وتطبيق Android (المرحلة 5) =====================

if ($route === 'settings/registration' && $method === 'GET') {
    $regSettingsPayload = $registrationSettings->publicSettings();
    $regSettingsPayload['password_policy'] = PasswordPolicy::settings($database);
    Response::success('تم جلب إعدادات التسجيل.', ['settings' => $regSettingsPayload]);
}

if ($route === 'settings/login-methods' && $method === 'GET') {
    Response::success('تم جلب طرق الدخول المتاحة.', ['settings' => $loginSettings->publicSettings()]);
}

if ($route === 'settings/passenger-fields' && $method === 'GET') {
    $context = [
        'nationality_code' => (string) ($_GET['nationality_code'] ?? $_GET['nationality'] ?? ''),
        'visa_type_id' => (int) ($_GET['visa_type_id'] ?? 0),
    ];
    $channel = (string) ($_GET['channel'] ?? 'app') === 'site' ? 'site' : 'app';
    Response::success('تم جلب حقول المسافرين.', ['items' => $passengerFields->publicDefinitions($channel, $context)]);
}

if ($route === 'settings/visa-types' && $method === 'GET') {
    Response::success('تم جلب أنواع التأشيرات.', ['items' => $visaTypes->publicList()]);
}

if ($route === 'settings/passport-rules' && $method === 'GET') {
    Response::success('تم جلب قواعد رقم الجواز.', ['rules' => $passportRules->publicRules()]);
}

if ($route === 'settings/ticket-template' && $method === 'GET') {
    $channel = (string) ($_GET['channel'] ?? 'app') === 'site' ? 'site' : 'app';
    Response::success('تم جلب إعدادات قالب التذكرة.', ['template' => $ticketTemplates->publicTemplate($channel)]);
}

if ($route === 'settings/android-app' && $method === 'GET') {
    Response::success('تم جلب إعدادات تطبيق Android.', ['settings' => $androidSettings->publicSettings()]);
}

if ($route === 'settings/android-app/sections' && $method === 'GET') {
    Response::success('تم جلب أقسام التطبيق.', ['items' => $androidSections->publicSections()]);
}

if ($route === 'settings/android-app/home' && $method === 'GET') {
    $category = isset($_GET['category']) ? trim((string) $_GET['category']) : null;
    Response::success('تم جلب محتوى الصفحة الرئيسية.', [
        'items' => $androidSections->publicElements($category !== '' ? $category : null),
        'grouped' => $androidSections->publicMediaByCategory(),
    ]);
}

if ($route === 'settings/android-app/media' && $method === 'GET') {
    $category = isset($_GET['category']) ? trim((string) $_GET['category']) : null;
    $pubSettings = $androidSettings->publicSettings();
    Response::success('تم جلب صور وبنرات التطبيق.', [
        'config_revision' => (int) ($pubSettings['config_revision'] ?? 1),
        'items' => $androidSections->publicElements($category !== '' ? $category : null),
        'grouped' => $androidSections->publicMediaByCategory(),
        'splash_policy' => $pubSettings['splash_policy'] ?? null,
    ]);
}

// حزمة المزامنة الموحّدة لتطبيق Android مع دعم since_revision لتقليل البيانات المنقولة.
if ($route === 'settings/android-app/sync' && $method === 'GET') {
    $sinceRevision = max(0, (int) ($_GET['since_revision'] ?? 0));
    $currentVersion = preg_replace('/[^0-9.]/', '', (string) ($_GET['current'] ?? $_GET['current_version'] ?? '0.0.0')) ?: '0.0.0';
    $currentBuild = max(0, (int) ($_GET['build'] ?? $_GET['build_number'] ?? 0));
    $bundle = $androidSettings->syncBundle($sinceRevision, [
        'version' => $androidVersions->evaluate($currentVersion, $currentBuild),
        'sections' => $androidSections->publicSections(),
        'home_elements' => $androidSections->publicElements(),
        'media' => $androidSections->publicMediaByCategory(),
        'registration' => $registrationSettings->publicSettings(),
        'trip_display' => $tripDisplaySettings->publicDisplaySettings(),
        'trusted_device_policy' => $trustedDevices->publicPolicy(),
        'layouts' => $visualBuilder->publishedLayouts(),
    ]);
    Response::success('تمت مزامنة إعدادات التطبيق.', $bundle);
}

// تصاميم مصمم التطبيق المرئي المنشورة فقط (لا يُعرض أي مسودة للعملاء).
if ($route === 'settings/android-app/layouts' && $method === 'GET') {
    $screen = isset($_GET['screen']) ? trim((string) $_GET['screen']) : null;
    Response::success('تم جلب تصاميم التطبيق المنشورة.', [
        'items' => $visualBuilder->publishedLayouts($screen !== '' ? $screen : null),
    ]);
}

// حالة التطبيق: وضع الصيانة + رقم النسخة + سياسة الأجهزة الموثوقة + الوقت الحالي للتحقق من اتصال الشبكة.
if ($route === 'app/status' && $method === 'GET') {
    $settings = $androidSettings->publicSettings();
    Response::success('تم جلب حالة التطبيق.', [
        'config_revision' => $settings['config_revision'],
        'maintenance_mode' => $settings['maintenance_mode'],
        'maintenance_message' => $settings['maintenance_message'],
        'app_name' => $settings['app_name'],
        'server_time_utc' => (new DateTimeImmutable('now', new DateTimeZone('UTC')))->format('c'),
        'trusted_device_policy' => $trustedDevices->publicPolicy(),
    ]);
}

// فحص إصدار التطبيق: يقارن نسخة التطبيق الحالية ورقم البناء مع أحدث إصدار وأقل إصدار مدعوم.
if ($route === 'app/version' && $method === 'GET') {
    $current = preg_replace('/[^0-9.]/', '', (string) ($_GET['current'] ?? $_GET['current_version'] ?? '0.0.0')) ?: '0.0.0';
    $currentBuild = max(0, (int) ($_GET['build'] ?? $_GET['build_number'] ?? 0));
    Response::success('تم تقييم حالة الإصدار.', ['version' => $androidVersions->evaluate($current, $currentBuild)]);
}

// استقبال تقارير أخطاء تطبيق Android (مصادقة اختيارية: يربط التقرير بالمستخدم إن كان مسجّلًا).
if ($route === 'app/error-reports' && $method === 'POST') {
    $actor = $auth->currentUser();
    Response::success('تم استلام تقرير الخطأ.', ['report' => $androidErrors->report($actor, Security::jsonInput())], 201);
}

if ($route === 'timezones' && $method === 'GET') {
    Response::success('تم جلب المناطق الزمنية.', ['items' => $timezones->list()]);
}

// ===================== حساب العميل: المنطقة الزمنية =====================

if ($route === 'me/timezone' && $method === 'GET') {
    $actor = $auth->requireUser();
    Response::success('تم جلب المنطقة الزمنية.', $timezones->get($actor));
}

if ($route === 'me/timezone' && $method === 'PUT') {
    Security::assertCsrfOrBearer();
    $actor = $auth->requireUser();
    Response::success('تم حفظ المنطقة الزمنية.', $timezones->update($actor, Security::jsonInput()));
}

// ===================== المسافرون المحفوظون (حساب العميل) =====================

if ($route === 'me/passengers' && $method === 'GET') {
    $actor = $auth->requireUser();
    Response::success('تم جلب المسافرين المحفوظين.', ['items' => $savedPassengers->listForCustomer($actor)]);
}

if ($route === 'me/passengers' && $method === 'POST') {
    Security::assertCsrfOrBearer();
    $actor = $auth->requireUser();
    Response::success('تم حفظ المسافر.', ['passenger' => $savedPassengers->create($actor, Security::jsonInput())], 201);
}

if (preg_match('#^me/passengers/(\d+)$#', $route, $matches) === 1 && $method === 'GET') {
    $actor = $auth->requireUser();
    Response::success('تم جلب بيانات المسافر.', ['passenger' => $savedPassengers->get($actor, (int) $matches[1])]);
}

if (preg_match('#^me/passengers/(\d+)$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrfOrBearer();
    $actor = $auth->requireUser();
    Response::success('تم تعديل بيانات المسافر.', ['passenger' => $savedPassengers->update($actor, (int) $matches[1], Security::jsonInput())]);
}

if (preg_match('#^me/passengers/(\d+)$#', $route, $matches) === 1 && $method === 'DELETE') {
    Security::assertCsrfOrBearer();
    $actor = $auth->requireUser();
    $savedPassengers->delete($actor, (int) $matches[1]);
    Response::success('تم حذف المسافر المحفوظ.');
}

// ===================== رفع صورة الجواز (رفع آمن غير قابل للتنفيذ المباشر) =====================

if ($route === 'documents/passport' && $method === 'POST') {
    Security::assertCsrfOrBearer();
    $actor = $auth->requireUser();
    $passengerId = filter_var($_POST['passenger_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]) ?: null;
    $bookingId = filter_var($_POST['booking_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]) ?: null;
    $document = $secureDocuments->storePassportImage($actor, $_FILES['file'] ?? [], $passengerId, $bookingId);
    Response::success('تم رفع صورة الجواز بأمان.', ['document' => $document], 201);
}

// ===================== الأجهزة الموثوقة (العميل) =====================

if ($route === 'me/devices' && $method === 'GET') {
    $actor = $auth->requireUser();
    Response::success('تم جلب أجهزة الحساب.', ['items' => $trustedDevices->listForUser($actor)]);
}

if ($route === 'me/devices/status' && $method === 'POST') {
    Security::assertCsrfOrBearer();
    $actor = $auth->requireUser();
    $input = Security::jsonInput();
    $identifier = (string) ($input['device_identifier'] ?? '');
    Response::success('تم جلب حالة الجهاز.', ['status' => $trustedDevices->statusForUser($actor, $identifier)]);
}

// يُستدعى بعد نجاح التحقق من OTP لتوثيق الجهاز وإصدار رمز ثقة.
if ($route === 'me/devices/trust' && $method === 'POST') {
    Security::assertCsrfOrBearer();
    $actor = $auth->requireUser();
    $input = Security::jsonInput();
    $identifier = (string) ($input['device_identifier'] ?? '');
    Response::success('تم توثيق الجهاز.', ['device' => $trustedDevices->trustDevice($actor, $identifier, $input)], 201);
}

if ($route === 'me/devices/untrust' && $method === 'POST') {
    Security::assertCsrfOrBearer();
    $actor = $auth->requireUser();
    $input = Security::jsonInput();
    $trustedDevices->untrust($actor, (string) ($input['device_identifier'] ?? ''));
    Response::success('تم إلغاء توثيق الجهاز.');
}

// ===================== الإدارة: الأجهزة الموثوقة =====================

if ($route === 'admin/trusted-devices' && $method === 'GET') {
    $actor = $auth->requirePermissions(['manage_trusted_devices']);
    Response::success('تم جلب الأجهزة الموثوقة.', ['items' => $trustedDevices->listAll($actor, $_GET)]);
}

if ($route === 'admin/trusted-devices/policy' && $method === 'GET') {
    $actor = $auth->requirePermissions(['manage_trusted_devices']);
    Response::success('تم جلب سياسة الأجهزة الموثوقة.', ['policy' => $trustedDevices->policy($actor)]);
}

if (preg_match('#^admin/trusted-devices/(\d+)/([A-Za-z0-9._-]{1,64})/untrust$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_trusted_devices']);
    $trustedDevices->adminUntrust($actor, (int) $matches[1], $matches[2]);
    Response::success('تم إلغاء توثيق الجهاز من قبل الإدارة.');
}

// ===================== الإدارة: إعدادات التسجيل =====================

if ($route === 'admin/settings/registration' && $method === 'GET') {
    $actor = $auth->requirePermissions(['manage_registration_settings']);
    Response::success('تم جلب إعدادات التسجيل.', ['settings' => $registrationSettings->get($actor)]);
}

if ($route === 'admin/settings/registration' && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_registration_settings']);
    Response::success('تم حفظ إعدادات التسجيل.', ['settings' => $registrationSettings->update($actor, Security::jsonInput())]);
}

// ===================== الإدارة: حقول المسافرين الديناميكية =====================

if ($route === 'admin/passenger-fields' && $method === 'GET') {
    $actor = $auth->requirePermissions(['manage_passenger_fields']);
    Response::success('تم جلب حقول المسافرين.', ['items' => $passengerFields->definitions($actor)]);
}

if ($route === 'admin/passenger-fields' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_passenger_fields']);
    Response::success('تمت إضافة الحقل.', ['field' => $passengerFields->create($actor, Security::jsonInput())], 201);
}

if ($route === 'admin/passenger-fields/reorder' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_passenger_fields']);
    $input = Security::jsonInput();
    Response::success('تم إعادة ترتيب الحقول.', ['items' => $passengerFields->reorder($actor, $input['order'] ?? [])]);
}

if (preg_match('#^admin/passenger-fields/(\d+)/toggle$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_passenger_fields']);
    Response::success('تم تحديث حالة الحقل.', ['field' => $passengerFields->toggle($actor, (int) $matches[1])]);
}

if (preg_match('#^admin/passenger-fields/(\d+)$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_passenger_fields']);
    Response::success('تم تعديل الحقل.', ['field' => $passengerFields->update($actor, (int) $matches[1], Security::jsonInput())]);
}

if (preg_match('#^admin/passenger-fields/(\d+)$#', $route, $matches) === 1 && $method === 'DELETE') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_passenger_fields']);
    $passengerFields->delete($actor, (int) $matches[1]);
    Response::success('تم حذف الحقل.');
}

// ===================== الإدارة: أنواع التأشيرات =====================

if ($route === 'admin/visa-types' && $method === 'GET') {
    $actor = $auth->requirePermissions(['manage_visa_types']);
    Response::success('تم جلب أنواع التأشيرات.', ['items' => $visaTypes->list($actor, (string) ($_GET['active_only'] ?? '') === '1')]);
}

if ($route === 'admin/visa-types' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_visa_types']);
    Response::success('تمت إضافة نوع التأشيرة.', ['visa_type' => $visaTypes->create($actor, Security::jsonInput())], 201);
}

if (preg_match('#^admin/visa-types/(\d+)/toggle$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_visa_types']);
    Response::success('تم تحديث حالة نوع التأشيرة.', ['visa_type' => $visaTypes->toggle($actor, (int) $matches[1])]);
}

if (preg_match('#^admin/visa-types/(\d+)$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_visa_types']);
    Response::success('تم تعديل نوع التأشيرة.', ['visa_type' => $visaTypes->update($actor, (int) $matches[1], Security::jsonInput())]);
}

// ===================== الإدارة: قواعد رقم الجواز =====================

if ($route === 'admin/passport-rules' && $method === 'GET') {
    $actor = $auth->requirePermissions(['manage_passport_rules']);
    Response::success('تم جلب قواعد رقم الجواز.', ['rules' => $passportRules->list($actor), 'general' => $passportRules->general($actor)]);
}

if ($route === 'admin/passport-rules/general' && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_passport_rules']);
    Response::success('تم حفظ القاعدة العامة.', ['general' => $passportRules->updateGeneral($actor, Security::jsonInput())]);
}

if (preg_match('#^admin/passport-rules/countries/(\d+)$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_passport_rules']);
    Response::success('تم حفظ قاعدة الجواز للدولة.', ['rule' => $passportRules->upsertForCountry($actor, (int) $matches[1], Security::jsonInput())]);
}

if (preg_match('#^admin/passport-rules/countries/(\d+)$#', $route, $matches) === 1 && $method === 'DELETE') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_passport_rules']);
    $passportRules->deleteForCountry($actor, (int) $matches[1]);
    Response::success('تم حذف قاعدة الجواز للدولة.');
}

// ===================== الإدارة: قوالب تصميم التذاكر =====================

if ($route === 'admin/ticket-templates' && $method === 'GET') {
    $actor = $auth->requirePermissions(['manage_ticket_templates']);
    Response::success('تم جلب قوالب التذاكر.', ['items' => $ticketTemplates->list($actor)]);
}

if ($route === 'admin/ticket-templates' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_ticket_templates']);
    Response::success('تم إنشاء القالب.', ['template' => $ticketTemplates->create($actor, Security::jsonInput())], 201);
}

if (preg_match('#^admin/ticket-templates/(\d+)/duplicate$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_ticket_templates']);
    Response::success('تم نسخ القالب.', ['template' => $ticketTemplates->duplicate($actor, (int) $matches[1])], 201);
}

if (preg_match('#^admin/ticket-templates/(\d+)/default$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_ticket_templates']);
    Response::success('تم تعيين القالب الافتراضي.', ['template' => $ticketTemplates->setDefault($actor, (int) $matches[1])]);
}

if (preg_match('#^admin/ticket-templates/(\d+)/toggle$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_ticket_templates']);
    Response::success('تم تحديث حالة القالب.', ['template' => $ticketTemplates->toggle($actor, (int) $matches[1])]);
}

if (preg_match('#^admin/ticket-templates/(\d+)$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_ticket_templates']);
    Response::success('تم تعديل القالب.', ['template' => $ticketTemplates->update($actor, (int) $matches[1], Security::jsonInput())]);
}

if (preg_match('#^admin/ticket-templates/(\d+)$#', $route, $matches) === 1 && $method === 'DELETE') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_ticket_templates']);
    $ticketTemplates->delete($actor, (int) $matches[1]);
    Response::success('تم حذف القالب.');
}

// ===================== الإدارة: إعدادات تطبيق Android =====================

if ($route === 'admin/android-app' && $method === 'GET') {
    $actor = $auth->requirePermissions(['manage_android_app']);
    Response::success('تم جلب إعدادات تطبيق Android.', ['settings' => $androidSettings->get($actor)]);
}

if ($route === 'admin/android-app' && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_android_app']);
    Response::success('تم حفظ إعدادات تطبيق Android.', ['settings' => $androidSettings->update($actor, Security::jsonInput())]);
}

if ($route === 'admin/android-app/media' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_android_app']);
    $media = $androidSettings->uploadImage($actor, (string) ($_POST['slot'] ?? ''), $_FILES['file'] ?? []);
    Response::success('تم رفع صورة تطبيق Android.', ['media' => $media, 'csrf_token' => Security::csrfToken()]);
}

if ($route === 'admin/android-app/test-connection' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_android_connection']);
    Response::success('تم تنفيذ اختبار الاتصال.', ['result' => $androidSettings->testConnection($actor, Security::jsonInput())]);
}

if ($route === 'admin/android-app/overview' && $method === 'GET') {
    $actor = $auth->requirePermissions(['manage_android_app']);
    Response::success('تم جلب ملخص تطبيق Android.', ['overview' => $androidSettings->getOverview($actor, $androidVersions, $androidErrors)]);
}
if ($route === 'admin/android-app/builder' && $method === 'GET') {
    $actor = $auth->requirePermissions(['manage_android_app']);
    $screenKey = trim((string) ($_GET['screen'] ?? 'home')) ?: 'home';
    Response::success('تم جلب بيانات مصمم التطبيق المرئي.', $visualBuilder->getWorkspace($actor, $screenKey));
}
if ($route === 'admin/android-app/builder/draft' && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_android_app']);
    Response::success('تم حفظ مسودة التصميم.', ['draft' => $visualBuilder->saveDraft($actor, Security::jsonInput())]);
}
if ($route === 'admin/android-app/builder/publish' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_android_app']);
    Response::success('تم نشر التصميم وتحديث مراجعة التطبيق.', ['published' => $visualBuilder->publish($actor, Security::jsonInput())]);
}
if ($route === 'admin/android-app/builder/rollback' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_android_app']);
    $input = Security::jsonInput();
    $layoutId = (int) ($input['layout_id'] ?? $input['id'] ?? 0);
    $reason = (string) ($input['reason'] ?? '');
    Response::success('تمت استعادة الإصدار السابق من التصميم.', ['published' => $visualBuilder->rollback($actor, $layoutId, $reason)]);
}

if ($route === 'admin/android-app/registry' && $method === 'GET') {
    $actor = $auth->requirePermissions(['manage_android_app']);
    Response::success('تم جلب سجل الإعدادات والتصنيف.', ['items' => $androidSettings->getRegistry($actor)]);
}

if ($route === 'admin/android-app/history' && $method === 'GET') {
    $actor = $auth->requirePermissions(['manage_android_app']);
    $limit = max(1, min(100, (int) ($_GET['limit'] ?? 40)));
    Response::success('تم جلب سجل التغييرات.', ['items' => $androidSettings->getHistory($actor, $limit)]);
}

if ($route === 'admin/android-app/rollback' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_android_app']);
    $input = Security::jsonInput();
    $logId = (int) ($input['audit_log_id'] ?? $input['log_id'] ?? 0);
    $reason = (string) ($input['reason'] ?? '');
    Response::success('تم التراجع إلى النسخة السابقة.', ['settings' => $androidSettings->rollback($actor, $logId, $reason)]);
}

if ($route === 'admin/android-app/reset-defaults' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_android_app']);
    $input = Security::jsonInput();
    $reason = (string) ($input['reason'] ?? '');
    Response::success('تمت إعادة ضبط الإعدادات الافتراضية الآمنة.', ['settings' => $androidSettings->resetDefaults($actor, $reason)]);
}

if ($route === 'admin/android-app/versions' && $method === 'GET') {
    $actor = $auth->requirePermissions(['manage_app_versions']);
    Response::success('تم جلب إصدارات التطبيق.', ['version' => $androidVersions->get($actor)]);
}

if ($route === 'admin/android-app/versions' && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_app_versions']);
    Response::success('تم حفظ إصدارات التطبيق.', ['version' => $androidVersions->update($actor, Security::jsonInput())]);
}

if ($route === 'admin/android-app/releases' && $method === 'GET') {
    $actor = $auth->requirePermissions(['manage_app_versions']);
    Response::success('تم جلب سجل الإصدارات.', $androidVersions->listReleases($actor));
}

if ($route === 'admin/android-app/releases' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_app_versions']);
    Response::success('تم تسجيل الإصدار الجديد.', $androidVersions->createRelease($actor, Security::jsonInput()), 201);
}

if (preg_match('#^admin/android-app/releases/(\d+)/toggle$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_app_versions']);
    Response::success('تم تحديث حالة الإصدار.', $androidVersions->toggleRelease($actor, (int) $matches[1]));
}

// ===================== الإدارة: أقسام التطبيق =====================

if ($route === 'admin/android-app/sections' && $method === 'GET') {
    $actor = $auth->requirePermissions(['manage_android_app']);
    Response::success('تم جلب أقسام التطبيق.', ['items' => $androidSections->listSections($actor)]);
}

if ($route === 'admin/android-app/sections' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_android_app']);
    Response::success('تمت إضافة القسم.', ['section' => $androidSections->createSection($actor, Security::jsonInput())], 201);
}

if ($route === 'admin/android-app/sections/reorder' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_android_app']);
    $input = Security::jsonInput();
    Response::success('تم إعادة ترتيب الأقسام.', ['items' => $androidSections->reorderSections($actor, $input['order'] ?? [])]);
}

if (preg_match('#^admin/android-app/sections/(\d+)/toggle$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_android_app']);
    Response::success('تم تحديث حالة القسم.', ['section' => $androidSections->toggleSection($actor, (int) $matches[1])]);
}

if (preg_match('#^admin/android-app/sections/(\d+)$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_android_app']);
    Response::success('تم تعديل القسم.', ['section' => $androidSections->updateSection($actor, (int) $matches[1], Security::jsonInput())]);
}

if (preg_match('#^admin/android-app/sections/(\d+)$#', $route, $matches) === 1 && $method === 'DELETE') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_android_app']);
    $androidSections->deleteSection($actor, (int) $matches[1]);
    Response::success('تم حذف القسم.');
}

// ===================== الإدارة: عناصر الصفحة الرئيسية =====================

if ($route === 'admin/android-app/media-overview' && $method === 'GET') {
    $actor = $auth->requirePermissions(['manage_android_app']);
    Response::success('تم جلب ملخص صور التطبيق.', $androidSections->mediaOverview($actor, $references));
}

if ($route === 'admin/android-app/home-elements' && $method === 'GET') {
    $actor = $auth->requirePermissions(['manage_android_app']);
    Response::success('تم جلب عناصر وصور التطبيق.', ['items' => $androidSections->listElements($actor, $_GET)]);
}

if ($route === 'admin/android-app/home-elements' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_android_app']);
    Response::success('تمت إضافة العنصر.', ['element' => $androidSections->createElement($actor, Security::jsonInput())], 201);
}

if (preg_match('#^admin/android-app/home-elements/(\d+)/media$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_android_app']);
    $media = $androidSections->uploadElementImage($actor, (int) $matches[1], $_FILES['file'] ?? []);
    Response::success('تم رفع صورة عنصر الصفحة الرئيسية.', ['media' => $media, 'csrf_token' => Security::csrfToken()]);
}

if (preg_match('#^admin/android-app/home-elements/(\d+)/duplicate$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_android_app']);
    Response::success('تم نسخ الإعدادات إلى مسودة جديدة مخفية.', ['element' => $androidSections->duplicateElement($actor, (int) $matches[1])], 201);
}

if (preg_match('#^admin/android-app/home-elements/(\d+)/usages$#', $route, $matches) === 1 && $method === 'GET') {
    $actor = $auth->requirePermissions(['manage_android_app']);
    Response::success('تم فحص ارتباطات الصورة.', $androidSections->elementUsages($actor, (int) $matches[1]));
}

if ($route === 'admin/android-app/home-elements/reorder' && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_android_app']);
    $input = Security::jsonInput();
    Response::success('تم إعادة ترتيب العناصر.', ['items' => $androidSections->reorderElements($actor, $input['order'] ?? [])]);
}

if (preg_match('#^admin/android-app/home-elements/(\d+)/toggle$#', $route, $matches) === 1 && $method === 'POST') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_android_app']);
    Response::success('تم تحديث حالة العنصر.', ['element' => $androidSections->toggleElement($actor, (int) $matches[1])]);
}

if (preg_match('#^admin/android-app/home-elements/(\d+)$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_android_app']);
    Response::success('تم تعديل العنصر.', ['element' => $androidSections->updateElement($actor, (int) $matches[1], Security::jsonInput())]);
}

if (preg_match('#^admin/android-app/home-elements/(\d+)$#', $route, $matches) === 1 && $method === 'DELETE') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_android_app']);
    $force = (string) ($_GET['force'] ?? '') === '1';
    $androidSections->deleteElement($actor, (int) $matches[1], $force);
    Response::success('تم حذف العنصر.');
}

// ===================== الإدارة: سجل أخطاء التطبيق =====================

if ($route === 'admin/error-reports' && $method === 'GET') {
    $actor = $auth->requirePermissions(['manage_error_reports']);
    Response::success('تم جلب تقارير الأخطاء.', $androidErrors->list($actor, $_GET));
}

if ($route === 'admin/error-reports/stats' && $method === 'GET') {
    $actor = $auth->requirePermissions(['manage_error_reports']);
    Response::success('تم جلب إحصائيات الأخطاء.', ['stats' => $androidErrors->stats($actor)]);
}

if (preg_match('#^admin/error-reports/(\d+)/status$#', $route, $matches) === 1 && $method === 'PUT') {
    Security::assertCsrf();
    $actor = $auth->requirePermissions(['manage_error_reports']);
    $input = Security::jsonInput();
    Response::success('تم تحديث حالة التقرير.', ['report' => $androidErrors->updateStatus($actor, (int) $matches[1], (string) ($input['status'] ?? ''))]);
}

Response::error('المسار المطلوب غير موجود.', 'NOT_FOUND', 404);
