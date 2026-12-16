# المنطقة الزمنية (Timezone)

> مستخرج من `includes/TimezoneService.php` ومسارات `timezones` و`me/timezone` في `api/v1/index.php`.

---

## 1. المبدأ

- تُخزَّن كل الأوقات في قاعدة البيانات بتوقيت **UTC موحّد**.
- يُعرض للمستخدم وفق منطقته الزمنية المحفوظة في حسابه.
- المنطقة الافتراضية عند عدم التحديد: `Asia/Riyadh`.
- وقت المغادرة/الوصول يُعرض بمنطقة محطة الانطلاق/الوصول عند توفرها ولا يُحوَّل بطريقة تغيّر التوقيت التشغيلي للرحلة.

---

## 2. `GET timezones` (عام — بلا مصادقة)

يعيد قائمة المناطق الزمنية المدعومة من `DateTimeZone::listIdentifiers()` مع فارق التوقيت الحالي.

```json
{
  "success": true,
  "message": "تم جلب المناطق الزمنية.",
  "data": {
    "items": [
      { "id": "Africa/Abidjan", "name": "Africa Abidjan", "offset_now": "+00:00" },
      { "id": "Asia/Riyadh", "name": "Asia Riyadh", "offset_now": "+03:00" },
      { "id": "Asia/Shanghai", "name": "Asia Shanghai", "offset_now": "+08:00" }
    ]
  }
}
```

- `name` = المعرّف مع استبدال `_` بمسافة.
- `offset_now` = الفارق الحالي بصيغة `P` (مثل `+03:00`).

> القائمة كبيرة (كل معرّفات IANA). على التطبيق تخزينها محلياً وتحديث `offset_now` فقط عند الحاجة.

---

## 3. `GET me/timezone` (يتطلب مصادقة)

يعيد منطقة المستخدم الحالية.

```json
{
  "success": true,
  "message": "تم جلب المنطقة الزمنية.",
  "data": {
    "timezone": "Asia/Riyadh",
    "source": "account",
    "utc_now": "2026-12-16T02:00:00+00:00"
  }
}
```

- إذا لم تُحفظ منطقة للحساب، يُعاد الافتراضي `Asia/Riyadh` مع `source = "account"`.

---

## 4. `PUT me/timezone` (CSRF أو Bearer)

**جسم الطلب:**

```json
{ "timezone": "Asia/Shanghai" }
```

**استجابة (200):** نفس بنية `GET me/timezone` بعد الحفظ.

**الأخطاء:**
- منطقة غير صالحة (لا يقبلها `DateTimeZone`) → **422 VALIDATION_ERROR** مع `details.timezone`.
- مستخدم غير مسجّل → **401 UNAUTHORIZED**.

---

## 5. العرض المحلي للأوقات (تمييز أنواع الأوقات)

عند عرض أي وقت مخزّن (UTC) للمستخدم يجب تحويله للمنطقة المحلية. الأنواع المميّزة في المنصة:

| النوع | المنطقة المستخدمة |
| --- | --- |
| وقت الحجز | منطقة العميل |
| وقت الدخول/النشاط | منطقة العميل |
| وقت المغادرة/الوصول | منطقة محطة الانطلاق/الوصول (عند توفرها) |
| الوقت الحالي للخادم | يُعاد صراحةً بـ UTC في `app/status.server_time_utc` و`me/timezone.utc_now` |

- دالة الخادم `TimezoneService::format($utc, $timezone)` تعيد `{utc, local, timezone}` ولا تُحوّل التوقيت التشغيلي للرحلة.

---

## 6. الأثر على قاعدة البيانات

| المسار | الجدول | الأثر |
| --- | --- | --- |
| `timezones` (GET) | — | لا يمس قاعدة البيانات (توليد من PHP) |
| `me/timezone` (GET) | `users` | قراءة عمود `timezone` |
| `me/timezone` (PUT) | `users` | UPDATE `timezone` + سجل `timezone_updated` |
