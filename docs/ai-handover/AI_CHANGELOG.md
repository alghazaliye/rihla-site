# AI_CHANGELOG.md

| التاريخ | النموذج | وصف التغيير | الملفات المتأثرة |
| :--- | :--- | :--- | :--- |
| 2026-12-14 | TRAE Agent | استبدال تطبيق Android Native | `mobile/` |
| 2026-12-14 | TRAE Agent | إنشاء نظام الذاكرة الدائم | `docs/ai-handover/` |
| 2026-12-14 | TRAE Agent | تدقيق البيئة وقاعدة البيانات (PHP 8.2.4، MariaDB 10.4.28 على 3307، 92 جدولاً) وتحديث ملفات الذاكرة بالبيانات المتحقق منها | `docs/ai-handover/START_HERE.md`, `CURRENT_PROJECT_STATUS.md`, `DATABASE_REFERENCE.md`, `GIT_HANDOVER.md`, `LAST_SESSION.md` |
| 2026-12-16 | TRAE Agent | ترحيل قاعدة البيانات `android_api_migration.sql`: إنشاء 11 جدولاً جديداً (الإجمالي المتحقق بعد الترحيل: 104) + تعديلات ALTER على users/passengers/user_devices/security_settings | `database/android_api_migration.sql`, `docs/ai-handover/DATABASE_REFERENCE.md` |
| 2026-12-16 | TRAE Agent | إضافة 13 خدمة PHP جديدة (إعدادات التسجيل/التأشيرات/قواعد الجواز/حقول المسافر/قوالب التذاكر/إعدادات تطبيق Android/الأجهزة الموثوقة/المسافرون المحفوظون/الوثائق الآمنة/المناطق الزمنية) | `includes/` (13 ملف خدمة جديد) |
| 2026-12-16 | TRAE Agent | إضافة صلاحيات إدارة جديدة لتغطية الوحدات الجديدة | `includes/AdminService.php` |
| 2026-12-16 | TRAE Agent | دعم مصادقة Bearer بجانب CSRF (`assertCsrfOrBearer`, `hasBearerToken`) | `includes/Security.php` |
| 2026-12-16 | TRAE Agent | توسيع إعدادات الأمان/الجلسات/الأجهزة الموثوقة وتعقّب الجلسات | `includes/Auth.php` |
| 2026-12-16 | TRAE Agent | قسم API جديد في `api/v1/index.php` (الأسطر ~2189–2636): ~70 نقطة نهاية عامة/حساب/إدارة | `api/v1/index.php` |
| 2026-12-16 | TRAE Agent | تحديث توثيق التسليم في `docs/ai-handover/` بحالة المراحل الست والملفات الجديدة | `docs/ai-handover/` |
