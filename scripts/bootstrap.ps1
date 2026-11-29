#requires -Version 5.1
$ErrorActionPreference = "Stop"
$Dest = Join-Path $env:ProgramData "SuSuDNSHosting"
$Temp = Join-Path $env:TEMP ("susu-dns-" + [guid]::NewGuid().ToString("N"))
if (Test-Path $Dest) { throw "Install directory already exists: $Dest. Use that installation to update, or remove it after backing up." }
New-Item -ItemType Directory -Path $Temp | Out-Null
$Zip = Join-Path $Temp "source.zip"
try {
  Invoke-WebRequest "https://github.com/sususgh/SuSu-DNS-Hosting/archive/refs/heads/main.zip" -OutFile $Zip
  Expand-Archive -Path $Zip -DestinationPath $Temp
  Move-Item (Join-Path $Temp "SuSu-DNS-Hosting-main") $Dest
  if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    & (Join-Path $Dest "scripts/prepare-windows.ps1")
  }
  if (-not (Get-Command docker -ErrorAction SilentlyContinue)) { throw "Docker CLI unavailable. Start Docker Desktop and rerun scripts/install.ps1 from $Dest." }
  Set-Location $Dest
  & (Join-Path $Dest "scripts/install.ps1")
  if ($LASTEXITCODE -ne 0) { throw "SuSu DNS installation failed." }
  Write-Host "Persistent installation: $Dest" -ForegroundColor Green
} finally {
  Remove-Item $Temp -Recurse -Force -ErrorAction SilentlyContinue
}
