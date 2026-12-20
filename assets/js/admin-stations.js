(() => {
  'use strict';
  const core = window.BusAdminCore;
  if (!core) return;
  const esc = core.esc;
  const ownerLabel = (station) => station.station_type === 'agent' ? `وكيل: ${station.agent_name || '—'}` : `شركة: ${station.company_name || '—'}`;
  const numberValue = (value) => Number.isFinite(Number(value)) ? Number(value).toFixed(6) : '';
  const mapUrl = (latitude, longitude) => {
    const lat = Number(latitude); const lon = Number(longitude);
    if (!Number.isFinite(lat) || !Number.isFinite(lon) || (lat === 0 && lon === 0)) return '';
    const delta = 0.012;
    const params = new URLSearchParams({ bbox: `${lon - delta},${lat - delta},${lon + delta},${lat + delta}`, layer: 'mapnik', marker: `${lat},${lon}` });
    return `https://www.openstreetmap.org/export/embed.html?${params.toString()}`;
  };
  const mapLink = (latitude, longitude) => {
    const lat = Number(latitude); const lon = Number(longitude);
    return Number.isFinite(lat) && Number.isFinite(lon) && !(lat === 0 && lon === 0) ? `https://www.openstreetmap.org/?mlat=${encodeURIComponent(lat)}&mlon=${encodeURIComponent(lon)}#map=17/${encodeURIComponent(lat)}/${encodeURIComponent(lon)}` : '';
  };
  // نافذة متداخلة تُضاف فوق النافذة الحالية دون إغلاقها (تُستخدم لخريطة تحديد الموقع داخل نموذج المحطة).
  const themeIsDark = () => window.RihlaAppleTheme?.getResolved?.() === 'dark' || document.documentElement.dataset.theme === 'dark';
  const nestedModal = (content, className) => {
    const backdrop = document.createElement('div');
    backdrop.className = `modal-backdrop${themeIsDark() ? ' public-dark' : ''}`;
    backdrop.dataset.modalLayer = '1';
    backdrop.innerHTML = `<section class="modal modal-shell ${esc(className)}" role="dialog" aria-modal="true" aria-label="نافذة منبثقة" data-modal-dialog tabindex="-1"><button class="close modal-close" type="button" aria-label="إغلاق"><i class="bi bi-x-lg" aria-hidden="true"></i></button><div class="modal-content-wrap">${content}</div></section>`;
    document.body.append(backdrop);
    return backdrop;
  };

  async function renderStations(host) {
    const ctx = await core.operationContext(true);
    const cities = ctx.operations.cities || [];
    const companies = ctx.operations.companies || [];
    const agents = ctx.operations.agents || [];
    const stations = ctx.operations.stations || [];
    host.innerHTML = `${core.dashTitle('محطات التشغيل','أدر وجهات الانطلاق والعناوين والإحداثيات المرتبطة بالشركات والوكلاء من شاشة واحدة.')}
      <section class="panel station-list-panel"><div class="panel-head"><div><h3>وجهات ومحطات التشغيل</h3><span class="muted">ابحث أو استخدم الفلاتر للوصول إلى المحطة بسرعة.</span></div><button class="btn btn-primary" type="button" data-station-add><i class="bi bi-plus-lg"></i> إضافة محطة جديدة</button></div><div class="panel-body"><div class="station-list-toolbar"><label class="station-search"><i class="bi bi-search"></i><input name="station_query" type="search" placeholder="ابحث باسم المحطة أو العنوان أو الجهة"></label><select name="station_city_filter"><option value="">كل المدن</option>${cities.map((city) => `<option value="${city.id}">${esc(city.name_ar)}</option>`).join('')}</select><select name="station_type_filter"><option value="">كل الأنواع</option><option value="company">محطات الشركات</option><option value="agent">محطات الوكلاء</option></select><button class="btn btn-outline btn-sm" type="button" data-station-clear><i class="bi bi-arrow-counterclockwise"></i> مسح الفلاتر</button></div><div class="table-scroll"><table class="data-table"><thead><tr><th>المحطة</th><th>المدينة</th><th>النوع</th><th>الجهة</th><th>العنوان</th><th>الموقع</th><th>الحالة</th><th>الإجراءات</th></tr></thead><tbody id="station-table-body"></tbody></table></div></div></section>
      <section class="panel" style="margin-top:18px"><div class="panel-head"><h3>التوقفات المرتبطة بالمسارات</h3><span class="status active">${ctx.operations.route_stops.length} توقف</span></div><div class="panel-body"><p class="muted" style="margin-top:0">تظهر هنا المحطات المختارة داخل المسارات الرئيسية، ويمكن إرسال العنوان وموقع المحطة للعميل في بيانات الرحلة والحجز.</p>${core.operationsTable(ctx.operations.route_stops,['route_name','station_name','city_name','stop_order','departure_offset_minutes'])}</div></section>`;

    const tableBody = host.querySelector('#station-table-body');
    const query = host.querySelector('[name="station_query"]');
    const cityFilter = host.querySelector('[name="station_city_filter"]');
    const typeFilter = host.querySelector('[name="station_type_filter"]');
    const renderTable = () => {
      const needle = query.value.trim().toLocaleLowerCase('ar');
      const filtered = stations.filter((station) => { const text = [station.name_ar, station.address, station.city_name, station.company_name, station.agent_name].filter(Boolean).join(' ').toLocaleLowerCase(); return (!needle || text.includes(needle)) && (!cityFilter.value || String(station.city_id) === cityFilter.value) && (!typeFilter.value || station.station_type === typeFilter.value); });
      tableBody.innerHTML = filtered.length ? filtered.map((station) => { const href = mapLink(station.latitude, station.longitude); const active = Number(station.is_active) === 1; return `<tr><td><strong>${esc(station.name_ar)}</strong></td><td>${esc(station.city_name)}</td><td>${station.station_type === 'agent' ? 'وكيل' : 'شركة'}</td><td>${esc(ownerLabel(station))}</td><td>${esc(station.address || '—')}</td><td>${href ? `<a class="station-coordinates-link" href="${href}" target="_blank" rel="noopener"><i class="bi bi-geo-alt"></i> ${esc(numberValue(station.latitude))}, ${esc(numberValue(station.longitude))}</a>` : '<span class="muted">لم يحدد</span>'}</td><td>${active ? '<span class="status status-active">نشطة</span>' : '<span class="status status-inactive">موقوفة</span>'}</td><td><div class="station-row-actions"><button class="btn btn-outline btn-sm" type="button" data-station-edit="${station.id}"><i class="bi bi-pencil"></i> تعديل</button><button class="btn btn-outline btn-sm" type="button" data-station-status="${station.id}:${active ? 'inactive' : 'active'}">${active ? 'إيقاف' : 'تفعيل'}</button><button class="btn btn-danger-outline btn-sm" type="button" data-station-delete="${station.id}"><i class="bi bi-trash"></i> حذف</button></div></td></tr>`; }).join('') : `<tr><td colspan="8">${core.empty('لا توجد محطات تطابق البحث أو الفلاتر.')}</td></tr>`;
      tableBody.querySelectorAll('[data-station-edit]').forEach((button) => button.addEventListener('click', () => { const station = stations.find((item) => Number(item.id) === Number(button.dataset.stationEdit)); if (station) openStationForm(station); }));
      tableBody.querySelectorAll('[data-station-status]').forEach((button) => button.addEventListener('click', async () => { const [id, next] = button.dataset.stationStatus.split(':'); button.disabled = true; try { await core.api(`admin/references/stations/${id}/status`, { method: 'PUT', body: JSON.stringify({ status: next }) }); core.showToast(next === 'active' ? 'تم تفعيل المحطة وستظهر في المسارات الفرعية.' : 'تم إيقاف المحطة ولن تظهر في المسارات الفرعية.', 'success'); await refresh(); } catch (error) { button.disabled = false; core.showToast(error.message, 'error'); } }));
      tableBody.querySelectorAll('[data-station-delete]').forEach((button) => button.addEventListener('click', async () => { const station = stations.find((item) => Number(item.id) === Number(button.dataset.stationDelete)); if (!station) return; if (!(await confirmDelete(station))) return; try { await core.api(`admin/references/stations/${station.id}`, { method: 'DELETE' }); core.showToast('تم حذف المحطة.', 'success'); await refresh(); } catch (error) { core.showToast(error.message, 'error'); } }));
    };
    const refresh = async () => { core.clearOperationContextCache?.(); await renderStations(host); };
    [query, cityFilter, typeFilter].forEach((control) => control.addEventListener('input', renderTable));
    host.querySelector('[data-station-clear]').addEventListener('click', () => { query.value = ''; cityFilter.value = ''; typeFilter.value = ''; renderTable(); });
    renderTable();

    // بنية نموذج المحطة تُبنى داخل نافذة منبثقة عند الإضافة أو التعديل، ولا تُعرض داخل الصفحة.
    const stationFormMarkup = () => `
      <div class="station-form-dialog-head"><div><span class="system-setup-eyebrow"><i class="bi bi-geo-alt"></i> بيانات المحطة</span><h2 data-station-form-title>إضافة محطة تشغيل جديدة</h2><p class="muted" data-station-form-note>سجّل البيانات ثم افتح الخريطة التفاعلية لتحديد الموقع أو أدخل الإحداثيات يدويًا.</p></div></div>
      <form id="station-create-form" class="form-grid"><input type="hidden" name="station_id" value=""><div class="field"><label>اسم المحطة</label><input name="name_ar" placeholder="مثال: مكتب الشركة في صنعاء" required></div><div class="field"><label>مدينة المحطة</label><select name="city_id" required><option value="">اختر المدينة</option>${cities.filter((city) => Number(city.is_active)).map((city) => `<option value="${city.id}">${esc(city.name_ar)}</option>`).join('')}</select></div><div class="field"><label>نوع مالك المحطة</label><select name="station_type" required><option value="company">شركة</option><option value="agent">وكيل</option></select></div><div class="field"><label>الجهة المرتبطة</label><select name="owner_id" required></select></div><div class="field"><label>حالة المحطة</label><select name="status"><option value="active">نشطة — تظهر في المسارات الفرعية</option><option value="inactive">موقوفة — لا تظهر في المسارات الفرعية</option></select></div><div class="field wide"><label>عنوان المحطة</label><textarea name="address" rows="2" placeholder="الحي، الشارع، بجانب…" required></textarea></div><div class="field"><label>خط العرض Latitude</label><input name="latitude" type="number" min="-90" max="90" step="0.000001" inputmode="decimal" placeholder="مثال: 15.369445"></div><div class="field"><label>خط الطول Longitude</label><input name="longitude" type="number" min="-180" max="180" step="0.000001" inputmode="decimal" placeholder="مثال: 44.191006"></div><div class="field wide station-map-tools"><div class="station-map-heading"><div><label>تحديد موقع المحطة</label><small class="muted">البحث في الخريطة يملأ الإحداثيات تلقائيًا قبل الحفظ.</small></div><span class="station-coordinate-badge" data-station-coordinate-badge>لم يحدد الموقع</span></div><div class="station-map-actions"><button class="btn btn-primary" type="button" data-station-open-map><i class="bi bi-map"></i> فتح الخريطة التفاعلية</button><button class="btn btn-outline" type="button" data-station-map-locate><i class="bi bi-crosshair"></i> استخدام موقعي الحالي</button></div><div class="station-map-status" data-station-map-status aria-live="polite"></div></div><div class="field station-form-actions"><button class="btn btn-primary" type="submit"><i class="bi bi-check2-circle"></i> <span data-station-submit-label>حفظ المحطة</span></button><button class="btn btn-outline" type="button" data-station-cancel>إلغاء</button></div></form>`;

    const openStationForm = (station = null) => {
      const layer = core.modal(stationFormMarkup(), 'station-form-modal');
      const form = layer.querySelector('#station-create-form');
      const typeSelect = form.querySelector('[name="station_type"]');
      const ownerSelect = form.querySelector('[name="owner_id"]');
      const latitude = form.querySelector('[name="latitude"]');
      const longitude = form.querySelector('[name="longitude"]');
      const mapStatus = form.querySelector('[data-station-map-status]');
      const coordinateBadge = form.querySelector('[data-station-coordinate-badge]');
      const statusSelect = form.querySelector('[name="status"]');
      const formTitle = layer.querySelector('[data-station-form-title]');
      const formNote = layer.querySelector('[data-station-form-note]');
      const submitLabel = form.querySelector('[data-station-submit-label]');
      const syncCoordinates = () => { const hasCoordinates = Boolean(mapUrl(latitude.value, longitude.value)); coordinateBadge.textContent = hasCoordinates ? `${numberValue(latitude.value)}, ${numberValue(longitude.value)}` : 'لم يحدد الموقع'; coordinateBadge.classList.toggle('is-set', hasCoordinates); };
      const setCoordinates = (lat, lon, message = '') => { latitude.value = numberValue(lat); longitude.value = numberValue(lon); if (message) mapStatus.textContent = message; syncCoordinates(); };
      const syncOwners = () => { const isAgent = typeSelect.value === 'agent'; const owners = isAgent ? agents : companies; ownerSelect.innerHTML = `<option value="">اختر ${isAgent ? 'الوكيل' : 'الشركة'}</option>${owners.map((owner) => `<option value="${owner.id}">${esc(isAgent ? owner.full_name : owner.trade_name)}</option>`).join('')}`; };
      typeSelect.addEventListener('change', syncOwners); syncOwners();
      latitude.addEventListener('input', syncCoordinates); longitude.addEventListener('input', syncCoordinates);

      const openMapPicker = () => {
        const initialUrl = mapUrl(latitude.value, longitude.value);
        const mapLayer = nestedModal(`<div class="station-map-dialog-head"><div><span class="system-setup-eyebrow"><i class="bi bi-geo-alt"></i> موقع المحطة</span><h2>تحديد الموقع من الخريطة</h2><p class="muted">ابحث باسم المدينة أو العنوان ثم اختر النتيجة المناسبة.</p></div><span class="station-map-live-coordinates" data-map-live-coordinates>${initialUrl ? `${numberValue(latitude.value)}, ${numberValue(longitude.value)}` : 'لم يحدد'}</span></div><form class="station-map-dialog-form"><div class="station-map-search-row"><label><i class="bi bi-search"></i><input type="search" data-map-dialog-query placeholder="مثال: محطة صنعاء المركزية" autocomplete="off"></label><button class="btn btn-primary" type="submit"><i class="bi bi-search"></i> بحث</button></div><div class="station-map-dialog-status" data-map-dialog-status aria-live="polite"></div><div class="station-map-results" data-map-dialog-results></div><div class="station-map-frame-wrap" data-map-dialog-frame-wrap ${initialUrl ? '' : 'hidden'}><iframe title="الخريطة التفاعلية لموقع المحطة" data-map-dialog-frame loading="lazy" referrerpolicy="no-referrer-when-downgrade" ${initialUrl ? `src="${initialUrl}"` : ''}></iframe></div><div class="station-map-dialog-actions"><button class="btn btn-outline" type="button" data-map-dialog-locate><i class="bi bi-crosshair"></i> استخدام موقعي الحالي</button><div><button class="btn btn-outline" type="button" data-map-dialog-cancel>إلغاء</button><button class="btn btn-primary" type="button" data-map-dialog-apply><i class="bi bi-check2"></i> اعتماد الموقع</button></div></div></form>`, 'station-map-dialog');
        const closeMap = () => mapLayer.remove();
        mapLayer.querySelector('.modal-close')?.addEventListener('click', closeMap);
        mapLayer.addEventListener('click', (event) => { if (event.target === mapLayer) closeMap(); });
        const dialogForm = mapLayer.querySelector('.station-map-dialog-form'); const searchInput = mapLayer.querySelector('[data-map-dialog-query]'); const status = mapLayer.querySelector('[data-map-dialog-status]'); const results = mapLayer.querySelector('[data-map-dialog-results]'); const frameWrap = mapLayer.querySelector('[data-map-dialog-frame-wrap]'); const frame = mapLayer.querySelector('[data-map-dialog-frame]'); const live = mapLayer.querySelector('[data-map-live-coordinates]'); let selected = { lat: Number(latitude.value), lon: Number(longitude.value), label: '' };
        const paintSelection = (lat, lon, label = '') => { selected = { lat: Number(lat), lon: Number(lon), label }; const url = mapUrl(lat, lon); live.textContent = url ? `${numberValue(lat)}, ${numberValue(lon)}` : 'لم يحدد'; frameWrap.hidden = !url; if (url) frame.src = url; status.textContent = label ? `تم اختيار: ${label}` : 'حدد موقعًا ثم اعتمده لإدخاله في النموذج.'; };
        const search = async () => { const text = searchInput.value.trim(); if (text.length < 3) { status.textContent = 'اكتب اسمًا أو عنوانًا من 3 أحرف على الأقل.'; return; } const button = dialogForm.querySelector('button[type="submit"]'); button.disabled = true; status.textContent = 'جارٍ البحث عن الموقع…'; results.innerHTML = ''; try { const cityId = form.querySelector('[name="city_id"]')?.value || ''; const city = cities.find((item) => String(item.id) === String(cityId)); const fallbackText = [city?.name_ar, city?.country_name || 'اليمن'].filter(Boolean).join(' '); const request = async (query) => { const response = await fetch(`https://nominatim.openstreetmap.org/search?format=jsonv2&limit=5&accept-language=ar&q=${encodeURIComponent(query)}`, { headers: { Accept: 'application/json' } }); if (!response.ok) throw new Error('تعذر الاتصال بخدمة الخرائط.'); return response.json(); }; let searchedText = text; let items = await request(text); if (!items.length && fallbackText && fallbackText !== text) { searchedText = fallbackText; items = await request(fallbackText); } if (!items.length) throw new Error('لم يتم العثور على موقع مطابق؛ جرّب كتابة المدينة والشارع أو اسم المدينة فقط.'); results.innerHTML = items.map((item, index) => `<button type="button" class="station-map-result" data-map-result-index="${index}"><i class="bi bi-geo-alt"></i><span><strong>${esc(item.display_name || searchedText)}</strong><small>${esc(item.type || 'موقع جغرافي')}</small></span><b><i class="bi bi-chevron-left"></i></b></button>`).join(''); results.querySelectorAll('[data-map-result-index]').forEach((resultButton) => resultButton.addEventListener('click', () => { const item = items[Number(resultButton.dataset.mapResultIndex)]; paintSelection(item.lat, item.lon, item.display_name || searchedText); results.querySelectorAll('.station-map-result').forEach((node) => node.classList.remove('is-selected')); resultButton.classList.add('is-selected'); })); status.textContent = searchedText === text ? `تم العثور على ${items.length} نتائج؛ اختر النتيجة الأقرب.` : `لم تُفهرس المحطة، فعُرضت نتائج المدينة: ${city?.name_ar || fallbackText}.`; } catch (error) { status.textContent = error.message || 'تعذر البحث عن الموقع.'; } finally { button.disabled = false; } };
        dialogForm.addEventListener('submit', (event) => { event.preventDefault(); search(); });
        mapLayer.querySelector('[data-map-dialog-locate]').addEventListener('click', () => { if (!navigator.geolocation) { status.textContent = 'المتصفح لا يدعم تحديد الموقع.'; return; } status.textContent = 'جارٍ طلب موقع الجهاز…'; navigator.geolocation.getCurrentPosition((position) => paintSelection(position.coords.latitude, position.coords.longitude, 'موقع الجهاز الحالي'), () => { status.textContent = 'تعذر الحصول على الموقع. استخدم البحث أو أدخل الإحداثيات يدويًا.'; }, { enableHighAccuracy: true, timeout: 10000 }); });
        mapLayer.querySelector('[data-map-dialog-apply]').addEventListener('click', () => { if (!mapUrl(selected.lat, selected.lon)) { status.textContent = 'اختر موقعًا من نتائج البحث أو استخدم موقع الجهاز أولًا.'; return; } setCoordinates(selected.lat, selected.lon, `تم اعتماد الموقع${selected.label ? `: ${selected.label}` : ''}`); closeMap(); });
        mapLayer.querySelector('[data-map-dialog-cancel]').addEventListener('click', closeMap); searchInput.focus();
      };
      form.querySelector('[data-station-open-map]').addEventListener('click', openMapPicker);
      form.querySelector('[data-station-map-locate]').addEventListener('click', () => { if (!navigator.geolocation) { mapStatus.textContent = 'المتصفح لا يدعم تحديد الموقع.'; return; } mapStatus.textContent = 'جارٍ طلب موقع الجهاز…'; navigator.geolocation.getCurrentPosition((position) => setCoordinates(position.coords.latitude, position.coords.longitude, 'تم استخدام موقع الجهاز.'), () => { mapStatus.textContent = 'تعذر الحصول على الموقع. افتح الخريطة التفاعلية أو أدخل الإحداثيات يدويًا.'; }, { enableHighAccuracy: true, timeout: 10000 }); });
      layer.querySelectorAll('[data-station-cancel]').forEach((button) => button.addEventListener('click', () => core.closeModal()));

      if (station) {
        const isAgent = station.station_type === 'agent';
        const hasPoint = station.latitude !== null && station.latitude !== undefined && station.longitude !== null && station.longitude !== undefined;
        formTitle.textContent = `تعديل محطة: ${station.name_ar}`;
        formNote.textContent = 'حدّث بيانات المحطة أو حالتها، ويمكنك إعادة تحديد الموقع من الخريطة.';
        submitLabel.textContent = 'حفظ التعديل';
        form.querySelector('[name="station_id"]').value = String(station.id);
        form.querySelector('[name="name_ar"]').value = station.name_ar || '';
        form.querySelector('[name="city_id"]').value = String(station.city_id || '');
        typeSelect.value = isAgent ? 'agent' : 'company';
        syncOwners();
        ownerSelect.value = String((isAgent ? station.agent_id : station.company_id) || '');
        form.querySelector('[name="address"]').value = station.address || '';
        latitude.value = hasPoint ? numberValue(station.latitude) : '';
        longitude.value = hasPoint ? numberValue(station.longitude) : '';
        statusSelect.value = Number(station.is_active) === 1 ? 'active' : 'inactive';
      }
      syncCoordinates();
      form.querySelector('[name="name_ar"]').focus();

      form.addEventListener('submit', async (event) => {
        event.preventDefault();
        const submit = form.querySelector('[type="submit"]');
        submit.disabled = true;
        const body = Object.fromEntries(new FormData(form));
        const id = Number(body.station_id || 0);
        delete body.station_id;
        const status = body.status;
        delete body.status;
        try {
          if (id) {
            await core.api(`admin/references/stations/${id}`, { method: 'PUT', body: JSON.stringify(body) });
            if (status) await core.api(`admin/references/stations/${id}/status`, { method: 'PUT', body: JSON.stringify({ status }) });
            core.showToast('تم حفظ تعديل المحطة.', 'success');
          } else {
            const created = await core.api('admin/references/stations', { method: 'POST', body: JSON.stringify(body) });
            if (status === 'inactive' && created?.reference?.id) await core.api(`admin/references/stations/${created.reference.id}/status`, { method: 'PUT', body: JSON.stringify({ status: 'inactive' }) });
            core.showToast('تمت إضافة محطة التشغيل وموقعها.', 'success');
          }
          core.closeModal();
          await refresh();
        } catch (error) { core.showToast(error.message, 'error'); submit.disabled = false; }
      });
    };

    host.querySelector('[data-station-add]').addEventListener('click', () => openStationForm());

    const confirmDelete = (station) => new Promise((resolve) => {
      const layer = core.modal(`<h3>تأكيد حذف المحطة</h3><p>سيُحذف <strong>${esc(station.name_ar)}</strong> نهائيًا. لا يمكن الحذف إذا كانت المحطة مرتبطة بمسارات أو مسارات فرعية؛ في هذه الحالة استخدم «إيقاف» لإخفائها من المسارات الفرعية.</p><div class="station-dialog-actions"><button class="btn btn-danger" type="button" data-station-delete-confirm>حذف نهائي</button><button class="btn btn-outline" type="button" data-station-delete-cancel>إلغاء</button></div>`, 'entity-delete-dialog');
      layer.querySelector('[data-station-delete-cancel]').addEventListener('click', () => { core.closeModal(); resolve(false); });
      layer.querySelector('[data-station-delete-confirm]').addEventListener('click', () => { core.closeModal(); resolve(true); });
    });
  }
  window.BusAdminPages = { ...(window.BusAdminPages || {}), stations: renderStations };
})();
