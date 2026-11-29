#requires -Version 5.1
$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
Set-Location $Root
if (-not (Get-Command docker -ErrorAction SilentlyContinue)) { throw "Docker CLI not found. Run scripts/prepare-windows.ps1 first." }
docker compose version
if ($LASTEXITCODE -ne 0) { throw "Docker Compose plugin is unavailable." }
docker info *> $null
if ($LASTEXITCODE -ne 0) { throw "Docker Engine is not running. Start Docker Desktop and retry." }

if (-not (Test-Path ".env")) { Copy-Item ".env.example" ".env" }
$lines = Get-Content ".env"
foreach ($key in @("POSTGRES_PASSWORD", "PDNS_API_KEY", "ADMIN_API_TOKEN")) {
  $pattern = "^" + [regex]::Escape($key) + "=REPLACE_WITH_RANDOM_SECRET$"
  if (($lines -join "`n") -match $pattern) {
    $secret = [guid]::NewGuid().ToString("N") + [guid]::NewGuid().ToString("N")
    $lines = $lines | ForEach-Object { if ($_ -match $pattern) { "$key=$secret" } else { $_ } }
  }
}
if (($lines -join "`n") -match "REPLACE_WITH_RANDOM_SECRET") { throw "Incomplete .env secret values. Back up .env and replace the remaining placeholders." }
Set-Content -Path ".env" -Value $lines -Encoding ascii

docker compose config --quiet
if ($LASTEXITCODE -ne 0) { throw "Docker Compose configuration is invalid." }

function Invoke-ComposeWithRetry {
  param([string[]]$Arguments, [string]$Label)
  for ($Attempt = 1; $Attempt -le 4; $Attempt++) {
    Write-Host "[$Label] attempt $Attempt/4" -ForegroundColor Cyan
    & docker compose @Arguments
    $Code = $LASTEXITCODE
    if ($Code -eq 0) { return }
    if ($Attempt -lt 4) {
      $Delay = $Attempt * 8
      Write-Warning "[$Label] failed with exit code $Code; retrying in $Delay seconds. Downloaded layers/cache will be reused."
      Start-Sleep -Seconds $Delay
    }
  }
  throw "[$Label] failed after 4 attempts."
}

Write-Host "[1/4] Pull PostgreSQL and PowerDNS images"
Invoke-ComposeWithRetry -Arguments @("pull", "db", "pdns") -Label "image pull"
Write-Host "[2/4] Build API image; pip download retries are enabled"
Invoke-ComposeWithRetry -Arguments @("build", "--pull", "api") -Label "API image build"
Write-Host "[3/4] Start services"
& docker compose up -d --no-build
if ($LASTEXITCODE -ne 0) { throw "Docker Compose could not start the services. Check port 53 conflicts and Docker logs." }

$Port = 8080
$PortLine = Get-Content ".env" | Where-Object { $_ -match "^API_PORT=" } | Select-Object -Last 1
if ($PortLine -match "^API_PORT=(\d+)$") { $Port = [int]$Matches[1] }
Write-Host "[4/4] Wait for API health check"
$Healthy = $false
for ($Attempt = 1; $Attempt -le 45; $Attempt++) {
  try {
    $Health = Invoke-RestMethod -Uri "http://127.0.0.1:$Port/api/health" -TimeoutSec 4
    if ($Health.status -eq "ok") { $Healthy = $true; break }
  } catch {}
  Start-Sleep -Seconds 2
}
if (-not $Healthy) {
  Write-Host "[错误] 90 秒内未通过 API 健康检查。" -ForegroundColor Red
  & docker compose ps
  & docker compose logs --tail 100 db pdns api
  throw "服务未就绪。请根据上方日志修复后，重新执行 .\scripts\install.ps1。不会清除数据库卷。"
}
Write-Host "[成功] SuSu DNS API health check passed." -ForegroundColor Green
Write-Host "Dashboard: http://127.0.0.1:$Port"
