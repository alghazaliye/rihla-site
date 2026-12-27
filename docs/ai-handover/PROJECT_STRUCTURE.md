# PROJECT_STRUCTURE.md

## خريطة المجلدات الرئيسية

- `admin/`: صفحات لوحة التحكم للإدارة والشركات.
- `api/v1/`: واجهة برمجة التطبيقات (API) التي يستهلكها التطبيق.
- `assets/`: الملفات الثابتة (CSS, JS, Images).
- `classes/`: الطبقات الجوهرية مثل `Database.php`.
- `config/`: ملفات الإعدادات (`config.php`, `database.php`).
- `database/`: ملفات SQL والهجرات (Migrations).
- `docs/`: التوثيق العام ونظام الذاكرة (`ai-handover`).
- `includes/`: الخدمات المنطقية (Services) مثل `Auth.php`, `BookingService.php`.
- `mobile/`: تطبيق Android الأصلي (Kotlin/Compose).
- `uploads/`: الملفات المرفوعة (شعارات، صور حافلات، بروفايلات).
- `_backups/`: نسخ احتياطية للمكونات المستبدلة.
