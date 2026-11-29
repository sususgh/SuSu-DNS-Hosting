#!/usr/bin/env bash
set -Eeuo pipefail
DEST="${SUSU_DNS_HOME:-/opt/susu-dns-hosting}"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
command -v curl >/dev/null || { echo "curl is required"; exit 1; }
command -v tar >/dev/null || { echo "tar is required"; exit 1; }
if [[ -e "$DEST" ]]; then
  echo "Install directory already exists: $DEST"
  echo "Use that directory to update manually, or set SUSU_DNS_HOME to another path."
  exit 1
fi
curl -fsSL https://github.com/sususgh/SuSu-DNS-Hosting/archive/refs/heads/main.tar.gz -o "$TMP/project.tar.gz"
mkdir -p "$(dirname "$DEST")"
tar -xzf "$TMP/project.tar.gz" -C "$TMP"
mv "$TMP/SuSu-DNS-Hosting-main" "$DEST"
cd "$DEST"
if ! command -v docker >/dev/null 2>&1; then
  bash scripts/prepare-debian.sh
fi
bash scripts/install.sh
echo "Persistent installation: $DEST"
echo "Keep this directory for upgrades and backups."
