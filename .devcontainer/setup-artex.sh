#!/usr/bin/env bash
set -euo pipefail
cd /workspaces/ARTEX
echo "[ARTEX] Preparing private Codespaces deployment..."
[ -f .env ] || cp .env.example .env

set_env() {
  local key="$1" value="$2"
  if grep -q "^${key}=" .env; then
    sed -i "s|^${key}=.*|${key}=${value}|" .env
  else
    printf '%s=%s\n' "$key" "$value" >> .env
  fi
}

set_env ARTEX_BIND_ADDR 0.0.0.0
set_env POSTGRES_PASSWORD "$(openssl rand -hex 32)"
set_env ARTEX_RUNNER_TOKEN "$(openssl rand -hex 32)"
set_env ARTEX_IMAGE_TAG 0.7.2

echo "[ARTEX] Pulling published ARTEX and sandbox images..."
docker compose -f docker-compose.ghcr.yml --profile build-only pull
echo "[ARTEX] Starting ARTEX and PostgreSQL..."
docker compose -f docker-compose.ghcr.yml up -d

echo "[ARTEX] Waiting for the console..."
for attempt in $(seq 1 60); do
  if docker compose -f docker-compose.ghcr.yml exec -T artex sh -c 'wget -q -O - http://127.0.0.1:8787/api/health' 2>/dev/null | grep -q '"ok":true'; then
    break
  fi
  sleep 5
done

echo
docker compose -f docker-compose.ghcr.yml ps
echo
echo "[ARTEX] One-time setup token (keep private):"
docker compose -f docker-compose.ghcr.yml logs --no-color artex 2>&1 | grep -i 'Setup token' | tail -1 || true
echo
echo "[ARTEX] Open the private forwarded port 8787 in the Codespaces PORTS tab."
echo "[ARTEX] No LLM provider or API key has been configured."
