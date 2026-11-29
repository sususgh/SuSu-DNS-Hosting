#!/usr/bin/env bash
set -Eeuo pipefail
cd "$(dirname "$0")"
if [[ "$EUID" -ne 0 ]]; then
  echo "请使用 sudo bash RUN-LINUX.sh 运行。" >&2
  exit 1
fi
echo "SuSu DNS - Linux installation"
if ! command -v docker >/dev/null 2>&1; then
  bash scripts/prepare-debian.sh
fi
exec bash scripts/install.sh
