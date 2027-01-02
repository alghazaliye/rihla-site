# تقرير اعتماد مشروع Flutter نهائيًا ومقارنة المميزات (`docs/FLUTTER_MIGRATION_REPORT_AR.md`)

تاريخ التقرير: 2026-12-29  
المشروع المعتمد: `flutter_app/` (`hayya_nsaffer` — Flutter / Dart)  
المستودع والفرع المستهدف: `https://github.com/alghazaliye/rihla-site.git` (`main`)

---

## 1. ملخص تنفيذي وحالة البيئة

- تم فحص مشروع Flutter الموجود مسبقًا في `flutter_app/` بالكامل (39 ملف Dart داخل `flutter_app/lib/` + اختبارات `flutter_app/test/` + اختبار `flutter_app/integration_test/visual_builder_live_test.dart`).
- لم يتم إنشاء مشروع Flutter جديد، وتم البناء على معمارية `flutter_app/` القائمة (`core/`، `data/`، `domain/`، `presentation/`).
- تم نقل جميع التحسينات المتبقية من تطبيق Kotlin (`app/src/main/java/com/aistudio/rihla/v2k9mx/`) والموقع (`assets/js/app.js`, `assets/css/app.css`) إلى `flutter_app/`:
  1. **بطاقة الرحلة المعتمدة** (بدون عرض اسم الباص أسفل البطاقة + معرض صور `PageView` + مؤشر مقاعد متاح/إجمالي + شارة تغير السعر + شارة التقييم).
  2. **تنسيق الوقت بنظام 12 ساعة (`ص/م` أو `AM/PM`)** في بطاقة الرحلة وتفاصيل الحجز والتذكرة والمشاركة.
  3. **جلب حقل نوع الباص (`bus_type`) ديناميكيًا من الخادم** دون استخدام قيمة ثابتة أو استبداله باسم الباص (`bus_name`).
  4. **خريطة المقاعد المطابقة للموقع (TRS Coach Map)** مع قوالب `32` و`52` مقعدًا، أيقونة عجلة القيادة، اتجاه `LTR` داخل الكابينة، ألوان الموقع الدقيقة (`#00539A`، `#DCE9F8`، `#22C55E`، `#1F9CF0`، `#EF5A94`، `#C3CCD8`، `#5B6672`)، شريط الإحصائيات (`مقاعد الرحلة` / `المتاح الآن` / `المختار`)، وشريط المقاعد المختارة.

### عوائق البيئة السحابية (بكل شفافية)

| العائق | الحالة الفعلية | الإجراء المتخذ |
|---|---|---|
| أداة `flutter` / `dart` | غير مثبتة في بيئة الحاوية (`flutter: not found`) | لم يتم ادعاء نجاح `flutter analyze` أو `flutter test` أو `flutter build apk` — يجب تشغيلها محليًا بالأوامر أدناه. |
| مستودع Git (`.git`) | غير موجود داخل مساحة العمل (`fatal: not a git repository`) | لم يتم إنشاء فرع أو تنفيذ rollback عبر Git. |
| حذف مشروع Kotlin القديم | **لم يتم الحذف عمدًا** | التزامًا بقاعدة عدم حذف Kotlin قبل إثبات جاهزية Flutter، وكذلك حفاظًا على ملفات بناء Android السحابية (`build.gradle.kts`, `settings.gradle.kts`, `app/`). |

---

## 2. جدول مقارنة المميزات الشامل (Kotlin مقابل Flutter)

| الميزة | تطبيق Kotlin (`app/src/main/java/...`) | تطبيق Flutter (`flutter_app/lib/`) | الإجراء المنفَّذ / الحالة |
|---|---|---|---|
| **الصفحة الرئيسية** | `HomeScreen.kt` (بانر، بحث، شركات، رحلات قادمة، درج جانبي) | `home_search_screen.dart` + `app_drawer.dart` + `visual_layout_section.dart` | موجودة ومتفوقة (تدعم Visual Builder والإعلانات والعروض من لوحة التحكم + RTL/LTR + داكن/فاتح). |
| **تسجيل الدخول** | `AuthAndAccountScreen.kt` | `auth_screens.dart` + `auth_widgets.dart` + `google_sign_in_button.dart` + `google_id_token_provider.dart` | موجودة ومتفوقة (كلمة مرور + OTP + تسجيل الدخول عبر Google + تذكر/إدارة الجلسات والأجهزة الموثوقة). |
| **إنشاء الحساب** | `AuthAndAccountScreen.kt` | `auth_screens.dart` (`auth/register`, `auth/registration/identity`, `auth/registration/complete`) | موجودة ومتقدمة (تحقق هوية وOTP وقواعد تسجيل ديناميكية من الخادم). |
| **الرحلات** | `TripsAndBookingsScreens.kt` + `ApprovedTripCard.kt` | `trip_results_details_screens.dart` + `trip_card.dart` | **تم النقل والتحسين**: تطبيق البطاقة المعتمدة (بدون اسم الباص، وقت 12 ساعة `ص/م`، معرض صور، شريط توفر المقاعد). |
| **البحث والتصفية** | `HomeScreen.kt` + `TripsAndBookingsScreens.kt` | `home_search_screen.dart` + `trip_results_details_screens.dart` | موجودة (مدن، تاريخ، ركاب، نوع باص ديناميكي من `companies.bus_types`، فرز حسب الوقت/السعر/المقاعد، تصفية حسب الشركة). |
| **تفاصيل الرحلة** | `TripsAndBookingsScreens.kt` | `trip_results_details_screens.dart` (`TripDetailsScreen`) | موجودة (عرض البطاقة الجديدة، اختيار المقطع `segments`، الخط الزمني لمحطات التوقف `stops`). |
| **اختيار المقاعد** | `SeatSelectionScreen.kt` | `seat_selection_screen.dart` | **تم النقل والتحسين**: إضافة شريط إحصائيات التوفر (إجمالي/متاح/مختار) وشريط المقاعد المختارة مع إمكانية الإزالة السريعة. |
| **خريطة الحافلة** | `SeatSelectionScreen.kt` (TRS Vector) | `bus_seat_map.dart` | **تم النقل بالكامل**: رسم مقاعد TRS عبر `CustomPainter` نقي (بدون مكتبات إضافية)، قوالب `32` و`52` مقعدًا، عجلة قيادة، كابينة `LTR`، ألوان الموقع الدقيقة، تطبيع جنس الراكب (`ذكر`/`أنثى`)، مع الحفاظ على دوال الترقيم والاختبارات. |
| **بيانات المسافرين** | `PassengersPaymentScreen.kt` | `passengers_payment_screens.dart` + `security_saved_support_screens.dart` | موجودة ومتقدمة (حقول ديناميكية من `settings/passenger-fields`، قواعد جواز السفر، أنواع التأشيرة، المسافرون المحفوظون). |
| **الحجوزات** | `TripsAndBookingsScreens.kt` (تبويب حجوزات + إلغاء + تقييم) | `bookings_tickets_screens.dart` (`BookingsScreen` + `BookingDetailScreen`) | **تم التحسين**: عرض المواعيد بنظام 12 ساعة، طلب تعديل/إلغاء، إلغاء مباشر، سياسة الرسوم، وتقييم الرحلة. |
| **الدفع** | `PassengersPaymentScreen.kt` (دفع مستضاف HTTPS / تحويل بنكي) | `passengers_payment_screens.dart` + `payment_proof_screen.dart` | موجودة ومتفوقة (خيارات الدفع من الخادم + الدفع المستضاف + رفع إيصال التحويل `bookings/{id}/receipt`). |
| **التذاكر** | `TripsAndBookingsScreens.kt` | `bookings_tickets_screens.dart` (`TicketsScreen` + `TicketDetailScreen`) | **تم التحسين**: عرض QR محليًا عبر `qr_flutter`، التحقق من QR، مشاركة التذكرة بتنسيق وقت 12 ساعة. |
| **الإشعارات** | `SupportAndInfoScreens.kt` | `notifications_account_settings_screens.dart` | موجودة (قائمة إشعارات، عدد غير المقروء، تعليم كمقروء). |
| **الحساب الشخصي** | `AuthAndAccountScreen.kt` | `notifications_account_settings_screens.dart` + `security_saved_support_screens.dart` | موجودة ومتفوقة (ملف شخصي، صورة حساب، أجهزة موثوقة، جلسات نشطة، نشاط الحساب، لغة `ar/en`، مظهر فاتح/داكن/تلقائي). |
| **الدعم والتواصل** | `SupportAndInfoScreens.kt` | `security_saved_support_screens.dart` | موجودة (فروع، قنوات تواصل، رسائل دعم، صفحات CMS من الخادم). |

---

## 3. الملفات المعدَّلة في `flutter_app/` خلال هذه المهمة

1. `flutter_app/lib/core/utils/formatters.dart`
   - إضافة `BookingFormatters.formatTime12Hour(rawDateTime, isArabic)` (`ص`/`م` أو `AM`/`PM`).
   - إضافة `BookingFormatters.formatTripDate(rawDateTime, isArabic)` مع الحفاظ على الدوال القديمة `formatShortTime` و`formatShortDate`.
2. `flutter_app/lib/domain/models/core_models.dart`
   - إضافة حقول `attendanceTime`, `journeyType`, `routeType`, `tripType`, `pricePreviousAmount`, `priceChangeType`, `recommendationPercent` إلى `TripSummary`.
   - قصر `busClassLabel` على `json['bus_type']` فقط (إزالة الرجوع إلى `bus_name`).
3. `flutter_app/lib/domain/models/booking_models.dart`
   - تطبيع حقل جنس المقعد (`seat_gender` / `occupant_gender` / `gender`) للقيم العربية والإنجليزية (`ذكر`/`أنثى`/`انثى`/`male`/`m`/`female`/`f`).
4. `flutter_app/lib/presentation/widgets/trip_card.dart`
   - إعادة بناء `TripCard` كـ `StatefulWidget` بالبطاقة المعتمدة (معرض صور، شارات المسار والتقييم، شعار/أحرف الشركة، تاريخ محلي، خط زمني بوقت 12 ساعة، مؤشر مقاعد، سعر وشارة تغير السعر، زر `احجز الآن`، زر `تفاصيل الرحلة` بدون عرض `busName`).
   - الحفاظ على توافق اختبار `app_ui_test.dart` (نص `$available مقعد متاح` وارتفاع أقل من 600px واستخراج الأحرف الأولى بطريقة آمنة لـ Unicode بدون الاعتماد على `characters` غير المستورد صراحةً).
5. `flutter_app/lib/presentation/widgets/bus_seat_map.dart`
   - تحويل خريطة المقاعد إلى رسم **TRS المطابق للموقع** باستخدام `CustomPainter` نقي، مع قوالب `32` و`52` مقعدًا وعجلة القيادة وكابينة `LTR` وألوان الموقع، ومنع التجاوز الأفقي للشاشات الصغيرة.
   - الحفاظ على `computeNumberingIndices` و`formatSeatLabel` و`toArabicIndicDigits` المتوقعة من `api_spec_sync_test.dart` ودعم `settings?.seatMap*` و`seatNumbering*`.
6. `flutter_app/lib/presentation/screens/seat_selection_screen.dart`
   - إضافة شريط الإحصائيات (`مقاعد الرحلة` / `المتاح الآن` / `المختار`) وشريط المقاعد المختارة القابلة للإزالة السريعة.
7. `flutter_app/lib/presentation/screens/bookings_tickets_screens.dart`
   - توحيد عرض الأوقات بنظام 12 ساعة في تفاصيل الحجز، تفاصيل التذكرة، ونص المشاركة، وإظهار الموعد داخل بطاقة التذكرة نفسها.
   - إضافة شاشة تحميل `BookingCardSkeletonList`، ومربع تأكيد قبل إلغاء الحجز المباشر، وميزة السحب للتحديث في شاشة التذاكر.
8. `flutter_app/lib/presentation/widgets/common_states.dart`
   - إضافة مكونات تحميل **Skeleton** متحركة بالكامل دون مكتبات إضافية (`SkeletonShimmer`, `SkeletonBox`, `TripCardSkeletonList`, `BookingCardSkeletonList`, `SeatMapSkeleton`) وربطها بشاشات الرئيسية والنتائج والحجوزات والمقاعد.
9. `flutter_app/lib/presentation/router/app_router.dart`
   - إضافة حركات انتقال سلسة متوافقة مع RTL/LTR (`CustomTransitionPage`: تلاشي + انزلاق أفقي ناعم) لجميع الشاشات الفرعية مع إبقاء انتقالات الشريط السفلي فورية.
10. `flutter_app/lib/presentation/screens/notifications_account_settings_screens.dart`
    - ربط `NotificationsScreen` و`AccountScreen` بـ `ListenableBuilder` لتحديث الواجهة فورًا عند تعليم إشعار كمقروء أو تعديل الحساب.
    - إضافة سحب للتحديث وزر تحديث في الإشعارات، عرض صورة الحساب الفعلية من الخادم، سهم اتجاهي صحيح في RTL، ومربع تأكيد قبل تسجيل الخروج.
11. `flutter_app/lib/presentation/screens/passengers_payment_screens.dart`
    - إضافة زر نسخ رقم الحساب البنكي، وزر حذف صورة الإيصال المختارة، وحالة إعادة تحميل عند تعذر جلب قنوات الدفع.
12. `flutter_app/lib/presentation/screens/trip_results_details_screens.dart` و`flutter_app/lib/presentation/screens/home_search_screen.dart`
    - استبدال مؤشرات الدوران البسيطة بشاشات `TripCardSkeletonList`.
13. `README.md`
    - تصحيح قسم المتطلبات ليعكس حزمة Flutter الفعلية (`dio`, `go_router`, `provider`, `flutter_secure_storage`, `qr_flutter`, `google_sign_in`, ...) وربطه بهذا التقرير.

---

## 4. جرد التكامل والمطابقة الفعلية مع الخادم (`api/v1/index.php`)

تمت المطابقة الساكنة بين `flutter_app/lib/data/repositories/hayya_repository.dart` وملف الخادم `api/v1/index.php`:
- إجمالي مواضع الاستدعاء في المستودع: **93 استدعاءً** (`getRoute`/`postRoute`/`putRoute`/`deleteRoute`).
- إجمالي الأزواج المميزة `(HTTP Method, Route)`: **92 زوجًا** ضمن **85 مسارًا مميزًا** — **92 من 92 مطابقة ساكنًا** مع `api/v1/index.php` (**0 مسارات مفقودة**). ملاحظة: مسارا `POST bookings/{id}/payments/hosted` (سطر 952) و`GET payments/attempts/{id}` (سطر 958) يستخدمان صيغة `'#^...(\\d+)...$#'` داخل نص PHP مفرد الاقتباس، وهي تُترجم في PCRE إلى `\d+` صحيحة.
- **ملاحظة مهمّة:** هذه المطابقة **ساكنة فقط** وليست بديلًا عن اختبار التشغيل الحي أمام الخادم.

- **تحقق رفع الملفات (`Multipart`):** تأكيد تطابق اسم الحقل `$_FILES['file']` على الخادم مع `'file'` في Flutter لجميع الرفوعات الثلاثة:
  - `POST auth/me/profile-image` (`hayya_repository.dart:521` ↔ `api/v1/index.php:767`)
  - `POST bookings/{id}/receipt` (`hayya_repository.dart:865` ↔ `api/v1/index.php:1157`)
  - `POST documents/passport` (`hayya_repository.dart:1237` ↔ `api/v1/index.php:2851`)
- **تحقق الإشعارات:** تأكيد تطابق `PUT notifications/{id}/read` (`hayya_repository.dart:990` ↔ `api/v1/index.php:2677`).
- **تحقق الأمان وCSRF:** تأكيد أن `auth/token` يشترط `Security::assertCsrf()` وأن `ApiClient` (`api_client.dart`) يلتقط `X-CSRF-Token` من الترويسة أو جسم الاستجابة ويرفقه تلقائيًا في الطلبات المعدّلة، ويجدّد الرمز تلقائيًا مرة واحدة عند `403 CSRF_VALIDATION_FAILED` مع **منع إعادة إرسال** طلبات إنشاء الحجز `bookings` أو الدفع `/payments/`.
- **تخزين الجلسات:** `SecureSessionStore` يحفظ Bearer Token و`X-CSRF-Token` والكوكيز و`trust_token` و`device_identifier` مشفرة عبر `flutter_secure_storage` (`encryptedSharedPreferences` على Android و`Keychain` على iOS).
- **عدد ملفات الاختبار (مراجعة ساكنة دون تشغيل):** 11 ملف اختبار في `flutter_app/test/` + ملف تكامل واحد في `flutter_app/integration_test/visual_builder_live_test.dart` بإجمالي **111** حالة `test`/`testWidgets`. **لم يُشغَّل أي اختبار منها في هذه البيئة.**

### المسارات المتحقَّق منها ساكنًا:
- **المصادقة والأمان:** `auth/login`, `auth/register`, `auth/token`, `auth/refresh`, `auth/logout`, `auth/otp/channels`, `auth/otp/resend`, `auth/otp/status`, `auth/otp/verify`, `auth/password/reset`, `auth/registration/identity`, `auth/registration/complete`, `auth/google/settings`, `auth/google/status`, `auth/google/login`, `auth/google/register`, `auth/google/link`.
- **الحساب والأجهزة:** `auth/me`, `auth/me/customer-profile`, `auth/me/profile-image`, `auth/me/activity`, `auth/me/sessions`, `auth/me/sessions/{id}/revoke`, `auth/me/sessions/revoke-others`, `auth/me/verification/request`, `me/devices`, `me/devices/status`, `me/devices/trust`, `me/devices/untrust`, `me/passengers`, `me/passengers/{id}`, `documents/passport`, `me/timezone`.
- **الرحلات والمقاعد:** `countries`, `cities`, `companies`, `stations`, `currencies`, `timezones`, `trips/upcoming`, `trips/search`, `trips/{tripId}`, `trips/{tripId}/seats`.
- **الحجوزات والدفع والتذاكر:** `bookings`, `bookings/{bookingId}`, `bookings/{bookingId}/cancel`, `bookings/{bookingId}/receipt`, `bookings/{bookingId}/payments/hosted`, `bookings/{bookingId}/review`, `booking-requests`, `fee-policy`, `payment-options`, `payments/attempts/{attemptId}`, `payments/return`, `tickets`, `tickets/verify/{qrToken}`.
- **الإشعارات والدعم والإعدادات والـ CMS:** `health`, `app/status`, `app/version`, `app/error-reports`, `notifications`, `notifications/{id}/read`, `language/context`, `language/set`, `cms/menus`, `cms/pages`, `cms/pages/{slug}`, `cms/contact-branches`, `contact-channels`, `contact-messages`, `site-settings`, `trip-display-public`, `settings/android-app`, `settings/android-app/home`, `settings/android-app/layouts`, `settings/android-app/media`, `settings/android-app/sections`, `settings/android-app/sync`, `settings/login-methods`, `settings/passenger-fields`, `settings/passport-rules`, `settings/phone-countries`, `settings/registration`, `settings/ticket-template`, `settings/visa-types`.

---

## 5. مراجعة `applicationId` والتوقيع وعوائق البناء قبل الإطلاق

- تطبيق **Kotlin الأصلي (قبل إعادة التسمية)** كان يستخدم: `com.aistudio.hayyansaffer.p7x4qm` (`versionCode = 3`, `versionName = "1.2"`).
- تطبيق **Kotlin الحالي في مساحة العمل (`app/build.gradle.kts`)** يستخدم: `com.aistudio.hayyansaffer.q8m4zr` (`versionCode = 3`, `versionName = "1.2"`, `namespace = "com.aistudio.rihla.v2k9mx"`).
- تطبيق **Flutter الحالي (`flutter_app/android/app/build.gradle` + `pubspec.yaml`)** يستخدم: `com.aistudio.rihla.v2k9mx` (`versionCode = 2`, `versionName = "1.1.0"`).
- **قابلية تحديث النسخة القديمة:** لا يُحدِّث Android النسخة القديمة إلا عند تطابق **`applicationId`** و**مفتاح التوقيع (`SHA-256`)** ورفع **`versionCode`** ليكون أعلى من النسخة المثبتة (مثل `>= 4` عند التحديث فوق `versionCode = 3`).
- **عوائق بناء Release وحالة المعالجة (`flutter_app/`):**
  1. ملف `flutter_app/android/key.properties` ومفتاح التوقيع الإنتاجي الأصلي غير موجودَين حاليًا (الموجود `key.properties.example` و`debug.keystore` الخاص بـ Kotlin debug فقط) — **لا يزال عائقًا** أمام `flutter build apk --release`.
  2. ✅ **تمت المعالجة:** تم توليد أيقونات التشغيل بجميع الكثافات (`mipmap-mdpi` إلى `xxxhdpi`: `ic_launcher.png` و`ic_launcher_round.png`) مع Adaptive Icons و`android:roundIcon` داخل `flutter_app/android/app/src/main/res/`.
  3. ✅ **تمت المعالجة:** عُدّل `NetworkConfig` لدعم HTTP المحلي **فقط في غير `release`** وعبر `--dart-define=HAYYA_ALLOW_LOCAL_HTTP=true` وللعناوين المحلية فقط، مع `src/debug/res/xml/network_security_config.xml` مخصص لـ `debug`.
  4. ✅ **تمت المعالجة (اكتُشف بالاختبار الحي لـ `GET app/version`):** أُضيف `requiresForcedUpdate(...)` و`isUpdateRequired` لمنع قفل النسخة `1.1.0+2` خلف شاشة التحديث الإلزامي عند إرجاع الخادم `min_supported_version: "1.0.0"`.
  5. ملف `.github/workflows/flutter-ci.yml` يحدد `flutter-version: '3.50.4'` وهو أحدث إصدار مستقر فعلي وفق خادم إصدارات Flutter.
  6. **تنبيه قاعدة البيانات:** مجلد `database/migrations/` أصبح فارغًا (تم حذف الملفات الثلاثة السابقة خارج هذه الجلسة)، كما لا يوجد `database/rihla.sql` في اللقطة الحالية.

---

## 6. خطوات التحقق المحلي وإزالة Kotlin بأمان (على جهازك)

تم إعداد الدليل التنفيذي والتقرير النهائي للتحقق العملي (شاملًا نتائج فحص API الحي ومقارنة Kotlin/Flutter وقرار الجاهزية):
- [`docs/FLUTTER_FINAL_VERIFICATION_REPORT_AR.md`](FLUTTER_FINAL_VERIFICATION_REPORT_AR.md)
- [`docs/LOCAL_FLUTTER_VERIFICATION_GUIDE_AR.md`](LOCAL_FLUTTER_VERIFICATION_GUIDE_AR.md)

ملخص الأوامر بالترتيب:

```bash
cd flutter_app
flutter doctor -v
flutter pub get
flutter analyze
flutter test
flutter test integration_test/visual_builder_live_test.dart -d <device_id>
flutter build apk --release
```

> **شرط أساسي:** لا تحذف `app/` أو ملفات Gradle الجذرية (`build.gradle.kts`, `settings.gradle.kts`, `gradle/`, `gradle.properties`, `gradlew`) إلا بعد نجاح جميع الاختبارات والبناء الفعلي والتأكد من التوقيع والتوافق. ولا تحذف `flutter_app/android/` أبدًا.

