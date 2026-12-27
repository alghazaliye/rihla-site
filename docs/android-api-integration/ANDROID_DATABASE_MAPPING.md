# ربط شاشات ووظائف تطبيق Android بجداول قاعدة البيانات

المصدر الفعلي: `database/rihla.sql` و`includes/*.php`.

| شاشة / ميزة Android | نقاط API | الجداول / الإجراءات المستخدمة |
| --- | --- | --- |
| Splash / الصيانة / الإصدار | `health`, `app/status`, `app/version`, `settings/android-app`, `settings/android-app/sections`, `settings/android-app/home` | `android_app_settings`, `android_app_versions`, `android_app_sections`, `android_app_home_elements` |
| التسجيل والدخول وOTP | `auth/register`, `auth/login`, `auth/token`, `auth/logout`, `auth/otp/*`, `settings/registration` | `users`, `customers`, `user_roles`, `roles`, `api_tokens`, `login_attempts`, `otp_challenges`, `otp_settings`, `otp_providers`, `otp_registration_payloads`, `registration_settings`, `audit_logs` |
| الحساب والملف الشخصي والإعدادات | `auth/me`, `auth/me/profile-image`, `auth/me/customer-profile`, `me/timezone`, `language/*` | `users`, `customers`, `languages`, `translations`, `translation_keys` |
| الجلسات والأجهزة الموثوقة | `auth/me/sessions*`, `auth/me/activity`, `me/devices*` | `user_sessions`, `user_devices`, `audit_logs`, `security_settings` |
| الرئيسية والبحث عن الرحلات | `countries`, `cities`, `stations`, `companies`, `routes`, `trips/upcoming`, `trips/search`, `trips/{id}` | `countries`, `cities`, `stations`, `companies`, `company_images`, `routes`, `route_stops`, `route_segments`, `route_subroutes`, `route_subroute_links`, `trips`, `buses`, `trip_segment_prices`, `trip_price_change_logs`, `currencies`, `trip_reviews` |
| مخطط المقاعد | `trips/{id}/seats?segment_id=` | `bus_seats`, `bus_layout_elements`, `trip_seat_inventory`, `booking_seats`, `booking_segments`, `bookings` |
| المسافرون المحفوظون والحقول الديناميكية | `me/passengers*`, `settings/passenger-fields`, `settings/visa-types`, `settings/passport-rules`, `documents/passport` | `passengers`, `passenger_field_definitions`, `passenger_field_values`, `passport_rules` (إضافة لملفات آمنة خارج الويب العام) |
| إنشاء الحجز والدفع والإيصال | `payment-options`, `bookings` (POST), `bookings/{id}/receipt`, `bookings/{id}/payments/hosted`, `fee-policy` | `sp_booking_create`, `bookings`, `booking_segments`, `booking_passengers`, `booking_seats`, `passengers`, `payments`, `payment_attempts`, `payment_gateway_settings`, `banks`, `tax_settings`, `trip_display_settings` |
| حجوزاتي والتفاصيل والإلغاء والتقييم | `bookings`, `bookings/{id}`, `bookings/{id}/cancel`, `bookings/{id}/review`, `booking-requests` | `bookings`, `booking_segments`, `booking_passengers`, `booking_seats`, `payments`, `trip_reviews`, `booking_requests`, `booking_request_logs`, `company_fee_policies`, `platform_fee_policy`, `fee_policy_tiers` |
| التذاكر والتحقق من QR | `tickets`, `tickets/{id}`, `tickets/verify/{qr_token}`, `settings/ticket-template` | `tickets`, `ticket_templates`, `bookings`, `booking_passengers`, `passengers`, `booking_seats`, `bus_seats`, `trips`, `companies`, `currencies` |
| الإشعارات | `notifications`, `notifications/{id}/read` | `notifications` |
| المحتوى والتواصل وتقارير الأخطاء | `cms/*`, `contact-channels`, `contact-messages`, `app/error-reports` | `cms_pages`, `cms_sections`, `cms_menus`, `cms_settings`, `cms_content_items`, `contact_branches`, `contact_channels`, `contact_messages`, `android_app_error_reports` |

> **ملاحظة:** لم يُتح الاتصال المباشر بخادم MariaDB على الاستضافة من هذه البيئة، لذلك تم التحقق من المخطط من `database/rihla.sql` ومن استجابات API الحية العامة فقط.
