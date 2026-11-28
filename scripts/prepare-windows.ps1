#requires -Version 5.1
[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"

Write-Host "SuSu DNS - Windows 主机环境检查" -ForegroundColor Cyan
Write-Warning "此脚本只准备 Docker 运行环境，不会安装 SuSu DNS 产品。"

$os = Get-CimInstance Win32_OperatingSystem
Write-Host ("系统: {0}" -f $os.Caption)

if (-not (Get-Command wsl.exe -ErrorAction SilentlyContinue)) {
    throw "未检测到 WSL。请在管理员 PowerShell 中运行 'wsl --install'，重启后再执行本脚本。"
}

$wslStatus = & wsl.exe --status 2>&1
Write-Host ($wslStatus | Out-String)
$wslList = & wsl.exe --list --verbose 2>&1
Write-Host ($wslList | Out-String)

$docker = Get-Command docker.exe -ErrorAction SilentlyContinue
if (-not $docker) {
    $winget = Get-Command winget.exe -ErrorAction SilentlyContinue
    if (-not $winget) {
        throw "未检测到 Docker CLI 或 winget。请先安装 Windows Package Manager，再安装 Docker Desktop：https://docs.docker.com/desktop/setup/install/windows-install/"
    }

    Write-Host "尝试通过 winget 安装 Docker Desktop..." -ForegroundColor Yellow
    & winget.exe install --exact --id Docker.DockerDesktop --source winget --accept-package-agreements --accept-source-agreements
    if ($LASTEXITCODE -ne 0) {
        throw "Docker Desktop 安装未成功完成。请查看 winget 输出，必要时手动安装并重启。"
    }
    Write-Warning "Docker Desktop 已请求安装。请启动 Docker Desktop；如系统提示，请重启后重新运行本脚本。"
    exit 0
}

try {
    docker version
    docker compose version
} catch {
    throw "已找到 Docker CLI，但 Docker Engine 尚未就绪。请启动 Docker Desktop，启用 WSL 2 backend，然后重试。"
}

Write-Host ""
Write-Host "Docker CLI 与 Compose 可用。" -ForegroundColor Green
Write-Warning "再次提醒：SuSu DNS 应用本身尚未发布，此脚本没有部署 DNS 服务。"
