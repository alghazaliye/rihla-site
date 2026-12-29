(() => {
  'use strict';
  const root = document.querySelector('#app');
  const role = root?.dataset.role || 'customer';
  // Keep a visible diagnostic on local builds so a failed bootstrap never
  // leaves the admin shell as an unexplained blank/dark page.
  const showRuntimeError = (reason, source = 'JavaScript') => {
    const message = reason instanceof Error ? reason.message : String(reason || 'خطأ غير معروف');
    console.error(`[Rihla ${source}]`, reason);
    if (!root || root.children.length > 0) return;
    const safeMessage = message.replace(/[&<>'"]/g, (char) => ({ '&':'&amp;', '<':'&lt;', '>':'&gt;', "'":'&#39;', '"':'&quot;' }[char]));
    root.innerHTML = `<section class="card login-gate rihla-runtime-error" role="alert"><div class="brand"><span class="brand-mark">⚠️</span><span>هيّا نسافر</span></div><h1 style="margin:24px 0 9px">تعذر تحميل لوحة الإدارة</h1><p class="muted">حدث خطأ أثناء تشغيل الواجهة. أعد المحاولة أو افتح أدوات المطور لعرض التفاصيل.</p><pre dir="ltr" style="white-space:pre-wrap;text-align:left;max-width:760px;margin:16px auto;padding:12px;border-radius:12px;background:rgba(127,127,127,.12);font:12px/1.6 ui-monospace,monospace">${safeMessage}</pre><button class="btn btn-primary" data-action="retry-runtime">إعادة المحاولة</button></section>`;
    root.querySelector('[data-action="retry-runtime"]')?.addEventListener('click', () => location.reload());
  };
  window.addEventListener('error', (event) => showRuntimeError(event.error || event.message, 'JavaScript error'));
  window.addEventListener('unhandledrejection', (event) => showRuntimeError(event.reason, 'Unhandled promise rejection'));
  // Keep the public header/footer styles active during the seat and passenger steps too.
  // يقتصر هذا الصنف على واجهة العميل حتى لا تتأثر لوحات الإدارة/الوكيل بأنماط الموقع العام.
  if (role === 'customer') root?.classList.add('rihla-public');
  const adminIconMap = { home:'speedometer2', bookings:'calendar-check', book_trip:'plus-circle', cancellations:'x-circle', seat_changes:'grid-3x3-gap', route_changes:'signpost-split', reschedule:'calendar-week', requests:'inbox', account_statement:'journal-text', profile:'person-circle', operations:'grid-1x2', system_setup:'sliders2-vertical', accounts:'people', company_finance:'journal-check', countries:'globe2', cities:'geo-alt', currencies:'cash-stack', exchange_rates:'arrow-left-right', companies:'building', routes:'signpost-2', route_stops:'diagram-3', stations:'pin-map', buses:'bus-front', trips:'calendar2-week', agents:'person-badge', agent_finance:'wallet2', agent_credit:'credit-card', agent_transactions:'receipt', agent_requests:'arrow-left-right', wallet:'wallet2', transactions:'journal-text', customers:'people', manage:'person-gear', permissions:'shield-lock', settings:'gear', cms:'file-earmark-richtext', otp_settings:'shield-check', contact_messages:'envelope', reports:'bar-chart-line', tickets:'ticket-perforated', notifications:'bell', logout:'box-arrow-right' };
  function normalizeAdminIcons(scope = document) { if (role === 'customer') return; scope.querySelectorAll('[data-dash] .template-nav-icon,[data-system-setup] .template-nav-icon,[data-accounts] .template-nav-icon').forEach((node) => { const owner = node.closest('[data-dash],[data-system-setup],[data-accounts]'); const id = owner?.dataset.dash || (owner?.hasAttribute('data-system-setup') ? 'system_setup' : (owner?.hasAttribute('data-accounts') ? 'accounts' : '')); const icon = adminIconMap[id]; if (icon && node.dataset.iconReady !== '1') { node.innerHTML = `<i class="bi bi-${icon}" aria-hidden="true"></i>`; node.dataset.iconReady = '1'; } }); scope.querySelectorAll('.template-sidebar .template-logo').forEach((node) => { if (node.dataset.iconReady !== '1') { node.innerHTML = '<i class="bi bi-bus-front-fill" aria-hidden="true"></i>'; node.dataset.iconReady = '1'; } }); scope.querySelectorAll('#menu-toggle,#template-sidebar-toggle,#template-theme-toggle,#open-notifications').forEach((node) => { if (node.dataset.iconReady === '1') return; const icons = { 'menu-toggle':'list', 'template-sidebar-toggle':'layout-sidebar-inset', 'template-theme-toggle':'moon-stars', 'open-notifications':'bell' }; const icon = icons[node.id]; if (icon) { node.innerHTML = `<i class="bi bi-${icon}" aria-hidden="true"></i>`; node.dataset.iconReady = '1'; } }); }
  if (role !== 'customer' && root) { const iconObserver = new MutationObserver(() => normalizeAdminIcons(document)); iconObserver.observe(root, { childList: true, subtree: true }); }
  function normalizeAdminActionIcons(scope = document) { if (role !== 'admin') return; const actions = { '[data-entity-edit]':'pencil-square', '[data-entity-delete]':'trash3', '[data-entity-status]':'power', '[data-entity-view]':'eye', '[data-company-gallery-view]':'images' }; Object.entries(actions).forEach(([selector, icon]) => scope.querySelectorAll(selector).forEach((node) => { if (node.dataset.iconReady === '1') return; node.insertAdjacentHTML('afterbegin', `<i class="bi bi-${icon}" aria-hidden="true"></i>`); node.dataset.iconReady = '1'; })); }
  if (role === 'admin' && root) { const actionIconObserver = new MutationObserver(() => normalizeAdminActionIcons(root)); actionIconObserver.observe(root, { childList: true, subtree: true }); }
  const apiBase = document.body.dataset.apiBase || 'api/v1';
  const appBasePath = new URL(apiBase, location.href).pathname.replace(/\/api\/v1\/?$/, '') || '';
  const fixedAdminPage = root?.dataset.adminPage || '';
  const fixedPublicPage = root?.dataset.publicPage || '';
  const fixedContentType = root?.dataset.contentType || '';
  const fixedContentSlug = root?.dataset.contentSlug || '';
  const fixedBookingPage = root?.dataset.bookingPage || '';
  const fixedTripId = Number(root?.dataset.tripId || 0);
  const fixedSegmentId = Number(root?.dataset.segmentId || 0);
  const fixedBookingId = Number(root?.dataset.bookingId || 0);
  const customerLocation = () => {
    const pathname = location.pathname.startsWith(appBasePath) ? location.pathname.slice(appBasePath.length) : location.pathname;
    const path = pathname.replace(/\/+$/, '') || '/';
    let match = path.match(/^\/choose-seats\/([1-9]\d*)\/([1-9]\d*)$/);
    if (match) return { page: 'seats', tripId: Number(match[1]), segmentId: Number(match[2]) };
    match = path.match(/^\/passenger-details\/([1-9]\d*)\/([1-9]\d*)$/);
    if (match) return { page: 'passengers', tripId: Number(match[1]), segmentId: Number(match[2]) };
    match = path.match(/^\/ticket\/([1-9]\d*)$/);
    if (match) return { page: 'ticket', bookingId: Number(match[1]) };
    if (path === '/payment') return { page: 'payment' };
    if (path === '/search') return { page: 'search' };
    if (path === '/bookings') return { page: 'bookings' };
    return { page: 'home' };
  };
  function customerRoutePath(page, params = {}) {
    const base = appBasePath.replace(/\/$/, '');
    const rootPath = `${base}/`;
    if (page === 'seats') return `${base}/choose-seats/${Number(params.tripId)}/${Number(params.segmentId)}/`;
    if (page === 'passengers') return `${base}/passenger-details/${Number(params.tripId)}/${Number(params.segmentId)}/`;
    if (page === 'payment') return `${base}/payment/`;
    if (page === 'ticket') return `${base}/ticket/${Number(params.bookingId)}/`;
    if (page === 'bookings') return `${base}/bookings/`;
    if (page === 'search') {
      const query = new URLSearchParams();
      ['origin_city_id', 'destination_city_id', 'date', 'bus_type'].forEach((key) => {
        if (params[key] != null && String(params[key]) !== '') query.set(key, String(params[key]));
      });
      return `${base}/search/${query.size ? `?${query}` : ''}`;
    }
    return rootPath;
  }
  let routerReplacing = false;
  function updateCustomerRoute(page, params = {}, replace = false) {
    if (role !== 'customer') return;
    const next = customerRoutePath(page, params);
    if (`${location.pathname}${location.search}` === next) return;
    history[(replace || routerReplacing) ? 'replaceState' : 'pushState']({ rihlaPage: page }, '', next);
  }
  const state = { csrf: document.querySelector('meta[name="csrf-token"]')?.content || '', user: null, countries: [], cities: [], companies: [], routes: [], contactChannels: [], settings: null, pageSettings: {}, tripDisplay: null, search: null, trip: null, seats: [], selectedSeats: [], pendingPassengerValues: null, passengerFields: null, visaTypes: null, customerNotifications: { items: [], unread_count: 0 }, customerProfile: null, customerProfileLoaded: false, customerNotificationTimer: null, adminNotificationTimer: null, dashboardPage: role==='customer'?'home':(fixedAdminPage || sessionStorage.getItem('bus-dashboard-page')||'home') };
  const bookingCheckpointKey = 'rihla_customer_booking_checkpoint_v1';
  const isCustomerUser = (user = state.user) => Boolean(user && (role === 'customer' || Number(user.customer_id || 0) > 0 || (Array.isArray(user.roles) && user.roles.includes('customer'))));
  function saveBookingCheckpoint(screen = 'seats', bookingId = null) { if (role !== 'customer' || !state.trip) return; const payload = { screen, tripId: Number(state.trip.id), segmentId: Number(state.trip.segmentId), selectedSeats: [...state.selectedSeats], pendingPassengerValues: state.pendingPassengerValues || null, bookingId: bookingId ? Number(bookingId) : null, savedAt: Date.now() }; try { sessionStorage.setItem(bookingCheckpointKey, JSON.stringify(payload)); } catch {} }
  function clearBookingCheckpoint() { try { sessionStorage.removeItem(bookingCheckpointKey); } catch {} }
  async function restoreBookingCheckpoint(expected = {}) { if (role !== 'customer') return false; let saved; try { saved = JSON.parse(sessionStorage.getItem(bookingCheckpointKey) || 'null'); } catch { saved = null; } if (!saved || Date.now() - Number(saved.savedAt || 0) > 12 * 60 * 60 * 1000) { if (saved) clearBookingCheckpoint(); return false; } if ((expected.tripId && Number(saved.tripId) !== Number(expected.tripId)) || (expected.segmentId && Number(saved.segmentId) !== Number(expected.segmentId))) return false; if (saved.screen === 'ticket') return false; try { const [{ item: trip }, seats] = await Promise.all([api(`trips/${saved.tripId}`), api(`trips/${saved.tripId}/seats?segment_id=${saved.segmentId}`)]); const segment = (trip.segments || []).find((item) => Number(item.id) === Number(saved.segmentId)); if (!segment) throw new Error('مقطع الرحلة المطلوب غير متاح.'); state.trip = { ...trip, segmentId: Number(saved.segmentId), segment }; state.seats = seats.items || []; state.selectedSeats = Array.isArray(saved.selectedSeats) ? saved.selectedSeats.filter((seat) => state.seats.some((item) => String(item.seat_code) === String(seat) && Number(item.is_booked) !== 1 && !(item.seat_is_available !== undefined && Number(item.seat_is_available) === 0))) : []; state.pendingPassengerValues = saved.pendingPassengerValues || null; const screen = expected.page || saved.screen; if (screen === 'payment' && state.selectedSeats.length && state.pendingPassengerValues) { saveBookingCheckpoint('payment'); await openPaymentSelection(passengersFromValues(state.pendingPassengerValues), state.pendingPassengerValues); } else if (screen === 'passengers' && state.selectedSeats.length) renderPassengerForm(); else renderSeatSelection(); return true; } catch { clearBookingCheckpoint(); return false; } }
  // صفحات لوحة الوكيل المستقلة: لكل وظيفة معرّف داخلي ومسار URL نظيف خاص بها.
  const agentDashboardPages = new Set(['home','bookings','book_trip','requests','account_statement','wallet','payments','profile','settings']);
  // خريطة المعرّف الداخلي إلى مقطع المسار النظيف (المسار الفعلي موثّق في .htaccess).
  const agentRouteSlugs = { home:'', bookings:'bookings', book_trip:'book-trip', requests:'requests', account_statement:'account-statement', wallet:'wallet', payments:'payments', profile:'profile', settings:'settings' };
  const agentPageUrl = (page) => { const key = agentDashboardPages.has(page) ? page : 'home'; const slug = agentRouteSlugs[key] || ''; const base = appBasePath.replace(/\/$/, ''); return slug ? `${base}/agent/${slug}` : `${base}/agent.php`; };
  const navigateDashboard = (page) => {
    if (role === 'agent') { window.location.assign(agentPageUrl(page)); return; }
    // لوحة الإدارة: كل قسم ملف PHP مستقل، لذا نفتح ملف القسم الحقيقي ليتزامن رابط المتصفح
    // مع الصفحة المعروضة بدل تغيير المحتوى فقط.
    const adminTargets = window.BusAdminPageMap || {};
    if (role === 'admin' && adminTargets[page] && page !== fixedAdminPage) { window.location.assign(adminTargets[page]); return; }
    loadDashboardPage(page);
  };
  const superAdminOnlyPages = new Set(['currencies','exchange_rates']);
  const $ = (selector, parent = document) => parent.querySelector(selector);
  const $$ = (selector, parent = document) => [...parent.querySelectorAll(selector)];
  const esc = (value) => String(value ?? '').replace(/[&<>'"]/g, (char) => ({ '&':'&amp;', '<':'&lt;', '>':'&gt;', "'":'&#39;', '"':'&quot;' }[char]));
  const uiLocale = () => (document.documentElement.lang || document.body?.dataset?.languageCode || 'ar').toLowerCase().startsWith('en') ? 'en-US' : 'ar-YE';
  const uiLang = () => String(document.body?.dataset?.languageCode || document.documentElement.lang || 'ar').toLowerCase().slice(0, 2);
  // الأدوار محفوظة بالعربية في قاعدة البيانات؛ هذا الجدول يعرضها بلغة المستخدم غير العربية مع الرجوع للعربية.
  const roleNameI18n = { en: { customer:'Customer', agent:'Agent', super_admin:'System Administrator', company_admin:'Company Administrator', booking_officer:'Booking Officer', accountant:'Accountant', support:'Support Agent', user:'User', driver:'Driver' } };
  const roleLabel = (item) => { const code = String(item?.code || ''); const arabic = String(item?.name_ar || code || ''); const lang = uiLang(); if (lang !== 'ar' && roleNameI18n[lang]?.[code]) return roleNameI18n[lang][code]; return arabic; };
  const money = (amount, symbol = '') => `${new Intl.NumberFormat(uiLocale(), { maximumFractionDigits: 2 }).format(Number(amount || 0))} ${esc(symbol)}`;
  const seatLabel = (value) => { const raw = String(value ?? '').trim(); const match = raw.match(/(\d+)$/); return match ? new Intl.NumberFormat(uiLocale(), { useGrouping: false }).format(Number(match[1])) : raw.replace(/^V/i, ''); };
  const genderLabel = (value) => ({ male: 'ذكر', female: 'أنثى' }[String(value || '')] || '—');
  const paymentLabel = (value, channel = '') => { const normalized = String(value || ''); if (normalized === 'paid') return ({ agent: 'مدفوع للوكيل', company: 'مستلم في الشركة', bank_transfer: 'تحويل بنكي مؤكد' }[String(channel || '')] || 'مدفوع'); return ({ unpaid: 'غير مسدد', pending: 'قيد المراجعة', refunded: 'مسترد' }[normalized] || normalized || '—'); };
  const dateTime = (value) => value ? new Intl.DateTimeFormat(uiLocale(), { dateStyle:'medium', timeStyle:'short' }).format(new Date(value.replace(' ', 'T'))) : '—';
  const routeUrl = (route) => {
    const [path, query = ''] = route.split('?');
    return `${apiBase}/index.php?route=${encodeURIComponent(path)}${query ? `&${query}` : ''}`;
  };
  const csrfHeaders = () => state.csrf ? { 'X-CSRF-Token': state.csrf } : {};
  const showToast = (message, type = 'info', title = '') => {
    const labels = { success: 'تمت العملية', error: 'تعذر إتمام العملية', warning: 'تنبيه', info: 'معلومة' };
    const icons = { success: 'check-circle-fill', error: 'x-octagon-fill', warning: 'exclamation-triangle-fill', info: 'info-circle-fill' };
    let container = $('.toast-wrap');
    if (!container) { container = document.createElement('div'); container.className = 'toast-wrap'; document.body.append(container); }
    const toast = document.createElement('div'); toast.className = `toast toast-${type}`; toast.setAttribute('role', type === 'error' ? 'alert' : 'status');
    toast.innerHTML = `<span class="toast-icon"><i class="bi bi-${icons[type] || icons.info}" aria-hidden="true"></i></span><span class="toast-body"><strong>${esc(title || labels[type] || labels.info)}</strong><span>${esc(message)}</span></span><button class="toast-close" type="button" aria-label="إغلاق"><i class="bi bi-x" aria-hidden="true"></i></button>`;
    $('.toast-close', toast)?.addEventListener('click', () => toast.remove()); container.append(toast);
    setTimeout(() => toast.remove(), 5200);
  };
  function showLoginWelcome() {
    const overlay = document.createElement('div');
    overlay.className = 'login-welcome-overlay';
    overlay.setAttribute('role', 'status');
    overlay.setAttribute('aria-live', 'polite');
    overlay.innerHTML = '<div class="login-welcome-card"><span class="login-welcome-icon" aria-hidden="true"><i class="bi bi-check-lg"></i></span><strong>مرحبًا بعودتك</strong><span>تم تسجيل الدخول بنجاح</span></div>';
    document.body.append(overlay);
    window.setTimeout(() => {
      overlay.classList.add('is-leaving');
      window.setTimeout(() => overlay.remove(), 220);
    }, 1250);
  }
  function showExistingAccountDialog(identifier) {
    const layer = modal('<div class="duplicate-account-card"><span class="duplicate-account-icon"><i class="bi bi-person-check-fill" aria-hidden="true"></i></span><span class="eyebrow">مرحبًا بعودتك</span><h3>لديك حساب سابق</h3><p class="muted">البريد الإلكتروني أو رقم الهاتف الذي أدخلته مرتبط بحساب. سجّل الدخول للمتابعة، أو استعد كلمة المرور إذا نسيتها.</p><div class="modal-actions duplicate-account-actions"><button class="btn btn-primary" type="button" data-existing-login><i class="bi bi-box-arrow-in-left"></i> الانتقال إلى تسجيل الدخول</button><button class="btn btn-outline" type="button" data-existing-recovery><i class="bi bi-key"></i> نسيت كلمة المرور؟</button></div></div>', 'duplicate-account-dialog');
    $('[data-existing-login]', layer)?.addEventListener('click', () => { closeModal(); openAuth('login', 'لديك حساب سابق. سجّل الدخول للمتابعة.'); });
    $('[data-existing-recovery]', layer)?.addEventListener('click', () => {
      closeModal();
      window.location.href = `${appBasePath}/reset_password.php`;
    });
  }
  const api = async (route, options = {}) => {
    const headers = { Accept: 'application/json', ...csrfHeaders(), ...(options.headers || {}) };
    if (options.body && !headers['Content-Type']) headers['Content-Type'] = 'application/json';
    const response = await fetch(routeUrl(route), { credentials: 'same-origin', cache: options.cache || 'no-store', ...options, headers });
    let payload;
    try { payload = await response.json(); } catch { throw new Error('تعذر قراءة استجابة الخادم.'); }
    if (payload?.data?.csrf_token) state.csrf = payload.data.csrf_token;
    if (!response.ok || !payload.success) {
      if (response.status === 401 && role !== 'customer') renderLoginGate();
      const hint = typeof payload.details?.hint === 'string' ? payload.details.hint : '';
      const error = new Error([payload.message || 'تعذر إتمام العملية.', hint].filter(Boolean).join(' '));
      error.code = payload.error_code || '';
      error.details = payload.details || {};
      throw error;
    }
    return payload.data || {};
  };
  let mediaRevision = Date.now();
  const mediaPath = (path) => /^uploads\/[a-z0-9_\/-]+\.(jpg|jpeg|png|webp|svg)$/i.test(String(path || '')) ? `${appBasePath}/${esc(path)}?v=${mediaRevision}` : '';
  const cmsAssetUrl = (path) => { const value = String(path || ''); if (!value) return ''; if (/^https?:\/\//i.test(value) || value.startsWith('//')) return value; return `${appBasePath}/${esc(value.replace(/^\/+/, ''))}`; };
  const companyGallery = (images, limit = 6) => (Array.isArray(images) ? images : []).filter((image) => mediaPath(image?.image_path)).sort((a, b) => Number(a.image_order) - Number(b.image_order)).slice(0, limit);
  const companyGalleryMarkup = (images, companyName, className = 'company-gallery-strip', limit = 6) => { const items = companyGallery(images, limit); return items.length ? `<div class="${className}" aria-label="معرض صور ${esc(companyName)}">${items.map((image) => `<img src="${mediaPath(image.image_path)}" alt="صورة ${esc(companyName)} رقم ${esc(image.image_order)}" loading="lazy">`).join('')}</div>` : ''; };
  const uploadMedia = async (route, slot, file, fields = {}) => {
    if (!file) throw new Error('اختر صورة أولًا. الصيغ المسموحة: JPG أو PNG أو WEBP.');
    const allowedTypes = ['image/jpeg', 'image/png', 'image/webp'];
    if (!allowedTypes.includes(String(file.type || '').toLowerCase())) throw new Error('صيغة الصورة غير مدعومة. استخدم JPG أو PNG أو WEBP فقط.');
    if (Number(file.size || 0) < 1) throw new Error('ملف الصورة فارغ أو تالف. اختر صورة أخرى.');
    if (Number(file.size || 0) > 5 * 1024 * 1024) throw new Error('حجم الصورة كبير. الحد الأقصى لشعار أو أيقونة الموقع هو 5 ميغابايت.');
    const form = new FormData(); form.append('slot', slot); Object.entries(fields).forEach(([key, value]) => form.append(key, String(value))); form.append('file', file);
    const response = await fetch(routeUrl(route), { method:'POST', credentials:'same-origin', headers:{ Accept:'application/json', ...csrfHeaders() }, body:form });
    const payload = await response.json().catch(() => null);
    if (payload?.data?.csrf_token) state.csrf = payload.data.csrf_token;
    if (!response.ok || !payload?.success) {
      const details = payload?.details || {};
      const hint = typeof details.hint === 'string' ? ` ${details.hint}` : '';
      const code = payload?.error_code ? ` [${payload.error_code}]` : '';
      throw new Error(`${payload?.message || `تعذر رفع الصورة (HTTP ${response.status}).`}${code}${hint}`);
    }
    mediaRevision = Date.now();
    return payload.data.media;
  };
  function openCompanyGalleryModal(company,images){const logo=mediaPath(company.logo_path);const cover=mediaPath(company.cover_image_path);const gallery=companyGallery(images,6);const media=[logo?{src:logo,label:'الشعار',kind:'logo'}:null,cover?{src:cover,label:'الصورة التعريفية',kind:'cover'}:null,...gallery.map((image)=>({src:mediaPath(image.image_path),label:`صورة المعرض ${image.image_order}`,kind:'gallery'}))].filter(Boolean);const cards=media.map((image,index)=>`<figure class="company-gallery-item company-gallery-item--${image.kind}"><img src="${image.src}" alt="${esc(image.label)} ${esc(company.trade_name)}" loading="eager"><figcaption><span>${esc(image.label)}</span><b>${index+1}</b></figcaption></figure>`).join('');modal(`<section class="company-gallery-dialog"><header><div><h3>معرض صور ${esc(company.trade_name)}</h3><p class="muted">الشعار والصورة التعريفية وصور المعرض في مكان واحد.</p></div><span class="company-gallery-count">${media.length} ${media.length===1?'صورة':'صور'}</span></header>${cards?`<div class="company-gallery-modal-grid">${cards}</div>`:empty('لا توجد صور مسجلة لهذه الشركة بعد.')}</section>`,'company-gallery-modal');}
  const closeModal = () => { $$('.modal-backdrop').forEach((layer) => layer.remove()); document.body.classList.remove('modal-open'); document.documentElement.classList.remove('modal-open'); document.body.style.removeProperty('overflow'); };
  const confirmDialog = (message, title = 'تأكيد العملية') => new Promise((resolve) => {
    const layer = modal(`<div class="confirm-dialog-content"><span class="confirm-dialog-icon"><i class="bi bi-question-circle" aria-hidden="true"></i></span><h3>${esc(title)}</h3><p class="muted">${esc(message)}</p><div class="modal-actions confirm-dialog-actions"><button class="btn btn-primary" type="button" data-confirm-yes>تأكيد</button><button class="btn btn-outline" type="button" data-confirm-no>إلغاء</button></div></div>`, 'confirm-dialog');
    let settled = false; const finish = (value) => { if (settled) return; settled = true; closeModal(); resolve(value); };
    $('[data-confirm-yes]', layer)?.addEventListener('click', () => finish(true)); $('[data-confirm-no]', layer)?.addEventListener('click', () => finish(false));
    layer.addEventListener('click', (event) => { if (event.target === layer) finish(false); });
    layer.addEventListener('keydown', (event) => { if (event.key === 'Escape') { event.preventDefault(); finish(false); } });
  });
  document.addEventListener('input',(event)=>{if(role!=='customer')event.target.closest?.('.modal-backdrop form')?.setAttribute('data-unsaved','1');});
  document.addEventListener('change',(event)=>{if(role!=='customer')event.target.closest?.('.modal-backdrop form')?.setAttribute('data-unsaved','1');});
  window.addEventListener('beforeunload',(event)=>{if(role==='customer')return;const form=$('.modal-backdrop form[data-unsaved="1"]');if(!form)return;event.preventDefault();event.returnValue='لديك بيانات غير محفوظة في النموذج المفتوح.';return event.returnValue;});
  const paymentPaneMarkup = (content) => {
    const segment = state.trip?.segment || {};
    const origin = seatCityName(state.trip, segment.origin_order, segment.origin_station);
    const destination = seatCityName(state.trip, segment.destination_order, segment.destination_station);
    return `<main class="booking-layout payment-page"><section class="card booking-main payment-main">${content}</section><aside class="card booking-sidebar payment-summary-card"><div class="summary-card-heading"><div><span>مراجعة أخيرة</span><h2>ملخص الدفع</h2></div><span class="summary-step">3/3</span></div><div class="summary-route-card"><div class="summary-route-line"><strong>${esc(origin)}</strong><i class="bi bi-arrow-left"></i><strong>${esc(destination)}</strong></div><span>${esc(dateTime(state.trip?.departure_at || ''))}</span></div><div class="summary-row"><span>شركة النقل</span><b>${esc(state.trip?.company_name || '—')}</b></div><div class="summary-row"><span>المقاعد</span><b>${esc((state.selectedSeats || []).map(seatLabel).join('، ') || '—')}</b></div><div class="summary-total">${money(Number(segment.amount || 0) * (state.selectedSeats || []).length, segment.currency_symbol)}</div><p class="summary-secure"><i class="bi bi-shield-check"></i> لن تُرسل بيانات البطاقة إلى هيّا نسافر</p></aside></main>`;
  };
  // غلاف أسطح الحجز داخل لوحة الوكيل: يحمل فئة public-dark عند الوضع الليلي
  // لتُطبَّق نفس قواعد المظهر الليلي الخاصة بواجهة العميل على المقاعد/الدفع/التذكرة.
  const agentThemeIsDark = () => window.RihlaAppleTheme?.getResolved?.() === 'dark' || document.documentElement.dataset.theme === 'dark';
  const agentBookingSurface = () => {
    const surface = document.createElement('div');
    surface.className = `agent-booking-surface${agentThemeIsDark() ? ' public-dark' : ''}`;
    surface.setAttribute('data-agent-booking-surface', '1');
    return surface;
  };
  const modal = (content, className = '') => {
    closeModal();
    if (className === 'payment-selection-dialog') {
      // شاشة الدفع تُعرض كصفحة كاملة داخل لوحة الوكيل وواجهة العميل بنفس التصميم والتفاصيل، لا كنافذة منبثقة.
      if (role === 'agent') {
        const host = $('#dash-page');
        if (host) {
          host.innerHTML = '';
          const surface = agentBookingSurface();
          surface.innerHTML = paymentPaneMarkup(content);
          host.appendChild(surface);
          return surface;
        }
      }
      if (role === 'customer') {
        updateCustomerRoute('payment');
        root.innerHTML = `${customerHeader()}${paymentPaneMarkup(content)}`;
        window.RihlaPublicTemplate?.bindChrome?.(publicTemplateContext());
        return root;
      }
    }
    // تُضاف فئة public-dark إلى خلفية النافذة عند تفعيل الوضع الليلي، فتُطبَّق قواعد
    // المظهر الليلي الخاصة بالنوافذ المنبثقة (public-dark .modal-shell) على كل الحقول واللوحات الداخلية.
    const backdrop = document.createElement('div'); backdrop.className = `modal-backdrop${agentThemeIsDark() ? ' public-dark' : ''}`; backdrop.dataset.modalLayer = '1';
    backdrop.innerHTML = `<section class="modal modal-shell ${esc(className)}" role="dialog" aria-modal="true" aria-label="نافذة منبثقة" data-modal-dialog tabindex="-1"><button class="close modal-close" type="button" aria-label="إغلاق"><i class="bi bi-x-lg" aria-hidden="true"></i><span class="sr-only">إغلاق</span></button><div class="modal-content-wrap">${content}</div></section>`;
    const dialog = $('.modal', backdrop); const closeButton = $('.close', backdrop);
    closeButton?.addEventListener('click', closeModal); backdrop.addEventListener('click', (event) => { if (event.target === backdrop) closeModal(); });
    backdrop.addEventListener('keydown', (event) => { if (event.key === 'Escape') { event.preventDefault(); closeModal(); } });
    document.body.append(backdrop); document.body.classList.add('modal-open'); document.documentElement.classList.add('modal-open'); document.body.style.overflow = 'hidden';
    requestAnimationFrame(() => { dialog?.focus(); }); return backdrop;
  };
  const tableToolsMarkup = () => `<div class="table-tools"><button class="btn btn-outline btn-sm" type="button" data-export-csv><i class="bi bi-filetype-csv" aria-hidden="true"></i> تصدير CSV</button><button class="btn btn-outline btn-sm" type="button" data-print-table><i class="bi bi-printer" aria-hidden="true"></i> طباعة</button></div>`;
  const csvEscape = (value) => { const text = String(value ?? ''); return /[",\n]/.test(text) ? `"${text.replace(/"/g, '""')}"` : text; };
  function downloadCsv(filename, head, rows) { const blob = new Blob(['\uFEFF' + [head, ...rows].map((row) => row.map(csvEscape).join(',')).join('\r\n')], { type: 'text/csv;charset=utf-8;' }); const url = URL.createObjectURL(blob); const link = document.createElement('a'); link.href = url; link.download = filename; document.body.append(link); link.click(); link.remove(); URL.revokeObjectURL(url); }
  function printTableElement(table, title) { if (!table) return; const win = window.open('', '_blank', 'width=1024,height=768'); if (!win) return; const style = 'body{font-family:Tajawal,Arial,sans-serif;padding:18px;color:#0f172a}h1{font-size:17px;text-align:center;margin:0 0 14px}table{width:100%;border-collapse:collapse;font-size:12px}th,td{border:1px solid #cbd5e1;padding:6px 8px;text-align:right}th{background:#f1f5f9}'; win.document.write(`<!doctype html><html dir="rtl" lang="ar"><head><meta charset="utf-8"><title>${esc(title || 'طباعة')}</title><style>${style}</style></head><body><h1>${esc(title || '')}</h1>${table.outerHTML}</body></html>`); win.document.close(); win.focus(); win.print(); }
  function bindTableTools(host, filename, title) { host.querySelector('[data-export-csv]')?.addEventListener('click', () => { const table = host.querySelector('.data-table'); if (!table) return; const head = [...table.querySelectorAll('thead th')].map((th) => th.textContent.trim()); const keep = head.map((label, index) => label ? index : -1).filter((index) => index >= 0); const rows = [...table.querySelectorAll('tbody tr')].map((tr) => [...tr.children].map((cell) => cell.textContent.trim())); downloadCsv(filename, keep.map((index) => head[index]), rows.map((row) => keep.map((index) => row[index]))); }); host.querySelector('[data-print-table]')?.addEventListener('click', () => printTableElement(host.querySelector('.data-table'), title)); }
  const empty = (text) => `<div class="empty">${esc(text)}</div>`;
  const status = (value) => `<span class="status ${esc(value)}">${({ pending:'قيد الانتظار', confirmed:'مؤكد', rejected:'مرفوض', cancelled:'ملغاة', expired:'منتهية', active:'نشط', inactive:'موقوف', suspended:'موقوف', financially_blocked:'موقوف ماليًا', blocked:'محظور', maintenance:'صيانة', scheduled:'مجدولة', open:'مفتوحة', boarding:'قيد الصعود', completed:'مكتملة', used:'مستخدم', void:'ملغي' })[value] || esc(value)}</span>`;

  async function handlePaymentReturn(){const returnParams=new URLSearchParams(window.location.search);const key=returnParams.get('payment_return');if(returnParams.get('payment_cancelled')){window.history.replaceState({},document.title,window.location.pathname);if(await restoreBookingCheckpoint({page:'payment'})){showToast('تم إلغاء عملية الدفع. يمكنك اختيار طريقة دفع أخرى.','info');}else{showToast('تم إلغاء عملية الدفع.','info');await renderCustomerHome();}return true;}if(!key)return false;clearBookingCheckpoint();try{const response=await api(`payments/return?key=${encodeURIComponent(key)}`);const attempt=response.attempt||{};root.innerHTML=`${customerHeader()}<main class="results-wrap"><section class="panel payment-return-panel"><div class="panel-head"><div><span class="seat-eyebrow"><i class="bi bi-shield-check"></i> حالة الدفع</span><h1>تمت العودة من صفحة الدفع</h1><p class="muted">هذه الحالة قراءة من الخادم، وسيبقى تأكيد الدفع النهائي عبر webhook الموثوق.</p></div><span class="status ${esc(attempt.state||'processing')}">${esc(({paid:'مدفوع',processing:'قيد المعالجة',initiated:'بدأت العملية',failed:'فشلت العملية',expired:'انتهت المهلة',refunded:'مسترد'})[attempt.state]||attempt.state||'قيد التحقق')}</span></div><div class="payment-return-summary"><strong>${esc(attempt.booking_number||'—')}</strong><span>${esc(attempt.amount||'—')} ${esc(attempt.currency_code||'')}</span><span>آخر تحديث: ${esc(dateTime(attempt.created_at||''))}</span></div><div class="modal-actions"><button type="button" class="btn btn-primary" data-return-booking>عرض حجوزاتي</button><button type="button" class="btn btn-outline" data-return-home>العودة للرئيسية</button></div></section></main>`;window.history.replaceState({},document.title,window.location.pathname);$('[data-return-booking]')?.addEventListener('click',showCustomerBookings);$('[data-return-home]')?.addEventListener('click',renderCustomerHome);return true;}catch(error){window.history.replaceState({},document.title,window.location.pathname);showToast(error.message||'تعذر التحقق من حالة الدفع.','error');return false;}}

  async function bootstrap() {
    const staticContentPage = role === 'customer' && ['about', 'contact', 'privacy', 'developers', 'cms'].includes(fixedPublicPage);
    const staticContentPreload = staticContentPage ? preloadPublic() : null;
    try { const data = await api('auth/me'); state.user = data.user; } catch { state.user = null; }
    if (role !== 'customer' && !state.settings) { try { state.settings = (await api('site-settings')).settings || {}; } catch { state.settings = {}; } }
    if (role === 'customer') { installAccountDrawerEvents(); installPublicTemplateNavigation(); startCustomerNotificationPolling(); }
    if (role !== 'customer') {
      if (role === 'agent' && !agentDashboardPages.has(state.dashboardPage)) {
        state.dashboardPage = 'home';
        sessionStorage.setItem('bus-dashboard-page', state.dashboardPage);
      }
      renderDashboard(fixedAdminPage || state.dashboardPage);
      return;
    }
    installCustomerRouter();
    routerReplacing = true;
    try {
      if (await handlePaymentReturn()) return;
      if (new URLSearchParams(window.location.search).get('auth') === 'register' && !state.user) { await renderCustomerHome(); openAuth('register'); return; }
      if (fixedPublicPage && window.RihlaPublicTemplate?.renderPage) {
        if (staticContentPreload) await staticContentPreload;
        else await preloadPublic();
        await window.RihlaPublicTemplate.renderPage(publicTemplateContext(), fixedPublicPage);
        return;
      }
      if (await openCustomerRoute(fixedBookingPage, { tripId: fixedTripId, segmentId: fixedSegmentId, bookingId: fixedBookingId })) return;
      // لا تستعيد خطوة حجز محفوظة عند فتح الرئيسية صراحةً؛ زر الرئيسية يجب أن ينهي
      // مسار الحجز ويعرض واجهة البحث، بينما تبقى الاستعادة مفعلة داخل خطوات الحجز فقط.
      if (customerLocation().page !== 'home' && await restoreBookingCheckpoint()) return;
      await renderCustomerHome();
    } finally { routerReplacing = false; }
  }

  function searchQueryFromLocation() { const params = new URLSearchParams(location.search); const read = (key) => params.get(key) || ''; return { origin_city_id: read('origin_city_id'), destination_city_id: read('destination_city_id'), date: read('date'), bus_type: read('bus_type') }; }
  function installCustomerRouter() { if (document.body.dataset.customerRouter === '1') return; document.body.dataset.customerRouter = '1'; window.addEventListener('popstate', () => { handleCustomerRouteChange(); }); }
  async function handleCustomerRouteChange() {
    if (role !== 'customer') return;
    const loc = customerLocation();
    routerReplacing = true;
    try { if (!(await openCustomerRoute(loc.page, loc))) await renderCustomerHome(); }
    catch (error) { showToast(error.message || 'تعذّر فتح الصفحة.', 'error'); await renderCustomerHome(); }
    finally { routerReplacing = false; }
  }
  async function openCustomerRoute(page, params = {}) {
    if (!page || page === 'home') return false;
    if (page === 'search') {
      const query = searchQueryFromLocation();
      if (query.origin_city_id && query.destination_city_id && query.date) { await searchTrips(query); return true; }
      return false;
    }
    if (page === 'seats' || page === 'passengers' || page === 'payment') {
      const tripId = Number(params.tripId || 0);
      const segmentId = Number(params.segmentId || 0);
      const expected = { page };
      if (tripId && segmentId) { expected.tripId = tripId; expected.segmentId = segmentId; }
      if (await restoreBookingCheckpoint(expected)) return true;
      if (page !== 'seats' && tripId && segmentId) showToast('تعذّر استعادة بيانات الحجز السابقة، سنعيدك إلى اختيار المقاعد.', 'info');
      if (tripId && segmentId) return loadSeatStep(tripId, segmentId);
      return false;
    }
    if (page === 'ticket') {
      const bookingId = Number(params.bookingId || 0);
      if (!bookingId) { showToast('رقم الحجز غير صالح.', 'error'); return false; }
      return showTicketById(bookingId);
    }
    return false;
  }
  async function loadSeatStep(tripId, segmentId) {
    try {
      const [{ item: trip }, seats] = await Promise.all([api(`trips/${tripId}`), api(`trips/${tripId}/seats?segment_id=${segmentId}`)]);
      const segment = (trip.segments || []).find((item) => Number(item.id) === Number(segmentId));
      if (!segment) throw new Error('مقطع الرحلة المطلوب غير متاح.');
      state.trip = { ...trip, segmentId, segment };
      state.seats = seats.items || [];
      state.selectedSeats = [];
      renderSeatSelection();
      return true;
    } catch (error) { showToast(error.message || 'تعذّر تحميل الرحلة.', 'error'); return false; }
  }
  async function showTicketById(bookingId) {
    try {
      const { booking } = await api(`bookings/${bookingId}`);
      if (!state.settings) { try { state.settings = (await api('site-settings')).settings; } catch {} }
      renderBookingSuccess(booking, false);
      return true;
    } catch (error) { showToast(error.message || 'تعذّر عرض التذكرة.', 'error'); return false; }
  }

  async function preloadPublic() {
    // صفحات CMS لا تحتاج بيانات البحث؛ تُحمّل بياناتها المستقلة بالتوازي لتقليل انتظار الشبكة.
    const staticContentPage = ['about', 'contact', 'privacy', 'developers', 'cms'].includes(fixedPublicPage);
    if (staticContentPage) {
      const cmsSlug = fixedPublicPage === 'cms' ? String(root?.dataset.cmsSlug || '') : fixedPublicPage;
      const safely = async (load, fallback) => { try { await load(); } catch { fallback(); } };
      const tasks = [];
      if (!state.settings) tasks.push(safely(async () => { const data = await api('site-settings'); state.settings = data.settings || null; state.pageSettings = data.pages || {}; }, () => { state.settings = null; state.pageSettings = {}; }));
      if (!state.cmsMenus) tasks.push(safely(async () => { state.cmsMenus = (await api('cms/menus')).menus || {}; }, () => { state.cmsMenus = {}; }));
      if (!state.cmsNavPages) tasks.push(safely(async () => { state.cmsNavPages = (await api('cms/pages')).items || []; }, () => { state.cmsNavPages = []; }));
      if (cmsSlug && (!state.publicCmsPage || state.publicCmsPage.slug !== cmsSlug)) tasks.push(safely(async () => { state.publicCmsPage = { slug: cmsSlug, page: (await api(`cms/pages/${encodeURIComponent(cmsSlug)}`)).page || null }; }, () => { state.publicCmsPage = { slug: cmsSlug, page: null }; }));
      if (cmsSlug === 'contact' && !state.publicContactChannelsLoaded) tasks.push(safely(async () => { state.contactChannels = (await api('contact-channels')).items || []; state.publicContactChannelsLoaded = true; }, () => { state.contactChannels = []; state.publicContactChannelsLoaded = true; }));
      await Promise.all(tasks);
      return;
    }
    // تبقى بيانات البحث والرحلات بالتتابع لتوافق الاستضافات التي لا تتحمل طلبات PHP متزامنة.
    loadPhoneCountries();
    if (!state.settings) { try { const siteData = await api('site-settings'); state.settings = siteData.settings || null; state.pageSettings = siteData.pages || {}; } catch { state.settings = null; state.pageSettings = {}; } }
    if (!state.tripDisplay) { try { state.tripDisplay = (await api('trip-display-public')).settings || { show_price_change_badge: 0 }; } catch { state.tripDisplay = { show_price_change_badge: 0 }; } }
    if (!state.countries.length) state.countries = (await api('countries')).items;
    if (!state.cities.length) {
      const cityGroups = [];
      for (const country of state.countries) { try { cityGroups.push(...((await api(`cities?country_id=${country.id}`)).items || [])); } catch {} }
      state.cities = cityGroups;
    }
    if (!state.cmsMenus) { try { state.cmsMenus = (await api('cms/menus')).menus || {}; } catch { state.cmsMenus = {}; } }
    if (!state.cmsNavPages) { try { state.cmsNavPages = (await api('cms/pages')).items || []; } catch { state.cmsNavPages = []; } }
  }

  function publicTemplateContext() {
    return { root, state, $, $$, api, esc, money, mediaPath, cmsAssetUrl, appBasePath, companyGallery, preloadPublic, searchTrips, chooseTrip, viewTrip, renderCustomerHome, openAuth, openProfileEditor, logout, showCustomerBookings, showCustomerSessions, showCustomerProfile, showCustomerActivity, showCustomerNotifications, refreshCustomerNotifications, isCustomerUser, showToast };
  }
  function installPublicTemplateNavigation() {
    if (document.body.dataset.publicTemplateNavigation === '1') return;
    document.body.dataset.publicTemplateNavigation = '1';
    document.addEventListener('click', (event) => {
      if (event.defaultPrevented) return;
      // الروابط الحقيقية تُتنقَّل عبر المتصفح مباشرة، لا عبر إعادة الرسم.
      if (event.target.closest('a[href]')) return;
      const target = event.target.closest('[data-public-page]');
      if (!target || target.tagName === 'A') return;
      // حاوية الصفحة (main/#app) تحمل data-public-page كسياق عرض، وليست عنصر تنقّل.
      if (target.hasAttribute('data-role') || target.id === 'app') return;
      const page = target.dataset.publicPage;
      if (!page) return;
      event.preventDefault();
      if (page === 'home') return renderCustomerHome();
      window.RihlaPublicTemplate?.renderPage?.(publicTemplateContext(), page);
    });
  }
  function customerHeader() {
    if (window.RihlaPublicTemplate?.header) return window.RihlaPublicTemplate.header(publicTemplateContext());
    const accountLabel = state.user ? 'حسابي' : 'القائمة';
    return `<header class="app-header"><a class="brand" data-action="home"><span class="brand-mark">🚌</span><span>منصة الحجوزات</span></a><nav class="nav-links"><a data-action="home">الرئيسية</a><a data-action="scroll-companies">الشركات</a><a data-action="scroll-routes">المسارات</a></nav><div class="header-actions"><button class="account-menu-trigger" data-action="open-account-drawer" aria-label="فتح قائمة الحساب" aria-expanded="false"><span class="account-menu-icon" aria-hidden="true">☰</span><span>${accountLabel}</span></button></div></header>`;
  }
  function closeAccountDrawer() {
    const drawer = document.querySelector('.account-drawer-layer');
    if (!drawer) return;
    drawer.classList.remove('is-open');
    setTimeout(() => drawer.remove(), 180);
  }
  function enableDrawerSwipe(layer) {
    if (!window.matchMedia('(max-width: 560px)').matches) return;
    const panel = $('.account-drawer', layer);
    const backdrop = $('.account-drawer-backdrop', layer);
    let startX = 0;
    let startY = 0;
    let offsetX = 0;
    let tracking = false;
    const reset = () => {
      tracking = false;
      offsetX = 0;
      panel.classList.remove('is-dragging');
      backdrop.classList.remove('is-dragging');
      panel.style.transform = '';
      backdrop.style.opacity = '';
    };
    panel.addEventListener('touchstart', (event) => {
      if (event.touches.length !== 1) return;
      const touch = event.touches[0];
      startX = touch.clientX;
      startY = touch.clientY;
      offsetX = 0;
      tracking = true;
      panel.classList.add('is-dragging');
      backdrop.classList.add('is-dragging');
    }, { passive: true });
    panel.addEventListener('touchmove', (event) => {
      if (!tracking || event.touches.length !== 1) return;
      const touch = event.touches[0];
      const moveX = touch.clientX - startX;
      const moveY = touch.clientY - startY;
      if (Math.abs(moveY) > Math.abs(moveX)) { reset(); return; }
      if (moveX <= 0) return;
      event.preventDefault();
      offsetX = Math.min(moveX, panel.offsetWidth);
      const progress = offsetX / panel.offsetWidth;
      panel.style.transform = `translateX(${offsetX}px)`;
      backdrop.style.opacity = String(Math.max(.05, .28 * (1 - progress)));
    }, { passive: false });
    panel.addEventListener('touchend', () => {
      const shouldClose = offsetX >= Math.min(96, panel.offsetWidth * .35);
      reset();
      if (shouldClose) closeAccountDrawer();
    }, { passive: true });
    panel.addEventListener('touchcancel', reset, { passive: true });
  }
  function openAccountDrawer() {
    closeAccountDrawer();
    const userName = esc(state.user?.full_name || state.user?.name || 'مسافرنا العزيز');
    const profileImage = state.user?.profile_image_path ? mediaPath(state.user.profile_image_path) : '';
    const avatarMarkup = profileImage ? `<img src="${profileImage}" alt="صورة ${userName}" class="drawer-avatar-image">` : esc((state.user?.full_name || state.user?.name || 'م').trim().slice(0,1));
    const content = state.user
      ? `<div class="drawer-user"><div class="drawer-avatar">${avatarMarkup}</div><div><span>مرحبًا بك</span><b>${userName}</b></div></div><div class="drawer-actions">${isCustomerUser() ? '<div class="drawer-section-label">إدارة حسابك</div><button data-drawer-action="profile-edit" class="drawer-primary"><span><i class="bi bi-person-gear"></i></span> تعديل بيانات الحساب</button><button data-drawer-action="bookings"><span><i class="bi bi-ticket-perforated"></i></span> حجوزاتي</button><button data-drawer-action="sessions"><span><i class="bi bi-shield-check"></i></span> إدارة الجلسات والأجهزة</button><button data-drawer-action="profile"><span><i class="bi bi-person-vcard"></i></span> بيانات المسافر</button><button data-drawer-action="activity"><span><i class="bi bi-activity"></i></span> سجل النشاط الأمني</button><button data-drawer-action="notifications"><span><i class="bi bi-bell"></i></span> الإشعارات <strong class="customer-notification-badge" hidden>0</strong></button>' : ''}<button data-drawer-action="logout" class="drawer-danger"><span>↩</span> تسجيل الخروج</button></div>`
      : `<div class="drawer-welcome"><span class="drawer-icon">🚌</span><h2>مرحبًا بك</h2><p>سجّل الدخول لمتابعة حجوزاتك، أو أنشئ حسابًا جديدًا خلال دقائق.</p></div><div class="drawer-actions"><button data-drawer-action="login" class="drawer-primary"><span>↪</span> تسجيل الدخول</button><button data-drawer-action="register"><span>＋</span> إنشاء حساب جديد</button></div>`;
    const layer = document.createElement('div');
    const themeRow = window.RihlaAppleTheme ? '<div class="drawer-theme-row"><button class="drawer-theme-toggle" type="button" data-drawer-action="theme" data-public-theme-toggle aria-label="تبديل المظهر" title="تبديل المظهر"><i class="bi bi-moon-stars-fill" aria-hidden="true"></i></button></div>' : '';
    layer.className = `account-drawer-layer${(window.RihlaAppleTheme?.getResolved?.() === 'dark' || document.body.classList.contains('public-dark')) ? ' is-dark' : ''}`;
    layer.innerHTML = `<div class="account-drawer-backdrop" data-drawer-action="close"></div><aside class="account-drawer" role="dialog" aria-modal="true" aria-label="قائمة الحساب"><div class="drawer-head"><div><span>منصة الحجوزات</span><b>إدارة حسابك</b></div><button class="drawer-close" data-drawer-action="close" aria-label="إغلاق القائمة">×</button></div>${content}${themeRow}<div class="drawer-note"><span>✓</span> حجوزات آمنة وتأكيد واضح للرحلات</div></aside>`;
    document.body.append(layer);
    enableDrawerSwipe(layer);
    requestAnimationFrame(() => layer.classList.add('is-open'));
    refreshCustomerNotifications();
    layer.addEventListener('click', (event) => {
      const action = event.target.closest('[data-drawer-action]')?.dataset.drawerAction;
      if (!action) return;
      if (action === 'close') return closeAccountDrawer();
      if (action === 'theme') { window.RihlaAppleTheme?.toggle(); return; }
      closeAccountDrawer();
      if (action === 'login') openAuth('login');
      if (action === 'register') openAuth('register');
      if (action === 'profile-edit') openProfileEditor();
      if (action === 'profile') showCustomerProfile();
      if (action === 'bookings') showCustomerBookings();
      if (action === 'notifications') showCustomerNotifications();
      if (action === 'sessions') showCustomerSessions();
      if (action === 'activity') showCustomerActivity();
      if (action === 'logout') logout();
    });
  }
  function installAccountDrawerEvents() {
    document.addEventListener('click', (event) => {
      if (event.target.closest('[data-action="open-account-drawer"]')) openAccountDrawer();
    });
    document.addEventListener('keydown', (event) => { if (event.key === 'Escape') closeAccountDrawer(); });
  }
  async function refreshCustomerNotifications() {
    if (role !== 'customer' || !isCustomerUser()) return;
    try {
      const data = await api('notifications');
      state.customerNotifications = { items: Array.isArray(data.items) ? data.items : [], unread_count: Number(data.unread_count || 0) };
      $$('.customer-notification-badge').forEach((badge) => { const count = state.customerNotifications.unread_count; badge.textContent = count > 99 ? '99+' : String(count); badge.hidden = count < 1; });
    } catch {}
  }
  function startCustomerNotificationPolling() {
    if (role !== 'customer' || !isCustomerUser()) return;
    if (state.customerNotificationTimer) clearInterval(state.customerNotificationTimer);
    refreshCustomerNotifications();
    state.customerNotificationTimer = setInterval(() => { if (document.visibilityState !== 'hidden') refreshCustomerNotifications(); }, 30000);
  }
  async function showCustomerNotifications() {
    if (!isCustomerUser()) return openAuth('login');
    try {
      const data = await api('notifications');
      state.customerNotifications = { items: Array.isArray(data.items) ? data.items : [], unread_count: Number(data.unread_count || 0) };
      const unreadItems = state.customerNotifications.items.filter((item) => !item.read_at);
      const unreadCount = unreadItems.length;
      state.customerNotifications.unread_count = unreadCount;
      const list = unreadCount ? unreadItems.map((item) => `<button type="button" class="notification-row unread" data-customer-notification-id="${esc(item.id)}"><span class="notification-row-icon">♢</span><span><b>${esc(item.title_ar)}</b><small>${esc(item.body_ar)}</small><em>${dateTime(item.created_at)}</em></span><i>جديد</i></button>`).join('') : empty('لا توجد إشعارات غير مقروءة حاليًا.');
      const layer = modal(`<h2>إشعاراتي</h2><div class="notifications-heading"><span class="status ${unreadCount ? 'pending' : 'active'}" data-notification-count>${unreadCount} غير مقروء</span><span class="muted">اضغط على الإشعار بعد الاطلاع عليه لإزالته من القائمة.</span></div><div class="notifications-list">${list}</div>`, 'customer-notifications-dialog');
      $$('[data-customer-notification-id]', layer).forEach((button) => button.addEventListener('click', async () => {
        if (button.disabled) return;
        button.disabled = true;
        try {
          await api(`notifications/${button.dataset.customerNotificationId}/read`, { method: 'PUT', body: '{}' });
          button.remove();
          state.customerNotifications.items = state.customerNotifications.items.filter((item) => String(item.id) !== String(button.dataset.customerNotificationId));
          const remaining = layer.querySelectorAll('[data-customer-notification-id]').length;
          state.customerNotifications.unread_count = remaining;
          const countLabel = $('[data-notification-count]', layer);
          if (countLabel) { countLabel.textContent = `${remaining} غير مقروء`; countLabel.classList.toggle('pending', remaining > 0); countLabel.classList.toggle('active', remaining === 0); }
          if (!remaining) layer.querySelector('.notifications-list').innerHTML = empty('لا توجد إشعارات غير مقروءة حاليًا.');
          refreshCustomerNotifications();
        } catch (error) { button.disabled = false; showToast(error.message, 'error'); }
      }));
      refreshCustomerNotifications();
    } catch (error) { showToast(error.message || 'تعذر تحميل الإشعارات.', 'error'); }
  }
  async function showCustomerSessions() {
    if (!state.user) return openAuth('login');
    try { const data=await api('auth/me/sessions?scope=all'); const items=Array.isArray(data.items)?data.items:[]; const labels={active:'نشطة',expired:'منتهية',logged_out:'تم تسجيل الخروج',revoked:'تم الإلغاء'}; const cards=items.length?items.map(item=>`<article class="security-session-card ${item.is_current?'is-current':''}"><div class="security-session-head"><span class="security-session-icon"><i class="bi bi-${item.device_type==='هاتف'?'phone':item.device_type==='جهاز لوحي'?'tablet':'laptop'}"></i></span><div><strong>${esc(item.device_type||'جهاز غير معروف')}</strong>${item.is_current?'<span class="security-current-badge">الجلسة الحالية</span>':''}<small>${esc(labels[item.status]||item.status||'غير معروف')}</small></div><span class="status ${item.status==='active'?'active':'inactive'}">${esc(labels[item.status]||item.status)}</span></div><div class="security-session-details"><span><b>النظام</b>${esc(item.operating_system||'غير متاح')}</span><span><b>المتصفح</b>${esc(item.browser||'غير متاح')}</span><span><b>IP</b><bdi>${esc(item.ip_address||'غير متاح')}</bdi></span><span><b>الموقع التقريبي</b>${esc(item.location_label||'غير متاح')}</span><span><b>آخر نشاط</b>${esc(dateTime(item.last_activity_at))}</span><span><b>ينتهي</b>${esc(dateTime(item.expires_at))}</span></div>${item.status==='active'&&!item.is_current?`<button class="btn btn-outline btn-sm" data-revoke-session="${esc(item.id)}">إنهاء هذه الجلسة</button>`:''}</article>`).join(''):empty('لا توجد جلسات محفوظة لهذا الحساب.'); const layer=modal(`<div class="security-page-heading"><span class="eyebrow"><i class="bi bi-shield-lock"></i> حماية الحساب</span><h2>الأجهزة والجلسات</h2><p class="muted">الموقع الجغرافي إن ظهر هو تقديري بحسب عنوان IP وليس موقعًا دقيقًا.</p></div><div class="security-toolbar"><span>${items.length} جلسة محفوظة</span><button class="btn btn-outline btn-sm" type="button" data-revoke-other-sessions>تسجيل الخروج من الأجهزة الأخرى</button></div><div class="security-session-list">${cards}</div>`,'customer-security-dialog'); $$('[data-revoke-session]',layer).forEach(button=>button.addEventListener('click',async()=>{if(!confirm('هل تريد إنهاء هذه الجلسة؟'))return;button.disabled=true;try{await api(`auth/me/sessions/${button.dataset.revokeSession}/revoke`,{method:'POST',body:'{}'});showToast('تم إنهاء الجلسة.','success');layer.remove();showCustomerSessions();}catch(error){button.disabled=false;showToast(error.message,'error');}})); $('[data-revoke-other-sessions]',layer)?.addEventListener('click',async event=>{if(!confirm('سيتم تسجيل الخروج من كل الأجهزة الأخرى. هل تريد المتابعة؟'))return;event.currentTarget.disabled=true;try{const result=await api('auth/me/sessions/revoke-others',{method:'POST',body:'{}'});showToast(`تم إنهاء ${result.count||0} جلسة.`,'success');layer.remove();showCustomerSessions();}catch(error){event.currentTarget.disabled=false;showToast(error.message,'error');}}); } catch(error){showToast(error.message||'تعذر تحميل الجلسات.','error');}
  }
  async function showCustomerActivity() {
    if (!isCustomerUser()) return openAuth('login');
    try { const data=await api('auth/me/activity'); const items=Array.isArray(data.items)?data.items:[]; const labels={user_logged_in:'تسجيل دخول ناجح',user_logged_in_otp:'تسجيل دخول عبر OTP',login_failed:'محاولة دخول فاشلة',user_logged_out:'تسجيل خروج',customer_registered:'إنشاء حساب',session_revoked:'إنهاء جلسة',sessions_revoked_others:'إنهاء جلسات أخرى'}; const rows=items.length?items.map(item=>`<article class="security-activity-row"><span class="security-activity-icon"><i class="bi bi-${item.action==='login_failed'?'x-circle':item.action.includes('logged_in')?'box-arrow-in-left':'shield-check'}"></i></span><div><strong>${esc(labels[item.action]||item.action)}</strong><small>${esc(item.user_agent||'جهاز غير معروف')} · <bdi>${esc(item.ip_address||'—')}</bdi></small><time>${esc(dateTime(item.created_at))}</time></div><span class="status ${item.action==='login_failed'?'inactive':'active'}">${item.action==='login_failed'?'فشل':'نجاح'}</span></article>`).join(''):empty('لا توجد أنشطة أمنية مسجلة بعد.'); modal(`<div class="security-page-heading"><span class="eyebrow"><i class="bi bi-activity"></i> مراقبة الحساب</span><h2>سجل النشاط الأمني</h2><p class="muted">آخر العمليات الأمنية المرتبطة بحسابك بترتيب زمني تنازلي.</p></div><div class="security-activity-list">${rows}</div>`,'customer-activity-dialog'); } catch(error){showToast(error.message||'تعذر تحميل سجل النشاط.','error');}
  }
  function cityOptions(selected = '') { return `<option value="">اختر المدينة</option>${state.cities.map((city) => `<option value="${city.id}" ${String(city.id) === String(selected) ? 'selected' : ''}>${esc(city.name || city.name_ar)}</option>`).join('')}`; }
  function companyCards() { return state.companies.map((company) => { const logo=mediaPath(company.logo_path);const cover=mediaPath(company.cover_image_path);const gallery=companyGalleryMarkup(company.gallery_images,company.trade_name,'company-gallery-strip',3);return `<article class="card company-card">${cover?`<img class="company-card-cover" src="${cover}" alt="صورة ${esc(company.trade_name)}">`:'<div class="company-card-cover company-card-cover-empty">صورة الشركة</div>'}<div class="company-card-logo-wrap">${logo?`<img class="company-avatar company-logo" src="${logo}" alt="شعار ${esc(company.trade_name)}">`:'<div class="company-avatar">🚌</div>'}</div><h3>${esc(company.trade_name)}</h3><p class="muted">عملة التشغيل: ${esc(company.currency_code)} · ${esc(company.currency_symbol)}</p>${gallery}</article>`; }).join('') || empty('لا توجد شركات نقل متاحة حاليًا.'); }
  function routeCards() { return state.routes.map((route) => { const [from = 'مدينة الانطلاق', ...tail] = route.name_ar.split('←'); const to = tail.at(-1) || 'الوجهة'; return `<article class="card route-card"><div class="route-card-top"><span class="route-card-kicker">مسار متاح للحجز</span><div class="route-cities"><span>${esc(from.trim())}</span><b aria-hidden="true">←</b><span>${esc(to.trim())}</span></div></div><div class="route-card-body"><div class="route-row"><span>شركة النقل</span><b>${esc(route.company_name)}</b></div><div class="route-row"><span>رقم المسار</span><b dir="ltr">${esc(route.code)}</b></div><div class="route-price">اختر رحلتك بسهولة</div></div></article>`; }).join('') || empty('لا توجد مسارات متاحة حاليًا.'); }
  function loadingCards(count = 2) { return Array.from({ length: count }, () => `<article class="card loading-card" aria-label="جارٍ تحميل البيانات"><span></span><span></span><span></span></article>`).join(''); }

  async function renderCustomerHome() {
    clearBookingCheckpoint();
    updateCustomerRoute('home');
    if (window.RihlaPublicTemplate?.renderHome) {
      return window.RihlaPublicTemplate.renderHome(publicTemplateContext());
    }
    const ready = state.cities.length > 0;
    root.innerHTML = `${customerHeader()}<section class="customer-hero"><div class="hero-content"><span class="hero-kicker">حجز آمن · خيارات واضحة · تأكيد سريع</span><h1>لا تلف.. قارن واحجز!</h1><p>ابحث عن الرحلة المناسبة، اختر مقعدك، وأرسل طلب الحجز في خطوات واضحة.</p><div class="search-panel"><form class="search-grid" id="search-form"><div class="field"><label>مدينة الانطلاق</label><select name="origin_city_id" required ${ready ? '' : 'disabled'}>${cityOptions()}</select></div><div class="field"><label>مدينة الوصول</label><select name="destination_city_id" required ${ready ? '' : 'disabled'}>${cityOptions()}</select></div><div class="field"><label>تاريخ السفر</label><input type="date" name="date" min="${new Date().toISOString().slice(0,10)}" value="${new Date(Date.now() + 86400000).toISOString().slice(0,10)}" required></div><button class="btn btn-accent" type="submit" ${ready ? '' : 'disabled'}>بحث عن رحلة <span aria-hidden="true">←</span></button></form><p class="home-load-status" id="home-load-status">${ready ? 'اختر مدينة الانطلاق والوجهة ثم ابدأ البحث.' : 'جارٍ تجهيز المدن والرحلات المتاحة…'}</p></div></div></section><section class="section first" id="companies"><div class="section-heading"><h2>شركات النقل المتاحة</h2><p>بيانات الشركات تأتي مباشرة من النظام.</p></div><div class="grid company-grid" id="companies-grid">${ready ? companyCards() : loadingCards()}</div></section><section class="section" id="routes"><div class="section-heading"><h2>المسارات الشائعة</h2><p>اختر وجهتك من المسارات المتاحة للحجز.</p></div><div class="grid route-grid">${ready ? routeCards() : loadingCards()}</div></section>`;
    try { await preloadPublic(); $('#companies-grid').innerHTML = companyCards(); $('#routes .route-grid').innerHTML = routeCards(); $$('#search-form select').forEach((select) => { select.innerHTML = cityOptions(); select.disabled = false; }); $('#search-form button[type="submit"]').disabled = false; $('#home-load-status').textContent = 'اختر مدينة الانطلاق والوجهة ثم ابدأ البحث.'; } catch (error) { $('#home-load-status').innerHTML = `تعذر تجهيز بيانات البحث. <button class="linkish" data-action="retry-public">إعادة المحاولة</button>`; showToast(error.message, 'error'); $('[data-action="retry-public"]')?.addEventListener('click', renderCustomerHome); }
    bindCustomerEvents();
  }

  function bindCustomerEvents() {
    if (window.RihlaPublicTemplate?.isActive) return;
    $('[data-action="login"]')?.addEventListener('click', () => openAuth('login'));
    $('[data-action="register"]')?.addEventListener('click', () => openAuth('register'));
    $('[data-action="home"]')?.addEventListener('click', renderCustomerHome);
    $('[data-action="logout"]')?.addEventListener('click', logout);
    $('[data-action="customer-bookings"]')?.addEventListener('click', showCustomerBookings);
    $('[data-action="scroll-companies"]')?.addEventListener('click', () => $('#companies')?.scrollIntoView({ behavior:'smooth' }));
    $('[data-action="scroll-routes"]')?.addEventListener('click', () => $('#routes')?.scrollIntoView({ behavior:'smooth' }));
    $('#search-form')?.addEventListener('submit', async (event) => { event.preventDefault(); const form = new FormData(event.currentTarget); if (form.get('origin_city_id') === form.get('destination_city_id')) return showToast('اختر مدينتين مختلفتين.', 'error'); await searchTrips(Object.fromEntries(form)); });
  }

  async function searchTrips(query) {
    clearBookingCheckpoint();
    updateCustomerRoute('search', query);
    renderSearchLoading();
    try { const busType = query.bus_type ? `&bus_type=${encodeURIComponent(query.bus_type)}` : ''; const response = await api(`trips/search?origin_city_id=${query.origin_city_id}&destination_city_id=${query.destination_city_id}&date=${query.date}${busType}`); state.search = { ...query, trips: response.items, sort: 'departure_asc' }; renderSearchResults(); } catch (error) { renderSearchError(query, error.message); }
  }
  function sortedTrips() {
    const sort = state.search?.sort || 'departure_asc';
    return window.BusBookingTripSort.sortTrips(state.search?.trips || [], sort);
  }
  function renderSearchResults() {
    updateCustomerRoute('search', state.search || {}, true);
    if (window.RihlaPublicTemplate?.renderResults) return window.RihlaPublicTemplate.renderResults(publicTemplateContext());
    const trips = sortedTrips();
    const sort = state.search?.sort || 'departure_asc';
    const sortControl = trips.length ? `<section class="results-controls" aria-label="ترتيب نتائج الرحلات"><span class="results-count">${trips.length} ${trips.length === 1 ? 'رحلة متاحة' : 'رحلات متاحة'}</span><label for="trip-sort">ترتيب النتائج<select id="trip-sort"><option value="departure_asc" ${sort === 'departure_asc' ? 'selected' : ''}>وقت المغادرة: الأبكر أولًا</option><option value="departure_desc" ${sort === 'departure_desc' ? 'selected' : ''}>وقت المغادرة: الأحدث أولًا</option><option value="price_asc" ${sort === 'price_asc' ? 'selected' : ''}>السعر: الأقل أولًا</option><option value="price_desc" ${sort === 'price_desc' ? 'selected' : ''}>السعر: الأعلى أولًا</option></select></label></section>` : '';
    const tripCard = (trip) => {
      const departure = new Date(String(trip.departure_at || '').replace(' ', 'T'));
      const arrival = new Date(String(trip.arrival_at || '').replace(' ', 'T'));
      const time = (value) => Number.isNaN(value.getTime()) ? '—' : new Intl.DateTimeFormat('ar-YE', { hour:'numeric', minute:'2-digit' }).format(value);
      const day = (value) => Number.isNaN(value.getTime()) ? '' : new Intl.DateTimeFormat('ar-YE', { weekday:'short', day:'numeric', month:'short' }).format(value);
      const logo=mediaPath(trip.logo_path);const cover=mediaPath(trip.cover_image_path);const companyVisual=cover?`<figure class="trip-company-cover"><img src="${cover}" alt="صورة شركة ${esc(trip.company_name)}"><figcaption>صورة الشركة</figcaption></figure>`:'';const companyGalleryVisual=companyGalleryMarkup(trip.gallery_images,trip.company_name,'trip-company-gallery',3);const media=[['الخارج',mediaPath(trip.exterior_image_path)],['الداخل',mediaPath(trip.interior_image_path)]].filter(([,path])=>path);const gallery=media.length?`<div class="trip-media" aria-label="صور الباص">${media.map(([label,path])=>`<figure><img src="${path}" alt="صورة باص ${esc(trip.company_name)} من ${label}"><figcaption>${label}</figcaption></figure>`).join('')}</div>`:'';return `<article class="card trip-card">${companyVisual}${companyGalleryVisual}${gallery}<div class="trip-card-accent"></div><div class="trip-card-main"><div class="trip-brand">${logo?`<img class="trip-brand-icon trip-company-logo" src="${logo}" alt="شعار ${esc(trip.company_name)}">`:'<div class="trip-brand-icon">🚌</div>'}<div><span class="trip-label">شركة النقل</span><h3>${esc(trip.company_name)}</h3><span class="trip-number">${esc(trip.bus_name||'باص مخصص')} · رحلة ${esc(trip.trip_number)}</span></div></div><div class="trip-price"><span>السعر للشخص</span><strong>${money(trip.amount, trip.currency_symbol)}</strong><small>شامل جميع الرسوم</small></div></div><div class="trip-journey"><div class="trip-stop"><span>المغادرة</span><b>${time(departure)}</b><small>${day(departure)}</small></div><div class="trip-journey-line" aria-hidden="true"><i></i><span>رحلة مباشرة</span><i></i></div><div class="trip-stop trip-stop-arrival"><span>الوصول</span><b>${time(arrival)}</b><small>${day(arrival)}</small></div></div><div class="trip-route-summary"><span class="trip-route-name"><b>${esc(trip.origin_name)}</b><i>←</i><b>${esc(trip.destination_name)}</b></span><span class="trip-seat-pill">🪑 سعة الباص ${esc(trip.total_seats)} مقعدًا</span></div><div class="trip-actions"><button class="btn btn-primary" data-trip="${trip.id}" data-segment="${trip.segment_id}">اختيار المقعد والمتابعة <span aria-hidden="true">←</span></button><button class="btn btn-outline" data-view-trip="${trip.id}">تفاصيل الرحلة</button></div></article>`;
    };
    root.innerHTML = `${customerHeader()}<main class="results-wrap"><div class="page-heading"><div><span class="eyebrow">نتائج البحث</span><h1>الرحلات المتاحة</h1><p class="muted">اختر الرحلة التي تناسب وقتك وميزانيتك، ثم حدد مقعدك.</p></div><button class="btn btn-outline btn-sm" data-action="home">تعديل البحث</button></div>${sortControl}<div class="trip-results">${trips.length ? trips.map(tripCard).join('') : `<section class="search-empty"><div>🚌</div><h2>لا توجد رحلات مطابقة الآن</h2><p>جرّب تاريخًا آخر أو اختر مدنًا مختلفة للعثور على خيارات متاحة.</p><button class="btn btn-primary" data-action="home">العودة وتعديل البحث</button></section>`}</div></main>`;
    $$('.trip-card').forEach((card, index) => { const trip = trips[index]; if (!trip) return; const routeType = trip.route_type === 'tourist' ? 'سياحي' : 'اقتصادي'; const journeyType = trip.journey_type === 'indirect' ? 'غير مباشر' : 'مباشر'; const recommendation = Number(trip.available_seats) > 0 ? 'موصى به للحجز' : 'بانتظار ربط الباص'; card.querySelector('.trip-card-main')?.insertAdjacentHTML('afterbegin', `<div class="trip-meta-badges"><span>🚌 ${routeType}</span><span>↔ ${journeyType}</span><span>⭐ التقييم: غير متاح</span><span class="trip-recommendation">✓ ${recommendation}</span></div>`); const bookButton = card.querySelector(`[data-trip="${trip.id}"]`); if (bookButton && (!Number(trip.bus_id) || Number(trip.available_seats) < 1)) { bookButton.disabled = true; bookButton.textContent = 'بانتظار ربط الباص'; } });
    $('[data-action="home"]')?.addEventListener('click', renderCustomerHome); $('[data-action="login"]')?.addEventListener('click', () => openAuth('login')); $('[data-action="register"]')?.addEventListener('click', () => openAuth('register')); $('[data-action="logout"]')?.addEventListener('click', logout); $('[data-action="customer-bookings"]')?.addEventListener('click', showCustomerBookings);
    $('#trip-sort')?.addEventListener('change', (event) => { state.search.sort = event.currentTarget.value; renderSearchResults(); });
    $$('[data-trip]').forEach((button) => button.addEventListener('click', () => chooseTrip(Number(button.dataset.trip), Number(button.dataset.segment))));
    $$('[data-view-trip]').forEach((button) => button.addEventListener('click', () => viewTrip(Number(button.dataset.viewTrip))));
  }
  function renderSearchLoading() {
    if (window.RihlaPublicTemplate?.renderLoading) return window.RihlaPublicTemplate.renderLoading(publicTemplateContext());
    root.innerHTML = `${customerHeader()}<main class="results-wrap"><div class="page-heading"><div><span class="eyebrow">جاري البحث</span><h1>نبحث عن أفضل الرحلات لك</h1><p class="muted">يتم الآن التحقق من الرحلات والمقاعد المتاحة.</p></div></div><section class="search-loading" aria-live="polite"><div class="loading-wheel"></div><div><b>جارٍ تحميل الرحلات…</b><p>لن يستغرق الأمر سوى لحظات.</p></div></section></main>`;
  }
  function renderSearchError(query, message) {
    if (window.RihlaPublicTemplate?.renderError) return window.RihlaPublicTemplate.renderError(publicTemplateContext(), query, message);
    root.innerHTML = `${customerHeader()}<main class="results-wrap"><section class="search-empty search-error"><div>!</div><h1>تعذر إتمام البحث الآن</h1><p>${esc(message || 'تعذر الاتصال بالخادم. حاول مرة أخرى.')}</p><div class="search-error-actions"><button class="btn btn-primary" data-action="retry-search">إعادة المحاولة</button><button class="btn btn-outline" data-action="home">تعديل البحث</button></div></section></main>`;
    $('[data-action="retry-search"]')?.addEventListener('click', () => searchTrips(query));
    $('[data-action="home"]')?.addEventListener('click', renderCustomerHome);
  }
  async function viewTrip(id) { try { const { item } = await api(`trips/${id}`); const logo=mediaPath(item.logo_path); const galleryImages=companyGallery(item.gallery_images); const media=[['صورة الشركة',mediaPath(item.cover_image_path)],...galleryImages.map((image)=>[`معرض الشركة ${image.image_order}`,mediaPath(image.image_path)]),['الخارج',mediaPath(item.exterior_image_path)],['الداخل',mediaPath(item.interior_image_path)]].filter(([,path])=>path); const gallery=media.length?`<div class="trip-media trip-detail-media" aria-label="صور الشركة والباص">${media.map(([label,path])=>`<figure><img src="${path}" alt="${label} ${esc(item.company_name)}"><figcaption>${label}</figcaption></figure>`).join('')}</div>`:''; modal(`<button class="close">×</button><div class="trip-detail-head">${logo?`<img class="trip-brand-icon trip-company-logo" src="${logo}" alt="شعار ${esc(item.company_name)}">`:''}<div><h2>${esc(item.company_name)} — ${esc(item.trip_number)}</h2><p class="muted">${esc(item.route_name)}</p></div></div>${gallery}${stationLocationMarkup(item.segments?.[0] || {}, true)}<div class="panel" style="margin-top:16px"><div class="panel-body">${item.stops.map((stop) => `<div class="summary-row"><span>${stop.stop_order}. ${esc(stop.city_name)} — ${esc(stop.station_name)}</span><b>${stop.departure_offset_minutes ?? 0} دقيقة</b></div>`).join('')}</div></div>`); } catch (error) { showToast(error.message,'error'); } }
  async function chooseTrip(id, segmentId) { try { const [{ item: trip }, seats] = await Promise.all([api(`trips/${id}`), api(`trips/${id}/seats?segment_id=${segmentId}`)]); const segment = trip.segments.find((item) => Number(item.id) === Number(segmentId)); if (!segment) throw new Error('مقطع الرحلة المطلوب غير متاح.'); state.trip = { ...trip, segmentId, segment }; state.seats = seats.items; state.selectedSeats = []; updateCustomerRoute('seats', { tripId: id, segmentId }); saveBookingCheckpoint('seats'); if (!state.user) return openAuth('login', 'للحجز، سجّل الدخول أو أنشئ حسابًا أولًا. سنعيد فتح المقاعد نفسها بعد نجاح الدخول.'); renderSeatSelection(); } catch (error) { showToast(error.message, 'error'); } }
  function seatCityName(trip, order, fallback) {
    const stop = (trip?.stops || []).find((item) => Number(item.stop_order) === Number(order));
    const city = stop?.city_name || String(fallback || '').replace(/^محطة\s*/u, '').trim();
    return city || '—';
  }
  function stationMapHref(latitude, longitude) {
    const lat = Number(latitude); const lon = Number(longitude);
    if (!Number.isFinite(lat) || !Number.isFinite(lon) || lat < -90 || lat > 90 || lon < -180 || lon > 180) return '';
    return `https://www.openstreetmap.org/?mlat=${encodeURIComponent(lat)}&mlon=${encodeURIComponent(lon)}#map=17/${encodeURIComponent(lat)}/${encodeURIComponent(lon)}`;
  }
  function stationLocationMarkup(item, compact = false) {
    const originName = item.origin_station_name || item.origin_station || item.origin_name_ar || '';
    const destinationName = item.destination_station_name || item.destination_station || item.destination_name_ar || '';
    const originAddress = item.origin_station_address || '';
    const destinationAddress = item.destination_station_address || '';
    const originMap = stationMapHref(item.origin_station_latitude, item.origin_station_longitude);
    const destinationMap = stationMapHref(item.destination_station_latitude, item.destination_station_longitude);
    if (!originName && !destinationName && !originAddress && !destinationAddress && !originMap && !destinationMap) return '';
    const point = (title, name, address, href) => `<div class="station-location-point"><span>${title}</span><strong>${esc(name || 'المحطة')}</strong>${address ? `<small>${esc(address)}</small>` : ''}${href ? `<a href="${href}" target="_blank" rel="noopener"><i class="bi bi-geo-alt"></i> فتح الموقع</a>` : ''}</div>`;
    return `<section class="station-location-card ${compact ? 'compact' : ''}" aria-label="مواقع محطات الرحلة"><div class="station-location-heading"><i class="bi bi-pin-map"></i><span>مواقع المحطات</span><small>يمكن فتح الموقع على الخريطة</small></div><div class="station-location-grid">${point('محطة الانطلاق', originName, originAddress, originMap)}${point('محطة الوصول', destinationName, destinationAddress, destinationMap)}</div></section>`;
  }
  // تصميم المقعد مأخوذ من ملف TRS (كرسي SVG واقعي) مع الحفاظ على ألوان الحالات.
  const TRS_SEAT_SVG = '<svg viewBox="0 0 134 148" width="30" height="30" xmlns="http://www.w3.org/2000/svg" aria-hidden="true" focusable="false"><path class="trs-seat-cushion" stroke-width="4" stroke-miterlimit="10" stroke="#00539a" d="M106.1,128H14.9C7.8,128,2,122.2,2,115.1V34.8c0-7.1,5.8-12.9,12.9-12.9h91.2c7.1,0,12.9,5.8,12.9,12.9v80.3C119,122.2,113.2,128,106.1,128z"></path><path stroke-width="4" stroke-miterlimit="10" fill="#ffffff" stroke="#00539a" d="M123,20.6c-2.4,0-4.5,0.7-6.3,1.9c0.1-0.6,0.3-1.3,0.3-1.9v0c0-5.2-4.2-9.6-9.6-9.6H44.2C38.8,11,34,15.3,34,20.6v0c0,5.2,4.8,9.4,10.2,9.4h63.2c1.8,0,3.6-0.5,5.1-1.3c-0.3,1.1-0.5,2.2-0.5,3.4v87c0,0.8,0.1,1.5,0.2,2.2c-1.3-0.7-2.8-1.2-4.4-1.2H43.9c-5.2,0-9.5,4.3-9.5,9.5s4.2,9.5,9.5,9.5h63.9c5.2,0,9.5-4.2,9.5-9.4c0-0.4,0-0.7-0.1-1c1.8,1.2,3.5,1.9,5.8,1.9c6.3,0,11-5.1,11-11.5V32C134,25.7,129.3,20.6,123,20.6z"></path></svg>';
  // خرائط ترتيب المقاعد المطابقة لمخطط واجهة العميل (32 و52 مقعدًا).
  const SEAT_LAYOUT_32 = [
    { left: [0, 1], right: [2] },
    { left: [5, 4], right: [3] },
    { left: [8, 7], right: [6] },
    { left: [10, 9] },
    { left: [12, 11] },
    { left: [14, 13], right: [24] },
    { left: [17, 16], right: [15] },
    { left: [20, 19], right: [18] },
    { left: [23, 22], right: [21] },
    { left: [27, 26], right: [25] },
    { center: [31, 30, 29, 28] },
  ];
  const SEAT_LAYOUT_52 = [
    { left: [0], right: [1, 2] },
    { left: [6, 5], right: [4, 3] },
    { left: [10, 9], right: [8, 7] },
    { left: [14, 13], right: [12, 11] },
    { left: [18, 17], right: [16, 15] },
    { left: [22, 21], right: [20, 19] },
    { left: [26, 25], right: [24, 23] },
    { left: [30, 29], right: [28, 27] },
    { left: [34, 33], right: [32, 31] },
    { left: [38, 37], right: [36, 35] },
    { left: [42, 41], right: [40, 39] },
    { left: [46, 45], right: [44, 43] },
    { center: [51, 50, 49, 48, 47] },
  ];
  const SEAT_STEERING_SVG = '<svg class="seat-steering" viewBox="0 0 64 64" xmlns="http://www.w3.org/2000/svg" aria-hidden="true" focusable="false"><circle cx="32" cy="32" r="30" fill="none" stroke="#202020" stroke-linecap="round" stroke-linejoin="round" stroke-width="2"></circle><path d="M32 22c9.1 0 16.3 4 21.3 4A21.6 21.6 0 0 0 32 10a21.6 21.6 0 0 0-21.3 16c4.9 0 12.2-4 21.3-4zm6 14c-2.6 3.6-1.3 11.1.9 16.9C47.4 50 53.6 43.4 54 34c-4.3 0-14.4-.3-16 2zm-12 0c2.6 3.6 1.3 11.1-.9 16.9C16.6 50 10.3 43.4 10 34c4.3 0 14.4-.3 16 2z" fill="#647A97" stroke="#202020" stroke-linecap="round" stroke-linejoin="round" stroke-width="2"></path></svg>';
  // يبني صفوف مخطط المقاعد بنفس تصميم واجهة العميل: صف أمامي، صفوف 2+1 أو 2+2، وصف خلفي عريض.
  function seatLayoutRowsMarkup(orderedSeats, seatMarkup) {
    const cells = (list) => (list || []).map((index) => orderedSeats[index]).filter(Boolean).map(seatMarkup).join('');
    const rowMarkup = (row, rowNumber) => {
      if (row.center) return `<div class="seat-row seat-row-center" aria-label="الصف ${rowNumber}"><div class="seat-side">${cells(row.center)}</div></div>`;
      const leftCells = cells(row.left);
      const rightCells = cells(row.right);
      const front = (row.left || []).length === 1 ? ' seat-row-front' : '';
      // صف بمقعدين فقط: نُبقي عمودًا فارغًا بعرض مقعد حتى تبقى المقاعد بمحاذاة العمود الأيسر لا في وسط الممر.
      const rightSide = rightCells || '<span class="seat-side-spacer" aria-hidden="true"></span>';
      return `<div class="seat-row${front}" aria-label="الصف ${rowNumber}"><div class="seat-side">${leftCells}</div><div class="seat-aisle" aria-hidden="true"><span>${rowNumber}</span></div><div class="seat-side">${rightSide}</div></div>`;
    };
    const layout = orderedSeats.length === 32 ? SEAT_LAYOUT_32 : (orderedSeats.length === 52 ? SEAT_LAYOUT_52 : null);
    if (layout) return layout.map((row, index) => rowMarkup(row, index + 1)).join('');
    const rows = new Map();
    orderedSeats.forEach((seat) => { const row = Number(seat.seat_row || 0) || 1; if (!rows.has(row)) rows.set(row, []); rows.get(row).push(seat); });
    return [...rows.entries()].map(([rowNumber, rowSeats]) => `<div class="seat-row" aria-label="الصف ${rowNumber}"><div class="seat-side">${rowSeats.slice(0, 2).map(seatMarkup).join('')}</div><div class="seat-aisle" aria-hidden="true"><span>${rowNumber}</span></div><div class="seat-side">${rowSeats.slice(2, 4).map(seatMarkup).join('')}</div></div>`).join('');
  }
  // هيكل الباص نفسه المستخدم في واجهة العميل (يُعاد استخدامه في لوحة الإدارة).
  function seatMapShellMarkup(rowsMarkup, extraClass = '', emptyText = 'لا توجد مقاعد متاحة.') {
    return `<div class="bus-shell seat-bus-shell ${extraClass}"><div class="bus-front">${SEAT_STEERING_SVG}</div><div class="seat-column-labels" aria-hidden="true"><span>المقاعد</span><span>الممر</span><span>المقاعد</span></div><div class="seat-grid seat-grid-rows">${rowsMarkup || `<div class="seat-empty">${emptyText}</div>`}</div><div class="bus-rear"><i class="bi bi-door-closed"></i> نهاية الباص</div></div>`;
  }
  function seatButtonMarkup(seat) {
    const booked = Number(seat.is_booked) === 1;
    const frozen = seat.seat_is_available !== undefined && Number(seat.seat_is_available) === 0;
    const genderValue = String(seat.seat_gender || seat.gender || '').trim().toLowerCase();
    const gender = ({male: 'male', female: 'female', ذكر: 'male', 'أنثى': 'female'})[genderValue] || '';
    const genderClass = booked && ['male', 'female'].includes(gender) ? ` gender-${gender}` : '';
    const display = seatLabel(seat.seat_code);
    const blocked = booked || frozen;
    const stateClass = frozen ? 'frozen' : (booked ? 'busy' : 'available');
    const label = frozen ? `المقعد ${esc(display)} غير متاح للحجز` : (booked ? `المقعد ${esc(display)} محجوز وغير متاح` : `اختيار المقعد ${esc(display)}`);
    const title = frozen ? 'هذا المقعد غير متاح للحجز أو مجمّد من الإدارة' : (booked ? `هذا المقعد ${genderLabel(gender)} ومحجوز` : 'اضغط لاختيار المقعد');
    return `<button class="trs-seat ${stateClass}${genderClass}" data-seat="${esc(seat.seat_code)}" type="button" ${blocked ? 'disabled aria-disabled="true"' : 'aria-pressed="false"'} aria-label="${label}" title="${title}"><span class="trs-seat-frame">${TRS_SEAT_SVG}<span class="trs-seat-number">${esc(display)}</span></span></button>`;
  }
  function renderSeatSelection(options = {}) {
    const host = options.host || root;
    if (!options.agent) {
      updateCustomerRoute('seats', { tripId: state.trip.id, segmentId: state.trip.segmentId }, true);
      saveBookingCheckpoint('seats');
      Promise.all([ensureCustomerProfile(), ensurePassengerFields()]).then(() => { if (state.selectedSeats.length) renderInlinePassengerForm(); });
    }
    const segment = state.trip.segment;
    const originCity = seatCityName(state.trip, segment.origin_order, segment.origin_station);
    const destinationCity = seatCityName(state.trip, segment.destination_order, segment.destination_station);
    const orderedSeats = [...state.seats].sort((a, b) => Number(a.seat_row || 0) - Number(b.seat_row || 0) || String(a.seat_code).localeCompare(String(b.seat_code)));
    const seatRows = seatLayoutRowsMarkup(orderedSeats, seatButtonMarkup);
    const totalSeats = state.seats.length || Number(state.trip.seat_count || 0);
    const availableSeats = state.seats.filter((seat) => Number(seat.is_booked) !== 1 && !(seat.seat_is_available !== undefined && Number(seat.seat_is_available) === 0)).length;
    host.innerHTML = `${options.header !== undefined ? options.header : customerHeader()}<main class="seat-checkout-layout"><section class="card seat-checkout-summary" aria-label="ملخص الرحلة"><div class="scs-head"><div><span class="seat-eyebrow"><i class="bi bi-ticket-perforated"></i> خطوة واحدة لإتمام الحجز</span><h1>اختر مقعدك وأكمل بياناتك</h1></div><button class="btn btn-outline btn-sm scs-back" data-action="back-results"><i class="bi bi-arrow-right"></i> العودة للرحلات</button></div><div class="scs-trip-bar"><div class="seat-trip-route"><div><span>من</span><strong>${esc(originCity)}</strong></div><i class="bi bi-arrow-left"></i><div><span>إلى</span><strong>${esc(destinationCity)}</strong></div></div><div class="seat-trip-details"><span><i class="bi bi-calendar3"></i> ${esc(dateTime(state.trip.departure_at))}</span><span><i class="bi bi-building"></i> ${esc(state.trip.company_name)}</span><span><i class="bi bi-hash"></i> ${esc(state.trip.trip_number)}</span></div><div class="scs-stats"><div><i class="bi bi-grid-3x3-gap-fill"></i><span>مقاعد الرحلة</span><strong>${totalSeats} مقعدًا</strong></div><div><i class="bi bi-check-circle-fill"></i><span>المتاح الآن</span><strong id="available-count">${availableSeats}</strong></div><div><i class="bi bi-hand-index-thumb-fill"></i><span>المختار</span><strong id="selected-count">0</strong></div></div><div class="scs-total"><span>الإجمالي</span><strong id="booking-total">${money(0, segment.currency_symbol)}</strong></div></div></section><div class="seat-checkout-body"><section class="card seat-map-card" aria-labelledby="seat-map-title"><div class="seat-map-head"><div><span class="seat-map-kicker">مخطط الرحلة</span><h2 id="seat-map-title">اختر المكان المناسب لك</h2></div><div class="seat-picked" id="seat-picked"><span class="seat-picked-title"><i class="bi bi-hand-index-thumb-fill"></i> المقاعد المختارة <strong id="chosen-count">لم تختر بعد</strong></span><div class="seat-picked-chips" id="chosen-seat-list"><span class="chosen-empty"><i class="bi bi-hand-index"></i> اختر مقعدًا من المخطط</span></div></div></div><div class="bus-shell seat-bus-shell"><div class="bus-front"><svg class="seat-steering" viewBox="0 0 64 64" xmlns="http://www.w3.org/2000/svg" aria-hidden="true" focusable="false"><circle cx="32" cy="32" r="30" fill="none" stroke="#202020" stroke-linecap="round" stroke-linejoin="round" stroke-width="2"></circle><path d="M32 22c9.1 0 16.3 4 21.3 4A21.6 21.6 0 0 0 32 10a21.6 21.6 0 0 0-21.3 16c4.9 0 12.2-4 21.3-4zm6 14c-2.6 3.6-1.3 11.1.9 16.9C47.4 50 53.6 43.4 54 34c-4.3 0-14.4-.3-16 2zm-12 0c2.6 3.6 1.3 11.1-.9 16.9C16.6 50 10.3 43.4 10 34c4.3 0 14.4-.3 16 2z" fill="#647A97" stroke="#202020" stroke-linecap="round" stroke-linejoin="round" stroke-width="2"></path></svg></div><div class="seat-column-labels" aria-hidden="true"><span>المقاعد</span><span>الممر</span><span>المقاعد</span></div><div class="seat-grid seat-grid-rows" id="seat-grid">${seatRows || '<div class="seat-empty">لا توجد مقاعد متاحة لهذه الرحلة.</div>'}</div><div class="bus-rear"><i class="bi bi-door-closed"></i> نهاية الباص</div></div><div class="legend seat-legend"><span><i class="dot available-dot"></i>متاح</span><span class="seat-gender-legend"><i class="dot" style="background:#1f9cf0"></i>ذكر</span><span class="seat-gender-legend"><i class="dot" style="background:#ef5a94"></i>أنثى</span><span><i class="dot busy-dot"></i>محجوز</span><span><i class="dot frozen-dot"></i>غير متاح</span><span><i class="dot selected-dot"></i>اختيارك</span></div></section><section id="passenger-form-host" class="passenger-form-host" aria-label="بيانات المسافرين"></section></div></main>`;
    if (!options.agent) window.RihlaPublicTemplate?.bindChrome?.(publicTemplateContext());
    $(options.backSelector || '[data-action="back-results"]', host)?.addEventListener('click', typeof options.back === 'function' ? options.back : renderSearchResults);
    $$('[data-seat]', host).forEach((button) => button.addEventListener('click', () => { const seat = button.dataset.seat; const index = state.selectedSeats.indexOf(seat); if (index >= 0) { state.selectedSeats.splice(index, 1); button.classList.remove('selected'); button.setAttribute('aria-pressed', 'false'); updateSeatSummary(); } else { state.selectedSeats.push(seat); button.classList.add('selected'); button.setAttribute('aria-pressed', 'true'); updateSeatSummary(); } }));
    const preselected = new Set(state.selectedSeats);
    $$('#seat-grid [data-seat]', host).forEach((button) => { if (preselected.has(button.dataset.seat)) { button.classList.add('selected'); button.setAttribute('aria-pressed', 'true'); } });
    updateSeatSummary();
  }
  function updateSeatSummary() { saveBookingCheckpoint('seats'); const segment = state.trip.segment; const selected = state.selectedSeats; const chosenCount = $('#chosen-count'); const selectedCount = $('#selected-count'); const chosenList = $('#chosen-seat-list'); if (chosenCount) chosenCount.textContent = selected.length ? `${selected.length} ${selected.length === 1 ? 'مقعد' : 'مقاعد'}` : 'لم تختر بعد'; if (selectedCount) selectedCount.textContent = String(selected.length);     if (chosenList) chosenList.innerHTML = selected.length ? selected.map((seat) => `<span class="chosen-seat-chip"><i class="bi bi-check2"></i>${esc(seatLabel(seat))}</span>`).join('') : '<span class="chosen-empty"><i class="bi bi-hand-index"></i> اختر مقعدًا من المخطط</span>'; $('#booking-total').textContent = money(Number(segment.amount) * selected.length, segment.currency_symbol);renderInlinePassengerForm(); }
  function renderInlinePassengerForm() {
    const host = $('#passenger-form-host');
    if (!host) return;
    const selected = state.selectedSeats;
    if (!selected.length) { host.innerHTML = `<section class="card passenger-empty-card"><span class="seat-eyebrow"><i class="bi bi-person-vcard"></i> بيانات المسافرين</span><h2>ابدأ باختيار مقعدك</h2><p class="muted">حدّد مقعدًا واحدًا أو أكثر من مخطط الرحلة، وستظهر هنا حقول بيانات كل مسافر مرتبة حسب مقعده.</p></section>`; return; }
    if (state.passengerFields === null) { host.innerHTML = `<section class="card passenger-empty-card"><span class="seat-eyebrow"><i class="bi bi-person-vcard"></i> بيانات المسافرين</span><h2>جارٍ تحميل الحقول…</h2><p class="muted">يتم تجهيز حقول بيانات المسافرين حسب الإعدادات الحالية.</p></section>`; ensurePassengerFields().then(() => { if (state.selectedSeats.length) renderInlinePassengerForm(); }); return; }
    const submitLabel = role === 'agent' ? 'تأكيد الحجز وخصمه من رصيدي' : (state.user ? 'إرسال طلب الحجز' : 'متابعة وتسجيل الدخول');
    const stepNote = role === 'agent' ? 'أدخل بيانات كل مسافر حسب مقعده، وسيُخصم المبلغ من رصيدك أو حدّك الائتماني فورًا.' : 'أدخل بيانات كل مسافر حسب مقعده، ثم أرسل طلب الحجز.';
    const loginNote = state.user ? '' : '<div class="booking-login-note"><i class="bi bi-info-circle"></i><span>يمكنك تعبئة بياناتك الآن، وسيطلب منك تسجيل الدخول عند إرسال الطلب لحماية الحجز.</span></div>';
    // خصم الوكيل للعميل: يظهر للوكيل فقط، ويُخصم من عمولته دون التأثير على مستحقات الشركة.
    // الخادم هو المرجع النهائي ويرفض أي خصم يتجاوز العمولة (منعًا للتلاعب من المتصفح).
    let discountBlock = '';
    if (role === 'agent') {
      const seg = state.trip?.segment || {};
      const symbol = seg.currency_symbol || '';
      const unit = Number(seg.amount || 0);
      const original = unit * selected.length;
      discountBlock = `<div class="field wide booking-discount" data-discount-block data-unit="${unit}" data-symbol="${esc(symbol)}"><label>خصم الوكيل للعميل (اختياري)</label><input type="number" name="discount_amount" min="0" step="0.01" value="0" inputmode="decimal" data-discount-input><div class="muted booking-discount-summary" data-discount-summary>السعر الأصلي: <b>${money(original, symbol)}</b> — الخصم: <b>${money(0, symbol)}</b> — السعر النهائي: <b>${money(original, symbol)}</b></div><p class="muted booking-discount-note"><i class="bi bi-info-circle"></i> يُخصم مبلغ الخصم من عمولتك ولا يؤثر على مستحقات الشركة، ولا يمكن أن يتجاوز عمولتك.</p></div>`;
    }
    host.innerHTML = `<section class="card booking-main passenger-main"><div class="passenger-step-head"><div><span class="seat-eyebrow"><i class="bi bi-person-vcard"></i> إتمام الحجز</span><h1>بيانات المسافرين</h1><p class="muted">${stepNote}</p></div></div>${loginNote}<form id="booking-form">${selected.map((seat, index) => passengerInputs(seat, index, index === 0 ? (state.customerProfile || {}) : {})).join('')}${discountBlock}<button class="btn btn-primary passenger-submit" type="submit"><i class="bi bi-send"></i> ${submitLabel}</button></form></section>`;
    const pending = state.pendingPassengerValues || {};
    Object.entries(pending).forEach(([name, value]) => { const input = $(`#booking-form [name="${name}"]`); if (input) input.value = String(value ?? ''); });
    state.pendingPassengerValues = null;
    const bookingForm = $('#booking-form');
    if (!bookingForm) return;
    bookingForm.addEventListener('input', () => { state.pendingPassengerValues = Object.fromEntries(new FormData(bookingForm)); saveBookingCheckpoint('passengers'); });
    bookingForm.addEventListener('change', (event) => { state.pendingPassengerValues = Object.fromEntries(new FormData(bookingForm)); const genderField = event.target.closest('[name^="gender_"]'); if (genderField) { const section = genderField.closest('.passenger-form'); section?.classList.toggle('gender-male', genderField.value === 'male'); section?.classList.toggle('gender-female', genderField.value === 'female'); } saveBookingCheckpoint('passengers'); });
    $$('[name^="gender_"]', bookingForm).forEach((field) => { const section = field.closest('.passenger-form'); section?.classList.toggle('gender-male', field.value === 'male'); section?.classList.toggle('gender-female', field.value === 'female'); });
    const discountInput = bookingForm.querySelector('[data-discount-input]');
    if (discountInput) {
      const block = discountInput.closest('[data-discount-block]');
      const unit = Number(block?.dataset.unit || 0);
      const symbol = block?.dataset.symbol || '';
      const summary = bookingForm.querySelector('[data-discount-summary]');
      const readDiscount = (value) => { const parsed = Number(String(value ?? '').replace(/[^0-9.]/g, '')); return Number.isFinite(parsed) && parsed > 0 ? parsed : 0; };
      const syncDiscount = () => {
        const original = unit * state.selectedSeats.length;
        const discount = Math.min(readDiscount(discountInput.value), original);
        const final = Math.max(0, original - discount);
        if (summary) summary.innerHTML = `السعر الأصلي: <b>${money(original, symbol)}</b> — الخصم: <b>${money(discount, symbol)}</b> — السعر النهائي: <b>${money(final, symbol)}</b>`;
      };
      discountInput.addEventListener('input', syncDiscount);
      syncDiscount();
    }
    bookingForm.addEventListener('submit', submitBooking);
  }

  async function ensureCustomerProfile() {
    if (!isCustomerUser() || state.customerProfileLoaded) return state.customerProfile;
    try { const data = await api('auth/me/customer-profile'); state.customerProfile = data.profile || null; state.customerProfileLoaded = true; } catch { state.customerProfileLoaded = true; }
    return state.customerProfile;
  }
  async function renderPassengerForm() {
    // شاشة بيانات المسافرين أصبحت موحّدة مع شاشة اختيار المقاعد في شاشة واحدة،
    // لذلك نعيد استخدام نفس الواجهة بدل بناء مخطط مقاعد مكرر.
    await ensureCustomerProfile();
    renderSeatSelection();
  }
  // حقول المسافرين تُبنى ديناميكياً من التعريفات المفعّلة في الإعدادات (settings/passenger-fields?channel=site):
  // أي حقل مفعّل يظهر في النموذج، وأي حقل معطّل لا يظهر.
  // كتالوج رموز الدول يُطابق PhoneService::countries() على الخادم؛ والقيم الابتدائية
  // احتياطية فقط، إذ يُحدَّث تلقائيًا من settings/phone-countries عند أول تحميل.
  let PHONE_COUNTRY_CODES = [['+967','🇾🇪 اليمن +967'],['+966','🇸🇦 السعودية +966'],['+971','🇦🇪 الإمارات +971'],['+973','🇧🇭 البحرين +973'],['+968','🇴🇲 عُمان +968'],['+965','🇰🇼 الكويت +965'],['+974','🇶🇦 قطر +974'],['+962','🇯🇴 الأردن +962'],['+961','🇱🇧 لبنان +961'],['+963','🇸🇾 سوريا +963'],['+964','🇮🇶 العراق +964'],['+20','🇪🇬 مصر +20'],['+212','🇲🇦 المغرب +212'],['+213','🇩🇿 الجزائر +213'],['+216','🇹🇳 تونس +216'],['+218','🇱🇾 ليبيا +218'],['+249','🇸🇩 السودان +249'],['+90','🇹🇷 تركيا +90'],['+996','🇰🇬 قيرغيزستان +996'],['+91','🇮🇳 الهند +91'],['+92','🇵🇰 باكستان +92'],['+880','🇧🇩 بنغلاديش +880'],['+62','🇮🇩 إندونيسيا +62'],['+63','🇵🇭 الفلبين +63'],['+60','🇲🇾 ماليزيا +60'],['+251','🇪🇹 إثيوبيا +251'],['+255','🇹🇿 تنزانيا +255']];
  let phoneCountriesLoaded = false;
  async function loadPhoneCountries() {
    if (phoneCountriesLoaded) return;
    try {
      const data = await api('settings/phone-countries');
      const list = Array.isArray(data.items) ? data.items : [];
      if (list.length) PHONE_COUNTRY_CODES = list.map((country) => [String(country.code), `${country.flag ? country.flag + ' ' : ''}${country.name_ar || country.name_en || ''} ${country.code}`.trim()]);
    } catch {}
    phoneCountriesLoaded = true;
  }
  const phoneCountryOptions = (selected = '') => {
    const current = String(selected || '+967');
    const known = PHONE_COUNTRY_CODES.map(([code, label]) => `<option value="${code}" ${current === code ? 'selected' : ''}>${label}</option>`).join('');
    const extra = current && !PHONE_COUNTRY_CODES.some(([code]) => code === current) ? `<option value="${esc(current)}" selected>${esc(current)}</option>` : '';
    return known + extra;
  };
  const PASSENGER_PLACEHOLDERS = { full_name_ar: 'اكتب الاسم الكامل للمسافر', birth_place: 'المدينة', passport_issue_place: 'مكان الإصدار', passport_number: 'رقم الجواز', visa_number: 'رقم التأشيرة', phone: '7xxxxxxxx' };
  let passengerFieldsPromise = null;
  async function ensurePassengerFields() {
    if (state.passengerFields !== null) return state.passengerFields;
    loadPhoneCountries();
    if (!passengerFieldsPromise) {
      passengerFieldsPromise = (async () => {
        try { const data = await api('settings/passenger-fields?channel=site'); state.passengerFields = Array.isArray(data.items) ? data.items : []; } catch { state.passengerFields = []; }
        if (!Array.isArray(state.visaTypes)) { try { const visa = await api('settings/visa-types'); state.visaTypes = Array.isArray(visa.items) ? visa.items : []; } catch { state.visaTypes = []; } }
        if (!state.countries.length) { try { state.countries = (await api('countries')).items || []; } catch {} }
        return state.passengerFields;
      })();
    }
    return passengerFieldsPromise;
  }
  function passengerFieldControl(field, index, values = {}) {
    const key = String(field.field_key || '');
    const type = String(field.field_type || 'text');
    const name = `${key}_${index}`;
    const required = Number(field.is_required) === 1;
    const rawValue = values[key] ?? (field.column ? values[field.column] : '') ?? field.default_value ?? '';
    const value = rawValue === null || rawValue === undefined ? '' : String(rawValue);
    const req = required ? ' required' : '';
    const bounds = `${Number(field.min_length) > 0 ? ` minlength="${Number(field.min_length)}"` : ''}${Number(field.max_length) > 0 ? ` maxlength="${Number(field.max_length)}"` : ''}${field.input_pattern ? ` pattern="${esc(field.input_pattern)}"` : ''}`;
    if (key === 'gender') return `<select name="${name}"${req}><option value="">اختر الجنس</option><option value="male" ${value === 'male' ? 'selected' : ''}>ذكر</option><option value="female" ${value === 'female' ? 'selected' : ''}>أنثى</option></select>`;
    if (key === 'nationality') { const options = state.countries.map((country) => `<option value="${esc(country.id)}" ${String(value) === String(country.id) ? 'selected' : ''}>${esc(country.name_ar)}</option>`).join(''); return `<select name="${name}"${req}><option value="">اختر الجنسية</option>${options}</select>`; }
    if (key === 'visa_type') { const options = (state.visaTypes || []).map((visa) => `<option value="${esc(visa.id)}" ${String(value) === String(visa.id) ? 'selected' : ''}>${esc(visa.name_ar || visa.name || '')}</option>`).join(''); return `<select name="${name}"${req}><option value="">اختر نوع التأشيرة</option>${options}</select>`; }
    if (key === 'phone_country_code') { return `<select name="${name}" aria-label="رمز الدولة">${phoneCountryOptions(value || '+967')}</select>`; }
    if (type === 'select' || type === 'multiselect') {
      const choices = Array.isArray(field.options) ? field.options : [];
      if (type === 'multiselect') { const chosen = new Set(value.split(',').map((item) => item.trim()).filter(Boolean)); return `<select name="${name}" multiple${req}>${choices.map((choice) => `<option value="${esc(choice)}" ${chosen.has(String(choice)) ? 'selected' : ''}>${esc(choice)}</option>`).join('')}</select>`; }
      const options = choices.map((choice) => `<option value="${esc(choice)}" ${value === String(choice) ? 'selected' : ''}>${esc(choice)}</option>`).join('');
      return `<select name="${name}"${req}><option value="">اختر ${esc(field.name_ar || '')}</option>${options}</select>`;
    }
    if (type === 'image' || type === 'file') return `<input name="${name}" type="file" accept="image/jpeg,image/png,image/webp,application/pdf" data-image-field="1"${req}>`;
    const inputType = type === 'date' ? 'date' : type === 'number' ? 'number' : type === 'email' ? 'email' : (type === 'phone' || key === 'phone') ? 'tel' : 'text';
    const ltr = ['passport_number', 'visa_number'].includes(key) || type === 'email' ? ' dir="ltr"' : '';
    const inputMode = inputType === 'tel' ? ' inputmode="tel"' : '';
    const placeholder = PASSENGER_PLACEHOLDERS[key] || field.description_ar || '';
    return `<input name="${name}" type="${inputType}" value="${esc(value)}"${placeholder ? ` placeholder="${esc(placeholder)}"` : ''}${ltr}${inputMode}${req}${bounds}>`;
  }
  function passengerFieldMarkup(field, index, values = {}) {
    const key = String(field.field_key || '');
    const required = Number(field.is_required) === 1;
    const wide = ['full_name_ar', 'passport_image'].includes(key);
    return `<div class="field${wide ? ' wide' : ''}"><label>${esc(field.name_ar)}${required ? ' <span class="req">*</span>' : ''}</label>${passengerFieldControl(field, index, values)}</div>`;
  }
  // رقم الهاتف ورمزه يُعرضان كحقل واحد مدمج (رمز الدولة + الرقم) كما كان الشكل الأصلي، لا حقلين منفصلين.
  function passengerPhoneMarkup(field, index, values = {}) {
    const required = Number(field.is_required) === 1;
    const codeField = (state.passengerFields || []).find((f) => String(f.field_key) === 'phone_country_code');
    const codeControl = codeField ? passengerFieldControl(codeField, index, values) : '';
    return `<div class="field wide"><label>${esc(field.name_ar)}${required ? ' <span class="req">*</span>' : ''}</label><div class="phone-field">${codeControl}${passengerFieldControl(field, index, values)}</div></div>`;
  }
  function passengerInputs(seat, index, values = {}) {
    const fields = Array.isArray(state.passengerFields) ? state.passengerFields : [];
    const hasPhone = fields.some((f) => String(f.field_key) === 'phone');
    const body = fields.map((field) => {
      const key = String(field.field_key || '');
      if (key === 'phone_country_code' && hasPhone) return ''; // يُدمج داخل حقل رقم الهاتف
      if (key === 'phone') return passengerPhoneMarkup(field, index, values);
      return passengerFieldMarkup(field, index, values);
    }).join('');
    const empty = fields.length ? '' : '<p class="muted">لم تُفعَّل أي حقل لبيانات المسافرين من الإعدادات.</p>';
    return `<section class="passenger-form"><div class="passenger-form-head"><h3>المسافر ${index + 1} — المقعد ${esc(seatLabel(seat))}</h3></div><div class="form-grid passenger-form-grid">${body}${empty}</div></section>`;
  }
  async function openPaymentSelection(passengers, passengerValues) {
    try {
      const options = await api('payment-options');
      const settings = options.settings || {};
      const allBanks = Array.isArray(options.banks) ? options.banks : [];
      const gateways = Array.isArray(options.gateway?.providers) ? options.gateway.providers : [];
      const segment = state.trip.segment;
      const currencyId = Number(segment.currency_id || state.trip.currency_id || 0);
      const banks = allBanks.filter((bank) => !currencyId || Number(bank.currency_id) === currencyId);
      const methods = [
        Number(settings.allow_agent_payment) === 1 ? ['agent', 'الدفع عند الوكيل', 'احتفظ برقم الحجز وادفع للوكيل عند المتابعة.', false] : null,
        Number(settings.allow_company_payment) === 1 ? ['company', 'الدفع في الشركة', 'ادفع في مكتب شركة النقل قبل موعد الرحلة.', false] : null,
        Number(settings.allow_bank_transfer) === 1 ? ['bank_transfer', 'تحويل بنكي', banks.length ? 'حوّل المبلغ إلى أحد الحسابات البنكية المعتمدة.' : 'لا يوجد حساب بنكي نشط بهذه العملة حاليًا. أضف حسابًا من إدارة البنوك أولًا.', banks.length === 0] : null,
        gateways.length ? ['gateway', 'الدفع الإلكتروني الآمن', `صفحة دفع مستضافة عبر ${gateways[0].display_name_ar || 'مزود الدفع'}. لا تُرسل بيانات البطاقة إلى هيّا نسافر.`, false] : null,
      ].filter(Boolean);
      const firstEnabledMethod = methods.findIndex((method) => !method[3]);
      if (firstEnabledMethod < 0) throw new Error('لا توجد طريقة دفع متاحة حاليًا. تواصل مع الإدارة.');
      const layer = modal(`<section class="payment-selection-dialog"><div class="payment-dialog-head"><span class="seat-eyebrow"><i class="bi bi-wallet2"></i> الخطوة الأخيرة</span><h2>اختر طريقة الدفع</h2><p class="muted">حدد الطريقة المناسبة ثم اضغط «موافق وإرسال الطلب». التذكرة النهائية تصدر بعد تأكيد الإدارة.</p></div><form id="payment-selection-form" class="payment-selection-form" novalidate><div class="payment-method-list" role="radiogroup" aria-label="طرق الدفع">${methods.map(([value, title, note, disabled], index) => `<label class="payment-method-card ${index === firstEnabledMethod ? 'selected' : ''} ${disabled ? 'is-disabled' : ''}"><input type="radio" name="payment_channel" value="${value}" ${index === firstEnabledMethod ? 'checked' : ''} ${disabled ? 'disabled' : ''}><span class="payment-method-icon"><i class="bi ${value === 'bank_transfer' ? 'bi-bank' : value === 'company' ? 'bi-building' : value === 'gateway' ? 'bi-credit-card-2-front' : 'bi-person-badge'}"></i></span><span><strong>${title}</strong><small>${note}</small></span><i class="payment-method-check bi bi-check-circle-fill" aria-hidden="true"></i></label>`).join('')}</div><div class="bank-payment-fields" hidden><div class="field"><label for="payment-bank-id">الحساب البنكي للتحويل</label><select id="payment-bank-id" name="bank_id"><option value="">اختر البنك والحساب</option>${banks.map((bank) => `<option value="${bank.id}">${esc(bank.name_ar)} — ${esc(bank.account_number)} · ${esc(bank.currency_code || '')}</option>`).join('')}</select></div><div class="bank-account-preview" data-bank-preview>اختر الحساب لعرض بيانات التحويل.</div><div class="field"><label for="payment-reference-number">رقم العملية البنكية</label><input id="payment-reference-number" name="reference_number" type="text" maxlength="128" minlength="3" dir="ltr" inputmode="text" placeholder="أدخل رقم العملية أو المرجع" required><small class="muted">مطلوب للتحويل البنكي لمساعدة الإدارة على مطابقة الدفعة.</small></div><div class="field"><label for="payment-receipt-image">صورة إشعار التحويل <span class="muted">(اختياري)</span></label><input id="payment-receipt-image" name="receipt_image" type="file" accept="image/jpeg,image/png,image/webp"><small class="muted">JPG أو PNG أو WEBP حتى 5MB.</small></div></div><div class="payment-summary"><span>الإجمالي المطلوب</span><strong>${money(Number(segment.amount) * state.selectedSeats.length, segment.currency_symbol)}</strong></div><div class="payment-feedback" data-payment-feedback aria-live="polite"></div><div class="modal-actions payment-actions"><button class="btn btn-primary" type="submit" data-payment-submit><i class="bi bi-check2-circle"></i> موافق وإرسال الطلب</button><button class="btn btn-outline" type="button" data-payment-cancel><i class="bi bi-arrow-right"></i> العودة للبيانات</button></div></form></section>`, 'payment-selection-dialog');
      const form = layer.querySelector('#payment-selection-form');
      if (!form) throw new Error('تعذر تجهيز نموذج الدفع. أعد المحاولة.');
      const bankFields = form.querySelector('.bank-payment-fields');
      const bankSelect = form.querySelector('[name="bank_id"]');
      const preview = form.querySelector('[data-bank-preview]');
      const feedback = form.querySelector('[data-payment-feedback]');
      const closePayment = () => { closeModal(); };
      const showPaymentError = (message) => { if (feedback) { feedback.textContent = message; feedback.classList.add('is-error'); } showToast(message, 'error'); };
      layer.querySelector('.modal-close')?.addEventListener('click', (event) => { event.preventDefault(); event.stopPropagation(); closePayment(); }, { once: true });
      const sync = () => {
        const channel = form.querySelector('[name="payment_channel"]:checked')?.value || 'agent';
        form.querySelectorAll('.payment-method-card').forEach((card) => card.classList.toggle('selected', card.querySelector('input')?.checked));
        if (bankFields) bankFields.hidden = channel !== 'bank_transfer';
        if (bankSelect) bankSelect.required = channel === 'bank_transfer';
        const referenceInput = form.querySelector('[name="reference_number"]');
        if (referenceInput) referenceInput.required = channel === 'bank_transfer';
        const bank = banks.find((item) => String(item.id) === String(bankSelect?.value || ''));
        if (preview) preview.innerHTML = bank ? `<strong>${esc(bank.name_ar)}</strong><span>اسم الحساب: ${esc(bank.account_name_ar || '—')}</span><span>رقم الحساب: <b dir="ltr">${esc(bank.account_number || '—')}</b></span>${bank.iban ? `<span>IBAN: <b dir="ltr">${esc(bank.iban)}</b></span>` : ''}` : 'اختر الحساب لعرض بيانات التحويل.';
      };
      form.querySelectorAll('[name="payment_channel"]').forEach((input) => input.addEventListener('change', sync));
      bankSelect?.addEventListener('change', sync);
      form.querySelector('[data-payment-cancel]')?.addEventListener('click', () => { closeModal(); if (role === 'agent') { const host = $('#dash-page'); host.innerHTML = ''; const surface = agentBookingSurface(); host.appendChild(surface); renderSeatSelection({ host: surface, header: '', agent: true, back: () => dashboardBookTrip(host) }); } else renderPassengerForm(); });
      form.addEventListener('submit', async (event) => {
        event.preventDefault();
        const submit = form.querySelector('[data-payment-submit]');
        if (submit?.disabled) return;
        const channel = form.querySelector('[name="payment_channel"]:checked')?.value || 'agent';
        const bankId = channel === 'bank_transfer' ? Number(bankSelect?.value || 0) : null;
        const referenceNumber = String(form.querySelector('[name="reference_number"]')?.value || '').trim();
        const receiptFile = form.querySelector('[name="receipt_image"]')?.files?.[0] || null;
        if (channel === 'bank_transfer' && !bankId) { showPaymentError('اختر الحساب البنكي للتحويل.'); bankSelect?.focus(); return; }
        if (channel === 'bank_transfer' && referenceNumber.length < 3) { showPaymentError('أدخل رقم العملية البنكية أولًا.'); form.querySelector('[name="reference_number"]')?.focus(); return; }
        if (submit) { submit.disabled = true; submit.innerHTML = '<i class="bi bi-hourglass-split"></i> جارٍ إرسال الطلب…'; }
        try {
          const created = await api('bookings', { method: 'POST', body: JSON.stringify({ trip_id: state.trip.id, segment_id: state.trip.segmentId, seats: state.selectedSeats, passengers, payment_channel: channel, bank_id: bankId, reference_number: referenceNumber }) });
          let booking = created.booking;
          if (!booking?.id) throw new Error('تم إنشاء الطلب لكن لم تصل تفاصيل الحجز. أعد فتح حجوزاتك للمراجعة.');
          if (channel === 'gateway') {
            const checkout = await api(`bookings/${booking.id}/payments/hosted`, { method: 'POST', body: '{}' });
            const checkoutUrl = String(checkout.attempt?.checkout_url || '');
            if (!/^https:\/\//i.test(checkoutUrl)) throw new Error('لم تصل صفحة الدفع الآمنة من المزود.');
            showToast('سيتم فتح صفحة الدفع الآمنة.', 'success');
            window.location.assign(checkoutUrl);
            return;
          }
          if (channel === 'bank_transfer' && receiptFile) { try { await uploadMedia(`bookings/${booking.id}/receipt`, 'receipt', receiptFile); } catch (uploadError) { showToast(`تم إنشاء الحجز، لكن تعذر حفظ صورة الإشعار: ${uploadError.message}`, 'info'); } }
          const refreshed = await api(`bookings/${booking.id}`);
          booking = refreshed.booking || booking;
          await uploadPassengerImages(booking);
          state.pendingPassengerValues = null;
          closeModal();
          showToast('تم إرسال طلب الحجز واختيار طريقة الدفع.', 'success');
          renderBookingSuccess(booking);
        } catch (error) {
          showPaymentError(error.message || 'تعذر إرسال طلب الحجز.');
          if (submit) { submit.disabled = false; submit.innerHTML = '<i class="bi bi-check2-circle"></i> موافق وإرسال الطلب'; }
        }
      });
      sync();
    } catch (error) { showToast(error.message || 'تعذر تحميل طرق الدفع.', 'error'); }
  }

  function passengersFromValues(values = {}) { const fields = Array.isArray(state.passengerFields) ? state.passengerFields : []; return state.selectedSeats.map((_, index) => { const passenger = {}; fields.forEach((field) => { const type = String(field.field_type || 'text'); if (type === 'image' || type === 'file') return; const key = String(field.field_key || ''); const target = field.column || key; let value = values[`${key}_${index}`]; if (value === undefined) value = null; if (type === 'multiselect' && Array.isArray(value)) value = value.join(','); passenger[target] = value; }); return passenger; }); }
  async function uploadPassengerImages(booking) {
    const form = $('#booking-form');
    if (!form || !booking?.id) return;
    const inputs = $$('input[type="file"][data-image-field]', form);
    if (!inputs.length) return;
    const passengers = Array.isArray(booking.passengers) ? booking.passengers : [];
    for (const input of inputs) {
      const file = input.files?.[0];
      if (!file) continue;
      const index = Number((String(input.name).match(/_(\d+)$/) || [])[1] || 0);
      const passengerId = Number(passengers[index]?.passenger_id || 0);
      try { await uploadMedia('documents/passport', 'file', file, { booking_id: booking.id, ...(passengerId ? { passenger_id: passengerId } : {}) }); }
      catch (error) { showToast(`تم إنشاء الحجز، لكن تعذر حفظ صورة الجواز: ${error.message}`, 'info'); }
    }
  }
  async function submitBooking(event) { event.preventDefault(); const form = new FormData(event.currentTarget); const values = Object.fromEntries(form.entries()); state.pendingPassengerValues = values; saveBookingCheckpoint('payment'); if (!state.user) return openAuth('login', 'تم حفظ بياناتك. سجّل الدخول الآن لإرسال طلب الحجز.'); if (role === 'agent') return submitAgentBooking(event.currentTarget, passengersFromValues(values)); await openPaymentSelection(passengersFromValues(values), values); }
  // حجز الوكيل يُدفع مباشرةً من رصيده/حدّه الائتماني، لذلك لا تُعرض شاشة اختيار طريقة الدفع
  // (المخصّصة للعملاء). يتحقق الخادم من كفاية الرصيد والحد الائتماني ثم تُعرض التذكرة مباشرةً.
  async function submitAgentBooking(form, passengers) {
    if (!state.trip?.id || !state.trip?.segmentId || !state.selectedSeats.length) return showToast('اختر المقاعد وأكمل بيانات المسافرين أولًا.', 'error');
    const submit = form.querySelector('.passenger-submit');
    if (submit?.disabled) return;
    const originalLabel = submit?.innerHTML || '';
    if (submit) { submit.disabled = true; submit.innerHTML = '<i class="bi bi-hourglass-split"></i> جارٍ التحقق من الرصيد…'; }
    try {
      const discountValue = form.querySelector('[name="discount_amount"]')?.value;
      const discountAmount = Number(String(discountValue ?? '').replace(/[^0-9.]/g, '')) || 0;
      const created = await api('bookings', { method: 'POST', body: JSON.stringify({ trip_id: state.trip.id, segment_id: state.trip.segmentId, seats: state.selectedSeats, passengers, payment_channel: 'agent', bank_id: null, discount_amount: discountAmount }) });
      let booking = created.booking;
      if (!booking?.id) throw new Error('تم إنشاء الطلب لكن لم تصل تفاصيل الحجز. أعد فتح حجوزاتك للمراجعة.');
      const refreshed = await api(`bookings/${booking.id}`);
      booking = refreshed.booking || booking;
      await uploadPassengerImages(booking);
      state.pendingPassengerValues = null;
      showToast('تم إنشاء الحجز بنجاح.', 'success');
      renderBookingSuccess(booking);
    } catch (error) {
      showToast(error.message || 'تعذر إتمام الحجز.', 'error');
      if (submit) { submit.disabled = false; submit.innerHTML = originalLabel; }
    }
  }
  let html2CanvasPromise = null;
  const ensureHtml2Canvas = () => { if (window.html2canvas) return Promise.resolve(window.html2canvas); if (html2CanvasPromise) return html2CanvasPromise; html2CanvasPromise = new Promise((resolve, reject) => { const script = document.createElement('script'); script.src = 'https://cdn.jsdelivr.net/npm/html2canvas@1.4.1/dist/html2canvas.min.js'; script.onload = () => resolve(window.html2canvas); script.onerror = () => reject(new Error('تعذر تجهيز حفظ التذكرة كصورة.')); document.head.append(script); }); return html2CanvasPromise; };
  const waitForTicketAssets = async (node) => {
    try {
      if (document.fonts?.load) await Promise.all(['400 16px Tajawal', '700 16px Tajawal', '900 16px Tajawal'].map((face) => document.fonts.load(face)));
      await document.fonts?.ready;
    } catch {}
    await Promise.all([...node.querySelectorAll('img')].map((image) => {
      if (image.complete) return image.decode?.().catch(() => {});
      return new Promise((resolve) => { image.addEventListener('load', resolve, { once: true }); image.addEventListener('error', resolve, { once: true }); });
    }));
  };
  async function saveTicketAsImage(node, bookingNumber = 'ticket') {
    if (!node) { showToast('تعذر العثور على بطاقة التذكرة.', 'error'); return; }
    const button = document.querySelector('[data-ticket-save-image]');
    if (button) { button.disabled = true; button.dataset.originalText = button.innerHTML; button.innerHTML = '<i class="bi bi-hourglass-split"></i> جارٍ تجهيز الصورة…'; }
    try {
      const html2canvas = await ensureHtml2Canvas();
      await waitForTicketAssets(node);
      const captureOptions = (foreignObjectRendering) => ({
        backgroundColor: '#ffffff',
        scale: Math.min(2, Math.max(1.5, window.devicePixelRatio || 1.5)),
        useCORS: true,
        allowTaint: false,
        foreignObjectRendering,
        logging: false,
        onclone: (clonedDocument) => {
          clonedDocument.documentElement.lang = 'ar';
          clonedDocument.documentElement.dir = 'rtl';
          const clonedTicket = clonedDocument.querySelector('.modern-ticket');
          if (!clonedTicket) return;
          clonedTicket.setAttribute('dir', 'rtl');
          clonedTicket.style.direction = 'rtl';
          clonedTicket.style.fontFamily = 'Tajawal, "Noto Sans Arabic", Arial, Tahoma, sans-serif';
          clonedTicket.style.textRendering = 'optimizeLegibility';
          clonedTicket.querySelectorAll('img').forEach((image) => { image.crossOrigin = 'anonymous'; image.style.objectFit = 'contain'; });
        }
      });
      let canvas;
      try { canvas = await html2canvas(node, captureOptions(true)); } catch { canvas = await html2canvas(node, captureOptions(false)); }
      if (!canvas?.width || !canvas?.height) throw new Error('تعذر تجهيز صورة التذكرة.');
      const blob = await new Promise((resolve) => canvas.toBlob(resolve, 'image/png'));
      const link = document.createElement('a');
      link.download = `rihla-ticket-${String(bookingNumber || 'ticket').replace(/[^a-z0-9_-]+/gi, '-')}.png`;
      link.href = blob ? URL.createObjectURL(blob) : canvas.toDataURL('image/png');
      link.click();
      if (blob) setTimeout(() => URL.revokeObjectURL(link.href), 1500);
      showToast('تم حفظ صورة التذكرة.', 'success');
    } catch (error) { showToast(error.message || 'تعذر حفظ صورة التذكرة.', 'error'); }
    finally { if (button) { button.disabled = false; button.innerHTML = button.dataset.originalText || '<i class="bi bi-download"></i> حفظ التذكرة كصورة'; } }
  }
  function renderBookingSuccess(booking, persist = true) {
    if (persist) saveBookingCheckpoint('ticket', booking.id);
    if (booking?.id) updateCustomerRoute('ticket', { bookingId: booking.id });
    // تظهر التذكرة داخل لوحة الوكيل (ضمن #dash-page) بدل استبدال اللوحة كاملة.
    let agentHost = null;
    if (role === 'agent' && $('#dash-page')) {
      const dash = $('#dash-page');
      dash.innerHTML = '';
      agentHost = agentBookingSurface();
      dash.appendChild(agentHost);
    }
    const segment = booking.segments?.[0] || {};
    const passengers = Array.isArray(booking.passengers) ? booking.passengers : [];
    const ticketSettings = state.settings || {};
    const platformName = String(ticketSettings.site_name_ar || 'هيّا نسافر');
    const platformLogo = mediaPath(ticketSettings.logo_path || ticketSettings.icon_path);
    const ticketBrandMarkup = platformLogo ? `<img class="ticket-brand-logo" src="${platformLogo}" alt="شعار ${esc(platformName)}" crossorigin="anonymous">` : '<span class="ticket-brand-mark"><i class="bi bi-bus-front-fill"></i></span>';
    const origin = segment.origin_name_ar || 'مدينة الانطلاق';
    const destination = segment.destination_name_ar || 'الوجهة';
    const seatCodes = passengers.map((passenger) => seatLabel(passenger.seat_code)).filter(Boolean);
    const statusLabel = status(booking.status || 'pending');
    const passengerRows = passengers.length ? passengers.map((passenger, index) => `<div class="ticket-passenger-row gender-${esc(passenger.gender || 'unknown')}"><span class="ticket-passenger-index">${index + 1}</span><div><strong>${esc(passenger.full_name_ar || 'مسافر')}</strong><small>${esc(genderLabel(passenger.gender))} · بيانات المسافر محفوظة في الحجز</small></div><b><i class="bi bi-grid-3x3-gap"></i> ${esc(seatLabel(passenger.seat_code || '—'))}</b></div>`).join('') : '<p class="muted">لا توجد بيانات مسافرين معروضة.</p>';
    (agentHost || root).innerHTML = `${agentHost ? '' : customerHeader()}<main class="results-wrap ticket-page"><div class="ticket-page-heading"><span class="seat-eyebrow"><i class="bi bi-check2-circle"></i> اكتملت الخطوة الأخيرة</span><h1>${booking.status === 'confirmed' || booking.status === 'completed' ? 'تم تأكيد الحجز وإصدار التذكرة' : 'تم إرسال طلب الحجز'}</h1><p>${booking.status === 'confirmed' || booking.status === 'completed' ? 'يمكنك الآن استخدام التذكرة ومتابعة تفاصيل الرحلة من حجوزاتك.' : 'احتفظ ببيانات الطلب. سيظهر التأكيد النهائي والتذاكر بعد مراجعة الإدارة.'}</p></div><section class="ticket-card modern-ticket" aria-label="تذكرة الحجز"><header class="modern-ticket-head"><div class="ticket-brand-lockup">${ticketBrandMarkup}<div><span>${esc(platformName)}</span><strong>${esc(booking.company_name || 'شركة النقل')}</strong></div></div><div class="ticket-status-block"><span>حالة الطلب</span>${statusLabel}</div><div class="ticket-reference"><span>رقم الحجز</span><strong>${esc(booking.booking_number || '—')}</strong></div></header><div class="ticket-perforation" aria-hidden="true"><i></i><span></span><i></i></div><div class="modern-ticket-body"><div class="ticket-route-hero"><div class="ticket-city"><span>من</span><strong>${esc(origin)}</strong></div><div class="ticket-route-arrow"><i class="bi bi-arrow-left"></i><small>مسار الرحلة</small></div><div class="ticket-city destination"><span>إلى</span><strong>${esc(destination)}</strong></div></div>${stationLocationMarkup(segment)}<div class="ticket-time-strip"><div><span><i class="bi bi-calendar3"></i> موعد الرحلة</span><strong>${esc(dateTime(booking.departure_at))}</strong></div><div><span><i class="bi bi-clock"></i> مهلة التأكيد</span><strong>${esc(dateTime(booking.held_until))}</strong></div></div><div class="ticket-facts"><div><span>رقم الرحلة</span><strong>${esc(booking.trip_number || '—')}</strong></div><div><span>المقاعد</span><strong>${esc(seatCodes.join('، ') || '—')}</strong></div><div><span>الإجمالي</span><strong>${money(booking.total_amount, booking.currency_symbol)}</strong></div><div><span>طريقة الدفع</span><strong>${esc(({agent:'عند الوكيل',company:'في الشركة',bank_transfer:'تحويل بنكي'})[booking.payment_channel] || '—')}</strong></div><div><span>حالة الدفع</span><strong>${esc(paymentLabel(booking.payment_status, booking.payment_channel))}</strong></div></div>${booking.payment_bank_name ? `<div class="ticket-payment-note"><i class="bi bi-bank"></i><span>حساب التحويل: <b>${esc(booking.payment_bank_name)}</b> · <b dir="ltr">${esc(booking.payment_bank_account || '')}</b></span></div>` : ''}${booking.payment_reference_number ? `<div class="ticket-payment-note"><i class="bi bi-receipt"></i><span>رقم العملية: <b dir="ltr">${esc(booking.payment_reference_number)}</b></span></div>` : ''}${booking.payment_receipt_image_path ? `<div class="ticket-payment-note"><i class="bi bi-image"></i><a href="${mediaPath(booking.payment_receipt_image_path)}" target="_blank" rel="noopener">عرض إشعار التحويل</a></div>` : ''}<section class="ticket-passengers"><div class="ticket-section-title"><div><span>بيانات المسافرين</span><h2>المقاعد المحجوزة</h2></div><span class="ticket-count">${passengers.length} ${passengers.length === 1 ? 'مسافر' : 'مسافرين'}</span></div>${passengerRows}</section><div class="ticket-qr-area"><div><span class="ticket-qr-kicker"><i class="bi bi-qr-code"></i> رمز الحجز</span><h3>احتفظ بهذه التذكرة</h3><p>يمكن استخدام رقم الحجز عند التواصل مع الدعم أو متابعة حالة الطلب من حسابك.</p></div><div class="ticket-qr-box"><div id="booking-qr" role="img" aria-label="رمز QR للحجز"></div><small>${esc(booking.booking_number || '')}</small></div></div><div class="ticket-notice"><i class="bi ${booking.status === 'confirmed' || booking.status === 'completed' ? 'bi-check-circle' : 'bi-info-circle'}"></i><span>${booking.status === 'confirmed' || booking.status === 'completed' ? 'تم إصدار التذكرة بعد تأكيد الحجز.' : 'هذه تذكرة طلب حجز، وسيتم إصدار التذكرة النهائية بعد تأكيد الإدارة.'}</span></div></div>${booking.status === 'completed' && !Number(booking.review_submitted) ? `<button class="btn btn-accent" data-ticket-review="${esc(booking.id)}"><i class="bi bi-star"></i> قيّم الرحلة</button>` : ''}<footer class="ticket-actions"><button class="btn btn-primary" type="button" data-ticket-save-image><i class="bi bi-download"></i> حفظ التذكرة كصورة</button><button class="btn btn-outline" data-action="customer-bookings"><i class="bi bi-ticket-perforated"></i> عرض حجوزاتي</button><button class="btn btn-outline" data-action="home"><i class="bi bi-house"></i> العودة للرئيسية</button></footer></section></main>`;
    if (!agentHost) window.RihlaPublicTemplate?.bindChrome?.(publicTemplateContext());
    const qrTarget = $('#booking-qr');
    if (qrTarget && window.QRCode) {
      if (typeof window.QRCode.toCanvas === 'function') window.QRCode.toCanvas(qrTarget, String(booking.booking_number || ''), { width: 132, margin: 1, color: { dark: '#12233e', light: '#ffffff' } }, () => {});
      else new window.QRCode(qrTarget, { text: String(booking.booking_number || ''), width: 132, height: 132, colorDark: '#12233e', colorLight: '#ffffff', correctLevel: window.QRCode.CorrectLevel?.M || 0 });
    }
    if (agentHost) {
      // داخل لوحة الوكيل: أزرار التذكرة تعود لأقسام اللوحة بدل واجهة العميل.
      $('[data-action="customer-bookings"]')?.addEventListener('click', () => loadDashboardPage('bookings'));
      $('[data-action="home"]')?.addEventListener('click', () => loadDashboardPage('home'));
      $('[data-ticket-save-image]')?.addEventListener('click', () => saveTicketAsImage($('.modern-ticket'), booking.booking_number));
      return;
    }
    $('[data-action="customer-bookings"]')?.addEventListener('click', showCustomerBookings);
    $('[data-action="home"]')?.addEventListener('click', renderCustomerHome);
    $('[data-ticket-save-image]')?.addEventListener('click', () => saveTicketAsImage($('.modern-ticket'), booking.booking_number));
    $('[data-ticket-review]')?.addEventListener('click', () => showBookingDetail(Number(booking.id)));
  }
  async function showCustomerProfile() {
    if (!isCustomerUser()) return openAuth('login');
    try {
      const data = await api('auth/me/customer-profile');
      const profile = data.profile || {};
      const phone = profile.phone || state.user?.phone || '';
      const fullName = profile.full_name_ar || state.user?.full_name || '';
      root.innerHTML = `${customerHeader()}<main class="results-wrap profile-page"><div class="page-heading"><div><span class="eyebrow">حسابي</span><h1>بياناتي</h1><p class="muted">احفظ بيانات المسافر مرة واحدة، وسيتم اقتراحها تلقائيًا في حجوزاتك القادمة.</p></div><button class="btn btn-outline btn-sm" data-action="home"><i class="bi bi-house"></i> الرئيسية</button></div><section class="card customer-profile-card"><div class="profile-page-head"><div class="profile-page-avatar">${state.user?.profile_image_path ? `<img src="${mediaPath(state.user.profile_image_path)}" alt="صورة ${esc(fullName)}">` : `<i class="bi bi-person-circle"></i>`}</div><div><h2>الملف الشخصي للمسافر</h2><p class="muted">يمكنك تعديل البيانات في أي وقت قبل الحجز التالي.</p></div></div><form id="customer-profile-form" class="form-grid" novalidate><div class="field wide"><label>صورة الحساب</label><input name="profile_image" type="file" accept="image/jpeg,image/png,image/webp"><small class="muted">اختياري — PNG أو JPG أو WEBP، بحد أقصى 2MB.</small></div><div class="field wide"><label>الاسم الكامل</label><input name="full_name_ar" value="${esc(fullName)}" autocomplete="name" required></div><div class="field"><label>البريد الإلكتروني</label><input name="email" type="email" value="${esc(state.user?.email || '')}" autocomplete="email" required></div><div class="field"><label>رقم الهاتف</label><input name="account_phone" type="tel" value="${esc(state.user?.phone || '')}" autocomplete="tel" required></div><div class="field"><label>رمز الدولة</label><select name="phone_country_code" required><option value="+967" ${String(profile.phone_country_code || '+967') === '+967' ? 'selected' : ''}>اليمن +967</option><option value="+966" ${String(profile.phone_country_code) === '+966' ? 'selected' : ''}>السعودية +966</option><option value="+971" ${String(profile.phone_country_code) === '+971' ? 'selected' : ''}>الإمارات +971</option><option value="+20" ${String(profile.phone_country_code) === '+20' ? 'selected' : ''}>مصر +20</option><option value="+90" ${String(profile.phone_country_code) === '+90' ? 'selected' : ''}>تركيا +90</option></select></div><div class="field"><label>هاتف المسافر</label><input name="phone" type="tel" value="${esc(phone)}" autocomplete="tel-national" required></div><div class="field"><label>الجنس</label><select name="gender" required><option value="">اختر الجنس</option><option value="male" ${profile.gender === 'male' ? 'selected' : ''}>ذكر</option><option value="female" ${profile.gender === 'female' ? 'selected' : ''}>أنثى</option></select></div><div class="field"><label>رقم الجواز</label><input name="passport_number" value="${esc(profile.passport_number || '')}" required></div><div class="field"><label>تاريخ الميلاد</label><input name="birth_date" type="date" value="${esc(profile.birth_date || '')}" required></div><div class="field"><label>مكان الميلاد</label><input name="birth_place" value="${esc(profile.birth_place || '')}" required></div><div class="field"><label>تاريخ إصدار الجواز</label><input name="passport_issue_date" type="date" value="${esc(profile.passport_issue_date || '')}" required></div><div class="field wide"><label>مكان إصدار الجواز</label><input name="passport_issue_place" value="${esc(profile.passport_issue_place || '')}" required></div><div class="field wide"><div class="modal-actions"><button class="btn btn-primary" type="submit"><i class="bi bi-check2-circle"></i> حفظ بياناتي</button><button class="btn btn-outline" type="button" data-action="customer-bookings">حجوزاتي</button></div></div></form></section></main>`;
    window.RihlaPublicTemplate?.bindChrome?.(publicTemplateContext());
    $('[data-action="home"]')?.addEventListener('click', renderCustomerHome);
    $('[data-action="customer-bookings"]')?.addEventListener('click', showCustomerBookings);
    const form = $('#customer-profile-form');
    form?.addEventListener('submit', async (event) => {
      event.preventDefault();
      if (form.dataset.submitting === '1') return;
      const submit = form.querySelector('button[type="submit"]');
      const values = Object.fromEntries(new FormData(form));
      const profilePayload = { full_name_ar: values.full_name_ar, gender: values.gender, phone_country_code: values.phone_country_code, phone: values.phone, passport_number: values.passport_number, birth_date: values.birth_date, birth_place: values.birth_place, passport_issue_date: values.passport_issue_date, passport_issue_place: values.passport_issue_place };
      form.dataset.submitting = '1'; if (submit) { submit.disabled = true; submit.textContent = 'جارٍ حفظ البيانات…'; }
      try {
        const account = await api('auth/me', { method: 'PUT', body: JSON.stringify({ full_name: values.full_name_ar, email: values.email, phone: values.account_phone }) });
        const saved = await api('auth/me/customer-profile', { method: 'PUT', body: JSON.stringify(profilePayload) });
        state.user = account.user || state.user; state.customerProfile = saved.profile || profilePayload; state.customerProfileLoaded = true;
        const image = form.querySelector('[name="profile_image"]')?.files?.[0];
        if (image) { const media = await uploadMedia('auth/me/profile-image', 'profile', image); if (media?.profile_image_path) state.user.profile_image_path = media.profile_image_path; }
        showToast('تم حفظ بياناتي بنجاح، وستظهر تلقائيًا في الحجز القادم.', 'success'); showCustomerProfile();
      } catch (error) { showToast(error.message, 'error'); form.dataset.submitting = ''; if (submit) { submit.disabled = false; submit.innerHTML = '<i class="bi bi-check2-circle"></i> حفظ بياناتي'; } }
    });
    } catch (error) { showToast(error.message, 'error'); }
  }

  async function showCustomerBookings() { clearBookingCheckpoint(); if (!state.user) return openAuth('login'); try { const { items } = await api('bookings'); const header = window.RihlaPublicTemplate?.header ? window.RihlaPublicTemplate.header(publicTemplateContext(), 'bookings') : customerHeader(); root.innerHTML = `<div class="rihla-public">${header}<main class="results-section bookings-page"><div class="page-heading"><div><span class="eyebrow"><i class="bi bi-ticket-perforated"></i> متابعة الرحلات</span><h1>حجوزاتي</h1><p class="muted">تابع الحالة والتذاكر من حسابك.</p></div><button class="btn public-outline btn-sm" data-action="home"><i class="bi bi-house-door"></i> العودة للرئيسية</button></div><section class="panel bookings-list-panel"><div class="table-scroll"><table class="data-table"><thead><tr><th>رقم الحجز</th><th>الرحلة</th><th>التاريخ</th><th>الإجمالي</th><th>الحالة</th><th></th></tr></thead><tbody>${items.length?items.map((item)=>`<tr><td>${esc(item.booking_number)}</td><td>${esc(item.trip_number)}</td><td>${dateTime(item.departure_at)}</td><td>${money(item.total_amount,item.currency_symbol)}</td><td>${status(item.status)}</td><td><button class="btn ${['confirmed','completed'].includes(String(item.status)) ? 'btn-primary' : 'public-outline'} btn-sm" data-booking-detail="${item.id}">${['confirmed','completed'].includes(String(item.status)) ? '<i class="bi bi-ticket-perforated"></i> عرض التذكرة' : 'عرض التفاصيل'}</button></td></tr>`).join(''):`<tr><td colspan="6">${empty('لا توجد حجوزات بعد.')}</td></tr>`}</tbody></table></div></section></main></div>`; window.RihlaPublicTemplate?.bindChrome?.(publicTemplateContext()); $('[data-action="home"]')?.addEventListener('click', renderCustomerHome); $$('[data-booking-detail]').forEach((button)=>button.addEventListener('click',()=>showCustomerBookingView(Number(button.dataset.bookingDetail)))); } catch(error){showToast(error.message,'error');} }
  async function showCustomerBookingView(id) { try { const { booking } = await api(`bookings/${id}`); if (['confirmed', 'completed'].includes(String(booking.status)) && Array.isArray(booking.tickets) && booking.tickets.length) { return renderBookingSuccess(booking, false); } return showBookingDetail(id); } catch (error) { showToast(error.message, 'error'); } }
  async function showBookingDetail(id) { try { const { booking } = await api(`bookings/${id}`); const whatsappLink = role === 'admin' ? whatsappBookingHref(booking) : ''; const canReview = String(booking.status) === 'completed' && !Number(booking.review_submitted) && booking.departure_at && new Date(String(booking.departure_at).replace(' ','T')) < new Date(); const canReceivePayment = role === 'admin' && state.user?.permissions?.includes('receive_payment') && !['paid','refunded'].includes(String(booking.payment_status)) && ['agent','company','bank_transfer'].includes(String(booking.payment_channel)); const segment=booking.segments?.[0]||{}; const routeName=`${segment.origin_name_ar||'مدينة الانطلاق'} ← ${segment.destination_name_ar||'الوجهة'}`; const stationMarkup = stationLocationMarkup(segment); const layer = modal(`<h2>تفاصيل الحجز ${esc(booking.booking_number)}</h2><p>${status(booking.status)}</p>${booking.cancellation_reason ? `<div class="booking-cancellation-reason"><i class="bi bi-exclamation-circle"></i><span><b>سبب الإلغاء أو الرفض:</b> ${esc(booking.cancellation_reason)}</span></div>` : ''}<div class="booking-detail-route"><strong>${esc(routeName)}</strong><span>${esc(booking.trip_number||'—')} · ${esc(booking.company_name||'—')}</span></div>${stationMarkup}${booking.customer_name?`<div class="booking-customer-card"><span>العميل الذي أجرى الحجز</span><strong>${esc(booking.customer_name)}</strong><small>${esc(booking.customer_email||'')}${booking.customer_phone?` · ${esc(booking.customer_phone)}`:''}</small></div>`:''}<div class="booking-detail-grid"><div><span>موعد المغادرة</span><strong>${dateTime(booking.departure_at)}</strong></div><div><span>موعد الوصول</span><strong>${dateTime(booking.arrival_at)}</strong></div><div><span>مصدر الحجز</span><strong>${esc(booking.source || '—')}</strong></div><div><span>حالة الدفع</span><strong>${esc(paymentLabel(booking.payment_status, booking.payment_channel))}</strong></div><div><span>طريقة الدفع</span><strong>${esc(({agent:'الدفع عند الوكيل',company:'الدفع في الشركة',bank_transfer:'تحويل بنكي'})[booking.payment_channel] || '—')}</strong></div>${booking.payment_bank_name ? `<div><span>حساب التحويل</span><strong>${esc(booking.payment_bank_name)} · ${esc(booking.payment_bank_account || '')}</strong></div>` : ''}<div><span>المهلة</span><strong>${dateTime(booking.held_until)}</strong></div><div><span>تاريخ الإنشاء</span><strong>${dateTime(booking.created_at)}</strong></div></div><div class="panel booking-passengers-panel" style="margin-top:14px"><div class="panel-head"><h3>بيانات المسافرين</h3><span class="status active">${booking.passengers.length} مسافر</span></div><div class="panel-body">${booking.passengers.map(p=>`<article class="booking-passenger-detail"><div class="booking-passenger-main"><strong>${esc(p.full_name_ar)}</strong><b>المقعد ${esc(p.seat_code)}</b></div><div class="booking-passenger-fields"><span>الجنس: ${esc(p.gender || '—')}</span><span>الهاتف: ${esc([p.phone_country_code,p.phone].filter(Boolean).join(' ') || '—')}</span><span>الجواز: ${esc(p.passport_number || '—')}</span><span>الميلاد: ${esc([p.birth_date,p.birth_place].filter(Boolean).join(' · ') || '—')}</span><span>إصدار الجواز: ${esc([p.passport_issue_date,p.passport_issue_place].filter(Boolean).join(' · ') || '—')}</span></div></article>`).join('') || empty('لا توجد بيانات مسافرين.') }<div class="summary-total">الإجمالي: ${money(booking.total_amount,booking.currency_symbol)}</div></div></div>${role === 'admin' && booking.status === 'pending' ? `<div class="modal-actions booking-admin-actions"><button class="btn btn-primary" type="button" data-detail-confirm="${booking.id}">تأكيد المسافر وإصدار التذاكر</button><button class="btn btn-danger-outline" type="button" data-detail-reject="${booking.id}">إلغاء الحجز</button>${whatsappLink ? `<a class="btn btn-whatsapp" href="${whatsappLink}" target="_blank" rel="noopener noreferrer"><i class="bi bi-whatsapp"></i> تواصل مع العميل واتساب</a>` : ''}${canReceivePayment ? `<button class="btn btn-outline" type="button" data-detail-payment="${booking.id}">تأكيد استلام الدفع</button>` : ''}</div>` : role === 'admin' && canReceivePayment ? `<div class="modal-actions booking-admin-actions">${whatsappLink ? `<a class="btn btn-whatsapp" href="${whatsappLink}" target="_blank" rel="noopener noreferrer"><i class="bi bi-whatsapp"></i> تواصل مع العميل واتساب</a>` : ''}<button class="btn btn-outline" type="button" data-detail-payment="${booking.id}">تأكيد استلام الدفع</button></div>` : role === 'admin' && whatsappLink ? `<div class="modal-actions booking-admin-actions"><a class="btn btn-whatsapp" href="${whatsappLink}" target="_blank" rel="noopener noreferrer"><i class="bi bi-whatsapp"></i> تواصل مع العميل واتساب</a></div>` : role === 'customer' && booking.status === 'pending' ? `<div class="modal-actions"><button class="btn btn-danger-outline" type="button" data-cancel-booking="${booking.id}">إلغاء الحجز</button></div>` : ''}${canReview?`<form class="review-form" data-review-form="${booking.id}"><h3>قيّم تجربتك</h3><p class="muted">تظهر التقييمات والتعليق للمخولين في لوحة التحكم، وتساعدنا على تحسين الخدمة.</p><div class="review-rating-grid"><div class="field"><label>تقييم الرحلة</label><select name="trip_rating" required><option value="">اختر من 1 إلى 5</option><option value="5">★★★★★ ممتاز</option><option value="4">★★★★ جيد جدًا</option><option value="3">★★★ جيد</option><option value="2">★★ يحتاج تحسين</option><option value="1">★ ضعيف</option></select></div><div class="field"><label>تقييم الشركة</label><select name="company_rating" required><option value="">اختر من 1 إلى 5</option><option value="5">★★★★★ ممتاز</option><option value="4">★★★★ جيد جدًا</option><option value="3">★★★ جيد</option><option value="2">★★ يحتاج تحسين</option><option value="1">★ ضعيف</option></select></div>${booking.agent_id ? `<div class="field"><label>تقييم الوكيل</label><select name="agent_rating" required><option value="">اختر من 1 إلى 5</option><option value="5">★★★★★ ممتاز</option><option value="4">★★★★ جيد جدًا</option><option value="3">★★★ جيد</option><option value="2">★★ يحتاج تحسين</option><option value="1">★ ضعيف</option></select></div>` : ''}</div><label class="checkbox-line"><input type="checkbox" name="recommendation" value="1" checked> أوصي بهذه الرحلة</label><div class="field"><label>تعليقك</label><textarea name="comment" maxlength="1000" rows="3" placeholder="اكتب تعليقك عن الرحلة والشركة والوكيل (اختياري)"></textarea></div><button class="btn btn-primary" type="submit">إرسال التقييم</button></form>`:''}`); $('[data-cancel-booking]', layer)?.addEventListener('click',()=>cancelBooking(id)); $('[data-detail-confirm]', layer)?.addEventListener('click',()=>confirmBooking(id,()=>{closeModal();loadDashboardPage(state.dashboardPage || 'bookings');})); $('[data-detail-payment]', layer)?.addEventListener('click',()=>receivePayment(id,()=>{closeModal();loadDashboardPage(state.dashboardPage || 'bookings');})); $('[data-detail-reject]', layer)?.addEventListener('click',()=>rejectBooking(id,()=>{closeModal();loadDashboardPage(state.dashboardPage || 'bookings');})); $('[data-review-form]',layer)?.addEventListener('submit',async event=>{event.preventDefault();try{const values=Object.fromEntries(new FormData(event.currentTarget));values.recommendation=event.currentTarget.querySelector('[name="recommendation"]').checked;await api(`bookings/${id}/review`,{method:'POST',body:JSON.stringify(values)});showToast('تم حفظ تقييمك.','success');event.currentTarget.innerHTML='<p class="status active">تم إرسال تقييمك بنجاح.</p>';}catch(error){showToast(error.message,'error');}}); } catch(error){showToast(error.message,'error');} }
  async function cancelBooking(id){ try{await api(`bookings/${id}/cancel`,{method:'POST',body:JSON.stringify({reason:'تم الإلغاء من حساب العميل.'})});closeModal();showToast('تم إلغاء الحجز.','success');showCustomerBookings();}catch(error){showToast(error.message,'error');} }

  function ensureMinimalAuthStyle() {
    if ($('#auth-minimal-style')) return;
    const style = document.createElement('style');
    style.id = 'auth-minimal-style';
    style.textContent = `.auth-backdrop{position:fixed!important;inset:0!important;z-index:120!important;display:grid!important;place-items:center!important;padding:18px!important}.auth-backdrop .auth-modal{position:relative!important;width:min(760px,100%)!important;max-height:calc(100dvh - 24px)!important;overflow:auto!important}.auth-backdrop .auth-content{position:relative!important;padding:28px 30px 24px!important}.auth-backdrop .close{position:absolute;z-index:3;left:18px;top:18px;cursor:pointer}.auth-backdrop .auth-eyebrow{display:inline-flex;margin-top:3px;font-size:.73rem;font-weight:800}.auth-backdrop .auth-content h2{margin:10px 0 7px;font-size:1.62rem;font-weight:800}.auth-backdrop .auth-description{margin:0;padding-bottom:12px;border-bottom:1px solid var(--apple-border,rgba(15,23,42,.08));font-size:.89rem;line-height:1.75}.auth-backdrop .auth-form-feedback{margin-top:16px;padding:11px 13px;border:1px solid rgba(255,59,48,.3);border-radius:14px;background:rgba(255,59,48,.1);color:var(--apple-red,#d70015);font-size:.8rem;font-weight:700;line-height:1.7}.auth-backdrop .auth-form-feedback[data-state="success"]{border-color:rgba(52,199,89,.35);background:rgba(52,199,89,.12);color:var(--apple-green,#248a3d)}.auth-backdrop .auth-form{display:grid;gap:11px;margin-top:12px}.auth-backdrop .field label{display:block;margin:0 0 7px;font-size:.82rem;font-weight:700}.auth-backdrop .auth-input-wrap{position:relative}.auth-backdrop .auth-input-wrap input{padding-right:42px!important}.auth-backdrop .auth-input-wrap #auth-password{padding-left:64px!important}.auth-backdrop .auth-input-icon{position:absolute;right:14px;top:50%;transform:translateY(-50%);color:var(--apple-blue,#007aff);pointer-events:none}.auth-backdrop .auth-password-toggle{position:absolute;left:9px;top:50%;transform:translateY(-50%);border:0;padding:5px 10px;font:inherit;font-size:.73rem;font-weight:700;cursor:pointer}.auth-backdrop .auth-field-note{margin:7px 0 0;font-size:.72rem;font-weight:600}.auth-backdrop .auth-registration-grid{display:grid;grid-template-columns:1fr 1fr;gap:10px}.auth-backdrop .auth-registration-grid>.field:first-child,.auth-backdrop .auth-registration-grid>.field:nth-child(2){grid-column:1/-1}.auth-backdrop .auth-submit{display:block;margin-top:5px}.auth-backdrop .auth-submit .btn{width:100%;min-height:46px}.auth-backdrop .modal-switch{margin:12px 0 0;text-align:center;font-size:.84rem}.auth-backdrop .linkish{border:0;background:transparent;color:var(--apple-blue,#007aff);font:inherit;font-weight:700;cursor:pointer;text-decoration:none}@media (max-width:700px){.auth-backdrop{padding:12px!important}.auth-backdrop .auth-modal{width:min(480px,100%)!important}.auth-backdrop .auth-visual{display:none!important}.auth-backdrop .auth-shell{display:block;min-height:0}.auth-backdrop .auth-content{padding:24px 18px 20px!important}.auth-backdrop .auth-content h2{font-size:1.32rem}.auth-backdrop .auth-registration-grid{grid-template-columns:1fr;gap:9px}.auth-backdrop .auth-registration-grid>.field:first-child,.auth-backdrop .auth-registration-grid>.field:nth-child(2){grid-column:auto}.auth-backdrop .close{left:14px;top:14px}}`;
    document.head.append(style);
    const otpStyle=document.createElement('style');otpStyle.id='otp-ui-style';otpStyle.textContent='.otp-countdown{padding:10px 12px;border-radius:12px;background:rgba(0,122,255,.12);color:var(--apple-blue,#007aff);text-align:center;font-size:.8rem;font-weight:800}.otp-resend-area{display:grid;gap:12px;margin-top:2px}.otp-channel-switch{margin:0}.otp-channel-switch label{margin-top:0}.otp-channel-grid{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:10px}.otp-channel-card{display:flex;align-items:center;gap:10px;padding:13px;border:1px solid var(--apple-border,#dce6ef);border-radius:14px;background:var(--apple-glass-subtle,#fff);cursor:pointer}.otp-channel-card input{accent-color:var(--apple-blue,#007aff)}.otp-channel-card span{display:grid;gap:2px}.otp-channel-card i{color:var(--apple-blue,#007aff);font-size:1.1rem}.otp-channel-card small{color:var(--apple-text-muted,#8090a0);font-size:.68rem}@media(max-width:620px){.otp-channel-grid{grid-template-columns:1fr}.otp-channel-card{padding:11px}}';document.head.append(otpStyle);const authExtraStyle=document.createElement('style');authExtraStyle.id='auth-extra-style';authExtraStyle.textContent='.auth-strength{display:grid;grid-template-columns:repeat(4,1fr);gap:5px;margin:9px 0 0}.auth-strength span{height:5px;border-radius:99px;background:rgba(120,120,128,.2);transition:background .2s ease}.auth-strength[data-score="1"] span:nth-child(-n+1){background:var(--apple-red-vivid,#ff3b30)}.auth-strength[data-score="2"] span:nth-child(-n+2){background:var(--apple-orange-vivid,#ff9f0a)}.auth-strength[data-score="3"] span:nth-child(-n+3){background:var(--apple-green-vivid,#34c759)}.auth-strength[data-score="4"] span{background:var(--apple-green,#248a3d)}.auth-backdrop .auth-input-wrap #auth-confirm-password{padding-left:64px!important}';document.head.append(authExtraStyle);
  }
  function otpChannelLabel(channel){return ({whatsapp:'واتساب',sms:'رسالة نصية',email:'البريد الإلكتروني'})[String(channel||'')]||String(channel||'');}
  function otpDestinationText(channel,destination){return channel==='email'?`تم إرسال الرمز إلى ${destination||'بريدك الإلكتروني'}.`:`تم إرسال الرمز عبر ${otpChannelLabel(channel)} إلى ${destination||'رقمك المسجل'}.`;}
  function showOtpVerification(backdrop, challenge, mode, image=null){
    const content=backdrop.querySelector('.auth-content'); const feedback=backdrop.querySelector('[data-auth-feedback]'); const challengeId=String(challenge.challenge_id||''); const expiresAt=Date.parse(String(challenge.expires_at||'').replace(' ','T'))||Date.now()+300000; const resendAfter=Number(challenge.resend_after_seconds||60); const originalForm=backdrop.querySelector('#auth-form'); const payload=originalForm?Object.fromEntries([...new FormData(originalForm).entries()].filter(([key])=>key!=='profile_image')):{};
    const available=Array.isArray(challenge.available_channels)?challenge.available_channels:[]; const channel=String(challenge.channel||'');
    content.innerHTML=`<span class="auth-eyebrow">التحقق بخطوتين</span><h2>أدخل رمز التحقق</h2><p class="auth-description">${esc(otpDestinationText(channel,String(challenge.destination||'')))} أدخل الرمز المكون من 6 أرقام لإكمال العملية.</p><div class="auth-form-feedback" data-auth-feedback role="alert" aria-live="polite">${esc(otpDestinationText(channel,String(challenge.destination||'')))}</div><form class="auth-form otp-verify-form" novalidate><div class="field"><label>رمز التحقق</label><input name="code" inputmode="numeric" autocomplete="one-time-code" pattern="[0-9]{4,8}" maxlength="8" placeholder="••••••" dir="ltr" required autofocus><small class="auth-field-note">لا تشارك هذا الرمز مع أي شخص.</small></div><div class="otp-countdown" data-otp-countdown></div><div class="modal-actions auth-submit"><button type="submit" class="btn btn-primary">تحقق</button></div></form><div class="otp-resend-area"><button type="button" class="linkish" data-otp-resend disabled>إعادة إرسال الرمز</button>${available.length>1?`<div class="field otp-channel-switch"><label>إرسال الرمز عبر طريقة أخرى</label><select data-otp-channel>${available.map(item=>`<option value="${esc(item.channel)}" ${String(item.channel)===channel?'selected':''}>${esc(item.label||otpChannelLabel(item.channel))}</option>`).join('')}</select></div>`:''}</div><p class="modal-switch"><button class="linkish" type="button" data-otp-back>العودة إلى البيانات</button></p>`;
    if(feedback)feedback.hidden=true;
    const form=content.querySelector('.otp-verify-form'); const input=form?.querySelector('[name="code"]'); const countdown=content.querySelector('[data-otp-countdown]'); const resend=content.querySelector('[data-otp-resend]'); let expiresTimer=null; let resendTimer=null;
    const setMessage=(message,type='error')=>{const node=content.querySelector('[data-auth-feedback]');if(node){node.hidden=!message;node.dataset.state=type;node.textContent=message||'';}};
    const tick=()=>{const remaining=Math.max(0,Math.ceil((expiresAt-Date.now())/1000));if(countdown)countdown.textContent=remaining?`صلاحية الرمز تنتهي خلال ${Math.floor(remaining/60)}:${String(remaining%60).padStart(2,'0')}`:'انتهت صلاحية رمز التحقق، اطلب رمزًا جديدًا.';if(remaining<1&&expiresTimer){clearInterval(expiresTimer);expiresTimer=null;}}; tick(); expiresTimer=setInterval(tick,1000);
    let resendAt=Date.now()+resendAfter*1000; const tickResend=()=>{const remaining=Math.max(0,Math.ceil((resendAt-Date.now())/1000));if(resend){resend.disabled=remaining>0;resend.textContent=remaining?`إعادة الإرسال بعد ${remaining} ثانية`:'إعادة إرسال الرمز';}if(remaining<1&&resendTimer){clearInterval(resendTimer);resendTimer=null;}};tickResend();resendTimer=setInterval(tickResend,1000);
    const cleanup=()=>{if(expiresTimer)clearInterval(expiresTimer);if(resendTimer)clearInterval(resendTimer);};
    content.querySelector('[data-otp-back]')?.addEventListener('click',()=>{cleanup();openAuth(mode, payload.email||payload.identifier||'');});
    content.querySelector('[data-otp-channel]')?.addEventListener('change',async(event)=>{const selected=String(event.currentTarget.value||'');if(!selected||selected===channel)return;event.currentTarget.disabled=true;try{const requestData={...payload,channel:selected};if(mode==='login')requestData.identifier=payload.identifier||payload.email;const requestRoute=mode==='login'?'auth/otp/login/request':'auth/otp/registration/request';const next=await api(requestRoute,{method:'POST',body:JSON.stringify(requestData)});cleanup();showOtpVerification(backdrop,next,mode,image);}catch(error){event.currentTarget.disabled=false;setMessage(error.message||'تعذر تغيير قناة الإرسال.','error');}});
    resend?.addEventListener('click',async()=>{if(resend.disabled)return;resend.disabled=true;try{const selected=content.querySelector('[data-otp-channel]')?.value||channel;const data=await api('auth/otp/resend',{method:'POST',body:JSON.stringify({challenge_id:challengeId,channel:selected})});resendAt=Date.now()+Number(data.resend_after_seconds||resendAfter)*1000;tickResend();setMessage('تمت إعادة إرسال رمز التحقق.','success');}catch(error){setMessage(error.message||'تعذر إعادة إرسال الرمز.','error');resendAt=Date.now()+30000;tickResend();}});
    form?.addEventListener('submit',async(event)=>{event.preventDefault();const submit=form.querySelector('button[type="submit"]');const code=String(new FormData(form).get('code')||'').trim();if(!/^[0-9]{4,8}$/.test(code)){setMessage('أدخل رمز التحقق المكون من أرقام.');return;}if(submit){submit.disabled=true;submit.textContent='جارٍ التحقق…';}try{const response=await api('auth/otp/verify',{method:'POST',body:JSON.stringify({challenge_id:challengeId,code})});if(response.user){state.user=response.user;if(role==='customer')startCustomerNotificationPolling();if(image instanceof File&&image.size>0){const uploaded=await uploadMedia('auth/me/profile-image','profile',image);state.user.profile_image_path=uploaded.profile_image_path;}cleanup();closeModal();if(mode==='login')showLoginWelcome();else showToast('تم إنشاء الحساب والتحقق من رقمك بنجاح.','success');if(role==='customer'){state.trip?(state.pendingPassengerValues?renderPassengerForm():renderSeatSelection()):renderCustomerHome();}else renderDashboard();}else{setMessage('تم التحقق بنجاح.','success');}}catch(error){setMessage(error.message||'رمز التحقق غير صحيح.','error');if(submit){submit.disabled=false;submit.textContent='تحقق';}}});
    input?.focus();
  }
  async function submitAuthWithOtp(form,backdrop,mode){
    const feedback=backdrop.querySelector('[data-auth-feedback]'); const submit=form.querySelector('button[type="submit"]'); const setFeedback=(message,type='error')=>{if(feedback){feedback.hidden=!message;feedback.dataset.state=type;feedback.textContent=message||'';}}; const formData=new FormData(form); const image=formData.get('profile_image'); const data=Object.fromEntries([...formData.entries()].filter(([key])=>key!=='profile_image'));
    if(submit){submit.disabled=true;submit.dataset.defaultLabel=submit.textContent;submit.textContent=mode==='login'?'جارٍ إرسال رمز التحقق…':'جارٍ تجهيز التحقق…';} setFeedback('');
    try{
      // دع الخادم يفحص كلمة المرور والجهاز أولاً. الجهاز الموثق يدخل مباشرة،
      // والجهاز الجديد فقط ينتقل إلى طلب OTP بعد نجاح كلمة المرور.
      if(mode==='login'){
        const loginResponse=await api('auth/login',{method:'POST',body:JSON.stringify(data)});
        if(!loginResponse.otp_required){state.user=loginResponse.user;if(role==='customer')startCustomerNotificationPolling();closeModal();showLoginWelcome();if(role==='customer'){state.trip?(state.pendingPassengerValues?renderPassengerForm():renderSeatSelection()):renderCustomerHome();}else renderDashboard();return;}
      } else {
        const otpEnabled=(await api('auth/otp/channels')).settings?.enabled===1;
        if(!otpEnabled){const response=await api('auth/register',{method:'POST',body:JSON.stringify(data)});state.user=response.user;if(role==='customer')startCustomerNotificationPolling();if(image instanceof File&&image.size>0){const uploaded=await uploadMedia('auth/me/profile-image','profile',image);state.user.profile_image_path=uploaded.profile_image_path;}closeModal();showToast('تم إنشاء الحساب بنجاح.','success');if(role==='customer'){state.trip?(state.pendingPassengerValues?renderPassengerForm():renderSeatSelection()):renderCustomerHome();}else renderDashboard();return;}
      }
      const requestRoute=mode==='login'?'auth/otp/login/request':'auth/otp/registration/request'; const requestData={...data}; if(mode==='login')requestData.identifier=data.email; const response=await api(requestRoute,{method:'POST',body:JSON.stringify(requestData)}); showOtpVerification(backdrop,response,mode,image);
    }catch(error){if(error.code==='DUPLICATE_ACCOUNT'){setFeedback('البريد الإلكتروني أو رقم الهاتف مستخدم في حساب آخر. استخدم بيانات مختلفة أو سجّل الدخول بالحساب المرتبط.','error');closeModal();showExistingAccountDialog('البيانات المدخلة');}else{setFeedback(error.message||'تعذر بدء التحقق.','error');showToast(error.message||'تعذر بدء التحقق.','error');}if(submit){submit.disabled=false;submit.textContent=submit.dataset.defaultLabel||'متابعة';}}
  }

  function passwordPolicyError(password, code, minLength){
    const value=String(password||''); const len=Array.from(value).length;
    if(code==='numeric') return /^\d+$/.test(value)?'':'كلمة المرور يجب أن تكون أرقامًا فقط.';
    if(code==='optional') return len>0?'':'اكتب كلمة المرور.';
    if(code==='normal'){ const min=minLength>0?minLength:8; return len<min?`كلمة المرور يجب أن تكون ${min} أحرف أو أكثر.`:''; }
    if(code==='complex'){ const min=minLength>0?minLength:12; if(len<min) return `كلمة المرور يجب أن تكون ${min} حرفًا على الأقل.`; return (/[a-z]/.test(value)&&/[A-Z]/.test(value)&&/\d/.test(value)&&/[^A-Za-z\d]/.test(value))?'':'كلمة المرور يجب أن تحتوي حرفًا كبيرًا وصغيرًا ورقمًا ورمزًا.'; }
    const min=minLength>0?minLength:10; if(len<min) return `كلمة المرور يجب أن تكون ${min} أحرف أو أكثر.`; return (/[A-Za-z]/.test(value)&&/\d/.test(value))?'':'كلمة المرور يجب أن تحتوي حروفًا وأرقامًا.';
  }
  function passwordPolicyHint(code, minLength){
    if(code==='numeric') return 'أرقام فقط بأي عدد من الخانات.';
    if(code==='optional') return 'أي كلمة مرور تُقبل: حروف أو أرقام أو رموز أو مزيج بينها، وبدون حد أدنى للطول.';
    if(code==='normal') return `${minLength>0?minLength:8} أحرف على الأقل.`;
    if(code==='complex') return `${minLength>0?minLength:12} حرفًا على الأقل مع حرف كبير وصغير ورقم ورمز.`;
    return `${minLength>0?minLength:10} أحرف على الأقل مع حروف وأرقام.`;
  }
  // تحميل مكتبة Google Identity Services مرة واحدة وإرجاع وعدٍ جاهز.
  let googleIdentityPromise = null;
  function ensureGoogleIdentityScript() {
    if (window.google?.accounts?.id) return Promise.resolve(true);
    if (!googleIdentityPromise) {
      googleIdentityPromise = new Promise((resolve) => {
        const script = document.createElement('script');
        script.src = 'https://accounts.google.com/gsi/client';
        script.async = true;
        script.defer = true;
        script.onload = () => resolve(Boolean(window.google?.accounts?.id));
        script.onerror = () => resolve(false);
        document.head.append(script);
      });
    }
    return googleIdentityPromise;
  }
  // زر الدخول/التسجيل عبر Google داخل نافذة المصادقة (يُبنى من إعدادات الخادم العامة).
  async function mountGoogleAuthButton(backdrop, mode) {
    const slot = $('#auth-google-slot', backdrop);
    if (!slot) return;
    let settings = {};
    try { settings = (await api('auth/google/settings')).settings || {}; } catch { return; }
    let loginMethods = {};
    try { loginMethods = (await api('settings/login-methods')).settings || {}; } catch {}
    const clientId = String(settings.web_client_id || '');
    const visibleInMode = mode === 'register' ? Number(settings.show_web_register) === 1 : Number(settings.show_web_login) === 1;
    if (Number(settings.enabled) !== 1 || Number(settings.show_web) !== 1 || !visibleInMode || clientId === '' || Number(loginMethods.google_login_enabled) !== 1) return;
    slot.hidden = false;
    const line = 'style="flex:1;height:1px;background:var(--apple-border,rgba(15,23,42,.12))"';
    slot.innerHTML = `<div style="display:flex;align-items:center;gap:12px;margin:16px 0 14px;color:var(--apple-text-muted,#8090a0);font-size:.76rem;font-weight:800"><span ${line}></span><span>أو</span><span ${line}></span></div><div id="auth-google-btn" style="display:flex;justify-content:center"></div>`;
    if (!(await ensureGoogleIdentityScript())) { slot.hidden = true; return; }
    const feedback = backdrop.querySelector('[data-auth-feedback]');
    const setFeedback = (text, type = 'error') => { if (feedback) { feedback.hidden = !text; feedback.dataset.state = type; feedback.textContent = text || ''; } };
    google.accounts.id.initialize({
      client_id: clientId,
      auto_select: false,
      cancel_on_tap_outside: true,
      callback: async (response) => {
        setFeedback('');
        try {
          const data = await api('auth/google/login', { method: 'POST', body: JSON.stringify({ id_token: response.credential, channel: 'web' }) });
          if (data.otp_required) { showOtpVerification(backdrop, data, mode, null); return; }
          state.user = data.user;
          if (role === 'customer') startCustomerNotificationPolling();
          closeModal(); showLoginWelcome();
          if (role === 'customer') { state.trip ? (state.pendingPassengerValues ? renderPassengerForm() : renderSeatSelection()) : renderCustomerHome(); } else renderDashboard();
        } catch (error) { setFeedback(error.message || 'تعذّر تسجيل الدخول باستخدام Google.'); }
      }
    });
    const container = $('#auth-google-btn', backdrop);
    google.accounts.id.renderButton(container, { type: 'standard', theme: 'outline', size: 'large', shape: 'pill', text: 'continue_with', logo_alignment: 'center', locale: String(document.documentElement.lang || 'ar'), width: Math.min(360, Math.max(240, container?.clientWidth || 300)) });
  }
  // أنماط خيارات طريقة إنشاء الحساب داخل نافذة المصادقة.
  function ensureAuthMethodStyle() {
    if ($('#auth-method-style')) return;
    const style = document.createElement('style');
    style.id = 'auth-method-style';
    style.textContent = `.auth-backdrop .auth-method-list{display:grid;gap:11px;margin-top:14px}.auth-backdrop .auth-method-card{display:flex;align-items:center;gap:13px;width:100%;padding:15px 16px;border:1px solid var(--apple-border,rgba(15,23,42,.12));border-radius:16px;background:var(--apple-glass-subtle,#fff);text-align:right;cursor:pointer;font:inherit;transition:border-color .18s ease,box-shadow .18s ease,transform .18s ease}.auth-backdrop .auth-method-card:hover{border-color:var(--apple-blue,#007aff);box-shadow:0 8px 22px rgba(0,122,255,.14);transform:translateY(-1px)}.auth-backdrop .auth-method-card i{font-size:1.35rem;color:var(--apple-blue,#007aff)}.auth-backdrop .auth-method-card span{display:grid;gap:3px}.auth-backdrop .auth-method-card b{font-size:.94rem;font-weight:800}.auth-backdrop .auth-method-card small{color:var(--apple-text-muted,#8090a0);font-size:.74rem;line-height:1.6}.auth-backdrop .auth-verified-note{margin:0 0 4px;font-size:.78rem;font-weight:700;color:var(--apple-green,#248a3d)}`;
    document.head.append(style);
  }
  // تدفق إنشاء حساب جديد متدرّج: اختيار الطريقة ← إثبات ملكية البريد/الهاتف ← استكمال بقية البيانات.
  async function openRegisterAuth(hint = '') {
    ensureMinimalAuthStyle();
    ensureAuthMethodStyle();
    if (!document.getElementById('auth-brand-style')) { const style = document.createElement('style'); style.id = 'auth-brand-style'; style.textContent = `.auth-backdrop .auth-content:before{content:var(--auth-brand-mark,'🚌')!important;background-image:var(--auth-brand-image,none);background-position:center;background-repeat:no-repeat;background-size:contain}.auth-backdrop .auth-content:after{content:var(--auth-brand-name,'منصة الحجوزات')!important}`; document.head.append(style); }
    try { await preloadPublic(); } catch {}
    let loginMethods = { email_login_enabled: 1, phone_login_enabled: 1, google_login_enabled: 0, default_method: 'email' };
    try { loginMethods = (await api('settings/login-methods')).settings || loginMethods; } catch {}
    let emailOn = Number(loginMethods.email_login_enabled) === 1;
    const phoneOn = Number(loginMethods.phone_login_enabled) === 1;
    const googleOn = Number(loginMethods.google_login_enabled) === 1;
    if (!emailOn && !phoneOn && !googleOn) emailOn = true;
    const authSettings = state.settings || { site_name_ar: 'هيّا نسافر', logo_path: '' };
    const authPolicyCode = String(authSettings.password_policy || 'medium');
    const authPolicyMin = Number(authSettings.password_min_length || 0);
    const authPolicyHintText = passwordPolicyHint(authPolicyCode, authPolicyMin);
    const authPasswordMinAttr = (authPolicyCode === 'numeric' || authPolicyCode === 'optional') ? '' : `minlength="${Math.max(8, authPolicyMin || 10)}"`;
    const authBrandName = String(authSettings.site_name_ar || 'هيّا نسافر');
    const authLogo = mediaPath(authSettings.logo_path);
    const backdrop = modal(`<div class="auth-shell" data-auth-mode="register"><aside class="auth-visual" aria-hidden="true"><div class="auth-visual-glow"></div><span class="auth-visual-mark">${authLogo ? `<img src="${authLogo}" alt="${esc(authBrandName)}">` : '🚌'}</span><span class="auth-visual-kicker">رحلتك تبدأ من هنا</span><h2>حجوزاتك بوضوح، من أول بحث إلى آخر تذكرة.</h2><p>أنشئ حسابك في خطوات سريعة وتابع رحلاتك من مكان واحد.</p><div class="auth-benefits"><span>✓ حجز آمن</span><span>✓ تأكيد واضح</span><span>✓ تذاكرك دائمًا قريبة</span></div></aside><div class="auth-content"></div></div>`, 'auth-modal');
    backdrop.classList.add('auth-backdrop'); backdrop.style.setProperty('--auth-brand-name', JSON.stringify(authBrandName)); backdrop.style.setProperty('--auth-brand-image', authLogo ? `url("${authLogo}")` : 'none'); backdrop.style.setProperty('--auth-brand-mark', authLogo ? "''" : "'🚌'");
    const content = $('.auth-content', backdrop);
    const setFeedback = (message, type = 'error') => { const node = content.querySelector('[data-auth-feedback]'); if (node) { node.hidden = !message; node.dataset.state = type; node.textContent = message || ''; } };
    const bindSwitch = () => content.querySelector('#auth-switch')?.addEventListener('click', () => { closeModal(); openAuth('login'); });
    const composePhone = (values) => { const countryCode = String(values.phone_country_code || '+967').replace(/[^\d+]/g, ''); const local = String(values.phone || '').replace(/\D/g, ''); if (!local) return ''; return local.startsWith(countryCode.replace(/\D/g, '')) ? `+${local}` : `${countryCode}${local}`; };
    const countriesAvailable = Array.isArray(state.countries) && state.countries.length > 0;

    function showMethods() {
      content.innerHTML = `<span class="auth-eyebrow">حساب عميل جديد</span><h2>أنشئ حسابك في دقائق</h2><p class="auth-description">${esc(hint || 'اختر الطريقة المناسبة لإنشاء حسابك، ثم أكمل بياناتك بعد التحقق.')}</p><div class="auth-form-feedback" data-auth-feedback role="alert" aria-live="polite" hidden></div><div class="auth-method-list">${googleOn ? `<button type="button" class="auth-method-card" data-auth-method="google"><i class="bi bi-google" aria-hidden="true"></i><span><b>المتابعة عبر Google</b><small>أنشئ حسابك بسرعة باستخدام حساب Google.</small></span></button>` : ''}${emailOn ? `<button type="button" class="auth-method-card" data-auth-method="email"><i class="bi bi-envelope-at" aria-hidden="true"></i><span><b>البريد الإلكتروني</b><small>نتحقق من بريدك ثم تُكمل بياناتك.</small></span></button>` : ''}${phoneOn ? `<button type="button" class="auth-method-card" data-auth-method="phone"><i class="bi bi-phone" aria-hidden="true"></i><span><b>رقم الهاتف</b><small>نتحقق من رقمك عبر رمز التحقق.</small></span></button>` : ''}</div><p class="modal-switch">لديك حساب بالفعل؟ <button class="linkish" id="auth-switch">سجّل الدخول</button></p>`;
      bindSwitch();
      content.querySelectorAll('[data-auth-method]').forEach((button) => button.addEventListener('click', () => { const method = button.dataset.authMethod; if (method === 'google') return showGoogle(); if (method === 'phone') return showPhoneIdentity(); return showEmailIdentity(); }));
    }

    function showEmailIdentity() {
      content.innerHTML = `<span class="auth-eyebrow">إنشاء حساب جديد</span><h2>أدخل بريدك الإلكتروني</h2><p class="auth-description">سنرسل رمز تحقق للتأكد من ملكية البريد، وبعد التحقق تُكمل بقية بياناتك.</p><div class="auth-form-feedback" data-auth-feedback role="alert" aria-live="polite" hidden></div><form class="auth-form" id="reg-identity-form"><div class="field"><label>البريد الإلكتروني</label><div class="auth-input-wrap"><span class="auth-input-icon" aria-hidden="true">✉</span><input name="email" type="email" autocomplete="email" placeholder="name@example.com" required autofocus></div></div><div class="modal-actions auth-submit"><button type="submit" class="btn btn-primary">إرسال رمز التحقق <span aria-hidden="true">←</span></button></div></form><p class="modal-switch"><button class="linkish" type="button" data-auth-back>العودة لطرق الإنشاء</button></p>`;
      content.querySelector('[data-auth-back]')?.addEventListener('click', showMethods);
      const form = content.querySelector('#reg-identity-form');
      form?.addEventListener('submit', async (event) => {
        event.preventDefault();
        const email = String(new FormData(form).get('email') || '').trim();
        if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) { setFeedback('تحقق من البريد الإلكتروني.'); form.querySelector('[name="email"]')?.focus(); return; }
        const submit = form.querySelector('button[type="submit"]'); if (submit) { submit.disabled = true; submit.textContent = 'جارٍ إرسال رمز التحقق…'; } setFeedback('');
        try {
          const challenge = await api('auth/registration/identity', { method: 'POST', body: JSON.stringify({ method: 'email', email }) });
          showRegistrationOtp(challenge, { method: 'email', email });
        } catch (error) {
          if (error.code === 'OTP_DISABLED') { return showDetails({ method: 'email', email }); }
          setFeedback(error.message || 'تعذر إرسال رمز التحقق.'); if (submit) { submit.disabled = false; submit.innerHTML = 'إرسال رمز التحقق <span aria-hidden="true">←</span>'; }
        }
      });
    }

    function showPhoneIdentity() {
      loadPhoneCountries();
      content.innerHTML = `<span class="auth-eyebrow">إنشاء حساب جديد</span><h2>أدخل رقم هاتفك</h2><p class="auth-description">سنرسل رمز تحقق إلى رقمك للتأكد من ملكيته، وبعد التحقق تُكمل بقية بياناتك.</p><div class="auth-form-feedback" data-auth-feedback role="alert" aria-live="polite" hidden></div><form class="auth-form" id="reg-identity-form"><div class="field"><label>رقم الهاتف</label><div class="phone-field auth-phone-field"><select name="phone_country_code" aria-label="رمز الدولة" required>${phoneCountryOptions('+967')}</select><input name="phone" inputmode="tel" autocomplete="tel-national" placeholder="مثال: 777 000 000" required autofocus></div></div><div class="modal-actions auth-submit"><button type="submit" class="btn btn-primary">إرسال رمز التحقق <span aria-hidden="true">←</span></button></div></form><p class="modal-switch"><button class="linkish" type="button" data-auth-back>العودة لطرق الإنشاء</button></p>`;
      content.querySelector('[data-auth-back]')?.addEventListener('click', showMethods);
      const form = content.querySelector('#reg-identity-form');
      form?.addEventListener('submit', async (event) => {
        event.preventDefault();
        const phone = composePhone(Object.fromEntries(new FormData(form)));
        if (!phone || phone.replace(/\D/g, '').length < 8) { setFeedback('أدخل رقم هاتف صالحًا.'); form.querySelector('[name="phone"]')?.focus(); return; }
        const submit = form.querySelector('button[type="submit"]'); if (submit) { submit.disabled = true; submit.textContent = 'جارٍ إرسال رمز التحقق…'; } setFeedback('');
        try {
          const challenge = await api('auth/registration/identity', { method: 'POST', body: JSON.stringify({ method: 'phone', phone }) });
          showRegistrationOtp(challenge, { method: 'phone', phone });
        } catch (error) {
          if (error.code === 'OTP_DISABLED') { return showDetails({ method: 'phone', phone }); }
          setFeedback(error.message || 'تعذر إرسال رمز التحقق.'); if (submit) { submit.disabled = false; submit.innerHTML = 'إرسال رمز التحقق <span aria-hidden="true">←</span>'; }
        }
      });
    }

    function showGoogle() {
      content.innerHTML = `<span class="auth-eyebrow">إنشاء حساب جديد</span><h2>المتابعة باستخدام Google</h2><p class="auth-description">اختر حساب Google لإتمام إنشاء حسابك بسرعة.</p><div class="auth-form-feedback" data-auth-feedback role="alert" aria-live="polite" hidden></div><div id="auth-google-slot" class="auth-google"></div><p class="modal-switch"><button class="linkish" type="button" data-auth-back>العودة لطرق الإنشاء</button></p>`;
      content.querySelector('[data-auth-back]')?.addEventListener('click', showMethods);
      mountGoogleAuthButton(backdrop, 'register');
    }

    // شاشة التحقق من رمز OTP لإثبات ملكية البريد/الهاتف قبل استكمال بيانات الحساب.
    function showRegistrationOtp(challenge, identity) {
      const challengeId = String(challenge.challenge_id || '');
      const channel = String(challenge.channel || '');
      const expiresAt = Date.parse(String(challenge.expires_at || '').replace(' ', 'T')) || Date.now() + 300000;
      const resendAfter = Number(challenge.resend_after_seconds || 60);
      const destinationText = otpDestinationText(channel, String(challenge.destination || ''));
      content.innerHTML = `<span class="auth-eyebrow">التحقق بخطوتين</span><h2>أدخل رمز التحقق</h2><p class="auth-description">${esc(destinationText)} أدخل الرمز لإكمال التحقق من بياناتك.</p><div class="auth-form-feedback" data-auth-feedback role="alert" aria-live="polite">${esc(destinationText)}</div><form class="auth-form otp-verify-form" novalidate><div class="field"><label>رمز التحقق</label><input name="code" inputmode="numeric" autocomplete="one-time-code" pattern="[0-9]{4,8}" maxlength="8" placeholder="••••••" dir="ltr" required autofocus><small class="auth-field-note">لا تشارك هذا الرمز مع أي شخص.</small></div><div class="otp-countdown" data-otp-countdown></div><div class="modal-actions auth-submit"><button type="submit" class="btn btn-primary">تحقق</button></div></form><div class="otp-resend-area"><button type="button" class="linkish" data-otp-resend disabled>إعادة إرسال الرمز</button></div><p class="modal-switch"><button class="linkish" type="button" data-auth-back>تعديل البيانات</button></p>`;
      const feedback = content.querySelector('[data-auth-feedback]'); if (feedback) feedback.hidden = true;
      const form = content.querySelector('.otp-verify-form'); const input = form?.querySelector('[name="code"]'); const countdown = content.querySelector('[data-otp-countdown]'); const resend = content.querySelector('[data-otp-resend]');
      let expiresTimer = null; let resendTimer = null;
      const setMessage = (message, type = 'error') => { const node = content.querySelector('[data-auth-feedback]'); if (node) { node.hidden = !message; node.dataset.state = type; node.textContent = message || ''; } };
      const tick = () => { const remaining = Math.max(0, Math.ceil((expiresAt - Date.now()) / 1000)); if (countdown) countdown.textContent = remaining ? `صلاحية الرمز تنتهي خلال ${Math.floor(remaining / 60)}:${String(remaining % 60).padStart(2, '0')}` : 'انتهت صلاحية رمز التحقق، اطلب رمزًا جديدًا.'; if (remaining < 1 && expiresTimer) { clearInterval(expiresTimer); expiresTimer = null; } }; tick(); expiresTimer = setInterval(tick, 1000);
      let resendAt = Date.now() + resendAfter * 1000; const tickResend = () => { const remaining = Math.max(0, Math.ceil((resendAt - Date.now()) / 1000)); if (resend) { resend.disabled = remaining > 0; resend.textContent = remaining ? `إعادة الإرسال بعد ${remaining} ثانية` : 'إعادة إرسال الرمز'; } if (remaining < 1 && resendTimer) { clearInterval(resendTimer); resendTimer = null; } }; tickResend(); resendTimer = setInterval(tickResend, 1000);
      const cleanup = () => { if (expiresTimer) clearInterval(expiresTimer); if (resendTimer) clearInterval(resendTimer); };
      content.querySelector('[data-auth-back]')?.addEventListener('click', () => { cleanup(); identity.method === 'phone' ? showPhoneIdentity() : showEmailIdentity(); });
      resend?.addEventListener('click', async () => { if (resend.disabled) return; resend.disabled = true; try { const data = await api('auth/otp/resend', { method: 'POST', body: JSON.stringify({ challenge_id: challengeId, channel }) }); resendAt = Date.now() + Number(data.resend_after_seconds || resendAfter) * 1000; tickResend(); setMessage('تمت إعادة إرسال رمز التحقق.', 'success'); } catch (error) { setMessage(error.message || 'تعذر إعادة إرسال الرمز.'); resendAt = Date.now() + 30000; tickResend(); } });
      form?.addEventListener('submit', async (event) => { event.preventDefault(); const submit = form.querySelector('button[type="submit"]'); const code = String(new FormData(form).get('code') || '').trim(); if (!/^[0-9]{4,8}$/.test(code)) { setMessage('أدخل رمز التحقق المكون من أرقام.'); return; } if (submit) { submit.disabled = true; submit.textContent = 'جارٍ التحقق…'; } try { await api('auth/otp/verify', { method: 'POST', body: JSON.stringify({ challenge_id: challengeId, code }) }); cleanup(); showDetails(identity); } catch (error) { setMessage(error.message || 'رمز التحقق غير صحيح.'); if (submit) { submit.disabled = false; submit.textContent = 'تحقق'; } } });
      input?.focus();
    }

    // إنشاء الحساب بعد التحقق: يُطلب فقط ما تبقّى من بيانات (الاسم وكلمة المرور والحقل المكمّل).
    function showDetails(identity) {
      const isPhone = identity.method === 'phone';
      // في مسار الهاتف: لا يُعرض حقل البريد الإلكتروني إطلاقًا (يُرسَل فارغًا).
      const complement = isPhone
        ? ''
        : `<div class="field"><label>رقم الهاتف</label><div class="phone-field auth-phone-field"><select name="phone_country_code" aria-label="رمز الدولة" required>${phoneCountryOptions('+967')}</select><input name="phone" inputmode="tel" autocomplete="tel-national" placeholder="مثال: 777 000 000" required></div></div>`;
      content.innerHTML = `<span class="auth-eyebrow">الخطوة الأخيرة</span><h2>أكمل بياناتك</h2><p class="auth-description">اكتب اسمك وكلمة المرور لإتمام إنشاء الحساب.</p><p class="auth-verified-note"><i class="bi bi-check-circle-fill" aria-hidden="true"></i> ${isPhone ? 'تم التحقق من رقم:' : 'تم التحقق من البريد:'} <b dir="ltr">${esc(isPhone ? identity.phone : identity.email)}</b></p><div class="auth-form-feedback" data-auth-feedback role="alert" aria-live="polite" hidden></div><form class="auth-form" id="reg-details-form"><div class="auth-registration-grid"><div class="field"><label>الاسم الكامل</label><input name="full_name" autocomplete="name" placeholder="اكتب اسمك الكامل" required autofocus></div>${complement}</div><div class="field"><label>كلمة المرور</label><div class="auth-input-wrap"><span class="auth-input-icon" aria-hidden="true">●</span><input id="auth-password" name="password" type="password" autocomplete="new-password" ${authPasswordMinAttr} placeholder="${esc(authPolicyHintText)}" required><button class="auth-password-toggle" type="button" data-action="toggle-password" aria-label="إظهار كلمة المرور" aria-pressed="false">إظهار</button></div><p class="auth-field-note">${esc(authPolicyHintText)}</p><div class="auth-strength" data-auth-strength data-score="0" aria-hidden="true"><span></span><span></span><span></span><span></span></div></div><div class="field"><label>تأكيد كلمة المرور</label><div class="auth-input-wrap"><span class="auth-input-icon" aria-hidden="true">◆</span><input id="auth-confirm-password" name="confirm_password" type="password" autocomplete="new-password" placeholder="أعد كتابة كلمة المرور" required><button class="auth-password-toggle" type="button" data-action="toggle-password" data-target="auth-confirm-password" aria-label="إظهار كلمة المرور" aria-pressed="false">إظهار</button></div></div><div class="modal-actions auth-submit"><button type="submit" class="btn btn-primary">إنشاء الحساب <span aria-hidden="true">←</span></button></div></form>`;
      content.querySelectorAll('[data-action="toggle-password"]').forEach((button) => button.addEventListener('click', (event) => { const password = content.querySelector('#' + String(event.currentTarget.dataset.target || 'auth-password')); if (!password) return; const visible = password.type === 'text'; password.type = visible ? 'password' : 'text'; event.currentTarget.textContent = visible ? 'إظهار' : 'إخفاء'; event.currentTarget.setAttribute('aria-pressed', String(!visible)); }));
      const strengthNode = content.querySelector('[data-auth-strength]'); const strengthInput = content.querySelector('#auth-password');
      const paint = () => { if (!strengthNode) return; const text = String(strengthInput?.value || ''); const len = Array.from(text).length; let score = 0; if (len >= 6) score++; if (len >= 10) score++; if (/[A-Za-z]/.test(text) && /\d/.test(text)) score++; if (/[^A-Za-z0-9]/.test(text) || len >= 14) score++; strengthNode.dataset.score = String(Math.min(score, 4)); };
      strengthInput?.addEventListener('input', paint); paint();
      const form = content.querySelector('#reg-details-form');
      form?.addEventListener('submit', async (event) => {
        event.preventDefault();
        const values = Object.fromEntries(new FormData(form));
        const fullName = String(values.full_name || '').trim();
        if (!fullName) { setFeedback('اكتب الاسم الكامل.'); form.querySelector('[name="full_name"]')?.focus(); return; }
        let email = isPhone ? String(values.email || '').trim() : identity.email;
        if (isPhone && email !== '' && !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) { setFeedback('تحقق من البريد الإلكتروني.'); form.querySelector('[name="email"]')?.focus(); return; }
        let phone = identity.phone;
        if (!isPhone) { phone = composePhone(values); if (!phone || phone.replace(/\D/g, '').length < 8) { setFeedback('أدخل رقم هاتف صالحًا.'); form.querySelector('[name="phone"]')?.focus(); return; } }
        const issue = passwordPolicyError(String(values.password || ''), authPolicyCode, authPolicyMin);
        if (issue) { setFeedback(issue); form.querySelector('[name="password"]')?.focus(); return; }
        if (String(values.password || '') !== String(values.confirm_password || '')) { setFeedback('كلمتا المرور غير متطابقتين.'); form.querySelector('[name="confirm_password"]')?.focus(); return; }
        const submit = form.querySelector('button[type="submit"]'); if (submit) { submit.disabled = true; submit.textContent = 'جارٍ إنشاء الحساب…'; } setFeedback('');
        const body = { full_name: fullName, email, phone, password: String(values.password || '') };
        if (countriesAvailable) { const preferred = state.countries.find((country) => state.cities.some((city) => Number(city.country_id) === Number(country.id))) || state.countries[0]; const cities = state.cities.filter((city) => Number(city.country_id) === Number(preferred.id)); if (cities.length) { body.country_id = preferred.id; body.city_id = cities[0].id; } }
        try {
          const response = await api('auth/registration/complete', { method: 'POST', body: JSON.stringify(body) });
          state.user = response.user; if (role === 'customer') startCustomerNotificationPolling();
          closeModal(); showToast('تم إنشاء حسابك بنجاح، مرحبًا بك!', 'success');
          if (role === 'customer') { state.trip ? (state.pendingPassengerValues ? renderPassengerForm() : renderSeatSelection()) : renderCustomerHome(); } else renderDashboard();
        } catch (error) {
          setFeedback(error.message || 'تعذر إنشاء الحساب.'); if (submit) { submit.disabled = false; submit.textContent = 'إنشاء الحساب'; }
        }
      });
    }

    showMethods();
  }
  async function openAuth(mode = 'login', hint = '') {
    if (mode === 'register') return openRegisterAuth(hint);
    ensureMinimalAuthStyle();
    if (!document.getElementById('auth-brand-style')) { const style = document.createElement('style'); style.id = 'auth-brand-style'; style.textContent = `.auth-backdrop .auth-content:before{content:var(--auth-brand-mark,'🚌')!important;background-image:var(--auth-brand-image,none);background-position:center;background-repeat:no-repeat;background-size:contain}.auth-backdrop .auth-content:after{content:var(--auth-brand-name,'منصة الحجوزات')!important}`; document.head.append(style); }
    try { await preloadPublic(); } catch {}
    // طرق الدخول المفعّلة من إعدادات الإدارة: تُخفى الطرق غير المفعّلة في نافذة الدخول/التسجيل.
    let loginMethods = { email_login_enabled: 1, phone_login_enabled: 1, google_login_enabled: 0, default_method: 'email' };
    try { loginMethods = (await api('settings/login-methods')).settings || loginMethods; } catch {}
    const emailLoginOn = Number(loginMethods.email_login_enabled) === 1;
    const phoneLoginOn = Number(loginMethods.phone_login_enabled) === 1;
    const authSettings = state.settings || { site_name_ar: 'هيّا نسافر', logo_path: '' };
    const authPolicyCode = String(authSettings.password_policy || 'medium');
    const authPolicyMin = Number(authSettings.password_min_length || 0);
    const authPolicyHintText = passwordPolicyHint(authPolicyCode, authPolicyMin);
    const authPasswordMinAttr = (authPolicyCode === 'numeric' || authPolicyCode === 'optional') ? '' : `minlength="${Math.max(8, authPolicyMin || 10)}"`;
    const authBrandName = String(authSettings.site_name_ar || 'هيّا نسافر');
    const authLogo = mediaPath(authSettings.logo_path);
    const isLogin = mode === 'login';
    const fields = mode === 'register' ? `<div class="auth-registration-grid"><div class="field"><label>الاسم الكامل</label><input name="full_name" autocomplete="name" placeholder="اكتب اسمك الكامل" required></div><div class="field"><label>رقم الهاتف</label><div class="phone-field auth-phone-field"><select name="phone_country_code" aria-label="رمز الدولة" required>${phoneCountryOptions('+967')}</select><input name="phone" inputmode="tel" autocomplete="tel-national" placeholder="مثال: 777 000 000" required></div></div><div class="field"><label>الدولة</label><select id="auth-country" name="country_id" required>${state.countries.map(c=>`<option value="${c.id}">${esc(c.name_ar)}</option>`).join('')}</select></div><div class="field"><label>المدينة</label><select id="auth-city" name="city_id" required>${cityOptions()}</select></div></div>` : '';
    const title = isLogin ? 'سعداء بعودتك' : 'أنشئ حسابك في دقائق';
    const description = hint || (isLogin ? 'سجّل الدخول لمتابعة حجوزاتك وتذاكرك من مكان واحد.' : 'ابدأ تجربة حجز أبسط واحفظ تفاصيل رحلاتك بأمان.');
    const loginIdentifierLabel = emailLoginOn && phoneLoginOn ? 'البريد الإلكتروني أو اسم المستخدم أو رقم الجوال' : (phoneLoginOn ? 'رقم الجوال' : 'البريد الإلكتروني أو اسم المستخدم');
    const loginIdentifierType = (!emailLoginOn && phoneLoginOn) ? 'tel' : 'text';
    const loginIdentifierPlaceholder = (!emailLoginOn && phoneLoginOn) ? 'مثال: 777 000 000' : 'مثال: محمد أو name@example.com';
    const identifierField = isLogin ? `<div class="field"><label>${loginIdentifierLabel}</label><div class="auth-input-wrap"><span class="auth-input-icon" aria-hidden="true">✉</span><input name="email" type="${loginIdentifierType}" autocomplete="username" placeholder="${loginIdentifierPlaceholder}" required></div></div>` : '<div class="field"><label>البريد الإلكتروني</label><div class="auth-input-wrap"><span class="auth-input-icon" aria-hidden="true">✉</span><input name="email" type="email" autocomplete="email" placeholder="name@example.com" required></div></div>';
    const backdrop = modal(`<div class="auth-shell" data-auth-mode="${mode}"><aside class="auth-visual" aria-hidden="true"><div class="auth-visual-glow"></div><span class="auth-visual-mark">${authLogo ? `<img src="${authLogo}" alt="${esc(authBrandName)}">` : '🚌'}</span><span class="auth-visual-kicker">رحلتك تبدأ من هنا</span><h2>حجوزاتك بوضوح، من أول بحث إلى آخر تذكرة.</h2><p>ابحث، احجز، وتابع رحلاتك من حساب واحد مصمم ليوفّر عليك الوقت.</p><div class="auth-benefits"><span>✓ حجز آمن</span><span>✓ تأكيد واضح</span><span>✓ تذاكرك دائمًا قريبة</span></div></aside><div class="auth-content"><span class="auth-eyebrow">${isLogin ? 'تسجيل الدخول' : 'حساب عميل جديد'}</span><h2>${title}</h2><p class="auth-description">${esc(description)}</p><div class="auth-form-feedback" data-auth-feedback role="alert" aria-live="polite" hidden></div><form id="auth-form" class="auth-form">${fields}${identifierField}<div class="field"><label>كلمة المرور</label><div class="auth-input-wrap"><span class="auth-input-icon" aria-hidden="true">●</span><input id="auth-password" name="password" type="password" autocomplete="${isLogin ? 'current-password' : 'new-password'}" ${isLogin ? '' : authPasswordMinAttr} placeholder="${isLogin ? 'كلمة المرور' : authPolicyHintText}" required><button class="auth-password-toggle" type="button" data-action="toggle-password" aria-label="إظهار كلمة المرور" aria-pressed="false">إظهار</button></div>${isLogin ? '<p class="auth-field-note">تُحفظ بياناتك ضمن جلسة آمنة.</p>' : `<p class="auth-field-note">${esc(authPolicyHintText)}</p><div class="auth-strength" data-auth-strength data-score="0" aria-hidden="true"><span></span><span></span><span></span><span></span></div><div class="field"><label>تأكيد كلمة المرور</label><div class="auth-input-wrap"><span class="auth-input-icon" aria-hidden="true">◆</span><input id="auth-confirm-password" name="confirm_password" type="password" autocomplete="new-password" placeholder="أعد كتابة كلمة المرور" required><button class="auth-password-toggle" type="button" data-action="toggle-password" data-target="auth-confirm-password" aria-label="إظهار كلمة المرور" aria-pressed="false">إظهار</button></div></div>`}</div>${isLogin ? `<p class="auth-forgot"><a class="linkish" href="${appBasePath}/reset_password.php">نسيت كلمة المرور؟</a></p>` : ''}<div class="modal-actions auth-submit"><button type="submit" class="btn btn-primary">${isLogin ? 'دخول إلى حسابي' : 'إنشاء الحساب والمتابعة'} <span aria-hidden="true">←</span></button></div></form><div id="auth-google-slot" class="auth-google" hidden></div><p class="modal-switch">${isLogin ? 'ليس لديك حساب؟' : 'لديك حساب بالفعل؟'} <button class="linkish" id="auth-switch">${isLogin ? 'أنشئ حسابًا الآن' : 'سجّل الدخول'}</button></p></div></div>`, 'auth-modal');
    backdrop.classList.add('auth-backdrop'); backdrop.style.setProperty('--auth-brand-name', JSON.stringify(authBrandName)); backdrop.style.setProperty('--auth-brand-image', authLogo ? `url("${authLogo}")` : 'none'); backdrop.style.setProperty('--auth-brand-mark', authLogo ? "''" : "'🚌'");
    if(mode==='register'){
      const preferredCountry=state.countries.find(country=>state.cities.some(city=>Number(city.country_id)===Number(country.id)));
      const countrySelect=$('#auth-country',backdrop);
      const citySelect=$('#auth-city',backdrop);
      if(preferredCountry&&countrySelect&&citySelect){
        countrySelect.value=String(preferredCountry.id);
        const preferredCities=state.cities.filter(city=>Number(city.country_id)===Number(preferredCountry.id));
        citySelect.innerHTML='<option value="">اختر المدينة</option>'+preferredCities.map(city=>'<option value="'+city.id+'">'+esc(city.name||city.name_ar)+'</option>').join('');
        if(preferredCities.length) citySelect.value=String(preferredCities[0].id);
      }
      countrySelect?.closest('.field')?.setAttribute('hidden','hidden');
      citySelect?.closest('.field')?.setAttribute('hidden','hidden');
      countrySelect?.removeAttribute('required');
      citySelect?.removeAttribute('required');
      $('#auth-form',backdrop)?.setAttribute('novalidate','novalidate');
      $('#auth-form',backdrop)?.addEventListener('submit',(event)=>{
        const form=event.currentTarget;
        const values=Object.fromEntries(new FormData(form));
        const required=[['full_name','اكتب الاسم الكامل'],['phone','اكتب رقم الهاتف'],['email','اكتب البريد الإلكتروني'],['password','اكتب كلمة المرور'],['confirm_password','أكد كلمة المرور']];
        const missing=required.find(([key])=>!String(values[key]||'').trim());
        if(missing){event.preventDefault();event.stopImmediatePropagation();showToast(missing[1],'error');form.querySelector('[name="'+missing[0]+'"]')?.focus();return;}
        if(!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(String(values.email).trim())){event.preventDefault();event.stopImmediatePropagation();showToast('تحقق من البريد الإلكتروني.','error');form.querySelector('[name="email"]')?.focus();return;}
        const passwordIssue=passwordPolicyError(String(values.password||''),authPolicyCode,authPolicyMin);
        if(passwordIssue){event.preventDefault();event.stopImmediatePropagation();showToast(passwordIssue,'error');form.querySelector('[name="password"]')?.focus();return;}
        if(String(values.password||'')!==String(values.confirm_password||'')){event.preventDefault();event.stopImmediatePropagation();showToast('كلمتا المرور غير متطابقتين.','error');form.querySelector('[name="confirm_password"]')?.focus();return;}
        const countryCode=String(values.phone_country_code||'+967').replace(/[^\d+]/g,'');
        const localPhone=String(values.phone||'').replace(/\D/g,'');
        if(localPhone){form.querySelector('[name="phone"]').value=localPhone.startsWith(countryCode.replace(/\D/g,''))?`+${localPhone}`:`${countryCode}${localPhone}`;}
      },true);
      $('#auth-form',backdrop)?.addEventListener('invalid',(event)=>{
        event.preventDefault();
        showToast('أكمل جميع البيانات المطلوبة قبل إنشاء الحساب.','error');
      },true);
      const strengthNode=$('[data-auth-strength]',backdrop), strengthInput=$('#auth-password',backdrop);
      const paintStrength=(value)=>{ if(!strengthNode) return; const text=String(value||''); const len=Array.from(text).length; let score=0; if(len>=6)score++; if(len>=10)score++; if(/[A-Za-z]/.test(text)&&/\d/.test(text))score++; if(/[^A-Za-z0-9]/.test(text)||len>=14)score++; strengthNode.dataset.score=String(Math.min(score,4)); };
      strengthInput?.addEventListener('input',()=>paintStrength(strengthInput.value));
      paintStrength(strengthInput?.value||'');
    }
    $('#auth-switch',backdrop).addEventListener('click',()=>openAuth(mode==='login'?'register':'login'));
    $$('[data-action="toggle-password"]',backdrop).forEach((button)=>button.addEventListener('click', (event) => { const password = $('#'+String(event.currentTarget.dataset.target||'auth-password'), backdrop); if(!password) return; const visible = password.type === 'text'; password.type = visible ? 'password' : 'text'; event.currentTarget.textContent = visible ? 'إظهار' : 'إخفاء'; event.currentTarget.setAttribute('aria-label', visible ? 'إظهار كلمة المرور' : 'إخفاء كلمة المرور'); event.currentTarget.setAttribute('aria-pressed', String(!visible)); }));
    $('#auth-country',backdrop)?.addEventListener('change', async(event)=>{ const data=await api(`cities?country_id=${event.target.value}`); state.cities=data.items; $('#auth-city',backdrop).innerHTML=cityOptions(); });
    $('#auth-form',backdrop).addEventListener('submit', async(event)=>{event.preventDefault();await submitAuthWithOtp(event.currentTarget,backdrop,mode);});
    mountGoogleAuthButton(backdrop, mode);
  }
  async function logout(){try{await api('auth/logout',{method:'POST',body:'{}'});}catch{}if(state.customerNotificationTimer)clearInterval(state.customerNotificationTimer);if(state.adminNotificationTimer)clearInterval(state.adminNotificationTimer);state.customerNotificationTimer=null;state.adminNotificationTimer=null;state.user=null;state.customerNotifications={items:[],unread_count:0};try{await api('health');}catch{}if(role==='customer')renderCustomerHome();else renderLoginGate();}

  function renderLoginGate() { root.innerHTML=`<section class="card login-gate"><div class="brand"><span class="brand-mark">🚌</span><span>منصة الحجوزات</span></div><h1 style="margin:24px 0 9px">تسجيل الدخول إلى اللوحة</h1><p class="muted">هذه الصفحة مخصصة للمستخدمين المخولين فقط.</p><button class="btn btn-primary" id="gate-login" style="margin-top:16px">تسجيل الدخول</button></section>`; $('#gate-login').addEventListener('click',()=>openAuth('login')); }
  const dashboardPageMeta = {
    home:['لوحة التحكم','الرئيسية / لوحة التحكم'], countries:['الدول','إدارة المراجع / الدول'], currencies:['العملات','إدارة النظام / العملات'], exchange_rates:['أسعار الصرف','إدارة النظام / أسعار الصرف'], currencies:['العملات','إدارة النظام / العملات'], exchange_rates:['أسعار الصرف','إدارة النظام / أسعار الصرف'], bookings:['الحجوزات','إدارة المنصة / الحجوزات'], operations:['ملخص التشغيل','إدارة المنصة / ملخص التشغيل'], cities:['المدن','إدارة التشغيل / المدن'], companies:['الشركات','إدارة التشغيل / الشركات'], routes:['المسارات الرئيسية','إدارة التشغيل / المسارات الرئيسية'], route_stops:['المسارات الفرعية','إدارة التشغيل / المسارات الفرعية'], stations:['محطات التشغيل','إدارة التشغيل / محطات التشغيل'], buses:['الباصات','إدارة التشغيل / الباصات'], trips:['الرحلات','إدارة التشغيل / الرحلات'], agents:['الوكلاء','إدارة الحسابات / الوكلاء'], agent_finance:['إعدادات الوكلاء المالية','إدارة الحسابات / الإعدادات المالية'], agent_credit:['شحن رصيد الوكيل','إدارة الحسابات / شحن الرصيد'], agent_transactions:['كشف حساب الوكيل','إدارة الحسابات / كشف الحساب'], agent_transactions:['كشف حساب الوكيل','إدارة الحسابات / كشف الحساب'], agent_finance:['إعدادات الوكلاء المالية','إدارة الحسابات / الإعدادات المالية'], agent_credit:['شحن رصيد الوكيل','إدارة الحسابات / شحن الرصيد'], customers:['العملاء','إدارة الحسابات / العملاء'], manage:['المستخدمون','إدارة المنصة / المستخدمون'], permissions:['الصلاحيات','إدارة المنصة / الصلاحيات'], settings:['الإعدادات','إدارة المنصة / الإعدادات'], otp_settings:['إعدادات OTP','إدارة المنصة / إعدادات التحقق'], languages:['إدارة اللغات','إدارة المنصة / إدارة اللغات'], translations:['الترجمة المركزية','إدارة المنصة / الترجمة المركزية'], banks:['البنوك','إدارة المنصة / الحسابات البنكية'], contact_messages:['رسائل اتصل بنا','إدارة المنصة / رسائل اتصل بنا'], company_finance:['كشف حساب الشركة','المالية / كشف حساب الشركة'], payments:['المدفوعات','المالية / سجل المدفوعات'], payment_settings:['إعدادات الدفع','المالية / إعدادات بوابة الدفع'], reports:['التقارير','إدارة المنصة / التقارير'], tickets:['التذاكر','إدارة المنصة / التذاكر'], notifications:['الإشعارات','إدارة المنصة / الإشعارات'], wallet:['الرصيد والائتمان','حسابي / الرصيد'], transactions:['كشف الحساب','حسابي / الحركات'], commissions:['العمولات','حسابي / العمولات']
  };
  dashboardPageMeta.system_setup = ['تهيئة النظام', 'إدارة المنصة / تهيئة النظام'];
  dashboardPageMeta.drivers = ['السائقون', 'إدارة التشغيل / السائقون'];
  dashboardPageMeta.security = ['الجلسات والنشاط الأمني', 'إدارة الحسابات / الجلسات والنشاط الأمني'];
  dashboardPageMeta.accounts = ['إدارة الحسابات', 'إدارة الحسابات / لوحة التحكم'];
  const canShowSecuritySetup = () => Boolean(state.user?.roles?.includes('super_admin') || state.user?.permissions?.includes('manage_users'));
  dashboardPageMeta.seat_management = ['إدارة المقاعد', 'إدارة التشغيل / إدارة المقاعد'];
  dashboardPageMeta.agent_requests = role==='agent' ? ['طلبات التعديل والإلغاء','الحجوزات / طلبات التعديل والإلغاء'] : ['طلبات الوكلاء','إدارة الحسابات / طلبات الوكلاء'];
  dashboardPageMeta.agent_reports = ['تقارير الوكيل', 'الحجوزات / التقارير'];
  dashboardPageMeta.fee_policy = ['سياسات الغرامات والرسوم', 'إدارة المنصة / سياسات الغرامات'];
  dashboardPageMeta.company_cities = ['مدن الشركة', 'إدارة الشركة / مدن الشركة'];
  dashboardPageMeta.company_currencies = ['عملات الشركة', 'إدارة الشركة / عملات الشركة'];
  dashboardPageMeta.company_finance_ops = ['السندات والمصروفات', 'إدارة الشركة / السندات والمصروفات'];
  dashboardPageMeta.accounting = ['المحاسبة المتكاملة', 'المالية / المحاسبة المتكاملة'];
  dashboardPageMeta.company_staff = ['موظفو الشركة', 'إدارة الشركة / موظفو الشركة'];
  dashboardPageMeta.audit_log = ['سجل التدقيق', 'إدارة الشركة / سجل التدقيق'];
  dashboardPageMeta.android_app = ['إدارة تطبيق Android', 'إدارة المنصة / إدارة تطبيق Android'];
  dashboardPageMeta.cms = ['إدارة المحتوى', 'إدارة المنصة / إدارة المحتوى'];
  // عناوين صفحات الوكيل المستقلة (كل صفحة مسار خاص) لتحديث المسمّى ومسار التنقّل.
  if (role === 'agent') {
    dashboardPageMeta.home = ['لوحة التحكم', 'الحجوزات والحساب / لوحة التحكم'];
    dashboardPageMeta.bookings = ['حجوزاتي', 'الحجوزات والحساب / حجوزاتي'];
    dashboardPageMeta.book_trip = ['حجز رحلة جديدة', 'الحجوزات والحساب / حجز رحلة جديدة'];
    dashboardPageMeta.requests = ['جميع طلباتي', 'الطلبات / جميع طلباتي'];
    dashboardPageMeta.account_statement = ['كشف الحساب', 'الحساب / كشف الحساب'];
    dashboardPageMeta.wallet = ['الرصيد والحد الائتماني', 'الحساب / الرصيد والحد الائتماني'];
    dashboardPageMeta.payments = ['سجل المدفوعات', 'الحساب / سجل المدفوعات'];
    dashboardPageMeta.profile = ['الملف الشخصي', 'الحساب / الملف الشخصي'];
    dashboardPageMeta.settings = ['الإعدادات', 'الحساب / الإعدادات'];
  }
  function dashboardSystemSetup(host) {
    const requestedSection = new URLSearchParams(window.location.search).get('section');
    if (requestedSection === 'design') {
      window.location.replace('cms.php?section=pages');
      return;
    }
    const canManageUsers = state.user?.roles?.includes('super_admin') || state.user?.permissions?.includes('manage_users');
    // تهيئة النظام هي الحاوية الرئيسية، وتعديل التصميم تبويب مستقل داخلها.
    const canManageDesign = state.user?.roles?.includes('super_admin')
|| ['cms.view', 'cms.pages.manage', 'cms.components.manage', 'cms.media.manage', 'cms.menus.manage', 'cms.seo.manage', 'cms.settings.manage', 'manage_settings']
        .some((permission) => state.user?.permissions?.includes(permission));
    const section = ['design', 'sessions', 'users', 'overview'].includes(requestedSection) ? requestedSection : 'overview';
    const descriptions = {
      countries: 'إدارة الدول المتاحة في المنصة.', cities: 'إدارة المدن المرتبطة بالدول.',
      buses: 'تعريف الباصات والمقاعد وأنواعها.', drivers: 'إدارة سائقي الشركات وربطهم بالرحلات.', settings: 'إعدادات المنصة والرحلات والاتصال العامة.',
      otp_settings: 'إعدادات التحقق وقنوات الرسائل.',
      manage: 'إدارة المستخدمين الإداريين وأدوارهم وحالاتهم.', permissions: 'الأدوار والصلاحيات الدقيقة للمستخدمين.'
    };
    const icons = {
      countries: 'globe2', cities: 'geo-alt',
      buses: 'bus-front', drivers: 'person-vcard', settings: 'gear', otp_settings: 'shield-check',
      manage: 'person-gear', permissions: 'shield-lock'
    };
    const routes = {
      countries: 'countries.php', cities: 'cities.php', buses: 'buses.php', drivers: 'drivers.php', settings: 'settings.php',
      otp_settings: 'otp_settings.php', manage: 'users.php', permissions: 'permissions.php'
    };
    const setupCard = (icon, title, description, href) => `<section class="panel system-setup-page-card"><div class="panel-body"><div class="template-activity-row"><span class="template-activity-dot"><i class="bi bi-${icon}" aria-hidden="true"></i></span><div><b>${esc(title)}</b><small>${esc(description)}</small></div></div><a class="btn btn-primary" href="${esc(href)}">فتح القسم</a></div></section>`;
    const setupTabs = (active) => `<section class="panel system-setup-tabs"><div class="panel-body" role="tablist" aria-label="أقسام تهيئة النظام"><a class="btn ${active === 'overview' ? 'btn-primary' : 'btn-outline'}" href="system_setup.php?section=overview" role="tab" aria-selected="${active === 'overview'}"><i class="bi bi-grid-1x2"></i> نظرة عامة</a><a class="btn ${active === 'design' ? 'btn-primary' : 'btn-outline'}" href="system_setup.php?section=design" role="tab" aria-selected="${active === 'design'}"><i class="bi bi-palette"></i> تعديل تصميم الموقع</a>${canManageUsers ? `<a class="btn ${active === 'sessions' ? 'btn-primary' : 'btn-outline'}" href="system_setup.php?section=sessions" role="tab" aria-selected="${active === 'sessions'}"><i class="bi bi-shield-lock"></i> الجلسات والنشاط الأمني</a><a class="btn ${active === 'users' ? 'btn-primary' : 'btn-outline'}" href="system_setup.php?section=users" role="tab" aria-selected="${active === 'users'}"><i class="bi bi-person-gear"></i> إعدادات المستخدمين</a>` : ''}</div></section>`;
    const renderSetupHub = () => {
      const cards = systemSetupMenuItems.map(([id, , label]) => setupCard(icons[id] || 'gear', label, descriptions[id] || 'إدارة إعدادات النظام.', routes[id] || 'admin.php'));
      if (canManageUsers) {
        cards.push(setupCard('shield-lock-fill', 'الجلسات والنشاط الأمني', 'مراجعة الجلسات النشطة والمنتهية والأجهزة وإجراءات التحكم.', 'system_setup.php?section=sessions'));
        cards.push(setupCard('sliders', 'إعدادات المستخدمين', 'ضبط حدود الجلسات والأجهزة وسياسة مهلة الخمول.', 'system_setup.php?section=users'));
      }
      host.innerHTML = `${dashTitle('تهيئة النظام', 'اختر تبويبًا لإدارة تصميم الموقع وإعدادات النظام.')} ${setupTabs('overview')}<div class="system-setup-page-grid">${cards.join('')}</div>`;
    };
    if (section === 'overview' || (section === 'design' && !canManageDesign)) {
      renderSetupHub();
      return;
    }
    if (section === 'sessions' || section === 'users') {
      host.innerHTML = `${dashTitle('تهيئة النظام', 'إدارة الجلسات والنشاط الأمني وإعدادات المستخدمين من مسار تهيئة النظام.')}${setupTabs(section)}
        <div class="system-setup-security-actions"><a class="btn btn-outline" href="system_setup.php?section=overview">العودة إلى تهيئة النظام</a></div>
        <section class="panel system-setup-security-tabs"><div class="panel-body"><div class="form-grid" role="tablist" aria-label="الجلسات وإعدادات المستخدمين">
          <a class="btn ${section === 'sessions' ? 'btn-primary' : 'btn-outline'}" href="system_setup.php?section=sessions" role="tab" aria-selected="${section === 'sessions'}">الجلسات والنشاط الأمني</a>
          <a class="btn ${section === 'users' ? 'btn-primary' : 'btn-outline'}" href="system_setup.php?section=users" role="tab" aria-selected="${section === 'users'}">إعدادات المستخدمين</a>
        </div></div></section><div id="system-setup-security-content" role="tabpanel"></div>`;
      dashboardSecurity(host.querySelector('#system-setup-security-content'), section);
      return;
    }
    const designNavigation = setupTabs('design');
    Promise.resolve()
      .then(() => renderPublicPageSettings(host, designNavigation))
      .catch((error) => { host.innerHTML = `${dashTitle('تعديل تصميم الموقع', 'تعذر تحميل محرر تصميم الموقع.')}${designNavigation}${empty(error?.message || 'تعذر تحميل محرر تصميم الموقع.')}`; });
  }
  async function loadAccountStats() {
    const target = $('#accounts-stats');
    if (!target) return;
    const isSuper = state.user?.roles?.includes('super_admin');
    const canUsers = isSuper || state.user?.permissions?.includes('manage_users');
    const canAgents = isSuper || state.user?.permissions?.includes('manage_agents');
    const metrics = [];
    try {
      const people = await api('admin/people');
      if (canAgents) metrics.push(['الوكلاء', (people.agents || []).length, 'person-badge']);
      if (canUsers) metrics.push(['العملاء', (people.customers || []).length, 'people']);
    } catch {}
    if (!target.isConnected) return;
    target.innerHTML = metrics.map(([label, value, icon]) => `<article><span><i class="bi bi-${icon}" aria-hidden="true"></i> ${esc(label)}</span><b>${dashboardNumber(value)}</b><small>من قاعدة البيانات</small></article>`).join('');
  }
  function dashboardAccounts(host) {
    const descriptions = {
      customers: 'إدارة حسابات العملاء المسجلين وبياناتهم وطلباتهم.',
      agents: 'إدارة حسابات الوكلاء وعمولاتهم ونطاق شركتهم.',
      agent_finance: 'ضبط إعدادات الوكلاء المالية وحدود الائتمان.',
      agent_credit: 'شحن رصيد الوكيل وتسجيل حركات المحفظة.',
      agent_transactions: 'مراجعة كشف حساب الوكيل وحركاته المالية.',
      agent_requests: 'متابعة طلبات الوكلاء (إلغاء/تعديل/تغيير مسار).',
      company_staff: 'إدارة موظفي الشركة وأدوارهم التشغيلية.',
      audit_log: 'سجل نشاط الحسابات والقرارات الإدارية.',
      company_finance: 'كشف حساب الشركة وحركاتها المالية.',
      company_finance_ops: 'السندات والمصروفات التشغيلية للشركة.',
      accounting: 'إدارة المحاسبة المتكاملة والقيود المالية.',
      payments: 'سجل المدفوعات ومتابعة حالاتها.',
      currencies: 'العملات الافتراضية والتنسيق المالي.',
      exchange_rates: 'أسعار الصرف مقابل العملة الافتراضية.',
      payment_settings: 'بوابة الدفع وبيئة الاختبار والفوترة.',
      banks: 'الحسابات المستخدمة للتحويل اليدوي.'
    };
    const icons = {
      customers: 'people', agents: 'person-badge', agent_finance: 'wallet2', agent_credit: 'credit-card',
      agent_transactions: 'receipt', agent_requests: 'arrow-left-right',
      company_staff: 'person-vcard', audit_log: 'journal-text',
      company_finance: 'journal-check', company_finance_ops: 'receipt', accounting: 'calculator', payments: 'credit-card',
      currencies: 'cash-stack', exchange_rates: 'arrow-left-right', payment_settings: 'credit-card-2-front', banks: 'bank'
    };
    const routes = {
      customers: 'customers.php', agents: 'agents.php', agent_finance: 'agent-finance.php',
      agent_credit: 'agent-credit.php', agent_transactions: 'agent-transactions.php',
      agent_requests: 'agent-requests.php',
      company_staff: 'company-staff.php', audit_log: 'audit.php',
      company_finance: 'company-finance.php', company_finance_ops: 'company-finance-ops.php',
      accounting: 'accounting.php', payments: 'payments.php',
      currencies: 'currencies.php', exchange_rates: 'exchange-rates.php',
      payment_settings: 'payment_settings.php', banks: 'banks.php'
    };
    const accountCard = (icon, title, description, href) => `<section class="panel system-setup-page-card"><div class="panel-body"><div class="template-activity-row"><span class="template-activity-dot"><i class="bi bi-${icon}" aria-hidden="true"></i></span><div><b>${esc(title)}</b><small>${esc(description)}</small></div></div><a class="btn btn-primary" href="${esc(href)}">فتح القسم</a></div></section>`;
    const cards = accountMenuItems.map(([id, , label]) => accountCard(icons[id] || 'people', label, descriptions[id] || 'إدارة الحسابات.', routes[id] || 'accounts.php'));
    host.innerHTML = `${dashTitle('إدارة الحسابات', 'مسار واحد يجمع حسابات العملاء والوكلاء وموظفي الشركة مع لوحة تحكم موحّدة.')}<section class="security-overview-cards" id="accounts-stats"></section><div class="system-setup-page-grid">${cards.join('')}</div>`;
    loadAccountStats();
  }
  function ensureDashboardTemplateStyle() {
    if ($('#admin-template-style')) return;
    const style = document.createElement('style'); style.id = 'admin-template-style';
    style.textContent = `
      .template-dashboard{min-height:100vh}
      .template-dashboard .template-sidebar{position:fixed!important;z-index:100!important;transition:width .24s cubic-bezier(.23,1,.32,1),transform .24s cubic-bezier(.23,1,.32,1)}
      .template-dashboard .template-sidebar.is-collapsed{width:76px!important}
      .template-dashboard .template-sidebar.is-collapsed .template-brand-text,.template-dashboard .template-sidebar.is-collapsed .template-section-label,.template-dashboard .template-sidebar.is-collapsed .template-nav-label,.template-dashboard .template-sidebar.is-collapsed .template-nav-hint,.template-dashboard .template-sidebar.is-collapsed .template-sidebar-search{display:none}
      .template-dashboard .template-sidebar.is-collapsed .template-nav-btn{justify-content:center;padding-inline:0}
      .template-dashboard .template-sidebar.is-collapsed .template-nav-icon{margin:0;font-size:1.22rem}
      .template-dashboard .template-sidebar{box-sizing:border-box;padding:18px 14px 16px;overflow-x:hidden;overflow-y:auto;scrollbar-width:thin;scrollbar-color:rgba(120,130,150,.42) transparent}
      .template-dashboard .template-sidebar::-webkit-scrollbar{width:6px}
      .template-dashboard .template-sidebar::-webkit-scrollbar-thumb{border-radius:10px;background:rgba(120,130,150,.38)}
      .template-dashboard .template-brand{display:flex;align-items:center;gap:11px;padding:7px 5px 16px;margin-bottom:14px;border-bottom:1px solid var(--apple-border)}
      .template-dashboard .template-sidebar-groups{display:grid;gap:13px;padding-bottom:18px}
      .template-dashboard .template-nav-group{min-width:0}
      .template-dashboard .template-nav-group-title{padding:8px 11px 6px;color:var(--apple-text-muted);font-size:.65rem;font-weight:800;letter-spacing:.045em}
      .template-dashboard .template-nav-group nav{display:grid;gap:4px}
      .template-dashboard .template-nav-btn{position:relative;min-height:43px;padding:8px 12px;border:1px solid transparent;border-radius:13px;color:var(--apple-text);font-weight:650;font-size:.82rem;transition:background .18s ease,color .18s ease,border-color .18s ease,transform .18s ease}
      .template-dashboard .template-nav-btn:hover{background:rgba(100,116,139,.10);border-color:var(--apple-border);transform:translateX(-2px)}
      .template-dashboard .template-nav-btn.active{color:var(--apple-blue);background:color-mix(in srgb,var(--apple-blue) 11%,transparent);border-color:color-mix(in srgb,var(--apple-blue) 22%,transparent);box-shadow:inset -3px 0 0 var(--apple-blue)}
      .template-dashboard .template-nav-btn.active .template-nav-icon{color:var(--apple-blue)}
      .template-dashboard .template-nav-icon{color:var(--apple-text-muted);transition:color .18s ease}
      .template-dashboard .template-nav-badge{margin-inline-start:auto;min-width:20px;padding:2px 6px;border-radius:999px;background:var(--apple-blue);color:#fff;font-size:.65rem;text-align:center}
      .template-dashboard .template-sidebar.is-collapsed .template-nav-group-title{display:none}
      .template-dashboard .template-sidebar.is-collapsed .template-sidebar-groups{gap:7px}
      .template-dashboard .template-sidebar.is-collapsed .template-nav-btn{margin-inline:auto;width:48px}
      .template-dashboard .template-sidebar.is-collapsed .template-nav-btn:hover{transform:none}
      .template-dashboard .template-sidebar .template-section-label{padding:7px 10px;color:var(--apple-text-muted);font-size:.63rem;font-weight:800;letter-spacing:.06em}
      .template-dashboard .template-sidebar-search{position:sticky;top:0;z-index:4;padding:2px 0 8px;background:var(--apple-glass-strong)}
      .template-dashboard .template-sidebar-search label{min-height:42px;border-radius:13px}
      .template-dashboard .template-sidebar-spacer{height:8px;flex:1}
      .template-dashboard .template-logo{display:grid;place-items:center;flex:0 0 42px}
      .template-dashboard .template-nav-btn{display:flex;gap:12px;align-items:center;text-align:right;cursor:pointer;text-decoration:none}
      .template-dashboard .template-nav-icon{width:22px;text-align:center;font-size:1.1rem;flex:0 0 22px;display:inline-flex;align-items:center;justify-content:center}
      .template-dashboard .template-nav-label{flex:1}
      .template-dashboard .template-sidebar-spacer{height:14px}
      .template-dashboard .template-main{min-width:0;transition:margin-right .24s cubic-bezier(.23,1,.32,1),width .24s cubic-bezier(.23,1,.32,1)}
      .template-dashboard .template-topbar{display:flex;justify-content:space-between;align-items:center;gap:20px;position:sticky;top:12px;z-index:25}
      .template-dashboard .template-topbar-group{display:flex;align-items:center;gap:10px;min-width:0}
      .template-dashboard .template-topbar h1{margin:0;font-size:1.1rem}
      .template-dashboard .template-breadcrumb{margin:3px 0 0;font-size:.73rem;font-weight:600}
      .template-dashboard .template-icon-btn{display:grid;place-items:center;cursor:pointer}
      .template-dashboard .template-search{position:relative;width:min(280px,28vw)}
      .template-dashboard .template-search span{position:absolute;right:13px;top:50%;transform:translateY(-50%);color:var(--apple-text-muted);pointer-events:none;display:inline-flex}
      .template-dashboard .template-notification{position:relative}
      .template-dashboard .template-user{display:flex;align-items:center;gap:9px;cursor:pointer;font-size:.82rem;font-weight:700}
      .template-dashboard .template-user-avatar{display:grid;place-items:center;width:32px;height:32px;border-radius:50%;color:#fff;font-weight:800}
      .template-dashboard .template-user small{display:block;margin-top:1px;color:var(--apple-text-muted);font-size:.66rem;font-weight:600}
      .template-dashboard .dash-page{padding:26px 28px 40px;min-height:calc(100vh - 84px)}
      .template-dashboard .dash-title{display:flex;justify-content:space-between;align-items:center;gap:14px;margin-bottom:22px}
      .template-dashboard .stats-grid{display:grid!important;grid-template-columns:repeat(4,minmax(0,1fr))!important;gap:16px!important}
      .template-dashboard .dash-grid{display:grid!important;grid-template-columns:minmax(0,1.7fr) minmax(300px,.8fr)!important;gap:18px!important;margin-top:18px!important}
      .template-dashboard .stat-card{min-height:142px;padding:20px}
      .template-dashboard .stat-icon{width:46px;height:46px;margin-bottom:14px;display:grid;place-items:center}
      .template-dashboard .panel-head{padding:17px 21px;display:flex;justify-content:space-between;align-items:center;gap:12px}
      .template-dashboard .panel-body{padding:20px}
      .template-dashboard .template-activity{display:grid;gap:13px}
      .template-dashboard .template-activity-row{display:flex;gap:11px;align-items:flex-start;padding-bottom:13px;border-bottom:1px solid var(--apple-border)}
      .template-dashboard .template-activity-row:last-child{padding-bottom:0;border-bottom:0}
      .template-dashboard .template-activity-dot{display:grid;place-items:center;flex:0 0 32px;width:32px;height:32px}
      .template-dashboard .template-activity-row b{display:block;font-size:.85rem}
      .template-dashboard .template-activity-row small{color:var(--apple-text-muted);font-size:.74rem}
      .template-dashboard .template-overlay{display:none}
      .template-dashboard #company-page-create{display:grid!important;grid-template-columns:repeat(2,minmax(0,1fr))!important;align-items:end;gap:17px 18px}
      .template-dashboard #company-page-create .field{min-width:0}
      .template-dashboard #company-page-create .field:last-child{display:flex;align-items:flex-end;min-height:69px}
      .template-dashboard #company-page-create .field:last-child label{display:none}
      .template-dashboard #company-page-create .field:last-child .btn{width:100%;min-height:46px}
      .modal.operation-create-modal{width:min(760px,100%)!important;max-height:min(86vh,760px);overflow:auto}
      .operation-create-modal .operation-create-fields .form-grid{display:grid!important;grid-template-columns:repeat(2,minmax(0,1fr))!important;gap:14px}
      .operation-create-modal .operation-create-fields .wide{grid-column:1/-1}
      .operation-create-modal .operation-create-fields .field:last-child .btn{width:100%}
      @media(max-width:1000px){.template-dashboard .template-search{display:none}.template-dashboard .stats-grid{grid-template-columns:repeat(2,minmax(0,1fr))!important}}
      @media(max-width:800px){.template-dashboard .template-sidebar.is-collapsed .template-nav-group-title{display:block}.template-dashboard .template-sidebar.is-collapsed .template-nav-btn{width:auto;margin:0}
        .template-dashboard .template-sidebar{transform:translateX(112%)!important;width:min(82vw,300px)!important}
        .template-dashboard .template-sidebar.open{transform:translateX(0)!important}
        .template-dashboard .template-sidebar.is-collapsed{width:min(82vw,300px)!important}
        .template-dashboard .template-sidebar.is-collapsed .template-brand-text,.template-dashboard .template-sidebar.is-collapsed .template-section-label,.template-dashboard .template-sidebar.is-collapsed .template-nav-label,.template-dashboard .template-sidebar.is-collapsed .template-nav-hint{display:block}
        .template-dashboard .template-sidebar.is-collapsed .template-nav-btn{justify-content:flex-start;padding-inline:13px}
        .template-dashboard .template-main,.template-dashboard .template-sidebar.is-collapsed~.template-main{width:100%!important;margin-right:0!important}
        .template-dashboard .template-overlay{position:fixed;inset:0;z-index:41;background:rgba(8,12,20,.42);-webkit-backdrop-filter:blur(8px);backdrop-filter:blur(8px);display:block;opacity:0;pointer-events:none;transition:opacity .2s ease}
        .template-dashboard .template-overlay.open{opacity:1;pointer-events:auto}
        .template-dashboard .dash-page{padding:18px 14px 32px!important}
        .template-dashboard .template-topbar{height:62px!important;padding:0 12px!important}
        .template-dashboard .template-user-info,.template-dashboard .template-breadcrumb,.template-dashboard .template-sidebar-toggle{display:none!important}
        .template-dashboard .template-menu-toggle{display:grid!important}
        .template-dashboard .dash-grid{grid-template-columns:1fr!important}
        .template-dashboard #company-page-create,.operation-create-modal .operation-create-fields .form-grid{grid-template-columns:1fr!important}
        .operation-create-modal .operation-create-fields .wide{grid-column:auto}
        .template-dashboard .data-table{min-width:600px}
      }
      @media(min-width:801px){.template-dashboard .template-menu-toggle{display:none!important}}
      @media(max-width:480px){.template-dashboard .stats-grid{grid-template-columns:1fr!important}.template-dashboard .template-topbar{gap:8px}.template-dashboard .template-user{padding:3px!important}}
    `;
    document.head.append(style);
    installEntityManagementEnhancer();
  }
  function syncCompanyForm(){
    const country=$('#company-country'); const city=$('#company-city');
    if(!country||!city)return;
    const countryId=country.value;
    city.disabled=!countryId;
    $$('option[data-country]',city).forEach(option=>{option.hidden=!countryId||option.dataset.country!==countryId;});
    if(!countryId){city.value='';}
    const visibleOption=$$('option',city).find(option=>!option.hidden&&option.value);
    if(city.value&&$$(`option[value="${CSS.escape(city.value)}"][data-country="${countryId}"]`,city).length===0){
      city.value=visibleOption?visibleOption.value:'';
    }
  }
  function bindCompanyLocationMap(form){
    if(!form||form.dataset.locationMapBound==='1')return;
    const latitude=form.querySelector('[name="latitude"]');const longitude=form.querySelector('[name="longitude"]');
    if(!latitude||!longitude)return;
    const anchor=longitude.closest('.field')||longitude.parentElement;
    if(!anchor)return;
    const wrapper=document.createElement('div');wrapper.className='field wide company-location-picker';wrapper.innerHTML='<label>البحث عن موقع الشركة</label><div class="company-location-search"><input type="search" name="location_query" placeholder="اكتب اسم المكان أو العنوان" autocomplete="off"><button class="btn btn-outline btn-sm" type="button" data-location-search>بحث عن الموقع</button></div><div class="company-location-map"><iframe title="خريطة موقع الشركة" loading="lazy" referrerpolicy="no-referrer-when-downgrade"></iframe></div><small class="muted">اكتب اسم المكان ثم اضغط بحث، أو أدخل الإحداثيات يدويًا. ستُحفظ الإحداثيات مع بيانات الشركة.</small>';
    anchor.insertAdjacentElement('afterend',wrapper);form.dataset.locationMapBound='1';
    const query=wrapper.querySelector('[name="location_query"]');const button=wrapper.querySelector('[data-location-search]');const frame=wrapper.querySelector('iframe');
    const validCoordinates=()=>{if(latitude.value.trim()===''||longitude.value.trim()==='')return false;const lat=Number(latitude.value),lon=Number(longitude.value);return Number.isFinite(lat)&&lat>=-90&&lat<=90&&Number.isFinite(lon)&&lon>=-180&&lon<=180;};
    const renderMap=()=>{if(!validCoordinates()){frame.removeAttribute('src');frame.parentElement.classList.add('is-empty');return;}const lat=Number(latitude.value),lon=Number(longitude.value),delta=.006;frame.src=`https://www.openstreetmap.org/export/embed.html?bbox=${lon-delta}%2C${lat-delta}%2C${lon+delta}%2C${lat+delta}&layer=mapnik&marker=${lat}%2C${lon}`;frame.parentElement.classList.remove('is-empty');};
    [latitude,longitude].forEach(input=>input.addEventListener('input',renderMap));
    button?.addEventListener('click',async()=>{const text=(query?.value||form.querySelector('[name="address"]')?.value||'').trim();if(!text){showToast('اكتب اسم المكان أو العنوان أولًا.','info');query?.focus();return;}button.disabled=true;button.textContent='جارٍ البحث…';try{const response=await fetch(`https://nominatim.openstreetmap.org/search?format=jsonv2&limit=1&accept-language=ar&q=${encodeURIComponent(text)}`,{headers:{Accept:'application/json'}});if(!response.ok)throw new Error('تعذر الاتصال بخدمة البحث عن الموقع.');const results=await response.json();if(!results.length)throw new Error('لم يتم العثور على موقع مطابق.');latitude.value=Number(results[0].lat).toFixed(7);longitude.value=Number(results[0].lon).toFixed(7);renderMap();showToast('تم تحديد الإحداثيات من الخريطة.','success');}catch(error){showToast(error.message,'error');}finally{button.disabled=false;button.textContent='بحث عن الموقع';}});
    renderMap();
  }
  function installEntityManagementEnhancer(){
    if(window.__busEntityManagementEnhancer)return;
    window.__busEntityManagementEnhancer=true;
    const targetFor=(page,host)=>['companies','cities','buses'].includes(page)?host.querySelector('.data-table'):page==='route_stops'?host.querySelectorAll('.data-table')[0]:null;
    const enhance=async()=>{
      const host=$('#dash-page'); const pageByTitle={'الشركات':'companies','المدن':'cities','المسارات الرئيسية':'routes','المسارات الفرعية':'route_stops','الباصات':'buses','الرحلات':'trips'}; const page=pageByTitle[$('#template-page-title')?.textContent]||'';
      const table=targetFor(page,host); if(!table||table.dataset.entityEnhanced)return;
      table.dataset.entityEnhanced='pending';
      const entity=page==='companies'?'company':page==='cities'?'city':page==='routes'?'route':page==='route_stops'?'subroute':page==='buses'?'bus':'trip';
      const isSuper=state.user?.roles.includes('super_admin'); const canManage=entity==='city'?isSuper:entity==='company'?isSuper:state.user?.roles.some(roleName=>['super_admin','company_admin'].includes(roleName));
      if(!canManage){table.dataset.entityEnhanced='done';return;}
      const ctx=await operationContext(); if(!table.isConnected){return;}
      const items=entity==='company'?ctx.operations.companies:entity==='city'?ctx.operations.cities:entity==='route'?ctx.operations.routes:entity==='subroute'?ctx.operations.subroutes:entity==='bus'?ctx.operations.buses:ctx.operations.trips;
      const head=table.querySelector('thead tr'); if(head)head.insertAdjacentHTML('beforeend','<th>الإجراءات</th>');
      [...table.querySelectorAll('tbody tr')].forEach((row,index)=>{const item=items[index];if(!item)return;if(entity==='subroute'&&!isSuper&&!item.company_id){row.insertAdjacentHTML('beforeend','<td><span class="muted">مقطع مشترك</span></td>');return;}const active=entity==='city'?Number(item.is_active)===1:entity==='trip'?item.status==='open':item.status==='active';const statusLabel=active?'إيقاف':entity==='trip'?'فتح':'تفعيل';const nextStatus=entity==='company'?(active?'suspended':'active'):entity==='trip'?(active?'cancelled':'open'):(active?'inactive':'active');row.insertAdjacentHTML('beforeend',`<td><div class="entity-actions" style="display:flex;gap:6px;flex-wrap:wrap">${entity==='company'?`<button class="btn btn-outline btn-sm" data-company-gallery-view="${item.id}">عرض الصور</button>`:''}<button class="btn btn-outline btn-sm" data-entity-edit="${entity}" data-entity-id="${item.id}">تعديل</button><button class="btn btn-outline btn-sm" data-entity-status="${entity}" data-entity-id="${item.id}" data-next-status="${nextStatus}">${statusLabel}</button><button class="btn btn-danger-outline btn-sm" data-entity-delete="${entity}" data-entity-id="${item.id}">حذف</button></div></td>`);});
      table.querySelectorAll('[data-company-gallery-view]').forEach(button=>button.addEventListener('click',async(event)=>{event.stopPropagation();const selectedItem=items.find(entry=>Number(entry.id)===Number(button.dataset.companyGalleryView));if(!selectedItem)return;const images=(ctx.operations.company_images||[]).filter(image=>Number(image.company_id)===Number(selectedItem.id));openCompanyGalleryModal(selectedItem,images);}));
      table.querySelectorAll('[data-entity-edit],[data-entity-status],[data-entity-delete]').forEach(button=>button.addEventListener('click',(event)=>{event.stopPropagation();const selectedItem=items.find(entry=>Number(entry.id)===Number(button.dataset.entityId));if(!selectedItem)return;if(button.dataset.entityEdit){openEntityEditor(entity,selectedItem,ctx);return;}if(button.dataset.entityStatus){openEntityStatusDialog(entity,selectedItem,button.dataset.nextStatus);return;}openEntityDeleteDialog(entity,selectedItem);}));
      table.dataset.entityEnhanced='done';
    };
    let queued=false; const schedule=()=>{if(queued)return;queued=true;setTimeout(()=>{queued=false;syncCompanyForm();enhance().catch(error=>showToast(error.message,'error'));},0);};
    new MutationObserver(schedule).observe(root,{childList:true,subtree:true});
    document.addEventListener('change',(event)=>{if(event.target.id==='company-country')syncCompanyForm();});
    document.addEventListener('click',async(event)=>{
      const galleryButton=event.target.closest('[data-company-gallery-view]'); if(galleryButton){try{const ctx=await operationContext();const company=ctx.operations.companies.find(item=>Number(item.id)===Number(galleryButton.dataset.companyGalleryView));const images=(ctx.operations.company_images||[]).filter(image=>Number(image.company_id)===Number(galleryButton.dataset.companyGalleryView));if(company)openCompanyGalleryModal(company,images);}catch(error){showToast(error.message,'error');}return;}
      const button=event.target.closest('[data-entity-edit],[data-entity-status],[data-entity-delete]'); if(!button)return;
      const entity=button.dataset.entityEdit||button.dataset.entityStatus||button.dataset.entityDelete; const id=Number(button.dataset.entityId); if(!id)return;
      try{
        const ctx=await operationContext(); const items=entity==='company'?ctx.operations.companies:entity==='city'?ctx.operations.cities:entity==='route'?ctx.operations.routes:entity==='subroute'?ctx.operations.subroutes:entity==='bus'?ctx.operations.buses:ctx.operations.trips; const item=items.find(entry=>Number(entry.id)===id); if(!item)throw new Error('تعذر العثور على بيانات العنصر.');
        if(button.dataset.entityEdit){openEntityEditor(entity,item,ctx);return;}
        if(button.dataset.entityStatus){openEntityStatusDialog(entity,item,button.dataset.nextStatus);return;}
        openEntityDeleteDialog(entity,item);
      }catch(error){showToast(error.message,'error');}
    });
  }
  function parseCityTranslations(item){
    if(!item)return {};
    if(item.translations&&typeof item.translations==='object')return item.translations;
    const raw=item.translations_json;
    if(typeof raw==='string'&&raw.trim()){
      try{const parsed=JSON.parse(raw);return parsed&&typeof parsed==='object'?parsed:{};}catch{return {};}
    }
    return {};
  }
  function cityTranslationFields(languages,item){
    const list=Array.isArray(languages)?languages:[];
    if(!list.length)return `<div class="field"><label>اسم المدينة</label><input name="name_ar" required value="${esc(item?.name_ar||'')}" placeholder="مثال: ذمار"></div>`;
    const defaultLang=list.find(lang=>Number(lang.is_default)===1)||list[0];
    const stored=parseCityTranslations(item);
    return list.map(lang=>{
      const code=String(lang.code||'').toLowerCase();
      const label=`اسم المدينة — ${esc(lang.name_native||code)}`;
      if(String(defaultLang.code||'').toLowerCase()===code){
        return `<div class="field"><label>${label}</label><input name="name_ar" required value="${esc(item?.name_ar||'')}" placeholder="مثال: ذمار"></div>`;
      }
      return `<div class="field"><label>${label}</label><input name="translations[${esc(code)}]" value="${esc(stored[code]||'')}" placeholder="اكتب اسم المدينة بهذه اللغة"></div>`;
    }).join('');
  }
  function collectCityBody(form){
    const entries=Object.fromEntries(new FormData(form));
    const translations={};
    Object.keys(entries).forEach(key=>{
      const match=key.match(/^translations\[([a-z]{2}(?:-[a-z]{2})?)\]$/i);
      if(match){const value=String(entries[key]||'').trim();if(value)translations[match[1].toLowerCase()]=value;delete entries[key];}
    });
    entries.translations=translations;
    return entries;
  }
  function openEntityEditor(entity,item,ctx){
    const selected=(value,current)=>String(value)===String(current)?'selected':'';
    const cityOptions=ctx.catalog.cities.map(city=>`<option value="${city.id}" data-country="${city.country_id}" ${selected(city.id,entity==='company'?item.city_id:item.origin_city_id)}>${esc(city.name_ar)}</option>`).join('');
    const currencyOptions=ctx.catalog.currencies.map(currency=>`<option value="${currency.id}" ${selected(currency.id,entity==='company'?item.base_currency_id:item.currency_id)}>${esc(currency.code)} — ${esc(currency.name_ar)}</option>`).join('');
    let fields=''; let title='';
    if(entity==='company'){
      title='تعديل الشركة';
      fields=`<div class="field"><label>الاسم القانوني</label><input name="legal_name" required value="${esc(item.legal_name)}"></div><div class="field"><label>الاسم التجاري</label><input name="trade_name" required value="${esc(item.trade_name)}"></div><div class="field"><label>الدولة</label><select name="country_id" id="company-country" required>${ctx.catalog.countries.map(country=>`<option value="${country.id}" ${selected(country.id,item.country_id)}>${esc(country.name_ar)}</option>`).join('')}</select></div><div class="field"><label>المدينة</label><select name="city_id" id="company-city" required>${cityOptions}</select></div><div class="field"><label>العملة الأساسية</label><select name="base_currency_id" required>${currencyOptions}</select></div><div class="field"><label>الهاتف</label><input name="phone" value="${esc(item.phone||'')}"></div><div class="field"><label>البريد الإلكتروني</label><input name="email" type="email" value="${esc(item.email||'')}"></div><div class="field wide"><label>العنوان</label><textarea name="address" rows="2" placeholder="عنوان الشركة">${esc(item.address||'')}</textarea></div><div class="field wide company-edit-media-preview"><label>وسائط الشركة الحالية</label><div class="company-edit-media-grid">${item.logo_path?`<figure><img src="${mediaPath(item.logo_path)}" alt="شعار الشركة"><figcaption>الشعار</figcaption></figure>`:`<span class="muted">لا يوجد شعار</span>`}${item.cover_image_path?`<figure><img src="${mediaPath(item.cover_image_path)}" alt="الصورة التعريفية"><figcaption>الصورة التعريفية</figcaption></figure>`:`<span class="muted">لا توجد صورة تعريفية</span>`}${(ctx.operations.company_images||[]).filter(image=>Number(image.company_id)===Number(item.id)).sort((a,b)=>Number(a.image_order)-Number(b.image_order)).map(image=>`<figure><img src="${mediaPath(image.image_path)}" alt="صورة المعرض ${image.image_order}"><figcaption>معرض ${image.image_order}</figcaption></figure>`).join('')||'<span class="muted">لا توجد صور معرض</span>'}</div><small class="muted">اختر أي ملف من خيارات الاستبدال أدناه لتحديث الصورة المقابلة مباشرة.</small></div>`;
    }else if(entity==='city'){
      title='تعديل المدينة';
      fields=`${cityTranslationFields(ctx.catalog.languages||[],item)}<p class="muted wide">يمكنك تعديل اسم المدينة بكل لغة نشطة في النظام. يبقى ربط المدينة بالدولة كما هو لحماية البيانات التشغيلية.</p>`;
    }else if(entity==='route'){
      title='تعديل المسار الرئيسي';
      fields=`<div class="field"><label>رمز المسار</label><input name="code" required value="${esc(item.code)}"></div><div class="field"><label>اسم المسار</label><input name="name_ar" required value="${esc(item.name_ar)}"></div><p class="muted wide">يمكن تعديل الاسم والرمز فقط؛ تبقى المدن والمقاطع والأسعار كما هي لحماية بيانات التشغيل.</p>`;
    }else if(entity==='subroute'){
      title='تعديل المسار الفرعي';
      const destinationOptions=ctx.catalog.cities.map(city=>`<option value="${city.id}" ${selected(city.id,item.destination_city_id)}>${esc(city.name_ar)}</option>`).join('');
      fields=`<div class="field"><label>مدينة الانطلاق</label><select name="origin_city_id" required>${cityOptions}</select></div><div class="field"><label>مدينة الوصول</label><select name="destination_city_id" required>${destinationOptions}</select></div><div class="field"><label>العملة</label><select name="currency_id" required>${currencyOptions}</select></div><div class="field"><label>السعر</label><input name="amount" type="number" min="0.01" step="0.01" required value="${esc(item.amount)}"></div>${timeField('origin_departure_time','وقت المغادرة',item.origin_departure_time)}${timeField('destination_arrival_time','وقت الحضور',item.destination_arrival_time)}`;
    }else if(entity==='bus'){
      title='تعديل الباص';
      fields=`<div class="field"><label>اسم الباص</label><input name="name_ar" required value="${esc(item.name_ar)}"></div><div class="field"><label>رقم الباص</label><input name="bus_number" required value="${esc(item.bus_number)}"></div><div class="field"><label>رقم اللوحة</label><input name="plate_number" required value="${esc(item.plate_number)}"></div><div class="field"><label>الفئة</label><input name="bus_type" value="${esc(item.bus_type||'standard')}"></div><p class="muted wide">لا يمكن تعديل عدد المقاعد بعد الإنشاء حفاظًا على مخطط المقاعد.</p>`;
    }else{
      title='تعديل الرحلة';
      fields=`<div class="field"><label>رقم الرحلة</label><input name="trip_number" required value="${esc(item.trip_number)}"></div><div class="field"><label>المغادرة</label><input name="departure_at" type="datetime-local" required value="${esc(String(item.departure_at||'').replace(' ','T').slice(0,16))}"></div><div class="field"><label>الوصول</label><input name="arrival_at" type="datetime-local" required value="${esc(String(item.arrival_at||'').replace(' ','T').slice(0,16))}"></div><p class="muted wide">لا يمكن تعديل المسار أو الباص هنا، ولا تعديل موعد رحلة لديها حجوزات.</p>`;
    }
    const backdrop=modal(`<h3>${title}</h3><p class="muted">احفظ التعديلات لتحديث البيانات المباشرة.</p><form id="entity-edit-form" class="form-grid">${fields}<div class="field wide"><button class="btn btn-primary" type="submit">حفظ التعديلات</button></div></form>`,'entity-editor');
    $('#entity-edit-form',backdrop)?.addEventListener('submit',async(event)=>{event.preventDefault();try{const body=entity==='city'?collectCityBody(event.currentTarget):Object.fromEntries(new FormData(event.currentTarget));if(entity==='trip')['departure_at','arrival_at'].forEach(field=>{if(String(body[field]||'').includes('T'))body[field]=`${String(body[field]).replace('T',' ')}:00`;});const resources={company:'companies',city:'cities',route:'routes',subroute:'subroutes',bus:'buses',trip:'trips'};const pages={company:'companies',city:'cities',route:'routes',subroute:'route_stops',bus:'buses',trip:'trips'};await api(`admin/${resources[entity]}/${item.id}`,{method:'PUT',body:JSON.stringify(body)});closeModal();showToast('تم حفظ التعديلات.','success');loadDashboardPage(pages[entity]);}catch(error){showToast(error.message,'error');}});
  }
  const baseOpenEntityEditorWithLocationMedia = openEntityEditor;
  openEntityEditor = function(entity,item,ctx){
    baseOpenEntityEditorWithLocationMedia(entity,item,ctx);
    if(entity==='subroute'){
      const backdrop=$('.modal-backdrop');const form=$('#entity-edit-form',backdrop);const submitField=form?.querySelector('.field.wide');
      if(!form||!submitField)return;
      const selectedStatus=item.status==='inactive'?'inactive':'active';
      const financial=ctx.canManageFinance?`<div class="field"><label>سعر الشركة علينا</label><input name="company_amount" type="number" min="0" step="0.01" value="${esc(item.company_amount??0)}"><small>التكلفة المستحقة لشركة النقل.</small></div><div class="field"><label>هامش الربح</label><output class="subroute-profit" data-subroute-profit></output><small>يُحسب تلقائيًا ولا يُحفظ كحقل مستقل.</small></div>`:'';
      submitField.insertAdjacentHTML('beforebegin',`${financial}<div class="field"><label>الحالة</label><select name="status"><option value="active" ${selectedStatus==='active'?'selected':''}>نشط</option><option value="inactive" ${selectedStatus==='inactive'?'selected':''}>غير نشط</option></select></div><div class="field wide schedule-note"><b>⏱ تنبيه الوقت</b><small>يتم تعبئة وقت المغادرة تلقائيًا بعد 30 دقيقة ويمكن تعديله. لا يعاد حسابه عند فتح النموذج؛ يعاد فقط عند تغيير وقت الحضور.</small></div>`);
      const sale=form.querySelector('[name="amount"]');const cost=form.querySelector('[name="company_amount"]');const output=form.querySelector('[data-subroute-profit]');
      const renderProfit=()=>{if(!sale||!cost||!output)return;const margin=(Number(sale.value)||0)-(Number(cost.value)||0);output.textContent=`هامش الربح: ${margin.toLocaleString('ar-YE',{minimumFractionDigits:2,maximumFractionDigits:2})}`;output.classList.toggle('is-loss',margin<0);output.title=margin<0?'تحذير: سعر البيع أقل من سعر الشركة وقد ينتج عنه خسارة.':'';};
      sale?.addEventListener('input',renderProfit);cost?.addEventListener('input',renderProfit);renderProfit();bindSubrouteTimeSuggestion(form);return;
    }
    if(entity==='bus'){
      const backdrop=$('.modal-backdrop');const form=$('#entity-edit-form',backdrop);const type=form?.querySelector('[name="bus_type"]')?.closest('.field');
      if(!form||!type)return;
      // القيم القديمة VIP/tourist/tourism تعني «سياحي»؛ نحوّلها للعرض حتى لا يظهر باص سياحي مطابقًا لاقتصادي.
      const isTouristType=['vip','tourist','tourism','سياحي'].includes(String(item.bus_type||'').toLowerCase().trim());
      type.innerHTML=`<label>نوع الباص</label><select name="bus_type" required><option value="standard" ${isTouristType?'':'selected'}>اقتصادي</option><option value="tourist" ${isTouristType?'selected':''}>سياحي</option></select>`;
      type.insertAdjacentHTML('afterend',`<div class="bus-feature-grid"><label class="checkbox-line bus-feature-toggle"><input type="checkbox" name="is_air_conditioned" value="1" ${Number(item.is_air_conditioned)?'checked':''}> ❄️ باص مكيف</label><label class="checkbox-line bus-feature-toggle"><input type="checkbox" name="has_usb_charging" value="1" ${Number(item.has_usb_charging)?'checked':''}> 🔌 شحن USB</label><label class="checkbox-line bus-feature-toggle"><input type="checkbox" name="has_wifi" value="1" ${Number(item.has_wifi)?'checked':''}> 📶 واي فاي</label><label class="checkbox-line bus-feature-toggle"><input type="checkbox" name="has_toilet" value="1" ${Number(item.has_toilet)?'checked':''}> 🚻 دورة مياه</label><label class="checkbox-line bus-feature-toggle"><input type="checkbox" name="has_entertainment" value="1" ${Number(item.has_entertainment)?'checked':''}> 📺 شاشة وترفيه</label><label class="checkbox-line bus-feature-toggle"><input type="checkbox" name="has_power_outlet" value="1" ${Number(item.has_power_outlet)?'checked':''}> ⚡ منفذ كهرباء</label><label class="checkbox-line bus-feature-toggle"><input type="checkbox" name="has_seat_belts" value="1" ${Number(item.has_seat_belts)?'checked':''}> 🛡️ أحزمة أمان</label></div>`);
      return;
    }
    if(entity!=='company')return;
    const backdrop=$('.modal-backdrop');const form=$('#entity-edit-form',backdrop);const mediaPreview=$('.company-edit-media-preview',form);
    if(!form||!mediaPreview)return;
    syncCompanyForm();
    mediaPreview.insertAdjacentHTML('beforebegin',`<div class="field"><label>خط العرض (اختياري)</label><input name="latitude" type="number" min="-90" max="90" step="0.0000001" inputmode="decimal" value="${esc(item.latitude??'')}" placeholder="15.3694"></div><div class="field"><label>خط الطول (اختياري)</label><input name="longitude" type="number" min="-180" max="180" step="0.0000001" inputmode="decimal" value="${esc(item.longitude??'')}" placeholder="44.1910"></div>`);
    mediaPreview.insertAdjacentHTML('beforeend',`<div class="company-edit-replace-grid"><label class="file-picker"><span>استبدال الشعار</span><input name="company_logo" type="file" accept="image/jpeg,image/png,image/webp"></label><label class="file-picker"><span>استبدال الصورة التعريفية</span><input name="company_cover" type="file" accept="image/jpeg,image/png,image/webp"></label><label class="file-picker company-gallery-bulk-picker"><span>استبدال صور المعرض — اختر حتى ٦ دفعة واحدة</span><input name="company_gallery_files" type="file" accept="image/jpeg,image/png,image/webp" multiple><div class="company-gallery-selection" data-company-gallery-selection></div></label></div><small class="muted">اختر الصور التي تريد استبدالها فقط؛ تُرتب الصور الجديدة تلقائيًا من 1 إلى 6.</small>`);
    bindCompanyLocationMap(form);
    form.addEventListener('submit',async(event)=>{event.preventDefault();event.stopImmediatePropagation();const submit=$('button[type="submit"]',form);if(submit)submit.disabled=true;try{const data=new FormData(form);const galleryFiles=Array.from(form.querySelector('[name="company_gallery_files"]')?.files||[]).filter(file=>file.size>0).slice(0,6);const body=Object.fromEntries([...data.entries()].filter(([key])=>!['company_logo','company_cover','company_gallery_files','location_query'].includes(key)));await api(`admin/companies/${item.id}`,{method:'PUT',body:JSON.stringify(body)});const failed=[];for(const [slot,file,label] of [['logo',data.get('company_logo'),'الشعار'],['cover',data.get('company_cover'),'الصورة التعريفية']]){if(file instanceof File&&file.size>0){try{await uploadMedia(`admin/companies/${item.id}/media`,slot,file);}catch(error){failed.push(label);}}}for(const [index,file] of galleryFiles.entries()){try{await uploadMedia(`admin/companies/${item.id}/gallery`,'gallery',file,{image_order:index+1});}catch(error){failed.push(`صورة المعرض ${index+1}`);}}closeModal();showToast(failed.length?`تم حفظ التعديل، وتعذر رفع ${failed.join(' و')}.`:'تم حفظ التعديل والوسائط المختارة.',failed.length?'error':'success');loadDashboardPage('companies');}catch(error){showToast(error.message,'error');}finally{if(submit)submit.disabled=false;}},{capture:true});
  };
  function entityDisplayLabel(entity,item){
    return entity==='company'?item.trade_name:entity==='city'?item.name_ar:entity==='route'?item.name_ar:entity==='subroute'?`${item.origin_city_name} ← ${item.destination_city_name}`:entity==='bus'?item.bus_number:item.trip_number;
  }
  function openEntityStatusDialog(entity,item,nextStatus){
    const label=entityDisplayLabel(entity,item);
    const isActivation=nextStatus==='active'||nextStatus==='open';
    const action=nextStatus==='open'?'فتح الرحلة':nextStatus==='cancelled'?'إيقاف الرحلة':isActivation?'تفعيل العنصر':'إيقاف العنصر';
    const resources={company:'companies',city:'cities',route:'routes',subroute:'subroutes',bus:'buses',trip:'trips'};
    const pages={company:'companies',city:'cities',route:'routes',subroute:'route_stops',bus:'buses',trip:'trips'};
    const warning=isActivation?'سيظهر العنصر مجددًا في الاختيارات والبحث المستقبلية بحسب صلاحياته.':'سيُمنع العنصر من الاستخدام المستقبلي، مع بقاء البيانات والرحلات والحجوزات التاريخية محفوظة.';
    const backdrop=modal(`<h3>تأكيد ${action}</h3><p>هل تريد <strong>${action}</strong> للعنصر <strong>${esc(label)}</strong>؟</p><p class="muted">${warning}</p><div class="confirm-actions"><button class="btn ${isActivation?'btn-primary':'btn-danger'}" id="entity-status-confirm">تأكيد ${action}</button><button class="btn btn-outline" id="entity-status-cancel">إلغاء</button></div>`,'entity-status-dialog');
    $('#entity-status-cancel',backdrop)?.addEventListener('click',closeModal);
    $('#entity-status-confirm',backdrop)?.addEventListener('click',async()=>{try{await api(`admin/${resources[entity]}/${item.id}/status`,{method:'PUT',body:JSON.stringify({status:nextStatus})});closeModal();showToast('تم تحديث الحالة.','success');loadDashboardPage(pages[entity]);}catch(error){showToast(error.message,'error');}});
  }
  function openEntityDeleteDialog(entity,item){
    const label=entity==='company'?item.trade_name:entity==='city'?item.name_ar:entity==='route'?item.name_ar:entity==='subroute'?`${item.origin_city_name} ← ${item.destination_city_name}`:entity==='bus'?item.bus_number:item.trip_number;
    const backdrop=modal(`<h3>تأكيد حذف العنصر</h3><p>سيُحذف <strong>${esc(label)}</strong> فقط إن لم يكن مرتبطًا بسجل تشغيلي أو رحلة أو حجز. عند وجود ارتباطات، استخدم الإيقاف بدلًا من الحذف.</p><div style="display:flex;gap:10px;flex-wrap:wrap"><button class="btn btn-danger" id="entity-delete-confirm">حذف نهائي</button><button class="btn btn-outline" id="entity-delete-cancel">إلغاء</button></div>`,'entity-delete-dialog');
    $('#entity-delete-cancel',backdrop)?.addEventListener('click',closeModal);
    $('#entity-delete-confirm',backdrop)?.addEventListener('click',async()=>{try{const resources={company:'companies',city:'cities',route:'routes',subroute:'subroutes',bus:'buses',trip:'trips'};const pages={company:'companies',city:'cities',route:'routes',subroute:'route_stops',bus:'buses',trip:'trips'};await api(`admin/${resources[entity]}/${item.id}`,{method:'DELETE'});closeModal();showToast('تم حذف العنصر غير المرتبط.','success');loadDashboardPage(pages[entity]);}catch(error){showToast(error.message,'error');}});
  }
  let dashboardLogoRefreshToken = Date.now();
  function dashboardLogoUrl() {
    const path = String(state.settings?.logo_path || '').replace(/^\/+/, '');
    if (!/^uploads\/[a-z0-9_/-]+\.(?:jpe?g|png|webp)$/i.test(path)) return '';
    return `../${path}?v=${encodeURIComponent(String(dashboardLogoRefreshToken))}`;
  }
  function syncDashboardBrand() {
    const emblem = root?.querySelector('[data-brand-emblem]');
    if (!emblem) return;
    let image = emblem.querySelector('.template-brand-emblem-image');
    const source = dashboardLogoUrl();
    if (source) {
      if (!image) {
        image = document.createElement('img');
        image.className = 'template-brand-emblem-image';
        image.alt = '';
        image.setAttribute('aria-hidden', 'true');
        image.decoding = 'async';
        emblem.insertBefore(image, emblem.firstChild);
      }
      emblem.classList.remove('is-missing');
      image.hidden = false;
      image.onerror = () => { image.hidden = true; emblem.classList.add('is-missing'); };
      if (image.getAttribute('src') !== source) image.setAttribute('src', source);
    } else {
      image?.remove();
      emblem.classList.add('is-missing');
    }
    const label = root.querySelector('.template-brand-text');
    if (label) label.textContent = role === 'agent' ? 'بوابة الوكيل' : String(state.settings?.site_name || state.settings?.site_name_ar || 'منصة الحجوزات');
  }
  let systemSetupMenuItems = [];
  let accountMenuItems = [];
  function openSystemSetupMenu(){window.location.assign('system_setup.php');}
  function openAccountsMenu(){window.location.assign('accounts.php');}
  function dashboardSidebar(active = 'home') { const agent = role==='agent'; const brandLabel=agent?'بوابة الوكيل':String(state.settings?.site_name||state.settings?.site_name_ar||'منصة الحجوزات'); const menu = agent ? [['home','▦','لوحة التحكم'],['bookings','▣','حجوزاتي'],['book_trip','＋','حجز رحلة جديدة'],['requests','▥','جميع طلباتي'],['account_statement','↔','كشف الحساب'],['wallet','◈','الرصيد والحد الائتماني'],['payments','▤','سجل المدفوعات'],['profile','♙','الملف الشخصي'],['settings','⚙','الإعدادات']] : [['home','▦','لوحة التحكم'],['bookings','▣','الحجوزات'],['operations','⚙','ملخص التشغيل'],['accounts','♧','إدارة الحسابات'],['system_setup','▦','تعديل تصميم الموقع'],['countries','⊕','الدول'],['cities','⌖','المدن'],['currencies','¤','العملات'],['exchange_rates','⇄','أسعار الصرف'],['companies','◉','الشركات'],['company_cities','⌖','مدن الشركة'],['company_currencies','¤','عملات الشركة'],['routes','↔','المسارات الرئيسية'],['route_stops','⌘','المسارات الفرعية'],['stations','⌖','محطات التشغيل'],['buses','🚌','الباصات'],['drivers','🧑✈️','السائقون'],['trips','◷','الرحلات'],['agents','♙','الوكلاء'],['agent_finance','◈','إعدادات الوكلاء المالية'],['agent_credit','＋','شحن رصيد الوكيل'],['agent_transactions','↔','كشف حساب الوكيل'],['agent_requests','⇄','طلبات الوكلاء'],['fee_policy','⚖','سياسات الغرامات'],['company_finance','▥','كشف حساب الشركة'],['company_finance_ops','▤','السندات والمصروفات'],['accounting','∑','المحاسبة المتكاملة'],['company_staff','♙','موظفو الشركة'],['audit_log','❐','سجل التدقيق'],['payments','▤','المدفوعات'],['payment_settings','⚙','إعدادات الدفع'],['customers','♧','العملاء'],['manage','☷','المستخدمون'],['permissions','⚿','الصلاحيات'],['settings','⚙','الإعدادات'],['cms','📄','إدارة المحتوى'],['otp_settings','✓','إعدادات OTP'],['android_app','📱','إدارة تطبيق Android'],['languages','文','إدارة اللغات'],['translations','文','الترجمة المركزية'],['banks','▤','إدارة البنوك'],['contact_messages','✉','رسائل اتصل بنا'],['reports','◔','التقارير'],['tickets','▤','التذاكر'],['notifications','♢','الإشعارات']]; const permissionMap={companies:['manage_companies'],company_cities:['manage_company_cities','manage_settings'],company_currencies:['manage_company_currencies','manage_settings'],countries:['manage_countries'],cities:['manage_countries'],routes:['manage_routes'],route_stops:['manage_routes'],stations:['manage_routes'],buses:['manage_buses'],drivers:['manage_trips','manage_buses'],trips:['manage_trips'],currencies:['manage_settings'],exchange_rates:['manage_settings'],agents:['manage_agents'],agent_finance:['manage_agents'],agent_credit:['manage_agents'],agent_transactions:['manage_agents'],agent_requests:['manage_agent_requests','approve_agent_requests','manage_platform_requests','view_request_status'],fee_policy:['manage_fee_policies','manage_platform_policies'],agent_reports:['view_agent_reports','view_company_reports'],company_finance:['view_financial_reports','manage_payments'],company_finance_ops:['manage_company_finance','view_company_finance','manage_payments'],accounting:['manage_payments','view_financial_reports','view_company_finance'],company_staff:['manage_company_staff','manage_users'],audit_log:['view_company_audit','manage_users'],payments:['manage_payments'],payment_settings:['manage_settings'],customers:['manage_users'],manage:['manage_users'],permissions:['manage_roles_permissions'],settings:['manage_settings'],cms:['cms.view','cms.pages.manage','cms.media.manage','cms.menus.manage','cms.seo.manage','cms.settings.manage','manage_settings'],otp_settings:['manage_settings'],android_app:['manage_android_app'],languages:['languages.view'],translations:['translations.view'],banks:['manage_settings'],contact_messages:['manage_settings'],reports:['view_reports'],bookings:['view_all_bookings','view_company_bookings'],tickets:['view_all_bookings','view_company_bookings']}; const setupIds=new Set(['countries','cities','buses','drivers','settings','otp_settings','manage','permissions']); const accountIds=new Set(['customers','agents','agent_finance','agent_credit','agent_transactions','agent_requests','company_staff','audit_log','company_finance','company_finance_ops','accounting','payments','currencies','exchange_rates','payment_settings','banks']); const pageMap={home:'admin.php',countries:'countries.php',companies:'companies.php',cities:'cities.php',routes:'main_routes.php',route_stops:'sub_routes.php',stations:'stations.php',currencies:'currencies.php',exchange_rates:'exchange-rates.php',buses:'buses.php',drivers:'drivers.php',trips:'trips.php',bookings:'bookings.php',tickets:'tickets.php',customers:'customers.php',agents:'agents.php',agent_finance:'agent-finance.php',agent_credit:'agent-credit.php',agent_transactions:'agent-transactions.php',agent_requests:'agent-requests.php',company_finance:'company-finance.php',company_finance_ops:'company-finance-ops.php',accounting:'accounting.php',company_staff:'company-staff.php',audit_log:'audit.php',payments:'payments.php',payment_settings:'payment_settings.php',wallet:'agent_balances.php',transactions:'financial.php',reports:'reports.php',manage:'users.php',permissions:'permissions.php',settings:'settings.php',cms:'cms.php',otp_settings:'otp_settings.php',android_app:'android_app.php',languages:'languages.php',translations:'translations.php',banks:'banks.php',contact_messages:'contact_messages.php',notifications:'notifications.php',fee_policy:'financial-penalty-policies.php'}; window.BusAdminPageMap=pageMap; const canShow=(id)=>{if(agent)return true;if(superAdminOnlyPages.has(id)&&!state.user?.roles.includes('super_admin'))return false;if(!permissionMap[id]||state.user?.roles.includes('super_admin'))return true;return permissionMap[id].some((permission)=>state.user?.permissions.includes(permission));}; systemSetupMenuItems=menu.filter(([id])=>setupIds.has(id)&&canShow(id)); accountMenuItems=menu.filter(([id])=>accountIds.has(id)&&canShow(id)); window.BusAdminSidebarSearchItems=menu.filter(([id])=>canShow(id)).map(([id,,label])=>({id,label})); const item=(id,icon,label)=>{if(id==='system_setup')return `<button type="button" class="template-nav-btn ${active==='system_setup'||setupIds.has(active)?'active':''}" data-system-setup title="تعديل تصميم الموقع"><span class="template-nav-icon">${icon}</span><span class="template-nav-label">${label}</span></button>`;if(id==='accounts')return `<button type="button" class="template-nav-btn ${active==='accounts'||accountIds.has(active)?'active':''}" data-accounts title="إدارة الحسابات"><span class="template-nav-icon">${icon}</span><span class="template-nav-label">${label}</span></button>`; const href=agent?agentPageUrl(id):(fixedAdminPage&&pageMap[id]?pageMap[id]:'');const tag=href?'a':'button';const badge=['bookings','customers'].includes(id)?`<span class="template-nav-badge" data-sidebar-badge="${id}" aria-label="عدد العناصر الجديدة" hidden>0</span>`:'';return `<${tag} ${href?`href="${href}"`:''} class="template-nav-btn ${active===id?'active':''}" data-dash="${id}" title="${label}"><span class="template-nav-icon">${icon}</span><span class="template-nav-label">${label}</span>${badge}</${tag}>`;}; const visibleMenu=menu.filter(([id])=>canShow(id)&&(!setupIds.has(id)||id==='system_setup')&&(!accountIds.has(id)||id==='accounts')); const groups = agent ? [
      ['الرئيسية',['home']],
      ['الحجوزات والطلبات',['bookings','book_trip','requests']],
      ['الحسابات',['account_statement','wallet','payments']],
      ['حسابي',['profile','settings']]
    ] : [
      ['الرئيسية',['home','bookings','operations']],
      ['الرحلات والتشغيل',['countries','cities','currencies','exchange_rates','companies','company_cities','company_currencies','routes','route_stops','stations','buses','trips']],
      ['إدارة الحسابات',['accounts']],
      ['المالية والشركات',['fee_policy','payment_settings','reports']],
      ['خدمة العملاء',['tickets','contact_messages','notifications']],
      ['إدارة المحتوى',['cms']],
      ['إعدادات النظام',['system_setup','settings','otp_settings','android_app','languages','translations','banks']]
    ]; const groupedNav=groups.map(([heading,ids])=>{const links=visibleMenu.filter(([id])=>ids.includes(id));return links.length?`<section class="template-nav-group"><div class="template-nav-group-title">${heading}</div><nav aria-label="${heading}">${links.map(([id,icon,label])=>item(id,icon,label)).join('')}</nav></section>`:'';}).join(''); return `<aside class="template-sidebar" id="sidebar"><div class="template-brand"><span class="template-brand-emblem is-missing" data-brand-emblem><span class="template-brand-emblem-fallback" aria-hidden="true">🚌</span></span><span class="template-brand-text">${esc(brandLabel)}</span></div><div class="template-sidebar-search"><label for="sidebar-nav-search"><i class="bi bi-search" aria-hidden="true"></i><input id="sidebar-nav-search" type="search" placeholder="ابحث عن مسار…" autocomplete="off" aria-label="ابحث عن مسار في القائمة" aria-controls="sidebar-nav-results"></label><div id="sidebar-nav-results" class="sidebar-nav-results" role="listbox" hidden></div></div><div class="template-section-label">${agent?'أقسام لوحة الوكيل':'إدارة المنصة'}</div><div class="template-sidebar-groups">${groupedNav}</div><div class="template-sidebar-spacer"></div><div class="template-section-label">الجلسة</div><nav aria-label="إدارة الجلسة"><a class="template-nav-btn" href="${agent?'logout.php':(fixedAdminPage?'../logout.php':'logout.php')}"><span class="template-nav-icon">↩</span><span class="template-nav-label">تسجيل الخروج</span></a></nav></aside>`; }
  // اسم المسار الرئيسي في القائمة هو «تهيئة النظام»؛ تبويب التصميم يبقى داخل الصفحة فقط.
  const renderSystemSetupSidebar = dashboardSidebar;
  dashboardSidebar = (...args) => renderSystemSetupSidebar(...args).replaceAll('تعديل تصميم الموقع', 'تهيئة النظام');

  function bindSeparatedCreateForm(form,endpoint,host,reload,buildBody){
    form?.addEventListener('submit',async(event)=>{event.preventDefault();try{const body=buildBody?buildBody(form):Object.fromEntries(new FormData(form));await api(endpoint,{method:'POST',body:JSON.stringify(body)});operationContextCache=null;showToast('تم حفظ البيانات التشغيلية.','success');await reload(host);closeModal();}catch(error){showToast(error.message,'error');}});
  }
  function bindCompanyCreateWithMedia(form,host){
    form?.addEventListener('submit',async(event)=>{event.preventDefault();const submit=$('button[type="submit"]',form);if(submit)submit.disabled=true;try{const formData=new FormData(form);const logo=formData.get('company_logo');const cover=formData.get('company_cover');const galleryFiles=Array.from(form.querySelector('[name="company_gallery_files"]')?.files||[]).filter(file=>file.size>0).slice(0,6);const body=Object.fromEntries([...formData.entries()].filter(([key])=>!['company_logo','company_cover','company_gallery_files','location_query'].includes(key)));const {company}=await api('admin/companies',{method:'POST',body:JSON.stringify(body)});if(!company?.id)throw new Error('تم حفظ الشركة لكن تعذر تحديدها لرفع الوسائط.');const failed=[];for(const [slot,file,label] of [['logo',logo,'الشعار'],['cover',cover,'الصورة التعريفية']]){if(file instanceof File&&file.size>0){try{await uploadMedia(`admin/companies/${company.id}/media`,slot,file);}catch(error){failed.push(label);}}}for(const [index,file] of galleryFiles.entries()){try{await uploadMedia(`admin/companies/${company.id}/gallery`,'gallery',file,{image_order:index+1});}catch(error){failed.push(`صورة المعرض ${index+1}`);}}closeModal();if(failed.length){showToast(`تم إنشاء الشركة، لكن تعذر رفع ${failed.join(' و')}. يمكنك إعادة الرفع من بطاقة الشركة.`,'error');}else{showToast('تم إنشاء الشركة وحفظ الوسائط المختارة.','success');}dashboardCompanies(host);}catch(error){showToast(error.message,'error');}finally{if(submit)submit.disabled=false;}});
  }
  function separateCreateForm(host,{formId,title,buttonText,bind,afterOpen}){
    const sourceForm=$(`#${formId}`,host);const sourcePanel=sourceForm?.closest('.panel');if(!sourceForm||!sourcePanel)return;
    const content=sourcePanel.querySelector('.panel-body')?.innerHTML||sourcePanel.innerHTML;
    sourcePanel.remove();
    const titleArea=host.querySelector('.dash-title');if(!titleArea)return;
    const button=document.createElement('button');button.type='button';button.className='btn btn-primary operation-create-button';button.dataset.openCreate=formId;button.textContent=`＋ ${buttonText}`;titleArea.append(button);
    button.addEventListener('click',()=>{try{const backdrop=modal(`<h3>${esc(title)}</h3><p class="muted">أدخل البيانات المطلوبة ثم احفظ. ستبقى صفحة العرض مرتبة في الخلفية.</p><div class="operation-create-fields">${content}</div>`,'operation-create-modal');const form=$(`#${formId}`,backdrop);if(!form)throw new Error('تعذر تجهيز نموذج الإضافة.');afterOpen?.(form,backdrop);bind(form,backdrop);}catch(error){closeModal();showToast(error.message,'error');}});
  }
  function renderDashboard(active='home') { if(!state.user) return renderLoginGate(); const agent = role==='agent'; const permitted = agent?state.user.roles.includes('agent'):state.user.roles.some(r=>['super_admin','company_admin','booking_officer','accountant','support','content_manager'].includes(r)); if(!permitted) return renderLoginGate(); ensureDashboardTemplateStyle(); const meta=dashboardPageMeta[active]||dashboardPageMeta.home; const initial=esc((state.user.full_name||'م').trim().slice(0,1)); const roleLabel=agent?'وكيل':state.user.roles.includes('super_admin')?'مدير رئيسي':state.user.roles.includes('company_admin')?'مدير شركة':state.user.roles.includes('booking_officer')?'موظف حجوزات':state.user.roles.includes('accountant')?'محاسب':state.user.roles.includes('content_manager')?'مدير المحتوى':'موظف دعم'; root.innerHTML=`<div class="dashboard-shell template-dashboard" id="template-dashboard"><div class="template-overlay" id="template-overlay"></div>${dashboardSidebar(active)}<section class="template-main"><header class="template-topbar"><div class="template-topbar-group"><button class="template-icon-btn template-menu-toggle" id="menu-toggle" aria-label="فتح القائمة">☰</button><button class="template-icon-btn template-sidebar-toggle" id="template-sidebar-toggle" aria-label="طي القائمة">▤</button><div><h1 id="template-page-title">${meta[0]}</h1><p class="template-breadcrumb" id="template-page-breadcrumb">${meta[1]}</p></div></div><div class="template-topbar-group"><label class="template-search"><span>⌕</span><input id="dashboard-quick-search" placeholder="انتقال سريع إلى قسم…" autocomplete="off"></label>${agent?`<button class="template-icon-btn template-wallet-btn" id="agent-wallet-button" aria-label="الرصيد والحد الائتماني" title="الرصيد والحد الائتماني"><i class="bi bi-cash-coin" aria-hidden="true"></i></button>`:''}<button class="template-icon-btn" id="template-theme-toggle" aria-label="تبديل الوضع">◐</button><button class="template-icon-btn" id="template-fullscreen-toggle" aria-label="تكبير لوحة التحكم" title="تكبير لوحة التحكم"><i class="bi bi-arrows-fullscreen" aria-hidden="true"></i></button><button class="template-icon-btn template-notification" id="open-notifications" aria-label="الإشعارات"><span aria-hidden="true">♢</span><b class="notification-badge" id="notification-badge" hidden>0</b></button><button class="template-user" id="template-user-menu" type="button"><span class="template-user-avatar">${initial}</span><span class="template-user-info">${esc(state.user.full_name)}<small>${roleLabel}</small></span></button></div></header><main class="dash-page" id="dash-page"></main></section></div>`; const shell=$('#template-dashboard'); syncDashboardBrand(); const sidebar=$('#sidebar'); const overlay=$('#template-overlay'); const setMobileMenu=(open)=>{const isOpen=Boolean(open);sidebar?.classList.toggle('open',isOpen);overlay?.classList.toggle('open',isOpen);document.body.classList.toggle('admin-mobile-menu-open',isOpen);document.documentElement.classList.toggle('admin-mobile-menu-open',isOpen);$('#menu-toggle')?.setAttribute('aria-expanded',String(isOpen));}; const bindSidebarSearch=()=>{const input=$('#sidebar-nav-search');const results=$('#sidebar-nav-results');if(!input||!results)return;const entries=window.BusAdminSidebarSearchItems||[];const paint=()=>{const needle=input.value.trim().toLocaleLowerCase('ar');if(!needle){results.hidden=true;results.innerHTML='';return;}const matches=entries.filter(item=>String(item.label).toLocaleLowerCase('ar').includes(needle)).slice(0,8);results.innerHTML=matches.length?matches.map(item=>`<button type="button" role="option" class="sidebar-search-result" data-sidebar-search-page="${esc(item.id)}"><i class="bi bi-arrow-left-circle" aria-hidden="true"></i><span>${esc(item.label)}</span></button>`).join(''):`<div class="sidebar-search-empty">لا يوجد مسار مطابق</div>`;results.hidden=false;results.querySelectorAll('[data-sidebar-search-page]').forEach(button=>button.addEventListener('click',()=>{const page=button.dataset.sidebarSearchPage;input.value='';results.hidden=true;results.innerHTML='';if(page==='system_setup')return openSystemSetupMenu();if(page==='accounts')return openAccountsMenu();closeMobile();navigateDashboard(page);}));};input.addEventListener('input',paint);input.addEventListener('keydown',event=>{if(event.key==='Escape'){input.value='';paint();return;}if(event.key==='Enter'){const first=results.querySelector('[data-sidebar-search-page]');if(first)first.click();}});document.addEventListener('click',event=>{if(!event.target.closest('.template-sidebar-search')){input.value='';paint();}});}; bindSidebarSearch(); const closeMobile=()=>setMobileMenu(false); $('#menu-toggle')?.setAttribute('aria-expanded','false'); $('#menu-toggle')?.addEventListener('click',()=>setMobileMenu(!sidebar?.classList.contains('open'))); $('#template-sidebar-toggle')?.addEventListener('click',()=>sidebar?.classList.toggle('is-collapsed')); overlay?.addEventListener('click',closeMobile); if(!document.body.dataset.adminMobileMenuBound){document.body.dataset.adminMobileMenuBound='1';document.addEventListener('keydown',(event)=>{if(event.key!=='Escape')return;const current=document.querySelector('#sidebar');if(current?.classList.contains('open')){current.classList.remove('open');document.querySelector('#template-overlay')?.classList.remove('open');document.body.classList.remove('admin-mobile-menu-open');document.documentElement.classList.remove('admin-mobile-menu-open');document.querySelector('#menu-toggle')?.setAttribute('aria-expanded','false');}});} $('#template-theme-toggle')?.addEventListener('click',()=>{if(window.RihlaAppleTheme){window.RihlaAppleTheme.toggle();}else{applyAdminTheme(shell.dataset.theme==='dark'?'light':'dark');}}); const applyAdminTheme=(theme)=>{if(window.RihlaAppleTheme){window.RihlaAppleTheme.apply(theme,false);return;}const value=theme==='dark'?'dark':'light';shell.dataset.theme=value;document.body.dataset.theme=value;document.documentElement.dataset.theme=value;try{localStorage.setItem('bus-admin-theme',value);}catch{}}; if(window.RihlaAppleTheme){window.RihlaAppleTheme.sync();}else{applyAdminTheme(localStorage.getItem('bus-admin-theme')==='dark'?'dark':'light');} const fullscreenButton=$('#template-fullscreen-toggle'); const syncFullscreen=()=>{const active=document.fullscreenElement===shell||shell.classList.contains('dashboard-expanded');if(active){fullscreenButton?.setAttribute('aria-label','تصغير لوحة التحكم');fullscreenButton?.setAttribute('title','تصغير لوحة التحكم');if(fullscreenButton)fullscreenButton.innerHTML='<i class="bi bi-fullscreen-exit" aria-hidden="true"></i>'; }else{fullscreenButton?.setAttribute('aria-label','تكبير لوحة التحكم');fullscreenButton?.setAttribute('title','تكبير لوحة التحكم');if(fullscreenButton)fullscreenButton.innerHTML='<i class="bi bi-arrows-fullscreen" aria-hidden="true"></i>';}}; fullscreenButton?.addEventListener('click',async()=>{try{if(document.fullscreenElement===shell){await document.exitFullscreen();}else if(document.fullscreenElement){await document.exitFullscreen();if(shell.requestFullscreen)await shell.requestFullscreen();}else if(shell.requestFullscreen){await shell.requestFullscreen();}else{shell.classList.toggle('dashboard-expanded');}}catch{shell.classList.toggle('dashboard-expanded');}syncFullscreen();}); document.addEventListener('fullscreenchange',syncFullscreen); syncFullscreen(); $('#dashboard-quick-search')?.addEventListener('keydown',(event)=>{if(event.key!=='Enter')return;const query=event.currentTarget.value.trim();const found=Object.entries(dashboardPageMeta).find(([,value])=>value[0].includes(query));if(found){event.currentTarget.value='';navigateDashboard(found[0]);}else if(query)showToast('اكتب اسم قسم مثل: الحجوزات أو التقارير.','info');}); $$('[data-dash]').forEach(button=>button.addEventListener('click',(event)=>{if(button.tagName==='A'){const page=button.dataset.dash;const moduleReady=(page!=='routes'||Boolean(window.BusAdminPages?.routes))&&(page!=='route_stops'||Boolean(window.BusAdminPages?.subroutes))&&(page!=='stations'||Boolean(window.BusAdminPages?.stations));if(!moduleReady)return;event.preventDefault();}closeMobile();navigateDashboard(button.dataset.dash);})); $('#sidebar [data-system-setup]')?.addEventListener('click',()=>{closeMobile();openSystemSetupMenu();}); $('#sidebar [data-accounts]')?.addEventListener('click',()=>{closeMobile();openAccountsMenu();}); $('[data-action="logout"]')?.addEventListener('click',logout); $('#agent-wallet-button')?.addEventListener('click',()=>showAgentWalletQuickView());     $('#open-notifications')?.addEventListener('click',()=>showNotifications(false)); $('#template-user-menu')?.addEventListener('click',showProfileMenu); loadDashboardPage(active); startAdminNotificationPolling(); }

  function toggleSidebar(){ $('#sidebar')?.classList.toggle('open'); $('#template-overlay')?.classList.toggle('open'); }
  const dashTitle=(title, subtitle, action='')=>`<div class="dash-title"><div><h2>${title}</h2><p>${subtitle}</p></div>${action}</div>`;
  async function dashboardAndroidApp(host,navigation=''){
    if(window.RihlaAndroidApp&&typeof window.RihlaAndroidApp.render==='function'){return window.RihlaAndroidApp.render(host);}
    host.innerHTML=`${dashTitle('إدارة تطبيق Android','إدارة الهوية والأقسام والصفحة الرئيسية وإعدادات الاتصال والإصدارات وسجل الأخطاء من الخادم.')}<section class="panel"><div class="panel-body">${empty('تعذّر تحميل وحدة إدارة تطبيق Android. حدّث الصفحة للمحاولة مجددًا.')}</div></section>`;
  }
  async function dashboardOtpSettings(host,navigation=''){
    if(fixedAdminPage==='otp_settings'&&window.RihlaOtpSettings&&typeof window.RihlaOtpSettings.render==='function'){return window.RihlaOtpSettings.render(host,navigation);}
    const response=await api('admin/otp-settings'); const general=response.general||{}; const providers=response.providers||{};
    const checked=(name)=>Number(general[name])===1?'checked':''; const configured=(name)=>Number(providers[name+'_configured'])===1?'مُعدّ مسبقًا — اترك الحقل فارغًا للإبقاء عليه':'اختياري حتى يتم ربط المزود';
    const channelCards=[['whatsapp','واتساب','whatsapp_enabled','bi-whatsapp','رقم الهاتف الدولي'],['sms','رسالة نصية','sms_enabled','bi-chat-text','رقم الهاتف الدولي'],['email','البريد الإلكتروني','email_enabled','bi-envelope','البريد الإلكتروني']];
    const providerSummary=channelCards.map(([id,label,key,icon,help])=>{const ready=Number(providers[`${id}_ready`])===1;return `<article class="otp-provider-summary"><span class="otp-provider-summary-icon"><i class="bi ${icon}" aria-hidden="true"></i></span><div><strong>${label}</strong><small>${help}</small></div><span class="status ${ready?'active':'pending'}">${ready?'مُعدّ':'غير مُعدّ'}</span></article>`;}).join('');
    const providerEditor=`<form id="otp-providers-form" class="otp-provider-editor"><section class="otp-provider-editor-section"><div class="otp-editor-title"><i class="bi bi-whatsapp"></i><div><h3>واتساب OTP</h3><p>لا تُرسل الرسائل إلا بعد تفعيل القناة وربط مزود حقيقي.</p></div></div><div class="form-grid"><div class="field"><label>مزود الخدمة</label><input name="whatsapp_provider" value="${esc(providers.whatsapp_provider||'')}" placeholder="Meta أو مزود متوافق"></div><div class="field"><label>رابط API</label><input name="whatsapp_api_url" type="url" dir="ltr" value="${esc(providers.whatsapp_api_url||'')}" placeholder="https://..."></div><div class="field"><label>رمز API</label><input name="whatsapp_api_token" type="password" autocomplete="new-password" placeholder="${configured('whatsapp_api_token')}"></div><div class="field"><label>معرّف رقم الهاتف</label><input name="whatsapp_phone_number_id" dir="ltr" value="${esc(providers.whatsapp_phone_number_id||'')}"></div><div class="field"><label>اسم القالب اختياري</label><input name="whatsapp_template_name" value="${esc(providers.whatsapp_template_name||'')}"></div><div class="field"><label>لغة القالب</label><input name="whatsapp_language" value="${esc(providers.whatsapp_language||'ar')}"></div></div></section><section class="otp-provider-editor-section"><div class="otp-editor-title"><i class="bi bi-chat-text"></i><div><h3>رسائل SMS</h3><p>اربط واجهة API حقيقية من مزود الرسائل قبل التفعيل.</p></div></div><div class="form-grid"><div class="field"><label>مزود الخدمة</label><input name="sms_provider" value="${esc(providers.sms_provider||'')}" placeholder="اسم مزود SMS"></div><div class="field"><label>رابط API</label><input name="sms_api_url" type="url" dir="ltr" value="${esc(providers.sms_api_url||'')}" placeholder="https://..."></div><div class="field"><label>مفتاح API</label><input name="sms_api_key" type="password" autocomplete="new-password" placeholder="${configured('sms_api_key')}"></div><div class="field"><label>Sender ID</label><input name="sms_sender_id" value="${esc(providers.sms_sender_id||'')}"></div></div></section><section class="otp-provider-editor-section"><div class="otp-editor-title"><i class="bi bi-envelope"></i><div><h3>البريد الإلكتروني OTP</h3><p>يدعم SMTP أو mail() عند توفر إعداد خادم البريد.</p></div></div><div class="form-grid"><div class="field"><label>خادم SMTP</label><input name="smtp_host" dir="ltr" value="${esc(providers.smtp_host||'')}" placeholder="smtp.example.com"></div><div class="field"><label>منفذ SMTP</label><input name="smtp_port" type="number" min="1" max="65535" value="${esc(providers.smtp_port||587)}"></div><div class="field"><label>اسم مستخدم SMTP</label><input name="smtp_username" dir="ltr" value="${esc(providers.smtp_username||'')}"></div><div class="field"><label>كلمة مرور SMTP</label><input name="smtp_password" type="password" autocomplete="new-password" placeholder="${configured('smtp_password')}"></div><div class="field"><label>التشفير</label><select name="smtp_encryption"><option value="none" ${providers.smtp_encryption==='none'?'selected':''}>بدون</option><option value="tls" ${providers.smtp_encryption==='tls'?'selected':''}>TLS</option><option value="ssl" ${providers.smtp_encryption==='ssl'?'selected':''}>SSL</option></select></div><div class="field"><label>بريد الإرسال</label><input name="from_email" type="email" dir="ltr" value="${esc(providers.from_email||'')}"></div><div class="field"><label>اسم المرسل</label><input name="from_name" value="${esc(providers.from_name||'هيّا نسافر')}"></div></div></section><div class="modal-actions"><button class="btn btn-primary" type="submit"><i class="bi bi-check2-circle"></i> حفظ بيانات القنوات</button><span class="settings-save-status" data-otp-provider-status>جاهز للحفظ</span></div></form><div class="otp-provider-tests"><h3>اختبار الإرسال</h3><p class="muted">لن تُرسل أي رسالة فعلية إلا عند الضغط على زر الاختبار وبعد إعداد مزود حقيقي.</p><div class="otp-provider-test-grid"><form class="otp-test-form" data-otp-test="whatsapp"><div class="field"><label>رقم اختبار واتساب</label><input name="destination" type="tel" placeholder="+9677XXXXXXXX" required></div><button class="btn btn-outline" type="submit">اختبار واتساب</button></form><form class="otp-test-form" data-otp-test="sms"><div class="field"><label>رقم اختبار SMS</label><input name="destination" type="tel" placeholder="+9677XXXXXXXX" required></div><button class="btn btn-outline" type="submit">اختبار SMS</button></form><form class="otp-test-form" data-otp-test="email"><div class="field"><label>بريد اختبار</label><input name="destination" type="email" placeholder="name@example.com" required></div><button class="btn btn-outline" type="submit">اختبار البريد</button></form></div></div>`;
    const providerPanel=`<section class="panel otp-provider-panel"><div class="panel-head"><div><h3>قنوات ومزودو OTP</h3><span class="muted">تظهر حالة كل قناة هنا، وتفتح بيانات المزود من زر واحد عند الحاجة.</span></div><button class="btn btn-primary" type="button" data-otp-add-provider><i class="bi bi-plus-lg"></i> إضافة جديد</button></div><div class="panel-body"><div class="otp-provider-summary-grid">${providerSummary}</div></div></section>`;
    host.innerHTML=`${dashTitle('إعدادات OTP','فعّل التحقق بخطوتين للتسجيل والدخول، واختر قنوات الإرسال المتاحة للمستخدمين.')}${navigation}<section class="panel"><div class="panel-head"><h3>الإعدادات العامة</h3><span class="status active">الرمز لا يظهر في الواجهة أو السجل</span></div><div class="panel-body"><form id="otp-settings-form" class="form-grid"><label class="check-field wide"><input type="checkbox" name="enabled" value="1" ${checked('enabled')}> تفعيل OTP للتسجيل والدخول</label><div class="field"><label>عدد أرقام الرمز</label><input name="code_length" type="number" min="4" max="8" value="${esc(general.code_length||6)}" required></div><div class="field"><label>مدة الصلاحية بالدقائق</label><input name="ttl_minutes" type="number" min="1" max="60" value="${esc(general.ttl_minutes||5)}" required></div><div class="field"><label>إعادة الإرسال بعد (ثانية)</label><input name="resend_after_seconds" type="number" min="15" max="3600" value="${esc(general.resend_after_seconds||60)}" required></div><div class="field"><label>الحد الأقصى للمحاولات</label><input name="max_attempts" type="number" min="1" max="10" value="${esc(general.max_attempts||5)}" required></div><div class="field"><label>الحد الأقصى في الساعة</label><input name="max_sends_per_hour" type="number" min="1" max="50" value="${esc(general.max_sends_per_hour||5)}" required></div><div class="field"><label>الحد الأقصى في اليوم</label><input name="max_sends_per_day" type="number" min="1" max="200" value="${esc(general.max_sends_per_day||20)}" required></div><div class="field wide"><label>قنوات الإرسال</label><div class="otp-channel-grid">${channelCards.map(([id,label,key,icon,help])=>`<label class="otp-channel-card"><input type="checkbox" name="${key}" value="1" ${checked(key)}><span><i class="bi ${icon}"></i><b>${label}</b><small>${help}</small></span></label>`).join('')}</div></div><div class="modal-actions wide"><button class="btn btn-primary" type="submit">حفظ إعدادات OTP</button><span class="settings-save-status" data-otp-save-status>جاهز للحفظ</span></div></form></div></section>${providerPanel}<section class="panel"><div class="panel-head"><h3>سجل عمليات OTP</h3><span class="muted">الوجهات مقنّعة ولا يظهر الرمز أو التجزئة.</span></div><div class="panel-body"><div class="table-scroll"><table class="data-table"><thead><tr><th>العملية</th><th>المستخدم</th><th>الهاتف/البريد</th><th>القناة</th><th>الوقت</th><th>الانتهاء</th><th>الحالة</th><th>المحاولات</th></tr></thead><tbody data-otp-log-rows><tr><td colspan="8">جارٍ تحميل السجل…</td></tr></tbody></table></div></div></section>`;
    const form=$('#otp-settings-form',host); const statusNode=$('[data-otp-save-status]',host);
    form?.addEventListener('submit',async(event)=>{event.preventDefault();const data=new FormData(form);const body=Object.fromEntries(data);['enabled','whatsapp_enabled','sms_enabled','email_enabled'].forEach((key)=>body[key]=data.get(key)==='1');['code_length','ttl_minutes','resend_after_seconds','max_attempts','max_sends_per_hour','max_sends_per_day','smtp_port'].forEach((key)=>body[key]=Number(body[key]||0));const submit=form.querySelector('button[type="submit"]');if(submit)submit.disabled=true;if(statusNode)statusNode.textContent='جارٍ الحفظ…';try{await api('admin/otp-settings',{method:'PUT',body:JSON.stringify(body)});if(statusNode)statusNode.textContent='تم الحفظ بنجاح';showToast('تم حفظ إعدادات OTP.','success');}catch(error){if(statusNode)statusNode.textContent='فشل الحفظ';showToast(error.message,'error');}finally{if(submit)submit.disabled=false;}});
    const bindOtpTestForms=(scope)=>$$('[data-otp-test]',scope).forEach((testForm)=>testForm.addEventListener('submit',async(event)=>{event.preventDefault();const destination=String(new FormData(testForm).get('destination')||'');const channel=testForm.dataset.otpTest;const button=testForm.querySelector('button[type="submit"]');if(button)button.disabled=true;try{await api('admin/otp-test',{method:'POST',body:JSON.stringify({channel,destination})});showToast('تم إرسال اختبار القناة بنجاح.','success');}catch(error){showToast(error.message,'error');}finally{if(button)button.disabled=false;}}));
    host.querySelector('[data-otp-add-provider]')?.addEventListener('click',()=>{const layer=modal(`<div class="otp-provider-dialog"><div class="otp-provider-dialog-head"><div><span class="otp-dialog-eyebrow"><i class="bi bi-shield-check"></i> إعدادات القنوات</span><h2>إضافة أو تعديل مزود OTP</h2><p class="muted">احفظ بيانات المزودين عند توفرها، واترك الحقول السرية فارغة للإبقاء على القيمة المحفوظة.</p></div><span class="status pending">OTP معطل افتراضيًا</span></div>${providerEditor}</div>`,'otp-provider-modal');const providerForm=$('#otp-providers-form',layer);const providerStatus=$('[data-otp-provider-status]',layer);providerForm?.addEventListener('submit',async(event)=>{event.preventDefault();const generalData=new FormData(form);const providerData=new FormData(providerForm);const body=Object.fromEntries([...generalData.entries(),...providerData.entries()]);['enabled','whatsapp_enabled','sms_enabled','email_enabled'].forEach((key)=>body[key]=generalData.get(key)==='1');['code_length','ttl_minutes','resend_after_seconds','max_attempts','max_sends_per_hour','max_sends_per_day','smtp_port'].forEach((key)=>body[key]=Number(body[key]||0));const submit=providerForm.querySelector('button[type="submit"]');if(submit)submit.disabled=true;if(providerStatus)providerStatus.textContent='جارٍ الحفظ…';try{await api('admin/otp-settings',{method:'PUT',body:JSON.stringify(body)});showToast('تم حفظ بيانات قنوات OTP.','success');closeModal();await dashboardOtpSettings(host,navigation);}catch(error){if(providerStatus)providerStatus.textContent='فشل الحفظ';showToast(error.message,'error');}finally{if(submit)submit.disabled=false;}});bindOtpTestForms(layer);});
    try{const logs=(await api('admin/otp-logs?limit=50')).items||[];const rows=logs.map(item=>`<tr><td dir="ltr">${esc(item.challenge_id)}</td><td>${esc(item.full_name||'—')}</td><td dir="ltr">${esc(item.destination)}</td><td>${esc(item.channel_label)}</td><td>${esc(dateTime(item.created_at))}</td><td>${esc(dateTime(item.expires_at))}</td><td>${esc(item.status_label)}</td><td>${esc(item.attempts)}/${esc(item.send_count)}</td></tr>`).join('')||`<tr><td colspan="8">${empty('لا توجد عمليات OTP بعد.')}</td></tr>`;$('[data-otp-log-rows]',host).innerHTML=rows;}catch(error){$('[data-otp-log-rows]',host).innerHTML=`<tr><td colspan="8">${esc(error.message)}</td></tr>`;}
  }

  async function dashboardGoogleSettings(host,navigation=''){
    const response=await api('admin/google-settings'); const s=response.settings||{};
    const checked=(name)=>Number(s[name])===1?'checked':''; const value=(name,fallback='')=>esc(s[name]??fallback);
    const ready=Boolean(s.completeness&&s.completeness.ready); const missing=(s.completeness&&s.completeness.missing)||[];
    const secretReady=Boolean(s.secret_storage_configured);
    const statusCard=(icon,label,detail,isOk)=>`<article class="otp-provider-summary"><span class="otp-provider-summary-icon"><i class="bi ${icon}" aria-hidden="true"></i></span><div><strong>${label}</strong><small>${detail}</small></div><span class="status ${isOk?'active':'pending'}">${isOk?'مُعدّ':'غير مُعدّ'}</span></article>`;
    const summary=`<section class="panel otp-provider-panel"><div class="panel-head"><div><h3>حالة الإعداد</h3><span class="muted">التحقق يتم بالكامل على الخادم عبر توقيع Google (RS256) ومعرّف العميل والبريد الموثّق.</span></div><span class="status ${ready?'active':'pending'}">${ready?'الحد الأدنى مكتمل':'ناقص'}</span></div><div class="panel-body"><div class="otp-provider-summary-grid">${statusCard('bi-google','معرّف عميل الويب',s.web_client_id?'مضبوط':'يجب إضافة Web Client ID',Boolean(s.web_client_id))}${statusCard('bi-key','سر العميل',s.has_client_secret?'محفوظ ومشفّر':'غير محفوظ',Boolean(s.has_client_secret))}${statusCard('bi-shield-lock','تخزين الأسرار',secretReady?'مفتاح تشفير الخادم مهيأ':'مفتاح تشفير الخادم غير مهيأ',secretReady)}${statusCard('bi-toggle-on','حالة الميزة',Number(s.enabled)===1?'مفعّلة':'معطّلة',Number(s.enabled)===1)}</div>${missing.length?`<p class="status pending">نواقص: ${esc(missing.join('، '))}</p>`:''}${s.last_test_at?`<p class="muted">آخر اختبار اتصال: ${esc(dateTime(s.last_test_at))} — ${esc(s.last_test_status||'')} — ${esc(s.last_test_message||'')}</p>`:'<p class="muted">لم يُنفّذ اختبار اتصال بعد.</p>'}</div></section>`;
    const form=`<section class="panel"><div class="panel-head"><h3>إعدادات تسجيل الدخول بـ Google</h3><span class="muted">المفتاح السري لا يُعاد إلى المتصفح بعد الحفظ.</span></div><div class="panel-body"><form id="google-settings-form" class="form-grid">
      <label class="check-field wide"><input type="checkbox" name="enabled" value="1" ${checked('enabled')}> تفعيل تسجيل الدخول باستخدام Google</label>
      <label class="check-field wide"><input type="checkbox" name="registration_enabled" value="1" ${checked('registration_enabled')}> السماح بإنشاء حساب جديد عبر Google</label>
      <label class="check-field wide"><input type="checkbox" name="auto_link_by_email" value="1" ${checked('auto_link_by_email')}> ربط تلقائي بحساب موجود عند تطابق البريد الموثّق</label>
      <label class="check-field wide"><input type="checkbox" name="require_email_verified" value="1" ${checked('require_email_verified')}> إلزام أن يكون بريد Google موثّقًا</label>
      <label class="check-field wide"><input type="checkbox" name="otp_for_new_device" value="1" ${checked('otp_for_new_device')}> طلب رمز OTP إضافي عند الدخول من جهاز جديد (يتطلب تفعيل OTP)</label>
      <div class="field"><label>دور الحساب الافتراضي</label><input name="default_role_code" value="${value('default_role_code','customer')}" maxlength="40" placeholder="customer"></div>
      <div class="field"><label>ترتيب زر Google</label><input name="button_order" type="number" min="0" max="999" value="${esc(s.button_order??10)}"></div>
      <div class="field wide"><label>رسالة منع الربط المزدوج</label><input name="link_locked_message" value="${value('link_locked_message')}" maxlength="255" placeholder="هذا الحساب مرتبط بحساب Google آخر."></div>
      <div class="field wide"><label>Web Client ID</label><input name="web_client_id" dir="ltr" value="${value('web_client_id')}" placeholder="xxxxxxxx.apps.googleusercontent.com"><small class="muted">يجب أن ينتهي بـ .apps.googleusercontent.com، وهو الجمهور (aud) الذي يُتحقق منه على الخادم.</small></div>
      <div class="field wide"><label>Client Secret</label><input name="client_secret" type="password" dir="ltr" autocomplete="new-password" placeholder="${s.has_client_secret?esc(s.client_secret_masked||'محفوظ — اتركه فارغًا للإبقاء عليه'):'غير محفوظ'}"><small class="muted">يُشفّر بـ AES-256-GCM ويُخزّن مشفّرًا فقط.</small></div>
      <div class="field"><label>Android Client ID</label><input name="android_client_id" dir="ltr" value="${value('android_client_id')}"></div>
      <div class="field"><label>iOS Client ID</label><input name="ios_client_id" dir="ltr" value="${value('ios_client_id')}"></div>
      <div class="field"><label>اندرويد: اسم الحزمة</label><input name="application_package_name" dir="ltr" value="${value('application_package_name')}" placeholder="com.example.app"></div>
      <div class="field"><label>نطاق Google المُقيّد (اختياري)</label><input name="hosted_domain" dir="ltr" value="${value('hosted_domain')}" placeholder="example.com"><small class="muted">اتركه فارغًا للسماح بكل حسابات Google.</small></div>
      <div class="field"><label>بصمة SHA-1 (اندرويد)</label><input name="android_sha1" dir="ltr" value="${value('android_sha1')}"></div>
      <div class="field"><label>بصمة SHA-256 (اندرويد)</label><input name="android_sha256" dir="ltr" value="${value('android_sha256')}"></div>
      <div class="field wide"><label>روابط إعادة التوجيه المسموحة (سطر لكل رابط)</label><textarea name="allowed_redirect_uris" rows="3" dir="ltr">${value('allowed_redirect_uris')}</textarea></div>
      <span class="field wide"><label>ظهور الزر</label><div class="otp-channel-grid"><label class="otp-channel-card"><input type="checkbox" name="show_web" value="1" ${checked('show_web')}><span><i class="bi bi-window"></i><b>الموقع</b><small>إظهار الزر في الموقع العام</small></span></label><label class="otp-channel-card"><input type="checkbox" name="show_web_login" value="1" ${checked('show_web_login')}><span><i class="bi bi-box-arrow-in-right"></i><b>صفحة الدخول</b><small>ظهور في نموذج الدخول</small></span></label><label class="otp-channel-card"><input type="checkbox" name="show_web_register" value="1" ${checked('show_web_register')}><span><i class="bi bi-person-plus"></i><b>صفحة التسجيل</b><small>ظهور في نموذج إنشاء الحساب</small></span></label><label class="otp-channel-card"><input type="checkbox" name="show_app" value="1" ${checked('show_app')}><span><i class="bi bi-phone"></i><b>التطبيق</b><small>إتاحة الدخول من التطبيق</small></span></label></div></span>
      <div class="field wide"><label>نص الزر بالعربية</label><input name="button_text_ar" value="${value('button_text_ar','المتابعة باستخدام Google')}" maxlength="80"></div>
      <div class="field wide"><label>نص الزر بالإنجليزية</label><input name="button_text_en" dir="ltr" value="${value('button_text_en','Continue with Google')}" maxlength="80"></div>
      ${secretReady?'':'<p class="status pending wide">مفتاح تشفير الخادم غير مهيأ؛ سيُرفض حفظ سر العميل حتى يُضبط في config المحلي.</p>'}
      <div class="modal-actions wide"><button class="btn btn-primary" type="submit">حفظ إعدادات Google</button><button class="btn btn-outline" type="button" data-google-test>اختبار الاتصال بـ Google</button><span class="settings-save-status" data-google-save-status>جاهز للحفظ</span></div>
    </form></div></section>`;
    const notes=`<section class="panel"><div class="panel-head"><h3>خطوات التهيئة في Google Cloud Console</h3></div><div class="panel-body"><ol class="muted"><li>إنشاء مشروع ثم شاشة الموافقة (OAuth consent screen) وإضافة نطاق التطبيق والبريد.</li><li>إنشاء معرّف عميل OAuth من نوع «تطبيق ويب» وإضافة رابط الإرجاع المسموح.</li><li>نسخ Web Client ID إلى الحقل أعلاه، وClient Secret ثم الحفظ (يُخزّن مشفّرًا).</li><li>للتطبيق: إنشاء معرّفي عميل لنظامي Android وiOS مع اسم الحزمة وبصمة SHA-1/256.</li><li>الضغط على «اختبار الاتصال» للتحقق من قدرة الخادم على جلب مفاتيح Google.</li></ol><p class="muted">لا تُخزّن أي مفاتيح داخل تطبيق الجوال أو ملفات JavaScript؛ التحقق من رمز Google يجري على الخادم فقط.</p></div></section>`;
    host.innerHTML=`${dashTitle('تسجيل الدخول باستخدام Google','ربط حساب Google للعملاء على الموقع والتطبيق عبر OAuth 2.0 / OpenID Connect مع التحقق الكامل على الخادم.')}${navigation}${summary}${form}${notes}`;
    const googleForm=$('#google-settings-form',host); const saveStatus=$('[data-google-save-status]',host);
    googleForm?.addEventListener('submit',async(event)=>{event.preventDefault();const data=new FormData(googleForm);const body=Object.fromEntries(data);['enabled','registration_enabled','auto_link_by_email','require_email_verified','otp_for_new_device','show_web','show_web_login','show_web_register','show_app'].forEach((key)=>body[key]=data.get(key)==='1');body.button_order=Number(body.button_order||10);const submit=googleForm.querySelector('button[type="submit"]');if(submit)submit.disabled=true;if(saveStatus)saveStatus.textContent='جارٍ الحفظ…';try{await api('admin/google-settings',{method:'PUT',body:JSON.stringify(body)});if(saveStatus)saveStatus.textContent='تم الحفظ بنجاح';showToast('تم حفظ إعدادات Google.','success');await dashboardGoogleSettings(host,navigation);}catch(error){if(saveStatus)saveStatus.textContent='فشل الحفظ';showToast(error.message,'error');}finally{if(submit)submit.disabled=false;}});
    host.querySelector('[data-google-test]')?.addEventListener('click',async(event)=>{const button=event.currentTarget;button.disabled=true;try{const result=await api('admin/google-settings/test',{method:'POST'});showToast(result.message||'تم تنفيذ اختبار الاتصال.','success');await dashboardGoogleSettings(host,navigation);}catch(error){showToast(error.message,'error');}finally{button.disabled=false;}});
  }

  async function dashboardPayments(host){const response=await api('admin/payments?limit=100');let invoices=[];try{invoices=(await api('admin/invoices?limit=100')).items||[];}catch{}const items=response.items||[];const rows=items.map(item=>`<tr><td>${esc(item.booking_number||'—')}</td><td>${esc(item.amount||'—')} ${esc(item.currency_code||'')}</td><td>${esc(item.payment_method||'—')}</td><td>${esc(item.payment_channel||'—')}</td><td dir="ltr">${esc(item.provider_payment_id||item.provider_invoice_id||'—')}</td><td>${esc(item.provider_status||item.internal_state||item.status||'—')}</td><td>${esc(dateTime(item.updated_at||item.created_at))}</td><td><button type="button" class="btn btn-outline btn-sm" data-payment-refund="${esc(item.id)}" ${item.provider_payment_id?'':'disabled'}>استرداد</button></td></tr>`).join('');host.innerHTML=`${dashTitle('المدفوعات','سجل موحد للمدفوعات اليدوية ومحاولات بوابات الدفع، مع إبقاء المعرّفات الخارجية فقط دون بيانات بطاقة.') }<section class="panel"><div class="panel-head"><div><h3>آخر العمليات</h3><span class="muted">المبلغ والعملة من الحجز؛ الحالة الخارجية لا تُعدّل يدويًا من هذه الشاشة.</span></div><button type="button" class="btn btn-outline btn-sm" data-dash="payment_settings">إعدادات الدفع</button></div><div class="panel-body"><div class="table-scroll"><table class="data-table"><thead><tr><th>الحجز</th><th>المبلغ</th><th>النوع</th><th>القناة</th><th>معرّف المزود</th><th>الحالة</th><th>آخر تحديث</th><th>إجراء</th></tr></thead><tbody>${rows||`<tr><td colspan="8">${empty('لا توجد عمليات دفع مسجلة.')}</td></tr>`}</tbody></table></div></div></section><section class="panel"><div class="panel-head"><div><h3>الفواتير</h3><span class="muted">الفواتير تُصدر فقط عند اكتمال الدفع وإذا فُعّلت سياسة الفوترة.</span></div></div><div class="panel-body"><div class="table-scroll"><table class="data-table"><thead><tr><th>رقم الفاتورة</th><th>الحجز</th><th>النوع</th><th>الضريبة</th><th>الإجمالي</th><th>الحالة</th><th>الإصدار</th></tr></thead><tbody>${invoices.map(item=>`<tr><td dir="ltr">${esc(item.invoice_number||'—')}</td><td>${esc(item.booking_number||'—')}</td><td>${esc(item.invoice_type||'—')}</td><td>${esc(item.tax_amount||'0.00')} ${esc(item.currency_code||'')}</td><td>${esc(item.total_amount||'0.00')} ${esc(item.currency_code||'')}</td><td>${esc(item.status||'—')}</td><td>${esc(dateTime(item.issued_at||item.created_at))}</td></tr>`).join('')||`<tr><td colspan="7">${empty('لا توجد فواتير صادرة.')}</td></tr>`}</tbody></table></div></div></section>`;host.querySelector('[data-dash]')?.addEventListener('click',()=>loadDashboardPage('payment_settings'));host.querySelectorAll('[data-payment-refund]').forEach(button=>button.addEventListener('click',async()=>{const amount=window.prompt('اتركه فارغًا للاسترداد الكامل أو أدخل المبلغ بنفس العملة:','');if(amount===null)return;const reason=window.prompt('سبب الاسترداد:','استرداد بناءً على طلب الإدارة');if(reason===null)return;try{await api(`admin/payments/${button.dataset.paymentRefund}/refund`,{method:'POST',body:JSON.stringify({amount,reason})});showToast('تم تنفيذ/تسجيل طلب الاسترداد.','success');await dashboardPayments(host);}catch(error){showToast(error.message,'error');}}));}
  async function dashboardPaymentSettings(host){const response=await api('admin/payment-settings');const taxResponse=await api('admin/tax-settings');const tax=taxResponse||{};const item=(response.items||[]).find(row=>row.provider_code==='moyasar'&&row.environment==='sandbox')||(response.items||[])[0]||{};host.innerHTML=`${dashTitle('إعدادات الدفع','إعداد مستقل عن إعدادات عرض الرحلات. لا تحفظ الأسرار إلا بعد إعداد مفتاح التشفير على الخادم.') }<section class="panel"><div class="panel-head"><div><h3>Moyasar — Hosted Checkout</h3><span class="muted">التفعيل الافتراضي مغلق. استخدم بيئة الاختبار أولًا.</span></div><span class="status ${item.is_enabled?'active':'pending'}">${item.is_enabled?'مفعّل':'غير مفعّل'}</span></div><div class="panel-body"><form id="payment-gateway-settings-form" class="form-grid"><input type="hidden" name="provider_code" value="moyasar"><div class="field"><label>البيئة</label><select name="environment"><option value="sandbox" ${item.environment==='sandbox'?'selected':''}>Sandbox — اختبار</option><option value="live" ${item.environment==='live'?'selected':''}>Live — إنتاج</option></select></div><div class="field"><label>اسم العرض</label><input name="display_name_ar" value="${esc(item.display_name_ar||'Moyasar — بيئة الاختبار')}" maxlength="160"></div><div class="field wide"><label>رابط API</label><input name="base_url" dir="ltr" type="url" value="${esc(item.base_url||'https://api.moyasar.com/v1')}" required><small class="muted">يجب أن يبدأ بـ HTTPS.</small></div><div class="field wide"><label>المفتاح العام (اختياري حسب المسار)</label><input name="public_key" dir="ltr" autocomplete="off" value="${esc(item.public_key||'')}" maxlength="500"></div><div class="field wide"><label>مفتاح API السري</label><input name="secret_key" dir="ltr" type="password" autocomplete="new-password" placeholder="${item.has_secret?'محفوظ — اتركه فارغًا للإبقاء عليه':'غير محفوظ'}"><small class="muted">لن يظهر المفتاح بعد الحفظ.</small></div><div class="field wide"><label>سر webhook</label><input name="webhook_secret" dir="ltr" type="password" autocomplete="new-password" placeholder="${item.has_webhook_secret?'محفوظ — اتركه فارغًا للإبقاء عليه':'غير محفوظ'}"><small class="muted">يُستخدم للتحقق من webhook ولا يُسجل في السجل النصي.</small></div><div class="field wide"><label>وسائل الدفع المفعلة لدى التاجر</label><input name="methods" value="${esc((item.methods||['mada','visa','mastercard','apple_pay']).join(', '))}" placeholder="mada, visa, mastercard, apple_pay"><small class="muted">هذه قائمة توثيقية؛ التفعيل الفعلي تحدده حسابات المزود والعقد والجهاز/النطاق.</small></div><label class="check-field wide"><input type="checkbox" name="is_enabled" value="1" ${Number(item.is_enabled)===1?'checked':''}> تفعيل هذا المزود بعد اكتمال الإعدادات</label><div class="modal-actions wide"><button type="submit" class="btn btn-primary">حفظ إعدادات الدفع</button><span class="settings-save-status" data-payment-save-status>جاهز للحفظ</span></div></form></div></section><section class="panel"><div class="panel-head"><div><h3>الضريبة والفوترة</h3><span class="muted">لا توجد نسبة افتراضية. احفظ لقطة الضريبة في الحجز عند التفعيل، وراجع مختصًا سعوديًا قبل الاعتماد.</span></div></div><div class="panel-body"><form id="tax-settings-form" class="form-grid"><label class="check-field wide"><input type="checkbox" name="vat_enabled" value="1" ${Number(tax.vat_enabled)===1?'checked':''}> تفعيل احتساب VAT على الحجوزات الجديدة</label><div class="field"><label>نسبة الضريبة %</label><input name="vat_rate" type="number" min="0" max="100" step="0.0001" value="${esc(tax.vat_rate||'')}" placeholder="مثال يحدده المستشار"></div><div class="field"><label>اسم الضريبة</label><input name="tax_label_ar" value="${esc(tax.tax_label_ar||'VAT')}" maxlength="160"></div><div class="field"><label>نمط الفاتورة</label><select name="invoice_mode"><option value="none" ${tax.invoice_mode==='none'?'selected':''}>بدون إصدار آلي</option><option value="simplified" ${tax.invoice_mode==='simplified'?'selected':''}>فاتورة مبسطة — بيانات التطبيق فقط</option><option value="tax" ${tax.invoice_mode==='tax'?'selected':''}>فاتورة ضريبية — بعد المراجعة</option></select></div><div class="field wide"><label>لقطة بيانات المورد JSON (اختياري)</label><textarea name="supplier_snapshot_json" rows="4" dir="ltr" placeholder='{"legal_name":"..."}'>${esc(tax.supplier_snapshot_json||'')}</textarea><small class="muted">لا تضع مفاتيح أو شهادات ZATCA هنا.</small></div><label class="check-field wide"><input type="checkbox" name="zatca_integration_enabled" value="1" disabled> تفعيل تكامل ZATCA (محجوز بعد onboarding)</label><div class="modal-actions wide"><button type="submit" class="btn btn-primary">حفظ إعدادات الضريبة</button><span class="settings-save-status" data-tax-save-status>جاهز للحفظ</span></div></form></div></section><section class="panel"><div class="panel-body"><strong>حدود التفعيل:</strong><p class="muted">لا تضع مفاتيح الدفع في JavaScript أو GitHub. لا تُعتبر إضافة هذه الشاشة ترخيصًا سعوديًا أو اعتماد ZATCA، ولا تُفعل Apple Pay أو مدى إلا بعد تفعيلهما لدى المزود والتاجر.</p>${response.secret_storage_configured?'':'<p class="status pending">مفتاح تشفير الخادم غير مهيأ؛ سيُرفض حفظ الأسرار حتى يضاف إلى config المحلي.</p>'}</div></section>`;const form=$('#payment-gateway-settings-form',host);const saveStatus=$('[data-payment-save-status]',host);form?.addEventListener('submit',async(event)=>{event.preventDefault();const data=new FormData(form);const methods=String(data.get('methods')||'').split(',').map(value=>value.trim()).filter(Boolean);const body=Object.fromEntries(data);body.methods=methods;body.is_enabled=data.get('is_enabled')==='1';const submit=form.querySelector('button[type="submit"]');if(submit)submit.disabled=true;if(saveStatus)saveStatus.textContent='جارٍ الحفظ…';try{await api('admin/payment-settings',{method:'PUT',body:JSON.stringify(body)});if(saveStatus)saveStatus.textContent='تم الحفظ بنجاح';showToast('تم حفظ إعدادات بوابة الدفع.','success');await dashboardPaymentSettings(host);}catch(error){if(saveStatus)saveStatus.textContent='فشل الحفظ';showToast(error.message,'error');}finally{if(submit)submit.disabled=false;}});}
  async function dashboardLanguages(host){
    const response=await api('admin/languages'); const items=response.items||[];
    const rows=items.map(item=>`<tr><td><strong>${esc(item.name_native)}</strong><small class="muted d-block">${esc(item.name_ar)}</small></td><td dir="ltr">${esc(item.code)}</td><td>${item.direction==='rtl'?'RTL':'LTR'}</td><td><span class="status ${Number(item.is_active)?'active':'inactive'}">${Number(item.is_active)?'نشطة':'غير نشطة'}</span></td><td>${Number(item.is_default)?'<span class="status active">افتراضية</span>':'—'}</td><td><button class="btn btn-outline btn-sm" type="button" data-language-edit="${item.id}">تعديل</button> <button class="btn btn-outline btn-sm" type="button" data-language-toggle="${item.id}" data-next-active="${Number(item.is_active)?0:1}" ${Number(item.is_default)?'disabled':''}>${Number(item.is_active)?'تعطيل':'تفعيل'}</button></td></tr>`).join('');
    host.innerHTML=`${dashTitle('إدارة اللغات','أضف اللغات النشطة وحدد الاتجاه واللغة الافتراضية من مكان مستقل.', '<button class="btn btn-primary" type="button" data-language-add><i class="bi bi-plus-lg"></i> إضافة لغة</button>')}<section class="panel"><div class="panel-head"><div><h3>اللغات المسجلة</h3><span class="muted">تُنشأ قيم ترجمة فارغة تلقائيًا لكل مفتاح عند إضافة لغة جديدة.</span></div></div><div class="panel-body"><div class="table-scroll"><table class="data-table"><thead><tr><th>الاسم</th><th>الكود</th><th>الاتجاه</th><th>الحالة</th><th>الافتراضية</th><th>الإجراءات</th></tr></thead><tbody>${rows||`<tr><td colspan="6">${empty('لا توجد لغات بعد.')}</td></tr>`}</tbody></table></div></div></section>`;
    const openEditor=(item=null)=>{const editing=Boolean(item);const layer=modal(`<h3>${editing?'تعديل اللغة':'إضافة لغة'}</h3><p class="muted">لا تُترجم أسماء الشركات والمدن والرحلات تلقائيًا؛ هذه الشاشة لإعداد لغة الواجهة فقط.</p><form id="language-form" class="form-grid"><div class="field"><label>اسم اللغة بالعربية</label><input name="name_ar" maxlength="120" value="${esc(item?.name_ar||'')}" required></div><div class="field"><label>اسم اللغة بلغتها الأصلية</label><input name="name_native" maxlength="120" value="${esc(item?.name_native||'')}" required></div><div class="field"><label>كود اللغة</label><input name="code" dir="ltr" pattern="[A-Za-z]{2,3}(-[A-Za-z]{2,4})?" maxlength="16" value="${esc(item?.code||'')}" placeholder="en" required></div><div class="field"><label>الاتجاه</label><select name="direction"><option value="rtl" ${item?.direction==='rtl'?'selected':''}>RTL — من اليمين لليسار</option><option value="ltr" ${item?.direction!=='rtl'?'selected':''}>LTR — من اليسار لليمين</option></select></div><label class="check-field"><input type="checkbox" name="is_active" value="1" ${item?Number(item.is_active)?'checked':'': 'checked'}> نشطة</label><label class="check-field"><input type="checkbox" name="is_default" value="1" ${item&&Number(item.is_default)?'checked':''}> اللغة الافتراضية</label><div class="modal-actions wide"><button class="btn btn-primary" type="submit">حفظ اللغة</button><button class="btn btn-outline" type="button" data-close-language>إلغاء</button></div></form>`,'language-editor-dialog');const form=$('#language-form',layer);form?.addEventListener('submit',async(event)=>{event.preventDefault();const data=new FormData(form);const body=Object.fromEntries(data);body.is_active=data.get('is_active')==='1';body.is_default=data.get('is_default')==='1';try{await api(editing?`admin/languages/${item.id}`:'admin/languages',{method:editing?'PUT':'POST',body:JSON.stringify(body)});closeModal();showToast(editing?'تم تعديل اللغة.':'تمت إضافة اللغة وإنشاء مفاتيحها الناقصة.','success');await dashboardLanguages(host);}catch(error){showToast(error.message,'error');}});$('[data-close-language]',layer)?.addEventListener('click',closeModal);};
    $('[data-language-add]',host)?.addEventListener('click',()=>openEditor());
    $$('[data-language-edit]',host).forEach(button=>button.addEventListener('click',()=>openEditor(items.find(item=>Number(item.id)===Number(button.dataset.languageEdit)))));
    $$('[data-language-toggle]',host).forEach(button=>button.addEventListener('click',async()=>{try{await api(`admin/languages/${button.dataset.languageToggle}`,{method:'PUT',body:JSON.stringify({is_active:button.dataset.nextActive==='1'})});showToast('تم تحديث حالة اللغة.','success');await dashboardLanguages(host);}catch(error){showToast(error.message,'error');}}));
  }
  async function dashboardTranslations(host){
    if (window.BusAdminTranslations) return window.BusAdminTranslations(host, { api, esc, dashTitle, showToast });
    let query='';
    const load=async()=>{const response=await api(`admin/translations?limit=250${query?`&search=${encodeURIComponent(query)}`:''}`);const languages=response.languages||[];const items=response.items||[];const headers=languages.map(item=>`<th>${esc(item.name_native||item.name_ar)}<small class="muted d-block" dir="ltr">${esc(item.code)}</small></th>`).join('');const rows=items.map(item=>`<tr><td dir="ltr"><strong>${esc(item.key_name)}</strong><small class="muted d-block">${esc(item.description||'')}</small></td>${languages.map(language=>`<td><textarea class="translation-input" rows="2" data-translation-key="${item.id}" data-translation-language="${language.id}" aria-label="${esc(item.key_name)} ${esc(language.code)}">${esc(item.translations?.[language.code]||'')}</textarea><small class="translation-status ${item.status?.[language.code]==='complete'?'is-complete':'is-missing'}">${item.status?.[language.code]==='complete'?'مكتملة':'غير مترجمة'}</small></td>`).join('')}</tr>`).join('');host.innerHTML=`${dashTitle('الترجمة المركزية','حرر نصوص الواجهة حسب اللغة. ترك الحقل فارغًا يعيد fallback اللغة العربية.', '')}<section class="panel translation-create-panel" data-translation-create hidden><div class="panel-head"><div><h3><i class="bi bi-translate"></i> إضافة ترجمة جديدة</h3><span class="muted">احفظ الكلمة غير المترجمة ثم أكمل قيمتها لكل لغة.</span></div></div><div class="panel-body"><form class="translation-create-form"><div class="form-grid"><div class="field"><label>مفتاح الترجمة</label><input name="key_name" required pattern="[A-Za-z][A-Za-z0-9]*(?:[._-][A-Za-z0-9]+)*" placeholder="مثال: home.title"></div><div class="field"><label>السياق</label><input name="context" maxlength="80" placeholder="مثال: navigation"></div><div class="field wide"><label>الكلمة أو العبارة الأصلية</label><input name="description" maxlength="255" placeholder="مثال: عنوان الصفحة الرئيسية"></div><div class="field wide translation-create-actions"><button class="btn btn-primary" type="submit"><i class="bi bi-check2"></i> حفظ الكلمة</button><button class="btn btn-outline" type="button" data-cancel-translation>إلغاء</button><span class="muted" data-translation-create-status></span></div></div></form></div></section><section class="panel"><div class="panel-head"><form class="translation-search-form" data-translation-search><input name="search" type="search" placeholder="ابحث بالمفتاح أو النص…" value="${esc(query)}"><button class="btn btn-outline btn-sm" type="submit"><i class="bi bi-search"></i> بحث</button></form><div class="translation-toolbar-actions"><span class="muted">${items.length} مفتاح</span><button class="btn btn-primary btn-sm" type="button" data-add-translation><i class="bi bi-plus-lg"></i> إضافة ترجمة جديدة</button></div></div><div class="panel-body"><div class="table-scroll"><table class="data-table translations-table"><thead><tr><th>المفتاح</th>${headers}</tr></thead><tbody>${rows||`<tr><td colspan="${Math.max(1,languages.length+1)}">${empty('لا توجد مفاتيح ترجمة مطابقة.')}</td></tr>`}</tbody></table></div></div></section>`;const createPanel=host.querySelector('[data-translation-create]');host.querySelector('[data-add-translation]')?.addEventListener('click',()=>{createPanel.hidden=false;createPanel.querySelector('[name="key_name"]')?.focus();});host.querySelector('[data-cancel-translation]')?.addEventListener('click',()=>{createPanel.hidden=true;});createPanel?.querySelector('form')?.addEventListener('submit',async(event)=>{event.preventDefault();const form=event.currentTarget;const button=form.querySelector('button[type="submit"]');const status=form.querySelector('[data-translation-create-status]');button.disabled=true;if(status)status.textContent='جارٍ الحفظ…';try{await api('admin/translations',{method:'POST',body:JSON.stringify(Object.fromEntries(new FormData(form)))});showToast('تمت إضافة مفتاح الترجمة.','success');form.reset();createPanel.hidden=true;await load();}catch(error){if(status)status.textContent=error.message||'تعذر الحفظ.';showToast(error.message||'تعذر إنشاء الترجمة.','error');}finally{button.disabled=false;}});host.querySelector('[data-translation-search]')?.addEventListener('submit',async(event)=>{event.preventDefault();query=String(new FormData(event.currentTarget).get('search')||'').trim();await load();});host.querySelectorAll('[data-translation-key]').forEach(input=>input.addEventListener('change',async()=>{input.disabled=true;try{await api(`admin/translations/${input.dataset.translationKey}`,{method:'PUT',body:JSON.stringify({language_id:Number(input.dataset.translationLanguage),value:input.value})});const marker=input.parentElement.querySelector('.translation-status');if(marker){marker.textContent=input.value.trim()?'مكتملة':'غير مترجمة';marker.classList.toggle('is-complete',Boolean(input.value.trim()));marker.classList.toggle('is-missing',!input.value.trim());}showToast('تم حفظ الترجمة.','success');}catch(error){showToast(error.message,'error');}finally{input.disabled=false;}}));}; await load();
  }
  async function dashboardPaymentSettingsV2(host,navigation=''){
    const response=await api('admin/payment-settings');
    const taxResponse=await api('admin/tax-settings');
    const items=response.items||[];
    let selected=items[0]||{provider_code:'moyasar',environment:'sandbox',display_name_ar:'Moyasar — بيئة الاختبار',provider_name:'Moyasar',payment_type:'gateway',methods:['mada','visa','mastercard','apple_pay']};
    const list=()=>items.map(item=>`<button type="button" class="payment-setting-card ${Number(item.id)===Number(selected.id)?'is-selected':''}" data-payment-select="${item.id}"><span class="payment-setting-icon">${item.icon_url?`<img src="${esc(item.icon_url)}" alt="">`:'<i class="bi bi-credit-card-2-front"></i>'}</span><span><strong>${esc(item.display_name_ar||item.provider_name)}</strong><small>${esc(item.provider_name||item.provider_code)} · ${item.environment==='live'?'إنتاج':'اختبار'}</small></span><span class="status ${Number(item.is_enabled)?'active':'pending'}">${Number(item.is_enabled)?'مفعّل':'متوقف'}</span></button>`).join('');
    const formMarkup=()=>{const item=selected||{};const methods=(item.methods||[]).join(', ');return `<form id="payment-gateway-settings-form" class="form-grid" data-payment-id="${item.id||''}"><div class="field"><label>معرّف المزود</label><input name="provider_code" dir="ltr" value="${esc(item.provider_code||'moyasar')}" pattern="[a-z0-9_-]{2,64}" required></div><div class="field"><label>البيئة</label><select name="environment"><option value="sandbox" ${item.environment!=='live'?'selected':''}>Sandbox — اختبار</option><option value="live" ${item.environment==='live'?'selected':''}>Live — إنتاج</option></select></div><div class="field"><label>اسم الوسيلة بالعربية</label><input name="display_name_ar" value="${esc(item.display_name_ar||'')}" maxlength="160" required></div><div class="field"><label>الاسم بالإنجليزية</label><input name="display_name_en" dir="ltr" value="${esc(item.display_name_en||'')}" maxlength="160"></div><div class="field"><label>اسم مزود الخدمة</label><input name="provider_name" value="${esc(item.provider_name||item.provider_code||'')}" maxlength="160"></div><div class="field"><label>نوع الوسيلة</label><select name="payment_type"><option value="gateway" ${item.payment_type==='gateway'?'selected':''}>بوابة دفع</option><option value="wallet" ${item.payment_type==='wallet'?'selected':''}>محفظة إلكترونية</option><option value="bank_transfer" ${item.payment_type==='bank_transfer'?'selected':''}>تحويل بنكي</option><option value="custom" ${item.payment_type==='custom'?'selected':''}>مخصصة</option></select></div><div class="field wide"><label>الوصف</label><textarea name="description" rows="2" maxlength="1000">${esc(item.description||'')}</textarea></div><div class="field"><label>الدولة ISO</label><input name="country_code" dir="ltr" maxlength="2" value="${esc(item.country_code||'')}" placeholder="SA"></div><div class="field"><label>ترتيب الظهور</label><input name="sort_order" type="number" min="0" max="9999" value="${esc(item.sort_order??0)}"></div><div class="field wide"><label>رابط الشعار HTTPS</label><input name="icon_url" type="url" dir="ltr" value="${esc(item.icon_url||'')}" placeholder="https://..."></div><div class="field wide"><label>رابط API</label><input name="base_url" type="url" dir="ltr" value="${esc(item.base_url||'https://api.moyasar.com/v1')}" required><small class="muted">يجب أن يبدأ بـ HTTPS.</small></div><div class="field"><label>Public Key</label><input name="public_key" dir="ltr" autocomplete="off" value="${esc(item.public_key||'')}" maxlength="500"></div><div class="field"><label>Merchant ID</label><input name="merchant_id" dir="ltr" type="password" autocomplete="new-password" placeholder="${item.merchant_id_masked||'اختياري'}"></div><div class="field"><label>Client ID</label><input name="client_id" dir="ltr" type="password" autocomplete="new-password" placeholder="${item.client_id_masked||'اختياري'}"></div><div class="field"><label>Client Secret</label><input name="client_secret" dir="ltr" type="password" autocomplete="new-password" placeholder="${item.client_secret_masked||'اختياري'}"></div><div class="field"><label>Secret Key</label><input name="secret_key" dir="ltr" type="password" autocomplete="new-password" placeholder="${item.secret_masked||'غير محفوظ — اتركه فارغًا للإبقاء عليه'}"></div><div class="field"><label>Webhook Secret</label><input name="webhook_secret" dir="ltr" type="password" autocomplete="new-password" placeholder="${item.webhook_secret_masked||'غير محفوظ — اتركه فارغًا للإبقاء عليه'}"></div><div class="field wide"><label>Webhook URL</label><input name="webhook_url" type="url" dir="ltr" value="${esc(item.webhook_url||'')}" placeholder="https://..."></div><div class="field"><label>الحد الأدنى</label><input name="min_amount" type="number" min="0" step="0.01" value="${esc(item.min_amount||'')}"></div><div class="field"><label>الحد الأقصى</label><input name="max_amount" type="number" min="0" step="0.01" value="${esc(item.max_amount||'')}"></div><div class="field wide"><label>طرق الدفع لدى المزود</label><input name="methods" value="${esc(methods)}" placeholder="mada, visa, mastercard, apple_pay"><small class="muted">اكتبها مفصولة بفواصل. التفعيل الفعلي يحتاج موصل مزود حقيقياً.</small></div><div class="field"><label>الدول المسموحة</label><input name="allowed_countries" value="${esc((item.allowed_countries||[]).join(', '))}" placeholder="SA, YE"></div><div class="field"><label>العملات المسموحة</label><input name="allowed_currencies" value="${esc((item.allowed_currencies||[]).join(', '))}" placeholder="SAR, YER"></div><label class="check-field wide"><input type="checkbox" name="is_enabled" value="1" ${Number(item.is_enabled)===1?'checked':''}> تفعيل الوسيلة في واجهة العملاء</label><div class="modal-actions wide"><button class="btn btn-primary" type="submit">حفظ الإعدادات</button><button class="btn btn-outline" type="button" data-payment-test ${item.id?'':'disabled'}>اختبار الاتصال</button><button class="btn btn-danger" type="button" data-payment-delete ${item.id?'':'disabled'}>حذف</button><span class="settings-save-status" data-payment-status>جاهز للحفظ</span></div></form>`;};
    host.innerHTML=`${dashTitle('إعدادات الدفع','إدارة وسائل الدفع والمزودين مع حماية المفاتيح السرية ودعم Sandbox وLive.')}${navigation}<div class="payment-settings-layout"><section class="panel"><div class="panel-head"><div><h3>وسائل الدفع</h3><span class="muted">${items.length} إعداد محفوظ</span></div><button class="btn btn-primary btn-sm" type="button" data-payment-new><i class="bi bi-plus-lg"></i> إضافة وسيلة</button></div><div class="panel-body payment-setting-list">${list()||empty('لا توجد وسائل دفع بعد.')}</div></section><section class="panel"><div class="panel-head"><div><h3>تفاصيل الإعداد</h3><span class="muted">المفاتيح السرية لا تُعاد إلى المتصفح.</span></div></div><div class="panel-body" data-payment-editor>${formMarkup()}</div></section></div><section class="panel"><div class="panel-head"><div><h3>الضريبة والفوترة</h3><span class="muted">تستخدم نفس نظام الفواتير الحالي ولا تنشئ قيوداً محاسبية موازية.</span></div></div><div class="panel-body"><form id="tax-settings-form" class="form-grid"><label class="check-field wide"><input type="checkbox" name="vat_enabled" value="1" ${Number(taxResponse.vat_enabled)===1?'checked':''}> تفعيل VAT</label><div class="field"><label>نسبة الضريبة %</label><input name="vat_rate" type="number" min="0" max="100" step="0.0001" value="${esc(taxResponse.vat_rate||'')}"></div><div class="field"><label>اسم الضريبة</label><input name="tax_label_ar" value="${esc(taxResponse.tax_label_ar||'VAT')}" maxlength="160"></div><div class="field"><label>نمط الفاتورة</label><select name="invoice_mode"><option value="none" ${taxResponse.invoice_mode==='none'?'selected':''}>بدون إصدار آلي</option><option value="simplified" ${taxResponse.invoice_mode==='simplified'?'selected':''}>مبسطة</option><option value="tax" ${taxResponse.invoice_mode==='tax'?'selected':''}>ضريبية</option></select></div><div class="field wide"><label>بيانات المورد JSON</label><textarea name="supplier_snapshot_json" rows="3" dir="ltr">${esc(taxResponse.supplier_snapshot_json||'')}</textarea></div><div class="modal-actions wide"><button class="btn btn-primary" type="submit">حفظ إعدادات الفاتورة</button><span class="settings-save-status" data-tax-status>جاهز للحفظ</span></div></form></div></section>`;
    const editor=host.querySelector('[data-payment-editor]');
    const refresh=()=>{host.querySelector('.payment-setting-list').innerHTML=list()||empty('لا توجد وسائل دفع بعد.');editor.innerHTML=formMarkup();bindEditor();};
    const bindEditor=()=>{const form=editor.querySelector('#payment-gateway-settings-form');form?.addEventListener('submit',async event=>{event.preventDefault();const data=new FormData(form);const body=Object.fromEntries(data);body.is_enabled=data.get('is_enabled')==='1';body.methods=String(data.get('methods')||'').split(',').map(v=>v.trim()).filter(Boolean);body.allowed_countries=String(data.get('allowed_countries')||'').split(',').map(v=>v.trim()).filter(Boolean);body.allowed_currencies=String(data.get('allowed_currencies')||'').split(',').map(v=>v.trim()).filter(Boolean);const status=form.querySelector('[data-payment-status]');try{await api('admin/payment-settings',{method:form.dataset.paymentId?'PUT':'POST',body:JSON.stringify(body)});showToast('تم حفظ إعدادات وسيلة الدفع.','success');const fresh=await api('admin/payment-settings');items.splice(0,items.length,...(fresh.items||[]));selected=items.find(v=>v.provider_code===body.provider_code&&v.environment===body.environment)||items[0]||selected;refresh();}catch(error){status.textContent=error.message;showToast(error.message,'error');}});form?.querySelector('[data-payment-test]')?.addEventListener('click',async()=>{try{const result=await api(`admin/payment-settings/${form.dataset.paymentId}/test`,{method:'POST'});showToast(result.ok?result.message:`${result.message||'فشل الاختبار.'}${result.http_status?` (${result.http_status})`:''}`,result.ok?'success':'error');}catch(error){showToast(error.message,'error');}});form?.querySelector('[data-payment-delete]')?.addEventListener('click',async()=>{if(!confirm('هل تريد حذف إعداد وسيلة الدفع؟'))return;try{await api(`admin/payment-settings/${form.dataset.paymentId}`,{method:'DELETE'});showToast('تم حذف الإعداد.','success');const fresh=await api('admin/payment-settings');items.splice(0,items.length,...(fresh.items||[]));selected=items[0]||{provider_code:'moyasar',environment:'sandbox'};refresh();}catch(error){showToast(error.message,'error');}});};
    host.querySelector('[data-payment-new]')?.addEventListener('click',()=>{selected={provider_code:'moyasar',environment:'sandbox',display_name_ar:'',provider_name:'Moyasar',payment_type:'gateway',methods:['mada','visa','mastercard','apple_pay']};refresh();});
    host.querySelector('.payment-setting-list')?.addEventListener('click',event=>{const button=event.target.closest('[data-payment-select]');if(!button)return;selected=items.find(item=>Number(item.id)===Number(button.dataset.paymentSelect))||selected;refresh();});
    bindEditor();
    host.querySelector('#tax-settings-form')?.addEventListener('submit',async event=>{event.preventDefault();const form=event.currentTarget;const data=new FormData(form);const body=Object.fromEntries(data);body.vat_enabled=data.get('vat_enabled')==='1';try{await api('admin/tax-settings',{method:'PUT',body:JSON.stringify(body)});showToast('تم حفظ إعدادات الفاتورة.','success');}catch(error){showToast(error.message,'error');}});
  }
  function syncSidebarActive(){ const page=state.dashboardPage; const setupIds=['countries','cities','buses','drivers','settings','otp_settings','manage','permissions']; const accountIds=['customers','agents','agent_finance','agent_credit','agent_transactions','agent_requests','company_staff','audit_log','company_finance','company_finance_ops','accounting','payments','currencies','exchange_rates','payment_settings','banks']; $$('#sidebar [data-dash]').forEach(b=>b.classList.toggle('active',b.dataset.dash===page)); $('#sidebar [data-system-setup]')?.classList.toggle('active',page==='system_setup'||setupIds.includes(page)); $('#sidebar [data-accounts]')?.classList.toggle('active',page==='accounts'||accountIds.includes(page)); }
  async function loadDashboardPage(page){ if(!$('#dash-page'))return; operationContextCache=null; state.dashboardPage=dashboardPageMeta[page]?page:'home'; sessionStorage.setItem('bus-dashboard-page',state.dashboardPage); syncSidebarActive(); const meta=dashboardPageMeta[state.dashboardPage]||dashboardPageMeta.home; $('#template-page-title').textContent=meta[0]; $('#template-page-breadcrumb').textContent=meta[1]; const host=$('#dash-page'); host.innerHTML=empty('يتم تحميل بيانات القسم…'); try { if(state.dashboardPage==='home') return dashboardHomeAdvanced(host); if(state.dashboardPage==='android_app') return dashboardAndroidApp(host); if(state.dashboardPage==='bookings') return dashboardBookings(host); if(state.dashboardPage==='book_trip') return dashboardBookTrip(host); if(state.dashboardPage==='requests') return dashboardAgentRequests(host); if(state.dashboardPage==='account_statement') return dashboardTransactions(host); if(state.dashboardPage==='profile') return dashboardAgentProfile(host); if(state.dashboardPage==='settings') return role==='agent'?dashboardAgentSettings(host):dashboardSettings(host); if(state.dashboardPage==='cms') return dashboardCms(host); if(state.dashboardPage==='payments') return role==='agent'?dashboardAgentPayments(host):dashboardPayments(host); if(state.dashboardPage==='operations') return dashboardOperations(host); if(state.dashboardPage==='countries') return dashboardCountries(host); if(state.dashboardPage==='currencies') return dashboardCurrencies(host); if(state.dashboardPage==='exchange_rates') return dashboardExchangeRates(host); if(state.dashboardPage==='currencies') return dashboardCurrencies(host); if(state.dashboardPage==='exchange_rates') return dashboardExchangeRates(host); if(state.dashboardPage==='cities') return dashboardCities(host); if(state.dashboardPage==='companies') return dashboardCompanies(host); if(state.dashboardPage==='routes') return window.BusAdminPages?.routes?.(host) || dashboardRoutes(host); if(state.dashboardPage==='route_stops') return window.BusAdminPages?.subroutes?.(host) || dashboardRouteStops(host); if(state.dashboardPage==='stations') return window.BusAdminPages?.stations?.(host) || dashboardRouteStops(host); if(state.dashboardPage==='buses') return dashboardBuses(host); if(state.dashboardPage==='drivers') return dashboardDrivers(host); if(state.dashboardPage==='trips') return dashboardTrips(host); if(state.dashboardPage==='agents') return dashboardAgents(host); if(state.dashboardPage==='agent_finance') return dashboardAgentFinance(host); if(state.dashboardPage==='agent_credit') return dashboardAgentCredit(host); if(state.dashboardPage==='agent_transactions') return dashboardAgentTransactions(host); if(state.dashboardPage==='agent_transactions') return dashboardAgentTransactions(host); if(state.dashboardPage==='company_finance') return dashboardCompanyFinance(host); if(state.dashboardPage==='company_finance_ops') return dashboardCompanyFinanceOps(host); if(state.dashboardPage==='accounting') return dashboardAccounting(host); if(state.dashboardPage==='company_staff') return dashboardCompanyStaff(host); if(state.dashboardPage==='audit_log') return dashboardAuditLog(host); if(state.dashboardPage==='payment_settings') return dashboardPaymentSettingsV2(host); if(state.dashboardPage==='agent_finance') return dashboardAgentFinance(host); if(state.dashboardPage==='agent_credit') return dashboardAgentCredit(host); if(state.dashboardPage==='agent_transactions') return dashboardAgentTransactions(host); if(state.dashboardPage==='agent_transactions') return dashboardAgentTransactions(host); if(state.dashboardPage==='security') return dashboardSecurity(host); if(state.dashboardPage==='customers') return dashboardCustomers(host); if(state.dashboardPage==='manage') return dashboardManagement(host); if(state.dashboardPage==='permissions') return dashboardPermissions(host); if(state.dashboardPage==='otp_settings') return dashboardOtpSettings(host); if(state.dashboardPage==='languages') return dashboardLanguages(host); if(state.dashboardPage==='translations') return dashboardTranslations(host); if(state.dashboardPage==='banks') return dashboardBanks(host); if(state.dashboardPage==='contact_messages') return dashboardContactMessages(host); if(state.dashboardPage==='wallet') return dashboardWallet(host); if(state.dashboardPage==='transactions') return dashboardTransactions(host); if(state.dashboardPage==='commissions') return dashboardCommissions(host); if(state.dashboardPage==='reports') return dashboardReports(host); if(state.dashboardPage==='tickets') return dashboardTickets(host); if(state.dashboardPage==='agent_requests') return dashboardAgentRequests(host); if(state.dashboardPage==='agent_reports') return dashboardAgentReports(host); if(state.dashboardPage==='fee_policy') return dashboardFeePolicy(host); if(state.dashboardPage==='company_cities') return dashboardCompanyCities(host); if(state.dashboardPage==='company_currencies') return dashboardCompanyCurrencies(host); if(state.dashboardPage==='notifications') return showNotifications(true); } catch(error){host.innerHTML=empty(error.message);showToast(error.message,'error');} }
  async function dashboardHome(host){const {summary}=await api('dashboard/summary');const comparison=summary.monthly_comparison||{};const trend=Number(comparison.percentage||0);const trendLabel=trend>0?`ارتفاع ${trend}%`:trend<0?`انخفاض ${Math.abs(trend)}%`:'بدون تغير';const trendClass=trend>0?'trend-up':trend<0?'trend-down':'trend-flat';host.innerHTML=`${dashTitle(role==='agent'?'نظرة عامة على حسابك':'نظرة عامة على المنصة','مؤشرات تشغيل حية من قاعدة البيانات — تحديث مباشر عند الانتقال بين الأقسام.')}${stats([{l:'إجمالي الحجوزات',v:summary.bookings,i:'▣',c:'#3b82f6'},{l:'بانتظار التأكيد',v:summary.pending_bookings,i:'◷',c:'#f59e0b'},{l:'حجوزات مؤكدة',v:summary.confirmed_bookings,i:'✓',c:'#10b981'},{l:'رحلات مفتوحة',v:summary.open_trips,i:'◉',c:'#06b6d4'}])}<section class="dashboard-insight-grid"><article class="insight-card"><span>حجوزات الشهر الحالي</span><strong>${comparison.current_bookings||0}</strong><small>${comparison.current_month||'هذا الشهر'} · مؤكدة: ${comparison.current_confirmed||0}</small></article><article class="insight-card"><span>حجوزات الشهر السابق</span><strong>${comparison.previous_bookings||0}</strong><small>${comparison.previous_month||'الشهر السابق'} · مؤكدة: ${comparison.previous_confirmed||0}</small></article><article class="insight-card ${trendClass}"><span>التغير الشهري</span><strong>${trend>0?'+':''}${trend}%</strong><small>${trendLabel} مقارنة بالشهر السابق</small></article></section><div class="dash-grid"><section class="panel"><div class="panel-head"><h3>آخر الحجوزات</h3><button class="linkish" data-dash="bookings">عرض الكل</button></div><div class="panel-body" id="mini-bookings"></div></section><section class="panel"><div class="panel-head"><h3>الوصول السريع</h3></div><div class="panel-body"><div class="template-activity"><div class="template-activity-row"><span class="template-activity-dot">✓</span><div><b>الحجوزات والتذاكر</b><small>راجع الطلبات وأصدر التذاكر من القسم المخصص.</small></div></div><div class="template-activity-row"><span class="template-activity-dot">⚙</span><div><b>تشغيل المنصة</b><small>أدر المسارات والباصات والرحلات من مكان واحد.</small></div></div><div class="template-activity-row"><span class="template-activity-dot">◔</span><div><b>تقارير منظمة</b><small>صفِّ البيانات حسب الشركة والعملة والفترة.</small></div></div></div><button class="btn btn-primary" style="margin-top:19px" data-dash="${role==='agent'?'wallet':'reports'}">${role==='agent'?'عرض الرصيد والائتمان':'فتح التقارير'}</button></div></section></div>`; $$('[data-dash]',host).forEach(b=>b.addEventListener('click',()=>navigateDashboard(b.dataset.dash)));const {items}=await api(role==='agent'?'agent/bookings':'bookings');$('#mini-bookings').innerHTML=bookingTable(items.slice(0,5),role==='admin');}
  const dashboardNumber=(value)=>new Intl.NumberFormat(uiLocale(),{maximumFractionDigits:1}).format(Number(value||0));
  const dashboardPercent=(value)=>`${Number(value||0)>0?'+':''}${dashboardNumber(value)}%`;
  const dashboardChange=(current,previous)=>previous>0?((Number(current||0)-Number(previous||0))/Number(previous)*100):Number(current||0)>0?100:0;
  const dashboardDate=(value)=>value?new Intl.DateTimeFormat(uiLocale(),{day:'numeric',month:'short',hour:'numeric',minute:'2-digit'}).format(new Date(String(value).replace(' ','T'))):'—';
  function dashboardFilterMarkup(filters){
    const option=(items,key,label)=>`<select name="${key}" aria-label="${label}"><option value="">${label}</option>${(items||[]).map(item=>`<option value="${item.id}">${esc(item.trade_name||item.name_ar||item.full_name||item.code)}</option>`).join('')}</select>`;
    return `<section class="panel dashboard-filters"><div class="panel-head"><h3>الفترة والفلاتر</h3><span class="muted">تتحدث البطاقات والرسوم من قاعدة البيانات مباشرة</span></div><div class="panel-body"><div class="dashboard-filter-grid"><select name="period" aria-label="الفترة"><option value="this_week" selected>هذا الأسبوع</option><option value="today">اليوم</option><option value="this_month">هذا الشهر</option><option value="previous_month">الشهر السابق</option><option value="this_year">هذا العام</option><option value="custom">نطاق مخصص</option></select>${option(filters.companies,'company_id','كل الشركات')}${option(filters.agents,'agent_id','كل الوكلاء')}${option(filters.routes,'route_id','كل المسارات')}${option(filters.currencies,'currency_id','كل العملات')}<input type="date" name="start_date" aria-label="من تاريخ" hidden><input type="date" name="end_date" aria-label="إلى تاريخ" hidden><button class="btn btn-primary" type="button" data-dashboard-refresh>تطبيق الفلاتر</button></div></div></section>`;
  }
  function dashboardPeriodLabels(period = {}) { const key = String(period.key || 'this_month'); if (key === 'today') return { current: 'اليوم', previous: 'أمس' }; if (key === 'this_week') return { current: 'هذا الأسبوع', previous: 'الأسبوع السابق' }; if (key === 'this_year') return { current: 'هذا العام', previous: 'العام السابق' }; if (key === 'custom') return { current: 'النطاق المحدد', previous: 'النطاق السابق' }; if (key === 'previous_month') return { current: 'الشهر السابق', previous: 'الشهر الأسبق' }; return { current: 'هذا الشهر', previous: 'الشهر السابق' }; }
  function dashboardMetricCard(title,value,icon,current,previous,unit='',details='',labels={current:'الفترة الحالية',previous:'الفترة السابقة'},periodCards=null,metricKey='bookings'){
    const compareCurrent=Number(periodCards?.month?.[metricKey] ?? current ?? 0);
    const comparePrevious=Number(periodCards?.previous_month?.[metricKey] ?? previous ?? 0);
    const delta=dashboardChange(compareCurrent,comparePrevious);
    const trendClass=delta>0?'trend-up':delta<0?'trend-down':'trend-flat';
    const trendLabel=delta>0?'ارتفاع':delta<0?'انخفاض':'بدون تغير';
    const boxColor={bookings:'bg-info',sales:'bg-success',trips:'bg-primary',booked_seats:'bg-warning',cancelled:'bg-danger',agents:'bg-teal',companies:'bg-indigo'}[metricKey]||'bg-info';
    const trendIcon=delta>0?'bi-arrow-up-circle-fill':delta<0?'bi-arrow-down-circle-fill':'bi-dash-circle'; const trendRow=`<div class="stat-compare-trend ${trendClass}"><i class="bi ${trendIcon}" aria-hidden="true"></i><b>${dashboardPercent(delta)}</b><small>مقارنة بالشهر السابق</small></div>`; const periodRows=periodCards?`<div class="stat-period-summary"><span class="period-item period-week"><i class="bi bi-calendar-week" aria-hidden="true"></i><span class="period-label">الأسبوع</span><b class="period-number" dir="ltr">${dashboardNumber(periodCards.week?.[metricKey])}${unit}</b></span><span class="period-item period-month"><i class="bi bi-calendar3" aria-hidden="true"></i><span class="period-label">الشهر</span><b class="period-number" dir="ltr">${dashboardNumber(periodCards.month?.[metricKey])}${unit}</b></span></div>`:`<div class="stat-period-summary stat-compare"><span>${labels.current}: <b>${dashboardNumber(current)}</b></span><span>${labels.previous}: <b>${dashboardNumber(previous)}</b></span></div>`;
    return `<article class="small-box ${boxColor} dashboard-smart-card dashboard-metric-${metricKey} ${trendClass}"><div class="inner"><div class="small-box-heading"><span class="stat-label">${title}</span><span class="small-box-badge"><i class="bi bi-${icon}" aria-hidden="true"></i></span></div><h3 class="stat-value">${value}${unit}</h3>${periodRows}${details?`<div class="stat-details"><i class="bi bi-info-circle" aria-hidden="true"></i><span>${details}</span></div>`:''}${trendRow}</div><div class="icon" aria-hidden="true"><i class="bi bi-${icon}"></i></div><div class="small-box-footer stat-more-footer"><span>${window.i18n?.('مزيد من المعلومات')||'مزيد من المعلومات'}</span><i class="bi bi-link-45deg" aria-hidden="true"></i></div><span class="stat-accent" aria-hidden="true"></span></article>`;
  }
  function dashboardChartCard(title,id){return `<section class="panel dashboard-chart-panel"><div class="panel-head"><h3>${title}</h3></div><div class="panel-body"><div class="dashboard-chart-wrap"><canvas id="${id}" aria-label="${title}"></canvas><div class="dashboard-chart-empty" id="${id}-empty" hidden>لا توجد بيانات كافية للعرض</div></div></div></section>`;}
  function dashboardTableRows(items,kind,financial){if(!items?.length)return `<tr><td colspan="9">${empty('لا توجد بيانات كافية للعرض.')}</td></tr>`;return items.map(item=>kind==='bookings'?`<tr><td>${esc(item.booking_number)}</td><td>${esc(item.customer_name)}</td><td>${esc(item.agent_name||'مباشر')}</td><td>${esc(item.company_name)}</td><td>${esc(item.trip_number)}</td><td>${dashboardDate(item.created_at)}</td><td>${financial?money(item.total_amount,item.currency_symbol):'—'}</td><td>${status(item.status)}</td><td><button class="btn ${['confirmed','completed'].includes(String(item.status)) ? 'btn-primary' : 'btn-outline'} btn-sm" data-booking-detail="${item.id}">${['confirmed','completed'].includes(String(item.status)) ? '<i class="bi bi-ticket-perforated"></i> عرض التذكرة' : 'عرض التفاصيل'}</button></td></tr>`:`<tr><td>${esc(item.company_name)}</td><td>${esc(item.route_name)}</td><td>${dashboardDate(item.departure_at)}</td><td>${esc(item.bus_number || 'مقاعد وسيط')}</td><td>${dashboardNumber(item.total_seats)}</td><td>${dashboardNumber(item.available_seats)}</td><td>${status(item.status)}</td></tr>`).join('');}
  function dashboardMiniTable(title,head,rows,action=''){return `<section class="panel dashboard-data-panel"><div class="panel-head"><h3>${title}</h3>${action}</div><div class="panel-body"><div class="table-scroll"><table class="data-table"><thead><tr>${head.map(item=>`<th>${item}</th>`).join('')}</tr></thead><tbody>${rows}</tbody></table></div></div></section>`;}
  async function dashboardHomeAdvanced(host) {
    const isAgent = role === 'agent';
    const readFilters = () => Object.fromEntries([...host.querySelectorAll('.dashboard-filters [name]')].filter((input) => !input.hidden && input.value).map((input) => [input.name, input.value]));
    const render = async () => {
      host.innerHTML = empty('يتم تحميل بيانات لوحة التحكم…');
      const query = new URLSearchParams(readFilters()).toString();
      const response = await api(`dashboard/overview${query ? `?${query}` : ''}`);
      const overview = response.overview || {};
      const metrics = overview.metrics || {};
      const finance = Boolean(overview.can_view_financials);
      const periodLabels = dashboardPeriodLabels(overview.period || {});
      const periodCards = overview.period_cards || null;
      const cards = [
         dashboardMetricCard('الحجوزات', dashboardNumber(metrics.today_bookings), 'calendar2-check', metrics.bookings, metrics.previous_bookings, '', '', periodLabels, periodCards, 'bookings'),
         finance ? dashboardMetricCard('المبيعات والأرباح', dashboardNumber(metrics.sales), 'graph-up-arrow', metrics.sales, metrics.previous_sales, '', `اليوم: <b>${dashboardNumber(metrics.today_sales)}</b> · الربح الحالي: <b>${dashboardNumber(metrics.profit)}</b> · ربح السابقة: <b>${dashboardNumber(metrics.previous_profit)}</b>`, periodLabels, periodCards, 'sales'): '',
         dashboardMetricCard('الرحلات', dashboardNumber(metrics.trips), 'bus-front', metrics.trips, metrics.previous_trips, '', `المفتوحة: <b>${dashboardNumber(metrics.open_trips)}</b> · المكتملة: <b>${dashboardNumber(metrics.completed_trips)}</b>`, periodLabels, periodCards, 'trips'),
         dashboardMetricCard('المقاعد والإشغال', `${dashboardNumber(metrics.occupancy)}%`, 'grid-3x3-gap', metrics.booked_seats, metrics.total_seats, '', `الإجمالي: <b>${dashboardNumber(metrics.total_seats)}</b> · المتاح: <b>${dashboardNumber(metrics.available_seats)}</b>`, periodLabels, periodCards, 'booked_seats'),
         dashboardMetricCard('الإلغاءات', dashboardNumber(metrics.cancelled), 'x-circle', metrics.cancelled, metrics.previous_cancelled, '', `نسبة الإلغاء: <b>${metrics.bookings ? dashboardNumber((metrics.cancelled / metrics.bookings) * 100) : 0}%</b>`, periodLabels, periodCards, 'cancelled'),
         isAgent ? '' : dashboardMetricCard('الوكلاء', dashboardNumber(metrics.current_agents), 'people', metrics.current_agents, metrics.previous_agents, '', `الإجمالي: <b>${dashboardNumber(metrics.total_agents)}</b> · النشطون: <b>${dashboardNumber(metrics.active_agents)}</b>`, periodLabels, periodCards, 'agents'),
         isAgent ? '' : dashboardMetricCard('الشركات', dashboardNumber(metrics.current_companies), 'building', metrics.current_companies, metrics.previous_companies, '', `الإجمالي: <b>${dashboardNumber(metrics.total_companies)}</b> · النشطة: <b>${dashboardNumber(metrics.active_companies)}</b>`, periodLabels, periodCards, 'companies'),
      ].join('');
      const latestRows = dashboardTableRows(overview.latest_bookings, 'bookings', finance);
      const upcomingRows = dashboardTableRows(overview.upcoming_trips, 'trips', finance);
      const companyRows = (overview.top_companies || []).map((item) => { const occupancy = Number(item.total_seats || 0) ? (Number(item.booked_seats || 0) / Number(item.total_seats) * 100) : 0; const rating = Number(item.rating_count || 0) ? `⭐ ${dashboardNumber(item.rating)} (${dashboardNumber(item.rating_count)})` : 'لا توجد تقييمات'; return `<tr><td>${esc(item.company_name)}</td><td>${dashboardNumber(item.trips)}</td><td>${dashboardNumber(item.bookings)}</td><td>${finance ? dashboardNumber(item.sales) : '—'}</td><td>${esc(rating)}</td><td>${dashboardNumber(occupancy)}%</td></tr>`; }).join('') || `<tr><td colspan="6">${empty('لا توجد بيانات كافية للعرض.')}</td></tr>`;
      const agentRows = (overview.top_agents || []).map((item) => { const rating = Number(item.rating_count || 0) ? `⭐ ${dashboardNumber(item.rating)} (${dashboardNumber(item.rating_count)})` : 'لا توجد تقييمات'; return `<tr><td>${esc(item.agent_name)}</td><td>${dashboardNumber(item.bookings)}</td><td>${finance ? dashboardNumber(item.sales) : 'متاح حسب الصلاحية'}</td><td>${esc(rating)}</td><td>${finance ? dashboardNumber(item.commission) : '—'}</td><td>${finance ? dashboardNumber(item.balance) : '—'}</td><td>${finance ? dashboardNumber(item.debt) : '—'}</td></tr>`; }).join('') || `<tr><td colspan="7">${empty('لا توجد بيانات كافية للعرض.')}</td></tr>`;
      const alerts = (overview.alerts || []).map((item) => `<div class="dashboard-alert ${esc(item.type)}"><b>${esc(item.message)}</b><small>${dashboardDate(item.departure_at)}</small></div>`).join('') || empty('لا توجد تنبيهات تشغيلية حاليًا.');
      const todayTripCards = (overview.today_trips || []).map((item) => `<article class="dashboard-trip-card"><div class="dashboard-trip-card-head"><div><span class="dashboard-trip-kicker">رحلة اليوم</span><strong dir="ltr">${esc(item.trip_number)}</strong></div>${status(item.status)}</div><div class="dashboard-trip-route"><b>${esc(item.route_name || '—')}</b><small>${esc(item.company_name || '—')}</small></div><div class="dashboard-trip-meta"><span><i class="bi bi-clock"></i>${dashboardDate(item.departure_at)}</span><span><i class="bi bi-people"></i>${dashboardNumber(item.booking_count)} حجز</span><span><i class="bi bi-grid-3x3-gap"></i>${dashboardNumber(item.available_seats)} متاح</span></div><div class="dashboard-trip-booking-split"><span>وكلاء <b>${dashboardNumber(item.agent_booking_count)}</b></span><span>مباشر <b>${dashboardNumber(item.direct_booking_count)}</b></span><span>الإجمالي <b>${dashboardNumber(item.booking_count)}</b></span></div></article>`).join('') || `<div class="dashboard-empty-inline">لا توجد رحلات مجدولة اليوم.</div>`;
      const topAgent = (overview.top_agents || []).find((item) => item.agent_name && item.agent_name !== 'حجز مباشر');
      // بطاقة «أكثر وكيل حجزًا» تخصّ الإدارة فقط؛ لا تُعرض للوكيل لأنها تكشف ترتيب وكلاء آخرين.
      const topAgentHighlight = isAgent ? '' : (topAgent ? `<article class="dashboard-agent-highlight"><span class="dashboard-trip-kicker">أكثر وكيل حجزًا</span><strong>${esc(topAgent.agent_name)}</strong><b>${dashboardNumber(topAgent.bookings)} حجز</b><small>${finance ? `المبيعات: ${dashboardNumber(topAgent.sales)} · العمولة: ${dashboardNumber(topAgent.commission)}` : 'إحصاء الحجوزات حسب الصلاحية'}</small></article>` : `<article class="dashboard-agent-highlight"><span class="dashboard-trip-kicker">حجوزات الوكلاء</span><strong>${dashboardNumber((overview.top_agents || []).reduce((sum, item) => sum + Number(item.agent_name === 'حجز مباشر' ? 0 : item.bookings || 0), 0))}</strong><small>لا توجد حجوزات وكيلة كافية لتحديد الأعلى.</small></article>`);
      const seatPercent = Math.min(100, Number(metrics.occupancy || 0));
      const sections = [
        dashboardMiniTable('آخر الحجوزات', ['رقم الحجز', 'العميل', 'الوكيل', 'الشركة', 'الرحلة', 'التاريخ', 'السعر', 'الحالة', ''], latestRows, '<button class="linkish" data-dash="bookings">عرض جميع الحجوزات</button>'),
        dashboardMiniTable('الرحلات القادمة', ['الشركة', 'المسار', 'الموعد', 'الباص', 'المقاعد', 'المتاح', 'الحالة'], upcomingRows, '<button class="linkish" data-dash="trips">عرض جميع الرحلات</button>'),
      ].join('');
      const rankings = isAgent ? '' : [
        dashboardMiniTable('أفضل شركات النقل', ['الشركة', 'الرحلات', 'الحجوزات', finance ? 'المبيعات' : '—', 'تقييم العملاء', 'الإشغال'], companyRows),
        dashboardMiniTable('أفضل الوكلاء', ['الوكيل', 'الحجوزات', finance ? 'المبيعات' : '—', 'تقييم العملاء', finance ? 'العمولة' : '—', finance ? 'الرصيد' : '—', finance ? 'الدين' : '—'], agentRows),
      ].join('');
      // رسوم مقارنة الشركات والوكلاء تُعرض للإدارة فقط؛ الوكيل يرى رسومًا تخصّ نشاطه دون كشف بيانات الآخرين.
      const charts = [
        dashboardChartCard('الحجوزات والمبيعات حسب اليوم', 'dashboard-booking-chart'),
        dashboardChartCard('حالة الرحلات في الفترة', 'dashboard-trip-chart'),
        dashboardChartCard('حالة المقاعد', 'dashboard-seat-chart'),
        isAgent ? '' : dashboardChartCard('المبيعات حسب الشركة', 'dashboard-company-chart'),
        isAgent ? '' : dashboardChartCard('الحجوزات حسب الوكيل', 'dashboard-agent-chart'),
      ].join('');
      const agentHighlightWrap = topAgentHighlight ? `<div class="dashboard-agent-highlight-wrap">${topAgentHighlight}</div>` : '';
      host.innerHTML = `${dashTitle(role === 'agent' ? 'نظرة عامة على حسابك' : 'نظرة عامة على المنصة', 'لوحة تشغيل موحدة تعتمد على البيانات الحقيقية، مع مقارنة أسبوعية وشهرية داخل كل بطاقة.') }<div class="stats-grid dashboard-smart-grid">${cards}</div><section class="dashboard-today-panel panel"><div class="panel-head"><div><h3>رحلات اليوم</h3><span class="muted">حالة كل رحلة وإجمالي الحجوزات وتقسيم حجوزات الوكلاء والعملاء المباشرين.</span></div><span class="status active">${dashboardNumber((overview.today_trips || []).length)} رحلة</span></div><div class="panel-body"><div class="dashboard-trip-card-grid">${todayTripCards}</div>${agentHighlightWrap}</div></section><div class="dashboard-chart-grid">${charts}</div><div class="dashboard-lower-grid"><section class="panel seat-status-panel"><div class="panel-head"><h3>حالة المقاعد</h3><b>${dashboardNumber(metrics.occupancy)}%</b></div><div class="panel-body"><div class="progress" role="progressbar" aria-valuenow="${metrics.occupancy}" aria-valuemin="0" aria-valuemax="100"><div class="progress-bar" style="width:${seatPercent}%"></div></div><div class="seat-status-values"><span>الإجمالي <b>${dashboardNumber(metrics.total_seats)}</b></span><span>المحجوز <b>${dashboardNumber(metrics.booked_seats)}</b></span><span>المتاح <b>${dashboardNumber(metrics.available_seats)}</b></span></div></div></section><section class="panel alerts-panel"><div class="panel-head"><h3>التنبيهات المهمة</h3><span class="status ${overview.alerts?.length ? 'pending' : 'active'}">${dashboardNumber(overview.alerts?.length)} تنبيه</span></div><div class="panel-body"><div class="dashboard-alert-list">${alerts}</div></div></section></div>${sections}${rankings ? `<div class="dashboard-ranking-grid">${rankings}</div>` : ''}`;
      const period = host.querySelector('[name="period"]');
      const customDates = [...host.querySelectorAll('[name="start_date"], [name="end_date"]')];
      period?.addEventListener('change', (event) => customDates.forEach((input) => { input.hidden = event.target.value !== 'custom'; }));
      host.querySelector('[data-dashboard-refresh]')?.addEventListener('click', render);
      host.querySelectorAll('[data-dash]').forEach((button) => button.addEventListener('click', () => navigateDashboard(button.dataset.dash)));
      drawDashboardCharts(overview);
    };
    try { await render(); } catch (error) { host.innerHTML = `${dashTitle('لوحة التحكم', 'تعذر تحميل البيانات الحالية.')}<section class="panel"><div class="panel-body">${empty(error.message)}</div></section>`; showToast(error.message, 'error'); }
  }
  function drawDashboardCharts(overview) {
    if (!window.Chart) return;
    const series = overview.series || {};
    const daily = series.bookings_sales || [];
    const labels = daily.map((item) => item.label);
    const bookings = daily.map((item) => Number(item.bookings || 0));
    const sales = daily.map((item) => Number(item.sales || 0));
    const trips = series.trips || [];
    const tripLabels = trips.map((item) => ({ open: 'مفتوحة', completed: 'مكتملة', cancelled: 'ملغاة', scheduled: 'مجدولة', expired: 'منتهية' }[item.label] || item.label));
    const tripValues = trips.map((item) => Number(item.total || 0));
    const companies = overview.top_companies || [];
    const agents = overview.top_agents || [];
    const seatMetrics = overview.metrics || {};
    const make = (id, config) => { const canvas = document.getElementById(id); if (!canvas) return; const emptyNode = document.getElementById(`${id}-empty`); if (!config.data.labels.length || config.data.datasets.every((dataset) => dataset.data.every((value) => Number(value || 0) === 0))) { canvas.hidden = true; if (emptyNode) emptyNode.hidden = false; return; } new Chart(canvas, config); };
    const styles = getComputedStyle(document.querySelector('.template-dashboard')); const text = styles.getPropertyValue('--dash-muted') || '#64748b'; const grid = styles.getPropertyValue('--dash-border') || '#e2e8f0';
    const axis = { ticks: { color: text }, grid: { color: grid } };
    make('dashboard-booking-chart', { type: 'line', data: { labels, datasets: [{ label: 'الحجوزات', data: bookings, borderColor: '#3b82f6', backgroundColor: 'rgb(59 130 246/.15)', fill: true, tension: .35 }, { label: 'المبيعات', data: sales, borderColor: '#d89b35', backgroundColor: 'transparent', tension: .35, yAxisID: 'sales' }] }, options: { responsive: true, maintainAspectRatio: false, plugins: { legend: { labels: { color: text } } }, scales: { x: axis, y: { ...axis, beginAtZero: true }, sales: { ...axis, position: 'right', beginAtZero: true, grid: { drawOnChartArea: false } } } } });
    make('dashboard-trip-chart', { type: 'doughnut', data: { labels: tripLabels, datasets: [{ data: tripValues, backgroundColor: ['#3b82f6', '#10b981', '#ef4444', '#f59e0b', '#64748b'] }] }, options: { responsive: true, maintainAspectRatio: false, plugins: { legend: { position: 'bottom', labels: { color: text } } } } });
    make('dashboard-seat-chart', { type: 'doughnut', data: { labels: ['محجوز', 'متاح'], datasets: [{ data: [Number(seatMetrics.booked_seats || 0), Number(seatMetrics.available_seats || 0)], backgroundColor: ['#3b82f6', '#cbd5e1'] }] }, options: { responsive: true, maintainAspectRatio: false, plugins: { legend: { position: 'bottom', labels: { color: text } } } } });
    make('dashboard-company-chart', { type: 'bar', data: { labels: companies.map((item) => item.company_name), datasets: [{ label: 'المبيعات', data: companies.map((item) => Number(item.sales || 0)), backgroundColor: '#d89b35', borderRadius: 7 }] }, options: { responsive: true, maintainAspectRatio: false, plugins: { legend: { labels: { color: text } } }, scales: { x: axis, y: { ...axis, beginAtZero: true } } } });
    make('dashboard-agent-chart', { type: 'bar', data: { labels: agents.map((item) => item.agent_name), datasets: [{ label: 'الحجوزات', data: agents.map((item) => Number(item.bookings || 0)), backgroundColor: '#3b82f6', borderRadius: 7 }] }, options: { indexAxis: 'y', responsive: true, maintainAspectRatio: false, plugins: { legend: { labels: { color: text } } }, scales: { x: { ...axis, beginAtZero: true }, y: axis } } });
  }
  function stats(items){return `<div class="stats-grid">${items.map(item=>`<article class="stat-card" style="--stat:${item.c}"${item.k?` data-stat="${item.k}"`:''}><div class="stat-icon">${item.i}</div><div class="stat-label">${item.l}</div><div class="stat-value">${item.v||0}</div></article>`).join('')}</div>`;}
  function whatsappPhone(value){let raw=String(value||'').trim().replace(/[^\d+]/g,'');if(raw.startsWith('+'))raw=raw.slice(1);if(raw.startsWith('00'))raw=raw.slice(2);if(raw.startsWith('0'))raw=`967${raw.slice(1)}`;if(/^7\d{8}$/.test(raw))raw=`967${raw}`;return raw.length>=8?raw:'';}
  function bookingStatusText(value){return({pending:'قيد المراجعة',confirmed:'مؤكد',completed:'مكتمل',cancelled:'ملغى',rejected:'مرفوض',expired:'منتهي',unpaid:'غير مدفوع',paid:'مدفوع'}[String(value||'')]||String(value||'—'));}
  function whatsappBookingHref(item){const phone=whatsappPhone(item.customer_phone||item.passenger_phone||item.contact_phone||'');if(!phone)return '';const siteName=state.settings?.site_name_ar||'هيّا نسافر';const sender=state.user?.full_name||'فريق خدمة العملاء';const message=`مرحبًا ${item.customer_name||'عميلنا العزيز'}، معك ${sender} من ${siteName}. أتواصل معك بخصوص الحجز رقم ${item.booking_number||'—'}. تفاصيل الحجز: الرحلة ${item.trip_number||'—'}، ${item.company_name||'—'}، موعد الرحلة ${dateTime(item.departure_at)}، الإجمالي ${money(item.total_amount,item.currency_symbol)}، الحالة ${bookingStatusText(item.status)}. إذا احتجت أي مساعدة فنحن هنا لخدمتك.`;return `https://wa.me/${phone}?text=${encodeURIComponent(message)}`;}
  function bookingTable(items,canManage=false){const superAdmin=role==='admin'&&(state.user?.roles||[]).includes('super_admin');return `<div class="table-scroll"><table class="data-table"><thead><tr><th>رقم الحجز</th><th>العميل</th><th>المسار والرحلة</th><th>الإجمالي</th><th>الحالة</th><th></th></tr></thead><tbody>${items.length?items.map(item=>{const whatsapp=canManage?whatsappBookingHref(item):'';const whatsappButton=canManage?(whatsapp?`<a class="btn btn-whatsapp btn-sm" href="${whatsapp}" target="_blank" rel="noopener noreferrer" title="فتح محادثة واتساب مع العميل"><i class="bi bi-whatsapp"></i> واتساب</a>`:`<button class="btn btn-whatsapp btn-sm" type="button" disabled title="لا يوجد رقم هاتف صالح في بيانات الحجز"><i class="bi bi-whatsapp"></i> واتساب</button>`):'';const adminTools=superAdmin?`<button class="btn btn-outline btn-sm" data-booking-passengers="${item.id}"><i class="bi bi-pencil-square"></i> تعديل بيانات المسافر</button> <button class="btn btn-danger-outline btn-sm" data-booking-delete="${item.id}"><i class="bi bi-trash"></i> حذف الحجز</button>`:'';return `<tr><td dir="ltr">${esc(item.booking_number)}</td><td><strong>${esc(item.customer_name||'حجز مباشر')}</strong>${item.customer_phone?`<small class="booking-customer-contact">${esc(item.customer_phone)}</small>`:''}</td><td>${esc(item.trip_number)}<small class="booking-route-hint">${esc(item.company_name||'')}</small></td><td>${money(item.total_amount,item.currency_symbol)}</td><td>${status(item.status)}</td><td><div class="table-actions">${canManage&&item.status==='pending'?`<button class="btn btn-primary btn-sm" data-confirm="${item.id}">تأكيد</button> <button class="btn btn-danger-outline btn-sm" data-reject="${item.id}">رفض</button>`:''}${whatsappButton}${role==='agent'&&['pending','confirmed'].includes(String(item.status))?`<button class="btn btn-outline btn-sm" data-booking-request="${item.id}">تقديم طلب</button>`:''}<button class="btn btn-outline btn-sm" data-booking-detail="${item.id}">عرض البيانات</button>${adminTools}</div></td></tr>`;}).join(''): `<tr><td colspan="6">${empty('لا توجد حجوزات.')}</td></tr>`}</tbody></table></div>`;}
  function adminPassengerInputs(seat, index) { return `<section class="passenger-form"><h3>المسافر ${index + 1} — المقعد ${esc(seatLabel(seat))}</h3><div class="form-grid"><div class="field wide"><label>الاسم الكامل</label><input name="full_name_ar_${index}" placeholder="اكتب الاسم الكامل للمسافر" required></div><div class="field"><label>الجنس</label><select name="gender_${index}" required><option value="">اختر الجنس</option><option value="male">ذكر</option><option value="female">أنثى</option></select></div><div class="field wide"><label>رقم الهاتف</label><div class="phone-field"><select name="phone_country_code_${index}" aria-label="رمز الدولة"><option value="+967" selected>🇾🇪 +967</option><option value="+966">🇸🇦 +966</option><option value="+971">🇦🇪 +971</option></select><input name="phone_${index}" type="tel" inputmode="tel" required></div></div><div class="field"><label>رقم الجواز</label><input name="passport_number_${index}" required></div><div class="field"><label>تاريخ الميلاد</label><input name="birth_date_${index}" type="date" required></div><div class="field"><label>مكان الميلاد</label><input name="birth_place_${index}" required></div><div class="field"><label>تاريخ إصدار الجواز</label><input name="passport_issue_date_${index}" type="date" required></div><div class="field wide"><label>مكان إصدار الجواز</label><input name="passport_issue_place_${index}" required></div></div></section>`; }
  async function openAdminBookingForm(ctx, host, options = {}) {
    const trips = options.trips ? options.trips : (ctx.operations.trips || []).filter((trip) => ['open', 'scheduled'].includes(String(trip.status)) && new Date(String(trip.departure_at).replace(' ', 'T')) > new Date());
    const lockedTripId = Number(options.tripId || 0);
    const formTitle = options.title || 'إنشاء حجز إداري';
    const formIntro = options.intro || 'اختر الرحلة والمقطع والمقاعد، ثم أدخل بيانات كل مسافر. لا يتم تغيير أي حجز قائم.';
    const backdrop = modal(`<h3>${esc(formTitle)}</h3><p class="muted">${esc(formIntro)}</p><form id="admin-booking-form" class="form-grid"><div class="field"><label>الرحلة</label><select name="trip_id" required><option value="">اختر الرحلة</option>${trips.map((trip) => `<option value="${trip.id}" ${lockedTripId && Number(trip.id) === lockedTripId ? 'selected' : ''}>${esc(trip.trip_number)} · ${esc(trip.company_name || '')} · ${esc(dateTime(trip.departure_at))}</option>`).join('')}</select></div><div class="field"><label>المقطع</label><select name="segment_id" required disabled><option value="">اختر الرحلة أولًا</option></select></div><div class="field wide"><div class="admin-seat-picker-head"><label>المقاعد</label><span class="muted" data-admin-seat-count>اختر الرحلة والمقطع أولًا.</span></div><div class="bus-seatmap" data-admin-seat-picker><span class="muted">ستظهر المقاعد المتاحة هنا.</span></div></div><div class="field wide" data-admin-passengers><div class="admin-booking-placeholder">اختر مقعدًا واحدًا على الأقل لإدخال بيانات المسافرين.</div></div><div class="field"><label>طريقة الدفع</label><select name="payment_channel"><option value="company">الدفع في الشركة</option><option value="agent">الدفع عند الوكيل</option><option value="bank_transfer">تحويل بنكي</option></select></div><div class="field"><label>خصم العميل (اختياري)</label><input type="number" name="discount_amount" min="0" step="0.01" value="0" inputmode="decimal"><span class="muted">خصم الوكيل يُحمَّل على عمولته ولا يخفّض مستحقات الشركة؛ ويملك مدير النظام تجاوز حدّ العمولة عند الحاجة.</span></div><div class="field wide"><div class="modal-actions"><button class="btn btn-primary" type="submit" disabled data-admin-booking-submit>حفظ الحجز</button><button class="btn btn-outline" type="button" data-modal-close>إلغاء</button></div></div></form>`, 'admin-booking-modal');
    $('[data-modal-close]', backdrop)?.addEventListener('click', closeModal);
    const form = $('#admin-booking-form', backdrop); const tripSelect = form?.querySelector('[name="trip_id"]'); const segmentSelect = form?.querySelector('[name="segment_id"]'); const seatPicker = form?.querySelector('[data-admin-seat-picker]'); const seatCount = form?.querySelector('[data-admin-seat-count]'); const passengerHost = form?.querySelector('[data-admin-passengers]'); const submit = form?.querySelector('[data-admin-booking-submit]'); const selected = new Set();
    const renderPassengers = () => { const seats = [...selected]; passengerHost.innerHTML = seats.length ? `<div class="admin-passenger-heading"><h3>بيانات المسافرين</h3><span class="muted">${seats.length} مقعد</span></div>${seats.map((seat, index) => adminPassengerInputs(seat, index)).join('')}` : '<div class="admin-booking-placeholder">اختر مقعدًا واحدًا على الأقل لإدخال بيانات المسافرين.</div>'; submit.disabled = seats.length < 1; };
    // يعرض الوكيل مخطط الباص الحقيقي نفسه المستخدم في واجهة العميل (إعادة استخدام
    // seatMapShellMarkup/seatLayoutRowsMarkup/seatButtonMarkup دون تكرار المكوّنات).
    const loadSeats = async () => { selected.clear(); seatPicker.innerHTML = '<span class="muted">جارٍ تحميل المقاعد…</span>'; renderPassengers(); const tripId = Number(tripSelect.value || 0); const segmentId = Number(segmentSelect.value || 0); if (!tripId || !segmentId) return; try { const data = await api(`trips/${tripId}/seats?segment_id=${segmentId}`); const seats = data.items || []; if (!seats.length) { seatPicker.innerHTML = '<span class="muted">لا توجد مقاعد لهذه الرحلة.</span>'; return; } const orderedSeats = [...seats].sort((a, b) => Number(a.seat_row || 0) - Number(b.seat_row || 0) || String(a.seat_code).localeCompare(String(b.seat_code))); const available = seats.filter((seat) => Number(seat.is_booked) !== 1 && !(seat.seat_is_available !== undefined && Number(seat.seat_is_available) === 0)).length; seatCount.textContent = `${available} مقعد متاح`; seatPicker.innerHTML = `${seatMapShellMarkup(seatLayoutRowsMarkup(orderedSeats, seatButtonMarkup))}<div class="legend seat-legend"><span><i class="dot available-dot"></i>متاح</span><span class="seat-gender-legend"><i class="dot" style="background:#1f9cf0"></i>ذكر</span><span class="seat-gender-legend"><i class="dot" style="background:#ef5a94"></i>أنثى</span><span><i class="dot busy-dot"></i>محجوز</span><span><i class="dot frozen-dot"></i>غير متاح</span><span><i class="dot selected-dot"></i>اختيارك</span></div>`; seatPicker.querySelectorAll('[data-seat]').forEach((button) => button.addEventListener('click', () => { const code = button.dataset.seat; if (selected.has(code)) { selected.delete(code); button.classList.remove('selected'); button.setAttribute('aria-pressed', 'false'); } else if (selected.size < 8) { selected.add(code); button.classList.add('selected'); button.setAttribute('aria-pressed', 'true'); } else { showToast('الحد الأقصى للحجز الواحد هو 8 مقاعد.', 'error'); return; } seatCount.textContent = `${selected.size} مقعد مختار`; renderPassengers(); })); } catch (error) { seatPicker.innerHTML = `<span class="status rejected">${esc(error.message)}</span>`; } };
    const loadSegments = async () => { const tripId = Number(tripSelect.value || 0); segmentSelect.innerHTML = '<option value="">اختر المقطع</option>'; segmentSelect.disabled = !tripId; if (!tripId) return; try { const data = await api(`trips/${tripId}`); (data.item?.segments || []).forEach((segment) => { segmentSelect.insertAdjacentHTML('beforeend', `<option value="${segment.id}">${esc(segment.origin_station || segment.origin_name || segment.origin_name_ar || '')} ← ${esc(segment.destination_station || segment.destination_name || segment.destination_name_ar || '')}</option>`); }); } catch (error) { showToast(error.message, 'error'); } };
    tripSelect?.addEventListener('change', loadSegments);
    segmentSelect?.addEventListener('change', loadSeats);
    form?.addEventListener('submit', async (event) => { event.preventDefault(); if (!selected.size || form.dataset.submitting === '1') return; const values = Object.fromEntries(new FormData(form)); const passengers = [...selected].map((_, index) => ({ full_name_ar: values[`full_name_ar_${index}`], gender: values[`gender_${index}`], phone_country_code: values[`phone_country_code_${index}`], phone: values[`phone_${index}`], passport_number: values[`passport_number_${index}`], birth_date: values[`birth_date_${index}`], birth_place: values[`birth_place_${index}`], passport_issue_date: values[`passport_issue_date_${index}`], passport_issue_place: values[`passport_issue_place_${index}`] })); form.dataset.submitting = '1'; submit.disabled = true; submit.textContent = 'جارٍ حفظ الحجز…'; try { await api('bookings', { method: 'POST', body: JSON.stringify({ trip_id: Number(values.trip_id), segment_id: Number(values.segment_id), seats: [...selected], passengers, payment_channel: values.payment_channel || 'company', bank_id: null, discount_amount: Number(String(values.discount_amount || '').replace(/[^0-9.]/g, '')) || 0 }) }); closeModal(); showToast(options.successMessage || 'تم إنشاء الحجز الإداري بنجاح.', 'success'); await dashboardBookings(host); } catch (error) { form.dataset.submitting = ''; submit.disabled = false; submit.textContent = 'حفظ الحجز'; showToast(error.message, 'error'); } });
    if (lockedTripId) { tripSelect.value = String(lockedTripId); await loadSegments(); const preSegmentId = Number(options.segmentId || 0); if (preSegmentId) { segmentSelect.value = String(preSegmentId); await loadSeats(); } }
  }
  // يستخدم الوكيل نفس نموذج البحث وبطاقات الرحلات المعروضة على الموقع العام
  // (searchForm / renderTripCard من RihlaPublicTemplate) لضمان تطابق الحقول والتصميم والبيانات.
  function agentTripSearchPanel(){
    const tpl = window.RihlaPublicTemplate;
    if(!tpl?.searchForm) return `<section class="panel agent-trip-search"><div class="panel-body">${empty('تعذر تحميل نموذج البحث. أعد تحديث الصفحة ثم حاول مجددًا.')}</div></section>`;
    const ctx = publicTemplateContext();
    // تُوضع فئة public-dark على القسم الأب لتصل إلى .rihla-public المُضمَّن داخله، فيُعاد
    // استخدام قواعد الوضع الليلي الخاصة بالموقع العام على نموذج البحث وبطاقات الرحلات.
    // وتسجّل السمة data-agent-booking-surface لتُزامن الفئة عند تبديل الثيم من الشريط العلوي.
    const dark = agentThemeIsDark() ? ' public-dark' : '';
    return `<section class="panel agent-trip-search${dark}" data-agent-booking-surface="1"><div class="panel-head"><div><h3>البحث عن رحلة للحجز</h3><span class="muted">ابحث بنفس طريقة صفحة الموقع الرئيسية، ثم اختر الرحلة من البطاقات لحجز المقاعد وإدخال بيانات المسافرين.</span></div></div><div class="panel-body"><div class="rihla-public agent-public-embed">${tpl.searchForm(ctx)}<div class="agent-trip-results" data-agent-trip-results>${empty('ابدأ البحث لعرض الرحلات المتاحة للحجز.')}</div></div></div></section>`;
  }
  function bindAgentTripSearch(host){
    const form=host.querySelector('#public-search-form');
    const results=host.querySelector('[data-agent-trip-results]');
    const tpl=window.RihlaPublicTemplate;
    if(!form||!results||!tpl?.renderTripCard)return;
    const baseCtx=publicTemplateContext();
    // زر «احجز الآن» في بطاقة الرحلة يفتح شاشة اختيار المقاعد الكاملة داخل لوحة الوكيل
    // (نفس تصميم وتفاصيل شاشة العميل: المخطط + نموذج المسافرين + الدفع) بدل النافذة المنبثقة.
    const ctx={...baseCtx,chooseTrip:(id,segmentId)=>{const trip=(state.search?.trips||[]).find((item)=>Number(item.id)===Number(id));if(!trip)return;const segment=Number(segmentId)||Number(trip.segment_id)||0;loadAgentSeatStep(Number(id),segment);}};
    tpl.bindCityPickers?.(ctx, host);
    host.querySelector('#public-swap')?.addEventListener('click',()=>tpl.swapCityValues?.(host));
    form.addEventListener('submit',async(event)=>{
      event.preventDefault();
      const query=Object.fromEntries(new FormData(form));
      if(!query.origin_city_id||!query.destination_city_id)return showToast('اختر مدينة الانطلاق والوصول أولًا.','error');
      if(query.origin_city_id===query.destination_city_id)return showToast('لا يمكن أن تكون مدينة الانطلاق هي مدينة الوصول.','error');
      results.innerHTML=empty('جارٍ البحث في الرحلات المتاحة…');
      try{
        const busType=query.bus_type?`&bus_type=${encodeURIComponent(query.bus_type)}`:'';
        const {items}=await api(`trips/search?origin_city_id=${query.origin_city_id}&destination_city_id=${query.destination_city_id}&date=${query.date}${busType}`);
        state.search={...query,trips:items};
        if(!items.length){results.innerHTML=tpl.emptyState('لا توجد رحلات مطابقة','','جرّب تغيير تاريخ السفر أو مدينتي الانطلاق والوصول، ثم ابحث مجددًا.');return;}
        results.innerHTML=`<div class="trip-grid">${items.map((trip)=>tpl.renderTripCard(ctx,trip)).join('')}</div>`;
        tpl.bindResults(ctx);
        tpl.fixTripCardTimes(ctx);
      }catch(error){results.innerHTML=empty(error.message);showToast(error.message,'error');}
    });
  }
  // ---------- صفحات بوابة الوكيل (حجز رحلة / مدفوعات / الملف الشخصي / الإعدادات) ----------
  const agentTransactionTypeLabel = (type) => ({top_up:'شحن رصيد',deduction:'خصم',booking:'حجز',credit_usage:'استخدام الحد الائتماني',debt_payment:'سداد مديونية',refund:'استرداد',settlement:'تسوية',commission:'عمولة',admin_adjustment:'تعديل إداري',reversal:'عكس حركة'}[String(type)]||String(type));
  async function dashboardBookTrip(host){
    if(role!=='agent'){host.innerHTML=empty('هذه الصفحة مخصصة لحسابات الوكلاء.');return;}
    if(!state.cities.length){try{await preloadPublic();}catch{}}
    host.innerHTML=`${dashTitle('حجز رحلة جديدة','ابحث بنفس طريقة الموقع الرئيسي، ثم اختر الرحلة لحجز المقاعد وإدخال بيانات المسافرين.')}${agentTripSearchPanel()}`;
    bindAgentTripSearch(host);
  }
  // شاشة اختيار المقاعد داخل لوحة الوكيل: تُعرض كصفحة كاملة (لا نافذة منبثقة) وبنفس مكوّنات
  // وتفاصيل شاشة العميل عبر إعادة استخدام renderSeatSelection مع تحديد مستضيف المحتوى #dash-page.
  async function loadAgentSeatStep(tripId, segmentId){
    const host=$('#dash-page');
    if(!host)return;
    if(!tripId||!segmentId){showToast('تعذّر تحديد الرحلة أو المقطع المطلوب.','error');return;}
    host.innerHTML=empty('يتم تحميل مقاعد الرحلة…');
    try{
      const [{item:trip},seats]=await Promise.all([api(`trips/${tripId}`),api(`trips/${tripId}/seats?segment_id=${segmentId}`)]);
      const segment=(trip.segments||[]).find((item)=>Number(item.id)===Number(segmentId));
      if(!segment)throw new Error('مقطع الرحلة المطلوب غير متاح.');
      state.trip={...trip,segmentId:Number(segmentId),segment};
      state.seats=seats.items||[];
      state.selectedSeats=[];
      state.pendingPassengerValues=null;
      host.innerHTML='';
      const surface=agentBookingSurface();
      host.appendChild(surface);
      renderSeatSelection({host:surface,header:'',agent:true,back:()=>dashboardBookTrip(host)});
    }catch(error){host.innerHTML=empty(error.message||'تعذّر تحميل الرحلة.');showToast(error.message||'تعذّر تحميل الرحلة.','error');}
  }
  async function dashboardAgentPayments(host){
    const {items}=await api('agent/transactions');
    const paymentTypes=new Set(['top_up','debt_payment','settlement','refund','admin_adjustment','deduction','credit_usage']);
    const rows=(items||[]).filter(item=>paymentTypes.has(String(item.transaction_type)));
    host.innerHTML=`${dashTitle('سجل المدفوعات','الشحن والسداد والتسويات والاستردادات المسجلة على حسابك.')}<section class="panel"><div class="panel-body"><div class="table-scroll"><table class="data-table"><thead><tr><th>التاريخ</th><th>النوع</th><th>مدين</th><th>دائن</th><th>الرصيد</th><th>السبب</th></tr></thead><tbody>${rows.length?rows.map(i=>`<tr><td>${dateTime(i.created_at)}</td><td>${esc(agentTransactionTypeLabel(i.transaction_type))}</td><td>${money(i.debit_amount,i.currency_symbol)}</td><td>${money(i.credit_amount,i.currency_symbol)}</td><td>${money(i.balance_after,i.currency_symbol)}</td><td>${esc(i.reason||'—')}</td></tr>`).join(''):`<tr><td colspan="6">${empty('لا توجد عمليات دفع مسجلة.')}</td></tr>`}</tbody></table></div></div></section>`;
  }
  async function dashboardAgentProfile(host){
    const user=state.user||{};
    host.innerHTML=`${dashTitle('الملف الشخصي','بيانات حسابك المسجلة في المنصة.')}<section class="panel"><div class="panel-body"><form id="agent-profile-form" class="form-grid"><div class="field"><label>الاسم الكامل</label><input name="full_name" value="${esc(user.full_name||'')}" required minlength="3"></div><div class="field"><label>البريد الإلكتروني</label><input name="email" type="email" dir="ltr" value="${esc(user.email||'')}" required></div><div class="field"><label>رقم الهاتف</label><input name="phone" dir="ltr" value="${esc(user.phone||'')}" required minlength="5"></div><div class="field"><label>كلمة مرور جديدة <span class="muted">(اختياري)</span></label><input name="password" type="password" autocomplete="new-password" placeholder="اتركه فارغًا للإبقاء على الحالية"></div><div class="modal-actions wide"><button class="btn btn-primary" type="submit">حفظ التعديلات</button></div></form></div></section>`;
    $('#agent-profile-form',host)?.addEventListener('submit',async event=>{event.preventDefault();const form=event.currentTarget;const body=Object.fromEntries(new FormData(form));if(!body.password)delete body.password;const submit=form.querySelector('button[type="submit"]');if(submit){submit.disabled=true;submit.textContent='جارٍ الحفظ…';}try{const result=await api('auth/me',{method:'PUT',body:JSON.stringify(body)});if(result.user)state.user=result.user;showToast('تم تحديث بيانات الحساب.','success');dashboardAgentProfile(host);}catch(error){showToast(error.message,'error');if(submit){submit.disabled=false;submit.textContent='حفظ التعديلات';}}});
  }
  async function dashboardAgentSettings(host){
    let sessions=[];
    try{sessions=(await api('auth/me/sessions')).items||[];}catch{}
    const rows=sessions.map(item=>`<tr><td>${esc(item.browser||'—')}${item.operating_system?` · ${esc(item.operating_system)}`:''}</td><td dir="ltr">${esc(item.ip_address||'—')}</td><td>${esc(item.location_label||'—')}</td><td>${esc(dateTime(item.last_activity_at||item.created_at))}</td><td>${item.is_current?'الجلسة الحالية':'نشطة'}</td><td>${item.is_current?'—':`<button class="btn btn-outline btn-sm" type="button" data-session-revoke="${esc(item.id)}">إنهاء</button>`}</td></tr>`).join('');
    host.innerHTML=`${dashTitle('الإعدادات','الوضع الليلي/النهاري واللغة يُضبطان من الشريط العلوي، وأمان الجلسات من هنا.')}<section class="panel"><div class="panel-head"><div><h3>جلسات الحساب</h3><span class="muted">الأجهزة المتصلة بحسابك حاليًا.</span></div><button class="btn btn-outline btn-sm" type="button" data-session-revoke-others>إنهاء جلسات الأجهزة الأخرى</button></div><div class="panel-body"><div class="table-scroll"><table class="data-table"><thead><tr><th>المتصفح</th><th>IP</th><th>الموقع</th><th>آخر نشاط</th><th>الحالة</th><th>إجراء</th></tr></thead><tbody>${rows||`<tr><td colspan="6">${empty('لا توجد جلسات مسجلة.')}</td></tr>`}</tbody></table></div></div></section>`;
    $$('[data-session-revoke]',host).forEach(button=>button.addEventListener('click',async()=>{if(!(await confirmDialog('إنهاء هذه الجلسة؟','تأكيد إنهاء الجلسة')))return;try{await api(`auth/me/sessions/${button.dataset.sessionRevoke}/revoke`,{method:'POST',body:'{}'});showToast('تم إنهاء الجلسة.','success');dashboardAgentSettings(host);}catch(error){showToast(error.message,'error');}}));
    host.querySelector('[data-session-revoke-others]')?.addEventListener('click',async()=>{if(!(await confirmDialog('إنهاء جميع جلسات الأجهزة الأخرى؟','تأكيد')))return;try{await api('auth/me/sessions/revoke-others',{method:'POST',body:'{}'});showToast('تم إنهاء جلسات الأجهزة الأخرى.','success');dashboardAgentSettings(host);}catch(error){showToast(error.message,'error');}});
  }
  async function dashboardBookings(host){if(role==='admin'&&!state.settings){try{state.settings=(await api('site-settings')).settings;}catch{}}if(role==='agent'&&!state.cities.length){try{await preloadPublic();}catch{}}const {items}=await api(role==='agent'?'agent/bookings':'bookings');const ctx=role==='admin'?await operationContext():null;const canBook=Boolean(ctx && (ctx.isSuper || state.user.permissions.includes('create_booking')));const agentSearch=role==='agent'?agentTripSearchPanel():'';host.innerHTML=`${dashTitle(role==='agent'?'حجوزاتي':'إدارة الحجوزات','تظهر البيانات ضمن نطاق الصلاحيات فقط.',canBook ? '<button class="btn btn-primary" type="button" data-admin-booking>＋ حجز إداري</button>' : '')}${agentSearch}<section class="panel"><div class="panel-body">${bookingTable(items,role==='admin')}</div></section>`;bindBookingButtons(host); host.querySelector('[data-admin-booking]')?.addEventListener('click',()=>openAdminBookingForm(ctx,host)); if(role==='agent')bindAgentTripSearch(host);}
  let operationContextCache = null;
async function operationContext(force = false){
  if(force) operationContextCache = null;
  if(operationContextCache) return operationContextCache;
  operationContextCache = (async()=>{const {operations}=await api('admin/operations');const {catalog}=await api('admin/catalog');const isSuper=state.user.roles.includes('super_admin');const canManageFinance=isSuper||state.user.permissions.includes('manage_payments');return{operations,catalog,isSuper,canManageFinance};})().catch(error=>{operationContextCache=null;throw error;});
  return operationContextCache;
}
  function companyOptions(companies, selected=''){return `<option value="">اختر الشركة</option>${companies.map(item=>`<option value="${item.id}" ${String(item.id)===String(selected)?'selected':''}>${esc(item.trade_name)}</option>`).join('')}`;}
  function optionalCompanyField(ctx){return ctx.isSuper?`<div class="field"><label>الشركة</label><select name="company_id" required>${companyOptions(ctx.operations.companies)}</select></div>`:'';}
  function time12Field(prefix,label,value=''){const raw=String(value||'').slice(0,5);let [hour,minute]=(raw||'00:00').split(':').map(Number);const period=hour>=12?'pm':'am';hour=hour%12||12;const hours=Array.from({length:12},(_,i)=>i+1).map(h=>`<option value="${h}" ${h===hour?'selected':''}>${String(h).padStart(2,'0')}</option>`).join('');const minutes=Array.from({length:60},(_,i)=>`<option value="${String(i).padStart(2,'0')}" ${i===minute?'selected':''}>${String(i).padStart(2,'0')}</option>`).join('');return `<div class="field time12-field"><label>${label}</label><div class="time12-controls"><select name="${prefix}_hour" required aria-label="${label} — الساعة">${hours}</select><span>:</span><select name="${prefix}_minute" required aria-label="${label} — الدقائق">${minutes}</select><select name="${prefix}_period" required aria-label="${label} — الفترة"><option value="am" ${period==='am'?'selected':''}>ص / صباحًا</option><option value="pm" ${period==='pm'?'selected':''}>م / مساءً</option></select></div></div>`;}
  function timeField(name,label,value=''){return `<div class="field"><label for="${name}">${label}</label><input id="${name}" name="${name}" type="time" value="${esc(String(value||'').slice(0,5))}" required aria-label="${label}"><small>أدخل الوقت في حقل واحد.</small></div>`;}
  function time12To24(hour,minute,period){let h=Number(hour)||12;if(period==='am')h=h===12?0:h;else h=h===12?12:h+12;return `${String(h).padStart(2,'0')}:${String(Number(minute)||0).padStart(2,'0')}:00`;}
  function bindSubrouteTimeSuggestion(form){if(!form||form.dataset.timeSuggestionBound)return;form.dataset.timeSuggestionBound='1';const arrival=form.querySelector('[name="destination_arrival_time"]');const departure=form.querySelector('[name="origin_departure_time"]');if(!arrival||!departure)return;const suggest=()=>{if(form.dataset.departureManual==='1'||!arrival.value)return;const [hour,minute]=arrival.value.split(':').map(Number);if(!Number.isFinite(hour)||!Number.isFinite(minute))return;const date=new Date(2000,0,1,hour,minute+30);departure.value=`${String(date.getHours()).padStart(2,'0')}:${String(date.getMinutes()).padStart(2,'0')}`;};arrival.addEventListener('change',suggest);departure.addEventListener('change',()=>{form.dataset.departureManual='1';});if(!departure.value)suggest();}
  document.addEventListener('click',(event)=>{const trigger=event.target.closest?.('[data-open-create="subroute-page-create"]');if(trigger)requestAnimationFrame(()=>bindSubrouteTimeSuggestion($('#subroute-page-create',$('.modal-backdrop'))));});
  function buildSubrouteBody(form){const body=Object.fromEntries(new FormData(form));if(body.origin_departure_time&&body.destination_arrival_time&&body.origin_departure_time===body.destination_arrival_time)throw new Error('يجب أن يختلف وقت المغادرة عن وقت الحضور.');return body;}
  async function dashboardOperations(host){const {operations}=await operationContext();host.innerHTML=`${dashTitle('ملخص التشغيل','اختر قسمًا مستقلاً لإدارة المدن والشركات والمسارات والباصات والرحلات.')}${stats([{l:'المدن النشطة',v:operations.cities.filter(item=>Number(item.is_active)).length,i:'⌖',c:'#0ea5e9'},{l:'المسارات الرئيسية',v:operations.routes.length,i:'↔',c:'#10b981'},{l:'المسارات الفرعية',v:operations.subroutes.length,i:'⌘',c:'#8b5cf6'},{l:'الرحلات',v:operations.trips.length,i:'◷',c:'#f59e0b'}])}<div class="grid" style="grid-template-columns:repeat(auto-fit,minmax(220px,1fr));margin-top:18px">${[['cities','المدن','إضافة المدن وتفعيلها أو إيقافها','⌖'],['companies','الشركات','إضافة شركة وعرض بياناتها','◉'],['routes','المسارات الرئيسية','ربط عدة مسارات فرعية مرتبة','↔'],['route_stops','المسارات الفرعية','تحديد المدينة من وإلى والسعر والعملة','⌘'],['buses','الباصات','إضافة الباصات ومخطط المقاعد','🚌'],['trips','الرحلات','إنشاء الرحلات من مسار وباص','◷']].map(([id,title,text,icon])=>`<section class="panel"><div class="panel-body"><div class="template-activity-row"><span class="template-activity-dot">${icon}</span><div><b>${title}</b><small>${text}</small></div></div><button class="btn btn-primary" style="width:100%;margin-top:16px" data-dash="${id}">فتح القسم</button></div></section>`).join('')}</div>`;$$('[data-dash]',host).forEach(button=>button.addEventListener('click',()=>loadDashboardPage(button.dataset.dash)));}
  async function dashboardCountries(host){const ctx=await operationContext();if(!ctx.isSuper){host.innerHTML=`${dashTitle('الدول','إدارة الدول متاحة للمدير الرئيسي فقط.')}<section class="panel"><div class="panel-body">${empty('لا تملك صلاحية إدارة الدول.')}</div></section>`;return;}const rows=ctx.catalog.countries.map(item=>`<tr><td>${esc(item.code)}</td><td>${esc(item.name_ar)}</td><td>${esc(item.phone_code||'—')}</td><td>${Number(item.is_active)?'<span class="status active">نشطة</span>':'<span class="status inactive">غير نشطة</span>'}</td><td><button class="btn btn-outline btn-sm" data-country-status="${item.id}:${Number(item.is_active)?'inactive':'active'}">${Number(item.is_active)?'إيقاف':'تفعيل'}</button></td></tr>`).join('')||`<tr><td colspan="5">${empty('لا توجد دول بعد.')}</td></tr>`;host.innerHTML=`${dashTitle('الدول','أضف دولة جديدة وأدر ظهورها في نماذج العملاء والشركات والمسارات.')}<section class="panel"><div class="panel-head"><h3>إضافة دولة</h3></div><div class="panel-body"><form id="country-page-create" class="form-grid"><div class="field"><label>رمز الدولة</label><input name="code" maxlength="2" pattern="[A-Za-z]{2}" placeholder="YE" required></div><div class="field"><label>اسم الدولة</label><input name="name_ar" maxlength="120" placeholder="اليمن" required></div><div class="field"><label>رمز الهاتف</label><input name="phone_code" maxlength="10" inputmode="tel" placeholder="+967"></div><div class="field"><label>الحالة</label><select name="status"><option value="active">نشطة</option><option value="inactive">غير نشطة</option></select></div><div class="field wide"><button class="btn btn-primary" type="submit">حفظ الدولة</button></div></form></div></section><section class="panel" style="margin-top:18px"><div class="panel-head"><h3>الدول المسجلة (${ctx.catalog.countries.length})</h3></div><div class="panel-body"><div class="table-scroll"><table class="data-table"><thead><tr><th>الرمز</th><th>الدولة</th><th>رمز الهاتف</th><th>الحالة</th><th>الإجراء</th></tr></thead><tbody>${rows}</tbody></table></div></div></section>`;$('#country-page-create',host)?.addEventListener('submit',(event)=>createOperation(event,'admin/countries',host,dashboardCountries));$$('[data-country-status]',host).forEach(button=>button.addEventListener('click',async()=>{const [id,next]=button.dataset.countryStatus.split(':');try{await api(`admin/countries/${id}/status`,{method:'PUT',body:JSON.stringify({status:next})});showToast('تم تحديث حالة الدولة.','success');dashboardCountries(host);}catch(error){showToast(error.message,'error');}}));}
  const baseDashboardCountries=dashboardCountries;
  dashboardCountries=async function(host){
    operationContextCache=null;
    await baseDashboardCountries(host);
    const form=$('#country-page-create',host);
    if(form){
      const sourcePanel=form.closest('.panel');
      if(sourcePanel)separateCreateForm(host,{formId:'country-page-create',title:'إضافة دولة جديدة',buttonText:'إضافة دولة',bind:(modalForm)=>modalForm.addEventListener('submit',(event)=>createOperation(event,'admin/countries',host,dashboardCountries)),afterOpen:(modalForm)=>{modalForm.querySelector('input[name="code"]')?.focus();}});
    }
    const ctx=await operationContext();
    const cityCounts=new Map();
    (ctx.catalog.cities||[]).forEach(city=>cityCounts.set(Number(city.country_id),(cityCounts.get(Number(city.country_id))||0)+1));
    const countryTable=host.querySelector('.data-table');
    const countryRows=[...(countryTable?.querySelectorAll('tbody tr')||[])];
    ctx.catalog.countries.forEach((country,index)=>{
      const row=countryRows[index];
      if(!row||row.cells.length<5)return;
      const nameCell=row.cells[1];
      const count=document.createElement('small');
      count.className='country-city-count';
      count.textContent=(cityCounts.get(Number(country.id))||0)+' مدينة';
      nameCell.append(' ',count);
    });
    const titleArea=host.querySelector('.dash-title');
    const search=document.createElement('input');
    search.className='country-search';
    search.type='search';
    search.placeholder='بحث عن دولة…';
    search.setAttribute('aria-label','بحث عن دولة');
    titleArea?.append(search);
    search.addEventListener('input',()=>{
      const query=search.value.trim().toLocaleLowerCase('ar');
      countryRows.forEach(row=>{row.hidden=Boolean(query&&!row.textContent.toLocaleLowerCase('ar').includes(query));});
    });
    const buttons=$$('[data-country-status]',host);
    ctx.catalog.countries.forEach((item,index)=>{
      const statusButton=buttons[index];
      if(!statusButton||statusButton.parentElement.querySelector('[data-country-edit]'))return;
      statusButton.insertAdjacentHTML('beforebegin',`<button class="btn btn-outline btn-sm country-edit-button" data-country-edit="${item.id}" title="تعديل بيانات الدولة">تعديل</button>`);
    });
    $$('[data-country-edit]',host).forEach((button)=>button.addEventListener('click',()=>{
      const item=ctx.catalog.countries.find(country=>Number(country.id)===Number(button.dataset.countryEdit));
      if(!item)return;
      const backdrop=modal(`<section class="country-edit-dialog"><header><div><h3>تعديل بيانات الدولة</h3><p class="muted">حدّث الاسم أو رمز الدولة أو رمز الهاتف ثم احفظ التعديل.</p></div><span class="country-edit-badge">${esc(item.code)}</span></header><form id="country-edit-form" class="form-grid"><div class="field"><label>رمز الدولة</label><input name="code" maxlength="2" pattern="[A-Za-z]{2}" value="${esc(item.code)}" required></div><div class="field"><label>اسم الدولة</label><input name="name_ar" maxlength="120" value="${esc(item.name_ar)}" required></div><div class="field"><label>رمز الهاتف</label><input name="phone_code" maxlength="10" inputmode="tel" value="${esc(item.phone_code||'')}" placeholder="+967"></div><div class="modal-actions wide"><button class="btn btn-primary" type="submit">حفظ التعديل</button><button class="btn btn-outline" type="button" data-country-edit-close>إلغاء</button></div></form></section>`,'country-edit-dialog');
       $('#country-edit-form',backdrop)?.addEventListener('submit',async(event)=>{event.preventDefault();const submit=event.currentTarget.querySelector('button[type="submit"]');if(submit)submit.disabled=true;try{const body=Object.fromEntries(new FormData(event.currentTarget));await api(`admin/countries/${item.id}`,{method:'PUT',body:JSON.stringify(body)});operationContextCache=null;closeModal();showToast('تم تعديل بيانات الدولة بنجاح.','success');await dashboardCountries(host);}catch(error){showToast(error.message||'تعذر تعديل بيانات الدولة.','error');}finally{if(submit)submit.disabled=false;}});
      $('[data-country-edit-close]',backdrop)?.addEventListener('click',closeModal);
    }));
  };
  async function dashboardCities(host){const ctx=await operationContext();const canManageCities=Boolean(ctx.isSuper||state.user?.permissions?.includes('manage_countries'));if(!canManageCities){host.innerHTML=`${dashTitle('المدن','إدارة المدن متاحة لمن يملك صلاحية إدارة الدول والمدن.')}<section class="panel"><div class="panel-body">${empty('لا تملك صلاحية إضافة المدن أو تغيير حالتها.')}</div></section>`;return;}const cityRows=ctx.operations.cities.map(item=>`<tr><td>${esc(item.name_ar)}</td><td>${esc(item.country_name)}</td><td>${Number(item.is_active)?status('active'):'<span class="status inactive">غير نشطة</span>'}</td></tr>`).join('')||`<tr><td colspan="3">${empty('لا توجد مدن بعد.')}</td></tr>`;host.innerHTML=`${dashTitle('المدن','أضف مدينة للدولة المناسبة، ثم فعّلها أو أوقفها. المدن غير النشطة لا تظهر في اختيار المسارات.')}<section class="panel"><div class="panel-head"><h3>إضافة مدينة</h3></div><div class="panel-body"><form id="city-page-create" class="form-grid"><div class="field"><label>الدولة</label><select name="country_id" required><option value="">اختر الدولة</option>${ctx.catalog.countries.map(item=>`<option value="${item.id}">${esc(item.name_ar)}</option>`).join('')}</select></div><div class="field"><label>اسم المدينة</label><input name="name_ar" placeholder="مثال: ذمار" required></div><div class="field"><label>الحالة</label><select name="status"><option value="active">نشطة</option><option value="inactive">غير نشطة</option></select></div><div class="field"><label>&nbsp;</label><button class="btn btn-primary" type="submit">حفظ المدينة</button></div></form></div></section><section class="panel" style="margin-top:18px"><div class="panel-head"><h3>المدن المسجلة</h3><span class="status active">${ctx.operations.cities.length} مدينة</span></div><div class="panel-body"><div class="table-scroll"><table class="data-table"><thead><tr><th>المدينة</th><th>الدولة</th><th>الحالة</th></tr></thead><tbody>${cityRows}</tbody></table></div></div></section>`;$('#city-page-create',host)?.addEventListener('submit',(event)=>createOperation(event,'admin/cities',host,dashboardCities));}
  async function showCompanyReviews(companyId = null) {
    try {
      const query = companyId ? `?company_id=${encodeURIComponent(companyId)}` : '';
      const { items } = await api(`admin/company-reviews${query}`);
      const rows = (items || []).map((item) => `<article class="company-review-row"><div class="company-review-head"><div><strong>${esc(item.customer_name || 'عميل')}</strong><small>${esc(item.customer_phone || item.customer_email || '')}</small></div><span class="status active">${esc(item.booking_number || '—')}</span></div><div class="company-review-ratings"><span>الرحلة: <b>${'★'.repeat(Number(item.rating || 0))}${'☆'.repeat(Math.max(0, 5 - Number(item.rating || 0)))}</b></span><span>الشركة: <b>${Number(item.company_rating || 0) || '—'} / 5</b></span>${item.agent_rating ? `<span>الوكيل: <b>${Number(item.agent_rating)} / 5</b></span>` : ''}</div>${item.comment ? `<p>${esc(item.comment)}</p>` : '<p class="muted">لم يضف العميل تعليقًا.</p>'}<small class="muted">${esc(item.trip_number || '—')} · ${esc(dateTime(item.created_at))}</small></article>`).join('') || empty('لا توجد تقييمات منشورة حتى الآن.');
      modal(`<section class="company-reviews-dialog"><div class="dialog-heading"><div><span class="eyebrow">آراء العملاء</span><h2>العملاء والتقييمات</h2><p class="muted">تظهر هنا التقييمات والتعليقات المنشورة للشركة المحددة.</p></div><span class="status active">${Number(items?.length || 0)} تقييم</span></div><div class="company-review-list">${rows}</div></section>`, 'company-reviews-modal');
    } catch (error) { showToast(error.message, 'error'); }
  }
  async function dashboardCompanies(host){const ctx=await operationContext();const catalog=ctx.catalog;const reviewAction=ctx.isSuper?`<select id="company-reviews-company" aria-label="شركة التقييمات">${ctx.operations.companies.map((item)=>`<option value="${item.id}">${esc(item.trade_name)}</option>`).join('')}</select><button class="btn btn-outline" type="button" data-show-company-reviews>أرى العملاء</button>`:`<button class="btn btn-outline" type="button" data-show-company-reviews data-company-id="${esc(state.user.company_id || '')}">أرى العملاء</button>`;const companyForm=ctx.isSuper?`<section class="panel"><div class="panel-head"><h3>إضافة شركة نقل</h3></div><div class="panel-body"><form id="company-page-create" class="form-grid"><div class="field"><label>الاسم القانوني</label><input name="legal_name" placeholder="مثال: شركة النور للنقل" required></div><div class="field"><label>الاسم التجاري</label><input name="trade_name" placeholder="مثال: النور للنقل" required></div><div class="field"><label>الدولة</label><select name="country_id" id="company-country" required><option value="">اختر الدولة</option>${catalog.countries.map(item=>`<option value="${item.id}">${esc(item.name_ar)}</option>`).join('')}</select></div><div class="field"><label>المدينة</label><select name="city_id" id="company-city" required><option value="">اختر الدولة أولًا</option>${catalog.cities.filter(item=>Number(item.is_active)).map(item=>`<option value="${item.id}" data-country="${item.country_id}" hidden>${esc(item.name_ar)}</option>`).join('')}</select></div><div class="field"><label>العملة الأساسية</label><select name="base_currency_id" required><option value="">اختر العملة</option>${catalog.currencies.map(item=>`<option value="${item.id}">${esc(item.code)} — ${esc(item.name_ar)}</option>`).join('')}</select></div><div class="field"><label>الهاتف (اختياري)</label><input name="phone" inputmode="tel" placeholder="+967 7…"></div><div class="field"><label>البريد الإلكتروني (اختياري)</label><input name="email" type="email" placeholder="company@example.com"></div><div class="field wide"><label>العنوان (اختياري)</label><textarea name="address" rows="2" placeholder="عنوان الشركة"></textarea></div><div class="field"><label>خط العرض (اختياري)</label><input name="latitude" type="number" min="-90" max="90" step="0.0000001" inputmode="decimal" placeholder="15.3694"></div><div class="field"><label>خط الطول (اختياري)</label><input name="longitude" type="number" min="-180" max="180" step="0.0000001" inputmode="decimal" placeholder="44.1910"></div><div class="field wide"><small class="muted">تظهر إحداثيات شركة النقل في التذكرة كرابط موقع على الخريطة عند إدخالها.</small></div><div class="field"><label>&nbsp;</label><button class="btn btn-primary" type="submit">إضافة الشركة</button></div></form></div></section>`:`<section class="panel"><div class="panel-body"><p class="muted">تتطلب إضافة شركة جديدة صلاحية المدير الرئيسي. يمكنك من هنا مراجعة الشركات المتاحة ضمن نطاقك.</p></div></section>`;host.innerHTML=`${dashTitle('الشركات','أضف شركات النقل أو راجع الشركات العاملة وبيانات عملتها.',reviewAction)}${companyForm}<section class="panel" style="margin-top:18px"><div class="panel-head"><h3>الشركات المسجلة</h3><span class="status active">${ctx.operations.companies.length} شركة</span></div><div class="panel-body">${operationsTable(ctx.operations.companies,['trade_name','legal_name','city_name','currency_code','status'])}</div></section>`;$('#company-page-create',host)?.addEventListener('submit',(event)=>createOperation(event,'admin/companies',host,dashboardCompanies)); $('[data-show-company-reviews]',host)?.addEventListener('click',()=>showCompanyReviews(Number(host.querySelector('#company-reviews-company')?.value || host.querySelector('[data-show-company-reviews]')?.dataset.companyId || 0) || null));$('#company-country',host)?.addEventListener('change',(event)=>{const city=$('#company-city',host);city.value='';$$('option[data-country]',city).forEach(option=>{option.hidden=option.dataset.country!==event.currentTarget.value;});});}
  async function dashboardRoutes(host){const ctx=await operationContext();const subroutes=ctx.operations.subroutes.filter(item=>item.status==='active');host.innerHTML=`${dashTitle('المسارات الرئيسية','اختر شركة ثم عدة مسارات فرعية متصلة. ترتبط المقاطع المشتركة بالشركة هنا، ثم ينشئ النظام المحطات والمقاطع وأسعارها تلقائيًا.')}<section class="panel"><div class="panel-head"><h3>إضافة مسار رئيسي من مقاطع فرعية</h3></div><div class="panel-body"><form id="main-route-create" class="form-grid">${optionalCompanyField(ctx)}<div class="field"><label>رمز المسار</label><input name="code" placeholder="SAA-IBB-TAZ" required></div><div class="field"><label>اسم المسار (اختياري)</label><input name="name_ar" placeholder="يُنشأ تلقائيًا من المدن المختارة"></div><div class="field wide"><label>المسارات الفرعية المختارة</label><select name="subroute_ids" multiple required size="6" style="min-height:142px"><option value="" disabled>اختر مقطعًا أو أكثر بالضغط مع Ctrl أو ⌘</option>${subroutes.map(item=>`<option value="${item.id}" data-company="${item.company_id||''}">${item.company_id?esc(item.company_name):'مقطع مشترك'} — ${esc(item.origin_city_name)} ← ${esc(item.destination_city_name)} · ${money(item.amount,item.currency_symbol||'')}</option>`).join('')}</select><small class="muted">تظهر المقاطع المشتركة مع الشركة المختارة. يجب أن تكون المقاطع متصلة: صنعاء ← إب، ثم إب ← تعز.</small></div><div class="field"><label>&nbsp;</label><button class="btn btn-primary" type="submit">إنشاء المسار الرئيسي</button></div></form></div></section><section class="panel" style="margin-top:18px"><div class="panel-head"><h3>المسارات الرئيسية الحالية</h3></div><div class="panel-body">${operationsTable(ctx.operations.routes,['code','name_ar','company_name','status'])}</div></section><section class="panel" style="margin-top:18px"><div class="panel-head"><h3>ربط المسارات الفرعية</h3></div><div class="panel-body">${operationsTable(ctx.operations.route_subroute_links,['route_name','stop_order','origin_city_name','origin_departure_time','destination_city_name','destination_arrival_time','amount','currency_code'])}</div></section>`;$('#main-route-create',host)?.addEventListener('submit',async(event)=>{event.preventDefault();const form=event.currentTarget;const body=Object.fromEntries(new FormData(form));body.subroute_ids=[...form.querySelector('[name="subroute_ids"]').selectedOptions].map(option=>option.value);try{await api('admin/routes',{method:'POST',body:JSON.stringify(body)});showToast('تم إنشاء المسار الرئيسي وربط مقاطعه.','success');dashboardRoutes(host);}catch(error){showToast(error.message,'error');}});$('#main-route-create [name="company_id"]',host)?.addEventListener('change',(event)=>{const selected=event.currentTarget.value;$$('#main-route-create option[data-company]',host).forEach(option=>{option.hidden=!!selected&&!!option.dataset.company&&option.dataset.company!==selected;option.selected=false;});});}
  async function dashboardRouteStops(host){const ctx=await operationContext();const cityOptions=`<option value="">اختر المدينة</option>${ctx.catalog.cities.filter(item=>Number(item.is_active)).map(item=>`<option value="${item.id}">${esc(item.name_ar)}</option>`).join('')}`;const currencyOptions=`<option value="">اختر العملة</option>${ctx.catalog.currencies.map(item=>`<option value="${item.id}">${esc(item.code)} — ${esc(item.name_ar)}</option>`).join('')}`;host.innerHTML=`${dashTitle('المسارات الفرعية','أنشئ مقطعًا مشتركًا من مدينة إلى مدينة بسعره وعملته وأوقات كل مدينة. تُحدَّد الشركة لاحقًا عند إنشاء المسار الرئيسي.')}<section class="panel"><div class="panel-head"><h3>إضافة مسار فرعي</h3><span class="status active">مقطع مشترك</span></div><div class="panel-body"><form id="subroute-page-create" class="form-grid"><div class="field"><label>مدينة الانطلاق</label><select name="origin_city_id" required>${cityOptions}</select></div><div class="field"><label>مدينة الوصول</label><select name="destination_city_id" required>${cityOptions}</select></div><div class="field"><label>العملة</label><select name="currency_id" required>${currencyOptions}</select></div><div class="field"><label>السعر للمسافر</label><input name="amount" type="number" min="0.01" step="0.01" required></div><div class="field"><label>السعر علينا (تكلفة الشركة)</label><input name="company_amount" type="number" min="0" step="0.01" placeholder="اختياري"><small class="muted">يظهر للمخولين ماليًا فقط.</small></div><div class="field"><label>الحالة</label><select name="status"><option value="active">نشط</option><option value="inactive">غير نشط</option></select></div><div class="field wide schedule-note"><b>أوقات الرحلة</b><small>أدخل وقت المغادرة ووقت الحضور في حقل مستقل لكل وقت.</small></div>${timeField('origin_departure_time','وقت المغادرة')} ${timeField('destination_arrival_time','وقت الحضور')}<div class="field"><label>&nbsp;</label><button class="btn btn-primary" type="submit">حفظ المسار الفرعي</button></div></form></div></section><section class="panel" style="margin-top:18px"><div class="panel-head"><h3>المسارات الفرعية الحالية</h3></div><div class="panel-body">${operationsTable(ctx.operations.subroutes,['company_name','origin_city_name','origin_departure_time','destination_city_name','destination_arrival_time','amount','company_amount','currency_code','status'])}</div></section><section class="panel" style="margin-top:18px"><div class="panel-head"><h3>محطات التشغيل المُنشأة تلقائيًا</h3></div><div class="panel-body">${operationsTable(ctx.operations.route_stops,['route_name','station_name','city_name','stop_order'])}</div></section>`;$('#subroute-page-create',host)?.addEventListener('submit',(event)=>{event.preventDefault();try{const body=buildSubrouteBody(event.currentTarget);api('admin/subroutes',{method:'POST',body:JSON.stringify(body)}).then(()=>{showToast('تم حفظ المسار الفرعي.','success');dashboardRouteStops(host);}).catch(error=>showToast(error.message,'error'));}catch(error){showToast(error.message,'error');}});}
  async function dashboardBuses(host){const ctx=await operationContext();host.innerHTML=`${dashTitle('الباصات','أضف باصًا جديدًا مع رقم اللوحة وعدد المقاعد؛ ينشئ النظام مخطط المقاعد تلقائيًا.')}<section class="panel"><div class="panel-head"><h3>إضافة باص</h3></div><div class="panel-body"><form id="bus-page-create" class="form-grid">${optionalCompanyField(ctx)}<div class="field"><label>اسم الباص</label><input name="name_ar" placeholder="النور VIP 01" required></div><div class="field"><label>رقم الباص</label><input name="bus_number" placeholder="NOOR-01" required></div><div class="field"><label>رقم اللوحة</label><input name="plate_number" placeholder="نقل-12345" required></div><div class="field"><label>عدد المقاعد</label><input name="seat_count" type="number" min="1" max="100" required></div><div class="field"><label>الفئة</label><input name="bus_type" value="standard"></div><div class="field"><label>&nbsp;</label><button class="btn btn-primary" type="submit">إنشاء الباص والمقاعد</button></div></form></div></section><section class="panel" style="margin-top:18px"><div class="panel-head"><h3>الباصات الحالية</h3></div><div class="panel-body">${operationsTable(ctx.operations.buses,['bus_number','name_ar','company_name','plate_number','seat_count','bus_type','status'])}</div></section>`;$('#bus-page-create',host).addEventListener('submit',(event)=>createOperation(event,'admin/buses',host,dashboardBuses));}
  // إدارة السائقين: مرتبطة بالشركات، وتظهر للشركة سائقوها فقط. النموذج يعرض حقل الشركة للمدير الرئيسي فقط.
  async function dashboardDrivers(host){
    const ctx=await operationContext();
    const drivers=ctx.operations.drivers||[];
    const companyField=ctx.isSuper?`<div class="field"><label>الشركة</label><select name="company_id" required>${companyOptions(ctx.operations.companies)}</select></div>`:'';
    host.innerHTML=`${dashTitle('السائقون','أضف سائقي شركتك وأدر حالاتهم. يظهر كل سائق ضمن شركته فقط، ويُمنع استخدام السائق المعطل في الرحلات الجديدة.')}
      <section class="panel"><div class="panel-head"><h3>إضافة سائق</h3></div><div class="panel-body"><form id="driver-page-create" class="form-grid">${companyField}<div class="field"><label>اسم السائق</label><input name="full_name" minlength="2" required></div><div class="field"><label>رقم الهاتف</label><input name="phone" inputmode="tel" placeholder="+967 7…"></div><div class="field"><label>رقم الهوية / الترخيص</label><input name="license_number" placeholder="اختياري"></div><div class="field"><label>الحالة</label><select name="status"><option value="active">نشط</option><option value="inactive">معطل</option></select></div><div class="field wide"><label>ملاحظات (اختياري)</label><textarea name="notes" rows="2" placeholder="أي ملاحظات تشغيلية عن السائق"></textarea></div><div class="field"><label>&nbsp;</label><button class="btn btn-primary" type="submit">إضافة السائق</button></div></form></div></section>
      <section class="panel" style="margin-top:18px"><div class="panel-head"><h3>السائقون الحاليون</h3><input id="driver-search" type="search" placeholder="ابحث بالاسم أو الهاتف…" aria-label="البحث عن سائق" style="max-width:260px"></div><div class="panel-body" id="driver-list"></div></section>`;
    const render=(list)=>{$('#driver-list',host).innerHTML=list.length?`<div class="table-scroll"><table class="data-table"><thead><tr><th>الاسم</th><th>الهاتف</th><th>الهوية / الترخيص</th>${ctx.isSuper?'<th>الشركة</th>':''}<th>الرحلات</th><th>الحالة</th><th>الإجراءات</th></tr></thead><tbody>${list.map(item=>`<tr data-driver-row="${esc(item.id)}"><td><strong>${esc(item.full_name)}</strong>${item.notes?`<small class="muted">${esc(item.notes)}</small>`:''}</td><td dir="ltr">${esc(item.phone||'—')}</td><td>${esc(item.license_number||'—')}</td>${ctx.isSuper?`<td>${esc(item.company_name||'—')}</td>`:''}<td>${Number(item.trips_count||0)}</td><td>${status(item.status)}</td><td><div class="table-actions"><button class="btn btn-outline btn-sm" data-driver-edit="${esc(item.id)}">تعديل</button><button class="btn btn-outline btn-sm" data-driver-status="${esc(item.id)}">${String(item.status)==='active'?'تعطيل':'تفعيل'}</button><button class="btn btn-danger-outline btn-sm" data-driver-delete="${esc(item.id)}" ${Number(item.trips_count||0)>0?'disabled title="مرتبط برحلات — عطّله بدل الحذف"':''}>حذف</button></div></td></tr>`).join('')}</tbody></table></div>`:empty('لا يوجد سائقون بعد. أضف أول سائق من النموذج أعلاه.');};
    render(drivers);
    const find=(id)=>drivers.find(item=>Number(item.id)===Number(id));
    $('#driver-search',host)?.addEventListener('input',(event)=>{const q=String(event.currentTarget.value||'').trim().toLowerCase();render(q?drivers.filter(item=>[item.full_name,item.phone,item.license_number,item.company_name].some(value=>String(value||'').toLowerCase().includes(q))):drivers);});
    $('#driver-page-create',host)?.addEventListener('submit',async(event)=>{event.preventDefault();const body=Object.fromEntries(new FormData(event.currentTarget));if(!body.company_id)delete body.company_id;try{await api('admin/drivers',{method:'POST',body:JSON.stringify(body)});operationContextCache=null;showToast('تم إضافة السائق.','success');dashboardDrivers(host);}catch(error){showToast(error.message,'error');}});
    $$('[data-driver-edit]',host).forEach(button=>button.addEventListener('click',()=>{const item=find(button.dataset.driverEdit);if(item)openDriverEditor(ctx,host,item);}));
    $$('[data-driver-status]',host).forEach(button=>button.addEventListener('click',async()=>{const item=find(button.dataset.driverStatus);if(!item)return;const next=String(item.status)==='active'?'inactive':'active';try{await api(`admin/drivers/${item.id}/status`,{method:'PUT',body:JSON.stringify({status:next})});operationContextCache=null;showToast(next==='active'?'تم تفعيل السائق.':'تم تعطيل السائق.','success');dashboardDrivers(host);}catch(error){showToast(error.message,'error');}}));
    $$('[data-driver-delete]',host).forEach(button=>button.addEventListener('click',()=>{if(button.disabled)return;const item=find(button.dataset.driverDelete);if(!item)return;const layer=modal(`<h3>تأكيد حذف السائق</h3><p>سيُحذف السائق <strong>${esc(item.full_name)}</strong> نهائيًا. لا يمكن حذف سائق مرتبط برحلات؛ استخدم التعطيل بدلًا من الحذف.</p><div style="display:flex;gap:10px"><button class="btn btn-danger" data-confirm-driver-delete>حذف نهائي</button><button class="btn btn-outline" data-close-driver-delete>إلغاء</button></div>`,'entity-delete-dialog');$('[data-close-driver-delete]',layer)?.addEventListener('click',closeModal);$('[data-confirm-driver-delete]',layer)?.addEventListener('click',async()=>{try{await api(`admin/drivers/${item.id}`,{method:'DELETE'});closeModal();operationContextCache=null;showToast('تم حذف السائق.','success');dashboardDrivers(host);}catch(error){showToast(error.message,'error');}});}));
  }
  function openDriverEditor(ctx,host,item){
    const companyField=ctx.isSuper?`<div class="field"><label>الشركة</label><select name="company_id" required>${companyOptions(ctx.operations.companies,item.company_id)}</select></div>`:'';
    const layer=modal(`<h3>تعديل بيانات السائق</h3><p class="muted">حدّث بيانات السائق وحالته. لا يمكن نقل السائق بين الشركات من هنا.</p><form id="driver-editor-form" class="form-grid">${companyField}<div class="field"><label>اسم السائق</label><input name="full_name" value="${esc(item.full_name)}" minlength="2" required></div><div class="field"><label>رقم الهاتف</label><input name="phone" value="${esc(item.phone||'')}" inputmode="tel"></div><div class="field"><label>رقم الهوية / الترخيص</label><input name="license_number" value="${esc(item.license_number||'')}"></div><div class="field"><label>الحالة</label><select name="status"><option value="active" ${String(item.status)==='active'?'selected':''}>نشط</option><option value="inactive" ${String(item.status)==='inactive'?'selected':''}>معطل</option></select></div><div class="field wide"><label>ملاحظات (اختياري)</label><textarea name="notes" rows="2">${esc(item.notes||'')}</textarea></div><div class="modal-actions"><button class="btn btn-primary" type="submit">حفظ التعديل</button></div></form>`,'driver-editor-dialog');
    $('#driver-editor-form',layer)?.addEventListener('submit',async(event)=>{event.preventDefault();const body=Object.fromEntries(new FormData(event.currentTarget));if(!ctx.isSuper)delete body.company_id;try{await api(`admin/drivers/${item.id}`,{method:'PUT',body:JSON.stringify(body)});closeModal();operationContextCache=null;showToast('تم تعديل بيانات السائق.','success');dashboardDrivers(host);}catch(error){showToast(error.message,'error');}});
  }
  async function dashboardTrips(host){const ctx=await operationContext();host.innerHTML=`${dashTitle('الرحلات','أنشئ رحلة من مسار رئيسي وباص تابعين للشركة نفسها. تنسخ المقاعد وأسعار المقاطع تلقائيًا.')}<section class="panel"><div class="panel-head"><h3>إضافة رحلة</h3></div><div class="panel-body"><form id="trip-page-create" class="form-grid"><div class="field"><label>المسار الرئيسي</label><select name="route_id" required><option value="">اختر المسار</option>${ctx.operations.routes.map(item=>`<option value="${item.id}">${esc(item.company_name)} — ${esc(item.name_ar)}</option>`).join('')}</select></div><div class="field"><label>الباص</label><select name="bus_id" required><option value="">اختر الباص</option>${ctx.operations.buses.map(item=>`<option value="${item.id}">${esc(item.company_name)} — ${esc(item.bus_number)} (${esc(item.name_ar)})</option>`).join('')}</select></div><div class="field"><label>رقم الرحلة</label><input name="trip_number" placeholder="NO-1002" required></div><div class="field"><label>المغادرة</label><input name="departure_at" type="datetime-local" required></div><div class="field"><label>الوصول</label><input name="arrival_at" type="datetime-local" required></div><div class="field"><label>&nbsp;</label><button class="btn btn-primary" type="submit">إنشاء الرحلة</button></div></form></div></section><section class="panel" style="margin-top:18px"><div class="panel-head"><h3>الرحلات الحالية</h3></div><div class="panel-body">${operationsTable(ctx.operations.trips,['trip_number','company_name','route_name','bus_name','departure_at','arrival_at','status'])}</div></section>`;$('#trip-page-create',host).addEventListener('submit',event=>createTripFromForm(event,host));}
  async function createTripFromForm(event,host){event.preventDefault();try{const body=Object.fromEntries(new FormData(event.currentTarget));['departure_at','arrival_at'].forEach((field)=>{if(String(body[field]||'').includes('T'))body[field]=`${String(body[field]).replace('T',' ')}:00`;});await api('admin/trips',{method:'POST',body:JSON.stringify(body)});showToast('تم إنشاء الرحلة ونسخ المقاعد والأسعار.','success');dashboardTrips(host);}catch(error){showToast(error.message,'error');}}
  function operationsTable(items,fields){const labels={code:'الرمز',name_ar:'الاسم',legal_name:'الاسم القانوني',trade_name:'الاسم التجاري',company_name:'نوع المقطع / الشركة',city_name:'المدينة',origin_city_name:'مدينة الانطلاق',destination_city_name:'مدينة الوصول',origin_arrival_time:'وقت الوصول',origin_departure_time:'وقت المغادرة',destination_arrival_time:'وقت الحضور',destination_departure_time:'وقت المغادرة',currency_code:'العملة',amount:'السعر',status:'الحالة',bus_number:'رقم الباص',plate_number:'اللوحة',seat_count:'المقاعد',bus_type:'الفئة',trip_number:'رقم الرحلة',route_name:'المسار',bus_name:'الباص',departure_at:'المغادرة',arrival_at:'الوصول',station_name:'المحطة',stop_order:'ترتيب المقطع',departure_offset_minutes:'دقائق المغادرة',origin_station:'محطة الانطلاق',destination_station:'محطة الوصول',origin_order:'ترتيب الانطلاق',destination_order:'ترتيب الوصول'};return `<div class="table-scroll"><table class="data-table"><thead><tr>${fields.map(field=>`<th>${esc(labels[field]||field)}</th>`).join('')}</tr></thead><tbody>${items.length?items.map(item=>`<tr>${fields.map(field=>`<td>${field==='status'?status(item[field]):['departure_at','arrival_at'].includes(field)?dateTime(item[field]):field.endsWith('_time')?(item[field]?esc(String(item[field]).slice(0,5)):'—'):field==='amount'?money(item[field],item.currency_symbol||''):esc(item[field]??'—')}</td>`).join('')}</tr>`).join(''):`<tr><td colspan="${fields.length}">${empty('لا توجد بيانات بعد.')}</td></tr>`}</tbody></table></div>`;}
  const personLabels={agent:'الوكيل',customer:'العميل'};
  function personTable(type,items,host){const isAgent=type==='agent';const fields=isAgent?['full_name','username','agent_code','agent_account_number','email','phone','company_name','wallet_balance','used_debt','booking_available','agent_status']:['full_name','email','phone','country_name','city_name','user_status'];const labels={full_name:'الاسم',username:'اسم المستخدم',agent_code:'رمز الوكيل',agent_account_number:'رقم الحساب',email:'البريد',phone:'الهاتف',company_name:'الشركة',country_name:'الدولة',city_name:'المدينة',wallet_balance:'الرصيد',used_debt:'الدين',booking_available:'المتاح للحجز',agent_status:'الحالة',user_status:'الحالة'};return `<div class="table-scroll"><table class="data-table"><thead><tr>${fields.map(f=>`<th>${labels[f]}</th>`).join('')}<th>الإجراءات</th></tr></thead><tbody>${items.length?items.map(item=>`<tr>${fields.map(f=>`<td>${f==='agent_status'||f==='user_status'?status(item[f]):esc(item[f]??'—')}</td>`).join('')}<td><div class="table-actions"><button class="btn btn-outline btn-sm" data-person-edit="${type}:${item.id}">تعديل</button>${isAgent?`<a class="btn btn-outline btn-sm" href="agent-finance.php?agent_id=${item.id}">المالية</a><a class="btn btn-outline btn-sm" href="agent-credit.php?agent_id=${item.id}">شحن</a><a class="btn btn-outline btn-sm" href="agent-transactions.php?agent_id=${item.id}">الكشف</a>`:''}${!isAgent&&item.user_status==='pending'?`<button class="btn btn-primary btn-sm" data-person-confirm="${type}:${item.id}">تأكيد الحساب</button>`:`<button class="btn btn-outline btn-sm" data-person-status="${type}:${item.id}">الحالة</button>`}<button class="btn btn-danger-outline btn-sm" data-person-delete="${type}:${item.id}">حذف</button></div></td></tr>`).join(''):`<tr><td colspan="${fields.length+1}">${empty(`لا توجد سجلات ${personLabels[type]} حاليًا.`)}</td></tr>`}</tbody></table></div>`;}
  function personForm(type,catalog,item=null){const isAgent=type==='agent';const pol=((catalog.password_policy||[])[0])||{code:'medium',min_length:10,description:'10 أحرف على الأقل مع حروف وأرقام.'};const polCode=String(pol.code||'medium');const polMinAttr=(polCode==='numeric'||polCode==='optional')?'':`minlength="${Math.max(8,Number(pol.min_length)||10)}"`;const polHint=esc(pol.description||passwordPolicyHint(polCode,Number(pol.min_length)||0));const countries=catalog.countries||[];const cities=catalog.cities||[];const companies=catalog.companies||[];const currencies=catalog.currencies||[];return `<form class="person-form form-grid" data-person-form="${type}" data-person-id="${item?.id||''}"><div class="field"><label>الاسم الكامل</label><input name="full_name" value="${esc(item?.full_name||'')}" required minlength="3"></div>${isAgent?`<div class="field"><label>اسم المستخدم</label><input name="username" value="${esc(item?.username||'')}" required minlength="3" autocomplete="username"><small class="muted">يُستخدم لتسجيل دخول الوكيل.</small></div><div class="field"><label>رمز الوكيل <span class="muted">(اختياري)</span></label><input name="agent_code" value="${esc(item?.agent_code||'')}" inputmode="numeric" pattern="[0-9]{10}" maxlength="10" placeholder="10 أرقام فقط"><small class="muted">إذا لم تضف رمزًا، يسجل الوكيل الدخول باسم المستخدم.</small></div>`:''}<div class="field"><label>البريد الإلكتروني</label><input name="email" type="email" value="${esc(item?.email||'')}" required></div><div class="field"><label>الهاتف</label><input name="phone" value="${esc(item?.phone||'')}" required></div>${item?`<div class="field"><label>كلمة مرور جديدة <span class="muted">(اختيارية)</span></label><input name="password" type="password" ${polMinAttr} autocomplete="new-password"><small class="muted">اتركها فارغة للإبقاء على كلمة المرور الحالية.</small></div>`:`<div class="field"><label>كلمة المرور</label><input name="password" type="password" ${polMinAttr} autocomplete="new-password" required><small class="muted">${polHint}</small></div><div class="field"><label>تأكيد كلمة المرور</label><input name="password_confirmation" type="password" ${polMinAttr} autocomplete="new-password" required></div>`}${isAgent&&!item?`<div class="field wide"><div class="form-note"><i class="bi bi-building"></i> سيرتبط الوكيل تلقائيًا بالشركة التابعة لحسابك الإداري.</div></div>`:''}${!item?`<div class="field"><label>الدولة</label><select name="country_id" data-person-country required>${countries.map(c=>`<option value="${c.id}">${esc(c.name_ar)}</option>`).join('')}</select></div><div class="field"><label>المدينة</label><select name="city_id" data-person-city required>${cities.map(c=>`<option value="${c.id}" data-country="${c.country_id}">${esc(c.name_ar)}</option>`).join('')}</select></div>`:''}${isAgent&&!item?`<div class="field"><label>عملة المحفظة</label><select name="currency_id" required>${currencies.map(c=>`<option value="${c.id}">${esc(c.code)} — ${esc(c.name_ar)}</option>`).join('')}</select></div>`:''}${item?`<div class="field"><label>الحالة</label><select name="status">${(isAgent?[['active','نشط'],['financially_blocked','موقوف ماليًا'],['suspended','موقوف']]:[['active','نشط'],['suspended','موقوف'],['pending','قيد المراجعة']]).map(([v,l])=>`<option value="${v}" ${String(item.agent_status||item.user_status)===v?'selected':''}>${l}</option>`).join('')}</select></div>`:''}<div class="modal-actions person-form-actions"><button class="btn btn-primary" type="submit">${item?'حفظ التعديل':`إضافة ${personLabels[type]}`}</button></div></form>`;}
  function openPersonForm(type,catalog,host,reload,item=null){const backdrop=modal(`<h3>${item?'تعديل':'إضافة'} ${personLabels[type]}</h3><p class="muted">تُحفظ بيانات الحساب بصلاحياته المناسبة، وتُمنع عمليات الحذف عند وجود حجوزات أو حركات مرتبطة.</p>${personForm(type,catalog,item)}`,'person-form-modal');const form=$('[data-person-form]',backdrop);form?.querySelector('[data-person-country]')?.addEventListener('change',async(e)=>{try{const data=await api(`cities?country_id=${e.target.value}`);const select=form.querySelector('[data-person-city]');select.innerHTML=(data.items||[]).map(city=>`<option value="${city.id}">${esc(city.name_ar)}</option>`).join('');}catch(error){showToast(error.message,'error');}});form?.addEventListener('submit',async(event)=>{event.preventDefault();const body=Object.fromEntries(new FormData(form));const id=form.dataset.personId;const endpoint=type==='agent'?'admin/agents':'admin/customers';if(id&&!body.password)delete body.password;try{await api(id?`${endpoint}/${id}`:endpoint,{method:id?'PUT':'POST',body:JSON.stringify(body)});closeModal();showToast(id?'تم تعديل بيانات الحساب.':'تم إنشاء الحساب بنجاح.','success');reload(host);}catch(error){showToast(error.message,'error');}});}
  const basePersonFormWithCoordinates=personForm;
  personForm=function(type,catalog,item=null){const markup=basePersonFormWithCoordinates(type,catalog,item);if(type!=='agent')return markup;const coordinates=`<div class="field"><label>خط العرض (اختياري)</label><input name="latitude" type="number" min="-90" max="90" step="0.0000001" inputmode="decimal" value="${esc(item?.latitude??'')}" placeholder="15.3694"></div><div class="field"><label>خط الطول (اختياري)</label><input name="longitude" type="number" min="-180" max="180" step="0.0000001" inputmode="decimal" value="${esc(item?.longitude??'')}" placeholder="44.1910"></div>`;return markup.replace('<div class="field"><label>&nbsp;</label><button class="btn btn-primary" type="submit">',`${coordinates}<div class="field"><label>&nbsp;</label><button class="btn btn-primary" type="submit">`);};
  function bindPersonActions(type,items,catalog,host,reload){const find=(id)=>items.find(item=>Number(item.id)===Number(id));$$('[data-person-edit]',host).forEach(button=>button.addEventListener('click',()=>{const [kind,id]=button.dataset.personEdit.split(':');openPersonForm(kind,catalog,host,reload,find(id));}));$$('[data-person-confirm]',host).forEach(button=>button.addEventListener('click',async()=>{const [kind,id]=button.dataset.personConfirm.split(':');const item=find(id);if(!item)return;try{await api(`admin/customers/${id}`,{method:'PUT',body:JSON.stringify({full_name:item.full_name,email:item.email,phone:item.phone||'',status:'active'})});showToast('تم تأكيد حساب العميل وتفعيله.','success');reload(host);}catch(error){showToast(error.message,'error');}}));$$('[data-person-status]',host).forEach(button=>button.addEventListener('click',()=>{const [kind,id]=button.dataset.personStatus.split(':');const item=find(id);const current=item.agent_status||item.user_status;const options=kind==='agent'?[['active','نشط'],['financially_blocked','موقوف ماليًا'],['suspended','موقوف']]:[['active','نشط'],['suspended','موقوف'],['pending','قيد المراجعة']];const backdrop=modal(`<h3>تغيير حالة ${personLabels[kind]}</h3><p>اختر الحالة الجديدة للحساب <strong>${esc(item.full_name)}</strong>.</p><form id="person-status-form"><select name="status" class="field-input">${options.map(([v,l])=>`<option value="${v}" ${v===current?'selected':''}>${l}</option>`).join('')}</select><div style="display:flex;gap:10px;margin-top:16px"><button class="btn btn-primary" type="submit">حفظ الحالة</button><button class="btn btn-outline" type="button" data-close-status>إلغاء</button></div></form>`,'entity-status-dialog');$('[data-close-status]',backdrop)?.addEventListener('click',closeModal);$('#person-status-form',backdrop)?.addEventListener('submit',async(event)=>{event.preventDefault();try{await api(`admin/${kind==='agent'?'agents':'customers'}/${id}`,{method:'PUT',body:JSON.stringify({full_name:item.full_name,email:item.email,phone:item.phone||'',status:new FormData(event.currentTarget).get('status')})});closeModal();showToast('تم تحديث حالة الحساب.','success');reload(host);}catch(error){showToast(error.message,'error');}});}));$$('[data-person-delete]',host).forEach(button=>button.addEventListener('click',()=>{const [kind,id]=button.dataset.personDelete.split(':');const item=find(id);const backdrop=modal(`<h3>تأكيد حذف ${personLabels[kind]}</h3><p>لن يُحذف الحساب إلا إذا لم توجد حجوزات أو حركات مالية مرتبطة به.</p><div style="display:flex;gap:10px"><button class="btn btn-danger" data-confirm-person-delete>حذف نهائي</button><button class="btn btn-outline" data-close-person-delete>إلغاء</button></div>`,'entity-delete-dialog');$('[data-close-person-delete]',backdrop)?.addEventListener('click',closeModal);$('[data-confirm-person-delete]',backdrop)?.addEventListener('click',async()=>{try{await api(`admin/${kind==='agent'?'agents':'customers'}/${id}`,{method:'DELETE'});closeModal();showToast('تم حذف الحساب غير المرتبط.','success');reload(host);}catch(error){showToast(error.message,'error');}});}));}
  function agentSummaryMarkup(items){const total=items.length;const active=items.filter(item=>String(item.agent_status)==='active').length;const blocked=items.filter(item=>String(item.agent_status)==='financially_blocked').length;const suspended=items.filter(item=>['suspended','inactive'].includes(String(item.agent_status))).length;return stats([{l:'إجمالي الوكلاء',v:total,i:'<i class="bi bi-people-fill" aria-hidden="true"></i>',c:'#1e88c9'},{l:'وكلاء نشطون',v:active,i:'<i class="bi bi-person-check-fill" aria-hidden="true"></i>',c:'#10b981'},{l:'موقوف ماليًا',v:blocked,i:'<i class="bi bi-exclamation-octagon-fill" aria-hidden="true"></i>',c:'#f59e0b'},{l:'موقوف / غير نشط',v:suspended,i:'<i class="bi bi-person-dash-fill" aria-hidden="true"></i>',c:'#ef4444'}]);}
  // بطاقات الوكلاء: تعرض كل وكيل مع رصيده وحدّه وإجراءاته السريعة بدل الجدول الطويل.
  function agentCardGrid(items,catalog){
    if(!items.length)return empty('لا توجد سجلات وكيل حاليًا.');
    const currencyById=new Map((catalog.currencies||[]).map(item=>[String(item.id),item]));
    const cards=items.map(item=>{
      const currency=currencyById.get(String(item.wallet_currency_id||''));
      const symbol=currency?currency.code:'';
      const stateValue=String(item.agent_status||item.user_status||'inactive');
      const debt=Number(item.used_debt||0);
      const initial=esc((String(item.full_name||'و').trim()||'و').slice(0,1));
      const meta=[['bi-building',item.company_name||'—'],['bi-hash',`رقم الحساب: ${item.agent_account_number||'—'}`],['bi-envelope',item.email||'—'],['bi-telephone',item.phone||'—'],['bi-geo-alt',item.country_name||'—']].map(([icon,value])=>`<span><i class="bi ${icon}" aria-hidden="true"></i> ${esc(value)}</span>`).join('');
      return `<article class="agent-card"><header class="agent-card-head"><span class="agent-card-avatar">${initial}</span><div class="agent-card-identity"><strong>${esc(item.full_name||'—')}</strong><small dir="ltr">${esc(item.username||'—')}${item.agent_code?` · ${esc(item.agent_code)}`:''}</small></div>${status(stateValue)}</header><div class="agent-card-meta">${meta}</div><div class="agent-card-wallet"><div><span>الرصيد</span><b>${money(item.wallet_balance,symbol)}</b></div><div><span>الدين المستخدم</span><b class="${debt>0?'is-debt':''}">${money(item.used_debt,symbol)}</b></div><div><span>المتاح للحجز</span><b>${money(item.booking_available,symbol)}</b></div></div><footer class="agent-card-actions"><button class="btn btn-outline btn-sm" type="button" data-person-edit="agent:${item.id}"><i class="bi bi-pencil-square" aria-hidden="true"></i> تعديل</button><a class="btn btn-outline btn-sm" href="agent-finance.php?agent_id=${item.id}"><i class="bi bi-sliders" aria-hidden="true"></i> المالية</a><a class="btn btn-outline btn-sm" href="agent-credit.php?agent_id=${item.id}"><i class="bi bi-plus-circle" aria-hidden="true"></i> شحن الرصيد</a><a class="btn btn-outline btn-sm" href="agent-transactions.php?agent_id=${item.id}"><i class="bi bi-journal-text" aria-hidden="true"></i> كشف الحساب</a><button class="btn btn-outline btn-sm" type="button" data-person-status="agent:${item.id}"><i class="bi bi-toggle-on" aria-hidden="true"></i> الحالة</button><button class="btn btn-danger-outline btn-sm" type="button" data-person-delete="agent:${item.id}"><i class="bi bi-trash3" aria-hidden="true"></i> حذف</button></footer></article>`;
    }).join('');
    return `<div class="agent-card-grid">${cards}</div>`;
  }
  async function dashboardPeople(host,type){
    const data=await api('admin/people');
    const catalog=(await api('admin/catalog')).catalog;
    const items=type==='agent'?data.agents:data.customers;
    const isAgent=type==='agent';
    const title=isAgent?'الوكلاء':'العملاء';
    const subtitle=isAgent?'أضف حسابات الوكلاء واربطها بالشركة، وتابع رصيد كل وكيل وحدّه الائتماني ورقم حسابه من بطاقة واحدة.':'أدر حسابات العملاء المسجلين وبيانات مناطقهم.';
    const summary=isAgent?agentSummaryMarkup(items):'';
    const listMarkup=isAgent?`<div class="panel-head"><div><h3>الوكلاء المسجلون</h3><span class="muted">بطاقة لكل وكيل مع رصيده وحدّه وإجراءاته السريعة.</span></div><span class="status active">${items.length} وكيل</span></div><div class="panel-body">${agentCardGrid(items,catalog)}</div>`:`<div class="panel-head"><h3>السجلات الحالية (${items.length})</h3></div><div class="panel-body">${personTable(type,items,host)}</div>`;
    host.innerHTML=`${dashTitle(title,subtitle,`<button class="btn btn-primary" data-add-person="${type}">＋ إضافة ${personLabels[type]}</button>`)}${summary}<section class="panel">${listMarkup}</section>`;
    bindPersonActions(type,items,catalog,host,(target)=>dashboardPeople(target,type));
    $('[data-add-person]',host)?.addEventListener('click',()=>openPersonForm(type,catalog,host,(target)=>dashboardPeople(target,type)));
  }
  async function dashboardAgents(host){return dashboardPeople(host,'agent');}
  async function dashboardSecurity(host,section='sessions'){
    const settings=await api('admin/security/settings');
    const policy=settings.settings||{};
    if(section==='users'){
      host.innerHTML=`${dashTitle('إعدادات المستخدمين','حدد حدود الجلسات والأجهزة ومهلة الخمول. تُطبق السياسة على تسجيلات الدخول الجديدة والطلبات النشطة.')}
        <section class="panel"><div class="panel-head"><h3>سياسة الجلسات والأجهزة</h3><span class="muted">تُحفظ عبر إعدادات الأمان الحالية دون إنشاء مسارات API جديدة.</span></div><div class="panel-body"><form id="security-policy-form" class="form-grid">
        <label class="field"><span>السماح بأكثر من جلسة</span><select name="allow_multiple_sessions"><option value="1" ${Number(policy.allow_multiple_sessions)!==0?'selected':''}>نعم</option><option value="0" ${Number(policy.allow_multiple_sessions)===0?'selected':''}>لا</option></select><small>عند اختيار لا، يلتزم تسجيل الدخول بسياسة جلسة واحدة للمستخدم.</small></label>
        <label class="field"><span>السماح بأكثر من جهاز</span><select name="allow_multiple_devices"><option value="1" ${Number(policy.allow_multiple_devices)!==0?'selected':''}>نعم</option><option value="0" ${Number(policy.allow_multiple_devices)===0?'selected':''}>لا</option></select><small>تحكم في إمكانية استخدام الحساب من أجهزة متعددة.</small></label>
        <label class="field"><span>أقصى جلسات للمستخدم</span><input name="max_sessions_per_user" type="number" min="1" max="50" required value="${esc(policy.max_sessions_per_user||5)}"><small>القيمة المسموحة من 1 إلى 50 جلسة.</small></label>
        <label class="field"><span>أقصى أجهزة للمستخدم</span><input name="max_devices_per_user" type="number" min="1" max="20" required value="${esc(policy.max_devices_per_user||5)}"><small>القيمة المسموحة من 1 إلى 20 جهازًا.</small></label>
        <label class="field"><span>مهلة الخمول بالدقائق</span><input name="idle_timeout_minutes" type="number" min="5" max="1440" required value="${esc(policy.idle_timeout_minutes||30)}"><small>القيمة المسموحة من 5 إلى 1440 دقيقة، وبعدها تنتهي الجلسة دون نشاط.</small></label>
        <div class="field"><span>&nbsp;</span><button class="btn btn-primary" type="submit">حفظ إعدادات المستخدمين</button></div></form></div></section>`;
      $('#security-policy-form',host)?.addEventListener('submit',async e=>{e.preventDefault();const form=e.currentTarget;if(!form.reportValidity())return;const button=form.querySelector('[type="submit"]');button.disabled=true;try{const body=Object.fromEntries(new FormData(form));await api('admin/security/settings',{method:'PUT',body:JSON.stringify(body)});showToast('تم حفظ إعدادات المستخدمين والجلسات.','success');}catch(error){showToast(error.message,'error');}finally{button.disabled=false;}});
      return;
    }
    let scope='all', role='all', query='', timer;
    const render=()=>{host.innerHTML=`${dashTitle('إدارة الجلسات','مراجعة الجلسات الحالية وسجل النشاط والتحكم في الأجهزة المرتبطة بحسابات المستخدمين.')}
      <section class="security-overview-cards" id="security-stats"></section>
      <section class="panel"><div class="panel-head"><h3>الجلسات الحالية والنشاط</h3><button class="btn btn-outline btn-sm" type="button" id="security-refresh">تحديث الآن</button></div><div class="panel-body"><div class="form-grid security-filters"><label class="field"><span>نطاق الجلسات</span><select id="security-scope"><option value="all">كل السجلات</option><option value="active">النشطة فقط</option><option value="online">المتصلون الآن</option><option value="expired">المنتهية</option><option value="revoked">الموقوفة</option></select></label><label class="field"><span>نوع الحساب</span><select id="security-role"><option value="all">الكل</option><option value="customer">العملاء</option><option value="agent">الوكلاء</option><option value="user">المستخدمون</option></select></label><label class="field"><span>بحث بالحساب أو الجهاز</span><input id="security-query" type="search" placeholder="الاسم، البريد، الهاتف، IP"></label></div><div id="security-results">${empty('جارٍ تحميل الجلسات…')}</div></div></section>`;
      bind(); load(); };
    const bind=()=>{$('#security-scope',host)?.addEventListener('change',e=>{scope=e.target.value;load();});$('#security-role',host)?.addEventListener('change',e=>{role=e.target.value;load();});$('#security-query',host)?.addEventListener('input',e=>{query=e.target.value;clearTimeout(timer);timer=setTimeout(load,350);});$('#security-refresh',host)?.addEventListener('click',load);};
    const load=async()=>{const results=$('#security-results',host);try{const data=await api(`admin/security/overview?scope=${encodeURIComponent(scope)}&role=${encodeURIComponent(role)}&q=${encodeURIComponent(query)}`);const s=data.stats||{};const roleLabel={customer:'عميل',agent:'وكيل',user:'مستخدم'};const statusLabel={active:'نشطة',expired:'منتهية',revoked:'موقوفة',logged_out:'تم تسجيل الخروج'};$('#security-stats',host).innerHTML=[['المتصلون الآن',s.online||0],['الجلسات النشطة',s.active||0],['الجلسات المنتهية',s.expired||0],['الجلسات الموقوفة',s.revoked||0]].map(([label,value])=>`<article><span>${label}</span><b>${value}</b><small>من قاعدة البيانات</small></article>`).join('');const rows=(data.items||[]).map(item=>{const trustLabel=Number(item.device_is_blocked)?'محظور':Number(item.device_is_trusted)?'موثق':'غير موثق';const trustClass=Number(item.device_is_blocked)?'inactive':Number(item.device_is_trusted)?'active':'inactive';return `<tr><td><b>${esc(item.full_name||item.name||'—')}</b><small>${esc(item.email||item.phone||'')}</small></td><td>${esc(roleLabel[item.role_code]||item.role_label||'مستخدم')}</td><td>${esc(item.device_type||'—')} / ${esc(item.browser||'—')}</td><td><bdi>${esc(item.ip_address||'—')}</bdi></td><td><span class="status ${trustClass}">${trustLabel}</span></td><td>${esc(statusLabel[item.status]||item.status||'—')}</td><td>${esc(dateTime(item.last_activity_at||item.created_at))}</td><td>${item.status==='active'?`<button class="btn btn-danger-outline btn-sm" data-security-stop="${esc(item.id)}">إيقاف الجلسة</button><button class="btn btn-outline btn-sm" data-security-block="${esc(item.id)}">حظر الجهاز</button>`:'—'}<button class="btn btn-outline btn-sm" data-security-devices="${esc(item.user_id)}">الأجهزة الموثقة</button></td></tr>`;}).join('');results.innerHTML=rows?`<div class="table-scroll"><table class="data-table"><thead><tr><th>المستخدم</th><th>النوع</th><th>الجهاز</th><th>IP</th><th>توثيق الجهاز</th><th>حالة الجلسة</th><th>آخر نشاط</th><th>التحكم</th></tr></thead><tbody>${rows}</tbody></table></div>`:empty('لا توجد جلسات تطابق الفلتر.');results.querySelectorAll('[data-security-stop]').forEach(b=>b.onclick=()=>securityAction(b,'revoke'));results.querySelectorAll('[data-security-block]').forEach(b=>b.onclick=()=>securityAction(b,'block-device'));results.querySelectorAll('[data-security-devices]').forEach(b=>b.onclick=()=>showAdminDevices(Number(b.dataset.securityDevices)));}catch(error){results.innerHTML=empty(error.message||'تعذر تحميل الجلسات.');}};
    const securityAction=async(button,action)=>{if(!confirm(action==='revoke'?'هل تريد إنهاء هذه الجلسة؟':'سيتم حظر الجهاز وإنهاء جلساته الحالية. هل تريد المتابعة؟'))return;button.disabled=true;try{await api(`admin/security/sessions/${button.dataset[action==='revoke'?'securityStop':'securityBlock']}/${action}`,{method:'POST',body:'{}'});showToast(action==='revoke'?'تم إيقاف الجلسة.':'تم حظر الجهاز وإنهاء جلساته.','success');load();}catch(error){button.disabled=false;showToast(error.message,'error');}};
    const showAdminDevices=async(userId)=>{try{const data=await api(`admin/security/users/${userId}/devices`);const items=data.items||[];const layer=modal(`<div class="security-page-heading"><span class="eyebrow">الأجهزة الموثقة وإدارة الأجهزة</span><h2>أجهزة المستخدم</h2><p class="muted">تُقرأ الحالات من قاعدة البيانات وتؤثر مباشرة على المصادقة.</p><div class="modal-actions"><button class="btn btn-warning btn-sm" data-device-action="all-sessions">إنهاء جميع جلسات الحساب</button></div></div><div class="security-session-list">${items.length?items.map(item=>{const blocked=Number(item.blocked)===1;const trusted=Number(item.is_trusted)===1;return `<article class="security-session-card"><div class="security-session-head"><div><strong>${esc(item.device_type||'جهاز غير معروف')}</strong><small>${esc(item.operating_system||'—')} · ${esc(item.browser||'—')}</small></div><span class="status ${blocked?'inactive':trusted?'active':'inactive'}">${blocked?'محظور':trusted?'موثق':'غير موثق'}</span></div><div class="security-session-details"><span><b>IP</b><bdi>${esc(item.last_ip_address||'—')}</bdi></span><span><b>أول تسجيل</b>${esc(dateTime(item.created_at))}</span><span><b>آخر نشاط</b>${esc(dateTime(item.last_seen_at))}</span><span><b>التوثيق</b>${trusted?'OTP':'غير موثق'}</span></div><div class="modal-actions">${blocked?'<button class="btn btn-success-outline btn-sm" data-device-action="unblock"':'<button class="btn btn-danger-outline btn-sm" data-device-action="block"'} data-device="${esc(item.device_identifier)}">${blocked?'إلغاء الحظر':'حظر الجهاز'}</button>${trusted&&!blocked?`<button class="btn btn-warning btn-sm" data-device-action="untrust" data-device="${esc(item.device_identifier)}">إلغاء التوثيق</button>`:''}<button class="btn btn-outline btn-sm" data-device-action="sessions" data-device="${esc(item.device_identifier)}">إنهاء جلسات الجهاز</button><button class="btn btn-danger-outline btn-sm" data-device-action="remove" data-device="${esc(item.device_identifier)}">حذف الجهاز</button></div></article>`;}).join(''):empty('لا توجد أجهزة محفوظة لهذا المستخدم.')}</div>`,'admin-devices-dialog');$$('[data-device-action]',layer).forEach(button=>button.addEventListener('click',async()=>{const action=button.dataset.deviceAction;const messages={untrust:'سيطلب الجهاز OTP عند الدخول التالي.',sessions:'سيتم إنهاء جلسات الجهاز الآن.',remove:'ستتم إزالة الجهاز وإبطال رموز الثقة.',block:'سيتم حظر الجهاز وإبطال الثقة وإنهاء جلساته.',unblock:'سيُلغى الحظر، لكن لن تعود الثقة تلقائيًا.', 'all-sessions':'سيتم إنهاء جميع جلسات هذا الحساب.'};if(!confirm(`${messages[action]||'سيتم تنفيذ الإجراء الأمني.'} هل تريد المتابعة؟`))return;button.disabled=true;try{let suffix='';let path=`admin/security/users/${userId}`;let method='POST';if(action==='all-sessions'){path+='/revoke-all-sessions';}else{path+=`/devices/${button.dataset.device}`;if(action==='unblock')suffix='/unblock';else if(action==='untrust')suffix='/untrust';else if(action==='sessions')suffix='/revoke-sessions';else if(action==='block'){suffix='/block';}else if(action==='remove')method='DELETE';path+=suffix;}await api(path,{method,body:method==='POST'?'{}':undefined});showToast('تم تنفيذ الإجراء الأمني.','success');layer.remove();showAdminDevices(userId);}catch(error){button.disabled=false;showToast(error.message||'تعذر تنفيذ الإجراء الأمني.','error');}}));}catch(error){showToast(error.message||'تعذر تحميل الأجهزة.','error');}};
    render();
  }
  async function dashboardCustomers(host){return dashboardPeople(host,'customer');}
  async function dashboardPermissions(host){
    const {catalog}=await api('admin/catalog');
    const roles=catalog.roles||[], permissions=catalog.permissions||[], links=catalog.role_permissions||[];
    const permissionMeta={
      manage_roles_permissions:{group:'إدارة النظام',label:'إدارة الأدوار والصلاحيات',description:'تعديل صلاحيات الأدوار والوصول إلى كتالوج RBAC.',api:'admin/roles/{role_id}/permissions · admin/users/{user_id}/roles',actions:'تحديد الصلاحيات وحفظها، وتعيين دور المستخدم'},
      manage_users:{group:'إدارة الحسابات',label:'إدارة المستخدمين',description:'إدارة المستخدمين الإداريين والعملاء من المسارات المحمية.',api:'admin/users · admin/customers/{id}',actions:'عرض الحسابات، إنشاء، تعديل الحالة، وحذف الحساب غير المرتبط'},
      view_all_bookings:{group:'الحجوزات والتذاكر',label:'عرض جميع الحجوزات',description:'عرض حجوزات كل الشركات للمخولين بذلك.',api:'admin/bookings',actions:'عرض القائمة والتفاصيل والفلاتر'},
      view_company_bookings:{group:'الحجوزات والتذاكر',label:'عرض حجوزات الشركة',description:'عرض الحجوزات المقيدة بنطاق الشركة.',api:'admin/bookings',actions:'عرض قائمة الشركة وتفاصيل حجوزاتها'},
      create_booking:{group:'الحجوزات والتذاكر',label:'إنشاء حجز',description:'إنشاء حجز من الموقع أو شاشة الإدارة حسب سياق المستخدم.',api:'bookings · admin/bookings',actions:'اختيار الرحلة، المقاعد، بيانات المسافر، والدفع'},
      confirm_booking:{group:'الحجوزات والتذاكر',label:'تأكيد الحجز وإصدار التذاكر',description:'تأكيد الطلب وإصدار التذاكر بعد مراجعة البيانات.',api:'admin/bookings/{id}/confirm',actions:'تأكيد المسافر، إصدار التذكرة، وطباعة التفاصيل'},
      reject_booking:{group:'الحجوزات والتذاكر',label:'رفض أو إلغاء الحجز بسبب',description:'تغيير حالة الحجز مع تسجيل سبب واضح للعميل.',api:'admin/bookings/{id}/reject · admin/bookings/{id}/cancel',actions:'رفض، إلغاء، إدخال السبب، وإرسال التنبيه'},
      manage_payments:{group:'المالية والدفع',label:'إدارة الدفع والمبالغ الداخلية',description:'إدارة حالات الدفع والبنوك والمبالغ الداخلية.',api:'admin/payments · admin/banks',actions:'مراجعة الدفع، تحديث الحالة، وإدارة الحسابات البنكية'},
      view_financial_reports:{group:'المالية والدفع',label:'عرض التقارير المالية',description:'قراءة المبيعات والأرباح والعمولات والأرصدة.',api:'dashboard/overview · admin/financial',actions:'عرض المؤشرات والتقارير المالية دون تعديل'},
      view_reports:{group:'التقارير والمتابعة',label:'عرض التقارير التشغيلية',description:'قراءة التقارير التشغيلية ومقارنات الفترات.',api:'reports · dashboard/overview',actions:'عرض، فلترة، ومقارنة البيانات'},
      manage_trips:{group:'التشغيل والرحلات',label:'إدارة الرحلات',description:'إدارة الرحلات وأسعارها وحالاتها ومقاعدها.',api:'admin/trips · admin/trips/{id}/status',actions:'عرض، إنشاء، تعديل، تغيير الحالة، والأسعار'},
      manage_routes:{group:'التشغيل والرحلات',label:'إدارة المسارات والمحطات',description:'إدارة المسارات الرئيسية والفرعية ومحطات التشغيل.',api:'admin/routes · admin/subroutes · admin/references/stations',actions:'عرض، إنشاء، تعديل، ربط المقاطع، والمحطات'},
      manage_companies:{group:'التشغيل والرحلات',label:'إدارة شركات النقل',description:'إدارة بيانات الشركة ووسائطها وموقعها.',api:'admin/companies · admin/companies/{id}/media',actions:'عرض، إنشاء، تعديل البيانات، الصور، الحالة، والحذف المقيد'},
      manage_agents:{group:'إدارة الحسابات',label:'إدارة الوكلاء',description:'إدارة حسابات الوكلاء وعمولتهم ونطاق شركتهم.',api:'admin/agents · admin/agent-finance',actions:'عرض، إنشاء، تعديل، حالة الحساب، والعمليات المالية التابعة'},
      manage_buses:{group:'التشغيل والرحلات',label:'إدارة الباصات',description:'إدارة الباصات ومخططات المقاعد التابعة للشركات.',api:'admin/buses',actions:'عرض، إنشاء، تعديل، تغيير الحالة، والمقاعد'},
      manage_countries:{group:'البيانات المرجعية',label:'إدارة الدول والمدن',description:'إدارة الدول والمدن المستخدمة في البحث والمسارات.',api:'admin/countries · admin/cities',actions:'عرض، إنشاء، تعديل، تفعيل، إيقاف، وحذف مقيد'},
      manage_settings:{group:'إدارة النظام',label:'إدارة الإعدادات والبيانات المرجعية',description:'إدارة هوية الموقع وقنوات الاتصال وإعدادات الرحلات والعملات.',api:'admin/site-settings · admin/contacts · admin/trip-display-settings',actions:'عرض، تعديل، حفظ، رفع الوسائط، وتفعيل القنوات'},
      receive_payment:{group:'المالية والدفع',label:'تأكيد استلام الدفع',description:'تأكيد استلام الدفع وتسجيل الحركة المالية.',api:'admin/payments/{id}/receive',actions:'تأكيد استلام المبلغ، تسجيل الحركة، وربطها بالحجز'},
      view_payments:{group:'المالية والدفع',label:'عرض سجل المدفوعات',description:'عرض سجل المدفوعات ومحاولاتها دون تعديل.',api:'admin/payments',actions:'عرض القائمة، الفلترة، وفتح التفاصيل'},
      manage_payment_settings:{group:'المالية والدفع',label:'إدارة إعدادات بوابات الدفع',description:'إدارة إعدادات بوابات الدفع والمفاتيح التشغيلية.',api:'admin/payment-settings',actions:'عرض، تعديل، تفعيل أو إيقاف البوابة، وحفظ المفاتيح'},
      refund_payments:{group:'المالية والدفع',label:'تأكيد أو طلب استرداد المدفوعات',description:'تنفيذ أو طلب استرداد المبالغ المدفوعة.',api:'admin/payments/{id}/refund',actions:'استرداد كامل أو جزئي، إدخال السبب، وتحديث الحالة'},
      view_invoices:{group:'المالية والدفع',label:'عرض الفواتير والإيصالات',description:'عرض الفواتير والإيصالات الضريبية.',api:'admin/invoices',actions:'عرض القائمة، تحميل الفاتورة، وطباعتها'},
      manage_tax_settings:{group:'المالية والدفع',label:'إدارة إعدادات الضريبة والنسب',description:'إدارة إعدادات الضريبة والنسب المالية.',api:'admin/tax-settings',actions:'عرض، تعديل، حفظ النسب، وتفعيل الضريبة'},
      'languages.view':{group:'اللغات والترجمة',label:'عرض اللغات',description:'عرض قائمة اللغات المتاحة في المنصة.',api:'admin/languages',actions:'عرض القائمة وتفاصيل اللغة'},
      'languages.create':{group:'اللغات والترجمة',label:'إضافة لغة',description:'إضافة لغة جديدة إلى المنصة.',api:'admin/languages',actions:'إنشاء لغة وتحديد رمزها واتجاهها'},
      'languages.update':{group:'اللغات والترجمة',label:'تعديل اللغة',description:'تعديل بيانات اللغات وإعداداتها.',api:'admin/languages/{id}',actions:'تعديل الاسم والرمز والاتجاه والحالة'},
      'languages.delete':{group:'اللغات والترجمة',label:'تعطيل أو حذف اللغة',description:'تعطيل أو حذف لغة من المنصة.',api:'admin/languages/{id}',actions:'تعطيل أو حذف مقيد للغة'},
      'translations.view':{group:'اللغات والترجمة',label:'عرض الترجمة المركزية',description:'عرض مفاتيح وترجمات الواجهة.',api:'admin/translations',actions:'عرض القائمة، البحث، وفلترة المفاتيح'},
      'translations.update':{group:'اللغات والترجمة',label:'تعديل الترجمة المركزية',description:'تعديل قيم الترجمة المركزية للمفاتيح.',api:'admin/translations',actions:'تعديل وحفظ قيم الترجمة'},
      manage_company_cities:{group:'إدارة الشركة',label:'إدارة مدن الشركة',description:'إضافة مدن التشغيل الخاصة بالشركة وتعديلها وإيقافها دون التأثير على مدن المنصة.',api:'company/cities',actions:'عرض، إضافة، تعديل، تفعيل، وإيقاف مدن الشركة'},
      manage_company_currencies:{group:'إدارة الشركة',label:'إدارة عملات الشركة',description:'اختيار العملات التي تتعامل بها الشركة وتحديد العملة الافتراضية لها.',api:'company/currencies',actions:'عرض، إضافة، تعديل، تحديد العملة الافتراضية، وإزالة العملات'},
      manage_company_staff:{group:'إدارة الشركة',label:'إدارة موظفي الشركة',description:'إضافة موظفي الشركة وتعديل أدوارهم التشغيلية داخل نطاق الشركة.',api:'admin/users',actions:'عرض، إضافة، تعديل الدور، وإيقاف موظفي الشركة'},
      manage_fee_policies:{group:'إدارة الشركة',label:'إدارة سياسات الغرامات',description:'ضبط سياسات الرسوم والغرامات المطبقة على إلغاء الحجوزات وتعديلها.',api:'company/fee-policies',actions:'عرض، إنشاء، تعديل، وتفعيل أو إيقاف سياسة الرسوم'},
      manage_agent_requests:{group:'إدارة الشركة',label:'إدارة طلبات الوكلاء',description:'متابعة طلبات الوكلاء (إلغاء/تعديل/تغيير مسار) ومعالجتها من نطاق الشركة.',api:'company/agent-requests',actions:'عرض الطلبات، فتح التفاصيل، واتخاذ الإجراء'},
      approve_agent_requests:{group:'إدارة الشركة',label:'قبول ورفض طلبات الوكلاء',description:'اعتماد أو رفض طلبات الوكلاء مع تسجيل سبب القرار.',api:'company/agent-requests/{id}/decision',actions:'قبول الطلب، رفضه، وإدخال السبب'},
      view_company_agents:{group:'إدارة الشركة',label:'مشاهدة وكلاء الشركة',description:'عرض قائمة الوكلاء المرتبطين بالشركة وأرصدتهم دون تعديل.',api:'company/agents',actions:'عرض القائمة وتفاصيل كل وكيل'},
      view_company_reports:{group:'إدارة الشركة',label:'مشاهدة تقارير الشركة',description:'قراءة تقارير مبيعات الشركة وحجوزاتها في الفترات المحددة.',api:'company/reports',actions:'عرض التقارير وفلترتها حسب الفترة'},
      view_company_tickets:{group:'إدارة الشركة',label:'مشاهدة تذاكر الشركة',description:'عرض تذاكر الشركة الصادرة وحالاتها دون تعديل.',api:'company/tickets',actions:'عرض التذاكر والبحث فيها'},
      manage_platform_policies:{group:'إدارة المنصة',label:'إدارة السياسات العامة',description:'إدارة السياسات العامة للمنصة التي تنطبق على كل الشركات.',api:'admin/platform-policies',actions:'عرض، إنشاء، تعديل، وتفعيل السياسات'},
      manage_platform_requests:{group:'إدارة المنصة',label:'إدارة طلبات المنصة',description:'متابعة طلبات المنصة العامة ومعالجتها على مستوى الإدارة العليا.',api:'admin/platform-requests',actions:'عرض الطلبات، اتخاذ الإجراء، وتسجيل القرار'},
      print_tickets:{group:'بوابة الوكيل',label:'طباعة التذاكر',description:'طباعة تذاكر الوكيل الصادرة من بوابة الوكلاء.',api:'agent/tickets/print',actions:'اختيار التذاكر وطباعتها أو تصديرها'},
      request_cancel:{group:'بوابة الوكيل',label:'تقديم طلب إلغاء',description:'تقديم طلب إلغاء حجز من بوابة الوكيل للمراجعة.',api:'agent/requests',actions:'إنشاء طلب إلغاء وإرسال سببه'},
      request_modify:{group:'بوابة الوكيل',label:'تقديم طلب تعديل',description:'تقديم طلب تعديل بيانات حجز من بوابة الوكيل.',api:'agent/requests',actions:'إنشاء طلب تعديل وتحديد التفاصيل المطلوبة'},
      request_route_change:{group:'بوابة الوكيل',label:'تقديم طلب تغيير مسار',description:'تقديم طلب تغيير مسار رحلة من بوابة الوكيل.',api:'agent/requests',actions:'إنشاء طلب تغيير المسار وتحديد المسار الجديد'},
      search_trips:{group:'بوابة الوكيل',label:'البحث عن الرحلات',description:'البحث عن الرحلات المتاحة وأسعارها من بوابة الوكيل.',api:'trips/search',actions:'البحث حسب الوجهة والتاريخ وفلترة النتائج'},
      view_agent_reports:{group:'بوابة الوكيل',label:'مشاهدة تقارير الوكيل',description:'عرض تقارير مبيعات الوكيل وعمولاته وأرصدته.',api:'agent/reports',actions:'عرض التقارير وفلترتها حسب الفترة'},
      view_available_trips:{group:'بوابة الوكيل',label:'مشاهدة الرحلات المتاحة',description:'عرض الرحلات المتاحة للحجز في نطاق الوكيل.',api:'trips/available',actions:'عرض الرحلات وفتح تفاصيلها'},
      view_own_bookings:{group:'بوابة الوكيل',label:'مشاهدة حجوزات الوكيل',description:'عرض الحجوزات التي أنشأها الوكيل فقط.',api:'agent/bookings',actions:'عرض القائمة، الفلترة، وفتح التفاصيل'},
      view_own_tickets:{group:'بوابة الوكيل',label:'مشاهدة تذاكر الوكيل',description:'عرض تذاكر الوكيل الصادرة وحالاتها.',api:'agent/tickets',actions:'عرض التذاكر وفتح تفاصيلها'},
      view_request_status:{group:'بوابة الوكيل',label:'مشاهدة حالة الطلبات',description:'متابعة حالة طلبات الوكيل المقدمة (إلغاء/تعديل/تغيير مسار).',api:'agent/requests',actions:'عرض حالة كل طلب وتفاصيل القرار'},
      'cms.view':{group:'إدارة المحتوى',label:'عرض محتوى الموقع',description:'عرض صفحات الموقع والوسائط والقوائم وإعدادات المحتوى.',api:'admin/cms/pages · admin/cms/media · admin/cms/menus',actions:'عرض الصفحات والأقسام والوسائط والقوائم دون تعديل'},
      'cms.content.manage':{group:'إدارة المحتوى',label:'إدارة المحتوى الديناميكي',description:'إدارة المقالات والوجهات والعروض والأسئلة والآراء والإعلانات وسير نشرها.',api:'admin/cms/content · content/{type}',actions:'إنشاء، مراجعة، اعتماد، نشر، أرشفة، واستعادة محتوى CMS'},
      'cms.pages.manage':{group:'إدارة المحتوى',label:'إدارة صفحات الموقع',description:'إنشاء وتحرير صفحات الموقع وأقسامها وSEO الخاص بها.',api:'admin/cms/pages · admin/cms/pages/{id}/publish',actions:'إنشاء، تعديل، إعادة ترتيب، نشر، واستعادة إصدارات الصفحات'},
      'cms.components.manage':{group:'إدارة المحتوى',label:'إدارة المكونات القابلة لإعادة الاستخدام',description:'حفظ أقسام Page Builder وإدراجها في صفحات متعددة.',api:'admin/cms/components',actions:'حفظ وإدراج وأرشفة مكونات CMS'},
      'cms.media.manage':{group:'إدارة المحتوى',label:'إدارة مكتبة الوسائط',description:'رفع الصور والملفات وتنظيمها في مجلدات وإدارة بدائلها.',api:'admin/cms/media · admin/cms/media/folders',actions:'رفع، تصنيف، إعادة تسمية، وحذف الوسائط'},
      'cms.menus.manage':{group:'إدارة المحتوى',label:'إدارة القوائم والروابط',description:'إدارة روابط القائمة الرئيسية والتذييل وقوائم الخدمات والاتصال.',api:'admin/cms/menus · admin/contacts',actions:'عرض، إضافة، تعديل، ترتيب، وإخفاء روابط التنقل'},
      'cms.seo.manage':{group:'إدارة المحتوى',label:'إدارة SEO وإعادة التوجيه',description:'إدارة بيانات SEO الافتراضية وقواعد إعادة التوجيه.',api:'admin/cms/settings · admin/cms/redirects',actions:'تعديل إعدادات SEO وإدارة التحويلات'},
      'cms.settings.manage':{group:'إدارة المحتوى',label:'إدارة إعدادات المحتوى',description:'ضبط الإعدادات العامة لعرض المحتوى وسلوك الصفحات المعطلة.',api:'admin/cms/settings',actions:'عرض وتعديل إعدادات المحتوى العامة'}
    };
    const moduleGroupMap={agent_portal:'بوابة الوكيل',company:'إدارة الشركة',platform:'إدارة المنصة',cms:'إدارة المحتوى'};
    const groupOrder=['الحجوزات والتذاكر','التشغيل والرحلات','إدارة الشركة','إدارة الحسابات','بوابة الوكيل','المالية والدفع','البيانات المرجعية','اللغات والترجمة','التقارير والمتابعة','إدارة المحتوى','إدارة المنصة','إدارة النظام'];
    const groupIcon={'الحجوزات والتذاكر':'ticket-perforated','التشغيل والرحلات':'diagram-3','إدارة الشركة':'building','إدارة الحسابات':'people','بوابة الوكيل':'person-badge','المالية والدفع':'cash-stack','البيانات المرجعية':'database','اللغات والترجمة':'translate','التقارير والمتابعة':'bar-chart-line','إدارة المحتوى':'file-earmark-richtext','إدارة المنصة':'globe2','إدارة النظام':'shield-lock'};
    const metaFor=(item)=>permissionMeta[item.code]||{group:moduleGroupMap[item.module_code]||item.module_code||'أخرى',label:item.name_ar,description:'صلاحية مسجلة في قاعدة البيانات.',api:'—',actions:'يحددها مسار الخادم المرتبط بالرمز'};
    let selectedRole=Number(roles[0]?.id||0), query='', activeGroup='all';
    const isProtectedRole=(role)=>['super_admin','customer','agent'].includes(String(role?.code||''));
    const paint=()=>{
      const role=roles.find(item=>Number(item.id)===selectedRole)||roles[0];
      selectedRole=Number(role?.id||0);
      const granted=new Set(links.filter(item=>Number(item.role_id)===selectedRole).map(item=>Number(item.permission_id)));
      const normalizedQuery=query.trim().toLocaleLowerCase('ar');
      const groups={};
      permissions.forEach(item=>{const meta=metaFor(item);const group=meta.group; if(!groups[group])groups[group]=[]; if(!normalizedQuery||[item.code,item.name_ar,meta.label,meta.description,meta.api,meta.actions].join(' ').toLocaleLowerCase('ar').includes(normalizedQuery))groups[group].push(item);});
      const orderedGroups=Object.entries(groups).sort((a,b)=>{const ai=groupOrder.indexOf(a[0]),bi=groupOrder.indexOf(b[0]);return (ai<0?99:ai)-(bi<0?99:bi)||a[0].localeCompare(b[0],'ar');}).filter(([group])=>activeGroup==='all'||group===activeGroup).filter(([,items])=>items.length);
      const visiblePermissionCount=orderedGroups.reduce((sum,[,items])=>sum+items.length,0);
      const totalGranted=permissions.filter(item=>granted.has(Number(item.id))).length;
      const roleWarning=isProtectedRole(role)?`<div class="permissions-warning"><i class="bi bi-exclamation-triangle"></i><div><b>دور نظامي: ${esc(roleLabel(role))}</b><span>راجع التغييرات بعناية. دور super_admin يحتفظ بوصول كامل من الخادم، ولا تُمنح صلاحياته تلقائيًا للحسابات الجديدة.</span></div></div>`:'';
      const cards=orderedGroups.map(([group,items])=>{const groupGranted=items.filter(item=>granted.has(Number(item.id))).length;const icon=groupIcon[group]||'collection';return `<section class="permission-group-card" data-permission-group-card="${esc(group)}"><header class="permission-group-card-head"><div class="permission-group-title"><span class="permission-group-icon"><i class="bi bi-${icon}"></i></span><div><h3>${esc(group)}</h3><small>${groupGranted} من ${items.length} محددة</small></div></div><button class="btn btn-outline btn-sm" type="button" data-permission-select-group="${esc(group)}">تحديد المجموعة</button></header><div class="permission-item-list">${items.map(item=>{const meta=metaFor(item);const checked=granted.has(Number(item.id));return `<label class="permission-item-card ${checked?'is-checked':''}"><input type="checkbox" name="permission_ids" value="${item.id}" ${checked?'checked':''}><span class="permission-item-main"><b>${esc(meta.label||item.name_ar)}</b><small>${esc(meta.description)}</small><em><i class="bi bi-braces"></i> ${esc(item.code)} <span>·</span> <i class="bi bi-hdd-network"></i> ${esc(meta.api)}</em></span><span class="permission-item-action">${esc(meta.actions)}</span></label>`;}).join('')}</div></section>`;}).join('');
      host.innerHTML=`${dashTitle('الصلاحيات','تحكم دقيق في صلاحيات الصفحات والنماذج والأزرار ومسارات API من خلال الرموز المحمية في الخادم.')}<section class="permissions-overview"><article><span>الدور المحدد</span><b>${esc(roleLabel(role)||'—')}</b><small>${esc(role?.code||'—')}</small></article><article><span>إجمالي الصلاحيات</span><b>${permissions.length}</b><small>مسجلة في قاعدة البيانات</small></article><article><span>الممنوح للدور</span><b>${totalGranted}</b><small>تتحدث بعد الحفظ</small></article><article><span>النتائج الحالية</span><b>${visiblePermissionCount}</b><small>بعد البحث والمجموعة</small></article></section><section class="panel permissions-panel permissions-panel-v2"><div class="panel-body"><div class="permissions-toolbar-v2"><div class="field"><label for="permission-role">الدور الذي تريد تعديله</label><select id="permission-role">${roles.map(item=>`<option value="${item.id}" ${Number(item.id)===selectedRole?'selected':''}>${esc(roleLabel(item))} · ${esc(item.code)}</option>`).join('')}</select></div><label class="permission-search-v2"><i class="bi bi-search"></i><input id="permission-query" type="search" placeholder="ابحث باسم الصلاحية أو API أو الرمز" value="${esc(query)}"></label></div><div class="permissions-tabs-v2"><button type="button" class="permissions-tab ${activeGroup==='all'?'active':''}" data-permission-group="all"><i class="bi bi-grid"></i> الكل <b>${permissions.length}</b></button>${groupOrder.filter(group=>groups[group]?.length).map(group=>`<button type="button" class="permissions-tab ${activeGroup===group?'active':''}" data-permission-group="${esc(group)}"><i class="bi bi-${groupIcon[group]||'collection'}"></i> ${esc(group)} <b>${groups[group].length}</b></button>`).join('')}</div>${roleWarning}<div class="permissions-selection-bar"><span><i class="bi bi-check2-square"></i> محدد الآن: <b data-permission-selected-count>${totalGranted}</b> من ${permissions.length}</span><button type="button" class="btn btn-outline btn-sm" data-permission-clear>إلغاء تحديد الظاهر</button></div><form id="role-permissions-form"><div class="permission-groups-v2">${cards||empty('لا توجد صلاحيات تطابق البحث الحالي.')}</div><div class="permissions-save-bar"><span>لن تُطبّق التغييرات إلا بعد الحفظ.</span><button class="btn btn-primary" type="submit" ${role?.code==='super_admin'?'disabled title="الدور الرئيسي محمي من التعديل"':''}><i class="bi bi-shield-check"></i> حفظ صلاحيات الدور</button></div></form></div></section>`;
      $('#permission-role',host)?.addEventListener('change',event=>{selectedRole=Number(event.currentTarget.value);paint();});
      $('#permission-query',host)?.addEventListener('input',event=>{query=event.currentTarget.value;paint();const input=$('#permission-query',host);if(input){input.focus();input.setSelectionRange(query.length,query.length);}});
      $$('[data-permission-group]',host).forEach(button=>button.addEventListener('click',()=>{activeGroup=button.dataset.permissionGroup||'all';paint();}));
      $$('[data-permission-select-group]',host).forEach(button=>button.addEventListener('click',()=>{const group=button.dataset.permissionSelectGroup;$$(`[data-permission-group-card="${CSS.escape(group)}"] input[name="permission_ids"]`,host).forEach(input=>{input.checked=true;input.closest('.permission-item-card')?.classList.add('is-checked');});updateCount();}));
      $('[data-permission-clear]',host)?.addEventListener('click',()=>{$$('.permission-item-card input[name="permission_ids"]',host).forEach(input=>{input.checked=false;input.closest('.permission-item-card')?.classList.remove('is-checked');});updateCount();});
      $$('input[name="permission_ids"]',host).forEach(input=>input.addEventListener('change',()=>{input.closest('.permission-item-card')?.classList.toggle('is-checked',input.checked);updateCount();}));
      function updateCount(){const selected=$$('input[name="permission_ids"]:checked',host).length;const count=host.querySelector('[data-permission-selected-count]');if(count)count.textContent=String(selected);}
      $('#role-permissions-form',host)?.addEventListener('submit',async event=>{event.preventDefault();if(role?.code==='super_admin'){showToast('صلاحيات المدير الرئيسي محمية ولا تحتاج تعديلًا.','info');return;}const button=event.currentTarget.querySelector('button[type="submit"]');if(button)button.disabled=true;const permissionIds=$$('input[name="permission_ids"]:checked',event.currentTarget).map(input=>Number(input.value));try{await api(`admin/roles/${selectedRole}/permissions`,{method:'PUT',body:JSON.stringify({permission_ids:permissionIds})});showToast('تم حفظ الصلاحيات وتحديث الحماية للدور.','success');const refreshed=await api('admin/catalog');catalog.role_permissions=refreshed.catalog.role_permissions||[];links.splice(0,links.length,...catalog.role_permissions);paint();}catch(error){showToast(error.message||'تعذر حفظ الصلاحيات.','error');}finally{if(button)button.disabled=false;}});
    };
    paint();
  }
  async function dashboardBanks(host, leading = ''){
    const [{items}, {catalog}] = await Promise.all([api('admin/banks'), api('admin/catalog')]);
    const currencies = catalog.currencies || [];
    const formMarkup = (item = null, id = 'bank-form') => `<form id="${id}" class="form-grid bank-form"><div class="field"><label for="${id}_name_ar">اسم البنك</label><input id="${id}_name_ar" name="name_ar" value="${esc(item?.name_ar || '')}" placeholder="مثال: بنك الكريمي" required></div><div class="field"><label for="${id}_account_name_ar">اسم صاحب الحساب</label><input id="${id}_account_name_ar" name="account_name_ar" value="${esc(item?.account_name_ar || '')}" placeholder="اسم المنصة أو الشركة" required></div><div class="field"><label for="${id}_account_number">رقم الحساب</label><input id="${id}_account_number" name="account_number" value="${esc(item?.account_number || '')}" inputmode="numeric" dir="ltr" placeholder="رقم الحساب البنكي" required></div><div class="field"><label for="${id}_currency_id">العملة</label><select id="${id}_currency_id" name="currency_id" required><option value="">اختر العملة</option>${currencies.map((currency) => `<option value="${currency.id}" ${String(currency.id) === String(item?.currency_id || '') ? 'selected' : ''}>${esc(currency.code)} — ${esc(currency.name_ar)}</option>`).join('')}</select></div><div class="field"><label for="${id}_iban">IBAN (اختياري)</label><input id="${id}_iban" name="iban" value="${esc(item?.iban || '')}" dir="ltr" placeholder="إن وجد"></div><div class="field"><label for="${id}_branch_name_ar">الفرع (اختياري)</label><input id="${id}_branch_name_ar" name="branch_name_ar" value="${esc(item?.branch_name_ar || '')}" placeholder="اسم الفرع أو المدينة"></div><div class="field wide"><label for="${id}_notes_ar">ملاحظات للعميل (اختيارية)</label><textarea id="${id}_notes_ar" name="notes_ar" rows="2" placeholder="تعليمات التحويل أو اسم المستفيد">${esc(item?.notes_ar || '')}</textarea></div><div class="field"><label for="${id}_is_active">الحالة</label><select id="${id}_is_active" name="is_active"><option value="1" ${!item || Number(item.is_active) === 1 ? 'selected' : ''}>نشط ويظهر للتحويل</option><option value="0" ${item && Number(item.is_active) !== 1 ? 'selected' : ''}>موقوف ومخفي</option></select></div><div class="field bank-form-actions"><button class="btn btn-primary" type="submit">${item ? 'حفظ التعديل' : 'إضافة الحساب البنكي'}</button>${item ? '<button class="btn btn-outline" type="button" data-modal-close>إلغاء</button>' : ''}</div></form>`;
    const bankRows = items.map((item) => `<tr><td><strong>${esc(item.name_ar)}</strong>${item.branch_name_ar ? `<small class="booking-route-hint">${esc(item.branch_name_ar)}</small>` : ''}</td><td>${esc(item.account_name_ar)}</td><td dir="ltr">${esc(item.account_number)}${item.iban ? `<small class="booking-route-hint" dir="ltr">IBAN: ${esc(item.iban)}</small>` : ''}</td><td>${esc(item.currency_code || '—')}</td><td>${Number(item.is_active) === 1 ? '<span class="status active">نشط</span>' : '<span class="status inactive">موقوف</span>'}</td><td><div class="table-actions"><button class="btn btn-outline btn-sm" data-bank-edit="${item.id}">تعديل</button><button class="btn btn-outline btn-sm" data-bank-status="${item.id}" data-status-value="${Number(item.is_active) === 1 ? 'inactive' : 'active'}">${Number(item.is_active) === 1 ? 'إيقاف' : 'تفعيل'}</button></div></td></tr>`).join('') || `<tr><td colspan="6">${empty('لا توجد حسابات بنكية بعد.')}</td></tr>`;
    host.innerHTML = `${leading}${dashTitle('إعدادات البنوك','أضف الحسابات البنكية التي تظهر للعميل عند اختيار التحويل البنكي.')}<section class="panel"><div class="panel-head"><div><h3>إضافة حساب بنكي</h3><span class="muted">يتحقق النظام من مطابقة عملة الحساب مع عملة سعر الرحلة.</span></div></div><div class="panel-body">${formMarkup()}</div></section><section class="panel" style="margin-top:18px"><div class="panel-head"><h3>الحسابات البنكية (${items.length})</h3><span class="muted">الحسابات النشطة فقط تظهر في نموذج العميل.</span></div><div class="panel-body"><div class="table-scroll"><table class="data-table"><thead><tr><th>البنك</th><th>صاحب الحساب</th><th>رقم الحساب</th><th>العملة</th><th>الحالة</th><th>الإجراء</th></tr></thead><tbody>${bankRows}</tbody></table></div></div></section>`;
    const save = async (event, id = null, modalLayer = null) => { event.preventDefault(); const form = event.currentTarget; const submit = form.querySelector('button[type="submit"]'); if (submit) submit.disabled = true; try { await api(id ? `admin/banks/${id}` : 'admin/banks', { method: id ? 'PUT' : 'POST', body: JSON.stringify(Object.fromEntries(new FormData(form))) }); if (modalLayer) closeModal(); showToast(id ? 'تم تعديل الحساب البنكي.' : 'تمت إضافة الحساب البنكي.', 'success'); await dashboardBanks(host, leading); } catch (error) { showToast(error.message, 'error'); if (submit) submit.disabled = false; } };
    $('#bank-form', host)?.addEventListener('submit', (event) => save(event));
    $$('[data-bank-status]', host).forEach((button) => button.addEventListener('click', async () => { try { await api(`admin/banks/${button.dataset.bankStatus}/status`, { method: 'PUT', body: JSON.stringify({ status: button.dataset.statusValue }) }); showToast('تم تحديث حالة الحساب البنكي.', 'success'); await dashboardBanks(host, leading); } catch (error) { showToast(error.message, 'error'); } }));
    $$('[data-bank-edit]', host).forEach((button) => button.addEventListener('click', () => { const item = items.find((entry) => Number(entry.id) === Number(button.dataset.bankEdit)); if (!item) return; const layer = modal(`<h3>تعديل الحساب البنكي</h3><p class="muted">عدّل بيانات الحساب ثم احفظ التغييرات.</p>${formMarkup(item, 'bank-edit-form')}`, 'bank-edit-dialog'); $('[data-modal-close]', layer)?.addEventListener('click', closeModal); $('#bank-edit-form', layer)?.addEventListener('submit', (event) => save(event, item.id, layer)); }));
  }
  async function dashboardSettings(host){
    const {items} = await api('admin/contacts');
    const typeLabels = {phone:'هاتف', whatsapp:'واتساب', email:'بريد إلكتروني', location:'موقع', hours:'ساعات العمل', custom:'مخصص'};
    const typeOptions = Object.entries(typeLabels).map(([value,label]) => `<option value="${value}">${label}</option>`).join('');
    const contactTable = () => `<div class="table-scroll"><table class="data-table"><thead><tr><th>النوع</th><th>العنوان</th><th>القيمة</th><th>التفصيل</th><th>الترتيب</th><th>الحالة</th><th>إجراء</th></tr></thead><tbody>${items.length ? items.map((item) => `<tr><td>${esc(typeLabels[item.type] || item.type)}</td><td>${esc(item.title_ar)}</td><td dir="ltr">${esc(item.value)}</td><td>${esc(item.description_ar || '—')}</td><td>${esc(item.sort_order)}</td><td>${status(item.status)}</td><td><button class="btn btn-outline btn-sm" data-contact-edit="${item.id}">تعديل</button> <button class="btn btn-outline btn-sm" data-contact-status="${item.id}" data-status-value="${item.status === 'active' ? 'inactive' : 'active'}">${item.status === 'active' ? 'إيقاف' : 'تفعيل'}</button></td></tr>`).join('') : `<tr><td colspan="7">${empty('لا توجد قنوات تواصل بعد.')}</td></tr>`}</tbody></table></div>`;
    host.innerHTML = `${dashTitle('الإعدادات','إدارة هوية الموقع وقنوات التواصل من مكان واحد.')}
      <section class="panel"><div class="panel-head"><h3>اتصل بنا</h3><span class="muted">القنوات النشطة فقط تظهر للزوار في صفحة اتصل بنا.</span></div><div class="panel-body"><form id="contact-create" class="form-grid"><div class="field"><label>النوع</label><select name="type" required>${typeOptions}</select></div><div class="field"><label>العنوان</label><input name="title_ar" placeholder="الهاتف أو البريد" required></div><div class="field"><label>القيمة</label><input name="value" placeholder="+967... أو support@example.com" required></div><div class="field"><label>التفصيل</label><input name="description_ar" placeholder="ساعات العمل أو وصف القناة"></div><div class="field"><label>الأيقونة</label><input name="icon" value="bi-info-circle" placeholder="bi-telephone"></div><div class="field"><label>الترتيب</label><input name="sort_order" type="number" min="0" max="999" value="1" required></div><div class="field"><label>الحالة</label><select name="status"><option value="active">نشط ويظهر للعامة</option><option value="inactive">موقوف ومخفي</option></select></div><div class="field"><label>&nbsp;</label><button class="btn btn-primary" type="submit">إضافة قناة التواصل</button></div></form></div></section>
      <section class="panel" style="margin-top:18px"><div class="panel-head"><h3>قنوات التواصل الحالية (${items.length})</h3></div><div class="panel-body">${contactTable()}</div></section>`;
    $('#contact-create', host)?.addEventListener('submit', async (event) => { event.preventDefault(); try { await api('admin/contacts', { method:'POST', body: JSON.stringify(Object.fromEntries(new FormData(event.currentTarget))) }); showToast('تمت إضافة قناة التواصل.','success'); dashboardSettings(host); } catch (error) { showToast(error.message,'error'); } });
    $$('[data-contact-status]', host).forEach((button) => button.addEventListener('click', async () => { try { await api(`admin/contacts/${button.dataset.contactStatus}/status`, { method:'PUT', body:JSON.stringify({status:button.dataset.statusValue}) }); showToast('تم تحديث حالة قناة التواصل.','success'); dashboardSettings(host); } catch (error) { showToast(error.message,'error'); } }));
    $$('[data-contact-edit]', host).forEach((button) => button.addEventListener('click', () => { const item = items.find((entry) => Number(entry.id) === Number(button.dataset.contactEdit)); if (!item) return; const layer = modal(`<h3>تعديل قناة التواصل</h3><form id="contact-edit-form" class="form-grid"><div class="field"><label>النوع</label><select name="type">${Object.entries(typeLabels).map(([value,label]) => `<option value="${value}" ${item.type === value ? 'selected' : ''}>${label}</option>`).join('')}</select></div><div class="field"><label>العنوان</label><input name="title_ar" value="${esc(item.title_ar)}" required></div><div class="field"><label>القيمة</label><input name="value" value="${esc(item.value)}" required></div><div class="field"><label>التفصيل</label><input name="description_ar" value="${esc(item.description_ar || '')}"></div><div class="field"><label>الأيقونة</label><input name="icon" value="${esc(item.icon || 'bi-info-circle')}"></div><div class="field"><label>الترتيب</label><input name="sort_order" type="number" min="0" max="999" value="${esc(item.sort_order)}" required></div><div class="field"><label>الحالة</label><select name="status"><option value="active" ${item.status === 'active' ? 'selected' : ''}>نشط ويظهر للعامة</option><option value="inactive" ${item.status === 'inactive' ? 'selected' : ''}>موقوف ومخفي</option></select></div><div class="modal-actions"><button class="btn btn-primary" type="submit">حفظ التعديل</button><button class="btn btn-outline" type="button" data-modal-close>إلغاء</button></div></form>`,'contact-edit-dialog'); $('[data-modal-close]', layer)?.addEventListener('click', closeModal); $('#contact-edit-form', layer)?.addEventListener('submit', async (event) => { event.preventDefault(); try { await api(`admin/contacts/${item.id}`, { method:'PUT', body:JSON.stringify(Object.fromEntries(new FormData(event.currentTarget))) }); closeModal(); showToast('تم تعديل قناة التواصل.','success'); dashboardSettings(host); } catch (error) { showToast(error.message,'error'); } }); }));
  }
  async function dashboardContactMessages(host){
    const {items} = await api('admin/contact-messages');
    const labels = {new:'تم الإرسال', in_progress:'قيد المتابعة', resolved:'تمت المعالجة', failed:'فشل', cancelled:'ملغي'};
    const tone = {new:'confirmed', in_progress:'pending', resolved:'active', failed:'cancelled', cancelled:'cancelled'};
    let activeStatus='all', query='';
    const render=()=>{const filtered=items.filter(item=>(activeStatus==='all'||item.status===activeStatus)&&(!query||[item.full_name,item.phone,item.email,item.subject,item.message].join(' ').toLocaleLowerCase().includes(query.toLocaleLowerCase())));host.innerHTML=`${dashTitle('رسائل اتصل بنا','راجع الرسائل الواردة، ابحث فيها، ثم حدّث حالتها من مكان مستقل.')}<section class="panel contact-messages-panel"><div class="panel-head"><div><h3>الرسائل الواردة (${filtered.length} من ${items.length})</h3><span class="muted">اختر تبويب الحالة أو اكتب كلمة للبحث.</span></div><label class="contact-message-filter"><span>⌕</span><input id="contact-message-query" type="search" placeholder="ابحث بالاسم أو الموضوع أو الهاتف" value="${esc(query)}"></label></div><div class="panel-body"><div class="contact-message-tabs"><button type="button" class="contact-message-tab ${activeStatus==='all'?'active':''}" data-message-status="all">الكل <b>${items.length}</b></button>${Object.entries(labels).map(([value,label])=>`<button type="button" class="contact-message-tab ${activeStatus===value?'active':''}" data-message-status="${value}">${label} <b>${items.filter(item=>item.status===value).length}</b></button>`).join('')}</div><div class="table-scroll"><table class="data-table contact-messages-table"><thead><tr><th>التاريخ</th><th>الاسم</th><th>الهاتف</th><th>البريد</th><th>الموضوع</th><th>المحتوى</th><th>الحالة</th><th>إجراء</th></tr></thead><tbody>${filtered.length ? filtered.map((item) => `<tr><td>${dateTime(item.created_at)}</td><td>${esc(item.full_name)}</td><td dir="ltr">${esc(item.phone)}</td><td dir="ltr">${esc(item.email)}</td><td>${esc(item.subject)}</td><td class="contact-message-preview">${esc(item.message)}</td><td><span class="status ${tone[item.status] || 'active'}">${esc(labels[item.status] || item.status)}</span></td><td><div class="table-actions"><button class="btn btn-outline btn-sm" data-contact-message-view="${item.id}">عرض</button><button class="btn btn-outline btn-sm" data-contact-message-status="${item.id}">الحالة</button></div></td></tr>`).join('') : `<tr><td colspan="8">${empty('لا توجد رسائل تطابق الاختيار الحالي.')}</td></tr>`}</tbody></table></div></div></section>`;bindContactMessageActions(host,items,labels);$('#contact-message-query',host)?.addEventListener('input',event=>{query=event.currentTarget.value;render();});$$('[data-message-status]',host).forEach(button=>button.addEventListener('click',()=>{activeStatus=button.dataset.messageStatus;render();}));};
    const bindContactMessageActions=(target,allItems,statusLabels)=>{const find=(id)=>allItems.find(entry=>Number(entry.id)===Number(id));$$('[data-contact-message-view]',target).forEach(button=>button.addEventListener('click',()=>{const item=find(button.dataset.contactMessageView);if(!item)return;const layer=modal(`<h3>${esc(item.subject||'رسالة من الموقع')}</h3><div class="message-detail-grid"><div><span>الاسم</span><b>${esc(item.full_name)}</b></div><div><span>الهاتف</span><b dir="ltr">${esc(item.phone)}</b></div><div><span>البريد</span><b dir="ltr">${esc(item.email)}</b></div><div><span>التاريخ</span><b>${dateTime(item.created_at)}</b></div></div><div class="contact-message-full"><b>المحتوى</b><p>${esc(item.message)}</p></div><button class="btn btn-outline" type="button" data-modal-close>إغلاق</button>`,'contact-message-detail-dialog');$('[data-modal-close]',layer)?.addEventListener('click',closeModal); }));$$('[data-contact-message-status]',target).forEach(button=>button.addEventListener('click',()=>{const item=find(button.dataset.contactMessageStatus);if(!item)return;const layer=modal(`<h3>تغيير حالة رسالة التواصل</h3><p><b>${esc(item.full_name)}</b> — ${esc(item.subject)}</p><form id="contact-message-status-form"><select name="status" class="field-input">${Object.entries(statusLabels).map(([value,label])=>`<option value="${value}" ${item.status===value?'selected':''}>${label}</option>`).join('')}</select><div class="modal-actions"><button class="btn btn-primary" type="submit">حفظ الحالة</button><button class="btn btn-outline" type="button" data-modal-close>إلغاء</button></div></form>`,'contact-message-status-dialog');$('[data-modal-close]',layer)?.addEventListener('click',closeModal);$('#contact-message-status-form',layer)?.addEventListener('submit',async event=>{event.preventDefault();try{await api(`admin/contact-messages/${item.id}/status`,{method:'PUT',body:JSON.stringify(Object.fromEntries(new FormData(event.currentTarget)))});closeModal();showToast('تم تحديث حالة رسالة التواصل.','success');dashboardContactMessages(target);}catch(error){showToast(error.message,'error');}});}));};
    render();
  }
  function userRoleDialog(user, catalog, host){
    const roles=catalog.roles||[], companies=catalog.companies||[];
    const layer=modal(`<h3>تعيين دور المستخدم</h3><p class="muted">المستخدم: <b>${esc(user.full_name)}</b> — ${esc(user.email||'')}</p><form id="user-role-form" class="form-grid"><div class="field"><label>الدور</label><select name="role_id" required>${roles.map(item=>`<option value="${item.id}">${esc(roleLabel(item))} (${esc(item.code)})</option>`).join('')}</select></div><div class="field"><label>الشركة (اختيارية)</label><select name="company_id"><option value="">دور عام</option>${companies.map(item=>`<option value="${item.id}">${esc(item.trade_name)}</option>`).join('')}</select></div><div class="modal-actions"><button class="btn btn-primary" type="submit">حفظ الدور</button><button class="btn btn-outline" type="button" data-modal-close>إلغاء</button></div></form>`, 'user-role-modal');
    $('[data-modal-close]',layer)?.addEventListener('click',closeModal);
    $('#user-role-form',layer)?.addEventListener('submit',async(event)=>{event.preventDefault();try{const body=Object.fromEntries(new FormData(event.currentTarget));await api(`admin/users/${user.id}/roles`,{method:'POST',body:JSON.stringify(body)});closeModal();showToast('تم تعيين الدور للمستخدم.','success');dashboardManagement(host);}catch(error){showToast(error.message,'error');}});
  }

  function openAdminUserDialog(catalog, host){
    const roles=(catalog.roles||[]).filter(item=>!['super_admin'].includes(item.code));
    const companies=catalog.companies||[];
    const companyRoles=new Set(['company_admin','booking_officer','accountant','support','agent','driver']);
    const roleOptions=roles.map(item=>`<option value="${esc(item.code)}">${esc(roleLabel(item))}${['user','driver','agent','customer'].includes(item.code)?'':' — '+esc(item.code)}</option>`).join('');
    const catPolicy=((catalog.password_policy||[])[0])||{code:'medium',min_length:10,description:'10 أحرف على الأقل مع حروف وأرقام.'};
    const catPolicyCode=String(catPolicy.code||'medium');
    const catMinAttr=(catPolicyCode==='numeric'||catPolicyCode==='optional')?'':`minlength="${Math.max(8,Number(catPolicy.min_length)||10)}"`;
    const catPolicyHint=esc(catPolicy.description||passwordPolicyHint(catPolicyCode,Number(catPolicy.min_length)||0));
    const layer=modal(`<h3>إضافة مستخدم</h3><p class="muted">أدخل بيانات الحساب أولًا، ثم اختر الدور والصلاحية المناسبة. لا يتم فتح نماذج إضافة عميل أو وكيل من هذه الشاشة.</p><form id="admin-user-create-form" class="form-grid"><div class="field"><label>الاسم الكامل</label><input name="full_name" minlength="3" maxlength="180" required></div><div class="field"><label>اسم المستخدم</label><input name="username" dir="ltr" pattern="[a-z0-9_.-]{3,80}" placeholder="username" required></div><div class="field"><label>البريد الإلكتروني</label><input name="email" type="email" dir="ltr" required></div><div class="field"><label>الهاتف (اختياري)</label><input name="phone" dir="ltr"></div><div class="field"><label>كلمة المرور</label><input name="password" type="password" ${catMinAttr} required><small class="form-note">${catPolicyHint}</small></div><div class="field"><label>تأكيد كلمة المرور</label><input name="password_confirmation" type="password" ${catMinAttr} required></div><div class="field"><label>الدور أو الصلاحية</label><select name="role_code" required>${roleOptions}</select><small class="form-note">المتاح: شركة، وكيل، عميل، مستخدم، سائق، والأدوار الإدارية.</small></div><div class="field"><label>الشركة المرتبطة <span class="user-company-required">(مطلوبة لهذا الدور)</span></label><select name="company_id"><option value="">بدون شركة / دور عام</option>${companies.map(item=>`<option value="${item.id}">${esc(item.trade_name)}</option>`).join('')}</select></div><div class="field"><label>الحالة</label><select name="status"><option value="active">نشط</option><option value="suspended">موقوف</option></select></div><div class="modal-actions wide"><button class="btn btn-primary" type="submit">إنشاء المستخدم</button><button class="btn btn-outline" type="button" data-modal-close>إلغاء</button></div></form>`, 'admin-user-create-dialog');
    $('[data-modal-close]',layer)?.addEventListener('click',closeModal);
    const form=$('#admin-user-create-form',layer); const roleField=form?.querySelector('[name="role_code"]'); const companyField=form?.querySelector('[name="company_id"]');
    const syncCompany=()=>{const bound=companyRoles.has(String(roleField?.value||''));if(companyField){companyField.required=bound;companyField.closest('.field')?.classList.toggle('is-required',bound);}layer.querySelector('.user-company-required')?.classList.toggle('is-hidden',!bound);};
    roleField?.addEventListener('change',syncCompany);syncCompany();
    form?.addEventListener('submit',async(event)=>{event.preventDefault();const body=Object.fromEntries(new FormData(form));if(body.password!==body.password_confirmation){showToast('كلمتا المرور غير متطابقتين.','error');return;}try{await api('admin/users',{method:'POST',body:JSON.stringify(body)});closeModal();showToast('تم إنشاء المستخدم وتعيين الدور بنجاح.','success');await dashboardManagement(host);}catch(error){showToast(error.message||'تعذر إنشاء المستخدم.','error');}});
  }

  const adminUserReference=(catalog)=>({
    roles:(catalog.roles||[]).filter(item=>item.code!=='super_admin'),
    companies:catalog.companies||[],
    countries:(catalog.countries||[]).filter(item=>String(item.is_active??'1')!=='0'),
    cities:(catalog.cities||[]).filter(item=>String(item.is_active??'1')!=='0'),
    currencies:catalog.currencies||[],
    languages:catalog.languages||[],
    policy:((catalog.password_policy||[])[0])||{min_length:10,description:'10 أحرف على الأقل مع حروف وأرقام.'},
    companyRoles:['company_admin','booking_officer','accountant','support','agent','driver'].join(' ')
  });

  function adminUserDialog(catalog, host, existing=null){
    const ref=adminUserReference(catalog);
    const isEdit=Boolean(existing);
    const raw=(key)=>isEdit&&existing[key]!=null?String(existing[key]):'';
    const currentRoles=raw('role_codes').split(',').map((code)=>code.trim()).filter(Boolean);
    const primaryRole=isEdit?(ref.roles.find((role)=>currentRoles.includes(role.code))?.code||''):'';
    const companyValue=raw('company_ids').split(',')[0]||'';
    const countryValue=primaryRole==='agent'?raw('agent_country_id'):(primaryRole==='customer'?raw('customer_country_id'):'');
    const cityValue=raw('customer_city_id');
    const selected=(value,current)=>String(value)===String(current==null?'':current)?' selected':'';
    const options=(items,toValue,toLabel,current,placeholder='')=>`${placeholder?`<option value="">${esc(placeholder)}</option>`:''}${items.map((item)=>`<option value="${esc(toValue(item))}"${selected(toValue(item),current)}>${esc(toLabel(item))}</option>`).join('')}`;
    const roleField=isEdit
      ? `<div class="field"><label>الدور الحالي</label><input value="${esc(roleLabel(ref.roles.find((role)=>role.code===primaryRole))||primaryRole||'غير محدد')}" disabled><small>لتغيير الدور استخدم زر «تعيين الدور» في قائمة المستخدمين.</small></div>`
      : `<div class="field"><label>الدور أو الصلاحية</label><select name="role_code" required>${options(ref.roles,(item)=>item.code,(item)=>`${roleLabel(item)} (${item.code})`)}</select><small>الأدوار الإدارية والوكلاء والعملاء والمستخدمون والسائقون.</small></div>`;
    const fields=`
      <div class="field"><label>الاسم الكامل</label><input name="full_name" minlength="3" maxlength="180" required value="${esc(raw('full_name'))}"></div>
      <div class="field"><label>اسم المستخدم</label><input name="username" dir="auto" pattern="[\\p{Script=Arabic}a-zA-Z0-9_.\\-]{3,80}" placeholder="username" required value="${esc(raw('username'))}"></div>
      <div class="field"><label>البريد الإلكتروني</label><input name="email" type="email" dir="ltr" required value="${esc(raw('email'))}"></div>
      <div class="field"><label>الهاتف (اختياري)</label><input name="phone" dir="ltr" value="${esc(raw('phone'))}"></div>
      <div class="field"><label>كلمة المرور ${isEdit?'(اتركها فارغة لعدم التغيير)':''}</label><input name="password" type="password" ${ref.policy.min_length>0?`minlength="${ref.policy.min_length}"`:''} ${isEdit?'':'required'} autocomplete="new-password"><small>${esc(ref.policy.description||`${ref.policy.min_length} أحرف على الأقل.`)}</small></div>
      <div class="field"><label>تأكيد كلمة المرور</label><input name="password_confirmation" type="password" ${ref.policy.min_length>0?`minlength="${ref.policy.min_length}"`:''} ${isEdit?'':'required'} autocomplete="new-password"></div>
      ${roleField}
      <div class="field"><label>الحالة</label><select name="status">${options([{value:'active',label:'نشط'},{value:'suspended',label:'موقوف'},{value:'pending',label:'معلّق'}],(item)=>item.value,(item)=>item.label,isEdit?raw('status'):'active')}</select></div>
      <div class="field"><label>اللغة المفضلة</label><select name="language_id">${options(ref.languages,(item)=>item.id,(item)=>item.name_native,raw('language_id'),'بدون تفضيل')}</select></div>
      <div class="field wide" data-roles="${ref.companyRoles}"><label>الشركة المرتبطة</label><select name="company_id" data-required-in="${ref.companyRoles}">${options(ref.companies,(item)=>item.id,(item)=>item.trade_name,companyValue,'بدون شركة / دور عام')}</select><small>مطلوبة للأدوار المرتبطة بشركة.</small></div>
      <div class="field" data-roles="customer agent"><label>الدولة</label><select name="country_id" data-required-in="customer agent">${options(ref.countries,(item)=>item.id,(item)=>item.name_ar,countryValue,'اختر الدولة')}</select></div>
      <div class="field" data-roles="customer"><label>المدينة</label><select name="city_id" data-required-in="customer">${options(ref.cities,(item)=>item.id,(item)=>item.name_ar,cityValue,'اختر المدينة')}</select></div>
      <div class="field" data-roles="agent"><label>عملة محفظة الوكيل</label><select name="currency_id" data-required-in="agent">${options(ref.currencies,(item)=>item.id,(item)=>`${item.code} — ${item.name_ar}`,'','اختر العملة')}</select></div>
      <div class="field" data-roles="agent"><label>نوع العمولة</label><select name="commission_type">${options([{value:'percentage',label:'نسبة مئوية (%)'},{value:'fixed',label:'مبلغ ثابت'}],(item)=>item.value,(item)=>item.label,raw('agent_commission_type')||'percentage')}</select></div>
      <div class="field" data-roles="agent"><label>قيمة العمولة</label><input name="commission_value" type="number" min="0" step="0.01" value="${esc(raw('agent_commission_value')||'0')}"></div>
      <div class="field" data-roles="agent"><label>رمز الوكيل (10 أرقام، اختياري)</label><input name="agent_code" dir="ltr" pattern="[0-9]{10}" value="${esc(raw('agent_code'))}"></div>
      <div class="field" data-roles="agent"><label>خط العرض (اختياري)</label><input name="latitude" dir="ltr" type="number" step="any" value="${esc(raw('latitude'))}"></div>
      <div class="field" data-roles="agent"><label>خط الطول (اختياري)</label><input name="longitude" dir="ltr" type="number" step="any" value="${esc(raw('longitude'))}"></div>
      <div class="field wide"><label>ملاحظات إدارية (اختياري)</label><textarea name="admin_notes" maxlength="500" rows="2">${esc(raw('admin_notes'))}</textarea></div>
      ${isEdit?`<div class="field wide"><label>صورة الملف الشخصي (اختياري)</label><input name="profile_image" type="file" accept="image/png,image/jpeg,image/webp"></div>`:''}
      <div class="modal-actions wide"><button class="btn btn-primary" type="submit">${isEdit?'حفظ التعديلات':'إنشاء المستخدم'}</button><button class="btn btn-outline" type="button" data-modal-close>إلغاء</button></div>`;
    const layer=modal(`<h3>${isEdit?'تعديل بيانات المستخدم':'إضافة مستخدم'}</h3><p class="muted">${isEdit?`الحساب: <b>${esc(existing.full_name||'')}</b>`:'أدخل بيانات الحساب، وسيظهر حقل كل دور تلقائيًا عند اختياره.'}</p><form id="admin-user-form" class="form-grid">${fields}</form>`,'admin-user-dialog');
    $('[data-modal-close]',layer)?.addEventListener('click',closeModal);
    const form=$('#admin-user-form',layer);
    const syncRoles=()=>{
      const current=isEdit?primaryRole:String(form.querySelector('[name="role_code"]')?.value||'');
      form.querySelectorAll('[data-roles]').forEach((container)=>{
        const allowed=container.dataset.roles.split(' ').includes(current);
        container.hidden=!allowed;
        container.querySelectorAll('[data-required-in]').forEach((control)=>{control.required=allowed&&control.dataset.requiredIn.split(' ').includes(current);});
      });
    };
    form.querySelector('[name="role_code"]')?.addEventListener('change',syncRoles);
    syncRoles();
    form.addEventListener('submit',async(event)=>{
      event.preventDefault();
      const data=Object.fromEntries(new FormData(form));
      const file=form.querySelector('[name="profile_image"]')?.files?.[0]||null;
      if(!isEdit&&!String(data.password||'')){showToast('أدخل كلمة المرور.','error');return;}
      if(String(data.password||'')!==String(data.password_confirmation||'')){showToast('كلمتا المرور غير متطابقتين.','error');return;}
      if(!String(data.password||'')){delete data.password;delete data.password_confirmation;}
      delete data.profile_image;
      const submit=form.querySelector('button[type="submit"]');
      submit.disabled=true;
      try{
        let userId;
        if(isEdit){userId=existing.id;await api(`admin/users/${userId}`,{method:'PUT',body:JSON.stringify(data)});}
        else{const response=await api('admin/users',{method:'POST',body:JSON.stringify(data)});userId=response.user?.id;}
        if(file&&userId){await uploadMedia(`admin/users/${userId}/profile-image`,'profile',file);}
        closeModal();
        showToast(isEdit?'تم حفظ تعديلات المستخدم.':'تم إنشاء المستخدم بنجاح.','success');
        await dashboardManagement(host);
      }catch(error){submit.disabled=false;showToast(error.message||'تعذر حفظ بيانات المستخدم.','error');}
    });
  }

  function adminUserStatusDialog(user, host){
    const layer=modal(`<h3>تغيير حالة المستخدم</h3><p class="muted"><b>${esc(user.full_name)}</b> — ${esc(user.email||'')}</p><form id="admin-user-status-form"><div class="field"><label>الحالة</label><select name="status">${['active','suspended','pending'].map((value)=>`<option value="${value}"${String(user.status||'active')===value?' selected':''}>${({active:'نشط',suspended:'موقوف',pending:'معلّق'})[value]}</option>`).join('')}</select></div><div class="modal-actions"><button class="btn btn-primary" type="submit">حفظ الحالة</button><button class="btn btn-outline" type="button" data-modal-close>إلغاء</button></div></form>`,'admin-user-status-dialog');
    $('[data-modal-close]',layer)?.addEventListener('click',closeModal);
    $('#admin-user-status-form',layer)?.addEventListener('submit',async(event)=>{event.preventDefault();try{const body=Object.fromEntries(new FormData(event.currentTarget));await api(`admin/users/${user.id}/status`,{method:'PUT',body:JSON.stringify(body)});closeModal();showToast('تم تحديث حالة المستخدم.','success');await dashboardManagement(host);}catch(error){showToast(error.message||'تعذر تحديث الحالة.','error');}});
  }

  async function adminUserDelete(user, host){
    if(!(await confirmDialog(`سيتم حذف الحساب «${user.full_name}» نهائيًا ولا يمكن التراجع عن ذلك.`,'حذف مستخدم')))return;
    try{await api(`admin/users/${user.id}`,{method:'DELETE'});showToast('تم حذف المستخدم.','success');await dashboardManagement(host);}catch(error){showToast(error.message||'تعذر حذف المستخدم.','error');}
  }

  async function dashboardManagement(host){
    const {catalog}=await api('admin/catalog');
    const users=catalog.users||[];
    const statusText=(value)=>value==='suspended'?'موقوف':value==='pending'?'معلّق':'نشط';
    const statusTone=(value)=>value==='active'?'active':value==='pending'?'pending':'inactive';
    const renderRows=()=>{
      const query=String(host.querySelector('[name="user_query"]')?.value||'').trim().toLowerCase();
      const filter=String(host.querySelector('[name="user_status_filter"]')?.value||'');
      const filtered=users.filter((user)=>{const haystack=`${user.full_name||''} ${user.username||''} ${user.email||''} ${user.phone||''} ${user.role_names||''}`.toLowerCase();return(!query||haystack.includes(query))&&(!filter||String(user.status||'active')===filter);});
      const rows=filtered.length?filtered.map((user)=>`<tr><td><div class="user-list-identity"><span class="user-list-avatar">${esc(String(user.full_name||'م').trim().slice(0,1))}</span><div><b>${esc(user.full_name)}</b><small>${esc(user.username||'مستخدم النظام')}</small></div></div></td><td dir="ltr">${esc(user.email||'—')}</td><td dir="ltr">${esc(user.phone||'—')}</td><td>${esc(user.role_names||'—')}</td><td><span class="status ${statusTone(user.status)}">${statusText(user.status)}</span></td><td><div class="table-actions"><button class="btn btn-outline btn-sm" data-user-edit="${user.id}">تعديل</button><button class="btn btn-outline btn-sm" data-user-role="${user.id}">تعيين الدور</button><button class="btn btn-outline btn-sm" data-user-status="${user.id}">الحالة</button><button class="btn btn-danger-outline btn-sm" data-user-delete="${user.id}">حذف</button></div></td></tr>`).join(''):`<tr><td colspan="6">${empty(query||filter?'لا توجد نتائج مطابقة للفلاتر الحالية.':'لا توجد حسابات مستخدمين.')}</td></tr>`;
      const table=host.querySelector('[data-users-body]');
      if(table)table.innerHTML=rows;
      const count=host.querySelector('[data-users-count]');
      if(count)count.textContent=`${filtered.length} من ${users.length}`;
      table?.querySelectorAll('[data-user-edit]').forEach((button)=>button.addEventListener('click',()=>{const user=users.find((item)=>Number(item.id)===Number(button.dataset.userEdit));if(user)adminUserDialog(catalog,host,user);}));
      table?.querySelectorAll('[data-user-role]').forEach((button)=>button.addEventListener('click',()=>{const user=users.find((item)=>Number(item.id)===Number(button.dataset.userRole));if(user)userRoleDialog(user,catalog,host);}));
      table?.querySelectorAll('[data-user-status]').forEach((button)=>button.addEventListener('click',()=>{const user=users.find((item)=>Number(item.id)===Number(button.dataset.userStatus));if(user)adminUserStatusDialog(user,host);}));
      table?.querySelectorAll('[data-user-delete]').forEach((button)=>button.addEventListener('click',()=>{const user=users.find((item)=>Number(item.id)===Number(button.dataset.userDelete));if(user)adminUserDelete(user,host);}));
    };
    host.innerHTML=`${dashTitle('المستخدمون','إدارة حسابات المستخدمين وأدوارهم وحالاتهم من مكان واحد.',`<button class="btn btn-primary" type="button" data-user-add>＋ إضافة مستخدم</button>`)}<section class="user-management-summary"><article><span>إجمالي الحسابات</span><b>${users.length}</b><small>حسابات مسجلة في النظام</small></article><article><span>الحسابات النشطة</span><b>${users.filter((user)=>!['inactive','suspended','pending'].includes(user.status)).length}</b><small>يمكنها تسجيل الدخول حسب الدور</small></article><article><span>إدارة الصلاحيات</span><b>${(catalog.roles||[]).length}</b><small>أدوار متاحة للتعيين</small></article></section><section class="panel user-management-panel"><div class="panel-head"><div><h3>قائمة المستخدمين</h3><span class="muted" data-users-count>0 من ${users.length}</span></div></div><div class="panel-body"><div class="user-management-filters"><label><span>⌕</span><input name="user_query" placeholder="ابحث بالاسم أو البريد أو الهاتف أو الدور" autocomplete="off"></label><select name="user_status_filter" aria-label="فلترة حالة المستخدم"><option value="">كل الحالات</option><option value="active">نشط</option><option value="suspended">موقوف</option><option value="pending">معلّق</option></select><button class="btn btn-outline" type="button" data-user-filter-clear>مسح الفلاتر</button></div><div class="table-scroll"><table class="data-table user-management-table"><thead><tr><th>المستخدم</th><th>البريد</th><th>الهاتف</th><th>الأدوار</th><th>الحالة</th><th>الإجراءات</th></tr></thead><tbody data-users-body></tbody></table></div></div></section>`;
    host.querySelector('[data-user-add]')?.addEventListener('click',()=>adminUserDialog(catalog,host));
    host.querySelector('[name="user_query"]')?.addEventListener('input',renderRows);
    host.querySelector('[name="user_status_filter"]')?.addEventListener('change',renderRows);
    host.querySelector('[data-user-filter-clear]')?.addEventListener('click',()=>{host.querySelector('[name="user_query"]').value='';host.querySelector('[name="user_status_filter"]').value='';renderRows();});
    renderRows();
  };

  async function dashboardCurrencies(host){
    const canManage=state.user?.roles.includes('super_admin'); const {items}=await api('admin/references/currencies');
    const options=items.map(item=>`<option value="${item.id}">${esc(item.code)} — ${esc(item.name_ar)}</option>`).join('');
    const rows=items.map(item=>`<tr><td>${esc(item.code)}</td><td>${esc(item.name_ar)}</td><td>${esc(item.symbol_ar)}</td><td>${esc(item.decimal_places)}</td><td>${Number(item.is_default)?'<span class="status confirmed">افتراضية</span>':'—'}</td><td>${Number(item.is_active)?status('active'):'<span class="status inactive">موقوف</span>'}</td><td>${canManage?`<div class="table-actions"><button class="btn btn-outline btn-sm" data-currency-edit="${item.id}">تعديل</button><button class="btn btn-danger-outline btn-sm" data-currency-delete="${item.id}">حذف</button><button class="btn btn-outline btn-sm" data-reference-status="${item.id}:${Number(item.is_active)?'inactive':'active'}">${Number(item.is_active)?'إيقاف':'تفعيل'}</button></div>`:'—'}</td></tr>`).join('')||`<tr><td colspan="7">${empty('لا توجد عملات.')}</td></tr>`;
    host.innerHTML=`${dashTitle('العملات','أدر العملات، وحدد قيمة العملة الجديدة مقابل العملة الأساسية.',canManage?'<button class="btn btn-primary" data-reference-add>＋ إضافة عملة</button>':'')}<section class="panel"><div class="panel-head"><h3>قائمة العملات (${items.length})</h3><input class="currency-search" type="search" placeholder="بحث عن عملة أو رمز…" aria-label="بحث عن عملة"></div><div class="panel-body"><div class="table-scroll"><table class="data-table"><thead><tr><th>الرمز</th><th>اسم العملة</th><th>رمز العرض</th><th>المنازل</th><th>الافتراضية</th><th>الحالة</th><th>الإجراء</th></tr></thead><tbody>${rows}</tbody></table></div></div></section>`;
    const tableRows=[...host.querySelectorAll('tbody tr')]; host.querySelector('.currency-search')?.addEventListener('input',event=>{const q=event.currentTarget.value.trim().toLocaleLowerCase('ar');tableRows.forEach(row=>{row.hidden=Boolean(q&&!row.textContent.toLocaleLowerCase('ar').includes(q));});});
    const refresh=async()=>{operationContextCache=null;await dashboardCurrencies(host);};
    $('[data-reference-add]',host)?.addEventListener('click',()=>{const layer=modal(`<h3>إضافة عملة</h3><form id="currency-form" class="form-grid"><div class="field"><label>رمز العملة</label><input name="code" maxlength="3" pattern="[A-Za-z]{3}" placeholder="YER" required></div><div class="field"><label>اسم العملة</label><input name="name_ar" placeholder="الريال اليمني" required></div><div class="field"><label>رمز العرض</label><input name="symbol_ar" placeholder="﷼" required></div><div class="field"><label>المنازل العشرية</label><input name="decimal_places" type="number" min="0" max="6" value="2" required></div><label class="checkbox-line wide"><input type="checkbox" name="is_default" value="1"> هل هذه العملة الافتراضية؟</label><div class="field wide"><small class="muted">العملة التي تحددها كافتراضية تصبح تلقائيًا العملة الأساسية المرجعية لأسعار الصرف، ولا يسمح النظام بأكثر من عملة افتراضية واحدة.</small></div><div class="modal-actions wide"><button class="btn btn-primary" type="submit">حفظ العملة</button><button class="btn btn-outline" type="button" data-modal-close>إلغاء</button></div></form>`, 'reference-modal');$('[data-modal-close]',layer)?.addEventListener('click',closeModal);$('#currency-form',layer)?.addEventListener('submit',async(event)=>{event.preventDefault();const form=event.currentTarget;const body=Object.fromEntries(new FormData(form));const base=body.base_currency_id;const rate=body.rate;delete body.base_currency_id;delete body.rate;try{const created=await api('admin/references/currencies',{method:'POST',body:JSON.stringify(body)});if(base&&rate){await api('admin/references/exchange-rates',{method:'POST',body:JSON.stringify({base_currency_id:base,quote_currency_id:created.reference?.id,rate,effective_at:new Date().toISOString().slice(0,19).replace('T',' ')})});}closeModal();showToast('تمت إضافة العملة وتحديث البيانات مباشرة.','success');await refresh();}catch(error){showToast(error.message||'تعذر حفظ العملة.','error');}});});
    $$('[data-reference-status]',host).forEach(button=>button.addEventListener('click',async()=>{const [id,next]=button.dataset.referenceStatus.split(':');try{await api(`admin/references/currencies/${id}/status`,{method:'PUT',body:JSON.stringify({status:next})});showToast('تم تحديث حالة العملة.','success');await refresh();}catch(error){showToast(error.message||'تعذر تحديث حالة العملة.','error');}}));
    $$('[data-currency-edit]',host).forEach(button=>button.addEventListener('click',()=>{const item=items.find(x=>Number(x.id)===Number(button.dataset.currencyEdit));if(!item)return;const layer=modal(`<h3>تعديل العملة</h3><form id="currency-edit-form" class="form-grid"><div class="field"><label>رمز العملة</label><input name="code" maxlength="3" pattern="[A-Za-z]{3}" value="${esc(item.code)}" required></div><div class="field"><label>اسم العملة</label><input name="name_ar" value="${esc(item.name_ar)}" required></div><div class="field"><label>رمز العرض</label><input name="symbol_ar" value="${esc(item.symbol_ar)}" required></div><div class="field"><label>المنازل العشرية</label><input name="decimal_places" type="number" min="0" max="6" value="${esc(item.decimal_places)}" required></div><label class="checkbox-line wide"><input type="checkbox" name="is_default" value="1" ${Number(item.is_default) ? 'checked' : ''}> هل هذه العملة الافتراضية؟</label><div class="modal-actions wide"><button class="btn btn-primary" type="submit">حفظ التعديل</button><button class="btn btn-outline" type="button" data-modal-close>إلغاء</button></div></form>`, 'reference-modal');$('[data-modal-close]',layer)?.addEventListener('click',closeModal);$('#currency-edit-form',layer)?.addEventListener('submit',async(event)=>{event.preventDefault();try{await api(`admin/references/currencies/${item.id}`,{method:'PUT',body:JSON.stringify(Object.fromEntries(new FormData(event.currentTarget)))});closeModal();showToast('تم تعديل العملة وتحديث العرض مباشرة.','success');await refresh();}catch(error){showToast(error.message||'تعذر تعديل العملة.','error');}}); }));
    $$('[data-currency-delete]',host).forEach(button=>button.addEventListener('click',async()=>{if(!(await confirmDialog('سيتم حذف العملة من البيانات المرجعية. هل تريد المتابعة؟','حذف العملة')))return;try{await api(`admin/references/currencies/${button.dataset.currencyDelete}`,{method:'DELETE'});showToast('تم حذف العملة.','success');await refresh();}catch(error){showToast(error.message||'تعذر حذف العملة.','error');}}));
  }

  async function dashboardExchangeRates(host){
    const canManage=state.user?.roles.includes('super_admin'); const {items}=await api('admin/references/exchange-rates'); const {catalog}=await api('admin/catalog'); const currencies=catalog.currencies||[];
    const rows=items.map(item=>`<tr><td>${esc(item.base_code)}</td><td>${esc(item.quote_code)}</td><td dir="ltr">${(Number(item.rate||0)*100000).toLocaleString('en-US',{maximumFractionDigits:2})}</td><td>${dateTime(item.effective_at)}</td><td>${Number(item.is_active)?status('active'):'<span class="status inactive">موقوف</span>'}</td><td>${canManage?`<div class="table-actions"><button class="btn btn-outline btn-sm" data-rate-edit="${item.id}">تعديل</button><button class="btn btn-danger-outline btn-sm" data-rate-delete="${item.id}">حذف</button><button class="btn btn-outline btn-sm" data-rate-status="${item.id}:${Number(item.is_active)?'inactive':'active'}">${Number(item.is_active)?'إيقاف':'تفعيل'}</button></div>`:'—'}</td></tr>`).join('')||`<tr><td colspan="6">${empty('لا توجد أسعار صرف.')}</td></tr>`;
    const defaultCurrency=currencies.find(item=>Number(item.is_default)===1&&Number(item.is_active)!==0); const defaultCurrencyId=defaultCurrency?.id||''; const quoteOptions=currencies.filter(item=>Number(item.id)!==Number(defaultCurrencyId)).map(item=>`<option value="${item.id}">${esc(item.code)} — ${esc(item.name_ar)}</option>`).join('');
    host.innerHTML=`${dashTitle('أسعار الصرف','العملة الافتراضية هي أساس المقارنة، ويُدخل سعر العملة الأخرى مقابل 100000 منها.',canManage?'<button class="btn btn-primary" data-rate-add>＋ إضافة سعر صرف</button>':'')}<section class="panel"><div class="panel-head"><h3>أسعار الصرف (${items.length})</h3></div><div class="panel-body"><div class="table-scroll"><table class="data-table"><thead><tr><th>العملة الأساسية</th><th>عملة التسعير</th><th>السعر</th><th>تاريخ التفعيل</th><th>الحالة</th><th>الإجراء</th></tr></thead><tbody>${rows}</tbody></table></div></div></section>`;
    $('[data-rate-add]',host)?.addEventListener('click',()=>{const layer=modal(`<h3>إضافة سعر صرف</h3><form id="rate-form" class="form-grid">${defaultCurrency ? `<div class="field"><label>العملة الأساسية المرجعية</label><input value="${esc(defaultCurrency.code)} — ${esc(defaultCurrency.name_ar)}" readonly><input type="hidden" name="base_currency_id" value="${defaultCurrencyId}"></div>` : '<div class="field wide"><small class="form-note">حدد عملة افتراضية أولًا من صفحة العملات لتصبح العملة الأساسية.</small></div>'}<div class="field"><label>العملة الأخرى</label><select name="quote_currency_id" required>${quoteOptions}</select></div><div class="field"><label>قيمة العملة الأساسية</label><input value="100000" readonly dir="ltr"></div><div class="field"><label>المبلغ المقابل للعملة الأخرى</label><input name="quote_amount" type="number" min="0.00000001" step="0.00000001" placeholder="اكتب المبلغ المقابل لـ 100000" required></div><div class="field wide"><small class="muted">مثال: إذا كان 100000 من العملة الأساسية يساوي 250 من العملة الأخرى، اكتب 250.</small></div><div class="field"><label>تاريخ التفعيل</label><input name="effective_at" type="datetime-local" required></div><div class="field"><label>تاريخ الانتهاء (اختياري)</label><input name="expires_at" type="datetime-local"></div><div class="modal-actions"><button class="btn btn-primary" type="submit">حفظ السعر</button><button class="btn btn-outline" type="button" data-modal-close>إلغاء</button></div></form>`, 'reference-modal');$('[data-modal-close]',layer)?.addEventListener('click',closeModal);$('#rate-form',layer)?.addEventListener('submit',async(event)=>{event.preventDefault();const body=Object.fromEntries(new FormData(event.currentTarget)); const quoteAmount=Number(body.quote_amount||0); if(!body.base_currency_id||!body.quote_currency_id||!Number.isFinite(quoteAmount)||quoteAmount<=0){showToast('حدد العملة الافتراضية والعملّة الأخرى وأدخل المبلغ المقابل لـ100000.','error');return;} body.rate=(quoteAmount/100000).toFixed(8); delete body.quote_amount;['effective_at','expires_at'].forEach(key=>{if(body[key])body[key]=String(body[key]).replace('T',' ')+':00';});try{await api('admin/references/exchange-rates',{method:'POST',body:JSON.stringify(body)});closeModal();showToast('تمت إضافة سعر الصرف.','success');dashboardExchangeRates(host);}catch(error){showToast(error.message,'error');}});});
    $$('[data-rate-status]',host).forEach(button=>button.addEventListener('click',async()=>{const [id,next]=button.dataset.rateStatus.split(':');try{await api(`admin/references/exchange-rates/${id}/status`,{method:'PUT',body:JSON.stringify({status:next})});showToast('تم تحديث حالة سعر الصرف.','success');dashboardExchangeRates(host);}catch(error){showToast(error.message,'error');}}));
    $$('[data-rate-edit]',host).forEach(button=>button.addEventListener('click',()=>{const item=items.find(x=>Number(x.id)===Number(button.dataset.rateEdit));if(!item)return;const quoteOpts=currencies.filter(c=>Number(c.id)!==Number(defaultCurrencyId)).map(c=>`<option value="${c.id}" ${Number(c.id)===Number(item.quote_currency_id)?'selected':''}>${esc(c.code)} — ${esc(c.name_ar)}</option>`).join('');const fmt=value=>value?String(value).replace(' ','T').slice(0,16):'';const layer=modal(`<h3>تعديل سعر الصرف</h3><form id="rate-edit-form" class="form-grid">${defaultCurrency?`<div class="field"><label>العملة الأساسية المرجعية</label><input value="${esc(defaultCurrency.code)} — ${esc(defaultCurrency.name_ar)}" readonly><input type="hidden" name="base_currency_id" value="${defaultCurrencyId}"></div>`:''}<div class="field"><label>العملة الأخرى</label><select name="quote_currency_id" required>${quoteOpts}</select></div><div class="field"><label>قيمة العملة الأساسية</label><input value="100000" readonly dir="ltr"></div><div class="field"><label>المبلغ المقابل للعملة الأخرى</label><input name="quote_amount" type="number" min="0.00000001" step="0.00000001" value="${esc((Number(item.rate||0)*100000).toFixed(2))}" required></div><div class="field"><label>تاريخ التفعيل</label><input name="effective_at" type="datetime-local" value="${esc(fmt(item.effective_at))}" required></div><div class="field"><label>تاريخ الانتهاء (اختياري)</label><input name="expires_at" type="datetime-local" value="${esc(fmt(item.expires_at))}"></div><div class="modal-actions"><button class="btn btn-primary" type="submit">حفظ التعديل</button><button class="btn btn-outline" type="button" data-modal-close>إلغاء</button></div></form>`,'reference-modal');$('[data-modal-close]',layer)?.addEventListener('click',closeModal);$('#rate-edit-form',layer)?.addEventListener('submit',async(event)=>{event.preventDefault();const body=Object.fromEntries(new FormData(event.currentTarget));const quoteAmount=Number(body.quote_amount||0);if(!body.base_currency_id||!body.quote_currency_id||!Number.isFinite(quoteAmount)||quoteAmount<=0){showToast('حدد العملة والعملّة الأخرى وأدخل المبلغ المقابل لـ100000.','error');return;}body.rate=(quoteAmount/100000).toFixed(8);delete body.quote_amount;['effective_at','expires_at'].forEach(key=>{if(body[key])body[key]=String(body[key]).replace('T',' ')+':00';});try{await api(`admin/references/exchange-rates/${item.id}`,{method:'PUT',body:JSON.stringify(body)});closeModal();showToast('تم تعديل سعر الصرف.','success');dashboardExchangeRates(host);}catch(error){showToast(error.message||'تعذر تعديل سعر الصرف.','error');}});}));
    $$('[data-rate-delete]',host).forEach(button=>button.addEventListener('click',async()=>{if(!(await confirmDialog('سيتم حذف سعر الصرف نهائيًا. هل تريد المتابعة؟','حذف سعر الصرف')))return;try{await api(`admin/references/exchange-rates/${button.dataset.rateDelete}`,{method:'DELETE'});showToast('تم حذف سعر الصرف.','success');dashboardExchangeRates(host);}catch(error){showToast(error.message||'تعذر حذف سعر الصرف.','error');}}));
  }

  async function dashboardAgentFinance(host){
    const {agents}=await api('admin/people'); const {catalog}=await api('admin/catalog'); const currencies=catalog.currencies||[];
    const agentOptions=(agents||[]).map(item=>`<option value="${item.id}" data-currency="${item.wallet_currency_id||''}" data-credit="${item.credit_limit||0}" data-minimum="${item.minimum_balance||0}" data-status="${item.agent_status||'active'}" data-credit-enabled="${Number(item.credit_enabled)?'true':'false'}" data-block-minimum="${Number(item.block_at_minimum_balance)?'true':'false'}">${esc(item.full_name)} — ${esc(item.company_name)}</option>`).join('');
    const currencyOptions=currencies.map(item=>`<option value="${item.id}">${esc(item.code)} — ${esc(item.name_ar)}</option>`).join('');
    host.innerHTML=`${dashTitle('إعدادات الوكلاء المالية','عدّل إعدادات وكيل محدد فقط، مع إبقاء العملية محمية بمعاملة قاعدة بيانات.')}<section class="panel"><div class="panel-head"><h3>الإعدادات المالية</h3></div><div class="panel-body"><form id="agent-finance-page-form" class="form-grid"><div class="field"><label>الوكيل</label><select name="agent_id" id="finance-agent" required>${agentOptions||'<option value="">لا يوجد وكلاء</option>'}</select></div><div class="field"><label>العملة</label><select name="currency_id" id="finance-currency" required>${currencyOptions}</select></div><div class="field"><label>حد الائتمان</label><input name="credit_limit" id="finance-credit" type="number" min="0" step="0.01" required></div><div class="field"><label>الحد الأدنى</label><input name="minimum_balance" id="finance-minimum" type="number" min="0" step="0.01" required></div><div class="field"><label>حالة الحساب</label><select name="status" id="finance-status"><option value="active">نشط</option><option value="financially_blocked">موقوف ماليًا</option><option value="suspended">موقوف</option></select></div><div class="field"><label>الائتمان</label><select name="credit_enabled" id="finance-credit-enabled"><option value="true">مفعل</option><option value="false">معطل</option></select></div><div class="field"><label>حماية الحد الأدنى</label><select name="block_at_minimum_balance" id="finance-block-minimum"><option value="true">مفعلة</option><option value="false">معطلة</option></select></div><div class="field"><label>&nbsp;</label><button class="btn btn-primary" type="submit" ${agents?.length?'':'disabled'}>حفظ الإعدادات المالية</button></div></form></div></section>`;
    const requestedAgent=new URLSearchParams(location.search).get('agent_id');if(requestedAgent&&$('#finance-agent',host)?.querySelector(`option[value="${CSS.escape(requestedAgent)}"]`))$('#finance-agent',host).value=requestedAgent;const fill=()=>{const option=$('#finance-agent',host)?.selectedOptions[0];if(!option)return;$('#finance-currency',host).value=option.dataset.currency||currencies[0]?.id||'';$('#finance-credit',host).value=option.dataset.credit||0;$('#finance-minimum',host).value=option.dataset.minimum||0;$('#finance-status',host).value=option.dataset.status||'active';$('#finance-credit-enabled',host).value=option.dataset.creditEnabled||'false';$('#finance-block-minimum',host).value=option.dataset.blockMinimum||'false';};fill();$('#finance-agent',host)?.addEventListener('change',fill);$('#agent-finance-page-form',host)?.addEventListener('submit',async(event)=>{event.preventDefault();const body=Object.fromEntries(new FormData(event.currentTarget));const id=body.agent_id;delete body.agent_id;try{await api(`admin/agents/${id}/financial-settings`,{method:'PUT',body:JSON.stringify(body)});showToast('تم تحديث الإعدادات المالية للوكيل.','success');dashboardAgentFinance(host);}catch(error){showToast(error.message,'error');}});
  }

  async function dashboardCompanyFinance(host){
    const isSuper=state.user?.roles?.includes('super_admin');
    const catalog=isSuper?(await api('admin/catalog')).catalog||{}:{};
    const companies=catalog.companies||[];
    const locationParams=new URLSearchParams(location.search); const queryCompany=locationParams.get('company_id'); const queryStart=locationParams.get('start_date')||''; const queryEnd=locationParams.get('end_date')||'';
    const companyId=queryCompany||String(state.user?.company_id||companies[0]?.id||'');
    if(!companyId){host.innerHTML=`${dashTitle('كشف حساب الشركة','لا توجد شركة مرتبطة بالحساب لعرض بياناتها المالية.')}<section class="panel"><div class="panel-body">${empty('أضف شركة أو اربط الحساب بشركة أولًا.')}</div></section>`;return;}
    const query=`?company_id=${encodeURIComponent(companyId)}`; const transactionQuery=`?company_id=${encodeURIComponent(companyId)}${queryStart?`&start_date=${encodeURIComponent(queryStart)}`:''}${queryEnd?`&end_date=${encodeURIComponent(queryEnd)}`:''}`;
    const [summary,transactions]=await Promise.all([api(`admin/company-finance/summary${query}`),api(`admin/company-finance/transactions${transactionQuery}`)]);
    const company=summary.company||{}; const settings=summary.settings||{}; const accounts=summary.accounts||[]; const items=transactions.items||[];
    const companySelect=isSuper?`<select name="company_id" aria-label="الشركة">${companies.map(item=>`<option value="${item.id}" ${String(item.id)===String(companyId)?'selected':''}>${esc(item.trade_name)}</option>`).join('')}</select>`:`<input type="text" value="${esc(company.trade_name||'الشركة المرتبطة')}" aria-label="الشركة" disabled>`;
    const accountRows=accounts.map(item=>`<tr><td>${esc(item.name_ar)}</td><td>${esc(item.account_code)}</td><td>${esc(item.currency_code)}</td><td>${money(item.current_balance,item.currency_symbol)}</td><td>${Number(item.is_active)===1?status('active'):status('inactive')}</td></tr>`).join('')||`<tr><td colspan="5">${empty('لا توجد حسابات مالية مسجلة بعد؛ ستظهر حسابات متحصلات العملاء عند تأكيد الدفع.')}</td></tr>`;
    const transactionRows=items.map(item=>`<tr><td>${dateTime(item.created_at)}</td><td>${esc(item.account_name)}</td><td>${esc(item.booking_number||'—')}</td><td>${money(item.debit_amount,item.currency_symbol)}</td><td>${money(item.credit_amount,item.currency_symbol)}</td><td>${esc(item.note_ar||item.transaction_type||'—')}</td><td>${esc(item.created_by||'—')}</td></tr>`).join('')||`<tr><td colspan="7">${empty('لا توجد حركات مالية خلال الفترة المحددة.')}</td></tr>`;
    host.innerHTML=`${dashTitle('كشف حساب الشركة','أرصدة الحسابات وحركات التحصيل المسجلة من عمليات الدفع المؤكدة.')}<section class="panel company-finance-toolbar"><div class="panel-body"><form id="company-finance-filter" class="form-grid"><div class="field"><label>الشركة</label>${companySelect}</div><div class="field"><label>من تاريخ</label><input type="date" name="start_date" value="${esc(queryStart)}"></div><div class="field"><label>إلى تاريخ</label><input type="date" name="end_date" value="${esc(queryEnd)}"></div><div class="field"><label>&nbsp;</label><button class="btn btn-outline" type="submit">تحديث الكشف</button></div></form></div></section><section class="finance-account-grid">${accounts.length?accounts.map(item=>`<article class="finance-account-card"><span>${esc(item.name_ar)}</span><strong>${money(item.current_balance,item.currency_symbol)}</strong><small>${esc(item.currency_code)} · ${esc(item.account_code)}</small></article>`).join(''):`<article class="finance-account-card"><span>الحسابات</span><strong>0</strong><small>ستظهر الأرصدة عند تسجيل دفعة شركة أو تحويل بنكي.</small></article>`}</section><section class="panel"><div class="panel-head"><h3>الحسابات المالية</h3></div><div class="panel-body"><div class="table-scroll"><table class="data-table"><thead><tr><th>الحساب</th><th>الرمز</th><th>العملة</th><th>الرصيد</th><th>الحالة</th></tr></thead><tbody>${accountRows}</tbody></table></div></div></section><section class="panel"><div class="panel-head"><h3>إعدادات الشركة المالية</h3><span class="muted">تُحفظ على مستوى الشركة ولا تغيّر سجل الحركات السابقة.</span></div><div class="panel-body"><form id="company-finance-settings" class="form-grid"><div class="field"><label>دورة التسوية (بالأيام)</label><input type="number" name="settlement_cycle_days" min="1" max="365" value="${esc(settings.settlement_cycle_days??7)}" required></div><div class="field"><label>مدة استحقاق الدفع (بالأيام)</label><input type="number" name="payment_due_days" min="0" max="365" value="${esc(settings.payment_due_days??0)}" required></div><div class="field"><label>الحد الائتماني</label><input type="number" name="credit_limit_amount" min="0" step="0.01" value="${esc(settings.credit_limit_amount??0)}" required></div><label class="check-field"><input type="checkbox" name="allow_agent_credit" value="1" ${Number(settings.allow_agent_credit)===1?'checked':''}> السماح بالشراء الآجل للوكلاء المرتبطين بالشركة</label><div class="field wide"><label>ملاحظات مالية</label><textarea name="notes_ar" maxlength="500" rows="3">${esc(settings.notes_ar||'')}</textarea></div><div class="modal-actions wide"><button class="btn btn-primary" type="submit">حفظ الإعدادات</button></div></form></div></section><section class="panel" style="margin-top:18px"><div class="panel-head"><h3>الحركات المالية (${items.length})</h3><span class="muted">المدين = المبلغ الداخل إلى الحساب المسجل.</span></div><div class="panel-body"><div class="table-scroll"><table class="data-table"><thead><tr><th>التاريخ</th><th>الحساب</th><th>الحجز</th><th>مدين</th><th>دائن</th><th>البيان</th><th>بواسطة</th></tr></thead><tbody>${transactionRows}</tbody></table></div></div></section>`;
    $('#company-finance-filter')?.addEventListener('submit',event=>{event.preventDefault();const data=new FormData(event.currentTarget);const params=new URLSearchParams({company_id:String(data.get('company_id')||companyId),start_date:String(data.get('start_date')||''),end_date:String(data.get('end_date')||'')});history.replaceState(null,'',`${location.pathname}?${params}`);loadDashboardPage('company_finance');});
    $('#company-finance-settings')?.addEventListener('submit',async event=>{event.preventDefault();const data=new FormData(event.currentTarget);const body={settlement_cycle_days:Number(data.get('settlement_cycle_days')),payment_due_days:Number(data.get('payment_due_days')),credit_limit_amount:Number(data.get('credit_limit_amount')),allow_agent_credit:data.get('allow_agent_credit')==='1',notes_ar:String(data.get('notes_ar')||'')};try{await api(`admin/company-finance/settings${query}`,{method:'PUT',body:JSON.stringify(body)});showToast('تم حفظ إعدادات الشركة المالية.','success');}catch(error){showToast(error.message,'error');}});
  }

  const financeVoucherTypeLabel={receipt:'سند قبض',payment:'سند صرف'};
  const financeVoucherStatusLabel={draft:'مسودة',posted:'مُرحّل',cancelled:'ملغى'};
  const financePartyTypeLabel={agent:'وكيل',customer:'عميل',company:'شركة',other:'أخرى'};
  const financePaymentMethodLabel={cash:'نقدي',bank_transfer:'تحويل بنكي',wallet:'محفظة إلكترونية',card:'بطاقة',other:'أخرى'};
  const staffRoleCodes=['company_admin','booking_officer','accountant','support','driver'];

  async function dashboardCompanyFinanceOps(host){
    const isSuper=Boolean(state.user?.roles?.includes('super_admin'));
    const catalog=(await api('admin/catalog')).catalog||{};
    const companies=catalog.companies||[];
    const currencies=catalog.currencies||[];
    const requested=new URLSearchParams(location.search).get('company_id');
    const companyId=requested||String(state.user?.company_id||companies[0]?.id||'');
    if(!companyId){host.innerHTML=`${dashTitle('السندات والمصروفات','لا توجد شركة مرتبطة بالحساب.')}<section class="panel"><div class="panel-body">${empty('اربط الحساب بشركة أولًا لعرض العمليات المالية.')}</div></section>`;return;}
    const query=`?company_id=${encodeURIComponent(companyId)}`;
    const [accountsData,vouchersData,expensesData]=await Promise.all([api(`admin/company-finance/accounts${query}`),api(`admin/company-finance/vouchers${query}`),api(`admin/company-finance/expenses${query}`)]);
    const accounts=accountsData.items||[]; const vouchers=vouchersData.items||[]; const expenses=expensesData.items||[];
    const perms=state.user?.permissions||[];
    const canWrite=isSuper||perms.includes('manage_company_finance')||perms.includes('manage_payments');
    const companySelect=isSuper?`<select name="company_id" aria-label="الشركة">${companies.map(item=>`<option value="${item.id}" ${String(item.id)===String(companyId)?'selected':''}>${esc(item.trade_name)}</option>`).join('')}</select>`:`<input type="text" value="الشركة المرتبطة بالحساب" disabled>`;
    const accountCards=accounts.length?accounts.map(item=>`<article class="finance-account-card"><span>${esc(item.name_ar)}</span><strong>${money(item.current_balance,item.currency_symbol)}</strong><small>${esc(item.currency_code)} · ${esc(item.account_code)}</small></article>`).join(''):`<article class="finance-account-card"><span>الحسابات</span><strong>0</strong><small>لا توجد حسابات مالية مسجلة بعد.</small></article>`;
    const voucherRows=vouchers.length?vouchers.map(item=>`<tr><td dir="ltr">${esc(item.voucher_number)}</td><td>${esc(financeVoucherTypeLabel[item.voucher_type]||item.voucher_type)}</td><td>${esc(item.party_name||financePartyTypeLabel[item.party_type]||'—')}</td><td>${money(item.amount,item.currency_symbol)}</td><td>${esc(financePaymentMethodLabel[item.payment_method]||item.payment_method||'—')}</td><td>${esc(item.account_name||'—')}</td><td><span class="status ${item.status==='posted'?'active':item.status==='cancelled'?'cancelled':'pending'}">${esc(financeVoucherStatusLabel[item.status]||item.status)}</span></td><td>${esc(dateTime(item.created_at))}</td><td>${canWrite&&item.status==='posted'?`<button class="btn btn-danger-outline btn-sm" data-voucher-cancel="${item.id}">إلغاء</button>`:'—'}</td></tr>`).join(''):`<tr><td colspan="9">${empty('لا توجد سندات بعد.')}</td></tr>`;
    const expenseRows=expenses.length?expenses.map(item=>`<tr><td>${esc(item.expense_date)}</td><td>${esc(item.category_ar)}</td><td>${esc(item.description_ar||'—')}</td><td>${money(item.amount,item.currency_symbol)}</td><td>${esc(item.currency_code)}</td><td>${esc(item.created_by||'—')}</td><td><span class="status ${item.status==='reversed'?'cancelled':'active'}">${item.status==='reversed'?'معكوس':'مُرحّل'}</span></td><td>${canWrite&&item.status!=='reversed'?`<button class="btn btn-danger-outline btn-sm" data-expense-cancel="${item.id}">إلغاء</button>`:'—'}</td></tr>`).join(''):`<tr><td colspan="8">${empty('لا توجد مصروفات مسجلة.')}</td></tr>`;
    host.innerHTML=`${dashTitle('السندات والمصروفات','سندات القبض والصرف والمصروفات التشغيلية للشركة مع ترحيل آلي على الحسابات.')}<section class="panel"><div class="panel-body"><form id="finance-ops-filter" class="form-grid"><div class="field"><label>الشركة</label>${companySelect}</div><div class="field"><label>&nbsp;</label><button class="btn btn-outline" type="submit">تحديث البيانات</button></div></form></div></section><section class="finance-account-grid">${accountCards}</section><section class="panel" style="margin-top:18px"><div class="panel-head"><div><h3>السندات (${vouchers.length})</h3><span class="muted">سندات القبض تزيد رصيد الحساب وسندات الصرف تخفضه، مع عكس الحركة عند الإلغاء.</span></div>${canWrite?'<button class="btn btn-primary btn-sm" type="button" data-voucher-add>＋ سند مالي</button>':''}</div><div class="panel-body"><div class="table-scroll"><table class="data-table"><thead><tr><th>الرقم</th><th>النوع</th><th>الطرف</th><th>المبلغ</th><th>طريقة الدفع</th><th>الحساب</th><th>الحالة</th><th>التاريخ</th><th>إجراء</th></tr></thead><tbody>${voucherRows}</tbody></table></div></div></section><section class="panel" style="margin-top:18px"><div class="panel-head"><div><h3>المصروفات (${expenses.length})</h3><span class="muted">مصروفات تشغيلية مسجلة على الشركة.</span></div>${canWrite?'<button class="btn btn-primary btn-sm" type="button" data-expense-add>＋ مصروف</button>':''}</div><div class="panel-body"><div class="table-scroll"><table class="data-table"><thead><tr><th>التاريخ</th><th>التصنيف</th><th>الوصف</th><th>المبلغ</th><th>العملة</th><th>بواسطة</th><th>الحالة</th><th>إجراء</th></tr></thead><tbody>${expenseRows}</tbody></table></div></div></section>`;
    $('#finance-ops-filter',host)?.addEventListener('submit',event=>{event.preventDefault();const next=String(new FormData(event.currentTarget).get('company_id')||companyId);history.replaceState(null,'',`${location.pathname}?company_id=${encodeURIComponent(next)}`);loadDashboardPage('company_finance_ops');});
    $('[data-voucher-add]',host)?.addEventListener('click',()=>companyVoucherDialog(companyId,currencies,accounts,host));
    $('[data-expense-add]',host)?.addEventListener('click',()=>companyExpenseDialog(companyId,currencies,accounts,host));
    $$('[data-expense-cancel]',host).forEach(button=>button.addEventListener('click',async()=>{if(!(await confirmDialog('سيتم إلغاء المصروف وعكس قيده المحاسبي. هل تريد المتابعة؟','إلغاء المصروف')))return;try{await api(`admin/company-finance/expenses/${button.dataset.expenseCancel}/cancel`,{method:'POST',body:'{}'});showToast('تم إلغاء المصروف وعكس قيده.','success');dashboardCompanyFinanceOps(host);}catch(error){showToast(error.message,'error');}}));
    $$('[data-voucher-cancel]',host).forEach(button=>button.addEventListener('click',async()=>{if(!(await confirmDialog('سيتم إلغاء السند وعكس حركته المالية. هل تريد المتابعة؟','إلغاء السند')))return;try{await api(`admin/company-finance/vouchers/${button.dataset.voucherCancel}/cancel`,{method:'POST',body:'{}'});showToast('تم إلغاء السند وعكس حركته.','success');dashboardCompanyFinanceOps(host);}catch(error){showToast(error.message,'error');}}));
  }

  async function dashboardAccounting(host){
    const isSuper=Boolean(state.user?.roles?.includes('super_admin'));
    const catalog=(await api('admin/catalog')).catalog||{};
    const companies=catalog.companies||[];
    const requested=new URLSearchParams(location.search).get('company_id');
    const companyId=requested||String(state.user?.company_id||companies[0]?.id||'');
    const companySelect=isSuper?`<select name="company_id" aria-label="الشركة">${companies.map(item=>`<option value="${item.id}" ${String(item.id)===String(companyId)?'selected':''}>${esc(item.trade_name)}</option>`).join('')}</select>`:`<input type="text" value="الشركة المرتبطة بالحساب" disabled>`;
    const filter=`<section class="panel"><div class="panel-body"><form id="accounting-filter" class="form-grid"><div class="field"><label>الشركة</label>${companySelect}</div><div class="field"><label>&nbsp;</label><button class="btn btn-outline" type="submit">تحديث البيانات</button></div></form></div></section>`;
    if(!companyId){host.innerHTML=`${dashTitle('المحاسبة المتكاملة','لا توجد شركة مرتبطة بالحساب.')}${filter}<section class="panel"><div class="panel-body">${empty('اربط الحساب بشركة أولًا لعرض الدفاتر المحاسبية.')}</div></section>`;return;}
    const query=`?company_id=${encodeURIComponent(companyId)}`;
    const [trialBalance,integrity]=await Promise.all([api(`admin/company-finance/trial-balance${query}`),api('admin/company-finance/integrity')]);
    const items=trialBalance.items||[]; const totals=trialBalance.totals||{};
    const rows=items.length?items.map(item=>`<tr><td dir="ltr">${esc(item.account_code)}</td><td>${esc(item.name_ar)}</td><td>${esc(item.account_type||'—')}</td><td>${money(item.total_debit)}</td><td>${money(item.total_credit)}</td><td>${money(item.net_movement)}</td><td>${money(item.current_balance)}</td></tr>`).join(''):`<tr><td colspan="7">${empty('لا توجد حسابات مالية مسجلة بعد.')}</td></tr>`;
    const severityText={ok:'سليم',warning:'تحذير',critical:'خطر'};
    const severityTone={ok:'active',warning:'pending',critical:'cancelled'};
    const integrityRows=(integrity||[]).length?integrity.map(item=>`<tr><td dir="ltr">${esc(item.issue_code)}</td><td>${esc(item.issue_title)}</td><td>${esc(item.metric)}</td><td><span class="status ${severityTone[item.severity]||'pending'}">${esc(severityText[item.severity]||item.severity)}</span></td></tr>`).join(''):`<tr><td colspan="4">${empty('لا توجد بيانات فحص.')}</td></tr>`;
    const balanceBanner=totals.balanced?'<span class="status active">الدفاتر متوازنة ✓</span>':`<span class="status cancelled">اختلال في التوازن: ${money(totals.difference)}</span>`;
    const legacyNote=totals.balanced?'':`<section class="panel" style="margin-top:18px"><div class="panel-body"><span class="muted"><b>ملاحظة:</b> الفرق ناتج عن قيود تاريخية أحادية الطرف في دفتر الحسابات سُجّلت قبل تفعيل القيد المزدوج (جانب مدين بلا مقابل دائن). القيود الجديدة للمصروفات والعكس تُسجّل بقيد مزدوج متوازن؛ لمعالجة الفرق التاريخي تُضاف التسوية عبر «سلامة القيود» أدناه.</span></div></section>`;
    host.innerHTML=`${dashTitle('المحاسبة المتكاملة','ميزان المراجعة وفحص سلامة القيود بنظام القيد المزدوج (مدين/دائن).')}${filter}<section class="finance-account-grid"><article class="finance-account-card"><span>إجمالي المدين</span><strong>${money(totals.debit)}</strong><small>مجموع الحركات المدينة</small></article><article class="finance-account-card"><span>إجمالي الدائن</span><strong>${money(totals.credit)}</strong><small>مجموع الحركات الدائنة</small></article><article class="finance-account-card"><span>الفرق</span><strong>${money(totals.difference)}</strong><small>${totals.balanced?'متوازن':'يتطلب مراجعة'}</small></article></section>${legacyNote}<section class="panel" style="margin-top:18px"><div class="panel-head"><div><h3>ميزان المراجعة (${items.length})</h3><span class="muted">أرصدة الحسابات وإجمالياتها — ${balanceBanner}</span></div></div><div class="panel-body"><div class="table-scroll"><table class="data-table"><thead><tr><th>الرمز</th><th>الحساب</th><th>النوع</th><th>مدين</th><th>دائن</th><th>صافي الحركة</th><th>الرصيد</th></tr></thead><tbody>${rows}</tbody></table></div></div></section><section class="panel" style="margin-top:18px"><div class="panel-head"><div><h3>سلامة القيود المحاسبية</h3><span class="muted">فحص آلي لاكتشاف الاختلالات في دفتر الحسابات.</span></div></div><div class="panel-body"><div class="table-scroll"><table class="data-table"><thead><tr><th>الرمز</th><th>البند</th><th>القيمة</th><th>الحالة</th></tr></thead><tbody>${integrityRows}</tbody></table></div></div></section>`;
    $('#accounting-filter',host)?.addEventListener('submit',event=>{event.preventDefault();const next=String(new FormData(event.currentTarget).get('company_id')||companyId);history.replaceState(null,'',`${location.pathname}?company_id=${encodeURIComponent(next)}`);loadDashboardPage('accounting');});
  }

  function companyVoucherDialog(companyId,currencies,accounts,host){
    const currencyOptions=currencies.map(item=>`<option value="${item.id}">${esc(item.code)} — ${esc(item.name_ar)}</option>`).join('');
    const accountOptions=`<option value="">بدون ترحيل على حساب</option>${accounts.map(item=>`<option value="${item.id}">${esc(item.name_ar)} (${esc(item.currency_code)})</option>`).join('')}`;
    const layer=modal(`<h3>إنشاء سند مالي</h3><p class="muted">يُسجّل السند فورًا كمُرحّل، ويؤثر على رصيد الحساب عند اختيار حساب.</p><form id="finance-voucher-form" class="form-grid"><div class="field"><label>نوع السند</label><select name="voucher_type" required><option value="receipt">سند قبض</option><option value="payment">سند صرف</option></select></div><div class="field"><label>العملة</label><select name="currency_id" required>${currencyOptions}</select></div><div class="field"><label>المبلغ</label><input name="amount" type="number" min="0.01" step="0.01" required></div><div class="field"><label>طريقة الدفع</label><select name="payment_method"><option value="cash">نقدي</option><option value="bank_transfer">تحويل بنكي</option><option value="wallet">محفظة إلكترونية</option><option value="card">بطاقة</option><option value="other">أخرى</option></select></div><div class="field"><label>نوع الطرف</label><select name="party_type"><option value="other">أخرى</option><option value="customer">عميل</option><option value="agent">وكيل</option><option value="company">شركة</option></select></div><div class="field"><label>اسم الطرف</label><input name="party_name" maxlength="180"></div><div class="field wide"><label>الحساب المُرحّل إليه</label><select name="account_id">${accountOptions}</select><small class="muted">عند تحديد حساب سيُسجّل الأثر المالي تلقائيًا على رصيده.</small></div><div class="field wide"><label>البيان</label><textarea name="description_ar" rows="2" maxlength="500"></textarea></div><div class="modal-actions wide"><button class="btn btn-primary" type="submit">حفظ السند</button><button class="btn btn-outline" type="button" data-modal-close>إلغاء</button></div></form>`,'finance-voucher-dialog');
    $('[data-modal-close]',layer)?.addEventListener('click',closeModal);
    $('#finance-voucher-form',layer)?.addEventListener('submit',async event=>{event.preventDefault();const body=Object.fromEntries(new FormData(event.currentTarget));body.company_id=Number(companyId);try{await api('admin/company-finance/vouchers',{method:'POST',body:JSON.stringify(body)});closeModal();showToast('تم إنشاء السند وترحيله على الحساب.','success');dashboardCompanyFinanceOps(host);}catch(error){showToast(error.message,'error');}});
  }

  function companyExpenseDialog(companyId,currencies,accounts=[],host){
    const currencyOptions=currencies.map(item=>`<option value="${item.id}">${esc(item.code)} — ${esc(item.name_ar)}</option>`).join('');
    const accountOptions=`<option value="">النقدية الافتراضية (الصندوق)</option>${accounts.map(item=>`<option value="${item.id}">${esc(item.name_ar)} (${esc(item.currency_code)})</option>`).join('')}`;
    const today=new Date().toISOString().slice(0,10);
    const layer=modal(`<h3>تسجيل مصروف</h3><p class="muted">يُرحّل المصروف بقيد مزدوج (مصروف مدين / النقدية دائنة) على دفتر الحسابات.</p><form id="finance-expense-form" class="form-grid"><div class="field"><label>التصنيف</label><input name="category_ar" maxlength="160" required></div><div class="field"><label>العملة</label><select name="currency_id" required>${currencyOptions}</select></div><div class="field"><label>المبلغ</label><input name="amount" type="number" min="0.01" step="0.01" required></div><div class="field"><label>التاريخ</label><input name="expense_date" type="date" value="${today}" required></div><div class="field wide"><label>حساب الدفع (اختياري)</label><select name="account_id">${accountOptions}</select><small class="muted">عند تركه فارغًا يُستخدم حساب النقدية الافتراضي.</small></div><div class="field wide"><label>الوصف</label><textarea name="description_ar" rows="2" maxlength="500"></textarea></div><div class="modal-actions wide"><button class="btn btn-primary" type="submit">حفظ المصروف</button><button class="btn btn-outline" type="button" data-modal-close>إلغاء</button></div></form>`,'finance-expense-dialog');
    $('[data-modal-close]',layer)?.addEventListener('click',closeModal);
    $('#finance-expense-form',layer)?.addEventListener('submit',async event=>{event.preventDefault();const body=Object.fromEntries(new FormData(event.currentTarget));body.company_id=Number(companyId);try{await api('admin/company-finance/expenses',{method:'POST',body:JSON.stringify(body)});closeModal();showToast('تم تسجيل المصروف.','success');dashboardCompanyFinanceOps(host);}catch(error){showToast(error.message,'error');}});
  }

  async function dashboardCompanyStaff(host){
    const isSuper=Boolean(state.user?.roles?.includes('super_admin'));
    const catalog=(await api('admin/catalog')).catalog||{};
    const companies=catalog.companies||[];
    const requested=new URLSearchParams(location.search).get('company_id');
    const companyId=requested||String(state.user?.company_id||companies[0]?.id||'');
    if(!companyId){host.innerHTML=`${dashTitle('موظفو الشركة','لا توجد شركة مرتبطة بالحساب.')}<section class="panel"><div class="panel-body">${empty('اربط الحساب بشركة أولًا لإدارة الموظفين.')}</div></section>`;return;}
    const query=new URLSearchParams({company_id:companyId});
    const {items}=await api(`admin/company-staff?${query}`);
    const statusText=(value)=>value==='suspended'?'موقوف':value==='pending'?'معلّق':'نشط';
    const statusTone=(value)=>value==='active'?'active':value==='pending'?'pending':'inactive';
    const companySelect=isSuper?`<select name="company_id" aria-label="الشركة">${companies.map(item=>`<option value="${item.id}" ${String(item.id)===String(companyId)?'selected':''}>${esc(item.trade_name)}</option>`).join('')}</select>`:`<input type="text" value="الشركة المرتبطة بالحساب" disabled>`;
    const rows=items.length?items.map(item=>`<tr><td><div class="user-list-identity"><span class="user-list-avatar">${esc(String(item.full_name||'م').trim().slice(0,1))}</span><div><b>${esc(item.full_name)}</b><small>${esc(item.employee_code||item.username||'موظف')}</small></div></div></td><td dir="ltr">${esc(item.email||'—')}</td><td dir="ltr">${esc(item.phone||'—')}</td><td>${esc(item.role_names||'—')}</td><td><span class="status ${statusTone(item.status)}">${statusText(item.status)}</span></td><td><div class="table-actions"><button class="btn btn-outline btn-sm" data-staff-edit="${item.id}">تعديل</button><button class="btn btn-outline btn-sm" data-staff-role="${item.id}">الدور</button><button class="btn btn-outline btn-sm" data-staff-status="${item.id}">الحالة</button><button class="btn btn-danger-outline btn-sm" data-staff-delete="${item.id}">حذف</button></div></td></tr>`).join(''):`<tr><td colspan="6">${empty('لا يوجد موظفون في هذه الشركة بعد.')}</td></tr>`;
    host.innerHTML=`${dashTitle('موظفو الشركة','إدارة حسابات الموظفين وأدوارهم التشغيلية داخل نطاق الشركة فقط.','<button class="btn btn-primary" type="button" data-staff-add>＋ إضافة موظف</button>')}<section class="panel"><div class="panel-body"><form id="staff-filter" class="form-grid"><div class="field"><label>الشركة</label>${companySelect}</div><div class="field"><label>&nbsp;</label><button class="btn btn-outline" type="submit">عرض الموظفين</button></div></form></div></section><section class="panel" style="margin-top:18px"><div class="panel-head"><div><h3>قائمة الموظفين (${items.length})</h3><span class="muted">لا يمكن إدارة موظفي شركة خارج نطاق صلاحياتك.</span></div></div><div class="panel-body"><div class="table-scroll"><table class="data-table"><thead><tr><th>الموظف</th><th>البريد</th><th>الهاتف</th><th>الأدوار</th><th>الحالة</th><th>الإجراءات</th></tr></thead><tbody>${rows}</tbody></table></div></div></section>`;
    $('#staff-filter',host)?.addEventListener('submit',event=>{event.preventDefault();const next=String(new FormData(event.currentTarget).get('company_id')||companyId);history.replaceState(null,'',`${location.pathname}?company_id=${encodeURIComponent(next)}`);loadDashboardPage('company_staff');});
    const find=(id)=>items.find(item=>Number(item.id)===Number(id));
    $('[data-staff-add]',host)?.addEventListener('click',()=>companyStaffDialog(catalog,companyId,host,null));
    $$('[data-staff-edit]',host).forEach(button=>button.addEventListener('click',()=>{const item=find(button.dataset.staffEdit);if(item)companyStaffDialog(catalog,companyId,host,item);}));
    $$('[data-staff-role]',host).forEach(button=>button.addEventListener('click',()=>{const item=find(button.dataset.staffRole);if(item)companyStaffRoleDialog(catalog,companyId,item,host);}));
    $$('[data-staff-status]',host).forEach(button=>button.addEventListener('click',()=>{const item=find(button.dataset.staffStatus);if(item)companyStaffStatusDialog(item,host);}));
    $$('[data-staff-delete]',host).forEach(button=>button.addEventListener('click',async()=>{const item=find(button.dataset.staffDelete);if(!item)return;if(!(await confirmDialog(`سيتم حذف حساب الموظف «${item.full_name}» نهائيًا.`,'حذف موظف')))return;try{await api(`admin/users/${item.id}`,{method:'DELETE'});showToast('تم حذف الموظف.','success');dashboardCompanyStaff(host);}catch(error){showToast(error.message,'error');}}));
  }

  function companyStaffDialog(catalog,companyId,host,existing){
    const isEdit=Boolean(existing);
    const roles=(catalog.roles||[]).filter(role=>staffRoleCodes.includes(role.code));
    const currentRoles=isEdit?String(existing.role_codes||'').split(',').map(code=>code.trim()).filter(Boolean):[];
    const roleOptions=roles.map(role=>`<option value="${esc(role.code)}" ${currentRoles.includes(role.code)?'selected':''}>${esc(roleLabel(role))}</option>`).join('');
    const statusOptions=isEdit?['active','suspended','pending']:['active','suspended'];
    const layer=modal(`<h3>${isEdit?'تعديل موظف':'إضافة موظف'}</h3><p class="muted">${isEdit?`الموظف: <b>${esc(existing.full_name||'')}</b>`:'سيتم ربط الحساب بالشركة المحددة تلقائيًا.'}</p><form id="staff-form" class="form-grid"><div class="field"><label>الاسم الكامل</label><input name="full_name" minlength="3" maxlength="180" value="${esc(isEdit?existing.full_name:'')}" required></div><div class="field"><label>اسم المستخدم</label><input name="username" dir="ltr" pattern="[a-z0-9_.-]{3,80}" value="${esc(isEdit?existing.username:'')}" required></div><div class="field"><label>البريد الإلكتروني</label><input name="email" type="email" dir="ltr" value="${esc(isEdit?existing.email:'')}" required></div><div class="field"><label>الهاتف (اختياري)</label><input name="phone" dir="ltr" value="${esc(isEdit?existing.phone:'')}"></div>${isEdit?'':`<div class="field"><label>الدور</label><select name="role_code" required>${roleOptions}</select></div>`}<div class="field"><label>كلمة المرور ${isEdit?'(اتركها فارغة لعدم التغيير)':''}</label><input name="password" type="password" ${isEdit?'':'required'} autocomplete="new-password"></div><div class="field"><label>تأكيد كلمة المرور</label><input name="password_confirmation" type="password" ${isEdit?'':'required'} autocomplete="new-password"></div><div class="field"><label>الحالة</label><select name="status">${statusOptions.map(value=>`<option value="${value}" ${isEdit&&String(existing.status)===value?'selected':(!isEdit&&value==='active'?'selected':'')}>${({active:'نشط',suspended:'موقوف',pending:'معلّق'})[value]}</option>`).join('')}</select></div><div class="modal-actions wide"><button class="btn btn-primary" type="submit">${isEdit?'حفظ التعديلات':'إنشاء الموظف'}</button><button class="btn btn-outline" type="button" data-modal-close>إلغاء</button></div></form>`,'staff-dialog');
    $('[data-modal-close]',layer)?.addEventListener('click',closeModal);
    $('#staff-form',layer)?.addEventListener('submit',async event=>{event.preventDefault();const form=event.currentTarget;const body=Object.fromEntries(new FormData(form));body.company_id=Number(companyId);if(body.password!==body.password_confirmation){showToast('كلمتا المرور غير متطابقتين.','error');return;}if(isEdit&&!body.password){delete body.password;delete body.password_confirmation;}try{if(isEdit){await api(`admin/users/${existing.id}`,{method:'PUT',body:JSON.stringify(body)});}else{await api('admin/users',{method:'POST',body:JSON.stringify(body)});}closeModal();showToast(isEdit?'تم حفظ بيانات الموظف.':'تم إنشاء الموظف.','success');dashboardCompanyStaff(host);}catch(error){showToast(error.message,'error');}});
  }

  function companyStaffRoleDialog(catalog,companyId,item,host){
    const roles=(catalog.roles||[]).filter(role=>staffRoleCodes.includes(role.code));
    const layer=modal(`<h3>تعيين دور الموظف</h3><p class="muted">الموظف: <b>${esc(item.full_name)}</b></p><form id="staff-role-form" class="form-grid"><div class="field"><label>الدور</label><select name="role_id" required>${roles.map(role=>`<option value="${role.id}">${esc(roleLabel(role))}</option>`).join('')}</select></div><div class="modal-actions"><button class="btn btn-primary" type="submit">حفظ الدور</button><button class="btn btn-outline" type="button" data-modal-close>إلغاء</button></div></form>`,'staff-role-dialog');
    $('[data-modal-close]',layer)?.addEventListener('click',closeModal);
    $('#staff-role-form',layer)?.addEventListener('submit',async event=>{event.preventDefault();const body=Object.fromEntries(new FormData(event.currentTarget));body.company_id=Number(companyId);try{await api(`admin/users/${item.id}/roles`,{method:'POST',body:JSON.stringify(body)});closeModal();showToast('تم تعيين دور الموظف.','success');dashboardCompanyStaff(host);}catch(error){showToast(error.message,'error');}});
  }

  function companyStaffStatusDialog(item,host){
    const layer=modal(`<h3>تغيير حالة الموظف</h3><p class="muted"><b>${esc(item.full_name)}</b> — ${esc(item.email||'')}</p><form id="staff-status-form"><div class="field"><label>الحالة</label><select name="status">${['active','suspended','pending'].map(value=>`<option value="${value}"${String(item.status||'active')===value?' selected':''}>${({active:'نشط',suspended:'موقوف',pending:'معلّق'})[value]}</option>`).join('')}</select></div><div class="modal-actions"><button class="btn btn-primary" type="submit">حفظ الحالة</button><button class="btn btn-outline" type="button" data-modal-close>إلغاء</button></div></form>`,'staff-status-dialog');
    $('[data-modal-close]',layer)?.addEventListener('click',closeModal);
    $('#staff-status-form',layer)?.addEventListener('submit',async event=>{event.preventDefault();const body=Object.fromEntries(new FormData(event.currentTarget));try{await api(`admin/users/${item.id}/status`,{method:'PUT',body:JSON.stringify(body)});closeModal();showToast('تم تحديث حالة الموظف.','success');dashboardCompanyStaff(host);}catch(error){showToast(error.message,'error');}});
  }

  async function dashboardAuditLog(host){
    const isSuper=Boolean(state.user?.roles?.includes('super_admin'));
    const catalog=(await api('admin/catalog')).catalog||{};
    const companies=catalog.companies||[];
    const params=new URLSearchParams(location.search);
    const filters={company_id:params.get('company_id')||'',action:params.get('action')||'',entity_type:params.get('entity_type')||'',date_from:params.get('date_from')||'',date_to:params.get('date_to')||''};
    const query=new URLSearchParams(Object.entries(filters).filter(([,value])=>value));
    const data=await api(`admin/audit-logs${query.toString()?`?${query}`:''}`);
    const items=data.items||[]; const entityTypes=data.entity_types||[];
    const companyName=(id)=>{const found=companies.find(company=>String(company.id)===String(id));return found?found.trade_name:(id?`شركة #${id}`:'—');};
    const rows=items.length?items.map(item=>`<tr><td>${esc(dateTime(item.created_at))}</td><td>${esc(item.actor_name||'النظام')}</td>${isSuper?`<td>${esc(companyName(item.company_id))}</td>`:''}<td dir="ltr">${esc(item.action)}</td><td>${esc(item.entity_type||'—')}</td><td dir="ltr">${esc(item.entity_id||'—')}</td><td dir="ltr">${esc(item.ip_address||'—')}</td><td><button class="btn btn-outline btn-sm" data-audit-detail="${item.id}">التفاصيل</button></td></tr>`).join(''):`<tr><td colspan="${isSuper?8:7}">${empty('لا توجد سجلات مطابقة.')}</td></tr>`;
    const companyField=isSuper?`<div class="field"><label>الشركة</label><select name="company_id"><option value="">كل الشركات</option>${companies.map(company=>`<option value="${company.id}" ${String(filters.company_id)===String(company.id)?'selected':''}>${esc(company.trade_name)}</option>`).join('')}</select></div>`:'';
    host.innerHTML=`${dashTitle('سجل التدقيق','كل عمليات الإدارة المسجلة مع القيم قبل وبعد التعديل، مقيدة بنطاق الشركة.')}<section class="panel" style="margin-bottom:18px"><div class="panel-body"><form id="audit-filter" class="form-grid">${companyField}<div class="field"><label>الإجراء</label><input name="action" value="${esc(filters.action)}" placeholder="مثال: admin_user_updated"></div><div class="field"><label>نوع الكيان</label><select name="entity_type"><option value="">كل الأنواع</option>${entityTypes.map(type=>`<option value="${esc(type)}" ${filters.entity_type===type?'selected':''}>${esc(type)}</option>`).join('')}</select></div><div class="field"><label>من تاريخ</label><input type="date" name="date_from" value="${esc(filters.date_from)}"></div><div class="field"><label>إلى تاريخ</label><input type="date" name="date_to" value="${esc(filters.date_to)}"></div><div class="field"><label>&nbsp;</label><button class="btn btn-primary" type="submit">تطبيق الفلترة</button></div></form></div></section><section class="panel"><div class="panel-head"><h3>السجلات (${items.length})</h3><span class="muted">تُعرض آخر 500 عملية مطابقة.</span></div><div class="panel-body"><div class="table-scroll"><table class="data-table"><thead><tr><th>التاريخ</th><th>المستخدم</th>${isSuper?'<th>الشركة</th>':''}<th>الإجراء</th><th>الكيان</th><th>المعرّف</th><th>IP</th><th></th></tr></thead><tbody>${rows}</tbody></table></div></div></section>`;
    $('#audit-filter',host)?.addEventListener('submit',event=>{event.preventDefault();const data=new FormData(event.currentTarget);const next=new URLSearchParams();['company_id','action','entity_type','date_from','date_to'].forEach(key=>{const value=String(data.get(key)||'').trim();if(value)next.set(key,value);});history.replaceState(null,'',`${location.pathname}${next.toString()?`?${next}`:''}`);loadDashboardPage('audit_log');});
    $$('[data-audit-detail]',host).forEach(button=>button.addEventListener('click',()=>{const item=items.find(entry=>String(entry.id)===String(button.dataset.auditDetail));if(item)showAuditDetail(item);}));
  }

  function showAuditDetail(item){
    const pretty=(value)=>{if(value==null||value==='')return '—';try{return JSON.stringify(typeof value==='string'?JSON.parse(value):value,null,2);}catch{return String(value);}};
    const layer=modal(`<h3>تفاصيل السجل #${esc(item.id)}</h3><div class="form-grid"><div class="field"><label>الإجراء</label><input dir="ltr" value="${esc(item.action||'')}" disabled></div><div class="field"><label>نوع الكيان</label><input dir="ltr" value="${esc(item.entity_type||'—')}" disabled></div><div class="field"><label>المعرّف</label><input dir="ltr" value="${esc(item.entity_id||'—')}" disabled></div><div class="field"><label>التاريخ</label><input value="${esc(dateTime(item.created_at))}" disabled></div><div class="field wide"><label>القيم قبل التعديل</label><pre dir="ltr" class="audit-values">${esc(pretty(item.old_values))}</pre></div><div class="field wide"><label>القيم بعد التعديل</label><pre dir="ltr" class="audit-values">${esc(pretty(item.new_values))}</pre></div></div><div class="modal-actions"><button class="btn btn-outline" type="button" data-modal-close>إغلاق</button></div>`,'audit-detail-dialog');
    $('[data-modal-close]',layer)?.addEventListener('click',closeModal);
  }

  async function dashboardAgentTransactions(host){
    const {agents}=await api('admin/people'); const requested=new URLSearchParams(location.search).get('agent_id'); const agentId=requested&&agents.some(item=>String(item.id)===String(requested))?requested:String(agents[0]?.id||'');
    const options=(agents||[]).map(item=>`<option value="${item.id}" ${String(item.id)===String(agentId)?'selected':''}>${esc(item.full_name)} — ${esc(item.company_name)}</option>`).join('');
    let items=[]; if(agentId){items=(await api(`admin/agents/${agentId}/transactions`)).items||[];}
    host.innerHTML=`${dashTitle('كشف حساب الوكيل','عرض الحركات المالية للوكيل بالعربية وبالتفصيل: الحجز، المسافر، الرحلة، فارق تعديل الرحلة، العمولة، والرصيد.')}<section class="panel"><div class="panel-head"><h3>حساب الوكيل</h3></div><div class="panel-body"><form id="agent-transactions-filter" class="form-grid"><div class="field"><label>الوكيل</label><select name="agent_id" required>${options||'<option value="">لا يوجد وكلاء</option>'}</select></div><div class="field"><label>&nbsp;</label><button class="btn btn-outline" type="submit">عرض الكشف</button></div></form></div></section><section class="panel" style="margin-top:18px"><div class="panel-head"><h3>الحركات المالية (${items.length})</h3></div><div class="panel-body">${items.length?walletTransactionsTable(items):empty('لا توجد حركات مالية لهذا الوكيل.')}</div></section>`;
    $('#agent-transactions-filter',host)?.addEventListener('submit',(event)=>{event.preventDefault();const id=new FormData(event.currentTarget).get('agent_id');location.href=`agent-transactions.php?agent_id=${encodeURIComponent(id)}`;});
  }

  async function dashboardAgentCredit(host){
    const {agents}=await api('admin/people'); const {catalog}=await api('admin/catalog'); const currencies=catalog.currencies||[];
    const agentOptions=(agents||[]).map(item=>`<option value="${item.id}">${esc(item.full_name)} — ${esc(item.company_name)}</option>`).join(''); const currencyOptions=currencies.map(item=>`<option value="${item.id}">${esc(item.code)} — ${esc(item.name_ar)}</option>`).join('');
    const defaultAgentId=String(agents?.[0]?.id||'');
    host.innerHTML=`${dashTitle('شحن رصيد الوكيل','كل عملية شحن تُسجل كحركة مالية دائمة. لا تُعدَّل الحركات المُرحّلة ولا تُحذف؛ عند تصحيح شحن سابق تُسجَّل حركة عكسية موثّقة مرتبطة بالأصل ثم حركة شحن جديدة بالمبلغ المصحَّح مع إعادة تسوية الرصيد تلقائيًا.')}<section class="panel"><div class="panel-head"><h3>عملية شحن مستقلة</h3></div><div class="panel-body"><form id="agent-credit-page-form" class="form-grid"><div class="field"><label>الوكيل</label><select name="agent_id" id="agent-credit-agent" required>${agentOptions||'<option value="">لا يوجد وكلاء</option>'}</select></div><div class="field"><label>العملة</label><select name="currency_id" required>${currencyOptions}</select></div><div class="field"><label>المبلغ</label><input name="amount" type="number" min="0.01" step="0.01" required></div><div class="field wide"><label>سبب الشحن</label><input name="reason" placeholder="تحويل أو تسوية مالية" maxlength="500" required></div><div class="field"><label>&nbsp;</label><button class="btn btn-primary" type="submit" ${agents?.length?'':'disabled'}>تسجيل عملية الشحن</button></div></form></div></section><section class="panel" style="margin-top:18px"><div class="panel-head"><h3>سجل الشحن السابق</h3><span class="muted" id="agent-credit-count"></span></div><div class="panel-body"><div id="agent-credit-list"></div></div></section>`;
    const loadCredits=async(agentId)=>{
      const list=$('#agent-credit-list',host); const counter=$('#agent-credit-count',host); if(!list)return;
      if(!agentId){list.innerHTML=empty('اختر وكيلًا لعرض سجل الشحن.');if(counter)counter.textContent='';return;}
      list.innerHTML=empty('جارٍ تحميل سجل الشحن…');
      let items=[]; try{items=(await api(`admin/agents/${agentId}/credits`)).items||[];}catch(error){list.innerHTML=empty(error.message);return;}
      if(counter)counter.textContent=`${items.length} عملية شحن`;
      if(!items.length){list.innerHTML=empty('لا توجد عمليات شحن سابقة لهذا الوكيل.');return;}
      const rows=items.map(item=>`<tr><td>${dateTime(item.created_at)}</td><td>${esc(item.currency_code)}</td><td>${money(item.credit_amount,item.currency_symbol)}</td><td>${money(item.balance_before,item.currency_symbol)}</td><td>${money(item.balance_after,item.currency_symbol)}</td><td>${esc(item.reason||'—')}</td><td>${esc(item.performed_by||'—')}</td><td><div style="display:flex;gap:6px"><button class="btn btn-outline btn-sm" type="button" data-credit-edit="${item.id}">تصحيح</button><button class="btn btn-danger-outline btn-sm" type="button" data-credit-delete="${item.id}">عكس</button></div></td></tr>`).join('');
      list.innerHTML=`<div class="table-scroll"><table class="data-table"><thead><tr><th>التاريخ</th><th>العملة</th><th>المبلغ</th><th>الرصيد قبل</th><th>الرصيد بعد</th><th>السبب</th><th>بواسطة</th><th>إجراء</th></tr></thead><tbody>${rows}</tbody></table></div>`;
      $$('[data-credit-edit]',list).forEach(btn=>btn.addEventListener('click',()=>editAgentCredit(agentId,items.find(row=>String(row.id)===btn.dataset.creditEdit),()=>loadCredits(agentId))));
      $$('[data-credit-delete]',list).forEach(btn=>btn.addEventListener('click',()=>deleteAgentCredit(agentId,btn.dataset.creditDelete,()=>loadCredits(agentId))));
    };
    $('#agent-credit-agent',host)?.addEventListener('change',(event)=>loadCredits(event.currentTarget.value));
    $('#agent-credit-page-form',host)?.addEventListener('submit',async(event)=>{event.preventDefault();const form=event.currentTarget;const body=Object.fromEntries(new FormData(form));const id=String(body.agent_id);delete body.agent_id;const submit=form.querySelector('button[type="submit"]');if(submit)submit.disabled=true;try{await api(`admin/agents/${id}/wallet/credit`,{method:'POST',body:JSON.stringify(body)});showToast('تم شحن الرصيد وتسجيل الحركة المالية.','success');form.querySelector('[name="amount"]').value='';form.querySelector('[name="reason"]').value='';loadCredits(id);}catch(error){showToast(error.message,'error');}finally{if(submit)submit.disabled=false;}});
    loadCredits(defaultAgentId);
  }
  function editAgentCredit(agentId,item,after){
    if(!item)return;
    const layer=modal(`<h3>تصحيح حركة الشحن</h3><p class="muted">لن تُعدَّل الحركة الأصلية؛ ستُسجَّل حركة عكسية موثّقة مرتبطة بها ثم حركة شحن جديدة بالمبلغ المصحَّح (${esc(item.currency_code||'')}) مع إعادة تسوية الرصيد والحركات اللاحقة تلقائيًا.</p><form id="edit-credit-form" class="form-grid"><div class="field"><label>المبلغ</label><input name="amount" type="number" min="0.01" step="0.01" required value="${esc(String(item.credit_amount))}"></div><div class="field wide"><label>السبب</label><input name="reason" maxlength="500" value="${esc(item.reason||'')}"></div><div class="modal-actions wide"><button class="btn btn-primary" type="submit">حفظ التصحيح</button><button class="btn btn-outline" type="button" data-modal-close>إلغاء</button></div></form>`,'agent-credit-edit-dialog');
    $('[data-modal-close]',layer)?.addEventListener('click',closeModal);
    $('#edit-credit-form',layer)?.addEventListener('submit',async(event)=>{event.preventDefault();const form=event.currentTarget;const body=Object.fromEntries(new FormData(form));const submit=form.querySelector('button[type="submit"]');if(submit)submit.disabled=true;try{await api(`admin/agents/${agentId}/wallet/transactions/${item.id}`,{method:'PUT',body:JSON.stringify(body)});closeModal();showToast('تم عكس حركة الشحن وتسجيل المبلغ المصحَّح.','success');if(typeof after==='function')after();}catch(error){showToast(error.message,'error');if(submit)submit.disabled=false;}});
  }
  async function deleteAgentCredit(agentId,transactionId,after){
    if(!(await confirmDialog('لن تُحذف الحركة الأصلية؛ ستُسجَّل حركة عكسية موثّقة تُبطل أثرها على الرصيد. هل تريد المتابعة؟','عكس حركة شحن')))return;
    try{await api(`admin/agents/${agentId}/wallet/transactions/${transactionId}`,{method:'DELETE',body:'{}'});showToast('تم عكس حركة الشحن وتسوية الرصيد.','success');if(typeof after==='function')after();}catch(error){showToast(error.message,'error');}
  }

  async function submitManagedOperation(event,endpoint,body,host,method='POST',reload=dashboardManagement){try{await api(endpoint,{method,body:JSON.stringify(body)});showToast('تم حفظ البيانات الإدارية.','success');reload(host);}catch(error){showToast(error.message,'error');}}
  async function createOperation(event,endpoint,host,reload=dashboardOperations){event.preventDefault();try{await api(endpoint,{method:'POST',body:JSON.stringify(Object.fromEntries(new FormData(event.currentTarget)))});operationContextCache=null;showToast('تم حفظ البيانات التشغيلية.','success');await reload(host);closeModal();}catch(error){showToast(error.message,'error');}}
  function bindBookingButtons(host){$$('[data-confirm]',host).forEach(b=>b.addEventListener('click',()=>confirmBooking(Number(b.dataset.confirm))));$$('[data-reject]',host).forEach(b=>b.addEventListener('click',()=>rejectBooking(Number(b.dataset.reject))));$$('[data-booking-detail]',host).forEach(b=>b.addEventListener('click',()=>showBookingDetail(Number(b.dataset.bookingDetail))));$$('[data-booking-request]',host).forEach(b=>b.addEventListener('click',()=>openBookingRequestCreate(host,()=>dashboardBookings(host),Number(b.dataset.bookingRequest))));$$('[data-booking-delete]',host).forEach(b=>b.addEventListener('click',()=>deleteBooking(Number(b.dataset.bookingDelete))));$$('[data-booking-passengers]',host).forEach(b=>b.addEventListener('click',()=>editBookingPassengers(Number(b.dataset.bookingPassengers))));}
    async function confirmBooking(id, after = null){if(!(await confirmDialog('سيتم تأكيد الحجز وإصدار التذاكر للمسافر. هل تريد المتابعة؟','تأكيد الحجز')))return;try{await api(`bookings/${id}/confirm`,{method:'PUT',body:'{}'});showToast('تم تأكيد الحجز وإصدار التذاكر.','success');if(typeof after==='function')return after();loadDashboardPage('bookings');}
catch(error){showToast(error.message,'error');}}
  async function receivePayment(id, after = null){const layer=modal(`<h2>تأكيد استلام الدفع</h2><p class="muted">سيتم تغيير حالة الدفع إلى «مدفوع» وتسجيل الحركة في الحساب المالي المرتبط. اكتب رقم المرجع إذا كان الدفع بتحويل بنكي.</p><form id="receive-payment-form" class="form-grid"><div class="field wide"><label for="payment-reference-number">رقم مرجع الدفع <span class="muted">(اختياري)</span></label><input id="payment-reference-number" name="reference_number" maxlength="128" dir="ltr" placeholder="رقم الإيصال أو التحويل"></div><div class="modal-actions wide"><button class="btn btn-primary" type="submit">تأكيد استلام الدفع</button><button class="btn btn-outline" type="button" data-modal-close>إلغاء</button></div></form>`, 'receive-payment-dialog');$('[data-modal-close]',layer)?.addEventListener('click',closeModal);$('#receive-payment-form',layer)?.addEventListener('submit',async event=>{event.preventDefault();const form=event.currentTarget;const submit=form.querySelector('button[type="submit"]');if(submit){submit.disabled=true;submit.textContent='جارٍ تسجيل الدفع…';}try{await api(`bookings/${id}/payment`,{method:'PUT',body:JSON.stringify(Object.fromEntries(new FormData(form)))});closeModal();showToast('تم تأكيد استلام الدفع وتسجيل الحركة المالية.','success');if(typeof after==='function')return after();loadDashboardPage('bookings');}catch(error){showToast(error.message||'تعذر تسجيل استلام الدفع.', 'error');if(submit){submit.disabled=false;submit.textContent='تأكيد استلام الدفع';}}});}
  async function rejectBooking(id, after = null){const layer=modal(`<h2>رفض الحجز الإداري</h2><p class="muted">اكتب سبب الرفض؛ سيظهر للعميل في تفاصيل الحجز وإشعاره. أما إلغاء العميل فيتم من حسابه ما دام الحجز قيد الانتظار.</p><form id="reject-booking-form"><div class="field"><label for="reject-booking-reason">سبب الإلغاء أو الرفض</label><textarea id="reject-booking-reason" name="reason" rows="4" maxlength="500" required placeholder="مثال: لم يتم تأكيد بيانات المسافر أو لا تتوفر المقاعد."></textarea></div><div class="modal-actions"><button class="btn btn-danger-outline" type="submit">تأكيد الرفض وإشعار العميل</button><button class="btn btn-outline" type="button" data-modal-close>رجوع</button></div></form>`,'reject-booking-dialog');$('[data-modal-close]',layer)?.addEventListener('click',closeModal);$('#reject-booking-form',layer)?.addEventListener('submit',async event=>{event.preventDefault();const form=event.currentTarget;const reason=String(new FormData(form).get('reason')||'').trim();if(!reason)return;const submit=form.querySelector('button[type="submit"]');if(submit){submit.disabled=true;submit.textContent='جارٍ حفظ السبب…';}try{await api(`bookings/${id}/reject`,{method:'PUT',body:JSON.stringify({reason})});closeModal();showToast('تم رفض الحجز وتحرير المقعد وإشعار العميل.','success');if(typeof after==='function')return after();loadDashboardPage('bookings');}catch(error){showToast(error.message,'error');if(submit){submit.disabled=false;submit.textContent='تأكيد الرفض وإشعار العميل';}}});}
  async function deleteBooking(id){
    if(!(await confirmDialog('سيتم حذف الحجز نهائيًا مع كل بياناته (المقاعد، المسافرين، التذاكر، المدفوعات) وتصحيح رصيد الوكيل. لا يمكن التراجع. هل تريد المتابعة؟','حذف الحجز')))return;
    try{await api(`bookings/${id}`,{method:'DELETE',body:'{}'});showToast('تم حذف الحجز وتصحيح رصيد الوكيل.','success');loadDashboardPage('bookings');}catch(error){showToast(error.message,'error');}
  }
  function passengerEditSection(p,index){
    const codes=['+967','+966','+971','+20','+962','+965','+961','+964','+968'];
    const current=String(p.phone_country_code||'+967');
    if(!codes.includes(current))codes.unshift(current);
    return `<section class="passenger-form" data-passenger-row><h3>المسافر ${index+1} — المقعد ${esc(seatLabel(p.seat_code))}</h3><input type="hidden" name="booking_passenger_id_${index}" value="${esc(p.booking_passenger_id)}"><div class="form-grid"><div class="field wide"><label>الاسم الكامل</label><input name="full_name_ar_${index}" value="${esc(p.full_name_ar||'')}" maxlength="220" required></div><div class="field"><label>الجنس</label><select name="gender_${index}" required><option value="male" ${p.gender==='male'?'selected':''}>ذكر</option><option value="female" ${p.gender==='female'?'selected':''}>أنثى</option></select></div><div class="field wide"><label>رقم الهاتف</label><div class="phone-field"><select name="phone_country_code_${index}" aria-label="رمز الدولة">${codes.map(code=>`<option value="${esc(code)}" ${code===current?'selected':''}>${esc(code)}</option>`).join('')}</select><input name="phone_${index}" type="tel" inputmode="tel" value="${esc(p.phone||'')}" required></div></div><div class="field"><label>رقم الجواز</label><input name="passport_number_${index}" value="${esc(p.passport_number||'')}" required></div><div class="field"><label>تاريخ الميلاد</label><input name="birth_date_${index}" type="date" value="${esc(p.birth_date||'')}" required></div><div class="field"><label>مكان الميلاد</label><input name="birth_place_${index}" value="${esc(p.birth_place||'')}" required></div><div class="field"><label>تاريخ إصدار الجواز</label><input name="passport_issue_date_${index}" type="date" value="${esc(p.passport_issue_date||'')}" required></div><div class="field wide"><label>مكان إصدار الجواز</label><input name="passport_issue_place_${index}" value="${esc(p.passport_issue_place||'')}" required></div></div></section>`;
  }
  async function editBookingPassengers(id){
    try{
      const {booking}=await api(`bookings/${id}`);
      const passengers=Array.isArray(booking.passengers)?booking.passengers:[];
      if(!passengers.length){showToast('لا يوجد مسافرون في هذا الحجز.','info');return;}
      const layer=modal(`<h2>تعديل بيانات المسافرين</h2><p class="muted">الحجز ${esc(booking.booking_number)} · ${passengers.length} مسافر. عدّل الحقول المطلوبة ثم احفظ.</p><form id="edit-passengers-form">${passengers.map(passengerEditSection).join('')}<div class="modal-actions"><button class="btn btn-primary" type="submit">حفظ بيانات المسافرين</button><button class="btn btn-outline" type="button" data-modal-close>إلغاء</button></div></form>`,'edit-passengers-dialog');
      $('[data-modal-close]',layer)?.addEventListener('click',closeModal);
      $('#edit-passengers-form',layer)?.addEventListener('submit',async event=>{
        event.preventDefault();
        const form=event.currentTarget;
        const values=new FormData(form);
        const submit=form.querySelector('button[type="submit"]');
        const payload={passengers:passengers.map((p,index)=>({booking_passenger_id:Number(values.get(`booking_passenger_id_${index}`)),full_name_ar:values.get(`full_name_ar_${index}`),gender:values.get(`gender_${index}`),phone_country_code:values.get(`phone_country_code_${index}`),phone:values.get(`phone_${index}`),passport_number:values.get(`passport_number_${index}`),birth_date:values.get(`birth_date_${index}`),birth_place:values.get(`birth_place_${index}`),passport_issue_date:values.get(`passport_issue_date_${index}`),passport_issue_place:values.get(`passport_issue_place_${index}`)}))};
        if(submit){submit.disabled=true;submit.textContent='جارٍ الحفظ…';}
        try{await api(`bookings/${id}/passengers`,{method:'PUT',body:JSON.stringify(payload)});closeModal();showToast('تم تحديث بيانات المسافرين.','success');loadDashboardPage('bookings');}catch(error){showToast(error.message,'error');if(submit){submit.disabled=false;submit.textContent='حفظ بيانات المسافرين';}}
      });
    }catch(error){showToast(error.message,'error');}
  }
  async function dashboardWallet(host){
    const {items}=await api('agent/wallet');
    const balanceTag=(w)=>{const balance=Number(w.balance||0);if(Number(w.used_debt)>0)return '<span class="status pending">عليه</span>';if(balance>0)return '<span class="status active">له</span>';if(balance<0)return '<span class="status pending">عليه</span>';return '<span class="status inactive">لا يوجد</span>';};
    const rows=items.map(w=>`<tr><td>${esc(w.currency_code)}<small class="muted d-block">${esc(w.currency_name||'')}</small></td><td>${money(w.balance,w.currency_symbol)} ${balanceTag(w)}</td><td>${money(w.credit_limit,w.currency_symbol)}</td><td>${money(w.used_debt,w.currency_symbol)}</td><td>${money(w.credit_available,w.currency_symbol)}</td><td>${money(w.booking_available,w.currency_symbol)}</td></tr>`).join('');
    host.innerHTML=`${dashTitle('الرصيد والحد الائتماني','رصيدك وحد الدين المتاح لكل عملة مسموح بها لحسابك، مع بيان الرصيد له أم عليه.')}${stats(items.map(w=>({l:`المتاح للحجز (${w.currency_code})`,v:money(w.booking_available,w.currency_symbol),i:'◈',c:'#3b82f6'})))}<section class="panel" style="margin-top:18px"><div class="panel-head"><h3>تفاصيل الأرصدة وحدود الائتمان</h3><span class="muted">${items.length} عملة</span></div><div class="panel-body">${items.length?`<div class="table-scroll"><table class="data-table"><thead><tr><th>العملة</th><th>الرصيد (له / عليه)</th><th>حد الدين (الائتمان)</th><th>الدين المستخدم (عليه)</th><th>المتاح من الحد</th><th>إجمالي المتاح للحجز</th></tr></thead><tbody>${rows}</tbody></table></div><p class="muted" style="margin:12px 2px 0">«إجمالي المتاح للحجز» = رصيدك + المتبقي من حدّ الائتمان. «الدين المستخدم» هو المبلغ المستحق عليك ضمن الحدّ المسموح.</p>`:`<div class="empty">لا توجد محافظ بعد. تواصل مع الإدارة لشحن رصيدك.</div>`}</div></section>`;
  }
  // نافذة سريعة تعرض رصيد الوكيل ونوعه وحدّ الدين لكل عملة، تُفتح من أيقونة الفلوس في رأس لوحة الوكيل فقط.
  async function showAgentWalletQuickView(){
    try{
      const {items}=await api('agent/wallet');
      const balanceTag=(w)=>{const balance=Number(w.balance||0);if(Number(w.used_debt)>0)return '<span class="status pending">عليه</span>';if(balance>0)return '<span class="status active">له</span>';if(balance<0)return '<span class="status pending">عليه</span>';return '<span class="status inactive">لا يوجد</span>';};
      const rows=items.length?items.map(w=>`<tr><td>${esc(w.currency_code)}<small class="muted d-block">${esc(w.currency_name||'')}</small></td><td>${money(w.balance,w.currency_symbol)}</td><td>${balanceTag(w)}</td><td>${money(w.credit_limit,w.currency_symbol)}</td></tr>`).join(''):`<tr><td colspan="4">${empty('لا توجد محافظ بعد. تواصل مع الإدارة لشحن رصيدك.')}</td></tr>`;
      const backdrop=modal(`<h3>الرصيد والحد الائتماني</h3><p class="muted">رصيدك وحدّ الدين لكل عملة مسموح بها لحسابك.</p><div class="table-scroll"><table class="data-table"><thead><tr><th>العملة</th><th>الرصيد</th><th>نوع الرصيد</th><th>حد الدين</th></tr></thead><tbody>${rows}</tbody></table></div><div class="modal-actions"><button class="btn btn-primary" type="button" data-wallet-view-all>عرض كل التفاصيل</button><button class="btn btn-outline" type="button" data-wallet-close>إغلاق</button></div>`,'agent-wallet-modal');
      $('[data-wallet-close]',backdrop)?.addEventListener('click',closeModal);
      $('[data-wallet-view-all]',backdrop)?.addEventListener('click',()=>{closeModal();navigateDashboard('wallet');});
    }catch(error){showToast(error.message,'error');}
  }
  async function dashboardTransactions(host){const {items}=await api('agent/transactions');host.innerHTML=`${dashTitle('كشف الحساب','كشف حساب تفصيلي للحركات المالية: المرجع، نوع العملية، التاريخ، البيان، مدين، دائن، الرصيد.',tableToolsMarkup())}<section class="panel"><div class="panel-body">${items.length?walletTransactionsTable(items):empty('لا توجد حركات مالية.')}</div></section>`;bindTableTools(host,'agent-statement.csv','كشف حساب الوكيل');}
  async function dashboardCommissions(host){const {items}=await api('agent/commissions');host.innerHTML=`${dashTitle('العمولات','تُحتسب عند تأكيد حجز الوكيل.')}<section class="panel"><div class="panel-body"><div class="table-scroll"><table class="data-table"><thead><tr><th>الحجز</th><th>النوع</th><th>القيمة</th><th>العمولة</th><th>الحالة</th><th>التاريخ</th></tr></thead><tbody>${items.length?items.map(i=>`<tr><td>${esc(i.booking_number)}</td><td>${esc(i.commission_type)}</td><td>${esc(i.rate_value)}</td><td>${money(i.amount,i.currency_symbol)}</td><td>${status(i.status)}</td><td>${dateTime(i.created_at)}</td></tr>`).join(''):`<tr><td colspan="6">${empty('لا توجد عمولات بعد.')}</td></tr>`}</tbody></table></div></div></section>`;}
  const reportRowCells = (cells) => `<tr>${cells.map((cell) => `<td>${cell}</td>`).join('')}</tr>`;
  const reportTablePanel = (title, head, rows, filename) => `<section class="panel" style="margin-bottom:18px" data-report-section="${filename}"><div class="panel-head"><h3>${title}</h3>${tableToolsMarkup()}</div><div class="panel-body"><div class="table-scroll"><table class="data-table"><thead><tr>${head.map((column) => `<th>${column}</th>`).join('')}</tr></thead><tbody>${rows.length ? rows.join('') : `<tr><td colspan="${head.length}">${empty('لا توجد بيانات للفلاتر الحالية.')}</td></tr>`}</tbody></table></div></div></section>`;
  async function dashboardReports(host, filters={}){
    const query=new URLSearchParams(Object.entries(filters).filter(([,value])=>value));
    const [report,currencies,countries,companies]=await Promise.all([api(`reports/overview${query.toString()?`?${query}`:''}`),api('currencies'),api('countries'),api('companies')]);
    const financialHeaders=report.report.can_view_financials?'<th>تكلفة الشركة</th><th>مستحق الشركة</th><th>عمولة المنصة</th>':'';const financialCells=(item)=>report.report.can_view_financials?`<td>${money(item.confirmed_company_cost,item.currency_symbol)}</td><td>${money(item.confirmed_company_payable,item.currency_symbol)}</td><td>${money(item.confirmed_platform_commission,item.currency_symbol)}</td>`:'';const columnCount=report.report.can_view_financials?9:6;const comparison=report.report.monthly_comparison||{};const comparisonTrend=Number(comparison.percentage||0);const comparisonPanel=`<section class="dashboard-report-summary report-comparison"><div class="info-box report-info-box report-info-current"><span class="info-box-icon bg-info"><i class="bi bi-calendar-check" aria-hidden="true"></i></span><div class="info-box-content"><span class="info-box-text">حجوزات الشهر الحالي</span><span class="info-box-number">${comparison.current_bookings||0}</span><span class="progress-description">${comparison.current_month||'هذا الشهر'} · مؤكدة: ${comparison.current_confirmed||0}</span></div></div><div class="info-box report-info-box report-info-previous"><span class="info-box-icon bg-secondary"><i class="bi bi-calendar3" aria-hidden="true"></i></span><div class="info-box-content"><span class="info-box-text">حجوزات الشهر السابق</span><span class="info-box-number">${comparison.previous_bookings||0}</span><span class="progress-description">${comparison.previous_month||'الشهر السابق'} · مؤكدة: ${comparison.previous_confirmed||0}</span></div></div><div class="info-box report-info-box ${comparisonTrend>0?'bg-success':comparisonTrend<0?'bg-danger':'bg-secondary'}"><span class="info-box-icon"><i class="bi bi-graph-up-arrow" aria-hidden="true"></i></span><div class="info-box-content"><span class="info-box-text">التغير الشهري</span><span class="info-box-number">${comparisonTrend>0?'+':''}${comparisonTrend}%</span><span class="progress-description">${comparisonTrend>0?'ارتفاع':comparisonTrend<0?'انخفاض':'بدون تغير'} مقارنة بالشهر السابق</span></div></div></section>`;
    const rep=report.report;const salesCell=(value)=>money(value,'');
    const reportSections=[
      reportTablePanel('أداء الشركات',['الشركة','إجمالي الحجوزات','قيد الانتظار','المؤكدة','المرفوضة','المبيعات المؤكدة'],(rep.by_company||[]).map(i=>reportRowCells([esc(i.company_name),i.total_bookings,i.pending_bookings,i.confirmed_bookings,i.rejected_bookings,salesCell(i.confirmed_sales)])),'report-companies.csv'),
      reportTablePanel('أداء الوكلاء',['الوكيل','الكود','الشركة','إجمالي الحجوزات','المؤكدة','المبيعات المؤكدة'],(rep.by_agent||[]).map(i=>reportRowCells([esc(i.agent_name),esc(i.agent_code),esc(i.company_name),i.total_bookings,i.confirmed_bookings,salesCell(i.confirmed_sales)])),'report-agents.csv'),
      reportTablePanel('أداء الرحلات',['رقم الرحلة','الشركة','إجمالي الحجوزات','المؤكدة','المبيعات المؤكدة'],(rep.by_trip||[]).map(i=>reportRowCells([esc(i.trip_number),esc(i.company_name),i.total_bookings,i.confirmed_bookings,salesCell(i.confirmed_sales)])),'report-trips.csv'),
      reportTablePanel('أكثر المسارات طلباً',['المسار','عدد الحجوزات'],(rep.top_routes||[]).map(i=>reportRowCells([esc(`${i.origin} ← ${i.destination}`),i.total_bookings])),'report-routes.csv'),
      reportTablePanel('حالات التذاكر',['الحالة','العدد','القيمة'],(rep.tickets||[]).map(i=>reportRowCells([status(i.status),i.total,salesCell(i.total_amount)])),'report-tickets.csv'),
      reportTablePanel('طلبات الإلغاء والتعديل',['الحالة','العدد','إجمالي الغرامات','إجمالي المسترد'],(rep.requests_by_status||[]).map(i=>reportRowCells([bookingRequestStatusBadge(i.status),i.total,salesCell(i.penalty_total),salesCell(i.refund_total)])),'report-requests.csv'),
      reportTablePanel('الطلبات حسب النوع',['النوع','العدد'],(rep.requests_by_type||[]).map(i=>reportRowCells([bookingRequestTypeLabel(i.request_type),i.total])),'report-request-types.csv')
    ].join('');
    host.innerHTML=`${dashTitle('التقارير الأساسية','صفِّ البيانات حسب الموقع والشركة والوكيل والرحلة والفترة والعملة.',tableToolsMarkup())}${comparisonPanel}<section class="panel" style="margin-bottom:18px"><div class="panel-body"><form id="report-filter" class="form-grid"><div class="field"><label>من تاريخ</label><input type="date" name="start_date" value="${esc(filters.start_date||'')}"></div><div class="field"><label>إلى تاريخ</label><input type="date" name="end_date" value="${esc(filters.end_date||'')}"></div><div class="field"><label>العملة</label><select name="currency_id"><option value="">كل العملات</option>${currencies.items.map(c=>`<option value="${c.id}" ${String(filters.currency_id)===String(c.id)?'selected':''}>${esc(c.code)} — ${esc(c.name_ar)}</option>`).join('')}</select></div><div class="field"><label>الدولة</label><select name="country_id"><option value="">كل الدول</option>${countries.items.map(c=>`<option value="${c.id}" ${String(filters.country_id)===String(c.id)?'selected':''}>${esc(c.name_ar)}</option>`).join('')}</select></div><div class="field"><label>الشركة</label><select name="company_id"><option value="">كل الشركات</option>${companies.items.map(c=>`<option value="${c.id}" ${String(filters.company_id)===String(c.id)?'selected':''}>${esc(c.trade_name)}</option>`).join('')}</select></div><div class="field"><label>معرف الوكيل</label><input name="agent_id" type="number" min="1" value="${esc(filters.agent_id||'')}" placeholder="اختياري"></div><div class="field"><label>معرف الرحلة</label><input name="trip_id" type="number" min="1" value="${esc(filters.trip_id||'')}" placeholder="اختياري"></div><div class="field"><label>&nbsp;</label><button class="btn btn-primary" type="submit">تطبيق التصفية</button></div></form></div></section><section class="panel"><div class="panel-body"><div class="table-scroll"><table class="data-table"><thead><tr><th>العملة</th><th>إجمالي الحجوزات</th><th>قيد الانتظار</th><th>المؤكدة</th><th>المبيعات المؤكدة</th><th>العمولات</th>${financialHeaders}</tr></thead><tbody>${report.report.by_currency.map(i=>`<tr><td>${esc(i.currency_code)}</td><td>${i.total_bookings}</td><td>${i.pending_bookings}</td><td>${i.confirmed_bookings}</td><td>${money(i.confirmed_sales,i.currency_symbol)}</td><td>${money(i.commissions,i.currency_symbol)}</td>${financialCells(i)}</tr>`).join('')||`<tr><td colspan="${columnCount}">${empty('لا توجد بيانات للفلاتر الحالية.')}</td></tr>`}</tbody></table></div></div></section>${reportSections}`;
    $('#report-filter',host).addEventListener('submit',(event)=>{event.preventDefault();dashboardReports(host,Object.fromEntries(new FormData(event.currentTarget)));});
    bindTableTools(host,'reports.csv','التقارير الأساسية');
    $$('[data-report-section]',host).forEach(panel=>bindTableTools(panel,panel.dataset.reportSection,panel.querySelector('h3')?.textContent||'تقرير'));
  }
  async function dashboardTickets(host, filters={}){
    const activeTab=filters.ticket_status||'all';
    const query=new URLSearchParams(Object.entries({ticket_status:activeTab,booking_date_from:filters.booking_date_from||'',booking_date_to:filters.booking_date_to||'',travel_date_from:filters.travel_date_from||'',travel_date_to:filters.travel_date_to||''}).filter(([,value])=>value!==''));
    const {items}=await api(`tickets?${query.toString()}`);
    const tabs=[['active','التذاكر الفعالة'],['all','جميع التذاكر'],['used','التذاكر المستخدمة'],['expired','التذاكر المنتهية']];
    host.innerHTML=`${dashTitle('إدارة التذاكر','تذاكر حجوزاتك مع تصفية بتاريخ الحجز وتاريخ السفر وحالة التذكرة.',tableToolsMarkup())}<section class="panel" style="margin-bottom:18px"><div class="panel-body"><form id="ticket-filter" class="form-grid"><div class="field"><label>من تاريخ الحجز</label><input type="date" name="booking_date_from" value="${esc(filters.booking_date_from||'')}"></div><div class="field"><label>إلى تاريخ الحجز</label><input type="date" name="booking_date_to" value="${esc(filters.booking_date_to||'')}"></div><div class="field"><label>من تاريخ السفر</label><input type="date" name="travel_date_from" value="${esc(filters.travel_date_from||'')}"></div><div class="field"><label>إلى تاريخ السفر</label><input type="date" name="travel_date_to" value="${esc(filters.travel_date_to||'')}"></div><div class="field wide"><div class="ticket-filter-actions"><button class="btn btn-primary" type="submit">تطبيق التصفية</button><button class="btn btn-outline" type="button" data-ticket-reset>إعادة الضبط</button></div></div></form></div></section><section class="panel"><div class="panel-body"><div class="ticket-status-tabs">${tabs.map(([key,label])=>`<button type="button" class="ticket-status-tab ${activeTab===key?'active':''}" data-ticket-tab="${key}">${label}</button>`).join('')}</div>${bookingTicketsTable(items)}</div></section>`;
    $('#ticket-filter',host).addEventListener('submit',(event)=>{event.preventDefault();dashboardTickets(host,{...filters,...Object.fromEntries(new FormData(event.currentTarget)),ticket_status:activeTab});});
    host.querySelector('[data-ticket-reset]')?.addEventListener('click',()=>dashboardTickets(host,{ticket_status:activeTab}));
    $$('[data-ticket-tab]',host).forEach(button=>button.addEventListener('click',()=>dashboardTickets(host,{...filters,ticket_status:button.dataset.ticketTab})));
    $$('[data-ticket]',host).forEach(b=>b.addEventListener('click',()=>showTicket(Number(b.dataset.ticket))));
    bindTableTools(host,'tickets.csv','إدارة التذاكر');
  }
  function bookingSourceLabel(value){return {website:'حجز الموقع',admin:'إدخال إداري',agent:'حجز وكيل',android:'تطبيق أندرويد',iphone:'تطبيق آيفون',api:'الواجهة البرمجية'}[value]||value||'—';}
  function bookingTicketsTable(items){return `<div class="table-scroll"><table class="data-table"><thead><tr><th>حالة التذكرة</th><th>رقم التذكرة</th><th>رقم الرحلة</th><th>كود الحجز</th><th>مصدر الحجز</th><th>المقعد</th><th>اسم المسافر</th><th>نوع الحجز</th><th>المسار</th><th>تاريخ الحجز</th><th>تاريخ السفر</th><th>المبلغ</th><th></th></tr></thead><tbody>${items.length?items.map(i=>`<tr><td>${status(i.status)}</td><td dir="ltr">${esc(i.ticket_number)}</td><td dir="ltr">${esc(i.trip_number||'—')}</td><td dir="ltr">${esc(i.booking_number)}</td><td>${esc(i.company_name||'—')}</td><td>${esc(seatLabel(i.seat_code))}</td><td>${esc(i.full_name_ar)}</td><td>${esc(bookingSourceLabel(i.booking_source))}</td><td>${esc(i.route_label||'—')}</td><td>${esc(dateTime(i.booking_created_at))}</td><td>${esc(dateTime(i.departure_at))}</td><td>${money(i.amount,i.currency_symbol)}</td><td><button class="btn btn-outline btn-sm" data-ticket="${i.id}">عرض التفاصيل</button></td></tr>`).join(''):`<tr><td colspan="13">${empty('لا توجد تذاكر مطابقة.')}</td></tr>`}</tbody></table></div>`;}
  function bookingRequestStatus(value){return {new:'بانتظار الموافقة',under_review:'قيد المراجعة',approved:'تمت الموافقة',rejected:'مرفوض',executed:'تم التنفيذ',cancelled:'ملغي'}[value]||value;}
  function bookingRequestStatusBadge(value){const cls={new:'pending',under_review:'pending',approved:'active',rejected:'rejected',executed:'confirmed',cancelled:'cancelled'}[value]||value;return `<span class="status ${esc(cls)}">${esc(bookingRequestStatus(value))}</span>`;}
  function bookingRequestTypeLabel(value){return {cancel:'إلغاء حجز',modify:'تعديل بيانات',route_change:'تعديل مسار الرحلة',time_change:'تعديل وقت الرحلة',reschedule:'تأجيل الرحلة'}[value]||value;}
  function requestActionLabel(action){return {created:'إنشاء الطلب',decision_under_review:'قيد الدراسة',decision_approve:'قبول',decision_reject:'رفض',executed:'تنفيذ'}[action]||action;}
  let requestCompanyCache = {};
  function bookingRequestChangeCell(item){if(item.new_trip_number)return `${esc(item.new_trip_number)} · ${esc(dateTime(item.new_departure_at))}`;return esc(item.current_summary||'—');}
  function bookingRequestAmountCell(item){const diff=Number(item.price_difference||0);if(diff!==0)return `${diff>0?'+':''}${money(diff,item.currency_symbol)}`;const fee=Number(item.penalty_amount||0);return fee>0?money(fee,item.currency_symbol):'—';}
  function entityLogoTile(path,label){
    const image=mediaPath(path);
    const initial=esc(String(label||'?').trim().slice(0,1)||'?');
    return `<span class="entity-logo">${image?`<img src="${image}" alt="${esc(label||'')}" loading="lazy">`:`<span class="entity-logo-initial">${initial}</span>`}</span>`;
  }
  function entityCell(path,name){
    return `<span class="entity-cell">${entityLogoTile(path,name)}<span class="entity-cell-name">${esc(name||'—')}</span></span>`;
  }
  function bookingRequestCompanyCell(item){
    const main=entityCell(item.company_logo,item.company_name);
    if(item.new_company_id&&String(item.new_company_id)!==String(item.company_id)){
      return `${main}<span class="booking-route-hint">→ ${entityCell(item.new_company_logo,item.new_company_name)}</span>`;
    }
    return main;
  }
  function walletTransactionTypeLabel(value){return {top_up:'شحن رصيد',deduction:'خصم',booking:'حجز',credit_usage:'استخدام حد الائتمان',debt_payment:'سداد دين',refund:'استرداد',settlement:'تسوية',commission:'عمولة',admin_adjustment:'تعديل إداري',reversal:'عكس حركة'}[value]||value||'—';}
  function commissionTypeLabel(value){return {percentage:'نسبة مئوية',fixed:'مبلغ ثابت'}[value]||value||'—';}
  function commissionStatusLabel(value){return {pending:'قيد الانتظار',payable:'مستحقة',paid:'مدفوعة',cancelled:'ملغاة'}[value]||value||'—';}
  function refundStatusLabel(value){return {none:'لا يوجد استرداد',pending:'قيد المعالجة',refunded:'تم الاسترداد'}[value]||value||'—';}
  function walletTransactionsTable(items){
    const headers=['المرجع','نوع المرجع','التاريخ','البيان','مدين','دائن','الرصيد','الدين'];
    const totals=items.reduce((acc,item)=>({debit:acc.debit+Number(item.debit_amount||0),credit:acc.credit+Number(item.credit_amount||0)}),{debit:0,credit:0});
    const symbol=items[0]?.currency_symbol||'';
    const rows=items.map(item=>{
      const reference=item.booking_number||item.request_number||`#${item.id}`;
      // البيان: سطر الحجز يعرض قيمة التذكرة واسم المسافر ورقم الحجز، وسطر العمولة
      // يعرض اسم الشركة ورقم الحجز، وبقية الحركات تعرض سببها فقط.
      const type=item.transaction_type;
      let statement='—';
      if(type==='commission'){
        statement=[item.company_name?`عمولة ${esc(item.company_name)}`:'عمولة',item.booking_number?`رقم الحجز ${esc(item.booking_number)}`:''].filter(Boolean).join(' — ');
      }else if((type==='booking'||type==='credit_usage')&&item.booking_number){
        statement=[item.passenger_name?`قيمة تذكرة ${esc(item.passenger_name)}`:'قيمة تذكرة',`رقم الحجز ${esc(item.booking_number)}`].join(' — ');
      }else if(item.reason){
        statement=esc(item.reason);
      }
      return `<tr><td dir="ltr">${esc(reference)}</td><td>${esc(walletTransactionTypeLabel(item.transaction_type))}</td><td>${dateTime(item.created_at)}</td><td>${statement}</td><td>${money(item.debit_amount,item.currency_symbol)}</td><td>${money(item.credit_amount,item.currency_symbol)}</td><td>${money(item.balance_after,item.currency_symbol)}</td><td>${money(item.debt_after,item.currency_symbol)}</td></tr>`;
    }).join('');
    // صافي الرصيد = إجمالي الدائن − إجمالي المدين (يطابق طبيعة حساب الوكيل).
    const netBalance=totals.credit-totals.debit;
    const footer=rows?`<tfoot><tr><td colspan="4"><strong>الإجمالي</strong></td><td><strong>${money(totals.debit,symbol)}</strong></td><td><strong>${money(totals.credit,symbol)}</strong></td><td colspan="2"></td></tr><tr><td colspan="4"><strong>صافي الرصيد</strong></td><td colspan="2"></td><td><strong>${money(netBalance,symbol)}</strong></td><td></td></tr></tfoot>`:'';
    return `<div class="table-scroll"><table class="data-table"><thead><tr>${headers.map(head=>`<th>${head}</th>`).join('')}</tr></thead><tbody>${rows}</tbody>${footer}</table></div>`;
  }
  function requestedChangesMarkup(request){
    const changes=request.requested_changes||{};
    const newTrip=request.new_trip||null;
    const seatCodes=(Array.isArray(changes.seats)?changes.seats:[]).map(item=>typeof item==='string'?item:(item?.seat_code||'')).filter(Boolean);
    const rows=[];
    if(String(request.request_type)==='cancel'){rows.push(['نوع التغيير','إلغاء الحجز بالكامل']);}
    if(newTrip){
      const route=newTrip.origin_name?`${newTrip.origin_name} ← ${newTrip.destination_name}`:'';
      rows.push(['الرحلة الجديدة',route?`${newTrip.trip_number||'—'} — ${route}`:(newTrip.trip_number||'—')]);
      rows.push(['موعد انطلاق الرحلة الجديدة',dateTime(newTrip.departure_at)]);
    }else{
      if(changes.new_trip_id){rows.push(['معرّف الرحلة الجديدة',String(changes.new_trip_id)]);}
      if(changes.new_segment_id){rows.push(['معرّف المسار الجديد',String(changes.new_segment_id)]);}
    }
    if(seatCodes.length){rows.push(['المقاعد المطلوبة',seatCodes.map(seatLabel).join('، ')]);}
    const known=new Set(['new_trip_id','new_segment_id','seats']);
    Object.entries(changes).forEach(([key,value])=>{if(known.has(key))return;rows.push([key,typeof value==='object'?JSON.stringify(value):String(value)]);});
    if(!rows.length){return '<span class="muted">لا توجد تغييرات تفصيلية مطلوبة.</span>';}
    return `<div class="booking-detail-grid">${rows.map(([label,value])=>`<div><span>${esc(label)}</span><strong>${esc(value)}</strong></div>`).join('')}</div>`;
  }
  function requestCompanyMarkup(request){
    const company=request.company||null;
    const newCompany=request.new_company||null;
    if(!company&&!newCompany)return '';
    const changed=Boolean(company&&newCompany&&String(company.id)!==String(newCompany.id));
    const block=(label,item)=>`<div class="company-change-item">${entityLogoTile(item?.logo_path,item?.trade_name||label)}<div><span class="entity-label">${esc(label)}</span><strong>${esc(item?.trade_name||'—')}</strong></div></div>`;
    return `<div class="panel" style="margin-top:12px"><div class="panel-head"><h3>شركة النقل</h3>${changed?'<span class="status pending">تم تغيير الشركة</span>':''}</div><div class="panel-body"><div class="company-change-grid">${block('الشركة الحالية',company)}${changed?`<span class="company-change-arrow" aria-hidden="true">←</span>${block('الشركة الجديدة',newCompany)}`:''}</div></div></div>`;
  }
  function requestCommissionMarkup(request){
    const commission=request.commission||null;
    if(!commission)return '';
    const symbol=commission.currency_symbol||'';
    const rate=commission.commission_type==='percentage'?`${esc(String(commission.rate_value||''))}%`:`${esc(String(commission.rate_value||''))}`;
    return `<div class="panel" style="margin-top:12px"><div class="panel-head"><h3>عمولة الوكيل على الحجز</h3></div><div class="panel-body"><div class="booking-detail-grid"><div><span>نوع العمولة</span><strong>${esc(commissionTypeLabel(commission.commission_type))}</strong></div><div><span>القيمة</span><strong dir="ltr">${rate}</strong></div><div><span>مبلغ العمولة</span><strong>${money(commission.amount,symbol)}</strong></div><div><span>حالة العمولة</span><strong>${esc(commissionStatusLabel(commission.status))}</strong></div></div></div></div>`;
  }
  async function dashboardAgentRequests(host, filters={}){
    const isAgent=role==='agent';
    const isSuper=Boolean(state.user?.roles?.includes('super_admin'));
    const params=new URLSearchParams(Object.entries(filters).filter(([,value])=>value!==''&&value!=null));
    const {items}=await api(`booking-requests${params.toString()?`?${params}`:''}`);
    items.forEach(item=>{if(item.company_id)requestCompanyCache[String(item.company_id)]=item.company_name||'';});
    if(isSuper&&!Object.keys(requestCompanyCache).length){try{(await api('companies')).items.forEach(c=>{requestCompanyCache[String(c.id)]=c.trade_name;});}catch{}}
    const companyOptions=Object.entries(requestCompanyCache).map(([id,name])=>`<option value="${id}" ${String(filters.company_id)===String(id)?'selected':''}>${esc(name||('#'+id))}</option>`).join('');
    const columns=['رقم الطلب','رقم الحجز','نوع الطلب','المسافر','الوكيل','شركة النقل','الرحلة الأصلية','التغيير المطلوب','تاريخ التقديم','فرق السعر / الرسوم','حالة الطلب','سبب الرفض','آخر تحديث','إجراء'];
    const typeOptions=[['cancel','إلغاء حجز'],...(isAgent?[]:[['modify','تعديل بيانات']]),['route_change','تعديل مسار الرحلة'],['time_change','تعديل وقت الرحلة'],['reschedule','تأجيل الرحلة']];
    const statusOptions=[['new','بانتظار الموافقة'],['under_review','قيد المراجعة'],['approved','تمت الموافقة'],['rejected','مرفوض'],['executed','تم التنفيذ'],['cancelled','ملغي']];
    const rows=items.length?items.map(item=>`<tr><td dir="ltr">${esc(item.request_number)}</td><td dir="ltr">${esc(item.booking_number)}</td><td>${esc(bookingRequestTypeLabel(item.request_type))}</td><td>${esc(item.passenger_name||'—')}</td><td>${entityCell(item.agent_image,item.requested_by_name||item.agent_code||'—')}${item.agent_code?`<small class="booking-route-hint" dir="ltr">${esc(item.agent_code)}</small>`:''}</td><td>${bookingRequestCompanyCell(item)}</td><td>${esc(item.trip_number||'—')}<small class="booking-route-hint">${esc(dateTime(item.departure_at))}</small></td><td>${bookingRequestChangeCell(item)}</td><td>${esc(dateTime(item.created_at))}</td><td>${bookingRequestAmountCell(item)}</td><td>${bookingRequestStatusBadge(item.status)}</td><td>${esc(item.decision_reason||'—')}</td><td>${esc(dateTime(item.updated_at||item.created_at))}</td><td><button class="btn btn-outline btn-sm" data-request-detail="${item.id}">التفاصيل</button></td></tr>`).join(''):`<tr><td colspan="${columns.length}">${empty('لا توجد طلبات مطابقة.')}</td></tr>`;
    host.innerHTML=`${dashTitle(isAgent?'جميع طلباتي':'طلبات الوكلاء','تُراجع الطلبات من الجهة المالكة للحجز، وتُحتسب الغرامات وفروق الأسعار حسب السياسة المطبّقة.','<button class="btn btn-primary" type="button" data-request-new>＋ طلب جديد</button>'+tableToolsMarkup())}<section class="panel" style="margin-bottom:18px"><div class="panel-body"><form id="request-filter" class="form-grid"><div class="field"><label>حالة الطلب</label><select name="status"><option value="">كل الحالات</option>${statusOptions.map(([key,label])=>`<option value="${key}" ${String(filters.status)===key?'selected':''}>${label}</option>`).join('')}</select></div><div class="field"><label>نوع الطلب</label><select name="request_type"><option value="">كل الأنواع</option>${typeOptions.map(([key,label])=>`<option value="${key}" ${String(filters.request_type)===key?'selected':''}>${label}</option>`).join('')}</select></div><div class="field"><label>شركة النقل</label><select name="company_id"><option value="">كل الشركات</option>${companyOptions}</select></div><div class="field"><label>من تاريخ التقديم</label><input type="date" name="date_from" value="${esc(filters.date_from||'')}"></div><div class="field"><label>إلى تاريخ التقديم</label><input type="date" name="date_to" value="${esc(filters.date_to||'')}"></div><div class="field"><label>&nbsp;</label><button class="btn btn-primary" type="submit">تطبيق التصفية</button></div></form></div></section><section class="panel"><div class="panel-body"><div class="table-scroll"><table class="data-table"><thead><tr>${columns.map(column=>`<th>${column}</th>`).join('')}</tr></thead><tbody>${rows}</tbody></table></div></div></section>`;
    $('#request-filter',host)?.addEventListener('submit',(event)=>{event.preventDefault();dashboardAgentRequests(host,Object.fromEntries(new FormData(event.currentTarget)));});
    host.querySelector('[data-request-new]')?.addEventListener('click',()=>openBookingRequestCreate(host,()=>dashboardAgentRequests(host,filters)));
    $$('[data-request-detail]',host).forEach(button=>button.addEventListener('click',()=>showBookingRequestDetail(Number(button.dataset.requestDetail),()=>dashboardAgentRequests(host,filters))));
    bindTableTools(host,'agent-requests.csv',isAgent?'جميع طلباتي':'طلبات الوكلاء');
  }
  async function openBookingRequestCreate(host, after, presetBookingId = 0){
    let bookings=[];
    try{bookings=(await api(role==='agent'?'agent/bookings':'bookings')).items||[];}catch(error){showToast(error.message,'error');return;}
    const eligible=bookings.filter(item=>['pending','confirmed'].includes(String(item.status)));
    const presetId=Number(presetBookingId)||0;
    if(!eligible.length&&!presetId){showToast('لا توجد حجوزات قابلة لتقديم طلب عليها.','info');return;}
    const isAgent=role==='agent';
    const preset=presetId?eligible.find(item=>Number(item.id)===presetId):null;
    // عند الفتح من صفحة «حجوزاتي» يُثبَّت الحجز تلقائيًا بلا مطالبة الوكيل باختياره.
    const bookingField=presetId
      ? `<div class="field wide"><label>الحجز</label><div style="padding:10px 12px;border-radius:10px;background:rgba(127,127,127,.12)" dir="ltr">${esc(preset?`${preset.booking_number} — ${preset.customer_name||'حجز مباشر'} — ${preset.trip_number}`:`#${presetId}`)}</div><input type="hidden" name="booking_id" value="${presetId}"></div>`
      : `<div class="field wide"><label>الحجز</label><select name="booking_id" required>${eligible.map(item=>`<option value="${item.id}">${esc(item.booking_number)} — ${esc(item.customer_name||'حجز مباشر')} — ${esc(item.trip_number)}</option>`).join('')}</select></div>`;
    const typeOptions=isAgent
      ? `<option value="cancel">إلغاء حجز</option><option value="route_change">تعديل مسار الرحلة</option><option value="time_change">تعديل وقت الرحلة</option><option value="reschedule">تأجيل الرحلة</option>`
      : `<option value="cancel">إلغاء حجز</option><option value="modify">تعديل المقاعد أو بيانات المسافرين</option><option value="route_change">تعديل مسار الرحلة</option><option value="time_change">تعديل وقت الرحلة</option><option value="reschedule">تأجيل الرحلة</option>`;
    const layer=modal(`<h3>تقديم طلب على الحجز</h3><p class="muted">يُراجع الطلب من الجهة المالكة للحجز وفق السياسة المطبّقة. لا يُنفَّذ أي تغيير على الحجز قبل الموافقة.</p><form id="booking-request-form" class="form-grid">${bookingField}<div class="field"><label>نوع الطلب</label><select name="request_type" required>${typeOptions}</select></div><div class="wide" data-request-dynamic></div><div class="field wide"><label data-reason-label>سبب الطلب</label><textarea name="reason" rows="3" maxlength="500" required placeholder="اكتب سببًا واضحًا للطلب"></textarea></div><div class="modal-actions wide"><button class="btn btn-primary" type="submit">إرسال الطلب</button><button class="btn btn-outline" type="button" data-modal-close>إلغاء</button></div></form>`,'booking-request-dialog');
    const form=$('#booking-request-form',layer);const dynamic=$('[data-request-dynamic]',layer);
    const typeSelect=form.elements['request_type'];const bookingSelect=form.elements['booking_id'];
    const reasonLabel=$('[data-reason-label]',layer);const reasonField=form.elements['reason'];
    if(!state.cities.length){try{await preloadPublic();}catch{}}
    const today=new Date().toISOString().slice(0,10);
    let detail=null,paxCount=0,currentTotal=0,taxRate=0,currentSegmentId=0,policy=null;
    let picked=new Set(),altItems=[],altTripId=0,altSegmentId=0,altAmount=0;
    const seatBlock=(pickerId)=>`<div class="field wide" data-req-seat-block><div class="admin-seat-picker-head"><label>المقاعد في الرحلة المختارة</label><span class="muted" data-req-seat-count>اختر ${paxCount} مقعدًا</span></div><div class="admin-seat-picker" data-req-seat-picker="${pickerId}"><span class="muted">جارٍ تحميل المقاعد…</span></div></div>`;
    const bindSeatPicker=async(pickerId,tripId,segmentId)=>{
      picked=new Set();
      const picker=dynamic.querySelector(`[data-req-seat-picker="${pickerId}"]`);
      if(!picker)return;
      const countEl=picker.closest('[data-req-seat-block]')?.querySelector('[data-req-seat-count]');
      const updateCount=()=>{if(countEl)countEl.textContent=`${picked.size}/${paxCount} مقعد مختار`;};
      if(!tripId||!segmentId){picker.innerHTML='<span class="muted">لا يتوفر مقطع لهذه الرحلة.</span>';return;}
      picker.innerHTML='<span class="muted">جارٍ تحميل المقاعد…</span>';
      try{
        const data=await api(`trips/${tripId}/seats?segment_id=${segmentId}`);
        const seats=data.items||[];
        picker.innerHTML=seats.length?seats.map(seat=>`<button type="button" class="seat-card ${Number(seat.is_booked)?'busy':''}" data-req-seat="${esc(seat.seat_code)}" ${Number(seat.is_booked)?'disabled':''}><span class="seat-card-icon"><i class="bi bi-person-fill"></i></span><span class="seat-card-number">${esc(seatLabel(seat.seat_code))}</span><span class="seat-card-state">${Number(seat.is_booked)?'محجوز':'متاح'}</span></button>`).join(''):'<span class="muted">لا توجد مقاعد لهذه الرحلة.</span>';
        picker.querySelectorAll('[data-req-seat]').forEach(button=>button.addEventListener('click',()=>{const code=button.dataset.reqSeat;if(picked.has(code)){picked.delete(code);button.classList.remove('selected');}else if(picked.size<paxCount){picked.add(code);button.classList.add('selected');}else{showToast(`يمكنك اختيار ${paxCount} مقعد فقط.`,'error');return;}updateCount();}));
        updateCount();
      }catch(error){picker.innerHTML=`<span class="status rejected">${esc(error.message)}</span>`;}
    };
    const feeFor=(type)=>type==='route_change'?Number(policy?.route_change_fee_amount||0):Number(policy?.reschedule_fee_amount||0);
    const bookingInfoBlock=()=>{
      if(!detail)return '';
      const seg=(detail.segments&&detail.segments[0])||{};
      const pax=(detail.passengers||[]).map(passenger=>`${esc(passenger.full_name_ar||'—')} (${esc(seatLabel(passenger.seat_code))})`).join('، ')||'—';
      return `<div class="panel" style="margin:0 0 12px"><div class="panel-head"><h3>بيانات الحجز الحالي</h3></div><div class="panel-body"><div class="booking-detail-grid"><div><span>رقم الحجز</span><strong dir="ltr">${esc(detail.booking_number||'—')}</strong></div><div><span>رقم الرحلة</span><strong dir="ltr">${esc(detail.trip_number||'—')}</strong></div><div><span>المسار</span><strong>${esc(seg.origin_name_ar||'—')} ← ${esc(seg.destination_name_ar||'—')}</strong></div><div><span>موعد الانطلاق</span><strong>${esc(dateTime(detail.departure_at))}</strong></div><div><span>المسافرون</span><strong>${pax}</strong></div><div><span>إجمالي المبلغ</span><strong>${money(detail.total_amount,detail.currency_symbol)}</strong></div></div></div></div>`;
    };
    const cancelBlock=()=>{
      const amount=Number(detail?.total_amount||0);
      const symbol=detail?.currency_symbol||'';
      const percent=Number(policy?.cancellation_fee_percent||0);
      const fixed=Number(policy?.cancellation_fee_fixed||0);
      const penalty=Math.min(amount,Math.round((amount*(percent/100)+fixed)*100)/100);
      const refund=Math.max(0,Math.round((amount-penalty)*100)/100);
      const source=policy?(policy.source==='company'?'سياسة الشركة':'سياسة المنصة العامة'):'غير متاحة';
      const allowed=Number(policy?.allow_cancel??1)===1;
      const terms=policy?.terms_ar?`<p class="muted" style="margin-top:8px">${esc(policy.terms_ar)}</p>`:'';
      return `<div class="panel"><div class="panel-head"><h3>سياسة الإلغاء المطبّقة (${esc(source)})</h3></div><div class="panel-body"><div class="booking-detail-grid"><div><span>نسبة الغرامة</span><strong>${percent}%</strong></div><div><span>غرامة ثابتة</span><strong>${money(fixed,symbol)}</strong></div><div><span>رسوم الإلغاء المتوقعة</span><strong>${money(penalty,symbol)}</strong></div><div><span>المبلغ المتوقع استرداده</span><strong>${money(refund,symbol)}</strong></div><div><span>أقل مدة قبل السفر</span><strong>${Number(policy?.cancel_min_hours_before||0)} ساعة</strong></div></div>${terms}<p class="muted" style="margin-top:6px">تُعاد احتساب الرسوم والمسترد في النظام عند المراجعة والتنفيذ.</p>${allowed?'':'<p class="status rejected">سياسة الشركة لا تسمح بالإلغاء على هذا الحجز.</p>'}</div></div>`;
    };
    const altSearchBlock=(type)=>{
      const seg=(detail&&detail.segments&&detail.segments[0])||{};
      const originDefault=Number(seg.origin_city_id||0);
      const destDefault=Number(seg.destination_city_id||0);
      const depDate=(detail?.departure_at||'').slice(0,10)||today;
      const lockCities=type!=='route_change'&&originDefault>0&&destDefault>0;
      const lockDate=type==='time_change'&&!!depDate;
      const originField=lockCities
        ? `<div class="field"><label>مدينة الانطلاق</label><input value="${esc(seg.origin_name_ar||'—')}" disabled><input type="hidden" name="alt_origin" value="${originDefault}"></div>`
        : `<div class="field"><label>مدينة الانطلاق</label><select name="alt_origin">${cityOptions(originDefault)}</select></div>`;
      const destField=lockCities
        ? `<div class="field"><label>مدينة الوصول</label><input value="${esc(seg.destination_name_ar||'—')}" disabled><input type="hidden" name="alt_dest" value="${destDefault}"></div>`
        : `<div class="field"><label>مدينة الوصول</label><select name="alt_dest">${cityOptions(destDefault)}</select></div>`;
      const dateField=lockDate
        ? `<div class="field"><label>تاريخ السفر</label><input value="${esc(depDate)}" disabled><input type="hidden" name="alt_date" value="${esc(depDate)}"></div>`
        : `<div class="field"><label>${type==='reschedule'?'التاريخ الجديد':'تاريخ السفر'}</label><input type="date" name="alt_date" value="${esc(depDate)}"></div>`;
      return `<div class="form-grid">${originField}${destField}${dateField}<div class="field agent-trip-search-action"><label>&nbsp;</label><button type="button" class="btn btn-outline" data-alt-search>بحث الرحلات المتاحة</button></div><div class="field wide"><label>${type==='time_change'?'الموعد البديل':'الرحلة البديلة'}</label><div class="alt-trip-results" data-alt-results>${empty('ابحث عن الرحلات المتاحة ثم اختر الرحلة البديلة من البطاقات.')}</div></div><div class="wide" data-alt-selected></div><div class="wide" data-req-price-summary></div></div>`;
    };
    // يعرض الرحلة البديلة كمخطط المقاعد الحقيقي نفسه المستخدم في واجهة العميل ولوحة الوكيل
    // (إعادة استخدام seatMapShellMarkup/seatLayoutRowsMarkup/seatButtonMarkup دون تكرار المكوّنات).
    const renderAltSeats=async(trip,segmentId)=>{
      const host=dynamic.querySelector('[data-alt-seat]');
      const countEl=dynamic.querySelector('[data-alt-seat-count]');
      picked=new Set();
      if(!host)return;
      host.innerHTML='<span class="muted">جارٍ تحميل المقاعد…</span>';
      try{
        const data=await api(`trips/${trip.id}/seats?segment_id=${segmentId}`);
        const seats=data.items||[];
        if(!seats.length){host.innerHTML='<span class="muted">لا توجد مقاعد لهذه الرحلة.</span>';return;}
        const ordered=[...seats].sort((a,b)=>Number(a.seat_row||0)-Number(b.seat_row||0)||String(a.seat_code).localeCompare(String(b.seat_code)));
        const available=seats.filter(seat=>Number(seat.is_booked)!==1&&!(seat.seat_is_available!==undefined&&Number(seat.seat_is_available)===0)).length;
        const updateCount=()=>{if(countEl)countEl.textContent=`${available} مقعد متاح · ${picked.size}/${paxCount} مختار`;};
        host.innerHTML=`${seatMapShellMarkup(seatLayoutRowsMarkup(ordered,seatButtonMarkup))}<div class="legend seat-legend"><span><i class="dot available-dot"></i>متاح</span><span class="seat-gender-legend"><i class="dot" style="background:#1f9cf0"></i>ذكر</span><span class="seat-gender-legend"><i class="dot" style="background:#ef5a94"></i>أنثى</span><span><i class="dot busy-dot"></i>محجوز</span><span><i class="dot frozen-dot"></i>غير متاح</span><span><i class="dot selected-dot"></i>اختيارك</span></div>`;
        host.querySelectorAll('[data-seat]').forEach(button=>button.addEventListener('click',()=>{const code=button.dataset.seat;if(picked.has(code)){picked.delete(code);button.classList.remove('selected');button.setAttribute('aria-pressed','false');}else if(picked.size<paxCount){picked.add(code);button.classList.add('selected');button.setAttribute('aria-pressed','true');}else{showToast(`يمكنك اختيار ${paxCount} مقعد فقط.`,'error');return;}updateCount();renderPriceSummary();}));
        updateCount();
      }catch(error){host.innerHTML=`<span class="status rejected">${esc(error.message)}</span>`;}
    };
    const selectAltTrip=(trip,segmentId)=>{
      altTripId=Number(trip.id);altSegmentId=Number(segmentId);altAmount=Number(trip.amount||0);picked=new Set();
      dynamic.querySelectorAll('[data-alt-card]').forEach(card=>card.classList.toggle('is-picked',Number(card.dataset.altCard)===altTripId));
      const host=dynamic.querySelector('[data-alt-selected]');
      if(!host)return;
      host.innerHTML=`<section class="panel alt-selected-panel"><div class="panel-head"><div><h3>الرحلة البديلة المختارة</h3><span class="muted">${esc(trip.company_name||'')} · ${esc(trip.trip_number||'')} · ${esc(dateTime(trip.departure_at))} · ${esc(trip.origin_name||'')} ← ${esc(trip.destination_name||'')}</span></div><span class="status active" data-alt-seat-count>جارٍ تحميل المقاعد…</span></div><div class="panel-body"><div class="alt-seat-host" data-alt-seat><span class="muted">جارٍ تحميل المقاعد…</span></div></div></section>`;
      renderAltSeats(trip,altSegmentId).then(renderPriceSummary);
    };
    // سياق بطاقات الرحلات مُقيَّد بنافذة الطلب (الموجودة خارج #app) لتفادي قراءة عناصر الصفحة الخلفية.
    const altCardContext=()=>({...publicTemplateContext(),root:layer,$:(selector,parent)=>$(selector,parent||layer),$$:(selector,parent)=>$$(selector,parent||layer),state:{...state,search:{...(state.search||{}),trips:altItems,bus_type:''}},chooseTrip:(id,segmentId)=>{const trip=altItems.find(item=>Number(item.id)===Number(id));if(!trip)return;selectAltTrip(trip,Number(segmentId)||Number(trip.segment_id)||0);},viewTrip:()=>showToast('اختر الرحلة من زر «احجز الآن» لعرض مخطط مقاعدها.','info')});
    const bindAltSearch=()=>{
      const tpl=window.RihlaPublicTemplate;
      const resultsHost=dynamic.querySelector('[data-alt-results]');
      dynamic.querySelector('[data-alt-search]')?.addEventListener('click',async()=>{
        const origin=Number(dynamic.querySelector('[name="alt_origin"]')?.value||0);const dest=Number(dynamic.querySelector('[name="alt_dest"]')?.value||0);const date=dynamic.querySelector('[name="alt_date"]')?.value||'';
        if(!origin||!dest||!date)return showToast('اختر مدينتي الانطلاق والوصول وتاريخ السفر.','error');
        if(origin===dest)return showToast('لا يمكن أن تكون مدينة الانطلاق هي مدينة الوصول.','error');
        if(!tpl?.renderTripCard){resultsHost.innerHTML=empty('تعذر تحميل بطاقات الرحلات.');return;}
        altItems=[];altTripId=0;altSegmentId=0;altAmount=0;picked=new Set();
        const selectedHost=dynamic.querySelector('[data-alt-selected]');if(selectedHost)selectedHost.innerHTML='';
        resultsHost.innerHTML=empty('جارٍ البحث في الرحلات المتاحة…');
        try{
          const {items}=await api(`trips/search?origin_city_id=${origin}&destination_city_id=${dest}&date=${encodeURIComponent(date)}`);
          altItems=items||[];
          if(!altItems.length){resultsHost.innerHTML=empty('لا توجد رحلات مطابقة. جرّب تغيير تاريخ السفر أو مدينتي الانطلاق والوصول ثم ابحث مجددًا.');return;}
          const dark=agentThemeIsDark()?' public-dark':'';
          resultsHost.innerHTML=`<div class="alt-trip-embed${dark}" data-agent-booking-surface="1"><div class="rihla-public agent-public-embed"><div class="trip-grid" data-alt-grid>${altItems.map(trip=>tpl.renderTripCard(altCardContext(),trip)).join('')}</div></div></div>`;
          dynamic.querySelectorAll('.approved-trip-card').forEach((card,index)=>{if(altItems[index])card.dataset.altCard=String(altItems[index].id);});
          const altCtx=altCardContext();
          tpl.fixTripCardTimes(altCtx);
          tpl.bindResults(altCtx);
        }catch(error){resultsHost.innerHTML=empty(error.message);showToast(error.message,'error');}
      });
    };
    const renderPriceSummary=()=>{
      const box=dynamic.querySelector('[data-req-price-summary]');if(!box)return;
      if(!altAmount){box.innerHTML='';return;}
      const symbol=detail?.currency_symbol||'';
      const subtotal=altAmount*paxCount;const tax=Math.round(subtotal*(taxRate/100)*100)/100;const total=Math.round((subtotal+tax)*100)/100;const diff=Math.round((total-currentTotal)*100)/100;
      const fee=feeFor(typeSelect.value);
      const extra=Math.round(Math.max(0,diff+fee)*100)/100;
      const refundable=Math.round(Math.max(0,-diff)*100)/100;
      box.innerHTML=`<div class="panel"><div class="panel-body"><div class="summary-row"><span>الإجمالي الجديد المتوقع</span><strong>${money(total,symbol)}</strong></div><div class="summary-row"><span>الإجمالي الحالي</span><strong>${money(currentTotal,symbol)}</strong></div><div class="summary-row"><span>فرق السعر</span><strong>${diff>0?`مبلغ إضافي ${money(diff,symbol)}`:diff<0?`مسترد ${money(Math.abs(diff),symbol)}`:'لا فرق'}</strong></div><div class="summary-row"><span>رسوم التغيير وفق السياسة</span><strong>${money(fee,symbol)}</strong></div><div class="summary-row"><span>المطلوب سداده عند الموافقة</span><strong>${money(extra,symbol)}</strong></div>${refundable>0?`<div class="summary-row"><span>مبلغ قابل للاسترداد</span><strong>${money(refundable,symbol)}</strong></div>`:''}</div></div>`;
    };
    const renderDynamic=()=>{
      const type=typeSelect.value;
      picked=new Set();altItems=[];altTripId=0;altSegmentId=0;altAmount=0;
      if(reasonLabel)reasonLabel.textContent=type==='cancel'?'سبب الإلغاء':'ملاحظات';
      if(reasonField)reasonField.placeholder=type==='cancel'?'اكتب سبب الإلغاء':'اكتب أي ملاحظات إضافية للطلب';
      if(type==='cancel'){
        dynamic.innerHTML=bookingInfoBlock()+cancelBlock();
      }else if(type==='route_change'||type==='time_change'||type==='reschedule'){
        dynamic.innerHTML=bookingInfoBlock()+altSearchBlock(type);
        bindAltSearch();
      }else if(type==='modify'){
        const passengers=detail?.passengers||[];
        const inputs=passengers.length?`<div class="field wide"><label>تعديل بيانات المسافرين</label></div>${passengers.map(passenger=>`<div class="field"><label>الاسم — المقعد ${esc(seatLabel(passenger.seat_code))}</label><input name="passenger_full_${passenger.booking_passenger_id}" value="${esc(passenger.full_name_ar||'')}"></div><div class="field"><label>هاتف المسافر</label><input name="passenger_phone_${passenger.booking_passenger_id}" dir="ltr" value="${esc(passenger.phone||'')}"></div>`).join('')}`:empty('لا توجد بيانات مسافرين قابلة للتعديل.');
        dynamic.innerHTML=inputs+seatBlock('same');
        if(currentSegmentId)bindSeatPicker('same',Number(detail.trip_id),currentSegmentId);
      }else{
        dynamic.innerHTML='<p class="muted">حدّد نوع الطلب لعرض التفاصيل المطلوبة.</p>';
      }
    };
    const loadDetail=async()=>{
      detail=null;paxCount=0;currentTotal=0;taxRate=0;currentSegmentId=0;policy=null;dynamic.innerHTML='';
      const id=Number(bookingSelect.value);if(!id)return;
      try{detail=(await api(`bookings/${id}`)).booking;}catch(error){showToast(error.message,'error');return;}
      paxCount=(detail.passengers||[]).length||1;
      currentTotal=Number(detail.total_amount||0);
      taxRate=Number(detail.tax_rate||0);
      currentSegmentId=Number(detail.segments?.[0]?.route_segment_id||0);
      try{policy=(await api(`fee-policy?booking_id=${id}`)).policy;}catch{policy=null;}
      renderDynamic();
    };
    typeSelect.addEventListener('change',renderDynamic);
    bookingSelect.addEventListener('change',loadDetail);
    form.addEventListener('submit',async(event)=>{
      event.preventDefault();
      const values=Object.fromEntries(new FormData(form));
      const type=values.request_type;const changes={};
      if(type==='route_change'||type==='time_change'||type==='reschedule'){
        if(!altTripId||!altSegmentId){showToast('اختر الرحلة البديلة.','error');return;}
        if(picked.size!==paxCount){showToast(`اختر ${paxCount} مقعدًا في الرحلة البديلة.`,'error');return;}
        changes.new_trip_id=altTripId;changes.new_segment_id=altSegmentId;changes.seats=[...picked];
      }else if(type==='modify'){
        changes.passengers=(detail?.passengers||[]).map(passenger=>({booking_passenger_id:passenger.booking_passenger_id,full_name_ar:values[`passenger_full_${passenger.booking_passenger_id}`]||'',phone:values[`passenger_phone_${passenger.booking_passenger_id}`]||''}));
        if(picked.size){if(picked.size!==paxCount){showToast('يجب اختيار مقعد بديل لكل مسافر.','error');return;}changes.seats=[...picked];}
      }
      const submit=form.querySelector('button[type="submit"]');if(submit){submit.disabled=true;submit.textContent='جارٍ الإرسال…';}
      try{await api('booking-requests',{method:'POST',body:JSON.stringify({booking_id:Number(values.booking_id),request_type:type,reason:values.reason,requested_changes:changes})});closeModal();showToast('تم إرسال الطلب للمراجعة.','success');if(typeof after==='function')after();else loadDashboardPage(state.dashboardPage||'agent_requests');}
      catch(error){showToast(error.message,'error');if(submit){submit.disabled=false;submit.textContent='إرسال الطلب';}}
    });
    $('[data-modal-close]',layer)?.addEventListener('click',closeModal);
    loadDetail();
  }
  async function decideBookingRequest(id, decision, after){
    if(decision==='reject'){
      const layer=modal(`<h3>رفض الطلب</h3><p class="muted">اكتب سبب الرفض ليظهر لمقدّم الطلب.</p><form id="request-reject-form" class="form-grid"><div class="field wide"><label>سبب الرفض</label><textarea name="decision_reason" rows="3" maxlength="500" required></textarea></div><div class="modal-actions wide"><button class="btn btn-danger-outline" type="submit">تأكيد الرفض</button><button class="btn btn-outline" type="button" data-modal-close>إلغاء</button></div></form>`,'request-decision-dialog');
      $('[data-modal-close]',layer)?.addEventListener('click',closeModal);
      $('#request-reject-form',layer)?.addEventListener('submit',async(event)=>{event.preventDefault();const value=String(new FormData(event.currentTarget).get('decision_reason')||'').trim();if(!value)return;try{await api(`booking-requests/${id}/decide`,{method:'POST',body:JSON.stringify({decision:'reject',decision_reason:value})});closeModal();showToast('تم رفض الطلب.','success');if(typeof after==='function')after();}catch(error){showToast(error.message,'error');}});
      return;
    }
    const message={under_review:'وضع الطلب قيد الدراسة؟',approve:'قبول الطلب؟ سيصبح جاهزًا للتنفيذ.'}[decision]||'تأكيد القرار؟';
    if(!(await confirmDialog(message,'قرار الطلب')))return;
    try{await api(`booking-requests/${id}/decide`,{method:'POST',body:JSON.stringify({decision})});showToast('تم تحديث قرار الطلب.','success');if(typeof after==='function')after();}catch(error){showToast(error.message,'error');}
  }
  async function executeBookingRequest(id, after){
    if(!(await confirmDialog('سيتم تنفيذ الطلب على الحجز والتذاكر نهائيًا. هل تريد المتابعة؟','تنفيذ الطلب')))return;
    try{await api(`booking-requests/${id}/execute`,{method:'POST',body:'{}'});showToast('تم تنفيذ الطلب.','success');if(typeof after==='function')after();}catch(error){showToast(error.message,'error');}
  }
  async function adjustPenaltyDialog(id, currentAmount, ticketAmount, symbol, after){
    const max=ticketAmount>0?ticketAmount:null;
    const current=Number.isFinite(Number(currentAmount))?Number(currentAmount):0;
    const layer=modal(`<h3>تعديل الغرامة المعتمدة</h3><p class="muted">يُحدَّد المبلغ النهائي للغرامة ويُعاد احتساب المسترد (لعمليات الإلغاء/الاسترداد/عدم الحضور)، مع تسجيل السبب في سجل التدقيق.</p><form id="adjust-penalty-form" class="form-grid"><div class="field"><label>الغرامة المعتمدة ${symbol?`(${esc(symbol)})`:''}</label><input type="number" name="approved_penalty_amount" min="0" ${max!==null?`max="${max}"`:''} step="0.01" value="${current}" required></div><div class="field wide"><label>سبب تعديل الغرامة</label><textarea name="penalty_adjustment_reason" rows="3" maxlength="500" required placeholder="اذكر سبب اعتماد هذه القيمة (3 أحرف على الأقل)."></textarea></div><div class="modal-actions wide"><button class="btn btn-primary" type="submit">حفظ الغرامة المعتمدة</button><button class="btn btn-outline" type="button" data-modal-close>إلغاء</button></div></form>`,'penalty-adjust-dialog');
    $('[data-modal-close]',layer)?.addEventListener('click',closeModal);
    $('#adjust-penalty-form',layer)?.addEventListener('submit',async(event)=>{
      event.preventDefault();
      const form=new FormData(event.currentTarget);
      const reason=String(form.get('penalty_adjustment_reason')||'').trim();
      if(reason.length<3){showToast('سبب تعديل الغرامة إلزامي (3 أحرف على الأقل).','error');return;}
      const submit=event.currentTarget.querySelector('button[type="submit"]');
      if(submit)submit.disabled=true;
      try{
        await api(`booking-requests/${id}/adjust-penalty`,{method:'POST',body:JSON.stringify({approved_penalty_amount:Number(form.get('approved_penalty_amount')),penalty_adjustment_reason:reason})});
        showToast('تم اعتماد الغرامة المحدّثة.','success');
        await showBookingRequestDetail(id,after);
      }catch(error){showToast(error.message,'error');if(submit)submit.disabled=false;}
    });
  }
  async function showBookingRequestDetail(id, after){
    try{
      const {request}=await api(`booking-requests/${id}`);
      const permissions=state.user?.permissions||[];
      const canManage=role==='admin'&&(Boolean(state.user?.roles?.includes('super_admin'))||permissions.includes('manage_agent_requests')||permissions.includes('approve_agent_requests')||permissions.includes('manage_platform_requests'));
      const backTo=()=>{closeModal();if(typeof after==='function')after();else loadDashboardPage(state.dashboardPage||'agent_requests');};
      const logs=(request.logs||[]).map(log=>`<div class="summary-row"><span><b>${esc(requestActionLabel(log.action))}</b><br><small class="muted">${esc(log.notes||'—')} — ${esc(log.actor_name||'النظام')}</small></span><span><small class="muted">${esc(dateTime(log.created_at))}</small></span></div>`).join('')||empty('لا يوجد سجل.');
      const symbol=request.currency_symbol||'';
      const changesMarkup=requestedChangesMarkup(request);
      const companyMarkup=requestCompanyMarkup(request);
      const commissionMarkup=requestCommissionMarkup(request);
      const computedPenalty=Number(request.computed_penalty_amount??request.penalty_amount??0);
      const approvedPenalty=request.approved_penalty_amount==null?null:Number(request.approved_penalty_amount);
      const canAdjustPenalty=canManage||permissions.includes('adjust_approved_penalty');
      const penaltyAdjustable=['new','under_review','approved'].includes(String(request.status));
      const penaltyMarkup=`<div class="panel" style="margin-top:12px"><div class="panel-head"><div><h3>الغرامة المعتمدة</h3><span class="muted">يُحدَّد المبلغ النهائي هنا، ويُعاد احتساب المسترد عند الإلغاء/الاسترداد/عدم الحضور.</span></div>${canAdjustPenalty&&penaltyAdjustable?`<button class="btn btn-outline btn-sm" type="button" data-request-adjust-penalty>تعديل الغرامة المعتمدة</button>`:''}</div><div class="panel-body"><div class="booking-detail-grid"><div><span>الغرامة المحسوبة (السياسة)</span><strong>${money(computedPenalty,symbol)}</strong></div><div><span>الغرامة المعتمدة</span><strong>${approvedPenalty==null?'—':money(approvedPenalty,symbol)}</strong></div>${request.applied_tier_label?`<div><span>الشريحة المطبّقة</span><strong>${esc(request.applied_tier_label)}</strong></div>`:''}${request.remaining_hours!=null?`<div><span>الساعات المتبقية وقت الطلب</span><strong>${esc(request.remaining_hours)}</strong></div>`:''}${Number(request.commission_due_amount)>0?`<div><span>عمولة الوكيل</span><strong>${money(request.commission_due_amount,symbol)}</strong></div>`:''}</div>${request.penalty_adjustment_reason?`<p class="muted" style="margin-top:8px">سبب تعديل الغرامة: ${esc(request.penalty_adjustment_reason)}${request.penalty_adjusted_at?` — ${esc(dateTime(request.penalty_adjusted_at))}`:''}</p>`:''}</div></div>`;
      const tripMarkup=request.trip?`<div><span>الرحلة الحالية</span><strong dir="ltr">${esc(request.trip.trip_number||'—')}</strong><small class="booking-route-hint">${esc(request.trip.origin_name||'')}${request.trip.origin_name?' ← ':''}${esc(request.trip.destination_name||'')}</small></div>`:'';
      const actions=canManage?(['new','under_review'].includes(String(request.status))?`<div class="modal-actions"><button class="btn btn-outline" type="button" data-request-decide="under_review">قيد الدراسة</button><button class="btn btn-primary" type="button" data-request-decide="approve">قبول</button><button class="btn btn-danger-outline" type="button" data-request-decide="reject">رفض</button></div>`:String(request.status)==='approved'?`<div class="modal-actions"><button class="btn btn-primary" type="button" data-request-execute>تنفيذ الطلب</button></div>`:''):'';
      const layer=modal(`<h3>تفاصيل الطلب ${esc(request.request_number)}</h3><p>${bookingRequestStatusBadge(request.status)} · ${esc(bookingRequestTypeLabel(request.request_type))}</p><div class="booking-detail-grid"><div><span>الحجز</span><strong dir="ltr">${esc(request.booking_number||'—')}</strong></div><div><span>قيمة التذكرة</span><strong>${money(request.ticket_amount,symbol)}</strong></div><div><span>نسبة الغرامة</span><strong>${esc(request.penalty_rate)}%</strong></div><div><span>الغرامة</span><strong>${money(request.penalty_amount,symbol)}</strong></div><div><span>المسترد</span><strong>${money(request.refund_amount,symbol)}</strong></div><div><span>فرق السعر</span><strong>${money(request.price_difference,symbol)}</strong></div>${Number(request.extra_amount)>0?`<div><span>مبلغ إضافي مطلوب</span><strong>${money(request.extra_amount,symbol)}</strong></div>`:''}${Number(request.refundable_amount)>0?`<div><span>مبلغ مسترد إضافي</span><strong>${money(request.refundable_amount,symbol)}</strong></div>`:''}<div><span>حالة الاسترداد</span><strong>${esc(refundStatusLabel(request.refund_status))}</strong></div>${tripMarkup}<div><span>تاريخ التقديم</span><strong>${esc(dateTime(request.created_at))}</strong></div><div><span>آخر تحديث</span><strong>${esc(dateTime(request.updated_at))}</strong></div></div><div class="panel" style="margin-top:12px"><div class="panel-head"><h3>ملخص الحجز</h3></div><div class="panel-body">${esc(request.current_summary||'—')}</div></div><div class="panel" style="margin-top:12px"><div class="panel-head"><h3>سبب الطلب</h3></div><div class="panel-body">${esc(request.reason||'—')}${request.decision_reason?`<p class="muted">قرار الإدارة: ${esc(request.decision_reason)}</p>`:''}</div></div><div class="panel" style="margin-top:12px"><div class="panel-head"><h3>التغييرات المطلوبة</h3></div><div class="panel-body">${changesMarkup}</div></div>${companyMarkup}${commissionMarkup}<div class="panel" style="margin-top:12px"><div class="panel-head"><h3>سجل الطلب</h3></div><div class="panel-body">${logs}</div></div>${penaltyMarkup}${actions}`,'booking-request-detail');
      $$('[data-request-decide]',layer).forEach(button=>button.addEventListener('click',()=>decideBookingRequest(id,button.dataset.requestDecide,backTo)));
      $('[data-request-execute]',layer)?.addEventListener('click',()=>executeBookingRequest(id,backTo));
      $('[data-request-adjust-penalty]',layer)?.addEventListener('click',()=>adjustPenaltyDialog(id,approvedPenalty??computedPenalty,Number(request.ticket_amount||0),symbol,after));
    }catch(error){showToast(error.message,'error');}
  }
  async function dashboardAgentReports(host){
    const {report}=await api('booking-requests/report');
    const summary=(object)=>Object.entries(object||{}).map(([key,value])=>`${esc(bookingRequestStatus(key))}: ${value}`).join(' · ')||'—';
    const typeSummary=(object)=>Object.entries(object||{}).map(([key,value])=>`${esc(bookingRequestTypeLabel(key))}: ${value}`).join(' · ')||'—';
    const items=report.items||[];
    host.innerHTML=`${dashTitle('تقارير الطلبات','ملخص وتفصيل طلبات الإلغاء والتعديل وتغيير المسار.',tableToolsMarkup())}${stats([{l:'إجمالي الطلبات',v:report.total,i:'⇄',c:'#3b82f6'},{l:'إجمالي الغرامات',v:report.total_penalty_amount,i:'⚖',c:'#f59e0b'},{l:'إجمالي المسترد',v:report.total_refund_amount,i:'↩',c:'#10b981'},{l:'إجمالي قيمة التذاكر',v:report.total_ticket_amount,i:'▤',c:'#06b6d4'}])}<div class="dash-grid" style="margin-top:18px"><section class="panel"><div class="panel-head"><h3>حسب الحالة</h3></div><div class="panel-body">${summary(report.by_status)}</div></section><section class="panel"><div class="panel-head"><h3>حسب النوع</h3></div><div class="panel-body">${typeSummary(report.by_type)}</div></section></div><section class="panel" style="margin-top:18px"><div class="panel-head"><h3>تفصيل الطلبات</h3></div><div class="panel-body"><div class="table-scroll"><table class="data-table"><thead><tr><th>رقم الطلب</th><th>النوع</th><th>الحجز</th><th>الغرامة</th><th>المسترد</th><th>الحالة</th><th>التاريخ</th></tr></thead><tbody>${items.length?items.map(item=>`<tr><td dir="ltr">${esc(item.request_number)}</td><td>${esc(bookingRequestTypeLabel(item.request_type))}</td><td dir="ltr">${esc(item.booking_number)}</td><td>${money(item.penalty_amount,item.currency_symbol)}</td><td>${money(item.refund_amount,item.currency_symbol)}</td><td>${bookingRequestStatusBadge(item.status)}</td><td>${esc(dateTime(item.created_at))}</td></tr>`).join(''):`<tr><td colspan="7">${empty('لا توجد بيانات.')}</td></tr>`}</tbody></table></div></div></section>`;
    bindTableTools(host,'agent-report-requests.csv','تقارير الطلبات');
  }
  // ===== سياسات الغرامات والرسوم: أنواع العمليات + حقول كل قسم =====
  const feeRequestTypes=[['cancel','إلغاء الحجز'],['modify','تعديل الحجز'],['route_change','تغيير المسار'],['time_change','تعديل وقت الرحلة'],['reschedule','تأجيل الرحلة'],['no_show','عدم الحضور'],['refund','الاسترداد المالي']];
  const toInputDateTime=(value)=>{const raw=String(value||'').trim();if(!raw)return '';const norm=raw.replace('T',' ').replace(' ','T');return norm.length>=16?norm.slice(0,16):norm;};
  const feeText=(fields,key,label,placeholder,rows)=>rows?`<div class="field wide"><label>${label}</label><textarea name="${key}" rows="${rows}" maxlength="1200" ${placeholder?`placeholder="${esc(placeholder)}"`:''}>${esc(fields?.[key]||'')}</textarea></div>`:`<div class="field"><label>${label}</label><input type="text" name="${key}" maxlength="191" value="${esc(fields?.[key]||'')}" ${placeholder?`placeholder="${esc(placeholder)}"`:''}></div>`;
  const feeNumber=(fields,key,label,opts={})=>`<div class="field"><label>${label}</label><input type="number" name="${key}" min="${opts.min??0}" ${opts.max!==undefined?`max="${opts.max}"`:''} step="${opts.step||'0.01'}" value="${fields?.[key]==null?'':esc(fields[key])}"></div>`;
  const feeDateTime=(fields,key,label)=>`<div class="field"><label>${label}</label><input type="datetime-local" name="${key}" value="${esc(toInputDateTime(fields?.[key]))}"></div>`;
  const feeCheckbox=(fields,key,label,def=0)=>`<label class="check-field"><input type="checkbox" name="${key}" value="1" ${Number(fields?.[key]??def)?'checked':''}> ${label}</label>`;
  const feeSelectField=(fields,key,label,options,fallback)=>`<div class="field"><label>${label}</label><select name="${key}">${options.map(([val,text])=>`<option value="${val}" ${String(fields?.[key]??fallback)===val?'selected':''}>${text}</option>`).join('')}</select></div>`;
  // أقسام سياسة الغرامات: تُبنى الحقول لكل قسم على حدة ثم تُجمَّع مع عناوين واضحة.
  const feePolicySections=[['general','البيانات العامة للسياسة'],['cancel','سياسة إلغاء الحجز'],['modify','سياسة تعديل الحجز'],['route_change','سياسة تغيير المسار'],['no_show','سياسة عدم الحضور'],['refund','سياسة الاسترداد المالي']];
  function feePolicyFields(fields,currencies){return feePolicySections.map(([id,label])=>`<div class="fee-policy-section-heading wide"><h4>${label}</h4></div>`+feePolicySectionFields(fields,id,currencies||[])).join('');}
  function feePolicySectionFields(fields,section,currencies){
    const f=fields||{};
    if(section==='general'){
      const currencyField=Array.isArray(currencies)&&currencies.length
        ? feeSelectField(f,'currency_id','العملة',[['','— عملة الحجز/المنصة —'],...currencies.map(c=>[String(c.id),String(c.name_ar||c.code||c.id)])],'')
        : `<div class="field"><label>معرّف العملة (اختياري)</label><input type="number" name="currency_id" min="0" value="${f.currency_id==null?'':esc(f.currency_id)}"></div>`;
      return feeText(f,'policy_name','اسم السياسة','مثال: سياسة غرامات 2026')
        +feeDateTime(f,'effective_from','تاريخ بداية التطبيق')
        +feeDateTime(f,'effective_to','تاريخ انتهاء التطبيق (اختياري)')
        +feeCheckbox(f,'is_active','تفعيل السياسة',1)
        +feeNumber(f,'min_penalty','الحد الأدنى للغرامة')
        +feeNumber(f,'max_penalty','الحد الأعلى للغرامة (اختياري)')
        +feeCheckbox(f,'requires_approval','تتطلب موافقة الإدارة')
        +currencyField
        +feeText(f,'policy_description','وصف السياسة','',2)
        +feeText(f,'notes_ar','ملاحظات إضافية','',2)
        +feeText(f,'terms_ar','الشروط والأحكام','',2);
    }
    if(section==='cancel'){
      return feeCheckbox(f,'allow_cancel','السماح بالإلغاء',1)
        +feeNumber(f,'free_period_hours','فترة الإلغاء المجاني',{step:'1'})
        +feeSelectField(f,'free_period_unit','وحدة الفترة المجانية',[['hours','ساعات'],['days','أيام']],'hours')
        +feeSelectField(f,'cancel_calc_method','طريقة احتساب الغرامة',[['percent','نسبة مئوية'],['fixed','مبلغ ثابت'],['both','النسبة + المبلغ الثابت']],'both')
        +`<div class="field" data-calc-method="percent"><label>نسبة الغرامة %</label><input type="number" name="cancellation_fee_percent" min="0" max="100" step="0.001" value="${f.cancellation_fee_percent==null?'':esc(f.cancellation_fee_percent)}"></div>`
        +`<div class="field" data-calc-method="fixed"><label>مبلغ الغرامة الثابت</label><input type="number" name="cancellation_fee_fixed" min="0" step="0.01" value="${f.cancellation_fee_fixed==null?'':esc(f.cancellation_fee_fixed)}"></div>`
        +feeNumber(f,'cancel_min_hours_before','آخر موعد مسموح للإلغاء (ساعة قبل الرحلة)',{step:'1'})
        +`<p class="muted wide">تُطبَّق الفترة المجانية عند بلوغ مدتها أو أكثر قبل الرحلة (الحد الأدنى شامل).</p>`;
    }
    if(section==='modify'){
      return feeCheckbox(f,'allow_modify','السماح بتعديل الحجز',1)
        +feeNumber(f,'modification_fee_amount','رسوم التعديل الثابتة')
        +feeNumber(f,'allow_modify_count','عدد مرات التعديل المسموح بها',{step:'1'})
        +feeNumber(f,'modify_min_hours_before','أقل مدة للتعديل (ساعة قبل الرحلة)',{step:'1'})
        +feeNumber(f,'modify_last_hours_before','آخر موعد مسموح للتعديل (ساعة قبل الرحلة)',{step:'1'})
        +feeCheckbox(f,'allow_reschedule','السماح بتعديل الوقت/التأجيل',1)
        +feeNumber(f,'reschedule_fee_amount','رسوم تعديل الوقت/التأجيل')
        +feeNumber(f,'reschedule_min_hours_before','أقل مدة لتعديل الوقت/التأجيل (ساعة)',{step:'1'});
    }
    if(section==='route_change'){
      return feeCheckbox(f,'allow_route_change','السماح بتغيير المسار',1)
        +feeNumber(f,'route_change_fee_amount','رسوم تغيير المسار')
        +feeNumber(f,'route_change_last_hours_before','آخر موعد مسموح لتغيير المسار (ساعة قبل الرحلة)',{step:'1'})
        +`<p class="muted wide">يُحتسب فرق سعر التذكرة منفصلًا عن غرامة تغيير المسار ويُوضَّح كل مكوّن على حدة.</p>`;
    }
    if(section==='no_show'){
      return feeCheckbox(f,'no_show_enabled','تفعيل سياسة عدم الحضور',0)
        +feeNumber(f,'no_show_fee_percent','نسبة الغرامة %',{max:100,step:'0.001'})
        +feeNumber(f,'no_show_fee_fixed','مبلغ الغرامة الثابت')
        +feeNumber(f,'no_show_non_refundable_percent','نسبة المبلغ غير المسترد %',{max:100,step:'0.001'})
        +feeCheckbox(f,'no_show_requires_approval','تتطلب موافقة الإدارة')
        +`<p class="muted wide">لا يُعتبر العميل غير حاضر تلقائيًا؛ يُسجَّل الطلب ويُراجع إداريًا قبل أي تنفيذ.</p>`;
    }
    if(section==='refund'){
      return feeCheckbox(f,'refund_enabled','تفعيل الاسترداد المالي',0)
        +feeNumber(f,'refund_period_hours','الفترة المسموح فيها بالاسترداد (ساعة)',{step:'1'})
        +feeNumber(f,'refund_fee_percent','رسوم الاسترداد %',{max:100,step:'0.001'})
        +feeNumber(f,'refund_fee_fixed','رسوم الاسترداد الثابتة')
        +feeNumber(f,'refund_min_fee','الحد الأدنى للرسوم')
        +feeNumber(f,'refund_max_fee','الحد الأعلى للرسوم (اختياري)')
        +feeNumber(f,'refund_processing_days','مدة معالجة الاسترداد (يوم)',{step:'1',max:365})
        +feeText(f,'refund_method','وسيلة الاسترداد','مثال: تحويل بنكي')
        +feeCheckbox(f,'refund_requires_approval','يتطلب موافقة الإدارة')
        +`<p class="muted wide">لا تُحتسب غرامة الإلغاء ورسوم الاسترداد مرتين على العملية نفسها.</p>`;
    }
    return '';
  }
  function feePolicyBody(form){const data=new FormData(form);const body=Object.fromEntries(data);['allow_cancel','allow_modify','allow_route_change','allow_reschedule'].forEach(key=>body[key]=data.get(key)==='1');['cancellation_fee_percent','cancellation_fee_fixed','modification_fee_amount','route_change_fee_amount','reschedule_fee_amount','cancel_min_hours_before','modify_min_hours_before','reschedule_min_hours_before'].forEach(key=>body[key]=Number(body[key]||0));return body;}
  const feeTierMethodOptions=[['percent','نسبة مئوية'],['fixed','مبلغ ثابت'],['free','مجاني']];
  function feeTierRowMarkup(tier={}){
    return `<tr class="fee-tier-row"><td><input type="number" min="0" step="0.01" class="fee-tier-from" value="${tier.hours_from==null?'':esc(tier.hours_from)}"></td><td><input type="number" min="0" step="0.01" class="fee-tier-to" value="${tier.hours_to==null?'':esc(tier.hours_to)}" placeholder="— مفتوحة —"></td><td><select class="fee-tier-method">${feeTierMethodOptions.map(([v,l])=>`<option value="${v}" ${tier.calc_method===v?'selected':''}>${l}</option>`).join('')}</select></td><td><input type="number" min="0" max="100" step="0.001" class="fee-tier-percent" value="${tier.fee_percent==null?'':esc(tier.fee_percent)}"></td><td><input type="number" min="0" step="0.01" class="fee-tier-fixed" value="${tier.fee_fixed==null?'':esc(tier.fee_fixed)}"></td><td><input type="text" class="fee-tier-notes" maxlength="200" value="${esc(tier.notes_ar||'')}"></td><td><button type="button" class="btn btn-danger-outline btn-sm" data-tier-remove>حذف</button></td></tr>`;
  }
  function collectTierRows(tbody){
    return [...tbody.querySelectorAll('.fee-tier-row')].map(row=>{
      const to=row.querySelector('.fee-tier-to').value.trim();
      const method=row.querySelector('.fee-tier-method').value;
      return {
        hours_from:Number(row.querySelector('.fee-tier-from').value||0),
        hours_to:to===''?null:Number(to),
        calc_method:method,
        fee_percent:method==='percent'?Number(row.querySelector('.fee-tier-percent').value||0):0,
        fee_fixed:method==='fixed'?Number(row.querySelector('.fee-tier-fixed').value||0):0,
        is_free:method==='free'?1:0,
        notes_ar:row.querySelector('.fee-tier-notes').value.trim()||null
      };
    });
  }
  async function dashboardFeePolicy(host){
    const permissions=state.user?.permissions||[];
    const isSuper=Boolean(state.user?.roles?.includes('super_admin'));
    const canPlatform=isSuper||permissions.includes('manage_platform_policies');
    const canCompany=isSuper||permissions.includes('manage_fee_policies');
    const canViewLog=isSuper||['view_penalties_log','manage_agent_requests','manage_platform_requests'].some(permission=>permissions.includes(permission));
    let companies=[],currencies=[],resolvedCompanyId=null;
    if(isSuper){try{companies=(await api('companies')).items||[];}catch{}}
    try{currencies=(await api('admin/references/currencies')).items||[];}catch{currencies=[];}
    try{resolvedCompanyId=(await api('fee-policy')).policy.company_id??null;}catch{resolvedCompanyId=null;}
    let companyId=isSuper?(companies[0]?.id||resolvedCompanyId||null):resolvedCompanyId;
    let tab='platform';
    const tabs=[['platform','السياسة العامة'],['company','سياسات الشركات'],['tiers','الشرائح الزمنية'],...(canViewLog?[['log','سجل الغرامات']]:[])];
    host.innerHTML=`${dashTitle('السياسات المالية للغرامات','حدّد رسوم الإلغاء والتعديل وتغيير المسار وعدم الحضور والاسترداد وشرائحها الزمنية. مثال: قيمة 10,000 وغرامة 10% = 1,000 والمسترد 9,000.')}<div class="fee-policy-tabs" role="tablist">${tabs.map(([id,label])=>`<button type="button" role="tab" class="fee-policy-tab ${id===tab?'active':''}" data-fee-tab="${id}">${label}</button>`).join('')}</div><div id="fee-policy-panel"></div>`;
    const panelHost=$('#fee-policy-panel',host);
    const companyOptions=(selected)=>companies.map(company=>`<option value="${company.id}" ${String(selected)===String(company.id)?'selected':''}>${esc(company.trade_name)}</option>`).join('');
    const renderPlatformPolicy=async()=>{
      const policy=(await api('fee-policy')).policy;
      panelHost.innerHTML=`<section class="panel"><div class="panel-head"><div><h3>السياسة العامة للمنصة</h3><span class="muted">تُطبَّق على أي شركة لا تملك سياسة خاصة مفعّلة.</span></div><span class="status active">المصدر: عام</span></div><div class="panel-body"><form id="platform-fee-form" class="form-grid">${feePolicyFields(policy.platform,currencies)}${canPlatform?'<div class="modal-actions wide"><button class="btn btn-primary" type="submit">حفظ السياسة العامة</button></div>':'<p class="muted wide">لا تملك صلاحية تعديل السياسة العامة.</p>'}</form></div></section>`;
      $('#platform-fee-form',panelHost)?.addEventListener('submit',async(event)=>{event.preventDefault();if(!canPlatform)return;const submit=event.currentTarget.querySelector('button[type="submit"]');if(submit)submit.disabled=true;try{await api('platform/fee-policy',{method:'PUT',body:JSON.stringify(feePolicyBody(event.currentTarget))});showToast('تم حفظ السياسة العامة.','success');await renderPlatformPolicy();}catch(error){showToast(error.message,'error');if(submit)submit.disabled=false;}});
    };
    const renderCompanyPolicy=async()=>{
      if(isSuper&&!companyId){
        panelHost.innerHTML=`<section class="panel"><div class="panel-body"><div class="field" style="max-width:340px"><label>اختر الشركة</label><select id="fee-company-select"><option value="">— اختر الشركة —</option>${companyOptions(null)}</select></div>${empty('اختر شركة لعرض وإدارة سياستها المالية.')}</div></section>`;
        $('#fee-company-select',panelHost)?.addEventListener('change',event=>{companyId=Number(event.currentTarget.value)||null;renderCompanyPolicy();});
        return;
      }
      let companyPolicy=null;
      try{companyPolicy=(await api(`fee-policy${companyId?`?company_id=${companyId}`:''}`)).policy;}catch{}
      const source=(companyPolicy&&companyPolicy.company)?companyPolicy.company:(companyPolicy||{});
      const hasCustom=Boolean(companyPolicy&&companyPolicy.company);
      panelHost.innerHTML=`<section class="panel"><div class="panel-head"><div><h3>سياسة الشركة</h3><span class="muted">${hasCustom?'سياسة مخصّصة مفعّلة لهذه الشركة':'لا توجد سياسة مخصّصة — تُطبَّق السياسة العامة'}</span></div><span class="status ${hasCustom?'active':'pending'}">المصدر: ${hasCustom?'الشركة':'عام'}</span></div><div class="panel-body">${isSuper?`<div class="field" style="max-width:340px;margin-bottom:12px"><label>اختر الشركة</label><select id="fee-company-select"><option value="">— اختر الشركة —</option>${companyOptions(companyId)}</select></div>`:''}<form id="company-fee-form" class="form-grid">${feePolicyFields(source,currencies)}${canCompany?'<div class="modal-actions wide"><button class="btn btn-primary" type="submit">حفظ سياسة الشركة</button></div>':'<p class="muted wide">لا تملك صلاحية تعديل سياسة الشركة.</p>'}</form></div></section>`;
      $('#fee-company-select',panelHost)?.addEventListener('change',event=>{companyId=Number(event.currentTarget.value)||null;renderCompanyPolicy();});
      $('#company-fee-form',panelHost)?.addEventListener('submit',async(event)=>{event.preventDefault();if(!canCompany)return;if(isSuper&&!companyId){showToast('اختر الشركة أولًا.','error');return;}const body=feePolicyBody(event.currentTarget);if(isSuper&&companyId)body.company_id=Number(companyId);const submit=event.currentTarget.querySelector('button[type="submit"]');if(submit)submit.disabled=true;try{await api('company/fee-policy',{method:'PUT',body:JSON.stringify(body)});showToast('تم حفظ سياسة الشركة.','success');await renderCompanyPolicy();}catch(error){showToast(error.message,'error');if(submit)submit.disabled=false;}});
    };
    const renderTiers=async()=>{
      let scope=canPlatform?'platform':(canCompany?'company':'platform');
      const build=async()=>{
        const scopeCompany=isSuper?companyId:resolvedCompanyId;
        if(scope==='company'&&!scopeCompany){panelHost.innerHTML=empty('اختر الشركة أولًا من تبويب سياسات الشركات لإدارة شرائحها.');return;}
        let grouped={};
        try{grouped=(await api(`fee-policy/tiers?scope=${scope}${scope==='company'?`&company_id=${scopeCompany}`:''}`)).tiers||{};}catch(error){panelHost.innerHTML=empty(error.message);return;}
        const scopeToggle=(canPlatform&&canCompany)?`<div class="field" style="max-width:340px;margin-bottom:10px"><label>نطاق الشرائح</label><select id="fee-tier-scope"><option value="platform" ${scope==='platform'?'selected':''}>العام (المنصة)</option><option value="company" ${scope==='company'?'selected':''}>خاص بشركة</option></select></div>`:'';
        const sections=feeRequestTypes.map(([type,label])=>{
          const rows=Array.isArray(grouped[type])?grouped[type]:[];
          const body=rows.length?rows.map(feeTierRowMarkup).join(''):feeTierRowMarkup({});
          return `<section class="panel" style="margin-top:16px"><div class="panel-head"><div><h3>${esc(label)}</h3><span class="muted">تبدأ من 0 ساعة ومتّصلة بلا تداخل، والشريحة الأخيرة مفتوحة بلا حد أعلى.</span></div></div><div class="panel-body"><div class="table-scroll"><table class="data-table fee-tier-table"><thead><tr><th>من (ساعة)</th><th>إلى (ساعة)</th><th>طريقة الحساب</th><th>النسبة %</th><th>المبلغ الثابت</th><th>ملاحظات</th><th></th></tr></thead><tbody data-tier-rows="${type}">${body}</tbody></table></div><div class="modal-actions"><button type="button" class="btn btn-outline btn-sm" data-tier-add="${type}">＋ إضافة شريحة</button><button type="button" class="btn btn-primary btn-sm" data-tier-save="${type}">حفظ شرائح ${esc(label)}</button></div></div></section>`;
        }).join('');
        panelHost.innerHTML=`${scopeToggle}<p class="muted">تُحفظ الشرائح للنطاق المحدّد فقط. الحد الأدنى للساعة شامل والحد الأعلى غير شامل.</p>${sections}`;
        $('#fee-tier-scope',panelHost)?.addEventListener('change',event=>{scope=event.currentTarget.value;build();});
        $$('[data-tier-add]',panelHost).forEach(btn=>btn.addEventListener('click',()=>{const tbody=$(`[data-tier-rows="${btn.dataset.tierAdd}"]`,panelHost);tbody.insertAdjacentHTML('beforeend',feeTierRowMarkup({calc_method:'percent'}));}));
        $$('[data-tier-save]',panelHost).forEach(btn=>btn.addEventListener('click',async()=>{const type=btn.dataset.tierSave;const tbody=$(`[data-tier-rows="${type}"]`,panelHost);btn.disabled=true;try{await api('fee-policy/tiers',{method:'PUT',body:JSON.stringify({scope,company_id:scope==='company'?Number(scopeCompany):null,request_type:type,tiers:collectTierRows(tbody)})});showToast('تم حفظ الشرائح الزمنية.','success');await renderTiers();}catch(error){showToast(error.message,'error');btn.disabled=false;}}));
      };
      await build();
    };
    const renderLog=async()=>{
      panelHost.innerHTML=`<section class="panel"><div class="panel-head"><h3>سجل الغرامات والعمليات المالية</h3></div><div class="panel-body"><form id="fee-log-filters" class="form-grid"><div class="field"><label>بحث (رقم حجز/طلب/اسم)</label><input id="fee-log-search" placeholder="مثال: BK-1001"></div><div class="field"><label>الحالة</label><select id="fee-log-status"><option value="">الكل</option>${['new','under_review','approved','rejected','executed','cancelled'].map(value=>`<option value="${value}">${esc(bookingRequestStatus(value))}</option>`).join('')}</select></div><div class="field"><label>نوع العملية</label><select id="fee-log-type"><option value="">الكل</option>${feeRequestTypes.map(([value,label])=>`<option value="${value}">${esc(label)}</option>`).join('')}</select></div>${isSuper?`<div class="field"><label>الشركة</label><select id="fee-log-company"><option value="">الكل</option>${companyOptions(null)}</select></div>`:''}<div class="field"><label>من تاريخ</label><input type="date" id="fee-log-from"></div><div class="field"><label>إلى تاريخ</label><input type="date" id="fee-log-to"></div><div class="modal-actions wide"><button class="btn btn-primary" type="submit">تحديث السجل</button></div></form><div id="fee-log-body"></div></div></section>`;
      const body=$('#fee-log-body',panelHost);
      const load=async()=>{
        const params=new URLSearchParams();
        const status=$('#fee-log-status',panelHost).value;if(status)params.set('status',status);
        const type=$('#fee-log-type',panelHost).value;if(type)params.set('request_type',type);
        const companyEl=$('#fee-log-company',panelHost);if(companyEl&&companyEl.value)params.set('company_id',companyEl.value);
        const from=$('#fee-log-from',panelHost).value;if(from)params.set('date_from',from);
        const to=$('#fee-log-to',panelHost).value;if(to)params.set('date_to',to);
        body.innerHTML=empty('يتم تحميل السجل…');
        try{
          const {log}=await api(`booking-requests/penalties-log${params.toString()?`?${params}`:''}`);
          const needle=($('#fee-log-search',panelHost)?.value||'').trim().toLocaleLowerCase('ar');
          const items=(log.items||[]).filter(item=>!needle||[item.booking_number,item.request_number,item.requested_by_name,item.passenger_name,item.company_name].some(value=>String(value||'').toLocaleLowerCase('ar').includes(needle)));
          const symbol=items[0]?.currency_symbol||'';
          const rows=items.length?items.map(item=>`<tr><td dir="ltr">${esc(item.request_number||'—')}</td><td dir="ltr">${esc(item.booking_number||'—')}</td><td>${esc(item.requested_by_name||item.agent_code||'—')}</td><td>${esc(item.passenger_name||'—')}</td><td>${esc(item.company_name||'—')}</td><td>${esc(bookingRequestTypeLabel(item.request_type))}</td><td>${item.departure_at?esc(dateTime(item.departure_at)):'—'}</td><td>${item.remaining_hours==null?'—':esc(item.remaining_hours)}</td><td>${esc(item.applied_tier_label||'—')}</td><td>${money(item.ticket_amount,item.currency_symbol)}</td><td>${money(item.computed_penalty_amount??item.penalty_amount,item.currency_symbol)}</td><td>${money(item.approved_penalty_amount??item.penalty_amount,item.currency_symbol)}</td><td>${money(item.commission_due_amount,item.currency_symbol)}</td><td>${money(item.refund_amount,item.currency_symbol)}</td><td>${bookingRequestStatusBadge(item.status)}</td><td>${esc(dateTime(item.created_at))}</td><td><button type="button" class="btn btn-outline btn-sm" data-fee-log-view="${item.id}">تفاصيل</button></td></tr>`).join(''):`<tr><td colspan="17">${empty('لا توجد عمليات غرامات مطابقة.')}</td></tr>`;
          body.innerHTML=`<div class="stats-grid"><article class="stat-card" style="--stat:#3b82f6"><div class="stat-label">عدد العمليات</div><div class="stat-value">${log.total||0}</div></article><article class="stat-card" style="--stat:#f59e0b"><div class="stat-label">إجمالي الغرامات المحسوبة</div><div class="stat-value">${money(log.total_computed_penalty,symbol)}</div></article><article class="stat-card" style="--stat:#10b981"><div class="stat-label">إجمالي الغرامات المعتمدة</div><div class="stat-value">${money(log.total_approved_penalty,symbol)}</div></article></div><div class="table-scroll" style="margin-top:14px"><table class="data-table"><thead><tr><th>رقم الطلب</th><th>رقم الحجز</th><th>مقدّم الطلب</th><th>العميل</th><th>الشركة</th><th>نوع العملية</th><th>موعد الرحلة</th><th>المتبقي (س)</th><th>الشريحة</th><th>قيمة الحجز</th><th>الغرامة المحسوبة</th><th>الغرامة المعتمدة</th><th>عمولة الوكيل</th><th>صافي المسترد</th><th>الحالة</th><th>التاريخ</th><th></th></tr></thead><tbody>${rows}</tbody></table></div>`;
          $$('[data-fee-log-view]',body).forEach(btn=>btn.addEventListener('click',()=>showBookingRequestDetail(Number(btn.dataset.feeLogView),load)));
        }catch(error){body.innerHTML=empty(error.message);}
      };
      $('#fee-log-filters',panelHost)?.addEventListener('submit',event=>{event.preventDefault();load();});
      $('#fee-log-search',panelHost)?.addEventListener('input',()=>load());
      await load();
    };
    const paint=async()=>{$$('[data-fee-tab]',host).forEach(btn=>btn.classList.toggle('active',btn.dataset.feeTab===tab));panelHost.innerHTML=empty('يتم تحميل بيانات القسم…');if(tab==='platform')await renderPlatformPolicy();else if(tab==='company')await renderCompanyPolicy();else if(tab==='tiers')await renderTiers();else await renderLog();};
    $$('[data-fee-tab]',host).forEach(btn=>btn.addEventListener('click',()=>{tab=btn.dataset.feeTab;paint();}));
    await paint();
  }
  async function companyGovernanceCompanies(){
    if(!state.user?.roles?.includes('super_admin'))return [];
    try{return (await api('companies')).items||[];}catch{return [];}
  }
  function companySelectMarkup(id,companies,selectedCompanyId){
    return `<section class="panel" style="margin-bottom:18px"><div class="panel-body"><div class="field" style="max-width:360px"><label>اختر الشركة</label><select id="${id}"><option value="">— اختر الشركة —</option>${companies.map(company=>`<option value="${company.id}" ${String(selectedCompanyId)===String(company.id)?'selected':''}>${esc(company.trade_name)}</option>`).join('')}</select></div></div></section>`;
  }
  async function dashboardCompanyCities(host){
    const isSuper=Boolean(state.user?.roles?.includes('super_admin'));
    const companies=await companyGovernanceCompanies();
    const render=async(selectedCompanyId)=>{
      if(isSuper&&!selectedCompanyId){
        host.innerHTML=`${dashTitle('مدن الشركة','حدّد المدن التي تعمل عليها كل شركة على حدة. تجميد مدينة لشركة لا يؤثر على بقية الشركات.')}${companySelectMarkup('company-cities-select',companies,null)}<section class="panel"><div class="panel-body">${empty('اختر شركة لعرض وإدارة مدنها.')}</div></section>`;
        $('#company-cities-select',host)?.addEventListener('change',(event)=>render(Number(event.currentTarget.value)||null));
        return;
      }
      const query=selectedCompanyId?`?company_id=${selectedCompanyId}`:'';
      const data=await api(`company/cities${query}`);
      const rows=data.items.length?data.items.map(item=>`<tr><td>${esc(item.name_ar)}</td><td>${esc(item.country_name||'—')}</td><td>${item.is_frozen?'<span class="status rejected">مجمّدة</span>':'<span class="status active">مفعّلة</span>'}</td><td><button class="btn btn-outline btn-sm" type="button" data-city-toggle="${item.id}" data-frozen="${item.is_frozen?1:0}">${item.is_frozen?'إعادة التفعيل':'تجميد'}</button></td></tr>`).join(''):`<tr><td colspan="4">${empty('لا توجد مدن متاحة.')}</td></tr>`;
      host.innerHTML=`${dashTitle('مدن الشركة','حدّد المدن التي تعمل عليها كل شركة على حدة. تجميد مدينة لشركة لا يؤثر على بقية الشركات.')}${isSuper?companySelectMarkup('company-cities-select',companies,selectedCompanyId):''}<section class="panel"><div class="panel-body"><div class="table-scroll"><table class="data-table"><thead><tr><th>المدينة</th><th>الدولة</th><th>الحالة</th><th>إجراء</th></tr></thead><tbody>${rows}</tbody></table></div></div></section>`;
      $('#company-cities-select',host)?.addEventListener('change',(event)=>render(Number(event.currentTarget.value)||null));
      $$('[data-city-toggle]',host).forEach(button=>button.addEventListener('click',async()=>{
        const body={status:button.dataset.frozen==='1'?'active':'frozen'};
        if(isSuper&&selectedCompanyId)body.company_id=selectedCompanyId;
        button.disabled=true;
        try{await api(`company/cities/${button.dataset.cityToggle}/status`,{method:'PUT',body:JSON.stringify(body)});showToast('تم تحديث حالة المدينة.','success');await render(selectedCompanyId);}
        catch(error){showToast(error.message,'error');button.disabled=false;}
      }));
    };
    await render(isSuper?(companies[0]?.id||null):null);
  }
  async function dashboardCompanyCurrencies(host){
    const isSuper=Boolean(state.user?.roles?.includes('super_admin'));
    const companies=await companyGovernanceCompanies();
    const rateModal=(currency,selectedCompanyId,after)=>{
      const layer=modal(`<h3>سعر صرف ${esc(currency.code)}</h3><p class="muted">أدخل سعر الصرف مقابل العملة الأساسية للشركة. تُسجَّل كل التغييرات ولا تؤثر على العمليات المالية السابقة.</p><form id="currency-rate-form" class="form-grid"><div class="field wide"><label>سعر الصرف</label><input name="exchange_rate" type="number" min="0.00000001" step="0.00000001" dir="ltr" value="${currency.exchange_rate==null?'':esc(currency.exchange_rate)}" required></div><div class="modal-actions wide"><button class="btn btn-primary" type="submit">حفظ السعر</button><button class="btn btn-outline" type="button" data-modal-close>إلغاء</button></div></form>`,'currency-rate-dialog');
      $('[data-modal-close]',layer)?.addEventListener('click',closeModal);
      $('#currency-rate-form',layer)?.addEventListener('submit',async(event)=>{
        event.preventDefault();
        const body={exchange_rate:Number(new FormData(event.currentTarget).get('exchange_rate')||0)};
        if(isSuper&&selectedCompanyId)body.company_id=selectedCompanyId;
        try{await api(`company/currencies/${currency.id}/rate`,{method:'PUT',body:JSON.stringify(body)});closeModal();showToast('تم حفظ سعر الصرف.','success');after();}
        catch(error){showToast(error.message,'error');}
      });
    };
    const historyModal=async(currency,selectedCompanyId)=>{
      const query=selectedCompanyId?`?company_id=${selectedCompanyId}`:'';
      let items=[];
      try{items=(await api(`company/currencies/${currency.id}/rate-history${query}`)).items||[];}
      catch(error){showToast(error.message,'error');return;}
      const rows=items.length?items.map(item=>`<div class="summary-row"><span><b dir="ltr">${item.old_rate==null?'—':esc(item.old_rate)} → ${esc(item.new_rate)}</b><br><small class="muted">${esc(item.changed_by_name||'النظام')}</small></span><span><small class="muted">${esc(dateTime(item.created_at))}</small></span></div>`).join(''):empty('لا توجد تغييرات مسجلة.');
      modal(`<button class="close">×</button><h2>سجل سعر صرف ${esc(currency.code)}</h2><div style="margin-top:12px">${rows}</div>`,'currency-history-dialog');
    };
    const render=async(selectedCompanyId)=>{
      if(isSuper&&!selectedCompanyId){
        host.innerHTML=`${dashTitle('عملات الشركة','فعّل العملات المتاحة لكل شركة، وعيّن العملة الافتراضية، وحدّد سعر الصرف الخاص بها.')}${companySelectMarkup('company-currencies-select',companies,null)}<section class="panel"><div class="panel-body">${empty('اختر شركة لعرض وإدارة عملاتها.')}</div></section>`;
        $('#company-currencies-select',host)?.addEventListener('change',(event)=>render(Number(event.currentTarget.value)||null));
        return;
      }
      const query=selectedCompanyId?`?company_id=${selectedCompanyId}`:'';
      const data=await api(`company/currencies${query}`);
      const rows=data.items.length?data.items.map(item=>`<tr><td dir="ltr">${esc(item.code)}</td><td>${esc(item.name_ar||'—')}</td><td>${esc(item.symbol_ar||'—')}</td><td>${item.is_base?'<span class="status active">العملة الأساسية</span>':item.company_default?'<span class="status active">افتراضية</span>':'—'}</td><td>${item.company_active?'<span class="status active">مفعّلة</span>':'<span class="status rejected">معطّلة</span>'}</td><td dir="ltr">${item.exchange_rate==null?'—':esc(item.exchange_rate)}</td><td class="table-actions"><button class="btn btn-outline btn-sm" type="button" data-currency-default="${item.id}" ${item.company_default?'disabled':''}>افتراضية</button><button class="btn btn-outline btn-sm" type="button" data-currency-toggle="${item.id}" data-active="${item.company_active?1:0}">${item.company_active?'تعطيل':'تفعيل'}</button><button class="btn btn-outline btn-sm" type="button" data-currency-rate="${item.id}">سعر الصرف</button><button class="btn btn-outline btn-sm" type="button" data-currency-history="${item.id}">السجل</button></td></tr>`).join(''):`<tr><td colspan="7">${empty('لا توجد عملات متاحة.')}</td></tr>`;
      host.innerHTML=`${dashTitle('عملات الشركة','فعّل العملات المتاحة لكل شركة، وعيّن العملة الافتراضية، وحدّد سعر الصرف الخاص بها.')}${isSuper?companySelectMarkup('company-currencies-select',companies,selectedCompanyId):''}<section class="panel"><div class="panel-body"><div class="table-scroll"><table class="data-table"><thead><tr><th>الرمز</th><th>الاسم</th><th>الرمز المختصر</th><th>الحالة</th><th>التفعيل</th><th>سعر الصرف</th><th>إجراء</th></tr></thead><tbody>${rows}</tbody></table></div></div></section>`;
      $('#company-currencies-select',host)?.addEventListener('change',(event)=>render(Number(event.currentTarget.value)||null));
      const scopedBody=(extra={})=>{const body={...extra};if(isSuper&&selectedCompanyId)body.company_id=selectedCompanyId;return body;};
      $$('[data-currency-toggle]',host).forEach(button=>button.addEventListener('click',async()=>{
        button.disabled=true;
        try{await api(`company/currencies/${button.dataset.currencyToggle}/status`,{method:'PUT',body:JSON.stringify(scopedBody({is_active:button.dataset.active!=='1'}))});showToast('تم تحديث حالة العملة.','success');await render(selectedCompanyId);}
        catch(error){showToast(error.message,'error');button.disabled=false;}
      }));
      $$('[data-currency-default]',host).forEach(button=>button.addEventListener('click',async()=>{
        if(!(await confirmDialog('تعيين هذه العملة كافتراضية للشركة؟','العملة الافتراضية')))return;
        button.disabled=true;
        try{await api(`company/currencies/${button.dataset.currencyDefault}/default`,{method:'PUT',body:JSON.stringify(scopedBody())});showToast('تم تعيين العملة الافتراضية.','success');await render(selectedCompanyId);}
        catch(error){showToast(error.message,'error');button.disabled=false;}
      }));
      $$('[data-currency-rate]',host).forEach(button=>button.addEventListener('click',()=>{
        const currency=data.items.find(item=>String(item.id)===String(button.dataset.currencyRate));
        if(currency)rateModal(currency,selectedCompanyId,()=>render(selectedCompanyId));
      }));
      $$('[data-currency-history]',host).forEach(button=>button.addEventListener('click',()=>{
        const currency=data.items.find(item=>String(item.id)===String(button.dataset.currencyHistory));
        if(currency)historyModal(currency,selectedCompanyId);
      }));
    };
    await render(isSuper?(companies[0]?.id||null):null);
  }
  async function updateTicket(id, backdrop){const form=$('[data-ticket-edit-form]',backdrop);if(!form)return;const submit=form.querySelector('button[type="submit"]');if(submit){submit.disabled=true;submit.textContent='جارٍ حفظ التعديل…';}try{await api(`tickets/${id}`,{method:'PUT',body:JSON.stringify(Object.fromEntries(new FormData(form)))});showToast('تم تحديث رقم المقعد والجنس.','success');closeModal();await loadDashboardPage('tickets');}catch(error){showToast(error.message,'error');if(submit){submit.disabled=false;submit.textContent='حفظ التعديل';}}}
  async function showTicket(id){try{const {ticket}=await api(`tickets/${id}`);let seats=[];if(ticket.trip_id&&ticket.segment_id){try{seats=(await api(`trips/${ticket.trip_id}/seats?segment_id=${ticket.segment_id}`)).items||[];}catch{seats=[];}}const hasCoordinates=ticket.company_latitude!==null&&ticket.company_latitude!==''&&ticket.company_longitude!==null&&ticket.company_longitude!=='';const latitude=Number(ticket.company_latitude),longitude=Number(ticket.company_longitude);const mapLink=hasCoordinates&&Number.isFinite(latitude)&&Number.isFinite(longitude)?`<a class="btn btn-outline btn-sm" href="https://www.google.com/maps?q=${encodeURIComponent(`${latitude},${longitude}`)}" target="_blank" rel="noopener noreferrer">⌖ موقع شركة النقل على الخريطة</a>`:'';const canEdit=role==='admin'&&((state.user?.roles||[]).includes('super_admin')||(state.user?.permissions||[]).includes('confirm_booking'));const seatOptions=seats.length?seats.filter(s=>Number(s.is_booked)!==1||Number(s.id)===Number(ticket.bus_seat_id)).map(s=>`<option value="${esc(s.id)}" ${Number(s.id)===Number(ticket.bus_seat_id)?'selected':''}>المقعد ${esc(seatLabel(s.seat_code))}${Number(s.is_booked)===1?' — الحالي':''}</option>`).join(''):`<option value="${esc(ticket.bus_seat_id||'')}" selected>المقعد ${esc(seatLabel(ticket.seat_code))}</option>`;const editForm=canEdit?`<form class="ticket-edit-form" data-ticket-edit-form="${id}"><strong>تعديل بيانات التذكرة</strong><div class="form-grid"><div class="field"><label>رقم المقعد</label><select name="bus_seat_id" required>${seatOptions}</select></div><div class="field"><label>نوع الجنس</label><select name="gender" required><option value="male" ${ticket.gender==='male'?'selected':''}>ذكر</option><option value="female" ${ticket.gender==='female'?'selected':''}>أنثى</option></select></div></div><button class="btn btn-primary" type="submit">حفظ التعديل</button></form>`:'';const backdrop=modal(`<div class="ticket-card ticket-admin-print-card" style="box-shadow:none"><div class="ticket-head"><div>تذكرة سفر</div><h3>${esc(ticket.company_name)}</h3></div><div class="ticket-body"><div class="ticket-route"><div><b>الرحلة</b><span>${esc(ticket.trip_number)}</span></div><strong>←</strong><div><b>موعد المغادرة</b><span>${dateTime(ticket.departure_at)}</span></div></div><div class="ticket-grid"><div class="ticket-item"><span>المسافر</span><b>${esc(ticket.full_name_ar)}</b></div><div class="ticket-item"><span>المقعد</span><b>${esc(seatLabel(ticket.seat_code))}</b></div><div class="ticket-item"><span>رقم التذكرة</span><b>${esc(ticket.ticket_number)}</b></div><div class="ticket-item"><span>رقم الحجز</span><b>${esc(ticket.booking_number||'—')}</b></div><div class="ticket-item"><span>المسار</span><b>${esc(ticket.route_label||'—')}</b></div><div class="ticket-item"><span>تاريخ الحجز</span><b>${esc(dateTime(ticket.booking_created_at))}</b></div><div class="ticket-item"><span>حالة التذكرة</span>${status(ticket.status)}</div><div class="ticket-item"><span>حالة الطلب</span>${status(ticket.booking_status||'—')}</div><div class="ticket-item"><span>حالة الدفع</span><span class="ticket-payment-badge ${esc(ticket.payment_status||'unpaid')}">${esc(paymentLabel(ticket.payment_status, ticket.payment_channel))}</span></div><div class="ticket-item"><span>نوع الدفع</span><b>${esc(({agent:'عند الوكيل',company:'في الشركة',bank_transfer:'تحويل بنكي'})[ticket.payment_channel] || '—')}</b></div>${ticket.payment_reference_number ? `<div class="ticket-item"><span>رقم العملية</span><b dir="ltr">${esc(ticket.payment_reference_number)}</b></div>` : ''}${ticket.payment_receipt_image_path ? `<div class="ticket-item"><span>إشعار التحويل</span><a href="${mediaPath(ticket.payment_receipt_image_path)}" target="_blank" rel="noopener">عرض الصورة</a></div>` : ''}<div class="ticket-item"><span>الجنس</span><b>${esc(genderLabel(ticket.gender))}</b></div></div>${mapLink?`<div class="ticket-map-link">${mapLink}<small class="muted">يُفتح موقع شركة النقل في تطبيق الخريطة.</small></div>`:''}<div class="qr-box"><canvas id="ticket-qr"></canvas><p class="muted">امسح الرمز للتحقق من صلاحية التذكرة.</p></div></div></div><div class="ticket-admin-actions"><button class="btn btn-primary" type="button" data-ticket-print><i class="bi bi-printer"></i> طباعة التذكرة</button><button class="btn btn-outline" type="button" data-ticket-save-image><i class="bi bi-download"></i> حفظ كصورة</button>${canEdit?'<span class="muted" style="align-self:center;font-size:.75rem">يمكن تعديل المقعد والجنس من النموذج أدناه.</span>':''}</div>${editForm}`,'ticket-view-modal');backdrop.classList.add('ticket-print-layer');$('[data-ticket-print]',backdrop)?.addEventListener('click',()=>window.print());$('[data-ticket-save-image]',backdrop)?.addEventListener('click',()=>saveTicketAsImage($('.ticket-admin-print-card',backdrop),ticket.ticket_number));$('[data-ticket-edit-form]',backdrop)?.addEventListener('submit',(event)=>{event.preventDefault();updateTicket(id,backdrop);});if(window.QRCode){window.QRCode.toCanvas($('#ticket-qr',backdrop),new URL(routeUrl(`tickets/verify/${ticket.qr_token}`),location.href).href,{width:150,margin:1});}}catch(error){showToast(error.message,'error');}}
  async function showNotifications(asPage=false){try{const {items}=await api('notifications');const list=items.length?items.map(i=>`<div class="summary-row"><span><b>${esc(i.title_ar)}</b><br><small class="muted">${esc(i.body_ar)}</small></span><span>${i.read_at?'✓':'•'}</span></div>`).join(''):empty('لا توجد إشعارات جديدة.');if(asPage){$('#dash-page').innerHTML=`${dashTitle('الإشعارات','جميع تنبيهات حسابك.')}<section class="panel"><div class="panel-body">${list}</div></section>`;}else modal(`<button class="close">×</button><h2>الإشعارات</h2><div style="margin-top:12px">${list}</div>`); }catch(error){showToast(error.message,'error');}}
  const baseDashboardCities = dashboardCities;
  dashboardCities = async function(host){
    await baseDashboardCities(host);
    if(!(state.user?.roles?.includes('super_admin')||state.user?.permissions?.includes('manage_countries')))return;
    const ctx=await operationContext();
    const languages=ctx.catalog.languages||[];
    separateCreateForm(host,{formId:'city-page-create',title:'إضافة مدينة',buttonText:'إضافة مدينة',afterOpen:(form)=>{const nameInput=form.querySelector('input[name="name_ar"]');const field=nameInput?.closest('.field');if(field){field.insertAdjacentHTML('beforebegin',cityTranslationFields(languages,null));field.remove();}},bind:(form)=>bindSeparatedCreateForm(form,'admin/cities',host,dashboardCities,(current)=>collectCityBody(current))});
    const titleArea=host.querySelector('.dash-title');
    const search=document.createElement('input');
    search.className='city-search';
    search.type='search';
    search.placeholder='بحث عن مدينة أو دولة…';
    search.setAttribute('aria-label','بحث عن مدينة أو دولة');
    titleArea?.append(search);
    const cityRows=[...(host.querySelectorAll('.data-table tbody tr')||[])];
    search.addEventListener('input',()=>{
      const query=search.value.trim().toLocaleLowerCase('ar');
      cityRows.forEach(row=>{row.hidden=Boolean(query&&!row.textContent.toLocaleLowerCase('ar').includes(query));});
    });
  };
  const baseDashboardRoutes = dashboardRoutes;
  dashboardRoutes = async function(host){
    await baseDashboardRoutes(host);
    separateCreateForm(host,{formId:'main-route-create',title:'إضافة مسار رئيسي',buttonText:'إضافة مسار رئيسي',bind:(form)=>bindSeparatedCreateForm(form,'admin/routes',host,dashboardRoutes,(current)=>{const selected=[...current.querySelector('[name="subroute_ids"]').selectedOptions].map(option=>Number(option.value)).filter((id)=>Number.isInteger(id)&&id>0);const companyId=Number(current.querySelector('[name="company_id"]')?.value||0);if(!companyId)throw new Error('اختر شركة المسار أولًا.');if(!selected.length)throw new Error('اختر مسارًا فرعيًا واحدًا على الأقل قبل الحفظ.');return {...Object.fromEntries(new FormData(current)),company_id:companyId,subroute_ids:selected};}),afterOpen:(form)=>form?.querySelector('[name="company_id"]')?.addEventListener('change',(event)=>{const selected=event.currentTarget.value;$$('option[data-company]',form).forEach(option=>{option.hidden=!!selected&&!!option.dataset.company&&option.dataset.company!==selected;option.selected=false;});})});
  };
  const baseDashboardRouteStops = dashboardRouteStops;
  dashboardRouteStops = async function(host){
    await baseDashboardRouteStops(host);
    separateCreateForm(host,{formId:'subroute-page-create',title:'إضافة مسار فرعي',buttonText:'إضافة مسار فرعي',bind:(form)=>bindSeparatedCreateForm(form,'admin/subroutes',host,dashboardRouteStops)});
  };
  const baseDashboardTrips = dashboardTrips;
  dashboardTrips = async function(host){
    await baseDashboardTrips(host);
    separateCreateForm(host,{formId:'trip-page-create',title:'إضافة رحلة',buttonText:'إضافة رحلة',bind:(form)=>bindSeparatedCreateForm(form,'admin/trips',host,dashboardTrips,(current)=>{const body=Object.fromEntries(new FormData(current));['departure_at','arrival_at'].forEach(field=>{if(String(body[field]||'').includes('T'))body[field]=`${String(body[field]).replace('T',' ')}:00`;});return body;})});
  };
  const baseDashboardCompanies = dashboardCompanies;
  dashboardCompanies = async function(host) {
    operationContextCache=null;
    await baseDashboardCompanies(host);
    const form = $('#company-page-create', host);
    form?.querySelector('.field:last-child')?.insertAdjacentHTML('beforebegin', `<div class="field company-create-media-field"><label>شعار الشركة (اختياري)</label><label class="file-picker"><span>اختيار الشعار</span><input name="company_logo" type="file" accept="image/jpeg,image/png,image/webp"></label><small class="muted">JPG أو PNG أو WEBP — حتى 5 ميغابايت</small></div><div class="field company-create-media-field"><label>الصورة التعريفية (اختيارية)</label><label class="file-picker"><span>اختيار صورة الشركة</span><input name="company_cover" type="file" accept="image/jpeg,image/png,image/webp"></label><small class="muted">تظهر في بطاقة الشركة وبطاقات رحلاتها.</small></div><div class="field company-gallery-create-field wide"><label>معرض الشركة — رفع حتى ٦ صور دفعة واحدة</label><label class="file-picker company-gallery-bulk-picker"><span>اختيار صور المعرض</span><input name="company_gallery_files" type="file" accept="image/jpeg,image/png,image/webp" multiple><div class="company-gallery-selection" data-company-gallery-selection></div></label><small class="muted">حدد من 1 إلى 6 صور مرة واحدة، وسيحفظها النظام بالترتيب.</small></div>`);
    form?.insertAdjacentHTML('afterend', `<aside class="company-form-media-hint"><span class="company-form-media-icon">◉</span><div><b>اختيار الوسائط داخل النموذج</b><small>اختر الشعار أو الصورة التعريفية الآن إن رغبت. بعد حفظ الشركة، يرفع النظام الملفات المختارة تلقائيًا إلى بطاقتها.</small></div></aside>`);
    if(state.user?.roles?.includes('super_admin'))separateCreateForm(host,{formId:'company-page-create',title:'إضافة شركة نقل',buttonText:'إضافة شركة',bind:(modalForm)=>bindCompanyCreateWithMedia(modalForm,host),afterOpen:(modalForm)=>{syncCompanyForm();bindCompanyLocationMap(modalForm);}});
  };
  const baseDashboardBuses = dashboardBuses;
  dashboardBuses = async function(host) {
    await baseDashboardBuses(host);
    const createForm=$('#bus-page-create',host);
    const typeField=createForm?.querySelector('[name="bus_type"]')?.closest('.field');
    if(typeField){typeField.innerHTML='<label>نوع الباص</label><select name="bus_type" required><option value="standard">اقتصادي</option><option value="tourist">سياحي</option></select>';
      typeField.insertAdjacentHTML('afterend','<div class="bus-feature-grid"><label class="checkbox-line bus-feature-toggle"><input type="checkbox" name="is_air_conditioned" value="1"> ❄️ باص مكيف</label><label class="checkbox-line bus-feature-toggle"><input type="checkbox" name="has_usb_charging" value="1"> 🔌 شحن USB</label><label class="checkbox-line bus-feature-toggle"><input type="checkbox" name="has_wifi" value="1"> 📶 واي فاي</label><label class="checkbox-line bus-feature-toggle"><input type="checkbox" name="has_toilet" value="1"> 🚻 دورة مياه</label><label class="checkbox-line bus-feature-toggle"><input type="checkbox" name="has_entertainment" value="1"> 📺 شاشة وترفيه</label><label class="checkbox-line bus-feature-toggle"><input type="checkbox" name="has_power_outlet" value="1"> ⚡ منفذ كهرباء</label><label class="checkbox-line bus-feature-toggle"><input type="checkbox" name="has_seat_belts" value="1"> 🛡️ أحزمة أمان</label></div>');}
    host.querySelectorAll('.bus-media-card').forEach((card)=>card.remove());
    host.querySelectorAll('.bus-media-card').forEach((card)=>card.closest('.panel')?.remove());
    [...host.querySelectorAll('.panel')].filter((panel)=>panel.querySelector('.panel-head h3')?.textContent.trim()==='صور الباصات').forEach((panel)=>panel.remove());
    const { operations } = await api('admin/operations');
    const cards = operations.buses.map((bus) => { const exterior=mediaPath(bus.exterior_image_path);const interior=mediaPath(bus.interior_image_path);return `<article class="bus-media-card"><div class="bus-media-head"><b>${esc(bus.bus_number)} — ${esc(bus.name_ar)}</b><small>${esc(bus.company_name)} · صور هذه البطاقة تظهر للعميل مع الرحلة.</small></div><div class="bus-media-slots"><div class="bus-media-slot">${exterior?`<img src="${exterior}" alt="صورة خارج الباص">`:`<span>صورة الخارج</span>`}<label class="file-picker"><span>اختيار صورة الخارج</span><input type="file" accept="image/jpeg,image/png,image/webp" data-bus-exterior-file="${bus.id}"></label><button class="btn btn-outline btn-sm" data-bus-media-upload="${bus.id}" data-slot="exterior">${exterior?'استبدال':'رفع'} صورة الخارج</button></div><div class="bus-media-slot">${interior?`<img src="${interior}" alt="صورة داخل الباص">`:`<span>صورة الداخل</span>`}<label class="file-picker"><span>اختيار صورة الداخل</span><input type="file" accept="image/jpeg,image/png,image/webp" data-bus-interior-file="${bus.id}"></label><button class="btn btn-outline btn-sm" data-bus-media-upload="${bus.id}" data-slot="interior">${interior?'استبدال':'رفع'} صورة الداخل</button></div></div></article>`; }).join('') || empty('أنشئ باصًا أولًا لإضافة صوره.');
    host.insertAdjacentHTML('beforeend', `<section class="panel" style="margin-top:18px"><div class="panel-head"><h3>صور الباصات</h3></div><div class="panel-body"><div class="media-upload-grid">${cards}</div></div></section>`);
    $$('[data-bus-media-upload]', host).forEach((button) => button.addEventListener('click', async () => { const slot = button.dataset.slot; const file = $(`[data-bus-${slot}-file="${button.dataset.busMediaUpload}"]`, host)?.files?.[0]; try { await uploadMedia(`admin/buses/${button.dataset.busMediaUpload}/media`, slot, file); showToast(`تم حفظ صورة ${slot==='interior'?'داخل':'خارج'} الباص.`,'success'); dashboardBuses(host); } catch (error) { showToast(error.message,'error'); } }));
    separateCreateForm(host,{formId:'bus-page-create',title:'إضافة باص',buttonText:'إضافة باص',bind:(form)=>bindSeparatedCreateForm(form,'admin/buses',host,dashboardBuses)});
    [...host.querySelectorAll('.panel')].filter((panel)=>panel.querySelector('.panel-head h3')?.textContent.trim()==='صور الباصات').forEach((panel)=>panel.remove());
  };
  const localDateTimeValue=(date)=>{const pad=(value)=>String(value).padStart(2,'0');return `${date.getFullYear()}-${pad(date.getMonth()+1)}-${pad(date.getDate())}T${pad(date.getHours())}:${pad(date.getMinutes())}`;};
  const busTypeLabel = (value) => ({ vip: 'سياحي', VIP: 'سياحي', tourist: 'سياحي', tourism: 'سياحي', standard: 'اقتصادي', normal: 'اقتصادي', regular: 'اقتصادي' }[String(value || '')] || String(value || 'غير محدد'));
  // توحيد «نوع الباص» إلى قيمتين فقط: سياحي (VIP) واقتصادي (normal) — يُستخدم في نموذج الرحلة.
  const busTypeValue = (value) => { const raw = String(value || '').toLowerCase().trim(); return (raw === 'vip' || raw === 'tourist' || raw === 'tourism' || raw === 'سياحي') ? 'VIP' : 'normal'; };
  const tripTimeLabel = (value) => {
    const match = String(value || '').replace('T', ' ').match(/(?:^|\s)(\d{1,2}):(\d{2})/);
    if (!match) return '—';
    const hour = Number(match[1]); const minute = match[2]; const period = hour >= 12 ? 'مساءً' : 'صباحًا'; const displayHour = hour % 12 || 12;
    return `${String(displayHour).padStart(2, '0')}:${minute} ${period}`;
  };
  const tripTimeInput = (arrival, departure) => { const raw = String(arrival || '').slice(0, 5); if (raw && raw !== '00:00') return raw; const match = String(departure || '').match(/(\d{1,2}):(\d{2})/); if (!match) return ''; const total = (Number(match[1]) * 60 + Number(match[2]) + 1440 - 30) % 1440; return `${String(Math.floor(total / 60)).padStart(2, '0')}:${String(total % 60).padStart(2, '0')}`; };
  const tripDateTimeLabel = (value) => value ? `${new Intl.DateTimeFormat('ar-YE', { dateStyle: 'medium' }).format(new Date(String(value).replace(' ', 'T')))} — ${tripTimeLabel(value)}` : '—';
  const tripDateInputValue = (value) => String(value || '').replace(' ', 'T').slice(0, 16);
  const tripServerDateTime = (value) => { const raw = String(value || '').replace('T', ' '); return raw.length === 16 ? `${raw}:00` : raw; };
  const tripStatusLabel = (value) => ({ open: 'مفتوحة', scheduled: 'مجدولة', boarding: 'قيد الصعود', completed: 'مكتملة', cancelled: 'ملغاة', expired: 'منتهية' }[String(value || '')] || String(value || ''));
  const tripFieldOptions = (items, label, selected = '') => items.map(item => `<option value="${esc(item.id)}" ${String(item.id) === String(selected) ? 'selected' : ''}>${esc(label(item))}</option>`).join('');
  const tripFormMarkup = (ctx, mode = 'create', trip = null) => {
    const editing = mode === 'edit';
    // نموذج الشركة: لا حقل شركة (تُستخرج من الجلسة)، مسارات وباصات وسائقو الشركة فقط، ونوع الباص وعدد المقاعد تلقائيًا من الباص.
    const companyMode = !ctx.isSuper;
    // الرحلة المرتبطة بحجوزات: يمكن تعديل عمولة الوكيل فقط دون الرقم أو المواعيد أو المقاعد.
    const lockOperational = editing && Number(trip?.booked_seats ?? 0) > 0;
    const lockAttr = lockOperational ? 'disabled' : '';
    const selectedCompany = companyMode ? (ctx.operations.companies[0]?.id || '') : (trip?.company_id || '');
    const companyBuses = (ctx.operations.buses || []).filter(item => Number(item.company_id) === Number(selectedCompany) && String(item.status) === 'active');
    const companyDrivers = (ctx.operations.drivers || []).filter(item => Number(item.company_id) === Number(selectedCompany) && String(item.status) === 'active');
    const selectedBusType = busTypeValue(trip?.bus_type || 'normal');
    const routes = ctx.operations.routes.filter(item => !selectedCompany || Number(item.company_id) === Number(selectedCompany));
    const links = ctx.operations.route_subroute_links.filter(item => !trip || Number(item.route_id) === Number(trip.route_id));
    const subroutes = links.map(link => ctx.operations.subroutes.find(item => Number(item.id) === Number(link.subroute_id))).filter(Boolean);
    const uniqueSubroutes = [...new Map(subroutes.map(item => [Number(item.id), item])).values()];
    const currentDate = tripDateInputValue(trip?.departure_at || '');
    const agentCommissionType = trip?.agent_commission_type || 'percentage';
    const agentCommissionValue = trip?.agent_commission_value ?? '';
    const commissionFields = ctx.canManageFinance ? `<div class="field wide trip-agent-commission-field"><label>عمولة الوكيل (اختيارية)</label><div class="trip-commission-controls"><select name="agent_commission_type"><option value="percentage" ${agentCommissionType === 'fixed' ? '' : 'selected'}>نسبة مئوية من ربح التطبيق</option><option value="fixed" ${agentCommissionType === 'fixed' ? 'selected' : ''}>مبلغ ثابت لكل مسافر</option></select><input name="agent_commission_value" type="number" min="0" step="0.01" value="${esc(agentCommissionValue)}" placeholder="اتركه فارغًا لاستخدام إعداد الوكيل"></div><div class="trip-commission-alert" role="alert" hidden></div><small class="muted">تُخصم هذه العمولة من ربح التطبيق فقط عند الحجز عبر وكيل. الحجز المباشر من العميل لا تُخصم منه عمولة.</small></div>` : '';
    return `<form id="trip-editor-form" class="form-grid" data-trip-mode="${editing ? 'edit' : 'create'}" data-trip-id="${editing ? esc(trip.id) : ''}">
      ${companyMode ? '' : `<div class="field"><label>الشركة</label><select id="trip-editor-company" name="company_id" ${editing ? 'disabled' : 'required'}><option value="">اختر الشركة</option>${tripFieldOptions(ctx.operations.companies, item => item.trade_name, selectedCompany)}</select></div>`}
      <div class="field"><label>المسار الرئيسي</label><select id="trip-editor-route" name="route_id" required ${editing ? 'disabled' : (companyMode || selectedCompany ? '' : 'disabled')}><option value="">${companyMode || selectedCompany ? 'اختر المسار الرئيسي' : 'اختر الشركة أولًا'}</option>${tripFieldOptions(routes, item => `${item.code} — ${item.name_ar}`, trip?.route_id || '')}</select></div>
      <div class="field wide"><div id="trip-route-segments-preview" class="trip-segments-preview"><div class="trip-segments-empty">اختر المسار الرئيسي لعرض المدن والأوقات والأسعار المرتبطة به.</div></div></div>
      <select id="trip-editor-subroute" name="route_subroute_id" hidden>${uniqueSubroutes.map(item => `<option value="${esc(item.id)}" ${String(item.id) === String(trip?.route_subroute_id || '') ? 'selected' : ''}>${esc(item.origin_city_name)} ← ${esc(item.destination_city_name)}</option>`).join('')}</select>
      ${companyMode ? `<div class="field"><label for="trip-editor-bus">الباص</label><select id="trip-editor-bus" name="bus_id"><option value="">مقاعد الوسيط (بدون باص محدد)</option>${companyBuses.map(item => `<option value="${esc(item.id)}" data-bus-type="${esc(busTypeValue(item.bus_type))}" data-seat-count="${esc(item.seat_count)}" ${String(item.id) === String(trip?.bus_id || '') ? 'selected' : ''}>${esc(item.bus_number)} — ${esc(item.name_ar)} · ${esc(busTypeLabel(item.bus_type))} · ${Number(item.seat_count)} مقعد</option>`).join('')}</select><small class="muted">تظهر باصات شركتك النشطة فقط. اختر «مقاعد الوسيط» إن لم يكن للرحلة باص محدد.</small></div><div class="field"><label for="trip-editor-driver">السائق</label><select id="trip-editor-driver" name="driver_id"><option value="">بدون سائق محدد</option>${companyDrivers.map(item => `<option value="${esc(item.id)}" ${String(item.id) === String(trip?.driver_id || '') ? 'selected' : ''}>${esc(item.full_name)}${item.phone ? ` — ${esc(item.phone)}` : ''}</option>`).join('')}</select><small class="muted">تظهر سائقو شركتك النشطون فقط.</small></div>` : ''}
      <div class="field"><label>مصدر المقاعد</label><div class="mediator-seat-note" id="trip-editor-seat-source">${editing ? 'مقاعد الوسيط — لا يوجد باص تابع للمنصة.' : 'مقاعد الوسيط — سيتم إنشاء مخزون المقاعد تلقائيًا حسب العدد المدخل.'}</div></div>
      <div class="field"><label for="trip-editor-schedule-mode">طريقة إنشاء الرحلة</label><select id="trip-editor-schedule-mode" name="schedule_mode" ${editing ? 'disabled' : ''}><option value="single">رحلة واحدة</option><option value="recurring">رحلات متكررة</option></select><small class="muted">اختر رحلة واحدة أو أنشئها في أيام محددة ضمن فترة.</small></div>
      <div class="field"><label>تاريخ البداية</label><input id="trip-editor-date" name="start_date" type="date" value="${esc(currentDate.slice(0, 10))}" ${editing ? 'disabled' : 'required'}></div>
      <div class="field" data-recurring-field hidden><label>تاريخ النهاية</label><input id="trip-editor-end-date" name="end_date" type="date" value="${esc(currentDate.slice(0, 10))}" ${editing ? 'disabled' : ''}></div>
      <div class="field wide" data-recurring-field hidden><label>أيام التكرار</label><details class="weekday-multiselect" id="trip-weekday-menu"><summary><span>أيام الرحلة</span><strong data-weekday-summary>(0)</strong><span class="weekday-chevron">⌄</span></summary><div class="weekday-menu-panel"><button type="button" class="weekday-select-all" data-weekday-all>تحديد الكل</button><label class="weekday-search"><input type="search" placeholder="ابحث عن اليوم" data-weekday-search><span>×</span></label><div class="weekday-options-grid">${[['6','السبت'],['7','الأحد'],['1','الاثنين'],['2','الثلاثاء'],['3','الأربعاء'],['4','الخميس'],['5','الجمعة']].map(([value,label]) => `<label class="weekday-chip-label" data-weekday-option><input type="checkbox" name="weekdays" value="${value}"><span>${label}</span></label>`).join('')}</div></div></details></div>
      <div class="field"><label for="trip-editor-type">نوع الرحلة</label><select id="trip-editor-type" name="trip_type"><option value="local" ${trip?.trip_type === 'international' ? '' : 'selected'}>محلي</option><option value="international" ${trip?.trip_type === 'international' ? 'selected' : ''}>دولي</option></select></div>
      ${companyMode ? `<div class="field"><label for="trip-editor-bus-type-display">نوع الباص</label><div class="mediator-seat-note" id="trip-editor-bus-type-display">${esc(busTypeLabel(selectedBusType))}</div><input type="hidden" id="trip-editor-bus-type" name="bus_type" value="${esc(selectedBusType)}"><small class="muted">يُجلب تلقائيًا من الباص المختار (سياحي أو اقتصادي).</small></div>` : `<div class="field"><label for="trip-editor-bus-type">نوع الباص</label><select id="trip-editor-bus-type" name="bus_type" ${lockAttr}><option value="normal" ${selectedBusType === 'VIP' ? '' : 'selected'}>اقتصادي</option><option value="VIP" ${selectedBusType === 'VIP' ? 'selected' : ''}>سياحي</option></select><small class="muted">نوع الباص: اقتصادي أو سياحي فقط.</small></div>`}
      <div class="field"><label for="trip-editor-seat-count">عدد المقاعد</label><input id="trip-editor-seat-count" name="seat_count" type="number" min="1" max="200" step="1" value="${esc(trip?.seat_count || 40)}" ${lockOperational ? 'disabled' : ''} required><small class="muted">${companyMode ? 'يُجلب تلقائيًا من الباص المختار، ويمكن تعديله عند استخدام مقاعد الوسيط.' : 'من 1 إلى 200 مقعدًا'}</small></div>
      ${commissionFields}
      <div class="field" ${editing ? '' : 'hidden'}><label for="trip-editor-number">رقم الرحلة</label><input id="trip-editor-number" type="text" name="trip_number" value="${esc(trip?.trip_number || '')}" ${editing ? 'required' : ''} ${lockAttr}></div>
      ${editing ? `<div class="field"><label for="trip-editor-departure">وقت المغادرة</label><input id="trip-editor-departure" type="datetime-local" name="departure_at" value="${esc(tripDateInputValue(trip?.departure_at || ''))}" ${lockAttr} required><small class="muted">يمكن تعديل الوقت عند تعديل رحلة قائمة.</small></div><div class="field"><label for="trip-editor-arrival">وقت الوصول</label><input id="trip-editor-arrival" type="datetime-local" name="arrival_at" value="${esc(tripDateInputValue(trip?.arrival_at || ''))}" ${lockAttr} required><small class="muted">يمكن تعديل الوقت عند تعديل رحلة قائمة.</small><div class="trip-arrival-alert" role="alert" hidden></div></div>` : `<input id="trip-editor-departure" type="hidden" name="departure_at" value=""><input id="trip-editor-arrival" type="hidden" name="arrival_at" value="">`}
      <div class="field wide"><div class="trip-editor-price-note" id="trip-editor-price-note">${trip ? `العملة والأسعار الحالية تُقرأ من أسعار المقاطع المنسوخة للرحلة رقم ${esc(trip.trip_number)}.` : 'سيتم نسخ المقاعد والأسعار الحالية من المسار عند إنشاء الرحلة.'}</div></div>
      <div class="field wide"><small class="muted">${lockOperational ? 'هذه الرحلة مرتبطة بحجوزات، لذلك يمكن تعديل عمولة الوكيل فقط دون الرقم أو المواعيد أو عدد المقاعد.' : (editing ? 'يمكن تعديل رقم الرحلة والمواعيد. العلاقات التشغيلية مثل الشركة والمسار محمّلة من قاعدة البيانات وغير قابلة للتغيير بعد الإنشاء.' : (companyMode ? 'اختر المسار والباص والتاريخ؛ يُجلب نوع الباص وعدد المقاعد تلقائيًا من الباص، ويمكنك تحديد سائق أو تركه دون تحديد. المنصة وسيط حجز ولا تملك باصات، لذا يمكن الاعتماد على مقاعد الوسيط.' : 'اختر الشركة والمسار والمقطع والتاريخ ونوع الباص؛ يعبئ النظام المواعيد ورقم الرحلة تلقائيًا. المنصة وسيط حجز ولا تملك باصات؛ سيتم استخدام مقاعد الوسيط تلقائيًا.'))}</small></div>
      <div class="field"><label>&nbsp;</label><button id="trip-editor-submit" class="btn btn-primary" type="submit">${editing ? 'حفظ تعديل الرحلة' : 'إنشاء الرحلة'}</button></div>
    </form>`;
  };
  const bindTripEditor = (layer, ctx, host, mode, trip = null) => {
    const form = $('#trip-editor-form', layer); const company = $('#trip-editor-company', layer); const route = $('#trip-editor-route', layer); const subroute = $('#trip-editor-subroute', layer); const seatCount = $('#trip-editor-seat-count', layer); const scheduleMode = $('#trip-editor-schedule-mode', layer); const date = $('#trip-editor-date', layer); const number = $('#trip-editor-number', layer); const departure = $('#trip-editor-departure', layer); const arrival = $('#trip-editor-arrival', layer); const submit = $('#trip-editor-submit', layer); const weekdayMenu = $('#trip-weekday-menu', layer); const weekdayInputs = $$('input[name="weekdays"]', weekdayMenu); const busType = $('#trip-editor-bus-type', layer);
    const editing = mode === 'edit';
    const companyMode = !ctx.isSuper;
    const bus = $('#trip-editor-bus', layer); const driver = $('#trip-editor-driver', layer); const busTypeDisplay = $('#trip-editor-bus-type-display', layer); const seatSource = $('#trip-editor-seat-source', layer);
    const activeSubroute = (id) => ctx.operations.subroutes.find(item => Number(item.id) === Number(id) && item.status === 'active');
    const renderRouteSegments = (routeId) => { const preview = $('#trip-route-segments-preview', layer); if (!preview) return; const linked = ctx.operations.route_subroute_links.filter(link => Number(link.route_id) === Number(routeId)).sort((a, b) => Number(a.stop_order || 0) - Number(b.stop_order || 0)); if (!routeId) { preview.innerHTML = '<div class="trip-segments-empty">اختر المسار الرئيسي لعرض المدن والأوقات والأسعار المرتبطة به.</div>'; return; } if (!linked.length) { preview.innerHTML = '<div class="trip-segments-empty">لا توجد مقاطع مرتبطة بهذا المسار الرئيسي.</div>'; return; } preview.innerHTML = `<div class="trip-segments-head"><strong>مقاطع المسار المرتبطة</strong><span class="muted">${linked.length} مقطع</span></div><div class="trip-segments-container">${linked.map(link => { const subroute = activeSubroute(link.subroute_id) || link; const symbol = subroute.currency_symbol || link.currency_code || ''; return `<article class="trip-segment-card"><div class="trip-segment-cities"><b>${esc(subroute.origin_city_name || link.origin_city_name || '—')}</b><i>←</i><b>${esc(subroute.destination_city_name || link.destination_city_name || '—')}</b></div><div class="trip-segment-times"><div class="field-sm"><label>الحضور</label><input type="time" name="segment_attendance[${esc(link.subroute_id)}]" value="${esc(tripTimeInput(subroute.origin_arrival_time || link.origin_arrival_time, subroute.origin_departure_time || link.origin_departure_time))}"></div><div class="field-sm"><label>المغادرة</label><input type="time" name="segment_departure[${esc(link.subroute_id)}]" value="${esc(String(subroute.origin_departure_time || link.origin_departure_time || "00:00").slice(0,5))}"></div></div><div class="trip-segment-price"><span>السعر</span><strong>${money(subroute.amount ?? link.amount, symbol)}</strong></div></article>`; }).join('')}</div>`; };
    const reset = (element, label) => { if (!element || editing) return; element.innerHTML = `<option value="">${label}</option>`; element.disabled = true; };
    const updateTimeLabels = () => { const departureLabel = $('#trip-editor-departure-label', layer); const arrivalLabel = $('#trip-editor-arrival-label', layer); if (departureLabel) departureLabel.textContent = tripTimeLabel(departure?.value); if (arrivalLabel) arrivalLabel.textContent = tripTimeLabel(arrival?.value); };
    const syncSchedule = () => { if (editing) return updateTimeLabels(); const selected = activeSubroute(subroute?.value); if (!selected || !date?.value) { if (departure) departure.value = ''; if (arrival) arrival.value = ''; updateTimeLabels(); return; } const departTime = String(selected.origin_departure_time || '').slice(0, 5); const arriveTime = String(selected.destination_arrival_time || '').slice(0, 5); if (!departTime || !arriveTime) return; const departAt = new Date(`${date.value}T${departTime}:00`); const arriveAt = new Date(`${date.value}T${arriveTime}:00`); if (arriveAt <= departAt) arriveAt.setDate(arriveAt.getDate() + 1); departure.value = localDateTimeValue(departAt); arrival.value = localDateTimeValue(arriveAt); number.value = `TR-${date.value.replaceAll('-', '')}-${String(route.value).padStart(3, '0')}-${String(subroute.value).padStart(3, '0')}`; updateTimeLabels(); };
    const syncSubroutes = () => { renderRouteSegments(route?.value); if (editing) return; reset(subroute, 'اختر المسار الرئيسي أولًا'); if (!route?.value) return; const linked = ctx.operations.route_subroute_links.filter(link => Number(link.route_id) === Number(route.value)).map(link => ({ link, item: activeSubroute(link.subroute_id) })).filter(entry => entry.item); subroute.disabled = false; subroute.innerHTML = `<option value="">اختر المسار الفرعي</option>${linked.map(({ link, item }) => `<option value="${esc(item.id)}">${esc(link.origin_city_name)} ← ${esc(link.destination_city_name)} — ${tripTimeLabel(item.origin_departure_time)} إلى ${tripTimeLabel(item.destination_arrival_time)}</option>`).join('')}`; subroute.value = linked[0]?.item?.id || ''; syncSchedule(); };
    const syncCompany = () => { if (editing) return; const companyId = Number(company?.value); reset(route, 'اختر الشركة أولًا'); reset(subroute, 'اختر المسار الرئيسي أولًا'); if (!companyId) { if (submit) submit.disabled = true; return; } const routes = ctx.operations.routes.filter(item => Number(item.company_id) === companyId && item.status === 'active'); route.disabled = false; route.innerHTML = `<option value="">اختر المسار الرئيسي</option>${tripFieldOptions(routes, item => `${item.code} — ${item.name_ar}`)}`; if (submit) submit.disabled = false; syncSchedule(); };
    const updateWeekdaySummary = () => { const count = weekdayInputs.filter(input => input.checked).length; const summary = $('[data-weekday-summary]', weekdayMenu); if (summary) summary.textContent = `(${count})`; };
    weekdayInputs.forEach(input => input.addEventListener('change', updateWeekdaySummary));
    $('[data-weekday-all]', weekdayMenu)?.addEventListener('click', () => { const shouldCheck = weekdayInputs.some(input => !input.checked); weekdayInputs.forEach(input => { input.checked = shouldCheck; }); updateWeekdaySummary(); });
    $('[data-weekday-search]', weekdayMenu)?.addEventListener('input', event => { const query = String(event.target.value || '').trim(); $$('[data-weekday-option]', weekdayMenu).forEach(option => { option.hidden = query !== '' && !option.textContent.includes(query); }); });
    updateWeekdaySummary();
    if (!editing && company && ctx.operations.companies.length === 1) { company.value = String(ctx.operations.companies[0].id); syncCompany(); }
    const syncScheduleMode = () => { const recurring = scheduleMode?.value === 'recurring'; layer.querySelectorAll('[data-recurring-field]').forEach(field => { field.hidden = !recurring; }); if (!recurring && date?.value) { if ($('#trip-editor-end-date', layer)) $('#trip-editor-end-date', layer).value = date.value; } };
    // تعبئة عدد المقاعد تلقائيًا حسب نوع الباص: اقتصادي (normal) = 52، سياحي (VIP) = 32، مع إبقاء الحقل قابلًا للتعديل (لنموذج المدير).
    const seatDefaultsByBusType = { normal: 52, VIP: 32 };
    const syncSeatCountByBusType = () => { if (companyMode || editing || !busType || !seatCount) return; const target = seatDefaultsByBusType[busType.value]; if (target) seatCount.value = String(target); };
    // نموذج الشركة: نوع الباص وعدد المقاعد يُجلبان تلقائيًا من الباص المختار، ويصبح الحقلان للعرض فقط عند اختيار باص.
    const syncBusDerived = () => {
      if (!companyMode || !bus || !seatCount) return;
      const option = bus.selectedOptions?.[0];
      if (bus.value && option) {
        const type = busTypeValue(option.dataset.busType);
        if (busType) busType.value = type;
        if (busTypeDisplay) busTypeDisplay.textContent = busTypeLabel(type);
        if (option.dataset.seatCount) seatCount.value = option.dataset.seatCount;
        seatCount.readOnly = true;
        if (seatSource) seatSource.textContent = `مقاعد الباص: ${String(option.textContent || '').trim()}`;
      } else {
        if (busTypeDisplay) busTypeDisplay.textContent = busTypeLabel(busType?.value || 'normal');
        seatCount.readOnly = false;
        if (seatSource) seatSource.textContent = editing ? 'مقاعد الوسيط — لا يوجد باص تابع للمنصة.' : 'مقاعد الوسيط — سيتم إنشاء مخزون المقاعد تلقائيًا حسب العدد المدخل.';
      }
    };
    busType?.addEventListener('change', syncSeatCountByBusType);
    bus?.addEventListener('change', syncBusDerived);
    syncSeatCountByBusType();
    syncBusDerived();
    // تنبيه فوري: لا يجوز أن تتجاوز عمولة الوكيل قيمة التذكرة (سعر المقطع المختار).
    const commissionValue = $('[name="agent_commission_value"]', layer);
    const commissionType = $('[name="agent_commission_type"]', layer);
    const commissionAlert = $('.trip-commission-alert', layer);
    const arrivalAlert = $('.trip-arrival-alert', layer);
    const ticketPrice = () => { const selected = activeSubroute(subroute?.value); return selected ? Number(selected.amount || 0) : 0; };
    const setCommissionAlert = (message) => { if (!commissionAlert) return; if (message) { commissionAlert.hidden = false; commissionAlert.textContent = message; commissionValue?.classList.add('is-invalid'); } else { commissionAlert.hidden = true; commissionAlert.textContent = ''; commissionValue?.classList.remove('is-invalid'); } };
    const validateCommission = () => {
      if (!commissionValue) return true;
      const raw = String(commissionValue.value ?? '').trim();
      if (raw === '') { setCommissionAlert(''); return true; }
      const value = Number(raw);
      if (!Number.isFinite(value) || value < 0) { setCommissionAlert('قيمة عمولة الوكيل يجب أن تكون رقمًا موجبًا.'); return false; }
      const type = commissionType?.value === 'fixed' ? 'fixed' : 'percentage';
      const price = ticketPrice();
      if (type === 'percentage' && value > 100) { setCommissionAlert('نسبة عمولة الوكيل يجب أن تكون بين 0 و100% من ربح التطبيق.'); return false; }
      if (type === 'fixed' && price > 0 && value > price) { setCommissionAlert(`مبلغ عمولة الوكيل لكل مسافر (${value}) يتجاوز قيمة التذكرة (${price}). لا يجوز أن تتجاوز العمولة سعر التذكرة.`); return false; }
      setCommissionAlert('');
      return true;
    };
    const setArrivalAlert = (message) => { if (!arrivalAlert) return; if (message) { arrivalAlert.hidden = false; arrivalAlert.textContent = message; arrival?.classList.add('is-invalid'); } else { arrivalAlert.hidden = true; arrivalAlert.textContent = ''; arrival?.classList.remove('is-invalid'); } };
    const validateArrival = () => {
      if (!editing || !departure || !arrival) return true;
      const departRaw = tripServerDateTime(departure.value); const arriveRaw = tripServerDateTime(arrival.value);
      const departAt = departRaw ? new Date(departRaw.replace(' ', 'T')) : null; const arriveAt = arriveRaw ? new Date(arriveRaw.replace(' ', 'T')) : null;
      if (!departAt || !arriveAt || Number.isNaN(departAt.getTime()) || Number.isNaN(arriveAt.getTime())) { setArrivalAlert('حدّد وقت المغادرة ووقت الوصول بشكل صحيح.'); return false; }
      if (arriveAt <= departAt) { setArrivalAlert('وقت الوصول يجب أن يكون بعد وقت المغادرة.'); return false; }
      setArrivalAlert('');
      return true;
    };
    company?.addEventListener('change', () => { syncCompany(); }); scheduleMode?.addEventListener('change', syncScheduleMode); route?.addEventListener('change', syncSubroutes); subroute?.addEventListener('change', () => { syncSchedule(); validateCommission(); }); date?.addEventListener('change', syncSchedule); departure?.addEventListener('change', () => { updateTimeLabels(); validateArrival(); }); arrival?.addEventListener('change', () => { updateTimeLabels(); validateArrival(); }); commissionValue?.addEventListener('input', validateCommission); commissionType?.addEventListener('change', validateCommission); renderRouteSegments(route?.value); syncScheduleMode(); updateTimeLabels(); validateCommission();
    form?.addEventListener('submit', async (event) => { event.preventDefault(); try { if (!validateCommission()) { showToast('راجع عمولة الوكيل؛ لا يجوز أن تتجاوز قيمة التذكرة.', 'error'); return; } if (!validateArrival()) { showToast('راجع مواعيد المغادرة والوصول قبل الحفظ.', 'error'); return; } const values = Object.fromEntries(new FormData(form)); values.weekdays = [...form.querySelectorAll('[name="weekdays"]:checked')].map(input => input.value); values.departure_at = tripServerDateTime(values.departure_at); values.arrival_at = tripServerDateTime(values.arrival_at); if (!editing && values.schedule_mode === 'recurring') { await api('admin/trips/recurring', { method: 'POST', body: JSON.stringify({ company_id: values.company_id, route_id: values.route_id, route_subroute_id: values.route_subroute_id, bus_id: values.bus_id, bus_type: values.bus_type, trip_type: values.trip_type, seat_count: values.seat_count, agent_commission_type: values.agent_commission_type, agent_commission_value: values.agent_commission_value, start_date: values.start_date, end_date: values.end_date, weekdays: values.weekdays, trip_number_prefix: 'TR' }) }); } else { delete values.schedule_mode; delete values.start_date; delete values.end_date; delete values.weekdays; const endpoint = editing ? `admin/trips/${trip.id}` : 'admin/trips'; const method = editing ? 'PUT' : 'POST'; if (editing) { delete values.route_id; delete values.route_subroute_id; if (!companyMode) delete values.bus_id; } await api(endpoint, { method, body: JSON.stringify(values) }); } closeModal(); showToast(editing ? 'تم تعديل الرحلة بنجاح.' : 'تم إنشاء الرحلة/الرحلات بنجاح.', 'success'); dashboardTrips(host); } catch (error) { showToast(error.message, 'error'); } });
  };
  const openTripEditor = (ctx, host, mode = 'create', trip = null) => { const layer = modal(`<h3>${mode === 'edit' ? 'تعديل الرحلة' : 'إضافة رحلة'}</h3><p class="muted">${mode === 'edit' ? 'تم تحميل بيانات الرحلة الحالية. عدّل الحقول المسموح بها ثم احفظ.' : 'أدخل بيانات الرحلة في لوحة مستقلة دون توسيع لوحة العرض الرئيسية.'}</p>${tripFormMarkup(ctx, mode, trip)}`, 'trip-editor-dialog'); bindTripEditor(layer, ctx, host, mode, trip); };
  const routeCityList = (item, operations = null) => {
    const links = (operations?.route_subroute_links || []).filter(link => Number(link.route_id) === Number(item.route_id)).sort((a, b) => Number(a.stop_order || 0) - Number(b.stop_order || 0));
    const cities = [];
    links.forEach(link => {
      const origin = String(link.origin_city_name || '').trim();
      const destination = String(link.destination_city_name || '').trim();
      if (origin && cities[cities.length - 1] !== origin) cities.push(origin);
      if (destination && cities[cities.length - 1] !== destination) cities.push(destination);
    });
    if (cities.length < 2) {
      [item.subroute_origin_city_name, item.subroute_destination_city_name].forEach(city => { const value = String(city || '').trim(); if (value && cities[cities.length - 1] !== value) cities.push(value); });
    }
    return cities.filter(Boolean);
  };
  const routeCitiesSummary = (item, operations = null) => { const cities = routeCityList(item, operations); return cities.length ? cities.join(' ← ') : '—'; };
  // سلسلة مدن/وجهات واضحة في جدول الرحلات مع دعم الوضعين النهاري والليلي.
  const routeCityChips = (item, operations = null) => {
    const cities = routeCityList(item, operations);
    if (!cities.length) return '<span class="trip-city-empty">—</span>';
    const origin = cities[0];
    const destination = cities.length > 1 ? cities[cities.length - 1] : '';
    const stops = cities.slice(1, -1);
    return `<div class="trip-route-chain" title="${esc(cities.join(' ← '))}"><span class="trip-city-chip trip-city-origin"><i class="bi bi-geo-alt" aria-hidden="true"></i>${esc(origin)}</span>${stops.map(city => `<i class="bi bi-arrow-left trip-route-arrow" aria-hidden="true"></i><span class="trip-city-chip trip-city-stop">${esc(city)}</span>`).join('')}${destination ? `<i class="bi bi-arrow-left trip-route-arrow" aria-hidden="true"></i><span class="trip-city-chip trip-city-destination"><i class="bi bi-flag" aria-hidden="true"></i>${esc(destination)}</span>` : ''}<span class="trip-city-count">${cities.length} وجهة</span></div>`;
  };
  const renderTripRows = (trips, canFinance = false, operations = null, displaySettings = {}) => trips.map(item => {
    const showCompanyCost = canFinance && Number(displaySettings.show_company_cost ?? 0) === 1;
    const showAvailableSeats = Number(displaySettings.show_available_seats ?? 1) === 1;
    const showBookingsButton = Number(displaySettings.show_bookings_button ?? 1) === 1;
    const total = Number(item.total_seats ?? item.seat_count ?? 0);
    const booked = Number(item.booked_seats ?? 0);
    const available = Math.max(0, Number(item.available_seats ?? (total - booked)));
    const margin = Number(item.sale_amount || 0) - Number(item.company_amount || 0);
    const subroute = routeCityChips(item, operations);
    const finance = showCompanyCost ? `<td data-label="سعر الشركة علينا">${money(item.company_amount, item.currency_symbol)}</td><td data-label="هامش الربح"><strong class="trip-margin ${margin >= 0 ? 'positive' : 'negative'}">${money(margin, item.currency_symbol)}</strong></td>` : '';
    const seatCell = showAvailableSeats ? `<td data-label="المقاعد"><strong>${available}</strong> متاح من ${total}<small class="muted">${booked} محجوز</small></td>` : '';
    // مصدر المقاعد: باص حقيقي تابع للشركة مقابل مخزون مقاعد الوسيط (الباص الوهمي).
    const mediatorSeats = Number(item.bus_is_virtual ?? 0) === 1 || !item.bus_id;
    const seatSourceCell = mediatorSeats
      ? `<span class="mediator-seat-badge">مقاعد وسيط</span><small class="muted">الفئة: ${esc(busTypeLabel(item.bus_type))}</small>`
      : `<span class="bus-seat-badge">مقاعد الباص</span><small class="muted">${esc(item.bus_name || 'باص الشركة')} · الفئة: ${esc(busTypeLabel(item.bus_type))}</small>`;
    const bookingsButton = showBookingsButton ? `<button class="btn btn-outline btn-sm" data-trip-bookings="${esc(item.id)}" title="عرض الحجوزات"><i class="bi bi-people"></i> الحجوزات</button>` : '';
    return `<tr data-trip-row-id="${esc(item.id)}">
      <td data-label="رقم الرحلة"><strong dir="ltr">${esc(item.trip_number)}</strong><small class="muted">${esc(item.trip_type === 'international' ? 'دولية' : 'محلية')}</small></td>
      <td data-label="الشركة">${esc(item.company_name)}</td>
      <td data-label="المسار الرئيسي">${esc(item.route_name)}</td>
      <td data-label="المسار الفرعي / المدن">${subroute}</td>
      <td data-label="مصدر المقاعد">${seatSourceCell}</td>
      <td data-label="التاريخ واليوم">${tripDateTimeLabel(item.departure_at)}</td>
      <td data-label="وقت الحضور">${tripTimeLabel(item.attendance_time || item.departure_at)}</td>
      <td data-label="وقت المغادرة">${tripTimeLabel(item.departure_at)}</td>
      <td data-label="سعر البيع"><strong>${money(item.sale_amount, item.currency_symbol)}</strong><small class="muted">${esc(item.currency_code || '')}</small></td>
      ${finance}
      ${seatCell}
      <td data-label="الحالة">${status(item.status)}</td>
      <td data-label="الإجراءات">
        <div class="trip-actions-cell">
          <button class="btn btn-outline btn-sm" data-trip-edit="${esc(item.id)}" title="تعديل البيانات"><i class="bi bi-pencil"></i> تعديل</button>
          <button class="btn btn-outline btn-sm" data-trip-single-price="${esc(item.id)}" title="تعديل السعر"><i class="bi bi-currency-dollar"></i> السعر</button>
          <button class="btn btn-outline btn-sm" data-trip-workflow="${esc(item.id)}" title="سير العمل التشغيلي"><i class="bi bi-diagram-3"></i> سير العمل</button>
          ${bookingsButton}
          <button class="btn btn-outline btn-sm" data-trip-status="${esc(item.id)}" title="تغيير الحالة"><i class="bi bi-info-circle"></i> الحالة</button>
          <button class="btn btn-danger-outline btn-sm" data-trip-delete="${esc(item.id)}" title="حذف الرحلة"><i class="bi bi-trash"></i> حذف</button>
        </div>
      </td>
    </tr>`;
  }).join('');

  const openTripSinglePriceEditor = async (trip, ctx, host) => {
    const filters = { company_id: trip.company_id, from: String(trip.departure_at).slice(0, 10), to: String(trip.departure_at).slice(0, 10) };
    await openTripPriceEditor(ctx, host, filters);
  };

  const openTripBookings = async (trip, ctx, host, displaySettings = {}) => {
    const layer = modal(`<h3>حجوزات الرحلة</h3><p class="muted">${esc(trip.trip_number)} — ${esc(trip.company_name)} · جارٍ تحميل الحجوزات…</p>`, 'trip-bookings-dialog');
    try {
      const response = await api(`admin/trips/${trip.id}/bookings`);
      const items = response.items || [];
      const showCommission = ctx.canManageFinance && Number(displaySettings.show_agent_commission ?? 1) === 1;
      const labels = { pending: 'بانتظار التأكيد', confirmed: 'مؤكد', rejected: 'مرفوض', cancelled: 'ملغى', completed: 'مكتمل', expired: 'منتهي' };
      const rows = items.map(item => `<tr><td data-label="رقم الحجز" dir="ltr"><strong>${esc(item.booking_number)}</strong></td><td data-label="العميل">${esc(item.customer_name || 'عميل مباشر')}</td><td data-label="الوكيل">${esc(item.agent_name || 'حجز مباشر')}</td><td data-label="المسافرون">${esc(item.passenger_count || 0)}</td><td data-label="الإجمالي">${money(item.total_amount, item.currency_symbol)}</td>${showCommission ? `<td data-label="عمولة الوكيل">${money(item.commission_amount, item.currency_symbol)}</td>` : ''}<td data-label="الحالة"><span class="status ${item.status === 'confirmed' ? 'active' : item.status === 'pending' ? 'pending' : 'cancelled'}">${esc(labels[item.status] || item.status)}</span></td><td data-label="تاريخ الإنشاء">${dateTime(item.created_at)}</td><td data-label="الإجراء"><button type="button" class="btn btn-outline btn-sm" data-trip-booking-detail="${esc(item.id)}">عرض التفاصيل</button></td></tr>`).join('') || `<tr><td colspan="${showCommission ? 9 : 8}">${empty('لا توجد حجوزات لهذه الرحلة.')}</td></tr>`;
      layer.innerHTML = `<div class="modal-heading-row"><div><h3>حجوزات الرحلة</h3><p class="muted">${esc(trip.trip_number)} — ${esc(trip.company_name)}</p></div><span class="status active">${items.length} حجز</span></div><div class="table-scroll trip-bookings-table-wrap"><table class="data-table trip-bookings-table"><thead><tr><th>رقم الحجز</th><th>العميل</th><th>الوكيل</th><th>المسافرون</th><th>الإجمالي</th>${showCommission ? '<th>عمولة الوكيل</th>' : ''}<th>الحالة</th><th>تاريخ الإنشاء</th><th>الإجراء</th></tr></thead><tbody>${rows}</tbody></table></div><div class="modal-actions"><button class="btn btn-outline" type="button" data-trip-bookings-close>إغلاق</button></div>`;
      $('[data-trip-bookings-close]', layer)?.addEventListener('click', closeModal);
      $$('[data-trip-booking-detail]', layer).forEach(button => button.addEventListener('click', () => showBookingDetail(Number(button.dataset.tripBookingDetail))));
    } catch (error) { closeModal(); showToast(error.message || 'تعذر جلب حجوزات الرحلة.', 'error'); }
  };

  const openTripWorkflow = (trip, ctx, host) => {
    const sequence = ['scheduled', 'open', 'boarding', 'completed'];
    const transitions = {
      scheduled: ['open', 'cancelled'],
      open: ['scheduled', 'boarding', 'cancelled', 'expired'],
      boarding: ['open', 'completed', 'cancelled'],
      completed: ['boarding'],
      cancelled: ['scheduled'],
      expired: ['open']
    };
    const currentIndex = sequence.indexOf(trip.status);
    const steps = sequence.map((value, index) => `<div class="trip-workflow-step ${value === trip.status ? 'current' : (currentIndex !== -1 && index < currentIndex) ? 'done' : ''}"><span>${(currentIndex !== -1 && index < currentIndex) ? '✓' : index + 1}</span><div><b>${tripStatusLabel(value)}</b><small>${value === trip.status ? 'المرحلة الحالية' : (currentIndex !== -1 && index < currentIndex) ? 'تم اجتيازها' : 'مرحلة لاحقة'}</small></div></div>`).join('');
    const actions = (transitions[trip.status] || []).map(value => {
      const isDanger = ['cancelled'].includes(value);
      const isBack = (sequence.indexOf(value) !== -1 && sequence.indexOf(trip.status) !== -1 && sequence.indexOf(value) < sequence.indexOf(trip.status)) || (trip.status === 'cancelled' || trip.status === 'expired');
      return `<button type="button" class="btn ${isDanger ? 'btn-danger-outline' : isBack ? 'btn-outline' : 'btn-primary'}" data-workflow-status="${value}">${isDanger ? 'إلغاء الرحلة' : isBack ? `تراجع إلى ${tripStatusLabel(value)}` : `نقل إلى ${tripStatusLabel(value)}`}</button>`;
    }).join('');
    const layer = modal(`<h3>سير عمل الرحلة</h3><p class="muted">${esc(trip.trip_number)} — ${esc(trip.company_name)}</p><div class="trip-workflow-summary"><span><b>المسار</b>${esc(trip.route_name || '—')}</span><span><b>الباص</b>${esc(trip.bus_name || 'مقاعد وسيط')}</span><span><b>المقاعد</b>${Number(trip.available_seats ?? 0)} متاح من ${Number(trip.total_seats ?? trip.seat_count ?? 0)}</span><span><b>الجدولة</b>${tripDateTimeLabel(trip.departure_at)}</span></div><div class="trip-workflow-timeline">${steps}</div><p class="workflow-hint">تسلسل الرحلة: مجدولة ← مفتوحة ← قيد الصعود ← مكتملة. يمكنك الانتقال بين الحالات أو التراجع عند الضرورة لتصحيح الأخطاء التشغيلية.</p><div class="modal-actions">${actions || '<span class="muted">لا توجد إجراءات انتقال متاحة لهذه الحالة.</span>'}</div>`, 'trip-workflow-dialog');
    layer.querySelectorAll('[data-workflow-status]').forEach(button => button.addEventListener('click', async () => { button.disabled = true; try { const result = await api(`admin/trips/${trip.id}/status`, { method: 'PUT', body: JSON.stringify({ status: button.dataset.workflowStatus }) }); closeModal(); showToast(result.affected_bookings ? `تم تحديث الحالة وتحديث ${result.affected_bookings} حجز.` : 'تم تحديث سير عمل الرحلة.', 'success'); clearOperationContextCache?.(); dashboardTrips(host); } catch (error) { button.disabled = false; showToast(error.message, 'error'); } }));
  };

  const openTripPriceEditor = async (ctx, host, filters) => {
    const layer = modal('<h3>تعديل أسعار الرحلات</h3><p class="muted">جارٍ جلب الرحلات والأسعار السابقة ضمن الشركة ونطاق التاريخ المحددين...</p>', 'trip-price-dialog');
    try {
      const response = await api('admin/trips/prices/preview', { method: 'POST', body: JSON.stringify({ company_id: filters.company_id, from: filters.from, to: filters.to }) });
      const preview = response.preview || {};
      const trips = preview.trips || [];
      if (!trips.length) {
        layer.innerHTML = '<h3>تعديل أسعار الرحلات</h3><div class="trip-price-empty">لا توجد رحلات بأسعار مسجلة ضمن الشركة ونطاق التاريخ المحددين.</div><div class="modal-actions"><button class="btn btn-outline" type="button" data-price-close>إغلاق</button></div>';
        $('[data-price-close]', layer)?.addEventListener('click', closeModal);
        return;
      }
      const groups = trips.map(trip => {
        const segments = trip.segments || [];
        const samePrice = segments.length > 0 && segments.every(segment => Number(segment.currency_id) === Number(segments[0].currency_id) && Math.abs(Number(segment.previous_amount) - Number(segments[0].previous_amount)) < 0.000001);
        const segmentKeys = segments.map(segment => `${segment.route_segment_id}:${segment.currency_id}`).join(',');
        const fields = samePrice ? `<div class="field wide trip-price-all-field"><label>سعر البيع للكل <small>(${esc(segments[0].currency_code || '')})</small></label><small class="trip-price-previous">السعر السابق: ${money(segments[0].previous_amount, segments[0].currency_symbol)}</small><input type="number" min="0.01" step="0.01" value="${esc(segments[0].previous_amount)}" data-price-all required></div>` : `<div class="trip-price-different-note wide">توجد أسعار مختلفة؛ عدّل السعر لكل مقطع كما يلزم.</div>${segments.map(segment => `<div class="field trip-price-segment-field"><label>${esc(segment.origin_city_name)} ← ${esc(segment.destination_city_name)} <small>(${esc(segment.currency_code || '')})</small></label><small class="trip-price-previous">السعر السابق: ${money(segment.previous_amount, segment.currency_symbol)}</small><input type="number" min="0.01" step="0.01" value="${esc(segment.previous_amount)}" data-price-segment="${esc(segment.route_segment_id)}:${esc(segment.currency_id)}" required></div>`).join('')}`;
        return `<section class="trip-price-group" data-price-trip="${esc(trip.id)}" data-price-segments="${esc(segmentKeys)}"><div class="trip-price-group-head"><div><strong>${esc(trip.trip_number)}</strong><span>${esc(trip.company_name)} · ${esc(trip.route_name)}</span></div><small>${tripDateTimeLabel(trip.departure_at)} · ${trip.trip_type === 'international' ? 'دولية' : 'محلية'}</small></div><div class="form-grid trip-price-fields">${fields}</div></section>`;
      }).join('');
      layer.innerHTML = `<h3>تعديل أسعار الرحلات</h3><p class="muted">الرحلات المحددة: ${trips.length} · من ${esc(preview.from)} إلى ${esc(preview.to)}. يظهر السعر السابق بجانب كل حقل قبل الحفظ.</p><div class="trip-price-groups">${groups}</div><div class="modal-actions"><button class="btn btn-primary" type="button" id="trip-price-save">حفظ الأسعار الجديدة</button><button class="btn btn-outline" type="button" data-price-close>إلغاء</button></div>`;
      $('[data-price-close]', layer)?.addEventListener('click', closeModal);
      $('#trip-price-save', layer)?.addEventListener('click', async event => {
        const button = event.currentTarget;
        const updates = [...layer.querySelectorAll('[data-price-trip]')].map(group => {
          const keys = String(group.dataset.priceSegments || '').split(',').filter(Boolean);
          const all = group.querySelector('[data-price-all]');
          const prices = all ? keys.map(key => { const [route_segment_id, currency_id] = key.split(':'); return { route_segment_id, currency_id, amount: all.value }; }) : [...group.querySelectorAll('[data-price-segment]')].map(input => { const [route_segment_id, currency_id] = String(input.dataset.priceSegment).split(':'); return { route_segment_id, currency_id, amount: input.value }; });
          return { trip_id: group.dataset.priceTrip, prices };
        });
        if (!updates.some(update => update.prices.some(price => Number(price.amount) > 0))) { showToast('أدخل سعرًا صحيحًا قبل الحفظ.', 'error'); return; }
        button.disabled = true;
        try {
          const result = await api('admin/trips/prices', { method: 'PUT', body: JSON.stringify({ company_id: filters.company_id, from: filters.from, to: filters.to, updates }) });
          closeModal(); showToast(`تم حفظ ${result.result?.changed_prices || 0} سعر وتحديث ${result.result?.affected_trips || 0} رحلة.`, 'success'); clearOperationContextCache?.(); dashboardTrips(host);
        } catch (error) { button.disabled = false; showToast(error.message || 'تعذر حفظ أسعار الرحلات.', 'error'); }
      });
    } catch (error) { closeModal(); showToast(error.message || 'تعذر معاينة أسعار الرحلات.', 'error'); }
  };

  dashboardTrips = async function(host) {
    const ctx = await operationContext(true);
    let displaySettings = { show_company_cost: 0, show_available_seats: 1, show_bookings_button: 1, show_agent_commission: 1 };
    try { displaySettings = (await api('admin/trip-display-settings')).settings || displaySettings; } catch {}
    const trips = ctx.operations.trips || [];
    const allCompanies = ctx.operations.companies || [];
    const allRoutes = ctx.operations.routes || [];
    // توحيد خيارات فلتر «نوع الباص» إلى القيمتين المعتمدتين فقط (سياحي/اقتصادي) بدل عرض القيم الخام المكررة.
    const actualBusTypes = [...new Set([...ctx.operations.buses.map(item => item.bus_type), ...trips.map(item => item.bus_type)].filter(Boolean).map(value => busTypeValue(value)))];
    const statuses = ['scheduled', 'open', 'boarding', 'completed', 'cancelled', 'expired'];
    const showCompanyCost = ctx.canManageFinance && Number(displaySettings.show_company_cost ?? 0) === 1;
    const showAvailableSeats = Number(displaySettings.show_available_seats ?? 1) === 1;
    const showBookingsButton = Number(displaySettings.show_bookings_button ?? 1) === 1;
    const financeHead = showCompanyCost ? '<th>سعر الشركة علينا</th><th>هامش الربح</th>' : '';
    const seatHead = showAvailableSeats ? '<th>المقاعد</th>' : '';
    const tableColumnCount = 11 + (showCompanyCost ? 2 : 0) + (showAvailableSeats ? 1 : 0);
    host.innerHTML = `${dashTitle('الرحلات', 'عرض كامل للرحلات والفلاتر والنموذج التشغيلي مع الحفاظ على البيانات والصلاحيات.', '<button type="button" class="btn btn-primary" id="trip-add-button">＋ إضافة رحلة</button>')}
      <section class="panel trip-management-board"><div class="panel-head"><div><h3>إدارة وعرض الرحلات</h3><span class="muted" id="trip-filter-count">عرض ${trips.length} رحلة</span></div><span class="status active">بيانات مباشرة</span></div><div class="panel-body">
        <form id="trip-filter-form" class="form-grid trip-filter-form" autocomplete="off">
          <div class="field"><label for="trip-filter-company">الشركة</label><select id="trip-filter-company" name="company_id"><option value="">كل الشركات</option>${allCompanies.map(item => `<option value="${esc(item.id)}">${esc(item.trade_name)}</option>`).join('')}</select></div>
          <div class="field"><label for="trip-filter-route">المسار الرئيسي</label><select id="trip-filter-route" name="route_id" disabled><option value="">اختر الشركة أولًا</option></select></div>
          <div class="field"><label for="trip-filter-bus-type">نوع الباص</label><select id="trip-filter-bus-type" name="bus_type"><option value="">كل الأنواع</option>${actualBusTypes.map(value => `<option value="${esc(value)}">${esc(busTypeLabel(value))}</option>`).join('')}</select></div>
          <div class="field"><label for="trip-filter-trip-type">نوع الرحلة</label><select id="trip-filter-trip-type" name="trip_type"><option value="">كل الرحلات</option><option value="local">محلي</option><option value="international">دولي</option></select></div>
          <div class="field"><label for="trip-filter-date-mode">طريقة البحث بالتاريخ</label><select id="trip-filter-date-mode" name="date_mode"><option value="none">كل التواريخ</option><option value="single">تاريخ محدد</option><option value="range">بين تاريخين</option></select></div>
          <div class="field" data-trip-date-field="single" hidden><label for="trip-filter-date">التاريخ</label><input id="trip-filter-date" name="date" type="date"></div>
          <div class="field" data-trip-date-field="range" hidden><label for="trip-filter-from">من تاريخ</label><input id="trip-filter-from" name="from" type="date"></div>
          <div class="field" data-trip-date-field="range" hidden><label for="trip-filter-to">إلى تاريخ</label><input id="trip-filter-to" name="to" type="date"></div>
          <div class="field"><label for="trip-filter-status">الحالة</label><select id="trip-filter-status" name="status"><option value="">كل الحالات</option>${statuses.map(value => `<option value="${value}">${tripStatusLabel(value)}</option>`).join('')}</select></div>
          <div class="field filter-actions"><label>&nbsp;</label><button class="btn btn-outline" type="button" id="trip-filter-clear">مسح الفلاتر</button></div>
        </form>
        <div class="trip-price-tools"><span class="muted">لتعديل الأسعار، اختر شركة وحدد طريقة البحث «بين تاريخين» ثم اختر النطاق.</span><button type="button" class="btn btn-outline" id="trip-price-edit" disabled>تعديل الأسعار</button></div>
        <div class="table-scroll"><table class="data-table trips-management-table"><thead><tr><th>رقم الرحلة</th><th>الشركة</th><th>المسار الرئيسي</th><th>المسار الفرعي / المدن</th><th>مصدر المقاعد</th><th>التاريخ واليوم</th><th>وقت الحضور</th><th>وقت المغادرة</th><th>سعر البيع</th>${financeHead}${seatHead}<th>الحالة</th><th>الإجراءات</th></tr></thead><tbody id="trip-table-body"></tbody></table></div><nav class="trip-pagination" aria-label="ترقيم الرحلات" id="trip-pagination"></nav>
      </div></section>`;

    const filterForm = $('#trip-filter-form', host); const body = $('#trip-table-body', host); const count = $('#trip-filter-count', host); const pagination = $('#trip-pagination', host); let page = 1; const pageSize = Math.max(trips.length, 1);
    const routeSelect = $('#trip-filter-route', host); const companySelect = $('#trip-filter-company', host); const dateMode = $('#trip-filter-date-mode', host); const priceButton = $('#trip-price-edit', host);
    const syncFilterRoutes = () => { const companyId = Number(companySelect.value || 0); const filteredRoutes = allRoutes.filter(item => companyId && Number(item.company_id) === companyId); routeSelect.innerHTML = `<option value="">${companyId ? 'كل مسارات الشركة' : 'اختر الشركة أولًا'}</option>${filteredRoutes.map(item => `<option value="${esc(item.id)}">${esc(item.code)} — ${esc(item.name_ar)}</option>`).join('')}`; routeSelect.disabled = !companyId; };
    const syncDateFields = () => { const mode = dateMode.value; host.querySelectorAll('[data-trip-date-field]').forEach(field => { field.hidden = field.dataset.tripDateField !== mode; }); };
    const syncPriceButton = () => { const values = Object.fromEntries(new FormData(filterForm)); const ready = Boolean(values.company_id && values.date_mode === 'range' && values.from && values.to && values.from <= values.to); if (priceButton) priceButton.disabled = !ready; };
    const matches = () => { const values = Object.fromEntries(new FormData(filterForm)); const from = values.date_mode === 'single' ? values.date : values.from; const to = values.date_mode === 'single' ? values.date : values.to; return trips.filter(item => { const date = String(item.departure_at || '').slice(0, 10); const text = [item.trip_number, item.company_name, item.route_name, item.subroute_origin_city_name, item.subroute_destination_city_name, item.bus_name, item.bus_type].filter(Boolean).join(' ').toLocaleLowerCase('ar'); return (!values.company_id || Number(item.company_id) === Number(values.company_id)) && (!values.route_id || Number(item.route_id) === Number(values.route_id)) && (!values.bus_type || busTypeValue(item.bus_type) === String(values.bus_type)) && (!values.trip_type || String(item.trip_type) === String(values.trip_type)) && (!values.status || String(item.status) === String(values.status)) && (!from || date >= from) && (!to || date <= to) && text; }); };
    const redraw = () => { const filtered = matches(); page = Math.min(page, Math.max(1, Math.ceil(filtered.length / pageSize))); const pageItems = filtered.slice((page - 1) * pageSize, page * pageSize); body.innerHTML = pageItems.length ? renderTripRows(pageItems, ctx.canManageFinance, ctx.operations, displaySettings) : `<tr><td colspan="${tableColumnCount}">${empty('لا توجد رحلات مطابقة للفلاتر الحالية.')}</td></tr>`; count.textContent = `عرض ${filtered.length} من ${trips.length} رحلة`; pagination.innerHTML = filtered.length > pageSize ? Array.from({ length: Math.ceil(filtered.length / pageSize) }, (_, index) => `<button type="button" class="btn btn-outline btn-sm ${index + 1 === page ? 'active' : ''}" data-trip-page="${index + 1}">${index + 1}</button>`).join('') : ''; pagination.querySelectorAll('[data-trip-page]').forEach(button => button.addEventListener('click', () => { page = Number(button.dataset.tripPage); redraw(); }));
      body.querySelectorAll('[data-trip-edit]').forEach(button => button.addEventListener('click', () => { const trip = trips.find(item => Number(item.id) === Number(button.dataset.tripEdit)); if (trip) openTripEditor(ctx, host, 'edit', trip); }));
      body.querySelectorAll('[data-trip-bookings]').forEach(button => button.addEventListener('click', () => { const trip = trips.find(item => Number(item.id) === Number(button.dataset.tripBookings)); if (trip) openTripBookings(trip, ctx, host, displaySettings); }));
      body.querySelectorAll('[data-trip-single-price]').forEach(button => button.addEventListener('click', () => { const trip = trips.find(item => Number(item.id) === Number(button.dataset.tripSinglePrice)); if (trip) openTripSinglePriceEditor(trip, ctx, host); }));
      body.querySelectorAll('[data-trip-workflow]').forEach(button => button.addEventListener('click', () => { const trip = trips.find(item => Number(item.id) === Number(button.dataset.tripWorkflow)); if (trip) openTripWorkflow(trip, ctx, host); }));
      body.querySelectorAll('[data-trip-status]').forEach(button => button.addEventListener('click', () => { const trip = trips.find(item => Number(item.id) === Number(button.dataset.tripStatus)); if (!trip) return; const layer = modal(`<h3>تغيير حالة الرحلة</h3><p class="muted">${esc(trip.trip_number)} — ${esc(trip.company_name)}</p><p class="workflow-hint">المسار التشغيلي: مجدولة ← مفتوحة ← قيد الصعود ← مكتملة.</p><form id="trip-status-form"><select name="status" class="search-input">${statuses.map(value => `<option value="${value}" ${value === trip.status ? 'selected' : ''}>${tripStatusLabel(value)}</option>`).join('')}</select><button class="btn btn-primary" type="submit" style="margin-top:14px">حفظ الحالة</button></form>`, 'trip-status-dialog'); $('#trip-status-form', layer)?.addEventListener('submit', async event => { event.preventDefault(); try { const result = await api(`admin/trips/${trip.id}/status`, { method: 'PUT', body: JSON.stringify(Object.fromEntries(new FormData(event.currentTarget))) }); closeModal(); showToast(result.affected_bookings ? `تم تحديث الرحلة و${result.affected_bookings} حجز مرتبط.` : 'تم تحديث حالة الرحلة.', 'success'); clearOperationContextCache?.(); dashboardTrips(host); } catch (error) { showToast(error.message, 'error'); } }); }));
      body.querySelectorAll('[data-trip-delete]').forEach(button => button.addEventListener('click', async () => { const trip = trips.find(item => Number(item.id) === Number(button.dataset.tripDelete)); if (!trip || !(await confirmDialog(`سيتم حذف الرحلة ${trip.trip_number} نهائيًا. هل تريد المتابعة؟`,'حذف الرحلة'))) return; try { await api(`admin/trips/${trip.id}`, { method: 'DELETE', body: '{}' }); showToast('تم حذف الرحلة.', 'success'); clearOperationContextCache?.(); dashboardTrips(host); } catch (error) { showToast(error.message, 'error'); } }));
    };
    companySelect.addEventListener('change', () => { syncFilterRoutes(); syncPriceButton(); page = 1; redraw(); }); dateMode.addEventListener('change', () => { syncDateFields(); syncPriceButton(); page = 1; redraw(); }); filterForm.querySelectorAll('select,input').forEach(input => input.addEventListener('change', () => { syncPriceButton(); page = 1; redraw(); })); filterForm.addEventListener('submit', event => { event.preventDefault(); syncPriceButton(); page = 1; redraw(); }); $('#trip-filter-clear', host).addEventListener('click', () => { filterForm.reset(); syncFilterRoutes(); syncDateFields(); syncPriceButton(); page = 1; redraw(); });
    priceButton?.addEventListener('click', () => { const values = Object.fromEntries(new FormData(filterForm)); openTripPriceEditor(ctx, host, values); });
    $('#trip-add-button', host)?.addEventListener('click', () => openTripEditor(ctx, host, 'create'));
    syncFilterRoutes(); syncDateFields(); syncPriceButton(); redraw();
  };
  function notificationIds(items) { return (items || []).map(item => String(item.id)).filter(Boolean); }
  async function refreshAdminSidebarBadges() { if (!state.user || role === 'customer') return; try { const data = await api('admin/sidebar-badges'); const badges = data.badges || {}; ['bookings','customers'].forEach(key => { const badge = document.querySelector(`[data-sidebar-badge="${key}"]`); if (!badge) return; const count = Number(badges[key] || 0); badge.textContent = count > 99 ? '99+' : String(count); badge.hidden = count < 1; badge.setAttribute('aria-label', `${count} ${key === 'bookings' ? 'حجوزات جديدة' : 'عملاء جدد'}`); }); } catch {} }
  async function markAdminNotificationsByType(type) { if (!state.user || role === 'customer') return; try { const data = await api('notifications'); const items = (Array.isArray(data.items) ? data.items : []).filter(item => item.type === type && !item.read_at); if (items.length) await Promise.allSettled(items.map(item => api(`notifications/${item.id}/read`, { method: 'PUT', body: '{}' }))); await refreshNotificationBadge(); } catch {} }
  async function refreshNotificationBadge({ autoPopup = false } = {}) { if (!state.user || role === 'customer') return; try { const data = await api('notifications'); const items = Array.isArray(data.items) ? data.items : []; const badge = $('#notification-badge'); const button = $('#open-notifications'); const count = Number(data.unread_count || 0); if (badge) { badge.textContent = count > 99 ? '99+' : String(count); badge.hidden = count < 1; } button?.classList.toggle('has-unread', count > 0); await refreshAdminSidebarBadges(); const currentIds = notificationIds(items); const stored = sessionStorage.getItem('admin-notification-ids'); if (stored === null) { sessionStorage.setItem('admin-notification-ids', JSON.stringify(currentIds)); } else if (autoPopup && !document.querySelector('.notifications-dialog') && items.some(item => !item.read_at && !JSON.parse(stored || '[]').includes(String(item.id)))) { sessionStorage.setItem('admin-notification-ids', JSON.stringify(currentIds)); showNotifications(false, data); } } catch {} }
  function startAdminNotificationPolling() { if (!state.user || role === 'customer') return; if (state.adminNotificationTimer) clearInterval(state.adminNotificationTimer); refreshNotificationBadge(); state.adminNotificationTimer = setInterval(() => { if (document.visibilityState !== 'hidden') refreshNotificationBadge({ autoPopup: true }); }, 20000); }
  showNotifications = async function(asPage = false, prefetched = null) {
    try {
      const data = prefetched || await api('notifications');
      const items = (Array.isArray(data.items) ? data.items : []).slice().sort((a, b) => String(b.created_at || '').localeCompare(String(a.created_at || '')));
      const unreadItems = items.filter((item) => !item.read_at);
      const readItems = items.filter((item) => item.read_at);
      const unreadCount = unreadItems.length;
      const rowMarkup = (item, unread) => `<button type="button" class="notification-row ${unread ? 'unread' : 'is-read'}" data-notification-id="${esc(item.id)}" data-unread="${unread ? '1' : '0'}"><span class="notification-row-icon">${item.type === 'new_booking' ? '▣' : '♢'}</span><span><b>${esc(item.title_ar)}</b><small>${esc(item.body_ar)}</small><em>${dateTime(item.created_at)}</em></span><i class="${unread ? '' : 'read-tag'}">${unread ? 'جديد' : 'مقروء'}</i></button>`;
      const unreadBlock = unreadItems.length ? unreadItems.map((item) => rowMarkup(item, true)).join('') : empty('لا توجد إشعارات غير مقروءة حاليًا.');
      const readBlock = readItems.length ? readItems.map((item) => rowMarkup(item, false)).join('') : empty('لا توجد إشعارات مقروءة.');
      const list = `<div class="notifications-group-label" data-unread-label>غير المقروء (${unreadItems.length})</div><div class="notifications-group" data-notifications-unread>${unreadBlock}</div><div class="notifications-group-label" data-read-label>المقروء (${readItems.length})</div><div class="notifications-group" data-notifications-read>${readBlock}</div>`;
      const content = `<div class="notifications-heading"><span class="status ${unreadCount ? 'pending' : 'active'}" data-notification-count>${unreadCount} غير مقروء</span><span class="muted">تظهر هنا إشعاراتك الخاصة فقط: غير المقروء أولًا ثم المقروء.</span></div><div class="notifications-list">${list}</div>`;
      let parent;
      if (asPage) {
        $('#dash-page').innerHTML = `${dashTitle('الإشعارات','إشعاراتك الخاصة (حجوزات وتنبيهات حسابك) مرتبة في مكان واحد.')}<section class="panel notification-panel"><div class="panel-body">${content}</div></section>`;
        parent = $('#dash-page');
      } else { parent = modal(`<h2>الإشعارات</h2>${content}`, 'notifications-dialog'); }
      bindNotificationRows(parent);
    } catch (error) { showToast(error.message, 'error'); }
  };
  function bindNotificationRows(parent) {
    const scope = parent || document;
    const unreadHost = $('[data-notifications-unread]', scope);
    const readHost = $('[data-notifications-read]', scope);
    const countLabel = $('[data-notification-count]', scope);
    const unreadLabel = $('[data-unread-label]', scope);
    const readLabel = $('[data-read-label]', scope);
    const setState = (button, unread) => { button.dataset.unread = unread ? '1' : '0'; button.classList.toggle('unread', unread); button.classList.toggle('is-read', !unread); const tag = button.querySelector('i'); if (tag) { tag.textContent = unread ? 'جديد' : 'مقروء'; tag.classList.toggle('read-tag', !unread); } };
    $$('[data-notification-id]', scope).forEach((button) => button.addEventListener('click', async () => {
      if (button.disabled || button.dataset.unread !== '1') return;
      button.disabled = true;
      try {
        await api(`notifications/${button.dataset.notificationId}/read`, { method: 'PUT', body: '{}' });
        setState(button, false);
        unreadHost?.querySelector(':scope > .empty')?.remove();
        readHost?.querySelector(':scope > .empty')?.remove();
        if (readHost) readHost.prepend(button); else button.remove();
        const remaining = unreadHost ? unreadHost.querySelectorAll('[data-notification-id]').length : 0;
        if (unreadLabel) unreadLabel.textContent = `غير المقروء (${remaining})`;
        if (readLabel && readHost) readLabel.textContent = `المقروء (${readHost.querySelectorAll('[data-notification-id]').length})`;
        if (countLabel) { countLabel.textContent = `${remaining} غير مقروء`; countLabel.classList.toggle('pending', remaining > 0); countLabel.classList.toggle('active', remaining === 0); }
        if (unreadHost && !remaining) unreadHost.innerHTML = empty('لا توجد إشعارات غير مقروءة حاليًا.');
        refreshNotificationBadge();
      } catch (error) { button.disabled = false; showToast(error.message, 'error'); }
    }));
  }
  const verificationBadge = (field, verified) => verified ? `<span class="profile-verification-status is-verified"><i class="bi bi-check-circle-fill" aria-hidden="true"></i> تم التحقق</span>` : `<button type="button" class="profile-verification-status is-pending" data-verify-contact="${field}"><i class="bi bi-shield-check" aria-hidden="true"></i> إرسال رمز التحقق</button>`;
  function profileForm(user) {
    const polCode = String((state.settings && state.settings.password_policy) || 'medium');
    const polMin = Number((state.settings && state.settings.password_min_length) || 0);
    const polAttr = (polCode === 'numeric' || polCode === 'optional') ? '' : `minlength="${Math.max(8, polMin || 10)}"`;
    const polHint = passwordPolicyHint(polCode, polMin);
    return `<form id="profile-form" class="profile-edit-form" autocomplete="on">
      <section class="profile-edit-section" aria-label="المعلومات الأساسية ووسائل التواصل">
        <div class="profile-edit-section-heading"><span class="profile-edit-section-icon"><i class="bi bi-person-lines-fill" aria-hidden="true"></i></span><div><h4>المعلومات الأساسية</h4><p>تأكد من دقة بيانات التواصل المرتبطة بحسابك.</p></div></div>
        <div class="profile-edit-fields">
          <div class="field profile-edit-field"><label for="profile-edit-full-name">الاسم الكامل</label><input id="profile-edit-full-name" name="full_name" value="${esc(user.full_name || '')}" minlength="3" autocomplete="name" required></div>
          <div class="field profile-edit-field profile-contact-field"><label for="profile-edit-email">البريد الإلكتروني</label><div class="profile-contact-control"><input id="profile-edit-email" name="email" type="email" value="${esc(user.email || '')}" autocomplete="email" data-profile-contact required>${verificationBadge('email', !!user.email_verified)}</div></div>
          <div class="field profile-edit-field profile-contact-field"><label for="profile-edit-phone">رقم الهاتف</label><div class="profile-contact-control"><input id="profile-edit-phone" name="phone" type="tel" inputmode="tel" value="${esc(user.phone || '')}" minlength="5" autocomplete="tel" data-profile-contact required>${verificationBadge('phone', !!user.phone_verified)}</div></div>
        </div>
        <p class="profile-verification-note"><i class="bi bi-info-circle" aria-hidden="true"></i><span>إذا غيّرت البريد أو الهاتف فستُحفظ البيانات الجديدة، وستظهر حالة التحقق المناسبة للحساب.</span></p>
      </section>
      <section class="profile-edit-section" aria-label="الأمان والتخصيص">
        <div class="profile-edit-section-heading"><span class="profile-edit-section-icon"><i class="bi bi-shield-lock" aria-hidden="true"></i></span><div><h4>الأمان والتخصيص</h4><p>اترك الحقول التي لا تريد تغييرها فارغة.</p></div></div>
        <div class="profile-edit-fields">
          <div class="field profile-edit-field profile-edit-field-wide"><label for="profile-edit-password">كلمة مرور جديدة <small>(اختياري)</small></label><input id="profile-edit-password" name="password" type="password" ${polAttr} autocomplete="new-password"><small class="profile-edit-help">${esc(polHint)}</small></div>
          <div class="field profile-edit-field profile-edit-field-wide"><label for="profile-edit-image">صورة الحساب <small>(اختيارية)</small></label><input id="profile-edit-image" class="profile-edit-file" name="profile_image" type="file" accept="image/jpeg,image/png,image/webp"><small class="profile-edit-help">اتركها دون اختيار للاحتفاظ بالصورة الحالية. الصيغ المدعومة: JPG وPNG وWebP.</small></div>
        </div>
      </section>
      <div class="profile-edit-savebar"><p class="profile-edit-save-message" data-profile-save-message role="status" aria-live="polite">لن يتغير شيء حتى تضغط على حفظ التغييرات.</p><button class="btn btn-primary" type="submit"><i class="bi bi-check2-circle" aria-hidden="true"></i> حفظ التغييرات</button></div>
    </form>`;
  }
  async function openContactVerification(field, value, ownerLayer) { const labels={email:'البريد الإلكتروني',phone:'رقم الهاتف'}; let challenge; try { challenge=await api('auth/me/verification/request',{method:'POST',body:JSON.stringify({field,value})}); } catch(error) { showToast(error.message,'error'); return; } const layer=modal(`<div class="contact-verification-card"><span class="eyebrow"><i class="bi bi-shield-check"></i> تأكيد البيانات</span><h3>تحقق من ${labels[field]}</h3><p class="muted">أرسلنا رمز التحقق إلى <strong>${esc(challenge.destination||value)}</strong>. أدخل الرمز لإثبات ملكيتك.</p><form id="contact-verification-form"><label class="field"><span>رمز التحقق</span><input name="code" inputmode="numeric" autocomplete="one-time-code" maxlength="8" placeholder="أدخل الرمز" required></label><p class="verification-countdown" data-verification-countdown></p><p class="form-message" data-verification-message aria-live="polite"></p><div class="modal-actions"><button class="btn btn-primary" type="submit">تأكيد البيانات</button><button class="btn btn-outline" type="button" data-verification-resend disabled>إعادة إرسال الرمز</button></div></form></div>`,'contact-verification-dialog'); const form=$('#contact-verification-form',layer); const message=$('[data-verification-message]',layer); const countdown=$('[data-verification-countdown]',layer); const resend=$('[data-verification-resend]',layer); let remaining=Number(challenge.resend_after_seconds||60); let timer; const renderTimer=()=>{if(remaining>0){countdown.textContent=`يمكن إعادة الإرسال بعد ${remaining} ثانية.`;resend.disabled=true;}else{countdown.textContent='يمكنك طلب رمز جديد الآن.';resend.disabled=false;}}; renderTimer(); timer=setInterval(()=>{remaining=Math.max(0,remaining-1);renderTimer();if(remaining===0)clearInterval(timer);},1000); form?.addEventListener('submit',async event=>{event.preventDefault();const button=form.querySelector('button[type="submit"]');button.disabled=true;message.textContent='جارٍ التحقق…';try{await api('auth/otp/verify',{method:'POST',body:JSON.stringify({challenge_id:challenge.challenge_id,code:new FormData(form).get('code')})});state.user=(await api('auth/me')).user;layer.remove();document.body.classList.remove('modal-open');document.documentElement.classList.remove('modal-open');const statusButton=ownerLayer.querySelector(`[data-verify-contact="${field}"]`);if(statusButton)statusButton.outerHTML=verificationBadge(field,true);showToast(`تم التحقق من ${labels[field]}.`,'success');}catch(error){message.textContent=error.message||'رمز التحقق غير صحيح.';button.disabled=false;}}); resend?.addEventListener('click',async()=>{resend.disabled=true;try{challenge=await api('auth/otp/resend',{method:'POST',body:JSON.stringify({challenge_id:challenge.challenge_id})});remaining=Number(challenge.resend_after_seconds||60);renderTimer();message.textContent='تم إرسال رمز جديد.';clearInterval(timer);timer=setInterval(()=>{remaining=Math.max(0,remaining-1);renderTimer();if(remaining===0)clearInterval(timer);},1000);}catch(error){message.textContent=error.message||'تعذر إعادة إرسال الرمز.';resend.disabled=remaining>0;}}); }
  function openProfileEditor() {
    if (!state.user) return openAuth('login');
    const layer = modal(`<div class="profile-editor-heading"><span class="profile-editor-kicker"><i class="bi bi-person-gear" aria-hidden="true"></i> إعدادات الحساب</span><h3>تعديل بيانات الحساب</h3><p>حدّث اسمك ووسائل التواصل، ثم احفظ التغييرات لتظهر في حسابك.</p></div>${profileForm(state.user)}`, 'profile-editor-dialog');
    const form = $('#profile-form', layer);
    const saveMessage = $('[data-profile-save-message]', layer);
    const submit = form?.querySelector('button[type="submit"]');
    const bindVerificationButtons = () => layer.querySelectorAll('[data-verify-contact]').forEach(button => {
      if (button.dataset.profileVerificationBound === '1') return;
      button.dataset.profileVerificationBound = '1';
      button.addEventListener('click', () => {
        const field = button.dataset.verifyContact;
        const value = layer.querySelector(`[name="${field}"]`)?.value.trim() || '';
        openContactVerification(field, value, layer);
      });
    });
    bindVerificationButtons();
    const originalContacts = { email: String(state.user.email || ''), phone: String(state.user.phone || '') };
    form?.querySelectorAll('[data-profile-contact]').forEach(input => input.addEventListener('input', () => {
      const field = input.name;
      const changed = input.value.trim() !== originalContacts[field].trim();
      input.classList.toggle('is-changed', changed);
      const status = input.parentElement.querySelector('.profile-verification-status');
      if (!status) return;
      if (changed) {
        status.className = 'profile-verification-status is-changed';
        status.innerHTML = '<i class="bi bi-arrow-repeat" aria-hidden="true"></i> يحتاج تأكيدًا بعد الحفظ';
        status.removeAttribute('data-verify-contact');
        if (status instanceof HTMLButtonElement) status.disabled = true;
      } else {
        status.outerHTML = verificationBadge(field, !!state.user?.[`${field}_verified`]);
        bindVerificationButtons();
      }
    }));
    form?.addEventListener('submit', async event => {
      event.preventDefault();
      if (!form.reportValidity()) return;
      if (submit) { submit.disabled = true; submit.dataset.originalText = submit.innerHTML; submit.innerHTML = '<i class="bi bi-hourglass-split" aria-hidden="true"></i> جارٍ الحفظ…'; }
      if (saveMessage) { saveMessage.classList.remove('is-error'); saveMessage.textContent = 'جارٍ حفظ التغييرات…'; }
      try {
        const formData = new FormData(form);
        const image = formData.get('profile_image');
        const values = Object.fromEntries([...formData.entries()].filter(([key]) => key !== 'profile_image'));
        if (values.password === '') delete values.password;
        state.user = (await api('auth/me', { method: 'PUT', body: JSON.stringify(values) })).user;
        if (image instanceof File && image.size > 0) {
          const uploaded = await uploadMedia('auth/me/profile-image', 'profile', image);
          state.user.profile_image_path = uploaded.profile_image_path;
        }
        closeModal();
        showToast('تم تحديث بيانات الحساب.', 'success');
        if (role === 'customer') renderCustomerHome(); else renderDashboard(fixedAdminPage || state.dashboardPage);
      } catch (error) {
        const message = error.message || 'تعذر تحديث بيانات الحساب.';
        if (saveMessage) { saveMessage.classList.add('is-error'); saveMessage.textContent = message; }
        if (error.code === 'DUPLICATE_EMAIL' || error.code === 'DUPLICATE_PHONE') {
          const field = error.code === 'DUPLICATE_EMAIL' ? 'email' : 'phone';
          layer.querySelector(`[name="${field}"]`)?.focus();
          showToast(message, 'warning', 'تنبيه تعارض البيانات');
        } else showToast(message, 'error');
      } finally {
        if (submit?.isConnected) { submit.disabled = false; submit.innerHTML = submit.dataset.originalText || '<i class="bi bi-check2-circle" aria-hidden="true"></i> حفظ التغييرات'; }
      }
    });
  }
  function showProfileMenu() {
    if (!state.user) return openAuth('login');
    const bookingsHref = role === 'customer' ? `${appBasePath}/customer.php?page=bookings` : `${appBasePath}/bookings.php`;
    const themeControl = window.RihlaAppleTheme ? '<div class="profile-menu-language-block"><span class="profile-menu-language-label"><i class="bi bi-moon-stars" aria-hidden="true"></i> المظهر</span><button class="profile-theme-toggle" type="button" data-public-theme-toggle aria-label="تبديل المظهر"><i class="bi bi-moon-stars-fill"></i></button></div>' : '';
    const layer = modal(`<div class="profile-menu-card"><div class="profile-menu-avatar">${esc((state.user.full_name || 'م').trim().slice(0,1))}</div><h3>${esc(state.user.full_name)}</h3><p class="muted">${esc(state.user.email)}${state.user.phone ? ` · ${esc(state.user.phone)}` : ''}</p>${themeControl}<div class="profile-menu-language-block"><span class="profile-menu-language-label"><i class="bi bi-translate" aria-hidden="true"></i> اللغة</span><div class="profile-menu-language-slot" aria-label="اختيار اللغة"></div></div><div class="profile-menu-actions"><button class="btn btn-primary" type="button" data-profile-edit><i class="bi bi-person-gear" aria-hidden="true"></i> تعديل بيانات الحساب</button><button class="btn btn-outline" type="button" data-profile-sessions><i class="bi bi-shield-lock" aria-hidden="true"></i> إدارة الجلسات</button><a class="btn btn-outline" href="${bookingsHref}"><i class="bi bi-ticket-perforated" aria-hidden="true"></i> إدارة الحجوزات</a></div></div>`, 'profile-menu-dialog');
    layer.querySelector('[data-public-theme-toggle]')?.addEventListener('click', () => window.RihlaAppleTheme?.toggle());
    $('[data-profile-edit]', layer)?.addEventListener('click', openProfileEditor);
    $('[data-profile-sessions]', layer)?.addEventListener('click', showCustomerSessions);
  }
  function addSiteSettingsPanel(host, settings) { const languages=Array.isArray(settings.languages)&&settings.languages.length?settings.languages:[{id:1,code:'ar',name_ar:'العربية',name_native:'العربية',direction:'rtl'}]; const identities=settings.identity_translations||{}; const languageOptions=languages.map(l=>`<option value="${esc(l.code)}" ${String(settings.default_language_code||'ar')===String(l.code)?'selected':''}>${esc(l.name_native||l.name_ar||l.code)} (${esc(l.code)})</option>`).join(''); const identityFields=languages.map(l=>{const item=identities[String(l.id)]||{}; const fallback=l.code==='ar'?settings.site_name_ar||'هيا نسافر':''; const footer=l.code==='ar'?settings.footer_text_ar||`© ${new Date().getFullYear()} هيا نسافر`:''; return `<section class="site-language-fields" data-site-language="${esc(l.code)}" data-language-id="${esc(l.id)}"><h4><span>🌐</span> ${esc(l.name_native||l.name_ar||l.code)} <small dir="ltr">${esc(l.code.toUpperCase())}</small></h4><div class="form-grid"><div class="field"><label for="identity_site_name_${esc(l.code)}">اسم الموقع (${esc(l.code)})</label><input id="identity_site_name_${esc(l.code)}" name="identity_site_name_${esc(l.code)}" value="${esc(item.site_name||fallback)}" maxlength="180" ${l.code==='ar'?'required':''}></div><div class="field"><label for="identity_tagline_${esc(l.code)}">الوصف المختصر (${esc(l.code)})</label><input id="identity_tagline_${esc(l.code)}" name="identity_tagline_${esc(l.code)}" value="${esc(item.tagline|| (l.code==='ar'?settings.tagline_ar||'':''))}" maxlength="255"></div><div class="field wide"><label for="identity_footer_${esc(l.code)}">حقوق التذييل (${esc(l.code)})</label><input id="identity_footer_${esc(l.code)}" name="identity_footer_${esc(l.code)}" value="${esc(item.footer_text||footer)}" maxlength="255" ${l.code==='ar'?'required':''}></div></div></section>`;}).join(''); const panel=document.createElement('section'); panel.className='panel site-settings-panel'; panel.innerHTML=`<div class="panel-head"><div><h3>هوية الموقع واللغات</h3><span class="muted">اختر اللغة الافتراضية واكتب اسم الموقع والوصف وحقوق التذييل لكل لغة من اللغات المركزية.</span></div><span class="status active">إعدادات متعددة اللغات</span></div><div class="panel-body"><form id="site-settings-form" class="form-grid"><div class="field wide"><label for="default_language_code">اللغة الافتراضية للموقع</label><select id="default_language_code" name="default_language_code" required>${languageOptions}</select><small class="muted">تظهر هذه اللغة للزوار والمستخدمين الجدد، ويمكن لكل مستخدم تغيير لغته من قائمة الحساب.</small></div>${identityFields}<div class="field wide settings-save-actions"><button class="btn btn-primary" type="submit"><i class="bi bi-save2"></i> حفظ إعدادات الموقع</button><span class="settings-save-status" data-settings-save-status aria-live="polite">جاهز للحفظ</span></div></form><div class="site-brand-upload-grid"><div class="site-brand-preview">${settings.logo_path?`<img src="${mediaPath(settings.logo_path)}" alt="الشعار الحالي">`:'<span>الشعار</span>'}<b>شعار الموقع</b><small class="muted">JPG أو PNG أو WEBP — حتى 5 ميغابايت</small><label class="file-picker"><span>رفع/استبدال الشعار</span><input type="file" accept="image/jpeg,image/png,image/webp" data-site-media="logo" title="JPG أو PNG أو WEBP فقط، حتى 5 ميغابايت"></label></div><div class="site-brand-preview">${settings.icon_path?`<img src="${mediaPath(settings.icon_path)}" alt="الأيقونة الحالية">`:'<span>الأيقونة</span>'}<b>أيقونة الموقع</b><small class="muted">JPG أو PNG أو WEBP — حتى 5 ميغابايت</small><label class="file-picker"><span>رفع/استبدال الأيقونة</span><input type="file" accept="image/jpeg,image/png,image/webp" data-site-media="icon" title="JPG أو PNG أو WEBP فقط، حتى 5 ميغابايت"></label></div></div></div>`; host.append(panel); $('#site-settings-form',panel)?.addEventListener('submit',async event=>{event.preventDefault();const form=event.currentTarget;const identitiesPayload={};languages.forEach(l=>{const code=String(l.code);identitiesPayload[code]={site_name:form.querySelector(`[name="identity_site_name_${code}"]`)?.value||'',tagline:form.querySelector(`[name="identity_tagline_${code}"]`)?.value||'',footer_text:form.querySelector(`[name="identity_footer_${code}"]`)?.value||''};});const ar=identitiesPayload.ar||{};const body={default_language_code:form.querySelector('[name="default_language_code"]')?.value||'ar',identity_translations:identitiesPayload,site_name_ar:ar.site_name||settings.site_name_ar||'',tagline_ar:ar.tagline||settings.tagline_ar||'',footer_text_ar:ar.footer_text||settings.footer_text_ar||'',password_policy:settings.password_policy||'medium'};try{state.settings=(await api('admin/site-settings',{method:'PUT',body:JSON.stringify(body)})).settings;syncDashboardBrand();showToast('تم حفظ إعدادات الموقع واللغات.','success');dashboardSettings(host);}catch(error){showToast(error.message,'error');}});$$('[data-site-media]',panel).forEach(input=>input.addEventListener('change',async event=>{const file=event.currentTarget.files?.[0];if(!file)return;try{const data=await uploadMedia('admin/site-settings/media',event.currentTarget.dataset.siteMedia,file);state.settings=data.settings;dashboardLogoRefreshToken=Date.now();syncDashboardBrand();showToast('تم تحديث هوية الموقع.','success');dashboardSettings(host);}catch(error){showToast(error.message,'error');}})); }
  function addTripDisplaySettingsPanel(host, settings) {
    const panel = document.createElement('section');
    panel.className = 'panel trip-display-settings-panel';
    const checked = (key, fallback) => Number(settings?.[key] ?? fallback) === 1 ? 'checked' : '';
    panel.innerHTML = `<div class="panel-head"><div><h3>إعدادات الرحلة</h3><span class="muted">تحكم في التفاصيل الظاهرة داخل عرض الرحلات ونافذة حجوزات كل رحلة.</span></div><span class="status active">تفضيلات الإدارة</span></div><div class="panel-body"><form id="trip-display-settings-form" class="trip-display-settings-form"><label class="settings-toggle"><input type="checkbox" name="show_company_cost" ${checked('show_company_cost', 0)}><span><b>إظهار سعر الشركة علينا</b><small>يظهر في جدول الرحلات فقط عند تفعيله، بينما يبقى متاحًا داخل نموذج التعديل للمخولين ماليًا.</small></span></label><label class="settings-toggle"><input type="checkbox" name="show_available_seats" ${checked('show_available_seats', 1)}><span><b>إظهار المقاعد</b><small>يعرض المتاح والمحجوز وإجمالي مقاعد الرحلة.</small></span></label><label class="settings-toggle"><input type="checkbox" name="show_bookings_button" ${checked('show_bookings_button', 1)}><span><b>إظهار زر عرض الحجوزات</b><small>يظهر زرًا داخل إجراءات الرحلة لفتح الحجوزات في نافذة منبثقة.</small></span></label><label class="settings-toggle"><input type="checkbox" name="show_agent_commission" ${checked('show_agent_commission', 1)}><span><b>إظهار عمولة الوكيل</b><small>يتحكم في ظهور عمولة الوكيل داخل نافذة حجوزات الرحلة للمخولين ماليًا.</small></span></label><label class="settings-toggle"><input type="checkbox" name="show_price_change_badge" ${checked('show_price_change_badge', 0)}><span><b>إظهار شارة زيادة السعر أو التخفيض</b><small>تعرض الشارة في بطاقات الموقع عندما يوجد سجل حقيقي لتعديل سعر الرحلة.</small></span></label><div class="settings-subheading"><i class="bi bi-wallet2"></i><strong>طرق الدفع المتاحة للعملاء</strong><a class="btn btn-outline btn-sm" href="settings.php?section=banks">إعدادات البنوك</a></div><label class="settings-toggle"><input type="checkbox" name="allow_agent_payment" ${checked('allow_agent_payment', 1)}><span><b>الدفع عند الوكيل</b><small>يظهر للعميل كخيار دفع نقدي عند الوكيل.</small></span></label><label class="settings-toggle"><input type="checkbox" name="allow_company_payment" ${checked('allow_company_payment', 1)}><span><b>الدفع في الشركة</b><small>يظهر للعميل كخيار دفع نقدي في مكتب الشركة.</small></span></label><label class="settings-toggle"><input type="checkbox" name="allow_bank_transfer" ${checked('allow_bank_transfer', 1)}><span><b>التحويل البنكي</b><small>يتطلب وجود حساب بنكي نشط بالعملة نفسها في صفحة البنوك.</small></span></label><div class="modal-actions settings-save-actions"><button class="btn btn-primary" type="submit"><i class="bi bi-save2"></i> حفظ إعدادات الرحلة</button><span class="settings-save-status" data-trip-settings-save-status aria-live="polite">جاهز للحفظ</span></div></form></div>`;
    host.append(panel);
    $('#trip-display-settings-form', panel)?.addEventListener('submit', async event => { event.preventDefault(); const form = event.currentTarget; const body = {}; form.querySelectorAll('input[type="checkbox"][name]').forEach(input => { body[input.name] = input.checked; }); const submit = form.querySelector('button[type="submit"]'); const stateNode = form.querySelector('[data-trip-settings-save-status]'); if (submit) { submit.disabled = true; submit.dataset.originalText = submit.innerHTML; submit.innerHTML = '<i class="bi bi-hourglass-split"></i> جارٍ الحفظ…'; } if (stateNode) { stateNode.className = 'settings-save-status is-saving'; stateNode.textContent = 'جارٍ حفظ الإعدادات…'; } try { const response = await api('admin/trip-display-settings', { method: 'PUT', body: JSON.stringify(body) }); showToast('تم حفظ إعدادات الرحلة.', 'success'); Object.assign(settings, response.settings || {}); if (stateNode) { stateNode.className = 'settings-save-status is-success'; stateNode.textContent = 'تم حفظ إعدادات الرحلة بنجاح.'; } } catch (error) { if (stateNode) { stateNode.className = 'settings-save-status is-error'; stateNode.textContent = `فشل الحفظ: ${error.message || 'تحقق من البيانات وحاول مرة أخرى.'}`; } showToast(error.message || 'تعذر حفظ إعدادات الرحلة.', 'error'); } finally { if (submit) { submit.disabled = false; submit.innerHTML = submit.dataset.originalText || '<i class="bi bi-save2"></i> حفظ إعدادات الرحلة'; } } });
  }
  const baseDashboardSettingsEnhanced = dashboardSettings;
  async function renderContactSettingsSection(host, navigation){
    const {items}=await api('admin/contacts');
    const typeLabels={phone:'هاتف',whatsapp:'واتساب',email:'بريد إلكتروني',location:'موقع',hours:'ساعات العمل',custom:'مخصص'};
    const typeOptions=Object.entries(typeLabels).map(([value,label])=>`<option value="${value}">${label}</option>`).join('');
    let query='', activeStatus='all';
    const formMarkup=(item=null,id='contact-settings-form')=>`<form id="${id}" class="form-grid contact-settings-form"><div class="field"><label for="contact_type">نوع القناة</label><select id="contact_type" name="type" required>${Object.entries(typeLabels).map(([value,label])=>`<option value="${value}" ${item?.type===value?'selected':''}>${label}</option>`).join('')}</select></div><div class="field"><label for="contact_title_ar">العنوان الظاهر</label><input id="contact_title_ar" name="title_ar" maxlength="160" value="${esc(item?.title_ar||'')}" placeholder="الهاتف الرئيسي" required></div><div class="field wide"><label for="contact_value">القيمة أو الرابط</label><input id="contact_value" name="value" maxlength="500" value="${esc(item?.value||'')}" placeholder="+967… أو support@example.com أو رابط الموقع" required><small class="muted">للهاتف وواتساب استخدم الرقم، وللبريد استخدم البريد الصحيح، وللموقع استخدم العنوان أو الرابط.</small></div><div class="field wide"><label for="contact_description_ar">التفصيل الظاهر للزائر <span class="muted">(اختياري)</span></label><textarea id="contact_description_ar" name="description_ar" maxlength="500" rows="2" placeholder="ساعات العمل أو وصف مختصر">${esc(item?.description_ar||'')}</textarea></div><div class="field"><label for="contact_icon">أيقونة Bootstrap</label><input id="contact_icon" name="icon" maxlength="80" value="${esc(item?.icon||'bi-info-circle')}" placeholder="bi-telephone"></div><div class="field"><label for="contact_sort_order">ترتيب الظهور</label><input id="contact_sort_order" name="sort_order" type="number" min="0" max="999" value="${esc(item?.sort_order??0)}" required></div><div class="field"><label for="contact_status">حالة القناة</label><select id="contact_status" name="status"><option value="active" ${!item||item.status==='active'?'selected':''}>نشطة وتظهر للعامة</option><option value="inactive" ${item&&item.status==='inactive'?'selected':''}>موقوفة ومخفية</option></select></div><div class="modal-actions wide"><button class="btn btn-primary" type="submit"><i class="bi bi-check2"></i> ${item?'حفظ التعديلات':'إضافة قناة التواصل'}</button><button class="btn btn-outline" type="button" data-modal-close>إلغاء</button></div></form>`;
    const openEditor=(item=null)=>{const layer=modal(`<div class="contact-editor-heading"><span class="seat-eyebrow"><i class="bi bi-broadcast-pin"></i> ${item?'تعديل قناة':'قناة جديدة'}</span><h3>${item?'تعديل قناة التواصل':'إضافة قناة تواصل'}</h3><p class="muted">تظهر القنوات النشطة في صفحة اتصل بنا، ويمكن ترتيبها أو إيقافها دون حذف البيانات.</p></div>${formMarkup(item)}`,'contact-settings-editor');const form=layer.querySelector('#contact-settings-form');layer.querySelector('[data-modal-close]')?.addEventListener('click',closeModal);form?.addEventListener('submit',async(event)=>{event.preventDefault();const submit=form.querySelector('button[type="submit"]');if(submit)submit.disabled=true;try{await api(item?`admin/contacts/${item.id}`:'admin/contacts',{method:item?'PUT':'POST',body:JSON.stringify(Object.fromEntries(new FormData(form)))});closeModal();showToast(item?'تم تعديل قناة التواصل.':'تمت إضافة قناة التواصل.','success');await renderContactSettingsSection(host,navigation);}catch(error){showToast(error.message||'تعذر حفظ قناة التواصل.','error');if(submit)submit.disabled=false;}});};
    const render=()=>{const normalized=query.trim().toLocaleLowerCase('ar');const filtered=items.filter(item=>(activeStatus==='all'||item.status===activeStatus)&&(!normalized||[item.type,item.title_ar,item.value,item.description_ar].join(' ').toLocaleLowerCase('ar').includes(normalized)));const rows=filtered.length?filtered.map(item=>`<tr><td><span class="contact-type-badge"><i class="bi ${esc(item.icon||'bi-info-circle')}"></i>${esc(typeLabels[item.type]||item.type)}</span></td><td><strong>${esc(item.title_ar)}</strong></td><td dir="ltr"><span class="contact-value-cell">${esc(item.value)}</span></td><td>${esc(item.description_ar||'—')}</td><td>${esc(item.sort_order)}</td><td>${item.status==='active'?'<span class="status active">نشطة</span>':'<span class="status inactive">موقوفة</span>'}</td><td><div class="table-actions"><button class="btn btn-outline btn-sm" type="button" data-contact-edit="${item.id}">تعديل</button><button class="btn btn-outline btn-sm" type="button" data-contact-status="${item.id}" data-next-status="${item.status==='active'?'inactive':'active'}">${item.status==='active'?'إيقاف':'تفعيل'}</button><button class="btn btn-danger-outline btn-sm" type="button" data-contact-delete="${item.id}">حذف</button></div></td></tr>`).join(''):`<tr><td colspan="7">${empty(normalized||activeStatus!=='all'?'لا توجد قنوات تطابق الفلتر الحالي.':'لا توجد قنوات تواصل بعد؛ أضف أول قناة لتظهر للزوار.')}</td></tr>`;host.innerHTML=`${dashTitle('إعدادات الاتصال','أدر القنوات التي تظهر في صفحة اتصل بنا، مع التحكم في الترتيب والحالة والقيمة المعروضة.')}${navigation}<section class="contact-settings-overview"><article><span>إجمالي القنوات</span><b>${items.length}</b><small>مسجلة في قاعدة البيانات</small></article><article><span>القنوات النشطة</span><b>${items.filter(item=>item.status==='active').length}</b><small>تظهر للعامة الآن</small></article><article><span>القنوات الموقوفة</span><b>${items.filter(item=>item.status!=='active').length}</b><small>محفوظة وغير ظاهرة</small></article><article><span>الرسائل الواردة</span><a class="btn btn-outline btn-sm" href="contact_messages.php">فتح إدارة الرسائل</a><small>مراجعة الحالات والرد الداخلي</small></article></section><section class="panel contact-settings-panel"><div class="panel-head"><div><h3>قنوات التواصل العامة</h3><span class="muted">تُرتب حسب رقم الترتيب ثم رقم السجل.</span></div><div class="contact-settings-head-actions"><a class="btn btn-outline btn-sm" href="../contact.php" target="_blank" rel="noopener"><i class="bi bi-box-arrow-up-left"></i> معاينة صفحة اتصل بنا</a><button class="btn btn-primary" type="button" data-contact-add><i class="bi bi-plus-lg"></i> إضافة قناة</button></div></div><div class="panel-body"><div class="contact-settings-filters"><label><i class="bi bi-search"></i><input type="search" name="contact-query" placeholder="ابحث بالعنوان أو القيمة أو التفصيل"></label><select name="contact-status"><option value="all">كل الحالات</option><option value="active">النشطة فقط</option><option value="inactive">الموقوفة فقط</option></select><button class="btn btn-outline" type="button" data-contact-clear>مسح الفلاتر</button></div><div class="table-scroll"><table class="data-table contact-settings-table"><thead><tr><th>النوع</th><th>العنوان</th><th>القيمة</th><th>التفصيل</th><th>الترتيب</th><th>الحالة</th><th>الإجراءات</th></tr></thead><tbody>${rows}</tbody></table></div></div></section>`;host.querySelector('[name="contact-query"]')?.addEventListener('input',event=>{query=event.currentTarget.value;render();});host.querySelector('[name="contact-status"]')?.addEventListener('change',event=>{activeStatus=event.currentTarget.value;render();});host.querySelector('[data-contact-clear]')?.addEventListener('click',()=>{query='';activeStatus='all';render();});host.querySelector('[data-contact-add]')?.addEventListener('click',()=>openEditor());host.querySelectorAll('[data-contact-edit]').forEach(button=>button.addEventListener('click',()=>openEditor(items.find(item=>Number(item.id)===Number(button.dataset.contactEdit)))));host.querySelectorAll('[data-contact-status]').forEach(button=>button.addEventListener('click',async()=>{button.disabled=true;try{await api(`admin/contacts/${button.dataset.contactStatus}/status`,{method:'PUT',body:JSON.stringify({status:button.dataset.nextStatus})});showToast('تم تحديث حالة قناة التواصل.','success');await renderContactSettingsSection(host,navigation);}catch(error){showToast(error.message||'تعذر تحديث الحالة.','error');button.disabled=false;}}));host.querySelectorAll('[data-contact-delete]').forEach(button=>button.addEventListener('click',()=>{const item=items.find(entry=>Number(entry.id)===Number(button.dataset.contactDelete));if(!item)return;const layer=modal(`<h3>حذف قناة التواصل؟</h3><p class="muted">سيتم حذف قناة <strong>${esc(item.title_ar)}</strong> نهائيًا. لا يؤثر ذلك على رسائل اتصل بنا المحفوظة.</p><div class="modal-actions"><button class="btn btn-danger" type="button" data-confirm-contact-delete>حذف القناة</button><button class="btn btn-outline" type="button" data-modal-close>إلغاء</button></div>`,'contact-delete-dialog');layer.querySelector('[data-modal-close]')?.addEventListener('click',closeModal);layer.querySelector('[data-confirm-contact-delete]')?.addEventListener('click',async(event)=>{const confirmButton=event.currentTarget;confirmButton.disabled=true;try{await api(`admin/contacts/${item.id}`,{method:'DELETE',body:'{}'});closeModal();showToast('تم حذف قناة التواصل.','success');await renderContactSettingsSection(host,navigation);}catch(error){showToast(error.message||'تعذر حذف القناة.','error');confirmButton.disabled=false;}});}));};
    render();
  }
  async function renderPublicPageSettings(host, navigation) {
    const { items, languages = [] } = await api('admin/cms/pages');
    const pages = Array.isArray(items) ? items : [];
    const cmsLanguages = Array.isArray(languages) && languages.length ? languages : [{ code: 'ar', name_ar: 'العربية', name_native: 'العربية', direction: 'rtl' }];

    const statusLabel = (s) => ({
      published: '<span class="status active">منشور</span>',
      draft: '<span class="status pending">مسودة</span>',
      disabled: '<span class="status inactive">معطل</span>'
    }[s] || s);

    // روابط المعاينة للصفحات الثابتة الحالية، مع الاعتماد على صفحة العرض الديناميكية للصفحات المخصصة.
    const staticPreview = { home: '../', about: '../about.php', contact: '../contact.php', privacy: '../privacy.php', developers: '../developers.php' };
    const previewUrl = (page) => staticPreview[page.slug] || `../page.php?slug=${encodeURIComponent(page.slug)}`;

    const cards = pages.map((page, idx) => `
      <div class="panel cms-page-card" data-page-id="${page.id}" data-page-status="${esc(page.status)}" data-page-search="${esc(`${page.title_ar || ''} ${page.title_en || ''} ${page.slug || ''}`)}">
        <div class="panel-head">
          <div>
            <h3><i class="bi bi-file-earmark-richtext"></i> ${esc(page.title_ar)}</h3>
            <span class="muted">/${esc(page.slug)}</span>
          </div>
          <div class="cms-page-status-badge">${statusLabel(page.status)}</div>
        </div>
        <div class="panel-body">
          <div class="cms-page-actions">
            <button class="btn btn-outline btn-sm" data-cms-move="up" data-page-id="${page.id}" title="تحريك لأعلى" ${idx === 0 ? 'disabled' : ''}><i class="bi bi-arrow-up"></i> أعلى</button>
            <button class="btn btn-outline btn-sm" data-cms-move="down" data-page-id="${page.id}" title="تحريك لأسفل" ${idx === pages.length - 1 ? 'disabled' : ''}><i class="bi bi-arrow-down"></i> أسفل</button>
            <button class="btn btn-primary btn-sm" data-cms-edit="${page.id}"><i class="bi bi-pencil-square"></i> تحرير المحتوى <small>${Number(page.section_count || 0)} قسم</small></button>
            <button class="btn btn-outline btn-sm" data-cms-settings="${page.id}"><i class="bi bi-gear"></i> الإعدادات و SEO</button>
            <button class="btn btn-outline btn-sm" data-cms-duplicate="${page.id}"><i class="bi bi-copy"></i> نسخ الصفحة</button>
            <button class="btn btn-outline btn-sm" data-cms-status="${page.id}" data-current-status="${page.status}">
              ${page.status === 'published' ? '<i class="bi bi-eye-slash"></i> إيقاف' : '<i class="bi bi-eye"></i> تفعيل'}
            </button>
            <button class="btn btn-danger-outline btn-sm" data-cms-delete="${page.id}"><i class="bi bi-trash"></i> حذف</button>
            <a href="${previewUrl(page)}" target="_blank" rel="noopener" class="btn btn-outline btn-sm"><i class="bi bi-box-arrow-up-right"></i> معاينة</a>
          </div>
        </div>
      </div>
    `).join('');

    const isDesignHost = fixedAdminPage === 'system_setup';
    host.innerHTML = `
      ${dashTitle(isDesignHost ? 'تعديل تصميم الموقع' : 'إدارة محتوى المنصة', isDesignHost ? 'إنشاء وتحرير صفحات الموقع والأقسام وإعدادات SEO من قسم تهيئة النظام.' : 'تحكم كامل في صفحات الموقع، الأقسام، والمكونات ديناميكياً.', `
        <button class="btn btn-primary" id="cms-add-page">＋ إضافة صفحة جديدة</button>
      `)}
      ${navigation}
      <section class="cms-page-toolbar panel" aria-label="فلترة صفحات الموقع">
        <div class="cms-page-stats">
          <span><b>${pages.length}</b><small>إجمالي الصفحات</small></span>
          <span><b>${pages.filter((page) => page.status === 'published').length}</b><small>منشورة</small></span>
          <span><b>${pages.filter((page) => page.status !== 'published').length}</b><small>تحتاج مراجعة</small></span>
        </div>
        <div class="cms-page-filters">
          <label><i class="bi bi-search" aria-hidden="true"></i><input id="cms-page-search" type="search" placeholder="ابحث باسم الصفحة أو الرابط…" aria-label="البحث في صفحات الموقع"></label>
          <select id="cms-page-status-filter" aria-label="فلترة حالة الصفحة"><option value="">كل الحالات</option><option value="published">منشور</option><option value="draft">مسودة</option><option value="disabled">معطل</option></select>
        </div>
      </section>
      <div class="cms-pages-grid settings-content-area">
        ${cards || empty('لا توجد صفحات حالياً. ابدأ بإضافة صفحة جديدة.')}
      </div>
    `;

    // Bind Actions
    $('#cms-add-page', host)?.addEventListener('click', () => openPageSettingsModal(null, host, navigation, cmsLanguages));
    const filterPageCards = () => {
      const query = ($('#cms-page-search', host)?.value || '').trim().toLocaleLowerCase('ar');
      const selectedStatus = $('#cms-page-status-filter', host)?.value || '';
      $$('[data-page-id]', host).forEach((card) => {
        const matchesQuery = !query || String(card.dataset.pageSearch || '').toLocaleLowerCase('ar').includes(query);
        const matchesStatus = !selectedStatus || card.dataset.pageStatus === selectedStatus;
        card.hidden = !(matchesQuery && matchesStatus);
      });
    };
    $('#cms-page-search', host)?.addEventListener('input', filterPageCards);
    $('#cms-page-status-filter', host)?.addEventListener('change', filterPageCards);
    $$('[data-cms-settings]', host).forEach(btn => btn.addEventListener('click', () => {
      const page = pages.find(p => String(p.id) === btn.dataset.cmsSettings);
      openPageSettingsModal(page, host, navigation, cmsLanguages);
    }));
    $$('[data-cms-edit]', host).forEach(btn => btn.addEventListener('click', () => {
      const page = pages.find(p => String(p.id) === btn.dataset.cmsEdit);
      openPageEditor(page, host, navigation);
    }));
    $$('[data-cms-duplicate]', host).forEach(btn => btn.addEventListener('click', async () => {
      const source = pages.find((page) => String(page.id) === btn.dataset.cmsDuplicate);
      if (!source || !await confirmDialog(`سيتم إنشاء نسخة مسودة من «${source.title_ar}» مع أقسامها. متابعة؟`)) return;
      btn.disabled = true;
      try {
        await api(`admin/cms/pages/${source.id}/duplicate`, { method: 'POST', body: '{}' });
        showToast('تم نسخ الصفحة كمسودة.', 'success');
        renderPublicPageSettings(host, navigation);
      } catch (error) {
        btn.disabled = false;
        showToast(error.message || 'تعذر نسخ الصفحة.', 'error');
      }
    }));
    $$('[data-cms-move]', host).forEach(btn => btn.addEventListener('click', async () => {
      const id = Number(btn.dataset.pageId);
      const idx = pages.findIndex(p => Number(p.id) === id);
      const target = btn.dataset.cmsMove === 'up' ? idx - 1 : idx + 1;
      if (idx < 0 || target < 0 || target >= pages.length) return;
      const order = pages.map(p => Number(p.id));
      [order[idx], order[target]] = [order[target], order[idx]];
      btn.disabled = true;
      try {
        await api('admin/cms/pages/reorder', { method: 'POST', body: JSON.stringify({ order }) });
        showToast('تم تحديث ترتيب الصفحات.', 'success');
        renderPublicPageSettings(host, navigation);
      } catch (e) { btn.disabled = false; showToast(e.message, 'error'); }
    }));
    $$('[data-cms-status]', host).forEach(btn => btn.addEventListener('click', async () => {
      const newStatus = btn.dataset.currentStatus === 'published' ? 'disabled' : 'published';
      try {
        await api(`admin/cms/pages/${btn.dataset.cmsStatus}/status`, {
          method: 'PUT',
          body: JSON.stringify({ status: newStatus })
        });
        showToast('تم تحديث حالة الصفحة.', 'success');
        renderPublicPageSettings(host, navigation);
      } catch (e) { showToast(e.message, 'error'); }
    }));
    $$('[data-cms-delete]', host).forEach(btn => btn.addEventListener('click', async () => {
      if (!await confirmDialog('هل أنت متأكد من حذف هذه الصفحة نهائياً؟ سيتم حذف جميع أقسامها ومحتوياتها.')) return;
      try {
        await api(`admin/cms/pages/${btn.dataset.cmsDelete}`, { method: 'DELETE' });
        showToast('تم حذف الصفحة بنجاح.', 'success');
        renderPublicPageSettings(host, navigation);
      } catch (e) { showToast(e.message, 'error'); }
    }));
  }

  function openPageSettingsModal(page, host, navigation, cmsLanguages = [{ code: 'ar', name_ar: 'العربية', name_native: 'العربية', direction: 'rtl' }]) {
    const isEdit = !!page;
    const pageTranslations = page?.translations || {};
    const translationFields = cmsLanguages.map((language, index) => {
      const code = String(language.code || 'ar');
      const value = pageTranslations[code] || {};
      return `<fieldset class="cms-language-panel" data-cms-language-panel="${esc(code)}" ${index ? 'hidden' : ''}><legend>${esc(language.name_native || language.name_ar || code)} <small dir="ltr">${esc(code.toUpperCase())}</small></legend>
        <div class="field wide"><label>عنوان الصفحة</label><input data-page-translation="title" data-language-code="${esc(code)}" value="${esc(value.title || (code === 'ar' ? page?.title_ar : (code === 'en' ? page?.title_en : '')) || '')}" ${code === 'ar' ? 'required' : ''}></div>
        <div class="field wide"><label>عنوان SEO (Meta Title)</label><input data-page-translation="seo_title" data-language-code="${esc(code)}" value="${esc(value.seo_title || (code === 'ar' ? page?.seo_title : '') || '')}"></div>
        <div class="field wide"><label>وصف SEO (Meta Description)</label><textarea data-page-translation="seo_description" data-language-code="${esc(code)}" rows="2">${esc(value.seo_description || (code === 'ar' ? page?.seo_description : '') || '')}</textarea></div>
        <div class="field wide"><label>الكلمات المفتاحية</label><input data-page-translation="seo_keywords" data-language-code="${esc(code)}" value="${esc(value.seo_keywords || (code === 'ar' ? page?.seo_keywords : '') || '')}" placeholder="كلمة، كلمة أخرى"></div>
        <div class="field wide"><label>عنوان المشاركة (OG Title)</label><input data-page-translation="og_title" data-language-code="${esc(code)}" value="${esc(value.og_title || (code === 'ar' ? page?.og_title : '') || '')}"></div>
        <div class="field wide"><label>وصف المشاركة (OG Description)</label><textarea data-page-translation="og_description" data-language-code="${esc(code)}" rows="2">${esc(value.og_description || (code === 'ar' ? page?.og_description : '') || '')}</textarea></div>
      </fieldset>`;
    }).join('');
    const layer = modal(`
      <h3>${isEdit ? 'إعدادات الصفحة والـ SEO' : 'إضافة صفحة جديدة'}</h3>
      <form id="cms-page-settings-form" class="form-grid">
        <div class="field wide">
          <label>تحرير محتوى الصفحة وSEO حسب اللغة النشطة</label>
          <div class="cms-language-tabs">${cmsLanguages.map((language, index) => `<button type="button" class="btn ${index ? 'btn-outline' : 'btn-primary'} btn-sm" data-cms-language-tab="${esc(language.code)}">${esc(language.name_native || language.name_ar || language.code)}</button>`).join('')}</div>
          ${translationFields}
        </div>
        <div class="field wide">
          <label>رابط الصفحة (Slug)</label>
          <input name="slug" value="${esc(page?.slug || '')}" required placeholder="مثلاً: about-us" pattern="[a-z0-9-]+">
          <small class="muted">يستخدم في الرابط: /page.php?slug=about-us</small>
        </div>
        <div class="field">
          <label>الحالة</label>
          <select name="status">
            <option value="published" ${page?.status === 'published' ? 'selected' : ''}>منشور (يظهر للعامة)</option>
            <option value="draft" ${page?.status === 'draft' ? 'selected' : ''}>مسودة (للمعاينة فقط)</option>
            <option value="disabled" ${page?.status === 'disabled' ? 'selected' : ''}>معطل (مخفي تماماً)</option>
          </select>
        </div>
        <div class="field">
          <label>الترتيب</label>
          <input name="sort_order" type="number" value="${page?.sort_order || 0}">
        </div>
        <div class="field wide checkbox-group">
          <label class="checkbox-line"><input type="checkbox" name="show_in_header" value="1" ${page?.show_in_header ? 'checked' : ''}> إظهار في القائمة الرئيسية</label>
          <label class="checkbox-line"><input type="checkbox" name="show_in_footer" value="1" ${page?.show_in_footer ? 'checked' : ''}> إظهار في تذييل الموقع</label>
          <label class="checkbox-line"><input type="checkbox" name="allow_search" value="1" ${page?.allow_search !== 0 ? 'checked' : ''}> السماح بالأرشفة في محركات البحث</label>
          <label class="checkbox-line"><input type="checkbox" name="is_home" value="1" ${page?.is_home ? 'checked' : ''}> تعيين كصفحة رئيسية للموقع</label>
        </div>
        <div class="field">
          <label>الرابط الأساسي (Canonical)</label>
          <input name="canonical_url" dir="ltr" value="${esc(page?.canonical_url || '')}" placeholder="https://example.com/page">
        </div>
        <div class="field">
          <label>توجيه محركات البحث (Robots)</label>
          <select name="robots">
            <option value="index,follow" ${(!page || page.robots === 'index,follow') ? 'selected' : ''}>index,follow (أرشفة كاملة)</option>
            <option value="noindex,follow" ${page?.robots === 'noindex,follow' ? 'selected' : ''}>noindex,follow (لا تفهرس)</option>
            <option value="noindex,nofollow" ${page?.robots === 'noindex,nofollow' ? 'selected' : ''}>noindex,nofollow (إخفاء تام)</option>
          </select>
        </div>
        <div class="modal-actions wide">
          <button class="btn btn-primary" type="submit">${isEdit ? 'حفظ التغييرات' : 'إنشاء الصفحة'}</button>
          <button class="btn btn-outline" type="button" data-modal-close>إلغاء</button>
        </div>
      </form>
    `, 'cms-page-settings-dialog');

    $('[data-modal-close]', layer)?.addEventListener('click', closeModal);
    $$('[data-cms-language-tab]', layer).forEach(button => button.addEventListener('click', () => {
      const code = button.dataset.cmsLanguageTab;
      $$('[data-cms-language-panel]', layer).forEach(panel => { panel.hidden = panel.dataset.cmsLanguagePanel !== code; });
      $$('[data-cms-language-tab]', layer).forEach(tab => tab.classList.toggle('btn-primary', tab === button));
      $$('[data-cms-language-tab]', layer).forEach(tab => tab.classList.toggle('btn-outline', tab !== button));
    }));
    $('#cms-page-settings-form', layer)?.addEventListener('submit', async (e) => {
      e.preventDefault();
      const body = Object.fromEntries(new FormData(e.currentTarget));
      body.translations = {};
      cmsLanguages.forEach(language => {
        const code = String(language.code || 'ar');
        body.translations[code] = {};
        $$(`[data-language-code="${code}"]`, layer).forEach(input => { body.translations[code][input.dataset.pageTranslation] = input.value; });
      });
      body.title_ar = body.translations.ar?.title || '';
      body.title_en = body.translations.en?.title || '';
      body.seo_title = body.translations.ar?.seo_title || '';
      body.seo_description = body.translations.ar?.seo_description || '';
      body.seo_keywords = body.translations.ar?.seo_keywords || '';
      body.og_title = body.translations.ar?.og_title || '';
      body.og_description = body.translations.ar?.og_description || '';
      body.show_in_header = body.show_in_header ? 1 : 0;
      body.show_in_footer = body.show_in_footer ? 1 : 0;
      body.allow_search = body.allow_search ? 1 : 0;
      body.is_home = body.is_home ? 1 : 0;

      try {
        if (isEdit) {
          await api(`admin/cms/pages/${page.id}`, { method: 'PUT', body: JSON.stringify(body) });
        } else {
          await api('admin/cms/pages', { method: 'POST', body: JSON.stringify(body) });
        }
        closeModal();
        showToast('تم حفظ بيانات الصفحة.', 'success');
        renderPublicPageSettings(host, navigation);
      } catch (err) { showToast(err.message, 'error'); }
    });
  }

  async function openPageEditor(pageData, host, navigation) {
    const { page } = await api(`admin/cms/pages/${pageData.id}`);
    const cmsLanguages = (await api('admin/cms/languages')).items || [{ code: 'ar', name_ar: 'العربية', name_native: 'العربية', direction: 'rtl' }];
    const sections = page.sections || [];
    const localDraftKey = `rihla-cms-page-draft:${page.id}`;
    let editorReady = false;
    const readLocalDraft = () => { try { const draft = JSON.parse(localStorage.getItem(localDraftKey) || 'null'); return draft && Array.isArray(draft.sections) ? draft : null; } catch { return null; } };
    const saveLocalDraft = () => { try { localStorage.setItem(localDraftKey, JSON.stringify({ saved_at: new Date().toISOString(), sections })); } catch {} };
    const clearLocalDraft = () => { try { localStorage.removeItem(localDraftKey); } catch {} };
    const staticPreview = { home: '../', about: '../about.php', contact: '../contact.php', privacy: '../privacy.php', developers: '../developers.php' };
    const previewHref = staticPreview[page.slug] || `../page.php?slug=${encodeURIComponent(page.slug)}`;

    const renderEditor = () => {
      if (editorReady) saveLocalDraft();
      const localDraft = readLocalDraft();
      host.innerHTML = `
        ${dashTitle(`تحرير صفحة: ${esc(page.title_ar)}`, 'أضف الأقسام، رتبها، وتحكم في محتواها بالسحب والإفلات.', `
          <div class="cms-editor-header-actions">
            <button class="btn btn-outline" id="cms-editor-back"><i class="bi bi-arrow-right"></i> عودة للقائمة</button>
            <button class="btn btn-outline" id="cms-editor-versions"><i class="bi bi-clock-history"></i> الإصدارات</button>
            <button class="btn btn-outline" id="cms-components-library"><i class="bi bi-boxes"></i> المكونات المحفوظة</button>
            <a class="btn btn-outline" href="${previewHref}" target="_blank" rel="noopener"><i class="bi bi-box-arrow-up-right"></i> معاينة</a>
            <div class="cms-device-preview-tools" role="group" aria-label="معاينة الأجهزة"><span>المعاينة:</span><button class="btn btn-outline btn-sm is-active" type="button" data-cms-device="desktop">سطح مكتب</button><button class="btn btn-outline btn-sm" type="button" data-cms-device="tablet">لوحي</button><button class="btn btn-outline btn-sm" type="button" data-cms-device="mobile">جوال</button></div>
            ${localDraft ? '<button class="btn btn-outline" id="cms-editor-restore-draft"><i class="bi bi-arrow-counterclockwise"></i> استعادة المسودة المحلية</button>' : ''}
            ${page.status === 'published'
              ? '<button class="btn btn-danger-outline" id="cms-editor-publish"><i class="bi bi-eye-slash"></i> إلغاء النشر</button>'
              : '<button class="btn btn-primary" id="cms-editor-publish"><i class="bi bi-send-check"></i> نشر الصفحة</button>'}
            <button class="btn btn-outline" id="cms-editor-save"><i class="bi bi-cloud-check"></i> حفظ الصفحة</button>
          </div>
        `)}
        <div class="cms-page-builder-container">
          <div class="cms-sections-list cms-preview-desktop" id="cms-sections-container">
            ${sections.length ? sections.map((s, idx) => renderSectionItem(s, idx)).join('') : empty('لا توجد أقسام في هذه الصفحة. ابدأ بإضافة قسم جديد.')}
          </div>
          <div class="cms-builder-footer">
            <button class="btn btn-primary btn-lg" id="cms-add-section">＋ إضافة قسم جديد للمحتوى</button>
          </div>
        </div>
      `;

      bindEditorActions();
      editorReady = true;
    };

    const renderSectionItem = (s, idx) => {
      const isActive = Number(s.is_active ?? 1) !== 0;
      return `
      <div class="cms-section-item panel ${isActive ? '' : 'is-hidden'}" data-section-index="${idx}" draggable="true">
        <div class="cms-section-handle" title="اسحب لإعادة الترتيب"><i class="bi bi-grip-vertical"></i></div>
        <div class="panel-head">
          <div>
            <h3>${getSectionIcon(s.type)} ${esc(getSectionLabel(s.type))} ${isActive ? '' : '<span class="status inactive">مخفي</span>'}</h3>
            <span class="muted">${esc(s.title_ar || 'بدون عنوان فرعي')} · ${(Object.keys(s.translations || {}).length || 1)} لغة</span>
          </div>
          <div class="cms-section-tools">
            <button class="btn btn-sm btn-outline" data-section-move="up" data-section-index="${idx}" title="تحريك لأعلى" ${idx === 0 ? 'disabled' : ''}><i class="bi bi-arrow-up"></i> أعلى</button>
            <button class="btn btn-sm btn-outline" data-section-move="down" data-section-index="${idx}" title="تحريك لأسفل" ${idx === sections.length - 1 ? 'disabled' : ''}><i class="bi bi-arrow-down"></i> أسفل</button>
            <button class="btn btn-sm btn-outline" data-section-toggle="${idx}" title="${isActive ? 'إخفاء القسم عن الزوار' : 'إظهار القسم للزوار'}"><i class="bi ${isActive ? 'bi-eye-slash' : 'bi-eye'}"></i> ${isActive ? 'إخفاء' : 'إظهار'}</button>
            <button class="btn btn-sm btn-outline" data-section-duplicate="${idx}" title="تكرار القسم"><i class="bi bi-copy"></i> تكرار</button>
            <button class="btn btn-sm btn-outline" data-section-save-component="${idx}" title="حفظ القسم كمكوّن"><i class="bi bi-box-arrow-down"></i> حفظ كمكوّن</button>
            <button class="btn btn-sm btn-outline" data-section-edit="${idx}"><i class="bi bi-gear"></i> الإعدادات</button>
            <button class="btn btn-sm btn-danger-outline" data-section-delete="${idx}"><i class="bi bi-trash"></i> حذف</button>
          </div>
        </div>
      </div>
    `;
    };

    const getSectionLabel = (type) => ({
      hero: 'عنوان رئيسي (Hero)',
      text: 'نص وفقرات',
      image: 'صورة منفردة',
      gallery: 'معرض صور',
      video: 'فيديو',
      links: 'روابط وأزرار',
      map: 'خريطة جوجل',
      contact: 'بيانات الاتصال',
      services: 'بطاقات الخدمات',
      faq: 'الأسئلة الشائعة',
      html: 'كود HTML مخصص',
      divider: 'فاصل / قسم جديد'
    }[type] || type);

    const getSectionIcon = (type) => ({
      hero: '<i class="bi bi-megaphone"></i>',
      text: '<i class="bi bi-text-paragraph"></i>',
      image: '<i class="bi bi-image"></i>',
      gallery: '<i class="bi bi-images"></i>',
      video: '<i class="bi bi-play-btn"></i>',
      links: '<i class="bi bi-link-45deg"></i>',
      map: '<i class="bi bi-geo-alt"></i>',
      contact: '<i class="bi bi-person-lines-fill"></i>',
      services: '<i class="bi bi-grid"></i>',
      faq: '<i class="bi bi-patch-question"></i>',
      html: '<i class="bi bi-code-slash"></i>',
      divider: '<i class="bi bi-hr"></i>'
    }[type] || '<i class="bi bi-app"></i>');

    const bindEditorActions = () => {
      $('#cms-editor-back', host)?.addEventListener('click', () => renderPublicPageSettings(host, navigation));
      $$('[data-cms-device]', host).forEach((button) => button.addEventListener('click', () => { const container = $('#cms-sections-container', host); if (!container) return; container.classList.remove('cms-preview-desktop', 'cms-preview-tablet', 'cms-preview-mobile'); container.classList.add(`cms-preview-${button.dataset.cmsDevice}`); $$('[data-cms-device]', host).forEach((item) => item.classList.toggle('is-active', item === button)); }));
      $('#cms-editor-restore-draft', host)?.addEventListener('click', () => { const draft = readLocalDraft(); if (!draft) return; sections.splice(0, sections.length, ...JSON.parse(JSON.stringify(draft.sections))); clearLocalDraft(); showToast('تمت استعادة المسودة المحلية. راجعها ثم احفظها على الخادم.', 'success'); renderEditor(); });
      $('#cms-editor-save', host)?.addEventListener('click', async () => {
        try {
          await api(`admin/cms/pages/${page.id}/sections/sync`, {
            method: 'POST',
            body: JSON.stringify({ sections })
          });
          clearLocalDraft();
          showToast('تم حفظ محتوى الصفحة بنجاح.', 'success');
        } catch (e) { showToast(e.message, 'error'); }
      });

      $('#cms-editor-versions', host)?.addEventListener('click', () => openVersionsModal());
      $('#cms-components-library', host)?.addEventListener('click', () => openComponentsLibrary());
      $$('[data-section-save-component]', host).forEach(btn => btn.addEventListener('click', async () => {
        const section = sections[Number(btn.dataset.sectionSaveComponent)];
        if (!section) return;
        const name = window.prompt('اسم المكوّن المحفوظ:', section.title_ar || getSectionLabel(section.type));
        if (!name) return;
        try { await api('admin/cms/components', { method: 'POST', body: JSON.stringify({ name_ar: name, component_type: section.type, content: { title_ar: section.title_ar || '', title_en: section.title_en || '', content: section.content || {}, translations: section.translations || {}, is_active: section.is_active ?? 1 } }) }); showToast('تم حفظ القسم كمكوّن قابل لإعادة الاستخدام.', 'success'); } catch (error) { showToast(error.message, 'error'); }
      }));

      $('#cms-editor-publish', host)?.addEventListener('click', async (event) => {
        const btn = event.currentTarget;
        btn.disabled = true;
        try {
          if (page.status === 'published') {
            await api(`admin/cms/pages/${page.id}/unpublish`, { method: 'POST', body: '{}' });
            showToast('تم إلغاء نشر الصفحة (أصبحت مسودة).', 'success');
          } else {
            await api(`admin/cms/pages/${page.id}/publish`, { method: 'POST', body: '{}' });
            showToast('تم نشر الصفحة وأصبحت ظاهرة للزوار.', 'success');
          }
          await openPageEditor(pageData, host, navigation);
        } catch (e) { btn.disabled = false; showToast(e.message, 'error'); }
      });

      $('#cms-add-section', host)?.addEventListener('click', () => openAddSectionMenu());

      $$('[data-section-edit]', host).forEach(btn => btn.addEventListener('click', () => {
        const idx = Number(btn.dataset.sectionEdit);
        openSectionSettingsModal(sections[idx], idx);
      }));

      $$('[data-section-move]', host).forEach(btn => btn.addEventListener('click', () => {
        const idx = Number(btn.dataset.sectionIndex);
        const target = btn.dataset.sectionMove === 'up' ? idx - 1 : idx + 1;
        if (target < 0 || target >= sections.length) return;
        [sections[idx], sections[target]] = [sections[target], sections[idx]];
        renderEditor();
      }));

      $$('[data-section-toggle]', host).forEach(btn => btn.addEventListener('click', () => {
        const idx = Number(btn.dataset.sectionToggle);
        const section = sections[idx];
        if (!section) return;
        const wasActive = Number(section.is_active ?? 1) !== 0;
        section.is_active = wasActive ? 0 : 1;
        showToast(wasActive ? 'تم إخفاء القسم عن الزوار. لا تنسَ الحفظ.' : 'تم إظهار القسم للزوار. لا تنسَ الحفظ.', 'success');
        renderEditor();
      }));

      $$('[data-section-duplicate]', host).forEach(btn => btn.addEventListener('click', () => {
        const idx = Number(btn.dataset.sectionDuplicate);
        const source = sections[idx];
        if (!source) return;
        const clone = JSON.parse(JSON.stringify(source));
        delete clone.id;
        clone.is_active = Number(clone.is_active ?? 1) !== 0 ? 1 : 0;
        sections.splice(idx + 1, 0, clone);
        showToast('تم تكرار القسم. لا تنسَ الحفظ.', 'success');
        renderEditor();
      }));

      $$('[data-section-delete]', host).forEach(btn => btn.addEventListener('click', () => {
        const idx = Number(btn.dataset.sectionDelete);
        sections.splice(idx, 1);
        renderEditor();
      }));

      // Drag and drop reordering
      const container = $('#cms-sections-container', host);
      container?.querySelectorAll('.cms-section-item').forEach(item => {
        item.addEventListener('dragstart', (e) => {
          item.classList.add('dragging');
          if (e.dataTransfer) { e.dataTransfer.effectAllowed = 'move'; e.dataTransfer.setData('text/plain', item.dataset.sectionIndex); }
        });
        item.addEventListener('dragend', () => { item.classList.remove('dragging'); });
      });
      container?.addEventListener('dragover', e => {
        e.preventDefault();
        if (e.dataTransfer) e.dataTransfer.dropEffect = 'move';
        const afterElement = getDragAfterElement(container, e.clientY);
        const dragging = $('.dragging', container);
        if (!dragging) return;
        if (afterElement == null) {
          container.appendChild(dragging);
        } else {
          container.insertBefore(dragging, afterElement);
        }
      });
      container?.addEventListener('drop', (e) => {
        e.preventDefault();
        const newOrder = Array.from(container.querySelectorAll('.cms-section-item')).map(item => Number(item.dataset.sectionIndex));
        const newSections = newOrder.map(idx => sections[idx]).filter(Boolean);
        sections.length = 0;
        sections.push(...newSections);
        renderEditor();
      });
    };

    const getDragAfterElement = (container, y) => {
      const draggableElements = [...container.querySelectorAll('.cms-section-item:not(.dragging)')];
      return draggableElements.reduce((closest, child) => {
        const box = child.getBoundingClientRect();
        const offset = y - box.top - box.height / 2;
        if (offset < 0 && offset > closest.offset) {
          return { offset: offset, element: child };
        } else {
          return closest;
        }
      }, { offset: Number.NEGATIVE_INFINITY }).element;
    };

    const openAddSectionMenu = () => {
      const types = ['hero', 'text', 'image', 'gallery', 'video', 'links', 'map', 'contact', 'services', 'faq', 'html', 'divider'];
      const layer = modal(`
        <h3>إضافة قسم جديد</h3>
        <div class="cms-add-section-grid">
          ${types.map(t => `<button class="cms-add-section-btn" data-type="${t}">${getSectionIcon(t)} <span>${getSectionLabel(t)}</span></button>`).join('')}
        </div>
      `, 'cms-add-section-dialog');

      $$('.cms-add-section-btn', layer).forEach(btn => btn.addEventListener('click', () => {
        const type = btn.dataset.type;
        sections.push({ type, title_ar: '', content: {}, translations: { ar: { title: '', content: {} } }, is_active: 1 });
        closeModal();
        renderEditor();
        openSectionSettingsModal(sections[sections.length - 1], sections.length - 1);
      }));
    };

    const openComponentsLibrary = async () => {
      try {
        const result = await api('admin/cms/components');
        const components = result.items || [];
        const layer = modal(`<h3><i class="bi bi-boxes"></i> المكونات المحفوظة</h3><p class="muted">اختر مكوّناً لإدراجه في نهاية الصفحة.</p><div class="cms-components-library">${components.length ? components.map(component => `<div class="cms-component-row"><div><strong>${esc(component.name_ar)}</strong><small>${esc(component.component_type)}</small></div><button type="button" class="btn btn-primary btn-sm" data-component-insert="${component.id}">إدراج</button></div>`).join('') : empty('لا توجد مكونات محفوظة بعد. استخدم «حفظ كمكوّن» من أي قسم.')}</div>`, 'cms-components-dialog');
        $$('[data-component-insert]', layer).forEach(button => button.addEventListener('click', () => { const component = components.find(item => String(item.id) === button.dataset.componentInsert); if (!component) return; const content = component.content || {}; sections.push({ type: component.component_type, title_ar: content.title_ar || '', title_en: content.title_en || '', content: JSON.parse(JSON.stringify(content.content || {})), translations: JSON.parse(JSON.stringify(content.translations || {})), is_active: Number(content.is_active ?? 1) }); closeModal(); renderEditor(); showToast('تم إدراج المكوّن. لا تنسَ حفظ الصفحة.', 'success'); }));
      } catch (error) { showToast(error.message, 'error'); }
    };

    const cmsRepeaterDefs = {
      gallery: {
        add: 'إضافة صورة',
        empty: 'لا توجد صور بعد. اضغط "إضافة صورة" للبدء.',
        fields: [
          { key: 'image_url', label: 'الصورة', type: 'media', required: true },
          { key: 'caption', label: 'وصف الصورة (اختياري)', type: 'text' }
        ]
      },
      links: {
        add: 'إضافة رابط',
        empty: 'لا توجد روابط بعد.',
        fields: [
          { key: 'label', label: 'نص الرابط/الزر', type: 'text', required: true },
          { key: 'url', label: 'الرابط', type: 'text', required: true, placeholder: 'https://... أو #anchor' },
          { key: 'style', label: 'النمط', type: 'select', options: [['primary', 'زر أساسي'], ['outline', 'زر محدد']] },
          { key: 'target', label: 'طريقة الفتح', type: 'select', options: [['_self', 'نفس النافذة'], ['_blank', 'نافذة جديدة']] }
        ]
      },
      services: {
        add: 'إضافة خدمة',
        empty: 'لا توجد خدمات بعد.',
        fields: [
          { key: 'icon', label: 'الأيقونة (Bootstrap)', type: 'text', placeholder: 'bi-bus-front' },
          { key: 'title', label: 'عنوان الخدمة', type: 'text', required: true },
          { key: 'description', label: 'الوصف', type: 'textarea' },
          { key: 'link', label: 'الرابط (اختياري)', type: 'text' }
        ]
      },
      faq: {
        add: 'إضافة سؤال',
        empty: 'لا توجد أسئلة بعد.',
        fields: [
          { key: 'question', label: 'السؤال', type: 'text', required: true },
          { key: 'answer', label: 'الجواب', type: 'textarea', required: true }
        ]
      }
    };

    const attachInlineMediaPicker = (wrap, input) => {
      const trigger = wrap?.querySelector('[data-cms-media-select]');
      if (!trigger || !input) return;
      trigger.addEventListener('click', async () => {
        const existing = wrap.querySelector('.cms-inline-media');
        if (existing) { existing.remove(); return; }
        const panel = document.createElement('div');
        panel.className = 'cms-inline-media';
        panel.innerHTML = `
          <div class="cms-inline-media-head">
            <input type="search" class="cms-inline-media-search" placeholder="ابحث في مكتبة الوسائط...">
            <label class="btn btn-outline btn-sm"><i class="bi bi-upload"></i> رفع ملف<input type="file" class="cms-inline-media-file" hidden accept="image/*,application/pdf,video/mp4,video/webm"></label>
          </div>
          <div class="cms-inline-media-grid">جارٍ التحميل…</div>`;
        wrap.append(panel);
        const grid = panel.querySelector('.cms-inline-media-grid');
        const load = async (search = '') => {
          try {
            const { items } = await api('admin/cms/media' + (search ? `?search=${encodeURIComponent(search)}` : ''));
            grid.innerHTML = (items || []).length
              ? items.map((m) => `<button type="button" class="cms-inline-media-item" data-url="${esc(m.path)}" title="${esc(m.title_ar || m.original_name)}">${String(m.mime_type || '').startsWith('image/') ? `<img src="${cmsAssetUrl(m.path)}" alt="" loading="lazy">` : `<span class="cms-inline-media-icon"><i class="bi ${String(m.mime_type || '').includes('pdf') ? 'bi-file-earmark-pdf' : 'bi-file-earmark-play'}"></i></span>`}<b>${esc(m.title_ar || m.original_name)}</b></button>`).join('')
              : empty('لا توجد ملفات مطابقة.');
            grid.querySelectorAll('.cms-inline-media-item').forEach((item) => item.addEventListener('click', () => { input.value = item.dataset.url; panel.remove(); }));
          } catch (error) { grid.innerHTML = empty(error.message); }
        };
        load();
        let timer;
        panel.querySelector('.cms-inline-media-search')?.addEventListener('input', (event) => { clearTimeout(timer); timer = setTimeout(() => load(event.target.value.trim()), 300); });
        panel.querySelector('.cms-inline-media-file')?.addEventListener('change', async (event) => {
          const file = event.target.files?.[0];
          if (!file) return;
          try {
            const form = new FormData();
            form.append('file', file);
            const response = await fetch(routeUrl('admin/cms/media'), { method: 'POST', credentials: 'same-origin', headers: { Accept: 'application/json', ...csrfHeaders() }, body: form });
            const payload = await response.json().catch(() => null);
            if (payload?.data?.csrf_token) state.csrf = payload.data.csrf_token;
            if (!response.ok || !payload?.success) throw new Error(payload?.message || 'تعذر رفع الملف.');
            input.value = payload.data.media.path;
            panel.remove();
            showToast('تم رفع الملف واختياره.', 'success');
          } catch (error) { showToast(error.message, 'error'); }
        });
      });
    };

    const openSectionSettingsModal = (s, idx, languageCode = 'ar') => {
      s.translations = s.translations || {};
      if (!s.translations[languageCode]) {
        const source = s.translations.ar || { title: s.title_ar || '', content: s.content || {} };
        s.translations[languageCode] = JSON.parse(JSON.stringify(source));
      }
      const localized = s.translations[languageCode] || {};
      const content = localized.content || s.content || {};
      const localizedTitle = localized.title ?? s.title_ar ?? '';
      const draft = JSON.parse(JSON.stringify(content));
      if (!Array.isArray(draft.items)) draft.items = [];
      const repeater = cmsRepeaterDefs[s.type] ? s.type : null;

      const mediaField = (name, label, value, opts = {}) => `
        <div class="field ${opts.wide ? 'wide' : ''}">
          <label>${label}</label>
          <div class="cms-media-input">
            <input name="${name}" value="${esc(value || '')}" ${opts.required ? 'required' : ''} placeholder="${esc(opts.placeholder || '')}">
            <button type="button" class="btn btn-outline btn-sm" data-cms-media-select><i class="bi bi-images"></i> المكتبة</button>
          </div>
        </div>`;

      let fields = `
        <div class="field wide">
          <label>عنوان القسم (اختياري)</label>
          <input name="title_ar" value="${esc(localizedTitle)}" placeholder="يظهر كعنوان للقسم في الصفحة">
        </div>`;

      if (s.type === 'hero') {
        fields += `
          <div class="field wide"><label>نص العنوان الرئيسي</label><textarea name="text" rows="4" required>${esc(content.text || '')}</textarea></div>
          <div class="field"><label>نص الزر (اختياري)</label><input name="btn_text" value="${esc(content.btn_text || '')}"></div>
          <div class="field"><label>رابط الزر</label><input name="btn_link" value="${esc(content.btn_link || '')}" placeholder="# أو https://..."></div>
          <div class="field"><label>لون الخلفية</label><input name="background_color" type="color" value="${/^#[0-9a-f]{6}$/i.test(content.background_color || '') ? content.background_color : '#0B2D5D'}"></div>
          <div class="field"><label>لون النص</label><input name="text_color" type="color" value="${/^#[0-9a-f]{6}$/i.test(content.text_color || '') ? content.text_color : '#ffffff'}"></div>`;
      } else if (s.type === 'text') {
        fields += `
          <div class="field wide"><label>المحتوى النصي</label><textarea name="text" rows="6" required>${esc(content.text || '')}</textarea><small class="muted">يدعم أسطراً متعددة. للعناصر المتقدمة استخدم قسم HTML الآمن.</small></div>`;
      } else if (s.type === 'image') {
        fields += mediaField('image_url', 'الصورة', content.image_url, { wide: true, required: true }) + `
          <div class="field"><label>النص البديل (Alt)</label><input name="alt" value="${esc(content.alt || '')}"></div>`;
      } else if (s.type === 'video') {
        fields += mediaField('video_url', 'رابط الفيديو (YouTube/Vimeo أو ملف mp4)', content.video_url, { wide: true, required: true, placeholder: 'https://www.youtube.com/watch?v=...' }) + `
          <div class="field"><label>وصف الفيديو (اختياري)</label><input name="caption" value="${esc(content.caption || '')}"></div>`;
      } else if (s.type === 'map') {
        fields += `
          <div class="field wide"><label>رابط تضمين الخريطة (iframe src)</label><input name="map_url" value="${esc(content.map_url || '')}" required placeholder="https://www.google.com/maps/embed?pb=..."></div>`;
      } else if (s.type === 'contact') {
        fields += `
          <div class="field wide"><label>نص تمهيدي (اختياري)</label><textarea name="text" rows="3">${esc(content.text || '')}</textarea></div>
          <div class="field"><label>عرض قنوات الاتصال المسجّلة</label><select name="show_channels"><option value="1" ${content.show_channels !== '0' ? 'selected' : ''}>نعم — من إعدادات الاتصال</option><option value="0" ${content.show_channels === '0' ? 'selected' : ''}>لا</option></select></div>
          <div class="field"><label>عرض نموذج التواصل</label><select name="show_form"><option value="1" ${content.show_form !== '0' ? 'selected' : ''}>نعم</option><option value="0" ${content.show_form === '0' ? 'selected' : ''}>لا</option></select></div>`;
      } else if (s.type === 'html') {
        fields += `
          <div class="field wide"><label>كود HTML (يُعقّم تلقائياً عند الحفظ)</label><textarea name="html" rows="8" dir="ltr" class="code-font">${esc(content.html || '')}</textarea><small class="muted">تُحذف الوسوم والسكربتات غير الآمنة تلقائياً.</small></div>`;
      } else if (s.type === 'divider') {
        fields += `
          <div class="field"><label>نمط الفاصل</label><select name="style"><option value="line" ${content.style !== 'space' ? 'selected' : ''}>خط فاصل</option><option value="space" ${content.style === 'space' ? 'selected' : ''}>مسافة فارغة</option></select></div>
          <div class="field"><label>الارتفاع/المسافة (بكسل)</label><input name="height" type="number" min="0" max="200" value="${esc(content.height || 40)}"></div>`;
      }

      if (repeater) {
        const def = cmsRepeaterDefs[repeater];
        fields += `
          <div class="field wide cms-repeater-field">
            <div class="cms-repeater-head"><label>عناصر القسم</label><button type="button" class="btn btn-outline btn-sm" data-repeater-add><i class="bi bi-plus-lg"></i> ${def.add}</button></div>
            <div class="cms-repeater" data-repeater="${repeater}"></div>
          </div>`;
      }

      const layer = modal(`
        <h3>إعدادات قسم: ${getSectionLabel(s.type)}</h3>
        <form id="cms-section-settings-form" class="form-grid">
          <div class="field wide"><label>لغة محتوى هذا القسم</label><select data-section-language>${cmsLanguages.map(language => `<option value="${esc(language.code)}" ${String(language.code) === languageCode ? 'selected' : ''}>${esc(language.name_native || language.name_ar || language.code)} (${esc(language.code)})</option>`).join('')}</select><small class="muted">يحفظ كل إصدار لغوي مستقلاً، مع بقاء إعدادات الأقسام القديمة صالحة.</small></div>
          ${fields}
          <div class="modal-actions wide">
            <button class="btn btn-primary" type="submit">تحديث القسم</button>
            <button class="btn btn-outline" type="button" data-modal-close>إلغاء</button>
          </div>
        </form>
      `, 'cms-section-settings-dialog');

      $$('.cms-media-input', layer).forEach((wrap) => attachInlineMediaPicker(wrap, wrap.querySelector('input')));

      const renderRepeater = () => {
        const def = cmsRepeaterDefs[repeater];
        const container = $('.cms-repeater', layer);
        if (!def || !container) return;
        if (!draft.items.length) {
          container.innerHTML = empty(def.empty);
          return;
        }
        container.innerHTML = draft.items.map((item, i) => `
          <div class="cms-repeater-row" data-index="${i}">
            <div class="cms-repeater-row-head"><span>#${i + 1}</span><button type="button" class="btn btn-danger-outline btn-sm" data-repeater-remove="${i}"><i class="bi bi-trash"></i></button></div>
            <div class="form-grid">
              ${def.fields.map((f) => {
                const value = item[f.key] ?? '';
                if (f.type === 'media') {
                  return `<div class="field wide"><label>${f.label}</label><div class="cms-media-input"><input data-item-key="${f.key}" value="${esc(value)}" ${f.required ? 'required' : ''}${f.placeholder ? ` placeholder="${esc(f.placeholder)}"` : ''}><button type="button" class="btn btn-outline btn-sm" data-cms-media-select><i class="bi bi-images"></i> المكتبة</button></div></div>`;
                }
                if (f.type === 'textarea') {
                  return `<div class="field wide"><label>${f.label}</label><textarea data-item-key="${f.key}" rows="2" ${f.required ? 'required' : ''}>${esc(value)}</textarea></div>`;
                }
                if (f.type === 'select') {
                  return `<div class="field"><label>${f.label}</label><select data-item-key="${f.key}">${f.options.map(([v, l]) => `<option value="${v}" ${String(value) === v ? 'selected' : ''}>${esc(l)}</option>`).join('')}</select></div>`;
                }
                return `<div class="field"><label>${f.label}</label><input data-item-key="${f.key}" value="${esc(value)}" ${f.required ? 'required' : ''}${f.placeholder ? ` placeholder="${esc(f.placeholder)}"` : ''}></div>`;
              }).join('')}
            </div>
          </div>`).join('');
        container.querySelectorAll('.cms-media-input').forEach((wrap) => attachInlineMediaPicker(wrap, wrap.querySelector('input')));
        container.querySelectorAll('[data-repeater-remove]').forEach((btn) => btn.addEventListener('click', () => { draft.items.splice(Number(btn.dataset.repeaterRemove), 1); renderRepeater(); }));
      };

      if (repeater) {
        renderRepeater();
        $('[data-repeater-add]', layer)?.addEventListener('click', () => { draft.items.push({}); renderRepeater(); });
        const syncItem = (event) => {
          const input = event.target.closest?.('[data-item-key]');
          const row = input?.closest('.cms-repeater-row');
          if (!input || !row) return;
          const i = Number(row.dataset.index);
          if (draft.items[i]) draft.items[i][input.dataset.itemKey] = input.value;
        };
        layer.addEventListener('input', syncItem);
        layer.addEventListener('change', syncItem);
      }

      $('[data-modal-close]', layer)?.addEventListener('click', closeModal);
      const collectSectionValues = (form) => {
        const data = Object.fromEntries(new FormData(form));
        const title = data.title_ar || '';
        delete data.title_ar;
        if (repeater) {
          const items = [];
          $$('.cms-repeater-row', layer).forEach((row) => {
            const item = {};
            $$('[data-item-key]', row).forEach((input) => { item[input.dataset.itemKey] = input.value; });
            items.push(item);
          });
          data.items = items;
        }
        return { title, content: data };
      };
      $('[data-section-language]', layer)?.addEventListener('change', (event) => {
        const form = $('#cms-section-settings-form', layer);
        const current = collectSectionValues(form);
        s.translations[languageCode] = current;
        if (languageCode === 'ar') { s.title_ar = current.title; s.content = current.content; }
        closeModal();
        openSectionSettingsModal(s, idx, event.currentTarget.value);
      });
      $('#cms-section-settings-form', layer)?.addEventListener('submit', (e) => {
        e.preventDefault();
        const current = collectSectionValues(e.currentTarget);
        s.translations[languageCode] = current;
        if (languageCode === 'ar') { s.title_ar = current.title; s.content = current.content; }
        closeModal();
        renderEditor();
      });
    };

    const openVersionsModal = async () => {
      let versions = [];
      try { versions = (await api(`admin/cms/pages/${page.id}/versions`)).items || []; }
      catch (e) { showToast(e.message, 'error'); }
      const layer = modal(`
        <h3><i class="bi bi-clock-history"></i> إصدارات الصفحة</h3>
        <p class="muted">يُحفظ حتى 30 إصداراً لكل صفحة. تُنشأ نسخة احتياطية تلقائياً قبل كل نشر أو استعادة للرجوع إليها عند الحاجة.</p>
        <div class="cms-versions-toolbar">
          <button class="btn btn-primary btn-sm" type="button" data-version-create><i class="bi bi-save"></i> حفظ الحالة الحالية كنسخة</button>
        </div>
        <div class="cms-versions-list">
          ${versions.length ? versions.map((v) => `
            <div class="cms-version-row">
              <div class="cms-version-meta">
                <b>#${esc(v.id)}</b>
                <span class="cms-version-status ${v.status === 'published' ? 'is-published' : ''}">${v.status === 'published' ? 'منشور' : 'مسودة'}</span>
                <span class="muted">${esc(v.created_at || '')}</span>
                ${v.note ? `<span class="muted">· ${esc(v.note)}</span>` : ''}
              </div>
              <button class="btn btn-outline btn-sm" type="button" data-version-restore="${v.id}"><i class="bi bi-arrow-counterclockwise"></i> استعادة</button>
            </div>`).join('') : empty('لا توجد إصدارات محفوظة بعد.')}
        </div>
        <div class="modal-actions"><button class="btn btn-outline" type="button" data-modal-close>إغلاق</button></div>
      `, 'cms-versions-dialog');

      $('[data-modal-close]', layer)?.addEventListener('click', closeModal);
      $('[data-version-create]', layer)?.addEventListener('click', async (event) => {
        const btn = event.currentTarget;
        btn.disabled = true;
        try {
          await api(`admin/cms/pages/${page.id}/versions`, { method: 'POST', body: JSON.stringify({ status: page.status || 'draft', note: 'حفظ يدوي من المحرر' }) });
          showToast('تم إنشاء نسخة جديدة.', 'success');
          closeModal();
          openVersionsModal();
        } catch (e) { btn.disabled = false; showToast(e.message, 'error'); }
      });
      $$('[data-version-restore]', layer).forEach((btn) => btn.addEventListener('click', async () => {
        if (!await confirmDialog('سيتم استبدال المحتوى الحالي بالنسخة المختارة، وسيُحفظ المحتوى الحالي كنسخة احتياطية قبل الاستعادة. متابعة؟')) return;
        btn.disabled = true;
        try {
          await api(`admin/cms/versions/${btn.dataset.versionRestore}/restore`, { method: 'POST', body: '{}' });
          showToast('تمت استعادة الإصدار المطلوب.', 'success');
          closeModal();
          await openPageEditor(pageData, host, navigation);
        } catch (e) { btn.disabled = false; showToast(e.message, 'error'); }
      }));
    };

    renderEditor();
  }
  async function renderPasswordPolicySection(host, navigation) {
    const { policy } = await api('admin/password-policy');
    const code = policy && policy.code ? policy.code : 'medium';
    const minLength = Number(policy && policy.min_length) || 0;
    const labels = { normal: 'عادية — أحرف فقط', medium: 'متوسطة — حروف وأرقام', complex: 'معقدة — حرف كبير وصغير ورقم ورمز', numeric: 'أرقام فقط — أي عدد من الخانات', optional: 'اختياري — اختيار المستخدم (حروف/أرقام/رموز أو مزيج)' };
    const options = Object.keys(labels).map((value) => `<option value="${value}" ${code === value ? 'selected' : ''}>${labels[value]}</option>`).join('');
    host.innerHTML = `${dashTitle('سياسات كلمة المرور', 'تحكّم في قوة كلمة المرور وعدد خاناتها لكل مستخدمي الموقع، ويُفرض العدد على مستوى قاعدة البيانات.')}${navigation}<section class="panel password-policy-panel"><div class="panel-head"><div><h3>سياسة كلمة المرور الموحّدة</h3><span class="muted">تنطبق على تسجيل الحسابات وتغيير كلمة المرور وإنشاء المستخدمين من الإدارة.</span></div><span class="status active">سياسة عامة للموقع</span></div><div class="panel-body"><form id="password-policy-form" class="form-grid"><div class="field"><label for="password_policy">مستوى السياسة</label><select id="password_policy" name="password_policy" required>${options}</select><small class="muted">في الخيار الاختياري، يحدد المستخدم تركيبة كلمة المرور بحرية وبدون حد أدنى للطول؛ تظل كلمة المرور مطلوبة عند إنشاء الحساب.</small></div><div class="field"><label for="password_min_length">عدد الخانات (الحد الأدنى للطول)</label><input id="password_min_length" name="password_min_length" type="number" min="8" max="64" value="${minLength}" required><small class="muted" data-policy-length-hint>مسموح بين 8 و64 خانة، ويُفرض عبر قيد CHECK على مستوى قاعدة البيانات.</small></div><div class="field wide"><div class="password-policy-preview"><b>المتطلبات الفعلية:</b> <span data-policy-preview></span></div></div><div class="field wide settings-save-actions"><button class="btn btn-primary" type="submit"><i class="bi bi-save2"></i> حفظ سياسة كلمة المرور</button><span class="settings-save-status" data-policy-save-status aria-live="polite">جاهز للحفظ</span></div></form></div></section>`;
    const form = $('#password-policy-form', host);
    const policySelect = form.querySelector('[name="password_policy"]');
    const lengthInput = form.querySelector('[name="password_min_length"]');
    const preview = () => { const level = policySelect.value; const isFree = level === 'numeric' || level === 'optional'; lengthInput.disabled = isFree; lengthInput.required = !isFree; const minCh = 8; lengthInput.min = String(minCh); if (!isFree && Number(lengthInput.value) < minCh) lengthInput.value = String(minCh); const len = isFree ? 0 : (Number(lengthInput.value) || 0); const map = { normal: `${len} أحرف على الأقل.`, medium: `${len} أحرف على الأقل مع حروف وأرقام.`, complex: `${len} حرفًا على الأقل مع حرف كبير وصغير ورقم ورمز.`, numeric: 'أرقام فقط بأي عدد من الخانات.', optional: 'أي كلمة مرور تُقبل وبدون حد أدنى للطول: حروف أو أرقام أو رموز أو مزيج بينها.' }; const hint = form.querySelector('[data-policy-length-hint]'); if (hint) hint.textContent = isFree ? 'غير مطلوب في هذه السياسة، ويُحفظ تلقائيًا كـ 0.' : `مسموح بين ${minCh} و64 خانة، ويُفرض عبر قيد CHECK على مستوى قاعدة البيانات.`; form.querySelector('[data-policy-preview]').textContent = map[level] || ''; };
    preview();
    policySelect?.addEventListener('change', preview);
    lengthInput?.addEventListener('input', preview);
    form.addEventListener('submit', async (event) => { event.preventDefault(); const submit = form.querySelector('button[type="submit"]'); const statusNode = form.querySelector('[data-policy-save-status]'); if (submit) submit.disabled = true; if (statusNode) { statusNode.className = 'settings-save-status is-saving'; statusNode.textContent = 'جارٍ الحفظ…'; } try { await api('admin/password-policy', { method: 'PUT', body: JSON.stringify(Object.fromEntries(new FormData(form))) }); showToast('تم حفظ سياسة كلمة المرور وتطبيقها على الموقع.', 'success'); if (statusNode) { statusNode.className = 'settings-save-status is-success'; statusNode.textContent = 'تم حفظ السياسة بنجاح.'; } } catch (error) { if (statusNode) { statusNode.className = 'settings-save-status is-error'; statusNode.textContent = `فشل الحفظ: ${error.message || 'تحقق من البيانات.'}`; } showToast(error.message || 'تعذر حفظ سياسة كلمة المرور.', 'error'); } finally { if (submit) submit.disabled = false; } });
  }
  async function renderLoginMethodsSection(host, navigation) {
    const { settings } = await api('admin/login-settings');
    const s = settings || {};
    const labels = { email: 'البريد الإلكتروني', phone: 'رقم الهاتف', google: 'Google' };
    const toggleField = (key, label, hint, checked) => `<div class="field"><label for="login-${key}"><input type="checkbox" id="login-${key}" name="${key}" ${checked ? 'checked' : ''}> ${label}</label><small class="muted">${hint}</small></div>`;
    const optionHtml = (selected) => ['email', 'phone', 'google'].map((value) => `<option value="${value}" ${selected === value ? 'selected' : ''}>${labels[value]}</option>`).join('');
    host.innerHTML = `${dashTitle('طرق الدخول والتسجيل', 'تحكّم بشكل منفصل في طرق تسجيل الدخول وطرق إنشاء الحسابات الجديدة وإلزام رمز OTP لكل طريقة.')}${navigation}<section class="panel login-methods-panel"><div class="panel-head"><div><h3>طرق الدخول والتسجيل المتاحة</h3><span class="muted">يمكنك تعطيل التسجيل بطريقة معيّنة دون منع المستخدمين الحاليين من تسجيل الدخول بها.</span></div><span class="status active">إعداد عام للمنصة</span></div><div class="panel-body"><form id="login-methods-form" class="form-grid">
      <div class="field wide"><h4>طرق تسجيل الدخول (للمستخدمين الحاليين)</h4></div>
      ${toggleField('email_login_enabled', 'الدخول عبر البريد الإلكتروني', 'يسمح باستخدام البريد الإلكتروني كمعرّف للدخول.', Number(s.email_login_enabled) === 1)}
      ${toggleField('phone_login_enabled', 'الدخول عبر رقم الهاتف', 'يسمح باستخدام رقم الهاتف مع كلمة المرور كمعرّف للدخول.', Number(s.phone_login_enabled) === 1)}
      ${toggleField('google_login_enabled', 'الدخول عبر Google', 'يُظهر زر الدخول بـ Google (يتطلب تفعيل إعدادات Google في المنصة).', Number(s.google_login_enabled) === 1)}
      <div class="field"><label for="default_method">الطريقة الافتراضية (المميّزة)</label><select id="default_method" name="default_method" required>${optionHtml(String(s.default_method || 'email'))}</select><small class="muted">تُعرض هذه الطريقة في المقدمة، مع بقاء بقية الطرق المفعّلة متاحة.</small></div>
      <div class="field wide"><h4>طرق إنشاء الحساب الجديد (منفصلة عن الدخول)</h4></div>
      ${toggleField('email_register_enabled', 'التسجيل بالبريد الإلكتروني', 'إظهار خيار إنشاء حساب جديد عبر البريد الإلكتروني.', Number(s.email_register_enabled ?? s.email_login_enabled) === 1)}
      ${toggleField('phone_register_enabled', 'التسجيل برقم الهاتف', 'إظهار خيار إنشاء حساب جديد عبر رقم الهاتف (بدون طلب بريد إلكتروني).', Number(s.phone_register_enabled ?? s.phone_login_enabled) === 1)}
      ${toggleField('google_register_enabled', 'التسجيل باستخدام Google', 'إظهار خيار إنشاء حساب جديد عبر Google (مع شاشة إكمال البيانات وعدم الربط التلقائي بالبريد).', Number(s.google_register_enabled ?? s.google_login_enabled) === 1)}
      <div class="field wide"><h4>إلزام التحقق برمز OTP عند التسجيل</h4></div>
      ${toggleField('email_otp_enabled', 'إلزام OTP للبريد الإلكتروني', 'عند إيقافه يتم التحقق من عدم التكرار فقط ثم الانتقال مباشرة لإكمال البيانات.', Number(s.email_otp_enabled ?? 1) === 1)}
      ${toggleField('phone_otp_enabled', 'إلزام OTP لرقم الهاتف', 'يستخدم قناة الهاتف المهيّأة في إعدادات OTP (واتساب أو SMS).', Number(s.phone_otp_enabled ?? 1) === 1)}
      <div class="field wide settings-save-actions"><button class="btn btn-primary" type="submit"><i class="bi bi-save2"></i> حفظ إعدادات الدخول والتسجيل</button><span class="settings-save-status" data-login-save-status aria-live="polite">جاهز للحفظ</span></div>
    </form></div></section>`;
    const form = $('#login-methods-form', host);
    const defaultSelect = form.querySelector('[name="default_method"]');
    const syncDefault = () => {
      const enabled = { email: form.querySelector('[name="email_login_enabled"]').checked, phone: form.querySelector('[name="phone_login_enabled"]').checked, google: form.querySelector('[name="google_login_enabled"]').checked };
      Array.from(defaultSelect.options).forEach((option) => { option.disabled = !enabled[option.value]; });
      if (defaultSelect.selectedOptions[0]?.disabled) {
        const firstEnabled = ['email', 'phone', 'google'].find((key) => enabled[key]);
        if (firstEnabled) defaultSelect.value = firstEnabled;
      }
    };
    syncDefault();
    form.querySelectorAll('input[type="checkbox"]').forEach((input) => input.addEventListener('change', syncDefault));
    form.addEventListener('submit', async (event) => {
      event.preventDefault();
      const submit = form.querySelector('button[type="submit"]');
      const statusNode = form.querySelector('[data-login-save-status]');
      if (submit) submit.disabled = true;
      if (statusNode) { statusNode.className = 'settings-save-status is-saving'; statusNode.textContent = 'جارٍ الحفظ…'; }
      try {
        const flag = (name) => (form.querySelector(`[name="${name}"]`)?.checked ? 1 : 0);
        const body = {
          email_login_enabled: flag('email_login_enabled'),
          phone_login_enabled: flag('phone_login_enabled'),
          google_login_enabled: flag('google_login_enabled'),
          email_register_enabled: flag('email_register_enabled'),
          phone_register_enabled: flag('phone_register_enabled'),
          google_register_enabled: flag('google_register_enabled'),
          email_otp_enabled: flag('email_otp_enabled'),
          phone_otp_enabled: flag('phone_otp_enabled'),
          default_method: defaultSelect.value,
        };
        await api('admin/login-settings', { method: 'PUT', body: JSON.stringify(body) });
        showToast('تم حفظ إعدادات طرق الدخول والتسجيل وتطبيقها على المنصة والتطبيق.', 'success');
        if (statusNode) { statusNode.className = 'settings-save-status is-success'; statusNode.textContent = 'تم الحفظ بنجاح.'; }
      } catch (error) {
        if (statusNode) { statusNode.className = 'settings-save-status is-error'; statusNode.textContent = `فشل الحفظ: ${error.message || 'تحقق من البيانات.'}`; }
        showToast(error.message || 'تعذر حفظ إعدادات طرق الدخول والتسجيل.', 'error');
      } finally {
        if (submit) submit.disabled = false;
      }
    });
  }
  const CMS_LOCATIONS = [['header', 'القائمة الرئيسية'], ['footer', 'تذييل الموقع'], ['services', 'قائمة الخدمات'], ['contact', 'قائمة التواصل'], ['social', 'روابط التواصل الاجتماعي'], ['quick', 'روابط سريعة']];
  const canCmsPermission = (permission) => {
    const permissions = Array.isArray(state.user?.permissions) ? state.user.permissions : [];
    const roles = Array.isArray(state.user?.roles) ? state.user.roles : [];
    return roles.includes('super_admin') || permissions.includes('manage_settings') || permissions.includes('cms.content.manage') || permissions.includes(permission);
  };
  const cmsMediaTypeLabel = (t) => ({ image: 'صورة', document: 'ملف', video: 'فيديو', other: 'أخرى' }[t] || t || '—');
  const cmsFormatBytes = (bytes) => { const n = Number(bytes || 0); if (!n) return '0 بايت'; const units = ['بايت', 'كيلوبايت', 'ميجابايت', 'جيجابايت']; const i = Math.min(units.length - 1, Math.floor(Math.log(n) / Math.log(1024))); return `${(n / Math.pow(1024, i)).toFixed(i ? 1 : 0)} ${units[i]}`; };
  const cmsSubNav = (active, base = 'cms.php') => {
    const tabs = [['pages', 'الصفحات'], ['content', 'المحتوى الديناميكي'], ['media', 'مكتبة الوسائط'], ['menus', 'القوائم والروابط'], ['branches', 'فروع الاتصال'], ['redirects', 'إعادة التوجيه'], ['cms-settings', 'إعدادات المحتوى'], ['design', 'تحرير تصميم الموقع بالكامل']];
    return `<nav class="cms-subnav">${tabs.map(([key, label]) => `<a class="cms-subnav-tab ${active === key ? 'active' : ''}" href="${key === 'design' ? 'design.php' : `${base}?section=${key}`}">${label}</a>`).join('')}</nav>`;
  };

  // صفحة «إدارة المحتوى» المستقلة: تُنسّق أقسام CMS الستة وتقرأ القسم من ?section=.
  async function dashboardCms(host) {
    const sections = ['pages', 'content', 'media', 'menus', 'branches', 'redirects', 'cms-settings'];
    const requested = (new URLSearchParams(location.search).get('section') || 'pages').trim();
    const section = sections.includes(requested) ? requested : 'pages';
    host.innerHTML = empty('يتم تحميل قسم إدارة المحتوى…');
    try {
      if (section === 'pages') return renderPublicPageSettings(host, cmsSubNav('pages'));
      if (section === 'content') return renderCmsContentSection(host, '');
      if (section === 'media') return renderCmsMediaSection(host, '');
      if (section === 'menus') return renderCmsMenusSection(host, '');
      if (section === 'branches') return renderCmsBranchesSection(host, '');
      if (section === 'redirects') return renderCmsRedirectsSection(host, '');
      return renderCmsContentSettingsSection(host, '');
    } catch (error) {
      host.innerHTML = empty(error.message);
      showToast(error.message, 'error');
    }
  };

  async function renderCmsContentSection(host, navigation) {
    let trash = new URLSearchParams(location.search).get('trash') === '1';
    let response = await api(`admin/cms/content?trash=${trash ? '1' : '0'}&page_size=50`);
    let items = response.items || [];
    const types = response.types || [];
    const statuses = response.statuses || {};
    const typeLabel = (type) => types.find((item) => item.value === type)?.label || type;
    const statusLabel = (status) => statuses[status] || status;
    const render = () => {
      const typeFilter = $('#cms-content-type', host)?.value || '';
      const statusFilter = $('#cms-content-status', host)?.value || '';
      const query = ($('#cms-content-search', host)?.value || '').trim().toLowerCase();
      const filtered = items.filter((item) => (!typeFilter || item.content_type === typeFilter) && (!statusFilter || item.status === statusFilter) && (!query || `${item.title} ${item.slug} ${item.excerpt || ''}`.toLowerCase().includes(query)));
      const cards = filtered.map((item) => {
        const transition = { draft: ['review', 'إرسال للمراجعة', 'cms.content.submit'], review: ['approved', 'اعتماد', 'cms.content.approve'], approved: ['published', 'نشر', 'cms.content.publish'], published: ['archived', 'أرشفة', 'cms.content.publish'], archived: ['draft', 'إعادة للمسودات', 'cms.content.edit'] }[item.status];
        const actions = trash
          ? (canCmsPermission('cms.content.delete') ? `<button class="btn btn-outline btn-sm" data-content-restore="${item.id}">استعادة</button>` : '')
          : [
              canCmsPermission('cms.content.edit') ? `<button class="btn btn-outline btn-sm" data-content-edit="${item.id}"><i class="bi bi-pencil"></i> تحرير</button>` : '',
              canCmsPermission('cms.view') ? `<button class="btn btn-outline btn-sm" data-content-versions="${item.id}"><i class="bi bi-clock-history"></i> الإصدارات</button>` : '',
              transition && canCmsPermission(transition[2]) ? `<button class="btn ${transition[0] === 'published' ? 'btn-primary' : 'btn-outline'} btn-sm" data-content-next="${item.id}" data-content-status="${transition[0]}">${transition[1]}</button>` : '',
              canCmsPermission('cms.content.delete') ? `<button class="btn btn-danger-outline btn-sm" data-content-delete="${item.id}"><i class="bi bi-trash"></i></button>` : '',
            ].filter(Boolean).join('');
        return `<article class="panel cms-content-card" data-content-id="${item.id}">
        <div class="panel-head"><div><span class="cms-content-type">${esc(typeLabel(item.content_type))}</span><h3>${esc(item.title)}</h3><small class="muted" dir="ltr">/${esc(item.slug)} · ${esc(item.language_code)}</small></div><span class="status ${item.status === 'published' ? 'active' : ''}">${esc(statusLabel(item.status))}</span></div>
        <div class="panel-body"><p class="muted">${esc(item.excerpt || item.content?.body || 'لا يوجد وصف مختصر.')}</p>${actions ? `<div class="cms-content-actions">${actions}</div>` : ''}</div>
      </article>`;
      }).join('') || `<section class="panel"><div class="panel-body">${empty('لا توجد عناصر محتوى بهذه الفلاتر.')}</div></section>`;
      const grid = $('#cms-content-grid', host); if (grid) grid.innerHTML = cards;
      $$('[data-content-edit]', host).forEach((button) => button.addEventListener('click', () => openCmsContentEditor(items.find((item) => String(item.id) === button.dataset.contentEdit))));
      $$('[data-content-next]', host).forEach((button) => button.addEventListener('click', async () => { try { await api(`admin/cms/content/${button.dataset.contentNext}/status`, { method: 'PUT', body: JSON.stringify({ status: button.dataset.contentStatus }) }); showToast('تم تحديث سير نشر المحتوى.', 'success'); response = await api(`admin/cms/content?trash=${trash ? '1' : '0'}&page_size=50`); items = response.items || []; render(); } catch (error) { showToast(error.message, 'error'); } }));
      $$('[data-content-delete]', host).forEach((button) => button.addEventListener('click', async () => { if (!confirm('نقل هذا المحتوى إلى سلة المحذوفات؟')) return; try { await api(`admin/cms/content/${button.dataset.contentDelete}`, { method: 'DELETE' }); showToast('تم نقل المحتوى إلى سلة المحذوفات.', 'success'); response = await api(`admin/cms/content?trash=${trash ? '1' : '0'}&page_size=50`); items = response.items || []; render(); } catch (error) { showToast(error.message, 'error'); } }));
      $$('[data-content-restore]', host).forEach((button) => button.addEventListener('click', async () => { try { await api(`admin/cms/content/${button.dataset.contentRestore}/restore`, { method: 'POST', body: '{}' }); showToast('تمت استعادة المحتوى.', 'success'); response = await api(`admin/cms/content?trash=1&page_size=50`); items = response.items || []; render(); } catch (error) { showToast(error.message, 'error'); } }));
      $$('[data-content-versions]', host).forEach((button) => button.addEventListener('click', async () => { try { const result = await api(`admin/cms/content/${button.dataset.contentVersions}/versions`); const versions = result.items || []; modal(`<h3>إصدارات المحتوى</h3><div class="cms-versions-list">${versions.length ? versions.map((v) => `<div class="cms-version-row"><div><strong>${esc(statusLabel(v.status))}</strong><small>${esc(v.note || 'نسخة محفوظة')} · ${esc(v.created_at || '')}</small></div><button class="btn btn-outline btn-sm" type="button" data-content-version-restore="${v.id}">استعادة كمسودة</button></div>`).join('') : empty('لا توجد إصدارات محفوظة بعد.')}</div>`, 'cms-content-versions-dialog'); $$('[data-content-version-restore]').forEach((restoreButton) => restoreButton.addEventListener('click', async () => { try { await api(`admin/cms/content/versions/${restoreButton.dataset.contentVersionRestore}/restore`, { method: 'POST', body: '{}' }); closeModal(); showToast('تمت استعادة الإصدار كمسودة.', 'success'); response = await api(`admin/cms/content?trash=0&page_size=50`); items = response.items || []; render(); } catch (error) { showToast(error.message, 'error'); } })); } catch (error) { showToast(error.message, 'error'); } }));
    };
    const options = types.map((item) => `<option value="${esc(item.value)}">${esc(item.label)}</option>`).join('');
    host.innerHTML = `${dashTitle(trash ? 'سلة محذوفات المحتوى' : 'المحتوى الديناميكي', 'أدر المقالات والوجهات والعروض والأسئلة والآراء والإعلانات من سجل موحّد مع سير نشر واضح.')}${cmsSubNav('content')}<section class="panel cms-content-toolbar"><div class="panel-body form-grid"><div class="field"><label>نوع المحتوى</label><select id="cms-content-type"><option value="">كل الأنواع</option>${options}</select></div><div class="field"><label>الحالة</label><select id="cms-content-status" ${trash ? 'disabled' : ''}><option value="">كل الحالات</option>${Object.entries(statuses).map(([value, label]) => `<option value="${esc(value)}">${esc(label)}</option>`).join('')}</select></div><div class="field"><label>بحث</label><input id="cms-content-search" type="search" placeholder="العنوان أو الرابط المختصر"></div><div class="field cms-toolbar-action">${trash ? '<a class="btn btn-outline" href="cms.php?section=content">المحتوى النشط</a>' : '<a class="btn btn-outline" href="cms.php?section=content&trash=1">سلة المحذوفات</a>'}${!trash && canCmsPermission('cms.content.create') ? '<button class="btn btn-primary" id="cms-content-add"><i class="bi bi-plus-lg"></i> إضافة محتوى</button>' : ''}</div></div></section><div class="cms-content-grid" id="cms-content-grid"></div>`;
    ['#cms-content-type', '#cms-content-status', '#cms-content-search'].forEach((selector) => $(selector, host)?.addEventListener('input', render));
    $('#cms-content-add', host)?.addEventListener('click', () => openCmsContentEditor(null));
    render();

    function openCmsContentEditor(item) {
      const content = item?.content || {};
      const layer = modal(`<h3>${item ? 'تحرير المحتوى' : 'إضافة محتوى جديد'}</h3><form id="cms-content-form" class="form-grid"><div class="field"><label>نوع المحتوى</label><select name="content_type" required>${types.map((type) => `<option value="${esc(type.value)}" ${item?.content_type === type.value ? 'selected' : ''}>${esc(type.label)}</option>`).join('')}</select></div><div class="field"><label>اللغة</label><input name="language_code" value="${esc(item?.language_code || 'ar')}" maxlength="12" required></div><div class="field"><label>الرابط المختصر (إنجليزي)</label><input name="slug" dir="ltr" value="${esc(item?.slug || '')}" placeholder="summer-offer" required></div><div class="field"><label>العنوان</label><input name="title" value="${esc(item?.title || '')}" required maxlength="255"></div><div class="field wide"><label>الوصف المختصر</label><textarea name="excerpt" rows="2">${esc(item?.excerpt || '')}</textarea></div><div class="field wide"><label>المحتوى / الوصف التفصيلي</label><textarea name="body" rows="7" placeholder="يمكن كتابة نص آمن هنا...">${esc(content.body || '')}</textarea></div><div class="field"><label>رابط الصورة</label><input name="image_url" dir="ltr" value="${esc(content.image_url || item?.og_image || '')}"></div><div class="field"><label>رابط الإجراء</label><input name="cta_url" dir="ltr" value="${esc(content.cta_url || '')}"></div><div class="field"><label>SEO Title</label><input name="seo_title" value="${esc(item?.seo_title || '')}"></div><div class="field"><label>SEO Description</label><input name="seo_description" value="${esc(item?.seo_description || '')}"></div><div class="field"><label>تاريخ البداية</label><input name="starts_at" type="datetime-local" value="${esc((item?.starts_at || '').replace(' ', 'T'))}"></div><div class="field"><label>تاريخ النهاية</label><input name="ends_at" type="datetime-local" value="${esc((item?.ends_at || '').replace(' ', 'T'))}"></div><div class="field wide"><small class="muted">الحالة الحالية: ${esc(statusLabel(item?.status || 'draft'))}. يبدأ كل محتوى كمسودة ثم يُرسل للمراجعة ويُعتمد قبل النشر.</small></div><div class="modal-actions wide"><button class="btn btn-primary" type="submit">حفظ المسودة</button><button class="btn btn-outline" type="button" data-modal-close>إلغاء</button></div></form>`, 'cms-section-settings-dialog');
      $('#cms-content-form', layer)?.addEventListener('submit', async (event) => { event.preventDefault(); const form = event.currentTarget; const data = Object.fromEntries(new FormData(form)); const payload = { content_type: data.content_type, language_code: data.language_code, slug: data.slug, title: data.title, excerpt: data.excerpt, content: { body: data.body, image_url: data.image_url, cta_url: data.cta_url }, seo_title: data.seo_title, seo_description: data.seo_description, starts_at: data.starts_at, ends_at: data.ends_at, status: item?.status || 'draft' }; try { await api(item ? `admin/cms/content/${item.id}` : 'admin/cms/content', { method: item ? 'PUT' : 'POST', body: JSON.stringify(payload) }); closeModal(); showToast('تم حفظ محتوى CMS.', 'success'); response = await api('admin/cms/content'); items = response.items || []; render(); } catch (error) { showToast(error.message, 'error'); } });
    }
  }

  async function renderCmsMediaSection(host, navigation) {
    const { items: folders } = await api('admin/cms/media/folders');
    let files = [];
    let pagination = { page: 1, page_size: 50, total: 0, pages: 1 };
    let search = '';
    let folderFilter = '';
    let page = 1;

    const folderName = (id) => folders.find((f) => String(f.id) === String(id))?.name_ar || '';
    const renderGrid = () => {
      const grid = $('#cms-media-grid', host);
      if (!grid) return;
      grid.innerHTML = files.length ? files.map((f) => {
        const url = cmsAssetUrl(f.path);
        const isImage = String(f.mime_type || '').startsWith('image/');
        const preview = isImage ? `<img src="${url}" alt="${esc(f.alt_text_ar || f.title_ar || '')}" loading="lazy">` : `<span class="cms-media-fileicon"><i class="bi ${String(f.mime_type || '').includes('pdf') ? 'bi-file-earmark-pdf' : (String(f.mime_type || '').startsWith('video/') ? 'bi-file-earmark-play' : 'bi-file-earmark')}"></i></span>`;
        return `<figure class="cms-media-card" data-media-id="${f.id}"><div class="cms-media-thumb">${preview}</div><figcaption><b title="${esc(f.title_ar || f.original_name)}">${esc(f.title_ar || f.original_name)}</b><span class="muted">${cmsMediaTypeLabel(f.media_type)} · ${cmsFormatBytes(f.file_size)}${f.width ? ` · ${f.width}×${f.height}` : ''}${f.folder_id ? ` · ${esc(folderName(f.folder_id))}` : ''}</span><div class="cms-media-actions"><button class="btn btn-outline btn-sm" type="button" data-media-copy="${esc(url)}"><i class="bi bi-link-45deg"></i> نسخ الرابط</button><button class="btn btn-outline btn-sm" type="button" data-media-usage="${f.id}">مواضع الاستخدام</button><button class="btn btn-outline btn-sm" type="button" data-media-edit="${f.id}"><i class="bi bi-pencil"></i></button><button class="btn btn-danger-outline btn-sm" type="button" data-media-delete="${f.id}"><i class="bi bi-trash"></i></button></div></figcaption></figure>`;
      }).join('') : empty(pagination.total ? 'لا توجد ملفات في هذه الصفحة.' : 'لا توجد ملفات مطابقة.');
      const pager = $('#cms-media-pagination', host);
      if (pager) {
        pager.innerHTML = `<div class="cms-toolbar"><span class="muted">${pagination.total ? `النتائج: ${pagination.total} · الصفحة ${pagination.page} من ${pagination.pages}` : 'لا توجد نتائج'}</span><button class="btn btn-outline btn-sm" type="button" data-media-page="prev" ${pagination.page <= 1 ? 'disabled' : ''}>السابق</button><button class="btn btn-outline btn-sm" type="button" data-media-page="next" ${pagination.page >= pagination.pages ? 'disabled' : ''}>التالي</button></div>`;
        $$('[data-media-page]', pager).forEach((button) => button.addEventListener('click', async () => {
          page += button.dataset.mediaPage === 'next' ? 1 : -1;
          await loadFiles();
        }));
      }
      $$('[data-media-copy]', grid).forEach((btn) => btn.addEventListener('click', async () => { try { await navigator.clipboard.writeText(btn.dataset.mediaCopy); showToast('تم نسخ رابط الملف.', 'success'); } catch { showToast('تعذر النسخ، انسخ الرابط يدوياً: ' + btn.dataset.mediaCopy, 'info'); } }));
      $$('[data-media-usage]', grid).forEach((btn) => btn.addEventListener('click', async () => {
        try {
          const result = await api(`admin/cms/media/${btn.dataset.mediaUsage}/usage`);
          const usages = Array.isArray(result.usages) ? result.usages : [];
          const list = usages.length ? `<ul class="cms-media-usage-list">${usages.map((usage) => `<li><strong>${esc(usage.source)}</strong><span>${esc(usage.label || `سجل رقم ${usage.id}`)}</span></li>`).join('')}</ul>` : empty('لم يُعثر على استخدام حالي لهذا الملف في سجلات CMS أو إصداراته.');
          modal(`<h3>مواضع استخدام الملف</h3><p class="muted">${esc(result.media?.title_ar || result.media?.original_name || '')}</p>${list}`, 'cms-section-settings-dialog');
        } catch (error) { showToast(error.message, 'error'); }
      }));
      $$('[data-media-edit]', grid).forEach((btn) => btn.addEventListener('click', () => openMediaEdit(files.find((f) => String(f.id) === btn.dataset.mediaEdit))));
      $$('[data-media-delete]', grid).forEach((btn) => btn.addEventListener('click', async () => {
        const file = files.find((f) => String(f.id) === btn.dataset.mediaDelete);
        if (!file || !await confirmDialog('سيُحذف الملف نهائياً إذا لم يكن مستخدمًا في محتوى CMS. ستُرفض العملية تلقائيًا عند وجود مراجع. هل تريد المتابعة؟')) return;
        try { await api(`admin/cms/media/${file.id}`, { method: 'DELETE' }); showToast('تم حذف الملف.', 'success'); await renderCmsMediaSection(host, navigation); } catch (e) { showToast(e.message, 'error'); }
      }));
    };

    const loadFiles = async () => {
      const params = new URLSearchParams({ page: String(page), page_size: '50' });
      if (search.trim()) params.set('search', search.trim());
      if (folderFilter) params.set('folder_id', folderFilter);
      const result = await api(`admin/cms/media?${params.toString()}`);
      files = Array.isArray(result.items) ? result.items : [];
      pagination = result.pagination || { page, page_size: 50, total: files.length, pages: 1 };
      renderGrid();
    };

    const openMediaEdit = (file) => {
      if (!file) return;
      const layer = modal(`<h3>تعديل بيانات الملف</h3><form id="cms-media-edit-form" class="form-grid"><div class="field wide"><label>العنوان</label><input name="title_ar" value="${esc(file.title_ar || '')}"></div><div class="field wide"><label>النص البديل (Alt)</label><input name="alt_text_ar" value="${esc(file.alt_text_ar || '')}"></div><div class="field"><label>المجلد</label><select name="folder_id"><option value="">بدون مجلد</option>${folders.map((fo) => `<option value="${fo.id}" ${String(file.folder_id) === String(fo.id) ? 'selected' : ''}>${esc(fo.name_ar)}</option>`).join('')}</select></div><div class="modal-actions wide"><button class="btn btn-primary" type="submit">حفظ</button><button class="btn btn-outline" type="button" data-modal-close>إلغاء</button></div></form>`, 'cms-section-settings-dialog');
      $('[data-modal-close]', layer)?.addEventListener('click', closeModal);
      $('#cms-media-edit-form', layer)?.addEventListener('submit', async (e) => {
        e.preventDefault();
        try { await api(`admin/cms/media/${file.id}`, { method: 'PUT', body: JSON.stringify(Object.fromEntries(new FormData(e.currentTarget))) }); closeModal(); showToast('تم تحديث بيانات الملف.', 'success'); await renderCmsMediaSection(host, navigation); } catch (err) { showToast(err.message, 'error'); }
      });
    };

    host.innerHTML = `${dashTitle('مكتبة الوسائط', 'ارفع الصور والملفات، نظّمها في مجلدات، وانسخ روابطها لاستخدامها في الصفحات.')}${navigation}${cmsSubNav('media')}
      <section class="panel">
        <div class="panel-head"><div><h3>ملفات المكتبة</h3><span class="muted">الملفات المسموحة: صور (JPG/PNG/WEBP/GIF)، PDF، فيديو (MP4/WEBM).</span></div>
          <div class="cms-toolbar">
            <label class="cms-upload-btn btn btn-primary btn-sm"><i class="bi bi-cloud-upload"></i> رفع ملف<input type="file" id="cms-media-upload" hidden accept="image/*,application/pdf,video/mp4,video/webm"></label>
            <button class="btn btn-outline btn-sm" type="button" data-folder-add><i class="bi bi-folder-plus"></i> مجلد جديد</button>
          </div>
        </div>
        <div class="panel-body">
          <div class="cms-media-filters">
            <input type="search" id="cms-media-search" placeholder="ابحث بالاسم أو العنوان...">
            <select id="cms-media-folder"><option value="">كل المجلدات</option>${folders.map((f) => `<option value="${f.id}">${esc(f.name_ar)} (${esc(f.files_count || 0)})</option>`).join('')}</select>
          </div>
          <div class="cms-media-grid" id="cms-media-grid"></div>
          <div id="cms-media-pagination" aria-live="polite"></div>
        </div>
      </section>`;

    await loadFiles();
    let searchTimer;
    $('#cms-media-search', host)?.addEventListener('input', (e) => {
      search = e.target.value;
      page = 1;
      clearTimeout(searchTimer);
      searchTimer = setTimeout(() => loadFiles().catch((err) => showToast(err.message, 'error')), 250);
    });
    $('#cms-media-folder', host)?.addEventListener('change', (e) => {
      folderFilter = e.target.value;
      page = 1;
      loadFiles().catch((err) => showToast(err.message, 'error'));
    });
    $('#cms-media-upload', host)?.addEventListener('change', async (e) => {
      const file = e.target.files?.[0];
      if (!file) return;
      try {
        const form = new FormData();
        form.append('file', file);
        if (folderFilter) form.append('folder_id', folderFilter);
        const response = await fetch(routeUrl('admin/cms/media'), { method: 'POST', credentials: 'same-origin', headers: { Accept: 'application/json', ...csrfHeaders() }, body: form });
        const payload = await response.json().catch(() => null);
        if (payload?.data?.csrf_token) state.csrf = payload.data.csrf_token;
        if (!response.ok || !payload?.success) throw new Error(payload?.message || 'تعذر رفع الملف.');
        showToast('تم رفع الملف بنجاح.', 'success');
        await renderCmsMediaSection(host, navigation);
      } catch (err) { showToast(err.message, 'error'); e.target.value = ''; }
    });
    $('[data-folder-add]', host)?.addEventListener('click', () => {
      const layer = modal(`<h3>مجلد جديد</h3><form id="cms-folder-form" class="form-grid"><div class="field wide"><label>اسم المجلد</label><input name="name_ar" required maxlength="180"></div><div class="modal-actions wide"><button class="btn btn-primary" type="submit">إنشاء المجلد</button><button class="btn btn-outline" type="button" data-modal-close>إلغاء</button></div></form>`, 'cms-section-settings-dialog');
      $('[data-modal-close]', layer)?.addEventListener('click', closeModal);
      $('#cms-folder-form', layer)?.addEventListener('submit', async (e) => {
        e.preventDefault();
        try { await api('admin/cms/media/folders', { method: 'POST', body: JSON.stringify(Object.fromEntries(new FormData(e.currentTarget))) }); closeModal(); showToast('تم إنشاء المجلد.', 'success'); await renderCmsMediaSection(host, navigation); } catch (err) { showToast(err.message, 'error'); }
      });
    });
  }

  async function renderCmsMenusSection(host, navigation) {
    const { items, pages } = await api('admin/cms/menus');
    const pageMap = new Map((Array.isArray(pages) ? pages : []).map((p) => [String(p.id), p]));
    const staticPagePaths = { home: 'customer.php', about: 'about.php', contact: 'contact.php', privacy: 'privacy.php', developers: 'developers.php' };
    const menuDestination = (m) => {
      if (m.page_id) {
        const page = pageMap.get(String(m.page_id));
        if (!page) return { text: `#${m.page_id}`, missing: true };
        return { text: `/${staticPagePaths[page.slug] || `page.php?slug=${page.slug}`}`, missing: false };
      }
      return { text: String(m.url || ''), missing: false };
    };
    const render = () => {
      const panels = CMS_LOCATIONS.map(([loc, label]) => {
        const list = items.filter((m) => m.location === loc).sort((a, b) => Number(a.sort_order) - Number(b.sort_order) || Number(a.id) - Number(b.id));
        const rows = list.length ? list.map((m, i) => {
          const dest = menuDestination(m);
          const destination = dest.text
            ? `<span dir="ltr" class="muted">${esc(dest.text)}</span>${m.target === '_blank' ? ' <i class="bi bi-box-arrow-up-right" title="يفتح في نافذة جديدة"></i>' : ''}${dest.missing ? ' <span class="status inactive">صفحة غير منشورة</span>' : ''}`
            : '<span class="muted">—</span>';
          return `<tr><td>${i + 1}</td><td><strong>${esc(m.title_ar)}</strong>${m.icon ? ` <i class="bi ${esc(m.icon)}"></i>` : ''}</td><td>${destination}</td><td>${Number(m.is_active) === 1 ? '<span class="status active">ظاهر</span>' : '<span class="status inactive">مخفي</span>'}</td><td><div class="table-actions"><button class="btn btn-outline btn-sm" type="button" data-menu-move="${m.id}" data-dir="-1" ${i === 0 ? 'disabled' : ''}><i class="bi bi-arrow-up"></i></button><button class="btn btn-outline btn-sm" type="button" data-menu-move="${m.id}" data-dir="1" ${i === list.length - 1 ? 'disabled' : ''}><i class="bi bi-arrow-down"></i></button><button class="btn btn-outline btn-sm" type="button" data-menu-edit="${m.id}"><i class="bi bi-pencil"></i></button><button class="btn btn-danger-outline btn-sm" type="button" data-menu-delete="${m.id}"><i class="bi bi-trash"></i></button></div></td></tr>`;
        }).join('') : `<tr><td colspan="5">${empty('لا توجد عناصر في هذا الموقع.')}</td></tr>`;
        return `<section class="panel"><div class="panel-head"><h3>${label}</h3><button class="btn btn-primary btn-sm" type="button" data-menu-add="${loc}"><i class="bi bi-plus-lg"></i> إضافة رابط</button></div><div class="panel-body"><div class="table-scroll"><table class="data-table"><thead><tr><th>#</th><th>العنوان</th><th>الوجهة</th><th>الحالة</th><th>الإجراءات</th></tr></thead><tbody>${rows}</tbody></table></div></div></section>`;
      }).join('');

      return panels;
    };

    host.innerHTML = `${dashTitle('القوائم والروابط', 'أدر روابط القائمة الرئيسية والتذييل وقوائم الخدمات والتواصل.')}${navigation}${cmsSubNav('menus')}<div class="cms-menu-groups">${render()}</div>`;

    $$('[data-menu-add]', host).forEach((btn) => btn.addEventListener('click', () => {
      const loc = btn.dataset.menuAdd;
      const layer = modal(`<h3>إضافة عنصر قائمة</h3><form id="cms-menu-form" class="form-grid"><div class="field"><label>العنوان الظاهر</label><input name="title_ar" required maxlength="100"></div><input type="hidden" name="location" value="${loc}"><div class="field"><label>صفحة مرتبطة (اختياري)</label><select name="page_id"><option value="">بدون</option>${Array.from(pageMap.values()).map((p) => `<option value="${p.id}">${esc(p.title_ar)} (/${esc(p.slug)})</option>`).join('')}</select></div><div class="field"><label>أو رابط مخصص</label><input name="url" dir="ltr" placeholder="https://... أو #قسم"></div><div class="field"><label>أيقونة Bootstrap (اختياري)</label><input name="icon" placeholder="bi-link-45deg"></div><div class="field"><label>طريقة الفتح</label><select name="target"><option value="_self">نفس النافذة</option><option value="_blank">نافذة جديدة</option></select></div><div class="field"><label>الترتيب</label><input name="sort_order" type="number" value="${items.filter((m) => m.location === loc).length}"></div><div class="field"><label>الحالة</label><select name="is_active"><option value="1">ظاهر</option><option value="0">مخفي</option></select></div><div class="modal-actions wide"><button class="btn btn-primary" type="submit">إضافة العنصر</button><button class="btn btn-outline" type="button" data-modal-close>إلغاء</button></div></form>`, 'cms-section-settings-dialog');
      $('[data-modal-close]', layer)?.addEventListener('click', closeModal);
      $('#cms-menu-form', layer)?.addEventListener('submit', async (e) => {
        e.preventDefault();
        const body = Object.fromEntries(new FormData(e.currentTarget));
        body.is_active = body.is_active === '1' ? 1 : 0;
        if (!body.page_id) delete body.page_id;
        try { await api('admin/cms/menus', { method: 'POST', body: JSON.stringify(body) }); closeModal(); showToast('تم إضافة عنصر القائمة.', 'success'); await renderCmsMenusSection(host, navigation); } catch (err) { showToast(err.message, 'error'); }
      });
    }));

    $$('[data-menu-edit]', host).forEach((btn) => btn.addEventListener('click', () => {
      const menu = items.find((m) => String(m.id) === btn.dataset.menuEdit);
      openMenuEditor(menu, menu?.location);
    }));
    function openMenuEditor(menu, loc) {
      const layer = modal(`<h3>تعديل عنصر القائمة</h3><form id="cms-menu-edit-form" class="form-grid"><div class="field"><label>العنوان الظاهر</label><input name="title_ar" required maxlength="100" value="${esc(menu?.title_ar || '')}"></div><div class="field"><label>الموقع</label><select name="location">${CMS_LOCATIONS.map(([v, l]) => `<option value="${v}" ${menu?.location === v ? 'selected' : ''}>${l}</option>`).join('')}</select></div><div class="field"><label>صفحة مرتبطة (اختياري)</label><select name="page_id"><option value="">بدون</option>${Array.from(pageMap.values()).map((p) => `<option value="${p.id}" ${String(menu?.page_id) === String(p.id) ? 'selected' : ''}>${esc(p.title_ar)} (/${esc(p.slug)})</option>`).join('')}</select></div><div class="field"><label>أو رابط مخصص</label><input name="url" dir="ltr" value="${esc(menu?.url || '')}"></div><div class="field"><label>أيقونة Bootstrap (اختياري)</label><input name="icon" value="${esc(menu?.icon || '')}"></div><div class="field"><label>طريقة الفتح</label><select name="target"><option value="_self" ${menu?.target !== '_blank' ? 'selected' : ''}>نفس النافذة</option><option value="_blank" ${menu?.target === '_blank' ? 'selected' : ''}>نافذة جديدة</option></select></div><div class="field"><label>الترتيب</label><input name="sort_order" type="number" value="${esc(menu?.sort_order ?? 0)}"></div><div class="field"><label>الحالة</label><select name="is_active"><option value="1" ${Number(menu?.is_active) === 1 ? 'selected' : ''}>ظاهر</option><option value="0" ${Number(menu?.is_active) !== 1 ? 'selected' : ''}>مخفي</option></select></div><div class="modal-actions wide"><button class="btn btn-primary" type="submit">حفظ التعديلات</button><button class="btn btn-outline" type="button" data-modal-close>إلغاء</button></div></form>`, 'cms-section-settings-dialog');
      $('[data-modal-close]', layer)?.addEventListener('click', closeModal);
      $('#cms-menu-edit-form', layer)?.addEventListener('submit', async (e) => {
        e.preventDefault();
        const body = Object.fromEntries(new FormData(e.currentTarget));
        body.is_active = body.is_active === '1' ? 1 : 0;
        if (!body.page_id) delete body.page_id;
        try { await api(`admin/cms/menus/${menu.id}`, { method: 'PUT', body: JSON.stringify(body) }); closeModal(); showToast('تم حفظ التعديلات.', 'success'); await renderCmsMenusSection(host, navigation); } catch (err) { showToast(err.message, 'error'); }
      });
    }
    $$('[data-menu-delete]', host).forEach((btn) => btn.addEventListener('click', async () => {
      if (!await confirmDialog('سيتم حذف هذا الرابط من القائمة. متابعة؟')) return;
      try { await api(`admin/cms/menus/${btn.dataset.menuDelete}`, { method: 'DELETE' }); showToast('تم حذف الرابط.', 'success'); await renderCmsMenusSection(host, navigation); } catch (e) { showToast(e.message, 'error'); }
    }));
    $$('[data-menu-move]', host).forEach((btn) => btn.addEventListener('click', async () => {
      const id = btn.dataset.menuMove;
      const dir = Number(btn.dataset.dir);
      const current = items.find((m) => String(m.id) === id);
      if (!current) return;
      const list = items.filter((m) => m.location === current.location).sort((a, b) => Number(a.sort_order) - Number(b.sort_order) || Number(a.id) - Number(b.id));
      const idx = list.findIndex((m) => String(m.id) === id);
      const swap = idx + dir;
      if (swap < 0 || swap >= list.length) return;
      [list[idx], list[swap]] = [list[swap], list[idx]];
      try { await api('admin/cms/menus/reorder', { method: 'POST', body: JSON.stringify({ order: list.map((m) => m.id) }) }); showToast('تم تحديث الترتيب.', 'success'); await renderCmsMenusSection(host, navigation); } catch (e) { showToast(e.message, 'error'); }
    }));
  }

  async function renderCmsBranchesSection(host, navigation) {
    const { items } = await api('admin/cms/branches');
    const openEditor = (branch = null) => {
      const b = branch || {};
      const layer = modal(`<h3>${branch ? 'تعديل الفرع' : 'إضافة فرع جديد'}</h3><form id="cms-branch-form" class="form-grid"><div class="field wide"><label>اسم الفرع</label><input name="name_ar" required maxlength="180" value="${esc(b.name_ar || '')}"></div><div class="field wide"><label>العنوان</label><input name="address_ar" maxlength="500" value="${esc(b.address_ar || '')}"></div><div class="field"><label>الهاتف</label><input name="phone" dir="ltr" value="${esc(b.phone || '')}"></div><div class="field"><label>واتساب</label><input name="whatsapp" dir="ltr" value="${esc(b.whatsapp || '')}"></div><div class="field"><label>البريد الإلكتروني</label><input name="email" type="email" dir="ltr" value="${esc(b.email || '')}"></div><div class="field"><label>ساعات العمل</label><input name="hours_ar" value="${esc(b.hours_ar || '')}"></div><div class="field wide"><label>رابط الخريطة (iframe src)</label><input name="map_url" dir="ltr" value="${esc(b.map_url || '')}"></div><div class="field"><label>خط العرض (Latitude)</label><input name="latitude" dir="ltr" value="${esc(b.latitude || '')}"></div><div class="field"><label>خط الطول (Longitude)</label><input name="longitude" dir="ltr" value="${esc(b.longitude || '')}"></div><div class="field"><label>الترتيب</label><input name="sort_order" type="number" value="${esc(b.sort_order ?? 0)}"></div><div class="field"><label>الحالة</label><select name="status"><option value="active" ${(b.status || 'active') === 'active' ? 'selected' : ''}>نشط</option><option value="inactive" ${b.status === 'inactive' ? 'selected' : ''}>موقوف</option></select></div><div class="modal-actions wide"><button class="btn btn-primary" type="submit">${branch ? 'حفظ التعديلات' : 'إضافة الفرع'}</button><button class="btn btn-outline" type="button" data-modal-close>إلغاء</button></div></form>`, 'cms-section-settings-dialog');
      $('[data-modal-close]', layer)?.addEventListener('click', closeModal);
      $('#cms-branch-form', layer)?.addEventListener('submit', async (e) => {
        e.preventDefault();
        try { await api(branch ? `admin/cms/branches/${branch.id}` : 'admin/cms/branches', { method: branch ? 'PUT' : 'POST', body: JSON.stringify(Object.fromEntries(new FormData(e.currentTarget))) }); closeModal(); showToast('تم حفظ الفرع.', 'success'); await renderCmsBranchesSection(host, navigation); } catch (err) { showToast(err.message, 'error'); }
      });
    };
    const rows = items.length ? items.map((b) => `<tr><td><strong>${esc(b.name_ar)}</strong></td><td>${esc(b.address_ar || '—')}</td><td dir="ltr">${esc(b.phone || '—')}</td><td dir="ltr">${esc(b.whatsapp || '—')}</td><td dir="ltr">${esc(b.email || '—')}</td><td>${esc(b.sort_order)}</td><td>${b.status === 'active' ? '<span class="status active">نشط</span>' : '<span class="status inactive">موقوف</span>'}</td><td><div class="table-actions"><button class="btn btn-outline btn-sm" type="button" data-branch-edit="${b.id}"><i class="bi bi-pencil"></i></button><button class="btn btn-danger-outline btn-sm" type="button" data-branch-delete="${b.id}"><i class="bi bi-trash"></i></button></div></td></tr>`).join('') : `<tr><td colspan="8">${empty('لا توجد فروع بعد. أضف أول فرع.')}</td></tr>`;
    host.innerHTML = `${dashTitle('فروع الاتصال', 'أضف أكثر من فرع مع العناوين ووسائل الاتصال وساعات العمل.')}${navigation}${cmsSubNav('branches')}<section class="panel"><div class="panel-head"><div><h3>الفروع</h3><span class="muted">تظهر الفروع النشطة في صفحة اتصل بنا.</span></div><button class="btn btn-primary" type="button" id="cms-branch-add"><i class="bi bi-plus-lg"></i> إضافة فرع</button></div><div class="panel-body"><div class="table-scroll"><table class="data-table"><thead><tr><th>الفرع</th><th>العنوان</th><th>الهاتف</th><th>واتساب</th><th>البريد</th><th>الترتيب</th><th>الحالة</th><th>الإجراءات</th></tr></thead><tbody>${rows}</tbody></table></div></div></section>`;
    $('#cms-branch-add', host)?.addEventListener('click', () => openEditor());
    $$('[data-branch-edit]', host).forEach((btn) => btn.addEventListener('click', () => openEditor(items.find((b) => String(b.id) === btn.dataset.branchEdit))));
    $$('[data-branch-delete]', host).forEach((btn) => btn.addEventListener('click', async () => {
      if (!await confirmDialog('سيتم حذف الفرع نهائياً. متابعة؟')) return;
      try { await api(`admin/cms/branches/${btn.dataset.branchDelete}`, { method: 'DELETE' }); showToast('تم حذف الفرع.', 'success'); await renderCmsBranchesSection(host, navigation); } catch (e) { showToast(e.message, 'error'); }
    }));
  }

  async function renderCmsRedirectsSection(host, navigation) {
    const { items } = await api('admin/cms/redirects');
    const rows = (Array.isArray(items) ? items : []).length ? items.map((r) => `<tr><td dir="ltr">${esc(r.old_slug)}</td><td dir="ltr">${esc(r.new_slug)}</td><td>${esc(r.status_code || 301)}</td><td>${esc(r.hits || 0)}</td><td><button class="btn btn-danger-outline btn-sm" type="button" data-redirect-delete="${r.id}"><i class="bi bi-trash"></i> حذف</button></td></tr>`).join('') : `<tr><td colspan="5">${empty('لا توجد قواعد إعادة توجيه. تُنشأ تلقائياً عند تغيير روابط الصفحات.')}</td></tr>`;
    host.innerHTML = `${dashTitle('إعادة التوجيه', 'روابط قديمة تُحوَّل تلقائياً إلى الصفحات الجديدة عند تغيير الـ Slug.')}${navigation}${cmsSubNav('redirects')}<section class="panel"><div class="panel-head"><div><h3>قواعد إعادة التوجيه</h3><span class="muted">تُسجَّل تلقائياً عند تغيير رابط أي صفحة للحفاظ على الروابط القديمة.</span></div></div><div class="panel-body"><div class="table-scroll"><table class="data-table"><thead><tr><th>الرابط القديم</th><th>الرابط الجديد</th><th>نوع التحويل</th><th>عدد المرات</th><th>الإجراء</th></tr></thead><tbody>${rows}</tbody></table></div></div></section>`;
    $$('[data-redirect-delete]', host).forEach((btn) => btn.addEventListener('click', async () => {
      if (!await confirmDialog('سيتم حذف قاعدة إعادة التوجيه. متابعة؟')) return;
      try { await api(`admin/cms/redirects/${btn.dataset.redirectDelete}`, { method: 'DELETE' }); showToast('تم حذف القاعدة.', 'success'); await renderCmsRedirectsSection(host, navigation); } catch (e) { showToast(e.message, 'error'); }
    }));
  }

  async function renderCmsContentSettingsSection(host, navigation) {
    const { settings } = await api('admin/cms/settings');
    const s = settings || {};
    host.innerHTML = `${dashTitle('إعدادات المحتوى', 'إعدادات عامة للعرض و SEO الافتراضي وسلوك الصفحات المعطلة.', '<button class="btn btn-outline" id="cms-seo-audit"><i class="bi bi-link-45deg"></i> فحص الروابط الداخلية</button>')}${navigation}${cmsSubNav('cms-settings')}
      <section class="panel"><div class="panel-head"><div><h3>إعدادات المحتوى</h3><span class="muted">تنبيه: لا تُخزَّن هنا أي مفاتيح API أو أسرار — تُدار حصراً من ملف الإعدادات على الخادم.</span></div></div>
        <div class="panel-body"><form id="cms-settings-form" class="form-grid">
          <div class="field"><label>عنوان SEO الافتراضي</label><input name="seo_default_title" value="${esc(s.seo_default_title || '')}" maxlength="255"></div>
          <div class="field"><label>الكلمات المفتاحية الافتراضية</label><input name="seo_default_keywords" value="${esc(s.seo_default_keywords || '')}"></div>
          <div class="field wide"><label>وصف SEO الافتراضي</label><textarea name="seo_default_description" rows="2">${esc(s.seo_default_description || '')}</textarea></div>
          <div class="field"><label>سلوك الصفحة المعطلة</label><select name="disabled_page_behavior"><option value="404" ${(s.disabled_page_behavior || '404') === '404' ? 'selected' : ''}>إظهار خطأ 404</option><option value="redirect_home" ${s.disabled_page_behavior === 'redirect_home' ? 'selected' : ''}>تحويل للصفحة الرئيسية</option><option value="message" ${s.disabled_page_behavior === 'message' ? 'selected' : ''}>رسالة "الصفحة غير متاحة"</option></select></div>
          <div class="field"><label>الرابط الأساسي لواجهة API</label><input name="api_base_url" dir="ltr" value="${esc(s.api_base_url || '')}" placeholder="https://.../api/v1"></div>
          <div class="field wide"><label>مقدمة صفحة المطورين/API</label><textarea name="api_docs_intro" rows="2">${esc(s.api_docs_intro || '')}</textarea></div>
          <div class="field wide"><label>كود تضمين خريطة الاتصال (iframe)</label><textarea name="contact_map_embed" rows="2" dir="ltr">${esc(s.contact_map_embed || '')}</textarea><small class="muted">يُعقّم تلقائياً عند الحفظ.</small></div>
          <div class="field wide"><label>ملاحظة التذييل</label><input name="footer_note" value="${esc(s.footer_note || '')}"></div>
          <div class="modal-actions wide"><button class="btn btn-primary" type="submit"><i class="bi bi-save2"></i> حفظ إعدادات المحتوى</button></div>
        </form></div></section>`;
    $('#cms-settings-form', host)?.addEventListener('submit', async (e) => {
      e.preventDefault();
      try { await api('admin/cms/settings', { method: 'PUT', body: JSON.stringify(Object.fromEntries(new FormData(e.currentTarget))) }); showToast('تم حفظ إعدادات المحتوى.', 'success'); } catch (err) { showToast(err.message, 'error'); }
    });
    $('#cms-seo-audit', host)?.addEventListener('click', async (event) => {
      const button = event.currentTarget; button.disabled = true; button.innerHTML = '<i class="bi bi-hourglass-split"></i> جارٍ الفحص…';
      try { const result = await api('admin/cms/seo-audit'); const items = result.items || []; const broken = items.filter(item => !item.status || item.status >= 400); const duplicates = result.duplicates || {}; const duplicateBlock = (label, values) => `<section class="cms-seo-duplicates"><h4>${label} (${values.length})</h4>${values.length ? values.map(item => `<div class="cms-seo-duplicate-row"><strong>${esc(item.value)}</strong><small>${item.sources.map(source => esc(source)).join(' · ')}</small></div>`).join('') : `<p class="muted">لا توجد تكرارات.</p>`}</section>`; modal(`<h3><i class="bi bi-link-45deg"></i> نتيجة فحص SEO</h3><p class="muted">تم فحص ${items.length} رابطاً داخلياً، وعدد الروابط المتعثرة: ${broken.length}.</p><div class="table-scroll"><table class="data-table"><thead><tr><th>المصدر</th><th>الرابط</th><th>الحالة</th></tr></thead><tbody>${items.length ? items.map(item => `<tr><td dir="ltr">${esc(item.source)}</td><td dir="ltr">${esc(item.url)}</td><td><span class="status ${item.status >= 200 && item.status < 400 ? 'active' : 'inactive'}">${esc(item.status || 'تعذر الاتصال')}</span></td></tr>`).join('') : `<tr><td colspan="3">${empty('لم توجد روابط داخلية قابلة للفحص.')}</td></tr>`}</tbody></table></div>${duplicateBlock('عناوين SEO المكررة', duplicates.titles || [])}${duplicateBlock('أوصاف SEO المكررة', duplicates.descriptions || [])}`, 'cms-seo-audit-dialog'); } catch (error) { showToast(error.message, 'error'); } finally { button.disabled = false; button.innerHTML = '<i class="bi bi-link-45deg"></i> فحص الروابط الداخلية'; }
    });
  }

  // تبويبات إعدادات داخلية تُحمّل وحدات window.RihlaAdminSettings دون صفحات مكررة.
  async function renderSettingsTabs(host,navigation,title,subtitle,tabs){
    const tabsNav=(active)=>tabs.map((tab)=>`<button type="button" class="btn ${active===tab.id?'btn-primary':'btn-outline'} btn-sm" data-settings-tab="${tab.id}"><i class="bi ${tab.icon}" aria-hidden="true"></i> ${esc(tab.label)}</button>`).join(' ');
    host.innerHTML=`${navigation}<section class="panel"><div class="panel-head"><div><h3>${esc(title)}</h3><span class="muted">${esc(subtitle)}</span></div></div><div class="panel-body"><nav class="settings-tabs" aria-label="${esc(title)}">${tabsNav(tabs[0].id)}</nav></div></section><div class="settings-tab-panel"></div>`;
    const panelHost=host.querySelector('.settings-tab-panel');
    const load=async(id)=>{
      host.querySelectorAll('[data-settings-tab]').forEach((button)=>{const on=button.dataset.settingsTab===id;button.classList.toggle('btn-primary',on);button.classList.toggle('btn-outline',!on);});
      const tab=tabs.find((item)=>item.id===id);
      const fn=window.RihlaAdminSettings?.[tab.module];
      if(typeof fn!=='function'){panelHost.innerHTML=`<section class="panel"><div class="panel-body">${empty('تعذّر تحميل وحدة الإعدادات المطلوبة. حدّث الصفحة للمحاولة مجددًا.')}</div></section>`;return;}
      panelHost.innerHTML=`<section class="panel"><div class="panel-body"><span class="muted">جارٍ التحميل…</span></div></section>`;
      try{await fn(panelHost,'');}catch(error){panelHost.innerHTML=`<section class="panel"><div class="panel-body">${empty(error.message)}</div></section>`;}
    };
    host.querySelectorAll('[data-settings-tab]').forEach((button)=>button.addEventListener('click',()=>load(button.dataset.settingsTab)));
    await load(tabs[0].id);
  }
  dashboardSettings = async function(host) {
    const query = new URLSearchParams(location.search);
    const requestedSection = query.get('section') || 'site';
    const legacyDestinations = {
      agents: 'agent-finance.php',
      about: '../about.php',
      media: 'cms.php?section=media',
      menus: 'cms.php?section=menus',
      branches: 'cms.php?section=branches',
      redirects: 'cms.php?section=redirects',
      'cms-settings': 'cms.php?section=cms-settings'
    };
    if (legacyDestinations[requestedSection]) {
      window.location.replace(legacyDestinations[requestedSection]);
      return;
    }

    const settingGroups = [
      { title: 'إعدادات المنصة', items: [
        { id: 'site', icon: 'bi-globe2', label: 'هوية الموقع', description: 'الاسم والوصف والحقوق والشعار والأيقونة' },
        { id: 'contact', icon: 'bi-telephone', label: 'قنوات الاتصال', description: 'الهاتف والبريد وواتساب والعنوان وساعات العمل' },
        { id: 'password', icon: 'bi-shield-lock', label: 'سياسات كلمة المرور', description: 'مستوى السياسة والحد الأدنى لطول كلمة المرور' },
        { id: 'login', icon: 'bi-box-arrow-in-right', label: 'طرق الدخول والتسجيل', description: 'تفعيل الدخول عبر البريد أو الهاتف أو Google وتحديد الطريقة الافتراضية' },
        { id: 'google', icon: 'bi-google', label: 'تسجيل الدخول بـ Google', description: 'ربط حساب Google للموقع والتطبيق والتحقق من الرموز على الخادم' }
      ] },
      { title: 'الرحلات والمدفوعات', items: [
        { id: 'trips', icon: 'bi-bus-front', label: 'إعدادات الرحلة', description: 'الأسعار والمقاعد والعمولة وطريقة عرض الرحلات' },
        { id: 'banks', icon: 'bi-bank', label: 'إعدادات البنوك', description: 'الحسابات البنكية وطرق التحويل المتاحة للعملاء' },
        { id: 'payment', icon: 'bi-credit-card', label: 'إعدادات الدفع والضريبة', description: 'وسائل الدفع والمزودون والضريبة والفوترة' },
        { id: 'otp', icon: 'bi-phone-lock', label: 'إعدادات OTP', description: 'التحقق بخطوتين وقنوات الإرسال والمزودون' }
      ] },
      { title: 'العملاء والحجوزات والتذاكر', items: [
        { id: 'bookings', icon: 'bi-person-vcard', label: 'إعدادات الحجز وحقول المسافر', description: 'حقول المسافرين وأنواع التأشيرات وقواعد رقم الجواز' },
        { id: 'customers', icon: 'bi-person-badge', label: 'إعدادات العملاء والأجهزة', description: 'إعدادات التسجيل والملف الشخصي والأجهزة الموثوقة والجلسات' },
        { id: 'ticket', icon: 'bi-ticket-detailed', label: 'قوالب تصميم التذاكر', description: 'قوالب التذاكر للموقع والتطبيق والمعاينة والافتراضي' }
      ] }
    ];
    const renderedSections = new Set();
    settingGroups.forEach((group) => {
      group.items = group.items.filter((item) => {
        if (!item.id || renderedSections.has(item.id)) return false;
        renderedSections.add(item.id);
        return true;
      });
    });
    const section = renderedSections.has(requestedSection) ? requestedSection : 'site';
    if (requestedSection !== section) {
      const canonicalUrl = new URL(window.location.href);
      canonicalUrl.searchParams.set('section', section);
      window.history.replaceState({}, '', canonicalUrl);
    }

    const sectionCards = (items) => items.map((item) => `<a class="settings-section-card ${section === item.id ? 'active' : ''}" href="settings.php?section=${encodeURIComponent(item.id)}" ${section === item.id ? 'aria-current="page"' : ''}>
      <span class="settings-card-icon"><i class="bi ${item.icon}" aria-hidden="true"></i></span>
      <span class="settings-card-copy"><b>${esc(item.label)}</b><small>${esc(item.description)}</small></span>
    </a>`).join('');
    const settingsNavigation = `<section class="panel settings-navigation" aria-labelledby="settings-navigation-title">
      <div class="panel-head"><div><h3 id="settings-navigation-title">أقسام الإعدادات</h3><span class="muted">جميع أقسام الإعدادات مرتبة حسب مجالها.</span></div><span class="status active">${renderedSections.size} قسم</span></div>
      <div class="panel-body settings-groups">${settingGroups.map((group) => `<section class="settings-group"><h4>${esc(group.title)}</h4><nav class="settings-section-grid" aria-label="${esc(group.title)}">${sectionCards(group.items)}</nav></section>`).join('')}</div>
    </section>`;
    const adminShortcuts = [
      { href: 'bookings.php', icon: 'bi-ticket-perforated', label: 'الحجوزات', description: 'فتح صفحة إدارة الحجوزات' },
      { href: 'agent-finance.php', icon: 'bi-person-lines-fill', label: 'الوكلاء', description: 'فتح الصفحة المالية للوكلاء' },
      { href: 'customers.php', icon: 'bi-people', label: 'العملاء', description: 'فتح صفحة إدارة العملاء' },
      { href: 'tickets.php', icon: 'bi-receipt', label: 'التذاكر', description: 'فتح صفحة إدارة التذاكر' },
      { href: '../about.php', icon: 'bi-info-circle', label: 'معاينة صفحة من نحن', description: 'عرض الصفحة العامة دون تعديل' }
    ];
    const relatedNavigation = `<section class="panel settings-related-navigation" aria-labelledby="settings-related-title"><div class="panel-head"><div><h3 id="settings-related-title">صفحات إدارية مرتبطة</h3><span class="muted">هذه الصفحات تُدار من شاشاتها المتخصصة وليست إعدادات مستقلة.</span></div></div><div class="panel-body settings-related-grid">${adminShortcuts.map((item) => `<a class="settings-related-card" href="${item.href}"><i class="bi ${item.icon}" aria-hidden="true"></i><span><b>${esc(item.label)}</b><small>${esc(item.description)}</small></span></a>`).join('')}</div></section>`;

    const navigation = `${settingsNavigation}${relatedNavigation}`;
    host.innerHTML = `${dashTitle('الإعدادات', 'تنظيم إعدادات المنصة في أقسام واضحة وسهلة الوصول.')}${navigation}<div class="settings-content-area"></div>`;
    const contentArea = host.querySelector('.settings-content-area');

    if (section === 'trips') {
      try {
        const response = await api('admin/trip-display-settings');
        addTripDisplaySettingsPanel(contentArea, response.settings || {});
      } catch (error) {
        contentArea.innerHTML = `<section class="panel"><div class="panel-body">${empty(error.message)}</div></section>`;
      }
      return;
    }

    if (section === 'banks') {
      try {
        await dashboardBanks(host, navigation);
      } catch (error) {
        contentArea.innerHTML = `<section class="panel"><div class="panel-body">${empty(error.message)}</div></section>`;
      }
      return;
    }

    if (section === 'password') {
      try {
        await renderPasswordPolicySection(host, navigation);
      } catch (error) {
        contentArea.innerHTML = `<section class="panel"><div class="panel-body">${empty(error.message)}</div></section>`;
      }
      return;
    }

    if (section === 'login') {
      try {
        await renderLoginMethodsSection(host, navigation);
      } catch (error) {
        contentArea.innerHTML = `<section class="panel"><div class="panel-body">${empty(error.message)}</div></section>`;
      }
      return;
    }

    if (section === 'google') {
      try {
        await dashboardGoogleSettings(host, navigation);
      } catch (error) {
        contentArea.innerHTML = `<section class="panel"><div class="panel-body">${empty(error.message)}</div></section>`;
      }
      return;
    }

    if (section === 'contact') {
      try {
        await renderContactSettingsSection(host, navigation);
      } catch (error) {
        contentArea.innerHTML = `<section class="panel"><div class="panel-body">${empty(error.message)}</div></section>`;
      }
      return;
    }

    if (section === 'payment') {
      try {
        await dashboardPaymentSettingsV2(host, navigation);
      } catch (error) {
        contentArea.innerHTML = `<section class="panel"><div class="panel-body">${empty(error.message)}</div></section>`;
      }
      return;
    }

    if (section === 'otp') {
      try {
        await dashboardOtpSettings(host, navigation);
      } catch (error) {
        contentArea.innerHTML = `<section class="panel"><div class="panel-body">${empty(error.message)}</div></section>`;
      }
      return;
    }

    if (section === 'bookings') {
      try {
        await renderSettingsTabs(host, navigation, 'إعدادات الحجز وحقول المسافر', 'إدارة حقول المسافرين وأنواع التأشيرات وقواعد رقم الجواز بشكل مركزي في الخادم.', [
          { id: 'passenger-fields', module: 'passengerFields', label: 'حقول المسافرين', icon: 'bi-person-lines-fill' },
          { id: 'visa-types', module: 'visaTypes', label: 'أنواع التأشيرات', icon: 'bi-journal-text' },
          { id: 'passport-rules', module: 'passportRules', label: 'قواعد رقم الجواز', icon: 'bi-upc-scan' }
        ]);
      } catch (error) {
        contentArea.innerHTML = `<section class="panel"><div class="panel-body">${empty(error.message)}</div></section>`;
      }
      return;
    }

    if (section === 'customers') {
      try {
        await renderSettingsTabs(host, navigation, 'إعدادات العملاء والأجهزة', 'إعدادات التسجيل وحساب العميل والأجهزة الموثوقة والجلسات.', [
          { id: 'registration', module: 'registration', label: 'إعدادات التسجيل', icon: 'bi-person-plus' },
          { id: 'trusted-devices', module: 'trustedDevices', label: 'الأجهزة الموثوقة والجلسات', icon: 'bi-phone' }
        ]);
      } catch (error) {
        contentArea.innerHTML = `<section class="panel"><div class="panel-body">${empty(error.message)}</div></section>`;
      }
      return;
    }

    if (section === 'ticket') {
      try {
        if (!(window.RihlaAdminSettings && typeof window.RihlaAdminSettings.ticketTemplates === 'function')) throw new Error('تعذّر تحميل وحدة قوالب التذاكر. حدّث الصفحة للمحاولة مجددًا.');
        await window.RihlaAdminSettings.ticketTemplates(host, navigation);
      } catch (error) {
        contentArea.innerHTML = `<section class="panel"><div class="panel-body">${empty(error.message)}</div></section>`;
      }
      return;
    }

    try {
      const { settings } = await api('admin/site-settings');
      state.settings = settings;
      addSiteSettingsPanel(contentArea, settings);
    } catch (error) {
      contentArea.innerHTML = `<section class="panel"><div class="panel-body">${empty(error.message)}</div></section>`;
    }
  };
  const baseDashboardHomeEnhanced = dashboardHome;
  dashboardHome = async function(host) { await baseDashboardHomeEnhanced(host); try { const {summary} = await api('dashboard/summary'); const extra = document.createElement('section'); extra.className = 'dashboard-insight-grid'; extra.innerHTML = `<div class="info-box dashboard-extra-info-box"><span class="info-box-icon bg-danger"><i class="bi bi-x-octagon" aria-hidden="true"></i></span><div class="info-box-content"><span class="info-box-text">حجوزات مرفوضة</span><span class="info-box-number">${summary.rejected_bookings || 0}</span><span class="progress-description">تحتاج إلى مراجعة أسباب الرفض</span></div></div><div class="info-box dashboard-extra-info-box"><span class="info-box-icon bg-info"><i class="bi bi-bus-front" aria-hidden="true"></i></span><div class="info-box-content"><span class="info-box-text">إجمالي الرحلات</span><span class="info-box-number">${summary.trips || 0}</span><span class="progress-description">${summary.open_trips || 0} رحلة مفتوحة الآن</span></div></div><div class="info-box dashboard-extra-info-box"><span class="info-box-icon bg-success"><i class="bi bi-building" aria-hidden="true"></i></span><div class="info-box-content"><span class="info-box-text">الشركات النشطة</span><span class="info-box-number">${summary.companies || 0}</span><span class="progress-description">ضمن نطاق الحساب الحالي</span></div></div>`; host.append(extra); } catch {} };
  const enhanceCompanyMediaInputs = () => {
    if (document.body.dataset.companyMediaEnhancements === 'ready') return;
    document.body.dataset.companyMediaEnhancements = 'ready';
    document.addEventListener('change', (event) => {
      const input = event.target;
      if (!(input instanceof HTMLInputElement) || input.type !== 'file' || !/^company_(logo|cover|gallery_\d+|gallery_files)$/.test(input.name)) return;
      const holder = input.closest('.file-picker, .company-gallery-file');
      if (!holder) return;
      if (input.name === 'company_gallery_files') {
        let selection = holder.querySelector('[data-company-gallery-selection]');
        if (!selection) { selection = document.createElement('div'); selection.className = 'company-gallery-selection'; holder.append(selection); }
        selection.innerHTML = '';
        const files = Array.from(input.files || []).slice(0, 6);
        files.forEach((file, index) => { const img = document.createElement('img'); img.alt = `معاينة صورة المعرض ${index + 1}`; img.title = file.name; img.src = URL.createObjectURL(file); selection.append(img); });
        holder.classList.toggle('has-file', files.length > 0);
        const label = holder.querySelector('span'); if (label) label.textContent = files.length ? `تم اختيار ${files.length} صور — اضغط لتغييرها` : 'اختيار صور المعرض';
        return;
      }
      let preview = holder.querySelector('.company-media-preview');
      let selection = holder.querySelector('.company-media-selection');
      if (!preview) { preview = document.createElement('img'); preview.className = 'company-media-preview'; preview.alt = 'معاينة الصورة المختارة'; preview.hidden = true; holder.append(preview); }
      if (!selection) { selection = document.createElement('span'); selection.className = 'company-media-selection'; holder.append(selection); }
      const file = input.files?.[0];
      const oldUrl = preview.dataset.objectUrl;
      if (oldUrl) URL.revokeObjectURL(oldUrl);
      holder.classList.toggle('has-file', Boolean(file));
      if (!file) { preview.hidden = true; preview.removeAttribute('src'); selection.textContent = 'لم يتم اختيار ملف'; return; }
      const objectUrl = URL.createObjectURL(file);
      preview.dataset.objectUrl = objectUrl;
      preview.src = objectUrl;
      preview.hidden = false;
      selection.textContent = file.name;
    });
  };
  enhanceCompanyMediaInputs();
  const clearOperationContextCache = () => { operationContextCache = null; };
  window.BusAdminCore = { $, $$, api, esc, money, dateTime, status, empty, modal, closeModal, showToast, operationContext, clearOperationContextCache, dashTitle, operationsTable, time12Field, timeField, buildSubrouteBody, bindSubrouteTimeSuggestion, separateCreateForm, bindSeparatedCreateForm };
  const loadDashboardPageWithSetup = loadDashboardPage;
  loadDashboardPage = async function (page) {
    if (page === 'accounts') {
      if (fixedAdminPage !== 'accounts') {
        window.location.assign('accounts.php');
        return;
      }
      if (!$('#dash-page')) return;
      operationContextCache = null;
      state.dashboardPage = page;
      sessionStorage.setItem('bus-dashboard-page', page);
      $$('#sidebar [data-dash], #sidebar [data-system-setup], #sidebar [data-accounts]').forEach((button) => {
        const buttonPage = button.dataset.dash || (button.hasAttribute('data-system-setup') ? 'system_setup' : (button.hasAttribute('data-accounts') ? 'accounts' : ''));
        button.classList.toggle('active', buttonPage === page);
      });
      const [title, breadcrumb] = dashboardPageMeta[page];
      $('#template-page-title').textContent = title;
      $('#template-page-breadcrumb').textContent = breadcrumb;
      const host = $('#dash-page');
      try {
        dashboardAccounts(host);
      } catch (error) {
        host.innerHTML = empty(error?.message || 'تعذر تحميل إدارة الحسابات.');
      }
      return;
    }
    if (page !== 'system_setup') return loadDashboardPageWithSetup(page);
    if (fixedAdminPage !== 'system_setup') {
      window.location.assign('system_setup.php');
      return;
    }
    if (!$('#dash-page')) return;
    operationContextCache = null;
    state.dashboardPage = page;
    sessionStorage.setItem('bus-dashboard-page', page);
    $$('#sidebar [data-dash], #sidebar [data-system-setup]').forEach((button) => {
      const buttonPage = button.dataset.dash || (button.hasAttribute('data-system-setup') ? 'system_setup' : '');
      button.classList.toggle('active', buttonPage === page);
    });
    const [title, breadcrumb] = dashboardPageMeta[page];
    $('#template-page-title').textContent = title;
    $('#template-page-breadcrumb').textContent = breadcrumb;
    const host = $('#dash-page');
    try {
      dashboardSystemSetup(host);
    } catch (error) {
      host.innerHTML = empty(error?.message || 'تعذر تحميل تهيئة النظام.');
    }
  };
  function createBusLayoutTemplate(template) {
    const isDouble = template === 'tourist-double';
    const isTwoOne = template === 'tourist-2x1';
    const isRegular = template === 'regular-2x2';
    const floorCount = isDouble ? 2 : 1;
    const columns = isTwoOne ? [0, 2, 8] : [0, 2, 8, 10];
    const rows = isDouble ? 8 : (isRegular ? 8 : 10);
    const seats = [];
    for (let floor = 1; floor <= floorCount; floor += 1) {
      for (let row = 0; row < rows; row += 1) {
        columns.forEach((x, columnIndex) => {
          const side = x < 5 ? 'left' : 'right';
          const code = isDouble ? `F${floor}-${String.fromCharCode(65 + columnIndex)}${row + 1}` : `${String.fromCharCode(65 + columnIndex)}${row + 1}`;
          seats.push({ id: 0, seat_code: code, seat_row: row + 1, column_code: String.fromCharCode(65 + columnIndex), x_position: x, y_position: row, rotation: 0, side_code: side, floor_no: floor, seat_type: row === 0 && !isRegular ? 'vip' : 'regular', is_active: 1 });
        });
      }
    }
    const elements = [];
    for (let floor = 1; floor <= floorCount; floor += 1) {
      elements.push({ element_type: 'driver', label_ar: 'السائق', x_position: 0, y_position: 0, width_units: 2, height_units: 1, rotation: 0, floor_no: floor });
      elements.push({ element_type: 'steering', label_ar: 'عجلة القيادة', x_position: 0, y_position: 0, width_units: 1, height_units: 1, rotation: 0, floor_no: floor });
      elements.push({ element_type: 'door', label_ar: 'باب الصعود', x_position: 10, y_position: 0, width_units: 2, height_units: 1, rotation: 0, floor_no: floor });
      elements.push({ element_type: 'aisle', label_ar: 'الممر', x_position: 5, y_position: 1, width_units: 2, height_units: rows, rotation: 0, floor_no: floor });
      if (isRegular) elements.push({ element_type: 'standing_area', label_ar: 'مساحة وقوف', x_position: 0, y_position: rows + 1, width_units: 4, height_units: 1, rotation: 0, floor_no: floor });
      elements.push({ element_type: 'exit', label_ar: 'مخرج خلفي', x_position: 10, y_position: rows + 1, width_units: 2, height_units: 1, rotation: 0, floor_no: floor });
    }
    return { seats, elements, floorCount };
  }
  function busSeatMapMarkup(bus, activeFloor = 1) {
    const allSeats = Array.isArray(bus.seats) ? bus.seats : [];
    if (!allSeats.length) return empty('لا يوجد مخطط مقاعد لهذا الباص.');
    const floorCount = Math.max(1, Math.min(2, Number(bus.floor_count || 1)));
    const floor = Math.max(1, Math.min(floorCount, Number(activeFloor || 1)));
    const seats = allSeats.filter((seat) => Number(seat.floor_no || 1) === floor);
    const allElements = Array.isArray(bus.layout_elements) ? bus.layout_elements : [];
    const elements = allElements.filter((element) => Number(element.floor_no || 1) === floor);
    const rowCandidates = [8];
    seats.forEach((seat) => rowCandidates.push((Number.isFinite(Number(seat.y_position)) ? Number(seat.y_position) : 0) + 2));
    elements.forEach((element) => rowCandidates.push((Number.isFinite(Number(element.y_position)) ? Number(element.y_position) : 0) + (Number.isFinite(Number(element.height_units)) ? Number(element.height_units) : 1) + 1));
    const layoutRows = Math.max(...rowCandidates.filter((value) => Number.isFinite(value)));
    const typeClass = {regular: 'is-regular', vip: 'is-vip', female_only: 'is-female', disabled: 'is-disabled'};
    const typeLabel = {regular: 'عادي', vip: 'VIP', female_only: 'نساء فقط', disabled: 'ذوو الإعاقة'};
    const seatMarkup = seats.map((seat) => {
      const index = allSeats.indexOf(seat);
      const x = Number.isFinite(Number(seat.x_position)) ? Number(seat.x_position) : ({A:0,B:2,C:8,D:10}[seat.column_code] ?? 0);
      const y = Number.isFinite(Number(seat.y_position)) ? Number(seat.y_position) : Math.max(0, Number(seat.seat_row || 1) - 1);
      const active = Number(seat.is_active) === 1;
      return `<button type="button" draggable="true" class="bus-seat ${typeClass[seat.seat_type] || 'is-regular'} ${active ? 'is-active' : 'is-frozen'}" data-designer-seat="${seat.id || index}" data-seat-index="${index}" style="--seat-x:${x};--seat-y:${y};--seat-rotation:${Number(seat.rotation || 0)}deg" title="${esc(seat.seat_code)} · ${esc(typeLabel[seat.seat_type] || 'عادي')}"><span class="bus-seat__frame">${TRS_SEAT_SVG}<span class="bus-seat__num">${esc(seat.seat_code)}</span></span></button>`;
    }).join('');
    const iconFor = {driver: 'person-workspace', steering: 'circle', door: 'door-open', aisle: 'arrows-vertical', stairs: 'arrow-up-square', bathroom: 'door-closed', exit: 'box-arrow-left', standing_area: 'people', custom: 'square'};
    const driverIndex = allElements.findIndex((element) => Number(element.floor_no || 1) === floor && element.element_type === 'driver');
    const steeringIndex = allElements.findIndex((element) => Number(element.floor_no || 1) === floor && element.element_type === 'steering');
    const elementMarkup = elements.filter((element) => !['driver', 'steering'].includes(element.element_type)).map((element) => {
      const index = allElements.indexOf(element);
      return `<div class="bus-layout-element element-${esc(element.element_type)}" draggable="true" data-designer-element="${element.id || index}" data-element-index="${index}" style="--element-x:${Number(element.x_position || 0)};--element-y:${Number(element.y_position || 0)};--element-w:${Number(element.width_units || 2)};--element-h:${Number(element.height_units || 1)};--element-rotation:${Number(element.rotation || 0)}deg"><i class="bi bi-${iconFor[element.element_type] || 'square'}"></i><span>${esc(element.label_ar || element.element_type)}</span></div>`;
    }).join('');
    const floorTabs = floorCount > 1 ? `<div class="bus-floor-tabs" role="tablist">${Array.from({length: floorCount}, (_, index) => index + 1).map((item) => `<button type="button" class="${item === floor ? 'active' : ''}" data-layout-floor="${item}" role="tab">الطابق ${item}</button>`).join('')}</div>` : '';
    const legend = `<div class="bus-seatmap-legend"><span class="legend-item"><i class="bus-seat-sample is-regular"></i>عادي · متاح</span><span class="legend-item"><i class="bus-seat-sample is-vip"></i>VIP</span><span class="legend-item"><i class="bus-seat-sample is-female"></i>نساء فقط</span><span class="legend-item"><i class="bus-seat-sample is-disabled"></i>ذوو الإعاقة</span><span class="legend-item"><i class="bus-seat-sample is-frozen"></i>مجمّد من الإدارة</span></div>`;
    const driverAttrs = driverIndex >= 0 ? ` data-designer-element="${allElements[driverIndex].id || driverIndex}" data-element-index="${driverIndex}" draggable="true"` : '';
    const steeringAttrs = steeringIndex >= 0 ? ` data-designer-element="${allElements[steeringIndex].id || steeringIndex}" data-element-index="${steeringIndex}" draggable="true"` : '';
    return `<div class="bus-seatmap bus-seatmap-designer" data-layout-designer data-floor="${floor}">${floorTabs}<div class="bus-shell"><div class="bus-cabin-top"><span class="bus-front-chip bus-front-label"><i class="bi bi-window"></i> مقدمة الباص</span><span class="bus-front-chip bus-door"><i class="bi bi-door-open"></i> باب الصعود</span></div><div class="bus-cockpit"><div class="bus-dashboard"><span>لوحة القيادة</span><i class="bi bi-speedometer2"></i></div><div class="bus-driver-seat"${driverAttrs}><i class="bi bi-person-fill"></i><small>السائق</small></div><div class="bus-steering-wheel"${steeringAttrs}><i class="bi bi-circle"></i></div></div><div class="bus-layout-grid" data-layout-grid style="--layout-rows:${layoutRows};grid-template-rows:repeat(${layoutRows},38px)">${elementMarkup}${seatMarkup}<div class="bus-aisle-guide" aria-hidden="true"></div></div><div class="bus-cabin-foot"><i class="bi bi-arrow-down-circle"></i> مؤخرة الباص · مخرج</div></div>${legend}<small class="muted">منظور علوي: المقدمة في الأعلى، السائق وعجلة القيادة في الجهة اليسرى، والممر في المنتصف. اسحب أي مقعد أو عنصر، واضغط عليه لتحريره.</small></div>`;
  }
  async function dashboardSeatManagement(host) {
    const response = await api('admin/seat-management');
    const buses = response.buses || [];
    const selectedId = Number(host.dataset.selectedBus || buses[0]?.id || 0);
    const selected = buses.find((bus) => Number(bus.id) === selectedId) || buses[0];
    const activeCount = (bus) => (bus?.seats || []).filter((seat) => Number(seat.is_active) === 1).length;
    const inactiveCount = (bus) => (bus?.seats || []).length - activeCount(bus);
    const sortSeats = (seats) => [...(seats || [])].sort((a, b) => Number(a.seat_row || 0) - Number(b.seat_row || 0) || String(a.seat_code).localeCompare(String(b.seat_code)));
    const bookedCodeSet = (bus) => new Set((bus?.booked_seat_codes || []).map((code) => String(code)));
    // يحدّث شريط حالة المقاعد وبطاقات الإحصاء بعد أي تغيير في حالة مقعد.
    const syncSeatCounters = (bus) => {
      const seats = bus.seats || [];
      const active = seats.filter((seat) => Number(seat.is_active) === 1).length;
      const frozen = seats.length - active;
      const booked = bookedCodeSet(bus).size;
      const badge = $('#seat-status-badge', host);
      if (badge) badge.textContent = `${active} متاح · ${frozen} مجمّد · ${booked} محجوز`;
      const setStat = (key, value) => { const node = $(`[data-stat="${key}"] .stat-value`, host); if (node) node.textContent = String(value); };
      setStat('total', seats.length);
      setStat('active', active);
      setStat('frozen', frozen);
      setStat('booked', booked);
    };
    // زر مقعد الباص: يعرض الحالة ويفتح المقعد أو يجمّده عند الضغط.
    const busSeatMarkup = (seat, bookedCodes) => {
      const code = String(seat.seat_code);
      const booked = bookedCodes.has(code);
      const frozen = Number(seat.is_active) === 0;
      const stateClass = booked ? 'busy' : (frozen ? 'frozen' : 'available');
      const label = booked ? `المقعد ${esc(code)} محجوز` : (frozen ? `المقعد ${esc(code)} مجمّد — اضغط للفتح` : `المقعد ${esc(code)} متاح — اضغط للتجميد`);
      return `<button class="trs-seat admin-trs-seat ${stateClass}" data-admin-seat-id="${seat.id}" data-seat-code="${esc(code)}" type="button" ${booked ? 'disabled aria-disabled="true"' : 'aria-pressed="false"'} aria-label="${label}" title="${label}"><span class="trs-seat-frame">${TRS_SEAT_SVG}<span class="trs-seat-number">${esc(seatLabel(code))}</span></span></button>`;
    };
    // زر مقعد الرحلة: عرض فقط لحالة المقعد داخل الرحلة المختارة.
    const tripSeatMarkup = (seat) => {
      const code = String(seat.seat_code);
      const booked = Number(seat.is_booked) === 1;
      const frozen = Number(seat.is_active) === 0 || Number(seat.inventory_available) === 0;
      const stateClass = booked ? 'busy' : (frozen ? 'frozen' : 'available');
      const label = booked ? `المقعد ${esc(code)} محجوز` : (frozen ? `المقعد ${esc(code)} غير متاح` : `المقعد ${esc(code)} متاح للحجز`);
      return `<button class="trs-seat admin-trs-seat ${stateClass}" type="button" disabled aria-disabled="true" aria-label="${label}" title="${label}"><span class="trs-seat-frame">${TRS_SEAT_SVG}<span class="trs-seat-number">${esc(seatLabel(code))}</span></span></button>`;
    };
    const busLegend = '<div class="legend seat-legend admin-seat-legend"><span><i class="dot available-dot"></i>متاح (اضغط للتجميد)</span><span><i class="dot frozen-dot"></i>مجمّد (اضغط للفتح)</span><span><i class="dot busy-dot"></i>محجوز (غير قابل للتعديل)</span></div>';
    const tripLegend = '<div class="legend seat-legend admin-seat-legend"><span><i class="dot available-dot"></i>متاح للحجز</span><span><i class="dot busy-dot"></i>محجوز</span><span><i class="dot frozen-dot"></i>غير متاح</span></div>';
    // يربط نقر المقاعد في وضع "حسب الباص" لتجميدها أو فتحها.
    const bindBusSeatClicks = (bus) => {
      const seats = bus.seats || [];
      $$('#seat-status-body [data-admin-seat-id]', host).forEach((button) => {
        button.addEventListener('click', async () => {
          const seatId = Number(button.dataset.adminSeatId);
          const seat = seats.find((item) => Number(item.id) === seatId);
          if (!seat) return;
          const newActive = Number(seat.is_active) === 1 ? 0 : 1;
          const originalActive = Number(seat.is_active);
          seat.is_active = newActive;
          button.classList.toggle('frozen', newActive === 0);
          button.classList.toggle('available', newActive === 1);
          button.setAttribute('aria-label', newActive === 0 ? `المقعد ${seat.seat_code} مجمّد — اضغط للفتح` : `المقعد ${seat.seat_code} متاح — اضغط للتجميد`);
          button.setAttribute('title', button.getAttribute('aria-label'));
          button.disabled = true;
          try {
            await api(`admin/buses/${bus.id}/seats/${seatId}/status`, { method: 'PUT', body: JSON.stringify({ is_active: newActive }) });
            showToast(newActive === 0 ? `تم تجميد المقعد ${seat.seat_code}.` : `تم فتح المقعد ${seat.seat_code} للحجز.`, 'success');
          } catch (error) {
            seat.is_active = originalActive;
            button.classList.toggle('frozen', originalActive === 0);
            button.classList.toggle('available', originalActive === 1);
            showToast(error.message || 'تعذر تحديث حالة المقعد.', 'error');
          } finally {
            button.disabled = false;
            syncSeatCounters(bus);
          }
        });
      });
    };
    // يعرض خريطة المقاعد حسب الوضع المختار: حسب الباص أو حسب الرحلة.
    const refreshSeatStatus = async (bus) => {
      const body = $('#seat-status-body', host);
      if (!body) return;
      const title = $('#seat-status-title', host);
      const hint = $('#seat-status-hint', host);
      const badge = $('#seat-status-badge', host);
      if ((host.dataset.seatView || 'bus') !== 'trip') {
        const bookedCodes = bookedCodeSet(bus);
        const rows = seatLayoutRowsMarkup(sortSeats(bus.seats), (seat) => busSeatMarkup(seat, bookedCodes));
        body.innerHTML = seatMapShellMarkup(rows, 'admin-seat-bus-shell', 'لا توجد مقاعد لهذا الباص.') + busLegend;
        if (title) title.textContent = `حالة مقاعد ${bus.name_ar || ''}`;
        if (hint) hint.textContent = 'اضغط على أي مقعد لتجميده أو فتحه. المقاعد المحجوزة غير قابلة للتعديل ولا يمكن حجزها من قبل عميل أو وكيل آخر.';
        syncSeatCounters(bus);
        bindBusSeatClicks(bus);
        return;
      }
      const trips = Array.isArray(bus.trips) ? bus.trips : [];
      const requestedTripId = Number(host.dataset.selectedTrip || 0);
      const tripId = trips.some((trip) => Number(trip.id) === requestedTripId) ? requestedTripId : Number(trips[0]?.id || 0);
      if (!tripId) {
        if (title) title.textContent = 'مقاعد الرحلة';
        if (hint) hint.textContent = 'لا توجد رحلات مرتبطة بهذا الباص لعرض مقاعدها.';
        if (badge) badge.textContent = 'لا توجد رحلات';
        body.innerHTML = seatMapShellMarkup('', 'admin-seat-bus-shell', 'لا توجد رحلات مرتبطة بهذا الباص.');
        return;
      }
      host.dataset.selectedTrip = String(tripId);
      body.innerHTML = empty('يتم تحميل مقاعد الرحلة…');
      if (hint) hint.textContent = 'عرض مقاعد الرحلة المختارة مع حالة الحجز الحالية لكل مقعد.';
      try {
        const data = await api(`admin/trips/${tripId}/seats`);
        const trip = data.trip || {};
        const seats = data.seats || [];
        const rows = seatLayoutRowsMarkup(sortSeats(seats), tripSeatMarkup);
        body.innerHTML = seatMapShellMarkup(rows, 'admin-seat-bus-shell', 'لا توجد مقاعد لهذه الرحلة.') + tripLegend;
        const available = seats.filter((seat) => Number(seat.is_booked) !== 1 && Number(seat.is_active) === 1 && Number(seat.inventory_available) === 1).length;
        const booked = seats.filter((seat) => Number(seat.is_booked) === 1).length;
        if (title) title.textContent = `مقاعد الرحلة ${trip.trip_number || ''}`;
        if (badge) badge.textContent = `${available} متاح · ${booked} محجوز · ${Math.max(0, seats.length - available - booked)} غير متاح`;
      } catch (error) {
        body.innerHTML = empty(error?.message || 'تعذر جلب مقاعد الرحلة.');
      }
    };
    const render = (bus) => {
      if (!bus) { host.innerHTML = `${dashTitle('إدارة المقاعد', 'اختر الباص لإدارة المقاعد وتفعيلها أو تجميدها.')}${empty('لا توجد باصات مرتبطة بحسابك.')}`; return; }
      host.dataset.selectedBus = String(bus.id);
      const view = host.dataset.seatView === 'trip' ? 'trip' : 'bus';
      const trips = Array.isArray(bus.trips) ? bus.trips : [];
      const bookedCount = bookedCodeSet(bus).size;
      const tab = host.dataset.seatTab === 'layout' ? 'layout' : 'management';
      const allTrips = buses.flatMap((item) => (item.trips || []).map((trip) => ({ ...trip, busId: Number(item.id) })));
      const requestedTripId = Number(host.dataset.selectedTrip || 0);
      const selectedTripId = allTrips.some((trip) => Number(trip.id) === requestedTripId) ? requestedTripId : 0;
      host.dataset.selectedTrip = selectedTripId ? String(selectedTripId) : '';
      const tripsMarkup = trips.length ? trips.map((trip) => `<button type="button" class="seat-trip-row${view === 'trip' && selectedTripId === Number(trip.id) ? ' is-active' : ''}" data-trip-select="${trip.id}"><span><b>${esc(trip.trip_number || '—')}</b><small>${esc(trip.route_name || '—')} · ${dateTime(trip.departure_at)}</small></span><em>${Number(trip.available_seats || 0)} متاح / ${Number(trip.booked_seats || 0)} محجوز</em></button>`).join('') : '<p class="muted">لا توجد رحلات مرتبطة حاليًا.</p>';
      // قائمة اختيار ديناميكية: الباصات في وضع "حسب الباص"، ورحلات كل الباصات في وضع "حسب الرحلة".
      const pickerMarkup = (mode = view) => {
        if (mode !== 'trip') return buses.map((item) => `<option value="${item.id}" ${Number(item.id) === Number(bus.id) ? 'selected' : ''}>${esc(item.name_ar || 'باص')} · ${esc(item.bus_number || '—')} · ${esc(item.company_name || '—')}</option>`).join('');
        if (!allTrips.length) return '<option value="">لا توجد رحلات</option>';
        return buses.filter((item) => (item.trips || []).length).map((item) => `<optgroup label="${esc(item.name_ar || 'باص')}">${(item.trips || []).map((trip) => `<option value="${trip.id}" ${Number(trip.id) === selectedTripId ? 'selected' : ''}>${esc(trip.trip_number || '—')} · ${esc(trip.route_name || '—')} · ${esc(dateTime(trip.departure_at))}</option>`).join('')}</optgroup>`).join('');
      };
      const activeFloor = Number(host.dataset.layoutFloor || 1);
      host.innerHTML = `${dashTitle('إدارة المقاعد', 'بدّل بين عرض المقاعد حسب الباص أو حسب الرحلة، وحرّر مخطط الباص من تبويب مستقل.')}
        <div class="seat-page-tabs" role="tablist" aria-label="أقسام إدارة المقاعد"><button type="button" role="tab" class="${tab === 'management' ? 'active' : ''}" aria-selected="${tab === 'management'}" data-seat-tab="management"><i class="bi bi-grid-3x3-gap"></i> إدارة المقاعد</button><button type="button" role="tab" class="${tab === 'layout' ? 'active' : ''}" aria-selected="${tab === 'layout'}" data-seat-tab="layout"><i class="bi bi-vector-pen"></i> محرر المخطط</button></div>
        <div data-seat-panel="management"${tab === 'management' ? '' : ' hidden'}>
        <section class="panel seat-management-selector"><div class="panel-body"><div class="seat-management-viewbar"><div class="seat-view-switch" role="tablist" aria-label="طريقة عرض المقاعد"><button type="button" role="tab" class="${view === 'bus' ? 'active' : ''}" aria-selected="${view === 'bus'}" data-seat-view="bus"><i class="bi bi-bus-front"></i> حسب الباص</button><button type="button" role="tab" class="${view === 'trip' ? 'active' : ''}" aria-selected="${view === 'trip'}" data-seat-view="trip"><i class="bi bi-signpost-split"></i> حسب الرحلة</button></div><div class="field seat-management-picker-field"><label id="seat-picker-label" for="seat-management-picker">${view === 'trip' ? 'الرحلة' : 'الباص'}</label><select id="seat-management-picker">${pickerMarkup()}</select></div><div class="seat-management-selected-info"><span>الباص الحالي</span><strong>${esc(bus.name_ar || '—')}</strong><small>${esc(bus.bus_type || '—')} · ${esc(bus.plate_number || '—')}</small></div></div></div></section>
        ${stats([{l:'إجمالي المقاعد',v:(bus.seats || []).length,i:'▦',c:'#3b82f6',k:'total'},{l:'مقاعد متاحة',v:activeCount(bus),i:'✓',c:'#10b981',k:'active'},{l:'مقاعد مجمّدة',v:inactiveCount(bus),i:'⏸',c:'#ef4444',k:'frozen'},{l:'مقاعد محجوزة',v:bookedCount,i:'◉',c:'#00a8ff',k:'booked'}])}
        <section class="panel seat-management-status"><div class="panel-head"><div><h3 id="seat-status-title">حالة مقاعد ${esc(bus.name_ar || '')}</h3><span class="muted" id="seat-status-hint">اضغط على أي مقعد لتجميده أو فتحه.</span></div><span class="status active" id="seat-status-badge">${activeCount(bus)} متاح · ${inactiveCount(bus)} مجمّد · ${bookedCount} محجوز</span></div><div class="panel-body" id="seat-status-body"></div></section>
        <section class="panel seat-management-trips"><div class="panel-head"><div><h3>الرحلات المرتبطة</h3><span class="muted">أحدث الرحلات على هذا الباص مع حالة الإشغال.</span></div><span class="status active">${trips.length} رحلة</span></div><div class="panel-body"><div class="seat-trips-list">${tripsMarkup}</div></div></section>
        </div>
        <div data-seat-panel="layout"${tab === 'layout' ? '' : ' hidden'}>
         <section class="panel seat-management-layout"><div class="panel-head"><div><h3>محرر مخطط ${esc(bus.name_ar || '')}</h3><span class="muted">المخطط مستقل عن حالة الحجز؛ صمّم المقاعد والعناصر ثم احفظه للباص.</span></div><span class="status active">${activeCount(bus)} نشط من ${(bus.seats || []).length}</span></div><div class="panel-body"><div class="seat-designer-toolbar"><button type="button" class="btn btn-outline btn-sm" data-layout-template="tourist-2x2">قالب سياحي 2+2</button><button type="button" class="btn btn-outline btn-sm" data-layout-template="tourist-2x1">قالب سياحي 2+1</button><button type="button" class="btn btn-outline btn-sm" data-layout-template="regular-2x2">قالب عادي 2+2</button><button type="button" class="btn btn-outline btn-sm" data-layout-template="tourist-double">سياحي طابقان</button><button type="button" class="btn btn-outline btn-sm" data-layout-add-seat>إضافة مقعد</button><select data-layout-add-element aria-label="إضافة عنصر للمخطط"><option value="">إضافة عنصر</option><option value="driver">السائق</option><option value="steering">عجلة القيادة</option><option value="door">الباب</option><option value="aisle">الممر</option><option value="stairs">الدرج</option><option value="bathroom">الحمام</option><option value="exit">مخرج</option><option value="standing_area">مساحة وقوف</option><option value="custom">عنصر مخصص</option></select><button type="button" class="btn btn-primary btn-sm" data-layout-save>حفظ المخطط</button><span class="settings-save-status" data-layout-status>لم يتم تعديل المخطط</span></div>${busSeatMapMarkup(bus, activeFloor)}<div class="seat-designer-editor" data-seat-editor hidden></div></div></section>
        </div>`;
      // تبديل تبويب الصفحة: إدارة المقاعد / محرر المخطط.
      $$('[data-seat-tab]', host).forEach((button) => button.addEventListener('click', () => {
        const nextTab = button.dataset.seatTab === 'layout' ? 'layout' : 'management';
        if ((host.dataset.seatTab || 'management') === nextTab) return;
        host.dataset.seatTab = nextTab;
        $$('[data-seat-tab]', host).forEach((item) => { const active = item === button; item.classList.toggle('active', active); item.setAttribute('aria-selected', active ? 'true' : 'false'); });
        $$('[data-seat-panel]', host).forEach((panel) => panel.toggleAttribute('hidden', panel.dataset.seatPanel !== nextTab));
      }));
      // القائمة الديناميكية: تُبدّل بين الباصات والرحلات حسب وضع العرض الحالي.
      $('#seat-management-picker', host)?.addEventListener('change', (event) => {
        const value = Number(event.target.value || 0);
        if ((host.dataset.seatView || 'bus') !== 'trip') {
          const next = buses.find((item) => Number(item.id) === value);
          if (next) render(next);
          return;
        }
        const trip = allTrips.find((item) => Number(item.id) === value);
        if (!trip) return;
        host.dataset.selectedTrip = String(trip.id);
        const tripBus = buses.find((item) => Number(item.id) === trip.busId);
        if (tripBus && Number(tripBus.id) !== Number(bus.id)) { render(tripBus); return; }
        refreshSeatStatus(bus);
      });
      $$('[data-seat-view]', host).forEach((button) => button.addEventListener('click', () => {
        const nextView = button.dataset.seatView === 'trip' ? 'trip' : 'bus';
        if ((host.dataset.seatView || 'bus') === nextView) return;
        host.dataset.seatView = nextView;
        $$('[data-seat-view]', host).forEach((item) => { const active = item === button; item.classList.toggle('active', active); item.setAttribute('aria-selected', active ? 'true' : 'false'); });
        const picker = $('#seat-management-picker', host);
        const pickerLabel = $('#seat-picker-label', host);
        if (pickerLabel) pickerLabel.textContent = nextView === 'trip' ? 'الرحلة' : 'الباص';
        if (picker) picker.innerHTML = pickerMarkup(nextView);
        refreshSeatStatus(bus);
      }));
      $$('[data-trip-select]', host).forEach((button) => button.addEventListener('click', () => { host.dataset.selectedTrip = String(button.dataset.tripSelect || ''); host.dataset.seatView = 'trip'; render(bus); }));
      const seats = bus.seats || [];
      refreshSeatStatus(bus);
      const elements = bus.layout_elements || [];
      const editor = $('[data-seat-editor]', host);
      const selectSeat = (index) => { const seat = seats[index]; if (!seat || !editor) return; editor.hidden = false; editor.innerHTML = `<div class="seat-editor-card"><strong>تعديل المقعد ${esc(seat.seat_code)}</strong><div class="form-grid"><div class="field"><label>رقم المقعد</label><input data-seat-code value="${esc(seat.seat_code)}"></div><div class="field"><label>النوع</label><select data-seat-type><option value="regular" ${seat.seat_type==='regular'?'selected':''}>عادي</option><option value="vip" ${seat.seat_type==='vip'?'selected':''}>VIP</option><option value="female_only" ${seat.seat_type==='female_only'?'selected':''}>نساء فقط</option><option value="disabled" ${seat.seat_type==='disabled'?'selected':''}>ذوو الإعاقة</option></select></div><div class="field"><label>الطابق</label><select data-seat-floor><option value="1" ${Number(seat.floor_no||1)===1?'selected':''}>الأول</option><option value="2" ${Number(seat.floor_no||1)===2?'selected':''}>الثاني</option></select></div><div class="field"><label>الدوران</label><select data-seat-rotation><option value="0">0°</option><option value="90" ${Number(seat.rotation)===90?'selected':''}>90°</option><option value="180" ${Number(seat.rotation)===180?'selected':''}>180°</option><option value="270" ${Number(seat.rotation)===270?'selected':''}>270°</option></select></div><label class="check-field"><input type="checkbox" data-seat-active ${Number(seat.is_active)===1?'checked':''}> متاح للحجز</label></div><div class="modal-actions"><button type="button" class="btn btn-primary btn-sm" data-seat-apply>تطبيق</button><button type="button" class="btn btn-danger-outline btn-sm" data-seat-remove>حذف المقعد</button></div></div>`; editor.querySelector('[data-seat-apply]')?.addEventListener('click',()=>{seat.seat_code=String(editor.querySelector('[data-seat-code]').value||'').trim().toUpperCase();seat.seat_type=editor.querySelector('[data-seat-type]').value;seat.floor_no=Number(editor.querySelector('[data-seat-floor]').value);seat.rotation=Number(editor.querySelector('[data-seat-rotation]').value);seat.is_active=editor.querySelector('[data-seat-active]').checked?1:0;editor.hidden=true;render(bus);}); editor.querySelector('[data-seat-remove]')?.addEventListener('click',()=>{seats.splice(index,1);editor.hidden=true;render(bus);}); };
      const selectElement = (index) => { const element = elements[index]; if (!element || !editor) return; editor.hidden = false; editor.innerHTML = `<div class="seat-editor-card"><strong>تعديل العنصر ${esc(element.label_ar || element.element_type)}</strong><div class="form-grid"><div class="field"><label>الاسم</label><input data-element-label value="${esc(element.label_ar || '')}"></div><div class="field"><label>الطابق</label><select data-element-floor><option value="1" ${Number(element.floor_no||1)===1?'selected':''}>الأول</option><option value="2" ${Number(element.floor_no||1)===2?'selected':''}>الثاني</option></select></div><div class="field"><label>العرض</label><input type="number" min="1" max="12" data-element-width value="${Number(element.width_units||2)}"></div><div class="field"><label>الارتفاع</label><input type="number" min="1" max="8" data-element-height value="${Number(element.height_units||1)}"></div><div class="field"><label>الدوران</label><input type="number" step="90" data-element-rotation value="${Number(element.rotation||0)}"></div></div><div class="modal-actions"><button type="button" class="btn btn-primary btn-sm" data-element-apply>تطبيق</button><button type="button" class="btn btn-danger-outline btn-sm" data-element-remove>حذف العنصر</button></div></div>`; editor.querySelector('[data-element-apply]')?.addEventListener('click',()=>{element.label_ar=String(editor.querySelector('[data-element-label]').value||'').trim();element.floor_no=Number(editor.querySelector('[data-element-floor]').value);element.width_units=Number(editor.querySelector('[data-element-width]').value||2);element.height_units=Number(editor.querySelector('[data-element-height]').value||1);element.rotation=Number(editor.querySelector('[data-element-rotation]').value||0);editor.hidden=true;render(bus);}); editor.querySelector('[data-element-remove]')?.addEventListener('click',()=>{elements.splice(index,1);editor.hidden=true;render(bus);}); };
      $$('[data-designer-seat]', host).forEach((button)=>{button.addEventListener('click',()=>selectSeat(Number(button.dataset.seatIndex)));button.addEventListener('dragstart',(event)=>{event.dataTransfer.setData('text/plain',`seat:${button.dataset.seatIndex}`);});});
      $$('[data-designer-element]', host).forEach((elementNode)=>{elementNode.addEventListener('click',()=>selectElement(Number(elementNode.dataset.elementIndex)));elementNode.addEventListener('dragstart',(event)=>{event.dataTransfer.setData('text/plain',`element:${elementNode.dataset.elementIndex}`);});});
      $('[data-layout-grid]', host)?.addEventListener('dragover',(event)=>event.preventDefault());
      $('[data-layout-grid]', host)?.addEventListener('drop',(event)=>{event.preventDefault();const payload=event.dataTransfer.getData('text/plain');const [kind,indexValue]=payload.split(':');const index=Number(indexValue);const grid=event.currentTarget.getBoundingClientRect();const x=Math.max(0,Math.min(11,Math.floor(((event.clientX-grid.left)/grid.width)*12)));const y=Math.max(0,Math.min(29,Math.floor(((event.clientY-grid.top)/grid.height)*30)));if(kind==='seat'&&seats[index]){seats[index].x_position=x;seats[index].y_position=y;seats[index].floor_no=Number(host.dataset.layoutFloor||1);render(bus);}if(kind==='element'&&elements[index]){elements[index].x_position=x;elements[index].y_position=y;elements[index].floor_no=Number(host.dataset.layoutFloor||1);render(bus);}});
      $$('[data-layout-floor]',host).forEach((button)=>button.addEventListener('click',()=>{host.dataset.layoutFloor=button.dataset.layoutFloor;render(bus);}));
      $$('[data-layout-template]',host).forEach((button)=>button.addEventListener('click',()=>{const template=createBusLayoutTemplate(button.dataset.layoutTemplate);seats.splice(0,seats.length,...template.seats);elements.splice(0,elements.length,...template.elements);bus.floor_count=template.floorCount;host.dataset.layoutFloor='1';render(bus);}));
      $('[data-layout-add-seat]',host)?.addEventListener('click',()=>{const next=seats.length+1;const floor=Number(host.dataset.layoutFloor||1);seats.push({id:0,seat_code:`S${next}`,seat_row:Math.floor(seats.length/4)+1,column_code:'A',x_position:0,y_position:Math.floor(seats.length/4),rotation:0,side_code:'left',floor_no:floor,seat_type:'regular',is_active:1});render(bus);});
      $('[data-layout-add-element]',host)?.addEventListener('change',(event)=>{const type=event.target.value;if(!type)return;const floor=Number(host.dataset.layoutFloor||1);elements.push({element_type:type,label_ar:{driver:'السائق',steering:'عجلة القيادة',door:'الباب',aisle:'الممر',stairs:'الدرج',bathroom:'الحمام',exit:'مخرج',standing_area:'مساحة وقوف',custom:'عنصر مخصص'}[type],x_position:type==='door'?10:5,y_position:1,width_units:type==='aisle'?2:type==='standing_area'?4:2,height_units:type==='aisle'?6:1,rotation:0,floor_no:floor});event.target.value='';render(bus);});
      $('[data-layout-save]',host)?.addEventListener('click',async()=>{const status=$('[data-layout-status]',host);try{status.textContent='جارٍ التحقق والحفظ…';const occupied=new Set();for(const seat of seats){const key=`${Number(seat.floor_no||1)}:${Number(seat.x_position||0)}:${Number(seat.y_position||0)}`;if(occupied.has(key))throw new Error(`يوجد تداخل عند المقعد ${seat.seat_code}.`);occupied.add(key);}await api(`admin/buses/${bus.id}/layout`,{method:'PUT',body:JSON.stringify({seats,elements,floor_count:Number(bus.floor_count||1)})});status.textContent='تم حفظ المخطط';showToast('تم حفظ مخطط الباص دون تغيير الحجوزات.','success');const fresh=(await api('admin/seat-management')).buses||[];const updated=fresh.find((item)=>Number(item.id)===Number(bus.id));if(updated)render(updated);}catch(error){status.textContent=error.message||'فشل الحفظ';showToast(error.message||'تعذر حفظ المخطط.','error');}});
    };
    render(selected);
  }
  const loadDashboardPageWithSeats = loadDashboardPage;
  loadDashboardPage = async function(page) {
    if (page !== 'seat_management') return loadDashboardPageWithSeats(page);
    if (!$('#dash-page')) return;
    operationContextCache = null;
    state.dashboardPage = page;
    sessionStorage.setItem('bus-dashboard-page', page);
    $$('#sidebar [data-dash], #sidebar [data-system-setup]').forEach((button) => button.classList.toggle('active', (button.dataset.dash || '') === page));
    const meta = dashboardPageMeta[page];
    $('#template-page-title').textContent = meta[0];
    $('#template-page-breadcrumb').textContent = meta[1];
    const host = $('#dash-page');
    host.innerHTML = empty('يتم تحميل بيانات المقاعد…');
    try { await dashboardSeatManagement(host); } catch (error) { host.innerHTML = empty(error?.message || 'تعذر تحميل إدارة المقاعد.'); showToast(error?.message || 'تعذر تحميل إدارة المقاعد.', 'error'); }
  };
  const dashboardSidebarBase = dashboardSidebar;
  dashboardSidebar = function(active = 'home') {
    const markup = dashboardSidebarBase(active);
    const allowed = role !== 'agent' && (state.user?.roles?.includes('super_admin') || state.user?.permissions?.includes('manage_buses'));
    if (!allowed || markup.includes('data-dash="seat_management"')) return markup;
    const item = `<a href="seats.php" class="template-nav-btn ${active === 'seat_management' ? 'active' : ''}" data-dash="seat_management" title="إدارة المقاعد"><span class="template-nav-icon">▦</span><span class="template-nav-label">إدارة المقاعد</span></a>`;
    window.BusAdminSidebarSearchItems = [...(window.BusAdminSidebarSearchItems || []), {id: 'seat_management', label: 'إدارة المقاعد'}];
    return markup.includes('<a href="trips.php"') ? markup.replace('<a href="trips.php"', `${item}<a href="trips.php"`) : markup.replace('</nav>', `${item}</nav>`);
  };
  const startBootstrap = () => bootstrap().catch((error) => {
    console.error('تعذر تهيئة واجهة المنصة:', error);
    if (root) root.innerHTML = `<section class="card login-gate"><h1>تعذر تحميل الواجهة</h1><p class="muted">${esc(error?.message || 'حدث خطأ غير متوقع.')}</p><button class="btn btn-primary" data-action="retry-bootstrap">إعادة المحاولة</button></section>`;
    $('[data-action="retry-bootstrap"]')?.addEventListener('click', bootstrap);
  });
  window.setTimeout(() => {
    if (role !== 'customer' && root && root.children.length === 0) {
      showRuntimeError(new Error('انتهت مهلة تحميل جلسة الإدارة أو استجابة API.'), 'Bootstrap timeout');
    }
  }, 15000);
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', startBootstrap, { once: true }); else startBootstrap();
})();
