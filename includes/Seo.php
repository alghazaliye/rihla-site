<?php

declare(strict_types=1);

namespace App\Includes;

final class Seo
{
    /** @param array<string,mixed> $input */
    public static function tags(array $input = []): string
    {
        $siteName = trim((string) ($input['site_name'] ?? 'منصة رِحلة')) ?: 'منصة رِحلة';
        $title = trim((string) ($input['title'] ?? $siteName));
        $description = trim((string) ($input['description'] ?? 'احجز رحلات الباصات بين المدن بسهولة وأمان مع منصة رِحلة. ابحث عن الرحلة، اختر مقعدك، وتابع حجزك من حسابك.'));
        $path = (string) ($input['path'] ?? '/');
        $canonicalInput = trim((string) ($input['canonical'] ?? ''));
        $canonical = $canonicalInput !== ''
            ? $canonicalInput
            : 'https://rihla.kesug.com' . ($path === '/' ? '/' : '/' . ltrim($path, '/'));
        $imageInput = trim((string) ($input['image'] ?? ''));
        $image = $imageInput !== '' ? $imageInput : 'https://rihla.kesug.com/uploads/site/logo.png';
        $keywords = trim((string) ($input['keywords'] ?? ''));
        $type = (string) ($input['type'] ?? 'website');
        $language = strtolower(trim((string) ($input['language'] ?? 'ar')));
        $locale = match (true) {
            str_starts_with($language, 'ar') => 'ar_YE',
            str_starts_with($language, 'en') => 'en_US',
            default => str_replace('-', '_', $language),
        };
        $robots = (string) ($input['robots'] ?? 'index,follow,max-image-preview:large,max-snippet:-1,max-video-preview:-1');
        $json = [
            '@context' => 'https://schema.org',
            '@graph' => [
                [
                    '@type' => 'Organization',
                    '@id' => 'https://rihla.kesug.com/#organization',
                    'name' => $siteName,
                    'url' => 'https://rihla.kesug.com/',
                    'logo' => $image,
                    'description' => $description,
                    'sameAs' => [],
                ],
                [
                    '@type' => 'WebSite',
                    '@id' => 'https://rihla.kesug.com/#website',
                    'url' => 'https://rihla.kesug.com/',
                    'name' => $siteName,
                    'inLanguage' => $language,
                    'publisher' => ['@id' => 'https://rihla.kesug.com/#organization'],
                ],
            ],
        ];
        if (($input['page_type'] ?? '') === 'home') {
            $json['@graph'][1]['potentialAction'] = [
                '@type' => 'SearchAction',
                'target' => 'https://rihla.kesug.com/search/?q={search_term_string}',
                'query-input' => 'required name=search_term_string',
            ];
        }
        $e = static fn(string $value): string => htmlspecialchars($value, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
        $tags = [
            '<meta name="description" content="' . $e($description) . '">',
        ];
        if ($keywords !== '') {
            $tags[] = '<meta name="keywords" content="' . $e($keywords) . '">';
        }
        $tags = array_merge($tags, [
            '<meta name="robots" content="' . $e($robots) . '">',
            '<link rel="canonical" href="' . $e($canonical) . '">',
            '<meta property="og:type" content="' . $e($type) . '">',
            '<meta property="og:site_name" content="' . $e($siteName) . '">',
            '<meta property="og:title" content="' . $e($title) . '">',
            '<meta property="og:description" content="' . $e($description) . '">',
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
