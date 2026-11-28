# 下载、解压、运行（新手快速指南）

> **请先看清当前版本状态：** GitHub 当前提供的是源码 ZIP 和 Docker 主机环境准备脚本，不是完整的 SuSu DNS 安装包。运行下列入口只会准备 Docker 环境，不会创建 DNS 托管服务、控制台或全球节点。

## 第一步：下载 ZIP

打开项目主页：

https://github.com/sususgh/SuSu-DNS-Hosting

点击绿色 **Code** → **Download ZIP**，等待下载完成。

也可以直接下载：

https://github.com/sususgh/SuSu-DNS-Hosting/archive/refs/heads/main.zip

## 第二步：解压

把下载的 ZIP 解压到一个普通文件夹。不要直接在 ZIP 压缩包预览窗口里运行脚本。

## 第三步：运行

### Windows 10/11

1. 进入解压后的 `SuSu-DNS-Hosting-main` 文件夹。
2. 右键点击 `RUN-WINDOWS.bat`，选择以管理员身份运行。
3. 按屏幕提示检查/准备 WSL 2 和 Docker Desktop。
4. 如果系统要求重启，请重启；随后启动 Docker Desktop。
5. 再次运行 `RUN-WINDOWS.bat` 验证 Docker CLI 和 Compose。

也可以在 PowerShell 中执行：

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\RUN-WINDOWS.bat
```

### Debian 12/13 Linux

1. 打开终端，进入解压目录。
2. 执行：

```bash
cd SuSu-DNS-Hosting-main
sudo bash RUN-LINUX.sh
```

3. 安装完成后验证：

```bash
docker --version
docker compose version
sudo docker run --rm hello-world
```

## 第四步：下一步

当前没有正式的 SuSu DNS 服务容器和 `compose.yaml`，因此到这里仅完成主机环境准备。请关注 GitHub Releases；只有发布包含完整应用、安装器和通过测试的版本后，才可按正式产品安装说明部署 DNS 服务。

## 安全提醒

- 在生产服务器上运行任何脚本前，请先阅读脚本内容。
- 不要把 API 密钥、云服务凭据或 SSH 私钥提交到 GitHub。
- 安装脚本不会自动创建免费云服务器；每个 DNS 节点都需要真实服务器资源。
