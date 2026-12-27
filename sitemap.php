<?php
declare(strict_types=1);
require_once __DIR__ . '/includes/bootstrap.php';

header('Content-Type: application/xml; charset=UTF-8');
header('X-Robots-Tag: noindex');
header('Cache-Control: public, max-age=3600');

$baseUrl = \App\Includes\Seo::baseUrl((string) ($appConfig['app_url'] ?? ''));
try {
    $languages = $languageService->availableLanguages();
} catch (Throwable) {
    $languages = [];
}
$languageCodes = array_values(array_unique(array_filter(array_map(
    static fn(array $language): string => (string) ($language['code'] ?? ''),
    $languages
), static fn(string $code): bool => preg_match('/^[a-z]{2,3}(?:-[a-z0-9]{2,8})*$/i', $code) === 1)));
if ($languageCodes === []) $languageCodes = ['ar'];
$defaultLanguage = 'ar';
foreach ($languages as $language) {
    if (!empty($language['is_default']) && in_array((string) ($language['code'] ?? ''), $languageCodes, true)) {
        $defaultLanguage = (string) $language['code'];
        break;
    }
}
if (!in_array($defaultLanguage, $languageCodes, true)) $defaultLanguage = $languageCodes[0];

$makeUrl = static function (string $path, string $language) use ($baseUrl): string {
    $path = '/' . ltrim($path, '/');
    return rtrim($baseUrl, '/') . $path . '?lang=' . rawurlencode($language);
};
$urls = [];
try {
    $pages = $database->pdo()->query("SELECT slug, title_ar, title_en, translations_json, updated_at FROM cms_pages WHERE status='published' AND allow_search=1 ORDER BY is_home DESC, sort_order ASC, id ASC")->fetchAll(PDO::FETCH_ASSOC);
    foreach ($pages as $page) {
        $slug = (string) $page['slug'];
        $path = $slug === 'home' ? '/' : '/' . \App\Includes\CmsService::publicUrlForSlug($slug);
        $alternates = [];
        $translations = json_decode((string) ($page['translations_json'] ?? ''), true);
        $translations = is_array($translations) ? $translations : [];
        foreach ($languageCodes as $language) {
            $localized = is_array($translations[$language] ?? null) ? $translations[$language] : [];
            $title = trim((string) ($localized['title'] ?? ''));
            if ($language === 'ar' && $title === '') $title = trim((string) ($page['title_ar'] ?? ''));
            if ($language === 'en' && $title === '') $title = trim((string) ($page['title_en'] ?? ''));
            if ($title !== '') $alternates[$language] = $makeUrl($path, $language);
        }
        if ($alternates === []) continue;
        foreach ($alternates as $language => $url) {
            $urls[$url] = [
                'loc' => $url,
                'path' => $path,
                'language' => $language,
                'alternates' => $alternates,
                'default_url' => $alternates[$defaultLanguage] ?? reset($alternates),
                'lastmod' => (string) ($page['updated_at'] ?? ''),
                'priority' => $slug === 'home' ? '1.0' : '0.6',
            ];
        }
    }

    $contentItems = $database->pdo()->query("SELECT content_type, language_code, slug, updated_at FROM cms_content_items WHERE status='published' AND deleted_at IS NULL AND (starts_at IS NULL OR starts_at <= NOW()) AND (ends_at IS NULL OR ends_at >= NOW()) ORDER BY updated_at DESC, id DESC")->fetchAll(PDO::FETCH_ASSOC);
    $contentGroups = [];
    foreach ($contentItems as $item) {
        $language = (string) $item['language_code'];
        if (!in_array($language, $languageCodes, true)) continue;
        $key = (string) $item['content_type'] . "\0" . (string) $item['slug'];
        $contentGroups[$key]['path'] = '/content/' . rawurlencode((string) $item['content_type']) . '/' . rawurlencode((string) $item['slug']) . '/';
        $contentGroups[$key]['items'][$language] = $item;
    }
    foreach ($contentGroups as $group) {
        $path = (string) $group['path'];
        $alternates = [];
        foreach ($group['items'] as $language => $_item) $alternates[$language] = $makeUrl($path, $language);
        foreach ($group['items'] as $language => $item) {
            $url = $alternates[$language];
            $urls[$url] = [
                'loc' => $url,
                'path' => $path,
                'language' => $language,
                'alternates' => $alternates,
                'default_url' => $alternates[$defaultLanguage] ?? reset($alternates),
                'lastmod' => (string) ($item['updated_at'] ?? ''),
                'priority' => '0.5',
            ];
        }
    }
} catch (Throwable) {
    $fallback = ['/' => '1.0', '/about.php' => '0.7', '/contact.php' => '0.6', '/privacy.php' => '0.3', '/developers.php' => '0.5'];
    foreach ($fallback as $path => $priority) {
        $alternates = [];
        foreach ($languageCodes as $language) $alternates[$language] = $makeUrl($path, $language);
        foreach ($alternates as $language => $url) {
            $urls[$url] = ['loc' => $url, 'path' => $path, 'language' => $language, 'alternates' => $alternates, 'default_url' => $alternates[$defaultLanguage] ?? reset($alternates), 'lastmod' => '', 'priority' => $priority];
        }
    }
}

$xml = ['<?xml version="1.0" encoding="UTF-8"?>', '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9" xmlns:xhtml="http://www.w3.org/1999/xhtml">'];
foreach ($urls as $item) {
    $xml[] = '  <url>';
    $xml[] = '    <loc>' . htmlspecialchars($item['loc'], ENT_XML1 | ENT_QUOTES, 'UTF-8') . '</loc>';
    if ($item['lastmod'] !== '') {
        $time = strtotime($item['lastmod']);
        if ($time !== false) $xml[] = '    <lastmod>' . gmdate('Y-m-d', $time) . '</lastmod>';
    }
    foreach ($item['alternates'] as $language => $alternate) {
        $xml[] = '    <xhtml:link rel="alternate" hreflang="' . htmlspecialchars((string) $language, ENT_XML1 | ENT_QUOTES, 'UTF-8') . '" href="' . htmlspecialchars($alternate, ENT_XML1 | ENT_QUOTES, 'UTF-8') . '" />';
    }
    $xml[] = '    <xhtml:link rel="alternate" hreflang="x-default" href="' . htmlspecialchars((string) $item['default_url'], ENT_XML1 | ENT_QUOTES, 'UTF-8') . '" />';
    $xml[] = '    <changefreq>weekly</changefreq>';
    $xml[] = '    <priority>' . $item['priority'] . '</priority>';
    $xml[] = '  </url>';
}
$xml[] = '</urlset>';
echo implode("\n", $xml) . "\n";
