#requires -Version 5.1
$ErrorActionPreference = "Stop"
$Temp = Join-Path $env:TEMP ("susu-dns-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $Temp | Out-Null
$Zip = Join-Path $Temp "source.zip"
try {
  Invoke-WebRequest "https://github.com/sususgh/SuSu-DNS-Hosting/archive/refs/heads/main.zip" -OutFile $Zip
  Expand-Archive -Path $Zip -DestinationPath $Temp
  $Root = Join-Path $Temp "SuSu-DNS-Hosting-main"
  if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    & (Join-Path $Root "scripts/prepare-windows.ps1")
  }
  if (-not (Get-Command docker -ErrorAction SilentlyContinue)) { throw "Docker CLI is not available yet. Start Docker Desktop and run this command again." }
  & (Join-Path $Root "scripts/install.ps1")
  if ($LASTEXITCODE -ne 0) { throw "SuSu DNS installation failed." }
  Write-Warning "This direct mode uses a temporary source directory. For long-term upgrades and backups, keep a permanent Git clone."
} finally {
  Remove-Item $Temp -Recurse -Force -ErrorAction SilentlyContinue
}
