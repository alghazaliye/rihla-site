# تقرير عزل الشركات (Multi-Tenancy) — منصة "رِحلة"

- **النطاق:** التحقق من عزل بيانات الشركات عبر جميع نقاط الوصول في منصة PHP متعددة الشركات.
- **نوع العمل:** تدقيق قراءة فقط؛ لم يُعدَّل أي ملف ولم تُكتب بيانات.
- **مبدأ السرية:** لم يُدرَج أي سر.

---

## 1) الملخّص

**حالة عزل الشركات: سليم.**

المبدأ المعماري المُطبّق صحيح: **لا يُعتمد أبدًا على `company_id` القادم من المتصفح** لتحديد نطاق المستخدم؛ بل يُشتقّ من الجلسة/العلاقات في قاعدة البيانات عبر `TenantScope`، ثم تُقارن أي قيمة مطلوبة بالنطاق ويُرفض الخروج عنه بخطأ 403.

```
includes/TenantScope.php
- companyIdFor(): super_admin → null (غير مقيّد)؛ الوكيل → agent_company_id ثم company_id؛ خلافه → company_id من الجلسة.
- assertCompanyAccess(): إن كان النطاق ≠ null والشركة المطلوبة مختلفة → 403.
```

---

## 2) مصفوفة نقاط الوصول التي تقبل `company_id`

| النقطة | المصدر | آلية العزل الفعلية | النتيجة |
|---|---|---|---|
| `company/cities` GET/PUT | `$_GET`/JSON | `CompanyGovernanceService::resolveCompanyId` (305-321): غير super يُتجاهل المطلوب ويُعاد نطاق الجلسة | آمن |
| `company/currencies/*` | `$_GET`/JSON | نفس `resolveCompanyId` | آمن |
| `booking-requests` GET/report | `$_GET` | `BookingRequestService::listFor` (280-293): يفرض `br.company_id = scope` وإلا 403، و`company_id` فلتر يُضيّق فقط | آمن |
| `bookings/{id}` وسائر مسارات الحجز | المسار | `BookingService::detailsFor` (672-675) + `assertManagementScope` | آمن |
| `tickets/{id}` | المسار | فحص مالك/شركة (index.php:926-929) | آمن |
| `admin/company-finance/*` | `$_GET`/JSON | `CompanyFinanceService::resolveCompanyId` (332-343) + `assertCompanyScope` (345-353) | آمن |
| `admin/audit-logs` | `$_GET` | `AdminService::auditLog` (2597) عبر `companyScope` (3295) | آمن |
| `admin/company-staff` | `$_GET` | `AdminService::companyStaff` (2640) عبر `companyScope` | آمن |
| `admin/company-reviews` | `$_GET` | `companyReviews` (2832-2839) يفرض نطاق الشركة | آمن |
| `admin/people` | — | `people` (2256-2278): عزل العملاء بـ EXISTS على `b.company_id`/`b.agent_id` | آمن |
| `admin/companies/{id}/media|gallery` | المسار | `uploadCompanyMedia` (2118-2123)، `uploadCompanyGalleryImage` (2141-2146)، `assertCompanyGalleryAccess` (2178-2186) | آمن |
| `admin/agents/{id}/...` | المسار | `AgentService`: تحقق `company_id` مطابق وإلا 403 (أسطر 61, 84, 178, 235) | آمن |
| `dashboard/overview` | `$_GET` | `DashboardService::overview` (256-266): يُضاف `company_id = actor_company_id` لغير super ويُدمج بـ AND مع الفلتر | آمن |
| `reports/overview` | `$_GET` | `DashboardService::report` (77): يُضاف `b.company_id = access_company_id` لغير super | آمن |
| `fee-policy` GET | `$_GET` | `company_id` يُقبل لـ super فقط، أو يُشتق عبر `booking_id` بعد التحقق من النطاق (index.php:1268-1281) | آمن |
| `company/fee-policy` PUT | JSON | `TenantScope::companyIdFor` + super يحدد صراحةً (index.php:1284-1295) | آمن |

**P3:** `admin/catalog` و`dashboard/summary`/`dashboard/overview` و`reports/overview` تكتفي بـ `requireUser()`؛ لكن النتائج مُقيّدة بشركة المستخدم (أو فارغة لمن لا شركة له)، لذا **لا يوجد تسريب بين الشركات** — يبقى في بعضها عدم اتساق مع صلاحية الواجهة فقط (انظر SEC-07 في التقرير الأمني).

---

## 3) طبقة بناء الصلاحيات (RBAC)

الجداول: `roles`, `permissions`, `role_permissions`, `user_roles`, `company_role_permissions`.

- `AdminService::updateRolePermissions` (1996-2040): لغير super يُمنع تعديل الأدوار العامة، ويُقتصر على `company_role_permissions` لشركته فقط عبر `companyScopedRoleCodes()` (3322).
- `AdminService::assignUserRole` (1960): يفرض `manage_roles_permissions`.
- `companyScope` (3295-3320): يرفض أي `company_id` خارج نطاق الفاعل بـ 403 ويعيد `actor['company_id']`.
- `assertTargetUserInScope` (3339) و`userCompanyId` (3327): يمنعان إدارة مستخدمي شركة أخرى.

**النتيجة:** تحكم صلاحيات مُطبّق على الخادم في الطبقتين (الصفحة والـ API)، مع تسجيل تدقيق (`AuditLogger`) لمعظم العمليات الحسّاسة.

---

## 4) السيناريوهات التي تم اختبارها منطقيًا

1. **شركة A تطلب بيانات شركة B:** عبر `company_id` في الطلب → تُتجاهل/تُرفض (`resolveCompanyId`, `companyScope`, `assertCompanyScope`).
2. **وكيل يحاول حجز/دفع لحجز شركة أخرى:** يُرفض (`BookingService` سطور 354, 778, 789) و`TenantScope::assertCompanyAccess` في خدمة الطلبات (سطر 604).
3. **وكيل يطلب كشف حساب وكيل آخر:** يُرفض (AgentService:61/84/178/235).
4. **مستخدم غير super يطلب جلسات/تدقيق/موظفي شركة أخرى:** يُرفض/يُقيَّد بـ `companyScope`.
5. **مستخدم بلا شركة (غير super):** ترفض الخدمات بـ `FORBIDDEN` أو تُرجع نتائج فارغة (فلاتر `= NULL`)، فلا يتسرّب الكل.

---

## 5) ملاحظات

- **[MC-1] P3** — تفاوت في نقاط الدخول: بعض مسارات الـ API تستخدم `requireUser()` ثم تعتمد كليًا على الفحص داخل الخدمة. السلوك آمن في ما روجع، لكنه يجعل الأمان مرهونًا بانضباط كل دالة خدمة؛ يُفضّل توحيد بوابة صلاحية على مستوى الموجّه.
- **[MC-2] INFO** — `TenantScope::companyIdFor` تُعيد `null` لمدير النظام ولوكيل النظام بلا شركة؛ الأنظمة المستهلكة تُفسّر `null` كـ «غير مقيّد» لدى super، لكنها لدى وكيل النظام تُنتج شروطًا بمطابقة `NULL` (نتائج فارغة) — آمن لكن غير بديهي.
- **بنود «غير متحقق»:** أُجري التحقق بقراءة الكود ومطابقة الأدلة (ملف:سطر)، دون اختبار حقن فعلي عبر طلبات شبكة حقيقية.
