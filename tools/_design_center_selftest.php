<?php

declare(strict_types=1);

// ملف اختبار ذاتي مؤقت — يُحذف بعد التشغيل. يتحقق من منطق DesignTokenService
// على قاعدة البيانات الفعلية دون المرور بواجهة HTTP.

require __DIR__ . '/../includes/bootstrap.php';

use App\Includes\DesignTokenService;

/** @var App\Classes\Database $database */
$db = $database;
$service = new DesignTokenService($db);
$actor = ['id' => 1, 'roles' => ['super_admin'], 'permissions' => []];
$results = [];

$check = static function (string $label, bool $ok, string $extra = '') use (&$results): void {
    $results[] = [$ok ? 'PASS' : 'FAIL', $label, $extra];
};

$surface = 'public';
$defaults = DesignTokenService::defaults();

$check('schema groups = 6', count(DesignTokenService::schema()) === 6, (string) count(DesignTokenService::schema()));
$check('surfaces = 5', count(DesignTokenService::SURFACES) === 5);
$check('defaults count = ' . count($defaults), count($defaults) === 20, (string) count($defaults));
$check('fontOptions available', count(DesignTokenService::fontOptions()) === 4);

// sanitize: valid + invalid
$clean = DesignTokenService::sanitize([
    'color_primary' => '#112233',
    'font_base_size' => '17px',
    'heading_weight' => 800,
    'line_height' => 1.75,
    'color_bad' => 'not-a-color',
    'font_bad' => 'garbage',
    'bogus' => 'x',
]);
$check('sanitize keeps valid color', ($clean['color_primary'] ?? null) === '#112233');
$check('sanitize keeps valid length', ($clean['font_base_size'] ?? null) === '17px');
$check('sanitize keeps int number', ($clean['heading_weight'] ?? null) === 800);
$check('sanitize keeps float number', ($clean['line_height'] ?? null) === 1.75);
$check('sanitize drops invalid color', !isset($clean['color_bad']));
$check('sanitize drops invalid font', !isset($clean['font_bad']));
$check('sanitize drops unknown key', !isset($clean['bogus']));

// permissions
$check('canManage super_admin', DesignTokenService::canManage($actor, 'public'));
$check('canPublish super_admin', DesignTokenService::canPublish($actor, 'public'));
$check('allowedSurfaces = 5', count(DesignTokenService::allowedSurfaces($actor)) === 5);

$before = $service->resolved($surface);
$check('resolved uses defaults initially', $before['color_primary'] === $defaults['color_primary'], (string) $before['color_primary']);

// draft write (must not affect published output)
$draft = $service->saveDraft($actor, $surface, ['color_primary' => '#112233', 'radius_card' => '8px'], 'اختبار ذاتي');
$draftId = (int) ($draft['draft']['id'] ?? 0);
$check('saveDraft returns id', $draftId > 0, (string) $draftId);
$check('draftResolved reflects new color', $service->draftResolved($surface)['color_primary'] === '#112233');
$check('published untouched by draft', $service->resolved($surface)['color_primary'] === $defaults['color_primary']);

// publish
$service->publish($actor, $surface, $draftId);
$publishedAfter = $service->resolved($surface);
$check('publish updates resolved', $publishedAfter['color_primary'] === '#112233', (string) $publishedAfter['color_primary']);
$check('publish updates radius', $publishedAfter['radius_card'] === '8px', (string) $publishedAfter['radius_card']);

// css + head tags
$css = $service->cssBlock($surface);
$check('cssBlock contains new primary', str_contains($css, '--brand-navy:#112233'));
$check('cssBlock emits :root', str_contains($css, ':root{'));
$check('cssBlock has dark block (public)', str_contains($css, 'body.customer-page.public-dark{'));
$head = DesignTokenService::headTags($db, $surface);
$check('headTags emits style tag', str_contains($head, 'id="rihla-design-tokens"') && str_contains($head, '#112233'));
$check('headTags admin surface works', str_contains(DesignTokenService::headTags($db, 'admin'), 'data-design-surface="admin"'));
$check('headTags unknown surface empty', DesignTokenService::headTags($db, 'nope') === '');

// history + audit
$history = $service->history($surface, 25);
$check('history has entries', count($history) >= 2, (string) count($history));
$publishedRows = array_filter($history, static fn(array $r): bool => $r['status'] === 'published');
$check('exactly one published row', count($publishedRows) === 1, (string) count($publishedRows));

$audit = (int) $db->pdo()->query("SELECT COUNT(*) FROM audit_logs WHERE entity_type = 'design_theme'")->fetchColumn();
$check('audit_logs recorded design_theme', $audit >= 3, (string) $audit);

// restore from a previous revision
$oldest = $history[count($history) - 1]['id'] ?? 0;
if ($oldest) {
    $restored = $service->restore($actor, (int) $oldest);
    $check('restore creates a draft', (int) ($restored['draft']['id'] ?? 0) > 0);
}

// revert published back to defaults so the live site stays visually unchanged
$service->saveDraft($actor, $surface, [], 'إرجاع إلى الافتراضي بعد الاختبار');
$service->publish($actor, $surface);
$final = $service->resolved($surface);
$check('reverted to default color', $final['color_primary'] === $defaults['color_primary'], (string) $final['color_primary']);
$check('reverted to default radius', $final['radius_card'] === $defaults['radius_card'], (string) $final['radius_card']);

// report
$fail = 0;
foreach ($results as [$state, $label, $extra]) {
    if ($state === 'FAIL') $fail++;
    echo str_pad($state, 5) . ' | ' . $label . ($extra !== '' ? '  [' . $extra . ']' : '') . PHP_EOL;
}
echo PHP_EOL . ($fail === 0 ? 'ALL CHECKS PASSED' : ($fail . ' CHECK(S) FAILED')) . PHP_EOL;
exit($fail === 0 ? 0 : 1);
