<?php

declare(strict_types=1);

// نقطة عرض صفحات المحتوى الديناميكية المُدارة من لوحة التحكم (Full CMS).
// الاستخدام: /page.php?slug=some-page
$_GET['page'] = 'cms';
$_GET['cms_slug'] = (string) ($_GET['slug'] ?? '');
require __DIR__ . '/customer.php';
