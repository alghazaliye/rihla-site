<?php

declare(strict_types=1);

// مركز التصميم — «تحرير تصميم الموقع بالكامل».
// صفحة مستقلة (ليست جزءاً من SPA الإدارة) لضمان محرر مرئي مستقر مع معاينة حيّة للواجهة الحقيقية.
require_once __DIR__ . '/_layout.php';

use App\Includes\DesignTokenService;
use App\Includes\Security;

$context = requireAdminPage('design');
/** @var array<string, mixed> $user */
$user = $context['user'];

$allowedSurfaces = DesignTokenService::allowedSurfaces($user);
if ($allowedSurfaces === []) {
    adminForbidden($user, 'تحرير تصميم الموقع بالكامل');
}

$requestedSurface = (string) ($_GET['surface'] ?? 'public');
$activeSurface = in_array($requestedSurface, $allowedSurfaces, true) ? $requestedSurface : $allowedSurfaces[0];

$designService = new DesignTokenService($database);
$editorState = $designService->editorState($activeSurface);
$history = $designService->history($activeSurface, 25);
$canPublish = DesignTokenService::canPublish($user, $activeSurface);

/** @var array<string, mixed> $siteSettings */
$languageContext = $GLOBALS['languageService']->context();
$languageCode = (string) ($languageContext['code'] ?? 'ar');
$languageDirection = (string) ($languageContext['direction'] ?? 'rtl');
$bootstrapCss = (string) ($languageContext['bootstrap_css'] ?? 'https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.rtl.min.css');

// معاينة كل واجهة على صفحتها الحقيقية (نفس النطاق، لذا يمكن للمحرر حقن CSS مباشرة).
$previewUrls = [
    'public' => '../',
    'admin' => 'admin.php',
    'agent' => '../agent.php',
    'company' => 'admin.php',
    'customer' => '../customer.php',
];

$tokenDefinitions = DesignTokenService::tokenDefinitions();
$jsonFlags = JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_HEX_TAG | JSON_HEX_AMP | JSON_HEX_APOS | JSON_HEX_QUOT;
$bootstrapPayload = [
    'apiBase' => '../api/v1',
    'csrf' => Security::csrfToken(),
    'surface' => $activeSurface,
    'surfaces' => $allowedSurfaces,
    'surfaceLabels' => DesignTokenService::SURFACE_LABELS,
    'canPublish' => $canPublish,
    'schema' => DesignTokenService::schema(),
    'definitions' => $tokenDefinitions,
    'defaults' => DesignTokenService::defaults($activeSurface),
    'tokens' => $editorState['tokens'],
    'hasDraft' => (bool) $editorState['has_draft'],
    'previewUrls' => $previewUrls,
];
?>
<!doctype html>
<html lang="<?= Security::escape($languageCode) ?>" dir="<?= Security::escape($languageDirection) ?>">

<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="csrf-token" content="<?= Security::escape(Security::csrfToken()) ?>">
    <title>تحرير تصميم الموقع بالكامل | <?= Security::escape((string) ($siteSettings['site_name'] ?? 'هيّا نسافر')) ?></title>
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=IBM+Plex+Sans+Arabic:wght@300;400;500;600;700&family=Tajawal:wght@400;500;700;800;900&display=swap" rel="stylesheet">
    <link rel="stylesheet" href="<?= Security::escape($bootstrapCss) ?>">
    <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css">
    <link rel="stylesheet" href="../assets/css/app.css?v=20261226-09">
    <link rel="stylesheet" href="../assets/css/design-system.css?v=20261228-02">
    <link rel="stylesheet" href="../assets/css/apple-liquid-glass.css?v=20261228-09">
    <link rel="stylesheet" href="../assets/css/admin-design.css?v=20261228-01">
    <?= DesignTokenService::headTags($database ?? null, 'admin') ?>
</head>

<body class="dashboard-page design-center-page" data-language-code="<?= Security::escape($languageCode) ?>" data-language-direction="<?= Security::escape($languageDirection) ?>">
    <header class="design-center-topbar">
        <div class="design-center-brand">
            <span class="brand-mark"><i class="bi bi-palette-fill" aria-hidden="true"></i></span>
            <div>
                <h1>تحرير تصميم الموقع بالكامل</h1>
                <p>تحكّم مركزي في ألوان وخطوط ومسافات وأزرار كل واجهات المنصة — مع معاينة حيّة للواجهة الحقيقية.</p>
            </div>
        </div>
        <div class="design-center-topbar-actions">
            <a class="btn btn-outline" href="cms.php?section=pages"><i class="bi bi-arrow-right" aria-hidden="true"></i> إدارة المحتوى</a>
            <a class="btn btn-outline" href="admin.php"><i class="bi bi-grid-1x2" aria-hidden="true"></i> لوحة التحكم</a>
        </div>
    </header>

    <nav class="design-center-surfaces" role="tablist" aria-label="واجهات التصميم">
        <?php foreach ($allowedSurfaces as $surface): ?>
            <a class="design-surface-tab <?= $surface === $activeSurface ? 'active' : '' ?>"
               role="tab" aria-selected="<?= $surface === $activeSurface ? 'true' : 'false' ?>"
               href="design.php?surface=<?= Security::escape($surface) ?>">
                <?= Security::escape(DesignTokenService::SURFACE_LABELS[$surface] ?? $surface) ?>
            </a>
        <?php endforeach; ?>
    </nav>

    <div class="design-center-workspace">
        <aside class="design-center-panel" aria-label="لوحة التحرير">
            <div class="design-panel-status" id="design-status" role="status" aria-live="polite">
                <?= $editorState['has_draft'] ? 'توجد مسودة محفوظة غير منشورة.' : 'لا توجد تغييرات غير منشورة.' ?>
            </div>

            <div class="design-panel-groups">
                <?php foreach (DesignTokenService::schema() as $group): ?>
                    <?php
                    $groupScopes = (array) ($group['scopes'] ?? []);
                    if ($groupScopes !== [] && !in_array($activeSurface, $groupScopes, true)) {
                        continue;
                    }
                    ?>
                    <details class="design-group" open>
                        <summary><?= Security::escape((string) $group['label']) ?></summary>
                        <div class="design-group-body">
                            <?php foreach ($group['tokens'] as $token): ?>
                                <?php
                                $key = (string) $token['key'];
                                $type = (string) $token['type'];
                                $value = $editorState['tokens'][$key] ?? $token['default'];
                                $inputId = 'token-' . $key;
                                ?>
                                <div class="design-field" data-token-field="<?= Security::escape($key) ?>">
                                    <label for="<?= Security::escape($inputId) ?>"><?= Security::escape((string) $token['label']) ?></label>
                                    <?php if ($type === 'color'): ?>
                                        <div class="design-color-row">
                                            <input type="color" id="<?= Security::escape($inputId) ?>" data-token="<?= Security::escape($key) ?>"
                                                   value="<?= Security::escape(strlen((string) $value) === 7 ? (string) $value : (string) $token['default']) ?>">
                                            <input type="text" class="design-color-text" data-token-text="<?= Security::escape($key) ?>"
                                                   value="<?= Security::escape((string) $value) ?>" spellcheck="false" autocomplete="off">
                                        </div>
                                    <?php elseif ($type === 'font'): ?>
                                        <select id="<?= Security::escape($inputId) ?>" data-token="<?= Security::escape($key) ?>">
                                            <?php foreach (DesignTokenService::fontOptions() as $fontStack): ?>
                                                <option value="<?= Security::escape($fontStack) ?>" <?= (string) $value === $fontStack ? 'selected' : '' ?>><?= Security::escape(explode(',', $fontStack)[0]) ?></option>
                                            <?php endforeach; ?>
                                        </select>
                                    <?php elseif ($type === 'number'): ?>
                                        <?php $isInteger = ((float) ($token['step'] ?? 0)) >= 1; ?>
                                        <div class="design-range-row">
                                            <input type="range" id="<?= Security::escape($inputId) ?>" data-token="<?= Security::escape($key) ?>"
                                                   min="<?= Security::escape((string) $token['min']) ?>" max="<?= Security::escape((string) $token['max']) ?>"
                                                   step="<?= Security::escape((string) $token['step']) ?>" value="<?= Security::escape((string) $value) ?>">
                                            <output data-token-output="<?= Security::escape($key) ?>"><?= Security::escape((string) $value) ?></output>
                                        </div>
                                        <input type="hidden" data-token="<?= Security::escape($key) ?>" value="<?= Security::escape((string) $value) ?>" data-is-integer="<?= $isInteger ? '1' : '0' ?>" hidden>
                                    <?php else: ?>
                                        <input type="text" id="<?= Security::escape($inputId) ?>" data-token="<?= Security::escape($key) ?>"
                                               value="<?= Security::escape((string) $value) ?>" spellcheck="false" autocomplete="off">
                                    <?php endif; ?>
                                </div>
                            <?php endforeach; ?>
                        </div>
                    </details>
                <?php endforeach; ?>
            </div>

            <div class="design-panel-actions">
                <button type="button" class="btn btn-primary" id="design-save-draft"><i class="bi bi-save" aria-hidden="true"></i> حفظ مسودة</button>
                <button type="button" class="btn btn-success" id="design-publish" <?= $canPublish ? '' : 'disabled title="لا تملك صلاحية النشر"' ?>><i class="bi bi-cloud-arrow-up" aria-hidden="true"></i> نشر التعديلات</button>
                <button type="button" class="btn btn-outline" id="design-reset">إعادة تعيين</button>
                <button type="button" class="btn btn-outline btn-icon" id="design-undo" title="تراجع" aria-label="تراجع" disabled><i class="bi bi-arrow-counterclockwise" aria-hidden="true"></i></button>
                <button type="button" class="btn btn-outline btn-icon" id="design-redo" title="إعادة" aria-label="إعادة" disabled><i class="bi bi-arrow-clockwise" aria-hidden="true"></i></button>
            </div>

            <details class="design-history">
                <summary>سجل الإصدارات (<?= count($history) ?>)</summary>
                <ul class="design-history-list" id="design-history-list">
                    <?php foreach ($history as $revision): ?>
                        <li>
                            <div>
                                <b>#<?= (int) $revision['id'] ?></b>
                                <span class="design-history-status design-status-<?= Security::escape((string) $revision['status']) ?>"><?= ['published' => 'منشور', 'draft' => 'مسودة', 'archived' => 'مؤرشف'][(string) $revision['status']] ?? Security::escape((string) $revision['status']) ?></span>
                                <small><?= Security::escape((string) ($revision['updated_at'] ?? '')) ?></small>
                            </div>
                            <?php if ((string) $revision['status'] !== 'published'): ?>
                                <button type="button" class="btn btn-outline btn-sm" data-restore-version="<?= (int) $revision['id'] ?>">استعادة</button>
                            <?php endif; ?>
                        </li>
                    <?php endforeach; ?>
                    <?php if ($history === []): ?>
                        <li class="design-history-empty">لا توجد إصدارات بعد.</li>
                    <?php endif; ?>
                </ul>
            </details>
        </aside>

        <section class="design-center-preview" aria-label="معاينة الواجهة">
            <div class="design-preview-toolbar">
                <div class="design-preview-modes" role="tablist" aria-label="وضع المعاينة">
                    <button type="button" class="design-preview-mode active" data-preview-mode="live" role="tab" aria-selected="true"><i class="bi bi-eye" aria-hidden="true"></i> معاينة مباشرة</button>
                    <button type="button" class="design-preview-mode" data-preview-mode="compare" role="tab" aria-selected="false"><i class="bi bi-columns-gap" aria-hidden="true"></i> مقارنة قبل/بعد</button>
                </div>
                <div class="design-preview-devices" role="group" aria-label="حجم المعاينة">
                    <button type="button" class="design-device active" data-device="desktop" title="كمبيوتر"><i class="bi bi-display" aria-hidden="true"></i></button>
                    <button type="button" class="design-device" data-device="tablet" title="تابلت"><i class="bi bi-tablet-landscape" aria-hidden="true"></i></button>
                    <button type="button" class="design-device" data-device="mobile" title="جوال"><i class="bi bi-phone" aria-hidden="true"></i></button>
                    <button type="button" class="design-device" id="design-preview-reload" title="إعادة تحميل المعاينة"><i class="bi bi-arrow-clockwise" aria-hidden="true"></i></button>
                </div>
            </div>
            <div class="design-preview-stage" id="design-preview-stage" data-device="desktop">
                <div class="design-preview-frame" data-frame="live">
                    <span class="design-frame-badge">المعاينة الحيّة</span>
                    <iframe id="design-preview-live" title="معاينة الواجهة الحيّة" loading="lazy"></iframe>
                </div>
                <div class="design-preview-frame" data-frame="before" hidden>
                    <span class="design-frame-badge">قبل (المنشور)</span>
                    <iframe id="design-preview-before" title="المعاينة المنشورة" loading="lazy"></iframe>
                </div>
                <div class="design-preview-frame" data-frame="after" hidden>
                    <span class="design-frame-badge">بعد (المسودة)</span>
                    <iframe id="design-preview-after" title="معاينة المسودة" loading="lazy"></iframe>
                </div>
            </div>
        </section>
    </div>

    <script>
        window.RIHLA_DESIGN = <?= json_encode($bootstrapPayload, $jsonFlags) ?>;
    </script>
    <script src="../assets/js/apple-ui.js?v=20261212-01"></script>
    <script src="../assets/js/admin-design.js?v=20261228-02" defer></script>
</body>

</html>
