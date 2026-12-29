# تقرير تنفيذ اختبارات مشروع Flutter — رِحلة

**تاريخ التحديث:** 2026-12-30

**الحالة العامة:** أُعدّت إصلاحات Flutter وGradle Wrapper وGitHub Actions ودُفعت إلى الفرع المخصص، لكن اختبارات Flutter والبناء الفعلي لم يبدأا: GitHub Actions رفض تشغيل الـrunner لأن الحساب مقفل بسبب مشكلة فوترة. لا يوجد APK، واكتمال Flutter غير مثبت. بناءً على طلبك الصريح الأخير حُذف مجلد Android القديم `app/` من هذا الفرع؛ هذا الحذف لا يعني نجاح الاختبارات أو اكتمال التكامل، كما أن نقاط API العامة التي يحتاجها البحث تعيد 404 على الخادم المقدم.

## ملخص الحالة والتصنيفات

| البند | التصنيف | النتيجة الفعلية |
|---|---|---|
| فرع العمل | ناجح فعليًا | `manus/flutter-environment-test`؛ الأساس هو `main` عند commit `4e4432218b3557d67868fcb7769f65ebc764b91d`. |
| Flutter / Android على Sandbox | لم يُنفذ | هذه البيئة Linux `aarch64` ولا يتوفر فيها Flutter أو Android SDK. فهرس Flutter الرسمي الذي فُحص لا يوفّر حزمة Linux ARM64 لهذا الإصدار. |
| Dart formatter | ناجح فعليًا | استُخدم Dart الرسمي `3.14.4` لمعمارية ARM64؛ نُسّق نطاق `lib/` و`test/` ثم نجح فحص `--output=none --set-exit-if-changed`. ظهرت تحذيرات حل `flutter_lints` محليًا لعدم تنفيذ `flutter pub get` في البيئة. |
| Gradle Wrapper | ناجح فعليًا جزئيًا | أُنشئ Wrapper مستقل Gradle `8.7` داخل `flutter_app/android/`، ونجح تشغيل `./gradlew --version`. هذا يثبت تشغيل الـWrapper فقط، ولا يثبت بناء تطبيق Android. |
| GitHub Actions | فاشل قبل بدء الخطوات | تعرّف GitHub على Workflow، لكن job لم يحصل على runner ولم يسجل أي خطوة؛ annotation: “The job was not started because your account is locked due to a billing issue.” |
| اختبارات Flutter والتحليل والبناء | لم يُنفذ | لا توجد نتائج `flutter doctor`, `pub get`, `analyze`, `test` أو APK؛ فشل تشغيل CI ليس فشلًا في الاختبارات نفسها. |
| الاختبار الحي للمدن والرحلات | فاشل/يحتاج إصلاح الخادم | طلبات GET لمسار المدن و`trips/upcoming` أعادت 404. لم يُجرّب بحث الرحلات لأنه لم تتوفر مدن صالحة من API. |
| حذف مشروع Android القديم | ناجح فعليًا | بناءً على طلبك الصريح الأخير حُذف `app/` (27 ملفًا) وأزيل مرجع `include(":app")` من `settings.gradle.kts`. بقيت ملفات Gradle الجذرية؛ وهذا لا يثبت اكتمال Flutter. |

## الأدوات والإصدارات والتوافق

| الأداة أو الإعداد | ما توفر أو فُحص |
|---|---|
| Flutter | غير مثبت محليًا. الإصدار المختار لملفات CI هو `3.50.4` stable لمطابقة الحد الأدنى المسجل في `pubspec.lock`. |
| Dart | لا يوجد SDK افتراضي في البيئة؛ نُزّل واستخدم Dart `3.14.4` ARM64 لتنسيق الشيفرة فقط. |
| Java | الموجود JRE OpenJDK `21.0.13.1`؛ لا يوجد `javac` أو JDK 17 ظاهر محليًا. CI مضبوط على JDK 17. |
| Android SDK وBuild Tools | غير موجودين محليًا؛ `ANDROID_HOME`/`ANDROID_SDK_ROOT` و`sdkmanager` و`adb` غير متاحة. CI يعتمد runner `ubuntu-24.04` القياسي. |
| Gradle | لا يوجد أمر `gradle` عام محليًا. Wrapper الجذري القديم `9.3.1` لم يُستخدم أو يُعدّل. Wrapper Flutter المستقل `8.7` أُنشئ واختُبر بأمر `--version`. |
| Android Gradle Plugin | `8.6.0` في `flutter_app/android/settings.gradle`. يتوافق رسميًا مع Gradle 8.7 وJDK 17، ويطلب Build Tools 34.0.0. |
| Flutter/Dart constraints | `pubspec.yaml` يطلب Dart `>=3.4.0 <4.0.0` وFlutter `>=3.22.0`؛ القفل يتطلب Flutter `>=3.47.0` وDart `>=3.14.0 <4.0.0`. لم تُحدّث التبعيات أو `pubspec.lock`. |

لم تتغير `applicationId` أو `namespace`، وكلاهما `com.aistudio.rihla.v2k9mx`، ولا `minSdk` (`24`) أو إعداد التوقيع. لم يتغير مشروع Kotlin القديم أو ملفات Gradle الجذرية.

## الأوامر التي نُفذت ونتائجها

| الأمر/الفحص | النتيجة |
|---|---|
| `git status --short --branch`, `git branch --show-current`, `git log -1` | ناجح فعليًا؛ العمل على الفرع المحدد، ثم دُفع commit `0dac9e810812718c7f498f802156880021a922bf`. |
| `git ls-remote origin refs/heads/main` | ناجح فعليًا؛ `main` ظل عند `4e4432218b3557d67868fcb7769f65ebc764b91d` عند بداية العمل. |
| `java -version`, وفحص `command -v` للأدوات | ناجح فعليًا كفحص بيئة؛ وجد JRE 21 فقط، ولم يجد Flutter/Android SDK/JDK كاملًا/Gradle العام. |
| تنزيل Dart الرسمي 3.14.4 ARM64 و`dart --version` | ناجح فعليًا للتنسيق فقط. |
| `dart format --output=none --set-exit-if-changed lib test` | فشل أول تشغيل لأن ملفات موجودة كانت غير منسقة وفق formatter الإصدار المختار؛ بعد `dart format lib test` أُعيد الأمر ونجح. أُعيد تنسيق ملفات Dart القائمة في `lib/` و`test/`، دون تعديل التبعيات. |
| تنزيل Gradle 8.7 الرسمي وتوليد Wrapper في مشروع مؤقت | ناجح فعليًا؛ لم تُستخدم إعدادات Gradle الجذرية. |
| `flutter_app/android/gradlew -p flutter_app/android --version` | ناجح فعليًا؛ أظهر Gradle 8.7. هذا ليس `flutter build`. |
| `git -c core.whitespace=cr-at-eol diff --check` | ناجح فعليًا؛ لا أخطاء مسافات في الفرق عند اعتبار CRLF نهاية سطر. |
| `flutter doctor -v` | لم يُنفذ؛ Flutter SDK غير متوفر، وjob CI لم يبدأ. |
| `flutter pub get` | لم يُنفذ؛ لذلك لم يتغير `pubspec.lock`. |
| `flutter analyze` | لم يُنفذ. |
| `flutter test --reporter expanded` | لم يُنفذ. ملفات الاختبار الجديدة/المعدلة موجودة لكنها ليست دليل نجاح. |
| `flutter build apk --debug` | لم يُنفذ؛ لم يبدأ runner ولم ينتج APK. المسار المتوقع: `flutter_app/build/app/outputs/flutter-apk/app-debug.apk`. |
| `flutter build apk --release` | لم يُنفذ؛ لا توجد بيئة Flutter/Android صالحة للتشغيل، كما يتطلب إعداد المشروع ملف توقيع `android/key.properties` غير المتحقق منه. لم يُنشأ أو يُستبدل مفتاح توقيع. |
| اختبار على جهاز Android حقيقي | لم يُنفذ؛ لا يوجد APK. |

## تغييرات الشيفرة والاختبارات

أُصلح فرز الأسعار في `BookingFlowController`: تُرتّب العملات كمجموعات منفصلة بترتيب رمز العملة، ثم تُرتّب الأسعار تصاعديًا أو تنازليًا داخل العملة نفسها؛ لم تعد مبالغ SAR وUSD تُقارن مباشرة. أُضيف خيار «الأعلى سعرًا» إلى شاشة النتائج مع توضيح أن الفرز داخل كل عملة.

في `HayyaRepository.getCities()`، إذا فشلت جميع طلبات المدن حسب الدول، يعاد أول خطأ API بدل إرجاع قائمة فارغة ناجحة توحي بعدم وجود مدن. وفي `ApiClient` أصبحت استجابة HTTP 2xx ذات JSON غير صالح تُعامل كخطأ خادم بدل نجاح فارغ.

أُضيفت اختبارات وحدات/عقد محلية (بـHTTP mock لا يتصل بالإنتاج) لتغطية السعرين تصاعديًا وتنازليًا مع عملات مختلطة، مرشح الشركة ومسحه، حالة النتائج الفارغة، معاملات مدينتي البحث والتاريخ و`bus_type`، إعادة البحث بعد مسح نوع الحافلة، وخطأ المدن 404. كما أضيفت حالات تصنيف HTTP 400/401/403/404/422/429/500/503 والـtimeout وانقطاع الشبكة وJSON غير الصالح. هذه **اختبارات مكتوبة ولم تُنفذ** بسبب منع GitHub Actions من بدء runner.

أُضيف `.github/workflows/flutter-ci.yml` لتشغيل `flutter doctor -v`, `flutter pub get`, فحص التنسيق، `flutter analyze`, `flutter test` وبناء APK debug على `ubuntu-24.04` باستخدام Java 17 وFlutter 3.50.4. يفشل الـworkflow عند فشل أي فحص، ولا يرفع APK إلا بعد نجاح البناء. لا يحتوي على أسرار أو إعدادات runner مدفوع.

## سجل GitHub Actions الفعلي

تم التعرف على Workflow باسم **Flutter CI** وتسجيل تشغيل push:

- Run: [52627089793](https://github.com/alghazaliye/rihla-site/actions/runs/52627089793)
- SHA: `0dac9e810812718c7f498f802156880021a922bf`
- النتيجة: `failure` قبل تنفيذ أي خطوة؛ سجل الوظيفة فارغ و`runner_id=0`.
- السبب المسجل من GitHub: الحساب مقفل بسبب مشكلة فوترة. لم أشغّل runner أكبر أو مدفوعًا، ولم أغيّر وسيلة دفع أو اشتراكًا.

يلزم أن يعالج مالك الحساب قفل Actions لدى GitHub دون اختيار خدمة مدفوعة، ثم يعاد تشغيل Workflow أو يُدفع commit جديد على الفرع. إلى حينها لا يمكن ادعاء نجاح التحليل أو الاختبارات أو البناء.

## فحص API الحي — GET فقط

جرى الفحص على `https://hayyansaffer.mihosting.site/api/v1/` باستخدام قراءات عامة فقط، دون تسجيل دخول أو POST/PUT/DELETE أو حجز أو عملية مالية:

| الطلب | النتيجة الفعلية |
|---|---|
| `health` | HTTP 200. |
| `countries` | HTTP 200؛ `data.items` يحتوي 4 عناصر. |
| `companies` | HTTP 200؛ `data.items` يحتوي 3 عناصر وحقول `bus_types`. |
| `cities?country_id=…` | HTTP 404 مع `error_code=NOT_FOUND` لكل معرّف من البلدان الأربعة. |
| `trips/upcoming?limit=5` | HTTP 404 مع `error_code=NOT_FOUND`. |
| `trips/search` | لم يُرسل؛ لم تُستخرج مدن صالحة من نقاط API العامة، ولا يصح اختلاق معرّفات لاختبار الخادم. |

النتيجة: اتصال الخادم الأساسي يعمل لبعض GET، لكن مسارات المدن والرحلات التي يعتمد عليها التطبيق لا تتطابق مع المسارات المنشورة على هذا الخادم أو غير متاحة حاليًا. نحتاج تأكيد مسار API الصحيح أو إصلاح backend، ويفضل توفير staging أو بيانات اختبار. لم أختبر auth أو العمليات المتغيرة على الإنتاج.

## APK والتوقيع وحالة تطبيق Android القديم

**APK غير موجود.** لم يُنفذ بناء debug أو release، وبالتالي لا رابط تنزيل ولا أثر artifact. لا يمكن اختبار تثبيت التطبيق أو الشبكة أو الإذنات على جهاز حقيقي قبل إنتاج APK صالح.

بناءً على طلبك الصريح الأخير حُذف المجلد الجذري `app/`، الذي كان يحتوي مشروع Android/Kotlin القديم، وأزيل سطر `include(":app")` من `settings.gradle.kts` حتى لا يبقى مرجع إلى وحدة محذوفة. لم تُحذف ملفات Gradle الجذرية، ولم تُمس `flutter_app/` أو `flutter_app/android/`. هذا تنفيذ لطلب الحذف فقط، وليس تأكيدًا على اكتمال Flutter؛ الاختبارات والبناء ما زالا غير منفذين.

## ما تبقى وما يحتاج بيانات أو صلاحيات

1. معالجة قفل GitHub Actions لدى مالك الحساب، ثم إعادة تشغيل الـworkflow على `manus/flutter-environment-test`؛ لا يلزم اختيار runner أكبر أو مدفوع.
2. تأكيد المسار الصحيح للمدن والرحلات أو إتاحة staging صالح، ثم إجراء GET/search آمن بمدن فعلية. لا تستخدم حسابًا شخصيًا أو بيانات حقيقية للحجز والاختبار.
3. بعد توفر بيئة CI: تشغيل `flutter doctor -v`, `flutter pub get`, `flutter analyze`, `flutter test`, `flutter build apk --debug` والتحقق من وجود APK؛ بعدها فقط تحديث هذا التقرير بالنتائج وسجلها.
4. بناء release يتطلب بيانات توقيع الإصدار السابق أو تصريحًا منفصلًا؛ لا تُنشئ مفتاحًا جديدًا ولا تغيّر الهوية.
5. تثبيت APK على جهاز Android حقيقي لاختبار التنقل، التخزين الآمن، الاتصال الشبكي، الصور/QR والأذونات.
6. مشروع Android القديم `app/` حُذف كما طلبت. يمكن استعادته من سجل Git إذا رغبت بذلك لاحقًا.

## المراجع الرسمية

- [Flutter SDK archive](https://docs.flutter.dev/install/archive) و[Flutter Linux releases manifest](https://storage.googleapis.com/flutter_infra_release/releases/releases_linux.json) — اختيار Flutter 3.50.4 / Dart 3.14.4 وفحص دعم المعمارية.
- [Android Gradle Plugin 8.6.0 release notes](https://developer.android.com/build/releases/agp-8-6-0-release-notes) — توافق AGP مع Gradle 8.7 وJDK 17 وBuild Tools 34.0.0.
- [Gradle 8.7 distribution](https://services.gradle.org/distributions/gradle-8.7-bin.zip) — مصدر التوزيعة التي أُنشئ منها Wrapper Flutter.
- [GitHub Actions billing](https://docs.github.com/billing/managing-billing-for-github-actions/about-billing-for-github-actions) — معلومات runner القياسي العام؛ قفل الحساب منع بدء الوظيفة فعليًا رغم ذلك.
