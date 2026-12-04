<?php
declare(strict_types=1);

require __DIR__ . '/_layout.php';

ob_start();
renderAdminPage(requireAdminPage('settings'));
$html = (string) ob_get_clean();
$style = '<style id="settings-order-style">
  #app[data-admin-page="settings"] #dash-page {
    display: flex;
    flex-direction: column;
    gap: 20px;
  }
  .settings-navigation {
    margin-bottom: 10px;
  }
  .settings-section-grid {
    display: flex;
    align-items: stretch;
    gap: 12px;
    overflow-x: auto;
    padding: 10px 2px 15px;
    scrollbar-width: thin;
    -webkit-overflow-scrolling: touch;
  }
  .settings-section-card {
    display: flex;
    flex-direction: column;
    align-items: flex-start;
    justify-content: center;
    flex: 0 0 auto;
    min-width: 160px;
    padding: 15px 20px;
    border-radius: 12px;
    background: var(--bg-card);
    border: 1px solid var(--border-color);
    transition: all 0.2s ease;
    text-decoration: none;
    color: inherit;
  }
  .settings-section-card b {
    display: block;
    font-size: 1rem;
    margin-bottom: 4px;
    color: var(--text-main);
  }
  .settings-section-card small {
    display: block;
    font-size: 0.8rem;
    color: var(--text-muted);
    white-space: normal;
    line-height: 1.4;
  }
  .settings-section-card:hover {
    border-color: var(--primary);
    transform: translateY(-2px);
    box-shadow: 0 4px 12px rgba(0,0,0,0.05);
  }
  .settings-section-card.active {
    background: var(--primary-light);
    border-color: var(--primary);
    box-shadow: 0 4px 12px rgba(var(--primary-rgb), 0.1);
  }
  .settings-section-card.active b {
    color: var(--primary);
  }
  .settings-content-area {
    display: flex;
    flex-direction: column;
    gap: 20px;
  }
  @media (max-width: 768px) {
    .settings-section-grid {
      gap: 8px;
      flex-wrap: wrap;
      overflow-x: visible;
    }
    .settings-section-card {
      flex: 1 1 calc(50% - 8px);
      min-width: calc(50% - 8px);
      padding: 12px 14px;
    }
    .settings-section-card small {
      display: none;
    }
  }
</style>';
echo str_replace('</head>', $style . '</head>', $html);
