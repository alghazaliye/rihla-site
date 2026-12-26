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

    /** @param array<string, mixed> $filters @return array<int, array<string, mixed>> */
    public function list(array $filters = []): array
    {
        $sql = "SELECT * FROM cms_media WHERE 1 = 1";
        $params = [];
        if (!empty($filters['folder_id'])) {
            $sql .= " AND folder_id = :folder_id";
            $params['folder_id'] = (int) $filters['folder_id'];
        }
        if (!empty($filters['media_type']) && in_array($filters['media_type'], ['image', 'document', 'video', 'other'], true)) {
            $sql .= " AND media_type = :media_type";
            $params['media_type'] = $filters['media_type'];
        }
        if (isset($filters['search']) && trim((string) $filters['search']) !== '') {
            $sql .= " AND (title_ar LIKE :search OR original_name LIKE :search OR alt_text_ar LIKE :search)";
            $params['search'] = '%' . trim((string) $filters['search']) . '%';
        }
        $sql .= " ORDER BY id DESC LIMIT 200";
        $stmt = $this->database->pdo()->prepare($sql);
        $stmt->execute($params);
        return $stmt->fetchAll(PDO::FETCH_ASSOC);
    }

    /** @return array<string, mixed>|null */
    public function get(int $id): ?array
    {
        $stmt = $this->database->pdo()->prepare("SELECT * FROM cms_media WHERE id = :id");
        $stmt->execute(['id' => $id]);
        return $stmt->fetch(PDO::FETCH_ASSOC) ?: null;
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
        $absolute = dirname(__DIR__) . '/' . ltrim((string) $media['path'], '/');
        if (is_file($absolute) && str_starts_with(realpath($absolute) ?: '', realpath(dirname(__DIR__) . '/uploads') ?: '')) {
            @unlink($absolute);
        }
        $ok = $this->database->pdo()->prepare("DELETE FROM cms_media WHERE id = :id")->execute(['id' => $id]);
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
