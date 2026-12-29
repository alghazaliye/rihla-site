<?php

declare(strict_types=1);

use App\Includes\Auth;
use App\Includes\Security;

require_once __DIR__ . '/../includes/bootstrap.php';

/** @return array<string, array{title:string, page:string, permissions:list<string>, any:bool}> */
function adminPages(): array
{
    return [
        'dashboard' => ['title' => 'لوحة الإدارة', 'page' => 'home', 'permissions' => [], 'any' => true],
        'system_setup' => ['title' => 'تهيئة النظام', 'page' => 'system_setup', 'permissions' => [], 'any' => true],
        'accounts' => ['title' => 'إدارة الحسابات', 'page' => 'accounts', 'permissions' => [], 'any' => true],
        'countries' => ['title' => 'الدول', 'page' => 'countries', 'permissions' => ['manage_countries'], 'any' => false],
        'currencies' => ['title' => 'العملات', 'page' => 'currencies', 'permissions' => ['manage_settings'], 'any' => false],
        'exchange_rates' => ['title' => 'أسعار الصرف', 'page' => 'exchange_rates', 'permissions' => ['manage_settings'], 'any' => false],
        'companies' => ['title' => 'الشركات', 'page' => 'companies', 'permissions' => ['manage_companies'], 'any' => false],
        'cities' => ['title' => 'المدن', 'page' => 'cities', 'permissions' => ['manage_countries'], 'any' => false],
        'main_routes' => ['title' => 'المسارات الرئيسية', 'page' => 'routes', 'permissions' => ['manage_routes'], 'any' => false],
        'sub_routes' => ['title' => 'المسارات الفرعية', 'page' => 'route_stops', 'permissions' => ['manage_routes'], 'any' => false],
        'stations' => ['title' => 'محطات التشغيل', 'page' => 'stations', 'permissions' => ['manage_routes'], 'any' => false],
        'buses' => ['title' => 'الباصات', 'page' => 'buses', 'permissions' => ['manage_buses'], 'any' => false],
        'drivers' => ['title' => 'السائقون', 'page' => 'drivers', 'permissions' => ['manage_trips', 'manage_buses'], 'any' => true],
        'seats' => ['title' => 'إدارة المقاعد', 'page' => 'seat_management', 'permissions' => ['manage_buses'], 'any' => false],
        'trips' => ['title' => 'الرحلات', 'page' => 'trips', 'permissions' => ['manage_trips'], 'any' => false],
        'bookings' => ['title' => 'الحجوزات', 'page' => 'bookings', 'permissions' => ['view_all_bookings', 'view_company_bookings'], 'any' => true],
        'tickets' => ['title' => 'التذاكر', 'page' => 'tickets', 'permissions' => ['view_all_bookings', 'view_company_bookings'], 'any' => true],
        'customers' => ['title' => 'العملاء', 'page' => 'customers', 'permissions' => ['manage_users'], 'any' => false],
        'security' => ['title' => 'الجلسات والنشاط الأمني', 'page' => 'security', 'permissions' => ['manage_users'], 'any' => false],
        'agents' => ['title' => 'الوكلاء', 'page' => 'agents', 'permissions' => ['manage_agents'], 'any' => false],
        'agent_balances' => ['title' => 'أرصدة الوكلاء', 'page' => 'wallet', 'permissions' => ['manage_payments'], 'any' => false],
        'agent_finance' => ['title' => 'إعدادات الوكلاء المالية', 'page' => 'agent_finance', 'permissions' => ['manage_agents'], 'any' => false],
        'agent_credit' => ['title' => 'شحن رصيد الوكيل', 'page' => 'agent_credit', 'permissions' => ['manage_agents'], 'any' => false],
        'agent_transactions' => ['title' => 'كشف حساب الوكيل', 'page' => 'agent_transactions', 'permissions' => ['manage_agents'], 'any' => false],
        'agent_requests' => ['title' => 'طلبات الوكلاء', 'page' => 'agent_requests', 'permissions' => ['manage_agent_requests', 'approve_agent_requests', 'manage_platform_requests', 'view_request_status'], 'any' => true],
        'fee_policy' => ['title' => 'سياسات الغرامات', 'page' => 'fee_policy', 'permissions' => ['manage_fee_policies', 'manage_platform_policies'], 'any' => true],
        'financial' => ['title' => 'المالية والحسابات', 'page' => 'transactions', 'permissions' => ['manage_payments'], 'any' => false],
        'company_finance' => ['title' => 'كشف حساب الشركة', 'page' => 'company_finance', 'permissions' => ['manage_payments', 'view_financial_reports'], 'any' => true],
        'company_finance_ops' => ['title' => 'السندات والمصروفات', 'page' => 'company_finance_ops', 'permissions' => ['manage_company_finance', 'view_company_finance', 'manage_payments'], 'any' => true],
        'accounting' => ['title' => 'المحاسبة المتكاملة', 'page' => 'accounting', 'permissions' => ['manage_payments', 'view_financial_reports', 'view_company_finance'], 'any' => true],
        'company_staff' => ['title' => 'موظفو الشركة', 'page' => 'company_staff', 'permissions' => ['manage_company_staff', 'manage_users'], 'any' => true],
        'audit' => ['title' => 'سجل التدقيق', 'page' => 'audit_log', 'permissions' => ['view_company_audit', 'manage_users'], 'any' => true],
        'payments' => ['title' => 'المدفوعات', 'page' => 'payments', 'permissions' => ['manage_payments'], 'any' => false],
        'payment_settings' => ['title' => 'إعدادات الدفع', 'page' => 'payment_settings', 'permissions' => ['manage_settings'], 'any' => false],
        'reports' => ['title' => 'التقارير', 'page' => 'reports', 'permissions' => ['view_reports'], 'any' => false],
        'users' => ['title' => 'المستخدمون', 'page' => 'manage', 'permissions' => ['manage_users'], 'any' => false],
        'permissions' => ['title' => 'الصلاحيات', 'page' => 'permissions', 'permissions' => ['manage_roles_permissions'], 'any' => false],
        'settings' => ['title' => 'الإعدادات', 'page' => 'settings', 'permissions' => ['manage_settings'], 'any' => false],
        'cms' => ['title' => 'إدارة المحتوى', 'page' => 'cms', 'permissions' => ['cms.view', 'cms.content.manage', 'cms.components.manage', 'cms.pages.manage', 'cms.media.manage', 'cms.menus.manage', 'cms.seo.manage', 'cms.settings.manage', 'manage_settings'], 'any' => true],
        'design' => ['title' => 'تحرير تصميم الموقع بالكامل', 'page' => 'design', 'permissions' => ['cms.design.manage', 'cms.pages.manage', 'manage_settings'], 'any' => true],
        'otp_settings' => ['title' => 'إعدادات OTP', 'page' => 'otp_settings', 'permissions' => ['manage_settings'], 'any' => false],
        'android_app' => ['title' => 'إدارة تطبيق Android', 'page' => 'android_app', 'permissions' => ['manage_android_app'], 'any' => false],
        'languages' => ['title' => 'إدارة اللغات', 'page' => 'languages', 'permissions' => ['languages.view'], 'any' => false],
        'translations' => ['title' => 'الترجمة المركزية', 'page' => 'translations', 'permissions' => ['translations.view'], 'any' => false],
        'banks' => ['title' => 'البنوك', 'page' => 'banks', 'permissions' => ['manage_settings'], 'any' => false],
        'contact_messages' => ['title' => 'رسائل اتصل بنا', 'page' => 'contact_messages', 'permissions' => ['manage_settings'], 'any' => false],
        'notifications' => ['title' => 'الإشعارات', 'page' => 'notifications', 'permissions' => [], 'any' => true],
    ];
}

/** @param array<string, mixed> $user */
function adminForbidden(array $user, string $title): never
{
    http_response_code(403);
    header('Cache-Control: no-store, private');
?>
    <!doctype html>
    <html lang="ar" dir="rtl">

    <head>
        <meta charset="utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1">
        <title>403 | غير مصرح</title>
        <link href="https://fonts.googleapis.com/css2?family=IBM+Plex+Sans+Arabic:wght@400;500;600;700&family=Tajawal:wght@400;700;900&display=swap" rel="stylesheet">
        <link rel="stylesheet" href="../assets/css/apple-liquid-glass.css?v=20261228-09">
        <script src="../assets/js/apple-ui.js?v=20261212-01"></script>
        <style>
            body {
                margin: 0;
                min-height: 100vh;
                display: grid;
                place-items: center;
                padding: 20px;
            }

            .card {
                max-width: 460px;
                padding: 44px 34px;
                border-radius: 28px;
                background: var(--apple-glass-strong);
                -webkit-backdrop-filter: var(--apple-blur-heavy);
                backdrop-filter: var(--apple-blur-heavy);
                border: 1px solid var(--apple-border-strong);
                text-align: center;
                box-shadow: inset 0 1px 0 var(--apple-glass-rim), var(--apple-shadow-lg);
            }

            .code {
                color: var(--apple-blue);
                font-size: 4rem;
                font-weight: 800;
                line-height: 1.1;
            }

            .card h1 {
                margin: 10px 0;
                font-size: 1.35rem;
                color: var(--apple-text);
            }

            .card p {
                color: var(--apple-text-muted);
                line-height: 1.85;
            }
        </style>
    </head>

    <body>
        <section class="card">
            <div class="code">403</div>
            <h1>ليس لديك صلاحية للوصول إلى <?= Security::escape($title) ?></h1>
            <p>يتم التحقق من الصلاحية في الخادم لحماية بيانات المنصة. يمكنك العودة إلى لوحة التحكم المتاحة لحسابك.</p><a class="btn btn-primary" href="admin.php">العودة إلى لوحة التحكم</a>
        </section>
    </body>

    </html><?php exit;
        }

        /** @return array<string, mixed> */
        function requireAdminPage(string $key): array
        {
            global $database;
            $page = adminPages()[$key] ?? null;
            if ($page === null) {
                http_response_code(404);
                exit('الصفحة غير موجودة.');
            }
            $auth = new Auth($database);
            $user = $auth->currentUser();
            if ($user === null) {
                header('Location: ../login.php?return=' . rawurlencode('admin/' . basename((string) ($_SERVER['SCRIPT_NAME'] ?? 'admin.php'))));
                exit;
            }
            $roles = $user['roles'] ?? [];
            if (array_intersect($roles, ['super_admin', 'company_admin', 'booking_officer', 'accountant', 'support', 'content_manager']) === []) {
                adminForbidden($user, $page['title']);
            }
            if (in_array($key, ['users', 'permissions'], true) && !in_array('super_admin', $roles, true) && !in_array('company_admin', $roles, true)) {
                adminForbidden($user, $page['title']);
            }
            if (!in_array('super_admin', $roles, true) && $page['permissions'] !== []) {
                $granted = array_values(array_intersect($page['permissions'], $user['permissions'] ?? []));
                $allowed = $page['any'] ? $granted !== [] : count($granted) === count($page['permissions']);
                if (!$allowed) {
                    adminForbidden($user, $page['title']);
                }
            }
            return ['user' => $user, 'page' => $page];
        }

        /** @param array<string, mixed> $context */
        function renderAdminPage(array $context): void
        {
            global $database, $languageService;
            $page = $context['page'];
            header('Cache-Control: no-store, private');
            $siteSettings = (new \App\Includes\SiteSettingsService($database))->publicSettings((string) ($languageService->context()['code'] ?? 'ar'));
            $languageContext = $GLOBALS['languageService']->context();
            $languageCode = (string) ($languageContext['code'] ?? 'ar');
            $languageDirection = (string) ($languageContext['direction'] ?? 'rtl');
            $bootstrapCss = (string) ($languageContext['bootstrap_css'] ?? 'https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.rtl.min.css');
            $iconPath = (string) ($siteSettings['icon_path'] ?? '');
            $iconHref = preg_match('#^uploads/[a-z0-9_/-]+\\.(?:jpg|jpeg|png|webp)$#i', $iconPath) === 1 ? '../' . Security::escape($iconPath) . '?v=' . rawurlencode((string) time()) : '';
            $loadSubroutesModule = $page['page'] === 'route_stops';
            $adminPageTitle = $languageService->translate((string) $page['title'], (string) $page['title']);
            $platformTitle = (string) ($siteSettings['site_name'] ?? $siteSettings['site_name_ar'] ?? 'منصة حجوزات الباصات');
            // سطح التصميم بحسب الدور: لوحة شركة النقل سطح مستقل عن لوحة الإدارة العامة.
            // super_admin يبقى على سطح «الإدارة» دائماً، وشركة النقل على سطح «الشركة».
            $adminRoles = (array) ($context['user']['roles'] ?? []);
            $designSurface = (!in_array('super_admin', $adminRoles, true) && in_array('company_admin', $adminRoles, true)) ? 'company' : 'admin';
            ?>
    <!doctype html>
    <html lang="<?= Security::escape($languageCode) ?>" dir="<?= Security::escape($languageDirection) ?>">

    <head>
        <meta charset="utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1">
        <meta name="csrf-token" content="<?= Security::escape(Security::csrfToken()) ?>">
        <title><?= Security::escape($adminPageTitle) ?> | <?= Security::escape($platformTitle) ?></title><?= $iconHref !== '' ? '<link rel="icon" type="image/png" href="' . $iconHref . '">' : '' ?>
        <?= \App\Includes\Seo::brandHeadTags('..') ?>
        <link rel="preconnect" href="https://fonts.googleapis.com">
        <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
        <link href="https://fonts.googleapis.com/css2?family=IBM+Plex+Sans+Arabic:wght@300;400;500;600;700&family=Tajawal:wght@400;500;700;800;900&display=swap" rel="stylesheet">
        <link rel="stylesheet" href="<?= Security::escape($bootstrapCss) ?>">
        <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css">
        <link rel="stylesheet" href="assets.php?asset=main-routes-css&v=20261220-05">
        <link rel="stylesheet" href="../assets/css/app.css?v=20261226-09">
        <link rel="stylesheet" href="../assets/css/admin-seats.css?v=20261213-02">
        <link rel="stylesheet" href="../assets/css/admin-modal-theme.css?v=20261209-01">
        <link rel="stylesheet" href="../assets/css/design-system.css?v=20261228-02"><?= $page['page'] === 'translations' ? '<link rel="stylesheet" href="../assets/css/admin-translations.css?v=20261129-02">' : '' ?>
        <link rel="stylesheet" href="../assets/css/apple-liquid-glass.css?v=20261228-09">
        <script src="../assets/js/apple-ui.js?v=20261212-01"></script>
        <?= \App\Includes\DesignTokenService::headTags($database ?? null, $designSurface) ?>
    </head>

    <body class="dashboard-page" data-api-base="../api/v1" data-language-code="<?= Security::escape($languageCode) ?>" data-language-direction="<?= Security::escape($languageDirection) ?>">
        <main id="app" data-role="admin" data-admin-page="<?= Security::escape($page['page']) ?>"></main>
        <script>
        (function () {
            var app = document.getElementById('app');
            function showDiagnostic(message) {
                if (!app || app.children.length) return;
                var safe = String(message || 'خطأ غير معروف').replace(/[&<>'"]/g, function (character) {
                    return ({'&':'&amp;', '<':'&lt;', '>':'&gt;', "'":'&#39;', '"':'&quot;'}[character]);
                });
                app.innerHTML = '<section class="card login-gate rihla-runtime-error" role="alert"><div class="brand"><span class="brand-mark">⚠️</span><span>هيّا نسافر</span></div><h1 style="margin:24px 0 9px">تعذر تشغيل لوحة الإدارة</h1><p class="muted">تم التقاط خطأ في المتصفح بدل عرض صفحة فارغة.</p><pre dir="ltr" style="white-space:pre-wrap;text-align:left;max-width:760px;margin:16px auto;padding:12px;border-radius:12px;background:rgba(127,127,127,.12);font:12px/1.6 ui-monospace,monospace">' + safe + '</pre><button class="btn btn-primary" type="button" onclick="location.reload()">إعادة المحاولة</button></section>';
                console.error('[Rihla admin bootstrap]', message);
            }
            window.addEventListener('error', function (event) { showDiagnostic(event.error || event.message); });
            window.addEventListener('unhandledrejection', function (event) { showDiagnostic(event.reason && (event.reason.stack || event.reason.message) || event.reason); });
            window.setTimeout(function () { if (app && !app.children.length) showDiagnostic('انتهت مهلة تشغيل لوحة الإدارة. تحقق من تحميل app.js و auth/me.'); }, 15000);
        }());
        </script>
        <script src="../assets/js/qrcode.min.js?v=1" defer></script>
        <script src="../assets/js/qrcode-compat.js?v=1" defer></script>
        <script src="https://cdn.jsdelivr.net/npm/chart.js@4.4.4/dist/chart.umd.min.js" defer></script>
<script src="../assets/js/i18n.js?v=20261222-10" defer></script><?= $page['page'] === 'translations' ? '<script src="../assets/js/admin-translations.js?v=20261129-02" defer></script>' : '' ?><script src="../assets/js/app.js?v=20261229-05" defer></script><?= $page['page'] === 'otp_settings' ? '<script src="../assets/js/admin-otp-settings.js?v=20261222-10" defer></script>' : '' ?><?= $page['page'] === 'settings' ? '<script src="../assets/js/admin-settings-extra.js?v=20261222-10" defer></script>' : '' ?><?= $page['page'] === 'android_app' ? '<script src="../assets/js/admin-visual-builder.js?v=20261227-02" defer></script><script src="../assets/js/admin-android-media.js?v=20261228-01" defer></script><script src="../assets/js/admin-android-app.js?v=20261228-01" defer></script>' : '' ?><?= $loadSubroutesModule ? '<script src="assets.php?asset=subroutes-js&v=20261220-01" defer></script>' : '' ?><script src="assets.php?asset=stations-js&v=20261220-02" defer></script>
        <script src="assets.php?asset=main-routes-js&v=20261220-02" defer></script>

    </body>

    </html><?php
        }
