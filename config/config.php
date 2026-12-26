<?php
declare(strict_types=1);
return array (
  'app_name' => 'Rihla Local Test',
  'app_url' => 'http://localhost:8000',
  'environment' => 'local',
  'timezone' => 'Asia/Aden',
  'session_name' => 'rihla_test_session',
  'security' => 
  array (
    'encryption_key' => 'rmRGK7i5INUq7r1jpN0ImVzGP5BIVPMp/NdN0pS57ws=',
  ),
  'otp_encryption_key' => 'f535e9320d66040f880d2b011aa737114f1a84dae83bb1e114575ed8be816840',
  'booking_hold_minutes' => 30,
  'database' => 
  array (
    'host' => '127.0.0.1',
    'port' => 3306,
    'name' => 'rihla',
    'username' => 'rihla_app',
    'password' => 'RihlaLocal-2026-Testing',
    'charset' => 'utf8mb4',
  ),
);
