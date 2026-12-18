<?php
declare(strict_types=1);

namespace App\Includes;

use App\Classes\Database;
use PDO;

/**
 * تعريفات حقول المسافر الديناميكية وقيمها + التحقق المركزي في الخادم.
 * - الحقول الأساسية (is_core=1) تعكس أعمدة جدول passengers.
 * - الحقول الديناميكية تُخزَّن قيمها في passenger_field_values (بدون عمود لكل حقل).
 * - تعريفات الحقول مركزية في الخادم ويستهلكها الموقع وتطبيق Android عبر API.
 */
final class PassengerFieldService
{
    /** الحقول الأساسية مرتبطة فعليًا بأعمدة جدول passengers. */
    private const CORE_KEY_TO_COLUMN = [
        'full_name_ar' => 'full_name_ar',
        'gender' => 'gender',
        'nationality' => 'nationality_country_id',
        'phone_country_code' => 'phone_country_code',
        'phone' => 'phone',
        'birth_date' => 'birth_date',
        'birth_place' => 'birth_place',
        'passport_number' => 'passport_number',
        'passport_issue_date' => 'passport_issue_date',
        'passport_issue_place' => 'passport_issue_place',
        'visa_type' => 'visa_type_id',
        'visa_number' => 'visa_number',
        'passport_image' => 'passport_image_path',
    ];

    public function __construct(private Database $database)
    {
        $this->ensureTable();
    }

    /** كل التعريفات (لوحة الإدارة). @return list<array<string, mixed>> */
    public function definitions(array $actor): array
    {
        $this->assertManage($actor);
        $rows = $this->database->pdo()->query(
            'SELECT * FROM passenger_field_definitions ORDER BY sort_order ASC, id ASC'
        )->fetchAll(PDO::FETCH_ASSOC);
        return array_map([$this, 'decorate'], $rows);
    }

    /** التعريفات الفعّالة للاستهلاك العام (موقع/تطبيق) مع تصفية التبعيات. @return list<array<string, mixed>> */
    public function publicDefinitions(string $channel = 'app', array $context = []): array
    {
        $column = $channel === 'site' ? 'show_on_site' : 'show_on_app';
        $rows = $this->database->pdo()->query(
            "SELECT * FROM passenger_field_definitions WHERE is_active = 1 AND {$column} = 1 ORDER BY sort_order ASC, id ASC"
        )->fetchAll(PDO::FETCH_ASSOC);
        $nationality = strtoupper((string) ($context['nationality_code'] ?? ''));
        $visaTypeId = (int) ($context['visa_type_id'] ?? 0);
        $result = [];
        foreach ($rows as $row) {
            if (!$this->dependencyMatches($row, $nationality, $visaTypeId)) continue;
            $result[] = $this->decorate($row, true);
        }
        return $result;
    }

    public function create(array $actor, array $input): array
    {
        $this->assertManage($actor);
        $data = $this->normalize($input);
        $pdo = $this->database->pdo();
        $dup = $pdo->prepare('SELECT id FROM passenger_field_definitions WHERE field_key = :key LIMIT 1');
        $dup->execute(['key' => $data['field_key']]);
        if ($dup->fetch()) Response::error('مفتاح الحقل مستخدم مسبقًا.', 'DUPLICATE_ENTRY', 409);
        $statement = $pdo->prepare(
            'INSERT INTO passenger_field_definitions
             (field_key, name_ar, name_en, description_ar, description_en, field_type, is_core, is_active, is_required,
              min_length, max_length, min_value, max_value, input_pattern, error_message_ar, error_message_en, default_value,
              allowed_chars, allowed_languages, options_json, show_on_site, show_on_app, depends_on_nationality, depends_on_visa_type_id, sort_order)
             VALUES
             (:field_key, :name_ar, :name_en, :description_ar, :description_en, :field_type, 0, :is_active, :is_required,
              :min_length, :max_length, :min_value, :max_value, :input_pattern, :error_message_ar, :error_message_en, :default_value,
              :allowed_chars, :allowed_languages, :options_json, :show_on_site, :show_on_app, :depends_on_nationality, :depends_on_visa_type_id, :sort_order)'
        );
        $statement->execute($data);
        $id = (int) $pdo->lastInsertId();
        (new AuditLogger($this->database))->log((int) $actor['id'], null, 'passenger_field_created', 'passenger_field', $id, null, $data);
        return $this->find($id) ?? [];
    }

    public function update(array $actor, int $id, array $input): array
    {
        $this->assertManage($actor);
        $existing = $this->find($id);
        if ($existing === null) Response::error('الحقل غير موجود.', 'NOT_FOUND', 404);
        $data = $this->normalize($input, $existing);
        if ((int) $existing['is_core'] === 1) {
            // لا يُسمح بتغيير المفتاح أو النوع للحقول الأساسية.
            $data['field_key'] = $existing['field_key'];
            $data['field_type'] = $existing['field_type'];
        }
        $this->database->pdo()->prepare(
            'UPDATE passenger_field_definitions SET field_key = :field_key, name_ar = :name_ar, name_en = :name_en,
             description_ar = :description_ar, description_en = :description_en, field_type = :field_type,
             is_active = :is_active, is_required = :is_required, min_length = :min_length, max_length = :max_length,
             min_value = :min_value, max_value = :max_value, input_pattern = :input_pattern, error_message_ar = :error_message_ar,
             error_message_en = :error_message_en, default_value = :default_value, allowed_chars = :allowed_chars,
             allowed_languages = :allowed_languages, options_json = :options_json, show_on_site = :show_on_site,
             show_on_app = :show_on_app, depends_on_nationality = :depends_on_nationality,
             depends_on_visa_type_id = :depends_on_visa_type_id, sort_order = :sort_order WHERE id = :id'
        )->execute($data + ['id' => $id]);
        (new AuditLogger($this->database))->log((int) $actor['id'], null, 'passenger_field_updated', 'passenger_field', $id,
            ['is_active' => (int) $existing['is_active'], 'is_required' => (int) $existing['is_required']], ['is_active' => $data['is_active'], 'is_required' => $data['is_required']]);
        return $this->find($id) ?? [];
    }

    public function toggle(array $actor, int $id): array
    {
        $this->assertManage($actor);
        $existing = $this->find($id);
        if ($existing === null) Response::error('الحقل غير موجود.', 'NOT_FOUND', 404);
        $newState = (int) $existing['is_active'] === 1 ? 0 : 1;
        $this->database->pdo()->prepare('UPDATE passenger_field_definitions SET is_active = :state WHERE id = :id')->execute(['state' => $newState, 'id' => $id]);
        (new AuditLogger($this->database))->log((int) $actor['id'], null, 'passenger_field_toggled', 'passenger_field', $id, ['is_active' => (int) $existing['is_active']], ['is_active' => $newState]);
        return $this->find($id) ?? [];
    }

    /** حذف حقل ديناميكي (الحقول الأساسية تُعطَّل فقط ولا تُحذف). */
    public function delete(array $actor, int $id): void
    {
        $this->assertManage($actor);
        $existing = $this->find($id);
        if ($existing === null) Response::error('الحقل غير موجود.', 'NOT_FOUND', 404);
        if ((int) $existing['is_core'] === 1) Response::error('لا يمكن حذف حقل أساسي، يمكن تعطيله فقط.', 'VALIDATION_ERROR', 422);
        // القيم القديمة لا تُحذف للحفاظ على البيانات التاريخية.
        $this->database->pdo()->prepare('DELETE FROM passenger_field_definitions WHERE id = :id')->execute(['id' => $id]);
        (new AuditLogger($this->database))->log((int) $actor['id'], null, 'passenger_field_deleted', 'passenger_field', $id, ['field_key' => $existing['field_key']]);
    }

    /** إعادة ترتيب الحقول. @param array<int|string, int> $order map: id => sort_order */
    public function reorder(array $actor, array $order): array
    {
        $this->assertManage($actor);
        $pdo = $this->database->pdo();
        $update = $pdo->prepare('UPDATE passenger_field_definitions SET sort_order = :sort WHERE id = :id');
        $pdo->beginTransaction();
        try {
            foreach ($order as $id => $sort) {
                $update->execute(['sort' => (int) $sort, 'id' => (int) $id]);
            }
            $pdo->commit();
        } catch (\Throwable $e) {
            if ($pdo->inTransaction()) $pdo->rollBack();
            throw $e;
        }
        (new AuditLogger($this->database))->log((int) $actor['id'], null, 'passenger_fields_reordered', 'passenger_field', null, null, ['order' => $order]);
        return $this->definitions($actor);
    }

    /**
     * التحقق المركزي من بيانات مسافر واحد (حقول أساسية + ديناميكية + جواز + تأشيرة).
     * @return array{errors: array<string,string>, normalized: array<string,mixed>}
     */
    public function validatePassenger(array $input, array $context = []): array
    {
        $errors = [];
        $normalized = [];
        $definitions = $this->publicDefinitions((string) ($context['channel'] ?? 'app'), $context);
        $byKey = [];
        foreach ($definitions as $definition) $byKey[$definition['field_key']] = $definition;

        $visaTypeId = (int) ($input['visa_type_id'] ?? $context['visa_type_id'] ?? 0);
        $nationalityCode = (string) ($context['nationality_code'] ?? '');
        if ($nationalityCode === '' && !empty($input['nationality_country_id'])) {
            $statement = $this->database->pdo()->prepare('SELECT code FROM countries WHERE id = :id LIMIT 1');
            $statement->execute(['id' => (int) $input['nationality_country_id']]);
            $nationalityCode = strtoupper((string) ($statement->fetchColumn() ?: ''));
        }
        $requiresVisaNumber = true;
        if ($visaTypeId > 0) {
            $statement = $this->database->pdo()->prepare('SELECT requires_visa_number FROM visa_types WHERE id = :id LIMIT 1');
            $statement->execute(['id' => $visaTypeId]);
            $row = $statement->fetch(PDO::FETCH_ASSOC);
            if (is_array($row)) $requiresVisaNumber = (int) $row['requires_visa_number'] === 1;
        }

        foreach ($byKey as $key => $definition) {
            $raw = $input[$key] ?? null;
            $value = is_scalar($raw) ? trim((string) $raw) : '';
            $required = (int) $definition['is_required'] === 1;
            if ($key === 'visa_number' && !$requiresVisaNumber) $required = false;
            if ($required && $value === '') {
                $errors[$key] = $definition['error_message_ar'] !== '' ? $definition['error_message_ar'] : 'هذا الحقل مطلوب.';
                continue;
            }
            if ($value === '') { $normalized[$key] = ''; continue; }
            $message = $this->validateValue($definition, $value);
            if ($message !== null) { $errors[$key] = $message; continue; }
            if ($key === 'passport_number') {
                $ruleError = (new PassportRuleService($this->database))->validatePassport($nationalityCode !== '' ? $nationalityCode : null, strtoupper($value));
                if ($ruleError !== null) { $errors[$key] = $ruleError; continue; }
                $value = strtoupper($value);
            }
            if ($key === 'gender' && !in_array($value, ['male', 'female'], true)) {
                $errors[$key] = 'الجنس غير صالح.'; continue;
            }
            $normalized[$key] = $value;
        }
        return ['errors' => $errors, 'normalized' => $normalized];
    }

    /** حفظ القيم الديناميكية فقط (الحقول الأساسية تُحفظ في أعمدة passengers). */
    public function saveValues(int $passengerId, ?int $bookingId, ?int $customerId, array $values): void
    {
        $dynamicKeys = $this->dynamicKeys();
        $relevant = array_intersect_key($values, array_flip($dynamicKeys));
        if ($relevant === []) return;
        $pdo = $this->database->pdo();
        $statement = $pdo->prepare(
            'INSERT INTO passenger_field_values (passenger_id, booking_id, customer_id, field_key, value_text)
             VALUES (:passenger_id, :booking_id, :customer_id, :field_key, :value_text)
             ON DUPLICATE KEY UPDATE value_text = VALUES(value_text), booking_id = VALUES(booking_id), customer_id = VALUES(customer_id)'
        );
        foreach ($relevant as $key => $value) {
            $statement->execute([
                'passenger_id' => $passengerId,
                'booking_id' => $bookingId,
                'customer_id' => $customerId,
                'field_key' => $key,
                'value_text' => is_scalar($value) ? (string) $value : null,
            ]);
        }
    }

    /** @return array<string,string> */
    public function loadValues(int $passengerId): array
    {
        if ($passengerId < 1) return [];
        $statement = $this->database->pdo()->prepare('SELECT field_key, value_text FROM passenger_field_values WHERE passenger_id = :id');
        $statement->execute(['id' => $passengerId]);
        $out = [];
        foreach ($statement->fetchAll(PDO::FETCH_ASSOC) as $row) $out[(string) $row['field_key']] = (string) $row['value_text'];
        return $out;
    }

    /** @return list<string> */
    private function dynamicKeys(): array
    {
        $rows = $this->database->pdo()->query('SELECT field_key FROM passenger_field_definitions WHERE is_core = 0')->fetchAll(PDO::FETCH_COLUMN);
        return array_map('strval', $rows);
    }

    private function validateValue(array $definition, string $value): ?string
    {
        $type = (string) $definition['field_type'];
        $minLength = $definition['min_length'] !== null ? (int) $definition['min_length'] : null;
        $maxLength = $definition['max_length'] !== null ? (int) $definition['max_length'] : null;
        $length = mb_strlen($value);
        if ($minLength !== null && $length < $minLength) return $this->errorMessage($definition, 'القيمة أقصر من الحد الأدنى المسموح.');
        if ($maxLength !== null && $length > $maxLength) return $this->errorMessage($definition, 'القيمة أطول من الحد الأقصى المسموح.');
        switch ($type) {
            case 'number':
                if (!is_numeric($value)) return $this->errorMessage($definition, 'يجب أن تكون القيمة رقمًا.');
                if ($definition['min_value'] !== null && (float) $value < (float) $definition['min_value']) return $this->errorMessage($definition, 'القيمة أقل من الحد الأدنى.');
                if ($definition['max_value'] !== null && (float) $value > (float) $definition['max_value']) return $this->errorMessage($definition, 'القيمة أعلى من الحد الأقصى.');
                break;
            case 'date':
                if (!preg_match('/^\d{4}-\d{2}-\d{2}$/', $value)) return $this->errorMessage($definition, 'صيغة التاريخ غير صحيحة.');
                [$y, $m, $d] = array_map('intval', explode('-', $value));
                if (!checkdate($m, $d, $y)) return $this->errorMessage($definition, 'تاريخ غير صالح.');
                break;
            case 'email':
                if (filter_var($value, FILTER_VALIDATE_EMAIL) === false) return $this->errorMessage($definition, 'البريد الإلكتروني غير صالح.');
                break;
            case 'phone':
                if (preg_match('/^[0-9+\- ]{5,32}$/', $value) !== 1) return $this->errorMessage($definition, 'رقم الهاتف غير صالح.');
                break;
            case 'select':
            case 'multiselect':
                $options = $definition['options'] ?? [];
                // الحقول المنسدلة بلا خيارات معرّفة لا تفرض قيدًا على القيمة؛ الحقول الأساسية
                // (الجنس/الجنسية/نوع التأشيرة) تُشتق خياراتها من جداول مرجعية وتُتحقق بمسارات مخصّصة.
                if ($options !== []) {
                    $selected = $type === 'multiselect' ? array_map('trim', explode(',', $value)) : [$value];
                    foreach ($selected as $choice) {
                        if ($choice !== '' && !in_array($choice, $options, true)) return $this->errorMessage($definition, 'قيمة غير مسموحة ضمن الخيارات.');
                    }
                }
                break;
        }
        $pattern = trim((string) $definition['input_pattern']);
        if ($pattern !== '' && @preg_match('~' . str_replace('~', '\\~', $pattern) . '~u', $value) !== 1) {
            return $this->errorMessage($definition, 'قيمة الحقل لا تطابق النمط المطلوب.');
        }
        $allowedChars = trim((string) $definition['allowed_chars']);
        if ($allowedChars !== '') {
            $error = $this->validateAllowedChars($allowedChars, $value, $definition);
            if ($error !== null) return $error;
        }
        return null;
    }

    private function validateAllowedChars(string $allowedChars, string $value, array $definition): ?string
    {
        $sets = array_filter(array_map('trim', explode(',', strtolower($allowedChars))));
        $allowed = ['latin', 'arabic', 'digits', 'dash', 'space'];
        $sets = array_values(array_intersect($sets, $allowed));
        if ($sets === []) return null;
        $parts = [];
        if (in_array('latin', $sets, true)) $parts[] = 'A-Za-z';
        if (in_array('arabic', $sets, true)) $parts[] = '\x{0621}-\x{064A}';
        if (in_array('digits', $sets, true)) $parts[] = '0-9';
        if (in_array('dash', $sets, true)) $parts[] = '\-';
        if (in_array('space', $sets, true)) $parts[] = ' ';
        if (preg_match('~^[' . implode('', $parts) . ']+$~u', $value) !== 1) {
            return $this->errorMessage($definition, 'الحقل يحتوي على أحرف غير مسموحة.');
        }
        return null;
    }

    private function errorMessage(array $definition, string $fallback): string
    {
        $message = trim((string) ($definition['error_message_ar'] ?? ''));
        return $message !== '' ? $message : $fallback;
    }

    /** @return array<string, mixed>|null */
    private function find(int $id): ?array
    {
        if ($id < 1) return null;
        $statement = $this->database->pdo()->prepare('SELECT * FROM passenger_field_definitions WHERE id = :id LIMIT 1');
        $statement->execute(['id' => $id]);
        $row = $statement->fetch(PDO::FETCH_ASSOC);
        return is_array($row) ? $this->decorate($row) : null;
    }

    /** @return array<string, mixed> */
    private function decorate(array $row, bool $public = false): array
    {
        $row['id'] = (int) $row['id'];
        $row['is_core'] = (int) $row['is_core'];
        $row['is_active'] = (int) $row['is_active'];
        $row['is_required'] = (int) $row['is_required'];
        $row['show_on_site'] = (int) $row['show_on_site'];
        $row['show_on_app'] = (int) $row['show_on_app'];
        $row['sort_order'] = (int) $row['sort_order'];
        $row['options'] = $row['options_json'] !== null && $row['options_json'] !== '' ? (json_decode((string) $row['options_json'], true) ?: []) : [];
        if ($public) {
            unset($row['is_core'], $row['created_at'], $row['updated_at']);
            $row['column'] = self::CORE_KEY_TO_COLUMN[$row['field_key']] ?? null;
        }
        return $row;
    }

    private function dependencyMatches(array $row, string $nationalityCode, int $visaTypeId): bool
    {
        $depNationality = strtoupper(trim((string) $row['depends_on_nationality']));
        if ($depNationality !== '' && $nationalityCode !== '' && $depNationality !== $nationalityCode) return false;
        if ($depNationality !== '' && $nationalityCode === '') return false;
        $depVisa = $row['depends_on_visa_type_id'] !== null ? (int) $row['depends_on_visa_type_id'] : 0;
        if ($depVisa > 0 && $visaTypeId !== $depVisa) return false;
        return true;
    }

    /** @return array<string, mixed> */
    private function normalize(array $input, ?array $existing = null): array
    {
        $fieldKey = strtolower(trim((string) ($input['field_key'] ?? $existing['field_key'] ?? '')));
        $fieldKey = preg_replace('/[^a-z0-9_]/', '', $fieldKey) ?? '';
        $nameAr = Security::optionalText($input['name_ar'] ?? $existing['name_ar'] ?? null, 160);
        if ($fieldKey === '' || $nameAr === '') Response::error('مفتاح الحقل والاسم العربي مطلوبان.', 'VALIDATION_ERROR', 422);
        $types = ['text', 'number', 'date', 'select', 'multiselect', 'passport_number', 'visa_number', 'phone', 'email', 'file', 'image'];
        $type = (string) ($input['field_type'] ?? $existing['field_type'] ?? 'text');
        if (!in_array($type, $types, true)) Response::error('نوع الحقل غير مدعوم.', 'VALIDATION_ERROR', 422);
        $options = $input['options'] ?? null;
        $optionsJson = null;
        if (is_array($options)) {
            $optionsJson = json_encode(array_values(array_map('strval', $options)), JSON_UNESCAPED_UNICODE);
        } elseif (is_string($input['options_json'] ?? null)) {
            $decoded = json_decode((string) $input['options_json'], true);
            $optionsJson = is_array($decoded) ? json_encode(array_values(array_map('strval', $decoded)), JSON_UNESCAPED_UNICODE) : null;
        } elseif ($existing !== null) {
            $optionsJson = $existing['options_json'];
        }
        $visaDep = $input['depends_on_visa_type_id'] ?? $existing['depends_on_visa_type_id'] ?? null;
        return [
            'field_key' => $fieldKey,
            'name_ar' => $nameAr,
            'name_en' => Security::optionalText($input['name_en'] ?? $existing['name_en'] ?? null, 160),
            'description_ar' => Security::optionalText($input['description_ar'] ?? $existing['description_ar'] ?? null, 400),
            'description_en' => Security::optionalText($input['description_en'] ?? $existing['description_en'] ?? null, 400),
            'field_type' => $type,
            'is_active' => $this->bool($input['is_active'] ?? $existing['is_active'] ?? 0, 0),
            'is_required' => $this->bool($input['is_required'] ?? $existing['is_required'] ?? 0, 0),
            'min_length' => $this->nullableInt($input['min_length'] ?? $existing['min_length'] ?? null),
            'max_length' => $this->nullableInt($input['max_length'] ?? $existing['max_length'] ?? null),
            'min_value' => $this->nullableDecimal($input['min_value'] ?? $existing['min_value'] ?? null),
            'max_value' => $this->nullableDecimal($input['max_value'] ?? $existing['max_value'] ?? null),
            'input_pattern' => Security::optionalText($input['input_pattern'] ?? $existing['input_pattern'] ?? null, 255),
            'error_message_ar' => Security::optionalText($input['error_message_ar'] ?? $existing['error_message_ar'] ?? null, 255),
            'error_message_en' => Security::optionalText($input['error_message_en'] ?? $existing['error_message_en'] ?? null, 255),
            'default_value' => Security::optionalText($input['default_value'] ?? $existing['default_value'] ?? null, 255),
            'allowed_chars' => Security::optionalText($input['allowed_chars'] ?? $existing['allowed_chars'] ?? null, 160),
            'allowed_languages' => Security::optionalText($input['allowed_languages'] ?? $existing['allowed_languages'] ?? null, 160),
            'options_json' => $optionsJson,
            'show_on_site' => $this->bool($input['show_on_site'] ?? $existing['show_on_site'] ?? 1, 1),
            'show_on_app' => $this->bool($input['show_on_app'] ?? $existing['show_on_app'] ?? 1, 1),
            'depends_on_nationality' => strtoupper(Security::optionalText($input['depends_on_nationality'] ?? $existing['depends_on_nationality'] ?? null, 8)),
            'depends_on_visa_type_id' => $visaDep !== null && (int) $visaDep > 0 ? (int) $visaDep : null,
            'sort_order' => (int) ($input['sort_order'] ?? $existing['sort_order'] ?? 0),
        ];
    }

    private function ensureTable(): void
    {
        $this->database->pdo()->exec("CREATE TABLE IF NOT EXISTS passenger_field_definitions (
            id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
            field_key VARCHAR(64) NOT NULL,
            name_ar VARCHAR(160) NOT NULL,
            name_en VARCHAR(160) NOT NULL DEFAULT '',
            description_ar VARCHAR(400) NOT NULL DEFAULT '',
            description_en VARCHAR(400) NOT NULL DEFAULT '',
            field_type ENUM('text','number','date','select','multiselect','passport_number','visa_number','phone','email','file','image') NOT NULL DEFAULT 'text',
            is_core TINYINT(1) NOT NULL DEFAULT 0,
            is_active TINYINT(1) NOT NULL DEFAULT 0,
            is_required TINYINT(1) NOT NULL DEFAULT 0,
            min_length SMALLINT UNSIGNED NULL,
            max_length SMALLINT UNSIGNED NULL,
            min_value DECIMAL(14,2) NULL,
            max_value DECIMAL(14,2) NULL,
            input_pattern VARCHAR(255) NOT NULL DEFAULT '',
            error_message_ar VARCHAR(255) NOT NULL DEFAULT '',
            error_message_en VARCHAR(255) NOT NULL DEFAULT '',
            default_value VARCHAR(255) NOT NULL DEFAULT '',
            allowed_chars VARCHAR(160) NOT NULL DEFAULT '',
            allowed_languages VARCHAR(160) NOT NULL DEFAULT '',
            options_json TEXT NULL,
            show_on_site TINYINT(1) NOT NULL DEFAULT 1,
            show_on_app TINYINT(1) NOT NULL DEFAULT 1,
            depends_on_nationality VARCHAR(8) NOT NULL DEFAULT '',
            depends_on_visa_type_id BIGINT UNSIGNED NULL,
            sort_order SMALLINT NOT NULL DEFAULT 0,
            created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
            updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            UNIQUE KEY uq_pfd_key (field_key),
            KEY idx_pfd_active_order (is_active, sort_order)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci");
        $this->database->pdo()->exec("CREATE TABLE IF NOT EXISTS passenger_field_values (
            id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
            passenger_id BIGINT UNSIGNED NULL,
            booking_id BIGINT UNSIGNED NULL,
            customer_id BIGINT UNSIGNED NULL,
            field_key VARCHAR(64) NOT NULL,
            value_text TEXT NULL,
            created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
            updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            UNIQUE KEY uq_pfv_passenger_field (passenger_id, field_key),
            KEY idx_pfv_booking (booking_id),
            KEY idx_pfv_customer (customer_id)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci");
        $count = (int) $this->database->pdo()->query('SELECT COUNT(*) FROM passenger_field_definitions WHERE is_core = 1')->fetchColumn();
        if ($count === 0) {
            $this->database->pdo()->exec("INSERT IGNORE INTO passenger_field_definitions
                (field_key, name_ar, name_en, field_type, is_core, is_active, is_required, show_on_site, show_on_app, sort_order) VALUES
                ('full_name_ar','الاسم الكامل','Full name','text',1,1,1,1,1,1),
                ('gender','الجنس','Gender','select',1,1,1,1,1,2),
                ('nationality','الجنسية','Nationality','select',1,1,1,1,1,3),
                ('phone_country_code','رمز الدولة','Country code','text',1,1,1,1,1,4),
                ('phone','رقم الهاتف','Phone number','phone',1,1,1,1,1,5),
                ('birth_date','تاريخ الميلاد','Birth date','date',1,1,1,1,1,6),
                ('birth_place','مكان الميلاد','Birth place','text',1,1,1,1,1,7),
                ('passport_number','رقم الجواز','Passport number','passport_number',1,1,1,1,1,8),
                ('passport_issue_date','تاريخ إصدار الجواز','Passport issue date','date',1,1,1,1,1,9),
                ('passport_issue_place','مكان إصدار الجواز','Passport issue place','text',1,1,1,1,1,10),
                ('visa_type','نوع التأشيرة','Visa type','select',1,1,1,1,1,11),
                ('visa_number','رقم التأشيرة','Visa number','visa_number',1,1,0,1,1,12),
                ('passport_image','صورة الجواز','Passport image','image',1,1,0,1,1,13)");
        }
    }

    private function nullableInt(mixed $value): ?int
    {
        if ($value === null || $value === '') return null;
        return (int) $value;
    }

    private function nullableDecimal(mixed $value): ?float
    {
        if ($value === null || $value === '') return null;
        return is_numeric($value) ? (float) $value : null;
    }

    private function bool(mixed $value, int $default): int
    {
        if ($value === null || $value === '') return $default;
        return filter_var($value, FILTER_VALIDATE_BOOLEAN, FILTER_NULL_ON_FAILURE) === true ? 1 : 0;
    }

    private function assertManage(array $actor): void
    {
        if (!in_array('manage_passenger_fields', $actor['permissions'] ?? [], true)
            && !in_array('manage_settings', $actor['permissions'] ?? [], true)
            && !in_array('super_admin', $actor['roles'] ?? [], true)) {
            Response::error('لا تملك صلاحية إدارة حقول المسافرين.', 'FORBIDDEN', 403);
        }
    }
}
