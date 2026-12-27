<?php

declare(strict_types=1);

/**
 * اختبار عقد مصمم التطبيق المرئي (Visual Builder) — طبقة الخادم.
 *
 * يتحقّق من بنية `layout_json` الفعلية التي يفسّرها تطبيق Flutter و Android،
 * عبر استدعاء دوالّ AndroidVisualBuilderService الخاصة بالانعكاس (Reflection)
 * **دون أي اتصال بقاعدة البيانات** (newInstanceWithoutConstructor)،
 * فلا يكتب ولا يقرأ أي صف في قاعدة الإنتاج.
 *
 * التشغيل من جذر المشروع:
 *   php tests/visual_builder_contract_test.php
 */

use App\Includes\AndroidVisualBuilderService;

const APP_ROOT = __DIR__ . '/..';

spl_autoload_register(static function (string $class): void {
    $prefixes = [
        'App\\Classes\\' => APP_ROOT . '/classes/',
        'App\\Includes\\' => APP_ROOT . '/includes/',
    ];
    foreach ($prefixes as $prefix => $directory) {
        if (str_starts_with($class, $prefix)) {
            $file = $directory . str_replace('\\', '/', substr($class, strlen($prefix))) . '.php';
            if (is_file($file)) {
                require_once $file;
            }
        }
    }
});

final class ContractRunner
{
    private int $passed = 0;
    /** @var list<string> */
    private array $failures = [];

    public function assert(string $name, bool $condition, string $detail = ''): void
    {
        if ($condition) {
            $this->passed++;
            echo "  [PASS] {$name}\n";
            return;
        }
        $this->failures[] = $name . ($detail !== '' ? " — {$detail}" : '');
        echo "  [FAIL] {$name}" . ($detail !== '' ? " — {$detail}" : '') . "\n";
    }

    public function summary(): int
    {
        echo "\n----\n";
        echo "نجح: {$this->passed} | فشل: " . count($this->failures) . "\n";
        foreach ($this->failures as $f) {
            echo "  - {$f}\n";
        }
        return count($this->failures) === 0 ? 0 : 1;
    }
}

$runner = new ContractRunner();

$ref = new ReflectionClass(AndroidVisualBuilderService::class);
$svc = $ref->newInstanceWithoutConstructor();

/** يستدعي دالةً خاصة (private) عبر الانعكاس. */
$call = static function (string $method, array $args) use ($ref, $svc) {
    $m = $ref->getMethod($method);
    $m->setAccessible(true);
    return $m->invokeArgs($svc, $args);
};

$readConst = static function (string $name) use ($ref) {
    return $ref->getConstant($name);
};

echo "== كتالوج المكوّنات والإجراءات الآمنة ==\n";
$catalog = $readConst('ELEMENT_CATALOG');
$safeActions = $readConst('SAFE_ACTIONS');
$screens = $readConst('SCREENS');

$runner->assert('عدد أنواع المكوّنات = 21', count($catalog) === 21, 'actual=' . count($catalog));
$runner->assert('عدد الإجراءات الآمنة = 17', count($safeActions) === 17, 'actual=' . count($safeActions));
$runner->assert('عدد الشاشات = 12', count($screens) === 12, 'actual=' . count($screens));

$missingMeta = [];
foreach ($catalog as $item) {
    foreach (['type', 'label_ar', 'group', 'icon', 'supports_remote'] as $key) {
        if (!array_key_exists($key, $item)) {
            $missingMeta[] = $item['type'] ?? '?';
        }
    }
}
$runner->assert('كل مكوّن يحمل بيانات وصفية كاملة', $missingMeta === [], implode(',', $missingMeta));

$expectedTypes = [
    'logo', 'image', 'banner', 'heading', 'text', 'button', 'search_field', 'input_field',
    'card', 'company_card', 'trip_card', 'destination_card', 'offer_card', 'announcement',
    'icon', 'list', 'bottom_nav', 'divider', 'background', 'section', 'info_box',
];
$actualTypes = array_column($catalog, 'type');
$runner->assert('أنواع المكوّنات تطابق المتوقّع', $actualTypes === $expectedTypes);

$runner->assert('لا يحتوي الإجراءات على تنفيذ سكربت', !in_array('javascript', $safeActions, true));
$runner->assert('يتضمّن الإجراء الخارجي الآمن', in_array('external_url', $safeActions, true));

echo "\n== التصميم الافتراضي للصفحة الرئيسية ==\n";
$defaultHome = $call('defaultLayoutForScreen', ['home']);
$runner->assert('يعيد عنصرًا واحدًا افتراضيًا', count($defaultHome) === 1);
$el = $defaultHome[0] ?? [];
$runner->assert('المعرّف welcome_announcement', ($el['id'] ?? '') === 'welcome_announcement');
$runner->assert('النوع announcement', ($el['type'] ?? '') === 'announcement');
$runner->assert('الإجراء trips', ($el['props']['action'] ?? '') === 'trips');
$runner->assert('data_source = static', ($el['props']['data_source'] ?? '') === 'static');
$requiredProps = [
    'title_ar', 'title_en', 'body_ar', 'body_en', 'font_size', 'font_weight', 'align',
    'text_color', 'bg_color', 'border_color', 'border_width', 'corner_radius', 'padding_dp',
    'margin_bottom_dp', 'width_percent', 'height_dp', 'aspect_ratio', 'image_url', 'image_fit',
    'alt_text', 'icon', 'button_shape', 'action', 'action_url', 'data_source',
];
$missing = array_values(array_diff($requiredProps, array_keys($el['props'] ?? [])));
$runner->assert('كل خصائص props موجودة في الافتراضي', $missing === [], implode(',', $missing));

$otherScreen = $call('defaultLayoutForScreen', ['search']);
$runner->assert('شاشة بلا افتراضي تعيد مصفوفة فارغة', $otherScreen === []);

echo "\n== تنقية العناصر (sanitizeElements) وتطبيق الحدود ==\n";
$raw = [
    [
        'id' => 'el_1',
        'type' => 'announcement',
        'is_visible' => '0',
        'props' => [
            'title_ar' => 'عنوان',
            'font_size' => 100,           // يُقص إلى 36
            'text_color' => 'red',        // لون غير صالح -> الافتراضي
            'action' => 'javascript:alert(1)', // غير آمن -> none
            'data_source' => 'fake_source',    // غير معروف -> static
            'width_percent' => 10,        // يُرفع إلى 25
            'corner_radius' => 100,       // يُقص إلى 40
            'button_shape' => 'weird',    // -> rounded
            'image_url' => 'http://insecure/x.png', // http -> ''
        ],
    ],
    [
        'id' => 'el_2',
        'type' => 'banner',
        'props' => [
            'font_size' => 5,             // يُرفع إلى 11
            'align' => 'diagonal',        // -> start
            'font_weight' => 'black',     // -> normal
            'image_fit' => 'zoom',        // -> cover
            'image_url' => 'https://cdn.example/x.png', // https صالح
            'action' => 'external_url',
            'action_url' => 'https://example.com/page',
            'data_source' => 'upcoming_trips',
        ],
    ],
    [
        'id' => 'el_3',
        'type' => 'button',
        'props' => [
            'width_percent' => 200,       // يُقص إلى 100
            'image_url' => 'uploads/logo.png', // مسار وسائط محلي صالح
            'body_ar' => '<b>نص</b>',     // تُزال الوسوم
        ],
    ],
];

$clean = $call('sanitizeElements', [$raw]);
$runner->assert('عدد العناصر المنقّاة = 3', count($clean) === 3);

$e1 = $clean[0];
$runner->assert('font_size يُقص إلى 36', ($e1['props']['font_size'] ?? 0) === 36);
$runner->assert('لون غير صالح يعود للافتراضي #0F172A', ($e1['props']['text_color'] ?? '') === '#0F172A');
$runner->assert('الإجراء غير الآمن يصبح none', ($e1['props']['action'] ?? '') === 'none');
$runner->assert('data_source غير المعروف يصبح static', ($e1['props']['data_source'] ?? '') === 'static');
$runner->assert('width_percent يُرفع إلى 25', ($e1['props']['width_percent'] ?? 0) === 25);
$runner->assert('corner_radius يُقص إلى 40', ($e1['props']['corner_radius'] ?? 0) === 40);
$runner->assert('button_shape غير الصالح يصبح rounded', ($e1['props']['button_shape'] ?? '') === 'rounded');
$runner->assert('رابط http يُرفض ليصبح فارغًا', ($e1['props']['image_url'] ?? 'x') === '');
$runner->assert('is_visible = "0" تُترجم إلى false', ($e1['is_visible'] ?? true) === false);
$runner->assert('sort_order يعكس الترتيب', ($e1['sort_order'] ?? -1) === 0);

$e2 = $clean[1];
$runner->assert('font_size يُرفع إلى 11', ($e2['props']['font_size'] ?? 0) === 11);
$runner->assert('align غير الصالح يصبح start', ($e2['props']['align'] ?? '') === 'start');
$runner->assert('font_weight غير الصالح يصبح normal', ($e2['props']['font_weight'] ?? '') === 'normal');
$runner->assert('image_fit غير الصالح يصبح cover', ($e2['props']['image_fit'] ?? '') === 'cover');
$runner->assert('رابط https يبقى صالحًا', ($e2['props']['image_url'] ?? '') === 'https://cdn.example/x.png');
$runner->assert('الإجراء external_url مقبول', ($e2['props']['action'] ?? '') === 'external_url');
$runner->assert('action_url https محفوظ', ($e2['props']['action_url'] ?? '') === 'https://example.com/page');
$runner->assert('data_source upcoming_trips محفوظ', ($e2['props']['data_source'] ?? '') === 'upcoming_trips');

$e3 = $clean[2];
$runner->assert('width_percent يُقص إلى 100', ($e3['props']['width_percent'] ?? 0) === 100);
$runner->assert('مسار وسائط محلي محفوظ', ($e3['props']['image_url'] ?? '') === 'uploads/logo.png');
$runner->assert('تُزال وسوم HTML من النص', ($e3['props']['body_ar'] ?? '') === 'نص');

echo "\n== تسلسل JSON المتوافق مع عقد المزامنة ==\n";
$json = json_encode($clean, JSON_UNESCAPED_UNICODE);
$decoded = json_decode((string) $json, true);
$runner->assert('يمكن فك ترميز layout_json', is_array($decoded) && count($decoded) === 3);
$runner->assert('العنصر الأول يحوي props كائنًا', is_array($decoded[0]['props'] ?? null));
$runner->assert('الحجم أقل من 256KB', strlen((string) $json) < 262144);

exit($runner->summary());
