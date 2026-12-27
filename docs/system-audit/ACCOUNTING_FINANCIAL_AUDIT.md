# تدقيق محاسبي ومالي عميق — منصة «رِحلة»

- **نطاق التدقيق:** منطق النظام المالي (القيود، الأرصدة، العملات، المحافظ، الفواتير، المدفوعات، المصروفات، التقارير).
- **المشروع:** `C:\xampp\htdocs\rihla-site` — PHP 8.2.4 + MariaDB 10.4.28 (`127.0.0.1:3307`، قاعدة `rihla`).
- **نوع المهمة:** تدقيق للقراءة فقط. لم يُعدّل أي ملف من ملفات المشروع، ولم تُنفّذ أي عملية كتابة على قاعدة البيانات (SELECT/SHOW فقط عبر سكربت مؤقت خارج المشروع ثم حُذف).
- **تاريخ التدقيق:** 2026-12-14.
- **ملاحظة منهجية:** البيانات الفعلية في القاعدة قليلة/اختبارية (فواتير = 0، مستردات = 0، محاولات دفع = 0)، لذا اعتُمد على قراءة الكود كدليل أساسي، مع القاعدة كدليل تأييدي. كل ما لم يُفحص مُعلَّم بـ **«غير متحقق»**.

---

## ملخص تنفيذي

النظام المالي في «رِحلة» **لا يستخدم محاسبة القيد المزدوج**. كل الحركات المالية تُسجَّل **أحادية الطرف** في جدولَي `account_transactions` و`agent_wallet_transactions` عبر عمودَي `debit_amount`/`credit_amount` في **سطر واحد دون طرف مقابل**. النتيجة: الدفاتر غير قابلة للاعتماد كميزان مراجعة، والأرباح/المصروفات لا تنعكس في دفتر الحسابات، وهناك تضارب بنيوي بين «دفتر الحسابات» و«التقارير» التي تُحسب مباشرة من جدولَي `bookings` و`agent_wallets`.

إثبات قاطع من القاعدة الفعلية: في `account_transactions` مجموع المدين = **80,000.00** مقابل مجموع الدائن = **0.00** (فرق 80,000.00)، أي **لا يوجد أي طرف دائن إطلاقاً**.

كما ثبت أن **عمولة الوكيل تُضاف كرصيد نقدي متاح فوراً** داخل المحفظة (لا كاستحقاق منفصل)، وهو ما يتعارض مع المبدأ المحاسبي السليم (العمولة إيراد/استحقاق لا نقد).

### الإجابات المباشرة المطلوبة
| السؤال | الإجابة |
|---|---|
| هل القيود متوازنة (قيد مزدوج فعلي)؟ | **لا** — كل القيود أحادية الطرف. `account_transactions`: مدين 80,000.00 / دائن 0.00. |
| عدد الأرصدة غير المتطابقة (الرصيد المخزّن ÷ مجموع الحركات) | **0** حساب من 1، و**0** محفظة من 4 (الرصيد المخزّن يطابق صافي الحركات). لكن يوجد **رصيد محفظة سالب واحد** (−20,000.00). |
| عدد المشكلات حسب المستوى | **P0 = 2**، **P1 = 5**، **P2 = 6**، **P3 = 2**، **INFO = 1** (الإجمالي 16). |
| المصدر الموحّد للأرصدة والتقارير؟ | **لا** — الأرصدة من `agent_wallets`/`accounts`، والتقارير من `bookings`. مصدران مختلفان. |

### أهم 5 مشكلات
1. **FIN-01 (P0):** غياب القيد المزدوج — كل القيود أحادية الطرف بلا طرف مقابل.
2. **FIN-02 (P0):** تسجيل المصروفات (`expenses`) لا يولّد أي قيد في `account_transactions`.
3. **FIN-03 (P1):** عمولة الوكيل تُضاف كرصيد نقدي متاح فوراً بدل اعتبارها استحقاقاً.
4. **FIN-05 (P1):** إلغاء الحجز العادي لا يعكس أثر المحفظة/العمولة (عكس غير متماثل).
5. **FIN-07 (P1):** التقارير المالية تُحسب من `bookings` لا من دفتر الحسابات (تضارب مصدر).

---

## 6.1 دورة القيود المالية

### كيف يُنشأ القيد؟
ثلاثة مسارات كتابة رئيسية:

- **استلام دفعة حجز** — `includes/BookingService.php:834-863` (`recordCompanyPayment`): يجلب/ينشئ حساب `customer_collections` ثم:
  - `UPDATE accounts SET current_balance = current_balance ± amount`
  - `INSERT INTO account_transactions (... debit_amount ...)` **بمدين فقط** (سطر ~845).
- **سند قبض/دفع** — `includes/CompanyFinanceService.php:303-319` (`postVoucherToAccount`): قبض → `debit_amount=amount`؛ دفع → `credit_amount=amount`، ويحدّث `accounts.current_balance` مباشرة. **لا طرف مقابل.**
- **محفظة الوكيل** — `includes/BookingService.php:886-909` (`chargeAgentWallet`): `UPDATE agent_wallets.balance/used_debt` + `INSERT agent_wallet_transactions` (مدين/دائن في سطر واحد).

### هل يوجد قيد مزدوج فعلي؟
**لا.** لا يوجد أي آلية تُنتج طرفين متقابلين لنفس الحدث. `account_transactions` يعرّف عمودَي مدين/دائن (`database/schema.sql:583`) لكن لا يوجد استدعاء واحد ينشئ القيدين معاً لطرفين مختلفين. النظام يسجّل «حركة على حساب» فقط، لا «قيداً على حسابين».

### هل القيد متوازن؟ استعلام التحقق ونتيجته
استعلام (قراءة فقط):
```sql
SELECT COUNT(*) n,
       COALESCE(SUM(debit_amount),0)  sum_debit,
       COALESCE(SUM(credit_amount),0) sum_credit,
       COALESCE(SUM(debit_amount),0)-COALESCE(SUM(credit_amount),0) diff
FROM account_transactions;
```
النتيجة الفعلية: `n=4, sum_debit=80000.00, sum_credit=0.00, diff=80000.00` → **غير متوازن**.
وبالمثل `agent_wallet_transactions`: `sum_debit=80000.00, sum_credit=70000.00, diff=10000.00`.

### العملة / سعر الصرف / المرجع / مركز التكلفة
- **العملة:** الحركات ترث عملة الحساب/المحفظة (`currency_id`)؛ لا عمود عملة على مستوى القيد نفسه في `account_transactions`.
- **سعر الصرف:** **غير محفوظ تاريخياً** على القيد (لا يوجد عمود `exchange_rate` في `account_transactions` أو `agent_wallet_transactions`).
- **المرجع:** موجود (`reference_type`, `reference_id`) لكنه غير موحّد القيم.
- **مركز التكلفة:** **غير موجود** (لا عمود cost center). الحساب هو أدق مستوى تتبّع.

### عدم تكرار القيود (Idempotency)
- `payment_attempts.idempotency_key` UNIQUE (provider_code, idempotency_key) — `schema.sql:982`.
- `payment_webhook_events` UNIQUE (provider_code, event_id) + `payload_hash` — `schema.sql:1016`.
- `agent_commissions` UNIQUE (agent_id, booking_id) — `schema.sql:540`.
- **لكن** `account_transactions` و`agent_wallet_transactions` **بلا UNIQUE** على (reference, type) → الاعتماد على حراسات منطقية فقط (مثل `receivePayment` تعود مبكراً عند `status='completed'`). خطر تكرار عند التزامن/إعادة المحاولة.

### الإلغاء والعكس
- `cancelVoucher` (`CompanyFinanceService.php:215-235`) يعكس بحركة بنوع `-REV` (تخفيف مقبول).
- `refund` في `PaymentService.php:400-443` يحدّث حالة `payments`/`bookings` **دون قيد عكسي** في `account_transactions`.
- إلغاء الحجز العادي (`closeBooking`/`closeBookingWithinTransaction` ~`BookingService.php:740-767`) **لا يعكس** أثر المحفظة/العمولة.

---

## 6.2 أرصدة الحسابات

- **الطبيعة:** رصيد **مخزّن (denormalized)** في `accounts.current_balance` و`agent_wallets.balance`، مع دفتر حركات. توجد دالة إعادة احتساب `AgentService::recomputeWalletBalances` (`AgentService.php:199-211`).
- **مطابقة الرصيد المخزّن بمجموع الحركات (قراءة فقط):**
  - الحسابات: `accounts_mismatch_count = 0 / 1` (حساب واحد `customer_collections` برصيد 80,000.00 = صافي الحركات).
  - المحافظ: `wallets_mismatch_count = 0 / 4` (كل الأرصدة المخزّنة تطابق صافي الحركات).
- **اتجاه الأرصدة حسب طبيعة الحساب:** **غير مُنفَّذ** — `accounts.account_type` موجود (asset/liability/…) لكن لا منطق يطبّق اتجاه الرصيد (مدين موجب للأصول، دائن موجب للالتزامات). كل الحسابات تُعامل بنفس الطريقة (±). يوجد حالياً حساب واحد فقط (`customer_collections`).
- **ملاحظة مهمة:** يوجد **رصيد محفظة سالب** فعلي: `agent_wallets.id=4` = **−20,000.00** و`used_debt=0.00` و`credit_limit=0.00`. كما أن حركة `booking` تاريخية (id=14) تُظهر `balance_after=−60,000.00` و`debt_after=0.00` — وهي **غير متوافقة مع منطق الكود الحالي** في `chargeAgentWallet` (الذي كان سيسجّل النوع `credit_usage` ويملأ `used_debt`). يُرجّح أنها بيانات بذور/إصدار كود سابق.

### `credit_enabled` و`block_at_minimum_balance`
في `AgentService::wallets()` (`AgentService.php:255-268`):
```
booking_available = GREATEST(0, balance - IF(block_at_minimum_balance=1, minimum_balance, 0))
                   + IF(credit_enabled=1, GREATEST(0, credit_limit - used_debt), 0)
```
وفي `chargeAgentWallet` (`BookingService.php:871-881`): عند تعطيل الائتمان يُرفض أي حجز يتجاوز `max(0, cash − blockedMinimum)` (خطأ `CREDIT_DISABLED`)، وعند تجاوز المتاح خطأ `INSUFFICIENT_BALANCE`. المنطق سليم من حيث الحساب، لكنه لا يمنع رصيداً سالباً إذا كانت البيانات غير متسقة أصلاً (كما في الحالة أعلاه).

---

## 6.3 تعدد العملات

- **العملات الفعلية:** `YER` (افتراضية، `decimal_places=0`)، `TST` (dp=2)، `SER` (dp=2)، `SAR` (dp=2). جميع الشركات `base_currency_id=1` (YER).
- **أسعار الصرف:** جدول `exchange_rates` يحتوي سجلاً واحداً فعلياً: base=YER → quote=TST، `rate=250.00000000`. القاعدة في `AdminService` تفرض أن العملة الأساسية = العملة الافتراضية (`AdminService.php:1748-1759`).
- **هل تُجمع أرصدة عملات مختلفة دون تحويل؟** نعم في التقارير: `DashboardService::report` (`DashboardService.php:54-175`) يجمّع `SUM`… **مجمّعة حسب العملة دون تحويل** — أي لا إجمالي موحّد، لكن لا خلط مباشر لعملات في نفس الصف. المدفوعات فعلياً مختلطة (YER وSER)، والحجوزات بعملتين (YER=18، SER=1).
- **هل يُحفظ سعر الصرف التاريخي؟** **لا.** عمود `bookings.exchange_rate_used` موجود لكنه **فارغ لكل السجلات (19/19 = NULL)**، ولا يوجد عمود سعر صرف على القيود.
- **التقريب وفروقات الصرف:** لا معالجة صريحة لفروقات الصرف؛ `agent_wallets` تستخدم `number_format(...,2)` بينما YER `decimal_places=0` → **عدم اتساق تقريب**.

---

## 6.4 العملاء والشركات والوكلاء

### دورة الوكيل المالية (من الكود)
- الشحن: `AgentService::creditWallet` (`AgentService.php:68-102`) — داخل Transaction مع `FOR UPDATE`، نوع `top_up`، `credit_amount`.
- الحجز: `BookingService::chargeAgentWallet` (`BookingService.php:865-911`).
- التسوية بعد التعديل: `BookingService::settleAgentWallet` (`BookingService.php:919-979`).
- فصل الحجز: `BookingService::detachBookingFromAgentWallet` (`BookingService.php:589-627`).
- تحديث العمولة عند إعادة التسعير: `BookingService::relocateBooking` (`BookingService.php:988-1138`؛ التحديث ~1093-1117).
- إعادة الأداء: `BookingService::confirm` (~311-346) تُصرف عمولة الوكيل عند التأكيد إذا القناة `agent` و`payment_status !== paid` (حراسة تكرار).

### الاختبار النظري (المطلوب) — وكيل شُحن بـ 60,000، حجز بـ 60,000، عمولته 10,000
**النتيجة الفعلية حسب الكود** (`BookingService.php:882-909`):
1. الرصيد النقدي المتاح = 60,000، الحد الائتماني = 0.
2. عند الحجز 60,000: `fromBalance = min(max(0, 60000 − blocked), 60000) = 60000` → `newBalance = 0` → حركة `booking` بمدين 60,000.
3. `agent_commissions` يُدرج الصف بحالة `payable` بمبلغ 10,000 (سطر 890-891) — **استحقاق في جدول منفصل**.
4. **سطور 892-909:** بما أن `commissionAmount > 0`:
   - `commissionBalanceAfter = round(0 + 10000, 2) = 10000`
   - `UPDATE agent_wallets SET balance = 10000`
   - `INSERT agent_wallet_transactions (transaction_type='commission', credit_amount=10000)`

**الأثر الصافي:** المحفظة من 60,000 → (خصم 60,000) → 0 → (+ عمولة 10,000) → **10,000 متاح فوراً**.

**الحكم المحاسبي:** **العمل قابل للاعتراض.** العمولة هي **استحقاق/إيراد للوكيل** ناتج عن البيع، لكن الكود يحوّلها إلى **رصيد نقدي متاح فوراً** قبل تحصيل قيمة الحجز من الشركة فعلياً. هذا:
- يسمح للوكيل بإعادة استخدام العمولة نقداً في حجوزات جديدة قبل تسوية الشركة،
- ويخلط النقد الفعلي بالاستحقاق في نفس حقل `balance`،
- ويُظهر العمولة مرتين محاسبياً (جدول `agent_commissions` بحالة payable **و** رصيد نقدي في المحفظة) → خطر ازدواج عدّ.

**دليل القاعدة الفعلية على السلوك:** `agent_wallets.id=6` (الوكيل 5، العملة YER):
```
id=14  booking    debit=60000  balance 0 → -60000  debt 0 → 0
id=15  commission credit=10000 balance -60000 → -50000
id=16  top_up     credit=60000 balance -50000 → 10000
```
يبين أن العمولة أُضيفت كدائن مباشر إلى الرصيد (نفس منطق الكود).

### الشركات
- الحسابات (`accounts`) وحسابات التقارير مربوطة بـ `company_id`. تسوية الشركات: جدول `company_settlements` (ميزانية sales/commissions/paid/outstanding) — **غير مستخدم فعلياً** (0 صفوف = غير متحقق من دورة العمل).

---

## 6.5 المصروفات والإيرادات

- **المصروفات** — `CompanyFinanceService::createExpense` (`CompanyFinanceService.php:272-301`): يُدرج صفاً في `expenses` **فقط دون أي قيد** في `account_transactions` ولا تحديث لأي رصيد حساب. و`expenses` **لا يملك عمود `account_id`** (تأكيد من `information_schema`). النتيجة: المصروف لا يؤثر على دفتر الحسابات ولا على الأرباح المحاسبية.
- **ربط المصروف:** يفترض أن يكون له `company_id`, `currency_id`, `expense_date`, `recorded_by_user_id` (موجودة)، لكن دون رابط حساب/مرجع محاسبي.
- **الإيرادات:** لا يوجد كيان إيراد مستقل؛ الإيراد يُشتق من `bookings` (subtotal/commission/platform_commission) ولا يُرحّل كطرف دائن في دفتر الحسابات فعلياً.

---

## 6.6 الفواتير والإيصالات والمدفوعات

- **الفواتير** — `InvoiceService::issueForPayment` (`InvoiceService.php:16-42`): يتحقق من وجود جداول `tax_settings/invoices/invoice_lines`، ويعيد الفاتورة إن وُجدت لنفس `payment_id` (idempotency بحسب الدفع). ينشئ `invoices` + سطر `invoice_lines` واحد (quantity=1، unit=subtotal، line_total=total). القيم من `payment.subtotal_amount/amount` و`total_amount/amount`.
- **الإجمالي = مجموع التفاصيل؟** **غير متحقق على بيانات حقيقية** (`invoices=0`, `invoice_lines=0`). منطقياً في إنشاء السطر الواحد يجب أن يتطابق، لكن لا دليل بيانات.
- **الدفعات الجزئية/المتبقي:** يُحسب في الاسترداد بـ `SUM(refunds)` (`PaymentService.php:400-443`) لمنع تجاوز المبلغ. **التخصيص على الفواتير (allocation) غير مُنفَّذ** — لا جدول ربط دفع↔فاتورة جزئي.
- **idempotency:** `payment_attempts.idempotency_key` UNIQUE و`webhook_events` UNIQUE (هذا سليم). لكن `createHostedCheckout` (`PaymentService.php:269-323`) **لا قفل فريد يمنع إنشاء محاولتين متزامنتين** (قراءة `existing` غير مقفلة) → احتمال ازدواج دفع.
- **الإلغاء/العكس:** `refund` يحدّث الحالات فقط دون قيد عكسي ولا إعادة أثر للمحفظة/العمولة.
- **البيانات الفعلية:** `payments` (pending=8 بإجمالي 450,250 عبر YER+SER، completed=9 بإجمالي 220,000 YER)، `payment_attempts=0`, `refunds=0` → الشهود على tلمسارات المدفوعة/المستردة **غير متحقق** على بيانات حقيقية.

---

## 6.7 التقارير المالية

- **المصدر:** `DashboardService::report` (`DashboardService.php:54-175`) يحسب `confirmed_sales=SUM(total_amount)`, `commissions=SUM(commission_amount)`, `confirmed_platform_commission`, `confirmed_company_cost/payable` **من جدول `bookings` مباشرة، مجمّعة حسب العملة دون تحويل**. و`overview` (`DashboardService.php:245-413`) يجمع `platform_commission_amount` كربح و`SUM(agent_wallets.balance)`, `SUM(agent_wallets.used_debt)`.
- **هل تُحسب من نفس مصدر الأرصدة؟** **لا.** التقارير من `bookings`، والأرصدة من `agent_wallets`/`accounts`، والدفتر من `account_transactions`. **ثلاثة مصادر مختلفة** → احتمال تضارب.
- **كشوف الحسابات:** كشف المحفظة من `agent_wallet_transactions` (`AgentService::transactions` 271-293) وكشف الشركة من `account_transactions` (`CompanyFinanceService::transactions` 36-63) — صحيحان مصدرياً.
- **ميزان المراجعة / دفتر الأستاذ / الأرباح والخسائر / تقارير العملات:** **غير موجودة كتقارير مستقلة** مبنية على `account_transactions`. غير متحقق.
- **الصلاحيات:** `canViewInternalFinancials` (`DashboardService.php:519-522`) = super_admin أو `manage_payments` أو `view_financial_reports`.

---

## قائمة المشكلات المختصرة

الصيغة: `[FIN-xx] P? | الوحدة | الملف:سطر أو الجدول | وصف موجز | الدليل | الأثر`

- `[FIN-01] P0 | دفتر الحسابات | database/schema.sql:583 + CompanyFinanceService.php:303-319 + BookingService.php:834-863 | لا يوجد قيد مزدوج: كل الحركات أحادية الطرف بلا طرف مقابل | DB: account_transactions مدين=80000، دائن=0 | دفاتر غير قابلة للاعتماد؛ لا ميزان مراجعة صحيح`
- `[FIN-02] P0 | المصروفات | CompanyFinanceService.php:272-301 | تسجيل المصروف لا يولّد أي قيد في account_transactions | الكود يُدرج في expenses فقط | الأرباح/المصروفات لا تنعكس في الدفاتر`
- `[FIN-03] P1 | محافظ الوكلاء | BookingService.php:892-909 | عمولة الوكيل تُضاف كرصيد نقدي متاح فوراً بدل استحقاق | DB wallet 6: booking −60000 ثم commission +10000؛ agent_commissions بحالة payable | خلط النقد بالاستحقاق + خطر ازدواج عدّ للعمولة`
- `[FIN-04] P1 | محافظ الوكلاء | DB agent_wallets.id=4 | رصيد محفظة سالب (−20000) وused_debt=0؛ حركة تاريخية balance=-60000/debt=0 لا تطابق منطق الكود الحالي | SELECT agent_wallets/agent_wallet_transactions | خطر تسوية خاطئة/دين غير متتبّع`
- `[FIN-05] P1 | دورة الحجز | BookingService.php:740-767 (closeBooking) | إلغاء الحجز العادي لا يعكس أثر المحفظة/العمولة | لا استدعاء لعكس الرصيد داخل closeBooking | عكس غير متماثل؛ أرصدة/عمولات عالقة`
- `[FIN-06] P1 | العملات | جدول bookings.exchange_rate_used | سعر الصرف التاريخي غير محفوظ أبداً | DB: 19/19 صفوف NULL | تقارير عملات غير دقيقة؛ فروقات صرف غير معالجة`
- `[FIN-07] P1 | التقارير | DashboardService.php:54-175, 245-413 | التقارير تُحسب من bookings/agent_wallets لا من دفتر الحسابات | تباين المصدر مع account_transactions | تضارب أرقام التقارير مع الدفاتر`
- `[FIN-08] P2 | العملات | DashboardService.php (group by currency) | تجميع عملات مختلفة دون تحويل | payments/bookings بعملتين (YER/SER) | لا إجماليات موحّدة؛ أرصدة مختلطة العملات`
- `[FIN-09] P2 | دفتر الحسابات | schema.sql (account_transactions/agent_wallet_transactions) | لا UNIQUE/مفتاح idempotency على القيود | الاعتماد على حراسات منطقية فقط | خطر تكرار القيود عند التزامن/إعادة المحاولة`
- `[FIN-10] P2 | المدفوعات | PaymentService.php:269-323 | createHostedCheckout بلا قفل فريد ضد التزامن | قراءة existing غير مقفلة | احتمال ازدواج دفع/محاولات متوازية`
- `[FIN-11] P2 | المصروفات | schema.sql:649 (expenses) | المصروف غير مرتبط بحساب (لا account_id) | information_schema تأكد غياب العمود | تعذّر ترحيل المصروف لحساب دفتري`
- `[FIN-12] P2 | المستردات | PaymentService.php:400-443 | refund لا ينشئ قيداً عكسياً ولا يعيد أثر المحفظة/العمولة | الكود يحدّث الحالة فقط | أثر مالي عالق بلا تسوية دفتري`
- `[FIN-13] P2 | السندات | CompanyFinanceService.php:303-319 | postVoucherToAccount أحادي الطرف ويحدّث الرصيد مباشرة | لا طرف مقابل في السند | أرصدة مضلّلة؛ لا أثر مزدوج`
- `[FIN-14] P3 | الفواتير | InvoiceService.php:16-42 | idempotency بحسب payment_id؛ snapshot نصي JSON غير موحّد | قراءة الكود؛ invoices=0 (غير متحقق بيانات) | ضعف ضمان عدم التكرار عند تعدد المسارات`
- `[FIN-15] P3 | التقريب | currencies (YER decimal_places=0) + AgentService.php number_format(...,2) | عدم اتساق دقة التقريب بين العملة والحركات | DB: YER dp=0 لكن الحركات بمنزلتين | فروقات تقريب تراكمية صغيرة`
- `[FIN-16] INFO | تغطية البيانات | invoices/payment_attempts/refunds/company_settlements = 0 | مسارات الفواتير/المدفوعات/المستردات/التسويات غير مُختبرة على بيانات حقيقية | COUNT(*) على الجداول | لا يمكن تأكيد السلوك الفعلي → «غير متحقق»`

---

## ملحق: أبرز الأدلة (استعلامات قراءة فقط)

```sql
-- توازن القيود (account_transactions)
SELECT COUNT(*) n, COALESCE(SUM(debit_amount),0) d, COALESCE(SUM(credit_amount),0) c
FROM account_transactions;              -- n=4, d=80000.00, c=0.00  → غير متوازن

-- مطابقة أرصدة المحافظ بمجموع الحركات
SELECT w.id, w.balance AS stored,
  COALESCE((SELECT SUM(t.credit_amount)-SUM(t.debit_amount)
            FROM agent_wallet_transactions t WHERE t.agent_wallet_id=w.id),0) AS tx_net
FROM agent_wallets w;                    -- كل الصفوف: stored = tx_net (تطابق تام)

-- سعر الصرف التاريخي غير مملوء
SELECT COUNT(*) total, SUM(exchange_rate_used IS NULL) null_fx FROM bookings; -- 19, 19

-- المحافظ الراسبة/السلبية
SELECT id, agent_id, balance, used_debt FROM agent_wallets WHERE balance<0;   -- id=4: -20000, debt=0
```

**تم حذف السكريبتات المؤقتة بعد الانتهاء. لم يُجرَ أي تعديل على ملفات المشروع أو قاعدة البيانات.**
