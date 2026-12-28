<?php

declare(strict_types=1);

/**
 * اختبارات P1 الفعلية لإصلاح المشكلات المالية للوكلاء والحجوزات (المرحلة P3 — التحقق).
 *
 * تُشغَّل على قاعدة اختبار منفصلة (rihla_test_p1) منسوخة الهيكل + الإجراءات المُصلَحة فقط،
 * فارغة من البيانات (لا بيانات عملاء حقيقية). تُزرع فيها بيانات وهمية بالكامل.
 *
 * تغطّي 12 حالة:
 *   1)  sp_booking_create مع خصم وكيل → أعمدة الحجز (discount/commission_original/company_payable/platform).
 *   2)  sp_booking_create بلا خصم → العمولة الأصلية = النهائية، ومستحق الشركة لا يتأثّر.
 *   3)  توزيع قيمة الحجز على التذاكر: SUM(tickets.amount) = bookings.total_amount تمامًا (لا مضاعفة).
 *   4)  عكس حركة خصم من الرصيد (booking) واستعادة الرصيد.
 *   5)  عكس حركة على الحد الائتماني (credit_usage) واستعادة المديونية بلا خصم مزدوج للعمولة.
 *   6)  relocateBooking بتغيير موعد فقط (نفس السعر) → لا حركة settlement جديدة.
 *   7)  relocateBooking إلى رحلة بسعر 80,000 → فرق صافي موجب (خصم إضافي).
 *   8)  relocateBooking إلى رحلة بسعر 60,000 → فرق صافي سالب (استرداد).
 *   9)  relocateBooking إلى رحلة بعملة مختلفة → رفض CURRENCY_MISMATCH.
 *   10) idempotency: استدعاء relocateBooking مرتين بنفس المفتاح → حركة settlement واحدة فقط.
 *   11) غياب المحفظة → رفض WALLET_NOT_FOUND (لا إسقاط صامت).
 *   12) AgentService::updateCredit/deleteCredit → عكس موثّق لا يعدّل/يحذف الأصلية، والعكس المزدوج مرفوض.
 *
 * الحالات 9 و11 (وقسم العكس المزدوج من 12) ينهيها Response::error بعملية exit، لذا تُنفَّذ
 * في عمليات PHP فرعية (sub-process) عبر shell_exec، ويُقرأ رمز الخطأ من مخرجاتها.
 *
 * التشغيل من جذر المشروع:
 *   C:\xampp\php\php.exe tests\p1_agent_financial_test.php
 */

use App\Classes\Database;
use App\Includes\AgentService;
use App\Includes\BookingService;

const P1_APP_ROOT = __DIR__ . '/..';

spl_autoload_register(static function (string $class): void {
    $prefixes = [
        'App\\Classes\\' => P1_APP_ROOT . '/classes/',
        'App\\Includes\\' => P1_APP_ROOT . '/includes/',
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

const P1_DB = [
    'host' => '127.0.0.1',
    'port' => 3307,
    'name' => 'rihla_test_p1',
    'username' => 'root',
    'password' => '738155',
    'charset' => 'utf8mb4',
];

/**
 * وضع العملية الفرعية: يُشغَّل لإجراء عملية يستدعي فيها الكود Response::error (الذي ينفّذ exit)،
 * فتُقرأ مخرجاتها (JSON) من العملية الأم لالتقاط رمز الخطأ.
 *
 * @param list<string> $args
 */
function p1_run_sub(array $args): int
{
    $sub = (string) ($args[0] ?? '');
    $database = new Database(P1_DB);
    $pdo = $database->pdo();
    $pdo->exec('SET FOREIGN_KEY_CHECKS=0');
    $pdo->exec('SET SESSION sql_mode = ""');

    if ($sub === 'double_reversal') {
        $agentId = (int) ($args[1] ?? 0);
        $txId = (int) ($args[2] ?? 0);
        $service = new AgentService($database);
        $actor = ['id' => 4, 'permissions' => ['manage_agents'], 'roles' => ['super_admin'], 'company_id' => null];
        $service->deleteCredit($actor, $agentId, $txId); // قد يستدعي Response::error ثم exit
        echo json_encode(['ok' => true, 'subcase' => $sub], JSON_UNESCAPED_UNICODE);
        return 0;
    }

    if ($sub === 'currency_mismatch' || $sub === 'wallet_not_found') {
        $bookingId = (int) ($args[1] ?? 0);
        $tripId = (int) ($args[2] ?? 0);
        $segId = (int) ($args[3] ?? 0);
        $seat = (string) ($args[4] ?? '');
        $service = new BookingService($database, 30);
        $service->relocateBooking($pdo, $bookingId, $tripId, $segId, [$seat], 1, null); // قد يستدعي Response::error ثم exit
        echo json_encode(['ok' => true, 'subcase' => $sub], JSON_UNESCAPED_UNICODE);
        return 0;
    }

    echo json_encode(['ok' => false, 'subcase' => $sub, 'message' => 'unknown subcase'], JSON_UNESCAPED_UNICODE);
    return 2;
}

if (($argv[1] ?? '') === '--sub') {
    exit(p1_run_sub(array_slice($argv, 2)));
}

final class P1TestRunner
{
    private int $passed = 0;
    /** @var list<string> */
    private array $failures = [];

    private const CUR_YER = 1;
    private const CUR_SAR = 2;

    private const USER_ACTOR = 1;
    private const USER_NO_WALLET = 2;
    private const USER_CASE12 = 3;

    private const AGENT_MAIN = 1;
    private const AGENT_NO_WALLET = 2;
    private const AGENT_CASE12 = 3;

    private const WALLET_MAIN = 1;
    private const WALLET_CASE12 = 2;
    private const WALLET_CASE4 = 3;
    private const WALLET_CASE5 = 4;

    private const TRIP0 = 1;
    private const TRIP_A = 2;
    private const TRIP_B = 3;
    private const TRIP_80 = 4;
    private const TRIP_60 = 5;
    private const TRIP_CUR = 6;
    private const TRIP_80B = 7;
    private const TRIP_80C = 8;
    private const TRIP_70 = 9;

    private const SEG = 1;

    public function run(PDO $pdo, BookingService $booking, AgentService $agent): int
    {
        echo "== اختبارات P1 — التحقق من الإصلاحات المالية للوكلاء والحجوزات ==\n";
        echo 'قاعدة الاختبار: ' . $pdo->query('SELECT DATABASE()')->fetchColumn() . "\n\n";

        $this->seed($pdo);

        $this->case1_discountApplied($pdo);
        $this->case2_noDiscount($pdo);
        $this->case3_ticketDistribution($pdo);
        $this->case4_reverseDeduction($pdo, $booking);
        $this->case5_reverseCreditUsage($pdo, $booking);
        $this->case6_relocateNoPriceChange($pdo, $booking);
        $this->case7_relocatePriceIncrease($pdo, $booking);
        $this->case8_relocatePriceDecrease($pdo, $booking);
        $this->case9_currencyMismatch($pdo);
        $this->case10_idempotency($pdo, $booking);
        $this->case11_walletNotFound($pdo);
        $this->case12_agentServiceReversal($pdo, $agent);

        echo "\n== الملخّص ==\n";
        echo "  نجحت: {$this->passed}\n";
        echo '  فشلت: ' . count($this->failures) . "\n";
        foreach ($this->failures as $failure) {
            echo "    - {$failure}\n";
        }
        return $this->failures === [] ? 0 : 1;
    }

    // ------------------------------------------------------------------
    // أدوات تأكيد ومساعدة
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

    private function insertReturningId(PDO $pdo, string $sql): int
    {
        $pdo->exec($sql);
        return (int) $pdo->lastInsertId();
    }

    /** @return array<string, mixed>|false */
    private function booking(PDO $pdo, int $id): array|false
    {
        $stmt = $pdo->prepare('SELECT * FROM bookings WHERE id = :id');
        $stmt->execute(['id' => $id]);
        return $stmt->fetch();
    }

    private function walletBalance(PDO $pdo, int $walletId): float
    {
        $stmt = $pdo->prepare('SELECT balance FROM agent_wallets WHERE id = :id');
        $stmt->execute(['id' => $walletId]);
        return (float) $stmt->fetchColumn();
    }

    private function walletDebt(PDO $pdo, int $walletId): float
    {
        $stmt = $pdo->prepare('SELECT used_debt FROM agent_wallets WHERE id = :id');
        $stmt->execute(['id' => $walletId]);
        return (float) $stmt->fetchColumn();
    }

    /** @return list<array<string, mixed>> */
    private function settlements(PDO $pdo, int $bookingId): array
    {
        $stmt = $pdo->prepare("SELECT * FROM agent_wallet_transactions WHERE booking_id = :b AND transaction_type = 'settlement' AND reversal_of_transaction_id IS NULL ORDER BY id");
        $stmt->execute(['b' => $bookingId]);
        return $stmt->fetchAll();
    }

    /**
     * قيود الدفتر المرتبطة بمرجع معيّن (FIN-REL-01): تُعيد صفوف account_transactions مع رمز الحساب.
     *
     * @return list<array<string, mixed>>
     */
    private function ledgerEntries(PDO $pdo, string $referenceType, int $referenceId): array
    {
        $stmt = $pdo->prepare('SELECT at.transaction_type, at.debit_amount, at.credit_amount, a.account_code FROM account_transactions at INNER JOIN accounts a ON a.id = at.account_id WHERE at.reference_type = :rt AND at.reference_id = :rid ORDER BY at.id');
        $stmt->execute(['rt' => $referenceType, 'rid' => $referenceId]);
        return $stmt->fetchAll();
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
        $row = $pdo->query('SELECT @pb_id AS booking_id, @pb_err AS err')->fetch();
        return [(int) ($row['booking_id'] ?? 0), isset($row['err']) && $row['err'] !== null ? (string) $row['err'] : null];
    }

    /** @return array<string, mixed> */
    private function passenger(int $n): array
    {
        return [
            'full_name_ar' => 'مسافر اختبار ' . $n,
            'gender' => $n % 2 === 0 ? 'female' : 'male',
            'phone_country_code' => '+967',
            'phone' => '77000' . str_pad((string) $n, 5, '0', STR_PAD_LEFT),
            'passport_number' => 'P' . str_pad((string) $n, 8, '0', STR_PAD_LEFT),
            'birth_date' => '1990-01-0' . (($n % 9) + 1),
            'passport_issue_date' => '2020-01-0' . (($n % 9) + 1),
        ];
    }

    /**
     * يُشغّل عملية PHP فرعية ويُعيد رمز الخطأ المُلتقَط من مخرجاتها (أو null).
     */
    private function runSubAndGetError(array $args): ?string
    {
        $command = escapeshellarg(PHP_BINARY) . ' ' . escapeshellarg(__FILE__) . ' --sub '
            . implode(' ', array_map('escapeshellarg', $args)) . ' 2>&1';
        $output = (string) shell_exec($command);
        echo '  [sub:' . ($args[0] ?? '') . '] output: ' . trim(preg_replace('/\s+/', ' ', $output)) . "\n";
        if (preg_match('/"error_code"\s*:\s*"([A-Z_]+)"/', $output, $m) === 1) {
            return $m[1];
        }
        return null;
    }

    // ------------------------------------------------------------------
    // الزرع
    // ------------------------------------------------------------------

    private function seed(PDO $pdo): void
    {
        $tables = [
            'tickets', 'booking_passengers', 'booking_seats', 'booking_segments', 'bookings', 'payments',
            'agent_commissions', 'agent_wallet_transactions', 'agent_wallets', 'agents',
            'user_roles', 'role_permissions', 'roles', 'permissions', 'users',
            'trip_seat_inventory', 'trip_segment_prices', 'trips', 'bus_seats', 'buses',
            'route_segments', 'route_stops', 'stations', 'routes', 'companies',
            'cities', 'countries', 'currencies', 'tax_settings', 'trip_display_settings',
            'audit_logs', 'notifications', 'reference_sequences', 'invoices', 'booking_requests',
            'account_transactions', 'accounts',
        ];
        foreach ($tables as $table) {
            try {
                $pdo->exec("TRUNCATE TABLE `{$table}`");
            } catch (\Throwable) {
                // جدول غير موجود في هذه النسخة — يُتجاهل.
            }
        }

        $pdo->exec("INSERT INTO countries (id, code, name_ar, phone_code, is_active) VALUES (1,'YE','اليمن','+967',1)");
        $pdo->exec("INSERT INTO cities (id, country_id, name_ar, is_active) VALUES (1,1,'صنعاء',1)");
        $pdo->exec("INSERT INTO currencies (id, code, name_ar, symbol_ar, decimal_places, is_default, is_active) VALUES
            (1,'YER','الريال اليمني','ر.ي',0,1,1),
            (2,'SAR','الريال السعودي','ر.س',2,0,1)");
        $pdo->exec("INSERT INTO companies (id, legal_name, trade_name, country_id, city_id, base_currency_id, status) VALUES
            (1,'شركة اختبار P1','شركة اختبار P1',1,1,1,'active')");

        $pdo->exec("INSERT INTO permissions (id, code, name_ar, module_code) VALUES
            (1,'create_booking','إنشاء حجز','bookings'),
            (15,'manage_agents','إدارة الوكلاء','agents')");
        $pdo->exec("INSERT INTO roles (id, code, name_ar, is_system) VALUES
            (2,'agent','وكيل',1),
            (3,'super_admin','مدير النظام',1)");
        $pdo->exec("INSERT INTO role_permissions (role_id, permission_id) VALUES (2,1)");

        $pdo->exec("INSERT INTO users (id, full_name, password_hash, status) VALUES
            (1,'وكيل اختبار رئيسي','x','active'),
            (2,'وكيل بلا محفظة','x','active'),
            (3,'وكيل شحن اختبار','x','active'),
            (4,'مدير اختبار','x','active'),
            (5,'وكيل عكس رصيد','x','active'),
            (6,'وكيل عكس ائتمان','x','active')");
        $pdo->exec("INSERT INTO user_roles (user_id, role_id, company_id) VALUES
            (1,2,NULL),(2,2,NULL),(3,2,NULL)");

        $pdo->exec("INSERT INTO agents (id, company_id, user_id, country_id, commission_type, commission_value, status, credit_enabled, block_at_minimum_balance) VALUES
            (1,1,1,1,'percentage',10.0000,'active',0,0),
            (2,1,2,1,'fixed',0.0000,'active',0,0),
            (3,1,3,1,'percentage',10.0000,'active',0,0),
            (4,1,5,1,'percentage',10.0000,'active',0,0),
            (5,1,6,1,'percentage',10.0000,'active',0,0)");

        $pdo->exec("INSERT INTO agent_wallets (id, agent_id, currency_id, balance, credit_limit, used_debt, minimum_balance) VALUES
            (1,1,1,10000000.00,0.00,0.00,0.00),
            (2,3,1,0.00,0.00,0.00,0.00),
            (3,4,1,0.00,0.00,0.00,0.00),
            (4,5,1,0.00,0.00,0.00,0.00)");

        $pdo->exec("INSERT INTO routes (id, company_id, code, name_ar, route_type, journey_type, status) VALUES (1,1,'RT-1','خط اختبار','normal','direct','active')");
        $pdo->exec("INSERT INTO stations (id, city_id, name_ar, is_active) VALUES (1,1,'محطة أ',1),(2,1,'محطة ب',1)");
        $pdo->exec("INSERT INTO route_stops (id, route_id, station_id, stop_order) VALUES (1,1,1,1),(2,1,2,2)");
        $pdo->exec("INSERT INTO route_segments (id, route_id, origin_stop_id, destination_stop_id, origin_order, destination_order, is_active) VALUES (1,1,1,2,1,2,1)");

        $pdo->exec("INSERT INTO buses (id, company_id, name_ar, bus_number, plate_number, seat_count, status) VALUES (1,1,'باص اختبار','BUS-1','PLATE-1',8,'active')");
        $pdo->exec("INSERT INTO bus_seats (id, bus_id, seat_code, seat_row, column_code, is_active) VALUES
            (1,1,'A1',1,'A',1),(2,1,'A2',1,'B',1),(3,1,'A3',1,'C',1),(4,1,'A4',1,'D',1),
            (5,1,'A5',2,'A',1),(6,1,'A6',2,'B',1),(7,1,'A7',2,'C',1),(8,1,'A8',2,'D',1)");

        $pdo->exec("INSERT INTO trips (id, company_id, route_id, bus_id, trip_number, departure_at, arrival_at, status, seat_count) VALUES
            (1,1,1,1,'TRIP-0','2027-06-01 08:00:00','2027-06-01 16:00:00','open',8),
            (2,1,1,1,'TRIP-A','2027-06-02 08:00:00','2027-06-02 16:00:00','open',8),
            (3,1,1,1,'TRIP-B','2027-06-03 08:00:00','2027-06-03 16:00:00','open',8),
            (4,1,1,1,'TRIP-80','2027-06-04 08:00:00','2027-06-04 16:00:00','open',8),
            (5,1,1,1,'TRIP-60','2027-06-05 08:00:00','2027-06-05 16:00:00','open',8),
            (6,1,1,1,'TRIP-CUR','2027-06-06 08:00:00','2027-06-06 16:00:00','open',8),
            (7,1,1,1,'TRIP-80B','2027-06-07 08:00:00','2027-06-07 16:00:00','open',8),
            (8,1,1,1,'TRIP-80C','2027-06-08 08:00:00','2027-06-08 16:00:00','open',8),
            (9,1,1,1,'TRIP-70','2027-06-09 08:00:00','2027-06-09 16:00:00','open',8)");

        $pdo->exec("INSERT INTO trip_segment_prices (trip_id, route_segment_id, currency_id, company_amount, amount) VALUES
            (1,1,1,50000.00,70000.00),
            (2,1,1,50000.00,70000.00),
            (3,1,1,50000.00,70000.00),
            (4,1,1,60000.00,80000.00),
            (5,1,1,40000.00,60000.00),
            (6,1,2,50000.00,70000.00),
            (7,1,1,60000.00,80000.00),
            (8,1,1,60000.00,80000.00),
            (9,1,1,50000.00,70000.00)");

        for ($trip = 1; $trip <= 9; $trip++) {
            for ($seat = 1; $seat <= 8; $seat++) {
                $pdo->exec("INSERT INTO trip_seat_inventory (trip_id, bus_seat_id, is_available) VALUES ({$trip},{$seat},1)");
            }
        }

        $pdo->exec("INSERT INTO tax_settings (id, vat_enabled, vat_rate, tax_label_ar, invoice_mode, zatca_integration_enabled) VALUES (1,0,NULL,NULL,'none',0)");
        $pdo->exec("INSERT INTO trip_display_settings (id, show_company_cost, show_available_seats, show_bookings_button, show_agent_commission, show_price_change_badge, allow_agent_payment, allow_company_payment, allow_bank_transfer, hold_minutes) VALUES (1,0,1,1,1,0,1,1,1,30)");

        echo "  [seed] تم زرع بيانات الاختبار الوهمية على rihla_test_p1\n\n";
    }

    // ------------------------------------------------------------------
    // الحالات
    // ------------------------------------------------------------------

    private function case1_discountApplied(PDO $pdo): void
    {
        echo "1) sp_booking_create مع خصم وكيل 500 (عمولة 10% على ربح 20,000)\n";
        [$bid, $err] = $this->callBookingCreate($pdo, self::USER_ACTOR, self::TRIP0, self::SEG, ['A1'], [$this->passenger(1)], 'agent', 500.0);
        $this->assert('نجح إنشاء الحجز', $bid > 0 && $err === null, 'error=' . (string) $err);
        if ($bid < 1) {
            echo "\n";
            return;
        }
        $b = $this->booking($pdo, $bid);
        $this->assertMoney('subtotal_amount = 70,000.00', (float) $b['subtotal_amount'], 70000.00);
        $this->assertMoney('discount_amount = 500.00', (float) $b['discount_amount'], 500.00);
        $this->assertMoney('total_amount = 69,500.00 (بعد الخصم)', (float) $b['total_amount'], 69500.00);
        $this->assertMoney('commission_original_amount = 2,000.00', (float) $b['commission_original_amount'], 2000.00);
        $this->assertMoney('commission_amount = 1,500.00 (بعد الخصم)', (float) $b['commission_amount'], 1500.00);
        $this->assertMoney('company_payable_amount = 50,000.00 (لا يتأثّر بالخصم)', (float) $b['company_payable_amount'], 50000.00);
        $this->assertMoney('platform_commission_amount = 18,000.00 (لا يزيد بالخصم)', (float) $b['platform_commission_amount'], 18000.00);
        echo "\n";
    }

    private function case2_noDiscount(PDO $pdo): void
    {
        echo "2) sp_booking_create بلا خصم (discount = 0)\n";
        [$bid, $err] = $this->callBookingCreate($pdo, self::USER_ACTOR, self::TRIP0, self::SEG, ['A2'], [$this->passenger(2)], 'agent', 0.0);
        $this->assert('نجح إنشاء الحجز', $bid > 0 && $err === null, 'error=' . (string) $err);
        if ($bid < 1) {
            echo "\n";
            return;
        }
        $b = $this->booking($pdo, $bid);
        $this->assertMoney('discount_amount = 0.00', (float) $b['discount_amount'], 0.00);
        $this->assertMoney('total_amount = 70,000.00', (float) $b['total_amount'], 70000.00);
        $this->assertMoney('commission_original_amount = 2,000.00', (float) $b['commission_original_amount'], 2000.00);
        $this->assertMoney('commission_amount = 2,000.00 (النهائية = الأصلية)', (float) $b['commission_amount'], 2000.00);
        $this->assertMoney('company_payable_amount = 50,000.00', (float) $b['company_payable_amount'], 50000.00);
        $this->assertMoney('platform_commission_amount = 18,000.00', (float) $b['platform_commission_amount'], 18000.00);
        echo "\n";
    }

    private function case3_ticketDistribution(PDO $pdo): void
    {
        echo "3) توزيع قيمة الحجز (2 مسافرين) على التذاكر عبر sp_booking_issue_tickets\n";
        [$bid, $err] = $this->callBookingCreate($pdo, self::USER_ACTOR, self::TRIP0, self::SEG, ['A3', 'A4'], [$this->passenger(3), $this->passenger(4)], 'company', 0.0);
        $this->assert('نجح إنشاء الحجز (قناة company — بلا إصدار تلقائي)', $bid > 0 && $err === null, 'error=' . (string) $err);
        if ($bid < 1) {
            echo "\n";
            return;
        }
        $b = $this->booking($pdo, $bid);
        $total = (float) $b['total_amount'];
        $pdo->prepare('CALL sp_booking_issue_tickets(:booking_id, :actor)')->execute(['booking_id' => $bid, 'actor' => self::USER_ACTOR]);

        $sumStmt = $pdo->prepare('SELECT COUNT(*) AS c, COALESCE(SUM(amount),0) AS s FROM tickets WHERE booking_id = :id');
        $sumStmt->execute(['id' => $bid]);
        $row = $sumStmt->fetch();

        echo '  [data] total=' . number_format($total, 2, '.', '') . ' ticket_count=' . $row['c'] . ' sum=' . number_format((float) $row['s'], 2, '.', '') . "\n";
        $this->assert('عدد التذاكر = 2', (int) $row['c'] === 2, 'count=' . $row['c']);
        $this->assertMoney('SUM(tickets.amount) = bookings.total_amount تمامًا', (float) $row['s'], $total);
        $this->assert('SUM لا يساوي مضاعف الإجمالي (280,000)', abs((float) $row['s'] - ($total * 2)) > 0.001, 'sum=' . $row['s']);
        echo "\n";
    }

    private function case4_reverseDeduction(PDO $pdo, BookingService $booking): void
    {
        echo "4) عكس حركة خصم من الرصيد (booking) واستعادة الرصيد\n";
        $pdo->exec("UPDATE agent_wallets SET balance = 5000.00, used_debt = 0.00 WHERE id = " . self::WALLET_CASE4);
        $txId = $this->insertReturningId($pdo, "INSERT INTO agent_wallet_transactions (agent_wallet_id, transaction_type, debit_amount, credit_amount, balance_before, balance_after, debt_before, debt_after, performed_by_user_id, reason) VALUES (" . self::WALLET_CASE4 . ",'booking',5000.00,0.00,10000.00,5000.00,0.00,0.00,1,'خصم حجز اختبار')");

        $pdo->beginTransaction();
        $created = $booking->reverseAgentWalletTransaction($pdo, $txId, 'إلغاء الحجز — اختبار P1', 1);
        $pdo->commit();

        $balance = $this->walletBalance($pdo, self::WALLET_CASE4);
        $debt = $this->walletDebt($pdo, self::WALLET_CASE4);
        $stmt = $pdo->prepare("SELECT * FROM agent_wallet_transactions WHERE reversal_of_transaction_id = :id");
        $stmt->execute(['id' => $txId]);
        $reversal = $stmt->fetch();

        echo '  [data] balance: 5,000.00 → ' . number_format($balance, 2, '.', '') . ' | debt: 0.00 → ' . number_format($debt, 2, '.', '') . "\n";
        $this->assert('أُنشئت الحركة العكسية', $created === true && $reversal !== false);
        $this->assert('نوع الحركة العكسية = reversal', ($reversal['transaction_type'] ?? '') === 'reversal');
        $this->assert('رُبطت بالأصلية عبر reversal_of_transaction_id', (int) ($reversal['reversal_of_transaction_id'] ?? 0) === $txId);
        $this->assertMoney('استُعيد الرصيد إلى 10,000.00', $balance, 10000.00);
        $this->assertMoney('المديونية بقيت 0.00', $debt, 0.00);
        echo "\n";
    }

    private function case5_reverseCreditUsage(PDO $pdo, BookingService $booking): void
    {
        echo "5) عكس حركة على الحد الائتماني (credit_usage) واستعادة المديونية\n";
        $pdo->exec("UPDATE agent_wallets SET balance = 10000.00, used_debt = 2000.00 WHERE id = " . self::WALLET_CASE5);
        $txId = $this->insertReturningId($pdo, "INSERT INTO agent_wallet_transactions (agent_wallet_id, transaction_type, debit_amount, credit_amount, balance_before, balance_after, debt_before, debt_after, performed_by_user_id, reason) VALUES (" . self::WALLET_CASE5 . ",'credit_usage',2000.00,0.00,10000.00,10000.00,0.00,2000.00,1,'استخدام حد ائتماني اختبار')");

        $pdo->beginTransaction();
        $created = $booking->reverseAgentWalletTransaction($pdo, $txId, 'إلغاء حجز على الحد الائتماني — اختبار P1', 1);
        $pdo->commit();

        $balance = $this->walletBalance($pdo, self::WALLET_CASE5);
        $debt = $this->walletDebt($pdo, self::WALLET_CASE5);
        $stmt = $pdo->prepare("SELECT COUNT(*) FROM agent_wallet_transactions WHERE agent_wallet_id = :w AND transaction_type = 'commission'");
        $stmt->execute(['w' => self::WALLET_CASE5]);
        $commissionRows = (int) $stmt->fetchColumn();
        $reversalStmt = $pdo->prepare("SELECT COUNT(*) FROM agent_wallet_transactions WHERE reversal_of_transaction_id = :id");
        $reversalStmt->execute(['id' => $txId]);
        $reversalCount = (int) $reversalStmt->fetchColumn();

        echo '  [data] debt: 2,000.00 → ' . number_format($debt, 2, '.', '') . ' | balance: 10,000.00 → ' . number_format($balance, 2, '.', '') . "\n";
        $this->assert('أُنشئت الحركة العكسية (واحدة فقط)', $created === true && $reversalCount === 1);
        $this->assertMoney('استُعيدت المديونية إلى 0.00', $debt, 0.00);
        $this->assertMoney('لم يتغيّر الرصيد (10,000.00)', $balance, 10000.00);
        $this->assert('لا توجد حركات عمولة جديدة (لا خصم مزدوج)', $commissionRows === 0, 'commission_rows=' . $commissionRows);
        echo "\n";
    }

    private function case6_relocateNoPriceChange(PDO $pdo, BookingService $booking): void
    {
        echo "6) relocateBooking بتغيير موعد فقط (نفس السعر 70,000) — لا حركة settlement\n";
        [$bid, $err] = $this->callBookingCreate($pdo, self::USER_ACTOR, self::TRIP_A, self::SEG, ['A1'], [$this->passenger(5)], 'agent', 0.0);
        $this->assert('نجح إنشاء الحجز على TRIP-A', $bid > 0 && $err === null, 'error=' . (string) $err);
        if ($bid < 1) {
            echo "\n";
            return;
        }
        $balBefore = $this->walletBalance($pdo, self::WALLET_MAIN);

        $pdo->beginTransaction();
        $booking->relocateBooking($pdo, $bid, self::TRIP_B, self::SEG, ['A1'], 1, null);
        $pdo->commit();

        $settlements = $this->settlements($pdo, $bid);
        $balAfter = $this->walletBalance($pdo, self::WALLET_MAIN);
        $b = $this->booking($pdo, $bid);
        echo '  [data] settlements=' . count($settlements) . ' | wallet balance: ' . number_format($balBefore, 2, '.', '') . ' → ' . number_format($balAfter, 2, '.', '') . ' | trip_id=' . $b['trip_id'] . "\n";
        $this->assert('لا توجد أي حركة settlement جديدة', count($settlements) === 0, 'count=' . count($settlements));
        $this->assert('لم يتغيّر رصيد محفظة الوكيل', abs($balBefore - $balAfter) < 0.001, 'before=' . $balBefore . ' after=' . $balAfter);
        $this->assert('انتقل الحجز إلى الرحلة البديلة TRIP-B', (int) $b['trip_id'] === self::TRIP_B, 'trip_id=' . $b['trip_id']);
        echo "\n";
    }

    private function case7_relocatePriceIncrease(PDO $pdo, BookingService $booking): void
    {
        echo "7) relocateBooking إلى رحلة بسعر 80,000 — فرق صافي موجب (خصم إضافي 10,000)\n";
        [$bid, $err] = $this->callBookingCreate($pdo, self::USER_ACTOR, self::TRIP_A, self::SEG, ['A2'], [$this->passenger(6)], 'agent', 0.0);
        $this->assert('نجح إنشاء الحجز (70,000)', $bid > 0 && $err === null, 'error=' . (string) $err);
        if ($bid < 1) {
            echo "\n";
            return;
        }
        $balBefore = $this->walletBalance($pdo, self::WALLET_MAIN);

        $pdo->beginTransaction();
        $booking->relocateBooking($pdo, $bid, self::TRIP_80, self::SEG, ['A1'], 1, null);
        $pdo->commit();

        $settlements = $this->settlements($pdo, $bid);
        $balAfter = $this->walletBalance($pdo, self::WALLET_MAIN);
        $b = $this->booking($pdo, $bid);
        echo '  [data] total: 70,000.00 → ' . number_format((float) $b['total_amount'], 2, '.', '') . ' | settlements=' . count($settlements) . ' | wallet: ' . number_format($balBefore, 2, '.', '') . ' → ' . number_format($balAfter, 2, '.', '') . "\n";
        $this->assert('توجد حركة settlement واحدة', count($settlements) === 1, 'count=' . count($settlements));
        if (count($settlements) === 1) {
            $s = $settlements[0];
            $this->assertMoney('مبلغ الخصم الإضافي (debit) = 10,000.00', (float) $s['debit_amount'], 10000.00);
            $this->assertMoney('credit_amount = 0.00 (اتجاه صحيح: خصم)', (float) $s['credit_amount'], 0.00);
            $this->assert('الحركة مرتبطة بمفتاح entry_key', !empty($s['entry_key']), 'entry_key=' . (string) $s['entry_key']);
        }
        $this->assertMoney('انخفض رصيد المحفظة بمقدار الفرق (10,000)', $balAfter, $balBefore - 10000.00);
        // FIN-REL-01: يجب أن يُرحَّل قيد دفتر مقابل لفرق التسوية الموجب (مدين متحصلات العملاء / دائن إيرادات الخدمة).
        $ledger = count($settlements) === 1 ? $this->ledgerEntries($pdo, 'relocate_settlement', (int) $settlements[0]['id']) : [];
        $this->assert('FIN-REL-01: قيد الدفتر مُرحَّل (صفّان D/C)', count($ledger) === 2, 'rows=' . count($ledger));
        if (count($ledger) === 2) {
            $debit = (float) $ledger[0]['debit_amount'] > 0 ? $ledger[0] : $ledger[1];
            $credit = (float) $ledger[0]['debit_amount'] > 0 ? $ledger[1] : $ledger[0];
            $this->assert('FIN-REL-01: نوع القيد = booking_relocate_settled', ($debit['transaction_type'] ?? '') === 'booking_relocate_settled', 'type=' . (string) ($debit['transaction_type'] ?? ''));
            $this->assert('FIN-REL-01: الحساب المدين = customer_collections', ($debit['account_code'] ?? '') === 'customer_collections', 'code=' . (string) ($debit['account_code'] ?? ''));
            $this->assert('FIN-REL-01: الحساب الدائن = service_revenue', ($credit['account_code'] ?? '') === 'service_revenue', 'code=' . (string) ($credit['account_code'] ?? ''));
            $this->assertMoney('FIN-REL-01: مبلغ القيد المدين = 10,000.00', (float) $debit['debit_amount'], 10000.00);
            $this->assertMoney('FIN-REL-01: مبلغ القيد الدائن = 10,000.00', (float) $credit['credit_amount'], 10000.00);
        }
        echo "\n";
    }

    private function case8_relocatePriceDecrease(PDO $pdo, BookingService $booking): void
    {
        echo "8) relocateBooking إلى رحلة بسعر 60,000 — فرق صافي سالب (استرداد 10,000)\n";
        [$bid, $err] = $this->callBookingCreate($pdo, self::USER_ACTOR, self::TRIP_A, self::SEG, ['A3'], [$this->passenger(7)], 'agent', 0.0);
        $this->assert('نجح إنشاء الحجز (70,000)', $bid > 0 && $err === null, 'error=' . (string) $err);
        if ($bid < 1) {
            echo "\n";
            return;
        }
        $balBefore = $this->walletBalance($pdo, self::WALLET_MAIN);

        $pdo->beginTransaction();
        $booking->relocateBooking($pdo, $bid, self::TRIP_60, self::SEG, ['A1'], 1, null);
        $pdo->commit();

        $settlements = $this->settlements($pdo, $bid);
        $balAfter = $this->walletBalance($pdo, self::WALLET_MAIN);
        $b = $this->booking($pdo, $bid);
        echo '  [data] total: 70,000.00 → ' . number_format((float) $b['total_amount'], 2, '.', '') . ' | settlements=' . count($settlements) . ' | wallet: ' . number_format($balBefore, 2, '.', '') . ' → ' . number_format($balAfter, 2, '.', '') . "\n";
        $this->assert('توجد حركة settlement واحدة', count($settlements) === 1, 'count=' . count($settlements));
        if (count($settlements) === 1) {
            $s = $settlements[0];
            $this->assertMoney('مبلغ الاسترداد (credit) = 10,000.00', (float) $s['credit_amount'], 10000.00);
            $this->assertMoney('debit_amount = 0.00 (اتجاه صحيح: استرداد)', (float) $s['debit_amount'], 0.00);
        }
        $this->assertMoney('ارتفع رصيد المحفظة بمقدار الفرق (10,000)', $balAfter, $balBefore + 10000.00);
        // FIN-REL-01: القيد المقابل للفرق السالب (استرداد) = مدين إيرادات الخدمة / دائن متحصلات العملاء.
        $ledger = count($settlements) === 1 ? $this->ledgerEntries($pdo, 'relocate_settlement', (int) $settlements[0]['id']) : [];
        $this->assert('FIN-REL-01: قيد الدفتر مُرحَّل (صفّان D/C)', count($ledger) === 2, 'rows=' . count($ledger));
        if (count($ledger) === 2) {
            $debit = (float) $ledger[0]['debit_amount'] > 0 ? $ledger[0] : $ledger[1];
            $credit = (float) $ledger[0]['debit_amount'] > 0 ? $ledger[1] : $ledger[0];
            $this->assert('FIN-REL-01: الحساب المدين = service_revenue (استرداد)', ($debit['account_code'] ?? '') === 'service_revenue', 'code=' . (string) ($debit['account_code'] ?? ''));
            $this->assert('FIN-REL-01: الحساب الدائن = customer_collections (استرداد)', ($credit['account_code'] ?? '') === 'customer_collections', 'code=' . (string) ($credit['account_code'] ?? ''));
            $this->assertMoney('FIN-REL-01: مبلغ القيد = 10,000.00', (float) $credit['credit_amount'], 10000.00);
        }
        echo "\n";
    }

    private function case9_currencyMismatch(PDO $pdo): void
    {
        echo "9) relocateBooking إلى رحلة بعملة مختلفة (SAR) — رفض CURRENCY_MISMATCH\n";
        [$bid, $err] = $this->callBookingCreate($pdo, self::USER_ACTOR, self::TRIP_A, self::SEG, ['A4'], [$this->passenger(8)], 'agent', 0.0);
        $this->assert('نجح إنشاء الحجز (عملة YER)', $bid > 0 && $err === null, 'error=' . (string) $err);
        if ($bid < 1) {
            echo "\n";
            return;
        }
        $code = $this->runSubAndGetError(['currency_mismatch', (string) $bid, (string) self::TRIP_CUR, (string) self::SEG, 'A1']);
        $this->assert('رُفض النقل برمز CURRENCY_MISMATCH', $code === 'CURRENCY_MISMATCH', 'code=' . (string) $code);
        $b = $this->booking($pdo, $bid);
        $this->assert('بقي الحجز على الرحلة الأصلية TRIP-A', (int) $b['trip_id'] === self::TRIP_A, 'trip_id=' . $b['trip_id']);
        $this->assert('لا توجد حركة settlement', count($this->settlements($pdo, $bid)) === 0);
        echo "\n";
    }

    private function case10_idempotency(PDO $pdo, BookingService $booking): void
    {
        echo "10) idempotency: relocateBooking مرتين بنفس idempotencyKey\n";
        [$bid, $err] = $this->callBookingCreate($pdo, self::USER_ACTOR, self::TRIP_A, self::SEG, ['A5'], [$this->passenger(9)], 'agent', 0.0);
        $this->assert('نجح إنشاء الحجز', $bid > 0 && $err === null, 'error=' . (string) $err);
        if ($bid < 1) {
            echo "\n";
            return;
        }
        $key = 'IDEM-KEY-P1';
        $pdo->beginTransaction();
        $booking->relocateBooking($pdo, $bid, self::TRIP_80B, self::SEG, ['A1'], 1, $key);
        $pdo->commit();

        $pdo->beginTransaction();
        $booking->relocateBooking($pdo, $bid, self::TRIP_80B, self::SEG, ['A1'], 1, $key);
        $pdo->commit();

        // استدعاء ثالث بمفتاح نفسه لكن إلى رحلة مختلفة (فرق سالب غير صفري) → يجب أن يُمنع بالـ entry_key.
        $pdo->beginTransaction();
        $booking->relocateBooking($pdo, $bid, self::TRIP_70, self::SEG, ['A2'], 1, $key);
        $pdo->commit();

        $settlements = $this->settlements($pdo, $bid);
        echo '  [data] settlement count = ' . count($settlements) . ' | entry_keys=' . implode(',', array_map(static fn ($s): string => (string) $s['entry_key'], $settlements)) . "\n";
        $this->assert('عدد حركات settlement = 1 فقط', count($settlements) === 1, 'count=' . count($settlements));
        if (count($settlements) === 1) {
            $this->assertMoney('قيمة الحركة الوحيدة = 10,000.00', (float) $settlements[0]['debit_amount'], 10000.00);
            $this->assert('الحركة تحمل مفتاح idempotency', str_contains((string) $settlements[0]['entry_key'], $key), 'entry_key=' . (string) $settlements[0]['entry_key']);
        }
        echo "\n";
    }

    private function case11_walletNotFound(PDO $pdo): void
    {
        echo "11) relocateBooking لوكيل بلا محفظة — رفض WALLET_NOT_FOUND (لا إسقاط صامت)\n";
        // إنشاء حجز لوكيل بلا محفظة عبر قناة company (لتجنّب خصم المحفظة أثناء الإنشاء) على رحلة سعرها 70,000.
        [$bid, $err] = $this->callBookingCreate($pdo, self::USER_NO_WALLET, self::TRIP_A, self::SEG, ['A6'], [$this->passenger(10)], 'company', 0.0);
        $this->assert('نجح إنشاء الحجز لوكيل بلا محفظة', $bid > 0 && $err === null, 'error=' . (string) $err);
        if ($bid < 1) {
            echo "\n";
            return;
        }
        $wallets = (int) $pdo->query('SELECT COUNT(*) FROM agent_wallets WHERE agent_id = ' . self::AGENT_NO_WALLET)->fetchColumn();
        $this->assert('تأكيد عدم وجود محفظة للوكيل', $wallets === 0, 'wallets=' . $wallets);

        $code = $this->runSubAndGetError(['wallet_not_found', (string) $bid, (string) self::TRIP_80C, (string) self::SEG, 'A1']);
        $this->assert('رُفض النقل برمز WALLET_NOT_FOUND', $code === 'WALLET_NOT_FOUND', 'code=' . (string) $code);
        $this->assert('لا توجد حركة settlement', count($this->settlements($pdo, $bid)) === 0);
        echo "\n";
    }

    private function case12_agentServiceReversal(PDO $pdo, AgentService $agent): void
    {
        echo "12) AgentService::updateCredit/deleteCredit — عكس موثّق للشحن\n";
        $pdo->exec("UPDATE agent_wallets SET balance = 10000.00, used_debt = 0.00 WHERE id = " . self::WALLET_CASE12);
        $txId = $this->insertReturningId($pdo, "INSERT INTO agent_wallet_transactions (agent_wallet_id, transaction_type, debit_amount, credit_amount, balance_before, balance_after, debt_before, debt_after, performed_by_user_id, reason) VALUES (" . self::WALLET_CASE12 . ",'top_up',0.00,10000.00,0.00,10000.00,0.00,0.00,1,'شحن اختبار')");

        $actor = ['id' => 4, 'permissions' => ['manage_agents'], 'roles' => ['super_admin'], 'company_id' => null];

        // تصحيح المبلغ من 10,000 إلى 6,000 (يجب أن يُنشئ عكسًا + شحنًا مصحّحًا دون تعديل الأصلية).
        $agent->updateCredit($actor, self::AGENT_CASE12, $txId, ['amount' => 6000.0, 'reason' => 'تصحيح حركة شحن اختبار']);

        $orig = $pdo->query('SELECT * FROM agent_wallet_transactions WHERE id = ' . $txId)->fetch();
        $revStmt = $pdo->prepare('SELECT * FROM agent_wallet_transactions WHERE reversal_of_transaction_id = :id');
        $revStmt->execute(['id' => $txId]);
        $reversal = $revStmt->fetch();
        $correctedStmt = $pdo->prepare("SELECT * FROM agent_wallet_transactions WHERE entry_key = :k");
        $correctedStmt->execute(['k' => 'credit_correction:' . $txId]);
        $corrected = $correctedStmt->fetch();
        $balanceAfterCorrection = $this->walletBalance($pdo, self::WALLET_CASE12);

        echo '  [data] original: credit=' . number_format((float) $orig['credit_amount'], 2, '.', '') . ' (unchanged) | reversal.debit=' . number_format((float) ($reversal['debit_amount'] ?? 0), 2, '.', '') . ' | corrected.credit=' . number_format((float) ($corrected['credit_amount'] ?? 0), 2, '.', '') . ' | wallet=' . number_format($balanceAfterCorrection, 2, '.', '') . "\n";
        $this->assert('الحركة الأصلية لم تُعدَّل (credit_amount = 10,000)', $orig !== false && abs((float) $orig['credit_amount'] - 10000.00) < 0.001, 'credit=' . (string) ($orig['credit_amount'] ?? ''));
        $this->assert('الحركة الأصلية لم تُحذف ولا تغيّر نوعها', $orig !== false && (string) $orig['transaction_type'] === 'top_up');
        $this->assert('أُنشئت حركة reversal مرتبطة بالأصلية', $reversal !== false && (int) $reversal['reversal_of_transaction_id'] === $txId);
        $this->assert('مفتاح العكس entry_key = credit_reversal:' . $txId, ($reversal['entry_key'] ?? '') === 'credit_reversal:' . $txId, 'entry_key=' . (string) ($reversal['entry_key'] ?? ''));
        $this->assert('أُنشئ شحن مصحَّح top_up = 6,000', $corrected !== false && (string) $corrected['transaction_type'] === 'top_up' && abs((float) $corrected['credit_amount'] - 6000.00) < 0.001);
        $this->assertMoney('إعادة حساب الرصيد = 6,000.00', $balanceAfterCorrection, 6000.00);

        // عكس الشحن المصحَّح (6,000) → يُعاد الرصيد إلى 0.
        $correctedId = (int) $corrected['id'];
        $agent->deleteCredit($actor, self::AGENT_CASE12, $correctedId);
        $balanceAfterReversal = $this->walletBalance($pdo, self::WALLET_CASE12);
        $rev2Stmt = $pdo->prepare("SELECT COUNT(*) FROM agent_wallet_transactions WHERE reversal_of_transaction_id = :id");
        $rev2Stmt->execute(['id' => $correctedId]);
        $rev2Count = (int) $rev2Stmt->fetchColumn();
        echo '  [data] after deleteCredit: wallet=' . number_format($balanceAfterReversal, 2, '.', '') . ' | reversal_of_corrected=' . $rev2Count . "\n";
        $this->assertMoney('عاد الرصيد إلى 0.00 بعد عكس الشحن المصحَّح', $balanceAfterReversal, 0.00);
        $this->assert('أُنشئت حركة عكسية للشحن المصحَّح', $rev2Count === 1);

        // العكس المزدوج مرفوض (في عملية فرعية لأن Response::error يُنهي التنفيذ).
        $doubleCode = $this->runSubAndGetError(['double_reversal', (string) self::AGENT_CASE12, (string) $correctedId]);
        $this->assert('العكس المزدوج مرفوض برمز ALREADY_REVERSED', $doubleCode === 'ALREADY_REVERSED', 'code=' . (string) $doubleCode);

        $stillThere = (int) $pdo->query('SELECT COUNT(*) FROM agent_wallet_transactions WHERE id = ' . $txId)->fetchColumn();
        $this->assert('الحركة الأصلية ما زالت موجودة (لم تُحذف)', $stillThere === 1);
        echo "\n";
    }
}

$database = new Database(P1_DB);
$pdo = $database->pdo();
$pdo->exec('SET FOREIGN_KEY_CHECKS=0');
$pdo->exec('SET SESSION sql_mode = ""');

try {
    $bookingService = new BookingService($database, 30);
    $agentService = new AgentService($database);
    $exitCode = (new P1TestRunner())->run($pdo, $bookingService, $agentService);
} catch (Throwable $exception) {
    echo "\n[ERROR] فشل تشغيل الاختبار: " . $exception->getMessage() . "\n";
    echo $exception->getTraceAsString() . "\n";
    $exitCode = 2;
}

exit($exitCode);
