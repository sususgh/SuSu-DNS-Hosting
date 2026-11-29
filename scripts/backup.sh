#!/usr/bin/env bash
set -Eeuo pipefail
cd "$(dirname "$0")/.."
[[ -f .env ]] || { echo ".env missing"; exit 1; }
set -a; source .env; set +a
mkdir -p backups
stamp="$(date -u +%Y%m%dT%H%M%SZ)"
file="backups/powerdns-${stamp}.sql.gz"
docker compose exec -T db pg_dump -U "$POSTGRES_USER" "$POSTGRES_DB" | gzip -9 > "$file"
chmod 600 "$file"
echo "Database backup created: $file"
