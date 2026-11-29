#!/usr/bin/env bash
set -Eeuo pipefail
cd "$(dirname "$0")"
echo "SuSu DNS - Linux installation"
if ! command -v docker >/dev/null 2>&1; then
  bash scripts/prepare-debian.sh
fi
exec sudo bash scripts/install.sh
