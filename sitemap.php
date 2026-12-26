<?php
declare(strict_types=1);
require_once __DIR__ . '/includes/bootstrap.php';

header('Content-Type: application/xml; charset=UTF-8');
header('X-Robots-Tag: noindex');
header('Cache-Control: public, max-age=3600');
$origin = 'https://rihla.kesug.com';
$urls = [];
try {
    $pages = $database->pdo()->query("SELECT slug, updated_at FROM cms_pages WHERE status='published' AND allow_search=1 ORDER BY is_home DESC, sort_order ASC, id ASC")->fetchAll(PDO::FETCH_ASSOC);
    foreach ($pages as $page) {
        $slug = (string) $page['slug'];
        $path = $slug === 'home' ? '/' : '/' . \App\Includes\CmsService::publicUrlForSlug($slug);
        foreach (['ar', 'en'] as $language) {
            $separator = str_contains($path, '?') ? '&' : '?';
            $urls[] = ['loc' => $origin . $path . $separator . 'lang=' . $language, 'path' => $path, 'lastmod' => (string) ($page['updated_at'] ?? ''), 'priority' => $slug === 'home' ? '1.0' : '0.6'];
        }
    }
    $contentItems = $database->pdo()->query("SELECT content_type, slug, updated_at FROM cms_content_items WHERE status='published' AND deleted_at IS NULL AND (starts_at IS NULL OR starts_at <= NOW()) AND (ends_at IS NULL OR ends_at >= NOW()) ORDER BY updated_at DESC, id DESC")->fetchAll(PDO::FETCH_ASSOC);
    foreach ($contentItems as $item) {
        $type = (string) $item['content_type'];
        $slug = (string) $item['slug'];
        $path = "/content/{$type}/{$slug}/";
        foreach (['ar', 'en'] as $language) {
            $urls[] = ['loc' => $origin . $path . '?lang=' . $language, 'path' => $path, 'lastmod' => (string) ($item['updated_at'] ?? ''), 'priority' => '0.5'];
        }
    }
} catch (Throwable) {
    foreach (['/' => '1.0', '/about.php' => '0.7', '/contact.php' => '0.6', '/privacy.php' => '0.3', '/developers.php' => '0.5'] as $path => $priority) {
        foreach (['ar', 'en'] as $language) $urls[] = ['loc' => $origin . $path . '?lang=' . $language, 'path' => $path, 'lastmod' => '', 'priority' => $priority];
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
    foreach (['ar', 'en'] as $language) {
        $separator = str_contains($item['path'], '?') ? '&' : '?';
        $alternate = $origin . $item['path'] . $separator . 'lang=' . $language;
        $xml[] = '    <xhtml:link rel="alternate" hreflang="' . $language . '" href="' . htmlspecialchars($alternate, ENT_XML1 | ENT_QUOTES, 'UTF-8') . '" />';
    }
    $xml[] = '    <xhtml:link rel="alternate" hreflang="x-default" href="' . htmlspecialchars($origin . $item['path'] . (str_contains($item['path'], '?') ? '&' : '?') . 'lang=ar', ENT_XML1 | ENT_QUOTES, 'UTF-8') . '" />';
    $xml[] = '    <changefreq>weekly</changefreq>';
    $xml[] = '    <priority>' . $item['priority'] . '</priority>';
    $xml[] = '  </url>';
}
$xml[] = '</urlset>';
echo implode("\n", $xml) . "\n";
