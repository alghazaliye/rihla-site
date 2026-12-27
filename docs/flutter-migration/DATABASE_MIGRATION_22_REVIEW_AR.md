# DATABASE_MIGRATION_22_REVIEW_AR — مراجعة ترحيل قاعدة البيانات 22

**الملف:** `database/migrations/20261227_22_android_remote_control_sync.sql`
**Rollback:** `database/migrations/20261227_22_android_remote_control_sync_rollback.sql`
**الحالة على القاعدة الحية:** ❌ **غير مُطبَّق** (مؤكَّد عبر `information_schema`).
**النوع:** مراجعة قراءة فقط — لم يُنفَّذ أي DDL.

---

## 1. ماذا يفعل الترحيل

| # | العملية | الأمان |
|---|---|---|
| 1 | إضافة **17 عمودًا** إلى `android_app_settings` (`config_revision, active_env, api_url_fallback, retry_max_attempts, sync_interval_minutes, app_description, dark_mode_policy, font_family, force_direction, price_show_fees, price_show_discounts, price_show_taxes, last_connection_test_latency_ms, last_connection_test_http_code, last_connection_test_message, last_client_sync_at, last_config_updated_at`) | `ADD COLUMN IF NOT EXISTS` |
| 2 | إضافة **7 أعمدة** إلى `android_app_versions` (`latest_build_number, min_build_number, apk_sha256, apk_signer_sha256, release_notes, published_at, is_disabled`) | `ADD COLUMN IF NOT EXISTS` |
| 3 | إنشاء `android_app_releases` (سجل إصدارات تاريخي) | `CREATE TABLE IF NOT EXISTS` |
| 4 | بذر الإصدار الحالي من `android_app_versions` إذا كان السجل فارغًا | `INSERT ... WHERE NOT EXISTS` |
| 5 | ضبط `api_url_production` و`trusted_api_hosts` الافتراضيين عند الفراغ فقط | `UPDATE ... WHERE ... = ''` |

**التقييم:** إضافي بالكامل، **لا يعدّل أو يحذف** أي عمود/جدول قائم، **لا يمسّ** أي جدول مالي/حجوزات/أرصدة/عمولات. **آمن لإعادة التنفيذ** (idempotent) على MariaDB 10.4+.

---

## 2. مقارنة مع القاعدة الفعلية

| العنصر | متوقع بعد الترحيل | الفعلي الآن |
|---|---|---|
| `android_app_releases` | موجود | ❌ مفقود |
| أعمدة `android_app_settings` (17) | موجودة | ❌ كلها مفقودة |
| أعمدة `android_app_versions` (7) | موجودة | ❌ كلها مفقودة |

⇒ الترحيلان `23` و`28` طُبِّقا بينما `22` لم يُطبَّق (ترتيب مكسور).

## 3. التبعيات

- **ترحيل 23 (Visual Builder):** اعتماد **ناعم** — `AndroidVisualBuilderService::bumpAppConfigRevision()` يتحقق من وجود `config_revision` قبل الترقية؛ غيابه يُعطّل الميزة صامتةً دون خطأ.
- **ترحيل 28 (Design Center):** مستقل تمامًا.
- **الكود (PHP/Kotlin):** `AndroidAppSettingsService`/`AndroidAppVersionService` يستخدمان حماية `hasColumn`/`hasTable` ⇒ لا انهيار، إنما تدهور وظيفي. `createRelease`/`toggleRelease` تُعيد 409 `MIGRATION_REQUIRED`.

## 4. توافقه مع Flutter

- Flutter يستهلك `settings/android-app/sync` ويقرأ `config_revision`. حال غياب العمود يُستخدم الافتراضي (1) وتظل المزامنة تعمل بالوضع الكامل (بلا `up_to_date` التدريجي الفعّال دائمًا).
- سجل الإصدارات (`android_app_releases`) غير مستخدَم من Flutter حاليًا؛ لكن إدارته من اللوحة تحتاجه.

## 5. خطة التطبيق (Staging أولًا — بموافقة)

1. نسخة كاملة من قاعدة الإنتاج إلى قاعدة Staging.
2. تنفيذ الترحيل عبر `tools/run_migration.php 20261227_22_android_remote_control_sync.sql` (CLI فقط، ليس وقت تشغيل).
3. تحقق: وجود الجدول + 17 + 7 أعمدة + `schema_migrated=true`.
4. اختبار وظيفي: `/admin/android-app/overview`، `/releases`، `/versions`، و`sync` مع `since_revision`.
5. اختبار Rollback: تنفيذ ملف الـ rollback على Staging ثم الاسترجاع من النسخة.

## 6. خطة Rollback (قابلة للاختبار)

- `DROP TABLE IF EXISTS android_app_releases` + `DROP COLUMN IF EXISTS` لكل الأعمدة المضافة (17+7).
- **تحذير:** يجب أخذ نسخة احتياطية قبل التراجع إن سُجّلت إصدارات بعد الترحيل.
- التحقق من نجاح التراجع: تأكيد إزالة الأعمدة/الجدول وعودة `schema_migrated=false`.

## 7. الأثر على النظام الحالي

- **إيجابي:** تفعيل المزامنة التدريجية (`since_revision`)، سجل الإصدارات، أعلام العرض/الثيم، بيانات سلامة APK.
- **مخاطر:** منخفضة (إضافي/idempotent). الأثر الوحيد على قيمتين نصّيتين (`api_url_production`, `trusted_api_hosts`) **مشروط بالفراغ** فقط.

## 8. القرار

لا يُنفَّذ على الإنتاج إلا بعد: نجاح اختبار Staging + موافقة صريحة + تقرير نتائج.
