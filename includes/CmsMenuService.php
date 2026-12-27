<?php

declare(strict_types=1);

namespace App\Includes;

use App\Classes\Database;
use PDO;

final class CmsMenuService
{
    private const LOCATIONS = ['header', 'footer', 'services', 'contact', 'social', 'quick'];

    public function __construct(private Database $database)
    {
    }

    private function assertCanManage(array $actor): void
    {
        $permissions = $actor['permissions'] ?? [];
        if (!in_array('super_admin', $actor['roles'] ?? [], true)
            && !in_array('manage_settings', $permissions, true)
            && !in_array('cms.menus.manage', $permissions, true)) {
            Response::error('لا تملك صلاحية إدارة القوائم.', 'FORBIDDEN', 403);
        }
    }

    /** @return array<int, array<string, mixed>> */
    public function listAll(): array
    {
        return $this->database->pdo()->query("SELECT * FROM cms_menus ORDER BY location ASC, sort_order ASC, id ASC")->fetchAll(PDO::FETCH_ASSOC);
    }

    /** @return array<int, array<string, mixed>> */
    public function listByLocation(string $location): array
    {
        $stmt = $this->database->pdo()->prepare("SELECT * FROM cms_menus WHERE location = :location ORDER BY sort_order ASC, id ASC");
        $stmt->execute(['location' => $location]);
        return $stmt->fetchAll(PDO::FETCH_ASSOC);
    }

    /**
     * قوائم الموقع العام مجمّعة حسب الموقع مع تحويل الروابط إلى مسارات عامة.
     * @return array<string, array<int, array<string, mixed>>>
     */
    public function publicMenus(): array
    {
        $result = array_fill_keys(self::LOCATIONS, []);
        try {
            $rows = $this->database->pdo()->query(
                "SELECT m.*, p.slug AS page_slug FROM cms_menus m LEFT JOIN cms_pages p ON p.id = m.page_id AND p.status = 'published'
                 WHERE m.is_active = 1 ORDER BY m.location ASC, m.sort_order ASC, m.id ASC"
            )->fetchAll(PDO::FETCH_ASSOC);
        } catch (\Throwable) {
            return $result;
        }
        foreach ($rows as $row) {
            $location = (string) $row['location'];
            if (!isset($result[$location])) {
                continue;
            }
            $url = '';
            if (!empty($row['page_slug'])) {
                $url = CmsService::publicUrlForSlug((string) $row['page_slug']);
            } elseif (!empty($row['url'])) {
                $url = (string) $row['url'];
            }
            if ($url === '') {
                continue;
            }
            $result[$location][] = [
                'id' => (int) $row['id'],
                'title_ar' => (string) $row['title_ar'],
                'url' => $url,
                'icon' => $row['icon'],
                'target' => (string) ($row['target'] ?? '_self'),
            ];
        }
        return $result;
    }

    /** @param array<string, mixed> $actor @param array<string, mixed> $data @return array<string, mixed> */
    public function create(array $actor, array $data): array
    {
        $this->assertCanManage($actor);
        $payload = $this->normalize($data);
        $stmt = $this->database->pdo()->prepare(
            "INSERT INTO cms_menus (parent_id, title_ar, url, page_id, icon, location, target, sort_order, is_active)
             VALUES (:parent_id, :title_ar, :url, :page_id, :icon, :location, :target, :sort_order, :is_active)"
        );
        $stmt->execute($payload);
        $id = (int) $this->database->pdo()->lastInsertId();
        $this->audit($actor, 'cms_menu_created', $id, null, ['title_ar' => $payload['title_ar'], 'location' => $payload['location']]);
        return $this->get($id) ?? [];
    }

    /** @param array<string, mixed> $actor @param array<string, mixed> $data @return array<string, mixed> */
    public function update(array $actor, int $id, array $data): array
    {
        $this->assertCanManage($actor);
        $payload = $this->normalize($data);
        $payload['id'] = $id;
        $stmt = $this->database->pdo()->prepare(
            "UPDATE cms_menus SET parent_id = :parent_id, title_ar = :title_ar, url = :url, page_id = :page_id,
                icon = :icon, location = :location, target = :target, sort_order = :sort_order, is_active = :is_active
             WHERE id = :id"
        );
        $stmt->execute($payload);
        $this->audit($actor, 'cms_menu_updated', $id, null, ['title_ar' => $payload['title_ar'], 'location' => $payload['location']]);
        $menu = $this->get($id);
        if (!$menu) {
            Response::error('عنصر القائمة غير موجود.', 'NOT_FOUND', 404);
        }
        return $menu;
    }

    /** @param array<string, mixed> $actor @param array<int, mixed> $order */
    public function reorder(array $actor, array $order): void
    {
        $this->assertCanManage($actor);
        $stmt = $this->database->pdo()->prepare("UPDATE cms_menus SET sort_order = :sort_order WHERE id = :id");
        foreach (array_values($order) as $index => $menuId) {
            $stmt->execute(['sort_order' => $index, 'id' => (int) $menuId]);
        }
        $this->audit($actor, 'cms_menus_reordered', null, null, ['order' => array_values($order)]);
    }

    /** @param array<string, mixed> $actor */
    public function delete(array $actor, int $id): bool
    {
        $this->assertCanManage($actor);
        $ok = $this->database->pdo()->prepare("DELETE FROM cms_menus WHERE id = :id")->execute(['id' => $id]);
        $this->audit($actor, 'cms_menu_deleted', $id, null, null);
        return $ok;
    }

    /** @return array<string, mixed>|null */
    public function get(int $id): ?array
    {
        $stmt = $this->database->pdo()->prepare("SELECT * FROM cms_menus WHERE id = :id");
        $stmt->execute(['id' => $id]);
        return $stmt->fetch(PDO::FETCH_ASSOC) ?: null;
    }

    /** @param array<string, mixed> $data @return array<string, mixed> */
    private function normalize(array $data): array
    {
        $location = (string) ($data['location'] ?? 'header');
        if (!in_array($location, self::LOCATIONS, true)) {
            Response::error('موقع القائمة غير صالح.', 'VALIDATION_ERROR', 422);
        }
        $target = (string) ($data['target'] ?? '_self');
        if (!in_array($target, ['_self', '_blank'], true)) {
            $target = '_self';
        }
        $title = Security::cleanText($data['title_ar'] ?? '', 100);
        $pageId = !empty($data['page_id']) ? (int) $data['page_id'] : null;
        $url = trim((string) ($data['url'] ?? ''));
        if ($url === '' && $pageId === null) {
            Response::error('يجب تحديد رابط أو صفحة مرتبطة بعنصر القائمة.', 'VALIDATION_ERROR', 422);
        }
        return [
            'parent_id' => !empty($data['parent_id']) ? (int) $data['parent_id'] : null,
            'title_ar' => $title,
            'url' => $url !== '' ? mb_substr($url, 0, 255) : null,
            'page_id' => $pageId,
            'icon' => trim((string) ($data['icon'] ?? '')) !== '' ? mb_substr((string) $data['icon'], 0, 50) : null,
            'location' => $location,
            'target' => $target,
            'sort_order' => (int) ($data['sort_order'] ?? 0),
            'is_active' => filter_var($data['is_active'] ?? true, FILTER_VALIDATE_BOOLEAN) ? 1 : 0,
        ];
    }

    /** @param array<string, mixed> $actor @param array<string, mixed>|null $old @param array<string, mixed>|null $new */
    private function audit(array $actor, string $action, ?int $entityId, ?array $old, ?array $new): void
    {
        try {
            (new AuditLogger($this->database))->log((int) ($actor['id'] ?? 0) ?: null, null, $action, 'cms_menu', $entityId, $old, $new);
        } catch (\Throwable) {
        }
    }
}
