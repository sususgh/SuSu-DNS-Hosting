#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
command -v docker >/dev/null || { echo "Docker required; run scripts/prepare-debian.sh first."; exit 1; }
command -v openssl >/dev/null || { echo "openssl is required to generate secrets."; exit 1; }
command -v curl >/dev/null || { echo "curl is required for health checks."; exit 1; }
docker compose version >/dev/null
docker info >/dev/null 2>&1 || { echo "Docker Engine is not running. Start Docker service/Desktop and retry."; exit 1; }

if [[ ! -f .env ]]; then
  cp .env.example .env
  chmod 600 .env
fi
for key in POSTGRES_PASSWORD PDNS_API_KEY ADMIN_API_TOKEN; do
  if grep -q "^$key=REPLACE_WITH_RANDOM_SECRET$" .env; then
    value="$(openssl rand -hex 32)"
    sed -i "s|^$key=REPLACE_WITH_RANDOM_SECRET$|$key=$value|" .env
  fi
done
chmod 600 .env
if grep -q 'REPLACE_WITH_RANDOM_SECRET' .env; then
  echo "Found an incomplete secret in .env. Back it up and replace the placeholder values before retrying."
  exit 1
fi

docker compose config --quiet
retry_compose() {
  local label="$1"; shift
  local attempt rc=0
  for attempt in 1 2 3 4; do
    echo "[$label] attempt $attempt/4"
    if "$@"; then return 0; else rc=$?; fi
    if [[ "$attempt" -lt 4 ]]; then
      local delay=$((attempt * 8))
      echo "[$label] failed (exit $rc); wait ${delay}s and retry. Existing Docker layers/cache will be reused."
      sleep "$delay"
    fi
  done
  echo "[$label] failed after 4 attempts."
  return "$rc"
}

echo "[1/4] Pull PostgreSQL and PowerDNS images"
retry_compose "image pull" docker compose pull db pdns
echo "[2/4] Build API image (pip download has its own retry policy)"
retry_compose "API image build" docker compose build --pull api
echo "[3/4] Start services"
docker compose up -d --no-build
echo "[4/4] Wait for API and authoritative DNS health"
PORT="$(sed -n 's/^API_PORT=//p' .env | tail -1)"
PORT="${PORT:-8080}"
healthy=0
for attempt in {1..45}; do
  if curl --connect-timeout 2 --max-time 4 -fsS "http://127.0.0.1:$PORT/api/health" >/dev/null; then
    healthy=1
    break
  fi
  sleep 2
done
if [[ "$healthy" -ne 1 ]]; then
  echo "[错误] 服务启动后未能在 90 秒内通过健康检查。"
  docker compose ps || true
  docker compose logs --tail=100 db pdns api || true
  echo "请修复上方日志中的具体错误后，重新执行：sudo bash scripts/install.sh"
  exit 1
fi
echo "[成功] SuSu DNS API 健康检查通过。"
echo "Dashboard: http://127.0.0.1:$PORT"
echo "检查状态：bash scripts/doctor.sh"
