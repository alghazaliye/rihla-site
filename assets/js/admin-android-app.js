/* وحدة إدارة تطبيق Android — تبويبات: الهوية والإعدادات، الأقسام، الصفحة الرئيسية، الاتصال بالخادم، الإصدارات، سجل الأخطاء.
   لا تُنفّذ الوحدة شيئًا عند التحميل سوى تعريف الكائن العام window.RihlaAndroidApp، وتُستدعى render(host) من app.js عند الحاجة. */
(() => {
  'use strict';

  if (typeof window === 'undefined' || typeof document === 'undefined') return;

  /* ------------------------------ أدوات عامة ------------------------------ */

  // تُقرأ القيم كسولًا داخل الدوال حتى لا نلمس document.body في وقت التحميل.
  const getApiBase = () => document.body?.dataset.apiBase || '../api/v1';
  const getCsrf = () => document.querySelector('meta[name="csrf-token"]')?.content || '';

  const routeUrl = (path) => {
    const [route, query = ''] = String(path).split('?');
    return `${getApiBase()}/index.php?route=${encodeURIComponent(route)}${query ? `&${query}` : ''}`;
  };

  const request = async (path, options = {}) => {
    const response = await fetch(routeUrl(path), {
      credentials: 'same-origin',
      cache: 'no-store',
      ...options,
      headers: { 'Content-Type': 'application/json', 'X-CSRF-Token': getCsrf(), ...(options.headers || {}) },
    });
    const json = await response.json().catch(() => ({}));
    if (!response.ok || json.success === false) throw new Error(json.message || 'فشل الطلب.');
    return json.data ?? json;
  };

  /* تعقيم النصوص قبل إدراجها داخل HTML. */
  const esc = (v) => String(v ?? '').replace(/[&<>'"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', "'": '&#039;', '"': '&quot;' }[c]));

  /* تحويل آمن إلى عدد صحيح. */
  const toInt = (value, fallback = 0) => { const n = parseInt(value, 10); return Number.isFinite(n) ? n : fallback; };

  /* إشعار المستخدم: نستخدم الدالة العامة إن توفّرت، وإلا احتياط بسيط. */
  const notify = (message, type = 'info') => {
    if (typeof window.showToast === 'function') { window.showToast(message, type); return; }
    let host = document.querySelector('.android-app-toast-host');
    if (!host) { host = document.createElement('div'); host.className = 'android-app-toast-host'; document.body.appendChild(host); }
    const toast = document.createElement('div');
    toast.className = `android-app-toast android-app-toast-${type}`;
    toast.setAttribute('role', type === 'error' ? 'alert' : 'status');
    toast.textContent = String(message ?? '');
    host.appendChild(toast);
    window.setTimeout(() => toast.remove(), 4200);
  };

  /* ------------------------------ حقول النماذج ------------------------------ */

  /* سطر توضيحي أسفل الحقل لشرح معناه للمستخدم. */
  const fieldHint = (text) => (text ? `<small class="field-hint">${esc(text)}</small>` : '');

  const textField = (label, name, value = '', type = 'text', extra = '', hint = '') =>
    `<div class="field"><label>${esc(label)}</label><input name="${name}" type="${type}" value="${esc(value ?? '')}" ${extra}>${fieldHint(hint)}</div>`;

  const areaField = (label, name, value = '', rows = 3, extra = '', hint = '') =>
    `<div class="field"><label>${esc(label)}</label><textarea name="${name}" rows="${rows}" ${extra}>${esc(value ?? '')}</textarea>${fieldHint(hint)}</div>`;

  const selectField = (label, name, options, selected = '') =>
    `<div class="field"><label>${esc(label)}</label><select name="${name}">${options.map(([value, text]) => `<option value="${esc(value)}" ${String(selected) === String(value) ? 'selected' : ''}>${esc(text)}</option>`).join('')}</select></div>`;

  const checkField = (label, name, checked) =>
    `<div class="field"><label><input type="checkbox" name="${name}" value="1" ${checked ? 'checked' : ''}> ${esc(label)}</label></div>`;

  /* قراءة قيم النموذج. */
  const val = (form, name) => form.querySelector(`[name="${name}"]`)?.value?.trim() ?? '';
  const checked = (form, name) => form.querySelector(`[name="${name}"]`)?.checked === true;
  const listVal = (form, name) => val(form, name).split(/[\s,]+/).filter(Boolean);

  /* ربط إرسال النموذج بعملية حفظ موحّدة مع عرض الحالة. */
  const bindSave = (form, save) => {
    form.addEventListener('submit', async (event) => {
      event.preventDefault();
      const submit = form.querySelector('button[type="submit"]');
      const status = form.querySelector('[data-status]');
      if (submit) submit.disabled = true;
      if (status) status.textContent = 'جارٍ الحفظ…';
      try {
        const message = await save();
        if (status) status.textContent = 'تم الحفظ';
        if (message) notify(message, 'success');
      } catch (error) {
        if (status) status.textContent = 'فشل الحفظ';
        notify(error.message, 'error');
      } finally {
        if (submit) submit.disabled = false;
      }
    });
  };

  /* ------------------------------ تبويب: الهوية والإعدادات ------------------------------ */

  const loadIdentity = async (panel) => {
    const data = await request('admin/android-app');
    const s = data.settings || {};
    panel.innerHTML = `
      <section class="panel">
        <div class="panel-head"><div><h3>الهوية والإعدادات</h3><span class="muted">هوية التطبيق (الاسم والشعار والألوان) والنصوص التعريفية ووضع الصيانة ومهل الاتصال. تُطبق هذه القيم في تطبيق العميل عبر واجهة <b dir="ltr">settings/android-app</b>.</span></div></div>
        <div class="panel-body">
          <form data-identity-form class="form-grid">
            ${textField('اسم التطبيق', 'app_name', s.app_name, 'text', '', 'الاسم الظاهر داخل التطبيق وعلى شاشة البداية.')}
            ${textField('إصدار الـ API', 'api_version', s.api_version, 'text', 'dir="ltr"', 'إصدار واجهة الـ API التي يستدعيها التطبيق (مثال: v1).')}
            ${textField('مسار الشعار', 'logo_path', s.logo_path, 'text', 'dir="ltr"', 'رابط أو مسار صورة شعار التطبيق.')}
            ${textField('مسار شعار شاشة البداية', 'splash_logo_path', s.splash_logo_path, 'text', 'dir="ltr"', 'شعار يظهر وسط شاشة البداية (Splash).')}
            ${textField('مسار صورة شاشة البداية', 'splash_image_path', s.splash_image_path, 'text', 'dir="ltr"', 'صورة الخلفية الكاملة لشاشة البداية.')}
            <div class="field"><label>اللون الأساسي</label><input name="primary_color" type="color" value="${esc(s.primary_color || '#0b6e4f')}">${fieldHint('اللون الرئيسي للأزرار والعناوين في التطبيق.')}</div>
            <div class="field"><label>اللون الثانوي</label><input name="secondary_color" type="color" value="${esc(s.secondary_color || '#111111')}">${fieldHint('لون النصوص الثانوية والعناصر المساندة.')}</div>
            <div class="field"><label>لون الخلفية</label><input name="background_color" type="color" value="${esc(s.background_color || '#ffffff')}">${fieldHint('لون خلفية شاشات التطبيق.')}</div>
            ${textField('مهلة الاتصال (ثوانٍ)', 'connect_timeout_seconds', toInt(s.connect_timeout_seconds, 15), 'number', 'min="5" max="120"', 'أقصى مدة انتظار لإنشاء الاتصال بالخادم.')}
            ${textField('مهلة الاستجابة (ثوانٍ)', 'response_timeout_seconds', toInt(s.response_timeout_seconds, 30), 'number', 'min="5" max="300"', 'أقصى مدة انتظار لرد الخادم قبل اعتبار الطلب فاشلًا.')}
            ${areaField('النص التعريفي', 'intro_text', s.intro_text, 3, 'maxlength="600"', 'نص تعريفي قصير يظهر للمستخدم داخل التطبيق.')}
            <div class="field"><label>آخر اتصال مُختبر</label><input type="text" value="${esc(s.last_connection_test_at || '—')}" disabled>${fieldHint('وقت آخر اختبار اتصال من تبويب «الاتصال بالخادم».')}</div>
            <div class="field"><label>حالة آخر اختبار</label><input type="text" value="${esc(s.last_connection_test_status || '—')}" disabled>${fieldHint('نتيجة آخر اختبار اتصال (نجح/فشل).')}</div>
            <div class="field"><label>وضع الصيانة</label><label><input type="checkbox" name="maintenance_mode" value="1" ${toInt(s.maintenance_mode) === 1 ? 'checked' : ''}> تفعيل وضع الصيانة</label>${fieldHint('عند التفعيل يرى المستخدمون رسالة الصيانة بدل استخدام التطبيق.')}</div>
            ${areaField('رسالة الصيانة', 'maintenance_message', s.maintenance_message, 2, 'maxlength="600"', 'الرسالة التي تظهر للمستخدمين أثناء وضع الصيانة.')}
            <div class="field"><button class="btn btn-primary" type="submit"><i class="bi bi-save2" aria-hidden="true"></i> حفظ الإعدادات</button><span class="settings-save-status" data-status></span></div>
          </form>
        </div>
      </section>`;
    const form = panel.querySelector('[data-identity-form]');
    bindSave(form, async () => {
      await request('admin/android-app', { method: 'PUT', body: JSON.stringify({
        app_name: val(form, 'app_name'),
        api_version: val(form, 'api_version'),
        logo_path: val(form, 'logo_path'),
        splash_logo_path: val(form, 'splash_logo_path'),
        splash_image_path: val(form, 'splash_image_path'),
        primary_color: val(form, 'primary_color'),
        secondary_color: val(form, 'secondary_color'),
        background_color: val(form, 'background_color'),
        connect_timeout_seconds: toInt(val(form, 'connect_timeout_seconds'), 15),
        response_timeout_seconds: toInt(val(form, 'response_timeout_seconds'), 30),
        intro_text: val(form, 'intro_text'),
        maintenance_mode: checked(form, 'maintenance_mode'),
        maintenance_message: val(form, 'maintenance_message'),
      }) });
      return 'تم حفظ إعدادات تطبيق Android.';
    });
  };

  /* ------------------------------ تبويب: الأقسام ------------------------------ */

  const sectionFormHtml = (row) => {
    const r = row || {};
    const isEdit = !!row;
    return `
      <form data-editor-form class="form-grid" data-id="${esc(r.id ?? '')}">
        ${textField('مفتاح القسم *', 'section_key', r.section_key, 'text', 'dir="ltr"')}
        ${textField('العنوان بالعربية *', 'title_ar', r.title_ar)}
        ${textField('العنوان بالإنجليزية', 'title_en', r.title_en, 'text', 'dir="ltr"')}
        ${textField('الأيقونة (bootstrap-icons)', 'icon', r.icon, 'text', 'dir="ltr" placeholder="bi-grid"')}
        ${areaField('الوصف بالعربية', 'description_ar', r.description_ar, 2, 'maxlength="400"')}
        ${areaField('الوصف بالإنجليزية', 'description_en', r.description_en, 2, 'maxlength="400"')}
        ${textField('مسار الصورة', 'image_path', r.image_path, 'text', 'dir="ltr"')}
        ${textField('ترتيب العرض', 'sort_order', toInt(r.sort_order, 0), 'number', 'min="0" max="999"')}
        ${checkField('ظاهر في التطبيق', 'is_visible', toInt(r.is_visible ?? 1, 1) === 1)}
        ${checkField('يظهر في الصفحة الرئيسية', 'show_on_home', toInt(r.show_on_home ?? 1, 1) === 1)}
        ${checkField('يظهر في شريط التنقّل', 'show_in_nav', toInt(r.show_in_nav ?? 1, 1) === 1)}
        ${checkField('يتطلب تسجيل الدخول', 'requires_login', toInt(r.requires_login ?? 0, 0) === 1)}
        <div class="field">
          <button class="btn btn-primary" type="submit"><i class="bi bi-check2-circle" aria-hidden="true"></i> ${isEdit ? 'حفظ التعديلات' : 'إضافة القسم'}</button>
          <button class="btn btn-outline" type="button" data-editor-cancel>إلغاء</button>
          <span class="settings-save-status" data-status></span>
        </div>
      </form>`;
  };

  const collectSection = (form) => ({
    section_key: val(form, 'section_key'),
    title_ar: val(form, 'title_ar'),
    title_en: val(form, 'title_en'),
    description_ar: val(form, 'description_ar'),
    description_en: val(form, 'description_en'),
    icon: val(form, 'icon'),
    image_path: val(form, 'image_path'),
    sort_order: toInt(val(form, 'sort_order'), 0),
    is_visible: checked(form, 'is_visible'),
    show_on_home: checked(form, 'show_on_home'),
    show_in_nav: checked(form, 'show_in_nav'),
    requires_login: checked(form, 'requires_login'),
  });

  const loadSections = async (panel) => {
    const data = await request('admin/android-app/sections');
    const items = Array.isArray(data.items) ? data.items : [];
    panel.innerHTML = `
      <section class="panel">
        <div class="panel-head"><div><h3>أقسام التطبيق</h3><span class="muted">أقسام واجهة التطبيق (مثل: الرئيسية، الرحلات). اضبط كل قسم: الاسم والأيقونة والترتيب، وهل يظهر في الصفحة الرئيسية وشريط التنقّل.</span></div>
          <button type="button" class="btn btn-primary btn-sm" data-new><i class="bi bi-plus-lg" aria-hidden="true"></i> إضافة قسم</button></div>
        <div class="panel-body">
          <div data-editor hidden></div>
          <div class="table-scroll"><table class="data-table"><thead><tr>
            <th>العنوان</th><th>المفتاح</th><th>الحالة</th><th>الترتيب</th><th>إجراءات</th>
          </tr></thead><tbody>${items.length ? items.map((row) => `
            <tr>
              <td>${esc(row.title_ar)}</td>
              <td dir="ltr">${esc(row.section_key)}</td>
              <td><span class="status ${toInt(row.is_visible) === 1 ? 'active' : 'pending'}">${toInt(row.is_visible) === 1 ? 'ظاهر' : 'مخفي'}</span></td>
              <td>${toInt(row.sort_order)}</td>
              <td>
                <button class="btn btn-outline btn-sm" type="button" data-action="edit" data-id="${toInt(row.id)}"><i class="bi bi-pencil" aria-hidden="true"></i> تعديل</button>
                <button class="btn btn-outline btn-sm" type="button" data-action="toggle" data-id="${toInt(row.id)}"><i class="bi bi-eye" aria-hidden="true"></i> ${toInt(row.is_visible) === 1 ? 'إخفاء' : 'إظهار'}</button>
                <button class="btn btn-outline btn-sm" type="button" data-action="up" data-id="${toInt(row.id)}"><i class="bi bi-arrow-up" aria-hidden="true"></i></button>
                <button class="btn btn-outline btn-sm" type="button" data-action="down" data-id="${toInt(row.id)}"><i class="bi bi-arrow-down" aria-hidden="true"></i></button>
                <button class="btn btn-danger btn-sm" type="button" data-action="delete" data-id="${toInt(row.id)}"><i class="bi bi-trash" aria-hidden="true"></i></button>
              </td>
            </tr>`).join('') : '<tr><td colspan="5" class="muted">لا توجد أقسام بعد.</td></tr>'}</tbody></table></div>
        </div>
      </section>`;

    const editor = panel.querySelector('[data-editor]');

    const openEditor = (row) => {
      editor.hidden = false;
      editor.innerHTML = sectionFormHtml(row);
      const form = editor.querySelector('[data-editor-form]');
      editor.querySelector('[data-editor-cancel]')?.addEventListener('click', () => { editor.hidden = true; editor.innerHTML = ''; });
      bindSave(form, async () => {
        if (row) await request(`admin/android-app/sections/${toInt(row.id)}`, { method: 'PUT', body: JSON.stringify(collectSection(form)) });
        else await request('admin/android-app/sections', { method: 'POST', body: JSON.stringify(collectSection(form)) });
        await loadSections(panel);
        return row ? 'تم تعديل القسم.' : 'تمت إضافة القسم.';
      });
    };

    panel.querySelector('[data-new]')?.addEventListener('click', () => openEditor(null));
    panel.querySelectorAll('[data-action]').forEach((button) => button.addEventListener('click', async () => {
      const id = toInt(button.dataset.id);
      const action = button.dataset.action;
      const row = items.find((item) => toInt(item.id) === id);
      if (action === 'edit' && row) return openEditor(row);
      button.disabled = true;
      try {
        if (action === 'toggle') {
          await request(`admin/android-app/sections/${id}/toggle`, { method: 'POST', body: '{}' });
          notify('تم تحديث حالة القسم.', 'success');
          await loadSections(panel);
        } else if (action === 'delete') {
          if (!window.confirm(`سيتم حذف القسم «${row?.title_ar ?? ''}» نهائيًا. هل تريد المتابعة؟`)) { button.disabled = false; return; }
          await request(`admin/android-app/sections/${id}`, { method: 'DELETE' });
          notify('تم حذف القسم.', 'success');
          await loadSections(panel);
        } else if (action === 'up' || action === 'down') {
          const ids = items.map((item) => toInt(item.id));
          const index = ids.indexOf(id);
          const target = index + (action === 'up' ? -1 : 1);
          if (index < 0 || target < 0 || target >= ids.length) { button.disabled = false; return; }
          [ids[index], ids[target]] = [ids[target], ids[index]];
          await request('admin/android-app/sections/reorder', { method: 'POST', body: JSON.stringify({ order: ids }) });
          notify('تم تحديث الترتيب.', 'success');
          await loadSections(panel);
        }
      } catch (error) {
        notify(error.message, 'error');
      } finally {
        button.disabled = false;
      }
    }));
  };

  /* ------------------------------ تبويب: الصفحة الرئيسية ------------------------------ */

  const elementFormHtml = (row) => {
    const r = row || {};
    const isEdit = !!row;
    return `
      <form data-editor-form class="form-grid" data-id="${esc(r.id ?? '')}">
        ${selectField('نوع العنصر', 'element_type', [['banner', 'بنر'], ['text', 'نص'], ['quick_link', 'رابط سريع']], r.element_type || 'banner')}
        ${textField('العنوان بالعربية', 'title_ar', r.title_ar)}
        ${textField('العنوان بالإنجليزية', 'title_en', r.title_en, 'text', 'dir="ltr"')}
        ${areaField('النص بالعربية', 'body_ar', r.body_ar, 2, 'maxlength="600"')}
        ${areaField('النص بالإنجليزية', 'body_en', r.body_en, 2, 'maxlength="600"')}
        ${textField('مسار الصورة', 'image_path', r.image_path, 'text', 'dir="ltr"')}
        ${textField('رابط الوجهة', 'link_url', r.link_url, 'text', 'dir="ltr" placeholder="/path أو https://..."')}
        ${textField('هدف الرابط', 'link_target', r.link_target, 'text', 'dir="ltr"')}
        ${textField('ترتيب العرض', 'sort_order', toInt(r.sort_order, 0), 'number', 'min="0" max="999"')}
        ${checkField('ظاهر في التطبيق', 'is_visible', toInt(r.is_visible ?? 1, 1) === 1)}
        <div class="field">
          <button class="btn btn-primary" type="submit"><i class="bi bi-check2-circle" aria-hidden="true"></i> ${isEdit ? 'حفظ التعديلات' : 'إضافة العنصر'}</button>
          <button class="btn btn-outline" type="button" data-editor-cancel>إلغاء</button>
          <span class="settings-save-status" data-status></span>
        </div>
      </form>`;
  };

  const collectElement = (form) => ({
    element_type: val(form, 'element_type'),
    title_ar: val(form, 'title_ar'),
    title_en: val(form, 'title_en'),
    body_ar: val(form, 'body_ar'),
    body_en: val(form, 'body_en'),
    image_path: val(form, 'image_path'),
    link_url: val(form, 'link_url'),
    link_target: val(form, 'link_target'),
    sort_order: toInt(val(form, 'sort_order'), 0),
    is_visible: checked(form, 'is_visible'),
  });

  const ELEMENT_TYPES = { banner: 'بنر', text: 'نص', quick_link: 'رابط سريع' };

  const loadHome = async (panel) => {
    const data = await request('admin/android-app/home-elements');
    const items = Array.isArray(data.items) ? data.items : [];
    panel.innerHTML = `
      <section class="panel">
        <div class="panel-head"><div><h3>عناصر الصفحة الرئيسية</h3><span class="muted">عناصر (بنرات ونصوص وروابط سريعة) تُرتَّب وتُعرض في الصفحة الرئيسية للتطبيق.</span></div>
          <button type="button" class="btn btn-primary btn-sm" data-new><i class="bi bi-plus-lg" aria-hidden="true"></i> إضافة عنصر</button></div>
        <div class="panel-body">
          <div data-editor hidden></div>
          <div class="table-scroll"><table class="data-table"><thead><tr>
            <th>النوع</th><th>العنوان</th><th>الحالة</th><th>الترتيب</th><th>إجراءات</th>
          </tr></thead><tbody>${items.length ? items.map((row) => `
            <tr>
              <td>${esc(ELEMENT_TYPES[row.element_type] || row.element_type || '')}</td>
              <td>${esc(row.title_ar)}</td>
              <td><span class="status ${toInt(row.is_visible) === 1 ? 'active' : 'pending'}">${toInt(row.is_visible) === 1 ? 'ظاهر' : 'مخفي'}</span></td>
              <td>${toInt(row.sort_order)}</td>
              <td>
                <button class="btn btn-outline btn-sm" type="button" data-action="edit" data-id="${toInt(row.id)}"><i class="bi bi-pencil" aria-hidden="true"></i> تعديل</button>
                <button class="btn btn-outline btn-sm" type="button" data-action="toggle" data-id="${toInt(row.id)}"><i class="bi bi-eye" aria-hidden="true"></i> ${toInt(row.is_visible) === 1 ? 'إخفاء' : 'إظهار'}</button>
                <button class="btn btn-outline btn-sm" type="button" data-action="up" data-id="${toInt(row.id)}"><i class="bi bi-arrow-up" aria-hidden="true"></i></button>
                <button class="btn btn-outline btn-sm" type="button" data-action="down" data-id="${toInt(row.id)}"><i class="bi bi-arrow-down" aria-hidden="true"></i></button>
                <button class="btn btn-danger btn-sm" type="button" data-action="delete" data-id="${toInt(row.id)}"><i class="bi bi-trash" aria-hidden="true"></i></button>
              </td>
            </tr>`).join('') : '<tr><td colspan="5" class="muted">لا توجد عناصر بعد.</td></tr>'}</tbody></table></div>
        </div>
      </section>`;

    const editor = panel.querySelector('[data-editor]');

    const openEditor = (row) => {
      editor.hidden = false;
      editor.innerHTML = elementFormHtml(row);
      const form = editor.querySelector('[data-editor-form]');
      editor.querySelector('[data-editor-cancel]')?.addEventListener('click', () => { editor.hidden = true; editor.innerHTML = ''; });
      bindSave(form, async () => {
        if (row) await request(`admin/android-app/home-elements/${toInt(row.id)}`, { method: 'PUT', body: JSON.stringify(collectElement(form)) });
        else await request('admin/android-app/home-elements', { method: 'POST', body: JSON.stringify(collectElement(form)) });
        await loadHome(panel);
        return row ? 'تم تعديل العنصر.' : 'تمت إضافة العنصر.';
      });
    };

    panel.querySelector('[data-new]')?.addEventListener('click', () => openEditor(null));
    panel.querySelectorAll('[data-action]').forEach((button) => button.addEventListener('click', async () => {
      const id = toInt(button.dataset.id);
      const action = button.dataset.action;
      const row = items.find((item) => toInt(item.id) === id);
      if (action === 'edit' && row) return openEditor(row);
      button.disabled = true;
      try {
        if (action === 'toggle') {
          await request(`admin/android-app/home-elements/${id}/toggle`, { method: 'POST', body: '{}' });
          notify('تم تحديث حالة العنصر.', 'success');
          await loadHome(panel);
        } else if (action === 'delete') {
          if (!window.confirm(`سيتم حذف العنصر «${row?.title_ar ?? ''}» نهائيًا. هل تريد المتابعة؟`)) { button.disabled = false; return; }
          await request(`admin/android-app/home-elements/${id}`, { method: 'DELETE' });
          notify('تم حذف العنصر.', 'success');
          await loadHome(panel);
        } else if (action === 'up' || action === 'down') {
          const ids = items.map((item) => toInt(item.id));
          const index = ids.indexOf(id);
          const target = index + (action === 'up' ? -1 : 1);
          if (index < 0 || target < 0 || target >= ids.length) { button.disabled = false; return; }
          [ids[index], ids[target]] = [ids[target], ids[index]];
          await request('admin/android-app/home-elements/reorder', { method: 'POST', body: JSON.stringify({ order: ids }) });
          notify('تم تحديث الترتيب.', 'success');
          await loadHome(panel);
        }
      } catch (error) {
        notify(error.message, 'error');
      } finally {
        button.disabled = false;
      }
    }));
  };

  /* ------------------------------ تبويب: الاتصال بالخادم ------------------------------ */

  const loadConnection = async (panel) => {
    const data = await request('admin/android-app');
    const s = data.settings || {};
    panel.innerHTML = `
      <section class="panel">
        <div class="panel-head"><div><h3>إعدادات الاتصال بالخادم</h3><span class="muted">عناوين الـ API لكل بيئة (تطوير/اختبار/إنتاج) ومهل الاتصال، وقائمة المضيفين المسموح باختبار الاتصال بهم لمنع الوصول غير الآمن.</span></div></div>
        <div class="panel-body">
          <form data-connection-form class="form-grid">
            ${textField('عنوان API للتطوير', 'api_url_development', s.api_url_development, 'text', 'dir="ltr" placeholder="https://..."', 'العنوان المستخدم أثناء التطوير.')}
            ${textField('عنوان API للاختبار (Staging)', 'api_url_staging', s.api_url_staging, 'text', 'dir="ltr" placeholder="https://..."', 'عنوان بيئة الاختبار قبل النشر.')}
            ${textField('عنوان API للإنتاج', 'api_url_production', s.api_url_production, 'text', 'dir="ltr" placeholder="https://..."', 'العنوان الرسمي الذي يستخدمه التطبيق للنشر.')}
            ${textField('مهلة الاتصال (ثوانٍ)', 'connect_timeout_seconds', toInt(s.connect_timeout_seconds, 15), 'number', 'min="5" max="120"')}
            ${textField('مهلة الاستجابة (ثوانٍ)', 'response_timeout_seconds', toInt(s.response_timeout_seconds, 30), 'number', 'min="5" max="300"')}
            ${areaField('المضيفون الموثوقون (مفصولون بفواصل)', 'trusted_api_hosts', (Array.isArray(s.trusted_api_hosts) ? s.trusted_api_hosts.join(', ') : ''), 2, 'dir="ltr"', 'أسماء المضيفين المسموح باختبار الاتصال بهم فقط (مثال: example.com).')}
            <div class="field"><button class="btn btn-primary" type="submit"><i class="bi bi-save2" aria-hidden="true"></i> حفظ إعدادات الاتصال</button><span class="settings-save-status" data-status></span></div>
          </form>
          <hr>
          <div class="field">
            <label>عنوان الاختبار</label>
            <input type="text" dir="ltr" name="test_url" value="${esc(s.api_url_production || s.api_url_staging || '')}" placeholder="https://...">
            <button class="btn btn-outline" type="button" data-test-connection><i class="bi bi-plug" aria-hidden="true"></i> اختبار الاتصال</button>
            <span class="settings-save-status" data-test-status></span>
          </div>
          <div data-test-result class="muted"></div>
        </div>
      </section>`;
    const form = panel.querySelector('[data-connection-form]');
    bindSave(form, async () => {
      await request('admin/android-app', { method: 'PUT', body: JSON.stringify({
        api_url_development: val(form, 'api_url_development'),
        api_url_staging: val(form, 'api_url_staging'),
        api_url_production: val(form, 'api_url_production'),
        connect_timeout_seconds: toInt(val(form, 'connect_timeout_seconds'), 15),
        response_timeout_seconds: toInt(val(form, 'response_timeout_seconds'), 30),
        trusted_api_hosts: listVal(form, 'trusted_api_hosts'),
      }) });
      return 'تم حفظ إعدادات الاتصال بالخادم.';
    });

    const resultBox = panel.querySelector('[data-test-result]');
    const testButton = panel.querySelector('[data-test-connection]');
    testButton?.addEventListener('click', async () => {
      const status = panel.querySelector('[data-test-status]');
      const url = panel.querySelector('[name="test_url"]')?.value?.trim() || '';
      testButton.disabled = true;
      if (status) status.textContent = 'جارٍ الاختبار…';
      try {
        const dataTest = await request('admin/android-app/test-connection', { method: 'POST', body: JSON.stringify({ url }) });
        const result = dataTest.result || {};
        resultBox.innerHTML = `
          <p><span class="status ${result.ok ? 'active' : 'pending'}">${result.ok ? 'نجح الاتصال' : 'فشل الاتصال'}</span></p>
          <p>رمز HTTP: <b dir="ltr">${esc(result.http_status ?? '—')}</b> — الزمن: <b>${esc(result.latency_ms ?? '—')}</b> ms — المضيف: <b dir="ltr">${esc(result.host ?? '—')}</b></p>
          <p>${esc(result.message ?? '')}</p>`;
        if (status) status.textContent = result.ok ? 'تم الاختبار بنجاح' : 'فشل الاختبار';
        notify(result.message || 'اكتمل اختبار الاتصال.', result.ok ? 'success' : 'error');
      } catch (error) {
        if (status) status.textContent = 'فشل الاختبار';
        notify(error.message, 'error');
      } finally {
        testButton.disabled = false;
      }
    });
  };

  /* ------------------------------ تبويب: الإصدارات ------------------------------ */

  const loadVersions = async (panel) => {
    const data = await request('admin/android-app/versions');
    const v = data.version || {};
    panel.innerHTML = `
      <section class="panel">
        <div class="panel-head"><div><h3>إصدارات التطبيق وسياسة التحديث</h3><span class="muted">أحدث إصدار متاح والحد الأدنى المدعوم، مع تحديد هل التحديث إجباري أم اختياري ورسالة التحديث التي تظهر للمستخدم.</span></div></div>
        <div class="panel-body">
          <form data-versions-form class="form-grid">
            ${textField('أحدث إصدار', 'latest_version', v.latest_version, 'text', 'dir="ltr" placeholder="1.0.0"')}
            ${textField('أقل إصدار مدعوم', 'min_supported_version', v.min_supported_version, 'text', 'dir="ltr" placeholder="1.0.0"')}
            ${selectField('نوع التحديث', 'update_type', [['none', 'بدون'], ['optional', 'اختياري'], ['forced', 'إجباري']], v.update_type || 'none')}
            ${textField('رابط التحديث', 'update_url', v.update_url, 'text', 'dir="ltr" placeholder="https://..."')}
            ${areaField('رسالة التحديث', 'update_message', v.update_message, 3, 'maxlength="600"')}
            <div class="field"><label>آخر تحديث</label><input type="text" value="${esc(v.updated_at || '—')}" disabled></div>
            <div class="field"><button class="btn btn-primary" type="submit"><i class="bi bi-save2" aria-hidden="true"></i> حفظ الإصدارات</button><span class="settings-save-status" data-status></span></div>
          </form>
        </div>
      </section>`;
    const form = panel.querySelector('[data-versions-form]');
    bindSave(form, async () => {
      await request('admin/android-app/versions', { method: 'PUT', body: JSON.stringify({
        latest_version: val(form, 'latest_version'),
        min_supported_version: val(form, 'min_supported_version'),
        update_type: val(form, 'update_type'),
        update_url: val(form, 'update_url'),
        update_message: val(form, 'update_message'),
      }) });
      await loadVersions(panel);
      return 'تم حفظ إصدارات التطبيق.';
    });
  };

  /* ------------------------------ تبويب: سجل الأخطاء ------------------------------ */

  const REPORT_STATUSES = [
    ['new', 'جديد'],
    ['reviewing', 'قيد المراجعة'],
    ['fixed', 'تم الإصلاح'],
    ['unreproducible', 'غير قابل لإعادة الإنتاج'],
  ];
  const statusLabel = (key) => (REPORT_STATUSES.find(([value]) => value === key) || [key, key])[1];

  let errorFilters = { status: '', app_version: '', search: '' };

  const loadErrors = async (panel) => {
    const params = new URLSearchParams();
    Object.entries(errorFilters).forEach(([key, value]) => { if (value !== '' && value !== null && value !== undefined) params.append(key, value); });
    const query = params.toString();
    const [listData, statsData] = await Promise.all([
      request(`admin/error-reports${query ? `?${query}` : ''}`),
      request('admin/error-reports/stats').catch(() => ({})),
    ]);
    const items = Array.isArray(listData.items) ? listData.items : [];
    const stats = statsData.stats || {};

    panel.innerHTML = `
      <section class="panel">
        <div class="panel-head"><div><h3>إحصائيات سجل الأخطاء</h3><span class="muted">لا تُعرض أي بيانات حساسة — تُستبعد الأسرار على الخادم قبل التخزين.</span></div></div>
        <div class="panel-body">
          <p>الإجمالي: <b>${toInt(stats.total)}</b> — آخر 7 أيام: <b>${toInt(stats.last_7_days)}</b></p>
          <p>${REPORT_STATUSES.map(([key, label]) => `<span class="status">${esc(label)}: ${toInt(stats.by_status?.[key] ?? 0)}</span>`).join(' ')}</p>
          ${Array.isArray(stats.by_version) && stats.by_version.length ? `<p>أكثر الإصدارات إبلاغًا: ${stats.by_version.map((row) => `<span class="status">${esc(row.app_version)} • ${toInt(row.total)}</span>`).join(' ')}</p>` : ''}
        </div>
      </section>
      <section class="panel">
        <div class="panel-head"><div><h3>سجل أخطاء التطبيق</h3></div></div>
        <div class="panel-body">
          <form data-filters-form class="form-grid">
            ${selectField('الحالة', 'status', [['', 'الكل'], ...REPORT_STATUSES], errorFilters.status)}
            ${textField('إصدار التطبيق', 'app_version', errorFilters.app_version, 'text', 'dir="ltr"')}
            ${textField('بحث', 'search', errorFilters.search)}
            <div class="field"><button class="btn btn-outline" type="submit"><i class="bi bi-funnel" aria-hidden="true"></i> تصفية</button>
              <button class="btn btn-outline" type="button" data-reset><i class="bi bi-arrow-counterclockwise" aria-hidden="true"></i> إعادة ضبط</button></div>
          </form>
          <div class="table-scroll"><table class="data-table"><thead><tr>
            <th>#</th><th>التاريخ</th><th>الإصدار</th><th>الشاشة / العملية</th><th>الرسالة</th><th>الجهاز</th><th>الحالة</th>
          </tr></thead><tbody>${items.length ? items.map((row) => `
            <tr>
              <td>${toInt(row.id)}</td>
              <td dir="ltr">${esc(row.created_at || '')}</td>
              <td dir="ltr">${esc(row.app_version || '—')}</td>
              <td>${esc(row.screen || '—')} / ${esc(row.operation || '—')}</td>
              <td>${esc(row.message || '')}</td>
              <td>${esc(row.device_model || row.device_type || '—')}</td>
              <td><select data-report-status="${toInt(row.id)}">${REPORT_STATUSES.map(([key, label]) => `<option value="${esc(key)}" ${row.status === key ? 'selected' : ''}>${esc(label)}</option>`).join('')}</select></td>
            </tr>`).join('') : '<tr><td colspan="7" class="muted">لا توجد تقارير مطابقة.</td></tr>'}</tbody></table></div>
        </div>
      </section>`;

    const filtersForm = panel.querySelector('[data-filters-form]');
    filtersForm?.addEventListener('submit', async (event) => {
      event.preventDefault();
      errorFilters = { status: val(filtersForm, 'status'), app_version: val(filtersForm, 'app_version'), search: val(filtersForm, 'search') };
      await loadErrors(panel);
    });
    filtersForm?.querySelector('[data-reset]')?.addEventListener('click', async () => {
      errorFilters = { status: '', app_version: '', search: '' };
      await loadErrors(panel);
    });

    panel.querySelectorAll('[data-report-status]').forEach((select) => select.addEventListener('change', async () => {
      const id = select.dataset.reportStatus;
      select.disabled = true;
      try {
        await request(`admin/error-reports/${toInt(id)}/status`, { method: 'PUT', body: JSON.stringify({ status: select.value }) });
        notify(`تم تحديث حالة التقرير إلى «${statusLabel(select.value)}».`, 'success');
      } catch (error) {
        notify(error.message, 'error');
      } finally {
        select.disabled = false;
      }
    }));
  };

  /* ------------------------------ التبويبات والرسم ------------------------------ */

  const TABS = [
    { key: 'identity', label: 'الهوية والإعدادات', icon: 'bi-palette', load: loadIdentity },
    { key: 'sections', label: 'الأقسام', icon: 'bi-grid-3x3-gap', load: loadSections },
    { key: 'home', label: 'الصفحة الرئيسية', icon: 'bi-house-door', load: loadHome },
    { key: 'connection', label: 'الاتصال بالخادم', icon: 'bi-plug', load: loadConnection },
    { key: 'versions', label: 'الإصدارات', icon: 'bi-box-seam', load: loadVersions },
    { key: 'errors', label: 'سجل الأخطاء', icon: 'bi-bug', load: loadErrors },
  ];

  let activeTab = 'identity';

  const activate = async (host, key) => {
    activeTab = key;
    host.querySelectorAll('[data-tab]').forEach((button) => {
      const isActive = button.dataset.tab === key;
      button.classList.toggle('btn-primary', isActive);
      button.classList.toggle('btn-outline', !isActive);
    });
    const panel = host.querySelector('[data-tab-panel]');
    if (!panel) return;
    panel.innerHTML = '<section class="panel"><div class="panel-body"><span class="muted">جارٍ التحميل…</span></div></section>';
    const tab = TABS.find((item) => item.key === key);
    try {
      await tab.load(panel);
    } catch (error) {
      panel.innerHTML = `<section class="panel"><div class="panel-body"><p class="muted"><i class="bi bi-exclamation-octagon" aria-hidden="true"></i> ${esc(error.message || 'تعذر تحميل البيانات.')}</p></div></section>`;
    }
  };

  /* الواجهة الكاملة: تبويبات داخلية تُحمَّل عند الطلب. */
  const render = async (host) => {
    if (!host || typeof document === 'undefined') return;
    host.innerHTML = `
      <section class="panel">
        <div class="panel-head"><div><h3>إدارة تطبيق Android</h3><span class="muted">الهوية والأقسام والصفحة الرئيسية وإعدادات الاتصال والإصدارات وسجل الأخطاء.</span></div></div>
        <div class="panel-body">
          <nav class="android-app-tabs" aria-label="تبويبات إدارة تطبيق Android">
            ${TABS.map((tab) => `<button type="button" class="btn btn-outline btn-sm" data-tab="${tab.key}"><i class="bi ${tab.icon}" aria-hidden="true"></i> ${esc(tab.label)}</button>`).join(' ')}
          </nav>
        </div>
      </section>
      <div data-tab-panel></div>`;
    host.querySelectorAll('[data-tab]').forEach((button) => button.addEventListener('click', () => activate(host, button.dataset.tab)));
    await activate(host, activeTab);
  };

  window.RihlaAndroidApp = { render };
})();
