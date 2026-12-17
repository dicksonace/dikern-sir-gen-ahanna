#!/usr/bin/env bash
# One-time move of Sir Gen Ahanna data from Hostinger to the DigitalOcean droplet:
#   - APP_KEY and MAIL_PASSWORD from the Hostinger .env
#   - the MySQL database
#   - uploaded files (storage/app)
# Asks for the Hostinger SSH password once. Run from the repo root on your Mac:
#   DO_HOST=deploy@142.93.218.99 scripts/migrate-from-hostinger.sh
set -euo pipefail

: "${DO_HOST:?Set DO_HOST, e.g. deploy@142.93.218.99}"
HOST="u774243561@82.29.185.77"
PORT=65002
API="domains/sirgenahanna.com/api-backend"
DO_DIR=/opt/sirgenahanna
WORK="$(mktemp -d)"
CTL="$WORK/ctl"
trap 'ssh -p "$PORT" -o ControlPath="$CTL" -O exit "$HOST" 2>/dev/null || true; rm -rf "$WORK"' EXIT
chmod 700 "$WORK"

echo "==> Connecting to Hostinger (type the Hostinger SSH password)"
ssh -p "$PORT" -o ControlMaster=yes -o ControlPath="$CTL" -o ControlPersist=600 \
    -o PreferredAuthentications=password -o PubkeyAuthentication=no -fN "$HOST"
hs() { ssh -p "$PORT" -o ControlPath="$CTL" "$HOST" "$@"; }

echo "==> Exporting the database and uploads on Hostinger"
hs "set -e; cd $API
get() { grep -E \"^\$1=\" .env | tail -1 | cut -d= -f2- | sed -e 's/^\"//' -e 's/\"\$//'; }
MYSQL_PWD=\"\$(get DB_PASSWORD)\" mysqldump --single-transaction --no-tablespaces --routines \
  -h \"\$(get DB_HOST)\" -P \"\$(get DB_PORT)\" -u \"\$(get DB_USERNAME)\" \"\$(get DB_DATABASE)\" | gzip > ~/sirgen-db.sql.gz
tar -czf ~/sirgen-storage.tgz -C storage app
grep -E '^(APP_KEY|MAIL_PASSWORD)=' .env > ~/sirgen-secrets.env
chmod 600 ~/sirgen-db.sql.gz ~/sirgen-storage.tgz ~/sirgen-secrets.env
ls -lh ~/sirgen-db.sql.gz ~/sirgen-storage.tgz | awk '{print \"    \" \$5, \$9}'"

echo "==> Downloading"
scp -q -P "$PORT" -o ControlPath="$CTL" "$HOST:sirgen-db.sql.gz" "$HOST:sirgen-storage.tgz" "$HOST:sirgen-secrets.env" "$WORK/"
hs "rm -f ~/sirgen-db.sql.gz ~/sirgen-storage.tgz ~/sirgen-secrets.env"

echo "==> Uploading to the droplet"
ssh "$DO_HOST" "mkdir -p ~/migrate && chmod 700 ~/migrate"
scp -q "$WORK/sirgen-db.sql.gz" "$WORK/sirgen-storage.tgz" "$WORK/sirgen-secrets.env" "$DO_HOST:migrate/"

echo "==> Importing on the droplet"
ssh "$DO_HOST" "set -e; cd $DO_DIR
python3 - backend/.env ~/migrate/sirgen-secrets.env <<'PY'
import sys
env, new = sys.argv[1], sys.argv[2]
repl = {}
for line in open(new):
    line = line.rstrip('\n')
    if '=' in line:
        repl[line.split('=', 1)[0]] = line
out = []
for line in open(env):
    line = line.rstrip('\n')
    if line.startswith('# APP_KEY below is TEMPORARY'):
        continue
    key = line.split('=', 1)[0]
    out.append(repl.pop(key, line))
open(env, 'w').write('\n'.join(out) + '\n')
print('    secrets updated:', ', '.join(k for k in ('APP_KEY', 'MAIL_PASSWORD') if k not in repl))
PY
gunzip -c ~/migrate/sirgen-db.sql.gz | docker compose exec -T mysql sh -c 'mysql -u\"\$MYSQL_USER\" -p\"\$MYSQL_PASSWORD\" \"\$MYSQL_DATABASE\"'
docker compose cp ~/migrate/sirgen-storage.tgz app:/tmp/s.tgz
docker compose exec -T -u root app sh -c 'tar -xzf /tmp/s.tgz -C storage && chown -R www-data:www-data storage && rm /tmp/s.tgz'
rm -rf ~/migrate
docker compose up -d --force-recreate app queue scheduler
docker compose exec -T app php artisan migrate --force
docker compose exec -T app php artisan tinker --execute='echo \"    users: \".DB::table(\"users\")->count().PHP_EOL;'"

echo "==> Done. The droplet now has the Hostinger data."
