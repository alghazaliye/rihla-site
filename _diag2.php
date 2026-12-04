<?php
$c = require __DIR__ . '/config/config.php';
$d = $c['database'];
mysqli_report(MYSQLI_REPORT_OFF);
$m = mysqli_init();
mysqli_options($m, MYSQLI_OPT_CONNECT_TIMEOUT, 5);
$t0 = microtime(true);
$ok = @mysqli_real_connect($m, $d['host'], $d['username'], $d['password'], $d['name'], (int) $d['port']);
if ($ok) {
    echo 'MYSQLI_OK ver=' . mysqli_get_server_info($m) . ' in ' . round((microtime(true) - $t0) * 1000) . "ms\n";
    $r = @mysqli_query($m, 'SELECT COUNT(*) AS c FROM information_schema.tables WHERE table_schema=\'rihla\'');
    if ($r) { $row = mysqli_fetch_assoc($r); echo 'TABLES_OK ' . $row['c'] . "\n"; }
} else {
    echo 'MYSQLI_ERR ' . mysqli_connect_error() . "\n";
}
