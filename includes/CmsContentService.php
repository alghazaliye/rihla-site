<?php

declare(strict_types=1);

namespace App\Includes;

use App\Classes\Database;
use PDO;

/**
 * محتوى CMS الديناميكي: مقالات، وجهات، عروض، أسئلة شائعة، آراء، وإعلانات.
 *
 * يستخدم جدولاً موحداً مع نوع المحتوى بدلاً من إنشاء جداول متكررة لكل نوع.
 * الحقول الخاصة بكل نوع تحفظ في content_json، بينما العنوان وSEO وسير النشر
 * تبقى قابلة للفهرسة والاستعلام من الخادم.
 */
final class CmsContentService
{
    private const TYPES = ['article', 'destination', 'offer', 'faq', 'testimonial', 'ad'];
    private const STATUSES = ['draft', 'review', 'approved', 'published', 'archived'];
    /**
     * مخطط محتوى CMS يُدار من database/migrations فقط.
     * لا ينفذ هذا الخدمة أي CREATE/ALTER أثناء طلبات HTTP أو API.
     */
    public function __construct(private Database $database)
    {
    }

    public static function types(): array
    {
        return self::TYPES;
    }

    public static function typeLabel(string $type): string
    {
        return [
            'article' => 'مقال / خبر',
            'destination' => 'وجهة سياحية',
            'offer' => 'عرض وباقة',
            'faq' => 'سؤال شائع',
            'testimonial' => 'رأي عميل',
            'ad' => 'إعلان / بنر',
        ][$type] ?? $type;
    }

    private function assertView(array $actor): void
    {
        $permissions = $actor['permissions'] ?? [];
        if (!in_array('super_admin', $actor['roles'] ?? [], true)
            && !array_intersect(['cms.view', 'cms.content.manage', 'manage_settings'], $permissions)) {
            Response::error('لا تملك صلاحية عرض محتوى CMS.', 'FORBIDDEN', 403);
        }
    }

    private function assertPermission(array $actor, string $permission, array $legacy = []): void
    {
        $permissions = $actor['permissions'] ?? [];
        if (in_array('super_admin', $actor['roles'] ?? [], true)
            || in_array('manage_settings', $permissions, true)
            || in_array('cms.content.manage', $permissions, true)
            || in_array($permission, $permissions, true)
            || array_intersect($legacy, $permissions)) {
            return;
        }
        Response::error('لا تملك الصلاحية المطلوبة لإجراء هذه العملية.', 'FORBIDDEN', 403);
    }

    public function listAdmin(array $actor, ?string $type = null, ?string $status = null, ?string $language = null, string $search = ''): array
    {
        return $this->listAdminPage($actor, $type, $status, $language, $search)['items'];
    }

    public function listAdminPage(array $actor, ?string $type = null, ?string $status = null, ?string $language = null, string $search = '', int $page = 1, int $pageSize = 50, bool $includeDeleted = false): array
    {
        $this->assertView($actor);
        $where = [$includeDeleted ? 'deleted_at IS NOT NULL' : 'deleted_at IS NULL'];
        $params = [];
        if ($type !== null && $type !== '') {
            $this->validateType($type);
            $where[] = 'content_type = :type';
            $params['type'] = $type;
        }
        if ($status !== null && $status !== '') {
            $this->validateStatus($status);
            $where[] = 'status = :status';
            $params['status'] = $status;
        }
        if ($language !== null && $language !== '') {
            $where[] = 'language_code = :language';
            $params['language'] = mb_substr(trim($language), 0, 12);
        }
        if (trim($search) !== '') {
            $where[] = '(title LIKE :search_title OR slug LIKE :search_slug OR excerpt LIKE :search_excerpt)';
            $searchValue = '%' . mb_substr(trim($search), 0, 100) . '%';
            $params['search_title'] = $searchValue;
            $params['search_slug'] = $searchValue;
            $params['search_excerpt'] = $searchValue;
        }
        $page = max(1, $page);
        $pageSize = max(1, min(100, $pageSize));
        $count = $this->database->pdo()->prepare('SELECT COUNT(*) FROM cms_content_items WHERE ' . implode(' AND ', $where));
        $count->execute($params);
        $total = (int) $count->fetchColumn();
        $offset = ($page - 1) * $pageSize;
        $stmt = $this->database->pdo()->prepare('SELECT * FROM cms_content_items WHERE ' . implode(' AND ', $where) . ' ORDER BY sort_order ASC, updated_at DESC, id DESC LIMIT :limit OFFSET :offset');
        $stmt->execute([...$params, 'limit' => $pageSize, 'offset' => $offset]);
        return ['items' => array_map(fn(array $row): array => $this->decode($row), $stmt->fetchAll(PDO::FETCH_ASSOC)), 'pagination' => ['page' => $page, 'page_size' => $pageSize, 'total' => $total, 'pages' => max(1, (int) ceil($total / $pageSize))], 'trash' => $includeDeleted];
    }

    public function publicList(string $type, string $language = 'ar', int $limit = 30): array
    {
        $this->validateType($type);
        $limit = max(1, min(100, $limit));
        $stmt = $this->database->pdo()->prepare("SELECT * FROM cms_content_items
            WHERE content_type = :type AND language_code = :language AND status = 'published' AND deleted_at IS NULL
            AND (starts_at IS NULL OR starts_at <= NOW()) AND (ends_at IS NULL OR ends_at >= NOW())
            ORDER BY sort_order ASC, published_at DESC, id DESC LIMIT {$limit}");
        $stmt->execute(['type' => $type, 'language' => mb_substr($language, 0, 12)]);
        return array_map(fn(array $row): array => $this->decode($row), $stmt->fetchAll(PDO::FETCH_ASSOC));
    }

    public function publicBySlug(string $type, string $slug, string $language = 'ar'): ?array
    {
        $this->validateType($type);
        $stmt = $this->database->pdo()->prepare("SELECT * FROM cms_content_items WHERE content_type = :type AND slug = :slug AND language_code = :language AND status = 'published' AND deleted_at IS NULL AND (starts_at IS NULL OR starts_at <= NOW()) AND (ends_at IS NULL OR ends_at >= NOW()) LIMIT 1");
        $stmt->execute(['type' => $type, 'slug' => $this->slug($slug), 'language' => mb_substr($language, 0, 12)]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        return $row ? $this->decode($row) : null;
    }

    public function create(array $actor, array $input): array
    {
        $this->assertPermission($actor, 'cms.content.create');
        $data = $this->normalize($input);
        if ($data['status'] !== 'draft') {
            Response::error('يجب إنشاء المحتوى كمسودة ثم إرساله للمراجعة.', 'WORKFLOW_REQUIRED', 422);
        }
        $data['created_by'] = (int) ($actor['id'] ?? 0) ?: null;
        $data['updated_by'] = $data['created_by'];
        return $this->database->transaction(function (PDO $pdo) use ($actor, $data): array {
            $stmt = $pdo->prepare("INSERT INTO cms_content_items (content_type, language_code, slug, title, excerpt, content_json, status, seo_title, seo_description, seo_keywords, canonical_url, og_image, starts_at, ends_at, sort_order, created_by, updated_by) VALUES (:content_type, :language_code, :slug, :title, :excerpt, :content_json, :status, :seo_title, :seo_description, :seo_keywords, :canonical_url, :og_image, :starts_at, :ends_at, :sort_order, :created_by, :updated_by)");
            $stmt->execute($data);
            $id = (int) $pdo->lastInsertId();
            $this->saveVersion($id, $data, $data['status'], 'إنشاء المحتوى', $data['created_by']);
            $this->audit($actor, 'cms_content_created', $id, null, ['type' => $data['content_type'], 'title' => $data['title']]);
            return $this->getById($id) ?? [];
        });
    }

    public function update(array $actor, int $id, array $input): array
    {
        $this->assertPermission($actor, 'cms.content.edit');
        $old = $this->getById($id);
        if (!$old) Response::error('عنصر المحتوى غير موجود.', 'NOT_FOUND', 404);
        if (array_key_exists('status', $input) && (string) $input['status'] !== (string) $old['status']) {
            Response::error('لا يمكن تغيير حالة النشر من مسار التعديل. استخدم مسار سير العمل.', 'WORKFLOW_REQUIRED', 422);
        }
        $data = $this->normalize($input, $old);
        $data['status'] = (string) $old['status'];
        $data['id'] = $id;
        $data['updated_by'] = (int) ($actor['id'] ?? 0) ?: null;
        $data['status_publish'] = $data['status'];
        $data['status_unpublish'] = $data['status'];
        return $this->database->transaction(function (PDO $pdo) use ($actor, $id, $old, $data): array {
            $stmt = $pdo->prepare("UPDATE cms_content_items SET content_type=:content_type, language_code=:language_code, slug=:slug, title=:title, excerpt=:excerpt, content_json=:content_json, status=:status, seo_title=:seo_title, seo_description=:seo_description, seo_keywords=:seo_keywords, canonical_url=:canonical_url, og_image=:og_image, starts_at=:starts_at, ends_at=:ends_at, sort_order=:sort_order, updated_by=:updated_by, published_at=CASE WHEN :status_publish = 'published' AND published_at IS NULL THEN NOW() WHEN :status_unpublish <> 'published' THEN NULL ELSE published_at END WHERE id=:id");
            $stmt->execute($data);
            $this->saveVersion($id, $data, $data['status'], 'تعديل المحتوى', $data['updated_by']);
            $this->audit($actor, 'cms_content_updated', $id, ['status' => $old['status']], ['status' => $data['status']]);
            return $this->getById($id) ?? [];
        });
    }

    public function changeStatus(array $actor, int $id, string $status): array
    {
        $this->validateStatus($status);
        $item = $this->getById($id);
        if (!$item) Response::error('عنصر المحتوى غير موجود.', 'NOT_FOUND', 404);
        if ($item['status'] === $status) return $item;
        $allowed = ['draft' => ['review', 'archived'], 'review' => ['draft', 'approved'], 'approved' => ['draft', 'published'], 'published' => ['archived', 'draft'], 'archived' => ['draft']];
        if ($item['status'] !== $status && !in_array($status, $allowed[$item['status']] ?? [], true)) {
            Response::error('انتقال حالة المحتوى غير مسموح. التسلسل: مسودة ← مراجعة ← موافقة ← منشور.', 'WORKFLOW_INVALID', 422);
        }
        $transitionPermission = match ($item['status'] . '>' . $status) {
            'draft>review' => 'cms.content.submit',
            'review>approved' => 'cms.content.approve',
            'approved>published', 'published>archived', 'published>draft' => 'cms.content.publish',
            default => 'cms.content.edit',
        };
        $this->assertPermission($actor, $transitionPermission);
        return $this->database->transaction(function (PDO $pdo) use ($actor, $id, $item, $status): array {
            $stmt = $pdo->prepare("UPDATE cms_content_items SET status=:status, published_at=CASE WHEN :published = 'published' THEN COALESCE(published_at, NOW()) ELSE NULL END, updated_by=:updated_by WHERE id=:id");
            $stmt->execute(['status' => $status, 'published' => $status, 'updated_by' => (int) ($actor['id'] ?? 0) ?: null, 'id' => $id]);
            $this->saveVersion($id, $item, $status, 'تغيير حالة سير النشر', (int) ($actor['id'] ?? 0) ?: null);
            $this->audit($actor, 'cms_content_status_changed', $id, ['status' => $item['status']], ['status' => $status]);
            return $this->getById($id) ?? [];
        });
    }

    public function delete(array $actor, int $id): bool
    {
        $this->assertPermission($actor, 'cms.content.delete');
        return $this->database->transaction(function (PDO $pdo) use ($actor, $id): bool {
            $stmt = $pdo->prepare('UPDATE cms_content_items SET deleted_at = NOW(), updated_by = :updated_by WHERE id = :id AND deleted_at IS NULL');
            $stmt->execute(['updated_by' => (int) ($actor['id'] ?? 0) ?: null, 'id' => $id]);
            if ($stmt->rowCount() > 0) $this->audit($actor, 'cms_content_deleted', $id, null, ['soft_deleted' => true]);
            return $stmt->rowCount() > 0;
        });
    }

    public function restore(array $actor, int $id): array
    {
        $this->assertPermission($actor, 'cms.content.delete');
        return $this->database->transaction(function (PDO $pdo) use ($actor, $id): array {
            $stmt = $pdo->prepare('UPDATE cms_content_items SET deleted_at = NULL, updated_by = :updated_by WHERE id = :id AND deleted_at IS NOT NULL');
            $stmt->execute(['updated_by' => (int) ($actor['id'] ?? 0) ?: null, 'id' => $id]);
            if ($stmt->rowCount() === 0) Response::error('المحتوى غير موجود في سلة المحذوفات.', 'NOT_FOUND', 404);
            $this->audit($actor, 'cms_content_restored', $id, ['soft_deleted' => true], ['soft_deleted' => false]);
            return $this->getById($id) ?? [];
        });
    }

    public function versions(array $actor, int $id): array
    {
        $this->assertView($actor);
        $stmt = $this->database->pdo()->prepare('SELECT id, content_id, status, note, created_by, created_at, snapshot_json FROM cms_content_versions WHERE content_id = :id ORDER BY id DESC LIMIT 100');
        $stmt->execute(['id' => $id]);
        return array_map(static function (array $row): array {
            $snapshot = json_decode((string) $row['snapshot_json'], true) ?: [];
            unset($row['snapshot_json']);
            $row['id'] = (int) $row['id'];
            $row['content_id'] = (int) $row['content_id'];
            $row['snapshot'] = $snapshot;
            return $row;
        }, $stmt->fetchAll(PDO::FETCH_ASSOC));
    }

    public function restoreVersion(array $actor, int $versionId): array
    {
        $this->assertPermission($actor, 'cms.content.edit');
        $stmt = $this->database->pdo()->prepare('SELECT v.*, i.deleted_at FROM cms_content_versions v JOIN cms_content_items i ON i.id = v.content_id WHERE v.id = :id LIMIT 1');
        $stmt->execute(['id' => $versionId]);
        $version = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$version) Response::error('نسخة المحتوى غير موجودة.', 'NOT_FOUND', 404);
        if ($version['deleted_at'] !== null) Response::error('استعد المحتوى من سلة المحذوفات قبل استعادة إصداراته.', 'CONTENT_DELETED', 409);
        $id = (int) $version['content_id'];
        $old = $this->getById($id);
        if (!$old) Response::error('عنصر المحتوى غير موجود.', 'NOT_FOUND', 404);
        $snapshot = json_decode((string) $version['snapshot_json'], true) ?: [];
        $content = $snapshot['content'] ?? [];
        if (!$content && isset($snapshot['content_json'])) $content = json_decode((string) $snapshot['content_json'], true) ?: [];
        $data = $this->normalize([
            'content_type' => $snapshot['content_type'] ?? 'article',
            'language_code' => $snapshot['language_code'] ?? 'ar',
            'slug' => $snapshot['slug'] ?? '',
            'title' => $snapshot['title'] ?? '',
            'excerpt' => $snapshot['excerpt'] ?? '',
            'content' => $content,
            'status' => 'draft',
            'seo_title' => $snapshot['seo_title'] ?? '',
            'seo_description' => $snapshot['seo_description'] ?? '',
            'seo_keywords' => $snapshot['seo_keywords'] ?? '',
            'canonical_url' => $snapshot['canonical_url'] ?? '',
            'og_image' => $snapshot['og_image'] ?? '',
            'starts_at' => $snapshot['starts_at'] ?? '',
            'ends_at' => $snapshot['ends_at'] ?? '',
            'sort_order' => $snapshot['sort_order'] ?? 0,
        ]);
        $data['updated_by'] = (int) ($actor['id'] ?? 0) ?: null;
        return $this->database->transaction(function (PDO $pdo) use ($actor, $id, $old, $data, $versionId): array {
            $update = $pdo->prepare("UPDATE cms_content_items SET content_type=:content_type, language_code=:language_code, slug=:slug, title=:title, excerpt=:excerpt, content_json=:content_json, status='draft', seo_title=:seo_title, seo_description=:seo_description, seo_keywords=:seo_keywords, canonical_url=:canonical_url, og_image=:og_image, starts_at=:starts_at, ends_at=:ends_at, sort_order=:sort_order, published_at=NULL, updated_by=:updated_by WHERE id=:id AND deleted_at IS NULL");
            $parameters = $data;
            unset($parameters['status']);
            $update->execute([...$parameters, 'id' => $id]);
            $this->saveVersion($id, $data, 'draft', 'استعادة إصدار سابق كمسودة', $data['updated_by']);
            $this->audit($actor, 'cms_content_version_restored', $id, ['status' => $old['status']], ['status' => 'draft', 'version_id' => $versionId]);
            return $this->getById($id) ?? [];
        });
    }

    public function getById(int $id): ?array
    {
        $stmt = $this->database->pdo()->prepare('SELECT * FROM cms_content_items WHERE id = :id AND deleted_at IS NULL');
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        return $row ? $this->decode($row) : null;
    }

    private function normalize(array $input, ?array $old = null): array
    {
        $type = (string) ($input['content_type'] ?? $old['content_type'] ?? 'article');
        $this->validateType($type);
        $status = (string) ($input['status'] ?? $old['status'] ?? 'draft');
        $this->validateStatus($status);
        $slug = $this->slug($input['slug'] ?? $old['slug'] ?? '');
        if ($slug === '') Response::error('الرابط المختصر مطلوب.', 'VALIDATION_ERROR', 422);
        $title = Security::cleanText($input['title'] ?? $old['title'] ?? '', 255);
        if ($title === '') Response::error('عنوان المحتوى مطلوب.', 'VALIDATION_ERROR', 422);
        $content = $input['content'] ?? ($old['content'] ?? []);
        if (!is_array($content)) $content = ['body' => Security::sanitizeHtml((string) $content)];
        if (isset($content['body'])) $content['body'] = Security::sanitizeHtml((string) $content['body']);
        return [
            'content_type' => $type,
            'language_code' => mb_substr(trim((string) ($input['language_code'] ?? $old['language_code'] ?? 'ar')), 0, 12) ?: 'ar',
            'slug' => $slug,
            'title' => $title,
            'excerpt' => trim((string) ($input['excerpt'] ?? $old['excerpt'] ?? '')) !== '' ? mb_substr(Security::cleanText($input['excerpt'] ?? $old['excerpt'], 1000), 0, 1000) : null,
            'content_json' => json_encode($content, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_THROW_ON_ERROR),
            'status' => $status,
            'seo_title' => trim((string) ($input['seo_title'] ?? $old['seo_title'] ?? '')) ?: null,
            'seo_description' => trim((string) ($input['seo_description'] ?? $old['seo_description'] ?? '')) ?: null,
            'seo_keywords' => trim((string) ($input['seo_keywords'] ?? $old['seo_keywords'] ?? '')) ?: null,
            'canonical_url' => trim((string) ($input['canonical_url'] ?? $old['canonical_url'] ?? '')) ?: null,
            'og_image' => trim((string) ($input['og_image'] ?? $old['og_image'] ?? '')) ?: null,
            'starts_at' => $this->dateOrNull($input['starts_at'] ?? $old['starts_at'] ?? null),
            'ends_at' => $this->dateOrNull($input['ends_at'] ?? $old['ends_at'] ?? null),
            'sort_order' => (int) ($input['sort_order'] ?? $old['sort_order'] ?? 0),
        ];
    }

    private function decode(array $row): array
    {
        $row['id'] = (int) $row['id'];
        $row['content'] = json_decode((string) ($row['content_json'] ?? '{}'), true) ?: [];
        unset($row['content_json']);
        $row['type_label'] = self::typeLabel((string) $row['content_type']);
        return $row;
    }

    private function validateType(string $type): void
    {
        if (!in_array($type, self::TYPES, true)) Response::error('نوع المحتوى غير صالح.', 'VALIDATION_ERROR', 422);
    }

    private function validateStatus(string $status): void
    {
        if (!in_array($status, self::STATUSES, true)) Response::error('حالة المحتوى غير صالحة.', 'VALIDATION_ERROR', 422);
    }

    private function slug(mixed $value): string
    {
        return strtolower(trim((string) preg_replace('/[^a-z0-9\-]+/i', '-', (string) $value), '-'));
    }

    private function dateOrNull(mixed $value): ?string
    {
        $value = trim((string) $value);
        return $value !== '' && preg_match('/^\d{4}-\d{2}-\d{2}(?:[ T]\d{2}:\d{2}(?::\d{2})?)?$/', $value) ? str_replace('T', ' ', $value) : null;
    }

    private function saveVersion(int $id, array $snapshot, string $status, string $note, ?int $userId): void
    {
        $stmt = $this->database->pdo()->prepare('INSERT INTO cms_content_versions (content_id, snapshot_json, status, note, created_by) VALUES (:content_id, :snapshot_json, :status, :note, :created_by)');
        $stmt->execute(['content_id' => $id, 'snapshot_json' => json_encode($snapshot, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES), 'status' => $status, 'note' => $note, 'created_by' => $userId]);
    }

    private function audit(array $actor, string $action, int $id, ?array $old, ?array $new): void
    {
        try { (new AuditLogger($this->database))->log((int) ($actor['id'] ?? 0) ?: null, null, $action, 'cms_content', $id, $old, $new); } catch (\Throwable) { }
    }
}
