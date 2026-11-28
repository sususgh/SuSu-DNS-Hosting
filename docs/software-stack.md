# SuSu DNS Hosting 软件组件选型与缺口清单

> 本文依据各项目官方文档整理。它是工程实施基线，不代表组件已安装、集成或通过生产验收。任何组件只有进入可运行配置并通过自动化/实机测试后，才能标记为绿色。

## 1. 建议的首期技术栈

| 子系统 | 选型 | 用途 | 边界 |
|---|---|---|---|
| 权威 DNS | PowerDNS Authoritative + PostgreSQL backend | 托管用户域名、权威应答、DNSSEC、区域管理 | 不承担公共递归解析 |
| DNS 流量入口 | dnsdist | DNS 负载均衡、ACL、限速、DoS/滥用防护 | 不能代替上游网络 DDoS 清洗 |
| 递归 DNS（后续独立阶段） | Unbound 或 PowerDNS Recursor | 受控递归、缓存、DNSSEC 验证 | 不与权威 DNS 混用；默认不向公网开放递归 |
| 控制平面 API | Python + FastAPI | 用户、域名、记录、节点、部署、审计 API | API 不直接暴露 PowerDNS 管理端口 |
| 控制平面数据库 | PostgreSQL | 用户、权限、域名元数据、任务、审计 | 仅内部网络访问；生产备份与恢复演练 |
| Web 控制台 | React + TypeScript + Vite | DNS/网站托管图形界面 | 通过 API 操作，不持有 DNS 主密钥 |
| HTTPS/反向代理 | Caddy | Web/API 入口、自动 HTTPS、反向代理 | 需要真实域名、正确 DNS 和公网 80/443；DNS-01 需 DNS 提供商凭据插件 |
| 网站静态托管 | Caddy/Nginx 发布网关 + 不可变制品目录/对象存储 | 发布 HTML/CSS/JS 静态站点、Host 路由 | 必须防止路径穿越、跨租户读取和悬空域名接管 |
| 构建任务 | 独立 Build Worker（容器/微虚拟机隔离） | ZIP/GitHub 项目构建 | 不挂载 Docker socket；不使用宿主机 root；限制 CPU/内存/磁盘/时长/网络 |
| 异步任务 | Redis + RQ/Celery（择一） | 构建队列、重试、证书任务、DNS 发布任务 | 队列不可暴露公网；任务幂等 |
| 证书 | ACME（Caddy 内建管理优先） | 公共 TLS 证书签发与续期 | 生产域名需公网验证；测试阶段使用 ACME staging |
| 可观测性 | Prometheus + Grafana + Loki（分阶段引入） | 指标、仪表盘、日志和告警 | 先定义指标与保留策略，避免小机器资源耗尽 |
| CI | GitHub Actions | Python/前端测试、Compose 配置检查、镜像构建 | CI 通过不等于生产部署验收 |
| 容器运行 | Docker Engine + Compose | Linux 生产部署 | 生产 DNS 节点优先 Linux；管理端口和 Docker socket 不公开 |

## 2. Windows 与 Linux 支持边界

### Windows 客户端/测试机
- Windows 10/11 支持 PowerShell 安装器。
- 建议通过 Docker Desktop 的 WSL 2 后端运行 Linux 容器。
- 安装前检查 Windows 版本、WSL 2、CPU 虚拟化、内存和 Docker Engine 状态。
- Docker Desktop 官方文档列出的部分 Windows 版本与硬件要求必须纳入预检；不能假设所有旧 Windows 版本都兼容。
- Windows Server 不应直接套用 Docker Desktop 安装方案；服务器部署需单独评估受支持的容器运行环境。

### Linux 生产服务器
- 首期支持 Debian 12/13、Ubuntu LTS（具体版本需在 CI 与实机矩阵中固定）。
- 使用 Docker Engine + Compose 插件。
- 安装器必须检测端口冲突、磁盘空间、内存、架构、IPv4/IPv6、DNS 可达性和防火墙状态。
- 不自动覆盖已有数据库、容器、反向代理或用户服务。

## 3. 必须补齐的程序/仓库文件

### 安装与运维
- `install.sh`：Linux 安装、预检、备份、启动、健康检查。
- `install.ps1`：Windows PowerShell 安装、WSL/Docker 检查、启动。
- `upgrade.sh` / `upgrade.ps1`：升级前备份、迁移、健康检查、失败回滚。
- `uninstall.sh` / `uninstall.ps1`：默认保留数据，显式参数才删除数据。
- `susu-dns` CLI 与 Windows 包装脚本：status、doctor、backup、restore、upgrade、logs。
- `compose.yaml`、开发/生产 override、Dockerfile、健康检查。
- `.env.example`、密钥生成与轮换工具；禁止提交真实密钥。

### 控制平面
- 后端 API、认证、RBAC、CSRF、限速、审计。
- 数据库迁移、初始化、管理员首次注册流程。
- PowerDNS API 适配器与受限服务凭据。
- 域名/区域/记录 CRUD、发布状态、SOA serial 和节点同步状态。

### DNS 数据平面
- PowerDNS Authoritative 配置与 PostgreSQL schema 初始化。
- dnsdist ACL/限速配置。
- TSIG 密钥生成、AXFR/IXFR 授权与辅助节点配置。
- DNSSEC 启用、DS 发布说明、密钥轮换与到期告警。
- DNS UDP/TCP 53 外部探测与权威/非递归验收脚本。

### 网站托管
- ZIP 安全校验与解包。
- GitHub OAuth/App 授权、Webhook 签名验证。
- 隔离构建 Worker、构建队列、制品存储。
- 静态站点发布网关、平台子域名路由。
- 自定义域名 TXT 验证、重复绑定防护、DNS 检测。
- ACME 证书签发/续期、部署历史、回滚、日志和用量限制。
- 动态 SSR/Node.js 运行时必须作为独立后续项目，不能伪装成静态托管。

### 质量与安全
- 后端单元/集成测试、前端构建测试、Compose 配置检查。
- Windows 10/11 与 Debian/Ubuntu 实机安装矩阵。
- 备份恢复、升级回滚、断网、磁盘不足、端口冲突测试。
- ZIP 路径穿越、恶意构建脚本、跨租户隔离、权限绕过、密钥泄露测试。
- 依赖锁定、漏洞扫描、镜像扫描、SBOM 和发布签名。

## 4. 实施顺序（不可跳过）

1. 建立可启动的控制平面与数据库，提供健康检查、首次管理员初始化和登录。
2. 接入 PowerDNS Authoritative + PostgreSQL，完成域名/记录真实 CRUD，并通过外部 UDP/TCP 53 查询验收。
3. 加入 dnsdist、TSIG 主从同步和 DNSSEC。
4. 实现静态 ZIP 发布、平台子域名、Host 路由和 HTTPS。
5. 实现 GitHub 授权/Webhook/构建 Worker、域名验证、回滚和审计。
6. 完成 Windows/Linux 安装器、升级/备份/恢复和实机测试。
7. 有真实大陆与海外服务器后，逐节点部署并做跨运营商验收。代码不能代替真实节点、域名、IP、备案/合规核查和网络测试。

## 5. 官方资料

- PowerDNS 产品与组件边界：https://doc.powerdns.com/
- PowerDNS Authoritative：https://docs.powerdns.com/authoritative/
- PowerDNS HTTP API：https://doc.powerdns.com/authoritative/http-api/
- PowerDNS PostgreSQL backend：https://doc.powerdns.com/authoritative/backends/generic-postgresql.html
- Docker Desktop Windows 安装与系统要求：https://docs.docker.com/desktop/setup/install/windows-install/
- Docker Desktop WSL 2：https://docs.docker.com/desktop/features/wsl/
- FastAPI 容器部署：https://fastapi.tiangolo.com/deployment/docker/
- Caddy 自动 HTTPS：https://caddyserver.com/docs/automatic-https
- Caddy HTTPS 快速开始：https://caddyserver.com/docs/quick-starts/https
- GitHub Actions Python CI：https://docs.github.com/en/actions/tutorials/build-and-test-code/python
