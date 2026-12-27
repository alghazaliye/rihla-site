# تدقيق الأداء والاعتمادية — مشروع «رِحلة» (Rihla)

> نوع العمل: **تدقيق فقط (قراءة)**. لم يُعدَّل أي ملف من ملفات المشروع، ولم تُنفَّذ أي كتابة على قاعدة البيانات.
> النطاق: طبقة الخدمات في `includes/`، `classes/Database.php`، مخطط قاعدة البيانات (من `information_schema`)، ومسارات القراءة العامة في `api/v1/index.php`.
> تصنيف الخطورة: **P0/P1/P2/P3/INFO**. ما لم يُفحص يُوسم «غير متحقق».

---

## 1. الملخّص التنفيذي

- الاتصال بـ PDO مضبوط جيداً (`ERRMODE_EXCEPTION`, `EMULATE_PREPARES=false`) مع سكربت `loadSchemaCache()` يقرأ أعمدة `information_schema` **لقطةً واحدة** (تخفيف جيد لأول الطلب).
- قفل الصفوف `FOR UPDATE` مُطبَّق في مسارات الكتابة الحرجة (`BookingService`, `AgentService`, `AdminService`, `BookingRequestService`) — جيد لتفادي Race Conditions في حجز المقاعد.
- **أبرز مشكلة:** دالة `expirePendingBookings()` (كتابة + معاملة + إشعارات) تُستدعى على **مسارات القراءة العامة**، ما يحوّل قراءات RFC إلى عمليات كتابة.
- **N+1** مؤكّد في `ReferenceService::addBusFeatures` و`AdminService::seatManagement`، و**N+1 من جهة عميل** في تطبيق Android (`getCities`).
- **غياب Pagination** على عدة مجدولات (`routes`, `bookings`, `tickets`, `admin/operations`).
- لا يوجد **قيد UNIQUE** على `booking_seats(trip_id, seat_number)`؛ منع التعارض يعتمد على منطق التطبيق + `FOR UPDATE` فقط.
- 4 ملفات خدمات ثقيلة (Dashboard/Admin) تُنفّذ عشرات الاستعلامات في نداء واحد.

---

## 2. المشكلات المكتشفة (PERF)

الصيغة: `[المعرّف] الخطورة | المسار/الملف | الوصف | الدليل | الأثر`

- [PERF-01] **P1** | `includes/ReferenceService.php` + `includes/BookingService.php` + `includes/DashboardService.php` | **كتابة على مسارات القراءة:** `expirePendingBookings()` يُستدعى داخل `searchTrips` و`upcomingTrips` و`trip` و`seats` (ReferenceService) وداخل `listFor`/`detailsFor` (BookingService) وداخل `DashboardService::summary` (L17). الدالة تفتح **معاملة**، تقفل صفوفاً بـ`FOR UPDATE`، ثم **تُنفّذ حلقة إشعارات + audit لكل حجز منتهٍ**. | `includes/ReferenceService.php` (searchTrips/upcomingTrips/trip/seats)؛ `includes/BookingService.php:99-125`؛ `includes/DashboardService.php:17` | كل ضربة على نقاط القراءة العامة قد تتحوّل إلى كتابة + قفل + N إشعارات ⇒ خفض زمن الاستجابة وتضخّم `notifications`/`audit_logs`.
- [PERF-02] **P2** | `includes/ReferenceService.php:286-299` | **N+1:** `addBusFeatures()` يُنفّذ `SELECT ... FROM buses WHERE id=:id` **لكل عنصر** بعد جلب القائمة، ويُستدعى في `searchTrips` و`upcomingTrips`. | `includes/ReferenceService.php:158,212,286-299` | عدد استعلامات = عدد الرحلات المعروضة + 1 ⇒ بطء يتضاعف مع حجم النتائج.
- [PERF-03] **P2** | `includes/AdminService.php:78-91` | **N+1:** `seatManagement()` يمرّ على كل حافلة (`foreach`) وينفّذ **4 استعلامات** لكل واحدة (seats, booked seats, layout elements, trips). | `includes/AdminService.php:78-91` | عند 100 حافلة ≈ 400+ استعلام في نداء واحد.
- [PERF-04] **P2** | `api/v1/index.php:857-904`؛ `includes/BookingService.php:630-665,1247-1274`؛ `includes/ReferenceService.php:115-225` | **استعلامات فرعية مترابطة ثقيلة:** `tickets` GET (4 استعلامات/صف)، `listFor` (customer_name/phone/payment_channel/bank/review)، `bookingDetails` (6 استعلامات مترابطة + 3 إضافية)، و`searchTrips`/`upcomingTrips` (price_previous/change_type/rating/count/recommendation). | كما في الأدلة | تكلفة عالية لكل صف؛ تتضاعف مع نمو البيانات (تفتقر لتجميع مسبق/جداول مساعدة).
- [PERF-05] **P2** | `api/v1/index.php:705,773,857`؛ `includes/AdminService.php:35-63` | **غياب Pagination/LIMIT:** `routes` GET، `bookings` GET، `tickets` GET بلا حد؛ و`AdminService::operations` يجلب ~**19** مجموعة بيانات (cities/companies/company_images/routes/route_stops/...) بلا ترقيم. | `api/v1/index.php:705-711,773-776,857-904`؛ `includes/AdminService.php:46-63` | استهلاك ذاكرة متزايد، زمن استجابة خطّي مع الجدول الكامل، احتمال OOM/timeout.
- [PERF-06] **P2** | `includes/DashboardService.php:245-413` | `overview()` يُنفّذ **أكثر من 20 استعلاماً** لكل نداء (metrics, extra, agents, companies, trips, seats, series, upcoming, top_companies/agents (باستعلامات فرعية للتقييمات), alerts, latest, options, fixedPeriodCards (5 استعلامات + فترة × 3 أعمدة)). | `includes/DashboardService.php:271-412,434-482` | زمن استجابة مرتفع لصفحة اللوحة الرئيسية تحت أي حمل.
- [PERF-07] **P2** | جدول `booking_seats` | **لا قيد UNIQUE على (trip_id, seat_number):** الفهرس الموجود `idx_booking_seats_conflict (bus_seat_id, booking_id)` **غير فريد**. منع تعارض المقاعد يعتمد كلياً على `FOR UPDATE` + الفحص المنطقي (`origin_stop_order < :destination_order AND destination_stop_order > :origin_order`). | `information_schema.STATISTICS` → `booking_seats` | أي مسار كتابة لا يمرّ عبر نفس قفل/فحص `BookingService::create` (L128-308) قد يُنتج حجز مزدوج لنفس المقعد. حماية هشّة على مستوى القاعدة.
- [PERF-08] **P3** | `includes/AdminService.php:167` | **بناء استعلام بـ string interpolation:** `'SELECT COUNT(*) FROM booking_seats WHERE bus_seat_id=' . (int) $oldId`. الأمان مضمون بسبب التحويل `(int)`، لكنه نمط خطر قابل للنسخ الخاطئ. | `includes/AdminService.php:167` | مخاطرة صيانة منخفضة (لا حقن فعلي بسبب cast).
- [PERF-09] **P2** | `includes/ReferenceService.php:115-225` + `expirePendingBookings` | مسارات القراءة العامة (`trips/search`, `trips/upcoming`, `trips/{id}`, `trips/{id}/seats`) تجمع: استدعاء كتابة (PERF-01) + استعلامات فرعية ثقيلة + N+1 (PERF-02) في نفس النداء. | `includes/ReferenceService.php` | تضافر العوامل يجعل أبطأ المسارات هي الأكثر استخداماً من العملاء.
- [PERF-10] **P3** | `includes/BookingService.php` (createPassenger L806-832) | منع تكرار رقم الجواز داخل الرحلة يعتمد على `FOR UPDATE` + فحص منطقي، بينما الفهرس على `passengers.passport_number` **غير فريد** (`idx_passengers_passport`). | `information_schema.STATISTICS` → `passengers` | احتمال تسرّب تكرار جواز تحت تسابق عالٍ.
- [PERF-11] **P3** | طبقة القراءة المتعددة | عدة عمليات قراءة متعدّدة الاستعلامات (Dashboard/operations) لا تُغلَّف في معاملة/لقطة موحّدة، فقد تُرصد قيم غير متسقة لحظياً بين استعلامات نفس النداء. | `includes/DashboardService.php`؛ `includes/AdminService.php:35-63` | اتساق لحظي أقل (ليس خطأ وظيفي عادةً).
- [PERF-12] **INFO** | `classes/Database.php` (`loadSchemaCache`), `includes/Auth.php:14-29` | **إيجابي:** فحوص المخطط تُنفَّذ فقط عند `schema_bootstrap=true` (معطَّلة افتراضياً) لتجنّب قفل metadata على أول الطلب؛ و`loadSchemaCache` يقرأ الأعمدة مرة واحدة. | `includes/Auth.php:14-29`؛ `classes/Database.php` | تحسين أداء مقصود وموفّق لأول الطلب.
- [PERF-13] **INFO** | `includes/BookingService.php`, `includes/AgentService.php`, `includes/AdminService.php` | **إيجابي:** استخدام `FOR UPDATE` و`Database::transaction()` في مسارات الكتابة (الحجز، المحفظة، الحوكمة) يقلّل Race Conditions. `PaymentService::handleWebhook` يمنع التكرار عبر `payment_webhook_events` (uq provider+event_id) + `FOR UPDATE` على `payments`. | `includes/BookingService.php:128-308`؛ `includes/AgentService.php`؛ `includes/PaymentService.php:343` | موثوقية كتابة جيدة.
- [PERF-14] **P3** | `api/v1/index.php:2012-2019` | `notifications` GET يستخدم `LIMIT 100` (جيد) لكن ينفّذ **استعلاماً منفصلاً** لعدّ غير المقروء، ويستدعي `expirePendingBookings` في مسار الإشعارات. | `api/v1/index.php:2012-2019` | نداءان لكل تحميل إشعارات + كتابة محتملة.

---

## 3. تحليل الفهارس (Indexes) من المخطط الفعلي

| الجدول | الفهارس الحاسمة | ملاحظة |
|--------|------------------|--------|
| `bookings` | UNIQUE `booking_number`؛ `idx_bookings_trip_status (trip_id,status,held_until)`؛ `idx_bookings_company_status`؛ `idx_bookings_agent`؛ `idx_bookings_customer` | تغطية جيدة لاستعلامات الحجوزات/التقارير. |
| `booking_seats` | `idx_booking_seats_conflict (bus_seat_id, booking_id)` — **غير فريد** | لا UNIQUE على `(trip_id, seat_number)` ⇒ [PERF-07]. |
| `trip_seat_inventory` | UNIQUE `uq_trip_inventory_seat (trip_id, bus_seat_id)` | جيد لمنع تكرار مقاعد المخزون. |
| `bus_seats` | UNIQUE `uq_bus_seat_code (bus_id, seat_code)` | جيد. |
| `trips` | `idx_trips_search (company_id,route_id,status,departure_at)` | يخدم `trips/search` و`upcoming`. |
| `passengers` | `idx_passengers_passport (passport_number)` — **غير فريد** | [PERF-10]. |
| `notifications` | `idx_notifications_user_read (user_id,read_at,created_at)` | جيد لعدّ غير المقروء. |
| `login_attempts` | `idx_login_attempts_email_ip_date (email,ip_address,attempted_at)` | يخدم Rate Limiting. |
| `payment_attempts` | UNIQUE `uq_payment_attempt_idempotency (provider_code,idempotency_key)` | جيد لـ Idempotency. |
| `api_tokens` | UNIQUE `token_hash`؛ `fk_api_tokens_user` | **الجدول فارغ حالياً (0 صف)** — لا حركة Bearer فعلية في البيئة المفحوصة. |
| `audit_logs` | (حسب الجرد) **451 صفاً** | يزداد بفعل [PERF-01] (تدقيق لكل انتهاء حجز). |

> ملاحظة: أعداد الصفوف أعلاه تقديرية من `TABLE_ROWS` (إحصاء InnoDB) وليست دقيقة تماماً.

---

## 4. المعاملات (Transactions) و Race Conditions

- **إيجابي:** `BookingService::create` (L128-308) يفتح معاملة، يقفل `trips` بـ`FOR UPDATE` (يشترط `status='open'` و`departure_at > NOW()`)، ثم لكل مقعد يقفل `trip_seat_inventory`+`bus_seats` ويتحقق من تداخل `booking_seats`. هذا يمنع الحجز المزدوج عملياً.
- **إيجابي:** `PaymentService::handleWebhook` يجمع `FOR UPDATE` على `payments` مع منع التكرار عبر جدول أحداث الـwebhook.
- **هشّ:** غياب قيد UNIQUE على مستوى القاعدة في `booking_seats` يعني أن أي مسار حجز مستقبلي لا يلتزم بنفس تسلسل الأقفال يُهدّد بالتعارض — يوصى بقيد UNIQUE احتياطي (إن كان منطق العمل يسمح).
- **غير متحقق:** سلوك `expirePendingBookings` تحت تزامن عالٍ (deadlocks محتملة بين قفل الحجز وقفل المخزون) — يحتاج اختبار حمل.

---

## 5. الإحصاءات

### توزيع مشكلات الأداء حسب الخطورة

| الخطورة | العدد |
|---------|-------|
| P0 | 0 |
| P1 | 1 |
| P2 | 7 |
| P3 | 4 |
| INFO | 2 |
| **الإجمالي** | **14** |

### أهم 5 مشكلات أداء

1. **[PERF-01] (P1)** — `expirePendingBookings()` (كتابة + حلقة إشعارات) على مسارات القراءة العامة ⇒ أكبر خطر أداء.
2. **[PERF-04] (P2)** — استعلامات فرعية مترابطة ثقيلة في `tickets`/`listFor`/`bookingDetails`/`searchTrips`.
3. **[PERF-05] (P2)** — غياب Pagination/LIMIT على `routes`/`bookings`/`tickets`/`admin/operations`.
4. **[PERF-06] (P2)** — `DashboardService::overview` بأكثر من 20 استعلاماً للنداء.
5. **[PERF-07] (P2)** — لا قيد UNIQUE على `booking_seats(trip_id, seat_number)` ⇒ حماية تعارض هشّة.

---

## 6. حدود التدقيق

- **لم تُعدَّل أي ملفات** ولم تُكتب أي بيانات؛ فحص المخطط تم عبر `SELECT` على `information_schema` فقط.
- لم يُجرَ **اختبار حمل فعلي**؛ الأحكام مبنية على تحليل ساكن للكود والفهارس. قياسات زمن التنفيذ «غير متحقّقة».
- فحص الفحوص الداخلية لكل دالة في `CompanyFinanceService`/`AdminService` لم يكتمل بالتفصيل (انظر تقرير API).
