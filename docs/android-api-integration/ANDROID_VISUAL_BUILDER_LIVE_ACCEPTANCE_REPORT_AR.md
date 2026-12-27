# تقرير اختبار القبول الحي لمصمم التطبيق المرئي (Live Acceptance Report)

> **تاريخ الفحص:** 2026-12-27  
> **القرار الصريح:** **لا يمكن اعتماد القبول الحي الآن — لم يُنفَّذ أي اختبار حي على Staging أو متصفح أو جهاز Android فعلي لعدم توفر البيئة المطلوبة داخل الحاوية.**  
> **التزام القواعد:** لم يُعدّل الإنتاج، ولم يُستدعَ الإنتاج بأي عملية كتابة، ولم يُدمج إلى `main`، ولم يُنشر APK، ولم تُنفّذ أي عملية حجز أو دفع، ولم يُدَّعَ نجاح أي اختبار لم يُنفَّذ فعليًا.

---

## 1. جرد جاهزية البيئة الحية (أدلة أوامر فعلية)

| المتطلب | الحالة الفعلية | المخرج المرصود |
| --- | --- | --- |
| بيئة **Staging** معزولة عن الإنتاج | **غير متوفرة** | لا توجد أي مفاتيح `staging`/`sandbox` في `.env.example` ولا أي إعدادات `staging.` في `api/` أو `includes/` أو `admin/` أو `config/` |
| أداة **`php` / `php-fpm` / `composer`** | **غير متوفرة** | `MISSING: php`, `MISSING: php-fpm`, `MISSING: composer` |
| قاعدة بيانات **`mysql` / `mariadb` / `mysqld`** | **غير متوفرة** | `MISSING: mysql`, `MISSING: mariadb`, `MISSING: mysqld` |
| حاويات **`docker` / `podman`** | **غير متوفرة** | `MISSING: docker`, `MISSING: podman` |
| متصفح حقيقي أو أتمتة **`chromium` / `chrome` / `firefox` / `playwright` / `xvfb-run`** | **غير متوفرة** | `MISSING` لجميع الأدوات |
| محاكي Android (**`emulator`**) | **غير متوفر** | `MISSING: emulator` |
| جهاز Android متصل عبر **`adb`** | **غير متوفر** | `adb devices -l` أعاد: `List of devices attached` (فارغ) |
| مستودع **Git** | **غير متوفر** | `fatal: not a git repository (or any of the parent directories): .git` |
| ملف **APK التجريبي الجاهز للتثبيت** | **متوفر فعليًا** | `app/build/outputs/apk/debug/app-debug.apk` (**24M**, `Dec 27 20:36`) |

---

## 2. نتائج جميع بنود اختبار القبول الحي (1–10)

> **مفتاح التصنيف المعتمد:**  
> - **ناجح بأدلة فعلية**  
> - **فاشل مع تفاصيل المشكلة**  
> - **غير قابل للتنفيذ بسبب نقص البيئة**  
> - **لم يُختبر**

| # | بند الاختبار | التصنيف | الدليل / السبب |
| --- | --- | --- | --- |
| **1** | تحديد بيئة Staging آمنة ومعزولة عن الإنتاج والتحقق من قاعدة بياناتها وإعداداتها | **غير قابل للتنفيذ بسبب نقص البيئة** | لا يوجد رابط Staging أو بيانات اتصال Staging في هذه البيئة. يجب تزويدنا بنطاق Staging وقاعدة بيانات معزولة قبل أي تنفيذ. |
| **2** | تشغيل فحص `php -l` على الملفات المعدَّلة | **غير قابل للتنفيذ بسبب نقص البيئة** | `php` غير مثبّت داخل الحاوية. |
| **3** | تجربة Migration (`20261227_22` ثم `20261227_23`) على Staging ثم اختبار Rollback | **غير قابل للتنفيذ بسبب نقص البيئة** | `mysql`/`mariadb` غير متوفرين. الملفات الأربعة موجودة وجاهزة مع بصمات SHA-256 أدناه. |
| **4** | فتح لوحة الإدارة من متصفح حقيقي والدخول إلى تبويب المصمم رقم 12 (`?tab=builder`) | **غير قابل للتنفيذ بسبب نقص البيئة** | لا يوجد متصفح أو `playwright` ولا خادم Staging يعمل. |
| **5.1** | تحميل التصميم المنشور داخل المحرر الحي | **لم يُختبر** | معتمد على إتمام البندين 3 و4. |
| **5.2** | تعديل نص والتحقق من المعاينة الفورية في متصفح حقيقي | **لم يُختبر** | معتمد على متصفح حقيقي وخادم Staging *(تم التحقق سابقًا بمحاكاة Node.js فقط ولا يُعدّ قبولًا حيًا)*. |
| **5.3** | إضافة عنصر وترتيبه بالسحب والإفلات الفعلي في المتصفح | **لم يُختبر** | يتطلب متصفحًا حقيقيًا (أحداث HTML5 Drag & Drop لم تُختبر حيًا بعد). |
| **5.4** | حفظ المسودة وإعادة تحميل الصفحة والتأكد من بقاء المسودة | **لم يُختبر** | يتطلب خادم PHP وقاعدة MariaDB Staging. |
| **5.5** | نشر التصميم وإعادة فتح المصمم والتحقق من النسخة المنشورة | **لم يُختبر** | يتطلب خادم PHP وقاعدة MariaDB Staging. |
| **5.6** | التراجع إلى إصدار سابق وإعادة التحميل والتحقق من عدم عودة المسودة القديمة | **لم يُختبر** | يتطلب خادم PHP وقاعدة MariaDB Staging. |
| **6** | اختبار حد 256KB ببيانات عربية وUTF-8 عبر API الحقيقي (`draft` / `publish` / `rollback`) | **غير قابل للتنفيذ بسبب نقص البيئة** | لا يوجد خادم PHP Staging لاستقبال طلبات `PUT`/`POST` الحقيقية. |
| **7** | اختبار القائمة المنشورة الفارغة (`layouts: []`) وانقطاع الاتصال وعودة الاتصال على جهاز حقيقي | **غير قابل للتنفيذ بسبب نقص البيئة** | يتطلب خادم Staging وجهاز Android أو محاكيًا *(مغطّى سابقًا باختبار JVM محلي `RemoteControlAndSyncTest` لكنه ليس اختبارًا حيًا)*. |
| **8** | تثبيت `app-debug.apk` على جهاز Android فعلي والتحقق من التصميم المنشور وبيانات الرحلات/الوجهات/الشركات | **غير قابل للتنفيذ بسبب نقص البيئة** | ملف `app/build/outputs/apk/debug/app-debug.apk` (24M) جاهز، لكن `adb devices -l` فارغ ولا يوجد `emulator`. |
| **9** | التقاط صور وأدلة فعلية (`Screenshots` + سجلات Network/API) لكل مرحلة | **غير قابل للتنفيذ بسبب نقص البيئة** | لا يوجد متصفح ولا جهاز/محاكي Android لالتقاط أي لقطة شاشة حقيقية. |
| **10** | التحقق من عدم مساس التغييرات بالحجوزات أو المدفوعات أو النظام المالي (فحص كود ساكن) | **ناجح بأدلة فعلية** *(فحص كود وSQL ساكن فقط)* | لا توجد أي كتابة أو قراءة لجداول `bookings` أو `payments` أو `wallet` أو `ledger` أو `journal` أو `transactions` أو `commission` أو `balance` أو `invoices` أو `refunds` في ملفات المصمم. *(انظر الدليل التفصيلي بالقسم 3.)* |

---

## 3. الدليل الفعلي للبند 10 (عزل المصمم عن الحجوزات والنظام المالي)

مخرجات الفحص المباشر بالأمر `grep` على:
- `includes/AndroidVisualBuilderService.php`
- `assets/js/admin-visual-builder.js`
- `database/migrations/20261227_23_android_visual_builder.sql`
- `app/src/main/java/com/example/ui/components/DynamicVisualLayoutSection.kt`

1. **لا توجد أي إشارة** إلى: `payments`, `wallet`, `ledger`, `journal`, `transactions`, `commission`, `balance`, `invoices`, `refunds`.
2. الإشارتان الوحيدتان لكلمة `bookings` في `AndroidVisualBuilderService.php`:
   - السطر `95`: تعريف مفتاح شاشة الكتالوج `'key' => 'bookings'`
   - السطر `147`: عنصر تنقل آمن ضمن `SAFE_ACTIONS`
3. **جميع عبارات الكتابة في قاعدة البيانات** داخل `AndroidVisualBuilderService.php`:
   - `INSERT INTO android_app_layouts` (سطران 224 و296)
   - `UPDATE android_app_layouts` (السطور 208 و286 و292 — أرشفة فقط دون حذف)
   - `UPDATE android_app_settings SET config_revision = config_revision + 1, last_config_updated_at = NOW() WHERE id = 1` (السطر 634)
   - **صفر** عبارات `DELETE FROM` أو `DROP TABLE` أو `ALTER TABLE` داخل كود الخدمة.

---

## 4. بصمات الملفات الجاهزة للرفع إلى Staging (SHA-256)

لضمان مطابقة الملفات التي تُرفع إلى بيئة Staging مع النسخة التي اجتازت الاختبارات المحلية:

| الملف | بصمة SHA-256 |
| --- | --- |
| `includes/AndroidVisualBuilderService.php` | `b770002465282065bce419de289a384657cb334c3a96e6799c084c8b92293192` |
| `api/v1/index.php` | `895092cbdf4a62c08f8caa4bb424387f10b12680849884ac5a9195bcb29023fd` |
| `includes/ReferenceService.php` | `ab8a2f53f7e4fa55579aad4b2198feeedb2cb1224a2fc22eb9c8e5043c985670` |
| `includes/TripDisplaySettingsService.php` | `65f31cbca52fcbec06982752288aa9e6b4e195a97cb51bc2efaf713d7a18b7aa` |
| `includes/AndroidAppSettingsService.php` | `332c08b2cb8fcf28d241ca73ae5da07ae1b772ef5d68b244643dc0c0a4646eb0` |
| `assets/js/admin-visual-builder.js` | `75e748355a08811230cece05f04cd4506b7fab5ead72391ab8adc46e161794b9` |
| `assets/js/admin-android-app.js` | `e5a691da98c9b91a04da2da94cc651cae98c2970f4caabc17926f5d58bcff357` |
| `database/migrations/20261227_23_android_visual_builder.sql` | `1ab88e175d31928a593b0c4bfc3a818ba1b09c4f153ecd672dfdb7a5ced1c3f7` |
| `database/migrations/20261227_23_android_visual_builder_rollback.sql` | `0b3d814a698d210df9a6db1d169b16d909bc791025ba2fe426a67ce003a5e924` |

*(يُراعى أيضًا التحقق من تطبيق الترحيل `database/migrations/20261227_22_android_remote_control_sync.sql` قبل `20261227_23`؛ وملف تراجعه: `20261227_22_android_remote_control_sync_rollback.sql`.)*

---

## 5. ما ينقص تحديدًا لإجراء اختبار القبول الحي الكامل

| المطلوب | الغرض |
| --- | --- |
| **1. خادم Staging معزول (PHP 8.2 + MariaDB)** | تشغيل `php -l` وتنفيذ Migrations `22` و`23` واختبار Rollback وتشغيل مسارات `api/v1/index.php` دون لمس الإنتاج. |
| **2. حساب مشرف تجريبي في Staging** بصلاحية `manage_android_app` | اختبار الصلاحيات والـ CSRF ودورة المسودة → النشر → التراجع في متصفح حقيقي. |
| **3. متصفح حقيقي** (أو Chrome/Playwright) | تنفيذ السحب والإفلات الفعلي والتقاط لقطات شاشة المحرر والمعاينة الفورية وسجلات Network/API. |
| **4. جهاز Android حقيقي** (مع تفعيل USB Debugging) أو محاكي | تثبيت `app/build/outputs/apk/debug/app-debug.apk` (مع توجيهه لـ Staging) والتقاط صور قبل/بعد النشر وبعد التراجع وأثناء انقطاع الإنترنت وعودته. |

> **تنبيه مهم لتطبيق Android على Staging:** ملف `app-debug.apk` الحالي يبدأ بعنوان الإنتاج الافتراضي (`https://hayyansaffer.mihosting.site/api/v1/`). لا تختبر النشر عليه على الإنتاج — استخدم بيئة Staging مستقلة وأضف مضيف Staging إلى قائمة المضيفين الموثوقين أو ابنِ نسخة اختبار تشير لرابط Staging فقط.

---

## 6. قائمة التحقق التنفيذية السريعة لك على Staging (دون لمس الإنتاج)

```bash
# 1) فحص PHP بعد رفع الملفات إلى Staging
php -l includes/AndroidVisualBuilderService.php \
  includes/ReferenceService.php \
  includes/TripDisplaySettingsService.php \
  includes/AndroidAppSettingsService.php \
  api/v1/index.php

# 2) نسخة احتياطية لقاعدة Staging قبل الترحيل
mysqldump -u <STAGING_USER> -p <STAGING_DB> > backup_before_builder.sql

# 3) تنفيذ الترحيلين بالترتيب ثم التحقق من الجدول
mysql -u <STAGING_USER> -p <STAGING_DB> < database/migrations/20261227_22_android_remote_control_sync.sql
mysql -u <STAGING_USER> -p <STAGING_DB> < database/migrations/20261227_23_android_visual_builder.sql
mysql -u <STAGING_USER> -p <STAGING_DB> -e "SHOW TABLES LIKE 'android_app_layouts'; SHOW COLUMNS FROM android_app_settings LIKE 'config_revision';"

# 4) اختبار Rollback على نسخة Staging تجريبية فقط ثم إعادة التطبيق
mysql -u <STAGING_USER> -p <STAGING_DB> < database/migrations/20261227_23_android_visual_builder_rollback.sql
mysql -u <STAGING_USER> -p <STAGING_DB> < database/migrations/20261227_23_android_visual_builder.sql

# 5) التحقق السريع من المسارات (يجب ألا يعيد /layouts أي مسودات، ويجب أن يعيد /builder كود 401 دون جلسة)
curl -i "https://<STAGING_HOST>/api/v1/index.php?route=settings/android-app/layouts"
curl -i "https://<STAGING_HOST>/api/v1/index.php?route=admin/android-app/builder"
```

---

## 7. ملخص القرار النهائي

- **ناجح بأدلة فعلية:** بند **10** (العزل الكامل عن الحجوزات والمدفوعات والنظام المالي عبر الفحص الساكن للكود وSQL) + جاهزية ملف `app-debug.apk` (24M) وبصمات SHA-256 لجميع ملفات Staging.
- **فاشل:** لا يوجد فشل مسجَّل في الاختبارات التي أمكن تنفيذها.
- **غير قابل للتنفيذ بسبب نقص البيئة:** البنود **1، 2، 3، 4، 6، 7، 8، 9**.
- **لم يُختبر:** خطوات الدورة الحية التفصيلية **5.1 – 5.6**.
- **الانتقال إلى الإنتاج:** **مرفوض حتى الآن** — يُشترط استكمال البنود على Staging ومتصفح حقيقي وجهاز Android فعلي وتوثيق الصور والأدلة وأخذ موافقتك الصريحة أولًا.
