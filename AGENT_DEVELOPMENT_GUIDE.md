# دليل تطوير نظام الوكيل — Rihla

**المشروع:** `C:\xampp\htdocs\rihla-site`
**الرابط:** `http://localhost:8081/rihla-site/`
**نوع الملف:** توثيق التنفيذ (المرحلة 11) — يُحتفظ بتقرير التدقيق [AGENT_SYSTEM_AUDIT.md](file:///c:/xampp/htdocs/rihla-site/AGENT_SYSTEM_AUDIT.md) دون استبداله.

> منهجية: كل ما يرد هنا مأخوذ من فحص فعلي للملفات وقاعدة البيانات الحيّة `rihla` (عبر `information_schema`) وعمليات تنفيذ حقيقية (PHP CLI + اختبارات HTTP). لم تُستخدم أي بيانات وهمية، ولا يُعد وجود واجهة/زر دليلاً على عمل الوظيفة.

---

## 1. بنية لوحة الوكيل

`agent.php` أصبح **لوحة تحكم رئيسية فقط**؛ يُقرأ القسم المطلوب من معامل `page` المتحقَّق من قائمة بيضاء، ويُوجَّه كل مسار نظيف داخليًا إليه. الملف نفسه لا يعرض كامل محتوى الصفحات.

**خريطة الصفحات** (من [agent.php](file:///c:/xampp/htdocs/rihla-site/agent.php#L21-L35)):

| الصفحة | المعرّف الداخلي | المسار النظيف | دالة الواجهة |
| --- | --- | --- | --- |
| لوحة التحكم | `home` | `/agent.php` أو `/agent` | `dashboardHome` |
| حجوزاتي | `bookings` | `/agent/bookings` | `dashboardBookings` (تعرض محرك البحث) |
| حجز رحلة جديدة | `book_trip` | `/agent/book-trip` | `dashboardBookTrip` |
| طلبات الإلغاء | `cancellations` | `/agent/cancellations` | `dashboardAgentRequests({request_type:'cancel'})` |
| تعديل المقاعد | `seat_changes` | `/agent/seat-changes` | `dashboardAgentRequests({request_type:'modify'})` |
| تغيير المسار | `route_changes` | `/agent/route-changes` | `dashboardAgentRequests({request_type:'route_change'})` |
| تأجيل الرحلات | `reschedule` | `/agent/reschedule` | `dashboardAgentRequests({request_type:'reschedule'})` |
| جميع طلباتي | `requests` | `/agent/requests` | `dashboardAgentRequests()` |
| كشف الحساب | `account_statement` | `/agent/account-statement` | `dashboardAccountStatement` |
| الرصيد والحد الائتماني | `wallet` | `/agent/wallet` | `dashboardWallet` |
| سجل المدفوعات | `payments` | `/agent/payments` | `dashboardPayments` |
| الملف الشخصي | `profile` | `/agent/profile` | `dashboardProfile` |
| الإعدادات | `settings` | `/agent/settings` | `dashboardSettings` |

**آلية التنقل** ([app.js](file:///c:/xampp/htdocs/rihla-site/assets/js/app.js#L80-L82)):
- `agentRouteSlugs` يربط المعرّف بالـ slug.
- `agentPageUrl(page)` يبني `${base}/agent/${slug}` (أو `/agent.php` للوحة الرئيسية).
- `navigateDashboard(page)` للوكيل يستخدم `window.location.assign(agentPageUrl(page))` → يتغيّر URL فعليًا وتعمل الصفحة عند الفتح المباشر/التحديث/زر الرجوع.
- قائمة جانبية خاصة بالوكيل بعناصر الصفحات الـ13 مع الحالة `Active` وعدّادات الطلبات المعلّقة.

**حماية الخادم** ([agent.php](file:///c:/xampp/htdocs/rihla-site/agent.php#L41-L53)): قبل عرض أي صفحة يُتحقق من `Auth::currentUser()`؛ إن كان `null` → توجيه 302 إلى `login.php?return=...`، وإن لم يكن الدور `agent` → استجابة **403** بصفحة مخصّصة. إضافةً إلى حماية API والواجهة.

---

## 2. المسارات الجديدة والمعدّلة (Routing)

القواعد المضافة في [.htaccess](file:///c:/xampp/htdocs/rihla-site/.htaccess#L19-L33) (تُوجَّه داخليًا إلى `agent.php?page=...` فلا تُنشأ صفحات فعلية مكررة):

```apache
RewriteRule ^agent/?$                  agent.php?page=home          [QSA,L]
RewriteRule ^agent/bookings/?$         agent.php?page=bookings      [QSA,L]
RewriteRule ^agent/book-trip/?$        agent.php?page=book_trip     [QSA,L]
RewriteRule ^agent/cancellations/?$    agent.php?page=cancellations [QSA,L]
RewriteRule ^agent/seat-changes/?$     agent.php?page=seat_changes  [QSA,L]
RewriteRule ^agent/route-changes/?$    agent.php?page=route_changes [QSA,L]
RewriteRule ^agent/reschedule/?$       agent.php?page=reschedule    [QSA,L]
RewriteRule ^agent/requests/?$         agent.php?page=requests      [QSA,L]
RewriteRule ^agent/account-statement/?$ agent.php?page=account_statement [QSA,L]
RewriteRule ^agent/wallet/?$           agent.php?page=wallet        [QSA,L]
RewriteRule ^agent/payments/?$         agent.php?page=payments      [QSA,L]
RewriteRule ^agent/profile/?$          agent.php?page=profile       [QSA,L]
RewriteRule ^agent/settings/?$         agent.php?page=settings      [QSA,L]
```

كما يوجد `DirectorySlash Off` مع قاعدة تثبيت الشرطة المائلة على `/admin` (موجودة مسبقًا)، ولم تُعدَّل مسارات العملاء العامة (`search/`، `choose-seats/...`، `ticket/...`).

---

## 3. الملفات التي تم تطويرها / التي أُعيد استخدامها

### 3.1 تم تطويرها (تعديل لا استبدال)

| الملف | التطوير |
| --- | --- |
| [.htaccess](file:///c:/xampp/htdocs/rihla-site/.htaccess) | قواعد المسارات النظيفة `/agent/...`. |
| [agent.php](file:///c:/xampp/htdocs/rihla-site/agent.php) | لوحة رئيسية فقط + خريطة صفحات + حاجز صلاحيات على الخادم. |
| [app.js](file:///c:/xampp/htdocs/rihla-site/assets/js/app.js) | `agentPageUrl`/`navigateDashboard`/`agentRouteSlugs`/`agentDashboardPages`، القائمة الجانبية، صفحات الوكيل، نموذج إنشاء الطلبات (`openBookingRequestCreate`)، عرض التفاصيل (`showBookingRequestDetail`) مع الحقول المالية والرحلة البديلة، وتقييد أزرار القرار/التنفيذ بالصلاحيات. |
| [BookingRequestService.php](file:///c:/xampp/htdocs/rihla-site/includes/BookingRequestService.php) | دعم `reschedule`، تغيير المقاعد فعليًا، حساب فرق السعر، تنفيذ آمن، منع التنفيذ المزدوج. |
| [BookingService.php](file:///c:/xampp/htdocs/rihla-site/includes/BookingService.php) | `relocateBooking` (نقل حجز لرحلة/مقطع بديل) و`settleAgentWallet` (تسوية محفظة الوكيل: debit/credit). |
| [NotificationService.php](file:///c:/xampp/htdocs/rihla-site/includes/NotificationService.php) | دعم نوع/مرجع الإشعار الصحيح لطلبات الوكيل في `sendToBookingManagers`. |
| [api/v1/index.php](file:///c:/xampp/htdocs/rihla-site/api/v1/index.php) | فتح `request_type` للأنواع الأربعة ومسارات الطلبات. |
| [database/agent_requests_reschedule_migration.sql](file:///c:/xampp/htdocs/rihla-site/database/agent_requests_reschedule_migration.sql) | Migration idempotent لأعمدة التأجيل وفرق السعر والصلاحية. |

### 3.2 أُعيد استخدامها بلا إعادة بناء

- `assets/js/public-template.js` (`searchForm`, `renderTripCard`, `bindResults`) — محرك البحث وبطاقات الرحلات (نفس محرك العملاء).
- `app.js` → `openAdminBookingForm` — نموذج اختيار المقاعد (نفس مخطط/ألوان مقاعد العملاء).
- الخدمات المشتركة: `BookingService::create/confirm/chargeAgentWallet/seatsForSegment`، `Response`، `Security`، `AuditLogger`، `TenantScope`، `ReferenceService`، `Database`.
- جداول النظام القائمة (انظر القسم 4).

---

## 4. الجداول المستخدمة والجديدة

### 4.1 جداول موجودة يُعتمد عليها (بلا تغيير بنيوي)

`bookings, booking_segments, booking_seats, booking_passengers, passengers, trips, routes, route_segments, route_stops, stations, trip_segment_prices, trip_seat_inventory, bus_seats, booking_requests, booking_request_logs, company_fee_policies, platform_fee_policy, agent_wallets, agent_wallet_transactions, agent_commissions, tickets, payments, refunds, notifications, audit_logs, currencies, users, roles, permissions, role_permissions, user_roles, agents, companies`.

### 4.2 أعمدة/قيم جديدة — مع سبب الحاجة (من Migration واحد)

| التغيير | السبب |
| --- | --- |
| `booking_requests.request_type` += `reschedule` | لا بديل لتمثيل «تأجيل الرحلة»؛ استخدام `route_change` غير دقيق وظيفيًا. |
| `booking_requests.new_trip_id, new_segment_id` | تخزين الرحلة/المقطع البديل المطلوب لتغيير المسار/التأجيل. |
| `booking_requests.price_difference, extra_amount, refundable_amount` | أعمدة مالية مفهرسة للتدقيق والتقارير (الحقول الشائعة). لا يُعتمد على JSON للمبالغ المعتمدة. |
| `platform_fee_policy` و `company_fee_policies`: `allow_reschedule, reschedule_fee_amount, reschedule_min_hours_before` | لا توجد إعدادات تأجيل؛ مطلوبة لاتباع سياسة الشركة الفعلية بدل قيم ثابتة. |
| صلاحية `request_reschedule` + منحها لدور `agent` | السماح للوكيل بتقديم طلب التأجيل وفق RBAC. |

> لم تُضف قيم `executing`/`failed` إلى `booking_requests.status` (انظر المشكلات المتبقية §10).

**تطبيق التغييرات:** الملف `database/agent_requests_reschedule_migration.sql` آمن للتشغيل المتكرر (`ADD COLUMN IF NOT EXISTS` / `ON DUPLICATE KEY`). حالة القاعدة الحيّة مؤكدة بالاستعلام الفعلي:
`request_type = enum('cancel','modify','route_change','reschedule')`، والحالات الست القائمة، وأعمدة سياسة التأجيل موجودة في الجدولين، وصلاحية `request_reschedule` ممنوحة لدور `agent`.

---

## 5. الخدمات التي تم تطويرها

- **`BookingRequestService`** (المسؤول عن دورة حياة الطلبات):
  - `create` — تحقق من الملكية/السياسة، حساب الغرامة/الفرق، تخزين لقطة سياسة، إشعار الشركة.
  - `decide` — `under_review/approve/reject` مع منع تغيير طلب مُعالج.
  - `execute` — يمنع التنفيذ المزدوج (`status === 'approved'` فقط) ويقوم بـ `executeCancel` أو `executeChange` ثم تحديث `refund_status` وإشعار الوكيل.
  - `executeCancel` / `executeChange` / `computePenalty` / `bookingContext` / `resolveSeatCodes`.
  - `requestDetails` — يعيد تفاصيل الطلب + `requested_changes` + `fee_snapshot` + السجل + **الرحلة البديلة (`new_trip`)**.
- **`BookingService`**:
  - `relocateBooking` — نقل حجز موجود لرحلة/مقطع بديل مع `FOR UPDATE` وإعادة التحقق من المقاعد وعدم التعارض، وإعادة التسعير والعمولة دون إنشاء حجز جديد.
  - `settleAgentWallet` — تسوية محفظة الوكيل: `debit` (خصم/استخدام ائتمان) أو `credit` (استرداد يخفّض الدين أولًا ثم يزيد الرصيد) مع قيد `agent_wallet_transactions` وإشعار.
- **`NotificationService::sendToBookingManagers`** — صار يقبل `type`/`referenceType` (افتراضيًا `new_booking`/`booking` للحجز، ويُمرَّر `booking_request`/`booking_request` لطلبات الوكيل).

---

## 6. آلية الحجز

1. صفحة **حجوزاتي/حجز رحلة جديدة** تعرض محرك بحث العملاء الفعلي (`agentTripSearchPanel` + `trips/search`) — لا محرك ثانٍ.
2. اختيار الرحلة → اختيار المقاعد عبر `trips/{id}/seats` (نفس مخطط مقاعد العملاء) مع `segment_id`، ومنع اختيار المقعد المحجوز.
3. الحجز يُنشأ عبر `BookingService::create` داخل `Database Transaction` مع أقفال `FOR UPDATE` ومنع تعارض المقاعد المتداخلة.
4. إتاحة المقعد تُحسب ديناميكيًا من `booking_seats` + `bookings.status IN ('pending','confirmed')`، لذا تغيير حالة الحجز يحرّر المقعد ضمنيًا.

---

## 7. آلية التحقق المالي

- كل التحققات المالية تُنفَّذ في **Backend** قبل حفظ الحجز (لا اعتماد على الواجهة).
- المتاح للحجز = الرصيد المتاح + الحد الائتماني المتاح − الالتزامات القائمة (`booking_available = balance + GREATEST(0, credit_limit − used_debt)`)، مع `block_at_minimum_balance` و`financially_blocked`.
- الخصم/استخدام الائتمان يتم في `chargeAgentWallet`/`settleAgentWallet` مع قيود `agent_wallet_transactions` (نوع الحركة: `deduction` عند الخصم النقدي و`credit_usage` عند استخدام الحد و`refund` عند الاسترداد).
- عند تجاوز القدرة المالية يُرفض الحفظ برسالة واضحة.
- عند تنفيذ تعديل/تأجيل بتكلفة إضافية يُخصم الفرق؛ وعند الاسترداد يُعاد إلى المحفظة (`credit`) أو يُنشأ استرداد نقدي للحجز غير التابع لوكيل.

---

## 8. آلية الإلغاء والتعديل وتغيير المسار والتأجيل

كلها أنواع في `booking_requests.request_type` وتُدار عبر نفس دورة الحياة (إنشاء → قرار → تنفيذ):

- **الإلغاء (`cancel`)** — ينشئ طلبًا بحالة «بانتظار الموافقة» دون إلغاء الحجز فعليًا. عند التنفيذ: `bookings.status='cancelled'`، إبطال التذاكر، احتساب الاسترداد، وإعادته لمحفظة الوكيل (أو استرداد نقدي لغير الوكيل).
- **تعديل (`modify`)** — تعديل بيانات المسافرين و/أو تغيير المقاعد فعليًا (`booking_seats.bus_seat_id`) بعد إعادة التحقق.
- **تغيير المسار (`route_change`)** — اختيار رحلة/مقطع بديل عبر محرك البحث، ثم `relocateBooking` عند التنفيذ مع احتساب فرق السعر.
- **التأجيل (`reschedule`)** — اختيار رحلة جديدة لنفس المقطع، مع عرض فرق السعر ورسوم التأجيل، و`relocateBooking` عند التنفيذ.

**قواعد ثابتة:** لا يُغيَّر الحجز الأصلي قبل الموافقة؛ تُحتسب الغرامات/الفروق من السياسة الفعّالة (شركة ← عام) وتُخزَّن لقطة منها؛ الأرقام تُعاد حسابها في Backend عند التنفيذ؛ ويُمنع تنفيذ الطلب مرتين.

---

## 9. آلية الموافقات والصلاحيات والإشعارات

### 9.1 الموافقات
- مسار مشترك: `booking-requests/{id}/decide` و`booking-requests/{id}/execute`.
- النطاق: الشركة (`TenantScope::companyIdFor`) لطلبات رحلاتها، و`super_admin` لكل الشركات.
- الحالات: `new, under_review, approved, rejected, executed, cancelled`، ويُسجَّل صاحب القرار وتاريخه وسببه في `booking_request_logs`.

### 9.2 الصلاحيات
- **Backend:** `manage_agent_requests` / `approve_agent_requests` / `manage_platform_requests` (أو `super_admin`). الأدوار المؤهّلة وفق القاعدة: `company_admin` و`booking_officer` (منحهما `manage_agent_requests`+`approve_agent_requests`) و`super_admin`.
- **الواجهة:** أزرار القرار/التنفيذ في `showBookingRequestDetail` تظهر فقط لمن يملك إحدى هذه الصلاحيات (أو `super_admin`) — لمزامنة UI مع فرض الخادم.
- الوكيل يقدّم الطلب فقط؛ القرار والتنفيذ للشركة/المدير.

### 9.3 الإشعارات
- عند الإنشاء: إشعار مديري الحجوزات بالنوع `booking_request`، وإشعار الوكيل عند وجود مبلغ إضافي مطلوب.
- عند القرار: إشعار مقدّم الطلب.
- عند التنفيذ: إشعار مقدّم الطلب، **وإشعار مديري الحجوزات** بأن الطلب نُفّذ.

---

## 10. نتائج الاختبارات

### 10.1 اختبارات مُنفّذة فعليًا في هذه الجلسة (ناجحة)

| الاختبار | الوسيلة | النتيجة |
| --- | --- | --- |
| سلامة الصياغة `BookingRequestService.php` | `php -l` | No syntax errors |
| سلامة الصياغة `NotificationService.php` | `php -l` | No syntax errors |
| سلامة `app.js` | `node --check` | سليم |
| إثراء تفاصيل الطلب بالرحلة البديلة | PHP CLI (معاملة مُلغاة/Rollback) | `new_trip` موجود · `trip_number=NO-1001` · `origin=محطة صنعاء المركزية` |
| الحقول المالية في التفاصيل | PHP CLI | `price_difference=150.00` · `extra_amount=50.00` |
| نوع إشعار مديري الحجوزات لطلب وكيل | PHP CLI | 4 مستلمين · النوع `booking_request` |
| السلوك الافتراضي القديم للإشعار | PHP CLI | لا يزال يُنتج `new_booking` (PASS) |
| عدم بقاء أي بيانات اختبارية | استعلام DB | `booking_requests=0` · إشعارات الاختبار=0 (Rollback نظيف) |
| نقاط API عامة: `health, countries, companies, routes` | HTTP | 200 (PASS) |
| نقاط API محمية بدون مصادقة: `fee-policy, booking-requests, auth/me` | HTTP | 401 (PASS) |
| `/agent/bookings` بدون مصادقة | HTTP | 302 → `login.php` (PASS) |
| `login.php` و`health` | HTTP | 200 |

### 10.2 تحقّق بالفحص (كود/مخطط)
- القواعد الـ13 في `.htaccess` وحاجز `agent.php` وتوجيه `loadDashboardPage`.
- أعمدة/قيم قاعدة البيانات وسياسة التأجيل وصلاحية `request_reschedule` (عبر `information_schema`).
- ربط "حجوزاتي" للوكيل بمحرك البحث (`agentTripSearchPanel`).

### 10.3 اختبار دورة الحياة الكاملة (نُفّذ فعليًا على قاعدة مستنسخة معزولة)

لتجنّب المساس ببيانات المشروع الحيّة، استُنسخت قاعدة `rihla` إلى `rihla_lctest` (عبر `mysqldump` + استيراد)، ثم نُفّذ السيناريو الكامل على القاعدة المستنسخة عبر PHP CLI باستخدام خدمات المشروع نفسها (`BookingRequestService`/`BookingService`)، ثم حُذفت القاعدة المستنسخة. الحسابان: وكيل (user 12 / agent 3 / company 1) والمدير (super_admin user 1)، والحجز `#43` (وكيل، مؤكد).

| الخطوة | النتيجة الفعلية |
| --- | --- |
| `create` طلب `cancel` على الحجز 43 | `status=new` · `refund_amount=20000.00` · `penalty_amount=0.00` |
| `decide` (approve) | `status=approved` |
| `execute` | `status=executed` · `refund_status=refunded` |
| الحجز بعد التنفيذ | `status=cancelled` · `payment_status=refunded` · `cancelled_at` مضبوط |
| محفظة الوكيل (currency 1) | `80000.00 → 100000.00` (استرداد +20000) |
| قيد `agent_wallet_transactions` | `transaction_type=refund` · `credit_amount=20000.00` · `balance_before=80000.00` · `balance_after=100000.00` |
| التذاكر | إبطال تذكرة واحدة (`status=void`) |
| الإشعارات على الطلب | `booking_request`=2 (المديرون) · `booking_request_approved`=1 (الوكيل) · `booking_request_executed`=3 |
| سجل الطلب `booking_request_logs` | 3 صفوف (created · decision_approve · executed) |
| **منع التنفيذ المزدوج** (إعادة `execute`) | `{"success":false,"error_code":"INVALID_STATE"}` — لم يُنفَّذ ثانيًا (PASS) |

**التحقق من سلامة القاعدة الحيّة بعد الاختبار:** `bookings=18` · `booking_requests=0` · رصيد الوكيل`=80000.00` · إشعارات الطلبات`=0` — أي لم تتغيّر أي بيانات في قاعدة المشروع.

---

## 11. إجراء تشغيل اختبارات دورة الحياة الكاملة

الاختبار يتطلّب جلسة وكيل/مدير مصادَقة (CSRF + Session). الخطوات على بيئة اختبار مخصّصة (يُفضّل نسخة قاعدة):

1. تسجيل الدخول كحساب وكيل، ثم `POST booking-requests` بالنوع المطلوب و`requested_changes` (و`new_trip_id`/`new_segment_id`/`seats` لتغيير المسار/التأجيل).
2. تسجيل الدخول كحساب شركة/مدير، ثم `POST booking-requests/{id}/decide` بقرار `approve`.
3. `POST booking-requests/{id}/execute`.
4. التحقق من: تغيير `bookings` و`booking_seats`، وقيد `agent_wallet_transactions` (`debit`/`credit`) وتحديث `agent_wallets`، ووصول الإشعارات، ومنع التنفيذ المزدوج (إعادة `execute` يجب أن ترجع `INVALID_STATE 409`).

---

## 12. المشكلات المتبقية

1. **حالات `executing`/`failed` غير مضافة** إلى `booking_requests.status` (قرار تصميمي لتقليل تغييرات البنية)؛ «تعذر التنفيذ» يُسجَّل حاليًا عبر أخطاء التنفيذ في `booking_request_logs`/`audit_logs`.
2. **اختبارات دورة الحياة المدمرة نُفّذت على قاعدة مستنسخة معزولة** (`rihla_lctest`) ثم حُذفت؛ لم تُشغَّل على القاعدة الحيّة مباشرةً (انظر §10.3/§11).
3. **قابلية تشغيل Migration**: التغييرات البنيوية في ملف SQL مستقل، وليست مأخوذة تلقائيًا عبر `ensureColumn` عند التثبيت؛ يجب تشغيل الملف عند بيئة جديدة.
4. **ملاحظة بيئية (غير مرتبطة بالكود)**: قاعدة بيانات MySQL أُعيد بناؤها سابقًا بعد تلف `ibdata1`؛ النسخ الاحتياطية محفوظة في `C:\xampp\mysql_sql_backup\` و`C:\xampp\mysql\data_backup_20261213`.

---

## 13. ملاحظات تشغيلية

- **PHP:** `C:\xampp\php\php.exe` (الأمر `php` غير موجود في PATH).
- **MySQL:** منفذ **3307**؛ `& "C:\xampp\mysql\bin\mysql.exe" -h 127.0.0.1 -P 3307 -u root -p738155 -D rihla`.
- **نقط API:** `api/v1/index.php?route=...` بغلاف `{success, message, data|error}`.
- **إبطال الذاكرة المؤقتة:** أُحدّث إصدار `app.js` إلى `?v=20261214-01` في `agent.php` و`customer.php` و`admin/_layout.php`.
