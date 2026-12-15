# دليل واجهة API لنظام رحلة — مطابق للمصدر الحالي

**نقطة الدخول الموثقة:** `api/v1/index.php`، وتُمرر أسماء المسارات عبر معامل `route`، مثل:

```text
http://الخادم/rihla-site/api/v1/index.php?route=health
```

هذا الدليل مبني على تعريفات `api/v1/index.php` في مساحة المشروع بتاريخ 13 ديسمبر 2026. وهو فهرس للمسارات وطبقات الحماية، وليس بديلًا عن التحقق من بنية JSON المطلوبة داخل الخدمات التي تنفذ العملية.

## أساسيات الطلب والاستجابة

كل المسارات تستخدم نقطة الدخول نفسها. مثال GET:

```http
GET /rihla-site/api/v1/index.php?route=trips/search&origin_city_id=1&destination_city_id=3&date=2026-12-20
Accept: application/json
```

تكون الاستجابة عادةً:

```json
{"success":true,"message":"...","data":{"items":[]}}
```

وعند الخطأ تتضمن `success:false` و`message` و`error_code`، وقد تتضمن `details`. افحص رمز HTTP ومحتوى JSON معًا. نجاح API لا يعني أن قاعدة البيانات تحوي بيانات مناسبة للاختبار.

- كل مسار يغيّر البيانات ويحتوي في المصدر على `Security::assertCsrf()` يجب أن يرسل `X-CSRF-Token` وجلسة PHP نفسها عبر Cookie. يستخدم JSON عادةً `Content-Type: application/json`.
- المصادقة المقبولة قد تكون جلسة PHP أو `Authorization: Bearer <token>` بحسب `Auth`. وجود Bearer لا يلغي CSRF للطلبات التي تفحص CSRF.
- البداية الموصى بها: `GET health` للحصول على Cookie الجلسة و`data.csrf_token`؛ ثم تسجيل الدخول، وتحديث Cookie وCSRF من الاستجابات؛ ويمكن بعده إصدار Bearer عبر `POST auth/token`.
- عميل Flutter الحالي لا يدير Cookie jar دائمًا كما هو موضح في `ANDROID_API_GUIDE_AR.md`؛ يجب إصلاح ذلك قبل اعتماد تسجيل الدخول على الهاتف.
- المتغيرات `{id}` و`{slug}` و`{qr_token}` تستبدل بالقيمة الفعلية. أرسل الملفات كـ`multipart/form-data` باسم الحقل المحدد، ولا تضبط `Content-Type` يدويًا عند رفع ملف.

## 1. الصحة واللغة والمصادقة والحساب

| الطريقة والمسار | الحماية/الغرض |
|---|---|
| `GET health` (ويعمل أيضًا عند فتح نقطة الدخول بلا `route`) | عام؛ فحص الخدمة ويعيد CSRF للجلسة |
| `GET language/context`، `POST language/set` | سياق اللغة؛ التغيير يتطلب CSRF، جسم `{ "code": "ar" }` |
| `POST auth/register`، `POST auth/login`، `POST auth/logout` | CSRF؛ تسجيل العميل/الدخول/الخروج. التسجيل يعيد 202 عند تفعيل OTP. الدخول يتحقق من كلمة المرور وحالة الجهاز أولاً؛ الجهاز الجديد أو المعاد إلغاء توثيقه يحتاج OTP. `otp_mode: true` يحافظ على استجابة التحدي، لكن إنشاء التحدي مرتبط بجلسة قصيرة بعد نجاح كلمة المرور وبهوية الجهاز نفسها. |
| `GET auth/me`، `PUT auth/me` | الحساب الحالي؛ GET يحتاج مستخدمًا، وPUT يحتاج CSRF |
| `POST auth/token` | مستخدم + CSRF؛ إصدار Bearer وإرجاعه مرة واحدة في الاستجابة |
| `POST auth/refresh` | مستخدم؛ يعيد بيانات الحساب وCSRF |
| `POST auth/me/verification/request` | مستخدم + CSRF؛ طلب تحقق الملف |
| `GET auth/me/sessions?scope=active\|all` | جلسات الحساب |
| `POST auth/me/sessions/{id}/revoke`، `POST auth/me/sessions/revoke-others` | مستخدم + CSRF؛ إبطال الجلسات |
| `GET auth/me/activity` | نشاط الحساب |
| `GET auth/me/customer-profile`، `PUT auth/me/customer-profile` | الملف المحفوظ للمسافر؛ PUT يحتاج CSRF |
| `POST auth/me/profile-image` | مستخدم + CSRF؛ رفع ملف بالحقل `file` |
| `GET auth/otp/channels` | عام؛ خيارات التحقق، يقبل `email` أو `phone` اختياريًا |
| `POST auth/otp/registration/request`، `POST auth/otp/login/request`، `POST auth/otp/password-reset/request` | CSRF؛ طلبات OTP، وقد تعيد 202 |
| `POST auth/otp/verify`، `POST auth/otp/resend`، `GET auth/otp/status?challenge_id=...` | تحقق/إعادة إرسال/حالة تحدٍ؛ POST يحتاج CSRF |
| `POST auth/password/reset` | CSRF؛ إكمال استعادة كلمة المرور |
| `GET admin/languages`، `POST admin/languages`، `PUT admin/languages/{id}` | صلاحيات `languages.view/create/update`، وCSRF للكتابة |
| `GET admin/translations`، `POST admin/translations`، `PUT admin/translations/{id}` | صلاحيات `translations.view/update`، وCSRF للكتابة؛ GET يقبل `search` و`limit` |
| `GET admin/security/sessions?user_id=...`، `GET admin/security/overview`، `GET admin/security/activity?user_id=...` | صلاحية `manage_users` |
| `GET/PUT admin/security/settings`، `POST admin/security/sessions/{id}/revoke`، `POST admin/security/sessions/{id}/block-device` | صلاحية `manage_users`؛ CSRF للكتابة |
| `GET/PUT admin/otp-settings`، `GET admin/otp-logs`، `POST admin/otp-test` | `manage_settings`؛ CSRF للكتابة |
| `GET/POST admin/otp-providers`، `PUT/DELETE admin/otp-providers/{id}`، `PUT admin/otp-providers/{id}/status`، `POST admin/otp-providers/{id}/default`، `POST admin/otp-providers/{id}/test` | `manage_settings`؛ CSRF للكتابة |

## 2. بيانات مرجعية ورحلات عامة

| الطريقة والمسار | المدخلات/الغرض |
|---|---|
| `GET countries`، `GET currencies`، `GET companies`، `GET routes` | قوائم عامة نشطة |
| `GET cities?country_id={id}`، `GET stations?city_id={id}` | المعرف مطلوب؛ غيابه/عدم صلاحيته يعيد 422 |
| `GET routes/{id}` | تفاصيل المسار ومحطاته |
| `GET trips/upcoming?limit=20` | رحلات قادمة؛ الافتراضي 20، والحد المقبول 1–50 |
| `GET trips/search?origin_city_id={id}&destination_city_id={id}&date=YYYY-MM-DD&bus_type=...` | بحث؛ مدينتان مختلفتان وتاريخ صالح مطلوبة |
| `GET trips/{id}`، `GET trips/{id}/seats?segment_id={id}` | تفاصيل رحلة ومخطط المقاعد لمقطع محدد؛ `segment_id` مطلوب |
| `GET contact-channels`، `GET site-settings`، `GET public-page-settings?page={key}`، `GET trip-display-public`، `GET payment-options` | قنوات/إعدادات عامة وطرق دفع وبنوك وضريبة |
| `GET cms/pages`، `GET cms/pages/{slug}`، `GET cms/menus`، `GET cms/contact-branches`، `GET cms/settings` | محتوى CMS المنشور للعامة |
| `GET tickets/verify/{qr_token}` | عام؛ رمز QR مكوّن من 64 حرفًا سداسيًا |

قد تُحصر الرحلات والبيانات بحسب شركة المستخدم إذا كان مسجلًا؛ لا تفترض أن وجود جلسة يوسع نتائج المستخدم.

## 3. الحجوزات والتذاكر وطلبات تعديل الحجز

| الطريقة والمسار | الحماية/الغرض |
|---|---|
| `POST bookings`، `GET bookings`، `GET bookings/{id}` | إنشاء حجز (مستخدم + CSRF)، وقائمة/تفاصيل ضمن نطاق الصلاحية |
| `POST bookings/{id}/cancel`، `POST bookings/{id}/review`، `POST bookings/{id}/receipt` | مستخدم + CSRF؛ إلغاء/تقييم/رفع إشعار تحويل (الحقل `file` للرفع) |
| `PUT bookings/{id}/confirm` | صلاحية `confirm_booking` + CSRF؛ تأكيد وإصدار تذاكر |
| `PUT bookings/{id}/payment` | صلاحية `receive_payment` + CSRF؛ إثبات استلام الدفع |
| `PUT bookings/{id}/reject` | صلاحية `reject_booking` + CSRF؛ رفض وتحرير المقاعد |
| `GET tickets`، `GET tickets/{id}` | مستخدم مع تحقق النطاق؛ قائمة التذاكر تدعم فلاتر الحالة وتواريخ الحجز والسفر |
| `PUT tickets/{id}` | صلاحية `confirm_booking` + CSRF؛ تعديل بيانات تذكرة |
| `GET booking-requests` | مستخدم؛ قائمة طلبات الإلغاء/التعديل/تغيير المسار. فلاتر ممكنة: `status`, `request_type`, `date_from`, `date_to`, `company_id`, `limit` |
| `GET booking-requests/report` | مستخدم؛ تقرير الطلبات مع فلاتر الحالة والنوع والفترة والشركة |
| `POST booking-requests` | مستخدم + CSRF؛ تقديم طلب للمراجعة |
| `GET booking-requests/{id}` | مستخدم؛ تفاصيل طلب |
| `POST booking-requests/{id}/decide`، `POST booking-requests/{id}/execute` | مستخدم + CSRF؛ قرار/تنفيذ الطلب؛ استخدم حسابًا تجريبيًا فقط لأنهما يغيران حالة الحجز |
| `GET fee-policy` | مستخدم؛ السياسة المطبقة، ويمكن للمسؤول الأعلى تحديد `company_id` |
| `PUT company/fee-policy` | صلاحية `manage_fee_policies` + CSRF؛ سياسة رسوم الشركة |
| `PUT platform/fee-policy` | صلاحية `manage_platform_policies` + CSRF؛ السياسة العامة |

إنشاء الحجز يتطلب على الأقل `trip_id`, `segment_id`, `seats`, `passengers`. افحص خدمة الحجوزات لمخطط المسافرين الدقيق. لا تُنشئ حجزًا حقيقيًا أثناء اختبار الاتصال؛ المقاعد يعاد التحقق منها داخل الخادم عند الحفظ.

## 4. الدفع والبنوك ورسائل التواصل

| الطريقة والمسار | الحماية/الغرض |
|---|---|
| `POST bookings/{id}/payments/hosted`، `GET payments/attempts/{id}`، `GET payments/return?key=...` | جلسة مستخدم؛ الأول يحتاج CSRF لتجهيز الدفع المستضاف |
| `POST payments/webhook/moyasar` | Webhook لمزود الدفع، ليس لتطبيق الهاتف؛ يتحقق من الأسرار ويتعامل مع فشل التحقق كـ400 |
| `GET/PUT admin/tax-settings`، `GET/PUT admin/payment-settings`، `POST admin/payment-settings`، `DELETE admin/payment-settings/{id}`، `POST admin/payment-settings/{id}/test` | `manage_settings`؛ تغييرات الإعدادات تحتاج CSRF |
| `GET admin/payments`، `GET admin/invoices`، `POST admin/payments/{id}/refund` | `manage_settings`؛ الاسترداد إجراء مالي حقيقي، اختبره فقط على بيئة/وسيلة دفع تجريبية معتمدة |
| `GET/POST admin/banks`، `PUT admin/banks/{id}`، `PUT admin/banks/{id}/status` | `manage_settings`؛ CSRF للكتابة |
| `POST contact-messages` | عام + CSRF؛ يرسل رسالة JSON |
| `GET admin/contact-messages`، `PUT admin/contact-messages/{id}/status` | `manage_settings`؛ CSRF لتحديث الحالة |
| `GET/POST admin/contacts`، `PUT admin/contacts/{id}`، `PUT admin/contacts/{id}/status`، `DELETE admin/contacts/{id}` | قنوات التواصل الإدارية؛ `manage_settings` وCSRF للكتابة |

## 5. حساب الوكيل والمالية المؤسسية

| الطريقة والمسار | الحماية/الغرض |
|---|---|
| `GET agent/wallet`، `GET agent/transactions`، `GET agent/commissions`، `GET agent/bookings` | مستخدم؛ بيانات الوكيل، و`agent/bookings` يرفض غير الوكيل |
| `GET admin/agents/{id}/transactions`، `POST admin/agents/{id}/wallet/credit`، `PUT admin/agents/{id}/financial-settings` | `manage_agents`؛ CSRF للكتابة |
| `GET admin/company-finance/accounts`، `GET admin/company-finance/vouchers`، `POST admin/company-finance/vouchers`، `POST admin/company-finance/vouchers/{id}/cancel` | مستخدم؛ يفحص الخدمة الصلاحيات والنطاق المالي، وCSRF للكتابة |
| `GET/POST admin/company-finance/expenses`، `GET admin/company-finance/summary`، `GET admin/company-finance/transactions` | مستخدم مع صلاحية مالية ونطاق شركة؛ الإنشاء يتطلب CSRF |
| `PUT admin/company-finance/settings?company_id={id}` | مستخدم + CSRF؛ معرّف الشركة مطلوب، وتتحقق الخدمة من صلاحية التعديل |

هذه المسارات المالية قادرة على تغيير دفاتر وأرصدة؛ لا تختبر عمليات `POST`, `PUT` أو الإلغاء في بيانات الإنتاج.

## 6. الشركة والموظفون والمدن والعملات والتقارير

| الطريقة والمسار | الحماية/الغرض |
|---|---|
| `GET company/cities?company_id=...`، `PUT company/cities/{id}/status` | مدن الشركة؛ التحديث مستخدم + CSRF |
| `GET company/currencies?company_id=...`، `PUT company/currencies/{id}/status`، `PUT company/currencies/{id}/default`، `PUT company/currencies/{id}/rate`، `GET company/currencies/{id}/rate-history` | عملات الشركة وأسعار الصرف؛ التعديل مستخدم + CSRF |
| `GET admin/catalog`، `GET admin/operations`، `GET admin/seat-management` | فهرس/تشغيل/مقاعد؛ المساران التشغيليان يتطلبان `manage_trips` و`manage_buses` على الترتيب |
| `GET admin/audit-logs` | مستخدم بدور/صلاحية سجل التدقيق: `super_admin` أو `view_company_audit` أو `manage_users` |
| `GET admin/company-staff`، `GET admin/company-reviews?company_id=...`، `GET admin/people` | مستخدم؛ الخدمة تتحقق من الصلاحيات والنطاق |
| `GET admin/trips/{id}/bookings` | `manage_trips` |
| `GET admin/trips/{id}/seats`، `PUT admin/buses/{bus_id}/seats/{seat_id}/status`، `PUT admin/buses/{id}/layout` | `manage_buses`؛ التغييرات تحتاج CSRF |
| `GET dashboard/summary`، `GET dashboard/overview`، `GET reports/overview` | مستخدم؛ مرشحات التقرير/الفترة تطبق ضمن نطاق الدور والشركة |
| `GET admin/sidebar-badges`، `GET notifications`، `PUT notifications/{id}/read` | مستخدم؛ تحديث قراءة الإشعار يحتاج CSRF |

## 7. إدارة المنصة والمحتوى والبيانات التشغيلية

معظم مسارات الإدارة تتطلب مستخدمًا وصلاحية من `Auth` أو الخدمة ذات الصلة، وتطلب CSRF لكل كتابة. دور `super_admin` يتجاوز بعض فحوص الصلاحيات المسماة، لكنه لا يتجاوز CSRF. تُراجع الصلاحية الدقيقة داخل السطر/الخدمة المقابلة عند بناء شاشة الإدارة.

- **إعداد الموقع:** `GET/PUT admin/site-settings`، `GET/PUT admin/public-page-settings/{page}`، `GET/PUT admin/password-policy`، `GET/PUT admin/trip-display-settings`، `POST admin/site-settings/media` (`slot` وملف `file`). تتطلب إعدادات الموقع غالبًا `manage_settings`.
- **CMS للصفحات:** `GET/POST admin/cms/pages`، `GET/PUT/DELETE admin/cms/pages/{id}`، `POST admin/cms/pages/reorder`، `PUT admin/cms/pages/{id}/status`، `POST admin/cms/pages/{id}/publish`، `POST admin/cms/pages/{id}/unpublish`، `POST admin/cms/pages/{id}/sections/sync`، `GET/POST admin/cms/pages/{id}/versions`، `POST admin/cms/versions/{id}/restore`، `GET admin/cms/languages`، `GET admin/cms/redirects`، `DELETE admin/cms/redirects/{id}`.
- **وسائط CMS:** `GET/POST admin/cms/media/folders`، `PUT/DELETE admin/cms/media/folders/{id}`، `GET/POST admin/cms/media`، `PUT/DELETE admin/cms/media/{id}`. رفع `admin/cms/media` يستخدم multipart بحقل `file`.
- **قوائم CMS وفروعه وإعداداته:** `GET/POST admin/cms/menus`، `POST admin/cms/menus/reorder`، `PUT/DELETE admin/cms/menus/{id}`، `GET/POST admin/cms/branches`، `PUT/DELETE admin/cms/branches/{id}`، `GET/PUT admin/cms/settings`.
- **المستخدمون والأدوار:** `POST admin/users`، `PUT/DELETE admin/users/{id}`، `PUT admin/users/{id}/status`، `POST admin/users/{id}/profile-image`، `POST admin/users/{id}/roles`، `PUT admin/roles/{id}/permissions`.
- **العملاء والوكلاء:** `POST admin/agents`، `POST admin/customers`، `PUT/DELETE admin/agents/{id}`، `PUT/DELETE admin/customers/{id}`.
- **الشركات:** `POST admin/companies`، `PUT/DELETE admin/companies/{id}`، `PUT admin/companies/{id}/status`، `PUT admin/companies/{id}/manager`، `POST admin/companies/{id}/media`، `GET/POST admin/companies/{id}/gallery`، `DELETE admin/company-gallery/{image_id}`.
- **الدول والمدن:** `POST admin/countries`، `PUT/DELETE admin/countries/{id}`، `PUT admin/countries/{id}/status`، `POST admin/cities`، `PUT/DELETE admin/cities/{id}`، `PUT admin/cities/{id}/status`.
- **بيانات مرجعية إدارية:** `GET admin/references/currencies`، `GET admin/references/exchange-rates`، `POST admin/references/{countries|cities|stations|currencies|exchange-rates}`، `PUT/DELETE admin/references/{currencies|exchange-rates}/{id}`، `PUT admin/references/{currencies|exchange-rates}/{id}/status`.
- **المسارات والباصات والرحلات:** `POST admin/routes`، `PUT/DELETE admin/routes/{id}`، `PUT admin/routes/{id}/status`، `POST admin/routes/{id}/stops`، `POST admin/subroutes`، `PUT/DELETE admin/subroutes/{id}`، `PUT admin/subroutes/{id}/status`، `POST admin/segment-prices`، `POST admin/buses`، `PUT/DELETE admin/buses/{id}`، `PUT admin/buses/{id}/status`، `POST admin/buses/{id}/media`، `POST admin/trips`، `PUT/DELETE admin/trips/{id}`، `PUT admin/trips/{id}/status`.
- **عمليات جماعية للرحلات:** `POST admin/trips/recurring/preview`، `POST admin/trips/recurring`، `POST admin/trips/prices/preview`، `PUT admin/trips/prices`، `POST admin/trips/bulk/preview`، `PUT admin/trips/bulk`.

## 8. أكواد HTTP واختبارات حذرة

المتوقع عمومًا: `200` نجاح قراءة/تحديث، `201` إنشاء، `202` قبول طلب OTP، `204` لطلب OPTIONS، `401` غياب تسجيل الدخول، `403` نقص صلاحية أو CSRF، `404` مسار/مورد غير موجود، `409` تعارض حالة أو مقعد، `422` مدخلات غير صالحة، `429` تحديد معدل، `500/503` خطأ خادم/اعتماد على مخطط قاعدة بيانات.

ابدأ بالاختبارات GET وطلبات المدخلات غير الصالحة التي لا تكتب بيانات. لا تختبر إنشاء الحجز أو الاسترداد أو تعديل الدفاتر أو تعطيل مستخدمين على الإنتاج. توجد قائمة وخطوات اختبار في `API_TESTS_AR.md` وسكربت GET فقط في `test_api_readonly.ps1`.

## 9. ملاحظات تدقيق المصدر

1. تعريفات المسارات تشمل الآن `booking-requests` وسياسات الرسوم وحوكمة العملات/المدن والمالية المؤسسية، بالإضافة إلى تفاصيل إدارة أكثر من الدليل السابق؛ راجع الفهرس أعلاه.
2. يوجد تعريف `POST admin/countries` مرتين داخل `api/v1/index.php` (نحو الأسطر 1582 و1655). كلاهما ينفذ إنشاء الدولة؛ التعريف الثاني زائد بعد الأول ويستحسن حذفه في مراجعة كود لاحقة، مع عدم تغيير سلوك الإنتاج دون اختبار.
3. فُحص الخادم الحي من المتصفح على `http://alghazali1:8081/rihla-site/`: نجح `health`، والمسارات العامة الأساسية، وقراءات المدن والمحطات وتفاصيل مسار وصفحة CMS وسياق اللغة. أظهرت المدخلات الناقصة/غير الصالحة أخطاء تحقق، ورفضت `auth/me` و`bookings` و`notifications` وبعض الإدارة الوصول دون جلسة. رُصد `NOT_FOUND` لمعرف مورد غير موجود.
4. لم تُختبر طلبات POST/PUT/DELETE، ولا تسجيل دخول حقيقي أو تسجيل مستخدم أو إنشاء حجز؛ لا توجد بيانات QA مناسبة، والحجز يغير حالة قاعدة البيانات. تعذر تشغيل `test_api_readonly.ps1` لأن جلسة الطرفية لم تصبح متاحة قبل بدء السكربت. فحص المتصفح يثبت هذه المسارات المحددة فقط، وليس جميع الطرق والمسارات.
5. ملاحظة كود: `GET trips/search`, `GET trips/upcoming`, `GET trips/{id}`, و`GET trips/{id}/seats` تستدعي `expirePendingBookings`، كما تستدعيها قراءة قائمة الحجوزات وتفاصيلها بعد المصادقة. لذا قد تغيّر هذه الـGET حالة الحجوزات المعلقة المنتهية؛ لم تُختبر بمدخلات صالحة على قاعدة الإنتاج. خذ هذا الأثر في الحسبان عند جدولة اختبارات تلقائية أو وصفها بأنها قراءة محايدة.
