# تدقيق واجهات API وتطبيق Android — مشروع «رِحلة» (Rihla)

> نوع العمل: **تدقيق فقط (قراءة)**. لم يُعدَّل أي ملف من ملفات المشروع، ولم تُنفَّذ أي كتابة على قاعدة البيانات.
> النطاق: `api/v1/index.php` (نقطة الدخول الوحيدة)، الخدمات في `includes/`، وتطبيق Android في `mobile/`.
> المنهجية: قراءة الكود فعلياً + جرد `information_schema` (جداول/فهارس/أعمدة) عبر سكربت قراءة خارجي.
> تصنيف الخطورة: **P0** (خطر حرج) — **P1** (خطر عالٍ) — **P2** (متوسط) — **P3** (منخفض) — **INFO** (معلوماتي).
> ما لم يُفحص فعلياً يُوسم صراحةً بـ «غير متحقق».

---

## 1. الملخّص التنفيذي

- واجهة الـ API موحّدة بنقطة دخول واحدة `api/v1/index.php` تُوجَّه عبر بارامتر `?route=` (مع إعادة كتابة عبر `.htaccess`).
- إجمالي **معالجات المسار (route×method)** المعلَنة في الكود: **270** = **151** بنمط `if ($route === '...')` + **119** بنمط `preg_match('#^...$#')`.
  بعد استبعاد **4 معالجات مكرّرة (كود ميت)** تصبح **~266** نقطة نهاية فعّالة.
- نقاط النهاية **المتاحة بلا مصادقة**: **~39** (عامة / بحاجة CSRF فقط / webhook).
- نقاط النهاية **المحمية بمصادقة `requireUser` بدون فحص صلاحية صريح في طبقة التوجيه**: **~121**.
- نقاط النهاية **المحمية بفحص صلاحية `requirePermissions`**: **~109**.
- مصادقة مزدوجة: **جلسة ويب** (cookie + `user_sessions.session_hash`) و/أو **Bearer token** عبر جدول `api_tokens` (يُخزَّن كـ `sha256`، صلاحية 30 يوماً).
- **CSRF** إلزامية على كل المسارات المعدِّلة (`Security::assertCsrf()` بمقارنة `hash_equals`) عبر هدر `X-CSRF-Token`.
- عقود Retrofit في `RihlaApiService.kt`: جميع المسارات المُعلَنة **موجودة فعلاً** في `api/v1/index.php` (لا انحراف مسارات).

---

## 2. جدول جرد نقاط النهاية (Endpoint Inventory)

الأعمدة: **المصادقة** = نوع الحارس؛ **الصلاحية** = صلاحية مطلوبة عبر `requirePermissions`. الدليل = رقم السطر في `api/v1/index.php`.

### 2.1 مسارات عامة / صحّة / لغة

| # | المسار | الطريقة | المصادقة | الصلاحية | دليل/ملاحظة |
|---|--------|---------|----------|----------|-------------|
| 1 | `` (جذر) | GET | لا | — | L75 → يعادل health |
| 2 | `health` | GET | لا | — | L203، يعيد `csrf_token` |
| 3 | `auth/me` | GET | اختياري (`currentUser`) | — | L83 (معالج مبكر، يعيد المستخدم أو لا شيء) |
| 4 | `language/context` | GET | لا | — | L120 |
| 5 | `language/set` | POST | CSRF فقط | — | L127، `currentUser` ناعم L130 |

### 2.2 مسارات المصادقة / OTP

| # | المسار | الطريقة | المصادقة | الصلاحية | دليل/ملاحظة |
|---|--------|---------|----------|----------|-------------|
| 6 | `auth/otp/channels` | GET | لا | — | L211 |
| 7 | `auth/otp/registration/request` | POST | CSRF | — | L217 |
| 8 | `auth/otp/login/request` | POST | CSRF | — | L222 |
| 9 | `auth/otp/password-reset/request` | POST | CSRF | — | L227 |
| 10 | `auth/otp/verify` | POST | CSRF | — | L232 |
| 11 | `auth/password/reset` | POST | CSRF | — | L240 |
| 12 | `auth/otp/resend` | POST | CSRF | — | L245 |
| 13 | `auth/otp/status` | GET | لا | — | L250 |
| 14 | `auth/register` | POST | CSRF | — | L254 |
| 15 | `auth/login` | POST | CSRF + Rate-Limit | — | L266، `login_attempts` |
| 16 | `auth/logout` | POST | CSRF | — | L344 |
| 17 | `auth/me` | GET | `requireUser` | — | L350 (مكرّر مع L83) |
| 18 | `auth/me` | PUT | CSRF+`requireUser` | — | L355 |
| 19 | `auth/me/verification/request` | POST | CSRF+`requireUser` | — | L362 |
| 20 | `auth/me/sessions` | GET | `requireUser` | — | L368 |
| 21 | `auth/me/sessions/{id}/revoke` | POST | CSRF+`requireUser` | — | L373 |
| 22 | `auth/me/sessions/revoke-others` | POST | CSRF+`requireUser` | — | L380 |
| 23 | `auth/me/activity` | GET | `requireUser` | — | L386 |
| 24 | `auth/me/customer-profile` | GET | `requireUser` | — | L436 |
| 25 | `auth/me/customer-profile` | PUT | CSRF+`requireUser` | — | L441 |
| 26 | `auth/me/profile-image` | POST | CSRF+`requireUser` | — | L447 (multipart) |
| 27 | `auth/token` | POST | CSRF+`requireUser` | — | L454 (إصدار Bearer، 201) |
| 28 | `auth/refresh` | POST | `requireUser` | — | L462 |

### 2.3 إدارة OTP (أدمن)

| # | المسار | الطريقة | المصادقة | الصلاحية | دليل |
|---|--------|---------|----------|----------|------|
| 29 | `admin/otp-settings` | GET | `requirePermissions` | `manage_settings` | L278 |
| 30 | `admin/otp-settings` | PUT | CSRF+Perm | `manage_settings` | L283 |
| 31 | `admin/otp-logs` | GET | Perm | `manage_settings` | L289 |
| 32 | `admin/otp-test` | POST | CSRF+Perm | `manage_settings` | L294 |
| 33 | `admin/otp-providers` | GET | Perm | `manage_settings` | L300 |
| 34 | `admin/otp-providers` | POST | CSRF+Perm | `manage_settings` | L305 |
| 35 | `admin/otp-providers/{id}` | PUT | CSRF+Perm | `manage_settings` | L311 |
| 36 | `admin/otp-providers/{id}` | DELETE | CSRF+Perm | `manage_settings` | L319 |
| 37 | `admin/otp-providers/{id}/status` | PUT | CSRF+Perm | `manage_settings` | L325 |
| 38 | `admin/otp-providers/{id}/default` | POST | CSRF+Perm | `manage_settings` | L332 |
| 39 | `admin/otp-providers/{id}/test` | POST | CSRF+Perm | `manage_settings` | L338 |

### 2.4 اللغات والترجمات

| # | المسار | الطريقة | المصادقة | الصلاحية | دليل |
|---|--------|---------|----------|----------|------|
| 40 | `admin/languages` | GET | Perm | `languages.view` | L139 |
| 41 | `admin/languages` | POST | CSRF+Perm | `languages.create` | L148 |
| 42 | `admin/languages/{id}` | PUT | CSRF+Perm | `languages.update` | L160 |
| 43 | `admin/translations` | GET | Perm | `translations.view` | L172 |
| 44 | `admin/translations` | POST | CSRF+Perm | `translations.update` | L181 |
| 45 | `admin/translations/{id}` | PUT | CSRF+Perm | `translations.update` | L192 |

### 2.5 الأمن والجلسات (أدمن)

| # | المسار | الطريقة | المصادقة | الصلاحية | دليل |
|---|--------|---------|----------|----------|------|
| 46 | `admin/security/sessions` | GET | Perm | `manage_users` | L391 |
| 47 | `admin/security/overview` | GET | Perm | `manage_users` | L396 |
| 48 | `admin/security/settings` | GET | Perm | `manage_users` | L406 |
| 49 | `admin/security/settings` | PUT | CSRF+Perm | `manage_users` | L411 |
| 50 | `admin/security/activity` | GET | Perm | `manage_users` | L417 |
| 51 | `admin/security/sessions/{id}/revoke` | POST | CSRF+Perm | `manage_users` | L422 |
| 52 | `admin/security/sessions/{id}/block-device` | POST | CSRF+Perm | `manage_users` | L429 |

### 2.6 البيانات المرجعية العامة

| # | المسار | الطريقة | المصادقة | دليل |
|---|--------|---------|----------|------|
| 53 | `countries` | GET | عام | L467 |
| 54 | `currencies` | GET | عام | L471 |
| 55 | `cities` | GET | عام (`country_id` اختياري) | L475 |
| 56 | `stations` | GET | عام | L483 |
| 57 | `companies` | GET | عام | L491 (استعلامات فرعية للتقييمات) |
| 58 | `contact-channels` | GET | عام | L495 |
| 59 | `site-settings` | GET | عام | L499 |
| 60 | `public-page-settings` | GET | عام | L503 |
| 61 | `trip-display-public` | GET | عام | L547 |
| 62 | `payment-options` | GET | عام | L551 |

### 2.7 الإعدادات (أدمن)

| # | المسار | الطريقة | المصادقة | الصلاحية | دليل |
|---|--------|---------|----------|----------|------|
| 63 | `admin/public-page-settings` | GET | Perm | `manage_settings` | L509 |
| 64 | `admin/public-page-settings/{page}` | PUT | CSRF+Perm | `manage_settings` | L514 |
| 65 | `admin/site-settings` | GET | Perm | `manage_settings` | L520 |
| 66 | `admin/site-settings` | PUT | CSRF+Perm | `manage_settings` | L525 |
| 67 | `admin/password-policy` | GET | Perm | `manage_settings` | L531 |
| 68 | `admin/password-policy` | PUT | CSRF+Perm | `manage_settings` | L536 |
| 69 | `admin/trip-display-settings` | GET | Perm | `manage_settings` | L542 |
| 70 | `admin/trip-display-settings` | PUT | CSRF+Perm | `manage_settings` | L646 |
| 71 | `admin/site-settings/media` | POST | CSRF+Perm | `manage_settings` | L681 |

### 2.8 المدفوعات والفواتير والبنوك

| # | المسار | الطريقة | المصادقة | الصلاحية | دليل |
|---|--------|---------|----------|----------|------|
| 72 | `payments/webhook/moyasar` | POST | عام (webhook) | — | L560 |
| 73 | `admin/tax-settings` | GET | Perm | `manage_settings` | L573 |
| 74 | `admin/tax-settings` | PUT | CSRF+Perm | `manage_settings` | L578 |
| 75 | `admin/payment-settings` | GET | Perm | `manage_settings` | L584 |
| 76 | `admin/payment-settings` | PUT | CSRF+Perm | `manage_settings` | L589 |
| 77 | `admin/payment-settings` | POST | CSRF+Perm | `manage_settings` | L595 |
| 78 | `admin/payment-settings/{id}` | DELETE | CSRF+Perm | `manage_settings` | L601 |
| 79 | `admin/payment-settings/{id}/test` | POST | CSRF+Perm | `manage_settings` | L607 |
| 80 | `bookings/{id}/payments/hosted` | POST | CSRF+`requireUser` | — | L613 |
| 81 | `payments/attempts/{id}` | GET | `requireUser` | — | L619 |
| 82 | `payments/return` | GET | `requireUser` | — | L624 |
| 83 | `admin/payments` | GET | Perm | `manage_settings` | L629 |
| 84 | `admin/invoices` | GET | Perm | `manage_settings` | L634 |
| 85 | `admin/payments/{id}/refund` | POST | CSRF+Perm | `manage_settings` | L639 |
| 86 | `admin/banks` | GET | Perm | `manage_settings` | L652 |
| 87 | `admin/banks` | POST | CSRF+Perm | `manage_settings` | L657 |
| 88 | `admin/banks/{id}` | PUT | CSRF+Perm | `manage_settings` | L663 |
| 89 | `admin/banks/{id}/status` | PUT | CSRF+Perm | `manage_settings` | L669 |
| 90 | `admin/trips/{id}/bookings` | GET | Perm | `manage_trips` | L676 |

### 2.9 التواصل

| # | المسار | الطريقة | المصادقة | الصلاحية | دليل |
|---|--------|---------|----------|----------|------|
| 91 | `contact-messages` | POST | CSRF | — | L687 |
| 92 | `admin/contact-messages` | GET | Perm | `manage_settings` | L693 |
| 93 | `admin/contact-messages/{id}/status` | PUT | CSRF+Perm | `manage_settings` | L698 |

### 2.10 المسارات العامة للرحلات والمقاعد

| # | المسار | الطريقة | المصادقة | دليل |
|---|--------|---------|----------|------|
| 94 | `routes` | GET | عام | L705 (**بلا LIMIT**) |
| 95 | `routes/{id}` | GET | عام | L713 |
| 96 | `trips/upcoming` | GET | عام (`currentUser` ناعم L730) | L728 |
| 97 | `trips/search` | GET | عام (`currentUser` L745) | L735 |
| 98 | `trips/{id}/seats` | GET | عام (`currentUser` L755) | L750 |
| 99 | `trips/{id}` | GET | عام (`currentUser` L761) | L760 |

### 2.11 الحجوزات والتذاكر

| # | المسار | الطريقة | المصادقة | الصلاحية | دليل |
|---|--------|---------|----------|----------|------|
| 100 | `bookings` | POST | CSRF+`requireUser` | — | L766 |
| 101 | `bookings` | GET | `requireUser` | — | L773 (**بلا LIMIT**) |
| 102 | `bookings/{id}/confirm` | PUT | CSRF+Perm | `confirm_booking` | L778 |
| 103 | `bookings/{id}/payment` | PUT | CSRF+Perm | `receive_payment` | L785 |
| 104 | `bookings/{id}/reject` | PUT | CSRF+Perm | `reject_booking` | L792 |
| 105 | `bookings/{id}/receipt` | POST | CSRF+`requireUser` | — | L800 (multipart) |
| 106 | `bookings/{id}/cancel` | POST | CSRF+`requireUser` | — | L807 |
| 107 | `bookings/{id}` | GET | `requireUser` | — | L815 |
| 108 | `bookings/{id}` | DELETE | CSRF+`requireUser` | — | L820 |
| 109 | `bookings/{id}/passengers` | PUT | CSRF+`requireUser` | — | L827 |
| 110 | `bookings/{id}/review` | POST | CSRF+`requireUser` | — | L834 |
| 111 | `tickets/verify/{token}` | GET | عام | — | L841 |
| 112 | `tickets` | GET | `requireUser` | — | L857 (**بلا LIMIT** + 4 استعلامات فرعية/صف) |
| 113 | `tickets/{id}` | PUT | CSRF+Perm | `confirm_booking` | L906 |
| 114 | `tickets/{id}` | GET | `requireUser` | — | L913 |

### 2.12 CMS (عام + أدمن)

| # | المسار | الطريقة | المصادقة | الصلاحية | دليل |
|---|--------|---------|----------|----------|------|
| 115 | `cms/pages` | GET | عام | — | L935 |
| 116 | `cms/menus` | GET | عام | — | L941 |
| 117 | `cms/contact-branches` | GET | عام | — | L945 |
| 118 | `cms/settings` | GET | عام | — | L949 |
| 119 | `cms/pages/{slug}` | GET | عام | — | L953 |
| 120 | `admin/cms/pages` | GET | Perm | `manage_settings` | L964 |
| 121 | `admin/cms/languages` | GET | Perm | `manage_settings` | L969 |
| 122 | `admin/cms/pages` | POST | CSRF+Perm | `manage_settings` | L974 |
| 123 | `admin/cms/pages/reorder` | POST | CSRF+Perm | `manage_settings` | L980 |
| 124 | `admin/cms/pages/{id}` | GET | Perm | `manage_settings` | L987 |
| 125 | `admin/cms/pages/{id}` | PUT | CSRF+Perm | `manage_settings` | L996 |
| 126 | `admin/cms/pages/{id}` | DELETE | CSRF+Perm | `manage_settings` | L1002 |
| 127 | `admin/cms/pages/{id}/status` | PUT | CSRF+Perm | `manage_settings` | L1008 |
| 128 | `admin/cms/pages/{id}/publish` | POST | CSRF+Perm | `manage_settings` | L1015 |
| 129 | `admin/cms/pages/{id}/unpublish` | POST | CSRF+Perm | `manage_settings` | L1021 |
| 130 | `admin/cms/pages/{id}/sections/sync` | POST | CSRF+Perm | `manage_settings` | L1027 |
| 131 | `admin/cms/pages/{id}/versions` | GET | Perm | `manage_settings` | L1035 |
| 132 | `admin/cms/pages/{id}/versions` | POST | CSRF+Perm | `manage_settings` | L1040 |
| 133 | `admin/cms/versions/{id}/restore` | POST | CSRF+Perm | `manage_settings` | L1048 |
| 134 | `admin/cms/redirects` | GET | Perm | `manage_settings` | L1054 |
| 135 | `admin/cms/redirects/{id}` | DELETE | CSRF+Perm | `manage_settings` | L1059 |
| 136 | `admin/cms/media/folders` | GET | Perm | `manage_settings` | L1067 |
| 137 | `admin/cms/media/folders` | POST | CSRF+Perm | `manage_settings` | L1072 |
| 138 | `admin/cms/media/folders/{id}` | PUT | CSRF+Perm | `manage_settings` | L1078 |
| 139 | `admin/cms/media/folders/{id}` | DELETE | CSRF+Perm | `manage_settings` | L1084 |
| 140 | `admin/cms/media` | GET | Perm | `manage_settings` | L1090 |
| 141 | `admin/cms/media` | POST | CSRF+Perm | `manage_settings` | L1095 |
| 142 | `admin/cms/media/{id}` | PUT | CSRF+Perm | `manage_settings` | L1104 |
| 143 | `admin/cms/media/{id}` | DELETE | CSRF+Perm | `manage_settings` | L1110 |
| 144 | `admin/cms/menus` | GET | Perm | `manage_settings` | L1118 |
| 145 | `admin/cms/menus` | POST | CSRF+Perm | `manage_settings` | L1123 |
| 146 | `admin/cms/menus/reorder` | POST | CSRF+Perm | `manage_settings` | L1129 |
| 147 | `admin/cms/menus/{id}` | PUT | CSRF+Perm | `manage_settings` | L1136 |
| 148 | `admin/cms/menus/{id}` | DELETE | CSRF+Perm | `manage_settings` | L1142 |
| 149 | `admin/cms/branches` | GET | Perm | `manage_settings` | L1150 |
| 150 | `admin/cms/branches` | POST | CSRF+Perm | `manage_settings` | L1155 |
| 151 | `admin/cms/branches/{id}` | PUT | CSRF+Perm | `manage_settings` | L1161 |
| 152 | `admin/cms/branches/{id}` | DELETE | CSRF+Perm | `manage_settings` | L1167 |
| 153 | `admin/cms/settings` | GET | Perm | `manage_settings` | L1175 |
| 154 | `admin/cms/settings` | PUT | CSRF+Perm | `manage_settings` | L1180 |

### 2.13 الوكلاء والطلبات

| # | المسار | الطريقة | المصادقة | الصلاحية | دليل |
|---|--------|---------|----------|----------|------|
| 155 | `agent/wallet` | GET | `requireUser` | (فحص وكيل داخل Service) | L1186 |
| 156 | `agent/transactions` | GET | `requireUser` | (فحص وكيل داخل Service) | L1196 |
| 157 | `agent/commissions` | GET | `requireUser` | (فحص وكيل داخل Service) | L1201 |
| 158 | `agent/bookings` | GET | `requireUser` | (فحص وكيل داخل Service) | L1206 |
| 159 | `admin/agents/{id}/transactions` | GET | Perm | `manage_agents` | L1191 |
| 160 | `booking-requests` | GET | `requireUser` | — | L1216 |
| 161 | `booking-requests/report` | GET | `requireUser` | — | L1229 |
| 162 | `booking-requests` | POST | CSRF+`requireUser` | — | L1241 |
| 163 | `booking-requests/{id}/decide` | POST | CSRF+`requireUser` | — | L1247 |
| 164 | `booking-requests/{id}/execute` | POST | CSRF+`requireUser` | — | L1255 |
| 165 | `booking-requests/{id}` | GET | `requireUser` | — | L1261 |

### 2.14 سياسات العمولة والعملات (شركة/منصة)

| # | المسار | الطريقة | المصادقة | الصلاحية | دليل |
|---|--------|---------|----------|----------|------|
| 166 | `fee-policy` | GET | `requireUser` | — | L1268 |
| 167 | `company/fee-policy` | PUT | CSRF+Perm | `manage_fee_policies` | L1284 |
| 168 | `platform/fee-policy` | PUT | CSRF+Perm | `manage_platform_policies` | L1298 |
| 169 | `company/cities` | GET | `requireUser` | — | L1306 |
| 170 | `company/cities/{id}/status` | PUT | CSRF+`requireUser` | — | L1312 |
| 171 | `company/currencies` | GET | `requireUser` | — | L1320 |
| 172 | `company/currencies/{id}/status` | PUT | CSRF+`requireUser` | — | L1326 |
| 173 | `company/currencies/{id}/default` | PUT | CSRF+`requireUser` | — | L1334 |
| 174 | `company/currencies/{id}/rate` | PUT | CSRF+`requireUser` | — | L1342 |
| 175 | `company/currencies/{id}/rate-history` | GET | `requireUser` | — | L1350 |

### 2.15 محفظة الوكلاء (أدمن)

| # | المسار | الطريقة | المصادقة | الصلاحية | دليل |
|---|--------|---------|----------|----------|------|
| 176 | `admin/agents/{id}/wallet/credit` | POST | CSRF+Perm | `manage_agents` | L1356 |
| 177 | `admin/agents/{id}/credits` | GET | Perm | `manage_agents` | L1363 |
| 178 | `admin/agents/{id}/wallet/transactions/{tx}` | PUT | CSRF+Perm | `manage_agents` | L1368 |
| 179 | `admin/agents/{id}/wallet/transactions/{tx}` | DELETE | CSRF+Perm | `manage_agents` | L1375 |
| 180 | `admin/agents/{id}/financial-settings` | PUT | CSRF+Perm | `manage_agents` | L1382 |

### 2.16 العمليات وإدارة المقاعد والحافلات

| # | المسار | الطريقة | المصادقة | الصلاحية | دليل |
|---|--------|---------|----------|----------|------|
| 181 | `admin/operations` | GET | Perm | `manage_trips` | L1389 |
| 182 | `admin/seat-management` | GET | Perm | `manage_buses` | L1394 |
| 183 | `admin/buses/{id}/seats/{sid}/status` | PUT | CSRF+Perm | `manage_buses` | L1399 |
| 184 | `admin/trips/{id}/seats` | GET | Perm | `manage_buses` | L1406 |
| 185 | `admin/buses/{id}/layout` | PUT | CSRF+Perm | `manage_buses` | L1411 |

### 2.17 التواصل/المرجعية (أدمن) + الحوكمة

| # | المسار | الطريقة | المصادقة | الصلاحية | دليل |
|---|--------|---------|----------|----------|------|
| 186 | `admin/contacts` | GET | Perm | `manage_settings` | L1417 |
| 187 | `admin/contacts` | POST | CSRF+Perm | `manage_settings` | L1422 |
| 188 | `admin/contacts/{id}` | PUT | CSRF+Perm | `manage_settings` | L1428 |
| 189 | `admin/contacts/{id}/status` | PUT | CSRF+Perm | `manage_settings` | L1434 |
| 190 | `admin/contacts/{id}` | DELETE | CSRF+Perm | `manage_settings` | L1440 |
| 191 | `admin/references/(currencies\|exchange-rates)` | GET | Perm | `manage_settings` | L1747 |
| 192 | `admin/references/(currencies\|exchange-rates)/{id}/status` | PUT | CSRF+Perm | `manage_settings` | L1752 |

### 2.18 ⚠ مسارات `admin/*` بمصادقة فقط (بلا `requirePermissions` في طبقة التوجيه)

> ملاحظة جوهرية: هذه المسارات تستدعي `$auth->requireUser()` فقط. **كثيرٌ** من الدوال في `AdminService` تُجري فحوصاً داخلية لاحقاً (`super_admin` / `manage_*`)، لكن **الفحص في طبقة التوجيه غير موحّد** — انظر القسم 4 ([API-04]).

| # | المسار | الطريقة | المصادقة | دليل | فحص داخلي موثّق |
|---|--------|---------|----------|------|------------------|
| 193 | `admin/catalog` | GET | `requireUser` | L1446 | غير متحقق |
| 194 | `admin/audit-logs` | GET | `requireUser` | L1451 | غير متحقق |
| 195 | `admin/company-staff` | GET | `requireUser` | L1462 | غير متحقق |
| 196 | `admin/company-finance/accounts` | GET | `requireUser` | L1468 | غير متحقق |
| 197 | `admin/company-finance/vouchers` | GET | `requireUser` | L1477 | غير متحقق |
| 198 | `admin/company-finance/vouchers` | POST | CSRF+`requireUser` | L1486 | غير متحقق |
| 199 | `admin/company-finance/vouchers/{id}/cancel` | POST | CSRF+`requireUser` | L1492 | غير متحقق |
| 200 | `admin/company-finance/expenses` | GET | `requireUser` | L1498 | غير متحقق |
| 201 | `admin/company-finance/expenses` | POST | CSRF+`requireUser` | L1507 | غير متحقق |
| 202 | `admin/company-finance/summary` | GET | `requireUser` | L1513 | غير متحقق |
| 203 | `admin/company-finance/transactions` | GET | `requireUser` | L1522 | غير متحقق |
| 204 | `admin/company-finance/settings` | PUT | CSRF+`requireUser` | L1533 | غير متحقق |
| 205 | `admin/company-reviews` | GET | `requireUser` | L1543 | غير متحقق |
| 206 | `admin/people` | GET | `requireUser` | L1549 | غير متحقق |
| 207 | `admin/users` | POST | CSRF+`requireUser` | L1554 | غير متحقق |
| 208 | `admin/users/{id}` | PUT | CSRF+`requireUser` | L1560 | غير متحقق |
| 209 | `admin/users/{id}/status` | PUT | CSRF+`requireUser` | L1566 | غير متحقق |
| 210 | `admin/users/{id}` | DELETE | CSRF+`requireUser` | L1572 | غير متحقق |
| 211 | `admin/users/{id}/profile-image` | POST | CSRF+`requireUser` | L1578 | غير متحقق |
| 212 | `admin/agents` | POST | CSRF+`requireUser` | L1585 | غير متحقق |
| 213 | `admin/customers` | POST | CSRF+`requireUser` | L1591 | غير متحقق |
| 214 | `admin/(agents\|customers)/{id}` | PUT | CSRF+`requireUser` | L1597 | غير متحقق |
| 215 | `admin/(agents\|customers)/{id}` | DELETE | CSRF+`requireUser` | L1604 | غير متحقق |
| 216 | `admin/companies` | POST | CSRF+`requireUser` | L1611 | غير متحقق |
| 217 | `admin/companies/{id}` | PUT | CSRF+`requireUser` | L1618 | فحص نطاق شركة L639 |
| 218 | `admin/companies/{id}/status` | PUT | CSRF+`requireUser` | L1625 | `super_admin` L670 |
| 219 | `admin/companies/{id}/manager` | PUT | CSRF+`requireUser` | L1632 | `super_admin` L730 |
| 220 | `admin/companies/{id}` | DELETE | CSRF+`requireUser` | L1639 | `super_admin` L689 |
| 221 | `admin/countries` | POST | CSRF+`requireUser` | L1646 | `super_admin` L415 (**مكرّر L1719**) |
| 222 | `admin/countries/{id}/status` | PUT | CSRF+`requireUser` | L1653 | `super_admin` L439 (**مكرّر L1733**) |
| 223 | `admin/cities` | POST | CSRF+`requireUser` | L1660 | `manage_countries` L458 |
| 224 | `admin/cities/{id}/status` | PUT | CSRF+`requireUser` | L1667 | `manage_countries` L488 |
| 225 | `admin/cities/{id}` | PUT | CSRF+`requireUser` | L1674 | `manage_countries` L507 |
| 226 | `admin/cities/{id}` | DELETE | CSRF+`requireUser` | L1681 | `manage_countries` L534 |
| 227 | `admin/companies/{id}/media` | POST | CSRF+`requireUser` | L1688 | فحص نطاق شركة |
| 228 | `admin/companies/{id}/gallery` | POST | CSRF+`requireUser` | L1695 | فحص نطاق شركة |
| 229 | `admin/companies/{id}/gallery` | GET | `requireUser` | L1706 | فحص نطاق شركة |
| 230 | `admin/company-gallery/{id}` | DELETE | CSRF+`requireUser` | L1712 | فحص نطاق شركة |
| 231 | `admin/countries/{id}` | PUT | CSRF+`requireUser` | L1726 | `super_admin` L1771 |
| 232 | `admin/countries/{id}` | DELETE | CSRF+`requireUser` | L1740 | `super_admin` L1866 |
| 233 | `admin/references/(countries\|cities\|stations\|currencies\|exchange-rates)` | POST | CSRF+`requireUser` | L1758 | متفاوت |
| 234 | `admin/references/(currencies\|exchange-rates)/{id}` | PUT | CSRF+`requireUser` | L1765 | متفاوت |
| 235 | `admin/references/(currencies\|exchange-rates)/{id}` | DELETE | CSRF+`requireUser` | L1771 | متفاوت |
| 236 | `admin/users/{id}/roles` | POST | CSRF+`requireUser` | L1777 | فحص دور L1980 |
| 237 | `admin/roles/{id}/permissions` | PUT | CSRF+`requireUser` | L1784 | فحص دور L2037 |
| 238 | `admin/routes` | POST | CSRF+`requireUser` | L1791 | غير متحقق |
| 239 | `admin/routes/{id}` | PUT | CSRF+`requireUser` | L1798 | غير متحقق |
| 240 | `admin/routes/{id}/status` | PUT | CSRF+`requireUser` | L1805 | غير متحقق |
| 241 | `admin/routes/{id}` | DELETE | CSRF+`requireUser` | L1812 | غير متحقق |
| 242 | `admin/subroutes` | POST | CSRF+`requireUser` | L1819 | غير متحقق |
| 243 | `admin/subroutes/{id}` | PUT | CSRF+`requireUser` | L1826 | فحص نطاق |
| 244 | `admin/subroutes/{id}/status` | PUT | CSRF+`requireUser` | L1833 | فحص نطاق |
| 245 | `admin/subroutes/{id}` | DELETE | CSRF+`requireUser` | L1840 | فحص نطاق |
| 246 | `admin/buses` | POST | CSRF+`requireUser` | L1847 | غير متحقق |
| 247 | `admin/buses/{id}` | PUT | CSRF+`requireUser` | L1854 | غير متحقق |
| 248 | `admin/buses/{id}/status` | PUT | CSRF+`requireUser` | L1861 | غير متحقق |
| 249 | `admin/buses/{id}` | DELETE | CSRF+`requireUser` | L1868 | غير متحقق |
| 250 | `admin/buses/{id}/media` | POST | CSRF+`requireUser` | L1875 | غير متحقق |
| 251 | `admin/routes/{id}/stops` | POST | CSRF+`requireUser` | L1882 | غير متحقق |
| 252 | `admin/segment-prices` | POST | CSRF+`requireUser` | L1889 | غير متحقق |
| 253 | `admin/trips` | POST | CSRF+`requireUser` | L1896 | غير متحقق |
| 254 | `admin/trips/recurring/preview` | POST | CSRF+`requireUser` | L1903 | غير متحقق |
| 255 | `admin/trips/recurring` | POST | CSRF+`requireUser` | L1910 | غير متحقق |
| 256 | `admin/trips/prices/preview` | POST | CSRF+`requireUser` | L1917 | غير متحقق |
| 257 | `admin/trips/prices` | PUT | CSRF+`requireUser` | L1924 | فحص سعر L1356 |
| 258 | `admin/trips/bulk/preview` | POST | CSRF+`requireUser` | L1931 | غير متحقق |
| 259 | `admin/trips/bulk` | PUT | CSRF+`requireUser` | L1938 | غير متحقق |
| 260 | `admin/trips/{id}` | PUT | CSRF+`requireUser` | L1945 | غير متحقق |
| 261 | `admin/trips/{id}/status` | PUT | CSRF+`requireUser` | L1952 | غير متحقق |
| 262 | `admin/trips/{id}` | DELETE | CSRF+`requireUser` | L1959 | غير متحقق |

### 2.19 لوحات المعلومات والإشعارات

| # | المسار | الطريقة | المصادقة | الصلاحية | دليل |
|---|--------|---------|----------|----------|------|
| 263 | `dashboard/summary` | GET | `requireUser` | (فحص `view_reports` داخل DashboardService L19) | L1966 |
| 264 | `dashboard/overview` | GET | `requireUser` | (فحص `view_reports` داخل DashboardService L247) | L1971 |
| 265 | `reports/overview` | GET | `requireUser` | — | L1986 |
| 266 | `admin/sidebar-badges` | GET | `requireUser` | — | L2000 |
| 267 | `notifications` | GET | `requireUser` | — | L2012 (`LIMIT 100`) |
| 268 | `notifications/{id}/read` | PUT | CSRF+`requireUser` | — | L2021 |

> **إجمالي الصفوف في الجدول:** 268 نقطة نهاية فريدة (route×method)، وهو مطابق لـ 270 معالجاً ناقص 4 معالجات مكرّرة لكن بعض المكرّر أُدرج مرة واحدة هنا.

---

## 3. توافق المسارات مع تطبيق Android (`RihlaApiService.kt`)

جميع العقود المُعلَنة في واجهة Retrofit موجودة فعلاً في الـ API:

| عقد Android | المسار في الـ API | الحالة |
|-------------|-------------------|--------|
| `getHealth` | `health` | ✅ |
| `login` / `register` | `auth/login` / `auth/register` | ✅ |
| `exchangeToken` | `auth/token` | ✅ |
| `logout` | `auth/logout` | ✅ |
| `getMe` / `updateMe` | `auth/me` GET/PUT | ✅ |
| `uploadProfileImage` | `auth/me/profile-image` | ✅ |
| `otp*` (channels/login/registration/password-reset/resend/verify/status) | `auth/otp/*` | ✅ |
| `resetPassword` | `auth/password/reset` | ✅ |
| `getCountries` / `getCities` | `countries` / `cities` | ✅ |
| `getUpcomingTrips` / `searchTrips` / `getTripDetail` | `trips/upcoming` / `trips/search` / `trips/{id}` | ✅ |
| `getTripSeats` | `trips/{id}/seats` | ✅ |
| `getPaymentOptions` | `payment-options` | ✅ |
| `createBooking` / `getBookings` | `bookings` POST/GET | ✅ |
| `getBooking` | `bookings/{id}` | ✅ |
| `cancelBooking` | `bookings/{id}/cancel` | ✅ |
| `uploadReceipt` | `bookings/{id}/receipt` | ✅ |
| `createHostedPayment` | `bookings/{id}/payments/hosted` | ✅ |
| `getPaymentAttempt` | `payments/attempts/{id}` | ✅ |
| `getTickets` / `getTicket` | `tickets` / `tickets/{id}` | ✅ |
| `getNotifications` / `markNotificationRead` | `notifications` / `notifications/{id}/read` | ✅ |

**النتيجة:** لا توجد مسارات موثّقة في التطبيق وغير موجودة في الـ API، ولا العكس (ضمن النطاق المفحوص). لا حاجة لتعديل؛ نقطة إيجابية.

> ملاحظة توثيقية: `ANDROID_API_GUIDE_AR.md` الجذري يصف تطبيق **Flutter** (`mobile/lib/core/api_client.dart`)، بينما الكود الفعلي **Kotlin + Jetpack Compose** تحت `mobile/app/`. انظر [API-10].

---

## 4. المشكلات المكتشفة (API / Android)

الصيغة: `[المعرّف] الخطورة | المسار/الملف | الوصف | الدليل | الأثر`

### مشكلات API

- [API-01] **P1** | `api/v1/index.php` | **تكرار تعريف** مسار `admin/countries` POST في كتلتين منفصلتين؛ المعالج الأول (L1646) يُنفَّذ ويُنهي الطلب، فيصبح الثاني (L1719) **كود ميت** غير قابل للوصول، مع احتمال تباعد مستقبلي بين النسختين. | `api/v1/index.php:1646`, `api/v1/index.php:1719` | صيانة معرّضة للأخطاء؛ قد يُعدَّل أحد المعالجين دون الآخر.
- [API-02] **P1** | `api/v1/index.php` | **تكرار تعريف** `admin/countries/{id}/status` PUT في L1653 و L1733 (نفس نمط API-01). | `api/v1/index.php:1653`, `api/v1/index.php:1733` | كما أعلاه.
- [API-03] **P1** | `api/v1/index.php` | تكرار تعريف `auth/me` GET في L83 (معالج مبكر `currentUser` ناعم) وفي L350 (`requireUser`). سلوك المسار يعتمد على أن المعالج المبكر يُنهي التنفيذ كلّما وُجد المستخدم. | `api/v1/index.php:83`, `api/v1/index.php:350` | غموض في سلوك المصادقة + كود ميت.
- [API-04] **P2** | `api/v1/index.php` (كتلة `admin/*`) | **عدم اتساق فحص الصلاحية:** ~70 مسارَ `admin/*` تستدعي `requireUser()` فقط دون `requirePermissions()` في طبقة التوجيه، مثل `admin/users` POST (L1554)، `admin/companies` POST (L1611)، `admin/buses` POST (L1847)، `admin/routes` POST (L1791)، `admin/segment-prices` POST (L1889)، `admin/trips` POST (L1896). الفحوص الفعلية متفاوتة داخل `AdminService` (بعضها `super_admin` L415/L670/L689، وبعضها ناقص). | `api/v1/index.php:1554,1611,1847,1891,1896`; `includes/AdminService.php:415,458,670,689` | خطر **تصعيد صلاحيات** إذا استدعى مستخدمٌ مصادَق (عميل/وكيل) مساراً داخلياً تنقصه حماية داخلية. يحتاج **تحققاً دقيقاً لكل دالة** (غير مكتمل في هذا التدقيق).
- [API-05] **P2** | `api/v1/index.php:705,773,857` | **غياب Pagination** في `routes` GET، `bookings` GET، `tickets` GET — تُعاد كل الصفوف بلا `LIMIT`/`OFFSET`. | `api/v1/index.php:705-711`, `773-776`, `857-904` | استهلاك ذاكرة/شبكة ينمو خطياً مع البيانات، وقد يسبب تجاوز مهلة الاستجابة.
- [API-06] **P2** | `api/v1/index.php:857-904` | مسار `tickets` GET يستخدم **4 استعلامات فرعية مترابطة لكل صف** (route_label, payment_channel, payment_reference_number, payment_receipt_image_path) بلا حد أعلى. | `api/v1/index.php:892-901` | بطء شديد عند نمو بيانات التذاكر (انظر [PERF-04]).
- [API-07] **P2** | `api/v1/index.php:560` + `includes/PaymentService.php` | webhook الدفع `payments/webhook/moyasar` عام (بلا مصادقة، وهو صحيح)، لكن **لم يُتحقق من آلية توقيع HMAC/secret** في هذا التدقيق؛ الاعتماد الموثّق على `live` boolean ومنع التكرار عبر `payment_webhook_events`. | `includes/PaymentService.php:343` | «غير متحقق»: إن غاب التحقق من التوقيع فقد يُقبل webhook مزوّر. يستحق فحصاً معمّقاً.
- [API-08] **P2** | `includes/Auth.php:141` | **Rate Limiting مقتصر على تسجيل الدخول** (`login_attempts`: 5/15د لكل بريد+IP). لا يوجد Rate Limiting موثّق على مسارات OTP العامة (`auth/otp/*`) أو `auth/register` أو `contact-messages` POST. | `includes/Auth.php:141-182` | إساءة استخدام OTP/التسجيل (spam، تعداد الحسابات).
- [API-09] **P3** | `api/v1/index.php:68-70` | ترويسات أمان موجودة (`X-Content-Type-Options`, `X-Frame-Options`, `Referrer-Policy`)، لكن **لا يوجد** `Access-Control-Allow-Origin` صريح ولا `Content-Security-Policy`. | `api/v1/index.php:68-70` | INFO/P3 — لا يؤثر على تطبيق الجوال، لكن قد يؤثر على عملاء الويب.
- [API-10] **P3** | `ANDROID_API_GUIDE_AR.md` | التوثيق الجذري يصف تطبيق **Flutter** (`mobile/lib/core/api_client.dart`, `--dart-define=RIHLA_API_BASE_URL`) ويذكر أن `mobile/` لا يحتوي `android/` — كلاهما **قديم**؛ الكود الفعلي Kotlin/Compose في `mobile/app/`. | `ANDROID_API_GUIDE_AR.md` | تضليل المطوّر؛ مخاطر تكامل خاطئ.

### مشكلات Android

- [API-11] **P2** | `mobile/app/.../repository/RihlaRepository.kt:314` | **N+1 من جهة العميل:** عند `getCities(countryId=null)` تُجلب كل الدول ثم تُستدعى `cities?country_id=` **لكل دولة** على حدة. | `RihlaRepository.kt:314-329` | طلبات شبكة = عدد الدول؛ بطء واستهلاك بيانات على الجوال.
- [API-12] **P2** | `mobile/app/build.gradle.kts:51` | رابط الإصدار الافتراضي `https://YOUR_DOMAIN/api/v1/` (placeholder)، و`NetworkConfig.status` يُعيد `PLACEHOLDER_UNCONFIGURED`، أي أن **بناء الإصدار غير قابل للاتصال** حتى يُمرَّر `RIHLA_API_BASE_URL_RELEASE`. | `mobile/app/build.gradle.kts:48-52`; `.../core/config/NetworkConfig.kt:16-24` | APK إصدار غير فعّال دون تهيئة صحيحة.
- [API-13] **P3** | `mobile/app/src/debug/res/xml/network_security_config.xml:4` | في بناء **debug فقط** يُسمح بـ `cleartextTrafficPermitted="true"` (لخادم التطوير `http://100.88.166.4:8081`). هذا مقبول للتصحيح، لكن يجب ألا يتسرّب إلى الإصدار — والتحقق: `AndroidManifest.xml` الرئيسي لا يربط `networkSecurityConfig` (الافتراضي في targetSdk 36 يمنع cleartext). | `mobile/app/src/main/AndroidManifest.xml`; `.../debug/res/xml/network_security_config.xml:4` | آمن حالياً بشرط عدم ربط الإعداد في الإصدار.
- [API-14] **P3** | `mobile/app/build.gradle.kts:46` | `release { isMinifyEnabled = false }` → **لا تشويش/R8** في الإصدار. | `mobile/app/build.gradle.kts:45-46` | سهولة هندسة عكسية؛ أثر أمني منخفض لأهداف التدقيق الحالي.
- [API-15] **P3** | `mobile/app` + `mobile/android-native` | **تكرار كامل للتطبيق** في مجلدين (نسختان Kotlin متطابقتان تقريباً: نفس `NetworkConfig`, `RihlaApiService`, `SecureSessionStore`...). | بنية المشروع | خطر تباعد الصيانة؛ قد تُطبَّق إصلاحات على نسخة دون الأخرى.
- [API-16] **INFO** | `mobile/app/.../core/security/SecureSessionStore.kt` | **إيجابي:** `EncryptedSessionStore` يخزّن الـ Bearer/CSRF/الكوكيز مشفّرة عبر **Android Keystore** (AES/GCM/NoPadding، مفتاح 256). لا تُكتب أسرار صراحةً. | `SecureSessionStore.kt:115-175` | تخزين آمن للجلسة.
- [API-17] **INFO** | `mobile/app/.../core/network/RihlaNetworkInterceptors.kt` | **إيجابي:** `retryOnConnectionFailure(false)` (يمنع إعادة POST الحجز عند المهلة، L247)، حجب ترويسات الحساسة في السجل (`redactHeader` L233-236)، مستويات Logging: `NONE` في الإصدار. | `RihlaNetworkInterceptors.kt:227-248` | تقليل مخاطر التكرار والتسرّب.
- [API-18] **INFO** | `mobile/app/.../core/network/ApiError.kt` | **إيجابي:** `ApiErrorMapper` يُصنّف 401/403/404/415/422/429/5xx ويُبرز `SEAT_NOT_AVAILABLE`/`SEAT_CONFLICT`، ويقتصر على رسائل الخادم الآمنة (يقتطع 240 حرفاً). | `ApiError.kt:82-119` | تجربة خطأ واضحة وآمنة.

---

## 5. الإحصاءات

| المقياس | القيمة |
|---------|--------|
| معالجات المسار المعلَنة (route×method) | **270** (151 `===` + 119 `preg_match`) |
| نقاط النهاية الفريدة الفعّالة | **~266** (بعد 4 معالجات مكرّرة/كود ميت) |
| محمية بمصادقة (`requireUser` على الأقل) | **~121** |
| محمية بفحص صلاحية (`requirePermissions`) | **~109** |
| بلا مصادقة (عامة / CSRF فقط / webhook) | **~39** |
| مسارات بمصادقة فقط بلا فحص صلاحية في طبقة التوجيه | **~70** |
| مسارات موثّقة في تطبيق Android وغير موجودة في الـ API | **0** (ضمن النطاق المفحوص) |

### توزيع المشكلات حسب الخطورة

| الخطورة | API | Android | الإجمالي |
|---------|-----|---------|----------|
| P0 | 0 | 0 | **0** |
| P1 | 3 | 0 | **3** |
| P2 | 5 | 2 | **7** |
| P3 | 2 | 3 | **5** |
| INFO | 0 | 3 | **3** |
| **الإجمالي** | **10** | **8** | **18** |

### أهم 5 مشكلات

1. **[API-04] (P2)** — مسارات `admin/*` بمصادقة فقط دون فحص صلاحية موحّد في طبقة التوجيه (~70 مساراً) → خطر تصعيد صلاحيات؛ الأولوية لتدقيق دالةبدالة.
2. **[API-01/02/03] (P1)** — تكرار تعريفات مسارات حرجة (`admin/countries` POST/status، `auth/me` GET) → كود ميت واحتمال سلوك غير متوقّع.
3. **[API-05]/[PERF-05] (P2)** — غياب Pagination و`LIMIT` في `routes`/`bookings`/`tickets`/عمليات الأدمن → انهيار الأداء مع نمو البيانات.
4. **[API-07] (P2)** — عدم التحقق من توقيع webhook الدفع («غير متحقق») → خطر قبول webhook مزوّر.
5. **[API-08] (P2)** — Rate Limiting مقتصر على الدخول فقط → إساءة استخدام OTP/التسجيل.

---

## 6. ملاحظات وحدود التدقيق

- **لم تُعدَّل أي ملفات** في المشروع، ولم تُنفَّذ أي كتابة على قاعدة البيانات؛ استعلامات `information_schema` كانت `SELECT` فقط عبر سكربت قراءة خارج المشروع.
- **غير متحقق:** صحة توقيع webhook الدفع، والفحوص الداخلية لكل دالة في `AdminService`/`CompanyFinanceService` مسارًا بمساراً، وسلوك `expirePendingBookings` تحت الحمل المتزامن.
- تصنيف «الصلاحية» في الجدول يعكس **وجود** `requirePermissions` في طبقة التوجيه فقط، ولا يضمن فحوصاً داخلية.
