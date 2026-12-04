<?php

declare(strict_types=1);

namespace App\Includes;

use App\Classes\Database;
use PDO;

final class CmsService
{
    private const STATUSES = ['published', 'draft', 'disabled'];
    private const MENU_LOCATIONS = ['header', 'footer', 'services', 'contact', 'social', 'quick'];

    public function __construct(private Database $database)
    {
        $this->ensureTables();
    }

    private function ensureTables(): void
    {
        $pdo = $this->database->pdo();

        $queries = [
            "CREATE TABLE IF NOT EXISTS cms_pages (
                id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
                slug VARCHAR(100) NOT NULL UNIQUE,
                title_ar VARCHAR(255) NOT NULL,
                status ENUM('published', 'draft', 'disabled') NOT NULL DEFAULT 'draft',
                show_in_header TINYINT(1) NOT NULL DEFAULT 0,
                show_in_footer TINYINT(1) NOT NULL DEFAULT 0,
                allow_search TINYINT(1) NOT NULL DEFAULT 1,
                seo_title VARCHAR(255) NULL,
                seo_description TEXT NULL,
                seo_keywords VARCHAR(255) NULL,
                og_image VARCHAR(255) NULL,
                canonical_url VARCHAR(255) NULL,
                og_title VARCHAR(255) NULL,
                og_description TEXT NULL,
                robots VARCHAR(50) NULL DEFAULT 'index,follow',
                published_at DATETIME NULL,
                is_home TINYINT(1) NOT NULL DEFAULT 0,
                sort_order INT NOT NULL DEFAULT 0,
                updated_by BIGINT UNSIGNED NULL,
                created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
                updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
                INDEX idx_cms_pages_status (status, sort_order)
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci",

            "CREATE TABLE IF NOT EXISTS cms_sections (
                id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
                page_id INT UNSIGNED NOT NULL,
                type VARCHAR(50) NOT NULL,
                title_ar VARCHAR(255) NULL,
                content_json JSON NULL,
                sort_order INT NOT NULL DEFAULT 0,
                is_active TINYINT(1) NOT NULL DEFAULT 1,
                updated_by BIGINT UNSIGNED NULL,
                created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
                updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
                INDEX idx_cms_sections_page (page_id, sort_order),
                FOREIGN KEY (page_id) REFERENCES cms_pages(id) ON DELETE CASCADE
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci",

            "CREATE TABLE IF NOT EXISTS cms_media (
                id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
                filename VARCHAR(255) NOT NULL,
                original_name VARCHAR(255) NOT NULL,
                mime_type VARCHAR(100) NOT NULL,
                file_size INT UNSIGNED NOT NULL,
                alt_text_ar VARCHAR(255) NULL,
                title_ar VARCHAR(255) NULL,
                path VARCHAR(255) NOT NULL,
                folder_id INT UNSIGNED NULL,
                media_type ENUM('image','document','video','other') NOT NULL DEFAULT 'image',
                width INT UNSIGNED NULL,
                height INT UNSIGNED NULL,
                checksum CHAR(64) NULL,
                created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
                updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci",

            "CREATE TABLE IF NOT EXISTS cms_menus (
                id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
                parent_id INT UNSIGNED NULL,
                title_ar VARCHAR(100) NOT NULL,
                url VARCHAR(255) NULL,
                page_id INT UNSIGNED NULL,
                icon VARCHAR(50) NULL,
                location ENUM('header','footer','services','contact','social','quick') NOT NULL DEFAULT 'header',
                target ENUM('_self','_blank') NOT NULL DEFAULT '_self',
                sort_order INT NOT NULL DEFAULT 0,
                is_active TINYINT(1) NOT NULL DEFAULT 1,
                created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
                updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
                FOREIGN KEY (parent_id) REFERENCES cms_menus(id) ON DELETE CASCADE,
                FOREIGN KEY (page_id) REFERENCES cms_pages(id) ON DELETE SET NULL
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci",

            "CREATE TABLE IF NOT EXISTS cms_media_folders (
                id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
                name_ar VARCHAR(180) NOT NULL,
                parent_id INT UNSIGNED NULL,
                sort_order SMALLINT NOT NULL DEFAULT 0,
                created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
                INDEX idx_cms_media_folders_parent (parent_id, sort_order)
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci",

            "CREATE TABLE IF NOT EXISTS cms_page_versions (
                id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
                page_id INT UNSIGNED NOT NULL,
                snapshot_json LONGTEXT NOT NULL,
                status VARCHAR(20) NOT NULL DEFAULT 'draft',
                note VARCHAR(255) NULL,
                created_by BIGINT UNSIGNED NULL,
                created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
                INDEX idx_cms_page_versions_page (page_id, id),
                CONSTRAINT fk_cms_page_versions_page FOREIGN KEY (page_id) REFERENCES cms_pages(id) ON DELETE CASCADE
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci",

            "CREATE TABLE IF NOT EXISTS cms_redirects (
                id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
                old_slug VARCHAR(150) NOT NULL UNIQUE,
                new_slug VARCHAR(150) NOT NULL,
                status_code SMALLINT NOT NULL DEFAULT 301,
                hits INT UNSIGNED NOT NULL DEFAULT 0,
                created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci",

            "CREATE TABLE IF NOT EXISTS cms_settings (
                setting_key VARCHAR(60) NOT NULL PRIMARY KEY,
                setting_value TEXT NULL,
                updated_by BIGINT UNSIGNED NULL,
                updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci",

            "CREATE TABLE IF NOT EXISTS contact_branches (
                id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
                name_ar VARCHAR(180) NOT NULL,
                address_ar VARCHAR(500) NULL,
                phone VARCHAR(60) NULL,
                whatsapp VARCHAR(60) NULL,
                email VARCHAR(180) NULL,
                map_url VARCHAR(1000) NULL,
                latitude DECIMAL(10,7) NULL,
                longitude DECIMAL(10,7) NULL,
                hours_ar VARCHAR(500) NULL,
                status ENUM('active','inactive') NOT NULL DEFAULT 'active',
                sort_order SMALLINT NOT NULL DEFAULT 0,
                created_by BIGINT UNSIGNED NULL,
                updated_by BIGINT UNSIGNED NULL,
                created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
                updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
                INDEX idx_contact_branches_status_order (status, sort_order, id)
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci",
        ];

        foreach ($queries as $query) {
            $pdo->exec($query);
        }

        // ترقية آمنة للتركيبات القديمة (تُطبَّق مرة واحدة عند الحاجة فقط).
        $alters = [
            "ALTER TABLE cms_pages ADD COLUMN IF NOT EXISTS canonical_url VARCHAR(255) NULL",
            "ALTER TABLE cms_pages ADD COLUMN IF NOT EXISTS og_title VARCHAR(255) NULL",
            "ALTER TABLE cms_pages ADD COLUMN IF NOT EXISTS og_description TEXT NULL",
            "ALTER TABLE cms_pages ADD COLUMN IF NOT EXISTS robots VARCHAR(50) NULL DEFAULT 'index,follow'",
            "ALTER TABLE cms_pages ADD COLUMN IF NOT EXISTS published_at DATETIME NULL",
            "ALTER TABLE cms_pages ADD COLUMN IF NOT EXISTS is_home TINYINT(1) NOT NULL DEFAULT 0",
            "ALTER TABLE cms_pages ADD COLUMN IF NOT EXISTS updated_by BIGINT UNSIGNED NULL",
            "ALTER TABLE cms_sections ADD COLUMN IF NOT EXISTS updated_by BIGINT UNSIGNED NULL",
            "ALTER TABLE cms_media ADD COLUMN IF NOT EXISTS folder_id INT UNSIGNED NULL",
            "ALTER TABLE cms_media ADD COLUMN IF NOT EXISTS title_ar VARCHAR(255) NULL",
            "ALTER TABLE cms_media ADD COLUMN IF NOT EXISTS media_type ENUM('image','document','video','other') NOT NULL DEFAULT 'image'",
            "ALTER TABLE cms_media ADD COLUMN IF NOT EXISTS width INT UNSIGNED NULL",
            "ALTER TABLE cms_media ADD COLUMN IF NOT EXISTS height INT UNSIGNED NULL",
            "ALTER TABLE cms_media ADD COLUMN IF NOT EXISTS checksum CHAR(64) NULL",
            "ALTER TABLE cms_media ADD COLUMN IF NOT EXISTS updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP",
            "ALTER TABLE cms_menus ADD COLUMN IF NOT EXISTS target ENUM('_self','_blank') NOT NULL DEFAULT '_self'",
            "ALTER TABLE cms_menus MODIFY COLUMN location ENUM('header','footer','services','contact','social','quick') NOT NULL DEFAULT 'header'",
            "ALTER TABLE cms_menus ADD COLUMN IF NOT EXISTS created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP",
            "ALTER TABLE cms_menus ADD COLUMN IF NOT EXISTS updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP",
        ];
        foreach ($alters as $alter) {
            try {
                $pdo->exec($alter);
            } catch (\Throwable) {
            }
        }

        // بذور آمنة
        try {
            $pdo->exec("INSERT IGNORE INTO cms_settings (setting_key, setting_value) VALUES ('disabled_page_behavior', '404')");
        } catch (\Throwable) {
        }

        $count = (int) $pdo->query("SELECT COUNT(*) FROM cms_pages")->fetchColumn();
        if ($count === 0) {
            $initialPages = [
                ['slug' => 'home', 'title' => 'الصفحة الرئيسية', 'status' => 'published', 'home' => 1],
                ['slug' => 'about', 'title' => 'من نحن', 'status' => 'published', 'home' => 0],
                ['slug' => 'contact', 'title' => 'اتصل بنا', 'status' => 'published', 'home' => 0],
                ['slug' => 'privacy', 'title' => 'سياسة الخصوصية', 'status' => 'published', 'home' => 0],
                ['slug' => 'terms', 'title' => 'الشروط والأحكام', 'status' => 'published', 'home' => 0],
                ['slug' => 'developers', 'title' => 'مركز المطورين', 'status' => 'published', 'home' => 0],
                ['slug' => 'api-docs', 'title' => 'واجهة API', 'status' => 'published', 'home' => 0],
                ['slug' => 'faq', 'title' => 'الأسئلة الشائعة', 'status' => 'published', 'home' => 0],
                ['slug' => 'services', 'title' => 'الخدمات', 'status' => 'published', 'home' => 0],
            ];
            $stmt = $pdo->prepare("INSERT INTO cms_pages (slug, title_ar, status, is_home, published_at) VALUES (:slug, :title, :status, :home, NOW())");
            foreach ($initialPages as $page) {
                $stmt->execute($page);
            }
        } else {
            try {
                $pdo->exec("UPDATE cms_pages SET published_at = updated_at WHERE status = 'published' AND published_at IS NULL");
            } catch (\Throwable) {
            }
            try {
                if ((int) $pdo->query("SELECT COUNT(*) FROM cms_pages WHERE is_home = 1")->fetchColumn() === 0) {
                    $pdo->exec("UPDATE cms_pages SET is_home = 1 WHERE slug = 'home' LIMIT 1");
                }
            } catch (\Throwable) {
            }
        }
    }

    private function assertCanManage(array $actor): void
    {
        if (!in_array('super_admin', $actor['roles'] ?? [], true) && !in_array('manage_settings', $actor['permissions'] ?? [], true)) {
            Response::error('لا تملك صلاحية إدارة محتوى المنصة.', 'FORBIDDEN', 403);
        }
    }

    /**
     * يحوّل رابط الصفحة المختصر إلى مسار عام صالح للاستخدام في الموقع العام.
     * الصفحات الثابتة (about/contact/...) لها ملفات مستقلة، وبقية الصفحات تُعرض عبر page.php.
     */
    public static function publicUrlForSlug(?string $slug): string
    {
        $static = [
            'home' => 'customer.php',
            'about' => 'about.php',
            'contact' => 'contact.php',
            'privacy' => 'privacy.php',
            'developers' => 'developers.php',
        ];
        $slug = (string) $slug;
        if (isset($static[$slug])) {
            return $static[$slug];
        }
        return 'page.php?slug=' . rawurlencode($slug);
    }

    /** @param array<string, mixed> $input */
    private function normalizeSlug(mixed $value): string
    {
        try {
            return Security::slug($value);
        } catch (\InvalidArgumentException $e) {
            Response::error($e->getMessage(), 'VALIDATION_ERROR', 422);
        }
    }

    /** @return array<int, array<string, mixed>> */
    public function getPages(bool $publishedOnly = false): array
    {
        $sql = "SELECT * FROM cms_pages";
        if ($publishedOnly) {
            $sql .= " WHERE status = 'published'";
        }
        $sql .= " ORDER BY is_home DESC, sort_order ASC, id ASC";
        return $this->database->pdo()->query($sql)->fetchAll(PDO::FETCH_ASSOC);
    }

    /** @return array<int, array<string, mixed>> */
    public function getMenuPages(): array
    {
        return $this->database->pdo()->query("SELECT id, slug, title_ar, status, show_in_header, show_in_footer, sort_order FROM cms_pages WHERE status = 'published' ORDER BY sort_order ASC, id ASC")->fetchAll(PDO::FETCH_ASSOC);
    }

    /** @return array<string, mixed>|null */
    public function getPage(int $id): ?array
    {
        $stmt = $this->database->pdo()->prepare("SELECT * FROM cms_pages WHERE id = :id");
        $stmt->execute(['id' => $id]);
        $page = $stmt->fetch(PDO::FETCH_ASSOC);
        if ($page) {
            $page['sections'] = $this->getPageSections($id);
        }
        return $page ?: null;
    }

    /** @return array<string, mixed>|null */
    public function getPageBySlug(string $slug): ?array
    {
        return $this->getPublishedPageBySlug($slug);
    }

    /** @return array<string, mixed>|null */
    public function getPublishedPageBySlug(string $slug): ?array
    {
        $slug = (string) preg_replace('/[^a-z0-9\-]/', '', strtolower(trim($slug)));
        if ($slug === '') {
            return null;
        }
        $seen = [];
        for ($i = 0; $i < 5; $i++) {
            if (isset($seen[$slug])) {
                break;
            }
            $seen[$slug] = true;
            $stmt = $this->database->pdo()->prepare("SELECT * FROM cms_pages WHERE slug = :slug AND status = 'published' LIMIT 1");
            $stmt->execute(['slug' => $slug]);
            $page = $stmt->fetch(PDO::FETCH_ASSOC);
            if ($page) {
                $page['sections'] = $this->getPageSections((int) $page['id']);
                return $page;
            }
            $next = $this->resolveRedirect($slug);
            if ($next === null) {
                return null;
            }
            $slug = $next;
        }
        return null;
    }

    /** @return array<int, array<string, mixed>> */
    public function getPageSections(int $pageId): array
    {
        $stmt = $this->database->pdo()->prepare("SELECT * FROM cms_sections WHERE page_id = :page_id ORDER BY sort_order ASC, id ASC");
        $stmt->execute(['page_id' => $pageId]);
        $sections = $stmt->fetchAll(PDO::FETCH_ASSOC);
        foreach ($sections as &$section) {
            $section['content'] = $section['content_json'] ? json_decode((string) $section['content_json'], true) : [];
            if (!is_array($section['content'])) {
                $section['content'] = [];
            }
        }
        unset($section);
        return $sections;
    }

    /** @param array<string, mixed> $actor @param array<string, mixed> $data @return array<string, mixed> */
    public function createPage(array $actor, array $data): array
    {
        $this->assertCanManage($actor);
        $slug = $this->normalizeSlug($data['slug'] ?? '');
        $title = Security::cleanText($data['title_ar'] ?? '', 255);
        $titleEn = $this->nullable($data['title_en'] ?? null, 255);
        $status = $this->sanitizeStatus($data['status'] ?? 'draft');

        $stmt = $this->database->pdo()->prepare(
            "INSERT INTO cms_pages (slug, title_ar, title_en, status, show_in_header, show_in_footer, allow_search,
                seo_title, seo_description, seo_keywords, og_image, canonical_url, og_title, og_description, robots,
                is_home, sort_order, published_at, updated_by)
             VALUES (:slug, :title_ar, :title_en, :status, :show_in_header, :show_in_footer, :allow_search,
                :seo_title, :seo_description, :seo_keywords, :og_image, :canonical_url, :og_title, :og_description, :robots,
                :is_home, :sort_order, :published_at, :updated_by)"
        );
        $stmt->execute([
            'slug' => $slug,
            'title_ar' => $title,
            'title_en' => $titleEn,
            'status' => $status,
            'show_in_header' => $this->bool($data['show_in_header'] ?? 0),
            'show_in_footer' => $this->bool($data['show_in_footer'] ?? 0),
            'allow_search' => $this->bool($data['allow_search'] ?? 1),
            'seo_title' => $this->nullable($data['seo_title'] ?? null, 255),
            'seo_description' => $this->nullable($data['seo_description'] ?? null, 5000),
            'seo_keywords' => $this->nullable($data['seo_keywords'] ?? null, 255),
            'og_image' => $this->nullable($data['og_image'] ?? null, 255),
            'canonical_url' => $this->nullable($data['canonical_url'] ?? null, 255),
            'og_title' => $this->nullable($data['og_title'] ?? null, 255),
            'og_description' => $this->nullable($data['og_description'] ?? null, 5000),
            'robots' => $this->nullable($data['robots'] ?? 'index,follow', 50) ?? 'index,follow',
            'is_home' => $this->bool($data['is_home'] ?? 0),
            'sort_order' => (int) ($data['sort_order'] ?? 0),
            'published_at' => $status === 'published' ? date('Y-m-d H:i:s') : null,
            'updated_by' => (int) ($actor['id'] ?? 0) ?: null,
        ]);
        $id = (int) $this->database->pdo()->lastInsertId();
        if ($status === 'published') {
            $this->enforceSingleHome($id, $this->bool($data['is_home'] ?? 0));
        }
        $this->audit($actor, 'cms_page_created', $id, null, ['slug' => $slug, 'title_ar' => $title, 'status' => $status]);
        return $this->getPage($id) ?? [];
    }

    /** @param array<string, mixed> $actor @param array<string, mixed> $data @return array<string, mixed> */
    public function updatePage(array $actor, int $id, array $data): array
    {
        $this->assertCanManage($actor);
        $current = $this->getPage($id);
        if (!$current) {
            Response::error('الصفحة غير موجودة.', 'NOT_FOUND', 404);
        }
        $slug = $this->normalizeSlug($data['slug'] ?? $current['slug']);
        $title = Security::cleanText($data['title_ar'] ?? $current['title_ar'], 255);
        $status = $this->sanitizeStatus($data['status'] ?? $current['status']);
        $isHome = $this->bool($data['is_home'] ?? $current['is_home']);

        $oldSlug = (string) $current['slug'];
        if ($oldSlug !== $slug) {
            $exists = $this->database->pdo()->prepare("SELECT COUNT(*) FROM cms_pages WHERE slug = :slug AND id <> :id");
            $exists->execute(['slug' => $slug, 'id' => $id]);
            if ((int) $exists->fetchColumn() > 0) {
                Response::error('الرابط المختصر مستخدم بالفعل بصفحة أخرى.', 'VALIDATION_ERROR', 422);
            }
        }

        $publishedAt = $current['published_at'] ?? null;
        if ($status === 'published' && empty($publishedAt)) {
            $publishedAt = date('Y-m-d H:i:s');
        }

        $stmt = $this->database->pdo()->prepare(
            "UPDATE cms_pages SET
                slug = :slug, title_ar = :title_ar, status = :status,
                show_in_header = :show_in_header, show_in_footer = :show_in_footer, allow_search = :allow_search,
                seo_title = :seo_title, seo_description = :seo_description, seo_keywords = :seo_keywords,
                og_image = :og_image, canonical_url = :canonical_url, og_title = :og_title, og_description = :og_description,
                robots = :robots, is_home = :is_home, sort_order = :sort_order, published_at = :published_at, updated_by = :updated_by
             WHERE id = :id"
        );
        $stmt->execute([
            'id' => $id,
            'slug' => $slug,
            'title_ar' => $title,
            'status' => $status,
            'show_in_header' => $this->bool($data['show_in_header'] ?? $current['show_in_header']),
            'show_in_footer' => $this->bool($data['show_in_footer'] ?? $current['show_in_footer']),
            'allow_search' => $this->bool($data['allow_search'] ?? $current['allow_search']),
            'seo_title' => $this->nullable($data['seo_title'] ?? $current['seo_title'], 255),
            'seo_description' => $this->nullable($data['seo_description'] ?? $current['seo_description'], 5000),
            'seo_keywords' => $this->nullable($data['seo_keywords'] ?? $current['seo_keywords'], 255),
            'og_image' => $this->nullable($data['og_image'] ?? $current['og_image'], 255),
            'canonical_url' => $this->nullable($data['canonical_url'] ?? $current['canonical_url'], 255),
            'og_title' => $this->nullable($data['og_title'] ?? $current['og_title'], 255),
            'og_description' => $this->nullable($data['og_description'] ?? $current['og_description'], 5000),
            'robots' => $this->nullable($data['robots'] ?? $current['robots'], 50) ?? 'index,follow',
            'is_home' => $isHome,
            'sort_order' => (int) ($data['sort_order'] ?? $current['sort_order']),
            'published_at' => $publishedAt,
            'updated_by' => (int) ($actor['id'] ?? 0) ?: null,
        ]);

        if ($oldSlug !== $slug) {
            $this->registerRedirect($oldSlug, $slug);
        }
        $this->enforceSingleHome($id, $isHome);
        $this->audit($actor, 'cms_page_updated', $id, ['slug' => $oldSlug, 'title_ar' => $current['title_ar'], 'status' => $current['status']], ['slug' => $slug, 'title_ar' => $title, 'status' => $status]);
        return $this->getPage($id) ?? [];
    }

    /** @param array<string, mixed> $actor */
    public function deletePage(array $actor, int $id): bool
    {
        $this->assertCanManage($actor);
        $page = $this->getPage($id);
        if (!$page) {
            Response::error('الصفحة غير موجودة.', 'NOT_FOUND', 404);
        }
        $stmt = $this->database->pdo()->prepare("DELETE FROM cms_pages WHERE id = :id");
        $ok = $stmt->execute(['id' => $id]);
        $this->audit($actor, 'cms_page_deleted', $id, ['slug' => $page['slug'], 'title_ar' => $page['title_ar']], null);
        return $ok;
    }

    /** @param array<string, mixed> $actor @return array<string, mixed> */
    public function updatePageStatus(array $actor, int $id, string $status): array
    {
        $this->assertCanManage($actor);
        $status = $this->sanitizeStatus($status);
        $stmt = $this->database->pdo()->prepare("UPDATE cms_pages SET status = :status, published_at = CASE WHEN :status2 = 'published' AND published_at IS NULL THEN NOW() ELSE published_at END, updated_by = :updated_by WHERE id = :id");
        $stmt->execute(['status' => $status, 'status2' => $status, 'updated_by' => (int) ($actor['id'] ?? 0) ?: null, 'id' => $id]);
        $this->audit($actor, 'cms_page_status_changed', $id, null, ['status' => $status]);
        $page = $this->getPage($id);
        if (!$page) {
            Response::error('الصفحة غير موجودة.', 'NOT_FOUND', 404);
        }
        return $page;
    }

    /** @param array<string, mixed> $actor @return array<string, mixed> */
    public function publishPage(array $actor, int $id): array
    {
        $this->createVersion($id, 'draft', 'نسخة تلقائية قبل النشر', (int) ($actor['id'] ?? 0) ?: null);
        return $this->updatePageStatus($actor, $id, 'published');
    }

    /** @param array<string, mixed> $actor @return array<string, mixed> */
    public function unpublishPage(array $actor, int $id): array
    {
        return $this->updatePageStatus($actor, $id, 'draft');
    }

    /** @param array<string, mixed> $actor @param array<int, mixed> $order */
    public function reorderPages(array $actor, array $order): void
    {
        $this->assertCanManage($actor);
        $stmt = $this->database->pdo()->prepare("UPDATE cms_pages SET sort_order = :sort_order WHERE id = :id");
        foreach (array_values($order) as $index => $pageId) {
            $stmt->execute(['sort_order' => $index, 'id' => (int) $pageId]);
        }
        $this->audit($actor, 'cms_pages_reordered', null, null, ['order' => array_values($order)]);
    }

    /** @param array<string, mixed> $actor @param array<string, mixed> $data @return array<string, mixed> */
    public function saveSection(array $actor, int $pageId, array $data): array
    {
        $this->assertCanManage($actor);
        $type = (string) ($data['type'] ?? '');
        if (preg_match('/^[a-z0-9\-]{1,50}$/', $type) !== 1) {
            Response::error('نوع العنصر غير صالح.', 'VALIDATION_ERROR', 422);
        }
        $content = $this->sanitizeSectionContent($type, $data['content'] ?? []);
        $payload = [
            'page_id' => $pageId,
            'type' => $type,
            'title_ar' => $this->nullable($data['title_ar'] ?? null, 255),
            'content_json' => json_encode($content, JSON_UNESCAPED_UNICODE),
            'sort_order' => (int) ($data['sort_order'] ?? 0),
            'is_active' => $this->bool($data['is_active'] ?? 1),
            'updated_by' => (int) ($actor['id'] ?? 0) ?: null,
        ];

        if (isset($data['id']) && (int) $data['id'] > 0) {
            $payload['id'] = (int) $data['id'];
            $stmt = $this->database->pdo()->prepare(
                "UPDATE cms_sections SET type = :type, title_ar = :title_ar, content_json = :content_json,
                    sort_order = :sort_order, is_active = :is_active, updated_by = :updated_by
                 WHERE id = :id AND page_id = :page_id"
            );
            $stmt->execute($payload);
            $id = (int) $data['id'];
        } else {
            $stmt = $this->database->pdo()->prepare(
                "INSERT INTO cms_sections (page_id, type, title_ar, content_json, sort_order, is_active, updated_by)
                 VALUES (:page_id, :type, :title_ar, :content_json, :sort_order, :is_active, :updated_by)"
            );
            $stmt->execute($payload);
            $id = (int) $this->database->pdo()->lastInsertId();
        }

        $stmt = $this->database->pdo()->prepare("SELECT * FROM cms_sections WHERE id = :id");
        $stmt->execute(['id' => $id]);
        $section = $stmt->fetch(PDO::FETCH_ASSOC) ?: [];
        $section['content'] = isset($section['content_json']) && $section['content_json'] ? json_decode((string) $section['content_json'], true) : [];
        if (!is_array($section['content'])) {
            $section['content'] = [];
        }
        return $section;
    }

    /** @param array<string, mixed> $actor */
    public function deleteSection(array $actor, int $id): bool
    {
        $this->assertCanManage($actor);
        $stmt = $this->database->pdo()->prepare("DELETE FROM cms_sections WHERE id = :id");
        $ok = $stmt->execute(['id' => $id]);
        $this->audit($actor, 'cms_section_deleted', $id, null, null);
        return $ok;
    }

    /** @param array<string, mixed> $actor @param array<int, mixed> $sections */
    public function syncSections(array $actor, int $pageId, array $sections): void
    {
        $this->assertCanManage($actor);
        $pdo = $this->database->pdo();
        $pdo->beginTransaction();
        try {
            $existingIds = [];
            foreach (array_values($sections) as $index => $sectionData) {
                if (!is_array($sectionData)) {
                    continue;
                }
                $sectionData['sort_order'] = $index;
                $saved = $this->saveSection($actor, $pageId, $sectionData);
                if (!empty($saved['id'])) {
                    $existingIds[] = (int) $saved['id'];
                }
            }
            if (!empty($existingIds)) {
                $placeholders = implode(',', array_fill(0, count($existingIds), '?'));
                $stmt = $pdo->prepare("DELETE FROM cms_sections WHERE page_id = ? AND id NOT IN ($placeholders)");
                $stmt->execute(array_merge([$pageId], $existingIds));
            } else {
                $stmt = $pdo->prepare("DELETE FROM cms_sections WHERE page_id = ?");
                $stmt->execute([$pageId]);
            }
            $pdo->commit();
        } catch (\Throwable $e) {
            $pdo->rollBack();
            throw $e;
        }
        $this->audit($actor, 'cms_sections_synced', $pageId, null, ['count' => count($existingIds)]);
    }

    // ---------- الإصدارات (Versions) ----------

    public function createVersion(int $pageId, string $status = 'draft', ?string $note = null, ?int $userId = null): int
    {
        $page = $this->getPage($pageId);
        if (!$page) {
            Response::error('الصفحة غير موجودة.', 'NOT_FOUND', 404);
        }
        $snapshot = json_encode(['page' => $page, 'sections' => $page['sections'] ?? []], JSON_UNESCAPED_UNICODE);
        $stmt = $this->database->pdo()->prepare(
            "INSERT INTO cms_page_versions (page_id, snapshot_json, status, note, created_by) VALUES (:page_id, :snapshot, :status, :note, :created_by)"
        );
        $stmt->execute([
            'page_id' => $pageId,
            'snapshot' => $snapshot,
            'status' => $this->sanitizeStatus($status),
            'note' => $this->nullable($note, 255),
            'created_by' => $userId,
        ]);
        // يجب قراءة معرّف الإدراج فوراً قبل أي استعلام آخر (سلوك PDO::lastInsertId).
        $versionId = (int) $this->database->pdo()->lastInsertId();
        // الاحتفاظ بآخر 30 نسخة فقط لكل صفحة.
        $this->database->pdo()->prepare(
            "DELETE FROM cms_page_versions WHERE page_id = :page_id AND id NOT IN (SELECT id FROM (SELECT id FROM cms_page_versions WHERE page_id = :page_id2 ORDER BY id DESC LIMIT 30) AS keep)"
        )->execute(['page_id' => $pageId, 'page_id2' => $pageId]);
        return $versionId;
    }

    /** @return array<int, array<string, mixed>> */
    public function getVersions(int $pageId): array
    {
        $stmt = $this->database->pdo()->prepare(
            "SELECT id, page_id, status, note, created_by, created_at, CHAR_LENGTH(snapshot_json) AS size FROM cms_page_versions WHERE page_id = :page_id ORDER BY id DESC"
        );
        $stmt->execute(['page_id' => $pageId]);
        return $stmt->fetchAll(PDO::FETCH_ASSOC);
    }

    /** @param array<string, mixed> $actor @return array<string, mixed> */
    public function restoreVersion(array $actor, int $versionId): array
    {
        $this->assertCanManage($actor);
        $stmt = $this->database->pdo()->prepare("SELECT * FROM cms_page_versions WHERE id = :id");
        $stmt->execute(['id' => $versionId]);
        $version = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$version) {
            Response::error('النسخة المطلوبة غير موجودة.', 'NOT_FOUND', 404);
        }
        $snapshot = json_decode((string) $version['snapshot_json'], true);
        if (!is_array($snapshot) || !isset($snapshot['page'])) {
            Response::error('بيانات النسخة غير صالحة.', 'VALIDATION_ERROR', 422);
        }
        $pageId = (int) $version['page_id'];
        // حفظ نسخة من الحالة الحالية قبل الاستعادة.
        $this->createVersion($pageId, 'draft', 'نسخة تلقائية قبل الاستعادة', (int) ($actor['id'] ?? 0) ?: null);

        $pdo = $this->database->pdo();
        $pdo->beginTransaction();
        try {
            $page = $snapshot['page'];
            $update = $pdo->prepare(
                "UPDATE cms_pages SET title_ar = :title_ar, status = :status, show_in_header = :show_in_header,
                    show_in_footer = :show_in_footer, allow_search = :allow_search, seo_title = :seo_title,
                    seo_description = :seo_description, seo_keywords = :seo_keywords, og_image = :og_image,
                    sort_order = :sort_order, updated_by = :updated_by WHERE id = :id"
            );
            $update->execute([
                'id' => $pageId,
                'title_ar' => (string) ($page['title_ar'] ?? ''),
                'status' => $this->sanitizeStatus($page['status'] ?? 'draft'),
                'show_in_header' => $this->bool($page['show_in_header'] ?? 0),
                'show_in_footer' => $this->bool($page['show_in_footer'] ?? 0),
                'allow_search' => $this->bool($page['allow_search'] ?? 1),
                'seo_title' => $this->nullable($page['seo_title'] ?? null, 255),
                'seo_description' => $this->nullable($page['seo_description'] ?? null, 5000),
                'seo_keywords' => $this->nullable($page['seo_keywords'] ?? null, 255),
                'og_image' => $this->nullable($page['og_image'] ?? null, 255),
                'sort_order' => (int) ($page['sort_order'] ?? 0),
                'updated_by' => (int) ($actor['id'] ?? 0) ?: null,
            ]);
            $pdo->prepare("DELETE FROM cms_sections WHERE page_id = :page_id")->execute(['page_id' => $pageId]);
            $insert = $pdo->prepare(
                "INSERT INTO cms_sections (page_id, type, title_ar, content_json, sort_order, is_active, updated_by)
                 VALUES (:page_id, :type, :title_ar, :content_json, :sort_order, :is_active, :updated_by)"
            );
            $sections = is_array($snapshot['sections'] ?? null) ? $snapshot['sections'] : [];
            $i = 0;
            foreach ($sections as $section) {
                if (!is_array($section)) {
                    continue;
                }
                $insert->execute([
                    'page_id' => $pageId,
                    'type' => (string) ($section['type'] ?? 'text'),
                    'title_ar' => $this->nullable($section['title_ar'] ?? null, 255),
                    'content_json' => json_encode($section['content'] ?? [], JSON_UNESCAPED_UNICODE),
                    'sort_order' => $i++,
                    'is_active' => $this->bool($section['is_active'] ?? 1),
                    'updated_by' => (int) ($actor['id'] ?? 0) ?: null,
                ]);
            }
            $pdo->commit();
        } catch (\Throwable $e) {
            $pdo->rollBack();
            throw $e;
        }
        $this->audit($actor, 'cms_page_version_restored', $pageId, null, ['version_id' => $versionId]);
        return $this->getPage($pageId) ?? [];
    }

    // ---------- إعادة التوجيه (Redirects) ----------

    public function registerRedirect(string $oldSlug, string $newSlug): void
    {
        try {
            $stmt = $this->database->pdo()->prepare(
                "INSERT INTO cms_redirects (old_slug, new_slug, status_code) VALUES (:old, :new, 301)
                 ON DUPLICATE KEY UPDATE new_slug = VALUES(new_slug)"
            );
            $stmt->execute(['old' => $oldSlug, 'new' => $newSlug]);
            // تسطيح السلاسل: أي رابط كان يشير للرابط القديم يُوجَّه للجديد.
            $this->database->pdo()->prepare("UPDATE cms_redirects SET new_slug = :new WHERE new_slug = :old")
                ->execute(['new' => $newSlug, 'old' => $oldSlug]);
        } catch (\Throwable) {
        }
    }

    public function resolveRedirect(string $slug): ?string
    {
        try {
            $stmt = $this->database->pdo()->prepare("SELECT new_slug FROM cms_redirects WHERE old_slug = :slug LIMIT 1");
            $stmt->execute(['slug' => $slug]);
            $row = $stmt->fetch(PDO::FETCH_ASSOC);
            if ($row && !empty($row['new_slug'])) {
                $this->database->pdo()->prepare("UPDATE cms_redirects SET hits = hits + 1 WHERE old_slug = :slug")->execute(['slug' => $slug]);
                return (string) $row['new_slug'];
            }
        } catch (\Throwable) {
        }
        return null;
    }

    /** @return array<int, array<string, mixed>> */
    public function getRedirects(): array
    {
        try {
            return $this->database->pdo()->query("SELECT * FROM cms_redirects ORDER BY id DESC")->fetchAll(PDO::FETCH_ASSOC);
        } catch (\Throwable) {
            return [];
        }
    }

    /** @param array<string, mixed> $actor */
    public function deleteRedirect(array $actor, int $id): bool
    {
        $this->assertCanManage($actor);
        return $this->database->pdo()->prepare("DELETE FROM cms_redirects WHERE id = :id")->execute(['id' => $id]);
    }

    /** @return array<string, int> */
    public function stats(): array
    {
        $pdo = $this->database->pdo();
        return [
            'total' => (int) $pdo->query("SELECT COUNT(*) FROM cms_pages")->fetchColumn(),
            'published' => (int) $pdo->query("SELECT COUNT(*) FROM cms_pages WHERE status = 'published'")->fetchColumn(),
            'draft' => (int) $pdo->query("SELECT COUNT(*) FROM cms_pages WHERE status = 'draft'")->fetchColumn(),
            'disabled' => (int) $pdo->query("SELECT COUNT(*) FROM cms_pages WHERE status = 'disabled'")->fetchColumn(),
        ];
    }

    // ---------- أدوات داخلية ----------

    private function enforceSingleHome(int $pageId, int $isHome): void
    {
        if ($isHome !== 1) {
            return;
        }
        try {
            $this->database->pdo()->prepare("UPDATE cms_pages SET is_home = 0 WHERE id <> :id")->execute(['id' => $pageId]);
        } catch (\Throwable) {
        }
    }

    private function sanitizeStatus(mixed $status): string
    {
        $status = (string) $status;
        if (!in_array($status, self::STATUSES, true)) {
            Response::error('حالة الصفحة غير صالحة.', 'VALIDATION_ERROR', 422);
        }
        return $status;
    }

    /** @return array<string, mixed> */
    private function sanitizeSectionContent(string $type, mixed $content): array
    {
        if (!is_array($content)) {
            return [];
        }
        if ($type === 'html' && isset($content['html'])) {
            try {
                $content['html'] = Security::sanitizeHtml((string) $content['html']);
            } catch (\InvalidArgumentException $e) {
                Response::error($e->getMessage(), 'VALIDATION_ERROR', 422);
            }
        }
        return $content;
    }

    private function bool(mixed $value): int
    {
        return filter_var($value, FILTER_VALIDATE_BOOLEAN) ? 1 : 0;
    }

    private function nullable(mixed $value, int $maxLength): ?string
    {
        $value = trim((string) $value);
        if ($value === '') {
            return null;
        }
        return mb_substr($value, 0, $maxLength);
    }

    /** @param array<string, mixed> $actor @param array<string, mixed>|null $old @param array<string, mixed>|null $new */
    private function audit(array $actor, string $action, ?int $entityId, ?array $old, ?array $new): void
    {
        try {
            (new AuditLogger($this->database))->log((int) ($actor['id'] ?? 0) ?: null, null, $action, 'cms_page', $entityId, $old, $new);
        } catch (\Throwable) {
        }
    }
}
