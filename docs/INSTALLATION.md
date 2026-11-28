# 安装与下载说明

> **当前发布状态：尚无可安装的 SuSu DNS 产品版本。** 本仓库目前包含架构和实施文档，以及主机环境准备脚本；尚未包含可运行的完整应用、生产 Compose 编排或正式安装包。因此，下面的脚本只准备 Docker 运行环境，**不会安装或启动 SuSu DNS 服务**。

## 1. 下载 ZIP 并解压

打开 [GitHub ZIP 下载链接](https://github.com/sususgh/SuSu-DNS-Hosting/archive/refs/heads/main.zip)，下载后解压到普通文件夹。不要在 ZIP 预览窗口中直接运行脚本。完整图文步骤见 [下载、解压、运行指南](../DOWNLOAD-AND-RUN.md)。

## 2. 获取源代码

```bash
git clone https://github.com/sususgh/SuSu-DNS-Hosting.git
cd SuSu-DNS-Hosting
```

也可以在 GitHub 仓库页面点击 **Code → Download ZIP** 下载源码压缩包。

## 3. Debian 12/13：准备 Docker 主机环境

在仓库目录执行：

```bash
sudo bash scripts/prepare-debian.sh
```

脚本会检查系统版本和架构，并按照 Docker 官方 Debian 安装说明配置 Docker Engine 与 Compose 插件。执行完成后验证：

```bash
docker --version
docker compose version
sudo docker run --rm hello-world
```

这一步只安装容器运行环境，不会部署 DNS 服务，也不会开放 53/80/443 端口。

## 4. Windows 10/11：准备 Docker 主机环境

以管理员身份打开 PowerShell，在仓库目录执行：

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\scripts\prepare-windows.ps1
```

脚本会检查 WSL 2、Docker Desktop 和 Docker CLI。若缺少 Docker Desktop，脚本会尝试使用 winget 安装；安装完成后可能需要重启并手动启动 Docker Desktop。Windows Server 不适用此桌面安装流程。

## 5. 正式安装包何时提供？

正式版本发布前必须完成以下工作：

- 可启动的 FastAPI 控制平面和 React 控制台；
- PostgreSQL 数据库迁移、管理员初始化和健康检查；
- PowerDNS Authoritative 数据库后端及真实域名/记录管理；
- dnsdist 入口配置、Unbound 递归服务的独立 ACL（如启用）；
- Caddy HTTPS、Redis 任务队列及服务间网络隔离；
- 完整的 `compose.yaml`、容器镜像构建和持久化卷；
- Linux 安装、Windows 安装、升级、备份、恢复和安全卸载；
- CI、漏洞扫描、安装测试及真实 DNS UDP/TCP 53 外部验收。

完成后才会在 GitHub **Releases** 发布版本化 ZIP/TAR 包和校验和，并提供类似下面的正式安装入口：

```bash
# 正式安装命令将在首个可用 Release 发布后提供
```

请勿把当前环境准备脚本当作产品安装器，也不要在生产服务器上运行来源不明的安装命令。

## 6. 节点与费用说明

代码仓库不会自动提供云服务器。中国大陆、美国、法国、德国等节点必须有真实服务器或合规云资源。节点只有在取得公网地址、部署 DNS 服务并通过 UDP/TCP 53 外部查询测试后，才能标记为健康。免费资源是否可申请、是否持续免费及是否有地区库存，以服务商实际账户页面为准。
