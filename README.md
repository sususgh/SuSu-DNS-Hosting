# SuSu-DNS-Hosting

**SuSu DNS Hosting** 是自主权威 DNS 托管平台，采用控制平面与 DNS 数据平面分离的架构。中国大陆优先规划，同时支持美国、法国、德国及其他地区扩展。

> 当前仓库已从纯架构文档进入可运行 MVP 阶段：提供 PowerDNS Authoritative、PostgreSQL、FastAPI 和基础 Web 控制台。MVP 尚未经过生产环境实机验收；地区节点仍是规划状态。

## 当前已实现

- PowerDNS Authoritative + PostgreSQL：真实权威 DNS 服务基础。
- FastAPI 控制面：健康检查、区域创建/列表/删除、DNS RRset 写入。
- Web 控制台：管理员令牌登录、区域管理、A/AAAA/CNAME/MX/TXT/NS/SRV/CAA/PTR 记录提交。
- Docker Compose：数据库持久化、服务依赖、健康检查、管理 API 默认仅绑定本机回环地址。
- 运维脚本：Linux/Windows 安装、状态检查、数据库备份。
- GitHub Actions：Python 语法、DNS 输入校验测试、Linux/Windows 安装脚本语法、Compose 配置和 API 镜像构建检查。

详细范围和验收边界见 [MVP 状态](docs/MVP-STATUS.md)。安装中断后的恢复步骤见 [安装故障排查](docs/TROUBLESHOOTING.md)。

## 快速安装

### Linux Debian 12/13

下载 ZIP 或克隆仓库后：

```bash
git clone https://github.com/sususgh/SuSu-DNS-Hosting.git
cd SuSu-DNS-Hosting
sudo bash scripts/prepare-debian.sh
sudo bash scripts/install.sh
```

### Windows 10/11

安装并启动 Docker Desktop（WSL 2 后端），然后：

```powershell
git clone https://github.com/sususgh/SuSu-DNS-Hosting.git
Set-Location SuSu-DNS-Hosting
.\scripts\prepare-windows.ps1
.\scripts\install.ps1
```

### 直接命令安装（不手动下载仓库）

Linux：
```bash
tmp="$(mktemp)" && curl --fail --location --show-error --retry 5 --retry-all-errors --retry-delay 4 --connect-timeout 20 --max-time 300 -o "$tmp" https://raw.githubusercontent.com/sususgh/SuSu-DNS-Hosting/main/scripts/bootstrap.sh && sudo bash "$tmp"; rc=$?; rm -f "$tmp"; exit "$rc"
```

Windows 管理员 PowerShell：
```powershell
$u="https://raw.githubusercontent.com/sususgh/SuSu-DNS-Hosting/main/scripts/bootstrap.ps1"; $p=Join-Path $env:TEMP "susu-dns-bootstrap.ps1"; for($i=1;$i -le 5;$i++){try{Invoke-WebRequest -UseBasicParsing -Uri $u -OutFile $p -TimeoutSec 180; break}catch{if($i -eq 5){throw}; Start-Sleep -Seconds (5*$i)}}; if(!(Test-Path $p)){throw "Bootstrap download failed"}; & $p
```

### 安装完成后

- 控制台默认地址：`http://127.0.0.1:8080`
- 管理员令牌：首次安装自动生成，保存在项目根目录 `.env` 的 `ADMIN_API_TOKEN` 中。
- DNS 服务：对外提供 UDP/TCP 53。请先确保主机端口 53 未被其他服务占用。
- 状态检查：Linux `bash scripts/doctor.sh`；Windows `.\scripts\doctor.ps1`。
- 数据库备份：Linux `bash scripts/backup.sh`；Windows `.\scripts\backup.ps1`。

## 重要安全说明

1. **不要将管理 API 直接暴露到公网。** 默认只监听 127.0.0.1:8080；远程管理需先配置 HTTPS 反向代理、强认证和访问控制。
2. 权威 DNS 与公共递归 DNS 是不同服务。本项目不开放公网递归，避免成为开放解析器。
3. 首次安装会生成随机数据库密码、PowerDNS API Key 和管理员令牌。不要提交或分享 `.env`。
4. 创建区域不等于域名已经上线。必须在注册商设置 NS 委派，并验证 UDP/TCP 53 的外部查询。
5. PostgreSQL 初始化 SQL 只在空数据卷首次创建时运行。升级前必须备份，不要随意删除 `pdns-db` 数据卷。
6. 当前尚未完成 DNSSEC 自动化、TSIG 主从同步、全球节点调度及静态网站托管。

## 全球节点规划

| 地区 | 目标 | 当前状态 |
|---|---|---|
| 中国大陆 | 电信/联通/移动覆盖 | 规划中，尚无真实节点 |
| 美国 | 北美冗余 | 规划中 |
| 法国 | 欧洲西部 | 规划中 |
| 德国 | 欧洲中部 | 规划中 |
| 其他地区 | 可扩展 | 待部署 |

多地区节点必须配置真实服务器、公网地址、UDP/TCP 53 并完成外部探测后才能标记为 healthy。详见 [全球架构](docs/architecture.md)、[大陆部署](docs/china-mainland.md) 和 [DNS 安全基线](docs/security-dns-https.md)。

## 网站托管路线

ZIP/GitHub 导入、隔离构建、平台二级域名、自定义域名、HTTPS 自动证书和回滚仍属于后续开发，不在当前 MVP 能力范围内。设计见 [网站托管架构](docs/website-hosting.md)。

## License

MIT（请以仓库实际 LICENSE 文件为准）。
