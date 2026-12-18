# النماذج الديناميكية: حقول المسافر + أنواع التأشيرات + قواعد الجواز

> كل ما في هذا الملف مستخرج من الكود المنفَّذ فعلياً:
> `includes/PassengerFieldService.php`، `includes/VisaTypeService.php`، `includes/PassportRuleService.php`،
> ومساراتها في `api/v1/index.php`. لا يوجد أي حقل أو مسار غير منفَّذ.

---

## 1. الفكرة العامة

- تعريفات الحقول **مركزية في الخادم** ويستهلكها الموقع وتطبيق Android عبر مسارات عامة (بلا مصادقة).
- الحقول **الأساسية** (`is_core = 1`) تعكس أعمدة جدول `passengers` مباشرة.
- الحقول **الديناميكية** (`is_core = 0`) تُخزَّن قيمها في جدول `passenger_field_values` (مفتاح `field_key` ← قيمة `value_text`).
- التحقق من صحة البيانات يجري **في الخادم دائماً** عبر `PassengerFieldService::validatePassenger()` و`PassportRuleService::validatePassport()`.

### الحقول الأساسية ومفاتيحها

| field_key | العمود في passengers | النوع |
| --- | --- | --- |
| `full_name_ar` | `full_name_ar` | text |
| `gender` | `gender` | select (male/female) |
| `nationality` | `nationality_country_id` | select |
| `phone_country_code` | `phone_country_code` | text |
| `phone` | `phone` | phone |
| `birth_date` | `birth_date` | date |
| `birth_place` | `birth_place` | text |
| `passport_number` | `passport_number` | passport_number |
| `passport_issue_date` | `passport_issue_date` | date |
| `passport_issue_place` | `passport_issue_place` | text |
| `visa_type` | `visa_type_id` | select |
| `visa_number` | `visa_number` | visa_number |
| `passport_image` | `passport_image_path` | image |

---

## 2. المسارات العامة (بلا مصادقة)

### 2.1 `GET settings/passenger-fields`

يرجّع تعريفات الحقول الفعّالة والمعروضة على القناة المطلوبة، بعد تطبيق شروط التبعية (الجنسية/نوع التأشيرة).

**المعاملات (Query):**

| المعامل | القيم | الافتراضي | الوصف |
| --- | --- | --- | --- |
| `channel` | `app` \| `site` | `app` | يحدّد عمود الإظهار (`show_on_app` أو `show_on_site`) |
| `nationality_code` (أو `nationality`) | ISO2 مثل `SA` | فارغ | لتصفية الحقول المرتبطة بجنسية |
| `visa_type_id` | رقم صحيح | `0` | لتصفية الحقول المرتبطة بنوع تأشيرة |

**مثال طلب:**

```http
GET /rihla-site/api/v1/settings/passenger-fields?channel=app&nationality_code=SA&visa_type_id=1
```

**مثال استجابة (200):**

```json
{
  "success": true,
  "message": "تم جلب حقول المسافرين.",
  "data": {
    "items": [
      {
        "id": 1,
        "field_key": "full_name_ar",
        "name_ar": "الاسم الكامل",
        "name_en": "Full name",
        "description_ar": "",
        "description_en": "",
        "field_type": "text",
        "is_active": 1,
        "is_required": 1,
        "min_length": null,
        "max_length": null,
        "min_value": null,
        "max_value": null,
        "input_pattern": "",
        "error_message_ar": "",
        "error_message_en": "",
        "default_value": "",
        "allowed_chars": "",
        "allowed_languages": "",
        "options_json": null,
        "show_on_site": 1,
        "show_on_app": 1,
        "depends_on_nationality": "",
        "depends_on_visa_type_id": null,
        "sort_order": 1,
        "options": [],
        "column": "full_name_ar"
      }
    ]
  }
}
```

> ملاحظة: `column` يُعاد فقط في المسار العام (يخبر العميل أي عمود أساسي يقابل هذا الحقل)، ويكون `null` للحقول الديناميكية.

### 2.2 `GET settings/visa-types`

```json
{
  "success": true,
  "message": "تم جلب أنواع التأشيرات.",
  "data": {
    "items": [
      { "id": 1, "code": "umrah", "name_ar": "تأشيرة عمرة", "name_en": "Umrah Visa", "requires_visa_number": 1, "is_resident": 0 }
    ]
  }
}
```

القيم الافتراضية المزروعة: `umrah`, `visit`, `work`, `resident` (الأخير `is_resident = 1` و`requires_visa_number = 0`).

### 2.3 `GET settings/passport-rules`

```json
{
  "success": true,
  "message": "تم جلب قواعد رقم الجواز.",
  "data": {
    "rules": {
      "general": {
        "is_enabled": 0,
        "min_length": 6,
        "max_length": 20,
        "allowed_chars": "latin,digits",
        "regex": "",
        "error_message_ar": "رقم الجواز غير صالح.",
        "error_message_en": "Invalid passport number."
      },
      "by_country": []
    }
  }
}
```

**منطق التحقق من الجواز في الخادم (`validatePassport`):**

1. إن وُجدت قاعدة مُفعّلة للجنسية (عبر رمز الدولة) تُستخدم.
2. وإلا تُستخدم القاعدة العامة إن كانت مُفعّلة.
3. إن لم توجد قاعدة مُطبَّقة → لا قيد (يُقبل الرقم).
4. يُتحقق من الطول (`min_length`/`max_length`) ثم الأحرف المسموحة (`allowed_chars` من: `latin,arabic,digits,dash,space`) ثم `regex` المخصّص.

---

## 3. مسارات الإدارة (تتطلب جلسة + CSRF + صلاحية)

كل المسارات التالية تحتاج جلسة مشرف + ترويسة `X-CSRF-Token`.

### 3.1 حقول المسافرين — `manage_passenger_fields`

| الوظيفة | Method | المسار |
| --- | --- | --- |
| عرض الحقول | GET | `admin/passenger-fields` |
| إضافة حقل | POST | `admin/passenger-fields` |
| إعادة الترتيب | POST | `admin/passenger-fields/reorder` |
| تبديل التفعيل | POST | `admin/passenger-fields/{id}/toggle` |
| تعديل | PUT | `admin/passenger-fields/{id}` |
| حذف | DELETE | `admin/passenger-fields/{id}` |

**جسم الإضافة/التعديل** (المطلوب: `field_key` و`name_ar`):

```json
{
  "field_key": "emergency_contact",
  "name_ar": "جهة الاتصال للطوارئ",
  "name_en": "Emergency contact",
  "field_type": "text",
  "is_active": 1,
  "is_required": 0,
  "min_length": null,
  "max_length": 40,
  "input_pattern": "",
  "error_message_ar": "",
  "default_value": "",
  "allowed_chars": "arabic,space,digits",
  "options": [],
  "show_on_site": 1,
  "show_on_app": 1,
  "depends_on_nationality": "",
  "depends_on_visa_type_id": null,
  "sort_order": 20
}
```

**أنواع الحقول المدعومة (`field_type`):**
`text, number, date, select, multiselect, passport_number, visa_number, phone, email, file, image`

**قواعد مهمة من الكود:**

- `field_key` يُطبَّع إلى أحرف صغيرة وأرقام و`_` فقط، ويجب أن يكون فريداً → تكراره يعيد **409 DUPLICATE_ENTRY**.
- لا يمكن تغيير `field_key` ولا `field_type` لحقل أساسي (`is_core = 1`).
- حذف حقل أساسي مرفوض (**422**)، يُعطَّل فقط.
- `reorder` يستقبل `{"order": {"<id>": <sort>}}`.

### 3.2 أنواع التأشيرات — `manage_visa_types`

| الوظيفة | Method | المسار |
| --- | --- | --- |
| عرض | GET | `admin/visa-types` (يدعم `?active_only=1`) |
| إضافة | POST | `admin/visa-types` |
| تبديل الحالة | POST | `admin/visa-types/{id}/toggle` |
| تعديل | PUT | `admin/visa-types/{id}` |

> **لا يوجد مسار DELETE لأنواع التأشيرات** (المتاح فقط التبديل/التعديل). محاولة `DELETE` تعيد **404 NOT_FOUND**.

**جسم الإضافة:**

```json
{
  "code": "transit",
  "name_ar": "تأشيرة عبور",
  "name_en": "Transit Visa",
  "requires_visa_number": 1,
  "is_resident": 0,
  "is_active": 1,
  "sort_order": 5
}
```

- `code` فريد → التكرار يعيد **409 DUPLICATE_ENTRY**.

### 3.3 قواعد الجواز — `manage_passport_rules`

| الوظيفة | Method | المسار |
| --- | --- | --- |
| عرض الكل + العامة | GET | `admin/passport-rules` |
| حفظ القاعدة العامة | PUT | `admin/passport-rules/general` |
| حفظ/تحديث قاعدة دولة | PUT | `admin/passport-rules/countries/{countryId}` |
| حذف قاعدة دولة | DELETE | `admin/passport-rules/countries/{countryId}` |

**جسم قاعدة عامة أو دولة:**

```json
{
  "is_enabled": 1,
  "min_length": 7,
  "max_length": 15,
  "allowed_chars": "latin,digits",
  "regex": "",
  "error_message_ar": "رقم الجواز غير صالح لهذه الجنسية.",
  "error_message_en": "Invalid passport number for this nationality."
}
```

- `min_length` يُقيَّد بين 1 و64، و`max_length` بين `min_length` و64.
- `regex` غير صالح → **422 VALIDATION_ERROR**.

---

## 4. علاقة النماذج بحفظ المسافر

عند حفظ مسافر (`POST me/passengers`) يستدعي الخادم `validatePassenger` التي:

1. تجلب التعريفات العامة لقناة `app`.
2. تتحقق من الإلزام (`is_required`) — و`visa_number` يصبح اختيارياً إذا كان نوع التأشيرة `requires_visa_number = 0`.
3. تتحقق من النوع/الطول/النمط/الأحرف المسموحة.
4. تطبّق قواعد الجواز حسب الجنسية (`PassportRuleService`).
5. تطبّع الأرقام (الجواز إلى أحرف كبيرة).

عند وجود أخطاء: **422 VALIDATION_ERROR** مع `details.fields` (مفتاح الحقل ← رسالة عربية جاهزة للعرض).

راجع [ANDROID_PASSENGER_PROFILES_API.md](./ANDROID_PASSENGER_PROFILES_API.md).
