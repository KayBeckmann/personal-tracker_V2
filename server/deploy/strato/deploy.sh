#!/usr/bin/env bash
# Baut Sync-Server- und Web-Image lokal und startet sie auf Strato.
#   server/deploy/strato/deploy.sh
#   SKIP_FLUTTER=1 server/deploy/strato/deploy.sh   # vorhandenen Web-Build nutzen
# Strato kompiliert nichts: Images per `docker save | ssh docker load`.
set -euo pipefail

HOST=${DEPLOY_HOST:-strato}
DIR=${DEPLOY_DIR:-projekte/personal-tracker}
URL=${PT_URL:-https://projekt.kay-beckmann.de}
ROOT=$(cd "$(dirname "$0")/../../.." && pwd)
TAG=release-$(git -C "$ROOT" rev-parse --short HEAD)
cd "$ROOT"

if [[ "${SKIP_FLUTTER:-0}" != 1 ]]; then
  (cd app && tool/web_bauen.sh --dart-define=PT_HOSTED_URL="$URL" \
    --dart-define=PT_HOSTED_NAME="${PT_HOSTED_NAME:-Kays Testserver}" \
    --dart-define=PT_HOSTED_HINWEIS="${PT_HOSTED_HINWEIS:-Testbetrieb, Konto nur mit Einladungscode}")
fi
docker build -t "pt-sync:$TAG" server
docker build -t "pt-web:$TAG" -f server/deploy/strato/Dockerfile.web .

ssh "$HOST" "mkdir -p ~/$DIR"
# Kein scp: die Login-Shell auf Strato gibt ein Banner aus, das scp bricht.
ssh "$HOST" "cat > ~/$DIR/compose.yaml" < server/deploy/strato/compose.yaml
ssh "$HOST" "cd ~/$DIR && if [ ! -f .env ]; then umask 077; {
  echo PT_URSPRUNG=$URL
  echo PT_REGISTRIERUNG=einladung
  echo PT_WEB_PORT=8095
} > .env; echo '.env angelegt'; fi"
docker save "pt-sync:$TAG" "pt-web:$TAG" | gzip -1 | ssh "$HOST" "gunzip | docker load"
ssh "$HOST" "cd ~/$DIR && sed -i '/^PT_TAG=/d' .env && echo PT_TAG=$TAG >> .env && docker compose up -d --remove-orphans && docker compose ps"
