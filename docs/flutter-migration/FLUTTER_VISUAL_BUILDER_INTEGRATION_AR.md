# FLUTTER_VISUAL_BUILDER_INTEGRATION_AR — تكامل Visual Builder مع Flutter

**المرجع:** `e12293b` • **الفرع:** `feature/flutter-official-app`
**الحالة:** ✅ **مُنفَّذ في المرحلة B** (تفسير التصميم المنشور + عرضه + الربط الحي داخل تطبيق Flutter).
**النوع:** فحص كود فعلي + تنفيذ. لا اختبار حي على جهاز (الأدوات غير متاحة — انظر `FLUTTER_TEST_RESULTS_AR.md`).

> **تنبيه:** لم يُنشأ مصمم مرئي جديد في لوحة التحكم، ولم تُكرَّر وظائف المصمم الحالي. Flutter يستهلك فقط الناتج المنشور عبر المسارات القائمة.

---

## 1. الوضع في التطبيق الأصلي (المرجع السلوكي)

- **المكوّن:** [DynamicVisualLayoutSection.kt](file:///C:/xampp/htdocs/rihla-site/app/src/main/java/com/example/ui/components/DynamicVisualLayoutSection.kt).
- **الآلية:** يستقبل `VisualLayoutScreen?` ويعرض عناصره عموديًا مرتّبة، ويُستخدم في `HomeSearchScreen` عبر `visualLayouts["home"]`.
- **الأنواع المدعومة فعليًا في العرض:** `divider`, `button` (rounded/pill/outline/square)، وبقية الأنواع كبطاقة عامة (خلفية/حدود/حواف/صورة/عنوان/نص).
- **الربط الحي:** `upcoming_trips`, `destinations`, `companies` (المشتقّة من الرحلات)، و`offers` (لا نقطة نهاية مخصّصة ⇒ ملاحظة فراغ صادقة).
- **مصدر البيانات:** حقل `layouts` داخل استجابة `settings/android-app/sync`.

## 2. ما أُنجز في Flutter (المرحلة B)

| # | البند | الملف | الحالة |
|---|---|---|---|
| 1 | نماذج `layout_json` (screen/element/props/bundle) | [visual_layout_models.dart](file:///c:/xampp/htdocs/rihla-site/flutter_app/lib/domain/models/visual_layout_models.dart) | ✅ |
| 2 | محرك العرض (كل الأنواع + البطاقات + الأزرار + الفاصل) | [visual_layout_section.dart](file:///c:/xampp/htdocs/rihla-site/flutter_app/lib/presentation/widgets/visual_layout_section.dart) | ✅ |
| 3 | جلب الحزمة عبر `settings/android-app/sync` مع `since_revision` + `force` | [hayya_repository.dart](file:///c:/xampp/htdocs/rihla-site/flutter_app/lib/data/repositories/hayya_repository.dart) | ✅ |
| 4 | مسار احتياطي لتصاميم منشورة فقط `settings/android-app/layouts` | hayya_repository.dart | ✅ |
| 5 | إدارة الحالة + الكاش دون اتصال + حفظ `config_revision` | [app_controller.dart](file:///c:/xampp/htdocs/rihla-site/flutter_app/lib/presentation/state/app_controller.dart) | ✅ |
| 6 | تخزين آخر نسخة صالحة + رقم المراجعة | [secure_session_store.dart](file:///c:/xampp/htdocs/rihla-site/flutter_app/lib/core/security/secure_session_store.dart) | ✅ |
| 7 | ربط شاشة الرئيسية + توجيه الإجراءات الآمنة | [home_search_screen.dart](file:///c:/xampp/htdocs/rihla-site/flutter_app/lib/presentation/screens/home_search_screen.dart) | ✅ |
| 8 | اختبارات (وحدة + Widget + عقد الخادم) | `test/…` و`tests/visual_builder_contract_test.php` | ✅ |

## 3. عقد الخادم (المصدر — متحقَّق منه)

- `AndroidVisualBuilderService::publishedLayouts($screenKey)` يقرأ من `android_app_layouts` حيث `status='published'` (أحدث إصدار لكل `screen_key`)، العمود `layout_json`.
- `sanitizeElements()` يحدّد بنية العنصر وخصائصه ويقصّ القيم (font_size 11–36، width_percent 25–100، corner_radius 0–40، …).
- `ELEMENT_CATALOG` = 21 نوعًا، `SAFE_ACTIONS` = 17، `SCREENS` = 12 (تطابق تام مع نماذج Flutter).
- `settings/android-app/sync` يُضمّن `layouts` (قائمة) عند التغيير، ويعيد حزمة خفيفة `up_to_date=true` عند تطابق `since_revision`. — [index.php](file:///c:/xampp/htdocs/rihla-site/api/v1/index.php#L2557-L2580).
- النشر/التراجع: `admin/android-app/builder/publish|rollback` (يزيد نسخة التصميم، ويحاول ترقية `config_revision`).

## 4. سلوك الربط والتحديث (كما نُفِّذ)

1. **الاستعادة الفورية:** يُقرأ آخر كاش محلي صالح قبل أي اتصال (وضع دون اتصال).
2. **المزامنة:** يُرسل `since_revision` المخزَّن؛ عند `up_to_date=true` يُحتفظ بالنسخة المحلية.
3. **الاحتياطي:** عند فشل `sync` يُجرَّب `settings/android-app/layouts` (منشور فقط)؛ وإن فشل يبقى الكاش.
4. **التحديث الفوري:** `refreshLayouts()` يستخدم `force=true` لجلب الحزمة الكاملة رغم عدم رفع `config_revision` على الخادم.
5. **الفارغ:** إن لم يوجد تصميم منشور ⇒ لا يُعرض أي شيء (لا بيانات وهمية).
6. **الحيوية:** كل عنصر ذو `data_source` يُربط بمصدر حقيقي (رحلات/وجهات/شركات)؛ و`offers` يعرض ملاحظة فراغ صادقة.
7. **الترتيب/الإظهار:** `visibleElements()` يستبعد المخفي ويرتّب حسب `sort_order`.

## 5. مطابقة المرجع (فحص بندي)

| البند | المرجع Kotlin | Flutter | ملاحظة |
|---|---|---|---|
| الفاصل | `HorizontalDivider` بلون `bg_color` | `Divider` بلون `bg_color` | ✅ |
| الأزرار | Button/OutlinedButton بأشكال rounded/pill/square/outline | ElevatedButton/OutlinedButton بنفس الأشكال | ✅ |
| البطاقة العامة | Surface + صورة 148dp + عنوان + نص | Container + صورة 148dp + عنوان + نص | ✅ (تم توحيد ارتفاع الصورة 148) |
| إجراء Card | يُفعَّل عند `action != none` | يُفعَّل عند وجود إجراء آمن | ✅ |
| الربط الحي | 4 مصادر | 4 مصادر | ✅ |
| `aspect_ratio` | غير مستخدَم في Kotlin | مُفسَّر في النموذج (`aspectRatioValue`) | تفوق في Flutter |

## 6. الفجوات المتبقية (خارج نطاق البنية الحالية)

- **التصميم لبقية الشاشات:** المرجع الأصلي وFlutter يستخدمان المصمم في شاشة الرئيسية فقط (`home`). تعميم بقية الشاشات الـ 11 تغيير سلوكي يتطلب موافقة.
- **اختبار حي على جهاز:** غير متاح (لا Flutter SDK/جهاز). الاختبارات مكتوبة حقيقية لكن لم تُشغَّل.

> **الشرط:** لا يُعلَن Visual Builder «مكتملًا نهائيًّا» حتى يظهر أثره على بيئة حقيقية (نشر تصميم → ظهوره في Flutter → التراجع).
