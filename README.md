# رِحلة — منصة حجوزات الباصات

منصة عربية متكاملة لحجز تذاكر الباصات بين المدن، تشمل واجهة عامة للعميل (بحث الرحلات، اختيار المقاعد، الدفع الإلكتروني أو عبر الوكيل، إصدار التذاكر) ولوحة إدارة شاملة، وبوابة للوكلاء، وواجهة برمجية REST، ونظام إدارة محتوى (CMS) متعدد اللغات.

> **ملاحظة أمنية:** هذا المستودع للكود فقط. ملف الإعدادات `config/config.php` وملفات قاعدة البيانات (`*.sql`) والنسخ الاحتياطية مستثناة من Git ولا يجب رفعها.

---

## الميزات الرئيسية

- **واجهة العميل:** البحث عن الرحلات، اختيار المقعد، إدخال بيانات المسافرين، الدفع، وعرض/طباعة التذكرة مع رمز QR.
- **لوحة الإدارة:** إدارة الشركات، الحافلات، المدن والمحطات، المسارات الرئيسية والفرعية، الرحلات، المقاعد، الحجوزات، التذاكر، المدفوعات، الوكلاء، والعملات.
- **الإدارة المالية:** أرصدة الوكلاء، العمولات، المعاملات المالية، وتقارير مالية وتشغيلية.
- **بوابة الوكلاء:** تسجيل الدخول للوكيل، حجز الرحلات، ومتابعة الأرصدة والعمولات.
- **الأدوار والصلاحيات (RBAC):** أدوار متعددة (ومنها `super_admin`) مع صلاحيات دقيقة قابلة للتخصيص.
- **تعدد اللغات:** دعم لغات متعددة (العربية/الإنجليزية) مع نظام ترجمات وواجهة RTL/LTR عبر `LanguageService`.
- **إدارة المحتوى (CMS):** تحرير الصفحات العامة والأقسام والوسائط والقوائم وإعدادات SEO لكل لغة دون تعديل الكود.
- **التحقق وOTP:** سياسات كلمات مرور قابلة للتخصيص، ورمز تحقق (OTP) لعمليات الحساسة.
- **SEO وأدوات:** عناوين ووسوم وصفية مترجمة، خريطة موقع (`sitemap.xml`)، وملف `robots.txt`.

---

## التقنيات المستخدمة

| الطبقة | التقنية |
| --- | --- |
| الواجهة الخلفية | PHP 8 (بدون إطار عمل، مع Autoload بسيط)، `declare(strict_types=1)` |
| قاعدة البيانات | MySQL / MariaDB عبر PDO بترميز `utf8mb4` ومحرك InnoDB |
| الواجهة الأمامية | JavaScript و CSS خام (بدون Framework)، دعم RTL/LTR |
| الخادم | Apache مع `mod_rewrite` و`mod_headers` و`mod_expires` و`mod_deflate` |
| رمز التذكرة | مكتبة QR محلية (`assets/js/qrcode.min.js` + `qrcode-compat.js`) |
| بوابة الدفع | Moyasar (وضع Sandbox في البيئة المحلية) + الدفع عبر الوكيل |
| تطبيق جوال (مبدئي) | Flutter/Dart في مجلد `mobile/` |

---

## المتطلبات

- **PHP 8.3 أو أحدث** مع الامتدادات: `pdo_mysql`, `openssl`, `mbstring`, `json`, `curl`.
- **MySQL 5.7+** أو **MariaDB 10.4+**.
- **Apache 2.4+** مع تفعيل: `mod_rewrite`, `mod_headers`, `mod_expires`, `mod_deflate`.

---

## التثبيت والتشغيل

### 1) تنزيل المشروع

```bash
git clone https://github.com/alghazaliye/rihla-site.git
cd rihla-site
```

### 2) إعداد قاعدة البيانات

أنشئ قاعدة بيانات بترميز `utf8mb4` (الاسم المقترح: `rihla`)، ثم استورد المخطط:

```bash
mysql -u USERNAME -p rihla < database/schema.sql
```

ثم طبّق ملفات الترقية اللازمة من مجلد `database/` حسب الحاجة (مثل `*.sql` الخاصة بالميزات المُفعّلة).

### 3) إعداد الاتصال والتهيئة

انسخ ملف الإعداد النموذجي ثم عدّله:

```bash
cp config/config.php.example config/config.php
```

حدّد داخل `config/config.php`: `app_url`، وبيانات قاعدة البيانات (Host/Port/Name/Username/Password)، ومفتاح `security.encryption_key` (32 بايت بصيغة base64).

```php
'security' => [
    'encryption_key' => '<المفتاح السري هنا>',
],
'database' => [
    'host' => '127.0.0.1',
    'port' => 3306,
    'name' => 'rihla',
    'username' => 'root',
    'password' => '<كلمة المرور>',
    'charset' => 'utf8mb4',
],
```

> لا تشارك `config/config.php` بعد تعبئته، وهو مستثنى من Git عبر `.gitignore`.

### 4) التشغيل

**عبر XAMPP/Apache:** ضع المشروع داخل `htdocs` وافتح:

```
http://localhost/rihla-site/
```

**أو عبر خادم PHP المدمج:**

```bash
php -S 127.0.0.1:8082 -t .
```

> الواجهات الإدارية وواجهة الوكيل تتطلب جلسة دخول صالحة. تأكد من صلاحيات الكتابة على مجلد `uploads/`.

---

## بنية المشروع

```
rihla-site/
├── admin/            لوحة الإدارة (نقطة الدخول: admin/admin.php)
├── api/v1/           الموجّه المركزي للواجهة البرمجية REST
├── assets/           ملفات CSS و JavaScript (app, public-template, i18n ...)
├── classes/          الفئات الأساسية (Database)
├── config/           الإعدادات (config.php مستثنى من Git)
├── database/         المخطط (schema.sql) وملفات الترقية (migrations)
├── includes/         خدمات التطبيق (CmsService, BookingService, Auth, Security ...)
├── mobile/           تطبيق Flutter مبدئي
├── docs/             وثائق التثبيت
├── customer.php      واجهة العميل الرئيسية
├── agent.php         بوابة الوكيل
├── index.php         نقطة الدخول العامة (تحوّل إلى customer.php)
├── page.php          عرض صفحات CMS الديناميكية
└── .htaccess         قواعد التوجيه وإعدادات الأمان والأداء
```

---

## نقاط الدخول والمسارات

| المسار | الوصف |
| --- | --- |
| `/` | الصفحة الرئيسية العامة (بحث الرحلات) |
| `/admin` | لوحة الإدارة (تُوجَّه داخلياً إلى `admin/admin.php`) |
| `/search/` | صفحة البحث عن الرحلات |
| `/choose-seats/{trip}/{segment}/` | اختيار المقعد |
| `/passenger-details/{trip}/{segment}/` | بيانات المسافرين |
| `/payment/` | الدفع |
| `/bookings/` | حجوزات العميل |
| `/ticket/{id}/` | عرض/طباعة التذكرة |
| `/api/v1/...` | الواجهة البرمجية REST |

تُدار المسارات النظيفة عبر ملف `.htaccess` في الجذر.

---

## الواجهة البرمجية (API)

الموجّه المركزي هو `api/v1/index.php`. تشمل المسارات العامة مسارات المحتوى (`cms/pages`، `cms/pages/{slug}`)، ومسارات الإدارة المحمية (مثل `admin/cms/pages` و`admin/cms/languages`). راجع `API_AR.md` للتفاصيل.

---

## تعدد اللغات وإدارة المحتوى

- تُدار اللغات والترجمات عبر `LanguageService` والجدولين `languages` و`translations`.
- يدعم CMS تخزين محتوى الصفحات والأقسام وبيانات SEO لكل لغة عبر `translations_json`، مع إبقاء حقول التوافق السابقة (`title_ar`, `title_en`).
- يختار العرض العام لغة الزائر تلقائياً مع الرجوع (fallback) إلى اللغة الافتراضية ثم العربية.

---

## الأدوار والصلاحيات

- الصلاحيات الحساسة (إدارة المستخدمين، الإعدادات، الأدوار، الشركات، الدول، الترجمات، CMS) محصورة بدور `super_admin`.
- يمكن إدارة الأدوار والصلاحيات من: `admin/permissions.php` و`admin/users.php`.

---

## الأمان

- يستخدم النظام `Security::assertCsrf()` على نماذج ومسارات الإدارة الحساسة.
- تسجيل العمليات الحساسة في `audit_logs` عبر `AuditLogger`.
- يحجب `.htaccess` الوصول المباشر إلى `config/` و`includes/` و`classes/` و`database/` والملفات `*.sql` و`*.md` و`*.env`.
- ترويسات أمان عامة: `X-Content-Type-Options`, `Referrer-Policy`, `X-Frame-Options`, `Permissions-Policy`.

---

## الوثائق

- [INSTALL_AR.md](INSTALL_AR.md) — دليل التثبيت.
- [DATABASE_AR.md](DATABASE_AR.md) — بنية قاعدة البيانات.
- [API_AR.md](API_AR.md) — واجهة الـ API.
- [TESTING_AR.md](TESTING_AR.md) — الاختبارات.
- [README_PACKAGE_AR.md](README_PACKAGE_AR.md) — حزمة النشر الكاملة.
- [cms_platform_delivery_report.md](cms_platform_delivery_report.md) — تقرير منصة CMS.

---

## الترخيص

لم يُحدَّد ترخيص لهذا المشروع بعد. جميع الحقوق محفوظة للمالك.
