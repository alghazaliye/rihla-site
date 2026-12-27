<?php

declare(strict_types=1);
require_once __DIR__ . '/includes/bootstrap.php';
header('Cache-Control: no-store, no-cache, must-revalidate, private');
header('Pragma: no-cache');

use App\Includes\Auth;
use App\Includes\Security;

$languageService = $GLOBALS['languageService'];
$auth = new Auth($database);
$current = $auth->currentUser();
if ($current !== null) {
  header('Location: customer.php', true, 302);
  exit;
}
$siteSettings = (new \App\Includes\SiteSettingsService($database))->publicSettings((string) ($languageService->context()['code'] ?? 'ar'));
$siteName = (string) ($siteSettings['site_name_ar'] ?? 'هيّا نسافر');
$languageContext = $languageService->context();
$languageCode = (string) ($languageContext['code'] ?? 'ar');
$languageDirection = (string) ($languageContext['direction'] ?? 'rtl');
$bootstrapCss = (string) ($languageContext['bootstrap_css'] ?? 'https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.rtl.min.css');
$logoPath = (string) ($siteSettings['logo_path'] ?? '');
$policy = \App\Includes\PasswordPolicy::settings($database);
$policyCode = (string) ($policy['code'] ?? 'medium');
$policyMin = (int) ($policy['min_length'] ?? 10);
$policyDescription = (string) ($policy['description'] ?? '');
$seoTags = \App\Includes\Seo::tags([
  'site_name' => $siteName,
  'title' => 'استعادة كلمة المرور | هيّا نسافر',
  'description' => 'استعد كلمة مرور حسابك في هيّا نسافر عبر رمز تحقق آمن.',
  'path' => 'reset_password.php',
  'robots' => 'noindex,nofollow,noarchive',
]);
$logoHref = preg_match('#^uploads/[a-z0-9_/-]+\\.(?:jpg|jpeg|png|webp)$#i', $logoPath) === 1 ? Security::escape($logoPath) . '?v=' . rawurlencode((string) time()) : '';
?>
<!doctype html>
<html lang="<?= Security::escape($languageCode) ?>" dir="<?= Security::escape($languageDirection) ?>">

<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <meta name="csrf-token" content="<?= Security::escape(Security::csrfToken()) ?>">
  <?php if ($logoHref !== ''): ?>
    <link rel="icon" href="<?= $logoHref ?>"><?php endif; ?>
  <?= \App\Includes\Seo::brandHeadTags('') ?>
  <title>استعادة كلمة المرور | هيّا نسافر</title>
  <?= $seoTags ?>
  <link rel="preconnect" href="https://fonts.googleapis.com">
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
  <link href="https://fonts.googleapis.com/css2?family=IBM+Plex+Sans+Arabic:wght@300;400;500;600;700&family=Tajawal:wght@400;500;700;800;900&display=swap" rel="stylesheet">
  <link rel="stylesheet" href="<?= Security::escape($bootstrapCss) ?>">
  <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css">
  <link rel="stylesheet" href="assets/css/apple-liquid-glass.css?v=20261228-09">
  <script src="assets/js/apple-ui.js?v=20261212-01"></script>
  <style>
    :root {
      --rp-ink: #102b43;
      --rp-primary: #0B2D5D;
      --rp-blue: #007BFF;
      --rp-gold: #d89b35;
      --rp-muted: #668096;
      --rp-border: #dce6ef;
      --rp-surface: rgb(255 255 255/.92);
      --rp-field: #f9fbfd;
      --rp-danger: #b85c52;
      --rp-success: #0f7a55
    }

    * {
      box-sizing: border-box
    }

    body.reset-page {
      min-height: 100vh;
      margin: 0;
      display: grid;
      place-items: center;
      overflow-x: hidden;
      padding: 26px 16px;
      background: radial-gradient(circle at 8% 12%, rgb(30 136 201/.16), transparent 28%), radial-gradient(circle at 92% 88%, rgb(216 155 53/.14), transparent 28%), linear-gradient(145deg, #eef5f9, #fff 52%, #f4f7fa);
      font-family: Tajawal, system-ui, sans-serif;
      color: var(--rp-ink)
    }

    body.reset-page:before {
      content: "";
      position: fixed;
      inset: auto auto -180px -120px;
      width: 430px;
      height: 430px;
      border: 1px solid rgb(30 136 201/.13);
      border-radius: 50%;
      box-shadow: 0 0 0 34px rgb(30 136 201/.035), 0 0 0 70px rgb(30 136 201/.025);
      pointer-events: none
    }

    .rp-card {
      position: relative;
      width: min(520px, 100%);
      padding: 40px 42px 34px;
      border: 1px solid rgb(255 255 255/.9);
      border-radius: 28px;
      background: var(--rp-surface);
      box-shadow: 0 30px 75px rgb(16 47 78/.16);
      -webkit-backdrop-filter: blur(16px);
      backdrop-filter: blur(16px)
    }

    .rp-top {
      display: flex;
      align-items: center;
      justify-content: space-between;
      gap: 12px;
      margin-bottom: 22px
    }

    .rp-brand {
      display: flex;
      align-items: center;
      gap: 11px
    }

    .rp-logo {
      display: grid;
      place-items: center;
      width: 46px;
      height: 46px;
      border-radius: 15px;
      background: linear-gradient(145deg, #0B2D5D, #007BFF);
      color: #fff;
      box-shadow: 0 9px 18px rgb(23 74 126/.22);
      font-size: 1.3rem
    }

    .rp-logo img {
      width: 100%;
      height: 100%;
      padding: 8px;
      object-fit: contain;
      border-radius: inherit
    }

    .rp-brand b {
      display: block;
      font-size: 1.05rem;
      font-weight: 900
    }

    .rp-brand small {
      display: block;
      margin-top: 2px;
      color: var(--rp-muted);
      font-size: .74rem;
      font-weight: 700
    }

    .rp-theme {
      display: inline-flex;
      align-items: center;
      gap: 6px;
      padding: 8px 11px;
      border: 1px solid var(--rp-border);
      border-radius: 999px;
      background: rgb(255 255 255/.7);
      color: var(--rp-ink);
      font: 800 .72rem Tajawal, sans-serif;
      cursor: pointer
    }

    .rp-theme:hover {
      background: #fff
    }

    .rp-steps {
      display: flex;
      align-items: center;
      gap: 8px;
      margin: 0 0 22px;
      padding: 0;
      list-style: none
    }

    .rp-steps li {
      flex: 1;
      display: flex;
      align-items: center;
      gap: 8px;
      color: var(--rp-muted);
      font-size: .72rem;
      font-weight: 800
    }

    .rp-steps b {
      display: grid;
      place-items: center;
      width: 26px;
      height: 26px;
      flex: 0 0 auto;
      border: 1px solid var(--rp-border);
      border-radius: 50%;
      background: #fff;
      font-size: .75rem
    }

    .rp-steps li.active {
      color: var(--rp-primary)
    }

    .rp-steps li.active b {
      border-color: transparent;
      background: linear-gradient(135deg, #0B2D5D, #007BFF);
      color: #fff
    }

    .rp-steps li.done b {
      border-color: transparent;
      background: var(--rp-success);
      color: #fff
    }

    .rp-eyebrow {
      display: inline-flex;
      padding: 6px 11px;
      border-radius: 99px;
      background: #fff5df;
      color: #a86c17;
      font-size: .72rem;
      font-weight: 900
    }

    .rp-title {
      margin: 13px 0 7px;
      font-size: 1.62rem;
      letter-spacing: -.03em;
      color: var(--rp-ink)
    }

    .rp-desc {
      margin: 0;
      color: var(--rp-muted);
      font-size: .89rem;
      line-height: 1.85
    }

    .rp-account-status {
      margin: -3px 0 0;
      padding: 12px 14px;
      border: 1px solid #cfe2f1;
      border-radius: 13px;
      background: #f2f8fc;
      color: #41657d;
      font-size: .78rem;
      font-weight: 700;
      line-height: 1.75
    }

    .rp-account-status[data-state="error"] {
      border-color: #f0c5bd;
      background: #fff6f3;
      color: #9d443a
    }

    .rp-form {
      display: grid;
      gap: 15px;
      margin-top: 22px
    }

    .rp-form label {
      display: grid;
      gap: 7px;
      color: #405b70;
      font-size: .8rem;
      font-weight: 900
    }

    .rp-form input[type="text"],
    .rp-form input[type="email"],
    .rp-form input[type="tel"],
    .rp-form input[type="password"],
    .rp-form input[type="number"] {
      width: 100%;
      min-height: 50px;
      padding: 11px 14px;
      border: 1px solid var(--rp-border);
      border-radius: 12px;
      background: var(--rp-field);
      color: var(--rp-ink);
      font: inherit;
      outline: 0;
      transition: border-color .2s ease, box-shadow .2s ease, background .2s ease
    }

    .rp-form input:focus {
      border-color: var(--rp-blue);
      background: #fff;
      box-shadow: 0 0 0 4px rgb(30 136 201/.12)
    }

    .rp-form input#rp-identifier {
      min-height: 56px;
      padding-inline: 16px;
      font-size: .96rem;
      letter-spacing: .01em
    }

    .rp-input-wrap {
      position: relative;
      display: block
    }

    .rp-input-wrap input {
      padding-inline-start: 62px
    }

    .rp-toggle {
      position: absolute;
      inset-inline-start: 9px;
      top: 50%;
      transform: translateY(-50%);
      border: 0;
      border-radius: 8px;
      background: transparent;
      color: var(--rp-primary);
      padding: 6px 8px;
      font: 800 .73rem Tajawal, sans-serif;
      cursor: pointer
    }

    .rp-note {
      margin: 6px 0 0;
      color: var(--rp-muted);
      font-size: .72rem;
      font-weight: 700
    }

    .rp-channels {
      display: grid;
      gap: 9px
    }

    .rp-channel {
      display: flex;
      align-items: center;
      gap: 11px;
      padding: 12px 14px;
      border: 1px solid var(--rp-border);
      border-radius: 13px;
      background: var(--rp-field);
      cursor: pointer;
      font-size: .85rem;
      font-weight: 800;
      color: var(--rp-ink)
    }

    .rp-channel input {
      accent-color: var(--rp-blue);
      width: 17px;
      height: 17px
    }

    .rp-channel i {
      color: var(--rp-blue);
      font-size: 1.05rem
    }

    .rp-strength {
      display: grid;
      grid-template-columns: repeat(4, 1fr);
      gap: 5px;
      margin-top: 9px
    }

    .rp-strength span {
      height: 5px;
      border-radius: 99px;
      background: #e2e8f0;
      transition: background .2s ease
    }

    .rp-strength[data-score="1"] span:nth-child(-n+1) {
      background: #ef4444
    }

    .rp-strength[data-score="2"] span:nth-child(-n+2) {
      background: #f59e0b
    }

    .rp-strength[data-score="3"] span:nth-child(-n+3) {
      background: #10b981
    }

    .rp-strength[data-score="4"] span {
      background: #059669
    }

    .rp-countdown {
      padding: 10px 12px;
      border-radius: 10px;
      background: #eff6ff;
      color: #1d4ed8;
      text-align: center;
      font-size: .8rem;
      font-weight: 900
    }

    .rp-submit {
      width: 100%;
      min-height: 52px;
      margin-top: 4px;
      border: 0;
      border-radius: 13px;
      background: linear-gradient(135deg, #0B2D5D, #007BFF);
      box-shadow: 0 11px 21px rgb(23 74 126/.22);
      color: #fff;
      font: 900 .95rem Tajawal, sans-serif;
      cursor: pointer;
      transition: transform .2s ease, box-shadow .2s ease, background .2s ease
    }

    .rp-submit:hover:not(:disabled) {
      transform: translateY(-2px);
      box-shadow: 0 15px 28px rgb(23 74 126/.28)
    }

    .rp-submit:active {
      transform: scale(.98)
    }

    .rp-submit:disabled {
      cursor: wait;
      opacity: .65
    }

    .rp-linkish {
      border: 0;
      background: transparent;
      color: var(--rp-primary);
      font: 900 .82rem Tajawal, sans-serif;
      cursor: pointer;
      text-decoration: underline;
      text-underline-offset: 3px
    }

    .rp-linkish:disabled {
      color: var(--rp-muted);
      cursor: not-allowed;
      text-decoration: none
    }

    .rp-actions {
      display: grid;
      gap: 12px;
      margin-top: 3px
    }

    .rp-message {
      min-height: 22px;
      margin: 14px 0 0;
      font-size: .82rem;
      font-weight: 800;
      color: var(--rp-danger);
      line-height: 1.7
    }

    .rp-message[data-state="success"] {
      color: var(--rp-success)
    }

    .rp-message[data-state="info"] {
      color: var(--rp-primary)
    }

    .rp-hint {
      margin: 20px 0 0;
      padding-top: 16px;
      border-top: 1px solid #edf2f6;
      text-align: center;
      color: var(--rp-muted);
      font-size: .8rem
    }

    .rp-hint a {
      color: var(--rp-primary);
      font-weight: 900;
      text-decoration: none
    }

    .rp-hint a:hover {
      text-decoration: underline;
      text-underline-offset: 3px
    }

    .rp-dest {
      margin: 0 0 4px;
      padding: 11px 13px;
      border: 1px solid var(--rp-border);
      border-radius: 12px;
      background: var(--rp-field);
      color: var(--rp-ink);
      font-size: .84rem;
      font-weight: 800;
      text-align: center
    }

    .rp-otp-input {
      letter-spacing: .5em;
      text-align: center;
      font-size: 1.35rem;
      font-weight: 900;
      direction: ltr
    }

    /* الوضع الليلي */
    body.reset-page.rp-dark {
      background: radial-gradient(circle at 8% 12%, rgb(30 136 201/.18), transparent 28%), linear-gradient(145deg, #071523, #0f2235 54%, #10283d);
      color: #e2e8f0
    }

    .rp-dark .rp-card {
      border-color: #24415d;
      background: #12243a;
      box-shadow: 0 30px 75px rgb(0 0 0/.35)
    }

    .rp-dark .rp-brand b,
    .rp-dark .rp-title {
      color: #f8fafc
    }

    .rp-dark .rp-brand small,
    .rp-dark .rp-desc,
    .rp-dark .rp-hint,
    .rp-dark .rp-note {
      color: #9fb2c7
    }

    .rp-dark .rp-steps li {
      color: #8296ab
    }

    .rp-dark .rp-steps li.active {
      color: #7dd3fc
    }

    .rp-dark .rp-steps b {
      background: #0d1c2e;
      border-color: #29445f;
      color: #cbd5e1
    }

    .rp-dark .rp-steps li.active b {
      background: linear-gradient(135deg, #0B2D5D, #007BFF);
      color: #fff
    }

    .rp-dark .rp-steps li.done b {
      background: #0f7a55
    }

    .rp-dark .rp-form label {
      color: #cbd5e1
    }

    .rp-dark .rp-form input {
      border-color: #29445f;
      background: #0d1c2e;
      color: #f8fafc
    }

    .rp-dark .rp-form input:focus {
      background: #10253d;
      border-color: #4da3d8
    }

    .rp-dark .rp-toggle {
      color: #7dd3fc
    }

    .rp-dark .rp-channel {
      border-color: #29445f;
      background: #0d1c2e;
      color: #e2e8f0
    }

    .rp-dark .rp-channel i {
      color: #7dd3fc
    }

    .rp-dark .rp-countdown {
      background: #0e2a45;
      color: #7dd3fc
    }

    .rp-dark .rp-dest {
      border-color: #29445f;
      background: #0d1c2e;
      color: #e2e8f0
    }

    .rp-dark .rp-hint {
      border-color: #29445f
    }

    .rp-dark .rp-hint a,
    .rp-dark .rp-linkish {
      color: #7dd3fc
    }

    .rp-dark .rp-account-status {
      border-color: #29445f;
      background: #0d1c2e;
      color: #b6d0df
    }

    .rp-dark .rp-account-status[data-state="error"] {
      border-color: #74404c;
      background: #351e27;
      color: #ffc5ce
    }

    .rp-dark .rp-theme {
      border-color: #3a5873;
      background: #18324b;
      color: #e2e8f0
    }

    .rp-dark .rp-strength span {
      background: #29445f
    }

    @media(max-width:520px) {
      .rp-card {
        padding: 30px 22px 26px;
        border-radius: 22px
      }

      .rp-title {
        font-size: 1.42rem
      }

      .rp-steps li span {
        display: none
      }
    }
  </style>
</head>

<body class="reset-page" data-api-base="api/v1" data-language-direction="<?= Security::escape($languageDirection) ?>" data-policy-code="<?= Security::escape($policyCode) ?>" data-policy-min="<?= (int) $policyMin ?>">
  <main class="rp-card">
    <div class="rp-top">
      <div class="rp-brand"><span class="rp-logo"><?= $logoHref !== '' ? '<img src="' . $logoHref . '" alt="' . Security::escape($siteName) . '">' : '🚌' ?></span><span><b><?= Security::escape($siteName) ?></b><small>استعادة كلمة المرور</small></span></div>
      <button class="rp-theme" id="rp-theme-toggle" type="button" aria-label="تفعيل الوضع الليلي"><span class="rp-theme-icon">◐</span><span class="rp-theme-label">ليلي</span></button>
    </div>
    <ol class="rp-steps" id="rp-steps">
      <li data-step="1" class="active"><b>1</b><span>تحديد الحساب</span></li>
      <li data-step="2"><b>2</b><span>التحقق</span></li>
      <li data-step="3"><b>3</b><span>كلمة مرور جديدة</span></li>
    </ol>

    <section id="rp-stage-1" class="rp-stage">
      <span class="rp-eyebrow">الخطوة الأولى</span>
      <h1 class="rp-title">نسيت كلمة المرور؟</h1>
      <p class="rp-desc">أدخل البريد الإلكتروني أو رقم الهاتف المسجل. سيتحقق النظام من أن الحساب عميل ومفعل، ثم يرسل الرمز تلقائيًا عبر القناة المناسبة.</p>
      <form class="rp-form" id="rp-account-form" novalidate>
        <label>البريد الإلكتروني أو رقم الهاتف
          <input id="rp-identifier" name="identifier" type="text" autocomplete="username" inputmode="email" placeholder="name@example.com أو 777000000" required>
        </label>
        <p class="rp-account-status" id="rp-account-status">البريد المفعل يُرسل إليه الرمز مباشرة. للهاتف سيستخدم واتساب أو الرسائل النصية إذا كانت القناة مفعلة.</p>
        <button class="rp-submit" type="submit" id="rp-account-submit"><i class="bi bi-shield-check"></i> تحقق وأرسل الرمز</button>
      </form>
      <p class="rp-hint">تذكرت كلمة المرور؟ <a href="login.php">رجوع لتسجيل الدخول</a></p>
    </section>

    <section id="rp-stage-2" class="rp-stage" hidden>
      <span class="rp-eyebrow">الخطوة الثانية</span>
      <h1 class="rp-title">أدخل رمز التحقق</h1>
      <p class="rp-desc">إن كانت البيانات مطابقة لحساب مسجّل فسيصلك رمز التحقق. أدخل الرمز لإكمال العملية.</p>
      <p class="rp-dest" id="rp-dest"></p>
      <form class="rp-form" id="rp-otp-form" novalidate>
        <label>رمز التحقق
          <input class="rp-otp-input" id="rp-code" name="code" inputmode="numeric" autocomplete="one-time-code" pattern="[0-9]{4,8}" maxlength="8" placeholder="______" required>
        </label>
        <div class="rp-countdown" id="rp-countdown"></div>
        <button class="rp-submit" type="submit" id="rp-otp-submit">تحقق</button>
      </form>
      <div class="rp-actions">
        <button class="rp-linkish" type="button" id="rp-resend" disabled>إعادة إرسال الرمز</button>
        <div id="rp-channel-switch" hidden></div>
        <button class="rp-linkish" type="button" id="rp-back-1">تغيير البيانات</button>
      </div>
    </section>

    <section id="rp-stage-3" class="rp-stage" hidden>
      <span class="rp-eyebrow">الخطوة الثالثة</span>
      <h1 class="rp-title">تعيين كلمة مرور جديدة</h1>
      <p class="rp-desc">اختر كلمة مرور قوية لم تستخدمها من قبل. <?= Security::escape($policyDescription) ?></p>
      <form class="rp-form" id="rp-password-form" novalidate>
        <label>كلمة المرور الجديدة
          <span class="rp-input-wrap">
            <input id="rp-password" name="password" type="password" autocomplete="new-password" placeholder="أدخل كلمة المرور الجديدة" required>
            <button class="rp-toggle" type="button" data-toggle="rp-password" aria-label="إظهار كلمة المرور">إظهار</button>
          </span>
        </label>
        <div class="rp-strength" id="rp-strength" data-score="0" aria-hidden="true"><span></span><span></span><span></span><span></span></div>
        <label>تأكيد كلمة المرور
          <span class="rp-input-wrap">
            <input id="rp-confirm" name="confirm_password" type="password" autocomplete="new-password" placeholder="أعد كتابة كلمة المرور" required>
            <button class="rp-toggle" type="button" data-toggle="rp-confirm" aria-label="إظهار كلمة المرور">إظهار</button>
          </span>
        </label>
        <button class="rp-submit" type="submit" id="rp-password-submit">حفظ كلمة المرور</button>
      </form>
      <p class="rp-hint">تذكرت كلمة المرور؟ <a href="login.php">رجوع لتسجيل الدخول</a></p>
    </section>

    <p class="rp-message" id="rp-message" aria-live="polite"></p>
  </main>
  <script>
    const message = document.getElementById('rp-message');
    const stages = [1, 2, 3].map((n) => document.getElementById('rp-stage-' + n));
    const steps = document.getElementById('rp-steps');
    const csrf = document.querySelector('meta[name="csrf-token"]').content;
    const apiEndpoint = new URL('api/v1/index.php', location.href);
    const state = { identifier: '', channel: '', challengeId: '', verifiedId: '', accountFound: true, expiresAt: 0, resendAt: 0 };

    const setMessage = (text, kind = 'error') => { message.textContent = text || ''; message.dataset.state = kind; };
    const apiCall = async (route, options = {}) => {
      const url = new URL(apiEndpoint.href);
      url.searchParams.set('route', route);
      if (options.query) Object.entries(options.query).forEach(([key, value]) => { if (value !== undefined && value !== null && value !== '') url.searchParams.set(key, String(value)); });
      const response = await fetch(url.href, {
        credentials: 'same-origin',
        headers: { 'Content-Type': 'application/json', 'Accept': 'application/json', 'X-CSRF-Token': csrf, ...(options.headers || {}) },
        ...options
      });
      let payload = {};
      try { payload = await response.json(); } catch (_error) { }
      if (!response.ok || !payload.success) { const error = new Error(payload.message || 'تعذر إتمام العملية.'); error.code = payload.error_code || ''; error.retryAfter = payload.details?.retry_after; throw error; }
      return payload;
    };

    const gotoStage = (n) => {
      stages.forEach((section, index) => { section.hidden = index + 1 !== n; });
      steps.querySelectorAll('li').forEach((li) => {
        const step = Number(li.dataset.step);
        li.classList.toggle('active', step === n);
        li.classList.toggle('done', step < n);
      });
      window.scrollTo({ top: 0, behavior: 'smooth' });
    };

    // الوضع الليلي: يستخدم وحدة التحكم الموحدة للمظهر (تلقائي / نهاري / ليلي)
    const themeToggle = document.getElementById('rp-theme-toggle');
    if (window.RihlaAppleTheme) {
      window.RihlaAppleTheme.sync();
      themeToggle?.addEventListener('click', () => window.RihlaAppleTheme.toggle());
    } else {
      const applyTheme = (theme) => {
        const dark = theme === 'dark';
        document.body.classList.toggle('rp-dark', dark);
        if (themeToggle) {
          themeToggle.querySelector('.rp-theme-label').textContent = dark ? 'نهاري' : 'ليلي';
          themeToggle.querySelector('.rp-theme-icon').textContent = dark ? '☀' : '◐';
          themeToggle.setAttribute('aria-label', dark ? 'تفعيل الوضع النهاري' : 'تفعيل الوضع الليلي');
        }
      };
      applyTheme(localStorage.getItem('rihla-theme') || 'light');
      themeToggle?.addEventListener('click', () => { const next = document.body.classList.contains('rp-dark') ? 'light' : 'dark'; localStorage.setItem('rihla-theme', next); applyTheme(next); });
    }

    const maskIdentifier = (value) => {
      const text = String(value || '');
      if (text.includes('@')) { const [name, domain] = text.split('@'); return (name.slice(0, 2) || '') + '•••@' + (domain || ''); }
      return text.length > 4 ? '•••' + text.slice(-4) : text;
    };

    const identifierInput = document.getElementById('rp-identifier');
    const accountStatus = document.getElementById('rp-account-status');
    identifierInput.addEventListener('input', () => {
      const value = identifierInput.value.trim();
      accountStatus.textContent = value.includes('@')
        ? 'سيتم التحقق من البريد وحالة حساب العميل، ثم إرسال الرمز إلى البريد مباشرة إذا كان الحساب مفعلًا.'
        : 'سيتم التحقق من رقم الهاتف وحالة حساب العميل، ثم استخدام واتساب أو الرسائل النصية إذا كانت القناة مفعلة.';
      accountStatus.dataset.state = '';
    });

    document.querySelectorAll('[data-toggle]').forEach((button) => {
      button.addEventListener('click', () => {
        const input = document.getElementById(button.dataset.toggle);
        if (!input) return;
        const visible = input.type === 'text';
        input.type = visible ? 'password' : 'text';
        button.textContent = visible ? 'إظهار' : 'إخفاء';
        button.setAttribute('aria-label', visible ? 'إظهار كلمة المرور' : 'إخفاء كلمة المرور');
      });
    });

    const strengthNode = document.getElementById('rp-strength');
    const passwordInput = document.getElementById('rp-password');
    const paintStrength = () => {
      const value = String(passwordInput.value || '');
      const length = Array.from(value).length;
      let score = 0;
      if (length >= 6) score++;
      if (length >= 10) score++;
      if (/[A-Za-z]/.test(value) && /\d/.test(value)) score++;
      if (/[^A-Za-z0-9]/.test(value) || length >= 14) score++;
      strengthNode.dataset.score = String(Math.min(score, 4));
    };
    passwordInput.addEventListener('input', paintStrength);
    paintStrength();

    document.getElementById('rp-account-form').addEventListener('submit', async (event) => {
      event.preventDefault();
      setMessage('');
      const identifier = identifierInput.value.trim();
      if (identifier.length < 4) { setMessage('أدخل البريد الإلكتروني أو رقم الهاتف.'); return; }
      const submit = document.getElementById('rp-account-submit');
      submit.disabled = true;
      const originalLabel = submit.textContent;
      submit.textContent = 'جارٍ الإرسال…';
      state.identifier = identifier;
      try {
        const result = await apiCall('auth/otp/password-reset/request', { method: 'POST', body: JSON.stringify({ identifier }) });
        startOtpStage(result.data || {});
      } catch (error) {
        const messages = {
          ACCOUNT_NOT_FOUND: 'البريد الإلكتروني أو رقم الهاتف غير مسجل في قاعدة البيانات.',
          CUSTOMER_ACCOUNT_REQUIRED: 'هذا الحساب موجود لكنه ليس حساب عميل.',
          ACCOUNT_INACTIVE: 'حساب العميل غير مفعل حاليًا. تواصل مع إدارة المنصة.',
          OTP_EMAIL_NOT_CONFIGURED: 'إرسال رمز البريد الإلكتروني غير مفعل حاليًا. يرجى تفعيل إعدادات البريد من لوحة الإدارة.',
          OTP_PHONE_CHANNEL_UNAVAILABLE: 'التحقق عبر واتساب والرسائل النصية غير مفعل حاليًا أو ما زال قيد التطوير.',
          OTP_DELIVERY_FAILED: 'تعذر إرسال الرمز. تحقق من إعدادات مزود البريد أو راجع مجلد البريد غير المرغوب فيه.'
        };
        const text = messages[error.code] || error.message || 'تعذر إرسال رمز التحقق.';
        setMessage(text);
        accountStatus.textContent = text;
        accountStatus.dataset.state = 'error';
      } finally {
        submit.disabled = false;
        submit.textContent = originalLabel;
      }
    });

    let otpTimer = null;
    let resendTimer = null;
    const clearTimers = () => { if (otpTimer) clearInterval(otpTimer); if (resendTimer) clearInterval(resendTimer); otpTimer = null; resendTimer = null; };

    const startOtpStage = (data) => {
      clearTimers();
      state.challengeId = String(data.challenge_id || '') || '0'.repeat(64);
      state.accountFound = data.account_found !== false;
      state.expiresAt = Date.parse(String(data.expires_at || '').replace(' ', 'T')) || (Date.now() + 300000);
      state.resendAt = Date.now() + Number(data.resend_after_seconds || 60) * 1000;
      document.getElementById('rp-dest').textContent = state.accountFound
        ? `تم إرسال رمز التحقق إلى ${data.destination || 'الجهة المسجلة'}`
        : 'إن كان الحساب مسجلًا فقد تم إرسال رمز التحقق. تحقق من بريدك أو رسائلك.';
      const switchBox = document.getElementById('rp-channel-switch');
      const available = Array.isArray(data.available_channels) ? data.available_channels : [];
      if (false && available.length > 1) {
        switchBox.hidden = false;
        switchBox.innerHTML = '<label style="margin-bottom:8px;color:inherit;font-size:.8rem;font-weight:800">إرسال عبر طريقة أخرى</label>' + available.map((item) => `<label class="rp-channel"><input type="radio" name="rp-switch" value="${item.channel}" ${item.channel === (data.channel || state.channel) ? 'checked' : ''}><i class="bi ${channelIcon(item.channel)}"></i><span>${item.label || channelLabel(item.channel)}</span></label>`).join('');
        switchBox.querySelectorAll('input[name="rp-switch"]').forEach((radio) => radio.addEventListener('change', async () => { await requestChannel(radio.value); }));
      } else { switchBox.hidden = true; switchBox.innerHTML = ''; }
      gotoStage(2);
      document.getElementById('rp-code').value = '';
      const countdown = document.getElementById('rp-countdown');
      const tick = () => { const left = Math.max(0, Math.ceil((state.expiresAt - Date.now()) / 1000)); countdown.textContent = left ? `تنتهي صلاحية الرمز خلال ${Math.floor(left / 60)}:${String(left % 60).padStart(2, '0')}` : 'انتهت صلاحية رمز التحقق، اطلب رمزًا جديدًا.'; if (left < 1) clearTimers(); };
      tick(); otpTimer = setInterval(tick, 1000);
      const resend = document.getElementById('rp-resend');
      const tickResend = () => { const left = Math.max(0, Math.ceil((state.resendAt - Date.now()) / 1000)); resend.disabled = left > 0; resend.textContent = left ? `إعادة الإرسال بعد ${left} ثانية` : 'إعادة إرسال الرمز'; };
      tickResend(); resendTimer = setInterval(tickResend, 1000);
      document.getElementById('rp-code').focus();
    };

    const requestChannel = async (channel) => {
      if (!channel || channel === state.channel) return;
      setMessage('');
      try {
        const result = await apiCall('auth/otp/password-reset/request', { method: 'POST', body: JSON.stringify({ identifier: state.identifier, channel }) });
        state.channel = channel;
        startOtpStage(result.data || {});
      } catch (error) { setMessage(error.message || 'تعذر تغيير طريقة الإرسال.'); }
    };

    document.getElementById('rp-resend').addEventListener('click', async () => {
      const resend = document.getElementById('rp-resend');
      if (resend.disabled || !state.accountFound) return;
      setMessage('');
      try {
        const result = await apiCall('auth/otp/resend', { method: 'POST', body: JSON.stringify({ challenge_id: state.challengeId }) });
        state.resendAt = Date.now() + Number(result.data?.resend_after_seconds || 60) * 1000;
        state.expiresAt = Date.parse(String(result.data?.expires_at || '').replace(' ', 'T')) || state.expiresAt;
        setMessage('تمت إعادة إرسال رمز التحقق.', 'success');
      } catch (error) {
        setMessage(error.message || 'تعذر إعادة إرسال الرمز.');
        if (error.retryAfter) { state.resendAt = Date.now() + Number(error.retryAfter) * 1000; }
      }
    });

    document.getElementById('rp-back-1').addEventListener('click', () => { clearTimers(); setMessage(''); gotoStage(1); });

    document.getElementById('rp-otp-form').addEventListener('submit', async (event) => {
      event.preventDefault();
      setMessage('');
      const code = String(document.getElementById('rp-code').value || '').trim();
      if (!/^[0-9]{4,8}$/.test(code)) { setMessage('أدخل رمز التحقق المكوّن من أرقام.'); return; }
      const submit = document.getElementById('rp-otp-submit');
      submit.disabled = true;
      const originalLabel = submit.textContent;
      submit.textContent = 'جارٍ التحقق…';
      try {
        const result = await apiCall('auth/otp/verify', { method: 'POST', body: JSON.stringify({ challenge_id: state.challengeId, code }) });
        if (result.data?.purpose === 'password_reset' && result.data?.verified) {
          state.verifiedId = state.challengeId;
          clearTimers();
          gotoStage(3);
          passwordInput.focus();
        } else {
          setMessage('تعذر تأكيد رمز الاستعادة. حاول مرة أخرى.');
        }
      } catch (error) {
        setMessage(error.message || 'رمز التحقق غير صحيح.');
      } finally {
        submit.disabled = false;
        submit.textContent = originalLabel;
      }
    });

    document.getElementById('rp-password-form').addEventListener('submit', async (event) => {
      event.preventDefault();
      setMessage('');
      if (!state.verifiedId) { setMessage('يجب إكمال التحقق أولًا قبل تعيين كلمة المرور.'); gotoStage(2); return; }
      const password = String(passwordInput.value || '');
      const confirm = String(document.getElementById('rp-confirm').value || '');
      const policyCode = document.body.dataset.policyCode || 'medium';
      const policyMin = Number(document.body.dataset.policyMin || 0);
      const policyError = validatePolicy(password, policyCode, policyMin);
      if (policyError) { setMessage(policyError); return; }
      if (password !== confirm) { setMessage('كلمتا المرور غير متطابقتين.'); return; }
      const submit = document.getElementById('rp-password-submit');
      submit.disabled = true;
      const originalLabel = submit.textContent;
      submit.textContent = 'جارٍ الحفظ…';
      try {
        await apiCall('auth/password/reset', { method: 'POST', body: JSON.stringify({ challenge_id: state.verifiedId, password }) });
        state.verifiedId = '';
        setMessage('تم تغيير كلمة المرور بنجاح. سيتم توجيهك لتسجيل الدخول…', 'success');
        stages.forEach((section) => { section.hidden = true; });
        setTimeout(() => { location.replace('login.php?reset=1'); }, 1600);
      } catch (error) {
        setMessage(error.message || 'تعذر تغيير كلمة المرور.');
        submit.disabled = false;
        submit.textContent = originalLabel;
      }
    });

    const validatePolicy = (password, code, minLength) => {
      const length = Array.from(String(password || '')).length;
      if (code === 'numeric') return /^\d+$/.test(password) ? '' : 'كلمة المرور يجب أن تكون أرقامًا فقط.';
      if (code === 'optional') return length > 0 ? '' : 'اكتب كلمة المرور.';
      if (code === 'complex') { const min = minLength > 0 ? minLength : 12; if (length < min) return `كلمة المرور يجب أن تكون ${min} حرفًا على الأقل.`; return (/[a-z]/.test(password) && /[A-Z]/.test(password) && /\d/.test(password) && /[^A-Za-z\d]/.test(password)) ? '' : 'يجب أن تحتوي كلمة المرور حرفًا كبيرًا وصغيرًا ورقمًا ورمزًا.'; }
      if (code === 'normal') { const min = minLength > 0 ? minLength : 8; return length < min ? `كلمة المرور يجب أن تكون ${min} أحرف على الأقل.` : ''; }
      const min = minLength > 0 ? minLength : 10;
      if (length < min) return `كلمة المرور يجب أن تكون ${min} أحرف على الأقل.`;
      return (/[A-Za-z]/.test(password) && /\d/.test(password)) ? '' : 'يجب أن تحتوي كلمة المرور على حروف وأرقام.';
    };

    // ضمان عدم إظهار مرحلة كلمة المرور عند فتح الرابط مباشرة.
    gotoStage(1);
  </script>
</body>

</html>
