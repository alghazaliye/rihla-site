<?php

declare(strict_types=1);

namespace App\Includes;

use App\Classes\Database;
use PDO;

final class ContactBranchService
{
    public function __construct(private Database $database)
    {
    }

    private function assertCanManage(array $actor): void
    {
        $permissions = $actor['permissions'] ?? [];
        if (!in_array('super_admin', $actor['roles'] ?? [], true)
            && !in_array('manage_settings', $permissions, true)
            && !in_array('cms.menus.manage', $permissions, true)) {
            Response::error('لا تملك صلاحية إدارة فروع الاتصال.', 'FORBIDDEN', 403);
        }
    }

    /** @return array<int, array<string, mixed>> */
    public function listAll(): array
    {
        return $this->database->pdo()->query("SELECT * FROM contact_branches ORDER BY sort_order ASC, id ASC")->fetchAll(PDO::FETCH_ASSOC);
    }

    /** @return array<int, array<string, mixed>> */
    public function publicBranches(): array
    {
        try {
            return $this->database->pdo()->query("SELECT id, name_ar, address_ar, phone, whatsapp, email, map_url, latitude, longitude, hours_ar FROM contact_branches WHERE status = 'active' ORDER BY sort_order ASC, id ASC")->fetchAll(PDO::FETCH_ASSOC);
        } catch (\Throwable) {
            return [];
        }
    }

    /** @param array<string, mixed> $actor @param array<string, mixed> $data @return array<string, mixed> */
    public function create(array $actor, array $data): array
    {
        $this->assertCanManage($actor);
        $payload = $this->normalize($data);
        $payload['created_by'] = (int) ($actor['id'] ?? 0) ?: null;
        $stmt = $this->database->pdo()->prepare(
            "INSERT INTO contact_branches (name_ar, address_ar, phone, whatsapp, email, map_url, latitude, longitude, hours_ar, status, sort_order, created_by, updated_by)
             VALUES (:name_ar, :address_ar, :phone, :whatsapp, :email, :map_url, :latitude, :longitude, :hours_ar, :status, :sort_order, :created_by, :updated_by)"
        );
        $payload['updated_by'] = $payload['created_by'];
        $stmt->execute($payload);
        $id = (int) $this->database->pdo()->lastInsertId();
        $this->audit($actor, 'contact_branch_created', $id, null, ['name_ar' => $payload['name_ar']]);
        return $this->get($id) ?? [];
    }

    /** @param array<string, mixed> $actor @param array<string, mixed> $data @return array<string, mixed> */
    public function update(array $actor, int $id, array $data): array
    {
        $this->assertCanManage($actor);
        $payload = $this->normalize($data);
        $payload['id'] = $id;
        $payload['updated_by'] = (int) ($actor['id'] ?? 0) ?: null;
        $stmt = $this->database->pdo()->prepare(
            "UPDATE contact_branches SET name_ar = :name_ar, address_ar = :address_ar, phone = :phone, whatsapp = :whatsapp,
                email = :email, map_url = :map_url, latitude = :latitude, longitude = :longitude, hours_ar = :hours_ar,
                status = :status, sort_order = :sort_order, updated_by = :updated_by WHERE id = :id"
        );
        $stmt->execute($payload);
        $this->audit($actor, 'contact_branch_updated', $id, null, ['name_ar' => $payload['name_ar']]);
        $branch = $this->get($id);
        if (!$branch) {
            Response::error('الفرع غير موجود.', 'NOT_FOUND', 404);
        }
        return $branch;
    }

    /** @param array<string, mixed> $actor */
    public function delete(array $actor, int $id): bool
    {
        $this->assertCanManage($actor);
        $ok = $this->database->pdo()->prepare("DELETE FROM contact_branches WHERE id = :id")->execute(['id' => $id]);
        $this->audit($actor, 'contact_branch_deleted', $id, null, null);
        return $ok;
    }

    /** @return array<string, mixed>|null */
    public function get(int $id): ?array
    {
        $stmt = $this->database->pdo()->prepare("SELECT * FROM contact_branches WHERE id = :id");
        $stmt->execute(['id' => $id]);
        return $stmt->fetch(PDO::FETCH_ASSOC) ?: null;
    }

    /** @param array<string, mixed> $data @return array<string, mixed> */
    private function normalize(array $data): array
    {
        $status = (string) ($data['status'] ?? 'active');
        if (!in_array($status, ['active', 'inactive'], true)) {
            $status = 'active';
        }
        $email = trim((string) ($data['email'] ?? ''));
        if ($email !== '' && !filter_var($email, FILTER_VALIDATE_EMAIL)) {
            Response::error('البريد الإلكتروني للفرع غير صالح.', 'VALIDATION_ERROR', 422);
        }
        return [
            'name_ar' => Security::cleanText($data['name_ar'] ?? '', 180),
            'address_ar' => $this->nullable($data['address_ar'] ?? null, 500),
            'phone' => $this->nullable($data['phone'] ?? null, 60),
            'whatsapp' => $this->nullable($data['whatsapp'] ?? null, 60),
            'email' => $email !== '' ? mb_substr($email, 0, 180) : null,
            'map_url' => $this->nullable($data['map_url'] ?? null, 1000),
            'latitude' => is_numeric($data['latitude'] ?? null) ? (float) $data['latitude'] : null,
            'longitude' => is_numeric($data['longitude'] ?? null) ? (float) $data['longitude'] : null,
            'hours_ar' => $this->nullable($data['hours_ar'] ?? null, 500),
            'status' => $status,
            'sort_order' => (int) ($data['sort_order'] ?? 0),
        ];
    }

    private function nullable(mixed $value, int $maxLength): ?string
    {
        $value = trim((string) $value);
        if ($value === '') {
            return null;
        }
        return mb_substr($value, 0, $maxLength);
    }

    /** @param array<string, mixed> $actor @param array<string, mixed>|null $old @param array<string, mixed>|null $new */
    private function audit(array $actor, string $action, ?int $entityId, ?array $old, ?array $new): void
    {
        try {
            (new AuditLogger($this->database))->log((int) ($actor['id'] ?? 0) ?: null, null, $action, 'contact_branch', $entityId, $old, $new);
        } catch (\Throwable) {
        }
    }
}
