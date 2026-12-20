<?php
require_once __DIR__ . '/includes/SecretVault.php';
use App\Includes\SecretVault;
$appConfig = require __DIR__ . '/config/config.php';
define('APP_ROOT', __DIR__);

$pdo = new PDO("mysql:host=127.0.0.1;port=3307;dbname=rihla", "root", "738155");
$stmt = $pdo->prepare("SELECT ertiqasoft_password FROM otp_providers WHERE id = 8");
$stmt->execute();
$db_pass = $stmt->fetchColumn();

$decrypted = SecretVault::decrypt($db_pass);
echo "Decrypted Len: " . strlen($decrypted) . "\n";
echo "Decrypted Hex: " . bin2hex($decrypted) . "\n";
echo "Expected Hex:  " . bin2hex(trim("f2abcccedce5b04c2e40df2024856de405ecf6b95507a5c3999629bf3c56df7deb7b11e75f3cdf04343ee1080d75acde2be38e7a55c1ed77d11dca67908f8371")) . "\n";
