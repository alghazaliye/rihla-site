<?php
declare(strict_types=1);

namespace App\Includes;

use App\Classes\Database;
use PDO;

final class CompanyFinanceService
{
    public function __construct(private Database $database)
    {
    }

    /** @return array<string, mixed> */
    public function summary(array $actor, ?int $requestedCompanyId = null): array
    {
        $companyId = $this->resolveCompanyId($actor, $requestedCompanyId);
        $pdo = $this->database->pdo();
        $company = $this->one($pdo, 'SELECT id, legal_name, trade_name, base_currency_id FROM companies WHERE id = :id', ['id' => $companyId]);
        if ($company === null) {
            Response::error('الشركة المطلوبة غير موجودة.', 'NOT_FOUND', 404);
        }
        $accounts = $pdo->prepare(
            'SELECT a.id, a.account_code, a.name_ar, a.account_type, a.current_balance, a.is_active,
                    c.id AS currency_id, c.code AS currency_code, c.name_ar AS currency_name, c.symbol_ar AS currency_symbol
             FROM accounts a INNER JOIN currencies c ON c.id = a.currency_id
             WHERE a.company_id = :company_id ORDER BY c.code, a.account_code'
        );
        $accounts->execute(['company_id' => $companyId]);
        $settings = $this->settings($pdo, $companyId, (int) $company['base_currency_id']);
        return ['company' => $company, 'accounts' => $accounts->fetchAll(), 'settings' => $settings];
    }

    /** @return list<array<string, mixed>> */
    public function transactions(array $actor, ?int $requestedCompanyId = null, ?string $startDate = null, ?string $endDate = null): array
    {
        $companyId = $this->resolveCompanyId($actor, $requestedCompanyId);
        $params = ['company_id' => $companyId];
        $where = 'a.company_id = :company_id';
        if ($startDate !== null && preg_match('/^\d{4}-\d{2}-\d{2}$/', $startDate) === 1) {
            $where .= ' AND tx.created_at >= :start_date';
            $params['start_date'] = $startDate . ' 00:00:00';
        }
        if ($endDate !== null && preg_match('/^\d{4}-\d{2}-\d{2}$/', $endDate) === 1) {
            $where .= ' AND tx.created_at <= :end_date';
            $params['end_date'] = $endDate . ' 23:59:59';
        }
        $statement = $this->database->pdo()->prepare(
            "SELECT tx.id, tx.transaction_type, tx.debit_amount, tx.credit_amount, tx.reference_type, tx.reference_id,
                    tx.note_ar, tx.created_at, a.id AS account_id, a.account_code, a.name_ar AS account_name,
                    c.code AS currency_code, c.name_ar AS currency_name, c.symbol_ar AS currency_symbol,
                    b.booking_number, b.status AS booking_status, u.full_name AS created_by
             FROM account_transactions tx
             INNER JOIN accounts a ON a.id = tx.account_id
             INNER JOIN currencies c ON c.id = a.currency_id
             LEFT JOIN bookings b ON b.id = tx.booking_id
             LEFT JOIN users u ON u.id = tx.created_by_user_id
             WHERE {$where} ORDER BY tx.created_at DESC, tx.id DESC LIMIT 500"
        );
        $statement->execute($params);
        return $statement->fetchAll();
    }

    /** @return array<string, mixed> */
    public function updateSettings(array $actor, int $companyId, array $input): array
    {
        $this->assertCompanyScope($actor, $companyId, true);
        $settlementDays = filter_var($input['settlement_cycle_days'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1, 'max_range' => 365]]);
        $paymentDueDays = filter_var($input['payment_due_days'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 0, 'max_range' => 365]]);
        $creditLimit = filter_var($input['credit_limit_amount'] ?? null, FILTER_VALIDATE_FLOAT, ['options' => ['min_range' => 0]]);
        $allowAgentCredit = filter_var($input['allow_agent_credit'] ?? null, FILTER_VALIDATE_BOOLEAN, FILTER_NULL_ON_FAILURE);
        $notesInput = trim((string) ($input['notes_ar'] ?? ''));
        $notes = $notesInput === '' ? '' : Security::cleanText($notesInput, 500);
        if ($settlementDays === false || $paymentDueDays === false || $creditLimit === false || $allowAgentCredit === null) {
            Response::error('تحقق من إعدادات التسوية والاستحقاق والائتمان.', 'VALIDATION_ERROR', 422);
        }
        $pdo = $this->database->pdo();
        $company = $this->one($pdo, 'SELECT id FROM companies WHERE id = :id', ['id' => $companyId]);
        if ($company === null) {
            Response::error('الشركة المطلوبة غير موجودة.', 'NOT_FOUND', 404);
        }
        $statement = $pdo->prepare(
            'INSERT INTO company_financial_settings (company_id, settlement_cycle_days, payment_due_days, credit_limit_amount, allow_agent_credit, notes_ar, updated_by_user_id)
             VALUES (:company_id, :settlement_cycle_days, :payment_due_days, :credit_limit_amount, :allow_agent_credit, :notes_ar, :updated_by_user_id)
             ON DUPLICATE KEY UPDATE settlement_cycle_days = VALUES(settlement_cycle_days), payment_due_days = VALUES(payment_due_days), credit_limit_amount = VALUES(credit_limit_amount), allow_agent_credit = VALUES(allow_agent_credit), notes_ar = VALUES(notes_ar), updated_by_user_id = VALUES(updated_by_user_id)'
        );
        $statement->execute([
            'company_id' => $companyId,
            'settlement_cycle_days' => $settlementDays,
            'payment_due_days' => $paymentDueDays,
            'credit_limit_amount' => $creditLimit,
            'allow_agent_credit' => $allowAgentCredit ? 1 : 0,
            'notes_ar' => $notes !== '' ? $notes : null,
            'updated_by_user_id' => $actor['id'],
        ]);
        return $this->settings($pdo, $companyId, null);
    }

    /** @return array<string, mixed> */
    public function accounts(array $actor, ?int $requestedCompanyId = null): array
    {
        $companyId = $this->resolveCompanyId($actor, $requestedCompanyId);
        return ['items' => $this->summary($actor, $companyId)['accounts']];
    }

    /** @return list<array<string, mixed>> */
    public function vouchers(array $actor, ?int $requestedCompanyId = null, array $filters = []): array
    {
        $companyId = $this->resolveCompanyId($actor, $requestedCompanyId);
        $params = ['company_id' => $companyId];
        $where = 'v.company_id = :company_id';
        $type = (string) ($filters['voucher_type'] ?? '');
        if (in_array($type, ['receipt', 'payment'], true)) {
            $where .= ' AND v.voucher_type = :voucher_type';
            $params['voucher_type'] = $type;
        }
        $status = (string) ($filters['status'] ?? '');
        if (in_array($status, ['draft', 'posted', 'cancelled'], true)) {
            $where .= ' AND v.status = :status';
            $params['status'] = $status;
        }
        $partyType = (string) ($filters['party_type'] ?? '');
        if (in_array($partyType, ['agent', 'customer', 'company', 'other'], true)) {
            $where .= ' AND v.party_type = :party_type';
            $params['party_type'] = $partyType;
        }
        $from = (string) ($filters['date_from'] ?? '');
        if (preg_match('/^\d{4}-\d{2}-\d{2}$/', $from) === 1) {
            $where .= ' AND v.created_at >= :date_from';
            $params['date_from'] = $from . ' 00:00:00';
        }
        $to = (string) ($filters['date_to'] ?? '');
        if (preg_match('/^\d{4}-\d{2}-\d{2}$/', $to) === 1) {
            $where .= ' AND v.created_at <= :date_to';
            $params['date_to'] = $to . ' 23:59:59';
        }
        $statement = $this->database->pdo()->prepare(
            "SELECT v.id, v.voucher_number, v.voucher_type, v.amount, v.party_type, v.party_id, v.party_name,
                    v.payment_method, v.description_ar, v.status, v.created_at, v.posted_at, v.cancelled_at,
                    c.code AS currency_code, c.symbol_ar AS currency_symbol,
                    a.name_ar AS account_name, u.full_name AS created_by
             FROM vouchers v
             INNER JOIN currencies c ON c.id = v.currency_id
             LEFT JOIN accounts a ON a.id = v.account_id
             LEFT JOIN users u ON u.id = v.created_by_user_id
             WHERE {$where} ORDER BY v.created_at DESC, v.id DESC LIMIT 500"
        );
        $statement->execute($params);
        return $statement->fetchAll();
    }

    /** @return array<string, mixed> */
    public function createVoucher(array $actor, array $input): array
    {
        $requested = isset($input['company_id']) && $input['company_id'] !== '' ? (int) $input['company_id'] : null;
        $companyId = $this->resolveCompanyId($actor, $requested);
        $this->assertFinanceWrite($actor);
        $voucherType = (string) ($input['voucher_type'] ?? '');
        $currencyId = filter_var($input['currency_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
        $accountId = filter_var($input['account_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
        $amount = filter_var($input['amount'] ?? null, FILTER_VALIDATE_FLOAT, ['options' => ['min_range' => 0.01]]);
        $partyType = (string) ($input['party_type'] ?? 'other');
        $partyId = filter_var($input['party_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
        $partyNameInput = trim((string) ($input['party_name'] ?? ''));
        $partyName = $partyNameInput === '' ? '' : Security::cleanText($partyNameInput, 180);
        $paymentMethod = (string) ($input['payment_method'] ?? 'cash');
        $bankId = filter_var($input['bank_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
        $descriptionInput = trim((string) ($input['description_ar'] ?? ''));
        $description = $descriptionInput === '' ? '' : Security::cleanText($descriptionInput, 500);
        if (!in_array($voucherType, ['receipt', 'payment'], true) || $currencyId === false || $amount === false
            || !in_array($partyType, ['agent', 'customer', 'company', 'other'], true)
            || !in_array($paymentMethod, ['cash', 'bank_transfer', 'wallet', 'card', 'other'], true)) {
            Response::error('تحقق من نوع السند والعملة والمبلغ وبيانات الطرف وطريقة الدفع.', 'VALIDATION_ERROR', 422);
        }
        return $this->database->transaction(function (PDO $pdo) use ($actor, $companyId, $voucherType, $currencyId, $accountId, $amount, $partyType, $partyId, $partyName, $paymentMethod, $bankId, $description): array {
            if ($this->one($pdo, 'SELECT id FROM currencies WHERE id = :id AND is_active = 1', ['id' => $currencyId]) === null) {
                Response::error('العملة المختارة غير متاحة.', 'VALIDATION_ERROR', 422);
            }
            $account = null;
            if ($accountId !== false) {
                $account = $this->one($pdo, 'SELECT id FROM accounts WHERE id = :id AND company_id = :company_id', ['id' => $accountId, 'company_id' => $companyId]);
                if ($account === null) {
                    Response::error('الحساب المختار لا يتبع هذه الشركة.', 'VALIDATION_ERROR', 422);
                }
            }
            $prefix = $voucherType === 'receipt' ? 'RCP' : 'PAY';
            $seq = $pdo->prepare("SELECT COALESCE(MAX(CAST(SUBSTRING_INDEX(voucher_number, '-', -1) AS UNSIGNED)), 0) FROM vouchers WHERE company_id = :company_id AND voucher_type = :voucher_type");
            $seq->execute(['company_id' => $companyId, 'voucher_type' => $voucherType]);
            $voucherNumber = $prefix . '-' . str_pad((string) ((int) $seq->fetchColumn() + 1), 6, '0', STR_PAD_LEFT);
            $pdo->prepare('INSERT INTO vouchers (company_id, currency_id, account_id, voucher_number, voucher_type, amount, party_type, party_id, party_name, payment_method, bank_id, description_ar, status, created_by_user_id, posted_at) VALUES (:company_id, :currency_id, :account_id, :voucher_number, :voucher_type, :amount, :party_type, :party_id, :party_name, :payment_method, :bank_id, :description_ar, \'posted\', :created_by_user_id, NOW())')->execute([
                'company_id' => $companyId,
                'currency_id' => $currencyId,
                'account_id' => $account === null ? null : (int) $account['id'],
                'voucher_number' => $voucherNumber,
                'voucher_type' => $voucherType,
                'amount' => $amount,
                'party_type' => $partyType,
                'party_id' => $partyId === false ? null : (int) $partyId,
                'party_name' => $partyName !== '' ? $partyName : null,
                'payment_method' => $paymentMethod,
                'bank_id' => $bankId === false ? null : (int) $bankId,
                'description_ar' => $description !== '' ? $description : null,
                'created_by_user_id' => (int) $actor['id'],
            ]);
            $voucherId = (int) $pdo->lastInsertId();
            if ($account !== null) {
                $this->postVoucherToAccount($pdo, $accountId, $voucherType, $amount, $voucherId, $voucherNumber, (int) $actor['id']);
            }
            return ['id' => $voucherId, 'voucher_number' => $voucherNumber];
        });
    }

    /** @return array<string, mixed> */
    public function cancelVoucher(array $actor, int $voucherId): array
    {
        $this->assertFinanceWrite($actor);
        $pdo = $this->database->pdo();
        $voucher = $this->one($pdo, 'SELECT id, company_id, account_id, voucher_type, amount, voucher_number, status FROM vouchers WHERE id = :id', ['id' => $voucherId]);
        if ($voucher === null) {
            Response::error('السند غير موجود.', 'NOT_FOUND', 404);
        }
        $this->assertCompanyScope($actor, (int) $voucher['company_id']);
        if ((string) $voucher['status'] !== 'posted') {
            Response::error('لا يمكن إلغاء سند غير مُرحّل.', 'VALIDATION_ERROR', 422);
        }
        return $this->database->transaction(function (PDO $pdo) use ($voucher, $actor): array {
            if ($voucher['account_id'] !== null) {
                $reverseType = (string) $voucher['voucher_type'] === 'receipt' ? 'payment' : 'receipt';
                $this->postVoucherToAccount($pdo, (int) $voucher['account_id'], $reverseType, (float) $voucher['amount'], (int) $voucher['id'], (string) $voucher['voucher_number'] . '-REV', (int) $actor['id']);
            }
            $pdo->prepare("UPDATE vouchers SET status = 'cancelled', cancelled_at = NOW() WHERE id = :id")->execute(['id' => $voucher['id']]);
            return ['id' => (int) $voucher['id'], 'status' => 'cancelled'];
        });
    }

    /** @return list<array<string, mixed>> */
    public function expenses(array $actor, ?int $requestedCompanyId = null, array $filters = []): array
    {
        $companyId = $this->resolveCompanyId($actor, $requestedCompanyId);
        $params = ['company_id' => $companyId];
        $where = 'e.company_id = :company_id';
        $from = (string) ($filters['date_from'] ?? '');
        if (preg_match('/^\d{4}-\d{2}-\d{2}$/', $from) === 1) {
            $where .= ' AND e.expense_date >= :date_from';
            $params['date_from'] = $from;
        }
        $to = (string) ($filters['date_to'] ?? '');
        if (preg_match('/^\d{4}-\d{2}-\d{2}$/', $to) === 1) {
            $where .= ' AND e.expense_date <= :date_to';
            $params['date_to'] = $to;
        }
        $categoryInput = trim((string) ($filters['category'] ?? ''));
        $category = $categoryInput === '' ? '' : Security::cleanText($categoryInput, 160);
        if ($category !== '') {
            $where .= ' AND e.category_ar LIKE :category';
            $params['category'] = '%' . $category . '%';
        }
        $statement = $this->database->pdo()->prepare(
            "SELECT e.id, e.amount, e.category_ar, e.description_ar, e.expense_date, e.created_at, e.status,
                    c.code AS currency_code, c.symbol_ar AS currency_symbol, u.full_name AS created_by
             FROM expenses e
             INNER JOIN currencies c ON c.id = e.currency_id
             LEFT JOIN users u ON u.id = e.recorded_by_user_id
             WHERE {$where} ORDER BY e.expense_date DESC, e.id DESC LIMIT 500"
        );
        $statement->execute($params);
        return $statement->fetchAll();
    }

    /** @return array<string, mixed> */
    public function createExpense(array $actor, array $input): array
    {
        $requested = isset($input['company_id']) && $input['company_id'] !== '' ? (int) $input['company_id'] : null;
        $companyId = $this->resolveCompanyId($actor, $requested);
        $this->assertFinanceWrite($actor);
        $currencyId = filter_var($input['currency_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
        $accountId = filter_var($input['account_id'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
        $amount = filter_var($input['amount'] ?? null, FILTER_VALIDATE_FLOAT, ['options' => ['min_range' => 0.01]]);
        $categoryInput = trim((string) ($input['category_ar'] ?? ''));
        $category = $categoryInput === '' ? '' : Security::cleanText($categoryInput, 160);
        $descriptionInput = trim((string) ($input['description_ar'] ?? ''));
        $description = $descriptionInput === '' ? '' : Security::cleanText($descriptionInput, 500);
        $expenseDate = trim((string) ($input['expense_date'] ?? ''));
        if ($currencyId === false || $amount === false || mb_strlen($category) < 2 || preg_match('/^\d{4}-\d{2}-\d{2}$/', $expenseDate) !== 1) {
            Response::error('تحقق من التصنيف والعملة والمبلغ والتاريخ.', 'VALIDATION_ERROR', 422);
        }
        return $this->database->transaction(function (PDO $pdo) use ($actor, $companyId, $currencyId, $accountId, $amount, $category, $description, $expenseDate): array {
            // الترحيل بقيد مزدوج عبر الإجراء sp_expense_create (FIN-02 / FIN-11).
            $result = $this->callProcedure($pdo, 'sp_expense_create', [
                'p_actor_user_id' => (int) $actor['id'],
                'p_company_id' => $companyId,
                'p_currency_id' => $currencyId,
                'p_amount' => $amount,
                'p_category' => $category,
                'p_description' => $description !== '' ? $description : null,
                'p_expense_date' => $expenseDate,
                'p_account_id' => $accountId === false ? null : (int) $accountId,
            ], ['p_expense_id', 'p_error']);
            $this->failFromProcedure($result['p_error'] ?? null);
            return ['id' => (int) ($result['p_expense_id'] ?? 0)];
        });
    }

    /** @return array<string, mixed> */
    public function cancelExpense(array $actor, int $expenseId): array
    {
        $this->assertFinanceWrite($actor);
        return $this->database->transaction(function (PDO $pdo) use ($actor, $expenseId): array {
            $expense = $this->one($pdo, 'SELECT id, company_id, status FROM expenses WHERE id = :id', ['id' => $expenseId]);
            if ($expense === null) {
                Response::error('المصروف غير موجود.', 'NOT_FOUND', 404);
            }
            $this->assertCompanyScope($actor, (int) $expense['company_id']);
            if ((string) $expense['status'] === 'reversed') {
                Response::error('تم عكس هذا المصروف مسبقًا.', 'VALIDATION_ERROR', 422);
            }
            // عكس القيد المزدوج ووسم المصروف كمعكوس عبر الإجراء (FIN-05).
            $result = $this->callProcedure($pdo, 'sp_expense_reverse', [
                'p_expense_id' => $expenseId,
                'p_actor_user_id' => (int) $actor['id'],
                'p_reason' => 'إلغاء المصروف ' . $expenseId,
            ], ['p_error']);
            $this->failFromProcedure($result['p_error'] ?? null);
            return ['id' => $expenseId, 'status' => 'reversed'];
        });
    }

    /**
     * ميزان المراجعة للشركة: أرصدة الحسابات وإجماليات المدين/الدائن.
     *
     * @return array<string, mixed>
     */
    public function trialBalance(array $actor, ?int $requestedCompanyId = null): array
    {
        $companyId = $this->resolveCompanyId($actor, $requestedCompanyId);
        $statement = $this->database->pdo()->prepare(
            'SELECT account_id, account_code, name_ar, account_type, current_balance, total_debit, total_credit, net_movement
               FROM v_trial_balance WHERE company_id = :company_id ORDER BY account_code'
        );
        $statement->execute(['company_id' => $companyId]);
        $rows = $statement->fetchAll();
        $totalDebit = 0.0;
        $totalCredit = 0.0;
        foreach ($rows as $row) {
            $totalDebit += (float) $row['total_debit'];
            $totalCredit += (float) $row['total_credit'];
        }
        return [
            'items' => $rows,
            'totals' => [
                'debit' => round($totalDebit, 2),
                'credit' => round($totalCredit, 2),
                'difference' => round($totalDebit - $totalCredit, 2),
                'balanced' => abs($totalDebit - $totalCredit) <= 0.009,
            ],
        ];
    }

    /**
     * فحص تكامل الدفاتر (توازن القيود، القيود المعلّقة على حجوزات محذوفة، التكرار).
     *
     * @return list<array<string, mixed>>
     */
    public function integrity(array $actor): array
    {
        if (!in_array('super_admin', $actor['roles'] ?? [], true) && !in_array('manage_payments', $actor['permissions'] ?? [], true) && !in_array('view_financial_reports', $actor['permissions'] ?? [], true)) {
            Response::error('لا تملك صلاحية عرض فحص تكامل الدفاتر.', 'FORBIDDEN', 403);
        }
        return $this->database->pdo()->query('SELECT issue_code, issue_title, metric, severity FROM v_accounting_integrity')->fetchAll();
    }

    /**
     * يُنفّذ إجراءً مخزّنًا بمعاملات إدخال مسمّاة ومعاملات إخراج (OUT) عبر متغيّرات جلسة.
     *
     * @param array<string, mixed> $inParams اسم المعامل => القيمة
     * @param list<string> $outParams أسماء معاملات الإخراج
     * @return array<string, mixed>
     */
    private function callProcedure(PDO $pdo, string $procedure, array $inParams, array $outParams = []): array
    {
        $placeholders = [];
        $bindings = [];
        foreach ($inParams as $name => $value) {
            $placeholder = ':' . $name;
            $placeholders[] = $placeholder;
            $bindings[$placeholder] = $value;
        }
        foreach ($outParams as $name) {
            $placeholders[] = '@' . $name;
        }
        $statement = $pdo->prepare(sprintf('CALL `%s`(%s)', preg_replace('/[^a-zA-Z0-9_]/', '', $procedure), implode(', ', $placeholders)));
        foreach ($bindings as $placeholder => $value) {
            $statement->bindValue($placeholder, $value, is_int($value) ? PDO::PARAM_INT : PDO::PARAM_STR);
        }
        $statement->execute();
        while ($statement->nextRowset()) {
        }
        if ($outParams === []) {
            return [];
        }
        $columns = [];
        foreach ($outParams as $name) {
            $columns[] = '@' . $name . ' AS `' . preg_replace('/[^a-zA-Z0-9_]/', '', $name) . '`';
        }
        $row = $this->one($pdo, 'SELECT ' . implode(', ', $columns), []);
        return is_array($row) ? $row : [];
    }

    private function failFromProcedure(?string $error): void
    {
        $error = trim((string) $error);
        if ($error === '') {
            return;
        }
        $parts = explode('|', $error, 2);
        $code = trim($parts[0]) !== '' ? trim($parts[0]) : 'PROCEDURE_ERROR';
        $message = trim($parts[1] ?? '') !== '' ? trim($parts[1]) : 'تعذر تنفيذ العملية.';
        Response::error($message, $code, in_array($code, ['NOT_FOUND'], true) ? 404 : (str_starts_with($code, 'FORBIDDEN') ? 403 : 422));
    }

    private function postVoucherToAccount(PDO $pdo, int $accountId, string $voucherType, float $amount, int $voucherId, string $voucherNumber, int $actorId): void
    {
        $isReceipt = $voucherType === 'receipt';
        $pdo->prepare('INSERT INTO account_transactions (account_id, transaction_type, debit_amount, credit_amount, reference_type, reference_id, note_ar, created_by_user_id) VALUES (:account_id, :transaction_type, :debit_amount, :credit_amount, \'voucher\', :reference_id, :note_ar, :created_by_user_id)')->execute([
            'account_id' => $accountId,
            'transaction_type' => $isReceipt ? 'voucher_receipt' : 'voucher_payment',
            'debit_amount' => $isReceipt ? $amount : 0,
            'credit_amount' => $isReceipt ? 0 : $amount,
            'reference_id' => $voucherId,
            'note_ar' => ($isReceipt ? 'سند قبض ' : 'سند صرف ') . $voucherNumber,
            'created_by_user_id' => $actorId,
        ]);
        $pdo->prepare('UPDATE accounts SET current_balance = current_balance + :delta WHERE id = :id')->execute([
            'delta' => $isReceipt ? $amount : -$amount,
            'id' => $accountId,
        ]);
    }

    private function assertFinanceWrite(array $actor): void
    {
        if (in_array('super_admin', $actor['roles'] ?? [], true)) {
            return;
        }
        $permissions = $actor['permissions'] ?? [];
        if (!in_array('manage_company_finance', $permissions, true) && !in_array('manage_payments', $permissions, true)) {
            Response::error('لا تملك صلاحية إدارة مالية الشركة.', 'FORBIDDEN', 403);
        }
    }

    private function resolveCompanyId(array $actor, ?int $requestedCompanyId): int
    {
        $isSuper = in_array('super_admin', $actor['roles'] ?? [], true);
        $companyId = $requestedCompanyId ?: (int) ($actor['company_id'] ?? 0);
        if (!$isSuper && $companyId !== (int) ($actor['company_id'] ?? 0)) {
            Response::error('لا يمكن الوصول إلى بيانات شركة أخرى.', 'FORBIDDEN', 403);
        }
        if ($companyId < 1) {
            Response::error('لم يتم تحديد الشركة المرتبطة بحسابك.', 'VALIDATION_ERROR', 422);
        }
        return $companyId;
    }

    private function assertCompanyScope(array $actor, int $companyId, bool $write = false): void
    {
        if (!in_array('super_admin', $actor['roles'] ?? [], true) && (int) ($actor['company_id'] ?? 0) !== $companyId) {
            Response::error('لا يمكن تعديل إعدادات شركة أخرى.', 'FORBIDDEN', 403);
        }
        if ($write && !in_array('manage_payments', $actor['permissions'] ?? [], true) && !in_array('super_admin', $actor['roles'] ?? [], true)) {
            Response::error('لا تملك صلاحية تعديل الإعدادات المالية للشركة.', 'FORBIDDEN', 403);
        }
    }

    /** @return array<string, mixed> */
    private function settings(PDO $pdo, int $companyId, ?int $baseCurrencyId): array
    {
        $row = $this->one($pdo, 'SELECT company_id, settlement_cycle_days, payment_due_days, credit_limit_amount, allow_agent_credit, notes_ar, updated_by_user_id, updated_at FROM company_financial_settings WHERE company_id = :company_id', ['company_id' => $companyId]);
        return $row ?: [
            'company_id' => $companyId,
            'settlement_cycle_days' => 7,
            'payment_due_days' => 0,
            'credit_limit_amount' => '0.00',
            'allow_agent_credit' => 0,
            'notes_ar' => null,
            'updated_by_user_id' => null,
            'updated_at' => null,
            'base_currency_id' => $baseCurrencyId,
        ];
    }

    /** @param array<string, mixed> $params @return array<string, mixed>|null */
    private function one(PDO $pdo, string $sql, array $params): ?array
    {
        $statement = $pdo->prepare($sql);
        $statement->execute($params);
        $row = $statement->fetch();
        return is_array($row) ? $row : null;
    }
}

// Runtime-safe migration for installations that use the existing schema.sql without a separate migration runner.
try {
    $GLOBALS['database']?->pdo()->exec("CREATE TABLE IF NOT EXISTS company_financial_settings (company_id BIGINT UNSIGNED NOT NULL PRIMARY KEY, settlement_cycle_days SMALLINT UNSIGNED NOT NULL DEFAULT 7, payment_due_days SMALLINT UNSIGNED NOT NULL DEFAULT 0, credit_limit_amount DECIMAL(14,2) NOT NULL DEFAULT 0, allow_agent_credit TINYINT(1) NOT NULL DEFAULT 0, notes_ar VARCHAR(500) NULL, updated_by_user_id BIGINT UNSIGNED NULL, updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP, CONSTRAINT fk_company_fin_settings_company FOREIGN KEY (company_id) REFERENCES companies(id) ON DELETE CASCADE, CONSTRAINT fk_company_fin_settings_user FOREIGN KEY (updated_by_user_id) REFERENCES users(id) ON DELETE SET NULL) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci");
} catch (\Throwable $ignored) {
    // The service will report a normal API error if the database is unavailable.
}

// Runtime-safe creation of the vouchers table for installations without a migration runner.
try {
    $GLOBALS['database']?->pdo()->exec("CREATE TABLE IF NOT EXISTS vouchers (id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY, company_id BIGINT UNSIGNED NOT NULL, currency_id BIGINT UNSIGNED NOT NULL, account_id BIGINT UNSIGNED NULL, voucher_number VARCHAR(32) NOT NULL, voucher_type ENUM('receipt','payment') NOT NULL, amount DECIMAL(14,2) NOT NULL DEFAULT 0, party_type ENUM('agent','customer','company','other') NOT NULL DEFAULT 'other', party_id BIGINT UNSIGNED NULL, party_name VARCHAR(180) NULL, payment_method ENUM('cash','bank_transfer','wallet','card','other') NOT NULL DEFAULT 'cash', bank_id BIGINT UNSIGNED NULL, booking_id BIGINT UNSIGNED NULL, description_ar VARCHAR(500) NULL, status ENUM('draft','posted','cancelled') NOT NULL DEFAULT 'posted', created_by_user_id BIGINT UNSIGNED NULL, posted_at DATETIME NULL, cancelled_at DATETIME NULL, created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP, updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP, UNIQUE KEY uq_vouchers_company_number (company_id, voucher_number), INDEX idx_vouchers_company_date (company_id, created_at), INDEX idx_vouchers_type_status (voucher_type, status), INDEX idx_vouchers_party (party_type, party_id), CONSTRAINT fk_vouchers_company FOREIGN KEY (company_id) REFERENCES companies(id) ON DELETE CASCADE, CONSTRAINT fk_vouchers_currency FOREIGN KEY (currency_id) REFERENCES currencies(id), CONSTRAINT fk_vouchers_account FOREIGN KEY (account_id) REFERENCES accounts(id) ON DELETE SET NULL, CONSTRAINT fk_vouchers_bank FOREIGN KEY (bank_id) REFERENCES banks(id) ON DELETE SET NULL, CONSTRAINT fk_vouchers_booking FOREIGN KEY (booking_id) REFERENCES bookings(id) ON DELETE SET NULL, CONSTRAINT fk_vouchers_user FOREIGN KEY (created_by_user_id) REFERENCES users(id) ON DELETE SET NULL) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci");
} catch (\Throwable $ignored) {
    // The service will report a normal API error if the database is unavailable.
}
