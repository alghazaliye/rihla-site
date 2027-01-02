# التقرير النهائي للتحقق العملي وجاهزية الإطلاق — مشروع رِحلة Flutter (`flutter_app/`)

تاريخ التقرير: 2026-12-29  
المشروع المستهدف: `flutter_app/` (`hayya_nsaffer` — Flutter / Dart)  
الخادم الحي المختبَر (قراءة فقط): `https://hayyansaffer.mihosting.site/api/v1/index.php?route=...`

> **قرار الجاهزية للإطلاق: غير جاهز للإطلاق بعد (`NOT READY FOR RELEASE`)**  
> تم معالجة 3 عوائق برمجية/موارد مهمة فعليًا (أيقونات التشغيل لجميع الكثافات + Adaptive Icons، عزل HTTP المحلي لبيئة `debug` فقط، وإصلاح قفل التحديث الإلزامي الخاطئ عند الإقلاع)، وتم تنفيذ **اختبارات API حية للقراءة فقط** أمام خادم الإنتاج. ومع ذلك، **لم يُشغّل أي من `flutter analyze` أو `flutter test` أو `integration_test` أو `flutter build apk --release`** لعدم تثبيت Flutter/Dart/PHP في هذه البيئة، كما لا يتوفر مفتاح التوقيع الإنتاجي الأصلي (`key.properties` / `.jks`) ولم يُحسم `applicationId` الموحد للترقية.  
> **يُمنع حذف مشروع Kotlin (`app/`) أو ملفات Gradle الجذرية.**

---

## 1. حالة بيئة التنفيذ وتجهيزها

| الأداة / المورد | الحالة الفعلية | الملاحظة |
|---|---|---|
| `flutter` | **غير مثبت** | رغم وجود `/opt/flutter/bin` في `PATH`، المجلد غير موجود فعليًا. |
| `dart` | **غير مثبت** | غير متوفر في النظام. |
| `php` | **غير مثبت** | لم يُشغّل `php -l` ولا خادم PHP محلي. |
| `java` / `javac` | متوفر (`OpenJDK 21.0.13.1`) | جاهز. |
| `gradle` | متوفر (`9.3.1`) | جاهز. |
| Android SDK | متوفر (`android-36`, `36.1`, `37.0`) | `build-tools/36.0.0` و`37.0.0` متوفران، وكذلك `apksigner` في `/opt/android/sdk/build-tools/36.0.0/apksigner`. |
| `adb` | متوفر (`1.0.41`) | **لا توجد أجهزة أو محاكيات متصلة** (`List of devices attached` فارغة). |
| `keytool` | متوفر (`21.0.13.1`) | استُخدم لفحص البصمة العامة لـ `debug.keystore` فقط. |
| ImageMagick `convert` | متوفر (`6.9.11-60`) | استُخدم فعليًا لتوليد جميع أيقونات Android بجميع الكثافات والتحقق من headers وalpha. |
| `python3` / `curl` | متوفران | استُخدما لتنفيذ اختبارات API الحية للقراءة فقط وفحص XML وDart. |
| إصدار Flutter في CI | `3.50.4` (أحدث stable حقيقي مؤكد من خادم Flutter الرسمي) | متوافق مع شرط `flutter_app/pubspec.yaml` (`>=3.22.0` / Dart `>=3.4.0 <4.0.0`)، لكن تحميل حزمة `flutter_linux_3.50.4-stable.tar.xz` بحجم **1.52 GB** بسرعة `~5.1 MB/s` (~5 دقائق تحميل + فك ضغط Python `lzma` بطيء) غير عملي ضمن دورة الحاوية الواحدة. |
| لم يتم تغيير إصدارات الحزم | ✅ | بقي `flutter_app/pubspec.yaml` كما هو دون أي تعديل على الاعتماديات. |

---

## 2. الاختبارات المنفَّذة فعليًا ونتائجها

### أ) اختبارات API الحية أمام الخادم (`https://hayyansaffer.mihosting.site/api/v1/index.php`) — **قراءة فقط**

> **أمان:** لم تُنشأ أي حسابات أو حجوزات أو تغييرات على خادم الإنتاج، ولم تُطبع أي كوكيز أو رموز CSRF أو أرقام حسابات بنكية في هذا التقرير.

| المجموعة / المسار | HTTP | الحالة | الملاحظات والأدلة الفعلية |
|---|---:|---|---|
| `GET health` | `200` | ✅ نجح | أعاد `success: true`, `service: "bus-booking-api"`, `version: "v1"`, `csrf_token`, وكوكي `rihla_session` بخواص `secure; HttpOnly; SameSite=Lax`. |
| `GET app/status` | `200` | ✅ نجح | `config_revision: 1`, `maintenance_mode: false`, `app_name: "هيّا نسافر"`, `trusted_device_policy` مفعّلة (`trust_days: 30`, `session_days: 30`, `require_otp_new_device: 1`). |
| `GET app/version` | `200` | ⚠️ **كشف خللًا خطيرًا** | أعاد `update_type: "forced"`, `force_update: true`, `latest_version: "1.0.0"`, `latest_build_number: 1`, `min_supported_version: "1.0.0"`, `min_build_number: 1`, `update_url: ""`, `apk_signer_sha256: ""` — **تم إصلاح القفل الخاطئ في Flutter أدناه**. |
| `GET settings/login-methods` | `200` | ✅ نجح | `default_method: "email"`, `email_login_enabled: 1`, `phone_login_enabled: 1`, `google_login_enabled: 0`. |
| `GET settings/registration` | `200` | ✅ نجح | `full_name_required: 1`, `email_required: 1`, `phone_required: 1`, `username_enabled: 0`, `password_min_length` مضبوط. |
| `GET auth/google/settings` | `200` | ⚠️ غير مفعّل | `enabled: false`, `web_client_id` غير مهيأ على الخادم الحي. |
| `GET auth/otp/channels` | `200` | ✅ نجح | `enabled: 1`, `default_channel: "whatsapp"`, `code_length: 6`, `ttl_minutes: 5`, `resend_after_seconds: 60`, `max_attempts: 5`, والقنوات داخل `settings.channels` (`whatsapp`, `sms`, `email`) بينما `data.channels` فارغة `[]`؛ Flutter يقرأ `data['settings']` بشكل صحيح (`hayya_repository.dart:1274`). |
| `GET settings/android-app` | `200` | ✅ نجح | أعاد 53 مفتاحًا تشمل جميع إعدادات `seat_map_*` و`seat_numbering_*` (`seat_map_template: "web_like"`, `orientation: "portrait"`, `max_columns: 4`, `seat_numbering_format: "arabic"`). |
| `GET settings/android-app/home`, `/layouts`, `/media`, `/sections`, `/sync` | `200` | ✅ نجح | `/sync` أعاد `config_revision: 1`, `layouts: 0`. |
| `GET settings/passenger-fields`, `/passport-rules`, `/phone-countries`, `/visa-types`, `/ticket-template` | `200` | ✅ نجح | `passenger-fields`: 8 حقول؛ `visa-types`: 4؛ `passport-rules`: `general` + `by_country`؛ `ticket-template`: قالب نشط. |
| `GET countries` | `200` | ✅ نجح | 4 دول: اليمن (`8` مدن)، السعودي (`6` مدن)، الإمارات (`0` مدن)، دولة اختبار نهائية (`1` مدينة). |
| `GET cities` (بدون `country_id`) / `GET stations` (بدون `city_id`) | `422` | ✅ سلوك متوقع | أعاد `VALIDATION_ERROR` بنسق JSON قياسي. |
| `GET companies`, `currencies`, `timezones` | `200` | ✅ نجح | `companies[0]` يحتوي `bus_types`. |
| `GET trips/upcoming` | `200` | ✅ نجح | أعاد رحلتين (`count=2`)؛ `sample_trip` يحتوي `bus_type: "VIP"`, `departure_at`, و`price_change_type`. |
| `GET trips/80` | `200` | ✅ نجح | أعاد تفاصيل الرحلة (`segments: 1`, `stops: 2`, `segment_id: 6`). |
| `GET trips/80/seats?segment_id=6` | `200` | ✅ نجح | أعاد **52 مقعدًا** داخل `data.items`؛ المفاتيح: `id`, `seat_code`, `seat_row`, `column_code`, `seat_type`, `seat_is_available`, `is_booked`, `seat_gender`. Flutter يقبل `seats` و`items` (`hayya_repository.dart:703`). |
| `GET trips/80/seats` (بدون `segment_id`) | `422` | ✅ سلوك متوقع | `VALIDATION_ERROR`: `معرّف المسار الفرعي مطلوب.` |
| `GET payment-options` | `200` | ✅ نجح | `banks: 1`, `allow_bank_transfer: 1`, `allow_company_payment: 1`, `allow_agent_payment: 1`, `gateway.providers` موجودة، `tax.enabled: 0`. |
| `GET site-settings`, `trip-display-public`, `language/context`, `cms/menus`, `cms/pages` (`7`), `cms/contact-branches`, `contact-channels` | `200` | ✅ نجح | استجابات JSON صحيحة بدون تحدي WAF. |
| `GET fee-policy` (بدون مصادقة) | `401` | ✅ محمي | `UNAUTHORIZED`. |
| `GET auth/me` (بدون مصادقة) | `401` | ✅ محمي | `AUTH_REQUIRED`. |
| `GET bookings`, `tickets`, `notifications`, `me/devices`, `auth/me/sessions` (بدون مصادقة) | `401` | ✅ محمي | `UNAUTHORIZED`. |
| `GET nonexistent-route-check-xyz` | `404` | ✅ محمي | `NOT_FOUND`: `المسار المطلوب غير موجود.` |
| `POST auth/token` (بدون `X-CSRF-Token`) | `403` | ✅ محمي | `CSRF_VALIDATION_FAILED`. |

> **ملاحظة:** لم يتبقَّ مسار عام واحد أظهر تحدي WAF بصيغة HTML عند إرسال `Accept: application/json`.

### ب) اختبارات Flutter / Android / التفاعلية (لم تُنفَّذ في هذه البيئة)

| الاختبار المطلوب | الحالة | السبب |
|---|---|---|
| `flutter doctor -v` | ❌ لم يُنفَّذ | Flutter غير مثبت في الحاوية. |
| `flutter pub get` | ❌ لم يُنفَّذ | Flutter غير مثبت في الحاوية. |
| `flutter analyze` | ❌ لم يُنفَّذ | Flutter/Dart غير مثبتين. |
| `flutter test` (11 ملفًا / 111 اختبارًا) | ❌ لم يُنفَّذ | Flutter/Dart غير مثبتين. |
| `integration_test/visual_builder_live_test.dart` | ❌ لم يُنفَّذ | Flutter غير مثبت ولا يوجد جهاز/محاكي متصل. |
| `flutter build apk --release` | ❌ لم يُنفَّذ | Flutter غير مثبت + غياب `android/key.properties` ومفتاح التوقيع الإنتاجي. |
| تسجيل الدخول الفعلي / إنشاء الحساب / تعديل الملف الشخصي | ❌ لم يُنفَّذ | لا تتوفر بيانات حساب اختباري مصرح به ولا تشغيل Flutter؛ كما لا ننفّذ تسجيل حسابات وهمية على خادم الإنتاج. |
| إنشاء حجز حقيقي / تعارض مقاعد / إلغاء | ❌ لم يُنفَّذ | حمايةً لبيانات الإنتاج؛ يجب اختباره على بيئة اختبار أو بحساب اختباري مخصص. |
| اختبار الدفع وإثبات الدفع ورفع الجواز/صورة الحساب | ❌ لم يُنفَّذ عمليًا | يحتاج جهازًا/محاكيًا وحساب اختباري (متوافق ساكنًا مع `$_FILES['file']`). |
| اختبار الإشعارات (`PUT notifications/{id}/read`) | ❌ لم يُنفَّذ عمليًا | يحتاج حساب اختباري وإرسال إشعار من لوحة التحكم. |
| اختبار RTL / LTR وخريطة المقاعد بصريًا ولمسيًا | ❌ لم يُنفَّذ عمليًا | يحتاج جهازًا/محاكيًا. |

### ج) التحققات المنفَّذة محليًا على الملفات المعدَّلة
- **الأيقونات (`identify` + فحص alpha)**: تأكيد صحة ترويسات PNG وأبعادها (`48`, `72`, `96`, `144`, `192`px لكل من `ic_launcher.png` و`ic_launcher_round.png`، و`512x512` لـ `ic_hayya_logo.png`) وتأكيد شفافية زوايا `ic_launcher_round.png` (`#00000000`) وامتلاء خلفية `ic_launcher.png` بلون الهوية (`#0B2D5DFF`).
- **فحص XML (`xml.etree.ElementTree`)**: نجاح التحليل لجميع ملفات XML الـ 10 داخل `flutter_app/android/app/src/`.
- **فحص توازن الأقواس (`{}` / `()` / `[]`)** في ملفات Dart الأربعة المعدّلة: متوازن `0/0/0` (لا يغني عن `flutter analyze`).
- **فحص `.gitignore`**: تأكيد استبعاد `key.properties` و`*.jks` و`*.keystore` في `flutter_app/.gitignore` و`debug.keystore` في `.gitignore`.

---

## 3. الأخطاء والعوائق المكتشفة والمصلَحة خلال هذه الجلسة

| # | العائق / الخطأ | الإجراء المنفَّذ | الحالة |
|---:|---|---|---|
| 1 | **نقص جميع أيقونات التشغيل (`@mipmap/ic_launcher`) في `flutter_app/`** | توليد 10 أيقونات PNG حقيقية (`mdpi`–`xxxhdpi`، مربعة `ic_launcher.png` ودائرية شفافة الزوايا `ic_launcher_round.png`) انطلاقًا من `flutter_app/assets/images/hayya_icon.png` بلون الهوية `#0B2D5D` + نسخ `ic_hayya_logo.png` + إضافة `ic_launcher_background.xml` و`ic_launcher_foreground.xml` (ضمن منطقة الأمان `66dp`) و`ic_launcher_monochrome.xml` و`mipmap-anydpi-v26/ic_launcher{,_round}.xml` + تحديث `AndroidManifest.xml` بإضافة `android:roundIcon="@mipmap/ic_launcher_round"`. | ✅ **مصلَح ومتحقق من الملفات والـ XML/PNG** (بانتظار بناء APK فعلي محليًا) |
| 2 | **قفل التحديث الإلزامي الخاطئ عند الإقلاع (`AppVersionInfo.isForced`)** | اكتُشف أثناء الفحص الحي لـ `GET app/version` أن الخادم يعيد حاليًا `update_type: "forced"` و`force_update: true` مع `min_supported_version: "1.0.0"` و`min_build_number: 1` و`update_url: ""`. كان `splash_onboarding_screens.dart` يفحص `app.appVersion.isForced` مباشرةً دون مقارنة رقم الإصدار/البناء، ما سيحبس Flutter `1.1.0+2` في شاشة تحديث مسدودة. أُضيف `latestBuildNumber` و`minBuildNumber` ودالة `requiresForcedUpdate(...)` في `config_models.dart`، و`appVersionName`/`appBuildNumber`/`isUpdateRequired` في `app_controller.dart`، واستُبدلت الفحوص الثلاثة في `splash_onboarding_screens.dart` بـ `app.isUpdateRequired` مع إبقاء `isForced` متوافقًا مع `api_spec_sync_test.dart`. | ✅ **مصلَح برمجيًا** (بانتظار `flutter analyze` و`flutter test`) |
| 3 | **`NetworkConfig` يمنع الاختبار المحلي كليًا أو يفتح مخاطرة لو أُضعف** | عُدّل `flutter_app/lib/core/config/network_config.dart` لدعم HTTP المحلي **بشكل صريح ومحصور في غير release فقط** عبر `--dart-define=HAYYA_ALLOW_LOCAL_HTTP=true` وللعناوين المحلية فقط (`localhost`, `127.0.0.1`, `10.0.2.2`, `10.0.3.2`, `::1`)، بينما يبقى السلوك الافتراضي وبناء `release` صارمين بـ `https://` فقط (ويحافظ على نجاح `api_and_models_test.dart`). كما أُنشئ `flutter_app/android/app/src/debug/res/xml/network_security_config.xml` لنسخة `debug` فقط مع إبقاء `src/main/res/xml/network_security_config.xml` `cleartextTrafficPermitted="false"`. | ✅ **مصلَح برمجيًا** (بانتظار `flutter analyze` و`flutter test`) |

---

## 4. الأخطاء والعوائق المتبقية (تمنع الإطلاق حاليًا)

1. **غياب مفتاح التوقيع الإنتاجي (`flutter_app/android/key.properties` و`.jks`)**:
   - الموجود حاليًا على القرص فقط: `flutter_app/android/key.properties.example` و`debug.keystore` في جذر المستودع (خاص ببناء Kotlin `debug` فقط).
   - بصمة `debug.keystore` العامة (للمرجعية فقط — لا تصلح للإنتاج):
     - `SHA1: D0:A6:5C:2B:A8:C1:61:D9:E2:34:4B:5C:86:FA:C5:59:CC:93:73:29`
     - `SHA256: DA:90:87:EB:7A:FA:D7:D7:14:31:86:AA:FD:EE:AB:44:BF:A1:B1:59:39:9A:44:E1:CD:35:16:9D:69:47:03:AD`
   - **لم ننشئ أي مفتاح توقيع جديد** التزامًا بمتطلب الحفاظ على مسار التحديث. كما أن الخادم الحي `GET app/version` يعيد `apk_signer_sha256: ""`؛ لذا يلزم تزويد المشروع بملف الـ Keystore الإنتاجي الأصلي من صاحب المشروع.
2. **اختلاف `applicationId` و`versionCode` بين Kotlin وFlutter** (لم يُغيَّر أي `applicationId` التزامًا بسياسة الحماية):
   - Flutter: `com.aistudio.rihla.v2k9mx` — `versionCode = 2` (`1.1.0+2`).
   - Kotlin الأصلي (قبل إعادة التسمية): `com.aistudio.hayyansaffer.p7x4qm` — `versionCode = 3` (`1.2`).
   - Kotlin الحالي (`app/build.gradle.kts`): `com.aistudio.hayyansaffer.q8m4zr` — `versionCode = 3` (`1.2`).
   - التحديث فوق النسخة المثبتة دون فقدان البيانات **مستحيل** قبل توحيد `applicationId` ومطابقة شهادة `SHA-256` ورفع `versionCode` ليكون أعلى صراحةً (مثل `>= 4`).
3. **حالة قاعدة البيانات وملفات `migrations/`**:
   - **تحذير مهم:** لا يحتوي مجلد `database/migrations/` حاليًا على أي ملف SQL (`0` ملفات `.sql` في كامل مساحة العمل!). كانت الملفات الثلاثة السابقة (`20261219_03_android_app_general_settings.sql`, `20261219_04_android_seat_map_settings.sql`, `20261219_09_android_seat_template_numbering.sql`) قد حُذفت خارج هذه الجلسة، وكذلك لا يوجد `database/rihla.sql`.
   - مع ذلك، فإن الخادم الحي يعيد حاليًا 53 إعدادًا في `settings/android-app` بما يشمل جميع مفاتيح `seat_map_*` و`seat_numbering_*`، أي أن الترحيلات مُطبّقة بالفعل على قاعدة الخادم الحي، لكن يجب استعادة ملفات الترحيل في المستودع لإمكانية إنشاء بيئات اختبار جديدة.
4. **Google Sign-In معطّل على الخادم الحي**:
   - `GET auth/google/settings` يعيد `enabled: false` و`web_client_id` غير مهيأ.
5. **نشر تعديل `includes/Auth.php` على الخادم البعيد**:
   - لا يمكن التحقق من نشر تعديل `Security::optionalText` على الاستضافة البعيدة بدون تجربة تسجيل فعلي بالبريد دون هاتف أو فحص الخادم مباشرةً.
6. **تعديل إعداد `app/version` في لوحة التحكم**:
   - رغم إصلاح القفل الخاطئ داخل Flutter، يُنصح أيضًا بضبط `update_type` / `force_update` و`update_url` و`apk_signer_sha256` بشكل صحيح في لوحة التحكم على الخادم الحي قبل النشر.
7. **عدم توفر بيانات اعتماد/تشغيل محلي لـ Flutter**:
   - يلزم تشغيل `flutter analyze` و`flutter test` و`integration_test` و`flutter build apk --release` محليًا وتوثيق المخرجات قبل الإطلاق.

---

## 5. مقارنة شاملة بين تطبيق Kotlin (`app/`) وFlutter (`flutter_app/`)

| المجال | تطبيق Kotlin (`app/src/main/java/...`) | تطبيق Flutter (`flutter_app/lib/`) | الفروقات / الحالة |
|---|---|---|---|
| **تسجيل الدخول والتسجيل** | كلمة مرور + OTP + تحقق هوية/إكمال تسجيل (`AuthAndAccountScreen.kt`)؛ زر Google ظاهر لكنه غير مكتمل الربط بـ Credential Manager. | كلمة مرور + OTP + تحقق هوية/إكمال تسجيل + **استعادة كلمة المرور (`resetPassword`)** + **Google Sign-In (`google_sign_in` + `FlutterFragmentActivity`)** + **إدارة الجلسات والأجهزة الموثوقة**. | **Flutter متفوّق** (مع ملاحظة أن Google معطّل حاليًا على الخادم). |
| **الحجز والمقاعد** | `HomeScreen.kt` + `ApprovedTripCard.kt` + `SeatSelectionScreen.kt` (TRS `32`/`52`، `LTR`، شريط الإحصائيات). | `home_search_screen.dart` + `trip_card.dart` + `seat_selection_screen.dart` + `bus_seat_map.dart` (TRS `32`/`52`، `LTR`، ألوان الموقع، قراءة إعدادات الخادم الديناميكية، **Visual Builder**). | **Flutter مكتمل ومتفوّق** (يدعم Visual Builder وحقول مسافرين ديناميكية و`fee-policy`). |
| **التذاكر** | عرض التذاكر (`TicketsTabContent` في `TripsAndBookingsScreens.kt`). | `bookings_tickets_screens.dart` + **`qr_flutter` محليًا** + **التحقق من QR (`verifyTicketQr`)** + وقت 12 ساعة ومشاركة التذكرة. | **Flutter متفوّق** (مكتمل برمجيًا، غير مختبر بصريًا بعد). |
| **الدفع وإثبات الدفع** | `PassengersPaymentScreen.kt` (قنوات الدفع + دفع مستضاف + حقل مرجع)، **بدون** رفع إيصال عبر `POST bookings/{id}/receipt` في `HayyaApiClient.kt`. | `passengers_payment_screens.dart` + **`payment_proof_screen.dart`** (`POST bookings/{id}/receipt` بحقل `file`) + نسخ رقم الحساب + حذف الصورة المختارة + دفع مستضاف. | **Flutter متفوّق ومكتمل برمجيًا** (يحتاج اختبار رفع حي). |
| **الإشعارات** | عرض القائمة فقط (`getNotifications`) في `TripsAndBookingsScreens.kt` دون تعليم كمقروء في `HayyaApiClient.kt`. | `notifications_account_settings_screens.dart` مع **`PUT notifications/{id}/read`** + عدّاد غير المقروء + سحب للتحديث وتحديث فوري للواجهة. | **Flutter متفوّق ومكتمل برمجيًا**. |
| **الملف الشخصي** | عرض/تعديل الاسم والهاتف (`updateProfile`) في `SupportAndInfoScreens.kt`؛ **بدون** رفع صورة الحساب أو الجواز أو إدارة الجلسات. | تعديل كامل + **رفع صورة الحساب (`uploadProfileImage`)** + **رفع الجواز (`uploadPassportDocument`)** + **المسافرون المحفوظون (`me/passengers`)** + **الجلسات والأجهزة الموثوقة ونشاط الحساب**. | **Flutter متفوّق ومكتمل برمجيًا**. |
| **إعدادات التطبيق واللغة والمظهر** | اللغة العربية ثابتة (`Accept-Language: ar`، لا يوجد مبدّل لغة في الواجهة)؛ `Theme.kt` يقبل `darkTheme: Boolean = false` دون إدارة إعدادات كاملة من الخادم. | **تبديل حي `ar/en` (RTL/LTR)** + **مظهر فاتح/داكن/تلقائي** + **مزامنة إعدادات التطبيق وVisual Builder** + **إدارة شاشة البداية والصيانة والإصدار**. | **Flutter متفوّق ومكتمل برمجيًا**. |
| **معالجة الأخطاء والأمان** | CSRF + كوكيز + حجب التكرار على `bookings`/`/payments/` + تطبيع أرقام عربية + WAF (`HayyaApiClient.kt`). | CSRF + كوكيز مشفرة (`flutter_secure_storage`) + حجب التكرار على `bookings`/`/payments/` + WAF + **`submitErrorReport` (طابور تقارير أخطاء)** + **إصلاح `requiresForcedUpdate`** + **فصل أمان `debug` عن `release` في `NetworkConfig`**. | **Flutter متفوّق ومكتمل برمجيًا**. |

**خلاصة المقارنة:** لا توجد وظيفة أساسية موجودة في Kotlin وتنقص Flutter؛ بل يضيف Flutter ميزات مكتملة برمجيًا (رفع الملفات الثلاثة، تعليم الإشعارات كمقروء، استعادة كلمة المرور، التبديل RTL/LTR، المظهر، Visual Builder، التحقق من QR، الجلسات والأجهزة، تقارير الأخطاء، والمسافرون المحفوظون).

---

## 6. حماية المشروع وسجل التغييرات

- **محفوظ بالكامل دون حذف أو إتلاف:** `app/`، `build.gradle.kts`، `settings.gradle.kts`، `gradle/`، `gradle.properties`، `gradlew`، و`debug.keystore`.
- **لم يُغيَّر `applicationId`** في أي من المشروعين.
- **لم يُنشأ أي مفتاح توقيع جديد** ولم تُكشف أي كلمات مرور أو أسرار أو بيانات عملاء.
- **الملفات المضافة/المعدّلة في هذه الجلسة:**
  - جديد: `flutter_app/android/app/src/main/res/drawable/ic_hayya_logo.png` و`ic_launcher_{background,foreground,monochrome}.xml`
  - جديد: `flutter_app/android/app/src/main/res/mipmap-anydpi-v26/ic_launcher{,_round}.xml`
  - جديد: `flutter_app/android/app/src/main/res/mipmap-{mdpi,hdpi,xhdpi,xxhdpi,xxxhdpi}/ic_launcher{,_round}.png` (10 ملفات PNG حقيقية)
  - جديد: `flutter_app/android/app/src/debug/res/xml/network_security_config.xml`
  - معدّل: `flutter_app/android/app/src/main/AndroidManifest.xml` (إضافة `android:roundIcon`)
  - معدّل: `flutter_app/lib/core/config/network_config.dart` (دعم HTTP المحلي الآمن في debug فقط)
  - معدّل: `flutter_app/lib/domain/models/config_models.dart` (`latestBuildNumber`, `minBuildNumber`, `requiresForcedUpdate`)
  - معدّل: `flutter_app/lib/presentation/state/app_controller.dart` (`appVersionName`, `appBuildNumber`, `isUpdateRequired`)
  - معدّل: `flutter_app/lib/presentation/screens/splash_onboarding_screens.dart` (استخدام `app.isUpdateRequired`)
  - جديد: `docs/FLUTTER_FINAL_VERIFICATION_REPORT_AR.md` (هذا التقرير)
  - محدّث: `docs/FLUTTER_MIGRATION_REPORT_AR.md` و`docs/LOCAL_FLUTTER_VERIFICATION_GUIDE_AR.md`

---

## 7. أوامر الإكمال المحلي على جهاز يضم Flutter SDK وAndroid SDK

```bash
cd flutter_app

# 1. التحقق من البيئة وتثبيت الاعتماديات
flutter doctor -v
flutter pub get

# 2. التحليل والاختبارات الآلية
flutter analyze
flutter test --reporter expanded

# 3. اختبار التكامل (مع جهاز/محاكي متصل)
flutter test integration_test/visual_builder_live_test.dart -d <device_id>
flutter test integration_test/visual_builder_live_test.dart -d <device_id> --dart-define=HAYYA_E2E_LIVE=true

# 4. التشغيل أمام خادم PHP محلي (في وضع debug فقط — مرفوض تلقائيًا في release)
flutter run --dart-define=HAYYA_ALLOW_LOCAL_HTTP=true \
  --dart-define=HAYYA_API_BASE_URL=http://10.0.2.2:8081/api/v1/index.php

# 5. بناء debug للتحقق المبدئي
flutter build apk --debug

# 6. بناء release (فقط بعد حسم applicationId ورفع versionCode ووضع مفتاح التوقيع الأصلي في android/key.properties)
flutter build apk --release
```

### شروط قرار الإطلاق النهائي
لن يتحوّل القرار إلى **`READY FOR RELEASE`** إلا بعد:
1. نجاح `flutter analyze` و`flutter test` و`integration_test` بنسبة 100% فعليًا.
2. نجاح `flutter build apk --release` بمفتاح التوقيع الإنتاجي الأصلي وبـ `applicationId` و`versionCode` معتمدَين.
3. اختبار الترقية الفعلية فوق النسخة القديمة المثبتة والتحقق من بقاء بيانات المستخدم.
4. اختبار حساب اختباري حي يشمل: الدخول، التسجيل بالبريد دون هاتف، الحجز والمقاعد، إثبات الدفع، التذكرة وQR، الإشعارات، RTL/LTR.
5. استعادة ملفات `database/migrations/` المفقودة في المستودع ومراجعة إعداد `app/version` على الخادم الحي.
