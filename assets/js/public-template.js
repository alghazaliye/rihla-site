(function () {
  'use strict';
  const carouselState = new Map();
  const carouselTimers = new Map();
  const localDate = (value) => new Date(String(value || '').replace(' ', 'T'));
  const safeDate = (value, options, fallback = '—') => { const date = localDate(value); return Number.isNaN(date.getTime()) ? fallback : new Intl.DateTimeFormat('ar-YE', options).format(date); };
  const clock = (value) => { const date = localDate(value); if (Number.isNaN(date.getTime())) return '—'; const hour = date.getHours(); const minute = String(date.getMinutes()).padStart(2, '0'); const period = hour < 12 ? 'صباحًا' : 'مساءً'; const displayHour = hour % 12 || 12; return `${String(displayHour).padStart(2, '0')}:${minute} ${period}`; };
  const routeAttendance = (value) => {
    const match = String(value || '').match(/^(\d{2}):(\d{2})/);
    if (!match) return '';
    const hour = Number(match[1]); const period = hour < 12 ? 'صباحًا' : 'مساءً'; const displayHour = hour % 12 || 12;
    return `${String(displayHour).padStart(2, '0')}:${match[2]} ${period}`;
  };
  const durationLabel = (departure, arrival) => { const start = localDate(departure); let end = localDate(arrival); if (Number.isNaN(start.getTime()) || Number.isNaN(end.getTime())) return '—'; if (end <= start) end = new Date(end.getTime() + 86400000); const minutes = Math.max(0, Math.round((end.getTime() - start.getTime()) / 60000)); const hours = Math.floor(minutes / 60); const rest = minutes % 60; return hours && rest ? `${hours} س و ${rest} د` : hours ? `${hours} س` : `${rest} د`; };
  const attendanceLabel = (value, departure) => routeAttendance(value) || (departure ? clock(new Date(localDate(departure).getTime() - 30 * 60000)) : '—');
  const initials = (value) => String(value || 'ر').trim().slice(0, 1);
  const unique = (items) => [...new Set(items.filter(Boolean))];
  function brandSettings(ctx) { return ctx.state.settings || { site_name_ar: 'هيّا نسافر', tagline_ar: 'لا تلف.. قارن واحجز!', logo_path: null, icon_path: null, footer_text_ar: `© ${new Date().getFullYear()} هيّا نسافر` }; }
  function brandMark(ctx, className = 'brand-icon') { const settings = brandSettings(ctx); const logo = ctx.mediaPath(settings.logo_path || settings.icon_path); return logo ? `<span class="${className}"><img src="${logo}" alt="${ctx.esc(settings.site_name_ar)}"></span>` : `<span class="${className}"><i class="bi bi-bus-front-fill"></i></span>`; }
  function pageConfig(ctx, page) { return ctx.state.pageSettings?.[page] || {}; }
  function pageVisible(ctx, page) { return page === 'home' || page === 'bookings' || page === 'contact' && Object.keys(pageConfig(ctx, page)).length === 0 || Number(pageConfig(ctx, page).is_visible ?? 1) === 1; }
  function applyPageVisibility(ctx) { ['about','contact','privacy','developers'].forEach((page) => { document.querySelectorAll(`[data-public-page="${page}"]`).forEach((link) => { link.hidden = !pageVisible(ctx, page); }); }); }
  const KNOWN_STATIC_PATHS = { about: 'about.php', contact: 'contact.php', privacy: 'privacy.php', developers: 'developers.php' };
  function withPublicLanguage(url) {
    const value = String(url || '').trim();
    if (!value || value.startsWith('#') || /^(mailto|tel|javascript):/i.test(value)) return value;
    const language = encodeURIComponent(document.body.dataset.languageCode || 'ar');
    const hashAt = value.indexOf('#');
    const pathAndQuery = hashAt >= 0 ? value.slice(0, hashAt) : value;
    const hash = hashAt >= 0 ? value.slice(hashAt) : '';
    if (/[?&]lang=/.test(pathAndQuery)) return value;
    return `${pathAndQuery}${pathAndQuery.includes('?') ? '&' : '?'}lang=${language}${hash}`;
  }
  function publicMenuUrl(ctx, url) {
    const value = String(url || '').trim();
    if (!value) return '';
    if (/^https?:\/\//i.test(value) || value.startsWith('//')) {
      try { const parsed = new URL(value, location.href); return parsed.origin === location.origin ? withPublicLanguage(`${parsed.pathname}${parsed.search}${parsed.hash}`) : value; } catch { return value; }
    }
    if (value.startsWith('#') || /^(mailto|tel|javascript):/i.test(value)) return value;
    const base = String(ctx.appBasePath || '').replace(/\/$/, '');
    const path = value.startsWith('/') ? `${base}${value}` : `${base}/${value.replace(/^\/+/, '')}`;
    return withPublicLanguage(path);
  }
  function cmsPageHref(ctx, slug) {
    const key = String(slug || '');
    if (key === 'home') return publicMenuUrl(ctx, '/');
    const known = KNOWN_STATIC_PATHS[key];
    return publicMenuUrl(ctx, known ? `/${known}` : `/page.php?slug=${encodeURIComponent(key)}`);
  }
  function navMiddleModel(ctx) {
    const menus = Array.isArray(ctx.state.cmsMenus?.header) ? ctx.state.cmsMenus.header : [];
    if (menus.length) {
      return menus.map((menu) => ({ label: menu.title_ar, href: String(menu.url || ''), target: menu.target, icon: menu.icon || 'bi-link-45deg', page: '' })).filter((item) => item.href);
    }
    const pages = (ctx.state.cmsNavPages || []).filter((page) => Number(page.show_in_header) === 1 && Number(page.is_home) !== 1);
    if (pages.length) {
      return pages.map((page) => ({ label: page.title_ar, href: KNOWN_STATIC_PATHS[String(page.slug)] || `page.php?slug=${encodeURIComponent(String(page.slug))}`, icon: 'bi-file-earmark-text', page: KNOWN_STATIC_PATHS[String(page.slug)] ? String(page.slug) : '' }));
    }
    return [
      { label: 'من نحن', href: 'about.php', page: 'about', icon: 'bi-info-circle' },
      { label: 'اتصل بنا', href: 'contact.php', page: 'contact', icon: 'bi-headset' },
      { label: 'السياسة والخصوصية', href: 'privacy.php', page: 'privacy', icon: 'bi-shield-check' },
      { label: 'مركز المطورين / API', href: 'developers.php', page: 'developers', icon: 'bi-code-slash' }
    ];
  }
  function headerNavMiddle(ctx, active) {
    const home = `<a class="nav-link ${active === 'home' ? 'active' : ''}" href="customer.php" data-public-page="home">الرئيسية</a>`;
    return home + navMiddleModel(ctx).map((item) => `<a class="nav-link ${active === item.page ? 'active' : ''}" href="${ctx.esc(publicMenuUrl(ctx, item.href))}" ${item.page ? `data-public-page="${item.page}"` : ''} ${item.target === '_blank' ? 'target="_blank" rel="noopener"' : ''}>${ctx.esc(item.label)}</a>`).join('');
  }
  function headerNavMiddleMobile(ctx, active) {
    return navMiddleModel(ctx).map((item) => `<a class="public-mobile-link ${active === item.page ? 'active' : ''}" href="${ctx.esc(publicMenuUrl(ctx, item.href))}" ${item.page ? `data-public-page="${item.page}"` : ''} ${item.target === '_blank' ? 'target="_blank" rel="noopener"' : ''}><i class="bi ${ctx.esc(item.icon || 'bi-link-45deg')}"></i><span>${ctx.esc(item.label)}</span></a>`).join('');
  }
  function footerNavColumns(ctx) {
    const original = `<div class="footer-col"><h4>روابط سريعة</h4><a href="customer.php" data-public-page="home">الرئيسية</a><a href="about.php" data-public-page="about">من نحن</a><a href="contact.php" data-public-page="contact">اتصل بنا</a></div><div class="footer-col"><h4>معلومات الاستخدام</h4><a href="privacy.php" data-public-page="privacy">السياسة والخصوصية</a><a href="developers.php" data-public-page="developers">مركز المطورين / API</a><a href="customer.php" data-public-page="home">البحث عن رحلة</a></div>`;
    const menus = Array.isArray(ctx.state.cmsMenus?.footer) ? ctx.state.cmsMenus.footer : [];
    let items = [];
    if (menus.length) {
      items = menus.map((menu) => ({ label: menu.title_ar, href: publicMenuUrl(ctx, menu.url) })).filter((item) => item.href);
    } else {
      const pages = (ctx.state.cmsNavPages || []).filter((page) => Number(page.show_in_footer) === 1);
      items = pages.map((page) => ({ label: page.title_ar, href: cmsPageHref(ctx, page.slug) }));
    }
    if (!items.length) return original;
    const half = Math.ceil(items.length / 2);
    const column = (title, list) => `<div class="footer-col"><h4>${title}</h4>${list.map((item) => `<a href="${ctx.esc(item.href)}">${ctx.esc(item.label)}</a>`).join('')}</div>`;
    return column('روابط سريعة', items.slice(0, half)) + (items.length > half ? column('روابط إضافية', items.slice(half)) : '');
  }
  function header(ctx, active = 'home') {
    const settings = brandSettings(ctx);
    const userName = ctx.state.user ? ctx.esc(ctx.state.user.full_name || ctx.state.user.name || 'المستخدم') : 'مرحباً بك يا ضيف';
    const profileImage = ctx.state.user?.profile_image_path ? ctx.mediaPath(ctx.state.user.profile_image_path) : '';
    const mobileAvatar = profileImage ? `<img src="${profileImage}" alt="صورة ${userName}">` : '<span class="public-mobile-user-icon" aria-hidden="true"><i class="bi bi-person-circle"></i></span>';
    const userHint = ctx.state.user ? ctx.esc(ctx.state.user.email || ctx.state.user.phone || 'إدارة الحجوزات والحساب') : 'سجّل دخولك لإدارة الحجوزات والتذاكر';
    const accountLabel = ctx.state.user ? 'حسابي' : 'تسجيل الدخول';
    const accountAvatar = profileImage ? `<img src="${profileImage}" alt="" class="nav-account-avatar">` : '<i class="bi bi-person-circle" aria-hidden="true"></i>';
    const guestCard = ctx.state.user ? '' : '<div class="public-mobile-account-card"><strong>مرحبًا بك في المنصة</strong><p>سجّل الدخول لمتابعة حجوزاتك، أو أنشئ حسابًا جديدًا خلال دقائق.</p><div class="public-mobile-account-card-actions"><button class="public-mobile-link public-mobile-action" type="button" data-action="login"><i class="bi bi-box-arrow-in-left"></i><span>تسجيل الدخول</span></button><button class="public-mobile-link public-mobile-action" type="button" data-action="register"><i class="bi bi-person-plus"></i><span>إنشاء حساب جديد</span></button></div></div>';
    const mobileBookingsLink = '<a class="public-mobile-link" href="customer.php" data-action="customer-bookings"><i class="bi bi-ticket-perforated"></i><span>حجوزاتي</span></a>';
    const mobileCustomerLinks = ctx.state.user ? `<div class="public-mobile-section-label" role="heading" aria-level="2"><i class="bi bi-person-gear" aria-hidden="true"></i><span>إدارة حسابك</span></div><button class="public-mobile-link public-mobile-action" type="button" data-action="customer-account"><i class="bi bi-person-gear"></i><span>تعديل بيانات الحساب</span></button>${mobileBookingsLink}<button class="public-mobile-link public-mobile-action" type="button" data-action="customer-sessions"><i class="bi bi-shield-lock"></i><span>إدارة الجلسات والأجهزة</span></button><button class="public-mobile-link public-mobile-action" type="button" data-action="customer-profile"><i class="bi bi-person-vcard"></i><span>بيانات المسافر</span></button><button class="public-mobile-link public-mobile-action" type="button" data-action="customer-activity"><i class="bi bi-activity"></i><span>النشاط الأمني</span></button><button class="public-mobile-link public-mobile-action" type="button" data-action="notifications"><i class="bi bi-bell"></i><span>الإشعارات</span><b class="customer-notification-badge" hidden>0</b></button>` : (!ctx.state.user ? mobileBookingsLink : '');
    const mobileLogoutLink = ctx.state.user ? '<button class="public-mobile-link public-mobile-action public-mobile-logout" type="button" data-action="customer-logout"><i class="bi bi-box-arrow-right"></i><span>تسجيل الخروج</span></button>' : '';
    const themeToggleMarkup = window.RihlaAppleTheme ? '<button class="public-mobile-theme-toggle" type="button" data-public-theme-toggle aria-label="تبديل المظهر" title="تبديل المظهر"><i class="bi bi-moon-stars-fill" aria-hidden="true"></i></button>' : '';
    return `<header class="site-header"><div class="nav-container"><a class="brand" href="customer.php" data-public-page="home">${brandMark(ctx)}<span class="brand-text">${ctx.esc(settings.site_name_ar)}</span></a><nav class="nav-links" aria-label="صفحات الموقع">${headerNavMiddle(ctx, active)}</nav><div class="public-header-actions"><button class="nav-notification" type="button" data-action="notifications" aria-label="الإشعارات والتنبيهات" title="الإشعارات والتنبيهات"><i class="bi bi-bell" aria-hidden="true"></i><b class="customer-notification-badge" hidden>0</b></button><button class="nav-account" id="public-nav-account" type="button" aria-label="فتح ${ctx.esc(accountLabel)}" title="${ctx.esc(accountLabel)}" aria-expanded="false" aria-controls="public-mobile-drawer">${accountAvatar}<span class="nav-account-label">${ctx.esc(accountLabel)}</span></button><button class="nav-toggle" id="public-nav-toggle" type="button" aria-label="فتح القائمة الجانبية" aria-expanded="false" aria-controls="public-mobile-drawer"><i class="bi bi-list"></i></button></div></div></header><div class="public-mobile-drawer-backdrop" id="public-mobile-backdrop" data-public-mobile-close></div><aside class="public-mobile-drawer" id="public-mobile-drawer" aria-hidden="true" aria-label="قائمة التنقل الجانبية"><div class="public-mobile-drawer-head"><div class="public-mobile-user">${mobileAvatar}<div><strong>${userName}</strong><span>${userHint}</span></div></div><button class="public-mobile-close" type="button" data-public-mobile-close aria-label="إغلاق القائمة"><i class="bi bi-x-lg"></i></button></div>${guestCard}<nav class="public-mobile-links" aria-label="صفحات المنصة"><a class="public-mobile-link ${active === 'home' ? 'active' : ''}" href="customer.php" data-public-page="home"><i class="bi bi-house-door"></i><span>الرئيسية</span></a>${mobileCustomerLinks}${headerNavMiddleMobile(ctx, active)}${mobileLogoutLink}</nav><div class="public-mobile-account" aria-label="إعدادات اللغة والمظهر">${themeToggleMarkup}</div></aside>`;
  }
  function footer(ctx) { const settings = brandSettings(ctx); return `<footer class="site-footer"><div class="footer-grid"><div><div class="footer-brand">${brandMark(ctx)}<strong>${ctx.esc(settings.site_name_ar)}</strong></div><p class="footer-desc">${ctx.esc(settings.tagline_ar || 'منصة عربية لحجز رحلات الباصات والبحث عن الرحلات المتاحة بأمان.')}</p></div>${footerNavColumns(ctx)}</div><div class="footer-bottom">${ctx.esc(settings.footer_text_ar || `© ${new Date().getFullYear()} ${settings.site_name_ar}`)}</div></footer>`; }
  const normalizeCitySearch = (value) => String(value || '').normalize('NFD').replace(/[\u064B-\u065F\u0670]/g, '').replace(/[أإآ]/g, 'ا').replace(/ى/g, 'ي').toLocaleLowerCase().trim();
  function cityPickerMarkup(ctx, id, name, selected = '') {
    const en = document.body.dataset.languageCode === 'en';
    const cities = Array.isArray(ctx.state.cities) ? ctx.state.cities : [];
    const countries = Array.isArray(ctx.state.countries) ? ctx.state.countries : [];
    const cityLabel = (city) => en ? (city.name_en || city.name || city.name_ar || '') : (city.name_ar || city.name || '');
    const countryLabel = (city) => { const country = countries.find((item) => String(item.id) === String(city.country_id)); return country ? (en ? (country.name_en || country.name || country.name_ar || '') : (country.name_ar || country.name || '')) : ''; };
    const selectedCity = cities.find((city) => String(city.id) === String(selected));
    const groups = new Map();
    [...cities].sort((a, b) => cityLabel(a).localeCompare(cityLabel(b), en ? 'en' : 'ar')).forEach((city) => { const country = countryLabel(city) || (en ? 'Other cities' : 'مدن أخرى'); if (!groups.has(country)) groups.set(country, []); groups.get(country).push(city); });
    const options = [...groups.entries()].map(([country, items]) => `<div class="city-picker-group" data-city-group><div class="city-picker-group-title" data-city-group-title>${ctx.esc(country)}</div>${items.map((city) => `<button class="city-picker-option" type="button" role="option" aria-selected="${String(city.id) === String(selected)}" data-city-id="${ctx.esc(city.id)}" data-city-name="${ctx.esc(cityLabel(city))}" data-city-search="${ctx.esc(normalizeCitySearch([cityLabel(city), city.name_ar, city.name_en, country].filter(Boolean).join(' ')))}"><span>${ctx.esc(cityLabel(city))}</span><small>${ctx.esc(country)}</small></button>`).join('')}</div>`).join('');
    const prompt = en ? (id === 'public-from' ? 'Choose departure city' : 'Choose arrival city') : (id === 'public-from' ? 'اختر مدينة الانطلاق' : 'اختر مدينة الوصول');
    const searchPrompt = en ? 'Search by city name…' : 'ابحث باسم المدينة…';
    const noResults = en ? 'No matching cities.' : 'لا توجد مدن مطابقة.';
    const ready = cities.length > 0;
    return `<div class="city-picker" data-city-picker><input type="hidden" id="${id}" name="${name}" value="${ctx.esc(selected || '')}" ${ready ? '' : 'disabled'}><button class="search-input city-picker-trigger" id="${id}-picker" type="button" aria-haspopup="listbox" aria-expanded="false" aria-controls="${id}-menu" ${ready ? '' : 'disabled'}><span data-city-picker-current>${ctx.esc(selectedCity ? cityLabel(selectedCity) : prompt)}</span><i class="bi bi-chevron-down" aria-hidden="true"></i></button><div class="city-picker-menu" id="${id}-menu" hidden><label class="city-picker-search-wrap"><i class="bi bi-search" aria-hidden="true"></i><input type="search" class="city-picker-search" placeholder="${ctx.esc(searchPrompt)}" aria-label="${ctx.esc(searchPrompt)}" autocomplete="off"></label><div class="city-picker-options" role="listbox" aria-label="${ctx.esc(prompt)}">${options}</div><p class="city-picker-empty" hidden>${noResults}</p></div></div>`;
  }
  function bindCityPickers(ctx, scope = ctx.root) {
    if (!scope) return;
    scope.querySelectorAll('[data-city-picker]').forEach((picker) => {
      if (picker.dataset.bound === '1') return;
      picker.dataset.bound = '1';
      const input = picker.querySelector('input[type="hidden"]');
      const trigger = picker.querySelector('.city-picker-trigger');
      const menu = picker.querySelector('.city-picker-menu');
      const search = picker.querySelector('.city-picker-search');
      const options = [...picker.querySelectorAll('[data-city-id]')];
      const close = (restoreFocus = false) => { menu.hidden = true; trigger.setAttribute('aria-expanded', 'false'); picker.classList.remove('is-open'); if (restoreFocus) trigger.focus(); };
      const filter = () => {
        const query = normalizeCitySearch(search.value);
        options.forEach((option) => { option.hidden = Boolean(query) && !option.dataset.citySearch.includes(query); });
        picker.querySelectorAll('[data-city-group]').forEach((group) => { group.hidden = !group.querySelector('[data-city-id]:not([hidden])'); });
        const hasMatches = options.some((option) => !option.hidden);
        picker.querySelector('.city-picker-empty').hidden = hasMatches;
      };
      trigger.addEventListener('click', () => {
        const open = menu.hidden;
        scope.querySelectorAll('[data-city-picker].is-open').forEach((other) => { if (other !== picker) { other.querySelector('.city-picker-menu').hidden = true; other.querySelector('.city-picker-trigger').setAttribute('aria-expanded', 'false'); other.classList.remove('is-open'); } });
        menu.hidden = !open; trigger.setAttribute('aria-expanded', String(open)); picker.classList.toggle('is-open', open);
        if (open) { search.value = ''; filter(); requestAnimationFrame(() => search.focus()); }
      });
      search.addEventListener('input', filter);
      search.addEventListener('keydown', (event) => { if (event.key === 'Escape') { event.preventDefault(); close(true); } else if (event.key === 'ArrowDown') { event.preventDefault(); picker.querySelector('[data-city-id]:not([hidden])')?.focus(); } });
      options.forEach((option) => option.addEventListener('click', () => {
        input.value = option.dataset.cityId;
        picker.querySelector('[data-city-picker-current]').textContent = option.dataset.cityName;
        options.forEach((item) => item.setAttribute('aria-selected', String(item === option)));
        input.dispatchEvent(new Event('input', { bubbles: true })); input.dispatchEvent(new Event('change', { bubbles: true })); close(true);
      }));
      input.addEventListener('change', () => {
        const selected = options.find((option) => option.dataset.cityId === input.value);
        if (selected) picker.querySelector('[data-city-picker-current]').textContent = selected.dataset.cityName;
        options.forEach((item) => item.setAttribute('aria-selected', String(item.dataset.cityId === input.value)));
      });
      picker.addEventListener('keydown', (event) => { if (event.key === 'Escape' && !menu.hidden) { event.preventDefault(); close(true); } });
      if (scope.dataset.cityPickerDismissBound !== '1') {
        scope.dataset.cityPickerDismissBound = '1';
        scope.addEventListener('click', (event) => { if (event.target.closest('[data-city-picker]')) return; scope.querySelectorAll('[data-city-picker].is-open').forEach((other) => { other.querySelector('.city-picker-menu').hidden = true; other.querySelector('.city-picker-trigger').setAttribute('aria-expanded', 'false'); other.classList.remove('is-open'); }); });
      }
    });
  }
  function swapCityValues(scope) { const from = scope?.querySelector('#public-from'); const to = scope?.querySelector('#public-to'); if (!from || !to) return; const previous = from.value; from.value = to.value; to.value = previous; [from, to].forEach((input) => input.dispatchEvent(new Event('change', { bubbles: true }))); }
  const busTypeLabel = (value) => ({ vip: 'سياحي', VIP: 'سياحي', tourist: 'سياحي', tourism: 'سياحي', standard: 'اقتصادي', normal: 'اقتصادي', regular: 'اقتصادي' }[String(value || '')] || String(value || 'غير محدد'));
  function busTypes(ctx) { const fromResults = (ctx.state.search?.trips || []).map((trip) => trip.bus_type); const fromCompanies = (ctx.state.companies || []).flatMap((company) => String(company.bus_types || '').split('|')); const actual = unique([...fromResults, ...fromCompanies].map((type) => String(type || '').trim())); const tourist = actual.find((type) => ['vip','VIP','tourist','tourism'].includes(type)) || 'VIP'; const normal = actual.find((type) => ['standard','normal','regular'].includes(type)) || 'normal'; return unique([tourist, normal, ...actual]).sort((a, b) => a.localeCompare(b, 'ar')); }
  function busTypeOptions(ctx, selected = '') { const types = busTypes(ctx); return `<option value="">كل الأنواع</option>${types.map((type) => `<option value="${ctx.esc(type)}" ${String(type) === String(selected) ? 'selected' : ''}>${ctx.esc(busTypeLabel(type))}</option>`).join('')}`; }
  function quickDateChoices(ctx, selected = '') { const today = new Date(new Date().toLocaleString('en-US', { timeZone: 'Asia/Aden' })); today.setHours(0, 0, 0, 0); const dateValue = (date) => `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, '0')}-${String(date.getDate()).padStart(2, '0')}`; const choices = [0, 1].map((offset) => { const date = new Date(today); date.setDate(date.getDate() + offset); return { value: dateValue(date), label: offset === 0 ? 'اليوم' : 'غدًا', number: new Intl.NumberFormat('ar-YE', { useGrouping: false }).format(date.getDate()), weekday: new Intl.DateTimeFormat('ar-YE', { weekday: 'long' }).format(date) }; }); return `<section class="public-quick-dates" aria-label="اختيار تاريخ الرحلة"><span class="public-quick-dates-title"><i class="bi bi-calendar2-week"></i> اختر تاريخ الرحلة بسرعة</span><div class="public-quick-dates-list">${choices.map((choice) => `<button type="button" class="public-quick-date ${String(selected) === choice.value ? 'active' : ''}" data-quick-date="${choice.value}"><span>${choice.label}</span><strong>${choice.number}</strong><small>${ctx.esc(choice.weekday)}</small></button>`).join('')}</div></section>`; }
  function searchForm(ctx, values = {}) { const ready = ctx.state.cities.length > 0; const typeReady = busTypes(ctx).length > 0; const en = document.body.dataset.languageCode === 'en'; const date = values.date || new Date(Date.now() + 86400000).toISOString().slice(0, 10); return `<div class="search-wrapper"><form class="search-card" id="public-search-form" novalidate><div class="search-grid"><div class="search-field field-from"><label for="public-from-picker"><i class="bi bi-geo-alt-fill"></i> ${en ? 'From' : 'من'}</label>${cityPickerMarkup(ctx, 'public-from', 'origin_city_id', values.origin_city_id)}</div><div class="field-swap"><button class="swap-btn" type="button" id="public-swap" aria-label="${en ? 'Swap departure and arrival cities' : 'تبديل مدينتي الانطلاق والوصول'}"><i class="bi bi-arrow-left-right"></i></button></div><div class="search-field field-to"><label for="public-to-picker"><i class="bi bi-geo-alt"></i> ${en ? 'To' : 'إلى'}</label>${cityPickerMarkup(ctx, 'public-to', 'destination_city_id', values.destination_city_id)}</div><div class="search-field field-date"><label for="public-date"><i class="bi bi-calendar-event"></i> ${en ? 'Travel date' : 'تاريخ الرحلة'}</label><input class="search-input" id="public-date" name="date" type="date" min="${new Date().toISOString().slice(0, 10)}" value="${ctx.esc(date)}" required></div><div class="search-field field-type"><label for="public-bus-type"><i class="bi bi-bus-front"></i> ${en ? 'Bus type' : 'نوع الباص'}</label><select class="search-input" id="public-bus-type" name="bus_type" ${typeReady ? '' : 'disabled'}>${busTypeOptions(ctx, values.bus_type)}</select></div><div class="field-btn"><button class="search-btn" type="submit" ${ready ? '' : 'disabled'}><i class="bi bi-search"></i> ${en ? 'Search' : 'بحث'}</button></div></div></form></div>`; }
  function bindChrome(ctx) {
    const toggle = ctx.$('#public-nav-toggle'); const accountToggle = ctx.$('#public-nav-account'); const drawer = ctx.$('#public-mobile-drawer'); const backdrop = ctx.$('#public-mobile-backdrop'); const themeToggles = ctx.$$('[data-public-theme-toggle]');
    const basePath = String(ctx.appBasePath || '').replace(/\/$/, '');
    if (ctx.root && !ctx.root.querySelector('.site-footer')) ctx.root.insertAdjacentHTML('beforeend', footer(ctx));
    const pagePaths = { home: '/', about: '/about.php', contact: '/contact.php', privacy: '/privacy.php', developers: '/developers.php', bookings: '/bookings/' };
    const homeUrl = publicMenuUrl(ctx, '/');
    ctx.root?.querySelectorAll('a[data-public-page]').forEach((link) => {
      const target = pagePaths[link.dataset.publicPage];
      if (target) link.href = publicMenuUrl(ctx, target);
      if (link.dataset.publicPage === 'home' && link.dataset.homeNavigationBound !== '1') {
        link.dataset.homeNavigationBound = '1';
        link.addEventListener('click', (event) => {
          event.preventDefault();
          window.location.assign(homeUrl);
        });
      }
    });
    ctx.root?.querySelectorAll('a[data-action="customer-bookings"]').forEach((link) => { link.href = `${basePath}/bookings/`; });
    const setOpen = (open) => { drawer?.classList.toggle('open', open); backdrop?.classList.toggle('open', open); toggle?.setAttribute('aria-expanded', String(open)); accountToggle?.setAttribute('aria-expanded', String(open)); drawer?.setAttribute('aria-hidden', String(!open)); document.body.classList.toggle('mobile-nav-open', open); };
    const applyTheme = (theme) => { if (window.RihlaAppleTheme) { window.RihlaAppleTheme.apply(theme, false); return; } const isDark = theme === 'dark'; document.body.classList.toggle('public-dark', isDark); const label = isDark ? 'تفعيل الوضع النهاري' : 'تفعيل الوضع الليلي'; themeToggles.forEach((button) => { button.setAttribute('aria-pressed', String(isDark)); button.setAttribute('aria-label', label); button.title = label; button.innerHTML = `<i class="bi ${isDark ? 'bi-sun-fill' : 'bi-moon-stars-fill'}"></i>`; }); };
    if (window.RihlaAppleTheme) window.RihlaAppleTheme.sync();
    else applyTheme(localStorage.getItem('bus-public-theme') || 'light');
    themeToggles.forEach((button) => button.addEventListener('click', () => { if (window.RihlaAppleTheme) { window.RihlaAppleTheme.toggle(); return; } const next = document.body.classList.contains('public-dark') ? 'light' : 'dark'; localStorage.setItem('bus-public-theme', next); applyTheme(next); }));
    setOpen(false);
    toggle?.addEventListener('click', (event) => { event.preventDefault(); event.stopPropagation(); setOpen(!drawer?.classList.contains('open')); });
    accountToggle?.addEventListener('click', (event) => { event.preventDefault(); event.stopPropagation(); setOpen(!drawer?.classList.contains('open')); });
    backdrop?.addEventListener('click', () => setOpen(false));
    drawer?.querySelectorAll('[data-public-mobile-close]').forEach((button) => button.addEventListener('click', () => setOpen(false)));
    drawer?.querySelectorAll('a.public-mobile-link').forEach((link) => {
      if (link.dataset.publicPage === 'home') { link.addEventListener('click', () => setOpen(false)); return; }
      if (link.hasAttribute('data-action')) return;
      let destination;
      try { destination = new URL(link.href, window.location.href); } catch { return; }
      if (destination.origin !== window.location.origin) return;
      const targetPath = destination.pathname.slice(basePath.length) || '/';
      if (!['/about.php', '/contact.php', '/privacy.php', '/developers.php'].includes(targetPath)) return;
      link.addEventListener('click', (event) => {
        event.preventDefault();
        setOpen(false);
        window.location.assign(`${destination.pathname}${destination.search}${destination.hash}`);
      });
    });
    drawer?.querySelectorAll('[data-action="customer-bookings"]').forEach((button) => button.addEventListener('click', (event) => { event.preventDefault(); setOpen(false); if (ctx.state.user) ctx.showCustomerBookings?.(); else ctx.openAuth?.('login'); }));
    drawer?.querySelectorAll('[data-action="customer-sessions"]').forEach((button) => button.addEventListener('click', (event) => { event.preventDefault(); setOpen(false); if (ctx.state.user) ctx.showCustomerSessions?.(); else ctx.openAuth?.('login'); }));
    drawer?.querySelectorAll('[data-action="customer-profile"]').forEach((button) => button.addEventListener('click', (event) => { event.preventDefault(); setOpen(false); if (ctx.state.user) ctx.showCustomerProfile?.(); else ctx.openAuth?.('login'); }));
    drawer?.querySelectorAll('[data-action="customer-account"]').forEach((button) => button.addEventListener('click', (event) => { event.preventDefault(); setOpen(false); if (ctx.state.user) ctx.openProfileEditor?.(); else ctx.openAuth?.('login'); }));
    drawer?.querySelectorAll('[data-action="customer-activity"]').forEach((button) => button.addEventListener('click', (event) => { event.preventDefault(); setOpen(false); if (ctx.state.user) ctx.showCustomerActivity?.(); else ctx.openAuth?.('login'); }));
    drawer?.querySelectorAll('[data-action="customer-logout"]').forEach((button) => button.addEventListener('click', (event) => { event.preventDefault(); setOpen(false); if (ctx.state.user) ctx.logout?.(); }));
    drawer?.querySelectorAll('[data-action="login"]').forEach((button) => button.addEventListener('click', () => { setOpen(false); ctx.openAuth?.('login'); }));
    drawer?.querySelectorAll('[data-action="register"]').forEach((button) => button.addEventListener('click', () => { setOpen(false); ctx.openAuth?.('register'); }));
    let touchStartX = 0;
    drawer?.addEventListener('touchstart', (event) => { touchStartX = event.changedTouches[0]?.clientX || 0; }, { passive: true });
    drawer?.addEventListener('touchend', (event) => { const endX = event.changedTouches[0]?.clientX || 0; const rtl = document.documentElement.dir !== 'ltr'; if ((rtl && endX - touchStartX > 55) || (!rtl && touchStartX - endX > 55)) setOpen(false); }, { passive: true });
    if (document.body.dataset.publicMobileEscapeBound !== '1') { document.body.dataset.publicMobileEscapeBound = '1'; document.addEventListener('keydown', (event) => { if (event.key !== 'Escape') return; const currentDrawer = document.querySelector('#public-mobile-drawer'); const currentBackdrop = document.querySelector('#public-mobile-backdrop'); const currentToggle = document.querySelector('#public-nav-toggle'); if (!currentDrawer?.classList.contains('open')) return; currentDrawer.classList.remove('open'); currentBackdrop?.classList.remove('open'); currentDrawer.setAttribute('aria-hidden', 'true'); currentToggle?.setAttribute('aria-expanded', 'false'); document.body.classList.remove('mobile-nav-open'); }); }
    ctx.root?.querySelectorAll('[data-action="notifications"]').forEach((button) => { if (button.dataset.customerNotificationsBound === '1') return; button.dataset.customerNotificationsBound = '1'; button.addEventListener('click', (event) => { event.preventDefault(); if (drawer?.contains(button)) setOpen(false); ctx.showCustomerNotifications?.(); }); }); ctx.refreshCustomerNotifications?.();
  }
  function bindSearch(ctx) {
    const form = ctx.$('#public-search-form');
    bindCityPickers(ctx);
    ctx.$('#public-swap')?.addEventListener('click', () => swapCityValues(ctx.root));
    form?.addEventListener('submit', async (event) => { event.preventDefault(); const query = Object.fromEntries(new FormData(form)); if (!query.origin_city_id || !query.destination_city_id) return ctx.showToast('اختر مدينة الانطلاق والوصول أولًا.', 'error'); if (query.origin_city_id === query.destination_city_id) return ctx.showToast('لا يمكن أن تكون مدينة الانطلاق هي مدينة الوصول.', 'error'); await ctx.searchTrips(query); });
    ctx.$$('.public-quick-date').forEach((button) => button.addEventListener('click', () => { const date = ctx.$('#public-date'); if (!date) return; date.value = button.dataset.quickDate || ''; ctx.$$('.public-quick-date').forEach((item) => item.classList.toggle('active', item === button)); }));
  }
  function emptyState(message, button = '', description = 'استخدم نموذج البحث لاختيار مدينة الانطلاق والوجهة وتاريخ السفر.') { return `<div class="public-empty" role="status" aria-live="polite"><i class="bi bi-binoculars"></i><div class="public-empty-copy"><h2>${message}</h2><p>${description}</p></div>${button}</div>`; }
  function companyFallback(company) { return `<span aria-label="شعار بديل لـ ${company}">${initials(company)}</span>`; }
  function tripImages(ctx, trip) { const gallery = Array.isArray(trip.gallery_images) ? trip.gallery_images : []; return unique([...gallery.map((image) => ctx.mediaPath(typeof image === 'string' ? image : image?.image_path)), ctx.mediaPath(trip.cover_image_path), ctx.mediaPath(trip.logo_path), ctx.mediaPath(trip.exterior_image_path), ctx.mediaPath(trip.interior_image_path)]).slice(0, 3); }
  function seatStatus(trip) { const configuredTotal = Math.max(0, Number(trip.seat_count ?? trip.total_seats ?? 0)); const inventoryAvailable = Number(trip.available_seats ?? configuredTotal); const available = Math.min(configuredTotal, Math.max(0, inventoryAvailable)); const total = configuredTotal; const pending = total === 0; const ratio = total ? available / total : 0; const level = pending ? 'pending' : available === 0 ? 'full' : ratio <= .1 ? 'low' : ratio <= .3 ? 'medium' : 'high'; return { available, total, ratio, level, unassigned: !Number(trip.bus_id), text: pending ? 'لا توجد مقاعد متاحة' : available === 0 ? 'مكتملة' : `${available} مقعدًا متاحًا من ${total}` }; }
  function carousel(ctx, trip) { const images = tripImages(ctx, trip); const index = carouselState.get(Number(trip.id)) || 0; if (!images.length) return `<div class="card-media"><div class="media-fallback" aria-label="لا تتوفر صورة باص لهذه الرحلة"><i class="bi bi-bus-front"></i></div></div>`; const slides = images.map((image, position) => `<img class="carousel-slide" src="${image}" alt="صورة باص رحلة ${ctx.esc(trip.trip_number)} رقم ${position + 1}" loading="lazy" decoding="async">`).join(''); const controls = images.length > 1 ? `<button class="carousel-btn carousel-btn-prev" type="button" data-carousel="prev" data-trip-id="${ctx.esc(trip.id)}" aria-label="الصورة السابقة"><i class="bi bi-chevron-right"></i></button><button class="carousel-btn carousel-btn-next" type="button" data-carousel="next" data-trip-id="${ctx.esc(trip.id)}" aria-label="الصورة التالية"><i class="bi bi-chevron-left"></i></button><div class="carousel-dots">${images.map((_, position) => `<button class="carousel-dot ${position === index ? 'active' : ''}" type="button" data-carousel-index="${position}" data-trip-id="${ctx.esc(trip.id)}" aria-label="عرض الصورة ${position + 1} من ${images.length}" aria-current="${position === index ? 'true' : 'false'}"></button>`).join('')}</div>` : ''; return `<div class="card-media" id="public-carousel-${ctx.esc(trip.id)}"><div class="carousel-track" style="transform:translateX(-${index * 100}%);">${slides}</div>${controls}</div>`; }
  function renderTripCard(ctx, trip) { const seat = seatStatus(trip); const logo = ctx.mediaPath(trip.logo_path); const attendance = routeAttendance(trip.attendance_time) || (trip.departure_at ? clock(new Date(localDate(trip.departure_at).getTime() - 30 * 60 * 1000)) : ''); const busMeta = trip.is_virtual ? '' : [trip.bus_type ? busTypeLabel(trip.bus_type) : '', trip.bus_name, trip.model_year ? String(trip.model_year) : ''].filter(Boolean).join(' · '); const journeyLabel = String(trip.journey_type || '').toLowerCase() === 'indirect' ? 'غير مباشر' : 'مباشر'; const ratingCount = Number(trip.rating_count || 0); const ratingLabel = ratingCount ? `⭐ ${Number(trip.rating || 0).toFixed(1)} / 5 (${ratingCount})` : '⭐ لا توجد تقييمات بعد'; const hasBookableSeats = seat.available > 0; const fullBadge = seat.available === 0 ? `<span class="approved-badge full">${seat.text}</span>` : ''; const cardButton = hasBookableSeats ? `<button class="approved-book" type="button" data-trip="${ctx.esc(trip.id)}" data-segment="${ctx.esc(trip.segment_id)}">احجز الآن <i class="bi bi-arrow-left"></i></button>` : `<button class="approved-book" type="button" disabled>لا توجد مقاعد متاحة</button>`; return `<article class="approved-trip-card"><div class="approved-trip-header"><span class="approved-journey-badge ${journeyLabel === 'غير مباشر' ? 'indirect' : 'direct'}"><i class="bi bi-signpost-2"></i> ${journeyLabel}</span><span class="approved-rating-badge">${ctx.esc(ratingLabel)}</span></div><div style="position:relative">${carousel(ctx, trip)}<div class="card-badges">${fullBadge}</div></div><div class="approved-card-body"><div class="approved-company-row"><div class="approved-company-logo">${logo ? `<img src="${logo}" alt="شعار ${ctx.esc(trip.company_name)}">` : companyFallback(ctx.esc(trip.company_name))}</div><div class="approved-company-info"><div class="approved-company-name" title="${ctx.esc(trip.company_name)}">${ctx.esc(trip.company_name)}</div><div class="approved-company-meta">${trip.bus_type ? `<span class="bus-type-tag ${busTypeLabel(trip.bus_type) === 'سياحي' ? 'tourist' : 'economy'}">${ctx.esc(busTypeLabel(trip.bus_type))}</span>` : ''}<span>${ctx.esc(trip.trip_number)}</span></div></div></div><div class="approved-trip-date"><i class="bi bi-calendar-event"></i><span>${ctx.esc(safeDate(trip.departure_at, { weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' }))}</span></div><div class="approved-route"><div class="approved-point departure"><div class="approved-city">${ctx.esc(trip.origin_name)}</div><div class="approved-time-group">${attendance ? `<div><span class="approved-time-label">وقت الحضور</span><span class="approved-time-value">${ctx.esc(attendance)}</span></div>` : ''}<div><span class="approved-time-label">وقت المغادرة</span><span class="approved-time-value departure">${ctx.esc(clock(trip.departure_at))}</span></div></div></div><div class="approved-route-connector" aria-label="من ${ctx.esc(trip.origin_name)} إلى ${ctx.esc(trip.destination_name)}"><div class="approved-route-line"><span class="approved-route-bus" aria-hidden="true"><i class="bi bi-bus-front-fill"></i></span></div></div><div class="approved-point arrival"><div class="approved-city">${ctx.esc(trip.destination_name)}</div></div></div><div class="approved-seat-section"><div class="approved-seat-info"><span class="approved-seat-label"><i class="bi bi-grid-3x3-gap"></i> المقاعد المتاحة</span><span class="approved-seat-count ${seat.level}">${ctx.esc(seat.text)}</span></div><div class="approved-progress ${seat.level}" role="progressbar" aria-label="المقاعد المتاحة" aria-valuemin="0" aria-valuemax="${seat.total}" aria-valuenow="${seat.available}"><span style="width:${Math.round(seat.ratio * 100)}%"></span></div></div><div class="approved-card-footer"><div><span class="approved-price-label">السعر للفرد</span><strong class="approved-price">${ctx.money(trip.amount, trip.currency_symbol)}</strong>${priceChangeBadge(ctx, trip)}${busMeta ? `<button class="approved-view" type="button" data-view-trip="${ctx.esc(trip.id)}">تفاصيل الباص والرحلة</button>` : ''}</div>${cardButton}</div></div></article>`; }
  function displayedTrips(ctx) { const selected = String(ctx.state.search?.bus_type || ''); const list = ctx.state.search?.trips || []; return selected ? list.filter((trip) => String(trip.bus_type || '') === selected) : list; }
  function availableCompanies(ctx, trips) { const seen = new Set(); const items = []; (trips || []).forEach((trip) => { const id = Number(trip.company_id || 0); if (id && !seen.has(id)) { seen.add(id); const company = (ctx.state.companies || []).find((item) => Number(item.id) === id); items.push({ id, name: trip.company_name || company?.trade_name || 'شركة نقل', logo: trip.logo_path || company?.logo_path || '', rating: trip.company_rating ?? company?.company_rating, ratingCount: trip.company_rating_count ?? company?.company_rating_count }); } }); return items; }
  function priceChangeBadge(ctx, trip) { const enabled = Number(ctx.state.tripDisplay?.show_price_change_badge || 0) === 1; const previous = Number(trip.price_previous_amount); const current = Number(trip.amount); const type = String(trip.price_change_type || ''); if (!enabled || !Number.isFinite(previous) || previous <= 0 || !Number.isFinite(current) || Math.abs(current - previous) < 0.001 || !['increase','decrease'].includes(type)) return ''; const label = type === 'increase' ? 'زيادة في السعر' : 'تخفيض في السعر'; const icon = type === 'increase' ? '↑' : '↓'; return `<span class="price-change-badge ${type}" title="السعر السابق ${ctx.money(previous, trip.currency_symbol)}">${icon} ${label}</span>`; }
  function companiesSummary(ctx, trips) { const companies = availableCompanies(ctx, trips); if (!companies.length) return '<div class="available-companies-empty">لا توجد شركات مرتبطة برحلات مطابقة حاليًا.</div>'; return `<div class="available-companies-inner"><div><span class="available-companies-kicker">حسب الرحلات المتاحة الآن</span><strong>${companies.length} ${companies.length === 1 ? 'شركة متاحة' : 'شركات متاحة'}</strong></div><div class="available-company-list">${companies.slice(0, 6).map((company) => { const logo = ctx.mediaPath(company.logo); return `<span class="available-company-chip">${logo ? `<img src="${logo}" alt="شعار ${ctx.esc(company.name)}">` : `<span class="available-company-fallback">${initials(company.name)}</span>`}<b>${ctx.esc(company.name)}</b>${Number(company.ratingCount || 0) > 0 ? `<small>⭐ ${Number(company.rating || 0).toFixed(1)} (${Number(company.ratingCount)})</small>` : ''}</span>`; }).join('')}</div></div>`; }
 function decorateTripCards(ctx) { carouselTimers.forEach((timer) => clearInterval(timer)); carouselTimers.clear(); const trips = displayedTrips(ctx); ctx.$$('.approved-trip-card').forEach((card, index) => { const trip = trips[index]; if (!trip) return; const routeType = String(trip.route_type || '').toLowerCase() === 'tourist' ? 'سياحي' : 'اقتصادي'; const journeyType = String(trip.journey_type || '').toLowerCase() === 'indirect' ? 'غير مباشر' : 'مباشر'; const tripType = String(trip.trip_type || '').toLowerCase() === 'international' ? 'دولي' : 'محلي'; const recommendation = 'موصى به للحجز'; const body = card.querySelector('.approved-card-body'); if (body) { body.insertAdjacentHTML('afterbegin', `<div class="approved-trip-badges"><span>🚌 ${ctx.esc(routeType)}</span><span>↔ ${ctx.esc(journeyType)}</span><span>🌐 ${ctx.esc(tripType)}</span><span>⭐ التقييم: غير متاح</span><span class="approved-recommendation">✓ ${ctx.esc(recommendation)}</span></div>`); } const logo = card.querySelector('.approved-company-logo'); logo?.classList.add('is-round'); const route = card.querySelector('.approved-route'); if (route) route.innerHTML = `<div class="approved-point departure"><div class="approved-city">${ctx.esc(trip.origin_name)}</div><div class="approved-time-group"><span class="approved-time-label">وقت المغادرة</span><span class="approved-time-value departure">${ctx.esc(clock(trip.departure_at))}</span></div></div><div class="approved-route-connector approved-duration-connector"><div class="approved-route-line"><span class="approved-route-bus" aria-hidden="true"><i class="bi bi-bus-front-fill"></i></span></div><span class="approved-duration-label">مدة الانتظار</span><strong class="approved-duration-value">${ctx.esc(durationLabel(trip.departure_at, trip.arrival_at))}</strong></div><div class="approved-point arrival"><div class="approved-city">${ctx.esc(trip.destination_name)}</div><div class="approved-time-group"><span class="approved-time-label">وقت الحضور</span><span class="approved-time-value">${ctx.esc(attendanceLabel(trip.attendance_time, trip.departure_at))}</span></div></div>`; const images = tripImages(ctx, trip); }); }
  function decorateTripCards(ctx) { carouselTimers.forEach((timer) => clearInterval(timer)); carouselTimers.clear(); const trips = displayedTrips(ctx); ctx.$$('.approved-trip-card').forEach((card, index) => { const trip = trips[index]; if (!trip) return; const routeType = String(trip.route_type || '').toLowerCase() === 'tourist' ? 'سياحي' : 'اقتصادي'; const journeyType = String(trip.journey_type || '').toLowerCase() === 'indirect' ? 'غير مباشر' : 'مباشر'; const tripType = String(trip.trip_type || '').toLowerCase() === 'international' ? 'دولي' : 'محلي'; const ratingCount = Number(trip.rating_count || 0); const rating = ratingCount ? Number(trip.rating || 0).toFixed(1) : ''; const ratingText = ratingCount ? rating + ' / 5 (' + ratingCount + ')' : 'لا توجد تقييمات بعد'; const recommendation = ratingCount && Number(trip.recommendation_percent || 0) >= 70 ? 'موصى به من العملاء' : 'متاحة للحجز'; const body = card.querySelector('.approved-card-body'); if (body) { body.insertAdjacentHTML('afterbegin', `<div class="approved-trip-badges"><span>🚌 ${ctx.esc(routeType)}</span><span>↔ ${ctx.esc(journeyType)}</span><span>🌐 ${ctx.esc(tripType)}</span><span>⭐ ${ctx.esc(ratingText)}</span><span class="approved-recommendation">✓ ${ctx.esc(recommendation)}</span></div>`); } const logo = card.querySelector('.approved-company-logo'); logo?.classList.add('is-round'); const route = card.querySelector('.approved-route'); if (route) route.innerHTML = `<div class="approved-point departure"><div class="approved-city">${ctx.esc(trip.origin_name)}</div><div class="approved-time-group"><span class="approved-time-label">وقت المغادرة</span><span class="approved-time-value departure">${ctx.esc(clock(trip.departure_at))}</span></div></div><div class="approved-route-connector approved-duration-connector"><div class="approved-route-line"><span class="approved-route-bus" aria-hidden="true"><i class="bi bi-bus-front-fill"></i></span></div><span class="approved-duration-label">مدة الانتظار</span><strong class="approved-duration-value">${ctx.esc(durationLabel(trip.departure_at, trip.arrival_at))}</strong></div><div class="approved-point arrival"><div class="approved-city">${ctx.esc(trip.destination_name)}</div><div class="approved-time-group"><span class="approved-time-label">وقت الحضور</span><span class="approved-time-value">${ctx.esc(attendanceLabel(trip.attendance_time, trip.departure_at))}</span></div></div>`; const images = tripImages(ctx, trip); }); }
  function bindResults(ctx) { decorateTripCards(ctx); const updateCarousel = (id, index) => { const track = ctx.$(`#public-carousel-${id} .carousel-track`); if (track) track.style.transform = `translateX(-${index * 100}%)`; ctx.$$(`[data-carousel-index][data-trip-id="${id}"]`).forEach((dot) => { const active = Number(dot.dataset.carouselIndex) === index; dot.classList.toggle('active', active); dot.setAttribute('aria-current', String(active)); }); }; ctx.$$('[data-trip]').forEach((button) => button.addEventListener('click', () => ctx.chooseTrip(Number(button.dataset.trip), Number(button.dataset.segment)))); ctx.$$('[data-view-trip]').forEach((button) => button.addEventListener('click', () => ctx.viewTrip(Number(button.dataset.viewTrip)))); ctx.$$('[data-carousel]').forEach((button) => button.addEventListener('click', (event) => { event.preventDefault(); event.stopPropagation(); const id = Number(button.dataset.tripId); const trip = (ctx.state.search?.trips || []).find((item) => Number(item.id) === id); const images = trip ? tripImages(ctx, trip) : []; if (images.length < 2) return; const current = carouselState.get(id) || 0; const next = (current + (button.dataset.carousel === 'next' ? 1 : -1) + images.length) % images.length; carouselState.set(id, next); updateCarousel(id, next); })); ctx.$$('[data-carousel-index]').forEach((button) => button.addEventListener('click', (event) => { event.preventDefault(); event.stopPropagation(); const id = Number(button.dataset.tripId); const index = Number(button.dataset.carouselIndex); carouselState.set(id, index); updateCarousel(id, index); })); }
  function renderCmsHomeCard(ctx, item) {
    const content = item.content || {};
    const image = content.image || content.image_url || item.og_image || '';
    const body = String(content.body || content.description || content.answer || content.quote || content.summary || item.excerpt || '').replace(/<[^>]*>/g, ' ').replace(/\s+/g, ' ').trim();
    const type = String(item.content_type || '');
    const slug = String(item.slug || '');
    const allowedTypes = ['article', 'destination', 'offer', 'faq', 'testimonial', 'ad'];
    const language = String(document.body.dataset.languageCode || 'ar');
    const base = String(ctx.appBasePath || '').replace(/\/$/, '');
    const href = allowedTypes.includes(type) && /^[a-z0-9-]+$/i.test(slug)
      ? `${base}/content/${encodeURIComponent(type)}/${encodeURIComponent(slug)}/?lang=${encodeURIComponent(language)}`
      : '';
    const imageUrl = image ? ctx.cmsAssetUrl(image) : '';
    return `<article class="cms-home-card">${imageUrl ? `<img src="${imageUrl}" alt="${ctx.esc(item.title)}" loading="lazy">` : ''}<div class="cms-home-card-body"><span class="cms-home-card-type">${ctx.esc(item.type_label || type)}</span><h3>${ctx.esc(item.title)}</h3>${body ? `<p>${ctx.esc(body.slice(0, 180))}</p>` : ''}${href ? `<a class="public-outline" href="${ctx.esc(href)}">قراءة المزيد</a>` : ''}</div></article>`;
  }
  async function renderDynamicCmsHome(ctx) {
    const target = ctx.$('#home-dynamic-content');
    if (!target) return;
    try {
      const types = ['ad', 'offer', 'article', 'destination', 'faq', 'testimonial'];
      const responses = await Promise.all(types.map((type) => ctx.api(`content/${type}?limit=4`)));
      const items = responses.flatMap((response) => response.items || []).slice(0, 6);
      if (!items.length) { target.remove(); return; }
      target.innerHTML = `<div class="results-head"><h2 class="results-title">محتوى المنصة</h2><span class="results-count">منشور</span></div><div class="cms-home-grid">${items.map((item) => renderCmsHomeCard(ctx, item)).join('')}</div>`;
    } catch (error) {
      target.remove();
      console.warn('CMS public content was not loaded', error);
    }
  }
  async function renderHomeBase(ctx) { ctx.root.innerHTML = `<div class="rihla-public">${header(ctx)}<main><section class="hero"><div class="hero-inner"><span class="hero-badge"><i class="bi bi-shield-check"></i> منصة حجز رحلات الباصات</span><h1 class="hero-title">لا تلف.. قارن واحجز!</h1><p class="hero-subtitle">ابحث عن الرحلة المناسبة، ثم تابع الحجز بخطوات واضحة.</p></div></section>${searchForm(ctx)}${quickDateChoices(ctx)}<section class="available-companies" id="home-companies-summary" aria-label="الشركات المتاحة"></section><section class="results-section" id="home-trips-section"><div class="results-head"><h2 class="results-title">الرحلات المتاحة</h2><span class="results-count" id="home-trips-count">جارٍ تحميل الرحلات…</span></div><div id="home-trips-content">${emptyState('جارٍ تحميل الرحلات القادمة')}</div></section><section class="results-section cms-home-section" id="home-dynamic-content" aria-label="محتوى المنصة"></section></main>${footer(ctx)}</div>`; bindChrome(ctx); try { await ctx.preloadPublic(); const form = ctx.$('#public-search-form'); if (form) { form.outerHTML = searchForm(ctx); bindSearch(ctx); } const upcoming = (await ctx.api('trips/upcoming?limit=20')).items || []; ctx.state.search = { trips: upcoming, bus_type: '', date: new Date(Date.now() + 86400000).toISOString().slice(0, 10) }; const visible = displayedTrips(ctx); const count = ctx.$('#home-trips-count'); const content = ctx.$('#home-trips-content'); if (count) count.textContent = visible.length === 1 ? 'رحلة واحدة متاحة' : `${visible.length} رحلات قادمة`; if (content) content.innerHTML = visible.length ? `<div class="trip-grid">${visible.map((trip) => renderTripCard(ctx, trip)).join('')}</div>` : emptyState('لا توجد رحلات مفتوحة وقابلة للحجز حاليًا', '', 'لا تتوفر رحلات منشورة بتاريخ قادم الآن. جرّب تاريخًا أو مدنًا مختلفة.'); const companiesSummaryTarget = ctx.$('#home-companies-summary'); if (companiesSummaryTarget) companiesSummaryTarget.innerHTML = visible.length ? companiesSummary(ctx, visible) : ''; bindResults(ctx); await renderDynamicCmsHome(ctx); } catch (error) { const count = ctx.$('#home-trips-count'); const content = ctx.$('#home-trips-content'); if (count) count.textContent = 'تعذر تحميل الرحلات'; if (content) content.innerHTML = emptyState('تعذر تحميل الرحلات حاليًا', '<button class="search-btn" id="retry-home-trips" type="button">إعادة المحاولة</button>'); ctx.$('#retry-home-trips')?.addEventListener('click', () => renderHome(ctx)); ctx.showToast(error.message || 'تعذر تحميل الرحلات.', 'error'); } }
  async function renderHome(ctx) {
    await renderHomeBase(ctx);
    try {
      const page = (await ctx.api('cms/pages/home')).page;
      const sections = (Array.isArray(page?.sections) ? page.sections : []).filter((section) => Number(section.is_active) !== 0);
      const hero = sections.find((section) => section.type === 'hero');
      const heroNode = ctx.$('main > .hero');
      if (hero && heroNode) heroNode.outerHTML = cmsSection(ctx, hero);
      const extra = sections.filter((section) => section !== hero).map((section) => cmsSection(ctx, section)).join('');
      // Keep the primary search as the first actionable block. CMS sections
      // (including the platform features/services section) belong underneath it.
      if (extra) ctx.$('.search-wrapper')?.insertAdjacentHTML('afterend', extra);
      sections.filter((section) => section.type === 'contact').forEach(() => bindContactForm(ctx));
    } catch (_) {
      // Keep the live search and trip list available if CMS content is unavailable.
    }
  }
  function renderResults(ctx) { const trips = displayedTrips(ctx); const query = ctx.state.search || {}; ctx.root.innerHTML = `<div class="rihla-public">${header(ctx)}<main><section class="hero"><div class="hero-inner"><span class="hero-badge"><i class="bi bi-search"></i> نتائج مرتبطة ببيانات النظام</span><h1 class="hero-title">الرحلات المتاحة</h1><p class="hero-subtitle">راجع وقت الرحلة والمقاعد المتاحة والسعر ثم تابع لاختيار مقعدك.</p></div></section>${searchForm(ctx, query)}<section class="results-section"><div class="results-head"><h2 class="results-title">الرحلات المتاحة</h2><span class="results-count">${trips.length === 1 ? 'رحلة واحدة' : `${trips.length} رحلات`}</span></div>${trips.length ? `<section class="available-companies" aria-label="الشركات المطابقة">${companiesSummary(ctx, trips)}</section><div class="trip-grid">${trips.map((trip) => renderTripCard(ctx, trip)).join('')}</div>` : emptyState('لا توجد رحلات مطابقة', '<a class="public-empty-action" href="#public-search-form"><i class="bi bi-sliders"></i> تعديل البحث</a>', 'جرّب تغيير تاريخ السفر أو مدينة الانطلاق أو الوصول، ثم ابحث مجددًا.') }</section></main>${footer(ctx)}</div>`; bindChrome(ctx); bindSearch(ctx); bindResults(ctx); }
  function renderLoading(ctx) { ctx.root.innerHTML = `<div class="rihla-public">${header(ctx)}<main class="results-section">${emptyState('جارٍ البحث في الرحلات المتاحة')}</main>${footer(ctx)}</div>`; bindChrome(ctx); }
  function renderError(ctx, query, message) { ctx.root.innerHTML = `<div class="rihla-public">${header(ctx)}<main class="results-section">${emptyState(ctx.esc(message || 'تعذر إتمام البحث الآن'), `<button class="search-btn" id="retry-public-search" type="button">إعادة المحاولة</button>`)}</main>${footer(ctx)}</div>`; bindChrome(ctx); ctx.$('#retry-public-search')?.addEventListener('click', () => ctx.searchTrips(query)); }
  const contactIcon = (type) => ({ phone: 'bi-telephone', whatsapp: 'bi-whatsapp', email: 'bi-envelope', location: 'bi-geo-alt', hours: 'bi-clock', custom: 'bi-info-circle' }[type] || 'bi-info-circle');
  const contactHref = (ctx, item) => { const value = String(item.value || '').trim(); if (item.type === 'email' && /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(value)) return `mailto:${ctx.esc(value)}`; if (item.type === 'phone' && /^[+\d\s()\-]{7,32}$/.test(value)) return `tel:${ctx.esc(value.replace(/\s+/g, ''))}`; if (item.type === 'whatsapp' && /^[+\d\s()\-]{7,32}$/.test(value)) return `https://wa.me/${ctx.esc(value.replace(/\D/g, ''))}`; return '';
  };
  const contactForm = () => `<section class="public-contact-form-wrap"><div class="inner-head contact-form-head"><h2>أرسل لنا رسالة</h2><p>أدخل بياناتك وسيراجع فريق الدعم رسالتك من لوحة التحكم.</p></div><form id="public-contact-form" class="public-contact-form" novalidate><div class="contact-form-grid"><div class="field"><label for="contact-full-name">الاسم الكامل</label><input id="contact-full-name" name="full_name" type="text" minlength="2" maxlength="120" autocomplete="name" required></div><div class="field"><label for="contact-phone">رقم الهاتف</label><input id="contact-phone" name="phone" type="tel" minlength="5" maxlength="40" inputmode="tel" autocomplete="tel" required></div><div class="field"><label for="contact-email">البريد الإلكتروني</label><input id="contact-email" name="email" type="email" maxlength="190" autocomplete="email" required></div><div class="field"><label for="contact-subject">الموضوع</label><input id="contact-subject" name="subject" type="text" minlength="3" maxlength="180" required></div><div class="field wide"><label for="contact-message">المحتوى</label><textarea id="contact-message" name="message" minlength="5" maxlength="5000" rows="6" required></textarea></div><div class="field contact-honeypot" aria-hidden="true"><label for="contact-website">الموقع</label><input id="contact-website" name="website" type="text" tabindex="-1" autocomplete="off"></div></div><div class="contact-form-footer"><button class="search-btn" type="submit" id="contact-submit"><i class="bi bi-send"></i> إرسال الرسالة</button><span id="contact-form-status" class="muted" role="status" aria-live="polite"></span></div></form></section>`;
  const bindContactForm = (ctx) => {
    const form = ctx.$('#public-contact-form');
    if (!form || form.dataset.bound === '1') return;
    form.dataset.bound = '1';
    const en = document.body.dataset.languageCode === 'en';
    const button = ctx.$('#contact-submit', form);
    const status = ctx.$('#contact-form-status', form);
    const setStatus = (message, type = '') => { if (status) { status.textContent = message; status.dataset.state = type; } };
    form.addEventListener('click', (event) => event.stopPropagation());
    form.addEventListener('submit', async (event) => {
      event.preventDefault(); event.stopPropagation();
      const values = Object.fromEntries(new FormData(form));
      const required = en
        ? [['full_name','Enter your full name'],['phone','Enter your phone number'],['email','Enter your email address'],['subject','Enter a subject'],['message','Enter your message']]
        : [['full_name','اكتب الاسم الكامل'],['phone','اكتب رقم الهاتف'],['email','اكتب البريد الإلكتروني'],['subject','اكتب موضوع الرسالة'],['message','اكتب محتوى الرسالة']];
      const missing = required.find(([key]) => !String(values[key] || '').trim());
      if (missing) { setStatus(missing[1], 'error'); form.querySelector(`[name="${missing[0]}"]`)?.focus(); return; }
      if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(String(values.email).trim())) {
        setStatus(en ? 'Please enter a valid email address.' : 'تحقق من البريد الإلكتروني.', 'error');
        form.querySelector('[name="email"]')?.focus(); return;
      }
      values.full_name = String(values.full_name).trim(); values.phone = String(values.phone).trim();
      values.email = String(values.email).trim(); values.subject = String(values.subject).trim(); values.message = String(values.message).trim();
      if (button) button.disabled = true;
      setStatus(en ? 'Sending your message…' : 'جارٍ إرسال الرسالة…', 'loading');
      try {
        await ctx.api('contact-messages', { method: 'POST', body: JSON.stringify(values) });
        form.reset();
        setStatus(en ? 'Your message was sent successfully. Our support team will review it.' : 'تم إرسال رسالتك بنجاح، وسيراجعها فريق الدعم.', 'success');
        ctx.showToast(en ? 'Message sent successfully.' : 'تم إرسال الرسالة بنجاح.', 'success');
      } catch (error) {
        const message = en ? 'Unable to send your message right now. Please try again later.' : (error.message || 'تعذر إرسال الرسالة.');
        setStatus(message, 'error'); ctx.showToast(message, 'error');
      } finally { if (button) button.disabled = false; }
    });
  };
  const contactCards = (ctx) => { const items = ctx.state.contactChannels || []; if (!items.length) return `<div class="public-copy"><h2>قنوات التواصل</h2><p>لا توجد قنوات تواصل نشطة حاليًا. يمكن للمشرف إضافتها وإدارة حالتها من لوحة التحكم.</p></div>`; return `<div class="public-contact-grid">${items.map((item) => { const href = contactHref(ctx, item); const value = ctx.esc(item.value); return `<article class="public-contact"><i class="bi ${contactIcon(item.type)}"></i><strong>${ctx.esc(item.title_ar)}</strong>${href ? `<a href="${href}" rel="noopener">${value}</a>` : `<span>${value}</span>`}${item.description_ar ? `<small>${ctx.esc(item.description_ar)}</small>` : ''}</article>`; }).join('')}</div>`; };
  const contactFormLocalized = (ctx) => { const en = document.body.dataset.languageCode === 'en'; const t = en ? { title: 'Contact the Rihla team', intro: 'Send your question through the form. Our team will review the details and follow up.', name: 'Full name', phone: 'Phone number', email: 'Email address', subject: 'Subject', message: 'Your message', website: 'Website', send: 'Send message' } : { title: 'تواصل مع فريق رحلة', intro: 'اكتب استفسارك بوضوح، وسيراجع فريق المنصة رسالتك ويتابعها.', name: 'الاسم الكامل', phone: 'رقم الهاتف', email: 'البريد الإلكتروني', subject: 'الموضوع', message: 'اكتب رسالتك هنا', website: 'الموقع', send: 'إرسال الرسالة' }; return `<section class="public-contact-form-wrap"><div class="inner-head contact-form-head"><h1>${t.title}</h1><p>${t.intro}</p></div><form id="public-contact-form" class="public-contact-form" novalidate><div class="contact-form-grid"><div class="field"><label for="contact-full-name">${t.name}</label><input id="contact-full-name" name="full_name" type="text" minlength="2" maxlength="120" autocomplete="name" required></div><div class="field"><label for="contact-phone">${t.phone}</label><input id="contact-phone" name="phone" type="tel" minlength="5" maxlength="40" inputmode="tel" autocomplete="tel" required></div><div class="field"><label for="contact-email">${t.email}</label><input id="contact-email" name="email" type="email" maxlength="190" autocomplete="email" required></div><div class="field"><label for="contact-subject">${t.subject}</label><input id="contact-subject" name="subject" type="text" minlength="3" maxlength="180" required></div><div class="field wide"><label for="contact-message">${t.message}</label><textarea id="contact-message" name="message" minlength="5" maxlength="5000" rows="6" required></textarea></div><div class="field contact-honeypot" aria-hidden="true"><label for="contact-website">${t.website}</label><input id="contact-website" name="website" type="text" tabindex="-1" autocomplete="off"></div></div><div class="contact-form-footer"><button class="search-btn" type="submit" id="contact-submit"><i class="bi bi-send"></i> ${t.send}</button><span id="contact-form-status" class="muted" role="status" aria-live="polite"></span></div></form></section>`; };
  const contactCardsLocalized = (ctx) => { const en = document.body.dataset.languageCode === 'en'; const items = ctx.state.contactChannels || []; if (!items.length) return `<div class="public-copy"><h2>${en ? 'Contact channels' : 'قنوات التواصل'}</h2><p>${en ? 'There are no active contact channels at the moment.' : 'لا توجد قنوات تواصل نشطة حاليًا.'}</p></div>`; const labels = { phone: 'Phone', whatsapp: 'WhatsApp', email: 'Email', hours: 'Business hours', location: 'Location', custom: 'Contact' }; const descriptions = { phone: 'Support and bookings: 08:00–20:00.', whatsapp: 'Quick messages for customer support.', email: 'For enquiries and support requests.', hours: 'Except on official holidays.' }; return `<div class="public-contact-grid">${items.map((item) => { const href = contactHref(ctx, item); const displayValue = en && item.type === 'hours' ? 'Daily: 08:00–20:00' : item.value; const value = ctx.esc(displayValue); const title = en ? (item.title_en || labels[item.type] || item.title_ar) : item.title_ar; const description = en ? (item.description_en || descriptions[item.type] || '') : item.description_ar; return `<article class="public-contact"><i class="bi ${contactIcon(item.type)}"></i><strong>${ctx.esc(title)}</strong>${href ? `<a href="${href}" rel="noopener">${value}</a>` : `<span>${value}</span>`}${description ? `<small>${ctx.esc(description)}</small>` : ''}</article>`; }).join('')}</div>`; };
  const contactSocialDisclosure = (ctx) => { const en = document.body.dataset.languageCode === 'en'; return `<section class="contact-social" aria-label="${en ? 'Contact options' : 'خيارات التواصل'}"><button class="contact-social-toggle" type="button" aria-expanded="false" aria-controls="contact-social-links"><i class="bi bi-share" aria-hidden="true"></i><span>${en ? 'Contact options' : 'خيارات التواصل'}</span><i class="bi bi-chevron-down contact-social-chevron" aria-hidden="true"></i></button><div class="contact-social-links" id="contact-social-links" hidden></div></section>`; };
  function bindContactSocialDisclosure(ctx) { const button = ctx.$('.contact-social-toggle'); const panel = ctx.$('#contact-social-links'); if (!button || !panel || button.dataset.bound === '1') return; button.dataset.bound = '1'; const en = document.body.dataset.languageCode === 'en'; const allowedHosts = new Set(['facebook.com','www.facebook.com','instagram.com','www.instagram.com','tiktok.com','www.tiktok.com','x.com','www.x.com','twitter.com','www.twitter.com','youtube.com','www.youtube.com','youtu.be','linkedin.com','www.linkedin.com','snapchat.com','www.snapchat.com','threads.net','www.threads.net']); const links = (ctx.state.contactChannels || []).map((item) => { let href = ''; let icon = 'bi-link-45deg'; let label = item.title_en || item.title_ar || (en ? 'Social media' : 'تواصل اجتماعي'); if (item.type === 'whatsapp') { href = contactHref(ctx, item); icon = 'bi-whatsapp'; label = en ? 'WhatsApp' : 'واتساب'; } else if (item.type === 'custom') { try { const url = new URL(String(item.value || '').trim()); if (url.protocol === 'https:' && allowedHosts.has(url.hostname.toLowerCase())) href = url.href; } catch (_) {} } if (!href) return ''; return `<a class="contact-social-link" href="${ctx.esc(href)}" target="_blank" rel="noopener noreferrer"><i class="bi ${icon}" aria-hidden="true"></i><span>${ctx.esc(label)}</span></a>`; }).filter(Boolean); panel.innerHTML = links.length ? links.join('') : `<p class="contact-social-empty">${en ? 'Social links will appear here when added by the platform.' : 'ستظهر روابط الحسابات هنا عند إضافتها واعتمادها من إدارة المنصة.'}</p>`; button.addEventListener('click', () => { const expanded = button.getAttribute('aria-expanded') === 'true'; button.setAttribute('aria-expanded', String(!expanded)); panel.hidden = expanded; }); }
  function developerCenter(ctx) { return window.RihlaDeveloperCenter ? window.RihlaDeveloperCenter(ctx) : '<section class="inner-page"><div class="public-copy"><h2>مركز المطورين</h2><p>تعذر تحميل التوثيق حاليًا.</p></div></section>'; }
  const cmsNl2br = (ctx, text) => ctx.esc(String(text || '')).replace(/\n/g, '<br>');
  function cmsVideoEmbed(ctx, url, caption) {
    const value = String(url || '').trim();
    if (!value) return '';
    const captionHtml = caption ? `<p class="cms-video-caption">${ctx.esc(caption)}</p>` : '';
    const frame = (src) => `<div class="cms-video-frame"><iframe src="${ctx.esc(src)}" title="${ctx.esc(caption || 'فيديو')}" loading="lazy" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture" allowfullscreen></iframe></div>`;
    const yt = value.match(/(?:youtube\.com\/(?:watch\?v=|embed\/|shorts\/)|youtu\.be\/)([A-Za-z0-9_-]{6,})/);
    if (yt) return frame(`https://www.youtube.com/embed/${yt[1]}`) + captionHtml;
    const vimeo = value.match(/vimeo\.com\/(?:video\/)?(\d+)/);
    if (vimeo) return frame(`https://player.vimeo.com/video/${vimeo[1]}`) + captionHtml;
    const src = ctx.cmsAssetUrl ? ctx.cmsAssetUrl(value) : value;
    return `<div class="cms-video-frame"><video controls preload="metadata" src="${ctx.esc(src)}"></video></div>` + captionHtml;
  }
  function cmsSection(ctx, section) {
    const content = section.content || {};
    const esc = ctx.esc;
    const asset = (path) => (ctx.cmsAssetUrl ? ctx.cmsAssetUrl(path) : String(path || ''));
    const link = (url) => publicMenuUrl(ctx, url);
    const color = (value) => /^#[0-9a-f]{6}$/i.test(String(value || '')) ? String(value) : '';
    const items = Array.isArray(content.items) ? content.items : [];
    const title = section.title_ar ? `<h2 class="cms-section-title">${esc(section.title_ar)}</h2>` : '';
    switch (section.type) {
      case 'hero':
        return `<section class="cms-hero" style="${color(content.background_color) ? `--cms-hero-bg:${color(content.background_color)};` : ''}${color(content.text_color) ? `--cms-hero-color:${color(content.text_color)};` : ''}">${title}<div class="cms-hero-inner">${content.text ? `<p class="cms-hero-text">${cmsNl2br(ctx, content.text)}</p>` : ''}${content.btn_text ? `<a class="cms-btn cms-btn-primary" href="${esc(link(content.btn_link || '#'))}">${esc(content.btn_text)}</a>` : ''}</div></section>`;
      case 'text':
        return `<section class="cms-block cms-text">${title}<div class="public-copy">${cmsNl2br(ctx, content.text)}</div></section>`;
      case 'image':
        return `<section class="cms-block cms-image">${title}<figure><img src="${esc(asset(content.image_url))}" alt="${esc(content.alt || section.title_ar || '')}" loading="lazy"></figure></section>`;
      case 'gallery':
        return `<section class="cms-block cms-gallery">${title}<div class="cms-gallery-grid">${items.map((item) => `<figure><img src="${esc(asset(item.image_url))}" alt="${esc(item.caption || '')}" loading="lazy">${item.caption ? `<figcaption>${esc(item.caption)}</figcaption>` : ''}</figure>`).join('')}</div></section>`;
      case 'video':
        return `<section class="cms-block cms-video">${title}${cmsVideoEmbed(ctx, content.video_url, content.caption)}</section>`;
      case 'links':
        return `<section class="cms-block cms-links">${title}<div class="cms-links-row">${items.map((item) => `<a class="cms-btn ${item.style === 'outline' ? 'cms-btn-outline' : 'cms-btn-primary'}" href="${esc(link(item.url))}" ${item.target === '_blank' ? 'target="_blank" rel="noopener"' : ''}>${esc(item.label || '')}</a>`).join('')}</div></section>`;
      case 'services':
        return `<section class="cms-block cms-services">${title}<div class="cms-services-grid">${items.map((item) => `<article class="cms-service-card">${item.icon ? `<i class="bi ${esc(item.icon)}"></i>` : ''}<h3>${esc(item.title || '')}</h3>${item.description ? `<p>${esc(item.description)}</p>` : ''}${item.link ? `<a href="${esc(link(item.link))}">المزيد <i class="bi bi-arrow-left"></i></a>` : ''}</article>`).join('')}</div></section>`;
      case 'faq':
        return `<section class="cms-block cms-faq">${title}<div class="cms-faq-list">${items.map((item) => `<details class="cms-faq-item"><summary>${esc(item.question || '')}</summary><div class="cms-faq-answer">${cmsNl2br(ctx, item.answer)}</div></details>`).join('')}</div></section>`;
      case 'map':
        return content.map_url ? `<section class="cms-block cms-map">${title}<div class="cms-map-frame"><iframe src="${esc(content.map_url)}" loading="lazy" title="${esc(section.title_ar || 'خريطة الموقع')}" referrerpolicy="no-referrer-when-downgrade"></iframe></div></section>` : '';
      case 'contact':
        if (ctx.root.dataset.cmsSlug === 'contact') return `<section class="cms-block cms-contact">${contactFormLocalized(ctx)}${contactSocialDisclosure(ctx)}</section>`;
        return `<section class="cms-block cms-contact">${title}${content.text ? `<div class="public-copy"><p>${cmsNl2br(ctx, content.text)}</p></div>` : ''}${String(content.show_channels) !== '0' ? contactCardsLocalized(ctx) : ''}${String(content.show_form) !== '0' ? contactFormLocalized(ctx) : ''}</section>`;
      case 'html':
        return `<section class="cms-block cms-html">${title}${content.html || ''}</section>`;
      case 'divider':
        return content.style === 'space' ? `<div class="cms-divider-space" style="height:${Math.max(0, Number(content.height) || 40)}px"></div>` : '<hr class="cms-divider-line">';
      default:
        return '';
    }
  }
  async function renderCmsPage(ctx) {
    const notFound = ctx.root.dataset.cmsNotFound === '1';
    const slug = String(ctx.root.dataset.cmsSlug || '');
    const en = document.body.dataset.languageCode === 'en';
    ctx.root.setAttribute('aria-busy', 'true');
    ctx.root.innerHTML = `<section class="cms-route-loading" role="status" aria-live="polite"><span class="cms-route-spinner" aria-hidden="true"></span><p>${en ? 'Loading page…' : 'جارٍ تحميل الصفحة…'}</p></section>`;
    let page = null;
    if (ctx.state.publicCmsPage?.slug === slug) page = ctx.state.publicCmsPage.page || null;
    else if (!notFound && slug && ctx.api) {
      try { page = (await ctx.api(`cms/pages/${encodeURIComponent(slug)}`)).page || null; } catch { page = null; }
    }
    if (!page) { ctx.root.setAttribute('aria-busy', 'false'); renderCmsNotFound(ctx); return; }
    let sections = (Array.isArray(page.sections) ? page.sections : []).filter((section) => Number(section.is_active) !== 0);
    if (slug === 'contact') sections = sections.filter((section) => section.type === 'contact');
    if (sections.some((section) => section.type === 'contact') && !ctx.state.publicContactChannelsLoaded) {
      try { ctx.state.contactChannels = (await ctx.api('contact-channels')).items || []; } catch { ctx.state.contactChannels = []; }
      ctx.state.publicContactChannelsLoaded = true;
    }
    const hasHero = sections.some((section) => section.type === 'hero');
    const head = (slug !== 'contact' && !hasHero && page.title_ar) ? `<div class="inner-head"><h1>${ctx.esc(page.title_ar)}</h1><div class="head-line"></div></div>` : '';
    const body = sections.map((section) => cmsSection(ctx, section)).join('');
    const pageVariant = ['about', 'contact', 'privacy'].includes(slug) ? ` cms-page-${slug}` : '';
    ctx.root.innerHTML = `<div class="rihla-public">${header(ctx, 'cms')}<main><section class="inner-page cms-page${pageVariant}">${head}${body || '<div class="public-copy"><p>لا يوجد محتوى منشور في هذه الصفحة بعد.</p></div>'}</section></main>${footer(ctx)}</div>`;
    ctx.root.setAttribute('aria-busy', 'false');
    applyPageVisibility(ctx);
    bindChrome(ctx);
    if (sections.some((section) => section.type === 'contact')) { bindContactForm(ctx); if (slug === 'contact') bindContactSocialDisclosure(ctx); }
  }
  const renderStaticPage = renderPage;
  renderPage = async function(ctx, page) {
    if (page === 'content') { await renderDynamicContentPage(ctx); return; }
    if (['about', 'contact', 'privacy', 'developers', 'terms'].includes(page)) {
      ctx.root.dataset.cmsSlug = page;
      ctx.root.dataset.cmsNotFound = '0';
      await renderCmsPage(ctx);
      return;
    }
    await renderStaticPage(ctx, page);
  };
  async function renderDynamicContentPage(ctx) {
    const type = String(ctx.root.dataset.contentType || '');
    const slug = String(ctx.root.dataset.contentSlug || '');
    if (!type || !slug || ctx.root.dataset.contentNotFound === '1') { renderCmsNotFound(ctx); return; }
    let item = null;
    try { item = (await ctx.api(`content/${encodeURIComponent(type)}/${encodeURIComponent(slug)}`)).item || null; } catch { item = null; }
    if (!item) { renderCmsNotFound(ctx); return; }
    const content = item.content || {};
    const image = content.image || content.image_url || item.og_image || '';
    const body = content.body || content.description || item.excerpt || '';
    const cta = content.cta_url || '';
    const ctaLabel = content.cta_text || 'المزيد';
    ctx.root.innerHTML = `<div class="rihla-public">${header(ctx)}<main><article class="inner-page dynamic-content-page"><div class="inner-head"><span class="hero-badge"><i class="bi bi-${type === 'article' ? 'journal-text' : type === 'offer' ? 'tags' : 'stars'}"></i> ${ctx.esc(item.type_label || type)}</span><h1>${ctx.esc(item.title)}</h1>${item.excerpt ? `<p>${ctx.esc(item.excerpt)}</p>` : ''}<div class="head-line"></div></div>${image ? `<figure class="dynamic-content-image"><img src="${ctx.esc(image)}" alt="${ctx.esc(item.title)}" loading="eager"></figure>` : ''}<div class="public-copy dynamic-content-body">${cmsNl2br(ctx, body)}</div>${cta ? `<p class="dynamic-content-cta"><a class="search-btn" href="${ctx.esc(cta)}" rel="noopener">${ctx.esc(ctaLabel)}</a></p>` : ''}</article></main>${footer(ctx)}</div>`;
    applyPageVisibility(ctx);
    bindChrome(ctx);
  }
  function renderCmsNotFound(ctx) {
    const base = String(ctx.appBasePath || '').replace(/\/$/, '');
    ctx.root.innerHTML = `<div class="rihla-public">${header(ctx)}<main><section class="inner-page"><div class="inner-head"><h1>الصفحة غير متاحة</h1><p>الصفحة المطلوبة غير موجودة أو غير منشورة حاليًا.</p><div class="head-line"></div></div><div class="public-copy"><p>يمكنك العودة إلى <a href="${ctx.esc(base)}/">الصفحة الرئيسية</a> لمتابعة البحث عن رحلتك.</p></div></section></main>${footer(ctx)}</div>`;
    applyPageVisibility(ctx);
    bindChrome(ctx);
  }
  async function renderPage(ctx, page) { if (page === 'cms') { await renderCmsPage(ctx); return; } if (page !== 'home' && page !== 'bookings' && !pageVisible(ctx, page)) { const settings = pageConfig(ctx, page); ctx.root.innerHTML = `<div class="rihla-public">${header(ctx, page)}<main><section class="inner-page"><div class="inner-head"><h1>الصفحة غير متاحة حاليًا</h1><p>تم إخفاء هذه الصفحة من إعدادات المنصة.</p><div class="head-line"></div></div></section></main>${footer(ctx)}</div>`; applyPageVisibility(ctx); bindChrome(ctx); return; } if (page === 'bookings') { await ctx.showCustomerBookings?.(); return; } if (page === 'contact' && !ctx.state.contactChannels.length) { try { ctx.state.contactChannels = (await ctx.api('contact-channels')).items; } catch (error) { ctx.showToast(error.message, 'error'); } } const pageData = pageConfig(ctx, page); let content = ''; if (page === 'developers') content = developerCenter(ctx); else if (page === 'about') content = `<section class="inner-page"><div class="inner-head"><h1>${ctx.esc(pageData.title_ar || 'من نحن')}</h1><p>${ctx.esc(pageData.intro_ar || 'منصة رقمية تساعد المسافرين على البحث عن رحلات الباصات المتاحة في النظام واستكمال طلب الحجز.')}</p><div class="head-line"></div></div><div class="public-info-grid"><div class="public-info-card"><i class="bi bi-search"></i><strong>ابحث</strong><span>حدد المسار وتاريخ السفر</span></div><div class="public-info-card"><i class="bi bi-grid-3x3-gap"></i><strong>اختر مقعدك</strong><span>راجع المقاعد المتاحة</span></div><div class="public-info-card"><i class="bi bi-ticket-perforated"></i><strong>أرسل طلبك</strong><span>أكمل بيانات المسافرين</span></div></div><div class="public-copy"><h2>كيف تعمل المنصة؟</h2><p>${ctx.esc(pageData.body_ar || 'ابدأ بتحديد مدينة الانطلاق ومدينة الوصول وتاريخ السفر. عند ظهور رحلة مناسبة، انتقل إلى مخطط المقاعد ثم سجّل الدخول لإرسال طلب الحجز وفق قواعد النظام الحالية.')}</p></div></section>`; else if (page === 'contact') content = `<section class="inner-page"><div class="inner-head"><h1>${ctx.esc(pageData.title_ar || 'اتصل بنا')}</h1><p>${ctx.esc(pageData.intro_ar || 'قنوات التواصل المعتمدة التي يديرها المشرف من لوحة التحكم.')}</p><div class="head-line"></div></div>${pageData.body_ar ? `<div class="public-managed-copy"><h2>معلومات التواصل</h2><p>${ctx.esc(pageData.body_ar)}</p></div>` : ''}<div class="contact-page-layout"><div class="contact-page-channels">${contactCards(ctx)}</div><div class="contact-page-form">${contactForm()}</div></div></section>`; else content = `<section class="inner-page"><div class="inner-head"><h1>${ctx.esc(pageData.title_ar || 'السياسة والخصوصية')}</h1><p>${ctx.esc(pageData.intro_ar || 'تُستخدم بيانات الحساب والحجز لتقديم خدمات المنصة وإدارة طلبات الحجز.')}</p><div class="head-line"></div></div><div class="public-copy"><h2>بيانات الحساب والحجز</h2><p>${ctx.esc(pageData.body_ar || 'يتطلب إتمام طلب الحجز تسجيل الدخول وإدخال بيانات المسافرين المطلوبة للتذكرة. لا تعرض هذه الصفحة وعودًا أو قنوات اتصال غير منشورة في النظام.')}</p></div></section>`;     ctx.root.innerHTML = `<div class="rihla-public">${header(ctx, page)}<main>${content}</main>${footer(ctx)}</div>`; applyPageVisibility(ctx); bindChrome(ctx); if (page === 'contact') bindContactForm(ctx); }
  function attendanceDepartureDuration(attendance, departure) { const end = localDate(departure); if (Number.isNaN(end.getTime())) return '—'; const match = String(attendance || '').match(/^(\d{1,2}):(\d{2})/); let minutes = 30; if (match) { const start = new Date(end); start.setHours(Number(match[1]), Number(match[2]), 0, 0); minutes = Math.round((end.getTime() - start.getTime()) / 60000); if (minutes < 0) minutes += 1440; } const hours = Math.floor(minutes / 60); const rest = minutes % 60; return hours && rest ? `${hours} س و ${rest} د` : hours ? `${hours} س` : `${rest} د`; }
  function enforceFutureDate(ctx) { const now = new Date(); const today = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}-${String(now.getDate()).padStart(2, '0')}`; const input = ctx.$('#public-date'); if (!input) return; input.min = today; if (input.value && input.value < today) input.value = today; }
  function fixTripCardTimes(ctx) { const trips = displayedTrips(ctx); ctx.$$('.approved-trip-card').forEach((card, index) => { const trip = trips[index]; const route = card.querySelector('.approved-route'); if (!trip || !route || card.dataset.timeLayout === 'attendance-departure-v1') return; const attendance = attendanceLabel(trip.attendance_time, trip.departure_at); route.innerHTML = `<div class="approved-point departure"><div class="approved-city">${ctx.esc(trip.origin_name)}</div><div class="approved-time-group"><span class="approved-time-label">وقت الحضور</span><span class="approved-time-value">${ctx.esc(attendance)}</span></div></div><div class="approved-route-connector approved-duration-connector"><div class="approved-route-line"><span class="approved-route-bus" aria-hidden="true"><i class="bi bi-bus-front-fill"></i></span></div><span class="approved-duration-label">مدة الانتظار</span><strong class="approved-duration-value">${ctx.esc(attendanceDepartureDuration(trip.attendance_time, trip.departure_at))}</strong></div><div class="approved-point arrival"><div class="approved-city">${ctx.esc(trip.destination_name)}</div><div class="approved-time-group"><span class="approved-time-label">وقت المغادرة</span><span class="approved-time-value departure">${ctx.esc(clock(trip.departure_at))}</span></div></div>`; card.dataset.timeLayout = 'attendance-departure-v1'; }); }
  function updateStableCarousel(ctx, id, index) { const track = ctx.$(`#public-carousel-${id} .carousel-track`); if (track) track.style.transform = `translateX(-${index * 100}%)`; ctx.$$(`[data-carousel-index][data-trip-id="${id}"]`).forEach((dot) => { const active = Number(dot.dataset.carouselIndex) === index; dot.classList.toggle('active', active); dot.setAttribute('aria-current', String(active)); }); }
  function startStableCarousels(ctx) { carouselTimers.forEach((timer) => clearInterval(timer)); carouselTimers.clear(); displayedTrips(ctx).forEach((trip) => { const id = Number(trip.id); const images = tripImages(ctx, trip); if (images.length < 2) return; carouselTimers.set(id, setInterval(() => { const next = ((carouselState.get(id) || 0) + 1) % images.length; carouselState.set(id, next); updateStableCarousel(ctx, id, next); }, 5000)); }); }
  function observeTripCardTimes(ctx) { fixTripCardTimes(ctx); if (ctx.root.__timeObserver) ctx.root.__timeObserver.disconnect(); const observer = new MutationObserver(() => fixTripCardTimes(ctx)); observer.observe(ctx.root, { childList: true, subtree: true }); ctx.root.__timeObserver = observer; }
  const originalBindResults = bindResults;
  bindResults = function(ctx) { originalBindResults(ctx); const trips = displayedTrips(ctx); ctx.$$('.approved-trip-card').forEach((card, index) => { const trip = trips[index]; if (!trip) return; const features = []; if (Number(trip.is_air_conditioned)) features.push('<span class="trip-feature-badge air"><i class="bi bi-snow"></i> مكيف</span>'); if (Number(trip.has_usb_charging)) features.push('<span class="trip-feature-badge usb"><i class="bi bi-usb-plug"></i> USB</span>'); if (Number(trip.has_wifi)) features.push('<span class="trip-feature-badge wifi"><i class="bi bi-wifi"></i> واي فاي</span>'); if (Number(trip.has_toilet)) features.push('<span class="trip-feature-badge toilet"><i class="bi bi-universal-access"></i> دورة مياه</span>'); if (Number(trip.has_entertainment)) features.push('<span class="trip-feature-badge entertainment"><i class="bi bi-tv"></i> ترفيه</span>'); if (Number(trip.has_power_outlet)) features.push('<span class="trip-feature-badge power"><i class="bi bi-lightning-charge"></i> كهرباء</span>'); if (Number(trip.has_seat_belts)) features.push('<span class="trip-feature-badge safety"><i class="bi bi-shield-check"></i> أمان</span>'); if (features.length) card.querySelector('.approved-company-meta')?.insertAdjacentHTML('beforeend', features.join('')); }); };
  const originalRenderHome = renderHome; const originalRenderResults = renderResults;
  function refreshPublicHeader(ctx) { const current = ctx.root?.querySelector('.site-header'); if (!current) return; ctx.root?.querySelectorAll('.public-mobile-drawer, .public-mobile-drawer-backdrop').forEach((el) => el.remove()); current.outerHTML = header(ctx); bindChrome(ctx); }
  async function renderHomeWithCorrectTimes(ctx) { await originalRenderHome(ctx); refreshPublicHeader(ctx); enforceFutureDate(ctx); observeTripCardTimes(ctx); startStableCarousels(ctx); }
  function renderResultsWithCorrectTimes(ctx) { originalRenderResults(ctx); enforceFutureDate(ctx); observeTripCardTimes(ctx); startStableCarousels(ctx); }
  // تُستخدم هذه المكوّنات داخل لوحة الوكيل لإعادة استخدام نفس نموذج البحث وبطاقات الرحلات
  // المعروضة على الموقع العام مع الحفاظ على التصميم والبيانات متطابقتين تمامًا.
  window.RihlaPublicTemplate = { isActive: true, header, bindChrome, bindCityPickers, swapCityValues, renderHome: renderHomeWithCorrectTimes, renderResults: renderResultsWithCorrectTimes, renderLoading, renderError, renderPage, searchForm, renderTripCard, bindResults, fixTripCardTimes, emptyState };
})();
