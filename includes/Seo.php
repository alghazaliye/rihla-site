<?php

declare(strict_types=1);

namespace App\Includes;

final class Seo
{
    /**
     * وسوم الأيقونات والهوية المشتركة (favicon / Apple Touch / PWA / manifest / theme-color)
     * تُبنى من مسار المشروع كي تعمل مع أي عمق للصفحة أو المسار المختصر.
     */
    public static function brandHeadTags(string $basePath = ''): string
    {
        $base = $basePath === '' ? '' : rtrim(str_replace('\\', '/', $basePath), '/') . '/';
        $version = '20261222-01';
        $url = static fn(string $rel): string => htmlspecialchars($base . ltrim($rel, '/'), ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8') . '?v=' . $version;
        $tags = [
            '<link rel="icon" href="' . $url('uploads/site/brand/favicon.ico') . '" sizes="any">',
            '<link rel="icon" type="image/png" sizes="32x32" href="' . $url('uploads/site/brand/favicon-32.png') . '">',
            '<link rel="icon" type="image/png" sizes="16x16" href="' . $url('uploads/site/brand/favicon-16.png') . '">',
            '<link rel="apple-touch-icon" sizes="180x180" href="' . $url('uploads/site/brand/apple-touch-icon.png') . '">',
            '<link rel="manifest" href="' . $url('manifest.json') . '">',
            '<meta name="theme-color" content="#0B2D5D">',
            '<meta name="apple-mobile-web-app-capable" content="yes">',
            '<meta name="apple-mobile-web-app-status-bar-style" content="black-translucent">',
            '<meta name="apple-mobile-web-app-title" content="هيّا نسافر">',
            '<meta name="application-name" content="هيّا نسافر">',
            '<meta name="msapplication-TileColor" content="#0B2D5D">',
            '<meta name="msapplication-TileImage" content="' . $url('uploads/site/brand/favicon-256.png') . '">',
        ];
        return implode("\n  ", $tags);
    }

    /** @param array<string,mixed> $input */
    public static function tags(array $input = []): string
    {
        $origin = 'https://rihla.kesug.com';
        $siteName = trim((string) ($input['site_name'] ?? 'هيّا نسافر')) ?: 'هيّا نسافر';
        $title = trim((string) ($input['title'] ?? $siteName)) ?: $siteName;
        $description = trim((string) ($input['description'] ?? 'لا تلف.. قارن واحجز! هيّا نسافر منصة حجز تذاكر الباصات والنقل البري بين المدن: ابحث عن رحلتك، اختر مقعدك، وأكمل حجزك بثقة.'));
        $path = trim((string) ($input['path'] ?? '/'));
        if ($path === '') $path = '/';
        if ($path[0] !== '/') $path = '/' . $path;
        $language = strtolower(trim((string) ($input['language'] ?? 'ar')));
        $language = str_starts_with($language, 'en') ? 'en' : 'ar';
        $locale = $language === 'ar' ? 'ar_YE' : 'en_US';
        $localizedUrl = rtrim($origin, '/') . $path;
        $langParam = str_contains($localizedUrl, '?') ? '&lang=' : '?lang=';
        $localizedUrl .= $langParam . $language;
        $canonicalInput = trim((string) ($input['canonical'] ?? ''));
        $canonical = $canonicalInput !== '' && filter_var($canonicalInput, FILTER_VALIDATE_URL)
            ? $canonicalInput
            : $localizedUrl;
        $imageInput = trim((string) ($input['image'] ?? ''));
        $image = $imageInput !== '' ? $imageInput : $origin . '/uploads/site/brand/og-image.png';
        if (!preg_match('#^https://#i', $image)) $image = $origin . '/' . ltrim($image, '/');
        $keywords = trim((string) ($input['keywords'] ?? ''));
        $type = (string) ($input['type'] ?? 'website');
        $robots = (string) ($input['robots'] ?? 'index,follow,max-image-preview:large,max-snippet:-1,max-video-preview:-1');
        $ogTitle = trim((string) ($input['og_title'] ?? $title)) ?: $title;
        $ogDescription = trim((string) ($input['og_description'] ?? $description)) ?: $description;
        $json = [
            '@context' => 'https://schema.org',
            '@graph' => [
                [
                    '@type' => 'Organization',
                    '@id' => $origin . '/#organization',
                    'name' => $siteName,
                    'url' => $origin . '/',
                    'logo' => $image,
                    'description' => $description,
                    'sameAs' => [],
                ],
                [
                    '@type' => 'WebSite',
                    '@id' => $origin . '/#website',
                    'url' => $origin . '/',
                    'name' => $siteName,
                    'inLanguage' => $language,
                    'publisher' => ['@id' => $origin . '/#organization'],
                ],
            ],
        ];
        if (($input['page_type'] ?? '') === 'home') {
            $json['@graph'][1]['potentialAction'] = [
                '@type' => 'SearchAction',
                'target' => $origin . '/search/?q={search_term_string}',
                'query-input' => 'required name=search_term_string',
            ];
        }
        $e = static fn(string $value): string => htmlspecialchars($value, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
        $tags = [
            '<meta name="description" content="' . $e($description) . '">',
        ];
        if ($keywords !== '') $tags[] = '<meta name="keywords" content="' . $e($keywords) . '">';
        $tags = array_merge($tags, [
            '<meta name="robots" content="' . $e($robots) . '">',
            '<link rel="canonical" href="' . $e($canonical) . '">',
        ]);
        if (!empty($input['include_alternates'])) {
            foreach (['ar', 'en'] as $code) {
                $alternate = rtrim($origin, '/') . $path . (str_contains($path, '?') ? '&lang=' : '?lang=') . $code;
                $tags[] = '<link rel="alternate" hreflang="' . $code . '" href="' . $e($alternate) . '">';
            }
            $defaultUrl = rtrim($origin, '/') . $path . (str_contains($path, '?') ? '&lang=' : '?lang=') . 'ar';
            $tags[] = '<link rel="alternate" hreflang="x-default" href="' . $e($defaultUrl) . '">';
        }
        $tags = array_merge($tags, [
            '<meta property="og:type" content="' . $e($type) . '">',
            '<meta property="og:site_name" content="' . $e($siteName) . '">',
            '<meta property="og:title" content="' . $e($ogTitle) . '">',
            '<meta property="og:description" content="' . $e($ogDescription) . '">',
            '<meta property="og:url" content="' . $e($canonical) . '">',
            '<meta property="og:image" content="' . $e($image) . '">',
            '<meta property="og:image:alt" content="' . $e($siteName) . '">',
            '<meta property="og:locale" content="' . $e($locale) . '">',
            '<meta name="twitter:card" content="summary_large_image">',
            '<meta name="twitter:title" content="' . $e($title) . '">',
            '<meta name="twitter:description" content="' . $e($description) . '">',
            '<meta name="twitter:image" content="' . $e($image) . '">',
            '<meta name="twitter:image:alt" content="' . $e($siteName) . '">',
            '<script type="application/ld+json">' . json_encode($json, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_HEX_TAG | JSON_HEX_AMP) . '</script>',
        ]);
        return implode("\n  ", $tags);
    }
}
