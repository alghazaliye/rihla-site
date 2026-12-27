# التقرير الأمني الشامل — منصة "رِحلة"

- **النطاق:** تدقيق أمني مقيّد بـ OWASP لمنصة PHP متعددة الشركات في `C:\xampp\htdocs\rihla-site`.
- **البيئة:** PHP 8.2.4 + MariaDB 10.4.28 (منفذ 3307)، XAMPP، Windows.
- **نوع العمل:** تدقيق قراءة فقط. لم يُعدَّل أي ملف من ملفات المشروع ولم تُكتب أي بيانات على قاعدة البيانات. الملفات الوحيدة المُنشأة هي هذا التقرير وتقرير عزل الشركات.
- **مبدأ السرية:** لم يُدرَج أي كلمة مرور أو مفتاح API أو سر في هذا التقرير. يُشار إلى وجود الأسرار بمكانها فقط دون قيمها.
- **منهجية:** قُرئ التنفيذ الفعلي (لا أسماء الملفات)، واستُخدم البحث النصي (Grep) لتتبّع أنماط: فحوص الصلاحيات، استخراج `company_id`، أنماط SQL، التحقق من CSRF، وأمن الكوكيز. كل نتيجة مُسنَدة بـ «ملف:سطر».

---

## 1) الملخّص التنفيذي

المنصة تعتمد بنية أمنية ناضجة نسبيًا: PDO باستعلامات مُعاملة (prepared statements) في كل الاستعلامات المراجَعة، تجزئة صلاحيات RBAC مُطبّقة على الخادم، طبقة عزل مستأجرين مركزية (`TenantScope`) تُشتق منها الشركة من الجلسة لا من مدخل المستخدم، حماية CSRF بترويسة `X-CSRF-Token`، وتخزين أسرار المزوّدين مشفّرًا (AES-256-GCM).

**النتيجة الإجمالية: لا توجد ثغرة من الفئة P0 (تنفيذ عن بُعد بلا مصادقة / حقن SQL / تسريب بيانات بين الشركات) في ما روجع.** معظم النتائج ذات أثر منخفض أو مشروطة ببيئة النشر.

**توزيع النتائج:** P0 = 0 | P1 = 0 | P2 = 3 | P3 = 7 | INFO = عدّة ملاحظات إيجابية.

---

## 2) قائمة النتائج

### P2

**[SEC-01] P2 | المصادقة والجلسات | `includes/bootstrap.php:34-39` | كوكي الجلسة لا يفرض Secure وSameSite=Lax فقط (ضعف أمن النقل) | الدليل: `session_set_cookie_params([... 'secure' => (!empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off'), 'samesite' => 'Lax', 'httponly' => true])` | السيناريو والأثر: عند تقديم الموقع عبر HTTP (الوضع الافتراضي على `http://<host>:8081`) لا يُضاف علم `Secure`، ما يسمح باعتراض الكوكي في الشبكة. أما `SameSite=Lax` فلا يمنع إرسال الكوكي في بعض طلبات التنقّل العلوي بين المواقع. التوصية: فرض HTTPS + `SameSite=Strict` للجلسات الإدارية، أو `Secure` دائمًا خلف وكيل عكسي موثوق.**

**[SEC-02] P2 | معالجة الأخطاء | `api/v1/index.php:32` مع `config/config.php` (`environment=local`) | كشف تفاصيل الاستثناءات عند إعداد بيئة محلية | الدليل: في معالج الاستثناءات المركزي، عند `environment === 'local'` تُعاد الصيغة `'خطأ غير متوقع: ' . $e->getMessage()` مع `hint` و`exception` (اسم الصنف). أخطاء PDO تُعالَج بمسارات عامة مسبقًا، لكن بقية الاستثناءات قد تكشف مسارات ملفات أو تفاصيل منطقية. | الأثر: تسريب معلومات داخلية (Information Disclosure) إذا نُشر الموقع بالإعداد الحالي دون تغيير `environment` إلى قيمة إنتاجية. التوصية: ضبط `environment` إلى قيمة غير `local` في الإنتاج.**

**[SEC-03] P2 | الملفات والأسرار | `config/config.php` (محمي بـ `.htaccess` فقط) | تخزين أسرار الإنتاج كنص صريح داخل جذر الويب | الدليل: يحتوي الملف على بيانات اتصال قاعدة البيانات ومفتاح تشفير الأمان (`security.encryption_key`) ومفتاح تشفير OTP (`otp_encryption_key`) بصيغة نص صريح. الحماية قائمة على `.htaccess`: قاعدة إعادة الكتابة `^(config|includes|classes|database) - [F,L]` (`.htaccess:109`) + `Require all denied` في `config/.htaccess`. | الأثر: إذا نُشر المشروع على خادم لا يقرأ `.htaccess` (nginx) أو مع `AllowOverride None`، تصبح الأسرار قابلة للقراءة وقد تُؤدي إلى اختراق كامل لقاعدة البيانات وانتحال التوقيعات المشفّرة. لم يُعثر على أي ملف `.env` حقيقي في المشروع. التوصية: نقل الأسرار إلى `.env` خارج جذر الويب وضبط حجب صريح على مستوى الخادم.**

### P3

**[SEC-04] P3 | المصادقة | `includes/OtpService.php:331` | كشف وجود الحساب عبر استعادة كلمة المرور (User Enumeration) | الدليل: `if (!is_array($user)) Response::error('البريد الإلكتروني أو رقم الهاتف غير مسجل في قاعدة البيانات.', 'ACCOUNT_NOT_FOUND', 404);` | الأثر: رسالة مختلفة عن حالة عدم الوجود تسمح بحصر الحسابات المسجّلة. لاحظ التعارض: `startLogin` يعيد رسالة عامة `OTP_UNAVAILABLE` (سطر 195) دون كشف. التوصية: توحيد الاستجابة العامة مهما كان وجود الحساب.**

**[SEC-05] P3 | المصادقة | `includes/OtpService.php:164-166` | كشف وجود الحساب عبر التسجيل (User Enumeration) | الدليل: خطأ `DUPLICATE_ACCOUNT` (409) عند تكرار البريد/الهاتف. | الأثر: حصر الحسابات. التوصية: مقبولة تجاريًا لكن يُفضّل استجابة موحّدة + تحقق لاحق.**

**[SEC-06] P3 | المصادقة | `includes/Auth.php:150-156` | تحديد معدّل المحاولات مفتاحه (email+IP) فقط | الدليل: `COUNT(*) FROM login_attempts WHERE email=:email AND ip_address=:ip ... INTERVAL 15 MINUTE) >= 5`. | الأثر: هجوم القوة الغاشمة الموزّع (عدة عناوين IP) أو استهداف عدة حسابات يتجاوز الحد؛ كما أن الحد لكل (بريد+IP) يسمح بمحاولات متعددة لكل IP على حسابات مختلفة. التوصية: إضافة عدّاد لكل IP و/أو لكل حساب مع تصعيد تأخيري (backoff).**

**[SEC-07] P3 | الصلاحيات والتحكم بالوصول | `api/v1/index.php:1986-1997` | مسار تقرير بلا فحص صلاحية مطابق للواجهة | الدليل: `reports/overview` يستدعي `requireUser()` فقط ثم يمرّر فلاتر من `$_GET` إلى `DashboardService::report`، بخلاف صفحة `admin/reports.php` التي تفرض `view_reports` (`.admin/_layout.php:44`). | الأثر: أي مستخدم مُصادَق داخل الشركة يستطيع قراءة ملخّصات تقارير شركته دون حمل صلاحية `view_reports` (عدم اتساق تفرّع الصلاحية). العزل بين الشركات سليم (النطاق يُضاف من الخادم). التوصية: فرض `requirePermissions(['view_reports'])` على المسار.**

**[SEC-08] P3 | ثغرات OWASP (XSS) | `assets/js/app.js` (232 استخدامًا لـ `innerHTML`) | بناء واجهة عبر `innerHTML` مع مصدر بيانات خادمي | الدليل: يوجد مُهرّب مركزي `const esc = (value) => String(value ?? '').replace(/[&<>'"]/g, ...)` (سطر 86) ويُستخدم على نطاق واسع (أمثلة: 215-218)، لكن الحجم الكبير (232 موضعًا) يمنع تأكيد تغطية كل استيفاء. | الأثر: خطر XSS مخزّن محتمل في أي موضع يدرج قيمة خادمية دون `esc`. **غير متحقق بالكامل** — يوصى بمراجعة آلية لكل استيفاء غير مغلّف بـ `esc()`.**

**[SEC-09] P3 | الملفات والأسرار | `.htaccess:53` | امتداد `.ps1` غير مشمول بالحجب | الدليل: نمط الحجب `\.(env|sql|md|log|test)$` لا يطابق `.ps1`، لذا فإن `test_api_readonly.ps1` قابل للتحميل عبر المتصفح. | الأثر: كشف اسم المضيف الداخلي (`http://alghazali1:8081/...`) في السطر 3. لا توجد أسرار داخل الملف. التوصية: إضافة `ps1` (و`sh`) إلى نمط الحجب أو نقل الملف خارج جذر الويب.**

**[SEC-10] P3 | الملفات والأسرار | `_backups/` و`رِحلة (1)/` | مجلدات غير محجوبة تسمح بتحميل ملفات المصدر | الدليل: لا يوجد `.htaccess` داخل هذين المجلدين، والحجب الجذري يمنع `config|includes|classes|database` فقط (`.htaccess:109`). وبالتالي يُسمح بتحميل ملفات مثل `.env.example` و`.gitignore` ومصادر تطبيق الجوال والبناء. **لم يُعثر على `.env` حقيقي** (البحث الشامل لـ `**/.env` لم يُرجِع نتائج). | الأثر: كشف هيكل/مصادر (Information Disclosure) لا أسرار. التوصية: إضافة `.htaccess` (`Require all denied`) أو نقل المجلدات خارج جذر الويب.**

### INFO (ملاحظات إيجابية مؤكدة)

- **[INFO-1] تحقق المصادقة:** `password_verify` (Auth.php:161) و`password_hash(..., PASSWORD_DEFAULT)` عند التسجيل (Auth.php عبر OtpService:178/400). سياسة كلمة المرور قابلة للضبط عبر `site_settings` (includes/PasswordPolicy.php).
- **[INFO-2] منع Session Fixation:** `session_regenerate_id(true)` عند إنشاء الجلسة (Auth.php:522)، مع بصمة جلسة `session_hash = hash('sha256', session_id())` (526) وإدارة أجهزة عبر كوكي `rihla_device_id` (HttpOnly/SameSite=Lax).
- **[INFO-3] OTP آمن:** توليد الرمز بـ `random_int` (OtpService:802)، تخزين `code_hash = hash('sha256', $code)` (476)، تحقق بـ `hash_equals` (226)، حد محاولات + قفل (221) و`challenge_id` بصيغة 64 hex (208)، وأسرار المزوّدين مشفّرة عبر `SecretVault`.
- **[INFO-4] CSRF:** `Security::assertCsrf()` يقارن ترويسة الطلب بـ `$_SESSION['csrf_token']` عبر `hash_equals` (Security.php:55)، واستُدعي في 166 موضعًا وكل مسارات التعديل. مسار `payments/webhook/moyasar` مُستثنى بشكل صحيح (يستخدم سر webhook عبر `PaymentService::handleWebhook` مع إشارة `signature_valid`).
- **[INFO-5] مكافحة SQLi:** كل الأنماط المراجَعة تستخدم prepared statements؛ الأجزاء الديناميكية مبنية من قوائم/أعمدة ثابتة داخلية (مثل `IN ({$placeholders})` مع معاملات مربوطة، وأعمدة تواريخ ثابتة في `tickets`).
- **[INFO-6] مكافحة IDOR:** `BookingService::detailsFor` (672-675) و`updateTicket` (1192 عبر `assertManagementScope`) و`cancel`/`receivePayment` تفرض ملكية/نطاق الشركة. مسار `tickets/{id}` GET يفرض مالكًا/شركة (index.php:926-929).
- **[INFO-7] لا LFI/RFI/Path Traversal:** `admin/assets.php` يعتمد قائمة أذونات ثابتة + `realpath` ويتحقق من بقاء المسار داخل جذر المشروع (سطور 5-24). مجلد `uploads` يمنع تنفيذ PHP (`.php|phtml|phar|php[0-9]*`).
- **[INFO-8] رفع الملفات:** التحقق بـ `getimagesize` + قائمة MIME بيضاء + خريطة امتدادات + حد أبعاد (Auth.php: uploadProfileImage، وAdminService::storeImage).
- **[INFO-9] Open Redirect مُخفَّف:** `login.php:758-762` يقيّد الوجهة بأن تبدأ بـ `admin/` وبنفس `origin`.
- **[INFO-10] ترويسات أمان:** الجذر يضبط `X-Content-Type-Options`, `X-Frame-Options: SAMEORIGIN`, `Referrer-Policy`, `Permissions-Policy` (`.htaccess:90-95`) وAPI يضبطها أيضًا. **لا يوجد Content-Security-Policy** (يوصى بإضافته).

---

## 3) الإحصاءات

| البند | العدد |
|---|---|
| ملفات API المراجَعة | 1 (`api/v1/index.php`، ~2032 سطرًا) |
| تعريفات المسارات في API | ~270 (151 نمط `$route ===` + 119 نمط `preg_match`) |
| نداءات التحقق من المستخدم/الصلاحية في API | 230 (`requireUser`/`requirePermissions`) |
| نداءات `assertCsrf` في API | 166 |
| صفحات الإدارة | 42 ملفًا في `admin/` (منها `_layout.php`، `assets.php`) |
| حالة عزل الشركات | **سليم** (مع ملاحظات P3 غير حاجبة) — التفصيل في `MULTI_COMPANY_AUDIT.md` |

---

## 4) المحاور السبعة

### 7.1 المصادقة والجلسات
تدفق دخول/خروج سليم: `login()` مع تحديد معدّل (Auth.php:150-156)، `password_verify` (161)، `session_regenerate_id(true)` (522)، إنهاء جلسات (`logout`, `revokeSession`, `revokeOtherSessions`). أمن الكوكيز: HttpOnly دائم، Secure مشروط بـ HTTPS، SameSite=Lax (SEC-01). OTP آمن (INFO-3) مع استثناء كشف الحساب (SEC-04/05). مسار الاستعادة عبر 3 مراحل OTP مع CSRF. **P2/P3 كما أعلاه.**

### 7.2 الصلاحيات والتحكم بالوصول
بناء RBAC: `roles`, `permissions`, `role_permissions`, `user_roles`, `company_role_permissions` (تجاوز/تقييد على مستوى الشركة داخل `AdminService::updateRolePermissions` سطور 1960-2040). صفحات `admin/*` تفرض الصلاحية عبر `requireAdminPage` (`admin/_layout.php:126-155`: دور مسموح + فحص صلاحيات مع دعم `any`، وتقييد `users`/`permissions` على super/company admin). طبقة API تعتمد `requireUser()` ثم يفرض كل خدمة الصلاحية داخليًا (`assertPermission` في AdminService:2955، CompanyFinanceService:324، CompanyGovernanceService:324، BookingRequestService:638). **تم التحقق من اتساق هذه الفحوص في الخدمات المراجَعة.** الملاحظة الوحيدة: SEC-07 (تقرير بلا صلاحية `view_reports`).

### 7.3 ثغرات OWASP
- **SQLi:** لا يوجد حقن مرصود؛ prepared statements + قوائم داخلية ثابتة (INFO-5).
- **XSS:** استخدام مكثّف لـ `innerHTML` مع مهرّب مركزي `esc()` (SEC-08، غير متحقق بالكامل).
- **CSRF:** مُطبّق (INFO-4).
- **IDOR:** مُعالَج في الحجوزات/التذاكر (INFO-6).
- **Path Traversal / LFI / RFI / RCE:** لا يوجد مرصود (INFO-7).
- **File Upload:** مُقيّد (INFO-8).
- **Open Redirect:** مُخفَّف (INFO-9).
- **إعدادات الأخطاء:** SEC-02 + عدم ضبط `display_errors` في `includes/bootstrap.php` (يعتمد على `php.ini`؛ API تضبطه إلى `0` عند السطر 8).
- **ترويسات الأمان:** موجودة عدا CSP (INFO-10).

### 7.4 حماية تعدد الشركات
**مفصّل في `MULTI_COMPANY_AUDIT.md`.** الخلاصة: الشركة تُشتق من الجلسة عبر `TenantScope::companyIdFor` (TenantScope.php:18-31) ولا تُقبل قيمة `company_id` من المتصفح إلا لمدير النظام. جميع المسارات التي تستقبل `company_id` من المدخلات (`company/cities`, `company/currencies`, `booking-requests`, `admin/company-finance/*`, `dashboard/overview`, `reports/overview`, `fee-policy`) تمرّ عبر خدمات تفرض النطاق (`resolveCompanyId`/`companyScope`/`assertCompanyAccess`). **حالة العزل: سليم.**

### 7.5 الملفات والأسرار
`.sql`/`.env`/`.md`/`.log` محجوبة (`.htaccess:53`)، ومجلدات `config|includes|classes|database` محجوبة (98-109). **غير محجوب:** `.ps1` (SEC-09)، ومجلدا `_backups/` و`رِحلة (1)/` (SEC-10)، وملف إرشادي `.txt` قابل للتحميل. `config/config.php` يحتوي أسرارًا بنص صريح محمية بالـ `.htaccess` فقط (SEC-03).

---

## 5) أهم 5 نتائج

1. **[SEC-03] P2** — أسرار الإنتاج (قاعدة البيانات ومفاتيح التشفير) بنص صريح داخل جذر الويب، حمايتها قائمة على `.htaccess` وحده.
2. **[SEC-02] P2** — كشف تفاصيل الاستثناءات عند `environment=local` في معالج أخطاء API.
3. **[SEC-01] P2** — كوكي الجلسة بلا `Secure` عند HTTP و`SameSite=Lax` فقط.
4. **[SEC-07] P3** — `reports/overview` بلا فحص صلاحية `view_reports` المطابق للواجهة (عدم اتساق تفرّع الصلاحية).
5. **[SEC-04] P3** — كشف وجود الحساب عبر استعادة كلمة المرور (User Enumeration).

---

## 6) قيود وبنود «غير متحقق»

- **XSS (SEC-08):** لم يُجرَ فحص شامل لجميع مواضع `innerHTML` (232)؛ يلزم مراجعة آلية للاستيفاءات غير المغلّفة بـ `esc()`.
- **دقة تحقق توقيع Webhook:** تم التأكد من وجود مسار التحقق (`signature_valid`) ومن رفض الحمولة غير الصالحة، لكن **لم** يُتحقق من تفاصيل خوارزمية التوقيع داخل `MoyasarGateway`.
- **قابلية الوصول الفعلية عبر HTTP:** استُنتجت من قواعد `.htaccess` ومخطط الملفات دون إرسال طلبات فعلية للخادم.
- **إعدادات `php.ini` الفعلية** (`display_errors`/`error_reporting` للصفحات غير API) لم تُفحص مباشرة.
