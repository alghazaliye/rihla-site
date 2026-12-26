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
$contentType = (string) ($_GET['content_type'] ?? '');
$contentType = in_array($contentType, ['article', 'destination', 'offer', 'faq', 'testimonial', 'ad'], true) ? $contentType : '';
$contentSlug = (string) preg_replace('/[^a-z0-9\-]/', '', strtolower(trim((string) ($_GET['content_slug'] ?? ''))));
$dynamicContent = null;
$dynamicContentNotFound = false;
$publicPage = (string) ($_GET['page'] ?? '');
$publicPage = in_array($publicPage, ['about', 'contact', 'privacy', 'developers', 'bookings', 'cms'], true) ? $publicPage : '';
$pageTitle = ['about' => 'من نحن | هيّا نسافر', 'contact' => 'اتصل بنا | هيّا نسافر', 'privacy' => 'السياسة والخصوصية | هيّا نسافر', 'developers' => 'مركز المطورين وواجهة API | هيّا نسافر', 'bookings' => 'حجوزاتي | هيّا نسافر'][$publicPage] ?? (['search' => 'نتائج الرحلات | هيّا نسافر', 'seats' => 'اختيار المقاعد | هيّا نسافر', 'passengers' => 'بيانات المسافرين | هيّا نسافر', 'payment' => 'الدفع | هيّا نسافر', 'ticket' => 'تذكرة الحجز | هيّا نسافر'][$bookingPage] ?? 'هيّا نسافر | لا تلف.. قارن واحجز!');
$siteSettings = (new \App\Includes\SiteSettingsService($database))->publicSettings((string) ($languageService->context()['code'] ?? 'ar'));
$languageContext = $languageService->context();
$languageCode = (string) ($languageContext['code'] ?? 'ar');
$languageDirection = (string) ($languageContext['direction'] ?? 'rtl');
$bootstrapCss = (string) ($languageContext['bootstrap_css'] ?? 'https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.rtl.min.css');
$iconPath = (string) ($siteSettings['icon_path'] ?? '');
if ($contentType !== '' && $contentSlug !== '') {
  try {
    $dynamicContent = (new \App\Includes\CmsContentService($database))->publicBySlug($contentType, $contentSlug, $languageCode);
  } catch (\Throwable) {
    $dynamicContent = null;
  }
  if ($dynamicContent === null) {
    $dynamicContentNotFound = true;
    http_response_code(404);
    $pageTitle = 'المحتوى غير متاح | هيّا نسافر';
  } else {
    $pageTitle = trim((string) ($dynamicContent['seo_title'] ?: $dynamicContent['title'])) . ' | ' . (string) ($siteSettings['site_name'] ?? 'هيّا نسافر');
  }
}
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
  $brandName = trim((string) ($siteSettings['site_name'] ?? 'HAYYA NSAFFER'));
  $pageTitle = $cmsTitle !== ''
    ? ($brandName !== '' && stripos($cmsTitle, $brandName) !== false ? $cmsTitle : $cmsTitle . ' | ' . $brandName)
    : ($languageCode === 'en' ? 'Page not found | HAYYA NSAFFER' : 'الصفحة غير متاحة | هيّا نسافر');
} elseif ($contentType === '' && in_array($publicPage, ['', 'about', 'contact', 'privacy', 'developers', 'terms'], true)) {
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
      $brandName = trim((string) ($siteSettings['site_name'] ?? 'هيّا نسافر'));
      $pageTitle = $brandName !== '' && stripos($managedTitle, $brandName) !== false
        ? $managedTitle
        : $managedTitle . ' | ' . ($brandName !== '' ? $brandName : 'هيّا نسافر');
    }
  }
}
$seoDescriptions = [
  '' => 'احجز رحلات الباصات بين المدن بسهولة وأمان مع هيّا نسافر. ابحث عن الرحلة، اختر مقعدك، وتابع حجزك من حسابك.',
  'about' => 'تعرف على هيّا نسافر، المنصة الرقمية التي تساعد المسافرين على البحث عن رحلات الباصات وإرسال طلبات الحجز بسهولة.',
  'contact' => 'تواصل مع فريق هيّا نسافر للحصول على المساعدة والاستفسارات المتعلقة بالرحلات والحجوزات.',
  'privacy' => 'اطلع على سياسة الخصوصية في هيّا نسافر وكيفية التعامل مع بيانات الحساب والحجز.',
  'developers' => 'مركز مطوري هيّا نسافر: تعرف على طريقة التكامل مع واجهة API وقواعد الأمان والصلاحيات.',
  'bookings' => 'تابع حجوزاتك وتذاكرك وحالة الدفع من حسابك في هيّا نسافر.',
];
$seoPath = match ($bookingPage) {
  'search' => '/search/',
  'seats' => "/choose-seats/{$bookingTripId}/{$bookingSegmentId}/",
  'passengers' => "/passenger-details/{$bookingTripId}/{$bookingSegmentId}/",
  'payment' => '/payment/',
  'ticket' => "/ticket/{$bookingId}/",
  default => $contentType !== '' ? "/content/{$contentType}/{$contentSlug}/" : ($publicPage === '' ? '/' : ($publicPage === 'bookings' ? '/bookings/' : ($publicPage === 'cms' ? ($cmsSlug !== '' ? '/' . \App\Includes\CmsService::publicUrlForSlug($cmsSlug) : '/') : $publicPage . '.php'))),
};
$seoInput = [
  'site_name' => (string) ($siteSettings['site_name'] ?? 'هيّا نسافر'),
  'title' => $pageTitle,
  'description' => $seoDescriptions[$publicPage] ?? $seoDescriptions[''],
  'path' => $seoPath,
  'page_type' => $publicPage === '' ? 'home' : 'public',
  'language' => $languageCode,
  'include_alternates' => $bookingPage === '' && ($managedPage === null || !empty($managedPage['allow_search'])),
];
if ($managedPage !== null) {
  $cmsSeoTitle = trim((string) (($managedPage['seo_title'] ?? '') ?: ($managedPage['og_title'] ?? '')));
  $cmsSeoDescription = trim((string) (($managedPage['seo_description'] ?? '') ?: ($managedPage['og_description'] ?? '')));
  if ($cmsSeoTitle !== '') {
    $brandName = trim((string) ($siteSettings['site_name'] ?? 'هيّا نسافر'));
    $seoInput['title'] = $brandName !== '' && stripos($cmsSeoTitle, $brandName) !== false
      ? $cmsSeoTitle
      : $cmsSeoTitle . ' | ' . ($brandName !== '' ? $brandName : 'هيّا نسافر');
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
    $seoInput['og_title'] = (string) $managedPage['og_title'];
  }
  if (!empty($managedPage['og_description'])) {
    $seoInput['og_description'] = (string) $managedPage['og_description'];
  }
} elseif ($publicPage === 'cms' && $cmsNotFound) {
  $seoInput['title'] = 'الصفحة غير متاحة | هيّا نسافر';
  $seoInput['description'] = 'الصفحة المطلوبة غير موجودة أو غير منشورة على هيّا نسافر.';
  $seoInput['robots'] = 'noindex,nofollow';
}
$seoTags = \App\Includes\Seo::tags($seoInput);
$iconHref = preg_match('#^uploads/[a-z0-9_/-]+\\.(?:jpg|jpeg|png|webp)$#i', $iconPath) === 1 ? Security::escape($publicBasePath . '/' . $iconPath) . '?v=' . rawurlencode((string) time()) : '';
$isEnglish = str_starts_with(strtolower($languageCode), 'en');
$fallbackHeading = $managedPage !== null ? trim((string) ($managedPage['title_ar'] ?? '')) : '';
if ($dynamicContentNotFound) {
  $fallbackHeading = $isEnglish ? 'Content not found' : 'المحتوى غير متاح';
} elseif ($publicPage === '' && $bookingPage === '') {
  $fallbackHeading = $isEnglish ? 'Find your next intercity trip' : 'ابحث عن رحلتك القادمة بين المدن';
} elseif ($cmsNotFound) {
  $fallbackHeading = $isEnglish ? 'Page not found' : 'الصفحة غير متاحة';
} elseif ($fallbackHeading === '') {
  $fallbackHeading = $pageTitle;
}
$fallbackIntro = trim((string) ($seoInput['description'] ?? ''));
$fallbackSections = [];
foreach (($managedPage['sections'] ?? []) as $section) {
  if (count($fallbackSections) >= 3) break;
  $content = is_array($section['content'] ?? null) ? $section['content'] : [];
  $rawText = $content['text'] ?? $content['description'] ?? $content['subtitle'] ?? $content['html'] ?? '';
  if (is_array($rawText)) $rawText = implode(' ', array_map('strval', $rawText));
  $plainText = trim(preg_replace('/\s+/u', ' ', html_entity_decode(strip_tags((string) $rawText), ENT_QUOTES | ENT_HTML5, 'UTF-8')) ?? '');
  if ($plainText === '') continue;
  if (function_exists('mb_strlen') && mb_strlen($plainText, 'UTF-8') > 360) $plainText = mb_substr($plainText, 0, 357, 'UTF-8') . '…';
  elseif (strlen($plainText) > 500) $plainText = substr($plainText, 0, 497) . '...';
  $fallbackSections[] = ['title' => trim((string) ($section['title_ar'] ?? '')), 'text' => $plainText];
}
?>
<!doctype html>
<html lang="<?= Security::escape($languageCode) ?>" dir="<?= Security::escape($languageDirection) ?>">

<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <meta name="csrf-token" content="<?= Security::escape(Security::csrfToken()) ?>">
  <title><?= Security::escape($pageTitle) ?></title>
  <?= $seoTags ?>
  <?php if ($dynamicContent !== null): ?>
    <?php
      $schemaType = $contentType === 'article' ? 'Article' : ($contentType === 'faq' ? 'FAQPage' : 'WebPage');
      $schema = ['@context' => 'https://schema.org', '@type' => $schemaType, 'headline' => (string) ($dynamicContent['title'] ?? ''), 'description' => (string) ($dynamicContent['seo_description'] ?: ($dynamicContent['excerpt'] ?? '')), 'url' => $seoPath];
      if (!empty($dynamicContent['published_at'])) $schema['datePublished'] = (string) $dynamicContent['published_at'];
      if (!empty($dynamicContent['updated_at'])) $schema['dateModified'] = (string) $dynamicContent['updated_at'];
      if (!empty($dynamicContent['og_image'])) $schema['image'] = (string) $dynamicContent['og_image'];
    ?>
    <script type="application/ld+json"><?= json_encode($schema, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_HEX_TAG | JSON_HEX_AMP | JSON_HEX_APOS | JSON_HEX_QUOT) ?></script>
  <?php endif; ?>
  <?php if ($bookingPage !== ''): ?>
    <meta name="robots" content="noindex,nofollow"><?php endif; ?>
  <?php if ($iconHref !== ''): ?>
    <link rel="icon" type="image/png" href="<?= $iconHref ?>"><?php endif; ?>
  <?= \App\Includes\Seo::brandHeadTags($publicBasePath) ?>
  <link rel="preconnect" href="https://fonts.googleapis.com">
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
  <link rel="preconnect" href="https://cdn.jsdelivr.net" crossorigin>
  <link rel="dns-prefetch" href="//fonts.googleapis.com">
  <link rel="dns-prefetch" href="//cdn.jsdelivr.net">
  <link href="https://fonts.googleapis.com/css2?family=IBM+Plex+Sans+Arabic:wght@300;400;500;600;700&family=Tajawal:wght@400;500;700;800;900&display=swap" rel="stylesheet">
  <link rel="stylesheet" href="<?= Security::escape($bootstrapCss) ?>">
  <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css">
  <link rel="stylesheet" href="<?= Security::escape($publicBasePath) ?>/assets/css/app.css?v=20261222-10">
  <link rel="stylesheet" href="<?= Security::escape($publicBasePath) ?>/assets/css/public-template.css?v=20261226-01">
  <link rel="stylesheet" href="<?= Security::escape($publicBasePath) ?>/assets/css/bus-features.css?v=20261203-04">
  <link rel="stylesheet" href="<?= Security::escape($publicBasePath) ?>/assets/css/design-system.css?v=20261212-01">
  <link rel="stylesheet" href="<?= Security::escape($publicBasePath) ?>/assets/css/apple-liquid-glass.css?v=20261216-05">
  <script src="<?= Security::escape($publicBasePath) ?>/assets/js/apple-ui.js?v=20261212-02" defer></script>
</head>

<body class="customer-page" data-api-base="<?= Security::escape($publicBasePath) ?>/api/v1" data-language-code="<?= Security::escape($languageCode) ?>" data-language-direction="<?= Security::escape($languageDirection) ?>">
  <main id="app" data-role="customer" data-public-page="<?= Security::escape($contentType !== '' ? 'content' : $publicPage) ?>" data-content-type="<?= Security::escape($contentType) ?>" data-content-slug="<?= Security::escape($contentSlug) ?>" data-content-not-found="<?= $dynamicContentNotFound ? '1' : '0' ?>" data-cms-slug="<?= Security::escape($cmsSlug) ?>" data-cms-not-found="<?= $cmsNotFound ? '1' : '0' ?>" data-booking-page="<?= Security::escape($bookingPage) ?>" data-trip-id="<?= $bookingTripId ?>" data-segment-id="<?= $bookingSegmentId ?>" data-booking-id="<?= $bookingId ?>">
    <section class="boot-shell seo-ssr-fallback" aria-label="<?= Security::escape((string) ($siteSettings['site_name'] ?? 'HAYYA NSAFFER')) ?>" aria-busy="false">
      <p class="seo-fallback-kicker"><?= Security::escape((string) ($siteSettings['site_name'] ?? 'HAYYA NSAFFER')) ?></p>
      <h1><?= Security::escape($fallbackHeading) ?></h1>
      <?php if ($fallbackIntro !== ''): ?><p class="seo-fallback-intro"><?= Security::escape($fallbackIntro) ?></p><?php endif; ?>
      <?php foreach ($fallbackSections as $section): ?>
        <section class="seo-fallback-section">
          <?php if ($section['title'] !== ''): ?><h2><?= Security::escape($section['title']) ?></h2><?php endif; ?>
          <p><?= Security::escape($section['text']) ?></p>
        </section>
      <?php endforeach; ?>
      <noscript><p><?= $isEnglish ? 'Enable JavaScript to search trips, select seats, and complete a booking.' : 'فعّل JavaScript للبحث عن الرحلات واختيار المقاعد وإكمال الحجز.' ?></p></noscript>
    </section>
  </main>
  <script src="<?= Security::escape($publicBasePath) ?>/assets/js/qrcode.min.js?v=1" defer></script>
  <script src="<?= Security::escape($publicBasePath) ?>/assets/js/qrcode-compat.js?v=1" defer></script>
  <script src="<?= Security::escape($publicBasePath) ?>/assets/js/trip-sort.js?v=20260824-1" defer></script>
  <script src="<?= Security::escape($publicBasePath) ?>/assets/js/public-template.js?v=20261226-01" defer></script>
  <script src="<?= Security::escape($publicBasePath) ?>/assets/js/i18n.js?v=20261222-10" defer></script>
  <script src="<?= Security::escape($publicBasePath) ?>/assets/js/app.js?v=20261226-07" defer></script>
</body>

</html>
