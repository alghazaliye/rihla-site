# تقرير تدقيق قاعدة بيانات منصة «رِحلة» (Rihla)

> **نوع المهمة:** تدقيق قاعدة بيانات — قراءة فقط (READ-ONLY)، بدون أي تعديل على البيانات أو المخطط.
> **المسار:** `C:\xampp\htdocs\rihla-site`
> **قاعدة البيانات:** `rihla` على `127.0.0.1:3307` — MariaDB 10.4.28.
> **PHP CLI / MySQL CLI:** `C:\xampp\php\php.exe` (PHP 8.2.4)، `C:\xampp\mysql\bin\mysql.exe`.
> **الأسلوب:** استعلامات `information_schema`/`SHOW` على الجداول الحيّة، مع تصدير بيانات المخطط (`TABLES`/`COLUMNS`/`STATISTICS`/`KEY_COLUMN_USAGE`/`TABLE_CONSTRAINTS`) إلى ملفات خارج المشروع للتحليل، وإعادة فحص استخدام الكود (116 ملف PHP) مقابل أسماء الجداول.
> **تاريخ التقرير:** 2026-12-19 (تحديث — التقرير السابق كان بتاريخ 2026-12-14).

---

## 1. منهجية التدقيق ونطاقه

- الاتصال بقاعدة البيانات الحيّة على المنفذ `3307` واستخراج:
  - الجداول مع `ENGINE` و`TABLE_COLLATION` و`TABLE_ROWS` (104 جدولاً).
  - كل الأعمدة وأنواعها و`NULL`/`DEFAULT`/`KEY`/`EXTRA` من `information_schema.COLUMNS` (1274 عموداً).
  - المفاتيح الأساسية والأجنبية والفهارس وقيود `UNIQUE` من `information_schema.STATISTICS` و`KEY_COLUMN_USAGE` و`TABLE_CONSTRAINTS`.
- مطابقة استخدام الكود مع القاعدة عبر فحص نصّي لأسماء الجداول وأدوات SQL (`FROM`/`JOIN`/`INTO`/`UPDATE`) في كل ملفات PHP (116 ملفاً، باستثناء `vendor/` و`mobile/` و`public/assets/`).

### «غير متحقق»
- **التحقق على مستوى العمود (policy: كود يشير إلى عمود غير موجود):** غير متحقق بشكل كامل؛ لأن الخدمات تُنشئ أعمدة ديناميكياً عبر `hasColumn`/`ensureColumn` (45 استدعاءً في 6 ملفات)، ما يجعل المطابقة الثابتة غير حاسمة. ما ورد هنا مؤكد فقط للجداول.
- فحص التكرار/اليتامى يغطي الجداول التي تحتوي بيانات فعلياً؛ الجداول الفارغة (كثير من جداول الإعدادات) لا تُنتج نتائج.

---

## 2. الملخص التنفيذي

| المستوى | العدد |
|---|---|
| **P0** (حرِج) | 0 |
| **P1** (مرتفع) | 0 |
| **P2** (متوسط) | 4 |
| **P3** (منخفض) | 1 |
| **INFO** (معلوماتي) | 6 |
| **الإجمالي** | **11** |

**إحصاءات عامة:** عدد الجداول = **104** جدولاً + 0 View، إجمالي الأعمدة = **1274**، إجمالي قيود FOREIGN KEY = **169**، قيود UNIQUE = **62**، صفوف الفهارس = **461**.

> **تغيّر جوهري عن التدقيق السابق (2026-12-14):** ارتفع عدد الجداول من 92 إلى **104** (12 جدولاً جديداً)، والأعمدة من 1048 إلى **1274**، والمفاتيح الخارجية من 168 إلى **169**.

---

## 3. جرد الجداول وعدد الأعمدة (104 جدولاً)

| الجدول | أعمدة | الجدول | أعمدة | الجدول | أعمدة |
|---|---:|---|---:|---|---:|
| account_transactions | 11 | accounts | 8 | agent_commissions | 9 |
| agent_wallet_transactions | 13 | agent_wallets | 8 | agents | 14 |
| android_app_error_reports | 16 | android_app_home_elements | 13 | android_app_sections | 15 |
| android_app_settings | 22 | android_app_versions | 8 | api_tokens | 8 |
| audit_logs | 11 | banks | 11 | booking_passengers | 4 |
| booking_request_logs | 9 | booking_requests | 30 | booking_seats | 5 |
| booking_segments | 10 | bookings | 31 | bus_layout_elements | 14 |
| bus_seats | 13 | buses | 22 | cities | 6 |
| cms_media | 15 | cms_media_folders | 5 | cms_menus | 12 |
| cms_page_versions | 7 | cms_pages | 23 | cms_redirects | 6 |
| cms_sections | 12 | cms_settings | 4 | companies | 17 |
| company_cities | 6 | company_currencies | 8 | company_exchange_rate_logs | 7 |
| company_fee_policies | 16 | company_financial_settings | 8 | company_images | 7 |
| company_role_permissions | 5 | company_settlements | 14 | company_users | 6 |
| contact_branches | 16 | contact_channels | 12 | contact_messages | 12 |
| countries | 6 | currencies | 8 | customers | 5 |
| exchange_rates | 9 | expenses | 9 | invoice_lines | 11 |
| invoices | 19 | languages | 9 | login_attempts | 5 |
| notifications | 10 | otp_challenges | 19 | otp_provider_logs | 11 |
| otp_provider_settings | 20 | otp_providers | 45 | otp_registration_payloads | 8 |
| otp_settings | 25 | passenger_field_definitions | 28 | passenger_field_values | 8 |
| passengers | 22 | passport_rules | 11 | payment_attempts | 24 |
| payment_gateway_settings | 27 | payment_webhook_events | 12 | payments | 23 |
| permissions | 5 | platform_fee_policy | 16 | public_page_settings | 8 |
| refunds | 15 | registration_settings | 10 | role_permissions | 2 |
| roles | 5 | route_segments | 8 | route_stops | 7 |
| route_subroute_links | 6 | route_subroutes | 15 | routes | 10 |
| security_settings | 14 | segment_prices | 10 | site_identity_translations | 8 |
| site_settings | 11 | stations | 11 | tax_settings | 9 |
| ticket_templates | 25 | tickets | 10 | translation_keys | 6 |
| translations | 6 | trip_display_settings | 11 | trip_price_change_logs | 9 |
| trip_reviews | 12 | trip_seat_inventory | 6 | trip_segment_prices | 8 |
| trips | 21 | user_devices | 20 | user_language_preferences | 3 |
| user_roles | 5 | user_sessions | 14 | users | 15 |
| visa_types | 10 | vouchers | 20 | | |

**أوسع الجداول:** `otp_providers` (45)، `bookings` (31)، `booking_requests` (30)، `passenger_field_definitions` (28)، `payment_gateway_settings` (27).
**تقديرات عدد السجلات (TABLE_ROWS تقديري):** trip_seat_inventory≈1260، audit_logs≈722، login_attempts≈195، bus_seats≈178، notifications≈135، user_sessions≈88، role_permissions≈87، permissions≈69، translations≈68، otp_provider_logs≈54، otp_challenges≈41، passengers≈30، trips≈28، bookings≈20، tickets≈19، payments≈18، users≈14، companies≈4.

---

## 4. المفاتيح الأساسية (PRIMARY KEY)

- **كل الجداول الـ104 تمتلك مفتاحاً أساسياً** — لا يوجد جدول بلا PK.
- أغلبها `id` بنمط `AUTO_INCREMENT`؛ عائلات نوع المفتاح:
  - `bigint(20) unsigned` — **78** جدولاً (النمط السائد).
  - `int(10) unsigned` — **7** جداول: `cms_media`, `cms_media_folders`, `cms_menus`, `cms_pages`, `cms_redirects`, `cms_sections`, `contact_branches`.
  - `tinyint(3) unsigned` — **11** جدول إعدادات أحادي الصف: `android_app_settings`, `android_app_versions`, `otp_provider_settings`, `otp_settings`, `platform_fee_policy`, `public_page_settings`, `registration_settings`, `security_settings`, `site_settings`, `tax_settings`, `trip_display_settings`.
  - `smallint(5) unsigned` — `languages`.
- جداول بمفاتيح مركّبة طبيعية (بلا `AUTO_INCREMENT`): `company_role_permissions(company_id,role_id,permission_id)`، `role_permissions(role_id,permission_id)`، `cms_settings(setting_key)`، `otp_registration_payloads(challenge_id)`، `user_language_preferences(user_id)`، `company_fee_policies(company_id)`، `company_financial_settings(company_id)`.

---

## 5. المفاتيح الخارجية (FOREIGN KEY)

- **169 قيد FK فعلي** موجود، وجميعها متسقة النوع بين العمود الأب والابن (`bigint↔bigint`، `int↔int`)؛ **لم تُكتشف أي حالة عدم تطابق نوع**.
- **العلاقات المنطقية المهمة المغطاة بـFK:** `bookings`→(companies, trips, customers, agents, users, currencies)، `booking_seats`→(bookings, booking_passengers, bus_seats)، `booking_segments`→(bookings, route_segments)، `payments`→(bookings, currencies, users)، `trips`→(companies, routes, buses, route_subroutes)، `tickets`→(bookings, booking_passengers, booking_seats)، `passenger_field_values`→(passengers, bookings, customers)… إلخ.

### [DB-02] P2 — أعمدة ربط مفتقدة للفهرس والمفتاح الخارجي
الأعمدة التالية ذات طبيعة ربط منطقي لكنها **بلا فهرس وبلا FK**:

| الجدول | العمود | النوع | العلاقة المنطقية المتوقعة |
|---|---|---|---|
| `stations` | `company_id` | bigint unsigned | → `companies.id` |
| `stations` | `agent_id` | bigint unsigned | → `agents.id` |
| `payments` | `bank_id` | bigint unsigned | → `banks.id` |
| `booking_requests` | `trip_id` | bigint unsigned | → `trips.id` |
| `booking_requests` | `new_trip_id` | bigint unsigned | → `trips.id` |
| `booking_requests` | `new_segment_id` | bigint unsigned | → `route_segments.id` |
| `passengers` | `nationality_country_id` | bigint unsigned | → `countries.id` |
| `passengers` | `visa_type_id` | bigint unsigned | → `visa_types.id` |
| `passenger_field_definitions` | `depends_on_visa_type_id` | bigint unsigned | → `visa_types.id` |
| `android_app_error_reports` | `user_id` | bigint unsigned | → `users.id` |

**الأثر:** احتمال بقاء مراجع يتيمة (انظر تقرير سلامة البيانات)، ومسح جدولي كامل (`full scan`) عند الاستعلام على هذه الأعمدة دون فهرس.
**دليل الاستعلام:** استخراج كل الأعمدة المنتهية بـ`_id` مع `COLUMN_KEY=''` وغياب أي صف مطابق في `information_schema.STATISTICS` لنفس العمود.

---

## 6. الفهارس وقيود UNIQUE

- **62 قيد UNIQUE فعلي**، منها مفاتيح ربط أعمال: `bookings.booking_number`، `tickets.ticket_number`/`qr_token`، `invoices.invoice_number`، `users.email/phone/username`، `agents.user_id`، `customers.user_id`، `visa_types.code`، `passenger_field_definitions.field_key`، `android_app_sections.section_key`، `trip_seat_inventory(trip_id,bus_seat_id)`، `booking_segments(booking_id,route_segment_id)`، `route_segments(route_id,origin_stop_id,destination_stop_id)`…
- **115 فهرساً مُسمّى** (`idx_*`/`uq_*`)، كلها **BTREE** — لا وجود لفهارس FULLTEXT/SPATIAL/HASH ولا Views.
- فهارس مركّبة جيدة على جداول الحجم الكبير: `bookings.idx_bookings_company_status(company_id,status,created_at)`، `bookings.idx_bookings_trip_status(trip_id,status,held_until)`، `trips.idx_trips_search(company_id,route_id,status,departure_at)`، `booking_seats.idx_booking_seats_conflict(bus_seat_id,booking_id)`، `otp_challenges.idx_otp_destination_created(destination_hash,created_at)`، `login_attempts.idx_login_attempts_email_ip_date(email,ip_address,attempted_at)`.
- **لا توجد فهارس مكررة** بنفس الأعمدة بنفس الترتيب في أي جدول.

### [DB-03] P3 — أعمدة تدقيق/معرّفات خارجية بلا فهرس (أداء)
`company_cities.updated_by_user_id`، `company_currencies.updated_by_user_id`، `company_exchange_rate_logs.changed_by_user_id`، `platform_fee_policy.updated_by_user_id`، `audit_logs.entity_id`، `notifications.reference_id`، `account_transactions.reference_id`، `payments.provider_invoice_id`، `payments.provider_payment_id`، `refunds.provider_refund_id`، `refunds.provider_payment_id` — بلا فهرس. أثرها **أداء فقط** (تقليل مسح الجدول عند التقارير).

---

## 7. المحركات والترميز

### [DB-06] INFO — نتيجة مطمئنة
- **كل الجداول الـ104 = `InnoDB`**.
- **كل الجداول = `utf8mb4_unicode_ci`** (لا يوجد أي جدول بترميز مختلف أو `latin1`).
- لا توجد جداول `MyISAM`/`MEMORY` ولا Views.
**الاستعلام:** `SELECT TABLE_NAME,ENGINE,TABLE_COLLATION FROM information_schema.TABLES WHERE TABLE_SCHEMA=DATABASE() AND (ENGINE<>'InnoDB' OR TABLE_COLLATION NOT LIKE 'utf8mb4%')` → **أعاد صفر صفوف**.

---

## 8. عدم تناسق أنواع الأعمدة المرتبطة

جميع أزواج الأعمدة المرتبطة فعلياً بـFK متطابقة النوع. الملاحظات الآتية على المستوى العام:

### [DB-04] P2 — تناقض نوع `cities.translations_json` بين المخطط والكود
- في القاعدة: `translations_json LONGTEXT NULL`.
- في الكود: `includes/ReferenceService.php:21` يستخدم `ensureColumn('cities','translations_json',"ALTER TABLE cities ADD COLUMN translations_json JSON NULL ...")`.
**الأثر:** إن أُنشئ العمود من المسار الديناميكي فسيكون `JSON`، بينما هو الآن `LONGTEXT` → اختلاف محتمل بين بيئتين وتوقعات الاستعلامات (`JSON_EXTRACT` مقابل نصّي).

### [DB-05] P2 — تباين عرض المفاتيح بين عائلات الجداول
- أغلب الجداول: `id BIGINT(20) UNSIGNED`.
- جداول CMS وبعض المراجع: `int(10) unsigned` (7 جداول)، وجداول الإعدادات: `tinyint`/`smallint` (12 جدولاً) — انظر القسم 4.
**الأثر:** لا يكسر FK القائمة (متطابقة داخلياً)، لكنه يزيد احتمال خطأ النوع عند إضافة FK جديد بين عائلتين مختلفتين مستقبلاً (مثال: ربط `android_app_error_reports.user_id BIGINT` بـ`users.id BIGINT` جيد، لكن ربط جدول إعدادات `TINYINT` بمرجع `BIGINT` يحتاج انتباهاً).

---

## 9. قيود UNIQUE و NOT NULL والقيم الافتراضية (عيّنات)

- حقول جوهرية `NOT NULL` بلا افتراضي (تُفرض من الكود): `bookings.total_amount`، `bookings.held_until`، `bookings.company_id`، `bookings.trip_id`، `payments.amount`، `payments.booking_id`، `tickets.amount`، وكل الأعمدة المالية `decimal(14,2)` (20 عموداً: `agent_commissions.amount`، `agent_wallet_transactions.balance_before/after`، `booking_segments.unit_amount`، `trip_segment_prices.amount`… إلخ).
- قيم افتراضية سليمة: `bookings.status='pending'`، `bookings.payment_status='unpaid'`، `payments.status='pending'`، عدّادات `0`، أعلام `tinyint(1) DEFAULT 0/1`.
- `bookings.customer_id` و`bookings.agent_id` **nullable** (بالتصميم للحجوزات العامة/غير الوكيلية).
- **61 عموداً بنوع `ENUM`** (أداة ضبط نطاق جيدة): أبرزها `bookings.status`، `bookings.payment_status`، `bookings.source`، `trips.status`، `payments.status`، `tickets.status`، `passenger_field_definitions.field_type`، `android_app_versions.update_type`، `vouchers.status`…

---

## 10. مطابقة الجداول مع استخدام الكود

- **لا يوجد جدول غير مستخدم:** الفحص النصّي لأسماء الجداول الـ104 في 116 ملف PHP **لم يجد أي جدول غير مُشار إليه** — بما فيها الجداول الـ12 الجديدة (كلها مُشار إليها في خدمات مثل `AndroidAppSettingsService.php`، `AndroidAppVersionService.php`، `AndroidAppSectionService.php`، `AndroidErrorReportService.php`، `PassengerFieldService.php`، `PassportRuleService.php`، `VisaTypeService.php`، `TicketTemplateService.php`، `RegistrationSettingsService.php`، و`OtpService.php`).
- **لا يوجد جدول يشير إليه الكود وغير موجود فعلياً:** تحليل رموز SQL (بعد `FROM`/`JOIN`/`INTO`/`UPDATE`) لم يُنتج أي اسم جدول مفقود (النواتج كانت أسماء أعمدة أو كلمات عامة).

### [DB-01] P2 — تعديل المخطط ديناميكياً في زمن الطلب (Schema Drift)
- 45 استدعاءً لـ`ensureColumn`/`hasColumn` في 6 ملفات: `AdminService.php` (20)، `ReferenceService.php` (8)، `Auth.php` (6)، `BookingService.php` (6)، `BookingRequestService.php` (3)، `TripDisplaySettingsService.php` (2).
- تنفّذ `ALTER TABLE ... ADD COLUMN` عند الحاجة (مثال: `ReferenceService.php:21-37`).
**الأثر:** المخطط الفعلي قد ينحرف عن ملفات الهجرات؛ وبعض الأعمدة تُنشأ وقت التشغيل؛ خطر تنفيذ DDL على مسار الطلب وعدم اتساق بين بيئة وأخرى. يُوصى بنقل هذه الإضافات إلى هجرات ثابتة.

---

## 11. قائمة مشكلات بنية القاعدة

| # | المستوى | الجدول/الملف | الوصف | الأثر |
|---|---|---|---|---|
| DB-01 | P2 | `includes/*` (6 ملفات) | تعديل المخطط ديناميكياً بـ45 استدعاءً | انحراف المخطط، DDL في زمن الطلب |
| DB-02 | P2 | `stations`,`payments`,`booking_requests`,`passengers`,`passenger_field_definitions`,`android_app_error_reports` | أعمدة ربط بلا فهرس ولا FK (10 أعمدة) | مراجع يتيمة + بطء |
| DB-03 | P3 | متعدد | أعمدة تدقيق/معرّفات خارجية بلا فهرس (11 عموداً) | أداء التقارير |
| DB-04 | P2 | `cities.translations_json` | القاعدة LONGTEXT والكود JSON | اختلاف بيئات |
| DB-05 | P2 | `cms_*`,`contact_branches`, جداول الإعدادات | عرض مفاتيح INT/TINYINT مقابل BIGINT في بقية النظام | خطر خطأ نوع عند FK مستقبلي |
| DB-06 | INFO | القاعدة كاملة | 104 جدولاً InnoDB/utf8mb4 | سليم |
| DB-07 | INFO | القاعدة كاملة | كل الجداول لها PK، 169 FK متسقة النوع | سليم |
| DB-08 | INFO | القاعدة كاملة | لا جداول غير مستخدمة، لا جداول مفقودة | سليم |
| DB-09 | INFO | القاعدة كاملة | 62 قيد UNIQUE ولا فهارس مكررة | سليم |
| DB-10 | INFO | 12 جدولاً جديداً | إضافات منذ تدقيق 2026-12-14 (انظر القسم 12) | سليم |
| DB-11 | INFO | القاعدة كاملة | 61 عمود `ENUM` لضبط نطاق القيم | سليم |

> المشكلات المالية/التكاملية (DB-20 وما بعدها) في التقرير المرافق: `DATA_INTEGRITY_AUDIT.md`.

---

## 12. الجداول الـ12 الجديدة منذ التدقيق السابق (2026-12-14)

| الجدول | الأعمدة | الوظيفة | ملاحظات بنيوية |
|---|---:|---|---|
| `android_app_settings` | 22 | إعدادات تطبيق الأندرويد (ألوان، روابط API لكل بيئة، مهلات) | PK `tinyint` أحادي الصف |
| `android_app_versions` | 8 | سياسة إصدارات التطبيق (آخر إصدار/الحد الأدنى/نوع التحديث) | PK `tinyint`، `update_type ENUM` |
| `android_app_sections` | 15 | أقسام/واجهات التطبيق | `section_key` UNIQUE |
| `android_app_home_elements` | 13 | عناصر الصفحة الرئيسية (بانر/نص/رابط سريع) | `element_type ENUM` |
| `android_app_error_reports` | 16 | استقبال تقارير أخطاء التطبيق | `status ENUM`، `user_id` بلا فهرس/FK (DB-02) |
| `otp_provider_logs` | 11 | سجل عمليات مزوّدي OTP | فهارس مركّبة `(provider_id, created_at)` و`(channel, created_at)` |
| `otp_providers` | 45→ | توسّع بجدول مزوّدي OTP (ارتفع إلى 45 عموداً) | — |
| `passenger_field_definitions` | 28 | تعريفات حقول المسافر الديناميكية | `field_key` UNIQUE، `field_type ENUM` (11 قيمة) |
| `passenger_field_values` | 8 | قيم حقول المسافرين | `(passenger_id, field_key)` UNIQUE |
| `passport_rules` | 11 | قواعد التحقق من أرقام الجوازات لكل دولة | `country_id` بلا FK |
| `registration_settings` | 10 | إعدادات التسجيل (إظهار/إلزام البريد والهاتف) | PK `tinyint` أحادي الصف |
| `ticket_templates` | 25 | قوالب طباعة التذاكر (ألوان، خطوط، HTML) | `is_default` مفهرس |

> ملاحظة: `otp_providers` لم يكن جديداً لكنه توسّع بشكل ملحوظ (من 32 إلى 45 عموداً).

---

## 13. التوصيات

1. **(P2)** إضافة فهارس/مفاتيح أجنبية للأعمدة العشرة في DB-02 (بدءاً بـ`passengers.visa_type_id` و`payments.bank_id`).
2. **(P2)** نقل إضافات الأعمدة الديناميكية (`ensureColumn`) إلى هجرات ثابتة وإزالتها من مسار الطلب (DB-01).
3. **(P2)** توحيد نوع `cities.translations_json` بين المخطط والكود (DB-04).
4. **(P2)** توحيد عائلات أنواع مفاتيح `id` قبل أي توسعة مستقبلية للعلاقات (DB-05).
5. **(P3)** إضافة فهارس لأعمدة التقارير الخارجية عند الحاجة (DB-03).
