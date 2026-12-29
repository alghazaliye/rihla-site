# سجل ترحيل قاعدة بيانات منصة رِحلة (Rihla) — MIGRATION_LOG

> هذا السجل هو مرجع الاستمرارية لأي وكيل/مهندس يعمل على قاعدة `rihla` لاحقًا.
> يوثّق كل مرحلة، الملفات المنفَّذة، حالاتها، نتائج الاختبار، وقرارات التصميم.
> **آخر تحديث:** 2026-12-29.

---

## 0) بيئة العمل

| العنصر | القيمة |
| --- | --- |
| نظام إدارة القاعدة | MariaDB 10.4.28 (InnoDB) |
| المضيف/المنفذ | `127.0.0.1:3307` |
| القاعدة | `rihla` |
| المستخدم | `root` / `738155` |
| الترميز | `utf8mb4_unicode_ci` |
| مشغّل الأحداث | `event_scheduler = ON` |
| عميل mysql | `C:\xampp\mysql\bin\mysql.exe` |
| PHP | `C:\xampp\php\php.exe` |
| الموقع | `http://localhost:8081/rihla-site` (API على `/api/v1`) |
| حجم المخطط (قياس أولي) | 104 جدول · 1274 عمود · 169 FK · 461 فهرس · 116 ملف PHP |

### الملفات المرجعية (Backups)
- نسخة احتياطية كاملة قبل بدء العمل: `database/backups/backup_20261218_223507.sql`.
- نسخة الإجراءات قبل التعديل: `database/migrations/_routines_dump.sql` (109,752 بايت).

### الإحصاء الحالي لكائنات القاعدة (بعد تنفيذ المراحل 1→10)
| النوع | العدد |
| --- | --- |
| Functions | 9 |
| Procedures | 28 |
| Views | 15 |
| Triggers | 9 |
| Events | 3 |

---

## القواعد الذهبية المتّبعة
1. لا كسر للنظام (نسخة احتياطية → اختبار → إمكانية الرجوع).
2. لا حذف بيانات (الحذف منطقي Soft Delete).
3. لا كسر للمفاتيح الأجنبية (FK).
4. لا كسر للإجراءات.
5. لا كسر لكود PHP.
6. لا عمل بدون توثيق.
7. لا تجاوز للأولويات (P0 → P1 → P2 → P3).
8. لا عمل بدون اختبار (SELECT / CALL بعد كل تغيير).

---

## المرحلة 0 — التحضير
- أُخذت نسخة احتياطية كاملة قبل أي تعديل.
- حُفظت نسخة كل الإجراءات/الدوال/المشاهدات/المشغّلات/الأحداث في `_routines_dump.sql` كمرجع Rollback.
- فُحص المخطط عبر `information_schema` وحُدّدت المشاكل وصُنّفت P0/P1/P2.
- المخرجات التوثيقية المرجعية: `DATABASE_AUDIT.md`، `DATA_INTEGRITY_AUDIT.md`، `docs/system-audit/`.

---

## المرحلة 1 — P0 (إصلاحات حرجة)
**الملف:** `20261219_02_p0_fixes.sql` — **الحالة:** ✅ منفّذ ومتحقّق منه.

أبرز الإصلاحات:
1. `1.1` تصحيح `agent_wallets.used_debt = ABS(balance)` للمحافظ ذات الرصيد السالب (المحفظة id=4).
2. `1.1b` حظر الوكلاء الذين تجاوزوا حد الائتمان (`balance < -credit_limit`) → `status='financially_blocked'`.
3. `1.2` إزالة حقل `password` المسرّب من `android_app_error_reports.details_json` عبر `JSON_REMOVE`.
4. باقي إصلاحات P0 (سلامة/تكامل) كما في الملف، وكلها idempotent قدر الإمكان.

---

## المرحلة 2 — P1 (أولوية عالية)
**الملف:** `20261219_03_p1_fixes.sql` — **الحالة:** ✅ منفّذ ومتحقّق منه.

أبرز الإصلاحات:
1. `2.1` إضافة `sp_api_token_touch(p_token_hash)` لتتبّع `api_tokens.last_used_at`
   (يتطلّب استدعاءً من وسيط PHP ليعمل فعليًا).
2. باقي إصلاحات P1 كما في الملف.

---

## المرحلة 3 — P2 (أولوية متوسطة)
**الملف:** `20261219_04_p2_fixes.sql` — **الحالة:** ✅ منفّذ ومتحقّق منه.

نتائج التحقق: FK = 179، فهارس = 474، عناصر الصفحة الرئيسية = 3، قيد `CHECK` لـ JSON مضاف، حذف منطقي مفعّل، 0 سجلات يتيمة.
أبرز الإصلاحات:
1. `3.2a` تنظيف المراجع البنكية اليتيمة في `payments` قبل إضافة FK.
2. `3.2b` إضافة فهارس للأعمدة العشرة المفتقدة للفهرسة (`idx_stations_company`، `idx_payments_bank`، …).
3. باقي إصلاحات P2 كما في الملف.

---

## المرحلة 4 — نقل منطق الأعمال إلى قاعدة البيانات
**الملف الأساسي:** `20261219_01_db_objects.sql` — **الحالة:** ✅ منفّذ.

نُقل منطق وظائف الحجوزات والمالية إلى القاعدة على شكل الكائنات التالية:

- **Functions (7):** `fn_user_is_super_admin`، `fn_user_has_permission`، `fn_user_company_id`، `fn_user_agent_id`، `fn_user_customer_id`، `fn_generate_reference`، `fn_user_can_view_internal_financials`.
- **Views (12):** `v_booking_details`، `v_booking_passengers`، `v_booking_segments`، `v_booking_tickets`، `v_booking_list`، `v_agent_wallet_overview`، `v_company_accounts`، `v_company_transactions`، `v_company_vouchers`، `v_company_expenses`، `v_company_finance_summary`، `v_agent_bookings_commission`.
- **Triggers (4 مبدئية):** `trg_booking_passengers_before_insert`، `trg_passengers_before_update`، `trg_bookings_before_update`، `trg_payments_after_update`.
- **Procedures:** `sp_audit_log`، `sp_notify_user`، `sp_notify_booking_managers`، `sp_booking_expire_pending`، `sp_run_expire_pending_bookings`، `sp_agent_wallet_charge`، `sp_agent_wallet_settle`، `sp_booking_issue_tickets`، `sp_invoice_issue_for_payment`، `sp_account_record_booking_payment`، `sp_booking_create`، `sp_booking_confirm`، `sp_booking_receive_payment`، `sp_booking_close`، `sp_booking_delete`، `sp_booking_update_passengers`، `sp_voucher_create`، `sp_voucher_cancel`، `sp_expense_create`، `sp_company_finance_settings_update`.
- **Events (2):** `ev_expire_pending_bookings`، `ev_trips_close_booking_window`.

### إعادة ربط PHP بالإجراءات (BookingService.php)
أُضيفت دوال مساعدة وأُعيد ربط المسارات بالإجراءات:
- `callProcedure()` (نمط OUT params عبر متغيّرات جلسة `@name` + `nextRowset()`), `failFromProcedure()`, `closeViaProcedure()`, `httpStatusForErrorCode()`, `pdoParamType()`, `safeIdentifier()`.
- `create()` → `sp_booking_create`، `confirm()` → `sp_booking_confirm`، `receivePayment()` → `sp_booking_receive_payment`، `cancel()/reject()` → `sp_booking_close`، `expirePendingBookings()` → `sp_booking_expire_pending`.

### بند 4.4 — الحذف المنطقي (Soft Delete)
- `BookingService::deleteBooking()` أُعيد ربطه بالإجراء `sp_booking_delete` (بدل الحذف النهائي في PHP).
- أُزيلت الدالة اليتيمة `detachBookingFromAgentWallet()` (كانت تُنفّذ حذف الحركات وإعادة الترقيم يدويًا).
- فلترة الحجوزات المحذوفة منطقيًا في:
  - `BookingService::listFor()` → `AND b.status <> 'deleted'`.
  - `BookingService::detailsFor()` → إخفاء `status='deleted'` عن غير مدير النظام.
  - `api/v1/index.php` (قائمة التذاكر) → `AND b.status <> 'deleted'`.

---

## المرحلة 5 — تحسينات الإجراءات (أسبوع 4)
**الملف:** `20261219_05_phase5_improvements.sql` — **الحالة:** ✅ منفّذ ومتحقّق منه (CALL لكل إجراء).

### تعديلات المخطط
- `trip_display_settings.hold_minutes INT NOT NULL DEFAULT 30` (بند 5.4).
- `bookings.deleted_at DATETIME NULL` + `bookings.deleted_by_user_id BIGINT UNSIGNED NULL` (بند 4.4).
- توسيع `bookings.status` enum بإضافة `'deleted'` (دون حذف أي قيمة).
- `CREATE INDEX idx_bookings_deleted ON bookings(deleted_at)`.
- جدول `reference_sequences (prefix CHAR(2) PK, next_value BIGINT UNSIGNED)` مع بذر `BK`/`TK`.

### تحسينات الإجراءات
| البند | الإجراء | التحسين |
| --- | --- | --- |
| 5.3 | `fn_generate_reference` | توليد مرجع **ذرّي آمن ضد التزامن** عبر التسلسل + `LAST_INSERT_ID(...)ON DUPLICATE KEY` بدل `RAND()`. |
| 5.1 | `sp_agent_wallet_charge` | حظر الوكيل تلقائيًا عند هبوط الرصيد دون `minimum_balance` (إن كان `block_at_minimum_balance=1`). |
| 5.2 | `sp_agent_wallet_settle` | إرجاع خطأ صريح `WALLET_NOT_FOUND` بدل الفشل الصامت عند غياب محفظة بعملة الحجز. |
| 5.4 | `sp_booking_create` | قراءة `hold_minutes` من `trip_display_settings` بدل القيمة الثابتة 30. |
| 5.5 | `sp_booking_create` + `sp_booking_update_passengers` | فحص **صريح لـ NULL** في الجنس (`v_gender IS NULL OR v_gender NOT IN ('male','female')`) بدل `NOT IN` الذي يُفلت NULL. |
| 4.4 | `sp_booking_delete` | تحوّل إلى **حذف منطقي**: عكس أثر المحفظة بحركة `refund` (بدل حذف الحركات)، `UPDATE tickets SET status='void'`، ووسم `bookings.status='deleted'` مع `deleted_at`/`deleted_by_user_id`. يرفض المحذوف مسبقًا بـ `ALREADY_DELETED`. |

### نتائج الاختبار (CALL) — المرحلة 5
| الاختبار | الأمر | النتيجة |
| --- | --- | --- |
| وجود الكائنات | `information_schema.ROUTINES` | 6 كائنات موجودة ✅ |
| توليد مرجع ذرّي | `SELECT fn_generate_reference('BK')` ×2 + `('TK')` | `BK-2026-991006` → `BK-2026-991007` → `TK-2026-874398` (تسلسلي بلا تضارب) ✅ |
| الحذف المنطقي + العكس | `CALL sp_booking_delete(82,1,@e)` داخل معاملة ثم `ROLLBACK` | الحجز→`deleted`، التذكرة→`void`، حركة `refund` أُضيفت، المحفظة عادت 10000→60000، `ROLLBACK` أعاد كل شيء ✅ |
| فحص الجنس NULL | `CALL sp_booking_create(...gender=null...)` داخل معاملة | `VALIDATION_ERROR` (لم يُنشأ حجز) ✅ |
| hold_minutes | ضبط `hold_minutes=45` ثم `CALL sp_booking_create` | `held_until = NOW()+45دقيقة` ✅ |
| WALLET_NOT_FOUND | `CALL sp_agent_wallet_settle` على حجز بلا محفظة للعملة | `WALLET_NOT_FOUND` صريح، `applied=0` ✅ |
| حظر 5.1 | `CALL sp_agent_wallet_charge` بوكيل `block_at_minimum_balance=1` | `status='financially_blocked'` ✅ |
| حذف المنطقي مرة ثانية | `sp_booking_delete` على حجز محذوف | `ALREADY_DELETED` (منطقيًا) ✅ |
| Rollback نظيف | فحص السجلات بعد `ROLLBACK` | 0 تسرّب بيانات ✅ |

---

## المرحلة 6 — النظام المحاسبي المتكامل (القيد المزدوج + العكس)
**الملف:** `20261219_06_accounting_completion.sql` — **الحالة:** ✅ منفّذ ومتحقّق منه (اختبار CALL داخل معاملة + ROLLBACK).
**النسخة الاحتياطية قبل التنفيذ:** `database/backups/backup_20261218_231814.sql`.

### الهدف
تحويل المسارات المالية الجديدة من «قيد أحادي الطرف» إلى **قيد مزدوج متوازن** (مدين/دائن) مع محرّك عكس موحّد،
دون المساس بالقيود التاريخية (لتفادي كسر التقارير). المرجع: `docs/system-audit/ACCOUNTING_FINANCIAL_AUDIT.md` (FIN-01..FIN-16).

### تعديلات المخطط
- `expenses`: إضافة `account_id BIGINT UNSIGNED NULL`، `status ENUM('posted','reversed') DEFAULT 'posted'`، `posted_at`، `reversed_at`، والفهرس/القيد `fk_expenses_account` (يُضاف مرة واحدة عبر `information_schema` + `PREPARE`).
- `account_transactions`: إضافة `entry_key VARCHAR(191) NULL` + `UNIQUE (uq_acc_tx_entry_key)` لمنع الترحيل المزدوج (idempotency)، و`is_reversal TINYINT(1)`، `reversal_of_id BIGINT UNSIGNED NULL`، `reversed_at`، وفهارس `idx_acc_tx_reversed`، `idx_acc_tx_ref_reverse`.

### الكائنات الجديدة
| النوع | الاسم | الوظيفة |
| --- | --- | --- |
| Function | `fn_account_ensure(company, currency, code, name_ar, type)` | تُرجع/تُنشئ حسابًا بالرمز داخل (شركة, عملة) وتُرجع معرّفه. |
| Procedure | `sp_account_post_entry(...)` | الترحيل الموحّد بقيد مزدوج (سطر مدين + سطر دائن + تحديث الرصيدين)، يمنع التكرار عبر `entry_key` (`DUPLICATE_ENTRY`)، ويُرجع `p_debit_tx_id`/`p_credit_tx_id`. |
| Procedure | `sp_account_reverse_transaction(tx_id, actor, reason)` | عكس قيد واحد (تبديل مدين/دائن + عكس الرصيد + وسم `reversed_at`)، يرفض العكس المزدوج (`ALREADY_REVERSED`) وعكس قيد عكسي. |
| Procedure | `sp_account_reverse_booking(booking_id, actor, reason)` | حلقة تعكس كل قيود الحجز غير المعكوسة. |
| Procedure | `sp_account_reverse_by_reference(type, id, actor, reason)` | عكس قيود مرجع عام (مثل المصروف). |
| Procedure | `sp_expense_create(...)` | **معدّل:** توقيع جديد يضيف `IN p_account_id`، ويُرحّل المصروف `status='posted'` بقيد مزدوج (مصروف مدين / نقدية أو الحساب المختار دائن). |
| Procedure | `sp_expense_reverse(expense_id, actor, reason)` | يعكس قيود المصروف عبر `sp_account_reverse_by_reference('expense',…)` ووسم `status='reversed'`. |
| View | `v_trial_balance` | ميزان المراجعة لكل حساب (مدين/دائن/صافي/الرصيد). |
| View | `v_accounting_integrity` | فحص 4 بنود: `BOOKS_BALANCE`، `DELETED_BOOKING_OPEN_ENTRIES`، `DUPLICATE_ENTRY_KEY`، `REVERSAL_MISMATCH`. |

### إعادة ربط PHP
- **`includes/BookingService.php`:** `deleteBooking()` و`closeViaProcedure()` (cancel/reject) يستدعيان `sp_account_reverse_booking` لعكس أثر الحجز على دفتر الحسابات (FIN-05/FIN-12). **تنظيف:** حُذفت الدالتان الميتتان `recordCompanyPayment()` و`chargeAgentWallet()` (بلا أي مُستدعٍ).
- **`includes/CompanyFinanceService.php`:** `createExpense()` تُنفّذ عبر `sp_expense_create` داخل معاملة؛ دوال جديدة: `cancelExpense()`، `trialBalance()`، `integrity()`، ومساعدتا `callProcedure()`/`failFromProcedure()`.
- **`api/v1/index.php`:** نقاط جديدة: `POST admin/company-finance/expenses/{id}/cancel`، `GET admin/company-finance/trial-balance`، `GET admin/company-finance/integrity`.

### الواجهة الجديدة (الصفحة المحاسبية)
- `admin/accounting.php` + تسجيل `accounting` في `admin/_layout.php::adminPages()`.
- `assets/js/app.js`: `dashboardAccounting()` تعرض ميزان المراجعة وإجمالياته ومؤشر التوازن وجدول سلامة القيود؛ وأُضيف إلغاء المصروف واختيار حساب الدفع إلى واجهة المصروفات.

### نتائج الاختبار — المرحلة 6 (داخل معاملة ثم ROLLBACK)
| الاختبار | الأمر | النتيجة |
| --- | --- | --- |
| وجود الكائنات | `information_schema.ROUTINES` + `VIEWS` | fn_account_ensure + 5 إجراءات + viewان موجودة ✅ |
| الترحيل المزدوج | `CALL sp_account_post_entry(...)` | سطرا مدين/دائن صحيحان، الرصيدان صحيحان، `entry_key` صحيح ✅ |
| منع التكرار | `CALL sp_account_post_entry` بنفس المفتاح | `DUPLICATE_ENTRY` (لم يُضاعف) ✅ |
| عكس قيد | `CALL sp_account_reverse_transaction` | قيد مقابل أُنشئ، الأصل مُوسم، الرصيد عاد لأصله ✅ |
| عكس حجز | `CALL sp_account_reverse_booking(35)` | `reversed_count=1` ✅ |
| مصروف بقيد مزدوج | `CALL sp_expense_create(account_id=NULL)` ثم `sp_expense_reverse` | مصروف مدين/نقدية دائن، ثم `status='reversed'` والرصيد عاد ✅ |
| سلامة القيود | `SELECT * FROM v_accounting_integrity` / `v_trial_balance` | يعملان ✅ |
| Rollback نظيف | فحص الأساس بعد `ROLLBACK` | tx=4، expenses=0، balance=80000 (الأساس دون تغيير) ✅ |
| فحص الصياغة | `php -l` على BookingService/CompanyFinanceService/api | بلا أخطاء ✅ |

---

## المرحلة 7 — تسوية القيود التاريخية أحادية الطرف (تسوية افتتاحية)
**الملف:** `20261219_07_legacy_settlement.sql` — **الحالة:** ✅ منفّذ ومتحقّق منه.
**النسخة الاحتياطية قبل التنفيذ:** `database/backups/pre_settlement_20261218_233136.sql` (الجداول `accounts` + `account_transactions` + `expenses`).

### الهدف
إغلاق فجوة التوازن التاريخية (فرق 80000) عبر **تسوية افتتاحية** على حساب معلّق، **دون المساس بأي رصيد أو سجل تاريخي قائم** (القاعدة الذهبية 2). هذا هو «الخيار 2» المعتمد بموافقة المستخدم.

### المعالجة
- إجراء جديد `sp_legacy_settlement_apply()`:
  - يحسب لكل (شركة/عملة) صافي غير متوازن `SUM(debit_amount - credit_amount)` من `account_transactions`.
  - يُنشئ/يضمن حساب `suspense_clearing` («حساب تسوية معلّق (قيود تاريخية)»، النوع `equity`) عبر `fn_account_ensure`.
  - يُضيف **سطرًا واحدًا موازنًا**: دائن بمقدار الفرق إن كان موجبًا (وإلا مدين)، مع تحديث رصيد الحساب المعلّق.
  - **idempotent** عبر `entry_key = legacy_settlement:C<company>:Y<currency>` (إعادة التشغيل لا تُكرّر التسوية).
  - **قابل للعكس** عبر `sp_account_reverse_transaction` (لا حذف بيانات).

### النتيجة
| الحساب | النوع | الرصيد | مدين | دائن |
| --- | --- | --- | --- | --- |
| `customer_collections` | asset | 80000.00 | 80000.00 | 0.00 (لم يُمسّ) |
| `suspense_clearing` | equity | -80000.00 | 0.00 | 80000.00 (سطر التسوية) |
| `cash` / `operating_expenses` | — | 0.00 | 0.00 | 0.00 |

ميزان المراجعة: `total_debit = 80000 = total_credit` → **متوازن**. فحص السلامة: كل البنود `ok`.

### نتائج الاختبار — المرحلة 7
| الاختبار | الأمر | النتيجة |
| --- | --- | --- |
| التطبيق | تنفيذ ملف المرحلة 7 | `BOOKS_BALANCE = 0.00 (ok)` ✅ |
| ميزان المراجعة | `CompanyFinanceService::trialBalance(actor,1)` | `difference=0`، `balanced=true` ✅ |
| سلامة القيود | `SELECT * FROM v_accounting_integrity` | البنود الأربعة `ok` ✅ |
| عدم المساس بالتاريخي | فحص `customer_collections` | الرصيد 80000 كما هو، والسجلات الأربعة دون تغيير ✅ |
| idempotency | إعادة تشغيل الملف | لم يُضف سطر تسوية مكرر ✅ |
| دورة مصروف (انحدار) | create → cancel عبر طبقة PHP | `net_zero=YES`، `status=reversed` ✅ |

> **ملاحظة:** لا يزال الإجراء `sp_legacy_settlement_apply` موجودًا لإعادة التنطبيق الآمن عند الحاجة، ولا يُنفَّذ تلقائيًا إلا بتنفيذ ملف المرحلة 7.

---

## المرحلة 8 — إصلاح تحقق بيانات المسافر في `sp_booking_create`
**الملف:** `20261219_08_booking_create_passenger_fix.sql` — **الحالة:** ✅ منفّذ ومتحقّق منه.

### المشكلة (بلاغ المستخدم)
عند إكمال بيانات المسافر في صفحة اختيار المقاعد `choose-seats/70/2` والضغط على «حفظ»، يظهر:
«تعذر إتمام العملية. بيانات المسافر (الهاتف/الجواز/الميلاد/الإصدار) مطلوبة لكل مسافر» رغم تعبئة كل الحقول الظاهرة.

### السبب الجذري
- إجراء `sp_booking_create` كان يشترط `v_birth_place` و`v_issue_place` (مكان الميلاد ومكان إصدار الجواز) إضافةً إلى الهاتف/الجواز/الميلاد/الإصدار.
- لكن الحقل `passport_issue_place` في `passenger_field_definitions` **معطّل** (`is_active=0`) → يُسقَط من تعريفات `PassengerFieldService::publicDefinitions()` → لا يُبنى له حقل في النموذج → لا يُرسل في `passengers` JSON → يصل `NULL` للإجراء → يفشل التحقق رغم تعبئة المستخدم لكل الحقول المعروضة.
- كما أن العمودين `passengers.birth_place` و`passengers.passport_issue_place` من نوع `NOT NULL` بلا قيمة افتراضية.

### الإصلاح
- قصر الإلزام في `sp_booking_create` على الحقول المعلنة فعليًا في رسالة الخطأ: `phone_code`، `phone`، `passport_number`، `birth_date`، `passport_issue_date` (إزالة `v_birth_place IS NULL` و`v_issue_place IS NULL` من الشرط).
- عند التخزين، استخدام `IFNULL(v_birth_place, '')` و`IFNULL(v_issue_place, '')` احترامًا لقيود `NOT NULL` بدل رفض الحجز.
- لم يُغيَّر مخطط `passengers`، ولم تُفعَّل أي حقول معطّلة (احترامًا لإعدادات الإدارة).

### نتائج الاختبار — المرحلة 8
| الاختبار | الأمر | النتيجة |
| --- | --- | --- |
| تحديث الإجراء في القاعدة | `information_schema.ROUTINES.ROUTINE_DEFINITION` | يحتوي `IFNULL(v_birth_place` وخالٍ من `OR v_issue_place IS NULL` ✅ |
| تطبيق الملف | `source 20261219_08_...sql` | بلا أخطاء (exit 0) ✅ |
| ملاءمة الإعدادات | `passenger_field_definitions` | الإجراء صار مطابقًا لحالة تفعيل الحقول ✅ |

---

## المرحلة 9 (البرومبت الجديد) — تقرير التحقق الفعلي (Phase 0)
**التاريخ:** 2026-12-19 · **الحالة:** ✅ تحقق فقط — لا إصلاح بعد (بانتظار موافقة المالك).
**النسخة الاحتياطية:** `database/backups/backup_android_20261219_001518.sql` (871,812 بايت، `--routines --triggers --events`).

> ⚠️ **مهم:** تحققنا من القاعدة الحيّة مباشرةً (لا من ملف مقطوع). النتيجة: عدة بنود ادّعى البرومبت أنها «مفقودة/حرجة» هي **منفّذة فعلاً** من المراحل 1→8 السابقة. الجدول التالي يقابل ادّعاء البرومبت بالحالة الفعلية.

### 9.1) مقابلة الادّعاء بالواقع

| # | البند | ادّعاء البرومبت | الحالة الفعلية (فحص حيّ) | التصنيف |
| --- | --- | --- | --- | --- |
| 1 | `START TRANSACTION` في الإجراءات | غير منفّذ (P0) | **0 إجراء** يحتوي `START TRANSACTION` | 🔴 PENDING |
| 2 | `sp_booking_receive_payment` | single-entry (P0) | فعلاً `SINGLE_ENTRY` (يستدعي `sp_account_record_booking_payment`) | 🔴 PENDING |
| 3 | فهرس `api_tokens.token_hash` | مفقود (P0) | **موجود**: فهرس `UNIQUE` باسم `token_hash` (Non_unique=0) | ✅ DONE |
| 4 | `api_url_*` | فارغة (P0) | `development=http://10.0.2.2:8081/rihla-site/api/v1`؛ `staging`/`production` فارغة | 🟡 PARTIAL |
| 5 | `agents.block_at_minimum_balance` (id=3) | 0 (P1) | **0 فعلاً** (`status=financially_blocked`) | 🔴 PENDING |
| 6 | `error_reports.message` مشفّرة | (P1) | محفوظة كـ `3F3F…` = `?????? …` (حروف `?` فعلية) → **النص الأصلي تالف نهائيًا** | 🟠 لا تُستَرد |
| 7 | `trusted_api_hosts='[]'` | فارغ (P1) | **`["10.0.2.2:8081"]`** | ✅ DONE |
| 8 | `home_elements` فارغ | فارغ (P1) | **3 عناصر** | ✅ DONE |
| 9 | `otp_registration_payloads.expires_at` | مفقود (P1) | **العمود غير موجود** (الجدول موجود: `challenge_id` PK, `city_id`, `created_at`) | 🔴 PENDING |
| 10 | `api_tokens.last_used_at` | NULL (P1) | 5 رموز NULL، ورمز واحد محدّث (id=16) | ⚪ يحتاج PHP |
| 11 | `device_model`/`os_version`/`error_code` | فارغة | فارغة | ⚪ يحتاج Android |
| 12 | 10 FK (DB-02) | مفقودة (P2) | **العشرة كلها موجودة** + فهارس مصاحبة + **0 سجل يتيم** | ✅ DONE |
| 13 | `cities.translations_json` | LONGTEXT لا JSON (P2) | **`longtext`** فعلاً | 🔴 PENDING |
| 14 | `error_report` review | غير مُراجَع (P2) | `status='new'`، `reviewed_by`/`reviewed_at` = NULL | 🔴 PENDING |
| 15 | `audit_logs` مفقودة | (P2) | لا يمكن إصلاحها (بيانات غير موجودة) | ⚪ N/A |
| 16 | `logo_path`/`splash_*` | NULL (P2) | الثلاثة NULL | 🟡 يحتاج رفع صور |
| 17 | 4 أقسام مخفية | (P2) | كلها `is_visible=1`؛ `show_on_home=0 AND show_in_nav=0` لـ `tickets`، `saved_passengers`، `support`، `about` | 🟡 قرار المالك |
| 18 | `suspense_clearing` سالب | -80,000 | موجود: `id=6`، `account_type=equity`، `-80000.00` | 🟡 قرار المالك |

### 9.2) ما تبقّى فعلاً (الفجوة الحقيقية)
- **P0:** ~~(1) إضافة `START TRANSACTION`/`COMMIT`/`ROLLBACK` للإجراءات~~ → ✅ **عُولجت في المرحلة 13** (التصميم A: حراسة الإجراءات المستقلة الستّة فقط)، (2) تحويل `sp_booking_receive_payment` إلى قيد مزدوج، (4) تعبئة `api_url_staging`/`api_url_production` (**يحتاج قرار المالك — لا تخترع URLs**).
- **P1:** (5) `block_at_minimum_balance=1` للوكيل 3، (9) `expires_at` لجدول OTP، (6) استبدال رسالة الخطأ التالفة بنص بديل (النص الأصلي لا يُستَرد).
- **P2:** (13) `cities.translations_json` → `JSON`، (14) مراجعة تقرير الخطأ، (17) قرار الأقسام الأربعة، (18) نوع حساب `suspense_clearing`.

### 9.3) بنود تحتاج قرار المالك (لن تُنفَّذ دون موافقة)
1. **`api_url_staging` / `api_url_production`:** القيم الحقيقية؟ (الحالي: `development` مضبوط على محاكي Android `10.0.2.2:8081`).
2. **`suspense_clearing`:** تحويله من `equity` إلى `liability`؟ (الرصيد -80000 سطر تسوية تاريخية — المرحلة 7).
3. **الأقسام الأربعة** (`tickets`, `saved_passengers`, `support`, `about`): إظهار أيٌّ منها في `show_on_home`/`show_in_nav`؟
4. **`logo_path`/`splash_*`:** لن تُعبّأ قبل رفع الصور فعليًا.
5. **`message` التالفة:** الموافقة على استبدالها بنص بديل عام (لا يمكن استعادة النص الأصلي).

> ✋ **لا تبدأ المرحلة 1 حتى يُعتمد هذا التقرير.** بعد الاعتماد: P0 → P1 → P2، مع ملف لكل مرحلة (`migration_android_p0.sql` …).

---

## المرحلة 10 — تعدد العملات (YER/SAR) + إكمال القيد المزدوج
**الملف:** `20261219_10_multi_currency.sql` — **الحالة:** ✅ منفّذ ومتحقّق منه (اختبار CALL داخل معاملة ثم ROLLBACK).
**المرجع:** `docs/system-audit/ACCOUNTING_FINANCIAL_AUDIT.md` (FIN-01, FIN-06, FIN-08, FIN-13).

### الهدف
تشغيل النظام بعملتين (الريال اليمني `YER` والريال السعودي `SAR`) مع **تثبيت التقارير التاريخية** عبر لقطة سعر صرف
(snapshot) عند كل عملية، وإكمال تحويل مسارات الدفعات والسندات المتبقّية من «أحادي الطرف» إلى **قيد مزدوج**.

### قرارات التصميم المعتمدة (بموافقة المالك)
| القرار | المعتمد |
| --- | --- |
| نطاق العملة | عملة أساسية لكل شركة (`companies.base_currency_id`) |
| حفظ السعر | **لقطة (snapshot)** تُخزَّن مع كل عملية ولا تتغير لاحقًا |
| مصدر السعر | سعر الشركة `company_currencies.exchange_rate` + سجل التغييرات `company_exchange_rate_logs` |
| سلوك الغياب | `fn_company_exchange_rate` تُعيد `1` عند غياب سعر (سلوك آمن لا يكسر النظام) |

### تعديلات المخطط (idempotent — `ADD COLUMN IF NOT EXISTS`)
| الجدول | الأعمدة المضافة |
| --- | --- |
| `bookings` | `base_amount DECIMAL(18,2)` (بجانب `exchange_rate_used` القائم) |
| `payments` | `exchange_rate DECIMAL(18,8)`، `base_amount` |
| `account_transactions` | `currency_id`، `exchange_rate`، `base_amount` + فهرس `idx_acc_tx_currency` |
| `vouchers` | `exchange_rate`، `base_amount` |
| `expenses` | `exchange_rate`، `base_amount` |

- قيد فريد `uq_company_currency` على `company_currencies(company_id, currency_id)` (يُضاف مرة واحدة عبر `information_schema` + `PREPARE`).
- بذر `company_currencies` لكل شركة بعملتها الأساسية (سعر = 1) — لا يمسّ أي صف قائم.

### الكائنات الجديدة/المعدّلة
| النوع | الاسم | التغيير |
| --- | --- | --- |
| Function | `fn_company_exchange_rate(company, currency)` | تُرجع سعر عملة مقابل عملة الشركة الأساسية (1 عند التطابق/الغياب). |
| Procedure | `sp_account_post_entry(...)` | **معدّل بنفس التوقيع:** يحسب `v_rate`/`v_base` ويحقنهما مع `currency_id` في السطرين. |
| Procedure | `sp_account_record_booking_payment(...)` | **محوّل من أحادي إلى مزدوج بنفس التوقيع:** مدين `customer_collections` / دائن `service_revenue` (FIN-01). |
| Procedure | `sp_voucher_create(...)` | **قيد مزدوج بنفس التوقيع (FIN-13):** سند قبض (مدين حساب الدفع / دائن حساب الطرف)، سند صرف (العكس)، مع `exchange_rate`/`base_amount`. |
| Procedure | `sp_voucher_cancel(...)` | إلغاء بعكس القيود عبر `sp_account_reverse_by_reference('voucher',…)` بدل التعديل اليدوي. |
| Procedure | `sp_account_reverse_transaction(...)` | **معدّل بنفس التوقيع:** القيود العكسية ترث `currency_id`/`exchange_rate`/`base_amount` من القيد الأصلي (منع `NULL` في تقارير الأساس). |
| Trigger (4) | `trg_bookings_fx_snapshot`، `trg_payments_fx_snapshot`، `trg_vouchers_fx_snapshot`، `trg_expenses_fx_snapshot` | `BEFORE INSERT`: تعبئة لقطة السعر ومبلغ الأساس آليًا إن كانت فارغة. |
| View | `v_company_books_base` | إجماليات المدين/الدائن محوّلة إلى **عملة الشركة الأساسية** (موحّدة عبر العملات). |

### تعبئة بأثر رجعي (backfill — idempotent، للأعمدة الفارغة فقط)
- `bookings.exchange_rate_used`/`base_amount`، `payments.exchange_rate`/`base_amount`.
- `account_transactions`: تعبئة `currency_id` (من الحساب) و`exchange_rate` و`base_amount` لكل القيود التاريخية.
- القيود العكسية القائمة: ترث اللقطة من القيد الأصلي عبر `reversal_of_id`.

### إعادة ربط PHP (`includes/CompanyFinanceService.php`)
- `createVoucher()` → تستدعي `sp_voucher_create` (قيد مزدوج + لقطة) بدل الإدراج المباشر + `postVoucherToAccount`.
- `cancelVoucher()` → تستدعي `sp_voucher_cancel` (عكس بقيد مقابل + وسم `cancelled`).
- **حُذفت الدالة الميتة `postVoucherToAccount()`** (لم يبقَ لها مُستدعٍ).
- `transactions()` → يعرض الآن `exchange_rate`/`base_amount` ويربط العملة عبر `COALESCE(tx.currency_id, a.currency_id)`.

### نتائج الاختبار — المرحلة 10 (داخل معاملة ثم ROLLBACK)
| الاختبار | الأمر | النتيجة |
| --- | --- | --- |
| تطبيق الملف | `source 20261219_10_multi_currency.sql` | `MIG10_OK` (exit 0) ✅ |
| وجود الكائنات | `information_schema` | `fn_company_exchange_rate` + الإجراءات + 4 مشغّلات + `v_company_books_base` ✅ |
| سعر العملة | `SELECT fn_company_exchange_rate(1,4)` (SAR بسعر 530) | `530.00000000` ✅ |
| سند بعملة أجنبية | `CALL sp_voucher_create(...,currency=4,amount=100...)` | سطران متوازنان، `exchange_rate=530`، `base_amount=53000`، `entry_key` صحيح ✅ |
| إلغاء السند | `CALL sp_voucher_cancel` | قيدان عكسيان **بلقطة عملة كاملة**، `status=cancelled` ✅ |
| دفعة حجز | `CALL sp_account_record_booking_payment(61,19,1)` | مدين/دائن متوازنان مع لقطة العملة ✅ |
| مصروف | `sp_expense_create` ثم `sp_expense_reverse` | قيد مزدوج، ثم `status=reversed` ✅ |
| سلامة القيود | `SELECT * FROM v_accounting_integrity` | البنود الأربعة `ok` ✅ |
| اكتمال اللقطة | `COUNT(*) WHERE currency_id IS NULL OR exchange_rate IS NULL OR base_amount IS NULL` | `0` ✅ |
| توازن الأساس | `SELECT * FROM v_company_books_base` | `base_debit = base_credit` ✅ |
| Rollback نظيف | فحص الأساس بعد `ROLLBACK` | `vouchers=0`، الأرصدة دون تغيير ✅ |
| فحص الصياغة | `php -l includes/CompanyFinanceService.php` | بلا أخطاء ✅ |

### إحصاء كائنات القاعدة (بعد المرحلة 10)
| النوع | العدد |
| --- | --- |
| Functions | 9 |
| Procedures | 28 |
| Views | 15 |
| Triggers | 9 |
| Events | 3 |

> **ملاحظة بيانات (تحتاج قرار المالك):** يوجد صفان للريال السعودي في `currencies` (`id=3 code=SER` و`id=4 code=SAR`).
> لم يُحذف أيٌّ منهما (القاعدة الذهبية 2)؛ يُنصح بتوحيدهما إلى عملة واحدة (`SAR`) لاحقًا بعد اعتماد المالك.

---

## المرحلة 11 — رقم حساب الوكيل التلقائي (شجرة الحسابات)

### الهدف
لكل وكيل رقم حساب من **6 أرقام** يُولَّد تلقائيًا ويُربط بشجرة الحسابات (`accounts` — ذمم الوكلاء)،
ويُعرض في الواجهة فقط دون أن يكون حقلًا في نموذج الإضافة/التعديل.

### تعديلات المخطط (idempotent — عبر `Database::ensureColumn`)
| الجدول | العمود | التعريف | الغرض |
| --- | --- | --- | --- |
| `agents` | `account_id` | `BIGINT UNSIGNED NULL AFTER agent_code` | ربط الوكيل بحسابه في شجرة الحسابات |

- يُطبَّق تلقائيًا عند تحميل `AdminService` (دالة `ensureAgentAccountColumn()` في `includes/AdminService.php`).
- لا يوجد مفتاح خارجي صريح على `agents.account_id` (يتيح للوكيل نظامي بلا شركة أن يبقى `NULL`).

### توليد الرقم
- `generateAgentAccountCode()`: `random_int(100000, 999999)` مع فحص التكرار ضمن نطاق
  `(company_id, currency_id)` احترامًا للمفتاح الفريد `uq_accounts_company_code_currency`،
  ثم fallback بـ `MAX(CAST(account_code AS UNSIGNED))+1`.
- `createAgentAccount()`: يُدرج صفًّا في `accounts` (`account_type='asset'`, `name_ar='ذمم الوكيل — <الاسم>'`)
  ثم يربطه بـ `agents.account_id`. **يتخطى التوليد ويعيد `null`** إن كانت الشركة/العملة غير صالحة
  (حماية لوكيل النظام بلا شركة من إدراج `company_id = 0`).

### تعبئة بأثر رجعي (backfill — idempotent)
- `backfillAgentAccounts()` تُشغَّل عند تحميل الخدمة، وتُنشئ حسابات لكل وكيل `account_id IS NULL`.
- النتيجة الفعلية بعد التنفيذ:
  | agent_id | agent_code | company_id | account_id | account_code |
  | --- | --- | --- | --- | --- |
  | 3 | 7381558611 | 1 | 15 | 820577 |
  | 5 | 9000000099 | 2 | 16 | 521954 |

### الواجهة
- استعلام `AdminService::people()` يُرجع `agent_account_number` عبر
  `(SELECT ac.account_code FROM accounts ac WHERE ac.id = a.account_id)`.
- يُعرض في بطاقة الوكيل (`agentCardGrid`) فقط، ولا يظهر في نموذج الإضافة/التعديل.

---

## المرحلة 12 — نظام سياسات الغرامات المالية (الشرائح الزمنية + عدم الحضور + الاسترداد)

**الملف:** `20261220_11_fee_penalty_policies.sql` — **الحالة:** ✅ منفّذ ومتحقَّق منه على القاعدة الحيّة.

### الهدف
توسيع سياسات الرسوم القائمة لتشمل: الشرائح الزمنية المتعددة، رسوم الإلغاء/التعديل/تغيير المسار/التأجيل،
رسوم عدم الحضور (No Show)، الاسترداد، الفصل بين «الغرامة المحسوبة» و«الغرامة المعتمدة» مع سبب التعديل،
وسجل الغرامات — مع احتساب الغرامة على الخادم فقط وحفظ لقطة السياسة وقت الطلب.

### تعديلات المخطط (إضافية بحتة · Idempotent)
| العنصر | التعريف | الغرض |
| --- | --- | --- |
| `platform_fee_policy` | 31 عمودًا جديدًا (عام/إلغاء/تعديل/تغيير مسار/عدم حضور/استرداد) | السياسة العامة للمنصة |
| `company_fee_policies` | نفس الحقول (بدون `id`) | سياسة كل شركة مستقلة |
| `fee_policy_tiers` (جديد) | `scope, company_id, request_type, position, hours_from, hours_to, calc_method, fee_percent, fee_fixed, is_free, is_active` + FK `fk_fee_tier_company` | الشرائح الزمنية (`hours_from` شامل `>=` / `hours_to` غير شامل `<`) |
| `booking_requests` | +10 أعمدة: `computed_penalty_amount, approved_penalty_amount, penalty_adjustment_reason, penalty_adjusted_by_user_id, penalty_adjusted_at, applied_tier_id, applied_tier_label, remaining_hours, commission_due_amount, no_show` | فصل المحسوب عن المعتمد + الشريحة المطبقة |
| `booking_requests.request_type` | توسيع الـ enum بـ `refund, no_show` | أنواع طلبات جديدة |
| `permissions` | `adjust_approved_penalty, view_penalties_log, request_refund` (+ منح الأدوار) | صلاحيات النظام الجديد |

### نتائج التحقق الفعلي (على قاعدة `rihla`)
- `fee_policy_tiers` موجود، و`booking_requests` يحوي الأعمدة العشرة المطلوبة.
- صلاحيات `adjust_approved_penalty / view_penalties_log / request_refund` موجودة في `permissions`.

### الطبقة البرمجية
- `includes/BookingRequestService.php`: `policy()` (أولوية شركة ← عامة)، `saveCompanyPolicy()` / `savePlatformPolicy()`،
  `saveTiers()` (تحقّق منع التداخل/الفجوات: تبدأ من 0 وتغطّي متّصلة وآخرها مفتوحة)، `previewFees()`.
- `api/v1/index.php`: `GET fee-policy` · `PUT company/fee-policy` (`manage_fee_policies`) · `PUT platform/fee-policy` (`manage_platform_policies`).
- الواجهة: `dashboardFeePolicy(host)` في `assets/js/app.js`.

### إصلاح ربط الواجهة (كان بند «سياسات الغرامات» لا يفتح شاشة)
كان المعرّف `fee_policy` موجودًا في الشريط الجانبي و`permissionMap` و`dashboardPageMeta`، لكنه غائب عن
`adminPages()` و`pageMap`، ولا صفحة مستقلة له — فأُصلح بـ:
1. إضافة `fee_policy` إلى `adminPages()` في `admin/_layout.php`.
2. إنشاء الصفحة الرقيقة `admin/financial-penalty-policies.php`.
3. إضافة `fee_policy:'financial-penalty-policies.php'` إلى `pageMap` في `assets/js/app.js`.
4. رفع إصدار `app.js?v=20261220-03` في `_layout.php` و`agent.php` و`customer.php` (Cache Busting).

---

## المرحلة 13 — حراسة المعاملات للإجراءات المستقلة (P0 / التصميم A)
**الملف:** `20261222_12_procedure_tx_guard.sql` — **الحالة:** ✅ منفّذ ومتحقّق منه على القاعدة الحيّة.
**النسخة الاحتياطية قبل التنفيذ (Rollback):** `database/backups/routines_pre_tx_guard_20261222.sql` (109,431 بايت — كل الإجراءات/الدوال/المشغّلات/الأحداث).

### المشكلة (P0 — البند 1 في القسم 9.2)
كان **0 إجراء** يحتوي `START TRANSACTION`، أي أن كل إجراء يعمل في وضع `AUTOCOMMIT` — في حال فشل منتصف العملية تبقى الكتابة الجزئية قائمة (كسر ذرّية البيانات).

### القرار التصميمي المعتمد (بموافقة المالك)
> **التصميم A — ملكية المعاملة بيد المستدعي (PHP).** مَن يبدأ المعاملة هو مَن يملكها.
- **الإجراءات المُستدعاة من PHP** داخل `Database::transaction(...)` **لا تُلمَس** (PHP هو مالك المعاملة)، وإضافة `START TRANSACTION` داخلها يُسبّب **تثبيتًا ضمنيًا (implicit commit)** يكسر الذرّية — وهذا كان الخطر الأكبر لو طُبّقت الحراسة على كافّة الإجراءات.
- **الإجراءات المتداخلة** (تُستدعى من إجراء آخر) **لا تُلمَس**.
- تُضاف الحراسة **فقط** للإجراءات التي تُنفَّذ **بلا معاملة قائمة** (مجدولة بالأحداث أو يتيمة/يدوية).

### نطاق الحراسة (6 إجراءات فقط من أصل 28)
| الإجراء | طريقة التنفيذ | المستدعي | الحراسة المضافة |
| --- | --- | --- | --- |
| `sp_otp_cleanup_payloads` | مجدول | `ev_otp_cleanup_payloads` (كل ساعة) | `START TRANSACTION` + `COMMIT` حول `DELETE` |
| `sp_run_expire_pending_bookings` | مجدول | `ev_expire_pending_bookings` (كل دقيقة) | `START TRANSACTION` + `COMMIT` حول `CALL sp_booking_expire_pending` |
| `sp_company_finance_settings_update` | يتيم/يدوي | بلا مستدعٍ برمجي | الحراسة تبدأ **بعد** كل تحققات الصلاحية/الوجود (INSERT…ON DUPLICATE) |
| `sp_agent_wallet_settle` | يتيم/يدوي | بلا مستدعٍ برمجي | الحراسة تبدأ **بعد** كل التحقق (UPDATE + INSERT + `sp_notify_user`) |
| `sp_booking_update_passengers` | يتيم/يدوي | بلا مستدعٍ برمجي | الحراسة حول حلقة الكتابة + `ROLLBACK` عند أي خطأ تحقق داخل الحلقة |
| `sp_legacy_settlement_apply` | يتيم/يدوي | بلا مستدعٍ برمجي | حراسة حول حلقة المعالجة (idempotent كما هو) |

### مبادئ التطبيق
- **`CREATE OR REPLACE PROCEDURE`** (مدعوم في MariaDB) بدل `DROP + CREATE`: لو فشل الإنشاء لأي سبب يبقى الإجراء القديم سليمًا (لا فقدان للكائن).
- **دون أي تغيير في التوقيعات أو منطق العمل** — إضافة حماية معاملات فقط.
- الحراسة توضع **بعد** التحققات التي تُرجع أخطاء (`LEAVE proc_main`) لتفادي فتح معاملة بلا كتابة.

### تحقق عدم وجود استدعاء من PHP (أساس سلامة التصميم A)
- بحث في كامل كود PHP عن الأسماء الستّة → **0 نتائج** (لا يوجد أي استدعاء من طبقة PHP لهذه الإجراءات).
- فحص `information_schema.ROUTINES` → لا يوجد أي إجراء/دالة يستدعي هذه الستّة.
- المستدعي الوحيد برمجيًا هو الحدثان `ev_expire_pending_bookings` و`ev_otp_cleanup_payloads` → وكلاهما يملك حماية الآن. ✅

### نتائج الاختبار — المرحلة 13
| الاختبار | الأمر | النتيجة |
| --- | --- | --- |
| تطبيق الملف | `source 20261222_12_procedure_tx_guard.sql` | `MIG13_OK` (exit 0) ✅ |
| نطاق الحراسة | `information_schema.ROUTINES WHERE ROUTINE_DEFINITION LIKE '%START TRANSACTION%'` | **6 إجراءات بالضبط** — المطابقة للتصميم ✅ |
| سلامة الإجراءات المجدولة | `CALL sp_otp_cleanup_payloads()` + `CALL sp_run_expire_pending_bookings()` | بلا أخطاء/تحذيرات (`OTP_CLEANUP_OK`, `EXPIRE_OK`) ✅ |
| **اختبار الذرّية (ROLLBACK)** | `CALL sp_booking_update_passengers(68,1,@p,@err)` حيث `@p` = مسافر صالح (#1) + مسافر غير تابع للحجز (#2) | `@err = NOT_FOUND\|أحد المسافرين لا يتبع هذا الحجز.` والاسم قبل = الاسم بعد (لم تُحفَظ كتابة المسافر الأول) → **ROLLBACK اشتغل** ✅ |
| عدم المساس بالإجراءات المُستدعاة من PHP | بحث PHP + فحص المستدعين | `sp_booking_*` (create/confirm/receive_payment/close/delete) و`sp_expense_*`/`sp_voucher_*` **لم تُلمَس** ✅ |

### كائنات القاعدة (بعد المرحلة 13 — بلا تغيير في العدد)
| النوع | العدد |
| --- | --- |
| Functions | 9 |
| Procedures | 28 |
| Views | 15 |
| Triggers | 9 |
| Events | 3 |

> **نتيجة:** اكتمل البند P0 رقم (1). الإجراءات المستقلة/المجدولة صارت ذرّية، ومسارات PHP التي تملك معاملاتها بقيت دون تغيير (بلا تثبيت ضمني).

---

## المرحلة 14 — إصلاح المشكلات المالية للوكلاء والحجوزات (P0)
**الملف:** `20261225_13_agent_financial_fix_p0.sql` — **الحالة:** ✅ منفّذ ومتحقّق منه على القاعدة الحيّة.
**النسخة الاحتياطية قبل التنفيذ (Rollback):** `database/backups/backup_20261225_pre_agent_financial_fix.sql` (كامل) + `database/backups/routines_pre_agent_financial_fix_20261225.sql` (الإجراءات/الدوال).
**المرجع:** «مهمة إصلاح شاملة للمشكلات المالية في نظام الوكلاء والحجوزات».

### الأسباب الجذرية (RC) المُعالَجة في P0
| الرمز | المشكلة | الإصلاح |
| --- | --- | --- |
| RC-1 | تكرار إجمالي الحجز في **كل** تذكرة (بدل توزيعه) — في الإجراء وفي PHP وفي نقل الحجز | توزيع `share = ROUND(total/count, 2)` وآخر تذكرة تستوعب فرق التقريب |
| RC-2 | إلغاء الحجز لا يعكس حركات المحفظة (العمولة/الخصم) — تسوية بسيطة تُنقص/تزيد الرصيد فقط | عكس كل حركة أصلية عبر `reverseAgentWalletTransaction` + احتجاز الغرامة كحركة مستقلة |
| RC-3 | خصم الوكيل (discount) غير مطبّق إطلاقًا | مؤجّل إلى P1 |
| RC-4 | فشل تسوية التعديل عبر العملات + إسقاط الحركة عند غياب المحفظة | عُولج جزئيًا (منع الإسقاط الصامت) — التفاصيل في P1 |
| RC-5 | تعديل/حذف حركات شحن مُرحّلة في `AgentService` | مؤجّل إلى P2 (عكس موثّق بدل التعديل/الحذف) |
| RC-6 | لا ربط للحركات العكسية / لا idempotency | عمود `reversal_of_transaction_id` + `entry_key` UNIQUE + FK ذاتي |
| RC-7 | العمولة الفريدة على `agent_commissions` كانت تُطمس بـ `ON DUPLICATE KEY UPDATE` | مؤجّل إلى P1 |

### تغييرات قاعدة البيانات (P0)
1. توسيع `agent_wallet_transactions.transaction_type` بإضافة القيمة `'reversal'`.
2. إضافة `reversal_of_transaction_id BIGINT UNSIGNED NULL` + فهرس `idx_wallet_tx_reversal` + مفتاح أجنبي ذاتي `fk_wallet_transactions_reversal` (`ON DELETE SET NULL`).
3. إضافة `entry_key VARCHAR(120) NULL` + مفتاح فريد `uq_wallet_tx_entry_key` (يسمح بتكرار `NULL`، يمنع تكرار نفس المفتاح) — أساس idempotency.
4. إعادة كتابة `sp_booking_issue_tickets` لتوزيع الإجمالي على التذاكر بلا تكرار (`v_share` + آخر تذكرة = `total - distributed`).

### تغييرات كود PHP (P0)
- **`includes/BookingService.php`:**
  - دالة جديدة `reverseAgentWalletTransaction(PDO, int, string, ?int): bool` — عكس موثّق يراعي أثر الرصيد **والمديونية** معًا، ويرفض العكس المزدوج.
  - `issueTickets()`: توزيع صحيح بدل إدراج الإجمالي في كل تذكرة.
  - `relocateBooking()`: إعادة توزيع لكل تذكرة على حدة بحيث المجموع = `grandTotal`.
- **`includes/BookingRequestService.php`:**
  - `ticketAmount()`: يقرأ `bookings.total_amount` بدل `SUM(tickets.amount)`.
  - `executeCancel()`: عكس الحركات الأصلية غير المعكوسة عبر `reverseAgentWalletTransaction` + احتجاز الغرامة كحركة مستقلة (بدل تسوية الرصيد المباشرة).

### نتائج الاختبار — المرحلة 14 (P0)
- **بيئة الاختبار:** قاعدة منفصلة `rihla_test_p0` منسوخة **الهيكل فقط** من الإنتاج (`mysqldump --no-data --routines --triggers`) + بيانات اختبار وهمية — بلا أي بيانات عملاء حقيقية.
- **السكربت:** `tests/p0_agent_financial_test.php` (يمكن تشغيله: `php tests/p0_agent_financial_test.php`).

| # | الاختبار | النتيجة |
| --- | --- | --- |
| 1 | تطبيق ملف الترحيل | `MIG14_P0_OK` (exit 0) ✅ |
| 2 | فحص صياغة PHP | `php -l` على `BookingService.php` و`BookingRequestService.php` — بلا أخطاء ✅ |
| 3 | توزيع 70000.00 على 3 تذاكر (الإجراء) | 23333.33 / 23333.33 / 23333.34 والمجموع = 70000.00 ✅ |
| 4 | توزيع 100.00 على 3 تذاكر (الإجراء، فرق تقريب) | 33.33 / 33.33 / 33.34 والمجموع = 100.00 ✅ |
| 5 | توزيع 70000.00 عبر `BookingService::issueTickets` (PHP) | مطابق للمتوقّع ✅ |
| 6 | عكس حركة خصم على الرصيد | أُنشئت حركة `reversal` مرتبطة، واستُعيد الرصيد 10000.00 ✅ |
| 7 | عكس حركة على الحد الائتماني | استُعيدت المديونية إلى 0.00 والرصيد ثابت ✅ |
| 8 | منع العكس المزدوج (idempotency) | العكس الأول نجح والثاني رُفض، وحركة عكسية واحدة فقط ✅ |

> **المحصّلة:** 22/22 تحقّقًا ناجحًا (`exit 0`). `SUM(tickets.amount) = bookings.total_amount` مضمون، وعكس الإلغاء موثّق ومرتبط ومحمي من التكرار.

### المتبقّي (P1 → P2 → P3) — ✅ أُنجز في المرحلة 15
- **P1:** ✅ خصم الوكيل (قاعدة + خادم + واجهة) + حفظ العمولة الأصلية/النهائية (RC-3/RC-7)؛ إصلاح نقل الحجز: تطابق العملة + منع فقدان الحركة + تسجيل فرق التسوية كحركة مستقلة + idempotency (RC-4).
- **P2:** ✅ استبدال `updateCredit`/`deleteCredit` في `AgentService` بعكس موثّق بدل تعديل/حذف الحركات المُرحّلة (RC-5).
- **P3:** ✅ تنفيذ 12 اختبارًا فعليًا على قاعدة اختبار منفصلة + توثيق `AGENT_FINANCIAL_FIX_REPORT.md`.

---

## المرحلة 15 — استكمال الإصلاحات المالية (P1 + P2 + P3)
**الملف:** `20261226_14_agent_financial_fix_p1.sql` — **الحالة:** ✅ منفّذ ومتحقّق منه (P1). أمّا P2/P3 ففي كود PHP وسكربت الاختبار.
**النسخة الاحتياطية قبل التنفيذ (Rollback):** `database/backups/backup_20261225_pre_p1.sql` (كامل) + `database/backups/routines_pre_p1_20261225.sql` (الإجراءات/الدوال).
**المرجع:** «مهمة إصلاح شاملة للمشكلات المالية في نظام الوكلاء والحجوزات» (أقسام رابعًا/خامسًا/سادسًا/عاشرًا/ثاني عشر).
**التقرير الكامل:** `AGENT_FINANCIAL_FIX_REPORT.md` (جذر المشروع).

### الأسباب الجذرية المُستكملة
| الرمز | المشكلة | الإصلاح |
| --- | --- | --- |
| RC-3 | خصم الوكيل غير مطبّق | معامل `p_discount_amount` في `sp_booking_create` + أعمدة الخصم + سياسة: العمولة النهائية = الأصلية − الخصم، ومستحق الشركة لا ينخفض + واجهة خصم للوكيل |
| RC-4 | نقل الحجز: فشل التسوية عبر العملات + إسقاط صامت | تطابق العملة (`CURRENCY_MISMATCH`) + رفض `WALLET_NOT_FOUND` + حركة `settlement` مستقلة + idempotency |
| RC-5 | تعديل/حذف حركات شحن مُرحّلة | عكس موثّق (`reversal`) مرتبط بالأصلية + منع `ALREADY_REVERSED` (لا تعديل/حذف) |
| RC-7 | طمس العمولة الفريدة بـ ON DUPLICATE KEY UPDATE | upsert بمفتاح `entry_key` + حفظ `original_amount`/`discount_amount` |

### تغييرات قاعدة البيانات (P1)
1. `bookings.commission_original_amount DECIMAL(14,2)` — العمولة الأصلية قبل الخصم.
2. `agent_commissions.original_amount` + `agent_commissions.discount_amount` + `agent_commissions.entry_key` + مفتاح فريد `uq_agent_commissions_entry_key`.
3. إعادة كتابة `sp_agent_wallet_charge`: upsert العمولة بـ `entry_key` + idempotency الخصم + قيد العمولة النهائية.
4. إعادة كتابة `sp_booking_create`: معامل `p_discount_amount` + منطق الخصم + حفظ الأصلية/النهائية/الخصم.

### تغييرات كود PHP/الواجهة (P1/P2)
- **`includes/BookingService.php`:** `create()` يمرّر `p_discount_amount`؛ `relocateBooking()` تحقق عملة + idempotency (`relocate_settle:{id}[:key]`) + رفض `WALLET_NOT_FOUND` + حركة `settlement` مستقلة.
- **`includes/BookingRequestService.php`:** `executeChange()` يمرّر مفتاح idempotency `request:{id}`.
- **`includes/AgentService.php`:** `updateCredit()`/`deleteCredit()` بعكس موثّق؛ `insertReversal()` + `insertCorrectedCredit()` + `walletDebt()`.
- **`api/v1/index.php`:** رسائل PUT/DELETE على حركات محفظة الوكلاء لدلالة «العكس».
- **`assets/js/app.js` + `assets/css/app.css`:** كتلة خصم الوكيل (الأصلي/الخصم/النهائي) + تمرير `discount_amount` + نصوص «تصحيح/عكس» + تسمية `reversal`.

### نتائج الاختبار — المرحلة 15 (P1/P2/P3)
- **بيئة الاختبار:** قاعدة منفصلة `rihla_test_p1` (هيكل + إجراءات مُصلَحة فقط، فارغة — بلا بيانات عملاء حقيقية).
- **السكربت:** `tests/p1_agent_financial_test.php` (`C:\xampp\php\php.exe tests\p1_agent_financial_test.php`).

| # | الاختبار | النتيجة |
| --- | --- | --- |
| 1 | `sp_booking_create` مع خصم 500 | العمولة الأصلية 2,000 → النهائية 1,500، الإجمالي 69,500، مستحق الشركة 50,000 ثابت ✅ |
| 2 | بلا خصم | النهائية = الأصلية 2,000 الإجمالي 70,000 ✅ |
| 3 | توزيع قيمة الحجز على التذاكر | `SUM(tickets.amount)` = 140,000 (لا 280,000) ✅ |
| 4 | عكس حركة خصم | رصيد 5,000 → 10,000 + حركة `reversal` مرتبطة ✅ |
| 5 | عكس حركة `credit_usage` | مديونية 2,000 → 0، الرصيد ثابت، بلا عمولة مكرّرة ✅ |
| 6 | نقل موعد فقط | لا حركة `settlement` ✅ |
| 7 | نقل إلى 80,000 | فرق صافي موجب ✅ |
| 8 | نقل إلى 60,000 | فرق صافي سالب (استرداد) ✅ |
| 9 | نقل إلى عملة مختلفة | رفض `CURRENCY_MISMATCH` ✅ |
| 10 | تكرار الطلب بنفس المفتاح | حركة `settlement` واحدة فقط ✅ |
| 11 | وكيل بلا محفظة | رفض `WALLET_NOT_FOUND` ✅ |
| 12 | `updateCredit`/`deleteCredit` | عكس موثّق بلا تعديل/حذف للأصلية + رفض `ALREADY_REVERSED` ✅ |

> **المحصّلة:** **65/65 تأكيدًا ناجحًا · 0 فشل · 0 SKIP** (`exit 0`). (المرحلة 14/P0: 22/22 على `rihla_test_p0`.)

---

## المرحلة 16 — CMS: تقليد المخطط ووقف DDL-per-request (المهمة 2.1)
**الملف:** `20261226_15_cms_schema_baseline.sql` — **الحالة:** ✅ منفّذ ومتحقّق منه على القاعدة الحيّة.
**النسخة الاحتياطية قبل التنفيذ (Rollback):** `database/backups/backup_20261226_001249_pre_cms.sql` (954 KB، كامل).
**الفرع:** `feature/cms-modernization` (مشروع تطوير CMS).
**المرجع:** `CMS_SYSTEM_AUDIT.md` (القسم 2 — المخاطر العاجلة، والقسم 13 — القرارات المعتمدة).

### المشكلة
كان `CmsService::ensureTables()` و`SiteSettingsService::ensureTable()` يُنفّذان **DDL (CREATE/ALTER TABLE…) في كل طلب HTTP**
(نمط Auto-migration) — وهو عبء أداء وتعارض محتمل مع أقفال المخطط (metadata locks) عند التزامن.

### القرار المعتمد (بموافقة المالك)
> **«migration صريح + فحص خفيف»:** نقل كل DDL إلى ملف ترحيل صريح يُنفَّذ يدويًا مرّة واحدة، واستبدال الاستدعاء التلقائي في PHP بفحص قراءة خفيف لا يكتب شيئًا.

### تعديلات المخطط (idempotent — `CREATE TABLE IF NOT EXISTS` + `ADD COLUMN IF NOT EXISTS`)
- الجداول: `cms_pages`, `cms_sections`, `cms_media`, `cms_menus`, `cms_media_folders`, `cms_page_versions`, `cms_redirects`, `cms_settings`, `contact_branches`.
- الأعمدة الإضافية (IF NOT EXISTS) على الجداول القائمة + `INSERT IGNORE` لـ `disabled_page_behavior`.
- ختم `schema_version = '2026.12.26.1'` في `cms_settings` (34 أمرًا، 0 أخطاء).

### تعديلات كود PHP
- **`includes/CmsService.php`:** ثابت `SCHEMA_VERSION = '2026.12.26.1'` + `schemaReady()` (فحص قراءة لـ `cms_settings.schema_version` — مع `static` كاش داخل الطلب)، ويُستدعى `ensureTables()` فقط عند عدم المطابقة؛ ويُختم الإصدار في نهاية `ensureTables()`.
- **`includes/SiteSettingsService.php`:** `schemaReady()` (فحص خفيف لوجود `site_settings.default_language_code` و`site_identity_translations`)، ويُستدعى `ensureTable()` فقط عند الحاجة.

### نتائج الاختبار — المرحلة 16
| الاختبار | الأمر | النتيجة |
| --- | --- | --- |
| تطبيق ملف الترحيل | `source 20261226_15_cms_schema_baseline.sql` | 34 أمرًا، 0 أخطاء، `schema_version=2026.12.26.1` ✅ |
| تخطي DDL عند وجود الختم | إدراج صفحة `published_at=NULL` ثم `new CmsService(...)` | `published_at` بقي `NULL` → **DDL لم يُنفَّذ** ✅ |
| الترقية الذاتية عند ختم قديم | ضبط الختم `'OLD'` ثم `new CmsService(...)` | `published_at` امتلأ + الختم عاد `2026.12.26.1` → **ensureTables اشتغلت ثم ختمت** ✅ |
| سلامة تنظيف الاختبار | فحص `cms_pages` بعد الاختبار | 0 صفوف اختبارية، 9 صفحات، الختم صحيح ✅ |
| الواجهة العامة | `GET /rihla-site/` | `200` ✅ |
| Content API | `GET /api/v1/index.php?route=cms/pages` | `200` مع 9 صفحات صحيحة ✅ |
| فحص الصياغة | `php -l` على `CmsService.php` و`SiteSettingsService.php` | بلا أخطاء ✅ |

> **نتيجة:** لم يعد أي طلب HTTP يُنفّذ DDL؛ بقيت الترقية الذاتية مضمونة عند رفع إصدار المخطط، ودون أي تغيير في السلوك الوظيفي أو البيانات.

---

## المرحلة 17 — فصل صلاحيات CMS وإضافة دور «مدير المحتوى» (المهمة 2.2)
**الملف:** `20261226_16_cms_permissions.sql` — **الحالة:** ✅ منفّذ ومتحقّق منه على القاعدة الحيّة.
**الفرع:** `feature/cms-modernization`.
**المرجع:** `CMS_SYSTEM_AUDIT.md` (القسم 13 — القرارات المعتمدة: «قسم CMS مستقل» + «إضافي مع توافق خلفي» + «دور محتوى عام واحد»).

### المشكلة
كانت صلاحيات إدارة CMS كلها مقيّدة بـ `manage_settings` — وهي صلاحية إعدادات المنصة العامة. لم يكن لأيّ دور
(عدا super_admin عمليًّا) وصول إلى CMS، ولم يوجد دور مخصّص لمدير المحتوى. كما كان قسم CMS متشعّبًا داخل `settings.php`.

### القرار المعتمد (بموافقة المالك)
> **قسم CMS مستقل** في الشريط الجانبي +**صلاحيات `cms.*` جديدة مع قبول `manage_settings` القديمة (توافق خلفي)** + **دور محتوى عام واحد** («مدير المحتوى»)، وتأجيل بقية أدوار القسم 10.

### تعديلات المخطط (idempotent — `INSERT IGNORE`)
- **6 صلاحيات جديدة** (`module_code='cms'`): `cms.view`, `cms.pages.manage`, `cms.media.manage`, `cms.menus.manage`, `cms.seo.manage`, `cms.settings.manage`.
- **دور جديد:** `content_manager` (اسمه «مدير المحتوى»، `is_system=0`) مرتبط بالصلاحيات الستّ.
- لم يُحذف/يُعدَّل أيّ دور أو صلاحية قائمة.

### تعديلات كود PHP
- **`includes/Auth.php`:** إضافة `requireAnyPermissions(array $anyPermissions)` — منطق OR (يكفي امتلاك صلاحية واحدة) مع احتفاظ `super_admin` بالوصول الكامل؛ يُستخدم للتوافق الخلفي في مسارات CMS.
- **`api/v1/index.php`:** تحويل 35 مسارًا من `admin/cms/*` من `requirePermissions(['manage_settings'])` إلى `requireAnyPermissions([...])` موزّعة: قراءة `['cms.view','manage_settings']`، الصفحات `['cms.pages.manage','manage_settings']`، الوسائط `['cms.media.manage','manage_settings']`، القوائم وفروع الاتصال `['cms.menus.manage','manage_settings']`، إعادة التوجيه `['cms.seo.manage','manage_settings']`، إعدادات المحتوى `['cms.settings.manage','manage_settings']`.
- **خدمات `includes/`:** توسيع فحوص الصلاحية بقبول صلاحية `cms.*` بجانب `manage_settings` في: `CmsService`، `CmsMediaService`، `CmsMenuService`، `CmsSettingsService`، `ContactBranchService`، `PublicPageSettingsService`.
- **`admin/_layout.php`:** إضافة صفحة `cms` إلى `adminPages()` (permissions=`cms.*` أو `manage_settings`، `any=true`)، وإضافة `content_manager` لقائمة الأدوار المسموح لها بالدخول.
- **`admin/cms.php`:** صفحة غلاف جديدة تستدعي `renderAdminPage(requireAdminPage('cms'))`.
- **`assets/js/app.js`:** قسم جانبي مستقل «إدارة المحتوى» (`cms` → `cms.php`)، خريطة صلاحيات/صفحات/مجموعات، مسمّى الصفحة، مدخلات الصلاحيات الستّ في كتالوج الصلاحيات مع مجموعة «إدارة المحتوى»، دالة `dashboardCms(host)` تُنسّق أقسام CMS الستة عبر `?section=`، وقبول دور `content_manager` في `renderDashboard`.

### نتائج الاختبار — المرحلة 17
| الاختبار | الأمر/الخطوة | النتيجة |
| --- | --- | --- |
| تطبيق ملف الترحيل | `source 20261226_16_cms_permissions.sql` | 0 أخطاء، 6 صلاحيات `cms`، دور `content_manager` ✅ |
| ربط الصلاحيات بالدور | استعلام `role_permissions` للدور | 6/6 صلاحيات مرتبطة ✅ |
| فحص الصياغة | `php -l` على 10 ملفات PHP معدّلة | بلا أخطاء ✅ |
| فحص صياغة JS | `node --check assets/js/app.js` | `exit 0` ✅ |
| كتالوج الصلاحيات (super_admin) | `SELECT ... FROM permissions` | يشمل الستّ `cms.*` ضمن المجموعة الجديدة ✅ |

> **التوافق الخلفي:** أيّ مستخدم يملك `manage_settings` ما زال يصل إلى كل مسارات CMS؛ ودور `content_manager` يصل عبر `cms.*` دون منحه صلاحيات إعدادات المنصة العامة.

---

## المرحلة 18 — مركز التصميم: نظام التصميم الموحّد القابل للتحرير
**الملف:** `20261228_22_design_center.sql` — **الحالة:** ✅ منفّذ ومُتحقَّق منه.

- **الهدف:** مخزن مركزي لرموز التصميم (Design Tokens) يُدار من «تحرير تصميم الموقع بالكامل»
  داخل إدارة المحتوى، مع دورة عمل مسودة → معاينة → نشر لكل واجهة على حدة.
- **جدول جديد:** `design_themes`
  (`id, surface, name, status ENUM('draft','published','archived'), tokens LONGTEXT, note,
  based_on, created_by, updated_by, published_by, published_at, created_at, updated_at`)
  ومفتاحان: `idx_design_surface_status (surface,status)` و`idx_design_surface_created (surface,created_at)`.
- **بذور:** صف منشور واحد لكل سطح — `public, admin, agent, company, customer` بقيمة `tokens='{}'`
  (أي استخدام الافتراضيات في `DesignTokenService::defaults()`).
- **صلاحيات جديدة:** `cms.design.manage` و`cms.design.publish`، مُنحت لدوري
  `super_admin` و`content_manager` (مُتحقَّق: `super_admin,content_manager`).
- **لا يمسّ أي جدول أو عمود قائم** — إضافة بحتة (CREATE TABLE / INSERT IGNORE فقط).
- **الملفات المرتبطة بالتنفيذ:** `includes/DesignTokenService.php`، `admin/design.php`،
  `assets/js/admin-design.js`، `assets/css/admin-design.css`، ومسارات `admin/design/*` في `api/v1/index.php`،
  وحقن `DesignTokenService::headTags()` في `customer.php` و`admin/_layout.php`.
- **الرجوع (Rollback):** موثّق في رأس ملف الهجرة (DROP TABLE + حذف الصلاحيات المضافة).

---

## المرحلة 24 — سلامة المحرك المالي (سعر الصرف + منع الاسترداد/الفاتورة المزدوجة)
**الملف:** `20261229_24_financial_engine_integrity.sql` (+ `..._rollback.sql`) — **الحالة:** ✅ منفّذ على `rihla` بعد نسخة احتياطية.

- `fn_company_exchange_rate` تُعيد `1.00000000` لعملة الشركة الأساسية و`NULL` عند غياب سعر عملة أجنبية (بدل `1` المضلِّل).
- حراسة `sp_account_post_entry`/المشغّلات برفض `EXCHANGE_RATE_MISSING` عند غياب سعر الصرف.
- قيدان فريدان: `uq_invoices_payment` (`invoices.payment_id`) و`uq_refunds_idempotency` (`refunds.idempotency_key`).
- **التحقق الحيّ:** `fn_company_exchange_rate(4,1)=1.00000000`، `fn_company_exchange_rate(4,4)=NULL`.
- **الرجوع:** `20261229_24_financial_engine_integrity_rollback.sql`.

## المرحلة 25 — تصحيح بيانات تاريخية: تكرار قيمة التذاكر (FIN-TKT-02)
**الملف:** `20261229_25_fix_historical_ticket_amounts.sql` (+ `..._rollback.sql`) — **الحالة:** ✅ منفّذ على `rihla` بعد نسخة احتياطية `database/backups/backup_20261229_000326_pre_mig25.sql`.

- الدلالة المعتمدة: `tickets.amount` = حصة التذكرة من `bookings.total_amount`، ومجموع التذاكر = الإجمالي تمامًا.
- تصحيح الحجزين `68`/`69` (التذاكر `20–23`) من `100000` لكل تذكرة (ضعف الإجمالي) إلى `50000` لكل تذكرة؛ الفرق = `0.00`.
- إعادة توزيع عامة لأي حجز مجموع تذاكره ≠ إجماليه (UPDATE فقط، بلا حذف) + أثر تدقيقي في `audit_logs` (`action='data_correction_ticket_amount'`).
- **الاختبار المعزول:** `tests/historical_ticket_amount_fix_test.php` — 13/13 على `rihla_test_fixes` (توزيع+تقريب+idempotency+بلا حذف).
- **الرجوع:** `20261229_25_fix_historical_ticket_amounts_rollback.sql`.

## المرحلة 27 — إعدادات طرق الدخول والتسجيل (login_settings)
**الملف:** `20261229_27_login_methods_settings.sql` (+ `..._rollback.sql`) — **الحالة:** ✅ منفّذ على `rihla`.

- **جدول صف واحد جديد `login_settings` (id=1):** `email_login_enabled`, `phone_login_enabled`, `google_login_enabled`, `default_method` (email|phone|google) + `updated_by`/`created_at`/`updated_at`. إضافة بحتة (CREATE TABLE IF NOT EXISTS + INSERT IGNORE) لا تمسّ أي جدول قائم.
- **خدمة `includes/LoginSettingsService.php`:** `get($actor)` / `publicSettings()` / `update($actor,$input)` مع قاعدتين: تفعيل طريقة دخول واحدة على الأقل، وأن تكون الطريقة الافتراضية من الطرق المفعّلة.
- **مسارات API (`api/v1/index.php`):** عام `settings/login-methods` (GET) لواجهات الدخول/التسجيل، وإداري `admin/login-settings` (GET/PUT) بصلاحية `manage_login_settings` أو `manage_registration_settings` أو `manage_settings`.
- **واجهة الإدارة:** قسم جديد «طرق الدخول والتسجيل» في مجموعة «إعدادات المنصة» (`assets/js/app.js` → `renderLoginMethodsSection`) بثلاثة مفاتيح تفعيل + اختيار الطريقة الافتراضية.
- **العكس على واجهات المستخدم:** `login.php` (تسمية ونوع حقل المعرّف + إظهار زر Google وفق الإعدادات + ملاحظة الطريقة الافتراضية + تحقق عميل من نوع المعرّف المفعّل) ونافذة الدخول/التسجيل في `assets/js/app.js` (`openAuth` و`mountGoogleAuthButton`).
- **كاش الأصول:** رُفع إصدار `app.js` إلى `20261229-02` في `admin/_layout.php` و`customer.php` و`agent.php`.
- **الرجوع:** `20261229_27_login_methods_settings_rollback.sql` (`DROP TABLE IF EXISTS login_settings`).

---

## المرحلة 28 — تدفق التسجيل بالتحقق أولًا (`registration_identity`)
**الملف:** `20261229_28_registration_identity_otp.sql` (+ `..._rollback.sql`) — **الحالة:** ✅ منفّذ ومتحقّق منه على `rihla` (2026-12-29).
**النسخة الاحتياطية قبل التطبيق:** `database/backups/backup_rihla_pre_mig28_20261229.sql` (1,024,120 بايت — كامل بلا `--routines`).
**ملاحظة تصحيحية:** كان السجل سابقًا يذكر «منفّذ» بينما القيمة لم تُضف فعليًا إلى `otp_challenges.purpose`؛ تبيّن عند الفحص أنّ `sql_mode` بلا `STRICT_TRANS_TABLES` يجعل الإدخال بقيمة ENUM غير معرّفة يُخزَّن كسلسلة فارغة `''` بدل الفشل، فينجح إرسال الرمز والتحقق به لكن لا تُثبَّت `$_SESSION['registration_verified']`، ويفشل مسار `auth/registration/complete` برسالة «انتهت صلاحية التحقق». طُبّق الترحيل فعليًا وأُعيد الفحص.

- **`otp_challenges.purpose`:** إضافة القيمة `registration_identity` إلى ENUM، لإثبات ملكية البريد/الهاتف قبل جمع بقية بيانات الحساب. القيم الجديدة مجموعة جزئية فوق القيم القائمة، فلا تتأثر السجلات القديمة.
- **خدمة `includes/OtpService.php`:** دالة `startRegistrationIdentity($input)` (فحص التكرار + اختيار القناة + إنشاء التحدي) ودالة `consumeRegistrationVerification($input)` (فحص مؤشر الجلسة ومطابقة المعرّف ثم استهلاكه)، مع فرع جديد في `verify()` يثبّت `$_SESSION['registration_verified']` (channel/destination/verified_at) دون إنشاء الحساب.
- **خدمة `includes/Auth.php`:** دالة `markChannelVerified($userId, $channel)` لتوثيق `email_verified_at`/`phone_verified_at` بعد نجاح التحقق.
- **مسارات API (`api/v1/index.php`):** `auth/registration/identity` (POST) لإرسال رمز التحقق، و`auth/registration/complete` (POST) لاستهلاك التحقق ثم إنشاء الحساب وتوثيق القناة.
- **الواجهة (`assets/js/app.js`):** دالة `openRegisterAuth` تنفّذ تدفقًا متدرّجًا: اختيار الطريقة (Google/البريد/الهاتف) ← إدخال المعرّف ← شاشة OTP ← استكمال البيانات (الاسم/كلمة المرور/الحقل المكمّل)، بدل النموذج الطويل السابق.
- **كاش الأصول:** رُفع إصدار `app.js` إلى `20261229-03` في `admin/_layout.php` و`customer.php` و`agent.php`.
- **الرجوع:** `20261229_28_registration_identity_otp_rollback.sql` (إرجاع ENUM إلى قيمه السابقة).

### نتائج التحقق — المرحلة 28
| الاختبار | الأمر/الخطوة | النتيجة |
| --- | --- | --- |
| تطبيق الترحيل | `source 20261229_28_registration_identity_otp.sql` | `MIG28_OK` (exit 0) ✅ |
| قيمة ENUM بعد التطبيق | `information_schema.COLUMNS` | `enum('registration','registration_identity','login',…)` ✅ |
| إدخال فعلي لغرض `registration_identity` (داخل معاملة ثم ROLLBACK) | `INSERT INTO otp_challenges …` | القيمة المخزّنة = `registration_identity` (لا سلسلة فارغة) ✅ |
| سلامة التنظيف | `COUNT(*) WHERE destination='probe@example.com'` | `0` (لا صفوف اختبارية) ✅ |
| عدم كسر اختبارات الهوية | `tests/phone_e164_reset_test.php` | 34/0 ✅ |
| عدم كسر اختبارات Google | `tests/google_auth_service_test.php` | 27/0 ✅ |

---

## المرحلة 29 — فصل إعدادات طرق التسجيل عن طرق الدخول + تحكم OTP لكل طريقة
**الملف:** `20261229_29_registration_method_controls.sql` — **الحالة:** ⏳ جاهز للتطبيق (لم يُنفَّذ فعليًا هنا لعدم توفّر `mysql`/`mariadb` في بيئة التحرير).
**الرجوع:** `20261229_29_registration_method_controls_rollback.sql` (حذف الأعمدة الخمسة المضافة فقط).

### تعديلات المخطط (إضافات فقط على `login_settings` صف واحد `id=1`)
| العمود | التعريف | الغرض |
| --- | --- | --- |
| `email_register_enabled` | `TINYINT(1) NOT NULL DEFAULT 1` | تفعيل/تعطيل التسجيل بالبريد الإلكتروني بشكل مستقل عن الدخول |
| `phone_register_enabled` | `TINYINT(1) NOT NULL DEFAULT 1` | تفعيل/تعطيل التسجيل برقم الهاتف بشكل مستقل عن الدخول |
| `google_register_enabled` | `TINYINT(1) NOT NULL DEFAULT 0` | تفعيل/تعطيل التسجيل عبر Google بشكل مستقل عن الدخول |
| `email_otp_enabled` | `TINYINT(1) NOT NULL DEFAULT 1` | تفعيل/إيقاف إلزام OTP عند التسجيل بالبريد |
| `phone_otp_enabled` | `TINYINT(1) NOT NULL DEFAULT 1` | تفعيل/إيقاف إلزام OTP عند التسجيل بالهاتف |

---

## المشغّلات (Triggers) — قرارات تصميمية
**الملف:** `20261219_05_phase5_improvements.sql` — **الحالة:** ✅ منفّذ جزئيًا (بقرار موثّق).

- **6.3 — `trg_agent_block_after_wallet_update`:** ✅ **مطبّق.**
  `AFTER UPDATE ON agent_wallets`: يحظر الوكيل عند `NEW.balance < NEW.minimum_balance AND NEW.balance < -NEW.credit_limit`
  حيث `block_at_minimum_balance=1 AND status='active'`. (اختُبر بنجاح: وكيل → `financially_blocked`).

- **6.1 — `trg_wallet_before_update`:** ❌ **لم يُطبَّق (قرار تصميمي).**
  السبب: يفرض `SIGNAL` عند `balance < -credit_limit` ويُعيد كتابة `used_debt = GREATEST(0, -balance)`،
  وهذا يكسر نموذج الائتمان الحالي (الرصيد السالب مشروع، و`used_debt` يُدار صريحًا داخل إجراءات المحفظة)،
  ويمنع أي تعديل على المحفظة 4 (balance=-20000, credit_limit=0). التحقق من الرصيد مضمون داخل `sp_agent_wallet_charge/settle`.

- **6.2 — `trg_account_tx_after_insert`:** ❌ **لم يُطبَّق (قرار تصميمي).**
  السبب: يُحدّث `accounts.current_balance` تلقائيًا بينما توجد مسارات PHP تُحدّث العمود نفسه يدويًا
  (`BookingService.php` و`CompanyFinanceService.php`) → ازدواج حساب وكسر الأرصدة.

---

## كيفية إعادة تطبيق ملف الهجرة
```powershell
& "C:\xampp\mysql\bin\mysql.exe" -h 127.0.0.1 -P 3307 -u root -p738155 `
  --default-character-set=utf8mb4 rihla `
  -e "source c:/xampp/htdocs/rihla-site/database/migrations/20261219_05_phase5_improvements.sql"
```

## التحقق السريع بعد التطبيق
```sql
SHOW COLUMNS FROM trip_display_settings LIKE 'hold_minutes';
SHOW COLUMNS FROM bookings LIKE 'deleted%';
SHOW COLUMNS FROM bookings LIKE 'status';
SELECT * FROM reference_sequences;
SELECT TRIGGER_NAME FROM information_schema.TRIGGERS WHERE TRIGGER_SCHEMA='rihla';
```

## الرجوع (Rollback)
- لكل ملف مرحلة نسخة سابقة: الإجراءات قبل التعديل في `_routines_dump.sql`.
- النسخة الاحتياطية الكاملة: `database/backups/backup_20261218_223507.sql`.
- تغييرات المخطط في المرحلة 5 إضافية (ADD COLUMN IF NOT EXISTS / CREATE IF NOT EXISTS) ولا تحذف أعمدة،
  لذا الرجوع عنها (إن لزم) بإسقاط الأعمدة/الجدول المضاف يدويًا.

---

## المتبقّي / توصيات للوكيل التالي
1. **معالجة `deleted_at` في بقية الواجهات:** التأكد من فلترة الحجوزات المحذوفة منطقيًا في لوحات أخرى
   (`DashboardService`, تقارير المالية, تصدير التقارير) إن كانت تعرض الحجوزات.
2. **إجراءات أخرى مرشّحة للنقل إلى القاعدة** (استكمال هدف «كل الوظائف في القاعدة»): مسارات
   `sp_booking_update_passengers`، الدفعات، الأرصدة — تُراجع تدريجيًا مع اختبار CALL لكل منها.
3. **`sp_api_token_touch`** يحتاج استدعاءً فعليًا من وسيط المصادقة في PHP.
4. **`used_debt` في نموذج الائتمان:** توثيق/توحيد طريقة إدارته بين PHP والإجراءات لمنع أي ازدواج مستقبلي
   (سبب تجاوز المشغّلين 6.1 و6.2).
5. **اختبارات قبول (Smoke Test)** بعد أي تعديل جديد: `php -l` على الملفات المتأثرة + `CALL` للإجراءات في معاملة ثم `ROLLBACK`.
6. **توحيد القيود التاريخية:** القيود التاريخية في `account_transactions` (المضافة قبل المرحلة 6) أحادية الطرف وبدون `entry_key`؛
   محرّك العكس الجديد يتعامل معها.
   - **الحالة (2026-12-19):** ✅ **عُولجت في المرحلة 7** — أُضيفت تسوية افتتاحية واحدة (دائن 80000) على حساب `suspense_clearing`
     لجعل الدفاتر متوازنة دون المساس بأرصدة الحسابات القائمة؛ `BOOKS_BALANCE = 0.00 (ok)`.
   - **المتبقّي الاختياري (إن أردت تطبيعًا كاملًا لاحقًا):** استبدال التسوية بقيود دائنة فعلية على حساب الإيرادات/الالتزامات
     لكل دفعة (يتطلب إعادة ضبط دلالات نوع الحساب لتفادي كسر التقارير — القرار موثّق في ملف المرحلة 6).
7. **`v_accounting_integrity` / `v_trial_balance`:** يُنصح بجدولة فحص دوري (`EVENT`) لتنبيه المسؤول عند أي اختلال مستقبلي.

## الملفات ذات الصلة
- `database/migrations/20261219_01_db_objects.sql`
- `database/migrations/20261219_02_p0_fixes.sql`
- `database/migrations/20261219_03_p1_fixes.sql`
- `database/migrations/20261219_04_p2_fixes.sql`
- `database/migrations/20261219_05_phase5_improvements.sql`
- `database/migrations/20261219_06_accounting_completion.sql`
- `database/migrations/20261219_07_legacy_settlement.sql`
- `database/migrations/20261219_08_booking_create_passenger_fix.sql`
- `database/migrations/20261219_10_multi_currency.sql`
- `database/migrations/20261222_12_procedure_tx_guard.sql`
- `database/migrations/20261225_13_agent_financial_fix_p0.sql`
- `database/migrations/20261226_14_agent_financial_fix_p1.sql`
- `database/migrations/20261226_15_cms_schema_baseline.sql`
- `database/migrations/20261229_24_financial_engine_integrity.sql` (+ `..._rollback.sql`)
- `database/migrations/20261229_25_fix_historical_ticket_amounts.sql` (+ `..._rollback.sql`)
- `database/migrations/_routines_dump.sql`
- `AGENT_FINANCIAL_FIX_REPORT.md` (تقرير الإصلاح المالي الكامل)
- `tests/p0_agent_financial_test.php` + `tests/p1_agent_financial_test.php`
- `tests/financial_fixes_verification_test.php` + `tests/historical_ticket_amount_fix_test.php`
- `includes/BookingService.php`
- `includes/BookingRequestService.php`
- `includes/CompanyFinanceService.php`
- `includes/AgentService.php`
- `admin/accounting.php` + `admin/_layout.php`
- `assets/js/app.js`
- `api/v1/index.php`
