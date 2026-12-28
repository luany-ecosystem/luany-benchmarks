#!/bin/bash
# page-cache.sh: Luany's automatic page cache, the same pages with and without ->cache().
# First in-process (bin/page-cache.php), then over HTTP in classic and worker mode.
# ab sends no cookies: over HTTP every request is a new visitor. Writes results/<date>-<host>-page-cache.txt.
set -e -o pipefail
cd "$(dirname "$0")/.."
docker build -q -t luany-bench-runtime runtime/ >/dev/null
[ -f data/bench.sqlite ] || docker run --rm -v "$PWD/data:/data" -w /data luany-bench-runtime php make-db.php
out="results/$(date +%F)-${RESULTS_NAME:-$(hostname)}-page-cache.txt"; mkdir -p results
n=2; while [ -e "$out" ]; do out="results/$(date +%F)-${RESULTS_NAME:-$(hostname)}-page-cache-$n.txt"; n=$((n + 1)); done
docker run --rm -e HOST_UID="$(id -u)" -e HOST_GID="$(id -g)" -v "$PWD/apps/luany:/app" -v "$PWD/bin/prep.sh:/prep.sh" -v "$PWD/data:/bench:ro" luany-bench-runtime sh /prep.sh luany
clean() { docker run --rm -v "$PWD/apps/luany:/app" luany-bench-runtime sh -c "find /app/storage/sessions /app/storage/cache/pages -mindepth 1 -delete 2>/dev/null; chown -R $(id -u):$(id -g) /app"; }
export DURATION=${DURATION:-5}
{
  echo "# $(date -u +%FT%TZ) · server CPUs ${SERVER_CPUS:-0-3} · client CPU ${CLIENT_CPU:-8}"
  docker run --rm --cpuset-cpus="${SERVER_CPUS:-0-3}" --memory=1g -v "$PWD/apps/luany:/app" -v "$PWD/data:/bench:ro" -v "$PWD/bin/page-cache.php:/page-cache.php:ro" \
    luany-bench-runtime php -d opcache.enable_cli=1 /page-cache.php
  clean
  echo "# HTTP, new visitors, ${DURATION}s x3, ${CONNECTIONS:-32} connections: app endpoint req/s p99_ms non2xx server_memory"
  bin/serve.sh luany 8101
  CONTAINER=bench-luany bin/bench.sh luany 8101 shop/7 shop-cached/7 form/7 form-cached/7
  bin/serve.sh luany 8101 public/index.php
  CONTAINER=bench-luany bin/bench.sh luany-worker 8101 shop/7 shop-cached/7 form/7 form-cached/7
} | tee "$out"
docker rm -f bench-luany >/dev/null
clean
echo "→ $out"
