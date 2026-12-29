<?php

declare(strict_types=1);

/**
 * اختبار تكامل شامل (End-to-End) لدورة الحياة المالية على قاعدة اختبار معزولة (rihla_e2e_test).
 *
 * يُشغَّل على قاعدة نُسخ هيكلها الكامل (جدول/عروض + 37 روتينًا + 9 مشغّلات + أحداث) من `rihla`،
 * فارغة من البيانات الحقيقية، وتُزرع فيها بيانات وهمية بالكامل. يرفض العمل على قاعدة الإنتاج `rihla`.
 *
 * يمرّ عبر دورة مالية كاملة ويقيس الدفاتر بعد كل خطوة:
 *   1) إنشاء حجز وكيل بخصم (sp_booking_create) والتحقق من أعمدة الحجز.
 *   2) إصدار التذاكر (sp_booking_issue_tickets) والتحقق أن SUM(tickets.amount) = الإجمالي.
 *   3) ترحيل قيد دفع مزدوج (sp_account_post_entry) والتحقق من صفّي الدائن/المدين وتوازن الدفاتر.
 *   4) عكس قيد الدفع بالمرجع (sp_account_reverse_by_reference) وبقاء الدفاتر متوازنة.
 *   5) استرداد كامل عبر بوابة وهمية (PaymentService::refund) + القيد المقابل.
 *   6) نقل الحجز إلى رحلة أغلى (BookingService::relocateBooking) + قيد التسوية.
 *   7) حراسة سعر الصرف: رفض قيد بعملة أجنبية بلا سعر (EXCHANGE_RATE_MISSING).
 *   8) الثوابت النهائية: توازن الدفاتر، تطابق كل حساب مع حركاته، سلامة v_accounting_integrity،
 *      لا مفاتيح قيد مكررة، لا قيود عكسية يتيمة.
 *
 * التشغيل من جذر المشروع:
 *   C:\xampp\php\php.exe tests\financial_e2e_lifecycle_test.php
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
use App\Includes\BookingService;
use App\Includes\PaymentService;
use App\Includes\SecretVault;

define('E2E_APP_ROOT', dirname(__DIR__));

// مفتاح تشفير ثابت خاص بالاختبار (لا يُستخدم في الإنتاج) لتمكين SecretVault من حفظ سرّ البوابة الوهمية.
if ((string) getenv('RIHLA_ENCRYPTION_KEY') === '') {
    putenv('RIHLA_ENCRYPTION_KEY=e2e_test_only_encryption_key_0123456789abcdef');
}

spl_autoload_register(static function (string $class): void {
    $prefixes = [
        'App\\Classes\\' => E2E_APP_ROOT . '/classes/',
        'App\\Includes\\' => E2E_APP_ROOT . '/includes/',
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

// اسم القاعدة قابل للتهيئة عبر E2E_DB_NAME (الافتراضي: rihla_e2e_test المعزولة).
define('E2E_DB', [
    'host' => '127.0.0.1',
    'port' => 3307,
    'name' => (string) (getenv('E2E_DB_NAME') ?: 'rihla_e2e_test'),
    'username' => 'root',
    'password' => '738155',
    'charset' => 'utf8mb4',
]);

/**
 * يختار منفذًا محليًا حرًا لتشغيل خادم البوابة الوهمي.
 */
function e2e_free_port(): int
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
function e2e_start_gateway(int $port): array
{
    $logFile = sys_get_temp_dir() . '/rihla_e2e_gateway_' . $port . '.log';
    $descriptors = [
        0 => ['pipe', 'r'],
        1 => ['file', $logFile, 'w'],
        2 => ['file', $logFile, 'a'],
    ];
    $process = proc_open([PHP_BINARY, '-S', '127.0.0.1:' . $port, __FILE__], $descriptors, $pipes, E2E_APP_ROOT);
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
function e2e_stop_gateway($process): void
{
    if (is_resource($process)) {
        proc_terminate($process, 9);
        proc_close($process);
    }
}

final class E2ELifecycleRunner
{
    private int $passed = 0;
    /** @var list<string> */
    private array $failures = [];

    private const COMPANY = 1;
    private const CUR_YER = 1;
    private const CUR_SAR = 2;

    private const USER_ACTOR = 1;
    private const AGENT = 1;
    private const WALLET = 1;

    private const SEG = 1;
    private const TRIP_0 = 1;
    private const TRIP_A = 2;
    private const TRIP_80 = 4;

    private const BOOKING_REFUND = 1;
    private const PAYMENT_REFUND = 1;

    public function run(PDO $pdo, BookingService $booking, PaymentService $payments): int
    {
        echo "== اختبار تكامل دورة الحياة المالية (E2E) ==\n";
        echo 'قاعدة الاختبار: ' . $pdo->query('SELECT DATABASE()')->fetchColumn() . "\n\n";

        $this->seed($pdo);

        $paidBookingId = $this->case1_bookingCreate($pdo);
        $this->case2_ticketDistribution($pdo);
        $this->case3_postPaymentLedger($pdo, $paidBookingId);
        $this->case4_reversePaymentLedger($pdo, $paidBookingId);
        $this->case5_refundFullFlow($pdo, $payments);
        $this->case6_relocateSettlement($pdo, $booking);
        $this->case7_fxGuardRejects($pdo);
        $this->case8_finalInvariants($pdo);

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

    private function scalar(PDO $pdo, string $sql, array $params = []): mixed
    {
        $stmt = $pdo->prepare($sql);
        $stmt->execute($params);
        return $stmt->fetchColumn();
    }

    /** @return array<string, mixed>|false */
    private function row(PDO $pdo, string $sql, array $params = []): array|false
    {
        $stmt = $pdo->prepare($sql);
        $stmt->execute($params);
        return $stmt->fetch();
    }

    private function booksBalance(PDO $pdo): float
    {
        return (float) $pdo->query('SELECT ROUND(COALESCE(SUM(debit_amount),0)-COALESCE(SUM(credit_amount),0),2) FROM account_transactions')->fetchColumn();
    }

    /** @return list<array<string,mixed>> */
    private function ledger(PDO $pdo, string $referenceType, int $referenceId): array
    {
        $stmt = $pdo->prepare('SELECT at.transaction_type, at.debit_amount, at.credit_amount, at.is_reversal, a.account_code FROM account_transactions at INNER JOIN accounts a ON a.id = at.account_id WHERE at.reference_type = :rt AND at.reference_id = :rid ORDER BY at.id');
        $stmt->execute(['rt' => $referenceType, 'rid' => $referenceId]);
        return $stmt->fetchAll();
    }

    private function passenger(int $n): array
    {
        return [
            'full_name_ar' => 'مسافر E2E ' . $n,
            'gender' => $n % 2 === 0 ? 'female' : 'male',
            'phone_country_code' => '+967',
            'phone' => '77001' . str_pad((string) $n, 5, '0', STR_PAD_LEFT),
            'passport_number' => 'E' . str_pad((string) $n, 8, '0', STR_PAD_LEFT),
            'birth_date' => '1990-01-0' . (($n % 9) + 1),
            'passport_issue_date' => '2020-01-0' . (($n % 9) + 1),
        ];
    }

    /** @return array{0:int,1:?string} */
    private function callBookingCreate(PDO $pdo, int $actor, int $tripId, int $segId, array $seatCodes, array $passengers, string $channel, float $discount): array
    {
        $stmt = $pdo->prepare('CALL sp_booking_create(:actor, :trip, :seg, :seats, :pax, :channel, :bank, :ref, :discount, @pb_id, @pb_err)');
        $stmt->bindValue(':actor', $actor, PDO::PARAM_INT);
        $stmt->bindValue(':trip', $tripId, PDO::PARAM_INT);
        $stmt->bindValue(':seg', $segId, PDO::PARAM_INT);
        $stmt->bindValue(':seats', json_encode(array_values($seatCodes)), PDO::PARAM_STR);
        $stmt->bindValue(':pax', json_encode(array_values($passengers), JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES), PDO::PARAM_STR);
        $stmt->bindValue(':channel', $channel, PDO::PARAM_STR);
        $stmt->bindValue(':bank', null, PDO::PARAM_NULL);
        $stmt->bindValue(':ref', '', PDO::PARAM_STR);
        $stmt->bindValue(':discount', $discount);
        $stmt->execute();
        while ($stmt->nextRowset()) {
        }
        $stmt->closeCursor();
        $out = $pdo->query('SELECT @pb_id AS booking_id, @pb_err AS err')->fetch();
        return [(int) ($out['booking_id'] ?? 0), isset($out['err']) && $out['err'] !== null ? (string) $out['err'] : null];
    }

    /** ترحيل قيد مزدوج عبر المحرك؛ يُعيد [debitTxId, creditTxId, error]. @return array{0:int,1:int,2:?string} */
    private function postEntry(PDO $pdo, int $currencyId, string $debitCode, string $debitName, string $debitType, string $creditCode, string $creditName, string $creditType, float $amount, string $txType, string $refType, int $refId, string $note): array
    {
        $stmt = $pdo->prepare('CALL sp_account_post_entry(:company, :cur, :dcode, :dname, :dtype, :ccode, :cname, :ctype, :amt, :ttype, :rtype, :rid, :note, :actor, @o_d, @o_c, @o_err)');
        $stmt->bindValue(':company', self::COMPANY, PDO::PARAM_INT);
        $stmt->bindValue(':cur', $currencyId, PDO::PARAM_INT);
        $stmt->bindValue(':dcode', $debitCode, PDO::PARAM_STR);
        $stmt->bindValue(':dname', $debitName, PDO::PARAM_STR);
        $stmt->bindValue(':dtype', $debitType, PDO::PARAM_STR);
        $stmt->bindValue(':ccode', $creditCode, PDO::PARAM_STR);
        $stmt->bindValue(':cname', $creditName, PDO::PARAM_STR);
        $stmt->bindValue(':ctype', $creditType, PDO::PARAM_STR);
        $stmt->bindValue(':amt', $amount);
        $stmt->bindValue(':ttype', $txType, PDO::PARAM_STR);
        $stmt->bindValue(':rtype', $refType, PDO::PARAM_STR);
        $stmt->bindValue(':rid', $refId, PDO::PARAM_INT);
        $stmt->bindValue(':note', $note, PDO::PARAM_STR);
        $stmt->bindValue(':actor', self::USER_ACTOR, PDO::PARAM_INT);
        $stmt->execute();
        while ($stmt->nextRowset()) {
        }
        $stmt->closeCursor();
        $out = $pdo->query('SELECT @o_d AS d, @o_c AS c, @o_err AS e')->fetch();
        return [(int) ($out['d'] ?? 0), (int) ($out['c'] ?? 0), isset($out['e']) && $out['e'] !== null && $out['e'] !== '' ? (string) $out['e'] : null];
    }

    // ------------------------------------------------------------------
    // الزرع
    // ------------------------------------------------------------------

    private function seed(PDO $pdo): void
    {
        if (($pdo->query('SELECT DATABASE()')->fetchColumn()) === 'rihla' && getenv('E2E_ALLOW_REAL_DB') !== '1') {
            throw new RuntimeException('يُرفض تشغيل اختبار E2E على قاعدة الإنتاج rihla (مرّر E2E_ALLOW_REAL_DB=1 للموافقة الصريحة).');
        }

        $tables = [
            'tickets', 'booking_passengers', 'booking_seats', 'booking_segments', 'bookings', 'payments', 'refunds',
            'account_transactions', 'accounts', 'agent_wallet_transactions', 'agent_wallets', 'agents',
            'user_roles', 'role_permissions', 'roles', 'permissions', 'users',
            'trip_seat_inventory', 'trip_segment_prices', 'trips', 'bus_seats', 'buses',
            'route_segments', 'route_stops', 'stations', 'routes', 'companies',
            'cities', 'countries', 'currencies', 'tax_settings', 'trip_display_settings',
            'payment_gateway_settings', 'audit_logs', 'notifications', 'reference_sequences',
            'booking_requests', 'invoices', 'exchange_rates',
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
        // العملة 2 (SAR) تُركت بلا سعر صرف لاختبار حراسة العملة الأجنبية.
        $pdo->exec("INSERT INTO currencies (id, code, name_ar, symbol_ar, decimal_places, is_default, is_active) VALUES
            (1,'YER','الريال اليمني','ر.ي',0,1,1),
            (2,'SAR','الريال السعودي','ر.س',2,0,1)");
        $pdo->exec("INSERT INTO companies (id, legal_name, trade_name, country_id, city_id, base_currency_id, status) VALUES
            (1,'شركة اختبار E2E','شركة اختبار E2E',1,1,1,'active')");

        $pdo->exec("INSERT INTO permissions (id, code, name_ar, module_code) VALUES
            (1,'create_booking','إنشاء حجز','bookings'),
            (15,'manage_agents','إدارة الوكلاء','agents')");
        $pdo->exec("INSERT INTO roles (id, code, name_ar, is_system) VALUES
            (2,'agent','وكيل',1),
            (3,'super_admin','مدير النظام',1)");
        $pdo->exec("INSERT INTO role_permissions (role_id, permission_id) VALUES (2,1)");

        $pdo->exec("INSERT INTO users (id, full_name, password_hash, status) VALUES
            (1,'وكيل اختبار E2E','x','active'),
            (2,'مدير اختبار E2E','x','active')");
        $pdo->exec("INSERT INTO user_roles (user_id, role_id, company_id) VALUES (1,2,NULL)");

        $pdo->exec("INSERT INTO agents (id, company_id, user_id, country_id, commission_type, commission_value, status, credit_enabled, block_at_minimum_balance) VALUES
            (1,1,1,1,'percentage',10.0000,'active',0,0)");
        $pdo->exec("INSERT INTO agent_wallets (id, agent_id, currency_id, balance, credit_limit, used_debt, minimum_balance) VALUES
            (1,1,1,10000000.00,0.00,0.00,0.00)");

        $pdo->exec("INSERT INTO routes (id, company_id, code, name_ar, route_type, journey_type, status) VALUES (1,1,'RT-E2E','خط اختبار E2E','normal','direct','active')");
        $pdo->exec("INSERT INTO stations (id, city_id, name_ar, is_active) VALUES (1,1,'محطة أ',1),(2,1,'محطة ب',1)");
        $pdo->exec("INSERT INTO route_stops (id, route_id, station_id, stop_order) VALUES (1,1,1,1),(2,1,2,2)");
        $pdo->exec("INSERT INTO route_segments (id, route_id, origin_stop_id, destination_stop_id, origin_order, destination_order, is_active) VALUES (1,1,1,2,1,2,1)");

        $pdo->exec("INSERT INTO buses (id, company_id, name_ar, bus_number, plate_number, seat_count, status) VALUES (1,1,'باص E2E','BUS-E2E','PLATE-E2E',8,'active')");
        $pdo->exec("INSERT INTO bus_seats (id, bus_id, seat_code, seat_row, column_code, is_active) VALUES
            (1,1,'A1',1,'A',1),(2,1,'A2',1,'B',1),(3,1,'A3',1,'C',1),(4,1,'A4',1,'D',1),
            (5,1,'A5',2,'A',1),(6,1,'A6',2,'B',1),(7,1,'A7',2,'C',1),(8,1,'A8',2,'D',1)");

        $pdo->exec("INSERT INTO trips (id, company_id, route_id, bus_id, trip_number, departure_at, arrival_at, status, seat_count) VALUES
            (1,1,1,1,'TRIP-0','2027-07-01 08:00:00','2027-07-01 16:00:00','open',8),
            (2,1,1,1,'TRIP-A','2027-07-02 08:00:00','2027-07-02 16:00:00','open',8),
            (4,1,1,1,'TRIP-80','2027-07-04 08:00:00','2027-07-04 16:00:00','open',8)");
        $pdo->exec("INSERT INTO trip_segment_prices (trip_id, route_segment_id, currency_id, company_amount, amount) VALUES
            (1,1,1,50000.00,70000.00),
            (2,1,1,50000.00,70000.00),
            (4,1,1,60000.00,80000.00)");
        foreach ([1, 2, 4] as $trip) {
            for ($seat = 1; $seat <= 8; $seat++) {
                $pdo->exec("INSERT INTO trip_seat_inventory (trip_id, bus_seat_id, is_available) VALUES ({$trip},{$seat},1)");
            }
        }

        $pdo->exec("INSERT INTO tax_settings (id, vat_enabled, vat_rate, tax_label_ar, invoice_mode, zatca_integration_enabled) VALUES (1,0,NULL,NULL,'none',0)");
        $pdo->exec("INSERT INTO trip_display_settings (id, show_company_cost, show_available_seats, show_bookings_button, show_agent_commission, show_price_change_badge, allow_agent_payment, allow_company_payment, allow_bank_transfer, hold_minutes) VALUES (1,0,1,1,1,0,1,1,1,30)");

        // حجز مدفوع + دفعة بمعرّف مزود لحالة الاسترداد (FIN-REF-01).
        $pdo->exec("INSERT INTO bookings (id, booking_number, company_id, trip_id, created_by_user_id, source, currency_id, subtotal_amount, total_amount, exchange_rate_used, status, payment_status, held_until) VALUES
            (1,'BK-E2E-1',1,1,1,'website',1,70000.00,70000.00,1.00000000,'confirmed','paid',NOW())");
        $pdo->exec("INSERT INTO payments (id, booking_id, currency_id, amount, payment_method, payment_channel, gateway_provider, provider_payment_id, provider_status, status, internal_state, gateway_environment) VALUES
            (1,1,1,70000.00,'card','moyasar','moyasar','pay_e2e_0001','paid','completed','paid','sandbox')");

        $gatewayBaseUrl = (string) getenv('E2E_GATEWAY_BASE_URL');
        $secret = SecretVault::encrypt('sk_test_e2e_1234567890');
        $configJson = json_encode(['base_url' => $gatewayBaseUrl], JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
        $stmt = $pdo->prepare("INSERT INTO payment_gateway_settings (provider_code, provider_name, payment_type, country_code, sort_order, environment, display_name_ar, display_name_en, description, is_enabled, public_key, secret_ciphertext, config_json) VALUES ('moyasar','Moyasar','gateway','SA',1,'sandbox','موياسر','Moyasar','بوابة اختبار وهمية',1,'pk_test_e2e',:secret,:config)");
        $stmt->execute(['secret' => $secret, 'config' => $configJson]);

        echo "  [seed] تم زرع بيانات اختبار E2E الوهمية\n\n";
    }

    // ------------------------------------------------------------------
    // الحالات
    // ------------------------------------------------------------------

    private function case1_bookingCreate(PDO $pdo): int
    {
        echo "1) إنشاء حجز وكيل بخصم 500 (عمولة 10% على ربح 20,000)\n";
        [$bid, $err] = $this->callBookingCreate($pdo, self::USER_ACTOR, self::TRIP_0, self::SEG, ['A1'], [$this->passenger(1)], 'agent', 500.0);
        $this->assert('نجح إنشاء الحجز', $bid > 0 && $err === null, 'error=' . (string) $err);
        if ($bid < 1) {
            echo "\n";
            return 0;
        }
        $b = $this->row($pdo, 'SELECT * FROM bookings WHERE id = :id', ['id' => $bid]);
        $this->assertMoney('subtotal_amount = 70,000.00', (float) $b['subtotal_amount'], 70000.00);
        $this->assertMoney('discount_amount = 500.00', (float) $b['discount_amount'], 500.00);
        $this->assertMoney('total_amount = 69,500.00', (float) $b['total_amount'], 69500.00);
        $this->assertMoney('commission_original_amount = 2,000.00', (float) $b['commission_original_amount'], 2000.00);
        $this->assertMoney('commission_amount = 1,500.00', (float) $b['commission_amount'], 1500.00);
        $this->assertMoney('company_payable_amount = 50,000.00', (float) $b['company_payable_amount'], 50000.00);
        $this->assertMoney('platform_commission_amount = 18,000.00', (float) $b['platform_commission_amount'], 18000.00);
        echo "\n";
        return $bid;
    }

    private function case2_ticketDistribution(PDO $pdo): void
    {
        echo "2) إصدار التذاكر لحجز (2 مسافرين) عبر sp_booking_issue_tickets\n";
        [$bid, $err] = $this->callBookingCreate($pdo, self::USER_ACTOR, self::TRIP_0, self::SEG, ['A2', 'A3'], [$this->passenger(2), $this->passenger(3)], 'company', 0.0);
        $this->assert('نجح إنشاء الحجز (قناة company)', $bid > 0 && $err === null, 'error=' . (string) $err);
        if ($bid < 1) {
            echo "\n";
            return;
        }
        $total = (float) $this->scalar($pdo, 'SELECT total_amount FROM bookings WHERE id = :id', ['id' => $bid]);
        $pdo->prepare('CALL sp_booking_issue_tickets(:booking_id, :actor)')->execute(['booking_id' => $bid, 'actor' => self::USER_ACTOR]);
        $row = $pdo->query('SELECT COUNT(*) AS c, COALESCE(SUM(amount),0) AS s FROM tickets WHERE booking_id = ' . $bid)->fetch();
        echo '  [data] total=' . number_format($total, 2, '.', '') . ' ticket_count=' . $row['c'] . ' sum=' . number_format((float) $row['s'], 2, '.', '') . "\n";
        $this->assert('عدد التذاكر = 2', (int) $row['c'] === 2, 'count=' . $row['c']);
        $this->assertMoney('SUM(tickets.amount) = الإجمالي', (float) $row['s'], $total);
        echo "\n";
    }

    private function case3_postPaymentLedger(PDO $pdo, int $bookingId): void
    {
        echo "3) ترحيل قيد دفع مزدوج (مدين متحصلات العملاء / دائن إيرادات الخدمة)\n";
        if ($bookingId < 1) {
            $this->assert('يتطلب حجزًا صالحًا من الحالة 1', false);
            echo "\n";
            return;
        }
        $amount = 69500.00;
        [$d, $c, $err] = $this->postEntry($pdo, self::CUR_YER, 'customer_collections', 'متحصلات العملاء', 'asset', 'service_revenue', 'إيرادات الخدمة', 'income', $amount, 'booking_payment', 'booking', $bookingId, 'قيد دفع اختبار E2E');
        $this->assert('رُحّل القيد بلا خطأ', $err === null && $d > 0 && $c > 0, 'err=' . (string) $err);
        $rows = $this->ledger($pdo, 'booking', $bookingId);
        echo '  [data] ledger_rows=' . count($rows) . ' books_balance=' . number_format($this->booksBalance($pdo), 2, '.', '') . "\n";
        $this->assert('صفّان في الدفتر (مدين + دائن)', count($rows) === 2, 'rows=' . count($rows));
        $this->assertMoney('الدفاتر متوازنة بعد القيد', $this->booksBalance($pdo), 0.00);
        echo "\n";
    }

    private function case4_reversePaymentLedger(PDO $pdo, int $bookingId): void
    {
        echo "4) عكس قيد الدفع بالمرجع (sp_account_reverse_by_reference)\n";
        if ($bookingId < 1) {
            $this->assert('يتطلب حجزًا صالحًا من الحالة 1', false);
            echo "\n";
            return;
        }
        $stmt = $pdo->prepare('CALL sp_account_reverse_by_reference(:rt, :rid, :actor, :reason, @o_cnt, @o_err)');
        $stmt->bindValue(':rt', 'booking', PDO::PARAM_STR);
        $stmt->bindValue(':rid', $bookingId, PDO::PARAM_INT);
        $stmt->bindValue(':actor', self::USER_ACTOR, PDO::PARAM_INT);
        $stmt->bindValue(':reason', 'عكس قيد دفع اختبار E2E', PDO::PARAM_STR);
        $stmt->execute();
        while ($stmt->nextRowset()) {
        }
        $stmt->closeCursor();
        $out = $pdo->query('SELECT @o_cnt AS cnt, @o_err AS e')->fetch();
        $reversed = (int) $this->scalar($pdo, 'SELECT COUNT(*) FROM account_transactions WHERE reference_type = :rt AND reference_id = :rid AND is_reversal = 1', ['rt' => 'booking', 'rid' => $bookingId]);
        echo '  [data] reversed_out=' . (int) ($out['cnt'] ?? 0) . ' reversal_rows=' . $reversed . ' books_balance=' . number_format($this->booksBalance($pdo), 2, '.', '') . "\n";
        $this->assert('العكس نُفِّذ (count > 0)', (int) ($out['cnt'] ?? 0) > 0, 'err=' . (string) ($out['e'] ?? ''));
        $this->assert('يوجد صفّان عكسيان', $reversed === 2, 'rows=' . $reversed);
        $this->assertMoney('الدفاتر متوازنة بعد العكس', $this->booksBalance($pdo), 0.00);
        echo "\n";
    }

    private function case5_refundFullFlow(PDO $pdo, PaymentService $payments): void
    {
        echo "5) استرداد كامل عبر بوابة وهمية (PaymentService::refund)\n";
        $actor = ['id' => self::USER_ACTOR];
        $result = $payments->refund($actor, self::PAYMENT_REFUND, null, 'استرداد E2E كامل', 'E2E-REFUND-1');
        $refundId = (int) $result['refund_id'];
        $refund = $this->row($pdo, 'SELECT * FROM refunds WHERE id = :id', ['id' => $refundId]);
        $payment = $this->row($pdo, 'SELECT internal_state FROM payments WHERE id = :id', ['id' => self::PAYMENT_REFUND]);
        $rows = $this->ledger($pdo, 'refund', $refundId);
        echo '  [data] refund_status=' . (string) ($refund['status'] ?? '') . ' payment=' . (string) ($payment['internal_state'] ?? '') . ' ledger_rows=' . count($rows) . "\n";
        $this->assert('حالة الاسترداد = completed', (string) ($refund['status'] ?? '') === 'completed', 'status=' . (string) ($refund['status'] ?? ''));
        $this->assertMoney('صافي الاسترداد = 70,000.00', (float) ($refund['net_refund_amount'] ?? 0), 70000.00);
        $this->assert('صفّان في قيد الاسترداد', count($rows) === 2, 'rows=' . count($rows));
        $this->assertMoney('الدفاتر متوازنة بعد الاسترداد', $this->booksBalance($pdo), 0.00);
        echo "\n";
    }

    private function case6_relocateSettlement(PDO $pdo, BookingService $booking): void
    {
        echo "6) نقل الحجز إلى رحلة أغلى (70,000 → 80,000) وقيد تسوية\n";
        [$bid, $err] = $this->callBookingCreate($pdo, self::USER_ACTOR, self::TRIP_A, self::SEG, ['A4'], [$this->passenger(4)], 'agent', 0.0);
        $this->assert('نجح إنشاء الحجز على TRIP-A', $bid > 0 && $err === null, 'error=' . (string) $err);
        if ($bid < 1) {
            echo "\n";
            return;
        }
        $balBefore = (float) $this->scalar($pdo, 'SELECT balance FROM agent_wallets WHERE id = :id', ['id' => self::WALLET]);

        $pdo->beginTransaction();
        $booking->relocateBooking($pdo, $bid, self::TRIP_80, self::SEG, ['A1'], 1, 'E2E-RELOCATE-1');
        $pdo->commit();

        $settlement = $this->row($pdo, "SELECT * FROM agent_wallet_transactions WHERE booking_id = :b AND transaction_type = 'settlement' AND reversal_of_transaction_id IS NULL ORDER BY id DESC", ['b' => $bid]);
        $balAfter = (float) $this->scalar($pdo, 'SELECT balance FROM agent_wallets WHERE id = :id', ['id' => self::WALLET]);
        $ledger = $settlement !== false ? $this->ledger($pdo, 'relocate_settlement', (int) $settlement['id']) : [];
        echo '  [data] settlements=' . ($settlement !== false ? 1 : 0) . ' wallet: ' . number_format($balBefore, 2, '.', '') . ' → ' . number_format($balAfter, 2, '.', '') . ' ledger_rows=' . count($ledger) . "\n";
        $this->assert('توجد حركة تسوية واحدة', $settlement !== false);
        $this->assertMoney('خصم الفرق (10,000)', $balBefore - $balAfter, 10000.00);
        $this->assert('قيد التسوية مُرحَّل (صفّان)', count($ledger) === 2, 'rows=' . count($ledger));
        $this->assertMoney('الدفاتر متوازنة بعد النقل', $this->booksBalance($pdo), 0.00);
        echo "\n";
    }

    private function case7_fxGuardRejects(PDO $pdo): void
    {
        echo "7) حراسة سعر الصرف: رفض قيد بعملة أجنبية (SAR) بلا سعر\n";
        // لا يوجد سعر صرف للعملة 2، لذا يجب أن يرفض المحرك القيد.
        [, , $err] = $this->postEntry($pdo, self::CUR_SAR, 'cash', 'نقدية', 'asset', 'service_revenue', 'إيرادات الخدمة', 'income', 1000.00, 'fx_guard_test', 'e2e_fx', 999, 'قيد بعملة بلا سعر');
        echo '  [data] error=' . (string) $err . "\n";
        $this->assert('رُفض القيد لغياب سعر الصرف', $err !== null && str_contains($err, 'EXCHANGE_RATE_MISSING'), 'err=' . (string) $err);
        $fxBase = (float) $this->scalar($pdo, 'SELECT fn_company_exchange_rate(1, 1)');
        $fxForeign = $this->scalar($pdo, 'SELECT fn_company_exchange_rate(1, 2)');
        $this->assertMoney('سعر عملة الأساس = 1.00000000', $fxBase, 1.0);
        $this->assert('سعر العملة الأجنبية بلا سعر = NULL', $fxForeign === null, 'value=' . var_export($fxForeign, true));
        echo "\n";
    }

    private function case8_finalInvariants(PDO $pdo): void
    {
        echo "8) الثوابت النهائية للدفاتر والحسابات\n";
        $balance = $this->booksBalance($pdo);
        $this->assertMoney('توازن الدفاتر العام = 0.00', $balance, 0.00);

        $mismatch = (int) $pdo->query('SELECT COUNT(*) FROM accounts a LEFT JOIN (SELECT account_id, SUM(debit_amount)-SUM(credit_amount) AS net FROM account_transactions GROUP BY account_id) t ON t.account_id = a.id WHERE ABS(a.current_balance - COALESCE(t.net,0)) > 0.009')->fetchColumn();
        $this->assert('كل حساب مطابق لمجموع حركاته', $mismatch === 0, 'mismatch=' . $mismatch);

        $badIntegrity = (int) $pdo->query("SELECT COUNT(*) FROM v_accounting_integrity WHERE severity <> 'ok'")->fetchColumn();
        $this->assert('v_accounting_integrity كله ok', $badIntegrity === 0, 'bad=' . $badIntegrity);

        $dupKeys = (int) $pdo->query('SELECT COUNT(*) FROM (SELECT entry_key FROM account_transactions WHERE entry_key IS NOT NULL GROUP BY entry_key HAVING COUNT(*) > 1) x')->fetchColumn();
        $this->assert('لا مفاتيح قيد مكررة', $dupKeys === 0, 'dup=' . $dupKeys);

        $orphanReversals = (int) $pdo->query('SELECT COUNT(*) FROM account_transactions r WHERE r.is_reversal = 1 AND (r.reversal_of_id IS NULL OR NOT EXISTS (SELECT 1 FROM account_transactions o WHERE o.id = r.reversal_of_id))')->fetchColumn();
        $this->assert('لا قيود عكسية يتيمة', $orphanReversals === 0, 'orphan=' . $orphanReversals);

        $alloc = (int) $pdo->query('SELECT COUNT(*) FROM (SELECT t.booking_id FROM tickets t JOIN bookings b ON b.id = t.booking_id GROUP BY t.booking_id, b.total_amount HAVING ABS(SUM(t.amount) - b.total_amount) > 0.009) x')->fetchColumn();
        $this->assert('لا حجوزات بمجموع تذاكر مخالف', $alloc === 0, 'mismatch=' . $alloc);
        echo "\n";
    }
}

// ---------------------------------------------------------------------------
// التشغيل
// ---------------------------------------------------------------------------

$database = new Database(E2E_DB);
$pdo = $database->pdo();
$pdo->exec('SET FOREIGN_KEY_CHECKS=0');
$pdo->exec('SET SESSION sql_mode = ""');

$port = e2e_free_port();
[$gatewayProcess, $port] = e2e_start_gateway($port);
putenv('E2E_GATEWAY_BASE_URL=http://127.0.0.1:' . $port . '/v1');
$_ENV['E2E_GATEWAY_BASE_URL'] = 'http://127.0.0.1:' . $port . '/v1';

$exitCode = 0;
try {
    $bookingService = new BookingService($database, 30);
    $paymentService = new PaymentService($database, ['environment' => 'local']);
    $exitCode = (new E2ELifecycleRunner())->run($pdo, $bookingService, $paymentService);
} catch (Throwable $exception) {
    echo "\n[ERROR] فشل تشغيل اختبار E2E: " . $exception->getMessage() . "\n";
    echo $exception->getTraceAsString() . "\n";
    $exitCode = 2;
} finally {
    e2e_stop_gateway($gatewayProcess);
}

exit($exitCode);
