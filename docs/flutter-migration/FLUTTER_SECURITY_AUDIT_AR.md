# FLUTTER_SECURITY_AUDIT_AR — تدقيق أمان تطبيق Flutter وواجهات API

**المرجع:** `e12293b` • **النوع:** تدقيق قراءة كود (ليس اختبار اختراق حي).

---

## 1. تخزين الرموز والجلسة

| البند | Flutter | الأصلي | التقييم |
|---|---|---|---|
| وسيط التخزين | `flutter_secure_storage` (EncryptedSharedPreferences / iOS Keychain `first_unlock_this_device`) | Android Keystore AES/GCM + DataStore | ✅ آمن |
| ما يُخزَّن مشفّرًا | Bearer, CSRF, Cookies, TrustToken, DeviceId | نفسها | ✅ |
| ما يُخزَّن عاديًّا | اللغة/الثيم/المنطقة/onboarding | مماثل | ✅ لا أسرار |
| `allowBackup` | `false` + `fullBackupContent=false` | — | ✅ يمنع نسخ الجلسة احتياطيًا |
| `cleartextTrafficPermitted` | `false` + ثقة بشهادات النظام فقط | — | ✅ |

## 2. المصادقة (Bearer) و CSRF

- **Bearer:** رأس `Authorization: Bearer <token>`؛ الخادم يتحقق من `api_tokens` (SHA-256, `revoked_at IS NULL`, `expires_at > NOW()`). الرمز 64 hex، صلاحية 30 يومًا. **لا تجديد دوّار** (نقطة تحسين).
- **CSRF:** [`Security::assertCsrf()`](../../includes/Security.php) عبر `hash_equals`. [`assertCsrfOrBearer()`](../../includes/Security.php#L82) يسمح بمرور Bearer فقط عند غياب جلسة المتصفح ⇒ لا يُفتح ثغرة CSRF لأن طلبات التطبيق لا تحمل كوكي تلقائي.
- **إعادة محاولة CSRF في Flutter:** تُستثنى `bookings` و`/payments/` ⇒ لا تكرار حجز/دفع. ✅

## 3. الصلاحيات والفصل

- مسارات الإدارة تتطلب `assertCsrf()` فقط (متصفح) + فحص صلاحية في الخدمات (`assertManage`, `DesignTokenService::canManage/canPublish`).
- `cms.design.manage`/`cms.design.publish` ممنوحة لـ `super_admin` و`content_manager` فقط (تحقّق مباشر من القاعدة).
- **مبدأ مطبَّق:** الصلاحيات تُفحص على الخادم، لا إخفاء أزرار فقط. ✅ (يجب التأكيد في المرحلة D أن كل مسار إداري يستدعي فحص صلاحية صريحًا).

## 4. الروابط والشبكة والملفات

- لا localhost في التطبيق الرسمي؛ قائمة مضيفين محظورة في `network_config.dart`.
- كشف WAF/الاستضافة وتصنيفه أمنيًّا.
- رفع الملفات (صورة/إيصال/جواز) عبر multipart إلى مسارات محمية.

## 5. عدم تسجيل الأسرار

- يجب تأكيد عدم تسجيل كلمات المرور/OTP/الرموز في Logs (طلب صريح). **لم يُتحقَّق منه بالكامل** — بند للمرحلة D.

## 6. الثغرات/المخاطر

| # | البند | الخطورة | الإجراء |
|---|---|---|---|
| 1 | لا تجديد/إبطال دوري لرمز Bearer (30 يومًا) | متوسطة | مراجعة سياسة الجلسة (المرحلة D) |
| 2 | توقيع Flutter = debug ⇒ خطر بناء/توزيع غير موقّع صحيحًا | مرتفعة للنشر | المرحلة C/I |
| 3 | تعذّر اختبار اختراق حي | متوسطة | اختبار على Staging + جهاز حقيقي |
| 4 | تأكيد عدم تسجيل الأسرار في Logs | متوسطة | تدقيق مرحلة D |

## 7. الخلاصة

الأساس الأمني سليم (تخزين مشفّر، CSRF/Bearer متسق، صلاحيات خادمية، منع cleartext). المخاطر المتبقية تشغيلية/نشرية (توقيع، تجديد الرمز) وليست ثغرات مباشرة في الكود المراجَع.
