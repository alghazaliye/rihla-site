<?php
declare(strict_types=1);

namespace App\Includes;

use App\Classes\Database;
use PDO;

/**
 * إدارة أنواع التأشيرات. نوع «مقيم» لا يتطلب رقم تأشيرة افتراضيًا (قابل للتعديل).
 * تُطبَّق قواعد الإلزام في الخادم عبر PassengerFieldService/BookingsService.
 */
final class VisaTypeService
{
    public function __construct(private Database $database)
    {
        $this->ensureTable();
    }

    /** @return list<array<string, mixed>> */
    public function list(array $actor, bool $activeOnly = false): array
    {
        $this->assertManage($actor);
        $sql = 'SELECT id, code, name_ar, name_en, requires_visa_number, is_resident, is_active, sort_order FROM visa_types';
        if ($activeOnly) $sql .= ' WHERE is_active = 1';
        $sql .= ' ORDER BY sort_order ASC, id ASC';
        return $this->database->pdo()->query($sql)->fetchAll(PDO::FETCH_ASSOC);
    }

    /** قائمة عامة للتطبيق/الموقع (بلا مصادقة). */
    public function publicList(): array
    {
        return $this->database->pdo()->query(
            'SELECT id, code, name_ar, name_en, requires_visa_number, is_resident FROM visa_types WHERE is_active = 1 ORDER BY sort_order ASC, id ASC'
        )->fetchAll(PDO::FETCH_ASSOC);
    }

    public function create(array $actor, array $input): array
    {
        $this->assertManage($actor);
        $data = $this->normalize($input);
        $pdo = $this->database->pdo();
        $dup = $pdo->prepare('SELECT id FROM visa_types WHERE code = :code LIMIT 1');
        $dup->execute(['code' => $data['code']]);
        if ($dup->fetch()) Response::error('رمز نوع التأشيرة مستخدم مسبقًا.', 'DUPLICATE_ENTRY', 409);
        $statement = $pdo->prepare(
            'INSERT INTO visa_types (code, name_ar, name_en, requires_visa_number, is_resident, is_active, sort_order)
             VALUES (:code, :name_ar, :name_en, :requires_visa_number, :is_resident, :is_active, :sort_order)'
        );
        $statement->execute($data);
        $id = (int) $pdo->lastInsertId();
        (new AuditLogger($this->database))->log((int) $actor['id'], null, 'visa_type_created', 'visa_type', $id, null, $data);
        return $this->find($id);
    }

    public function update(array $actor, int $id, array $input): array
    {
        $this->assertManage($actor);
        $existing = $this->find($id);
        if ($existing === null) Response::error('نوع التأشيرة غير موجود.', 'NOT_FOUND', 404);
        $data = $this->normalize($input, $existing);
        $pdo = $this->database->pdo();
        $dup = $pdo->prepare('SELECT id FROM visa_types WHERE code = :code AND id <> :id LIMIT 1');
        $dup->execute(['code' => $data['code'], 'id' => $id]);
        if ($dup->fetch()) Response::error('رمز نوع التأشيرة مستخدم مسبقًا.', 'DUPLICATE_ENTRY', 409);
        $pdo->prepare(
            'UPDATE visa_types SET code = :code, name_ar = :name_ar, name_en = :name_en, requires_visa_number = :requires_visa_number,
             is_resident = :is_resident, is_active = :is_active, sort_order = :sort_order WHERE id = :id'
        )->execute($data + ['id' => $id]);
        (new AuditLogger($this->database))->log((int) $actor['id'], null, 'visa_type_updated', 'visa_type', $id,
            ['code' => $existing['code'], 'requires_visa_number' => $existing['requires_visa_number']], $data);
        return $this->find($id);
    }

    public function toggle(array $actor, int $id): array
    {
        $this->assertManage($actor);
        $existing = $this->find($id);
        if ($existing === null) Response::error('نوع التأشيرة غير موجود.', 'NOT_FOUND', 404);
        $newState = (int) $existing['is_active'] === 1 ? 0 : 1;
        $this->database->pdo()->prepare('UPDATE visa_types SET is_active = :state WHERE id = :id')->execute(['state' => $newState, 'id' => $id]);
        (new AuditLogger($this->database))->log((int) $actor['id'], null, 'visa_type_toggled', 'visa_type', $id, ['is_active' => (int) $existing['is_active']], ['is_active' => $newState]);
        return $this->find($id);
    }

    /** @return array<string, mixed>|null */
    public function find(int $id): ?array
    {
        if ($id < 1) return null;
        $statement = $this->database->pdo()->prepare(
            'SELECT id, code, name_ar, name_en, requires_visa_number, is_resident, is_active, sort_order FROM visa_types WHERE id = :id LIMIT 1'
        );
        $statement->execute(['id' => $id]);
        return $statement->fetch(PDO::FETCH_ASSOC) ?: null;
    }

    /** @return array<string, mixed>|null */
    public function findActiveByCode(string $code): ?array
    {
        $statement = $this->database->pdo()->prepare('SELECT id, code, name_ar, requires_visa_number, is_resident FROM visa_types WHERE code = :code LIMIT 1');
        $statement->execute(['code' => $code]);
        return $statement->fetch(PDO::FETCH_ASSOC) ?: null;
    }

    private function ensureTable(): void
    {
        $this->database->pdo()->exec("CREATE TABLE IF NOT EXISTS visa_types (
            id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
            code VARCHAR(40) NOT NULL,
            name_ar VARCHAR(120) NOT NULL,
            name_en VARCHAR(120) NOT NULL DEFAULT '',
            requires_visa_number TINYINT(1) NOT NULL DEFAULT 1,
            is_resident TINYINT(1) NOT NULL DEFAULT 0,
            is_active TINYINT(1) NOT NULL DEFAULT 1,
            sort_order SMALLINT NOT NULL DEFAULT 0,
            created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
            updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            UNIQUE KEY uq_visa_types_code (code)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci");
        $this->database->pdo()->exec("INSERT IGNORE INTO visa_types (code, name_ar, name_en, requires_visa_number, is_resident, sort_order) VALUES
            ('umrah','تأشيرة عمرة','Umrah Visa',1,0,1),('visit','تأشيرة زيارة','Visit Visa',1,0,2),
            ('work','تأشيرة عمل','Work Visa',1,0,3),('resident','مقيم','Resident',0,1,4)");
    }

    /** @return array<string, mixed> */
    private function normalize(array $input, ?array $existing = null): array
    {
        $code = strtolower(trim((string) ($input['code'] ?? $existing['code'] ?? '')));
        $code = preg_replace('/[^a-z0-9_\-]/', '', $code) ?? '';
        $nameAr = Security::optionalText($input['name_ar'] ?? $existing['name_ar'] ?? null, 120);
        if ($code === '' || $nameAr === '') Response::error('رمز واسم نوع التأشيرة مطلوبان.', 'VALIDATION_ERROR', 422);
        return [
            'code' => $code,
            'name_ar' => $nameAr,
            'name_en' => Security::optionalText($input['name_en'] ?? $existing['name_en'] ?? null, 120),
            'requires_visa_number' => $this->bool($input['requires_visa_number'] ?? $existing['requires_visa_number'] ?? 1, 1),
            'is_resident' => $this->bool($input['is_resident'] ?? $existing['is_resident'] ?? 0, 0),
            'is_active' => $this->bool($input['is_active'] ?? $existing['is_active'] ?? 1, 1),
            'sort_order' => (int) ($input['sort_order'] ?? $existing['sort_order'] ?? 0),
        ];
    }

    private function bool(mixed $value, int $default): int
    {
        if ($value === null || $value === '') return $default;
        return filter_var($value, FILTER_VALIDATE_BOOLEAN, FILTER_NULL_ON_FAILURE) === true ? 1 : 0;
    }

    private function assertManage(array $actor): void
    {
        if (!in_array('manage_visa_types', $actor['permissions'] ?? [], true)
            && !in_array('manage_settings', $actor['permissions'] ?? [], true)
            && !in_array('super_admin', $actor['roles'] ?? [], true)) {
            Response::error('لا تملك صلاحية إدارة أنواع التأشيرات.', 'FORBIDDEN', 403);
        }
    }
}
