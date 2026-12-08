<?php
declare(strict_types=1);

return [
    'app_name' => 'منصة حجوزات الباصات',
    'app_url' => 'http://localhost/rihla',
    'environment' => 'production',
    'timezone' => 'Asia/Aden',
    'session_name' => 'rihla_session',
    // Generate a unique 32-byte base64 key per installation; never commit the real key.
    'security' => [
        'encryption_key' => 'ضع_مفتاح_تشفير_32_بايت_بصيغة_base64_هنا',
    ],
    // مفتاح مستقل لتوافق تشفير أسرار مزودي OTP القديمة؛ لا تضع كلمة مرور Gmail هنا.
    'otp_encryption_key' => 'ولّد_مفتاحًا_عشوائيًا_طويلًا_خاصًا_بكل_تثبيت',
    'booking_hold_minutes' => 30,
    'database' => [
        'host' => '127.0.0.1',
        'port' => 3307,
        'name' => 'rihla',
        'username' => 'root',
        'password' => '738155',
        'charset' => 'utf8mb4',
    ],
];
