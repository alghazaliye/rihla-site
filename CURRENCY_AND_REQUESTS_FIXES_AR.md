# توثيق إصلاحات العملات وطلبات الحجز

تاريخ التنفيذ: 2026-12-14
النطاق: الخادم المحلي `http://localhost:8081/rihla-site`

يغطي هذا المستند أربعة إصلاحات شملت منطق التحقق من طلبات الحجز، وإدارة العملات في
لوحة الإدارة، ورسائل الأخطاء والتنبيهات. جميع الإصلاحات اختُبرت سلوكياً على قاعدة
البيانات الفعلية.

---

## 1) التحقق من طلبات الحجز

**العرض:** عند محاولة إنشاء طلب جديد على حجز، تظهر رسالة
«يوجد طلب مماثل قيد المعالجة على هذا الحجز» رغم أن الطلب السابق تمت الموافقة عليه.

**السبب الجذري:** كان فحص وجود طلب مفتوح يشمل الحالة `approved`:

```sql
status IN ('new','under_review','approved')
```

لأن الطلب المقبول يبقى في الملف، فقد كان يحجب تقديم أي طلب جديد على الحجز نفسه بشكل دائم.

**الإصلاح:** قُصر المنع على الحالات غير المحسومة فقط.

- الملف: `includes/BookingRequestService.php` — الدالة `create()` (الأسطر 140‑149).

```php
// المنع مقصور على الطلبات التي لم يُبتّ فيها بعد (جديدة أو قيد الدراسة)،
// أما الطلبات المقبولة فلا تحجب تقديم طلب جديد على الحجز نفسه.
$open = $this->oneOn(
    $pdo,
    "SELECT id FROM booking_requests WHERE booking_id = :booking_id AND request_type = :type AND status IN ('new','under_review') LIMIT 1",
    ['booking_id' => $bookingId, 'type' => $type]
);
if ($open !== null) {
    Response::error('يوجد طلب مماثل قيد المعالجة على هذا الحجز.', 'REQUEST_EXISTS', 409);
}
```

**السلوك الناتج:** بعد الموافقة على طلب يمكن تقديم طلب جديد، ويُمنع فقط عند وجود طلب
حالته `new` أو `under_review`.

---

## 2) حذف العملات في لوحة الإدارة

**العرض:** تعذّر حذف العملات المكرّرة أو التجريبية مع رسالة عامة غير مفهومة.

**السببان الجذريان:**

1. كان الحذف يُرفض عند وجود أي سعر صرف مرتبط، مع أن أسعار الصرف بيانات مشتقة لا تستدعي الحجب.
2. خلل في PDO: إعادة استخدام نفس المعامل المُسمّى `:id` مرتين داخل العبارة الواحدة
   يُنتج `SQLSTATE[HY093] Invalid parameter number`، وهو المصدر الفعلي لرسالة
   «حدث خطأ غير متوقع في الخادم» عند الحذف.

**الإصلاح:** أُعيدت كتابة فرع `currencies` في `deleteReference`، وأُضيفت دالة مساعدة
`currencyUsage()`.

- الملف: `includes/AdminService.php` — الدالة `deleteReference()` (الأسطر 1864‑1881).

```php
if ($type === 'currencies') {
    $currency = $this->one($pdo, 'SELECT id, code, is_default FROM currencies WHERE id = :id', ['id' => $id]);
    if ($currency === null) {
        Response::error('العملة غير موجودة.', 'NOT_FOUND', 404);
    }
    if ((int) $currency['is_default'] === 1) {
        Response::error('لا يمكن حذف العملة الافتراضية. عيّن عملة أخرى افتراضية أولًا ثم أعد المحاولة.', 'DEFAULT_CURRENCY_REQUIRED', 409);
    }
    $blocking = $this->currencyUsage($pdo, $id);
    if ($blocking !== []) {
        Response::error('لا يمكن حذف العملة «' . $currency['code'] . '» لارتباطها بسجلات تشغيلية: ' . implode('، ', $blocking) . '. أوقف العملة بدلًا من حذفها.', 'DEPENDENCY_EXISTS', 409);
    }
    // أسعار الصرف بيانات مشتقة تُحذف تلقائيًا مع العملة.
    $pdo->prepare('DELETE FROM exchange_rates WHERE base_currency_id = :base_id OR quote_currency_id = :quote_id')->execute(['base_id' => $id, 'quote_id' => $id]);
    $pdo->prepare('DELETE FROM currencies WHERE id = :id')->execute(['id' => $id]);
    $this->audit->log((int) $actor['id'], null, 'reference_deleted', $type, $id, null, ['code' => $currency['code']]);
    return ['id' => $id, 'type' => $type, 'deleted' => true];
}
```

- الدالة المساعدة الجديدة `currencyUsage()` (الأسطر 1894‑1951) تفحص 17 جدولاً مرتبطاً
  بالعملة عبر مفاتيح أجنبية، وتُعيد أسماء الكيانات المُستخدِمة (مثل: الحجوزات، التذاكر،
  المدفوعات) لعرضها في رسالة الحجب. تُستخدم `try/catch (\PDOException)` لتفادي الفشل
  إذا لم يوجد أحد الجداول.

**السلوك الناتج:**

| الحالة | النتيجة |
|---|---|
| عملة غير مستخدمة | تُحذف بنجاح |
| عملة لها سعر صرف مرتبط | تُحذف بنجاح، ويُحذف سعر الصرف تلقائياً |
| العملة الافتراضية | مرفوضة برسالة `DEFAULT_CURRENCY_REQUIRED` |
| عملة مستخدمة تشغيلياً | مرفوضة برسالة تُسمّي الكيانات المُعطِّلة |

---

## 3) منع تكرار العملات

**السبب الجذري:** لم يكن هناك أي فحص مسبق للتكرار في `createReference`، والاعتماد كان
على قيد `UNIQUE` في قاعدة البيانات فقط، فيُترجم الاستثناء إلى رسالة عامة.

**الإصلاح:** تحقق صارم من صيغة الرمز ومن عدم وجوده مسبقاً.

- الملف: `includes/AdminService.php` — الدالة `createReference()` (الأسطر 1722‑1730).

```php
if ($cleanType === 'currencies') {
    $code = (string) ($config['values']['code'] ?? '');
    if (!preg_match('/^[A-Z]{3}$/', $code)) {
        Response::error('رمز العملة يجب أن يتكوّن من 3 أحرف لاتينية فقط، مثل USD أو SAR.', 'VALIDATION_ERROR', 422);
    }
    if ($this->one($pdo, 'SELECT id FROM currencies WHERE code = :code LIMIT 1', ['code' => $code]) !== null) {
        Response::error('رمز العملة «' . $code . '» مسجّل مسبقًا. اختر رمزًا مختلفًا بدلًا من إضافة عملة مكررة.', 'DUPLICATE_CURRENCY', 409);
    }
}
```

**السلوك الناتج:**

- إضافة رمز مكرر ← `DUPLICATE_CURRENCY` برسالة واضحة.
- رمز بصيغة خاطئة ← `VALIDATION_ERROR` مع توضيح الصيغة الصحيحة.

---

## 4) تحسين معالجة الأخطاء والتنبيهات

**السبب الجذري:** كان `set_exception_handler` يحوّل كل الاستثناءات إلى رسالة عامة
واحدة: «حدث خطأ غير متوقع في الخادم».

**الإصلاح:**

- الملف: `api/v1/index.php` (الأسطر 10‑37) — صار المعالج يميّز نوع الاستثناء:
  `PDOException` (تكرار / مفتاح أجنبي / انتهاك قيود) و`JsonException` وأخطاء أخرى،
  ويُرفق `details.hint` بتوجيه عملي، ويعرض نص الاستثناء في بيئة `local`.

- الملف: `assets/js/app.js` (الأسطر 127‑134) — صار `api()` يدمج التوجيه `details.hint`
  في رسالة الخطأ ويُخزّن `error.code` و`error.details`.

**رموز الأخطاء الجديدة:** `DUPLICATE_ENTRY`، `DEPENDENCY_EXISTS`،
`DATA_INTEGRITY_VIOLATION`، `DATABASE_ERROR`، `INVALID_JSON`، `INTERNAL_SERVER_ERROR`،
إضافة إلى `DUPLICATE_CURRENCY` و`DEFAULT_CURRENCY_REQUIRED`.

---

## نتائج الاختبار

اختبارات سلوكية على قاعدة البيانات الفعلية (ثم نُظّفت بيانات الاختبار):

**طلبات الحجز (حجز #74):**

```
create#1                        => status=new OK
approve                         => status=approved
create#3 بعد الموافقة            => SUCCESS  (الإصلاح يعمل)
create#4 مع وجود طلب new         => REQUEST_EXISTS (المنع الصحيح باقٍ)
```

**العملات:**

```
حذف عملة غير مستخدمة (ZZZ)       => DELETED_OK
حذف عملة لها سعر صرف (QWE)       => DELETED_OK + حذف السعر تلقائياً
حذف العملة الافتراضية (YER)      => DEFAULT_CURRENCY_REQUIRED
حذف عملة مستخدمة (SER)           => DEPENDENCY_EXISTS (تسمية الكيانات)
إضافة رمز مكرر (SAR)             => DUPLICATE_CURRENCY
رمز بصيغة خاطئة (us)             => VALIDATION_ERROR
```

**فحوص الصياغة:**

```
php -l includes/AdminService.php          => No syntax errors
php -l includes/BookingRequestService.php => No syntax errors
php -l api/v1/index.php                   => No syntax errors
node --check assets/js/app.js             => OK
```

**استجابة الصفحات:** `admin/currencies.php` و`agent/bookings` و`api/v1/` تُرجع `200`.

---

## الملفات المعدّلة

| الملف | التغيير |
|---|---|
| `includes/BookingRequestService.php` | تقييد منع الطلبات المماثلة بالحالات غير المحسومة |
| `includes/AdminService.php` | تحقق صارم من رمز/تكرار العملة + إعادة كتابة حذف العملة + `currencyUsage()` + إصلاح خلل إعادة استخدام معامل PDO |
| `api/v1/index.php` | ترجمة الأخطاء إلى رسائل دقيقة وتفصيلية |
| `assets/js/app.js` | عرض `details.hint` وتخزين رمز الخطأ |

---

## ملاحظات تشغيلية

- العملات الحالية: `YER` (افتراضية)، `TST`، `SER`، `SAR`.
  - `TST` مرتبطة بمحفظة وكيل ← يُمنع حذفها حتى إزالة الارتباط.
  - `SER` مرتبطة بحجوزات/تذاكر/مدفوعات ← يُمنع حذفها؛ يُنصح بإيقافها.
  - `SAR` غير مستخدمة ← يمكن حذفها الآن بنجاح.
- بدلاً من حذف عملة مستخدمة، يمكن **إيقافها** (تحديث الحالة) للحفاظ على سلامة السجلات المالية.
