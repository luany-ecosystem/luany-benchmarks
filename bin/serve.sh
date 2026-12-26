#!/bin/sh
# serve.sh <app> <port> [worker-script]
# One app on 127.0.0.1:<port>, pinned to CPUs $SERVER_CPUS (default 0-3), 1 GB; classic mode unless a worker script is given.
set -e
cd "$(dirname "$0")/.."
app=$1; port=$2; worker=$3
docker rm -f "bench-$app" >/dev/null 2>&1 || true
cfg=""; [ -n "$worker" ] && cfg="worker /app/$worker"
docker run -d --name "bench-$app" --cpuset-cpus="${SERVER_CPUS:-0-3}" --memory=1g -p "127.0.0.1:$port:80" \
  -e FRANKENPHP_CONFIG="$cfg" $DOCKER_ENV \
  -v "$PWD/apps/$app:/app" -v "$PWD/data:/bench:ro" luany-bench-runtime >/dev/null
for i in $(seq 1 30); do curl -sf -o /dev/null "http://127.0.0.1:$port/json" && exit 0; sleep 0.5; done
echo "bench-$app did not answer on :$port" >&2; docker logs --tail 20 "bench-$app" >&2; exit 1
