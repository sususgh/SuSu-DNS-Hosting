#requires -Version 5.1
$ErrorActionPreference = "Stop"
$Dest = Join-Path $env:ProgramData "SuSuDNSHosting"
$LogDir = if (Test-Path $Dest) { Join-Path $Dest "logs" } else { Join-Path $env:ProgramData "SuSuDNSHosting-logs" }
New-Item -ItemType Directory -Force -Path $LogDir | Out-Null
$Log = Join-Path $LogDir "bootstrap.log"
try { Start-Transcript -Path $Log -Append | Out-Null } catch {}

try {
  if (Test-Path $Dest) {
    if ((Test-Path (Join-Path $Dest "compose.yaml")) -and (Test-Path (Join-Path $Dest "scripts/install.ps1"))) {
      Write-Host "[恢复模式] 检测到现有项目目录：$Dest" -ForegroundColor Cyan
      Write-Host "跳过源码下载，继续 Docker 检查和安装。"
    } else {
      throw "目录已存在但项目文件不完整：$Dest。为保护数据，脚本不会自动删除；请先备份并检查该目录。"
    }
  } else {
    $Temp = Join-Path $env:TEMP ("susu-dns-" + [guid]::NewGuid().ToString("N"))
    New-Item -ItemType Directory -Path $Temp | Out-Null
    $Zip = Join-Path $Temp "source.zip"
    $Urls = @(
      "https://codeload.github.com/sususgh/SuSu-DNS-Hosting/zip/refs/heads/main",
      "https://github.com/sususgh/SuSu-DNS-Hosting/archive/refs/heads/main.zip"
    )
    $Downloaded = $false
    foreach ($Url in $Urls) {
      for ($Attempt = 1; $Attempt -le 5; $Attempt++) {
        try {
          Write-Host "[下载] $Url（尝试 $Attempt/5）"
          Remove-Item $Zip -Force -ErrorAction SilentlyContinue
          Invoke-WebRequest -Uri $Url -OutFile $Zip -TimeoutSec 180 -UseBasicParsing
          Expand-Archive -Path $Zip -DestinationPath $Temp -Force
          $Source = Join-Path $Temp "SuSu-DNS-Hosting-main"
          if ((Test-Path (Join-Path $Source "compose.yaml")) -and (Test-Path (Join-Path $Source "scripts/install.ps1"))) {
            Move-Item $Source $Dest
            $Downloaded = $true
            break
          }
          throw "压缩包缺少 compose.yaml 或 scripts/install.ps1。"
        } catch {
          Write-Warning ("下载/校验失败：" + $_.Exception.Message)
          if ($Attempt -lt 5) { Start-Sleep -Seconds ([Math]::Min(30, $Attempt * 5)) }
        }
      }
      if ($Downloaded) { break }
    }
    Remove-Item $Temp -Recurse -Force -ErrorAction SilentlyContinue
    if (-not $Downloaded) { throw "GitHub 源码包多次下载失败。请检查网络、代理、DNS 或防火墙；日志：$Log" }
  }

  # Refresh installer/runtime manifests from current main, while preserving .env and data volumes.
   $RelativeFiles = @("scripts/bootstrap.ps1", "scripts/install.ps1", "scripts/prepare-windows.ps1", "compose.yaml", "app/Dockerfile", ".env.example")
  foreach ($Relative in $RelativeFiles) {
    $Target = Join-Path $Dest $Relative
    $Parent = Split-Path -Parent $Target
    New-Item -ItemType Directory -Force -Path $Parent | Out-Null
    $TempFile = "$Target.bootstrap-download"
    $Url = "https://raw.githubusercontent.com/sususgh/SuSu-DNS-Hosting/main/$Relative"
    $Updated = $false
    for ($Attempt = 1; $Attempt -le 5; $Attempt++) {
      try {
        Write-Host "[更新安装文件] $Relative（尝试 $Attempt/5）"
        Remove-Item $TempFile -Force -ErrorAction SilentlyContinue
        Invoke-WebRequest -UseBasicParsing -Uri $Url -OutFile $TempFile -TimeoutSec 180
        if ((Get-Item $TempFile).Length -le 0) { throw "下载到空文件：$Relative" }
        if ((Test-Path $Target) -and ((Get-FileHash $Target).Hash -ne (Get-FileHash $TempFile).Hash)) {
          $Backup = "$Target.pre-bootstrap"
          if (-not (Test-Path $Backup)) { Copy-Item $Target $Backup }
          Write-Host "[备份] 原文件保存在 $Backup"
        }
        Move-Item -Force $TempFile $Target
        $Updated = $true
        break
      } catch {
        Write-Warning ("更新 $Relative 失败：" + $_.Exception.Message)
        if ($Attempt -lt 5) { Start-Sleep -Seconds ([Math]::Min(20, $Attempt * 3)) }
      }
    }
    if (-not $Updated) { throw "无法更新安装文件 $Relative。请检查 raw.githubusercontent.com 网络连通性；日志：$Log" }
  }

  if (-not (Get-Command docker.exe -ErrorAction SilentlyContinue) -and -not (Get-Command docker -ErrorAction SilentlyContinue)) {
    Write-Host "[环境] 未检测到 Docker，运行 Docker Desktop 环境准备。" -ForegroundColor Yellow
    & (Join-Path $Dest "scripts/prepare-windows.ps1")
    if ($LASTEXITCODE -ne 0) { throw "Docker Desktop 安装脚本失败，检查上方输出。" }
  }

  if (-not (Get-Command docker.exe -ErrorAction SilentlyContinue) -and -not (Get-Command docker -ErrorAction SilentlyContinue)) {
    Write-Warning "Docker Desktop 安装流程已启动/完成，但命令行尚不可用。请启动 Docker Desktop，必要时重启 Windows，然后重新运行同一条一键命令。"
    Write-Host "项目源码已保存在：$Dest；重试会从这里继续，不会重新下载。"
    return
  }

  Set-Location $Dest
  & (Join-Path $Dest "scripts/install.ps1")
  if ($LASTEXITCODE -ne 0) { throw "SuSu DNS 安装失败；请查看日志和 Docker Compose 输出后重试。" }
  Write-Host "[成功] SuSu DNS 安装完成。" -ForegroundColor Green
  Write-Host "控制台：http://127.0.0.1:8080"
  Write-Host "项目目录：$Dest"
} catch {
  Write-Host ("[失败] " + $_.Exception.Message) -ForegroundColor Red
  Write-Host "日志文件：$Log"
  Write-Host "修复 Docker Desktop/网络问题后，重新运行同一条命令即可恢复。"
  exit 1
} finally {
  try { Stop-Transcript | Out-Null } catch {}
}
