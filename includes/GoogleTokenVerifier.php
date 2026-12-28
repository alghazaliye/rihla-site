<?php
declare(strict_types=1);

namespace App\Includes;

use RuntimeException;

/**
 * التحقق من رمز تعريف Google (ID Token) على الخادم دون أي مكتبة خارجية.
 *
 * يتحقق من:
 *  - التوقيع RS256 عبر المفاتيح العامة المنشورة من Google (JWKS) مع تخزين مؤقت.
 *  - المُصدِر `iss` (accounts.google.com أو https://accounts.google.com).
 *  - الجمهور `aud` ضمن قائمة معرّفات العملاء المسموحة.
 *  - الصلاحية الزمنية `exp` و`iat`/`nbf`.
 *  - `sub` موجود وغير فارغ، والبريد موثّق عند طلبه.
 *
 * مطابق لمتطلبات OAuth 2.0 / OpenID Connect: لا يُعتمد أي توقيع دون التحقق منه.
 */
final class GoogleTokenVerifier
{
    /** المُصدِرات المقبولة لرموز Google. */
    private const ISSUERS = ['accounts.google.com', 'https://accounts.google.com'];

    /** عنوان مفاتيح Google العامة. */
    private const CERTS_URL = 'https://www.googleapis.com/oauth2/v3/certs';

    /** مدة صلاحية المفاتيح المخزّنة مؤقتًا (6 ساعات). */
    private const CACHE_TTL = 21600;

    /** أقصى انزياح مسموح لساعة الجهاز (ثانية). */
    private const CLOCK_SKEW = 120;

    /** @var callable|null دالة اختيارية لجلب JWKS (تُستخدم في الاختبارات). */
    private $fetcher;

    /** مسار ملف التخزين المؤقت الافتراضي. */
    private string $cacheFile;

    public function __construct(?callable $fetcher = null, ?string $cacheFile = null)
    {
        $this->fetcher = $fetcher;
        $this->cacheFile = $cacheFile ?? (sys_get_temp_dir() . DIRECTORY_SEPARATOR . 'rihla_google_jwks.json');
    }

    /**
     * التحقق الكامل من رمز التعريف وإرجاع المطالبات (claims).
     *
     * @param list<string> $audiences معرّفات العملاء المسموحة (Web/Android/iOS).
     * @return array<string,mixed>
     * @throws RuntimeException عند فشل أي تحقق.
     */
    public function verify(string $idToken, array $audiences, bool $requireEmailVerified = true): array
    {
        $audiences = array_values(array_filter(array_map('trim', $audiences), static fn(string $v): bool => $v !== ''));
        if ($audiences === []) {
            throw new RuntimeException('لا يوجد معرّف عميل Google مُعدّ للتحقق من الرمز.');
        }

        [$header, $claims, $signingInput, $signature] = $this->parse($idToken);

        $alg = (string) ($header['alg'] ?? '');
        if ($alg !== 'RS256') {
            throw new RuntimeException('خوارزمية توقيع رمز Google غير مدعومة.');
        }
        $kid = (string) ($header['kid'] ?? '');

        $jwk = $this->resolveKey($kid);
        if ($jwk === null) {
            // قد تكون المفاتيح المخزّنة قديمة؛ أعد الجلب مرة واحدة ثم حاول مجددًا.
            $jwk = $this->resolveKey($kid, true);
        }
        if ($jwk === null) {
            throw new RuntimeException('تعذّر العثور على مفتاح التوقيع المطابق لرمز Google.');
        }

        $pem = $this->jwkToPem($jwk);
        if ($pem === null) {
            throw new RuntimeException('تعذّر بناء المفتاح العام للتحقق من رمز Google.');
        }

        $result = openssl_verify($signingInput, $signature, $pem, OPENSSL_ALGO_SHA256);
        if ($result !== 1) {
            throw new RuntimeException('توقيع رمز Google غير صالح.');
        }

        $now = time();
        $issuer = (string) ($claims['iss'] ?? '');
        if (!in_array($issuer, self::ISSUERS, true)) {
            throw new RuntimeException('مُصدِر رمز Google غير موثوق.');
        }

        $aud = $claims['aud'] ?? '';
        $audList = is_array($aud) ? array_map('strval', $aud) : [(string) $aud];
        if (array_intersect($audiences, $audList) === []) {
            throw new RuntimeException('رمز Google غير موجّه لهذا التطبيق (aud غير مطابق).');
        }

        $exp = (int) ($claims['exp'] ?? 0);
        if ($exp <= 0 || $exp + self::CLOCK_SKEW < $now) {
            throw new RuntimeException('انتهت صلاحية رمز Google.');
        }
        $iat = (int) ($claims['iat'] ?? 0);
        if ($iat > 0 && $iat - self::CLOCK_SKEW > $now) {
            throw new RuntimeException('وقت إصدار رمز Google غير صالح.');
        }
        $nbf = (int) ($claims['nbf'] ?? 0);
        if ($nbf > 0 && $nbf - self::CLOCK_SKEW > $now) {
            throw new RuntimeException('رمز Google غير فعّال بعد.');
        }

        $sub = trim((string) ($claims['sub'] ?? ''));
        if ($sub === '') {
            throw new RuntimeException('رمز Google لا يحتوي معرّف المستخدم الثابت (sub).');
        }

        if ($requireEmailVerified) {
            $verified = $claims['email_verified'] ?? false;
            $verified = $verified === true || $verified === 'true' || $verified === 1 || $verified === '1';
            if (!$verified) {
                throw new RuntimeException('البريد الإلكتروني لحساب Google غير موثّق.');
            }
        }

        return $claims;
    }

    /**
     * اختبار وصول فعلي إلى خدمة مفاتيح Google العامة (لأغراض زر «اختبار الاتصال»).
     *
     * @throws RuntimeException عند تعذّر الجلب.
     */
    public function probe(): void
    {
        $this->jwks(true);
    }

    /** هل معرّف العميل الحالي مُدرج كمعرّف عميل Google مصرّح به (لأغراض الإكمال والتشخيص). */
    public function matchesClientId(string $token, string $clientId): bool
    {
        try {
            $claims = $this->decodeClaimsWithoutVerify($token);
        } catch (RuntimeException) {
            return false;
        }
        $aud = $claims['aud'] ?? '';
        $audList = is_array($aud) ? array_map('strval', $aud) : [(string) $aud];
        return in_array($clientId, $audList, true);
    }

    /**
     * فكّ الرمز دون التحقق من التوقيع (يُستخدم فقط للتشخيص والاختبار، لا للتصديق).
     *
     * @return array<string,mixed>
     */
    public function decodeClaimsWithoutVerify(string $token): array
    {
        [, $claims] = $this->parse($token);
        return $claims;
    }

    /**
     * @return array{0:array<string,mixed>,1:array<string,mixed>,2:string,3:string}
     */
    private function parse(string $idToken): array
    {
        $parts = explode('.', trim($idToken));
        if (count($parts) !== 3) {
            throw new RuntimeException('صيغة رمز Google غير صحيحة.');
        }
        [$h, $p, $s] = $parts;
        $header = json_decode($this->base64UrlDecode($h), true);
        $claims = json_decode($this->base64UrlDecode($p), true);
        if (!is_array($header) || !is_array($claims)) {
            throw new RuntimeException('تعذّر قراءة محتوى رمز Google.');
        }
        $signature = $this->base64UrlDecode($s);
        if ($signature === '') {
            throw new RuntimeException('رمز Google بلا توقيع.');
        }
        return [$header, $claims, $h . '.' . $p, $signature];
    }

    /** @return array<string,mixed>|null */
    private function resolveKey(string $kid, bool $forceRefresh = false): ?array
    {
        $jwks = $this->jwks($forceRefresh);
        $keys = is_array($jwks['keys'] ?? null) ? $jwks['keys'] : [];
        $fallback = null;
        foreach ($keys as $key) {
            if (!is_array($key) || ($key['kty'] ?? '') !== 'RSA') {
                continue;
            }
            if ($kid !== '' && (string) ($key['kid'] ?? '') === $kid) {
                return $key;
            }
            $fallback ??= $key;
        }
        // عند غياب kid (نادر) أو عدم التطابق، اقبل المفتاح الوحيد المتاح.
        return count($keys) === 1 ? $fallback : null;
    }

    /** @return array<string,mixed> */
    private function jwks(bool $forceRefresh = false): array
    {
        if (!$forceRefresh) {
            $cached = $this->readCache(false);
            if ($cached !== null) {
                return $cached;
            }
        }

        try {
            $body = $this->fetch(self::CERTS_URL);
            $data = json_decode($body, true);
            if (!is_array($data) || !isset($data['keys']) || !is_array($data['keys'])) {
                throw new RuntimeException('استجابة مفاتيح Google غير صالحة.');
            }
            $this->writeCache($data);
            return $data;
        } catch (\Throwable $exception) {
            // عند تعذّر الجلب، اسمح باستخدام نسخة قديمة مخزّنة (Rotate نادر).
            $stale = $this->readCache(true);
            if ($stale !== null) {
                return $stale;
            }
            throw new RuntimeException('تعذّر جلب مفاتيح التحقق من Google: ' . $exception->getMessage());
        }
    }

    private function fetch(string $url): string
    {
        if ($this->fetcher !== null) {
            $result = ($this->fetcher)($url);
            if (!is_string($result) || $result === '') {
                throw new RuntimeException('فشل جلب البيانات من الخدمة الخارجية.');
            }
            return $result;
        }

        if (function_exists('curl_init')) {
            $curl = curl_init($url);
            curl_setopt_array($curl, [
                CURLOPT_RETURNTRANSFER => true,
                CURLOPT_TIMEOUT => 10,
                CURLOPT_CONNECTTIMEOUT => 5,
                CURLOPT_FOLLOWLOCATION => false,
                CURLOPT_SSL_VERIFYPEER => true,
                CURLOPT_SSL_VERIFYHOST => 2,
                CURLOPT_USERAGENT => 'RihlaGoogleAuth/1.0',
            ]);
            $body = curl_exec($curl);
            $status = (int) curl_getinfo($curl, CURLINFO_RESPONSE_CODE);
            $error = curl_error($curl);
            curl_close($curl);
            if (!is_string($body) || $status !== 200) {
                throw new RuntimeException($error !== '' ? $error : ('رمز حالة غير متوقع: ' . $status));
            }
            return $body;
        }

        $context = stream_context_create(['http' => ['timeout' => 10, 'method' => 'GET'], 'ssl' => ['verify_peer' => true, 'verify_peer_name' => true]]);
        $body = @file_get_contents($url, false, $context);
        if (!is_string($body) || $body === '') {
            throw new RuntimeException('تعذّر الاتصال بخدمة Google (لا يوجد cURL ولا allow_url_fopen).');
        }
        return $body;
    }

    /** @return array<string,mixed>|null */
    private function readCache(bool $allowStale): ?array
    {
        if (!is_file($this->cacheFile)) {
            return null;
        }
        if (!$allowStale && (time() - (int) @filemtime($this->cacheFile)) > self::CACHE_TTL) {
            return null;
        }
        $raw = @file_get_contents($this->cacheFile);
        if (!is_string($raw) || $raw === '') {
            return null;
        }
        $data = json_decode($raw, true);
        return is_array($data) && isset($data['keys']) ? $data : null;
    }

    /** @param array<string,mixed> $data */
    private function writeCache(array $data): void
    {
        @file_put_contents($this->cacheFile, json_encode($data), LOCK_EX);
    }

    /** @param array<string,mixed> $jwk */
    private function jwkToPem(array $jwk): ?string
    {
        $n = (string) ($jwk['n'] ?? '');
        $e = (string) ($jwk['e'] ?? '');
        if ($n === '' || $e === '') {
            return null;
        }
        $modulus = $this->base64UrlDecode($n);
        $exponent = $this->base64UrlDecode($e);
        if ($modulus === '' || $exponent === '') {
            return null;
        }

        $rsaPublicKey = $this->derSequence($this->derInteger($modulus), $this->derInteger($exponent));
        $algorithm = $this->derSequence($this->derOid('1.2.840.113549.1.1.1'), "\x05\x00");
        $subjectPublicKeyInfo = $this->derSequence($algorithm, $this->derBitString($rsaPublicKey));

        $pem = "-----BEGIN PUBLIC KEY-----\n" . chunk_split(base64_encode($subjectPublicKeyInfo), 64, "\n") . "-----END PUBLIC KEY-----\n";
        return openssl_pkey_get_public($pem) !== false ? $pem : null;
    }

    private function derInteger(string $value): string
    {
        if ($value === '') {
            $value = "\x00";
        }
        if ((ord($value[0]) & 0x80) !== 0) {
            $value = "\x00" . $value;
        }
        return "\x02" . $this->derLength(strlen($value)) . $value;
    }

    private function derSequence(string ...$parts): string
    {
        $body = implode('', $parts);
        return "\x30" . $this->derLength(strlen($body)) . $body;
    }

    private function derBitString(string $value): string
    {
        return "\x03" . $this->derLength(strlen($value) + 1) . "\x00" . $value;
    }

    private function derOid(string $oid): string
    {
        $parts = array_map('intval', explode('.', $oid));
        $body = chr($parts[0] * 40 + $parts[1]);
        for ($i = 2, $count = count($parts); $i < $count; $i++) {
            $value = $parts[$i];
            $groups = [];
            do {
                $groups[] = $value & 0x7f;
                $value >>= 7;
            } while ($value > 0);
            $groups = array_reverse($groups);
            $lastIndex = count($groups) - 1;
            foreach ($groups as $index => $group) {
                // بت الاستمرار (0x80) يُضبط على كل البايتات عدا الأخير.
                $body .= chr($index < $lastIndex ? ($group | 0x80) : $group);
            }
        }
        return "\x06" . $this->derLength(strlen($body)) . $body;
    }

    private function derLength(int $length): string
    {
        if ($length < 0x80) {
            return chr($length);
        }
        $bytes = '';
        while ($length > 0) {
            $bytes = chr($length & 0xff) . $bytes;
            $length >>= 8;
        }
        return chr(0x80 | strlen($bytes)) . $bytes;
    }

    private function base64UrlDecode(string $value): string
    {
        $value = strtr(trim($value), '-_', '+/');
        $remainder = strlen($value) % 4;
        if ($remainder !== 0) {
            $value .= str_repeat('=', 4 - $remainder);
        }
        $decoded = base64_decode($value, true);
        return $decoded === false ? '' : $decoded;
    }
}
