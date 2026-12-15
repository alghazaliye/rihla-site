/* وحدة إدارة إعدادات OTP — صفحة otp_settings.php (مزودون متعددون لكل قناة). */
(() => {
  'use strict';
  const root = document.querySelector('#app[data-admin-page="otp_settings"]');
  if (!root) return;
  const apiBase = document.body.dataset.apiBase || '../api/v1';
  const csrf = document.querySelector('meta[name="csrf-token"]')?.content || '';

  const esc = (value) => String(value ?? '').replace(/[&<>'"]/g, (char) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', "'": '&#039;', '"': '&quot;' }[char]));
  const num = (value, fallback = 0) => (Number.isFinite(Number(value)) ? Number(value) : fallback);
  /** قراءة ملف محلي وتحويله إلى base64 (بدون بادئة data URL). */
  const readFileBase64 = (file) => new Promise((resolve, reject) => {
    const reader = new FileReader();
    reader.onload = () => { const result = String(reader.result || ''); resolve(result.includes(',') ? result.slice(result.indexOf(',') + 1) : result); };
    reader.onerror = () => reject(new Error('تعذّر قراءة الملف المحدد.'));
    reader.readAsDataURL(file);
  });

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

  /** مفتاح لوحة المخطط: ertiqasoft أو generic. */
  const ertiqSchemeKey = (scheme) => (String(scheme || '').toLowerCase() === 'ertiqasoft' ? 'ertiqasoft' : 'generic');

  /** لوحة حقول المخطط (تُبدَّل حسب اختيار «طريقة التكامل»). */
  const schemePanel = (key, active, inner) => `<div class="otp-scheme-panel" data-scheme-panel="${key}" ${active === key ? '' : 'hidden'}>${inner}</div>`;

  /** حقول تكامل Ertiqa Soft داخل نموذج إضافة المزود (تُعرض قيم القناة المختارة فقط). */
  const ertiqProviderSchemeFields = (channel = 'sms') => {
    const account = ertiqData.account || {};
    const wa = ertiqData.whatsapp || {};
    const sms = ertiqData.sms || {};
    const waFields = `<fieldset class="otp-form-section"><legend><i class="bi bi-whatsapp" aria-hidden="true"></i> قيم إرسال واتساب (تُحدَّد بعد تأكيد المزود)</legend><div class="otp-form-grid">
        ${field('قيمة Id لرسائل واتساب', 'whatsapp_send_id', wa.send_id ?? '', 'number', 'min="0"')}
        ${field('قيمة DestType', 'whatsapp_dest_type', wa.dest_type ?? '', 'number', 'min="0"')}
        ${field('معرّف الجلسة (instanceId)', 'whatsapp_instance_id', wa.instance_id ?? '', 'number', 'min="0"')}
      </div></fieldset>`;
    const smsFields = `<fieldset class="otp-form-section"><legend><i class="bi bi-chat-text" aria-hidden="true"></i> قيم إرسال SMS</legend><div class="otp-form-grid">
        ${field('قيمة Id لرسائل SMS', 'sms_send_id', sms.send_id ?? '', 'number', 'min="0"')}
      </div></fieldset>`;
    // قيم القناة غير المعروضة تُحفظ كما هي عبر حقول مخفية حتى لا تُفقد عند حفظ القناة الحالية.
    const keepWa = `<input type="hidden" name="whatsapp_send_id" value="${esc(wa.send_id ?? '')}"><input type="hidden" name="whatsapp_dest_type" value="${esc(wa.dest_type ?? '')}"><input type="hidden" name="whatsapp_instance_id" value="${esc(wa.instance_id ?? '')}">`;
    const keepSms = `<input type="hidden" name="sms_send_id" value="${esc(sms.send_id ?? '')}">`;
    const sendFields = channel === 'whatsapp' ? waFields + keepSms : smsFields + keepWa;
    const note = channel === 'whatsapp'
      ? 'مخطط Ertiqa Soft يشترك في بيانات الدخول بين القناتين؛ بعد الحفظ أكمل تسجيل الدخول وربط QR من قسم «تكامل مزوّد Ertiqa Soft» أسفل الصفحة.'
      : 'مخطط Ertiqa Soft يشترك في بيانات الدخول بين القناتين؛ بعد الحفظ أكمل تسجيل الدخول من قسم «تكامل مزوّد Ertiqa Soft» أسفل الصفحة.';
    return `
      <div class="otp-form-grid">
        ${field('اسم المستخدم', 'ertiq_username', account.username || '', 'text', 'autocomplete="off"')}
        <div class="field"><label>كلمة المرور</label><input name="ertiq_password" type="password" autocomplete="new-password" value="" placeholder="${account.has_password ? 'محفوظة — اتركها فارغة للإبقاء عليها' : 'أدخل كلمة المرور'}"><small class="otp-field-hint">${account.has_password ? 'لا تُعرض القيمة المحفوظة حفاظًا على الأمان.' : 'لم يتم حفظ كلمة مرور بعد.'}</small></div>
        ${field('عنوان API الأساسي', 'ertiq_base_url', account.base_url || 'https://wsm.ertiqasoft.net/api/', 'text', 'dir="ltr"')}
        ${field('مهلة الاتصال (ثوانٍ)', 'ertiq_timeout', num(account.connection_timeout, 20), 'number', 'min="5" max="60"')}
      </div>
      ${sendFields}
      <p class="otp-inline-note"><i class="bi bi-info-circle" aria-hidden="true"></i> ${note}</p>`;
  };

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
      const scheme = ertiqSchemeKey(p.api_scheme);
      const generic = `<div class="otp-form-grid">
        ${field('اسم خدمة SMS', 'sms_provider', p.sms_provider || '', 'text', 'placeholder="اسم المزود"')}
        ${field('رابط API', 'api_url', p.api_url || '', 'url', 'dir="ltr" placeholder="https://..."')}
        ${passwordField('API Key', 'api_key', !!p.has_api_key, 'مفتاح المصادقة')}
        ${passwordField('API Secret (عند الحاجة)', 'api_secret', !!p.has_api_secret, 'المفتاح السري')}
        ${field('Sender ID', 'sender_id', p.sender_id || '')}
        ${selectField('HTTP Method', 'http_method', [['POST', 'POST'], ['GET', 'GET']], p.http_method || 'POST')}
        ${selectField('نوع المصادقة', 'auth_type', [['bearer', 'Bearer Token'], ['api_key', 'API Key'], ['bearer_api_key', 'Bearer + API Key'], ['', 'بدون / افتراضي']], p.auth_type || '')}
        ${field('إعدادات الدولة (رموز مفصولة بفواصل)', 'countries', (p.countries || []).join(', '), 'text', 'dir="ltr" placeholder="SA, YE, EG"')}
      </div>`;
      return `
        ${selectField('طريقة التكامل', 'api_scheme', [['', 'مزود SMS عام (API)'], ['ertiqasoft', 'Ertiqa Soft']], scheme === 'ertiqasoft' ? 'ertiqasoft' : '')}
        ${schemePanel('generic', scheme, generic)}
        ${schemePanel('ertiqasoft', scheme, ertiqProviderSchemeFields('sms'))}`;
    }
    const scheme = ertiqSchemeKey(p.api_scheme);
    const waChoice = scheme === 'ertiqasoft' ? 'ertiqasoft' : (String(p.api_scheme || '').toLowerCase() === 'custom' ? 'custom' : 'meta');
    const generic = `<div class="otp-form-grid">
      ${field('Phone Number ID', 'whatsapp_phone_number_id', p.whatsapp_phone_number_id || '', 'text', 'dir="ltr"')}
      ${field('Business Account ID (عند الحاجة)', 'whatsapp_business_account_id', p.whatsapp_business_account_id || '', 'text', 'dir="ltr"')}
      ${passwordField('Access Token', 'access_token', !!p.has_access_token, 'رمز الوصول الدائم')}
      ${passwordField('App Secret (عند الحاجة)', 'app_secret', !!p.has_app_secret, 'المفتاح السري للتطبيق')}
      ${field('Template Name', 'template_name', p.template_name || '', 'text', 'dir="ltr"')}
      ${field('Language Code', 'language_code', p.language_code || 'ar', 'text', 'dir="ltr" placeholder="ar"')}
      ${field('رابط API (اختياري لـ Meta)', 'api_url', p.api_url || '', 'url', 'dir="ltr" placeholder="https://graph.facebook.com/..."')}
      ${selectField('نوع المصادقة', 'auth_type', [['bearer', 'Bearer Token'], ['api_key', 'API Key'], ['bearer_api_key', 'Bearer + API Key'], ['', 'افتراضي (Bearer)']], p.auth_type || '')}
    </div>`;
    return `
      ${selectField('طريقة التكامل', 'api_scheme', [['meta', 'Meta (WhatsApp Cloud API)'], ['ertiqasoft', 'Ertiqa Soft'], ['custom', 'مزود متوافق مخصّص']], waChoice)}
      ${schemePanel('generic', scheme, generic)}
      ${schemePanel('ertiqasoft', scheme, ertiqProviderSchemeFields('whatsapp'))}`;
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
      <div class="otp-provider-common-wrap" data-otp-common-wrap><h4>إعدادات عامة للمزود</h4>${commonProviderFields(isEdit ? row : {})}</div>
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

  /* ------------------------------ قوالب الرسائل ------------------------------ */
  const TEMPLATE_TAGS = ['{OTP_CODE}', '{EXPIRY_MINUTES}', '{BRAND}', '{TAGLINE}', '{SENDER}', '{YEAR}', '{HEADING}', '{INTRO}', '{FOOTER}'];
  const TEMPLATE_TAGS_HINT = TEMPLATE_TAGS.map((tag) => `<code>${tag}</code>`).join(' ');
  /** نصوص تجريبية مطابقة للقيم الافتراضية على الخادم (OtpService::templateDefaults). */
  const TEMPLATE_SAMPLES = {
    email_template_subject: 'تأكيد هويتك | {BRAND}',
    email_template_heading: 'تأكيد هويتك',
    email_template_intro: 'مرحبًا بك في {BRAND} 🚌 استخدم رمز التحقق التالي لإكمال عمليتك بأمان، ولا تشاركه مع أي شخص.',
    email_template_footer: 'رحلتك تبدأ معنا. لأي استفسار، تواصل مع فريق دعم {BRAND}.',
    whatsapp_template_body: 'مرحباً بك في {BRAND} 🚌\n\nرمز التحقق الخاص بك هو:\n\n{OTP_CODE}\n\n⏱ صالح لمدة {EXPIRY_MINUTES} دقائق.\n\nلا تشارك هذا الرمز مع أي شخص.\n\nفريق {BRAND}\n{TAGLINE}',
  };

  /** شريط أزرار إدراج الوسوم في حقل معيّن. */
  const tagChips = (target) => `<div class="otp-tag-chips" aria-label="إدراج وسم"><span class="otp-tag-chips-label">إدراج وسم:</span>${TEMPLATE_TAGS.map((tag) => `<button type="button" class="otp-tag-chip" data-otp-insert="${esc(tag)}" data-otp-target="${esc(target)}">${esc(tag)}</button>`).join('')}</div>`;

  /** حقل قالب (سطر واحد أو متعدّد) مع زر استعادة الافتراضي وأزرار الوسوم. */
  const templateFieldRow = (label, name, value, sample, hint, rows) => {
    const control = rows
      ? `<textarea id="otp-tpl-${name}" name="${name}" rows="${rows}" dir="auto" placeholder="${esc(sample)}">${esc(value)}</textarea>`
      : `<input id="otp-tpl-${name}" name="${name}" type="text" value="${esc(value)}" placeholder="${esc(sample)}" dir="auto">`;
    return `<div class="field otp-template-field">
      <div class="otp-template-field-head">
        <label for="otp-tpl-${name}">${label}</label>
        <button type="button" class="otp-mini-btn" data-otp-reset-default="${esc(name)}"><i class="bi bi-arrow-counterclockwise" aria-hidden="true"></i> استعادة الافتراضي</button>
      </div>
      ${control}
      <small class="otp-field-hint">${hint}</small>
      ${tagChips(name)}
    </div>`;
  };

  const templateSummary = (general = {}) => {
    const emailOn = num(general.email_template_enabled) === 1;
    const waOn = num(general.whatsapp_template_enabled) === 1;
    const clip = (text, max = 90) => { const value = String(text ?? ''); return value.length > max ? `${value.slice(0, max)}…` : value; };
    const intro = String(general.email_template_intro || TEMPLATE_SAMPLES.email_template_intro);
    const footer = String(general.email_template_footer || TEMPLATE_SAMPLES.email_template_footer);
    const waFirst = String(general.whatsapp_template_body || TEMPLATE_SAMPLES.whatsapp_template_body).split('\n')[0];
    return `<article class="otp-template-card">
      <header><span class="otp-provider-icon otp-type-email"><i class="bi bi-envelope" aria-hidden="true"></i></span><div><strong>قالب البريد الإلكتروني</strong><span class="otp-type-badge">${emailOn ? 'مخصّص مفعّل' : 'افتراضي'}</span></div></header>
      <p class="otp-template-line"><b>العنوان:</b> ${esc(general.email_template_subject || TEMPLATE_SAMPLES.email_template_subject)}</p>
      <p class="otp-template-line"><b>الترحيب:</b> ${esc(clip(intro))}</p>
      <p class="otp-template-line"><b>التذييل:</b> ${esc(clip(footer))}</p>
      <p class="otp-template-line"><b>اسم المرسل:</b> ${esc(general.sender_name || 'اسم الموقع من الإعدادات')}</p>
    </article>
    <article class="otp-template-card">
      <header><span class="otp-provider-icon otp-type-whatsapp"><i class="bi bi-whatsapp" aria-hidden="true"></i></span><div><strong>قالب واتساب</strong><span class="otp-type-badge">${waOn ? 'مخصّص مفعّل' : 'افتراضي'}</span></div></header>
      <p class="otp-template-line"><b>بداية الرسالة:</b> ${esc(clip(waFirst))}</p>
      <p class="otp-template-line"><b>الرمز:</b> يُعرض في سطر مستقل ليسهل نسخه يدويًا.</p>
    </article>`;
  };

  const templatesFormBody = (general = {}) => `<form id="otp-templates-form" class="otp-templates-form">
    <div class="otp-tabs" role="tablist">
      <button type="button" class="otp-tab is-active" data-otp-tab="email" role="tab"><i class="bi bi-envelope"></i> قالب البريد الإلكتروني</button>
      <button type="button" class="otp-tab" data-otp-tab="whatsapp" role="tab"><i class="bi bi-whatsapp"></i> قالب واتساب</button>
    </div>

    <div class="otp-tab-panel" data-otp-panel="email">
      <fieldset class="otp-form-section"><legend><i class="bi bi-sliders"></i> التحكم العام بالقالب</legend>
        <div class="otp-form-grid">
          ${checkField('تفعيل القالب المخصّص للبريد', 'email_template_enabled', num(general.email_template_enabled) === 1, 'عند التعطيل يُستخدم القالب الافتراضي المدمج بالهوية.')}
          ${selectField('نمط القالب', 'email_template_style', [['brand', 'هوية رِحلة'], ['minimal', 'بسيط'], ['classic', 'كلاسيكي']], general.email_template_style || 'brand')}
          ${field('اسم المرسل الظاهر', 'sender_name', general.sender_name || '', 'text', 'placeholder="فريق رِحلة"')}
          <div class="field"><label>لون الهوية (اختياري)</label><div class="otp-color-row"><input type="color" name="brand_color_picker" value="${esc(/^#[0-9a-f]{6}$/i.test(general.brand_color || '') ? general.brand_color : '#174a7e')}"><input type="text" name="brand_color" value="${esc(general.brand_color || '')}" dir="ltr" placeholder="#174a7e"></div><small class="otp-field-hint">اتركه فارغًا لاستخدام ألوان الهوية الافتراضية من إعدادات الموقع.</small></div>
        </div>
      </fieldset>

      <fieldset class="otp-form-section"><legend><i class="bi bi-pencil-square"></i> نصوص البريد الإلكتروني</legend>
        <div class="otp-form-grid">
          ${templateFieldRow('عنوان البريد (Subject)', 'email_template_subject', general.email_template_subject || '', TEMPLATE_SAMPLES.email_template_subject, 'يظهر كعنوان الرسالة في صندوق البريد.')}
          ${templateFieldRow('العنوان الرئيسي (Heading)', 'email_template_heading', general.email_template_heading || '', TEMPLATE_SAMPLES.email_template_heading, 'يظهر بخط كبير في أعلى رسالة البريد.')}
        </div>
        ${templateFieldRow('نص الترحيب', 'email_template_intro', general.email_template_intro || '', TEMPLATE_SAMPLES.email_template_intro, 'سطر ترحيبي يظهر أسفل العنوان الرئيسي مباشرة.', 3)}
        ${templateFieldRow('نص التذييل', 'email_template_footer', general.email_template_footer || '', TEMPLATE_SAMPLES.email_template_footer, 'يظهر أسفل محتوى الرسالة قبل التوقيع.', 3)}
      </fieldset>

      <p class="otp-inline-note"><i class="bi bi-info-circle"></i> الوسوم المدعومة: ${TEMPLATE_TAGS_HINT} — انقر على أي وسم لإدراجه عند موضع المؤشر. الحقول الفارغة تستخدم النص الافتراضي عند الإرسال.</p>
      <div class="otp-template-preview">
        <div class="otp-template-preview-head"><span><i class="bi bi-eye"></i> معاينة مباشرة</span><span class="otp-preview-subject" data-otp-preview-subject></span></div>
        <iframe class="otp-preview-frame" data-otp-preview-email sandbox="allow-scripts" title="معاينة قالب البريد"></iframe>
      </div>
    </div>

    <div class="otp-tab-panel" data-otp-panel="whatsapp" hidden>
      <fieldset class="otp-form-section"><legend><i class="bi bi-whatsapp"></i> إعداد قالب واتساب</legend>
        <div class="otp-form-grid">
          ${checkField('تفعيل القالب المخصّص لواتساب', 'whatsapp_template_enabled', num(general.whatsapp_template_enabled) === 1, 'عند التعطيل يُستخدم القالب الافتراضي المدمج.')}
        </div>
        ${templateFieldRow('نص رسالة واتساب', 'whatsapp_template_body', general.whatsapp_template_body || '', TEMPLATE_SAMPLES.whatsapp_template_body, 'اكتب الرسالة كما ستظهر للمستخدم، وضع الرمز في سطر مستقل ليسهل نسخه.', 10)}
        <p class="otp-inline-note"><i class="bi bi-info-circle"></i> المزود الحالي يرسل رسالة نصية عبر WhatsApp Business API دون أزرار تفاعلية؛ لذلك يظهر الرمز في سطر مستقل ليسهل نسخه يدويًا، ولا يُعرض أي زر وهمي.</p>
      </fieldset>
      <div class="otp-template-preview">
        <div class="otp-template-preview-head"><span><i class="bi bi-eye"></i> معاينة مباشرة</span><span class="otp-preview-hint">كما ستظهر في واتساب</span></div>
        <div class="otp-wa-preview"><div class="otp-wa-preview-head"><span class="otp-wa-avatar"><i class="bi bi-whatsapp"></i></span><span class="otp-wa-title">منصة رِحلة</span><span class="otp-wa-time">الآن</span></div><div class="otp-wa-body" data-otp-preview-whatsapp></div></div>
      </div>
    </div>

    <div class="modal-actions">
      <button class="btn btn-primary" type="submit"><i class="bi bi-check2-circle"></i> حفظ القوالب</button>
      <button type="button" class="btn btn-outline" data-otp-preview-test-send><i class="bi bi-send-check"></i> إرسال رسالة تجريبية</button>
      <span class="settings-save-status" data-otp-templates-status>جاهز للحفظ</span>
    </div>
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

  /* ------------------------------ تكامل Ertiqa Soft ------------------------------ */
  let ertiqData = {};
  let ertiqLogs = [];

  const ertiqBadge = (ok, text) => `<span class="status ${ok ? 'active' : 'pending'}">${esc(text)}</span>`;

  const ertiqStatCard = (label, value, icon) => `<div style="display:grid;gap:4px;padding:12px 14px;border:1px solid var(--dash-border);border-radius:12px;background:color-mix(in srgb,var(--dash-bg) 70%,var(--dash-card))"><span style="color:var(--dash-muted);font-size:.76rem"><i class="bi ${icon}" aria-hidden="true"></i> ${esc(label)}</span><strong style="font-size:.9rem" dir="auto">${esc(value || '—')}</strong></div>`;

  const ertiqOverviewBody = () => {
    const account = ertiqData.account || {};
    const wa = ertiqData.whatsapp || {};
    const sms = ertiqData.sms || {};
    const endpoints = ertiqData.endpoints || {};
    const pending = Array.isArray(ertiqData.pending_confirmation) ? ertiqData.pending_confirmation : [];
    const authenticated = !!account.authenticated;
    return `
      <div class="otp-provider-badges" style="flex-direction:row;flex-wrap:wrap;gap:8px;margin-bottom:14px">
        ${ertiqBadge(authenticated, account.auth_state_label || 'غير مسجّل الدخول')}
        ${ertiqBadge(!!ertiqData.secret_storage_configured, ertiqData.secret_storage_configured ? 'تشفير الأسرار مُعد' : 'تشفير الأسرار غير مُعد')}
        ${ertiqBadge(num(wa.whatsapp_linked) === 1, num(wa.whatsapp_linked) === 1 ? 'واتساب مرتبط' : 'واتساب غير مرتبط')}
      </div>
      <div class="otp-channels-grid">
        ${ertiqStatCard('اسم المزود', account.name || 'Ertiqa Soft', 'bi-building')}
        ${ertiqStatCard('اسم المستخدم', account.username || '—', 'bi-person-badge')}
        ${ertiqStatCard('عنوان API الأساسي', account.base_url || endpoints.base_url || '', 'bi-link-45deg')}
        ${ertiqStatCard('حالة المصادقة', account.auth_state_label || 'غير مسجّل الدخول', 'bi-shield-lock')}
        ${ertiqStatCard('حالة اشتراك المزود', account.subscription || sms.subscription || 'غير متاحة من الواجهة', 'bi-patch-check')}
        ${ertiqStatCard('رصيد SMS', sms.sms_balance || 'غير متاح', 'bi-coin')}
        ${ertiqStatCard('تاريخ آخر اتصال', formatDate(account.last_test_at), 'bi-clock-history')}
        ${ertiqStatCard('تاريخ آخر فحص', formatDate(wa.last_check_at || sms.last_check_at), 'bi-arrow-repeat')}
      </div>
      ${pending.length ? `<div class="otp-inline-note" style="margin-top:16px"><i class="bi bi-exclamation-triangle" aria-hidden="true"></i><div><b>قيم بانتظار تأكيد المزود قبل تفعيل الإرسال الفعلي (لم تُخمَّن):</b><ul style="margin:6px 18px 0">${pending.map((item) => `<li>${esc(item)}</li>`).join('')}</ul></div></div>` : ''}
      <div class="otp-form-section" style="margin-top:18px">
        <legend><i class="bi bi-link-45deg" aria-hidden="true"></i> نقاط اتصال Ertiqa Soft المعتمدة</legend>
        <div class="otp-provider-meta" style="flex-direction:column;align-items:flex-start;gap:6px">
          ${Object.entries(endpoints).map(([key, value]) => `<span dir="ltr"><b>${esc(key)}</b>: ${esc(value)}</span>`).join('')}
        </div>
      </div>`;
  };

  const ertiqSettingsBody = () => {
    const account = ertiqData.account || {};
    const wa = ertiqData.whatsapp || {};
    const sms = ertiqData.sms || {};
    return `<form id="otp-ertiq-settings-form" class="otp-provider-form">
      <div class="otp-form-grid">
        ${field('اسم المزود', 'name', account.name || 'Ertiqa Soft')}
        ${field('اسم المستخدم', 'username', account.username || '', 'text', 'autocomplete="off"')}
        <div class="field"><label>كلمة المرور</label><input name="password" type="password" autocomplete="new-password" value="" placeholder="${account.has_password ? 'محفوظة — اتركها فارغة للإبقاء عليها' : 'أدخل كلمة المرور'}"><small class="otp-field-hint">${account.has_password ? 'لا تُعرض القيمة المحفوظة حفاظًا على الأمان.' : 'لم يتم حفظ كلمة مرور بعد.'}</small></div>
        ${field('عنوان API الأساسي', 'base_url', account.base_url || '', 'text', 'dir="ltr"')}
        ${field('مهلة الاتصال (ثوانٍ)', 'connection_timeout', num(account.connection_timeout, 20), 'number', 'min="5" max="60"')}
      </div>
      <div class="otp-form-section">
        <legend><i class="bi bi-whatsapp" aria-hidden="true"></i> قيم إرسال واتساب (تُحدَّد بعد تأكيد المزود)</legend>
        <div class="otp-form-grid">
          ${field('قيمة Id لرسائل واتساب', 'whatsapp_send_id', wa.send_id ?? '', 'number', 'min="0"')}
          ${field('قيمة DestType', 'whatsapp_dest_type', wa.dest_type ?? '', 'number', 'min="0"')}
          ${field('معرّف الجلسة (instanceId)', 'whatsapp_instance_id', wa.instance_id ?? '', 'number', 'min="0"')}
        </div>
        <p class="otp-field-hint">لا قيمة افتراضية مُخمَّنة؛ تبقى فارغة حتى يُعتمد المعنى الصحيح من المزود.</p>
      </div>
      <div class="otp-form-section">
        <legend><i class="bi bi-chat-text" aria-hidden="true"></i> قيم إرسال SMS</legend>
        <div class="otp-form-grid">${field('قيمة Id لرسائل SMS', 'sms_send_id', sms.send_id ?? '', 'number', 'min="0"')}</div>
        <p class="otp-field-hint">حقل Sender ID غير معرّف في وثائق المزود؛ لا يُرسَل حاليًا.</p>
      </div>
      <div class="modal-actions"><button class="btn btn-primary" type="submit"><i class="bi bi-save2" aria-hidden="true"></i> حفظ إعدادات Ertiqa Soft</button><span class="settings-save-status" data-ertiq-settings-status>جاهز للحفظ</span></div>
    </form>`;
  };

  const ertiqWhatsappBody = () => {
    const wa = ertiqData.whatsapp || {};
    const linked = num(wa.whatsapp_linked) === 1;
    return `
      <div class="otp-provider-meta" style="margin-bottom:14px">
        <span><i class="bi bi-whatsapp" aria-hidden="true"></i> حالة الجلسة: <b>${linked ? 'مرتبط' : 'غير مرتبط'}</b></span>
        <span><i class="bi bi-clock-history" aria-hidden="true"></i> آخر فحص: <b>${formatDate(wa.last_check_at)}</b></span>
        <span><i class="bi bi-broadcast" aria-hidden="true"></i> المصادقة: <b>${esc(wa.auth_state_label || 'غير مسجّل الدخول')}</b></span>
      </div>
      <div data-ertiq-qr-host class="otp-empty-state" style="padding:24px"><i class="bi bi-qr-code" aria-hidden="true"></i><p>اضغط «تحديث الحالة / QR» لجلب حالة ربط الجلسة.</p></div>
      <div class="otp-admin-actions" style="margin-top:14px">
        <button type="button" class="btn btn-outline" data-ertiq-action="wa-status"><i class="bi bi-arrow-repeat" aria-hidden="true"></i> تحديث الحالة / QR</button>
        <button type="button" class="btn btn-outline" data-ertiq-action="wa-groups" ${linked ? '' : 'disabled'}><i class="bi bi-people" aria-hidden="true"></i> جلب المجموعات</button>
        <button type="button" class="btn btn-outline otp-danger" data-ertiq-action="wa-delete" data-instance="${num(wa.instance_id)}"><i class="bi bi-plug" aria-hidden="true"></i> حذف جلسة واتساب</button>
      </div>
      <div data-ertiq-groups-host style="margin-top:16px"></div>
      <div class="otp-form-section" style="margin-top:16px">
        <legend><i class="bi bi-send" aria-hidden="true"></i> اختبار إرسال واتساب</legend>
        <div class="otp-form-grid">
          ${field('الوجهة (رقم أو معرّف مجموعة)', 'destination', '', 'text', 'dir="ltr" placeholder="9665XXXXXXXX"')}
          ${field('قيمة Id', 'send_id', wa.send_id ?? '', 'number', 'min="0"')}
          ${field('قيمة DestType', 'dest_type', wa.dest_type ?? '', 'number', 'min="0"')}
          ${selectField('نوع المحتوى', 'media_type', [['text', 'نص'], ['image', 'صورة'], ['document', 'مستند']], 'text')}
          ${field('نص الرسالة (اختياري)', 'text', '', 'text')}
          <div class="field"><label>ملف الصورة/المستند (عند اختيار صورة أو مستند)</label><input name="media_file" type="file" accept="image/*,.pdf,.doc,.docx,.xls,.xlsx,.txt"><small class="otp-field-hint">الحد الأقصى 5 ميجابايت؛ يُرسَل المحتوى مُرمَّزًا base64.</small></div>
        </div>
        <div class="modal-actions"><button type="button" class="btn btn-primary" data-ertiq-action="wa-test"><i class="bi bi-send-check" aria-hidden="true"></i> اختبار إرسال واتساب</button><span class="settings-save-status" data-ertiq-test-status></span></div>
      </div>`;
  };

  const ertiqSmsBody = () => {
    const sms = ertiqData.sms || {};
    return `
      <div class="otp-provider-meta" style="margin-bottom:14px">
        <span><i class="bi bi-coin" aria-hidden="true"></i> رصيد SMS: <b>${esc(sms.sms_balance || 'غير متاح')}</b></span>
        <span><i class="bi bi-patch-check" aria-hidden="true"></i> الاشتراك: <b>${esc(sms.subscription || 'غير متاح')}</b></span>
        <span><i class="bi bi-broadcast" aria-hidden="true"></i> المصادقة: <b>${esc(sms.auth_state_label || 'غير مسجّل الدخول')}</b></span>
      </div>
      <div class="otp-form-section" style="margin-top:6px">
        <legend><i class="bi bi-send" aria-hidden="true"></i> اختبار إرسال SMS</legend>
        <div class="otp-form-grid">
          ${field('الأرقام (رقم أو أكثر، مفصولة بفاصلة)', 'destination', '', 'text', 'dir="ltr" placeholder="9665XXXXXXXX, 9665YYYYYYYY"')}
          ${field('قيمة Id', 'send_id', sms.send_id ?? '', 'number', 'min="0"')}
          ${field('نص الرسالة (اختياري)', 'text', '', 'text', 'class="wide"')}
        </div>
        <div class="modal-actions"><button type="button" class="btn btn-primary" data-ertiq-action="sms-test"><i class="bi bi-send-check" aria-hidden="true"></i> اختبار إرسال SMS</button><span class="settings-save-status" data-ertiq-test-status></span></div>
      </div>`;
  };

  const ertiqTestBody = () => {
    const account = ertiqData.account || {};
    return `<form id="otp-ertiq-connect-form" class="otp-provider-form">
      <div class="otp-form-grid">
        ${field('اسم المستخدم (اختياري)', 'username', account.username || '', 'text', 'autocomplete="off"')}
        <div class="field"><label>كلمة المرور (اختياري)</label><input name="password" type="password" autocomplete="new-password" value="" placeholder="اتركها فارغة لاستخدام المحفوظة"></div>
      </div>
      <div class="modal-actions">
        <button class="btn btn-primary" type="submit"><i class="bi bi-plug" aria-hidden="true"></i> اختبار الاتصال</button>
        <button type="button" class="btn btn-outline" data-ertiq-action="login"><i class="bi bi-box-arrow-in-right" aria-hidden="true"></i> تسجيل الدخول</button>
        <span class="settings-save-status" data-ertiq-connect-status></span>
      </div>
      <div data-ertiq-connect-result style="margin-top:14px"></div>
    </form>`;
  };

  const ertiqLogsBody = () => {
    if (!ertiqLogs.length) return `<div class="otp-empty-state" style="padding:26px"><i class="bi bi-journal-text" aria-hidden="true"></i><p>لا توجد عمليات إرسال مسجّلة بعد.</p></div>`;
    return `<div class="table-scroll"><table class="data-table"><thead><tr><th>المزود</th><th>القناة</th><th>العملية</th><th>الوجهة</th><th>الحالة</th><th>رمز HTTP</th><th>الرسالة</th><th>التاريخ</th></tr></thead><tbody>${
      ertiqLogs.map((item) => `<tr>
        <td>${esc(item.provider_name || '—')}</td>
        <td>${esc(item.channel_label || item.channel || '')}</td>
        <td dir="ltr">${esc(item.action || '')}</td>
        <td dir="ltr">${esc(item.destination || '—')}</td>
        <td>${esc(item.status_label || item.status || '')}</td>
        <td dir="ltr">${esc(item.http_status ?? '—')}</td>
        <td>${esc(item.message || '—')}</td>
        <td>${formatDate(item.created_at)}</td>
      </tr>`).join('')
    }</tbody></table></div>`;
  };

  const ertiqPanel = () => {
    const tabs = [
      ['overview', 'نظرة عامة', 'bi-speedometer2'],
      ['settings', 'إعدادات Ertiqa Soft', 'bi-gear'],
      ['whatsapp', 'إعدادات WhatsApp', 'bi-whatsapp'],
      ['sms', 'إعدادات SMS', 'bi-chat-text'],
      ['test', 'اختبار الاتصال', 'bi-plug'],
      ['logs', 'سجل الإرسال', 'bi-journal-text'],
    ];
    return `<section class="panel otp-ertiqasoft-panel">
      <div class="panel-head"><div><h3>تكامل مزوّد Ertiqa Soft (WhatsApp وSMS)</h3><span class="muted">جميع الطلبات تُنفَّذ من الخادم عبر HTTPS، ولا تُعرض كلمة المرور أو الـ Token بعد حفظهما.</span></div></div>
      <div class="panel-body">
        <div class="otp-tabs" role="tablist">
          ${tabs.map(([key, label, icon], index) => `<button type="button" class="otp-tab ${index === 0 ? 'is-active' : ''}" data-ertiq-tab="${key}"><i class="bi ${icon}" aria-hidden="true"></i> ${esc(label)}</button>`).join('')}
        </div>
        <div class="otp-tab-panel" data-ertiq-panel="overview">${ertiqOverviewBody()}</div>
        <div class="otp-tab-panel" data-ertiq-panel="settings" hidden>${ertiqSettingsBody()}</div>
        <div class="otp-tab-panel" data-ertiq-panel="whatsapp" hidden>${ertiqWhatsappBody()}</div>
        <div class="otp-tab-panel" data-ertiq-panel="sms" hidden>${ertiqSmsBody()}</div>
        <div class="otp-tab-panel" data-ertiq-panel="test" hidden>${ertiqTestBody()}</div>
        <div class="otp-tab-panel" data-ertiq-panel="logs" hidden>${ertiqLogsBody()}</div>
      </div>
    </section>`;
  };

  const renderErtiqQr = (hostEl, data) => {
    if (!hostEl) return;
    const linked = !!data.is_linked;
    const qr = String(data.qr || '');
    const kind = String(data.qr_kind || 'empty');
    let body;
    if (linked) {
      body = '<div class="otp-inline-note" style="margin:0"><i class="bi bi-check2-circle" aria-hidden="true"></i> جلسة واتساب مرتبطة حاليًا، لا حاجة لعرض رمز QR.</div>';
    } else if (!qr) {
      body = '<div class="otp-empty-state" style="padding:22px"><i class="bi bi-qr-code" aria-hidden="true"></i><p>لم يُعد المزود رمز QR. أعد المحاولة لاحقًا.</p></div>';
    } else if (kind === 'data_uri') {
      body = `<img src="${esc(qr)}" alt="رمز QR لربط واتساب" style="width:250px;height:250px;background:#fff;padding:10px;border-radius:14px">`;
    } else if (kind === 'base64_image') {
      body = `<img src="data:image/png;base64,${esc(qr)}" alt="رمز QR لربط واتساب" style="width:250px;height:250px;background:#fff;padding:10px;border-radius:14px">`;
    } else {
      body = `<div><p class="otp-field-hint">صيغة QR المعادة من المزود: نص. يلزم تأكيد الصيغة الفعلية من المزود قبل الاعتماد على العرض المباشر.</p><textarea readonly dir="ltr" style="width:100%;min-height:110px">${esc(qr)}</textarea></div>`;
    }
    hostEl.innerHTML = `${body}<p class="otp-field-hint" style="margin-top:10px">آخر فحص: ${formatDate(data.checked_at)}</p>`;
  };

  const renderErtiqGroups = (hostEl, data) => {
    if (!hostEl) return;
    const groups = Array.isArray(data.groups) ? data.groups : [];
    if (!groups.length) {
      hostEl.innerHTML = '<div class="otp-empty-state" style="padding:22px"><i class="bi bi-people" aria-hidden="true"></i><p>لا توجد مجموعات متاحة.</p></div>';
      return;
    }
    hostEl.innerHTML = `<div class="table-scroll"><table class="data-table"><thead><tr><th>اسم المجموعة (GroupName)</th><th>معرّف المجموعة (ID)</th></tr></thead><tbody>${
      groups.map((group) => `<tr><td>${esc(group.name)}</td><td dir="ltr">${esc(group.id)}</td></tr>`).join('')
    }</tbody></table></div>`;
  };

  const handleErtiqAuthResult = async (host, result) => {
    notify(result.message || 'اكتمل الطلب.', result.authenticated ? 'success' : 'info');
    if (result.auth_state === 'pending_password') { openErtiqResetModal(host); return; }
    if (result.auth_state === 'pending_verification') { openErtiqAuthenticatorModal(host); return; }
    if (result.authenticated) await render(host);
  };

  const openErtiqResetModal = (host) => {
    const modal = overlay('تعيين كلمة مرور جديدة لدى Ertiqa Soft', `
      <form id="otp-ertiq-reset-form">
        <p class="otp-field-hint">طلب المزود تعيين كلمة مرور جديدة قبل متابعة المصادقة.</p>
        <div class="otp-form-grid">
          <div class="field"><label>كلمة المرور الجديدة</label><input name="new_password" type="password" autocomplete="new-password"></div>
          <div class="field"><label>تأكيد كلمة المرور</label><input name="confirm_password" type="password" autocomplete="new-password"></div>
        </div>
        <div class="modal-actions"><button class="btn btn-primary" type="submit"><i class="bi bi-key" aria-hidden="true"></i> تعيين كلمة المرور</button><span class="settings-save-status" data-ertiq-reset-status></span></div>
      </form>`, 'otp-provider-modal');
    const form = modal.layer.querySelector('#otp-ertiq-reset-form');
    form.addEventListener('submit', async (event) => {
      event.preventDefault();
      const status = form.querySelector('[data-ertiq-reset-status]');
      if (status) status.textContent = 'جارٍ التنفيذ…';
      const body = Object.fromEntries(new FormData(form));
      try {
        const result = await request('admin/otp-ertiqasoft/reset-password', { method: 'POST', body: JSON.stringify(body) });
        modal.close();
        await handleErtiqAuthResult(host, result);
      } catch (error) {
        if (status) status.textContent = 'فشل التنفيذ';
        notify(error.message, 'error');
      }
    });
  };

  const openErtiqAuthenticatorModal = (host) => {
    const modal = overlay('تأكيد رمز التحقق من Ertiqa Soft', `
      <form id="otp-ertiq-auth-form">
        <p class="otp-field-hint">أدخل رمز التحقق المرسل إليك من المزود لتفعيل المصادقة.</p>
        <div class="otp-form-grid"><div class="field"><label>رمز التحقق (ActivationCode)</label><input name="activation_code" type="number" min="1" dir="ltr"></div></div>
        <div class="modal-actions"><button class="btn btn-primary" type="submit"><i class="bi bi-shield-check" aria-hidden="true"></i> تأكيد الرمز</button><span class="settings-save-status" data-ertiq-auth-status></span></div>
      </form>`, 'otp-provider-modal');
    const form = modal.layer.querySelector('#otp-ertiq-auth-form');
    form.addEventListener('submit', async (event) => {
      event.preventDefault();
      const status = form.querySelector('[data-ertiq-auth-status]');
      if (status) status.textContent = 'جارٍ التنفيذ…';
      const body = Object.fromEntries(new FormData(form));
      body.activation_code = num(body.activation_code);
      try {
        const result = await request('admin/otp-ertiqasoft/authenticator', { method: 'POST', body: JSON.stringify(body) });
        modal.close();
        await handleErtiqAuthResult(host, result);
      } catch (error) {
        if (status) status.textContent = 'فشل التنفيذ';
        notify(error.message, 'error');
      }
    });
  };

  const bindErtiqasoft = (host) => {
    const panel = host.querySelector('.otp-ertiqasoft-panel');
    if (!panel) return;

    panel.querySelectorAll('[data-ertiq-tab]').forEach((tab) => tab.addEventListener('click', () => {
      panel.querySelectorAll('[data-ertiq-tab]').forEach((item) => item.classList.toggle('is-active', item === tab));
      panel.querySelectorAll('[data-ertiq-panel]').forEach((pane) => { pane.hidden = pane.dataset.ertiqPanel !== tab.dataset.ertiqTab; });
    }));

    const settingsForm = panel.querySelector('#otp-ertiq-settings-form');
    settingsForm?.addEventListener('submit', async (event) => {
      event.preventDefault();
      const status = settingsForm.querySelector('[data-ertiq-settings-status]');
      const submit = settingsForm.querySelector('button[type="submit"]');
      submit.disabled = true;
      if (status) status.textContent = 'جارٍ الحفظ…';
      const body = Object.fromEntries(new FormData(settingsForm));
      ['whatsapp_send_id', 'whatsapp_dest_type', 'whatsapp_instance_id', 'sms_send_id'].forEach((key) => {
        if (body[key] !== undefined && String(body[key]).trim() !== '') body[key] = num(body[key]); else delete body[key];
      });
      if (body.connection_timeout !== undefined && String(body.connection_timeout).trim() !== '') body.connection_timeout = num(body.connection_timeout, 20);
      try {
        await request('admin/otp-ertiqasoft/settings', { method: 'PUT', body: JSON.stringify(body) });
        notify('تم حفظ إعدادات Ertiqa Soft.', 'success');
        await render(host);
      } catch (error) {
        if (status) status.textContent = 'فشل الحفظ';
        notify(error.message, 'error');
      } finally {
        submit.disabled = false;
      }
    });

    const connectForm = panel.querySelector('#otp-ertiq-connect-form');
    const runConnectTest = async () => {
      const status = connectForm?.querySelector('[data-ertiq-connect-status]');
      const resultHost = connectForm?.querySelector('[data-ertiq-connect-result]');
      if (status) status.textContent = 'جارٍ الاختبار…';
      const body = connectForm ? Object.fromEntries(new FormData(connectForm)) : {};
      try {
        const result = await request('admin/otp-ertiqasoft/test', { method: 'POST', body: JSON.stringify(body) });
        if (resultHost) resultHost.innerHTML = `<div class="otp-inline-note" style="margin:0"><i class="bi ${result.ok ? 'bi-check2-circle' : 'bi-x-octagon'}" aria-hidden="true"></i> ${esc(result.message || '')}${result.auth_state_label ? ` — الحالة: ${esc(result.auth_state_label)}` : ''}</div>`;
        notify(result.message || 'اكتمل اختبار الاتصال.', result.ok ? 'success' : 'error');
        if (status) status.textContent = '';
      } catch (error) {
        if (status) status.textContent = 'فشل الاختبار';
        notify(error.message, 'error');
      }
    };
    connectForm?.addEventListener('submit', (event) => { event.preventDefault(); runConnectTest(); });

    panel.querySelectorAll('[data-ertiq-action]').forEach((button) => button.addEventListener('click', async () => {
      const action = button.dataset.ertiqAction;
      if (action === 'login') {
        button.disabled = true;
        try {
          const body = connectForm ? Object.fromEntries(new FormData(connectForm)) : {};
          const result = await request('admin/otp-ertiqasoft/login', { method: 'POST', body: JSON.stringify(body) });
          await handleErtiqAuthResult(host, result);
        } catch (error) {
          notify(error.message, 'error');
        } finally {
          button.disabled = false;
        }
        return;
      }

      const scope = button.closest('.otp-tab-panel') || panel;
      button.disabled = true;
      try {
        if (action === 'wa-status') {
          const result = await request('admin/otp-ertiqasoft/whatsapp/status', { method: 'POST', body: '{}' });
          renderErtiqQr(panel.querySelector('[data-ertiq-qr-host]'), result);
          const groupsButton = panel.querySelector('[data-ertiq-action="wa-groups"]');
          if (groupsButton) groupsButton.disabled = !result.is_linked;
          notify(result.message || 'تم تحديث حالة واتساب.', 'success');
        } else if (action === 'wa-groups') {
          const result = await request('admin/otp-ertiqasoft/whatsapp/groups', { method: 'POST', body: '{}' });
          renderErtiqGroups(panel.querySelector('[data-ertiq-groups-host]'), result);
          notify(result.message || 'تم جلب المجموعات.', 'success');
        } else if (action === 'wa-delete') {
          const instanceId = num(button.dataset.instance);
          if (!instanceId) { notify('لا يوجد معرّف جلسة (instanceId) محفوظ. احفظه في الإعدادات أولًا.', 'error'); button.disabled = false; return; }
          if (!window.confirm(`سيتم حذف جلسة واتساب (instanceId: ${instanceId}) نهائيًا من المزود. هل تريد المتابعة؟`)) { button.disabled = false; return; }
          const result = await request('admin/otp-ertiqasoft/whatsapp/session', { method: 'DELETE', body: JSON.stringify({ instance_id: instanceId }) });
          notify(result.message || 'تم حذف الجلسة.', 'success');
          await render(host);
        } else if (action === 'wa-test' || action === 'sms-test') {
          const payload = {
            destination: scope.querySelector('[name="destination"]')?.value || '',
            send_id: num(scope.querySelector('[name="send_id"]')?.value),
            text: scope.querySelector('[name="text"]')?.value || '',
          };
          const destTypeInput = scope.querySelector('[name="dest_type"]');
          if (destTypeInput) payload.dest_type = num(destTypeInput.value);
          if (action === 'wa-test') {
            const mediaType = scope.querySelector('[name="media_type"]')?.value || 'text';
            if (mediaType === 'image' || mediaType === 'document') {
              const file = scope.querySelector('[name="media_file"]')?.files?.[0];
              if (!file) { notify('اختر ملف الصورة أو المستند أولًا.', 'error'); return; }
              if (file.size > 5 * 1024 * 1024) { notify('حجم الملف يتجاوز الحد المسموح (5 ميجابايت).', 'error'); return; }
              payload.media_type = mediaType;
              payload.media_base64 = await readFileBase64(file);
            }
          }
          const result = await request(action === 'wa-test' ? 'admin/otp-ertiqasoft/test-whatsapp' : 'admin/otp-ertiqasoft/test-sms', { method: 'POST', body: JSON.stringify(payload) });
          notify(result.message || 'اكتمل اختبار الإرسال.', result.ok ? 'success' : 'error');
        }
      } catch (error) {
        notify(error.message, 'error');
      } finally {
        button.disabled = false;
      }
    }));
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
      ertiqData = await request('admin/otp-ertiqasoft').catch(() => ({}));
      const ertiqLogsResponse = await request('admin/otp-provider-logs?limit=50').catch(() => ({ items: [] }));
      ertiqLogs = ertiqLogsResponse.items || [];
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
          <button type="button" class="btn btn-outline" data-otp-open-templates><i class="bi bi-brush"></i> قوالب الرسائل</button>
          <button type="button" class="btn btn-outline" data-otp-open-general><i class="bi bi-sliders2"></i> الإعدادات العامة لـ OTP</button>
          <button type="button" class="btn btn-primary" data-otp-add-provider><i class="bi bi-plus-lg"></i> إضافة مزود</button>
        </div>
      </div>
      ${secretReady ? '' : '<section class="panel"><div class="panel-body otp-warning-state"><i class="bi bi-shield-exclamation"></i><p>لم يتم إعداد مفتاح تشفير الأسرار، لذلك لن يمكن حفظ كلمات المرور ومفاتيح API بشكل آمن.</p></div></section>'}
      <section class="panel"><div class="panel-head"><div><h3>مزودو OTP</h3><span class="muted">مزودون متعددون لكل قناة، ويُستخدم المزود الافتراضي عند الإرسال.</span></div></div>
        <div class="panel-body">${providerGroups(items)}</div></section>
      <section class="panel"><div class="panel-head"><div><h3>قوالب الرسائل</h3><span class="muted">تخصيص قوالب البريد الإلكتروني وواتساب بصورة مستقلة، مع معاينة مباشرة قبل الحفظ.</span></div><button type="button" class="btn btn-outline btn-sm" data-otp-open-templates><i class="bi bi-brush"></i> تحرير القوالب</button></div>
        <div class="panel-body otp-template-cards">${templateSummary(general)}</div></section>
      <section class="panel"><div class="panel-head"><div><h3>سجل عمليات OTP</h3><span class="muted">لا يتم تخزين الرمز أو عرضه في السجل.</span></div></div>
        <div class="panel-body"><div class="table-scroll"><table class="data-table"><thead><tr><th>الهاتف/البريد</th><th>القناة</th><th>الحالة</th><th>المحاولات</th><th>الإنشاء</th><th>الانتهاء</th></tr></thead><tbody>${
          logsTable(logs)
        }</tbody></table></div></div></section>
      ${ertiqPanel()}`;

    bindPage(host, data);
    bindErtiqasoft(host);
  };

  /* ------------------------------ تفاعلات ------------------------------ */
  const bindPage = (host, data) => {
    host.querySelectorAll('[data-otp-add-provider]').forEach((button) => button.addEventListener('click', () => openProviderModal(host, null)));
    host.querySelector('[data-otp-send-test]')?.addEventListener('click', () => openTestModal(host));
    host.querySelector('[data-otp-open-general]')?.addEventListener('click', () => openGeneralModal(host, data.general || {}));
    host.querySelectorAll('[data-otp-open-templates]').forEach((button) => button.addEventListener('click', () => openTemplatesModal(host, data.general || {})));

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
    const commonWrap = form.querySelector('[data-otp-common-wrap]');

    // مزامنة لوحة المخطط (generic / Ertiqa Soft) مع اختيار «طريقة التكامل».
    const syncScheme = () => {
      const scheme = ertiqSchemeKey(fieldsHost.querySelector('[name="api_scheme"]')?.value);
      fieldsHost.querySelectorAll('[data-scheme-panel]').forEach((panel) => { panel.hidden = panel.dataset.schemePanel !== scheme; });
      if (commonWrap) commonWrap.hidden = scheme === 'ertiqasoft';
    };
    if (!isEdit) {
      typeSelect?.addEventListener('change', () => { fieldsHost.innerHTML = providerTypeFields(typeSelect.value, {}); syncScheme(); });
    }
    fieldsHost.addEventListener('change', (event) => { if (event.target?.name === 'api_scheme') syncScheme(); });
    syncScheme();

    form.addEventListener('submit', async (event) => {
      event.preventDefault();
      const status = form.querySelector('[data-otp-provider-status]');
      const submit = form.querySelector('button[type="submit"]');
      submit.disabled = true;
      if (status) status.textContent = 'جارٍ الحفظ…';
      const body = Object.fromEntries(new FormData(form));
      body.provider_type = typeSelect.value;
      const scheme = String(body.api_scheme || '').toLowerCase();
      ['is_enabled', 'is_default'].forEach((key) => { body[key] = form.querySelector(`[name="${key}"]`)?.checked === true; });
      ['sort_order', 'connection_timeout', 'smtp_port'].forEach((key) => { if (body[key] !== undefined) body[key] = num(body[key]); });
      const countries = String(body.countries || '').trim();
      body.countries = countries ? countries.split(/[\s,]+/).filter(Boolean) : [];
      try {
        if (scheme === 'ertiqasoft') {
          // مخطط Ertiqa Soft يُحفظ عبر نقطة إعداداته الموحّدة (تضبط قناتي واتساب وSMS معًا).
          const ertiq = { name: body.name, username: body.ertiq_username, password: body.ertiq_password, base_url: body.ertiq_base_url, connection_timeout: num(body.ertiq_timeout, 20) };
          ['whatsapp_send_id', 'whatsapp_dest_type', 'whatsapp_instance_id', 'sms_send_id'].forEach((key) => {
            if (body[key] !== undefined && String(body[key]).trim() !== '') ertiq[key] = num(body[key]);
          });
          await request('admin/otp-ertiqasoft/settings', { method: 'PUT', body: JSON.stringify(ertiq) });
          notify('تم حفظ مزوّد Ertiqa Soft لقناتي واتساب وSMS. أكمل تسجيل الدخول وربط QR من لوحة «تكامل مزوّد Ertiqa Soft».', 'success');
        } else if (isEdit) {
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

  const collectTemplateBody = (form) => {
    const body = Object.fromEntries(new FormData(form));
    delete body.brand_color_picker;
    body.email_template_enabled = form.querySelector('[name="email_template_enabled"]')?.checked === true;
    body.whatsapp_template_enabled = form.querySelector('[name="whatsapp_template_enabled"]')?.checked === true;
    return body;
  };

  /** نسخ نص إلى الحافظة مع بديل يعمل في كل البيئات. */
  const copyToClipboard = (text) => {
    const fallback = () => {
      try {
        const area = document.createElement('textarea');
        area.value = text;
        area.setAttribute('readonly', '');
        area.style.position = 'fixed';
        area.style.insetBlockStart = '-1000px';
        document.body.append(area);
        area.select();
        document.execCommand('copy');
        area.remove();
      } catch (error) { /* تجاهل الفشل الصامت. */ }
    };
    if (navigator.clipboard && navigator.clipboard.writeText) {
      navigator.clipboard.writeText(text).catch(fallback);
      return;
    }
    fallback();
  };

  const openTemplatesModal = (host, general) => {
    const modal = overlay('قوالب رسائل OTP', templatesFormBody(general), 'otp-templates-modal');
    const form = modal.layer.querySelector('#otp-templates-form');
    const frame = form.querySelector('[data-otp-preview-email]');
    const subjectOut = form.querySelector('[data-otp-preview-subject]');
    const waOut = form.querySelector('[data-otp-preview-whatsapp]');
    let timer = null;

    // جسر النسخ: المعاينة داخل iframe معزول فيتعذّر عليها الوصول للحافظة مباشرة،
    // لذا يرسل زر «نسخ الرمز» الرمز إلى هذه النافذة لتتولّى النسخ.
    const onCopyMessage = (event) => {
      const payload = event.data;
      // نوع الرسالة خاص بهذه المعاينة فقط، لذا نكتفي بالتحقق منه (المصدر داخل iframe معزول).
      if (!payload || payload.type !== 'rihla-otp-copy' || typeof payload.text !== 'string') return;
      copyToClipboard(payload.text);
    };
    window.addEventListener('message', onCopyMessage);
    const observer = new MutationObserver(() => {
      if (!modal.layer.isConnected) {
        window.removeEventListener('message', onCopyMessage);
        observer.disconnect();
      }
    });
    observer.observe(document.body, { childList: true });

    const runPreview = async () => {
      try {
        const data = await request('admin/otp-template/preview', { method: 'POST', body: JSON.stringify(collectTemplateBody(form)) });
        let html = String(data.html || '');
        const logoPath = data.brand?.logo_path || '';
        if (logoPath) html = html.replace(/cid:rihla-logo/g, `../${logoPath}`);
        if (frame) frame.srcdoc = html;
        if (subjectOut) subjectOut.textContent = data.subject ? `العنوان: ${data.subject}` : '';
        if (waOut) waOut.innerHTML = `<div class="otp-wa-bubble">${String(data.whatsapp || '').split('\n').map((line) => `<span>${esc(line) || '&nbsp;'}</span>`).join('')}</div>`;
      } catch (error) {
        if (frame) frame.srcdoc = `<body style="font-family:Tahoma,Arial;padding:20px;color:#b91c1c;">${esc(error.message)}</body>`;
      }
    };
    const schedulePreview = () => { window.clearTimeout(timer); timer = window.setTimeout(runPreview, 420); };

    form.querySelectorAll('[data-otp-tab]').forEach((tab) => tab.addEventListener('click', () => {
      form.querySelectorAll('[data-otp-tab]').forEach((item) => item.classList.toggle('is-active', item === tab));
      form.querySelectorAll('[data-otp-panel]').forEach((panel) => { panel.hidden = panel.dataset.otpPanel !== tab.dataset.otpTab; });
      schedulePreview();
    }));

    const picker = form.querySelector('[name="brand_color_picker"]');
    const colorText = form.querySelector('[name="brand_color"]');
    picker?.addEventListener('input', () => { if (colorText) colorText.value = picker.value; schedulePreview(); });
    colorText?.addEventListener('input', () => { if (picker && /^#[0-9a-f]{6}$/i.test(colorText.value)) picker.value = colorText.value; schedulePreview(); });

    // إدراج الوسوم عند موضع المؤشر داخل الحقل المستهدف.
    form.querySelectorAll('[data-otp-insert]').forEach((chip) => chip.addEventListener('click', () => {
      const target = form.querySelector(`[name="${chip.dataset.otpTarget}"]`);
      if (!target) return;
      const tag = chip.dataset.otpInsert || '';
      const start = target.selectionStart ?? target.value.length;
      const end = target.selectionEnd ?? target.value.length;
      target.value = target.value.slice(0, start) + tag + target.value.slice(end);
      const caret = start + tag.length;
      target.focus();
      try { target.setSelectionRange(caret, caret); } catch (error) { /* بعض الحقول لا تدعم التحديد. */ }
      schedulePreview();
    }));

    // استعادة النص الافتراضي لحقل مستهدف.
    form.querySelectorAll('[data-otp-reset-default]').forEach((button) => button.addEventListener('click', () => {
      const target = form.querySelector(`[name="${button.dataset.otpResetDefault}"]`);
      const sample = TEMPLATE_SAMPLES[button.dataset.otpResetDefault];
      if (!target || sample === undefined) return;
      target.value = sample;
      schedulePreview();
    }));

    form.addEventListener('input', schedulePreview);
    form.addEventListener('change', schedulePreview);

    form.addEventListener('submit', async (event) => {
      event.preventDefault();
      const status = form.querySelector('[data-otp-templates-status]');
      const submit = form.querySelector('button[type="submit"]');
      submit.disabled = true;
      if (status) { status.textContent = 'جارٍ الحفظ…'; status.className = 'settings-save-status is-saving'; }
      try {
        await request('admin/otp-settings', { method: 'PUT', body: JSON.stringify(collectTemplateBody(form)) });
        if (status) { status.textContent = 'تم الحفظ'; status.className = 'settings-save-status is-success'; }
        notify('تم حفظ قوالب الرسائل.', 'success');
        modal.close();
        await render(host);
      } catch (error) {
        if (status) { status.textContent = 'فشل الحفظ'; status.className = 'settings-save-status is-error'; }
        notify(error.message, 'error');
      } finally {
        submit.disabled = false;
      }
    });

    form.querySelector('[data-otp-preview-test-send]')?.addEventListener('click', () => { modal.close(); openTestModal(host); });

    runPreview();
  };

  window.RihlaOtpSettings = { render };
})();
