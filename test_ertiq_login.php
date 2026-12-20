<?php
require_once __DIR__ . '/includes/ErtiqaSoftClient.php';
use App\Includes\ErtiqaSoftClient;

$username = "الغزالي";
$password = "f2abcccedce5b04c2e40df2024856de405ecf6b95507a5c3999629bf3c56df7deb7b11e75f3cdf04343ee1080d75acde2be38e7a55c1ed77d11dca67908f8371";
$deviceId = "de785654663bef53e927ca3daac17f21166f6309e12800bc8271d29a27c8e200";

$client = new ErtiqaSoftClient();
$result = $client->login($username, $password, $deviceId);

echo "Result: " . ($result['ok'] ? "OK" : "FAILED") . "\n";
echo "HTTP: " . $result['http'] . "\n";
echo "Message: " . $result['message'] . "\n";
echo "Type: " . ($result['type'] ?? 'NULL') . "\n";
echo "Raw Body: " . json_encode($result['raw'], JSON_UNESCAPED_UNICODE) . "\n";
