<?php
require_once __DIR__ . '/includes/ErtiqaSoftClient.php';
use App\Includes\ErtiqaSoftClient;

$username = "الغزالي";
$password = "f2abcccedce5b04c2e40df2024856de405ecf6b95507a5c3999629bf3c56df7deb7b11e75f3cdf04343ee1080d75acde2be38e7a55c1ed77d11dca67908f8371";
$deviceId = ""; // Try without DeviceID

$client = new ErtiqaSoftClient();
$result = $client->login($username, $password, $deviceId);

echo "--- LOGIN TEST ---\n";
echo "OK: " . ($result['ok'] ? "YES" : "NO") . "\n";
echo "HTTP: " . $result['http'] . "\n";
echo "Type: " . ($result['type'] ?? 'NULL') . "\n";
echo "Token: " . (isset($result['token']) && $result['token'] !== '' ? "PRESENT" : "MISSING") . "\n";
echo "Message: " . $result['message'] . "\n";
echo "Raw JSON: " . json_encode($result['raw'], JSON_UNESCAPED_UNICODE) . "\n";
echo "------------------\n";
