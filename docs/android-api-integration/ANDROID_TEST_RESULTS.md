# نتائج الاختبارات الفعلية

## 1. اختبارات حية (قراءة فقط على `https://hayyansaffer.mihosting.site/api/v1/`)

| الاختبار | النتيجة | الدليل المختصر |
| --- | --- | --- |
| `GET /api/v1/health` | **ناجح** | `HTTP/2 200`, `success: true`, `service: bus-booking-api`, `csrf_token` حاضر |
| `GET /api/v1/index.php?route=health` | **ناجح** | `HTTP/2 200`, نفس النتيجة |
| `GET countries` / `cities?country_id=1` / `currencies` / `companies` / `routes` / `routes/7` / `stations?city_id=1` | **ناجح** | `200 OK` وبيانات فعلية من قاعدة البيانات |
| `GET trips/upcoming?limit=2` / `trips/77` | **ناجح** | `200 OK` (أظهرت `TR-000038`) |
| `GET trips/77/seats` بدون `segment_id` | **ناجح (تحقق)** | `422 VALIDATION_ERROR: معرّف المسار الفرعي مطلوب.` |
| `GET trips/77/seats&segment_id=2` | **ناجح** | `200 OK` مع قائمة مقاعد فعلية (`V001`, `V002`...) |
| `GET settings/*` / `timezones` / `payment-options` / `cms/*` / `contact-channels` / `language/context` / `app/status` / `app/version` / `auth/otp/channels` | **ناجح** | `200 OK` (رُصدت فروقات المحتوى/الإصدار في تقرير التدقيق) |
| `GET stations` بدون `city_id` | **ناجح (تحقق)** | `422 VALIDATION_ERROR` |
| المسارات الخاصة بدون جلسة (10 مسارات) | **ناجح** | جميعها أعادت `401 AUTH_REQUIRED / UNAUTHORIZED` |
| `POST auth/login`, `auth/token`, `auth/register`, `bookings` بدون CSRF | **ناجح** | جميعها أعادت `403 CSRF_VALIDATION_FAILED` |
| تحويل HTTP إلى HTTPS | **ناجح** | `301 Moved Permanently` إلى `https://hayyansaffer.mihosting.site/api/v1/health` |
| إرسال ~30 طلبًا متتاليًا | **رُصد عائق استضافة** | ظهر تحدي `nginx`: `HTTP 200 text/html` (`Security Check Required`) لطلبات GET و`405 Not Allowed` لطلبات POST |

## 2. اختبارات آلية محلية (Android JVM / Robolectric)

- `compile_applet`: **ناجح** (`Build succeeded`) بعد استبعاد متغيرات خادم PHP من `BuildConfig` عبر `secrets.ignoreList` في `app/build.gradle.kts` (عالج خطأ `illegal start of expression` لقيم `.env.example` الفارغة ومنع تسريب أسرار الخادم داخل APK).
- التحقق من `BuildConfig.java` المولّد: يحتوي فقط على `DEBUG`, `APPLICATION_ID`, `BUILD_TYPE`, `VERSION_CODE`, `VERSION_NAME`, و`API_BASE_URL = "https://hayyansaffer.mihosting.site/api/v1/"` (خالٍ من `100.88.166.4` ومن جميع مفاتيح الخادم).
- `./gradlew :app:testDebugUnitTest --console=plain`: **ناجح — 73/73 اختبار** (`BUILD SUCCESSFUL`).
- أبرز الاختبارين المضافين في `RihlaApiContractTest.kt`:
  1. `html security check challenge maps cleanly to rate limited error` — **ناجح** (بعد مطابقة النص العربي `للتحقق الأمني`).
  2. `getSeatMap resolves missing segmentId from trip detail before calling seats endpoint` — **ناجح**.

## 3. اختبارات غير منفّذة (يتطلب حساب اختبار مخصص أو استثناء WAF)

- التسجيل، الدخول، OTP، استعادة كلمة المرور، إنشاء حجز فعلي، رفع إيصال، عرض التذكرة، تعديل/إلغاء الحجز، تحديث الملف الشخصي، تسجيل الخروج وإثبات إبطال التوكن في قاعدة البيانات الحية.
- مطابقة الصفوف داخل MariaDB المستضافة مباشرةً (لا يتوفر اتصال DB مباشر من هذه البيئة).
