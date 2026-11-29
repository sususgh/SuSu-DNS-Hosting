#requires -Version 5.1
$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
Set-Location $Root
if (-not (Get-Command docker -ErrorAction SilentlyContinue)) { throw "Docker CLI not found. Run scripts/prepare-windows.ps1 first." }
docker compose version
docker info | Out-Null
if ($LASTEXITCODE -ne 0) { throw "Docker Engine is not running. Start Docker Desktop and retry." }
if (-not (Test-Path ".env")) {
  Copy-Item ".env.example" ".env"
  $lines = Get-Content ".env"
  $secrets = @{POSTGRES_PASSWORD=([guid]::NewGuid().ToString("N")+[guid]::NewGuid().ToString("N"));PDNS_API_KEY=([guid]::NewGuid().ToString("N")+[guid]::NewGuid().ToString("N"));ADMIN_API_TOKEN=([guid]::NewGuid().ToString("N")+[guid]::NewGuid().ToString("N"))}
  foreach ($key in $secrets.Keys) { $lines = $lines -replace "^$key=.*$", "$key=$($secrets[$key])" }
  Set-Content -Path ".env" -Value $lines -Encoding ascii
  Write-Host "Generated private .env secrets." -ForegroundColor Yellow
}
docker compose config | Out-Null
docker compose up -d --build
if ($LASTEXITCODE -ne 0) { throw "Docker Compose deployment failed." }
Write-Host "Dashboard: http://127.0.0.1:8080" -ForegroundColor Green
