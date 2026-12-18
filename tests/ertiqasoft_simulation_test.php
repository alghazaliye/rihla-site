<?php

declare(strict_types=1);

/**
 * اختبارات محاكاة لمحوّل مزوّد Ertiqa Soft (Provider Adapter) — بدون إرسال أي رسالة حقيقية.
 *
 * تُحقن طبقة نقل (transport) بديلة داخل ErtiqaSoftClient، فتُعطى استجابات API مصطنعة
 * وتُفحص كيفية تفسير المحوّل لها (نجاح/فشل/Duplicate/انتهاء رصيد أو اشتراك/انتهاء Token...).
 *
 * التشغيل من جذر المشروع:
 *   php tests/ertiqasoft_simulation_test.php
 */

require __DIR__ . '/../includes/ErtiqaSoftClient.php';

use App\Includes\ErtiqaSoftClient;

final class TestRunner
{
    private int $passed = 0;
    /** @var list<string> */
    private array $failures = [];

    /** @param array<string,mixed> $routes */
    private function client(array $routes): ErtiqaSoftClient
    {
        $transport = static function (string $method, string $url, array $headers, ?string $payload, int $timeout) use ($routes): array {
            $path = basename((string) parse_url($url, PHP_URL_PATH));
            if (!isset($routes[$path])) {
                return ['status' => 404, 'body' => '{"Status":false,"Message":"Not found"}', 'error' => ''];
            }
            $route = $routes[$path];
            return ['status' => (int) $route[0], 'body' => (string) $route[1], 'error' => (string) ($route[2] ?? '')];
        };
        return new ErtiqaSoftClient(ErtiqaSoftClient::DEFAULT_BASE_URL, 10, $transport);
    }

    private function assert(string $name, bool $condition, string $detail = ''): void
    {
        if ($condition) {
            $this->passed++;
            echo "  [PASS] {$name}\n";
            return;
        }
        $this->failures[] = $name . ($detail !== '' ? " — {$detail}" : '');
        echo "  [FAIL] {$name}" . ($detail !== '' ? " — {$detail}" : '') . "\n";
    }

    public function run(): int
    {
        echo "== اختبارات محاكاة تكامل Ertiqa Soft ==\n\n";

        $this->testLoginSuccess();
        $this->testLoginPendingPassword();
        $this->testLoginPendingVerification();
        $this->testWrongCredentials();
        $this->testWrongActivationCode();
        $this->testExpiredToken();
        $this->testQrCode();
        $this->testWhatsAppLinkState();
        $this->testGroups();
        $this->testSmsSend();
        $this->testWhatsAppSend();
        $this->testSmsBalanceExhausted();
        $this->testWhatsAppSubscriptionExpired();
        $this->testDuplicateMessage();
        $this->testDeleteSession();
        $this->testWhatsAppMediaSend();
        $this->testSendTokenExpired();
        $this->testUniqueMessageId();
        $this->testConnectionError();

        echo "\n== الملخّص ==\n";
        echo "  نجحت: {$this->passed}\n";
        echo '  فشلت: ' . count($this->failures) . "\n";
        foreach ($this->failures as $failure) {
            echo "    - {$failure}\n";
        }
        return $this->failures === [] ? 0 : 1;
    }

    /** 1) تسجيل الدخول Type=2 (نجاح نهائي + Token). */
    private function testLoginSuccess(): void
    {
        echo "1) تسجيل الدخول Type=2\n";
        $client = $this->client(['login' => [200, '{"Status":true,"Type":2,"Token":"TK-2","Message":"Done!"}']]);
        $result = $client->login('user', 'pass');
        $this->assert('النتيجة ناجحة', $result['ok'] === true);
        $this->assert('النوع = 2', $result['type'] === 2, 'type=' . var_export($result['type'], true));
        $this->assert('حُفظ الـ Token', $result['token'] === 'TK-2');
    }

    /** 2) تسجيل الدخول Type=3 (تعيين كلمة مرور — ليس نجاحًا نهائيًا). */
    private function testLoginPendingPassword(): void
    {
        echo "2) تسجيل الدخول Type=3\n";
        $client = $this->client(['login' => [200, '{"Status":true,"Type":3,"Message":"Set a new password"}']]);
        $result = $client->login('user', 'pass');
        $this->assert('النوع = 3', $result['type'] === 3, 'type=' . var_export($result['type'], true));
        $this->assert('لا يوجد Token (لم تُعد المصادقة نهائية)', $result['token'] === '');
    }

    /** 3) تسجيل الدخول Type=4 (رمز التحقق — ليس نجاحًا نهائيًا). */
    private function testLoginPendingVerification(): void
    {
        echo "3) تسجيل الدخول Type=4\n";
        $client = $this->client(['login' => [200, '{"Status":true,"Type":4,"Message":"Enter activation code"}']]);
        $result = $client->login('user', 'pass');
        $this->assert('النوع = 4', $result['type'] === 4, 'type=' . var_export($result['type'], true));
        $this->assert('لا يوجد Token', $result['token'] === '');
    }

    /** 4) كلمة مرور خاطئة (HTTP 400). */
    private function testWrongCredentials(): void
    {
        echo "4) بيانات دخول خاطئة\n";
        $client = $this->client(['login' => [400, 'Incorrect username or password.']]);
        $result = $client->login('user', 'bad');
        $this->assert('فشل تسجيل الدخول', $result['ok'] === false);
        $this->assert('رمز HTTP = 400', $result['http'] === 400);
        $this->assert('تظهر رسالة المزود', stripos($result['message'], 'Incorrect username or password') !== false, $result['message']);
    }

    /** 5) رمز تحقق خاطئ. */
    private function testWrongActivationCode(): void
    {
        echo "5) رمز تحقق خاطئ\n";
        $client = $this->client(['authenticator' => [200, '{"Status":false,"Message":"Invalid activation code"}']]);
        $result = $client->authenticator('TK', 111111);
        $this->assert('فشل التأكيد', $result['ok'] === false);
        $this->assert('تظهر رسالة المزود', stripos($result['message'], 'Invalid activation code') !== false, $result['message']);
    }

    /** 6) انتهاء صلاحية الـ Token. */
    private function testExpiredToken(): void
    {
        echo "6) انتهاء الـ Token\n";
        $client = $this->client(['getQrCode' => [401, '{"Status":false,"Message":"Token expired"}']]);
        $result = $client->getQrCode('OLD');
        $this->assert('فشل الطلب', $result['ok'] === false);
        $this->assert('رمز HTTP = 401', $result['http'] === 401);
        $this->assert('لا يُعتبر مرتبطًا', $result['is_linked'] === false);
    }

    /** 7) جلب رمز QR. */
    private function testQrCode(): void
    {
        echo "7) جلب QR\n";
        $client = $this->client(['getQrCode' => [200, '{"Status":true,"IsLinked":false,"QR":"data:image/png;base64,iVBORw0KGgo="}']]);
        $result = $client->getQrCode('TK');
        $this->assert('الطلب ناجح', $result['ok'] === true);
        $this->assert('غير مرتبط', $result['is_linked'] === false);
        $this->assert('نوع QR = data_uri', $result['qr_kind'] === 'data_uri', $result['qr_kind']);

        $base64 = $this->client(['getQrCode' => [200, '{"Status":true,"IsLinked":false,"QR":"' . str_repeat('iVBORw0KGgoAAAANSUhEUg', 8) . '"}']]);
        $this->assert('نوع QR = base64_image', $base64->getQrCode('TK')['qr_kind'] === 'base64_image');

        $text = $this->client(['getQrCode' => [200, '{"Status":true,"IsLinked":false,"QR":"short-text-code"}']]);
        $this->assert('نوع QR = text', $text->getQrCode('TK')['qr_kind'] === 'text');
    }

    /** 8) حالة واتساب: مرتبط وغير مرتبط. */
    private function testWhatsAppLinkState(): void
    {
        echo "8) حالة ربط واتساب\n";
        $linked = $this->client(['getQrCode' => [200, '{"Status":true,"IsLinked":true,"QR":""}']]);
        $linkedResult = $linked->getQrCode('TK');
        $this->assert('مرتبط', $linkedResult['is_linked'] === true);
        $this->assert('نوع QR = empty عند الارتباط', $linkedResult['qr_kind'] === 'empty');

        $unlinked = $this->client(['getQrCode' => [200, '{"Status":true,"IsLinked":false,"QR":"data:image/png;base64,AAAA"}']]);
        $this->assert('غير مرتبط', $unlinked->getQrCode('TK')['is_linked'] === false);
    }

    /** 9) جلب المجموعات. */
    private function testGroups(): void
    {
        echo "9) جلب مجموعات واتساب\n";
        $client = $this->client(['getGroups' => [200, '{"Status":true,"Data":[{"ID":"111","GroupName":"Offers"},{"ID":"222","GroupName":"Support"}]}']]);
        $result = $client->getGroups('TK');
        $this->assert('الطلب ناجح', $result['ok'] === true);
        $this->assert('عدد المجموعات = 2', count($result['groups']) === 2, (string) count($result['groups']));
        $this->assert('المعرّف والاسم صحيحان', ($result['groups'][0]['id'] ?? '') === '111' && ($result['groups'][0]['name'] ?? '') === 'Offers');
    }

    /** 10) اختبار إرسال SMS. */
    private function testSmsSend(): void
    {
        echo "10) إرسال SMS\n";
        $client = $this->client(['sendSMSMsg' => [200, '{"Status":true,"Message":"Done!"}']]);
        $result = $client->sendSms('TK', 1, ['966500000000'], 'رمز التحقق');
        $this->assert('الطلب ناجح', $result['ok'] === true);
        $this->assert('الحالة ناجحة', $result['status'] === true);
        $this->assert('ليست مكرّرة', $result['duplicate'] === false);
    }

    /** 11) اختبار إرسال WhatsApp. */
    private function testWhatsAppSend(): void
    {
        echo "11) إرسال WhatsApp\n";
        $client = $this->client(['sendWhatsAppMsg' => [200, '{"Status":true,"Message":"Done!"}']]);
        $result = $client->sendWhatsApp('TK', 1, ['966500000000'], 0, 'رمز التحقق');
        $this->assert('الطلب ناجح', $result['ok'] === true);
        $this->assert('الحالة ناجحة', $result['status'] === true);
    }

    /** 12) انتهاء رصيد SMS. */
    private function testSmsBalanceExhausted(): void
    {
        echo "12) انتهاء رصيد SMS\n";
        $client = $this->client(['sendSMSMsg' => [200, '{"Status":false,"Message":"Not enough balance"}']]);
        $result = $client->sendSms('TK', 1, ['966500000000'], 'رمز');
        $this->assert('فشل الإرسال', $result['ok'] === false);
        $this->assert('ليست مكرّرة', $result['duplicate'] === false);
        $this->assert('رسالة عربية واضحة عن الرصيد', mb_strpos($result['message'], 'رصيد') !== false, $result['message']);
    }

    /** 13) انتهاء اشتراك WhatsApp. */
    private function testWhatsAppSubscriptionExpired(): void
    {
        echo "13) انتهاء اشتراك WhatsApp\n";
        $client = $this->client(['sendWhatsAppMsg' => [200, '{"Status":false,"Message":"Subscription expired"}']]);
        $result = $client->sendWhatsApp('TK', 1, ['966500000000'], 0, 'رمز');
        $this->assert('فشل الإرسال', $result['ok'] === false);
        $this->assert('رسالة عربية عن انتهاء الاشتراك', mb_strpos($result['message'], 'اشتراك') !== false, $result['message']);
    }

    /** 14) رسالة مكرّرة (Duplicate). */
    private function testDuplicateMessage(): void
    {
        echo "14) رسالة مكرّرة\n";
        $client = $this->client(['sendWhatsAppMsg' => [200, '{"Status":false,"Message":"Duplicate message"}']]);
        $result = $client->sendWhatsApp('TK', 1, ['966500000000'], 0, 'رمز');
        $this->assert('فشل الإرسال', $result['ok'] === false);
        $this->assert('كُشِفت كتكرار', $result['duplicate'] === true);
        $this->assert('رسالة عربية عن التكرار', mb_strpos($result['message'], 'مكرّرة') !== false, $result['message']);
    }

    /** 15) حذف الجلسة. */
    private function testDeleteSession(): void
    {
        echo "15) حذف جلسة واتساب\n";
        $client = $this->client(['deleteSession' => [200, '{"Status":true,"Message":"Done!"}']]);
        $result = $client->deleteSession('TK', 123);
        $this->assert('الطلب ناجح', $result['ok'] === true);
    }

    /** 16) إرسال وسائط (صورة/مستند) عبر WhatsApp مع ترميز base64. */
    private function testWhatsAppMediaSend(): void
    {
        echo "16) إرسال وسائط واتساب\n";
        $captured = [];
        $transport = static function (string $method, string $url, array $headers, ?string $payload, int $timeout) use (&$captured): array {
            $captured[] = (string) $payload;
            return ['status' => 200, 'body' => '{"Status":true,"Message":"Done!"}', 'error' => ''];
        };
        $client = new ErtiqaSoftClient(ErtiqaSoftClient::DEFAULT_BASE_URL, 10, $transport);

        $image = $client->sendWhatsAppImage('TK', 1, ['966500000000'], 0, 'PNGDATA');
        $this->assert('إرسال الصورة ناجح', $image['ok'] === true && $image['status'] === true);
        $this->assert('حقل Image مُرمَّز base64', str_contains($captured[0] ?? '', '"Image":"' . base64_encode('PNGDATA') . '"'), (string) ($captured[0] ?? ''));

        $document = $client->sendWhatsAppDocument('TK', 1, ['966500000000'], 0, 'PDFDATA');
        $this->assert('إرسال المستند ناجح', $document['ok'] === true && $document['status'] === true);
        $this->assert('حقل Document مُرمَّز base64', str_contains($captured[1] ?? '', '"Document":"' . base64_encode('PDFDATA') . '"'), (string) ($captured[1] ?? ''));
    }

    /** 17) كشف انتهاء الـ Token عند الإرسال (لا يُعتبر فشلًا عاديًا). */
    private function testSendTokenExpired(): void
    {
        echo "17) انتهاء الـ Token عند الإرسال\n";
        $client = $this->client(['sendWhatsAppMsg' => [401, '{"Status":false,"Message":"The token is expired"}']]);
        $result = $client->sendWhatsApp('TK', null, ['966500000000'], ErtiqaSoftClient::DEST_TYPE_PHONE, 'رمز');
        $this->assert('فشل الإرسال', $result['ok'] === false);
        $this->assert('كُشِف انتهاء الـ Token', $result['token_expired'] === true, var_export($result['token_expired'], true));
        $this->assert('ليست مكرّرة', $result['duplicate'] === false);

        $sms = $this->client(['sendSMSMsg' => [401, '{"error":"Invalid token."}']]);
        $this->assert('كشف الانتهاء في SMS أيضًا', $sms->sendSms('TK', null, ['966500000000'], 'رمز')['token_expired'] === true);
    }

    /** 18) توليد Id فريد تلقائيًا لكل رسالة + ثابت DestType. */
    private function testUniqueMessageId(): void
    {
        echo "18) توليد Id فريد وDestType\n";
        $captured = [];
        $transport = static function (string $method, string $url, array $headers, ?string $payload, int $timeout) use (&$captured): array {
            $captured[] = (string) $payload;
            return ['status' => 200, 'body' => '{"Status":true,"Message":"Done!"}', 'error' => ''];
        };
        $client = new ErtiqaSoftClient(ErtiqaSoftClient::DEFAULT_BASE_URL, 10, $transport);

        // تمرير null يجبر المحوّل على توليد Id فريد.
        $client->sendWhatsApp('TK', null, ['966500000000'], ErtiqaSoftClient::DEST_TYPE_PHONE, 'أ');
        $client->sendWhatsApp('TK', null, ['966500000000'], ErtiqaSoftClient::DEST_TYPE_PHONE, 'ب');
        $first = json_decode($captured[0] ?? '{}', true) ?: [];
        $second = json_decode($captured[1] ?? '{}', true) ?: [];
        $this->assert('كلا الطلبين يحملان Id موجبًا', (int) ($first['Id'] ?? 0) > 0 && (int) ($second['Id'] ?? 0) > 0);
        $this->assert('الـ Id فريد بين الرسالتين', (int) ($first['Id'] ?? 0) !== (int) ($second['Id'] ?? 0), $first['Id'] . ' vs ' . $second['Id']);
        $this->assert('DestType = 1 يُرسَل فعلًا', (int) ($first['DestType'] ?? 0) === ErtiqaSoftClient::DEST_TYPE_PHONE);

        // تمرير قيمة صريحة موجبة يُبقيها كما هي.
        $client->sendSms('TK', 424242, ['966500000000'], 'ج');
        $this->assert('القيمة الصريحة الموجبة تُحترم', (int) ((json_decode($captured[2] ?? '{}', true) ?: [])['Id'] ?? 0) === 424242);
    }

    /** إضافي: خطأ اتصال شبكي. */
    private function testConnectionError(): void
    {
        echo "إضافي) خطأ اتصال\n";
        $client = $this->client(['login' => [0, '', 'cURL error 28: Operation timed out']]);
        $result = $client->login('user', 'pass');
        $this->assert('فشل تسجيل الدخول', $result['ok'] === false);
        $this->assert('تظهر رسالة تعذّر الاتصال', mb_strpos($result['message'], 'تعذّر الاتصال') !== false, $result['message']);
    }
}

exit((new TestRunner())->run());
