# تدقيق المشروع الأصلي وخطة إعادة البناء إلى Flutter

## 1. التقنية والبنية الفعلية للمشروع الأصلي
- **المشروع الأصلي (محتفظ به بالكامل دون أي حذف أو تعديل):** تطبيق Android أصلي بلغة **Kotlin** وواجهة **Jetpack Compose + Material 3**، `namespace = "com.example"`، `applicationId = "com.aistudio.rihla.v2k9mx"`، `versionName = "1.1"` (`versionCode = 2`)، `minSdk = 24`، `targetSdk = 36`.
- **حزمة الشبكة والأمان:** `Retrofit 2` + `OkHttp` + `Moshi`، تخزين جلسات مشفّر عبر `Android Keystore (AES/GCM/NoPadding)` في `EncryptedSessionStore.kt`.
- **الخادم الإنتاجي الفعلي:** PHP 8.2 + MariaDB على `https://hayyansaffer.mihosting.site/api/v1/` (صيغة `index.php?route=...`).
- **الأذونات الفعلية في `AndroidManifest.xml`:** `INTERNET` و`ACCESS_NETWORK_STATE` فقط (لا توجد صلاحية كاميرا لأن التطبيق يولّد QR للتذاكر برمجيًا عبر `QrCodeGenerator.kt` ويتحقق منه عبر API).

## 2. جرد الشاشات (22 مسارًا)
`splash`, `onboarding`, `login`, `register`, `forgot_password`, `otp_verification`, `reset_password`, `home_search`, `trip_results`, `trip_details/{tripId}`, `seat_selection`, `passengers`, `review_payment`, `payment_proof/{bookingId}`, `bookings`, `booking_detail/{bookingId}`, `tickets`, `ticket_detail/{ticketId}`, `account`, `edit_profile`, `settings`, `customer_security`, `saved_passengers`, `support_help`, `notifications`.

## 3. نقاط قوة ومشاكل مرصودة في المشروع الأصلي
- **مكتملة ومستقرة:** البنية متعددة الطبقات، تشفير الجلسات، منع إعادة إرسال `POST bookings` عند فشل CSRF، معالجة تحدي `nginx WAF HTML`، وحل `segment_id` تلقائيًا في خريطة المقاعد، مع اجتياز **73/73** اختبار وحدة محلي.
- **عوائق خارجية ما تزال قائمة:** تحدي `nginx` (`Security Check Required`) على الاستضافة الحية بعد ~30 طلبًا، وعدم توفر بيئة `Flutter/Dart SDK` أو `macOS/Xcode` في حاوية البناء الحالية.

## 4. قرار الحفاظ على المشروع الأصلي
تم إنشاء مشروع Flutter الجديد بالكامل داخل المجلد المستقل `/flutter_app/`، وبقيت ملفات تطبيق Android الأصلي (`app/`) والخادم (`api/`, `includes/`) محفوظة بالكامل دون حذف.
