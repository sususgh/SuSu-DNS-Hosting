#!/usr/bin/env bash
set -Eeuo pipefail
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
command -v curl >/dev/null || { echo "curl is required"; exit 1; }
command -v tar >/dev/null || { echo "tar is required"; exit 1; }
curl -fsSL https://github.com/sususgh/SuSu-DNS-Hosting/archive/refs/heads/main.tar.gz -o "$TMP/project.tar.gz"
tar -xzf "$TMP/project.tar.gz" -C "$TMP"
ROOT="$TMP/SuSu-DNS-Hosting-main"
if ! command -v docker >/dev/null 2>&1; then
  bash "$ROOT/scripts/prepare-debian.sh"
fi
cd "$ROOT"
bash scripts/install.sh
echo "The project source was installed under temporary directory only; keep a permanent clone for updates and backups."
