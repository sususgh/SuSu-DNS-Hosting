#!/usr/bin/env bash
set -Eeuo pipefail

if [[ "$EUID" -ne 0 ]]; then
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
  echo "Ubuntu 等系统请使用对应发行版安装方式，不要强行套用。" >&2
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
APT_RETRY=(-o Acquire::Retries=5 -o Acquire::http::Timeout=30 -o Acquire::https::Timeout=30)
echo "[1/4] 更新 Debian 软件源（失败自动重试）"
apt-get "${APT_RETRY[@]}" update
echo "[2/4] 安装基础工具"
apt-get "${APT_RETRY[@]}" install -y ca-certificates curl openssl util-linux

echo "[3/4] 配置 Docker 官方软件源"
install -m 0755 -d /etc/apt/keyrings
curl --fail --location --show-error --silent --retry 5 --retry-all-errors --retry-delay 4 --connect-timeout 20 --max-time 180 \
  https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc
chmod a+r /etc/apt/keyrings/docker.asc
echo "deb [arch=$ARCH signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/debian ${VERSION_CODENAME} stable" \
  > /etc/apt/sources.list.d/docker.list

echo "[4/4] 安装 Docker Engine 和 Compose 插件"
apt-get "${APT_RETRY[@]}" update
apt-get "${APT_RETRY[@]}" install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
systemctl enable --now docker
docker --version
docker compose version
echo "Docker 主机环境准备完成。"
