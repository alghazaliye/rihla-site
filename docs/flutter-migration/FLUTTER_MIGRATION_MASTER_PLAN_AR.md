# FLUTTER_MIGRATION_MASTER_PLAN_AR — الخطة الرئيسية لاعتماد Flutter كتطبيق رسمي

**المشروع:** هيّا نسافر (HAYYA NSAFFER)
**الفرع:** `feature/flutter-official-app`
**الالتزام المرجعي:** `e12293b`
**تقرير التدقيق المرجعي:** `docs/system-audit/POST_SYNC_INTEGRATION_AUDIT_AR.md`
**الحالة:** المرحلة A (فحص وتحليل) — لم يُنفَّذ أي تغيير مدمر ولا ترحيل إنتاج ولا نشر.

> **تنبيه منهجي:** كل ما ورد بأنه «موجود» هو نتيجة فحص كود فعلي. لا يوجد أي ادّعاء بنجاح اختبار حي؛ اختبارات Flutter/Gradle لم تُنفَّذ لعدم توفر الأدوات.

---

## 1. القرار المعماري

- اعتماد `flutter_app/` كمصدر التطبيق الرسمي الوحيد.
- عدم إنشاء Backend جديد؛ التكامل يتم مع PHP API القائم (`/api/v1/`, route=...).
- عدم حذف التطبيق الأصلي (`app/`) قبل القبول النهائي؛ يبقى مرجعًا للمقارنة والاسترجاع.
- تطبيق رسمي واحد فقط، دون تنافس على هوية `applicationId`.

---

## 2. الحالة الفعلية المُتحقَّق منها (نتائج الفحص)

### 2.1 التطبيق الأصلي (`app/`, Kotlin/Compose)
- 26 شاشة معرّفة في `RihlaNavigation.kt` مع `NavHost`.
- ~90 نقطة API عبر Retrofit في `RihlaApiService.kt`.
- جلسة آمنة: `SecureSessionStore.kt` (Android Keystore AES/GCM + DataStore) — تشفير Bearer/CSRF/Cookies/TrustToken/DeviceId.
- **Visual Builder مُنفَّذ فعليًا**: `DynamicVisualLayoutSection.kt` يفسّر `layout_json` ويدعم ربط بيانات حية (`upcoming_trips`, `destinations`, `companies`, `offers`).
- مزامنة إعدادات عن بُعد مع `since_revision`/`config_revision` ونظام اتصال بطبقتين.
- **لا FCM** (الإشعارات تُسحَب من API)، **لا روابط عميقة**.
- 9 اختبارات وحدة + 1 اختبار أداة.
- **غير قابل للبناء منفردًا**: لا `gradlew`، لا `gradle/wrapper`، لا `local.properties`، لا `.env`، لا `google-services.json`.

### 2.2 تطبيق Flutter (`flutter_app/`, Dart)
- 26 مسارًا مُوصَّلًا عبر `go_router` (كلها تشير لشاشات موجودة).
- ~80 نقطة API عبر Dio في `hayya_repository.dart`.
- جلسة آمنة: `secure_session_store.dart` (`flutter_secure_storage` + `shared_preferences`).
- إدارة الحالة: Provider + ChangeNotifier (`AppController`, `BookingFlowController`).
- RTL/i18n: نظام يدوي `AppStrings.t(ar,en)`، Material 3، ثيم فاتح/داكن.
- **Visual Builder غير مُنفَّذ**: لا يوجد تفسير لـ `layout_json`؛ استخدام `appSections` محصور في إظهار/إخفاء عناصر القائمة الجانبية فقط. ⇒ **فجوة حرجة**.
- **لا FCM push** (مطابق للأصل: لا push في كليهما).
- اختبار التكامل `integration_test/booking_flow_test.dart` **عنصر نائب (placeholder)** فقط.
- توقيع الإصدار يستخدم `signingConfigs.debug` ⇒ **غير جاهز للنشر**.
- `applicationId = com.aistudio.rihla.v2k9mx` — **مطابق للتطبيق الأصلي (تعارض)**.

### 2.3 PHP API
- مسار المزامنة `settings/android-app/sync` يدعم `since_revision` ويُضمّن `layouts` من جدول `android_app_layouts` (حالة `published`).
- Bearer مدعوم على مسارات العميل عبر `assertCsrfOrBearer`؛ مسارات الإدارة CSRF-only.
- رمز Bearer: 64 hex، صلاحية 30 يومًا، يُخزَّن SHA-256 في `api_tokens`، **لا يوجد تجديد دوّار (rotation)**.

---

## 3. الفجوات المُصنَّفة

| # | الفجوة | الخطورة | المرحلة |
|---|---|---|---|
| 1 | Visual Builder غير مُفسَّر في Flutter | حرجة | E |
| 2 | تعارض `applicationId` بين الأصل وFlutter | حرجة للنشر | C |
| 3 | ترحيل DB 22 غير مُطبَّق (يُعطّل config_revision/الإصدارات) | مرتفعة | G |
| 4 | توقيع إصدار Flutter = debug | مرتفعة | I |
| 5 | لا اختبارات تكامل حقيقية في Flutter | متوسطة | H |
| 6 | لا PDF/مشاركة تذكرة، لا مسح QR بالكاميرا | منخفضة | B |
| 7 | لا تعريب `.arb` رسمي (نصوص مضمّنة) | منخفضة | B |
| 8 | بقايا اختبارات ثيمات في `design_themes` | منخفضة | (خارج النطاق) |

---

## 4. مراحل التنفيذ (A→J)

- **A — الفحص والمقارنة والخطة** ✅ (هذه الوثيقة ومجموعة `docs/flutter-migration/`).
- **B — استكمال وظائف Flutter** (PDF/مشاركة/كاميرا QR، تدقيق الشاشات).
- **C — توحيد الهوية والبناء والتوقيع** (حل `applicationId`، keystore، `flutter create .` لتوليد ملفات المنصات).
- **D — تكامل API والجلسات والأمان** (تدقيق المسارات، انتهاء الجلسة، منع التكرار).
- **E — ربط Visual Builder بـ Flutter** (محرك تفسير `layout_json`).
- **F — تكامل إدارة التطبيق من لوحة التحكم**.
- **G — اختبار ترحيل 22 على Staging**.
- **H — اختبار التكامل الشامل على Staging**.
- **I — إعداد الإصدار الرسمي التجريبي**.
- **J — تقرير القبول النهائي وطلب الموافقة**.

**قاعدة التوقف:** أي خطوة مدمرة أو ترحيل إنتاج أو نشر تتطلب موافقة صريحة مسبقة.

---

## 5. المخاطر الرئيسية

1. **Visual Builder**:如果不 يُنفَّذ في Flutter، يفقد التحكم المرئي أثره الحقيقي — وهو شرط جوهري في المهمة.
2. **الهوية**: إن كان التطبيق المنشور على Play بنفس `applicationId`، يجب توافق مفتاح التوقيع للتحديث فوقه؛ وإلا يلزم تطبيق جديد (يتطلب موافقة).
3. **الترحيل 22**: تطبيقه على Staging أولًا؛ لا مساس بالإنتاج.
4. **الأدوات غير متاحة**: تعذّر تحقق آلي؛ الاعتماد على اختبار يدوي على جهاز حقيقي.

---

## 6. ما لن يُنفَّذ دون موافقة

- أي تغيير في `applicationId` أو التوقيع على الإنتاج.
- أي ترحيل على قاعدة الإنتاج.
- أي نشر على Google Play أو أي متجر.
- أي حذف للكود القديم.
- الدمج إلى `main`.
- أي مساس بالنظام المالي/الحجوزات/الأرصدة/العمولات.
