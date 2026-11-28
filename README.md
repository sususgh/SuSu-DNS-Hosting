# SuSu-DNS-Hosting

**SuSu DNS Hosting** 是一个面向全球部署的自建权威 DNS 托管平台。项目采用“控制平面集中管理 + 多地区权威 DNS 节点分布式服务”的架构，优先保障中国大陆网络可达性，同时覆盖美国、法国、德国及后续扩展的国家和地区。

> 当前仓库处于架构初始化阶段。仓库中的地区配置是部署规划模板，不代表相关国家/地区的服务器已经购买、部署或通过网络连通性测试。

## 目标

- 中国大陆优先：规划中国大陆境内权威 DNS 节点，针对电信、联通、移动等网络进行可达性与解析测试。
- 全球覆盖：支持美国、法国、德国，并允许按配置扩展其他国家和地区。
- 自主托管：使用自有服务器或合规云主机运行权威 DNS，不依赖单一 DNS 托管商。
- 统一管理：提供 Web 控制台、REST API、用户权限、审计和自动化运维。
- 高可用：主从权威 DNS、AXFR/IXFR 区域传送、健康检查、监控和备份。
- 安全：DNSSEC、TSIG、最小权限、API 密钥保护、速率限制与 DDoS 缓解。

## 规划架构

```text
                    用户 / 域名注册商
                           |
                 NS 委派 + DNS 查询
                           |
       +-------------------+-------------------+
       |                   |                   |
 中国大陆节点          美国节点           欧洲节点
 (CN)                 (US)             (FR / DE)
       |                   |                   |
       +------ 主/辅助权威 DNS 集群 ------------+
                           |
                 控制平面 / REST API
                           |
              Web 控制台 + PostgreSQL
```

- **数据平面**：PowerDNS Authoritative 等权威 DNS 服务，负责对外回答域名查询。
- **控制平面**：管理域名、记录、用户、API Key、区域同步与审计。
- **区域同步**：主节点向辅助节点通过受 TSIG 保护的 AXFR/IXFR 同步区域。
- **全球调度**：初期使用多个 NS 节点提供冗余；后续在具备网络和运营商条件时评估 Anycast/BGP。仅部署多台服务器并不等于 Anycast。

## 网站托管扩展

除 DNS 托管外，项目还规划提供一键网站部署能力：支持 ZIP 上传、GitHub 仓库构建、平台分配的二级域名、自定义域名/子域名绑定、HTTPS 自动证书、部署历史与回滚。首期优先实现静态网站；动态应用运行时需独立隔离和安全评审。详见 [网站托管架构与实施规范](docs/website-hosting.md)。该能力目前属于设计规划，尚未部署。

## 地区部署优先级

| 地区 | 目标 | 状态 |
|---|---|---|
| 中国大陆 | 国内网络优先、三大运营商测试 | 规划中 |
| 美国 | 北美覆盖 | 规划中 |
| 法国 | 欧洲西部覆盖 | 规划中 |
| 德国 | 欧洲中部覆盖 | 规划中 |
| 其他国家/地区 | 通过节点清单扩展 | 可扩展，待部署 |

详见 [地区节点规划](config/regions.example.yml)、[中国大陆部署说明](docs/china-mainland.md) 和 [DNS 污染与 HTTPS 劫持防护基线](docs/security-dns-https.md)。

## 重要说明

1. **DNS 托管不等于公共递归 DNS**：本项目首先建设域名所有者使用的权威 DNS 托管服务，不会默认开放递归解析，避免成为开放解析器并被滥用。
2. **不能只靠代码生成全球节点**：每个地区都需要真实服务器、固定公网 IPv4/IPv6、UDP/TCP 53 放行、运维监控和故障切换。
3. **中国大陆节点必须实际部署在大陆网络**：海外节点无法替代大陆节点。需要选择可在当地合法提供服务的云厂商/机房，并按业务性质完成适用的备案、实名和网络合规要求。
4. **当前没有虚构部署结果**：仓库创建成功不代表任何 DNS 节点已经上线。上线状态必须通过实际 DNS 查询和多运营商探测确认。

## 计划路线

- [x] 创建项目仓库与全球多地区架构说明
- [x] 建立中国大陆优先部署规划
- [ ] 实现控制平面 API 与数据库模型
- [ ] 实现网站项目管理、静态站点一键部署与隔离构建
- [ ] 实现平台二级域名、自定义域名/子域名绑定和 HTTPS 自动证书
- [ ] 集成权威 DNS 引擎和区域管理
- [ ] 实现 TSIG 保护的 AXFR/IXFR 辅助节点同步
- [ ] 增加 DNSSEC、审计、监控和备份
- [ ] 部署中国大陆、美国、法国、德国首批节点
- [ ] 完成全球及中国三大运营商解析测试

## 软件组件与缺口清单

已整理首期官方软件栈、Windows/Linux 支持边界、缺失程序清单和实施顺序：[软件组件选型与缺口清单](docs/software-stack.md)。该文档是实施基线，不代表组件已集成或生产验收通过。

## 两种运行模式（下载版 / 直接命令版）

> 当前公开脚本只负责准备 Docker 主机环境，**不等于安装完整 SuSu DNS 平台**。正式应用、Compose 服务和产品安装包尚未发布。

### 模式 A：不下载仓库，直接执行命令

**Debian 12/13：**
```bash
curl -fsSL https://raw.githubusercontent.com/sususgh/SuSu-DNS-Hosting/main/scripts/prepare-debian.sh | sudo bash
```

**Windows 10/11：**以管理员身份打开 PowerShell：
```powershell
irm https://raw.githubusercontent.com/sususgh/SuSu-DNS-Hosting/main/scripts/prepare-windows.ps1 | iex
```

此模式从 GitHub 获取并执行环境准备脚本，不需要先下载整个仓库。运行远程脚本前，建议先在浏览器检查脚本内容。

### 模式 B：先下载，再执行命令

**Debian 12/13：**
```bash
git clone https://github.com/sususgh/SuSu-DNS-Hosting.git
cd SuSu-DNS-Hosting
sudo bash RUN-LINUX.sh
```

**Windows 10/11：**在 PowerShell 中执行：
```powershell
git clone https://github.com/sususgh/SuSu-DNS-Hosting.git
Set-Location SuSu-DNS-Hosting
.\\RUN-WINDOWS.bat
```

不使用 Git 也可以先从 [GitHub ZIP 下载](https://github.com/sususgh/SuSu-DNS-Hosting/archive/refs/heads/main.zip) 下载并解压，然后在目录内运行对应入口。

## 安装与下载

**下载后再运行：** 打开 [GitHub ZIP 下载](https://github.com/sususgh/SuSu-DNS-Hosting/archive/refs/heads/main.zip)，解压后，Windows 用户双击 `RUN-WINDOWS.bat`（建议管理员运行）；Debian 12/13 用户在目录内执行 `sudo bash RUN-LINUX.sh`。详细步骤见 [下载、解压、运行指南](DOWNLOAD-AND-RUN.md)。注意：当前脚本只准备 Docker 主机环境，**尚未发布可运行的 SuSu DNS 产品安装包**。

## 参与开发

欢迎提交 Issue 和 Pull Request。生产环境部署前请先阅读安全与地区部署文档。

## License

MIT（如仓库尚未添加 LICENSE 文件，请在 GitHub 中选择 MIT License 后提交）。
