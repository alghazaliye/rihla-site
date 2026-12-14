# خطة اختبار API لنظام رحلة

هذه الخطة مبنية على المسارات الحالية في `api/v1/index.php`. استخدم قاعدة بيانات وبيانات حسابات مخصصة للاختبار، ولا تنفذ عمليات مالية أو حجوزات حقيقية في الإنتاج. عنوان الاختبار الافتراضي في أمثلة المشروع هو:

```text
http://alghazali1:8081/rihla-site/api/v1/index.php
```

استبدل المضيف/المنفذ إذا كان عنوان الخادم الفعلي مختلفًا. يمكن تجربة فحوص القراءة الآلية الآمنة على Windows عبر `test_api_readonly.ps1`.

## A. فحص اتصال أولي (آمن، GET فقط)

افتح في متصفح على جهاز يستطيع الوصول إلى الخادم:

```text
http://alghazali1:8081/rihla-site/api/v1/index.php?route=health
```

المتوقع HTTP 200 وJSON فيه `success:true`, `data.service:"bus-booking-api"`, `data.version:"v1"`, و`data.csrf_token`. افحص بعدها هذه المسارات كلٌّ على حدة: `countries`, `currencies`, `companies`, `routes`, `contact-channels`, `site-settings`, `cms/pages`, `cms/menus`, `cms/contact-branches`, `cms/settings`, `trip-display-public`, `payment-options`. المتوقّع 200 وJSON؛ قد تكون القوائم فارغة إذا لم توجد بيانات.

فحوص المدخلات التالية قراءة فقط ومتوقع أن ترفض بقيمة 422:

```text
?route=cities
?route=stations
?route=trips/search&origin_city_id=0&destination_city_id=0&date=bad
```

ومن دون تسجيل دخول، المتوقع 401 للمسارات المحمية مثل `auth/me` و`bookings` و`notifications` و`admin/site-settings`. جرّب أيضًا `GET tickets/verify/` مع رمز غير صالح لاختبار تنسيق المسار (لأن الرمز لا يطابق النمط سيعود 404 لمسار غير موجود). لا تتوقع صحة بيانات قاعدة البيانات من هذه الاختبارات.

## B. جلسة وتسجيل دخول تجريبي

استخدم Postman/Insomnia أو تطبيقًا يحتفظ بالكوكيز. فعّل Cookie jar، ثم:

1. `GET ?route=health`؛ احتفظ بـCookie `PHPSESSID` وبـ`data.csrf_token`.
2. `POST ?route=auth/login` مع `Content-Type: application/json`, `X-CSRF-Token` وقيمة JSON:

```json
{"identifier":"حساب_اختبار","password":"كلمة_مرور_اختبار"}
```

أبقِ Cookie jar مفعّلًا بعد تسجيل الدخول؛ قد يبدّل PHP معرّف الجلسة. المتوقع 200 و`data.user` و`data.csrf_token`. يختبر OTP لتسجيل الدخول فقط عند تفعيله صراحةً عبر `otp_mode: true` في طلب `auth/login` أو عبر `auth/otp/login/request`؛ حينئذ المتوقع 202 وتحدٍ للتحقق.
3. `GET ?route=auth/me` بنفس الجلسة، والمتوقع 200 مع المستخدم وCSRF.
4. `POST ?route=auth/token` بنفس Cookie وCSRF وبالجسم `{"name":"Rihla QA Android"}`. المتوقع 201 و`data.token`. خزّن الرمز مؤقتًا بأمان للاختبار ولا تلصقه في بلاغ عام.
5. أرسل `GET ?route=bookings` مع Cookie و`Authorization: Bearer <token>`؛ المتوقع 200 وقائمة ضمن نطاق الحساب.
6. اختبر الطلب المحمي من CSRF باستخدام حساب تجريبي وطلب غير مؤثر فقط؛ حذف `X-CSRF-Token` عن endpoint يتطلبه يجب أن يعيد 403. لا تختبر ذلك على endpoint مالي أو حجز فعلي.
7. `POST ?route=auth/logout` مع الجلسة وCSRF. المتوقع نجاح؛ احذف Bearer محليًا ثم تحقق أن `auth/me` لم يعد ينجح.

ملاحظة: رمز Bearer وحده لا يكفي لضمان عمل جلسة PHP وCSRF. تطبيق Flutter في المستودع يحتاج Cookie jar دائمًا، ويحتاج تسلسل login ثم `auth/token`.

## C. البحث والمقاعد والحجز — بيئة اختبار فقط

جهّز من لوحة الإدارة أو قاعدة بيانات الاختبار: معرف دولة، مدينتي منشأ ووجهة مختلفتين، تاريخ رحلة قادم، رحلة نشطة، ومقطع صالح `segment_id`، ومقعد خالٍ، وحساب عميل اختباري. ثم:

1. `GET cities?country_id={id}` و`GET stations?city_id={id}`: المتوقع 200.
2. `GET trips/search&origin_city_id={from}&destination_city_id={to}&date=YYYY-MM-DD`: المتوقع 200 وقائمة؛ لا توجد نتيجة ممكنة إن لم تتطابق بيانات الرحلات.
3. `GET trips/{trip_id}` ثم `GET trips/{trip_id}/seats&segment_id={segment_id}`. يجب تحديد المقطع أولًا؛ غياب `segment_id` يعيد 422.
4. لا تنشئ حجزًا إلا بعد التأكد أن API موجّه إلى قاعدة اختبار وأن المقاعد والبيانات تجريبية. `POST bookings` يتطلب `trip_id`, `segment_id`, `seats`, `passengers`, جلسة مستخدم وCSRF. المتوقع 201 و`data.booking` في حالة إنشاء صحيح.
5. تحقق من الحجز عبر `GET bookings/{id}`، ثم جرّب طلبًا واحدًا فقط من المسارات المناسبة لحالة الاختبار: cancel أو review أو receipt. لا تستخدم `confirm`, `payment`, `refund` أو تعديل القيود على بيئة الإنتاج.
6. اختبر تعارض مقعد فقط باستخدام حجزين/عميلين تجريبيين ومقاعد مخصصة، وتأكد من أن التعارض يعيد 409 لا حجزًا مزدوجًا.

## D. طلبات الإلغاء والتعديل والسياسات

في بيئة اختبار وبحساب مناسب، تحقّق من:

- `GET booking-requests`, `GET booking-requests/report`, `GET booking-requests/{id}` بعد وجود طلب تجريبي.
- `POST booking-requests` لإنشاء طلب تجريبي فقط؛ ثم `POST booking-requests/{id}/decide` و`POST booking-requests/{id}/execute` على بيانات اصطناعية. هذه العمليات تغيّر حالة الطلب/الحجز.
- `GET fee-policy`; وعمليات `PUT company/fee-policy` و`PUT platform/fee-policy` لا تُجرّب إلا بصلاحية مناسبة ونسخة احتياطية/سياسة قابلة للاستعادة.
- تحقق من عزل الشركة: حساب الشركة A لا يرى ولا يغير طلبات أو سياسات الشركة B بمجرد تمرير `company_id`.

## E. اختبارات الصلاحيات للإدارة

استخدم حسابًا اختباريًا محدود الصلاحيات. ينبغي أن يمنع الخادم الوصول غير المصرح به (401 عند غياب المستخدم، و403 عند غياب الدور/الصلاحية). اختبر GET فقط أولًا:

- `admin/operations` يحتاج `manage_trips`.
- `admin/seat-management` و`admin/trips/{id}/seats` يحتاجان `manage_buses`.
- `admin/agents/{id}/transactions` يحتاج `manage_agents`.
- `admin/tax-settings`, `admin/payment-settings`, `admin/banks` تحتاج `manage_settings`.
- `admin/audit-logs` يسمح حسب الدور/الصلاحية المحددة في المصدر.
- مسارات `admin/company-finance/*` و`company/cities` و`company/currencies` تعتمد كذلك على تحقق الخدمة من نطاق الشركة والصلاحية. لا تعتبر تمرير `company_id` تفويضًا.

لا تختبر POST/PUT/DELETE الإدارية إلا بحساب QA ونسخة قاعدة قابلة للاستعادة؛ لا سيما users, companies, countries, cities, routes, buses, trips, roles/permissions, refunds, vouchers, expenses, أو status endpoints.

## F. كيف ترسل نتيجة مفيدة للتشخيص

لكل فشل، أرسل: المسار والطريقة، رمز HTTP، `error_code` و`message` (مع حذف أي بيانات شخصية/أسرار)، وقت الاختبار، هل كانت Cookie موجودة، وهل كان CSRF موجودًا. لا ترسل كلمات مرور أو Bearer tokens أو أرقام جوازات أو ملفات إشعار دفع. إذا تعذر الاتصال، سجّل اسم المضيف والمنفذ ومن أي جهاز/شبكة جُرّب الاتصال.

## G. ما نُفذ حيًا في 13 ديسمبر 2026

استُخدم متصفح Manus للوصول إلى `http://alghazali1:8081/rihla-site/api/v1/index.php`. أعاد `health` استجابة JSON ناجحة. نجحت كذلك قراءات عامة لـ`countries`, `currencies`, `companies`, `routes`, `contact-channels`, `site-settings`, `trip-display-public`, `payment-options`, وصفحات/قوائم/إعدادات CMS. نجحت قراءات محددة لـ`cities?country_id=1`, `stations?city_id=1`, `routes/9`, `cms/pages/home`, و`language/context`.

أظهرت `cities` بلا `country_id` و`stations` بلا `city_id` والبحث بمعرفات/تاريخ غير صالح وطلب مقاعد بلا `segment_id` أخطاء تحقق مناسبة. أعادت `auth/me`, `bookings`, `notifications`, `tickets` وبعض مسارات الإدارة رفض مصادقة دون مستخدم. عرّف `routes/999999` موردًا غير موجود. هذه النتائج تثبت فقط استجابة المسارات المختبرة في ذلك الوقت؛ لا تثبت سلامة بيانات كل الرحلات أو جميع مسارات API. لم تُسجل هنا أكواد HTTP التي لم يعرضها المتصفح مباشرة.

لم يُجر دخول حقيقي، أو إنشاء مستخدم/OTP، أو طلب Bearer، أو POST حجز، أو أي تعديل بيانات. لا توجد بيانات اعتماد اختبار، وإنشاء الحجز/المستخدم يكتب في قاعدة البيانات. حاولت تشغيل سكربت PowerShell GET فقط، لكن جلسة الطرفية لم تصبح متاحة قبل بدء السكربت، لذلك لم يُنفذ أي طلب منه. اتصال الطرفية باسم `alghazali1` لم ينجح في المحاولة السابقة، بينما نجح المتصفح؛ إذا فشل السكربت من الجهاز نفسه فتحقق من DNS/شبكة Windows بدل استنتاج أن API متعطل.
