<?php

declare(strict_types=1);
require_once __DIR__ . '/includes/bootstrap.php';

use App\Includes\Security;

$publicBasePath = str_replace('\\', '/', dirname((string) ($_SERVER['SCRIPT_NAME'] ?? '')));
$publicBasePath = $publicBasePath === '/' || $publicBasePath === '.' ? '' : rtrim($publicBasePath, '/');
$languageService = $GLOBALS['languageService'];
$bookingPage = (string) ($_GET['booking_page'] ?? '');
$bookingPage = in_array($bookingPage, ['search', 'seats', 'passengers', 'payment', 'ticket'], true) ? $bookingPage : '';
$bookingTripId = filter_var($_GET['trip_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]) ?: 0;
$bookingSegmentId = filter_var($_GET['segment_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]) ?: 0;
$bookingId = filter_var($_GET['booking_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]) ?: 0;
$publicPage = (string) ($_GET['page'] ?? '');
$publicPage = in_array($publicPage, ['about', 'contact', 'privacy', 'developers', 'bookings', 'cms'], true) ? $publicPage : '';
$pageTitle = ['about' => 'من نحن | منصة رحلة', 'contact' => 'اتصل بنا | منصة رحلة', 'privacy' => 'السياسة والخصوصية | منصة رحلة', 'developers' => 'مركز المطورين وواجهة API | منصة رحلة', 'bookings' => 'حجوزاتي | منصة رحلة'][$publicPage] ?? (['search' => 'نتائج الرحلات | منصة رحلة', 'seats' => 'اختيار المقاعد | منصة رحلة', 'passengers' => 'بيانات المسافرين | منصة رحلة', 'payment' => 'الدفع | منصة رحلة', 'ticket' => 'تذكرة الحجز | منصة رحلة'][$bookingPage] ?? 'منصة حجوزات الباصات | احجز رحلتك الآن');
$siteSettings = (new \App\Includes\SiteSettingsService($database))->publicSettings((string) ($languageService->context()['code'] ?? 'ar'));
$languageContext = $languageService->context();
$languageCode = (string) ($languageContext['code'] ?? 'ar');
$languageDirection = (string) ($languageContext['direction'] ?? 'rtl');
$bootstrapCss = (string) ($languageContext['bootstrap_css'] ?? 'https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.rtl.min.css');
$iconPath = (string) ($siteSettings['icon_path'] ?? '');
// --- صفحات المحتوى الديناميكية المُدارة من لوحة التحكم (Full CMS) ---
$cmsSlug = '';
$cmsPage = null;
$managedPage = null;
$cmsService = null;
$cmsNotFound = false;
if ($publicPage === 'cms') {
  $cmsSlug = (string) preg_replace('/[^a-z0-9\-]/', '', strtolower(trim((string) ($_GET['cms_slug'] ?? ''))));
  if ($cmsSlug !== '') {
    $cmsService = new \App\Includes\CmsService($database, false);
    try {
      $cmsPage = $cmsService->getPublishedPageBySlug($cmsSlug);
    } catch (\Throwable) {
      $cmsPage = null;
    }
  }
  if ($cmsPage !== null && (string) $cmsPage['slug'] !== $cmsSlug) {
    // الرابط القديم تمت إعادة توجيهه لمحتوى منشور؛ نُصدر إعادة توجيه دائم لتحسين SEO.
    $target = \App\Includes\CmsService::publicUrlForSlug((string) $cmsPage['slug']);
    header('Location: ' . $publicBasePath . '/' . $target, true, 301);
    exit;
  }
  if ($cmsPage === null) {
    $cmsBehavior = (new \App\Includes\CmsSettingsService($database))->get('disabled_page_behavior', '404');
    if ($cmsBehavior === 'redirect_home') {
      header('Location: ' . ($publicBasePath === '' ? '/' : $publicBasePath . '/'), true, 302);
      exit;
    }
    $cmsNotFound = true;
    if ($cmsBehavior === '404') {
      http_response_code(404);
    }
  }
  if ($cmsPage !== null) {
    $cmsPage = $cmsService->localizePage($cmsPage, $languageCode);
    $managedPage = $cmsPage;
  }
  $cmsTitle = $managedPage !== null ? trim((string) (($managedPage['seo_title'] ?? '') ?: ($managedPage['title_ar'] ?? ''))) : '';
  $pageTitle = $cmsTitle !== '' ? $cmsTitle . ' | منصة رحلة' : 'الصفحة غير متاحة | منصة رحلة';
} elseif (in_array($publicPage, ['', 'about', 'contact', 'privacy', 'developers', 'terms'], true)) {
  $managedSlug = $publicPage !== '' ? $publicPage : 'home';
  $cmsService = new \App\Includes\CmsService($database, false);
  try {
    $managedPage = $cmsService->getPublishedPageBySlug($managedSlug);
  } catch (\Throwable) {
    $managedPage = null;
  }
  if ($managedPage !== null) {
    $managedPage = $cmsService->localizePage($managedPage, $languageCode);
    $managedTitle = trim((string) (($managedPage['seo_title'] ?? '') ?: ($managedPage['title_ar'] ?? '')));
    if ($managedTitle !== '') {
      $pageTitle = $managedTitle . ' | ' . (string) ($siteSettings['site_name'] ?? 'منصة رحلة');
    }
  }
}
$seoDescriptions = [
  '' => 'احجز رحلات الباصات بين المدن بسهولة وأمان مع منصة رِحلة. ابحث عن الرحلة، اختر مقعدك، وتابع حجزك من حسابك.',
  'about' => 'تعرف على منصة رِحلة، المنصة الرقمية التي تساعد المسافرين على البحث عن رحلات الباصات وإرسال طلبات الحجز بسهولة.',
  'contact' => 'تواصل مع فريق منصة رِحلة للحصول على المساعدة والاستفسارات المتعلقة بالرحلات والحجوزات.',
  'privacy' => 'اطلع على سياسة الخصوصية في منصة رِحلة وكيفية التعامل مع بيانات الحساب والحجز.',
  'developers' => 'مركز مطوري منصة رِحلة: تعرف على طريقة التكامل مع واجهة API وقواعد الأمان والصلاحيات.',
  'bookings' => 'تابع حجوزاتك وتذاكرك وحالة الدفع من حسابك في منصة رِحلة.',
];
$seoPath = match ($bookingPage) {
  'search' => '/search/',
  'seats' => "/choose-seats/{$bookingTripId}/{$bookingSegmentId}/",
  'passengers' => "/passenger-details/{$bookingTripId}/{$bookingSegmentId}/",
  'payment' => '/payment/',
  'ticket' => "/ticket/{$bookingId}/",
  default => $publicPage === '' ? '/' : ($publicPage === 'bookings' ? '/bookings/' : ($publicPage === 'cms' ? ($cmsSlug !== '' ? '/' . $cmsSlug : '/') : $publicPage . '.php')),
};
$seoInput = [
  'site_name' => (string) ($siteSettings['site_name'] ?? 'منصة رِحلة'),
  'title' => $pageTitle,
  'description' => $seoDescriptions[$publicPage] ?? $seoDescriptions[''],
  'path' => $seoPath,
  'page_type' => $publicPage === '' ? 'home' : 'public',
  'language' => $languageCode,
];
if ($managedPage !== null) {
  $cmsSeoTitle = trim((string) (($managedPage['seo_title'] ?? '') ?: ($managedPage['og_title'] ?? '')));
  $cmsSeoDescription = trim((string) (($managedPage['seo_description'] ?? '') ?: ($managedPage['og_description'] ?? '')));
  if ($cmsSeoTitle !== '') {
    $seoInput['title'] = $cmsSeoTitle . ' | ' . (string) ($siteSettings['site_name'] ?? 'منصة رحلة');
  }
  if ($cmsSeoDescription !== '') {
    $seoInput['description'] = $cmsSeoDescription;
  }
  if (!empty($managedPage['seo_keywords'])) {
    $seoInput['keywords'] = (string) $managedPage['seo_keywords'];
  }
  if (!empty($managedPage['canonical_url'])) {
    $seoInput['canonical'] = (string) $managedPage['canonical_url'];
  }
  if (!empty($managedPage['robots'])) {
    $seoInput['robots'] = (string) $managedPage['robots'];
  }
  if (empty($managedPage['allow_search'])) {
    $seoInput['robots'] = 'noindex,nofollow';
  }
  if (!empty($managedPage['og_image'])) {
    $ogImage = (string) $managedPage['og_image'];
    $seoInput['image'] = preg_match('#^https?://#i', $ogImage) === 1 ? $ogImage : 'https://rihla.kesug.com/' . ltrim($ogImage, '/');
  }
  if (!empty($managedPage['og_title'])) {
    $seoInput['title'] = (string) $managedPage['og_title'];
  }
  if (!empty($managedPage['og_description'])) {
    $seoInput['description'] = (string) $managedPage['og_description'];
  }
} elseif ($publicPage === 'cms' && $cmsNotFound) {
  $seoInput['title'] = 'الصفحة غير متاحة | منصة رحلة';
  $seoInput['description'] = 'الصفحة المطلوبة غير موجودة أو غير منشورة على منصة رِحلة.';
  $seoInput['robots'] = 'noindex,nofollow';
}
$seoTags = \App\Includes\Seo::tags($seoInput);
$iconHref = preg_match('#^uploads/[a-z0-9_/-]+\\.(?:jpg|jpeg|png|webp)$#i', $iconPath) === 1 ? Security::escape($publicBasePath . '/' . $iconPath) . '?v=' . rawurlencode((string) time()) : '';
?>
<!doctype html>
<html lang="<?= Security::escape($languageCode) ?>" dir="<?= Security::escape($languageDirection) ?>">

<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <meta name="csrf-token" content="<?= Security::escape(Security::csrfToken()) ?>">
  <title><?= Security::escape($pageTitle) ?></title>
  <?= $seoTags ?>
  <?php if ($bookingPage !== ''): ?>
    <meta name="robots" content="noindex,nofollow"><?php endif; ?>
  <?php if ($iconHref !== ''): ?>
    <link rel="icon" type="image/png" href="<?= $iconHref ?>"><?php endif; ?>
  <link rel="preconnect" href="https://fonts.googleapis.com">
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
  <link rel="preconnect" href="https://cdn.jsdelivr.net" crossorigin>
  <link rel="dns-prefetch" href="//fonts.googleapis.com">
  <link rel="dns-prefetch" href="//cdn.jsdelivr.net">
  <link href="https://fonts.googleapis.com/css2?family=IBM+Plex+Sans+Arabic:wght@300;400;500;600;700&family=Tajawal:wght@400;500;700;800;900&display=swap" rel="stylesheet">
  <link rel="stylesheet" href="<?= Security::escape($bootstrapCss) ?>">
  <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css">
  <link rel="stylesheet" href="<?= Security::escape($publicBasePath) ?>/assets/css/app.css?v=20261214-04">
  <link rel="stylesheet" href="<?= Security::escape($publicBasePath) ?>/assets/css/public-template.css?v=20261212-04">
  <link rel="stylesheet" href="<?= Security::escape($publicBasePath) ?>/assets/css/bus-features.css?v=20261203-04">
  <link rel="stylesheet" href="<?= Security::escape($publicBasePath) ?>/assets/css/design-system.css?v=20261212-01">
  <link rel="stylesheet" href="<?= Security::escape($publicBasePath) ?>/assets/css/apple-liquid-glass.css?v=20261212-01">
  <script src="<?= Security::escape($publicBasePath) ?>/assets/js/apple-ui.js?v=20261212-02"></script>
</head>

<body class="customer-page" data-api-base="<?= Security::escape($publicBasePath) ?>/api/v1" data-language-code="<?= Security::escape($languageCode) ?>" data-language-direction="<?= Security::escape($languageDirection) ?>">
  <main id="app" data-role="customer" data-public-page="<?= Security::escape($publicPage) ?>" data-cms-slug="<?= Security::escape($cmsSlug) ?>" data-cms-not-found="<?= $cmsNotFound ? '1' : '0' ?>" data-booking-page="<?= Security::escape($bookingPage) ?>" data-trip-id="<?= $bookingTripId ?>" data-segment-id="<?= $bookingSegmentId ?>" data-booking-id="<?= $bookingId ?>">
    <section class="boot-shell" aria-label="منصة رِحلة" aria-busy="true">
      <div class="boot-brand"><span class="boot-brand-mark">▣</span><strong>منصة رِحلة</strong></div>
      <div class="boot-hero"><span></span><i></i><i></i></div>
      <div class="boot-search"><i></i><i></i><i></i><b></b></div>
      <noscript>
        <p>منصة رِحلة لحجز رحلات الباصات بين المدن. فعّل JavaScript لعرض الرحلات واختيار المقاعد وإكمال الحجز.</p>
      </noscript>
    </section>
  </main>
  <script src="<?= Security::escape($publicBasePath) ?>/assets/js/qrcode.min.js?v=1" defer></script>
  <script src="<?= Security::escape($publicBasePath) ?>/assets/js/qrcode-compat.js?v=1" defer></script>
  <script src="<?= Security::escape($publicBasePath) ?>/assets/js/trip-sort.js?v=20260824-1" defer></script>
  <script src="<?= Security::escape($publicBasePath) ?>/assets/js/public-template.js?v=20261212-04" defer></script>
  <script src="<?= Security::escape($publicBasePath) ?>/assets/js/i18n.js?v=20261212-01" defer></script>
  <script src="<?= Security::escape($publicBasePath) ?>/assets/js/app.js?v=20261214-15" defer></script>
</body>

</html>
