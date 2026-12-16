<?php
declare(strict_types=1);

namespace App\Includes;

use App\Classes\Database;
use PDO;

/**
 * نظام مركزي للأجهزة الموثوقة والسياسات، يعمل مع الموقع وتطبيق Android.
 * - معرّف الجهاز: قيمة عشوائية قوية يولّدها العميل ويخزّنها بشكل آمن (device_identifier).
 * - رمز الثقة: يُخزَّن مُجزَّأً (sha256) وقابل للتدوير والإلغاء عبر trust_token_hash.
 * - لا يُعتمد على IP/User-Agent وحدهما لإثبات الهوية.
 */
final class TrustedDeviceService
{
    public function __construct(private Database $database)
    {
    }

    /**
     * الإعدادات العامة للسياسة (بلا مصادقة) ليعرف التطبيق سلوك التوثيق.
     * مصدر الحقيقة لهذه الإعدادات هو جدول security_settings ويُدار عبر
     * مسار الإدارة الحالي admin/security/settings (Auth::updateSecuritySettings).
     */
    public function publicPolicy(): array
    {
        $row = $this->policyRow();
        return [
            'trusted_devices_enabled' => $row['trusted_devices_enabled'],
            'trust_days' => $row['trust_days'],
            'session_days' => $row['session_days'],
            'require_otp_new_device' => $row['require_otp_new_device'],
            'reverify_on_security_event' => $row['reverify_on_security_event'],
        ];
    }

    /** السياسة الكاملة للإدارة (تُقرأ فقط؛ التعديل عبر إعدادات الجلسات). */
    public function policy(array $actor): array
    {
        $this->assertManage($actor);
        return $this->policyRow();
    }

    /** أجهزة العميل الحالي. @return list<array<string, mixed>> */
    public function listForUser(array $actor): array
    {
        $userId = (int) ($actor['id'] ?? 0);
        if ($userId < 1) Response::error('جلسة غير صالحة.', 'UNAUTHORIZED', 401);
        $statement = $this->database->pdo()->prepare(self::DEVICE_SELECT . ' WHERE d.user_id = :user_id ORDER BY d.last_seen_at DESC');
        $statement->execute(['user_id' => $userId]);
        return array_map([$this, 'present'], $statement->fetchAll(PDO::FETCH_ASSOC));
    }

    /** أجهزة كل المستخدمين للإدارة مع بحث وتصفية. @return list<array<string, mixed>> */
    public function listAll(array $actor, array $filters = []): array
    {
        $this->assertManage($actor);
        $sql = self::DEVICE_SELECT . ' WHERE 1 = 1';
        $params = [];
        if (!empty($filters['user_id'])) { $sql .= ' AND d.user_id = :user_id'; $params['user_id'] = (int) $filters['user_id']; }
        if (!empty($filters['platform'])) { $sql .= ' AND d.platform = :platform'; $params['platform'] = (string) $filters['platform']; }
        if (isset($filters['trusted']) && $filters['trusted'] !== '') { $sql .= ' AND d.is_trusted = :trusted'; $params['trusted'] = (int) $filters['trusted']; }
        if (!empty($filters['search'])) {
            $sql .= ' AND (u.full_name LIKE :search OR u.email LIKE :search OR u.phone LIKE :search OR d.device_name LIKE :search)';
            $params['search'] = '%' . $filters['search'] . '%';
        }
        $sql .= ' ORDER BY d.last_seen_at DESC LIMIT 300';
        $statement = $this->database->pdo()->prepare($sql);
        $statement->execute($params);
        return array_map([$this, 'present'], $statement->fetchAll(PDO::FETCH_ASSOC));
    }

    /** حالة الجهاز الحالي للعميل (موثوق/جديد/منتهي). */
    public function statusForUser(array $actor, string $deviceIdentifier): array
    {
        $userId = (int) ($actor['id'] ?? 0);
        $row = $this->findDevice($userId, $deviceIdentifier);
        $policy = $this->policyRow();
        return [
            'device_identifier' => $deviceIdentifier,
            'known' => $row !== null,
            'trusted' => $row !== null && (int) $row['is_trusted'] === 1 && !$this->isExpired($row),
            'blocked' => $row !== null && (int) $row['blocked'] === 1,
            'trust_expires_at' => $row['trust_expires_at'] ?? null,
            'requires_otp' => $row === null
                ? (int) $policy['require_otp_new_device'] === 1
                : ((int) $row['is_trusted'] !== 1 || $this->isExpired($row)),
            'policy' => $this->publicPolicy(),
        ];
    }

    /** تسجيل/تحديث جهاز عند نشاط جديد دون تغيير حالة الثقة. */
    public function recordSeen(int $userId, string $deviceIdentifier, array $meta = []): void
    {
        if ($userId < 1 || $deviceIdentifier === '') return;
        $pdo = $this->database->pdo();
        $existing = $this->findDevice($userId, $deviceIdentifier);
        $payload = [
            'user_id' => $userId,
            'device_identifier' => mb_substr($deviceIdentifier, 0, 64),
            'device_name' => mb_substr((string) ($meta['device_name'] ?? ''), 0, 120),
            'device_type' => mb_substr((string) ($meta['device_type'] ?? ''), 0, 50),
            'platform' => mb_substr((string) ($meta['platform'] ?? 'web'), 0, 40),
            'operating_system' => mb_substr((string) ($meta['operating_system'] ?? ''), 0, 100),
            'browser' => mb_substr((string) ($meta['browser'] ?? ''), 0, 100),
            'last_user_agent' => mb_substr((string) ($_SERVER['HTTP_USER_AGENT'] ?? ''), 0, 500),
            'last_ip_address' => (string) ($_SERVER['REMOTE_ADDR'] ?? ''),
        ];
        if ($existing === null) {
            $pdo->prepare(
                'INSERT INTO user_devices (user_id, device_identifier, device_name, device_type, platform, operating_system, browser, last_user_agent, last_ip_address, last_seen_at)
                 VALUES (:user_id, :device_identifier, :device_name, :device_type, :platform, :operating_system, :browser, :last_user_agent, :last_ip_address, NOW())'
            )->execute($payload);
        } else {
            $pdo->prepare(
                'UPDATE user_devices SET device_name = :device_name, device_type = :device_type, platform = :platform,
                 operating_system = :operating_system, browser = :browser, last_user_agent = :last_user_agent,
                 last_ip_address = :last_ip_address, last_seen_at = NOW() WHERE user_id = :user_id AND device_identifier = :device_identifier'
            )->execute($payload);
        }
    }

    /** توثيق جهاز (يُستدعى بعد نجاح OTP). يعيد رمز ثقة جديد قابل للتدوير. */
    public function trustDevice(array $actor, string $deviceIdentifier, array $meta = []): array
    {
        $userId = (int) ($actor['id'] ?? 0);
        if ($userId < 1 || $deviceIdentifier === '') Response::error('بيانات الجهاز غير صالحة.', 'VALIDATION_ERROR', 422);
        $this->recordSeen($userId, $deviceIdentifier, $meta);
        $policy = $this->policyRow();
        $token = bin2hex(random_bytes(32));
        $expires = (int) $policy['trust_days'] > 0 ? date('Y-m-d H:i:s', time() + ((int) $policy['trust_days'] * 86400)) : null;
        $this->database->pdo()->prepare(
            'UPDATE user_devices SET is_trusted = 1, trusted_at = NOW(), trust_token_hash = :hash, trust_expires_at = :expires,
             unlimited_trust = 0, last_otp_verified_at = NOW(), blocked = 0, revoked_at = NULL
             WHERE user_id = :user_id AND device_identifier = :device_identifier'
        )->execute(['hash' => hash('sha256', $token), 'expires' => $expires, 'user_id' => $userId, 'device_identifier' => mb_substr($deviceIdentifier, 0, 64)]);
        (new AuditLogger($this->database))->log($userId, null, 'device_trusted', 'user_device', null, null, ['platform' => $meta['platform'] ?? 'web']);
        return [
            'device_identifier' => $deviceIdentifier,
            'trust_token' => $token,
            'trust_expires_at' => $expires,
        ];
    }

    /** التحقق من رمز ثقة لجهاز (للتحقق عند العودة دون OTP). */
    public function verifyTrust(int $userId, string $deviceIdentifier, string $trustToken): bool
    {
        $row = $this->findDevice($userId, $deviceIdentifier);
        if ($row === null || (int) $row['is_trusted'] !== 1 || (int) $row['blocked'] === 1 || $this->isExpired($row)) return false;
        $stored = (string) ($row['trust_token_hash'] ?? '');
        if ($stored === '') return false;
        return hash_equals($stored, hash('sha256', $trustToken));
    }

    public function untrust(array $actor, string $deviceIdentifier): void
    {
        $userId = (int) ($actor['id'] ?? 0);
        $this->database->pdo()->prepare(
            'UPDATE user_devices SET is_trusted = 0, trust_token_hash = NULL, trust_expires_at = NULL, revoked_at = NOW()
             WHERE user_id = :user_id AND device_identifier = :device_identifier'
        )->execute(['user_id' => $userId, 'device_identifier' => mb_substr($deviceIdentifier, 0, 64)]);
        (new AuditLogger($this->database))->log($userId, null, 'device_untrusted', 'user_device', null);
    }

    /** إلغاء ثقة كل أجهزة المستخدم (يُستدعى عند تغيير كلمة المرور/الأحداث الأمنية). */
    public function revokeTrustForUser(int $userId): int
    {
        $statement = $this->database->pdo()->prepare(
            'UPDATE user_devices SET is_trusted = 0, trust_token_hash = NULL, trust_expires_at = NULL, revoked_at = NOW() WHERE user_id = :user_id AND is_trusted = 1'
        );
        $statement->execute(['user_id' => $userId]);
        return $statement->rowCount();
    }

    /** إدارة: إلغاء توثيق جهاز عميل محدد. */
    public function adminUntrust(array $actor, int $userId, string $deviceIdentifier): void
    {
        $this->assertManage($actor);
        $this->database->pdo()->prepare(
            'UPDATE user_devices SET is_trusted = 0, trust_token_hash = NULL, trust_expires_at = NULL, revoked_at = NOW()
             WHERE user_id = :user_id AND device_identifier = :device_identifier'
        )->execute(['user_id' => $userId, 'device_identifier' => mb_substr($deviceIdentifier, 0, 64)]);
        (new AuditLogger($this->database))->log((int) $actor['id'], null, 'admin_device_untrusted', 'user_device', $userId, null, ['device' => mb_substr($deviceIdentifier, 0, 8) . '…']);
    }

    private const DEVICE_SELECT = 'SELECT d.id, d.user_id, u.full_name AS user_name, u.email AS user_email, u.phone AS user_phone,
        d.device_identifier, d.device_name, d.device_type, d.platform, d.operating_system, d.browser, d.last_ip_address,
        d.is_trusted, d.trusted_at, d.trust_expires_at, d.unlimited_trust, d.blocked, d.last_otp_verified_at, d.last_seen_at, d.created_at
        FROM user_devices d JOIN users u ON u.id = d.user_id';

    /** @return array<string, mixed>|null */
    private function findDevice(int $userId, string $deviceIdentifier): ?array
    {
        if ($userId < 1 || $deviceIdentifier === '') return null;
        $statement = $this->database->pdo()->prepare('SELECT * FROM user_devices WHERE user_id = :user_id AND device_identifier = :device LIMIT 1');
        $statement->execute(['user_id' => $userId, 'device' => mb_substr($deviceIdentifier, 0, 64)]);
        return $statement->fetch(PDO::FETCH_ASSOC) ?: null;
    }

    private function isExpired(array $row): bool
    {
        if ((int) ($row['unlimited_trust'] ?? 0) === 1) return false;
        $expires = $row['trust_expires_at'] ?? null;
        if ($expires === null || $expires === '') return false;
        return strtotime((string) $expires) < time();
    }

    /** @return array<string, mixed> */
    private function present(array $row): array
    {
        $row['id'] = (int) $row['id'];
        $row['user_id'] = (int) $row['user_id'];
        $row['is_trusted'] = (int) $row['is_trusted'];
        $row['blocked'] = (int) $row['blocked'];
        $row['expired'] = $this->isExpired($row);
        unset($row['trust_token_hash']);
        return $row;
    }

    /** @return array<string, mixed> */
    private function policyRow(): array
    {
        $row = $this->database->pdo()->query(
            'SELECT allow_multiple_sessions, allow_multiple_devices, max_sessions_per_user, max_devices_per_user, idle_timeout_minutes,
                    trusted_devices_enabled, trust_days, session_days, require_otp_new_device, reverify_on_security_event, untrust_policy
             FROM security_settings WHERE id = 1'
        )->fetch(PDO::FETCH_ASSOC) ?: [];
        return [
            'allow_multiple_sessions' => (int) ($row['allow_multiple_sessions'] ?? 1),
            'allow_multiple_devices' => (int) ($row['allow_multiple_devices'] ?? 1),
            'max_sessions_per_user' => (int) ($row['max_sessions_per_user'] ?? 5),
            'max_devices_per_user' => (int) ($row['max_devices_per_user'] ?? 5),
            'idle_timeout_minutes' => (int) ($row['idle_timeout_minutes'] ?? 30),
            'trusted_devices_enabled' => (int) ($row['trusted_devices_enabled'] ?? 1),
            'trust_days' => (int) ($row['trust_days'] ?? 30),
            'session_days' => (int) ($row['session_days'] ?? 30),
            'require_otp_new_device' => (int) ($row['require_otp_new_device'] ?? 1),
            'reverify_on_security_event' => (int) ($row['reverify_on_security_event'] ?? 1),
            'untrust_policy' => (string) ($row['untrust_policy'] ?? 'on_password_change'),
        ];
    }

    private function bool(mixed $value, int $default): int
    {
        if ($value === null || $value === '') return $default;
        return filter_var($value, FILTER_VALIDATE_BOOLEAN, FILTER_NULL_ON_FAILURE) === true ? 1 : 0;
    }

    private function assertManage(array $actor): void
    {
        if (!in_array('manage_trusted_devices', $actor['permissions'] ?? [], true)
            && !in_array('manage_users', $actor['permissions'] ?? [], true)
            && !in_array('manage_settings', $actor['permissions'] ?? [], true)
            && !in_array('super_admin', $actor['roles'] ?? [], true)) {
            Response::error('لا تملك صلاحية إدارة الأجهزة الموثوقة.', 'FORBIDDEN', 403);
        }
    }
}
