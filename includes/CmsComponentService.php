<?php
declare(strict_types=1);

namespace App\Includes;

use App\Classes\Database;
use PDO;

final class CmsComponentService
{
    public function __construct(private Database $database) {}

    private function assertView(array $actor): void
    {
        if (in_array('super_admin', $actor['roles'] ?? [], true) || array_intersect(['cms.view', 'cms.components.manage', 'manage_settings'], $actor['permissions'] ?? [])) return;
        Response::error('لا تملك صلاحية عرض مكونات CMS.', 'FORBIDDEN', 403);
    }

    private function assertManage(array $actor): void
    {
        if (in_array('super_admin', $actor['roles'] ?? [], true) || array_intersect(['cms.components.manage', 'cms.pages.manage', 'manage_settings'], $actor['permissions'] ?? [])) return;
        Response::error('لا تملك صلاحية إدارة مكونات CMS.', 'FORBIDDEN', 403);
    }

    public function list(array $actor): array
    {
        $this->assertView($actor);
        $rows = $this->database->pdo()->query('SELECT id,name_ar,component_type,content_json,is_active,created_by,updated_by,created_at,updated_at FROM cms_components WHERE is_active=1 ORDER BY updated_at DESC,id DESC')->fetchAll(PDO::FETCH_ASSOC);
        return array_map(fn(array $row): array => $this->decode($row), $rows);
    }

    public function create(array $actor, array $input): array
    {
        $this->assertManage($actor);
        $name = Security::cleanText($input['name_ar'] ?? '', 180);
        $type = preg_replace('/[^a-z0-9_-]/i', '', (string) ($input['component_type'] ?? ''));
        $content = is_array($input['content'] ?? null) ? $input['content'] : [];
        if ($name === '' || $type === '') Response::error('اسم المكوّن ونوعه مطلوبان.', 'VALIDATION_ERROR', 422);
        $stmt = $this->database->pdo()->prepare('INSERT INTO cms_components (name_ar,component_type,content_json,created_by,updated_by) VALUES (:name,:type,:content,:user,:user)');
        $user = (int) ($actor['id'] ?? 0) ?: null;
        $stmt->execute(['name' => $name, 'type' => $type, 'content' => json_encode($content, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_THROW_ON_ERROR), 'user' => $user]);
        return $this->get((int) $this->database->pdo()->lastInsertId());
    }

    public function get(int $id): array
    {
        $stmt = $this->database->pdo()->prepare('SELECT * FROM cms_components WHERE id=:id AND is_active=1');
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$row) Response::error('المكوّن غير موجود.', 'NOT_FOUND', 404);
        return $this->decode($row);
    }

    public function archive(array $actor, int $id): bool
    {
        $this->assertManage($actor);
        $stmt = $this->database->pdo()->prepare('UPDATE cms_components SET is_active=0,updated_by=:user WHERE id=:id AND is_active=1');
        $stmt->execute(['user' => (int) ($actor['id'] ?? 0) ?: null, 'id' => $id]);
        return $stmt->rowCount() > 0;
    }

    private function decode(array $row): array
    {
        $row['id'] = (int) $row['id'];
        $row['content'] = json_decode((string) $row['content_json'], true) ?: [];
        unset($row['content_json']);
        return $row;
    }
}
