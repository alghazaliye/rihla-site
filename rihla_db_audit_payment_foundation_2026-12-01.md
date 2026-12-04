# تقرير فحص وإصلاح قاعدة البيانات — تأسيس الدفع السعودي
**المشروع:** rihla-site · **التاريخ:** 2026-12-01 · **البيئة:** XAMPP محلي (Apache:8081، MariaDB:3307)

## 1. نطاق الفحص
فحص شامل لمجلد `database/` وقاعدة البيانات الحيّة `rihla` (الخادم المحلي) للكشف عن:
أخطاء بناء الجداول، استعلامات SQL غير صحيحة، مشاكل الاتصال، أخطاء التعامل مع البيانات، وانتهاكات سلامة البيانات.

## 2. المشكلة الجذرية المكتشفة
**ملف الهجرة `database/saudi_payment_foundation_migration.sql` لم يُطبَّق — لا كلياً ولا جزئياً — على قاعدة `rihla`.**
ملف الـdump الأصلي القادم من الاستضافة (`epiz_31987070_rihla1.sql`) يحتوي بالفعل على أعمدة الضريبة في `bookings`
لكنه **لا يحتوي** على أسس الدفع الإلكتروني، ولم يُستكمل بعد الاستيراد.

### الانحراف الفعلي المُثبت (قبل الإصلاح)
| العنصر | الحالة قبل الإصلاح |
|---|---|
| الجداول الستة: `payment_gateway_settings`, `payment_attempts`, `payment_webhook_events`, `tax_settings`, `invoices`, `invoice_lines` | **غير موجودة (0 صفوف في information_schema)** |
| `payments` (11 عموداً: `internal_state`, `gateway_provider`, `provider_payment_id`, `updated_at`, ...) | **مفقودة** |
| `refunds` (8 أعمدة: `status`, `provider_refund_id`, `refunded_at`, ...) | **مفقودة** |
| إجمالي الجداول | 64 (كلها InnoDB، utf8mb4_unicode_ci، 125 مفتاحاً أجنبياً) |
| باقي الهجرات (`company_agent_locations`, `media`, `subroute_schedule`, ...) | مطبَّقة بالكامل ✔ |

**الأثر الوظيفي:** كسر وظائف `includes/PaymentService.php` و`includes/InvoiceService.php` و`BookingService.php`
(دفع، فواتير، محاولات دفع، webhooks، ضريبة القيمة المضافة).

## 3. الإصلاح المُنفَّذ
تطبيق ملف الهجرة **كإضافة فقط (additive)** — لا حذف ولا إعادة كتابة لأي بيانات قائمة.
الملف مصمَّم ليكون **قابلاً لإعادة التشغيل** (`CREATE TABLE IF NOT EXISTS` و`ADD COLUMN IF NOT EXISTS`).

**الخطوات:**
1. أخذ نسخة احتياطية كاملة قبل التغيير: `database/backup_before_payment_foundation_20261201_220352.sql` (244 KB).
2. تنفيذ `saudi_payment_foundation_migration.sql` — 13 عبارة، نجحت 13/13 دون أي خطأ.

**التغييرات:**
- إنشاء 6 جداول جديدة بمفاتيحها الأجنبية.
- إضافة 3 أعمدة إلى `bookings` (كانت موجودة — `IF NOT EXISTS` تجاهلها بلا خطأ).
- إضافة 11 عموداً إلى `payments` و8 أعمدة إلى `refunds`.
- إدراج بيانات تأسيسية idempotent: عملة `SAR`، صف `tax_settings` (id=1)، صف بوابة `moyasar/sandbox` **معطّلة** (لا مفاتيح حيّة).

## 4. التحقق بعد الإصلاح
| الفحص | النتيجة |
|---|---|
| إجمالي الجداول | **70** (كلها `InnoDB`، ترميز واحد موحّد) |
| أعمدة `payments`/`refunds` الجديدة | موجودة وقابلة للاستعلام (القيم الافتراضية مطبَّقة) |
| المفاتيح الأجنبية | **134** (125 + 9 جديدة) |
| أيتام المفاتيح الأجنبية عبر 134 مفتاحاً | **0** (لا انتهاكات سلامة) |
| صفوف البيانات القائمة | سليمة: users=11، bookings=15، payments=12 |
| اختبار وظيفي (INSERT/SELECT/UPDATE + قيد UNIQUE) داخل معاملة ثم تراجع | **8/8 ناجح**، ولا صفوف اختبارية متبقية |
| فحص صحة التطبيق `api/v1?route=health` | **HTTP 200** |

## 5. خطة التراجع (Rollback)
التغيير إضافي بحت؛ التراجع بالترتيب العكسي:
```sql
DROP TABLE IF EXISTS invoice_lines, invoices, payment_webhook_events, payment_attempts, payment_gateway_settings, tax_settings;
ALTER TABLE refunds DROP COLUMN status, DROP COLUMN provider_refund_id, DROP COLUMN provider_payment_id,
  DROP COLUMN idempotency_key, DROP COLUMN gateway_fee_amount, DROP COLUMN net_refund_amount,
  DROP COLUMN failure_reason, DROP COLUMN refunded_at;
ALTER TABLE payments DROP COLUMN internal_state, DROP COLUMN gateway_provider, DROP COLUMN gateway_environment,
  DROP COLUMN provider_payment_id, DROP COLUMN provider_invoice_id, DROP COLUMN provider_status,
  DROP COLUMN provider_fee_amount, DROP COLUMN provider_net_amount, DROP COLUMN provider_currency_code,
  DROP COLUMN metadata_json, DROP COLUMN updated_at;
```
أو الاستعادة الكاملة من النسخة الاحتياطية أعلاه.

## 6. الإصلاحات المكتملة والتوصيات

**أُنجز:**
1. ✅ تحديث `INSTALL_AR.md` و`docs/INSTALL_AR.md` لإلزام تطبيق ملفات الترحيل صراحةً، مع تمييز `saudi_payment_foundation_migration.sql` كخطوة إلزامية لميزات الدفع/الفوترة/الضريبة — لتفادي تكرار الانحراف.

**ملاحظة معمارية:** فجوة الجداول في `schema.sql` (مثل `languages` و`site_settings` و`invoices`) **مقصودة بالتصميم**؛ فآلية التركيب المعتمدة هي: `schema.sql` ثم `seed.sql` ثم تطبيق ملفات `*_migration.sql`. لذلك لا يُعدّ تعديل `schema.sql` إلزامًا، وموضع الإصلاح الصحيح هو دليل التركيب (تم).

**توصيات متبقية:**
- تشغيل `saudi_payment_foundation_migration.sql` على بيئة الاستضافة بعد مراجعة المدير (لا يُدرج أي مفتاح حيّ، والبوابة تبقى معطّلة افتراضيًا).
- اعتماد مدقّق ترحيلات (migration tracker) في المستقبل للتحقق الآلي من التطبيق بدل التوثيق اليدوي.

## 7. سجل التغييرات (Changelog) — قابل للتتبع

| التاريخ | الإجراء | التفاصيل | النتيجة المتوقعة |
|---|---|---|---|
| 2026-12-01 | نسخة احتياطية قبل التعديل | `database/backup_before_payment_foundation_20261201_220352.sql` (244 KB) | نقطة استعادة كاملة |
| 2026-12-01 | تطبيق `saudi_payment_foundation_migration.sql` | 13/13 عبارة: إنشاء 6 جداول + 19 عموداً (`payments`×11، `refunds`×8) + عملة SAR + `tax_settings` + بوابة `moyasar/sandbox` معطّلة | تفعيل ميزات الدفع/الفوترة/الضريبة |
| 2026-12-01 | تحديث `INSTALL_AR.md` و`docs/INSTALL_AR.md` | خطوة إلزامية لتطبيق ملفات الترحيل، مع تمييز ترحيل أساس الدفع | منع تكرار الانحراف |
| 2026-12-02 | نسخة احتياطية كاملة بعد الإصلاح | `database/backup_full_20261202_pre_audit.sql` (259 KB، تشمل `--routines --events --triggers --hex-blob`) | نقطة استعادة موثّقة للسجل |
| 2026-12-02 | جرد شامل للكائنات | 70 جدولاً · 243 فهرساً · 51 قيد UNIQUE · 134 FK · 70 PK · 0 مشغلات · 0 إجراءات · 0 أحداث · 0 عروض | تأكيد عدم وجود كائنات ناقصة يعتمد عليها النظام |
| 2026-12-02 | تحقق توافق الكود مع المخطط | استخراج أسماء الجداول من استعلامات PHP ومطابقتها بالحيّة | لا جدول يستدعيه الكود وغير موجود |
| 2026-12-02 | اختبارات تحقق شاملة | **19/19 ناجح**: بنية + فهارس الجداول الجديدة + سلامة (0 أيتام) + اختبار وظيفي داخل معاملة ثم تراجع | عمل وظائف قاعدة البيانات دون أخطاء أو فقدان سجلات |

**ملاحظة:** لا يحتوي النظام على مشغلات (Triggers) أو إجراءات مخزنة (Stored Procedures) أو أحداث (Events) أو عروض (Views) — لا في القاعدة ولا في الكود، فلا حاجة لإضافتها. النسخ الاحتياطية في مجلد `database/` ولا يجب رفعها إلى مستودع عام (تحتوي بيانات).
