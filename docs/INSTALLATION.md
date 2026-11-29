# 安装与下载

当前仓库提供单机权威 DNS MVP，使用 Docker Compose 启动 PostgreSQL、PowerDNS Authoritative 和 FastAPI 控制面。

## Linux Debian 12/13
```bash
sudo bash scripts/prepare-debian.sh
sudo bash scripts/install.sh
```

## Windows 10/11
先安装并启动 Docker Desktop（WSL 2 后端），然后以管理员 PowerShell 运行：
```powershell
.\scripts\prepare-windows.ps1
.\scripts\install.ps1
```

## 两种安装方式
- 不手动下载仓库：运行 DOWNLOAD-AND-RUN.md 中的 bootstrap 命令；Linux 默认安装到 /opt/susu-dns-hosting，Windows 默认安装到 C:\ProgramData\SuSuDNSHosting。
- 下载源码：Git clone 或 ZIP 解压后运行以上安装命令。

首次安装会生成 .env 和随机密钥，管理员令牌位于 .env 的 ADMIN_API_TOKEN。控制台默认地址为 http://127.0.0.1:8080。不要提交 .env，也不要将管理 API 直接暴露到公网。

## DNS 上线前必须验证
1. docker compose ps 中 db、pdns、api 健康。
2. /api/health 返回 status=ok。
3. 创建测试区域并写入 A/TXT 记录。
4. 注册商完成 NS 委派。
5. 从外部网络分别验证 UDP 53 和 TCP 53。
6. 确认非托管域名不会被递归解析。
7. 执行数据库备份并完成隔离恢复测试。

安装过程中断后不要删除项目目录或 Docker 数据卷。重新运行同一条一键安装命令即可恢复；Linux 会复用 `/opt/susu-dns-hosting`，Windows 会复用 `C:\\ProgramData\\SuSuDNSHosting`。故障日志和具体处理方式见 [安装故障排查](TROUBLESHOOTING.md)。\n\n当前不包含全球节点、DNSSEC 自动化、TSIG 主从同步或网站托管完整功能。参见 [MVP 状态](MVP-STATUS.md)。
