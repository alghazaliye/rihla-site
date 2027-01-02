# دليل التحقق المحلي النهائي لمشروع Flutter (`flutter_app/`)

تاريخ الإعداد: 2026-12-29  
المشروع المستهدف: `flutter_app/` (`hayya_nsaffer`)  
المبدأ: **لا يُعد أي اختبار أو بناء «ناجحًا» قبل تشغيله فعليًا على بيئة تتوفر فيها أدوات Flutter وAndroid SDK، ولا يُحذف مشروع Kotlin أو ملفات Gradle الجذرية قبل اجتياز كامل القائمة أدناه.**

---

## 1. ملخص حالة البيئة الحالية

| العنصر | الحالة الفعلية في بيئة التحليل السحابية |
|---|---|
| `flutter` / `dart` | غير مثبتين (`not found`) — لم يُشغّل أي أمر Flutter. |
| `php` | غير مثبت (`not found`) — لم يُشغّل `php -l` ولا خادم محلي. |
| `git` / `.git` | `git` متوفر لكن مجلد `.git` غير موجود داخل مساحة العمل. |
| مشروع Kotlin القديم (`app/`, `build.gradle.kts`, `settings.gradle.kts`, `gradle/`) | **محفوظ بالكامل ولم يُحذف.** |

---

## 2. عوائق مكتشفة قبل البناء المحلي (فحص ساكن)

يجب معالجة المتبقي من هذه النقاط على جهازك قبل أو أثناء تنفيذ أوامر البناء (راجع أيضًا [التقرير النهائي للتحقق العملي](FLUTTER_FINAL_VERIFICATION_REPORT_AR.md)):

1. **✅ تمت المعالجة — أيقونات التشغيل (`@mipmap/ic_launcher` و`@mipmap/ic_launcher_round`) داخل `flutter_app/android/`**:
   - تم توليد جميع الكثافات (`mipmap-mdpi` حتى `xxxhdpi`: `ic_launcher.png` و`ic_launcher_round.png`) مع Adaptive Icons و`ic_hayya_logo.png` والتحقق من سلامة XML وPNG.
2. **غياب ملف التوقيع `flutter_app/android/key.properties` ومفتاح التوقيع الأصلي**:
   - يشترط `flutter_app/android/app/build.gradle` وجود `android/key.properties` مع القيم: `storePassword`, `keyPassword`, `keyAlias`, `storeFile`.
   - **الأثر**: سيتوقف `flutter build apk --release` بخطأ `GradleException: Release keystore is missing. Create android/key.properties before building a release.`
3. **✅ تمت المعالجة — الاختبار المحلي الآمن في `NetworkConfig`**:
   - يدعم `NetworkConfig.sanitizeBaseUrl` الآن HTTP المحلي **في غير `release` فقط** عند تمرير `--dart-define=HAYYA_ALLOW_LOCAL_HTTP=true` وللعناوين المحلية فقط (`localhost`, `127.0.0.1`, `10.0.2.2`, `10.0.3.2`, `::1`) مع ملف `src/debug/res/xml/network_security_config.xml`، بينما يبقى الإنتاج الافتراضي و`release` محصورَين بـ HTTPS فقط.
4. **إصدار Flutter في سير عمل CI**:
   - يشير `.github/workflows/flutter-ci.yml` إلى `flutter-version: '3.50.4'` (وهو أحدث إصدار مستقر فعلي وفق خادم إصدارات Flutter) بينما يطلب `flutter_app/pubspec.yaml` الإصدار `>=3.22.0` وSDK `>=3.4.0 <4.0.0`.
5. **غياب قاعدة بيانات التأسيس وملفات `database/migrations/`**:
   - مجلد `database/migrations/` أصبح فارغًا حاليًا (تم حذف الملفات الثلاثة السابقة خارج هذه الجلسة)، ولا يوجد `database/rihla.sql`؛ لذلك يتطلب التشغيل الكامل لخادم PHP المحلي قاعدة بيانات اختبار جاهزة مسبقًا واستعادة ملفات الترحيل في المستودع.

---

## 3. أوامر التشغيل المحلية بالترتيب

نفّذ الأوامر التالية من جذر المستودع بعد التأكد من توفر Flutter وAndroid SDK:

```bash
cd flutter_app

# 1. فحص البيئة والأدوات وتراخيص Android
flutter doctor -v

# 2. جلب الحزم والاعتماديات المعلنة في pubspec.yaml
flutter pub get

# 3. التحليل الساكن للكود وقواعد flutter_lints
flutter analyze

# 4. تشغيل اختبارات الوحدة والودجت (11 ملف اختبار داخل test/)
flutter test
# (أو مع تفاصيل كل اختبار كما في CI):
# flutter test --reporter expanded

# 5. تشغيل اختبار التكامل (يحتاج جهازًا حقيقيًا أو محاكيًا متصلًا)
# استبدل <device_id> بمعرف الجهاز الظاهر في: flutter devices
flutter test integration_test/visual_builder_live_test.dart -d <device_id>

# اختياري — تفعيل اختبار الشبكة الحي ضد خادم الإنتاج/الاختبار المصرح به:
flutter test integration_test/visual_builder_live_test.dart -d <device_id> \
  --dart-define=HAYYA_E2E_LIVE=true

# 6. بناء حزمة الإنتاج APK (بعد إضافة mipmap/ic_launcher وملف android/key.properties)
flutter build apk --release
```

### مخرجات وملاحظات التحقق
- قبل الخطوة 6، يمكنك تنفيذ `flutter build apk --debug` للتحقق من سلامة البناء دون مفتاح إنتاج.
- مخرج نسخة Release المتوقع:
  `flutter_app/build/app/outputs/flutter-apk/app-release.apk`
- إذا كان الهدف الرفع إلى Google Play، فالموصى به بعد نجاح APK هو:
  `flutter build appbundle --release`
- **ملاحظة**: اختبار `integration_test/visual_builder_live_test.dart` يحتوي 3 اختبارات فقط (أمان الرابط الأساسي، تفسير وعرض حزمة مزامنة Visual Builder محليًا، واختبار مزامنة حي اختياري خلف `HAYYA_E2E_LIVE=true`)؛ أي أن تشغيله لا يغني عن الاختبار العملي اليدوي لبقية الرحلات أدناه.

---

## 4. خطة الاختبار العملي أمام الخادم ولوحة التحكم

اختبر المسارات التالية باستخدام **حساب عميل اختباري وبيانات اختبارية** أمام الخادم ولوحة التحكم (`admin/`):

### أ) المصادقة والحساب الشخصي
- **الإعدادات من لوحة التحكم (`admin/otp_settings.php` و`admin/settings.php`)**:
  - فعّل/عطّل طرق الدخول والتسجيل (`email`, `phone`, `google`) وتأكد أن التطبيق يقرأها من `GET settings/login-methods` ويخفي الطرق المعطلة.
  - جرّب سياسة كلمة المرور وتأكد من مطابقة الرسالة المعروضة لما يقرره `GET settings/registration`.
- **تسجيل الدخول (`POST auth/login` + `POST auth/token` + `POST auth/otp/verify`)**:
  - دخول بكلمة مرور صحيحة (حالة دخول مباشر `200` وحالة تحدي OTP `202` لجهاز جديد).
  - دخول بكلمة مرور خاطئة والتأكد من رسالة خطأ واضحة وعدم مسح الجلسة السابقة بالخطأ.
  - استعادة كلمة المرور عبر OTP ثم تسجيل الدخول بالكلمة الجديدة.
- **إنشاء الحساب (`auth/registration/identity` → `auth/otp/verify` → `auth/registration/complete`)**:
  - التسجيل بالبريد الإلكتروني (مع تجربة ترك الهاتف اختياريًا فارغًا للتأكد من عدم ظهور خطأ 500 على الخادم — راجع الإصلاح في `includes/Auth.php`).
  - التسجيل برقم الهاتف بصيغة E.164 (ومع لوحة مفاتيح عربية إن أمكن).
  - التحقق من منع تكرار البريد/الهاتف (`409 DUPLICATE_EMAIL` / `DUPLICATE_PHONE`).
- **الحساب والأجهزة والجلسات**:
  - تعديل البيانات (`PUT auth/me`) وتحديث صورة الملف الشخصي (`POST auth/me/profile-image` بحقل `file`).
  - عرض الجلسات النشطة (`auth/me/sessions`) وإلغاء جلسة أخرى.
  - التحقق من قائمة الأجهزة الموثوقة (`me/devices`) والمنطقة الزمنية (`me/timezone`).
  - تسجيل الخروج (`POST auth/logout`) والتأكد من مسح التوكن والكوكيز من `SecureSessionStore`.

### ب) البحث والرحلات والمقاعد (أمام `admin/trips.php` و`admin/android_app.php`)
- افتح الرئيسية وتحقق من ظهور عناصر Visual Builder والإعلانات المنشورة من لوحة التحكم عبر `settings/android-app/sync`.
- عدّل بانرًا أو عنصرًا في لوحة التحكم ثم أعد المزامنة وتأكد من ظهوره في التطبيق.
- نفّذ بحثًا بمدينتين مختلفتين وتاريخ ونوع باص، وتأكد من مطابقة الأسعار والمقاعد مع لوحة التحكم.
- افتح تفاصيل الرحلة (`trips/{id}`) وجرّب التبديل بين المقاطع إن وجدت، ثم انتقل لخريطة المقاعد (`trips/{id}/seats`).

### ج) الحجوزات والدفع ورفع الملفات (أمام `admin/bookings.php` و`admin/payment_settings.php`)
- أنشئ حجزًا مع مسافر واحد ثم مع أكثر من مسافر، وتحقق من الحقول الديناميكية (`settings/passenger-fields`) وقواعد الجواز (`settings/passport-rules`).
- تحقّق من **منع تكرار الحجز** عند النقر المزدوج أو انقطاع الاتصال أثناء `POST bookings`.
- تحقّق من حالة **تعارض المقعد (`409 SEAT_CONFLICT`)** عبر حجز نفس المقعد من متصفح الموقع بالتوازي.
- اختبر **الدفع البنكي** (`payment-options` ثم `POST bookings/{id}/receipt` عبر `payment_proof_screen.dart` بحقل `file`) وتأكد من ظهور صورة الإيصال داخل لوحة التحكم (`admin/bookings.php`).
- اختبر **الدفع المستضاف** (`POST bookings/{id}/payments/hosted`) والتحقق من حالة المحاولة (`GET payments/attempts/{id}` و`GET payments/return`).
- اختبر **رفع صورة الجواز** (`POST documents/passport` بحقل `file`).
- اختبر **إلغاء الحجز** (`POST bookings/{id}/cancel`) والتأكد من تحرير المقاعد في لوحة التحكم.
- اختبر **تقييم الرحلة** (`POST bookings/{id}/review`) وطلبات التعديل/الإلغاء (`booking-requests`).

### د) التذاكر والإشعارات
- بعد تأكيد الحجز من لوحة التحكم، افتح شاشة **التذاكر (`GET tickets`)** وتأكد من عرض رمز QR بوضوح على سطح أبيض في الوضعين الفاتح والداكن.
- تحقق من صلاحية QR عبر `GET tickets/verify/{qrToken}` ومن زر المشاركة (التأكد من صحة وقت 12 ساعة في النص المشارك).
- أرسل إشعارًا للمستخدم الاختباري من لوحة التحكم (`admin/notifications.php`)، افتح **الإشعارات (`GET notifications`)**، علّمه كمقروء (`PUT notifications/{id}/read`) وتأكد من تحديث عدّاد غير المقروء وعدم عودته بعد إعادة الفتح.

### هـ) التحقق من رفع الملفات (الأمان والأداء)
- جرّب رفع صورة صالحة (JPG/PNG) بحجم طبيعي لكل من: صورة الحساب، إيصال التحويل، صورة الجواز.
- جرّب ملفًا غير صالح أو كبير الحجم للتأكد من ظهور رسالة خطأ واضحة من الخادم دون انهيار التطبيق.
- تحقق من رفض النقر على الإرسال بدون اختيار صورة إيصال.

---

## 5. قائمة التحقق من الواجهة والجودة (RTL/LTR، المقاعد، الوقت، أخطاء API)

### أ) اتجاه RTL / LTR والمظهر
- [ ] العربية افتراضيًا باتجاه `RTL` في جميع الشاشات والأدراج والحوارات وحقول الإدخال.
- [ ] التبديل إلى الإنجليزية (`en`) يحوّل الاتجاه إلى `LTR` دون تداخل أيقونات أو أسهم مع النصوص.
- [ ] الأسهم الاتجاهية (الرجوع/التالي) تنعكس بشكل صحيح عند التبديل بين `RTL` و`LTR`.
- [ ] النصوص العربية الطويلة وأسماء الشركات والمدن لا تتسبب في `RenderFlex overflow` على شاشة بعرض 360dp.
- [ ] المظهر الداكن والفاتح واضح التباين، مع بقاء خلفية رمز QR بيضاء دائمًا.
- [ ] لوحة المفاتيح لا تحجب أزرار الإرسال في شاشات الدخول والتسجيل وبيانات المسافرين.

### ب) خريطة المقاعد (`flutter_app/lib/presentation/widgets/bus_seat_map.dart`)
- [ ] اتجاه كابينة الباص داخل الخريطة `LTR` دائمًا حتى عندما تكون واجهة التطبيق `RTL`.
- [ ] قوالب `32` و`52` مقعدًا تعرض الصفوف وعجلة القيادة دون تجاوز أفقي.
- [ ] الألوان مطابقة للمرجع: متاح `#DCE9F8`، مختار `#22C55E`، محجوز/مشغول `#C3CCD8`، ذكر `#1F9CF0`، أنثى `#EF5A94`، غير متاح `#5B6672`.
- [ ] تطبيع جنس الراكب يعمل للقيم العربية والإنجليزية (`ذكر`/`أنثى`/`انثى`/`male`/`m`/`female`/`f`).
- [ ] عدادات الشريط العلوي (`مقاعد الرحلة` / `المتاح الآن` / `المختار`) تتحدث فور النقر على المقعد.
- [ ] إزالة مقعد من شريط المقاعد المختارة تحدّث الخريطة والسعر الإجمالي فورًا.
- [ ] منع تجاوز الحد الأقصى للمقاعد المختارة وفق عدد الركاب المطلوب.

### ج) تنسيق الوقت والتاريخ (`flutter_app/lib/core/utils/formatters.dart`)
- [ ] جميع أوقات المغادرة والوصول والحضور تظهر بنظام 12 ساعة (`ص/م` بالعربية و`AM/PM` بالإنجليزية) في: بطاقة الرحلة، تفاصيل الحجز، بطاقة التذكرة، وتفاصيل التذكرة.
- [ ] وقت منتصف الليل (`00:xx`) يظهر `12:xx ص` / `12:xx AM`، ووقت الظهيرة (`12:xx`) يظهر `12:xx م` / `12:xx PM`.
- [ ] التواريخ في بطاقة الرحلة وتفاصيل التذكرة تظهر بصيغة عربية/إنجليزية مقروءة ومتسقة مع المنطقة الزمنية للمستخدم.
- [ ] نص مشاركة التذكرة يعرض الوقت بنظام 12 ساعة دون تكرار أو فراغات مشوّهة.

### د) أخطاء API والأمان
- [ ] عند انقطاع الشبكة يظهر شريط عدم الاتصال (`OfflineBanner`) أو رسالة خطأ عربية واضحة مع زر إعادة المحاولة.
- [ ] عند `401` (انتهاء الجلسة) يتم توجيه المستخدم لتسجيل الدخول بوضوح دون فقدان غير متوقع.
- [ ] عند `403 CSRF_VALIDATION_FAILED` يتم تجديد CSRF من `health` وإعادة المحاولة مرة واحدة للمسارات الآمنة فقط، **ودون إعادة إرسال** طلبات `bookings` أو `/payments/`.
- [ ] عند `409 SEAT_CONFLICT` تظهر رسالة واضحة وتُحدَّث خريطة المقاعد.
- [ ] عند `422` تظهر رسالة الخطأ الفعلية من `error_code` / `message` القادمة من الخادم.
- [ ] عند تحدي WAF بصيغة HTML (`Security Check Required` / `nginx`) يعرض التطبيق رسالة `WAF_CHALLENGE` العربية دون انهيار محلل JSON.
- [ ] التأكد من عدم طباعة `Authorization` أو `Cookie` أو `X-CSRF-Token` في السجلات.

---

## 6. التحقق من هوية التطبيق (`applicationId`) والتوقيع وقابلية التحديث

### مقارنة القيم الحالية من الملفات الفعلية على القرص

| المكوّن | الملف | `namespace` | `applicationId` | `versionCode` | `versionName` |
|---|---|---|---|---|---|
| **Flutter (`flutter_app/`)** | `flutter_app/android/app/build.gradle` + `pubspec.yaml` | `com.aistudio.rihla.v2k9mx` | `com.aistudio.rihla.v2k9mx` | `2` | `1.1.0` |
| **Kotlin (الأصلي قبل إعادة التسمية)** | موثق في `docs/FLUTTER_MIGRATION_REPORT_AR.md` | `com.aistudio.rihla.v2k9mx` | `com.aistudio.hayyansaffer.p7x4qm` | `3` (سابقًا) | `1.2` |
| **Kotlin (الحالي في مساحة العمل)** | `app/build.gradle.kts` | `com.aistudio.rihla.v2k9mx` | `com.aistudio.hayyansaffer.q8m4zr` | `3` | `1.2` |

### شروط تحديث النسخة القديمة دون فقدان بيانات المستخدمين
لا يسمح نظام Android بتحديث تطبيق مثبت فوق نفسه إلا بتحقق **الشروط الثلاثة معًا**:
1. **تطابق `applicationId` حرفيًا** مع التطبيق المثبت مسبقًا على أجهزة المستخدمين.
   - بالوضع الحالي، يملك مشروع Flutter معرفًا مختلفًا عن Kotlin (`com.aistudio.rihla.v2k9mx` مقابل `com.aistudio.hayyansaffer.p7x4qm` أو `com.aistudio.hayyansaffer.q8m4zr`)، لذلك سيُثبَّت كتطبيق **منفصل** بجانب القديم ما لم يُوحَّد المعرف.
   - **قرار مطلوب من المالك قبل Release**: حدد أي `applicationId` هو المنشور فعليًا للمستخدمين (إن وجد)، ووحّده في `flutter_app/android/app/build.gradle` قبل التوقيع والنشر.
2. **تطابق شهادة التوقيع (Release Keystore)**:
   - ملف `debug.keystore` الموجود في جذر المستودع خاص ببناء **التطوير (Debug) فقط** في بيئة Kotlin، ولا يصلح كتوقيع إنتاج.
   - يجب استخدام **نفس ملف Keystore الإنتاجي** (`.jks`) وبياناته داخل `flutter_app/android/key.properties`، والتحقق من بصمة `SHA-256` عبر:
     ```bash
     keytool -list -v -keystore /path/to/your-release.jks -alias rihla-upload
     ```
   - ومقارنة البصمة ببصمة APK/AAB المثبت سابقًا:
     ```bash
     apksigner verify --print-certs path/to/old-app.apk
     ```
   - لا ترفع `key.properties` أو `.jks` إلى GitHub أبدًا.
3. **رفع `versionCode` ليكون أكبر صراحةً** من النسخة المثبتة سابقًا:
   - النسخة الحالية في `flutter_app/pubspec.yaml` هي `1.1.0+2` (`versionCode = 2`)، وهي **أقل** من `versionCode = 3` في تطبيق Kotlin!
   - إذا كان Flutter سيُثبَّت كتحديث فوق نسخة `versionCode = 3`، فيجب رفع النسخة في `pubspec.yaml` (مثل `1.3.0+4` أو أعلى) وتمرير/تحديث القيم في `flutter_app/android/app/build.gradle` (`local.properties` أو القيم الافتراضية).

---

## 7. جدول حالة الإنجاز والتمييز بين المنفذ والمراجع والمختبر

| المجال / العنصر | منفّذ برمجيًا | مراجَع ساكنًا | مختبَر فعليًا (تشغيل) | لم يُختبر بعد | الأدلة / الملاحظات |
|---|---|---|---|---|---|
| هيكل `flutter_app/lib/` (39 ملف Dart) | ✅ | ✅ (جزئيًا للوحدات الأساسية) | ❌ | ✅ | لم يتوفر `flutter`/`dart` في البيئة السحابية. |
| مطابقة مسارات API (`hayya_repository.dart` ↔ `api/v1/index.php`) | ✅ | ✅ (92/92 زوج `method+route` ضمن 85 مسارًا مميزًا) | ❌ | ✅ | تم التحقق آليًا من الملفين على القرص؛ لم يُشغّل أمام خادم حي. |
| رفع الملفات الثلاثة بحقل `file` (`profile-image`, `receipt`, `passport`) | ✅ | ✅ | ❌ | ✅ | مطابق لـ `$_FILES['file']` في `api/v1/index.php` أسطر 767، 1157، 2851. |
| حماية CSRF + منع إعادة إرسال `bookings` و`/payments/` | ✅ | ✅ | ❌ | ✅ | مراجع في `api_client.dart`؛ لم يُختبر حيًا. |
| معالجة تحدي WAF (`Security Check Required` / `nginx`) | ✅ | ✅ | ❌ | ✅ | يحتاج تجربة فعلية أمام الاستضافة. |
| بطاقة الرحلة المعتمدة ووقت 12 ساعة (`trip_card.dart`, `formatters.dart`) | ✅ | ✅ | ❌ | ✅ | لم تُلتقط لقطات شاشة من محاكي/جهاز. |
| خريطة المقاعد TRS (`bus_seat_map.dart`: `32`/`52`، `LTR`، ألوان) | ✅ | ✅ | ❌ | ✅ | مراجع وجود القوالب و`Directionality(ltr)` و`CustomPainter`؛ غير مجرّب بصريًا/لمسيًا. |
| التبديل RTL/LTR والمظهر الفاتح/الداكن (`main.dart`) | ✅ | ✅ | ❌ | ✅ | يدعم `Locale('ar')`/`Locale('en')` و`ThemeMode`. |
| تسجيل الدخول بـ Google (`google_sign_in` + `FlutterFragmentActivity`) | ✅ | ✅ | ❌ | ✅ | يتطلب إعداد OAuth/SHA-1 واختبارًا على جهاز حقيقي. |
| اختبارات الوحدة والودجت (11 ملفًا / 111 حالة اختبار) | ✅ | ➖ (تم حصر الملفات والعدد فقط) | ❌ | ✅ | لم يُشغَّل `flutter test`. |
| اختبار التكامل (`visual_builder_live_test.dart`) | ✅ | ✅ | ❌ | ✅ | يغطي Visual Builder فقط؛ لم يُشغَّل على جهاز. |
| أيقونات التشغيل `mipmap/ic_launcher` في `flutter_app/android/` | ❌ مفقودة | ✅ (تم اكتشاف النقص) | ❌ | ✅ | يجب إضافتها قبل `flutter build apk`. |
| مفتاح التوقيع الإنتاجي `flutter_app/android/key.properties` | ❌ غير موجود | ✅ (مراجع `build.gradle`) | ❌ | ✅ | عائق مباشر أمام `flutter build apk --release`. |
| توحيد `applicationId` ورفع `versionCode` للتحديث | ❌ لم يُقرَّر بعد | ✅ | ❌ | ✅ | اختلاف واضح بين Flutter (`v2k9mx`, `+2`) وKotlin (`p7x4qm`/`q8m4zr`, `3`). |
| حذف مشروع Kotlin القديم وملفات Gradle الجذرية | ➖ مؤجَّل عمدًا | ➖ | ➖ | ➖ | **ممنوع** قبل اجتياز الاختبارات والبناء والتوقيع. |

---

## 8. شرط الانتقال إلى حذف مشروع Kotlin القديم

لا يُنفَّذ حذف `app/` أو ملفات Gradle الجذرية إلا بعد تحقق جميع البنود التالية على جهازك:
- [ ] نجاح `flutter doctor -v` دون أخطاء قاتلة لـ Android.
- [ ] نجاح `flutter pub get` و`flutter analyze` بدون أخطاء.
- [ ] نجاح `flutter test` بنسبة 100%.
- [ ] إضافة `mipmap/ic_launcher` وملف `flutter_app/android/key.properties` الصحيح.
- [ ] حسم `applicationId` ومطابقة بصمة التوقيع `SHA-256` ورفع `versionCode`.
- [ ] نجاح `flutter build apk --release` وتثبيت النسخة وتجربتها عمليًا أمام الخادم ولوحة التحكم.
- [ ] التأكد من عدم الحاجة إلى بناء مشروع Gradle الجذري في Google AI Studio قبل إزالته.
