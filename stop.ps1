# Stops process(es) listening on the web port (must match server.port in application.properties).
param(
    [switch]$Quiet
)

$ErrorActionPreference = 'Stop'
$port = 8081
$maxRounds = 10
$sleepMs = 400

for ($round = 0; $round -lt $maxRounds; $round++) {
    $conns = Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue
    if (-not $conns) {
        if (-not $Quiet -and $round -eq 0) {
            Write-Host "Nothing is listening on port $port."
        }
        exit 0
    }

    $pids = $conns | Select-Object -ExpandProperty OwningProcess -Unique
    foreach ($procId in $pids) {
        $p = Get-Process -Id $procId -ErrorAction SilentlyContinue
        $name = if ($p) { $p.ProcessName } else { '?' }
        Write-Host "Stopping PID $procId ($name) using port $port..."
        Stop-Process -Id $procId -Force -ErrorAction SilentlyContinue
    }
    Start-Sleep -Milliseconds $sleepMs
}

$still = Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue
if ($still) {
    Write-Error "Port $port is still in use after $maxRounds attempts. Close the other app or reboot."
    exit 1
}
if (-not $Quiet) {
    Write-Host 'Done.'
}
