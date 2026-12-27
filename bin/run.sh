#!/bin/bash
# run.sh [apps...] — build the runtime, the data and every app, then benchmark them one at a time.
# Writes results/<date>-<host>.txt. Run from a Linux filesystem (not /mnt/c under WSL): mounted
# Windows folders make every framework several times slower.
set -e
cd "$(dirname "$0")/.."
apps=${*:-php slim luany symfony laravel}
docker build -q -t luany-bench-runtime runtime/ >/dev/null
[ -f data/bench.sqlite ] || docker run --rm -v "$PWD/data:/data" -w /data luany-bench-runtime php make-db.php
out="results/$(date +%F)-${RESULTS_NAME:-$(hostname)}.txt"; mkdir -p results
n=2; while [ -e "$out" ]; do out="results/$(date +%F)-${RESULTS_NAME:-$(hostname)}-$n.txt"; n=$((n + 1)); done  # never overwrite a run
{
  echo "# $(date -u +%FT%TZ) · $(nproc) CPUs host · server CPUs ${SERVER_CPUS:-0-3} · client CPU ${CLIENT_CPU:-8} · ${DURATION:-15}s x3 · ${CONNECTIONS:-32} connections"
  echo "# app endpoint req/s p99_ms non2xx server_memory"
} > "$out"
port=8101
for app in $apps; do
  docker run --rm -e HOST_UID="$(id -u)" -e HOST_GID="$(id -g)" -v "$PWD/apps/$app:/app" -v "$PWD/bin/prep.sh:/prep.sh" -v "$PWD/data:/bench:ro" luany-bench-runtime sh /prep.sh "$app"
  bin/serve.sh "$app" "$port"
  bin/bench.sh "$app" "$port" | tee -a "$out"
  docker rm -f "bench-$app" >/dev/null
  if [ "$app" = luany ]; then
    # Same build in FrankenPHP worker mode (luany/framework 1.16: public/index.php hands over to Worker::run()).
    port=$((port + 1))
    bin/serve.sh luany "$port" public/index.php
    CONTAINER=bench-luany bin/bench.sh luany-worker "$port" | tee -a "$out"
    docker rm -f bench-luany >/dev/null
  fi
  # sessions, compiled views and caches written by the server belong to its user: clean and hand back
  docker run --rm -v "$PWD/apps/$app:/app" luany-bench-runtime sh -c "find /app/storage/sessions -mindepth 1 -delete 2>/dev/null; find /app/storage/framework/sessions -mindepth 1 ! -name .gitignore -delete 2>/dev/null; chown -R $(id -u):$(id -g) /app"
  port=$((port + 1))
done
echo "→ $out"
