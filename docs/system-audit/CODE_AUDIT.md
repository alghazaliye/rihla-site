# تقرير التدقيق الهندسي للكود — منصة «رِحلة» (Rihla)

> **نوع المهمة:** تدقيق وتحليل ثابت (Static Code Audit) — قراءة فقط، بدون أي تعديل على ملفات المشروع.
> **المسار:** `C:\xampp\htdocs\rihla-site`
> **البيئة:** PHP 8.2 + MariaDB/MySQL، XAMPP على Windows.
> **المنطقة الزمنية المعلنة:** `Asia/Aden` (من `config/config.php`).
> **تاريخ التقرير:** 2026-12-14

---

## 0. منهجية التدقيق ونطاقه

اعتمد التدقيق على قراءة فعلية للكود مع الاستشهاد بمسارات الملفات وأرقام الأسطر، إضافة إلى فحوصات نمطية (Grep) عبر كامل مجلدات:

- الصفحات العامة (`*.php` في الجذر).
- لوحة الإدارة `admin/*.php`.
- طبقة الخدمات `includes/*.php`.
- نقطة النهاية `api/v1/index.php`.
- الواجهة `assets/js/*` و`assets/css/*`.
- الإعداد والتشغيل `config/*.php`، `.htaccess`، `classes/Database.php`، `includes/bootstrap.php`.
- الهجرات `database/*.sql`.

### الملفات التي راجعتها فعلياً (قراءة كاملة أو مقاطع جوهرية)

عددها **~22 ملفاً** (يُضاف إليها فحص أنماط Grep على كل ملفات `includes/`، `assets/js/`، وجميع ملفات PHP في المشروع):

`includes/bootstrap.php`، `config/config.php`، `classes/Database.php`، `.htaccess`، `api/v1/index.php` (مقاطع واسعة)، `includes/Auth.php` (مقاطع)، `includes/BookingService.php` (مقاطع)، `includes/AdminService.php` (مقاطع)، `includes/AgentService.php` (مقاطع)، `includes/OtpService.php` (أنماط)، `includes/PaymentService.php` (أنماط)، `includes/Security.php`، `includes/Response.php`، `admin/_layout.php`، `admin/assets.php`، `admin/bookings.php`، `admin.php`، `index.php`، `page.php`، `sitemap.php`، `logout.php`، `assets/js/app.js` (بنية + أنماط).

### أجزاء لم تُفحص بالكامل — «غير متحقق»

يُذكر صراحةً أن الأجزاء التالية **لم تُفحص سطراً بسطر** ونتائجها **غير متحققة**:

- `assets/js/app.js` بالكامل (~4506 سطر) — فُحصت البنية العامة والأنماط الأولى فقط (غير متحقق من منطق الشاشات، معالجة الأخطاء، وإدارة الحالة داخلياً).
- بقية `admin/*.php` (~40 ملفاً آخر) — فُحص منها `_layout.php` و`assets.php` و`bookings.php` فقط. **(بقية الصفحات غير متحققة)**.
- مستوى أعمق من `includes/*.php` غير المقروءة كاملاً: `CmsService`, `CmsMediaService`, `CmsMenuService`, `CmsSettingsService`, `CompanyFinanceService`, `CompanyGovernanceService`, `ContactBranchService`, `ContactMessageService`, `ContactService`, `DashboardService`, `InvoiceService`, `MoyasarGateway`, `NotificationService`, `PasswordPolicy`, `PaymentGatewayInterface`, `PublicPageSettingsService`, `ReferenceService`, `SecretVault`, `Seo`, `SiteSettingsService`, `TenantScope`, `TranslationAdminService`, `TripDisplaySettingsService` — **(غير متحققة تفصيلياً)**.
- ملفات الهجرات `database/*.sql` (~40 ملفاً) — لم تُراجع بنيتها بالتفصيل. **(غير متحقق)**.
- **تحليل «الدوال/الملفات غير المستخدمة» (Dead Code) لم يكتمل** — يتطلب بحثاً منظّماً عن الاستدعاءات غير المباشرة (`call_user_func`, `->{$var}(`, `"$class"`, `new $class`). لم أُكمل هذا الفحص، والنتائج المتعلقة بدوال «غير مستخدمة» **غير متحققة** عدا ما ورد صراحةً في هذا التقرير.

---

## 1. الملخص التنفيذي

| المستوى | العدد |
|---|---|
| **P0** (حرِج) | 1 |
| **P1** (مرتفع) | 1 |
| **P2** (متوسط) | 6 |
| **P3** (منخفض) | 4 |
| **INFO** (معلوماتي) | 2 |
| **الإجمالي** | **14** |

### أهم 5 مشكلات

1. **[CODE-01] P0** — أسرار التشفير وكلمة مرور قاعدة البيانات مضمّنة نصّاً داخل `config/config.php`.
2. **[CODE-02] P1** — خلط منهجي بين توقيت PHP (`date()` بمنطقة `Asia/Aden`) و`NOW()` في MySQL عند كتابة/مقارنة انتهاء الجلسات ورموز OTP → احتمال انحراف بالساعات.
3. **[CODE-03] P2** — رمي `InvalidArgumentException` من طبقة الخدمات في مسارات إدارية غير ملفوفة بـ `try/catch` → استجابة `500` بدل `422` عند أخطاء التحقق.
4. **[CODE-04] P2** — كود ميت ومسارات مكرّرة في `api/v1/index.php` (`auth/me`, `admin/countries`, `admin/countries/{id}/status`).
5. **[CODE-06] P2** — معالجة الأموال بمزيج من `number_format` (نصّي) و`(float)` و`round` في مسار الحجوزات والمحافظ → عدم اتساق وقد يُسبّب فروق تقريب.

---

## 2. المشكلات التفصيلية

### [CODE-01] P0 — أسرار ومفاتيح حساسة مضمّنة في ملف الإعداد

- **الوحدة:** الإعداد/الأمان
- **الملف:السطر:** `config/config.php:12` ، `config/config.php:15` ، `config/config.php:22`
- **الوصف:** ملف الإعداد المُلتزم في المستودع يحتوي صراحةً على:
  - `security.encryption_key` = `'T5CRfjYWaPQpwALmQdlJ8Ep0yZnYyoUSdmV04UmJKbI='` (سطر 12) — مفتاح تشفير أسرار بوابات الدفع.
  - `otp_encryption_key` = `'7fb790c22f61c60321a97bebfacebbfedb9744b50e2bd54e3bc516edb1a03a7f'` (سطر 15) — مفتاح تشفير أسرار مزودي OTP.
  - `database.password` = `'738155'` (سطر 22) — كلمة مرور قاعدة البيانات، مع `username = 'root'`.
- **الدليل:** الأسطر 12/15/22 من `config/config.php` أعلاه.
- **الأثر:** أي تسريب للمستودع (Git، نسخة احتياطية، سيرفر) يعني كشف مفاتيح فك تشفير الأسرار وكلمة مرور مستخدم `root` لقاعدة البيانات → اختراق كامل. يجب نقل الأسرار إلى متغيرات بيئة/ملف خارج المستودع وتدوير المفاتيح الحالية.

---

### [CODE-02] P1 — خلط مزمن بين توقيت PHP (`Asia/Aden`) وتوقيت MySQL (`NOW()`)

- **الوحدة:** المصادقة/الجلسات/OTP/الحجوزات
- **الملفات:الأسطر:** `includes/Auth.php:535, 544, 792, 801, 804` ، `includes/OtpService.php:216, 282, 443` ، `includes/BookingService.php:219`
- **الوصف:** النظام يضبط منطقة PHP إلى `Asia/Aden` (`bootstrap.php:31`)، لكنه يكتب قيماً زمنية بطرق متباينة:
  - **كتابة بتوقيت PHP:** `$expiresAt = date('Y-m-d H:i:s', time() + 86400 * 30);` (`Auth.php:535`) ثم تُدرج في `user_sessions.expires_at` (سطر 549-550).
  - **مقارنة/تحديث بـ MySQL:** نفس العمود يُقارَن بـ `expires_at > NOW()` (`Auth.php:544, 801`)؛ و`last_activity_at` يُكتب بـ `NOW()` (سطر 804) بينما يُقارَن بـ `last_activity_at >= :idle_since` حيث `$idleSince` مُشتق من `date(...)` بتوقيت PHP (`Auth.php:800`).
  - **OTP:** كتابة `expires_at` بـ `date(...)` (`OtpService.php:282, 443`) مقابل التحقق بـ `strtotime($row['expires_at']) < time()` (`OtpService.php:216`) ومقارنات `NOW()` في القيود.
  - **الحجوزات:** `$heldUntil = date('Y-m-d H:i:s', time() + ($this->holdMinutes * 60));` (`BookingService.php:219`) بينما عناصر أخرى معتمدة على `NOW()`.
- **الدليل:** الأسطر المعنية أعلاه، ولا يوجد أي `SET time_zone` على اتصال PDO في `classes/Database.php:107-112`.
- **الأثر:** إذا اختلفت منطقة MySQL الجلسية عن `Asia/Aden` (وهو الشائع في XAMPP حيث MySQL يستخدم توقيت النظام/UTC)، فستُحسب صلاحية الجلسات ومهلة الخمول ورموز OTP وحجز المقعد بإزاحة تصل لساعات (انتهاء مبكر للمستخدمين أو بقاء رموز صالحة أطول). الحل: توحيد المصدر الزمني (استخدام `NOW()`/`CURRENT_TIMESTAMP` حصراً أو ضبط `time_zone` في PDO).

---

### [CODE-03] P2 — أخطاء التحقق تُترجم إلى `500` بدل `422` في مسارات إدارية

- **الوحدة:** API + AdminService
- **الملفات:الأسطر:** `includes/Security.php:35-42` ، `includes/AdminService.php:1684, 1689, 1699` ، `api/v1/index.php:1646-1658, 1660-1672`
- **الوصف:** `Security::cleanText()` ترفع `\InvalidArgumentException` عند قيمة فارغة/طويلة (`Security.php:40`). هذه الدالة تُستخدَم بكثافة داخل `AdminService` (مثال: إنشاء دولة `AdminService.php:1684-1699`، مدينة `1689`، عملة `1699`). لكن مسارات API التي تستدعي هذه الدوال — مثل `admin/countries` POST (`api/v1/index.php:1646`) و`admin/cities` POST (`1660`) — **لا تُغلّف الاستدعاء بـ `try/catch`**، على عكس مسارات الترجمة التي تعالِج نفس الاستثناء وتُرجع `422` (مقارنةً بـ `api/v1/index.php:148-158`).
- **الدليل:** غياب `try/catch` حول `$adminOps->createCountry(...)` (`index.php:1649`) و`createCity(...)` (`1663`) مقابل وجوده في `index.php:151-157`.
- **الأثر:** أي إدخال غير صالح (اسم فارغ بعد التنقية، أو يتجاوز الطول المسموح) يتسرّب إلى `set_exception_handler` العام (`index.php:10-37`) فيُرجع `500 INTERNAL_SERVER_ERROR` مع رسالة عامة، بدل `422 VALIDATION_ERROR` مفهومة للمستخدم. تشويش تجربة الاستخدام وإخفاء سبب الخطأ الحقيقي.

---

### [CODE-04] P2 — كود ميت ومسارات مكرّرة في نقطة النهاية المركزية

- **الوحدة:** API
- **الملف:الأسطر:** `api/v1/index.php:83-89` مقابل `350-353` ؛ `1646-1651` مقابل `1719-1724` ؛ `1653-1658` مقابل `1733-1738`
- **الوصف:**
  - `auth/me` (GET): مُعرّف مبكراً في السطر 83 وينتهي بـ `Response::success` (نوع إرجاع `never` يستدعي `exit` — انظر `includes/Response.php`)، ثم يُعاد تعريفه في السطر 350 وهو **كود لا يُنفَّذ أبداً** (المعالج المبكر يخرج دائماً).
  - `admin/countries` (POST): مُعرّف في السطر 1646، ثم **مكرّر حرفياً** في السطر 1719 (كتلة ثانية لا تُنفَّذ).
  - `admin/countries/{id}/status` (PUT): مُعرّف في السطر 1653، ثم **مكرّر** في السطر 1733.
- **الدليل:** الأسطر المذكورة، مع تأكيد أن `Response::success/error` نوع إرجاعها `never` وتستدعي `exit` (`includes/Response.php:9, 19, 35`).
- **الأثر:** إرباك صيانة، خطر أن يُعدَّل أحد التعريفين دون الآخر فتصبح التعديلات وهمية، وإطالة ملف ضخم (~2000+ سطر) بلا فائدة.

---

### [CODE-05] P2 — تعديل مخطط قاعدة البيانات تلقائياً أثناء الطلبات (DDL at runtime)

- **الوحدة:** الطبقة الأساسية + الخدمات
- **الملفات:الأسطر:** `classes/Database.php:81-92` ، `includes/BookingService.php:15-23, 30-42` ، `includes/Auth.php`، إلخ
- **الوصف:** `Database::ensureColumn()` تنفّذ `ALTER TABLE` على قاعدة البيانات عند أول طلب يكتشف غياب العمود (`Database.php:87`). ويُستدعى هذا النمط بكثافة في مُشيّدات الخدمات؛ فمُشيّد `BookingService` يستدعي سبع دوال `ensure*` (الأسطر 15-21) تنشئ جداول/أعمدة (`ensureTripCommissionColumns`, `ensurePaymentColumns`, `ensureBookingTaxColumns`, `ensureReviewTable`, ...).
- **الدليل:** `Database.php:81-92` + `BookingService.php:15-23`.
- **الأثر:**
  - مخطط الإنتاج يُعدَّل تلقائياً من مسار الطلب بدل هجرات منضبطة (`database/*.sql`) → تباين بيئات ومخاطر غير متوقعة.
  - `ALTER TABLE` قفل/كلفته عالية، وقد يسبب بطئاً أو تعارضاً عند الطلبات المتزامنة.
  - إضافة استعلام `information_schema` واحد لكل طلب (رغم التخزين المؤقت عبر `loadSchemaCache`) عند كل بناء خدمة.

---

### [CODE-06] P2 — معالجة مالية غير متسقة (نص vs عائم) في مسار الأموال

- **الوحدة:** الحجوزات/المحافظ
- **الملفات:الأسطر:** `includes/BookingService.php:206-217, 871-889` ، `includes/AgentService.php:92-94`
- **الوصف:** تُحسب المبالغ بمزيج من أنماط مختلفة:
  - `BookingService.php:206-210` تستخدم `number_format((float)...)` (تحويل إلى نص) ثم تُمرَّر إلى `INSERT` لأعمدة `DECIMAL`.
  - الأسطر 214-217 تعمل بـ `(float)` و`round(...)` على نفس القيم.
  - `chargeAgentWallet` تحوّل الأرصدة بـ `(float)` (الأسطر 871-875) وتكتب `$newBalance` كصور عائم مباشرة في `UPDATE` (سطر 887)، بينما `AgentService::creditWallet` تستخدم `number_format(..., 2, '.', '')` (سطر 93).
- **الدليل:** الأسطر أعلاه.
- **الأثر:** عدم اتساق في التدوير/النمط بين مسارات الخصم والشحن والاسترداد قد يُسبّب فروقاً بعُشرات القرش تراكمياً، ويجعل المقارنات (مثل `$amount > $available + 0.0001`) هشّة. يُستحسن توحيدها على عدد صحيح بالوحدة الصغرى (سنت) أو `bcmath` مع تقريب موحّد.

---

### [CODE-07] P2 — تكرار منطق «رصيد/ائتمان الوكيل» بين خدمتين

- **الوحدة:** الوكلاء/المالية
- **الملفات:الأسطر:** `includes/BookingService.php:865-889` مقابل `includes/AgentService.php:68-101`
- **الوصف:** منطق فحص الرصيد والحد الائتماني (`balance/credit_limit/used_debt/minimum_balance`) وتحديث `agent_wallets` وإدراج حركة `agent_wallet_transactions` مُكرَّر بين `BookingService::chargeAgentWallet` و`AgentService::creditWallet` (مع اختلاف في طريقة الحساب والنمط).
- **الدليل:** الكتلتان المذكورتان.
- **الأثر:** ازدواجية قواعد العمل المالية تعني أن أي إصلاح في إحداهما قد لا يُطبَّق على الأخرى → خطر خصم/شحن غير متسق.

---

### [CODE-08] P2 — نطاق (Domain) مضمّن في `sitemap.php` يخالف إعداد التطبيق

- **الوحدة:** SEO
- **الملف:السطر:** `sitemap.php:8-14`
- **الوصف:** الروابط مضمّنة نصّاً بالنطاق `https://rihla.kesug.com/` (الأسطر 9-13)، بينما `app_url` في الإعداد هو `http://localhost:8081/rihla-site` (`config/config.php:6`).
- **الدليل:** الأسطر أعلاه.
- **الأثر:** على بيئة التطوير/الاختبار تُنشر خرائط موقع بنطاق إنتاج، وعلى تغيير النطاق مستقبلاً يجب التعديل يدوياً في موضعين (تعارض مصدر الحقيقة). كما يوجد `sitemap.xml`/`sitemap.txt` ثابتة إضافية قد تتعارض.

---

### [CODE-09] P3 — docblock شارد/مكرّر فوق دالة واحدة

- **الوحدة:** الحجوزات
- **الملف:السطر:** `includes/BookingService.php:411-412`
- **الوصف:** تعليقان متتاليان لدالة واحدة:
  ```php
  /** @return array<string, mixed> */        // 411
  /** @return array{receipt_image_path:string} */  // 412
  public function uploadPaymentReceipt(...)  // 413
  ```
  الأول `(array<string,mixed>)` شارد ولا ينتمي للدالة التالية، ويُبقى تعليقاً معلّقاً بلا معنى.
- **الدليل:** الأسطر 411-413.
- **الأثر:** تشويش على أدوات التحليل الثابت وقراءة الكود؛ مخاطرة على توثيق النوع الصحيح للدالة.

---

### [CODE-10] P3 — بناء ~22 خدمة في كل طلب API (كلفة ثابتة)

- **الوحدة:** API
- **الملف:السطر:** `api/v1/index.php:91-113`
- **الوصف:** كل طلب يمر عبر نقطة النهاية ينشئ عشرات كائنات الخدمات (`BookingService`, `ReferenceService`, `BookingRequestService`, `AgentService`, `DashboardService`, `AdminService`, `OtpService`, `PaymentService`, `CmsService`, ...) قبل معالجة أي مسار.
- **الدليل:** الأسطر 91-113.
- **الأثر:** كلفة تهيئة ثابتة لكل طلب (تُخفّف جزئياً بوجود معالج مبكر لـ `auth/me` في السطر 83 وتخزين مخطط مؤقت). يُستحسن إنشاء الخدمة عند الحاجة (lazy) فقط.

---

### [CODE-11] P3 — اعتماد `date('Y-m-d H:i:s', time()+...)` لتوقيت الحجز

- **الوحدة:** الحجوزات
- **الملف:السطر:** `includes/BookingService.php:219`
- **الوصف:** `held_until` يُحسب من توقيت PHP، بينما بقية حقول الكتابة/القراءة في الجداول تعتمد غالباً على `CURRENT_TIMESTAMP`/`NOW()`. (مرتبط بـ CODE-02 لكن محدّد بحقل حجز المقعد).
- **الأثر:** نفس مخاطر انحراف المناطق الزمنية لحجز المقعد (انتهاء مبكر/متأخر لمهلة الحجز).

---

### [CODE-12] P3 — مُنقّي HTML يسمح بوسوم/وسمات عالية المخاطر

- **الوحدة:** الأمان/CMS
- **الملف:السطر:** `includes/Security.php:84-85`
- **الوصف:** ضمن `sanitizeHtml` تُسمح وسوم `iframe` وسمات `src`, `target`, `allow`, `allowfullscreen`, `referrerpolicy`. لا يوجد قيد على مخطط `src` (بما يسمح بقيم غير http/https)، ولا إضافة آلية `rel="noopener noreferrer"` عند `target="_blank"`.
- **الدليل:** قائمتا `$allowedTags` و`$allowedAttrs` في `Security.php:84-85`.
- **الأثر:** بما أن المحتوى يُحرّره المسؤول فقد يكون الأثر محدوداً، لكنه يسمح بحقن `<iframe>` مضمّن (clickjacking/تحميل خارجي) وتسهيل tab-nabbing. يُستحسن تقييد مخططات `src` وإلزام `rel` الآمنة.

---

### [CODE-13] INFO — حذف كوكي الجلسة بدون `samesite`

- **الوحدة:** المصادقة
- **الملف:السطر:** `includes/Auth.php:312`
- **الوصف:** عند الخروج يُستخدَم `setcookie(...)` بصيغة المعاملات الموضعية بدون تمرير `samesite` (على العكس من `bootstrap.php:34-39` وأماكن أخرى تستخدم مصفوفة الخيارات مع `samesite`).
- **الأثر:** منخفض (كوكي الحذف بلا قيمة)، لكنه عدم اتساق يستحق التوحيد.

---

### [CODE-14] INFO — حدود نتائج ثابتة بدون ترقيم صفحات (Cursor Pagination)

- **الوحدة:** API/الإدارة
- **الملفات:الأسطر:** `api/v1/index.php:175, 291, 631, 636` (`limit` ثابت/مقيّد للأعلى)
- **الوصف:** عدة نقاط نهاية قوائم تستخدم `LIMIT` مقيّداً بقيمة ثابتة أو سقف (مثل `limit ?? 250`، `limit ?? 100`، `logs(limit ?? 50)`)، بدون ترقيم صفحات فعلي (offset/keyset).
- **الأثر:** أفضل من غياب الحد (لا استعلامات غير محدودة)، لكن عند نمو البيانات ستُنقص السجلات القديمة بلا وصول، وقد تثقل الاستجابة عند بلوغ السقف. ملاحظة تحسينية.

---

## 3. ملاحظات إيجابية (ما تم التحقق من سلامته)

- **CSRF وسلامة الترويسات:** طبقة `Security::assertCsrf()` مطبّقة على مسارات الكتابة، والتحقق يُجرى على الخادم (مثال `api/v1/index.php:128, 1647`).
- **حجب الملفات الحساسة:** `.htaccess` يمنع الوصول إلى `config|includes|classes|database` وملفات `.env|sql|md|log|test`.
- **منع تسريب أخطاء الـ API كـ HTML:** `ini_set('display_errors','0')` مع مُعالج استثناءات مركزي يحوّل أخطاء PDO/JSON إلى رسائل JSON مفهومة (`api/v1/index.php:8-37`).
- **استعلامات مُعدّة (Prepared Statements):** `PDO::ATTR_EMULATE_PREPARES => false` والاستعلامات تعتمد المعاملات المُسمّاة (`classes/Database.php:107-112`).
- **تخزين مخطط مؤقت:** `loadSchemaCache()` يقلّل استعلامات `SHOW COLUMNS` المتكرّرة (`Database.php:29-54`).
- **تسجيل الخروج:** يحذف جلسة القاعدة والكوكي (`Auth.php:309-314`).

---

## 4. توصيات مرتبة حسب الأولوية

1. **(P0)** إخراج الأسرار من `config/config.php` إلى متغيرات بيئة/ملف خارج المستودع، وتدوير المفاتيح وكلمة مرور قاعدة البيانات فوراً.
2. **(P1)** توحيد مصدر الوقت: ضبط `SET time_zone` على اتصال PDO أو اعتماد `NOW()` حصراً في كل الكتابات والمقارنات الزمنية.
3. **(P2)** إزالة الكود الميت/المكرّر في `api/v1/index.php`، وتغليف استدعاءات الخدمات الإدارية بـ `try/catch` لاستثناءات التحقق (إرجاع `422`)، واعتماد تقريب مالي موحّد، ونقل منطق المحفظة إلى خدمة واحدة، وجعل نطاق `sitemap.php` مشتقاً من `app_url`.
4. **(P2/P3)** تجميد تعديل المخطط وقت التشغيل لصالح هجرات صريحة، وتقوية `sanitizeHtml`.
5. **(P3/INFO)** إنشاء الخدمات عند الحاجة، وإضافة ترقيم صفحات، وتوحيد خيارات الكوكيز.

---

## 5. حدود التحقق (تذكير)

هذا التقرير لا يغطي تحليلاً شاملاً لكل ملف في المشروع. الأجزاء المذكورة في القسم **«غير متحقق»** (أعلاه) — وبخاصة `assets/js/app.js` كاملاً، ومعظم ملفات `admin/*.php`، وعدد كبير من خدمات `includes/*.php`، وملفات `database/*.sql`، و**تحليل الدوال غير المستخدمة عبر الاستدعاءات الديناميكية** — لم تُفحص تفصيلياً، وأي استنتاج بشأنها يبقى **غير متحقق** حتى يُستكمل الفحص.
