<?php

declare(strict_types=1);

if (PHP_SAPI !== 'cli') {
    http_response_code(403);
    exit("CLI only.\n");
}

require_once __DIR__ . '/../includes/bootstrap.php';

use App\Includes\CmsMenuService;
use App\Includes\CmsService;

$cms = new CmsService($database);
$actor = ['id' => 0, 'roles' => ['super_admin'], 'permissions' => ['manage_settings']];
$section = static function (string $type, string $arTitle, string $enTitle, array $arContent, array $enContent): array {
    return [
        'type' => $type,
        'title_ar' => $arTitle,
        'content' => $arContent,
        'translations' => [
            'ar' => ['title' => $arTitle, 'content' => $arContent],
            'en' => ['title' => $enTitle, 'content' => $enContent],
        ],
        'is_active' => 1,
    ];
};
$text = static fn(string $value): array => ['text' => $value];
$hero = static fn(string $arTitle, string $enTitle, string $arText, string $enText, string $arButton = '', string $enButton = '', string $link = '#'): array =>
$section('hero', $arTitle, $enTitle, [
    'text' => $arText,
    'btn_text' => $arButton,
    'btn_link' => $link,
    'background_color' => '#174a7e',
    'text_color' => '#ffffff',
], [
    'text' => $enText,
    'btn_text' => $enButton,
    'btn_link' => $link,
    'background_color' => '#174a7e',
    'text_color' => '#ffffff',
]);
$services = static function (array $arItems, array $enItems) use ($section): array {
    return $section('services', 'مميزات المنصة', 'Platform features', ['items' => $arItems], ['items' => $enItems]);
};
$html = static fn(string $arTitle, string $enTitle, string $arMarkup, string $enMarkup): array =>
$section('html', $arTitle, $enTitle, ['html' => $arMarkup], ['html' => $enMarkup]);

$devEndpointsAr = <<<'HTML'
<section class="developer-section"><div class="developer-section-head"><span>القراءة العامة</span><h2>مسارات API المتاحة</h2></div><div class="developer-table-wrap"><table class="developer-table"><thead><tr><th>المورد</th><th>الطريقة والمسار</th><th>الغرض</th></tr></thead><tbody><tr><td>حالة الخدمة</td><td dir="ltr">GET ?route=health</td><td>حالة API وإصدارها.</td></tr><tr><td>الدول والمدن</td><td dir="ltr">GET ?route=countries / cities</td><td>الدول والمدن النشطة.</td></tr><tr><td>الشركات والمسارات</td><td dir="ltr">GET ?route=companies / routes</td><td>الشركات والمسارات المنشورة.</td></tr><tr><td>الرحلات القادمة</td><td dir="ltr">GET ?route=trips/upcoming&amp;limit=20</td><td>حتى 50 رحلة مفتوحة وقادمة.</td></tr><tr><td>البحث</td><td dir="ltr">GET ?route=trips/search</td><td>استخدم origin_city_id وdestination_city_id وdate=YYYY-MM-DD وbus_type اختياري.</td></tr><tr><td>تفاصيل الرحلة والمقاعد</td><td dir="ltr">GET ?route=trips/ID و trips/ID/seats</td><td>تفاصيل الرحلة والمقاعد المتاحة للمقطع.</td></tr></tbody></table></div><p class="developer-note">عنوان API الأساسي: <code dir="ltr">api/v1/index.php</code>. أرسل ترويسة <code dir="ltr">Accept: application/json</code> واقرأ غلاف success وdata من الاستجابة.</p></section>
HTML;
$devEndpointsEn = <<<'HTML'
<section class="developer-section"><div class="developer-section-head"><span>Public reads</span><h2>Available API routes</h2></div><div class="developer-table-wrap"><table class="developer-table"><thead><tr><th>Resource</th><th>Method and route</th><th>Purpose</th></tr></thead><tbody><tr><td>Health</td><td dir="ltr">GET ?route=health</td><td>API status and version.</td></tr><tr><td>Countries and cities</td><td dir="ltr">GET ?route=countries / cities</td><td>Active countries and cities.</td></tr><tr><td>Companies and routes</td><td dir="ltr">GET ?route=companies / routes</td><td>Published companies and routes.</td></tr><tr><td>Upcoming trips</td><td dir="ltr">GET ?route=trips/upcoming&amp;limit=20</td><td>Up to 50 open, upcoming trips.</td></tr><tr><td>Search</td><td dir="ltr">GET ?route=trips/search</td><td>Use origin_city_id, destination_city_id, date=YYYY-MM-DD, and optional bus_type.</td></tr><tr><td>Trip and seat details</td><td dir="ltr">GET ?route=trips/ID and trips/ID/seats</td><td>Trip details and seats available for a segment.</td></tr></tbody></table></div><p class="developer-note">API base URL: <code dir="ltr">api/v1/index.php</code>. Send <code dir="ltr">Accept: application/json</code> and read the success and data response envelope.</p></section>
HTML;
$devAuthAr = <<<'HTML'
<section class="developer-section"><div class="developer-section-head"><span>المصادقة</span><h2>الجلسة ورمز Bearer</h2></div><div class="developer-grid-two"><article class="developer-card"><h3>جلسة الموقع وCSRF</h3><p>العمليات المعدّلة تتطلب مستخدماً مصادقاً ورمز CSRF صالحاً في ترويسة <code dir="ltr">X-CSRF-Token</code>. احصل على الرمز من جلسة الموقع ولا تضع أسرار الخادم في تطبيق المتصفح.</p></article><article class="developer-card"><h3>Bearer Token</h3><p>تُرسل الرموز التي يصدرها النظام في ترويسة Authorization. يخزن الخادم بصمة الرمز ولا يعرض الرمز كاملاً مرة أخرى.</p><pre dir="ltr"><code>Authorization: Bearer YOUR_API_TOKEN
Accept: application/json</code></pre></article></div><p>تُرفض الطلبات غير المصرح بها برمز HTTP مناسب ورسالة عامة، ولا ينبغي اعتبار إخفاء عناصر الواجهة بديلاً عن تحقق الخادم.</p></section>
HTML;
$devAuthEn = <<<'HTML'
<section class="developer-section"><div class="developer-section-head"><span>Authentication</span><h2>Sessions and bearer tokens</h2></div><div class="developer-grid-two"><article class="developer-card"><h3>Site session and CSRF</h3><p>Mutating operations require an authenticated user and a valid CSRF token in the <code dir="ltr">X-CSRF-Token</code> header. Obtain the token from the site session and never expose server secrets in a browser application.</p></article><article class="developer-card"><h3>Bearer token</h3><p>Tokens issued by the system are sent in the Authorization header. The server stores a token hash and does not reveal the full token again.</p><pre dir="ltr"><code>Authorization: Bearer YOUR_API_TOKEN
Accept: application/json</code></pre></article></div><p>Unauthorized requests receive an appropriate HTTP status and a generic message. Hiding interface elements is never a replacement for server-side authorization.</p></section>
HTML;
$devBookingAr = <<<'HTML'
<section class="developer-section"><div class="developer-section-head"><span>الحجز</span><h2>إنشاء الحجز والتحقق من البيانات</h2></div><p>تتطلب عملية إنشاء الحجز حساباً مصادقاً وCSRF صالحاً. الحقول تشمل trip_id وsegment_id وseats وpassengers وقناة الدفع المسموحة. يعيد الخادم التحقق من الرحلة والمقطع والمقاعد والسعر والعملة؛ لا تعتمد على السعر المرسل من العميل.</p><pre dir="ltr"><code>POST ?route=bookings
Content-Type: application/json
X-CSRF-Token: CSRF_FROM_SESSION

{
  "trip_id": 123,
  "segment_id": 456,
  "seats": ["A1"],
  "passengers": [{
    "full_name_ar": "اسم المسافر",
    "gender": "male",
    "phone": "رقم الهاتف"
  }],
  "payment_channel": "company"
}</code></pre><p>يقفل الخادم مخزون المقاعد داخل معاملة ويرفض الحجز المكرر أو المقعد غير المتاح. إلغاء الحجز عملية مصادق عليها وتخضع لحالة الحجز والصلاحيات.</p></section>
HTML;
$devBookingEn = <<<'HTML'
<section class="developer-section"><div class="developer-section-head"><span>Bookings</span><h2>Create a booking and validate data</h2></div><p>Booking creation requires an authenticated account and a valid CSRF token. Fields include trip_id, segment_id, seats, passengers, and an allowed payment channel. The server revalidates the trip, segment, seats, price, and currency; never trust a price supplied by the client.</p><pre dir="ltr"><code>POST ?route=bookings
Content-Type: application/json
X-CSRF-Token: CSRF_FROM_SESSION

{
  "trip_id": 123,
  "segment_id": 456,
  "seats": ["A1"],
  "passengers": [{
    "full_name_ar": "Passenger name",
    "gender": "male",
    "phone": "Phone number"
  }],
  "payment_channel": "company"
}</code></pre><p>The server locks seat inventory in a transaction and rejects duplicate bookings or unavailable seats. Cancellation is authenticated and subject to booking state and permissions.</p></section>
HTML;
$devErrorsAr = <<<'HTML'
<section class="developer-section"><div class="developer-section-head"><span>الأمان والاستجابة</span><h2>أكواد الخطأ وحدود التكامل</h2></div><div class="developer-table-wrap"><table class="developer-table"><thead><tr><th>HTTP</th><th>المعنى</th><th>التصرف</th></tr></thead><tbody><tr><td>401</td><td>UNAUTHORIZED</td><td>سجّل الدخول أو جدّد الاعتماد.</td></tr><tr><td>403</td><td>FORBIDDEN</td><td>تحقق من صلاحيات المستخدم.</td></tr><tr><td>404</td><td>NOT_FOUND</td><td>المورد غير موجود.</td></tr><tr><td>409</td><td>SEAT_NOT_AVAILABLE</td><td>أعد تحميل مخزون المقاعد.</td></tr><tr><td>422</td><td>VALIDATION_ERROR</td><td>راجع الحقول المرسلة.</td></tr><tr><td>429</td><td>RATE_LIMITED</td><td>خفّض معدل المحاولات.</td></tr><tr><td>500</td><td>INTERNAL_SERVER_ERROR</td><td>أعد المحاولة لاحقاً دون كشف تفاصيل داخلية.</td></tr></tbody></table></div><p>استخدم HTTPS في الإنتاج، واحفظ الرموز على Backend آمن، ولا ترسل بيانات البطاقة إلى API. لا تتوفر حالياً Webhooks عامة لشركات النقل أو لوحة مفاتيح API مستقلة للشركات.</p></section>
HTML;
$devErrorsEn = <<<'HTML'
<section class="developer-section"><div class="developer-section-head"><span>Security and responses</span><h2>Error codes and integration notes</h2></div><div class="developer-table-wrap"><table class="developer-table"><thead><tr><th>HTTP</th><th>Meaning</th><th>Action</th></tr></thead><tbody><tr><td>401</td><td>UNAUTHORIZED</td><td>Sign in or renew credentials.</td></tr><tr><td>403</td><td>FORBIDDEN</td><td>Check user permissions.</td></tr><tr><td>404</td><td>NOT_FOUND</td><td>The resource does not exist.</td></tr><tr><td>409</td><td>SEAT_NOT_AVAILABLE</td><td>Reload seat inventory.</td></tr><tr><td>422</td><td>VALIDATION_ERROR</td><td>Review submitted fields.</td></tr><tr><td>429</td><td>RATE_LIMITED</td><td>Reduce request frequency.</td></tr><tr><td>500</td><td>INTERNAL_SERVER_ERROR</td><td>Retry later without exposing internal details.</td></tr></tbody></table></div><p>Use HTTPS in production, keep tokens in a secure backend, and never send card data to this API. Public transport-company webhooks and a standalone company API-key portal are not currently available.</p></section>
HTML;

$pages = [
    'home' => [
        'translations' => [
            'ar' => ['title' => 'الرئيسية', 'seo_title' => 'احجز رحلتك بين المدن | منصة رحلة', 'seo_description' => 'ابحث عن الرحلات المتاحة، قارن بياناتها ومقاعدها، وأرسل طلب الحجز بخطوات واضحة.', 'seo_keywords' => 'حجز رحلات, باصات, سفر بين المدن', 'og_title' => 'ابدأ رحلتك مع منصة رحلة', 'og_description' => 'بحث مباشر عن الرحلات ومعلومات المقاعد والأسعار.'],
            'en' => ['title' => 'Home', 'seo_title' => 'Book an Intercity Trip | Rihla', 'seo_description' => 'Find available trips, compare schedules and seats, and submit a booking request in clear steps.', 'seo_keywords' => 'trip booking, bus travel, intercity travel', 'og_title' => 'Start your journey with Rihla', 'og_description' => 'Search live trips and review seat and fare details.'],
        ],
        'sections' => [
            $hero('سافر بين المدن براحة واطمئنان', 'Travel between cities with confidence', 'ابحث عن الرحلة المناسبة، راجع تفاصيل المقاعد والأسعار، ثم تابع الحجز من مكان واحد.', 'Find a suitable trip, review seat and fare details, then continue your booking in one place.', 'ابحث عن رحلة', 'Search trips', '#public-search-form'),
            $services(
                [['icon' => 'bi-search', 'title' => 'بحث واضح', 'description' => 'حدد مدينتي الانطلاق والوصول وتاريخ سفرك.'], ['icon' => 'bi-grid-3x3-gap', 'title' => 'تفاصيل المقاعد', 'description' => 'راجع المقاعد المتاحة وبيانات الرحلة قبل المتابعة.'], ['icon' => 'bi-shield-check', 'title' => 'حجز موثوق', 'description' => 'أرسل بيانات الحجز وتابع حالته من حسابك.']],
                [['icon' => 'bi-search', 'title' => 'Simple search', 'description' => 'Choose your departure city, destination, and travel date.'], ['icon' => 'bi-grid-3x3-gap', 'title' => 'Seat details', 'description' => 'Review available seats and trip information before continuing.'], ['icon' => 'bi-shield-check', 'title' => 'Reliable booking', 'description' => 'Submit your booking and follow its status in your account.']]
            ),
        ],
    ],
    'about' => [
        'translations' => [
            'ar' => ['title' => 'من نحن', 'seo_title' => 'من نحن | منصة رحلة', 'seo_description' => 'تعرف على منصة رحلة وخدمات البحث عن رحلات النقل بين المدن.', 'seo_keywords' => 'من نحن, منصة رحلة, سفر', 'og_title' => 'عن منصة رحلة', 'og_description' => 'منصة رقمية للبحث عن الرحلات وإدارة طلبات الحجز.'],
            'en' => ['title' => 'About us', 'seo_title' => 'About Rihla', 'seo_description' => 'Learn about Rihla and its intercity trip search and booking services.', 'seo_keywords' => 'about, Rihla, travel', 'og_title' => 'About Rihla', 'og_description' => 'A digital platform for finding trips and managing booking requests.'],
        ],
        'sections' => [
            $hero('رحلتك تبدأ من بحث موثوق', 'A trusted place to start your trip', 'نجمع معلومات الرحلات المتاحة في واجهة واحدة تساعدك على المقارنة والمتابعة.', 'We bring available trip information together so you can compare options and continue with confidence.'),
            $section('text', 'رسالتنا', 'Our mission', $text('تسهل منصة رحلة على المسافرين العثور على الرحلات المنشورة، مراجعة المقاعد والأسعار، وإرسال طلب الحجز وفق بيانات التشغيل الفعلية. تبقى تفاصيل الرحلات والحجوزات مرتبطة بالنظام ومحدثة من مصادرها.'), $text('Rihla helps passengers find published trips, review seats and fares, and submit booking requests using real operating data. Trip and booking details remain connected to the system and their authoritative sources.')),
            $services(
                [['icon' => 'bi-signpost-2', 'title' => 'معلومات منظمة', 'description' => 'تفاصيل المسار والشركة والوقت في بطاقة سهلة القراءة.'], ['icon' => 'bi-ticket-perforated', 'title' => 'متابعة الحجز', 'description' => 'إدارة حجوزاتك وتذاكرك من حسابك.']],
                [['icon' => 'bi-signpost-2', 'title' => 'Organized information', 'description' => 'Route, company, and schedule details in a clear trip card.'], ['icon' => 'bi-ticket-perforated', 'title' => 'Booking follow-up', 'description' => 'Manage your bookings and tickets from your account.']]
            ),
        ],
    ],
    'contact' => [
        'translations' => [
            'ar' => ['title' => 'اتصل بنا', 'seo_title' => 'اتصل بفريق رحلة', 'seo_description' => 'تواصل مع فريق رحلة للاستفسارات والمساعدة بشأن الرحلات والحجوزات.', 'seo_keywords' => 'اتصل بنا, دعم, رحلة', 'og_title' => 'نحن هنا للمساعدة', 'og_description' => 'أرسل استفسارك إلى فريق دعم منصة رحلة.'],
            'en' => ['title' => 'Contact us', 'seo_title' => 'Contact Rihla support', 'seo_description' => 'Contact the Rihla team for help with trips and bookings.', 'seo_keywords' => 'contact, support, Rihla', 'og_title' => 'We are here to help', 'og_description' => 'Send your question to the Rihla support team.'],
        ],
        'sections' => [
            $hero('يسعدنا تواصلك', 'We are happy to hear from you', 'اختر قناة التواصل المناسبة أو أرسل رسالة إلى فريق الدعم.', 'Choose an available contact channel or send a message to our support team.'),
            $section('contact', 'قنوات التواصل', 'Contact channels', ['text' => 'تظهر هنا قنوات التواصل التي أضافها مدير المنصة.', 'show_channels' => '1', 'show_form' => '1'], ['text' => 'Contact channels configured by the platform administrator appear here.', 'show_channels' => '1', 'show_form' => '1']),
        ],
    ],
    'privacy' => [
        'translations' => [
            'ar' => ['title' => 'سياسة الخصوصية', 'seo_title' => 'سياسة الخصوصية | منصة رحلة', 'seo_description' => 'تعرف على كيفية استخدام بيانات الحساب والحجز في منصة رحلة.', 'seo_keywords' => 'الخصوصية, البيانات, الحجز', 'og_title' => 'خصوصيتك مهمة', 'og_description' => 'معلومات واضحة عن بيانات الحساب والحجز.'],
            'en' => ['title' => 'Privacy policy', 'seo_title' => 'Privacy policy | Rihla', 'seo_description' => 'Learn how account and booking information is used by Rihla.', 'seo_keywords' => 'privacy, data, booking', 'og_title' => 'Your privacy matters', 'og_description' => 'Clear information about account and booking data.'],
        ],
        'sections' => [
            $hero('خصوصيتك محل اهتمامنا', 'Your privacy matters', 'نستخدم المعلومات اللازمة لتشغيل الحسابات ومعالجة طلبات الحجز وتقديم الدعم.', 'We use the information needed to operate accounts, process booking requests, and provide support.'),
            $section('text', 'البيانات واستخدامها', 'Data and its use', $text("تُستخدم بيانات الحساب للتعريف بالمستخدم وإدارة تسجيل الدخول. وتُستخدم بيانات المسافرين التي تقدمها لإرسال طلب الحجز وإصدار التذكرة عند اعتمادها. لا تدخل بيانات الدفع بالبطاقات إلى نماذج الحجز في المنصة. يمكن طلب المساعدة عبر قنوات الاتصال المنشورة."), $text('Account information is used to identify users and manage sign-in. Passenger details are used to submit a booking request and issue a ticket when approved. Card payment details are not entered into the platform booking forms. You can request help through the published contact channels.')),
        ],
    ],
    'terms' => [
        'translations' => [
            'ar' => ['title' => 'الشروط والأحكام', 'seo_title' => 'الشروط والأحكام | منصة رحلة', 'seo_description' => 'راجع الشروط الأساسية لاستخدام البحث والحجز في منصة رحلة.', 'seo_keywords' => 'الشروط, الحجز, الاستخدام', 'og_title' => 'شروط استخدام منصة رحلة', 'og_description' => 'إرشادات استخدام خدمات البحث والحجز.'],
            'en' => ['title' => 'Terms and conditions', 'seo_title' => 'Terms and conditions | Rihla', 'seo_description' => 'Review the basic terms for using trip search and booking on Rihla.', 'seo_keywords' => 'terms, booking, use', 'og_title' => 'Rihla platform terms', 'og_description' => 'Guidance for using trip search and booking services.'],
        ],
        'sections' => [
            $hero('شروط استخدام واضحة', 'Clear terms of use', 'يرجى مراجعة هذه الإرشادات قبل إرسال طلب الحجز.', 'Please review these guidelines before submitting a booking request.'),
            $section('text', 'استخدام المنصة', 'Using the platform', $text('تُعرض الرحلات وفق البيانات المنشورة في النظام، وقد تتغير حالة المقاعد أو الأسعار قبل تأكيد الحجز. يتحمل المستخدم مسؤولية دقة بيانات المسافرين المدخلة. إرسال طلب الحجز لا يعني تأكيده؛ راجع حالة الطلب والتذكرة من حسابك واتبع تعليمات شركة النقل.'), $text('Trips are displayed from data published in the system; seat availability or fares may change before a booking is confirmed. Users are responsible for accurate passenger information. Submitting a booking request does not itself confirm the booking. Check your account for request and ticket status and follow the transport company instructions.')),
        ],
    ],
    'developers' => [
        'translations' => [
            'ar' => ['title' => 'مركز المطورين', 'seo_title' => 'توثيق API للمطورين | منصة رحلة', 'seo_description' => 'توثيق مسارات API والمصادقة والبحث والحجز الآمن في منصة رحلة.', 'seo_keywords' => 'API, مطورين, تكامل, رحلات', 'og_title' => 'مركز مطوري منصة رحلة', 'og_description' => 'دليل عملي للتكامل مع واجهات منصة رحلة.'],
            'en' => ['title' => 'Developer center', 'seo_title' => 'Developer API guide | Rihla', 'seo_description' => 'Rihla API route, authentication, search, and secure booking documentation.', 'seo_keywords' => 'API, developers, integration, trips', 'og_title' => 'Rihla developer center', 'og_description' => 'A practical guide to integrating with Rihla APIs.'],
        ],
        'sections' => [
            $hero('مركز المطورين وواجهة API', 'Developer center and API', 'دليل التكامل الفعلي للقراءة عن الرحلات وتنفيذ عمليات الحجز المصرح بها.', 'Practical integration documentation for reading trips and submitting authorized bookings.'),
            $html('مسارات API', 'API routes', $devEndpointsAr, $devEndpointsEn),
            $html('المصادقة', 'Authentication', $devAuthAr, $devAuthEn),
            $html('إنشاء الحجز', 'Create a booking', $devBookingAr, $devBookingEn),
            $html('الأمان والأخطاء', 'Security and errors', $devErrorsAr, $devErrorsEn),
        ],
    ],
    'api-docs' => [
        'translations' => [
            'ar' => ['title' => 'توثيق واجهة API', 'seo_title' => 'توثيق API | منصة رحلة', 'seo_description' => 'مرجع موجز لمسارات API العامة ومتطلبات المصادقة في منصة رحلة.', 'seo_keywords' => 'توثيق API, الواجهة البرمجية, تكامل', 'og_title' => 'مرجع واجهة API', 'og_description' => 'المسارات العامة وطرق المصادقة والتعامل مع الأخطاء.'],
            'en' => ['title' => 'API documentation', 'seo_title' => 'API documentation | Rihla', 'seo_description' => 'A concise reference for public API routes and authentication requirements.', 'seo_keywords' => 'API documentation, integration, endpoints', 'og_title' => 'API reference', 'og_description' => 'Public routes, authentication, and error handling.'],
        ],
        'sections' => [
            $hero('مرجع المطور السريع', 'Quick developer reference', 'استخدم مركز المطورين للحصول على شرح المصادقة وتدفق الحجز الكامل.', 'Use the developer center for authentication details and the complete booking flow.', 'مركز المطورين', 'Developer center', 'developers.php'),
            $html('مسارات القراءة العامة', 'Public read routes', $devEndpointsAr, $devEndpointsEn),
            $section('text', 'تنسيق الاستجابة', 'Response format', $text('تعيد الواجهة استجابة JSON تتضمن success وmessage وdata. تعامل مع رمز HTTP ومع قيمة success قبل استخدام البيانات، واعرض رسالة مناسبة عند تعذر الطلب.'), $text('The API returns JSON with success, message, and data. Check both the HTTP status and success value before using the response, and show a suitable message when a request fails.')),
        ],
    ],
    'faq' => [
        'translations' => [
            'ar' => ['title' => 'الأسئلة الشائعة', 'seo_title' => 'الأسئلة الشائعة | منصة رحلة', 'seo_description' => 'إجابات عن البحث عن الرحلات والمقاعد وطلبات الحجز في منصة رحلة.', 'seo_keywords' => 'الأسئلة الشائعة, حجز, رحلات', 'og_title' => 'كيف يمكننا مساعدتك؟', 'og_description' => 'إجابات سريعة حول استخدام منصة رحلة.'],
            'en' => ['title' => 'Frequently asked questions', 'seo_title' => 'Frequently asked questions | Rihla', 'seo_description' => 'Answers about trip search, seats, and booking requests on Rihla.', 'seo_keywords' => 'FAQ, booking, trips', 'og_title' => 'How can we help?', 'og_description' => 'Quick answers about using Rihla.'],
        ],
        'sections' => [
            $hero('إجابات تساعدك على السفر', 'Answers to help you travel', 'راجع أكثر الأسئلة شيوعاً حول البحث والحجز.', 'Find answers to common questions about searching and booking.'),
            $section('faq', 'أسئلة وأجوبة', 'Questions and answers', ['items' => [
                ['question' => 'كيف أبحث عن رحلة؟', 'answer' => 'اختر مدينة الانطلاق والوصول وتاريخ السفر، ثم اضغط بحث لمراجعة النتائج المتاحة.'],
                ['question' => 'هل إرسال الطلب يؤكد الحجز؟', 'answer' => 'لا، تابع حالة الطلب من حسابك حتى يظهر تأكيد الحجز أو التذكرة.'],
                ['question' => 'كيف أرى المقاعد المتاحة؟', 'answer' => 'افتح الرحلة المناسبة وانتقل إلى اختيار المقاعد لعرض الحالة الحالية.'],
            ]], ['items' => [
                ['question' => 'How do I search for a trip?', 'answer' => 'Choose your departure city, destination, and travel date, then search to review available results.'],
                ['question' => 'Does submitting a request confirm a booking?', 'answer' => 'No. Follow the request in your account until a booking confirmation or ticket is issued.'],
                ['question' => 'How can I see available seats?', 'answer' => 'Open a trip and continue to seat selection to view current availability.'],
            ]]),
        ],
    ],
    'services' => [
        'translations' => [
            'ar' => ['title' => 'خدمات المنصة', 'seo_title' => 'خدمات منصة رحلة', 'seo_description' => 'اكتشف أدوات البحث عن الرحلات ومراجعة المقاعد ومتابعة الحجوزات.', 'seo_keywords' => 'خدمات, بحث الرحلات, المقاعد, الحجوزات', 'og_title' => 'خدمات تساعدك في كل رحلة', 'og_description' => 'ابحث وقارن وتابع رحلتك من منصة واحدة.'],
            'en' => ['title' => 'Platform services', 'seo_title' => 'Rihla platform services', 'seo_description' => 'Explore trip search, seat review, and booking follow-up tools.', 'seo_keywords' => 'services, trip search, seats, bookings', 'og_title' => 'Services for every journey', 'og_description' => 'Search, compare, and follow your trip in one place.'],
        ],
        'sections' => [
            $hero('أدوات عملية لرحلتك القادمة', 'Helpful tools for your next trip', 'كل ما تحتاجه للانتقال من البحث إلى متابعة الحجز.', 'Everything you need from search through booking follow-up.'),
            $services(
                [['icon' => 'bi-search', 'title' => 'البحث عن الرحلات', 'description' => 'صفّ النتائج حسب المسار وتاريخ السفر ونوع الباص.'], ['icon' => 'bi-bus-front', 'title' => 'معلومات الرحلة', 'description' => 'راجع بيانات الشركة والوقت والسعر قبل الاختيار.'], ['icon' => 'bi-person-check', 'title' => 'إدارة الحجوزات', 'description' => 'تابع حالة الطلب والتذاكر من حسابك.']],
                [['icon' => 'bi-search', 'title' => 'Trip search', 'description' => 'Find options by route, travel date, and bus type.'], ['icon' => 'bi-bus-front', 'title' => 'Trip information', 'description' => 'Review company, schedule, and fare details before choosing.'], ['icon' => 'bi-person-check', 'title' => 'Booking management', 'description' => 'Follow request status and tickets in your account.']]
            ),
        ],
    ],
];

$available = [];
foreach ($cms->getLanguages() as $language) {
    $available[(string) $language['code']] = true;
}
$seeded = [];
$skipped = [];
foreach ($pages as $slug => $definition) {
    if (!isset($available['ar'], $available['en'])) {
        throw new RuntimeException('The demo seed requires active Arabic and English languages.');
    }
    $page = $cms->getPageBySlug($slug);
    if (!$page) {
        $skipped[] = $slug . ' (missing page record)';
        continue;
    }
    if (!empty($page['section_count']) || $cms->getPageSections((int) $page['id'])) {
        $skipped[] = $slug . ' (already has content)';
        continue;
    }
    $translations = $definition['translations'];
    foreach (array_keys($available) as $code) {
        $translations[$code] ??= $translations['en'];
    }
    $cms->updatePage($actor, (int) $page['id'], [
        'slug' => $slug,
        'status' => (string) $page['status'],
        'is_home' => (int) $page['is_home'],
        'show_in_header' => (int) $page['show_in_header'],
        'show_in_footer' => (int) $page['show_in_footer'],
        'allow_search' => 1,
        'translations' => $translations,
        'title_ar' => (string) $translations['ar']['title'],
        'title_en' => (string) $translations['en']['title'],
        'og_image' => $page['og_image'] ?? null,
        'canonical_url' => $page['canonical_url'] ?? null,
        'robots' => $page['robots'] ?? 'index,follow',
    ]);
    $cms->syncSections($actor, (int) $page['id'], $definition['sections']);
    $seeded[] = $slug;
}

echo 'Seeded pages: ' . implode(', ', $seeded) . PHP_EOL;
if ($skipped) {
    echo 'Skipped pages: ' . implode(', ', $skipped) . PHP_EOL;
}

// Seed the default site navigation into cms_menus (only when the table is empty).
$cmsMenus = new CmsMenuService($database);
$menuCount = (int) $database->pdo()->query('SELECT COUNT(*) FROM cms_menus')->fetchColumn();
if ($menuCount === 0) {
    $menuPlan = [
        'header' => [
            ['title' => 'من نحن', 'slug' => 'about', 'icon' => 'bi-info-circle'],
            ['title' => 'اتصل بنا', 'slug' => 'contact', 'icon' => 'bi-headset'],
            ['title' => 'السياسة والخصوصية', 'slug' => 'privacy', 'icon' => 'bi-shield-check'],
            ['title' => 'مركز المطورين / API', 'slug' => 'developers', 'icon' => 'bi-code-slash'],
        ],
        'footer' => [
            ['title' => 'الرئيسية', 'slug' => 'home'],
            ['title' => 'من نحن', 'slug' => 'about'],
            ['title' => 'اتصل بنا', 'slug' => 'contact'],
            ['title' => 'السياسة والخصوصية', 'slug' => 'privacy'],
            ['title' => 'مركز المطورين / API', 'slug' => 'developers'],
            ['title' => 'البحث عن رحلة', 'url' => 'customer.php'],
        ],
        'services' => [
            ['title' => 'خدمات المنصة', 'slug' => 'services', 'icon' => 'bi-grid-3x3-gap'],
            ['title' => 'الأسئلة الشائعة', 'slug' => 'faq', 'icon' => 'bi-question-circle'],
            ['title' => 'توثيق واجهة API', 'slug' => 'api-docs', 'icon' => 'bi-code-slash'],
        ],
        'contact' => [
            ['title' => 'اتصل بنا', 'slug' => 'contact', 'icon' => 'bi-headset'],
        ],
        'quick' => [
            ['title' => 'الرئيسية', 'slug' => 'home', 'icon' => 'bi-house-door'],
            ['title' => 'حجوزاتي', 'url' => 'customer.php', 'icon' => 'bi-ticket-perforated'],
        ],
    ];
    $menuSeeded = 0;
    foreach ($menuPlan as $location => $rows) {
        $sort = 0;
        foreach ($rows as $row) {
            $payload = ['title_ar' => $row['title'], 'location' => $location, 'sort_order' => ++$sort, 'is_active' => 1, 'target' => '_self'];
            if (!empty($row['icon'])) {
                $payload['icon'] = $row['icon'];
            }
            if (isset($row['slug'])) {
                $page = $cms->getPageBySlug((string) $row['slug']);
                if ($page) {
                    $payload['page_id'] = (int) $page['id'];
                } else {
                    $payload['url'] = $row['slug'] . '.php';
                }
            } else {
                $payload['url'] = (string) ($row['url'] ?? '');
            }
            try {
                $cmsMenus->create($actor, $payload);
                $menuSeeded++;
            } catch (\Throwable $e) {
                echo 'Menu skipped: ' . $row['title'] . ' (' . $e->getMessage() . ')' . PHP_EOL;
            }
        }
    }
    echo 'Seeded menus: ' . $menuSeeded . PHP_EOL;
} else {
    echo 'Menus already present, skipped.' . PHP_EOL;
}
