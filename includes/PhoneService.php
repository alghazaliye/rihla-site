<?php
declare(strict_types=1);

namespace App\Includes;

/**
 * خدمة مركزية موحّدة لأرقام الهواتف بصيغة E.164.
 *
 * الهدف: مصدر واحد للحقيقة يُستخدم في التسجيل والدخول وOTP واستعادة كلمة المرور
 * وتعديل الملف الشخصي وواجهات الموقع/التطبيق، بدل تكرار منطق التطبيع في كل مسار.
 *
 * - التخزين والمقارنة دائماً بصيغة E.164 (مثل `+967777000000`).
 * - تُقبل المدخلات المحلية (بصفر بادئ أو بدونه) والمفاتيح الدولية و`00` كبادئة دولية.
 * - تحقّق من خطة الترقيم الوطنية للدول المدعومة، مع قبول الدول غير المدرجة إذا كان
 *   الطول الإجمالي صالحاً (تفادي رفض أرقام مشروعة من دول خارج الكتالوج).
 */
final class PhoneService
{
    /** الدولة الافتراضية عند غياب مفتاح دولي (اليمن). */
    public const DEFAULT_COUNTRY = '+967';

    /**
     * كتالوج الدول المدعومة.
     * المفتاح = رمز الاتصال الدولي، والقيمة تشمل تعبيراً نمطياً للرقم الوطني
     * (بعد رمز الدولة وقبل أي صفر بادئ) لضبط التحقق ومنع دمج رمز خاطئ.
     *
     * @var array<string, array{iso:string,name_ar:string,name_en:string,flag:string,national:string,example:string}>
     */
    private const COUNTRIES = [
        '+967' => ['iso' => 'YE', 'name_ar' => 'اليمن', 'name_en' => 'Yemen', 'flag' => '🇾🇪', 'national' => '7[0-9]{8}', 'example' => '777000000'],
        '+966' => ['iso' => 'SA', 'name_ar' => 'السعودية', 'name_en' => 'Saudi Arabia', 'flag' => '🇸🇦', 'national' => '(5|1)[0-9]{8}', 'example' => '512345678'],
        '+971' => ['iso' => 'AE', 'name_ar' => 'الإمارات', 'name_en' => 'United Arab Emirates', 'flag' => '🇦🇪', 'national' => '[2-9][0-9]{7,8}', 'example' => '501234567'],
        '+973' => ['iso' => 'BH', 'name_ar' => 'البحرين', 'name_en' => 'Bahrain', 'flag' => '🇧🇭', 'national' => '[3-6][0-9]{7}', 'example' => '36001234'],
        '+968' => ['iso' => 'OM', 'name_ar' => 'عُمان', 'name_en' => 'Oman', 'flag' => '🇴🇲', 'national' => '[2-9][0-9]{7}', 'example' => '91234567'],
        '+965' => ['iso' => 'KW', 'name_ar' => 'الكويت', 'name_en' => 'Kuwait', 'flag' => '🇰🇼', 'national' => '[569][0-9]{7}', 'example' => '50012345'],
        '+974' => ['iso' => 'QA', 'name_ar' => 'قطر', 'name_en' => 'Qatar', 'flag' => '🇶🇦', 'national' => '[3-7][0-9]{7}', 'example' => '33123456'],
        '+962' => ['iso' => 'JO', 'name_ar' => 'الأردن', 'name_en' => 'Jordan', 'flag' => '🇯🇴', 'national' => '[2-9][0-9]{6,7}', 'example' => '790123456'],
        '+961' => ['iso' => 'LB', 'name_ar' => 'لبنان', 'name_en' => 'Lebanon', 'flag' => '🇱🇧', 'national' => '[3-9][0-9]{6,7}', 'example' => '3123456'],
        '+963' => ['iso' => 'SY', 'name_ar' => 'سوريا', 'name_en' => 'Syria', 'flag' => '🇸🇾', 'national' => '[1-9][0-9]{6,8}', 'example' => '944123456'],
        '+964' => ['iso' => 'IQ', 'name_ar' => 'العراق', 'name_en' => 'Iraq', 'flag' => '🇮🇶', 'national' => '[1-9][0-9]{8,9}', 'example' => '7901234567'],
        '+20'  => ['iso' => 'EG', 'name_ar' => 'مصر', 'name_en' => 'Egypt', 'flag' => '🇪🇬', 'national' => '[1-2][0-9]{7,9}', 'example' => '1001234567'],
        '+212' => ['iso' => 'MA', 'name_ar' => 'المغرب', 'name_en' => 'Morocco', 'flag' => '🇲🇦', 'national' => '[5-9][0-9]{8}', 'example' => '612345678'],
        '+213' => ['iso' => 'DZ', 'name_ar' => 'الجزائر', 'name_en' => 'Algeria', 'flag' => '🇩🇿', 'national' => '[5-9][0-9]{8}', 'example' => '551234567'],
        '+216' => ['iso' => 'TN', 'name_ar' => 'تونس', 'name_en' => 'Tunisia', 'flag' => '🇹🇳', 'national' => '[2-9][0-9]{7}', 'example' => '20123456'],
        '+218' => ['iso' => 'LY', 'name_ar' => 'ليبيا', 'name_en' => 'Libya', 'flag' => '🇱🇾', 'national' => '[1-9][0-9]{8}', 'example' => '912345678'],
        '+249' => ['iso' => 'SD', 'name_ar' => 'السودان', 'name_en' => 'Sudan', 'flag' => '🇸🇩', 'national' => '[1-9][0-9]{8}', 'example' => '912345678'],
        '+90'  => ['iso' => 'TR', 'name_ar' => 'تركيا', 'name_en' => 'Turkey', 'flag' => '🇹🇷', 'national' => '5[0-9]{9}', 'example' => '5123456789'],
        '+996' => ['iso' => 'KG', 'name_ar' => 'قيرغيزستان', 'name_en' => 'Kyrgyzstan', 'flag' => '🇰🇬', 'national' => '[2-9][0-9]{8}', 'example' => '555123456'],
        '+91'  => ['iso' => 'IN', 'name_ar' => 'الهند', 'name_en' => 'India', 'flag' => '🇮🇳', 'national' => '[6-9][0-9]{9}', 'example' => '9876543210'],
        '+92'  => ['iso' => 'PK', 'name_ar' => 'باكستان', 'name_en' => 'Pakistan', 'flag' => '🇵🇰', 'national' => '[1-9][0-9]{9}', 'example' => '3001234567'],
        '+880' => ['iso' => 'BD', 'name_ar' => 'بنغلاديش', 'name_en' => 'Bangladesh', 'flag' => '🇧🇩', 'national' => '1[3-9][0-9]{8}', 'example' => '1712345678'],
        '+62'  => ['iso' => 'ID', 'name_ar' => 'إندونيسيا', 'name_en' => 'Indonesia', 'flag' => '🇮🇩', 'national' => '8[0-9]{8,11}', 'example' => '81234567890'],
        '+63'  => ['iso' => 'PH', 'name_ar' => 'الفلبين', 'name_en' => 'Philippines', 'flag' => '🇵🇭', 'national' => '9[0-9]{9}', 'example' => '9171234567'],
        '+60'  => ['iso' => 'MY', 'name_ar' => 'ماليزيا', 'name_en' => 'Malaysia', 'flag' => '🇲🇾', 'national' => '1[0-9]{8,9}', 'example' => '123456789'],
        '+251' => ['iso' => 'ET', 'name_ar' => 'إثيوبيا', 'name_en' => 'Ethiopia', 'flag' => '🇪🇹', 'national' => '9[0-9]{8}', 'example' => '912345678'],
        '+255' => ['iso' => 'TZ', 'name_ar' => 'تنزانيا', 'name_en' => 'Tanzania', 'flag' => '🇹🇿', 'national' => '[6-9][0-9]{8}', 'example' => '712345678'],
    ];

    /** رموز الاتصال مرتبة تنازلياً بالطول لضمان أطول تطابق عند تحليل المدخل. */
    private array $dialCodesByLength;

    public function __construct()
    {
        $codes = array_keys(self::COUNTRIES);
        usort($codes, static fn (string $a, string $b): int => strlen($b) <=> strlen($a));
        $this->dialCodesByLength = $codes;
    }

    /**
     * قائمة الدول الجاهزة للواجهة (الموقع والتطبيق) — لبناء قائمة اختيار موحّدة.
     *
     * @return list<array{code:string,iso:string,name_ar:string,name_en:string,flag:string,example:string}>
     */
    public function countries(): array
    {
        $items = [];
        foreach (self::COUNTRIES as $code => $meta) {
            $items[] = [
                'code' => $code,
                'iso' => $meta['iso'],
                'name_ar' => $meta['name_ar'],
                'name_en' => $meta['name_en'],
                'flag' => $meta['flag'],
                'example' => $meta['example'],
            ];
        }
        return $items;
    }

    /** @return array{iso:string,name_ar:string,name_en:string,flag:string,national:string,example:string}|null */
    public function country(string $dialCode): ?array
    {
        return self::COUNTRIES[$dialCode] ?? null;
    }

    /**
     * تحويل أي مدخل إلى صيغة E.164 مع التحقق من خطة الترقيم.
     *
     * @return array{ok:bool,e164:?string,dial:?string,iso:?string,national:?string,reason:?string}
     */
    public function toE164(string $input, ?string $defaultCountryCode = self::DEFAULT_COUNTRY): array
    {
        $raw = trim($input);
        if ($raw === '') {
            return $this->fail('empty');
        }

        $normalized = $this->latinDigits($raw);
        $hasPlus = str_starts_with($normalized, '+') || str_starts_with($normalized, '00');
        $digits = preg_replace('/[^0-9]/', '', $normalized) ?? '';
        if (str_starts_with($normalized, '00')) {
            $digits = substr($digits, 2);
        }
        if ($digits === '') {
            return $this->fail('empty');
        }

        $dial = null;
        $national = null;

        if ($hasPlus) {
            $split = $this->splitDialCode($digits);
            if ($split === null) {
                // رمز دولة غير معروف: نقبله إن كان الطول الإجمالي صالحاً.
                if (strlen($digits) < 8 || strlen($digits) > 15 || $digits[0] === '0') {
                    return $this->fail('invalid_length');
                }
                return ['ok' => true, 'e164' => '+' . $digits, 'dial' => null, 'iso' => null, 'national' => $digits, 'reason' => null];
            }
            $dial = $split['dial'];
            $national = $split['national'];
        } else {
            // رقم محلي: نزيل صفراً بادئاً واحداً ثم نطبّق الدولة الافتراضية.
            $local = ltrim($digits, '0');
            $local = $local === '' ? '0' : $local;
            $default = $this->resolveDefault($defaultCountryCode);
            if ($default === null) {
                return $this->fail('missing_country');
            }
            $dial = $default;
            $national = $local;
        }

        // إزالة الصفر البادئ المتبقّي بعد رمز الدولة (خطأ شائع في الإدخال اليدوي).
        $national = ltrim($national, '0');
        if ($national === '') {
            return $this->fail('empty');
        }

        $e164 = $dial . $national;
        $total = strlen(substr($e164, 1));
        if ($total < 8 || $total > 15) {
            return $this->fail('invalid_length');
        }

        $meta = self::COUNTRIES[$dial] ?? null;
        if ($meta !== null && preg_match('/^' . $meta['national'] . '$/', $national) !== 1) {
            return ['ok' => false, 'e164' => $e164, 'dial' => $dial, 'iso' => $meta['iso'], 'national' => $national, 'reason' => 'invalid_national'];
        }

        return ['ok' => true, 'e164' => $e164, 'dial' => $dial, 'iso' => $meta['iso'] ?? null, 'national' => $national, 'reason' => null];
    }

    /** إرجاع الرقم بصيغة E.164 أو null عند التعذّر (توافق مع الاستدعاءات القديمة). */
    public function normalize(string $input, ?string $defaultCountryCode = self::DEFAULT_COUNTRY): ?string
    {
        $result = $this->toE164($input, $defaultCountryCode);
        return $result['ok'] ? $result['e164'] : null;
    }

    public function isValid(string $e164): bool
    {
        return $this->toE164($e164, null)['ok'];
    }

    /** إخفاء الرقم مع إظهار آخر ثلاث خانات — يُستخدم في السجلات والرسائل. */
    public function mask(string $e164): string
    {
        $digits = preg_replace('/[^0-9]/', '', $e164) ?? '';
        if (strlen($digits) <= 4) {
            return $e164;
        }
        return '+' . str_repeat('•', max(0, strlen($digits) - 3)) . substr($digits, -3);
    }

    /** @return array{ok:false,e164:null,dial:null,iso:null,national:null,reason:string} */
    private function fail(string $reason): array
    {
        return ['ok' => false, 'e164' => null, 'dial' => null, 'iso' => null, 'national' => null, 'reason' => $reason];
    }

    private function latinDigits(string $value): string
    {
        return strtr($value, [
            '٠' => '0', '١' => '1', '٢' => '2', '٣' => '3', '٤' => '4',
            '٥' => '5', '٦' => '6', '٧' => '7', '٨' => '8', '٩' => '9',
            '۰' => '0', '۱' => '1', '۲' => '2', '۳' => '3', '۴' => '4',
            '۵' => '5', '۶' => '6', '۷' => '7', '۸' => '8', '۹' => '9',
        ]);
    }

    /** @return array{dial:string,national:string}|null */
    private function splitDialCode(string $digits): ?array
    {
        foreach ($this->dialCodesByLength as $code) {
            $bare = substr($code, 1);
            if (str_starts_with($digits, $bare)) {
                return ['dial' => $code, 'national' => substr($digits, strlen($bare))];
            }
        }
        return null;
    }

    /** مطابقة رمز الدولة الافتراضي إن كان صالحاً ومدرجاً. */
    private function resolveDefault(?string $defaultCountryCode): ?string
    {
        if ($defaultCountryCode === null || $defaultCountryCode === '') {
            return null;
        }
        $code = str_starts_with($defaultCountryCode, '+') ? $defaultCountryCode : '+' . ltrim($defaultCountryCode, '0');
        return isset(self::COUNTRIES[$code]) ? $code : null;
    }
}
