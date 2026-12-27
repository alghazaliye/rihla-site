<?php
declare(strict_types=1);

require __DIR__ . '/_layout.php';

ob_start();
renderAdminPage(requireAdminPage('settings'));
$html = (string) ob_get_clean();
$style = <<<'HTML'
<style id="settings-order-style">
  #app[data-admin-page="settings"] #dash-page {
    display: flex;
    flex-direction: column;
    gap: 18px;
  }
  .settings-navigation,
  .settings-related-navigation {
    margin: 0;
  }
  .settings-groups {
    display: flex;
    flex-direction: column;
    gap: 22px;
  }
  .settings-group + .settings-group {
    padding-top: 18px;
    border-top: 1px solid var(--apple-border, var(--border-color));
  }
  .settings-group h4 {
    margin: 0 0 12px;
    color: var(--text-main);
    font-size: .96rem;
    font-weight: 700;
  }
  .settings-section-grid,
  .settings-related-grid {
    display: grid;
    grid-template-columns: repeat(auto-fit, minmax(min(100%, 220px), 1fr));
    gap: 10px;
    padding: 0;
  }
  .settings-section-grid {
    overflow: visible;
  }
  .settings-section-card,
  .settings-related-card {
    box-sizing: border-box;
    min-width: 0;
    min-height: 84px;
    display: grid;
    grid-template-columns: 42px minmax(0, 1fr);
    align-items: center;
    gap: 12px;
    padding: 14px;
    border: 1px solid var(--apple-border-strong, var(--border-color));
    border-radius: 16px;
    background: var(--apple-glass-bg, var(--bg-card));
    color: inherit;
    text-align: right;
    text-decoration: none;
    -webkit-backdrop-filter: var(--apple-blur, blur(18px));
    backdrop-filter: var(--apple-blur, blur(18px));
    transition: border-color .18s ease, background-color .18s ease, box-shadow .18s ease, transform .18s ease;
  }
  .settings-card-icon,
  .settings-related-card > i {
    width: 42px;
    height: 42px;
    display: inline-grid;
    place-items: center;
    border-radius: 13px;
    background: color-mix(in srgb, var(--primary) 12%, transparent);
    color: var(--primary);
    font-size: 1.15rem;
  }
  .settings-card-copy,
  .settings-related-card > span {
    min-width: 0;
    display: flex;
    flex-direction: column;
    gap: 4px;
  }
  .settings-section-card b,
  .settings-related-card b {
    display: block;
    color: var(--text-main);
    font-size: .95rem;
    line-height: 1.4;
  }
  .settings-section-card small,
  .settings-related-card small {
    display: block;
    color: var(--text-muted);
    font-size: .78rem;
    line-height: 1.5;
  }
  .settings-section-card:hover,
  .settings-related-card:hover {
    transform: translateY(-2px);
    border-color: var(--primary);
    box-shadow: 0 6px 18px rgba(0, 0, 0, .08);
  }
  .settings-section-card:focus-visible,
  .settings-related-card:focus-visible {
    outline: 3px solid color-mix(in srgb, var(--primary) 42%, transparent);
    outline-offset: 2px;
  }
  .settings-section-card.active {
    border-color: var(--primary);
    background: color-mix(in srgb, var(--primary) 9%, var(--apple-glass-bg, var(--bg-card)));
    box-shadow: 0 5px 16px color-mix(in srgb, var(--primary) 13%, transparent);
  }
  .settings-section-card.active b {
    color: var(--primary);
  }
  .settings-section-card.active .settings-card-icon {
    background: color-mix(in srgb, var(--primary) 18%, transparent);
  }
  @media (max-width: 768px) {
    .settings-section-grid,
    .settings-related-grid {
      grid-template-columns: repeat(2, minmax(0, 1fr));
      gap: 8px;
    }
    .settings-section-card,
    .settings-related-card {
      min-height: 78px;
      grid-template-columns: 36px minmax(0, 1fr);
      gap: 9px;
      padding: 11px;
    }
    .settings-card-icon,
    .settings-related-card > i {
      width: 36px;
      height: 36px;
      font-size: 1rem;
    }
    .settings-section-card b,
    .settings-related-card b {
      font-size: .86rem;
    }
    .settings-section-card small,
    .settings-related-card small {
      font-size: .72rem;
    }
  }
  @media (max-width: 480px) {
    .settings-section-grid,
    .settings-related-grid {
      grid-template-columns: minmax(0, 1fr);
    }
  }
  @media (prefers-reduced-motion: reduce) {
    .settings-section-card,
    .settings-related-card {
      transition: none;
    }
  }
  /* صفحة الإعدادات لا تعرض أي رابط أو زر خاص بتصميم الموقع؛ مكانه الوحيد system_setup.php?section=design. */
  #app[data-admin-page="settings"] [data-system-setup],
  #app[data-admin-page="settings"] a[href*="system_setup.php"],
  #app[data-admin-page="settings"] a[href*="section=design"] {
    display: none !important;
  }
</style>
HTML;
echo preg_replace('/<\/head>/i', $style . '</head>', $html, 1) ?? $html;
