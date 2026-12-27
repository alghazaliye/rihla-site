-- =====================================================================
-- المرحلة 1 (P0) — إصلاحات المشاكل الحرجة
-- منصة رِحلة | MariaDB 10.4.28 | التاريخ: 2026-12-19
-- المرجع: DATABASE_AUDIT.md / DATA_INTEGRITY_AUDIT.md / برومبت الترحيل
-- ملاحظة: كل الأوامر آمنة وقابلة لإعادة التنفيذ (idempotent) بقدر الإمكان.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1.1 [P0] agent_wallets — تصحيح used_debt للمحافظ ذات الرصيد السالب
-- المشكلة: المحفظة id=4 (agent_id=3) رصيدها -20000 مع used_debt=0.
-- الأثر: used_debt يمثّل الدين المستخدم؛ تركه صفراً يخفي تجاوز حد الائتمان.
-- ---------------------------------------------------------------------
UPDATE agent_wallets
   SET used_debt = ABS(balance)
 WHERE balance < 0
   AND used_debt = 0;

-- 1.1b [P0] حظر الوكلاء الذين تجاوزوا حد الائتمان (رصيد < -credit_limit)
UPDATE agents a
  INNER JOIN agent_wallets w ON w.agent_id = a.id
   SET a.status = 'financially_blocked'
 WHERE w.balance < -w.credit_limit
   AND a.status = 'active';

-- ---------------------------------------------------------------------
-- 1.2 [P0] إزالة حقل password من android_app_error_reports.details_json
-- المشكلة: تسريب كلمة مرور نصية داخل تقرير خطأ التطبيق (صف واحد).
-- ---------------------------------------------------------------------
UPDATE android_app_error_reports
   SET details_json = JSON_REMOVE(details_json, '$.password')
 WHERE JSON_CONTAINS_PATH(details_json, 'one', '$.password') = 1;

-- ---------------------------------------------------------------------
-- 1.3 [P0] api_tokens.token_hash
-- الحالة: INDEX UNIQUE باسم token_hash موجود مسبقاً (تم التحقق عبر SHOW INDEX).
-- لذلك لا حاجة لأي إجراء — تم تسجيله في السجل لتوثيق عدم الحاجة.
-- ---------------------------------------------------------------------

-- ---------------------------------------------------------------------
-- 1.4 [P0] android_app_settings — عنوان API للتطوير + المضيفون الموثوقون
-- المسار الفعلي للمشروع: http://localhost:8081/rihla-site  → API: /api/v1
-- مضيف محاكي Android المقابل للمضيف المحلي: 10.0.2.2
-- ملاحظة: عناوين الإنتاج/الاختبار (staging/production) تُركت فارغة لأنها
-- غير معروفة، ويجب أن يضبطها المدير من لوحة الإعدادات.
-- ---------------------------------------------------------------------
UPDATE android_app_settings
   SET api_url_development = 'http://10.0.2.2:8081/rihla-site/api/v1'
 WHERE id = 1
   AND (api_url_development IS NULL OR api_url_development = '');

UPDATE android_app_settings
   SET trusted_api_hosts = JSON_ARRAY('10.0.2.2:8081')
 WHERE id = 1
   AND (trusted_api_hosts IS NULL OR trusted_api_hosts IN ('', '[]'));
