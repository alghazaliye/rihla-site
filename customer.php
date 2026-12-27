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
$seoBaseUrl = \App\Includes\Seo::baseUrl((string) ($appConfig['app_url'] ?? ''));
$activeLanguages = $languageService->availableLanguages();
$activeLanguageCodes = array_values(array_unique(array_map(static fn(array $item): string => (string) $item['code'], $activeLanguages)));
$defaultLanguageCode = 'ar';
foreach ($activeLanguages as $activeLanguage) {
  if (!empty($activeLanguage['is_default'])) {
    $defaultLanguageCode = (string) $activeLanguage['code'];
    break;
  }
}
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
  'base_url' => $seoBaseUrl,
  'title' => $pageTitle,
  'description' => $seoDescriptions[$publicPage] ?? $seoDescriptions[''],
  'path' => $seoPath,
  'page_type' => $publicPage === '' ? 'home' : 'public',
  'language' => $languageCode,
  'available_languages' => $activeLanguageCodes,
  'default_language' => $defaultLanguageCode,
  'include_alternates' => $bookingPage === '' && ($managedPage === null || !empty($managedPage['allow_search'])),
];
if ($dynamicContent !== null) {
  $seoDescription = trim((string) ($dynamicContent['seo_description'] ?? ''));
  if ($seoDescription === '') $seoDescription = trim((string) ($dynamicContent['excerpt'] ?? ''));
  if ($seoDescription !== '') $seoInput['description'] = $seoDescription;
  if (!empty($dynamicContent['seo_title'])) $seoInput['title'] = (string) $dynamicContent['seo_title'];
  if (!empty($dynamicContent['seo_keywords'])) $seoInput['keywords'] = (string) $dynamicContent['seo_keywords'];
  if (!empty($dynamicContent['canonical_url'])) $seoInput['canonical'] = (string) $dynamicContent['canonical_url'];
  $seoInput['type'] = $contentType === 'article' ? 'article' : 'website';
  $seoInput['og_title'] = (string) (($dynamicContent['seo_title'] ?? '') ?: $dynamicContent['title']);
  $seoInput['og_description'] = $seoDescription;
  $contentImage = (string) ($dynamicContent['content']['image_url'] ?? $dynamicContent['content']['image'] ?? $dynamicContent['og_image'] ?? '');
  if ($contentImage !== '') $seoInput['image'] = $contentImage;
  $alternates = [];
  foreach ($activeLanguageCodes as $alternateLanguage) {
    try {
      $translated = $alternateLanguage === $languageCode
        ? $dynamicContent
        : (new \App\Includes\CmsContentService($database))->publicBySlug($contentType, $contentSlug, $alternateLanguage);
      if ($translated !== null) {
        $alternates[$alternateLanguage] = rtrim($seoBaseUrl, '/') . $seoPath . '?lang=' . rawurlencode($alternateLanguage);
      }
    } catch (\Throwable) {
    }
  }
  $seoInput['alternate_urls'] = $alternates;
  $seoInput['default_alternate_url'] = $alternates[$defaultLanguageCode] ?? '';
  $seoInput['include_alternates'] = $alternates !== [];
}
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
    $seoInput['image'] = $ogImage;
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
if ($managedPage !== null) {
  $translations = is_array($managedPage['translations'] ?? null) ? $managedPage['translations'] : [];
  $pageAlternates = [];
  foreach ($activeLanguageCodes as $alternateLanguage) {
    $localizedValues = is_array($translations[$alternateLanguage] ?? null) ? $translations[$alternateLanguage] : [];
    $translatedTitle = trim((string) ($localizedValues['title'] ?? ''));
    if ($alternateLanguage === 'ar' && $translatedTitle === '') $translatedTitle = trim((string) ($managedPage['title_ar'] ?? ''));
    if ($alternateLanguage === 'en' && $translatedTitle === '') $translatedTitle = trim((string) ($managedPage['title_en'] ?? ''));
    if ($translatedTitle !== '') {
      $pageAlternates[$alternateLanguage] = rtrim($seoBaseUrl, '/') . $seoPath . '?lang=' . rawurlencode($alternateLanguage);
    }
  }
  $seoInput['alternate_urls'] = $pageAlternates;
  $seoInput['default_alternate_url'] = $pageAlternates[$defaultLanguageCode] ?? '';
  $seoInput['include_alternates'] = $pageAlternates !== [];
}
if ($dynamicContentNotFound) {
  $seoInput['title'] = 'المحتوى غير متاح | هيّا نسافر';
  $seoInput['description'] = 'المحتوى المطلوب غير موجود أو غير منشور على هيّا نسافر.';
  $seoInput['robots'] = 'noindex,nofollow';
  $seoInput['include_alternates'] = false;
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
$cmsPublicLoading = $managedPage !== null && in_array($publicPage, ['about', 'contact', 'privacy'], true);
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
      $schemaUrl = trim((string) ($seoInput['canonical'] ?? ''));
      if (filter_var($schemaUrl, FILTER_VALIDATE_URL) === false || !in_array(strtolower((string) parse_url($schemaUrl, PHP_URL_SCHEME)), ['http', 'https'], true)) {
        $schemaUrl = rtrim($seoBaseUrl, '/') . $seoPath . '?lang=' . rawurlencode($languageCode);
      }
      $schema = ['@context' => 'https://schema.org', '@type' => $schemaType, 'headline' => (string) ($dynamicContent['title'] ?? ''), 'description' => (string) (($dynamicContent['seo_description'] ?? '') ?: ($dynamicContent['excerpt'] ?? '')), 'url' => $schemaUrl];
      if (!empty($dynamicContent['published_at'])) $schema['datePublished'] = (string) $dynamicContent['published_at'];
      if (!empty($dynamicContent['updated_at'])) $schema['dateModified'] = (string) $dynamicContent['updated_at'];
      $schemaImage = trim((string) ($seoInput['image'] ?? ''));
      if ($schemaImage !== '') {
        if (filter_var($schemaImage, FILTER_VALIDATE_URL) === false || !in_array(strtolower((string) parse_url($schemaImage, PHP_URL_SCHEME)), ['http', 'https'], true)) {
          $schemaImage = rtrim($seoBaseUrl, '/') . '/' . ltrim($schemaImage, '/');
        }
        $schema['image'] = $schemaImage;
      }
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
  <link rel="stylesheet" href="<?= Security::escape($publicBasePath) ?>/assets/css/public-template.css?v=20261228-03">
  <link rel="stylesheet" href="<?= Security::escape($publicBasePath) ?>/assets/css/bus-features.css?v=20261203-04">
  <link rel="stylesheet" href="<?= Security::escape($publicBasePath) ?>/assets/css/design-system.css?v=20261228-02">
  <link rel="stylesheet" href="<?= Security::escape($publicBasePath) ?>/assets/css/apple-liquid-glass.css?v=20261228-09">
  <?= \App\Includes\DesignTokenService::headTags($database ?? null, $publicPage === 'bookings' ? 'customer' : 'public') ?>
  <script src="<?= Security::escape($publicBasePath) ?>/assets/js/apple-ui.js?v=20261212-02" defer></script>
</head>

<body class="customer-page" data-api-base="<?= Security::escape($publicBasePath) ?>/api/v1" data-language-code="<?= Security::escape($languageCode) ?>" data-language-direction="<?= Security::escape($languageDirection) ?>">
  <main id="app" data-role="customer" data-public-page="<?= Security::escape($contentType !== '' ? 'content' : $publicPage) ?>" data-content-type="<?= Security::escape($contentType) ?>" data-content-slug="<?= Security::escape($contentSlug) ?>" data-content-not-found="<?= $dynamicContentNotFound ? '1' : '0' ?>" data-cms-slug="<?= Security::escape($cmsSlug) ?>" data-cms-not-found="<?= $cmsNotFound ? '1' : '0' ?>" data-booking-page="<?= Security::escape($bookingPage) ?>" data-trip-id="<?= $bookingTripId ?>" data-segment-id="<?= $bookingSegmentId ?>" data-booking-id="<?= $bookingId ?>">
    <?php if ($cmsPublicLoading): ?>
      <section class="boot-shell seo-ssr-fallback" aria-label="<?= Security::escape((string) ($siteSettings['site_name'] ?? 'HAYYA NSAFFER')) ?>" aria-busy="true">
        <p class="seo-fallback-kicker"><?= Security::escape((string) ($siteSettings['site_name'] ?? 'HAYYA NSAFFER')) ?></p>
        <?php if ($publicPage === 'contact'): ?>
          <section class="public-contact-form-wrap">
            <div class="inner-head contact-form-head"><h1><?= $isEnglish ? 'Contact the Rihla team' : 'تواصل مع فريق رحلة' ?></h1><p><?= $isEnglish ? 'Send your question through the form. Our team will review it and follow up.' : 'اكتب استفسارك بوضوح، وسيراجع فريق المنصة رسالتك ويتابعها.' ?></p></div>
            <form id="public-contact-form" class="public-contact-form" novalidate>
              <div class="contact-form-grid">
                <div class="field"><label for="contact-full-name"><?= $isEnglish ? 'Full name' : 'الاسم الكامل' ?></label><input id="contact-full-name" name="full_name" type="text" minlength="2" maxlength="120" autocomplete="name" required></div>
                <div class="field"><label for="contact-phone"><?= $isEnglish ? 'Phone number' : 'رقم الهاتف' ?></label><input id="contact-phone" name="phone" type="tel" minlength="5" maxlength="40" inputmode="tel" autocomplete="tel" required></div>
                <div class="field"><label for="contact-email"><?= $isEnglish ? 'Email address' : 'البريد الإلكتروني' ?></label><input id="contact-email" name="email" type="email" maxlength="190" autocomplete="email" required></div>
                <div class="field"><label for="contact-subject"><?= $isEnglish ? 'Subject' : 'الموضوع' ?></label><input id="contact-subject" name="subject" type="text" minlength="3" maxlength="180" required></div>
                <div class="field wide"><label for="contact-message"><?= $isEnglish ? 'Your message' : 'اكتب رسالتك هنا' ?></label><textarea id="contact-message" name="message" minlength="5" maxlength="5000" rows="6" required></textarea></div>
                <div class="field contact-honeypot" aria-hidden="true"><label for="contact-website"><?= $isEnglish ? 'Website' : 'الموقع' ?></label><input id="contact-website" name="website" type="text" tabindex="-1" autocomplete="off"></div>
              </div>
              <div class="contact-form-footer"><button class="search-btn" type="submit" id="contact-submit" disabled><?= $isEnglish ? 'Send message' : 'إرسال الرسالة' ?></button><span id="contact-form-status" class="muted" role="status" aria-live="polite"></span></div>
            </form>
            <section class="contact-social" aria-label="<?= $isEnglish ? 'Contact options' : 'خيارات التواصل' ?>"><button class="contact-social-toggle" type="button" aria-expanded="false" aria-controls="contact-social-links" disabled><span><?= $isEnglish ? 'Contact options' : 'خيارات التواصل' ?></span></button><div class="contact-social-links" id="contact-social-links" hidden></div></section>
          </section>
        <?php else: ?>
          <h1><?= Security::escape($fallbackHeading) ?></h1>
          <?php if ($fallbackIntro !== ''): ?><p class="seo-fallback-intro"><?= Security::escape($fallbackIntro) ?></p><?php endif; ?>
          <?php foreach ($fallbackSections as $section): ?>
          <section class="seo-fallback-section">
            <?php if ($section['title'] !== ''): ?><h2><?= Security::escape($section['title']) ?></h2><?php endif; ?>
            <p><?= Security::escape($section['text']) ?></p>
          </section>
          <?php endforeach; ?>
        <?php endif; ?>
        <noscript><p><?= $isEnglish ? 'Enable JavaScript to view the interactive page.' : 'فعّل JavaScript لعرض الصفحة التفاعلية.' ?></p></noscript>
      </section>
    <?php else: ?>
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
    <?php endif; ?>
  </main>
  <script src="<?= Security::escape($publicBasePath) ?>/assets/js/qrcode.min.js?v=1" defer></script>
  <script src="<?= Security::escape($publicBasePath) ?>/assets/js/qrcode-compat.js?v=1" defer></script>
  <script src="<?= Security::escape($publicBasePath) ?>/assets/js/trip-sort.js?v=20260824-1" defer></script>
  <script src="<?= Security::escape($publicBasePath) ?>/assets/js/public-template.js?v=20261228-01" defer></script>
  <script src="<?= Security::escape($publicBasePath) ?>/assets/js/i18n.js?v=20261222-10" defer></script>
  <script src="<?= Security::escape($publicBasePath) ?>/assets/js/app.js?v=20261228-02" defer></script>
</body>

</html>
