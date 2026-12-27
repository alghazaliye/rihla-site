<?php

declare(strict_types=1);

namespace App\Includes;

final class Seo
{
    /** وسوم الأيقونات والهوية المشتركة؛ تبقى متوافقة مع المسارات الفرعية للمشروع. */
    public static function brandHeadTags(string $basePath = ''): string
    {
        $base = $basePath === '' ? '' : rtrim(str_replace('\\', '/', $basePath), '/') . '/';
        $version = '20261222-01';
        $url = static fn(string $relative): string => htmlspecialchars($base . ltrim($relative, '/'), ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8') . '?v=' . $version;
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

    /**
     * إنشاء أصل موثوق من app_url، مع الاحتفاظ ببادئة تثبيت المشروع.
     * لا يعتمد على Host أو X-Forwarded-Host المرسل من الطلب.
     */
    public static function baseUrl(string $configuredUrl): string
    {
        $parts = parse_url(trim($configuredUrl));
        if (!is_array($parts)
            || !in_array(strtolower((string) ($parts['scheme'] ?? '')), ['http', 'https'], true)
            || empty($parts['host'])
            || isset($parts['user'])
            || isset($parts['pass'])
            || isset($parts['query'])
            || isset($parts['fragment'])) {
            return 'https://localhost';
        }

        $scheme = strtolower((string) $parts['scheme']);
        $host = (string) $parts['host'];
        if (filter_var($host, FILTER_VALIDATE_IP) === false
            && filter_var($host, FILTER_VALIDATE_DOMAIN, FILTER_FLAG_HOSTNAME) === false) {
            return 'https://localhost';
        }
        $port = isset($parts['port']) && (int) $parts['port'] >= 1 && (int) $parts['port'] <= 65535
            ? ':' . (int) $parts['port']
            : '';
        $path = '/' . trim((string) ($parts['path'] ?? ''), '/');
        return $scheme . '://' . $host . $port . ($path === '/' ? '' : $path);
    }

    private static function isHttpUrl(string $url): bool
    {
        if (filter_var($url, FILTER_VALIDATE_URL) === false) {
            return false;
        }
        $scheme = strtolower((string) parse_url($url, PHP_URL_SCHEME));
        return in_array($scheme, ['http', 'https'], true);
    }

    private static function urlForPath(string $baseUrl, string $path, string $language): string
    {
        $path = trim($path);
        if ($path === '') {
            $path = '/';
        }
        if ($path[0] !== '/') {
            $path = '/' . $path;
        }
        $url = rtrim($baseUrl, '/') . $path;
        $separator = str_contains($url, '?') ? '&' : '?';
        return $url . $separator . 'lang=' . rawurlencode($language);
    }

    /**
     * @param array<string,mixed> $input
     * @return string
     */
    public static function tags(array $input = []): string
    {
        $baseUrl = self::baseUrl((string) ($input['base_url'] ?? ''));
        $siteName = trim((string) ($input['site_name'] ?? 'هيّا نسافر')) ?: 'هيّا نسافر';
        $title = trim((string) ($input['title'] ?? $siteName)) ?: $siteName;
        $description = trim((string) ($input['description'] ?? 'لا تلف.. قارن واحجز! هيّا نسافر منصة حجز تذاكر الباصات والنقل البري بين المدن: ابحث عن رحلتك، اختر مقعدك، وأكمل حجزك بثقة.'));
        $path = trim((string) ($input['path'] ?? '/'));
        if ($path === '') $path = '/';
        if ($path[0] !== '/') $path = '/' . $path;
        $language = strtolower(trim((string) ($input['language'] ?? 'ar')));
        $language = preg_match('/^[a-z]{2,3}(?:-[a-z0-9]{2,8})*$/i', $language) === 1 ? $language : 'ar';
        $locale = str_starts_with($language, 'ar') ? 'ar_YE' : (str_starts_with($language, 'en') ? 'en_US' : str_replace('-', '_', $language));
        $localizedUrl = self::urlForPath($baseUrl, $path, $language);

        $canonicalInput = trim((string) ($input['canonical'] ?? ''));
        $canonical = self::isHttpUrl($canonicalInput) ? $canonicalInput : $localizedUrl;
        $imageInput = trim((string) ($input['image'] ?? ''));
        $image = self::isHttpUrl($imageInput)
            ? $imageInput
            : rtrim($baseUrl, '/') . '/' . ltrim($imageInput !== '' ? $imageInput : '/uploads/site/brand/og-image.png', '/');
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
                    '@id' => $baseUrl . '/#organization',
                    'name' => $siteName,
                    'url' => $baseUrl . '/',
                    'logo' => $image,
                    'description' => $description,
                    'sameAs' => [],
                ],
                [
                    '@type' => 'WebSite',
                    '@id' => $baseUrl . '/#website',
                    'url' => $baseUrl . '/',
                    'name' => $siteName,
                    'inLanguage' => $language,
                    'publisher' => ['@id' => $baseUrl . '/#organization'],
                ],
            ],
        ];
        if (($input['page_type'] ?? '') === 'home') {
            $json['@graph'][1]['potentialAction'] = [
                '@type' => 'SearchAction',
                'target' => $baseUrl . '/search/?q={search_term_string}',
                'query-input' => 'required name=search_term_string',
            ];
        }

        $e = static fn(string $value): string => htmlspecialchars($value, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
        $tags = [
            '<meta name="description" content="' . $e($description) . '">',
        ];
        if ($keywords !== '') $tags[] = '<meta name="keywords" content="' . $e($keywords) . '">';
        $tags[] = '<meta name="robots" content="' . $e($robots) . '">';
        $tags[] = '<link rel="canonical" href="' . $e($canonical) . '">';

        if (!empty($input['include_alternates'])) {
            $alternates = [];
            if (is_array($input['alternate_urls'] ?? null)) {
                foreach ($input['alternate_urls'] as $code => $url) {
                    $code = strtolower(trim((string) $code));
                    $url = trim((string) $url);
                    if (preg_match('/^[a-z]{2,3}(?:-[a-z0-9]{2,8})*$/i', $code) === 1 && self::isHttpUrl($url)) {
                        $alternates[$code] = $url;
                    }
                }
            } else {
                $languages = is_array($input['available_languages'] ?? null) ? $input['available_languages'] : [$language];
                foreach ($languages as $code) {
                    $code = strtolower(trim((string) $code));
                    if (preg_match('/^[a-z]{2,3}(?:-[a-z0-9]{2,8})*$/i', $code) === 1) {
                        $alternates[$code] = self::urlForPath($baseUrl, $path, $code);
                    }
                }
            }
            foreach ($alternates as $code => $url) {
                $tags[] = '<link rel="alternate" hreflang="' . $e($code) . '" href="' . $e($url) . '">';
            }
            if ($alternates !== []) {
                $defaultCode = strtolower(trim((string) ($input['default_language'] ?? '')));
                $defaultUrl = trim((string) ($input['default_alternate_url'] ?? ''));
                if (!self::isHttpUrl($defaultUrl)) {
                    $defaultUrl = $alternates[$defaultCode] ?? reset($alternates);
                }
                $tags[] = '<link rel="alternate" hreflang="x-default" href="' . $e((string) $defaultUrl) . '">';
            }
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
            '<script type="application/ld+json">' . json_encode($json, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_HEX_TAG | JSON_HEX_AMP | JSON_THROW_ON_ERROR) . '</script>',
        ]);
        return implode("\n  ", $tags);
    }
}
