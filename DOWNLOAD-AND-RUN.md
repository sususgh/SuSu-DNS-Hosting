# 下载、解压、运行：两种模式

> **当前发布状态：** 下列命令只准备 Docker 主机环境，尚未安装 SuSu DNS 应用本身。完整控制台、DNS 服务编排和正式安装包尚未发布。

## 模式 A：不下载整个仓库，直接执行命令

适合只想快速准备 Docker 环境的用户。命令会从 GitHub 下载单个脚本并执行，不会先克隆整个项目。

### Debian 12/13 Linux

```bash
curl -fsSL https://raw.githubusercontent.com/sususgh/SuSu-DNS-Hosting/main/scripts/prepare-debian.sh | sudo bash
```

### Windows 10/11

以管理员身份打开 PowerShell：

```powershell
irm https://raw.githubusercontent.com/sususgh/SuSu-DNS-Hosting/main/scripts/prepare-windows.ps1 | iex
```

建议执行前先查看对应脚本源代码：

- [Linux 脚本](https://github.com/sususgh/SuSu-DNS-Hosting/blob/main/scripts/prepare-debian.sh)
- [Windows 脚本](https://github.com/sususgh/SuSu-DNS-Hosting/blob/main/scripts/prepare-windows.ps1)

## 模式 B：先下载项目，再执行命令

适合希望保留完整源代码、查看脚本或参与开发的用户。

### Debian 12/13 Linux

```bash
git clone https://github.com/sususgh/SuSu-DNS-Hosting.git
cd SuSu-DNS-Hosting
sudo bash RUN-LINUX.sh
```

### Windows 10/11

在 PowerShell 中执行：

```powershell
git clone https://github.com/sususgh/SuSu-DNS-Hosting.git
Set-Location SuSu-DNS-Hosting
.\\RUN-WINDOWS.bat
```

### 不使用 Git：下载 ZIP 后运行

1. [下载项目 ZIP](https://github.com/sususgh/SuSu-DNS-Hosting/archive/refs/heads/main.zip)。
2. 解压到普通文件夹。
3. Windows：以管理员身份运行 `RUN-WINDOWS.bat`。
4. Debian：在解压目录执行 `sudo bash RUN-LINUX.sh`。

## 执行后会发生什么？

- Debian 脚本会按 Docker 官方软件源安装 Docker Engine 与 Compose 插件。
- Windows 脚本会检查 WSL 2、Docker Desktop 和 Docker CLI；缺少 Docker Desktop 时尝试通过 winget 安装。
- 安装后可用以下命令检查：

```bash
docker --version
docker compose version
docker run --rm hello-world
```

Windows PowerShell 同样可执行以上 Docker 命令。

## 当前限制（请务必阅读）

当前仓库尚未包含可运行的 SuSu DNS 应用、完整 `compose.yaml`、FastAPI 控制平面、React 控制台或正式产品安装包。因此以上两种模式**只完成 Docker 环境准备**，不会创建 DNS 托管服务、DNS 节点或网站托管控制台。

正式版本必须在完成应用开发、容器编排、数据库迁移、安装/升级/备份/恢复测试以及真实 DNS UDP/TCP 53 外部验收后，才会发布到 GitHub Releases。

不要在生产服务器上盲目执行远程脚本；请先审阅脚本内容，并确认备份和服务器权限。
