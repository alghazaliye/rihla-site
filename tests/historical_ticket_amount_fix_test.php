<?php

declare(strict_types=1);

/**
 * اختبار تحقّق معزول للترحيل التصحيحي 20261229_25 (FIN-TKT-02):
 *   تصحيح تكرار قيمة التذاكر التاريخية = إعادة توزيع tickets.amount على الحجز
 *   بحيث يساوي مجموع التذاكر إجمالي الحجز تمامًا، دون حذف أي صف.
 *
 * يُشغَّل على قاعدة اختبار منفصلة (rihla_test_fixes) ويرفض العمل على قاعدة التشغيل rihla.
 * يزرع حالات مطابقة للواقع (68/69) + حالة تقريب (3 تذاكر) + حالة سليمة ضابطة،
 * ثم ينفّذ ملف الترحيل الفعلي ويتحقّق من النتيجة والـ idempotency وأثر التدقيق.
 *
 * التشغيل من جذر المشروع:
 *   C:\xampp\php\php.exe tests\historical_ticket_amount_fix_test.php
 */

const HTF_DB = [
    'host' => '127.0.0.1',
    'port' => 3307,
    'name' => 'rihla_test_fixes',
    'username' => 'root',
    'password' => '738155',
    'charset' => 'utf8mb4',
];

const HTF_MIGRATION = __DIR__ . '/../database/migrations/20261229_25_fix_historical_ticket_amounts.sql';

final class HistoricalTicketAmountFixTest
{
    private PDO $pdo;
    private int $passed = 0;
    private int $failed = 0;

    public function __construct()
    {
        if (HTF_DB['name'] === 'rihla') {
            throw new RuntimeException('رفض: لا يجوز تشغيل هذا الاختبار على قاعدة التشغيل rihla.');
        }
        $this->pdo = new PDO(
            sprintf('mysql:host=%s;port=%d;dbname=%s;charset=%s', HTF_DB['host'], HTF_DB['port'], HTF_DB['name'], HTF_DB['charset']),
            HTF_DB['username'],
            HTF_DB['password'],
            [
                PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
                PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
                PDO::ATTR_EMULATE_PREPARES => false,
                PDO::MYSQL_ATTR_USE_BUFFERED_QUERY => true,
            ]
        );
    }

    public function run(): void
    {
        echo "=== اختبار تصحيح قيمة التذاكر التاريخية (FIN-TKT-02) على " . HTF_DB['name'] . " ===\n";
        $this->pdo->exec('SET FOREIGN_KEY_CHECKS=0');
        $this->seed();
        $auditBefore = $this->auditCount();
        $ticketsBefore = (int) $this->pdo->query('SELECT COUNT(*) FROM tickets')->fetchColumn();

        // (1) تشغيل الترحيل الفعلي مرة أولى
        $this->runMigration();

        // (2) التحقق من النتائج
        $this->assertBookingSumEqualsTotal(68, 100000.00);
        $this->assertBookingSumEqualsTotal(69, 100000.00);
        $this->assertBookingSumEqualsTotal(70, 100000.00, 'حالة التقريب بثلاث تذاكر');
        $this->assertTicketAmount(68, 50000.00, 50000.00);
        $this->assertTicketAmount(69, 50000.00, 50000.00);
        $this->assertTicketAmount(70, 33333.33, 33333.33, 33333.34);

        // الحجز الضابط (سليم أصلًا) يجب ألا يُمَسّ
        $this->assertTicketAmount(71, 25000.00, 25000.00);

        // لا حذف لأي صف
        $ticketsAfter = (int) $this->pdo->query('SELECT COUNT(*) FROM tickets')->fetchColumn();
        $this->assertSame($ticketsBefore, $ticketsAfter, 'إجمالي عدد التذاكر لم يتغيّر (لا حذف)');

        // أثر تدقيقي: 7 تذاكر صُحّحت (68:2 + 69:2 + 70:3)
        $auditAfter = $this->auditCount();
        $this->assertSame($auditBefore + 7, $auditAfter, 'عدد صفوف أثر التدقيق = عدد التذاكر المصحّحة');

        // (3) idempotency: إعادة تشغيل الترحيل
        $auditBefore2 = $this->auditCount();
        $this->runMigration();
        $auditAfter2 = $this->auditCount();
        $this->assertSame($auditBefore2, $auditAfter2, 'إعادة التشغيل لا تُسجّل تدقيقًا إضافيًا (idempotent)');
        $this->assertBookingSumEqualsTotal(68, 100000.00, 'بعد إعادة التشغيل');
        $this->assertBookingSumEqualsTotal(70, 100000.00, 'بعد إعادة التشغيل');

        // (4) تحقّق عام: لا حجز بمجموع تذاكر مخالف
        $mismatch = (int) $this->pdo->query(
            'SELECT COUNT(*) FROM (
                SELECT b.id FROM bookings b INNER JOIN tickets t ON t.booking_id = b.id
                 GROUP BY b.id, b.total_amount HAVING ABS(IFNULL(SUM(t.amount),0) - b.total_amount) > 0.009
             ) x'
        )->fetchColumn();
        $this->assertSame(0, $mismatch, 'صفر حجوزات بمجموع تذاكر مخالف للنتيجة');

        $this->pdo->exec('SET FOREIGN_KEY_CHECKS=1');
        echo "\n=== النتيجة: {$this->passed} نجحت / {$this->failed} فشلت ===\n";
        if ($this->failed > 0) {
            exit(1);
        }
    }

    private function seed(): void
    {
        $this->pdo->exec('DELETE FROM tickets');
        $this->pdo->exec('DELETE FROM bookings');

        $booking = $this->pdo->prepare(
            'INSERT INTO bookings (id, booking_number, company_id, trip_id, created_by_user_id, currency_id, subtotal_amount, total_amount, held_until, exchange_rate_used, base_amount)
             VALUES (:id, :num, 1, 1, 1, 1, :sub, :total, NOW(), 1.00000000, :base)'
        );
        // 68/69: تكرار الإجمالي (الحالة التاريخية المعطوبة) — 70: ثلاث تذاكر لتغطية التقريب — 71: سليم ضابط
        $booking->execute(['id' => 68, 'num' => 'BK-TKT-68', 'sub' => '100000.00', 'total' => '100000.00', 'base' => '100000.00']);
        $booking->execute(['id' => 69, 'num' => 'BK-TKT-69', 'sub' => '100000.00', 'total' => '100000.00', 'base' => '100000.00']);
        $booking->execute(['id' => 70, 'num' => 'BK-TKT-70', 'sub' => '100000.00', 'total' => '100000.00', 'base' => '100000.00']);
        $booking->execute(['id' => 71, 'num' => 'BK-TKT-71', 'sub' => '50000.00', 'total' => '50000.00', 'base' => '50000.00']);

        $ticket = $this->pdo->prepare(
            'INSERT INTO tickets (id, ticket_number, booking_id, booking_passenger_id, booking_seat_id, currency_id, amount, qr_token)
             VALUES (:id, :num, :bid, :pid, :sid, 1, :amount, :qr)'
        );
        $seq = 0;
        $rows = [
            [20, 68, '100000.00'],
            [21, 68, '100000.00'],
            [22, 69, '100000.00'],
            [23, 69, '100000.00'],
            [24, 70, '100000.00'],
            [25, 70, '100000.00'],
            [26, 70, '100000.00'],
            [27, 71, '25000.00'],
            [28, 71, '25000.00'],
        ];
        foreach ($rows as [$id, $bookingId, $amount]) {
            $seq++;
            $ticket->execute([
                'id' => $id,
                'num' => sprintf('TK-TKT-%03d', $id),
                'bid' => $bookingId,
                'pid' => 1000 + $seq,
                'sid' => 2000 + $seq,
                'amount' => $amount,
                'qr' => str_pad(bin2hex(random_bytes(16)), 64, '0'),
            ]);
        }
    }

    private function runMigration(): void
    {
        $sql = (string) file_get_contents(HTF_MIGRATION);
        // إزالة أسطر التعليقات (--) ثم تقسيم التعليمات على ';'
        $lines = preg_split('/\r?\n/', $sql) ?: [];
        $buffer = [];
        foreach ($lines as $line) {
            if (str_starts_with(ltrim($line), '--')) {
                continue;
            }
            $buffer[] = $line;
        }
        $statements = array_filter(array_map('trim', explode(';', implode("\n", $buffer))), static fn ($s) => $s !== '');
        foreach ($statements as $statement) {
            $stmt = $this->pdo->query($statement);
            if ($stmt instanceof PDOStatement) {
                $stmt->fetchAll();
                $stmt->closeCursor();
            }
        }
    }

    private function auditCount(): int
    {
        return (int) $this->pdo->query("SELECT COUNT(*) FROM audit_logs WHERE action = 'data_correction_ticket_amount'")->fetchColumn();
    }

    private function assertBookingSumEqualsTotal(int $bookingId, float $expectedTotal, string $label = ''): void
    {
        $sum = (float) $this->pdo->query("SELECT IFNULL(SUM(amount),0) FROM tickets WHERE booking_id = {$bookingId}")->fetchColumn();
        $suffix = $label !== '' ? " ({$label})" : '';
        $this->assertSame(
            number_format($expectedTotal, 2, '.', ''),
            number_format($sum, 2, '.', ''),
            "مجموع تذاكر الحجز {$bookingId} = إجماليه{$suffix}"
        );
    }

    private function assertTicketAmount(int $bookingId, float ...$expected): void
    {
        $stmt = $this->pdo->query("SELECT id, amount FROM tickets WHERE booking_id = {$bookingId} ORDER BY id");
        $actual = array_map(static fn ($r) => number_format((float) $r['amount'], 2, '.', ''), $stmt->fetchAll());
        $want = array_map(static fn ($a) => number_format($a, 2, '.', ''), $expected);
        $this->assertSame(implode(',', $want), implode(',', $actual), "قيم تذاكر الحجز {$bookingId} موزّعة كما هو مطلوب");
    }

    private function assertSame(mixed $expected, mixed $actual, string $message): void
    {
        if ($expected === $actual) {
            $this->passed++;
            echo "  [PASS] {$message}\n";
            return;
        }
        $this->failed++;
        echo "  [FAIL] {$message} — المتوقع: " . var_export($expected, true) . " / الفعلي: " . var_export($actual, true) . "\n";
    }
}

(new HistoricalTicketAmountFixTest())->run();
