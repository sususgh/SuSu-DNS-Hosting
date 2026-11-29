$ErrorActionPreference = "Stop"
Set-Location (Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path))
if (-not (Test-Path ".env")) { throw ".env missing" }
Get-Content ".env" | ForEach-Object { if ($_ -match '^([^#=]+)=(.*)$') { [Environment]::SetEnvironmentVariable($matches[1],$matches[2],"Process") } }
New-Item -ItemType Directory -Force -Path "backups" | Out-Null
$stamp=(Get-Date).ToUniversalTime().ToString("yyyyMMddTHHmmssZ")
docker compose exec -T db pg_dump -U $env:POSTGRES_USER $env:POSTGRES_DB | Set-Content "backups/powerdns-$stamp.sql"
if ($LASTEXITCODE -ne 0) { throw "Database backup failed" }
Write-Host "Backup created: backups/powerdns-$stamp.sql" -ForegroundColor Green
