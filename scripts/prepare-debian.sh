#!/usr/bin/env bash
set -Eeuo pipefail

# Host preparation only. This script does NOT install SuSu DNS itself.
if [[ "${EUID}" -ne 0 ]]; then
  echo "请使用 sudo 运行：sudo bash scripts/prepare-debian.sh" >&2
  exit 1
fi

if [[ ! -r /etc/os-release ]]; then
  echo "无法识别 Linux 发行版，已停止。" >&2
  exit 1
fi
. /etc/os-release
if [[ "${ID:-}" != "debian" ]]; then
  echo "当前脚本仅支持 Debian；检测到：${PRETTY_NAME:-unknown}" >&2
  echo "Ubuntu 等系统请等待对应安装脚本，勿强行套用。" >&2
  exit 1
fi

case "${VERSION_ID:-}" in
  12|13) ;;
  *) echo "仅验证 Debian 12/13；当前版本：${VERSION_ID:-unknown}" >&2; exit 1 ;;
esac

ARCH="$(dpkg --print-architecture)"
case "$ARCH" in
  amd64|arm64) ;;
  *) echo "暂不支持 CPU 架构：$ARCH" >&2; exit 1 ;;
esac

export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y ca-certificates curl openssl

install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc
chmod a+r /etc/apt/keyrings/docker.asc

. /etc/os-release
echo "deb [arch=$ARCH signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/debian ${VERSION_CODENAME} stable" \
  > /etc/apt/sources.list.d/docker.list

apt-get update
apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
systemctl enable --now docker

echo
echo "Docker Engine 与 Compose 插件已安装。"
docker --version
docker compose version
echo
echo "注意：这只是主机环境准备，不是 SuSu DNS 产品安装。当前仓库尚无完整应用 Compose 文件。"
echo "后续可用以下命令验证 Docker："
echo "  docker run --rm hello-world"
