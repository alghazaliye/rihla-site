<?php

declare(strict_types=1);

namespace App\Includes;

use App\Classes\Database;

/**
 * إعدادات نظام المحتوى (CMS).
 *
 * تنبيه أمني صريح: هذه الخدمة مخصّصة لإعدادات العرض والنصوص فقط.
 * لا يجوز تخزين مفاتيح API الحقيقية أو الأسرار (config secrets/APP_KEY) هنا؛
 * تلك القيم تبقى حصراً في ملف config/config.php وتُدار من مالك النظام،
 * ولا يصل إليها محرر المحتوى في لوحة التحكم إطلاقاً.
 */
final class CmsSettingsService
{
    /** المفاتيح المسموح إدارتها عبر لوحة التحكم مع القيم الافتراضية. */
    private const WHITELIST = [
        'disabled_page_behavior' => '404',
        'seo_default_title' => '',
        'seo_default_description' => '',
        'seo_default_keywords' => '',
        'api_base_url' => '',
        'api_docs_intro' => '',
        'contact_map_embed' => '',
        'footer_note' => '',
    ];

    public function __construct(private Database $database)
    {
    }

    private function assertCanManage(array $actor): void
    {
        $permissions = $actor['permissions'] ?? [];
        if (!in_array('super_admin', $actor['roles'] ?? [], true)
            && !in_array('manage_settings', $permissions, true)
            && !in_array('cms.settings.manage', $permissions, true)) {
            Response::error('لا تملك صلاحية إدارة إعدادات المحتوى.', 'FORBIDDEN', 403);
        }
    }

    /** @return array<string, string|null> */
    public function all(): array
    {
        $settings = self::WHITELIST;
        try {
            $rows = $this->database->pdo()->query("SELECT setting_key, setting_value FROM cms_settings")->fetchAll();
            foreach ($rows as $row) {
                $key = (string) $row['setting_key'];
                if (array_key_exists($key, $settings)) {
                    $settings[$key] = $row['setting_value'];
                }
            }
        } catch (\Throwable) {
        }
        return $settings;
    }

    public function get(string $key, ?string $default = null): ?string
    {
        if (!array_key_exists($key, self::WHITELIST)) {
            return $default;
        }
        try {
            $stmt = $this->database->pdo()->prepare("SELECT setting_value FROM cms_settings WHERE setting_key = :key");
            $stmt->execute(['key' => $key]);
            $value = $stmt->fetchColumn();
            return $value === false ? ($default ?? self::WHITELIST[$key]) : (string) $value;
        } catch (\Throwable) {
            return $default ?? self::WHITELIST[$key];
        }
    }

    /** @param array<string, mixed> $actor @param array<string, mixed> $input @return array<string, string|null> */
    public function update(array $actor, array $input): array
    {
        $this->assertCanManage($actor);
        $statement = $this->database->pdo()->prepare(
            "INSERT INTO cms_settings (setting_key, setting_value, updated_by) VALUES (:key, :value, :updated_by)
             ON DUPLICATE KEY UPDATE setting_value = VALUES(setting_value), updated_by = VALUES(updated_by)"
        );
        foreach (self::WHITELIST as $key => $default) {
            if (!array_key_exists($key, $input)) {
                continue;
            }
            $value = $this->validated($key, $input[$key]);
            $statement->execute([
                'key' => $key,
                'value' => $value,
                'updated_by' => (int) ($actor['id'] ?? 0) ?: null,
            ]);
        }
        try {
            (new AuditLogger($this->database))->log((int) ($actor['id'] ?? 0) ?: null, null, 'cms_settings_updated', 'cms_settings', null, null, ['keys' => array_keys(array_intersect_key($input, self::WHITELIST))]);
        } catch (\Throwable) {
        }
        return $this->all();
    }

    private function validated(string $key, mixed $value): ?string
    {
        if ($key === 'disabled_page_behavior') {
            $value = (string) $value;
            if (!in_array($value, ['404', 'redirect_home', 'message'], true)) {
                Response::error('سلوك الصفحة المعطلة غير صالح.', 'VALIDATION_ERROR', 422);
            }
            return $value;
        }
        if ($key === 'contact_map_embed') {
            return Security::sanitizeHtml((string) $value);
        }
        $value = trim((string) $value);
        return $value === '' ? null : mb_substr($value, 0, 2000);
    }
}
