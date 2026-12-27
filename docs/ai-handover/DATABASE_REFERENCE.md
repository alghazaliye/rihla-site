# DATABASE_REFERENCE.md

## معلومات الاتصال
- **المضيف**: `127.0.0.1`
- **المنفذ**: `3307`
- **قاعدة البيانات**: `rihla`

## الإصدار والحجم (متحقق)
- **إصدار الخادم**: `10.4.28-MariaDB`.
- **عدد الجداول**: **104 جدولاً** (كان 92 بتاريخ 2026-12-14 قبل ترحيل تكامل Android؛ أُضيف 11 جدولاً جديداً).
- **طريقة التحقق**: استعلام `information_schema.tables` — آخر تحقق بتاريخ 2026-12-16.

## أهم الجداول (أسماء متحقق منها فعلياً)
- **الحجوزات**: `bookings`, `booking_passengers`, `booking_seats`, `booking_segments`, `booking_requests`, `booking_request_logs`.
- **المستخدمون والصلاحيات**: `users`, `roles`, `permissions`, `role_permissions`, `user_roles`, `company_users`, `company_role_permissions`, `user_sessions`, `user_devices`, `login_attempts`.
- **الشركات (Multi-tenant)**: `companies`, `company_cities`, `company_currencies`, `company_images`, `company_fee_policies`, `company_financial_settings`, `company_settlements`.
- **الرحلات والمسارات**: `trips`, `routes`, `route_segments`, `route_stops`, `route_subroutes`, `route_subroute_links`, `segment_prices`, `trip_segment_prices`, `trip_seat_inventory`, `trip_display_settings`, `trip_price_change_logs`.
- **الحافلات والمقاعد**: `buses`, `bus_seats`, `bus_layout_elements`.
- **الوكلاء والمالية**: `agents`, `agent_wallets`, `agent_wallet_transactions`, `agent_commissions`, `accounts`, `account_transactions`, `payments`, `payment_attempts`, `payment_webhook_events`, `refunds`, `invoices`, `invoice_lines`, `vouchers`, `expenses`.
- **OTP والأمان**: `otp_challenges`, `otp_providers`, `otp_provider_settings`, `otp_settings`, `security_settings`.
- **CMS والمحتوى**: `cms_pages`, `cms_sections`, `cms_menus`, `cms_media`, `cms_redirects`, `cms_settings`, `site_settings`, `public_page_settings`, `translations`, `translation_keys`, `languages`.
- **التذاكر**: `tickets`, `passengers`, `customers`.

## ملاحظات هامة
- النظام يستخدم `company_id` للفصل بين بيانات الشركات (Multi-tenancy).
- الجداول المالية مثل `account_transactions` و `agent_wallet_transactions` و `vouchers` تتطلب حذراً شديداً عند التعديل.
- **غير متحقق**: تفاصيل الحقول والعلاقات الكاملة (Foreign Keys) لكل جدول لم تُفحص بعد — يُنصح بالتحقق قبل أي تعديل هيكلي.
