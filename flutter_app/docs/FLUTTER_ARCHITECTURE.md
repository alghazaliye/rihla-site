# معمارية تطبيق Flutter (HAYYA NSAFFER)

## 1. تنظيم الطبقات (`flutter_app/lib/`)
- **`core/`**
  - `config/network_config.dart`: فرض HTTPS الإنتاجي (`https://hayyansaffer.mihosting.site/api/v1/`)، رفض العناوين القديمة/المحلية (`100.88.166.4`, `10.0.2.2`, `localhost`, `rihla.kesug.com`)، وحل روابط الوسائط بأمان.
  - `network/api_client.dart` و`api_error.dart`: عميل `Dio` موحّد مع Cookie persistence، `X-Device-Id`، `Authorization: Bearer`، التقاط `X-CSRF-Token` وإعادة المحاولة الآمنة (لا يعيد إرسال `POST bookings` أو `/payments/` إطلاقًا)، واعتراض صفحات تحدي `nginx WAF HTML`.
  - `security/secure_session_store.dart`: تخزين آمن عبر `flutter_secure_storage` (Android EncryptedSharedPreferences/Keystore + iOS Keychain).
  - `theme/app_colors.dart` و`app_theme.dart`: Material 3 للوضعين الفاتح والداكن.
  - `utils/formatters.dart` و`validators.dart` و`localization/app_localizations.dart`: تنسيق عربي/إنجليزي لحالات الحجز والدفع والتذاكر.
- **`domain/models/`**: نماذج Dart نقية (`core_models.dart`, `booking_models.dart`, `config_models.dart`).
- **`data/repositories/`**: `hayya_repository.dart` يعزل جميع نداءات API عن واجهة المستخدم.
- **`presentation/`**:
  - `state/`: `AppController` و`BookingFlowController` (`ChangeNotifier` + `Provider` لتجنّب تعقيد codegen).
  - `router/app_router.dart`: `go_router` مع `ShellRoute` لشريط التنقل السفلي الثلاثي (`الرئيسية`, `حجوزاتي`, `حسابي`).
  - `widgets/`: مكونات مشتركة (`TripCard`, `BusSeatMap`, `EmptyStateView`, `ErrorStateView`, `StatusBadge`, `OfflineBanner`, `AppSideDrawer`).
  - `screens/`: جميع شاشات التطبيق منظمة حسب التدفق الوظيفي.

## 2. مبررات اختيار التقنيات
- **`provider` + `go_router` + `dio` + `flutter_secure_storage` + `qr_flutter`**: حزم مستقرة واسعة الاعتماد، لا تحتاج `build_runner`، وتقلل أخطاء التوافق عند التشغيل الأول على Android وiOS.
