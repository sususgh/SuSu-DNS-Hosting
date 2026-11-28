# DNS 污染与 HTTPS 劫持防护基线

本文为 SuSu-DNS-Hosting 的安全设计基线，面向合法运营的递归 DNS、权威 DNS、DoH/DoT 服务和客户端。它不是对任何网络环境“绝对防污染/绝对防劫持”的保证，也不代表已经完成部署或测试。

> 如果项目要严格遵循某份名为“网络安全防火墙防 DNS 污染第六版指南”的特定文件，请将原文或链接提供给维护者；本文件先按公开互联网标准建立可验证的安全基线，不能冒称已逐条符合未提供的指南。

## 1. 威胁模型与边界

需要分别处理以下问题，不能用单一技术解决全部问题：

| 威胁 | 主要控制 |
|---|---|
| DNS 查询在链路上被窃听/篡改 | DoH / DoT / DoQ，严格 TLS 证书验证 |
| 伪造或篡改 DNS 区域数据 | DNSSEC 签名与验证 |
| 递归解析器返回错误/恶意结果 | DNSSEC 验证、可信上游策略、异常检测、独立交叉验证 |
| DNS 缓存投毒 | 随机化源端口与查询 ID、严格 bailiwick、DNSSEC、及时更新解析器 |
| DoH/DoT 连接被中间人代理 | TLS 主机名/证书链/有效期/用途验证；禁止忽略证书错误 |
| HTTPS 网站证书被替换或连接遭中间人攻击 | 客户端标准 TLS 验证、HSTS、正确证书部署；企业受管设备的受信任根 CA 风险需单独评估 |
| DoH 端点被错误配置或仿冒 | 固定可信 URI、HTTPS 证书校验、配置来源签名/管理 |
| DNS 服务被滥用或放大攻击 | 不开放未授权递归、速率限制、响应速率限制、ACL、DDoS 防护 |

**重要边界：** DNSSEC 验证 DNS 数据来源与完整性，不加密 DNS 查询；DoH/DoT 加密客户端到递归解析器的传输，但不自动证明解析器返回的数据真实。DoH 也不能代替浏览器对目标网站 HTTPS 证书的验证。

## 2. 客户端到递归解析器

### 必须项
- 首选 DoH（RFC 8484）和 DoT（RFC 7858 / RFC 8310）；可评估 DoQ（RFC 9250）。
- TLS 1.2 及以上，优先 TLS 1.3；验证证书链、主机名、有效期和用途。
- 证书验证失败时必须报错，不允许静默忽略或自动降级到明文 DNS。
- DoH 客户端必须固定使用管理员配置的 HTTPS URI；不得接受不可信重定向到未知解析器。
- 对支持 DNSSEC 的查询链路启用验证，并正确处理 SERVFAIL；不得把验证失败伪装成 NXDOMAIN。
- 对关键域名可用独立可信解析器做交叉验证，但不要把不同地理位置、CDN 视图差异误判为污染。

### 明文回退策略
- 高安全模式：DoH/DoT 不可用时失败关闭（fail closed），不回退 UDP/TCP 53。
- 兼容模式：只有在管理员明确启用时才允许回退，并在客户端 UI 和日志中清楚标记。
- 不得在后台静默切换到未经配置的公共 DNS。

## 3. DNSSEC 与权威 DNS

- 托管区域支持 DNSSEC 签名，向注册商发布正确的 DS 记录。
- 监控签名有效期、密钥滚动、NSEC/NSEC3、DS/DNSKEY 链及时钟同步。
- 递归解析器执行 DNSSEC 验证；验证失败返回 SERVFAIL 并记录 EDE/诊断信息（若实现支持）。
- 区域传送 AXFR/IXFR 使用 TSIG，并限制允许传送的源地址。
- 保护 KSK/ZSK 私钥；密钥不得进入 Git 仓库、镜像、日志或客户端。
- 变更发布前检查 SOA serial、签名状态和所有权威节点的一致性。

## 4. HTTPS 劫持防护

SuSu DNS 的 DoH 服务自身必须：
- 只通过 HTTPS 提供 DoH；HTTP 端点仅可用于跳转或关闭，不能承载 DNS 消息。
- 使用受客户端信任的公共 CA 证书，正确配置完整证书链、SNI 和自动续期。
- 禁用过时 TLS 协议和弱密码套件；优先 TLS 1.3，并按现代 TLS 基线配置 TLS 1.2。
- 对管理控制台/API 启用 HSTS；只有确认所有子域均支持 HTTPS 后才启用 includeSubDomains/preload。
- 不把“证书固定（pinning）”作为通用默认策略；如特定客户端使用 pinning，必须设计密钥轮换与恢复机制，避免证书更新导致全体客户端锁死。
- 不在应用中安装或信任自签名/未知根证书来“解决”证书错误。
- 管理员、客户端和 API SDK 均不得关闭证书校验。

对用户访问的第三方网站，SuSu DNS 不能阻止用户设备上被安装的恶意根 CA、浏览器扩展、终端恶意软件或受管理代理对 HTTPS 做合法/非法中间人解密。客户端必须继续验证网站证书，并在证书错误时停止连接。

## 5. 防火墙与网络 ACL

### 权威 DNS 节点
- 对公网开放 UDP 53 和 TCP 53（两者都需要）。
- 关闭递归功能；仅回答托管区域。
- AXFR/IXFR 仅允许指定辅助节点 IP，且必须使用 TSIG。
- 管理端口、数据库端口不得暴露公网；通过 VPN/堡垒机/可信管理网访问。
- 对异常 QPS、NXDOMAIN 比例、ANY 查询、异常包大小和突发流量设置监控与限速。

### 递归 DNS 节点
- 只向明确授权的客户端网段提供递归服务；公共服务若开放给互联网，必须有滥用检测、容量保护和上游 DDoS 缓解。
- 对外提供 DoH/DoT 时只开放对应 HTTPS/TLS 监听端口；不要意外暴露管理接口。
- 防火墙不能替代应用层 ACL、速率限制和身份/设备策略。

## 6. 监控与污染检测

- 从中国大陆电信、联通、移动，以及美国、法国、德国的独立探测点定期查询。
- 对比权威答案、DNSSEC 验证状态、TTL、SOA serial、解析链和 TLS 证书指纹/链状态。
- 对关键域名保留基线与变更审计；检测异常 IP、异常 CNAME、NXDOMAIN 突增、SERVFAIL 突增和 TTL 异常。
- 对 CDN、GeoDNS、DNS64、负载均衡等合法差异做白名单或按探测区域建立基线，避免误报。
- 告警中记录时间、探测地区/运营商、解析器、协议、查询类型、响应码和 DNSSEC 状态；日志脱敏并限制保留范围。

## 7. 验收测试

上线前至少完成：
- [ ] DoH HTTPS 证书链、主机名和有效期验证通过。
- [ ] DoT TLS 握手和主机名验证通过。
- [ ] 无效/过期/错误主机名证书会被客户端拒绝。
- [ ] 高安全模式下加密 DNS 失败时不会静默回退明文。
- [ ] DNSSEC 正常签名域名验证成功；故意损坏签名的测试区返回验证失败。
- [ ] 权威节点不提供开放递归。
- [ ] AXFR 对未授权 IP 或错误 TSIG 请求拒绝。
- [ ] UDP 53 与 TCP 53 均可按设计访问。
- [ ] 中国大陆三大运营商及海外探测点完成查询和 TLS 测试。
- [ ] 监控、告警、密钥轮换、备份恢复和故障切换演练通过。

## 8. 参考标准

- RFC 8484 — DNS Queries over HTTPS: https://www.rfc-editor.org/rfc/rfc8484
- RFC 7858 — DNS over TLS: https://www.rfc-editor.org/rfc/rfc7858
- RFC 8310 — Usage Profiles for DNS over TLS and DNS over DTLS: https://www.rfc-editor.org/rfc/rfc8310
- RFC 9250 — DNS over Dedicated QUIC Connections: https://www.rfc-editor.org/rfc/rfc9250
- RFC 4033 — DNS Security Introduction and Requirements: https://www.rfc-editor.org/rfc/rfc4033
- NIST SP 800-81 Rev. 3 — Secure Domain Name System (DNS) Deployment Guide: https://csrc.nist.gov/pubs/sp/800/81/r3/final

## 9. 部署状态

本文件是设计与验收要求。只有在真实节点完成部署、配置审查和外部验收后，才能将对应功能标记为 enabled/healthy。不得仅因文档存在就宣称已防止 DNS 污染或 HTTPS 劫持。
