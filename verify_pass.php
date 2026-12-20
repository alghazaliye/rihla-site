<?php
require_once __DIR__ . '/includes/SecretVault.php';

use App\Includes\SecretVault;

// Mock the global config for SecretVault
$appConfig = require __DIR__ . '/config/config.php';
define('APP_ROOT', __DIR__);

$db_passwords = [
    'whatsapp' => 'v1:62HZgt7LSXV9K0QQKnIcl4WQJsTPF7rf57Id5SvcoGQLqmjritZpTBzKxLD+5ib5W8AhUlo/hw76RQQ06vFfqWGmeuwnCEmQPthDlqlSP8N1dz4ApAlGRpB8/4esUkXAOsAhfPSXuZvHrIE3JdtYamyQ+9hWoaCNiNwIMZOvApOvpjQJU9T7bxZ1ZjAenuk/V0y9/oQqZdENPr9R',
    'sms' => 'v1:x+PmqSwOOYQ2k33zryAwsC+0JTRQGSfH+8YQ4djni/Z2ZqLUnIQGaNpyWy7n6hzgAqxZuGgbJIsaZ1nXhH0i9fciTjgeBHKQfaXA+ds/xau6KlruO8JxA9Lrd+U8jGH0umDtMVhWyj3WFvwxg9BU0ph0lyk7lkNM7XQxU7L8YdlgWSHCI+Vjk5/6SURZU2tOIxoDcN6hlLox/pKS'
];

$expected_password = trim("f2abcccedce5b04c2e40df2024856de405ecf6b95507a5c3999629bf3c56df7deb7b11e75f3cdf04343ee1080d75acde2be38e7a55c1ed77d11dca67908f8371");

foreach ($db_passwords as $channel => $db_pass) {
    $decrypted = SecretVault::decrypt($db_pass);
    echo "Channel: $channel\n";
    echo "Decrypted: $decrypted\n";
    echo "Match: " . ($decrypted === $expected_password ? "YES" : "NO") . "\n";
    echo "-------------------\n";
}
