# FLUTTER_ADMIN_CONTROL_INTEGRATION_AR — تكامل إدارة التطبيق من لوحة التحكم

**المرجع:** `e12293b` • **النوع:** فحص كود فعلي.

**الهدف:** أن تُدير لوحة تحكم PHP الحالية تطبيق Flutter نفسه، دون لوحة منفصلة.

---

## 1. الموجود في اللوحة (فحص فعلي)

- **صفحة الإدارة:** `admin/android_app.php` (العنوان «إدارة تطبيق Android»، الصلاحية `manage_android_app` — بند في `admin/_layout.php` السطر 55).
- **الأصول:** `assets/js/admin-android-app.js` و`assets/js/admin-visual-builder.js` (تُحمَّل في `admin/_layout.php` السطر 230).
- **صفحة التصميم:** `admin/design.php` (Design Center — بند `design`، صلاحيات `cms.design.manage`...).

## 2. مسارات الإدارة المتاحة (API)

انظر القسم (ج) في جرد API: `admin/android-app` (GET/PUT)، `media`، `test-connection`، `overview`، `registry`، `history`، `rollback`، `reset-defaults`، `versions` (GET/PUT)، `releases` (GET/POST/toggle)، `sections/*`، `home-elements/*`، `builder/*` (draft/publish/rollback)، `admin/error-reports/*`.

## 3. المطلوب مقابل Flutter

| قدرة إدارية | موجودة في اللوحة | يستهلكها Flutter | ملاحظة |
|---|---|---|---|
| إعدادات التطبيق | ✅ | ✅ `settings/android-app` | |
| إعدادات التسجيل | ⚠️ (`settings/registration`) | ✅ | |
| إعدادات OTP | ✅ (`admin/otp_settings.php`) | ✅ (عبر مسارات OTP) | |
| إعدادات الأمان | ✅ (`admin/security.php`) | ✅ | |
| إدارة الإصدارات | ⚠️ (يعتمد على ترحيل 22) | ✅ `app/version` | يحتاج ترحيل 22 |
| الحد الأدنى للإصدار المدعوم | ⚠️ (ترحيل 22) | ✅ | يحتاج ترحيل 22 |
| التحديث الإجباري/الاختياري | ✅ | ✅ | |
| روابط التنزيل/رسائل التحديث | ✅ | ✅ | |
| التحكم في المكونات والصفحات | ✅ (`sections`, `home-elements`) | ✅ | |
| إدارة Visual Builder | ✅ (API) | ❌ **لا يفسّر الناتج** | فجوة |
| إعدادات الشبكة/التحكم عن بُعد | ⚠️ (ترحيل 22) | ✅ (جزئي) | يحتاج ترحيل 22 |
| سجل تغييرات الإعدادات | ✅ (`history`/`registry`) | — | للإدارة |
| صلاحيات المستخدمين | ✅ (`admin/permissions.php`) | — | |

## 4. الفصل بين الصلاحيات

- الإدارة العليا: `manage_android_app` / `super_admin`.
- المحتوى/التصميم: `cms.design.manage`/`cms.design.publish` (لا تمنح صلاحيات إدارة التطبيق).
- **يجب الحفاظ على هذا الفصل** وعدم توسيعه لمستخدمي المحتوى.

## 5. الفجوات

1. Visual Builder: اللوحة تُنتج وتنشر، لكن Flutter لا يعرض الناتج ⇒ الإدارة «بلا أثر» في Flutter (انظر `FLUTTER_VISUAL_BUILDER_INTEGRATION_AR.md`).
2. الإصدارات/الشبكة: تعمل إداريًّا لكن خصائصها الكاملة معطّلة حتى تطبيق ترحيل 22.
3. الحاجة لتأكيد أن كل مسار إداري يفحص صلاحية صريحة على الخادم (المرحلة F/D).

## 6. الخلاصة

لوحة الإدارة الحالية **قادرة أصلًا** على إدارة تطبيق Flutter لأن Flutter يستهلك نفس المسارات. العمل المتبقي محدود في: (أ) أثر Visual Builder، (ب) إكمال خصائص ترحيل 22، (ج) تدقيق الصلاحيات. لا حاجة للوحة جديدة.
