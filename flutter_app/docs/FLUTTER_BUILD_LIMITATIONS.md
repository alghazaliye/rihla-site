# FLUTTER_BUILD_LIMITATIONS — قيود البيئة والاختبارات غير المنفذة

هذا الملف يوثّق **بشفافية تامة** كل ما تم التحقق منه فعليًا، وما لم يكن بالإمكان تنفيذه داخل بيئة Google AI Studio السحابية.

## 1. سبب القيود
بيئة التشغيل المتاحة هي حاوية Linux لبناء تطبيقات Android الأصلية (Java/Gradle/Kotlin)، ولا تتوفر فيها الأدوات التالية:
- **Flutter SDK** (`flutter` غير مثبت).
- **Dart SDK** (`dart` غير مثبت).
- **macOS / Xcode / CocoaPods** (مطلوبة لتشغيل محاكي iOS وتوقيع وبناء تطبيق iPhone/iPad).

## 2. الأوامر والاختبارات التي **لم يتم تنفيذها** هنا
لم يُنفّذ أي من الأوامر التالية، وبالتالي **لا ندّعي نجاحها**:
- `flutter pub get` (حل شجرة الاعتماديات وتوليد `pubspec.lock`).
- `flutter analyze` (التحليل الثابت الكامل بمترجم Dart).
- `flutter test` (تشغيل اختبارات الوحدة والواجهات في `test/unit/` و`test/widget/`).
- `flutter test integration_test/booking_flow_test.dart` (اختبارات التكامل على جهاز/محاكي).
- `flutter build apk` / `flutter build appbundle` (بناء APK/AAB لنظام Android).
- `pod install` و`flutter build ios` (بناء وتوقيع نسخة iOS).
- التحقق البصري الفعلي على أجهزة Android أو iPhone حقيقية أو محاكيات.

## 3. ما تم التحقق منه يدويًا داخل هذه البيئة
تم إجراء مراجعة يدوية وثابتة لملفات المشروع في `/flutter_app/` شملت:
- التحقق من عدم وجود أي ملفات Kotlin (`.kt`/`.kts`) أو Jetpack Compose داخل `/flutter_app/` (ملف `MainActivity.java` بلغة Java القياسية فقط).
- اكتشاف وإصلاح حزمة غير مصرّح بها (`cached_network_image`) في `home_search_screen.dart` واستبدالها بـ `Image.network` المدمج.
- اكتشاف وإصلاح استدعاءات `.firstOrNull` (التي تتطلب `package:collection`) في 5 ملفات وتحويلها إلى عمليات Dart قياسية بدون اعتماديات إضافية.
- اكتشاف وإصلاح دالة `async` داخل `res.fold(...)` في `payment_proof_screen.dart` و6 مواقع سابقة في `hayya_repository.dart`.
- إزالة استيراد غير مستخدم في `passengers_payment_screens.dart` (`booking_models.dart`).
- مطابقة جميع الحزم المستوردة (`import 'package:...'`) مع الحزم المعلنة في `pubspec.yaml`.
- التحقق من عدم وجود أي عناوين تطوير قديمة (`100.88.166.4`, `10.0.2.2`, `localhost`, `rihla.kesug.com`, `:8081`) خارج قائمة الحظر الأمنية في `network_config.dart` واختبارات الوحدة التي تتحقق من رفضها.
- التحقق من عدم وجود أوامر `print(` أو أذونات iOS غير مستخدمة (تمت إزالة `NSCameraUsageDescription` غير المستخدمة).
- **ملاحظة:** المشروع الأصلي Kotlin/Compose في `/app/` والخادم PHP في `/api/` بقيا سليمين دون أي تعديل؛ وآخر تحقق ناجح سابق للأصل كان `compile_applet` و`73/73` اختبار JVM.

## 4. ملاحظات توافق يجب الانتباه لها عند البناء الأول محليًا
1. **`CardTheme` مقابل `CardThemeData` (Flutter 3.29+):**
   - ملف `lib/core/theme/app_theme.dart` يستخدم `CardTheme(...)` المتوافق مع Flutter `3.22–3.28`.
   - في Flutter `3.29+` قد يظهر تحذير أو خطأ يتطلب استبدال `CardTheme(` بـ `CardThemeData(`.
2. **`withOpacity(...)` (Flutter 3.27+):**
   - مستخدمة حاليًا للتوافق العكسي مع Flutter `3.22+`. على Flutter `3.27+` قد تظهر كـ `deprecated_member_use` (البديل الحديث `.withValues(alpha: ...)`).
3. **ملفات التوليد الناقصة في Android/iOS:**
   - تم توفير `android/settings.gradle`, `android/build.gradle`, `android/gradle.properties`, `android/app/build.gradle`, `MainActivity.java`, `AndroidManifest.xml`, `network_security_config.xml`, `styles.xml`, `ios/Podfile`, `ios/Runner/Info.plist`, `ios/Runner/Runner.entitlements`.
   - قبل أول بناء يجب تشغيل `flutter create . --platforms=android,ios` على جهاز المطور (مع مراجعة `git diff` لعدم الكتابة فوق `AndroidManifest.xml` أو `Info.plist` أو `MainActivity.java`) لتوليد `Runner.xcodeproj`, `AppDelegate.swift`, `LaunchScreen.storyboard`, وأيقونات `mipmap/ic_launcher` و`Assets.xcassets`.
4. **مفتاح التوقيع للإنتاج (Android Release):**
   - `android/app/build.gradle` يستخدم مؤقتًا `signingConfigs.getByName("debug")` في `release`. يجب ربط `key.properties` وkeystore إنتاجي قبل الرفع إلى Google Play.
5. **اختبارات التكامل مع الخادم الإنتاجي:**
   - قد يفرض خادم الاستضافة `nginx` تحدي WAF/HTML عند إرسال طلبات كثيفة من عميل غير متصفح؛ تمت مراعاة ذلك في `ApiClient` و`HostingSecurityChallengeException` لكن يلزم اختبار شامل لتدفقات `POST` (تسجيل الدخول، الحجز، رفع الإيصال، الدفع المستضاف، OTP) على حساب اختباري حقيقي.
