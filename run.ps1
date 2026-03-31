# Starts Spring Boot. Password: env SPRING_DATASOURCE_PASSWORD, or db-password.txt (recommended), or application-local.properties
# Frees port 8081 first (same as .\stop.ps1) so a previous run does not block startup.
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot

& "$PSScriptRoot\stop.ps1" -Quiet
# Let Windows release the port before Maven starts Tomcat (avoids "Port 8081 was already in use")
Start-Sleep -Milliseconds 1200

$localProps = Join-Path $PSScriptRoot 'application-local.properties'
$example = Join-Path $PSScriptRoot 'application-local.properties.example'
$dbPw = Join-Path $PSScriptRoot 'db-password.txt'
$dbExample = Join-Path $PSScriptRoot 'db-password.example.txt'

# Absolute path so Spring finds the file even if the JVM working directory is not the project root
$env:MALARAYAT_DB_PASSWORD_FILE = $dbPw

# Prevent stale shell overrides from breaking SQL login.
if ($env:SPRING_DATASOURCE_PASSWORD) {
    Write-Host 'Ignoring inherited SPRING_DATASOURCE_PASSWORD; using db-password.txt/app properties.' -ForegroundColor Yellow
    Remove-Item Env:SPRING_DATASOURCE_PASSWORD -ErrorAction SilentlyContinue
}

$webPort = 8081
Write-Host ''
Write-Host "  This app listens on port $webPort only (Spring default 8080 is NOT used)." -ForegroundColor Cyan
Write-Host "  When the log shows 'Web server is READY', open (same PC only):" -ForegroundColor Cyan
Write-Host "    http://127.0.0.1:$webPort/health  try this if 'localhost' is refused" -ForegroundColor Gray
Write-Host "    http://localhost:$webPort/health" -ForegroundColor Gray
Write-Host "    http://localhost:$webPort/" -ForegroundColor Gray
Write-Host ''

function Test-DbPasswordFileOk {
    if (-not (Test-Path $dbPw)) { return $false }
    $line = (Get-Content $dbPw -TotalCount 1 -ErrorAction SilentlyContinue)
    if ($null -eq $line) { return $false }
    $t = $line.Trim()
    if ($t.Length -eq 0) { return $false }
    if ($t -eq 'REPLACE_THIS_WITH_YOUR_SSMS_SA_PASSWORD') { return $false }
    return $true
}

if (Test-DbPasswordFileOk) {
    Write-Host 'Using db-password.txt (first line = SQL sa password).'
    $importList = @()
    if (Test-Path $localProps) {
        $importList += [Uri]::new((Resolve-Path $localProps).Path).AbsoluteUri
    }
    if ($importList.Count -gt 0) {
        $env:SPRING_CONFIG_IMPORT = ($importList | ForEach-Object { "optional:$_" }) -join ','
    }
    try {
        & .\mvnw.cmd 'spring-boot:run' @args
        exit $LASTEXITCODE
    } finally {
        Remove-Item Env:SPRING_CONFIG_IMPORT -ErrorAction SilentlyContinue
    }
}

if (-not (Test-Path $localProps)) {
    if (-not (Test-Path $example)) {
        Write-Error 'Missing application-local.properties.example'
        exit 1
    }
    Copy-Item $example $localProps -Force
    if (-not (Test-Path $dbExample)) {
        Write-Error 'Missing db-password.example.txt'
        exit 1
    }
    Write-Host ''
    Write-Host '=== Set your SQL sa password (pick one) ===' -ForegroundColor Cyan
    Write-Host 'A) Easiest: copy db-password.example.txt to db-password.txt, edit — ONE line only, your SSMS sa password, save UTF-8.'
    Write-Host 'B) Or edit application-local.properties: spring.datasource.password=... ($ in password -> use $$)'
    Write-Host 'Then run:  .\run.ps1' -ForegroundColor Cyan
    Write-Host ''
    notepad $localProps
    exit 1
}

$raw = Get-Content $localProps -Raw
if ($raw -match 'YOUR_PASSWORD_HERE' -or $raw -notmatch 'spring\.datasource\.password\s*=\s*[^\s#]+') {
    Write-Host 'Set password in application-local.properties OR create db-password.txt (see db-password.example.txt).' -ForegroundColor Yellow
    notepad $localProps
    exit 1
}

$absUri = [Uri]::new((Resolve-Path $localProps).Path).AbsoluteUri
$env:SPRING_CONFIG_IMPORT = "optional:$absUri"

try {
    & .\mvnw.cmd 'spring-boot:run' @args
    exit $LASTEXITCODE
} finally {
    Remove-Item Env:SPRING_CONFIG_IMPORT -ErrorAction SilentlyContinue
}
