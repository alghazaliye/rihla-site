# FLUTTER_RELEASE_GUIDE_AR — دليل إصدار التطبيق الرسمي

**النوع:** دليل تخطيطي (لا نشر مُنفَّذ). لا يجوز الرفع إلى أي متجر قبل الموافقة الصريحة.

---

## 1. الهوية والتوقيع (يجب حلّه في المرحلة C/I)

- **الوضع الحالي:** `flutter_app/android/app/build.gradle` يستخدم `applicationId = com.aistudio.rihla.v2k9mx` و`namespace` نفسه، وتوقيع `release` = `signingConfigs.debug` ⇒ **غير جاهز للنشر**.
- **القرار المطلوب (بموافقة):**
  - إن كان التطبيق الأصلي منشورًا بنفس `applicationId` وبنفس مفتاح التوقيع ⇒ يستخدم Flutter **نفس الهوية ونفس مفتاح التوقيع** ليتمكن من التحديث فوقه.
  - إن تعذّر توافق التوقيع ⇒ **التوقف** وعرض أثر إنشاء تطبيق جديد قبل أي تنفيذ.
- **مصادر معلومات مطلوبة:** مفتاح التوقيع الحالي، `SHA-1`/`SHA-256` fingerprints، إعدادات Firebase/الروابط العميقة المرتبطة بالهوية (إن وُجدت).

## 2. متغيرات البناء

- إصدار Dart/Flutter المطلوب: `sdk: >=3.4.0 <4.0.0`, `flutter: >=3.22.0`.
- `Base URL` يمرّر عبر `--dart-define=HAYYA_API_BASE_URL=...` (HTTPS إلزامي).
- **ممنوع** تضمين أسرار/كلمات مرور في التطبيق أو GitHub.

## 3. خطوات الإصدار (عند التنفيذ الفعلي)

1. `flutter pub get`
2. `flutter analyze`
3. `flutter test` (+ اختبارات التكامل على Staging)
4. إعداد `local.properties` (`flutter.versionCode`, `flutter.versionName`).
5. ضبط `key.properties` و keystore إصداري حقيقي + `signingConfigs.release`.
6. `flutter build appbundle --release` (AAB للنشر) و`flutter build apk --release` (اختبار داخلي).
7. التحقق من التواقيع (`apksigner verify`) و`applicationId` و`versionCode`.
8. اختبار التثبيت/التحديث فوق نسخة سابقة على جهاز حقيقي.
9. إعداد وثيقة «طريقة إصدار نسخة جديدة» و«آلية وصول التحديث للمستخدم» (تعتمد على `app/version` + `update_url`).

## 4. آلية التحديث للمستخدمين الحاليين

- التطبيق يقرأ `app/version` مع `current`/`build`، ويعرض تحديثًا إجباريًّا/اختياريًّا وفق تقييم الخادم.
- الحقول المعنية معطّلة جزئيًّا حتى تطبيق **ترحيل 22** (`latest_build_number`, `min_build_number`, `update_url`, `is_disabled`).

## 5. قيود حالية تمنع الإصدار

| القيد | الحالة |
|---|---|
| لا Flutter SDK | ⛔ |
| توقيع = debug | ⛔ |
| تعارض `applicationId` مع الأصل | ⛔ |
| ترحيل 22 غير مُطبَّق | ⛔ |
| لا اختبارات تكامل/جهاز | ⛔ |

## 6. القاعدة

لا رفع إلى Google Play أو أي متجر، ولا تعديل على قنوات التوزيع/التوقيع، قبل استكمال ما سبق وموافقة صريحة.
