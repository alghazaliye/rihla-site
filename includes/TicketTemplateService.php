<?php
declare(strict_types=1);

namespace App\Includes;

use App\Classes\Database;
use PDO;

/**
 * قوالب تصميم التذاكر. لا تمس بيانات الحجز أو QR أو صلاحية/حالة التذكرة؛
 * توفّر فقط إعدادات العرض (شعار/ألوان/خطوط/ترتيب/ترويسة/تذييل/شروط).
 */
final class TicketTemplateService
{
    private const FIELDS = ['name', 'channel', 'is_active', 'logo_path', 'title', 'primary_color', 'secondary_color',
        'background_color', 'text_color', 'font_family', 'font_size_scale', 'border_style', 'border_color',
        'info_order_json', 'header_html', 'footer_html', 'contact_info', 'terms', 'show_qr', 'layout_json'];

    public function __construct(private Database $database)
    {
        // تُنشأ الجداول عبر الترحيل؛ لا نكرّر فحص المخطط في كل طلب API.
        if (($GLOBALS['appConfig']['schema_bootstrap'] ?? false) === true) {
            $this->ensureTable();
        }
    }

    /** @return list<array<string, mixed>> */
    public function list(array $actor): array
    {
        $this->assertManage($actor);
        $rows = $this->database->pdo()->query('SELECT * FROM ticket_templates ORDER BY is_default DESC, id ASC')->fetchAll(PDO::FETCH_ASSOC);
        return array_map([$this, 'present'], $rows);
    }

    public function create(array $actor, array $input): array
    {
        $this->assertManage($actor);
        $data = $this->normalize($input);
        $pdo = $this->database->pdo();
        $pdo->prepare(
            'INSERT INTO ticket_templates (name, channel, is_default, is_active, logo_path, title, primary_color, secondary_color,
             background_color, text_color, font_family, font_size_scale, border_style, border_color, info_order_json,
             header_html, footer_html, contact_info, terms, show_qr, layout_json, created_by)
             VALUES (:name, :channel, 0, :is_active, :logo_path, :title, :primary_color, :secondary_color, :background_color,
             :text_color, :font_family, :font_size_scale, :border_style, :border_color, :info_order_json, :header_html,
             :footer_html, :contact_info, :terms, :show_qr, :layout_json, :created_by)'
        )->execute($data + ['created_by' => (int) $actor['id']]);
        $id = (int) $pdo->lastInsertId();
        (new AuditLogger($this->database))->log((int) $actor['id'], null, 'ticket_template_created', 'ticket_template', $id, null, ['name' => $data['name'], 'channel' => $data['channel']]);
        return $this->present($this->find($id) ?? []);
    }

    public function update(array $actor, int $id, array $input): array
    {
        $this->assertManage($actor);
        $existing = $this->find($id);
        if ($existing === null) Response::error('القالب غير موجود.', 'NOT_FOUND', 404);
        $data = $this->normalize($input, $existing);
        $this->database->pdo()->prepare(
            'UPDATE ticket_templates SET name = :name, channel = :channel, is_active = :is_active, logo_path = :logo_path, title = :title,
             primary_color = :primary_color, secondary_color = :secondary_color, background_color = :background_color, text_color = :text_color,
             font_family = :font_family, font_size_scale = :font_size_scale, border_style = :border_style, border_color = :border_color,
             info_order_json = :info_order_json, header_html = :header_html, footer_html = :footer_html, contact_info = :contact_info,
             terms = :terms, show_qr = :show_qr, layout_json = :layout_json WHERE id = :id'
        )->execute($data + ['id' => $id]);
        (new AuditLogger($this->database))->log((int) $actor['id'], null, 'ticket_template_updated', 'ticket_template', $id, null, ['name' => $data['name']]);
        return $this->present($this->find($id) ?? []);
    }

    public function duplicate(array $actor, int $id): array
    {
        $this->assertManage($actor);
        $existing = $this->find($id);
        if ($existing === null) Response::error('القالب غير موجود.', 'NOT_FOUND', 404);
        $copy = $existing;
        unset($copy['id'], $copy['created_at'], $copy['updated_at']);
        $copy['name'] = mb_substr((string) $existing['name'] . ' (نسخة)', 0, 160);
        $copy['is_default'] = 0;
        $pdo = $this->database->pdo();
        $columns = array_intersect_key($copy, array_flip(self::FIELDS));
        $columns['created_by'] = (int) $actor['id'];
        $placeholders = ':' . implode(', :', array_keys($columns));
        $pdo->prepare('INSERT INTO ticket_templates (' . implode(', ', array_keys($columns)) . ') VALUES (' . $placeholders . ')')->execute($columns);
        $newId = (int) $pdo->lastInsertId();
        (new AuditLogger($this->database))->log((int) $actor['id'], null, 'ticket_template_duplicated', 'ticket_template', $newId, ['source_id' => $id]);
        return $this->present($this->find($newId) ?? []);
    }

    public function setDefault(array $actor, int $id): array
    {
        $this->assertManage($actor);
        $existing = $this->find($id);
        if ($existing === null) Response::error('القالب غير موجود.', 'NOT_FOUND', 404);
        $pdo = $this->database->pdo();
        $pdo->beginTransaction();
        try {
            $pdo->exec('UPDATE ticket_templates SET is_default = 0 WHERE is_default = 1');
            $pdo->prepare('UPDATE ticket_templates SET is_default = 1, is_active = 1 WHERE id = :id')->execute(['id' => $id]);
            $pdo->commit();
        } catch (\Throwable $e) {
            if ($pdo->inTransaction()) $pdo->rollBack();
            throw $e;
        }
        (new AuditLogger($this->database))->log((int) $actor['id'], null, 'ticket_template_default_set', 'ticket_template', $id);
        return $this->present($this->find($id) ?? []);
    }

    public function toggle(array $actor, int $id): array
    {
        $this->assertManage($actor);
        $existing = $this->find($id);
        if ($existing === null) Response::error('القالب غير موجود.', 'NOT_FOUND', 404);
        if ((int) $existing['is_default'] === 1) Response::error('لا يمكن تعطيل القالب الافتراضي.', 'VALIDATION_ERROR', 422);
        $newState = (int) $existing['is_active'] === 1 ? 0 : 1;
        $this->database->pdo()->prepare('UPDATE ticket_templates SET is_active = :state WHERE id = :id')->execute(['state' => $newState, 'id' => $id]);
        (new AuditLogger($this->database))->log((int) $actor['id'], null, 'ticket_template_toggled', 'ticket_template', $id, ['is_active' => (int) $existing['is_active']], ['is_active' => $newState]);
        return $this->present($this->find($id) ?? []);
    }

    public function delete(array $actor, int $id): void
    {
        $this->assertManage($actor);
        $existing = $this->find($id);
        if ($existing === null) Response::error('القالب غير موجود.', 'NOT_FOUND', 404);
        if ((int) $existing['is_default'] === 1) Response::error('لا يمكن حذف القالب الافتراضي.', 'VALIDATION_ERROR', 422);
        $this->database->pdo()->prepare('DELETE FROM ticket_templates WHERE id = :id')->execute(['id' => $id]);
        (new AuditLogger($this->database))->log((int) $actor['id'], null, 'ticket_template_deleted', 'ticket_template', $id);
    }

    /** القالب الفعّال للعرض حسب القناة (public). */
    public function publicTemplate(string $channel = 'app'): array
    {
        $pdo = $this->database->pdo();
        $statement = $pdo->prepare('SELECT * FROM ticket_templates WHERE is_active = 1 AND channel = :channel ORDER BY is_default DESC, id ASC LIMIT 1');
        $statement->execute(['channel' => $channel]);
        $row = $statement->fetch(PDO::FETCH_ASSOC);
        if (!is_array($row)) {
            $row = $pdo->query('SELECT * FROM ticket_templates WHERE is_active = 1 ORDER BY is_default DESC, id ASC LIMIT 1')->fetch(PDO::FETCH_ASSOC);
        }
        return is_array($row) ? $this->present($row) : [];
    }

    /** @return array<string, mixed>|null */
    private function find(int $id): ?array
    {
        if ($id < 1) return null;
        $statement = $this->database->pdo()->prepare('SELECT * FROM ticket_templates WHERE id = :id LIMIT 1');
        $statement->execute(['id' => $id]);
        return $statement->fetch(PDO::FETCH_ASSOC) ?: null;
    }

    /** @return array<string, mixed> */
    private function present(array $row): array
    {
        if ($row === []) return [];
        $row['id'] = (int) $row['id'];
        $row['is_default'] = (int) $row['is_default'];
        $row['is_active'] = (int) $row['is_active'];
        $row['show_qr'] = (int) $row['show_qr'];
        $row['font_size_scale'] = (int) $row['font_size_scale'];
        $row['info_order'] = $row['info_order_json'] !== null && $row['info_order_json'] !== '' ? (json_decode((string) $row['info_order_json'], true) ?: []) : [];
        return $row;
    }

    /** @return array<string, mixed> */
    private function normalize(array $input, ?array $existing = null): array
    {
        $name = Security::optionalText($input['name'] ?? $existing['name'] ?? null, 160);
        if ($name === '') Response::error('اسم القالب مطلوب.', 'VALIDATION_ERROR', 422);
        $channel = in_array((string) ($input['channel'] ?? $existing['channel'] ?? 'shared'), ['site', 'app', 'shared'], true)
            ? (string) ($input['channel'] ?? $existing['channel'] ?? 'shared') : 'shared';
        $order = $input['info_order'] ?? null;
        if ($order === null && isset($input['info_order_json'])) {
            $decoded = json_decode((string) $input['info_order_json'], true);
            $order = is_array($decoded) ? $decoded : null;
        }
        if ($order === null) $order = $existing['info_order_json'] ?? '[]';
        $infoOrderJson = is_array($order) ? json_encode(array_values(array_map('strval', $order)), JSON_UNESCAPED_UNICODE) : (string) $order;
        return [
            'name' => $name,
            'channel' => $channel,
            'is_active' => $this->bool($input['is_active'] ?? $existing['is_active'] ?? 1, 1),
            'logo_path' => Security::optionalText($input['logo_path'] ?? $existing['logo_path'] ?? null, 255),
            'title' => Security::optionalText($input['title'] ?? $existing['title'] ?? null, 200),
            'primary_color' => $this->color($input['primary_color'] ?? $existing['primary_color'] ?? null, '#0B2D5D'),
            'secondary_color' => $this->color($input['secondary_color'] ?? $existing['secondary_color'] ?? null, '#111111'),
            'background_color' => $this->color($input['background_color'] ?? $existing['background_color'] ?? null, '#ffffff'),
            'text_color' => $this->color($input['text_color'] ?? $existing['text_color'] ?? null, '#111111'),
            'font_family' => Security::optionalText($input['font_family'] ?? $existing['font_family'] ?? null, 120) ?: 'IBM Plex Sans Arabic',
            'font_size_scale' => max(50, min(200, (int) ($input['font_size_scale'] ?? $existing['font_size_scale'] ?? 100))),
            'border_style' => in_array((string) ($input['border_style'] ?? ''), ['solid', 'dashed', 'dotted', 'none'], true) ? (string) $input['border_style'] : (string) ($existing['border_style'] ?? 'solid'),
            'border_color' => $this->color($input['border_color'] ?? $existing['border_color'] ?? null, '#dddddd'),
            'info_order_json' => $infoOrderJson,
            'header_html' => Security::sanitizeHtml((string) ($input['header_html'] ?? $existing['header_html'] ?? '')),
            'footer_html' => Security::sanitizeHtml((string) ($input['footer_html'] ?? $existing['footer_html'] ?? '')),
            'contact_info' => Security::optionalText($input['contact_info'] ?? $existing['contact_info'] ?? null, 600),
            'terms' => Security::optionalText($input['terms'] ?? $existing['terms'] ?? null, 1000),
            'show_qr' => $this->bool($input['show_qr'] ?? $existing['show_qr'] ?? 1, 1),
            'layout_json' => isset($input['layout_json']) && is_string($input['layout_json'])
                ? (json_decode($input['layout_json'], true) !== null ? $input['layout_json'] : ($existing['layout_json'] ?? null))
                : ($existing['layout_json'] ?? null),
        ];
    }

    private function color(mixed $value, string $default): string
    {
        $color = trim((string) $value);
        return preg_match('/^#[0-9a-fA-F]{3,8}$/', $color) === 1 ? $color : $default;
    }

    private function bool(mixed $value, int $default): int
    {
        if ($value === null || $value === '') return $default;
        return filter_var($value, FILTER_VALIDATE_BOOLEAN, FILTER_NULL_ON_FAILURE) === true ? 1 : 0;
    }

    private function ensureTable(): void
    {
        $this->database->pdo()->exec("CREATE TABLE IF NOT EXISTS ticket_templates (
            id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
            name VARCHAR(160) NOT NULL,
            channel ENUM('site','app','shared') NOT NULL DEFAULT 'shared',
            is_default TINYINT(1) NOT NULL DEFAULT 0,
            is_active TINYINT(1) NOT NULL DEFAULT 1,
            logo_path VARCHAR(255) NULL,
            title VARCHAR(200) NOT NULL DEFAULT '',
            primary_color VARCHAR(20) NOT NULL DEFAULT '#0B2D5D',
            secondary_color VARCHAR(20) NOT NULL DEFAULT '#111111',
            background_color VARCHAR(20) NOT NULL DEFAULT '#ffffff',
            text_color VARCHAR(20) NOT NULL DEFAULT '#111111',
            font_family VARCHAR(120) NOT NULL DEFAULT 'IBM Plex Sans Arabic',
            font_size_scale TINYINT UNSIGNED NOT NULL DEFAULT 100,
            border_style VARCHAR(40) NOT NULL DEFAULT 'solid',
            border_color VARCHAR(20) NOT NULL DEFAULT '#dddddd',
            info_order_json TEXT NULL,
            header_html TEXT NULL,
            footer_html TEXT NULL,
            contact_info TEXT NULL,
            terms TEXT NULL,
            show_qr TINYINT(1) NOT NULL DEFAULT 1,
            layout_json TEXT NULL,
            created_by BIGINT UNSIGNED NULL,
            created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
            updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            KEY idx_ticket_templates_default (is_default, is_active)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci");
        $exists = (int) $this->database->pdo()->query('SELECT COUNT(*) FROM ticket_templates')->fetchColumn();
        if ($exists === 0) {
            $this->database->pdo()->exec("INSERT INTO ticket_templates (name, channel, is_default, title, info_order_json) VALUES ('القالب الافتراضي','shared',1,'تذكرة سفر','[\"booking_number\",\"passenger_name\",\"route\",\"date\",\"time\",\"seat\",\"price\",\"qr\"]')");
        }
    }

    private function assertManage(array $actor): void
    {
        if (!in_array('manage_ticket_templates', $actor['permissions'] ?? [], true)
            && !in_array('manage_settings', $actor['permissions'] ?? [], true)
            && !in_array('super_admin', $actor['roles'] ?? [], true)) {
            Response::error('لا تملك صلاحية إدارة قوالب التذاكر.', 'FORBIDDEN', 403);
        }
    }
}
