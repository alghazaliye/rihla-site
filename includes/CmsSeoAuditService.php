<?php
declare(strict_types=1);

namespace App\Includes;

use App\Classes\Database;

final class CmsSeoAuditService
{
    public function __construct(private Database $database, private string $baseUrl) {}

    public function internalLinks(array $actor): array
    {
        if (!in_array('super_admin', $actor['roles'] ?? [], true) && !array_intersect(['cms.seo.manage', 'manage_settings'], $actor['permissions'] ?? [])) Response::error('لا تملك صلاحية تدقيق SEO.', 'FORBIDDEN', 403);
        $sources = [];
        $pages = $this->database->pdo()->query("SELECT p.slug, s.content_json FROM cms_pages p JOIN cms_sections s ON s.page_id=p.id WHERE p.status='published' AND s.is_active=1")->fetchAll();
        foreach ($pages as $row) $sources[] = ['source' => '/page.php?slug=' . $row['slug'], 'body' => (string) $row['content_json']];
        $content = $this->database->pdo()->query("SELECT content_type,slug,content_json FROM cms_content_items WHERE status='published' AND deleted_at IS NULL")->fetchAll();
        foreach ($content as $row) $sources[] = ['source' => '/content/' . $row['content_type'] . '/' . $row['slug'] . '/', 'body' => (string) $row['content_json']];
        $found = [];
        foreach ($sources as $source) {
            preg_match_all('#(?:https?://[^\s"\'<>]+|/[-a-zA-Z0-9_./?=&%#]+)#', $source['body'], $matches);
            foreach (array_unique($matches[0] ?? []) as $link) {
                if (str_starts_with($link, '#') || str_starts_with($link, 'mailto:') || str_starts_with($link, 'tel:')) continue;
                $url = str_starts_with($link, 'http') ? $link : rtrim($this->baseUrl, '/') . '/' . ltrim($link, '/');
                if (!str_starts_with($url, rtrim($this->baseUrl, '/'))) continue;
                $key = $source['source'] . '|' . $url;
                if (isset($found[$key])) continue;
                $found[$key] = ['source' => $source['source'], 'url' => $url, 'status' => $this->status($url)];
            }
        }
        return array_values($found);
    }

    private function status(string $url): int
    {
        $handle = curl_init($url);
        curl_setopt_array($handle, [CURLOPT_NOBODY => true, CURLOPT_FOLLOWLOCATION => true, CURLOPT_MAXREDIRS => 3, CURLOPT_CONNECTTIMEOUT => 2, CURLOPT_TIMEOUT => 5, CURLOPT_RETURNTRANSFER => true, CURLOPT_USERAGENT => 'Rihla-CMS-SEO-Audit/1.0']);
        curl_exec($handle);
        $status = (int) curl_getinfo($handle, CURLINFO_RESPONSE_CODE);
        curl_close($handle);
        return $status ?: 0;
    }
}
