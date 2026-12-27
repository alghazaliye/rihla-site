# FEATURE_PARITY_REPORT — تقرير تكافؤ الميزات مع تطبيق Android الأصلي

| الميزة / الشاشة | Android (Kotlin/Compose) | Flutter (`/flutter_app`) | الحالة |
| --- | --- | --- | --- |
| شاشة البداية وفحص الصحة والإصدار والصيانة | ✅ | ✅ `splash_onboarding_screens.dart` | مكتمل برمجيًا (غير مجرّب تشغيليًا هنا) |
| شاشات التعريف الأولى (Onboarding) | ✅ | ✅ `splash_onboarding_screens.dart` | مكتمل برمجيًا |
| التحديث الإلزامي والاختياري (مع إخفاء مؤقت) | ✅ | ✅ الإلزامي في Splash والاختياري في `home_search_screen.dart` | مكتمل برمجيًا |
| لافتات الرئيسية عن بُعد (`homeBanners`) | ✅ | ✅ `home_search_screen.dart` (`Image.network` + روابط HTTPS آمنة) | مكتمل برمجيًا |
| القائمة الجانبية الديناميكية (`appSections`) | ✅ | ✅ `app_drawer.dart` | مكتمل برمجيًا |
| البحث عن الرحلات + القادمة + الفلترة والترتيب | ✅ | ✅ `home_search_screen.dart`, `trip_results_details_screens.dart` | مكتمل برمجيًا |
| تفاصيل الرحلة + المقاطع + المحطات | ✅ | ✅ `trip_results_details_screens.dart` | مكتمل برمجيًا |
| خريطة المقاعد التفاعلية مع حل `segment_id` | ✅ | ✅ `seat_selection_screen.dart`, `bus_seat_map.dart` | مكتمل برمجيًا |
| بيانات المسافرين (اختيار من المحفوظين + تعبئة من الحساب + حقول ديناميكية + رفع صورة الجواز) | ✅ | ✅ `passengers_payment_screens.dart` | مكتمل برمجيًا |
| مراجعة الحجز + منع التكرار + رفع الإيصال + الدفع المستضاف + تحديث حالة الدفع | ✅ | ✅ `passengers_payment_screens.dart`, `payment_proof_screen.dart` | مكتمل برمجيًا |
| حجوزاتي + تفاصيل الحجز + سياسة الرسوم (`FeePolicy`) + طلب تعديل/إلغاء + التقييم | ✅ | ✅ `bookings_tickets_screens.dart` | مكتمل برمجيًا |
| التذاكر الإلكترونية + عرض QR + التحقق من رمز QR | ✅ | ✅ `bookings_tickets_screens.dart` | مكتمل برمجيًا |
| تسجيل الدخول + إنشاء حساب (مع سياسة كلمة المرور الديناميكية) | ✅ | ✅ `auth_screens.dart` | مكتمل برمجيًا |
| استعادة كلمة المرور + OTP (اختيار القناة + مؤقت إعادة الإرسال) | ✅ | ✅ `auth_screens.dart` | مكتمل برمجيًا |
| تعديل بيانات الحساب + معاينة الصورة + `CustomerSavedProfile` | ✅ | ✅ `notifications_account_settings_screens.dart` | مكتمل برمجيًا |
| الإعدادات (المظهر، اللغة العربية/الإنجليزية RTL، المنطقة الزمنية) | ✅ | ✅ `notifications_account_settings_screens.dart` | مكتمل برمجيًا |
| الإشعارات وتحديدها كمقروءة | ✅ | ✅ `notifications_account_settings_screens.dart` | مكتمل برمجيًا |
| الأمان والجلسات (توثيق البريد، إنهاء جلسة/الجلسات الأخرى، الأجهزة الموثوقة، سجل النشاط) | ✅ | ✅ `security_saved_support_screens.dart` | مكتمل برمجيًا |
| إدارة المسافرين المحفوظين (CRUD كامل) | ✅ | ✅ `security_saved_support_screens.dart` | مكتمل برمجيًا |
| الدعم والأسئلة الشائعة والفروع ونموذج التواصل وصف بلاغات الأخطاء دون اتصال | ✅ | ✅ `security_saved_support_screens.dart`, `error_report_queue.dart` | مكتمل برمجيًا |
| التنقل العميق والعودة بعد تسجيل الدخول (`pendingReturnRoute`) | ✅ | ✅ `app_router.dart`, `app_controller.dart` | مكتمل برمجيًا |
| مشاركة التذكرة / تحميل PDF / مسح QR بالكاميرا | لم يكن يطلب إذن كاميرا | غير مفعّل (التحقق عبر إدخال/لصق الرمز كما في الأصل) | موثّق |
| ملفات توليد المنصات (`Runner.xcodeproj`, `AppIcon`, `ic_launcher`) | موجودة في `/app/` | تتطلب `flutter create .` على جهاز المطور | موثّق في `FLUTTER_BUILD_LIMITATIONS.md` |

> **ملاحظة مهمة:** "مكتمل برمجيًا" يعني أن الكود موجود ومترابط ومراجَع يدويًا، **ولا** يعني أنه تم تجميعه أو اختباره تشغيليًا داخل هذه البيئة لعدم توفر Flutter/Dart/Xcode.
