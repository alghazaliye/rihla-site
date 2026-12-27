<?php

declare(strict_types=1);

namespace App\Includes;

use App\Classes\Database;
use PDO;

final class CmsMediaService
{
    /** الحد الأقصى لحجم الملف حسب النوع (بايت). */
    private const MAX_IMAGE = 5 * 1024 * 1024;
    private const MAX_DOCUMENT = 15 * 1024 * 1024;
    private const MAX_VIDEO = 50 * 1024 * 1024;

    public function __construct(private Database $database) {}

    private function assertCanManage(array $actor): void
    {
        $permissions = $actor['permissions'] ?? [];
        if (!in_array('super_admin', $actor['roles'] ?? [], true)
            && !in_array('manage_settings', $permissions, true)
            && !in_array('cms.media.manage', $permissions, true)) {
            Response::error('لا تملك صلاحية إدارة مكتبة الوسائط.', 'FORBIDDEN', 403);
        }
    }

    // ---------- المجلدات ----------

    /** @return array<int, array<string, mixed>> */
    public function folders(): array
    {
        return $this->database->pdo()->query("SELECT f.*, (SELECT COUNT(*) FROM cms_media m WHERE m.folder_id = f.id) AS files_count FROM cms_media_folders f ORDER BY f.sort_order ASC, f.id ASC")->fetchAll(PDO::FETCH_ASSOC);
    }

    /** @param array<string, mixed> $actor @param array<string, mixed> $data @return array<string, mixed> */
    public function createFolder(array $actor, array $data): array
    {
        $this->assertCanManage($actor);
        $name = Security::cleanText($data['name_ar'] ?? '', 180);
        $stmt = $this->database->pdo()->prepare("INSERT INTO cms_media_folders (name_ar, parent_id, sort_order) VALUES (:name_ar, :parent_id, :sort_order)");
        $stmt->execute([
            'name_ar' => $name,
            'parent_id' => !empty($data['parent_id']) ? (int) $data['parent_id'] : null,
            'sort_order' => (int) ($data['sort_order'] ?? 0),
        ]);
        $id = (int) $this->database->pdo()->lastInsertId();
        $this->audit($actor, 'cms_media_folder_created', $id, null, ['name_ar' => $name]);
        return ['id' => $id, 'name_ar' => $name];
    }

    /** @param array<string, mixed> $actor @param array<string, mixed> $data @return array<string, mixed> */
    public function updateFolder(array $actor, int $id, array $data): array
    {
        $this->assertCanManage($actor);
        $name = Security::cleanText($data['name_ar'] ?? '', 180);
        $stmt = $this->database->pdo()->prepare("UPDATE cms_media_folders SET name_ar = :name_ar, parent_id = :parent_id, sort_order = :sort_order WHERE id = :id");
        $stmt->execute([
            'name_ar' => $name,
            'parent_id' => !empty($data['parent_id']) ? (int) $data['parent_id'] : null,
            'sort_order' => (int) ($data['sort_order'] ?? 0),
            'id' => $id,
        ]);
        $this->audit($actor, 'cms_media_folder_updated', $id, null, ['name_ar' => $name]);
        return ['id' => $id, 'name_ar' => $name];
    }

    /** @param array<string, mixed> $actor */
    public function deleteFolder(array $actor, int $id): bool
    {
        $this->assertCanManage($actor);
        $this->database->pdo()->prepare("UPDATE cms_media SET folder_id = NULL WHERE folder_id = :id")->execute(['id' => $id]);
        $ok = $this->database->pdo()->prepare("DELETE FROM cms_media_folders WHERE id = :id")->execute(['id' => $id]);
        $this->audit($actor, 'cms_media_folder_deleted', $id, null, null);
        return $ok;
    }

    // ---------- الملفات ----------

    /** @param array<string, mixed> $filters @return array<string, mixed> */
    public function list(array $filters = []): array
    {
        return $this->listPage($filters)['items'];
    }

    /** @param array<string, mixed> $filters @return array{items:array<int,array<string,mixed>>,pagination:array{page:int,page_size:int,total:int,pages:int}} */
    public function listPage(array $filters = []): array
    {
        $where = ['1 = 1'];
        $params = [];
        if (!empty($filters['folder_id'])) {
            $where[] = 'folder_id = :folder_id';
            $params['folder_id'] = (int) $filters['folder_id'];
        }
        if (!empty($filters['media_type']) && in_array($filters['media_type'], ['image', 'document', 'video', 'other'], true)) {
            $where[] = 'media_type = :media_type';
            $params['media_type'] = $filters['media_type'];
        }
        if (isset($filters['search']) && trim((string) $filters['search']) !== '') {
            $where[] = '(title_ar LIKE :search_title OR original_name LIKE :search_name OR alt_text_ar LIKE :search_alt)';
            $search = '%' . mb_substr(trim((string) $filters['search']), 0, 100) . '%';
            $params['search_title'] = $search;
            $params['search_name'] = $search;
            $params['search_alt'] = $search;
        }
        $predicate = implode(' AND ', $where);
        $count = $this->database->pdo()->prepare('SELECT COUNT(*) FROM cms_media WHERE ' . $predicate);
        $count->execute($params);
        $total = (int) $count->fetchColumn();
        $page = max(1, (int) ($filters['page'] ?? 1));
        $pageSize = max(1, min(100, (int) ($filters['page_size'] ?? 50)));
        $offset = ($page - 1) * $pageSize;
        $stmt = $this->database->pdo()->prepare('SELECT * FROM cms_media WHERE ' . $predicate . ' ORDER BY id DESC LIMIT :limit OFFSET :offset');
        $stmt->execute([...$params, 'limit' => $pageSize, 'offset' => $offset]);
        return [
            'items' => $stmt->fetchAll(PDO::FETCH_ASSOC),
            'pagination' => ['page' => $page, 'page_size' => $pageSize, 'total' => $total, 'pages' => max(1, (int) ceil($total / $pageSize))],
        ];
    }

    /** @return array<string, mixed>|null */
    public function get(int $id): ?array
    {
        $stmt = $this->database->pdo()->prepare("SELECT * FROM cms_media WHERE id = :id");
        $stmt->execute(['id' => $id]);
        return $stmt->fetch(PDO::FETCH_ASSOC) ?: null;
    }

    /** @return list<array{source:string,id:int,label:string}> */
    private function findUsages(string $path): array
    {
        $checks = [
            ['cms_pages', "SELECT id, COALESCE(title_ar, slug) AS label FROM cms_pages WHERE LOCATE(:needle, COALESCE(og_image, '')) > 0 LIMIT 50", 'صفحة CMS'],
            ['cms_sections', "SELECT id, COALESCE(title_ar, type) AS label FROM cms_sections WHERE LOCATE(:needle, CAST(content_json AS CHAR)) > 0 OR LOCATE(:escaped, CAST(content_json AS CHAR)) > 0 LIMIT 50", 'قسم صفحة'],
            ['cms_components', "SELECT id, name_ar AS label FROM cms_components WHERE LOCATE(:needle, CAST(content_json AS CHAR)) > 0 OR LOCATE(:escaped, CAST(content_json AS CHAR)) > 0 LIMIT 50", 'مكوّن مشترك'],
            ['cms_content_items', "SELECT id, title AS label FROM cms_content_items WHERE LOCATE(:needle, CAST(content_json AS CHAR)) > 0 OR LOCATE(:escaped, CAST(content_json AS CHAR)) > 0 OR LOCATE(:needle_alt, COALESCE(og_image, '')) > 0 LIMIT 50", 'محتوى ديناميكي'],
            ['cms_menus', "SELECT id, title_ar AS label FROM cms_menus WHERE LOCATE(:needle, COALESCE(url, '')) > 0 LIMIT 50", 'رابط قائمة'],
            ['cms_page_versions', "SELECT id, CONCAT('صفحة رقم ', page_id) AS label FROM cms_page_versions WHERE LOCATE(:needle, snapshot_json) > 0 OR LOCATE(:escaped, snapshot_json) > 0 LIMIT 50", 'إصدار صفحة'],
            ['cms_content_versions', "SELECT id, CONCAT('محتوى رقم ', content_id) AS label FROM cms_content_versions WHERE LOCATE(:needle, snapshot_json) > 0 OR LOCATE(:escaped, snapshot_json) > 0 LIMIT 50", 'إصدار محتوى'],
            ['site_settings', "SELECT id, 'إعداد هوية الموقع' AS label FROM site_settings WHERE LOCATE(:needle, COALESCE(logo_path, '')) > 0 OR LOCATE(:needle_alt, COALESCE(icon_path, '')) > 0 LIMIT 10", 'إعداد الموقع'],
        ];
        $usages = [];
        foreach ($checks as [$table, $sql, $source]) {
            if (!$this->database->hasTable($table)) continue;
            $statement = $this->database->pdo()->prepare($sql);
            $parameters = ['needle' => $path];
            if (str_contains($sql, ':needle_alt')) $parameters['needle_alt'] = $path;
            if (str_contains($sql, ':escaped')) $parameters['escaped'] = str_replace('/', '\\/', $path);
            $statement->execute($parameters);
            foreach ($statement->fetchAll(PDO::FETCH_ASSOC) as $row) {
                $usages[] = ['source' => $source, 'id' => (int) $row['id'], 'label' => (string) ($row['label'] ?? '')];
            }
        }
        return $usages;
    }

    /** @return array{media:array<string,mixed>,usages:list<array{source:string,id:int,label:string}>} */
    public function usages(int $id): array
    {
        $media = $this->get($id);
        if (!$media) Response::error('الملف غير موجود.', 'NOT_FOUND', 404);
        return ['media' => $media, 'usages' => $this->findUsages((string) $media['path'])];
    }

    /**
     * رفع ملف جديد بأمان: تدقيق MIME والحجم والامتداد، وتخزينه خارج نطاق تنفيذ PHP.
     * @param array<string, mixed> $actor @param array<string, mixed> $file @param array<string, mixed> $meta
     * @return array<string, mixed>
     */
    public function upload(array $actor, array $file, array $meta = []): array
    {
        $this->assertCanManage($actor);

        if (($file['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_OK || !is_uploaded_file((string) ($file['tmp_name'] ?? ''))) {
            Response::error('تعذر قراءة الملف المرفوع.', 'UPLOAD_ERROR', 422);
        }
        $size = (int) ($file['size'] ?? 0);
        $tmp = (string) $file['tmp_name'];

        $finfo = new \finfo(FILEINFO_MIME_TYPE);
        $mime = (string) $finfo->file($tmp);

        $map = [
            'image/jpeg' => ['ext' => 'jpg', 'type' => 'image', 'max' => self::MAX_IMAGE],
            'image/png' => ['ext' => 'png', 'type' => 'image', 'max' => self::MAX_IMAGE],
            'image/webp' => ['ext' => 'webp', 'type' => 'image', 'max' => self::MAX_IMAGE],
            'image/gif' => ['ext' => 'gif', 'type' => 'image', 'max' => self::MAX_IMAGE],
            'application/pdf' => ['ext' => 'pdf', 'type' => 'document', 'max' => self::MAX_DOCUMENT],
            'video/mp4' => ['ext' => 'mp4', 'type' => 'video', 'max' => self::MAX_VIDEO],
            'video/webm' => ['ext' => 'webm', 'type' => 'video', 'max' => self::MAX_VIDEO],
        ];
        if (!isset($map[$mime])) {
            Response::error('نوع الملف غير مدعوم. المسموح: صور، PDF، فيديو MP4/WEBM.', 'UPLOAD_TYPE', 422);
        }
        $rule = $map[$mime];
        if ($size < 1 || $size > $rule['max']) {
            Response::error('حجم الملف يتجاوز الحد المسموح لهذا النوع.', 'UPLOAD_SIZE', 422);
        }

        $width = null;
        $height = null;
        if ($rule['type'] === 'image') {
            $dimensions = @getimagesize($tmp);
            if ($dimensions === false || (int) $dimensions[0] > 8000 || (int) $dimensions[1] > 8000) {
                Response::error('أبعاد الصورة غير مقبولة (الحد 8000 بكسل).', 'UPLOAD_TYPE', 422);
            }
            $width = (int) $dimensions[0];
            $height = (int) $dimensions[1];
        }

        $subDir = 'uploads/cms/' . date('Y/m');
        $directory = dirname(__DIR__) . '/' . $subDir;
        if (!is_dir($directory) && !mkdir($directory, 0755, true) && !is_dir($directory)) {
            Response::error('تعذر تجهيز مجلد الوسائط.', 'UPLOAD_STORAGE', 500);
        }
        $this->ensureHtaccess(dirname(__DIR__) . '/uploads');

        $filename = bin2hex(random_bytes(16)) . '.' . $rule['ext'];
        $relative = $subDir . '/' . $filename;
        $target = dirname(__DIR__) . '/' . $relative;
        if (!move_uploaded_file($tmp, $target)) {
            Response::error('تعذر حفظ الملف على الخادم.', 'UPLOAD_STORAGE', 500);
        }
        @chmod($target, 0644);

        $originalName = (string) ($file['name'] ?? $filename);
        $originalName = mb_substr(preg_replace('/[^\p{L}\p{N}\-_. ]/u', '', $originalName) ?? $filename, 0, 255);
        $title = trim((string) ($meta['title_ar'] ?? '')) !== '' ? mb_substr((string) $meta['title_ar'], 0, 255) : $originalName;
        $alt = trim((string) ($meta['alt_text_ar'] ?? '')) ? mb_substr((string) $meta['alt_text_ar'], 0, 255) : null;
        $folderId = !empty($meta['folder_id']) ? (int) $meta['folder_id'] : null;

        $stmt = $this->database->pdo()->prepare(
            "INSERT INTO cms_media (filename, original_name, mime_type, file_size, alt_text_ar, title_ar, path, folder_id, media_type, width, height, checksum)
             VALUES (:filename, :original_name, :mime_type, :file_size, :alt_text_ar, :title_ar, :path, :folder_id, :media_type, :width, :height, :checksum)"
        );
        $stmt->execute([
            'filename' => $filename,
            'original_name' => $originalName,
            'mime_type' => $mime,
            'file_size' => $size,
            'alt_text_ar' => $alt,
            'title_ar' => $title,
            'path' => $relative,
            'folder_id' => $folderId,
            'media_type' => $rule['type'],
            'width' => $width,
            'height' => $height,
            'checksum' => hash_file('sha256', $target) ?: null,
        ]);
        $id = (int) $this->database->pdo()->lastInsertId();
        $this->audit($actor, 'cms_media_uploaded', $id, null, ['path' => $relative, 'type' => $rule['type']]);
        return $this->get($id) ?? [];
    }

    /** @param array<string, mixed> $actor @param array<string, mixed> $data @return array<string, mixed> */
    public function update(array $actor, int $id, array $data): array
    {
        $this->assertCanManage($actor);
        $media = $this->get($id);
        if (!$media) {
            Response::error('الملف غير موجود.', 'NOT_FOUND', 404);
        }
        $stmt = $this->database->pdo()->prepare("UPDATE cms_media SET title_ar = :title_ar, alt_text_ar = :alt_text_ar, folder_id = :folder_id WHERE id = :id");
        $stmt->execute([
            'title_ar' => trim((string) ($data['title_ar'] ?? '')) !== '' ? mb_substr((string) $data['title_ar'], 0, 255) : null,
            'alt_text_ar' => trim((string) ($data['alt_text_ar'] ?? '')) !== '' ? mb_substr((string) $data['alt_text_ar'], 0, 255) : null,
            'folder_id' => !empty($data['folder_id']) ? (int) $data['folder_id'] : null,
            'id' => $id,
        ]);
        $this->audit($actor, 'cms_media_updated', $id, null, null);
        return $this->get($id) ?? [];
    }

    /** @param array<string, mixed> $actor */
    public function delete(array $actor, int $id): bool
    {
        $this->assertCanManage($actor);
        $media = $this->get($id);
        if (!$media) {
            Response::error('الملف غير موجود.', 'NOT_FOUND', 404);
        }
        $usages = $this->findUsages((string) $media['path']);
        if ($usages !== []) {
            Response::error('لا يمكن حذف هذا الملف لأنه مستخدم في محتوى أو إعدادات CMS.', 'MEDIA_IN_USE', 409, ['usages' => $usages]);
        }
        $relative = str_replace('\\', '/', (string) $media['path']);
        if ($relative === '' || str_starts_with($relative, '/') || preg_match('#(^|/)\.\.?(/|$)#', $relative) === 1 || str_contains($relative, "\0")) {
            Response::error('مسار الملف المخزن غير آمن؛ لم يُحذف أي ملف.', 'MEDIA_PATH_INVALID', 409);
        }
        $uploadsRoot = realpath(dirname(__DIR__) . '/uploads');
        $candidate = dirname(__DIR__) . '/' . $relative;
        $realFile = realpath($candidate);
        if ($realFile !== false && ($uploadsRoot === false || !is_file($realFile) || !str_starts_with($realFile, $uploadsRoot . DIRECTORY_SEPARATOR))) {
            Response::error('مسار الملف خارج مجلد الرفع المسموح؛ لم يُحذف أي ملف.', 'MEDIA_PATH_INVALID', 409);
        }
        $deleted = $this->database->transaction(static function (PDO $pdo) use ($id): bool {
            $statement = $pdo->prepare('DELETE FROM cms_media WHERE id = :id');
            $statement->execute(['id' => $id]);
            return $statement->rowCount() === 1;
        });
        if (!$deleted) return false;
        if ($realFile !== false && is_file($realFile) && !@unlink($realFile)) {
            error_log('Rihla CMS media orphan after DB delete: ' . $realFile);
        }
        $ok = true;
        $this->audit($actor, 'cms_media_deleted', $id, ['path' => $media['path']], null);
        return $ok;
    }

    private function ensureHtaccess(string $uploadsRoot): void
    {
        $htaccess = $uploadsRoot . '/.htaccess';
        if (!file_exists($htaccess)) {
            @file_put_contents($htaccess, "Options -Indexes\n<FilesMatch \"\\.(php|phtml|phar|php[0-9]*)$\">\nRequire all denied\n</FilesMatch>\n");
        }
    }

    /** @param array<string, mixed> $actor @param array<string, mixed>|null $old @param array<string, mixed>|null $new */
    private function audit(array $actor, string $action, int $entityId, ?array $old, ?array $new): void
    {
        try {
            (new AuditLogger($this->database))->log((int) ($actor['id'] ?? 0) ?: null, null, $action, 'cms_media', $entityId, $old, $new);
        } catch (\Throwable) {
        }
    }
}
