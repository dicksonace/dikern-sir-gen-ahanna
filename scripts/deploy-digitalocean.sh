#!/usr/bin/env bash
# Deploy Sir Gen Ahanna to the DigitalOcean droplet running Docker Compose.
#   Copies the repo to $DO_DIR, rebuilds the images, runs migrations, uploads the APK.
#
# Usage: DO_HOST=deploy@203.0.113.10 scripts/deploy-digitalocean.sh
# Needs SSH key access to the droplet. First-time setup: docs/digitalocean.md
set -euo pipefail

: "${DO_HOST:?Set DO_HOST, e.g. deploy@203.0.113.10}"
DO_DIR="${DO_DIR:-/opt/sirgenahanna}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APK="$ROOT/mobile/build/app/outputs/flutter-apk/app-release.apk"

echo "==> Copying code"
rsync -az --delete \
  --exclude .git --exclude .DS_Store --exclude mobile --exclude docs --exclude design-system \
  --exclude node_modules --exclude 'web/dist' --exclude 'backend/vendor' \
  --exclude 'backend/storage' --exclude 'backend/bootstrap/cache/*.php' \
  --exclude 'backend/.env' --exclude '/.env' --exclude '/downloads' \
  "$ROOT/" "$DO_HOST:$DO_DIR/"

if [ -f "$APK" ]; then
  echo "==> Uploading APK"
  ssh "$DO_HOST" "mkdir -p $DO_DIR/downloads"
  rsync -az "$APK" "$DO_HOST:$DO_DIR/downloads/Sir-Gen-Ahanna.apk"
else
  echo "    No APK at $APK. Skipping the app upload."
fi

echo "==> Building and starting"
ssh "$DO_HOST" "set -e
cd $DO_DIR
test -f backend/.env || { echo 'backend/.env is missing on the server. See docs/digitalocean.md'; exit 1; }
ln -sfn backend/.env .env
docker compose up -d --build --remove-orphans
docker compose exec -T app php artisan migrate --force
docker compose exec -T app php artisan optimize
docker compose restart queue scheduler
docker image prune -f >/dev/null"

echo "==> Checking"
# Not fatal: until DNS points at the droplet these reach the old host.
curl -sS --max-time 15 https://api.sirgenahanna.com/api/health || true; echo
curl -sS --max-time 15 -o /dev/null -w 'admin %{http_code}\n' https://admin.sirgenahanna.com/ || true
curl -sS --max-time 15 -o /dev/null -w 'apk %{http_code}\n' -r 0-0 https://sirgenahanna.com/app/Sir-Gen-Ahanna.apk || true
echo "==> Done"
