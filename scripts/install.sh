#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
command -v docker >/dev/null || { echo "Docker required; run scripts/prepare-debian.sh first."; exit 1; }
command -v openssl >/dev/null || { echo "openssl is required to generate secrets."; exit 1; }
docker compose version >/dev/null
docker info >/dev/null 2>&1 || { echo "Docker Engine is not running. Start Docker Desktop or Docker service."; exit 1; }
if [[ ! -f .env ]]; then
  cp .env.example .env
  sed -i "0,/REPLACE_WITH_RANDOM_SECRET/s//$(openssl rand -hex 32)/" .env
  sed -i "0,/REPLACE_WITH_RANDOM_SECRET/s//$(openssl rand -hex 32)/" .env
  sed -i "0,/REPLACE_WITH_RANDOM_SECRET/s//$(openssl rand -hex 32)/" .env
  chmod 600 .env
  echo "Generated .env and unique secrets. Keep this file private."
fi
if grep -q 'REPLACE_WITH_RANDOM' .env; then echo "Replace placeholder secrets in .env"; exit 1; fi
docker compose config --quiet
docker compose up -d --build
echo "Containers started. Check: bash scripts/doctor.sh"
echo "Dashboard: http://127.0.0.1:${API_PORT:-8080}"
