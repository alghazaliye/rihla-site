<?php
declare(strict_types=1);

namespace App\Includes;

use App\Classes\Database;
use DateTimeImmutable;
use DateTimeZone;

/**
 * المنطقة الزمنية للعميل. تُخزَّن الأوقات في قاعدة البيانات بتوقيت UTC موحّد،
 * ويُعرض للمستخدم وفق منطقته. وقت المغادرة/الوصول يُعرض بمنطقة محطة الانطلاق/الوصول
 * عند توفرها ولا يُحوّل بطريقة تغيّر التوقيت التشغيلي للرحلة.
 */
final class TimezoneService
{
    public const DEFAULT_TIMEZONE = 'Asia/Riyadh';

    public function __construct(private Database $database)
    {
    }

    /** @return list<array{id:string,name:string,offset_now:string}> */
    public function list(): array
    {
        $now = new DateTimeImmutable('now', new DateTimeZone('UTC'));
        $zones = [];
        foreach (DateTimeZone::listIdentifiers() as $identifier) {
            $zones[] = [
                'id' => $identifier,
                'name' => str_replace('_', ' ', $identifier),
                'offset_now' => $now->setTimezone(new DateTimeZone($identifier))->format('P'),
            ];
        }
        return $zones;
    }

    /** منطقة المستخدم الحالية. */
    public function get(array $actor): array
    {
        $userId = (int) ($actor['id'] ?? 0);
        if ($userId < 1) Response::error('يجب تسجيل الدخول.', 'UNAUTHORIZED', 401);
        $statement = $this->database->pdo()->prepare('SELECT timezone FROM users WHERE id = :id');
        $statement->execute(['id' => $userId]);
        $timezone = (string) ($statement->fetchColumn() ?: '');
        return [
            'timezone' => $timezone !== '' ? $timezone : self::DEFAULT_TIMEZONE,
            'source' => 'account',
            'utc_now' => (new DateTimeImmutable('now', new DateTimeZone('UTC')))->format('c'),
        ];
    }

    /** حفظ/تعديل منطقة العميل. */
    public function update(array $actor, array $input): array
    {
        $userId = (int) ($actor['id'] ?? 0);
        if ($userId < 1) Response::error('يجب تسجيل الدخول.', 'UNAUTHORIZED', 401);
        $timezone = trim((string) ($input['timezone'] ?? ''));
        if (!$this->isValid($timezone)) {
            Response::error('المنطقة الزمنية غير صالحة.', 'VALIDATION_ERROR', 422, ['timezone' => $timezone]);
        }
        $this->database->pdo()->prepare('UPDATE users SET timezone = :timezone WHERE id = :id')
            ->execute(['timezone' => $timezone, 'id' => $userId]);
        (new AuditLogger($this->database))->log($userId, null, 'timezone_updated', 'user', $userId, null, ['timezone' => $timezone]);
        return $this->get($actor);
    }

    public function isValid(string $timezone): bool
    {
        if ($timezone === '') return false;
        try {
            new DateTimeZone($timezone);
            return true;
        } catch (\Throwable) {
            return false;
        }
    }

    /** منطقة المستخدمين إن وُجدت، وإلا الافتراضية. */
    public function timezoneForUser(int $userId): string
    {
        if ($userId < 1) return self::DEFAULT_TIMEZONE;
        $statement = $this->database->pdo()->prepare('SELECT timezone FROM users WHERE id = :id');
        $statement->execute(['id' => $userId]);
        $timezone = (string) ($statement->fetchColumn() ?: '');
        return $this->isValid($timezone) ? $timezone : self::DEFAULT_TIMEZONE;
    }

    /**
     * عرض وقت UTC مخزّن بمنطقة معيّنة.
     * @return array{utc:string,local:string,timezone:string}
     */
    public function format(string $utcDateTime, string $timezone): array
    {
        $timezone = $this->isValid($timezone) ? $timezone : self::DEFAULT_TIMEZONE;
        try {
            $date = new DateTimeImmutable($utcDateTime, new DateTimeZone('UTC'));
        } catch (\Throwable) {
            return ['utc' => $utcDateTime, 'local' => $utcDateTime, 'timezone' => $timezone];
        }
        return [
            'utc' => $date->format('c'),
            'local' => $date->setTimezone(new DateTimeZone($timezone))->format('c'),
            'timezone' => $timezone,
        ];
    }
}
