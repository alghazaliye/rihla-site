<?php
declare(strict_types=1);

namespace App\Includes;

/**
 * يحسم نطاق الشركة الفعلي للمستخدم انطلاقاً من الجلسة والعلاقات في قاعدة البيانات.
 * لا يُعتمد أبداً على قيمة company_id قادمة من المتصفح.
 */
final class TenantScope
{
    /**
     * الشركة التي يقتصر عليها المستخدم، أو null عندما يكون غير مقيّد بشركة
     * (مدير النظام أو وكيل النظام الذي أضافه مدير النظام دون شركة).
     *
     * @param array<string, mixed> $actor
     */
    public static function companyIdFor(array $actor): ?int
    {
        if (in_array('super_admin', $actor['roles'] ?? [], true)) {
            return null;
        }

        if (!empty($actor['agent_id'])) {
            // الوكيل: الشركة تُشتق من سجل الوكيل (agent_company_id) أولاً ثم من الجلسة.
            $agentCompany = $actor['agent_company_id'] ?? ($actor['company_id'] ?? null);
            return $agentCompany === null ? null : (int) $agentCompany;
        }

        return isset($actor['company_id']) && $actor['company_id'] !== null ? (int) $actor['company_id'] : null;
    }

    /** @param array<string, mixed> $actor */
    public static function isAgent(array $actor): bool
    {
        return !empty($actor['agent_id']);
    }

    /** @param array<string, mixed> $actor */
    public static function isSuperAdmin(array $actor): bool
    {
        return in_array('super_admin', $actor['roles'] ?? [], true);
    }

    /** وكيل النظام: وكيل غير مرتبط بشركة وليس مدير نظام. @param array<string, mixed> $actor */
    public static function isSystemAgent(array $actor): bool
    {
        return self::isAgent($actor) && !self::isSuperAdmin($actor) && self::companyIdFor($actor) === null;
    }

    /**
     * يتحقق أن المستخدم يملك حق الوصول إلى بيانات الشركة المطلوبة.
     * يُستخدم قبل أي عملية على سجل ينتمي إلى شركة.
     *
     * @param array<string, mixed> $actor
     */
    public static function assertCompanyAccess(array $actor, ?int $companyId): void
    {
        $scope = self::companyIdFor($actor);
        if ($scope !== null && $companyId !== null && $scope !== $companyId) {
            Response::error('لا يمكن الوصول إلى بيانات شركة أخرى.', 'FORBIDDEN', 403);
        }
    }
}
