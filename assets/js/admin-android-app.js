/* وحدة إدارة تطبيق Android — لوحة التحكم المركزية.
   تبويبات: ملخص التطبيق، الهوية والمظهر، السياسات والأسعار، الأقسام، الصفحة الرئيسية، خريطة المقاعد،
   الاتصال والمزامنة، الإصدارات، سجل الإعدادات والتصنيف، التغييرات والتراجع، سجل الأخطاء.
   تعتمد على واجهات PHP الفعلية فقط وتُعقم جميع القيم عبر esc() لمنع XSS. */
(() => {
  'use strict';

  if (typeof window === 'undefined' || typeof document === 'undefined') return;

  /* ------------------------------ أدوات عامة ------------------------------ */

  const getApiBase = () => document.body?.dataset.apiBase || '../api/v1';
  const getCsrf = () => document.querySelector('meta[name="csrf-token"]')?.content || '';
  const getAppBase = () => new URL(getApiBase(), location.href).pathname.replace(/\/api\/v1\/?$/, '').replace(/\/$/, '');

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

  const esc = (v) => String(v ?? '').replace(/[&<>'"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', "'": '&#039;', '"': '&quot;' }[c]));
  const toInt = (value, fallback = 0) => { const n = parseInt(value, 10); return Number.isFinite(n) ? n : fallback; };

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

  /* ------------------------------ شارات التصنيف ------------------------------ */

  const classBadge = (cls) => {
    const map = {
      instant: ['فوري عن بُعد', 'active'],
      reload: ['إعادة تحميل', 'pending'],
      new_apk: ['يتطلب APK', 'muted'],
      sensitive: ['حساس أمنيًا', 'pending'],
    };
    const [text, style] = map[cls] || [cls, 'muted'];
    return `<span class="status ${style}">${esc(text)}</span>`;
  };

  /* ------------------------------ حقول النماذج ------------------------------ */

  const fieldHint = (text) => (text ? `<small class="field-hint">${esc(text)}</small>` : '');
  const textField = (label, name, value = '', type = 'text', extra = '', hint = '') =>
    `<div class="field"><label>${esc(label)}</label><input name="${name}" type="${type}" value="${esc(value ?? '')}" ${extra}>${fieldHint(hint)}</div>`;
  const areaField = (label, name, value = '', rows = 3, extra = '', hint = '') =>
    `<div class="field"><label>${esc(label)}</label><textarea name="${name}" rows="${rows}" ${extra}>${esc(value ?? '')}</textarea>${fieldHint(hint)}</div>`;
  const selectField = (label, name, options, selected = '', hint = '') =>
    `<div class="field"><label>${esc(label)}</label><select name="${name}">${options.map(([value, text]) => `<option value="${esc(value)}" ${String(selected) === String(value) ? 'selected' : ''}>${esc(text)}</option>`).join('')}</select>${fieldHint(hint)}</div>`;
  const checkField = (label, name, checked) =>
    `<div class="field"><label><input type="checkbox" name="${name}" value="1" ${checked ? 'checked' : ''}> ${esc(label)}</label></div>`;

  const imageField = (label, name, slot, value = '', hint = '') => {
    const path = String(value || '');
    const preview = /^uploads\/[a-z0-9_\/-]+\.(jpg|jpeg|png|webp)$/i.test(path)
      ? `<img src="${getAppBase()}/${esc(path)}?v=${Date.now()}" alt="${esc(label)}" loading="lazy">`
      : '<span>لا توجد صورة</span>';
    return `<div class="field android-image-field"><label>${esc(label)}</label><input name="${name}" type="text" value="${esc(value ?? '')}" dir="ltr">${fieldHint(hint)}<div class="android-image-preview" data-image-preview="${slot}">${preview}</div><label class="file-picker"><span>اختيار صورة للرفع</span><input type="file" accept="image/jpeg,image/png,image/webp" data-android-image-file="${slot}"></label><button class="btn btn-outline btn-sm" type="button" data-android-image-upload="${slot}">رفع الصورة</button><small class="field-hint">JPG أو PNG أو WEBP — حتى 8 ميغابايت.</small></div>`;
  };

  const homeImageField = (value = '') => {
    const path = String(value || '');
    const preview = /^uploads\/[a-z0-9_\/-]+\.(jpg|jpeg|png|webp)$/i.test(path)
      ? `<img src="${getAppBase()}/${esc(path)}?v=${Date.now()}" alt="معاينة صورة الصفحة الرئيسية" loading="lazy">`
      : '<span>لا توجد صورة</span>';
    return `<div class="field android-image-field wide"><label>صورة الصفحة الرئيسية</label><input name="image_path" type="text" value="${esc(path)}" dir="ltr"><small class="field-hint">الصورة التي تظهر في بطاقة البنر داخل الصفحة الرئيسية لتطبيق Android.</small><div class="android-image-preview" data-home-image-preview>${preview}</div><label class="file-picker"><span>اختيار صورة للرفع</span><input type="file" accept="image/jpeg,image/png,image/webp" data-home-image-file></label><button class="btn btn-outline btn-sm" type="button" data-home-image-upload>رفع/استبدال الصورة</button><small class="field-hint">احفظ العنصر أولًا قبل رفع الصورة إذا كان عنصرًا جديدًا.</small></div>`;
  };

  const val = (form, name) => form.querySelector(`[name="${name}"]`)?.value?.trim() ?? '';
  const checked = (form, name) => form.querySelector(`[name="${name}"]`)?.checked === true;
  const listVal = (form, name) => val(form, name).split(/[\s,]+/).filter(Boolean);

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

  /* ------------------------------ تبويب: ملخص التطبيق ------------------------------ */

  const loadOverview = async (panel) => {
    const data = await request('admin/android-app/overview');
    const o = data.overview || {};
    const conn = o.last_connection_test || {};
    const ver = o.version || {};
    const errs = o.errors || {};
    const alerts = Array.isArray(o.alerts) ? o.alerts : [];
    const migrationBanner = o.schema_migrated
      ? '<span class="status active">المخطط محدّث (Sync جاهز)</span>'
      : '<span class="status pending">ينتظر تنفيذ الترحيل 20261227_22</span>';

    panel.innerHTML = `
      <section class="panel">
        <div class="panel-head">
          <div><h3>ملخص حالة تطبيق Android</h3><span class="muted">إحصاءات مباشرة من قاعدة البيانات الفعلية — وقت الخادم (UTC): <b dir="ltr">${esc(o.server_time_utc || '—')}</b></span></div>
          <div>${migrationBanner}</div>
        </div>
        <div class="panel-body">
          ${alerts.length ? alerts.map((a) => `<p class="android-seat-map-note"><i class="bi bi-exclamation-triangle" aria-hidden="true"></i><span>${esc(a.message)}</span></p>`).join('') : '<p class="muted">لا توجد تنبيهات تشغيلية حالية.</p>'}
          <div class="form-grid">
            <div class="field"><label>حالة الخادم وAPI</label><input type="text" value="${o.server_status === 'online' ? 'متاح (Online)' : 'غير معروف'}" disabled></div>
            <div class="field"><label>نسخة الإعدادات (Revision)</label><input type="text" dir="ltr" value="#${toInt(o.config_revision, 1)}" disabled></div>
            <div class="field"><label>البيئة النشطة</label><input type="text" dir="ltr" value="${esc(o.active_env || 'production')}" disabled></div>
            <div class="field"><label>وضع الصيانة</label><input type="text" value="${o.maintenance_mode ? 'مفعّل' : 'متوقف (طبيعي)'}" disabled></div>
            <div class="field"><label>أحدث إصدار / الحد الأدنى</label><input type="text" dir="ltr" value="${esc(ver.latest_version || '—')} (min: ${esc(ver.min_supported_version || '—')})" disabled></div>
            <div class="field"><label>آخر مزامنة من عميل Android</label><input type="text" dir="ltr" value="${esc(o.last_client_sync_at || 'لم تسجّل بعد')}" disabled></div>
            <div class="field"><label>آخر اختبار اتصال</label><input type="text" dir="ltr" value="${esc(conn.status || '—')} ${conn.http_code ? `HTTP ${toInt(conn.http_code)}` : ''} ${conn.latency_ms !== null && conn.latency_ms !== undefined ? `(${toInt(conn.latency_ms)} ms)` : ''}" disabled></div>
            <div class="field"><label>الأقسام الظاهرة / الإجمالي</label><input type="text" value="${toInt(o.sections?.visible)} / ${toInt(o.sections?.total)}" disabled></div>
            <div class="field"><label>عناصر الرئيسية الظاهرة / الإجمالي</label><input type="text" value="${toInt(o.home_elements?.visible)} / ${toInt(o.home_elements?.total)}" disabled></div>
            <div class="field"><label>تقارير الأخطاء (الإجمالي / 7 أيام / جديد)</label><input type="text" value="${toInt(errs.total)} / ${toInt(errs.last_7_days)} / ${toInt(errs.by_status?.new)}" disabled></div>
            <div class="field"><label>الجلسات النشطة</label><input type="text" value="${o.active_sessions === null || o.active_sessions === undefined ? 'غير متاح' : toInt(o.active_sessions)}" disabled></div>
            <div class="field"><label>الأجهزة الموثوقة</label><input type="text" value="${o.trusted_devices === null || o.trusted_devices === undefined ? 'غير متاح' : toInt(o.trusted_devices)}" disabled></div>
          </div>
          <p class="muted">رابط الإنتاج الحالي: <b dir="ltr">${esc(o.api_url_production || 'الافتراضي المدمج الآمن')}</b>${o.api_url_fallback ? ` — الرابط البديل: <b dir="ltr">${esc(o.api_url_fallback)}</b>` : ''}</p>
        </div>
      </section>`;
  };

  /* ------------------------------ تبويب: الهوية والمظهر ------------------------------ */

  const loadIdentity = async (panel) => {
    const data = await request('admin/android-app');
    const s = data.settings || {};
    panel.innerHTML = `
      <section class="panel">
        <div class="panel-head"><div><h3>الهوية والمظهر والإعدادات العامة</h3><span class="muted">إعدادات تشغيلية فورية تُرسل عبر <b dir="ltr">settings/android-app/sync</b> — النسخة الحالية: <b dir="ltr">#${toInt(s.config_revision, 1)}</b>.</span></div>${classBadge('instant')}</div>
        <div class="panel-body">
          <form data-identity-form class="form-grid">
            ${textField('اسم التطبيق', 'app_name', s.app_name, 'text', '', 'الاسم الظاهر داخل التطبيق وعلى شاشة البداية.')}
            ${areaField('وصف التطبيق', 'app_description', s.app_description, 2, 'maxlength="600"', 'وصف تعريفي يظهر في صفحة حول التطبيق.')}
            ${areaField('النص التعريفي', 'intro_text', s.intro_text, 2, 'maxlength="600"', 'نص ترحيبي قصير داخل التطبيق.')}
            ${imageField('مسار الشعار', 'logo_path', 'logo', s.logo_path, 'شعار التطبيق الرئيسي.')}
            ${imageField('مسار شعار شاشة البداية', 'splash_logo_path', 'splash_logo', s.splash_logo_path, 'يظهر وسط شاشة البداية (Splash).')}
            ${imageField('مسار صورة شاشة البداية', 'splash_image_path', 'splash_image', s.splash_image_path, 'خلفية شاشة البداية.')}
            <div class="field"><label>اللون الأساسي</label><input name="primary_color" type="color" value="${esc(s.primary_color || '#0B2D5D')}">${fieldHint('فوري — اللون الرئيسي للأزرار والعناوين.')}</div>
            <div class="field"><label>اللون الثانوي</label><input name="secondary_color" type="color" value="${esc(s.secondary_color || '#007BFF')}">${fieldHint('فوري — العناصر المساندة.')}</div>
            <div class="field"><label>لون الخلفية</label><input name="background_color" type="color" value="${esc(s.background_color || '#FFFFFF')}">${fieldHint('فوري — خلفية الوضع النهاري.')}</div>
            ${selectField('سياسة الوضع الليلي', 'dark_mode_policy', [['user_choice', 'اختيار المستخدم'], ['system', 'حسب النظام'], ['force_dark', 'فرض الليلي'], ['force_light', 'فرض النهاري']], s.dark_mode_policy || 'user_choice')}
            ${selectField('عائلة الخط', 'font_family', [['default', 'افتراضي التطبيق'], ['cairo', 'Cairo'], ['tajawal', 'Tajawal'], ['ibm_plex_arabic', 'IBM Plex Arabic'], ['system', 'خط النظام']], s.font_family || 'default', 'يتطلب إعادة تحميل للتطبيق.')}
            ${selectField('اتجاه الواجهة', 'force_direction', [['auto', 'تلقائي حسب اللغة'], ['rtl', 'من اليمين لليسار (RTL)'], ['ltr', 'من اليسار لليمين (LTR)']], s.force_direction || 'auto')}
            <div class="android-settings-subsection wide"><div><h4>الدعم والوصول والروابط القانونية</h4><p>تظهر في شاشة المساعدة والحساب والإعدادات.</p></div><div class="form-grid">
              ${textField('بريد الدعم', 'support_email', s.support_email, 'email', 'dir="ltr" placeholder="support@example.com"')}
              ${textField('هاتف الدعم', 'support_phone', s.support_phone, 'tel', 'dir="ltr" placeholder="+967..."')}
              ${textField('رابط سياسة الخصوصية', 'privacy_url', s.privacy_url, 'url', 'dir="ltr" placeholder="https://..."')}
              ${textField('رابط الشروط والأحكام', 'terms_url', s.terms_url, 'url', 'dir="ltr" placeholder="https://..."')}
              ${textField('رابط التطبيق في المتجر', 'play_store_url', s.play_store_url, 'url', 'dir="ltr" placeholder="https://play.google.com/..."')}
              ${selectField('اللغة الافتراضية', 'default_language', [['ar', 'العربية'], ['en', 'English']], s.default_language || 'ar')}
              ${checkField('السماح بتصفح التطبيق قبل تسجيل الدخول', 'allow_guest_browsing', toInt(s.allow_guest_browsing, 1) === 1)}
              ${checkField('تفعيل إشعارات التطبيق', 'push_notifications_enabled', toInt(s.push_notifications_enabled, 1) === 1)}
              ${checkField('إظهار بيانات الدعم داخل التطبيق', 'show_support_contact', toInt(s.show_support_contact, 1) === 1)}
            </div></div>
            <div class="field"><label>وضع الصيانة</label><label><input type="checkbox" name="maintenance_mode" value="1" ${toInt(s.maintenance_mode) === 1 ? 'checked' : ''}> تفعيل وضع الصيانة</label>${fieldHint('يوقف الاستخدام فورًا ويعرض رسالة الصيانة.')}</div>
            ${areaField('رسالة الصيانة', 'maintenance_message', s.maintenance_message, 2, 'maxlength="600"')}
            ${textField('سبب التعديل (اختياري للتدقيق)', 'reason', '', 'text', 'maxlength="300" placeholder="مثال: تحديث شعار الموسم"')}
            <div class="field"><button class="btn btn-primary" type="submit"><i class="bi bi-save2" aria-hidden="true"></i> حفظ الهوية والإعدادات</button><span class="settings-save-status" data-status></span></div>
          </form>
        </div>
      </section>`;

    const form = panel.querySelector('[data-identity-form]');
    const previewPath = (path) => /^uploads\/[a-z0-9_\/-]+\.(jpg|jpeg|png|webp)$/i.test(String(path || '')) ? `${getAppBase()}/${esc(path)}?v=${Date.now()}` : '';
    panel.querySelectorAll('[data-android-image-file]').forEach((input) => input.addEventListener('change', () => {
      const file = input.files?.[0];
      const preview = panel.querySelector(`[data-image-preview="${input.dataset.androidImageFile}"]`);
      if (file && preview) preview.innerHTML = `<img src="${URL.createObjectURL(file)}" alt="معاينة الصورة المختارة">`;
    }));
    panel.querySelectorAll('[data-android-image-upload]').forEach((button) => button.addEventListener('click', async () => {
      const slot = button.dataset.androidImageUpload;
      const file = panel.querySelector(`[data-android-image-file="${slot}"]`)?.files?.[0];
      if (!file) { notify('اختر صورة أولًا.', 'error'); return; }
      button.disabled = true;
      try {
        const body = new FormData(); body.append('slot', slot); body.append('file', file);
        const response = await fetch(routeUrl('admin/android-app/media'), { method: 'POST', credentials: 'same-origin', headers: { Accept: 'application/json', 'X-CSRF-Token': getCsrf() }, body });
        const payload = await response.json().catch(() => ({}));
        if (!response.ok || !payload.success) throw new Error(payload.message || 'تعذر رفع الصورة.');
        const media = payload.data?.media || {};
        const pathInput = panel.querySelector(`[name="${slot === 'logo' ? 'logo_path' : slot === 'splash_logo' ? 'splash_logo_path' : 'splash_image_path'}"]`);
        if (pathInput) pathInput.value = media.path || '';
        const preview = panel.querySelector(`[data-image-preview="${slot}"]`);
        if (preview) preview.innerHTML = media.path ? `<img src="${previewPath(media.path)}" alt="معاينة الصورة" loading="lazy">` : '<span>لا توجد صورة</span>';
        notify('تم رفع الصورة وتحديث مسارها.', 'success');
      } catch (error) { notify(error.message, 'error'); } finally { button.disabled = false; }
    }));

    bindSave(form, async () => {
      await request('admin/android-app', { method: 'PUT', body: JSON.stringify({
        app_name: val(form, 'app_name'),
        app_description: val(form, 'app_description'),
        intro_text: val(form, 'intro_text'),
        logo_path: val(form, 'logo_path'),
        splash_logo_path: val(form, 'splash_logo_path'),
        splash_image_path: val(form, 'splash_image_path'),
        primary_color: val(form, 'primary_color'),
        secondary_color: val(form, 'secondary_color'),
        background_color: val(form, 'background_color'),
        dark_mode_policy: val(form, 'dark_mode_policy'),
        font_family: val(form, 'font_family'),
        force_direction: val(form, 'force_direction'),
        support_email: val(form, 'support_email'),
        support_phone: val(form, 'support_phone'),
        privacy_url: val(form, 'privacy_url'),
        terms_url: val(form, 'terms_url'),
        play_store_url: val(form, 'play_store_url'),
        default_language: val(form, 'default_language'),
        allow_guest_browsing: checked(form, 'allow_guest_browsing'),
        push_notifications_enabled: checked(form, 'push_notifications_enabled'),
        show_support_contact: checked(form, 'show_support_contact'),
        maintenance_mode: checked(form, 'maintenance_mode'),
        maintenance_message: val(form, 'maintenance_message'),
        reason: val(form, 'reason'),
      }) });
      return 'تم حفظ إعدادات الهوية والمظهر ورفع رقم النسخة.';
    });
  };

  /* ------------------------------ تبويب: السياسات والرحلات والأسعار ------------------------------ */

  const loadPolicies = async (panel) => {
    const [appData, regData, tripData] = await Promise.all([
      request('admin/android-app'),
      request('admin/settings/registration').catch(() => ({ error: true })),
      request('admin/trip-display-settings').catch(() => ({ error: true })),
    ]);
    const s = appData.settings || {};
    const reg = regData.settings || null;
    const td = tripData.settings || null;

    panel.innerHTML = `
      <section class="panel">
        <div class="panel-head"><div><h3>عرض الأسعار داخل تطبيق Android (عرض فقط)</h3><span class="muted">هذه الخيارات تتحكم في إظهار التفاصيل للمستخدم فقط ولا تعدّل أي منطق مالي أو عمولات أو أرصدة.</span></div>${classBadge('instant')}</div>
        <div class="panel-body">
          <form data-price-display-form class="form-grid">
            ${checkField('إظهار بند الرسوم', 'price_show_fees', toInt(s.price_show_fees, 1) === 1)}
            ${checkField('إظهار بند الخصومات', 'price_show_discounts', toInt(s.price_show_discounts, 1) === 1)}
            ${checkField('إظهار بند الضرائب', 'price_show_taxes', toInt(s.price_show_taxes, 0) === 1)}
            <div class="field"><button class="btn btn-primary" type="submit"><i class="bi bi-save2" aria-hidden="true"></i> حفظ خيارات عرض الأسعار</button><span class="settings-save-status" data-status></span></div>
          </form>
        </div>
      </section>
      <section class="panel">
        <div class="panel-head"><div><h3>سياسات تسجيل الدخول والحسابات (مشتركة مع الموقع)</h3><span class="muted">مرتبطة مباشرة بـ <b dir="ltr">admin/settings/registration</b> — لا توجد نسخ مكررة.</span></div><a class="btn btn-outline btn-sm" href="otp_settings.php"><i class="bi bi-shield-lock" aria-hidden="true"></i> إعدادات OTP</a></div>
        <div class="panel-body">
          ${reg ? `<form data-reg-form class="form-grid">
            ${checkField('إظهار حقل البريد الإلكتروني', 'email_visible', toInt(reg.email_visible, 1) === 1)}
            ${checkField('إلزام البريد الإلكتروني', 'email_required', toInt(reg.email_required, 1) === 1)}
            ${checkField('إظهار حقل الهاتف', 'phone_visible', toInt(reg.phone_visible, 1) === 1)}
            ${checkField('إلزام الهاتف', 'phone_required', toInt(reg.phone_required, 1) === 1)}
            ${checkField('إلزام الاسم الكامل', 'full_name_required', toInt(reg.full_name_required, 1) === 1)}
            ${checkField('تفعيل اسم المستخدم', 'username_enabled', toInt(reg.username_enabled, 0) === 1)}
            ${textField('الحد الأدنى لكلمة المرور', 'password_min_length', toInt(reg.password_min_length, 8), 'number', 'min="6" max="64"')}
            <div class="field"><button class="btn btn-primary" type="submit"><i class="bi bi-save2" aria-hidden="true"></i> حفظ سياسة التسجيل</button><span class="settings-save-status" data-status></span></div>
          </form>` : '<p class="muted">يتطلب صلاحية إدارة إعدادات التسجيل.</p>'}
        </div>
      </section>
      <section class="panel">
        <div class="panel-head"><div><h3>عرض الرحلات وطرق الدفع المسموح بها (مشتركة)</h3><span class="muted">مرتبطة مباشرة بـ <b dir="ltr">admin/trip-display-settings</b>.</span></div></div>
        <div class="panel-body">
          ${td ? `<form data-trip-display-form class="form-grid">
            ${checkField('إظهار المقاعد المتاحة', 'show_available_seats', toInt(td.show_available_seats, 1) === 1)}
            ${checkField('إظهار شارة تغيّر السعر', 'show_price_change_badge', toInt(td.show_price_change_badge, 0) === 1)}
            ${checkField('إظهار زر الحجوزات', 'show_bookings_button', toInt(td.show_bookings_button, 1) === 1)}
            ${checkField('السماح بالتحويل البنكي', 'allow_bank_transfer', toInt(td.allow_bank_transfer, 1) === 1)}
            ${checkField('السماح بدفع الشركة', 'allow_company_payment', toInt(td.allow_company_payment, 1) === 1)}
            ${checkField('السماح بدفع الوكيل', 'allow_agent_payment', toInt(td.allow_agent_payment, 1) === 1)}
            <div class="field"><button class="btn btn-primary" type="submit"><i class="bi bi-save2" aria-hidden="true"></i> حفظ إعدادات العرض</button><span class="settings-save-status" data-status></span></div>
          </form>` : '<p class="muted">يتطلب صلاحية إدارة الإعدادات.</p>'}
        </div>
      </section>`;

    const priceForm = panel.querySelector('[data-price-display-form]');
    if (priceForm) {
      bindSave(priceForm, async () => {
        await request('admin/android-app', { method: 'PUT', body: JSON.stringify({
          price_show_fees: checked(priceForm, 'price_show_fees'),
          price_show_discounts: checked(priceForm, 'price_show_discounts'),
          price_show_taxes: checked(priceForm, 'price_show_taxes'),
          reason: 'تحديث خيارات عرض بنود السعر',
        }) });
        return 'تم حفظ خيارات عرض الأسعار.';
      });
    }
    const regForm = panel.querySelector('[data-reg-form]');
    if (regForm) {
      bindSave(regForm, async () => {
        await request('admin/settings/registration', { method: 'PUT', body: JSON.stringify({
          email_visible: checked(regForm, 'email_visible'),
          email_required: checked(regForm, 'email_required'),
          phone_visible: checked(regForm, 'phone_visible'),
          phone_required: checked(regForm, 'phone_required'),
          full_name_required: checked(regForm, 'full_name_required'),
          username_enabled: checked(regForm, 'username_enabled'),
          password_min_length: toInt(val(regForm, 'password_min_length'), 8),
        }) });
        return 'تم حفظ سياسات التسجيل.';
      });
    }
    const tdForm = panel.querySelector('[data-trip-display-form]');
    if (tdForm) {
      bindSave(tdForm, async () => {
        await request('admin/trip-display-settings', { method: 'PUT', body: JSON.stringify({
          show_company_cost: toInt(td?.show_company_cost, 0),
          show_agent_commission: toInt(td?.show_agent_commission, 1),
          show_available_seats: checked(tdForm, 'show_available_seats'),
          show_price_change_badge: checked(tdForm, 'show_price_change_badge'),
          show_bookings_button: checked(tdForm, 'show_bookings_button'),
          allow_bank_transfer: checked(tdForm, 'allow_bank_transfer'),
          allow_company_payment: checked(tdForm, 'allow_company_payment'),
          allow_agent_payment: checked(tdForm, 'allow_agent_payment'),
        }) });
        return 'تم حفظ إعدادات عرض الرحلات والدفع.';
      });
    }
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
        <div class="panel-head"><div><h3>أقسام التطبيق</h3><span class="muted">تحكم بترتيب وإظهار أقسام واجهة التطبيق ومتطلب تسجيل الدخول.</span></div>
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
      } catch (error) { notify(error.message, 'error'); } finally { button.disabled = false; }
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
        ${homeImageField(r.image_path)}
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
  const homeImageThumb = (path, label = 'صورة') => /^uploads\/[a-z0-9_\/-]+\.(jpg|jpeg|png|webp)$/i.test(String(path || ''))
    ? `<img class="android-home-image-thumb" src="${getAppBase()}/${esc(path)}?v=${Date.now()}" alt="${esc(label)}" loading="lazy">`
    : '<span class="muted">لا توجد صورة</span>';

  const loadHome = async (panel) => {
    const data = await request('admin/android-app/home-elements');
    const items = Array.isArray(data.items) ? data.items : [];
    panel.innerHTML = `
      <section class="panel">
        <div class="panel-head"><div><h3>عناصر الصفحة الرئيسية</h3><span class="muted">بنرات ونصوص وروابط سريعة تُرتَّب وتُعرض مباشرة في التطبيق.</span></div>
          <button type="button" class="btn btn-primary btn-sm" data-new><i class="bi bi-plus-lg" aria-hidden="true"></i> إضافة عنصر</button></div>
        <div class="panel-body">
          <div data-editor hidden></div>
          <div class="table-scroll"><table class="data-table"><thead><tr>
            <th>النوع</th><th>العنوان</th><th>الصورة الحالية</th><th>الحالة</th><th>الترتيب</th><th>إجراءات</th>
          </tr></thead><tbody>${items.length ? items.map((row) => `
            <tr>
              <td>${esc(ELEMENT_TYPES[row.element_type] || row.element_type || '')}</td>
              <td>${esc(row.title_ar)}</td>
              <td>${homeImageThumb(row.image_path, row.title_ar || 'صورة الصفحة الرئيسية')}</td>
              <td><span class="status ${toInt(row.is_visible) === 1 ? 'active' : 'pending'}">${toInt(row.is_visible) === 1 ? 'ظاهر' : 'مخفي'}</span></td>
              <td>${toInt(row.sort_order)}</td>
              <td>
                <button class="btn btn-outline btn-sm" type="button" data-action="edit" data-id="${toInt(row.id)}"><i class="bi bi-pencil" aria-hidden="true"></i> تعديل</button>
                <button class="btn btn-outline btn-sm" type="button" data-action="toggle" data-id="${toInt(row.id)}"><i class="bi bi-eye" aria-hidden="true"></i> ${toInt(row.is_visible) === 1 ? 'إخفاء' : 'إظهار'}</button>
                <button class="btn btn-outline btn-sm" type="button" data-action="up" data-id="${toInt(row.id)}"><i class="bi bi-arrow-up" aria-hidden="true"></i></button>
                <button class="btn btn-outline btn-sm" type="button" data-action="down" data-id="${toInt(row.id)}"><i class="bi bi-arrow-down" aria-hidden="true"></i></button>
                <button class="btn btn-danger btn-sm" type="button" data-action="delete" data-id="${toInt(row.id)}"><i class="bi bi-trash" aria-hidden="true"></i></button>
              </td>
            </tr>`).join('') : '<tr><td colspan="6" class="muted">لا توجد عناصر بعد.</td></tr>'}</tbody></table></div>
        </div>
      </section>`;

    const editor = panel.querySelector('[data-editor]');
    const openEditor = (row) => {
      editor.hidden = false;
      editor.innerHTML = elementFormHtml(row);
      const form = editor.querySelector('[data-editor-form]');
      editor.querySelector('[data-editor-cancel]')?.addEventListener('click', () => { editor.hidden = true; editor.innerHTML = ''; });
      const imageInput = form.querySelector('[data-home-image-file]');
      imageInput?.addEventListener('change', () => {
        const file = imageInput.files?.[0];
        const preview = form.querySelector('[data-home-image-preview]');
        if (file && preview) preview.innerHTML = `<img src="${URL.createObjectURL(file)}" alt="معاينة الصورة المختارة">`;
      });
      form.querySelector('[data-home-image-upload]')?.addEventListener('click', async () => {
        const id = toInt(row?.id);
        const file = imageInput?.files?.[0];
        if (!id) { notify('احفظ عنصر الصفحة الرئيسية أولًا ثم ارفع الصورة.', 'error'); return; }
        if (!file) { notify('اختر صورة أولًا.', 'error'); return; }
        const button = form.querySelector('[data-home-image-upload]');
        button.disabled = true;
        try {
          const body = new FormData(); body.append('file', file);
          const response = await fetch(routeUrl(`admin/android-app/home-elements/${id}/media`), { method: 'POST', credentials: 'same-origin', headers: { Accept: 'application/json', 'X-CSRF-Token': getCsrf() }, body });
          const payload = await response.json().catch(() => ({}));
          if (!response.ok || !payload.success) throw new Error(payload.message || 'تعذر رفع الصورة.');
          const media = payload.data?.media || {};
          const pathInput = form.querySelector('[name="image_path"]');
          if (pathInput) pathInput.value = media.path || '';
          const preview = form.querySelector('[data-home-image-preview]');
          if (preview) preview.innerHTML = media.path ? `<img src="${getAppBase()}/${esc(media.path)}?v=${Date.now()}" alt="معاينة الصورة" loading="lazy">` : '<span>لا توجد صورة</span>';
          notify('تم رفع صورة الصفحة الرئيسية.', 'success');
        } catch (error) { notify(error.message, 'error'); } finally { button.disabled = false; }
      });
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
      } catch (error) { notify(error.message, 'error'); } finally { button.disabled = false; }
    }));
  };

  /* ------------------------------ تبويب: خريطة المقاعد ------------------------------ */

  const loadSeatMap = async (panel) => {
    const data = await request('admin/android-app');
    const s = data.settings || {};
    panel.innerHTML = `
      <section class="panel">
        <div class="panel-head"><div><h3>خريطة المقاعد داخل تطبيق Android</h3><span class="muted">تحكم بشكل عرض الخريطة والترقيم داخل التطبيق فقط دون المساس بحالة التوفر أو الحجوزات.</span></div>${classBadge('instant')}</div>
        <div class="panel-body">
          <form data-seat-map-form class="form-grid">
            ${selectField('قالب الخريطة', 'seat_map_template', [['web_like', 'مشابه لخريطة الموقع'], ['mobile_compact', 'مدمج للهاتف'], ['coach_shell', 'هيكل حافلة واضح']], s.seat_map_template || 'web_like')}
            ${selectField('نمط العرض', 'seat_map_style', [['compact', 'مقاعد مدمجة'], ['grid', 'شبكة واضحة'], ['coach', 'مخطط حافلة مبسّط']], s.seat_map_style || 'compact')}
            ${selectField('اتجاه الخريطة', 'seat_map_orientation', [['portrait', 'عمودي للهاتف'], ['landscape', 'أفقي عند الحاجة']], s.seat_map_orientation || 'portrait')}
            ${textField('أقصى عدد أعمدة', 'seat_map_max_columns', toInt(s.seat_map_max_columns, 4), 'number', 'min="2" max="6"')}
            <div class="android-seat-numbering-heading wide"><h4>إعدادات ترقيم المقاعد</h4></div>
            ${checkField('إظهار أرقام المقاعد', 'seat_numbering_visible', toInt(s.seat_numbering_visible, 1) === 1)}
            ${selectField('صيغة الأرقام', 'seat_numbering_format', [['arabic', 'أرقام عربية ١ ٢ ٣'], ['western', 'أرقام لاتينية 1 2 3']], s.seat_numbering_format || 'arabic')}
            ${textField('بادئة رقم المقعد', 'seat_numbering_prefix', s.seat_numbering_prefix || '', 'text', 'maxlength="12" placeholder="A-"')}
            ${textField('رقم البداية', 'seat_numbering_start', toInt(s.seat_numbering_start, 1), 'number', 'min="1" max="999"')}
            ${selectField('ترتيب الترقيم', 'seat_numbering_order', [['row_major', 'صفًا بعد صف'], ['column_major', 'عمودًا بعد عمود']], s.seat_numbering_order || 'row_major')}
            ${checkField('إظهار اسم الصف بجانب الرقم', 'seat_numbering_show_row_label', toInt(s.seat_numbering_show_row_label, 0) === 1)}
            ${checkField('إظهار مفتاح ألوان المقاعد', 'seat_map_show_legend', toInt(s.seat_map_show_legend, 1) === 1)}
            ${checkField('إظهار السعر بجانب المقعد', 'seat_map_show_prices', toInt(s.seat_map_show_prices, 1) === 1)}
            ${checkField('إظهار تصنيف الجنس للمقعد', 'seat_map_show_gender', toInt(s.seat_map_show_gender, 1) === 1)}
            ${checkField('إظهار إطار الحافلة', 'seat_map_show_vehicle_shell', toInt(s.seat_map_show_vehicle_shell, 0) === 1)}
            <div class="field"><button class="btn btn-primary" type="submit"><i class="bi bi-save2" aria-hidden="true"></i> حفظ إعدادات خريطة المقاعد</button><span class="settings-save-status" data-status></span></div>
          </form>
        </div>
      </section>`;
    const form = panel.querySelector('[data-seat-map-form]');
    bindSave(form, async () => {
      await request('admin/android-app', { method: 'PUT', body: JSON.stringify({
        seat_map_template: val(form, 'seat_map_template'),
        seat_map_style: val(form, 'seat_map_style'),
        seat_map_orientation: val(form, 'seat_map_orientation'),
        seat_map_max_columns: toInt(val(form, 'seat_map_max_columns'), 4),
        seat_numbering_visible: checked(form, 'seat_numbering_visible'),
        seat_numbering_format: val(form, 'seat_numbering_format'),
        seat_numbering_prefix: val(form, 'seat_numbering_prefix'),
        seat_numbering_start: toInt(val(form, 'seat_numbering_start'), 1),
        seat_numbering_order: val(form, 'seat_numbering_order'),
        seat_numbering_show_row_label: checked(form, 'seat_numbering_show_row_label'),
        seat_map_show_legend: checked(form, 'seat_map_show_legend'),
        seat_map_show_prices: checked(form, 'seat_map_show_prices'),
        seat_map_show_gender: checked(form, 'seat_map_show_gender'),
        seat_map_show_vehicle_shell: checked(form, 'seat_map_show_vehicle_shell'),
      }) });
      return 'تم حفظ إعدادات خريطة المقاعد.';
    });
  };

  /* ------------------------------ تبويب: الاتصال والمزامنة ------------------------------ */

  const loadConnection = async (panel) => {
    const data = await request('admin/android-app');
    const s = data.settings || {};
    panel.innerHTML = `
      <section class="panel">
        <div class="panel-head"><div><h3>إعدادات الاتصال الديناميكي بالخادم والمزامنة</h3><span class="muted">نموذج المستويين: عنوان Bootstrap ثابت آمن داخل التطبيق + عنوان ديناميكي/بديل محمي بـ HTTPS وقائمة النطاقات الموثوقة. يختبر التطبيق العنوان قبل اعتماده ويتراجع تلقائيًا عند الفشل.</span></div>${classBadge('sensitive')}</div>
        <div class="panel-body">
          <div class="android-seat-map-note"><i class="bi bi-shield-check" aria-hidden="true"></i><span>حماية أمنية نشطة: يُمنع اختبار أو اعتماد عناوين HTTP غير المشفرة أو عناوين الشبكات الداخلية/المحلية، ويُعطّل تتبع إعادة التوجيه.</span></div>
          <form data-connection-form class="form-grid">
            ${selectField('البيئة النشطة', 'active_env', [['production', 'الإنتاج (Production)'], ['staging', 'الاختبار (Staging)'], ['development', 'التطوير (Development)']], s.active_env || 'production')}
            ${textField('إصدار API', 'api_version', s.api_version || 'v1', 'text', 'dir="ltr"')}
            ${textField('عنوان API للإنتاج (HTTPS) *', 'api_url_production', s.api_url_production, 'url', 'dir="ltr" placeholder="https://hayyansaffer.mihosting.site/api/v1/"', 'العنوان الرئيسي الذي يعتمد عليه التطبيق.')}
            ${textField('عنوان API البديل (Fallback HTTPS)', 'api_url_fallback', s.api_url_fallback, 'url', 'dir="ltr" placeholder="https://..."', 'يُستخدم تلقائيًا عند تعذر الوصول للعنوان الرئيسي.')}
            ${textField('عنوان API للاختبار (Staging HTTPS)', 'api_url_staging', s.api_url_staging, 'url', 'dir="ltr" placeholder="https://..."')}
            ${textField('عنوان API للتطوير', 'api_url_development', s.api_url_development, 'url', 'dir="ltr" placeholder="https://..."')}
            ${textField('مهلة الاتصال (ثوانٍ)', 'connect_timeout_seconds', toInt(s.connect_timeout_seconds, 15), 'number', 'min="5" max="120"')}
            ${textField('مهلة الاستجابة (ثوانٍ)', 'response_timeout_seconds', toInt(s.response_timeout_seconds, 30), 'number', 'min="5" max="300"')}
            ${textField('عدد إعادة المحاولة الآمنة (GET فقط)', 'retry_max_attempts', toInt(s.retry_max_attempts, 1), 'number', 'min="0" max="3"', 'لا يُعاد إرسال طلبات الحجز أو الدفع تلقائيًا.')}
            ${textField('فترة المزامنة الدورية (دقائق)', 'sync_interval_minutes', toInt(s.sync_interval_minutes, 15), 'number', 'min="1" max="1440"', 'كل كم دقيقة يتحقق التطبيق من نسخة الإعدادات.')}
            ${areaField('النطاقات الموثوقة (مفصولة بفواصل)', 'trusted_api_hosts', (Array.isArray(s.trusted_api_hosts) ? s.trusted_api_hosts.join(', ') : ''), 2, 'dir="ltr"', 'مثال: hayyansaffer.mihosting.site — تُقبل للاختبار والتشغيل فقط.')}
            ${textField('سبب التعديل (للتدقيق)', 'reason', '', 'text', 'maxlength="300" placeholder="مثال: تحديث الرابط البديل"')}
            <div class="field"><button class="btn btn-primary" type="submit"><i class="bi bi-save2" aria-hidden="true"></i> حفظ إعدادات الاتصال والمزامنة</button><span class="settings-save-status" data-status></span></div>
          </form>
          <hr>
          <div class="field">
            <label>اختبار الاتصال الآمن بعنوان HTTPS</label>
            <input type="text" dir="ltr" name="test_url" value="${esc(s.api_url_production || s.api_url_staging || 'https://hayyansaffer.mihosting.site/api/v1/health')}" placeholder="https://.../health">
            <button class="btn btn-outline" type="button" data-test-connection><i class="bi bi-plug" aria-hidden="true"></i> اختبار الاتصال الآن</button>
            <span class="settings-save-status" data-test-status></span>
          </div>
          <div data-test-result class="muted">${s.last_connection_test_at ? `آخر نتيجة محفوظة: <b>${esc(s.last_connection_test_status || '—')}</b> في <span dir="ltr">${esc(s.last_connection_test_at)}</span>` : ''}</div>
        </div>
      </section>`;

    const form = panel.querySelector('[data-connection-form]');
    bindSave(form, async () => {
      await request('admin/android-app', { method: 'PUT', body: JSON.stringify({
        active_env: val(form, 'active_env'),
        api_version: val(form, 'api_version'),
        api_url_production: val(form, 'api_url_production'),
        api_url_fallback: val(form, 'api_url_fallback'),
        api_url_staging: val(form, 'api_url_staging'),
        api_url_development: val(form, 'api_url_development'),
        connect_timeout_seconds: toInt(val(form, 'connect_timeout_seconds'), 15),
        response_timeout_seconds: toInt(val(form, 'response_timeout_seconds'), 30),
        retry_max_attempts: toInt(val(form, 'retry_max_attempts'), 1),
        sync_interval_minutes: toInt(val(form, 'sync_interval_minutes'), 15),
        trusted_api_hosts: listVal(form, 'trusted_api_hosts'),
        reason: val(form, 'reason'),
      }) });
      return 'تم حفظ إعدادات الاتصال والمزامنة بنجاح.';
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
        resultBox.innerHTML = `<p class="muted">${esc(error.message)}</p>`;
        notify(error.message, 'error');
      } finally {
        testButton.disabled = false;
      }
    });
  };

  /* ------------------------------ تبويب: الإصدارات والتحديثات ------------------------------ */

  const loadVersions = async (panel) => {
    const [verData, relData] = await Promise.all([
      request('admin/android-app/versions'),
      request('admin/android-app/releases').catch(() => ({ items: [], releases_table_ready: false })),
    ]);
    const v = verData.version || {};
    const releases = Array.isArray(relData.items) ? relData.items : [];
    const tableReady = relData.releases_table_ready === true;

    panel.innerHTML = `
      <section class="panel">
        <div class="panel-head"><div><h3>الإصدار الحالي وسياسة التحديث</h3><span class="muted">إعدادات التحديث الإجباري/الاختياري وبيانات التحقق من سلامة ملف APK (SHA-256 وبصمة التوقيع).</span></div>${classBadge('instant')}</div>
        <div class="panel-body">
          <div class="android-seat-map-note"><i class="bi bi-info-circle" aria-hidden="true"></i><span>تنبيه: تغييرات مثل معرّف الحزمة (applicationId) أو أيقونة المشغّل أو مفتاح التوقيع أو أمان الشبكة الأساسي تتطلب بناء ملف APK جديد.</span></div>
          <form data-versions-form class="form-grid">
            ${textField('أحدث إصدار', 'latest_version', v.latest_version, 'text', 'dir="ltr" placeholder="1.1"')}
            ${textField('أحدث رقم بناء (Build)', 'latest_build_number', toInt(v.latest_build_number, 1), 'number', 'min="1"')}
            ${textField('أقل إصدار مدعوم', 'min_supported_version', v.min_supported_version, 'text', 'dir="ltr" placeholder="1.0"')}
            ${textField('أقل رقم بناء مدعوم', 'min_build_number', toInt(v.min_build_number, 1), 'number', 'min="1"')}
            ${selectField('نوع التحديث', 'update_type', [['none', 'بدون'], ['optional', 'اختياري'], ['forced', 'إجباري']], v.update_type || 'none')}
            ${textField('رابط التحديث (HTTPS)', 'update_url', v.update_url, 'url', 'dir="ltr" placeholder="https://..."')}
            ${textField('بصمة الملف APK SHA-256', 'apk_sha256', v.apk_sha256, 'text', 'dir="ltr" maxlength="64" placeholder="64 حرف سداسي عشري"')}
            ${textField('بصمة التوقيع الرقمي SHA-256', 'apk_signer_sha256', v.apk_signer_sha256, 'text', 'dir="ltr" maxlength="96" placeholder="AA:BB:..."')}
            ${areaField('رسالة التحديث المختصرة', 'update_message', v.update_message, 2, 'maxlength="600"')}
            ${areaField('ملاحظات الإصدار الكاملة', 'release_notes', v.release_notes, 3, 'maxlength="4000"')}
            ${checkField('تعطيل الإصدار الحالي أمنيًا', 'is_disabled', !!v.is_disabled)}
            ${textField('سبب التعديل (للتدقيق)', 'reason', '', 'text', 'maxlength="300"')}
            <div class="field"><label>آخر تحديث</label><input type="text" value="${esc(v.updated_at || '—')}" disabled></div>
            <div class="field"><button class="btn btn-primary" type="submit"><i class="bi bi-save2" aria-hidden="true"></i> حفظ بيانات الإصدار</button><span class="settings-save-status" data-status></span></div>
          </form>
        </div>
      </section>
      <section class="panel">
        <div class="panel-head"><div><h3>سجل الإصدارات التاريخية</h3><span class="muted">${tableReady ? 'سجّل إصدارًا جديدًا أو عطّل إصدارًا سابقًا.' : 'ينتظر تنفيذ الترحيل 20261227_22 لتفعيل جدول سجل الإصدارات.'}</span></div></div>
        <div class="panel-body">
          ${tableReady ? `
          <form data-release-create-form class="form-grid">
            ${textField('اسم الإصدار الجديد *', 'version_name', '', 'text', 'dir="ltr" placeholder="1.2" required')}
            ${textField('رقم البناء *', 'build_number', '', 'number', 'min="1" required')}
            ${selectField('نوع التحديث', 'update_type', [['optional', 'اختياري'], ['forced', 'إجباري'], ['none', 'بدون']], 'optional')}
            ${textField('رابط التحميل (HTTPS)', 'update_url', '', 'url', 'dir="ltr" placeholder="https://..."')}
            ${textField('SHA-256 للملف', 'apk_sha256', '', 'text', 'dir="ltr" maxlength="64"')}
            ${areaField('ملاحظات الإصدار', 'release_notes', '', 2, 'maxlength="4000"')}
            ${checkField('اعتماده كالإصدار الحالي فورًا', 'set_as_current', true)}
            <div class="field"><button class="btn btn-outline" type="submit"><i class="bi bi-plus-circle" aria-hidden="true"></i> تسجيل الإصدار</button><span class="settings-save-status" data-status></span></div>
          </form>
          <hr>
          <div class="table-scroll"><table class="data-table"><thead><tr>
            <th>الإصدار</th><th>البناء</th><th>النوع</th><th>الحالة</th><th>التاريخ</th><th>ملاحظات</th><th>إجراء</th>
          </tr></thead><tbody>${releases.length ? releases.map((r) => `
            <tr>
              <td dir="ltr"><b>${esc(r.version_name)}</b> ${r.is_current ? '<span class="status active">حالي</span>' : ''}</td>
              <td dir="ltr">${toInt(r.build_number)}</td>
              <td>${esc(r.update_type)}</td>
              <td><span class="status ${r.is_disabled ? 'pending' : 'active'}">${r.is_disabled ? 'معطّل' : 'فعّال'}</span></td>
              <td dir="ltr">${esc(r.published_at || r.created_at || '—')}</td>
              <td>${esc((r.release_notes || '').slice(0, 80))}</td>
              <td><button class="btn btn-outline btn-sm" type="button" data-toggle-release="${toInt(r.id)}">${r.is_disabled ? 'تفعيل' : 'تعطيل'}</button></td>
            </tr>`).join('') : '<tr><td colspan="7" class="muted">لا توجد إصدارات مسجّلة.</td></tr>'}</tbody></table></div>` : '<p class="muted">نفّذ ملف الترحيل <code>database/migrations/20261227_22_android_remote_control_sync.sql</code> لتفعيل سجل الإصدارات المتعدد.</p>'}
        </div>
      </section>`;

    const form = panel.querySelector('[data-versions-form]');
    bindSave(form, async () => {
      await request('admin/android-app/versions', { method: 'PUT', body: JSON.stringify({
        latest_version: val(form, 'latest_version'),
        latest_build_number: toInt(val(form, 'latest_build_number'), 1),
        min_supported_version: val(form, 'min_supported_version'),
        min_build_number: toInt(val(form, 'min_build_number'), 1),
        update_type: val(form, 'update_type'),
        update_url: val(form, 'update_url'),
        apk_sha256: val(form, 'apk_sha256'),
        apk_signer_sha256: val(form, 'apk_signer_sha256'),
        update_message: val(form, 'update_message'),
        release_notes: val(form, 'release_notes'),
        is_disabled: checked(form, 'is_disabled'),
        reason: val(form, 'reason'),
      }) });
      await loadVersions(panel);
      return 'تم حفظ بيانات الإصدار.';
    });

    const createForm = panel.querySelector('[data-release-create-form]');
    if (createForm) {
      bindSave(createForm, async () => {
        await request('admin/android-app/releases', { method: 'POST', body: JSON.stringify({
          version_name: val(createForm, 'version_name'),
          build_number: toInt(val(createForm, 'build_number'), 0),
          update_type: val(createForm, 'update_type'),
          update_url: val(createForm, 'update_url'),
          apk_sha256: val(createForm, 'apk_sha256'),
          release_notes: val(createForm, 'release_notes'),
          set_as_current: checked(createForm, 'set_as_current'),
        }) });
        await loadVersions(panel);
        return 'تم تسجيل الإصدار الجديد.';
      });
    }

    panel.querySelectorAll('[data-toggle-release]').forEach((btn) => btn.addEventListener('click', async () => {
      const id = toInt(btn.dataset.toggleRelease);
      btn.disabled = true;
      try {
        await request(`admin/android-app/releases/${id}/toggle`, { method: 'POST', body: '{}' });
        notify('تم تحديث حالة الإصدار.', 'success');
        await loadVersions(panel);
      } catch (e) { notify(e.message, 'error'); } finally { btn.disabled = false; }
    }));
  };

  /* ------------------------------ تبويب: سجل الإعدادات والتصنيف ------------------------------ */

  let registryQuery = '';
  let registryClass = '';

  const loadRegistry = async (panel) => {
    const data = await request('admin/android-app/registry');
    const allItems = Array.isArray(data.items) ? data.items : [];
    const renderTable = () => {
      const q = registryQuery.trim().toLowerCase();
      const filtered = allItems.filter((item) => {
        if (registryClass && item.classification !== registryClass) return false;
        if (!q) return true;
        return `${item.key} ${item.label_ar} ${item.section}`.toLowerCase().includes(q);
      });
      const tbody = panel.querySelector('[data-registry-body]');
      if (!tbody) return;
      tbody.innerHTML = filtered.length ? filtered.map((item) => `
        <tr>
          <td><b>${esc(item.label_ar)}</b><br><small class="muted" dir="ltr">${esc(item.key)}</small></td>
          <td>${esc(item.section)}</td>
          <td>${esc(item.type)}</td>
          <td dir="ltr">${esc(item.current_value !== null && typeof item.current_value === 'object' ? JSON.stringify(item.current_value) : String(item.current_value ?? '—'))}</td>
          <td dir="ltr">${esc(item.default_value !== null && typeof item.default_value === 'object' ? JSON.stringify(item.default_value) : String(item.default_value ?? '—'))}</td>
          <td>${classBadge(item.classification)}</td>
          <td>${item.supports_remote ? 'نعم' : 'لا (APK)'}</td>
        </tr>`).join('') : '<tr><td colspan="7" class="muted">لا توجد إعدادات مطابقة للبحث.</td></tr>';
    };

    panel.innerHTML = `
      <section class="panel">
        <div class="panel-head"><div><h3>سجل الإعدادات المركزي والتصنيف (${allItems.length} إعدادًا)</h3><span class="muted">تصنيف واضح لكل إعداد: فوري عن بُعد / يتطلب إعادة تحميل / يتطلب APK جديد / حساس أمنيًا.</span></div></div>
        <div class="panel-body">
          <div class="form-grid">
            <div class="field"><label>بحث في الإعدادات</label><input type="search" data-registry-search value="${esc(registryQuery)}" placeholder="ابحث بالاسم أو المفتاح أو القسم..."></div>
            <div class="field"><label>التصنيف</label><select data-registry-class>
              <option value="">الكل</option>
              <option value="instant" ${registryClass === 'instant' ? 'selected' : ''}>1 — فوري عن بُعد</option>
              <option value="reload" ${registryClass === 'reload' ? 'selected' : ''}>2 — يتطلب إعادة تحميل</option>
              <option value="new_apk" ${registryClass === 'new_apk' ? 'selected' : ''}>3 — يتطلب APK جديد</option>
              <option value="sensitive" ${registryClass === 'sensitive' ? 'selected' : ''}>4 — حساس أمنيًا</option>
            </select></div>
          </div>
          <div class="table-scroll"><table class="data-table"><thead><tr>
            <th>الإعداد</th><th>القسم</th><th>النوع</th><th>القيمة الحالية</th><th>الافتراضية</th><th>التصنيف</th><th>عن بُعد</th>
          </tr></thead><tbody data-registry-body></tbody></table></div>
        </div>
      </section>`;
    renderTable();
    panel.querySelector('[data-registry-search]')?.addEventListener('input', (e) => { registryQuery = e.target.value; renderTable(); });
    panel.querySelector('[data-registry-class]')?.addEventListener('change', (e) => { registryClass = e.target.value; renderTable(); });
  };

  /* ------------------------------ تبويب: سجل التغييرات والتراجع ------------------------------ */

  const loadHistory = async (panel) => {
    const data = await request('admin/android-app/history?limit=50');
    const items = Array.isArray(data.items) ? data.items : [];
    const formatObj = (obj) => {
      if (!obj || typeof obj !== 'object') return '—';
      const keys = Object.keys(obj);
      if (!keys.length) return '—';
      return keys.slice(0, 5).map((k) => `${esc(k)}: ${esc(String(obj[k] ?? ''))}`).join(' • ') + (keys.length > 5 ? ` (+${keys.length - 5})` : '');
    };
    panel.innerHTML = `
      <section class="panel">
        <div class="panel-head">
          <div><h3>سجل التغييرات والتراجع الآمن</h3><span class="muted">يعتمد على سجل التدقيق المركزي <b dir="ltr">audit_logs</b> — يسجل الفاعل والتاريخ والتغييرات والسبب.</span></div>
          <button type="button" class="btn btn-outline btn-sm" data-reset-defaults><i class="bi bi-arrow-counterclockwise" aria-hidden="true"></i> استعادة الافتراضيات الآمنة</button>
        </div>
        <div class="panel-body">
          <div class="table-scroll"><table class="data-table"><thead><tr>
            <th>#</th><th>التاريخ</th><th>الفاعل</th><th>الإجراء</th><th>التغييرات</th><th>السبب</th><th>إجراء</th>
          </tr></thead><tbody>${items.length ? items.map((row) => `
            <tr>
              <td>${toInt(row.id)}</td>
              <td dir="ltr">${esc(row.created_at)}</td>
              <td>${esc(row.actor_name || 'نظام')}</td>
              <td dir="ltr">${esc(row.action)}</td>
              <td><small>${formatObj(row.new_values)}</small></td>
              <td>${esc(row.reason || '—')}</td>
              <td>${row.can_rollback ? `<button class="btn btn-outline btn-sm" type="button" data-rollback-id="${toInt(row.id)}">تراجع</button>` : '<span class="muted">—</span>'}</td>
            </tr>`).join('') : '<tr><td colspan="7" class="muted">لا توجد تغييرات مسجّلة بعد.</td></tr>'}</tbody></table></div>
        </div>
      </section>`;

    panel.querySelectorAll('[data-rollback-id]').forEach((btn) => btn.addEventListener('click', async () => {
      const id = toInt(btn.dataset.rollbackId);
      if (!window.confirm(`هل تريد التراجع إلى القيم السابقة قبل السجل #${id}؟`)) return;
      btn.disabled = true;
      try {
        await request('admin/android-app/rollback', { method: 'POST', body: JSON.stringify({ audit_log_id: id, reason: `تراجع يدوي من اللوحة (#${id})` }) });
        notify('تم التراجع واستعادة اللقطة السابقة بنجاح.', 'success');
        await loadHistory(panel);
      } catch (e) { notify(e.message, 'error'); } finally { btn.disabled = false; }
    }));

    panel.querySelector('[data-reset-defaults]')?.addEventListener('click', async (e) => {
      if (!window.confirm('ستُعاد الإعدادات البصرية والسلوكية للقيم الافتراضية دون المساس بروابط الخادم أو النطاقات الموثوقة. متابعة؟')) return;
      const btn = e.currentTarget;
      btn.disabled = true;
      try {
        await request('admin/android-app/reset-defaults', { method: 'POST', body: JSON.stringify({ reason: 'إعادة ضبط افتراضية من اللوحة' }) });
        notify('تمت استعادة الإعدادات الافتراضية الآمنة.', 'success');
        await loadHistory(panel);
      } catch (err) { notify(err.message, 'error'); } finally { btn.disabled = false; }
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
            ${textField('بحث', 'search', errorFilters.search, 'search', 'placeholder="رسالة / شاشة / عملية / رمز"')}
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
      } catch (error) { notify(error.message, 'error'); } finally { select.disabled = false; }
    }));
  };

  /* ------------------------------ التبويبات والرسم ------------------------------ */

  const loadVisualBuilder = async (panel) => {
    if (!window.RihlaVisualBuilder || typeof window.RihlaVisualBuilder.load !== 'function') {
      throw new Error('وحدة مصمم التطبيق المرئي غير محمّلة.');
    }
    await window.RihlaVisualBuilder.load(panel, { request, notify });
  };

  const loadMediaManager = async (panel) => {
    if (!window.RihlaAndroidMedia || typeof window.RihlaAndroidMedia.load !== 'function') {
      throw new Error('وحدة إدارة صور التطبيق غير محمّلة.');
    }
    await window.RihlaAndroidMedia.load(panel, { request, notify });
  };

  const TABS = [
    { key: 'overview', label: 'ملخص التطبيق', icon: 'bi-speedometer2', load: loadOverview },
    { key: 'media', label: 'إدارة صور التطبيق', icon: 'bi-images', load: loadMediaManager },
    { key: 'identity', label: 'الهوية والمظهر', icon: 'bi-palette', load: loadIdentity },
    { key: 'policies', label: 'السياسات والأسعار', icon: 'bi-sliders', load: loadPolicies },
    { key: 'sections', label: 'الأقسام', icon: 'bi-grid-3x3-gap', load: loadSections },
    { key: 'home', label: 'الصفحة الرئيسية', icon: 'bi-house-door', load: loadHome },
    { key: 'seat-map', label: 'خريطة المقاعد', icon: 'bi-grid-3x3', load: loadSeatMap },
    { key: 'connection', label: 'الاتصال والمزامنة', icon: 'bi-plug', load: loadConnection },
    { key: 'versions', label: 'الإصدارات', icon: 'bi-box-seam', load: loadVersions },
    { key: 'registry', label: 'سجل الإعدادات', icon: 'bi-list-check', load: loadRegistry },
    { key: 'history', label: 'التغييرات والتراجع', icon: 'bi-clock-history', load: loadHistory },
    { key: 'errors', label: 'سجل الأخطاء', icon: 'bi-bug', load: loadErrors },
    { key: 'builder', label: 'مصمم التطبيق المرئي', icon: 'bi-phone', load: loadVisualBuilder },
  ];

  const resolveInitialTab = () => {
    try {
      const params = new URLSearchParams(window.location.search || '');
      const fromQuery = params.get('tab');
      if (fromQuery && TABS.some((t) => t.key === fromQuery)) return fromQuery;
      const fromHash = String(window.location.hash || '').replace(/^#/, '');
      if (fromHash && TABS.some((t) => t.key === fromHash)) return fromHash;
    } catch { /* ignore */ }
    return 'overview';
  };

  let activeTab = resolveInitialTab();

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
    const tab = TABS.find((item) => item.key === key) || TABS[0];
    try {
      await tab.load(panel);
    } catch (error) {
      panel.innerHTML = `<section class="panel"><div class="panel-body"><p class="muted"><i class="bi bi-exclamation-octagon" aria-hidden="true"></i> ${esc(error.message || 'تعذر تحميل البيانات.')}</p></div></section>`;
    }
  };

  const render = async (host) => {
    if (!host || typeof document === 'undefined') return;
    host.innerHTML = `
      <div class="android-app-admin">
        <section class="panel android-app-hero">
          <div class="panel-head"><div><span class="android-app-eyebrow"><i class="bi bi-phone" aria-hidden="true"></i> مركز التحكم عن بُعد</span><h3>إدارة تطبيق Android</h3><span class="muted">إدارة مركزية آمنة للإعدادات والمظهر والسياسات والأقسام والاتصال والإصدارات والمزامنة وسجل التغييرات.</span></div><span class="android-app-badge">تحكم مركزي</span></div>
          <div class="panel-body">
            <nav class="android-app-tabs" aria-label="تبويبات إدارة تطبيق Android">
              ${TABS.map((tab) => `<button type="button" class="btn btn-outline btn-sm" data-tab="${tab.key}"><i class="bi ${tab.icon}" aria-hidden="true"></i> ${esc(tab.label)}</button>`).join(' ')}
            </nav>
          </div>
        </section>
        <div data-tab-panel></div>
      </div>`;
    host.querySelectorAll('[data-tab]').forEach((button) => button.addEventListener('click', () => activate(host, button.dataset.tab)));
    await activate(host, activeTab);
  };

  window.RihlaAndroidApp = { render };
})();
