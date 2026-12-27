(() => {
  'use strict';

  const STORAGE_KEY = 'rihla-theme-mode';
  const LEGACY_KEYS = ['rihla-theme', 'bus-public-theme', 'bus-admin-theme'];
  const media = window.matchMedia ? window.matchMedia('(prefers-color-scheme: dark)') : null;

  function storedMode() {
    try {
      const mode = localStorage.getItem(STORAGE_KEY);
      if (mode === 'light' || mode === 'dark' || mode === 'auto') return mode;
      for (const key of LEGACY_KEYS) {
        const legacy = localStorage.getItem(key);
        if (legacy === 'light' || legacy === 'dark') return legacy;
      }
    } catch (_) {}
    return 'auto';
  }

  function resolveTheme(mode = storedMode()) {
    if (mode === 'dark') return 'dark';
    if (mode === 'light') return 'light';
    return media?.matches ? 'dark' : 'light';
  }

  function persistMode(mode, resolved) {
    try {
      localStorage.setItem(STORAGE_KEY, mode);
      if (mode === 'auto') {
        LEGACY_KEYS.forEach((k) => localStorage.removeItem(k));
      } else {
        LEGACY_KEYS.forEach((k) => localStorage.setItem(k, resolved));
      }
    } catch (_) {}
  }

  function svg(paths, extraClass = '') {
    return `<svg class="apple-icon ${extraClass}" viewBox="0 0 24 24" aria-hidden="true">${paths}</svg>`;
  }

  const ICONS = {
    'sun': '<circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M4.93 4.93l1.41 1.41M17.66 17.66l1.41 1.41M2 12h2M20 12h2M6.34 17.66l-1.41 1.41M19.07 4.93l-1.41 1.41"/>',
    'moon': '<path d="M12 3a6 6 0 0 0 9 9 9 9 0 1 1-9-9Z"/>',
    'bus': '<path d="M8 6v6M16 6v6M2 12h20M4 18h16"/><rect x="4" y="4" width="16" height="14" rx="4"/><circle cx="7" cy="18" r="2"/><circle cx="17" cy="18" r="2"/>',
    'search': '<circle cx="11" cy="11" r="8"/><path d="m21 21-4.3-4.3"/>',
    'user': '<circle cx="12" cy="8" r="4"/><path d="M4 20a8 8 0 0 1 16 0"/>',
    'bell': '<path d="M6 8a6 6 0 0 1 12 0c0 7 3 9 3 9H3s3-2 3-9"/><path d="M10.3 21a1.94 1.94 0 0 0 3.4 0"/>',
    'menu': '<path d="M4 6h16M4 12h16M4 18h16"/>',
    'close': '<path d="M18 6 6 18M6 6l12 12"/>',
    'home': '<path d="m3 9 9-7 9 7v11a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/><polyline points="9 22 9 12 15 12 15 22"/>',
    'calendar': '<rect x="3" y="4" width="18" height="18" rx="3"/><path d="M16 2v4M8 2v4M3 10h18"/>',
    'pin': '<path d="M20 10c0 6-8 12-8 12s-8-6-8-12a8 8 0 0 1 16 0Z"/><circle cx="12" cy="10" r="3"/>',
    'swap': '<path d="m16 3 4 4-4 4"/><path d="M20 7H4"/><path d="m8 21-4-4 4-4"/><path d="M4 17h16"/>',
    'shield': '<path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10Z"/><path d="m9 12 2 2 4-4"/>',
    'lock': '<rect x="3" y="11" width="18" height="11" rx="3"/><path d="M7 11V7a5 5 0 0 1 10 0v4"/>',
    'ticket': '<path d="M2 9a3 3 0 0 1 0 6v2a2 2 0 0 0 2 2h16a2 2 0 0 0 2-2v-2a3 3 0 0 1 0-6V7a2 2 0 0 0-2-2H4a2 2 0 0 0-2 2Z"/><path d="M13 5v2M13 17v2M13 11v2"/>',
    'grid': '<rect x="3" y="3" width="7" height="7" rx="1.5"/><rect x="14" y="3" width="7" height="7" rx="1.5"/><rect x="14" y="14" width="7" height="7" rx="1.5"/><rect x="3" y="14" width="7" height="7" rx="1.5"/>',
    'arrow-left': '<path d="M19 12H5"/><path d="m12 19-7-7 7-7"/>',
    'arrow-right': '<path d="M5 12h14"/><path d="m12 5 7 7-7 7"/>',
    'chevron-left': '<path d="m15 18-6-6 6-6"/>',
    'chevron-right': '<path d="m9 18 6-6-6-6"/>',
    'clock': '<circle cx="12" cy="12" r="10"/><polyline points="12 6 12 12 16 14"/>',
    'check': '<circle cx="12" cy="12" r="10"/><path d="m9 12 2 2 4-4"/>',
    'check-plain': '<path d="M20 6 9 17l-5-5"/>',
    'info': '<circle cx="12" cy="12" r="10"/><path d="M12 16v-4M12 8h.01"/>',
    'headset': '<path d="M3 18v-6a9 9 0 0 1 18 0v6"/><path d="M21 19a2 2 0 0 1-2 2h-1a2 2 0 0 1-2-2v-3a2 2 0 0 1 2-2h3zM3 19a2 2 0 0 0 2 2h1a2 2 0 0 0 2-2v-3a2 2 0 0 0-2-2H3z"/>',
    'mail': '<rect x="2" y="4" width="20" height="16" rx="3"/><path d="m22 7-8.97 5.7a1.94 1.94 0 0 1-2.06 0L2 7"/>',
    'phone': '<path d="M22 16.92v3a2 2 0 0 1-2.18 2 19.79 19.79 0 0 1-8.63-3.07 19.5 19.5 0 0 1-6-6 19.79 19.79 0 0 1-3.07-8.67A2 2 0 0 1 4.11 2h3a2 2 0 0 1 2 1.72 12.84 12.84 0 0 0 .7 2.81 2 2 0 0 1-.45 2.11L8.09 9.91a16 16 0 0 0 6 6l1.27-1.27a2 2 0 0 1 2.11-.45 12.84 12.84 0 0 0 2.81.7A2 2 0 0 1 22 16.92z"/>',
    'code': '<polyline points="16 18 22 12 16 6"/><polyline points="8 6 2 12 8 18"/>',
    'building': '<rect x="4" y="2" width="16" height="20" rx="2"/><path d="M9 22v-4h6v4M8 6h.01M16 6h.01M12 6h.01M12 10h.01M12 14h.01M16 10h.01M16 14h.01M8 10h.01M8 14h.01"/>',
    'settings': '<path d="M12.22 2h-.44a2 2 0 0 0-2 2v.18a2 2 0 0 1-1 1.73l-.43.25a2 2 0 0 1-2 0l-.15-.08a2 2 0 0 0-2.73.73l-.22.38a2 2 0 0 0 .73 2.73l.15.1a2 2 0 0 1 1 1.72v.51a2 2 0 0 1-1 1.74l-.15.09a2 2 0 0 0-.73 2.73l.22.38a2 2 0 0 0 2.73.73l.15-.08a2 2 0 0 1 2 0l.43.25a2 2 0 0 1 1 1.73V20a2 2 0 0 0 2 2h.44a2 2 0 0 0 2-2v-.18a2 2 0 0 1 1-1.73l.43-.25a2 2 0 0 1 2 0l.15.08a2 2 0 0 0 2.73-.73l.22-.39a2 2 0 0 0-.73-2.73l-.15-.08a2 2 0 0 1-1-1.74v-.5a2 2 0 0 1 1-1.74l.15-.09a2 2 0 0 0 .73-2.73l-.22-.38a2 2 0 0 0-2.73-.73l-.15.08a2 2 0 0 1-2 0l-.43-.25a2 2 0 0 1-1-1.73V4a2 2 0 0 0-2-2z"/><circle cx="12" cy="12" r="3"/>',
    'wallet': '<path d="M21 12V7H5a2 2 0 0 1 0-4h14v4"/><path d="M3 5v14a2 2 0 0 0 2 2h16v-5"/><path d="M18 12a2 2 0 0 0 0 4h4v-4Z"/>',
    'card': '<rect x="2" y="5" width="20" height="14" rx="2"/><path d="M2 10h20"/>',
    'chart': '<path d="M3 3v18h18"/><path d="m19 9-5 5-4-4-3 3"/>',
    'globe': '<circle cx="12" cy="12" r="10"/><path d="M12 2a14.5 14.5 0 0 0 0 20 14.5 14.5 0 0 0 0-20"/><path d="M2 12h20"/>',
    'users': '<path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M22 21v-2a4 4 0 0 0-3-3.87"/><path d="M16 3.13a4 4 0 0 1 0 7.75"/>',
    'route': '<circle cx="6" cy="19" r="3"/><path d="M9 19h8.5a3.5 3.5 0 0 0 0-7h-11a3.5 3.5 0 0 1 0-7H15"/><circle cx="18" cy="5" r="3"/>',
    'logout': '<path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4"/><polyline points="16 17 21 12 16 7"/><line x1="21" y1="12" x2="9" y2="12"/>',
    'sidebar': '<rect x="3" y="3" width="18" height="18" rx="3"/><path d="M15 3v18"/>',
    'fullscreen': '<path d="M8 3H5a2 2 0 0 0-2 2v3m18 0V5a2 2 0 0 0-2-2h-3m0 18h3a2 2 0 0 0 2-2v-3M3 16v3a2 2 0 0 0 2 2h3"/>',
    'fullscreen-exit': '<path d="M8 3v3a2 2 0 0 1-2 2H3m18 0h-3a2 2 0 0 1-2-2V3m0 18v-3a2 2 0 0 1 2-2h3M3 16h3a2 2 0 0 1 2 2v3"/>',
    'edit': '<path d="M12 20h9"/><path d="M16.5 3.5a2.12 2.12 0 0 1 3 3L7 19l-4 1 1-4Z"/>',
    'trash': '<path d="M3 6h18"/><path d="M19 6v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V6"/><path d="M8 6V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2"/>',
    'eye': '<path d="M2 12s3-7 10-7 10 7 10 7-3 7-10 7-10-7-10-7Z"/><circle cx="12" cy="12" r="3"/>',
    'plus': '<path d="M12 5v14M5 12h14"/>',
    'send': '<path d="m22 2-7 20-4-9-9-4Z"/><path d="M22 2 11 13"/>',
    'translate': '<path d="m5 8 6 6"/><path d="m4 14 6-6 2-3"/><path d="M2 5h12"/><path d="M7 2h1"/><path d="m22 22-5-10-5 10"/><path d="M14 18h6"/>',
    'bank': '<line x1="3" y1="22" x2="21" y2="22"/><line x1="6" y1="18" x2="6" y2="11"/><line x1="10" y1="18" x2="10" y2="11"/><line x1="14" y1="18" x2="14" y2="11"/><line x1="18" y1="18" x2="18" y2="11"/><polygon points="12 2 20 7 4 7"/>',
    'image': '<rect x="3" y="3" width="18" height="18" rx="2"/><circle cx="9" cy="9" r="2"/><path d="m21 15-3.086-3.086a2 2 0 0 0-2.828 0L6 21"/>',
    'wifi': '<path d="M5 13a10 10 0 0 1 14 0"/><path d="M8.5 16.5a5 5 0 0 1 7 0"/><path d="M2 8.82a15 15 0 0 1 20 0"/><line x1="12" y1="20" x2="12.01" y2="20"/>',
    'snow': '<line x1="12" y1="2" x2="12" y2="22"/><line x1="2" y1="12" x2="22" y2="12"/><path d="m20 16-4-4 4-4M4 8l4 4-4 4M16 4l-4 4-4-4M8 20l4-4 4 4"/>',
    'zap': '<polygon points="13 2 3 14 12 14 11 22 21 10 12 10 13 2"/>',
    'tv': '<rect x="2" y="7" width="20" height="15" rx="2"/><polyline points="17 2 12 7 7 2"/>',
    'download': '<path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"/><polyline points="7 10 12 15 17 10"/><line x1="12" y1="15" x2="12" y2="3"/>',
    'x-circle': '<circle cx="12" cy="12" r="10"/><path d="m15 9-6 6M9 9l6 6"/>',
    'sliders': '<line x1="4" y1="21" x2="4" y2="14"/><line x1="4" y1="10" x2="4" y2="3"/><line x1="12" y1="21" x2="12" y2="12"/><line x1="12" y1="8" x2="12" y2="3"/><line x1="20" y1="21" x2="20" y2="16"/><line x1="20" y1="12" x2="20" y2="3"/><line x1="2" y1="14" x2="6" y2="14"/><line x1="10" y1="8" x2="14" y2="8"/><line x1="18" y1="16" x2="22" y2="16"/>',
    'speed': '<path d="m12 14 4-4"/><path d="M3.34 19a10 10 0 1 1 17.32 0"/>',
    'message': '<path d="M21 15a2 2 0 0 1-2 2H7l-4 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z"/>',
  };

  const BI_MAP = {
    'bi-moon-stars': 'moon', 'bi-moon-stars-fill': 'moon', 'bi-sun': 'sun', 'bi-sun-fill': 'sun',
    'bi-bus-front': 'bus', 'bi-bus-front-fill': 'bus', 'bi-search': 'search', 'bi-binoculars': 'search',
    'bi-person-circle': 'user', 'bi-person-fill': 'user', 'bi-person-badge': 'user', 'bi-person-gear': 'users', 'bi-people': 'users',
    'bi-bell': 'bell', 'bi-list': 'menu', 'bi-x-lg': 'close', 'bi-house': 'home', 'bi-house-door': 'home',
    'bi-calendar-event': 'calendar', 'bi-calendar3': 'calendar', 'bi-calendar2-week': 'calendar', 'bi-calendar-check': 'calendar', 'bi-calendar2-check': 'calendar', 'bi-calendar-week': 'calendar',
    'bi-geo-alt': 'pin', 'bi-geo-alt-fill': 'pin', 'bi-pin-map': 'pin', 'bi-signpost-2': 'route', 'bi-diagram-3': 'route',
    'bi-arrow-left-right': 'swap', 'bi-shield-check': 'shield', 'bi-shield-lock': 'lock', 'bi-shield-lock-fill': 'lock',
    'bi-ticket-perforated': 'ticket', 'bi-grid-3x3-gap': 'grid', 'bi-grid-3x3-gap-fill': 'grid', 'bi-grid': 'grid', 'bi-grid-1x2': 'grid',
    'bi-arrow-left': 'arrow-left', 'bi-arrow-right': 'arrow-right', 'bi-chevron-left': 'chevron-left', 'bi-chevron-right': 'chevron-right',
    'bi-clock': 'clock', 'bi-clock-history': 'clock', 'bi-check-circle-fill': 'check', 'bi-check2-circle': 'check', 'bi-check2': 'check-plain',
    'bi-info-circle': 'info', 'bi-headset': 'headset', 'bi-envelope': 'mail', 'bi-telephone': 'phone', 'bi-whatsapp': 'message', 'bi-chat-text': 'message',
    'bi-code-slash': 'code', 'bi-building': 'building', 'bi-gear': 'settings', 'bi-sliders': 'sliders', 'bi-sliders2-vertical': 'sliders',
    'bi-wallet2': 'wallet', 'bi-cash-stack': 'wallet', 'bi-credit-card': 'card', 'bi-credit-card-2-front': 'card',
    'bi-bar-chart-line': 'chart', 'bi-graph-up-arrow': 'chart', 'bi-globe2': 'globe', 'bi-box-arrow-right': 'logout',
    'bi-layout-sidebar-inset': 'sidebar', 'bi-arrows-fullscreen': 'fullscreen', 'bi-fullscreen-exit': 'fullscreen-exit',
    'bi-pencil-square': 'edit', 'bi-trash': 'trash', 'bi-trash3': 'trash', 'bi-eye': 'eye', 'bi-plus-lg': 'plus',
    'bi-send': 'send', 'bi-translate': 'translate', 'bi-bank': 'bank', 'bi-images': 'image', 'bi-image': 'image',
    'bi-wifi': 'wifi', 'bi-snow': 'snow', 'bi-lightning-charge': 'zap', 'bi-tv': 'tv', 'bi-download': 'download',
    'bi-x-circle': 'x-circle', 'bi-x-octagon': 'x-circle', 'bi-speedometer2': 'speed', 'bi-journal-text': 'ticket',
    'bi-journal-check': 'ticket', 'bi-receipt': 'ticket', 'bi-person-vcard': 'user', 'bi-door-closed': 'lock',
    'bi-hand-index': 'check', 'bi-hand-index-thumb-fill': 'check', 'bi-usb-plug': 'zap', 'bi-universal-access': 'info',
    'bi-arrow-up-circle-fill': 'arrow-right', 'bi-arrow-down-circle-fill': 'arrow-left', 'bi-link-45deg': 'code',
    'bi-box-arrow-up-left': 'arrow-left', 'bi-box-arrow-up-right': 'arrow-right', 'bi-save2': 'check', 'bi-plus': 'plus'
  };

  function upgradeIcons(scope = document) {
    if (!scope || !scope.querySelectorAll) return;
    scope.querySelectorAll('i.bi').forEach((node) => {
      if (node.dataset.appleIconDone === '1' && node.firstElementChild?.classList?.contains('apple-icon')) return;
      for (const cls of node.classList) {
        const key = BI_MAP[cls];
        if (key && ICONS[key]) {
          node.innerHTML = svg(ICONS[key]);
          node.classList.add('has-apple-icon');
          node.dataset.appleIconDone = '1';
          break;
        }
      }
    });

    // Upgrade raw Unicode glyphs inside dashboard controls & nav
    const glyphMap = {
      'home': 'speed', 'bookings': 'calendar', 'operations': 'grid', 'system_setup': 'sliders',
      'countries': 'globe', 'cities': 'pin', 'currencies': 'wallet', 'exchange_rates': 'swap',
      'companies': 'building', 'routes': 'route', 'route_stops': 'route', 'stations': 'pin',
      'buses': 'bus', 'trips': 'calendar', 'agents': 'users', 'agent_finance': 'wallet',
      'agent_credit': 'card', 'agent_transactions': 'ticket', 'company_finance': 'chart',
      'payments': 'card', 'payment_settings': 'settings', 'customers': 'users', 'manage': 'users',
      'permissions': 'lock', 'settings': 'settings', 'otp_settings': 'shield', 'languages': 'translate',
      'translations': 'translate', 'banks': 'bank', 'contact_messages': 'mail', 'reports': 'chart',
      'tickets': 'ticket', 'notifications': 'bell', 'wallet': 'wallet', 'transactions': 'ticket', 'commissions': 'chart'
    };

    scope.querySelectorAll('[data-dash] .template-nav-icon, [data-system-setup] .template-nav-icon').forEach((node) => {
      if (node.querySelector('.apple-icon')) return;
      const owner = node.closest('[data-dash], [data-system-setup]');
      const id = owner?.dataset.dash || (owner?.hasAttribute('data-system-setup') ? 'system_setup' : '');
      const iconKey = glyphMap[id] || 'grid';
      node.innerHTML = svg(ICONS[iconKey] || ICONS.grid);
    });

    scope.querySelectorAll('.template-sidebar .template-logo').forEach((node) => {
      if (!node.querySelector('img') && !node.querySelector('.apple-icon')) {
        node.innerHTML = svg(ICONS.bus);
      }
    });

    const btnIconMap = {
      'menu-toggle': 'menu',
      'template-sidebar-toggle': 'sidebar',
      'open-notifications': 'bell',
      'template-theme-toggle': resolveTheme() === 'dark' ? 'sun' : 'moon'
    };
    Object.entries(btnIconMap).forEach(([id, iconKey]) => {
      const btn = document.getElementById(id);
      if (btn && !btn.querySelector('.apple-icon')) {
        const badge = btn.querySelector('.notification-badge');
        btn.innerHTML = svg(ICONS[iconKey]) + (badge ? badge.outerHTML : '');
      }
    });

    const dashSearchIcon = scope.querySelector?.('.template-search > span');
    if (dashSearchIcon && !dashSearchIcon.querySelector('.apple-icon')) {
      dashSearchIcon.innerHTML = svg(ICONS.search);
    }

    const logoutNavIcon = scope.querySelector?.('.template-sidebar a[href*="logout"] .template-nav-icon');
    if (logoutNavIcon && !logoutNavIcon.querySelector('.apple-icon')) {
      logoutNavIcon.innerHTML = svg(ICONS.logout);
    }
  }

  // Only rewrite markup when the rendered state actually changes. Rewriting
  // innerHTML unconditionally creates childList mutations, which would feed the
  // MutationObserver below and spin the theme sync in an endless loop (freezing
  // the dashboard into a blank/black page).
  function setContentIfChanged(node, html, stateKey, stateValue) {
    if (!node || node.dataset[stateKey] === stateValue) return;
    node.innerHTML = html;
    node.dataset[stateKey] = stateValue;
  }

  function syncThemeControls(mode, resolved) {
    const isDark = resolved === 'dark';
    const iconState = isDark ? 'sun' : 'moon';

    // Public header toggle
    document.querySelectorAll('[data-public-theme-toggle]').forEach((btn) => {
      const label = isDark ? 'الوضع النهاري' : 'الوضع الليلي';
      btn.setAttribute('aria-pressed', String(isDark));
      btn.setAttribute('aria-label', label);
      btn.title = label;
      setContentIfChanged(btn, svg(isDark ? ICONS.sun : ICONS.moon), 'themeIconState', iconState);
    });

    // Dashboard topbar toggle
    const dashBtn = document.getElementById('template-theme-toggle');
    if (dashBtn) {
      const label = isDark ? 'تفعيل الوضع النهاري' : 'تفعيل الوضع الليلي';
      dashBtn.setAttribute('aria-pressed', String(isDark));
      dashBtn.setAttribute('aria-label', label);
      dashBtn.title = label;
      setContentIfChanged(dashBtn, svg(isDark ? ICONS.sun : ICONS.moon), 'themeIconState', iconState);
    }

    // Login & Reset toggles
    const loginState = `${mode}|${iconState}`;
    ['login-theme-toggle', 'rp-theme-toggle'].forEach((id) => {
      const btn = document.getElementById(id);
      if (!btn) return;
      btn.setAttribute('aria-pressed', String(isDark));
      btn.setAttribute('aria-label', isDark ? 'تفعيل الوضع النهاري' : 'تفعيل الوضع الليلي');
      if (btn.dataset.themeIconState === loginState) return;
      const iconNode = btn.querySelector('.login-theme-icon, .rp-theme-icon');
      const labelNode = btn.querySelector('.login-theme-label, .rp-theme-label');
      if (iconNode) iconNode.innerHTML = svg(isDark ? ICONS.sun : ICONS.moon);
      if (labelNode) labelNode.textContent = mode === 'auto' ? (isDark ? 'تلقائي (ليلي)' : 'تلقائي (نهاري)') : (isDark ? 'نهاري' : 'ليلي');
      btn.dataset.themeIconState = loginState;
    });

    // Segmented controls (Auto / Light / Dark)
    document.querySelectorAll('[data-apple-theme-segmented]').forEach((group) => {
      group.querySelectorAll('[data-theme-choice]').forEach((btn) => {
        btn.classList.toggle('is-active', btn.dataset.themeChoice === mode);
        btn.setAttribute('aria-pressed', String(btn.dataset.themeChoice === mode));
      });
    });
  }

  function applyTheme(mode = storedMode(), persist = false) {
    const resolved = resolveTheme(mode);
    const isDark = resolved === 'dark';
    const rootEl = document.documentElement;
    const body = document.body;

    rootEl.dataset.theme = resolved;
    rootEl.dataset.themeMode = mode;

    if (body) {
      body.dataset.theme = resolved;
      if (body.classList.contains('customer-page')) {
        body.classList.toggle('public-dark', isDark);
      }
      if (body.classList.contains('login-page')) {
        body.classList.toggle('login-dark', isDark);
      }
      if (body.classList.contains('reset-page')) {
        body.classList.toggle('rp-dark', isDark);
      }
    }

    const dashShell = document.getElementById('template-dashboard');
    if (dashShell) dashShell.dataset.theme = resolved;

    document.querySelectorAll('.account-drawer-layer').forEach((layer) => {
      layer.classList.toggle('is-dark', isDark);
    });

    // أسطح الحجز داخل لوحة الوكيل (المقاعد/الدفع/التذكرة) تعيد استخدام قواعد الوضع الليلي
    // الخاصة بواجهة العميل عبر فئة public-dark لتبدو بنفس مظهرها الليلي.
    document.querySelectorAll('[data-agent-booking-surface]').forEach((surface) => {
      surface.classList.toggle('public-dark', isDark);
    });

    if (persist) persistMode(mode, resolved);
    syncThemeControls(mode, resolved);
    return resolved;
  }

  function toggleTheme() {
    const currentResolved = resolveTheme();
    const next = currentResolved === 'dark' ? 'light' : 'dark';
    return applyTheme(next, true);
  }

  function setThemeMode(mode) {
    if (!['auto', 'light', 'dark'].includes(mode)) return resolveTheme();
    return applyTheme(mode, true);
  }

  function segmentedMarkup() {
    const mode = storedMode();
    return `<div class="apple-theme-segmented" data-apple-theme-segmented role="group" aria-label="مظهر الواجهة">
      <button type="button" data-theme-choice="auto" class="${mode === 'auto' ? 'is-active' : ''}">تلقائي</button>
      <button type="button" data-theme-choice="light" class="${mode === 'light' ? 'is-active' : ''}">نهاري</button>
      <button type="button" data-theme-choice="dark" class="${mode === 'dark' ? 'is-active' : ''}">ليلي</button>
    </div>`;
  }

  // Apply immediately before paint where possible
  applyTheme(storedMode(), false);

  // Watch system color-scheme changes when mode is 'auto'
  media?.addEventListener?.('change', () => {
    if (storedMode() === 'auto') applyTheme('auto', false);
  });

  // Delegated click handler for segmented controls
  document.addEventListener('click', (event) => {
    const choiceBtn = event.target.closest('[data-theme-choice]');
    if (choiceBtn) {
      setThemeMode(choiceBtn.dataset.themeChoice);
    }
  });

  // Keep icons and theme synced across dynamic SPA transitions
  let scheduled = false;
  const syncAll = () => {
    scheduled = false;
    applyTheme(storedMode(), false);
    upgradeIcons(document);
  };
  const scheduleSync = () => {
    if (scheduled) return;
    scheduled = true;
    requestAnimationFrame(syncAll);
  };

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', () => {
      syncAll();
      if (document.body) {
        new MutationObserver(scheduleSync).observe(document.body, { childList: true, subtree: true });
      }
    }, { once: true });
  } else {
    syncAll();
    if (document.body) {
      new MutationObserver(scheduleSync).observe(document.body, { childList: true, subtree: true });
    }
  }

  window.RihlaAppleTheme = {
    getMode: storedMode,
    getResolved: resolveTheme,
    apply: applyTheme,
    setMode: setThemeMode,
    toggle: toggleTheme,
    sync: syncAll,
    segmentedMarkup,
    iconSvg: (name) => (ICONS[name] ? svg(ICONS[name]) : '')
  };
})();
