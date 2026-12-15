<?php
declare(strict_types=1);

// Compatibility route: security management now lives under system setup.
header('Location: system_setup.php?section=sessions', true, 302);
exit;
