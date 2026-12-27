<?php

declare(strict_types=1);

namespace App\Includes;

/**
 * محوّل مزود Ertiqa Soft (Provider Adapter) لإرسال WhatsApp وSMS عبر نظام OTP في منصة هيّا نسافر.
 *
 * - كل الطلبات تُنفَّذ من PHP على الخادم (cURL) ولا تُعرَض بيانات الاعتماد في المتصفح.
 * - أسماء الروابط والحقول مطابقة تمامًا لوثائق المزود كما وردت (login/resetPassword/authenticator/
 *   getQrCode/getGroups/deleteSession/sendWhatsAppMsg/sendSMSMsg).
 * - يمكن حقن طبقة نقل بديلة (transport) لأغراض المحاكاة والاختبار دون إرسال أي رسائل حقيقية.
 * - لا يُعاد الإرسال تلقائيًا عند غموض النتيجة؛ تُعاد حالة واضحة ليقرّر المتصل.
 */
final class ErtiqaSoftClient
{
    /** عنوان API الأساسي كما ورد في وثائق المزود. */
    public const DEFAULT_BASE_URL = 'https://wsm.ertiqasoft.net/api/';

    /** القيم المؤكَّدة من المزود لحقل DestType في sendWhatsAppMsg. */
    public const DEST_TYPE_PHONE = 1;
    public const DEST_TYPE_GROUP = 2;

    /** @var callable|null طبقة نقل بديلة للاختبار: fn(method,url,headers,body,timeout):array{status,body,error} */
    private $transport;

    private string $baseUrl;
    private int $timeout;

    public function __construct(string $baseUrl = self::DEFAULT_BASE_URL, int $timeout = 20, ?callable $transport = null)
    {
        $base = trim($baseUrl) !== '' ? trim($baseUrl) : self::DEFAULT_BASE_URL;
        $this->baseUrl = rtrim($base, '/') . '/';
        $this->timeout = max(5, min(90, $timeout));
        $this->transport = $transport;
    }

    public function baseUrl(): string
    {
        return $this->baseUrl;
    }

    /**
     * تسجيل الدخول.
     * Type=2 تسجيل ناجح (Token)، Type=3 تعيين كلمة مرور جديدة، Type=4 إدخال رمز التحقق.
     * لا تُعد Type=3/4 نجاحًا نهائيًا للمصادقة.
     * يُرسل DeviceID عند توفره كما في بيانات الربط الرسمية للمزود.
     *
     * @return array{ok:bool,http:int,type:?int,token:string,message:string,error:string,raw:?array}
     */
    public function login(string $userName, string $password, ?string $deviceId = null): array
    {
        $payload = ['UserName' => $userName, 'Password' => $password];
        $deviceId = trim((string) $deviceId);
        if ($deviceId !== '') {
            $payload['DeviceID'] = $deviceId;
        }
        $response = $this->request('POST', 'login', $payload, null);
        $result = $this->interpret($response);
        $type = $this->pickInt($response['json'], ['Type', 'type']);
        $token = $this->pickString($response['json'], ['Token', 'token']);
        if ($token !== '' && $type === null) {
            $type = 2;
        }
        $result['type'] = $type;
        $result['token'] = $token;
        $result['ok'] = $response['http'] >= 200 && $response['http'] < 300 && ($type !== null || $token !== '');
        if (!$result['ok'] && $result['message'] === '') {
            $result['message'] = 'فشل تسجيل الدخول إلى Ertiqa Soft.';
        }
        return $result;
    }

    /** @return array{ok:bool,http:int,message:string,error:string,raw:?array} */
    public function resetPassword(string $token, string $newPassword, string $confirmPassword): array
    {
        return $this->interpret($this->request('POST', 'resetPassword', ['newPassword' => $newPassword, 'confirmNewPassword' => $confirmPassword], $token));
    }

    /** @return array{ok:bool,http:int,message:string,error:string,raw:?array} */
    public function authenticator(string $token, int $activationCode): array
    {
        return $this->interpret($this->request('POST', 'authenticator', ['ActivationCode' => $activationCode], $token));
    }

    /**
     * جلب حالة الربط ورمز QR لجلسة WhatsApp.
     * يُعاد مفتاحا IsLinked وQR كما هما، مع تحديد نوع QR الفعلي (data_uri/base64_image/text/empty).
     *
     * @return array{ok:bool,http:int,message:string,error:string,raw:?array,is_linked:bool,qr:string,qr_kind:string}
     */
    public function getQrCode(string $token): array
    {
        $response = $this->request('GET', 'GetQrCode', null, $token);
        $result = $this->interpret($response);
        $result['is_linked'] = $this->pickBool($response['json'], ['IsLinked', 'isLinked', 'Islinked']) === true;
        $result['qr'] = $this->pickString($response['json'], ['QR', 'Qr', 'qr']);
        $result['qr_kind'] = $this->detectQrKind($result['qr']);
        return $result;
    }

    /**
     * جلب مجموعات WhatsApp.
     *
     * @return array{ok:bool,http:int,message:string,error:string,raw:?array,groups:list<array{id:string,name:string}>}
     */
    public function getGroups(string $token): array
    {
        $response = $this->request('GET', 'getGroups', null, $token);
        $result = $this->interpret($response);
        $result['groups'] = $this->parseGroups($response['json']);
        return $result;
    }

    /**
     * حذف جلسة WhatsApp. الحقل id (حرف صغير حسب وثائق المزود) يمثل instanceId للجلسة،
     * ويُمرَّر الـ Token في سلسلة الاستعلام كما ورد في الوثائق (وليس في الهيدر).
     *
     * @return array{ok:bool,http:int,message:string,error:string,raw:?array}
     */
    public function deleteSession(string $token, int $instanceId): array
    {
        return $this->interpret($this->request('POST', 'deleteSession?token=' . rawurlencode($token), ['id' => $instanceId], null));
    }

    /**
     * إرسال رسالة WhatsApp نصية.
     * DestType: 1 لرقم هاتف و2 لمجموعة واتساب (مؤكَّد من المزود).
     * Id يُولَّد فريدًا لكل رسالة تلقائيًا (المزود: يجب أن يختلف كل مرة لتفادي تكرار الرسائل)؛
     * يُستخدم $id فقط إن مُرِّر صريحًا بقيمة موجبة (لأغراض الاختبار).
     *
     * @param list<string> $dest قائمة أرقام أو معرفات مجموعات
     * @return array{ok:bool,http:int,status:bool,duplicate:bool,token_expired:bool,message:string,error:string,raw:?array}
     */
    public function sendWhatsApp(string $token, ?int $id, array $dest, int $destType, string $text): array
    {
        return $this->postWhatsApp($token, ['Id' => $this->resolveMessageId($id), 'Dest' => array_values($dest), 'DestType' => $destType, 'Text' => $text]);
    }

    /**
     * إرسال صورة عبر WhatsApp.
     * الجسم يُرسل بصيغة JSON، لذا يُرمَّز المحتوى الثنائي (byte[]) إلى نص base64 قبل الإرسال.
     *
     * @param list<string> $dest
     * @param string $image محتوى الصورة الخام (binary)
     * @return array{ok:bool,http:int,status:bool,duplicate:bool,token_expired:bool,message:string,error:string,raw:?array}
     */
    public function sendWhatsAppImage(string $token, ?int $id, array $dest, int $destType, string $image): array
    {
        return $this->postWhatsApp($token, ['Id' => $this->resolveMessageId($id), 'Dest' => array_values($dest), 'DestType' => $destType, 'Image' => base64_encode($image)]);
    }

    /**
     * إرسال مستند عبر WhatsApp.
     * الجسم يُرسل بصيغة JSON، لذا يُرمَّز المحتوى الثنائي (byte[]) إلى نص base64 قبل الإرسال.
     *
     * @param list<string> $dest
     * @param string $document محتوى المستند الخام (binary)
     * @return array{ok:bool,http:int,status:bool,duplicate:bool,token_expired:bool,message:string,error:string,raw:?array}
     */
    public function sendWhatsAppDocument(string $token, ?int $id, array $dest, int $destType, string $document): array
    {
        return $this->postWhatsApp($token, ['Id' => $this->resolveMessageId($id), 'Dest' => array_values($dest), 'DestType' => $destType, 'Document' => base64_encode($document)]);
    }

    /**
     * @param array<string,mixed> $payload
     * @return array{ok:bool,http:int,status:bool,duplicate:bool,token_expired:bool,message:string,error:string,raw:?array}
     */
    private function postWhatsApp(string $token, array $payload): array
    {
        $result = $this->interpret($this->request('POST', 'sendWhatsAppMsg', $payload, $token));
        return $this->interpretSend($result);
    }

    /**
     * إرسال رسالة SMS.
     * Id يُولَّد فريدًا لكل رسالة تلقائيًا؛ لا يُرسل حقل Sender ID لأن وثائق المزود لا تُعرّفه.
     *
     * @param list<string> $numbers
     * @return array{ok:bool,http:int,status:bool,duplicate:bool,token_expired:bool,message:string,error:string,raw:?array}
     */
    public function sendSms(string $token, ?int $id, array $numbers, string $text): array
    {
        $payload = ['Id' => $this->resolveMessageId($id), 'Numbers' => array_values($numbers), 'Text' => $text];
        $result = $this->interpret($this->request('POST', 'sendSMSMsg', $payload, $token));
        return $this->interpretSend($result);
    }

    /**
     * توليد قيمة Id فريدة لكل رسالة (المزود: يجب أن يكون Id فريدًا كل مرة لتفادي تكرار الرسائل).
     * يعتمد على ميلي ثانية الوقت الحالي مع جزء عشوائي لتفادي التعارض عند الإرسال المتزامن.
     */
    private function resolveMessageId(?int $id): int
    {
        if ($id !== null && $id > 0) {
            return $id;
        }
        return ((int) round(microtime(true) * 1000)) * 1000 + random_int(0, 999);
    }

    /* ============================ طبقة النقل ============================ */

    /** @param array<string,mixed>|null $body @return array{http:int,body:string,json:?array,error:string} */
    private function request(string $method, string $path, ?array $body, ?string $token): array
    {
        $url = $this->baseUrl . ltrim($path, '/');
        $headers = ['Accept: application/json'];
        if ($token !== null && $token !== '') {
            $headers[] = 'token: ' . $token;
        }
        $payload = null;
        if ($body !== null) {
            $headers[] = 'Content-Type: application/json';
            $encoded = json_encode($body, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
            if ($encoded === false) {
                return ['http' => 0, 'body' => '', 'json' => null, 'error' => 'تعذّر تجهيز بيانات الطلب.'];
            }
            $payload = $encoded;
        }
        $response = $this->dispatch($method, $url, $headers, $payload);
        $json = null;
        if (trim($response['body']) !== '') {
            $decoded = json_decode($response['body'], true);
            if (is_array($decoded)) {
                $json = $decoded;
            }
        }
        return ['http' => (int) $response['http'], 'body' => (string) $response['body'], 'json' => $json, 'error' => (string) $response['error']];
    }

    /**
     * @param list<string> $headers
     * @return array{http:int,body:string,error:string}
     */
    private function dispatch(string $method, string $url, array $headers, ?string $payload): array
    {
        if ($this->transport !== null) {
            $result = ($this->transport)($method, $url, $headers, $payload, $this->timeout);
            $result = is_array($result) ? $result : [];
            return ['http' => (int) ($result['status'] ?? 0), 'body' => (string) ($result['body'] ?? ''), 'error' => (string) ($result['error'] ?? '')];
        }
        $handle = curl_init();
        $options = [
            CURLOPT_URL => $url,
            CURLOPT_RETURNTRANSFER => true,
            CURLOPT_CUSTOMREQUEST => $method,
            CURLOPT_CONNECTTIMEOUT => min(10, $this->timeout),
            CURLOPT_TIMEOUT => $this->timeout,
            CURLOPT_SSL_VERIFYPEER => true,
            CURLOPT_SSL_VERIFYHOST => 2,
            CURLOPT_HTTPHEADER => $headers,
        ];
        if ($payload !== null) {
            $options[CURLOPT_POSTFIELDS] = $payload;
        }
        curl_setopt_array($handle, $options);
        $body = curl_exec($handle);
        $error = curl_error($handle);
        $status = (int) curl_getinfo($handle, CURLINFO_HTTP_CODE);
        curl_close($handle);
        return ['http' => $status, 'body' => $body === false ? '' : (string) $body, 'error' => (string) $error];
    }

    /* ============================ تحليل الاستجابة ============================ */

    /**
     * @param array{http:int,body:string,json:?array,error:string} $response
     * @return array{ok:bool,http:int,message:string,error:string,raw:?array,token_expired:bool}
     */
    private function interpret(array $response): array
    {
        $json = $response['json'];
        $message = '';
        $ok = false;
        if ($response['error'] !== '') {
            $message = 'تعذّر الاتصال بخدمة Ertiqa Soft: ' . $response['error'];
        } elseif ($json !== null) {
            $status = $this->pickBool($json, ['Status', 'status', 'Success', 'success']);
            $message = $this->pickString($json, ['Message', 'message', 'Error', 'error', 'ErrorMessage']);
            $ok = $response['http'] >= 200 && $response['http'] < 300 && $status !== false;
            if (!$ok && $message === '') {
                $message = 'رفض المزود الطلب (رمز ' . $response['http'] . ').';
            }
        } else {
            $message = $response['http'] === 400
                ? $this->pickPlainMessage($response['body'])
                : 'استجابة غير متوقعة من مزود Ertiqa Soft (رمز ' . $response['http'] . ').';
        }
        return [
            'ok' => $ok,
            'http' => $response['http'],
            'message' => trim($message) !== '' ? trim($message) : ($ok ? 'تمت العملية.' : 'فشل الطلب.'),
            'error' => $response['error'],
            'raw' => $json,
            'token_expired' => !$ok && $this->isTokenExpired($response['http'], $message),
        ];
    }

    /**
     * @param array{ok:bool,http:int,message:string,error:string,raw:?array} $result
     * @return array{ok:bool,http:int,status:bool,duplicate:bool,token_expired:bool,message:string,error:string,raw:?array}
     */
    private function interpretSend(array $result): array
    {
        $rawMessage = $result['message'];
        $duplicate = stripos($rawMessage, 'duplicate') !== false;
        $result['status'] = $result['ok'];
        $result['duplicate'] = $duplicate;
        $result['token_expired'] = !$result['ok'] && !$duplicate && $this->isTokenExpired((int) $result['http'], $rawMessage);
        $result['message'] = $this->localizeSendError($rawMessage, $duplicate);
        return $result;
    }

    /** هل يشير رد المزود إلى انتهاء صلاحية الـ Token (يتطلب إعادة تسجيل الدخول)؟ */
    private function isTokenExpired(int $http, string $message): bool
    {
        if ($http === 401) {
            return true;
        }
        $lower = mb_strtolower($message);
        foreach (['token', 'unauthorized', 'unauthenticated', 'session expired', 'api key'] as $needle) {
            if (str_contains($lower, $needle)) {
                return true;
            }
        }
        return false;
    }

    private function localizeSendError(string $message, bool $duplicate): string
    {
        $lower = mb_strtolower($message);
        if ($duplicate || str_contains($lower, 'duplicate')) {
            return 'الرسالة مكرّرة (Duplicate message) — لم يُعَد الإرسال. راجع القيم أو الوجهة.';
        }
        $map = [
            'recipient' => 'لم يتم العثور على مستلمين صالحين.',
            'device' => 'لم يتم العثور على جهاز مرتبط بالمزود.',
            'package' => 'لم يتم العثور على باقة فعّالة للمزود.',
            'subscription' => 'انتهى اشتراك المزود.',
            'credit' => 'رصيد الرسائل غير كافٍ.',
            'balance' => 'رصيد الرسائل غير كافٍ.',
            'not enough' => 'رصيد الرسائل غير كافٍ.',
        ];
        foreach ($map as $needle => $arabic) {
            if (str_contains($lower, $needle)) {
                return $arabic;
            }
        }
        return $message;
    }

    private function detectQrKind(string $qr): string
    {
        $qr = trim($qr);
        if ($qr === '') {
            return 'empty';
        }
        if (preg_match('~^data:image/[a-z0-9.+-]+;base64,~i', $qr) === 1) {
            return 'data_uri';
        }
        if (strlen($qr) > 100 && preg_match('~^[A-Za-z0-9+/=\s]+$~', $qr) === 1 && preg_match('~^(iVBOR|/9j/|R0lGOD|PHN2Z)~', $qr) === 1) {
            return 'base64_image';
        }
        return 'text';
    }

    /** @param array<string,mixed>|null $body @return list<array{id:string,name:string}> */
    private function parseGroups(?array $body): array
    {
        if ($body === null) {
            return [];
        }
        $list = $body;
        foreach (['Data', 'data', 'Result', 'result', 'Groups', 'groups', 'Items', 'items'] as $wrap) {
            if (isset($body[$wrap]) && is_array($body[$wrap])) {
                $list = $body[$wrap];
                break;
            }
        }
        if (!array_is_list($list)) {
            $list = array_values(array_filter($list, 'is_array'));
        }
        $groups = [];
        foreach ($list as $item) {
            if (!is_array($item)) {
                continue;
            }
            $id = $this->pickString($item, ['ID', 'Id', 'id', 'GroupID', 'GroupId']);
            $name = $this->pickString($item, ['GroupName', 'Name', 'name', 'Title']);
            if ($id === '' && $name === '') {
                continue;
            }
            $groups[] = ['id' => $id, 'name' => $name !== '' ? $name : $id];
        }
        return $groups;
    }

    /** @param array<string,mixed>|null $body @param list<string> $keys */
    private function pickString(?array $body, array $keys): string
    {
        $value = $this->pick($body, $keys);
        if ($value === null || is_array($value)) {
            return '';
        }
        return trim((string) $value);
    }

    /** @param array<string,mixed>|null $body @param list<string> $keys */
    private function pickInt(?array $body, array $keys): ?int
    {
        $value = $this->pick($body, $keys);
        if (is_numeric($value)) {
            return (int) $value;
        }
        return null;
    }

    /** @param array<string,mixed>|null $body @param list<string> $keys */
    private function pickBool(?array $body, array $keys): ?bool
    {
        $value = $this->pick($body, $keys);
        if (is_bool($value)) {
            return $value;
        }
        if (is_int($value) || is_float($value)) {
            return ((int) $value) === 1;
        }
        if (is_string($value)) {
            $normalized = mb_strtolower(trim($value));
            if (in_array($normalized, ['true', '1', 'yes'], true)) {
                return true;
            }
            if (in_array($normalized, ['false', '0', 'no'], true)) {
                return false;
            }
        }
        return null;
    }

    /** @param array<string,mixed>|null $body @param list<string> $keys @return mixed */
    private function pick(?array $body, array $keys): mixed
    {
        if ($body === null) {
            return null;
        }
        foreach ($keys as $key) {
            if (array_key_exists($key, $body)) {
                return $body[$key];
            }
        }
        foreach (['Data', 'data', 'Result', 'result', 'Response', 'response'] as $wrap) {
            if (isset($body[$wrap]) && is_array($body[$wrap])) {
                foreach ($keys as $key) {
                    if (array_key_exists($key, $body[$wrap])) {
                        return $body[$wrap][$key];
                    }
                }
            }
        }
        return null;
    }

    private function pickPlainMessage(string $body): string
    {
        $trimmed = trim($body);
        if ($trimmed === '') {
            return 'رفض المزود الطلب.';
        }
        $decoded = json_decode($trimmed, true);
        if (is_array($decoded)) {
            $message = $this->pickString($decoded, ['Message', 'message', 'Error', 'error']);
            if ($message !== '') {
                return $message;
            }
        }
        return mb_substr(strip_tags($trimmed), 0, 300);
    }
}
