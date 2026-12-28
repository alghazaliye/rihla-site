# سجل تغييرات مشروع النظام المالي

## الجلسة الحالية (2026-12-29)

| الملف | التغيير | السبب | الأثر | Migration | الخطر |
| --- | --- | --- | --- | --- | --- |
| `database/migrations/20261229_24_financial_engine_integrity.sql` | إصلاح `fn_company_exchange_rate` (NULL بدل 1)، حراسة `EXCHANGE_RATE_MISSING` في `sp_account_post_entry`/`sp_voucher_create` والمشغّلات، وإضافة قيدين فريدين (`uq_invoices_payment`, `uq_refunds_idempotency`) | متطلب `FIN-FX-01` + منع التكرار | يمنع ترحيل قيود بعملة بلا سعر، ويمنع ازدواج الفواتير/الاسترداد | نعم — `20261229_24` (مُطبَّق على `rihla_finance_test` وعلى `rihla` بعد نسخة احتياطية) | متوسط (يغيّر سلوك الرفض) |
| `database/migrations/20261229_24_financial_engine_integrity_rollback.sql` | خطة رجوع للترحيل 24 | بوابة السلامة | إزالة القيدين واستعادة النسخ السابقة | نعم | لا يوجد |
| `tests/financial_engine_integrity_test.php` | اختبار تنفيذي معزول (9 أقسام / 16 تأكيدًا) | إثبات الإصلاحات باختبار حقيقي | 16 نجحت / 0 فشلت على `rihla_finance_test` | لا | لا يوجد |
| `docs/financial-system/FINANCIAL_REQUIREMENTS_AUDIT.md` | إنشاء جدول تدقيق المتطلبات (Deliverable مركزي) | مطلب إلزامي للمهمة | لا يغير التطبيق أو البيانات | لا | لا يوجد |
| `docs/financial-system/FINANCIAL_TEST_LOG.md` | تسجيل نتائج التشغيل التنفيذي | توثيق الأدلة | لا يغير التطبيق أو البيانات | لا | لا يوجد |
| `docs/financial-system/FINANCIAL_OPEN_ISSUES.md` | تحديث حالة `FIN-FX-01` | إصلاح مُثبت على بيئة معزولة | لا يغير التطبيق أو البيانات | لا | لا يوجد |
| `database/migrations/20261229_25_fix_historical_ticket_amounts.sql` | إعادة توزيع `tickets.amount` على الحجوزات غير المتوازنة (`UPDATE` بلا حذف + أثر تدقيقي) | متطلب `FIN-TKT-02` | تصحيح تذاكر الحجوزات 68/69 (20–23 → 50000.00) | نعم — `20261229_25` (مُطبَّق على `rihla_test_fixes` وعلى `rihla` بعد نسخة احتياطية) | منخفض (تحديث قيم فقط، idempotent، بلا حذف) |
| `database/migrations/20261229_25_fix_historical_ticket_amounts_rollback.sql` | خطة رجوع للترحيل 25 | بوابة السلامة | إعادة القيم من `audit_logs.old_values` + fallback صريح | نعم | لا يوجد |
| `tests/historical_ticket_amount_fix_test.php` | اختبار تنفيذي معزول (توزيع + تقريب + idempotency + بلا حذف) | إثبات التصحيح باختبار حقيقي | 13 نجحت / 0 فشلت على `rihla_test_fixes` | لا | لا يوجد |
| `docs/financial-system/{FINANCIAL_REQUIREMENTS_AUDIT,FINANCIAL_OPEN_ISSUES,FINANCIAL_TEST_LOG,FINANCIAL_PROJECT_STATUS,FINANCIAL_DATABASE_MIGRATIONS}.md` + `database/migrations/MIGRATION_LOG.md` | تحديث `FIN-REQ-TKT-02` إلى `TESTED` وتسجيل الترحيل 25 | توثيق نتيجة الإصلاح والتحقق | لا يغير التطبيق أو البيانات | لا | لا يوجد |

## الجلسة السابقة

| الملف | التغيير | السبب | الأثر | Migration | الخطر |
| --- | --- | --- | --- | --- | --- |
| `docs/financial-system/*` | إنشاء وثائق المرحلة الأولى | توثيق إلزامي لاستمرار العمل بين الوكلاء | لا يغير التطبيق أو البيانات | لا | لا يوجد |
| `FINANCIAL_TEST_LOG.md`, `FINANCIAL_OPEN_ISSUES.md` | تسجيل أدلة سعر الصرف والتذاكر والاسترداد ونقل الحجز | نتائج تدقيق حي وقراءة برمجية | لا يغير التطبيق أو البيانات | لا | لا يوجد |
| `FINANCIAL_DATABASE_GUIDE_AR.md` | إضافة خريطة ملكية الجداول وعلاقات النقل | بوابة السلامة قبل أي Company DB | لا يغير التطبيق أو البيانات | لا | لا يوجد |

## قاعدة التحديث

أي تغيير قادم يجب أن يسجل اسم الملف/الجدول، سبب التغيير، أثره، الاختبار الذي أثبته، حالة الـ Migration، وخطة الرجوع.
