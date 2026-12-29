<?php
declare(strict_types=1);

namespace App\Includes;

use App\Classes\Database;
use PDO;

final class AgentService
{
    private AuditLogger $audit;
    private NotificationService $notifications;

    public function __construct(private Database $database)
    {
        $this->audit = new AuditLogger($database);
        $this->notifications = new NotificationService($database);
    }

    /** @return list<array<string, mixed>> */
    public function walletsFor(array $actor): array
    {
        if ($actor['agent_id'] === null) {
            Response::error('هذا المورد مخصص لحسابات الوكلاء فقط.', 'FORBIDDEN', 403);
        }
        return $this->wallets((int) $actor['agent_id']);
    }

    /** @return list<array<string, mixed>> */
    public function transactionsFor(array $actor): array
    {
        if ($actor['agent_id'] === null) {
            Response::error('هذا المورد مخصص لحسابات الوكلاء فقط.', 'FORBIDDEN', 403);
        }
        return $this->transactions((int) $actor['agent_id']);
    }

    /** @return list<array<string, mixed>> */
    public function commissionsFor(array $actor): array
    {
        if ($actor['agent_id'] === null) {
            Response::error('هذا المورد مخصص لحسابات الوكلاء فقط.', 'FORBIDDEN', 403);
        }
        $statement = $this->database->pdo()->prepare(
            'SELECT ac.id, ac.amount, ac.commission_type, ac.rate_value, ac.status, ac.created_at, c.code AS currency_code, c.symbol_ar AS currency_symbol, b.booking_number
             FROM agent_commissions ac INNER JOIN currencies c ON c.id = ac.currency_id INNER JOIN bookings b ON b.id = ac.booking_id
             WHERE ac.agent_id = :agent_id ORDER BY ac.created_at DESC'
        );
        $statement->execute(['agent_id' => $actor['agent_id']]);
        return $statement->fetchAll();
    }

    /** @return list<array<string, mixed>> */
    public function transactionsForAdmin(array $actor, int $agentId): array
    {
        if (!in_array('manage_agents', $actor['permissions'], true) && !in_array('super_admin', $actor['roles'], true)) {
            Response::error('لا تملك صلاحية عرض كشف حساب الوكيل.', 'FORBIDDEN', 403);
        }
        $agent = $this->one($this->database->pdo(), 'SELECT id, company_id FROM agents WHERE id = :id', ['id' => $agentId]);
        if ($agent === null) { Response::error('الوكيل المطلوب غير موجود.', 'NOT_FOUND', 404); }
        if (!in_array('super_admin', $actor['roles'], true) && (int) ($actor['company_id'] ?? 0) !== (int) $agent['company_id']) {
            Response::error('لا يمكن عرض حساب وكيل تابع لشركة أخرى.', 'FORBIDDEN', 403);
        }
        return $this->transactions($agentId);
    }

    /**
     * شحن محفظة الوكيل. محمي من الشحن المزدوج عبر `entry_key` الفريد (FIN-AGT-02):
     * يُقبل مفتاح idempotency اختياري من المستدعي؛ إعادة الإرسال بالمفتاح نفسه تُعيد المحفظة
     * بلا شحن ثانٍ. وفي حال غياب المفتاح يُولَّد مفتاح عشوائي لكل عملية (شحن مستقل مقصود).
     *
     * @return array<string, mixed>
     */
    public function creditWallet(array $actor, int $agentId, array $input, ?string $idempotencyKey = null): array
    {
        if (!in_array('manage_agents', $actor['permissions'], true) && !in_array('super_admin', $actor['roles'], true)) {
            Response::error('لا تملك صلاحية تعديل رصيد الوكلاء.', 'FORBIDDEN', 403);
        }
        $currencyId = filter_var($input['currency_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
        $amount = filter_var($input['amount'] ?? null, FILTER_VALIDATE_FLOAT, ['options' => ['min_range' => 0.01]]);
        $reason = Security::cleanText($input['reason'] ?? null, 500);
        if ($currencyId === false || $amount === false) {
            Response::error('العملة والمبلغ مطلوبان وبقيم صحيحة.', 'VALIDATION_ERROR', 422);
        }
        $entryKey = 'wallet_topup:' . (($idempotencyKey !== null && trim($idempotencyKey) !== '') ? mb_substr(trim($idempotencyKey), 0, 100) : bin2hex(random_bytes(16)));
        return $this->database->transaction(function (PDO $pdo) use ($actor, $agentId, $currencyId, $amount, $reason, $entryKey): array {
            $agent = $this->one($pdo, 'SELECT a.id, a.company_id, a.user_id FROM agents a WHERE a.id = :id FOR UPDATE', ['id' => $agentId]);
            if ($agent === null) {
                Response::error('الوكيل المطلوب غير موجود.', 'NOT_FOUND', 404);
            }
            if (!in_array('super_admin', $actor['roles'], true) && (int) ($actor['company_id'] ?? 0) !== (int) $agent['company_id']) {
                Response::error('لا يمكن تعديل حساب وكيل تابع لشركة أخرى.', 'FORBIDDEN', 403);
            }
            // idempotency: إعادة الإرسال بالمفتاح نفسه لا تُنشئ شحنًا مكررًا.
            $existing = $this->one($pdo, 'SELECT agent_wallet_id FROM agent_wallet_transactions WHERE entry_key = :key LIMIT 1', ['key' => $entryKey]);
            if ($existing !== null) {
                return $this->walletById($pdo, (int) $existing['agent_wallet_id']);
            }
            $wallet = $this->one($pdo, 'SELECT * FROM agent_wallets WHERE agent_id = :agent_id AND currency_id = :currency_id FOR UPDATE', ['agent_id' => $agentId, 'currency_id' => $currencyId]);
            if ($wallet === null) {
                $pdo->prepare('INSERT INTO agent_wallets (agent_id, currency_id, balance) VALUES (:agent_id, :currency_id, 0)')->execute(['agent_id' => $agentId, 'currency_id' => $currencyId]);
                $wallet = $this->one($pdo, 'SELECT * FROM agent_wallets WHERE agent_id = :agent_id AND currency_id = :currency_id FOR UPDATE', ['agent_id' => $agentId, 'currency_id' => $currencyId]);
            }
            $before = (float) $wallet['balance'];
            $after = number_format($before + $amount, 2, '.', '');
            $pdo->prepare('UPDATE agent_wallets SET balance = :balance WHERE id = :id')->execute(['balance' => $after, 'id' => $wallet['id']]);
            $pdo->prepare('INSERT INTO agent_wallet_transactions (agent_wallet_id, transaction_type, credit_amount, balance_before, balance_after, debt_before, debt_after, performed_by_user_id, reason, entry_key) VALUES (:wallet_id, \'top_up\', :credit_amount, :balance_before, :balance_after, :debt_before, :debt_after, :performed_by_user_id, :reason, :entry_key)')->execute([
                'wallet_id' => $wallet['id'], 'credit_amount' => $amount, 'balance_before' => $before, 'balance_after' => $after, 'debt_before' => $wallet['used_debt'], 'debt_after' => $wallet['used_debt'], 'performed_by_user_id' => $actor['id'], 'reason' => $reason, 'entry_key' => $entryKey,
            ]);
            $this->notifications->send((int) $agent['user_id'], (int) $agent['company_id'], 'wallet_top_up', 'تمت إضافة رصيد إلى الحساب', "تمت إضافة رصيد إلى محفظتك. السبب: {$reason}", 'agent_wallet', (int) $wallet['id']);
            $this->audit->log((int) $actor['id'], (int) $agent['company_id'], 'agent_wallet_credited', 'agent_wallet', (int) $wallet['id'], ['balance' => $before], ['balance' => $after, 'reason' => $reason]);
            return $this->walletById($pdo, (int) $wallet['id']);
        });
    }

    /** @return list<array<string, mixed>> */
    public function creditsForAdmin(array $actor, int $agentId): array
    {
        $this->assertManageAgents($actor);
        $this->assertAgentScope($actor, $agentId);
        $statement = $this->database->pdo()->prepare(
            'SELECT tx.id, tx.transaction_type, tx.credit_amount, tx.debit_amount, tx.balance_before, tx.balance_after, tx.reason, tx.created_at,
                    w.currency_id, c.code AS currency_code, c.symbol_ar AS currency_symbol, u.full_name AS performed_by
             FROM agent_wallet_transactions tx INNER JOIN agent_wallets w ON w.id = tx.agent_wallet_id INNER JOIN currencies c ON c.id = w.currency_id
             LEFT JOIN users u ON u.id = tx.performed_by_user_id
             WHERE w.agent_id = :agent_id AND tx.transaction_type = \'top_up\' ORDER BY tx.created_at DESC, tx.id DESC'
        );
        $statement->execute(['agent_id' => $agentId]);
        return $statement->fetchAll();
    }

    /**
     * تصحيح حركة شحن مُرحّلة عبر «عكس موثّق» (RC-5) بدل تعديل الحركة الأصلية:
     *   1) تُسجَّل حركة عكسية (reversal) مرتبطة بالحركة الأصلية عبر reversal_of_transaction_id فتُبطل أثرها.
     *   2) تُسجَّل حركة شحن جديدة بالمبلغ المصحَّح.
     * تبقى الحركة الأصلية محفوظة كما هي ولا تُعدَّل أو تُحذف، ويُمنع العكس المزدوج عبر مفتاح فريد.
     *
     * @param array<string, mixed> $input
     * @return array<string, mixed>
     */
    public function updateCredit(array $actor, int $agentId, int $transactionId, array $input): array
    {
        $this->assertManageAgents($actor);
        $this->assertAgentScope($actor, $agentId);
        $amount = filter_var($input['amount'] ?? null, FILTER_VALIDATE_FLOAT, ['options' => ['min_range' => 0.01]]);
        if ($amount === false) {
            Response::error('المبلغ مطلوب بقيمة صحيحة أكبر من صفر.', 'VALIDATION_ERROR', 422);
        }
        $reason = Security::cleanText($input['reason'] ?? null, 500) ?? 'تصحيح حركة شحن';
        return $this->database->transaction(function (PDO $pdo) use ($actor, $agentId, $transactionId, $amount, $reason): array {
            $transaction = $this->walletTransaction($pdo, $agentId, $transactionId);
            if ((string) $transaction['transaction_type'] !== 'top_up') {
                Response::error('لا يمكن تصحيح إلا حركات الشحن.', 'VALIDATION_ERROR', 422);
            }
            $walletId = (int) $transaction['agent_wallet_id'];
            $base = $this->walletLedgerBase($pdo, $walletId);
            $this->insertReversal($pdo, $walletId, $transactionId, (float) $transaction['credit_amount'], (int) $actor['id'], sprintf('عكس حركة شحن رقم %d قبل تصحيح المبلغ.', $transactionId));
            $this->insertCorrectedCredit($pdo, $walletId, $transactionId, (float) $amount, (int) $actor['id'], $reason);
            $this->recomputeWalletBalances($pdo, $walletId, $base);
            $this->audit->log((int) $actor['id'], null, 'agent_wallet_credit_corrected', 'agent_wallet_transaction', $transactionId, ['credit_amount' => (float) $transaction['credit_amount'], 'reason' => $transaction['reason']], ['reversal_of' => $transactionId, 'new_credit_amount' => (float) $amount, 'reason' => $reason]);
            return $this->walletById($pdo, $walletId);
        });
    }

    /**
     * عكس حركة شحن مُرحّلة عبر «عكس موثّق» (RC-5) بدل حذفها:
     * تبقى الحركة الأصلية محفوظة، وتُضاف حركة عكسية (reversal) مرتبطة بها تُبطل أثرها على الرصيد.
     *
     * @return array<string, mixed>
     */
    public function deleteCredit(array $actor, int $agentId, int $transactionId): array
    {
        $this->assertManageAgents($actor);
        $this->assertAgentScope($actor, $agentId);
        return $this->database->transaction(function (PDO $pdo) use ($actor, $agentId, $transactionId): array {
            $transaction = $this->walletTransaction($pdo, $agentId, $transactionId);
            if ((string) $transaction['transaction_type'] !== 'top_up') {
                Response::error('لا يمكن عكس إلا حركات الشحن.', 'VALIDATION_ERROR', 422);
            }
            $walletId = (int) $transaction['agent_wallet_id'];
            $base = $this->walletLedgerBase($pdo, $walletId);
            $this->insertReversal($pdo, $walletId, $transactionId, (float) $transaction['credit_amount'], (int) $actor['id'], sprintf('عكس حركة شحن رقم %d.', $transactionId));
            $this->recomputeWalletBalances($pdo, $walletId, $base);
            $this->audit->log((int) $actor['id'], null, 'agent_wallet_credit_reversed', 'agent_wallet_transaction', $transactionId, ['credit_amount' => (float) $transaction['credit_amount'], 'reason' => $transaction['reason']], ['reversal_of' => $transactionId]);
            return $this->walletById($pdo, $walletId);
        });
    }

    /**
     * يُسجّل حركة عكسية موثّقة تربط الحركة الأصلية عبر reversal_of_transaction_id وتُبطل أثرها،
     * دون تعديل الأصلية. يمنع تكرار العكس عبر فحص الربط ومفتاح entry_key الفريد.
     */
    private function insertReversal(PDO $pdo, int $walletId, int $originalTransactionId, float $amount, int $actorId, string $reason): void
    {
        $existing = $this->one($pdo, 'SELECT id FROM agent_wallet_transactions WHERE reversal_of_transaction_id = :id LIMIT 1', ['id' => $originalTransactionId]);
        if ($existing !== null) {
            Response::error('تم عكس هذه الحركة مسبقًا، لا يمكن عكسها مرتين.', 'ALREADY_REVERSED', 409);
        }
        $debt = $this->walletDebt($pdo, $walletId);
        $pdo->prepare('INSERT INTO agent_wallet_transactions (agent_wallet_id, booking_id, transaction_type, debit_amount, credit_amount, balance_before, balance_after, debt_before, debt_after, performed_by_user_id, reason, reversal_of_transaction_id, entry_key) VALUES (:wallet_id, NULL, \'reversal\', :debit_amount, 0.00, 0.00, 0.00, :debt_before, :debt_after, :actor, :reason, :reversal_of, :entry_key)')->execute([
            'wallet_id' => $walletId,
            'debit_amount' => number_format(max(0.0, $amount), 2, '.', ''),
            'debt_before' => number_format($debt, 2, '.', ''),
            'debt_after' => number_format($debt, 2, '.', ''),
            'actor' => $actorId,
            'reason' => $reason,
            'reversal_of' => $originalTransactionId,
            'entry_key' => 'credit_reversal:' . $originalTransactionId,
        ]);
    }

    /** يُسجّل حركة شحن جديدة بالمبلغ المصحَّح نتيجة عكس حركة شحن سابقة. */
    private function insertCorrectedCredit(PDO $pdo, int $walletId, int $sourceTransactionId, float $amount, int $actorId, string $reason): void
    {
        $debt = $this->walletDebt($pdo, $walletId);
        $pdo->prepare('INSERT INTO agent_wallet_transactions (agent_wallet_id, booking_id, transaction_type, debit_amount, credit_amount, balance_before, balance_after, debt_before, debt_after, performed_by_user_id, reason, entry_key) VALUES (:wallet_id, NULL, \'top_up\', 0.00, :credit_amount, 0.00, 0.00, :debt_before, :debt_after, :actor, :reason, :entry_key)')->execute([
            'wallet_id' => $walletId,
            'credit_amount' => number_format(max(0.0, $amount), 2, '.', ''),
            'debt_before' => number_format($debt, 2, '.', ''),
            'debt_after' => number_format($debt, 2, '.', ''),
            'actor' => $actorId,
            'reason' => $reason,
            'entry_key' => 'credit_correction:' . $sourceTransactionId,
        ]);
    }

    private function walletDebt(PDO $pdo, int $walletId): float
    {
        $wallet = $this->one($pdo, 'SELECT used_debt FROM agent_wallets WHERE id = :id', ['id' => $walletId]);
        return $wallet === null ? 0.0 : (float) $wallet['used_debt'];
    }

    private function assertManageAgents(array $actor): void
    {
        if (!in_array('manage_agents', $actor['permissions'], true) && !in_array('super_admin', $actor['roles'], true)) {
            Response::error('لا تملك صلاحية تعديل رصيد الوكلاء.', 'FORBIDDEN', 403);
        }
    }

    private function assertAgentScope(array $actor, int $agentId): void
    {
        $agent = $this->one($this->database->pdo(), 'SELECT id, company_id FROM agents WHERE id = :id', ['id' => $agentId]);
        if ($agent === null) {
            Response::error('الوكيل المطلوب غير موجود.', 'NOT_FOUND', 404);
        }
        if (!in_array('super_admin', $actor['roles'], true) && (int) ($actor['company_id'] ?? 0) !== (int) $agent['company_id']) {
            Response::error('لا يمكن تعديل حساب وكيل تابع لشركة أخرى.', 'FORBIDDEN', 403);
        }
    }

    /** @return array<string, mixed> */
    private function walletTransaction(PDO $pdo, int $agentId, int $transactionId): array
    {
        $row = $this->one($pdo, 'SELECT tx.* FROM agent_wallet_transactions tx INNER JOIN agent_wallets w ON w.id = tx.agent_wallet_id WHERE tx.id = :id AND w.agent_id = :agent_id FOR UPDATE', ['id' => $transactionId, 'agent_id' => $agentId]);
        if ($row === null) {
            Response::error('حركة الشحن المطلوبة غير موجودة.', 'NOT_FOUND', 404);
        }
        return $row;
    }

    private function walletLedgerBase(PDO $pdo, int $walletId): float
    {
        $row = $this->one($pdo, 'SELECT balance_before FROM agent_wallet_transactions WHERE agent_wallet_id = :id ORDER BY created_at ASC, id ASC LIMIT 1', ['id' => $walletId]);
        return $row === null ? 0.0 : (float) $row['balance_before'];
    }

    private function recomputeWalletBalances(PDO $pdo, int $walletId, float $base): void
    {
        $statement = $pdo->prepare('SELECT id, credit_amount, debit_amount FROM agent_wallet_transactions WHERE agent_wallet_id = :id ORDER BY created_at ASC, id ASC');
        $statement->execute(['id' => $walletId]);
        $balance = $base;
        $update = $pdo->prepare('UPDATE agent_wallet_transactions SET balance_before = :balance_before, balance_after = :balance_after WHERE id = :id');
        foreach ($statement->fetchAll() as $row) {
            $after = round($balance + (float) $row['credit_amount'] - (float) $row['debit_amount'], 2);
            $update->execute(['balance_before' => number_format($balance, 2, '.', ''), 'balance_after' => number_format($after, 2, '.', ''), 'id' => $row['id']]);
            $balance = $after;
        }
        $pdo->prepare('UPDATE agent_wallets SET balance = :balance WHERE id = :id')->execute(['balance' => number_format($balance, 2, '.', ''), 'id' => $walletId]);
    }

    /** @return array<string, mixed> */
    public function updateFinancialSettings(array $actor, int $agentId, array $input): array
    {
        if (!in_array('manage_agents', $actor['permissions'], true) && !in_array('super_admin', $actor['roles'], true)) {
            Response::error('لا تملك صلاحية تعديل إعدادات الوكيل المالية.', 'FORBIDDEN', 403);
        }
        $currencyId = filter_var($input['currency_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
        $creditLimit = filter_var($input['credit_limit'] ?? null, FILTER_VALIDATE_FLOAT, ['options' => ['min_range' => 0]]);
        $minimumBalance = filter_var($input['minimum_balance'] ?? null, FILTER_VALIDATE_FLOAT, ['options' => ['min_range' => 0]]);
        $creditEnabled = filter_var($input['credit_enabled'] ?? null, FILTER_VALIDATE_BOOLEAN, FILTER_NULL_ON_FAILURE);
        $blockAtMinimum = filter_var($input['block_at_minimum_balance'] ?? null, FILTER_VALIDATE_BOOLEAN, FILTER_NULL_ON_FAILURE);
        $status = (string) ($input['status'] ?? '');
        // حقول العمولة لم تعد ضمن شاشة الإعدادات المالية؛ عند غيابها نحافظ على قيم الوكيل الحالية بدل تصفيرها.
        $hasCommission = array_key_exists('commission_type', $input) || array_key_exists('commission_value', $input);
        $commissionType = $hasCommission ? (string) ($input['commission_type'] ?? '') : null;
        $commissionValue = $hasCommission ? filter_var($input['commission_value'] ?? null, FILTER_VALIDATE_FLOAT, ['options' => ['min_range' => 0]]) : null;
        if ($currencyId === false || $creditLimit === false || $minimumBalance === false || $creditEnabled === null || $blockAtMinimum === null || !in_array($status, ['active', 'financially_blocked', 'suspended'], true) || ($hasCommission && (!in_array($commissionType, ['percentage', 'fixed'], true) || $commissionValue === false))) {
            Response::error('إعدادات الوكيل المالية غير صالحة.', 'VALIDATION_ERROR', 422);
        }
        return $this->database->transaction(function (PDO $pdo) use ($actor, $agentId, $currencyId, $creditLimit, $minimumBalance, $creditEnabled, $blockAtMinimum, $status, $hasCommission, $commissionType, $commissionValue): array {
            $agent = $this->one($pdo, 'SELECT * FROM agents WHERE id = :id FOR UPDATE', ['id' => $agentId]);
            if ($agent === null) {
                Response::error('الوكيل المطلوب غير موجود.', 'NOT_FOUND', 404);
            }
            if (!in_array('super_admin', $actor['roles'], true) && (int) ($actor['company_id'] ?? 0) !== (int) $agent['company_id']) {
                Response::error('لا يمكن تعديل وكيل تابع لشركة أخرى.', 'FORBIDDEN', 403);
            }
            $wallet = $this->one($pdo, 'SELECT * FROM agent_wallets WHERE agent_id = :agent_id AND currency_id = :currency_id FOR UPDATE', ['agent_id' => $agentId, 'currency_id' => $currencyId]);
            if ($wallet === null) {
                $pdo->prepare('INSERT INTO agent_wallets (agent_id, currency_id, balance, credit_limit, minimum_balance) VALUES (:agent_id, :currency_id, 0, :credit_limit, :minimum_balance)')->execute(['agent_id' => $agentId, 'currency_id' => $currencyId, 'credit_limit' => $creditLimit, 'minimum_balance' => $minimumBalance]);
                $wallet = $this->one($pdo, 'SELECT * FROM agent_wallets WHERE agent_id = :agent_id AND currency_id = :currency_id FOR UPDATE', ['agent_id' => $agentId, 'currency_id' => $currencyId]);
            }
            if ((float) $wallet['used_debt'] > $creditLimit) {
                Response::error('لا يمكن خفض الحد الائتماني إلى أقل من الدين المستخدم حاليًا.', 'VALIDATION_ERROR', 409);
            }
            $effectiveCommissionType = $hasCommission ? $commissionType : (string) ($agent['commission_type'] ?? 'percentage');
            $effectiveCommissionValue = $hasCommission ? (float) $commissionValue : (float) ($agent['commission_value'] ?? 0);
            $pdo->prepare('UPDATE agents SET status = :status, credit_enabled = :credit_enabled, block_at_minimum_balance = :block_at_minimum_balance, commission_type = :commission_type, commission_value = :commission_value WHERE id = :id')->execute(['status' => $status, 'credit_enabled' => $creditEnabled ? 1 : 0, 'block_at_minimum_balance' => $blockAtMinimum ? 1 : 0, 'commission_type' => $effectiveCommissionType, 'commission_value' => $effectiveCommissionValue, 'id' => $agentId]);
            $pdo->prepare('UPDATE agent_wallets SET credit_limit = :credit_limit, minimum_balance = :minimum_balance WHERE id = :id')->execute(['credit_limit' => $creditLimit, 'minimum_balance' => $minimumBalance, 'id' => $wallet['id']]);
            $this->audit->log((int) $actor['id'], (int) $agent['company_id'], 'agent_financial_settings_updated', 'agent', $agentId, ['status' => $agent['status'], 'credit_enabled' => $agent['credit_enabled'], 'credit_limit' => $wallet['credit_limit']], ['status' => $status, 'credit_enabled' => $creditEnabled, 'credit_limit' => $creditLimit, 'minimum_balance' => $minimumBalance]);
            $this->notifications->send((int) $agent['user_id'], (int) $agent['company_id'], 'agent_financial_settings_updated', 'تم تحديث إعدادات حسابك', 'تم تعديل إعدادات الائتمان أو الحد المالي لحساب الوكيل.', 'agent', $agentId);
            return $this->walletById($pdo, (int) $wallet['id']);
        });
    }

    /** @return list<array<string, mixed>> */
    private function wallets(int $agentId): array
    {
        // يُطابق حساب الرصيد المتاح نفس قواعد محرّك المحفظة في الإجراء sp_agent_wallet_charge:
        // لا يُحتسب حد الائتمان إلا عند تفعيل credit_enabled، ويُستبعد الحد المحجوز (minimum_balance)
        // عند تفعيل block_at_minimum_balance، بدل جمع حد الائتمان دائمًا.
        $statement = $this->database->pdo()->prepare(
            'SELECT w.id, w.balance, w.credit_limit, w.used_debt, w.minimum_balance, c.code AS currency_code, c.name_ar AS currency_name, c.symbol_ar AS currency_symbol,
                    IF(a.credit_enabled = 1, GREATEST(0, w.credit_limit - w.used_debt), 0) AS credit_available,
                    (GREATEST(0, w.balance - IF(a.block_at_minimum_balance = 1, w.minimum_balance, 0)) + IF(a.credit_enabled = 1, GREATEST(0, w.credit_limit - w.used_debt), 0)) AS booking_available
             FROM agent_wallets w INNER JOIN currencies c ON c.id = w.currency_id INNER JOIN agents a ON a.id = w.agent_id WHERE w.agent_id = :agent_id ORDER BY c.code'
        );
        $statement->execute(['agent_id' => $agentId]);
        return $statement->fetchAll();
    }

    /** @return list<array<string, mixed>> */
    private function transactions(int $agentId): array
    {
        $statement = $this->database->pdo()->prepare(
            'SELECT tx.id, tx.transaction_type, tx.debit_amount, tx.credit_amount, tx.balance_before, tx.balance_after, tx.debt_before, tx.debt_after, tx.reason, tx.created_at,
                    c.code AS currency_code, c.symbol_ar AS currency_symbol, b.booking_number, co.trade_name AS company_name, u.full_name AS performed_by, w.currency_id,
                    br.request_number, br.request_type, br.price_difference,
                    t.trip_number, t.departure_at, t.agent_commission_type AS trip_commission_type, nt.trip_number AS new_trip_number, nt.departure_at AS new_departure_at,
                    (SELECT CONCAT(bs.origin_name_ar, \' → \', bs.destination_name_ar) FROM booking_segments bs WHERE bs.booking_id = tx.booking_id ORDER BY bs.id LIMIT 1) AS route_label,
                    (SELECT p.full_name_ar FROM booking_passengers bp INNER JOIN passengers p ON p.id = bp.passenger_id WHERE bp.booking_id = tx.booking_id ORDER BY bp.id LIMIT 1) AS passenger_name,
                    ac.amount AS commission_amount, ac.commission_type, ac.rate_value AS commission_rate, ac.status AS commission_status
             FROM agent_wallet_transactions tx INNER JOIN agent_wallets w ON w.id = tx.agent_wallet_id INNER JOIN currencies c ON c.id = w.currency_id
             LEFT JOIN bookings b ON b.id = tx.booking_id
             LEFT JOIN companies co ON co.id = b.company_id
             LEFT JOIN booking_requests br ON br.id = (SELECT br2.id FROM booking_requests br2 WHERE br2.booking_id = tx.booking_id ORDER BY br2.id DESC LIMIT 1)
             LEFT JOIN trips t ON t.id = b.trip_id
             LEFT JOIN trips nt ON nt.id = br.new_trip_id
             LEFT JOIN agent_commissions ac ON ac.booking_id = tx.booking_id
             LEFT JOIN users u ON u.id = tx.performed_by_user_id
             WHERE w.agent_id = :agent_id ORDER BY tx.created_at DESC, tx.id DESC'
        );
        $statement->execute(['agent_id' => $agentId]);
        return $statement->fetchAll();
    }

    /** @return array<string, mixed> */
    private function walletById(PDO $pdo, int $walletId): array
    {
        $statement = $pdo->prepare('SELECT w.id, w.balance, w.credit_limit, w.used_debt, w.minimum_balance, c.code AS currency_code, c.symbol_ar AS currency_symbol FROM agent_wallets w INNER JOIN currencies c ON c.id = w.currency_id WHERE w.id = :id');
        $statement->execute(['id' => $walletId]);
        return $statement->fetch() ?: [];
    }

    /** @param array<string, mixed> $params @return array<string, mixed>|null */
    private function one(PDO $pdo, string $sql, array $params): ?array
    {
        $statement = $pdo->prepare($sql);
        $statement->execute($params);
        $result = $statement->fetch();
        return is_array($result) ? $result : null;
    }
}
