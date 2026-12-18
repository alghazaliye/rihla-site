<?php
declare(strict_types=1);

namespace App\Includes;

use App\Classes\Database;
use PDO;

/**
 * أقسام تطبيق Android + عناصر الصفحة الرئيسية (بنرات/نصوص/روابط سريعة).
 * الأقسام مرتبطة بوظائف موجودة فعليًا في الخادم (لا وظائف وهمية)؛ التحكم هنا للعرض فقط.
 */
final class AndroidAppSectionService
{
    public function __construct(private Database $database)
    {
        // تُنشأ الجداول عبر الترحيل؛ لا نكرّر فحص المخطط في كل طلب API.
        if (($GLOBALS['appConfig']['schema_bootstrap'] ?? false) === true) {
            $this->ensureTables();
        }
    }

    // ------------------------------------------------------------------ الأقسام

    /** @return list<array<string, mixed>> */
    public function listSections(array $actor): array
    {
        $this->assertManage($actor);
        $rows = $this->database->pdo()->query('SELECT * FROM android_app_sections ORDER BY sort_order ASC, id ASC')->fetchAll(PDO::FETCH_ASSOC);
        return array_map([$this, 'presentSection'], $rows);
    }

    /** الأقسام الظاهرة للتطبيق. */
    public function publicSections(): array
    {
        $rows = $this->database->pdo()->query('SELECT * FROM android_app_sections WHERE is_visible = 1 ORDER BY sort_order ASC, id ASC')->fetchAll(PDO::FETCH_ASSOC);
        return array_map([$this, 'presentSection'], $rows);
    }

    public function createSection(array $actor, array $input): array
    {
        $this->assertManage($actor);
        $data = $this->normalizeSection($input);
        $this->database->pdo()->prepare(
            'INSERT INTO android_app_sections (section_key, title_ar, title_en, description_ar, description_en, icon, image_path,
             is_visible, show_on_home, show_in_nav, requires_login, sort_order)
             VALUES (:section_key, :title_ar, :title_en, :description_ar, :description_en, :icon, :image_path,
             :is_visible, :show_on_home, :show_in_nav, :requires_login, :sort_order)'
        )->execute($data);
        $id = (int) $this->database->pdo()->lastInsertId();
        (new AuditLogger($this->database))->log((int) $actor['id'], null, 'android_section_created', 'android_app_section', $id, null, ['section_key' => $data['section_key']]);
        return $this->presentSection($this->findSection($id) ?? []);
    }

    public function updateSection(array $actor, int $id, array $input): array
    {
        $this->assertManage($actor);
        $existing = $this->findSection($id);
        if ($existing === null) Response::error('القسم غير موجود.', 'NOT_FOUND', 404);
        $data = $this->normalizeSection($input, $existing);
        $this->database->pdo()->prepare(
            'UPDATE android_app_sections SET section_key = :section_key, title_ar = :title_ar, title_en = :title_en,
             description_ar = :description_ar, description_en = :description_en, icon = :icon, image_path = :image_path,
             is_visible = :is_visible, show_on_home = :show_on_home, show_in_nav = :show_in_nav, requires_login = :requires_login,
             sort_order = :sort_order WHERE id = :id'
        )->execute($data + ['id' => $id]);
        (new AuditLogger($this->database))->log((int) $actor['id'], null, 'android_section_updated', 'android_app_section', $id, ['section_key' => $existing['section_key']], ['section_key' => $data['section_key']]);
        return $this->presentSection($this->findSection($id) ?? []);
    }

    public function toggleSection(array $actor, int $id): array
    {
        $this->assertManage($actor);
        $existing = $this->findSection($id);
        if ($existing === null) Response::error('القسم غير موجود.', 'NOT_FOUND', 404);
        $newState = (int) $existing['is_visible'] === 1 ? 0 : 1;
        $this->database->pdo()->prepare('UPDATE android_app_sections SET is_visible = :state WHERE id = :id')->execute(['state' => $newState, 'id' => $id]);
        (new AuditLogger($this->database))->log((int) $actor['id'], null, 'android_section_toggled', 'android_app_section', $id, ['is_visible' => (int) $existing['is_visible']], ['is_visible' => $newState]);
        return $this->presentSection($this->findSection($id) ?? []);
    }

    public function deleteSection(array $actor, int $id): void
    {
        $this->assertManage($actor);
        $existing = $this->findSection($id);
        if ($existing === null) Response::error('القسم غير موجود.', 'NOT_FOUND', 404);
        $this->database->pdo()->prepare('DELETE FROM android_app_sections WHERE id = :id')->execute(['id' => $id]);
        (new AuditLogger($this->database))->log((int) $actor['id'], null, 'android_section_deleted', 'android_app_section', $id);
    }

    /** إعادة ترتيب الأقسام بترتيب قائمة معرفات. */
    public function reorderSections(array $actor, array $order): array
    {
        $this->assertManage($actor);
        $ids = array_values(array_filter(array_map('intval', $order), static fn (int $v) => $v > 0));
        if ($ids === []) Response::error('قائمة الترتيب فارغة.', 'VALIDATION_ERROR', 422);
        $pdo = $this->database->pdo();
        $statement = $pdo->prepare('UPDATE android_app_sections SET sort_order = :order WHERE id = :id');
        $pdo->beginTransaction();
        try {
            foreach ($ids as $index => $id) $statement->execute(['order' => $index + 1, 'id' => $id]);
            $pdo->commit();
        } catch (\Throwable $e) {
            if ($pdo->inTransaction()) $pdo->rollBack();
            throw $e;
        }
        (new AuditLogger($this->database))->log((int) $actor['id'], null, 'android_sections_reordered', 'android_app_section', null, null, ['order' => $ids]);
        return $this->listSections($actor);
    }

    // ------------------------------------------------- عناصر الصفحة الرئيسية

    /** @return list<array<string, mixed>> */
    public function listElements(array $actor): array
    {
        $this->assertManage($actor);
        $rows = $this->database->pdo()->query('SELECT * FROM android_app_home_elements ORDER BY sort_order ASC, id ASC')->fetchAll(PDO::FETCH_ASSOC);
        return array_map([$this, 'presentElement'], $rows);
    }

    /** عناصر الرئيسية الظاهرة للتطبيق. */
    public function publicElements(): array
    {
        $rows = $this->database->pdo()->query('SELECT * FROM android_app_home_elements WHERE is_visible = 1 ORDER BY sort_order ASC, id ASC')->fetchAll(PDO::FETCH_ASSOC);
        return array_map([$this, 'presentElement'], $rows);
    }

    public function createElement(array $actor, array $input): array
    {
        $this->assertManage($actor);
        $data = $this->normalizeElement($input);
        $this->database->pdo()->prepare(
            'INSERT INTO android_app_home_elements (element_type, title_ar, title_en, body_ar, body_en, image_path, link_url, link_target, is_visible, sort_order)
             VALUES (:element_type, :title_ar, :title_en, :body_ar, :body_en, :image_path, :link_url, :link_target, :is_visible, :sort_order)'
        )->execute($data);
        $id = (int) $this->database->pdo()->lastInsertId();
        (new AuditLogger($this->database))->log((int) $actor['id'], null, 'android_home_element_created', 'android_app_home_element', $id, null, ['element_type' => $data['element_type']]);
        return $this->presentElement($this->findElement($id) ?? []);
    }

    public function updateElement(array $actor, int $id, array $input): array
    {
        $this->assertManage($actor);
        $existing = $this->findElement($id);
        if ($existing === null) Response::error('العنصر غير موجود.', 'NOT_FOUND', 404);
        $data = $this->normalizeElement($input, $existing);
        $this->database->pdo()->prepare(
            'UPDATE android_app_home_elements SET element_type = :element_type, title_ar = :title_ar, title_en = :title_en,
             body_ar = :body_ar, body_en = :body_en, image_path = :image_path, link_url = :link_url, link_target = :link_target,
             is_visible = :is_visible, sort_order = :sort_order WHERE id = :id'
        )->execute($data + ['id' => $id]);
        (new AuditLogger($this->database))->log((int) $actor['id'], null, 'android_home_element_updated', 'android_app_home_element', $id);
        return $this->presentElement($this->findElement($id) ?? []);
    }

    /** رفع صورة عنصر في الصفحة الرئيسية بعد إنشاء العنصر. */
    public function uploadElementImage(array $actor, int $id, array $file): array
    {
        $this->assertManage($actor);
        $existing = $this->findElement($id);
        if ($existing === null) Response::error('عنصر الصفحة الرئيسية غير موجود.', 'NOT_FOUND', 404);
        if (($file['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_OK || !is_uploaded_file((string) ($file['tmp_name'] ?? ''))) {
            Response::error('تعذر قراءة ملف الصورة المرفوع.', 'UPLOAD_ERROR', 422);
        }
        if ((int) ($file['size'] ?? 0) < 1 || (int) $file['size'] > 8 * 1024 * 1024) {
            Response::error('حجم الصورة يجب أن يكون حتى 8 ميغابايت.', 'UPLOAD_SIZE', 422);
        }
        $image = @getimagesize((string) $file['tmp_name']);
        $mime = (string) ($image['mime'] ?? '');
        $extensions = ['image/jpeg' => 'jpg', 'image/png' => 'png', 'image/webp' => 'webp'];
        if (!isset($extensions[$mime]) || (int) ($image[0] ?? 0) > 6000 || (int) ($image[1] ?? 0) > 6000) {
            Response::error('استخدم صورة JPG أو PNG أو WEBP بأبعاد مناسبة.', 'UPLOAD_TYPE', 422);
        }
        $directory = dirname(__DIR__) . '/uploads/android/home';
        if (!is_dir($directory) && !mkdir($directory, 0755, true) && !is_dir($directory)) {
            Response::error('تعذر تجهيز مجلد صور الصفحة الرئيسية.', 'UPLOAD_STORAGE', 500);
        }
        $root = dirname(__DIR__) . '/uploads';
        $htaccess = $root . '/.htaccess';
        if (!file_exists($htaccess)) {
            @file_put_contents($htaccess, "Options -Indexes\n<FilesMatch \"\\.(php|phtml|phar|php[0-9]*)$\">\nRequire all denied\n</FilesMatch>\n");
        }
        $relative = 'uploads/android/home/element_' . $id . '_' . bin2hex(random_bytes(6)) . '.' . $extensions[$mime];
        $target = dirname(__DIR__) . '/' . $relative;
        if (!move_uploaded_file((string) $file['tmp_name'], $target)) {
            Response::error('تعذر حفظ صورة الصفحة الرئيسية.', 'UPLOAD_STORAGE', 500);
        }
        $this->database->pdo()->prepare('UPDATE android_app_home_elements SET image_path = :path WHERE id = :id')
            ->execute(['path' => $relative, 'id' => $id]);
        (new AuditLogger($this->database))->log((int) $actor['id'], null, 'android_home_element_image_uploaded', 'android_app_home_element', $id, ['image_path' => $existing['image_path'] ?? null], ['image_path' => $relative]);
        return ['id' => $id, 'path' => $relative, 'element' => $this->presentElement($this->findElement($id) ?? [])];
    }

    public function toggleElement(array $actor, int $id): array
    {
        $this->assertManage($actor);
        $existing = $this->findElement($id);
        if ($existing === null) Response::error('العنصر غير موجود.', 'NOT_FOUND', 404);
        $newState = (int) $existing['is_visible'] === 1 ? 0 : 1;
        $this->database->pdo()->prepare('UPDATE android_app_home_elements SET is_visible = :state WHERE id = :id')->execute(['state' => $newState, 'id' => $id]);
        (new AuditLogger($this->database))->log((int) $actor['id'], null, 'android_home_element_toggled', 'android_app_home_element', $id, ['is_visible' => (int) $existing['is_visible']], ['is_visible' => $newState]);
        return $this->presentElement($this->findElement($id) ?? []);
    }

    public function deleteElement(array $actor, int $id): void
    {
        $this->assertManage($actor);
        $existing = $this->findElement($id);
        if ($existing === null) Response::error('العنصر غير موجود.', 'NOT_FOUND', 404);
        $this->database->pdo()->prepare('DELETE FROM android_app_home_elements WHERE id = :id')->execute(['id' => $id]);
        (new AuditLogger($this->database))->log((int) $actor['id'], null, 'android_home_element_deleted', 'android_app_home_element', $id);
    }

    public function reorderElements(array $actor, array $order): array
    {
        $this->assertManage($actor);
        $ids = array_values(array_filter(array_map('intval', $order), static fn (int $v) => $v > 0));
        if ($ids === []) Response::error('قائمة الترتيب فارغة.', 'VALIDATION_ERROR', 422);
        $pdo = $this->database->pdo();
        $statement = $pdo->prepare('UPDATE android_app_home_elements SET sort_order = :order WHERE id = :id');
        $pdo->beginTransaction();
        try {
            foreach ($ids as $index => $id) $statement->execute(['order' => $index + 1, 'id' => $id]);
            $pdo->commit();
        } catch (\Throwable $e) {
            if ($pdo->inTransaction()) $pdo->rollBack();
            throw $e;
        }
        (new AuditLogger($this->database))->log((int) $actor['id'], null, 'android_home_elements_reordered', 'android_app_home_element', null, null, ['order' => $ids]);
        return $this->listElements($actor);
    }

    // ------------------------------------------------------------------ داخلي

    /** @return array<string, mixed>|null */
    private function findSection(int $id): ?array
    {
        $statement = $this->database->pdo()->prepare('SELECT * FROM android_app_sections WHERE id = :id LIMIT 1');
        $statement->execute(['id' => $id]);
        return $statement->fetch(PDO::FETCH_ASSOC) ?: null;
    }

    /** @return array<string, mixed>|null */
    private function findElement(int $id): ?array
    {
        $statement = $this->database->pdo()->prepare('SELECT * FROM android_app_home_elements WHERE id = :id LIMIT 1');
        $statement->execute(['id' => $id]);
        return $statement->fetch(PDO::FETCH_ASSOC) ?: null;
    }

    /** @return array<string, mixed> */
    private function presentSection(array $row): array
    {
        if ($row === []) return [];
        foreach (['is_visible', 'show_on_home', 'show_in_nav', 'requires_login', 'sort_order'] as $int) {
            $row[$int] = (int) ($row[$int] ?? 0);
        }
        $row['id'] = (int) $row['id'];
        return $row;
    }

    /** @return array<string, mixed> */
    private function presentElement(array $row): array
    {
        if ($row === []) return [];
        $row['id'] = (int) $row['id'];
        $row['is_visible'] = (int) ($row['is_visible'] ?? 0);
        $row['sort_order'] = (int) ($row['sort_order'] ?? 0);
        return $row;
    }

    /** @return array<string, mixed> */
    private function normalizeSection(array $input, ?array $existing = null): array
    {
        $keyRaw = Security::optionalText($input['section_key'] ?? $existing['section_key'] ?? null, 64);
        if ($keyRaw === '') Response::error('مفتاح القسم مطلوب.', 'VALIDATION_ERROR', 422);
        $key = Security::slug($keyRaw);
        $title = Security::optionalText($input['title_ar'] ?? $existing['title_ar'] ?? null, 160);
        if ($title === '') Response::error('عنوان القسم بالعربية مطلوب.', 'VALIDATION_ERROR', 422);
        return [
            'section_key' => $key,
            'title_ar' => $title,
            'title_en' => Security::optionalText($input['title_en'] ?? $existing['title_en'] ?? null, 160),
            'description_ar' => Security::optionalText($input['description_ar'] ?? $existing['description_ar'] ?? null, 400),
            'description_en' => Security::optionalText($input['description_en'] ?? $existing['description_en'] ?? null, 400),
            'icon' => Security::optionalText($input['icon'] ?? $existing['icon'] ?? null, 80),
            'image_path' => $this->path($input['image_path'] ?? $existing['image_path'] ?? null),
            'is_visible' => $this->bool($input['is_visible'] ?? $existing['is_visible'] ?? 1, 1),
            'show_on_home' => $this->bool($input['show_on_home'] ?? $existing['show_on_home'] ?? 1, 1),
            'show_in_nav' => $this->bool($input['show_in_nav'] ?? $existing['show_in_nav'] ?? 1, 1),
            'requires_login' => $this->bool($input['requires_login'] ?? $existing['requires_login'] ?? 0, 0),
            'sort_order' => max(0, min(999, (int) ($input['sort_order'] ?? $existing['sort_order'] ?? 0))),
        ];
    }

    /** @return array<string, mixed> */
    private function normalizeElement(array $input, ?array $existing = null): array
    {
        $type = in_array((string) ($input['element_type'] ?? ''), ['banner', 'text', 'quick_link'], true)
            ? (string) $input['element_type'] : (string) ($existing['element_type'] ?? 'banner');
        return [
            'element_type' => $type,
            'title_ar' => Security::optionalText($input['title_ar'] ?? $existing['title_ar'] ?? null, 200),
            'title_en' => Security::optionalText($input['title_en'] ?? $existing['title_en'] ?? null, 200),
            'body_ar' => Security::optionalText($input['body_ar'] ?? $existing['body_ar'] ?? null, 600),
            'body_en' => Security::optionalText($input['body_en'] ?? $existing['body_en'] ?? null, 600),
            'image_path' => $this->path($input['image_path'] ?? $existing['image_path'] ?? null),
            'link_url' => $this->link($input['link_url'] ?? $existing['link_url'] ?? null),
            'link_target' => Security::optionalText($input['link_target'] ?? $existing['link_target'] ?? null, 64),
            'is_visible' => $this->bool($input['is_visible'] ?? $existing['is_visible'] ?? 1, 1),
            'sort_order' => max(0, min(999, (int) ($input['sort_order'] ?? $existing['sort_order'] ?? 0))),
        ];
    }

    private function link(mixed $value): string
    {
        $url = trim((string) $value);
        if ($url === '') return '';
        // يقبل مسارات داخلية نسبية أو روابط http/https مطلقة فقط.
        if (str_starts_with($url, '/') || preg_match('#^https?://#i', $url) === 1) return mb_substr($url, 0, 255);
        return '';
    }

    private function path(mixed $value): ?string
    {
        $path = Security::optionalText($value, 255);
        return $path === '' ? null : $path;
    }

    private function bool(mixed $value, int $default): int
    {
        if ($value === null || $value === '') return $default;
        return filter_var($value, FILTER_VALIDATE_BOOLEAN, FILTER_NULL_ON_FAILURE) === true ? 1 : 0;
    }

    private function ensureTables(): void
    {
        $pdo = $this->database->pdo();
        $pdo->exec("CREATE TABLE IF NOT EXISTS android_app_sections (
            id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
            section_key VARCHAR(64) NOT NULL,
            title_ar VARCHAR(160) NOT NULL,
            title_en VARCHAR(160) NOT NULL DEFAULT '',
            description_ar VARCHAR(400) NOT NULL DEFAULT '',
            description_en VARCHAR(400) NOT NULL DEFAULT '',
            icon VARCHAR(80) NOT NULL DEFAULT '',
            image_path VARCHAR(255) NULL,
            is_visible TINYINT(1) NOT NULL DEFAULT 1,
            show_on_home TINYINT(1) NOT NULL DEFAULT 1,
            show_in_nav TINYINT(1) NOT NULL DEFAULT 1,
            requires_login TINYINT(1) NOT NULL DEFAULT 0,
            sort_order SMALLINT NOT NULL DEFAULT 0,
            created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
            updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            UNIQUE KEY uq_aas_key (section_key)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci");
        $pdo->exec("CREATE TABLE IF NOT EXISTS android_app_home_elements (
            id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
            element_type ENUM('banner','text','quick_link') NOT NULL DEFAULT 'banner',
            title_ar VARCHAR(200) NOT NULL DEFAULT '',
            title_en VARCHAR(200) NOT NULL DEFAULT '',
            body_ar VARCHAR(600) NOT NULL DEFAULT '',
            body_en VARCHAR(600) NOT NULL DEFAULT '',
            image_path VARCHAR(255) NULL,
            link_url VARCHAR(255) NOT NULL DEFAULT '',
            link_target VARCHAR(64) NOT NULL DEFAULT '',
            is_visible TINYINT(1) NOT NULL DEFAULT 1,
            sort_order SMALLINT NOT NULL DEFAULT 0,
            created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
            updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            KEY idx_ahe_visible_order (is_visible, sort_order)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci");
    }

    private function assertManage(array $actor): void
    {
        if (!in_array('manage_android_app', $actor['permissions'] ?? [], true)
            && !in_array('manage_settings', $actor['permissions'] ?? [], true)
            && !in_array('super_admin', $actor['roles'] ?? [], true)) {
            Response::error('لا تملك صلاحية إدارة أقسام تطبيق Android.', 'FORBIDDEN', 403);
        }
    }
}
