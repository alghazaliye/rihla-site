# تطبيق رحلة المحمول (Flutter)

تطبيق Flutter للربط المباشر مع واجهة PHP REST API الخاصة بمنصة «رحلة» عبر معامل `route` (`api/v1/index.php?route=...`).

## 1. إعداد منصة Android والتشغيل

من داخل مجلد `mobile/` نفّذ الأوامر التالية:

```bash
cd mobile
flutter pub get
flutter analyze
flutter test
```

لتشغيل التطبيق على هاتف Android متصل بالشبكة المحلية أو **Tailscale**:

```bash
flutter run --dart-define=RIHLA_API_BASE_URL=http://100.88.166.4:8081/rihla-site/api/v1/index.php
```

وعند التشغيل على **محاكي Android** على نفس الكمبيوتر:

```bash
flutter run --dart-define=RIHLA_API_BASE_URL=http://10.0.2.2:8081/rihla-site/api/v1/index.php
```

وفي نسخة الإنتاج (`release`) استخدم رابط `https://` فقط، حيث إن `mobile/android/app/src/debug/` يسمح باتصالات HTTP غير المشفرة للتطوير المحلي فقط بينما تبقى نسخة الإنتاج مقيدة بـ HTTPS.

## 2. آلية الجلسة والأمان

- يحفظ `ApiClient` ملفات تعريف الارتباط (`Cookie: PHPSESSID=...`) و`X-CSRF-Token` و`Authorization: Bearer <token>` عبر `flutter_secure_storage`.
- عند بدء التشغيل يُطلب `health` لحفظ الجلسة و`csrf_token` ثم `countries` و`cities?country_id=...` و`payment-options`.
- عند تسجيل الدخول عبر `auth/login` (أو التحقق من `202` عبر `auth/otp/*` ثم `auth/otp/verify`)، يطلب التطبيق `POST auth/token` بالجسم `{"name":"تطبيق رحلة Android"}` ويحفظ الرمز بأمان دون تسجيل كلمات المرور أو التوكنات أو بيانات المسافرين في السجلات.
