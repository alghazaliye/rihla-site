<?php
declare(strict_types=1);

namespace App\Includes;

use App\Classes\Database;
use PDO;

/**
 * إدارة الحوكمة المستقلة لكل شركة: مدن الشركة (تجميد/تفعيل) وعملاتها (تفعيل/تعطيل،
 * العملة الافتراضية، وسعر الصرف الخاص مع سجل تاريخي).
 *
 * - البيانات المرجعية (cities/currencies) تبقى عامة مشتركة لكل المنصة.
 * - حالة كل شركة تُخزَّن في علاقة مستقلة (company_cities / company_currencies) دون تكرار السجل العام.
 * - تغييرات سعر الصرف تُسجَّل بتاريخها في company_exchange_rate_logs ولا تمس العمليات المالية السابقة.
 * - الشركة تُشتق من الجلسة عبر TenantScope؛ مدير النظام يحدّد الشركة صراحةً.
 */
final class CompanyGovernanceService
{
    private AuditLogger $audit;

    public function __construct(private Database $database)
    {
        $this->audit = new AuditLogger($database);
    }

    // ---------------------------------------------------------------------
    // المدن
    // ---------------------------------------------------------------------

    /**
     * قائمة المدن العامة النشطة مع حالة الشركة لكل مدينة.
     *
     * @param array<string, mixed> $actor
     * @return array<string, mixed>
     */
    public function cities(array $actor, ?int $requestedCompanyId = null): array
    {
        $this->assertPermission($actor, ['manage_company_cities', 'manage_settings', 'manage_countries']);
        $companyId = $this->resolveCompanyId($actor, $requestedCompanyId);
        $items = $this->all(
            'SELECT c.id, c.name_ar, c.is_active, co.id AS country_id, co.name_ar AS country_name, cc.status AS company_status
             FROM cities c
             INNER JOIN countries co ON co.id = c.country_id
             LEFT JOIN company_cities cc ON cc.city_id = c.id AND cc.company_id = :company_id
             WHERE c.is_active = 1
             ORDER BY co.name_ar, c.name_ar',
            ['company_id' => $companyId]
        );
        foreach ($items as &$item) {
            $item['company_status'] = ($item['company_status'] ?? '') === 'frozen' ? 'frozen' : 'active';
            $item['is_frozen'] = $item['company_status'] === 'frozen';
        }
        unset($item);
        return ['company_id' => $companyId, 'items' => $items];
    }

    /**
     * تجميد/إعادة تفعيل مدينة لشركة بعينها دون التأثير على الشركات الأخرى.
     *
     * @param array<string, mixed> $actor
     * @return array<string, mixed>
     */
    public function cityStatus(array $actor, int $cityId, string $status, ?int $requestedCompanyId = null): array
    {
        $this->assertPermission($actor, ['manage_company_cities', 'manage_settings']);
        if (!in_array($status, ['active', 'frozen'], true)) {
            Response::error('حالة المدينة غير صالحة.', 'VALIDATION_ERROR', 422);
        }
        $companyId = $this->resolveCompanyId($actor, $requestedCompanyId);
        if ($this->one('SELECT id FROM cities WHERE id = :id', ['id' => $cityId]) === null) {
            Response::error('المدينة غير موجودة.', 'NOT_FOUND', 404);
        }
        $pdo = $this->database->pdo();
        if ($status === 'active') {
            // العودة إلى الحالة العامة المشتركة (إزالة أي تجاوز خاص بالشركة).
            $pdo->prepare('DELETE FROM company_cities WHERE company_id = :company_id AND city_id = :city_id')
                ->execute(['company_id' => $companyId, 'city_id' => $cityId]);
        } else {
            $pdo->prepare(
                'INSERT INTO company_cities (company_id, city_id, status, updated_by_user_id)
                 VALUES (:company_id, :city_id, :status, :user_id)
                 ON DUPLICATE KEY UPDATE status = VALUES(status), updated_by_user_id = VALUES(updated_by_user_id), updated_at = NOW()'
            )->execute(['company_id' => $companyId, 'city_id' => $cityId, 'status' => 'frozen', 'user_id' => (int) $actor['id']]);
        }
        $this->audit->log((int) $actor['id'], $companyId, 'company_city_status_updated', 'company_city', $cityId, null, ['status' => $status]);
        return ['company_id' => $companyId, 'city_id' => $cityId, 'status' => $status];
    }

    /**
     * المدن المتاحة تشغيلياً لشركة (غير المجمّدة) — تُستخدم لقوائم الاختيار.
     *
     * @return list<array<string, mixed>>
     */
    public function operationalCities(int $companyId): array
    {
        return $this->all(
            'SELECT c.id, c.name_ar, c.country_id
             FROM cities c
             LEFT JOIN company_cities cc ON cc.city_id = c.id AND cc.company_id = :company_id
             WHERE c.is_active = 1 AND (cc.status IS NULL OR cc.status = \'active\')
             ORDER BY c.name_ar',
            ['company_id' => $companyId]
        );
    }

    // ---------------------------------------------------------------------
    // العملات
    // ---------------------------------------------------------------------

    /**
     * قائمة العملات العامة النشطة مع إعدادات الشركة لكل عملة.
     *
     * @param array<string, mixed> $actor
     * @return array<string, mixed>
     */
    public function currencies(array $actor, ?int $requestedCompanyId = null): array
    {
        $this->assertPermission($actor, ['manage_company_currencies', 'manage_settings']);
        $companyId = $this->resolveCompanyId($actor, $requestedCompanyId);
        $base = $this->one('SELECT base_currency_id FROM companies WHERE id = :id', ['id' => $companyId]);
        $baseCurrencyId = ($base['base_currency_id'] ?? null) === null ? null : (int) $base['base_currency_id'];
        $items = $this->all(
            'SELECT cu.id, cu.code, cu.name_ar, cu.symbol_ar, cu.decimal_places, cu.is_default AS is_platform_default, cu.is_active AS platform_active,
                    cc.is_active AS company_active, cc.is_default AS company_default, cc.exchange_rate
             FROM currencies cu
             LEFT JOIN company_currencies cc ON cc.currency_id = cu.id AND cc.company_id = :company_id
             WHERE cu.is_active = 1
             ORDER BY cu.code',
            ['company_id' => $companyId]
        );
        foreach ($items as &$item) {
            $item['company_active'] = (int) ($item['company_active'] ?? 0);
            $item['company_default'] = (int) ($item['company_default'] ?? 0);
            $item['exchange_rate'] = $item['exchange_rate'] === null ? null : (float) $item['exchange_rate'];
            $item['is_base'] = $baseCurrencyId !== null && (int) $item['id'] === $baseCurrencyId;
        }
        unset($item);
        return ['company_id' => $companyId, 'base_currency_id' => $baseCurrencyId, 'items' => $items];
    }

    /**
     * تفعيل/تعطيل عملة لشركة بعينها.
     *
     * @param array<string, mixed> $actor
     * @return array<string, mixed>
     */
    public function currencyStatus(array $actor, int $currencyId, bool $active, ?int $requestedCompanyId = null): array
    {
        $this->assertPermission($actor, ['manage_company_currencies', 'manage_settings']);
        $companyId = $this->resolveCompanyId($actor, $requestedCompanyId);
        $this->assertPlatformCurrency($currencyId);
        $existing = $this->one('SELECT is_default FROM company_currencies WHERE company_id = :company_id AND currency_id = :currency_id', ['company_id' => $companyId, 'currency_id' => $currencyId]);
        if (!$active && $existing !== null && (int) $existing['is_default'] === 1) {
            Response::error('لا يمكن تعطيل العملة الافتراضية للشركة. عيّن عملة افتراضية أخرى أولًا.', 'DEFAULT_CURRENCY_REQUIRED', 422);
        }
        $this->upsertCompanyCurrency($companyId, $currencyId, ['is_active' => $active ? 1 : 0]);
        $this->audit->log((int) $actor['id'], $companyId, 'company_currency_status_updated', 'company_currency', $currencyId, null, ['is_active' => $active ? 1 : 0]);
        return ['company_id' => $companyId, 'currency_id' => $currencyId, 'is_active' => $active ? 1 : 0];
    }

    /**
     * تحديد العملة الافتراضية للشركة (مع ضمان تفعيلها).
     *
     * @param array<string, mixed> $actor
     * @return array<string, mixed>
     */
    public function currencyDefault(array $actor, int $currencyId, ?int $requestedCompanyId = null): array
    {
        $this->assertPermission($actor, ['manage_company_currencies', 'manage_settings']);
        $companyId = $this->resolveCompanyId($actor, $requestedCompanyId);
        $this->assertPlatformCurrency($currencyId);
        $this->database->pdo()->beginTransaction();
        try {
            $pdo = $this->database->pdo();
            $pdo->prepare('UPDATE company_currencies SET is_default = 0 WHERE company_id = :company_id AND is_default = 1')->execute(['company_id' => $companyId]);
            $this->upsertCompanyCurrency($companyId, $currencyId, ['is_active' => 1, 'is_default' => 1]);
            $pdo->commit();
        } catch (\Throwable $exception) {
            if ($this->database->pdo()->inTransaction()) {
                $this->database->pdo()->rollBack();
            }
            throw $exception;
        }
        $this->audit->log((int) $actor['id'], $companyId, 'company_currency_default_updated', 'company_currency', $currencyId, null, ['is_default' => 1]);
        return ['company_id' => $companyId, 'currency_id' => $currencyId, 'is_default' => 1];
    }

    /**
     * تعديل سعر الصرف الخاص بالشركة مع تسجيل التاريخ (دون المساس بالعمليات السابقة).
     *
     * @param array<string, mixed> $actor
     * @return array<string, mixed>
     */
    public function currencyRate(array $actor, int $currencyId, float $rate, ?int $requestedCompanyId = null): array
    {
        $this->assertPermission($actor, ['manage_company_currencies', 'manage_settings']);
        if ($rate <= 0) {
            Response::error('سعر الصرف يجب أن يكون أكبر من صفر.', 'VALIDATION_ERROR', 422);
        }
        $companyId = $this->resolveCompanyId($actor, $requestedCompanyId);
        $this->assertPlatformCurrency($currencyId);
        $pdo = $this->database->pdo();
        $pdo->beginTransaction();
        try {
            $existing = $this->one('SELECT exchange_rate FROM company_currencies WHERE company_id = :company_id AND currency_id = :currency_id', ['company_id' => $companyId, 'currency_id' => $currencyId]);
            $oldRate = $existing === null || $existing['exchange_rate'] === null ? null : (float) $existing['exchange_rate'];
            $this->upsertCompanyCurrency($companyId, $currencyId, ['exchange_rate' => $rate]);
            $pdo->prepare('INSERT INTO company_exchange_rate_logs (company_id, currency_id, old_rate, new_rate, changed_by_user_id) VALUES (:company_id, :currency_id, :old_rate, :new_rate, :user_id)')
                ->execute([
                    'company_id' => $companyId,
                    'currency_id' => $currencyId,
                    'old_rate' => $oldRate === null ? null : number_format($oldRate, 8, '.', ''),
                    'new_rate' => number_format($rate, 8, '.', ''),
                    'user_id' => (int) $actor['id'],
                ]);
            $pdo->commit();
        } catch (\Throwable $exception) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            throw $exception;
        }
        $this->audit->log((int) $actor['id'], $companyId, 'company_currency_rate_updated', 'company_currency', $currencyId, null, ['old_rate' => $oldRate, 'new_rate' => $rate]);
        return ['company_id' => $companyId, 'currency_id' => $currencyId, 'exchange_rate' => $rate];
    }

    /**
     * سجل تغييرات سعر الصرف لعملة معيّنة لدى الشركة.
     *
     * @param array<string, mixed> $actor
     * @return list<array<string, mixed>>
     */
    public function rateHistory(array $actor, int $currencyId, ?int $requestedCompanyId = null): array
    {
        $this->assertPermission($actor, ['manage_company_currencies', 'manage_settings']);
        $companyId = $this->resolveCompanyId($actor, $requestedCompanyId);
        return $this->all(
            'SELECT l.id, l.old_rate, l.new_rate, l.created_at, u.full_name AS changed_by_name
             FROM company_exchange_rate_logs l
             LEFT JOIN users u ON u.id = l.changed_by_user_id
             WHERE l.company_id = :company_id AND l.currency_id = :currency_id
             ORDER BY l.created_at DESC, l.id DESC LIMIT 100',
            ['company_id' => $companyId, 'currency_id' => $currencyId]
        );
    }

    // ---------------------------------------------------------------------
    // مساعدات داخلية
    // ---------------------------------------------------------------------

    /**
     * @param array<string, mixed> $changes
     */
    private function upsertCompanyCurrency(int $companyId, int $currencyId, array $changes): void
    {
        $columns = ['company_id' => $companyId, 'currency_id' => $currencyId, 'updated_by_user_id' => null];
        foreach (['is_active', 'is_default', 'exchange_rate'] as $column) {
            if (array_key_exists($column, $changes)) {
                $columns[$column] = $changes[$column];
            }
        }
        $existing = $this->one('SELECT id FROM company_currencies WHERE company_id = :company_id AND currency_id = :currency_id', ['company_id' => $companyId, 'currency_id' => $currencyId]);
        if ($existing === null) {
            $this->database->pdo()->prepare(
                'INSERT INTO company_currencies (company_id, currency_id, is_active, is_default, exchange_rate, updated_by_user_id)
                 VALUES (:company_id, :currency_id, :is_active, :is_default, :exchange_rate, :updated_by_user_id)'
            )->execute([
                'company_id' => $companyId,
                'currency_id' => $currencyId,
                'is_active' => (int) ($changes['is_active'] ?? 0),
                'is_default' => (int) ($changes['is_default'] ?? 0),
                'exchange_rate' => array_key_exists('exchange_rate', $changes) ? $changes['exchange_rate'] : null,
                'updated_by_user_id' => (int) ($changes['updated_by_user_id'] ?? 0) ?: null,
            ]);
            return;
        }
        $assignments = [];
        foreach (['is_active', 'is_default', 'exchange_rate'] as $column) {
            if (array_key_exists($column, $changes)) {
                $assignments[$column] = $changes[$column];
            }
        }
        if ($assignments === []) {
            return;
        }
        $set = implode(', ', array_map(static fn(string $column): string => "{$column} = :{$column}", array_keys($assignments)));
        $this->database->pdo()->prepare("UPDATE company_currencies SET {$set}, updated_at = NOW() WHERE company_id = :company_id AND currency_id = :currency_id")
            ->execute($assignments + ['company_id' => $companyId, 'currency_id' => $currencyId]);
    }

    private function assertPlatformCurrency(int $currencyId): void
    {
        if ($this->one('SELECT id FROM currencies WHERE id = :id AND is_active = 1', ['id' => $currencyId]) === null) {
            Response::error('العملة غير موجودة أو غير مفعّلة على مستوى المنصة.', 'NOT_FOUND', 404);
        }
    }

    /**
     * يحدّد الشركة الفعلية: مدير النظام يجب أن يمرّر company_id صراحةً،
     * وغير ذلك تُشتق من الجلسة عبر TenantScope.
     *
     * @param array<string, mixed> $actor
     */
    private function resolveCompanyId(array $actor, ?int $requestedCompanyId): int
    {
        if (TenantScope::isSuperAdmin($actor)) {
            if ($requestedCompanyId === null || $requestedCompanyId <= 0) {
                Response::error('حدّد الشركة المطلوبة.', 'VALIDATION_ERROR', 422);
            }
            if ($this->one('SELECT id FROM companies WHERE id = :id', ['id' => $requestedCompanyId]) === null) {
                Response::error('الشركة غير موجودة.', 'NOT_FOUND', 404);
            }
            return $requestedCompanyId;
        }
        $scope = TenantScope::companyIdFor($actor);
        if ($scope === null) {
            Response::error('لا تملك صلاحية إدارة إعدادات شركة.', 'FORBIDDEN', 403);
        }
        return $scope;
    }

    /** @param list<string> $permissions @param array<string, mixed> $actor */
    private function assertPermission(array $actor, array $permissions): void
    {
        if (TenantScope::isSuperAdmin($actor)) {
            return;
        }
        foreach ($permissions as $permission) {
            if (in_array($permission, $actor['permissions'] ?? [], true)) {
                return;
            }
        }
        Response::error('لا تملك الصلاحية المطلوبة لتنفيذ هذه العملية.', 'FORBIDDEN', 403);
    }

    /** @return array<string, mixed>|null */
    private function one(string $sql, array $params = []): ?array
    {
        $statement = $this->database->pdo()->prepare($sql);
        $statement->execute($params);
        $row = $statement->fetch();
        return is_array($row) ? $row : null;
    }

    /** @return list<array<string, mixed>> */
    private function all(string $sql, array $params = []): array
    {
        $statement = $this->database->pdo()->prepare($sql);
        $statement->execute($params);
        return $statement->fetchAll();
    }
}
