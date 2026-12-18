# تكامل مزوّد Ertiqa Soft (WhatsApp وSMS) داخل نظام OTP — منصة رِحلة

يوثّق هذا الملف التكامل الفعلي مع مزوّد الخدمة **Ertiqa Soft** لإرسال رسائل التحقق (OTP) عبر
WhatsApp وSMS، داخل نظام OTP الحالي للمشروع دون إنشاء نظام جديد أو تكرار الجداول الموجودة.

- عنوان API الأساسي المعتمد: `https://wsm.ertiqasoft.net/api/`
- صفحة الإدارة: `admin/otp_settings.php` → تبويب «تكامل مزوّد Ertiqa Soft».
- كل الطلبات تُنفَّذ من PHP على الخادم؛ لا تُعرَض كلمة المرور أو الـ Token في المتصفح.

بيانات الشركة المزوّدة (كما وردت في الوثائق الرسمية):

- الاسم: **ALERTIQA SOFT — الارتقاء سوفت للأنظمة والبرمجيات**
- الاسم الإنجليزي: **Ertiqa soft for systems & software**
- العنوان: صنعاء — شارع النصر
- أرقام التواصل: `779606095` / `779606096`

---

## 1. نظرة عامة على البنية

يستخدم التكامل نمط **Provider Adapter** مستقلًا لكل مزوّد، ويتكامل مع نظام OTP الموجود
(`otp_providers` / `otp_provider_logs` / `otp_challenges`) دون المساس بنظام الحجوزات.

| الطبقة | الملف | الدور |
| --- | --- | --- |
| محوّل المزود | `includes/ErtiqaSoftClient.php` | تنفيذ نداءات HTTP لروابط Ertiqa Soft وتفسير الاستجابات |
| خدمة OTP | `includes/OtpService.php` | إعدادات المزود، المصادقة، جلسة واتساب، الإرسال، السجل، الربط بتدفق OTP |
| مسارات API | `api/v1/index.php` | مسارات `admin/otp-ertiqasoft/*` و`admin/otp-provider-logs` |
| واجهة الإدارة | `assets/js/admin-otp-settings.js` | لوحة تبويبات Ertiqa Soft وربط الأزرار والنماذج |
| المخطط | `database/schema.sql` + `OtpService::ensureSchema()` | جدولا `otp_providers` و`otp_provider_logs` وأعمدة `ertiqasoft_*` |
| الاختبارات | `tests/ertiqasoft_simulation_test.php` | 16 حالة محاكاة + حالة خطأ اتصال، دون إرسال رسائل حقيقية |

---

## 2. روابط API المعتمدة (كما وردت في وثائق المزود، دون تغيير)

| العملية | Method | الرابط | الحقول |
| --- | --- | --- | --- |
| تسجيل الدخول | POST | `login` | `UserName`, `Password` |
| تعيين كلمة مرور | POST | `resetPassword` | `NewPassword`, `ConfirmNewPassword` (Header: `token`) |
| تأكيد رمز التحقق | POST | `authenticator` | `ActivationCode` (Header: `token`) |
| حالة الربط وQR | GET | `getQrCode` | `IsLinked`, `QR` (Header: `token`) |
| مجموعات واتساب | GET | `getGroups` | `GroupName`, `ID` (Header: `token`) |
| حذف الجلسة | POST | `deleteSession` | `Id` = instanceId (Long) (Header: `token`) |
| إرسال واتساب | POST | `sendWhatsAppMsg` | `Id` (Long), `Dest` (String[]), `DestType` (Byte), `Text` (String) — أو `Image`/`Document` (byte[]) (Header: `token`) |
| إرسال SMS | POST | `sendSMSMsg` | `Id` (Long), `Numbers` (String[]), `Text` (String) (Header: `token`) |

أنواع الحقول أعلاه مأخوذة حرفيًا من وثائق المزوّد الرسمية (`API WhatsApp.pdf` و`API SMS Messages.pdf`).
ملاحظة `Dest` (واتساب): «رقم هاتف أو معرّف مجموعة»، ويمكن تمرير أكثر من وجهة في المصفوفة نفسها
(إرسال إلى عدة جهات بطلب واحد). جميع الطلبات **ما عدا `login`** تتطلب إرسال الـ `token` في الـ Header.

### 2.1 تحليل استجابة المصادقة (`login`)

- `Type=2` → مصادقة ناجحة، يُحفظ الـ Token مشفّرًا وحالة المصادقة تصبح `authenticated`.
- `Type=3` → الحالة `pending_password` وتُعرض خطوة تعيين كلمة مرور جديدة.
- `Type=4` → الحالة `pending_verification` ويُعرض نموذج إدخال رمز التحقق.
- **لا تُعتبر Type=3 أو Type=4 نجاحًا نهائيًا للمصادقة.**

### 2.2 أكواد الاستجابة الرسمية لكل رابط

| الرابط | النجاح | الأخطاء الرسمية |
| --- | --- | --- |
| `login` | `200` `{Token, Message, Type}` | `400` `{"error":"Incorrect username or password."}` |
| `resetPassword` | `200` `{Status:true, Message}` | `404` `API key is missing.` — `400` `Not found user.` / `The new password cannot be empty.` / `The new password does not match the confirmed password.` — `401` `Invalid token.` |
| `authenticator` | `200` `{Status:true, Message:"Done!"}` | `400` `{"error":"Invalid code."}` |
| `getQrCode` | `200` `{IsLinked, QR}` | يعتمد على صلاحية الـ Token |
| `getGroups` | `200` + قائمة `{ID, GroupName}` | يعتمد على صلاحية الـ Token |
| `sendWhatsAppMsg` | `200` `{Status:true, Message:"Done!"}` | `400` — لم يتم العثور على مستلمين / رسالة مكرّرة / لم يتم العثور على جهاز / لم يتم العثور على باقة / انتهاء الاشتراك |
| `sendSMSMsg` | `200` `{Status:true, Message:"Done!"}` | `400` `{"error":"رصيدك منتهى!"}` أو `{"error":"Duplicate message."}` |
| `deleteSession` | `200` | `400` خطأ في حذف الجلسة |

- الأخطاء تُعاد بصيغة `{"error":"..."}`، وقرأها المحوّل في `interpret()` ويُظهر نصّها كما هو.
- **ملف SMS يضم 4 طرق فقط** (`login` / `resetPassword` / `authenticator` / `sendSMSMsg`)، بينما ملف
  WhatsApp يضم 7 طرق. روابط `getQrCode` / `getGroups` / `deleteSession` **خاصة بواتساب فقط** ولا توجد في SMS.

عند أخطاء `sendWhatsAppMsg`/`sendSMSMsg` يُترجم المحوّل الرسالة الإنجليزية إلى صياغة عربية واضحة
(تكرار، عدم وجود مستلمين، جهاز، باقة، انتهاء اشتراك، رصيد غير كافٍ) دون إعادة إرسال تلقائية.

### 2.3 إرسال الوسائط (صورة/مستند) عبر `sendWhatsAppMsg`

يدعم الرابط ثلاث حالات: نص `Text`، أو صورة `Image`، أو مستند `Document` (كلٌّ منهما بنوع **byte[]**).
تكشف `includes/ErtiqaSoftClient.php` الدوال التالية:

| الدالة | الحقل المُرسل |
| --- | --- |
| `sendWhatsApp($token, $id, $dest, $destType, $text)` | `Text` (String) |
| `sendWhatsAppImage($token, $id, $dest, $destType, $image)` | `Image` (byte[]) |
| `sendWhatsAppDocument($token, $id, $dest, $destType, $document)` | `Document` (byte[]) |

- تمرير الوسائط يتم **بالمحتوى الخام (binary)**؛ ويُرمّزه المحوّل تلقائيًا إلى **base64** قبل الإرسال،
  لأن جسم الطلب بصيغة JSON (لا يمكنه حمل بايتات خام مباشرة).
- تُعيد جميعها نفس بنية نتيجة الإرسال: `ok`, `http`, `status`, `duplicate`, `message`, `error`, `raw`.
- **في الواجهة**: تبويب «إعدادات WhatsApp» يتيح اختيار «نوع المحتوى» (نص/صورة/مستند) ورفع ملف
  (حتى 5 ميجابايت)؛ يُحوَّل الملف إلى base64 في المتصفح ويُرسَل عبر `test-whatsapp`، ثم يُرمَّز محتواه
  الثنائي إلى base64 مرة أخرى داخل المحوّل قبل إرساله للمزود.

---

## 3. واجهة الإدارة (تبويبات Ertiqa Soft داخل `otp_settings.php`)

أُضيفت لوحة كاملة أسفل إعدادات OTP، بتبويبات:

1. **نظرة عامة** — بطاقات حالة (المصادقة، الاشتراك، رصيد SMS، واتساب، آخر اتصال/فحص) وقائمة القيم المطلوب تأكيدها.
2. **إعدادات Ertiqa Soft** — اسم المزود، اسم المستخدم، كلمة المرور (لا تُعرض بعد الحفظ)، عنوان API، مهلة الاتصال، ومعرّف الجلسة (`instanceId`). يُولَّد `Id` فريد تلقائيًا لكل رسالة، و`DestType = 1` للرقم و`2` للمجموعة (ثابتان في المحوّل).
3. **إعدادات WhatsApp** — حالة الجلسة، عرض QR حسب نوعه الفعلي، تحديث الحالة/QR، جلب المجموعات، حذف الجلسة (بتأكيد)، واختبار إرسال.
4. **إعدادات SMS** — رصيد/اشتراك، اختبار إرسال إلى رقم أو عدة أرقام.
5. **اختبار الاتصال** — تسجيل الدخول واختبار الاتصال مع عرض الحالة.
6. **سجل الإرسال** — سجل عمليات المزودين (`otp_provider_logs`) دون أي رموز أو أسرار.

الأزرار المنفّذة: حفظ الإعدادات، تسجيل الدخول، اختبار الاتصال، تحديث حالة WhatsApp،
تحديث QR، جلب المجموعات، اختبار WhatsApp (نص/صورة/مستند)، اختبار SMS، حذف جلسة WhatsApp.

عرض QR يحترم النوع الفعلي (`data_uri` / `base64_image` / `text` / `empty`)؛ وعند ارتباط
الجلسة لا يُعرض QR غير ضروري.

---

## 4. تعدد المزودين وإضافة مزوّد جديد

النظام يدعم مزودين متعددين لكل قناة عبر جدول `otp_providers`، مع:

- إضافة مزود WhatsApp/SMS جديد من الواجهة الحالية (زر «إضافة مزود»).
- تعيين المزود الافتراضي (`is_default`)، تفعيل/تعطيل (`is_enabled`)، وترتيب الأولوية (`sort_order`).
- اختبار كل مزود بصورة مستقلة.
- تمييز مزوّد Ertiqa Soft عبر عمود `api_scheme = 'ertiqasoft'`، فتوجَّه الطلبات إلى مسار Ertiqa دون التأثير على مزودي Meta/العام.

**Ertiqa Soft هو أول مزوّد مُربط فعليًا**؛ لا توجد تكاملات وهمية لمزوّدين آخرين.

### خطوات إضافة مزوّد جديد مستقبلًا (Provider Adapter)

1. أنشئ محوّلًا مستقلًا على نمط `includes/ErtiqaSoftClient.php` (أو استخدم `sendHttpProvider` للمزود العام).
2. أضف عمودًا مميّزًا أو قيمة `api_scheme` خاصة بالمزود في `otp_providers`.
3. أضف فرعًا لتوجيه الإرسال داخل `OtpService::channelConfigured()` و`OtpService::deliver()`.
4. أضف دوال الإعداد/الاختبار/الإرسال ومسارات API وواجهة إدارة مطابقة.
5. لا تخزّن الأسرار إلا عبر `SecretVault`، ولا تُظهرها في الواجهة بعد الحفظ.

---

## 5. الربط بتدفق OTP الحالي

يستخدم التكامل نفس منطق الرموز والتحقق (لا تكرار)، ويمرّ الإرسال عبر `OtpService::deliver()`:

- إنشاء الحساب، تسجيل الدخول، استعادة كلمة المرور، تغيير رقم الهاتف، تغيير البريد،
  توثيق الأجهزة الجديدة، والعمليات الأمنية التي تتطلب OTP.
- يُحدَّد **سبب الإرسال** تلقائيًا عبر حقل `purpose` الموجود في `otp_challenges`.
- تُستخدم **قوالب الرسائل الحالية** (`buildChannelMessage`) دون تعديل منطق إنشاء/التحقق من الرموز.
- **البريد الإلكتروني قناة مستقلة**: يُعالَج قبل مسار Ertiqa؛ فتعطّل WhatsApp لا يعطّل البريد.
- يفشل إرسال Ertiqa في `deliver()` برمي استثناء واضح، فتُسجَّل المحاولة كـ `failed` دون إعادة إرسال تلقائية.

---

## 6. الأمان

- جميع نداءات API تتم من PHP على الخادم عبر HTTPS (cURL مع التحقق من الشهادة).
- كلمة مرور المزود والـ Token مخزّنان مشفّرين عبر `SecretVault` (AES-256-GCM بادئة `v1:`).
- لا تُعرض كلمة المرور أو الـ Token في الواجهة بعد الحفظ (يُعرض فقط `has_password`/`has_token`).
- رمز OTP لا يُخزَّن كنص صريح (يُخزَّن `code_hash` فقط)، ولا يُسجَّل في `otp_provider_logs`.
- حماية CSRF عبر `Security::assertCsrf()`، وصلاحية `manage_settings` على كل المسارات.
- منع تكرار الإرسال، وعدم إعادة المحاولة تلقائيًا عند غموض نتيجة الإرسال.
- يُولَّد `Id` فريد لكل رسالة داخل المحوّل تلقائيًا (`resolveMessageId`)؛ لا يُدخله المستخدم ولا يُخزَّن.
- انتهاء صلاحية الـ Token يُكتشف تلقائيًا (`HTTP 401` أو رسالة تدلّ عليه)، فيُعاد تسجيل الدخول مرة واحدة بالبيانات المحفوظة ثم يُعاد الإرسال مرة واحدة فقط.

---

## 7. جداول قاعدة البيانات

لم تُنشأ جداول جديدة مكرّرة؛ استُخدم الجدولان الموجودان في `ensureSchema()` وأُضيفا إلى `schema.sql` للأثبيتات الجديدة:

- **`otp_providers`** — أعمدة عامة + أعمدة `ertiqasoft_*`: `username`, `device_id`, `password`, `token`,
  `auth_state`, `whatsapp_linked`, `sms_balance`, `subscription`, `instance_id`,
  `last_check_at`, `last_test_at`. (أُزيل عمودا `send_id`/`dest_type`: `Id` يُولَّد تلقائيًا
  و`DestType` ثابت في المحوّل؛ التثبيتات القديمة قد تُبقي العمودين لكن دون قراءة أو كتابة فيهما.)
- **`otp_provider_logs`** — `provider_id`, `provider_name`, `channel`, `action`, `destination`,
  `status`, `http_status`, `message`, `created_by_user_id`, `created_at`.

بقيّة الجداول (`otp_settings`, `otp_challenges`, `otp_registration_payloads`) دون تغيير وظيفي.

---

## 8. الاختبارات (محاكاة API دون إرسال رسائل حقيقية)

ملف الاختبار: `tests/ertiqasoft_simulation_test.php` — التشغيل:

```
C:\xampp\php\php.exe tests\ertiqasoft_simulation_test.php
```

النتيجة الحالية: **54 تأكيدًا ناجحًا / 0 فشل**، تغطي:

| # | الحالة | النتيجة |
| --- | --- | --- |
| 1 | تسجيل الدخول Type=2 | ناجح |
| 2 | تسجيل الدخول Type=3 | ناجح (لا نجاح نهائي) |
| 3 | تسجيل الدخول Type=4 | ناجح (لا نجاح نهائي) |
| 4 | كلمة مرور خاطئة (HTTP 400) | ناجح |
| 5 | رمز تحقق خاطئ | ناجح |
| 6 | انتهاء الـ Token عند جلب QR (HTTP 401) | ناجح |
| 7 | جلب QR + كشف صيغه | ناجح |
| 8 | واتساب مرتبط/غير مرتبط | ناجح |
| 9 | جلب المجموعات | ناجح |
| 10 | اختبار إرسال SMS | ناجح |
| 11 | اختبار إرسال WhatsApp | ناجح |
| 12 | انتهاء رصيد SMS | ناجح |
| 13 | انتهاء اشتراك WhatsApp | ناجح |
| 14 | رسالة مكرّرة (Duplicate) | ناجح |
| 15 | حذف الجلسة | ناجح |
| 16 | إرسال وسائط واتساب (صورة/مستند + ترميز base64) | ناجح |
| 17 | انتهاء الـ Token **عند الإرسال** (كشف `token_expired`) | ناجح |
| 18 | توليد `Id` فريد تلقائيًا واحترام القيمة الصريحة + `DestType` | ناجح |
| + | خطأ اتصال شبكي | ناجح |

كذلك تم التحقق من صحة الصياغة عبر `php -l` على `OtpService.php` و`ErtiqaSoftClient.php` و`api/v1/index.php`.

**اختبارات لم تُنفَّذ عن قصد**: الإرسال الفعلي لرسائل حقيقية عبر الشبكة (يتطلب موافقة صريحة، ولم تُطلب).

---

## 9. بيانات المزوّد: المؤكَّد والمتبقّي

### 9.1 مؤكَّد من وثائق المزوّد الرسمية

مصدرها ملفّا `API WhatsApp.pdf` و`API SMS Messages.pdf`:

1. عنوان API الأساسي: `https://wsm.ertiqasoft.net/api`.
2. `getQrCode` يعيد `{ IsLinked: bool, QR }`، وقيمة QR **Base64** (مؤكَّد من المزوّد).
3. في `sendWhatsAppMsg`: `Dest` مصفوفة نصية تمثل **رقم هاتف أو معرّف مجموعة**، و`DestType` نوعه **Byte**.
4. إرسال الوسائط (`Image` / `Document`) عبر `sendWhatsAppMsg` بنوع **byte[]** — وقد أُضيف دعمها فعليًا
   في المحوّل (`sendWhatsAppImage()` / `sendWhatsAppDocument()`) مع ترميز base64 عند إرسال JSON.
5. `sendSMSMsg` **لا يحتوي حقل Sender ID** إطلاقًا (الحقول: `Id`, `Numbers[]`, `Text`).
6. أشكال الاستجابة مؤكَّدة: نجاح `{Status:true, Message:"Done!"}`، وخطأ `{"error":"..."}`
   (مثال SMS: `رصيدك منتهى!` عند انتهاء الرصيد، و`Duplicate message.` عند التكرار).
7. `login` يعيد `{Token, Message, Type}`؛ و`resetPassword` يعيد `{Status:true, Message}`.

### 9.2 مؤكَّد من المزوّد (بإجابة مباشرة، خارج الوثائق المذكورة أعلاه)

أجاب المزوّد رسميًا على هذه النقاط، وتمت مواءمة الكود معها:

1. **`DestType`** في `sendWhatsAppMsg`: `1` عند الإرسال إلى رقم هاتف، و`2` عند الإرسال إلى مجموعة واتساب.
   → مُثبَّتة كثوابت `ErtiqaSoftClient::DEST_TYPE_PHONE` و`DEST_TYPE_GROUP`.
   - الإرسال الفعلي للرموز (OTP) يستخدم `DestType = 1` (رقم هاتف).
   - إرسال المجموعات (`DestType = 2`) متاح من واجهة **اختبار إرسال واتساب** عبر حقل «نوع الوجهة (DestType)».
2. **`Id`** في `sendWhatsAppMsg` و`sendSMSMsg`: قيمة **فريدة تُرسَل مختلفة كل مرة** لتفادي تكرار الرسائل.
   → يُولَّد تلقائيًا داخل المحوّل (`resolveMessageId`) لكل رسالة؛ لم يعد المستخدم يُدخله أو يُخزَّن في قاعدة البيانات.
3. **صيغة QR**: **Base64** (متوافق مع ما يكتشفه `detectQrKind`).
4. **حالة التسليم/الإرسال**: يُعيد المزود الحالة عند الإرسال مباشرة (نجاح `Done!` أو فشل لأي سبب:
   رصيد منتهٍ، باقة منتهية، تكرار رسالة، جهاز/مستقبل غير موجود).
5. **صلاحية الـ Token**: قصيرة (نحو 5 دقائق أو أقل)، ويُجدَّد بتسجيل دخول جديد، وعند انتهائه تُعاد رسالة تفيد بذلك.
   → المحوّل يكشف ذلك (`token_expired` عبر `HTTP 401` أو نصّ الرسالة) ثم يعيد تسجيل الدخول مرة واحدة
     ويرسل ثانية.

### 9.3 لا يزال مطلوبًا من المزوّد قبل الإنتاج

نقطة واحدة فقط لم يسمِّها المزوّد بعد:

1. **اسم رابط API لمعرفة الرصيد** — أكّد المزوّد وجود خدمة لمعرفة الرصيد (نصية وواتساب) لكنه لم يذكر
   اسم الرابط/المسار. تبقى بندًا واحدًا في قائمة `pending_confirmation` في الواجهة حتى تزويدنا به.

بعد تزويدنا برابط الرصيد يُوسَّع المحوّل بنداء قراءة الرصيد وتحديث بطاقة «رصيد SMS» تلقائيًا.
(في المقابل: **إرسال الرسائل الفعلي مفعَّل**؛ لا حاجة لتأكيد `Id`/`DestType` بعد اليوم.)

---

## 10. تقرير الملفات المعدّلة

| الملف | الحالة | التعديل |
| --- | --- | --- |
| `includes/ErtiqaSoftClient.php` | مُعدَّل | إضافة `sendWhatsAppImage()` و`sendWhatsAppDocument()` (ترميز base64) ومساعد `postWhatsApp()` |
| `includes/OtpService.php` | مُعدَّل | ربط `deliver()`/`channelConfigured()`، دوال `ertiqasoft*`، وإضافة `connection_timeout` إلى `ertiqasoftView()` |
| `api/v1/index.php` | مُعدَّل | مسارات `admin/otp-ertiqasoft/*` و`admin/otp-provider-logs` |
| `assets/js/admin-otp-settings.js` | مُعدَّل | لوحة تبويبات Ertiqa Soft + ربطها بدالة `render()` (تحميل البيانات والسجل) |
| `database/schema.sql` | مُعدَّل | إضافة جدولي `otp_providers` و`otp_provider_logs` للأثبيتات الجديدة |
| `tests/ertiqasoft_simulation_test.php` | مُعدَّل | اختبارات المحاكاة (+ حالة إرسال الوسائط) |
| `docs/ERTIQA_SOFT_INTEGRATION.md` | جديد | هذا الملف |

**لم تُمَسّ**: `database/rihla (1).sql`, `database/seed.sql`, ونظام الحجوزات.
