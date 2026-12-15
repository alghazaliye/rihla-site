<?php

declare(strict_types=1);

namespace App\Includes;

use App\Classes\Database;

final class PasswordPolicy
{
    /** @return array{code:string,label:string,min_length:int,description:string} */
    public static function settings(Database $database): array
    {
        $code = 'medium';
        $minLength = null;
        try {
            $row = $database->pdo()->query("SELECT password_policy, password_min_length FROM site_settings WHERE id = 1 LIMIT 1")->fetch();
            if (is_array($row)) {
                if (isset($row['password_policy']) && in_array($row['password_policy'], ['normal', 'medium', 'complex', 'numeric', 'optional'], true)) $code = (string) $row['password_policy'];
                if (isset($row['password_min_length']) && (int) $row['password_min_length'] > 0) $minLength = (int) $row['password_min_length'];
            }
        } catch (\Throwable) {
        }
        $definition = self::definition($code);
        if ($minLength !== null && $minLength !== $definition['min_length']) {
            $definition['min_length'] = $minLength;
            $definition['description'] = self::describe($code, $minLength);
        }
        return $definition;
    }

    /** @return array{code:string,label:string,min_length:int,description:string} */
    public static function definition(string $code): array
    {
        return match ($code) {
            'normal' => ['code' => 'normal', 'label' => 'عادية', 'min_length' => 8, 'description' => '8 أحرف على الأقل.'],
            'complex' => ['code' => 'complex', 'label' => 'معقدة', 'min_length' => 12, 'description' => '12 حرفًا على الأقل مع حرف كبير وصغير ورقم ورمز.'],
            'numeric' => ['code' => 'numeric', 'label' => 'أرقام فقط', 'min_length' => 0, 'description' => 'أرقام فقط بأي عدد من الخانات.'],
            'optional' => ['code' => 'optional', 'label' => 'اختياري — اختيار المستخدم', 'min_length' => 6, 'description' => 'اختر كلمة مرور من أي تركيبة من الحروف والأرقام والرموز بطول 6 خانات على الأقل.'],
            default => ['code' => 'medium', 'label' => 'متوسطة', 'min_length' => 10, 'description' => '10 أحرف على الأقل مع حروف وأرقام.'],
        };
    }

    public static function describe(string $code, int $minLength): string
    {
        return match ($code) {
            'normal' => $minLength . ' أحرف على الأقل.',
            'complex' => $minLength . ' حرفًا على الأقل مع حرف كبير وصغير ورقم ورمز.',
            'numeric' => $minLength > 0 ? 'أرقام فقط، بطول ' . $minLength . ' خانات على الأقل.' : 'أرقام فقط بأي عدد من الخانات.',
            'optional' => $minLength . ' خانة على الأقل، ويمكن للمستخدم اختيار الحروف أو الأرقام أو الرموز أو المزج بينها.',
            default => $minLength . ' أحرف على الأقل مع حروف وأرقام.',
        };
    }

    public static function validate(Database $database, string $password): void
    {
        $rule = self::settings($database);
        if ($rule['code'] === 'numeric') {
            if (preg_match('/^\d+$/', $password) !== 1 || ($rule['min_length'] > 0 && mb_strlen($password) < $rule['min_length'])) Response::error('كلمة المرور لا تطابق سياسة المنصة: ' . $rule['description'], 'PASSWORD_POLICY_ERROR', 422);
            return;
        }
        if ($rule['code'] === 'optional') {
            $minLength = $rule['min_length'] > 0 ? $rule['min_length'] : 1;
            $valid = mb_strlen($password) >= $minLength;
            if (!$valid) Response::error('كلمة المرور لا تطابق سياسة المنصة: ' . $rule['description'], 'PASSWORD_POLICY_ERROR', 422);
            return;
        }
        $valid = mb_strlen($password) >= $rule['min_length'];
        if ($rule['code'] === 'medium') $valid = $valid && preg_match('/[A-Za-z]/', $password) === 1 && preg_match('/\d/', $password) === 1;
        if ($rule['code'] === 'complex') $valid = $valid && preg_match('/[a-z]/', $password) === 1 && preg_match('/[A-Z]/', $password) === 1 && preg_match('/\d/', $password) === 1 && preg_match('/[^A-Za-z\d]/', $password) === 1;
        if (!$valid) Response::error('كلمة المرور لا تطابق سياسة المنصة: ' . $rule['description'], 'PASSWORD_POLICY_ERROR', 422);
    }
}
