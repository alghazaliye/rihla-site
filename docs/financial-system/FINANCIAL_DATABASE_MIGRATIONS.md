# سجل ترحيلات النظام المالي

## الحالة

- الترحيل `20261229_24_financial_engine_integrity` — **`TESTED`** على قاعدة اختبار معزولة (`rihla_finance_test`) و**مطبّق ومُتحقَّق منه على `rihla`** في 2026-12-29 بعد نسخة احتياطية كاملة.
- الترحيل `20261229_25_fix_historical_ticket_amounts` — **`TESTED`** معزولًا (13/0) و**مطبّق ومُتحقَّق منه على `rihla`** في 2026-12-29 بعد نسخة احتياطية كاملة.
- النسخ الاحتياطية السابقة للتطبيق: `backup_20261229_pre_mig24.sql` (993269 بايت) و`backup_20261229_000326_pre_mig25.sql` (998316 بايت).

## الترحيل `20261229_24_financial_engine_integrity`

- **الاسم/الإصدار:** `database/migrations/20261229_24_financial_engine_integrity.sql`.
- **الأعمدة/الإجراءات/الفهارس المتأثرة:**
  - `fn_company_exchange_rate`: تُعيد `NULL` عند غياب سعر صرف صالح للعملة الأجنبية (بدل `1.00000000`)، و`1.00000000` لعملة الأساس فقط.
  - `sp_account_post_entry` و`sp_voucher_create`: حراسة `EXCHANGE_RATE_MISSING` تمنع الترحيل بعملة بلا سعر.
  - المشغّلات `trg_bookings_fx_snapshot`, `trg_payments_fx_snapshot`, `trg_vouchers_fx_snapshot`, `trg_expenses_fx_snapshot`: ترفض بـ`SIGNAL SQLSTATE '45000'` عند غياب السعر.
  - فهارس فريدة (محرّسة بعد التحقق من عدم وجود تكرار): `uq_invoices_payment (payment_id)`، `uq_refunds_idempotency (idempotency_key)`.
- **شرط التنفيذ المسبق والنسخة الاحتياطية:** نسخة احتياطية كاملة من `rihla` قبل التطبيق.
- **التطبيق على قاعدة اختبار:** طُبِّق بنجاح على `rihla_finance_test` (النتيجة `MIG24_FINANCIAL_ENGINE_INTEGRITY_OK`).
- **التطبيق على التشغيل:** طُبِّق بنجاح على `rihla` (النتيجة `MIG24_FINANCIAL_ENGINE_INTEGRITY_OK`) بعد نسخة احتياطية كاملة، والدفاتر متوازنة بعده.
- **استعلامات التحقق:**
  - `SELECT fn_company_exchange_rate(4,1), fn_company_exchange_rate(4,4);` → `1.00000000`, `NULL`.
  - `SELECT issue_code, metric, severity FROM v_accounting_integrity;` → كل الفحوص `ok` (BOOKS_BALANCE=0.00، DELETED_BOOKING_OPEN_ENTRIES=0.00، DUPLICATE_ENTRY_KEY=0.00، REVERSAL_MISMATCH=0.00).
  - `SHOW INDEX FROM invoices WHERE Key_name='uq_invoices_payment';` و`refunds` → كلاهما `NON_UNIQUE=0`.
- **التراجع:** `database/migrations/20261229_24_financial_engine_integrity_rollback.sql` (يُزيل الفهرسين ويستعيد النسخ السابقة للدالة/الإجراءات/المشغّلات دون حذف تاريخي).
- **حالة التطبيق:** `TESTED` (معزول + تشغيل).

## الترحيل `20261229_25_fix_historical_ticket_amounts`

- **الاسم/الإصدار:** `database/migrations/20261229_25_fix_historical_ticket_amounts.sql`.
- **النطاق:** إعادة توزيع `tickets.amount` على أي حجز مجموع تذاكره ≠ إجماليه (الدلالة: حصة التذكرة من إجمالي الحجز)، بـ`UPDATE` فقط بلا حذف أي صف.
- **التطبيق على قاعدة اختبار:** `tests/historical_ticket_amount_fix_test.php` على `rihla_test_fixes` (13 نجحت / 0 فشلت): توزيع + تقريب + idempotency + بلا حذف + حجز ضابط.
- **التطبيق على التشغيل:** طُبِّق على `rihla` بعد نسخة احتياطية (`MIG25_FIX_HISTORICAL_TICKET_AMOUNTS_OK`): التذاكر 20–23 من `100000` إلى `50000`، وفرق مجموع تذاكر الحجزين 68/69 = `0.00`.
- **استعلامات التحقق:**
  - `SELECT id, amount FROM tickets WHERE booking_id IN (68,69);` → كلها `50000.00`.
  - لا حجز بمجموع تذاكر مخالف (`HAVING ABS(SUM(amount)-total_amount) > 0.009` → 0 صف).
  - `SELECT COUNT(*) FROM audit_logs WHERE action='data_correction_ticket_amount';` → 4.
- **التراجع:** `database/migrations/20261229_25_fix_historical_ticket_amounts_rollback.sql` (يُعيد القيم من أثر التدقيق + fallback صريح، بلا حذف).
- **حالة التطبيق:** `TESTED` (معزول + تشغيل).

## الواقع المفحوص

- مجلد `database/migrations/` يحتوي ترحيلات تاريخية حتى `20261220_11_fee_penalty_policies.sql`.
- القاعدة الحية تحتوي إجراءات مالية وعروضًا تتوافق جزئيًا مع مرحلة العملات والقيد المزدوج السابقة.
- لا توجد حاليًا بنية موثقة لقاعدة منفصلة لكل شركة أو جدول اتصالات قواعد شركات.
- لا تعتمد على الإنشاء الديناميكي للجداول وقت تشغيل PHP كبديل عن Migration؛ رُصد هذا النمط في `CompanyFinanceService.php` ويحتاج فصلًا تدريجيًا متوافقًا.

## قالب أي Migration مستقبلية

1. الاسم والإصدار.
2. الجداول/الأعمدة/الفهارس/الإجراءات المتأثرة.
3. شرط التنفيذ المسبق والنسخة الاحتياطية.
4. خطوات التطبيق على قاعدة اختبار.
5. استعلامات التحقق.
6. طريقة التراجع دون حذف تاريخي.
7. حالة التطبيق: `NOT_STARTED` أو `IMPLEMENTED` أو `TESTED`.

## أول Migration مقترحة — غير مطبقة

الحالة: `DEFERRED`. الاسم المقترح: `YYYYMMDD_12_company_database_registry.sql`.

- `company_database_registry`: شركة واحدة، نمط الاتصال (`central` أو `external`)، المضيف/المنفذ/اسم القاعدة، اسم المستخدم، كلمة مرور مشفرة بـ`SecretVault`، حالة الاتصال، وآخر فحص.
- `company_database_schema_versions`: الإصدار المطبق لكل Company DB ومجموع تحقق المخطط.
- `company_integration_outbox`: رسائل موقعة قابلة لإعادة المحاولة بمفتاح idempotency، دون تخزين رمز الدخول كنص صريح.

لا تكتب هذه الجداول أو تملؤها على `rihla` قبل قاعدة اختبار ونسخة احتياطية وخطة تراجع معتمدة.
