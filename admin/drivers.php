<?php
declare(strict_types=1);

require __DIR__ . '/_layout.php';
$context = requireAdminPage('drivers');
renderAdminPage($context);
