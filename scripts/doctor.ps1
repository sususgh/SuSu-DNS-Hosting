$ErrorActionPreference = "Continue"
Set-Location (Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path))
Write-Host "== SuSu DNS Doctor ==" -ForegroundColor Cyan
docker --version
docker compose version
docker compose ps
try { Invoke-RestMethod "http://127.0.0.1:8080/api/health" | ConvertTo-Json } catch { Write-Warning $_ }
