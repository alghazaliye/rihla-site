# FLUTTER_TEST_RESULTS_AR — نتائج الاختبارات (المرحلة B)

**المرجع:** `feature/flutter-official-app` • **القاعدة الصارمة:** لا يُعتبر فحص الملفات أو المحاكاة دليلًا على نجاح اختبار حي.

> **إقرار صريح:** لا تتوفّر بيئة Flutter/Dart/JDK في هذه الجلسة، لذلك **لم تُنفَّذ أي اختبارات Dart/Flutter فعليًّا**. ما نُفِّذ فعليًّا هو اختبارات PHP على سطح المكتب. كل تصنيف «مختبَر آليًّا» في باقي الوثائق يعني «اختبار مكتوب»، لا «اختبار مُتشغَّل».

---

## 1. توفّر الأدوات (فحص فعلي هذه الجلسة)

| الأداة | الحالة | الأثر |
|---|---|---|
| `flutter` | ❌ NOT FOUND | تعذّر `pub get / analyze / test` |
| `dart` | ❌ NOT FOUND | تعذّر تشغيل أي اختبار Dart |
| `java` | ⚠️ JRE 17 فقط | لا `javac` (JDK) ⇒ بناء Android متعذّر |
| `gradlew.bat` | ❌ غير موجود | تعذّر تشغيل Gradle على Windows |
| `C:\xampp\php\php.exe` | ✅ PHP 8.2.4 | تشغيل اختبارات PHP CLI |
| MySQL (منفذ 3307، قاعدة `rihla`) | ✅ متاح | قراءة `information_schema` فقط |

## 2. اختبارات نُفِّذت فعليًّا (نتائج حقيقية)

| الأمر | النتيجة |
|---|---|
| `php tests/visual_builder_contract_test.php` | ✅ **نجح 39 / فشل 0** |
| `php tests/migration_22_staging_test.php` | ⏭️ **SKIPPED** (لم يُزوَّد `HAYYA_STAGING_DSN`) — سلوك مقصود، لا ادّعاء نجاح |
| الحارس الإنتاجي للترحيل (DSN على قاعدة `rihla`) | ✅ **رُفض التنفيذ** (`exit=3`) — لم تُمسّ القاعدة |

**ماذا يغطّي اختبار العقد (39 تأكيدًا فعليًّا):** كتالوج 21 مكوّنًا + 17 إجراءً آمنًا + 12 شاشة، التصميم الافتراضي للرئيسية، تنقية العناصر وحدود الخصائص (`font_size` 11–36، `width_percent` 25–100، `corner_radius` 0–40)، تحويل الروابط غير الآمنة، تجاهل HTML، وقابلية فكّ `layout_json` وحجمه < 256KB.

## 3. اختبارات Flutter **مكتوبة** (لم تُنفَّذ — لا SDK)

| الملف | النوع | التغطية |
|---|---|---|
| `test/unit/visual_layout_models_test.dart` | وحدة | تفسير `layout_json`، 21 مكوّنًا، 17 إجراءً، حدود الخصائص، `visibleElements()`، التصميم الفارغ، `AppLayoutBundle` (كامل/خفيف/خريطة)، round-trip للتخزين المؤقت |
| `test/widget/visual_layout_section_test.dart` | Widget | العرض الحي، الإخفاء/الترتيب، الفواصل، أشكال الأزرار، تنفيذ الإجراء، الربط الحي (رحلات/وجهات/شركات/عروض)، حالات التحميل/الخطأ/الفراغ، RTL |
| `test/unit/booking_flow_controller_test.dart` | وحدة | رفض البحث بلا مدن، تبديل المدن، حصر 1–8 مسافرين، تنسيق التاريخ، الترتيب والفلترة (بلا كتابة على الخادم) |
| `test/unit/share_utils_test.dart` | وحدة | بناء نص المشاركة (عربي/إنجليزي)، حذف الحقول الفارغة، `whatsAppShareUri`، `mailShareUri`، الترميز |
| `integration_test/visual_builder_live_test.dart` | تكامل | أمان الرابط الأساسي + عرض حزمة مزامنة فعلية (الشبكة الحيّة خلف `--dart-define=HAYYA_E2E_LIVE=true`) |
| `test/unit/api_and_models_test.dart` | وحدة | (موجود مسبقًا) النماذج وإعادة محاولة CSRF |
| `test/widget/app_ui_test.dart` | Widget | (موجود مسبقًا) واجهات وRTL |

**حُذف اختبار نائب:** `integration_test/booking_flow_test.dart` (كان `expect(true, isTrue)`) واستُبدل باختبارات منطق حقيقية.

## 4. ما يلزم لتفعيل اختبارات Dart/Flutter

1. تثبيت Flutter SDK (Dart ≥3.4، Flutter ≥3.22) وإضافته إلى `PATH`.
2. تثبيت **JDK 17** (لا يكفي JRE) وضبط `JAVA_HOME` لبناء Android.
3. `flutter pub get` ثم `flutter analyze` ثم `flutter test`.
4. لتشغيل اختبار التكامل الحي: بيئة Staging + `--dart-define=HAYYA_API_BASE_URL=<staging>` و`--dart-define=HAYYA_E2E_LIVE=true`.
5. لتنفيذ اختبار الترحيل 22: قاعدة Staging منفصلة + `HAYYA_STAGING_DSN`.

## 5. الإقرار النهائي

- ✅ **مُثبت تشغيليًّا:** اختبار عقد Visual Builder على PHP (39/39) + حارس أمان الترحيل.
- ⛔ **غير مُثبت تشغيليًّا:** أي اختبار Dart/Flutter أو بناء Android (غياب الأدوات).
- ❌ لم يُدَّعَ أي نجاح لاختبارات Flutter/Android في هذه الجلسة.
