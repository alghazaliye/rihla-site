# تقرير تدقيق سلامة بيانات منصة «رِحلة» (Rihla)

> **نوع المهمة:** تدقيق سلامة بيانات — قراءة فقط (READ-ONLY)، بدون أي تعديل.
> **المسار:** `C:\xampp\htdocs\rihla-site` — قاعدة `rihla` على `127.0.0.1:3307` (MariaDB 10.4.28).
> **PHP CLI:** `C:\xampp\php\php.exe` (PDO، `SET SESSION TRANSACTION READ ONLY`).
> **تاريخ التقرير:** 2026-12-14

---

## 1. منهجية الفحص

نُفّذت استعلامات `SELECT`/`LEFT JOIN`/`COUNT` فعلية على الجداول التي تحوي بيانات، وتغطي:

- السجلات اليتيمة على العلاقات المنطقية (FK وعلاقات منطقية غير مفروضة).
- اتساق المبالغ المالية والقيم غير المنطقية (سالبة/صفرية).
- حقول التواريخ (`NULL` في حقول جوهرية، `updated_at < created_at`).
- تكرار المراجع المالية.
- اتساق المخزون (seat inventory) والأغراض المالية (segments/tickets).
- اتساق المستأجرين (tenant consistency) بين `company_id` في الجداول المتسلسلة.

### «غير متحقق»
- **الفحوص المالية تعتمد على البيانات الحالية فقط**؛ لا يمكن استنتاج صحة منطق الأعمال لكل سيناريو (مثل الحجوزات بالائتمان للوكلاء). المواضع المحتملة التي تحتاج تأكيداً من المالك وُصفت صراحةً.
- عدد سجلات بعض الجداول المالية صغير جداً (bookings=19، payments=17)، لذا النتائج مؤشر لا إحصاء شامل.

---

## 2. الملخص التنفيذي

| المستوى | العدد |
|---|---|
| **P0** (حرِج) | 0 |
| **P1** (مرتفع) | 2 |
| **P2** (متوسط) | 6 |
| **P3** (منخفض) | 2 |
| **INFO** (معلوماتي) | 2 |
| **الإجمالي** | **12** |

---

## 3. السجلات اليتيمة (Orphans)

فحص العلاقات المفروضة بـFK (LEFT JOIN/COUNT) أعاد **صفر** يتيم لكل من: bookings→trips/companies/customers/agents/currencies، booking_seats→bookings/booking_passengers/bus_seats، booking_segments→bookings/route_segments، payments→bookings/currencies، tickets→bookings/booking_passengers/booking_seats، trips→companies/routes/buses، route_segments→routes/route_stops، company_settlements→companies/agents، notifications→users، user_roles→users/roles. (168 FK تحمي هذه العلاقات).

لكن العلاقات **غير المفروضة بـFK** أظهرت يتامى:

### [DB-21] P1 — مدفوعات تشير إلى بنوك غير موجودة
- **العدد: 3 مدفوعات** من أصل 4 ذات `bank_id`.
- `banks` يحوي صفاً واحداً فقط (`id=1`)، والمدفوعات التالية بحالة `completed` تشير إلى بنوك غير موجودة:
  - payment_id **2** → bank_id **2** (booking 36، bank_transfer، completed)
  - payment_id **4** → bank_id **3** (booking 39، bank_transfer، completed)
  - payment_id **7** → bank_id **4** (booking 42، bank_transfer، completed)
- **الاستعلام:** `SELECT COUNT(*) FROM payments p LEFT JOIN banks b ON p.bank_id=b.id WHERE p.bank_id IS NOT NULL AND b.id IS NULL` = **3**.
- **الأثر:** مرجع بنكي مفقود في سجل مالي مكتمل (لا وجود لـFK يحمي `payments.bank_id` — انظر DB-02).

### [DB-25] P2 — مسافرون يتامى (بلا حجز)
- **العدد: 7 مسافرين** من أصل 28 غير مرتبطين بأي `booking_passengers`: ids **1, 29, 30, 36, 37, 39, 46** (منها 4 بـ`customer_id=NULL`).
- **الاستعلام:** `SELECT COUNT(*) FROM passengers p LEFT JOIN booking_passengers bp ON bp.passenger_id=p.id WHERE bp.id IS NULL` = **7**.
- **الأثر:** بيانات مسافرين معلّقة دون حجز (قد تكون من حجوزات منتهية/محذوفة)؛ تضخم جدول المسافرين وفقدان أثر التدقيق. علاقة `passengers` غير مفروضة بحذف تتالي.

### [DB-28] P3 — مقاعد بلا تذاكر
- **العدد: 2 مقعد** (`booking_seat_id` 24 و25) بلا صف مقابل في `tickets`، وكلاهما لحجوزات بحالة `expired` (booking 61 و62).
- **الاستعلام:** `SELECT COUNT(*) FROM booking_seats bs LEFT JOIN tickets t ON t.booking_seat_id=bs.id WHERE t.id IS NULL` = **2**.
- **الأثر:** منخفض؛ الحجوزات منتهية (لم تُصدر تذاكر لها) — سلوك متوقع، لكن يُفضّل تأكيده.

---

## 4. القيم غير المنطقية (المالية)

### [DB-20] P1 — رصيد محفظة وكيل سالب
- محفظة `agent_wallets.id=4` (agent_id=3، currency_id=1) برصيد **-20000.00**، مع `credit_limit=0.00` و`used_debt=0.00` و`minimum_balance=0.00`.
- **الاستعلام:** `SELECT COUNT(*) FROM agent_wallets WHERE balance<0` = **1**.
- **الأثر:** رصيد سالب رغم تعطيل حد الائتمان (`credit_limit=0`) — إما خلل في مسار الخصم أو بيانات اختبار؛ خطر محاسبي على الوكيل.

نتائج مطمئنة (صفر مخالفة):
- `payments.amount<=0`, `refunds.amount<=0`, `bookings.total_amount<=0`, `bookings.subtotal/discount<0`.
- `agent_wallet_transactions` (debit/credit سالب), `agent_commissions.amount<0`, `invoices.total_amount<0`, `expenses.amount<=0`, `segment_prices.amount<=0`, `trip_segment_prices.amount<=0`, `vouchers.amount<=0`.

### [DB-27] P2 — عمولة بالغة الصفر بحالة «مستحقة الدفع»
- `agent_commissions.id=1` (agent_id=3، booking_id=40) بـ`amount=0.00` و`status='payable'`.
- **الأثر:** عمولة مستحقة صفرية تُربك التسويات؛ يجب استبعادها أو ضبط حالتها.

---

## 5. اتساق الحجوزات والمدفوعات

### [DB-22] P2 — حجوزات مؤكدة بلا أي سجل دفع
- **العدد: 2** حجز بحالة `confirmed` و`payment_status='pending'` بلا أي صف في `payments`:
  - booking_id **5** — `BK-2026-860382` — إجمالي **50000.00** — company 2
  - booking_id **31** — `BK-2026-761472` — إجمالي **60000.00** — company 2
- **الاستعلام:** `SELECT COUNT(*) FROM bookings b LEFT JOIN payments p ON p.booking_id=b.id WHERE b.status IN ('confirmed','completed') AND p.id IS NULL` = **2**.
- **الأثر:** إما حجوزات ائتمان وكيل/شركة (متوقع منطقياً) أو ناقصة الدفع فعلياً — **يحتاج تأكيداً**؛ في حال عدم وجود مسار ائتمان مطابق فهي تسرّب مالي.

نتائج مطمئنة:
- لا حجوزات `paid` بلا مدفوعات (0)، ولا مدفوعات `completed` بحجز غير `paid` (0).
- مجموع مدفوعات الحجز لا يتجاوز `total_amount` (0 تجاوز).
- `bookings.total_amount = subtotal - discount + tax` لكل الحجوزات (0 مخالفة).

---

## 6. تكرار المراجع المالية

### [DB-23] P2 — تكرار `payments.reference_number`
- **3 مجموعات مكررة:**
  - `TEST-BANK_TRANSFER` → 3 مدفوعات (ids 2،4،7)
  - `TEST-COMPANY` → 3 مدفوعات (ids 1،3،6)
  - `TEST-AGENT` → 2 مدفوعتان (ids 5،8)
- **الاستعلام:** `... GROUP BY reference_number HAVING COUNT(*)>1` أعاد 3.
- **الملاحظة:** القيم تبدو بيانات اختبار (`TEST-*`)، لكن **لا يوجد قيد UNIQUE على `payments.reference_number`**؛ لذا تكرار مرجع دفع حقيقي مسموح ويشكّل خطر تسوية.

نتائج مطمئنة: لا تكرار في `bookings.booking_number`، `tickets.ticket_number`، `invoices.invoice_number`، `refunds.idempotency_key`، ولا تكرار `provider_payment_id`.

---

## 7. اتساق المخزون (Seat Inventory) والأغراض

### [DB-24] P2 — علم `trip_seat_inventory.is_available` غير متزامن
- **19 مقعداً محجوزاً** بحجوزات نشطة (`pending`/`confirmed`) ما زالت `is_available=1` (كلها على trips الخاص بـcompany 1).
- **الاستعلام:** `SELECT COUNT(*) FROM booking_seats bs JOIN bookings b ON b.id=bs.booking_id AND b.status IN ('pending','confirmed') JOIN trip_seat_inventory i ON i.trip_id=b.trip_id AND i.bus_seat_id=bs.bus_seat_id WHERE i.is_available=1` = **19**.
- **الأثر:** الحقل المُدوَّل `is_available` لا يُحدَّث عند الحجز؛ أي منطق يقرأه مباشرة قد يعرض مقاعد متاحة كذباً. (الاتجاه المعاكس: لا يوجد مقعد `is_available=0` بلا حجز نشط = 0).

### [DB-26] P2 — عدم تطابق `trips.seat_count` مع المخزون
- `trips.id=1` (company 1، `NO-1001`) بـ`seat_count=0` بينما لديه **20 صف** في `trip_seat_inventory`.
- **الاستعلام:** `... GROUP BY t.id,t.seat_count HAVING t.seat_count<>c` أعاد 1 صف.
- **الأثر:** حقل سعة منقول غير موثوق (0 مقابل 20 فعلي) — يؤثر في العرض/التحقق من السعة.

### [DB-29] P3 — عدم اتساق مبلغ التذكرة مع سعر المقطع
- **4 تذاكر** مبلغها `100000.00` بينما `booking_segments.unit_amount` المقابل لها `50000.00` (التذاكر تخص الحجزين `BK-2026-626678`/id 68 و`BK-2026-080218`/id 69، ولكل منهما مسافران ومقطع واحد بـ50000).
- **الاستعلام:** `SELECT COUNT(*) FROM tickets t JOIN booking_seats bs ON bs.id=t.booking_seat_id JOIN booking_segments seg ON seg.booking_id=t.booking_id WHERE ABS(t.amount-seg.unit_amount)>0.01` = **4**.
- **التحليل:** `total_amount=100000 = unit_amount(50000) × 2 (مسافران)`، لكن مبلغ التذكرة الواحدة سُجّل 100000 (إجمالي الحجز) بدل مبلغ المقعد الواحد. بقية 15 تذكرة متوازنة. **يحتاج تأكيداً** (قد تكون بيانات تجريبية).

---

## 8. حقول التواريخ والقيم الحرجة

- **لا يوجد** أي جدول يحوي `updated_at < created_at` (فحص عام عبر كل الجداول التي تملك العمودين أعاد صفر مخالفة).
- `trips.arrival_at < departure_at` = 0، ولا `NULL` في `trips.departure_at`، `bookings.held_until`، `payments.created_at`، `tickets.issued_at`.
- `customers` هو الجدول الوحيد بلا عمود `updated_at` (له `created_at` فقط) — **[DB-30] INFO**.

---

## 9. اتساق المستأجرين (Tenant Consistency) — سليم

جميع فحوص تطابق `company_id` عبر السلاسل أعادت **0 مخالفة**:
- `trips.company_id` = `routes.company_id` و`buses.company_id` = 0.
- `bookings.company_id` = `trips.company_id` = `routes.company_id` = 0.
- `agents.company_id` = `bookings.company_id` (حجوزات الوكيل) و= `trips.company_id` = 0.
- `company_settlements.company_id` = `agents.company_id` = 0.

---

## 10. قائمة مشكلات سلامة البيانات

| # | المستوى | الوحدة | الجدول | الوصف | الدليل | الأثر |
|---|---|---|---|---|---|---|
| DB-20 | P1 | المحافظ/الوكلاء | `agent_wallets` | رصيد سالب -20000 لوكيل بلا حد ائتمان | `balance<0` = 1 (id=4) | خلل محاسبي |
| DB-21 | P1 | المدفوعات/البنوك | `payments` | 3 مدفوعات مكتملة تشير لبنوك غير موجودة | LEFT JOIN = 3 (ids 2,4,7) | مرجع بنكي يتيم |
| DB-22 | P2 | الحجوزات | `bookings` | حجز مؤكد بلا سجل دفع (50000، 60000) | ids 5,31 | تسرّب مالي محتمل |
| DB-23 | P2 | المالية | `payments` | مرجع دفع مكرر ولا UNIQUE | 3 مجموعات `TEST-*` | خطر تسوية |
| DB-24 | P2 | المخزون | `trip_seat_inventory` | 19 مقعداً محجوزاً بحالة متاحة | `is_available=1` = 19 | عرض خاطئ للتوفر |
| DB-25 | P2 | المسافرون | `passengers` | 7 مسافرين يتامى بلا حجز | LEFT JOIN = 7 | بيانات معلّقة |
| DB-26 | P2 | الرحلات | `trips` | seat_count=0 مقابل 20 بالمخزون | trip id=1 | سعة غير موثوقة |
| DB-27 | P2 | العمولات | `agent_commissions` | عمولة payable بقيمة 0.00 | id=1 | إرباك تسويات |
| DB-28 | P3 | التذاكر | `booking_seats` | مقعدان بلا تذكرة (حجوزات expired) | ids 24,25 | منخفض |
| DB-29 | P3 | التذاكر | `tickets` | مبلغ التذكرة = إجمالي الحجز بدل سعر المقعد | 4 تذاكر | تضخم مبلغ |
| DB-30 | INFO | العملاء | `customers` | لا عمود updated_at | المخطط | ثانوي |
| DB-31 | INFO | الحجوزات | `bookings` | 15/19 بلا عميل و16/19 بلا وكيل | `customer_id/agent_id` | بالتصميم |
