# 下载、解压、运行

## 模式 A：不手动下载项目

### Debian 12/13
```bash
curl -fsSL https://raw.githubusercontent.com/sususgh/SuSu-DNS-Hosting/main/scripts/bootstrap.sh | sudo bash
```
脚本会将项目安装到 /opt/susu-dns-hosting；如未安装 Docker，则先准备 Docker，再启动服务。

### Windows 10/11
以管理员身份打开 PowerShell：
```powershell
irm https://raw.githubusercontent.com/sususgh/SuSu-DNS-Hosting/main/scripts/bootstrap.ps1 | iex
```
项目会放在 C:\ProgramData\SuSuDNSHosting。需要 Docker Desktop + WSL 2。若刚安装 Docker Desktop，请先启动它，再重新运行命令。

## 模式 B：下载源码后安装

### Debian 12/13
```bash
git clone https://github.com/sususgh/SuSu-DNS-Hosting.git
cd SuSu-DNS-Hosting
sudo bash scripts/prepare-debian.sh
sudo bash scripts/install.sh
```

### Windows 10/11
```powershell
git clone https://github.com/sususgh/SuSu-DNS-Hosting.git
Set-Location SuSu-DNS-Hosting
.\scripts\prepare-windows.ps1
.\scripts\install.ps1
```
也可从 [GitHub ZIP](https://github.com/sususgh/SuSu-DNS-Hosting/archive/refs/heads/main.zip) 下载解压后运行。

## 安装后

- 控制台默认地址：http://127.0.0.1:8080
- 管理员令牌：首次安装自动生成，保存在项目根目录 .env 的 ADMIN_API_TOKEN 中。
- DNS 服务监听 UDP/TCP 53；请先确认端口没有被其他服务占用。
- Linux 检查：bash scripts/doctor.sh；备份：bash scripts/backup.sh。
- Windows 检查：.\scripts\doctor.ps1；备份：.\scripts\backup.ps1。

## 安全与限制

管理 API 默认仅绑定 127.0.0.1，不要直接暴露到公网。远程管理必须先配置 HTTPS 反向代理和访问控制。创建区域后还需在注册商设置 NS 委派，并从外部网络验证 UDP/TCP 53。当前为单管理员 MVP，尚未实现 DNSSEC 自动化、TSIG 主从同步、全球节点调度和完整网站托管。见 [MVP 状态](docs/MVP-STATUS.md)。
