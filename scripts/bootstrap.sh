#!/usr/bin/env bash
set -Eeuo pipefail

DEST="${SUSU_DNS_HOME:-/opt/susu-dns-hosting}"
LOG_FILE="${SUSU_DNS_LOG_FILE:-/var/log/susu-dns-hosting-install.log}"
TMP=""
if [[ "$EUID" -ne 0 ]]; then
  echo "请使用 sudo 运行：curl ... | sudo bash" >&2
  exit 1
fi
mkdir -p "$(dirname "$LOG_FILE")"
touch "$LOG_FILE"
exec > >(tee -a "$LOG_FILE") 2>&1
trap 'rc=$?; echo; echo "[失败] 安装在第 $LINENO 行退出，退出码：$rc"; echo "日志文件：$LOG_FILE"; echo "可在修复网络/环境后重新执行同一条一键安装命令；脚本会从已下载目录继续，不会删除数据库卷或 .env。"; exit "$rc"' ERR
command -v flock >/dev/null || { echo "缺少 flock（util-linux），请先安装 util-linux。"; exit 1; }
exec 9>/var/lock/susu-dns-hosting-bootstrap.lock
flock -n 9 || { echo "检测到另一个 SuSu DNS 安装任务正在运行，请等待它结束。"; exit 1; }

cleanup() { [[ -n "$TMP" && -d "$TMP" ]] && rm -rf "$TMP"; }
trap cleanup EXIT

if [[ -d "$DEST" ]]; then
  if [[ -f "$DEST/compose.yaml" && -f "$DEST/scripts/install.sh" ]]; then
    echo "[恢复模式] 检测到已下载的项目目录：$DEST"
    echo "跳过源码下载，继续执行主机检查和服务安装。"
  else
    echo "[错误] $DEST 已存在，但不是完整的 SuSu DNS 项目目录。"
    echo "为保护现有文件，脚本不会自动删除或覆盖它。请先检查并备份该目录。"
    exit 1
  fi
else
  command -v curl >/dev/null || { echo "curl is required"; exit 1; }
  command -v tar >/dev/null || { echo "tar is required"; exit 1; }
  TMP="$(mktemp -d)"
  ARCHIVE="$TMP/project.tar.gz"
  URLS=(
    "https://codeload.github.com/sususgh/SuSu-DNS-Hosting/tar.gz/refs/heads/main"
    "https://github.com/sususgh/SuSu-DNS-Hosting/archive/refs/heads/main.tar.gz"
  )
  downloaded=0
  for url in "${URLS[@]}"; do
    echo "[下载] $url"
    rm -f "$ARCHIVE" "$ARCHIVE.part"
    if curl --fail --location --show-error --silent \
      --connect-timeout 20 --max-time 900 --retry 5 --retry-all-errors \
      --retry-delay 4 --retry-max-time 180 \
      --output "$ARCHIVE.part" "$url"; then
      mv "$ARCHIVE.part" "$ARCHIVE"
      if tar -tzf "$ARCHIVE" > "$TMP/archive.list" 2>/dev/null && grep -Fxq 'SuSu-DNS-Hosting-main/compose.yaml' "$TMP/archive.list"; then
        downloaded=1
        break
      fi
      echo "[警告] 下载内容不是有效的项目压缩包，尝试备用下载地址。"
    else
      echo "[警告] 下载失败，准备尝试备用地址。"
    fi
  done
  if [[ "$downloaded" -ne 1 ]]; then
    echo "[错误] GitHub 源码包连续下载失败或校验不通过。"
    echo "请检查 DNS、代理、防火墙和 GitHub 连通性；详细 curl 输出已保留在本次安装日志。"
    exit 1
  fi
  mkdir -p "$(dirname "$DEST")"
  tar -xzf "$ARCHIVE" -C "$TMP"
  SOURCE="$TMP/SuSu-DNS-Hosting-main"
  [[ -f "$SOURCE/compose.yaml" && -f "$SOURCE/scripts/install.sh" ]] || { echo "解压后缺少必要安装文件。"; exit 1; }
  mv "$SOURCE" "$DEST"
  echo "[完成] 项目源码已保存到：$DEST"
fi

# Refresh only installer/runtime manifests from the current main branch.
# Existing .env, custom data, and Docker volumes are never touched. Changed files
# are backed up once before replacement.
refresh_file() {
  local relative="$1" target="$DEST/$1" temp_file="$DEST/$1.bootstrap-download"
  mkdir -p "$(dirname "$target")"
  local url="https://raw.githubusercontent.com/sususgh/SuSu-DNS-Hosting/main/$relative"
  echo "[更新安装文件] $relative"
  curl --fail --location --show-error --silent --connect-timeout 20 --max-time 180 \
    --retry 5 --retry-all-errors --retry-delay 3 --retry-max-time 120 \
    --output "$temp_file" "$url"
  [[ -s "$temp_file" ]] || { echo "下载到空文件：$relative"; return 1; }
  if [[ -f "$target" ]] && ! cmp -s "$target" "$temp_file"; then
    cp -n "$target" "$target.pre-bootstrap"
    echo "[备份] 原文件保存在 $target.pre-bootstrap"
  fi
  mv "$temp_file" "$target"
}
for relative in scripts/bootstrap.sh scripts/prepare-debian.sh scripts/install.sh compose.yaml app/Dockerfile .env.example; do
  refresh_file "$relative"
done

cd "$DEST"
if ! command -v docker >/dev/null 2>&1; then
  echo "[环境] 未检测到 Docker，开始准备 Debian Docker Engine。"
  bash scripts/prepare-debian.sh
fi
if command -v systemctl >/dev/null 2>&1; then
  systemctl start docker || true
fi
for attempt in {1..30}; do
  if docker info >/dev/null 2>&1; then break; fi
  if [[ "$attempt" -eq 30 ]]; then
    echo "[错误] Docker Engine 仍未就绪。请检查 systemctl status docker。"
    exit 1
  fi
  sleep 2
done
bash scripts/install.sh
echo
echo "[成功] SuSu DNS 安装流程完成。"
echo "项目目录：$DEST"
echo "控制台：http://127.0.0.1:${API_PORT:-8080}"
echo "安装日志：$LOG_FILE"
echo "保留项目目录、.env 和 Docker 数据卷；重试不会清空数据库。"
