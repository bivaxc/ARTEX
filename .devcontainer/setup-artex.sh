#!/usr/bin/env bash
set -euo pipefail
cd /workspaces/ARTEX
echo '[ARTEX] Preparing private Codespaces deployment...'
[ -f .env ] || cp .env.example .env

if ! grep -q '^POSTGRES_PASSWORD=[^[:space:]]' .env || grep -q '^POSTGRES_PASSWORD=change-me-please$' .env; then
  sed -i "s|^POSTGRES_PASSWORD=.*|POSTGRES_PASSWORD=$(openssl rand -hex 32)|" .env
fi
if ! grep -q '^ARTEX_RUNNER_TOKEN=[^[:space:]]' .env; then
  sed -i "s|^ARTEX_RUNNER_TOKEN=.*|ARTEX_RUNNER_TOKEN=$(openssl rand -hex 32)|" .env
fi
grep -q '^ARTEX_BIND_ADDR=' .env && sed -i 's|^ARTEX_BIND_ADDR=.*|ARTEX_BIND_ADDR=0.0.0.0|' .env || echo 'ARTEX_BIND_ADDR=0.0.0.0' >> .env
grep -q '^ARTEX_IMAGE_TAG=' .env && sed -i 's|^ARTEX_IMAGE_TAG=.*|ARTEX_IMAGE_TAG=0.7.2|' .env || echo 'ARTEX_IMAGE_TAG=0.7.2' >> .env

echo '[ARTEX] Pulling published ARTEX and sandbox images...'
docker compose -f docker-compose.ghcr.yml --profile build-only pull
echo '[ARTEX] Starting ARTEX and PostgreSQL...'
docker compose -f docker-compose.ghcr.yml up -d

echo '[ARTEX] Waiting for the console...'
for attempt in $(seq 1 60); do
  if docker compose -f docker-compose.ghcr.yml exec -T artex sh -c 'wget -q -O - http://127.0.0.1:8787/api/health' 2>/dev/null | grep -q '"ok":true'; then
    break
  fi
  sleep 5
done

echo
docker compose -f docker-compose.ghcr.yml ps
echo
echo '[ARTEX] One-time setup token (keep private):'
docker compose -f docker-compose.ghcr.yml logs --no-color artex 2>&1 | grep -i 'Setup token' | tail -1 || true
echo
echo '[ARTEX] Open the private forwarded port 8787 in the Codespaces PORTS tab.'
echo '[ARTEX] No LLM provider or API key has been configured.'
