# FLUTTER_API_INTEGRATION_REPORT_AR — تقرير تكامل Flutter مع PHP API

**المرجع:** `feature/flutter-official-app` • **النوع:** فحص كود فعلي + تحديث المرحلة B (لا اختبار HTTP حي — لا Flutter SDK).

---

## 1. العنوان الأساسي والبروتوكول

- **Base URL الإنتاج:** `https://hayyansaffer.mihosting.site/api/v1/` — في `lib/core/config/network_config.dart`.
- **لا يوجد localhost** في التطبيق الرسمي؛ القائمة المحظورة تتضمن `localhost`, `127.0.0.1`, `10.0.2.2`, `:8081`. يمكن التجاوز عبر `--dart-define=HAYYA_API_BASE_URL=...` بشرط HTTPS.
- **نمط التوجيه:** `index.php?route={path}` (مطابق لبنية PHP).
- **المهلات:** connect/receive/send = 30 ثانية.

## 2. المصادقة والجلسة

| البند | Flutter | مطابقة للـ API |
|---|---|---|
| تسجيل الدخول | `auth/token` (POST) | ✅ |
| ترصيد Bearer | `Authorization: Bearer <token>` | ✅ (`Auth::currentUser`) |
| CSRF | التقاط من `x-csrf-token`/body وإرساله في `X-CSRF-Token` للطلبات المعدِّلة | ✅ |
| Cookies | حفظ `set-cookie` وإعادة إرسالها | ✅ |
| معرف الجهاز | `X-Device-Id` (UUID v4) | ✅ (`Auth` يقرأ `X-Device-ID`) |
| تخزين آمن | `flutter_secure_storage` (EncryptedSharedPreferences/Keychain) | ✅ |
| انتهاء الجلسة | كشف 401 → حالة `sessionExpired` | ✅ |

**ملاحظات تكامل:**
- **لا يوجد تجديد دوّار للرمز** في الخادم؛ الرمز صالح 30 يومًا (`api_tokens`). Flutter لا يعتمد على refresh دوري — متوافق.
- **إعادة محاولة CSRF**: تُطبَّق للطلبات الآمنة فقط، وتُستثنى `bookings` و`/payments/` لمنع التكرار — سلوك صحيح يمنع حجزًا مزدوجًا.

## 3. تغطية المسارات (مقارنة الأصل ↔ Flutter)

جميع مسارات العميل الأساسية مغطاة في Flutter عبر `hayya_repository.dart`، وتشمل: الصحة، الحالة، الإعدادات، الإصدار، الأقسام، اللافتات، المصادقة/Otp، المواقع، الرحلات، المقاعد، الحجوزات، المدفوعات المستضافة، التذاكر، الإشعارات، المسافرون المحفوظون، الأجهزة، الدعم/CMS، تقارير الأخطاء.

**مسارات مستخدَمة في الأصل وغير مؤكَّدة في Flutter (تحتاج تدقيق المرحلة D):**
- `auth/otp/login/request`, `auth/otp/registration/request`, `auth/otp/password-reset/request`, `auth/otp/status` (Flutter يستدعي `auth/otp/verify` و`channels` و`resend` — يجب تأكيد تغطية طلب OTP لكل غرض).
- `settings/registration`, `settings/passenger-fields` (موجودة في Flutter) — ✅.
- `payments/return` — يحتاج تأكيد التغطية.

> يجب في المرحلة D جرد مسارات Flutter مقابل قائمة `RihlaApiService.kt` الأصلية سطرًا بسطر.

### 3.1 مسارات Visual Builder (مستهلكة فعليًّا — المرحلة B)

| المسار | الاستخدام في Flutter |
|---|---|
| `settings/android-app/sync` (مع `since_revision`) | جلب حزمة الإعدادات + `layouts` + `config_revision`؛ عند `up_to_date=true` لا تُعاد الأقسام فيُحتفظ بالمخزّن |
| `settings/android-app/layouts` | جلب التصميمات المنشورة مباشرة (fallback) |
| `app/status` / `app/version` | الحالة والإصدار/التحديث الإجباري |

**الربط بالمصادر الحيّة:** `upcoming_trips` / `destinations` / `companies` تُشتق من بيانات الرحلات الحقيقية؛ `offers`/`static` تُعرض كملاحظة صادقة عند فراغ المصدر — **دون أي بيانات وهمية**.

## 4. معالجة الأخطاء والحالات

- أنماط خطأ منظمة: validation/sessionExpired/forbidden/notFound/conflict/rateLimited/timeout/networkUnavailable/serverError/seatConflict.
- كشف WAF/الاستضافة (صفحة HTML «Security Check Required») وتصنيفه كـ rateLimited.
- تعطّل الشبكة: `connectivity_plus` + `OfflineBanner` + طابور تقارير أخطاء (`error_report_queue.dart`).

## 5. ثغرات/مخاطر التكامل

| # | البند | الخطورة |
|---|---|---|
| 1 | ~~`layouts` (Visual Builder) تُستقبَل من `sync` لكن Flutter لا يفسّرها~~ → ✅ **أُغلقت في المرحلة B**: نماذج + محرك عرض + كاش + شاشة (`visual_layout_models.dart`, `visual_layout_section.dart`, `app_controller.loadLayouts`) | ~~حرجة~~ مغلقة |
| 2 | لا اختبار HTTP حي (لم تُتحقَّق الاتصالات فعليًا) | مرتفعة |
| 3 | غياب تجديد/إبطال دوري للرمز في التطبيق | منخفضة |
| 4 | `auth/otp/*/request` لكل غرض — تحتاج تدقيق تغطية كامل | متوسطة |
| 5 | مشاركة الحجز/التذكرة نصيًّا عبر `url_launcher` (واتساب/بريد) + نسخ — لا تحتاج خادمًا ولا تلمس منطق الحجوزات | منخفضة (موثّقة) |

## 6. عدم الالتزام المطلوب تأكيده

- عدم إنشاء مسارات مكررة: لم يُرصد إنشاء مسارات جديدة (التطبيق يستهلك القائم) ✅.
- عدم تضمين أسرار في التطبيق/GitHub: لم يُرصد أي مفتاح فعلي؛ الاعتماد على `dart-define` ✅.
