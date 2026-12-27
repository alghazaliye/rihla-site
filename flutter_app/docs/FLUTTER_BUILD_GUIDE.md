# FLUTTER_BUILD_GUIDE — دليل البناء والاختبار على Windows وmacOS

جميع الأوامر التالية تُنفَّذ من داخل المجلد `flutter_app/`.

---

## 1. المتطلبات الأساسية
- **Flutter SDK** (`>=3.22.0`, مستقر Stable) مع **Dart** (`>=3.4.0 <4.0.0`).
- **Android Studio** + Android SDK (API 34/35) + JDK 17 (لنظام Android).
- **macOS + Xcode + CocoaPods** (مطلوب فقط لبناء وتشغيل iOS).

---

## 2. أوامر الإعداد والتحقق (Windows — PowerShell)

```powershell
cd flutter_app

# 1) فحص البيئة
flutter doctor

# 2) استكمال ملفات القالب الناقصة (الأيقونات / LaunchScreen) إن لزم
# تحذير: راجع التغييرات بعد الأمر حتى لا يُستبدل AndroidManifest.xml أو Info.plist أو MainActivity.java
flutter create . --platforms=android

# 3) جلب الاعتماديات
flutter pub get

# 4) التحليل الثابت
flutter analyze

# 5) تشغيل اختبارات الوحدة والواجهات
flutter test
```

### بناء Android (Windows — PowerShell)
```powershell
# APK للتجربة السريعة (Debug)
flutter build apk --debug

# APK للإصدار (Release - مع تحديد الخادم الإنتاجي صراحةً اختياريًا)
flutter build apk --release --dart-define=API_BASE_URL=https://hayyansaffer.mihosting.site/api/v1/

# حزمة Google Play (AAB)
flutter build appbundle --release --dart-define=API_BASE_URL=https://hayyansaffer.mihosting.site/api/v1/
```
المخرجات:
- `build\app\outputs\flutter-apk\app-release.apk`
- `build\app\outputs\bundle\release\app-release.aab`

---

## 3. أوامر الإعداد والتحقق (macOS — Terminal)

```bash
cd flutter_app

# 1) فحص البيئة
flutter doctor

# 2) استكمال ملفات القالب الناقصة (Xcode project, AppIcon, LaunchScreen) عند الحاجة
# تحذير: احتفظ بنسخة من ios/Runner/Info.plist وandroid/app/src/main/AndroidManifest.xml وMainActivity.java
flutter create . --platforms=android,ios

# 3) جلب الاعتماديات
flutter pub get

# 4) تثبيت CocoaPods لـ iOS
cd ios
pod install --repo-update
cd ..

# 5) التحليل الثابت
flutter analyze

# 6) تشغيل اختبارات الوحدة والواجهات
flutter test
```

### بناء Android وiOS (macOS — Terminal)
```bash
# Android APK / AAB
flutter build apk --release --dart-define=API_BASE_URL=https://hayyansaffer.mihosting.site/api/v1/
flutter build appbundle --release --dart-define=API_BASE_URL=https://hayyansaffer.mihosting.site/api/v1/

# iOS للتجربة على محاكي iPhone
flutter build ios --simulator

# iOS للإصدار (يتطلب حساب Apple Developer وتوقيع داخل Xcode)
flutter build ipa --release --dart-define=API_BASE_URL=https://hayyansaffer.mihosting.site/api/v1/
```

---

## 4. اختبارات التكامل على جهاز/محاكي حقيقي
```bash
flutter test integration_test/booking_flow_test.dart
```

## 5. قائمة تحقق سريعة قبل النشر للإنتاج
1. إذا كنت تستخدم **Flutter 3.29+** وظهر خطأ في `app_theme.dart` عند `CardTheme(`، استبدلها بـ `CardThemeData(`.
2. أضف أيقونات التطبيق المخصصة (`mipmap-*/ic_launcher.png` و`Assets.xcassets/AppIcon.appiconset`).
3. أنشئ مفتاح توقيع Release (`upload-keystore.jks`) واربطه بـ `android/key.properties` بدل توقيع `debug` المؤقت في `android/app/build.gradle`.
4. راجع `FLUTTER_BUILD_LIMITATIONS.md` قبل البدء بالاختبار على الأجهزة الحقيقية.
5. لا تُدخل أي مفاتيح API خاصة بالخادم داخل التطبيق؛ التطبيق يتصل حصريًا عبر `https://hayyansaffer.mihosting.site/api/v1/`.
