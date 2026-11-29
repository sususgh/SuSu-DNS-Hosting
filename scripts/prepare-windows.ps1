#requires -Version 5.1
[CmdletBinding()]
param()
$ErrorActionPreference = "Stop"

Write-Host "SuSu DNS - Windows Docker 环境检查" -ForegroundColor Cyan
$os = Get-CimInstance Win32_OperatingSystem
Write-Host ("系统: {0}" -f $os.Caption)
if (-not (Get-Command wsl.exe -ErrorAction SilentlyContinue)) {
  throw "未检测到 WSL。请在管理员 PowerShell 中运行 'wsl --install'，重启后再执行本脚本。"
}
Write-Host ((& wsl.exe --status 2>&1 | Out-String))
Write-Host ((& wsl.exe --list --verbose 2>&1 | Out-String))

$docker = Get-Command docker.exe -ErrorAction SilentlyContinue
if (-not $docker) {
  $winget = Get-Command winget.exe -ErrorAction SilentlyContinue
  if (-not $winget) {
    throw "未检测到 Docker CLI 或 winget。请安装 Windows Package Manager，再安装 Docker Desktop：https://docs.docker.com/desktop/setup/install/windows-install/"
  }
  Write-Host "尝试通过 winget 安装 Docker Desktop..." -ForegroundColor Yellow
  & winget.exe install --exact --id Docker.DockerDesktop --source winget --accept-package-agreements --accept-source-agreements
  if ($LASTEXITCODE -ne 0) { throw "Docker Desktop 安装失败，winget 退出码：$LASTEXITCODE" }
  Write-Warning "Docker Desktop 已安装。请启动 Docker Desktop，等待 Engine 就绪，然后重新运行同一条 SuSu DNS 一键安装命令。"
  return
}

& docker.exe version *> $null
if ($LASTEXITCODE -ne 0) {
  throw "已找到 Docker CLI，但 Docker Engine 尚未就绪。请启动 Docker Desktop，启用 WSL 2 backend，然后重试。"
}
& docker.exe compose version
if ($LASTEXITCODE -ne 0) { throw "Docker Compose 插件不可用，请更新 Docker Desktop。" }
Write-Host "Docker CLI、Engine 与 Compose 均可用。" -ForegroundColor Green
