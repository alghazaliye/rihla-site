<?php

declare(strict_types=1);

/**
 * اختبارات P0 الفعلية لإصلاح المشكلات المالية للوكلاء والحجوزات.
 *
 * تُشغَّل على قاعدة بيانات اختبار منفصلة (افتراضيًا: rihla_test_p0) منسوخة الهيكل
 * فقط من قاعدة الإنتاج (بدون أي بيانات عملاء حقيقية)، وتُزرع فيها بيانات اختبار وهمية.
 *
 * تغطّي هذه المرحلة:
 *   1) توزيع قيمة الحجز على التذاكر: المجموع = إجمالي الحجز تمامًا (لا تكرار للإجمالي)،
 *      عبر الإجراء sp_booking_issue_tickets وعبر BookingService::issueTickets.
 *   2) عكس حركة المحفظة: إنشاء حركة عكسية موثّقة مرتبطة بالأصلية (reversal_of_transaction_id)
 *      واستعادة الرصيد/المديونية، ومنع العكس المزدوج (idempotency).
 *
 * التشغيل من جذر المشروع:
 *   php tests/p0_agent_financial_test.php
 *
 * يمكن تخصيص قاعدة الاختبار عبر متغيّر البيئة: P0_TEST_DB (الافتراضي rihla_test_p0).
 */

use App\Classes\Database;
use App\Includes\BookingService;

const APP_ROOT = __DIR__ . '/..';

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

final class P0TestRunner
{
    private int $passed = 0;
    /** @var list<string> */
    private array $failures = [];

    public function assert(string $name, bool $condition, string $detail = ''): void
    {
        if ($condition) {
            $this->passed++;
            echo "  [PASS] {$name}\n";
            return;
        }
        $this->failures[] = $name . ($detail !== '' ? " — {$detail}" : '');
        echo "  [FAIL] {$name}" . ($detail !== '' ? " — {$detail}" : '') . "\n";
    }

    public function run(PDO $pdo, BookingService $service): int
    {
        echo "== اختبارات P0 — المشكلات المالية للوكلاء والحجوزات ==\n";
        echo 'قاعدة الاختبار: ' . $pdo->query('SELECT DATABASE()')->fetchColumn() . "\n\n";

        $this->resetTestData($pdo);
        $this->verifyProcedureVersion($pdo);
        $this->testProcedureDistribution($pdo, '70000.00', [23333.33, 23333.33, 23333.34]);
        $this->testProcedureDistribution($pdo, '100.00', [33.33, 33.33, 33.34]);
        $this->testPhpIssueTicketsDistribution($pdo, $service, '70000.00', [23333.33, 23333.33, 23333.34]);
        $this->testReversalRestoresBalance($pdo, $service);
        $this->testReversalRestoresDebt($pdo, $service);
        $this->testReversalIdempotency($pdo, $service);

        echo "\n== الملخّص ==\n";
        echo "  نجحت: {$this->passed}\n";
        echo '  فشلت: ' . count($this->failures) . "\n";
        foreach ($this->failures as $failure) {
            echo "    - {$failure}\n";
        }
        return $this->failures === [] ? 0 : 1;
    }

    /** تفريغ جداول بيانات الاختبار فقط (قاعدة اختبار منفصلة لا تحوي بيانات عملاء حقيقية). */
    private function resetTestData(PDO $pdo): void
    {
        foreach (['tickets', 'booking_seats', 'booking_passengers', 'bookings', 'agent_wallet_transactions', 'agent_wallets', 'agents', 'notifications'] as $table) {
            $pdo->exec("TRUNCATE TABLE {$table}");
        }
        $pdo->exec("DELETE FROM currencies WHERE code IN ('TST', 'TSW')");
    }

    /** التحقق من أن إجراء إصدار التذاكر في قاعدة الاختبار هو النسخة المُصلَحة (بها v_share). */
    private function verifyProcedureVersion(PDO $pdo): void
    {
        echo "0) التحقق من نسخة sp_booking_issue_tickets\n";
        $definition = (string) $pdo->query(
            "SELECT ROUTINE_DEFINITION FROM information_schema.ROUTINES
             WHERE ROUTINE_SCHEMA = DATABASE() AND ROUTINE_NAME = 'sp_booking_issue_tickets'"
        )->fetchColumn();
        $this->assert('الإجراء يحتوي منطق التوزيع المُصلَح (v_share/v_ticket_amount)', str_contains($definition, 'v_share') && str_contains($definition, 'v_ticket_amount'));
        $this->assert('الإجراء لم يعد يُدرج total_amount صريحًا في كل تذكرة', !str_contains($definition, 'v_total, SHA2'));
        echo "\n";
    }

    /** @param list<float> $expectedShares */
    private function testProcedureDistribution(PDO $pdo, string $total, array $expectedShares): void
    {
        echo "1) توزيع الإجمالي ({$total}) على 3 تذاكر عبر sp_booking_issue_tickets\n";
        [$bookingId, $seatIds] = $this->seedBooking($pdo, $total, 3);
        $pdo->prepare('CALL sp_booking_issue_tickets(:booking_id, :actor)')->execute(['booking_id' => $bookingId, 'actor' => 1]);

        $stmt = $pdo->prepare('SELECT amount FROM tickets WHERE booking_id = :id ORDER BY booking_passenger_id');
        $stmt->execute(['id' => $bookingId]);
        $amounts = array_map(static fn ($v): float => (float) $v, $stmt->fetchAll(PDO::FETCH_COLUMN));

        $this->assert('عدد التذاكر المُصدرة = 3', count($amounts) === 3, 'count=' . count($amounts));
        $sum = round(array_sum($amounts), 2);
        $this->assert('مجموع قيم التذاكر = إجمالي الحجز', abs($sum - (float) $total) < 0.001, "sum={$sum} total={$total}");
        $this->assert('توزيع كل تذكرة مطابق للمتوقّع ' . implode(' / ', $expectedShares), $amounts === $expectedShares, 'actual=' . implode(' / ', $amounts));
        echo "\n";
    }

    /** @param list<float> $expectedShares */
    private function testPhpIssueTicketsDistribution(PDO $pdo, BookingService $service, string $total, array $expectedShares): void
    {
        echo "2) توزيع الإجمالي ({$total}) عبر BookingService::issueTickets (PHP)\n";
        [$bookingId] = $this->seedBooking($pdo, $total, 3);
        $booking = $pdo->query("SELECT * FROM bookings WHERE id = {$bookingId}")->fetch();

        $method = new ReflectionMethod(BookingService::class, 'issueTickets');
        $method->setAccessible(true);
        $method->invoke($service, $pdo, $booking);

        $stmt = $pdo->prepare('SELECT amount FROM tickets WHERE booking_id = :id ORDER BY booking_passenger_id');
        $stmt->execute(['id' => $bookingId]);
        $amounts = array_map(static fn ($v): float => (float) $v, $stmt->fetchAll(PDO::FETCH_COLUMN));

        $sum = round(array_sum($amounts), 2);
        $this->assert('مجموع قيم التذاكر = إجمالي الحجز', abs($sum - (float) $total) < 0.001, "sum={$sum} total={$total}");
        $this->assert('توزيع كل تذكرة مطابق للمتوقّع ' . implode(' / ', $expectedShares), $amounts === $expectedShares, 'actual=' . implode(' / ', $amounts));
        echo "\n";
    }

    /** عكس خصم وقع على الرصيد: يجب أن يعود الرصيد كما كان وتُنشأ حركة reversal مرتبطة. */
    private function testReversalRestoresBalance(PDO $pdo, BookingService $service): void
    {
        echo "3) عكس حركة خصم على الرصيد (booking/deduction)\n";
        // المحفظة في حالتها بعد الخصم (balance_after للحركة) — الرصيد قبل العكس = 5000.
        $walletId = $this->seedWallet($pdo, 5000.00, 0.00);
        $txId = $this->seedTransaction($pdo, $walletId, 'booking', '5000.00', '0.00', 10000.00, 5000.00, 0.00, 0.00);

        $pdo->beginTransaction();
        $created = $service->reverseAgentWalletTransaction($pdo, $txId, 'إلغاء الحجز — اختبار', 1);
        $pdo->commit();

        $wallet = $pdo->query("SELECT balance, used_debt FROM agent_wallets WHERE id = {$walletId}")->fetch();
        $reversal = $pdo->query("SELECT * FROM agent_wallet_transactions WHERE reversal_of_transaction_id = {$txId}")->fetch();

        $this->assert('أُنشئت الحركة العكسية', $created === true && $reversal !== false);
        $this->assert('نوع الحركة العكسية = reversal', ($reversal['transaction_type'] ?? '') === 'reversal');
        $this->assert('رُبطت الحركة العكسية بالأصلية', (int) ($reversal['reversal_of_transaction_id'] ?? 0) === $txId);
        $this->assert('استُعيد رصيد المحفظة إلى 10000.00', abs((float) $wallet['balance'] - 10000.00) < 0.001, 'balance=' . $wallet['balance']);
        $this->assert('المديونية بقيت 0.00', abs((float) $wallet['used_debt']) < 0.001, 'debt=' . $wallet['used_debt']);
        echo "\n";
    }

    /** عكس خصم وقع على الحد الائتماني (credit_usage): يجب أن تعود المديونية كما كانت دون تغيير الرصيد. */
    private function testReversalRestoresDebt(PDO $pdo, BookingService $service): void
    {
        echo "4) عكس حركة على الحد الائتماني (credit_usage)\n";
        // المحفظة في حالتها بعد الحركة: الرصيد ثابت والمديونية = 2000.
        $walletId = $this->seedWallet($pdo, 10000.00, 2000.00);
        $txId = $this->seedTransaction($pdo, $walletId, 'credit_usage', '2000.00', '0.00', 10000.00, 10000.00, 0.00, 2000.00);

        $pdo->beginTransaction();
        $created = $service->reverseAgentWalletTransaction($pdo, $txId, 'إلغاء حجز على الحد الائتماني — اختبار', 1);
        $pdo->commit();

        $wallet = $pdo->query("SELECT balance, used_debt FROM agent_wallets WHERE id = {$walletId}")->fetch();
        $this->assert('أُنشئت الحركة العكسية', $created === true);
        $this->assert('استُعيدت المديونية إلى 0.00', abs((float) $wallet['used_debt']) < 0.001, 'debt=' . $wallet['used_debt']);
        $this->assert('لم يتغيّر الرصيد (10000.00)', abs((float) $wallet['balance'] - 10000.00) < 0.001, 'balance=' . $wallet['balance']);
        echo "\n";
    }

    /** منع العكس المزدوج لنفس الحركة. */
    private function testReversalIdempotency(PDO $pdo, BookingService $service): void
    {
        echo "5) منع العكس المزدوج (idempotency)\n";
        $walletId = $this->seedWallet($pdo, 5000.00, 0.00);
        $txId = $this->seedTransaction($pdo, $walletId, 'booking', '5000.00', '0.00', 10000.00, 5000.00, 0.00, 0.00);

        $pdo->beginTransaction();
        $first = $service->reverseAgentWalletTransaction($pdo, $txId, 'عكس أول', 1);
        $pdo->commit();

        $pdo->beginTransaction();
        $second = $service->reverseAgentWalletTransaction($pdo, $txId, 'عكس ثانٍ', 1);
        $pdo->commit();

        $count = (int) $pdo->query("SELECT COUNT(*) FROM agent_wallet_transactions WHERE reversal_of_transaction_id = {$txId}")->fetchColumn();
        $wallet = $pdo->query("SELECT balance FROM agent_wallets WHERE id = {$walletId}")->fetch();
        $this->assert('العكس الأول نجح', $first === true);
        $this->assert('العكس الثاني رُفض', $second === false);
        $this->assert('توجد حركة عكسية واحدة فقط', $count === 1, 'count=' . $count);
        $this->assert('الرصيد لم يتضاعف (10000.00)', abs((float) $wallet['balance'] - 10000.00) < 0.001, 'balance=' . $wallet['balance']);
        echo "\n";
    }

    /**
     * يزرع حجزًا اختباريًا بعدد مسافرين/مقاعد محدّد ويعيد [bookingId, seatIds].
     *
     * @return array{0:int,1:list<int>}
     */
    private function seedBooking(PDO $pdo, string $total, int $passengerCount): array
    {
        static $currencyId = null;
        if ($currencyId === null) {
            $currencyId = $this->insertReturningId(
                $pdo,
                "INSERT INTO currencies (code, name_ar, symbol_ar) VALUES ('TST', 'عملة اختبار', 'T')"
            );
        }
        $bookingId = $this->insertReturningId($pdo, sprintf(
            "INSERT INTO bookings (booking_number, company_id, trip_id, created_by_user_id, currency_id, subtotal_amount, total_amount, held_until)
             VALUES (%s, 1, 1, 1, %d, %s, %s, NOW())",
            $pdo->quote('TEST-' . bin2hex(random_bytes(4))),
            $currencyId,
            $total,
            $total
        ));
        $seatIds = [];
        for ($i = 1; $i <= $passengerCount; $i++) {
            $passengerId = $this->insertReturningId(
                $pdo,
                'INSERT INTO booking_passengers (booking_id, passenger_id) VALUES (' . $bookingId . ', ' . $i . ')'
            );
            $seatIds[] = $this->insertReturningId(
                $pdo,
                'INSERT INTO booking_seats (booking_id, booking_passenger_id, bus_seat_id) VALUES (' . $bookingId . ', ' . $passengerId . ', ' . $i . ')'
            );
        }
        return [$bookingId, $seatIds];
    }

    private function seedWallet(PDO $pdo, float $balance, float $debt): int
    {
        static $userSeq = 1000;
        static $walletCurrencyId = null;
        $userSeq++;
        $agentId = $this->insertReturningId($pdo, 'INSERT INTO agents (user_id, country_id) VALUES (' . $userSeq . ', 1)');
        if ($walletCurrencyId === null) {
            $walletCurrencyId = $this->insertReturningId($pdo, "INSERT INTO currencies (code, name_ar, symbol_ar) VALUES ('TSW', 'عملة محفظة اختبار', 'W')");
        }
        $currencyId = $walletCurrencyId;
        return $this->insertReturningId($pdo, sprintf(
            "INSERT INTO agent_wallets (agent_id, currency_id, balance, used_debt, credit_limit, minimum_balance) VALUES (%d, %d, %s, %s, 0.00, 0.00)",
            $agentId,
            $currencyId,
            number_format($balance, 2, '.', ''),
            number_format($debt, 2, '.', '')
        ));
    }

    private function seedTransaction(
        PDO $pdo,
        int $walletId,
        string $type,
        string $debit,
        string $credit,
        float $balanceBefore,
        float $balanceAfter,
        float $debtBefore,
        float $debtAfter
    ): int {
        return $this->insertReturningId($pdo, sprintf(
            "INSERT INTO agent_wallet_transactions (agent_wallet_id, transaction_type, debit_amount, credit_amount, balance_before, balance_after, debt_before, debt_after, reason)
             VALUES (%d, '%s', %s, %s, %s, %s, %s, %s, 'حركة اختبار')",
            $walletId,
            $type,
            $debit,
            $credit,
            number_format($balanceBefore, 2, '.', ''),
            number_format($balanceAfter, 2, '.', ''),
            number_format($debtBefore, 2, '.', ''),
            number_format($debtAfter, 2, '.', '')
        ));
    }

    private function insertReturningId(PDO $pdo, string $sql): int
    {
        $pdo->exec($sql);
        return (int) $pdo->lastInsertId();
    }
}

$database = new Database([
    'host' => '127.0.0.1',
    'port' => 3307,
    'name' => getenv('P0_TEST_DB') ?: 'rihla_test_p0',
    'username' => 'root',
    'password' => '738155',
    'charset' => 'utf8mb4',
]);

$pdo = $database->pdo();
$pdo->exec('SET FOREIGN_KEY_CHECKS=0');
$pdo->exec('SET SESSION sql_mode = ""');

try {
    $service = new BookingService($database, 30);
    $exitCode = (new P0TestRunner())->run($pdo, $service);
} catch (Throwable $exception) {
    echo "\n[ERROR] فشل تشغيل الاختبار: " . $exception->getMessage() . "\n";
    echo $exception->getTraceAsString() . "\n";
    $exitCode = 2;
}

exit($exitCode);
