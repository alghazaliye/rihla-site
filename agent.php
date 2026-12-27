<?php

declare(strict_types=1);
require_once __DIR__ . '/includes/bootstrap.php';

use App\Includes\Auth;
use App\Includes\Security;

// تُخدم صفحات الوكيل عبر مسارات نظيفة متعددة العمق (/agent/bookings)، لذا نشتقّ
// مسار المشروع من مجلد الملف نفسه بدل الاعتماد على SCRIPT_NAME حتى لا تنكسر
// الروابط النسبية للأصول وواجهة API عند أي عمق.
$agentBasePath = '';
$documentRoot = rtrim(str_replace('\\', '/', (string) realpath((string) ($_SERVER['DOCUMENT_ROOT'] ?? ''))), '/');
$moduleRoot = rtrim(str_replace('\\', '/', __DIR__), '/');
if ($documentRoot !== '' && str_starts_with($moduleRoot, $documentRoot)) {
  $agentBasePath = rtrim(substr($moduleRoot, strlen($documentRoot)), '/');
}
$agentBasePath = $agentBasePath === '/' ? '' : $agentBasePath;

// خريطة صفحات الوكيل: معرّف داخلي => عنوان الصفحة. agent.php لوحة التحكم الرئيسية.
// أُزيلت صفحات الإلغاء/تعديل المقاعد/تغيير المسار/التأجيل المنفصلة لأنها أصبحت أنواع
// طلبات تُقدَّم من زر «تقديم طلب» في «حجوزاتي» وتُتابَع من «جميع طلباتي».
$agentPages = [
  'home' => 'لوحة التحكم',
  'bookings' => 'حجوزاتي',
  'book_trip' => 'حجز رحلة جديدة',
  'requests' => 'جميع طلباتي',
  'account_statement' => 'كشف الحساب',
  'wallet' => 'الرصيد والحد الائتماني',
  'payments' => 'سجل المدفوعات',
  'profile' => 'الملف الشخصي',
  'settings' => 'الإعدادات',
];
$agentPage = (string) ($_GET['page'] ?? '');
if (!isset($agentPages[$agentPage])) {
  $agentPage = 'home';
}

// حاجز الأمان على الخادم: لا تُعرض أي صفحة وكيل قبل التحقق من الجلسة وكون الحساب وكيلاً.
$auth = new Auth($database);
$agentUser = $auth->currentUser();
if ($agentUser === null) {
  header('Location: ' . $agentBasePath . '/login.php?return=' . rawurlencode('agent.php'), true, 302);
  exit;
}
$agentRoles = is_array($agentUser['roles'] ?? null) ? $agentUser['roles'] : [];
if (!in_array('agent', $agentRoles, true)) {
  http_response_code(403);
  header('Cache-Control: no-store, private');
  $forbiddenCss = Security::escape($agentBasePath) . '/assets/css/apple-liquid-glass.css?v=20261220-02';
  $forbiddenJs = Security::escape($agentBasePath) . '/assets/js/apple-ui.js?v=20261212-02';
?>
  <!doctype html>
  <html lang="ar" dir="rtl">

  <head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>403 | غير مصرح</title>
    <link rel="stylesheet" href="<?= $forbiddenCss ?>">
    <script src="<?= $forbiddenJs ?>"></script>
    <style>
      body { margin: 0; min-height: 100vh; display: grid; place-items: center; padding: 20px; }
      .card { max-width: 460px; padding: 44px 34px; border-radius: 28px; background: var(--apple-glass-strong); -webkit-backdrop-filter: var(--apple-blur-heavy); backdrop-filter: var(--apple-blur-heavy); border: 1px solid var(--apple-border-strong); text-align: center; box-shadow: inset 0 1px 0 var(--apple-glass-rim), var(--apple-shadow-lg); }
      .code { color: var(--apple-blue); font-size: 4rem; font-weight: 800; line-height: 1.1; }
      .card h1 { margin: 10px 0; font-size: 1.35rem; color: var(--apple-text); }
      .card p { color: var(--apple-text-muted); line-height: 1.85; }
    </style>
  </head>

  <body>
    <section class="card">
      <div class="code">403</div>
      <h1>هذه اللوحة مخصصة لحسابات الوكلاء فقط</h1>
      <p>يتم التحقق من الصلاحية في الخادم لحماية بيانات الوكيل. يمكنك العودة إلى الواجهة المناسبة لحسابك.</p>
      <a class="btn btn-primary" href="<?= Security::escape($agentBasePath) ?>/login.php">تسجيل الدخول بحساب آخر</a>
    </section>
  </body>

  </html><?php
  exit;
}

$languageContext = $languageService->context();
$languageCode = (string) ($languageContext['code'] ?? 'ar');
$languageDirection = (string) ($languageContext['direction'] ?? 'rtl');
$bootstrapCss = (string) ($languageContext['bootstrap_css'] ?? 'https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.rtl.min.css');
?>
<!doctype html>
<html lang="<?= Security::escape($languageCode) ?>" dir="<?= Security::escape($languageDirection) ?>">

<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <meta name="csrf-token" content="<?= Security::escape(Security::csrfToken()) ?>">
  <title><?= Security::escape($agentPages[$agentPage]) ?> | هيّا نسافر</title>
  <?= \App\Includes\Seo::brandHeadTags($agentBasePath) ?>
  <link rel="preconnect" href="https://fonts.googleapis.com">
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
  <link href="https://fonts.googleapis.com/css2?family=IBM+Plex+Sans+Arabic:wght@300;400;500;600;700&family=Tajawal:wght@400;500;700;800;900&display=swap" rel="stylesheet">
  <link rel="stylesheet" href="<?= Security::escape($bootstrapCss) ?>">
  <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css">
  <link rel="stylesheet" href="<?= Security::escape($agentBasePath) ?>/assets/css/app.css?v=20261222-10">
  <link rel="stylesheet" href="<?= Security::escape($agentBasePath) ?>/assets/css/design-system.css?v=20261228-02">
  <link rel="stylesheet" href="<?= Security::escape($agentBasePath) ?>/assets/css/public-template.css?v=20261228-03">
  <link rel="stylesheet" href="<?= Security::escape($agentBasePath) ?>/assets/css/apple-liquid-glass.css?v=20261228-09">
  <style>
    /* تضمين نموذج البحث وبطاقات الرحلات العامة داخل قسم حجز رحلة جديدة في لوحة الوكيل
       دون التأثير على بقية مكوّنات اللوحة (النموذج مُقيّد داخل .agent-public-embed). */
    .rihla-public.agent-public-embed { min-height: 0; background: transparent; }
    .rihla-public.agent-public-embed .search-wrapper { margin: 0; padding: 0; max-width: none; }
    .rihla-public.agent-public-embed .search-card { box-shadow: 0 1px 3px rgb(0 0 0/.08); }
    .rihla-public.agent-public-embed .agent-trip-results { margin-top: 20px; }
    .rihla-public.agent-public-embed .trip-grid { margin: 0; }
    /* بطاقة الرحلة داخل اللوحة: ترتيب رأسي واضح (السعر ثم زر «احجز الآن» بعرض كامل)
       بدل صف سطح المكتب المضغوط الذي يضغط السعر ويُكبّر الزر. */
    .rihla-public.agent-public-embed .approved-trip-card .approved-card-footer {
      flex-direction: column;
      align-items: stretch;
      justify-content: center;
      gap: 16px;
    }
    .rihla-public.agent-public-embed .approved-trip-card .approved-card-footer > div { width: 100%; }
    .rihla-public.agent-public-embed .approved-trip-card .approved-price {
      font-size: 1.5rem;
      white-space: nowrap;
    }
    .rihla-public.agent-public-embed .approved-trip-card .approved-card-footer .approved-book {
      width: 100% !important;
      min-width: 0 !important;
      height: auto !important;
      min-height: 48px !important;
      flex: 0 0 auto !important;
      align-self: stretch !important;
      padding: 11px 18px !important;
      font-size: .9rem !important;
      line-height: 1.25 !important;
      white-space: nowrap !important;
    }
  </style>
  <?= \App\Includes\DesignTokenService::headTags($database ?? null, 'agent') ?>
  <script src="<?= Security::escape($agentBasePath) ?>/assets/js/apple-ui.js?v=20261212-02"></script>
</head>

<body class="dashboard-page" data-api-base="<?= Security::escape($agentBasePath) ?>/api/v1" data-language-code="<?= Security::escape($languageCode) ?>" data-language-direction="<?= Security::escape($languageDirection) ?>">
  <main id="app" data-role="agent" data-admin-page="<?= Security::escape($agentPage) ?>"></main>
  <script src="<?= Security::escape($agentBasePath) ?>/assets/js/qrcode.min.js?v=1" defer></script>
  <script src="<?= Security::escape($agentBasePath) ?>/assets/js/qrcode-compat.js?v=1" defer></script>
  <script src="<?= Security::escape($agentBasePath) ?>/assets/js/public-template.js?v=20261222-10" defer></script>
  <script src="<?= Security::escape($agentBasePath) ?>/assets/js/i18n.js?v=20261222-10" defer></script>
  <script src="<?= Security::escape($agentBasePath) ?>/assets/js/app.js?v=20261222-10" defer></script>
</body>

</html>
