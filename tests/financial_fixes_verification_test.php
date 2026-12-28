<?php

declare(strict_types=1);

/**
 * اختبارات تحقّق معزولة (بيانات حقيقية / قاعدة اختبار فارغة) لإصلاحين لم يُغطَّيا سابقًا:
 *   - FIN-REF-01: PaymentService::refund() — دورة الاسترداد ثلاثية المراحل، القيد المقابل **النسبي**،
 *     وحماية idempotency عبر مفتاح المُستدعي، والتحقق من المتبقي القابل للاسترداد.
 *   - FIN-AGT-02: AgentService::creditWallet() — منع الشحن المزدوج عبر `entry_key` الفريد.
 *
 * تُشغَّل على قاعدة اختبار منفصلة (rihla_test_fixes) فارغة من البيانات الحقيقية.
 * نداء البوابة الخارجية (Moyasar) في المرحلة 2 يُوجَّه إلى خادم HTTP محلي وهمي (PHP built-in server)
 * يعمل داخل هذه العملية نفسها عبر __FILE__ كمُوجِّه (router) في وضع `cli-server`، فيبقى المسار
 * الحقيقي للاسترداد مُختبَرًا من طرف إلى طرف دون أي اعتماد على شبكة خارجية.
 *
 * التشغيل من جذر المشروع:
 *   C:\xampp\php\php.exe tests\financial_fixes_verification_test.php
 */

// ---------------------------------------------------------------------------
// وضع خادم البوابة الوهمي (يُشغَّل عبر: php -S 127.0.0.1:PORT هذا_الملف)
// ---------------------------------------------------------------------------
if (PHP_SAPI === 'cli-server') {
    header('Content-Type: application/json');
    $uri = (string) ($_SERVER['REQUEST_URI'] ?? '');
    if (preg_match('#^/v1/payments/[A-Za-z0-9_-]+/refund$#', $uri) === 1) {
        echo json_encode(['id' => 'rf_' . substr(md5($uri), 0, 16), 'status' => 'refunded', 'fee' => 0, 'currency' => 'YER'], JSON_UNESCAPED_UNICODE);
        return;
    }
    http_response_code(404);
    echo json_encode(['message' => 'mock gateway: unsupported route'], JSON_UNESCAPED_UNICODE);
    return;
}

use App\Classes\Database;
use App\Includes\AgentService;
use App\Includes\PaymentService;
use App\Includes\SecretVault;

define('APP_ROOT', dirname(__DIR__));

spl_autoload_register(static function (string $class): void {
    $prefixes = [
        'App\\Classes\\' => APP_ROOT . '/classes/',
        'App\\Includes\\' => APP_ROOT . '/includes/',
    ];
    foreach ($prefixes as $prefix => $directory) {
        if (str_starts_with($class, $prefix)) {
            $file = $directory . str_replace('\\', '/', substr($class, strlen($prefix))) . '.php';
            if (is_file($file)) {
                require_once $file;
            }
        }
    }
});

const FIX_DB = [
    'host' => '127.0.0.1',
    'port' => 3307,
    'name' => 'rihla_test_fixes',
    'username' => 'root',
    'password' => '738155',
    'charset' => 'utf8mb4',
];

/**
 * يختار منفذًا محليًا حرًا لتشغيل خادم البوابة الوهمي.
 */
function fix_free_port(): int
{
    $socket = stream_socket_server('tcp://127.0.0.1:0', $errno, $errstr);
    if ($socket === false) {
        throw new RuntimeException("تعذّر حجز منفذ محلي: {$errstr} ({$errno})");
    }
    $name = (string) stream_socket_get_name($socket, false);
    fclose($socket);
    $port = (int) substr($name, (int) strrpos($name, ':') + 1);
    if ($port < 1) {
        throw new RuntimeException('تعذّر تحديد منفذ صالح للخادم الوهمي.');
    }
    return $port;
}

/** @return array{0:resource,1:int} */
function fix_start_gateway(int $port)
{
    $logFile = sys_get_temp_dir() . '/rihla_mock_gateway_' . $port . '.log';
    $descriptors = [
        0 => ['pipe', 'r'],
        1 => ['file', $logFile, 'w'],
        2 => ['file', $logFile, 'a'],
    ];
    $process = proc_open([PHP_BINARY, '-S', '127.0.0.1:' . $port, __FILE__], $descriptors, $pipes, APP_ROOT);
    if (!is_resource($process)) {
        throw new RuntimeException('تعذّر تشغيل خادم البوابة الوهمي.');
    }
    if (isset($pipes[0]) && is_resource($pipes[0])) {
        fclose($pipes[0]);
    }
    for ($i = 0; $i < 60; $i++) {
        $probe = @fsockopen('127.0.0.1', $port, $errno, $errstr, 0.2);
        if (is_resource($probe)) {
            fclose($probe);
            return [$process, $port];
        }
        usleep(100000);
    }
    proc_terminate($process);
    proc_close($process);
    throw new RuntimeException('لم يستجب خادم البوابة الوهمي خلال المهلة المحددة.');
}

/** @param resource $process */
function fix_stop_gateway($process): void
{
    if (is_resource($process)) {
        proc_terminate($process, 9);
        proc_close($process);
    }
}

final class FixVerificationRunner
{
    private int $passed = 0;
    /** @var list<string> */
    private array $failures = [];

    private const USER_ADMIN = 1;
    private const USER_AGENT = 2;
    private const AGENT = 1;
    private const WALLET = 1;
    private const COMPANY = 1;
    private const CURRENCY_YER = 1;

    private const BOOKING_PARTIAL = 2;

    public function run(PDO $pdo, PaymentService $payments, AgentService $agents): int
    {
        echo "== اختبارات التحقّق المعزولة — FIN-REF-01 و FIN-AGT-02 ==\n";
        echo 'قاعدة الاختبار: ' . $pdo->query('SELECT DATABASE()')->fetchColumn() . "\n\n";

        $this->case1_creditWalletIdempotency($pdo, $agents);
        $this->case2_refundFullFlow($pdo, $payments);
        $this->case3_refundIdempotency($pdo, $payments);
        $this->case4_refundPartialRelativeLedger($pdo, $payments);
        $this->case5_refundOverLimitRejected($pdo, $payments);
        $this->case6_refundWithoutProviderRejected($pdo, $payments);

        echo "\n== الملخّص ==\n";
        echo "  نجحت: {$this->passed}\n";
        echo '  فشلت: ' . count($this->failures) . "\n";
        foreach ($this->failures as $failure) {
            echo "    - {$failure}\n";
        }
        return $this->failures === [] ? 0 : 1;
    }

    // ------------------------------------------------------------------
    // أدوات
    // ------------------------------------------------------------------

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

    private function assertMoney(string $name, float $actual, float $expected): void
    {
        $this->assert($name, abs($actual - $expected) < 0.001, 'actual=' . number_format($actual, 2, '.', '') . ' expected=' . number_format($expected, 2, '.', ''));
    }

    /** @return array<string, mixed>|false */
    private function row(PDO $pdo, string $sql, array $params = []): array|false
    {
        $stmt = $pdo->prepare($sql);
        $stmt->execute($params);
        return $stmt->fetch();
    }

    private function scalar(PDO $pdo, string $sql, array $params = []): mixed
    {
        $stmt = $pdo->prepare($sql);
        $stmt->execute($params);
        return $stmt->fetchColumn();
    }

    /** @return list<array<string, mixed>> */
    private function ledger(PDO $pdo, string $referenceType, int $referenceId): array
    {
        $stmt = $pdo->prepare('SELECT at.transaction_type, at.debit_amount, at.credit_amount, at.reference_type, at.reference_id, a.account_code FROM account_transactions at INNER JOIN accounts a ON a.id = at.account_id WHERE at.reference_type = :rt AND at.reference_id = :rid ORDER BY at.id');
        $stmt->execute(['rt' => $referenceType, 'rid' => $referenceId]);
        return $stmt->fetchAll();
    }

    // ------------------------------------------------------------------
    // الحالات
    // ------------------------------------------------------------------

    private function case1_creditWalletIdempotency(PDO $pdo, AgentService $agents): void
    {
        echo "1) FIN-AGT-02: AgentService::creditWallet — منع الشحن المزدوج عبر entry_key\n";
        $actor = ['id' => self::USER_ADMIN, 'permissions' => ['manage_agents'], 'roles' => ['super_admin'], 'company_id' => null];
        $key = 'CREDIT-KEY-1';

        $agents->creditWallet($actor, self::AGENT, ['currency_id' => self::CURRENCY_YER, 'amount' => 5000, 'reason' => 'شحن اختبار أول'], $key);
        $balanceAfterFirst = (float) $this->scalar($pdo, 'SELECT balance FROM agent_wallets WHERE id = :id', ['id' => self::WALLET]);
        $txCountFirst = (int) $this->scalar($pdo, 'SELECT COUNT(*) FROM agent_wallet_transactions WHERE entry_key = :k', ['k' => 'wallet_topup:' . $key]);

        $agents->creditWallet($actor, self::AGENT, ['currency_id' => self::CURRENCY_YER, 'amount' => 5000, 'reason' => 'إعادة إرسال بنفس المفتاح'], $key);
        $balanceAfterRepeat = (float) $this->scalar($pdo, 'SELECT balance FROM agent_wallets WHERE id = :id', ['id' => self::WALLET]);
        $txCountRepeat = (int) $this->scalar($pdo, 'SELECT COUNT(*) FROM agent_wallet_transactions WHERE entry_key = :k', ['k' => 'wallet_topup:' . $key]);

        $agents->creditWallet($actor, self::AGENT, ['currency_id' => self::CURRENCY_YER, 'amount' => 1000, 'reason' => 'شحن مستقل بمفتاح مختلف'], 'CREDIT-KEY-2');
        $balanceAfterSecond = (float) $this->scalar($pdo, 'SELECT balance FROM agent_wallets WHERE id = :id', ['id' => self::WALLET]);

        echo '  [data] balance: 0 → ' . number_format($balanceAfterFirst, 2, '.', '') . ' (تكرار) → ' . number_format($balanceAfterRepeat, 2, '.', '') . ' (مفتاح آخر) → ' . number_format($balanceAfterSecond, 2, '.', '') . "\n";
        $this->assertMoney('الشحن الأول أضاف 5,000.00', $balanceAfterFirst, 5000.00);
        $this->assert('أُنشئت حركة شحن واحدة فقط بالمفتاح', $txCountFirst === 1, 'count=' . $txCountFirst);
        $this->assertMoney('إعادة الإرسال بنفس المفتاح لم تُضِف رصيدًا', $balanceAfterRepeat, 5000.00);
        $this->assert('لم تُنشأ حركة شحن ثانية بالمفتاح نفسه', $txCountRepeat === 1, 'count=' . $txCountRepeat);
        $this->assertMoney('المفتاح المختلف أضاف 1,000.00 (شحن مستقل)', $balanceAfterSecond, 6000.00);
        echo "\n";
    }

    private function case2_refundFullFlow(PDO $pdo, PaymentService $payments): void
    {
        echo "2) FIN-REF-01: refund() استرداد كامل عبر البوابة (وهمية) + قيد مقابل نسبي\n";
        $actor = ['id' => self::USER_ADMIN];
        $result = $payments->refund($actor, 1, null, 'استرداد اختبار كامل', 'REFUND-KEY-1');

        $refund = $this->row($pdo, 'SELECT * FROM refunds WHERE id = :id', ['id' => (int) $result['refund_id']]);
        $payment = $this->row($pdo, 'SELECT internal_state, status FROM payments WHERE id = 1');
        $booking = $this->row($pdo, 'SELECT payment_status FROM bookings WHERE id = 1');
        $ledger = $this->ledger($pdo, 'refund', (int) $result['refund_id']);
        $refundId = (int) $result['refund_id'];
        echo '  [data] refund status=' . (string) ($refund['status'] ?? '') . ' payment=' . (string) ($payment['internal_state'] ?? '') . ' booking=' . (string) ($booking['payment_status'] ?? '') . ' ledger_rows=' . count($ledger) . "\n";

        $this->assert('حالة الاسترداد = completed', (string) ($refund['status'] ?? '') === 'completed', 'status=' . (string) ($refund['status'] ?? ''));
        $this->assert('صافي الاسترداد = 70,000.00', abs((float) ($refund['net_refund_amount'] ?? 0) - 70000.00) < 0.001, 'net=' . (string) ($refund['net_refund_amount'] ?? ''));
        $this->assert('حالة الدفع الداخلية = refunded (استرداد كامل)', (string) ($payment['internal_state'] ?? '') === 'refunded', 'state=' . (string) ($payment['internal_state'] ?? ''));
        $this->assert('حالة سداد الحجز = refunded', (string) ($booking['payment_status'] ?? '') === 'refunded', 'payment_status=' . (string) ($booking['payment_status'] ?? ''));
        $this->assert('قيد الدفتر المقابل مُرحَّل (صفّان D/C)', count($ledger) === 2, 'rows=' . count($ledger));
        if (count($ledger) === 2) {
            $debit = (float) $ledger[0]['debit_amount'] > 0 ? $ledger[0] : $ledger[1];
            $credit = (float) $ledger[0]['debit_amount'] > 0 ? $ledger[1] : $ledger[0];
            $this->assert('نوع القيد = booking_payment_refunded', ($debit['transaction_type'] ?? '') === 'booking_payment_refunded', 'type=' . (string) ($debit['transaction_type'] ?? ''));
            $this->assert('الحساب المدين = service_revenue', ($debit['account_code'] ?? '') === 'service_revenue', 'code=' . (string) ($debit['account_code'] ?? ''));
            $this->assert('الحساب الدائن = customer_collections', ($credit['account_code'] ?? '') === 'customer_collections', 'code=' . (string) ($credit['account_code'] ?? ''));
            $this->assertMoney('مبلغ القيد = 70,000.00', (float) $debit['debit_amount'], 70000.00);
            $this->assertMoney('القيد متوازن (دائن = 70,000.00)', (float) $credit['credit_amount'], 70000.00);
        }
        $this->lastFullRefundId = $refundId;
        echo "\n";
    }

    private int $lastFullRefundId = 0;

    private function case3_refundIdempotency(PDO $pdo, PaymentService $payments): void
    {
        echo "3) FIN-REF-01: idempotency — إعادة الإرسال بنفس المفتاح\n";
        $actor = ['id' => self::USER_ADMIN];
        $result = $payments->refund($actor, 1, null, 'إعادة إرسال بنفس المفتاح', 'REFUND-KEY-1');

        $refundCount = (int) $this->scalar($pdo, 'SELECT COUNT(*) FROM refunds WHERE payment_id = 1');
        $ledgerCount = (int) $this->scalar($pdo, 'SELECT COUNT(*) FROM account_transactions WHERE reference_type = :rt AND reference_id = :rid', ['rt' => 'refund', 'rid' => $this->lastFullRefundId]);
        echo '  [data] idempotent=' . (($result['idempotent'] ?? false) ? 'true' : 'false') . ' refunds=' . $refundCount . ' ledger_rows=' . $ledgerCount . "\n";

        $this->assert('أُعيدت نفس نتيجة الاسترداد (idempotent = true)', ($result['idempotent'] ?? false) === true, 'result=' . json_encode($result, JSON_UNESCAPED_UNICODE));
        $this->assert('لم يُنشأ استرداد ثانٍ للدفعة', $refundCount === 1, 'refunds=' . $refundCount);
        $this->assert('لم يتكرّر قيد الدفتر (ما زال صفّان)', $ledgerCount === 2, 'rows=' . $ledgerCount);
        echo "\n";
    }

    private function case4_refundPartialRelativeLedger(PDO $pdo, PaymentService $payments): void
    {
        echo "4) FIN-REF-01: القيد المقابل **النسبي** — استرداد جزئي 30,000 من 70,000\n";
        $actor = ['id' => self::USER_ADMIN];
        $result = $payments->refund($actor, self::BOOKING_PARTIAL, '30000.00', 'استرداد جزئي', null);
        $refundId = (int) $result['refund_id'];

        $payment = $this->row($pdo, 'SELECT internal_state FROM payments WHERE id = :id', ['id' => self::BOOKING_PARTIAL]);
        $booking = $this->row($pdo, 'SELECT payment_status FROM bookings WHERE id = :id', ['id' => self::BOOKING_PARTIAL]);
        $ledger = $this->ledger($pdo, 'refund', $refundId);
        $debitTotal = 0.0;
        foreach ($ledger as $entry) {
            $debitTotal += (float) $entry['debit_amount'];
        }
        echo '  [data] payment=' . (string) ($payment['internal_state'] ?? '') . ' booking=' . (string) ($booking['payment_status'] ?? '') . ' ledger_debit_total=' . number_format($debitTotal, 2, '.', '') . "\n";

        $this->assert('حالة الدفع الداخلية = partially_refunded', (string) ($payment['internal_state'] ?? '') === 'partially_refunded', 'state=' . (string) ($payment['internal_state'] ?? ''));
        $this->assert('حالة سداد الحجز لم تتغيّر ( paid )', (string) ($booking['payment_status'] ?? '') === 'paid', 'payment_status=' . (string) ($booking['payment_status'] ?? ''));
        $this->assert('قيد الدفتر مُرحَّل (صفّان D/C)', count($ledger) === 2, 'rows=' . count($ledger));
        $this->assertMoney('القيد المقابل **نسبي** = 30,000.00 (لا 70,000)', $debitTotal, 30000.00);

        // إتمام المتبقي (40,000) → يصبح الاسترداد كاملًا.
        $result2 = $payments->refund($actor, self::BOOKING_PARTIAL, '40000.00', 'إتمام المتبقي', null);
        $paymentAfter = (string) $this->scalar($pdo, 'SELECT internal_state FROM payments WHERE id = :id', ['id' => self::BOOKING_PARTIAL]);
        $ledgerTotal = 0.0;
        $allLedger = $this->ledger($pdo, 'refund', (int) $result2['refund_id']);
        foreach ($allLedger as $entry) {
            $ledgerTotal += (float) $entry['debit_amount'];
        }
        $this->assert('بعد استرداد المتبقي: حالة الدفع = refunded', $paymentAfter === 'refunded', 'state=' . $paymentAfter);
        $this->assertMoney('قيد المتبقي = 40,000.00', $ledgerTotal, 40000.00);
        echo "\n";
    }

    private function case5_refundOverLimitRejected(PDO $pdo, PaymentService $payments): void
    {
        echo "5) FIN-REF-01: رفض الاسترداد فوق المتبقي القابل للاسترداد\n";
        $actor = ['id' => self::USER_ADMIN];
        $threw = false;
        $message = '';
        try {
            $payments->refund($actor, self::BOOKING_PARTIAL, '10000.00', 'استرداد يتجاوز المتبقي', null);
        } catch (RuntimeException $e) {
            $threw = true;
            $message = $e->getMessage();
        }
        $refundCount = (int) $this->scalar($pdo, 'SELECT COUNT(*) FROM refunds WHERE payment_id = :id', ['id' => self::BOOKING_PARTIAL]);
        echo '  [data] threw=' . ($threw ? 'true' : 'false') . ' refunds=' . $refundCount . "\n";
        $this->assert('رُفض الاسترداد برمز استثناء', $threw, 'message=' . $message);
        $this->assert('لم يُنشأ صف استرداد جديد (ما زال استردادان)', $refundCount === 2, 'refunds=' . $refundCount);
        echo "\n";
    }

    private function case6_refundWithoutProviderRejected(PDO $pdo, PaymentService $payments): void
    {
        echo "6) FIN-REF-01: رفض الاسترداد الإلكتروني لدفعة بلا معرّف مزود\n";
        $actor = ['id' => self::USER_ADMIN];
        $threw = false;
        $message = '';
        try {
            $payments->refund($actor, 3, null, 'دفعة بلا معرّف مزود', null);
        } catch (RuntimeException $e) {
            $threw = true;
            $message = $e->getMessage();
        }
        $refundCount = (int) $this->scalar($pdo, 'SELECT COUNT(*) FROM refunds WHERE payment_id = 3');
        echo '  [data] threw=' . ($threw ? 'true' : 'false') . ' message=' . $message . "\n";
        $this->assert('رُفض الاسترداد لغياب معرّف المزود', $threw && str_contains($message, 'مزود'), 'message=' . $message);
        $this->assert('لم يُنشأ صف استرداد', $refundCount === 0, 'refunds=' . $refundCount);
        echo "\n";
    }
}

// ---------------------------------------------------------------------------
// الزرع
// ---------------------------------------------------------------------------

/**
 * @param array<int, mixed> $gatewaySettings
 */
function fix_seed(PDO $pdo, string $gatewayBaseUrl): void
{
    $tables = [
        'account_transactions', 'accounts', 'refunds', 'payments', 'bookings', 'agent_wallet_transactions',
        'agent_wallets', 'agents', 'users', 'payment_gateway_settings', 'notifications', 'audit_logs',
        'companies', 'cities', 'countries', 'currencies', 'invoices', 'reference_sequences', 'booking_requests', 'tax_settings',
    ];
    foreach ($tables as $table) {
        try {
            $pdo->exec("TRUNCATE TABLE `{$table}`");
        } catch (Throwable) {
            // جدول غير موجود في هذه النسخة — يُتجاهل.
        }
    }

    $pdo->exec("INSERT INTO countries (id, code, name_ar, phone_code, is_active) VALUES (1,'YE','اليمن','+967',1)");
    $pdo->exec("INSERT INTO cities (id, country_id, name_ar, is_active) VALUES (1,1,'صنعاء',1)");
    $pdo->exec("INSERT INTO currencies (id, code, name_ar, symbol_ar, decimal_places, is_default, is_active) VALUES
        (1,'YER','الريال اليمني','ر.ي',0,1,1)");
    $pdo->exec("INSERT INTO companies (id, legal_name, trade_name, country_id, city_id, base_currency_id, status) VALUES
        (1,'شركة اختبار الإصلاحات','شركة اختبار الإصلاحات',1,1,1,'active')");

    $pdo->exec("INSERT INTO users (id, full_name, password_hash, status) VALUES
        (1,'مدير اختبار الإصلاحات','x','active'),
        (2,'وكيل اختبار الإصلاحات','x','active')");

    $pdo->exec("INSERT INTO agents (id, company_id, user_id, country_id, commission_type, commission_value, status, credit_enabled, block_at_minimum_balance) VALUES
        (1,1,2,1,'percentage',10.0000,'active',0,0)");
    $pdo->exec("INSERT INTO agent_wallets (id, agent_id, currency_id, balance, credit_limit, used_debt, minimum_balance) VALUES
        (1,1,1,0.00,0.00,0.00,0.00)");

    // الحجوزات: exchange_rate_used صريح لتجاوز مشغّل لقطة سعر الصرف (FIN-FX-01) — لا صلة له بالاسترداد.
    $pdo->exec("INSERT INTO bookings (id, booking_number, company_id, trip_id, created_by_user_id, source, currency_id, subtotal_amount, total_amount, exchange_rate_used, status, payment_status, held_until) VALUES
        (1,'BK-FIX-1',1,1,1,'website',1,70000.00,70000.00,1.00000000,'confirmed','paid',NOW())");
    $pdo->exec("INSERT INTO bookings (id, booking_number, company_id, trip_id, created_by_user_id, source, currency_id, subtotal_amount, total_amount, exchange_rate_used, status, payment_status, held_until) VALUES
        (2,'BK-FIX-2',1,1,1,'website',1,70000.00,70000.00,1.00000000,'confirmed','paid',NOW())");

    $pdo->exec("INSERT INTO payments (id, booking_id, currency_id, amount, payment_method, payment_channel, gateway_provider, provider_payment_id, provider_status, status, internal_state, gateway_environment) VALUES
        (1,1,1,70000.00,'card','moyasar','moyasar','pay_test_0001','paid','completed','paid','sandbox'),
        (2,2,1,70000.00,'card','moyasar','moyasar','pay_test_0002','paid','completed','paid','sandbox'),
        (3,1,1,70000.00,'cash',NULL,NULL,NULL,NULL,'completed','paid','sandbox')");

    $secret = SecretVault::encrypt('sk_test_1234567890');
    $configJson = json_encode(['base_url' => $gatewayBaseUrl], JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
    $stmt = $pdo->prepare("INSERT INTO payment_gateway_settings (provider_code, provider_name, payment_type, country_code, sort_order, environment, display_name_ar, display_name_en, description, is_enabled, public_key, secret_ciphertext, config_json) VALUES ('moyasar','Moyasar','gateway','SA',1,'sandbox','موياسر','Moyasar','بوابة اختبار وهمية',1,'pk_test_1234567890',:secret,:config)");
    $stmt->execute(['secret' => $secret, 'config' => $configJson]);

    echo "  [seed] تم زرع بيانات الاختبار الوهمية على " . $pdo->query('SELECT DATABASE()')->fetchColumn() . "\n\n";
}

// ---------------------------------------------------------------------------
// التشغيل
// ---------------------------------------------------------------------------

$database = new Database(FIX_DB);
$pdo = $database->pdo();
$pdo->exec('SET FOREIGN_KEY_CHECKS=0');
$pdo->exec('SET SESSION sql_mode = ""');

$port = fix_free_port();
[$gatewayProcess, $port] = fix_start_gateway($port);
$exitCode = 0;
try {
    fix_seed($pdo, 'http://127.0.0.1:' . $port . '/v1');
    $payments = new PaymentService($database, ['environment' => 'local']);
    $agents = new AgentService($database);
    $runner = new FixVerificationRunner();
    $exitCode = $runner->run($pdo, $payments, $agents);
} finally {
    fix_stop_gateway($gatewayProcess);
}

exit($exitCode);
