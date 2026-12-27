<?php
declare(strict_types=1);

namespace App\Includes;

use App\Classes\Database;
use PDO;

/**
 * خدمة مصمم التطبيق المرئي بالسحب والإفلات (Visual App Builder).
 * تدير دورة حياة: المسودة -> المعاينة -> النشر -> الأرشيف والتراجع،
 * وتفصل العرض الديناميكي عن منطق الحجز والدفع والمصادقة المحمي برمجيًا.
 */
final class AndroidVisualBuilderService
{
    public const SCHEMA_VERSION = 1;
    private const MAX_ELEMENTS_PER_SCREEN = 60;
    private const MAX_LAYOUT_BYTES = 262144; // 256 KB

    /** كتالوج الشاشات الفعلية المكتشفة في تطبيق Android (app/src/main/java/com/example/ui/screens/). */
    private const SCREENS = [
        [
            'key' => 'home',
            'title_ar' => 'الصفحة الرئيسية',
            'title_en' => 'Home',
            'android_screen' => 'HomeSearchScreen.kt',
            'edit_mode' => 'hybrid_dynamic',
            'core_locked_note' => 'نموذج البحث والنتائج مرتبط بالخادم؛ يمكن تصميم البنرات والعروض والعناوين والأزرار والترتيب الديناميكي بحرية.',
        ],
        [
            'key' => 'login',
            'title_ar' => 'تسجيل الدخول',
            'title_en' => 'Login',
            'android_screen' => 'AuthScreens.kt',
            'edit_mode' => 'hybrid_dynamic',
            'core_locked_note' => 'التحقق من كلمة المرور وOTP والجلسات محمي برمجيًا؛ يمكن تعديل الشعار والترحيب والرسائل الإرشادية.',
        ],
        [
            'key' => 'register',
            'title_ar' => 'إنشاء الحساب',
            'title_en' => 'Register',
            'android_screen' => 'AuthScreens.kt',
            'edit_mode' => 'hybrid_dynamic',
            'core_locked_note' => 'حقول التسجيل وسياسة كلمة المرور تُقرأ من إعدادات التسجيل؛ يمكن تعديل العنوان والمقدمة والملاحظات.',
        ],
        [
            'key' => 'search',
            'title_ar' => 'البحث عن الرحلات',
            'title_en' => 'Trip Search',
            'android_screen' => 'HomeSearchScreen.kt',
            'edit_mode' => 'hybrid_dynamic',
            'core_locked_note' => 'استعلام الرحلات محمي عبر API؛ يمكن إضافة بطاقات عروض ووجهات ومعلومات مساعدة.',
        ],
        [
            'key' => 'trip_results',
            'title_ar' => 'نتائج البحث',
            'title_en' => 'Trip Results',
            'android_screen' => 'TripResultsScreen.kt',
            'edit_mode' => 'hybrid_dynamic',
            'core_locked_note' => 'الأسعار والتوفر تأتي من الخادم مباشرة؛ يمكن تعديل البنرات الإعلانية والعناصر التوجيهية.',
        ],
        [
            'key' => 'trip_details',
            'title_ar' => 'تفاصيل الرحلة',
            'title_en' => 'Trip Details',
            'android_screen' => 'TripDetailsScreen.kt',
            'edit_mode' => 'hybrid_dynamic',
            'core_locked_note' => 'بيانات الرحلة والسياسات تأتي من API؛ يمكن إضافة إشعارات أو بطاقات معلومات داعمة.',
        ],
        [
            'key' => 'seat_selection',
            'title_ar' => 'اختيار المقاعد',
            'title_en' => 'Seat Selection',
            'android_screen' => 'SeatSelectionScreen.kt',
            'edit_mode' => 'core_protected',
            'core_locked_note' => 'منطق توافر المقاعد ومنع الحجز المزدوج محمي بالكامل في الكود والخادم؛ التعديل هنا يقتصر على رسائل الإرشاد والبنر.',
        ],
        [
            'key' => 'booking_review',
            'title_ar' => 'تأكيد الحجز والدفع',
            'title_en' => 'Booking Review & Payment',
            'android_screen' => 'BookingReviewPaymentScreen.kt',
            'edit_mode' => 'core_protected',
            'core_locked_note' => 'الحسابات المالية والدفع والعمولات والأرصدة محمية بالكامل ولا يمكن تغييرها من المصمم المرئي.',
        ],
        [
            'key' => 'tickets',
            'title_ar' => 'التذاكر',
            'title_en' => 'Tickets',
            'android_screen' => 'TicketsScreens.kt',
            'edit_mode' => 'hybrid_dynamic',
            'core_locked_note' => 'رمز QR ورقم التذكرة يأتيان من الخادم؛ يمكن إضافة إرشادات الصعود والرسائل التنبيهية.',
        ],
        [
            'key' => 'bookings',
            'title_ar' => 'حجوزاتي',
            'title_en' => 'My Bookings',
            'android_screen' => 'BookingsScreens.kt',
            'edit_mode' => 'hybrid_dynamic',
            'core_locked_note' => 'حالات الحجز والإلغاء محمية عبر API؛ يمكن إضافة بطاقات دعم أو إشعارات.',
        ],
        [
            'key' => 'profile',
            'title_ar' => 'الملف الشخصي',
            'title_en' => 'Profile',
            'android_screen' => 'AccountScreens.kt',
            'edit_mode' => 'hybrid_dynamic',
            'core_locked_note' => 'تعديل بيانات الحساب والصورة محمي بالمصادقة؛ يمكن إضافة بطاقات تعريفية أو روابط دعم.',
        ],
        [
            'key' => 'settings',
            'title_ar' => 'الإعدادات',
            'title_en' => 'Settings',
            'android_screen' => 'SettingsScreen.kt',
            'edit_mode' => 'hybrid_dynamic',
            'core_locked_note' => 'اللغة والمظهر والمنطقة الزمنية تدعمها الشاشة الأصلية؛ يمكن إضافة معلومات تواصل أو إشعارات.',
        ],
    ];

    /** مكتبة العناصر المدعومة مع تصنيف واضح لمستوى التطبيق (عن بُعد مقابل يتطلب APK). */
    private const ELEMENT_CATALOG = [
        ['type' => 'logo', 'label_ar' => 'الشعار', 'group' => 'الهوية', 'icon' => 'bi-badge-tm', 'supports_remote' => true],
        ['type' => 'image', 'label_ar' => 'صورة', 'group' => 'الوسائط', 'icon' => 'bi-image', 'supports_remote' => true],
        ['type' => 'banner', 'label_ar' => 'بنر ترويجي', 'group' => 'الوسائط', 'icon' => 'bi-card-image', 'supports_remote' => true],
        ['type' => 'heading', 'label_ar' => 'عنوان رئيسي', 'group' => 'النصوص', 'icon' => 'bi-type-h2', 'supports_remote' => true],
        ['type' => 'text', 'label_ar' => 'نص توضيحي', 'group' => 'النصوص', 'icon' => 'bi-text-paragraph', 'supports_remote' => true],
        ['type' => 'button', 'label_ar' => 'زر إجراء', 'group' => 'التفاعل', 'icon' => 'bi-hand-index', 'supports_remote' => true],
        ['type' => 'search_field', 'label_ar' => 'حقل بحث', 'group' => 'النماذج', 'icon' => 'bi-search', 'supports_remote' => true],
        ['type' => 'input_field', 'label_ar' => 'حقل إدخال إرشادي', 'group' => 'النماذج', 'icon' => 'bi-input-cursor-text', 'supports_remote' => false],
        ['type' => 'card', 'label_ar' => 'بطاقة عامة', 'group' => 'البطاقات', 'icon' => 'bi-card-text', 'supports_remote' => true],
        ['type' => 'company_card', 'label_ar' => 'بطاقة شركة نقل', 'group' => 'البيانات', 'icon' => 'bi-bus-front', 'supports_remote' => true],
        ['type' => 'trip_card', 'label_ar' => 'بطاقة رحلة', 'group' => 'البيانات', 'icon' => 'bi-signpost-split', 'supports_remote' => true],
        ['type' => 'destination_card', 'label_ar' => 'بطاقة وجهة', 'group' => 'البيانات', 'icon' => 'bi-geo-alt', 'supports_remote' => true],
        ['type' => 'offer_card', 'label_ar' => 'بطاقة عرض', 'group' => 'العروض', 'icon' => 'bi-tags', 'supports_remote' => true],
        ['type' => 'announcement', 'label_ar' => 'إعلان / تنبيه', 'group' => 'العروض', 'icon' => 'bi-megaphone', 'supports_remote' => true],
        ['type' => 'icon', 'label_ar' => 'أيقونة', 'group' => 'العناصر', 'icon' => 'bi-stars', 'supports_remote' => true],
        ['type' => 'list', 'label_ar' => 'قائمة عناصر', 'group' => 'العناصر', 'icon' => 'bi-list-ul', 'supports_remote' => true],
        ['type' => 'bottom_nav', 'label_ar' => 'شريط التنقل السفلي', 'group' => 'التخطيط', 'icon' => 'bi-layout-bottom', 'supports_remote' => false],
        ['type' => 'divider', 'label_ar' => 'فاصل أفقي', 'group' => 'التخطيط', 'icon' => 'bi-hr', 'supports_remote' => true],
        ['type' => 'background', 'label_ar' => 'خلفية قسم', 'group' => 'التخطيط', 'icon' => 'bi-palette', 'supports_remote' => true],
        ['type' => 'section', 'label_ar' => 'قسم محتوى', 'group' => 'التخطيط', 'icon' => 'bi-grid', 'supports_remote' => true],
        ['type' => 'info_box', 'label_ar' => 'بطاقة معلومات', 'group' => 'النصوص', 'icon' => 'bi-info-square', 'supports_remote' => true],
    ];

    /** الإجراءات الداخلية الآمنة المسموح بربطها بالأزرار فقط (تمنع تنفيذ سكربت أو تغيير منطق مالي). */
    private const SAFE_ACTIONS = [
        'none', 'home', 'trips', 'search', 'bookings', 'tickets',
        'saved_passengers', 'profile', 'settings', 'notifications',
        'security', 'support', 'about', 'faq', 'privacy', 'terms',
        'external_url',
    ];

    public function __construct(private Database $database)
    {
        $this->ensureTable();
    }

    /** @return array<string, mixed> */
    public function getWorkspace(array $actor, string $screenKey = 'home'): array
    {
        $this->assertPermission($actor);
        $screenKey = $this->normalizeScreenKey($screenKey);
        $draft = $this->latestRow($screenKey, 'draft');
        $published = $this->latestRow($screenKey, 'published');
        $history = $this->listHistory($screenKey, 25);
        $defaultElements = $this->defaultLayoutForScreen($screenKey);

        return [
            'screen_key' => $screenKey,
            'schema_version' => self::SCHEMA_VERSION,
            'screens' => self::SCREENS,
            'element_catalog' => self::ELEMENT_CATALOG,
            'safe_actions' => self::SAFE_ACTIONS,
            'draft' => $draft ? $this->formatRow($draft) : [
                'id' => null,
                'screen_key' => $screenKey,
                'version_number' => 0,
                'status' => 'draft',
                'min_app_version' => '1.0',
                'schema_version' => self::SCHEMA_VERSION,
                'change_note' => '',
                'elements' => $published ? $this->decodeElements($published['layout_json']) : $defaultElements,
            ],
            'has_unsaved_draft' => $draft !== null,
            'base_published_version' => $published ? (int) $published['version_number'] : 0,
            'published' => $published ? $this->formatRow($published) : null,
            'history' => $history,
        ];
    }

    /** @return array<string, mixed> */
    public function saveDraft(array $actor, array $input): array
    {
        $this->assertPermission($actor);
        $screenKey = $this->normalizeScreenKey((string) ($input['screen_key'] ?? 'home'));
        $elements = $this->sanitizeElements($input['elements'] ?? []);
        $minAppVersion = $this->sanitizeVersion((string) ($input['min_app_version'] ?? '1.0'));
        $changeNote = Security::optionalText((string) ($input['change_note'] ?? ''), 280);
        $json = $this->encodeAndAssertLayoutSize($elements);

        $pdo = $this->database->pdo();
        $existing = $this->latestRow($screenKey, 'draft');
        $oldElements = $existing ? $this->decodeElements($existing['layout_json']) : null;
        $nextVersion = $this->nextVersionNumber($screenKey);

        if ($existing) {
            $stmt = $pdo->prepare(
                'UPDATE android_app_layouts
                 SET layout_json = :layout_json, min_app_version = :min_app_version, schema_version = :schema_version,
                     change_note = :change_note, created_by = :created_by, updated_at = NOW()
                 WHERE id = :id'
            );
            $stmt->execute([
                'layout_json' => $json,
                'min_app_version' => $minAppVersion,
                'schema_version' => self::SCHEMA_VERSION,
                'change_note' => $changeNote,
                'created_by' => (int) ($actor['id'] ?? 0) ?: null,
                'id' => (int) $existing['id'],
            ]);
            $id = (int) $existing['id'];
        } else {
            $stmt = $pdo->prepare(
                "INSERT INTO android_app_layouts (screen_key, version_number, status, layout_json, min_app_version, schema_version, change_note, created_by)
                 VALUES (:screen_key, :version_number, 'draft', :layout_json, :min_app_version, :schema_version, :change_note, :created_by)"
            );
            $stmt->execute([
                'screen_key' => $screenKey,
                'version_number' => $nextVersion,
                'layout_json' => $json,
                'min_app_version' => $minAppVersion,
                'schema_version' => self::SCHEMA_VERSION,
                'change_note' => $changeNote,
                'created_by' => (int) ($actor['id'] ?? 0) ?: null,
            ]);
            $id = (int) $pdo->lastInsertId();
        }

        (new AuditLogger($this->database))->log(
            (int) ($actor['id'] ?? 0) ?: null,
            null,
            'android_layout_draft_saved',
            'android_app_layouts',
            $id,
            $oldElements === null ? null : ['screen_key' => $screenKey, 'element_count' => count($oldElements)],
            ['screen_key' => $screenKey, 'element_count' => count($elements), 'change_note' => $changeNote, 'result' => 'success']
        );

        return $this->formatRow($this->rowById($id));
    }

    /** @return array<string, mixed> */
    public function publish(array $actor, array $input): array
    {
        $this->assertPermission($actor);
        $screenKey = $this->normalizeScreenKey((string) ($input['screen_key'] ?? 'home'));
        $changeNote = Security::optionalText((string) ($input['change_note'] ?? ''), 280);

        if (isset($input['elements']) && is_array($input['elements'])) {
            $elements = $this->sanitizeElements($input['elements']);
            $minAppVersion = $this->sanitizeVersion((string) ($input['min_app_version'] ?? '1.0'));
        } else {
            $draft = $this->latestRow($screenKey, 'draft');
            if (!$draft) {
                Response::error('لا توجد مسودة محفوظة لنشرها لهذه الشاشة.', 'NOT_FOUND', 404);
            }
            $elements = $this->decodeElements($draft['layout_json']);
            $minAppVersion = $this->sanitizeVersion((string) ($draft['min_app_version'] ?? '1.0'));
        }

        if (count($elements) === 0) {
            Response::error('لا يمكن نشر تصميم فارغ بدون عناصر.', 'VALIDATION_ERROR', 422);
        }

        $json = $this->encodeAndAssertLayoutSize($elements);
        $pdo = $this->database->pdo();
        $prevPublished = $this->latestRow($screenKey, 'published');
        $prevDraft = $this->latestRow($screenKey, 'draft');
        $nextVersion = $this->nextVersionNumber($screenKey);
        $actorId = (int) ($actor['id'] ?? 0) ?: null;
        $revisionBumped = false;

        $pdo->beginTransaction();
        try {
            if ($prevPublished) {
                $pdo->prepare("UPDATE android_app_layouts SET status = 'archived' WHERE screen_key = :screen_key AND status = 'published'")
                    ->execute(['screen_key' => $screenKey]);
            }
            // Archive any stale draft rows so reloading the editor shows the newly published version
            // instead of an outdated draft (history is preserved; nothing is deleted).
            if ($prevDraft) {
                $pdo->prepare("UPDATE android_app_layouts SET status = 'archived' WHERE screen_key = :screen_key AND status = 'draft'")
                    ->execute(['screen_key' => $screenKey]);
            }
            $stmt = $pdo->prepare(
                "INSERT INTO android_app_layouts
                    (screen_key, version_number, status, layout_json, min_app_version, schema_version, change_note, created_by, published_by, published_at)
                 VALUES (:screen_key, :version_number, 'published', :layout_json, :min_app_version, :schema_version, :change_note, :created_by, :published_by, NOW())"
            );
            $stmt->execute([
                'screen_key' => $screenKey,
                'version_number' => $nextVersion,
                'layout_json' => $json,
                'min_app_version' => $minAppVersion,
                'schema_version' => self::SCHEMA_VERSION,
                'change_note' => $changeNote ?: ('نشر النسخة #' . $nextVersion),
                'created_by' => $actorId,
                'published_by' => $actorId,
            ]);
            $newId = (int) $pdo->lastInsertId();
            $revisionBumped = $this->bumpAppConfigRevision($pdo);
            $pdo->commit();
        } catch (\Throwable $ex) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            throw $ex;
        }

        (new AuditLogger($this->database))->log(
            $actorId,
            null,
            'android_layout_published',
            'android_app_layouts',
            $newId,
            $prevPublished ? ['version_number' => (int) $prevPublished['version_number'], 'screen_key' => $screenKey] : null,
            [
                'version_number' => $nextVersion,
                'screen_key' => $screenKey,
                'element_count' => count($elements),
                'min_app_version' => $minAppVersion,
                'change_note' => $changeNote,
                'config_revision_bumped' => $revisionBumped,
                'archived_draft_count' => $prevDraft ? 1 : 0,
                'result' => 'success',
            ]
        );

        $formatted = $this->formatRow($this->rowById($newId));
        $formatted['config_revision_bumped'] = $revisionBumped;
        return $formatted;
    }

    /** @return array<string, mixed> */
    public function rollback(array $actor, int $layoutId, string $reason = ''): array
    {
        $this->assertPermission($actor);
        if ($layoutId < 1) {
            Response::error('معرّف الإصدار غير صالح.', 'VALIDATION_ERROR', 422);
        }
        $target = $this->rowById($layoutId);
        if (!$target) {
            Response::error('إصدار التصميم المطلوب غير موجود.', 'NOT_FOUND', 404);
        }
        $screenKey = (string) $target['screen_key'];
        $elements = $this->decodeElements((string) $target['layout_json']);
        $this->encodeAndAssertLayoutSize($elements);
        $cleanReason = Security::optionalText($reason, 280) ?: ('استعادة النسخة #' . (int) $target['version_number']);

        $published = $this->publish($actor, [
            'screen_key' => $screenKey,
            'elements' => $elements,
            'min_app_version' => (string) ($target['min_app_version'] ?? '1.0'),
            'change_note' => $cleanReason,
        ]);

        (new AuditLogger($this->database))->log(
            (int) ($actor['id'] ?? 0) ?: null,
            null,
            'android_layout_rolled_back',
            'android_app_layouts',
            (int) ($published['id'] ?? 0),
            ['restored_from_id' => $layoutId, 'restored_from_version' => (int) $target['version_number']],
            ['new_version' => (int) ($published['version_number'] ?? 0), 'screen_key' => $screenKey, '_reason' => $cleanReason, 'result' => 'success']
        );

        return $published;
    }

    /**
     * يُرجع التصاميم المنشورة فقط لتطبيق Android (لا يُعيد المسودات إطلاقًا).
     *
     * @return list<array<string, mixed>>
     */
    public function publishedLayouts(?string $screenKey = null): array
    {
        $pdo = $this->database->pdo();
        if ($screenKey !== null && trim($screenKey) !== '') {
            $normalized = $this->normalizeScreenKey($screenKey);
            $stmt = $pdo->prepare(
                "SELECT * FROM android_app_layouts WHERE screen_key = :screen_key AND status = 'published' ORDER BY version_number DESC, id DESC LIMIT 1"
            );
            $stmt->execute(['screen_key' => $normalized]);
            $rows = $stmt->fetchAll(PDO::FETCH_ASSOC);
        } else {
            $rows = $pdo->query(
                "SELECT l.* FROM android_app_layouts l
                 INNER JOIN (
                    SELECT screen_key, MAX(version_number) AS max_ver
                    FROM android_app_layouts
                    WHERE status = 'published'
                    GROUP BY screen_key
                 ) latest ON latest.screen_key = l.screen_key AND latest.max_ver = l.version_number
                 WHERE l.status = 'published'
                 ORDER BY l.screen_key ASC"
            )->fetchAll(PDO::FETCH_ASSOC);
        }
        return array_map(fn (array $row): array => $this->formatRow($row), $rows ?: []);
    }

    /** @return list<array<string, mixed>> */
    private function listHistory(string $screenKey, int $limit): array
    {
        $limit = max(1, min(100, $limit));
        $stmt = $this->database->pdo()->prepare(
            "SELECT id, screen_key, version_number, status, min_app_version, schema_version, change_note, created_by, published_by, published_at, created_at, updated_at, layout_json
             FROM android_app_layouts
             WHERE screen_key = :screen_key
             ORDER BY id DESC LIMIT {$limit}"
        );
        $stmt->execute(['screen_key' => $screenKey]);
        $rows = $stmt->fetchAll(PDO::FETCH_ASSOC) ?: [];
        return array_map(static function (array $row): array {
            $decoded = json_decode((string) ($row['layout_json'] ?? '[]'), true);
            return [
                'id' => (int) $row['id'],
                'screen_key' => (string) $row['screen_key'],
                'version_number' => (int) $row['version_number'],
                'status' => (string) $row['status'],
                'min_app_version' => (string) $row['min_app_version'],
                'schema_version' => (int) $row['schema_version'],
                'change_note' => (string) ($row['change_note'] ?? ''),
                'element_count' => is_array($decoded) ? count($decoded) : 0,
                'created_by' => $row['created_by'] === null ? null : (int) $row['created_by'],
                'published_by' => $row['published_by'] === null ? null : (int) $row['published_by'],
                'published_at' => $row['published_at'],
                'created_at' => $row['created_at'],
                'updated_at' => $row['updated_at'],
            ];
        }, $rows);
    }

    /** @param mixed $raw @return list<array<string, mixed>> */
    private function sanitizeElements(mixed $raw): array
    {
        if (!is_array($raw)) {
            Response::error('قائمة عناصر التصميم غير صالحة.', 'VALIDATION_ERROR', 422);
        }
        if (count($raw) > self::MAX_ELEMENTS_PER_SCREEN) {
            Response::error('تجاوزت الحد الأقصى للعناصر في الشاشة (' . self::MAX_ELEMENTS_PER_SCREEN . ').', 'VALIDATION_ERROR', 422);
        }

        $allowedTypes = array_column(self::ELEMENT_CATALOG, 'type');
        $clean = [];
        foreach (array_values($raw) as $index => $item) {
            if (!is_array($item)) {
                continue;
            }
            $type = strtolower(trim((string) ($item['type'] ?? '')));
            if (!in_array($type, $allowedTypes, true)) {
                Response::error('نوع العنصر غير مدعوم: ' . $type, 'VALIDATION_ERROR', 422);
            }
            $id = preg_replace('/[^a-zA-Z0-9_-]/', '', (string) ($item['id'] ?? 'el_' . ($index + 1)));
            if ($id === '') {
                $id = 'el_' . ($index + 1);
            }
            $props = is_array($item['props'] ?? null) ? $item['props'] : [];
            $action = strtolower(trim((string) ($props['action'] ?? 'none')));
            if (!in_array($action, self::SAFE_ACTIONS, true)) {
                $action = 'none';
            }
            $align = strtolower(trim((string) ($props['align'] ?? 'start')));
            if (!in_array($align, ['start', 'center', 'end'], true)) {
                $align = 'start';
            }
            $weight = strtolower(trim((string) ($props['font_weight'] ?? 'normal')));
            if (!in_array($weight, ['normal', 'medium', 'semibold', 'bold'], true)) {
                $weight = 'normal';
            }
            $fit = strtolower(trim((string) ($props['image_fit'] ?? 'cover')));
            if (!in_array($fit, ['cover', 'contain', 'fill'], true)) {
                $fit = 'cover';
            }
            $shape = strtolower(trim((string) ($props['button_shape'] ?? 'rounded')));
            if (!in_array($shape, ['rounded', 'pill', 'outline', 'square'], true)) {
                $shape = 'rounded';
            }
            $dataSource = strtolower(trim((string) ($props['data_source'] ?? 'static')));
            if (!in_array($dataSource, ['static', 'upcoming_trips', 'companies', 'offers', 'destinations'], true)) {
                $dataSource = 'static';
            }

            $clean[] = [
                'id' => substr($id, 0, 64),
                'type' => $type,
                'sort_order' => $index,
                'is_visible' => !isset($item['is_visible']) || filter_var($item['is_visible'], FILTER_VALIDATE_BOOLEAN, FILTER_NULL_ON_FAILURE) !== false,
                'props' => [
                    'title_ar' => $this->plainText($props['title_ar'] ?? '', 200),
                    'title_en' => $this->plainText($props['title_en'] ?? '', 200),
                    'body_ar' => $this->plainText($props['body_ar'] ?? '', 600),
                    'body_en' => $this->plainText($props['body_en'] ?? '', 600),
                    'font_size' => $this->clampInt($props['font_size'] ?? 15, 11, 36),
                    'font_weight' => $weight,
                    'align' => $align,
                    'text_color' => $this->safeColor($props['text_color'] ?? '#0F172A', '#0F172A'),
                    'bg_color' => $this->safeColor($props['bg_color'] ?? '#FFFFFF', '#FFFFFF'),
                    'border_color' => $this->safeColor($props['border_color'] ?? '#E2E8F0', '#E2E8F0'),
                    'border_width' => $this->clampInt($props['border_width'] ?? 0, 0, 6),
                    'corner_radius' => $this->clampInt($props['corner_radius'] ?? 16, 0, 40),
                    'padding_dp' => $this->clampInt($props['padding_dp'] ?? 16, 0, 48),
                    'margin_bottom_dp' => $this->clampInt($props['margin_bottom_dp'] ?? 12, 0, 48),
                    'width_percent' => $this->clampInt($props['width_percent'] ?? 100, 25, 100),
                    'height_dp' => $this->clampInt($props['height_dp'] ?? 0, 0, 420),
                    'aspect_ratio' => $this->plainText($props['aspect_ratio'] ?? '16:9', 12),
                    'image_url' => $this->safeMediaUrl((string) ($props['image_url'] ?? '')),
                    'image_fit' => $fit,
                    'alt_text' => $this->plainText($props['alt_text'] ?? '', 180),
                    'icon' => preg_replace('/[^a-z0-9_-]/', '', strtolower((string) ($props['icon'] ?? 'info'))) ?: 'info',
                    'button_shape' => $shape,
                    'action' => $action,
                    'action_url' => $action === 'external_url' ? $this->safeHttpsUrl((string) ($props['action_url'] ?? '')) : '',
                    'data_source' => $dataSource,
                ],
            ];
        }
        return $clean;
    }

    private function safeColor(mixed $raw, string $fallback): string
    {
        $val = trim((string) $raw);
        return preg_match('/^#[0-9a-fA-F]{6}$/', $val) === 1 ? strtoupper($val) : $fallback;
    }

    private function safeMediaUrl(string $raw): string
    {
        $val = trim($raw);
        if ($val === '') {
            return '';
        }
        if (preg_match('#^uploads/[a-zA-Z0-9_/-]+\.(jpg|jpeg|png|webp)$#', $val) === 1) {
            return $val;
        }
        return $this->safeHttpsUrl($val);
    }

    private function safeHttpsUrl(string $raw): string
    {
        $val = trim($raw);
        if ($val === '') {
            return '';
        }
        $parts = parse_url($val);
        if (!is_array($parts) || strtolower((string) ($parts['scheme'] ?? '')) !== 'https' || empty($parts['host'])) {
            return '';
        }
        return substr($val, 0, 500);
    }

    private function plainText(mixed $value, int $max): string
    {
        $text = strip_tags(trim((string) ($value ?? '')));
        return function_exists('mb_substr') ? mb_substr($text, 0, $max) : substr($text, 0, $max);
    }

    private function clampInt(mixed $value, int $min, int $max): int
    {
        $n = (int) $value;
        return max($min, min($max, $n));
    }

    private function normalizeScreenKey(string $raw): string
    {
        $key = strtolower(trim($raw));
        $allowed = array_column(self::SCREENS, 'key');
        if (!in_array($key, $allowed, true)) {
            Response::error('مفتاح الشاشة غير مدعوم في المصمم المرئي.', 'VALIDATION_ERROR', 422);
        }
        return $key;
    }

    private function sanitizeVersion(string $raw): string
    {
        $clean = preg_replace('/[^0-9.]/', '', trim($raw));
        return ($clean !== '' && strlen($clean) <= 24) ? $clean : '1.0';
    }

    /** @return array<string, mixed>|null */
    private function latestRow(string $screenKey, string $status): ?array
    {
        $stmt = $this->database->pdo()->prepare(
            'SELECT * FROM android_app_layouts WHERE screen_key = :screen_key AND status = :status ORDER BY version_number DESC, id DESC LIMIT 1'
        );
        $stmt->execute(['screen_key' => $screenKey, 'status' => $status]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        return is_array($row) ? $row : null;
    }

    /** @return array<string, mixed>|null */
    private function rowById(int $id): ?array
    {
        $stmt = $this->database->pdo()->prepare('SELECT * FROM android_app_layouts WHERE id = :id LIMIT 1');
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        return is_array($row) ? $row : null;
    }

    private function nextVersionNumber(string $screenKey): int
    {
        $stmt = $this->database->pdo()->prepare('SELECT COALESCE(MAX(version_number), 0) FROM android_app_layouts WHERE screen_key = :screen_key');
        $stmt->execute(['screen_key' => $screenKey]);
        return ((int) $stmt->fetchColumn()) + 1;
    }

    /**
     * Unified UTF-8 byte-size validation enforced identically across draft save, publish, and rollback.
     *
     * @param list<array<string, mixed>> $elements
     */
    private function encodeAndAssertLayoutSize(array $elements): string
    {
        $json = json_encode($elements, JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR);
        if (strlen($json) > self::MAX_LAYOUT_BYTES) {
            Response::error('حجم بيانات التصميم يتجاوز الحد الأقصى المسموح (256 كيلوبايت).', 'PAYLOAD_TOO_LARGE', 422);
        }
        return $json;
    }

    private function bumpAppConfigRevision(PDO $pdo): bool
    {
        $stmt = $pdo->query("SHOW COLUMNS FROM android_app_settings LIKE 'config_revision'");
        if ($stmt && $stmt->fetch()) {
            $pdo->exec('UPDATE android_app_settings SET config_revision = config_revision + 1, last_config_updated_at = NOW() WHERE id = 1');
            return true;
        }
        return false;
    }

    /** @return list<array<string, mixed>> */
    private function decodeElements(string $json): array
    {
        $decoded = json_decode($json, true);
        return is_array($decoded) ? $decoded : [];
    }

    /** @param array<string, mixed>|null $row @return array<string, mixed> */
    private function formatRow(?array $row): array
    {
        if (!$row) {
            return [];
        }
        return [
            'id' => (int) $row['id'],
            'screen_key' => (string) $row['screen_key'],
            'version_number' => (int) $row['version_number'],
            'status' => (string) $row['status'],
            'min_app_version' => (string) ($row['min_app_version'] ?? '1.0'),
            'schema_version' => (int) ($row['schema_version'] ?? self::SCHEMA_VERSION),
            'change_note' => (string) ($row['change_note'] ?? ''),
            'elements' => $this->decodeElements((string) ($row['layout_json'] ?? '[]')),
            'published_at' => $row['published_at'] ?? null,
            'created_at' => $row['created_at'] ?? null,
            'updated_at' => $row['updated_at'] ?? null,
        ];
    }

    /** @return list<array<string, mixed>> */
    private function defaultLayoutForScreen(string $screenKey): array
    {
        if ($screenKey === 'home') {
            return [
                [
                    'id' => 'welcome_announcement',
                    'type' => 'announcement',
                    'sort_order' => 0,
                    'is_visible' => true,
                    'props' => [
                        'title_ar' => 'مرحبًا بك في هيا نسافر',
                        'title_en' => 'Welcome to Hayya Nsaffer',
                        'body_ar' => 'احجز رحلتك بسهولة بين المدن مع أفضل شركات النقل.',
                        'body_en' => 'Book intercity bus trips with trusted operators.',
                        'font_size' => 15,
                        'font_weight' => 'bold',
                        'align' => 'start',
                        'text_color' => '#FFFFFF',
                        'bg_color' => '#0B2D5D',
                        'border_color' => '#0B2D5D',
                        'border_width' => 0,
                        'corner_radius' => 18,
                        'padding_dp' => 16,
                        'margin_bottom_dp' => 12,
                        'width_percent' => 100,
                        'height_dp' => 0,
                        'aspect_ratio' => '16:9',
                        'image_url' => '',
                        'image_fit' => 'cover',
                        'alt_text' => '',
                        'icon' => 'megaphone',
                        'button_shape' => 'rounded',
                        'action' => 'trips',
                        'action_url' => '',
                        'data_source' => 'static',
                    ],
                ],
            ];
        }
        return [];
    }

    private function assertPermission(array $actor): void
    {
        $roles = $actor['roles'] ?? [];
        $perms = $actor['permissions'] ?? [];
        if (in_array('super_admin', $roles, true) || in_array('manage_android_app', $perms, true)) {
            return;
        }
        Response::error('لا تملك صلاحية إدارة مصمم التطبيق المرئي.', 'FORBIDDEN', 403);
    }

    private function ensureTable(): void
    {
        $this->database->pdo()->exec("CREATE TABLE IF NOT EXISTS android_app_layouts (
            id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
            screen_key VARCHAR(64) NOT NULL,
            version_number INT UNSIGNED NOT NULL DEFAULT 1,
            status ENUM('draft', 'published', 'archived') NOT NULL DEFAULT 'draft',
            layout_json LONGTEXT NOT NULL,
            min_app_version VARCHAR(32) NOT NULL DEFAULT '1.0',
            schema_version SMALLINT UNSIGNED NOT NULL DEFAULT 1,
            change_note VARCHAR(300) NOT NULL DEFAULT '',
            created_by BIGINT UNSIGNED NULL,
            published_by BIGINT UNSIGNED NULL,
            published_at DATETIME NULL,
            created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
            updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            PRIMARY KEY (id),
            INDEX idx_android_layouts_screen_status (screen_key, status),
            INDEX idx_android_layouts_screen_version (screen_key, version_number),
            INDEX idx_android_layouts_published_at (published_at)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci");
    }
}
