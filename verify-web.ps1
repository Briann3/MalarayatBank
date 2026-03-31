# Quick check: is anything listening on the app port, and does /health respond?
param(
    [int]$Port = 8081
)
$ErrorActionPreference = 'Continue'
Write-Host "Checking TCP port $Port ..."
$t = Test-NetConnection -ComputerName 127.0.0.1 -Port $Port -WarningAction SilentlyContinue
if (-not $t.TcpTestSucceeded) {
    Write-Host "FAIL: Nothing is listening on $Port. The app is not running or did not finish starting." -ForegroundColor Red
    Write-Host "      Run .\run.ps1 and wait until you see the 'Web server is READY' banner in the log." -ForegroundColor Yellow
    exit 1
}
Write-Host "OK: Port $Port is open." -ForegroundColor Green
try {
    $r = Invoke-WebRequest -Uri "http://127.0.0.1:$Port/health" -UseBasicParsing -TimeoutSec 5
    Write-Host "OK: GET /health -> $($r.StatusCode) $($r.Content)" -ForegroundColor Green
} catch {
    Write-Host "WARN: Port open but /health failed: $($_.Exception.Message)" -ForegroundColor Yellow
    exit 2
}
