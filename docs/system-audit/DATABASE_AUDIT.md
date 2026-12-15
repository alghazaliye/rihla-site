# تقرير تدقيق قاعدة بيانات منصة «رِحلة» (Rihla)

> **نوع المهمة:** تدقيق قاعدة بيانات — قراءة فقط (READ-ONLY)، بدون أي تعديل على البيانات أو المخطط.
> **المسار:** `C:\xampp\htdocs\rihla-site`
> **قاعدة البيانات:** `rihla` على `127.0.0.1:3307` — MariaDB 10.4.28.
> **PHP CLI:** `C:\xampp\php\php.exe` (PHP 8.2.4، PDO).
> **الأسلوب:** سكربتات PDO مؤقتة خارج المشروع، استعلامات `information_schema`/`SHOW`/`SELECT` فقط، مع `SET SESSION TRANSACTION READ ONLY`.
> **تاريخ التقرير:** 2026-12-14

---

## 1. منهجية التدقيق ونطاقه

تم الاتصال عبر PDO باستخدام بيانات `config/config.php`، ثم:

- سرد الجداول مع `ENGINE` و`TABLE_COLLATION` وعدد الأعمدة (92 جدولاً).
- استخراج كل الأعمدة وأنواعها و`NULL`/`DEFAULT`/`KEY` من `information_schema.COLUMNS` (1048 عموداً).
- استخراج المفاتيح الأساسية والأجنبية والفهارس وقيود `UNIQUE` من `information_schema.STATISTICS` و`KEY_COLUMN_USAGE`.
- مطابقة استخدام الكود مع القاعدة عبر فحص نصّي لأسماء الجداول في `includes/` و`api/` و`admin/` وجذر المشروع (98 ملف PHP، باستثناء `_backups/` و`mobile/` و`رِحلة (1)/`).

### «غير متحقق»
- **التحقق على مستوى العمود (policy: كود يشير إلى عمود غير موجود):** غير متحقق بشكل كامل؛ لأن الخدمات تستخدم إنشاء أعمدة ديناميكياً (`hasColumn`/`ensureColumn`) عبر 43 استدعاءً في 6 ملفات، ما يجعل المطابقة الثابتة غير حاسمة. ما ورد هنا مؤكد فقط للجداول.
- فحص التكرار/اليتامى يغطي الجداول التي تحتوي بيانات فعلياً؛ الجداول الفارغة (كثير من جداول الإعدادات) لا تُنتج نتائج مالية.

---

## 2. الملخص التنفيذي

| المستوى | العدد |
|---|---|
| **P0** (حرِج) | 0 |
| **P1** (مرتفع) | 0 |
| **P2** (متوسط) | 5 |
| **P3** (منخفض) | 2 |
| **INFO** (معلوماتي) | 6 |
| **الإجمالي** | **13** |

**إحصاءات عامة:** عدد الجداول المفحوصة فعلياً = **92** جدولاً + 0 View، إجمالي الأعمدة = **1048**، إجمالي قيود FOREIGN KEY = **168**.

---

## 3. جرد الجداول وعدد الأعمدة (92 جدولاً)

| الجدول | أعمدة | الجدول | أعمدة | الجدول | أعمدة |
|---|---:|---|---:|---|---:|
| accounts | 8 | account_transactions | 11 | agents | 14 |
| agent_commissions | 9 | agent_wallets | 8 | agent_wallet_transactions | 13 |
| api_tokens | 8 | audit_logs | 11 | banks | 11 |
| bookings | 31 | booking_passengers | 4 | booking_requests | 30 |
| booking_request_logs | 9 | booking_seats | 5 | booking_segments | 10 |
| buses | 22 | bus_layout_elements | 14 | bus_seats | 13 |
| cities | 6 | cms_media | 15 | cms_media_folders | 5 |
| cms_menus | 12 | cms_pages | 23 | cms_page_versions | 7 |
| cms_redirects | 6 | cms_sections | 12 | cms_settings | 4 |
| companies | 17 | company_cities | 6 | company_currencies | 8 |
| company_exchange_rate_logs | 7 | company_fee_policies | 16 | company_financial_settings | 8 |
| company_images | 7 | company_role_permissions | 5 | company_settlements | 14 |
| company_users | 6 | contact_branches | 16 | contact_channels | 12 |
| contact_messages | 12 | countries | 6 | currencies | 8 |
| customers | 5 | exchange_rates | 9 | expenses | 9 |
| invoices | 19 | invoice_lines | 11 | languages | 9 |
| login_attempts | 5 | notifications | 10 | otp_challenges | 19 |
| otp_providers | 32 | otp_provider_settings | 20 | otp_registration_payloads | 8 |
| otp_settings | 15 | passengers | 13 | payments | 23 |
| payment_attempts | 24 | payment_gateway_settings | 27 | payment_webhook_events | 12 |
| permissions | 5 | platform_fee_policy | 16 | public_page_settings | 8 |
| refunds | 15 | roles | 5 | role_permissions | 2 |
| routes | 10 | route_segments | 8 | route_stops | 7 |
| route_subroutes | 15 | route_subroute_links | 6 | security_settings | 8 |
| segment_prices | 10 | site_identity_translations | 8 | site_settings | 11 |
| stations | 11 | tax_settings | 9 | tickets | 10 |
| translations | 6 | translation_keys | 6 | trips | 21 |
| trip_display_settings | 11 | trip_price_change_logs | 9 | trip_reviews | 12 |
| trip_seat_inventory | 6 | trip_segment_prices | 8 | users | 14 |
| user_devices | 10 | user_language_preferences | 3 | user_roles | 5 |
| user_sessions | 14 | vouchers | 20 | | |

**تقديرات عدد السجلات (TABLE_ROWS تقديري):** bookings≈19، booking_seats=21، payments=17، passengers=28، trips=32، trip_seat_inventory=1292، users=12، companies=4.

---

## 4. المفاتيح الأساسية (PRIMARY KEY)

- **كل الجداول الـ92 تمتلك مفتاحاً أساسياً** — لا يوجد جدول بلا PK.
- أغلبها `id BIGINT UNSIGNED AUTO_INCREMENT`.
- جداول مفاتيح مركّبة طبيعية: `company_role_permissions(company_id,role_id,permission_id)`، `role_permissions(role_id,permission_id)`، `cms_settings(setting_key)`، `otp_registration_payloads(challenge_id)`، `user_language_preferences(user_id)`، `company_fee_policies(company_id)`، `company_financial_settings(company_id)`.

---

## 5. المفاتيح الخارجية (FOREIGN KEY)

- **168 قيد FK فعلي** موجودة، وكلها متسقة النوع (bigint↔bigint، int↔int)؛ لذا لم تُكتشف أي مشكلة توافق نوع قائمة على FK.
- **العلاقات المنطقية المهمة المغطاة بـ FK:** `bookings`→(companies, trips, customers, agents, users, currencies)، `booking_seats`→(bookings, booking_passengers, bus_seats)، `booking_segments`→(bookings, route_segments)، `payments`→(bookings, currencies, users)، `trips`→(companies, routes, buses, route_subroutes)، `tickets`→(bookings, booking_passengers, booking_seats)… إلخ.

### [DB-02] P2 — أعمدة ربط مفتقدة للفهرس والمفتاح الخارجي
الأعمدة التالية ذات طبيعة ربط منطقي لكنها **بلا فهرس وبلا FK**:

| الجدول | العمود | العلاقة المنطقية المتوقعة | الدليل |
|---|---|---|---|
| `stations` | `company_id` | → `companies.id` | `COLUMN_KEY=''`، لا يوجد مؤشر على العمود |
| `stations` | `agent_id` | → `agents.id` | `COLUMN_KEY=''`، لا يوجد مؤشر |
| `payments` | `bank_id` | → `banks.id` | `COLUMN_KEY=''`، لا يوجد مؤشر |
| `booking_requests` | `trip_id`, `new_trip_id`, `new_segment_id` | → `trips.id` / `route_segments.id` | `COLUMN_KEY=''` |

**الأثر:** احتمال بقاء مراجع يتيمة (انظر DB-21: payments تشير إلى بنوك غير موجودة)، ومسح جدولي كامل (`full scan`) عند استعلام الأعمدة دون فهرس.
**دليل الاستعلام:** استخراج الأعمدة المنتهية بـ`_id` مع `COLUMN_KEY=''` وغياب أي صف في `information_schema.STATISTICS` لنفس العمود أعاد القائمة أعلاه.

---

## 6. الفهارس وقيود UNIQUE

- 50 قيد `UNIQUE` فعلي، تغطي مفاتيح الربط: `bookings.booking_number`، `tickets.ticket_number`+`qr_token`، `invoices.invoice_number`، `users.email/phone/username`، `agents.user_id`، `customers.user_id`، `route_segments(route_id,origin_stop_id,destination_stop_id)`، `trip_seat_inventory(trip_id,bus_seat_id)`، `booking_segments(booking_id,route_segment_id)`… 
- فهارس مركّبة جيدة على جداول الحجم الكبير: `idx_bookings_company_status(company_id,status,created_at)`، `idx_trips_search(company_id,route_id,status,departure_at)`، `idx_payments` عبر `fk_payments_booking(booking_id)`.
- **لا توجد فهارس مكررة** بنفس الأعمدة بنفس الترتيب.

### [DB-03] P3 — أعمدة تدقيق/معرّفات خارجية بلا فهرس (أداء)
`company_cities.updated_by_user_id`، `company_currencies.updated_by_user_id`، `company_exchange_rate_logs.changed_by_user_id`، `contact_branches.created_by/updated_by`، `audit_logs.entity_id`، `notifications.reference_id`، `account_transactions.reference_id`، `payments.provider_invoice_id`، `payments.provider_payment_id`، `refunds.provider_refund_id`، `refunds.provider_payment_id` — بلا فهرس. أثرها **أداء فقط** (تقليل مسح الجدول عند التقارير).

---

## 7. المحركات والترميز

### [DB-08] INFO — نتيجة مطمئنة
- **كل الجداول الـ92 = `InnoDB`**.
- **كل الجداول = `utf8mb4_unicode_ci`** (لا يوجد أي جدول بترميز مختلف أو `latin1`).
- لا توجد جداول `MyISAM`/`MEMORY` ولا Views.
**الاستعلام:** `SELECT TABLE_NAME,ENGINE,TABLE_COLLATION FROM information_schema.TABLES WHERE TABLE_SCHEMA=DATABASE() AND (ENGINE<>'InnoDB' OR TABLE_COLLATION NOT LIKE 'utf8mb4%')` → **أعاد صفر صفوف**.

---

## 8. عدم تناسق أنواع الأعمدة المرتبطة

جميع أزواج الأعمدة المرتبطة فعلياً بـFK متطابقة النوع. الملاحظات الآتية على المستوى العام:

### [DB-04] P2 — تناقض نوع `cities.translations_json` بين المخطط والكود
- في القاعدة: `translations_json LONGTEXT`.
- في الكود: `includes/ReferenceService.php:21` يستخدم `ensureColumn('cities','translations_json',"ALTER TABLE cities ADD COLUMN translations_json JSON NULL ...")`.
**الأثر:** إن أُنشئ العمود من المسار الديناميكي فسيكون `JSON`، بينما هو الآن `LONGTEXT` → اختلاف محتمل بين بيئتين وتوقعات الاستعلامات (`JSON_EXTRACT` مقابل نصّي).

### [DB-05] P2 — تباين عرض المفاتيح بين عائلات الجداول
- أغلب الجداول: `id BIGINT(20) UNSIGNED`.
- جداول CMS وبعض المراجع: `cms_media`, `cms_media_folders`, `cms_menus`, `cms_pages`, `cms_redirects`, `cms_sections`، `contact_branches` تستخدم `INT(10) UNSIGNED`، و`languages`/`otp_settings`/`site_settings`/`security_settings`/`platform_fee_policy` تستخدم `TINYINT`/`SMALLINT`.
**الأثر:** لا يكسر FK القائمة (متطابقة داخلياً)، لكنه يزيد احتمال خطأ النوع عند إضافة FK جديد بين عائلتين مختلفتين مستقبلاً.

---

## 9. قيود UNIQUE و NOT NULL والقيم الافتراضية (عيّنات)

- حقول جوهرية `NOT NULL` بلا افتراضي (تُفرض من الكود): `bookings.total_amount`، `bookings.held_until`، `bookings.company_id`، `bookings.trip_id`، `bookings.created_by_user_id`، `payments.amount`، `payments.booking_id`، `tickets.amount`.
- قيم افتراضية سليمة: `bookings.status='pending'`، `bookings.payment_status='unpaid'`، `payments.status='pending'`، عدّادات `0`، أعلام `tinyint(1) DEFAULT 0/1`.
- `bookings.customer_id` و`bookings.agent_id` **nullable** (بالتصميم للحجوزات العامة/غير الوكيلية)؛ القيم الفعلية: 15 بلا عميل و16 بلا وكيل من أصل 19 (انظر تقرير سلامة البيانات DB-30).

---

## 10. مطابقة الجداول مع استخدام الكود

- **لا يوجد جدول غير مستخدم:** فحص نصّي لكل أسماء الجداول الـ92 في 98 ملف PHP **لم يجد أي جدول غير مُشار إليه**.
- **لا يوجد جدول يشير إليه الكود وغير موجود فعلياً:** لم تظهر أي أسماء جداول مطلوبة في الكود وهي مفقودة (النتائج المبدئية كانت عناصر ليست أسماء جداول مثل كلمات PHP وأسماء أعمدة).

### [DB-01] P2 — تعديل المخطط ديناميكياً في زمن الطلب (Schema Drift)
- 43 استدعاءً لـ`ensureColumn`/`hasColumn` في: `AdminService.php` (20)، `Auth.php` (4)، `BookingRequestService.php` (3)، `BookingService.php` (6)، `ReferenceService.php` (8)، `TripDisplaySettingsService.php` (2).
- تنفّذ `ALTER TABLE ... ADD COLUMN` عند الحاجة (مثال: `BookingService.php:31-95`، `Auth.php:734-770`، `ReferenceService.php:21-37`).
**الأثر:** المخطط الفعلي قد ينحرف عن ملفات الهجرات؛ وبعض الأعمدة (مثل ميزات الباص `has_wifi` وما شابهها المُضافة عبر حلقة ديناميكية في `ReferenceService.php:37`) تُنشأ وقت التشغيل؛ خطر تنفيذ DDL على مسار الطلب وعدم اتساق بين بيئة وأخرى. يُوصى بنقل هذه الإضافات إلى هجرات ثابتة.

---

## 11. قائمة مشكلات بنية القاعدة

| # | المستوى | الجدول/الملف | الوصف | الدليل | الأثر |
|---|---|---|---|---|---|
| DB-01 | P2 | `includes/*` (6 ملفات) | تعديل المخطط ديناميكياً بـ43 استدعاءً | `ReferenceService.php:21-37`, `Auth.php:734-770` | انحراف المخطط، DDL في زمن الطلب |
| DB-02 | P2 | `stations`,`payments`,`booking_requests` | أعمدة ربط بلا فهرس ولا FK | `COLUMN_KEY=''` + غياب مؤشر | مراجع يتيمة + بطء |
| DB-03 | P3 | متعدد | أعمدة تدقيق/معرّفات خارجية بلا فهرس | `information_schema.STATISTICS` | أداء التقارير |
| DB-04 | P2 | `cities.translations_json` | القاعدة LONGText والكود JSON | `ReferenceService.php:21` | اختلاف بيئات |
| DB-05 | P2 | `cms_*`,`contact_branches` | عرض مفاتيح INT مقابل BIGINT في بقية النظام | `information_schema.COLUMNS` | خطر خطأ نوع عند FK مستقبلي |
| DB-06 | INFO | القاعدة كاملة | 92 جدولاً InnoDB/utf8mb4 | استعلام المحركات | سليم |
| DB-07 | INFO | القاعدة كاملة | كل الجداول لها PK، 168 FK | معلومات المخطط | سليم |
| DB-08 | INFO | القاعدة كاملة | لا جداول غير مستخدمة، لا جداول مفقودة | فحص 98 ملف PHP | سليم |
| DB-09 | INFO | القاعدة كاملة | 50 قيد UNIQUE ولا فهارس مكررة | `information_schema.STATISTICS` | سليم |

> انظر المشكلات المالية/التكاملية (DB-20 وما بعدها) في التقرير المرافق: `DATA_INTEGRITY_AUDIT.md`.
