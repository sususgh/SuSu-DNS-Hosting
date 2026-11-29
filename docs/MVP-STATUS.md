# MVP 状态与验收边界

当前代码目标是单机可运行的权威 DNS 管理 MVP，不是已经部署完成的全球 DNS 网络。

## 本轮新增
- Docker Compose：PostgreSQL、PowerDNS Authoritative、FastAPI。
- Web 控制台：管理员令牌登录、区域列表、创建/删除区域、提交 DNS RRset。
- API：健康检查、区域管理、记录写入。
- Linux/Windows 安装、状态检查和数据库备份脚本。
- GitHub Actions：Python 语法检查和 Compose 配置检查。

## 未完成与限制
- 单管理员令牌模式；尚无注册、OAuth、RBAC、团队管理。
- 尚无 DNSSEC 生命周期管理、TSIG 主从同步、AXFR/IXFR 自动编排和全球节点调度。
- 网站托管（ZIP/Git 构建、隔离构建、对象存储、证书和回滚）尚未实现。
- 管理 API 仅绑定本机回环地址，公网管理必须先接 HTTPS 反向代理和访问控制。
- 注册商 NS 委派需用户自行配置；创建 DNS 区域不代表域名已经上线。
- PostgreSQL 初始化 SQL 仅对空数据卷执行；升级前必须备份，不能随意删除数据卷。
- 必须在实际 Docker 环境验证 PowerDNS 镜像、数据库 schema、容器健康检查和真实 UDP/TCP 53 查询。
- 中国大陆、美国、法国、德国节点仍为规划项，没有服务器部署和运营商实测证据。

## 上线验收
1. docker compose config --quiet 成功。
2. db、pdns、api 容器健康。
3. /api/health 返回 status=ok。
4. 创建测试区并写入 A/TXT 记录。
5. 外部网络分别通过 UDP 与 TCP 查询 53 端口。
6. 非托管域名不得被递归解析。
7. 数据库备份并在隔离环境恢复成功。

未完成以上验收，不得将实例标记为生产健康。
