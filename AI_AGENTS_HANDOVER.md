# AI_AGENTS_HANDOVER.md — وثيقة تسليم نظام الشركات وبوابة الوكلاء

> هذه الوثيقة موجّهة لأي وكيل ذكاء اصطناعي أو مطوّر يكمل العمل.
> اقرأ قسم «آخر تحديث» ثم «المتبقّي» قبل أي تعديل، ولا تكرر جداول/وظائف قائمة.

آخر تحديث: 2026-12-11 (الجولة الأخيرة: فلترة وتبويبات «إدارة التذاكر» + تصدير/طباعة القوائم + تقارير المنصة الموسّعة)

---

## 0. الخلاصة السريعة (اقرأ هذا أولاً)

- المنصة: PHP 8 + MariaDB 10.4.28 (InnoDB / utf8mb4)، واجهة Vanilla JS SPA في `assets/js/app.js`، تصميم Bootstrap 5.3 RTL.
- نظام متعدد المستأجرين (Multi-Tenant) قائم: `companies`, `agents`, الحجوزات/التذاكر/المحافظ/العمولات، ونظام صلاحيات مركزي
  (`roles → role_permissions → permissions` + تخصيص لكل شركة عبر `company_role_permissions`).
- **ما اكتمل في هذه الجولة:** عزل رحلات الوكيل حسب الشركة، دعم «وكيل النظام» (بلا شركة)، نظام طلبات الإلغاء/التعديل/تغيير المسار
  بجداول + سجل تاريخي + موافقات، سياسات غرامات (عامة + لكل شركة) مع احتساب تلقائي، **مدن/عملات مستقلة لكل شركة (DB + API + UI)**،
  وواجهات الوكيل/الشركة/المنصة، وتقارير.
- **اُكتمل أيضاً (الجولة الأخيرة):** شاشة **موظفي الشركة** (`company_staff`)، شاشة **سجل التدقيق** (`audit_log`)،
  شاشة **المالية التشغيلية** (`company_finance_ops`: سندات قبض/صرف + مصروفات + حسابات)، **عزل جلسات/أمن الشركة**،
  والمقاعد، مع **تحديث `schema.sql`** ليكون مرجعاً كاملاً (72 جدولاً).
- **أهم ضمان أمني:** كل نطاق شركة يُشتق من الجلسة/العلاقات في DB عبر `TenantScope` ولا يُقبل أبداً `company_id` من المتصفح.
- **ما تبقّى (لم يُنفَّذ بعد):** لا شيء من البنود الثلاثة الأخيرة — اكتملت جميعها في هذه الجولة (فلترة التذاكر، تصدير/طباعة القوائم، تقارير المنصة الموسّعة). راجع القسم 7.

---

## 1. نطاق العمل (Prompt 1 + Prompt 2)

المصدران المرجعيان (خارج المستودع):
- `.../workspaceStorage/.../mxhz3n8c-aofe/# تطوير بو....txt` (بوابة الوكيل، الطلبات، التقارير — 19 قسم).
- `.../workspaceStorage/.../mxhzc6gu-ugop/# مشروع Ri....txt` (إدارة الشركات، الصلاحيات الديناميكية، المالية).

**الهدف:** تنفيذ البرومبتين مع الحفاظ الكامل على البنية والبيانات، دون تكرار، مع اختبار العزل والصلاحيات، وتوثيق كل مرحلة هنا.

---

## 2. ما هو مُنفَّذ مسبقاً في المشروع (لا تكرره)

| المجال | الحالة | الملفات/الجداول |
|---|---|---|
| تسجيل الدخول والجلسات و OTP | قائم | `includes/Auth.php`, `user_sessions`, `otp_*` |
| الصلاحيات المركزية + تخصيص لكل شركة | قائم | `permissions`, `role_permissions`, `company_role_permissions`, `admin/permissions.php` |
| الشركات والوكلاء والمحافظ والعمولات | قائم | `companies`, `agents`, `agent_wallets`, `agent_commissions`, `AgentService` |
| الحجوزات والتذاكر والمقاعد والدفع | قائم | `bookings`, `tickets`, `booking_seats`, `BookingService`, `PaymentService` |
| الحسابات والصناديق والسندات/المصروفات | قائم | `accounts`, `account_transactions`, `expenses`, `vouchers`, `CompanyFinanceService` |
| عزل حجوزات/تذاكر المستخدم | قائم | `GET /tickets`, `BookingService::listFor/detailsFor` |
| ربط مدير الشركة + تجاوزات صلاحيات الشركة | قائم | `companies.manager_user_id`, `company_role_permissions`, `AdminService::assignCompanyManager` |

---

## 3. الفجوات المكتشفة — وحالتها الآن

| # | الفجوة | الحالة |
|---|---|---|
| 1 | عزل رحلات الوكيل حسب الشركة (`ReferenceService`) | ✅ مُنفَّذ |
| 2 | دعم «وكيل النظام» (بلا شركة) في DB والخدمات | ✅ مُنفَّذ |
| 3 | نظام طلبات التعديل/الإلغاء/تغيير المسار | ✅ مُنفَّذ (جدول + سجل + موافقات + تنفيذ) |
| 4 | نظام الغرامات وسياسات الرسوم (عام + لكل شركة) | ✅ مُنفَّذ (DB + API + UI + احتساب) |
| 5 | صفحات الوكيل: قسم الحجوزات، التذاكر، الحجوزات، الطلبات، التقارير | ✅ مُنفَّذ (الطلبات والتقارير جديدة؛ التذاكر/الحجوزات قائمة) |
| 6 | إدارة طلبات الوكلاء لدى الشركة + مركزياً | ✅ مُنفَّذ (شاشة واحدة تتكيف حسب الدور) |
| 7 | مدن/عملات مستقلة لكل شركة | ✅ مُنفَّذ (خدمة + 7 مسارات API + شاشتان + عزل مُختبر) |
| 8 | حد مديونية الوكلاء | ✅ البنية موجودة (`agent_wallets.credit_limit/used_debt`) + شاشات الأدمن قائمة |
| 9 | سجل تدقيق موسّع مرتبط بالشركة | ✅ مُنفَّذ (شاشة `audit_log` + API `admin/audit-logs` + عزل بالشركة) |
| 10 | إدارة موظفي الشركة عبر واجهة الشركة | ✅ مُنفَّذ (شاشة `company_staff` + API `admin/company-staff` + `AdminService::companyStaff`) |
| 11 | عزل جلسات/أمن الشركة | ✅ مُنفَّذ (`user_sessions` + `security_settings` + `Auth::adminSessionOverview` + عزل النطاق) |
| 12 | المالية التشغيلية (سندات/مصروفات/حسابات) | ✅ مُنفَّذ (`CompanyFinanceService` + مسارات `admin/company-finance/*` + شاشة `company_finance_ops`) |
| 13 | المقاعد (المخزون/التخصيص) | ✅ مُنفَّذ مسبقاً (`trip_seat_inventory`, `bus_layout_designer_migration.sql`) |
| 14 | فلترة/تبويبات حالة متقدمة في «إدارة التذاكر» (Prompt 1 §5.1–5.4) | ✅ مُنفَّذ (فلاتر تاريخ الحجز/السفر + 4 تبويبات حالة + أعمدة مسار/مصدر/تاريخ) |
| 15 | تصدير/طباعة القوائم والتقارير (Prompt 1 §14.4) | ✅ مُنفَّذ (CSV + طباعة على 4 شاشات: التقارير/التذاكر/طلبات الوكلاء/تقارير الوكيل) |
| 16 | تقارير المنصة الموسّعة (Prompt 1 §14.2–14.3) | ✅ مُنفَّذ (Backend + واجهة: أداء الشركات/الوكلاء/الرحلات، أكثر المسارات، حالات التذاكر، الطلبات والغرامات/المسترد) |

---

## 4. سجل التنفيذ (يُحدَّث بعد كل مرحلة)

### المرحلة 0 — الفحص والتوثيق
- فُحصت البنية والقاعدة والخدمات والصفحات، وأُنشئ هذا الملف.

### المرحلة 1 — هجرة قاعدة البيانات
- أُنشئ ونُفِّذ `database/agent_portal_governance_migration.sql` (آمن/idempotent):
  - `ALTER TABLE agents MODIFY COLUMN company_id ... NULL` (لدعم وكيل النظام).
  - جداول جديدة: `booking_requests`, `booking_request_logs`, `platform_fee_policy`, `company_fee_policies`,
    `company_cities`, `company_currencies`, `company_exchange_rate_logs`.
  - صف افتراضي للسياسة العامة: `INSERT IGNORE INTO platform_fee_policy (id) VALUES (1)`.
  - **19 صلاحية جديدة** + منحها للأدوار (`agent`, `company_admin`, `booking_officer`, `super_admin`).
- ملاحظة: `database/company_tenant_governance_migration.sql` موجودة مسبقاً (مدير الشركة + `company_role_permissions`).

### المرحلة 2 — العزل الأمني للوكلاء
- `includes/TenantScope.php` (جديد): يشتق نطاق الشركة من الجلسة:
  - `super_admin` → `null` (غير مقيّد)، وكيل → شركة الوكيل (`agent_company_id` ثم `company_id`)،
    «وكيل النظام» (وكيل بلا شركة) → `null`، موظف شركة → `company_id`.
  - `assertCompanyAccess()` يمنع الوصول لبيانات شركة أخرى.
- `includes/ReferenceService.php`: أُضيفت بارامترات `?int $companyId` إلى `searchTrips/upcomingTrips/trip/seats`
  لفرض نطاق الشركة، ورفض مخطط مقاعد لرحلة لا تتبع الشركة.
- `api/v1/index.php`: كل مسارات الرحلات المرجعية تمرّر `TenantScope::companyIdFor($actor)` (الأسطر ~700-732).

### المرحلة 3 — خدمة الطلبات + API
- `includes/BookingRequestService.php` (جديد، ~703 سطر): `policy` / `saveCompanyPolicy` / `savePlatformPolicy` /
  `create` / `listFor` / `details` / `decide` / `execute` / `report`.
  - العزل: `super_admin` يرى الكل (مع فلتر company_id)، الوكيل يرى طلباته (`agent_id`)، موظفو الشركة يرون طلبات شركتهم.
  - `create` يحسب الغرامة/المسترد من السياسة المطبّقة ويحفظ `fee_snapshot_json` + سجل `booking_request_logs`.
  - يحتوي `assertBookingScope` / `assertRequestScope` / `assertRequestManageScope` لمنع أي وصول عبر الشركات.
- `api/v1/index.php`: مسارات الطلبات والسياسات (الأسطر 1149-1230):
  | Route | Method | الصلاحية/النطاق |
  |---|---|---|
  | `agent/wallet` \| `agent/transactions` \| `agent/commissions` | GET | `requireUser` (الوكيل نفسه) |
  | `agent/bookings` | GET | وكيل فقط (`agent_id != null`) |
  | `booking-requests` | GET | `requireUser` + عزل داخل الخدمة |
  | `booking-requests/report` | GET | `requireUser` + عزل |
  | `booking-requests` | POST | `requireUser` + CSRF + صلاحية حسب النوع |
  | `booking-requests/{id}/decide` | POST | CSRF + `manage/approve_agent_requests` أو `manage_platform_requests` |
  | `booking-requests/{id}/execute` | POST | CSRF + صلاحية الإدارة |
  | `booking-requests/{id}` | GET | `requireUser` + عزل |
  | `fee-policy` | GET | `requireUser` (سياسة الشركة/العامة) |
  | `company/fee-policy` | PUT | CSRF + `manage_fee_policies` |
  | `platform/fee-policy` | PUT | CSRF + `manage_platform_policies` |

### المرحلة 4 — واجهة الوكيل/الشركة/المنصة (`assets/js/app.js`)
- `agentDashboardPages` (السطر 76) صارت تضم: `home, bookings, tickets, agent_requests, agent_reports, wallet, transactions, commissions`.
- `dashboardPageMeta` (الأسطر ~948-951): أُضيفت عناوين `agent_requests` (تختلف حسب الدور)، `agent_reports`, `fee_policy`.
- `dashboardSidebar` (السطر ~1231): قائمة الوكيل الجديدة (إدارة الحجوزات/التذاكر/طلبات التعديل والإلغاء/التقارير + المالية)،
  وأُضيفت عناصر الأدمن `agent_requests` (طلبات الوكلاء) و`fee_policy` (سياسات الغرامات)، مع `permissionMap`.
- `loadDashboardPage` (السطر ~1298): توجيه للصفحات الثلاث الجديدة.
- دوال جديدة (الأسطر ~1874-1992): `dashboardAgentRequests`, `openBookingRequestCreate`, `decideBookingRequest`,
  `executeBookingRequest`, `showBookingRequestDetail`, `dashboardAgentReports`, `dashboardFeePolicy` + مبدّلات عربية.

### المرحلة 5 — دعم إرجاع معرّف المسافر
- `includes/BookingService.php`: أُضيف `bp.id AS booking_passenger_id` لاستعلام مسافري الحجز (السطر ~839)
  لتمكين نموذج طلب «التعديل» من بناء `requested_changes.passengers` بشكل صحيح.

### المرحلة 6 — مدن/عملات مستقلة لكل شركة (Prompt 2 §§14–15)
- **الهجرة:** `database/company_governance_cities_currencies_migration.sql` (آمن/idempotent) —
  صلاحيتان جديدتان: `manage_company_cities` (إدارة مدن الشركة)، `manage_company_currencies` (إدارة عملات الشركة)،
  ممنوحتان لـ `company_admin` + `super_admin` عبر `INSERT IGNORE role_permissions`. **نُفِّذت بنجاح.**
- **الخدمة:** `includes/CompanyGovernanceService.php` (جديد، ~353 سطر) في `App\Includes`:
  - المدن: `cities()` (LEFT JOIN `company_cities` → `{company_id, items}` مع `company_status`/`is_frozen`/`company_status`)،
    `cityStatus()` (`active` = `DELETE` من `company_cities` للعودة للحالة العامة، `frozen` = `INSERT ... ON DUPLICATE KEY UPDATE`)،
    `operationalCities()` (المدن المتاحة فعلياً لشركة = غير مجمّدة).
  - العملات: `currencies()`، `currencyStatus()` (يمنع تعطيل الافتراضية → `DEFAULT_CURRENCY_REQUIRED`)،
    `currencyDefault()` (transaction: تصفير ثم ضبط الجديدة)، `currencyRate()` (transaction: upsert + `INSERT` في
    `company_exchange_rate_logs`)، `rateHistory()`.
  - مساعدات: `upsertCompanyCurrency()`, `assertPlatformCurrency()`, `resolveCompanyId()` (super_admin يلزمه `company_id` صريح)،
    `assertPermission()`, `one()`, `all()`.
- **API:** `api/v1/index.php` — أُضيف `use App\Includes\CompanyGovernanceService;` (السطر 42)،
  `$companyGovernance = new CompanyGovernanceService($database);` (السطر 89)، و**7 مسارات** (الأسطر ~1236-1284):
  | Route | Method | الحماية |
  |---|---|---|
  | `company/cities` | GET | `requireUser` + عزل داخل الخدمة (`company_id` اختياري لـ super_admin) |
  | `company/cities/{id}/status` | PUT | CSRF + صلاحية `manage_company_cities`/`manage_settings` |
  | `company/currencies` | GET | `requireUser` + عزل |
  | `company/currencies/{id}/status` | PUT | CSRF + `manage_company_currencies`/`manage_settings` |
  | `company/currencies/{id}/default` | PUT | CSRF + `manage_company_currencies`/`manage_settings` |
  | `company/currencies/{id}/rate` | PUT | CSRF + `manage_company_currencies`/`manage_settings` |
  | `company/currencies/{id}/rate-history` | GET | `requireUser` + عزل |
- **الواجهة (`assets/js/app.js`):**
  - `dashboardSidebar` (السطر ~1231): `company_cities` (مدن الشركة)، `company_currencies` (عملات الشركة) بعد `companies`.
  - `permissionMap`: `company_cities`/`company_currencies` → `manage_company_cities`/`manage_company_currencies`/`manage_settings`.
  - `dashboardPageMeta` (السطر ~952): عنوانان جديدان.
  - `loadDashboardPage` (السطر ~1300): توجيه للصفحتين.
  - دوال جديدة (الأسطر ~1995-2081): `companyGovernanceCompanies()` (تجلب الشركات لـ super_admin)،
    `companySelectMarkup()`، `dashboardCompanyCities()` (جدول مدن + زر تجميد/تفعيل)،
    `dashboardCompanyCurrencies()` (جدول عملات + أزرار افتراضية/تفعيل/سعر/سجل مع `rateModal()` و`historyModal()` و`scopedBody()`).

### المرحلة 7 — شاشات الشركة: الموظفون + سجل التدقيق + المالية التشغيلية + عزل الجلسات (المجموعة A)
- **موظفو الشركة (Company Staff):**
  - Backend: `AdminService::companyStaff()` (عزل `companyScope`، JOIN `company_users`+`users`+`companies`، فلاتر `status`/`q`/الأدوار)،
    و`assertStaffManagePermission()`، وتعديل `createAdminUser`/`updateAdminUser` ليشملا أدوار الموظفين
    (`company_admin, booking_officer, accountant, support, driver`) مع قيد النطاق داخل الشركة.
  - API: `GET admin/company-staff` (السطر 1373) يستخدم `$adminOps->companyStaff(...)`. أوامر الإدارة تُعاد استخدام
    `admin/users` (`POST`/`PUT`/`DELETE`) و`admin/users/{id}/roles` و`admin/users/{id}/status`.
  - صفحة: `admin/company-staff.php` (رقيقة عبر `_layout.php`) + عنصر شريط `company_staff`.
- **سجل التدقيق (Audit Log):**
  - Backend: `AdminService::auditLog()` (السطر 2453) — عزل `companyScope`، فلاتر `action` LIKE/`entity_type`/`user_id`/`date_from`/`date_to`، LIMIT 500.
  - API: `GET admin/audit-logs` (السطر 1362). صفحة: `admin/audit.php` + عنصر `audit_log`.
- **المالية التشغيلية (Company Finance Ops):**
  - Backend: `CompanyFinanceService` (`accounts`/`vouchers`/`createVoucher`/`cancelVoucher`/`expenses`/`createExpense`/`summary`/`transactions`).
  - API: `admin/company-finance/accounts|vouchers|expenses|summary|transactions` + `vouchers/{id}/cancel` + `settings` PUT (الأسطر 1379-1444).
  - صفحة: `admin/company-finance-ops.php` + عنصر `company_finance_ops`.
- **عزل الجلسات/الأمن:** `Auth::adminSessionOverview()` مع عزل النطاق (`assertSessionAdminScope`)، مدعوم بـ `user_sessions`/`security_settings`
  (هجرة `security_sessions_migration.sql`).
- **الواجهة (`assets/js/app.js`):** إضافة `permissionMap`/`pageMap`/توجيه `loadDashboardPage` للصفحات الثلاث، ودوال:
  `dashboardCompanyFinanceOps`, `companyVoucherDialog`, `companyExpenseDialog`, `dashboardCompanyStaff`, `companyStaffDialog`,
  `companyStaffRoleDialog`, `companyStaffStatusDialog`, `dashboardAuditLog`, `showAuditDetail` (بعد `dashboardCompanyFinance`).

### المرحلة 8 — فلترة التذاكر + تصدير/طباعة + تقارير المنصة الموسّعة (البند الأخير)
- **فلترة «إدارة التذاكر» (Prompt §5.1–5.4):**
  - Backend `api/v1/index.php` — مسار `GET tickets` (~836-865): فلاتر `ticket_status` (active/used/cancelled/void، و`expired`=cancelled+void)،
    و`booking_date_from/to` على `DATE(b.created_at)` و`travel_date_from/to` على `DATE(t.departure_at)` (تُتجاهل القيم غير الصالحة بـ `preg_match`)،
    مع إضافة أعمدة `b.created_at AS booking_created_at`، `b.source AS booking_source`، وعمود فرعي `route_label` من `booking_segments`.
  - مسار `GET tickets/{id}` (~878): أُضيف `booking_created_at` و`route_label` لتفاصيل التذكرة.
  - الواجهة `assets/js/app.js` — أُعيدت كتابة `dashboardTickets(host,filters)` (السطر ~2047): فورم تصفية بأربعة حقول تاريخ + زر إعادة ضبط،
    و4 تبويبات حالة (`active/all/used/expired`)، وأُعيدت `bookingTicketsTable(items)` بـ13 عموداً، وأُضيفت `bookingSourceLabel()`،
    وتُعرض `route_label`/`booking_created_at` في `showTicket()`.
- **تصدير/طباعة (Prompt §14.4):** أُضيفت أدوات عامة في `assets/js/app.js` (الأسطر ~175-179):
  `tableToolsMarkup()`, `csvEscape()`, `downloadCsv()`, `printTableElement()`, `bindTableTools()` — وتُربط بجداول:
  `dashboardReports`, `dashboardTickets`, `dashboardAgentRequests`, `dashboardAgentReports`. أُضيف CSS `.table-tools`/`.ticket-status-tabs`/`.ticket-status-tab`/`.ticket-filter-actions` في `assets/css/app.css`.
- **تقارير المنصة الموسّعة (Prompt §14.2–14.3):**
  - Backend `includes/DashboardService.php` — `report($actor,$filters)` (~54-175): أُضيفت أقسام إرجاع جديدة
    `by_company`، `by_agent`، `by_trip`، `top_routes`، `tickets`، `requests_by_status`، `requests_by_type`، مع استخراج `$startDate/$endDate` لإعادة الاستخدام،
    وعزل النطاق (وكيل→`agent_id`، غير super_admin→`company_id`، والطلبات بعزل مستقل عبر `booking_requests`).
  - الواجهة `assets/js/app.js` — `dashboardReports(host,filters)` (السطر ~2028): أُضيفت سبعة جداول تقارير جديدة عبر الأداة `reportTablePanel()`
    (أداء الشركات/الوكلاء/الرحلات، أكثر المسارات طلباً، حالات التذاكر، الطلبات حسب الحالة/النوع) مع تصدير/طباعة لكل جدول.
- **رفع إصدار الأصول:** `app.js?v=20261212-04` (في `agent.php`, `customer.php`, `admin/_layout.php`)، و`app.css?v=20261211-02`.

---

## 5. الملفات والجداول المعدَّلة

### ملفات جديدة
- `includes/TenantScope.php`
- `includes/BookingRequestService.php`
- `includes/CompanyGovernanceService.php`
- `database/agent_portal_governance_migration.sql`
- `database/company_governance_cities_currencies_migration.sql`
- `database/security_sessions_migration.sql`
- `database/company_finance_vouchers_migration.sql`
- `admin/company-staff.php`, `admin/audit.php`, `admin/company-finance-ops.php` (صفحات رقيقة عبر `_layout.php`).

### ملفات معدَّلة
- `includes/ReferenceService.php` — نطاق الشركة في الرحلات/المقاعد.
- `includes/BookingService.php` — `booking_passenger_id` في تفاصيل الحجز.
- `includes/AdminService.php` — `auditLog`/`companyStaff`/`assertStaffManagePermission` + توسيع أدوار الموظفين في `createAdminUser`/`updateAdminUser`.
- `includes/Auth.php` — عزل نطاق جلسات الشركة في `adminSessionOverview`.
- `includes/CompanyFinanceService.php` — السندات/المصروفات/الحسابات/الإعدادات.
- `includes/DashboardService.php` — توسيع `report()` بأقسام التقارير الموسّعة (`by_company`/`by_agent`/`by_trip`/`top_routes`/`tickets`/`requests_by_status`/`requests_by_type`).
- `api/v1/index.php` — مسارات `booking-requests*` و`fee-policy*` و`agent/*` + `company/cities*` و`company/currencies*` + `admin/audit-logs` و`admin/company-staff` و`admin/company-finance/*` + فلاتر `GET tickets` وأعمدة المسار/المصدر.
- `assets/js/app.js` — صفحات/قوائم/نماذج الطلبات والسياسات والتقارير للوكيل والأدمن + شاشتا مدن/عملات الشركة + شاشات الموظفين/التدقيق/المالية التشغيلية + فلترة/تبويبات التذاكر + أدوات التصدير/الطباعة وجداول التقارير الموسّعة.
- `assets/css/app.css` — أنماط `.table-tools`/`.ticket-status-tabs`/`.ticket-status-tab`/`.ticket-filter-actions`.
- `admin/_layout.php` — خرائط الصفحات والصلاحيات لعناصر `company_finance_ops`/`company_staff`/`audit` + رفع إصدار `app.js`.
- `agent.php`, `customer.php` — رفع إصدار `app.js?v=20261212-04`.
- `database/schema.sql` — أُضيفت الجداول الجديدة ليبقى مرجعاً كاملاً (72 جدولاً).

### جداول قاعدة البيانات
- معدَّلة: `agents` (company_id nullable)، `companies.manager_user_id`، `user_devices.blocked`.
- جديدة: `booking_requests`, `booking_request_logs`, `platform_fee_policy`, `company_fee_policies`,
  `company_cities`, `company_currencies`, `company_exchange_rate_logs`, `company_role_permissions`,
  `user_sessions`, `security_settings`, `vouchers`.
- بيانات: 19 صلاحية (بوابة الوكيل) + صلاحيتا مدن/عملات الشركة + صلاحيات مالية/تدقيق
  (`manage_company_finance`, `view_company_finance`, `view_company_audit`) + منح الأدوار + صفوف افتراضية
  (`platform_fee_policy=1`, `security_settings=1`).

### المرحلة 9 — توحيد شاشة الحجز (ملخص في الأعلى + مخطط واحد + بيانات المسافرين)
- **الطلب:** عرض «بيانات المسافرين + مخطط الرحلة (اختر المكان المناسب لك)» في **شاشة واحدة**، مع **ملخص الرحلة في الأعلى**، **بلا تكرار لمخطط المقاعد**، و**ترتيب حقول بيانات المسافرين**.
- **`assets/js/app.js`:**
  - `renderSeatSelection()` (~السطر 550): أُعيد بناء `root.innerHTML` إلى `<main class="seat-checkout-layout">` يحوي قسم ملخص علوي واحد `.seat-checkout-summary`
    (رأس + مسار الرحلة + تفاصيلها + إحصاءات المتاح/المختار + المقاعد المختارة + الإجمالي وزر المتابعة)، ثم `.seat-checkout-body`
    الذي يحوي **مخطط مقاعد واحد** `.seat-map-card` (`#seat-grid`) + `#passenger-form-host` (غير مخفي). أُزيلت عناصر المخطط/الملخص الجانبية المكررة.
  - إعادة تمييز المقاعد المختارة سابقاً عند الرسم (`preselected`) ليبقى الاختيار ظاهراً بعد استعادة الحجز.
  - `renderInlinePassengerForm()` (~السطر 577): حُذف `summaryStrip` و`busMiniMap` والخريطة الثانية `#passenger-seat-grid`؛ وأُضيفت حالة فراغ `.passenger-empty-card`.
  - `renderPassengerForm()` (~السطر 600): أصبحت **مغلّفاً يعيد استخدام `renderSeatSelection()`** بعد حذف النسخة المكررة القديمة بالكامل (`summaryStrip`/`busMiniMap`/`#passenger-seat-grid`/«خطوة 2 من 2»/زر «العودة للمقاعد»).
- **`assets/css/app.css`:** أُضيفت أنماط الشاشة الموحّدة (`.seat-checkout-layout`, `.seat-checkout-summary`, `.scs-trip/.scs-head/.scs-side/.scs-stats/.scs-chosen/.scs-total`, `.seat-checkout-body`, `.passenger-empty-card` + نسخ dark/responsive)؛ وترتيب حقول المسافر: `.passenger-form-grid` صار **3 أعمدة** (`.field.wide` يمتد 3) فتنتظم الحقول في صفوف كاملة؛ وأُزيل نصّ التلميح العالق `.passenger-form h3::after`.
- **`assets/css/design-system.css`:** إضافة `:not(.passenger-form-grid)` في كتلة الـ media لمنع قاعدة `.passenger-main .form-grid` من كسر شبكة الحقول على الشاشات الصغيرة.
- **رفع إصدار الأصول:** `customer.php` → `app.css?v=20261212-02`، `design-system.css?v=20261212-01`، `app.js?v=20261212-05`.
- **التحقق الفعلي (Chrome DevTools على `http://localhost:8081/rihla-site/choose-seats/31/2/`):** عدد مخططات المقاعد = **1** (لا تكرار)، الملخص أعلى الصفحة (top ≈117) والمخطط+النموذج أسفله (top ≈556)، و`grid-template-columns` لشبكة حقول المسافر = **3 أعمدة متساوية**، و`#passenger-form-host` داخل `.seat-checkout-body`، وحالة الفراغ تعمل عند عدم اختيار مقعد. `node --check app.js` نظيف.

---

## 6. نتائج الاختبارات (فعليّة عبر PHP CLI على قاعدة الإنتاج المحلية)

> تم الاختبار عبر سكربت مؤقت (`.ai-tmp/booking_request_probe.php`) ثم **حُذف** بعد الاختبار، وأُعيدت القاعدة لحالتها (0 طلبات).

| الاختبار | النتيجة |
|---|---|
| وجود الجداول السبعة الجديدة | ✅ موجودة |
| `agents.company_id` قابل للفراغ (NULL) | ✅ YES |
| عدد الصلاحيات الجديدة ومنحها للأدوار | ✅ 19 صلاحية (agent/company_admin/booking_officer/super_admin) |
| `TenantScope::companyIdFor` لـ super_admin / company_admin / وكيل شركة / وكيل نظام | ✅ null / 3 / 3 / null |
| `TenantScope::isSystemAgent` | ✅ true لوكيل بلا شركة، false لوكيل بشركة |
| سياسة الرسوم: `policy(null)` ثم `policy(1)` بعد الحفظ | ✅ source=platform → company |
| **احتساب الغرامة (مثال المستخدم):** قيمة تذكرة 20,000 بنسبة 10% | ✅ غرامة 2,000 / مسترد 18,000 (مطابق للصيغة 10,000/1,000/9,000) |
| إنشاء طلب «إلغاء» لحجز داخل نطاق الوكيل | ✅ نجح + سجل `created` + لقطة سياسة |
| **عزل الإنشاء:** وكيل شركة 1 يحاول طلباً على حجز شركة 2 | ✅ `FORBIDDEN` بلا أي إدراج |
| **عزل القوائم:** وكيل المالك / أدمن شركة 1 / أدمن شركة 2 / super_admin | ✅ 1 / 1 / **0** / 1 |
| **عزل القرار:** أدمن شركة 2 يحاول قراراً على طلب شركة 1 | ✅ `FORBIDDEN` |
| آلة الحالة: `new → under_review → approved` (+ سجل لكل خطوة) | ✅ صحيح |
| لِينت PHP لكل الملفات المعدَّلة (`php -l`) | ✅ لا أخطاء |
| تحليل JS لـ `app.js` | ✅ لا أخطاء صياغة |

**تنظيف بعد الاختبار:** حُذف سكربت الاختبار، وطُلبت الطلبات المولّدة، وحُذفت سجلات `audit_logs`/`notifications` الخاصة بالاختبار،
وتأكد أن `booking_requests = 0` و`company_fee_policies = 0`.

### المرحلة 6 — اختبار مدن/عملات الشركة (عبر سكربتات `.ai-tmp/*_probe.php` ثم حُذفت)

| الاختبار | النتيجة |
|---|---|
| الجداول الأربعة موجودة (`company_cities`, `company_currencies`, `company_exchange_rate_logs`, `company_fee_policies`) | ✅ exists |
| الصلاحيتان الجديدتان مسجّلتان | ✅ `manage_company_cities` / `manage_company_currencies` |
| **عزل المدن:** شركة 1 جمّدت المدينة 9 | ✅ تراها `frozen` بينما شركة 2 تراها `active` (عزل تام) |
| المدن التشغيلية: شركة 1 / شركة 2 | ✅ 14 / 15 |
| إلغاء تجميد مدينة (العودة للحالة العامة) | ✅ `company_cities` rows = 0 |
| **عزل العملات:** شركة 1 ضبطت العملة 3 افتراضية + سعر 12.5 | ✅ شركة 2 ترى `company_default=0` و`exchange_rate=null` |
| سجل أسعار الصرف | ✅ `[{old_rate:null,new_rate:"12.50000000",changed_by_name:"محمد الغزالي"}]` |
| super_admin مع `company_id` صريح (`cities($root,2)`) | ✅ يعيد مدن الشركة 2 |
| **سلبي — تعطيل العملة الافتراضية** | ✅ `DEFAULT_CURRENCY_REQUIRED` |
| **سلبي — super_admin بدون `company_id`** | ✅ `VALIDATION_ERROR` |
| مطابقة المسارات عبر API CLI | ✅ كل مسارات `company/*` ترجع `UNAUTHORIZED`/`CSRF_VALIDATION_FAILED` (مطابَقة ومحمية)، والمسار الوهمي `NOT_FOUND` |
| لِينت PHP + `node --check app.js` | ✅ نظيف |
| تنظيف القاعدة بعد الاختبار | ✅ `company_cities=0 company_currencies=0 rate_logs=0` |

### المرحلة 7 — اختبار شاشات الشركة (موظفون/تدقيق/مالية) + تحديث schema.sql

> تم عبر استعلام `information_schema` منفصل (`.ai-tmp/state_check.php` ثم **حُذف**)، دون أي كتابة في قاعدة الإنتاج.

| الاختبار | النتيجة |
|---|---|
| جداول المالية/الحوكمة/الجلسات موجودة (`vouchers`, `booking_requests`, `company_cities/currencies`, `company_role_permissions`, `user_sessions`, `security_settings`, …) | ✅ 11/11 EXISTS |
| `agents.company_id` قابل للفراغ | ✅ YES |
| `companies.manager_user_id` و`user_devices.blocked` | ✅ موجودان |
| الصلاحيات المفتاحية (`manage_company_staff`, `manage_company_finance`, `view_company_finance`, `view_company_audit`, `manage_company_cities`, `manage_company_currencies`, `manage_payments`) | ✅ كلها مسجّلة (missing: none) |
| مسارات الـ API الخلفية (`admin/audit-logs`, `admin/company-staff`, `admin/company-finance/*`) | ✅ موجودة في `api/v1/index.php` |
| دوال الواجهة (`dashboardCompanyFinanceOps`, `dashboardCompanyStaff`, `dashboardAuditLog`, النماذج) | ✅ موجودة في `assets/js/app.js` |
| لِينت PHP لكل الملفات المعدّلة (`php -l`) | ✅ لا أخطاء |
| تحليل JS لـ `app.js` (`node --check`) | ✅ لا أخطاء |
| **استيراد `schema.sql` الكامل في قاعدة اختبارية** (72 جدولاً + 10 جداول جديدة) | ✅ نجح بلا أخطاء، ثم حُذفت القاعدة الاختبارية |

### المرحلة 7 — اختبار وظيفي فعلي + أخطاء اكتُشفت وأُصلحت

اختبار عبر `php` CLI (سكربت مؤقت حُذف) على حسابات حقيقية: `super_admin (id=1)` و`company_admin (id=28, company=2)`.

| الاختبار | النتيجة قبل الإصلاح | النتيجة بعد الإصلاح |
|---|---|---|
| `AdminService::companyStaff` بلا فلتر | ❌ `InvalidArgumentException` (cleanText على قيمة فارغة) | ✅ super_admin=1، company_admin=1 (شركة 2 فقط) |
| `AdminService::auditLog` بلا فلتر | ❌ استثناء (cleanText + نقص `WHERE` في استعلام `entity_types`) | ✅ super_admin=355 سجل / 26 نوع، company_admin=44 سجل / 7 أنواع (شركة 2 فقط) |
| `CompanyFinanceService::createVoucher` بحقول اختيارية فارغة (`party_name`/`description_ar`) | ❌ استثناء | ✅ أُنشئ السند ثم حُذف |
| `CompanyFinanceService::createExpense` بوصف فارغ | ❌ استثناء | ✅ أُنشئ المصروف ثم حُذف |
| عزل `accounts`/`vouchers`/`expenses` حسب الشركة | ✅ | ✅ (0 صفوف نظيفة) |
| تنظيف القاعدة بعد الاختبار | — | ✅ `vouchers=0 expenses=0 booking_requests=0` |

**الإصلاحات (الملفات):**
- `includes/AdminService.php` — حماية `cleanText` للفلاتر (`action`/`entity_type`/`q`) بنمط `trim(...) !== ''`، وإضافة `WHERE` لاستعلام `entity_types` عند غياب نطاق الشركة.
- `includes/CompanyFinanceService.php` — حماية `cleanText` للحقول الاختيارية (`party_name`/`description_ar`/`notes_ar`/فلاتر `category`)، وتصحيح `catch (Throwable)` → `catch (\Throwable)`.

### المرحلة 8 — اختبار فلترة التذاكر + تقارير المنصة الموسّعة (عبر سكربت `.ai-tmp` مؤقت ثم حُذف، بلا كتابة في القاعدة)

| الاختبار | النتيجة |
|---|---|
| `DashboardService::report(super_admin)` — مفاتيح الإرجاع الجديدة | ✅ `by_company/by_agent/by_trip/top_routes/tickets/requests_by_status/requests_by_type` كلها موجودة |
| بيانات super_admin الفعلية | ✅ by_currency=2, by_company=3, by_agent=1, by_trip=8, top_routes=4, tickets=1, requests=0 |
| **عزل الشركة:** أدمن شركة 2 `report()` | ✅ `by_company` = صف واحد فقط (شركة 2) → `PASS`؛ `can_view_financials=0` |
| **فلتر super_admin بـ `company_id=2`** | ✅ `by_company` يعيد الشركة 2 فقط |
| **عزل الوكيل:** وكيل (agent_id=3, company=1) | ✅ `by_company` = الشركة 1 فقط؛ `by_agent` = صف واحد |
| `can_view_financials` حسب الدور | ✅ super_admin=1، أدمن شركة (بلا `manage_payments`/`view_financial_reports`)=0 |
| فلترة `GET tickets` (حالات + تواريخ) — جولة سابقة | ✅ all=5, active=5, used=0, expired=0؛ فلاتر التواريخ تعمل والقيم غير الصالحة تُتجاهل |
| تفاصيل `GET tickets/{id}` (id=19) | ✅ يُعاد `route_label` و`booking_created_at` |
| `php -l includes/DashboardService.php` | ✅ لا أخطاء |
| `node --check assets/js/app.js` | ✅ لا أخطاء صياغة |

**تنظيف:** حُذف سكربت `.ai-tmp/test-report.php` بعد الاختبار (لا كتابة في قاعدة الإنتاج).

---

## 7. المشكلات المعروفة والمتبقّي

### متبقٍّ (مرتب حسب الأولوية)
> **لا يوجد بند متبقٍّ من البرومبتين** — اكتملت البنود الثلاثة الأخيرة في هذه الجولة:
> 1. ✅ فلترة تاريخ الحجز/السفر وتبويبات الحالة المتقدمة في واجهة «إدارة التذاكر».
> 2. ✅ تصدير/طباعة قوائم الطلبات والتقارير (CSV + طباعة على 4 شاشات).
> 3. ✅ تقارير المنصة الموسّعة (أداء الشركات/الوكلاء/الرحلات، أكثر المسارات، حالات التذاكر، الطلبات والغرامات/المسترد).

> أُنجز سابقاً وكان ضمن المتبقّي: سجل تدقيق الشركة (✅ شاشة `audit_log`)، وإدارة موظفي الشركة (✅ شاشة `company_staff`).

### بنود اختيارية مستقبلية (لم تُطلب صراحةً — §14.4 «إن كان النظام يدعم ذلك»)
- **تصدير PDF:** لا توجد مكتبة PDF مُدمجة؛ الاعتماد حالياً على تصدير CSV + الطباعة (يمكن حفظ الطباعة كـ PDF من المتصفح).
- **رسوم بيانية في التقارير:** `Chart.js` محمّل في `admin/_layout.php` ويمكن استخدامه لتوسيع صفحة التقارير لاحقاً.

### مشكلات/ملاحظات معروفة
- `Response::error()` يُنفّذ `exit` (لا يرمي استثناءً)؛ الاختبارات السلبية تتطلب تشغيلاً مستقلّاً (subprocess) لكل حالة.
- **تحذير مهم:** `Security::cleanText()` **يرمي** `InvalidArgumentException` عند القيمة الفارغة/الزائدة الطول، فهو ليس للقراءة الآمنة. عند التعامل مع حقول/فلاتر اختيارية استخدم النمط: `$v = trim((string) ($x ?? '')); $clean = $v === '' ? '' : Security::cleanText($v, $max);` — وإلا سيؤدي الطلب إلى `INTERNAL_SERVER_ERROR`.
- أداة MySQL MCP غير فعّالة في هذه البيئة ("MySQL Connector/Python C Extension not available")؛ استخدم `php` CLI للتحقق.
- جميع الرحلات المرجعية للزوار/العملاء تبقى بلا نطاق (السلوك مقصود)؛ النطاق يُفرض فقط للمستخدم المُسجّل المرتبط بشركة/وكيل.
- `super_admin` بلا `company_id` صريح لا يمكنه استعراض بيانات مالية/حوكمة شركة محددة (يُلزم `company_id`)؛ هذا سلوك مقصود.

---

## 8. تعليمات الاستكمال

- أي تعديل على قاعدة البيانات يُضاف كملف `database/*_migration.sql` آمن (`IF NOT EXISTS` / `INSERT IGNORE` / `ALTER ... NULL`).
- أي عملية تشغيلية جديدة يجب أن تُشتق شركتها من الجلسة/العلاقة الفعلية في DB عبر `TenantScope`، لا من المتصفح.
- اختبر كل تغيير عبر استدعاء فعلي بحسابات: وكيل، أدمن شركة (شركتين مختلفتين)، super_admin — وتأكد من العزل عبر الشركات.
- عند إضافة مسار API: ضعه قرب القسم المناسب في `api/v1/index.php`، ووثّقه في الجدول أعلاه.
- لفحص قاعدة البيانات محلياً: اكتب سكربتاً مؤقتاً يستدعي `require 'includes/bootstrap.php';` ثم `$database->pdo()`، وشغّله بـ `C:\xampp\php\php.exe script.php` (تفادَ `php -r` في PowerShell لتعارض التوسيع)، واحذف السكربت بعد الانتهاء.
- بعد أي مرحلة: حدّث القسمين 4 و6 (وصفاً ونتائج)، والقسم 7 (المتبقّي).
