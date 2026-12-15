/* وحدة إدارة إعدادات OTP — صفحة otp_settings.php (مزودون متعددون لكل قناة). */
(() => {
  'use strict';
  const root = document.querySelector('#app[data-admin-page="otp_settings"]');
  if (!root) return;
  const apiBase = document.body.dataset.apiBase || '../api/v1';
  const csrf = document.querySelector('meta[name="csrf-token"]')?.content || '';

  const esc = (value) => String(value ?? '').replace(/[&<>'"]/g, (char) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', "'": '&#039;', '"': '&quot;' }[char]));
  const num = (value, fallback = 0) => (Number.isFinite(Number(value)) ? Number(value) : fallback);

  const routeUrl = (path) => {
    const [route, query = ''] = String(path).split('?');
    return `${apiBase}/index.php?route=${encodeURIComponent(route)}${query ? `&${query}` : ''}`;
  };

  const request = async (path, options = {}) => {
    const response = await fetch(routeUrl(path), {
      credentials: 'same-origin',
      cache: 'no-store',
      ...options,
      headers: { 'Content-Type': 'application/json', 'X-CSRF-Token': csrf, ...(options.headers || {}) },
    });
    const json = await response.json().catch(() => ({}));
    if (!response.ok || json.success === false) throw new Error(json.message || json.error?.message || 'تعذر تنفيذ الطلب.');
    return json.data && typeof json.data === 'object' ? json.data : json;
  };

  const TYPE_META = {
    email: { label: 'البريد الإلكتروني', icon: 'bi-envelope', help: 'إرسال رموز التحقق عبر SMTP أو بريد الخادم.' },
    sms: { label: 'رسائل SMS', icon: 'bi-chat-text', help: 'إرسال رموز التحقق عبر مزود رسائل نصية API.' },
    whatsapp: { label: 'واتساب', icon: 'bi-whatsapp', help: 'إرسال رموز التحقق عبر واتساب للأعمال.' },
  };

  /* ------------------------------ إشعارات ------------------------------ */
  const notify = (message, type = 'info') => {
    let host = document.querySelector('.otp-toast-host');
    if (!host) { host = document.createElement('div'); host.className = 'otp-toast-host'; document.body.appendChild(host); }
    const toast = document.createElement('div');
    toast.className = `otp-toast otp-toast-${type}`;
    const icon = type === 'success' ? 'bi-check-circle' : type === 'error' ? 'bi-exclamation-octagon' : 'bi-info-circle';
    toast.innerHTML = `<i class="bi ${icon}" aria-hidden="true"></i><span>${esc(message)}</span>`;
    host.appendChild(toast);
    requestAnimationFrame(() => toast.classList.add('is-visible'));
    window.setTimeout(() => { toast.classList.remove('is-visible'); window.setTimeout(() => toast.remove(), 260); }, 4600);
  };

  /* ------------------------------ نوافذ منبثقة ------------------------------ */
  const overlay = (title, content, extraClass = '') => {
    const layer = document.createElement('div');
    layer.className = 'modal-backdrop';
    layer.dataset.modalLayer = '1';
    layer.innerHTML = `<section class="modal modal-shell otp-settings-modal ${extraClass}" role="dialog" aria-modal="true" aria-label="${esc(title)}" data-modal-dialog tabindex="-1"><button class="close modal-close" type="button" aria-label="إغلاق"><i class="bi bi-x-lg" aria-hidden="true"></i><span class="sr-only">إغلاق</span></button><div class="modal-content-wrap"><h3>${esc(title)}</h3>${content}</div></section>`;
    const dialog = layer.querySelector('.modal');
    const close = () => {
      layer.remove();
      document.body.classList.remove('modal-open');
      document.documentElement.classList.remove('modal-open');
      document.body.style.removeProperty('overflow');
    };
    layer.querySelector('.modal-close')?.addEventListener('click', close);
    layer.addEventListener('click', (event) => { if (event.target === layer) close(); });
    layer.addEventListener('keydown', (event) => { if (event.key === 'Escape') { event.preventDefault(); close(); } });
    document.body.append(layer);
    document.body.classList.add('modal-open');
    document.documentElement.classList.add('modal-open');
    document.body.style.overflow = 'hidden';
    requestAnimationFrame(() => dialog?.focus());
    return { layer, close };
  };

  /* ------------------------------ حقول النماذج ------------------------------ */
  const field = (label, name, value = '', type = 'text', extra = '') => `<div class="field"><label>${label}</label><input name="${name}" type="${type}" value="${esc(value)}" ${extra}></div>`;
  const selectField = (label, name, options, selected = '') => `<div class="field"><label>${label}</label><select name="${name}">${options.map(([value, text]) => `<option value="${esc(value)}" ${String(selected) === String(value) ? 'selected' : ''}>${esc(text)}</option>`).join('')}</select></div>`;
  const checkField = (label, name, checked, help = '') => `<label class="check-field otp-check-field"><input type="checkbox" name="${name}" value="1" ${checked ? 'checked' : ''}><span><b>${label}</b>${help ? `<small>${esc(help)}</small>` : ''}</span></label>`;
  const passwordField = (label, name, saved, placeholderWhenEmpty) => `<div class="field"><label>${label}</label><input name="${name}" type="password" autocomplete="new-password" value="" placeholder="${esc(saved ? 'محفوظ — اتركه فارغًا للإبقاء عليه' : (placeholderWhenEmpty || 'أدخل القيمة'))}"><small class="otp-field-hint">${saved ? 'لا تُعرض القيمة المحفوظة حفاظًا على الأمان.' : 'لم يتم حفظ قيمة بعد.'}</small></div>`;

  const typeOptions = (selected) => Object.entries(TYPE_META).map(([value, meta]) => [value, meta.label]);

  const providerTypeFields = (type, p = {}) => {
    if (type === 'email') {
      return `<div class="otp-form-grid">
        ${field('خادم SMTP (Host)', 'smtp_host', p.smtp_host || '', 'text', 'dir="ltr" placeholder="smtp.gmail.com"')}
        ${field('منفذ SMTP', 'smtp_port', p.smtp_port || 587, 'number', 'min="1" max="65535"')}
        ${field('اسم مستخدم SMTP', 'smtp_username', p.smtp_username || '', 'text', 'dir="ltr" placeholder="name@gmail.com"')}
        ${passwordField('كلمة مرور SMTP / App Password', 'smtp_password', !!p.has_smtp_password, 'App Password من Google')}
        ${field('البريد الإلكتروني للمرسل', 'from_email', p.from_email || '', 'email', 'dir="ltr" placeholder="name@gmail.com"')}
        ${field('اسم المرسل', 'from_name', p.from_name || 'منصة رحلة')}
        ${selectField('نوع التشفير', 'smtp_encryption', [['tls', 'TLS'], ['ssl', 'SSL'], ['none', 'بدون']], p.smtp_encryption || 'tls')}
      </div>
      <p class="otp-inline-note"><i class="bi bi-info-circle"></i> لـ Gmail فعّل التحقق بخطوتين ثم أنشئ App Password، ولا تستخدم كلمة مرور الحساب العادية.</p>`;
    }
    if (type === 'sms') {
      return `<div class="otp-form-grid">
        ${field('اسم خدمة SMS', 'sms_provider', p.sms_provider || '', 'text', 'placeholder="اسم المزود"')}
        ${field('رابط API', 'api_url', p.api_url || '', 'url', 'dir="ltr" placeholder="https://..."')}
        ${passwordField('API Key', 'api_key', !!p.has_api_key, 'مفتاح المصادقة')}
        ${passwordField('API Secret (عند الحاجة)', 'api_secret', !!p.has_api_secret, 'المفتاح السري')}
        ${field('Sender ID', 'sender_id', p.sender_id || '')}
        ${selectField('HTTP Method', 'http_method', [['POST', 'POST'], ['GET', 'GET']], p.http_method || 'POST')}
        ${selectField('نوع المصادقة', 'auth_type', [['bearer', 'Bearer Token'], ['api_key', 'API Key'], ['bearer_api_key', 'Bearer + API Key'], ['', 'بدون / افتراضي']], p.auth_type || '')}
        ${field('إعدادات الدولة (رموز مفصولة بفواصل)', 'countries', (p.countries || []).join(', '), 'text', 'dir="ltr" placeholder="SA, YE, EG"')}
      </div>`;
    }
    return `<div class="otp-form-grid">
      ${selectField('طريقة التكامل', 'api_scheme', [['meta', 'Meta (WhatsApp Cloud API)'], ['custom', 'مزود متوافق مخصّص']], p.api_scheme || 'meta')}
      ${field('Phone Number ID', 'whatsapp_phone_number_id', p.whatsapp_phone_number_id || '', 'text', 'dir="ltr"')}
      ${field('Business Account ID (عند الحاجة)', 'whatsapp_business_account_id', p.whatsapp_business_account_id || '', 'text', 'dir="ltr"')}
      ${passwordField('Access Token', 'access_token', !!p.has_access_token, 'رمز الوصول الدائم')}
      ${passwordField('App Secret (عند الحاجة)', 'app_secret', !!p.has_app_secret, 'المفتاح السري للتطبيق')}
      ${field('Template Name', 'template_name', p.template_name || '', 'text', 'dir="ltr"')}
      ${field('Language Code', 'language_code', p.language_code || 'ar', 'text', 'dir="ltr" placeholder="ar"')}
      ${field('رابط API (اختياري لـ Meta)', 'api_url', p.api_url || '', 'url', 'dir="ltr" placeholder="https://graph.facebook.com/..."')}
      ${selectField('نوع المصادقة', 'auth_type', [['bearer', 'Bearer Token'], ['api_key', 'API Key'], ['bearer_api_key', 'Bearer + API Key'], ['', 'افتراضي (Bearer)']], p.auth_type || '')}
    </div>`;
  };

  const commonProviderFields = (p = {}) => `<div class="otp-form-grid otp-provider-common">
    ${field('ترتيب العرض', 'sort_order', p.sort_order || 0, 'number', 'min="0" max="9999"')}
    ${field('مهلة الاتصال (ثوانٍ)', 'connection_timeout', p.connection_timeout || 15, 'number', 'min="5" max="60"')}
    ${checkField('تعيين كمزود افتراضي لهذه القناة', 'is_default', num(p.is_default) === 1)}
    ${checkField('المزود مفعّل', 'is_enabled', num(p.is_enabled) === 1)}
  </div>`;

  const providerFormBody = (row = null) => {
    const isEdit = row !== null;
    const type = isEdit ? row.provider_type : 'email';
    return `<form id="otp-provider-form" class="otp-provider-form" data-editing="${isEdit ? row.id : ''}">
      <div class="otp-form-grid">
        ${field('اسم المزود', 'name', isEdit ? row.name : '', 'text', 'required placeholder="مثال: Gmail الرئيسي"')}
        <div class="field"><label>نوع المزود</label><select name="provider_type" id="otp-provider-type" ${isEdit ? 'disabled' : ''}>
          ${typeOptions(type).map(([value, text]) => `<option value="${value}" ${value === type ? 'selected' : ''}>${esc(text)}</option>`).join('')}
        </select>${isEdit ? '<small class="otp-field-hint">لا يمكن تغيير نوع المزود بعد الإنشاء؛ أنشئ مزودًا جديدًا عند الحاجة.</small>' : ''}</div>
      </div>
      <div class="otp-provider-type-fields" data-otp-type-fields>${providerTypeFields(type, isEdit ? row : {})}</div>
      <div class="otp-provider-common-wrap"><h4>إعدادات عامة للمزود</h4>${commonProviderFields(isEdit ? row : {})}</div>
      <div class="modal-actions"><button class="btn btn-primary" type="submit"><i class="bi bi-check2-circle"></i> ${isEdit ? 'حفظ التعديلات' : 'إضافة المزود'}</button><span class="settings-save-status" data-otp-provider-status>جاهز للحفظ</span></div>
    </form>`;
  };

  const generalFormBody = (general = {}) => `<form id="otp-general-form">
    <div class="otp-form-grid">
      ${checkField('تفعيل نظام OTP', 'enabled', num(general.enabled) === 1, 'التحكم في تفعيل التحقق بخطوة واحدة عبر كل القنوات.')}
    </div>
    <fieldset class="otp-form-section"><legend><i class="bi bi-hash"></i> إعدادات التحقق من الرمز</legend><div class="otp-form-grid">
      ${field('طول رمز OTP', 'code_length', general.code_length || 6, 'number', 'min="4" max="8" required')}
      ${field('مدة صلاحية الرمز (دقائق)', 'ttl_minutes', general.ttl_minutes || 5, 'number', 'min="1" max="60" required')}
      ${field('الحد الأقصى لمحاولات التحقق', 'max_attempts', general.max_attempts || 5, 'number', 'min="1" max="10" required')}
    </div></fieldset>
    <fieldset class="otp-form-section"><legend><i class="bi bi-speedometer2"></i> ضبط الإرسال والحظر</legend><div class="otp-form-grid">
      ${field('فترة الانتظار قبل إعادة الإرسال (ثوانٍ)', 'resend_after_seconds', general.resend_after_seconds || 60, 'number', 'min="15" max="3600" required')}
      ${field('الحد الأقصى لطلبات الإرسال في الساعة', 'max_sends_per_hour', general.max_sends_per_hour || 5, 'number', 'min="1" max="50" required')}
      ${field('الحد الأقصى لطلبات الإرسال في اليوم', 'max_sends_per_day', general.max_sends_per_day || 20, 'number', 'min="1" max="200" required')}
      ${field('مدة حظر المستخدم بعد تجاوز المحاولات (دقائق)', 'lockout_minutes', general.lockout_minutes || 15, 'number', 'min="1" max="1440" required')}
    </div></fieldset>
    <fieldset class="otp-form-section"><legend><i class="bi bi-broadcast"></i> القنوات المسموح بها</legend><div class="otp-channels-grid">
      ${checkField('واتساب', 'whatsapp_enabled', num(general.whatsapp_enabled) === 1, 'يتطلب مزود واتساب مفعّلًا.')}
      ${checkField('رسائل SMS', 'sms_enabled', num(general.sms_enabled) === 1, 'يتطلب مزود SMS مفعّلًا.')}
      ${checkField('البريد الإلكتروني', 'email_enabled', num(general.email_enabled) === 1, 'يتطلب مزود بريد مفعّلًا.')}
    </div>
    <div class="otp-form-grid otp-fields-spaced">
      ${selectField('القناة الافتراضية', 'default_channel', [['', 'تلقائي (حسب أول قناة متاحة)'], ['whatsapp', 'واتساب'], ['sms', 'رسائل SMS'], ['email', 'البريد الإلكتروني']], general.default_channel || '')}
    </div></fieldset>
    <div class="modal-actions"><button class="btn btn-primary" type="submit"><i class="bi bi-check2-circle"></i> حفظ الإعدادات العامة</button><span class="settings-save-status" data-otp-general-status>جاهز للحفظ</span></div>
  </form>`;

  const testSendBody = () => `<form id="otp-test-form">
    <div class="otp-form-grid">
      ${selectField('قناة الإرسال', 'channel', [['email', 'البريد الإلكتروني'], ['sms', 'رسائل SMS'], ['whatsapp', 'واتساب']], 'email')}
      ${field('البريد الإلكتروني أو رقم الهاتف', 'destination', '', 'text', 'required dir="ltr" placeholder="name@example.com أو +9677xxxxxxx"')}
    </div>
    <p class="otp-inline-note"><i class="bi bi-info-circle"></i> يُرسل رمز تحقق حقيقي عبر المزود الافتراضي للقناة المختارة. تأكد من تفعيل القناة وتجهيز مزودها أولًا.</p>
    <div class="modal-actions"><button class="btn btn-primary" type="submit"><i class="bi bi-send"></i> إرسال الرمز</button><span class="settings-save-status" data-otp-test-status>جاهز للإرسال</span></div>
  </form>`;

  /* ------------------------------ بطاقة المزود ------------------------------ */
  const providerCard = (row) => {
    const meta = TYPE_META[row.provider_type] || TYPE_META.email;
    const ready = num(row.configured) === 1;
    const enabled = num(row.is_enabled) === 1;
    const isDefault = num(row.is_default) === 1;
    const badges = [
      `<span class="status ${enabled ? 'active' : 'pending'}">${enabled ? 'مفعّل' : 'معطّل'}</span>`,
      isDefault ? '<span class="status active otp-badge-default"><i class="bi bi-star-fill" aria-hidden="true"></i> افتراضي</span>' : '',
    ].join('');
    const secretState = meta === TYPE_META.email ? (row.has_smtp_password ? 'كلمة مرور محفوظة' : 'كلمة مرور غير محفوظة')
      : row.provider_type === 'sms' ? (row.has_api_key ? 'مفتاح محفوظ' : 'مفتاح غير محفوظ')
      : (row.has_access_token ? 'رمز وصول محفوظ' : 'رمز وصول غير محفوظ');
    return `<article class="otp-provider-card ${enabled ? 'is-enabled' : ''}" data-provider-id="${num(row.id)}">
      <header class="otp-provider-card-head">
        <span class="otp-provider-icon otp-type-${row.provider_type}"><i class="bi ${meta.icon}" aria-hidden="true"></i></span>
        <div class="otp-provider-title"><strong>${esc(row.name)}</strong><span class="otp-type-badge">${esc(meta.label)}</span></div>
        <div class="otp-provider-badges">${badges}</div>
      </header>
      <div class="otp-provider-meta">
        <span><i class="bi bi-plug" aria-hidden="true"></i> ${ready ? 'مكتمل الإعداد' : 'ناقص الإعداد'}</span>
        <span><i class="bi bi-key" aria-hidden="true"></i> ${secretState}</span>
        <span><i class="bi bi-stopwatch" aria-hidden="true"></i> مهلة ${num(row.connection_timeout, 15)}ث</span>
      </div>
      <div class="otp-provider-actions">
        <button type="button" class="btn btn-outline btn-sm" data-otp-action="edit" data-otp-id="${num(row.id)}"><i class="bi bi-pencil"></i> تعديل</button>
        <button type="button" class="btn btn-outline btn-sm" data-otp-action="test" data-otp-id="${num(row.id)}"><i class="bi bi-send-check"></i> اختبار الاتصال</button>
        <button type="button" class="btn btn-outline btn-sm" data-otp-action="toggle" data-otp-id="${num(row.id)}" data-otp-enabled="${enabled ? 1 : 0}"><i class="bi ${enabled ? 'bi-pause-circle' : 'bi-play-circle'}"></i> ${enabled ? 'تعطيل' : 'تفعيل'}</button>
        ${isDefault ? '' : `<button type="button" class="btn btn-outline btn-sm" data-otp-action="default" data-otp-id="${num(row.id)}"><i class="bi bi-star"></i> تعيين افتراضي</button>`}
        <button type="button" class="btn btn-outline btn-sm otp-danger" data-otp-action="delete" data-otp-id="${num(row.id)}" data-otp-name="${esc(row.name)}"><i class="bi bi-trash"></i> حذف</button>
      </div>
    </article>`;
  };

  const providerGroups = (items) => {
    if (!items.length) {
      return `<div class="otp-empty-state"><i class="bi bi-shield-slash"></i><p>لا يوجد أي مزود OTP مُعرّف بعد.</p><button type="button" class="btn btn-primary" data-otp-add-provider><i class="bi bi-plus-lg"></i> إضافة مزود OTP</button></div>`;
    }
    return Object.keys(TYPE_META).map((type) => {
      const group = items.filter((item) => item.provider_type === type);
      if (!group.length) return '';
      const meta = TYPE_META[type];
      return `<section class="otp-provider-group"><header class="otp-provider-group-head"><span class="otp-provider-group-title"><i class="bi ${meta.icon}" aria-hidden="true"></i> ${esc(meta.label)} <b>${group.length}</b></span><small>${esc(meta.help)}</small></header><div class="otp-provider-cards">${group.map(providerCard).join('')}</div></section>`;
    }).join('');
  };

  /* ------------------------------ السجل ------------------------------ */
  const formatDate = (value) => {
    if (!value) return '—';
    const date = new Date(String(value).replace(' ', 'T'));
    if (Number.isNaN(date.getTime())) return esc(value);
    return esc(date.toLocaleString('ar', { dateStyle: 'short', timeStyle: 'short' }));
  };
  const logsTable = (rows) => {
    if (!rows.length) return `<tr><td colspan="6">لا توجد عمليات OTP مسجّلة بعد.</td></tr>`;
    return rows.map((item) => `<tr>
      <td dir="ltr">${esc(item.destination || '')}</td>
      <td>${esc(item.channel_label || item.channel || '')}</td>
      <td>${esc(item.status_label || item.status || '')}</td>
      <td>${esc(item.attempts)}/${esc(item.send_count)}</td>
      <td>${formatDate(item.created_at)}</td>
      <td>${formatDate(item.expires_at)}</td>
    </tr>`).join('');
  };

  /* ------------------------------ الرسم الكامل ------------------------------ */
  const render = async (host) => {
    if (!host) return;
    host.innerHTML = `<div class="otp-loading"><span class="otp-spinner" aria-hidden="true"></span> جارٍ تحميل إعدادات OTP…</div>`;
    let data;
    let logs = [];
    try {
      data = await request('admin/otp-settings');
      const logsResponse = await request('admin/otp-logs?limit=50').catch(() => ({ items: [] }));
      logs = logsResponse.items || [];
    } catch (error) {
      host.innerHTML = `<section class="panel"><div class="panel-body otp-error-state"><i class="bi bi-exclamation-octagon"></i><p>${esc(error.message)}</p></div></section>`;
      return;
    }
    const items = data.items || [];
    const general = data.general || {};
    const secretReady = !!data.secret_storage_configured;

    host.innerHTML = `
      <div class="dash-title otp-admin-header">
        <div>
          <h2>إدارة إعدادات OTP</h2>
          <p>إدارة مزودي التحقق بخطوة واحدة عبر البريد الإلكتروني ورسائل SMS وواتساب، وضبط سياسات الرمز والقنوات.</p>
        </div>
        <div class="otp-admin-actions">
          <button type="button" class="btn btn-outline" data-otp-send-test><i class="bi bi-send-check"></i> إرسال رمز تجريبي</button>
          <button type="button" class="btn btn-outline" data-otp-open-general><i class="bi bi-sliders2"></i> الإعدادات العامة لـ OTP</button>
          <button type="button" class="btn btn-primary" data-otp-add-provider><i class="bi bi-plus-lg"></i> إضافة مزود</button>
        </div>
      </div>
      ${secretReady ? '' : '<section class="panel"><div class="panel-body otp-warning-state"><i class="bi bi-shield-exclamation"></i><p>لم يتم إعداد مفتاح تشفير الأسرار، لذلك لن يمكن حفظ كلمات المرور ومفاتيح API بشكل آمن.</p></div></section>'}
      <section class="panel"><div class="panel-head"><div><h3>مزودو OTP</h3><span class="muted">مزودون متعددون لكل قناة، ويُستخدم المزود الافتراضي عند الإرسال.</span></div></div>
        <div class="panel-body">${providerGroups(items)}</div></section>
      <section class="panel"><div class="panel-head"><div><h3>سجل عمليات OTP</h3><span class="muted">لا يتم تخزين الرمز أو عرضه في السجل.</span></div></div>
        <div class="panel-body"><div class="table-scroll"><table class="data-table"><thead><tr><th>الهاتف/البريد</th><th>القناة</th><th>الحالة</th><th>المحاولات</th><th>الإنشاء</th><th>الانتهاء</th></tr></thead><tbody>${
          logsTable(logs)
        }</tbody></table></div></div></section>`;

    bindPage(host, data);
  };

  /* ------------------------------ تفاعلات ------------------------------ */
  const bindPage = (host, data) => {
    host.querySelectorAll('[data-otp-add-provider]').forEach((button) => button.addEventListener('click', () => openProviderModal(host, null)));
    host.querySelector('[data-otp-send-test]')?.addEventListener('click', () => openTestModal(host));
    host.querySelector('[data-otp-open-general]')?.addEventListener('click', () => openGeneralModal(host, data.general || {}));

    host.querySelectorAll('[data-otp-action]').forEach((button) => button.addEventListener('click', async () => {
      const id = num(button.dataset.otpId);
      const row = (data.items || []).find((item) => num(item.id) === id) || null;
      const action = button.dataset.otpAction;
      if (action === 'edit' && row) return openProviderModal(host, row);
      button.disabled = true;
      try {
        if (action === 'test') {
          const result = await request(`admin/otp-providers/${id}/test`, { method: 'POST', body: '{}' });
          notify(result.message || 'اكتمل اختبار الاتصال.', result.ok ? 'success' : 'error');
        } else if (action === 'toggle') {
          const next = button.dataset.otpEnabled === '1' ? 0 : 1;
          await request(`admin/otp-providers/${id}/status`, { method: 'PUT', body: JSON.stringify({ is_enabled: next }) });
          notify(next ? 'تم تفعيل المزود.' : 'تم تعطيل المزود.', 'success');
          await render(host);
        } else if (action === 'default') {
          await request(`admin/otp-providers/${id}/default`, { method: 'POST', body: '{}' });
          notify('تم تعيين المزود كافتراضي لهذه القناة.', 'success');
          await render(host);
        } else if (action === 'delete') {
          if (!window.confirm(`سيتم حذف المزود «${button.dataset.otpName}» نهائيًا. هل تريد المتابعة؟`)) { button.disabled = false; return; }
          await request(`admin/otp-providers/${id}`, { method: 'DELETE' });
          notify('تم حذف المزود.', 'success');
          await render(host);
        }
      } catch (error) {
        notify(error.message, 'error');
      } finally {
        button.disabled = false;
      }
    }));
  };

  const openProviderModal = (host, row) => {
    const isEdit = row !== null;
    const modal = overlay(isEdit ? `تعديل مزود: ${row.name}` : 'إضافة مزود OTP', providerFormBody(row), 'otp-provider-modal');
    const form = modal.layer.querySelector('#otp-provider-form');
    const typeSelect = form.querySelector('#otp-provider-type');
    const fieldsHost = form.querySelector('[data-otp-type-fields]');
    if (!isEdit) {
      typeSelect?.addEventListener('change', () => { fieldsHost.innerHTML = providerTypeFields(typeSelect.value, {}); });
    }
    form.addEventListener('submit', async (event) => {
      event.preventDefault();
      const status = form.querySelector('[data-otp-provider-status]');
      const submit = form.querySelector('button[type="submit"]');
      submit.disabled = true;
      if (status) status.textContent = 'جارٍ الحفظ…';
      const body = Object.fromEntries(new FormData(form));
      body.provider_type = typeSelect.value;
      ['is_enabled', 'is_default'].forEach((key) => { body[key] = form.querySelector(`[name="${key}"]`)?.checked === true; });
      ['sort_order', 'connection_timeout', 'smtp_port'].forEach((key) => { if (body[key] !== undefined) body[key] = num(body[key]); });
      const countries = String(body.countries || '').trim();
      body.countries = countries ? countries.split(/[\s,]+/).filter(Boolean) : [];
      try {
        if (isEdit) {
          await request(`admin/otp-providers/${row.id}`, { method: 'PUT', body: JSON.stringify(body) });
          notify('تم حفظ تعديلات المزود.', 'success');
        } else {
          await request('admin/otp-providers', { method: 'POST', body: JSON.stringify(body) });
          notify('تمت إضافة المزود.', 'success');
        }
        modal.close();
        await render(host);
      } catch (error) {
        if (status) status.textContent = 'فشل الحفظ';
        notify(error.message, 'error');
      } finally {
        submit.disabled = false;
      }
    });
  };

  const openGeneralModal = (host, general) => {
    const modal = overlay('الإعدادات العامة لـ OTP', generalFormBody(general), 'otp-general-modal');
    const form = modal.layer.querySelector('#otp-general-form');
    form.addEventListener('submit', async (event) => {
      event.preventDefault();
      const status = form.querySelector('[data-otp-general-status]');
      const submit = form.querySelector('button[type="submit"]');
      submit.disabled = true;
      if (status) status.textContent = 'جارٍ الحفظ…';
      const formData = new FormData(form);
      const body = Object.fromEntries(formData);
      ['enabled', 'whatsapp_enabled', 'sms_enabled', 'email_enabled'].forEach((key) => { body[key] = formData.get(key) === '1'; });
      ['code_length', 'ttl_minutes', 'resend_after_seconds', 'max_attempts', 'max_sends_per_hour', 'max_sends_per_day', 'lockout_minutes'].forEach((key) => { body[key] = num(body[key]); });
      try {
        await request('admin/otp-settings', { method: 'PUT', body: JSON.stringify(body) });
        notify('تم حفظ الإعدادات العامة لـ OTP.', 'success');
        modal.close();
        await render(host);
      } catch (error) {
        if (status) status.textContent = 'فشل الحفظ';
        notify(error.message, 'error');
      } finally {
        submit.disabled = false;
      }
    });
  };

  const openTestModal = (host) => {
    const modal = overlay('إرسال رمز OTP تجريبي', testSendBody(), 'otp-test-modal');
    const form = modal.layer.querySelector('#otp-test-form');
    form.addEventListener('submit', async (event) => {
      event.preventDefault();
      const status = form.querySelector('[data-otp-test-status]');
      const submit = form.querySelector('button[type="submit"]');
      submit.disabled = true;
      if (status) status.textContent = 'جارٍ الإرسال…';
      const body = Object.fromEntries(new FormData(form));
      body.destination = String(body.destination || '').trim();
      try {
        await request('admin/otp-test', { method: 'POST', body: JSON.stringify(body) });
        notify(body.channel === 'email' ? 'تم إرسال رمز تحقق تجريبي، تحقّق من بريدك الإلكتروني.' : 'تم إرسال رمز تحقق تجريبي، تحقّق من جهازك.', 'success');
        modal.close();
        await render(host);
      } catch (error) {
        if (status) status.textContent = 'فشل الإرسال';
        notify(error.message, 'error');
      } finally {
        submit.disabled = false;
      }
    });
  };

  window.RihlaOtpSettings = { render };
})();
