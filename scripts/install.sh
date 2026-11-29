#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
command -v docker >/dev/null || { echo "Docker required; run scripts/prepare-debian.sh first."; exit 1; }
docker compose version >/dev/null
if [[ ! -f .env ]]; then
  cp .env.example .env
  python3 - <<'PY'
from pathlib import Path
import secrets
p=Path(".env"); s=p.read_text()
for key in ("POSTGRES_PASSWORD","PDNS_API_KEY","ADMIN_API_TOKEN"):
    s=s.replace("REPLACE_WITH_RANDOM_SECRET", secrets.token_urlsafe(36), 1)
p.write_text(s)
PY
  chmod 600 .env
  echo "Generated .env and unique secrets. Keep this file private."
fi
grep -q 'REPLACE_WITH_RANDOM' .env && { echo "Replace placeholder secrets in .env"; exit 1; } || true
docker compose config --quiet
docker compose up -d --build
echo "Containers started. Check: bash scripts/doctor.sh"
echo "Dashboard: http://127.0.0.1:8080 (default port)"
