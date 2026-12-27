# دليل قاعدة بيانات رِحلة المالي والهجين

## القاعدة الحالية

`rihla` قاعدة مركزية مشتركة. العزل الحالي منطقي عبر `company_id` في جداول مثل `accounts`, `agents`, `bookings`, `routes`, `trips`, `expenses`, `vouchers` و`company_settlements`.

## العلاقات التشغيلية

`companies -> routes/route_segments -> trips -> trip_seat_inventory -> bookings -> booking_passengers/booking_seats -> tickets`.

## العلاقات المالية

`companies -> accounts -> account_transactions`، و`bookings -> payments -> invoices/refunds`، و`companies -> vouchers/expenses/company_settlements`.

## جرد الملكية قبل الفصل

هذا الجرد قراءة فقط من المخطط الحي، ولا يساوي قرار نقل أو حذف.

| التصنيف المقترح | الجداول الحالية | ملاحظة انتقالية |
| --- | --- | --- |
| مركزية | `companies`, `users`, `roles`, `permissions`, `customers`, `currencies`, `cities`, `countries`, `payment_gateway_settings`, `api_tokens` | تبقى معرفاتها المركزية هي المرجع في أي Company DB. |
| شركة تشغيلية | `buses`, `bus_layout_elements`, `bus_seats`, `drivers`, `routes`, `route_stops`, `route_segments`, `route_subroutes`, `route_subroute_links`, `segment_prices`, `trips`, `trip_seat_inventory`, `trip_segment_prices`, `stations` | تنتقل كوحدة مترابطة وبمعرّف خارجي مركزي فقط عند الحاجة. |
| شركة مالية | `accounts`, `account_transactions`, `expenses`, `vouchers`, `agent_wallets`, `agent_wallet_transactions`, `agent_commissions`, `company_financial_settings`, `company_fee_policies`, `fee_policy_tiers` | لا يرحّل تاريخها دون opening balances وmapping وقيد تسوية قابل للعكس. |
| منصة/تكامل | `bookings`, `booking_passengers`, `booking_seats`, `booking_segments`, `tickets`, `payments`, `refunds`, `invoices`, `booking_requests`, `booking_request_logs`, `company_settlements` | تظل الحجوزات مرجع المنصة في المرحلة الأولى، ويضاف مرجع الشركة الخارجي عند التكامل. |
| وصول/تدقيق | `company_users`, `company_role_permissions`, `user_roles`, `audit_logs`, `notifications`, `company_images`, `company_cities`, `company_currencies`, `company_exchange_rate_logs` | تفصل بعد اعتماد نموذج هوية وصلاحيات الشركة، لا قبل ذلك. |

الجداول ذات `company_id` في المخطط الحي تشمل هذه المجموعات إضافة إلى العروض المشتقة. الجداول التابعة مثل `account_transactions` و`tickets` و`payments` لا تحمل `company_id` لكنها ترث الشركة عبر الحساب أو الحجز؛ لذلك لا يجوز نقلها منفردة.

## تصميم مستقبلي

- المركز: هويات الشركات، المستخدمون المركزيون، حجوزات المنصة، العملاء، وكلاء المنصة، تكاملات الشركات، التسويات.
- قاعدة الشركة: التشغيل الداخلي، وكلاء الشركة، الحسابات، القيود، الصناديق، البنوك، المصاريف والإيرادات.
- المرجع المشترك: `central_booking_reference` + `company_booking_reference` + `company_id` + `currency_id`.

لا ينشأ اتصال قاعدة شركة من مدخلات HTTP. مصدره سجل اتصالات مركزي مشفر ومقيّد بصلاحيات منصة فقط.
