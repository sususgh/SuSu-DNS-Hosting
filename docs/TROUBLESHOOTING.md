# 一键安装故障排查与恢复

## 为什么会出现“错误代码 1，重试不下载”？

旧版 Linux/Windows bootstrap 脚本在源码下载并解压后，会先检查目标目录是否存在。若后续 Docker 环境准备、镜像下载或容器启动失败，项目目录仍然保留；旧脚本第二次运行时却直接退出，因此无法从已下载的目录继续。这是安装器的确定性缺陷。

新版脚本已改为：
- 检测到完整项目目录时进入恢复模式，跳过完整源码包下载，并只刷新安装脚本、Compose 文件和 API Dockerfile。原文件不同会备份为 `.pre-bootstrap`。
- GitHub 源码下载增加重试、备用下载地址和压缩包校验。
- Linux 和 Windows 安装日志落盘。
- Docker 镜像拉取与 API 镜像构建最多重试 4 次。
- Python 依赖下载增加 pip 重试与超时。
- 启动后等待 API 健康检查；失败时自动打印容器状态和最近日志。
- 不会自动删除 `.env`、PostgreSQL 数据卷或已有 DNS 数据。

## Linux Debian 12/13

一键安装日志：

```text
/var/log/susu-dns-hosting-install.log
```

修复网络或 Docker 环境后，重新执行 README 中同一条一键命令即可。脚本发现 `/opt/susu-dns-hosting/compose.yaml` 和安装脚本存在时，会自动恢复，不再因为目录已存在而退出。

如果源码已经下载，直接继续安装：

```bash
cd /opt/susu-dns-hosting
sudo bash scripts/install.sh
```

查看 Docker 服务和容器：

```bash
sudo systemctl status docker --no-pager
sudo docker compose ps
sudo docker compose logs --tail=100 db pdns api
```

检查 DNS 端口是否被占用：

```bash
sudo ss -lntup | grep -E '(:53[[:space:]]|:53$)' || true
```

如果 53 端口已被本机 DNS 服务占用，先确认该服务用途，再决定调整监听地址或端口；不要直接卸载系统 DNS 服务。

## Windows 10/11

日志位置：
- 项目已创建：`C:\\ProgramData\\SuSuDNSHosting\\logs\\bootstrap.log`
- 项目尚未创建：`C:\\ProgramData\\SuSuDNSHosting-logs\\bootstrap.log`

启动 Docker Desktop 并等待 Engine 就绪，然后重新执行 README 中同一条 PowerShell 一键命令。新版脚本会复用 `C:\\ProgramData\\SuSuDNSHosting`，刷新安装所需文件并备份原有自定义版本，不会因为目录存在就拒绝继续。

如果项目源码已经下载，可管理员 PowerShell 执行：

```powershell
Set-Location C:\\ProgramData\\SuSuDNSHosting
.\\scripts\\install.ps1
```

检查容器：

```powershell
docker info
docker compose ps
docker compose logs --tail 100 db pdns api
```

## 中国大陆网络下载较慢时

可先确认 GitHub、Docker Hub 和 Python 包索引的连通性。安装器会重试 GitHub 源码下载、Docker 镜像拉取和 Python 依赖下载，但重试不能绕过运营商阻断、代理配置错误或仓库不可达。

如果只是 Python 包索引连接慢，可以在项目 `.env` 中设置可信且可访问的镜像源，例如：

```dotenv
PIP_INDEX_URL=https://pypi.tuna.tsinghua.edu.cn/simple
```

然后重新运行：

```bash
sudo bash scripts/install.sh
```

该设置只影响 API 镜像构建时的 Python 包下载，不会替换 Docker 镜像仓库。

## “错误代码 1”到底代表什么？

Shell 脚本的退出码 1 通常只是通用失败标记，不足以判断是 GitHub 下载、APT、Docker Hub、pip、端口冲突还是服务健康检查失败。curl 自身的退出码 1 则有特定含义：当前 curl 构建不支持所请求的协议。请以新版日志中第一个实际失败的命令及其原始错误信息为准。

## 请勿执行

- 不要为了重试而删除 `/var/lib/docker/volumes`。
- 不要执行 `docker compose down -v`。
- 不要删除 `.env`，否则可能丢失现有数据库访问凭据。
- 不要把完整 `.env`、API Key 或管理员令牌发到公开 issue。

如果安装仍然失败，请只提供日志最后 80 行，并先遮盖令牌、密码和公网敏感信息。
