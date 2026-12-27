/* وحدة إعدادات الإدارة الإضافية: حقول المسافرين، أنواع التأشيرات، قواعد الجواز،
   إعدادات التسجيل، الأجهزة الموثوقة، وقوالب التذاكر.
   تُستهلك عبر window.RihlaAdminSettings؛ كل دالة تستقبل (host, navigation) وتصيّر داخل host. */
(() => {
  'use strict';

  const apiBase = document.body.dataset.apiBase || '../api/v1';
  const csrf = document.querySelector('meta[name="csrf-token"]')?.content || '';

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
    if (!response.ok || json.success === false) throw new Error(json.message || 'فشل الطلب.');
    return json.data ?? json;
  };

  /* ------------------------------ أدوات عامة ------------------------------ */
  const esc = (v) => String(v ?? '').replace(/[&<>'"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', "'": '&#039;', '"': '&quot;' }[c]));
  const num = (v, fallback = 0) => (Number.isFinite(Number(v)) ? Number(v) : fallback);
  const dash = (v) => (v === null || v === undefined || v === '' ? '—' : esc(v));
  const statusTag = (ok, onText = 'مفعّل', offText = 'معطّل') =>
    `<span class="status ${ok ? 'active' : 'pending'}">${ok ? onText : offText}</span>`;

  const notify = (message, type = 'info') => {
    if (typeof window.showToast === 'function') { window.showToast(message, type); return; }
    const color = type === 'success' ? '#0b6e4f' : type === 'error' ? '#b91c1c' : '#1f2937';
    const box = document.createElement('div');
    box.setAttribute('role', 'status');
    box.style.cssText = `position:fixed;inset-inline-start:18px;bottom:18px;z-index:9999;max-width:min(92vw,360px);padding:12px 16px;border-radius:12px;color:#fff;font-weight:700;box-shadow:0 12px 30px rgba(15,23,42,.28);background:${color};`;
    box.textContent = message;
    document.body.appendChild(box);
    window.setTimeout(() => box.remove(), 4200);
  };

  const panel = (title, icon, body, actions = '') => `
    <section class="panel">
      <div class="panel-head"><h3><i class="bi ${icon}" aria-hidden="true"></i> ${esc(title)}</h3>${actions}</div>
      <div class="panel-body">${body}</div>
    </section>`;

  const errorPanel = (message) => `<section class="panel"><div class="panel-body"><p><i class="bi bi-exclamation-triangle" aria-hidden="true"></i> ${esc(message)}</p></div></section>`;

  const openModal = (title, content) => {
    const layer = document.createElement('div');
    layer.className = 'modal-backdrop';
    layer.innerHTML = `<section class="modal modal-shell" role="dialog" aria-modal="true" aria-label="${esc(title)}" tabindex="-1">
      <button class="close modal-close" type="button" aria-label="إغلاق"><i class="bi bi-x-lg" aria-hidden="true"></i></button>
      <div class="modal-content-wrap"><h3>${esc(title)}</h3>${content}</div>
    </section>`;
    const close = () => {
      layer.remove();
      document.body.classList.remove('modal-open');
      document.documentElement.classList.remove('modal-open');
      document.body.style.removeProperty('overflow');
      document.removeEventListener('keydown', onKey);
    };
    const onKey = (event) => { if (event.key === 'Escape') { event.preventDefault(); close(); } };
    layer.querySelector('.modal-close')?.addEventListener('click', close);
    layer.addEventListener('click', (event) => { if (event.target === layer) close(); });
    document.addEventListener('keydown', onKey);
    document.body.append(layer);
    document.body.classList.add('modal-open');
    document.documentElement.classList.add('modal-open');
    document.body.style.overflow = 'hidden';
    layer.querySelector('.modal')?.focus();
    return { layer, close };
  };

  /** فتح نافذة نموذج وإدارة الإرسال. onSave(form, close) مسؤولة عن تنفيذ الطلب وإغلاق النافذة عند النجاح. */
  const openFormModal = (title, bodyHtml, onSave) => {
    const { layer, close } = openModal(title, `<form>${bodyHtml}</form>`);
    const form = layer.querySelector('form');
    form.addEventListener('submit', async (event) => {
      event.preventDefault();
      const btn = form.querySelector('button[type="submit"]');
      if (btn) btn.disabled = true;
      try {
        await onSave(form, close);
      } catch (error) {
        notify(error.message, 'error');
        if (btn) btn.disabled = false;
      }
    });
    return form;
  };

  /* ------------------------------ حقول النماذج ------------------------------ */
  const field = (label, name, value = '', type = 'text', extra = '') =>
    `<div class="field"><label>${esc(label)}</label><input name="${esc(name)}" type="${esc(type)}" value="${esc(value)}" ${extra}></div>`;
  const wideField = (label, name, value = '', type = 'text', extra = '') =>
    `<div class="field wide"><label>${esc(label)}</label><input name="${esc(name)}" type="${esc(type)}" value="${esc(value)}" ${extra}></div>`;
  const textareaField = (label, name, value = '', extra = '') =>
    `<div class="field wide"><label>${esc(label)}</label><textarea name="${esc(name)}" rows="3" ${extra}>${esc(value)}</textarea></div>`;
  const selectField = (label, name, options, selected = '', extra = '') =>
    `<div class="field"><label>${esc(label)}</label><select name="${esc(name)}" ${extra}>${options.map(([v, t]) => `<option value="${esc(v)}" ${String(selected) === String(v) ? 'selected' : ''}>${esc(t)}</option>`).join('')}</select></div>`;
  const checkField = (label, name, checked, help = '') =>
    `<label class="check-field"><input type="checkbox" name="${esc(name)}" value="1" ${checked ? 'checked' : ''}><span><b>${esc(label)}</b>${help ? `<small>${esc(help)}</small>` : ''}</span></label>`;

  const formValue = (form, name) => (form.elements[name] ? String(form.elements[name].value) : '');
  const formChecked = (form, name) => !!(form.elements[name] && form.elements[name].checked);

  /* ------------------------------ خرائط التسميات ------------------------------ */
  const FIELD_TYPE_LABELS = {
    text: 'نص', number: 'رقم', date: 'تاريخ', select: 'قائمة اختيار', multiselect: 'اختيار متعدد',
    passport_number: 'رقم جواز', visa_number: 'رقم تأشيرة', phone: 'هاتف', email: 'بريد إلكتروني',
    file: 'ملف', image: 'صورة',
  };
  const fieldTypeLabel = (t) => FIELD_TYPE_LABELS[t] || t;
  const CHANNEL_LABELS = { site: 'الموقع', app: 'التطبيق', shared: 'مشترك' };
  const POLICY_LABELS = {
    trusted_devices_enabled: 'تمكين الأجهزة الموثوقة', trust_days: 'مدة الثقة (أيام)', session_days: 'مدة الجلسة (أيام)',
    require_otp_new_device: 'طلب OTP لجهاز جديد', reverify_on_security_event: 'إعادة التحقق عند حدث أمني',
    allow_multiple_sessions: 'السماح بجلسات متعددة', allow_multiple_devices: 'السماح بأجهزة متعددة',
    max_sessions_per_user: 'الحد الأقصى للجلسات لكل عميل', max_devices_per_user: 'الحد الأقصى للأجهزة لكل عميل',
    idle_timeout_minutes: 'مهلة الخمول (دقائق)', untrust_policy: 'سياسة إلغاء الثقة',
  };

  /* ============================ 1) حقول المسافرين ============================ */

  const passengerFieldsTable = (items) => {
    if (!items.length) return '<p>لا توجد حقول بعد.</p>';
    const rows = items.map((f) => `
      <tr>
        <td>${dash(f.sort_order)}</td>
        <td dir="ltr">${esc(f.field_key)}${num(f.is_core) === 1 ? ' <span class="status active">أساسي</span>' : ''}</td>
        <td>${esc(f.name_ar)}</td>
        <td>${esc(fieldTypeLabel(f.field_type))}</td>
        <td>${statusTag(num(f.is_active) === 1)}</td>
        <td>${num(f.is_required) === 1 ? 'مطلوب' : 'اختياري'}</td>
        <td>${num(f.show_on_site) === 1 ? 'موقع' : ''}${num(f.show_on_site) === 1 && num(f.show_on_app) === 1 ? ' + ' : ''}${num(f.show_on_app) === 1 ? 'تطبيق' : ''}</td>
        <td>
          <button class="btn btn-outline" type="button" data-pf-move="-1" data-pf-id="${esc(f.id)}" aria-label="أعلى"><i class="bi bi-arrow-up" aria-hidden="true"></i></button>
          <button class="btn btn-outline" type="button" data-pf-move="1" data-pf-id="${esc(f.id)}" aria-label="أسفل"><i class="bi bi-arrow-down" aria-hidden="true"></i></button>
          <button class="btn btn-outline" type="button" data-pf-edit="${esc(f.id)}"><i class="bi bi-pencil" aria-hidden="true"></i> تعديل</button>
          <button class="btn btn-outline" type="button" data-pf-toggle="${esc(f.id)}"><i class="bi bi-toggle2-on" aria-hidden="true"></i> ${num(f.is_active) === 1 ? 'تعطيل' : 'تفعيل'}</button>
          ${num(f.is_core) === 1 ? '' : `<button class="btn btn-danger" type="button" data-pf-delete="${esc(f.id)}"><i class="bi bi-trash" aria-hidden="true"></i> حذف</button>`}
        </td>
      </tr>`).join('');
    return `<div class="table-scroll"><table class="data-table"><thead><tr>
      <th>الترتيب</th><th>المفتاح</th><th>الاسم</th><th>النوع</th><th>الحالة</th><th>الإلزام</th><th>الظهور</th><th>إجراءات</th>
    </tr></thead><tbody>${rows}</tbody></table></div>`;
  };

  const openPassengerFieldForm = (host, navigation, row) => {
    const isEdit = row !== null;
    const isCore = isEdit && num(row.is_core) === 1;
    const typeOptions = Object.entries(FIELD_TYPE_LABELS);
    const selectedType = isEdit ? row.field_type : 'text';
    const content = `
      <div class="form-grid">
        ${field('مفتاح الحقل', 'field_key', isEdit ? row.field_key : '', 'text', isCore ? 'readonly' : 'required placeholder="مثال: emergency_contact"')}
        ${field('الاسم العربي', 'name_ar', isEdit ? row.name_ar : '', 'text', 'required')}
        ${field('الاسم الإنجليزي', 'name_en', isEdit ? (row.name_en || '') : '')}
        <div class="field"><label>نوع الحقل</label><select name="field_type" ${isCore ? 'disabled' : ''}>${typeOptions.map(([v, t]) => `<option value="${v}" ${selectedType === v ? 'selected' : ''}>${esc(t)}</option>`).join('')}</select>${isCore ? '<small>لا يمكن تغيير النوع للحقول الأساسية.</small>' : ''}</div>
        ${field('الحد الأدنى للطول', 'min_length', isEdit ? (row.min_length ?? '') : '', 'number', 'min="0"')}
        ${field('الحد الأقصى للطول', 'max_length', isEdit ? (row.max_length ?? '') : '', 'number', 'min="0"')}
        ${field('الحد الأدنى للقيمة', 'min_value', isEdit ? (row.min_value ?? '') : '', 'number')}
        ${field('الحد الأقصى للقيمة', 'max_value', isEdit ? (row.max_value ?? '') : '', 'number')}
        ${field('نمط الإدخال (Regex)', 'input_pattern', isEdit ? (row.input_pattern || '') : '', 'text', 'dir="ltr"')}
        ${field('الأحرف المسموحة', 'allowed_chars', isEdit ? (row.allowed_chars || '') : '', 'text', 'dir="ltr" placeholder="latin,arabic,digits,dash,space"')}
        ${field('اللغات المسموحة', 'allowed_languages', isEdit ? (row.allowed_languages || '') : '', 'text', 'dir="ltr"')}
        ${field('القيمة الافتراضية', 'default_value', isEdit ? (row.default_value || '') : '')}
        ${field('رسالة الخطأ (عربي)', 'error_message_ar', isEdit ? (row.error_message_ar || '') : '')}
        ${field('رسالة الخطأ (إنجليزي)', 'error_message_en', isEdit ? (row.error_message_en || '') : '', 'text', 'dir="ltr"')}
        ${wideField('خيارات القائمة (مفصولة بفواصل)', 'options', isEdit ? ((row.options || []).join(', ')) : '')}
        ${field('تعتمد على الجنسية (رمز ISO2)', 'depends_on_nationality', isEdit ? (row.depends_on_nationality || '') : '', 'text', 'dir="ltr" placeholder="SA"')}
        ${field('تعتمد على نوع التأشيرة (معرّف)', 'depends_on_visa_type_id', isEdit ? (row.depends_on_visa_type_id ?? '') : '', 'number', 'min="0"')}
        ${field('ترتيب العرض', 'sort_order', isEdit ? num(row.sort_order) : 0, 'number', 'min="0"')}
        ${checkField('الحقل مفعّل', 'is_active', isEdit ? num(row.is_active) === 1 : true)}
        ${checkField('الحقل مطلوب', 'is_required', isEdit ? num(row.is_required) === 1 : false)}
        ${checkField('يظهر في الموقع', 'show_on_site', isEdit ? num(row.show_on_site) === 1 : true)}
        ${checkField('يظهر في التطبيق', 'show_on_app', isEdit ? num(row.show_on_app) === 1 : true)}
      </div>
      ${textareaField('الوصف (عربي)', 'description_ar', isEdit ? (row.description_ar || '') : '')}
      ${textareaField('الوصف (إنجليزي)', 'description_en', isEdit ? (row.description_en || '') : '')}
      <button class="btn btn-primary" type="submit"><i class="bi bi-check2-circle" aria-hidden="true"></i> ${isEdit ? 'حفظ التعديلات' : 'إضافة الحقل'}</button>`;
    openFormModal(isEdit ? 'تعديل حقل' : 'إضافة حقل', content, async (form, close) => {
      const body = {
        field_key: formValue(form, 'field_key'),
        name_ar: formValue(form, 'name_ar'),
        name_en: formValue(form, 'name_en'),
        description_ar: formValue(form, 'description_ar'),
        description_en: formValue(form, 'description_en'),
        field_type: formValue(form, 'field_type') || (isEdit ? row.field_type : 'text'),
        is_active: formChecked(form, 'is_active') ? 1 : 0,
        is_required: formChecked(form, 'is_required') ? 1 : 0,
        show_on_site: formChecked(form, 'show_on_site') ? 1 : 0,
        show_on_app: formChecked(form, 'show_on_app') ? 1 : 0,
        min_length: formValue(form, 'min_length'),
        max_length: formValue(form, 'max_length'),
        min_value: formValue(form, 'min_value'),
        max_value: formValue(form, 'max_value'),
        input_pattern: formValue(form, 'input_pattern'),
        allowed_chars: formValue(form, 'allowed_chars'),
        allowed_languages: formValue(form, 'allowed_languages'),
        default_value: formValue(form, 'default_value'),
        error_message_ar: formValue(form, 'error_message_ar'),
        error_message_en: formValue(form, 'error_message_en'),
        options: formValue(form, 'options').split(',').map((s) => s.trim()).filter(Boolean),
        depends_on_nationality: formValue(form, 'depends_on_nationality'),
        depends_on_visa_type_id: formValue(form, 'depends_on_visa_type_id'),
        sort_order: formValue(form, 'sort_order'),
      };
      const path = isEdit ? `admin/passenger-fields/${row.id}` : 'admin/passenger-fields';
      await request(path, { method: isEdit ? 'PUT' : 'POST', body: JSON.stringify(body) });
      notify(isEdit ? 'تم تعديل الحقل.' : 'تمت إضافة الحقل.', 'success');
      close();
      await passengerFields(host, navigation);
    });
  };

  async function passengerFields(host, navigation) {
    let items;
    try {
      items = (await request('admin/passenger-fields')).items || [];
    } catch (error) {
      host.innerHTML = `${navigation || ''}${errorPanel(error.message)}`;
      return;
    }
    host.innerHTML = `${navigation || ''}${panel('إعدادات حقول المسافر', 'bi-person-vcard', passengerFieldsTable(items),
      '<button class="btn btn-primary" id="pf-add" type="button"><i class="bi bi-plus-lg" aria-hidden="true"></i> إضافة حقل</button>')}`;
    host.querySelector('#pf-add')?.addEventListener('click', () => openPassengerFieldForm(host, navigation, null));
    host.querySelectorAll('[data-pf-edit]').forEach((btn) => btn.addEventListener('click', () => {
      const row = items.find((x) => String(x.id) === btn.dataset.pfEdit) || null;
      if (row) openPassengerFieldForm(host, navigation, row);
    }));
    host.querySelectorAll('[data-pf-toggle]').forEach((btn) => btn.addEventListener('click', async () => {
      btn.disabled = true;
      try {
        await request(`admin/passenger-fields/${btn.dataset.pfToggle}/toggle`, { method: 'POST' });
        notify('تم تحديث حالة الحقل.', 'success');
        await passengerFields(host, navigation);
      } catch (error) { btn.disabled = false; notify(error.message, 'error'); }
    }));
    host.querySelectorAll('[data-pf-delete]').forEach((btn) => btn.addEventListener('click', async () => {
      if (!window.confirm('سيتم حذف هذا الحقل الديناميكي. هل تريد المتابعة؟')) return;
      btn.disabled = true;
      try {
        await request(`admin/passenger-fields/${btn.dataset.pfDelete}`, { method: 'DELETE' });
        notify('تم حذف الحقل.', 'success');
        await passengerFields(host, navigation);
      } catch (error) { btn.disabled = false; notify(error.message, 'error'); }
    }));
    host.querySelectorAll('[data-pf-move]').forEach((btn) => btn.addEventListener('click', async () => {
      const id = Number(btn.dataset.pfId);
      const dir = Number(btn.dataset.pfMove);
      const order = items.map((x) => x.id);
      const i = order.indexOf(id);
      const j = i + dir;
      if (i < 0 || j < 0 || j >= order.length) return;
      [order[i], order[j]] = [order[j], order[i]];
      btn.disabled = true;
      try {
        await request('admin/passenger-fields/reorder', { method: 'POST', body: JSON.stringify({ order }) });
        notify('تم تحديث الترتيب.', 'success');
        await passengerFields(host, navigation);
      } catch (error) { btn.disabled = false; notify(error.message, 'error'); }
    }));
  }

  /* ============================ 2) أنواع التأشيرات ============================ */

  const visaTypesTable = (items) => {
    if (!items.length) return '<p>لا توجد أنواع تأشيرات بعد.</p>';
    const rows = items.map((v) => `
      <tr>
        <td>${dash(v.sort_order)}</td>
        <td dir="ltr">${esc(v.code)}</td>
        <td>${esc(v.name_ar)}</td>
        <td>${dash(v.name_en)}</td>
        <td>${num(v.requires_visa_number) === 1 ? 'نعم' : 'لا'}</td>
        <td>${num(v.is_resident) === 1 ? 'مقيم' : 'زائر'}</td>
        <td>${statusTag(num(v.is_active) === 1)}</td>
        <td>
          <button class="btn btn-outline" type="button" data-vt-edit="${esc(v.id)}"><i class="bi bi-pencil" aria-hidden="true"></i> تعديل</button>
          <button class="btn btn-outline" type="button" data-vt-toggle="${esc(v.id)}"><i class="bi bi-toggle2-on" aria-hidden="true"></i> ${num(v.is_active) === 1 ? 'تعطيل' : 'تفعيل'}</button>
        </td>
      </tr>`).join('');
    return `<div class="table-scroll"><table class="data-table"><thead><tr>
      <th>الترتيب</th><th>الرمز</th><th>الاسم</th><th>الاسم الإنجليزي</th><th>يتطلب رقم تأشيرة</th><th>النوع</th><th>الحالة</th><th>إجراءات</th>
    </tr></thead><tbody>${rows}</tbody></table></div>`;
  };

  const openVisaTypeForm = (host, navigation, row) => {
    const isEdit = row !== null;
    const content = `
      <div class="form-grid">
        ${field('الرمز', 'code', isEdit ? row.code : '', 'text', 'required dir="ltr" placeholder="umrah"')}
        ${field('الاسم العربي', 'name_ar', isEdit ? row.name_ar : '', 'text', 'required')}
        ${field('الاسم الإنجليزي', 'name_en', isEdit ? (row.name_en || '') : '', 'text', 'dir="ltr"')}
        ${field('ترتيب العرض', 'sort_order', isEdit ? num(row.sort_order) : 0, 'number', 'min="0"')}
        ${checkField('يتطلب رقم تأشيرة', 'requires_visa_number', isEdit ? num(row.requires_visa_number) === 1 : true)}
        ${checkField('مقيم (لا يمثل تأشيرة)', 'is_resident', isEdit ? num(row.is_resident) === 1 : false)}
        ${checkField('مفعّل', 'is_active', isEdit ? num(row.is_active) === 1 : true)}
      </div>
      <button class="btn btn-primary" type="submit"><i class="bi bi-check2-circle" aria-hidden="true"></i> ${isEdit ? 'حفظ التعديلات' : 'إضافة النوع'}</button>`;
    openFormModal(isEdit ? 'تعديل نوع تأشيرة' : 'إضافة نوع تأشيرة', content, async (form, close) => {
      const body = {
        code: formValue(form, 'code'),
        name_ar: formValue(form, 'name_ar'),
        name_en: formValue(form, 'name_en'),
        sort_order: formValue(form, 'sort_order'),
        requires_visa_number: formChecked(form, 'requires_visa_number') ? 1 : 0,
        is_resident: formChecked(form, 'is_resident') ? 1 : 0,
        is_active: formChecked(form, 'is_active') ? 1 : 0,
      };
      const path = isEdit ? `admin/visa-types/${row.id}` : 'admin/visa-types';
      await request(path, { method: isEdit ? 'PUT' : 'POST', body: JSON.stringify(body) });
      notify(isEdit ? 'تم تعديل نوع التأشيرة.' : 'تمت إضافة نوع التأشيرة.', 'success');
      close();
      await visaTypes(host, navigation);
    });
  };

  async function visaTypes(host, navigation) {
    let items;
    try {
      items = (await request('admin/visa-types')).items || [];
    } catch (error) {
      host.innerHTML = `${navigation || ''}${errorPanel(error.message)}`;
      return;
    }
    host.innerHTML = `${navigation || ''}${panel('أنواع التأشيرات', 'bi-passport', visaTypesTable(items),
      '<button class="btn btn-primary" id="vt-add" type="button"><i class="bi bi-plus-lg" aria-hidden="true"></i> إضافة نوع</button>')}`;
    host.querySelector('#vt-add')?.addEventListener('click', () => openVisaTypeForm(host, navigation, null));
    host.querySelectorAll('[data-vt-edit]').forEach((btn) => btn.addEventListener('click', () => {
      const row = items.find((x) => String(x.id) === btn.dataset.vtEdit) || null;
      if (row) openVisaTypeForm(host, navigation, row);
    }));
    host.querySelectorAll('[data-vt-toggle]').forEach((btn) => btn.addEventListener('click', async () => {
      btn.disabled = true;
      try {
        await request(`admin/visa-types/${btn.dataset.vtToggle}/toggle`, { method: 'POST' });
        notify('تم تحديث حالة نوع التأشيرة.', 'success');
        await visaTypes(host, navigation);
      } catch (error) { btn.disabled = false; notify(error.message, 'error'); }
    }));
  }

  /* ============================ 3) قواعد رقم الجواز ============================ */

  const ruleFieldsBody = (rule = {}) => `
    <div class="form-grid">
      ${checkField('تفعيل القاعدة', 'is_enabled', num(rule.is_enabled) === 1)}
      ${field('الحد الأدنى للطول', 'min_length', num(rule.min_length, 6), 'number', 'min="1" max="64"')}
      ${field('الحد الأقصى للطول', 'max_length', num(rule.max_length, 20), 'number', 'min="1" max="64"')}
      ${field('الأحرف المسموحة', 'allowed_chars', rule.allowed_chars || 'latin,digits', 'text', 'dir="ltr" placeholder="latin,arabic,digits,dash,space"')}
      ${field('نمط Regex (اختياري)', 'regex', rule.regex || '', 'text', 'dir="ltr"')}
      ${field('رسالة الخطأ (عربي)', 'error_message_ar', rule.error_message_ar || '')}
      ${field('رسالة الخطأ (إنجليزي)', 'error_message_en', rule.error_message_en || '', 'text', 'dir="ltr"')}
    </div>`;

  const collectRuleBody = (form) => ({
    is_enabled: formChecked(form, 'is_enabled') ? 1 : 0,
    min_length: formValue(form, 'min_length'),
    max_length: formValue(form, 'max_length'),
    allowed_chars: formValue(form, 'allowed_chars'),
    regex: formValue(form, 'regex'),
    error_message_ar: formValue(form, 'error_message_ar'),
    error_message_en: formValue(form, 'error_message_en'),
  });

  const passportRulesTable = (rules) => {
    if (!rules.length) return '<p>لا توجد قواعد خاصة بالدول بعد.</p>';
    const rows = rules.map((r) => `
      <tr>
        <td>${esc(r.country_name || r.country_id)} ${r.country_code ? `<small dir="ltr">(${esc(r.country_code)})</small>` : ''}</td>
        <td>${statusTag(num(r.is_enabled) === 1)}</td>
        <td dir="ltr">${dash(r.min_length)} - ${dash(r.max_length)}</td>
        <td dir="ltr">${dash(r.allowed_chars)}</td>
        <td dir="ltr">${dash(r.regex)}</td>
        <td>${dash(r.error_message_ar)}</td>
        <td>
          <button class="btn btn-outline" type="button" data-pr-edit="${esc(r.country_id)}"><i class="bi bi-pencil" aria-hidden="true"></i> تعديل</button>
          <button class="btn btn-danger" type="button" data-pr-delete="${esc(r.country_id)}"><i class="bi bi-trash" aria-hidden="true"></i> حذف</button>
        </td>
      </tr>`).join('');
    return `<div class="table-scroll"><table class="data-table"><thead><tr>
      <th>الدولة</th><th>الحالة</th><th>الطول (أدنى-أقصى)</th><th>الأحرف المسموحة</th><th>Regex</th><th>رسالة الخطأ</th><th>إجراءات</th>
    </tr></thead><tbody>${rows}</tbody></table></div>`;
  };

  const openCountryRuleForm = (host, navigation, countries, row) => {
    const isEdit = row !== null;
    const available = isEdit ? countries : countries.filter((c) => !(window.__rihlaPassportCountryIds || []).includes(String(c.id)));
    const options = available.map((c) => [c.id, `${c.name_ar}${c.code ? ` (${c.code})` : ''}`]);
    if (!options.length) { notify('لا توجد دول متاحة لإضافة قاعدة.', 'error'); return; }
    const selectedId = isEdit ? row.country_id : options[0][0];
    const content = `
      ${selectField('الدولة', 'country_id', options, selectedId, isEdit ? 'disabled' : '')}
      ${ruleFieldsBody(isEdit ? row : {})}
      <button class="btn btn-primary" type="submit"><i class="bi bi-check2-circle" aria-hidden="true"></i> ${isEdit ? 'حفظ القاعدة' : 'إضافة القاعدة'}</button>`;
    openFormModal(isEdit ? 'تعديل قاعدة دولة' : 'إضافة قاعدة دولة', content, async (form, close) => {
      const countryId = isEdit ? row.country_id : formValue(form, 'country_id');
      await request(`admin/passport-rules/countries/${encodeURIComponent(countryId)}`, { method: 'PUT', body: JSON.stringify(collectRuleBody(form)) });
      notify('تم حفظ قاعدة الدولة.', 'success');
      close();
      await passportRules(host, navigation);
    });
  };

  async function passportRules(host, navigation) {
    let rules;
    let general;
    let countries;
    try {
      const data = await request('admin/passport-rules');
      rules = data.rules || [];
      general = data.general || {};
    } catch (error) {
      host.innerHTML = `${navigation || ''}${errorPanel(error.message)}`;
      return;
    }
    try {
      countries = (await request('countries')).items || [];
    } catch (error) {
      countries = [];
    }
    window.__rihlaPassportCountryIds = rules.map((r) => String(r.country_id));

    host.innerHTML = `${navigation || ''}
      ${panel('قاعدة رقم الجواز العامة', 'bi-globe', `
        <form id="pr-general-form">${ruleFieldsBody(general)}
          <button class="btn btn-primary" type="submit"><i class="bi bi-check2-circle" aria-hidden="true"></i> حفظ القاعدة العامة</button>
        </form>`)}
      ${panel('قواعد رقم الجواز حسب الدول', 'bi-flag', passportRulesTable(rules),
        '<button class="btn btn-primary" id="pr-add" type="button"><i class="bi bi-plus-lg" aria-hidden="true"></i> إضافة قاعدة دولة</button>')}`;

    const generalForm = host.querySelector('#pr-general-form');
    generalForm.addEventListener('submit', async (event) => {
      event.preventDefault();
      const btn = generalForm.querySelector('button[type="submit"]');
      btn.disabled = true;
      try {
        await request('admin/passport-rules/general', { method: 'PUT', body: JSON.stringify(collectRuleBody(generalForm)) });
        notify('تم حفظ القاعدة العامة.', 'success');
        await passportRules(host, navigation);
      } catch (error) { btn.disabled = false; notify(error.message, 'error'); }
    });

    host.querySelector('#pr-add')?.addEventListener('click', () => openCountryRuleForm(host, navigation, countries, null));
    host.querySelectorAll('[data-pr-edit]').forEach((btn) => btn.addEventListener('click', () => {
      const row = rules.find((x) => String(x.country_id) === btn.dataset.prEdit) || null;
      if (row) openCountryRuleForm(host, navigation, countries, row);
    }));
    host.querySelectorAll('[data-pr-delete]').forEach((btn) => btn.addEventListener('click', async () => {
      if (!window.confirm('سيتم حذف قاعدة هذه الدولة. هل تريد المتابعة؟')) return;
      btn.disabled = true;
      try {
        await request(`admin/passport-rules/countries/${encodeURIComponent(btn.dataset.prDelete)}`, { method: 'DELETE' });
        notify('تم حذف قاعدة الدولة.', 'success');
        await passportRules(host, navigation);
      } catch (error) { btn.disabled = false; notify(error.message, 'error'); }
    }));
  }

  /* ============================ 4) إعدادات التسجيل ============================ */

  async function registration(host, navigation) {
    let settings;
    try {
      settings = (await request('admin/settings/registration')).settings || {};
    } catch (error) {
      host.innerHTML = `${navigation || ''}${errorPanel(error.message)}`;
      return;
    }
    host.innerHTML = `${navigation || ''}${panel('إعدادات التسجيل', 'bi-person-plus', `
      <form id="reg-form">
        <div class="form-grid">
          ${checkField('إظهار حقل البريد الإلكتروني', 'email_visible', num(settings.email_visible) === 1)}
          ${checkField('إلزام البريد الإلكتروني', 'email_required', num(settings.email_required) === 1)}
          ${checkField('إظهار حقل الهاتف', 'phone_visible', num(settings.phone_visible) === 1)}
          ${checkField('إلزام الهاتف', 'phone_required', num(settings.phone_required) === 1)}
          ${checkField('إلزام الاسم الكامل', 'full_name_required', num(settings.full_name_required) === 1)}
          ${checkField('تفعيل اسم المستخدم', 'username_enabled', num(settings.username_enabled) === 1)}
          ${field('الحد الأدنى لطول كلمة المرور', 'password_min_length', num(settings.password_min_length, 8), 'number', 'min="6" max="64"')}
        </div>
        <button class="btn btn-primary" type="submit"><i class="bi bi-check2-circle" aria-hidden="true"></i> حفظ الإعدادات</button>
      </form>`)}`;
    const form = host.querySelector('#reg-form');
    form.addEventListener('submit', async (event) => {
      event.preventDefault();
      const btn = form.querySelector('button[type="submit"]');
      btn.disabled = true;
      try {
        const body = {
          email_visible: formChecked(form, 'email_visible') ? 1 : 0,
          email_required: formChecked(form, 'email_required') ? 1 : 0,
          phone_visible: formChecked(form, 'phone_visible') ? 1 : 0,
          phone_required: formChecked(form, 'phone_required') ? 1 : 0,
          full_name_required: formChecked(form, 'full_name_required') ? 1 : 0,
          username_enabled: formChecked(form, 'username_enabled') ? 1 : 0,
          password_min_length: formValue(form, 'password_min_length'),
        };
        await request('admin/settings/registration', { method: 'PUT', body: JSON.stringify(body) });
        notify('تم حفظ إعدادات التسجيل.', 'success');
        await registration(host, navigation);
      } catch (error) { btn.disabled = false; notify(error.message, 'error'); }
    });
  }

  /* ====================== 5) الأجهزة الموثوقة والجلسات ====================== */

  const trustedDevicesTable = (items) => {
    if (!items.length) return '<p>لا توجد أجهزة مطابقة.</p>';
    const rows = items.map((d) => {
      const ident = String(d.device_identifier || '');
      const shortIdent = ident.length > 10 ? `${ident.slice(0, 10)}…` : ident;
      const active = num(d.is_trusted) === 1 && d.expired !== true;
      return `<tr>
        <td>${dash(d.user_name)}<br><small>${dash(d.user_email)}</small><br><small>${dash(d.user_phone)}</small></td>
        <td>${dash(d.device_name)}<br><small dir="ltr" title="${esc(ident)}">${esc(shortIdent)}</small></td>
        <td>${dash(d.platform)}<br><small>${dash(d.operating_system)}</small></td>
        <td>${dash(d.browser)}<br><small dir="ltr">${dash(d.last_ip_address)}</small></td>
        <td>${active ? '<span class="status active">موثوق</span>' : '<span class="status pending">غير موثوق</span>'}<br><small>${dash(d.trust_expires_at)}</small></td>
        <td>${dash(d.last_seen_at)}</td>
        <td>
          ${num(d.is_trusted) === 1
            ? `<button class="btn btn-danger" type="button" data-td-untrust="${esc(d.user_id)}" data-td-ident="${esc(ident)}"><i class="bi bi-shield-slash" aria-hidden="true"></i> إلغاء التوثيق</button>`
            : '—'}
        </td>
      </tr>`;
    }).join('');
    return `<div class="table-scroll"><table class="data-table"><thead><tr>
      <th>العميل</th><th>الجهاز</th><th>المنصة</th><th>المتصفح / IP</th><th>الثقة</th><th>آخر ظهور</th><th>إجراءات</th>
    </tr></thead><tbody>${rows}</tbody></table></div>`;
  };

  const policyTable = (policy) => {
    const keys = Object.keys(POLICY_LABELS).filter((k) => k in policy);
    const rows = keys.map((k) => {
      const raw = policy[k];
      const val = (k === 'allow_multiple_sessions' || k === 'allow_multiple_devices' || k === 'trusted_devices_enabled'
        || k === 'require_otp_new_device' || k === 'reverify_on_security_event')
        ? (num(raw) === 1 ? 'نعم' : 'لا') : dash(raw);
      return `<tr><td>${esc(POLICY_LABELS[k])}</td><td>${val}</td></tr>`;
    }).join('');
    return `<div class="table-scroll"><table class="data-table"><tbody>${rows}</tbody></table></div>`;
  };

  async function trustedDevices(host, navigation, filters = {}) {
    const query = new URLSearchParams();
    if (filters.user_id) query.set('user_id', filters.user_id);
    if (filters.platform) query.set('platform', filters.platform);
    if (filters.trusted !== undefined && filters.trusted !== '') query.set('trusted', filters.trusted);
    if (filters.search) query.set('search', filters.search);
    const qs = query.toString();

    let items;
    let policy;
    try {
      items = (await request(`admin/trusted-devices${qs ? `?${qs}` : ''}`)).items || [];
      policy = (await request('admin/trusted-devices/policy')).policy || {};
    } catch (error) {
      host.innerHTML = `${navigation || ''}${errorPanel(error.message)}`;
      return;
    }

    const filterMarkup = `<form id="td-filter" class="form-grid">
      ${field('معرّف العميل', 'user_id', filters.user_id || '', 'number', 'min="0"')}
      ${field('المنصة', 'platform', filters.platform || '', 'text', 'dir="ltr" placeholder="web / android / ios"')}
      ${selectField('حالة الثقة', 'trusted', [['', 'الكل'], ['1', 'موثوق'], ['0', 'غير موثوق']], filters.trusted ?? '')}
      ${field('بحث (اسم/بريد/هاتف/جهاز)', 'search', filters.search || '')}
      <div class="field"><button class="btn btn-primary" type="submit"><i class="bi bi-funnel" aria-hidden="true"></i> تصفية</button></div>
    </form>`;

    host.innerHTML = `${navigation || ''}
      ${panel('سياسة الأجهزة والجلسات', 'bi-shield-lock', policyTable(policy))}
      ${panel('الأجهزة الموثوقة', 'bi-phone', `${filterMarkup}${trustedDevicesTable(items)}`)}`;

    const filterForm = host.querySelector('#td-filter');
    filterForm.addEventListener('submit', async (event) => {
      event.preventDefault();
      await trustedDevices(host, navigation, {
        user_id: formValue(filterForm, 'user_id'),
        platform: formValue(filterForm, 'platform'),
        trusted: formValue(filterForm, 'trusted'),
        search: formValue(filterForm, 'search'),
      });
    });

    host.querySelectorAll('[data-td-untrust]').forEach((btn) => btn.addEventListener('click', async () => {
      if (!window.confirm('سيتم إلغاء توثيق هذا الجهاز. هل تريد المتابعة؟')) return;
      btn.disabled = true;
      try {
        await request(`admin/trusted-devices/${encodeURIComponent(btn.dataset.tdUntrust)}/${encodeURIComponent(btn.dataset.tdIdent)}/untrust`, { method: 'POST' });
        notify('تم إلغاء توثيق الجهاز.', 'success');
        await trustedDevices(host, navigation, filters);
      } catch (error) { btn.disabled = false; notify(error.message, 'error'); }
    }));
  }

  /* ============================ 6) قوالب التذاكر ============================ */

  const ticketTemplatesTable = (items) => {
    if (!items.length) return '<p>لا توجد قوالب بعد.</p>';
    const rows = items.map((t) => {
      const isDefault = num(t.is_default) === 1;
      return `<tr>
        <td>${esc(t.name)}${isDefault ? ' <span class="status active">افتراضي</span>' : ''}</td>
        <td>${esc(CHANNEL_LABELS[t.channel] || t.channel)}</td>
        <td>${statusTag(num(t.is_active) === 1)}</td>
        <td>${dash(t.title)}</td>
        <td>
          <button class="btn btn-outline" type="button" data-tt-edit="${esc(t.id)}"><i class="bi bi-pencil" aria-hidden="true"></i> تعديل</button>
          <button class="btn btn-outline" type="button" data-tt-dup="${esc(t.id)}"><i class="bi bi-files" aria-hidden="true"></i> نسخ</button>
          ${isDefault ? '' : `<button class="btn btn-outline" type="button" data-tt-default="${esc(t.id)}"><i class="bi bi-star" aria-hidden="true"></i> افتراضي</button>`}
          ${isDefault ? '' : `<button class="btn btn-outline" type="button" data-tt-toggle="${esc(t.id)}"><i class="bi bi-toggle2-on" aria-hidden="true"></i> ${num(t.is_active) === 1 ? 'تعطيل' : 'تفعيل'}</button>`}
          ${isDefault ? '' : `<button class="btn btn-danger" type="button" data-tt-delete="${esc(t.id)}"><i class="bi bi-trash" aria-hidden="true"></i> حذف</button>`}
        </td>
      </tr>`;
    }).join('');
    return `<div class="table-scroll"><table class="data-table"><thead><tr>
      <th>الاسم</th><th>القناة</th><th>الحالة</th><th>العنوان</th><th>إجراءات</th>
    </tr></thead><tbody>${rows}</tbody></table></div>`;
  };

  const openTicketTemplateForm = (host, navigation, row) => {
    const isEdit = row !== null;
    const t = row || {};
    const content = `
      <div class="form-grid">
        ${field('اسم القالب', 'name', isEdit ? t.name : '', 'text', 'required')}
        ${selectField('القناة', 'channel', [['shared', 'مشترك'], ['site', 'الموقع'], ['app', 'التطبيق']], isEdit ? t.channel : 'shared')}
        ${field('العنوان الظاهر', 'title', isEdit ? (t.title || '') : '')}
        ${field('مسار الشعار', 'logo_path', isEdit ? (t.logo_path || '') : '', 'text', 'dir="ltr"')}
        ${field('اللون الأساسي', 'primary_color', isEdit ? (t.primary_color || '#0B2D5D') : '#0B2D5D', 'color')}
        ${field('اللون الثانوي', 'secondary_color', isEdit ? (t.secondary_color || '#111111') : '#111111', 'color')}
        ${field('لون الخلفية', 'background_color', isEdit ? (t.background_color || '#ffffff') : '#ffffff', 'color')}
        ${field('لون النص', 'text_color', isEdit ? (t.text_color || '#111111') : '#111111', 'color')}
        ${field('الخط', 'font_family', isEdit ? (t.font_family || '') : 'IBM Plex Sans Arabic')}
        ${field('حجم الخط (%)', 'font_size_scale', num(isEdit ? t.font_size_scale : 100, 100), 'number', 'min="50" max="200"')}
        ${selectField('نمط الحدود', 'border_style', [['solid', 'متصل'], ['dashed', 'متقطع'], ['dotted', 'منقّط'], ['none', 'بدون']], isEdit ? (t.border_style || 'solid') : 'solid')}
        ${field('لون الحدود', 'border_color', isEdit ? (t.border_color || '#dddddd') : '#dddddd', 'color')}
        ${wideField('ترتيب المعلومات (مفصولة بفواصل)', 'info_order', isEdit ? ((t.info_order || []).join(', ')) : 'booking_number, passenger_name, route, date, time, seat, price, qr', 'text', 'dir="ltr"')}
        ${checkField('عرض رمز QR', 'show_qr', isEdit ? num(t.show_qr) === 1 : true)}
        ${checkField('القالب مفعّل', 'is_active', isEdit ? num(t.is_active) === 1 : true)}
      </div>
      ${textareaField('معلومات التواصل', 'contact_info', isEdit ? (t.contact_info || '') : '')}
      ${textareaField('الشروط والأحكام', 'terms', isEdit ? (t.terms || '') : '')}
      ${textareaField('ترويسة (HTML)', 'header_html', isEdit ? (t.header_html || '') : '')}
      ${textareaField('تذييل (HTML)', 'footer_html', isEdit ? (t.footer_html || '') : '')}
      <button class="btn btn-primary" type="submit"><i class="bi bi-check2-circle" aria-hidden="true"></i> ${isEdit ? 'حفظ التعديلات' : 'إنشاء القالب'}</button>`;
    openFormModal(isEdit ? 'تعديل قالب' : 'إنشاء قالب', content, async (form, close) => {
      const body = {
        name: formValue(form, 'name'),
        channel: formValue(form, 'channel'),
        title: formValue(form, 'title'),
        logo_path: formValue(form, 'logo_path'),
        primary_color: formValue(form, 'primary_color'),
        secondary_color: formValue(form, 'secondary_color'),
        background_color: formValue(form, 'background_color'),
        text_color: formValue(form, 'text_color'),
        font_family: formValue(form, 'font_family'),
        font_size_scale: formValue(form, 'font_size_scale'),
        border_style: formValue(form, 'border_style'),
        border_color: formValue(form, 'border_color'),
        info_order: formValue(form, 'info_order').split(',').map((s) => s.trim()).filter(Boolean),
        show_qr: formChecked(form, 'show_qr') ? 1 : 0,
        is_active: formChecked(form, 'is_active') ? 1 : 0,
        contact_info: formValue(form, 'contact_info'),
        terms: formValue(form, 'terms'),
        header_html: formValue(form, 'header_html'),
        footer_html: formValue(form, 'footer_html'),
      };
      const path = isEdit ? `admin/ticket-templates/${row.id}` : 'admin/ticket-templates';
      await request(path, { method: isEdit ? 'PUT' : 'POST', body: JSON.stringify(body) });
      notify(isEdit ? 'تم تعديل القالب.' : 'تم إنشاء القالب.', 'success');
      close();
      await ticketTemplates(host, navigation);
    });
  };

  async function ticketTemplates(host, navigation) {
    let items;
    try {
      items = (await request('admin/ticket-templates')).items || [];
    } catch (error) {
      host.innerHTML = `${navigation || ''}${errorPanel(error.message)}`;
      return;
    }
    host.innerHTML = `${navigation || ''}${panel('قوالب التذاكر', 'bi-ticket-perforated', ticketTemplatesTable(items),
      '<button class="btn btn-primary" id="tt-add" type="button"><i class="bi bi-plus-lg" aria-hidden="true"></i> إنشاء قالب</button>')}`;
    host.querySelector('#tt-add')?.addEventListener('click', () => openTicketTemplateForm(host, navigation, null));
    host.querySelectorAll('[data-tt-edit]').forEach((btn) => btn.addEventListener('click', () => {
      const row = items.find((x) => String(x.id) === btn.dataset.ttEdit) || null;
      if (row) openTicketTemplateForm(host, navigation, row);
    }));
    const bindSimple = (btn, id, action, message) => btn.addEventListener('click', async () => {
      btn.disabled = true;
      try {
        await request(`admin/ticket-templates/${id}/${action}`, { method: 'POST' });
        notify(message, 'success');
        await ticketTemplates(host, navigation);
      } catch (error) { btn.disabled = false; notify(error.message, 'error'); }
    });
    host.querySelectorAll('[data-tt-dup]').forEach((btn) => bindSimple(btn, btn.dataset.ttDup, 'duplicate', 'تم نسخ القالب.'));
    host.querySelectorAll('[data-tt-default]').forEach((btn) => bindSimple(btn, btn.dataset.ttDefault, 'default', 'تم تعيين القالب الافتراضي.'));
    host.querySelectorAll('[data-tt-toggle]').forEach((btn) => bindSimple(btn, btn.dataset.ttToggle, 'toggle', 'تم تحديث حالة القالب.'));
    host.querySelectorAll('[data-tt-delete]').forEach((btn) => btn.addEventListener('click', async () => {
      if (!window.confirm('سيتم حذف هذا القالب. هل تريد المتابعة؟')) return;
      btn.disabled = true;
      try {
        await request(`admin/ticket-templates/${btn.dataset.ttDelete}`, { method: 'DELETE' });
        notify('تم حذف القالب.', 'success');
        await ticketTemplates(host, navigation);
      } catch (error) { btn.disabled = false; notify(error.message, 'error'); }
    }));
  }

  window.RihlaAdminSettings = { passengerFields, visaTypes, passportRules, registration, trustedDevices, ticketTemplates };
})();
