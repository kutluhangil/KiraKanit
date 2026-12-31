#!/bin/zsh
set -euo pipefail

web_dir=${0:A:h:h}
host=${SERVER_HOST:-kutluhan@macmini-server}
if ! ssh -o BatchMode=yes -o ConnectTimeout=2 "$host" true >/dev/null 2>&1; then
  host=kutluhan@192.168.1.174
fi

dir=/srv/data/apps/kirakanit
site=https://kirakanit.kutluhangil.dev

[[ -f $web_dir/deploy/tunnel.env ]] || { echo "apps/web/deploy/tunnel.env eksik" >&2; exit 1; }
[[ -f $web_dir/deploy/.env ]] || { echo "apps/web/deploy/.env eksik" >&2; exit 1; }

# Local test + build verification first
(cd "$web_dir" && node scripts/test-server-logic.mjs && npm run build)

ssh "$host" "mkdir -p $dir/src $dir/app $dir/cache $dir/media /srv/data/backups/kirakanit/db && chmod 700 $dir/media /srv/data/backups/kirakanit"
rsync -az --delete \
  --exclude node_modules --exclude .next --exclude .git \
  --exclude '.env*' --exclude deploy/tunnel.env --exclude deploy/.env \
  "$web_dir/" "$host:$dir/src/"

ssh "$host" "docker run --rm --user 1000:1000 -e HOME=/tmp -v $dir:/work -w /work/src node:24-alpine sh -c '
  npm ci --no-audit --no-fund &&
  npm run build &&
  rm -rf /work/app/* /work/app/.next &&
  cp -a .next/standalone/. /work/app/ &&
  mkdir -p /work/app/.next/cache /work/app/.next/static &&
  cp -a .next/static/. /work/app/.next/static/ &&
  if [ -d public ]; then cp -a public /work/app/public; fi
'"

# Ensure named volume kirakanit_db is owned by UID 1000 before container starts
ssh "$host" "docker volume create kirakanit_kirakanit_db >/dev/null 2>&1 || true; docker run --rm -v kirakanit_kirakanit_db:/data/db node:24-alpine chown -R 1000:1000 /data/db"

docker --context macmini compose -f "$web_dir/deploy/compose.yaml" up -d --force-recreate

for i in {1..20}; do
  if curl -fsS --max-time 5 "$site/health" >/dev/null 2>&1; then
    echo "live: $site/health"
    exit 0
  fi
  sleep 3
done
echo "health check failed: $site/health" >&2
exit 1
