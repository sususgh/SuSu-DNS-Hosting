#!/usr/bin/env bash
set -Eeuo pipefail
cd "$(dirname "$0")/.."
echo "== SuSu DNS Doctor =="
docker --version
docker compose version
docker compose ps
port="$(sed -n 's/^API_PORT=//p' .env 2>/dev/null | tail -1)"; port="${port:-8080}"
curl -fsS "http://127.0.0.1:${port}/api/health" || true
