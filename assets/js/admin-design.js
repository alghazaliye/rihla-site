/* =====================================================================
   مركز التصميم — محرّر التصميم المرئي (visual editor)
   يعمل مع admin/design.php وواجهات API تحت admin/design/*.

   المسؤوليات:
   - ربط حقول الرموز (ألوان/خطوط/أرقام/نصوص) بحالة التصميم.
   - حقن رموز CSS في iframe المعاينة الحقيقية فوراً (معاينة حيّة).
   - وضع المقارنة (قبل = المنشور، بعد = المسودة).
   - حفظ مسودة / نشر / استعادة إصدار عبر API مع CSRF.
   - تراجع/إعادة داخل الجلسة.

   ملاحظة: كل الكتابة تمرّ عبر API يتحقق من الصلاحيات على الخادم؛
   هذه الواجهة لا تعتمد عليها أمنياً.
   ===================================================================== */
(() => {
  'use strict';

  const boot = window.RIHLA_DESIGN;
  if (!boot || typeof boot !== 'object') return;

  const DARK_SURFACES = ['public', 'customer'];
  const FLAT_SURFACES = ['admin', 'agent', 'company'];
  const FRAMES = ['live', 'before', 'after'];

  const state = {
    surface: String(boot.surface || 'public'),
    canPublish: !!boot.canPublish,
    definitions: boot.definitions && typeof boot.definitions === 'object' ? boot.definitions : {},
    defaults: boot.defaults && typeof boot.defaults === 'object' ? boot.defaults : {},
    tokens: Object.assign({}, boot.defaults || {}, boot.tokens || {}),
    publishedTokens: null,
    previewUrls: boot.previewUrls && typeof boot.previewUrls === 'object' ? boot.previewUrls : {},
    history: [],
    historyIndex: 0,
    mode: 'live',
    device: 'desktop',
    busy: false,
    frameReady: { live: false, before: false, after: false },
    loaded: { live: false, before: false, after: false },
    compareReady: false
  };

  const apiBase = String(boot.apiBase || '../api/v1').replace(/\/+$/, '');
  const csrf = String(boot.csrf || (document.querySelector('meta[name="csrf-token"]') || {}).content || '');

  // ---------------------------------------------------------------- helpers
  const $ = (selector, scope = document) => scope.querySelector(selector);
  const $$ = (selector, scope = document) => Array.prototype.slice.call(scope.querySelectorAll(selector));

  const stringify = (value) => {
    if (typeof value === 'number') {
      const rounded = Math.round(value * 100) / 100;
      return String(rounded);
    }
    return String(value);
  };

  const safeCssValue = (value) => String(value).replace(/[<>{};"']/g, '');

  const isHexColor = (value) => /^#([0-9a-f]{3}|[0-9a-f]{6}|[0-9a-f]{8})$/i.test(String(value).trim());
  const isFnColor = (value) => /^(rgb|rgba|hsl|hsla)\(\s*[\d.]+%?(\s*,\s*[\d.]+%?){2,3}\s*\)$/i.test(String(value).trim());
  const isValidColor = (value) => isHexColor(value) || isFnColor(value);
  const isLength = (value) => /^\d{1,4}(\.\d{1,2})?(px|rem|em|%)$/.test(String(value).trim());

  const toHex = (value) => {
    const input = String(value).trim();
    if (/^#[0-9a-f]{6}$/i.test(input)) return input.toLowerCase();
    if (/^#[0-9a-f]{3}$/i.test(input)) {
      return ('#' + input[1] + input[1] + input[2] + input[2] + input[3] + input[3]).toLowerCase();
    }
    const match = input.match(/^rgba?\(\s*([\d.]+)\s*,\s*([\d.]+)\s*,\s*([\d.]+)/i);
    if (match) {
      const channel = (n) => Math.max(0, Math.min(255, Math.round(Number(n)))).toString(16).padStart(2, '0');
      return ('#' + channel(match[1]) + channel(match[2]) + channel(match[3])).toLowerCase();
    }
    return null;
  };

  const snapshot = () => JSON.stringify(state.tokens);

  const previewUrl = () => String(state.previewUrls[state.surface] || '../');

  // ------------------------------------------------------------- API layer
  async function api(method, path, body) {
    const options = { method, credentials: 'same-origin', headers: { Accept: 'application/json' } };
    if (method !== 'GET') {
      options.headers['Content-Type'] = 'application/json';
      options.headers['X-CSRF-Token'] = csrf;
      if (body !== undefined) options.body = JSON.stringify(body);
    }
    let response;
    try {
      response = await fetch(apiBase + '/' + path, options);
    } catch (error) {
      throw new Error('تعذّر الاتصال بالخادم. تحقّق من الشبكة وحاول مجدداً.');
    }
    let payload = null;
    try { payload = await response.json(); } catch (error) { payload = null; }
    if (!response.ok || !payload || payload.success === false) {
      const message = (payload && payload.message) || ('فشل الطلب (' + response.status + ')');
      throw new Error(message);
    }
    return payload;
  }

  // ----------------------------------------------------------- status/toast
  function setStatus(text, kind) {
    const el = $('#design-status');
    if (!el) return;
    el.textContent = text;
    el.className = 'design-panel-status' + (kind ? ' is-' + kind : '');
  }

  function toast(message, kind) {
    let host = $('.design-toast');
    if (!host) {
      host = document.createElement('div');
      host.className = 'design-toast';
      document.body.appendChild(host);
    }
    const item = document.createElement('div');
    item.className = 'design-toast-item' + (kind ? ' is-' + kind : '');
    item.textContent = message;
    host.appendChild(item);
    window.setTimeout(() => {
      item.remove();
      if (!host.childElementCount) host.remove();
    }, 3400);
  }

  // --------------------------------------------------------- token handling
  function coerceValue(definition, raw) {
    if (!definition) return undefined;
    if (definition.type === 'number') {
      const num = parseFloat(raw);
      if (!isFinite(num)) return undefined;
      let value = num;
      if (typeof definition.min === 'number') value = Math.max(definition.min, value);
      if (typeof definition.max === 'number') value = Math.min(definition.max, value);
      const step = typeof definition.step === 'number' ? definition.step : 0;
      return step >= 1 ? Math.round(value) : Math.round(value * 100) / 100;
    }
    const text = String(raw).trim();
    if (text === '') return undefined;
    if (definition.type === 'color') return isValidColor(text) ? text : undefined;
    if (definition.type === 'length') return isLength(text) ? text : undefined;
    return text;
  }

  function syncField(key) {
    const value = state.tokens[key];
    if (value === undefined) return;
    const active = document.activeElement;
    $$('[data-token="' + key + '"]').forEach((el) => {
      if (el === active && el.type === 'text') return;
      if (el.type === 'color') {
        const hex = toHex(value);
        if (hex) el.value = hex;
      } else if (el.type === 'range' || el.type === 'hidden') {
        el.value = stringify(value);
      } else {
        el.value = stringify(value);
      }
    });
    $$('[data-token-text="' + key + '"]').forEach((el) => {
      if (el !== active) el.value = stringify(value);
    });
    $$('[data-token-output="' + key + '"]').forEach((el) => {
      el.textContent = stringify(value);
    });
  }

  function syncAllFields() {
    Object.keys(state.definitions).forEach(syncField);
  }

  function setToken(key, raw, commit) {
    const coerced = coerceValue(state.definitions[key], raw);
    if (coerced === undefined) return;
    state.tokens[key] = coerced;
    syncField(key);
    schedulePreview();
    if (commit) commitHistory();
  }

  // --------------------------------------------------------- undo / redo
  function commitHistory() {
    const current = snapshot();
    if (state.history[state.historyIndex] === current) {
      updateUndoButtons();
      return;
    }
    state.history = state.history.slice(0, state.historyIndex + 1);
    state.history.push(current);
    while (state.history.length > 80) state.history.shift();
    state.historyIndex = state.history.length - 1;
    updateUndoButtons();
  }

  function applySnapshot(serialized) {
    let parsed = {};
    try { parsed = JSON.parse(serialized) || {}; } catch (error) { parsed = {}; }
    state.tokens = Object.assign({}, state.defaults, parsed);
    syncAllFields();
    schedulePreview();
    updateUndoButtons();
  }

  function undo() {
    if (state.historyIndex <= 0) return;
    state.historyIndex -= 1;
    applySnapshot(state.history[state.historyIndex]);
  }

  function redo() {
    if (state.historyIndex >= state.history.length - 1) return;
    state.historyIndex += 1;
    applySnapshot(state.history[state.historyIndex]);
  }

  function updateUndoButtons() {
    const undoBtn = $('#design-undo');
    const redoBtn = $('#design-redo');
    if (undoBtn) undoBtn.disabled = state.historyIndex <= 0;
    if (redoBtn) redoBtn.disabled = state.historyIndex >= state.history.length - 1;
  }

  // ------------------------------------------------------------ CSS builder
  function buildCss(tokens, surface) {
    const light = [];
    const dark = [];
    Object.keys(state.definitions).forEach((key) => {
      const definition = state.definitions[key];
      if (!definition || !Array.isArray(definition.css) || !(key in tokens)) return;
      const scopes = Array.isArray(definition.surfaceScopes) ? definition.surfaceScopes : [];
      if (scopes.length && scopes.indexOf(surface) === -1) return;
      const declarations = definition.css.map((variable) => variable + ':' + safeCssValue(stringify(tokens[key])));
      if (definition.dark) dark.push.apply(dark, declarations);
      else light.push.apply(light, declarations);
    });
    let css = ':root{' + light.join(';') + '}';
    if (dark.length) {
      if (DARK_SURFACES.indexOf(surface) !== -1) {
        css += 'body.customer-page.public-dark{' + dark.join(';') + '}';
      } else if (FLAT_SURFACES.indexOf(surface) !== -1) {
        css += 'html[data-theme="dark"] body.dashboard-page,body.dashboard-page[data-theme="dark"]{' + dark.join(';') + '}';
      }
    }
    return css;
  }

  function injectCss(frame, css) {
    let doc;
    try { doc = frame.contentDocument; } catch (error) { return; }
    if (!doc || !doc.head) return;
    let style = doc.getElementById('rihla-design-live');
    if (!style) {
      style = doc.createElement('style');
      style.id = 'rihla-design-live';
      doc.head.appendChild(style);
    }
    style.textContent = css;
  }

  let previewScheduled = false;
  function schedulePreview() {
    if (previewScheduled) return;
    previewScheduled = true;
    window.requestAnimationFrame(() => {
      previewScheduled = false;
      updatePreview();
    });
  }

  function updatePreview() {
    const live = document.getElementById('design-preview-live');
    if (live && state.frameReady.live) injectCss(live, buildCss(state.tokens, state.surface));

    const after = document.getElementById('design-preview-after');
    if (after && state.frameReady.after) injectCss(after, buildCss(state.tokens, state.surface));

    const before = document.getElementById('design-preview-before');
    if (before && state.frameReady.before && state.publishedTokens) {
      injectCss(before, buildCss(state.publishedTokens, state.surface));
    }
  }

  function attachFrame(id, key) {
    const frame = document.getElementById(id);
    if (!frame) return;
    frame.addEventListener('load', () => {
      state.frameReady[key] = true;
      const tokens = key === 'before' && state.publishedTokens ? state.publishedTokens : state.tokens;
      injectCss(frame, buildCss(tokens, state.surface));
    });
  }

  function loadFrame(key) {
    const frame = document.getElementById('design-preview-' + key);
    if (!frame || state.loaded[key]) return;
    state.loaded[key] = true;
    frame.dataset.src = previewUrl();
    frame.src = previewUrl();
  }

  async function ensurePublishedTokens() {
    if (state.publishedTokens) return state.publishedTokens;
    try {
      const payload = await api('GET', 'admin/design/state?surface=' + encodeURIComponent(state.surface));
      const row = payload && payload.data ? payload.data.published : null;
      let stored = {};
      if (row && typeof row.tokens === 'string') {
        try { stored = JSON.parse(row.tokens) || {}; } catch (error) { stored = {}; }
      } else if (row && row.tokens && typeof row.tokens === 'object') {
        stored = row.tokens;
      }
      state.publishedTokens = Object.assign({}, state.defaults, stored);
    } catch (error) {
      state.publishedTokens = Object.assign({}, state.defaults);
    }
    return state.publishedTokens;
  }

  // ------------------------------------------------------------ preview UI
  function setMode(mode) {
    state.mode = mode;
    $$('.design-preview-mode').forEach((btn) => {
      const active = btn.dataset.previewMode === mode;
      btn.classList.toggle('active', active);
      btn.setAttribute('aria-selected', active ? 'true' : 'false');
    });
    const stage = $('#design-preview-stage');
    if (stage) stage.dataset.mode = mode;

    const compare = mode === 'compare';
    const liveFrame = $('.design-preview-frame[data-frame="live"]');
    const beforeFrame = $('.design-preview-frame[data-frame="before"]');
    const afterFrame = $('.design-preview-frame[data-frame="after"]');
    if (liveFrame) liveFrame.hidden = compare;
    if (beforeFrame) beforeFrame.hidden = !compare;
    if (afterFrame) afterFrame.hidden = !compare;

    if (compare) enableCompare();
  }

  async function enableCompare() {
    if (state.compareReady) return;
    state.compareReady = true;
    await ensurePublishedTokens();
    loadFrame('before');
    loadFrame('after');
  }

  function setDevice(device) {
    state.device = device;
    $$('.design-device[data-device]').forEach((btn) => {
      btn.classList.toggle('active', btn.dataset.device === device);
    });
    const stage = $('#design-preview-stage');
    if (stage) stage.dataset.device = device;
  }

  function reloadFrames() {
    FRAMES.forEach((key) => {
      const frame = document.getElementById('design-preview-' + key);
      if (!frame || !state.loaded[key]) return;
      try {
        if (frame.contentWindow && frame.contentWindow.location && frame.contentWindow.location.href !== 'about:blank') {
          frame.contentWindow.location.reload();
          return;
        }
      } catch (error) { /* cross-origin guard */ }
      const source = frame.dataset.src;
      if (!source) return;
      state.frameReady[key] = false;
      frame.src = 'about:blank';
      window.requestAnimationFrame(() => { frame.src = source; });
    });
  }

  // ------------------------------------------------------------- history UI
  const STATUS_LABELS = { published: 'منشور', draft: 'مسودة', archived: 'مؤرشف' };

  function renderHistory(items) {
    const list = $('#design-history-list');
    if (!list) return;
    if (!items || !items.length) {
      list.innerHTML = '<li class="design-history-empty">لا توجد إصدارات بعد.</li>';
      return;
    }
    list.innerHTML = items.map((item) => {
      const status = String(item.status || '');
      const label = STATUS_LABELS[status] || status;
      const updated = item.updated_at || item.created_at || '';
      const restore = status !== 'published'
        ? '<button type="button" class="btn btn-outline btn-sm" data-restore-version="' + Number(item.id) + '">استعادة</button>'
        : '';
      return '<li><div><b>#' + Number(item.id) + '</b>'
        + '<span class="design-history-status design-status-' + status + '">' + label + '</span>'
        + '<small>' + String(updated) + '</small></div>' + restore + '</li>';
    }).join('');
  }

  async function refreshHistory() {
    try {
      const payload = await api('GET', 'admin/design/history?surface=' + encodeURIComponent(state.surface));
      renderHistory(payload && payload.data ? payload.data.items : []);
    } catch (error) { /* لا نُسقط الواجهة عند تعذر تحديث السجل */ }
  }

  // -------------------------------------------------------------- actions
  async function saveDraft(silent) {
    if (state.busy) return false;
    state.busy = true;
    if (!silent) setStatus('جارٍ حفظ المسودة…', 'loading');
    try {
      await api('POST', 'admin/design/draft', { surface: state.surface, tokens: state.tokens });
      if (!silent) {
        setStatus('تم حفظ المسودة. عاين التغييرات ثم انشرها.', 'draft');
        toast('تم حفظ المسودة بنجاح.', 'success');
      }
      await refreshHistory();
      return true;
    } catch (error) {
      if (!silent) {
        setStatus(error.message, 'error');
        toast(error.message, 'error');
      }
      return false;
    } finally {
      state.busy = false;
    }
  }

  async function publish() {
    if (state.busy) return;
    if (!state.canPublish) {
      toast('لا تملك صلاحية نشر التصميم.', 'error');
      return;
    }
    state.busy = true;
    setStatus('جارٍ النشر…', 'loading');
    try {
      // احفظ المسودة أولاً حتى تُنشر القيم الحالية المعروضة في المحرر.
      await api('POST', 'admin/design/draft', { surface: state.surface, tokens: state.tokens });
      await api('POST', 'admin/design/publish', { surface: state.surface });
      state.publishedTokens = Object.assign({}, state.tokens);
      setStatus('تم نشر التصميم. التغييرات ظاهرة الآن للزوار.', 'published');
      toast('تم نشر التصميم بنجاح.', 'success');
      await refreshHistory();
      reloadFrames();
    } catch (error) {
      setStatus(error.message, 'error');
      toast(error.message, 'error');
    } finally {
      state.busy = false;
    }
  }

  async function restoreVersion(themeId) {
    if (state.busy) return;
    if (!themeId) return;
    if (!window.confirm('استعادة هذا الإصدار كمسودة جديدة؟ يمكنك معاينته قبل النشر.')) return;
    state.busy = true;
    setStatus('جارٍ الاستعادة…', 'loading');
    try {
      const payload = await api('POST', 'admin/design/restore', { theme_id: themeId });
      const draft = payload && payload.data ? payload.data.draft : null;
      if (draft && draft.tokens && typeof draft.tokens === 'object') {
        state.tokens = Object.assign({}, state.defaults, draft.tokens);
        state.history = [snapshot()];
        state.historyIndex = 0;
        syncAllFields();
        schedulePreview();
        updateUndoButtons();
      }
      setStatus('تمت استعادة الإصدار كمسودة. عاينه ثم انشره.', 'draft');
      toast('تمت استعادة الإصدار كمسودة.', 'success');
      await refreshHistory();
    } catch (error) {
      setStatus(error.message, 'error');
      toast(error.message, 'error');
    } finally {
      state.busy = false;
    }
  }

  function resetToDefaults() {
    state.tokens = Object.assign({}, state.defaults);
    commitHistory();
    syncAllFields();
    schedulePreview();
    setStatus('تمت إعادة القيم الافتراضية محلياً. احفظ مسودة لتثبيت التغيير.', 'draft');
  }

  // ------------------------------------------------------------------- bind
  function bindInputs() {
    $$('[data-token]').forEach((el) => {
      const key = el.dataset.token;
      if (!key || el.type === 'hidden') return;
      el.addEventListener('input', () => setToken(key, el.value, false));
      el.addEventListener('change', () => setToken(key, el.value, true));
    });

    $$('[data-token-text]').forEach((el) => {
      const key = el.dataset.tokenText;
      if (!key) return;
      el.addEventListener('input', () => {
        if (isValidColor(el.value)) setToken(key, el.value, false);
      });
      el.addEventListener('change', () => {
        if (isValidColor(el.value)) setToken(key, el.value, true);
        else syncField(key);
      });
    });
  }

  function bindButtons() {
    const saveBtn = $('#design-save-draft');
    if (saveBtn) saveBtn.addEventListener('click', () => saveDraft(false));

    const publishBtn = $('#design-publish');
    if (publishBtn) publishBtn.addEventListener('click', publish);

    const resetBtn = $('#design-reset');
    if (resetBtn) resetBtn.addEventListener('click', resetToDefaults);

    const undoBtn = $('#design-undo');
    if (undoBtn) undoBtn.addEventListener('click', undo);

    const redoBtn = $('#design-redo');
    if (redoBtn) redoBtn.addEventListener('click', redo);

    const reloadBtn = $('#design-preview-reload');
    if (reloadBtn) reloadBtn.addEventListener('click', reloadFrames);
  }

  function bindPreviewControls() {
    $$('.design-preview-mode').forEach((btn) => {
      btn.addEventListener('click', () => setMode(btn.dataset.previewMode || 'live'));
    });
    $$('.design-device[data-device]').forEach((btn) => {
      btn.addEventListener('click', () => setDevice(btn.dataset.device));
    });
  }

  function bindHistory() {
    const list = $('#design-history-list');
    if (!list) return;
    list.addEventListener('click', (event) => {
      const trigger = event.target.closest('[data-restore-version]');
      if (!trigger) return;
      restoreVersion(Number(trigger.dataset.restoreVersion));
    });
  }

  // ------------------------------------------------------------------- boot
  function boot2() {
    state.history = [snapshot()];
    state.historyIndex = 0;

    bindInputs();
    bindButtons();
    bindPreviewControls();
    bindHistory();
    attachFrame('design-preview-live', 'live');
    attachFrame('design-preview-before', 'before');
    attachFrame('design-preview-after', 'after');

    syncAllFields();
    updateUndoButtons();
    setDevice(state.device);
    setMode(state.mode);
    loadFrame('live');
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', boot2);
  } else {
    boot2();
  }
})();
