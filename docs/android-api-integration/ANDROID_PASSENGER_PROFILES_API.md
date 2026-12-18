# المسافرون المحفوظون والوثائق (Passenger Profiles)

> مستخرج من `includes/SavedPassengerService.php`، `includes/SecureDocumentService.php`، ودالتَي `Auth::customerProfile`/`updateCustomerProfile`، ومساراتها في `api/v1/index.php`.

---

## 1. ضوابط الخصوصية (أساسية)

- **الملكية من جلسة الخادم فقط**: لا يُوثق بأي `customer_id` يرسله التطبيق. كل الاستعلامات مقيّدة بـ `customer_id` المستخرج من جلسة العميل (`$actor['customer_id']`).
- **تقنيع رقم الجواز**: الاستجابات تُعيد `passport_number_masked` (مثل `AB••••••YZ`) و**لا تُعيد** `passport_number` الكامل.
- **صورة الجواز**: تُعاد فقط كإشارة `has_passport_image`؛ مسار الصورة (`passport_image_path`) يُحذف من الاستجابة إن لم توجد صورة.
- **الحذف ناعم**: `is_saved = 0`, `is_active = 0` للحفاظ على سجلات الحجوزات التاريخية.
- هذه الميزة **للعملاء المسجّلين فقط** (`customer_id` مطلوب) وإلا **403 FORBIDDEN**.

---

## 2. مسارات المسافرين

| الوظيفة | Method | المسار | الحماية |
| --- | --- | --- | --- |
| عرض المسافرين المحفوظين | GET | `me/passengers` | مصادقة (Bearer أو جلسة) |
| إضافة مسافر | POST | `me/passengers` | CSRF أو Bearer |
| عرض مسافر | GET | `me/passengers/{id}` | مصادقة |
| تعديل مسافر | PUT | `me/passengers/{id}` | CSRF أو Bearer |
| حذف مسافر (ناعم) | DELETE | `me/passengers/{id}` | CSRF أو Bearer |

القائمة تعيد فقط المسافرين بـ `is_active = 1 AND is_saved = 1`.

### 2.1 `GET me/passengers`

```json
{
  "success": true,
  "message": "تم جلب المسافرين المحفوظين.",
  "data": {
    "items": [
      {
        "id": 5,
        "full_name_ar": "أحمد محمد",
        "gender": "male",
        "nationality_country_id": 1,
        "nationality_name": "السعودية",
        "nationality_code": "SA",
        "phone_country_code": "966",
        "phone": "500000000",
        "birth_date": "1990-01-01",
        "birth_place": "الرياض",
        "passport_issue_date": "2020-05-01",
        "passport_issue_place": "الرياض",
        "visa_type_id": 1,
        "visa_type_name": "تأشيرة عمرة",
        "visa_number": "12345678",
        "is_saved": 1,
        "saved_at": "2026-12-16 10:00:00",
        "updated_at": "2026-12-16 10:00:00",
        "passport_number_masked": "AB••••••YZ",
        "has_passport_image": true
      }
    ]
  }
}
```

### 2.2 `POST me/passengers`

**جسم الطلب** (مفتاح `consent_save` اختياري، افتراضه `true`):

```json
{
  "full_name_ar": "أحمد محمد",
  "gender": "male",
  "nationality": "SA",
  "nationality_country_id": 1,
  "phone_country_code": "966",
  "phone": "500000000",
  "birth_date": "1990-01-01",
  "birth_place": "الرياض",
  "passport_number": "AB123456YZ",
  "passport_issue_date": "2020-05-01",
  "passport_issue_place": "الرياض",
  "visa_type_id": 1,
  "visa_number": "12345678",
  "passport_image": "",
  "consent_save": true
}
```

**استجابة (201):**

```json
{
  "success": true,
  "message": "تم حفظ المسافر.",
  "data": {
    "passenger": { "id": 6, "…": "…", "passport_number_masked": "AB••••••YZ" }
  }
}
```

**الأخطاء:**

- حقول ناقصة/غير صالحة → **422 VALIDATION_ERROR** مع `details.fields` (رسائل عربية جاهزة).
- `gender` يجب أن يكون `male` أو `female`.
- التحقق من رقم الجواز يطبّق `PassportRuleService`.

### 2.3 `PUT me/passengers/{id}`

نفس جسم `POST`. إن لم يكن المسافر مملوكاً للعميل → **404 NOT_FOUND** (لا يكشف وجوده).

**استجابة (200):**

```json
{ "success": true, "message": "تم تعديل بيانات المسافر.", "data": { "passenger": { "…": "…" } } }
```

### 2.4 `DELETE me/passengers/{id}`

```json
{ "success": true, "message": "تم حذف المسافر المحفوظ." }
```

حذف ناعم: `is_saved = 0, is_active = 0`.

---

## 3. رفع صورة الجواز

### `POST documents/passport` (multipart/form-data)

| الحقل | النوع | الوصف |
| --- | --- | --- |
| `file` | file | صورة/PDF (إلزامي) |
| `passenger_id` | int | اختياري — يربط الوثيقة بمسافر |
| `booking_id` | int | اختياري — يربط بحجز |

**قيود الأمان (من `SecureDocumentService`):**

- الحجم: بين 1 بايت و**5 ميجابايت**.
- الأنواع المسموحة: `image/jpeg`, `image/png`, `image/webp`, `application/pdf`.
- التحقق الفعلي من نوع MIME عبر `finfo`، والتحقق من أن الصورة صورة حقيقية عبر `getimagesize`.
- الاسم عشوائي: `doc_<hex>.<ext>`، ويُخزَّن في `uploads/documents/` بصلاحيات `0640` (غير قابل للتنفيذ المباشر).
- عند ربطه بمسافر، يُحدَّث `passengers.passport_image_path` **فقط إذا كان المسافر مملوكاً للعميل**.

**استجابة (201):**

```json
{
  "success": true,
  "message": "تم رفع صورة الجواز بأمان.",
  "data": {
    "document": {
      "path": "uploads/documents/doc_3f9a…c1.jpg",
      "mime_type": "image/jpeg",
      "size": 184320
    }
  }
}
```

**الأخطاء:** حجم خارج الحد أو نوع غير مدعوم → **422 VALIDATION_ERROR**.

> لا تُسجَّل بيانات الجواز في سجلات الأخطاء. يُسجَّل في التدقيق `passport_document_uploaded` مع `mime_type/size` فقط.

---

## 4. بياناتي (ملف المسافر الفردي)

| الوظيفة | Method | المسار | الحماية |
| --- | --- | --- | --- |
| عرض | GET | `auth/me/customer-profile` | مصادقة |
| حفظ | PUT | `auth/me/customer-profile` | CSRF |

هذا مسار مختلف عن `me/passengers`: يحفظ ملفاً فردياً واحداً يظهر مباشرة في الحجز (جدول `passengers`).

**جسم الحفظ:**

```json
{
  "full_name_ar": "أحمد محمد",
  "gender": "male",
  "phone_country_code": "966",
  "phone": "500000000",
  "passport_number": "AB123456YZ",
  "birth_date": "1990-01-01",
  "birth_place": "الرياض",
  "passport_issue_date": "2020-05-01",
  "passport_issue_place": "الرياض"
}
```

- جميع الحقول إلزامية، وإلا **422 VALIDATION_ERROR**.

---

## 5. الأثر على قاعدة البيانات

| العملية | الجدول | الأثر |
| --- | --- | --- |
| `me/passengers` (GET) | `passengers` + `countries` + `visa_types` | قراءة فقط |
| `me/passengers` (POST) | `passengers`, `passenger_field_values` | INSERT + سجل `saved_passenger_created` |
| `me/passengers/{id}` (PUT) | `passengers`, `passenger_field_values` | UPDATE + سجل `saved_passenger_updated` |
| `me/passengers/{id}` (DELETE) | `passengers` | UPDATE ناعم + سجل `saved_passenger_deleted` |
| `documents/passport` | `passengers`, الملفات | INSERT/UPDATE للمسار + سجل `passport_document_uploaded` |
| `auth/me/customer-profile` (PUT) | `passengers` | INSERT/UPDATE + سجل `customer_profile_updated` |
