# FLUTTER_REMAINING_TASKS — المهام المتبقية على جهاز المطور

لا توجد شاشة رئيسية أو مسار API أساسي من التطبيق الأصلي متروك دون تنفيذ داخل `/flutter_app/lib/`. المتبقي يتعلق ببيئة البناء المحلية والاعتماد النهائي:

1. **توليد ملفات المنصات والأيقونات المحلية**
   - تشغيل `flutter create . --platforms=android,ios` (دون الكتابة فوق `AndroidManifest.xml`, `Info.plist`, `MainActivity.java`, `network_security_config.xml`).
   - إضافة أيقونات التطبيق (`mipmap-*/ic_launcher.png` و`ios/Runner/Assets.xcassets/AppIcon.appiconset`).
2. **تشغيل التحليل والاختبارات فعليًا**
   - `flutter pub get`
   - `flutter analyze` (وإصلاح أي تحذير خاص بإصدار Flutter المثبّت، مثل `CardTheme` → `CardThemeData` على Flutter `3.29+` أو `withOpacity` → `withValues`).
   - `flutter test`
3. **إعداد توقيع الإصدار**
   - إنشاء `upload-keystore.jks` وملف `android/key.properties` لـ Android.
   - إعداد Bundle ID والشهادات وProvisioning Profiles داخل Xcode لـ iOS.
4. **اختبار شامل أمام الخادم الإنتاجي**
   - التحقق من جميع التدفقات على أجهزة حقيقية: البحث، اختيار المقعد، `POST bookings`، رفع الإيصال، رفع صورة الجواز، الدفع المستضاف، OTP مع مؤقت الإعادة، التقييم وطلبات التعديل/الإلغاء، ومزامنة الإعدادات والمنطقة الزمنية.
5. **ملاحظات اختيارية مستقبلية**
   - مسح QR بالكاميرا (إذا طُلب لاحقًا — يتطلب إضافة إذن الكاميرا وحزمة `mobile_scanner`).
   - إشعارات Push (Firebase Messaging) وتصدير التذكرة كملف PDF أو صورة للمشاركة.
