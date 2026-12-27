/* مصمم التطبيق المرئي بالسحب والإفلات (Visual App Builder) — منصة هيا نسافر.
   3 مناطق: مكتبة العناصر (يمين/بداية) | إطار هاتف Android تفاعلي (وسط) | لوحة خصائص سياقية (يسار/نهاية).
   يدعم: السحب والإفلات، إعادة الترتيب، النسخ، الإخفاء/الإظهار، الحذف، التراجع/الإعادة،
   المسودة، المعاينة، النشر، سجل الإصدارات، والاستعادة.
   جميع المدخلات الديناميكية تُعقَّم عبر esc() لمنع XSS وتُحقق الروابط لمنع javascript:/data:. */
(() => {
  'use strict';

  const esc = (v) => String(v ?? '').replace(/[&<>'"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', "'": '&#039;', '"': '&quot;' }[c]));
  const deepClone = (obj) => JSON.parse(JSON.stringify(obj));
  const safeHex = (v, fb = '#0F172A') => (/^#[0-9a-fA-F]{6}$/.test(String(v || '').trim()) ? String(v).trim().toUpperCase() : fb);
  const MAX_LAYOUT_BYTES = 262144; // 256 KB (matches AndroidVisualBuilderService::MAX_LAYOUT_BYTES)
  const ALLOWED_IMAGE_FIT = ['cover', 'contain', 'fill'];
  const utf8ByteLength = (str) => {
    const s = String(str ?? '');
    if (typeof TextEncoder !== 'undefined') return new TextEncoder().encode(s).length;
    try { return unescape(encodeURIComponent(s)).length; } catch { return s.length * 3; }
  };
  const safeImgUrl = (raw) => {
    const val = String(raw || '').trim();
    if (!val) return '';
    if (/^uploads\/[a-zA-Z0-9_\/-]+\.(jpg|jpeg|png|webp)$/.test(val)) return `../${val}`;
    try { const u = new URL(val); return u.protocol === 'https:' ? u.href : ''; } catch { return ''; }
  };

  const DEFAULT_PROPS = {
    title_ar: 'عنصر جديد',
    title_en: '',
    body_ar: '',
    body_en: '',
    font_size: 15,
    font_weight: 'medium',
    align: 'start',
    text_color: '#0F172A',
    bg_color: '#FFFFFF',
    border_color: '#E2E8F0',
    border_width: 1,
    corner_radius: 16,
    padding_dp: 14,
    margin_bottom_dp: 10,
    width_percent: 100,
    height_dp: 0,
    aspect_ratio: '16:9',
    image_url: '',
    image_fit: 'cover',
    alt_text: '',
    icon: 'stars',
    button_shape: 'rounded',
    action: 'none',
    action_url: '',
    data_source: 'static',
  };

  const makeElement = (type, catalogItem) => {
    const base = { ...DEFAULT_PROPS };
    if (type === 'heading') { base.title_ar = 'عنوان رئيسي'; base.font_size = 20; base.font_weight = 'bold'; base.border_width = 0; }
    if (type === 'text') { base.title_ar = ''; base.body_ar = 'نص توضيحي قابل للتعديل.'; base.border_width = 0; }
    if (type === 'button') { base.title_ar = 'احجز الآن'; base.bg_color = '#0B2D5D'; base.text_color = '#FFFFFF'; base.border_width = 0; base.action = 'trips'; }
    if (type === 'banner' || type === 'announcement') { base.title_ar = 'عرض خاص'; base.body_ar = 'خصومات موسمية على الرحلات المختارة.'; base.bg_color = '#0B2D5D'; base.text_color = '#FFFFFF'; base.border_width = 0; }
    if (type === 'info_box') { base.title_ar = 'معلومة مهمة'; base.body_ar = 'يرجى الحضور قبل موعد المغادرة بـ 30 دقيقة.'; base.bg_color = '#EFF6FF'; base.text_color = '#1E3A8A'; base.border_color = '#BFDBFE'; }
    if (type === 'divider') { base.title_ar = ''; base.padding_dp = 0; base.border_width = 0; base.bg_color = '#E2E8F0'; base.height_dp = 1; }
    if (type === 'offer_card') { base.title_ar = 'باقة التوفير'; base.body_ar = 'أفضل الأسعار للمسافرين بين المدن.'; base.data_source = 'offers'; }
    if (type === 'company_card') { base.title_ar = 'شركات النقل المعتمدة'; base.data_source = 'companies'; }
    if (type === 'trip_card') { base.title_ar = 'الرحلات القادمة'; base.data_source = 'upcoming_trips'; }
    if (type === 'destination_card') { base.title_ar = 'أشهر الوجهات'; base.data_source = 'destinations'; }
    if (type === 'search_field') { base.title_ar = 'إلى أين تريد السفر؟'; base.icon = 'search'; base.action = 'search'; }
    if (type === 'logo') { base.title_ar = 'هيا نسافر'; base.align = 'center'; base.border_width = 0; }
    return {
      id: `${type}_${Date.now()}_${Math.floor(Math.random() * 999)}`,
      type,
      sort_order: 0,
      is_visible: true,
      label: catalogItem?.label_ar || type,
      props: base,
    };
  };

  const renderElementPreview = (el) => {
    const p = el.props || DEFAULT_PROPS;
    const style = [
      `background:${safeHex(p.bg_color, '#FFFFFF')}`,
      `color:${safeHex(p.text_color, '#0F172A')}`,
      `border:${Number(p.border_width || 0)}px solid ${safeHex(p.border_color, '#E2E8F0')}`,
      `border-radius:${Number(p.corner_radius ?? 14)}px`,
      `padding:${Number(p.padding_dp ?? 12)}px`,
      `margin-bottom:${Number(p.margin_bottom_dp ?? 10)}px`,
      `width:${Math.max(25, Math.min(100, Number(p.width_percent || 100)))}%`,
      `text-align:${p.align === 'center' ? 'center' : (p.align === 'end' ? 'left' : 'right')}`,
      `font-size:${Number(p.font_size || 14)}px`,
      `font-weight:${p.font_weight === 'bold' ? 700 : p.font_weight === 'semibold' ? 600 : p.font_weight === 'medium' ? 500 : 400}`,
      Number(p.height_dp || 0) > 0 ? `min-height:${Number(p.height_dp)}px` : '',
    ].filter(Boolean).join(';');
    const imgSrc = safeImgUrl(p.image_url);
    const imgFit = ALLOWED_IMAGE_FIT.includes(String(p.image_fit || '').toLowerCase()) ? String(p.image_fit).toLowerCase() : 'cover';
    const imgHtml = imgSrc ? `<img src="${esc(imgSrc)}" alt="${esc(p.alt_text || p.title_ar)}" style="width:100%;max-height:130px;object-fit:${imgFit};border-radius:10px;margin-bottom:6px;display:block">` : '';
    if (el.type === 'divider') {
      return `<div style="height:1px;background:${safeHex(p.bg_color, '#CBD5E1')};margin:${Number(p.margin_bottom_dp ?? 8)}px 0"></div>`;
    }
    if (el.type === 'button') {
      const btnRadius = p.button_shape === 'pill' ? '999px' : p.button_shape === 'square' ? '4px' : '12px';
      const isOutline = p.button_shape === 'outline';
      return `<div style="text-align:${p.align === 'center' ? 'center' : (p.align === 'end' ? 'left' : 'right')};margin-bottom:${Number(p.margin_bottom_dp ?? 10)}px">
        <span style="display:inline-block;padding:10px 18px;border-radius:${btnRadius};background:${isOutline ? 'transparent' : safeHex(p.bg_color, '#0B2D5D')};color:${safeHex(p.text_color, isOutline ? '#0B2D5D' : '#FFFFFF')};border:1.5px solid ${safeHex(p.border_color || p.bg_color, '#0B2D5D')};font-size:${Number(p.font_size || 14)}px;font-weight:700">${esc(p.title_ar || 'زر')}</span>
      </div>`;
    }
    const badge = p.data_source && p.data_source !== 'static' ? `<small style="display:inline-block;opacity:.75;font-size:10px;border:1px solid currentColor;border-radius:99px;padding:1px 6px;margin-top:4px">${esc(p.data_source)}</small>` : '';
    return `<div style="${style}">${imgHtml}${p.title_ar ? `<div style="line-height:1.35">${esc(p.title_ar)}</div>` : ''}${p.body_ar ? `<div style="font-size:12px;opacity:.88;margin-top:4px;line-height:1.45">${esc(p.body_ar)}</div>` : ''}${badge}</div>`;
  };

  const injectStyles = () => {
    if (typeof document === 'undefined' || document.getElementById('vb-styles')) return;
    const s = document.createElement('style');
    s.id = 'vb-styles';
    s.textContent = `
      .vb-toolbar{display:flex;flex-wrap:wrap;gap:8px;align-items:center;justify-content:space-between;padding:12px;border-bottom:1px solid #e2e8f0;background:#f8fafc;border-radius:12px 12px 0 0}
      .vb-toolbar-group{display:flex;flex-wrap:wrap;gap:6px;align-items:center}
      .vb-grid{display:grid;grid-template-columns:240px minmax(300px,1fr) 290px;gap:14px;padding:14px;align-items:start}
      @media(max-width:1180px){.vb-grid{grid-template-columns:1fr}}
      .vb-pane{background:#fff;border:1px solid #e2e8f0;border-radius:12px;overflow:hidden}
      .vb-pane-head{padding:10px 12px;background:#f8fafc;border-bottom:1px solid #e2e8f0;font-weight:700;font-size:13px;display:flex;justify-content:space-between;align-items:center}
      .vb-pane-body{padding:10px;max-height:680px;overflow-y:auto}
      .vb-lib-item{display:flex;align-items:center;gap:8px;padding:8px 10px;margin-bottom:6px;border:1px solid #e2e8f0;border-radius:10px;cursor:grab;background:#fff;font-size:13px;width:100%;text-align:right}
      .vb-lib-item:hover{border-color:#0b2d5d;background:#f0f6ff}
      .vb-stage{display:flex;flex-direction:column;align-items:center;padding:16px;background:repeating-linear-gradient(45deg,#f8fafc,#f8fafc 12px,#f1f5f9 12px,#f1f5f9 24px);border-radius:12px;min-height:620px}
      .vb-phone{background:#0f172a;border-radius:36px;padding:14px 10px;box-shadow:0 18px 40px rgba(15,23,42,.22);transition:width .2s ease}
      .vb-phone-screen{background:#f8fafc;border-radius:26px;min-height:560px;padding:12px;overflow-y:auto;max-height:620px;position:relative}
      .vb-phone-notch{width:96px;height:18px;background:#0f172a;border-radius:0 0 12px 12px;margin:-12px auto 10px}
      .vb-el-wrap{position:relative;border:2px dashed transparent;border-radius:14px;cursor:pointer;transition:border-color .15s}
      .vb-el-wrap.is-edit:hover{border-color:#93c5fd}
      .vb-el-wrap.is-selected{border-color:#2563eb}
      .vb-el-wrap.is-hidden{opacity:.42}
      .vb-el-actions{display:flex;gap:3px;position:absolute;top:4px;left:4px;z-index:4;background:rgba(15,23,42,.82);padding:2px 4px;border-radius:8px}
      .vb-el-actions button{background:none;border:none;color:#fff;cursor:pointer;padding:2px 4px;font-size:11px}
      .vb-drop-empty{border:2px dashed #cbd5e1;border-radius:14px;padding:30px 14px;text-align:center;color:#64748b;font-size:13px}
      .vb-prop-row{margin-bottom:10px}
      .vb-prop-row label{display:block;font-size:12px;font-weight:600;margin-bottom:3px;color:#334155}
      .vb-prop-row input,.vb-prop-row select,.vb-prop-row textarea{width:100%;font-size:12px;padding:6px 8px;border:1px solid #cbd5e1;border-radius:8px}
      .vb-badge-lock{background:#fef3c7;color:#92400e;border:1px solid #fde68a;padding:6px 10px;border-radius:8px;font-size:12px;margin:0 14px 10px}
      .vb-history-item{border:1px solid #e2e8f0;border-radius:8px;padding:8px;margin-bottom:6px;font-size:12px;display:flex;justify-content:space-between;align-items:center;gap:8px}
    `;
    document.head?.appendChild(s);
  };

  const loadBuilder = async (panel, { request, notify }) => {
    injectStyles();
    let state = {
      screenKey: 'home',
      mode: 'edit', // 'edit' | 'preview'
      phoneWidth: 360,
      selectedId: null,
      elements: [],
      screens: [],
      catalog: [],
      safeActions: [],
      published: null,
      hasUnsavedDraft: false,
      basePublishedVersion: 0,
      history: [],
      dirty: false,
      undoStack: [],
      redoStack: [],
      editUndoKey: null,
      editUndoTimer: null,
      changeNote: '',
      minAppVersion: '1.0',
      dragFromLibrary: null,
      dragIndex: null,
      showHistory: false,
    };

    const flushPendingEditUndo = () => {
      if (state.editUndoTimer) { clearTimeout(state.editUndoTimer); state.editUndoTimer = null; }
      state.editUndoKey = null;
    };

    const pushUndo = () => {
      flushPendingEditUndo();
      state.undoStack.push(deepClone(state.elements));
      if (state.undoStack.length > 30) state.undoStack.shift();
      state.redoStack = [];
      state.dirty = true;
    };

    const beginCoalescedEditUndo = (burstKey) => {
      if (state.editUndoKey !== burstKey) {
        flushPendingEditUndo();
        state.undoStack.push(deepClone(state.elements));
        if (state.undoStack.length > 30) state.undoStack.shift();
        state.redoStack = [];
        state.editUndoKey = burstKey;
      }
      if (state.editUndoTimer) clearTimeout(state.editUndoTimer);
      state.editUndoTimer = setTimeout(() => { state.editUndoKey = null; state.editUndoTimer = null; }, 650);
      state.dirty = true;
    };

    const syncToolbarIndicators = () => {
      const undoBtn = panel.querySelector('[data-vb-undo]');
      const redoBtn = panel.querySelector('[data-vb-redo]');
      const saveBtn = panel.querySelector('[data-vb-save-draft]');
      if (undoBtn) undoBtn.disabled = state.undoStack.length === 0;
      if (redoBtn) redoBtn.disabled = state.redoStack.length === 0;
      if (saveBtn) saveBtn.innerHTML = `<i class="bi bi-save" aria-hidden="true"></i> حفظ مسودة${state.dirty ? ' *' : ''}`;
    };

    const refreshLivePreview = (el) => {
      const wrap = panel.querySelector(`[data-vb-el="${el.id}"]`);
      if (wrap) {
        const previewHost = wrap.querySelector('[data-vb-el-preview]');
        if (previewHost) previewHost.innerHTML = renderElementPreview(el);
      }
      syncToolbarIndicators();
    };

    const assertPayloadSize = () => {
      const bytes = utf8ByteLength(JSON.stringify(state.elements));
      if (bytes > MAX_LAYOUT_BYTES) {
        throw new Error(`حجم بيانات التصميم (${Math.ceil(bytes / 1024)}KB) يتجاوز الحد الأقصى المسموح (256KB).`);
      }
      return bytes;
    };

    const fetchWorkspace = async (screenKey) => {
      flushPendingEditUndo();
      const data = await request(`admin/android-app/builder?screen=${encodeURIComponent(screenKey)}`);
      state.screenKey = data.screen_key || screenKey;
      state.screens = Array.isArray(data.screens) ? data.screens : [];
      state.catalog = Array.isArray(data.element_catalog) ? data.element_catalog : [];
      state.safeActions = Array.isArray(data.safe_actions) ? data.safe_actions : ['none'];
      state.published = data.published || null;
      state.hasUnsavedDraft = Boolean(data.has_unsaved_draft ?? (data.draft && data.draft.id));
      state.basePublishedVersion = Number(data.base_published_version ?? data.published?.version_number ?? 0);
      state.history = Array.isArray(data.history) ? data.history : [];
      state.elements = deepClone(data.draft?.elements || []);
      state.minAppVersion = data.draft?.min_app_version || '1.0';
      state.changeNote = '';
      state.selectedId = state.elements[0]?.id || null;
      state.undoStack = [];
      state.redoStack = [];
      state.dirty = false;
      draw();
    };

    const renderPropertyPanel = () => {
      const el = state.elements.find((x) => x.id === state.selectedId);
      if (!el) return '<div class="muted" style="padding:12px">اضغط على أي عنصر داخل إطار الهاتف لتعديل خصائصه.</div>';
      const p = el.props || DEFAULT_PROPS;
      const isText = ['heading', 'text', 'announcement', 'banner', 'info_box', 'card', 'offer_card', 'logo', 'search_field', 'company_card', 'trip_card', 'destination_card'].includes(el.type);
      const isImage = ['image', 'banner', 'logo', 'offer_card', 'destination_card'].includes(el.type);
      const isButton = el.type === 'button' || el.type === 'banner' || el.type === 'search_field' || el.type === 'announcement';
      const isCard = ['card', 'company_card', 'trip_card', 'destination_card', 'offer_card', 'list', 'section'].includes(el.type);

      return `
        <div class="vb-prop-row"><label>نوع العنصر: <b>${esc(el.type)}</b></label>
          <label><input type="checkbox" data-prop-vis ${el.is_visible !== false ? 'checked' : ''} style="width:auto"> ظاهر للمستخدمين</label>
        </div>
        ${isText ? `
          <div class="vb-prop-row"><label>العنوان (عربي)</label><input data-prop="title_ar" value="${esc(p.title_ar || '')}"></div>
          <div class="vb-prop-row"><label>النص (عربي)</label><textarea rows="2" data-prop="body_ar">${esc(p.body_ar || '')}</textarea></div>
          <div class="vb-prop-row"><label>حجم الخط (11–36)</label><input type="number" min="11" max="36" data-prop="font_size" value="${esc(p.font_size || 15)}"></div>
          <div class="vb-prop-row"><label>الوزن</label><select data-prop="font_weight">
            ${[['normal', 'عادي'], ['medium', 'متوسط'], ['semibold', 'شبه عريض'], ['bold', 'عريض']].map(([v, l]) => `<option value="${v}" ${p.font_weight === v ? 'selected' : ''}>${l}</option>`).join('')}
          </select></div>
          <div class="vb-prop-row"><label>المحاذاة</label><select data-prop="align">
            ${[['start', 'يمين (RTL)'], ['center', 'وسط'], ['end', 'يسار']].map(([v, l]) => `<option value="${v}" ${p.align === v ? 'selected' : ''}>${l}</option>`).join('')}
          </select></div>
        ` : ''}
        ${isImage ? `
          <div class="vb-prop-row"><label>مسار/رابط الصورة (uploads/ أو https://)</label><input dir="ltr" data-prop="image_url" value="${esc(p.image_url || '')}" placeholder="https://..."></div>
          <div class="vb-prop-row"><label>طريقة عرض الصورة</label><select data-prop="image_fit">
            ${[['cover', 'ملء الإطار (Cover)'], ['contain', 'احتواء كامل (Contain)'], ['fill', 'تمديد']].map(([v, l]) => `<option value="${v}" ${p.image_fit === v ? 'selected' : ''}>${l}</option>`).join('')}
          </select></div>
          <div class="vb-prop-row"><label>النص البديل (Accessibility)</label><input data-prop="alt_text" value="${esc(p.alt_text || '')}"></div>
        ` : ''}
        ${isButton ? `
          <div class="vb-prop-row"><label>الإجراء عند الضغط (آمن)</label><select data-prop="action">
            ${state.safeActions.map((a) => `<option value="${esc(a)}" ${p.action === a ? 'selected' : ''}>${esc(a)}</option>`).join('')}
          </select></div>
          ${el.type === 'button' ? `<div class="vb-prop-row"><label>شكل الزر</label><select data-prop="button_shape">
            ${[['rounded', 'دائري الحواف'], ['pill', 'بيضاوي'], ['outline', 'مفرّغ بإطار'], ['square', 'مربع']].map(([v, l]) => `<option value="${v}" ${p.button_shape === v ? 'selected' : ''}>${l}</option>`).join('')}
          </select></div>` : ''}
          ${p.action === 'external_url' ? `<div class="vb-prop-row"><label>رابط HTTPS</label><input dir="ltr" data-prop="action_url" value="${esc(p.action_url || '')}"></div>` : ''}
        ` : ''}
        ${isCard ? `
          <div class="vb-prop-row"><label>مصدر البيانات</label><select data-prop="data_source">
            ${[['static', 'ثابت من المحرر'], ['upcoming_trips', 'الرحلات القادمة (API)'], ['companies', 'شركات النقل (API)'], ['offers', 'العروض'], ['destinations', 'الوجهات']].map(([v, l]) => `<option value="${v}" ${p.data_source === v ? 'selected' : ''}>${l}</option>`).join('')}
          </select></div>
        ` : ''}
        <div class="vb-prop-row" style="display:grid;grid-template-columns:1fr 1fr;gap:6px">
          <div><label>لون النص</label><input type="color" data-prop="text_color" value="${safeHex(p.text_color, '#0F172A')}"></div>
          <div><label>لون الخلفية</label><input type="color" data-prop="bg_color" value="${safeHex(p.bg_color, '#FFFFFF')}"></div>
        </div>
        <div class="vb-prop-row" style="display:grid;grid-template-columns:1fr 1fr;gap:6px">
          <div><label>حواف دائرية (dp)</label><input type="number" min="0" max="40" data-prop="corner_radius" value="${esc(p.corner_radius ?? 16)}"></div>
          <div><label>مسافة سفلية (dp)</label><input type="number" min="0" max="48" data-prop="margin_bottom_dp" value="${esc(p.margin_bottom_dp ?? 12)}"></div>
        </div>
        <div class="vb-prop-row" style="display:grid;grid-template-columns:1fr 1fr;gap:6px">
          <div><label>حشوة داخلية (dp)</label><input type="number" min="0" max="48" data-prop="padding_dp" value="${esc(p.padding_dp ?? 16)}"></div>
          <div><label>العرض (%)</label><input type="number" min="25" max="100" data-prop="width_percent" value="${esc(p.width_percent ?? 100)}"></div>
        </div>
      `;
    };

    const draw = () => {
      const screenMeta = state.screens.find((s) => s.key === state.screenKey) || {};
      const isEdit = state.mode === 'edit';
      panel.innerHTML = `
        <section class="panel">
          <div class="vb-toolbar">
            <div class="vb-toolbar-group">
              <label style="font-size:12px;font-weight:700">الشاشة:</label>
              <select data-vb-screen style="padding:5px 8px;border-radius:8px;border:1px solid #cbd5e1">
                ${state.screens.map((s) => `<option value="${esc(s.key)}" ${s.key === state.screenKey ? 'selected' : ''}>${esc(s.title_ar)}${s.edit_mode === 'core_protected' ? ' (محمية)' : ''}</option>`).join('')}
              </select>
              <button type="button" class="btn btn-sm ${isEdit ? 'btn-primary' : 'btn-outline'}" data-vb-mode="edit"><i class="bi bi-pencil-square" aria-hidden="true"></i> تحرير</button>
              <button type="button" class="btn btn-sm ${!isEdit ? 'btn-primary' : 'btn-outline'}" data-vb-mode="preview"><i class="bi bi-eye" aria-hidden="true"></i> معاينة</button>
              <select data-vb-width aria-label="حجم شاشة الهاتف" style="padding:5px 6px;border-radius:8px;border:1px solid #cbd5e1">
                <option value="320" ${state.phoneWidth === 320 ? 'selected' : ''}>صغير 320px</option>
                <option value="360" ${state.phoneWidth === 360 ? 'selected' : ''}>قياسي 360px</option>
                <option value="410" ${state.phoneWidth === 410 ? 'selected' : ''}>كبير 410px</option>
              </select>
            </div>
            <div class="vb-toolbar-group">
              <button type="button" class="btn btn-outline btn-sm" data-vb-undo ${state.undoStack.length === 0 ? 'disabled' : ''} title="تراجع"><i class="bi bi-arrow-counterclockwise" aria-hidden="true"></i></button>
              <button type="button" class="btn btn-outline btn-sm" data-vb-redo ${state.redoStack.length === 0 ? 'disabled' : ''} title="إعادة"><i class="bi bi-arrow-clockwise" aria-hidden="true"></i></button>
              <button type="button" class="btn btn-outline btn-sm" data-vb-save-draft><i class="bi bi-save" aria-hidden="true"></i> حفظ مسودة${state.dirty ? ' *' : ''}</button>
              <button type="button" class="btn btn-primary btn-sm" data-vb-publish><i class="bi bi-cloud-upload" aria-hidden="true"></i> نشر التصميم</button>
              <button type="button" class="btn btn-outline btn-sm" data-vb-toggle-history><i class="bi bi-clock-history" aria-hidden="true"></i> الإصدارات (${state.history.length})</button>
            </div>
          </div>
          ${screenMeta.core_locked_note ? `<div class="vb-badge-lock"><i class="bi bi-shield-lock" aria-hidden="true"></i> <b>${esc(screenMeta.android_screen || '')}:</b> ${esc(screenMeta.core_locked_note)}</div>` : ''}
          ${state.showHistory ? `
            <div style="padding:12px 14px;border-bottom:1px solid #e2e8f0;background:#fffbeb">
              <div style="font-weight:700;font-size:13px;margin-bottom:8px">سجل إصدارات الشاشة (${esc(screenMeta.title_ar || state.screenKey)})</div>
              ${state.history.length ? state.history.map((h) => `
                <div class="vb-history-item">
                  <div><b>إصدار #${esc(h.version_number)}</b> · <span class="status ${h.status === 'published' ? 'active' : 'muted'}">${esc(h.status)}</span> · ${esc(h.element_count)} عنصر · <small class="muted">${esc(h.change_note || h.published_at || h.created_at || '')}</small></div>
                  <button type="button" class="btn btn-outline btn-sm" data-vb-rollback="${esc(h.id)}">استعادة</button>
                </div>`).join('') : '<div class="muted">لا توجد إصدارات محفوظة بعد.</div>'}
            </div>` : ''}
          <div class="vb-grid">
            <div class="vb-pane">
              <div class="vb-pane-head"><span><i class="bi bi-grid-3x3-gap" aria-hidden="true"></i> مكتبة العناصر</span><small class="muted">اسحب أو اضغط</small></div>
              <div class="vb-pane-body">
                ${state.catalog.map((c) => `
                  <button type="button" class="vb-lib-item" draggable="true" data-vb-add="${esc(c.type)}">
                    <i class="bi ${esc(c.icon)}" aria-hidden="true"></i>
                    <span style="flex:1">${esc(c.label_ar)}</span>
                    ${c.supports_remote ? '' : '<small class="muted" title="يتطلب APK جديد">APK</small>'}
                  </button>`).join('')}
              </div>
            </div>
            <div class="vb-stage">
              <div style="font-size:12px;color:#475569;margin-bottom:8px">
                ${state.published ? `المنشور حاليًا: <b>إصدار #${esc(state.published.version_number)}</b>` : 'لا توجد نسخة منشورة بعد (يظهر الافتراضي)'}
                · ${state.hasUnsavedDraft ? '<span style="color:#b45309;font-weight:700">توجد مسودة محفوظة غير منشورة</span>' : '<span style="color:#15803d">متطابق مع النسخة المنشورة</span>'}
                · الوضع: <b>${isEdit ? 'تحرير' : 'معاينة'}</b>
              </div>
              <div class="vb-phone" style="width:${state.phoneWidth}px;max-width:100%">
                <div class="vb-phone-screen" data-vb-canvas>
                  <div class="vb-phone-notch"></div>
                  ${state.elements.length ? state.elements.map((el, idx) => {
                    if (!isEdit && el.is_visible === false) return '';
                    const isSel = isEdit && el.id === state.selectedId;
                    return `<div class="vb-el-wrap ${isEdit ? 'is-edit' : ''} ${isSel ? 'is-selected' : ''} ${el.is_visible === false ? 'is-hidden' : ''}" draggable="${isEdit ? 'true' : 'false'}" data-vb-el="${esc(el.id)}" data-vb-idx="${idx}">
                      ${isEdit ? `<div class="vb-el-actions">
                        <button type="button" data-vb-act="up" data-idx="${idx}" title="لأعلى">↑</button>
                        <button type="button" data-vb-act="down" data-idx="${idx}" title="لأسفل">↓</button>
                        <button type="button" data-vb-act="dup" data-idx="${idx}" title="نسخ">⧉</button>
                        <button type="button" data-vb-act="toggle" data-idx="${idx}" title="إظهار/إخفاء">${el.is_visible === false ? '👁' : '🙈'}</button>
                        <button type="button" data-vb-act="del" data-idx="${idx}" title="حذف">✕</button>
                      </div>` : ''}
                      <div data-vb-el-preview>${renderElementPreview(el)}</div>
                    </div>`;
                  }).join('') : '<div class="vb-drop-empty">اسحب عنصرًا من المكتبة أو اضغط عليه لإضافته هنا</div>'}
                </div>
              </div>
            </div>
            <div class="vb-pane">
              <div class="vb-pane-head"><span><i class="bi bi-sliders" aria-hidden="true"></i> خصائص العنصر</span></div>
              <div class="vb-pane-body">
                ${renderPropertyPanel()}
                <hr style="margin:12px 0;border:none;border-top:1px solid #e2e8f0">
                <div class="vb-prop-row"><label>ملاحظة التغيير (للمسودة/النشر)</label><input data-vb-note value="${esc(state.changeNote)}" placeholder="مثال: تحديث بنر الموسم"></div>
                <div class="vb-prop-row"><label>الحد الأدنى لإصدار التطبيق</label><input dir="ltr" data-vb-min-ver value="${esc(state.minAppVersion)}" placeholder="1.0"></div>
              </div>
            </div>
          </div>
        </section>`;
      bind();
    };

    const bind = () => {
      panel.querySelector('[data-vb-screen]')?.addEventListener('change', (e) => fetchWorkspace(e.target.value));
      panel.querySelectorAll('[data-vb-mode]').forEach((b) => b.addEventListener('click', () => { state.mode = b.dataset.vbMode; draw(); }));
      panel.querySelector('[data-vb-width]')?.addEventListener('change', (e) => { state.phoneWidth = Number(e.target.value) || 360; draw(); });
      panel.querySelector('[data-vb-toggle-history]')?.addEventListener('click', () => { state.showHistory = !state.showHistory; draw(); });
      panel.querySelector('[data-vb-note]')?.addEventListener('input', (e) => { state.changeNote = e.target.value; });
      panel.querySelector('[data-vb-min-ver]')?.addEventListener('input', (e) => { state.minAppVersion = e.target.value; });
      panel.querySelector('[data-vb-undo]')?.addEventListener('click', () => {
        flushPendingEditUndo();
        if (!state.undoStack.length) return;
        state.redoStack.push(deepClone(state.elements));
        state.elements = state.undoStack.pop();
        state.dirty = true;
        draw();
      });
      panel.querySelector('[data-vb-redo]')?.addEventListener('click', () => {
        flushPendingEditUndo();
        if (!state.redoStack.length) return;
        state.undoStack.push(deepClone(state.elements));
        state.elements = state.redoStack.pop();
        state.dirty = true;
        draw();
      });

      panel.querySelectorAll('[data-vb-add]').forEach((btn) => {
        btn.addEventListener('click', () => {
          const item = state.catalog.find((c) => c.type === btn.dataset.vbAdd);
          pushUndo();
          const el = makeElement(btn.dataset.vbAdd, item);
          state.elements.push(el);
          state.selectedId = el.id;
          draw();
        });
        btn.addEventListener('dragstart', () => { state.dragFromLibrary = btn.dataset.vbAdd; state.dragIndex = null; });
      });

      const canvas = panel.querySelector('[data-vb-canvas]');
      canvas?.addEventListener('dragover', (e) => e.preventDefault());
      canvas?.addEventListener('drop', (e) => {
        e.preventDefault();
        if (state.dragFromLibrary) {
          const item = state.catalog.find((c) => c.type === state.dragFromLibrary);
          pushUndo();
          const el = makeElement(state.dragFromLibrary, item);
          state.elements.push(el);
          state.selectedId = el.id;
          state.dragFromLibrary = null;
          draw();
        }
      });

      panel.querySelectorAll('[data-vb-el]').forEach((wrap) => {
        wrap.addEventListener('click', (e) => {
          if (e.target.closest('[data-vb-act]')) return;
          state.selectedId = wrap.dataset.vbEl;
          draw();
        });
        wrap.addEventListener('dragstart', () => { state.dragIndex = Number(wrap.dataset.vbIdx); state.dragFromLibrary = null; });
        wrap.addEventListener('dragover', (e) => e.preventDefault());
        wrap.addEventListener('drop', (e) => {
          e.preventDefault();
          e.stopPropagation();
          const targetIdx = Number(wrap.dataset.vbIdx);
          if (state.dragFromLibrary) {
            const item = state.catalog.find((c) => c.type === state.dragFromLibrary);
            pushUndo();
            const el = makeElement(state.dragFromLibrary, item);
            state.elements.splice(targetIdx, 0, el);
            state.selectedId = el.id;
            state.dragFromLibrary = null;
            draw();
          } else if (state.dragIndex !== null && state.dragIndex !== targetIdx) {
            pushUndo();
            const [moved] = state.elements.splice(state.dragIndex, 1);
            state.elements.splice(targetIdx, 0, moved);
            state.dragIndex = null;
            draw();
          }
        });
      });

      panel.querySelectorAll('[data-vb-act]').forEach((btn) => {
        btn.addEventListener('click', (e) => {
          e.stopPropagation();
          const idx = Number(btn.dataset.idx);
          const act = btn.dataset.vbAct;
          if (!state.elements[idx]) return;
          pushUndo();
          if (act === 'up' && idx > 0) {
            const t = state.elements[idx - 1]; state.elements[idx - 1] = state.elements[idx]; state.elements[idx] = t;
          } else if (act === 'down' && idx < state.elements.length - 1) {
            const t = state.elements[idx + 1]; state.elements[idx + 1] = state.elements[idx]; state.elements[idx] = t;
          } else if (act === 'dup') {
            const copy = deepClone(state.elements[idx]);
            copy.id = `${copy.type}_${Date.now()}`;
            state.elements.splice(idx + 1, 0, copy);
            state.selectedId = copy.id;
          } else if (act === 'toggle') {
            state.elements[idx].is_visible = state.elements[idx].is_visible === false;
          } else if (act === 'del') {
            state.elements.splice(idx, 1);
            state.selectedId = state.elements[0]?.id || null;
          }
          draw();
        });
      });

      panel.querySelector('[data-prop-vis]')?.addEventListener('change', (e) => {
        const el = state.elements.find((x) => x.id === state.selectedId);
        if (!el) return;
        pushUndo();
        el.is_visible = e.target.checked;
        draw();
      });
      panel.querySelectorAll('[data-prop]').forEach((input) => {
        const handler = (e) => {
          const el = state.elements.find((x) => x.id === state.selectedId);
          if (!el) return;
          const key = input.dataset.prop;
          const burstKey = `${el.id}:${key}`;
          if (e.type === 'input') {
            beginCoalescedEditUndo(burstKey);
          } else {
            flushPendingEditUndo();
          }
          el.props = el.props || { ...DEFAULT_PROPS };
          el.props[key] = input.type === 'number' ? Number(e.target.value) : e.target.value;
          state.dirty = true;
          if (e.type === 'input' && key !== 'action' && key !== 'button_shape') {
            refreshLivePreview(el);
          } else {
            draw();
          }
        };
        input.addEventListener('input', handler);
        input.addEventListener('change', handler);
      });

      panel.querySelector('[data-vb-save-draft]')?.addEventListener('click', async () => {
        flushPendingEditUndo();
        try {
          assertPayloadSize();
          await request('admin/android-app/builder/draft', {
            method: 'PUT',
            body: JSON.stringify({
              screen_key: state.screenKey,
              elements: state.elements,
              min_app_version: state.minAppVersion,
              change_note: state.changeNote,
            }),
          });
          state.dirty = false;
          notify('تم حفظ مسودة التصميم بنجاح (دون التأثير على المستخدمين).', 'success');
          await fetchWorkspace(state.screenKey);
        } catch (err) {
          notify(err.message || 'تعذر حفظ المسودة.', 'error');
        }
      });

      panel.querySelector('[data-vb-publish]')?.addEventListener('click', async () => {
        flushPendingEditUndo();
        if (!state.elements.length) { notify('لا يمكن نشر تصميم فارغ.', 'error'); return; }
        try {
          assertPayloadSize();
          const res = await request('admin/android-app/builder/publish', {
            method: 'POST',
            body: JSON.stringify({
              screen_key: state.screenKey,
              elements: state.elements,
              min_app_version: state.minAppVersion,
              change_note: state.changeNote || 'نشر من المصمم المرئي',
            }),
          });
          state.dirty = false;
          const revNote = res && res.published && res.published.config_revision_bumped === false
            ? ' (تنبيه: عمود config_revision غير موجود؛ طبّق الترحيل 22 لضمان المزامنة الفورية).'
            : '';
          notify(`تم نشر التصميم وتحديث مراجعة التطبيق.${revNote}`, res?.published?.config_revision_bumped === false ? 'warning' : 'success');
          await fetchWorkspace(state.screenKey);
        } catch (err) {
          notify(err.message || 'تعذر نشر التصميم.', 'error');
        }
      });

      panel.querySelectorAll('[data-vb-rollback]').forEach((btn) => {
        btn.addEventListener('click', async () => {
          flushPendingEditUndo();
          try {
            await request('admin/android-app/builder/rollback', {
              method: 'POST',
              body: JSON.stringify({ layout_id: Number(btn.dataset.vbRollback), reason: 'استعادة من سجل الإصدارات' }),
            });
            notify('تمت استعادة الإصدار السابق ونشره بنجاح.', 'success');
            await fetchWorkspace(state.screenKey);
          } catch (err) {
            notify(err.message || 'تعذرت استعادة الإصدار.', 'error');
          }
        });
      });
    };

    await fetchWorkspace('home');
  };

  window.RihlaVisualBuilder = { load: loadBuilder, renderElementPreview, DEFAULT_PROPS, makeElement, utf8ByteLength, MAX_LAYOUT_BYTES };
})();
