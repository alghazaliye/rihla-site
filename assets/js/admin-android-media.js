/* وحدة إدارة صور وبنرات تطبيق Android/Flutter — تبويب مدمج داخل مركز إدارة تطبيق Android.
   تدير: شاشة البداية (Splash Full Screen)، البنر الرئيسي (Hero)، إعلانات الرئيسية،
   العروض والحملات، الصور الإضافية، وعرض شعارات شركات النقل المركزية (دون تكرار).
   تستخدم جميع واجهات PHP الفعلية وتُعقم كل القيم لمنع XSS. */
(() => {
  'use strict';

  if (typeof window === 'undefined' || typeof document === 'undefined') return;

  const esc = (v) => String(v ?? '').replace(/[&<>'"]/g, (c) => (
    { '&': '&amp;', '<': '&lt;', '>': '&gt;', "'": '&#039;', '"': '&quot;' }[c]
  ));
  const toInt = (v, fallback = 0) => { const n = parseInt(v, 10); return Number.isFinite(n) ? n : fallback; };
  const getApiBase = () => document.body?.dataset.apiBase || '../api/v1';
  const getCsrf = () => document.querySelector('meta[name="csrf-token"]')?.content || '';
  const getAppBase = () => new URL(getApiBase(), location.href).pathname.replace(/\/api\/v1\/?$/, '').replace(/\/$/, '');
  const routeUrl = (path) => {
    const [route, query = ''] = String(path).split('?');
    return `${getApiBase()}/index.php?route=${encodeURIComponent(route)}${query ? `&${query}` : ''}`;
  };
  const safeImageUrl = (raw) => {
    const clean = String(raw ?? '').trim().replace(/\\/g, '/');
    if (!/^uploads\/[a-zA-Z0-9_./-]+\.(jpg|jpeg|png|webp)$/i.test(clean) || clean.includes('..')) return '';
    return `${getAppBase()}/${clean}?v=${Date.now()}`;
  };
  const safeHex = (raw, fallback = '#FFFFFF') => (/^#[0-9a-fA-F]{3,8}$/.test(String(raw ?? '').trim()) ? String(raw).trim() : fallback);

  const CATEGORIES = [
    ['all', 'الكل', 'bi-collection'],
    ['splash', 'شاشة البداية (Splash)', 'bi-phone'],
    ['hero_banner', 'البنر الرئيسي (Hero)', 'bi-card-image'],
    ['home_ad', 'إعلانات الرئيسية', 'bi-megaphone'],
    ['offer_campaign', 'العروض والحملات', 'bi-tags'],
    ['extra', 'صور إضافية', 'bi-images'],
    ['companies', 'شعارات الشركات', 'bi-building'],
  ];

  const CAT_LABELS = {
    splash: 'شاشة البداية',
    hero_banner: 'البنر الرئيسي',
    home_ad: 'إعلان الرئيسية',
    offer_campaign: 'عرض / حملة',
    extra: 'صورة إضافية',
  };

  const PLACEMENTS = [
    ['splash_fullscreen', 'شاشة البداية (كامل الشاشة)'],
    ['home_hero', 'أعلى الرئيسية — البنر الرئيسي'],
    ['home_after_search', 'أسفل بطاقة البحث'],
    ['home_after_carriers', 'أسفل شركات النقل'],
    ['home_before_trips', 'قبل قائمة الرحلات القادمة'],
    ['offers_section', 'قسم العروض والحملات'],
    ['general', 'موضع عام'],
  ];
  const PLACEMENT_LABELS = Object.fromEntries(PLACEMENTS);

  const SCALE_MODES = [
    ['cover', 'ملء الإطار مع القص المتوازن (Cover)'],
    ['contain', 'إظهار الصورة كاملة دون قص (Contain)'],
    ['full_screen', 'شاشة كاملة حافة لحافة (Full Screen)'],
    ['fill', 'تمديد كامل (Fill)'],
  ];

  const FOCAL_POINTS = [
    ['center', 'المنتصف'],
    ['top', 'الأعلى'],
    ['bottom', 'الأسفل'],
    ['left', 'اليسار'],
    ['right', 'اليمين'],
    ['top_center', 'أعلى المنتصف'],
    ['bottom_center', 'أسفل المنتصف'],
  ];

  const FOCAL_CSS = {
    center: 'center center',
    top: 'center top',
    bottom: 'center bottom',
    left: 'left center',
    right: 'right center',
    top_center: 'center 20%',
    bottom_center: 'center 80%',
  };

  const TRANSITIONS = [
    ['fade', 'تلاشي ناعم (Fade)'],
    ['slide', 'انزلاق (Slide)'],
    ['zoom', 'تكبير خفيف (Zoom)'],
    ['none', 'فوري بدون انتقال'],
  ];

  const STATUS_META = {
    published: ['منشور', 'active'],
    scheduled: ['مجدول', 'pending'],
    hidden: ['مخفي / متوقف', 'muted'],
    expired: ['منتهي', 'danger'],
  };

  const SPLASH_POLICIES = [
    ['every_launch', 'عند كل فتح للتطبيق'],
    ['once_per_session', 'مرة واحدة في كل جلسة'],
    ['daily', 'مرة واحدة يوميًا'],
    ['first_launch', 'عند أول فتح فقط'],
    ['campaign_only', 'فقط عند وجود حملة نشطة مجدولة'],
  ];

  const toLocalDateTimeInput = (raw) => {
    if (!raw) return '';
    const s = String(raw).trim().replace(' ', 'T');
    return s.length >= 16 ? s.slice(0, 16) : s;
  };

  const cssObjectFit = (mode) => (mode === 'contain' ? 'contain' : mode === 'fill' ? 'fill' : 'cover');
  const cssObjectPos = (focal) => FOCAL_CSS[focal] || 'center center';

  const statusBadge = (status) => {
    const [label, cls] = STATUS_META[status] || [status, 'muted'];
    return `<span class="status ${esc(cls)}">${esc(label)}</span>`;
  };

  const optionHtml = (list, selected) => list
    .map(([v, label]) => `<option value="${esc(v)}" ${String(selected) === String(v) ? 'selected' : ''}>${esc(label)}</option>`)
    .join('');

  const defaultPlacementFor = (category) => ({
    splash: 'splash_fullscreen',
    hero_banner: 'home_hero',
    home_ad: 'home_after_search',
    offer_campaign: 'offers_section',
    extra: 'general',
  }[category] || 'home_hero');

  /* ------------------------------ معاينة إطار الهاتف ------------------------------ */

  const openPhonePreview = (item, appSettings) => {
    document.querySelector('.android-media-modal-backdrop')?.remove();
    const isSplash = item.category === 'splash';
    const imgUrl = safeImageUrl(item.image_path);
    const fit = cssObjectFit(item.scale_mode);
    const pos = cssObjectPos(item.focal_point);
    const overlayAlpha = Math.max(0, Math.min(90, toInt(item.overlay_opacity, 30))) / 100;
    const textColor = safeHex(item.text_color, '#FFFFFF');
    const bgHex = safeHex(appSettings?.splash_bg_color, '#0B2D5D');
    const logoUrl = safeImageUrl(appSettings?.splash_logo_path || appSettings?.logo_path);

    const screenInner = isSplash
      ? `<div class="am-phone-splash" style="background:${esc(bgHex)}">
          ${imgUrl ? `<img src="${esc(imgUrl)}" alt="" style="object-fit:${fit};object-position:${pos}">` : '<div class="am-phone-splash-fallback"></div>'}
          <div class="am-phone-overlay" style="background:rgba(11,45,93,${overlayAlpha.toFixed(2)})"></div>
          <div class="am-phone-splash-content" style="color:${esc(textColor)}">
            ${toInt(item.show_logo, 1) === 1 ? (logoUrl ? `<img class="am-phone-logo" src="${esc(logoUrl)}" alt="logo">` : '<div class="am-phone-logo-icon"><i class="bi bi-bus-front-fill"></i></div>') : ''}
            ${toInt(item.show_text, 1) === 1 ? `<h4>${esc(item.title_ar || 'هيّا نسافر')}</h4>${item.body_ar ? `<p>${esc(item.body_ar)}</p>` : ''}` : ''}
            ${toInt(item.show_loader, 1) === 1 ? '<span class="am-phone-loader" aria-hidden="true"></span>' : ''}
          </div>
          <span class="am-phone-duration">${(toInt(item.duration_ms, 3500) / 1000).toFixed(1)}ث • ${esc(item.transition_type || 'fade')}</span>
        </div>`
      : `<div class="am-phone-home">
          <div class="am-phone-home-header"><span>هيا نسافر</span><i class="bi bi-bell-fill"></i></div>
          <div class="am-phone-banner" style="aspect-ratio:${item.category === 'home_ad' ? '21/9' : '2/1'}">
            ${imgUrl ? `<img src="${esc(imgUrl)}" alt="" style="object-fit:${fit};object-position:${pos}">` : '<div class="am-phone-banner-fallback"></div>'}
            <div class="am-phone-overlay" style="background:linear-gradient(180deg, rgba(11,45,93,${(overlayAlpha * 0.4).toFixed(2)}), rgba(11,45,93,${Math.min(0.85, overlayAlpha + 0.15).toFixed(2)}))"></div>
            <div class="am-phone-banner-copy" style="color:${esc(textColor)}">
              ${toInt(item.show_text, 1) === 1 ? `<strong>${esc(item.title_ar || 'عنوان البنر')}</strong>${item.body_ar ? `<span>${esc(item.body_ar)}</span>` : ''}` : ''}
              ${item.cta_text_ar ? `<b class="am-phone-cta">${esc(item.cta_text_ar)}</b>` : ''}
            </div>
          </div>
          <div class="am-phone-skeleton"></div>
          <div class="am-phone-skeleton sm"></div>
          <small class="am-phone-place">${esc(PLACEMENT_LABELS[item.placement] || item.placement || '')}</small>
        </div>`;

    const backdrop = document.createElement('div');
    backdrop.className = 'android-media-modal-backdrop';
    backdrop.innerHTML = `
      <div class="android-media-modal" role="dialog" aria-modal="true" aria-label="معاينة الصورة على الهاتف">
        <div class="am-modal-head">
          <div><h4>معاينة الهاتف — ${esc(item.title_ar || CAT_LABELS[item.category] || 'صورة')}</h4><span class="muted">${esc(CAT_LABELS[item.category] || '')} • ${esc(item.scale_mode || 'cover')} • ${esc(FOCAL_POINTS.find(([k]) => k === item.focal_point)?.[1] || 'المنتصف')}</span></div>
          <button type="button" class="btn btn-outline btn-sm" data-close-modal aria-label="إغلاق المعاينة"><i class="bi bi-x-lg"></i></button>
        </div>
        <div class="am-phone-stage">
          <div class="am-phone-frame">
            <div class="am-phone-notch"></div>
            ${screenInner}
            <div class="am-phone-home-bar"></div>
          </div>
        </div>
      </div>`;
    document.body.appendChild(backdrop);
    backdrop.querySelector('[data-close-modal]')?.addEventListener('click', () => backdrop.remove());
    backdrop.addEventListener('click', (e) => { if (e.target === backdrop) backdrop.remove(); });
  };

  /* ------------------------------ نموذج التحرير والإضافة ------------------------------ */

  const renderEditor = (host, item, defaultCategory, recs, onSaved, onCancel, request, notify) => {
    const r = item || {};
    const isEdit = Boolean(item && item.id);
    const category = r.category || (defaultCategory !== 'all' && defaultCategory !== 'companies' ? defaultCategory : 'hero_banner');
    const placement = r.placement || defaultPlacementFor(category);
    const imgUrl = safeImageUrl(r.image_path);
    const rec = recs?.[category] || recs?.hero_banner;

    host.hidden = false;
    host.innerHTML = `
      <section class="panel am-editor-panel">
        <div class="panel-head">
          <div>
            <h4>${isEdit ? `تعديل الصورة: ${esc(r.title_ar || `#${r.id}`)}` : 'إضافة صورة / بانر جديد'}</h4>
            <span class="muted">${rec ? `المقاس الموصى به: ${esc(rec.label_ar)} (${toInt(rec.width)}×${toInt(rec.height)} — نسبة ${esc(rec.ratio)} — JPG/PNG/WEBP حتى ${toInt(rec.max_mb, 8)}MB)` : 'استخدم JPG أو PNG أو WEBP حتى 8 ميغابايت.'}</span>
          </div>
          <button type="button" class="btn btn-outline btn-sm" data-cancel><i class="bi bi-x-lg"></i> إلغاء</button>
        </div>
        <div class="panel-body">
          <form data-media-form class="form-grid">
            <div class="field"><label>الفئة *</label><select name="category">${optionHtml(CATEGORIES.filter(([k]) => !['all', 'companies'].includes(k)).map(([k, l]) => [k, l]), category)}</select></div>
            <div class="field"><label>مكان الظهور</label><select name="placement">${optionHtml(PLACEMENTS, placement)}</select></div>
            <div class="field"><label>العنوان بالعربية</label><input name="title_ar" type="text" maxlength="200" value="${esc(r.title_ar || '')}" placeholder="مثال: عروض الصيف على الرحلات"></div>
            <div class="field"><label>العنوان بالإنجليزية</label><input name="title_en" type="text" maxlength="200" dir="ltr" value="${esc(r.title_en || '')}"></div>
            <div class="field wide"><label>النص الوصفي بالعربية</label><textarea name="body_ar" rows="2" maxlength="600">${esc(r.body_ar || '')}</textarea></div>
            <div class="field wide"><label>النص الوصفي بالإنجليزية</label><textarea name="body_en" rows="2" maxlength="600" dir="ltr">${esc(r.body_en || '')}</textarea></div>
            <div class="field"><label>نص زر الدعوة للإجراء (عربي)</label><input name="cta_text_ar" type="text" maxlength="80" value="${esc(r.cta_text_ar || '')}" placeholder="مثال: احجز الآن"></div>
            <div class="field"><label>نص زر الدعوة للإجراء (إنجليزي)</label><input name="cta_text_en" type="text" maxlength="80" dir="ltr" value="${esc(r.cta_text_en || '')}"></div>
            <div class="field"><label>الرابط عند الضغط (HTTPS أو مسار داخلي)</label><input name="link_url" type="text" dir="ltr" maxlength="255" value="${esc(r.link_url || '')}" placeholder="/offers أو https://..."></div>
            <div class="field"><label>وصف/ملاحظة داخلية للإدارة</label><input name="internal_note" type="text" maxlength="300" value="${esc(r.internal_note || '')}" placeholder="اسم الحملة أو مرجع التصميم"></div>
            <div class="field"><label>تاريخ ووقت البداية (اختياري)</label><input name="starts_at" type="datetime-local" dir="ltr" value="${esc(toLocalDateTimeInput(r.starts_at))}"></div>
            <div class="field"><label>تاريخ ووقت النهاية (اختياري)</label><input name="ends_at" type="datetime-local" dir="ltr" value="${esc(toLocalDateTimeInput(r.ends_at))}"></div>
            <div class="field"><label>مدة العرض (مللي ثانية)</label><input name="duration_ms" type="number" min="1000" max="15000" step="250" value="${toInt(r.duration_ms, 3500)}"><small class="field-hint">مثال: 3000 = 3 ثوانٍ (تُطبَّق على Splash وCarousel).</small></div>
            <div class="field"><label>ترتيب الظهور</label><input name="sort_order" type="number" min="0" max="999" value="${toInt(r.sort_order, 0)}"></div>
            <div class="field"><label>طريقة عرض الصورة</label><select name="scale_mode">${optionHtml(SCALE_MODES, r.scale_mode || 'cover')}</select></div>
            <div class="field"><label>نقطة التركيز / القص</label><select name="focal_point">${optionHtml(FOCAL_POINTS, r.focal_point || 'center')}</select></div>
            <div class="field"><label>تأثير الانتقال</label><select name="transition_type">${optionHtml(TRANSITIONS, r.transition_type || 'fade')}</select></div>
            <div class="field"><label>لون النص فوق الصورة</label><input name="text_color" type="color" value="${esc(safeHex(r.text_color, '#FFFFFF'))}"></div>
            <div class="field"><label>تعتيم طبقة الخلفية (${toInt(r.overlay_opacity, 30)}%)</label><input name="overlay_opacity" type="range" min="0" max="90" value="${toInt(r.overlay_opacity, 30)}"></div>
            <div class="field am-checks">
              <label><input type="checkbox" name="is_visible" value="1" ${toInt(r.is_visible ?? 1, 1) === 1 ? 'checked' : ''}> منشور / مفعّل</label>
              <label><input type="checkbox" name="show_logo" value="1" ${toInt(r.show_logo ?? 1, 1) === 1 ? 'checked' : ''}> إظهار الشعار</label>
              <label><input type="checkbox" name="show_text" value="1" ${toInt(r.show_text ?? 1, 1) === 1 ? 'checked' : ''}> إظهار النص</label>
              <label><input type="checkbox" name="show_loader" value="1" ${toInt(r.show_loader ?? 1, 1) === 1 ? 'checked' : ''}> إظهار مؤشر التحميل</label>
            </div>
            <div class="field wide am-upload-box">
              <label>ملف الصورة (رفع أو استبدال)</label>
              <div class="am-upload-row">
                <div class="am-upload-preview" data-preview>${imgUrl ? `<img src="${esc(imgUrl)}" alt="معاينة الصورة">` : '<span>لا توجد صورة بعد</span>'}</div>
                <div class="am-upload-controls">
                  <input name="image_path" type="hidden" value="${esc(r.image_path || '')}">
                  <label class="file-picker"><span>${isEdit ? 'اختيار صورة بديلة' : 'اختيار صورة'}</span><input type="file" accept="image/jpeg,image/png,image/webp" data-file-input></label>
                  <small class="field-hint">يُتحقق من نوع MIME الفعلي والأبعاد (≤6000px) والحجم (≤8MB) ويُحظر أي ملف تنفيذي.</small>
                </div>
              </div>
            </div>
            <div class="field wide am-form-actions">
              <button class="btn btn-primary" type="submit"><i class="bi bi-check2-circle"></i> ${isEdit ? 'حفظ التعديلات ونشر التحديث' : 'إضافة وحفظ الصورة'}</button>
              <button class="btn btn-outline" type="button" data-cancel>إلغاء</button>
              <span class="settings-save-status" data-status></span>
            </div>
          </form>
        </div>
      </section>`;

    const form = host.querySelector('[data-media-form]');
    const catSelect = form.querySelector('[name="category"]');
    const placeSelect = form.querySelector('[name="placement"]');
    catSelect?.addEventListener('change', () => {
      if (!isEdit && placeSelect) placeSelect.value = defaultPlacementFor(catSelect.value);
    });

    const opacitySlider = form.querySelector('[name="overlay_opacity"]');
    opacitySlider?.addEventListener('input', () => {
      const lbl = opacitySlider.closest('.field')?.querySelector('label');
      if (lbl) lbl.textContent = `تعتيم طبقة الخلفية (${opacitySlider.value}%)`;
    });

    const fileInput = form.querySelector('[data-file-input]');
    fileInput?.addEventListener('change', () => {
      const file = fileInput.files?.[0];
      const preview = form.querySelector('[data-preview]');
      if (file && preview) preview.innerHTML = `<img src="${URL.createObjectURL(file)}" alt="معاينة الصورة المختارة">`;
    });

    host.querySelectorAll('[data-cancel]').forEach((b) => b.addEventListener('click', () => {
      host.hidden = true;
      host.innerHTML = '';
      if (onCancel) onCancel();
    }));

    form.addEventListener('submit', async (e) => {
      e.preventDefault();
      const submitBtn = form.querySelector('button[type="submit"]');
      const status = form.querySelector('[data-status]');
      const getVal = (n) => form.querySelector(`[name="${n}"]`)?.value?.trim() ?? '';
      const getChk = (n) => form.querySelector(`[name="${n}"]`)?.checked === true;
      const cat = getVal('category');
      const payload = {
        element_type: cat === 'extra' ? 'quick_link' : 'banner',
        category: cat,
        placement: getVal('placement'),
        title_ar: getVal('title_ar'),
        title_en: getVal('title_en'),
        body_ar: getVal('body_ar'),
        body_en: getVal('body_en'),
        cta_text_ar: getVal('cta_text_ar'),
        cta_text_en: getVal('cta_text_en'),
        link_url: getVal('link_url'),
        internal_note: getVal('internal_note'),
        image_path: getVal('image_path'),
        starts_at: getVal('starts_at'),
        ends_at: getVal('ends_at'),
        duration_ms: toInt(getVal('duration_ms'), 3500),
        sort_order: toInt(getVal('sort_order'), 0),
        scale_mode: getVal('scale_mode'),
        focal_point: getVal('focal_point'),
        transition_type: getVal('transition_type'),
        text_color: getVal('text_color'),
        overlay_opacity: toInt(getVal('overlay_opacity'), 30),
        is_visible: getChk('is_visible'),
        show_logo: getChk('show_logo'),
        show_text: getChk('show_text'),
        show_loader: getChk('show_loader'),
      };

      submitBtn.disabled = true;
      if (status) status.textContent = 'جارٍ الحفظ…';
      try {
        let savedId = toInt(r.id);
        if (isEdit) {
          await request(`admin/android-app/home-elements/${savedId}`, { method: 'PUT', body: JSON.stringify(payload) });
        } else {
          const created = await request('admin/android-app/home-elements', { method: 'POST', body: JSON.stringify(payload) });
          savedId = toInt(created?.element?.id);
        }

        const file = fileInput?.files?.[0];
        if (file && savedId > 0) {
          if (status) status.textContent = 'جارٍ رفع الصورة…';
          const body = new FormData();
          body.append('file', file);
          const resp = await fetch(routeUrl(`admin/android-app/home-elements/${savedId}/media`), {
            method: 'POST',
            credentials: 'same-origin',
            headers: { Accept: 'application/json', 'X-CSRF-Token': getCsrf() },
            body,
          });
          const json = await resp.json().catch(() => ({}));
          if (!resp.ok || !json.success) throw new Error(json.message || 'تم حفظ البيانات لكن تعذر رفع الصورة.');
        }

        notify(isEdit ? 'تم حفظ التعديلات وتحديث نسخة المزامنة.' : 'تمت إضافة الصورة وتحديث نسخة المزامنة.', 'success');
        await onSaved();
      } catch (err) {
        if (status) status.textContent = 'فشل الحفظ';
        notify(err.message || 'تعذر حفظ الصورة.', 'error');
      } finally {
        submitBtn.disabled = false;
      }
    });
  };

  /* ------------------------------ العرض الرئيسي ------------------------------ */

  let state = { category: 'all', status: '', search: '' };

  const load = async (panel, deps = {}) => {
    const request = deps.request;
    const notify = deps.notify || ((m) => alert(m));
    if (typeof request !== 'function') throw new Error('وظيفة الاتصال غير متاحة.');

    const query = new URLSearchParams();
    if (state.category && !['all', 'companies'].includes(state.category)) query.set('category', state.category);
    if (state.status) query.set('status', state.status);
    if (state.search) query.set('search', state.search);

    const [overview, listRes, settingsRes] = await Promise.all([
      request('admin/android-app/media-overview'),
      request(`admin/android-app/home-elements${query.toString() ? `?${query.toString()}` : ''}`),
      request('admin/android-app'),
    ]);

    const items = Array.isArray(listRes.items) ? listRes.items : [];
    const companies = Array.isArray(overview.companies) ? overview.companies : [];
    const recs = overview.recommended_dimensions || {};
    const appSettings = settingsRes.settings || {};
    const counts = overview.by_category || {};
    const activeRec = state.category !== 'all' && state.category !== 'companies' ? recs[state.category] : null;

    const migrationNotice = overview.schema_migrated
      ? '<span class="status active">المخطط محدّث — النشر الفوري جاهز</span>'
      : '<span class="status pending">ينتظر تنفيذ الترحيل 20261228_24 لحقول الجدولة وSplash</span>';

    const categoryBar = CATEGORIES.map(([key, label, icon]) => {
      const cnt = key === 'all'
        ? toInt(overview.total_items)
        : key === 'companies'
          ? companies.length
          : toInt(counts[key]?.total);
      const active = state.category === key ? 'btn-primary' : 'btn-outline';
      return `<button type="button" class="btn ${active} btn-sm" data-cat="${esc(key)}"><i class="bi ${esc(icon)}"></i> ${esc(label)} <span class="am-pill-count">${cnt}</span></button>`;
    }).join(' ');

    const bodyContent = state.category === 'companies'
      ? `<div class="am-note"><i class="bi bi-info-circle"></i><span>تُعرض شعارات شركات النقل مباشرة من جدول الشركات المركزي دون تكرار. لتعديل أو رفع شعار شركة استخدم صفحة إدارة الشركات.</span><a class="btn btn-outline btn-sm" href="companies.php"><i class="bi bi-box-arrow-up-left"></i> إدارة الشركات</a></div>
         <div class="am-card-grid">${companies.length ? companies.map((c) => {
           const logo = safeImageUrl(c.logo_path);
           return `<article class="am-card">
             <div class="am-card-media am-logo-box">${logo ? `<img src="${esc(logo)}" alt="${esc(c.name_ar || c.name)}" loading="lazy" style="object-fit:contain">` : '<span class="muted">بلا شعار</span>'}</div>
             <div class="am-card-body">
               <div class="am-card-badges"><span class="status active">شعار مركزي</span><span class="status ${c.status === 'active' ? 'active' : 'muted'}">${esc(c.status === 'active' ? 'نشطة' : c.status || '')}</span></div>
               <h5>${esc(c.name_ar || c.name || 'شركة')}</h5>
               <small class="muted" dir="ltr">${esc(c.logo_path || 'غير مرفوع')}</small>
             </div>
           </article>`;
         }).join('') : '<p class="muted">لا توجد شركات مسجلة.</p>'}</div>`
      : `<div class="am-toolbar">
           <input type="search" data-search value="${esc(state.search)}" placeholder="بحث بالعنوان أو الملاحظة أو الموضع…">
           <select data-status-filter>
             ${optionHtml([['', 'كل الحالات'], ['published', 'منشور الآن'], ['scheduled', 'مجدول مستقبلاً'], ['hidden', 'مخفي / متوقف'], ['expired', 'منتهي الصلاحية']], state.status)}
           </select>
           <button type="button" class="btn btn-outline btn-sm" data-apply-filter><i class="bi bi-funnel"></i> تطبيق</button>
         </div>
         ${activeRec ? `<div class="am-dim-guide"><i class="bi bi-aspect-ratio"></i><span>المقاس الموصى به لفئة <b>${esc(activeRec.label_ar)}</b>: <b dir="ltr">${toInt(activeRec.width)}×${toInt(activeRec.height)}</b> (نسبة <b dir="ltr">${esc(activeRec.ratio)}</b>) — JPG / PNG / WEBP حتى <b>${toInt(activeRec.max_mb, 8)} MB</b>.</span></div>` : ''}
         <div data-editor-host hidden></div>
         <div class="am-card-grid">${items.length ? items.map((item) => {
           const thumb = safeImageUrl(item.image_path);
           const fit = cssObjectFit(item.scale_mode);
           const pos = cssObjectPos(item.focal_point);
           return `<article class="am-card" data-card-id="${toInt(item.id)}">
             <div class="am-card-media" style="aspect-ratio:${item.category === 'splash' ? '9/14' : item.category === 'home_ad' ? '21/9' : '16/9'}">
               ${thumb ? `<img src="${esc(thumb)}" alt="${esc(item.title_ar || 'صورة')}" loading="lazy" style="object-fit:${fit};object-position:${pos}">` : '<div class="am-no-image"><i class="bi bi-image"></i><span>بلا صورة</span></div>'}
               <span class="am-order-chip">#${toInt(item.sort_order)}</span>
               <span class="am-dur-chip">${(toInt(item.duration_ms, 3500) / 1000).toFixed(1)}ث</span>
             </div>
             <div class="am-card-body">
               <div class="am-card-badges">
                 ${statusBadge(item.effective_status || (toInt(item.is_visible) === 1 ? 'published' : 'hidden'))}
                 <span class="am-cat-chip">${esc(CAT_LABELS[item.category] || item.category)}</span>
               </div>
               <h5>${esc(item.title_ar || 'بدون عنوان')}</h5>
               <p class="am-meta"><i class="bi bi-geo-alt"></i> ${esc(PLACEMENT_LABELS[item.placement] || item.placement || '')}</p>
               ${(item.starts_at || item.ends_at) ? `<p class="am-meta" dir="ltr"><i class="bi bi-calendar-range"></i> ${esc(item.starts_at || 'الآن')} → ${esc(item.ends_at || 'مفتوح')}</p>` : ''}
               ${item.link_url ? `<p class="am-meta" dir="ltr"><i class="bi bi-link-45deg"></i> ${esc(item.link_url)}</p>` : ''}
               ${item.internal_note ? `<p class="am-note-inline">${esc(item.internal_note)}</p>` : ''}
               <div class="am-card-actions">
                 <button type="button" class="btn btn-outline btn-sm" data-act="preview" data-id="${toInt(item.id)}" title="معاينة داخل إطار الهاتف"><i class="bi bi-phone"></i> معاينة</button>
                 <button type="button" class="btn btn-outline btn-sm" data-act="edit" data-id="${toInt(item.id)}"><i class="bi bi-pencil"></i> تعديل</button>
                 <button type="button" class="btn btn-outline btn-sm" data-act="toggle" data-id="${toInt(item.id)}"><i class="bi ${toInt(item.is_visible) === 1 ? 'bi-pause-circle' : 'bi-play-circle'}"></i> ${toInt(item.is_visible) === 1 ? 'إيقاف' : 'نشر'}</button>
                 <button type="button" class="btn btn-outline btn-sm" data-act="duplicate" data-id="${toInt(item.id)}" title="نسخ الإعدادات كمسودة"><i class="bi bi-files"></i></button>
                 <button type="button" class="btn btn-outline btn-sm" data-act="up" data-id="${toInt(item.id)}" title="تحريك للأعلى"><i class="bi bi-arrow-up"></i></button>
                 <button type="button" class="btn btn-outline btn-sm" data-act="down" data-id="${toInt(item.id)}" title="تحريك للأسفل"><i class="bi bi-arrow-down"></i></button>
                 <button type="button" class="btn btn-danger btn-sm" data-act="delete" data-id="${toInt(item.id)}" title="حذف"><i class="bi bi-trash"></i></button>
               </div>
             </div>
           </article>`;
         }).join('') : '<div class="am-empty"><i class="bi bi-images"></i><p>لا توجد صور مطابقة حاليًا. اضغط «إضافة صورة جديدة» للبدء.</p></div>'}</div>`;

    panel.innerHTML = `
      <section class="panel">
        <div class="panel-head">
          <div>
            <h3>إدارة صور تطبيق Android</h3>
            <span class="muted">المصدر المركزي لشاشة البداية، البنر الرئيسي، الإعلانات، والعروض — التحديث فوري عبر <b dir="ltr">config_revision #${toInt(appSettings.config_revision, 1)}</b> دون إصدار APK جديد.</span>
          </div>
          <div class="am-head-actions">
            ${migrationNotice}
            <button type="button" class="btn btn-primary btn-sm" data-add-media><i class="bi bi-plus-lg"></i> إضافة صورة جديدة</button>
          </div>
        </div>
        <div class="panel-body">
          <details class="am-splash-settings" ${state.category === 'splash' ? 'open' : ''}>
            <summary><i class="bi bi-sliders2"></i> <b>إعدادات شاشة البداية العامة (Dynamic Full-Screen Splash)</b> — السياسة الحالية: <span class="muted">${esc(SPLASH_POLICIES.find(([k]) => k === appSettings.splash_display_policy)?.[1] || 'عند كل فتح للتطبيق')}</span></summary>
            <form data-splash-policy-form class="form-grid">
              <div class="field"><label>سياسة الظهور</label><select name="splash_display_policy">${optionHtml(SPLASH_POLICIES, appSettings.splash_display_policy || 'every_launch')}</select></div>
              <div class="field"><label>الحد الأقصى للإجمالي (مللي ثانية)</label><input name="splash_max_total_ms" type="number" min="1500" max="20000" step="500" value="${toInt(appSettings.splash_max_total_ms, 8000)}"></div>
              <div class="field"><label>طريقة العرض الافتراضية</label><select name="splash_scale_mode">${optionHtml(SCALE_MODES, appSettings.splash_scale_mode || 'cover')}</select></div>
              <div class="field"><label>نقطة التركيز الافتراضية</label><select name="splash_focal_point">${optionHtml(FOCAL_POINTS, appSettings.splash_focal_point || 'center')}</select></div>
              <div class="field"><label>تأثير الانتقال الافتراضي</label><select name="splash_transition_type">${optionHtml(TRANSITIONS, appSettings.splash_transition_type || 'fade')}</select></div>
              <div class="field"><label>لون الخلفية الاحتياطي</label><input name="splash_bg_color" type="color" value="${esc(safeHex(appSettings.splash_bg_color, '#0B2D5D'))}"></div>
              <div class="field wide am-checks">
                <label><input type="checkbox" name="splash_allow_skip" value="1" ${toInt(appSettings.splash_allow_skip, 1) === 1 ? 'checked' : ''}> السماح بزر تخطي</label>
                <label><input type="checkbox" name="splash_show_logo" value="1" ${toInt(appSettings.splash_show_logo, 1) === 1 ? 'checked' : ''}> إظهار شعار التطبيق</label>
                <label><input type="checkbox" name="splash_show_text" value="1" ${toInt(appSettings.splash_show_text, 1) === 1 ? 'checked' : ''}> إظهار النص</label>
                <label><input type="checkbox" name="splash_show_loader" value="1" ${toInt(appSettings.splash_show_loader, 1) === 1 ? 'checked' : ''}> إظهار مؤشر التحميل</label>
              </div>
              <div class="field"><button class="btn btn-primary btn-sm" type="submit"><i class="bi bi-save2"></i> حفظ سياسة شاشة البداية</button><span class="settings-save-status" data-splash-status></span></div>
            </form>
          </details>

          <div class="am-cat-bar">${categoryBar}</div>
          ${bodyContent}
        </div>
      </section>`;

    panel.querySelectorAll('[data-cat]').forEach((btn) => btn.addEventListener('click', () => {
      state.category = btn.dataset.cat || 'all';
      load(panel, deps);
    }));

    const splashForm = panel.querySelector('[data-splash-policy-form]');
    splashForm?.addEventListener('submit', async (e) => {
      e.preventDefault();
      const btn = splashForm.querySelector('button[type="submit"]');
      const st = splashForm.querySelector('[data-splash-status]');
      const gv = (n) => splashForm.querySelector(`[name="${n}"]`)?.value?.trim() ?? '';
      const gc = (n) => splashForm.querySelector(`[name="${n}"]`)?.checked === true;
      btn.disabled = true;
      if (st) st.textContent = 'جارٍ الحفظ…';
      try {
        await request('admin/android-app', {
          method: 'PUT',
          body: JSON.stringify({
            splash_display_policy: gv('splash_display_policy'),
            splash_max_total_ms: toInt(gv('splash_max_total_ms'), 8000),
            splash_scale_mode: gv('splash_scale_mode'),
            splash_focal_point: gv('splash_focal_point'),
            splash_transition_type: gv('splash_transition_type'),
            splash_bg_color: gv('splash_bg_color'),
            splash_allow_skip: gc('splash_allow_skip'),
            splash_show_logo: gc('splash_show_logo'),
            splash_show_text: gc('splash_show_text'),
            splash_show_loader: gc('splash_show_loader'),
            reason: 'تحديث سياسة شاشة البداية من إدارة صور التطبيق',
          }),
        });
        notify('تم حفظ سياسة شاشة البداية ورفع رقم النسخة.', 'success');
        await load(panel, deps);
      } catch (err) {
        if (st) st.textContent = 'فشل الحفظ';
        notify(err.message || 'تعذر حفظ السياسة.', 'error');
      } finally {
        btn.disabled = false;
      }
    });

    const applyFilter = () => {
      state.search = panel.querySelector('[data-search]')?.value?.trim() || '';
      state.status = panel.querySelector('[data-status-filter]')?.value || '';
      load(panel, deps);
    };
    panel.querySelector('[data-apply-filter]')?.addEventListener('click', applyFilter);
    panel.querySelector('[data-search]')?.addEventListener('keydown', (e) => { if (e.key === 'Enter') applyFilter(); });

    const editorHost = panel.querySelector('[data-editor-host]');
    panel.querySelector('[data-add-media]')?.addEventListener('click', () => {
      if (!editorHost) { state.category = 'all'; load(panel, deps); return; }
      renderEditor(editorHost, null, state.category, recs, () => load(panel, deps), null, request, notify);
      editorHost.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
    });

    panel.querySelectorAll('[data-act]').forEach((btn) => btn.addEventListener('click', async () => {
      const id = toInt(btn.dataset.id);
      const act = btn.dataset.act;
      const item = items.find((x) => toInt(x.id) === id);
      if (!item) return;

      if (act === 'preview') return openPhonePreview(item, appSettings);
      if (act === 'edit' && editorHost) {
        renderEditor(editorHost, item, state.category, recs, () => load(panel, deps), null, request, notify);
        editorHost.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
        return;
      }

      btn.disabled = true;
      try {
        if (act === 'toggle') {
          await request(`admin/android-app/home-elements/${id}/toggle`, { method: 'POST', body: '{}' });
          notify('تم تحديث حالة النشر.', 'success');
          await load(panel, deps);
        } else if (act === 'duplicate') {
          await request(`admin/android-app/home-elements/${id}/duplicate`, { method: 'POST', body: '{}' });
          notify('تم نسخ الإعدادات كمسودة مخفية.', 'success');
          await load(panel, deps);
        } else if (act === 'up' || act === 'down') {
          const ids = items.map((x) => toInt(x.id));
          const idx = ids.indexOf(id);
          const target = idx + (act === 'up' ? -1 : 1);
          if (idx < 0 || target < 0 || target >= ids.length) return;
          [ids[idx], ids[target]] = [ids[target], ids[idx]];
          await request('admin/android-app/home-elements/reorder', { method: 'POST', body: JSON.stringify({ order: ids }) });
          notify('تم تحديث الترتيب.', 'success');
          await load(panel, deps);
        } else if (act === 'delete') {
          const usageRes = await request(`admin/android-app/home-elements/${id}/usages`).catch(() => ({ usages: [] }));
          const usages = Array.isArray(usageRes.usages) ? usageRes.usages : [];
          const msg = usages.length
            ? `الصورة مرتبطة بـ ${usages.length} موضع آخر (${usages.map((u) => u.label || u.source).join('، ')}). سيتم حذف هذا السجل فقط والإبقاء على الملف المشترك. متابعة؟`
            : `هل تريد حذف «${item.title_ar || `#${id}`}» نهائيًا؟`;
          if (!window.confirm(msg)) return;
          await request(`admin/android-app/home-elements/${id}${usages.length ? '?force=1' : ''}`, { method: 'DELETE' });
          notify('تم حذف الصورة وتحديث نسخة المزامنة.', 'success');
          await load(panel, deps);
        }
      } catch (err) {
        notify(err.message || 'تعذر تنفيذ الإجراء.', 'error');
      } finally {
        btn.disabled = false;
      }
    }));
  };

  window.RihlaAndroidMedia = { load };
})();
