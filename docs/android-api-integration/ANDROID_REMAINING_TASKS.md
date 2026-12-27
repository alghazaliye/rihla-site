# الأعمال المتبقية بعد تدقيق تكامل Android

1. **إجراء عاجل على الاستضافة (`mihosting.site`):**
   - استثناء المسار `/api/v1/*` من تحدي `nginx` JavaScript (`Security Check Required`) مع اعتماد Rate Limit قياسي يعيد JSON (`429`).
2. **نشر تعديلات PHP المنجزة محليًا على الاستضافة:**
   - رفع `api/v1/index.php`، `includes/Auth.php`، `includes/BookingService.php`، `includes/ReferenceService.php` (إضافة إلى التأكد من تزامن `AndroidAppSettingsService.php` و`RegistrationSettingsService.php` إن كانت أقدم على الاستضافة).
3. **تنفيذ اختبارات دورة العميل الكاملة بحساب اختبار مخصص:**
   - بعد رفع التعديلات واستثناء WAF: إنشاء حساب اختبار -> تسجيل الدخول -> البحث -> المقاعد -> حجز -> إيصال -> تذكرة -> إلغاء -> تحديث الملف الشخصي -> تسجيل الخروج والتحقق من إبطال رمز Bearer في `api_tokens`.
4. **تنظيف بيانات ولوحة التحكم الحية:**
   - إصلاح نص `site_settings.tagline_ar` التالف (`?? ???.. ???? ?????!`).
   - تحديث عنوان لافتة الرئيسية (`settings/android-app/home`) من `"مرحباً بك في رِحلة"` إلى `"هيّا نسافر"`.
   - إزالة أو تعطيل الدولة التجريبية (`id: 4`، `"دولة اختبار نهائية"`) من جدول `countries`.
   - تفعيل وتجربة مزود OTP إن كان مطلوبًا للإنتاج (`auth/otp/channels` يعيد حاليًا `enabled: 0`).
   - تحديث أو حذف المتغير القديم `RIHLA_API_BASE_URL` في لوحة **Secrets** في AI Studio.
5. **تحسينات لاحقة (خارج نطاق هذه الجولة):**
   - التحقق المباشر من استجابة `config/config.php` بعد هدوء WAF.
   - مراجعة إضافة قفل صفّي (`FOR UPDATE`) داخل `sp_booking_create` ضد الحجز المتزامن اللحظي للمقعد نفسه.
   - مراجعة إبقاء ملفات التشخيص المحلية (`check_db_pass.php`, `debug_ertiq_login.php`, `test_ertiq_login.php`, `verify_pass.php`, `apilogin.txt`) خارج حزمة النشر.
