# تقرير التدقيق الشامل — لوحة الوكيل ونظام الحجوزات والإلغاء/التعديل/التأجيل

**المشروع:** `C:\xampp\htdocs\rihla-site`
**الرابط:** `http://localhost:8081/rihla-site/`
**نوع التقرير:** تدقيق فقط (لا يتضمن أي تعديل برمجي)
**الغرض:** توثيق الموجود فعلياً، والموجود الناقص، وغير الموجود، والمشكلات، وخطة التطوير — قبل بدء أي تطوير.

> ملاحظة منهجية: هذا التقرير مبني على فحص فعلي لملفات PHP و JavaScript و موجّه API، وعلى استعلام مباشر لبنية قاعدة البيانات الحقيقية `rihla` عبر `information_schema`. لم يُعتمد على أسماء الملفات فقط، ولم تُستخدم أي بيانات وهمية.

---

## 0. ملخص تنفيذي

| المحور | الخلاصة |
| --- | --- |
| لوحة الوكيل | موجودة وتعمل كصفحة واحدة `agent.php?page=...` بـ 8 صفحات. لا توجد مسارات نظيفة `/agent/...`. |
| محرك البحث | موجود للعملاء، ومُعاد استخدامه داخل "حجوزاتي" للوكيل عبر `RihlaPublicTemplate`. |
| اختيار المقاعد | موجود ويُعاد استخدامه داخل نموذج الحجز الإداري (`openAdminBookingForm`). |
| إنشاء الحجز + التحقق المالي | موجود ومكتمل في `BookingService::create` و `chargeAgentWallet`. |
| طلبات الإلغاء/التعديل/تغيير المسار | موجودة (Backend + API + واجهة) مع احتساب غرامات حقيقي. |
| طلب تأجيل الرحلة (reschedule) | **غير موجود إطلاقاً** (لا نوع طلب، ولا جدول، ولا عمود سعر فرق). |
| تعديل المقاعد فعلياً | **غير موجود** — `modify` يعدّل بيانات المسافرين والمسار فقط، لا المقاعد. |
| فرق السعر عند تغيير المسار | **غير موجود** — لا حساب فرق ولا عمود لتخزينه. |
| استرداد لمحفظة الوكيل | **غير موجود** رغم أن enum الحركات يدعم `refund` و `settlement` و `debt_payment` و `admin_adjustment`. |
| موافقات الشركة/المدير | موجودة وتُدار عبر مسار مشترك `booking-requests/{id}/decide` و `/execute` بنطاق `TenantScope`. |
| حماية `agent.php` | لا يوجد حاجز صلاحيات على مستوى الخادم داخل الملف؛ الحماية تعتمد على الواجهة (JS) + حماية الـ API. |

---

## القسم الأول: الموجود فعلياً

### 1.1 جدول الوظائف المطلوبة وحالتها

| الوظيفة | الملفات الموجودة | الجداول الموجودة | حالة التنفيذ | الملاحظات |
| --- | --- | --- | --- | --- |
| لوحة الوكيل | [agent.php](file:///c:/xampp/htdocs/rihla-site/agent.php)، [app.js](file:///c:/xampp/htdocs/rihla-site/assets/js/app.js) | users, roles, permissions, agents | مكتمل (كهيكل صفحة واحدة) | 8 صفحات عبر `?page=`؛ لا مسارات `/agent/...` نظيفة. |
| البحث عن الرحلات | `assets/js/public-template.js` (`searchForm`)، `app.js` (`agentTripSearchPanel`, `bindAgentTripSearch`) | trips, routes, route_segments, trip_segment_prices | مكتمل | يُعاد استخدام محرك العملاء نفسه عبر `trips/search`. |
| بطاقات الرحلات | `public-template.js` (`renderTripCard`, `bindResults`) | trips, companies, route_segments | مكتمل | نفس بطاقات العميل (تطابق تصميم وبيانات). |
| اختيار المقاعد | [app.js](file:///c:/xampp/htdocs/rihla-site/assets/js/app.js#L1427-L1442) (`openAdminBookingForm`) | trip_seat_inventory, bus_seats, booking_seats | مكتمل | نفس مخطط/ألوان المقاعد عبر `trips/{id}/seats`. |
| إنشاء الحجز | [BookingService.php](file:///c:/xampp/htdocs/rihla-site/includes/BookingService.php#L128-L283) | bookings, booking_segments, booking_passengers, passengers, booking_seats, payments, tickets | مكتمل | Transaction + `FOR UPDATE` + منع تعارض المقاعد المتداخلة. |
| التحقق من الرصيد | [BookingService.php](file:///c:/xampp/htdocs/rihla-site/includes/BookingService.php#L685-L713) (`chargeAgentWallet`)، [AgentService.php](file:///c:/xampp/htdocs/rihla-site/includes/AgentService.php#L146-L156) | agent_wallets, agent_wallet_transactions | مكتمل | `booking_available = balance + GREATEST(0, credit_limit − used_debt)`. |
| حد المديونية | `AgentService::updateFinancialSettings`، `chargeAgentWallet` | agents.credit_enabled, agent_wallets.credit_limit/used_debt | مكتمل | يوجد `block_at_minimum_balance` و `financially_blocked`. |
| طلب الإلغاء | [BookingRequestService.php](file:///c:/xampp/htdocs/rihla-site/includes/BookingRequestService.php#L103-L192) | booking_requests, booking_request_logs | مكتمل | يمنع الطلب المكرر المفتوح، ويلتزم بسياسة الشركة. |
| سياسة الإلغاء | `BookingRequestService::policy/saveCompanyPolicy/savePlatformPolicy` | company_fee_policies, platform_fee_policy | مكتمل | نسبة + مبلغ ثابت + حد أدنى للساعات قبل السفر. |
| طلب تعديل المقاعد | BookingRequestService (`modify`) | booking_requests | **جزئي** | يعدّل بيانات المسافرين والمسار، **لا يغيّر المقاعد**. |
| طلب تغيير المسار | BookingRequestService (`route_change`, `executeChange` → `segment_id`) | booking_requests, booking_segments, route_segments | **جزئي** | يغيّر المقطع فقط؛ لا يحسب فرق سعر. |
| طلب التأجيل | — | — | **غير موجود** | لا نوع طلب ولا سعر فرق ولا سفرة بديلة. |
| احتساب فروقات الأسعار | `computePenalty` | — | **جزئي/محدود** | يحسب غرامة/استرداد الإلغاء فقط، لا فرق سعر رحلة بديلة. |
| موافقات الشركة | `BookingRequestService::decide/execute` + نطاق الشركة | booking_requests, booking_request_logs, audit_logs | مكتمل | عبر المسار المشترك `booking-requests/{id}/decide`. |
| موافقات المدير | نفس المسار بنطاق `super_admin` (`TenantScope::isSuperAdmin`) | booking_requests, audit_logs | مكتمل | المدير يرى كل الشركات. |
| الإشعارات | [NotificationService.php](file:///c:/xampp/htdocs/rihla-site/includes/NotificationService.php) | notifications | مكتمل (جزئياً للعمليات الجديدة) | يُرسل عند الإنشاء والقرار والتنفيذ؛ يحتاج تغطية كاملة للسيناريوهات الجديدة. |
| سجل الطلبات | `BookingRequestService::logAction/listFor/details` | booking_request_logs | مكتمل | يسجل created/decision/executed مع القرار والوقت. |

### 1.2 المسارات (Routing) الفعلية

- إعادة كتابة عامة في [.htaccess](file:///c:/xampp/htdocs/rihla-site/.htaccess#L30-L34): `api/v1/(.*)` → `api/v1/index.php?route=$1`.
- صفحات عامة نظيفة فقط: `search/`، `choose-seats/{trip}/{segment}/`، `passenger-details/...`، `payment/`، `bookings/`، `ticket/{id}/` → تُوجَّه إلى `customer.php`.
- **لا توجد أي قاعدة إعادة كتابة لمسار `/agent/...`** (مؤكد بفحص كامل لـ `.htaccess`).
- `agent.php` ملف مستقل يُفتح مباشرة، ويتحكم بمنطق الصفحة عبر `?page=` المُتحقَّق منه بقائمة بيضاء في [agent.php](file:///c:/xampp/htdocs/rihla-site/agent.php#L15-L17).

### 1.3 واجهات API الخاصة بالوكيل والطلبات (من [index.php](file:///c:/xampp/htdocs/rihla-site/api/v1/index.php))

| المسار | الطريقة | الموقع | الوظيفة |
| --- | --- | --- | --- |
| `agent/wallet` | GET | [L1148](file:///c:/xampp/htdocs/rihla-site/api/v1/index.php#L1148) | أرصدة محافظ الوكيل |
| `agent/transactions` | GET | [L1158](file:///c:/xampp/htdocs/rihla-site/api/v1/index.php#L1158) | كشف حساب الوكيل |
| `agent/commissions` | GET | [L1163](file:///c:/xampp/htdocs/rihla-site/api/v1/index.php#L1163) | عمولات الوكيل |
| `agent/bookings` | GET | [L1168](file:///c:/xampp/htdocs/rihla-site/api/v1/index.php#L1168) | حجوزات الوكيل |
| `booking-requests` | GET | [L1178](file:///c:/xampp/htdocs/rihla-site/api/v1/index.php#L1178) | قائمة الطلبات حسب النطاق |
| `booking-requests/report` | GET | [L1191](file:///c:/xampp/htdocs/rihla-site/api/v1/index.php#L1191) | تقرير مجمّع للطلبات |
| `booking-requests` | POST | [L1203](file:///c:/xampp/htdocs/rihla-site/api/v1/index.php#L1203) | إنشاء طلب جديد |
| `booking-requests/{id}/decide` | POST | [L1209](file:///c:/xampp/htdocs/rihla-site/api/v1/index.php#L1209) | قرار (قيد الدراسة/قبول/رفض) |
| `booking-requests/{id}/execute` | POST | [L1217](file:///c:/xampp/htdocs/rihla-site/api/v1/index.php#L1217) | تنفيذ الطلب المعتمد |
| `booking-requests/{id}` | GET | [L1223](file:///c:/xampp/htdocs/rihla-site/api/v1/index.php#L1223) | تفاصيل الطلب + السجل |
| `fee-policy` | GET | [L1230](file:///c:/xampp/htdocs/rihla-site/api/v1/index.php#L1230) | السياسة الفعّالة |
| `company/fee-policy` | PUT | [L1239](file:///c:/xampp/htdocs/rihla-site/api/v1/index.php#L1239) | حفظ سياسة الشركة |
| `platform/fee-policy` | PUT | [L1253](file:///c:/xampp/htdocs/rihla-site/api/v1/index.php#L1253) | حفظ السياسة العامة |
| `admin/agents/{id}/wallet/credit` | POST | [L1311](file:///c:/xampp/htdocs/rihla-site/api/v1/index.php#L1311) | شحن محفظة الوكيل |
| `admin/agents/{id}/financial-settings` | PUT | [L1318](file:///c:/xampp/htdocs/rihla-site/api/v1/index.php#L1318) | إعدادات الائتمان |
| `admin/agents/{id}/transactions` | GET | [L1153](file:///c:/xampp/htdocs/rihla-site/api/v1/index.php#L1153) | كشف حساب الوكيل من الإدارة |

### 1.4 بنية قاعدة البيانات ذات الصلة (مؤكدة بالاستعلام الفعلي)

**`booking_requests`** — الأعمدة الأساسية:
`id, request_number, booking_id, trip_id, company_id, agent_id, requested_by_user_id, request_type ENUM('cancel','modify','route_change'), status ENUM('new','under_review','approved','rejected','executed','cancelled'), current_summary, requested_changes_json, reason, decision_reason, ticket_amount, penalty_rate, penalty_amount, refund_amount, currency_id, fee_snapshot_json, refund_status ENUM('none','pending','refunded'), handled_by_user_id, handled_at, executed_at, created_at, updated_at`.

**`company_fee_policies` / `platform_fee_policy`**:
`cancellation_fee_percent, cancellation_fee_fixed, modification_fee_amount, route_change_fee_amount, allow_cancel, allow_modify, allow_route_change, cancel_min_hours_before, modify_min_hours_before, terms_ar, updated_by_user_id`.

**`agent_wallets`**: `agent_id, currency_id, balance, credit_limit, used_debt, minimum_balance, updated_at`.

**`agent_wallet_transactions`**: `transaction_type ENUM('top_up','deduction','booking','credit_usage','debt_payment','refund','settlement','commission','admin_adjustment'), debit_amount, credit_amount, balance_before, balance_after, debt_before, debt_after, performed_by_user_id, reason, created_at`.

**`trip_seat_inventory`**: `trip_id, bus_seat_id, is_available` (علم توفر عام لكل رحلة/مقعد).

**`booking_seats`**: `booking_id, booking_passenger_id, bus_seat_id` — الربط الفعلي بين الحجز والمقعد.

**جداول أخرى مؤثّرة**: `bookings`, `booking_segments`, `booking_passengers`, `passengers`, `tickets`, `payments`, `refunds`, `agent_commissions`, `notifications`, `audit_logs`, `currencies`.

### 1.5 الآلية الحالية لإتاحة المقعد (مهمة)

إتاحة المقعد تُحسب ديناميكياً عبر استعلام فرعي على `booking_seats` + `bookings.status IN ('pending','confirmed')` (انظر [BookingService.php](file:///c:/xampp/htdocs/rihla-site/includes/BookingService.php#L189-L201) و [seatsForSegment](file:///c:/xampp/htdocs/rihla-site/includes/BookingService.php#L532-L557)).
أي أن تغيير حالة الحجز إلى `cancelled` يُحرّر المقعد **ضمنياً** دون تعديل `trip_seat_inventory.is_available`.
هذا يعني: «تحرير المقاعد عند الإلغاء» يعمل ضمنياً عند تغيير `bookings.status`، لكنه **غير مُوثّق صريحاً** وغير مُنفَّذ كخطوة مستقلة عند تغيير المقاعد أو المسار.

---

## القسم الثاني: الموجود لكنه يحتاج إلى تطوير

1. **فصل لوحة الوكيل إلى صفحات ومسارات مستقلة (متطلب إلزامي)**
   - الحالي: `agent.php?page=home|bookings|wallet|transactions|commissions|tickets|agent_requests|agent_reports`.
   - المطلوب: مسارات نظيفة `/agent/bookings`، `/agent/book-atrip` ... إلخ، مع بقاء `agent.php` لوحة رئيسية فقط.
   - لا توجد حالياً قواعد إعادة كتابة لهذه المسارات؛ يلزم إضافتها في `.htaccess` وتكييف `agent.php` و `app.js` (`agentPageUrl`, `navigateDashboard`, `agentDashboardPages`).

2. **معالجة «تعديل المقاعد» فعلياً**
   - `executeChange` الحالي يحدّث `booking_segments` واسم/هاتف المسافر فقط.
   - ينقص: تحديث `booking_seats.bus_seat_id` بعد إعادة التحقق من التوفر، مع تحرير المقاعد القديمة وتثبيت الجديدة داخل Transaction.

3. **احتساب فرق السعر عند تغيير المسار/التأجيل**
   - لا يوجد حساب `price_difference` ولا تخزينه.
   - ينقص: قراءة سعر المقطع/الرحلة الجديدة من `trip_segment_prices`، مقارنته بالمبلغ الحالي، وإظهار الإضافي/المسترد، ثم تسجيله عند التنفيذ.

4. **الإشعارات الكاملة لسيناريوهات الطلبات**
   - يُرسَل للشركة عند الإنشاء (`sendToBookingManagers`) وللوكيل عند القرار والتنفيذ (`notifyRequester`).
   - ينقص: إشعار المدير صريحاً، وإشعار الوكيل عند «طلب سداد فرق السعر»،/عند «تعذر التنفيذ».

5. **سجل الطلبات وصفحة «جميع طلباتي»**
   - سجل الطلبات موجود في `booking_request_logs` وتفاصيل `booking-requests/{id}`.
   - ينقص: واجهة وكيل مخصّصة لتصفية «جميع طلباتي» بأنواعها (إلغاء/مقاعد/مسار/تأجيل) مع سبب الرفض والملاحظات.

6. **استرداد المبالغ لمحفظة الوكيل**
   - `executeCancel` ينشئ سجل `refunds` ويحدّث `payments.status='refunded'` فقط.
   - ينقص: حركة `refund` على `agent_wallet_transactions` تُعيد المبلغ للرصيد/الدين (مع دعم enum الموجود).

7. **حالات الطلبات**
   - الحالي: 6 حالات (`new, under_review, approved, rejected, executed, cancelled`).
   - الناقص وظيفياً: «قيد التنفيذ» و«تعذر التنفيذ» (يلزم إضافتهما إلى enum الحالة، أو تعيينهما ضمن `booking_request_logs` مع توثيق السبب — قرار تصميمي).

---

## القسم الثالث: غير الموجود

1. **نظام طلب تأجيل الرحلة (reschedule)** — غير موجود بالكامل:
   - لا نوع `reschedule` في `booking_requests.request_type`.
   - لا أعمدة للرحلة/التاريخ البديل ولا لفرق السعر في `booking_requests`.
   - لا إعدادات تأجيل في `company_fee_policies` / `platform_fee_policy`.
   - لا API ولا واجهة.

2. **حساب فرق السعر وتخزينه** — لا أعمدة ولا دالة مخصّصة (فقط غرامة إلغاء/تعديل/مسار ثابت).

3. **تغيير المقاعد كطلب** — لا يعدّل `booking_seats` إطلاقاً.

4. **استرداد/تسوية/سداد دين/تسوية إدارية على محفظة الوكيل** — غير مُنَفّذة برمجياً رغم دعم enum `agent_wallet_transactions` لها (`refund, settlement, debt_payment, admin_adjustment`).

5. **مسارات `/agent/...` النظيفة** — غير موجودة في `.htaccess`.

6. **صفحات مستهدفة بالكامل كصفحات مستقلة**: `book-trip`، `cancellations`، `seat-changes`، `route-changes`، `reschedule`، `requests`، `account-statement`، `payments`، `profile`، `settings` — لا توجد إلا بشكل غير مباشر/جزئي عبر `?page=`.

7. **مسار منفصل لموافقات الشركة** (`company/agent-requests/...`) — غير موجود كـ route فعلي؛ مجرد وصف صلاحية نصّي في الكتالوج. الموافقة تتم عبر المسار المشترك.

---

## القسم الرابع: المشكلات الحالية

1. **حماية `agent.php` على مستوى الخادم**
   - [agent.php](file:///c:/xampp/htdocs/rihla-site/agent.php) لا يحتوي أي حاجز `requireLogin`/`requireRole`. الحماية تعتمد على:
     - الواجهة: `app.js` سطر ~127 يرسم بوابة دخول عند استجابة API بـ 401.
     - الـ API: يُلزم جلسة/صلاحيات.
   - الأثر: يُسلَّم هيكل الصفحة لأي زائر؛ المحتوى محمي لكن يفضَّل حاجز على الخادم لمنع أي تسريب مستقبلي.
   - لا يوجد تحقق أن دور المستخدم فعلاً `agent` قبل عرض قالب الوكيل.

2. **عدم فصل الصفحات (مخالفة صريحة للمتطلب)**
   - كل الوظائف تُحمَّل داخل `agent.php`، والتنقّل يعتمد على `window.location.assign(agent.php?page=...)`. المتطلب يمنع بقاء ذلك كنتيجة نهائية.

3. **غياب معالجة المقاعد في `booking_requests`**
   - `modify` لا يغيّر المقاعد، وتغيير المسار لا يعيد التحقق من توفر مقاعد المسار الجديد.

4. **الاعتماد الضمني على حالة الحجز لتحرير المقاعد**
   - لا خطوة صريحة لتحرير المقعد عند الإلغاء/التغيير، ما يصعّب التتبع والتدقيق، خصوصاً عند تغيير المقاعد دون إلغاء الحجز.

5. **عدم وجود ربط مالي بين الاسترداد ومحفظة الوكيل**
   - الاسترداد يُسجَّل في `refunds` و `payments` فقط، ولا يعود كـ `credit` للوكيل، ما يخلق تعارضاً محاسبياً («حجز آجل خُصم من الرصيد ثم أُلغي بلا استرداد للرصيد»).

6. **`used_debt` لا يُخفَّض عند الإلغاء**
   - `chargeAgentWallet` يزيد `used_debt` عند استخدام الائتمان (عبر `booking`/`credit_usage`)؛ ولا يوجد مسار مقابل يقلله عند الإلغاء/الاسترداد.

7. **تكرار/التباس في تسمية مسارات الموافقات**
   - كتالوج الصلاحيات في `app.js` (سطر 1627-1628) يذكر `company/agent-requests` و `company/agent-requests/{id}/decision`، وهذان ليسا مسارين فعليين، ما يوهم بوجود API منفصل.

8. **الحالات الناقصة**
   - لا توجد حالة «قيد التنفيذ»/«تعذر التنفيذ»، ما يمنع تمثيل فشل التنفيذ (مثل عدم توفر مقعد الرحلة البديلة).

9. **لا يوجد منع تنفيذ مزدوج على مستوى التنفيذ لنوع `route_change`**
   - يوجد ضبط `status='approved' → 'executed'` داخل Transaction (جيد)، لكن لا يوجد قفل صف على مستوى المقاعد المستهدفة عند تنفيذ التغيير.

---

## القسم الخامس: خطة التطوير

> مبدأ إلزامي: **لا إنشاء بنية مكررة**. يُعاد استخدام كل ما هو موجود؛ ولا تُضاف جداول/أعمدة/خدمات إلا عند إثبات الحاجة.

### 5.1 الملفات التي سيتم تطويرها (تعديل لا استبدال)

| الملف | التطوير |
| --- | --- |
| [.htaccess](file:///c:/xampp/htdocs/rihla-site/.htaccess) | إضافة قواعد إعادة كتابة نظيفة للمسارات `/agent/...` نحو `agent.php?page=...`. |
| [agent.php](file:///c:/xampp/htdocs/rihla-site/agent.php) | جعله لوحة رئيسية فقط + قراءة الصفحة من المسار + حاجز صلاحيات على الخادم. |
| [app.js](file:///c:/xampp/htdocs/rihla-site/assets/js/app.js) | تحديث `agentPageUrl`/`navigateDashboard`، القائمة الجانبية، صفحات `book-trip`/`cancellations`/`seat-changes`/`route-changes`/`reschedule`/`requests`/`payments`/`profile`/`settings`، أزرار إجراءات الحجز حسب الحالة. |
| [BookingRequestService.php](file:///c:/xampp/htdocs/rihla-site/includes/BookingRequestService.php) | دعم `reschedule`، تغيير المقاعد الفعلي، حساب فرق السعر، تحرير المقاعد صريحاً، تعذر التنفيذ. |
| [BookingService.php](file:///c:/xampp/htdocs/rihla-site/includes/BookingService.php) | دالة مساعدة لتغيير مقاعد حجز قائم بأمان (إعادة التحقق + تحرير/تثبيت). |
| [AgentService.php](file:///c:/xampp/htdocs/rihla-site/includes/AgentService.php) | إضافة مسارات `refund`/`debt_payment`/`settlement`/`admin_adjustment` باستخدام enum الموجود. |
| [index.php (API)](file:///c:/xampp/htdocs/rihla-site/api/v1/index.php) | توسيع قبول `request_type`، ومسارات مالية للوكيل عند الحاجة. |

### 5.2 الملفات الموجودة التي ستُعاد استخدامها (بلا تعديل جوهري)

- `assets/js/public-template.js` (`searchForm`, `renderTripCard`, `bindResults`) — محرك البحث والبطاقات.
- `app.js` → `openAdminBookingForm` (نموذج اختيار المقاعد والحجز الإداري).
- `Response` / `Security` / `NotificationService` / `AuditLogger` / `TenantScope` / `Database`.
- `BookingService::create` / `confirm` / `chargeAgentWallet` / `seatsForSegment`.

### 5.3 الجداول الموجودة التي سيُعتمد عليها

`bookings, booking_segments, booking_seats, booking_passengers, passengers, trips, route_segments, route_stops, trip_segment_prices, trip_seat_inventory, bus_seats, booking_requests, booking_request_logs, company_fee_policies, platform_fee_policy, agent_wallets, agent_wallet_transactions, agent_commissions, tickets, payments, refunds, notifications, audit_logs, currencies`.

### 5.4 الجداول/الأعمدة الجديدة الضرورية فقط (مع سبب الحاجة)

1. **`booking_requests.request_type`** — إضافة القيمة `reschedule`.
   - السبب: لا بديل موجود لتمثيل «تأجيل الرحلة»؛ إعادة استخدام `route_change` غير دقيق وظيفياً.
2. **أعمدة في `booking_requests`**: `new_trip_id`, `new_segment_id`, `price_difference`, `extra_amount`, `refundable_amount`.
   - السبب: لا يوجد تخزين للرحلة/المقطع البديل ولا لفرق السعر؛ لا يمكن الاعتماد على `requested_changes_json` وحده للمبالغ المالية المعتمدة (يلزم أعمدة مالية مفهرسة للتدقيق).
   - البديل المرفوض: خلط المبالغ في JSON يمنع الفلترة والتقارير المالية الدقيقة.
3. **أعمدة في `company_fee_policies` و `platform_fee_policy`**: `allow_reschedule`, `reschedule_fee_amount`, `reschedule_min_hours_before`.
   - السبب: لا توجد أي إعدادات تأجيل؛ مطلوبة لاتباع سياسة الشركة الفعلية بدل نسب ثابتة.
4. **(اختياري) قيم جديدة في `booking_requests.status`**: `executing`, `failed`.
   - السبب: تمثيل «قيد التنفيذ»/«تعذر التنفيذ»؛ يمكن الاستغناء عنهما مؤقتاً بتسجيلهما في `booking_request_logs` إن أراد المستخدم تقليل تغييرات البنية.

> سيُطلب اعتماد صريح قبل أي تعديل على بنية قاعدة البيانات، مع سكربت Migration واضح.

### 5.5 الخدمات التي سيتم تطويرها

- `BookingRequestService`: أنواع + دورة حياة كاملة + فرق سعر + تنفيذ آمن (موجودة وتُطوَّر).
- `AgentService`: عمليات مالية إضافية على المحفظة (استرداد/سداد دين/تسوية).
- دالة مساعدة في `BookingService` لتغيير مقاعد الحجز (لا خدمة جديدة منفصلة).

### 5.6 واجهات API التي تحتاج تعديلاً/استكمالاً

- `booking-requests` (POST): قبول `reschedule` و `new_trip_id`/`new_segment_id` و`new_seats`.
- `booking-requests/{id}/execute`: تنفيذ تغيير المقاعد، حساب فرق السعر، الاسترداد للمحفظة.
- `booking-requests/{id}/decide`: بلا تغيير جوهري.
- مسارات جديدة عند الحاجة (إن لم يوجد بديل): استرداد/سداد على محفظة الوكيل + `agent/account-statement`.
- `agent/bookings`: إرجاع مؤشرات الإجراءات المسموحة حسب حالة كل حجز.

### 5.7 الاختبارات المطلوبة

الاختبارات العشرون المذكورة في البرومبت، مع التركيز على:
- حجز برصيد كافٍ، وبالحد الائتماني، ورفض التجاوز.
- منع حجز مقعد محجوز ومنع التكرار.
- تقديم/قبول/رفض/تنفيذ طلب إلغاء دون تحرير المقعد قبل الموافقة.
- تغيير المقاعد فعلياً بعد الموافقة، وعدم تغييرها قبلها.
- تغيير المسار/التأجيل مع حساب فرق السعر الصحيح.
- منع تنفيذ الطلب مرتين + سلامة الأرصدة والقيود المالية.
- وصول الإشعارات + عدم تأثر حجوزات العملاء الحاليين.

---

## 5.8 ملاحظة إلزامية

- هذا التقرير **لا يتضمن أي تعديل برمجي**.
- لن يبدأ التطوير إلا بعد اعتمادكم لهذا التقرير، وبعد الموافقة الصريحة على الحاجة لتعديلات قاعدة البيانات الواردة في (5.4).
- سيتم بعد التنفيذ إنشاء ملف `AGENT_DEVELOPMENT_GUIDE.md` منفصل، مع الاحتفاظ بهذا التقرير دون استبداله.
