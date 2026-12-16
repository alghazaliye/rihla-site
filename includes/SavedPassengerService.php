<?php
declare(strict_types=1);

namespace App\Includes;

use App\Classes\Database;
use PDO;

/**
 * المسافرون المحفوظون في حساب العميل. ملكية البيانات تُحدَّد من جلسة العميل في الخادم
 * (لا يُوثق بمعرّف العميل المرسل من التطبيق). أرقام الجوازات تُقنَّع عند العرض.
 */
final class SavedPassengerService
{
    public function __construct(private Database $database)
    {
    }

    /** @return list<array<string, mixed>> */
    public function listForCustomer(array $actor): array
    {
        $customerId = $this->requireCustomerId($actor);
        $statement = $this->database->pdo()->prepare(
            'SELECT p.id, p.full_name_ar, p.gender, p.nationality_country_id, c.name_ar AS nationality_name, c.code AS nationality_code,
                    p.phone_country_code, p.phone, p.birth_date, p.birth_place, p.passport_number, p.passport_issue_date,
                    p.passport_issue_place, p.visa_type_id, v.name_ar AS visa_type_name, p.visa_number, p.passport_image_path,
                    p.is_saved, p.saved_at, p.updated_at
             FROM passengers p
             LEFT JOIN countries c ON c.id = p.nationality_country_id
             LEFT JOIN visa_types v ON v.id = p.visa_type_id
             WHERE p.customer_id = :customer_id AND p.is_active = 1 AND p.is_saved = 1
             ORDER BY p.updated_at DESC, p.id DESC'
        );
        $statement->execute(['customer_id' => $customerId]);
        return array_map(fn (array $row): array => $this->present($row), $statement->fetchAll(PDO::FETCH_ASSOC));
    }

    /** @return array<string, mixed> */
    public function get(array $actor, int $id): array
    {
        $customerId = $this->requireCustomerId($actor);
        $row = $this->ownedRow($customerId, $id);
        if ($row === null) Response::error('المسافر غير موجود.', 'NOT_FOUND', 404);
        return $this->present($row);
    }

    public function create(array $actor, array $input): array
    {
        $customerId = $this->requireCustomerId($actor);
        $fieldService = new PassengerFieldService($this->database);
        $context = ['channel' => 'app'];
        $result = $fieldService->validatePassenger($input, $context);
        if ($result['errors'] !== []) {
            Response::error('تحقق من بيانات المسافر المطلوبة.', 'VALIDATION_ERROR', 422, ['fields' => $result['errors']]);
        }
        $values = $result['normalized'];
        $consent = $input['consent_save'] ?? true;
        $consentSave = filter_var($consent, FILTER_VALIDATE_BOOLEAN, FILTER_NULL_ON_FAILURE) === true ? 1 : 0;
        $pdo = $this->database->pdo();
        $statement = $pdo->prepare(
            'INSERT INTO passengers (customer_id, nationality_country_id, full_name_ar, gender, phone_country_code, phone,
             passport_number, birth_date, birth_place, passport_issue_date, passport_issue_place, visa_type_id, visa_number,
             passport_image_path, is_saved, consent_save, is_active, saved_at, updated_by)
             VALUES (:customer_id, :nationality_country_id, :full_name_ar, :gender, :phone_country_code, :phone,
             :passport_number, :birth_date, :birth_place, :passport_issue_date, :passport_issue_place, :visa_type_id, :visa_number,
             :passport_image_path, 1, :consent_save, 1, NOW(), :updated_by)'
        );
        $statement->execute([
            'customer_id' => $customerId,
            'nationality_country_id' => $this->intOrNull($values['nationality'] ?? null),
            'full_name_ar' => (string) ($values['full_name_ar'] ?? ''),
            'gender' => (string) ($values['gender'] ?? ''),
            'phone_country_code' => (string) ($values['phone_country_code'] ?? ''),
            'phone' => (string) ($values['phone'] ?? ''),
            'passport_number' => (string) ($values['passport_number'] ?? ''),
            'birth_date' => (string) ($values['birth_date'] ?? ''),
            'birth_place' => (string) ($values['birth_place'] ?? ''),
            'passport_issue_date' => (string) ($values['passport_issue_date'] ?? ''),
            'passport_issue_place' => (string) ($values['passport_issue_place'] ?? ''),
            'visa_type_id' => $this->intOrNull($values['visa_type'] ?? null),
            'visa_number' => ($values['visa_number'] ?? '') !== '' ? (string) $values['visa_number'] : null,
            'passport_image_path' => ($values['passport_image'] ?? '') !== '' ? (string) $values['passport_image'] : null,
            'consent_save' => $consentSave,
            'updated_by' => (int) $actor['id'],
        ]);
        $passengerId = (int) $pdo->lastInsertId();
        $fieldService->saveValues($passengerId, null, $customerId, $values);
        (new AuditLogger($this->database))->log((int) $actor['id'], null, 'saved_passenger_created', 'passenger', $passengerId,
            null, ['has_passport' => ($values['passport_number'] ?? '') !== '', 'visa_type_id' => $this->intOrNull($values['visa_type'] ?? null)]);
        return $this->get($actor, $passengerId);
    }

    public function update(array $actor, int $id, array $input): array
    {
        $customerId = $this->requireCustomerId($actor);
        $existing = $this->ownedRow($customerId, $id);
        if ($existing === null) Response::error('المسافر غير موجود.', 'NOT_FOUND', 404);
        $fieldService = new PassengerFieldService($this->database);
        $result = $fieldService->validatePassenger($input, ['channel' => 'app']);
        if ($result['errors'] !== []) {
            Response::error('تحقق من بيانات المسافر المطلوبة.', 'VALIDATION_ERROR', 422, ['fields' => $result['errors']]);
        }
        $values = $result['normalized'];
        $this->database->pdo()->prepare(
            'UPDATE passengers SET nationality_country_id = :nationality_country_id, full_name_ar = :full_name_ar, gender = :gender,
             phone_country_code = :phone_country_code, phone = :phone, passport_number = :passport_number, birth_date = :birth_date,
             birth_place = :birth_place, passport_issue_date = :passport_issue_date, passport_issue_place = :passport_issue_place,
             visa_type_id = :visa_type_id, visa_number = :visa_number, passport_image_path = :passport_image_path,
             is_saved = 1, updated_by = :updated_by WHERE id = :id AND customer_id = :customer_id'
        )->execute([
            'nationality_country_id' => $this->intOrNull($values['nationality'] ?? null),
            'full_name_ar' => (string) ($values['full_name_ar'] ?? ''),
            'gender' => (string) ($values['gender'] ?? ''),
            'phone_country_code' => (string) ($values['phone_country_code'] ?? ''),
            'phone' => (string) ($values['phone'] ?? ''),
            'passport_number' => (string) ($values['passport_number'] ?? ''),
            'birth_date' => (string) ($values['birth_date'] ?? ''),
            'birth_place' => (string) ($values['birth_place'] ?? ''),
            'passport_issue_date' => (string) ($values['passport_issue_date'] ?? ''),
            'passport_issue_place' => (string) ($values['passport_issue_place'] ?? ''),
            'visa_type_id' => $this->intOrNull($values['visa_type'] ?? null),
            'visa_number' => ($values['visa_number'] ?? '') !== '' ? (string) $values['visa_number'] : null,
            'passport_image_path' => ($values['passport_image'] ?? '') !== '' ? (string) $values['passport_image'] : null,
            'updated_by' => (int) $actor['id'],
            'id' => $id,
            'customer_id' => $customerId,
        ]);
        $fieldService->saveValues($id, null, $customerId, $values);
        (new AuditLogger($this->database))->log((int) $actor['id'], null, 'saved_passenger_updated', 'passenger', $id);
        return $this->get($actor, $id);
    }

    /** حذف ناعم يحفظ سجل الحجوزات التاريخية. */
    public function delete(array $actor, int $id): void
    {
        $customerId = $this->requireCustomerId($actor);
        $existing = $this->ownedRow($customerId, $id);
        if ($existing === null) Response::error('المسافر غير موجود.', 'NOT_FOUND', 404);
        $this->database->pdo()->prepare('UPDATE passengers SET is_saved = 0, is_active = 0, updated_by = :updated_by WHERE id = :id AND customer_id = :customer_id')
            ->execute(['updated_by' => (int) $actor['id'], 'id' => $id, 'customer_id' => $customerId]);
        (new AuditLogger($this->database))->log((int) $actor['id'], null, 'saved_passenger_deleted', 'passenger', $id);
    }

    /** @return array<string, mixed>|null */
    private function ownedRow(int $customerId, int $id): ?array
    {
        $statement = $this->database->pdo()->prepare(
            'SELECT p.*, c.name_ar AS nationality_name, c.code AS nationality_code, v.name_ar AS visa_type_name
             FROM passengers p LEFT JOIN countries c ON c.id = p.nationality_country_id
             LEFT JOIN visa_types v ON v.id = p.visa_type_id
             WHERE p.id = :id AND p.customer_id = :customer_id AND p.is_active = 1 LIMIT 1'
        );
        $statement->execute(['id' => $id, 'customer_id' => $customerId]);
        return $statement->fetch(PDO::FETCH_ASSOC) ?: null;
    }

    /** @return array<string, mixed> */
    private function present(array $row): array
    {
        $row['id'] = (int) $row['id'];
        $row['passport_number_masked'] = $this->mask((string) $row['passport_number']);
        // لا نُعيد رقم الجواز الكامل إلا عند الحاجة؛ نُبقي النسخة المقنّعة للعرض.
        unset($row['passport_number']);
        $row['has_passport_image'] = !empty($row['passport_image_path']);
        if (!$row['has_passport_image']) unset($row['passport_image_path']);
        return $row;
    }

    private function mask(string $value): string
    {
        $length = mb_strlen($value);
        if ($length <= 4) return str_repeat('•', max($length, 1));
        return mb_substr($value, 0, 2) . str_repeat('•', $length - 4) . mb_substr($value, -2);
    }

    private function requireCustomerId(array $actor): int
    {
        $customerId = (int) ($actor['customer_id'] ?? 0);
        if ($customerId < 1) Response::error('هذه الميزة متاحة للعملاء المسجلين فقط.', 'FORBIDDEN', 403);
        return $customerId;
    }

    private function intOrNull(mixed $value): ?int
    {
        if ($value === null || $value === '') return null;
        $int = (int) $value;
        return $int > 0 ? $int : null;
    }
}
