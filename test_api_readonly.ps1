[CmdletBinding()]
param(
    [string]$BaseUrl = 'http://alghazali1:8081/rihla-site/api/v1/index.php',
    [int]$TimeoutSec = 5
)

$ErrorActionPreference = 'Stop'
$script:Session = New-Object Microsoft.PowerShell.Commands.WebRequestSession
$script:Results = New-Object System.Collections.Generic.List[object]

function Invoke-ApiGet {
    param([string]$Route, [string]$ExtraQuery = '')
    $url = $BaseUrl + '?route=' + [Uri]::EscapeDataString($Route)
    if ($ExtraQuery) { $url += '&' + $ExtraQuery }
    try {
        $response = Invoke-WebRequest -Uri $url -Method Get -WebSession $script:Session -TimeoutSec $TimeoutSec -UseBasicParsing -Headers @{ Accept = 'application/json' }
        $body = [string]$response.Content
        $json = $null
        try { $json = $body | ConvertFrom-Json -ErrorAction Stop } catch {}
        return [pscustomobject]@{ Status = [int]$response.StatusCode; Json = $json; Body = $body; Error = $null; Url = $url }
    }
    catch {
        $status = 0; $body = ''; $json = $null
        $httpResponse = $_.Exception.Response
        if ($null -ne $httpResponse) {
            try { $status = [int]$httpResponse.StatusCode } catch {}
            try {
                $stream = $httpResponse.GetResponseStream()
                if ($null -ne $stream) { $reader = New-Object System.IO.StreamReader($stream); $body = $reader.ReadToEnd(); $reader.Dispose() }
            } catch {}
            try { $json = $body | ConvertFrom-Json -ErrorAction Stop } catch {}
        }
        return [pscustomobject]@{ Status = $status; Json = $json; Body = $body; Error = $_.Exception.Message; Url = $url }
    }
}

function Test-Case {
    param([string]$Name, [string]$Route, [int]$ExpectedStatus, [string]$ExtraQuery = '', [bool]$ExpectSuccess = $false)
    $r = Invoke-ApiGet -Route $Route -ExtraQuery $ExtraQuery
    $ok = ($r.Status -eq $ExpectedStatus) -and ($null -ne $r.Json)
    if ($ok -and $ExpectSuccess) { $ok = ($r.Json.success -eq $true) }
    if ($ok -and -not $ExpectSuccess) { $ok = ($r.Json.success -eq $false) }
    $detail = if ($r.Status -eq 0) { $r.Error } elseif ($null -eq $r.Json) { 'الاستجابة ليست JSON صالحة' } else { [string]$r.Json.error_code }
    $script:Results.Add([pscustomobject]@{ Test = $Name; Expected = $ExpectedStatus; Actual = $r.Status; Result = $(if ($ok) { 'PASS' } else { 'FAIL' }); Detail = $detail; Url = $r.Url })
}

Write-Host "فحص قراءة فقط لنقطة API: $BaseUrl" -ForegroundColor Cyan
Write-Host 'لا يرسل هذا السكربت أي POST أو PUT أو DELETE ولا ينشئ حجوزات.'

# مسارات عامة، متوقع HTTP 200 وJSON success=true.
$publicRoutes = @(
    'health', 'countries', 'currencies', 'companies', 'routes',
    'contact-channels', 'site-settings', 'cms/pages', 'cms/menus',
    'cms/contact-branches', 'cms/settings', 'trip-display-public', 'payment-options'
)
foreach ($route in $publicRoutes) { Test-Case -Name "عام: $route" -Route $route -ExpectedStatus 200 -ExpectSuccess $true }

# أخطاء تحقق مقصودة عبر GET فقط.
Test-Case -Name 'cities بدون country_id' -Route 'cities' -ExpectedStatus 422
Test-Case -Name 'stations بدون city_id' -Route 'stations' -ExpectedStatus 422
Test-Case -Name 'بحث رحلة بمعرفات/تاريخ غير صالحة' -Route 'trips/search' -ExtraQuery 'origin_city_id=0&destination_city_id=0&date=bad' -ExpectedStatus 422

# مسارات محمية: نستخدم جلسة جديدة غير مسجلة الدخول.
Test-Case -Name 'auth/me دون تسجيل دخول' -Route 'auth/me' -ExpectedStatus 401
Test-Case -Name 'bookings دون تسجيل دخول' -Route 'bookings' -ExpectedStatus 401
Test-Case -Name 'notifications دون تسجيل دخول' -Route 'notifications' -ExpectedStatus 401
Test-Case -Name 'إدارة إعداد الموقع دون تسجيل دخول' -Route 'admin/site-settings' -ExpectedStatus 401

$script:Results | Format-Table -AutoSize
$passed = @($script:Results | Where-Object Result -eq 'PASS').Count
$failed = @($script:Results | Where-Object Result -eq 'FAIL').Count
Write-Host "النتيجة: $passed ناجح، $failed فشل من أصل $($script:Results.Count)." -ForegroundColor $(if ($failed -eq 0) { 'Green' } else { 'Yellow' })
if ($failed -gt 0) { exit 1 } else { exit 0 }
