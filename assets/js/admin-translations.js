(() => {
  'use strict';

  window.BusAdminTranslations = async (host, { api, esc, dashTitle, showToast }) => {
    let catalog = [];
    let languages = [];
    let sourceLanguage = null;
    let targetLanguageId = null;
    let statusFilter = 'all';
    let searchQuery = '';
    const drafts = new Map();

    const draftKey = (itemId, languageId) => `${itemId}:${languageId}`;
    const savedValue = (item, language) => String(item.translations?.[language.code] ?? '');
    const currentValue = (item, language) => {
      const key = draftKey(item.id, language.id);
      return drafts.has(key) ? drafts.get(key) : savedValue(item, language);
    };
    const complete = value => String(value ?? '').trim() !== '';
    const selectedLanguage = () => languages.find(language => Number(language.id) === Number(targetLanguageId)) || sourceLanguage;

    host.innerHTML = `${dashTitle('الترجمة المركزية', 'قارن النص الأصلي باللغة الافتراضية مع الترجمة، وابحث أو اعرض جميع المفاتيح أو غير المترجم فقط.', '')}<section class="translation-center"><div class="translation-loading" role="status">جارٍ تحميل مفاتيح الترجمة…</div></section>`;

    const updateStats = () => {
      const target = selectedLanguage();
      if (!target) return;
      const total = catalog.length;
      const translated = catalog.filter(item => complete(currentValue(item, target))).length;
      const missing = total - translated;
      const percent = total ? Math.round((translated / total) * 100) : 0;
      const translatedNode = host.querySelector('[data-stat-translated]');
      const missingNode = host.querySelector('[data-stat-missing]');
      const totalNode = host.querySelector('[data-stat-total]');
      const percentNode = host.querySelector('[data-stat-percent]');
      const progressNode = host.querySelector('[data-stat-progress]');
      if (translatedNode) translatedNode.textContent = String(translated);
      if (missingNode) missingNode.textContent = String(missing);
      if (totalNode) totalNode.textContent = String(total);
      if (percentNode) percentNode.textContent = `${percent}%`;
      if (progressNode) progressNode.style.width = `${percent}%`;
    };

    const filteredItems = () => {
      const target = selectedLanguage();
      if (!target || !sourceLanguage) return [];
      const query = searchQuery.trim().toLocaleLowerCase();
      return catalog.filter(item => {
        const source = savedValue(item, sourceLanguage);
        const value = currentValue(item, target);
        const isComplete = complete(value);
        if (statusFilter === 'missing' && isComplete) return false;
        if (statusFilter === 'complete' && !isComplete) return false;
        if (!query) return true;
        const searchable = [item.key_name, item.description, item.context, source, value, target.code, target.name_native, target.name_ar]
          .filter(Boolean).join(' ').toLocaleLowerCase();
        return searchable.includes(query);
      });
    };

    const renderCards = () => {
      const target = selectedLanguage();
      const cardsNode = host.querySelector('[data-translation-cards]');
      const countNode = host.querySelector('[data-translation-visible-count]');
      if (!target || !sourceLanguage || !cardsNode) return;
      const items = filteredItems();
      if (countNode) countNode.textContent = `عرض ${items.length} من ${catalog.length} مفتاح`;
      cardsNode.innerHTML = items.length ? items.map(item => {
        const original = savedValue(item, sourceLanguage);
        const value = currentValue(item, target);
        const key = draftKey(item.id, target.id);
        const dirty = drafts.has(key);
        const statusText = dirty ? 'تعديل غير محفوظ' : complete(value) ? 'مترجمة' : 'غير مترجمة';
        const statusClass = dirty ? 'is-dirty' : complete(value) ? 'is-complete' : 'is-missing';
        const context = [item.context, item.description].filter(Boolean).join(' · ');
        return `<article class="translation-card" data-translation-card="${item.id}">
          <header class="translation-card-head">
            <div class="translation-card-key"><code dir="ltr">${esc(item.key_name)}</code>${context ? `<small>${esc(context)}</small>` : '<small>لا يوجد وصف أو سياق إضافي</small>'}</div>
            <span class="translation-status ${statusClass}">${statusText}</span>
          </header>
          <div class="translation-pair">
            <section class="translation-source-panel">
              <div class="translation-field-head"><span>النص الأصلي</span><small dir="ltr">${esc(sourceLanguage.code)} · ${esc(sourceLanguage.name_native || sourceLanguage.name_ar)}</small></div>
              <div class="translation-source-text" dir="${esc(sourceLanguage.direction || 'rtl')}">${original ? esc(original) : '<span class="translation-empty-source">لم يُضف النص الأصلي بعد</span>'}</div>
            </section>
            <section class="translation-editor-panel">
              <label class="translation-field-head" for="translation-${item.id}-${target.id}"><span>الترجمة</span><small dir="ltr">${esc(target.code)} · ${esc(target.name_native || target.name_ar)}</small></label>
              <textarea id="translation-${item.id}-${target.id}" class="translation-editor" data-translation-value="${item.id}" data-translation-language="${target.id}" dir="${esc(target.direction || 'ltr')}" rows="1" maxlength="10000" placeholder="اكتب الترجمة هنا…">${esc(value)}</textarea>
              <div class="translation-editor-actions"><small class="translation-save-hint">${dirty ? 'لديك تغيير غير محفوظ.' : 'احفظ التعديل عند الانتهاء.'}</small><button class="btn btn-primary btn-sm" type="button" data-translation-save="${item.id}" ${dirty ? '' : 'disabled'}><i class="bi bi-check2"></i> حفظ الترجمة</button></div>
            </section>
          </div>
        </article>`;
      }).join('') : `<div class="translation-empty-state"><i class="bi bi-search"></i><strong>${catalog.length ? 'لا توجد مفاتيح تطابق البحث والفلتر.' : 'لا توجد مفاتيح ترجمة بعد.'}</strong><span>${catalog.length ? 'غيّر عبارة البحث أو اختر «الكل» لعرض النتائج.' : 'أضف مفتاحًا جديدًا مع نصه الأصلي للبدء.'}</span></div>`;
      cardsNode.querySelectorAll('.translation-editor').forEach(textarea => {
        textarea.style.height = 'auto';
        textarea.style.height = `${Math.max(38, textarea.scrollHeight)}px`;
      });
      host.querySelectorAll('[data-translation-filter]').forEach(button => button.classList.toggle('is-active', button.dataset.translationFilter === statusFilter));
      updateStats();
    };

    const render = () => {
      const target = selectedLanguage();
      const total = catalog.length;
      const translated = target ? catalog.filter(item => complete(currentValue(item, target))).length : 0;
      const missing = total - translated;
      const percent = total ? Math.round((translated / total) * 100) : 0;
      const languageOptions = languages.map(language => `<option value="${Number(language.id)}" ${Number(language.id) === Number(targetLanguageId) ? 'selected' : ''}>${esc(language.name_native || language.name_ar)} · ${esc(language.code)}${Number(language.is_active) === 1 ? '' : ' (غير نشطة)'}</option>`).join('');
      host.innerHTML = `${dashTitle('الترجمة المركزية', 'النص الأصلي مأخوذ من اللغة الافتراضية؛ اختر لغة الهدف ثم ترجم واحفظ كل مفتاح.', '')}
        <section class="translation-center">
          <div class="translation-summary-grid">
            <article class="translation-summary-card"><span>إجمالي المفاتيح</span><strong data-stat-total>${total}</strong><small>في كتالوج الترجمة</small></article>
            <article class="translation-summary-card is-green"><span>مترجم</span><strong data-stat-translated>${translated}</strong><small>للغة المحددة</small></article>
            <article class="translation-summary-card is-amber"><span>غير مترجم</span><strong data-stat-missing>${missing}</strong><small>للغة المحددة</small></article>
            <article class="translation-summary-card is-blue"><span>نسبة الاكتمال</span><strong data-stat-percent>${percent}%</strong><div class="translation-progress"><span data-stat-progress style="width:${percent}%"></span></div></article>
          </div>
          <section class="panel translation-create-panel" data-translation-create hidden>
            <div class="panel-head"><div><h3><i class="bi bi-translate"></i> إضافة مفتاح ونص أصلي</h3><span class="muted">سيُحفظ النص الأصلي ضمن اللغة الافتراضية، وتبقى ترجمات اللغات الأخرى جاهزة للتعبئة.</span></div></div>
            <div class="panel-body"><form class="translation-create-form" data-translation-create-form>
              <div class="translation-create-grid">
                <div class="translation-form-field"><label for="translation-new-key">مفتاح الترجمة</label><input id="translation-new-key" name="key_name" required pattern="[A-Za-z][A-Za-z0-9]*(?:[._-][A-Za-z0-9]+)*" maxlength="190" placeholder="مثال: booking.confirm" dir="ltr"><small>استخدم اسمًا ثابتًا مثل page.title أو booking.confirm.</small></div>
                <div class="translation-form-field"><label for="translation-new-context">السياق (اختياري)</label><input id="translation-new-context" name="context" maxlength="80" placeholder="مثال: booking form" dir="ltr"></div>
                <div class="translation-form-field translation-form-wide"><label for="translation-new-source">النص الأصلي · ${esc(sourceLanguage.name_native || sourceLanguage.name_ar)} (${esc(sourceLanguage.code)})</label><textarea id="translation-new-source" name="source_value" required maxlength="10000" rows="2" dir="${esc(sourceLanguage.direction || 'rtl')}" placeholder="أدخل النص الذي سيُترجم"></textarea></div>
                <div class="translation-form-field translation-form-wide"><label for="translation-new-description">وصف توضيحي (اختياري)</label><input id="translation-new-description" name="description" maxlength="255" placeholder="متى أو أين يظهر هذا النص؟"></div>
                <div class="translation-create-actions translation-form-wide"><button class="btn btn-primary" type="submit"><i class="bi bi-check2"></i> حفظ المفتاح والنص الأصلي</button><button class="btn btn-outline" type="button" data-cancel-translation>إلغاء</button><span class="muted" data-translation-create-status></span></div>
              </div>
            </form></div>
          </section>
          <section class="panel translation-work-panel">
            <div class="translation-toolbar">
              <div class="translation-toolbar-heading"><div><h3><i class="bi bi-card-text"></i> مفاتيح الترجمة</h3><span class="muted">يعرض كل صف النص الأصلي بجانب حقل اللغة التي تختارها.</span></div><button class="btn btn-primary" type="button" data-add-translation><i class="bi bi-plus-lg"></i> إضافة مفتاح</button></div>
              <div class="translation-filter-row">
                <form class="translation-search-form" data-translation-search><label for="translation-search-input">بحث في الحقول</label><div class="translation-search-control"><i class="bi bi-search"></i><input id="translation-search-input" name="search" type="search" placeholder="ابحث بالمفتاح أو النص الأصلي أو الترجمة أو السياق…" value="${esc(searchQuery)}"><button type="button" class="translation-clear-search" data-clear-translation-search aria-label="مسح البحث" title="مسح البحث"><i class="bi bi-x-lg"></i></button></div><button class="btn btn-outline" type="submit">بحث</button></form>
                <label class="translation-language-select"><span>لغة الترجمة</span><select data-target-language>${languageOptions}</select></label>
              </div>
              <div class="translation-filter-bottom"><div class="translation-filter-buttons" role="group" aria-label="فلترة حالة الترجمة"><button type="button" data-translation-filter="all" class="is-active">الكل</button><button type="button" data-translation-filter="missing">غير مترجم</button><button type="button" data-translation-filter="complete">مترجم</button></div><span class="translation-visible-count" data-translation-visible-count>عرض ${catalog.length} من ${catalog.length} مفتاح</span></div>
            </div>
            <div class="translation-card-list" data-translation-cards></div>
          </section>
        </section>`;

      host.querySelector('[data-target-language]')?.addEventListener('change', event => {
        targetLanguageId = Number(event.currentTarget.value);
        render();
      });
      host.querySelector('[data-translation-search]')?.addEventListener('submit', event => {
        event.preventDefault();
        searchQuery = String(new FormData(event.currentTarget).get('search') || '').trim();
        renderCards();
      });
      host.querySelector('[data-clear-translation-search]')?.addEventListener('click', () => {
        searchQuery = '';
        const input = host.querySelector('[data-translation-search] [name="search"]');
        if (input) { input.value = ''; input.focus(); }
        renderCards();
      });
      host.querySelectorAll('[data-translation-filter]').forEach(button => button.addEventListener('click', () => {
        statusFilter = button.dataset.translationFilter;
        renderCards();
      }));
      host.querySelector('[data-add-translation]')?.addEventListener('click', () => {
        const panel = host.querySelector('[data-translation-create]');
        if (panel) { panel.hidden = false; panel.querySelector('[name="key_name"]')?.focus(); }
      });
      host.querySelector('[data-cancel-translation]')?.addEventListener('click', () => {
        const panel = host.querySelector('[data-translation-create]');
        if (panel) { panel.hidden = true; panel.querySelector('form')?.reset(); }
      });
      host.querySelector('[data-translation-create-form]')?.addEventListener('submit', async event => {
        event.preventDefault();
        const form = event.currentTarget;
        const button = form.querySelector('[type="submit"]');
        const status = form.querySelector('[data-translation-create-status]');
        button.disabled = true;
        if (status) status.textContent = 'جارٍ الحفظ…';
        try {
          const payload = Object.fromEntries(new FormData(form));
          await api('admin/translations', { method: 'POST', body: JSON.stringify(payload) });
          form.reset();
          const panel = host.querySelector('[data-translation-create]');
          if (panel) panel.hidden = true;
          const response = await api('admin/translations?limit=500');
          catalog = response.items || [];
          showToast('تم حفظ المفتاح والنص الأصلي. أضف ترجمات اللغات الأخرى من القائمة.', 'success');
          renderCards();
        } catch (error) {
          if (status) status.textContent = error.message || 'تعذر الحفظ.';
          showToast(error.message || 'تعذر إنشاء مفتاح الترجمة.', 'error');
        } finally {
          button.disabled = false;
        }
      });
      if (!host.dataset.translationInputBound) {
        host.dataset.translationInputBound = '1';
        host.addEventListener('input', event => {
        const input = event.target.closest('[data-translation-value]');
        if (!input) return;
        const itemId = Number(input.dataset.translationValue);
        const languageId = Number(input.dataset.translationLanguage);
        const item = catalog.find(entry => Number(entry.id) === itemId);
        const language = languages.find(entry => Number(entry.id) === languageId);
        if (!item || !language) return;
        const key = draftKey(itemId, languageId);
        const value = input.value;
        input.style.height = 'auto';
        input.style.height = `${Math.max(38, input.scrollHeight)}px`;
        if (value === savedValue(item, language)) drafts.delete(key); else drafts.set(key, value);
        const card = input.closest('[data-translation-card]');
        const dirty = drafts.has(key);
        const status = card?.querySelector('.translation-status');
        const saveButton = card?.querySelector('[data-translation-save]');
        const hint = card?.querySelector('.translation-save-hint');
        if (status) { status.textContent = dirty ? 'تعديل غير محفوظ' : complete(value) ? 'مترجمة' : 'غير مترجمة'; status.className = `translation-status ${dirty ? 'is-dirty' : complete(value) ? 'is-complete' : 'is-missing'}`; }
        if (saveButton) saveButton.disabled = !dirty;
        if (hint) hint.textContent = dirty ? 'لديك تغيير غير محفوظ.' : 'احفظ التعديل عند الانتهاء.';
        updateStats();
        });
      }
      if (!host.dataset.translationSaveBound) {
        host.dataset.translationSaveBound = '1';
        host.addEventListener('click', async event => {
        const button = event.target.closest('[data-translation-save]');
        if (!button) return;
        const itemId = Number(button.dataset.translationSave);
        const languageId = Number(button.closest('[data-translation-card]')?.querySelector('[data-translation-language]')?.dataset.translationLanguage);
        const language = languages.find(entry => Number(entry.id) === languageId);
        const item = catalog.find(entry => Number(entry.id) === itemId);
        if (!item || !language) return;
        const key = draftKey(itemId, languageId);
        if (!drafts.has(key)) return;
        const value = drafts.get(key);
        button.disabled = true;
        button.dataset.saving = '1';
        button.innerHTML = '<span class="translation-spinner" aria-hidden="true"></span> جارٍ الحفظ…';
        try {
          await api(`admin/translations/${itemId}`, { method: 'PUT', body: JSON.stringify({ language_id: languageId, value }) });
          item.translations = item.translations || {};
          item.translations[language.code] = value;
          item.status = item.status || {};
          item.status[language.code] = complete(value) ? 'complete' : 'untranslated';
          drafts.delete(key);
          showToast('تم حفظ الترجمة بنجاح.', 'success');
          renderCards();
        } catch (error) {
          button.disabled = false;
          button.dataset.saving = '0';
          button.innerHTML = '<i class="bi bi-check2"></i> إعادة المحاولة';
          showToast(error.message || 'تعذر حفظ الترجمة.', 'error');
        }
        });
      }
      renderCards();
    };

    const loadCatalog = async () => {
      const response = await api('admin/translations?limit=500');
      languages = response.languages || [];
      catalog = response.items || [];
      sourceLanguage = languages.find(language => language.code === response.source_language_code && Number(language.is_active) === 1) || languages.find(language => Number(language.is_default) === 1 && Number(language.is_active) === 1) || languages.find(language => Number(language.is_active) === 1) || null;
      if (!targetLanguageId || !languages.some(language => Number(language.id) === Number(targetLanguageId))) {
        const initialTarget = languages.find(language => Number(language.is_default) !== 1) || sourceLanguage;
        targetLanguageId = initialTarget ? Number(initialTarget.id) : null;
      }
      if (!sourceLanguage || !selectedLanguage()) throw new Error('أضف لغة واحدة على الأقل من صفحة إدارة اللغات قبل إدارة الترجمات.');
      render();
    };

    try {
      await loadCatalog();
    } catch (error) {
      host.innerHTML = `${dashTitle('الترجمة المركزية', 'إدارة النص الأصلي وترجمات اللغات.', '')}<section class="translation-center"><div class="translation-empty-state is-error"><i class="bi bi-exclamation-triangle"></i><strong>تعذر تحميل مفاتيح الترجمة</strong><span>${esc(error.message || 'حدث خطأ أثناء جلب البيانات.')}</span><button class="btn btn-outline" type="button" data-translation-retry>إعادة المحاولة</button></div></section>`;
      host.querySelector('[data-translation-retry]')?.addEventListener('click', loadCatalog);
    }
  };
})();
