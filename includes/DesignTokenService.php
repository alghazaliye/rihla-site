<?php

declare(strict_types=1);

namespace App\Includes;

use App\Classes\Database;

/**
 * خدمة نظام التصميم الموحّد (Design System / Design Tokens).
 *
 * تُدار من مركز التحكم «تحرير تصميم الموقع بالكامل» داخل إدارة المحتوى، وتدعم:
 *  - تخصيص مستقل لكل واجهة (الموقع العام، لوحة الإدارة، لوحة الوكيل، لوحة الشركة، واجهة العميل).
 *  - دورة عمل آمنة: مسودة → معاينة → نشر، مع الاحتفاظ بالإصدارات والرجوع لأي نسخة.
 *  - سجل تدقيق كامل في جدول audit_logs (من عدّل، ماذا، متى، القيم قبل/بعد، من نشر).
 *  - تحقق صلاحيات على الخادم عبر أذونات cms.design.manage / cms.design.publish.
 *
 * مبدأ الأمان: أي خطأ في القراءة/التحليل يعيد القيم الافتراضية ولا يُسقط الصفحة إطلاقاً.
 */
final class DesignTokenService
{
    public const SURFACES = ['public', 'admin', 'agent', 'company', 'customer'];

    /** @var array<string, string> */
    public const SURFACE_LABELS = [
        'public' => 'الموقع العام',
        'admin' => 'لوحة الإدارة',
        'agent' => 'لوحة الوكيل',
        'company' => 'لوحة شركة النقل',
        'customer' => 'واجهة العميل',
    ];

    /** الواجهات التي تمتلك وضعاً ليلاً مستقلاً (القالب العام + واجهة العميل). */
    private const DARK_SURFACES = ['public', 'customer'];

    /** أسطح اللوحات المسطّحة (تشترك في وسوم body.dashboard-page ورموزها --flat-*). */
    private const FLAT_SURFACES = ['admin', 'agent', 'company'];

    /**
     * قيم افتراضية خاصة بأسطح اللوحات المسطّحة (الإدارة/الوكيل/الشركة) بحيث
     * تعكس مظهرها الحالي حرفياً، مع بقاء التحكم الكامل متاحاً من مركز التصميم.
     * @var array<string, array<string, string>>
     */
    private const SURFACE_DEFAULT_OVERRIDES = [
        'admin' => [
            'color_bg' => '#eef2f6',
            'color_surface_soft' => '#f4f7fa',
            'color_text' => '#1f3550',
            'color_muted' => '#6d7e92',
            'color_line' => '#dbe3ec',
        ],
        'agent' => [
            'color_bg' => '#eef2f6',
            'color_surface_soft' => '#f4f7fa',
            'color_text' => '#1f3550',
            'color_muted' => '#6d7e92',
            'color_line' => '#dbe3ec',
        ],
        'company' => [
            'color_bg' => '#eef2f6',
            'color_surface_soft' => '#f4f7fa',
            'color_text' => '#1f3550',
            'color_muted' => '#6d7e92',
            'color_line' => '#dbe3ec',
        ],
    ];

    /** الخطوط المسموح استخدامها (المفتاح = الاسم المعروض، القيمة = حزمة CSS). */
    private const FONT_OPTIONS = [
        '"IBM Plex Sans Arabic", "Tajawal", system-ui, sans-serif' => 'IBM Plex Sans Arabic',
        '"Tajawal", "IBM Plex Sans Arabic", system-ui, sans-serif' => 'Tajawal',
        '"Cairo", "IBM Plex Sans Arabic", system-ui, sans-serif' => 'Cairo',
        'system-ui, -apple-system, "Segoe UI", "IBM Plex Sans Arabic", sans-serif' => 'خط النظام',
    ];

    public function __construct(private Database $database)
    {
    }

    /**
     * تعريف رموز التصميم مقسّمة إلى مجموعات. كل رمز يحدّد:
     * key, label, type, default وقائمة متغيرات CSS التي سيُطبَّق عليها.
     *
     * @return list<array{id:string,label:string,scopes:list<string>,tokens:list<array<string,mixed>>}>
     */
    public static function schema(): array
    {
        return [
            [
                'id' => 'brand',
                'label' => 'هوية العلامة (تُطبَّق على كل الواجهات)',
                'scopes' => self::SURFACES,
                'tokens' => [
                    ['key' => 'color_primary', 'label' => 'اللون الأساسي', 'type' => 'color', 'default' => '#0B2D5D', 'css' => ['--brand-navy', '--ds-primary', '--primary']],
                    ['key' => 'color_primary_hover', 'label' => 'اللون الأساسي عند التفاعل', 'type' => 'color', 'default' => '#007BFF', 'css' => ['--brand-blue', '--ds-primary-hover', '--primary-hover']],
                    ['key' => 'color_accent', 'label' => 'اللون المكمّل', 'type' => 'color', 'default' => '#16B8A6', 'css' => ['--brand-turquoise', '--ds-accent']],
                ],
            ],
            [
                'id' => 'surfaces',
                'label' => 'الخلفيات والأسطح',
                'scopes' => self::SURFACES,
                'tokens' => [
                    ['key' => 'color_bg', 'label' => 'خلفية الصفحة', 'type' => 'color', 'default' => '#eef2f8', 'css' => ['--ds-bg']],
                    ['key' => 'color_surface', 'label' => 'خلفية البطاقات', 'type' => 'color', 'default' => '#ffffff', 'css' => ['--ds-surface', '--bg-card']],
                    ['key' => 'color_surface_soft', 'label' => 'خلفية ثانوية', 'type' => 'color', 'default' => '#f6f8fc', 'css' => ['--ds-surface-soft']],
                    ['key' => 'color_text', 'label' => 'لون النص الأساسي', 'type' => 'color', 'default' => '#1d1d1f', 'css' => ['--ds-text', '--text-main']],
                    ['key' => 'color_muted', 'label' => 'لون النص الثانوي', 'type' => 'color', 'default' => '#6e6e73', 'css' => ['--ds-muted', '--text-muted']],
                    ['key' => 'color_line', 'label' => 'لون الحدود والفواصل', 'type' => 'color', 'default' => '#e2e8f0', 'css' => ['--ds-line', '--border-color']],
                ],
            ],
            [
                'id' => 'typography',
                'label' => 'الخطوط والأحجام',
                'scopes' => self::SURFACES,
                'tokens' => [
                    ['key' => 'font_family', 'label' => 'نوع الخط', 'type' => 'font', 'default' => '"IBM Plex Sans Arabic", "Tajawal", system-ui, sans-serif', 'css' => ['--ds-font']],
                    ['key' => 'font_base_size', 'label' => 'حجم الخط الأساسي', 'type' => 'length', 'default' => '16px', 'css' => ['--ds-font-size-base']],
                    ['key' => 'heading_weight', 'label' => 'وزن العناوين', 'type' => 'number', 'default' => 700, 'min' => 400, 'max' => 900, 'step' => 100, 'css' => ['--ds-heading-weight']],
                    ['key' => 'line_height', 'label' => 'تباعد الأسطر', 'type' => 'number', 'default' => 1.6, 'min' => 1.2, 'max' => 2, 'step' => 0.05, 'css' => ['--ds-line-height']],
                ],
            ],
            [
                'id' => 'shape',
                'label' => 'الحواف والظلال والمسافات',
                'scopes' => self::SURFACES,
                'tokens' => [
                    ['key' => 'radius_card', 'label' => 'استدارة البطاقات', 'type' => 'length', 'default' => '22px', 'css' => ['--ds-radius', '--ds-radius-card']],
                    ['key' => 'radius_button', 'label' => 'استدارة الأزرار', 'type' => 'length', 'default' => '14px', 'css' => ['--ds-radius-btn']],
                    ['key' => 'radius_field', 'label' => 'استدارة الحقول', 'type' => 'length', 'default' => '12px', 'css' => ['--ds-radius-field']],
                    ['key' => 'space_unit', 'label' => 'وحدة المسافات', 'type' => 'length', 'default' => '8px', 'css' => ['--ds-space']],
                    ['key' => 'shadow_strength', 'label' => 'قوة الظلال', 'type' => 'number', 'default' => 1, 'min' => 0, 'max' => 2, 'step' => 0.1, 'css' => ['--ds-shadow-strength']],
                ],
            ],
            [
                'id' => 'controls',
                'label' => 'الأزرار والحقول',
                'scopes' => self::SURFACES,
                'tokens' => [
                    ['key' => 'btn_height', 'label' => 'ارتفاع الزر', 'type' => 'length', 'default' => '48px', 'css' => ['--ds-btn-height']],
                    ['key' => 'btn_weight', 'label' => 'وزن خط الزر', 'type' => 'number', 'default' => 600, 'min' => 400, 'max' => 800, 'step' => 100, 'css' => ['--ds-btn-weight']],
                    ['key' => 'btn_text_color', 'label' => 'لون نص الزر الأساسي', 'type' => 'color', 'default' => '#ffffff', 'css' => ['--ds-btn-text']],
                ],
            ],
            [
                'id' => 'dark',
                'label' => 'الوضع الليلي',
                'scopes' => self::DARK_SURFACES,
                'dark' => true,
                'tokens' => [
                    ['key' => 'dark_bg', 'label' => 'خلفية الصفحة', 'type' => 'color', 'default' => '#070b12', 'css' => ['--ds-bg']],
                    ['key' => 'dark_surface', 'label' => 'خلفية البطاقات', 'type' => 'color', 'default' => '#161c27', 'css' => ['--ds-surface']],
                    ['key' => 'dark_text', 'label' => 'لون النص', 'type' => 'color', 'default' => '#f5f5f7', 'css' => ['--ds-text']],
                    ['key' => 'dark_muted', 'label' => 'لون النص الثانوي', 'type' => 'color', 'default' => '#a1a1a6', 'css' => ['--ds-muted']],
                    ['key' => 'dark_line', 'label' => 'لون الحدود', 'type' => 'color', 'default' => '#2a3242', 'css' => ['--ds-line']],
                    // لوحة القالب العام في الوضع الليلي: القيم الافتراضية مطابقة تماماً
                    // للألوان الثابتة سابقاً في public-template.css، فيُدار الوضع الليلي
                    // بالكامل من المركز مع الحفاظ على المظهر الحالي دون أي تغيير.
                    ['key' => 'dark_pub_bg', 'label' => 'القالب العام: خلفية الصفحة', 'type' => 'color', 'default' => '#0b1724', 'css' => ['--pub-dark-bg']],
                    ['key' => 'dark_pub_bg_mid', 'label' => 'القالب العام: خلفية التدرّج الوسطى', 'type' => 'color', 'default' => '#102130', 'css' => ['--pub-dark-bg-mid']],
                    ['key' => 'dark_pub_surface', 'label' => 'القالب العام: خلفية البطاقات', 'type' => 'color', 'default' => '#122536', 'css' => ['--pub-dark-surface']],
                    ['key' => 'dark_pub_surface_alt', 'label' => 'القالب العام: خلفية سطح ثانوية', 'type' => 'color', 'default' => '#142535', 'css' => ['--pub-dark-surface-alt']],
                    ['key' => 'dark_pub_field', 'label' => 'القالب العام: خلفية الحقول', 'type' => 'color', 'default' => '#0d1c2a', 'css' => ['--pub-dark-field']],
                    ['key' => 'dark_pub_soft', 'label' => 'القالب العام: خلفية التمييز/التفعيل', 'type' => 'color', 'default' => '#17344b', 'css' => ['--pub-dark-soft']],
                    ['key' => 'dark_pub_line', 'label' => 'القالب العام: لون الحدود', 'type' => 'color', 'default' => '#263c4f', 'css' => ['--pub-dark-line']],
                    ['key' => 'dark_pub_line_strong', 'label' => 'القالب العام: لون الحدود البارز', 'type' => 'color', 'default' => '#375064', 'css' => ['--pub-dark-line-strong']],
                    ['key' => 'dark_pub_n400', 'label' => 'القالب العام: رمادي فاتح', 'type' => 'color', 'default' => '#7890a4', 'css' => ['--pub-dark-n400']],
                    ['key' => 'dark_pub_muted', 'label' => 'القالب العام: لون النص الثانوي', 'type' => 'color', 'default' => '#9ab0c1', 'css' => ['--pub-dark-muted']],
                    ['key' => 'dark_pub_muted_alt', 'label' => 'القالب العام: لون النص الثانوي البديل', 'type' => 'color', 'default' => '#b5c5d1', 'css' => ['--pub-dark-muted-alt']],
                    ['key' => 'dark_pub_text', 'label' => 'القالب العام: لون النص الأساسي', 'type' => 'color', 'default' => '#e1ebf2', 'css' => ['--pub-dark-text']],
                    ['key' => 'dark_pub_head', 'label' => 'القالب العام: لون العناوين', 'type' => 'color', 'default' => '#f5f9fc', 'css' => ['--pub-dark-head']],
                    ['key' => 'dark_pub_nav_text', 'label' => 'القالب العام: لون نص القائمة الجانبية', 'type' => 'color', 'default' => '#dce8ef', 'css' => ['--pub-dark-nav-text']],
                    ['key' => 'dark_pub_link', 'label' => 'القالب العام: لون الروابط', 'type' => 'color', 'default' => '#8ed4f5', 'css' => ['--pub-dark-link']],
                    ['key' => 'dark_pub_tag', 'label' => 'القالب العام: لون الوسوم', 'type' => 'color', 'default' => '#b9def0', 'css' => ['--pub-dark-tag']],
                    ['key' => 'dark_pub_accent', 'label' => 'القالب العام: لون التمييز', 'type' => 'color', 'default' => '#4FD1C5', 'css' => ['--pub-dark-accent']],
                ],
            ],
            [
                'id' => 'dark_flat',
                'label' => 'الوضع الليلي (لوحات التحكم)',
                'scopes' => self::FLAT_SURFACES,
                'dark' => true,
                'tokens' => [
                    // رموز الوضع الليلي لأسطح اللوحات المسطّحة (الإدارة/الوكيل/الشركة).
                    // مرتبطة مباشرة بمتغيرات --flat-* المستهلكة داخل body.dashboard-page،
                    // والقيم الافتراضية مطابقة حرفياً للألوان الثابتة سابقاً في
                    // apple-liquid-glass.css، فيبقى المظهر مطابقاً تماماً مع إمكانية
                    // التحكم الكامل به من مركز التصميم.
                    ['key' => 'dark_flat_bg', 'label' => 'خلفية الصفحة', 'type' => 'color', 'default' => '#111b29', 'css' => ['--flat-bg']],
                    ['key' => 'dark_flat_card', 'label' => 'خلفية البطاقات', 'type' => 'color', 'default' => '#1b293b', 'css' => ['--flat-card']],
                    ['key' => 'dark_flat_soft', 'label' => 'خلفية ثانوية', 'type' => 'color', 'default' => '#22334a', 'css' => ['--flat-soft']],
                    ['key' => 'dark_flat_line', 'label' => 'لون الحدود', 'type' => 'color', 'default' => '#34475d', 'css' => ['--flat-line']],
                    ['key' => 'dark_flat_line_strong', 'label' => 'لون الحدود البارز', 'type' => 'color', 'default' => '#3f5570', 'css' => ['--flat-line-strong']],
                    ['key' => 'dark_flat_text', 'label' => 'لون النص', 'type' => 'color', 'default' => '#e7eef7', 'css' => ['--flat-text']],
                    ['key' => 'dark_flat_muted', 'label' => 'لون النص الثانوي', 'type' => 'color', 'default' => '#aab8c8', 'css' => ['--flat-muted']],
                    ['key' => 'dark_flat_primary', 'label' => 'اللون الأساسي', 'type' => 'color', 'default' => '#3399FF', 'css' => ['--flat-primary']],
                    ['key' => 'dark_flat_primary_hover', 'label' => 'اللون الأساسي عند التفاعل', 'type' => 'color', 'default' => '#5CADFF', 'css' => ['--flat-primary-hover']],
                    ['key' => 'dark_flat_danger', 'label' => 'لون الخطر', 'type' => 'color', 'default' => '#e0685f', 'css' => ['--flat-danger']],
                    ['key' => 'dark_flat_success', 'label' => 'لون النجاح', 'type' => 'color', 'default' => '#54b487', 'css' => ['--flat-success']],
                    ['key' => 'dark_flat_warning', 'label' => 'لون التنبيه', 'type' => 'color', 'default' => '#d69742', 'css' => ['--flat-warning']],
                ],
            ],
        ];
    }

    /** @return array<string, string> */
    public static function labels(): array
    {
        $labels = [];
        foreach (self::schema() as $group) {
            foreach ($group['tokens'] as $token) {
                $labels[(string) $token['key']] = (string) $token['label'];
            }
        }
        return $labels;
    }

    /** @return list<string> */
    public static function fontOptions(): array
    {
        return array_keys(self::FONT_OPTIONS);
    }

    /** @return array<string, mixed> */
    public static function defaults(?string $surface = null): array
    {
        $defaults = [];
        foreach (self::schema() as $group) {
            $scopes = (array) ($group['scopes'] ?? []);
            if ($surface !== null && $scopes !== [] && !in_array($surface, $scopes, true)) {
                continue;
            }
            foreach ($group['tokens'] as $token) {
                $defaults[(string) $token['key']] = $token['default'];
            }
        }
        if ($surface !== null && isset(self::SURFACE_DEFAULT_OVERRIDES[$surface])) {
            $defaults = array_merge($defaults, self::SURFACE_DEFAULT_OVERRIDES[$surface]);
        }
        return $defaults;
    }

    /** يعيد تعريفات الرموز بشكل مفهرس بمفتاح الرمز. @return array<string, array<string,mixed>> */
    public static function tokenDefinitions(): array
    {
        $definitions = [];
        foreach (self::schema() as $group) {
            $scopes = (array) ($group['scopes'] ?? []);
            foreach ($group['tokens'] as $token) {
                $definitions[(string) $token['key']] = $token + [
                    'group' => $group['id'],
                    'dark' => !empty($group['dark']),
                    'surfaceScopes' => $scopes,
                ];
            }
        }
        return $definitions;
    }

    // ---------------------------------------------------------------------
    // تصفية القيم
    // ---------------------------------------------------------------------

    /** @param array<string, mixed> $tokens @return array<string, string|int|float> */
    public static function sanitize(array $tokens): array
    {
        $definitions = self::tokenDefinitions();
        $clean = [];
        foreach ($tokens as $key => $value) {
            $key = (string) $key;
            if (!isset($definitions[$key])) {
                continue;
            }
            $definition = $definitions[$key];
            $sanitized = self::sanitizeValue($definition, $value);
            if ($sanitized !== null) {
                $clean[$key] = $sanitized;
            }
        }
        return $clean;
    }

    /** @param array<string, mixed> $definition */
    private static function sanitizeValue(array $definition, mixed $value): string|int|float|null
    {
        $type = (string) ($definition['type'] ?? 'text');
        if ($type === 'number') {
            if (!is_numeric($value)) {
                return null;
            }
            $number = (float) $value;
            $min = isset($definition['min']) ? (float) $definition['min'] : null;
            $max = isset($definition['max']) ? (float) $definition['max'] : null;
            if ($min !== null) $number = max($min, $number);
            if ($max !== null) $number = min($max, $number);
            $step = isset($definition['step']) ? (float) $definition['step'] : 0.0;
            return $step >= 1 ? (int) round($number) : round($number, 2);
        }
        $value = trim((string) $value);
        if ($value === '') {
            return null;
        }
        if ($type === 'color') {
            return self::sanitizeColor($value);
        }
        if ($type === 'length') {
            return preg_match('/^\d{1,4}(\.\d{1,2})?(px|rem|em|%)$/', $value) === 1 ? $value : null;
        }
        if ($type === 'font') {
            return array_key_exists($value, self::FONT_OPTIONS) ? $value : null;
        }
        return mb_substr($value, 0, 200);
    }

    private static function sanitizeColor(string $value): ?string
    {
        if (preg_match('/^#[0-9a-f]{3}$/i', $value) === 1) {
            return strtolower($value);
        }
        if (preg_match('/^#[0-9a-f]{6}$/i', $value) === 1 || preg_match('/^#[0-9a-f]{8}$/i', $value) === 1) {
            return strtolower($value);
        }
        if (preg_match('/^rgba?\(\s*[\d.]+\s*,\s*[\d.]+\s*,\s*[\d.]+\s*(,\s*[\d.]+\s*)?\)$/', $value) === 1) {
            return $value;
        }
        if (preg_match('/^hsla?\(\s*[\d.]+\s*,\s*[\d.]+%\s*,\s*[\d.]+%\s*(,\s*[\d.]+\s*)?\)$/', $value) === 1) {
            return $value;
        }
        return null;
    }

    // ---------------------------------------------------------------------
    // القراءة (المصدر: النسخة المنشورة أو أحدث مسودة)
    // ---------------------------------------------------------------------

    /** @return array<string, string|int|float> الرموز المنشورة مدموجة فوق الافتراضيات. */
    public function resolved(string $surface): array
    {
        return array_merge(self::defaults($surface), $this->storedTokens($this->publishedRow($surface)));
    }

    /** أحدث مسودة (تُستخدم لزر المعاينة قبل النشر). @return array<string, string|int|float> */
    public function draftResolved(string $surface): array
    {
        $row = $this->latestDraftRow($surface) ?? $this->publishedRow($surface);
        return array_merge(self::defaults($surface), $this->storedTokens($row));
    }

    /** @param array<string, mixed>|null $row @return array<string, string|int|float> */
    private function storedTokens(?array $row): array
    {
        if ($row === null || !isset($row['tokens'])) {
            return [];
        }
        $raw = $row['tokens'];
        // design_themes.tokens يُقرأ كنص JSON من الصفوف الخام، لكن بعض المسارات
        // (مثل get()) تُعيده كمصفوفة مفكوكة مسبقاً — لذا نتعامل مع الحالتين.
        if (is_array($raw)) {
            return self::sanitize($raw);
        }
        try {
            $decoded = json_decode((string) $raw, true, 32, JSON_THROW_ON_ERROR);
        } catch (\Throwable) {
            return [];
        }
        return is_array($decoded) ? self::sanitize($decoded) : [];
    }

    /** @return array<string, mixed>|null */
    public function publishedRow(string $surface): ?array
    {
        if (!in_array($surface, self::SURFACES, true)) {
            return null;
        }
        try {
            $statement = $this->database->pdo()->prepare(
                "SELECT * FROM design_themes WHERE surface = :surface AND status = 'published' ORDER BY published_at DESC, id DESC LIMIT 1"
            );
            $statement->execute(['surface' => $surface]);
            return $statement->fetch() ?: null;
        } catch (\Throwable) {
            return null;
        }
    }

    /** @return array<string, mixed>|null */
    public function latestDraftRow(string $surface): ?array
    {
        if (!in_array($surface, self::SURFACES, true)) {
            return null;
        }
        try {
            $statement = $this->database->pdo()->prepare(
                "SELECT * FROM design_themes WHERE surface = :surface AND status = 'draft' ORDER BY updated_at DESC, id DESC LIMIT 1"
            );
            $statement->execute(['surface' => $surface]);
            return $statement->fetch() ?: null;
        } catch (\Throwable) {
            return null;
        }
    }

    /** @return array{surface:string,tokens:array<string,mixed>,has_draft:bool,updated_at:?string} */
    public function editorState(string $surface): array
    {
        $draft = $this->latestDraftRow($surface);
        $published = $this->publishedRow($surface);
        $tokens = $draft !== null ? $this->storedTokens($draft) : $this->storedTokens($published);
        return [
            'surface' => $surface,
            'tokens' => array_merge(self::defaults($surface), $tokens),
            'has_draft' => $draft !== null,
            'updated_at' => $draft['updated_at'] ?? $published['updated_at'] ?? null,
        ];
    }

    // ---------------------------------------------------------------------
    // إنتاج CSS
    // ---------------------------------------------------------------------

    /** @return array<string, string> اسم متغير CSS => القيمة */
    public function cssVariables(string $surface): array
    {
        $tokens = $this->resolved($surface);
        $definitions = self::tokenDefinitions();
        $variables = [];
        foreach ($definitions as $key => $definition) {
            if (!empty($definition['dark']) || !isset($tokens[$key])) {
                continue;
            }
            if (!self::inSurfaceScope($definition, $surface)) {
                continue;
            }
            foreach ((array) $definition['css'] as $variable) {
                $variables[(string) $variable] = self::stringify($tokens[$key]);
            }
        }
        return $variables;
    }

    /** @return array<string, string> متغيرات الوضع الليلي (خلفية/نص/حدود) */
    public function darkVariables(string $surface): array
    {
        $isFlat = in_array($surface, self::FLAT_SURFACES, true);
        if (!$isFlat && !in_array($surface, self::DARK_SURFACES, true)) {
            return [];
        }
        $tokens = $this->resolved($surface);
        $definitions = self::tokenDefinitions();
        $variables = [];
        foreach ($definitions as $key => $definition) {
            if (empty($definition['dark']) || !isset($tokens[$key])) {
                continue;
            }
            if (!self::inSurfaceScope($definition, $surface)) {
                continue;
            }
            foreach ((array) $definition['css'] as $variable) {
                $variables[(string) $variable] = self::stringify($tokens[$key]);
            }
        }
        return $variables;
    }

    /** هل ينطبق تعريف الرمز على الواجهة المطلوبة؟ (نطاق فارغ = كل الواجهات) */
    private static function inSurfaceScope(array $definition, string $surface): bool
    {
        $scopes = (array) ($definition['surfaceScopes'] ?? []);
        return $scopes === [] || in_array($surface, $scopes, true);
    }

    private static function stringify(string|int|float $value): string
    {
        if (is_float($value)) {
            $formatted = rtrim(rtrim(number_format($value, 2, '.', ''), '0'), '.');
            return $formatted === '' ? '0' : $formatted;
        }
        return (string) $value;
    }

    /** @param array<string, string> $variables */
    private static function declaration(array $variables): string
    {
        $parts = [];
        foreach ($variables as $name => $value) {
            if (preg_match('/^--[a-z0-9-]+$/i', $name) !== 1) {
                continue;
            }
            $safeValue = str_replace(['<', '>', '{', '}', ';', '"', "'"], '', $value);
            $parts[] = $name . ':' . $safeValue;
        }
        return implode(';', $parts);
    }

    /** كتلة CSS جاهزة للحقن في رأس الصفحة. لا تُسقط الصفحة عند أي خطأ. */
    public function cssBlock(string $surface): string
    {
        try {
            if (!in_array($surface, self::SURFACES, true)) {
                return '';
            }
            $light = self::declaration($this->cssVariables($surface));
            if ($light === '') {
                return '';
            }
            $css = ':root{' . $light . '}';
            $dark = self::declaration($this->darkVariables($surface));
            if ($dark !== '') {
                if (in_array($surface, self::FLAT_SURFACES, true)) {
                    // أسطح اللوحات المسطّحة: الوضع الليلي يُفعَّل على body.dashboard-page.
                    $css .= 'html[data-theme="dark"] body.dashboard-page,body.dashboard-page[data-theme="dark"]{' . $dark . '}';
                } else {
                    $css .= 'body.customer-page.public-dark{' . $dark . '}';
                }
            }
            return $css;
        } catch (\Throwable) {
            return '';
        }
    }

    // ---------------------------------------------------------------------
    // الحقن في رأس الصفحة
    // ---------------------------------------------------------------------

    /**
     * وسم <style> جاهز للطباعة داخل <head>. آمن تماماً: يعيد نصاً فارغاً عند أي خطأ
     * حتى لا يؤدي عطل في بيانات التصميم إلى تعطيل الموقع أو لوحات التحكم.
     */
    public static function headTags(?Database $database, string $surface): string
    {
        if ($database === null || !in_array($surface, self::SURFACES, true)) {
            return '';
        }
        try {
            $css = (new self($database))->cssBlock($surface);
        } catch (\Throwable) {
            $css = '';
        }
        if ($css === '') {
            return '';
        }
        return '<style id="rihla-design-tokens" data-design-surface="' . htmlspecialchars($surface, ENT_QUOTES) . '">' . $css . '</style>';
    }

    // ---------------------------------------------------------------------
    // الصلاحيات (تحقق على الخادم)
    // ---------------------------------------------------------------------

    /** @param array<string, mixed> $actor @return list<string> */
    public static function allowedSurfaces(array $actor): array
    {
        $roles = (array) ($actor['roles'] ?? []);
        if (in_array('super_admin', $roles, true)) {
            return self::SURFACES;
        }
        $permissions = (array) ($actor['permissions'] ?? []);
        $allowed = [];
        foreach (self::SURFACES as $surface) {
            if (in_array('cms.design.manage.' . $surface, $permissions, true)) {
                $allowed[] = $surface;
            }
        }
        if (in_array('cms.design.manage', $permissions, true) || in_array('manage_settings', $permissions, true)) {
            $allowed[] = 'public';
            $allowed[] = 'customer';
        }
        return array_values(array_unique($allowed));
    }

    /** @param array<string, mixed> $actor */
    public static function canManage(array $actor, string $surface): bool
    {
        return in_array($surface, self::allowedSurfaces($actor), true);
    }

    /** @param array<string, mixed> $actor */
    public static function canPublish(array $actor, string $surface): bool
    {
        $roles = (array) ($actor['roles'] ?? []);
        if (in_array('super_admin', $roles, true)) {
            return true;
        }
        $permissions = (array) ($actor['permissions'] ?? []);
        return in_array('cms.design.publish', $permissions, true) && self::canManage($actor, $surface);
    }

    /** @param array<string, mixed> $actor */
    public static function assertCanManage(array $actor, string $surface): void
    {
        if (!in_array($surface, self::SURFACES, true)) {
            Response::error('واجهة التصميم المطلوبة غير معروفة.', 'VALIDATION_ERROR', 422);
        }
        if (!self::canManage($actor, $surface)) {
            Response::error('لا تملك صلاحية تعديل تصميم هذه الواجهة.', 'FORBIDDEN', 403);
        }
    }

    // ---------------------------------------------------------------------
    // الكتابة
    // ---------------------------------------------------------------------

    /**
     * يحفظ مسودة جديدة (إصدار مستقل) للواجهة المطلوبة.
     * @param array<string, mixed> $actor
     * @param array<string, mixed> $tokens
     * @return array<string, mixed>
     */
    public function saveDraft(array $actor, string $surface, array $tokens, ?string $note = null): array
    {
        self::assertCanManage($actor, $surface);
        $clean = self::sanitize($tokens);
        $previous = $this->publishedRow($surface);
        $userId = (int) ($actor['id'] ?? 0) ?: null;
        $payload = json_encode($clean, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES) ?: '{}';
        $statement = $this->database->pdo()->prepare(
            'INSERT INTO design_themes (surface, name, status, tokens, note, based_on, created_by, updated_by)
             VALUES (:surface, :name, :status, :tokens, :note, :based_on, :created_by, :updated_by)'
        );
        $statement->execute([
            'surface' => $surface,
            'name' => self::SURFACE_LABELS[$surface] . ' — مسودة',
            'status' => 'draft',
            'tokens' => $payload,
            'note' => $note === null ? null : mb_substr(trim($note), 0, 255),
            'based_on' => (int) ($previous['id'] ?? 0) ?: null,
            'created_by' => $userId,
            'updated_by' => $userId,
        ]);
        $themeId = (int) $this->database->pdo()->lastInsertId();

        $this->audit($userId, 'design_draft_saved', $themeId, [
            'surface' => $surface,
            'before' => $this->storedTokens($previous),
            'after' => $clean,
        ]);

        return ['draft' => $this->get($themeId)];
    }

    /**
     * ينشر النسخة المحددة (أو أحدث مسودة) ويؤرشف النسخة المنشورة السابقة.
     * @param array<string, mixed> $actor @return array<string, mixed>
     */
    public function publish(array $actor, string $surface, ?int $themeId = null): array
    {
        self::assertCanManage($actor, $surface);
        if (!self::canPublish($actor, $surface)) {
            Response::error('لا تملك صلاحية نشر تصميم هذه الواجهة.', 'FORBIDDEN', 403);
        }
        $row = $themeId !== null ? $this->get($themeId) : $this->latestDraftRow($surface);
        if ($row === null || (string) ($row['surface'] ?? '') !== $surface) {
            Response::error('لا توجد نسخة قابلة للنشر لهذه الواجهة.', 'NOT_FOUND', 404);
        }
        $userId = (int) ($actor['id'] ?? 0) ?: null;
        $pdo = $this->database->pdo();
        $previousPublished = $this->publishedRow($surface);

        $pdo->beginTransaction();
        try {
            $pdo->prepare("UPDATE design_themes SET status = 'archived' WHERE surface = :surface AND status = 'published'")
                ->execute(['surface' => $surface]);
            $pdo->prepare("UPDATE design_themes SET status = 'published', published_at = NOW(), published_by = :published_by, updated_by = :updated_by WHERE id = :id")
                ->execute(['published_by' => $userId, 'updated_by' => $userId, 'id' => (int) $row['id']]);
            $pdo->commit();
        } catch (\Throwable $exception) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            throw $exception;
        }

        $this->audit($userId, 'design_published', (int) $row['id'], [
            'surface' => $surface,
            'approved_by' => $userId,
            'before' => $this->storedTokens($previousPublished),
            'after' => $this->storedTokens($row),
        ]);

        return ['theme' => $this->get((int) $row['id'])];
    }

    /**
     * ينشئ مسودة جديدة انطلاقاً من إصدار سابق (رجوع/استعادة).
     * @param array<string, mixed> $actor @return array<string, mixed>
     */
    public function restore(array $actor, int $themeId): array
    {
        $row = $this->get($themeId);
        if ($row === null) {
            Response::error('الإصدار المطلوب غير موجود.', 'NOT_FOUND', 404);
        }
        $surface = (string) $row['surface'];
        self::assertCanManage($actor, $surface);
        $result = $this->saveDraft($actor, $surface, (array) $row['tokens'], 'استعادة من إصدار #' . $themeId);
        $this->audit((int) ($actor['id'] ?? 0) ?: null, 'design_version_restored', $themeId, [
            'surface' => $surface,
            'restored_to_draft' => (int) ($result['draft']['id'] ?? 0),
        ]);
        return $result;
    }

    /** @return array<string, mixed>|null */
    public function get(int $themeId): ?array
    {
        try {
            $statement = $this->database->pdo()->prepare('SELECT * FROM design_themes WHERE id = :id LIMIT 1');
            $statement->execute(['id' => $themeId]);
            $row = $statement->fetch();
        } catch (\Throwable) {
            return null;
        }
        if (!$row) {
            return null;
        }
        try {
            $decoded = json_decode((string) $row['tokens'], true, 32, JSON_THROW_ON_ERROR);
        } catch (\Throwable) {
            $decoded = [];
        }
        return [
            'id' => (int) $row['id'],
            'surface' => (string) $row['surface'],
            'name' => (string) $row['name'],
            'status' => (string) $row['status'],
            'tokens' => is_array($decoded) ? $decoded : [],
            'note' => $row['note'],
            'created_by' => $row['created_by'] === null ? null : (int) $row['created_by'],
            'published_by' => $row['published_by'] === null ? null : (int) $row['published_by'],
            'published_at' => $row['published_at'],
            'created_at' => $row['created_at'],
            'updated_at' => $row['updated_at'],
        ];
    }

    /** @return list<array<string, mixed>> */
    public function history(string $surface, int $limit = 40): array
    {
        if (!in_array($surface, self::SURFACES, true)) {
            return [];
        }
        try {
            $statement = $this->database->pdo()->prepare(
                'SELECT id, surface, name, status, note, created_by, published_by, published_at, created_at, updated_at
                 FROM design_themes WHERE surface = :surface ORDER BY id DESC LIMIT ' . max(1, min(200, $limit))
            );
            $statement->execute(['surface' => $surface]);
            $rows = $statement->fetchAll();
        } catch (\Throwable) {
            return [];
        }
        return array_map(static fn(array $row): array => [
            'id' => (int) $row['id'],
            'surface' => (string) $row['surface'],
            'name' => (string) $row['name'],
            'status' => (string) $row['status'],
            'note' => $row['note'],
            'created_by' => $row['created_by'] === null ? null : (int) $row['created_by'],
            'published_by' => $row['published_by'] === null ? null : (int) $row['published_by'],
            'published_at' => $row['published_at'],
            'created_at' => $row['created_at'],
            'updated_at' => $row['updated_at'],
        ], $rows);
    }

    /** @param array<string, mixed> $changes */
    private function audit(?int $userId, string $action, ?int $entityId, array $changes): void
    {
        try {
            $oldValues = isset($changes['before']) && is_array($changes['before']) ? $changes['before'] : null;
            $newValues = isset($changes['after']) && is_array($changes['after']) ? $changes['after'] : null;
            (new AuditLogger($this->database))->log(
                $userId,
                null,
                $action,
                'design_theme',
                $entityId,
                $oldValues,
                $newValues
            );
        } catch (\Throwable) {
            // لا نُسقط عملية الحفظ بسبب فشل تسجيل التدقيق.
        }
    }
}
