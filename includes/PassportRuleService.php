<?php
declare(strict_types=1);

namespace App\Includes;

use App\Classes\Database;
use PDO;

/**
 * قواعد رقم الجواز حسب الجنسية. تعتمد جدول الجنسيات الفعلي `countries`.
 * قاعدة عامة (country_id = NULL) تُستخدم عند عدم وجود قاعدة للجنسية.
 * التحقق يُطبَّق في الخادم وليس الواجهة فقط.
 */
final class PassportRuleService
{
    public function __construct(private Database $database)
    {
        $this->ensureTable();
    }

    /** @return list<array<string, mixed>> قواعد نوعية (لكل جنسية). */
    public function list(array $actor): array
    {
        $this->assertManage($actor);
        return $this->database->pdo()->query(
            'SELECT pr.id, pr.country_id, c.code AS country_code, c.name_ar AS country_name,
                    pr.is_enabled, pr.min_length, pr.max_length, pr.allowed_chars, pr.regex, pr.error_message_ar, pr.error_message_en
             FROM passport_rules pr LEFT JOIN countries c ON c.id = pr.country_id
             WHERE pr.country_id IS NOT NULL ORDER BY c.name_ar ASC'
        )->fetchAll(PDO::FETCH_ASSOC);
    }

    /** القاعدة العامة (country_id = NULL). */
    public function general(array $actor): array
    {
        $this->assertGeneralAllowed($actor);
        return $this->generalRow();
    }

    /** القواعد العامة للاستهلاك من التطبيق/الموقع (بلا مصادقة). */
    public function publicRules(): array
    {
        $general = $this->generalRow();
        $specific = $this->database->pdo()->query(
            'SELECT c.code AS country_code, pr.is_enabled, pr.min_length, pr.max_length, pr.allowed_chars, pr.regex, pr.error_message_ar, pr.error_message_en
             FROM passport_rules pr JOIN countries c ON c.id = pr.country_id WHERE pr.country_id IS NOT NULL'
        )->fetchAll(PDO::FETCH_ASSOC);
        return ['general' => $general, 'by_country' => $specific];
    }

    public function updateGeneral(array $actor, array $input): array
    {
        $this->assertGeneralAllowed($actor);
        $data = $this->normalize($input, $this->generalRow());
        $this->database->pdo()->prepare(
            'UPDATE passport_rules SET is_enabled = :is_enabled, min_length = :min_length, max_length = :max_length,
             allowed_chars = :allowed_chars, regex = :regex, error_message_ar = :error_message_ar, error_message_en = :error_message_en
             WHERE country_id IS NULL'
        )->execute($data);
        (new AuditLogger($this->database))->log((int) $actor['id'], null, 'passport_rule_general_updated', 'passport_rule', null, null, $data);
        return $this->generalRow();
    }

    public function upsertForCountry(array $actor, int $countryId, array $input): array
    {
        $this->assertManage($actor);
        if ($countryId < 1) Response::error('جنسية غير صالحة.', 'VALIDATION_ERROR', 422);
        $check = $this->database->pdo()->prepare('SELECT id FROM countries WHERE id = :id LIMIT 1');
        $check->execute(['id' => $countryId]);
        if (!$check->fetch()) Response::error('الجنسية غير موجودة.', 'NOT_FOUND', 404);
        $existing = $this->findByCountry($countryId);
        $data = $this->normalize($input, $existing ?? ['is_enabled' => 0]);
        $pdo = $this->database->pdo();
        if ($existing === null) {
            $pdo->prepare(
                'INSERT INTO passport_rules (country_id, is_enabled, min_length, max_length, allowed_chars, regex, error_message_ar, error_message_en)
                 VALUES (:country_id, :is_enabled, :min_length, :max_length, :allowed_chars, :regex, :error_message_ar, :error_message_en)'
            )->execute($data + ['country_id' => $countryId]);
        } else {
            $pdo->prepare(
                'UPDATE passport_rules SET is_enabled = :is_enabled, min_length = :min_length, max_length = :max_length,
                 allowed_chars = :allowed_chars, regex = :regex, error_message_ar = :error_message_ar, error_message_en = :error_message_en
                 WHERE country_id = :country_id'
            )->execute($data + ['country_id' => $countryId]);
        }
        (new AuditLogger($this->database))->log((int) $actor['id'], null, 'passport_rule_updated', 'passport_rule', $countryId, null, $data);
        return $this->findByCountry($countryId) ?? [];
    }

    public function deleteForCountry(array $actor, int $countryId): void
    {
        $this->assertManage($actor);
        $this->database->pdo()->prepare('DELETE FROM passport_rules WHERE country_id = :id')->execute(['id' => $countryId]);
        (new AuditLogger($this->database))->log((int) $actor['id'], null, 'passport_rule_deleted', 'passport_rule', $countryId);
    }

    /**
     * التحقق من رقم جواز حسب رمز الجنسية (ISO2). يعيد null عند النجاح أو رسالة خطأ عربية.
     * @return string|null
     */
    public function validatePassport(?string $countryCode, string $number): ?string
    {
        $rule = null;
        if ($countryCode !== null && $countryCode !== '') {
            $statement = $this->database->pdo()->prepare(
                'SELECT is_enabled, min_length, max_length, allowed_chars, regex, error_message_ar
                 FROM passport_rules pr JOIN countries c ON c.id = pr.country_id WHERE c.code = :code LIMIT 1'
            );
            $statement->execute(['code' => strtoupper($countryCode)]);
            $row = $statement->fetch(PDO::FETCH_ASSOC);
            if (is_array($row) && (int) $row['is_enabled'] === 1) $rule = $row;
        }
        if ($rule === null) {
            $general = $this->generalRow();
            if ((int) ($general['is_enabled'] ?? 0) === 1) $rule = $general;
        }
        if ($rule === null) return null; // لا قاعدة مطبَّقة → لا قيد.

        $min = (int) $rule['min_length'];
        $max = (int) $rule['max_length'];
        $len = mb_strlen($number);
        $fail = $len < $min || $len > $max;
        if (!$fail) {
            $pattern = $this->patternFromChars((string) $rule['allowed_chars']);
            if ($pattern !== null && $number !== '' && preg_match($pattern, $number) !== 1) $fail = true;
        }
        if (!$fail && trim((string) $rule['regex']) !== '') {
            $custom = '~' . str_replace('~', '\\~', (string) $rule['regex']) . '~u';
            if (@preg_match($custom, $number) !== 1) $fail = true;
        }
        if (!$fail) return null;
        $message = trim((string) $rule['error_message_ar']);
        return $message !== '' ? $message : 'رقم الجواز غير مطابق لقواعد الجنسية المختارة.';
    }

    /** بناء نمط من قائمة الأحرف المسموحة (latin,digits,dash,...). */
    private function patternFromChars(string $allowedChars): ?string
    {
        $sets = array_filter(array_map('trim', explode(',', strtolower($allowedChars))));
        $allowedSets = ['latin', 'arabic', 'digits', 'dash', 'space'];
        $sets = array_values(array_intersect($sets, $allowedSets));
        if ($sets === []) return null;
        $parts = [];
        if (in_array('latin', $sets, true)) $parts[] = 'A-Za-z';
        if (in_array('arabic', $sets, true)) $parts[] = '\x{0621}-\x{064A}';
        if (in_array('digits', $sets, true)) $parts[] = '0-9';
        if (in_array('dash', $sets, true)) $parts[] = '\-';
        if (in_array('space', $sets, true)) $parts[] = ' ';
        return '~^[' . implode('', $parts) . ']+$~u';
    }

    /** @return array<string, mixed>|null */
    private function findByCountry(int $countryId): ?array
    {
        $statement = $this->database->pdo()->prepare(
            'SELECT id, country_id, is_enabled, min_length, max_length, allowed_chars, regex, error_message_ar, error_message_en FROM passport_rules WHERE country_id = :id LIMIT 1'
        );
        $statement->execute(['id' => $countryId]);
        return $statement->fetch(PDO::FETCH_ASSOC) ?: null;
    }

    /** @return array<string, mixed> */
    private function generalRow(): array
    {
        $row = $this->database->pdo()->query(
            'SELECT id, is_enabled, min_length, max_length, allowed_chars, regex, error_message_ar, error_message_en FROM passport_rules WHERE country_id IS NULL LIMIT 1'
        )->fetch(PDO::FETCH_ASSOC) ?: [];
        return [
            'is_enabled' => (int) ($row['is_enabled'] ?? 0),
            'min_length' => (int) ($row['min_length'] ?? 6),
            'max_length' => (int) ($row['max_length'] ?? 20),
            'allowed_chars' => (string) ($row['allowed_chars'] ?? 'latin,digits'),
            'regex' => (string) ($row['regex'] ?? ''),
            'error_message_ar' => (string) ($row['error_message_ar'] ?? ''),
            'error_message_en' => (string) ($row['error_message_en'] ?? ''),
        ];
    }

    /** @return array<string, mixed> */
    private function normalize(array $input, array $existing): array
    {
        $min = max(1, min(64, (int) ($input['min_length'] ?? $existing['min_length'] ?? 6)));
        $max = max($min, min(64, (int) ($input['max_length'] ?? $existing['max_length'] ?? 20)));
        $regex = trim((string) ($input['regex'] ?? $existing['regex'] ?? ''));
        if ($regex !== '' && @preg_match('~' . str_replace('~', '\\~', $regex) . '~u', '') === false) {
            Response::error('نمط Regex غير صالح.', 'VALIDATION_ERROR', 422);
        }
        return [
            'is_enabled' => $this->bool($input['is_enabled'] ?? $existing['is_enabled'] ?? 0, 0),
            'min_length' => $min,
            'max_length' => $max,
            'allowed_chars' => Security::optionalText($input['allowed_chars'] ?? $existing['allowed_chars'] ?? 'latin,digits', 160),
            'regex' => $regex,
            'error_message_ar' => Security::optionalText($input['error_message_ar'] ?? $existing['error_message_ar'] ?? null, 255),
            'error_message_en' => Security::optionalText($input['error_message_en'] ?? $existing['error_message_en'] ?? null, 255),
        ];
    }

    private function ensureTable(): void
    {
        $this->database->pdo()->exec("CREATE TABLE IF NOT EXISTS passport_rules (
            id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
            country_id BIGINT UNSIGNED NULL,
            is_enabled TINYINT(1) NOT NULL DEFAULT 0,
            min_length SMALLINT UNSIGNED NOT NULL DEFAULT 6,
            max_length SMALLINT UNSIGNED NOT NULL DEFAULT 20,
            allowed_chars VARCHAR(160) NOT NULL DEFAULT 'latin,digits',
            regex VARCHAR(255) NOT NULL DEFAULT '',
            error_message_ar VARCHAR(255) NOT NULL DEFAULT '',
            error_message_en VARCHAR(255) NOT NULL DEFAULT '',
            created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
            updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            KEY idx_passport_rules_country (country_id)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci");
        $exists = (int) $this->database->pdo()->query('SELECT COUNT(*) FROM passport_rules WHERE country_id IS NULL')->fetchColumn();
        if ($exists === 0) {
            $this->database->pdo()->exec("INSERT INTO passport_rules (country_id, is_enabled, min_length, max_length, allowed_chars, error_message_ar, error_message_en) VALUES (NULL, 0, 6, 20, 'latin,digits', 'رقم الجواز غير صالح.', 'Invalid passport number.')");
        }
    }

    private function bool(mixed $value, int $default): int
    {
        if ($value === null || $value === '') return $default;
        return filter_var($value, FILTER_VALIDATE_BOOLEAN, FILTER_NULL_ON_FAILURE) === true ? 1 : 0;
    }

    private function assertManage(array $actor): void
    {
        if (!in_array('manage_passport_rules', $actor['permissions'] ?? [], true)
            && !in_array('manage_settings', $actor['permissions'] ?? [], true)
            && !in_array('super_admin', $actor['roles'] ?? [], true)) {
            Response::error('لا تملك صلاحية إدارة قواعد الجواز.', 'FORBIDDEN', 403);
        }
    }

    private function assertGeneralAllowed(array $actor): void
    {
        $this->assertManage($actor);
    }
}
