<?php

declare(strict_types=1);

/**
 * اختبارات فعلية لسلامة المحرك المالي — المرحلة 24 (2026-12-29).
 *
 * تُشغَّل حصريًا على قاعدة اختبار معزولة (افتراضيًا: rihla_finance_test) نُسخت من
 * قاعدة التشغيل ثم طُبِّقت عليها الترحيلات. لا تلمس قاعدة التشغيل `rihla`.
 *
 * التغطية:
 *   1) fn_company_exchange_rate: عملة الأساس = 1، والعملة الأجنبية بلا سعر = NULL (لا 1).
 *   2) sp_account_post_entry: قيد مزدوج متوازن (مدين = دائن) وتحديث رصيدين متساويين.
 *   3) رفض الترحيل عند غياب سعر الصرف (EXCHANGE_RATE_MISSING).
 *   4) منع التكرار (DUPLICATE_ENTRY) لنفس المرجع/النوع.
 *   5) عكس القيد: إنشاء قيد عكسي واستعادة الرصيد.
 *   6) قيد فريد على invoices.payment_id + منع الفاتورة المزدوجة.
 *   7) قيد فريد على refunds.idempotency_key + منع الاسترداد المزدوج لنفس المفتاح.
 *   8) مشغّل المصروفات: رفض إدخال مصروف بعملة بلا سعر صرف.
 *   9) سلامة القيود العامة (v_accounting_integrity) بعد العمليات.
 *
 * التشغيل من جذر المشروع:
 *   php tests/financial_engine_integrity_test.php
 * تخصيص قاعدة الاختبار: FIN_TEST_DB=rihla_finance_test
 */

const APP_ROOT = __DIR__ . '/..';

final class IntegrityTestRunner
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

    /** @return array{d:int|null,c:int|null,err:string|null} */
    private function postEntry(PDO $pdo, int $companyId, int $currencyId, string $debitCode, string $creditCode, string $amount, string $refType, int $refId, string $txType): array
    {
        $pdo->exec('SET @d=NULL, @c=NULL, @err=NULL');
        $sql = 'CALL sp_account_post_entry(:co, :cur, :dc, :dn, :dt, :cc, :cn, :ct, :amt, :tt, :rt, :rid, :note, NULL, @d, @c, @err)';
        $stmt = $pdo->prepare($sql);
        $stmt->execute([
            'co' => $companyId, 'cur' => $currencyId,
            'dc' => $debitCode, 'dn' => $debitCode, 'dt' => 'asset',
            'cc' => $creditCode, 'cn' => $creditCode, 'ct' => 'income',
            'amt' => $amount, 'tt' => $txType, 'rt' => $refType, 'rid' => $refId, 'note' => 'test-mig24',
        ]);
        $stmt->closeCursor();
        $row = $pdo->query('SELECT @d AS d, @c AS c, @err AS err')->fetch();
        return ['d' => $row['d'] !== null ? (int) $row['d'] : null, 'c' => $row['c'] !== null ? (int) $row['c'] : null, 'err' => $row['err'] !== null ? (string) $row['err'] : null];
    }

    /** @return array{rev:int|null,err:string|null} */
    private function reverseTx(PDO $pdo, int $txId): array
    {
        $pdo->exec('SET @rev=NULL, @rerr=NULL');
        $stmt = $pdo->prepare('CALL sp_account_reverse_transaction(:id, NULL, :reason, @rev, @rerr)');
        $stmt->execute(['id' => $txId, 'reason' => 'test reversal']);
        $stmt->closeCursor();
        $row = $pdo->query('SELECT @rev AS rev, @rerr AS rerr')->fetch();
        return ['rev' => $row['rev'] !== null ? (int) $row['rev'] : null, 'err' => $row['rerr'] !== null ? (string) $row['rerr'] : null];
    }

    public function run(PDO $pdo): int
    {
        $dbName = (string) $pdo->query('SELECT DATABASE()')->fetchColumn();
        echo "== اختبارات سلامة المحرك المالي (المرحلة 24) ==\n";
        echo "قاعدة الاختبار: {$dbName}\n\n";

        // --- 1) fn_company_exchange_rate ---
        echo "-- 1) سعر الصرف (fn_company_exchange_rate)\n";
        $baseRate = $pdo->query('SELECT fn_company_exchange_rate(4, 1)')->fetchColumn();
        $this->assert('عملة الأساس تُعيد 1', abs((float) $baseRate - 1.0) < 0.0000001, 'القيمة: ' . var_export($baseRate, true));
        $foreignRate = $pdo->query('SELECT fn_company_exchange_rate(4, 4)')->fetchColumn();
        $this->assert('عملة أجنبية بلا سعر تُعيد NULL (لا 1)', $foreignRate === null, 'القيمة: ' . var_export($foreignRate, true));

        // --- 2) قيد مزدوج متوازن ---
        echo "\n-- 2) القيد المزدوج والتوازن\n";
        $pdo->beginTransaction();
        try {
            $before = $this->balancesFor($pdo, 1, 1, ['test_mig24_debit', 'test_mig24_credit']);
            $r = $this->postEntry($pdo, 1, 1, 'test_mig24_debit', 'test_mig24_credit', '150.00', 'test_mig24', 424242, 'test_mig24_balanced');
            $this->assert('ترحيل قيد متوازن بلا خطأ', $r['err'] === null && $r['d'] !== null && $r['c'] !== null, 'err=' . var_export($r['err'], true));

            $rows = $pdo->query('SELECT debit_amount, credit_amount FROM account_transactions WHERE id IN (' . (int) $r['d'] . ',' . (int) $r['c'] . ')')->fetchAll();
            $debitSum = 0.0; $creditSum = 0.0;
            foreach ($rows as $row) { $debitSum += (float) $row['debit_amount']; $creditSum += (float) $row['credit_amount']; }
            $this->assert('توازن المدين والدائن (مدين = دائن)', abs($debitSum - $creditSum) < 0.001, "مدين={$debitSum} دائن={$creditSum}");

            $after = $this->balancesFor($pdo, 1, 1, ['test_mig24_debit', 'test_mig24_credit']);
            $this->assert('تحديث الرصيد فقط عبر المحرك (+150 / -150)', abs(($after['test_mig24_debit'] - $before['test_mig24_debit']) - 150.0) < 0.001 && abs(($after['test_mig24_credit'] - $before['test_mig24_credit']) + 150.0) < 0.001, json_encode([$before, $after], JSON_UNESCAPED_UNICODE));

            // --- 3) منع التكرار (idempotency) ---
            echo "\n-- 3) منع تكرار القيد (idempotency)\n";
            $dup = $this->postEntry($pdo, 1, 1, 'test_mig24_debit', 'test_mig24_credit', '150.00', 'test_mig24', 424242, 'test_mig24_balanced');
            $this->assert('رفض القيد المكرر بنفس المرجع/النوع', $dup['err'] !== null && str_starts_with((string) $dup['err'], 'DUPLICATE_ENTRY'), 'err=' . var_export($dup['err'], true));

            // --- 4) عكس القيد ---
            echo "\n-- 4) عكس القيد واستعادة الرصيد\n";
            $rev = $this->reverseTx($pdo, (int) $r['d']);
            $this->assert('إنشاء قيد عكسي بلا خطأ', $rev['err'] === null && $rev['rev'] !== null, 'err=' . var_export($rev['err'], true));
            $restored = $this->balancesFor($pdo, 1, 1, ['test_mig24_debit']);
            $this->assert('استعادة رصيد الحساب بعد العكس', abs($restored['test_mig24_debit'] - $before['test_mig24_debit']) < 0.001, json_encode([$before, $restored]));
            $revAgain = $this->reverseTx($pdo, (int) $r['d']);
            $this->assert('منع العكس المزدوج لنفس القيد', $revAgain['err'] !== null && str_starts_with((string) $revAgain['err'], 'ALREADY_REVERSED'), 'err=' . var_export($revAgain['err'], true));
        } finally {
            $pdo->rollBack();
        }

        // --- 5) رفض غياب سعر الصرف ---
        echo "\n-- 5) رفض الترحيل عند غياب سعر الصرف\n";
        $pdo->beginTransaction();
        try {
            $miss = $this->postEntry($pdo, 4, 4, 'test_mig24_fx_d', 'test_mig24_fx_c', '50.00', 'test_mig24_fx', 525252, 'test_mig24_fx');
            $this->assert('رفض القيد بعملة بلا سعر (EXCHANGE_RATE_MISSING)', $miss['err'] !== null && str_starts_with((string) $miss['err'], 'EXCHANGE_RATE_MISSING'), 'err=' . var_export($miss['err'], true));
        } finally {
            $pdo->rollBack();
        }

        // --- 6) قيد فريد الفاتورة ---
        echo "\n-- 6) منع الفاتورة المزدوجة\n";
        $hasInvIdx = $this->indexExists($pdo, 'invoices', 'uq_invoices_payment');
        $this->assert('وجود قيد فريد invoices.payment_id', $hasInvIdx);
        $pdo->beginTransaction();
        try {
            $pay = $pdo->query('SELECT p.id, p.currency_id, p.booking_id FROM payments p LEFT JOIN invoices i ON i.payment_id = p.id WHERE i.id IS NULL ORDER BY p.id LIMIT 1')->fetch();
            $currencyId = (int) $pay['currency_id'];
            $bookingId = (int) $pay['booking_id'];
            $paymentId = (int) $pay['id'];
            $ins = $pdo->prepare('INSERT INTO invoices (invoice_number, booking_id, payment_id, currency_id, subtotal_amount, total_amount) VALUES (:n, :b, :p, :c, 10, 10)');
            $ins->execute(['n' => 'TST-INV-1', 'b' => $bookingId, 'p' => $paymentId, 'c' => $currencyId]);
            $dupRejected = false;
            try {
                $ins->execute(['n' => 'TST-INV-2', 'b' => $bookingId, 'p' => $paymentId, 'c' => $currencyId]);
            } catch (\PDOException $e) {
                $dupRejected = str_starts_with((string) $e->getCode(), '23');
            }
            $this->assert('رفض فاتورتين لنفس payment_id', $dupRejected);
        } finally {
            $pdo->rollBack();
        }

        // --- 7) قيد فريد الاسترداد ---
        echo "\n-- 7) منع الاسترداد المزدوج\n";
        $hasRefIdx = $this->indexExists($pdo, 'refunds', 'uq_refunds_idempotency');
        $this->assert('وجود قيد فريد refunds.idempotency_key', $hasRefIdx);
        $pdo->beginTransaction();
        try {
            $payment = $pdo->query('SELECT id, currency_id FROM payments ORDER BY id LIMIT 1')->fetch();
            $ins = $pdo->prepare('INSERT INTO refunds (payment_id, currency_id, amount, status, idempotency_key, reason_ar) VALUES (:p, :c, 5, \'completed\', :k, \'test\')');
            $ins->execute(['p' => (int) $payment['id'], 'c' => (int) $payment['currency_id'], 'k' => 'TEST-REFUND-KEY-1']);
            $dupRejected = false;
            try {
                $ins->execute(['p' => (int) $payment['id'], 'c' => (int) $payment['currency_id'], 'k' => 'TEST-REFUND-KEY-1']);
            } catch (\PDOException $e) {
                $dupRejected = str_starts_with((string) $e->getCode(), '23');
            }
            $this->assert('رفض استردادين بنفس مفتاح idempotency', $dupRejected);
        } finally {
            $pdo->rollBack();
        }

        // --- 8) مشغّل المصروفات يرفض عملة بلا سعر ---
        echo "\n-- 8) رفض مصروف بعملة بلا سعر صرف (مشغّل)\n";
        $pdo->beginTransaction();
        try {
            $rejected = false;
            $state = '';
            try {
                $pdo->exec("INSERT INTO expenses (company_id, currency_id, amount, category_ar, expense_date) VALUES (4, 4, 10.00, 'اختبار', CURRENT_DATE)");
            } catch (\PDOException $e) {
                $state = (string) $e->getCode();
                $rejected = in_array(substr($state, 0, 5), ['45000', '23000'], true);
            }
            $this->assert('رفض إدخال مصروف بعملة بلا سعر صرف', $rejected, 'sqlstate=' . $state);
        } finally {
            $pdo->rollBack();
        }

        // --- 9) سلامة القيود العامة ---
        echo "\n-- 9) سلامة القيود العامة\n";
        $bad = (int) $pdo->query("SELECT COUNT(*) FROM v_accounting_integrity WHERE severity <> 'ok'")->fetchColumn();
        $this->assert('لا انحرافات في v_accounting_integrity', $bad === 0, "عدد الانحرافات: {$bad}");

        echo "\n== الملخّص ==\n";
        echo "  نجحت: {$this->passed}\n";
        echo '  فشلت: ' . count($this->failures) . "\n";
        foreach ($this->failures as $failure) {
            echo "    - {$failure}\n";
        }
        return $this->failures === [] ? 0 : 1;
    }

    /** @param list<string> $codes @return array<string,float> */
    private function balancesFor(PDO $pdo, int $companyId, int $currencyId, array $codes): array
    {
        $in = implode(',', array_map(static fn (string $c): string => $pdo->quote($c), $codes));
        $rows = $pdo->query("SELECT account_code, current_balance FROM accounts WHERE company_id = {$companyId} AND currency_id = {$currencyId} AND account_code IN ({$in})")->fetchAll();
        $out = array_fill_keys($codes, 0.0);
        foreach ($rows as $row) {
            $out[(string) $row['account_code']] = (float) $row['current_balance'];
        }
        return $out;
    }

    private function indexExists(PDO $pdo, string $table, string $index): bool
    {
        $stmt = $pdo->prepare("SELECT COUNT(*) FROM information_schema.STATISTICS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = :t AND INDEX_NAME = :i");
        $stmt->execute(['t' => $table, 'i' => $index]);
        return (int) $stmt->fetchColumn() > 0;
    }
}

// --- الإعداد والاتصال ---
$env = getenv('FIN_TEST_DB') ?: 'rihla_finance_test';
if ($env === 'rihla') {
    fwrite(STDERR, "رفض التشغيل: لا يجوز تنفيذ اختبارات على قاعدة التشغيل `rihla`.\n");
    exit(2);
}
$dsn = 'mysql:host=127.0.0.1;port=3307;dbname=' . $env . ';charset=utf8mb4';
try {
    $pdo = new PDO($dsn, 'root', '738155', [
        PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
        PDO::ATTR_EMULATE_PREPARES => false,
    ]);
} catch (\PDOException $e) {
    fwrite(STDERR, "تعذر الاتصال بقاعدة الاختبار {$env}: " . $e->getMessage() . "\n");
    exit(2);
}

exit((new IntegrityTestRunner())->run($pdo));
