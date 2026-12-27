# دليل تكامل API في مشروع Flutter

## 1. عنوان الخادم الإنتاجي وصيغة الطلبات
- **BASE_URL المعتمد:** `https://hayyansaffer.mihosting.site/api/v1/`
- **صيغة المسارات:** `index.php?route={route}` (متوافقة 100% مع الاستضافة والنسخة الأصلية).
- لا تُخزّن أي أسرار أو كلمات مرور أو مفاتيح قاعدة بيانات داخل تطبيق Flutter.

## 2. آلية المصادقة والجلسات
- `Authorization: Bearer <token>` عند تسجيل الدخول (يُخزّن مشفّرًا في Keystore / Keychain).
- حفظ وإرسال كوكيز الجلسة (`rihla_session`) وترويسة `X-Device-Id` (UUID ثابت لكل تثبيت).
- التقاط `X-CSRF-Token` من الترويسات أو جسم `health` وإرساله في الطلبات المعدّلة (`POST`/`PUT`/`PATCH`/`DELETE`).
- إعادة محاولة تلقائية واحدة عند `CSRF_VALIDATION_FAILED` **باستثناء** `POST bookings` ومسارات `/payments/`.

## 3. الحماية من أخطاء الإنتاج
- **تحدي `nginx WAF HTML`:** اعتراض أي استجابة `text/html` تحتوي `Security Check Required` أو `405 Not Allowed` وتحويلها إلى رسالة `RateLimited` واضحة دون انهيار محلل JSON.
- **تحميل الإعدادات على دفعات صغيرة (Waves):** لتفادي تحفيز جدار الحماية عند بدء التشغيل.
- **حل `segment_id` تلقائيًا:** عند استدعاء `getSeatMap(tripId)` بدون `segmentId`، يُجلب `default_segment_id` من `trips/{id}` لتجنب `HTTP 422`.
- **منع التكرار والسباق:** حارس `submittingBooking` و`createdBooking` يمنع إرسال طلب الحجز مرتين، وتوجيه المستخدم فورًا لخريطة المقاعد عند `SEAT_CONFLICT`.
