<?php
declare(strict_types=1);

namespace App\Includes;

use App\Classes\Database;
use PDO;

/**
 * أقسام تطبيق Android + المركز الموحّد لإدارة صور وبنرات التطبيق
 * (شاشة البداية Splash، البنر الرئيسي Hero، إعلانات الرئيسية، العروض والحملات، صور إضافية).
 *
 * يوسّع الجدول القائم `android_app_home_elements` دون إنشاء جداول أو مكتبات وسائط مكررة،
 * ويرفع `android_app_settings.config_revision` عند كل تغيير لتصل التحديثات فورًا دون إعادة بناء APK.
 */
final class AndroidAppSectionService
{
    public const VALID_CATEGORIES = ['splash', 'hero_banner', 'home_ad', 'offer_campaign', 'extra'];
    public const VALID_PLACEMENTS = [
        'splash_fullscreen',
        'home_hero',
        'home_after_search',
        'home_after_carriers',
        'home_before_trips',
        'offers_section',
        'general',
    ];
    public const VALID_SCALE_MODES = ['cover', 'contain', 'fill', 'full_screen'];
    public const VALID_FOCAL_POINTS = ['center', 'top', 'bottom', 'left', 'right', 'top_center', 'bottom_center'];
    public const VALID_TRANSITIONS = ['fade', 'slide', 'zoom', 'none'];

    /** @var list<string> */
    private const EXTENDED_COLUMNS = [
        'category', 'placement', 'internal_note', 'cta_text_ar', 'cta_text_en',
        'starts_at', 'ends_at', 'duration_ms', 'scale_mode', 'focal_point',
        'show_logo', 'show_text', 'show_loader', 'text_color', 'overlay_opacity', 'transition_type',
    ];

    public function __construct(private Database $database)
    {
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

    /** الأقسام الظاهرة للتطبيق. @return list<array<string, mixed>> */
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
        $this->bumpConfigRevision();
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
        $this->bumpConfigRevision();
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
        $this->bumpConfigRevision();
        (new AuditLogger($this->database))->log((int) $actor['id'], null, 'android_section_toggled', 'android_app_section', $id, ['is_visible' => (int) $existing['is_visible']], ['is_visible' => $newState]);
        return $this->presentSection($this->findSection($id) ?? []);
    }

    public function deleteSection(array $actor, int $id): void
    {
        $this->assertManage($actor);
        $existing = $this->findSection($id);
        if ($existing === null) Response::error('القسم غير موجود.', 'NOT_FOUND', 404);
        $this->database->pdo()->prepare('DELETE FROM android_app_sections WHERE id = :id')->execute(['id' => $id]);
        $this->bumpConfigRevision();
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
        $this->bumpConfigRevision();
        (new AuditLogger($this->database))->log((int) $actor['id'], null, 'android_sections_reordered', 'android_app_section', null, null, ['order' => $ids]);
        return $this->listSections($actor);
    }

    // ------------------------------------------------- عناصر الرئيسية وصور التطبيق

    /**
     * قائمة العناصر/الصور للمدير مع دعم التصفية بالفئة والحالة والبحث.
     *
     * @param array<string, mixed> $filters
     * @return list<array<string, mixed>>
     */
    public function listElements(array $actor, array $filters = []): array
    {
        $this->assertManage($actor);
        $rows = $this->database->pdo()->query('SELECT * FROM android_app_home_elements ORDER BY sort_order ASC, id ASC')->fetchAll(PDO::FETCH_ASSOC);
        $items = array_map([$this, 'presentElement'], $rows);

        $category = trim((string) ($filters['category'] ?? ''));
        if ($category !== '' && in_array($category, self::VALID_CATEGORIES, true)) {
            $items = array_values(array_filter($items, static fn (array $r): bool => ($r['category'] ?? '') === $category));
        }

        $status = trim((string) ($filters['status'] ?? ''));
        if ($status !== '') {
            $items = array_values(array_filter($items, static fn (array $r): bool => ($r['effective_status'] ?? '') === $status));
        }

        $search = mb_strtolower(trim((string) ($filters['search'] ?? '')));
        if ($search !== '') {
            $items = array_values(array_filter($items, static function (array $r) use ($search): bool {
                $hay = mb_strtolower(implode(' ', [
                    (string) ($r['title_ar'] ?? ''),
                    (string) ($r['title_en'] ?? ''),
                    (string) ($r['body_ar'] ?? ''),
                    (string) ($r['internal_note'] ?? ''),
                    (string) ($r['placement'] ?? ''),
                    (string) ($r['category'] ?? ''),
                ]));
                return str_contains($hay, $search);
            }));
        }

        return $items;
    }

    /**
     * ملخص إحصائيات الصور حسب الفئة + شعارات الشركات المركزية (للقراءة فقط دون تكرار).
     *
     * @return array<string, mixed>
     */
    public function mediaOverview(array $actor, ?ReferenceService $references = null): array
    {
        $this->assertManage($actor);
        $items = $this->listElements($actor);
        $counts = [];
        foreach (self::VALID_CATEGORIES as $cat) {
            $counts[$cat] = ['total' => 0, 'published' => 0, 'scheduled' => 0, 'hidden' => 0, 'expired' => 0];
        }
        foreach ($items as $item) {
            $cat = (string) ($item['category'] ?? 'extra');
            if (!isset($counts[$cat])) $counts[$cat] = ['total' => 0, 'published' => 0, 'scheduled' => 0, 'hidden' => 0, 'expired' => 0];
            $counts[$cat]['total']++;
            $st = (string) ($item['effective_status'] ?? 'hidden');
            if (isset($counts[$cat][$st])) $counts[$cat][$st]++;
        }

        $companies = [];
        if ($references !== null) {
            try {
                $companies = $references->companies();
            } catch (\Throwable) {
                $companies = [];
            }
        } elseif ($this->database->hasTable('companies')) {
            try {
                $companies = $this->database->pdo()->query(
                    "SELECT id, name_ar, name_en, logo_path, status FROM companies ORDER BY id ASC LIMIT 200"
                )->fetchAll(PDO::FETCH_ASSOC) ?: [];
            } catch (\Throwable) {
                $companies = [];
            }
        }

        return [
            'schema_migrated' => $this->hasExtCol('category'),
            'total_items' => count($items),
            'by_category' => $counts,
            'companies' => $companies,
            'recommended_dimensions' => [
                'splash' => ['label_ar' => 'شاشة البداية (Full Screen)', 'ratio' => '9:20', 'width' => 1080, 'height' => 2400, 'max_mb' => 8],
                'hero_banner' => ['label_ar' => 'البنر الرئيسي (Hero)', 'ratio' => '2:1', 'width' => 1200, 'height' => 600, 'max_mb' => 8],
                'home_ad' => ['label_ar' => 'إعلان داخل الرئيسية', 'ratio' => '21:9', 'width' => 1080, 'height' => 460, 'max_mb' => 8],
                'offer_campaign' => ['label_ar' => 'العروض والحملات الترويجية', 'ratio' => '2:1', 'width' => 1000, 'height' => 500, 'max_mb' => 8],
                'extra' => ['label_ar' => 'صورة إضافية داخل التطبيق', 'ratio' => '16:9', 'width' => 1280, 'height' => 720, 'max_mb' => 8],
            ],
        ];
    }

    /**
     * العناصر النشطة والمُجدوَلة حاليًا للتطبيق العام (تُستبعد المخفية والمجدولة مستقبلاً والمنتهية).
     *
     * @return list<array<string, mixed>>
     */
    public function publicElements(?string $category = null): array
    {
        $rows = $this->database->pdo()->query(
            'SELECT * FROM android_app_home_elements WHERE is_visible = 1 ORDER BY sort_order ASC, id ASC'
        )->fetchAll(PDO::FETCH_ASSOC);

        $now = new \DateTimeImmutable('now');
        $out = [];
        foreach ($rows as $row) {
            $item = $this->presentElement($row, $now);
            if ($item['effective_status'] !== 'published') {
                continue;
            }
            if ($category !== null && $category !== '' && ($item['category'] ?? '') !== $category) {
                continue;
            }
            $out[] = $item;
        }
        return $out;
    }

    /**
     * تجميع الصور النشطة والمجدولة حسب الفئة لواجهات sync و media.
     *
     * @return array<string, list<array<string, mixed>>>
     */
    public function publicMediaByCategory(): array
    {
        $grouped = [];
        foreach (self::VALID_CATEGORIES as $cat) {
            $grouped[$cat] = [];
        }
        foreach ($this->publicElements() as $item) {
            $cat = (string) ($item['category'] ?? 'extra');
            if (!isset($grouped[$cat])) {
                $grouped[$cat] = [];
            }
            $grouped[$cat][] = $item;
        }
        return $grouped;
    }

    public function createElement(array $actor, array $input): array
    {
        $this->assertManage($actor);
        $data = $this->normalizeElement($input);
        $cols = array_keys($data);
        $placeholders = array_map(static fn (string $c): string => ':' . $c, $cols);
        $sql = 'INSERT INTO android_app_home_elements (' . implode(', ', $cols) . ') VALUES (' . implode(', ', $placeholders) . ')';
        $this->database->pdo()->prepare($sql)->execute($data);
        $id = (int) $this->database->pdo()->lastInsertId();
        $this->bumpConfigRevision();
        (new AuditLogger($this->database))->log(
            (int) $actor['id'],
            null,
            'android_home_element_created',
            'android_app_home_element',
            $id,
            null,
            ['element_type' => $data['element_type'], 'category' => $data['category'] ?? 'hero_banner', 'placement' => $data['placement'] ?? 'home_hero']
        );
        return $this->presentElement($this->findElement($id) ?? []);
    }

    public function updateElement(array $actor, int $id, array $input): array
    {
        $this->assertManage($actor);
        $existing = $this->findElement($id);
        if ($existing === null) Response::error('العنصر غير موجود.', 'NOT_FOUND', 404);
        $data = $this->normalizeElement($input, $existing);
        $sets = array_map(static fn (string $c): string => "{$c} = :{$c}", array_keys($data));
        $sql = 'UPDATE android_app_home_elements SET ' . implode(', ', $sets) . ' WHERE id = :id';
        $this->database->pdo()->prepare($sql)->execute($data + ['id' => $id]);
        $this->bumpConfigRevision();
        (new AuditLogger($this->database))->log(
            (int) $actor['id'],
            null,
            'android_home_element_updated',
            'android_app_home_element',
            $id,
            ['title_ar' => $existing['title_ar'] ?? '', 'category' => $existing['category'] ?? 'hero_banner', 'is_visible' => (int) ($existing['is_visible'] ?? 0)],
            ['title_ar' => $data['title_ar'] ?? '', 'category' => $data['category'] ?? 'hero_banner', 'is_visible' => (int) ($data['is_visible'] ?? 0)]
        );
        return $this->presentElement($this->findElement($id) ?? []);
    }

    /** نسخ إعدادات عنصر/صورة إلى مسودة جديدة مخفية للتعديل الآمن دون مساس المنشور. */
    public function duplicateElement(array $actor, int $id): array
    {
        $this->assertManage($actor);
        $existing = $this->findElement($id);
        if ($existing === null) Response::error('العنصر غير موجود.', 'NOT_FOUND', 404);
        $clone = $existing;
        $clone['title_ar'] = mb_substr(trim((string) ($existing['title_ar'] ?? '')) . ' (نسخة)', 0, 200);
        if (trim((string) ($existing['title_en'] ?? '')) !== '') {
            $clone['title_en'] = mb_substr(trim((string) $existing['title_en']) . ' (Copy)', 0, 200);
        }
        $clone['is_visible'] = 0;
        $clone['sort_order'] = min(999, ((int) ($existing['sort_order'] ?? 0)) + 1);
        $data = $this->normalizeElement($clone, $existing);
        $data['is_visible'] = 0;
        $cols = array_keys($data);
        $placeholders = array_map(static fn (string $c): string => ':' . $c, $cols);
        $this->database->pdo()->prepare(
            'INSERT INTO android_app_home_elements (' . implode(', ', $cols) . ') VALUES (' . implode(', ', $placeholders) . ')'
        )->execute($data);
        $newId = (int) $this->database->pdo()->lastInsertId();
        $this->bumpConfigRevision();
        (new AuditLogger($this->database))->log(
            (int) $actor['id'],
            null,
            'android_home_element_duplicated',
            'android_app_home_element',
            $newId,
            ['source_id' => $id],
            ['category' => $data['category'] ?? 'hero_banner', 'is_visible' => 0]
        );
        return $this->presentElement($this->findElement($newId) ?? []);
    }

    /** فحص ارتباطات الصورة الحالية قبل الحذف أو الاستبدال. @return array{id:int,image_path:?string,usages:list<array{source:string,id:int,label:string}>} */
    public function elementUsages(array $actor, int $id): array
    {
        $this->assertManage($actor);
        $existing = $this->findElement($id);
        if ($existing === null) Response::error('العنصر غير موجود.', 'NOT_FOUND', 404);
        $path = trim((string) ($existing['image_path'] ?? ''));
        return [
            'id' => $id,
            'image_path' => $path === '' ? null : $path,
            'usages' => $path === '' ? [] : $this->findPathUsages($path, $id),
        ];
    }

    /** رفع/استبدال صورة عنصر بأمان صارم (MIME فعلي + getimagesize + حجم + منع الملفات التنفيذية). */
    public function uploadElementImage(array $actor, int $id, array $file): array
    {
        $this->assertManage($actor);
        $existing = $this->findElement($id);
        if ($existing === null) Response::error('عنصر الصفحة الرئيسية غير موجود.', 'NOT_FOUND', 404);
        if (($file['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_OK || !is_uploaded_file((string) ($file['tmp_name'] ?? ''))) {
            Response::error('تعذر قراءة ملف الصورة المرفوع.', 'UPLOAD_ERROR', 422);
        }
        $tmp = (string) $file['tmp_name'];
        $size = (int) ($file['size'] ?? 0);
        if ($size < 1 || $size > 8 * 1024 * 1024) {
            Response::error('حجم الصورة يجب أن يكون بين 1 بايت و8 ميغابايت.', 'UPLOAD_SIZE', 422);
        }

        $originalName = strtolower((string) ($file['name'] ?? ''));
        if (preg_match('/\.(php|phtml|phar|php[0-9]*|cgi|pl|py|sh|exe|js|html?|svg)$/i', $originalName) === 1
            || preg_match('/\.(php|phtml|phar)\./i', $originalName) === 1) {
            Response::error('امتداد الملف مرفوض أمنيًا. استخدم صورة JPG أو PNG أو WEBP فقط.', 'UPLOAD_TYPE', 422);
        }

        $extensions = ['image/jpeg' => 'jpg', 'image/png' => 'png', 'image/webp' => 'webp'];
        $finfoMime = '';
        if (class_exists('\finfo')) {
            $finfo = new \finfo(FILEINFO_MIME_TYPE);
            $finfoMime = (string) $finfo->file($tmp);
        }
        $image = @getimagesize($tmp);
        $imageMime = (string) ($image['mime'] ?? '');
        $mime = $finfoMime !== '' ? $finfoMime : $imageMime;

        if ($image === false || !isset($extensions[$mime]) || ($imageMime !== '' && $imageMime !== $mime)) {
            Response::error('الملف ليس صورة صالحة. استخدم JPG أو PNG أو WEBP فقط.', 'UPLOAD_TYPE', 422);
        }
        $width = (int) ($image[0] ?? 0);
        $height = (int) ($image[1] ?? 0);
        if ($width < 1 || $height < 1 || $width > 6000 || $height > 6000) {
            Response::error('أبعاد الصورة يجب أن تكون ضمن 6000×6000 بكسل.', 'UPLOAD_DIMENSIONS', 422);
        }

        $category = $this->normalizeCategory($existing['category'] ?? null, (string) ($existing['element_type'] ?? 'banner'));
        $subDir = $category === 'splash' ? 'uploads/android/splash' : 'uploads/android/home';
        $directory = dirname(__DIR__) . '/' . $subDir;
        if (!is_dir($directory) && !mkdir($directory, 0755, true) && !is_dir($directory)) {
            Response::error('تعذر تجهيز مجلد صور تطبيق Android.', 'UPLOAD_STORAGE', 500);
        }
        $root = dirname(__DIR__) . '/uploads';
        $htaccess = $root . '/.htaccess';
        if (!file_exists($htaccess)) {
            @file_put_contents($htaccess, "Options -Indexes\n<FilesMatch \"\\.(php|phtml|phar|php[0-9]*|cgi|pl|py|sh|svg)$\">\nRequire all denied\n</FilesMatch>\n");
        }

        $relative = $subDir . '/media_' . $id . '_' . bin2hex(random_bytes(8)) . '.' . $extensions[$mime];
        $target = dirname(__DIR__) . '/' . $relative;
        if (!move_uploaded_file($tmp, $target)) {
            Response::error('تعذر حفظ الصورة على الخادم.', 'UPLOAD_STORAGE', 500);
        }
        @chmod($target, 0644);

        $oldPath = trim((string) ($existing['image_path'] ?? ''));
        $this->database->pdo()->prepare('UPDATE android_app_home_elements SET image_path = :path WHERE id = :id')
            ->execute(['path' => $relative, 'id' => $id]);
        $this->bumpConfigRevision();

        // إزالة الملف القديم فقط إن كان داخل uploads/android/ وغير مستخدم في أي عنصر آخر
        if ($oldPath !== '' && $oldPath !== $relative && $this->findPathUsages($oldPath, $id) === []) {
            $this->safeDeleteAndroidUpload($oldPath);
        }

        (new AuditLogger($this->database))->log(
            (int) $actor['id'],
            null,
            'android_home_element_image_uploaded',
            'android_app_home_element',
            $id,
            ['image_path' => $oldPath !== '' ? $oldPath : null],
            ['image_path' => $relative, 'width' => $width, 'height' => $height, 'mime' => $mime]
        );
        return [
            'id' => $id,
            'path' => $relative,
            'width' => $width,
            'height' => $height,
            'mime_type' => $mime,
            'size' => $size,
            'element' => $this->presentElement($this->findElement($id) ?? []),
        ];
    }

    public function toggleElement(array $actor, int $id): array
    {
        $this->assertManage($actor);
        $existing = $this->findElement($id);
        if ($existing === null) Response::error('العنصر غير موجود.', 'NOT_FOUND', 404);
        $newState = (int) $existing['is_visible'] === 1 ? 0 : 1;
        $this->database->pdo()->prepare('UPDATE android_app_home_elements SET is_visible = :state WHERE id = :id')->execute(['state' => $newState, 'id' => $id]);
        $this->bumpConfigRevision();
        (new AuditLogger($this->database))->log((int) $actor['id'], null, 'android_home_element_toggled', 'android_app_home_element', $id, ['is_visible' => (int) $existing['is_visible']], ['is_visible' => $newState]);
        return $this->presentElement($this->findElement($id) ?? []);
    }

    public function deleteElement(array $actor, int $id, bool $force = false): void
    {
        $this->assertManage($actor);
        $existing = $this->findElement($id);
        if ($existing === null) Response::error('العنصر غير موجود.', 'NOT_FOUND', 404);
        $oldPath = trim((string) ($existing['image_path'] ?? ''));
        $usages = $oldPath !== '' ? $this->findPathUsages($oldPath, $id) : [];

        if (!$force && $usages !== []) {
            Response::error(
                'هذه الصورة مرتبطة بعناصر أو إعدادات أخرى؛ سيتم إلغاء ربطها فقط إذا أكّدت الحذف.',
                'MEDIA_IN_USE',
                409,
                ['usages' => $usages]
            );
        }

        $this->database->pdo()->prepare('DELETE FROM android_app_home_elements WHERE id = :id')->execute(['id' => $id]);
        $this->bumpConfigRevision();

        if ($oldPath !== '' && $usages === []) {
            $this->safeDeleteAndroidUpload($oldPath);
        }

        (new AuditLogger($this->database))->log(
            (int) $actor['id'],
            null,
            'android_home_element_deleted',
            'android_app_home_element',
            $id,
            ['title_ar' => $existing['title_ar'] ?? '', 'image_path' => $oldPath !== '' ? $oldPath : null],
            ['shared_references' => count($usages)]
        );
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
        $this->bumpConfigRevision();
        (new AuditLogger($this->database))->log((int) $actor['id'], null, 'android_home_elements_reordered', 'android_app_home_element', null, null, ['order' => $ids]);
        return $this->listElements($actor);
    }

    // ------------------------------------------------------------------ داخلي

    /** رفع رقم نسخة المزامنة لتصل التغييرات للتطبيق دون إعادة بناء APK. */
    private function bumpConfigRevision(): void
    {
        try {
            if ($this->database->hasColumn('android_app_settings', 'config_revision')) {
                $sql = 'UPDATE android_app_settings SET config_revision = config_revision + 1';
                if ($this->database->hasColumn('android_app_settings', 'last_config_updated_at')) {
                    $sql .= ', last_config_updated_at = NOW()';
                }
                $sql .= ' WHERE id = 1';
                $this->database->pdo()->exec($sql);
            }
        } catch (\Throwable) {
            // لا نوقف العملية إن لم يُنفَّذ ترحيل config_revision بعد
        }
    }

    /** @return list<array{source:string,id:int,label:string}> */
    private function findPathUsages(string $path, int $excludeElementId): array
    {
        $usages = [];
        $pdo = $this->database->pdo();

        $stmt = $pdo->prepare(
            'SELECT id, title_ar FROM android_app_home_elements WHERE image_path = :path AND id <> :exclude LIMIT 20'
        );
        $stmt->execute(['path' => $path, 'exclude' => $excludeElementId]);
        foreach ($stmt->fetchAll(PDO::FETCH_ASSOC) ?: [] as $row) {
            $usages[] = ['source' => 'عنصر/صورة تطبيق أخرى', 'id' => (int) $row['id'], 'label' => (string) ($row['title_ar'] ?: ('عنصر #' . $row['id']))];
        }

        if ($this->database->hasTable('android_app_settings')) {
            $sStmt = $pdo->prepare(
                'SELECT id FROM android_app_settings WHERE logo_path = :p1 OR splash_logo_path = :p2 OR splash_image_path = :p3 LIMIT 5'
            );
            $sStmt->execute(['p1' => $path, 'p2' => $path, 'p3' => $path]);
            if ($sStmt->fetch(PDO::FETCH_ASSOC)) {
                $usages[] = ['source' => 'إعدادات هوية تطبيق Android', 'id' => 1, 'label' => 'شعار أو خلفية التطبيق'];
            }
        }

        if ($this->database->hasTable('android_app_sections')) {
            $secStmt = $pdo->prepare('SELECT id, title_ar FROM android_app_sections WHERE image_path = :path LIMIT 20');
            $secStmt->execute(['path' => $path]);
            foreach ($secStmt->fetchAll(PDO::FETCH_ASSOC) ?: [] as $row) {
                $usages[] = ['source' => 'قسم تطبيق', 'id' => (int) $row['id'], 'label' => (string) ($row['title_ar'] ?? '')];
            }
        }

        if ($this->database->hasTable('android_app_layouts')) {
            $escaped = str_replace('/', '\\/', $path);
            $lStmt = $pdo->prepare(
                "SELECT id, screen_key FROM android_app_layouts WHERE status IN ('draft','published') AND (LOCATE(:p1, layout_json) > 0 OR LOCATE(:p2, layout_json) > 0) LIMIT 20"
            );
            $lStmt->execute(['p1' => $path, 'p2' => $escaped]);
            foreach ($lStmt->fetchAll(PDO::FETCH_ASSOC) ?: [] as $row) {
                $usages[] = ['source' => 'مصمم التطبيق المرئي', 'id' => (int) $row['id'], 'label' => (string) ($row['screen_key'] ?? '')];
            }
        }

        return $usages;
    }

    /** حذف آمن محصور داخل uploads/android/ فقط مع منع اجتياز المسار. */
    private function safeDeleteAndroidUpload(string $relative): void
    {
        $clean = str_replace('\\', '/', trim($relative));
        if ($clean === '' || !str_starts_with($clean, 'uploads/android/') || str_contains($clean, '..') || str_contains($clean, "\0")) {
            return;
        }
        $allowedRoot = realpath(dirname(__DIR__) . '/uploads/android');
        $realFile = realpath(dirname(__DIR__) . '/' . $clean);
        if ($allowedRoot !== false && $realFile !== false && is_file($realFile)
            && str_starts_with($realFile, $allowedRoot . DIRECTORY_SEPARATOR)) {
            @unlink($realFile);
        }
    }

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
    private function presentElement(array $row, ?\DateTimeImmutable $now = null): array
    {
        if ($row === []) return [];
        $now ??= new \DateTimeImmutable('now');
        $row['id'] = (int) $row['id'];
        $row['is_visible'] = (int) ($row['is_visible'] ?? 0);
        $row['sort_order'] = (int) ($row['sort_order'] ?? 0);
        $elementType = (string) ($row['element_type'] ?? 'banner');

        $category = $this->normalizeCategory($row['category'] ?? null, $elementType);
        $placement = $this->normalizePlacement($row['placement'] ?? null, $category);
        $startsAt = $this->nullableDateTimeString($row['starts_at'] ?? null);
        $endsAt = $this->nullableDateTimeString($row['ends_at'] ?? null);

        $row['category'] = $category;
        $row['placement'] = $placement;
        $row['internal_note'] = (string) ($row['internal_note'] ?? '');
        $row['cta_text_ar'] = (string) ($row['cta_text_ar'] ?? '');
        $row['cta_text_en'] = (string) ($row['cta_text_en'] ?? '');
        $row['starts_at'] = $startsAt;
        $row['ends_at'] = $endsAt;
        $row['duration_ms'] = max(1000, min(15000, (int) ($row['duration_ms'] ?? 3500)));
        $row['scale_mode'] = $this->enumVal($row['scale_mode'] ?? 'cover', self::VALID_SCALE_MODES, 'cover');
        $row['focal_point'] = $this->enumVal($row['focal_point'] ?? 'center', self::VALID_FOCAL_POINTS, 'center');
        $row['show_logo'] = (int) ($row['show_logo'] ?? 1);
        $row['show_text'] = (int) ($row['show_text'] ?? 1);
        $row['show_loader'] = (int) ($row['show_loader'] ?? 1);
        $row['text_color'] = $this->color($row['text_color'] ?? '#FFFFFF', '#FFFFFF');
        $row['overlay_opacity'] = max(0, min(90, (int) ($row['overlay_opacity'] ?? 30)));
        $row['transition_type'] = $this->enumVal($row['transition_type'] ?? 'fade', self::VALID_TRANSITIONS, 'fade');
        $row['effective_status'] = $this->computeStatus($row['is_visible'] === 1, $startsAt, $endsAt, $now);
        return $row;
    }

    private function computeStatus(bool $visible, ?string $startsAt, ?string $endsAt, \DateTimeImmutable $now): string
    {
        if (!$visible) return 'hidden';
        if ($startsAt !== null) {
            $startDt = $this->parseDate($startsAt);
            if ($startDt !== null && $startDt > $now) return 'scheduled';
        }
        if ($endsAt !== null) {
            $endDt = $this->parseDate($endsAt);
            if ($endDt !== null && $endDt < $now) return 'expired';
        }
        return 'published';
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

        $category = $this->normalizeCategory($input['category'] ?? $existing['category'] ?? null, $type);
        $placement = $this->normalizePlacement($input['placement'] ?? $existing['placement'] ?? null, $category);

        $startsAt = array_key_exists('starts_at', $input)
            ? $this->normalizeDateTimeInput($input['starts_at'])
            : $this->nullableDateTimeString($existing['starts_at'] ?? null);
        $endsAt = array_key_exists('ends_at', $input)
            ? $this->normalizeDateTimeInput($input['ends_at'])
            : $this->nullableDateTimeString($existing['ends_at'] ?? null);

        if ($startsAt !== null && $endsAt !== null) {
            $s = $this->parseDate($startsAt);
            $e = $this->parseDate($endsAt);
            if ($s !== null && $e !== null && $e < $s) {
                Response::error('تاريخ انتهاء العرض يجب أن يكون بعد تاريخ البداية.', 'VALIDATION_ERROR', 422);
            }
        }

        $data = [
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
            'category' => $category,
            'placement' => $placement,
            'internal_note' => Security::optionalText($input['internal_note'] ?? $existing['internal_note'] ?? null, 300),
            'cta_text_ar' => Security::optionalText($input['cta_text_ar'] ?? $existing['cta_text_ar'] ?? null, 80),
            'cta_text_en' => Security::optionalText($input['cta_text_en'] ?? $existing['cta_text_en'] ?? null, 80),
            'starts_at' => $startsAt,
            'ends_at' => $endsAt,
            'duration_ms' => max(1000, min(15000, (int) ($input['duration_ms'] ?? $existing['duration_ms'] ?? 3500))),
            'scale_mode' => $this->enumVal($input['scale_mode'] ?? $existing['scale_mode'] ?? 'cover', self::VALID_SCALE_MODES, 'cover'),
            'focal_point' => $this->enumVal($input['focal_point'] ?? $existing['focal_point'] ?? 'center', self::VALID_FOCAL_POINTS, 'center'),
            'show_logo' => $this->bool($input['show_logo'] ?? $existing['show_logo'] ?? 1, 1),
            'show_text' => $this->bool($input['show_text'] ?? $existing['show_text'] ?? 1, 1),
            'show_loader' => $this->bool($input['show_loader'] ?? $existing['show_loader'] ?? 1, 1),
            'text_color' => $this->color($input['text_color'] ?? $existing['text_color'] ?? '#FFFFFF', '#FFFFFF'),
            'overlay_opacity' => max(0, min(90, (int) ($input['overlay_opacity'] ?? $existing['overlay_opacity'] ?? 30))),
            'transition_type' => $this->enumVal($input['transition_type'] ?? $existing['transition_type'] ?? 'fade', self::VALID_TRANSITIONS, 'fade'),
        ];

        // توافق تدريجي مع قواعد البيانات قبل تنفيذ الترحيل 20261228_24
        foreach (self::EXTENDED_COLUMNS as $col) {
            if (array_key_exists($col, $data) && !$this->hasExtCol($col)) {
                unset($data[$col]);
            }
        }
        return $data;
    }

    private function normalizeCategory(mixed $value, string $elementType): string
    {
        $cat = strtolower(trim((string) $value));
        if (in_array($cat, self::VALID_CATEGORIES, true)) {
            return $cat;
        }
        return $elementType === 'banner' ? 'hero_banner' : 'extra';
    }

    private function normalizePlacement(mixed $value, string $category): string
    {
        $p = strtolower(trim((string) $value));
        if (in_array($p, self::VALID_PLACEMENTS, true)) {
            return $p;
        }
        return match ($category) {
            'splash' => 'splash_fullscreen',
            'hero_banner' => 'home_hero',
            'home_ad' => 'home_after_search',
            'offer_campaign' => 'offers_section',
            default => 'general',
        };
    }

    private function enumVal(mixed $value, array $allowed, string $default): string
    {
        $v = strtolower(trim((string) $value));
        return in_array($v, $allowed, true) ? $v : $default;
    }

    private function color(mixed $value, string $default): string
    {
        $c = trim((string) $value);
        return preg_match('/^#[0-9a-fA-F]{3,8}$/', $c) === 1 ? $c : $default;
    }

    private function normalizeDateTimeInput(mixed $value): ?string
    {
        $raw = trim((string) $value);
        if ($raw === '') return null;
        $dt = $this->parseDate($raw);
        return $dt?->format('Y-m-d H:i:s');
    }

    private function nullableDateTimeString(mixed $value): ?string
    {
        $raw = trim((string) $value);
        if ($raw === '' || str_starts_with($raw, '0000-00-00')) return null;
        return $raw;
    }

    private function parseDate(string $raw): ?\DateTimeImmutable
    {
        try {
            $normalized = str_replace('T', ' ', trim($raw));
            return new \DateTimeImmutable($normalized);
        } catch (\Throwable) {
            return null;
        }
    }

    private function hasExtCol(string $column): bool
    {
        return $this->database->hasColumn('android_app_home_elements', $column);
    }

    private function link(mixed $value): string
    {
        $url = trim((string) $value);
        if ($url === '') return '';
        if (str_starts_with($url, '/') && !str_starts_with($url, '//')) return mb_substr($url, 0, 255);
        if (preg_match('#^https://#i', $url) === 1) return mb_substr($url, 0, 255);
        return '';
    }

    private function path(mixed $value): ?string
    {
        $path = Security::optionalText($value, 255);
        if ($path === '') return null;
        $clean = str_replace('\\', '/', $path);
        if (str_contains($clean, '..') || str_contains($clean, "\0")) return null;
        if (preg_match('#^uploads/[a-zA-Z0-9_./\-]+\.(jpg|jpeg|png|webp)$#i', $clean) === 1) {
            return $clean;
        }
        return null;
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
            category VARCHAR(32) NOT NULL DEFAULT 'hero_banner',
            placement VARCHAR(48) NOT NULL DEFAULT 'home_hero',
            title_ar VARCHAR(200) NOT NULL DEFAULT '',
            title_en VARCHAR(200) NOT NULL DEFAULT '',
            body_ar VARCHAR(600) NOT NULL DEFAULT '',
            body_en VARCHAR(600) NOT NULL DEFAULT '',
            internal_note VARCHAR(300) NOT NULL DEFAULT '',
            cta_text_ar VARCHAR(80) NOT NULL DEFAULT '',
            cta_text_en VARCHAR(80) NOT NULL DEFAULT '',
            image_path VARCHAR(255) NULL,
            link_url VARCHAR(255) NOT NULL DEFAULT '',
            link_target VARCHAR(64) NOT NULL DEFAULT '',
            starts_at DATETIME NULL DEFAULT NULL,
            ends_at DATETIME NULL DEFAULT NULL,
            duration_ms INT UNSIGNED NOT NULL DEFAULT 3500,
            scale_mode VARCHAR(24) NOT NULL DEFAULT 'cover',
            focal_point VARCHAR(24) NOT NULL DEFAULT 'center',
            show_logo TINYINT(1) NOT NULL DEFAULT 1,
            show_text TINYINT(1) NOT NULL DEFAULT 1,
            show_loader TINYINT(1) NOT NULL DEFAULT 1,
            text_color VARCHAR(20) NOT NULL DEFAULT '#FFFFFF',
            overlay_opacity TINYINT UNSIGNED NOT NULL DEFAULT 30,
            transition_type VARCHAR(24) NOT NULL DEFAULT 'fade',
            is_visible TINYINT(1) NOT NULL DEFAULT 1,
            sort_order SMALLINT NOT NULL DEFAULT 0,
            created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
            updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            KEY idx_ahe_visible_order (is_visible, sort_order),
            KEY idx_ahe_category_schedule (category, is_visible, sort_order, starts_at, ends_at)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci");
    }

    private function assertManage(array $actor): void
    {
        if (!in_array('manage_android_app', $actor['permissions'] ?? [], true)
            && !in_array('manage_settings', $actor['permissions'] ?? [], true)
            && !in_array('super_admin', $actor['roles'] ?? [], true)) {
            Response::error('لا تملك صلاحية إدارة صور وأقسام تطبيق Android.', 'FORBIDDEN', 403);
        }
    }
}
