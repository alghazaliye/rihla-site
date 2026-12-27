# توافق واجهات API بين Android وPHP

## 1. صيغة الطلبات والاستجابات

- **الرابط الأساسي في Android:** `https://hayyansaffer.mihosting.site/api/v1/` (`NetworkConfig.DEFAULT_PRODUCTION_BASE_URL`).
- **التحويل الداخلي:** يعيد `RihlaAuthCsrfInterceptor.rewriteToIndexRoute()` صياغة كل طلب Retrofit إلى `https://hayyansaffer.mihosting.site/api/v1/index.php?route={path}` بدون تكرار `api/v1/` ومع الحفاظ على معاملات الاستعلام.
- **الاستضافة:** يدعم `.htaccess` المسار النظيف `/api/v1/{route}` ويعيد توجيهه داخليًا إلى `api/v1/index.php?route=$1`. تم اختبار الصيغتين حيًا وتعملان بنفس النتيجة.
- **الغلاف الموحد:**
  - نجاح: `{"success": true, "message": "...", "data": { ... }}`
  - فشل: `{"success": false, "message": "...", "error_code": "...", "details": []}`
  - تم التحقق من معالجة `success: false` حتى عند `HTTP 200` في `RihlaRepository.kt`.

## 2. حالة التوافق حسب المجال

| المجال | التوافق | ملاحظات الاختلاف المكتشفة |
| --- | --- | --- |
| الصحة والتهيئة (`health`, `app/status`, `app/version`) | متوافق | الاستجابة الحية مطابقة، لكن `settings/android-app` الحية أقدم من الكود المحلي وتنقصها بعض الحقول الاختيارية. |
| المصادقة والجلسات (`auth/*`) | متوافق بعد الإصلاح | تم تحديث `api/v1/index.php` إلى `Security::assertCsrfOrBearer()` للعمليات الداعمة لـ Bearer، وإضافة إبطال `api_tokens` في `Auth::logout()`، وإضافة حماية `assertCsrfOrBearer()` على `auth/refresh`. |
| OTP (`auth/otp/*`) | متوافق (معطّل بالإعدادات الحية) | `auth/otp/channels` الحي يعيد `enabled: 0` و`channels: []`. |
| البيانات المرجعية (`countries`, `cities`, `currencies`, `stations`, `companies`, `routes`) | متوافق | `cities` و`stations` تتطلبان `country_id` و`city_id` (422 عند الغياب)، وتطبيق Android يعالج `getCities(null)` بتجميع المدن لكل دولة. |
| الرحلات والمقاعد (`trips/*`) | متوافق بعد الإصلاح | تم إصلاح `getSeatMap()` لاسترجاع `defaultSegmentId` تلقائيًا عند غياب `segmentId` لتجنب `422`، وتم تقليص حقول `ReferenceService::trip()` لإخفاء بيانات العمولات الداخلية. |
| الحجوزات والتذاكر (`bookings/*`, `tickets/*`, `booking-requests`) | متوافق في الكود (غير مختبر بالكتابة الحية) | مسار رفع الإيصال `bookings/{id}/receipt` يقبل `file` في PHP بينما يرسل Android حقولًا إضافية (`payment_channel`, `bank_id`, `reference_number`) يتم تجاهلها بأمان. |
| المسافرون المحفوظون والأجهزة الموثوقة والمنطقة الزمنية (`me/*`, `documents/passport`) | متوافق | جميعها محمية بـ `Security::assertCsrfOrBearer()` و`$auth->requireUser()`. |
| إعدادات CMS والتواصل (`cms/*`, `contact-*`) | متوافق | `cms/settings` الحي يعيد كائنًا عامًا نظيفًا بدون تسريب مفاتيح. |
| WAF / الاستجابة HTML | تم الإصلاح في Android | تمت معالجة صفحة `Security Check Required` (`HTTP 200 text/html`) و`405 Not Allowed` في `RihlaNetworkInterceptors.kt`. |

## 3. فروقات غير معطِّلة يجب متابعتها عند النشر

1. نشر النسخة الأحدث من `includes/AndroidAppSettingsService.php` و`includes/RegistrationSettingsService.php` على الاستضافة لتفعيل الحقول الإضافية (`seat_map_style`, `password_policy`, `allow_guest_browsing`, إلخ).
2. استثناء `/api/v1/*` من تحدي JS في `nginx` على الاستضافة.
3. إصلاح ترميز `site_settings.tagline_ar` في قاعدة البيانات الحية.
