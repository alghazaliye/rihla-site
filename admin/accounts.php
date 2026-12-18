<?php
declare(strict_types=1);

require __DIR__ . '/_layout.php';
$context = requireAdminPage('accounts');
$section = (string) ($_GET['section'] ?? '');
if (in_array($section, ['sessions', 'users'], true)) {
    $user = $context['user'];
    $roles = $user['roles'] ?? [];
    $permissions = $user['permissions'] ?? [];
    if (!in_array('super_admin', $roles, true) && !in_array('manage_users', $permissions, true)) {
        adminForbidden($user, $section === 'sessions' ? 'الجلسات والنشاط الأمني' : 'إعدادات المستخدمين');
    }
}
renderAdminPage($context);
